#pragma once

#include "SongEdits.hpp"
#include "m0/application/DownloadService.hpp"
#include "m0/ports/MetadataExtractor.hpp"

#include <QFutureWatcher>
#include <QObject>
#include <QString>
#include <QStringList>

#include <atomic>
#include <filesystem>
#include <functional>
#include <memory>
#include <optional>
#include <vector>

namespace music_player::m0 {

// "Editar informações" for QML: shows what a song or a download has now, checks what the person types and hands only
// what changed to SongEdits, which must outlive it. UI thread only; files are read on a worker.
class SongEditBinding final : public QObject {
    Q_OBJECT
    // What the form starts with, from opened() on.
    Q_PROPERTY(QString title READ title NOTIFY opened)
    Q_PROPERTY(QString artist READ artist NOTIFY opened)
    Q_PROPERTY(QString album READ album NOTIFY opened)
    Q_PROPERTY(QString year READ year NOTIFY opened)
    Q_PROPERTY(QString track READ track NOTIFY opened)
    // The name a song without one goes by; empty for a download still without a file.
    Q_PROPERTY(QString fileName READ fileName NOTIFY opened)
    // The last thing that went wrong, until dismissed.
    Q_PROPERTY(QString problem READ problem NOTIFY problemChanged)
  public:
    using Path = std::filesystem::path;
    using Downloads = std::function<std::vector<DownloadSong>()>;
    using Queue = std::function<QString(const QString& occurrence_id)>;

    explicit SongEditBinding(SongEdits& edits, QObject* parent = nullptr);
    ~SongEditBinding() override;

    // The download list, asked whenever it is needed. Call refreshDownloads when it changes.
    void setDownloads(Downloads downloads);
    // The file of a queue row; empty when it has none to edit.
    void setQueue(Queue queue);
    // Hands the edits made to downloads over to the files that arrived.
    void refreshDownloads();
    // The file of a download the player has not confirmed yet: it must not change.
    [[nodiscard]] bool importing(const Path& path) const;

    [[nodiscard]] QString title() const;
    [[nodiscard]] QString artist() const;
    [[nodiscard]] QString album() const;
    [[nodiscard]] QString year() const;
    [[nodiscard]] QString track() const;
    [[nodiscard]] QString fileName() const;
    [[nodiscard]] QString problem() const;

    Q_INVOKABLE QString queuedFile(const QString& occurrence_id) const;
    // Only MP3 files take the information.
    Q_INVOKABLE bool canEdit(const QString& path) const;
    // Both answer with opened(), or with a problem.
    Q_INVOKABLE void editFile(const QString& path);
    Q_INVOKABLE void editDownload(const QString& job_id);
    // The fields that cannot be saved ("title", "artist", "album", "year", "track"); none when it saved.
    Q_INVOKABLE QStringList save(const QString& title, const QString& artist, const QString& album, const QString& year,
                                 const QString& track);
    Q_INVOKABLE void dismissProblem();

  signals:
    void opened();
    void problemChanged();

  private:
    struct Form final {
        QString title, artist, album, year, track;
    };
    void open(const MetadataTags& tags);
    void abandonReading();
    void report(QString problem);
    [[nodiscard]] std::vector<DownloadSong> downloads() const;

    SongEdits& edits_;
    const std::shared_ptr<const MetadataExtractor> reader_;
    Downloads downloads_{};
    Queue queue_{};
    QFutureWatcher<std::optional<MetadataTags>> reading_{};
    std::shared_ptr<std::atomic_bool> abandoned_{};
    Form form_{};
    // What the form edits: a file, a download, or nothing.
    Path path_{};
    QString job_id_{};
    QString problem_{};
};

} // namespace music_player::m0
