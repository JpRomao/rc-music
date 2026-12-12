#include "adapters/FileTrash.hpp"
#include "m0/application/DownloadAdmissionController.hpp"
#include "presentation/DownloadRemoval.hpp"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSemaphore>
#include <QSet>
#include <QTemporaryDir>
#include <QTest>
#include <QThread>

#include <atomic>
#include <deque>
#include <filesystem>
#include <functional>
#include <mutex>
#include <optional>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

using namespace Qt::StringLiterals;

namespace music_player::m0::test {
namespace {
std::filesystem::path song(const char* name) {
#ifdef _WIN32
    return std::filesystem::path{std::string{R"(C:\rc-music-synthetic\)"} + name};
#else
    return std::filesystem::path{std::string{"/rc-music-synthetic/"} + name};
#endif
}
QString text(const std::filesystem::path& path) { return QString::fromStdU16String(path.u16string()); }

class Execution final : public DownloadExecution {
  public:
    bool start(const std::string& id, const DownloadItem&) override {
        update = {.job_id = id};
        return true;
    }
    void cancel(std::string_view) override {}
    DownloadExecutionUpdate poll(std::string_view) override { return update; }
    DownloadExecutionUpdate update{};
};
class Importer final : public DownloadImport {
  public:
    bool accept(const std::string&, const std::filesystem::path&) override { return true; }
};
class Identity final : public DownloadRequestIdentity {
  public:
    std::string fingerprint(const DownloadRequest&) override { return std::string(64, 'a'); }
};
class Io final : public DownloadCheckpointIo {
  public:
    DownloadCheckpointIoCommand startLoad(const std::uint64_t value) override {
        id = value;
        return DownloadCheckpointIoCommand::Accepted;
    }
    DownloadCheckpointIoCommand startSave(const std::uint64_t value, const DownloadCheckpoint& checkpoint) override {
        if (std::exchange(throw_save, false))
            throw std::runtime_error{"private save failure"};
        id = value;
        saves.push_back(checkpoint);
        return DownloadCheckpointIoCommand::Accepted;
    }
    std::optional<DownloadCheckpointIoResult> poll(std::uint64_t) override {
        return std::exchange(completion, std::nullopt);
    }
    void shutdown() override {}
    bool stopped() const override { return true; }
    void saved(const DownloadCheckpointSaveStatus status = DownloadCheckpointSaveStatus::Saved) {
        completion = DownloadCheckpointIoResult{
            .operation_id = id, .operation = DownloadCheckpointOperation::Save, .save_status = status};
    }
    std::uint64_t id{0};
    bool throw_save{false};
    std::vector<DownloadCheckpoint> saves{};
    std::optional<DownloadCheckpointIoResult> completion{};
};

// The recovery worker: it answers one action at a time, when the test says so.
class Review final : public DownloadRecoveryReview {
  public:
    using Action = DownloadRecoveryReviewAction;
    using Command = DownloadRecoveryReviewCommand;
    using Outcome = DownloadRecoveryReviewOutcome;
    Command startReview(std::uint64_t, std::string_view) override { return Command::InvalidRequest; }
    bool supportsDiscardPartials() const override { return true; }
    Command startDiscardPartials(const std::uint64_t id, const std::string_view job) override {
        return begin(id, job, Action::DiscardPartials);
    }
    Command startConfirmPlannedWithoutFiles(const std::uint64_t id, const std::string_view job) override {
        return begin(id, job, Action::ConfirmPlannedWithoutFiles);
    }
    std::optional<DownloadRecoveryReviewResult> poll(const std::uint64_t id) override {
        if (throw_poll)
            throw std::runtime_error{"private poll failure"};
        if (!ready || !running || running->operation_id != id)
            return std::nullopt;
        ready = false;
        auto result = *std::exchange(running, std::nullopt);
        if (!outcomes.empty()) {
            result.outcome = outcomes.front();
            outcomes.pop_front();
        }
        return result;
    }
    void shutdown() override {}
    bool stopped() const override { return true; }

