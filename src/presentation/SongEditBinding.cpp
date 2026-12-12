#include "SongEditBinding.hpp"
#include "m0/domain/LocalLibrary.hpp"
#include "m0/domain/MetadataSanitization.hpp"

#include <QtConcurrent/QtConcurrentRun>

#include <algorithm>
#include <utility>
#include <variant>

namespace music_player::m0 {
namespace {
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
bool isMp3(const std::filesystem::path& path) {
    return pathText(path.extension()).compare(QStringLiteral(".mp3"), Qt::CaseInsensitive) == 0;
}
QString textOf(const std::optional<std::string>& value) {
    return QString::fromStdString(value.value_or(std::string{}));
}
QString textOf(const std::optional<std::uint32_t>& value) { return value ? QString::number(*value) : QString{}; }
// Fills the edit when the field was changed; false when it cannot be saved.
bool change(const QString& was, const QString& is, std::optional<std::string>& edit) {
    if (is == was)
        return true;
    const auto clean = sanitizeMetadataText(is.toStdString()).text;
    if (clean.size() > maximum_library_text_bytes)
        return false;
    if (QString::fromStdString(clean) != was)
        edit = clean;
    return true;
}
bool change(const QString& was, const QString& typed, std::optional<std::uint32_t>& edit) {
    const auto is = typed.trimmed();
    if (is == was)
        return true;
    if (is.isEmpty()) {
        edit = 0;
        return true;
    }
    const auto number =
        std::ranges::all_of(is, [](const QChar digit) { return digit >= u'0' && digit <= u'9'; }) ? is.toUInt() : 0;
    if (number == 0 || number > SongEdits::maximum_number)
        return false;
    edit = number;
    return true;
}
} // namespace

SongEditBinding::SongEditBinding(SongEdits& edits, QObject* parent)
    : QObject(parent), edits_(edits), reader_(edits.extractor()) {
    connect(&reading_, &QFutureWatcher<std::optional<MetadataTags>>::finished, this, [this] {
        if (!abandoned_)
            return;
        abandoned_.reset();
        if (const auto tags = reading_.result()) {
            open(*tags);
            return;
        }
        const auto name = fileName();
        path_.clear();
        report(tr("Não foi possível abrir as informações de “%1”.").arg(name));
    });
    connect(&edits_, &SongEdits::refused, this, [this](const QString& path) {
        // The download it came from goes by the name in the file again.
        for (const auto& song : downloads())
            if (!song.mp3.empty() && SongEdits::sameSong(song.mp3, pathOf(path)))
                edits_.forgetDownload(QString::fromStdString(song.job_id));
        report(tr("Não foi possível mudar as informações de “%1”. O arquivo pode estar protegido contra gravação.")
                   .arg(pathText(pathOf(path).stem())));
    });
    connect(&reading_many_, &QFutureWatcher<std::vector<std::optional<MetadataTags>>>::finished, this, [this] {
        if (!abandoned_many_)
            return;
        abandoned_many_.reset();
        const auto read = reading_many_.result();
        auto songs = std::exchange(many_, {});
        std::vector<ManySong> opened;
        int skipped = many_skipped_;
        for (std::size_t index = 0; index < songs.size(); ++index) {
            auto& song = songs[index];
            if (!song.job_id.isEmpty()) {
                opened.push_back(std::move(song));
            } else if (index < read.size() && read[index]) {
                const auto& tags = *read[index];
                song.form = {textOf(tags.title), textOf(tags.artist), textOf(tags.album), textOf(tags.year),
                             textOf(tags.track_number)};
                opened.push_back(std::move(song));
            } else {
                ++skipped;
            }
        }
        openMany(std::move(opened), skipped);
    });
    // A download edited after its file arrived.
    connect(&edits_, &SongEdits::downloadsChanged, this, [this] { refreshDownloads(); });
}

SongEditBinding::~SongEditBinding() {
    abandonReading();
    if (abandoned_many_)
        abandoned_many_->store(true);
}

void SongEditBinding::setDownloads(Downloads downloads) { downloads_ = std::move(downloads); }

void SongEditBinding::setQueue(Queue queue) { queue_ = std::move(queue); }

std::vector<DownloadSong> SongEditBinding::downloads() const {
    return downloads_ ? downloads_() : std::vector<DownloadSong>{};
}

void SongEditBinding::refreshDownloads() {
    if (edits_.hasDownloadsWaiting())
        for (const auto& song : downloads())
            if (song.confirmed)
                edits_.downloaded(QString::fromStdString(song.job_id), song.mp3);
    // An import just confirmed lets go of its file.
    edits_.resume();
}

bool SongEditBinding::importing(const Path& path) const {
    return std::ranges::any_of(downloads(), [&](const DownloadSong& song) {
        return !song.confirmed && !song.mp3.empty() && SongEdits::sameSong(song.mp3, path);
    });
}

QString SongEditBinding::title() const { return form_.title; }
QString SongEditBinding::artist() const { return form_.artist; }
QString SongEditBinding::album() const { return form_.album; }
QString SongEditBinding::year() const { return form_.year; }
QString SongEditBinding::track() const { return form_.track; }
QString SongEditBinding::fileName() const { return pathText(path_.stem()); }
QString SongEditBinding::problem() const { return problem_; }

QString SongEditBinding::queuedFile(const QString& occurrence_id) const {
    return queue_ ? queue_(occurrence_id) : QString{};
}

bool SongEditBinding::canEdit(const QString& path) const { return isMp3(pathOf(path)); }

void SongEditBinding::editFile(const QString& text) {
    const auto path = pathOf(text);
    if (!isMp3(path))
        return;
    abandonReading();
    path_ = path;
    job_id_.clear();
    abandoned_ = std::make_shared<std::atomic_bool>(false);
    reading_.setFuture(QtConcurrent::run([reader = reader_, abandoned = abandoned_, path] {
        const auto result = reader->read(path, [abandoned] { return abandoned->load(); });
        const auto* const track = std::get_if<TrackMetadata>(&result);
        return track ? std::optional{track->tags} : std::nullopt;
    }));
}

void SongEditBinding::editDownload(const QString& job_id) {
    abandonReading();
    const auto songs = downloads();
    const auto song = std::ranges::find(songs, job_id.toStdString(), &DownloadSong::job_id);
    if (song == songs.end()) {
        report(tr("O arquivo deste download não foi encontrado."));
        return;
    }
    if (song->confirmed) {
        editFile(pathText(song->mp3));
        return;
    }
    path_.clear();
    job_id_ = job_id;
    MetadataTags tags{.title = song->title, .artist = song->artist};
    edits_.downloadEdit(job_id).applyTo(tags);
    open(tags);
}

void SongEditBinding::open(const MetadataTags& tags) {
    form_ = {textOf(tags.title), textOf(tags.artist), textOf(tags.album), textOf(tags.year), textOf(tags.track_number)};
    emit opened();
}

void SongEditBinding::abandonReading() {
    if (abandoned_)
        abandoned_->store(true);
    abandoned_.reset();
}

QStringList SongEditBinding::save(const QString& title, const QString& artist, const QString& album,
                                  const QString& year, const QString& track) {
    if (path_.empty() && job_id_.isEmpty())
        return {};
    SongEdit edit;
    QStringList invalid;
    const auto check = [&](const char* name, const bool valid) {
        if (!valid)
            invalid.push_back(QLatin1StringView{name});
    };
    check("title", change(form_.title, title, edit.title));
    check("artist", change(form_.artist, artist, edit.artist));
    check("album", change(form_.album, album, edit.album));
    check("year", change(form_.year, year, edit.year));
    check("track", change(form_.track, track, edit.track_number));
    if (!invalid.isEmpty())
        return invalid;
    const auto path = std::exchange(path_, {});
    const auto job_id = std::exchange(job_id_, {});
    if (edit.empty())
        return {};
    const bool saved = path.empty() ? edits_.editDownload(job_id, edit) : edits_.editSong(path, edit);
    if (!saved) {
        report(tr("Não foi possível guardar a mudança. Tente de novo mais tarde."));
    } else if (!path.empty()) {
        // The download it came from shows the same name in the list.
        for (const auto& song : downloads())
            if (!song.mp3.empty() && SongEdits::sameSong(song.mp3, path))
                static_cast<void>(edits_.editDownload(QString::fromStdString(song.job_id), edit, true));
    }
    return {};
}

void SongEditBinding::editMany(const QStringList& files, const QStringList& job_ids) {
    if (abandoned_many_)
        abandoned_many_->store(true);
    abandoned_many_.reset();
    std::vector<ManySong> songs;
    int skipped = 0;
    const auto add_file = [&](const Path& path) {
        if (!isMp3(path)) {
            ++skipped;
            return;
        }
        if (std::ranges::none_of(songs, [&](const ManySong& song) { return SongEdits::sameSong(song.path, path); }))
            songs.push_back({.path = path});
    };
    for (const auto& file : files)
        add_file(pathOf(file));
    const auto list = downloads();
    for (const auto& job_id : job_ids) {
        const auto song = std::ranges::find(list, job_id.toStdString(), &DownloadSong::job_id);
        if (song == list.end())
            continue;
        if (song->confirmed) {
            add_file(song->mp3);
            continue;
        }
        MetadataTags tags{.title = song->title, .artist = song->artist};
        edits_.downloadEdit(job_id).applyTo(tags);
        songs.push_back({.job_id = job_id,
                         .form = {textOf(tags.title), textOf(tags.artist), textOf(tags.album), textOf(tags.year),
                                  textOf(tags.track_number)}});
    }
    std::vector<Path> paths;
    for (const auto& song : songs)
        paths.push_back(song.path);
    many_ = std::move(songs);
    many_skipped_ = skipped;
    abandoned_many_ = std::make_shared<std::atomic_bool>(false);
    reading_many_.setFuture(QtConcurrent::run([reader = reader_, abandoned = abandoned_many_, paths] {
        std::vector<std::optional<MetadataTags>> read;
        for (const auto& path : paths) {
            if (path.empty() || abandoned->load()) {
                read.emplace_back();
                continue;
            }
            const auto result = reader->read(path, [abandoned] { return abandoned->load(); });
            const auto* const track = std::get_if<TrackMetadata>(&result);
            read.push_back(track ? std::optional{track->tags} : std::nullopt);
        }
        return read;
    }));
}

void SongEditBinding::openMany(std::vector<ManySong> songs, const int skipped) {
    many_ = std::move(songs);
    many_skipped_ = skipped;
    // A form with no song to change would only be closed again.
    if (many_.empty()) {
        report(tr("Nenhuma das músicas escolhidas pode ter as informações editadas. Só arquivos MP3 encontrados no "
                  "computador podem."));
        return;
    }
    const auto common = [&](QString Form::* field, bool& varies) {
        varies = false;
        if (many_.empty())
            return QString{};
        const auto& first = many_.front().form.*field;
        varies = std::ranges::any_of(many_, [&](const ManySong& song) { return song.form.*field != first; });
        return varies ? QString{} : first;
    };
    many_form_ = {};
    many_form_.artist = common(&Form::artist, artist_varies_);
    many_form_.album = common(&Form::album, album_varies_);
    many_form_.year = common(&Form::year, year_varies_);
    emit openedMany();
}

QStringList SongEditBinding::saveMany(const QVariantMap& fields) {
    if (abandoned_many_ || many_.empty())
        return {};
    const auto typed = [&](const char* name) {
        const auto found = fields.constFind(QLatin1StringView{name});
        return found == fields.cend() ? std::optional<QString>{} : std::optional{found->toString()};
    };
    const auto artist = typed("artist");
    const auto album = typed("album");
    const auto year = typed("year");
    // Checked once against nothing, so a value is refused the same way for every song.
    QStringList invalid;
    SongEdit probe;
    if (artist && !change(QString{}, *artist, probe.artist))
        invalid.push_back(QStringLiteral("artist"));
    if (album && !change(QString{}, *album, probe.album))
        invalid.push_back(QStringLiteral("album"));
    if (year && !change(QString{}, *year, probe.year))
        invalid.push_back(QStringLiteral("year"));
    if (!invalid.isEmpty())
        return invalid;
    const auto songs = std::exchange(many_, {});
    bool failed = false;
    const auto list = downloads();
    for (const auto& song : songs) {
        SongEdit edit;
        if (artist)
            static_cast<void>(change(song.form.artist, *artist, edit.artist));
        if (album)
            static_cast<void>(change(song.form.album, *album, edit.album));
        if (year)
            static_cast<void>(change(song.form.year, *year, edit.year));
        if (edit.empty())
            continue;
        if (!song.job_id.isEmpty()) {
            failed = !edits_.editDownload(song.job_id, edit) || failed;
            continue;
        }
        if (!edits_.editSong(song.path, edit)) {
            failed = true;
            continue;
        }
        // The download it came from shows the same in the list.
        for (const auto& download : list)
            if (!download.mp3.empty() && SongEdits::sameSong(download.mp3, song.path))
                static_cast<void>(edits_.editDownload(QString::fromStdString(download.job_id), edit, true));
    }
    if (failed)
        report(tr("Algumas músicas não puderam ser guardadas. Tente de novo mais tarde."));
    return {};
}

void SongEditBinding::report(QString problem) {
    problem_ = std::move(problem);
    emit problemChanged();
}

void SongEditBinding::dismissProblem() {
    if (!problem_.isEmpty())
        report({});
}

} // namespace music_player::m0
