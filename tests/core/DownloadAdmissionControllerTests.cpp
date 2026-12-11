#include "m0/application/DownloadAdmissionController.hpp"

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>

#include <algorithm>
#include <functional>
#include <stdexcept>
#include <utility>

namespace music_player::m0::test {
namespace {

DownloadRequest admissionInput(const unsigned int number = 1, const std::size_t count = 1) {
    auto tail = std::to_string(number);
    tail.insert(0, 12 - tail.size(), '0');
    DownloadRequest request{.request_id = "abcdefab-cdef-4abc-8def-" + tail};
    for (std::size_t i = 0; i < count; ++i)
        request.items.push_back({.url = "https://synthetic.example/" + std::to_string(i) + ".mp4?token=private",
                                 .title = "Selected synthetic media " + std::to_string(i),
                                 .kind = DownloadMediaKind::Video});
    return request;
}

std::filesystem::path admissionFinalPath() {
#ifdef _WIN32
    return std::filesystem::path{L"C:/rc-music-synthetic/final.mp3"};
#else
    return std::filesystem::path{"/rc-music-synthetic/final.mp3"};
#endif
}

struct AdmissionExecution final : DownloadExecution {
    std::vector<std::string> starts{};
    std::vector<DownloadItem> started_items{};
    std::vector<std::string> polls{};
    std::vector<std::string> cancellations{};
    DownloadExecutionUpdate update{};
    std::function<void()> on_cancel{};
    bool start(const std::string& id, const DownloadItem& item) override {
        starts.push_back(id);
        started_items.push_back(item);
        update = {.job_id = id};
        return true;
    }
    void cancel(std::string_view id) override {
        cancellations.emplace_back(id);
        if (on_cancel)
            on_cancel();
    }
    DownloadExecutionUpdate poll(std::string_view id) override {
        polls.emplace_back(id);
        return update;
    }
};

struct AdmissionImport final : DownloadImport {
    unsigned int calls{0};
    bool pending{false};
    DownloadImportState polled{DownloadImportState::Pending};
    std::function<void()> on_poll{};
    std::vector<std::vector<std::string>> retirement_offers{};
    std::vector<std::vector<std::string>> forgotten_offers{};
    std::function<void()> on_retire{};
    bool accept(const std::string&, const std::filesystem::path&) override {
        ++calls;
        return true;
    }
    DownloadImportState begin(const std::string& job_id, const std::filesystem::path& path) override {
        if (!pending)
            return DownloadImport::begin(job_id, path);
        static_cast<void>(accept(job_id, path));
        return DownloadImportState::Pending;
    }
    DownloadImportState pollImport(std::string_view) override {
        if (on_poll)
            on_poll();
        return polled;
    }
    void retireArchivedReceipts(const std::span<const std::string> archived_job_ids) override {
        retirement_offers.emplace_back(archived_job_ids.begin(), archived_job_ids.end());
        if (on_retire)
            on_retire();
    }
    void forgetReceipts(const std::span<const std::string> released_job_ids) override {
        forgotten_offers.emplace_back(released_job_ids.begin(), released_job_ids.end());
    }
};

struct AdmissionIdentity final : DownloadRequestIdentity {
    std::string value = std::string(64, 'a');
    std::string fingerprint(const DownloadRequest&) override { return value; }
};

struct AdmissionIo final : DownloadCheckpointIo {
    struct Save final {
        std::uint64_t id;
        DownloadCheckpoint checkpoint;
    };
    std::vector<std::uint64_t> loads{};
    std::vector<Save> saves{};
    std::vector<std::uint64_t> polls{};
    std::optional<std::uint64_t> active{};
    std::optional<DownloadCheckpointIoResult> completion{};
    DownloadCheckpointIoCommand load_command{DownloadCheckpointIoCommand::Accepted};
    DownloadCheckpointIoCommand save_command{DownloadCheckpointIoCommand::Accepted};
    bool throw_load{false};
    bool throw_save{false};
    bool throw_poll{false};
    bool throw_poll_after_take{false};
    bool throw_save_after_accept{false};
    bool allow_stopped{false};
    bool deliver_malformed{false};
    unsigned int shutdowns{0};
    std::function<void()> on_load{};
    std::function<void()> on_save{};
    std::function<void()> on_poll{};

    DownloadCheckpointIoCommand startLoad(const std::uint64_t id) override {
        loads.push_back(id);
        if (on_load)
            on_load();
        if (throw_load)
            throw std::runtime_error{"private load failure"};
        if (load_command != DownloadCheckpointIoCommand::Accepted)
            return load_command;
        if (active)
            return DownloadCheckpointIoCommand::Busy;
        active = id;
        return DownloadCheckpointIoCommand::Accepted;
    }
    DownloadCheckpointIoCommand startSave(const std::uint64_t id, const DownloadCheckpoint& checkpoint) override {
        saves.push_back({id, checkpoint});
        if (on_save)
            on_save();
        if (throw_save)
            throw std::runtime_error{"private save failure"};
        if (save_command != DownloadCheckpointIoCommand::Accepted)
            return save_command;
        if (active)
            return DownloadCheckpointIoCommand::Busy;
        active = id;
        if (throw_save_after_accept)
            throw std::runtime_error{"uncertain private save"};
        return DownloadCheckpointIoCommand::Accepted;
    }
    std::optional<DownloadCheckpointIoResult> poll(const std::uint64_t id) override {
        polls.push_back(id);
        if (on_poll)
            on_poll();
        if (throw_poll)
            throw std::runtime_error{"uncertain private poll"};
        if (!completion || (!deliver_malformed && completion->operation_id != id))
            return std::nullopt;
        auto result = std::move(completion);
        completion.reset();
        active.reset();
        if (throw_poll_after_take)
            throw std::runtime_error{"uncertain consumed poll"};
        return result;
    }
    void shutdown() override { ++shutdowns; }
    bool stopped() const override { return shutdowns != 0 && allow_stopped; }
    void loaded(DownloadCheckpointLoadResult result) {
        REQUIRE(!loads.empty());
        completion = DownloadCheckpointIoResult{
            .operation_id = loads.back(), .operation = DownloadCheckpointOperation::Load, .load = std::move(result)};
    }
    void saved(const DownloadCheckpointSaveStatus status = DownloadCheckpointSaveStatus::Saved) {
        REQUIRE(!saves.empty());
        completion = DownloadCheckpointIoResult{
            .operation_id = saves.back().id, .operation = DownloadCheckpointOperation::Save, .save_status = status};
    }
};

struct AdmissionHarness {
    AdmissionExecution execution{};
    AdmissionImport importer{};
    AdmissionIdentity identity{};
    AdmissionIo io{};
    DownloadService service;
    DownloadAdmissionController controller;
    explicit AdmissionHarness(DownloadServiceLimits limits = {},
                              DownloadFinalSavePolicy policy = DownloadFinalSavePolicy::CloseAfterAttempt,
                              DownloadQueueClosePolicy queue_policy = DownloadQueueClosePolicy::Cancel,
                              std::string job_namespace = "owner")
        : service(execution, importer, std::move(job_namespace), limits, &identity),
          controller(service, io, policy, queue_policy) {}
    void ready() {
        REQUIRE(controller.start());
        REQUIRE(io.loads.size() == 1);
        io.loaded({.status = DownloadCheckpointLoadStatus::Missing});
        controller.tick(0);
        REQUIRE(controller.state() == DownloadAdmissionControllerState::Ready);
    }
};

void pendingWithoutAck(const DownloadAdmissionResult& result) {
    REQUIRE(result.state == DownloadAdmissionState::Pending);
    REQUIRE(result.result.error == DownloadSubmissionError::NotAvailable);
    REQUIRE(result.result.job_ids.empty());
}

void notAccepted(const std::optional<DownloadSubmissionResult>& result) {
    REQUIRE_FALSE((result && result->error == DownloadSubmissionError::None));
    if (result)
        REQUIRE(result->job_ids.empty());
}

void loadCancelledAdmission(AdmissionHarness& harness, DownloadCheckpoint checkpoint) {
    checkpoint.jobs.front().state = DownloadJobState::Cancelled;
    REQUIRE(harness.controller.start());
    harness.io.loaded({.checkpoint = std::move(checkpoint), .status = DownloadCheckpointLoadStatus::Loaded});
    harness.controller.tick(0);
    REQUIRE(harness.controller.state() == DownloadAdmissionControllerState::Ready);
}

DownloadCheckpoint recoveredAdmission() {
    const auto request = admissionInput();
    return {.receipts = {{.request_id = request.request_id,
                          .fingerprint = std::string(64, 'a'),
                          .job_ids = {"old-1"},
                          .retained_request_bytes =
                              request.request_id.size() + request.items[0].url.size() + request.items[0].title.size()}},
            .jobs = {{.job_id = "old-1", .title = request.items[0].title}}};
}

SessionLoadResult healthyAdmissionSession(const std::string& id = "prior-1") {
    return {.snapshot = {.download_import_receipts = {{.job_id = id, .source_path = admissionFinalPath()}}},
            .status = SessionLoadStatus::Loaded};
}
DownloadCheckpoint recoveryAdmissionCheckpoint(const DownloadJobState state = DownloadJobState::Queued) {
    const auto request = admissionInput();
    DownloadCheckpoint result{
        .receipts = {{.request_id = request.request_id,
                      .fingerprint = std::string(64, 'a'),
                      .job_ids = {"prior-1"},
                      .retained_request_bytes =
                          request.request_id.size() + request.items[0].url.size() + request.items[0].title.size()}},
        .jobs = {{.job_id = "prior-1", .title = request.items[0].title, .state = state}}};
    if (state == DownloadJobState::Completed || state == DownloadJobState::Importing ||
        state == DownloadJobState::ImportFailed) {
        result.jobs[0].completed_mp3 = admissionFinalPath();
        result.jobs[0].error =
            state == DownloadJobState::ImportFailed ? DownloadFailure::Import : DownloadFailure::None;
    } else if (state == DownloadJobState::Failed) {
        result.jobs[0].error = DownloadFailure::Network;
    }
    return result;
}
struct RecoveryAdmissionHarness {
    AdmissionExecution execution{};
    AdmissionImport importer{};
    AdmissionIdentity identity{};
    AdmissionIo io{};
    DownloadService service;
    DownloadAdmissionController controller;
    explicit RecoveryAdmissionHarness(const SessionLoadResult& session, std::string prefix = "owner",
                                      DownloadFinalSavePolicy policy = DownloadFinalSavePolicy::CloseAfterAttempt)
        : service(execution, importer, std::move(prefix), {}, &identity), controller(service, io, session, policy) {}
    void load(DownloadCheckpointLoadResult result) {
        REQUIRE(controller.start());
        io.loaded(std::move(result));
        controller.tick(0);
    }
};

} // namespace

TEST_CASE("Explicit download retry retains exactly one trusted item and waits for Saved",
          "[download][download-retry]") {
    AdmissionHarness h;
    h.ready();
    auto request = admissionInput(1, 3);
    request.items[1] = {
        .url = "https://www.youtube.com/watch?v=AAAAAAAAAAA",
        .title = "Trusted title",
        .kind = DownloadMediaKind::Audio,
        .youtube = YoutubeAudioItem{
            .video_id = "AAAAAAAAAAA", .title = "Trusted title", .artist = "Trusted artist", .fetch_lyrics = true}};
    pendingWithoutAck(h.controller.begin(request));
    h.io.saved();
    h.controller.tick(1);
    h.execution.update = {.job_id = "owner-1",
                          .state = DownloadExecutionState::Published,
                          .phase = DownloadPhase::Publishing,
                          .completed_units = 10,
                          .total_units = 10,
                          .published_mp3 = admissionFinalPath()};
    h.controller.tick(2);
    h.controller.tick(3);
    h.execution.update = {.job_id = "owner-2",
                          .state = DownloadExecutionState::Failed,
                          .phase = DownloadPhase::Converting,
                          .completed_units = 17,
                          .total_units = 19,
                          .error = DownloadFailure::NoAudio};
    h.controller.tick(4);
    h.importer.pending = true;
    h.controller.tick(5);
    h.execution.update = {.job_id = "owner-3",
                          .state = DownloadExecutionState::Published,
                          .phase = DownloadPhase::Publishing,
                          .completed_units = 10,
                          .total_units = 10,
                          .published_mp3 = admissionFinalPath()};
    h.controller.tick(6);
    h.importer.polled = DownloadImportState::Failed;
    h.controller.tick(7);
    const auto before = h.service.snapshot();
    REQUIRE(before[0].state == DownloadJobState::Completed);
    REQUIRE(before[1].state == DownloadJobState::Failed);
    REQUIRE(before[2].state == DownloadJobState::ImportFailed);
    REQUIRE(h.controller.downloadRetryStatus("owner-1") == DownloadRetryStatus::NotFailed);
    REQUIRE(h.controller.downloadRetryStatus("owner-3") == DownloadRetryStatus::NotFailed);
    REQUIRE(h.controller.retryDownload("owner-1", admissionInput(2).request_id).result.error !=
            DownloadSubmissionError::None);
    REQUIRE(h.controller.retryDownload("owner-3", admissionInput(2).request_id).result.error !=
            DownloadSubmissionError::None);
    REQUIRE(h.service.retrySource("owner-2") == request.items[1]);
    bool reentered = false;
    h.io.on_save = [&] {
        reentered = true;
        REQUIRE(h.controller.retryDownload("owner-2", admissionInput(3).request_id).state !=
                DownloadAdmissionState::Pending);
    };
    pendingWithoutAck(h.controller.retryDownload("owner-2", admissionInput(2).request_id));
    REQUIRE(reentered);
    h.controller.tick(8);
    REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1", "owner-2", "owner-3"});
    REQUIRE(h.service.snapshot()[0] == before[0]);
    REQUIRE(h.service.snapshot()[1] == before[1]);
    REQUIRE(h.service.snapshot()[2] == before[2]);
    REQUIRE(h.io.saves.back().checkpoint.receipts.back().job_ids == std::vector<std::string>{"owner-4"});
    h.io.saved();
    h.controller.tick(9);
    REQUIRE(h.controller.poll(admissionInput(2).request_id)->job_ids == std::vector<std::string>{"owner-4"});
    REQUIRE(h.execution.starts.back() == "owner-4");
    REQUIRE(h.execution.started_items.back() == request.items[1]);
    REQUIRE(h.controller.downloadRetryStatus("owner-2") == DownloadRetryStatus::AlreadyRetried);
    REQUIRE(h.controller.retryDownload("owner-2", admissionInput(3).request_id).result.error !=
            DownloadSubmissionError::None);
    REQUIRE(h.io.saves.size() == 2);
}

TEST_CASE("Download retry preserves unsafe terminal evidence behind a primary timeout",
          "[download][download-retry][review-r1]") {
    enum class Terminal { SafeCancelled, SafeNetwork, Publication, Published, Malformed, PublishingCancelled };
    const auto terminal = GENERATE(Terminal::SafeCancelled, Terminal::SafeNetwork, Terminal::Publication,
                                   Terminal::Published, Terminal::Malformed, Terminal::PublishingCancelled);
    const bool safe = terminal == Terminal::SafeCancelled || terminal == Terminal::SafeNetwork;
    AdmissionHarness h{{.job_timeout_ms = 10}};
    h.ready();
    pendingWithoutAck(h.controller.begin(admissionInput()));
    h.io.saved();
    h.controller.tick(1);
    h.execution.update = {.job_id = "owner-1", .phase = DownloadPhase::Converting, .completed_units = 7};
    h.controller.tick(2);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    auto update = DownloadExecutionUpdate{.job_id = "owner-1", .state = DownloadExecutionState::Cancelled};
    if (terminal == Terminal::SafeNetwork || terminal == Terminal::Publication || terminal == Terminal::Malformed) {
        update.state = DownloadExecutionState::Failed;
        update.error = terminal == Terminal::Publication   ? DownloadFailure::Publication
                       : terminal == Terminal::SafeNetwork ? DownloadFailure::Network
                                                           : DownloadFailure::None;
    } else if (terminal == Terminal::Published) {
        update.state = DownloadExecutionState::Published;
        update.phase = DownloadPhase::Publishing;
        update.published_mp3 = admissionFinalPath();
    } else if (terminal == Terminal::PublishingCancelled) {
        update.phase = DownloadPhase::Publishing;
    }
    h.execution.update = update;
    h.controller.tick(11);
    const auto before = h.service.snapshot();
    REQUIRE(before.size() == 1);
    REQUIRE(before[0].state == DownloadJobState::Failed);
    REQUIRE(before[0].error == DownloadFailure::Timeout);
    REQUIRE(before[0].completed_units == 7);
    REQUIRE(before[0].completed_mp3.empty());
    REQUIRE(h.execution.cancellations == std::vector<std::string>{"owner-1"});
    REQUIRE(h.importer.calls == 0);
    REQUIRE(h.controller.downloadRetryStatus("owner-1") ==
            (safe ? DownloadRetryStatus::Available : DownloadRetryStatus::RecoveryRequired));
    if (safe) {
        pendingWithoutAck(h.controller.retryDownload("owner-1", admissionInput(2).request_id));
        REQUIRE(h.execution.starts.size() == 1);
        h.io.saved();
        h.controller.tick(12);
        REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1", "owner-2"});
    } else {
        REQUIRE_FALSE(h.service.retrySource("owner-1"));
        REQUIRE(h.controller.retryDownload("owner-1", admissionInput(2).request_id).state !=
                DownloadAdmissionState::Pending);
        REQUIRE(h.io.saves.size() == 1);
        REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1"});
        REQUIRE(h.service.snapshot() == before);
    }
}

TEST_CASE("Download retry failed uncertain or mismatched checkpoint never executes", "[download][download-retry]") {
    enum class Failure { Failed, Blocked, WrongId, WrongKind, Refused, Uncertain };
    const auto failure = GENERATE(Failure::Failed, Failure::Blocked, Failure::WrongId, Failure::WrongKind,
                                  Failure::Refused, Failure::Uncertain);
    AdmissionHarness h{{}, DownloadFinalSavePolicy::HoldForDecision};
    h.ready();
    pendingWithoutAck(h.controller.begin(admissionInput()));
    h.io.saved();
    h.controller.tick(1);
    h.execution.update = {
        .job_id = "owner-1", .state = DownloadExecutionState::Failed, .error = DownloadFailure::Network};
    h.controller.tick(2);
    if (failure == Failure::Refused)
        h.io.save_command = DownloadCheckpointIoCommand::Busy;
    if (failure == Failure::Uncertain)
        h.io.throw_save_after_accept = true;
    const auto retried = h.controller.retryDownload("owner-1", admissionInput(2).request_id);
    if (failure != Failure::Refused && failure != Failure::Uncertain) {
        pendingWithoutAck(retried);
        h.io.saved(failure == Failure::Blocked  ? DownloadCheckpointSaveStatus::BlockedByExistingData
                   : failure == Failure::Failed ? DownloadCheckpointSaveStatus::Failed
                                                : DownloadCheckpointSaveStatus::Saved);
        if (failure == Failure::WrongId || failure == Failure::WrongKind) {
            h.io.deliver_malformed = true;
            if (failure == Failure::WrongId)
                ++h.io.completion->operation_id;
            else
                h.io.completion->operation = DownloadCheckpointOperation::Load;
        }
    }
    h.controller.tick(3);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::AdmissionFailed);
    REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1"});
    REQUIRE(h.service.snapshot().size() == 2);
    REQUIRE(h.service.snapshot()[1].state == DownloadJobState::Queued);
    REQUIRE(h.controller.retryDownload("owner-1", admissionInput(3).request_id).state !=
            DownloadAdmissionState::Pending);
    REQUIRE(h.io.saves.size() == 2);
    h.controller.shutdown();
    if (failure == Failure::Uncertain)
        h.io.saved();
    h.controller.tick(4);
    REQUIRE(h.execution.starts.size() == 1);
    REQUIRE(h.service.snapshot()[1].state == DownloadJobState::Cancelled);
}

