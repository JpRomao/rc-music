#include "LibraryBinding.hpp"
#include "LibraryArtworkIndex.hpp"
#include "LibraryListModel.hpp"
#include "m0/domain/MetadataSanitization.hpp"
#include "m0/ports/AudioFileLocator.hpp"
#include "m0/ports/LibraryStore.hpp"
#include "m0/ports/MetadataExtractor.hpp"

#include <QFutureWatcher>
#include <QPointer>
#include <QtConcurrent/QtConcurrentRun>

#include <algorithm>
#include <atomic>
#include <functional>
#include <map>
#include <optional>
#include <set>
#include <unordered_set>
#include <utility>
#include <variant>

namespace music_player::m0 {
namespace {
struct Job final {
    bool loading{};
    LibraryLoadResult loaded{};
    LibrarySaveStatus saved{LibrarySaveStatus::Failed};
    LibrarySnapshot written{};
};
struct Buffered final {
    LibraryBinding::Paths paths;
    bool seed{};
    std::string job_id{}; // Non-empty: one published download.
};
// Admissions held while the catalog is unreadable stay bounded.
constexpr std::size_t maximum_buffered_paths = maximum_library_records;
constexpr std::size_t metadata_batch = 64;

struct MetadataUpdate final {
    std::uint64_t id{};
    std::filesystem::path path{};
    std::optional<LibraryMetadata> metadata{};
    bool available{true};
    bool read{};
};
// Library text must stay in the canonical single-line form and within its limit.
std::string libraryText(const std::optional<std::string>& value) {
    if (!value)
        return {};
    auto sanitized = sanitizeMetadataText(*value);
    if (sanitized.disposition == MetadataTextDisposition::Empty ||
        sanitized.disposition == MetadataTextDisposition::InvalidEncoding ||
        sanitized.text.size() > maximum_library_text_bytes ||
        sanitizeMetadataText(sanitized.text).disposition != MetadataTextDisposition::Unchanged)
        return {};
    return std::move(sanitized.text);
}
std::vector<MetadataUpdate> readMetadata(const std::shared_ptr<const MetadataExtractor>& extractor,
                                         const std::vector<std::pair<std::uint64_t, std::filesystem::path>>& batch,
                                         const std::shared_ptr<std::atomic_bool>& cancel) {
    std::vector<MetadataUpdate> updates;
    for (const auto& [id, path] : batch) {
        if (cancel->load())
            break;
        MetadataReadResult result = MetadataReadError{};
        try {
            result = extractor->read(path, [cancel] { return cancel->load(); });
        } catch (...) {
        }
        MetadataUpdate update{.id = id, .path = path};
        if (const auto* track = std::get_if<TrackMetadata>(&result)) {
            const auto duration = track->audio.duration_ms;
            update.read = true;
            update.metadata = LibraryMetadata{
                .title = libraryText(track->tags.title),
                .artist = libraryText(track->tags.artist),
                .album = libraryText(track->tags.album),
                // 0 marks "read, duration unknown" so the file is not read on every start.
                .duration_ms = duration && *duration > 0 ? static_cast<std::uint64_t>(*duration) : 0,
            };
        } else {
            const auto code = std::get<MetadataReadError>(result).code;
            if (code == MetadataReadErrorCode::Cancelled)
                break;
            // Unreachable files are marked unavailable; unreadable formats stay listed.
            update.available = code != MetadataReadErrorCode::SourceUnavailable;
            if (update.available)
                update.metadata = LibraryMetadata{.duration_ms = 0};
        }
        updates.push_back(std::move(update));
    }
    return updates;
}
} // namespace

static std::optional<std::uint64_t> recordId(const QString& text) {
    bool valid{};
    const auto id = text.toULongLong(&valid);
    if (!valid || id == 0 || QString::number(id) != text)
        return {};
    return id;
}

struct LibraryBinding::Impl final {
    LibraryBinding& owner;
    std::shared_ptr<LibraryStore> store;
    QueueAppender appender;
    LibraryListModel model;
    LibraryListModel recent;
    QString filter;
    LocalLibrary confirmed;
    // Confirmed catalog plus admissions not yet acknowledged by the store.
    std::optional<LocalLibrary> working;
    std::vector<Buffered> buffered;
    std::size_t buffered_paths{};
    QFutureWatcher<Job> watcher;
    QString notice;
    bool notice_problem{};
    QueuePlayer queue_player;
    std::optional<std::filesystem::path> now_playing;
    QString playing_id;
    // Confirmed record IDs by exact native path, rebuilt when the catalog changes.
    std::map<std::filesystem::path::string_type, std::uint64_t> id_by_path;
    int playing_lookups{};
    bool busy{}, ready{}, seed_allowed{}, save_failed{}, stopping{};
    std::shared_ptr<const MetadataExtractor> extractor;
    QFutureWatcher<std::vector<MetadataUpdate>> metadata_watcher;
    std::shared_ptr<std::atomic_bool> cancel_reads = std::make_shared<std::atomic_bool>(false);
    std::unordered_set<std::uint64_t> attempted;
    // Files to read again (refreshSources).
    std::set<std::filesystem::path::string_type> stale;
    bool reading{};
    AudioFileLocator* locator{};
    PlaylistAppender playlist_appender;
    PlaylistCreator playlist_creator;
    std::shared_ptr<LibraryArtworkIndex> artwork_index;
    QString artwork_base;
    std::uint64_t locate_generation{};
    bool locating{};

