#include "SongEdits.hpp"
#include "adapters/StrictJson.hpp"
#include "m0/domain/LocalLibrary.hpp"
#include "m0/domain/MetadataSanitization.hpp"

#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QtConcurrent/QtConcurrentRun>

#include <algorithm>
#include <mutex>
#include <optional>
#include <utility>
#include <variant>

namespace music_player::m0 {

class SongEdits::Overlay final {
  public:
    void set(const QString& key, const SongEdit& edit) {
        const std::lock_guard lock{mutex_};
        edits_.insert(key, edit);
    }
    void remove(const QString& key) {
        const std::lock_guard lock{mutex_};
        edits_.remove(key);
    }
    [[nodiscard]] std::optional<SongEdit> find(const QString& key) const {
        const std::lock_guard lock{mutex_};
        const auto found = edits_.constFind(key);
        return found == edits_.constEnd() ? std::nullopt : std::optional{*found};
    }

  private:
    mutable std::mutex mutex_;
    QHash<QString, SongEdit> edits_;
};

namespace {
// The library shows nothing longer.
constexpr std::size_t maximum_text_bytes = maximum_library_text_bytes;

QString pathText(const std::filesystem::path& path) {
#ifdef Q_OS_WIN
    return QString::fromStdWString(path.native());
#else
    return QString::fromUtf8(path.native().data(), static_cast<qsizetype>(path.native().size()));
#endif
}
std::filesystem::path pathOf(const QString& text) {
#ifdef Q_OS_WIN
    return text.toStdWString();
#else
    return text.toUtf8().toStdString();
#endif
}
// The same song however its path is written.
QString songKey(const std::filesystem::path& path) {
    const auto text = pathText(path.lexically_normal().make_preferred());
#ifdef Q_OS_WIN
    return text.toCaseFolded();
#else
    return text;
#endif
}
std::string utf8(const std::filesystem::path& path) {
    const auto text = path.u8string();
    return {reinterpret_cast<const char*>(text.data()), text.size()};
}
bool validText(const std::optional<std::string>& text) {
    return !text || text->empty() ||
           (text->size() <= maximum_text_bytes &&
            sanitizeMetadataText(*text).disposition == MetadataTextDisposition::Unchanged);
}
bool validEdit(const SongEdit& edit) {
    const auto valid_number = [](const auto& number) { return !number || *number <= SongEdits::maximum_number; };
    return !edit.empty() && validText(edit.title) && validText(edit.artist) && validText(edit.album) &&
           valid_number(edit.track_number) && valid_number(edit.year);
}
void write(QJsonObject& object, const SongEdit& edit) {
    const auto text = [&](const char* name, const std::optional<std::string>& value) {
        if (value)
            object.insert(QLatin1StringView{name}, QString::fromStdString(*value));
    };
    const auto number = [&](const char* name, const std::optional<std::uint32_t>& value) {
        if (value)
            object.insert(QLatin1StringView{name}, static_cast<qint64>(*value));
    };
    text("title", edit.title);
    text("artist", edit.artist);
    text("album", edit.album);
    number("trackNumber", edit.track_number);
    number("year", edit.year);
}
// Empty result: not an edit this app writes.
std::optional<SongEdit> readEdit(const QJsonObject& object) {
    bool valid = true;
    SongEdit edit;
    const auto text = [&](const char* name, std::optional<std::string>& field) {
        const auto value = object.value(QLatin1StringView{name});
        if (value.isString())
            field = value.toString().toStdString();
        else
            valid = valid && value.isUndefined();
    };
    const auto number = [&](const char* name, std::optional<std::uint32_t>& field) {
        const auto value = object.value(QLatin1StringView{name});
        if (const auto whole = value.toInteger(-1); whole >= 0 && whole <= SongEdits::maximum_number)
            field = static_cast<std::uint32_t>(whole);
        else
            valid = valid && value.isUndefined();
    };
    text("title", edit.title);
    text("artist", edit.artist);
    text("album", edit.album);
    number("trackNumber", edit.track_number);
    number("year", edit.year);
    return valid && validEdit(edit) ? std::optional{edit} : std::nullopt;
}
bool validJob(const QString& job_id) { return !job_id.isEmpty() && job_id.size() <= 80; }
} // namespace

class SongEdits::Extractor final : public MetadataExtractor {
  public:
    Extractor(std::shared_ptr<const MetadataExtractor> files, std::shared_ptr<const Overlay> overlay)
        : files_(std::move(files)), overlay_(std::move(overlay)) {}
    [[nodiscard]] MetadataReadResult read(const std::filesystem::path& path,
                                          const MetadataReadCancellation& should_cancel = {}) const override {
        auto result = files_->read(path, should_cancel);
        if (auto* const track = std::get_if<TrackMetadata>(&result))
            if (const auto edit = overlay_->find(songKey(path))) {
                edit->applyTo(track->tags);
                if (edit->title)
                    track->display_title = track->tags.title.value_or(utf8(path.stem()));
            }
        return result;
    }