TEST_CASE("Download retry refuses stale historical ambiguous and closing targets without effects",
          "[download][download-retry]") {
    SECTION("Restored failed history preserves recovery guidance without a retained source") {
        const auto error =
            GENERATE(DownloadFailure::NoAudio, DownloadFailure::Publication, DownloadFailure::InvalidResult);
        auto checkpoint = recoveredAdmission();
        checkpoint.jobs[0].state = DownloadJobState::Failed;
        checkpoint.jobs[0].error = error;
        AdmissionHarness h;
        REQUIRE(h.controller.start());
        h.io.loaded({.checkpoint = checkpoint, .status = DownloadCheckpointLoadStatus::Loaded});
        h.controller.tick(0);
        REQUIRE(h.controller.downloadRetryStatus("old-1") == (error == DownloadFailure::NoAudio
                                                                  ? DownloadRetryStatus::SourceUnavailable
                                                                  : DownloadRetryStatus::RecoveryRequired));
        REQUIRE_FALSE(h.service.retrySource("old-1"));
        REQUIRE_FALSE(h.service.progressPhase("old-1"));
        REQUIRE(h.controller.retryDownload("old-1", admissionInput(2).request_id).state !=
                DownloadAdmissionState::Pending);
        REQUIRE(h.io.saves.empty());
        REQUIRE(h.execution.starts.empty());
    }
    SECTION("Uncertain publication requires recovery, never blind redownload") {
        const auto error = GENERATE(DownloadFailure::Publication, DownloadFailure::InvalidResult);
        AdmissionHarness h;
        h.ready();
        pendingWithoutAck(h.controller.begin(admissionInput()));
        h.io.saved();
        h.controller.tick(1);
        h.execution.update = {.job_id = "owner-1",
                              .state = DownloadExecutionState::Failed,
                              .phase = DownloadPhase::Publishing,
                              .error = error};
        h.controller.tick(2);
        REQUIRE(h.controller.downloadRetryStatus("owner-1") == DownloadRetryStatus::RecoveryRequired);
        REQUIRE(h.controller.retryDownload("owner-1", admissionInput(2).request_id).state !=
                DownloadAdmissionState::Pending);
        REQUIRE(h.io.saves.size() == 1);
    }
    SECTION("Completed retry ancestors, removed IDs, malformed identities and shutdown cannot retry") {
        AdmissionHarness h;
        h.ready();
        pendingWithoutAck(h.controller.begin(admissionInput()));
        h.io.saved();
        h.controller.tick(1);
        REQUIRE(h.controller.retryDownload("owner-1", admissionInput(2).request_id).state !=
                DownloadAdmissionState::Pending);
        h.execution.update = {
            .job_id = "owner-1", .state = DownloadExecutionState::Failed, .error = DownloadFailure::Network};
        h.controller.tick(2);
        const auto before = h.service.snapshot();
        REQUIRE(h.controller.retryDownload("OWNER-1", admissionInput(2).request_id).state !=
                DownloadAdmissionState::Pending);
        REQUIRE(h.controller.retryDownload("owner-1", admissionInput().request_id).state !=
                DownloadAdmissionState::Pending);
        REQUIRE(h.controller.retryDownload("owner-1", "not-a-uuid").state != DownloadAdmissionState::Pending);
        REQUIRE(h.service.snapshot() == before);
        pendingWithoutAck(h.controller.retryDownload("owner-1", admissionInput(2).request_id));
        h.io.saved();
        h.controller.tick(3);
        h.execution.update = {.job_id = "owner-2",
                              .state = DownloadExecutionState::Published,
                              .phase = DownloadPhase::Publishing,
                              .published_mp3 = admissionFinalPath()};
        h.controller.tick(4);
        REQUIRE(h.controller.retryDownload("owner-1", admissionInput(3).request_id).state !=
                DownloadAdmissionState::Pending);
        REQUIRE(h.controller.retryDownload("owner-2", admissionInput(3).request_id).state !=
                DownloadAdmissionState::Pending);
        REQUIRE(h.controller.archiveSettled());
        h.io.saved();
        h.controller.tick(5);
        REQUIRE(h.service.snapshot().empty());
        REQUIRE(h.controller.retryDownload("owner-1", admissionInput(3).request_id).state !=
                DownloadAdmissionState::Pending);
        h.controller.shutdown();
        REQUIRE(h.controller.retryDownload("owner-1", admissionInput(3).request_id).state !=
                DownloadAdmissionState::Pending);
        REQUIRE(h.execution.starts.size() == 2);
        REQUIRE(h.io.saves.size() == 3);
    }
}

