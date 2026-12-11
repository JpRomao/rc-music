#pragma once

#include "m0/ports/SongTagWriter.hpp"

#include <QFutureWatcher>
#include <QHash>
#include <QObject>
#include <QSet>
#include <QString>
#include <QTimer>

#include <chrono>
#include <filesystem>
#include <functional>
#include <memory>
#include <vector>

namespace music_player::m0 {

struct SongEditsOptions final {
    // How long a file that something else has open waits for another attempt.
    std::chrono::milliseconds retry{std::chrono::seconds{30}};
};

// The song information people changed and that is not in the files yet, plus what
// they changed about the downloads in the list. Each edit shows at once, through
// extractor(), and goes to its file on a worker, one at a time, as soon as the
// player lets go of it. A v1 document (song-edits.json) keeps what is left across
// a restart. UI thread only.
class SongEdits final : public QObject {
    Q_OBJECT
  public:
    static constexpr std::size_t maximum_entries = 512;
    static constexpr qsizetype maximum_file_size = 8 * 1024 * 1024;
    static constexpr std::uint32_t maximum_number = 9999;
    using Path = std::filesystem::path;
    // True while the song must not change on disk (open in the player, shared in a room).
    using Held = std::function<bool(const Path&)>;

    SongEdits(QString config_directory, std::shared_ptr<const MetadataExtractor> files, SongTagWriter writer,
              SongEditsOptions options = {}, QObject* parent = nullptr);
    // Waits for the write in progress, then writes what was still held: by now the player closed its file. What does
    // not get into its file stays for the next start, which can tell people about it.
    ~SongEdits() override;

    // The same file, however the two paths are written.
    [[nodiscard]] static bool sameSong(const Path& left, const Path& right);

    // Reads songs with their edits on top. The result outlives this object and works on any thread.
    [[nodiscard]] std::unique_ptr<MetadataExtractor> extractor() const;
    void setHeld(Held held);
    // Writes what is no longer held, after this call returns. Cheap when nothing waits.
    void resume();

    // False when the edit is invalid or there is no room for it.
    bool editSong(const Path& path, const SongEdit& edit);
    // The edit waits for the download's file. `filed`: the file has it already, so it is only shown in the list.
    bool editDownload(const QString& job_id, const SongEdit& edit, bool filed = false);
    [[nodiscard]] SongEdit downloadEdit(const QString& job_id) const;
    // The edited names, by job ID; an emptied name is not there.
    [[nodiscard]] QHash<QString, QString> downloadTitles() const;
    // "Tentar novamente" makes a new job for the same music.
    void copyDownload(const QString& old_job_id, const QString& new_job_id);
    // An edit still waits for a download's file.
    [[nodiscard]] bool hasDownloadsWaiting() const;
    // The download's file is ready. A repeated delivery changes nothing.
    void downloaded(const QString& job_id, const Path& path);
    // The file went to the trash: another one with its name is another song.
    void forget(const Path& path);
    // The download goes by the name it came with.
    void forgetDownload(const QString& job_id);

  signals:
    // The song reads differently now, or its file was just written and can be read again.
    void songChanged(const QString& path);
    void downloadsChanged();
    // The file cannot take the edit, which is gone.
    void refused(const QString& path);

  private:
    struct Song final {
        Path path;
        QString key;
        SongEdit edit;
    };
    struct Download final {
        QString job_id;
        SongEdit edit;
        bool filed{false};
    };
    struct Written final {
        QString key;
        SongEdit edit;
        SongTagWriteStatus status{SongTagWriteStatus::Refused};
    };
    class Overlay;
    class Extractor;

    void load();
    void save() const;
    void next();
    void finish(const Written& written);
    [[nodiscard]] std::vector<Download>::iterator find(const QString& job_id);

    const QString path_;
    const std::shared_ptr<const MetadataExtractor> files_;
    const SongTagWriter writer_;
    const std::shared_ptr<Overlay> overlay_;
    Held held_{};
    std::vector<Song> songs_{};
    std::vector<Download> downloads_{};
    // Songs whose file could not take the edit yet, until the next attempt.
    QSet<QString> waiting_{};
    QFutureWatcher<Written> worker_{};
    QTimer retry_{};
    // Never writes inside a call: the caller may be changing what is held.
    QTimer start_{};
    bool writing_{false};
    bool writable_{true};
};

} // namespace music_player::m0
