#pragma once

#include <QAbstractItemModel>
#include <QHash>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QUrl>
#include <QVariantMap>

#include <cstdint>
#include <functional>
#include <memory>
#include <optional>
#include <vector>

namespace music_player::m0 {
class PlayerPresenter;
class DownloadAdmissionController;
class DownloadService;
class DownloadRecoveryReview;
class DownloadRecoveryValidation;
struct DownloadSong;
enum class ExitPreparationState;
enum class DownloadRecoveryReviewAction;

struct DownloadExecutionDrainCallbacks final {
    std::function<void()> shutdown{};
    std::function<bool()> stopped{};
    // Optional prompt closure of borrowed ingress, before consent signals or
    // controller/execution shutdown. No waits or owner/controller ticks.
    // May reenter; successful completion is remembered only after it returns.
    // If it throws inside a running controller tick, that controller is sealed
    // after the throw to prevent a successor. Further ticks/exit remain blocked
    // until closure succeeds; failure never proves physical drain or Saved.
    std::function<void()> before_shutdown{};
};

struct DownloadApplicationBindingOptions final {
    // Test/composition seam; omitted uses a monotonic QElapsedTimer. No clock
    // callback may perform I/O, wait, or mutate borrowed controller/service.
    std::function<std::int64_t()> now_ms{};
    bool automatic_polling{true};
    // Borrowed prompt, worker-backed port; outlives this binding and its drain.
    DownloadRecoveryReview* recovery_review{nullptr};
    // Borrowed Qt-worker validation owner, including its retained candidate.
    // No path/capability is exposed to QML. Owner survives physical drain.
    DownloadRecoveryValidation* recovery_validation{nullptr};
    // Optional prompt composition/test seam. The default writes plain text to
    // Qt's clipboard only on explicit user action; tests supply an isolated sink.
    std::function<bool(const QString&)> copy_information{};
    // Optional composition/test seam that must not throw. The default asks the
    // desktop to open the checked folder; tests supply a sink that can refuse
    // it without the warning Qt prints for a refusing URL handler.
    std::function<bool(const QUrl&)> open_folder{};
    // Test seam; omitted moves one file to the Recycle Bin of this computer.
    // Runs on a worker thread and is true only once the file left its folder.
    std::function<bool(const QString&)> move_to_trash{};
};

// Qt application-thread owner of projection/timer/exit coordination only. The
// presenter, controller, service and execution callbacks remain borrowed and
// outlive this binding plus physical shutdown/drain. No production executor,
// URL ingress, worker waits, filesystem access or destructor I/O is introduced.
class DownloadApplicationBinding final : public QObject {
    Q_OBJECT
    Q_PROPERTY(QAbstractItemModel* jobsModel READ jobsModel CONSTANT)
    Q_PROPERTY(QObject* lyrics READ lyrics NOTIFY stateChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY stateChanged)
    Q_PROPERTY(QString warningText READ warningText NOTIFY stateChanged)
    Q_PROPERTY(QString historyCapacityText READ historyCapacityText NOTIFY stateChanged)
    Q_PROPERTY(bool canRetryStartup READ canRetryStartup NOTIFY stateChanged)
    Q_PROPERTY(bool canRenewNamespace READ canRenewNamespace NOTIFY stateChanged)
    Q_PROPERTY(bool canRetryAdmission READ canRetryAdmission NOTIFY stateChanged)
    Q_PROPERTY(bool canArchiveSettled READ canArchiveSettled NOTIFY stateChanged)
    Q_PROPERTY(bool canRetryArchive READ canRetryArchive NOTIFY stateChanged)
    Q_PROPERTY(bool canRetryFinalSave READ canRetryFinalSave NOTIFY stateChanged)
    Q_PROPERTY(bool canCloseAfterFinalSaveFailure READ canCloseAfterFinalSaveFailure NOTIFY stateChanged)
    Q_PROPERTY(bool canRemoveDownloads READ canRemoveDownloads NOTIFY stateChanged)
    Q_PROPERTY(bool removalBusy READ removalBusy NOTIFY stateChanged)
    // What the last removal did, until dismissed or until the next one.
    Q_PROPERTY(QString removalText READ removalText NOTIFY stateChanged)
    Q_PROPERTY(bool removalProblem READ removalProblem NOTIFY stateChanged)
    Q_PROPERTY(QString discardConsentJobId READ discardConsentJobId NOTIFY discardConsentChanged)
    Q_PROPERTY(QString discardConsentToken READ discardConsentToken NOTIFY discardConsentChanged)
    Q_PROPERTY(bool discardConsentWithoutFiles READ discardConsentWithoutFiles NOTIFY discardConsentChanged)
    Q_PROPERTY(QString importConsentJobId READ importConsentJobId NOTIFY importConsentChanged)
    Q_PROPERTY(QString importConsentToken READ importConsentToken NOTIFY importConsentChanged)
    Q_PROPERTY(QString archiveConsentToken READ archiveConsentToken NOTIFY archiveConsentChanged)
    Q_PROPERTY(QUrl downloadDirectory READ downloadDirectory NOTIFY downloadDirectoryChanged)
    Q_PROPERTY(QString downloadDirectoryText READ downloadDirectoryText NOTIFY downloadDirectoryChanged)
    Q_PROPERTY(QString downloadDirectoryStatus READ downloadDirectoryStatus NOTIFY downloadDirectoryChanged)
    Q_PROPERTY(bool downloadDirectoryPending READ downloadDirectoryPending NOTIFY downloadDirectoryChanged)
    // True when downloadDirectoryStatus reports a failure; the success message is not one.
    Q_PROPERTY(bool downloadDirectoryProblem READ downloadDirectoryProblem NOTIFY downloadDirectoryChanged)