TEST_CASE("Download retry preserves request job and logical-byte quotas", "[download][download-retry]") {
    const auto limit = GENERATE(0, 1, 2);
    const auto original = admissionInput();
    const auto bytes = original.request_id.size() + original.items[0].url.size() + original.items[0].title.size();
    DownloadServiceLimits limits;
    if (limit == 0)
        limits.max_jobs = 1;
    if (limit == 1)
        limits.max_requests = 1;
    if (limit == 2)
        limits.max_retained_request_bytes = bytes * 2 - 1;
    AdmissionHarness h{limits};
    h.ready();
    pendingWithoutAck(h.controller.begin(original));
    h.io.saved();
    h.controller.tick(1);
    h.execution.update = {
        .job_id = "owner-1", .state = DownloadExecutionState::Failed, .error = DownloadFailure::Network};
    h.controller.tick(2);
    REQUIRE(h.controller.downloadRetryStatus("owner-1") == DownloadRetryStatus::LimitExceeded);
    const auto before = h.service.snapshot();
    REQUIRE(h.controller.retryDownload("owner-1", admissionInput(2).request_id).state !=
            DownloadAdmissionState::Pending);
    REQUIRE(h.service.snapshot() == before);
    REQUIRE(h.service.capacity().retained_request_bytes == bytes);
    REQUIRE(h.io.saves.size() == 1);
}

TEST_CASE("Durable admission reconciles a saved session beyond a queued checkpoint without importing",
          "[download][recovery-controller][FR-051]") {
    RecoveryAdmissionHarness h{healthyAdmissionSession()};
    h.load({.checkpoint = recoveryAdmissionCheckpoint(), .status = DownloadCheckpointLoadStatus::Loaded});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.controller.loadStatus() == DownloadCheckpointLoadStatus::Loaded);
    REQUIRE(h.controller.recoveryReport().status == DownloadRecoveryStatus::Ready);
    REQUIRE(h.service.snapshot()[0].state == DownloadJobState::Imported);
    REQUIRE(h.service.snapshot()[0].completed_mp3.empty());
    const auto replay = h.controller.begin(admissionInput());
    REQUIRE(replay.state == DownloadAdmissionState::Completed);
    REQUIRE(replay.result.error == DownloadSubmissionError::None);
    REQUIRE(h.controller.poll(admissionInput().request_id)->job_ids == std::vector<std::string>{"prior-1"});
    h.controller.tick(1000);
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.execution.polls.empty());
    REQUIRE(h.importer.calls == 0);
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.controller.begin(admissionInput(2)).state == DownloadAdmissionState::Pending);
    h.io.saved();
    h.controller.tick(1001);
    REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1"});
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("A session with retired import IDs blocks missing rolled back or divergent download history",
          "[download][retired-imports]") {
    enum class History { Missing, LiveOnly, DifferentArchive };
    const auto history = GENERATE(History::Missing, History::LiveOnly, History::DifferentArchive);
    const SessionLoadResult session{.snapshot = {.retired_download_import_job_ids = {"prior-1"}},
                                    .status = SessionLoadStatus::Loaded};
    RecoveryAdmissionHarness h{session};
    if (history == History::Missing) {
        h.load({.status = DownloadCheckpointLoadStatus::Missing});
    } else if (history == History::LiveOnly) {
        h.load({.checkpoint = recoveryAdmissionCheckpoint(DownloadJobState::Completed),
                .status = DownloadCheckpointLoadStatus::Loaded});
    } else {
        DownloadCheckpoint checkpoint;
        checkpoint.archived_receipts.push_back(
            {.request_id = admissionInput().request_id, .fingerprint = std::string(64, 'a'), .job_ids = {"other-1"}});
        h.load({.checkpoint = checkpoint, .status = DownloadCheckpointLoadStatus::Loaded});
    }
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::ReviewHistory);
    REQUIRE(h.controller.recoveryReport().status == DownloadRecoveryStatus::ReceiptConflict);
    REQUIRE_FALSE(h.controller.retryStartup());
    REQUIRE_FALSE(h.controller.renewStartupNamespace());
    REQUIRE(h.controller.begin(admissionInput()).result.error == DownloadSubmissionError::NotAvailable);
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.importer.retirement_offers.empty());
    REQUIRE(h.importer.calls == 0);
    h.controller.shutdown();
    h.io.allow_stopped = true;
    h.controller.tick(1);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.execution.starts.empty());
}

TEST_CASE("Primary archived history resumes receipt retirement only after complete restore",
          "[download][retired-imports]") {
    const bool renew_namespace = GENERATE(false, true);
    auto session = healthyAdmissionSession("session-only-1");
    session.snapshot.retired_download_import_job_ids = {"prior-1"};
    DownloadCheckpoint checkpoint;
    checkpoint.archived_receipts.push_back({.request_id = admissionInput().request_id,
                                            .fingerprint = std::string(64, 'a'),
                                            .job_ids = {"prior-1", "prior-2"}});
    RecoveryAdmissionHarness h{session, renew_namespace ? "prior" : "owner"};
    DownloadSubmissionError nested = DownloadSubmissionError::None;
    h.importer.on_retire = [&] { nested = h.service.submit(admissionInput(2)).error; };
    h.load({.checkpoint = checkpoint, .status = DownloadCheckpointLoadStatus::Loaded});
    if (renew_namespace) {
        REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::RenewNamespace);
        REQUIRE(h.importer.retirement_offers.empty());
        REQUIRE(h.controller.renewStartupNamespace());
    }
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.importer.retirement_offers == std::vector<std::vector<std::string>>{{"prior-1", "prior-2"}});
    REQUIRE(nested == DownloadSubmissionError::Busy);
    REQUIRE(h.controller.recoveryReport().session_only_job_ids == std::vector<std::string>{"session-only-1"});
    REQUIRE(h.controller.begin(admissionInput(1, 2)).result.job_ids == checkpoint.archived_receipts.front().job_ids);
    REQUIRE(h.io.loads.size() == 1);
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Durable admission does not treat completed checkpoint history as an import receipt",
          "[download][recovery-controller][FR-053]") {
    const auto session_status = GENERATE(SessionLoadStatus::Missing, SessionLoadStatus::Loaded);
    RecoveryAdmissionHarness h{{.status = session_status}};
    h.load({.checkpoint = recoveryAdmissionCheckpoint(DownloadJobState::Completed),
            .status = DownloadCheckpointLoadStatus::Loaded});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.service.snapshot()[0].state == DownloadJobState::Interrupted);
    REQUIRE(h.controller.recoveryReport().items[0].disposition == DownloadRecoveryDisposition::Unconfirmed);
    REQUIRE_FALSE(h.service.retryImport("prior-1"));
    REQUIRE(h.importer.calls == 0);
    REQUIRE(h.io.saves.empty());
}

TEST_CASE("Durable admission reserves orphan session IDs even when the download checkpoint is missing",
          "[download][recovery-controller][FR-053]") {
    RecoveryAdmissionHarness h{healthyAdmissionSession("owner-1")};
    h.load({.status = DownloadCheckpointLoadStatus::Missing});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.controller.loadStatus() == DownloadCheckpointLoadStatus::Missing);
    REQUIRE(h.controller.recoveryReport().status == DownloadRecoveryStatus::NamespaceConflict);
    REQUIRE(h.controller.begin(admissionInput()).result.error == DownloadSubmissionError::NotAvailable);
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.io.saves.empty());
    h.controller.shutdown();
    h.io.allow_stopped = true;
    h.controller.tick(1);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.io.saves.empty());
}

TEST_CASE("Durable admission retains session-only receipts without synthesizing jobs or requests",
          "[download][recovery-controller][FR-051]") {
    RecoveryAdmissionHarness h{healthyAdmissionSession("orphan-1")};
    h.load({.status = DownloadCheckpointLoadStatus::Missing});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.controller.recoveryReport().session_only_job_ids == std::vector<std::string>{"orphan-1"});
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.service.checkpoint()->receipts.empty());
    REQUIRE(h.controller.poll(admissionInput().request_id) == std::nullopt);
    REQUIRE(h.importer.calls == 0);
    REQUIRE(h.io.saves.empty());
}

TEST_CASE("Durable admission blocks untrusted session history without repairing it by download retry",
          "[download][recovery-controller][FR-053]") {
    const auto status = GENERATE(SessionLoadStatus::RecoveredFromBackup, SessionLoadStatus::InvalidUsingDefaults,
                                 SessionLoadStatus::FutureVersion, static_cast<SessionLoadStatus>(999));
    auto session = healthyAdmissionSession();
    session.status = status;
    RecoveryAdmissionHarness h{session};
    h.load({.status = DownloadCheckpointLoadStatus::Missing});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.controller.loadStatus() == DownloadCheckpointLoadStatus::Missing);
    REQUIRE(h.controller.recoveryReport().status == DownloadRecoveryStatus::InvalidHistory);
    REQUIRE(h.controller.begin(admissionInput()).result.error == DownloadSubmissionError::NotAvailable);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::ReloadSession);
    const auto loads = h.io.loads;
    REQUIRE_FALSE(h.controller.retryStartup());
    REQUIRE(h.io.loads == loads);
    h.controller.tick(1);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.io.saves.empty());
    h.controller.shutdown();
    h.io.allow_stopped = true;
    h.controller.tick(2);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.importer.calls == 0);
    REQUIRE(h.execution.starts.empty());
}

TEST_CASE("Durable admission rejects contradictory missing and malformed loaded session snapshots",
          "[download][recovery-controller][FR-053]") {
    auto session = healthyAdmissionSession();
    const auto missing = GENERATE(true, false);
    if (missing)
        session.status = SessionLoadStatus::Missing;
    else
        session.snapshot.download_import_receipts.push_back(session.snapshot.download_import_receipts[0]);
    RecoveryAdmissionHarness h{session};
    h.load({.status = DownloadCheckpointLoadStatus::Missing});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.controller.recoveryReport().status == DownloadRecoveryStatus::InvalidHistory);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::ReloadSession);
    const auto loads = h.io.loads;
    REQUIRE_FALSE(h.controller.retryStartup());
    REQUIRE(h.io.loads == loads);
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.io.saves.empty());
}

TEST_CASE("Startup recovery action follows checkpoint retry availability and physical drain",
          "[download][recovery-controller][FR-053]") {
    RecoveryAdmissionHarness h{healthyAdmissionSession()};
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
    REQUIRE(h.controller.start());
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
    REQUIRE_FALSE(h.controller.retryStartup());
    REQUIRE(h.io.loads.size() == 1);
    h.io.loaded({.status = DownloadCheckpointLoadStatus::Unreadable});
    h.controller.tick(0);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::RetryCheckpoint);
    h.io.on_load = [&] {
        REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
        REQUIRE_FALSE(h.controller.retryStartup());
    };
    REQUIRE(h.controller.retryStartup());
    REQUIRE(h.io.loads.size() == 2);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
    h.io.loaded({.status = DownloadCheckpointLoadStatus::Missing});
    h.controller.tick(1);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
    REQUIRE_FALSE(h.controller.retryStartup());
    h.controller.shutdown();
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
    h.controller.tick(2);
    h.io.saved();
    h.controller.tick(3);
    REQUIRE_FALSE(h.controller.stopped());
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
    REQUIRE_FALSE(h.controller.retryStartup());
    h.io.allow_stopped = true;
    h.controller.tick(4);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Session reload recovery action retires on shutdown without a replacement write",
          "[download][recovery-controller][FR-053]") {
    RecoveryAdmissionHarness h{{.status = SessionLoadStatus::FutureVersion}};
    h.load({.status = DownloadCheckpointLoadStatus::Missing});
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::ReloadSession);
    h.controller.shutdown();
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
    REQUIRE_FALSE(h.controller.retryStartup());
    h.io.allow_stopped = true;
    h.controller.tick(1);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
    REQUIRE(h.io.loads.size() == 1);
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Durable admission preserves path and terminal conflicts instead of saving reconciled defaults",
          "[download][recovery-controller][FR-053]") {
    const auto state = GENERATE(DownloadJobState::Completed, DownloadJobState::Failed, DownloadJobState::Cancelled);
    auto checkpoint = recoveryAdmissionCheckpoint(state);
    if (state == DownloadJobState::Completed)
        checkpoint.jobs[0].completed_mp3 = admissionFinalPath().parent_path() / "conflict.mp3";
    const auto original = checkpoint;
    RecoveryAdmissionHarness h{healthyAdmissionSession()};
    h.load({.checkpoint = checkpoint, .status = DownloadCheckpointLoadStatus::Loaded});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.controller.loadStatus() == DownloadCheckpointLoadStatus::Loaded);
    REQUIRE(h.controller.recoveryReport().status == DownloadRecoveryStatus::ReceiptConflict);
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(checkpoint == original);
    h.controller.shutdown();
    h.io.allow_stopped = true;
    h.controller.tick(1);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Durable admission owns a bounded detached startup receipt snapshot",
          "[download][recovery-controller][FR-051]") {
    auto session = healthyAdmissionSession("orphan-1");
    RecoveryAdmissionHarness h{session};
    session.snapshot.download_import_receipts[0].job_id = "owner-1";
    session.snapshot.download_import_receipts.clear();
    session.status = SessionLoadStatus::FutureVersion;
    h.load({.status = DownloadCheckpointLoadStatus::Missing});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.controller.recoveryReport().session_only_job_ids == std::vector<std::string>{"orphan-1"});
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Shutdown during durable startup never restores or saves either history",
          "[download][recovery-controller][FR-053]") {
    RecoveryAdmissionHarness h{healthyAdmissionSession()};
    h.io.on_poll = [&] { h.controller.shutdown(); };
    h.load({.checkpoint = recoveryAdmissionCheckpoint(), .status = DownloadCheckpointLoadStatus::Loaded});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Stopping);
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.controller.recoveryReport().status == DownloadRecoveryStatus::NotRequested);
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.importer.calls == 0);
    h.io.allow_stopped = true;
    h.controller.tick(1);
    REQUIRE(h.controller.stopped());
}