    Impl(LibraryBinding& q, std::shared_ptr<LibraryStore> source, QueueAppender append)
        : owner(q), store(std::move(source)), appender(std::move(append)) {
        QObject::connect(&watcher, &QFutureWatcher<Job>::finished, &owner, [this] { finished(); });
        QObject::connect(&metadata_watcher, &QFutureWatcher<std::vector<MetadataUpdate>>::finished, &owner,
                         [this] { metadataRead(); });
    }
    void enrich() {
        if (stopping || reading || !ready || !extractor)
            return;
        std::vector<std::pair<std::uint64_t, std::filesystem::path>> batch;
        for (const auto& record : (working ? *working : confirmed).snapshot().records) {
            if (batch.size() == metadata_batch)
                break;
            const bool again = stale.erase(record.source_path.native()) != 0;
            if (!again && ((record.duration_ms && record.available) || attempted.contains(record.id)))
                continue;
            attempted.insert(record.id);
            batch.emplace_back(record.id, record.source_path);
        }
        // Files the library does not know have nothing to refresh.
        if (batch.size() < metadata_batch)
            stale.clear();
        if (batch.empty())
            return;
        reading = true;
        metadata_watcher.setFuture(QtConcurrent::run(
            [reader = extractor, batch, cancel = cancel_reads] { return readMetadata(reader, batch, cancel); }));
    }
    void metadataRead() {
        reading = false;
        if (stopping)
            return;
        auto candidate = working ? *working : confirmed;
        for (const auto& update : metadata_watcher.result()) {
            const auto* record = candidate.find(update.id);
            // Removed or relocated while reading: the result belongs to another file.
            if (!record || record->source_path.native() != update.path.native())
                continue;
            // A file that cannot be read now keeps what an earlier reading found.
            if (update.metadata && (update.read || !record->duration_ms)) {
                const LibraryMetadata current{record->title, record->artist, record->album, record->duration_ms};
                if (!(current == *update.metadata))
                    static_cast<void>(candidate.setMetadata(update.id, *update.metadata));
            }
            if (candidate.find(update.id)->available != update.available)
                static_cast<void>(candidate.setAvailable(update.id, update.available));
        }
        working = std::move(candidate);
        if (!unsaved())
            working.reset();
        // Enrichment never retries a failed write by itself.
        if (!save_failed)
            save();
        enrich();
        emit owner.changed();
    }
    void say(QString text, const bool problem = false) {
        notice = std::move(text);
        notice_problem = problem;
    }
    // The record of the file now playing, by exact native path (confirmed catalog only).
    void refreshPlaying() {
        ++playing_lookups;
        QString id;
        if (now_playing)
            if (const auto found = id_by_path.find(now_playing->native()); found != id_by_path.end())
                id = QString::number(found->second);
        if (id == playing_id)
            return;
        playing_id = std::move(id);
        emit owner.playingRecordIdChanged();
    }
    bool unsaved() const { return working && !(working->snapshot() == confirmed.snapshot()); }