    std::vector<std::pair<std::string, Action>> calls{};
    std::deque<Outcome> outcomes{};
    std::optional<DownloadRecoveryReviewResult> running{};
    Command command{Command::Accepted};
    bool ready{false};
    bool throw_start{false};
    bool throw_poll{false};

  private:
    Command begin(const std::uint64_t id, const std::string_view job, const Action action) {
        if (throw_start)
            throw std::runtime_error{"private start failure"};
        calls.emplace_back(std::string{job}, action);
        if (command == Command::Accepted)
            running = DownloadRecoveryReviewResult{
                .operation_id = id, .job_id = std::string{job}, .outcome = Outcome::Discarded, .action = action};
        return command;
    }
};

DownloadRequest request(const char digit) {
    return {.request_id = std::string{"01234567-89ab-4cde-8fab-01234567890"} + digit,
            .items = {{.url = "https://synthetic.example/track.mp4", .title = "Synthetic"}}};
}

// Two imported songs, a failed and a cancelled download, all of one request.
struct Harness final {
    Execution execution;
    Importer importer;
    Identity identity;
    Io io;
    DownloadService service{execution, importer, "fresh", {}, &identity};
    DownloadAdmissionController controller;
    std::mutex mutex;
    QStringList offered;
    QSet<QString> stuck;
    std::atomic<Qt::HANDLE> worker{nullptr};
    std::function<void()> on_trash;
    DownloadRemoval removal;

    Review review;
    std::uint64_t operation{0};
    bool release_allowed{true};
    int worker_failures{0};

    // A full history cannot archive another request: the importer still names every released job.
    // An interrupted harness adds two downloads the app stopped in the middle, in a request of their own.
    explicit Harness(std::filesystem::path second = song("second.mp3"), const bool full = false,
                     const bool interrupted = false)
        : controller(service, io, session(second)), removal(controller, service, [this](const QString& path) {
              worker = QThread::currentThreadId();
              if (on_trash)
                  on_trash();
              const std::scoped_lock lock{mutex};
              offered.push_back(path);
              return !stuck.contains(path);
          }) {
        const std::vector<std::string> ids{"old-1", "old-2", "old-3", "old-4"};
        DownloadCheckpoint history{
            .receipts = {{.request_id = request('1').request_id,
                          .fingerprint = std::string(64, 'a'),
                          .job_ids = ids,
                          .retained_request_bytes = 256}},
            .jobs = {
                {.job_id = ids[0],
                 .title = "First",
                 .state = DownloadJobState::Imported,
                 .completed_mp3 = song("first.mp3")},
                {.job_id = ids[1], .title = "Second", .state = DownloadJobState::Imported, .completed_mp3 = second},
                {.job_id = ids[2],
                 .title = "Third",
                 .state = DownloadJobState::Failed,
                 .error = DownloadFailure::Network},
                {.job_id = ids[3], .title = "Fourth", .state = DownloadJobState::Cancelled}}};
        if (interrupted) {
            history.receipts.push_back({.request_id = request('5').request_id,
                                        .fingerprint = std::string(64, 'a'),
                                        .job_ids = {"stop-1", "stop-2"},
                                        .retained_request_bytes = 128});
            history.jobs.push_back({.job_id = "stop-1",
                                    .title = "Stopped",
                                    .state = DownloadJobState::Interrupted,
                                    .error = DownloadFailure::Unavailable});
            history.jobs.push_back({.job_id = "stop-2",
                                    .title = "Planned",
                                    .state = DownloadJobState::Interrupted,
                                    .error = DownloadFailure::Unavailable});
        }
        for (std::size_t index = 0; full && index < download_checkpoint_max_archived_receipts; ++index)
            history.archived_receipts.push_back(
                {.request_id = u"11111111-89ab-4cde-8fab-%1"_s.arg(index, 12, 10, QLatin1Char{'0'}).toStdString(),
                 .fingerprint = std::string(64, 'a'),
                 .job_ids = {"older-" + std::to_string(index)}});
        for (std::size_t index = 0; full && index < download_checkpoint_max_released_job_ids; ++index)
            history.released_job_ids.push_back("oldest-" + std::to_string(index));
        const bool started = controller.start();
        Q_ASSERT(started);
        static_cast<void>(started);
        io.completion = DownloadCheckpointIoResult{
            .operation_id = io.id,
            .operation = DownloadCheckpointOperation::Load,
            .load = {.checkpoint = std::move(history), .status = DownloadCheckpointLoadStatus::Loaded}};
        controller.tick(0);
        removal.setRelease({.review = &review,
                            .next_id = [this] { return ++operation; },
                            .allowed = [this] { return release_allowed; },
                            .failed = [this] { ++worker_failures; }});
    }
    static SessionLoadResult session(const std::filesystem::path& second) {
        return {.snapshot = {.download_import_receipts = {{.job_id = "old-1", .source_path = song("first.mp3")},
                                                          {.job_id = "old-2", .source_path = second}}},
                .status = SessionLoadStatus::Loaded};
    }
    QStringList step() {
        controller.tick(0);
        return removal.poll();
    }
    // Steps until the worker is done: the files are announced only once.
    QStringList trashed() {
        QStringList result;
        static_cast<void>(QTest::qWaitFor([&] { return !(result = step()).isEmpty(); }));
        return result;
    }
    QStringList rows() const {
        QStringList result;
        for (const auto& job : service.snapshot())
            result.push_back(QString::fromStdString(job.job_id));
        return result;
    }
};
} // namespace

class DownloadRemovalTests final : public QObject {
    Q_OBJECT