TEST_CASE("Download owner starts with an asynchronous load and never writes missing defaults",
          "[download][admission][FR-051]") {
    AdmissionHarness h;
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::NotStarted);
    REQUIRE_FALSE(h.controller.loadStatus());
    REQUIRE_FALSE(h.controller.saveStatus());
    const auto before = h.controller.begin(admissionInput());
    REQUIRE(before.state == DownloadAdmissionState::Completed);
    REQUIRE(before.result.error == DownloadSubmissionError::NotAvailable);
    REQUIRE(h.controller.start());
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Loading);
    REQUIRE(h.io.loads.size() == 1);
    REQUIRE(h.io.loads[0] != 0);
    REQUIRE_FALSE(h.controller.start());
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.execution.starts.empty());
    h.io.loaded({.status = DownloadCheckpointLoadStatus::Missing});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Loading);
    h.controller.tick(0);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.controller.loadStatus() == DownloadCheckpointLoadStatus::Missing);
    REQUIRE(h.io.saves.empty());
}

TEST_CASE("Download owner blocks invalid future or unreadable startup without overwriting evidence",
          "[download][admission]") {
    const auto status = GENERATE(DownloadCheckpointLoadStatus::Invalid, DownloadCheckpointLoadStatus::Unreadable,
                                 DownloadCheckpointLoadStatus::FutureVersion);
    AdmissionHarness h;
    REQUIRE(h.controller.start());
    h.io.loaded({.status = status});
    h.controller.tick(0);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.controller.loadStatus() == status);
    const auto rejected = h.controller.begin(admissionInput());
    REQUIRE(rejected.state == DownloadAdmissionState::Completed);
    REQUIRE(rejected.result.error == DownloadSubmissionError::NotAvailable);
    REQUIRE(rejected.result.job_ids.empty());
    h.controller.tick(1);
    REQUIRE(h.io.loads.size() == 1);
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.controller.retryStartup());
    REQUIRE(h.io.loads.size() == 2);
    REQUIRE(h.io.loads[1] > h.io.loads[0]);
    h.io.loaded({.status = DownloadCheckpointLoadStatus::Missing});
    h.controller.tick(2);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.io.saves.empty());
}

TEST_CASE("Download owner refuses a contradictory or invalid loaded checkpoint atomically", "[download][admission]") {
    AdmissionHarness h;
    REQUIRE(h.controller.start());
    DownloadCheckpointLoadResult result{.status = DownloadCheckpointLoadStatus::Loaded};
    SECTION("missing checkpoint") {}
    SECTION("invalid checkpoint") {
        result.checkpoint = recoveredAdmission();
        result.checkpoint->receipts[0].job_ids[0] = "missing";
    }
    h.io.loaded(std::move(result));
    h.controller.tick(0);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.execution.starts.empty());
}

TEST_CASE("Download owner restores durable receipts without restarting their old work",
          "[download][admission][FR-053]") {
    AdmissionHarness h;
    const auto checkpoint = recoveredAdmission();
    REQUIRE(h.controller.start());
    h.io.loaded({.checkpoint = checkpoint, .status = DownloadCheckpointLoadStatus::Loaded});
    h.controller.tick(0);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.service.snapshot()[0].state == DownloadJobState::Interrupted);
    const auto replay = h.controller.begin(admissionInput());
    REQUIRE(replay.state == DownloadAdmissionState::Completed);
    REQUIRE(replay.result.error == DownloadSubmissionError::None);
    REQUIRE(replay.result.job_ids == std::vector<std::string>{"old-1"});
    h.controller.tick(1);
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.execution.polls.empty());
    REQUIRE(h.importer.calls == 0);
    REQUIRE(h.io.saves.empty());
}

TEST_CASE("Download owner publishes no admission receipt before its matching Saved completion",
          "[download][admission][FR-051]") {
    AdmissionHarness h;
    h.ready();
    const auto request = admissionInput(1, 2);
    pendingWithoutAck(h.controller.begin(request));
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::AdmissionPending);
    REQUIRE(h.io.saves.size() == 1);
    REQUIRE(h.io.saves[0].id > h.io.loads[0]);
    REQUIRE(h.io.saves[0].checkpoint.receipts[0].job_ids == std::vector<std::string>{"owner-1", "owner-2"});
    const auto polls = h.io.polls.size();
    REQUIRE_FALSE(h.controller.poll(request.request_id));
    REQUIRE_FALSE(h.controller.poll(admissionInput(2).request_id));
    REQUIRE(h.io.polls.size() == polls);
    h.controller.tick(1);
    REQUIRE(h.execution.starts.empty());
    h.io.saved();
    REQUIRE_FALSE(h.controller.poll(request.request_id));
    h.controller.tick(2);
    const auto receipt = h.controller.poll(request.request_id);
    REQUIRE(receipt);
    REQUIRE(receipt->error == DownloadSubmissionError::None);
    REQUIRE(receipt->job_ids == std::vector<std::string>{"owner-1", "owner-2"});
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Saved);
    const auto replay = h.controller.begin(request);
    REQUIRE(replay.state == DownloadAdmissionState::Completed);
    REQUIRE(replay.result.job_ids == receipt->job_ids);
    REQUIRE(h.service.snapshot().size() == 2);
    REQUIRE(h.io.saves.size() == 1);
}

TEST_CASE("Download owner deduplicates pending UUID casing and refuses conflicts or another batch",
          "[download][admission]") {
    AdmissionHarness h;
    h.ready();
    const auto request = admissionInput();
    pendingWithoutAck(h.controller.begin(request));
    auto uppercase = request;
    std::transform(uppercase.request_id.begin(), uppercase.request_id.end(), uppercase.request_id.begin(),
                   [](const char c) { return c >= 'a' && c <= 'f' ? static_cast<char>(c - 'a' + 'A') : c; });
    pendingWithoutAck(h.controller.begin(uppercase));
    auto conflict = request;
    conflict.items[0].url += "changed";
    const auto conflicting = h.controller.begin(conflict);
    REQUIRE(conflicting.state == DownloadAdmissionState::Completed);
    REQUIRE(conflicting.result.error == DownloadSubmissionError::InvalidRequest);
    const auto other = h.controller.begin(admissionInput(2));
    REQUIRE(other.state == DownloadAdmissionState::Completed);
    REQUIRE(other.result.error == DownloadSubmissionError::Busy);
    REQUIRE(other.result.job_ids.empty());
    REQUIRE(h.service.snapshot().size() == 1);
    REQUIRE(h.io.saves.size() == 1);
    h.io.saved();
    h.controller.tick(1);
    const auto receipt = h.controller.poll(uppercase.request_id);
    REQUIRE(receipt);
    REQUIRE(receipt->job_ids == std::vector<std::string>{"owner-1"});
}

TEST_CASE("Download owner ignores stale operation IDs and contradictory completion kinds", "[download][admission]") {
    AdmissionHarness h;
    h.ready();
    const auto request = admissionInput();
    pendingWithoutAck(h.controller.begin(request));
    h.io.saved();
    SECTION("wrong operation ID") { h.io.completion->operation_id += 100; }
    SECTION("wrong operation kind") { h.io.completion->operation = DownloadCheckpointOperation::Load; }
    h.io.deliver_malformed = true;
    h.controller.tick(1);
    notAccepted(h.controller.poll(request.request_id));
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.service.snapshot().size() == 1);
    REQUIRE(h.io.saves.size() == 1);
}

TEST_CASE("Failed admission persistence retains its stage and only explicit retry can confirm it",
          "[download][admission]") {
    const auto status =
        GENERATE(DownloadCheckpointSaveStatus::Failed, DownloadCheckpointSaveStatus::BlockedByExistingData);
    AdmissionHarness h({.max_jobs = 1, .max_requests = 1});
    h.ready();
    const auto request = admissionInput();
    pendingWithoutAck(h.controller.begin(request));
    const auto original = h.io.saves[0];
    REQUIRE_FALSE(h.controller.retryAdmission());
    h.io.saved(status);
    h.controller.tick(1);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::AdmissionFailed);
    REQUIRE(h.controller.saveStatus() == status);
    notAccepted(h.controller.poll(request.request_id));
    h.controller.tick(2);
    h.controller.tick(3);
    REQUIRE(h.io.saves.size() == 1);
    REQUIRE(h.service.snapshot().size() == 1);
    REQUIRE(h.service.submit(request).error == DownloadSubmissionError::Busy);
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.controller.retryAdmission());
    REQUIRE(h.io.saves.size() == 2);
    REQUIRE(h.io.saves[1].id > original.id);
    REQUIRE(h.io.saves[1].checkpoint == original.checkpoint);
    h.io.saved();
    h.controller.tick(4);
    const auto receipt = h.controller.poll(request.request_id);
    REQUIRE(receipt);
    REQUIRE(receipt->error == DownloadSubmissionError::None);
    REQUIRE(receipt->job_ids == original.checkpoint.receipts[0].job_ids);
    const auto full = h.controller.begin(admissionInput(2));
    REQUIRE(full.result.error == DownloadSubmissionError::LimitExceeded);
    REQUIRE(h.service.snapshot().size() == 1);
}

TEST_CASE("Refused or throwing checkpoint enqueue cannot manufacture an admission ACK", "[download][admission]") {
    AdmissionHarness h;
    h.ready();
    SECTION("busy") { h.io.save_command = DownloadCheckpointIoCommand::Busy; }
    SECTION("closed") { h.io.save_command = DownloadCheckpointIoCommand::Closed; }
    SECTION("invalid request") { h.io.save_command = DownloadCheckpointIoCommand::InvalidRequest; }
    SECTION("exception") { h.io.throw_save = true; }
    const auto request = admissionInput();
    const auto attempted = h.controller.begin(request);
    REQUIRE_FALSE((attempted.state == DownloadAdmissionState::Completed &&
                   attempted.result.error == DownloadSubmissionError::None));
    REQUIRE(attempted.result.job_ids.empty());
    notAccepted(h.controller.poll(request.request_id));
    REQUIRE(h.service.snapshot().size() == 1);
    h.controller.tick(1);
    REQUIRE(h.io.saves.size() == 1);
    REQUIRE(h.execution.starts.empty());
    h.io.throw_save = false;
    h.io.save_command = DownloadCheckpointIoCommand::Accepted;
    REQUIRE(h.controller.retryAdmission());
    REQUIRE(h.io.saves.size() == 2);
    REQUIRE(h.io.saves[1].checkpoint.receipts[0].job_ids == std::vector<std::string>{"owner-1"});
    h.io.saved();
    h.controller.tick(2);
    const auto receipt = h.controller.poll(request.request_id);
    REQUIRE(receipt);
    REQUIRE(receipt->job_ids == std::vector<std::string>{"owner-1"});
}