  public:
    DownloadApplicationBinding(PlayerPresenter& presenter, DownloadAdmissionController& controller,
                               DownloadService& service, DownloadExecutionDrainCallbacks execution,
                               DownloadApplicationBindingOptions options = {}, QObject* parent = nullptr);
    ~DownloadApplicationBinding() override;
    [[nodiscard]] QAbstractItemModel* jobsModel() const;
    [[nodiscard]] QObject* lyrics() const;
    // Trusted optional composition; never an invokable path/source setter.
    void setLyrics(QObject* lyrics);
    void finishPublishedLyricsReview(const QString& job_id);
    [[nodiscard]] QString statusText() const;
    [[nodiscard]] QString warningText() const;
    [[nodiscard]] QString historyCapacityText() const;
    [[nodiscard]] bool canRetryStartup() const;
    [[nodiscard]] bool canRenewNamespace() const;
    [[nodiscard]] bool canRetryAdmission() const;
    [[nodiscard]] bool canArchiveSettled() const;
    [[nodiscard]] bool canRetryArchive() const;
    [[nodiscard]] bool canRetryFinalSave() const;
    [[nodiscard]] bool canCloseAfterFinalSaveFailure() const;
    [[nodiscard]] bool canRemoveDownloads() const;
    [[nodiscard]] bool removalBusy() const;
    [[nodiscard]] QString removalText() const;
    [[nodiscard]] bool removalProblem() const;
    [[nodiscard]] QString discardConsentJobId() const;
    [[nodiscard]] QString discardConsentToken() const;
    [[nodiscard]] bool discardConsentWithoutFiles() const;
    [[nodiscard]] QString importConsentJobId() const;
    [[nodiscard]] QString importConsentToken() const;
    [[nodiscard]] QString archiveConsentToken() const;
    void configureDownloadDirectory(QString default_directory, std::function<bool(const QString&)> validator,
                                    std::function<void(QString)> select);
    [[nodiscard]] QUrl downloadDirectory() const;
    [[nodiscard]] QString downloadDirectoryText() const;
    [[nodiscard]] QString downloadDirectoryStatus() const;
    [[nodiscard]] bool downloadDirectoryPending() const;
    [[nodiscard]] bool downloadDirectoryProblem() const;
    Q_INVOKABLE bool setDownloadDirectory(const QUrl& url);
    Q_INVOKABLE bool openDownloadDirectory();
    // Trusted composition only, not exposed to QML. poll is deterministic when
    // automatic_polling is false. Neither method admits remote requests.
    [[nodiscard]] bool start();
    void poll();
    // Trusted composition only: the songs of the list, and the names people gave
    // them, by job ID.
    [[nodiscard]] std::vector<DownloadSong> songs() const;
    // Trusted composition: puts downloads in a saved playlist (DownloadPlaylists::add).
    using PlaylistAdder = std::function<bool(const QString& playlist_id, std::vector<DownloadSong> songs)>;
    void setPlaylistAdder(PlaylistAdder adder);
    // The selection's "Adicionar à playlist": only the downloads that have a song go, in the order
    // given; false when none has one or nothing is wired.
    Q_INVOKABLE bool addToPlaylist(const QStringList& job_ids, const QString& playlist_id);
    // The given downloads that have a song (the ones edits and playlists apply to), in order.
    Q_INVOKABLE QStringList songJobs(const QStringList& job_ids) const;
    void setSongTitles(QHash<QString, QString> titles);
    Q_INVOKABLE bool retryStartup();
    Q_INVOKABLE bool renewNamespace();
    Q_INVOKABLE bool retryAdmission();
    Q_INVOKABLE bool retryDownload(const QString& job_id);
    Q_INVOKABLE QString downloadInformation(const QString& job_id) const;
    Q_INVOKABLE bool copyDownloadInformation(const QString& job_id);
    Q_INVOKABLE bool requestArchiveConfirmation();
    Q_INVOKABLE bool confirmArchive(const QString& token);
    Q_INVOKABLE void cancelArchiveConfirmation(const QString& token);
    Q_INVOKABLE bool retryArchive();
    // Takes settled downloads off the list. Their files stay, unless
    // delete_files sends them to the Recycle Bin first. The files of kept, which
    // the person was told would stay, never go.
    Q_INVOKABLE bool removeDownloads(const QStringList& job_ids, bool delete_files, const QStringList& kept = {});
    // {count, kept}: how many files would go to the Recycle Bin, and which of
    // the downloads keep theirs because the player has that song open.
    Q_INVOKABLE QVariantMap removableFiles(const QStringList& job_ids) const;
    Q_INVOKABLE void dismissRemovalText();
    Q_INVOKABLE bool retryFinalSave();
    Q_INVOKABLE bool closeAfterFinalSaveFailure();
    // Read-only assessment by exact Interrupted job ID. A typed read failure
    // permits explicit recheck; an uncertain/broken port is retired until a new
    // owner is composed, preserving its original operation for physical drain.
    Q_INVOKABLE bool reviewFiles(const QString& job_id);
    Q_INVOKABLE bool requestDiscardPartials(const QString& job_id);
    Q_INVOKABLE bool confirmDiscardPartials(const QString& job_id, const QString& token);
    Q_INVOKABLE void cancelDiscardPartialsConfirmation(const QString& job_id, const QString& token);
    Q_INVOKABLE bool validateMedia(const QString& job_id);
    Q_INVOKABLE bool releaseValidation(const QString& job_id);
    Q_INVOKABLE bool requestRecoveredImport(const QString& job_id);
    Q_INVOKABLE bool confirmRecoveredImport(const QString& job_id, const QString& token);
    Q_INVOKABLE void cancelRecoveredImportConfirmation(const QString& job_id, const QString& token);