  private slots:
    void anInterruptedDownloadClosesItsRecoveryBeforeLeaving() {
        Harness h{song("second.mp3"), false, true};
        QCOMPARE(h.rows().size(), 6);
        QVERIFY(h.removal.start({u"stop-1"_s, u"old-3"_s}, false, {}));
        QVERIFY(h.removal.busy());
        // Only the interrupted one goes to the worker, and the history waits for it.
        QCOMPARE(h.review.calls.size(), std::size_t{1});
        QCOMPARE(h.review.calls[0].first, std::string{"stop-1"});
        QCOMPARE(h.review.calls[0].second, DownloadRecoveryReviewAction::DiscardPartials);
        QVERIFY(h.step().isEmpty());
        QVERIFY(h.io.saves.empty());
        QCOMPARE(h.rows().size(), 6);
        h.review.ready = true;
        h.step();
        QCOMPARE(h.review.calls.size(), std::size_t{1});
        QCOMPARE(h.io.saves.size(), std::size_t{1});
        h.io.saved();
        h.step();
        QVERIFY(!h.removal.busy());
        QCOMPARE(h.rows(), (QStringList{u"old-1"_s, u"old-2"_s, u"old-4"_s, u"stop-2"_s}));
        QCOMPARE(h.removal.text(), u"2 downloads removidos da lista."_s);
        QVERIFY(!h.removal.problem());
    }

    void aDownloadThatNeverHadFilesHasItsRecordClosedInstead() {
        Harness h{song("second.mp3"), false, true};
        h.review.outcomes = {DownloadRecoveryReviewOutcome::Unverified, DownloadRecoveryReviewOutcome::Discarded};
        QVERIFY(h.removal.start({u"stop-2"_s}, false, {}));
        h.review.ready = true;
        h.step();
        QCOMPARE(h.review.calls.size(), std::size_t{2});
        QCOMPARE(h.review.calls[1].first, std::string{"stop-2"});
        QCOMPARE(h.review.calls[1].second, DownloadRecoveryReviewAction::ConfirmPlannedWithoutFiles);
        QVERIFY(h.io.saves.empty());
        h.review.ready = true;
        h.step();
        h.io.saved();
        h.step();
        QVERIFY(!h.rows().contains(u"stop-2"_s));
        QCOMPARE(h.removal.text(), u"1 download removido da lista."_s);
    }