TEST_CASE("Active download polling and cancellation continue while a new admission waits for disk",
          "[download][admission][FR-053]") {
    const bool timeout = GENERATE(false, true);
    AdmissionHarness h({.job_timeout_ms = 10});
    h.ready();
    const auto first = admissionInput();
    pendingWithoutAck(h.controller.begin(first));
    h.io.saved();
    h.controller.tick(0);
    h.controller.tick(0);
    REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1"});
    pendingWithoutAck(h.controller.begin(admissionInput(2)));
    if (!timeout)
        REQUIRE(h.service.cancel("owner-1")); // Same-thread trusted job control, not new admission.
    h.controller.tick(timeout ? 10 : 1);
    REQUIRE(h.execution.cancellations == std::vector<std::string>{"owner-1"});
    REQUIRE_FALSE(h.execution.polls.empty());
    h.execution.update = {.job_id = "owner-1", .state = DownloadExecutionState::Cancelled};
    h.controller.tick(timeout ? 11 : 2);
    h.controller.tick(timeout ? 12 : 3);
    REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1"});
    REQUIRE(h.service.snapshot()[0].state == (timeout ? DownloadJobState::Failed : DownloadJobState::Cancelled));
    REQUIRE(h.service.snapshot()[0].error == (timeout ? DownloadFailure::Timeout : DownloadFailure::None));
    REQUIRE(h.service.snapshot()[1].state == DownloadJobState::Queued);
    REQUIRE_FALSE(h.controller.poll(admissionInput(2).request_id));
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Admission port reentrancy cannot submit poll or tick inside checkpoint enqueue", "[download][admission]") {
    AdmissionHarness h;
    h.ready();
    const auto request = admissionInput();
    bool observed = false;
    h.io.on_save = [&] {
        observed = true;
        REQUIRE(h.controller.begin(admissionInput(2)).result.error == DownloadSubmissionError::Busy);
        const auto before = h.io.polls.size();
        REQUIRE_FALSE(h.controller.poll(request.request_id));
        h.controller.tick(1);
        REQUIRE(h.io.polls.size() == before);
        REQUIRE(h.execution.starts.empty());
    };
    pendingWithoutAck(h.controller.begin(request));
    REQUIRE(observed);
    REQUIRE(h.service.snapshot().size() == 1);
    h.io.on_save = {};
    h.io.saved();
    h.controller.tick(2);
    const auto receipt = h.controller.poll(request.request_id);
    REQUIRE(receipt);
    REQUIRE(receipt->error == DownloadSubmissionError::None);
}

TEST_CASE("Reentrant shutdown is deferred until checkpoint enqueue leaves its port call", "[download][admission]") {
    AdmissionHarness h;
    h.ready();
    h.io.on_save = [&] {
        h.controller.shutdown();
        REQUIRE(h.io.shutdowns == 0);
        REQUIRE(h.io.saves.size() == 1);
    };
    const auto result = h.controller.begin(admissionInput());
    REQUIRE_FALSE(
        (result.state == DownloadAdmissionState::Completed && result.result.error == DownloadSubmissionError::None));
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Stopping);
    REQUIRE_FALSE(h.controller.stopped());
    REQUIRE(h.io.saves.size() == 1);
    REQUIRE(h.io.shutdowns == 0);
}

TEST_CASE("Download shutdown drains pending persistence and saves its cancelled final state before stopping IO",
          "[download][admission][FR-053]") {
    AdmissionHarness h;
    h.ready();
    pendingWithoutAck(h.controller.begin(admissionInput()));
    h.controller.shutdown();
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Stopping);
    REQUIRE(h.service.stopped());
    REQUIRE(h.io.saves.size() == 1);
    REQUIRE(h.io.shutdowns == 0);
    REQUIRE_FALSE(h.controller.stopped());
    REQUIRE(h.controller.begin(admissionInput(2)).result.error == DownloadSubmissionError::NotAvailable);
    h.io.saved();
    h.controller.tick(1);
    REQUIRE(h.io.saves.size() == 2);
    REQUIRE(h.io.saves[1].id > h.io.saves[0].id);
    REQUIRE(h.io.saves[1].checkpoint.jobs[0].state == DownloadJobState::Cancelled);
    REQUIRE(h.io.shutdowns == 0);
    h.io.saved();
    h.controller.tick(2);
    REQUIRE(h.io.shutdowns == 1);
    REQUIRE_FALSE(h.controller.stopped());
    h.io.allow_stopped = true;
    h.controller.tick(3);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Stopped);
    REQUIRE(h.execution.starts.empty());
}

TEST_CASE("Download queue resumes after close in FIFO order and requires a saved restart barrier",
          "[download][admission][resume]") {
    AdmissionHarness previous({}, DownloadFinalSavePolicy::HoldForDecision, DownloadQueueClosePolicy::Preserve);
    previous.ready();
    const auto request = admissionInput(1, 3);
    pendingWithoutAck(previous.controller.begin(request));
    previous.io.saved();
    previous.controller.tick(1);
    REQUIRE(previous.execution.starts == std::vector<std::string>{"owner-1"});
    REQUIRE(previous.service.cancel("owner-2"));

    previous.controller.shutdown();
    previous.controller.tick(2);
    REQUIRE(previous.io.saves.size() == 1);
    REQUIRE(previous.execution.cancellations == std::vector<std::string>{"owner-1"});
    previous.execution.update = {.job_id = "owner-1", .state = DownloadExecutionState::Cancelled};
    previous.controller.tick(3);
    REQUIRE(previous.io.saves.size() == 2);
    const auto& checkpoint = previous.io.saves.back().checkpoint;
    CHECK(checkpoint.jobs[0].state == DownloadJobState::Queued);
    CHECK(checkpoint.jobs[1].state == DownloadJobState::Cancelled);
    CHECK(checkpoint.jobs[2].state == DownloadJobState::Queued);
    previous.io.saved();
    previous.io.allow_stopped = true;
    previous.controller.tick(4);
    REQUIRE(previous.controller.stopped());

    AdmissionHarness reopened({}, DownloadFinalSavePolicy::HoldForDecision, DownloadQueueClosePolicy::Preserve,
                              "reopened");
    REQUIRE(reopened.controller.start());
    reopened.io.loaded({.checkpoint = checkpoint, .status = DownloadCheckpointLoadStatus::Loaded});
    reopened.controller.tick(0);
    REQUIRE(reopened.io.saves.size() == 1);
    REQUIRE(reopened.io.saves.front().checkpoint.resumable_jobs.empty());
    REQUIRE(reopened.execution.starts.empty());
    reopened.io.saved(DownloadCheckpointSaveStatus::Failed);
    reopened.controller.tick(1);
    REQUIRE(reopened.execution.starts.empty());
    REQUIRE(reopened.controller.retryAdmission());
    reopened.io.saved();
    reopened.controller.tick(2);
    REQUIRE(reopened.execution.starts == std::vector<std::string>{"owner-1"});
    REQUIRE(reopened.execution.started_items.front() == request.items[0]);
    reopened.execution.update = {.job_id = "owner-1",
                                 .state = DownloadExecutionState::Published,
                                 .phase = DownloadPhase::Publishing,
                                 .published_mp3 = admissionFinalPath()};
    reopened.controller.tick(3);
    reopened.controller.tick(4);
    REQUIRE((reopened.execution.starts == std::vector<std::string>{"owner-1", "owner-3"}));
    REQUIRE(reopened.execution.started_items.back() == request.items[2]);
    REQUIRE(reopened.importer.calls == 1);
}

TEST_CASE("A durable close lets an observed publication finish and preserves its queued successor",
          "[download][admission][resume]") {
    AdmissionHarness h({}, DownloadFinalSavePolicy::HoldForDecision, DownloadQueueClosePolicy::Preserve);
    h.ready();
    pendingWithoutAck(h.controller.begin(admissionInput(1, 2)));
    h.io.saved();
    h.controller.tick(1);
    REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1"});
    h.execution.update = {.job_id = "owner-1", .phase = DownloadPhase::Publishing};
    h.controller.tick(2);

    h.controller.shutdown();
    h.controller.tick(3);
    REQUIRE(h.execution.cancellations.empty());
    REQUIRE(h.io.saves.size() == 1);
    h.execution.update = {.job_id = "owner-1",
                          .state = DownloadExecutionState::Published,
                          .phase = DownloadPhase::Publishing,
                          .published_mp3 = admissionFinalPath()};
    h.controller.tick(4);
    REQUIRE(h.importer.calls == 1);
    REQUIRE(h.io.saves.size() == 2);
    const auto& checkpoint = h.io.saves.back().checkpoint;
    REQUIRE(checkpoint.jobs[0].state == DownloadJobState::Completed);
    REQUIRE(checkpoint.resumable_jobs.size() == 1);
    REQUIRE(checkpoint.resumable_jobs.front().job_id == "owner-2");
}

TEST_CASE("Download shutdown waits for the actual execution acknowledgement before its final checkpoint",
          "[download][admission][FR-053]") {
    AdmissionHarness h;
    h.ready();
    pendingWithoutAck(h.controller.begin(admissionInput()));
    h.io.saved();
    h.controller.tick(0);
    h.controller.tick(0);
    REQUIRE(h.execution.starts.size() == 1);
    h.controller.shutdown();
    REQUIRE(h.execution.cancellations == std::vector<std::string>{"owner-1"});
    REQUIRE_FALSE(h.service.stopped());
    h.controller.tick(1);
    REQUIRE(h.io.saves.size() == 1);
    REQUIRE(h.io.shutdowns == 0);
    h.execution.update = {.job_id = "owner-1", .state = DownloadExecutionState::Cancelled};
    h.controller.tick(2);
    REQUIRE(h.service.stopped());
    REQUIRE(h.io.saves.size() == 2);
    REQUIRE(h.io.saves[1].checkpoint.jobs[0].state == DownloadJobState::Cancelled);
    h.io.saved();
    h.controller.tick(3);
    REQUIRE(h.io.shutdowns == 1);
    REQUIRE_FALSE(h.controller.stopped());
}

TEST_CASE("Shutdown during trusted cancellation is applied after the service port call returns",
          "[download][admission]") {
    AdmissionHarness h;
    h.ready();
    pendingWithoutAck(h.controller.begin(admissionInput(1, 2)));
    h.io.saved();
    h.controller.tick(0);
    REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1"});
    h.execution.on_cancel = [&] { h.controller.shutdown(); };
    REQUIRE(h.service.cancel("owner-1"));
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Stopping);
    h.execution.update = {.job_id = "owner-1", .state = DownloadExecutionState::Cancelled};
    h.controller.tick(1);
    REQUIRE(h.service.stopped());
    REQUIRE(h.service.snapshot()[1].state == DownloadJobState::Cancelled);
    REQUIRE(h.io.saves.size() == 2);
    h.io.saved();
    h.io.allow_stopped = true;
    h.controller.tick(2);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1"});
    REQUIRE(h.execution.cancellations == std::vector<std::string>{"owner-1"});
}

TEST_CASE("Shutdown during Saved observation prevents staged execution before final drain", "[download][admission]") {
    AdmissionHarness h;
    h.ready();
    pendingWithoutAck(h.controller.begin(admissionInput()));
    h.io.saved();
    h.io.on_poll = [&] { h.controller.shutdown(); };
    h.controller.tick(1);
    h.io.on_poll = {};
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.execution.cancellations.empty());
    REQUIRE(h.service.stopped());
    REQUIRE(h.service.snapshot()[0].state == DownloadJobState::Cancelled);
    REQUIRE(h.io.saves.size() == 2);
    h.io.saved();
    h.io.allow_stopped = true;
    h.controller.tick(2);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.execution.starts.empty());
}

TEST_CASE("Download owner final checkpoint waits for durable import acknowledgement",
          "[download][admission][import-pending]") {
    AdmissionHarness h;
    h.ready();
    h.importer.pending = true;
    pendingWithoutAck(h.controller.begin(admissionInput(1, 2)));
    h.io.saved();
    h.controller.tick(0);
    h.execution.update = {.job_id = "owner-1",
                          .state = DownloadExecutionState::Published,
                          .phase = DownloadPhase::Publishing,
                          .published_mp3 = admissionFinalPath()};
    h.controller.tick(1);
    REQUIRE(h.service.snapshot()[0].state == DownloadJobState::Importing);
    SECTION("external close") { h.controller.shutdown(); }
    SECTION("close during import observation") {
        h.importer.on_poll = [&] { h.controller.shutdown(); };
    }
    h.controller.tick(2);
    h.importer.on_poll = {};
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Stopping);
    REQUIRE_FALSE(h.service.stopped());
    REQUIRE(h.service.snapshot()[1].state == DownloadJobState::Cancelled);
    REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1"});
    REQUIRE(h.execution.cancellations.empty());
    REQUIRE(h.io.saves.size() == 1);
    h.importer.polled = DownloadImportState::Committed;
    h.controller.tick(3);
    REQUIRE(h.service.stopped());
    REQUIRE(h.io.saves.size() == 2);
    REQUIRE(h.io.saves[1].checkpoint.jobs[0].state == DownloadJobState::Completed);
    h.io.saved();
    h.io.allow_stopped = true;
    h.controller.tick(4);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.importer.calls == 1);
    REQUIRE(h.execution.cancellations.empty());
}