  private:
    std::shared_ptr<const MetadataExtractor> files_;
    std::shared_ptr<const Overlay> overlay_;
};

SongEdits::SongEdits(QString config_directory, std::shared_ptr<const MetadataExtractor> files, SongTagWriter writer,
                     SongEditsOptions options, QObject* parent)
    : QObject(parent), path_(QDir(config_directory).filePath(QStringLiteral("song-edits.json"))),
      files_(std::move(files)), writer_(std::move(writer)), overlay_(std::make_shared<Overlay>()) {
    load();
    connect(&worker_, &QFutureWatcher<Written>::finished, this, [this] {
        writing_ = false;
        finish(worker_.result());
        next();
    });
    retry_.setSingleShot(true);
    retry_.setInterval(options.retry);
    connect(&retry_, &QTimer::timeout, this, [this] {
        waiting_.clear();
        next();
    });
    start_.setSingleShot(true);
    start_.setInterval(0);
    connect(&start_, &QTimer::timeout, this, [this] { next(); });
    resume();
}

SongEdits::~SongEdits() {
    worker_.disconnect(this);
    blockSignals(true);
    const auto close = [this](const Written& written) {
        if (written.status == SongTagWriteStatus::Written)
            finish(written);
        else
            waiting_.insert(written.key);
    };
    if (writing_) {
        worker_.waitForFinished();
        close(worker_.result());
    }
    const auto songs = songs_;
    for (const auto& song : songs)
        if (!waiting_.contains(song.key))
            close({song.key, song.edit, writer_(song.path, song.edit)});
}

std::unique_ptr<MetadataExtractor> SongEdits::extractor() const {
    return std::make_unique<Extractor>(files_, overlay_);
}

void SongEdits::setHeld(Held held) { held_ = std::move(held); }

bool SongEdits::sameSong(const Path& left, const Path& right) { return songKey(left) == songKey(right); }

void SongEdits::resume() {
    if (!songs_.empty() && !writing_)
        start_.start();
}

bool SongEdits::editSong(const Path& path, const SongEdit& edit) {
    if (path.empty() || !validEdit(edit))
        return false;
    const auto key = songKey(path);
    auto song = std::ranges::find(songs_, key, &Song::key);
    if (song == songs_.end()) {
        if (songs_.size() == maximum_entries)
            return false;
        song = songs_.insert(songs_.end(), {path, key, {}});
    }
    song->edit.add(edit);
    overlay_->set(key, song->edit);
    waiting_.remove(key);
    save();
    emit songChanged(pathText(path));
    resume();
    return true;
}

bool SongEdits::editDownload(const QString& job_id, const SongEdit& edit, const bool filed) {
    if (!validJob(job_id) || !validEdit(edit))
        return false;
    auto download = find(job_id);
    if (download == downloads_.end()) {
        // The oldest one is most likely off the list, or at least already in its file.
        if (downloads_.size() == maximum_entries)
            downloads_.erase(downloads_.begin());
        download = downloads_.insert(downloads_.end(), {job_id, {}, true});
    }
    download->edit.add(edit);
    download->filed = download->filed && filed;
    save();
    emit downloadsChanged();
    return true;
}

SongEdit SongEdits::downloadEdit(const QString& job_id) const {
    const auto download = std::ranges::find(downloads_, job_id, &Download::job_id);
    return download == downloads_.end() ? SongEdit{} : download->edit;
}

QHash<QString, QString> SongEdits::downloadTitles() const {
    QHash<QString, QString> titles;
    for (const auto& download : downloads_)
        if (download.edit.title && !download.edit.title->empty())
            titles.insert(download.job_id, QString::fromStdString(*download.edit.title));
    return titles;
}

void SongEdits::copyDownload(const QString& old_job_id, const QString& new_job_id) {
    if (const auto edit = downloadEdit(old_job_id); !edit.empty())
        static_cast<void>(editDownload(new_job_id, edit));
}

bool SongEdits::hasDownloadsWaiting() const { return !std::ranges::all_of(downloads_, &Download::filed); }

void SongEdits::downloaded(const QString& job_id, const Path& path) {
    const auto download = find(job_id);
    if (download == downloads_.end() || download->filed)
        return;
    const auto edit = download->edit;
    download->filed = true;
    // Saves both: the edit of the song and the download that gave it.
    if (!editSong(path, edit))
        save();
}

void SongEdits::forget(const Path& path) {
    const auto key = songKey(path);
    if (std::erase_if(songs_, [&](const Song& song) { return song.key == key; }) == 0)
        return;
    overlay_->remove(key);
    save();
}

void SongEdits::forgetDownload(const QString& job_id) {
    if (std::erase_if(downloads_, [&](const Download& download) { return download.job_id == job_id; }) == 0)
        return;
    save();
    emit downloadsChanged();
}

std::vector<SongEdits::Download>::iterator SongEdits::find(const QString& job_id) {
    return std::ranges::find(downloads_, job_id, &Download::job_id);
}

void SongEdits::next() {
    if (writing_)
        return;
    const auto song = std::ranges::find_if(songs_, [this](const Song& candidate) {
        return !waiting_.contains(candidate.key) && !(held_ && held_(candidate.path));
    });
    if (song == songs_.end())
        return;
    writing_ = true;
    worker_.setFuture(QtConcurrent::run([writer = writer_, path = song->path, key = song->key, edit = song->edit] {
        return Written{key, edit, writer(path, edit)};
    }));
}

void SongEdits::finish(const Written& written) {
    const auto song = std::ranges::find(songs_, written.key, &Song::key);
    if (song == songs_.end())
        return;
    switch (written.status) {
    case SongTagWriteStatus::InUse:
    case SongTagWriteStatus::Missing:
        waiting_.insert(written.key);
        retry_.start();
        return;
    case SongTagWriteStatus::Written:
        // Changed again meanwhile: the file still lacks the newer part.
        if (song->edit == written.edit) {
            const auto path = pathText(song->path);
            overlay_->remove(written.key);
            songs_.erase(song);
            save();
            emit songChanged(path);
        }
        return;
    case SongTagWriteStatus::Unsupported:
    case SongTagWriteStatus::Refused:
        break;
    }
    const auto path = pathText(song->path);
    overlay_->remove(written.key);
    songs_.erase(song);
    save();
    emit songChanged(path);
    emit refused(path);
}

void SongEdits::load() {
    QFile file(path_);
    if (!file.open(QIODevice::ReadOnly))
        return;
    const auto bytes = file.read(maximum_file_size + 1);
    if (bytes.size() > maximum_file_size)
        return;
    const auto root = QJsonDocument::fromJson(bytes).object();
    const auto version = root.value(QStringLiteral("schemaVersion"));
    writable_ = !(version.isDouble() && version.toDouble() > 1);
    if (version.toDouble() != 1 || !detail::strictJsonPreflight(bytes))
        return;
    for (const auto& value : root.value(QStringLiteral("songs")).toArray()) {
        const auto object = value.toObject();
        const auto path = pathOf(object.value(QStringLiteral("path")).toString());
        const auto edit = readEdit(object);
        const auto key = songKey(path);
        if (!edit || !path.is_absolute() || songs_.size() == maximum_entries ||
            std::ranges::find(songs_, key, &Song::key) != songs_.end())
            continue;
        songs_.push_back({path, key, *edit});
        overlay_->set(key, *edit);
    }
    for (const auto& value : root.value(QStringLiteral("downloads")).toArray()) {
        const auto object = value.toObject();
        const auto job_id = object.value(QStringLiteral("jobId")).toString();
        const auto edit = readEdit(object);
        if (edit && validJob(job_id) && downloads_.size() < maximum_entries && find(job_id) == downloads_.end())
            downloads_.push_back({job_id, *edit, object.value(QStringLiteral("filed")).toBool()});
    }
}

void SongEdits::save() const {
    if (!writable_)
        return;
    QJsonArray songs;
    for (const auto& song : songs_) {
        QJsonObject object{{QStringLiteral("path"), pathText(song.path)}};
        write(object, song.edit);
        songs.append(object);
    }
    QJsonArray downloads;
    for (const auto& download : downloads_) {
        QJsonObject object{{QStringLiteral("jobId"), download.job_id}, {QStringLiteral("filed"), download.filed}};
        write(object, download.edit);
        downloads.append(object);
    }
    const auto bytes = QJsonDocument(QJsonObject{{QStringLiteral("schemaVersion"), 1},
                                                 {QStringLiteral("songs"), songs},
                                                 {QStringLiteral("downloads"), downloads}})
                           .toJson(QJsonDocument::Compact);
    // Losing this write costs only the edits that are not in their files when the app closes.
    QSaveFile file(path_);
    file.setDirectWriteFallback(false);
    if (!QDir{}.mkpath(QFileInfo(path_).absolutePath()) || !file.open(QIODevice::WriteOnly) ||
        file.write(bytes) != bytes.size() || !file.commit())
        qWarning("The song information edits could not be saved");
}

} // namespace music_player::m0