    void aDownloadWithoutAnyRecordLeavesOnlyTheList() {
        Harness h{song("second.mp3"), false, true};
        // Nothing to discard and nothing planned: no file is touched, and the row goes.
        h.review.outcomes = {DownloadRecoveryReviewOutcome::Unverified, DownloadRecoveryReviewOutcome::Unverified};
        QVERIFY(h.removal.start({u"stop-1"_s, u"stop-2"_s}, false, {}));
        for (int round = 0; round < 2; ++round) {
            h.review.ready = true;
            h.step();
        }
        QCOMPARE(h.review.calls.size(), std::size_t{3});
        QCOMPARE(h.review.calls[2].first, std::string{"stop-2"});
        QCOMPARE(h.review.calls[2].second, DownloadRecoveryReviewAction::DiscardPartials);
        h.review.ready = true;
        h.step();
        h.io.saved();
        h.step();
        QVERIFY(!h.rows().contains(u"stop-1"_s));
        QVERIFY(!h.rows().contains(u"stop-2"_s));
    }

    void aRecoveryThatCannotBeClosedStillLetsTheRowGo() {
        // Not allowed now, a busy worker, a worker that throws, and a conflict it found.
        for (int which = 0; which < 4; ++which) {
            Harness h{song("second.mp3"), false, true};
            if (which == 0)
                h.release_allowed = false;
            else if (which == 1)
                h.review.command = DownloadRecoveryReviewCommand::Busy;
            else if (which == 2)
                h.review.throw_start = true;
            else
                h.review.outcomes = {DownloadRecoveryReviewOutcome::Conflict};
            QVERIFY(h.removal.start({u"stop-1"_s}, false, {}));
            if (which == 3) {
                h.review.ready = true;
                h.step();
            }
            QCOMPARE(h.io.saves.size(), std::size_t{1});
            h.io.saved();
            h.step();
            QVERIFY2(!h.rows().contains(u"stop-1"_s), qPrintable(QString::number(which)));
            // A worker that throws may still hold the operation: the page is told.
            QCOMPARE(h.worker_failures, which == 2 ? 1 : 0);
            QCOMPARE(h.review.calls.size(), which == 0 || which == 2 ? std::size_t{0} : std::size_t{1});
        }
    }

    void aWorkerThatFailsToAnswerStillLetsTheRowGo() {
        Harness h{song("second.mp3"), false, true};
        QVERIFY(h.removal.start({u"stop-1"_s, u"stop-2"_s}, false, {}));
        h.review.throw_poll = true;
        h.step();
        // The other one is not handed to a worker that failed.
        QCOMPARE(h.review.calls.size(), std::size_t{1});
        QCOMPARE(h.worker_failures, 1);
        QCOMPARE(h.io.saves.size(), std::size_t{1});
        h.io.saved();
        h.step();
        QVERIFY(!h.rows().contains(u"stop-1"_s));
        QVERIFY(!h.rows().contains(u"stop-2"_s));
    }

    void takesDownloadsOffTheListAndLeavesTheirFiles() {
        Harness h;
        QCOMPARE(h.rows().size(), 4);
        QVERIFY(h.removal.start({u"old-1"_s, u"old-3"_s}, false, {}));
        QVERIFY(h.removal.busy());
        QCOMPARE(h.rows().size(), 4);
        QVERIFY(!h.removal.start({u"old-2"_s}, false, {}));
        h.io.saved();
        QVERIFY(h.step().isEmpty());
        QVERIFY(!h.removal.busy());
        QCOMPARE(h.rows(), (QStringList{u"old-2"_s, u"old-4"_s}));
        QCOMPARE(h.removal.text(), u"2 downloads removidos da lista."_s);
        QVERIFY(!h.removal.problem());
        QVERIFY(h.offered.isEmpty());

        QVERIFY(h.removal.start({u"old-4"_s}, false, {}));
        QVERIFY(h.removal.text().isEmpty());
        h.io.saved();
        h.step();
        QCOMPARE(h.removal.text(), u"1 download removido da lista."_s);
        h.removal.dismiss();
        QVERIFY(h.removal.text().isEmpty());
    }