TEST_CASE("A failed final checkpoint remains visible after physical download-owner shutdown", "[download][admission]") {
    AdmissionHarness h;
    h.ready();
    h.controller.shutdown();
    h.controller.tick(0);
    REQUIRE(h.io.saves.size() == 1);
    h.io.saved(DownloadCheckpointSaveStatus::Failed);
    h.controller.tick(1);
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Failed);
    REQUIRE(h.io.shutdowns == 1);
    REQUIRE_FALSE(h.controller.stopped());
    h.io.allow_stopped = true;
    h.controller.tick(2);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Failed);
    REQUIRE(h.io.saves.size() == 1);
}

TEST_CASE("Archive frees active admission only after Saved and preserves replay after restart", "[download][archive]") {
    AdmissionHarness h({.max_jobs = 1, .max_requests = 1});
    const auto original = recoveredAdmission();
    const auto request = admissionInput();
    const auto replacement = admissionInput(2);
    loadCancelledAdmission(h, original);
    REQUIRE(h.controller.begin(replacement).result.error == DownloadSubmissionError::LimitExceeded);
    REQUIRE(h.controller.canArchiveSettled());
    REQUIRE(h.controller.archiveSettled());
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::ArchivePending);
    REQUIRE_FALSE(h.controller.canArchiveSettled());
    REQUIRE(h.service.capacity().jobs == 1);
    REQUIRE(h.controller.begin(replacement).result.error == DownloadSubmissionError::Busy);
    REQUIRE(h.controller.poll(request.request_id)->job_ids == original.receipts[0].job_ids);
    const auto candidate = h.io.saves.back().checkpoint;
    REQUIRE(candidate.jobs.empty());
    REQUIRE(candidate.receipts.empty());
    REQUIRE(h.importer.retirement_offers.empty());
    h.io.saved();
    h.controller.tick(1);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.service.capacity().jobs == 0);
    REQUIRE(h.service.capacity().requests == 0);
    REQUIRE(h.service.capacity().retained_request_bytes == 0);
    REQUIRE(h.importer.retirement_offers == std::vector<std::vector<std::string>>{original.receipts.front().job_ids});
    REQUIRE(h.controller.begin(request).result.job_ids == original.receipts[0].job_ids);
    REQUIRE(h.io.saves.size() == 1);

    AdmissionHarness restored({.max_jobs = 1, .max_requests = 1});
    REQUIRE(restored.controller.start());
    restored.io.loaded({.checkpoint = candidate, .status = DownloadCheckpointLoadStatus::Loaded});
    restored.controller.tick(0);
    REQUIRE(restored.controller.poll(request.request_id)->job_ids == original.receipts[0].job_ids);
    REQUIRE(restored.controller.begin(request).result.job_ids == original.receipts[0].job_ids);
    REQUIRE(restored.io.saves.empty());
    REQUIRE(restored.execution.starts.empty());
    pendingWithoutAck(restored.controller.begin(replacement));
    REQUIRE(restored.io.saves.back().checkpoint.receipts.front().job_ids == std::vector<std::string>{"owner-1"});
    REQUIRE(restored.importer.calls == 0);
}

TEST_CASE("Failed or miscorrelated archive save keeps history and requires an explicit retry", "[download][archive]") {
    const auto failure = GENERATE(0, 1, 2);
    AdmissionHarness h;
    loadCancelledAdmission(h, recoveredAdmission());
    h.io.throw_save_after_accept = failure == 2;
    REQUIRE(h.controller.archiveSettled() == (failure != 2));
    h.io.throw_save_after_accept = false;
    const auto candidate = h.io.saves.back().checkpoint;
    if (failure == 1) {
        h.io.saved();
        h.io.deliver_malformed = true;
        h.io.completion->operation_id += 7;
    } else {
        h.io.saved(failure == 2 ? DownloadCheckpointSaveStatus::Saved : DownloadCheckpointSaveStatus::Failed);
    }
    h.controller.tick(1);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::ArchiveFailed);
    REQUIRE(h.service.snapshot().size() == 1);
    REQUIRE(h.importer.retirement_offers.empty());
    REQUIRE_FALSE(h.controller.archiveSettled());
    REQUIRE_FALSE(h.controller.retryAdmission());
    h.controller.tick(2);
    REQUIRE(h.io.saves.size() == 1);
    REQUIRE(h.controller.retryArchive());
    REQUIRE(h.io.saves.size() == 2);
    REQUIRE(h.io.saves[1].id > h.io.saves[0].id);
    REQUIRE(h.io.saves[1].checkpoint == candidate);
    h.io.saved();
    h.controller.tick(3);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.importer.retirement_offers == std::vector<std::vector<std::string>>{{"old-1"}});
    REQUIRE(h.execution.starts.empty());
}

TEST_CASE("Shutdown retries the same archive checkpoint before acknowledging exit", "[download][archive]") {
    AdmissionHarness h({}, DownloadFinalSavePolicy::HoldForDecision);
    loadCancelledAdmission(h, recoveredAdmission());
    REQUIRE(h.controller.archiveSettled());
    const auto candidate = h.io.saves.back().checkpoint;
    h.controller.shutdown();
    h.io.saved(DownloadCheckpointSaveStatus::Failed);
    h.controller.tick(1);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    REQUIRE(h.service.snapshot().size() == 1);
    REQUIRE(h.controller.retryFinalSave());
    REQUIRE(h.io.saves.back().checkpoint == candidate);
    h.io.saved();
    h.io.allow_stopped = true;
    h.controller.tick(2);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.io.saves.size() == 2);
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Removed downloads leave the list only after the history is saved", "[download][removal]") {
    AdmissionHarness h;
    const auto original = recoveredAdmission();
    loadCancelledAdmission(h, original);
    const std::vector<std::string> selected{"old-1"};
    REQUIRE(h.controller.canRemove(selected));
    REQUIRE_FALSE(h.controller.canRemove(std::vector<std::string>{"old-1", "unknown-1"}));
    REQUIRE(h.controller.removalState() == DownloadRemovalState::Idle);
    REQUIRE(h.controller.removeJobs(selected));
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::RemovalPending);
    REQUIRE(h.controller.removalState() == DownloadRemovalState::Pending);
    REQUIRE(h.service.snapshot().size() == 1);
    REQUIRE(h.io.saves.back().checkpoint.jobs.empty());
    REQUIRE_FALSE(h.controller.canRemove(selected));
    REQUIRE_FALSE(h.controller.removeJobs(selected));
    REQUIRE_FALSE(h.controller.canArchiveSettled());
    REQUIRE(h.controller.begin(admissionInput(2)).result.error == DownloadSubmissionError::Busy);
    REQUIRE(h.importer.retirement_offers.empty());
    h.io.saved();
    h.controller.tick(1);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.controller.removalState() == DownloadRemovalState::Saved);
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.importer.retirement_offers == std::vector<std::vector<std::string>>{selected});
    REQUIRE(h.controller.poll(admissionInput().request_id)->job_ids == original.receipts[0].job_ids);
    REQUIRE(h.controller.begin(admissionInput()).result.job_ids == original.receipts[0].job_ids);
    pendingWithoutAck(h.controller.begin(admissionInput(2)));
}

TEST_CASE("A removal that cannot be saved keeps the list and the next request working", "[download][removal]") {
    const auto failure = GENERATE(0, 1, 2, 3);
    AdmissionHarness h;
    loadCancelledAdmission(h, recoveredAdmission());
    const std::vector<std::string> selected{"old-1"};
    if (failure == 1)
        h.io.save_command = DownloadCheckpointIoCommand::Busy;
    h.io.throw_save = failure == 2;
    REQUIRE(h.controller.removeJobs(selected) == (failure != 1 && failure != 2));
    h.io.save_command = DownloadCheckpointIoCommand::Accepted;
    h.io.throw_save = false;
    if (failure == 0 || failure == 3) {
        h.io.saved(failure == 0 ? DownloadCheckpointSaveStatus::Failed : DownloadCheckpointSaveStatus::Saved);
        if (failure == 3) {
            h.io.deliver_malformed = true;
            h.io.completion->operation_id += 7;
        }
        h.controller.tick(1);
        h.io.deliver_malformed = false;
    }
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.controller.removalState() == DownloadRemovalState::Failed);
    REQUIRE(h.service.snapshot().size() == 1);
    REQUIRE(h.importer.retirement_offers.empty());
    // The uncertain call still owns the single save slot.
    REQUIRE(h.controller.canRemove(selected) == (failure != 2));
    if (failure == 2)
        return;
    pendingWithoutAck(h.controller.begin(admissionInput(2)));
    REQUIRE(h.controller.canRemove(selected));
    REQUIRE(h.io.saves.back().checkpoint.jobs.size() == 2);
}

TEST_CASE("Closing during a removal still saves the final history", "[download][removal]") {
    const bool saved = GENERATE(true, false);
    AdmissionHarness h({}, DownloadFinalSavePolicy::HoldForDecision);
    loadCancelledAdmission(h, recoveredAdmission());
    const std::vector<std::string> selected{"old-1"};
    REQUIRE(h.controller.removeJobs(selected));
    h.controller.shutdown();
    h.io.saved(saved ? DownloadCheckpointSaveStatus::Saved : DownloadCheckpointSaveStatus::Failed);
    h.controller.tick(1);
    REQUIRE(h.service.snapshot().size() == (saved ? 0U : 1U));
    REQUIRE(h.io.saves.size() == 2);
    REQUIRE(h.io.saves.back().checkpoint.jobs.size() == (saved ? 0U : 1U));
    h.io.saved();
    h.io.allow_stopped = true;
    h.controller.tick(2);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Saved);
}

TEST_CASE("A removed item accounts for its retired import at the next start", "[download][removal]") {
    auto checkpoint = recoveredAdmission();
    checkpoint.receipts.front().job_ids = {"old-0", "old-1"};
    checkpoint.receipts.front().removed_job_ids = {"old-0"};
    checkpoint.jobs.front().state = DownloadJobState::Cancelled;
    SessionLoadResult session{.status = SessionLoadStatus::Loaded};
    session.snapshot.retired_download_import_job_ids = {"old-0"};
    RecoveryAdmissionHarness h(session);
    h.load({.checkpoint = checkpoint, .status = DownloadCheckpointLoadStatus::Loaded});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.importer.retirement_offers == std::vector<std::vector<std::string>>{{"old-0"}});
}

TEST_CASE("A released receipt accounts for its retired import at the next start", "[download][released]") {
    SessionLoadResult session{.status = SessionLoadStatus::Loaded};
    session.snapshot.retired_download_import_job_ids = {"old-0"};
    RecoveryAdmissionHarness h(session);
    h.load({.checkpoint = DownloadCheckpoint{.released_job_ids = {"old-0"}},
            .status = DownloadCheckpointLoadStatus::Loaded});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.importer.forgotten_offers == std::vector<std::vector<std::string>>{{"old-0"}});
}

// Every place for an archived receipt taken, by older-0, older-1 and so on.
DownloadCheckpoint fullArchiveAdmission() {
    auto checkpoint = recoveredAdmission();
    for (unsigned int index = 0; index < download_checkpoint_max_archived_receipts; ++index)
        checkpoint.archived_receipts.push_back({.request_id = admissionInput(1000 + index).request_id,
                                                .fingerprint = std::string(64, 'a'),
                                                .job_ids = {"older-" + std::to_string(index)}});
    return checkpoint;
}

TEST_CASE("A request whose receipt was released is admitted only after another save", "[download][released]") {
    const bool remove = GENERATE(false, true);
    AdmissionHarness h;
    loadCancelledAdmission(h, fullArchiveAdmission());
    const auto oldest = admissionInput(1000);
    REQUIRE(h.controller.begin(oldest).result.job_ids == std::vector<std::string>{"older-0"});
    const std::vector<std::string> finished{"old-1"};
    REQUIRE((remove ? h.controller.removeJobs(finished) : h.controller.archiveSettled()));
    h.io.saved();
    h.controller.tick(1);
    REQUIRE(h.importer.forgotten_offers.back() == std::vector<std::string>{"older-0"});
    REQUIRE(h.controller.begin(admissionInput(1)).result.job_ids == finished);
    REQUIRE(h.controller.begin(admissionInput(1001)).result.job_ids == std::vector<std::string>{"older-1"});

    REQUIRE_FALSE(h.controller.poll(oldest.request_id));
    const auto saves = h.io.saves.size();
    pendingWithoutAck(h.controller.begin(oldest));
    REQUIRE(h.io.saves.size() == saves + 1);
    h.io.saved();
    h.controller.tick(2);
    REQUIRE(h.controller.poll(oldest.request_id)->job_ids == std::vector<std::string>{"owner-1"});
}

