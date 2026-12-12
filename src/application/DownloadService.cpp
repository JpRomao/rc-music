#include "m0/application/DownloadService.hpp"

#include <algorithm>
#include <iterator>
#include <limits>
#include <unordered_set>
#include <utility>

namespace music_player::m0 {
namespace {

constexpr std::size_t max_batch_items = 20;
constexpr std::size_t max_url_bytes = 8192;
constexpr std::size_t max_title_bytes = 800;
// Bound of the IDs that left the list, shared by the session and the execution.
constexpr std::size_t max_retired_job_ids = download_checkpoint_max_archived_receipts * max_batch_items;

char asciiLower(const char value) {
    return value >= 'A' && value <= 'Z' ? static_cast<char>(value - 'A' + 'a') : value;
}

bool validUuid(const std::string_view id) {
    if (id.size() != 36 || id[14] != '4')
        return false;
    const auto variant = asciiLower(id[19]);
    if (variant != '8' && variant != '9' && variant != 'a' && variant != 'b')
        return false;
    for (std::size_t index = 0; index < id.size(); ++index) {
        if (index == 8 || index == 13 || index == 18 || index == 23) {
            if (id[index] != '-')
                return false;
        } else {
            const auto digit = asciiLower(id[index]);
            if (!((digit >= '0' && digit <= '9') || (digit >= 'a' && digit <= 'f')))
                return false;
        }
    }
    return true;
}

bool validPrefix(const std::string_view prefix) {
    return !prefix.empty() && prefix.size() <= 40 && std::all_of(prefix.begin(), prefix.end(), [](const char value) {
        return (value >= 'a' && value <= 'z') || (value >= 'A' && value <= 'Z') || (value >= '0' && value <= '9') ||
               value == '_' || value == '-';
    });
}

bool validText(const std::string& text, const std::size_t max_bytes) {
    return !text.empty() && text.size() <= max_bytes && text.find('\0') == std::string::npos;
}

bool validYoutubeContext(const DownloadItem& item) {
    if (!item.youtube)
        return true;
    const auto& youtube = *item.youtube;
    constexpr std::string_view prefix{"https://www.youtube.com/watch?v="};
    const auto optional_text = [](const std::string& text, const std::size_t max_bytes) {
        return text.size() <= max_bytes && text.find('\0') == std::string::npos;
    };
    // Bounded/coherent data, never source authorization. The trusted adapter
    // applies the full YouTube/lyrics policy before invoking this service.
    return item.kind == DownloadMediaKind::Audio && youtube.video_id.size() == 11 &&
           std::all_of(youtube.video_id.begin(), youtube.video_id.end(),
                       [](const char value) {
                           return (value >= 'a' && value <= 'z') || (value >= 'A' && value <= 'Z') ||
                                  (value >= '0' && value <= '9') || value == '_' || value == '-';
                       }) &&
           item.url.starts_with(prefix) && std::string_view{item.url}.substr(prefix.size()) == youtube.video_id &&
           validText(youtube.title, 512) && youtube.title == item.title && optional_text(youtube.artist, 512) &&
           optional_text(youtube.lyrics_page, 2048) && optional_text(youtube.file_name, 512);
}

bool validRequest(const DownloadRequest& request) {
    return validUuid(request.request_id) && !request.items.empty() && request.items.size() <= max_batch_items &&
           std::all_of(request.items.begin(), request.items.end(), [](const DownloadItem& item) {
               return validText(item.url, max_url_bytes) && validText(item.title, max_title_bytes) &&
                      (item.kind == DownloadMediaKind::Audio || item.kind == DownloadMediaKind::Video) &&
                      validYoutubeContext(item);
           });
}

bool validFingerprint(const std::string_view fingerprint) {
    return fingerprint.size() == 64 && std::all_of(fingerprint.begin(), fingerprint.end(), [](const char value) {
               return (value >= '0' && value <= '9') || (value >= 'a' && value <= 'f');
           });
}

std::size_t retainedItemBytes(const DownloadItem& item) {
    auto bytes = item.url.size() + item.title.size();
    if (item.youtube) {
        const auto& youtube = *item.youtube;
        bytes += youtube.video_id.size() + youtube.title.size() + youtube.artist.size() + youtube.lyrics_page.size() +
                 youtube.file_name.size() + 1;
    }
    return bytes;
}

bool validPhase(const DownloadPhase phase) {
    switch (phase) {
    case DownloadPhase::Downloading:
    case DownloadPhase::Converting:
    case DownloadPhase::Publishing:
        return true;
    }
    return false;
}

bool terminalState(const DownloadExecutionState state) {
    switch (state) {
    case DownloadExecutionState::Published:
    case DownloadExecutionState::Failed:
    case DownloadExecutionState::Cancelled:
        return true;
    case DownloadExecutionState::Running:
        return false;
    }
    return false;
}

bool validFailure(const DownloadFailure error) {
    switch (error) {
    case DownloadFailure::None:
    case DownloadFailure::Unavailable:
    case DownloadFailure::Network:
    case DownloadFailure::Expired:
    case DownloadFailure::Restricted:
    case DownloadFailure::UnsupportedMedia:
    case DownloadFailure::NoAudio:
    case DownloadFailure::LimitExceeded:
    case DownloadFailure::Conversion:
    case DownloadFailure::Publication:
    case DownloadFailure::Import:
    case DownloadFailure::Timeout:
    case DownloadFailure::InvalidResult:
    case DownloadFailure::SourceRejected:
        return true;
    }
    return false;
}

bool validPublishedPath(const std::filesystem::path& path) {
    if (path.empty() || !path.is_absolute() || path != path.lexically_normal())
        return false;
    const auto& native = path.native();
    if (std::any_of(native.begin(), native.end(), [](const auto value) { return value == 0; }))
        return false;
    auto extension = path.extension().native();
    for (auto& value : extension) {
        if (value >= 'A' && value <= 'Z')
            value = static_cast<std::filesystem::path::value_type>(value - 'A' + 'a');
    }
    return extension == std::filesystem::path(".mp3").native();
}

bool validPayload(const DownloadExecutionUpdate& update) {
    if (!validPhase(update.phase) || !validFailure(update.error))
        return false;
    switch (update.state) {
    case DownloadExecutionState::Running:
    case DownloadExecutionState::Cancelled:
        return update.error == DownloadFailure::None && update.published_mp3.empty();
    case DownloadExecutionState::Published:
        return update.error == DownloadFailure::None && update.phase == DownloadPhase::Publishing &&
               validPublishedPath(update.published_mp3);
    case DownloadExecutionState::Failed:
        return update.error != DownloadFailure::None && update.published_mp3.empty();
    }
    return false;
}

DownloadJobState jobState(const DownloadPhase phase) {
    switch (phase) {
    case DownloadPhase::Downloading:
        return DownloadJobState::Downloading;
    case DownloadPhase::Converting:
        return DownloadJobState::Converting;
    case DownloadPhase::Publishing:
        return DownloadJobState::Publishing;
    }
    return DownloadJobState::Failed;
}

// Only outward calls set this guard. Read-only snapshots remain available, while a callback
// cannot mutate vectors, admit jobs, or recursively invoke an adapter while it is in use.
class PortCall final {
  public:
    explicit PortCall(bool& flag) : flag_(flag) { flag_ = true; }
    ~PortCall() { flag_ = false; }
    PortCall(const PortCall&) = delete;
    PortCall& operator=(const PortCall&) = delete;

  private:
    bool& flag_;
};

} // namespace

struct DownloadService::Impl {
    struct Receipt {
        DownloadRequest request;
        std::vector<std::string> job_ids;
        std::string fingerprint;
        std::size_t retained_request_bytes{0};
        bool recovered{false};
        std::vector<std::string> removed_job_ids{};
    };

    struct Job {
        DownloadJobSnapshot view;
        // Recovery evidence is private, never authority for import or execution.
        std::filesystem::path candidate_mp3{};
        std::size_t receipt_index{0};
        std::size_t item_index{0};
        DownloadPhase phase{DownloadPhase::Downloading};
        std::int64_t started_at{0};
        std::int64_t last_observed_at{0};
        bool awaiting_confirmation{false};
        bool lyrics_review_finished{false};
        // Recovery telemetry remains Interrupted until the durable receipt is
        // acknowledged; it is not reconstructed transfer progress.
        std::optional<DownloadImportState> recovered_import{};
        // A primary error (for example Timeout) must not erase a late,
        // correlated publication/cleanup uncertainty when deciding retry.
        bool retry_requires_recovery{false};
        bool resume_on_close{false};
        std::optional<DownloadItem> restored_source{};
    };