  signals:
    void stateChanged();
    void discardConsentChanged();
    void importConsentChanged();
    void archiveConsentChanged();
    void downloadDirectoryChanged();
    // A retry was saved as a new job for the same source.
    void downloadRetried(const QString& old_job_id, const QString& new_job_id);
    // These files went to the Recycle Bin with their downloads.
    void downloadFilesTrashed(const QStringList& files);

  private:
    [[nodiscard]] bool inspectDownloadDirectory(QString directory, bool open);
    [[nodiscard]] bool requestClosure();
    void beginShutdown();
    void announceSavedRetries();
    void shutdownReview();
    void pollReview();
    void failReview();
    void shutdownValidation();
    void pollValidation();
    void failValidation();
    void pollRecoveredImport();
    void invalidateImportConsent();
    [[nodiscard]] bool canImportForJob(const QString& job_id) const;
    [[nodiscard]] bool canValidateForJob(const QString& job_id) const;
    void invalidateDiscardConsent();
    [[nodiscard]] std::optional<DownloadRecoveryReviewAction> discardActionForJob(const QString& job_id) const;
    [[nodiscard]] bool archiveActionsAllowed() const;
    [[nodiscard]] bool removalAllowed() const;
    void invalidateArchiveConsent();
    [[nodiscard]] bool startReviewAction(const QString& job_id, DownloadRecoveryReviewAction action);
    [[nodiscard]] ExitPreparationState pollExitPreparation();
    void refreshProjection();
    [[nodiscard]] bool performControl(const std::function<bool()>& action);
    struct Impl;
    std::unique_ptr<Impl> impl_;
};
} // namespace music_player::m0