    void refusesAnythingThatIsNotSettled() {
        Harness h;
        QCOMPARE(h.controller.begin(request('2')).state, DownloadAdmissionState::Pending);
        h.io.saved();
        h.step();
        for (const auto& ids : {QStringList{}, QStringList{u"unknown"_s}, QStringList{u"old-1"_s, u"fresh-1"_s},
                                QStringList{u"old-1"_s, u""_s}}) {
            QVERIFY(!h.removal.start(ids, true, {}));
            QVERIFY(!h.removal.busy());
            QVERIFY(h.removal.problem());
            QCOMPARE(h.removal.text(), u"Não foi possível remover agora. A lista continua como estava."_s);
        }
        QVERIFY(h.offered.isEmpty());
        QCOMPARE(h.rows().size(), 5);
    }

    void trashesTheFilesOffTheInterfaceThreadBeforeTheHistory() {
        Harness h;
        QSemaphore hold;
        h.on_trash = [&hold] { hold.acquire(); };
        QVERIFY(h.removal.start({u"old-1"_s, u"old-2"_s, u"old-3"_s}, true, {}));
        QVERIFY(h.step().isEmpty());
        QVERIFY(h.removal.busy());
        QVERIFY(h.io.saves.empty());
        hold.release(2);
        const auto trashed = h.trashed();
        QCOMPARE(trashed, (QStringList{text(song("first.mp3")), text(song("second.mp3"))}));
        QCOMPARE(h.offered, trashed);
        QVERIFY(h.worker != QThread::currentThreadId());
        QCOMPARE(h.io.saves.size(), std::size_t{1});
        QCOMPARE(h.rows().size(), 4);
        h.io.saved();
        QVERIFY(h.step().isEmpty());
        QCOMPARE(h.rows(), (QStringList{u"old-4"_s}));
        QCOMPARE(h.removal.text(), u"3 downloads removidos da lista. Os arquivos estão na Lixeira."_s);
        QVERIFY(!h.removal.problem());
    }

    void aFileThatStaysKeepsItsItem() {
        Harness h;
        h.stuck = {text(song("second.mp3"))};
        QVERIFY(h.removal.start({u"old-1"_s, u"old-2"_s}, true, {}));
        const auto trashed = h.trashed();
        QCOMPARE(trashed, (QStringList{text(song("first.mp3"))}));
        h.io.saved();
        h.step();
        QCOMPARE(h.rows(), (QStringList{u"old-2"_s, u"old-3"_s, u"old-4"_s}));
        QVERIFY(h.removal.problem());
        QCOMPARE(h.removal.text(), u"1 download removido da lista. O arquivo está na Lixeira. 1 arquivo não pôde ir "
                                   u"para a Lixeira e continua na lista."_s);

        h.stuck.insert(text(song("first.mp3")));
        QVERIFY(h.removal.start({u"old-2"_s}, true, {}));
        QTRY_VERIFY((h.step(), !h.removal.busy()));
        QCOMPARE(h.removal.text(), u"1 arquivo não pôde ir para a Lixeira e continua na lista."_s);
        QCOMPARE(h.io.saves.size(), std::size_t{1});
    }

