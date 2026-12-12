#include "DownloadPlaylists.hpp"
#include "PlaylistsBinding.hpp"
#include "adapters/StrictJson.hpp"

#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>

#include <algorithm>
#include <optional>
#include <utility>

namespace music_player::m0 {
namespace {
bool validChoice(const DownloadPlaylistChoice& choice) {
    bool valid = false;
    const auto id = choice.playlist_id.toULongLong(&valid);
    return valid && id != 0 && QString::number(id) == choice.playlist_id && !choice.job_id.isEmpty() &&
           choice.job_id.size() <= 80;
}
// Empty result: not a v1 document. A newer version sets `newer`.
std::optional<std::vector<DownloadPlaylistChoice>> decode(const QByteArray& bytes, bool& newer) {
    QJsonParseError error;
    const auto document = QJsonDocument::fromJson(bytes, &error);
    if (error.error != QJsonParseError::NoError || !document.isObject())
        return {};
    const auto root = document.object();
    const auto version = root.value(QStringLiteral("schemaVersion"));
    newer = version.isDouble() && version.toDouble() > 1;
    const auto downloads = root.value(QStringLiteral("downloads"));
    if (newer || version.toDouble() != 1 || root.size() != 2 || !downloads.isArray() ||
        !detail::strictJsonPreflight(bytes))
        return {};
    std::vector<DownloadPlaylistChoice> choices;
    for (const auto& value : downloads.toArray()) {
        const auto object = value.toObject();
        DownloadPlaylistChoice choice{object.value(QStringLiteral("jobId")).toString(),
                                      object.value(QStringLiteral("playlistId")).toString()};
        if (object.size() != 2 || !validChoice(choice) ||
            choices.size() == std::size_t(DownloadPlaylists::maximum_choices))
            return {};
        choices.push_back(std::move(choice));
    }
    return choices;
}
} // namespace

DownloadPlaylists::DownloadPlaylists(PlaylistsBinding& playlists, QString config_directory, QObject* parent)
    : QObject(parent), playlists_(playlists),
      path_(QDir(config_directory).filePath(QStringLiteral("download-playlists.json"))) {
    load();
    connect(&playlists_, &PlaylistsBinding::changed, this, &DownloadPlaylists::apply);
    apply();
}
void DownloadPlaylists::load() {
    QFile file(path_);
    if (!file.open(QIODevice::ReadOnly))
        return;
    const auto bytes = file.read(maximum_file_size + 1);
    if (bytes.size() > maximum_file_size)
        return;
    bool newer = false;
    if (auto choices = decode(bytes, newer))
        choices_ = std::move(*choices);
    writable_ = !newer;
}
void DownloadPlaylists::save() const {
    if (!writable_)
        return;
    QJsonArray downloads;
    for (const auto& choice : choices_)
        downloads.append(
            QJsonObject{{QStringLiteral("jobId"), choice.job_id}, {QStringLiteral("playlistId"), choice.playlist_id}});
    // Losing this write costs only the playlist of a download in progress: the music stays in the library.
    if (!QDir{}.mkpath(QFileInfo(path_).absolutePath()))
        return;
    QSaveFile file(path_);
    file.setDirectWriteFallback(false);
    const auto bytes =
        QJsonDocument(QJsonObject{{QStringLiteral("schemaVersion"), 1}, {QStringLiteral("downloads"), downloads}})
            .toJson(QJsonDocument::Compact);
    if (!file.open(QIODevice::WriteOnly) || file.write(bytes) != bytes.size() || !file.commit())
        qWarning("The playlist chosen for a download could not be saved");
}
bool DownloadPlaylists::remember(DownloadPlaylistChoice choice) {
    if (!validChoice(choice))
        return false;
    std::erase_if(choices_, [&](const auto& known) { return known.job_id == choice.job_id; });
    if (choices_.size() == std::size_t(maximum_choices)) {
        files_.remove(choices_.front().job_id);
        choices_.erase(choices_.begin());
    }
    choices_.push_back(std::move(choice));
    return true;
}
void DownloadPlaylists::choose(const QString& job_id, const QString& playlist_id) {
    if (!remember({job_id, playlist_id}))
        return;
    save();
    apply();
}
bool DownloadPlaylists::add(const QString& playlist_id, const std::vector<DownloadSong>& songs) {
    bool chosen = false;
    for (const auto& song : songs) {
        const auto job_id = QString::fromStdString(song.job_id);
        if (!remember({job_id, playlist_id}))
            continue;
        if (song.confirmed && !song.mp3.empty())
            files_.insert(job_id, song.mp3);
        chosen = true;
    }
    if (!chosen)
        return false;
    save();
    apply();
    return true;
}
void DownloadPlaylists::moveChoice(const QString& old_job_id, const QString& new_job_id) {
    const auto found = std::ranges::find(choices_, old_job_id, &DownloadPlaylistChoice::job_id);
    if (found == choices_.end() || !validChoice({new_job_id, found->playlist_id}))
        return;
    found->job_id = new_job_id;
    files_.remove(old_job_id);
    save();
}
void DownloadPlaylists::downloaded(const QString& job_id, const std::filesystem::path& path) {
    if (std::ranges::find(choices_, job_id, &DownloadPlaylistChoice::job_id) == choices_.end())
        return;
    files_.insert(job_id, path);
    apply();
}
void DownloadPlaylists::apply() {
    // The playlists announce a change inside every call made here.
    if (applying_ || choices_.empty() || !playlists_.ready())
        return;
    applying_ = true;
    const auto library = playlists_.librarySnapshot();
    const auto settled = std::erase_if(choices_, [&](const DownloadPlaylistChoice& choice) {
        const auto playlist =
            std::ranges::find(library.playlists, choice.playlist_id.toULongLong(), &NamedPlaylist::id);
        const auto file = files_.constFind(choice.job_id);
        if (playlist != library.playlists.end() &&
            (file == files_.constEnd() ||
             std::ranges::find(playlist->entries, *file, &PlaylistEntry::source_path) == playlist->entries.end()))
            return false;
        files_.remove(choice.job_id);
        return true;
    });
    bool refused = false;
    for (auto choice = choices_.begin(); choice != choices_.end();) {
        const auto file = files_.constFind(choice->job_id);
        if (file == files_.constEnd()) {
            ++choice;
            continue;
        }
        if (playlists_.busy() || playlists_.hasPendingChange() || !playlists_.interactionAllowed())
            break;
        // One at a time: the next one waits for this one's save.
        if (playlists_.appendToPlaylist(choice->playlist_id, {*file}))
            break;
        // The catalog refused it for good (its limits); the music stays in the library.
        files_.remove(choice->job_id);
        choice = choices_.erase(choice);
        refused = true;
    }
    if (settled > 0 || refused)
        save();
    applying_ = false;
}
} // namespace music_player::m0
