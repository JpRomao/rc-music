#pragma once

#include "SongEdits.hpp"
#include "m0/application/DownloadService.hpp"
#include "m0/ports/MetadataExtractor.hpp"

#include <QFutureWatcher>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantMap>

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
    // "Editar N músicas", from openedMany() on: the songs that take the edit, those left as they were
    // (not MP3 or unreadable), and each field's common value, empty when the songs differ.
    Q_PROPERTY(int manyCount READ manyCount NOTIFY openedMany)
    Q_PROPERTY(int manySkipped READ manySkipped NOTIFY openedMany)
    Q_PROPERTY(QString manyArtist READ manyArtist NOTIFY openedMany)
    Q_PROPERTY(QString manyAlbum READ manyAlbum NOTIFY openedMany)
    Q_PROPERTY(QString manyYear READ manyYear NOTIFY openedMany)
    Q_PROPERTY(bool artistVaries READ artistVaries NOTIFY openedMany)
    Q_PROPERTY(bool albumVaries READ albumVaries NOTIFY openedMany)
    Q_PROPERTY(bool yearVaries READ yearVaries NOTIFY openedMany)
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
    [[nodiscard]] int manyCount() const { return static_cast<int>(many_.size()); }
    [[nodiscard]] int manySkipped() const { return many_skipped_; }
    [[nodiscard]] QString manyArtist() const { return many_form_.artist; }
    [[nodiscard]] QString manyAlbum() const { return many_form_.album; }
    [[nodiscard]] QString manyYear() const { return many_form_.year; }
    [[nodiscard]] bool artistVaries() const { return artist_varies_; }
    [[nodiscard]] bool albumVaries() const { return album_varies_; }
    [[nodiscard]] bool yearVaries() const { return year_varies_; }

    Q_INVOKABLE QString queuedFile(const QString& occurrence_id) const;
    // Only MP3 files take the information.
    Q_INVOKABLE bool canEdit(const QString& path) const;
    // Both answer with opened(), or with a problem.
    Q_INVOKABLE void editFile(const QString& path);
    Q_INVOKABLE void editDownload(const QString& job_id);
    // The fields that cannot be saved ("title", "artist", "album", "year", "track"); none when it saved.
    Q_INVOKABLE QStringList save(const QString& title, const QString& artist, const QString& album, const QString& year,
                                 const QString& track);
    // Files and downloads at once; answers with openedMany(). A finished download is its file.
    Q_INVOKABLE void editMany(const QStringList& files, const QStringList& job_ids);
    // Only the touched fields, by name ("artist", "album", "year"); an empty value clears the field in all.
    // Answers like save(): the fields that cannot be saved, none when it saved.
    Q_INVOKABLE QStringList saveMany(const QVariantMap& fields);
    Q_INVOKABLE void dismissProblem();

  signals:
    void opened();
    void openedMany();
    void problemChanged();

  private:
    struct Form final {
        QString title, artist, album, year, track;
    };
    // One song of "Editar N músicas": its file, or a download still without one.
    struct ManySong final {
        Path path{};
        QString job_id{};
        Form form{};
    };
    void open(const MetadataTags& tags);
    void openMany(std::vector<ManySong> songs, int skipped);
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
    QFutureWatcher<std::vector<std::optional<MetadataTags>>> reading_many_{};
    std::shared_ptr<std::atomic_bool> abandoned_many_{};
    std::vector<ManySong> many_{};
    Form many_form_{};
    int many_skipped_{0};
    bool artist_varies_{false}, album_varies_{false}, year_varies_{false};
};

} // namespace music_player::m0