    void theCurrentSongIsNeverTrashed() {
        Harness h;
        auto current = text(song("second.mp3")).toUpper();
        const std::filesystem::path other_spelling{current.toStdU16String()};
        const auto files = h.removal.files({u"old-1"_s, u"old-2"_s, u"old-3"_s}, other_spelling);
        QCOMPARE(files.count, 1);
        QCOMPARE(files.kept, QStringList{u"old-2"_s});
        QCOMPARE(h.removal.files({u"old-2"_s}, std::filesystem::path{other_spelling.generic_u16string()}).count, 0);
        QVERIFY(h.removal.start({u"old-1"_s, u"old-2"_s}, true, other_spelling));
        QVERIFY(!h.trashed().isEmpty());
        h.io.saved();
        h.step();
        QCOMPARE(h.offered, (QStringList{text(song("first.mp3"))}));
        QVERIFY(h.rows().contains(u"old-2"_s));
        QVERIFY(h.removal.problem());
        QCOMPARE(h.removal.text(), u"1 download removido da lista. O arquivo está na Lixeira. A música aberta no "
                                   u"player não foi apagada e continua na lista."_s);

        QVERIFY(h.removal.start({u"old-2"_s}, true, other_spelling));
        QVERIFY(!h.removal.busy());
        QCOMPARE(h.removal.text(), u"A música aberta no player não foi apagada e continua na lista."_s);
        // Taking it off the list alone is always possible.
        QVERIFY(h.removal.start({u"old-2"_s}, false, other_spelling));
        QVERIFY(h.removal.busy());
    }

    // The person was told that the song stays; the player may be on another one by the time they confirm.
    void aSongThatWasOpenWhenAskedIsNotTrashed() {
        Harness h;
        const QStringList ids{u"old-1"_s, u"old-2"_s};
        const auto kept = h.removal.files(ids, song("second.mp3")).kept;
        QCOMPARE(kept, QStringList{u"old-2"_s});
        QVERIFY(h.removal.start(ids, true, {}, kept));
        QVERIFY(!h.trashed().isEmpty());
        QCOMPARE(h.offered, (QStringList{text(song("first.mp3"))}));
        h.io.saved();
        h.step();
        QVERIFY(h.rows().contains(u"old-2"_s));
        QVERIFY(h.removal.problem());
        // Both songs can be the one that stays.
        QVERIFY(h.removal.start({u"old-2"_s}, true, song("second.mp3"), {u"old-1"_s}));
        QVERIFY(!h.removal.busy());
        QCOMPARE(h.offered.size(), 1);
    }

    void noFileLeavesForAListThatCannotChange() {
        Harness h{song("second.mp3"), true};
        QCOMPARE(h.rows().size(), 4);
        QVERIFY(h.removal.start({u"old-1"_s}, true, {}));
        QVERIFY(!h.trashed().isEmpty());
        h.io.saved();
        h.step();
        QVERIFY(!h.removal.start({u"old-2"_s, u"old-3"_s, u"old-4"_s}, true, {}));
        QVERIFY(!h.removal.busy());
        QCOMPARE(h.offered.size(), 1);
        QCOMPARE(h.removal.text(), u"Não foi possível remover agora. A lista continua como estava."_s);

        Harness uncertain;
        uncertain.io.throw_save = true;
        QVERIFY(uncertain.removal.start({u"old-3"_s}, false, {}));
        QVERIFY(uncertain.removal.problem());
        QVERIFY(!uncertain.removal.start({u"old-1"_s}, true, {}));
        QVERIFY(uncertain.offered.isEmpty());
    }

    // A file deleted outside the app frees its name for a later download.
    void aFileThatBelongsToAnotherItemStays() {
        Harness h{song("first.mp3")};
        QCOMPARE(h.removal.files({u"old-1"_s}, {}).count, 0);
        QCOMPARE(h.removal.files({u"old-1"_s, u"old-2"_s}, {}).count, 1);
        QVERIFY(h.removal.start({u"old-1"_s}, true, {}));
        h.io.saved();
        h.step();
        QVERIFY(h.offered.isEmpty());
        QVERIFY(!h.rows().contains(u"old-1"_s));
        QCOMPARE(h.removal.text(), u"1 download removido da lista."_s);
    }

