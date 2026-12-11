#pragma once

#include "m0/ports/DownloadSubmission.hpp"

#include <cstdint>
#include <filesystem>
#include <optional>
#include <span>
#include <string>
#include <string_view>

namespace music_player::m0 {

enum class DownloadPhase { Downloading, Converting, Publishing };
enum class DownloadFailure {
    None,
    Unavailable,
    Network,
    Expired,
    Restricted,
    UnsupportedMedia,
    NoAudio,
    LimitExceeded,
    Conversion,
    Publication,
    Import,
    Timeout,
    InvalidResult,
    // The source refused access (HTTP 401/403), as opposed to the app's own checks (Restricted).
    SourceRejected
};
enum class DownloadExecutionState { Running, Published, Failed, Cancelled };
enum class DownloadImportState { Pending, Committed, Failed };

struct DownloadExecutionUpdate final {
    std::string job_id{};
    DownloadExecutionState state{DownloadExecutionState::Running};
    DownloadPhase phase{DownloadPhase::Downloading};
    std::uint64_t completed_units{0};
    std::optional<std::uint64_t> total_units{};
    std::filesystem::path published_mp3{};
    DownloadFailure error{DownloadFailure::None};
};

// The checkpoint owner and durable importer supply these independent proofs.
// Both spans are borrowed for startWithArchivedJobs only. A worker must own
// copies before the call returns.
struct ArchivedDownloadJobEvidence final {
    std::span<const std::string> archived_job_ids{};
    std::span<const std::string> retired_import_job_ids{};
};

// One active job; every method must return promptly. Network/decoding belongs to a worker.
// The adapter owns quotas, TLS/DNS/redirect checks, MP3 validation, temporary-file cleanup
// and publication without overwrite. Published means a validated final file, never a partial.
// Terminal snapshots remain observable until the next successful start. cancel is a request,
// not proof of stopped I/O; the owner must keep polling until a terminal acknowledgement.
// Every terminal acknowledges stopped owned work; Failed must report a non-None typed error,
// including Publication when temporary cleanup failed. Cancelled has no error or published path.
// Exceptions from poll/cancel do not acknowledge stopping; a terminal snapshot is still required.
// A cancellation acknowledgement need not repeat the last progress phase/counters; those
// fields remain telemetry, not evidence of stopped work. Only a published result can import.
// start false guarantees refusal with no active work/resources retained for that request;
// an exception is uncertain and must support cancellation/draining by the supplied job ID.
class DownloadExecution {
  public:
    virtual ~DownloadExecution() = default;
    [[nodiscard]] virtual bool start(const std::string& job_id, const DownloadItem& item) = 0;
    [[nodiscard]] virtual bool startWithArchivedJobs(const std::string& job_id, const DownloadItem& item,
                                                     const ArchivedDownloadJobEvidence&) {
        return start(job_id, item);
    }
    virtual void cancel(std::string_view job_id) = 0;
    [[nodiscard]] virtual DownloadExecutionUpdate poll(std::string_view job_id) = 0;
};

// Idempotent handoff keyed by job_id to the existing local import pipeline; never autoplay,
// clear the local queue, or accept an unfinished/remote path. False permits explicit retry.
// The synchronous accept seam remains compatible with volatile importers. Durable
// importers override begin/pollImport: every call returns promptly, Pending waits
// for the matching session-store acknowledgement and Committed means that handoff
// is durable. Failed/exception never proves that a borrowed session writer stopped;
// composition separately drains its autosave/worker resources. The importer owns
// no worker itself. Idempotent receipts make explicit retry safe after uncertainty.
// Once begin committed the local queue transaction it cannot be cancelled through
// this port. Only trusted Published input reaches begin; loaded paths remain evidence.
class DownloadImport {
  public:
    virtual ~DownloadImport() = default;
    // Prompt, read-only capability of a healthy durable importer. Volatile and
    // legacy implementations cannot authorize recovery handoffs by default.
    [[nodiscard]] virtual bool supportsDurableRecovery() const { return false; }
    [[nodiscard]] virtual bool accept(const std::string& job_id, const std::filesystem::path& mp3_path) = 0;
    [[nodiscard]] virtual DownloadImportState begin(const std::string& job_id, const std::filesystem::path& mp3_path) {
        return accept(job_id, mp3_path) ? DownloadImportState::Committed : DownloadImportState::Failed;
    }
    [[nodiscard]] virtual DownloadImportState pollImport(std::string_view) { return DownloadImportState::Failed; }
    // Trusted archived job IDs after authoritative checkpoint load or Saved.
    // A durable importer may schedule receipt compaction. The span is borrowed
    // only for this call. Media, queue occurrences and import authority are separate.
    virtual void retireArchivedReceipts(std::span<const std::string>) {}
    // Trusted IDs of jobs whose archived receipts left the saved history. A
    // durable importer may schedule dropping what its session keeps about them.
    virtual void forgetReceipts(std::span<const std::string>) {}
    // Whether the saved session may still name this job. The history cannot
    // drop the job before this is false.
    [[nodiscard]] virtual bool remembersReceipt(std::string_view) const { return true; }
    // Prompt read-only evidence from the primary session or matching Saved.
    // The caller may borrow it until the next mutating importer call.
    [[nodiscard]] virtual std::span<const std::string> committedRetiredImportJobIds() const { return {}; }
};

} // namespace music_player::m0
