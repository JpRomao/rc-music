#pragma once

#include "m0/ports/AsyncYoutubeAudioSubmission.hpp"
#include "m0/ports/OnlineSearch.hpp"

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>

#include <memory>

namespace music_player::m0 {
// ADR-0019 online search page. Results are metadata only; choosing one sends an
// ordinary YouTube audio request by video ID through the download admission.
// Only IDs from the current result list can be requested. UI thread only.
class OnlineSearchBinding final : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool available READ available NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(bool requesting READ requesting NOTIFY changed)
    Q_PROPERTY(bool searched READ searched NOTIFY changed)
    Q_PROPERTY(QString query READ query NOTIFY changed)
    Q_PROPERTY(QString statusText READ statusText NOTIFY changed)
    Q_PROPERTY(QVariantList results READ results NOTIFY changed)
    // L7: the results came from pasted links rather than a text search.
    Q_PROPERTY(bool linksMode READ linksMode NOTIFY changed)
    Q_PROPERTY(QStringList linkIssues READ linkIssues NOTIFY changed)
    Q_PROPERTY(bool canDownloadAll READ canDownloadAll NOTIFY changed)

  public:
    explicit OnlineSearchBinding(QObject* parent = nullptr);
    ~OnlineSearchBinding() override;
    // Owns the search; borrows the submission, which must outlive this binding
    // or be revoked with a null backend. Null ports make the page unavailable.
    void setBackend(std::unique_ptr<OnlineSearch> search, AsyncYoutubeAudioSubmission* submission);

    [[nodiscard]] bool available() const;
    [[nodiscard]] bool busy() const;
    [[nodiscard]] bool requesting() const;
    [[nodiscard]] bool searched() const;
    [[nodiscard]] QString query() const;
    [[nodiscard]] QString statusText() const;
    [[nodiscard]] QVariantList results() const;
    [[nodiscard]] bool linksMode() const;
    [[nodiscard]] QStringList linkIssues() const;
    [[nodiscard]] bool canDownloadAll() const;

    Q_INVOKABLE bool search(const QString& text);
    Q_INVOKABLE void cancel();
    // The first values of the download form of a listed result: "music" and "artist".
    Q_INVOKABLE QVariantMap downloadSuggestion(const QString& video_id) const;
    // Requests the audio of one listed result with the values of the form. Each
    // result can be sent once. Music and artist are required; an empty file name
    // means the default one, and an empty playlist means none.
    Q_INVOKABLE bool download(const QString& video_id, const QString& music, const QString& artist,
                              const QString& file_name, const QString& playlist_id);
    // Opens a listed video on YouTube in the default browser, so the user can
    // check it before downloading. Nothing is downloaded.
    Q_INVOKABLE bool openPreview(const QString& video_id);
    // Reads pasted YouTube links (a Letras page on the same line or the next
    // one goes with its video) and looks up their titles. Problems are listed
    // per line in linkIssues.
    Q_INVOKABLE bool lookupLinks(const QString& text);
    // Sends every listed link that was not requested yet as one request.
    Q_INVOKABLE bool downloadAll();

  signals:
    void changed();
    // A download with a chosen playlist became a job. The playlist gets the music when the job finishes.
    void downloadAccepted(const QString& job_id, const QString& playlist_id);

  private:
    struct Impl;
    std::unique_ptr<Impl> impl_;
    void pollBackend();
    void finishAdmission(const DownloadSubmissionResult& result);
    bool admit(const YoutubeAudioRequest& request, std::vector<std::string> video_ids, const QString& title,
               const QString& playlist_id = {});
};
} // namespace music_player::m0
