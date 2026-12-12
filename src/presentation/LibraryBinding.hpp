#pragma once

#include "m0/domain/LocalLibrary.hpp"

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantMap>

#include <filesystem>
#include <functional>
#include <memory>
#include <optional>
#include <vector>

namespace music_player::m0 {
class LibraryArtworkIndex;
class AudioFileLocator;
class LibraryStore;
class MetadataExtractor;

// ADR-0019: owns the permanent "Minha música" catalog for the UI thread. Store
// I/O runs on a worker. Admissions arrive at any time; the confirmed catalog
// only advances when the store reports Saved, and later admissions are saved
// in a follow-up write. A failed save keeps the change pending without
// blocking playback or exit.
class LibraryBinding final : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool ready READ ready NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(int count READ count NOTIFY changed)
    Q_PROPERTY(bool hasPendingChange READ hasPendingChange NOTIFY changed)
    Q_PROPERTY(bool canRetrySave READ canRetrySave NOTIFY changed)
    Q_PROPERTY(QString statusText READ statusText NOTIFY changed)
    // True while statusText reports a failure (the page picks the Error tone).
    Q_PROPERTY(bool statusProblem READ statusProblem NOTIFY changed)
    // The library record of the file now playing; empty when none or not catalogued.
    Q_PROPERTY(QString playingRecordId READ playingRecordId NOTIFY playingRecordIdChanged)
    Q_PROPERTY(QObject* model READ model CONSTANT)
    // The newest confirmed records (never filtered), for the Home shelf.
    Q_PROPERTY(QObject* recentModel READ recentModel CONSTANT)
    Q_PROPERTY(QString filterText READ filterText WRITE setFilterText NOTIFY changed)
    Q_PROPERTY(int visibleCount READ visibleCount NOTIFY changed)
    Q_PROPERTY(bool canLocate READ canLocate NOTIFY changed)
    // Download jobs whose audio entered the confirmed library (for Activity).
    Q_PROPERTY(QStringList downloadJobs READ downloadJobs NOTIFY changed)
    // Cover image URL prefix (append the record ID); empty without a cover reader.
    Q_PROPERTY(QString artworkBase READ artworkBase NOTIFY changed)
  public:
    static constexpr int recentLimit = 12;
    using Paths = std::vector<std::filesystem::path>;
    // Appends to the queue without playback (the playlist path of the presenter).
    using QueueAppender = std::function<bool(Paths)>;
    // Appends to a saved playlist by its ID (the playlists binding).
    using PlaylistAppender = std::function<bool(const QString&, Paths)>;
    // Creates a saved playlist with a name and files in one write (the playlists binding).
    using PlaylistCreator = std::function<bool(const QString&, Paths)>;
    // Plays the files right after the current track (PlayerPresenter::playSourcesNow).
    using QueuePlayer = std::function<bool(Paths)>;
    // Passive construction; start() begins loading.
    explicit LibraryBinding(std::shared_ptr<LibraryStore> store, QueueAppender append_queue = {},
                            QObject* parent = nullptr);
    ~LibraryBinding() override;
    [[nodiscard]] bool start();
    // Optional: reads tags and availability in the background, a bounded batch at a
    // time, for records never read or currently unavailable. Each record is tried
    // at most once per session. Set before start().
    void setMetadataExtractor(std::shared_ptr<const MetadataExtractor> extractor);
    // Optional, borrowed for the binding's lifetime: the dialog used to locate a moved file.
    void setFileLocator(AudioFileLocator* locator);
    void setPlaylistAppender(PlaylistAppender appender);
    void setPlaylistCreator(PlaylistCreator creator);
    void setQueuePlayer(QueuePlayer player);
    // The file now playing (the presenter's local source), or none.
    void setNowPlaying(std::optional<std::filesystem::path> path);
    // Explicit local ingress (open, add, drop, forwarding, playlist). Idempotent by exact path.
    void admit(Paths paths);
    // First-use seed from existing queue and playlist references. Ignored once
    // library.json exists, so a removed record never comes back this way.
    void seed(Paths paths);
    // A published download, admitted once per job (a replay never resurrects a removal).
    void admitDownload(std::filesystem::path path, std::string job_id);
    [[nodiscard]] bool ready() const;
    [[nodiscard]] bool busy() const;
    // Confirmed (Saved) records only.
    [[nodiscard]] int count() const;
    [[nodiscard]] bool hasPendingChange() const;
    [[nodiscard]] bool canRetrySave() const;
    [[nodiscard]] QString statusText() const;
    [[nodiscard]] bool statusProblem() const;
    [[nodiscard]] QString playingRecordId() const;
    // How many times the playing record was looked up (a test seam for the no-op path).
    [[nodiscard]] int playingRecordLookups() const;
    [[nodiscard]] LibrarySnapshot confirmedSnapshot() const;
    // List view projection of the confirmed catalog (a LibraryListModel).
    [[nodiscard]] QObject* model() const;
    // The recentLimit confirmed records with the highest IDs, newest first; ignores the filter.
    [[nodiscard]] QObject* recentModel() const;
    [[nodiscard]] QString filterText() const;
    void setFilterText(const QString& text);
    [[nodiscard]] int visibleCount() const;
    // {recordId, title, artist, available} of the confirmed record whose native path is exactly `path`;
    // empty when the library does not know the file or is not ready. No I/O.
    Q_INVOKABLE QVariantMap recordForPath(const QString& path) const;
    // The confirmed record of this file, by exact native path, once its tags were read. No I/O.
    [[nodiscard]] std::optional<LibraryRecord> readRecord(const std::filesystem::path& path) const;
    // The record's file; empty when unknown.
    Q_INVOKABLE QString recordPath(const QString& record_id) const;
    // These files say something new: reads their records again. Others are ignored.
    void refreshSources(const Paths& paths);
    // Adds the record's file to the end of the queue without playback.
    Q_INVOKABLE bool enqueue(const QString& record_id);
    // Plays the record's file right after the current track; false when the record is
    // unknown or unavailable, no player is wired, or the player refuses.
    Q_INVOKABLE bool playNow(const QString& record_id);
    // Removes only the catalog record; the audio file, queue, playlists and
    // playback are untouched.
    Q_INVOKABLE bool remove(const QString& record_id);
    // Files the app sent to the Recycle Bin: their records leave in one save.
    // Ignored until the library is loaded; unknown paths are skipped.
    void removeSources(const Paths& paths);
    // Adds the record's file to the end of a saved playlist; the library is unchanged.
    Q_INVOKABLE bool addToPlaylist(const QString& record_id, const QString& playlist_id);
    // Creates a playlist with that name holding the record's file; the library is unchanged.
    Q_INVOKABLE bool addToNewPlaylist(const QString& record_id, const QString& name);
    // The batch versions of the selection: one call with the known records' files, in
    // the order given; unknown IDs are left out and none known calls nothing.
    Q_INVOKABLE bool enqueueMany(const QStringList& record_ids);
    Q_INVOKABLE bool addManyToPlaylist(const QStringList& record_ids, const QString& playlist_id);
    Q_INVOKABLE bool addManyToNewPlaylist(const QStringList& record_ids, const QString& name);
    // Removes the catalog records in one save; files and everything else stay.
    Q_INVOKABLE bool removeMany(const QStringList& record_ids);
    // The known records' files, in the order given.
    Q_INVOKABLE QStringList recordPaths(const QStringList& record_ids) const;
    [[nodiscard]] bool canLocate() const;
    [[nodiscard]] QStringList downloadJobs() const;
    [[nodiscard]] QString artworkBase() const;
    // UI thread, before start. The index follows every confirmed change.
    void setArtworkIndex(std::shared_ptr<LibraryArtworkIndex> index, QString source_base);
    // Asks the user for the record's new location. The ID, tags and playlists stay
    // as they are; a path that belongs to another record is reported as a conflict.
    Q_INVOKABLE bool locate(const QString& record_id);
    // Revokes a pending dialog (page closed); a late answer is ignored.
    Q_INVOKABLE void cancelLocate();
    // True while a write is running or queued; a failed save does not hold exit.
    [[nodiscard]] bool savingForExit() const;
    Q_INVOKABLE bool retrySave();
    Q_INVOKABLE bool retryLoad();
    void beginShutdown();
  signals:
    void changed();
    void playingRecordIdChanged();

  private:
    [[nodiscard]] Paths knownPaths(const QStringList& record_ids) const;
    struct Impl;
    std::unique_ptr<Impl> impl_;
};
} // namespace music_player::m0