    void apply(const Paths& paths, const std::string& job_id = {}) {
        auto candidate = working ? *working : confirmed;
        const auto admitted = job_id.empty() ? candidate.admit(paths) : candidate.admitDownload(paths.front(), job_id);
        if (!admitted) {
            say(LibraryBinding::tr("Não foi possível adicionar à biblioteca. Ela chegou ao limite ou o caminho do "
                                   "arquivo é inválido."),
                true);
            return;
        }
        working = std::move(candidate);
        if (!unsaved())
            working.reset();
    }
    void accept(Paths paths, const bool seed, std::string job_id = {}) {
        if (stopping || paths.empty())
            return;
        if (!ready) {
            if (paths.size() > maximum_buffered_paths - buffered_paths)
                return;
            buffered_paths += paths.size();
            buffered.push_back({std::move(paths), seed, std::move(job_id)});
            return;
        }
        if (seed && !seed_allowed)
            return;
        apply(paths, job_id);
        if (!unsaved())
            return emit owner.changed();
        // New ingress is a fresh attempt, even after an earlier failure.
        save_failed = false;
        save();
        enrich();
        emit owner.changed();
    }
    void save() {
        if (stopping || busy || !ready || !unsaved() || !store)
            return;
        const auto snapshot = working->snapshot();
        const auto retained = store;
        busy = true;
        watcher.setFuture(QtConcurrent::run([retained, snapshot] {
            Job result;
            result.written = snapshot;
            try {
                result.saved = retained->save(snapshot);
            } catch (...) {
            }
            return result;
        }));
    }
    bool load() {
        if (stopping || busy || !store)
            return false;
        const auto retained = store;
        busy = true;
        say(LibraryBinding::tr("Carregando a biblioteca…"));
        watcher.setFuture(QtConcurrent::run([retained] {
            Job result;
            result.loading = true;
            try {
                result.loaded = retained->load();
            } catch (...) {
                result.loaded.status = LibraryLoadStatus::Unavailable;
            }
            return result;
        }));
        emit owner.changed();
        return true;
    }
    void finished() {
        auto result = watcher.result();
        busy = false;
        if (result.loading)
            loaded(std::move(result.loaded));
        else
            saved(result.saved, result.written);
        // The list shows confirmed records only. One copy of the catalog serves every projection below.
        const auto snapshot = confirmed.snapshot();
        model.setRecords(snapshot.records);
        std::vector<LibraryRecord> newest(
            std::min(snapshot.records.size(), static_cast<std::size_t>(LibraryBinding::recentLimit)));
        std::ranges::partial_sort_copy(snapshot.records, newest, std::greater<>{}, &LibraryRecord::id,
                                       &LibraryRecord::id);
        recent.setRecords(newest);
        id_by_path.clear();
        for (const auto& record : snapshot.records)
            id_by_path.emplace(record.source_path.native(), record.id);
        refreshPlaying();
        if (artwork_index)
            artwork_index->update(snapshot);
        // A failure waits for new ingress or an explicit retry; it never loops.
        if (!stopping && !save_failed)
            save();
        enrich();
        emit owner.changed();
    }
    void located(const std::uint64_t generation, const std::uint64_t id, const std::filesystem::path& original,
                 const AudioFileLocationResult& result) {
        if (generation != locate_generation || !locating)
            return; // Cancelled or superseded.
        locating = false;
        if (stopping)
            return;
        if (result.status == AudioFileLocationStatus::Selected) {
            auto candidate = working ? *working : confirmed;
            const auto* record = candidate.find(id);
            // Removed or moved again while the dialog was open: the answer is stale.
            if (record && record->source_path.native() == original.native()) {
                switch (candidate.relocate(id, result.source_path)) {
                case LibraryRelocation::Relocated:
                    working = std::move(candidate);
                    if (!unsaved())
                        working.reset();
                    save_failed = false;
                    save();
                    say(LibraryBinding::tr("Arquivo localizado. A faixa continua no mesmo lugar da biblioteca."));
                    break;
                case LibraryRelocation::Conflict:
                    say(LibraryBinding::tr("Esse arquivo já está na biblioteca como outra faixa. Nada foi "
                                           "alterado."),
                        true);
                    break;
                default:
                    say(LibraryBinding::tr("Esse arquivo não pode ser usado. Escolha outro."), true);
                    break;
                }
            }
        } else if (result.status == AudioFileLocationStatus::Failed) {
            say(LibraryBinding::tr("Não foi possível abrir a janela de arquivos. Tente novamente."), true);
        }
        emit owner.changed();
    }
    void loaded(LibraryLoadResult result) {
        const auto status = result.status;
        const bool usable = (status == LibraryLoadStatus::Loaded || status == LibraryLoadStatus::RecoveredFromBackup ||
                             status == LibraryLoadStatus::Missing) &&
                            confirmed.restore(std::move(result.snapshot));
        if (!usable) {
            say(status == LibraryLoadStatus::FutureVersion
                    ? LibraryBinding::tr("A biblioteca foi salva por uma versão mais nova do RC Music. "
                                         "Nada foi alterado.")
                    : LibraryBinding::tr("Não foi possível carregar a biblioteca. Nada foi alterado. "
                                         "Tente novamente."),
                true);
            return;
        }
        ready = true;
        // Only the very first use may adopt the existing queue and playlists.
        seed_allowed = status == LibraryLoadStatus::Missing;
        say(status == LibraryLoadStatus::RecoveredFromBackup
                ? LibraryBinding::tr("Biblioteca recuperada da cópia de segurança.")
                : LibraryBinding::tr("Sua biblioteca está pronta."));
        auto pending = std::move(buffered);
        buffered.clear();
        buffered_paths = 0;
        for (auto& batch : pending)
            if (!batch.seed || seed_allowed)
                apply(batch.paths, batch.job_id);
    }
    void saved(const LibrarySaveStatus status, LibrarySnapshot written) {
        if (status == LibrarySaveStatus::Saved) {
            static_cast<void>(confirmed.restore(std::move(written)));
            if (!unsaved())
                working.reset();
            say(LibraryBinding::tr("Biblioteca salva."));
            return;
        }
        save_failed = true;
        say(status == LibrarySaveStatus::BlockedByFutureVersion
                ? LibraryBinding::tr("A biblioteca foi salva por uma versão mais nova do RC Music. Ela não "
                                     "foi alterada, e as faixas novas não foram salvas.")
                : LibraryBinding::tr("Não foi possível salvar a biblioteca. Tente novamente."),
            true);
    }
};

LibraryBinding::LibraryBinding(std::shared_ptr<LibraryStore> store, QueueAppender append_queue, QObject* parent)
    : QObject(parent), impl_(std::make_unique<Impl>(*this, std::move(store), std::move(append_queue))) {}
LibraryBinding::~LibraryBinding() {
    impl_->stopping = true;
    impl_->cancel_reads->store(true);
    impl_->metadata_watcher.waitForFinished();
    impl_->watcher.waitForFinished();
}
bool LibraryBinding::start() { return !impl_->ready && impl_->load(); }
void LibraryBinding::setMetadataExtractor(std::shared_ptr<const MetadataExtractor> extractor) {
    impl_->extractor = std::move(extractor);
}
void LibraryBinding::setFileLocator(AudioFileLocator* locator) { impl_->locator = locator; }
void LibraryBinding::setPlaylistAppender(PlaylistAppender appender) { impl_->playlist_appender = std::move(appender); }
bool LibraryBinding::addToPlaylist(const QString& record_id, const QString& playlist_id) {
    const auto id = recordId(record_id);
    const auto* record = id ? impl_->confirmed.find(*id) : nullptr;
    if (!record || playlist_id.isEmpty() || !impl_->playlist_appender || impl_->stopping)
        return false;
    try {
        return impl_->playlist_appender(playlist_id, {record->source_path});
    } catch (...) {
        return false;
    }
}
void LibraryBinding::setPlaylistCreator(PlaylistCreator creator) { impl_->playlist_creator = std::move(creator); }
bool LibraryBinding::addToNewPlaylist(const QString& record_id, const QString& name) {
    const auto id = recordId(record_id);
    const auto* record = id ? impl_->confirmed.find(*id) : nullptr;
    if (!record || name.trimmed().isEmpty() || !impl_->playlist_creator || impl_->stopping)
        return false;
    try {
        return impl_->playlist_creator(name, {record->source_path});
    } catch (...) {
        return false;
    }
}
LibraryBinding::Paths LibraryBinding::knownPaths(const QStringList& record_ids) const {
    Paths paths;
    for (const auto& text : record_ids)
        if (const auto id = recordId(text))
            if (const auto* record = impl_->confirmed.find(*id))
                paths.push_back(record->source_path);
    return paths;
}
QStringList LibraryBinding::recordPaths(const QStringList& record_ids) const {
    QStringList paths;
    for (const auto& path : knownPaths(record_ids))
        paths.push_back(QString::fromStdU16String(path.u16string()));
    return paths;
}
bool LibraryBinding::enqueueMany(const QStringList& record_ids) {
    auto paths = knownPaths(record_ids);
    if (paths.empty() || !impl_->appender || impl_->stopping)
        return false;
    try {
        return impl_->appender(std::move(paths));
    } catch (...) {
        return false;
    }
}
bool LibraryBinding::addManyToPlaylist(const QStringList& record_ids, const QString& playlist_id) {
    auto paths = knownPaths(record_ids);
    if (paths.empty() || playlist_id.isEmpty() || !impl_->playlist_appender || impl_->stopping)
        return false;
    try {
        return impl_->playlist_appender(playlist_id, std::move(paths));
    } catch (...) {
        return false;
    }
}
bool LibraryBinding::addManyToNewPlaylist(const QStringList& record_ids, const QString& name) {
    auto paths = knownPaths(record_ids);
    if (paths.empty() || name.trimmed().isEmpty() || !impl_->playlist_creator || impl_->stopping)
        return false;
    try {
        return impl_->playlist_creator(name, std::move(paths));
    } catch (...) {
        return false;
    }
}
QString LibraryBinding::artworkBase() const { return impl_->artwork_index ? impl_->artwork_base : QString{}; }
void LibraryBinding::setArtworkIndex(std::shared_ptr<LibraryArtworkIndex> index, QString source_base) {
    impl_->artwork_index = std::move(index);
    impl_->artwork_base = std::move(source_base);
    if (impl_->artwork_index)
        impl_->artwork_index->update(impl_->confirmed.snapshot());
    emit changed();
}
QStringList LibraryBinding::downloadJobs() const {
    QStringList jobs;
    for (const auto& job : impl_->confirmed.snapshot().download_jobs)
        jobs.push_back(QString::fromStdString(job));
    return jobs;
}
bool LibraryBinding::canLocate() const {
    return impl_->locator && impl_->ready && !impl_->locating && !impl_->stopping;
}
bool LibraryBinding::locate(const QString& record_id) {
    const auto id = recordId(record_id);
    if (!id || !canLocate())
        return false;
    const auto* record = (impl_->working ? *impl_->working : impl_->confirmed).find(*id);
    if (!record)
        return false;
    const auto original = record->source_path;
    const auto generation = ++impl_->locate_generation;
    impl_->locating = true;
    const QPointer<LibraryBinding> alive(this);
    bool accepted{};
    try {
        accepted = impl_->locator->locate(original, [alive, generation, id = *id, original](auto result) {
            if (alive)
                alive->impl_->located(generation, id, original, result);
        });
    } catch (...) {
    }
    if (!alive)
        return false;
    if (!accepted)
        impl_->locating = false;
    emit changed();
    return accepted;
}
void LibraryBinding::cancelLocate() {
    if (!impl_->locating)
        return;
    impl_->locating = false;
    ++impl_->locate_generation;
    if (impl_->locator)
        impl_->locator->cancel();
    emit changed();
}
void LibraryBinding::admit(Paths paths) { impl_->accept(std::move(paths), false); }
void LibraryBinding::seed(Paths paths) { impl_->accept(std::move(paths), true); }
void LibraryBinding::admitDownload(std::filesystem::path path, std::string job_id) {
    if (job_id.empty())
        return impl_->accept({std::move(path)}, false);
    impl_->accept({std::move(path)}, false, std::move(job_id));
}
bool LibraryBinding::ready() const { return impl_->ready; }
bool LibraryBinding::busy() const { return impl_->busy; }
int LibraryBinding::count() const { return static_cast<int>(impl_->confirmed.snapshot().records.size()); }
bool LibraryBinding::hasPendingChange() const { return impl_->unsaved(); }
bool LibraryBinding::canRetrySave() const { return impl_->save_failed && !impl_->busy && impl_->unsaved(); }
QString LibraryBinding::statusText() const { return impl_->notice; }
LibrarySnapshot LibraryBinding::confirmedSnapshot() const { return impl_->confirmed.snapshot(); }
bool LibraryBinding::savingForExit() const {
    return impl_->busy || (impl_->ready && impl_->unsaved() && !impl_->save_failed);
}
bool LibraryBinding::retrySave() {
    if (!canRetrySave())
        return false;
    impl_->save_failed = false;
    impl_->save();
    emit changed();
    return impl_->busy;
}
QObject* LibraryBinding::model() const { return &impl_->model; }
QObject* LibraryBinding::recentModel() const { return &impl_->recent; }
QString LibraryBinding::filterText() const { return impl_->filter; }
void LibraryBinding::setFilterText(const QString& text) {
    if (text == impl_->filter)
        return;
    impl_->filter = text;
    impl_->model.setFilter(text);
    emit changed();
}
int LibraryBinding::visibleCount() const { return impl_->model.count(); }
bool LibraryBinding::playNow(const QString& record_id) {
    const auto id = recordId(record_id);
    const auto* record = id ? impl_->confirmed.find(*id) : nullptr;
    if (!record || !record->available || !impl_->queue_player || impl_->stopping)
        return false;
    try {
        return impl_->queue_player({record->source_path});
    } catch (...) {
        return false;
    }
}
void LibraryBinding::setQueuePlayer(QueuePlayer player) { impl_->queue_player = std::move(player); }
void LibraryBinding::setNowPlaying(std::optional<std::filesystem::path> path) {
    // The presenter reports on every state and position change: an unchanged file costs nothing.
    if (path == impl_->now_playing)
        return;
    impl_->now_playing = std::move(path);
    impl_->refreshPlaying();
}
int LibraryBinding::playingRecordLookups() const { return impl_->playing_lookups; }
QString LibraryBinding::playingRecordId() const { return impl_->playing_id; }
bool LibraryBinding::statusProblem() const { return impl_->notice_problem; }
QVariantMap LibraryBinding::recordForPath(const QString& path) const {
    // Exact native path against the confirmed catalog; the page calls this per row, so no I/O.
#ifdef Q_OS_WIN
    const std::filesystem::path native(path.toStdWString());
#else
    const auto utf8 = path.toUtf8();
    const std::filesystem::path native(std::string(utf8.constData(), static_cast<std::size_t>(utf8.size())));
#endif
    const auto found = impl_->id_by_path.find(native.native());
    if (found == impl_->id_by_path.end())
        return {};
    const auto* record = impl_->confirmed.find(found->second);
    if (!record)
        return {};
    const auto utf8_text = [](const std::string& value) {
        return QString::fromUtf8(value.data(), static_cast<qsizetype>(value.size()));
    };
    QString title = utf8_text(record->title);
    if (title.isEmpty()) {
#ifdef Q_OS_WIN
        title = QString::fromStdWString(record->source_path.stem().native());
#else
        title = utf8_text(record->source_path.stem().native());
#endif
    }
    return {{"recordId", QString::number(record->id)},
            {"title", title},
            {"artist", utf8_text(record->artist)},
            {"available", record->available}};
}
std::optional<LibraryRecord> LibraryBinding::readRecord(const std::filesystem::path& path) const {
    const auto found = impl_->id_by_path.find(path.native());
    const auto* record = found == impl_->id_by_path.end() ? nullptr : impl_->confirmed.find(found->second);
    return record && record->duration_ms ? std::optional{*record} : std::nullopt;
}
QString LibraryBinding::recordPath(const QString& record_id) const {
    const auto id = recordId(record_id);
    const auto* record = id ? impl_->confirmed.find(*id) : nullptr;
    if (!record)
        return {};
#ifdef Q_OS_WIN
    return QString::fromStdWString(record->source_path.native());
#else
    return QString::fromStdString(record->source_path.native());
#endif
}
void LibraryBinding::refreshSources(const Paths& paths) {
    for (const auto& path : paths)
        impl_->stale.insert(path.native());
    impl_->enrich();
}
bool LibraryBinding::enqueue(const QString& record_id) {
    const auto id = recordId(record_id);
    const auto* record = id ? impl_->confirmed.find(*id) : nullptr;
    if (!record || !impl_->appender || impl_->stopping)
        return false;
    try {
        return impl_->appender({record->source_path});
    } catch (...) {
        return false;
    }
}
bool LibraryBinding::remove(const QString& record_id) {
    const auto id = recordId(record_id);
    if (!id || !impl_->ready || impl_->stopping)
        return false;
    auto candidate = impl_->working ? *impl_->working : impl_->confirmed;
    if (!candidate.remove(*id))
        return false;
    impl_->working = std::move(candidate);
    impl_->save_failed = false;
    impl_->save();
    emit changed();
    return true;
}
bool LibraryBinding::removeMany(const QStringList& record_ids) {
    if (!impl_->ready || impl_->stopping)
        return false;
    auto candidate = impl_->working ? *impl_->working : impl_->confirmed;
    bool removed = false;
    for (const auto& text : record_ids)
        if (const auto id = recordId(text))
            removed = candidate.remove(*id) || removed;
    if (!removed)
        return false;
    impl_->working = std::move(candidate);
    impl_->save_failed = false;
    impl_->save();
    emit changed();
    return true;
}
void LibraryBinding::removeSources(const Paths& paths) {
    if (!impl_->ready || impl_->stopping)
        return;
    auto candidate = impl_->working ? *impl_->working : impl_->confirmed;
    bool removed = false;
    for (const auto& path : paths)
        if (const auto* record = candidate.findByPath(path))
            removed = candidate.remove(record->id) || removed;
    if (!removed)
        return;
    impl_->working = std::move(candidate);
    impl_->save_failed = false;
    impl_->save();
    emit changed();
}
bool LibraryBinding::retryLoad() { return !impl_->ready && impl_->load(); }
void LibraryBinding::beginShutdown() {
    cancelLocate();
    impl_->stopping = true;
    impl_->cancel_reads->store(true);
}
} // namespace music_player::m0
