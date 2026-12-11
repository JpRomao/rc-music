#pragma once

#include "m0/application/DownloadService.hpp"
#include "m0/ports/AsyncDownloadSubmission.hpp"
#include "m0/ports/DownloadCheckpointIo.hpp"
#include "m0/ports/SessionStore.hpp"

namespace music_player::m0 {

enum class DownloadAdmissionControllerState {
    NotStarted,
    Loading,
    Ready,
    AdmissionPending,
    AdmissionFailed,
    ArchivePending,
    ArchiveFailed,
    RemovalPending,
    Blocked,
    Stopping,
    Stopped,
    FinalSaveFailed
};

// Outcome of the last removal. A failed one leaves the list as it was.
enum class DownloadRemovalState { Idle, Pending, Saved, Failed };
enum class DownloadFinalSavePolicy { CloseAfterAttempt, HoldForDecision };
enum class DownloadQueueClosePolicy { Cancel, Preserve };
enum class DownloadStartupRecoveryAction { None, RetryCheckpoint, ReloadSession, RenewNamespace, ReviewHistory };

// Single application-thread owner of admission, restoration and checkpoints.
// Trusted job controls may use the service on that same thread, never submit or
// restore behind this owner. Ports cannot reenter service mutations directly.
// Borrowed service/IO/ports outlive shutdown/drain. No destructor I/O or join.
// Persists admissions, orderly shutdown and the one-time restart barrier.
// Media ownership and durable imports are coordinated by their own ports.
class DownloadAdmissionController final : public AsyncDownloadSubmission {
  public:
    DownloadAdmissionController(DownloadService& service, DownloadCheckpointIo& io,
                                DownloadFinalSavePolicy final_save_policy = DownloadFinalSavePolicy::CloseAfterAttempt,
                                DownloadQueueClosePolicy queue_close_policy = DownloadQueueClosePolicy::Cancel);
    // Durable startup composition: copy only a bounded receipt ledger from a
    // valid Loaded primary or an exactly empty Missing session. Backup/defaults/
    // future history blocks ingress; retrying download I/O cannot upgrade it.
    // This is store evidence, never the current unsaved presenter snapshot.
    DownloadAdmissionController(DownloadService& service, DownloadCheckpointIo& io,
                                const SessionLoadResult& initial_session,
                                DownloadFinalSavePolicy final_save_policy = DownloadFinalSavePolicy::CloseAfterAttempt,
                                DownloadQueueClosePolicy queue_close_policy = DownloadQueueClosePolicy::Cancel);
    ~DownloadAdmissionController() override;
    DownloadAdmissionController(const DownloadAdmissionController&) = delete;
    DownloadAdmissionController& operator=(const DownloadAdmissionController&) = delete;
    [[nodiscard]] bool start();
    // May defer the next execution while local recovery retains shared storage.
    // Checkpoint I/O, active work, and pending import acknowledgements still drain.
    void tick(std::int64_t now_ms, bool allow_start = true);
    [[nodiscard]] DownloadAdmissionResult begin(const DownloadRequest& request) override;
    [[nodiscard]] std::optional<DownloadSubmissionResult> poll(std::string_view request_id) override;
    [[nodiscard]] bool retryAdmission();
    [[nodiscard]] DownloadRetryStatus downloadRetryStatus(std::string_view job_id) const;
    // Trusted composition creates a fresh UUID, never QML. Each failed row can
    // create one successor; follow that successor for any further attempt.
    // Uses begin(), including its matching Saved barrier and unchanged quotas.
    [[nodiscard]] DownloadAdmissionResult retryDownload(std::string_view job_id, std::string_view new_request_id);
    // Keeps the current rows and quotas until the prepared checkpoint is Saved.
    // A failed or uncertain write keeps the same candidate for explicit retry.
    [[nodiscard]] bool canArchiveSettled() const;
    [[nodiscard]] bool archiveSettled();
    [[nodiscard]] bool canRetryArchive() const;
    [[nodiscard]] bool retryArchive();
    // Takes settled items off the list once the history without them is Saved.
    // The other downloads go on meanwhile; a failed save keeps every item.
    // While a request is saved the removal waits its turn, so it counts too.
    [[nodiscard]] bool canRemove(std::span<const std::string> job_ids) const;
    [[nodiscard]] bool removeJobs(std::span<const std::string> job_ids);
    [[nodiscard]] DownloadRemovalState removalState() const;
    // The startup session ledger is a detached, immutable snapshot. Retrying
    // checkpoint I/O cannot replace untrusted session evidence in this owner.
    [[nodiscard]] DownloadStartupRecoveryAction startupRecoveryAction() const;
    [[nodiscard]] bool retryStartup();
    // Explicit pure recovery of the already loaded, bounded startup candidate.
    // It changes only future IDs and never reloads/saves/executes/imports files.
    [[nodiscard]] bool renewStartupNamespace();
    // HoldForDecision only, after physical service drain. Retry saves the final
    // history, never confirms a failed admission or restarts/imports its jobs.
    [[nodiscard]] bool retryFinalSave();
    [[nodiscard]] bool closeAfterFinalSaveFailure();
    void shutdown();
    // Physical service/IO drain, NOT successful persistence. The application
    // checks saveStatus() separately before approving its own normal exit.
    [[nodiscard]] bool stopped() const;
    [[nodiscard]] DownloadAdmissionControllerState state() const;
    [[nodiscard]] std::optional<DownloadCheckpointLoadStatus> loadStatus() const;
    [[nodiscard]] std::optional<DownloadCheckpointSaveStatus> saveStatus() const;
    // Separate from file loadStatus: valid documents may still conflict. No
    // URLs/media paths or executable recovery actions are exposed in this report.
    [[nodiscard]] DownloadRecoveryReport recoveryReport() const;

  private:
    struct Impl;
    std::unique_ptr<Impl> impl_;
};

} // namespace music_player::m0