    void waitsForARequestThatIsBeingSaved() {
        Harness h;
        QCOMPARE(h.controller.begin(request('2')).state, DownloadAdmissionState::Pending);
        QVERIFY(h.removal.start({u"old-1"_s}, false, {}));
        h.step();
        QVERIFY(h.removal.busy());
        QCOMPARE(h.io.saves.size(), std::size_t{1});
        h.io.saved();
        h.step();
        QCOMPARE(h.io.saves.size(), std::size_t{2});
        h.io.saved();
        h.step();
        QVERIFY(!h.removal.busy());
        QVERIFY(!h.rows().contains(u"old-1"_s));
    }

    void aListThatCannotBeSavedKeepsItsItems() {
        const auto failed = DownloadCheckpointSaveStatus::Failed;
        Harness h;
        QVERIFY(h.removal.start({u"old-3"_s}, false, {}));
        h.io.saved(failed);
        h.step();
        QVERIFY(!h.removal.busy());
        QVERIFY(h.removal.problem());
        QCOMPARE(h.removal.text(), u"Não foi possível remover agora. A lista continua como estava."_s);
        QCOMPARE(h.rows().size(), 4);

        QVERIFY(h.removal.start({u"old-1"_s}, true, {}));
        QVERIFY(!h.trashed().isEmpty());
        h.io.saved(failed);
        h.step();
        QCOMPARE(h.removal.text(), u"O arquivo foi para a Lixeira, mas não foi possível atualizar a lista. Remova o "
                                   u"item de novo."_s);
        QCOMPARE(h.rows().size(), 4);
        h.controller.shutdown();
        QVERIFY(!h.removal.start({u"old-1"_s}, false, {}));
    }

    void aTrashThatThrowsKeepsTheItem() {
        Harness h;
        h.on_trash = [] { throw std::runtime_error{"private trash failure"}; };
        QVERIFY(h.removal.start({u"old-1"_s}, true, {}));
        QTRY_VERIFY((h.step(), !h.removal.busy()));
        QVERIFY(h.removal.problem());
        QCOMPARE(h.rows().size(), 4);
    }

    // Uses the Recycle Bin of this computer with a file made here, and takes
    // that same file out of it at the end.
    void theRecycleBinReceivesTheFileOffTheInterfaceThread() {
        QTemporaryDir directory;
        QVERIFY(directory.isValid());
        const auto path = directory.filePath(u"RC Music lixeira ☕.mp3"_s);
        {
            QFile file{path};
            QVERIFY(file.open(QIODevice::WriteOnly));
            QCOMPARE(file.write("synthetic"), qint64{9});
        }
        bool moved{};
        QString kept;
        const std::unique_ptr<QThread> thread{QThread::create([&] { moved = moveFileToTrash(path, &kept); })};
        thread->start();
        QVERIFY(thread->wait(30'000));
        if (!moved)
            QSKIP("This drive has no Recycle Bin");
        QVERIFY(!QFileInfo::exists(path));
        QVERIFY2(QFileInfo::exists(kept), qPrintable(kept));
        QFile trashed{kept};
        QVERIFY(trashed.open(QIODevice::ReadOnly));
        QCOMPARE(trashed.readAll(), QByteArray{"synthetic"});
        trashed.close();
        QVERIFY(QFile::remove(kept));
#ifdef _WIN32
        const QFileInfo entry{kept};
        QVERIFY(entry.fileName().startsWith(u"$R"_s));
        QVERIFY(QFile::remove(entry.dir().filePath(u"$I"_s + entry.fileName().sliced(2))));
#endif
        // Gone already: nothing is left to do.
        QVERIFY(moveFileToTrash(path));
        QVERIFY(!moveFileToTrash(directory.path()));
        QVERIFY(QFileInfo::exists(directory.path()));
    }
};
} // namespace music_player::m0::test

QTEST_GUILESS_MAIN(music_player::m0::test::DownloadRemovalTests)
#include "DownloadRemovalTests.moc"