    // A complete replacement of the history, prepared before it is saved.
    struct HistoryPlan {
        std::vector<Receipt> receipts;
        std::vector<Job> jobs;
        std::vector<DownloadArchivedRequest> archived_receipts;
        std::vector<std::string> released_job_ids;
        std::vector<DownloadRecoveryItem> recovery_items;
        std::vector<std::size_t> active;
        std::size_t retained_request_bytes{0};
    };

    DownloadExecution& execution;
    DownloadImport& importer;
    DownloadRequestIdentity* const identity;
    std::string prefix;
    const DownloadServiceLimits limits;
    std::vector<Receipt> receipts;
    std::vector<Job> jobs;
    std::vector<DownloadArchivedRequest> archived_receipts;
    // Jobs whose archived receipts left, oldest first.
    std::vector<std::string> released_job_ids;
    std::vector<std::string> acknowledged_archived_job_ids;
    std::optional<HistoryPlan> staged_archive;
    std::vector<std::string> staged_removal;
    // Chosen with the session of that moment, so the confirmation keeps what was saved.
    std::vector<std::string> staged_released_job_ids;
    DownloadRecoveryReport recovery_report{};
    // Indices of the jobs with a native execution slot (L8: up to max_active_jobs).
    std::vector<std::size_t> active;
    std::size_t retained_request_bytes{0};
    std::uint64_t next_id{1};
    bool valid_configuration;
    bool closed{false};
    bool preserve_queue_on_close{false};
    bool calling_port{false};
    bool restoration_performed{false};
    bool restored_queue_pending{false};

    Impl(DownloadExecution& worker, DownloadImport& local_import, std::string id_prefix, DownloadServiceLimits caps,
         DownloadRequestIdentity* request_identity)
        : execution(worker), importer(local_import), identity(request_identity), prefix(std::move(id_prefix)),
          limits(caps), valid_configuration(validPrefix(prefix) && limits.max_jobs > 0 && limits.max_requests > 0 &&
                                            limits.max_retained_request_bytes > 0 && limits.job_timeout_ms > 0 &&
                                            limits.max_active_jobs > 0 &&
                                            limits.max_active_jobs <= download_service_max_active_jobs) {}

    // Releases the native execution slot of a job that reached a terminal state.
    void release(const Job& job) {
        const auto index = static_cast<std::size_t>(&job - jobs.data());
        std::erase(active, index);
    }
    bool holdsSlot(const std::size_t index) const { return std::ranges::find(active, index) != active.end(); }

    Job* find(const std::string_view id) noexcept {
        const auto found =
            std::find_if(jobs.begin(), jobs.end(), [id](const Job& job) { return job.view.job_id == id; });
        return found == jobs.end() ? nullptr : &*found;
    }

    Job* recoveredDiscardTarget(const std::string_view id) noexcept {
        if (calling_port || closed || staged_archive || !valid_configuration)
            return nullptr;
        auto* const job = find(id);
        if (!job || job->view.state != DownloadJobState::Interrupted || job->recovered_import ||
            !receipts[job->receipt_index].recovered)
            return nullptr;
        return job;
    }

    DownloadSubmissionError checkReplayFingerprint(const DownloadRequest& request, const std::string_view expected) {
        if (identity == nullptr)
            return DownloadSubmissionError::NotAvailable;
        try {
            const PortCall guard(calling_port);
            const auto fingerprint = identity->fingerprint(request);
            if (!validFingerprint(fingerprint))
                return DownloadSubmissionError::NotAvailable;
            return fingerprint == expected ? DownloadSubmissionError::None : DownloadSubmissionError::InvalidRequest;
        } catch (...) {
            return DownloadSubmissionError::NotAvailable;
        }
    }

    static const DownloadItem* retainedSource(const Job& job, std::span<const Receipt> active_receipts) noexcept {
        if (job.restored_source)
            return &*job.restored_source;
        const auto& receipt = active_receipts[job.receipt_index];
        return job.item_index < receipt.request.items.size() ? &receipt.request.items[job.item_index] : nullptr;
    }

    const YoutubeAudioItem* livePublishedYoutubeSource(const Job& job) const noexcept {
        if (job.lyrics_review_finished || job.view.completed_mp3.empty() || job.receipt_index >= receipts.size() ||
            (job.view.state != DownloadJobState::Completed && job.view.state != DownloadJobState::Importing &&
             job.view.state != DownloadJobState::Imported && job.view.state != DownloadJobState::ImportFailed))
            return nullptr;
        const auto* item = retainedSource(job, receipts);
        return item && item->youtube ? &*item->youtube : nullptr;
    }

    static bool settled(const DownloadJobState state) {
        return state == DownloadJobState::Cancelled || state == DownloadJobState::Failed ||
               state == DownloadJobState::Completed || state == DownloadJobState::Imported;
    }

    bool eligibleForArchive(const std::size_t receipt_index) const {
        return std::ranges::all_of(jobs, [&](const Job& job) {
            if (job.receipt_index != receipt_index)
                return true;
            if (!settled(job.view.state))
                return false;
            // A live YouTube publication can still supply a lyric offer.
            const auto* source = livePublishedYoutubeSource(job);
            return !source || !source->fetch_lyrics;
        });
    }

    // A settled or interrupted item never changes on its own, so a removal
    // staged earlier still applies after the remaining downloads have moved on.
    static bool removable(const Job& job) {
        return (settled(job.view.state) || job.view.state == DownloadJobState::Interrupted) &&
               !job.awaiting_confirmation && job.recovered_import != DownloadImportState::Pending;
    }

    static DownloadArchivedRequest archivedRequest(const Receipt& receipt) {
        return {
            .request_id = receipt.request.request_id, .fingerprint = receipt.fingerprint, .job_ids = receipt.job_ids};
    }

    // Copies the jobs that stay. receipt_indices holds the new place of each
    // receipt, or the receipt count for one that leaves.
    void keepJobs(HistoryPlan& plan, const std::span<const std::size_t> receipt_indices,
                  const std::unordered_set<std::string_view>& removed) const {
        std::vector<std::size_t> job_indices(jobs.size(), jobs.size());
        for (std::size_t index = 0; index < jobs.size(); ++index) {
            const auto& job = jobs[index];
            const auto receipt_index = receipt_indices[job.receipt_index];
            if (receipt_index == receipts.size() || removed.contains(job.view.job_id))
                continue;
            job_indices[index] = plan.jobs.size();
            plan.jobs.push_back(job);
            plan.jobs.back().receipt_index = receipt_index;
        }
        // A job that holds an execution slot is never settled, so it stays.
        for (const auto index : active)
            plan.active.push_back(job_indices[index]);
        for (const auto& item : recovery_report.items)
            if (std::ranges::any_of(plan.jobs, [&](const Job& job) { return job.view.job_id == item.job_id; }))
                plan.recovery_items.push_back(item);
    }

    std::optional<HistoryPlan> planRemoval(const std::span<const std::string> ids) const {
        const std::unordered_set<std::string_view> selected(ids.begin(), ids.end());
        const auto found = std::ranges::count_if(
            jobs, [&](const Job& job) { return selected.contains(job.view.job_id) && removable(job); });
        if (selected.empty() || static_cast<std::size_t>(found) != selected.size())
            return std::nullopt;
        HistoryPlan plan;
        plan.archived_receipts = archived_receipts;
        plan.released_job_ids = released_job_ids;
        std::vector<std::size_t> receipt_indices(receipts.size(), receipts.size());
        for (std::size_t index = 0; index < receipts.size(); ++index) {
            auto receipt = receipts[index];
            std::vector<std::string> removed;
            for (const auto& id : receipt.job_ids)
                if (selected.contains(id) ||
                    std::ranges::find(receipt.removed_job_ids, id) != receipt.removed_job_ids.end())
                    removed.push_back(id);
            if (removed.size() == receipt.job_ids.size()) {
                plan.archived_receipts.push_back(archivedRequest(receipt));
                continue;
            }
            receipt.removed_job_ids = std::move(removed);
            receipt_indices[index] = plan.receipts.size();
            plan.retained_request_bytes += receipt.retained_request_bytes;
            plan.receipts.push_back(std::move(receipt));
        }
        keepJobs(plan, receipt_indices, selected);
        releaseOldestReceipts(plan);
        return plan;
    }