TEST_CASE("A full archive still lets settled downloads leave and new ones in", "[download][archive][removal]") {
    const bool remove = GENERATE(false, true);
    const auto checkpoint = fullArchiveAdmission();
    AdmissionHarness h({.max_jobs = 1, .max_requests = 1});
    loadCancelledAdmission(h, checkpoint);
    REQUIRE(h.controller.begin(admissionInput(2)).result.error == DownloadSubmissionError::LimitExceeded);
    const std::vector<std::string> finished{"old-1"};
    REQUIRE((remove ? h.controller.removeJobs(finished) : h.controller.archiveSettled()));
    h.io.saved();
    h.controller.tick(1);
    REQUIRE(h.service.snapshot().empty());
    pendingWithoutAck(h.controller.begin(admissionInput(2)));
}

TEST_CASE("Held download exit retains final save failures until an explicit successful retry",
          "[download][final-save-policy]") {
    const auto status =
        GENERATE(DownloadCheckpointSaveStatus::Failed, DownloadCheckpointSaveStatus::BlockedByExistingData,
                 static_cast<DownloadCheckpointSaveStatus>(999));
    AdmissionHarness h({}, DownloadFinalSavePolicy::HoldForDecision);
    h.ready();
    REQUIRE_FALSE(h.controller.retryFinalSave());
    REQUIRE_FALSE(h.controller.closeAfterFinalSaveFailure());
    h.controller.shutdown();
    h.controller.tick(1);
    REQUIRE(h.io.saves.size() == 1);
    REQUIRE_FALSE(h.controller.retryFinalSave());
    h.io.saved(status);
    h.controller.tick(2);
    const auto expected =
        status == DownloadCheckpointSaveStatus::BlockedByExistingData ? status : DownloadCheckpointSaveStatus::Failed;
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    REQUIRE(h.controller.saveStatus() == expected);
    REQUIRE(h.service.stopped());
    REQUIRE_FALSE(h.controller.stopped());
    REQUIRE(h.io.shutdowns == 0);
    h.controller.shutdown();
    h.controller.tick(3);
    h.controller.tick(4);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    REQUIRE(h.io.saves.size() == 1);
    REQUIRE(h.controller.begin(admissionInput()).result.error == DownloadSubmissionError::NotAvailable);
    REQUIRE(h.controller.retryFinalSave());
    REQUIRE(h.io.saves.size() == 2);
    REQUIRE(h.io.saves[1].id > h.io.saves[0].id);
    REQUIRE(h.io.saves[1].checkpoint == h.io.saves[0].checkpoint);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Stopping);
    REQUIRE_FALSE(h.controller.retryFinalSave());
    REQUIRE_FALSE(h.controller.closeAfterFinalSaveFailure());
    h.io.saved();
    h.controller.tick(5);
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Saved);
    REQUIRE(h.io.shutdowns == 1);
    REQUIRE_FALSE(h.controller.stopped());
    h.io.allow_stopped = true;
    h.controller.tick(6);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Held download exit handles refused or uncertain enqueue without automatic persistence retry",
          "[download][final-save-policy]") {
    const auto failure = GENERATE(0, 1, 2, 3, 4);
    AdmissionHarness h({}, DownloadFinalSavePolicy::HoldForDecision);
    h.ready();
    if (failure < 3)
        h.io.save_command = failure == 0   ? DownloadCheckpointIoCommand::Busy
                            : failure == 1 ? DownloadCheckpointIoCommand::Closed
                                           : DownloadCheckpointIoCommand::InvalidRequest;
    else if (failure == 3)
        h.io.throw_save = true;
    else
        h.io.throw_save_after_accept = true;
    h.controller.shutdown();
    h.controller.tick(1);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Failed);
    REQUIRE(h.io.shutdowns == 0);
    h.controller.tick(2);
    REQUIRE(h.io.saves.size() == 1);
    h.io.throw_save = false;
    h.io.throw_save_after_accept = false;
    h.io.save_command = DownloadCheckpointIoCommand::Accepted;
    if (failure == 4) {
        const auto uncertain_id = h.io.saves[0].id;
        REQUIRE_FALSE(h.controller.retryFinalSave());
        REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
        h.io.completion = DownloadCheckpointIoResult{.operation_id = uncertain_id,
                                                     .operation = DownloadCheckpointOperation::Save,
                                                     .save_status = DownloadCheckpointSaveStatus::Saved};
        h.controller.tick(3);
        REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Failed);
        REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    }
    REQUIRE(h.controller.retryFinalSave());
    h.io.saved();
    h.io.allow_stopped = true;
    h.controller.tick(4);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Saved);
}

TEST_CASE("Held final persistence never promotes a malformed or previously uncertain completion",
          "[download][final-save-policy]") {
    const auto failure = GENERATE(0, 1, 2);
    AdmissionHarness h({}, DownloadFinalSavePolicy::HoldForDecision);
    h.ready();
    h.controller.shutdown();
    h.controller.tick(1);
    const auto original_id = h.io.saves[0].id;
    if (failure == 0)
        h.io.throw_poll = true;
    else {
        h.io.saved();
        h.io.deliver_malformed = true;
        if (failure == 1)
            h.io.completion->operation_id += 50;
        else
            h.io.completion->operation = DownloadCheckpointOperation::Load;
    }
    h.controller.tick(2);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Failed);
    REQUIRE(h.io.shutdowns == 0);
    h.io.throw_poll = false;
    h.io.deliver_malformed = false;
    if (failure == 0) {
        REQUIRE_FALSE(h.controller.retryFinalSave());
        h.io.completion = DownloadCheckpointIoResult{.operation_id = original_id,
                                                     .operation = DownloadCheckpointOperation::Save,
                                                     .save_status = DownloadCheckpointSaveStatus::Saved};
        h.controller.tick(3);
        REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Failed);
        REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    }
    REQUIRE(h.controller.retryFinalSave());
    const auto retry_id = h.io.saves.back().id;
    REQUIRE(retry_id > original_id);
    h.io.completion = DownloadCheckpointIoResult{.operation_id = original_id,
                                                 .operation = DownloadCheckpointOperation::Save,
                                                 .save_status = DownloadCheckpointSaveStatus::Saved};
    h.controller.tick(4);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Stopping);
    REQUIRE(h.io.shutdowns == 0);
    h.io.completion = DownloadCheckpointIoResult{.operation_id = retry_id,
                                                 .operation = DownloadCheckpointOperation::Save,
                                                 .save_status = DownloadCheckpointSaveStatus::Saved};
    h.io.allow_stopped = true;
    h.controller.tick(5);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Saved);
}

TEST_CASE("Held download exit can explicitly close without claiming successful persistence",
          "[download][final-save-policy]") {
    const bool uncertain = GENERATE(false, true);
    AdmissionHarness h({}, DownloadFinalSavePolicy::HoldForDecision);
    h.ready();
    h.controller.shutdown();
    h.controller.tick(1);
    if (uncertain)
        h.io.throw_poll = true;
    else
        h.io.saved(DownloadCheckpointSaveStatus::BlockedByExistingData);
    h.controller.tick(2);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    const auto failure = h.controller.saveStatus();
    REQUIRE(h.controller.closeAfterFinalSaveFailure());
    REQUIRE(h.io.shutdowns == 1);
    REQUIRE_FALSE(h.controller.stopped());
    REQUIRE_FALSE(h.controller.closeAfterFinalSaveFailure());
    REQUIRE_FALSE(h.controller.retryFinalSave());
    h.io.throw_poll = false;
    if (uncertain)
        h.io.saved();
    h.io.allow_stopped = true;
    h.controller.tick(3);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.controller.saveStatus() == failure);
    REQUIRE(h.io.saves.size() == 1);
}

TEST_CASE("Held shutdown of failed admission saves cancelled history only by final retry without an admission ACK",
          "[download][final-save-policy]") {
    const auto status =
        GENERATE(DownloadCheckpointSaveStatus::Failed, DownloadCheckpointSaveStatus::BlockedByExistingData);
    AdmissionHarness h({.max_jobs = 1, .max_requests = 1}, DownloadFinalSavePolicy::HoldForDecision);
    h.ready();
    const auto request = admissionInput();
    pendingWithoutAck(h.controller.begin(request));
    h.io.saved(status);
    h.controller.tick(1);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::AdmissionFailed);
    h.controller.shutdown();
    h.controller.tick(2);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    REQUIRE(h.io.saves.size() == 1);
    REQUIRE(h.io.shutdowns == 0);
    REQUIRE(h.service.snapshot()[0].state == DownloadJobState::Cancelled);
    notAccepted(h.controller.poll(request.request_id));
    REQUIRE(h.controller.retryFinalSave());
    REQUIRE(h.io.saves.size() == 2);
    REQUIRE(h.io.saves[1].checkpoint.jobs[0].job_id == "owner-1");
    REQUIRE(h.io.saves[1].checkpoint.jobs[0].state == DownloadJobState::Cancelled);
    h.io.saved();
    h.io.allow_stopped = true;
    h.controller.tick(3);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Saved);
    notAccepted(h.controller.poll(request.request_id));
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Hold policy preserves a healthy matching admission acknowledgement during shutdown",
          "[download][final-save-policy]") {
    AdmissionHarness h({}, DownloadFinalSavePolicy::HoldForDecision);
    h.ready();
    const auto request = admissionInput();
    pendingWithoutAck(h.controller.begin(request));
    h.controller.shutdown();
    h.controller.tick(1);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Stopping);
    REQUIRE(h.io.saves.size() == 1);
    h.io.saved();
    h.controller.tick(2);
    const auto receipt = h.controller.poll(request.request_id);
    REQUIRE(receipt);
    REQUIRE(receipt->error == DownloadSubmissionError::None);
    REQUIRE(h.io.saves.size() == 2);
    REQUIRE(h.io.saves.back().checkpoint.jobs[0].state == DownloadJobState::Cancelled);
    h.io.saved();
    h.io.allow_stopped = true;
    h.controller.tick(3);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.execution.starts.empty());
}

TEST_CASE("Held final retry waits for native and durable import drain and never reexecutes a job",
          "[download][final-save-policy]") {
    const bool handoff = GENERATE(false, true);
    AdmissionHarness h({}, DownloadFinalSavePolicy::HoldForDecision);
    h.ready();
    pendingWithoutAck(h.controller.begin(admissionInput()));
    h.io.saved();
    h.controller.tick(0);
    REQUIRE(h.execution.starts.size() == 1);
    if (handoff) {
        h.importer.pending = true;
        h.execution.update = {.job_id = "owner-1",
                              .state = DownloadExecutionState::Published,
                              .phase = DownloadPhase::Publishing,
                              .published_mp3 = admissionFinalPath()};
        h.controller.tick(1);
    }
    h.controller.shutdown();
    h.controller.tick(2);
    REQUIRE_FALSE(h.controller.retryFinalSave());
    REQUIRE_FALSE(h.controller.closeAfterFinalSaveFailure());
    REQUIRE(h.io.saves.size() == 1);
    if (handoff)
        h.importer.polled = DownloadImportState::Committed;
    else
        h.execution.update = {.job_id = "owner-1", .state = DownloadExecutionState::Cancelled};
    h.controller.tick(3);
    REQUIRE(h.io.saves.size() == 2);
    h.io.saved(DownloadCheckpointSaveStatus::Failed);
    h.controller.tick(4);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    const auto final = h.io.saves.back().checkpoint;
    REQUIRE(h.controller.retryFinalSave());
    REQUIRE(h.io.saves.back().checkpoint == final);
    h.io.saved();
    h.io.allow_stopped = true;
    h.controller.tick(5);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.execution.starts == std::vector<std::string>{"owner-1"});
    REQUIRE(h.importer.calls == (handoff ? std::size_t{1} : std::size_t{0}));
    REQUIRE(h.execution.cancellations.size() == (handoff ? std::size_t{0} : std::size_t{1}));
}