    // Only the receipts past the bound go. The jobs they name stay on record.
    static void releaseOldestReceipts(HistoryPlan& plan) {
        auto& archived = plan.archived_receipts;
        if (archived.size() <= download_checkpoint_max_archived_receipts)
            return;
        const auto kept = archived.end() - static_cast<std::ptrdiff_t>(download_checkpoint_max_archived_receipts);
        for (auto receipt = archived.begin(); receipt != kept; ++receipt)
            plan.released_job_ids.insert(plan.released_job_ids.end(), receipt->job_ids.begin(), receipt->job_ids.end());
        archived.erase(archived.begin(), kept);
    }

    // Past its own bound, the record drops the oldest jobs that the saved session no longer names. False when
    // too many are still named: without them, the session would not match the history at the next start.
    bool boundReleasedJobs(std::vector<std::string>& released) {
        const PortCall guard(calling_port);
        for (auto id = released.begin();
             id != released.end() && released.size() > download_checkpoint_max_released_job_ids;)
            id = importer.remembersReceipt(*id) ? id + 1 : released.erase(id);
        return released.size() <= download_checkpoint_max_released_job_ids;
    }

    // The jobs whose imports the saved session retired or, once released, no longer names.
    std::vector<std::string> retiredImportJobIds() const {
        std::vector<std::string> result;
        std::ranges::copy_if(released_job_ids, std::back_inserter(result),
                             [&](const std::string& id) { return !importer.remembersReceipt(id); });
        const auto committed = importer.committedRetiredImportJobIds();
        result.insert(result.end(), committed.begin(), committed.end());
        boundPastJobs(result);
        return result;
    }

    // Proof past the bound is only held longer, never wrong.
    static void boundPastJobs(std::vector<std::string>& ids) {
        if (ids.size() > max_retired_job_ids)
            ids.resize(max_retired_job_ids);
    }

    void commit(HistoryPlan& plan) noexcept {
        receipts.swap(plan.receipts);
        jobs.swap(plan.jobs);
        archived_receipts.swap(plan.archived_receipts);
        released_job_ids.swap(plan.released_job_ids);
        recovery_report.items.swap(plan.recovery_items);
        active.swap(plan.active);
        retained_request_bytes = plan.retained_request_bytes;
    }

    static std::optional<DownloadCheckpoint> makeCheckpoint(std::span<const Receipt> active_receipts,
                                                            std::span<const Job> active_jobs,
                                                            std::span<const DownloadArchivedRequest> archived,
                                                            std::span<const std::string> released,
                                                            const bool preserve_queue = false) {
        DownloadCheckpoint result;
        result.receipts.reserve(active_receipts.size());
        result.jobs.reserve(active_jobs.size());
        result.archived_receipts.assign(archived.begin(), archived.end());
        result.released_job_ids.assign(released.begin(), released.end());
        for (const auto& receipt : active_receipts) {
            if (!validFingerprint(receipt.fingerprint))
                return std::nullopt;
            result.receipts.push_back({.request_id = receipt.request.request_id,
                                       .fingerprint = receipt.fingerprint,
                                       .job_ids = receipt.job_ids,
                                       .retained_request_bytes = receipt.retained_request_bytes,
                                       .removed_job_ids = receipt.removed_job_ids});
        }
        for (const auto& job : active_jobs) {
            auto view = job.view;
            if (!job.candidate_mp3.empty())
                view.completed_mp3 = job.candidate_mp3;
            if (preserve_queue && view.state == DownloadJobState::Queued && !job.awaiting_confirmation) {
                if (const auto* source = retainedSource(job, active_receipts))
                    result.resumable_jobs.push_back({view.job_id, *source});
            }
            result.jobs.push_back(std::move(view));
        }
        if (!validDownloadCheckpoint(result))
            return std::nullopt;
        return result;
    }

    // The history without these items; nullopt when any of them cannot go or the result would not be valid.
    std::optional<DownloadCheckpoint> removalCheckpoint(const std::span<const std::string> ids) {
        auto plan = planRemoval(ids);
        if (!plan || !boundReleasedJobs(plan->released_job_ids))
            return std::nullopt;
        return makeCheckpoint(plan->receipts, plan->jobs, plan->archived_receipts, plan->released_job_ids);
    }

    static bool ambiguousFailure(const DownloadFailure error) {
        return error == DownloadFailure::Publication || error == DownloadFailure::InvalidResult ||
               error == DownloadFailure::Import;
    }

    void requestCancellation(Job& job, const DownloadFailure error) {
        job.retry_requires_recovery =
            job.retry_requires_recovery || job.phase == DownloadPhase::Publishing || ambiguousFailure(error);
        if (job.view.state == DownloadJobState::Cancelling) {
            // A new failure during draining must not disappear behind a human cancellation,
            // replace an earlier cause, or repeat the adapter cancellation request.
            if (job.view.error == DownloadFailure::None)
                job.view.error = error;
            return;
        }
        job.view.state = DownloadJobState::Cancelling;
        job.view.error = error;
        // Set Cancelling before calling the adapter: even a throwing cancellation is not
        // proof that I/O has stopped. Never issue a successor until a terminal poll arrives.
        try {
            const PortCall guard(calling_port);
            execution.cancel(job.view.job_id);
        } catch (...) {
        }
    }

    void applyImport(Job& job, const DownloadImportState result) {
        switch (result) {
        case DownloadImportState::Pending:
            job.view.state = DownloadJobState::Importing;
            job.view.error = DownloadFailure::None;
            return;
        case DownloadImportState::Committed:
            job.view.state = DownloadJobState::Completed;
            job.view.error = DownloadFailure::None;
            return;
        case DownloadImportState::Failed:
            break;
        }
        // Unknown statuses and exceptions never manufacture commitment. Failed
        // is a handoff result, not evidence that borrowed session I/O is stopped.
        job.view.state = DownloadJobState::ImportFailed;
        job.view.error = DownloadFailure::Import;
    }

    void applyRecoveredImport(Job& job, const DownloadImportState result) {
        switch (result) {
        case DownloadImportState::Pending:
            job.recovered_import = result;
            job.view.state = DownloadJobState::Interrupted;
            job.view.error = DownloadFailure::Unavailable;
            return;
        case DownloadImportState::Committed:
            job.recovered_import = result;
            job.view.state = DownloadJobState::Imported;
            job.view.error = DownloadFailure::None;
            for (auto& item : recovery_report.items)
                if (item.job_id == job.view.job_id)
                    item.disposition = DownloadRecoveryDisposition::Imported;
            return;
        case DownloadImportState::Failed:
            break;
        }
        job.recovered_import = DownloadImportState::Failed;
        job.view.state = DownloadJobState::Interrupted;
        job.view.error = DownloadFailure::Import;
    }

    bool import(Job& job) {
        auto result = DownloadImportState::Failed;
        try {
            const PortCall guard(calling_port);
            result = importer.begin(job.view.job_id, job.view.completed_mp3);
        } catch (...) {
        }
        applyImport(job, result);
        return result == DownloadImportState::Pending || result == DownloadImportState::Committed;
    }

    void observeImports() {
        for (auto& job : jobs) {
            const bool recovered = job.recovered_import == DownloadImportState::Pending;
            if (!recovered && job.view.state != DownloadJobState::Importing)
                continue;
            auto result = DownloadImportState::Failed;
            try {
                const PortCall guard(calling_port);
                result = importer.pollImport(job.view.job_id);
            } catch (...) {
            }
            if (recovered)
                applyRecoveredImport(job, result);
            else
                applyImport(job, result);
        }
    }

    bool validProgress(const Job& job, const DownloadExecutionUpdate& update) const {
        return validPhase(update.phase) && update.phase >= job.phase &&
               (update.phase != job.phase || update.completed_units >= job.view.completed_units) &&
               (!update.total_units.has_value() || update.completed_units <= *update.total_units);
    }

    void applyProgress(Job& job, const DownloadExecutionUpdate& update) {
        job.phase = update.phase;
        job.view.completed_units = update.completed_units;
        job.view.total_units = update.total_units;
    }

    void failTerminal(Job& job, const DownloadFailure error) {
        job.retry_requires_recovery =
            job.retry_requires_recovery || job.phase == DownloadPhase::Publishing || ambiguousFailure(error);
        job.view.state = DownloadJobState::Failed;
        job.view.error = error;
        job.view.completed_mp3.clear();
        release(job);
    }

    void observe(Job& job, const DownloadExecutionUpdate& update) {
        if (update.job_id != job.view.job_id)
            return;
        const bool terminal = terminalState(update.state);
        const bool payload_valid = validPayload(update);
        if (job.view.state == DownloadJobState::Cancelling) {
            // A stop acknowledgement need not repeat progress. Keep the last observed
            // counters, but never accept malformed payloads or unknown states as success.
            if (!terminal) {
                if (!payload_valid)
                    requestCancellation(job, DownloadFailure::InvalidResult);
                return;
            }
            job.retry_requires_recovery =
                job.retry_requires_recovery || !payload_valid || update.phase == DownloadPhase::Publishing ||
                update.state == DownloadExecutionState::Published || ambiguousFailure(update.error);
            if (job.view.error != DownloadFailure::None)
                failTerminal(job, job.view.error);
            else if (!payload_valid)
                failTerminal(job, DownloadFailure::InvalidResult);
            else if (update.state == DownloadExecutionState::Failed)
                failTerminal(job, update.error);
            else {
                job.view.completed_mp3.clear();
                if (job.resume_on_close && !job.retry_requires_recovery &&
                    update.state == DownloadExecutionState::Cancelled) {
                    job.view.state = DownloadJobState::Queued;
                    job.view.completed_units = 0;
                    job.view.total_units.reset();
                } else if (job.resume_on_close && job.retry_requires_recovery) {
                    // Keep the final as private recovery evidence without importing or restarting it.
                    job.view.state = DownloadJobState::Interrupted;
                    job.view.error = DownloadFailure::Unavailable;
                    if (update.state == DownloadExecutionState::Published)
                        job.candidate_mp3 = update.published_mp3;
                } else {
                    job.view.state = DownloadJobState::Cancelled;
                }
                release(job);
            }
            return;
        }

        const bool valid = payload_valid && validProgress(job, update) &&
                           (update.state != DownloadExecutionState::Published || !update.total_units.has_value() ||
                            update.completed_units == *update.total_units);
        if (!valid) {
            if (terminal)
                failTerminal(job, DownloadFailure::InvalidResult);
            else
                requestCancellation(job, DownloadFailure::InvalidResult);
            return;
        }

        applyProgress(job, update);
        switch (update.state) {
        case DownloadExecutionState::Running:
            job.view.state = jobState(update.phase);
            break;
        case DownloadExecutionState::Published:
            job.view.state = DownloadJobState::Publishing;
            job.view.completed_mp3 = update.published_mp3;
            (void)import(job);
            release(job);
            break;
        case DownloadExecutionState::Failed:
            failTerminal(job, update.error);
            break;
        case DownloadExecutionState::Cancelled:
            job.view.state = DownloadJobState::Cancelled;
            release(job);
            break;
        }
    }
};

DownloadService::DownloadService(DownloadExecution& execution, DownloadImport& importer, std::string prefix,
                                 DownloadServiceLimits limits, DownloadRequestIdentity* identity)
    : impl_(std::make_unique<Impl>(execution, importer, std::move(prefix), limits, identity)) {}
DownloadService::~DownloadService() = default;

std::optional<PublishedYoutubeAudio> DownloadService::publishedYoutubeAudio(const std::string_view job_id) const {
    auto& state = *impl_;
    if (state.calling_port || job_id.empty() || job_id.size() > 64)
        return {};
    const auto* job = state.find(job_id);
    if (!job)
        return {};
    const auto* source = state.livePublishedYoutubeSource(*job);
    if (!source || !validPublishedPath(job->view.completed_mp3))
        return {};
    return PublishedYoutubeAudio{job->view.job_id, job->view.completed_mp3, *source};
}
bool DownloadService::finishPublishedLyricsReview(const std::string_view job_id) {
    auto& state = *impl_;
    if (state.calling_port || state.closed || job_id.empty() || job_id.size() > 64)
        return false;
    auto* job = state.find(job_id);
    if (!job)
        return false;
    const auto* source = state.livePublishedYoutubeSource(*job);
    if (!source || !source->fetch_lyrics)
        return false;
    if (state.staged_archive) {
        // An unfinished review kept this job in the archive's survivor set.
        auto& jobs = state.staged_archive->jobs;
        const auto survivor =
            std::ranges::find_if(jobs, [job_id](const auto& item) { return item.view.job_id == job_id; });
        if (survivor == jobs.end())
            return false;
        survivor->lyrics_review_finished = true;
    }
    job->lyrics_review_finished = true;
    return true;
}

std::optional<DownloadCheckpoint> DownloadService::checkpoint() {
    const auto& state = *impl_;
    if (state.calling_port || !state.valid_configuration || state.identity == nullptr)
        return std::nullopt;
    return Impl::makeCheckpoint(state.receipts, state.jobs, state.archived_receipts, state.released_job_ids,
                                state.preserve_queue_on_close);
}

bool DownloadService::restore(const DownloadCheckpoint& checkpoint) { return restoreImpl(checkpoint, {}, false); }

bool DownloadService::restore(const DownloadCheckpoint& checkpoint,
                              const std::span<const DownloadImportReceipt> confirmed_imports) {
    return restoreImpl(checkpoint, confirmed_imports, true);
}

DownloadRecoveryReport DownloadService::recoveryReport() const { return impl_->recovery_report; }
bool DownloadService::hasUnconfirmedRestoredQueue() const noexcept { return impl_->restored_queue_pending; }
void DownloadService::confirmRestoredQueue() noexcept {
    if (!impl_->calling_port)
        impl_->restored_queue_pending = false;
}

bool DownloadService::restoreWithFreshNamespace(const DownloadCheckpoint& checkpoint) {
    return restoreImpl(checkpoint, {}, false, true);
}
bool DownloadService::restoreWithFreshNamespace(const DownloadCheckpoint& checkpoint,
                                                std::span<const DownloadImportReceipt> confirmed_imports) {
    return restoreImpl(checkpoint, confirmed_imports, true, true);
}

bool DownloadService::restoreImpl(const DownloadCheckpoint& checkpoint,
                                  const std::span<const DownloadImportReceipt> confirmed_imports, const bool reconcile,
                                  const bool fresh_namespace) {
    auto& state = *impl_;
    if (state.calling_port || state.closed || !state.valid_configuration || state.identity == nullptr ||
        state.restoration_performed || !state.active.empty() || !state.receipts.empty() || !state.jobs.empty() ||
        !state.archived_receipts.empty() || !state.released_job_ids.empty() || state.staged_archive)
        return false;

    const auto fail = [&](const DownloadRecoveryStatus status) {
        state.recovery_report = {.status = status};
        return false;
    };
    // Validate and allocate a complete replacement before committing any ownership.
    // Stored paths are copied only as private evidence, never passed to a port.
    try {
        if (!validDownloadCheckpoint(checkpoint) || checkpoint.receipts.size() > state.limits.max_requests ||
            checkpoint.jobs.size() > state.limits.max_jobs ||
            (reconcile && !isValidDownloadImportReceipts(confirmed_imports)))
            return fail(DownloadRecoveryStatus::InvalidHistory);
        auto prefix = state.prefix;
        const auto has_past_id = [&](const auto& matches) {
            return std::ranges::any_of(checkpoint.released_job_ids, matches) ||
                   std::ranges::any_of(checkpoint.archived_receipts,
                                       [&](const DownloadArchivedRequest& receipt) {
                                           return std::ranges::any_of(receipt.job_ids, matches);
                                       }) ||
                   std::ranges::any_of(checkpoint.receipts, [&](const DownloadCheckpointReceipt& receipt) {
                       return std::ranges::any_of(receipt.removed_job_ids, matches);
                   });
        };
        const auto conflicts = [&](const std::string& candidate) {
            const auto family = candidate + '-';
            const auto in_family = [&](const std::string_view id) { return id.starts_with(family); };
            return std::ranges::any_of(checkpoint.jobs, in_family, &DownloadJobSnapshot::job_id) ||
                   std::ranges::any_of(confirmed_imports, in_family, &DownloadImportReceipt::job_id) ||
                   has_past_id(in_family);
        };
        if (conflicts(prefix)) {
            if (!fresh_namespace)
                return fail(DownloadRecoveryStatus::NamespaceConflict);
            auto maximum_choices =
                checkpoint.jobs.size() + confirmed_imports.size() + checkpoint.released_job_ids.size() + 1;
            for (const auto& archived : checkpoint.archived_receipts)
                maximum_choices += archived.job_ids.size();
            for (const auto& receipt : checkpoint.receipts)
                maximum_choices += receipt.removed_job_ids.size();
            bool selected = false;
            // Keep the existing three-digit families, then widen the suffix
            // within the 40-byte prefix limit. The delimiter makes all families
            // disjoint, so each retained ID excludes at most one candidate.
            for (std::size_t index = 1; index <= maximum_choices; ++index) {
                const auto number = std::to_string(index);
                if (number.size() > 4)
                    return fail(DownloadRecoveryStatus::NamespaceConflict);
                const auto width = std::max<std::size_t>(3, number.size());
                auto candidate =
                    prefix.substr(0, 40 - 2 - width) + "-r" + std::string(width - number.size(), '0') + number;
                if (!conflicts(candidate)) {
                    prefix = std::move(candidate);
                    selected = true;
                    break;
                }
            }
            if (!selected)
                return fail(DownloadRecoveryStatus::NamespaceConflict);
        }
        std::size_t retained_bytes = 0;
        for (const auto& receipt : checkpoint.receipts) {
            if (receipt.retained_request_bytes > state.limits.max_retained_request_bytes - retained_bytes)
                return fail(DownloadRecoveryStatus::InvalidHistory);
            retained_bytes += receipt.retained_request_bytes;
        }

        DownloadRecoveryReport report;
        if (reconcile) {
            report.status = DownloadRecoveryStatus::Ready;
            report.items.reserve(checkpoint.jobs.size());
            report.session_only_job_ids.reserve(confirmed_imports.size());
            for (const auto& receipt : confirmed_imports)
                if (std::ranges::none_of(
                        checkpoint.jobs,
                        [&](const DownloadJobSnapshot& job) { return job.job_id == receipt.job_id; }) &&
                    !has_past_id([&](const std::string& id) { return id == receipt.job_id; }))
                    report.session_only_job_ids.push_back(receipt.job_id);
        }
        std::vector<Impl::Job> jobs;
        jobs.reserve(checkpoint.jobs.size());
        for (const auto& original : checkpoint.jobs) {
            auto view = original;
            auto candidate = std::move(view.completed_mp3);
            view.completed_mp3.clear();
            std::optional<DownloadItem> restored_source;
            auto disposition = DownloadRecoveryDisposition::Unchanged;
            const auto receipt = std::ranges::find(confirmed_imports, original.job_id, &DownloadImportReceipt::job_id);
            const auto resume =
                std::ranges::find(checkpoint.resumable_jobs, original.job_id, &DownloadResumeEntry::job_id);
            if (reconcile && receipt != confirmed_imports.end()) {
                if ((!candidate.empty() && candidate != receipt->source_path) ||
                    view.state == DownloadJobState::Failed || view.state == DownloadJobState::Cancelled ||
                    view.state == DownloadJobState::Cancelling)
                    return fail(DownloadRecoveryStatus::ReceiptConflict);
                // The confirmed receipt recognises the historical queue commit.
                // It supplies missing path evidence, not file/action authority,
                // and never invents progress absent from the older checkpoint.
                if (candidate.empty())
                    candidate = receipt->source_path;
                view.state = DownloadJobState::Imported;
                view.error = DownloadFailure::None;
                disposition = DownloadRecoveryDisposition::Imported;
            } else if (resume != checkpoint.resumable_jobs.end()) {
                restored_source = resume->item;
            } else {
                switch (view.state) {
                case DownloadJobState::Queued:
                case DownloadJobState::Downloading:
                case DownloadJobState::Converting:
                case DownloadJobState::Publishing:
                case DownloadJobState::Cancelling:
                case DownloadJobState::ImportFailed:
                case DownloadJobState::Importing:
                    view.state = DownloadJobState::Interrupted;
                    view.error = DownloadFailure::Unavailable;
                    disposition = original.state == DownloadJobState::ImportFailed ||
                                          original.state == DownloadJobState::Importing
                                      ? DownloadRecoveryDisposition::Unconfirmed
                                      : DownloadRecoveryDisposition::Interrupted;
                    break;
                case DownloadJobState::Completed:
                case DownloadJobState::Imported:
                    if (reconcile) {
                        view.state = DownloadJobState::Interrupted;
                        view.error = DownloadFailure::Unavailable;
                        disposition = DownloadRecoveryDisposition::Unconfirmed;
                    }
                    break;
                case DownloadJobState::Cancelled:
                case DownloadJobState::Failed:
                case DownloadJobState::Interrupted:
                    break;
                }
            }
            if (reconcile)
                report.items.push_back({original.job_id, disposition});
            jobs.push_back({.view = std::move(view),
                            .candidate_mp3 = std::move(candidate),
                            .restored_source = std::move(restored_source)});
        }

        // New receipt-supplied paths must fit the checkpoint's own stricter
        // representation bounds too. This remains pure lexical validation.
        if (reconcile) {
            auto prospective = checkpoint;
            prospective.resumable_jobs.clear();
            for (std::size_t index = 0; index < jobs.size(); ++index) {
                prospective.jobs[index] = jobs[index].view;
                prospective.jobs[index].completed_mp3 = jobs[index].candidate_mp3;
            }
            if (!validDownloadCheckpoint(prospective))
                return fail(DownloadRecoveryStatus::InvalidHistory);
        }

        std::vector<Impl::Receipt> receipts;
        receipts.reserve(checkpoint.receipts.size());
        for (std::size_t receipt_index = 0; receipt_index < checkpoint.receipts.size(); ++receipt_index) {
            const auto& original = checkpoint.receipts[receipt_index];
            for (std::size_t item_index = 0; item_index < original.job_ids.size(); ++item_index) {
                if (std::ranges::find(original.removed_job_ids, original.job_ids[item_index]) !=
                    original.removed_job_ids.end())
                    continue;
                const auto found = std::find_if(jobs.begin(), jobs.end(), [&](const Impl::Job& job) {
                    return job.view.job_id == original.job_ids[item_index];
                });
                if (found == jobs.end())
                    return fail(DownloadRecoveryStatus::InvalidHistory);
                found->receipt_index = receipt_index;
                found->item_index = item_index;
            }
            receipts.push_back({.request = {.request_id = original.request_id},
                                .job_ids = original.job_ids,
                                .fingerprint = original.fingerprint,
                                .retained_request_bytes = original.retained_request_bytes,
                                .recovered = true,
                                .removed_job_ids = original.removed_job_ids});
        }

        auto archived = checkpoint.archived_receipts;
        auto released = checkpoint.released_job_ids;
        state.prefix.swap(prefix);
        state.receipts.swap(receipts);
        state.jobs.swap(jobs);
        state.archived_receipts.swap(archived);
        state.released_job_ids.swap(released);
        state.recovery_report = std::move(report);
        state.retained_request_bytes = retained_bytes;
        state.restoration_performed = true;
        state.restored_queue_pending =
            std::ranges::any_of(state.jobs, [](const Impl::Job& job) { return job.restored_source.has_value(); });
        return true;
    } catch (...) {
        return fail(DownloadRecoveryStatus::InvalidHistory);
    }
}

DownloadSubmissionResult DownloadService::submit(const DownloadRequest& request) { return submitImpl(request, false); }

DownloadSubmissionResult DownloadService::submitStaged(const DownloadRequest& request) {
    return submitImpl(request, true);
}

bool DownloadService::confirmStaged(const std::string_view request_id) {
    auto& state = *impl_;
    if (state.calling_port || state.staged_archive || !validUuid(request_id))
        return false;
    auto canonical_id = std::string{request_id};
    std::transform(canonical_id.begin(), canonical_id.end(), canonical_id.begin(), asciiLower);
    const auto receipt = std::find_if(state.receipts.begin(), state.receipts.end(), [&](const Impl::Receipt& item) {
        return item.request.request_id == canonical_id;
    });
    if (receipt == state.receipts.end())
        return false;
    const auto index = static_cast<std::size_t>(receipt - state.receipts.begin());
    for (auto& job : state.jobs)
        if (job.receipt_index == index)
            job.awaiting_confirmation = false;
    // Confirmation is not a state transition: cancelled and recovered jobs stay inert.
    return true;
}

bool DownloadService::holdsRequest(const std::string_view request_id) const noexcept {
    const auto& state = *impl_;
    return std::ranges::any_of(
               state.receipts,
               [&](const Impl::Receipt& receipt) { return receipt.request.request_id == request_id; }) ||
           std::ranges::find(state.archived_receipts, request_id, &DownloadArchivedRequest::request_id) !=
               state.archived_receipts.end();
}

DownloadSubmissionResult DownloadService::submitImpl(const DownloadRequest& request, const bool staged) {
    auto& state = *impl_;
    if (state.calling_port)
        return {.error = DownloadSubmissionError::Busy};
    if (state.closed || !state.valid_configuration)
        return {.error = DownloadSubmissionError::NotAvailable};
    if (staged && state.identity == nullptr)
        return {.error = DownloadSubmissionError::NotAvailable};
    if (!validRequest(request))
        return {.error = DownloadSubmissionError::InvalidRequest};

    auto canonical_id = request.request_id;
    std::transform(canonical_id.begin(), canonical_id.end(), canonical_id.begin(), asciiLower);
    const auto previous =
        std::find_if(state.receipts.begin(), state.receipts.end(), [&canonical_id](const Impl::Receipt& receipt) {
            return receipt.request.request_id == canonical_id;
        });
    if (previous != state.receipts.end()) {
        if (previous->recovered) {
            const auto error = state.checkReplayFingerprint(request, previous->fingerprint);
            if (error != DownloadSubmissionError::None)
                return {.error = error};
        } else if (previous->request.items != request.items) {
            return {.error = DownloadSubmissionError::InvalidRequest};
        }
        const auto receipt_index = static_cast<std::size_t>(previous - state.receipts.begin());
        if (!staged && std::any_of(state.jobs.begin(), state.jobs.end(), [&](const Impl::Job& job) {
                return job.receipt_index == receipt_index && job.awaiting_confirmation;
            }))
            return {.error = DownloadSubmissionError::Busy};
        return {.error = DownloadSubmissionError::None, .job_ids = previous->job_ids};
    }
    const auto archived =
        std::ranges::find(state.archived_receipts, canonical_id, &DownloadArchivedRequest::request_id);
    if (archived != state.archived_receipts.end()) {
        const auto error = state.checkReplayFingerprint(request, archived->fingerprint);
        if (error != DownloadSubmissionError::None)
            return {.error = error};
        return {.error = DownloadSubmissionError::None, .job_ids = archived->job_ids};
    }
    if (state.staged_archive || !state.staged_removal.empty())
        return {.error = DownloadSubmissionError::Busy};

    const auto count = request.items.size();
    if (state.receipts.size() >= state.limits.max_requests || count > state.limits.max_jobs - state.jobs.size() ||
        count > std::numeric_limits<std::uint64_t>::max() - state.next_id)
        return {.error = DownloadSubmissionError::LimitExceeded};

    // Strings were bounded before counting. Subtraction keeps configured SIZE_MAX budgets
    // safe; this counts retained strings and the explicit lyrics-choice byte,
    // not physical allocator/container overhead. Untyped requests retain v1 accounting.
    std::size_t bytes = request.request_id.size();
    for (const auto& item : request.items)
        bytes += retainedItemBytes(item);
    if (bytes > state.limits.max_retained_request_bytes - state.retained_request_bytes)
        return {.error = DownloadSubmissionError::LimitExceeded};

    std::string fingerprint;
    if (state.identity != nullptr) {
        try {
            const PortCall guard(state.calling_port);
            fingerprint = state.identity->fingerprint(request);
        } catch (...) {
            return {.error = DownloadSubmissionError::NotAvailable};
        }
        if (!validFingerprint(fingerprint))
            return {.error = DownloadSubmissionError::NotAvailable};
    }

    Impl::Receipt receipt{.request = request, .fingerprint = std::move(fingerprint), .retained_request_bytes = bytes};
    receipt.request.request_id = std::move(canonical_id);
    receipt.job_ids.reserve(count);
    std::vector<Impl::Job> new_jobs;
    new_jobs.reserve(count);
    for (std::size_t index = 0; index < count; ++index) {
        auto id = state.prefix + "-" + std::to_string(state.next_id + index);
        receipt.job_ids.push_back(id);
        new_jobs.push_back({.view = {.job_id = std::move(id), .title = request.items[index].title},
                            .receipt_index = state.receipts.size(),
                            .item_index = index,
                            .awaiting_confirmation = staged});
    }
    DownloadSubmissionResult result{.error = DownloadSubmissionError::None, .job_ids = receipt.job_ids};
    if (staged) {
        // Recovered candidate paths count towards the checkpoint's separate logical
        // budget. Validate the complete prospective representation before consuming
        // any IDs, request quota or ownership; configured service caps cannot relax it.
        auto prospective = checkpoint();
        if (!prospective)
            return {.error = DownloadSubmissionError::NotAvailable};
        prospective->receipts.push_back({.request_id = receipt.request.request_id,
                                         .fingerprint = receipt.fingerprint,
                                         .job_ids = receipt.job_ids,
                                         .retained_request_bytes = receipt.retained_request_bytes});
        for (const auto& job : new_jobs)
            prospective->jobs.push_back(job.view);
        if (!validDownloadCheckpoint(*prospective))
            return {.error = DownloadSubmissionError::LimitExceeded};
    }
    // All potentially allocating copies/reservations happen before admission is committed.
    // Stored receipt indices keep jobs independent of vector relocation and browser lifetime.
    state.receipts.reserve(state.receipts.size() + 1);
    state.jobs.reserve(state.jobs.size() + count);
    state.receipts.push_back(std::move(receipt));
    for (auto& job : new_jobs)
        state.jobs.push_back(std::move(job));
    state.next_id += count;
    state.retained_request_bytes += bytes;
    return result;
}

std::vector<DownloadJobSnapshot> DownloadService::snapshot() const {
    std::vector<DownloadJobSnapshot> result;
    result.reserve(impl_->jobs.size());
    for (const auto& job : impl_->jobs)
        result.push_back(job.view);
    return result;
}
bool DownloadService::hasActiveExecution() const noexcept { return !impl_->active.empty(); }

DownloadServiceCapacity DownloadService::capacity() const noexcept {
    const auto& state = *impl_;
    return {.jobs = state.jobs.size(),
            .max_jobs = state.limits.max_jobs,
            .requests = state.receipts.size(),
            .max_requests = state.limits.max_requests,
            .retained_request_bytes = state.retained_request_bytes,
            .max_retained_request_bytes = state.limits.max_retained_request_bytes};
}

bool DownloadService::canArchiveSettled() const {
    const auto& state = *impl_;
    if (state.calling_port || state.closed || !state.valid_configuration || state.identity == nullptr ||
        state.staged_archive || !state.staged_removal.empty() || !state.active.empty() ||
        std::ranges::any_of(state.jobs, [](const Impl::Job& job) {
            return job.awaiting_confirmation || job.view.state == DownloadJobState::Queued ||
                   job.view.state == DownloadJobState::Importing ||
                   job.recovered_import == DownloadImportState::Pending;
        }))
        return false;
    for (std::size_t index = 0; index < state.receipts.size(); ++index)
        if (state.eligibleForArchive(index))
            return true;
    return false;
}

std::optional<DownloadCheckpoint> DownloadService::stageSettledArchive() {
    if (!canArchiveSettled())
        return std::nullopt;
    auto& state = *impl_;
    try {
        Impl::HistoryPlan plan;
        plan.archived_receipts = state.archived_receipts;
        plan.released_job_ids = state.released_job_ids;
        plan.receipts.reserve(state.receipts.size());
        plan.jobs.reserve(state.jobs.size());
        std::vector<std::size_t> retained_indices(state.receipts.size(), state.receipts.size());
        for (std::size_t index = 0; index < state.receipts.size(); ++index) {
            const auto& receipt = state.receipts[index];
            if (state.eligibleForArchive(index)) {
                plan.archived_receipts.push_back(Impl::archivedRequest(receipt));
            } else {
                retained_indices[index] = plan.receipts.size();
                plan.retained_request_bytes += receipt.retained_request_bytes;
                plan.receipts.push_back(receipt);
            }
        }
        state.keepJobs(plan, retained_indices, {});
        Impl::releaseOldestReceipts(plan);
        if (!state.boundReleasedJobs(plan.released_job_ids))
            return std::nullopt;
        auto candidate = Impl::makeCheckpoint(plan.receipts, plan.jobs, plan.archived_receipts, plan.released_job_ids);
        if (!candidate)
            return std::nullopt;
        state.staged_archive.emplace(std::move(plan));
        return candidate;
    } catch (...) {
        return std::nullopt;
    }
}

bool DownloadService::confirmSettledArchive() noexcept {
    auto& state = *impl_;
    if (state.calling_port || !state.staged_archive)
        return false;
    state.commit(*state.staged_archive);
    state.staged_archive.reset();
    return true;
}

bool DownloadService::canRemove(const std::string_view job_id) const {
    auto& state = *impl_;
    if (state.calling_port || state.closed || !state.valid_configuration || state.identity == nullptr ||
        state.staged_archive || !state.staged_removal.empty())
        return false;
    const auto* job = state.find(job_id);
    return job && Impl::removable(*job);
}

bool DownloadService::canRemoveAll(const std::span<const std::string> job_ids) const {
    if (!std::ranges::all_of(job_ids, [&](const std::string& id) { return canRemove(id); }))
        return false;
    try {
        return impl_->removalCheckpoint(job_ids).has_value();
    } catch (...) {
        return false;
    }
}

std::optional<DownloadCheckpoint> DownloadService::stageRemoval(const std::span<const std::string> job_ids) {
    auto& state = *impl_;
    if (!std::ranges::all_of(job_ids, [&](const std::string& id) { return canRemove(id); }))
        return std::nullopt;
    try {
        std::vector<std::string> staged(job_ids.begin(), job_ids.end());
        auto candidate = state.removalCheckpoint(staged);
        if (candidate) {
            auto released = candidate->released_job_ids;
            state.staged_released_job_ids.swap(released);
            state.staged_removal.swap(staged);
        }
        return candidate;
    } catch (...) {
        return std::nullopt;
    }
}

bool DownloadService::confirmRemoval() noexcept {
    auto& state = *impl_;
    if (state.calling_port || state.staged_removal.empty())
        return false;
    try {
        auto plan = state.planRemoval(state.staged_removal);
        if (!plan)
            return false;
        plan->released_job_ids.swap(state.staged_released_job_ids);
        state.commit(*plan);
        state.staged_removal.clear();
        return true;
    } catch (...) {
        return false;
    }
}

void DownloadService::discardRemoval() noexcept { impl_->staged_removal.clear(); }

std::optional<std::filesystem::path> DownloadService::publishedMp3(const std::string_view job_id) const {
    const auto* job = impl_->find(job_id);
    if (!job || (job->view.state != DownloadJobState::Completed && job->view.state != DownloadJobState::Imported))
        return std::nullopt;
    const auto& path = job->view.state == DownloadJobState::Imported && !job->candidate_mp3.empty()
                           ? job->candidate_mp3
                           : job->view.completed_mp3;
    return validPublishedPath(path) ? std::optional{path} : std::nullopt;
}

std::vector<DownloadSong> DownloadService::songs() const {
    std::vector<DownloadSong> songs;
    for (const auto& job : impl_->jobs) {
        DownloadSong song{.job_id = job.view.job_id, .title = job.view.title};
        switch (job.view.state) {
        case DownloadJobState::Cancelling:
        case DownloadJobState::Cancelled:
        case DownloadJobState::Failed:
            continue;
        case DownloadJobState::Completed:
        case DownloadJobState::Imported:
            if (const auto file = publishedMp3(job.view.job_id)) {
                song.mp3 = *file;
                song.confirmed = true;
                break;
            }
            continue;
        case DownloadJobState::Queued:
        case DownloadJobState::Downloading:
        case DownloadJobState::Converting:
        case DownloadJobState::Publishing:
        case DownloadJobState::ImportFailed:
        case DownloadJobState::Interrupted:
        case DownloadJobState::Importing:
            song.mp3 = job.view.completed_mp3.empty() ? job.candidate_mp3 : job.view.completed_mp3;
            break;
        }
        if (const auto* source = Impl::retainedSource(job, impl_->receipts); source && source->youtube)
            song.artist = source->youtube->artist;
        songs.push_back(std::move(song));
    }
    return songs;
}

void DownloadService::retireArchivedImportReceipts() noexcept {
    auto& state = *impl_;
    if (state.calling_port)
        return;
    try {
        // The oldest come first: those past the bound get their turn later.
        auto archived_job_ids = state.released_job_ids;
        for (const auto& receipt : state.archived_receipts)
            archived_job_ids.insert(archived_job_ids.end(), receipt.job_ids.begin(), receipt.job_ids.end());
        for (const auto& receipt : state.receipts)
            archived_job_ids.insert(archived_job_ids.end(), receipt.removed_job_ids.begin(),
                                    receipt.removed_job_ids.end());
        if (archived_job_ids.empty())
            return;
        Impl::boundPastJobs(archived_job_ids);
        state.acknowledged_archived_job_ids.swap(archived_job_ids);
        const PortCall guard(state.calling_port);
        if (!state.released_job_ids.empty())
            state.importer.forgetReceipts(state.released_job_ids);
        state.importer.retireArchivedReceipts(state.acknowledged_archived_job_ids);
    } catch (...) {
        // The checkpoint is already committed. Receipt compaction may be
        // offered again on a later authoritative load or archive acknowledgement.
    }
}

void DownloadService::tick(const std::int64_t now_ms, const std::function<bool()>& allow_start) {
    auto& state = *impl_;
    if (state.calling_port || state.staged_archive || !state.valid_configuration)
        return;
    // A published job owns no native execution slot. Its durable handoff is
    // observed separately, including after shutdown, without a download clock
    // or execution cancellation being applied to the borrowed session writer.
    state.observeImports();
    // A tick that starts a job polls nothing else, as with a single slot; the
    // running jobs are polled on the next tick.
    const auto next =
        state.closed || state.restored_queue_pending || state.active.size() >= state.limits.max_active_jobs
            ? state.jobs.end()
            : std::find_if(state.jobs.begin(), state.jobs.end(),
                           [](const Impl::Job& job) { return job.view.state == DownloadJobState::Queued; });
    if (next != state.jobs.end() && !next->awaiting_confirmation) {
        ArchivedDownloadJobEvidence archive_evidence{.archived_job_ids = state.acknowledged_archived_job_ids};
        std::vector<std::string> retired_import_job_ids;
        bool allowed = true;
        try {
            const PortCall guard(state.calling_port);
            if (!archive_evidence.archived_job_ids.empty()) {
                try {
                    retired_import_job_ids = state.retiredImportJobIds();
                    archive_evidence.retired_import_job_ids = retired_import_job_ids;
                } catch (...) {
                    // Unavailable session proof cannot authorize retirement of a final.
                }
            }
            if (allow_start)
                allowed = allow_start();
        } catch (...) {
            allowed = false;
        }
        if (!allowed || state.closed || state.calling_port || state.active.size() >= state.limits.max_active_jobs ||
            next->view.state != DownloadJobState::Queued || next->awaiting_confirmation) {
            if (state.active.empty())
                return;
        } else {
            state.active.push_back(static_cast<std::size_t>(next - state.jobs.begin()));
            auto& job = *next;
            job.view.state = DownloadJobState::Downloading;
            job.started_at = job.last_observed_at = now_ms;
            try {
                bool accepted = false;
                {
                    const PortCall guard(state.calling_port);
                    if (const auto* item = Impl::retainedSource(job, state.receipts)) {
                        accepted =
                            archive_evidence.archived_job_ids.empty()
                                ? state.execution.start(job.view.job_id, *item)
                                : state.execution.startWithArchivedJobs(job.view.job_id, *item, archive_evidence);
                    }
                }
                if (!accepted)
                    state.failTerminal(job, DownloadFailure::Unavailable);
            } catch (...) {
                state.requestCancellation(job, DownloadFailure::InvalidResult);
            }
            return;
        }
    }
    if (state.active.empty())
        return;

    // Observing one job may release its slot; walk a copy of the running set.
    const auto running = state.active;
    for (const auto index : running) {
        if (!state.holdsSlot(index))
            continue;
        auto& job = state.jobs[index];
        if (now_ms < job.last_observed_at) {
            state.requestCancellation(job, DownloadFailure::InvalidResult);
        } else {
            job.last_observed_at = now_ms;
            const auto elapsed = static_cast<std::uint64_t>(now_ms) - static_cast<std::uint64_t>(job.started_at);
            if (elapsed >= static_cast<std::uint64_t>(state.limits.job_timeout_ms))
                state.requestCancellation(job, DownloadFailure::Timeout);
        }
        try {
            DownloadExecutionUpdate update;
            {
                const PortCall guard(state.calling_port);
                update = state.execution.poll(job.view.job_id);
            }
            state.observe(job, update);
        } catch (...) {
            state.requestCancellation(job, DownloadFailure::InvalidResult);
        }
    }
}

bool DownloadService::cancel(const std::string_view job_id) {
    auto& state = *impl_;
    if (state.calling_port || state.staged_archive)
        return false;
    auto* job = state.find(job_id);
    if (job == nullptr)
        return false;
    if (job->view.state == DownloadJobState::Queued) {
        job->view.state = DownloadJobState::Cancelled;
        return true;
    }
    if (job->view.state != DownloadJobState::Downloading && job->view.state != DownloadJobState::Converting &&
        job->view.state != DownloadJobState::Publishing)
        return false;
    state.requestCancellation(*job, DownloadFailure::None);
    return true;
}

bool DownloadService::retryImport(const std::string_view job_id) {
    auto& state = *impl_;
    if (state.calling_port || state.closed || state.staged_archive)
        return false;
    auto* job = state.find(job_id);
    if (job == nullptr || job->view.state != DownloadJobState::ImportFailed)
        return false;
    return state.import(*job);
}

DownloadRetryStatus DownloadService::downloadRetryStatus(const std::string_view job_id) const {
    auto& state = *impl_;
    if (state.calling_port || state.closed || state.staged_archive || !state.valid_configuration || job_id.empty() ||
        job_id.size() > 64)
        return DownloadRetryStatus::Unavailable;
    const auto* job = state.find(job_id);
    if (!job)
        return DownloadRetryStatus::Unavailable;
    if (job->view.state == DownloadJobState::Interrupted)
        return DownloadRetryStatus::RecoveryRequired;
    if (job->view.state != DownloadJobState::Failed || !job->view.completed_mp3.empty())
        return DownloadRetryStatus::NotFailed;
    if (job->retry_requires_recovery || job->phase == DownloadPhase::Publishing ||
        job->view.error == DownloadFailure::Publication || job->view.error == DownloadFailure::InvalidResult ||
        job->view.error == DownloadFailure::Import)
        return DownloadRetryStatus::RecoveryRequired;
    const auto* source = Impl::retainedSource(*job, state.receipts);
    if (!source)
        return DownloadRetryStatus::SourceUnavailable;
    if (state.jobs.size() >= state.limits.max_jobs || state.receipts.size() >= state.limits.max_requests ||
        36 + retainedItemBytes(*source) > state.limits.max_retained_request_bytes - state.retained_request_bytes)
        return DownloadRetryStatus::LimitExceeded;
    return DownloadRetryStatus::Available;
}

std::optional<DownloadItem> DownloadService::retrySource(const std::string_view job_id) const {
    if (downloadRetryStatus(job_id) != DownloadRetryStatus::Available)
        return std::nullopt;
    return *Impl::retainedSource(*impl_->find(job_id), impl_->receipts);
}

std::optional<DownloadPhase> DownloadService::progressPhase(const std::string_view job_id) const {
    if (job_id.empty() || job_id.size() > 64)
        return std::nullopt;
    const auto* job = impl_->find(job_id);
    if (!job || !Impl::retainedSource(*job, impl_->receipts) || job->view.state == DownloadJobState::Queued)
        return std::nullopt;
    return job->phase;
}

bool DownloadService::canSettleRecoveredDiscard(const std::string_view job_id) const noexcept {
    return impl_->recoveredDiscardTarget(job_id) != nullptr;
}

bool DownloadService::settleRecoveredDiscard(const std::string_view job_id) {
    auto& state = *impl_;
    auto* const job = state.recoveredDiscardTarget(job_id);
    if (!job)
        return false;
    job->view.state = DownloadJobState::Cancelled;
    job->view.error = DownloadFailure::None;
    job->candidate_mp3.clear();
    std::erase_if(state.recovery_report.items, [job](const auto& item) { return item.job_id == job->view.job_id; });
    return true;
}

bool DownloadService::canImportRecovered(const std::string_view job_id) const {
    auto& state = *impl_;
    if (state.calling_port || state.closed || state.staged_archive || !state.valid_configuration)
        return false;
    const auto* const job = state.find(job_id);
    if (job == nullptr || job->view.state != DownloadJobState::Interrupted ||
        job->recovered_import == DownloadImportState::Pending || !state.receipts[job->receipt_index].recovered)
        return false;
    try {
        const PortCall guard(state.calling_port);
        return state.importer.supportsDurableRecovery();
    } catch (...) {
        return false;
    }
}
bool DownloadService::beginRecoveredImport(const std::string_view job_id,
                                           const std::filesystem::path& trusted_published_path,
                                           const std::function<bool()>& allow_handoff) {
    if (!canImportRecovered(job_id))
        return false;
    auto& state = *impl_;
    auto* const job = state.find(job_id);
    // Prepare the complete persistence representation before publishing a path
    // to the importer. No file is opened and no stored path authorizes work.
    try {
        if (!validPublishedPath(trusted_published_path) ||
            (!job->candidate_mp3.empty() && job->candidate_mp3 != trusted_published_path))
            return false;
        auto prospective = checkpoint();
        if (!prospective)
            return false;
        const auto index = static_cast<std::size_t>(job - state.jobs.data());
        prospective->jobs[index].completed_mp3 = trusted_published_path;
        if (!validDownloadCheckpoint(*prospective))
            return false;
        auto candidate = trusted_published_path;
        // A capability callback may have requested shutdown of the borrowing
        // owner. Recheck that intent after all outward health queries and
        // before changing even private job evidence or invoking the importer.
        if (allow_handoff) {
            const PortCall guard(state.calling_port);
            if (!allow_handoff())
                return false;
        }
        job->candidate_mp3.swap(candidate);
    } catch (...) {
        return false;
    }
    state.applyRecoveredImport(*job, DownloadImportState::Pending);
    auto result = DownloadImportState::Failed;
    try {
        const PortCall guard(state.calling_port);
        result = state.importer.begin(job->view.job_id, job->candidate_mp3);
    } catch (...) {
    }
    state.applyRecoveredImport(*job, result);
    return result == DownloadImportState::Pending || result == DownloadImportState::Committed;
}
std::optional<DownloadImportState> DownloadService::recoveredImportState(const std::string_view job_id) const {
    const auto* const job = impl_->find(job_id);
    return job != nullptr ? job->recovered_import : std::nullopt;
}

void DownloadService::shutdown(const bool preserve_queue) {
    auto& state = *impl_;
    if (state.calling_port || state.closed)
        return;
    state.closed = true;
    state.preserve_queue_on_close = preserve_queue;
    for (auto& job : state.jobs) {
        if (job.view.state == DownloadJobState::Queued &&
            (!preserve_queue || !Impl::retainedSource(job, state.receipts)))
            job.view.state = DownloadJobState::Cancelled;
    }
    const auto running = state.active;
    for (const auto index : running) {
        if (!state.holdsSlot(index))
            continue;
        auto& job = state.jobs[index];
        // An observed publication already owns its final handoff. Drain it and
        // the import acknowledgement instead of interrupting the commit.
        if (preserve_queue && job.view.state == DownloadJobState::Publishing)
            continue;
        job.resume_on_close = preserve_queue && job.view.state != DownloadJobState::Cancelling &&
                              Impl::retainedSource(job, state.receipts);
        state.requestCancellation(job, DownloadFailure::None);
    }
}

bool DownloadService::stopped() const {
    return impl_->closed && impl_->active.empty() && std::ranges::none_of(impl_->jobs, [](const Impl::Job& job) {
               return job.view.state == DownloadJobState::Importing ||
                      job.recovered_import == DownloadImportState::Pending;
           });
}

} // namespace music_player::m0