TEST_CASE("Held final decisions cannot reenter the checkpoint port or admit new jobs",
          "[download][final-save-policy]") {
    AdmissionHarness h({}, DownloadFinalSavePolicy::HoldForDecision);
    h.ready();
    h.controller.shutdown();
    h.controller.tick(1);
    h.io.saved(DownloadCheckpointSaveStatus::Failed);
    h.controller.tick(2);
    h.io.on_save = [&] {
        REQUIRE_FALSE(h.controller.retryFinalSave());
        REQUIRE_FALSE(h.controller.closeAfterFinalSaveFailure());
        REQUIRE(h.controller.begin(admissionInput()).result.error == DownloadSubmissionError::Busy);
        h.controller.shutdown();
        h.controller.tick(99);
        REQUIRE(h.io.shutdowns == 0);
    };
    REQUIRE(h.controller.retryFinalSave());
    REQUIRE(h.io.saves.size() == 2);
    h.io.on_save = {};
    h.io.saved();
    h.io.on_poll = [&] {
        REQUIRE_FALSE(h.controller.retryFinalSave());
        REQUIRE_FALSE(h.controller.closeAfterFinalSaveFailure());
    };
    h.io.allow_stopped = true;
    h.controller.tick(3);
    REQUIRE(h.controller.stopped());
}

TEST_CASE("Held final retry bounds ambiguous offers and drains either uncertain operation without an ACK",
          "[download][final-save-policy][uncertain-retry]") {
    const auto uncertainty = GENERATE(0, 1, 2);
    AdmissionHarness h({}, DownloadFinalSavePolicy::HoldForDecision);
    h.ready();
    h.controller.shutdown();
    h.controller.tick(1);
    const auto first_id = h.io.saves[0].id;
    if (uncertainty == 0) {
        h.io.saved();
        h.io.throw_poll_after_take = true;
    } else
        h.io.throw_poll = true;
    h.controller.tick(2);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    h.io.throw_poll = false;
    h.io.throw_poll_after_take = false;
    if (uncertainty == 0)
        h.io.throw_save_after_accept = true;
    else
        h.io.throw_save = true;
    REQUIRE_FALSE(h.controller.retryFinalSave());
    REQUIRE(h.io.saves.size() == 2);
    const auto second_id = h.io.saves[1].id;
    REQUIRE(second_id > first_id);
    h.io.throw_save = false;
    h.io.throw_save_after_accept = false;
    // No unbounded list of possibly-owned native operations may accumulate.
    REQUIRE_FALSE(h.controller.retryFinalSave());
    REQUIRE(h.io.saves.size() == 2);
    if (uncertainty == 2) {
        REQUIRE(h.controller.closeAfterFinalSaveFailure());
        h.io.allow_stopped = true;
        h.controller.tick(3);
        REQUIRE(h.controller.stopped());
        REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Failed);
        return;
    }
    h.io.completion = DownloadCheckpointIoResult{.operation_id = uncertainty == 0 ? second_id : first_id,
                                                 .operation = DownloadCheckpointOperation::Save,
                                                 .save_status = DownloadCheckpointSaveStatus::Saved};
    h.controller.tick(3);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::FinalSaveFailed);
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Failed);
    REQUIRE(h.io.shutdowns == 0);
    REQUIRE(h.controller.retryFinalSave());
    h.io.saved();
    h.io.allow_stopped = true;
    h.controller.tick(4);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.controller.saveStatus() == DownloadCheckpointSaveStatus::Saved);
}

TEST_CASE("Hold policy cannot save defaults after blocked or interrupted startup", "[download][final-save-policy]") {
    const auto status = GENERATE(SessionLoadStatus::RecoveredFromBackup, SessionLoadStatus::InvalidUsingDefaults,
                                 SessionLoadStatus::FutureVersion);
    RecoveryAdmissionHarness h({.status = status}, "owner", DownloadFinalSavePolicy::HoldForDecision);
    h.load({.status = DownloadCheckpointLoadStatus::Missing});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    h.controller.shutdown();
    h.io.allow_stopped = true;
    h.controller.tick(1);
    REQUIRE(h.controller.stopped());
    REQUIRE_FALSE(h.controller.retryFinalSave());
    REQUIRE_FALSE(h.controller.closeAfterFinalSaveFailure());
    REQUIRE(h.io.saves.empty());
}

TEST_CASE("Download owner destructor does not invoke borrowed IO or execution ports", "[download][admission]") {
    AdmissionExecution execution;
    AdmissionImport importer;
    AdmissionIdentity identity;
    AdmissionIo io;
    DownloadService service(execution, importer, "owner", {}, &identity);
    {
        DownloadAdmissionController controller(service, io);
        REQUIRE(controller.start());
    }
    REQUIRE(io.shutdowns == 0);
    REQUIRE(io.saves.empty());
    REQUIRE(execution.cancellations.empty());
}

TEST_CASE("Startup namespace recovery restores loaded history without another IO operation",
          "[download][recovery-controller][namespace-recovery][FR-051]") {
    const bool missing = GENERATE(false, true);
    RecoveryAdmissionHarness h{healthyAdmissionSession("owner-1")};
    h.load(missing ? DownloadCheckpointLoadResult{.status = DownloadCheckpointLoadStatus::Missing}
                   : DownloadCheckpointLoadResult{.checkpoint = recoveryAdmissionCheckpoint(),
                                                  .status = DownloadCheckpointLoadStatus::Loaded});
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::RenewNamespace);
    REQUIRE_FALSE(h.controller.retryStartup());
    REQUIRE(h.controller.renewStartupNamespace());
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.controller.loadStatus() ==
            (missing ? DownloadCheckpointLoadStatus::Missing : DownloadCheckpointLoadStatus::Loaded));
    REQUIRE(h.controller.recoveryReport().status == DownloadRecoveryStatus::Ready);
    REQUIRE(h.controller.recoveryReport().session_only_job_ids == std::vector<std::string>{"owner-1"});
    REQUIRE(h.service.snapshot().size() == (missing ? 0 : 1));
    if (!missing) {
        REQUIRE(h.service.snapshot()[0].job_id == "prior-1");
        REQUIRE(h.service.snapshot()[0].state == DownloadJobState::Interrupted);
        const auto replay = h.controller.begin(admissionInput());
        REQUIRE(replay.state == DownloadAdmissionState::Completed);
        REQUIRE(replay.result.job_ids == std::vector<std::string>{"prior-1"});
    }
    REQUIRE(h.io.loads.size() == 1);
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.execution.polls.empty());
    REQUIRE(h.execution.cancellations.empty());
    REQUIRE(h.importer.calls == 0);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
    REQUIRE_FALSE(h.controller.renewStartupNamespace());
    REQUIRE_FALSE(h.controller.retryStartup());
    const auto next = h.controller.begin(admissionInput(2));
    REQUIRE(next.state == DownloadAdmissionState::Pending);
    REQUIRE(h.io.saves.size() == 1);
    REQUIRE(h.io.saves.back().checkpoint.jobs.back().job_id == "owner-r001-1");
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Startup namespace recovery preserves the detached checkpoint and its acknowledgement IDs",
          "[download][recovery-controller][namespace-recovery][FR-051]") {
    auto checkpoint = recoveryAdmissionCheckpoint();
    checkpoint.jobs[0].job_id = "owner-1";
    checkpoint.receipts[0].job_ids[0] = "owner-1";
    RecoveryAdmissionHarness h{{.status = SessionLoadStatus::Missing}};
    h.load({.checkpoint = checkpoint, .status = DownloadCheckpointLoadStatus::Loaded});
    checkpoint.jobs.clear();
    checkpoint.receipts.clear();
    REQUIRE(h.controller.renewStartupNamespace());
    REQUIRE(h.service.snapshot().size() == 1);
    REQUIRE(h.service.snapshot()[0].job_id == "owner-1");
    REQUIRE(h.service.snapshot()[0].state == DownloadJobState::Interrupted);
    const auto acknowledgement = h.controller.poll(admissionInput().request_id);
    REQUIRE(acknowledgement.has_value());
    REQUIRE(acknowledgement->job_ids == std::vector<std::string>{"owner-1"});
    REQUIRE(h.io.loads.size() == 1);
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Legacy startup namespace recovery preserves its restore semantics",
          "[download][recovery-controller][namespace-recovery][FR-053]") {
    AdmissionHarness h;
    auto checkpoint = recoveredAdmission();
    checkpoint.jobs[0].job_id = "owner-1";
    checkpoint.receipts[0].job_ids[0] = "owner-1";
    REQUIRE(h.controller.start());
    h.io.loaded({.checkpoint = checkpoint, .status = DownloadCheckpointLoadStatus::Loaded});
    h.controller.tick(0);
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::RenewNamespace);
    REQUIRE(h.controller.renewStartupNamespace());
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Ready);
    REQUIRE(h.service.snapshot()[0].job_id == "owner-1");
    REQUIRE(h.service.snapshot()[0].state == DownloadJobState::Interrupted);
    REQUIRE(h.controller.recoveryReport().status == DownloadRecoveryStatus::NotRequested);
    REQUIRE(h.io.loads.size() == 1);
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Receipt conflicts require history review instead of ineffectual checkpoint retry",
          "[download][recovery-controller][namespace-recovery][FR-053]") {
    const auto state = GENERATE(DownloadJobState::Completed, DownloadJobState::Failed, DownloadJobState::Cancelled);
    auto checkpoint = recoveryAdmissionCheckpoint(state);
    if (state == DownloadJobState::Completed)
        checkpoint.jobs[0].completed_mp3 = admissionFinalPath().parent_path() / "divergent.mp3";
    RecoveryAdmissionHarness h{healthyAdmissionSession()};
    h.load({.checkpoint = checkpoint, .status = DownloadCheckpointLoadStatus::Loaded});
    REQUIRE(h.controller.recoveryReport().status == DownloadRecoveryStatus::ReceiptConflict);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::ReviewHistory);
    REQUIRE_FALSE(h.controller.retryStartup());
    REQUIRE_FALSE(h.controller.renewStartupNamespace());
    REQUIRE(h.service.snapshot().empty());
    REQUIRE(h.io.loads.size() == 1);
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Namespace recovery cannot hide a later receipt conflict or partially restore history",
          "[download][recovery-controller][namespace-recovery][FR-053]") {
    auto checkpoint = recoveryAdmissionCheckpoint(DownloadJobState::Completed);
    checkpoint.jobs[0].completed_mp3 = admissionFinalPath().parent_path() / "divergent.mp3";
    RecoveryAdmissionHarness h{healthyAdmissionSession(), "prior"};
    h.load({.checkpoint = checkpoint, .status = DownloadCheckpointLoadStatus::Loaded});
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::RenewNamespace);
    REQUIRE_FALSE(h.controller.renewStartupNamespace());
    REQUIRE(h.controller.state() == DownloadAdmissionControllerState::Blocked);
    REQUIRE(h.controller.recoveryReport().status == DownloadRecoveryStatus::ReceiptConflict);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::ReviewHistory);
    REQUIRE_FALSE(h.controller.renewStartupNamespace());
    REQUIRE_FALSE(h.controller.retryStartup());
    REQUIRE(h.service.snapshot().empty());
    const auto retained = h.service.checkpoint();
    REQUIRE(retained.has_value());
    REQUIRE(retained->receipts.empty());
    REQUIRE(h.io.loads.size() == 1);
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.execution.starts.empty());
    REQUIRE(h.importer.calls == 0);
}

TEST_CASE("Namespace recovery is unavailable before blocking while stopping or from IO callbacks",
          "[download][recovery-controller][namespace-recovery][FR-053]") {
    RecoveryAdmissionHarness h{healthyAdmissionSession("owner-1")};
    REQUIRE_FALSE(h.controller.renewStartupNamespace());
    REQUIRE(h.controller.start());
    REQUIRE_FALSE(h.controller.renewStartupNamespace());
    unsigned attempts = 0;
    h.io.on_poll = [&] {
        ++attempts;
        REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
        REQUIRE_FALSE(h.controller.renewStartupNamespace());
    };
    h.io.loaded({.status = DownloadCheckpointLoadStatus::Missing});
    h.controller.tick(0);
    REQUIRE(attempts == 1);
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::RenewNamespace);
    h.controller.shutdown();
    REQUIRE_FALSE(h.controller.renewStartupNamespace());
    REQUIRE(h.controller.startupRecoveryAction() == DownloadStartupRecoveryAction::None);
    h.io.on_poll = {};
    h.io.allow_stopped = true;
    h.controller.tick(1);
    REQUIRE(h.controller.stopped());
    REQUIRE(h.io.loads.size() == 1);
    REQUIRE(h.io.saves.empty());
    REQUIRE(h.importer.calls == 0);
}

} // namespace music_player::m0::test
