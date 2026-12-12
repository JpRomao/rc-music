#include "adapters/DownloadJobsModel.hpp"
#include "m0/domain/SessionSnapshot.hpp"

#include <QAbstractItemModelTester>
#include <QPersistentModelIndex>
#include <QSignalSpy>
#include <QTest>

#include <filesystem>
#include <optional>
#include <span>
#include <vector>

using namespace music_player::m0;

namespace {

const std::string request_id = "01234567-89ab-4cde-8fab-0123456789ab";
const std::string other_request_id = "01234567-89ab-4cde-8fab-0123456789ac";

class Execution final : public DownloadExecution {
  public:
    int starts{0};
    int polls{0};
    int cancellations{0};
    std::string active_id{};
    std::string cancelled_id{};
    DownloadExecutionUpdate update{};

    bool start(const std::string& job_id, const DownloadItem&) override {
        ++starts;
        active_id = job_id;
        update.job_id = job_id;
        return true;
    }
    void cancel(std::string_view job_id) override {
        ++cancellations;
        cancelled_id = job_id;
    }
    DownloadExecutionUpdate poll(std::string_view) override {
        ++polls;
        return update;
    }
};

class Importer final : public DownloadImport {
  public:
    int calls{0};
    int polls{0};
    bool accepted{true};
    std::string last_id{};
    std::filesystem::path last_path{};
    bool pending{false};
    DownloadImportState polled{DownloadImportState::Pending};

    bool accept(const std::string& job_id, const std::filesystem::path& path) override {
        ++calls;
        last_id = job_id;
        last_path = path;
        return accepted;
    }
    DownloadImportState begin(const std::string& job_id, const std::filesystem::path& path) override {
        if (!pending)
            return DownloadImport::begin(job_id, path);
        static_cast<void>(accept(job_id, path));
        return DownloadImportState::Pending;
    }
    DownloadImportState pollImport(std::string_view) override {
        ++polls;
        return polled;
    }
};

DownloadRequest request(std::string id = request_id, std::string title = "Audio") {
    return {.request_id = std::move(id),
            .items = {{.url = "https://media.example.test/music.mp3?secret=private-token",
                       .title = std::move(title),
                       .kind = DownloadMediaKind::Audio}}};
}
class ReviewIdentity final : public DownloadRequestIdentity {
  public:
    std::string fingerprint(const DownloadRequest&) override { return std::string(64, 'a'); }
};

QVariant value(const DownloadJobsModel& model, int role, int row = 0) { return model.data(model.index(row, 0), role); }

std::filesystem::path finalPath() { return std::filesystem::path(L"C:\\RC Music synthetic downloads\\Música.mp3"); }

struct RecoveryModelHarness final {
    ReviewIdentity identity;
    Execution execution;
    Importer importer;
    DownloadService service{execution, importer, "fresh", {}, &identity};
    bool restored = service.restore(
        {.receipts = {{.request_id = request_id,
                       .fingerprint = std::string(64, 'a'),
                       .job_ids = {"previous-1", "previous-2"},
                       .retained_request_bytes = 128}},
         .jobs = {{.job_id = "previous-1", .title = "First"}, {.job_id = "previous-2", .title = "Second"}}});
    DownloadJobsModel model{service};
    bool reviewed(const QString& id, DownloadRecoveryReviewOutcome outcome) {
        model.setReviewAvailable(true);
        return model.beginReview(id) && model.finishReview(id, outcome);
    }
};

} // namespace

class DownloadJobsModelTests final : public QObject {
    Q_OBJECT

  private slots:
    void queuedInformationDoesNotMislabelAnUnstartedLiveJobAsRestoredHistory() {
        Execution execution;
        Importer importer;
        DownloadService service{execution, importer, "queued"};
        QVERIFY(service.submit(request()).error == DownloadSubmissionError::None);
        DownloadJobsModel model{service};
        const auto text = model.downloadInformation(QStringLiteral("queued-1"));
        QVERIFY(text.contains("ainda não iniciada"));
        QVERIFY(!text.contains("histórico sem fase"));
        QCOMPARE(execution.starts, 0);
    }
    void informationOmitsFreeFormTitlesAndCompletedPathsWithoutLosingState() {
        const QStringList titles{QStringLiteral("Music\nAuthorization: Bearer TITLE_CANARY"),
                                 QStringLiteral("access_token=TITLE_CANARY"),
                                 QStringLiteral("refresh_token=TITLE_CANARY"),
                                 QStringLiteral("api_key=TITLE_CANARY"),
                                 QStringLiteral("client_secret: TITLE_CANARY"),
                                 QStringLiteral("AccessToken=TITLE_CANARY"),
                                 QStringLiteral("https://private.invalid/TITLE_CANARY?token=private"),
                                 QStringLiteral("C:/private/TITLE_CANARY.mp3"),
                                 QStringLiteral("Music\u202eTITLE_CANARY"),
                                 QStringLiteral("X-Auth: TITLE_CANARY"),
                                 QStringLiteral("JWT eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.TITLE_CANARY")};
        for (const auto& title : titles) {
            Execution execution;
            Importer importer;
            DownloadService service{execution, importer, "private"};
            QVERIFY(service.submit(request(request_id, title.toStdString())).error == DownloadSubmissionError::None);
            service.tick(0);
            execution.update = {.job_id = "private-1",
                                .state = DownloadExecutionState::Published,
                                .phase = DownloadPhase::Publishing,
                                .published_mp3 = finalPath()};
            service.tick(1);
            DownloadJobsModel model{service};
            const auto text = model.downloadInformation(QStringLiteral("private-1"));
            QVERIFY(text.contains("completed"));
            QVERIFY(text.contains("publishing"));
            QCOMPARE(value(model, DownloadJobsModel::TitleRole).toString(), title);
            QVERIFY(!text.contains("Título:"));
            QVERIFY(!text.contains("TITLE_CANARY"));
            QVERIFY(!text.contains(QString::fromStdWString(finalPath().wstring())));
            QVERIFY(!text.contains("C:"));
            QVERIFY(!text.contains("https:"));
            QVERIFY(model.downloadInformation(QStringLiteral("PRIVATE-1")).isEmpty());
        }
    }
    void downloadInformationWhitelistsExactPhaseCountersAndOmitsOptionalSecrets() {
        ReviewIdentity identity;
        Execution execution;
        Importer importer;
        DownloadService service{execution, importer, "information", {}, &identity};
        auto selected = request();
        selected.items[0] = {.url = "https://www.youtube.com/watch?v=AAAAAAAAAAA",
                             .title = "<b>Literal music title</b>",
                             .kind = DownloadMediaKind::Audio,
                             .youtube = YoutubeAudioItem{.video_id = "AAAAAAAAAAA",
                                                         .title = "<b>Literal music title</b>",
                                                         .artist = "Bearer ARTIST_CANARY",
                                                         .lyrics_page = "https://private.invalid/LYRICS_CANARY",
                                                         .file_name = "C:/private/PATH_CANARY.mp3"}};
        QVERIFY(service.submit(selected).error == DownloadSubmissionError::None);
        service.tick(0);
        execution.update = {.job_id = "information-1",
                            .state = DownloadExecutionState::Failed,
                            .phase = DownloadPhase::Converting,
                            .completed_units = 9007199254740993ULL,
                            .total_units = 18446744073709551615ULL,
                            .error = DownloadFailure::NoAudio};
        service.tick(1);
        DownloadJobsModel model{service};
        const auto role = model.roleNames().key("downloadInformation", -1);
        const auto information = value(model, role).toString();
        QVERIFY2(information.contains("information-1"), "Each history row needs whitelisted selectable information");
        QCOMPARE(value(model, DownloadJobsModel::TitleRole).toString(), QStringLiteral("<b>Literal music title</b>"));
        QVERIFY(!information.contains("Literal music title"));
        QVERIFY(information.contains("failed"));
        QVERIFY(information.contains("no-audio"));
        QVERIFY(information.contains("converting"));
        QVERIFY(information.contains("9007199254740993"));
        QVERIFY(information.contains("18446744073709551615"));
        QVERIFY(!information.contains("CANARY"));
        QVERIFY(!information.contains("https:"));
        QVERIFY(!information.contains("C:/"));
        QVERIFY(!information.contains("AAAAAAAAAAA"));
        QVERIFY(information.contains(QStringLiteral("Recuperação:")));
        QVERIFY(information.contains(QStringLiteral("Nova tentativa:")));
    }
    void recoveredImportNeedsHeldProofAndPreparationCannotBeReleasedOrDuplicated() {
        RecoveryModelHarness h;
        QVERIFY(h.restored);
        const auto id = QStringLiteral("previous-1");
        h.model.setValidationAvailable(true);
        h.model.setRecoveredImportAvailable(true);
        QVERIFY(!value(h.model, DownloadJobsModel::CanImportRecoveredRole).toBool());
        QVERIFY(!h.model.beginRecoveredImportPreparation(id));
        QVERIFY(h.reviewed(id, DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
        QVERIFY(h.model.beginValidation(id));
        QVERIFY(!h.model.beginRecoveredImportPreparation(id));
        QVERIFY(h.model.finishValidation(id, DownloadRecoveryValidationOutcome::Validated));
        QVERIFY(value(h.model, DownloadJobsModel::CanImportRecoveredRole).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanImportRecoveredRole, 1).toBool());
        QVERIFY(!h.model.beginRecoveredImportPreparation(QStringLiteral("previous-2")));
        QVERIFY(h.model.beginRecoveredImportPreparation(id));
        QVERIFY(value(h.model, DownloadJobsModel::ValidationBusyRole).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanReleaseValidationRole).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanImportRecoveredRole).toBool());
        QVERIFY(!h.model.beginValidationRelease(id));
        QVERIFY(!h.model.beginRecoveredImportPreparation(id));
        QVERIFY(!h.model.beginRecoveredImportHandoff(QStringLiteral("previous-2")));
        QVERIFY(h.model.beginRecoveredImportHandoff(id));
        QVERIFY(!h.model.beginRecoveredImportHandoff(id));
        QVERIFY(h.model.finishRecoveredImport(id, DownloadImportState::Pending));
        QVERIFY(value(h.model, DownloadJobsModel::ValidationBusyRole).toBool());
        QVERIFY(value(h.model, DownloadJobsModel::ValidationTextRole)
                    .toString()
                    .contains(QStringLiteral("Adicionando à fila")));
        QVERIFY(!h.model.beginValidationRelease(id));
        QCOMPARE(h.service.snapshot()[0].state, DownloadJobState::Interrupted);
        QCOMPARE(h.importer.calls, 0);
        QCOMPARE(h.execution.starts, 0);
    }
    void recoveredImportFailureRetainsProofForExplicitRetryAndSavedWaitsForNativeRelease() {
        RecoveryModelHarness h;
        QVERIFY(h.restored);
        const auto id = QStringLiteral("previous-1");
        h.model.setValidationAvailable(true);
        QVERIFY(h.reviewed(id, DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
        QVERIFY(h.model.beginValidation(id));
        QVERIFY(h.model.finishValidation(id, DownloadRecoveryValidationOutcome::Validated));
        QVERIFY(!value(h.model, DownloadJobsModel::CanImportRecoveredRole).toBool());
        h.model.setRecoveredImportAvailable(true);
        QVERIFY(h.model.beginRecoveredImportPreparation(id));
        QVERIFY(h.model.beginRecoveredImportHandoff(id));
        QVERIFY(h.model.finishRecoveredImport(id, DownloadImportState::Failed));
        QVERIFY(value(h.model, DownloadJobsModel::CanReleaseValidationRole).toBool());
        QVERIFY(value(h.model, DownloadJobsModel::CanImportRecoveredRole).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::ValidationTextRole)
                     .toString()
                     .contains(QString::fromStdWString(finalPath().wstring())));
        QVERIFY(h.model.beginRecoveredImportPreparation(id));
        QVERIFY(h.model.beginRecoveredImportHandoff(id));
        QVERIFY(!h.model.finishRecoveredImport(QStringLiteral("previous-2"), DownloadImportState::Committed));
        QVERIFY(h.model.finishRecoveredImport(id, DownloadImportState::Committed));
        QVERIFY(value(h.model, DownloadJobsModel::ValidationBusyRole).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanReleaseValidationRole).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanImportRecoveredRole).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanReviewFilesRole).toBool());
        QVERIFY(h.model.finishValidation(id, DownloadRecoveryValidationOutcome::Released));
        QVERIFY(value(h.model, DownloadJobsModel::CanReviewFilesRole).toBool());
        QCOMPARE(h.importer.calls, 0);
    }
    void recoveredImportCapabilityAndApprovalAreRevokedBeforeNotifications() {
        RecoveryModelHarness h;
        QVERIFY(h.restored);
        const auto id = QStringLiteral("previous-1");
        h.model.setValidationAvailable(true);
        h.model.setRecoveredImportAvailable(true);
        QVERIFY(h.reviewed(id, DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
        QVERIFY(h.model.beginValidation(id));
        QVERIFY(h.model.finishValidation(id, DownloadRecoveryValidationOutcome::Validated));
        h.model.setRecoveredImportAvailable(false);
        QVERIFY(!h.model.beginRecoveredImportPreparation(id));
        h.model.setRecoveredImportAvailable(true);
        bool observed = false;
        connect(&h.model, &QAbstractItemModel::dataChanged, &h.model, [&] {
            observed = true;
            QVERIFY(!value(h.model, DownloadJobsModel::CanImportRecoveredRole).toBool());
            QVERIFY(!h.model.beginRecoveredImportPreparation(id));
        });
        h.model.setValidationUnavailable();
        QVERIFY(observed);
        QVERIFY(!h.model.finishRecoveredImport(id, DownloadImportState::Committed));
    }
    void validationRequiresAvailableCurrentFinalAssessmentAndExactInterruptedIdentity() {
        RecoveryModelHarness h;
        QVERIFY(h.restored);
        QVERIFY(!value(h.model, DownloadJobsModel::CanValidateMediaRole).toBool());
        QVERIFY(!h.model.beginValidation(QStringLiteral("previous-1")));
        h.model.setValidationAvailable(true);
        QVERIFY(!h.model.beginValidation(QStringLiteral("previous-1")));
        QVERIFY(h.reviewed(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::OwnedPartial));
        QVERIFY(!value(h.model, DownloadJobsModel::CanValidateMediaRole).toBool());
        QVERIFY(h.reviewed(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
        QVERIFY(value(h.model, DownloadJobsModel::CanValidateMediaRole).toBool());
        QVERIFY(!h.model.beginValidation(QStringLiteral("PREVIOUS-1")));
        QVERIFY(!h.model.beginValidation(QStringLiteral("unknown")));
        h.model.setValidationAvailable(false);
        QVERIFY(!h.model.beginValidation(QStringLiteral("previous-1")));
        h.model.setValidationAvailable(true);
        QVERIFY(h.model.beginValidation(QStringLiteral("previous-1")));
        QVERIFY(value(h.model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
        QCOMPARE(h.service.snapshot()[0].state, DownloadJobState::Interrupted);
        QCOMPARE(h.execution.starts, 0);
        QCOMPARE(h.importer.calls, 0);
    }
    void validationHoldsTheGlobalSlotUntilMatchingReleaseAndNeverImports() {
        RecoveryModelHarness h;
        QVERIFY(h.restored);
        QAbstractItemModelTester tester(&h.model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        QVERIFY(h.reviewed(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
        QVERIFY(h.reviewed(QStringLiteral("previous-2"), DownloadRecoveryReviewOutcome::OwnedPartial));
        h.model.setDiscardSupported(true);
        h.model.setValidationAvailable(true);
        const auto before = h.service.snapshot();
        QVERIFY(value(h.model, DownloadJobsModel::CanDiscardPartialsRole, 1).toBool());
        QVERIFY(h.model.beginValidation(QStringLiteral("previous-1")));
        QVERIFY(value(h.model, DownloadJobsModel::ValidationBusyRole).toBool());
        QVERIFY(value(h.model, DownloadJobsModel::CanReleaseValidationRole).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanReleaseValidationRole, 1).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanReviewFilesRole, 1).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanDiscardPartialsRole, 1).toBool());
        QVERIFY(!h.model.beginReview(QStringLiteral("previous-2")));
        QVERIFY(!h.model.beginValidation(QStringLiteral("previous-1")));
        QVERIFY(!h.model.finishValidation(QStringLiteral("previous-2"), DownloadRecoveryValidationOutcome::Validated));
        QVERIFY(h.model.finishValidation(QStringLiteral("previous-1"), DownloadRecoveryValidationOutcome::Validated));
        QVERIFY(!value(h.model, DownloadJobsModel::ValidationBusyRole).toBool());
        QVERIFY(value(h.model, DownloadJobsModel::CanReleaseValidationRole).toBool());
        const auto text = value(h.model, DownloadJobsModel::ValidationTextRole).toString();
        QVERIFY(text.contains(QStringLiteral("MP3 validado")));
        QVERIFY(text.contains(QStringLiteral("ainda fora da fila")));
        QVERIFY(value(h.model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
        QVERIFY(!h.model.beginReview(QStringLiteral("previous-1")));
        QVERIFY(!h.model.beginValidationRelease(QStringLiteral("previous-2")));
        QVERIFY(h.model.beginValidationRelease(QStringLiteral("previous-1")));
        QVERIFY(value(h.model, DownloadJobsModel::ValidationBusyRole).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanReleaseValidationRole).toBool());
        QVERIFY(!h.model.beginValidationRelease(QStringLiteral("previous-1")));
        QVERIFY(!h.model.finishValidation(QStringLiteral("previous-1"), DownloadRecoveryValidationOutcome::Validated));
        QVERIFY(h.model.finishValidation(QStringLiteral("previous-1"), DownloadRecoveryValidationOutcome::Released));
        QVERIFY(!value(h.model, DownloadJobsModel::ValidationBusyRole).toBool());
        QVERIFY(value(h.model, DownloadJobsModel::CanValidateMediaRole).toBool());
        QVERIFY(value(h.model, DownloadJobsModel::CanReviewFilesRole, 1).toBool());
        QVERIFY(value(h.model, DownloadJobsModel::CanDiscardPartialsRole, 1).toBool());
        QCOMPARE(h.service.snapshot(), before);
        QCOMPARE(h.execution.starts, 0);
        QCOMPARE(h.execution.polls, 0);
        QCOMPARE(h.execution.cancellations, 0);
        QCOMPARE(h.importer.calls, 0);
    }
    void validationFailuresAreTypedPrivateAndReleaseTheModelSlot_data() {
        QTest::addColumn<int>("outcome");
        for (auto outcome :
             {DownloadRecoveryValidationOutcome::Unverified, DownloadRecoveryValidationOutcome::OwnedPartial,
              DownloadRecoveryValidationOutcome::Missing, DownloadRecoveryValidationOutcome::Conflict,
              DownloadRecoveryValidationOutcome::Unreadable, DownloadRecoveryValidationOutcome::HistoryMissing,
              DownloadRecoveryValidationOutcome::HistoryInvalid, DownloadRecoveryValidationOutcome::HistoryFuture,
              DownloadRecoveryValidationOutcome::InvalidMedia, DownloadRecoveryValidationOutcome::Timeout})
            QTest::newRow(qPrintable(QString::number(int(outcome)))) << int(outcome);
        QTest::newRow("unknown") << 999;
    }
    void validationFailuresAreTypedPrivateAndReleaseTheModelSlot() {
        QFETCH(int, outcome);
        RecoveryModelHarness h;
        QVERIFY(h.restored);
        QVERIFY(h.reviewed(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
        h.model.setValidationAvailable(true);
        QVERIFY(h.model.beginValidation(QStringLiteral("previous-1")));
        QVERIFY(h.model.finishValidation(QStringLiteral("previous-1"),
                                         static_cast<DownloadRecoveryValidationOutcome>(outcome)));
        const auto text = value(h.model, DownloadJobsModel::ValidationTextRole).toString();
        QVERIFY(!text.isEmpty());
        QVERIFY(!text.contains(QStringLiteral("https:")));
        QVERIFY(!text.contains(QStringLiteral("C:/")));
        QVERIFY(!text.contains(QStringLiteral("MP3 validado")));
        QVERIFY(!value(h.model, DownloadJobsModel::ValidationBusyRole).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanReleaseValidationRole).toBool());
        QVERIFY(value(h.model, DownloadJobsModel::CanReviewFilesRole).toBool());
        QCOMPARE(h.execution.starts, 0);
        QCOMPARE(h.importer.calls, 0);
    }
    void freshReviewClearsOnlyTheSameJobsTerminalValidation() {
        RecoveryModelHarness h;
        QVERIFY(h.restored);
        h.model.setValidationAvailable(true);
        for (const auto& id : {QStringLiteral("previous-1"), QStringLiteral("previous-2")}) {
            QVERIFY(h.reviewed(id, DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
            QVERIFY(h.model.beginValidation(id));
            QVERIFY(h.model.finishValidation(id, DownloadRecoveryValidationOutcome::InvalidMedia));
        }
        const auto other_validation = value(h.model, DownloadJobsModel::ValidationTextRole, 1).toString();
        QVERIFY(!other_validation.isEmpty());
        QVERIFY(!value(h.model, DownloadJobsModel::ValidationTextRole).toString().isEmpty());

        QSignalSpy changed(&h.model, &QAbstractItemModel::dataChanged);
        QVERIFY(h.model.beginReview(QStringLiteral("previous-1")));
        QCOMPARE(changed.size(), 1);
        QVERIFY(changed.front().at(2).value<QList<int>>().contains(DownloadJobsModel::ValidationTextRole));
        QVERIFY(value(h.model, DownloadJobsModel::ValidationTextRole).toString().isEmpty());
        QCOMPARE(value(h.model, DownloadJobsModel::ValidationTextRole, 1).toString(), other_validation);
        QVERIFY(h.model.finishReview(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::CleanupCandidate));
        QVERIFY(value(h.model, DownloadJobsModel::ReviewTextRole).toString().contains(QStringLiteral("limpeza")));
        QVERIFY(value(h.model, DownloadJobsModel::ValidationTextRole).toString().isEmpty());
    }
    void validationCanBeReleasedWhilePendingAndCannotRaceAnotherReview() {
        RecoveryModelHarness h;
        QVERIFY(h.restored);
        QVERIFY(h.reviewed(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
        h.model.setValidationAvailable(true);
        QVERIFY(h.model.beginReview(QStringLiteral("previous-2")));
        QVERIFY(!h.model.beginValidation(QStringLiteral("previous-1")));
        QVERIFY(h.model.finishReview(QStringLiteral("previous-2"), DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
        QVERIFY(h.model.beginValidation(QStringLiteral("previous-1")));
        QVERIFY(!h.model.finishValidation(QStringLiteral("previous-1"), DownloadRecoveryValidationOutcome::Released));
        QVERIFY(h.model.beginValidationRelease(QStringLiteral("previous-1")));
        QVERIFY(!h.model.finishValidation(QStringLiteral("previous-1"), DownloadRecoveryValidationOutcome::Validated));
        QVERIFY(h.model.finishValidation(QStringLiteral("previous-1"), DownloadRecoveryValidationOutcome::Released));
        QVERIFY(!value(h.model, DownloadJobsModel::CanReleaseValidationRole).toBool());
        QVERIFY(
            !value(h.model, DownloadJobsModel::ValidationTextRole).toString().contains(QStringLiteral("MP3 validado")));
    }
    void validationUnavailableIsLatchedAndNeverPreservesAClaimOfValidatedMedia() {
        RecoveryModelHarness h;
        QVERIFY(h.restored);
        QVERIFY(h.reviewed(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
        h.model.setValidationAvailable(true);
        QVERIFY(h.model.beginValidation(QStringLiteral("previous-1")));
        QVERIFY(h.model.finishValidation(QStringLiteral("previous-1"), DownloadRecoveryValidationOutcome::Validated));
        h.model.setValidationUnavailable();
        h.model.setValidationAvailable(true);
        QVERIFY(!value(h.model, DownloadJobsModel::CanValidateMediaRole).toBool());
        QVERIFY(!value(h.model, DownloadJobsModel::CanReleaseValidationRole).toBool());
        QVERIFY(!h.model.beginValidationRelease(QStringLiteral("previous-1")));
        QVERIFY(!h.model.beginReview(QStringLiteral("previous-2")));
        QVERIFY(!h.model.finishValidation(QStringLiteral("previous-1"), DownloadRecoveryValidationOutcome::Validated));
        const auto text = value(h.model, DownloadJobsModel::ValidationTextRole).toString();
        QVERIFY(text.contains(QStringLiteral("interrompida")));
        QVERIFY(!text.contains(QStringLiteral("MP3 validado")));
        QVERIFY(value(h.model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
    }
    void validationSignalsObserveFrozenControlsBeforeReentrantRequests() {
        RecoveryModelHarness h;
        QVERIFY(h.restored);
        QVERIFY(h.reviewed(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
        h.model.setValidationAvailable(true);
        bool observed = false;
        connect(&h.model, &QAbstractItemModel::dataChanged, &h.model, [&] {
            if (!value(h.model, DownloadJobsModel::ValidationBusyRole).toBool() || observed)
                return;
            observed = true;
            QVERIFY(!value(h.model, DownloadJobsModel::CanValidateMediaRole).toBool());
            QVERIFY(!value(h.model, DownloadJobsModel::CanReviewFilesRole, 1).toBool());
            QVERIFY(!h.model.beginValidation(QStringLiteral("previous-1")));
            QVERIFY(!h.model.beginReview(QStringLiteral("previous-2")));
        });
        QVERIFY(h.model.beginValidation(QStringLiteral("previous-1")));
        QVERIFY(observed);
    }
    void discardCapabilityNeedsOwnPartialsAndConsumesTheirOldAssessment_data() {
        QTest::addColumn<int>("assessment");
        QTest::newRow("owned partials") << int(DownloadRecoveryReviewOutcome::OwnedPartial);
        QTest::newRow("cleanup candidate") << int(DownloadRecoveryReviewOutcome::CleanupCandidate);
    }
    void discardCapabilityNeedsOwnPartialsAndConsumesTheirOldAssessment() {
        QFETCH(int, assessment);
        ReviewIdentity identity;
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "fresh", {}, &identity);
        QVERIFY(service.restore({.receipts = {{.request_id = request_id,
                                               .fingerprint = std::string(64, 'a'),
                                               .job_ids = {"previous-1"},
                                               .retained_request_bytes = 128}},
                                 .jobs = {{.job_id = "previous-1", .title = "First"}}}));
        DownloadJobsModel model(service);
        model.setReviewAvailable(true);
        model.setDiscardSupported(true);
        QVERIFY(!value(model, DownloadJobsModel::CanDiscardPartialsRole).toBool());
        QVERIFY(model.beginReview(QStringLiteral("previous-1")));
        QVERIFY(
            model.finishReview(QStringLiteral("previous-1"), static_cast<DownloadRecoveryReviewOutcome>(assessment)));
        QVERIFY(value(model, DownloadJobsModel::CanDiscardPartialsRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanValidateMediaRole).toBool());
        QVERIFY(model.beginReview(QStringLiteral("previous-1"), DownloadRecoveryReviewAction::DiscardPartials));
        QVERIFY(!value(model, DownloadJobsModel::CanDiscardPartialsRole).toBool());
        QVERIFY(value(model, DownloadJobsModel::ReviewBusyRole).toBool());
        QVERIFY(value(model, DownloadJobsModel::ReviewTextRole)
                    .toString()
                    .contains(QStringLiteral("Encerrando a recuperação")));
        QVERIFY(model.finishReview(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::Discarded));
        QVERIFY(!value(model, DownloadJobsModel::CanDiscardPartialsRole).toBool());
        QVERIFY(value(model, DownloadJobsModel::ReviewTextRole)
                    .toString()
                    .contains(QStringLiteral("confirmada no registro")));
        QVERIFY(value(model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
        QCOMPARE(service.snapshot()[0].state, DownloadJobState::Interrupted);
        QCOMPARE(execution.starts, 0);
        QCOMPARE(importer.calls, 0);
    }
    void discardOutcomesDoNotConflateDeletionAndDurability_data() {
        QTest::addColumn<int>("outcome");
        QTest::addColumn<QString>("expected");
        QTest::newRow("confirmed") << int(DownloadRecoveryReviewOutcome::Discarded)
                                   << QStringLiteral("confirmada no registro");
        QTest::newRow("incomplete") << int(DownloadRecoveryReviewOutcome::DiscardIncomplete)
                                    << QStringLiteral("Nem todos os temporários foram apagados");
        QTest::newRow("unconfirmed") << int(DownloadRecoveryReviewOutcome::DiscardUnconfirmed)
                                     << QStringLiteral("não foi registrado no histórico");
    }
    void discardOutcomesDoNotConflateDeletionAndDurability() {
        QFETCH(int, outcome);
        QFETCH(QString, expected);
        ReviewIdentity identity;
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "fresh", {}, &identity);
        QVERIFY(service.restore({.receipts = {{.request_id = request_id,
                                               .fingerprint = std::string(64, 'a'),
                                               .job_ids = {"previous-1"},
                                               .retained_request_bytes = 128}},
                                 .jobs = {{.job_id = "previous-1", .title = "First"}}}));
        DownloadJobsModel model(service);
        model.setReviewAvailable(true);
        QVERIFY(model.beginReview(QStringLiteral("previous-1")));
        QVERIFY(model.finishReview(QStringLiteral("previous-1"), static_cast<DownloadRecoveryReviewOutcome>(outcome)));
        QVERIFY(value(model, DownloadJobsModel::ReviewTextRole).toString().contains(expected));
        QVERIFY(!value(model, DownloadJobsModel::CanDiscardPartialsRole).toBool());
        QVERIFY(value(model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
    }
    void interruptedReviewProjectionIsExplicitBoundedAndDoesNotExposeFileAuthority() {
        ReviewIdentity identity;
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "fresh", {}, &identity);
        const DownloadCheckpoint checkpoint{
            .receipts = {{.request_id = request_id,
                          .fingerprint = std::string(64, 'a'),
                          .job_ids = {"previous-1", "previous-2"},
                          .retained_request_bytes = 128}},
            .jobs = {{.job_id = "previous-1", .title = "First"}, {.job_id = "previous-2", .title = "Second"}}};
        QVERIFY(service.restore(checkpoint));
        DownloadJobsModel model(service);
        QAbstractItemModelTester tester(&model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        QSignalSpy changed(&model, &QAbstractItemModel::dataChanged);
        QSignalSpy reset(&model, &QAbstractItemModel::modelReset);
        const QPersistentModelIndex selected(model.index(0, 0));
        QVERIFY(!value(model, DownloadJobsModel::CanReviewFilesRole).toBool());
        QVERIFY(!model.beginReview(QStringLiteral("previous-1")));
        model.setReviewAvailable(true);
        QVERIFY(value(model, DownloadJobsModel::CanReviewFilesRole).toBool());
        QVERIFY(!model.beginReview(QStringLiteral("PREVIOUS-1")));
        QVERIFY(model.beginReview(QStringLiteral("previous-1")));
        QVERIFY(value(model, DownloadJobsModel::ReviewBusyRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanReviewFilesRole, 1).toBool());
        QVERIFY(!model.beginReview(QStringLiteral("previous-2")));
        QVERIFY(!model.finishReview(QStringLiteral("previous-2"), DownloadRecoveryReviewOutcome::OwnedPartial));
        QVERIFY(model.finishReview(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
        QVERIFY(value(model, DownloadJobsModel::ReviewTextRole)
                    .toString()
                    .contains(QStringLiteral("Arquivo final encontrado")));
        QVERIFY(value(model, DownloadJobsModel::CanReviewFilesRole, 1).toBool());
        QVERIFY(value(model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
        QCOMPARE(service.snapshot()[0].state, DownloadJobState::Interrupted);
        model.refresh();
        QVERIFY(!value(model, DownloadJobsModel::ReviewTextRole).toString().isEmpty());
        model.setReviewAvailable(false);
        QVERIFY(!value(model, DownloadJobsModel::CanReviewFilesRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::ReviewTextRole).toString().isEmpty());
        QVERIFY(changed.size() > 0);
        QCOMPARE(reset.size(), 0);
        QVERIFY(selected.isValid());
        QCOMPARE(selected.row(), 0);
        QCOMPARE(execution.starts, 0);
        QCOMPARE(importer.calls, 0);
    }
    void reviewOutcomesGiveConservativeSafeGuidance_data() {
        QTest::addColumn<int>("outcome");
        for (auto outcome :
             {DownloadRecoveryReviewOutcome::Unverified, DownloadRecoveryReviewOutcome::OwnedPartial,
              DownloadRecoveryReviewOutcome::OwnedFinalCandidate, DownloadRecoveryReviewOutcome::Missing,
              DownloadRecoveryReviewOutcome::Conflict, DownloadRecoveryReviewOutcome::Unreadable,
              DownloadRecoveryReviewOutcome::HistoryMissing, DownloadRecoveryReviewOutcome::HistoryInvalid,
              DownloadRecoveryReviewOutcome::HistoryFuture})
            QTest::newRow(qPrintable(QString::number(static_cast<int>(outcome)))) << static_cast<int>(outcome);
        QTest::newRow("unknown") << 999;
    }
    void reviewOutcomesGiveConservativeSafeGuidance() {
        QFETCH(int, outcome);
        ReviewIdentity identity;
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "fresh", {}, &identity);
        QVERIFY(service.restore({.receipts = {{.request_id = request_id,
                                               .fingerprint = std::string(64, 'a'),
                                               .job_ids = {"previous-1"},
                                               .retained_request_bytes = 128}},
                                 .jobs = {{.job_id = "previous-1", .title = "First"}}}));
        DownloadJobsModel model(service);
        model.setReviewAvailable(true);
        QVERIFY(model.beginReview(QStringLiteral("previous-1")));
        QVERIFY(model.finishReview(QStringLiteral("previous-1"), static_cast<DownloadRecoveryReviewOutcome>(outcome)));
        const auto text = value(model, DownloadJobsModel::ReviewTextRole).toString();
        QVERIFY(!text.isEmpty());
        QVERIFY(!text.contains(QStringLiteral("C:/")));
        QVERIFY(!text.contains(QStringLiteral("https:")));
        QVERIFY(!value(model, DownloadJobsModel::ReviewBusyRole).toBool());
        QVERIFY(value(model, DownloadJobsModel::CanReviewFilesRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanRetryImportRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanCancelRole).toBool());
        // Whatever the review found, an interrupted download can leave the list.
        QVERIFY(value(model, DownloadJobsModel::CanRemoveRole).toBool());
        QVERIFY(value(model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
        QCOMPARE(execution.polls, 0);
        QCOMPARE(importer.calls, 0);
    }
    void reconciledImportProjectsDurableCompletionWithoutInventingTransferMetrics_data() {
        QTest::addColumn<bool>("known_total");
        QTest::newRow("partial transfer metrics") << true;
        QTest::newRow("unknown transfer total") << false;
    }

    void reconciledImportProjectsDurableCompletionWithoutInventingTransferMetrics() {
        QFETCH(bool, known_total);
        class Identity final : public DownloadRequestIdentity {
          public:
            std::string fingerprint(const DownloadRequest&) override { return std::string(64, 'a'); }
        } identity;
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "fresh", {}, &identity);
        const std::string title = "<img src=x onerror=alert(1)> & música 日本";
        const DownloadCheckpoint checkpoint{
            .receipts = {{.request_id = request_id,
                          .fingerprint = std::string(64, 'a'),
                          .job_ids = {"previous-1"},
                          .retained_request_bytes = 128}},
            .jobs = {{.job_id = "previous-1",
                      .title = title,
                      .state = DownloadJobState::Queued,
                      .completed_units = 2,
                      .total_units = known_total ? std::optional<std::uint64_t>{9} : std::nullopt}}};
        const std::vector<DownloadImportReceipt> receipts{{.job_id = "previous-1", .source_path = finalPath()}};
        QVERIFY(service.restore(checkpoint, receipts));
        QVERIFY(service.snapshot()[0].state == DownloadJobState::Imported);
        DownloadJobsModel model(service);
        QAbstractItemModelTester tester(&model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        QSignalSpy changed(&model, &QAbstractItemModel::dataChanged);
        QSignalSpy summary(&model, &DownloadJobsModel::summaryChanged);
        QCOMPARE(value(model, DownloadJobsModel::JobIdRole).toString(), QStringLiteral("previous-1"));
        QCOMPARE(value(model, DownloadJobsModel::TitleRole).toString(), QString::fromStdString(title));
        QCOMPARE(value(model, Qt::DisplayRole).toString(), QString::fromStdString(title));
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("imported"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(), QStringLiteral("Adicionado à fila"));
        QCOMPARE(value(model, DownloadJobsModel::CompletedUnitsRole).toULongLong(), qulonglong{2});
        if (known_total)
            QCOMPARE(value(model, DownloadJobsModel::TotalUnitsRole).toULongLong(), qulonglong{9});
        else
            QVERIFY(!value(model, DownloadJobsModel::TotalUnitsRole).isValid());
        QCOMPARE(value(model, DownloadJobsModel::ProgressRatioRole).toDouble(), 1.0);
        QVERIFY(!value(model, DownloadJobsModel::IndeterminateRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanCancelRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanRetryImportRole).toBool());
        QVERIFY(value(model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
        QVERIFY(value(model, DownloadJobsModel::ErrorTextRole).toString().isEmpty());
        QCOMPARE(model.activeCount(), 0);
        QCOMPARE(model.completedCount(), 1);
        QVERIFY(!model.cancel(QStringLiteral("previous-1")));
        QVERIFY(!model.retryImport(QStringLiteral("previous-1")));
        service.tick(0);
        model.refresh();
        QCOMPARE(changed.size(), 0);
        QCOMPARE(summary.size(), 0);
        QCOMPARE(execution.starts, 0);
        QCOMPARE(execution.polls, 0);
        QCOMPARE(execution.cancellations, 0);
        QCOMPARE(importer.calls, 0);
        QCOMPARE(importer.polls, 0);
    }

    void completedCheckpointWithoutSessionReceiptProjectsInterruptedReviewOnly() {
        class Identity final : public DownloadRequestIdentity {
          public:
            std::string fingerprint(const DownloadRequest&) override { return std::string(64, 'a'); }
        } identity;
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "fresh", {}, &identity);
        const DownloadCheckpoint checkpoint{.receipts = {{.request_id = request_id,
                                                          .fingerprint = std::string(64, 'a'),
                                                          .job_ids = {"previous-1"},
                                                          .retained_request_bytes = 128}},
                                            .jobs = {{.job_id = "previous-1",
                                                      .title = "Synthetic title",
                                                      .state = DownloadJobState::Completed,
                                                      .completed_units = 9,
                                                      .total_units = 9,
                                                      .completed_mp3 = finalPath()}}};
        QVERIFY(service.restore(checkpoint, std::span<const DownloadImportReceipt>{}));
        QVERIFY(service.snapshot()[0].state == DownloadJobState::Interrupted);
        DownloadJobsModel model(service);
        QAbstractItemModelTester tester(&model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("interrupted"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(),
                 QStringLiteral("Interrompido · precisa de revisão"));
        QVERIFY(value(model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
        QVERIFY(!value(model, DownloadJobsModel::CanCancelRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanRetryImportRole).toBool());
        QCOMPARE(model.activeCount(), 0);
        QCOMPARE(model.completedCount(), 0);
        QVERIFY(!model.cancel(QStringLiteral("previous-1")));
        QVERIFY(!model.retryImport(QStringLiteral("previous-1")));
        service.tick(0);
        model.refresh();
        QCOMPARE(execution.starts, 0);
        QCOMPARE(execution.polls, 0);
        QCOMPARE(execution.cancellations, 0);
        QCOMPARE(importer.calls, 0);
        QCOMPARE(importer.polls, 0);
    }

    void pendingImportShowsPersistenceWaitWithoutCancelRetryOrFalseCompletion() {
        Execution execution;
        Importer importer;
        importer.pending = true;
        DownloadService service(execution, importer, "model");
        const auto receipt = service.submit(request());
        DownloadJobsModel model(service);
        service.tick(0);
        execution.update = {.job_id = receipt.job_ids[0],
                            .state = DownloadExecutionState::Published,
                            .phase = DownloadPhase::Publishing,
                            .published_mp3 = finalPath()};
        service.tick(1);
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("importing"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(), QStringLiteral("Adicionando à fila…"));
        QCOMPARE(model.activeCount(), 1);
        QCOMPARE(model.completedCount(), 0);
        QCOMPARE(value(model, DownloadJobsModel::ProgressRatioRole).toDouble(), 1.0);
        QVERIFY(!value(model, DownloadJobsModel::IndeterminateRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanCancelRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanRetryImportRole).toBool());
        QVERIFY(value(model, DownloadJobsModel::ErrorTextRole).toString().isEmpty());
        QCOMPARE(value(model, DownloadJobsModel::OutputPathRole).toString(),
                 QString::fromStdWString(finalPath().wstring()));
        QVERIFY(!model.cancel(QString::fromStdString(receipt.job_ids[0])));
        QVERIFY(!model.retryImport(QString::fromStdString(receipt.job_ids[0])));
        importer.polled = DownloadImportState::Committed;
        service.tick(2);
        model.refresh();
        QCOMPARE(model.activeCount(), 0);
        QCOMPARE(model.completedCount(), 1);
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("completed"));
        QCOMPARE(importer.calls, 1);
        QCOMPARE(execution.starts, 1);
        QCOMPARE(execution.cancellations, 0);
    }
    void recoveredJobsExposeReviewStateWithoutExecutableActionsOrCandidatePath() {
        class Identity final : public DownloadRequestIdentity {
          public:
            std::string fingerprint(const DownloadRequest&) override { return std::string(64, 'a'); }
        } identity;
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "fresh", {}, &identity);
        DownloadCheckpoint checkpoint{.receipts = {{.request_id = request_id,
                                                    .fingerprint = std::string(64, 'a'),
                                                    .job_ids = {"previous-1"},
                                                    .retained_request_bytes = 128}},
                                      .jobs = {{.job_id = "previous-1",
                                                .title = "Synthetic title",
                                                .state = DownloadJobState::ImportFailed,
                                                .completed_units = 1,
                                                .total_units = 1,
                                                .completed_mp3 = finalPath(),
                                                .error = DownloadFailure::Import}}};
        QVERIFY(service.restore(checkpoint));
        DownloadJobsModel model(service);
        QAbstractItemModelTester tester(&model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("interrupted"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(),
                 QStringLiteral("Interrompido · precisa de revisão"));
        QVERIFY(value(model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
        QVERIFY(!value(model, DownloadJobsModel::CanCancelRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanRetryImportRole).toBool());
        QVERIFY(!model.retryImport(QStringLiteral("previous-1")));
        QVERIFY(!model.cancel(QStringLiteral("previous-1")));
        QCOMPARE(model.activeCount(), 0);
        QCOMPARE(execution.starts, 0);
        QCOMPARE(importer.calls, 0);
    }
    void emptyProjectionHasOnlySafePublicRolesAndNoSideEffects() {
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        DownloadJobsModel model(service);
        QAbstractItemModelTester tester(&model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        const auto roles = model.roleNames();
        const QList<QByteArray> expected{"jobId",
                                         "title",
                                         "state",
                                         "statusText",
                                         "completedUnits",
                                         "totalUnits",
                                         "indeterminate",
                                         "progressRatio",
                                         "outputPath",
                                         "errorText",
                                         "canCancel",
                                         "canRetryImport",
                                         "canReviewFiles",
                                         "reviewText",
                                         "reviewBusy",
                                         "canDiscardPartials",
                                         "canValidateMedia",
                                         "validationText",
                                         "validationBusy",
                                         "canReleaseValidation",
                                         "canImportRecovered",
                                         "recoveryWithoutFiles",
                                         "canRetryDownload",
                                         "retryDownloadReason",
                                         "downloadInformation",
                                         "canRemove",
                                         "canEditSong"};
        QCOMPARE(roles.size(), expected.size());
        for (const auto& role : expected)
            QVERIFY(roles.values().contains(role));
        QCOMPARE(model.rowCount(), 0);
        QCOMPARE(model.activeCount(), 0);
        QCOMPARE(model.completedCount(), 0);
        QVERIFY(!model.data({}).isValid());
        model.refresh();
        QCOMPARE(execution.starts, 0);
        QCOMPARE(execution.polls, 0);
        QCOMPARE(execution.cancellations, 0);
        QCOMPARE(importer.calls, 0);
    }

    void projectsExistingJobsWithoutStartingExecution() {
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        const auto receipt = service.submit(request());
        QCOMPARE(receipt.error, DownloadSubmissionError::None);
        DownloadJobsModel model(service);
        QAbstractItemModelTester tester(&model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        QCOMPARE(model.rowCount(), 1);
        QCOMPARE(model.activeCount(), 1);
        QCOMPARE(model.completedCount(), 0);
        QCOMPARE(value(model, DownloadJobsModel::JobIdRole).toString(), QString::fromStdString(receipt.job_ids[0]));
        QCOMPARE(value(model, DownloadJobsModel::TitleRole).toString(), QStringLiteral("Audio"));
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("queued"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(), QStringLiteral("Aguardando"));
        QVERIFY(value(model, DownloadJobsModel::CanCancelRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanRetryImportRole).toBool());
        QVERIFY(value(model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
        QCOMPARE(execution.starts, 0);
        QCOMPARE(execution.polls, 0);
        QCOMPARE(importer.calls, 0);
    }

    void anEditedNameReplacesTheOneAskedFor() {
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        QCOMPARE(service.submit(request()).error, DownloadSubmissionError::None);
        QCOMPARE(service.submit(request(other_request_id, "Second")).error, DownloadSubmissionError::None);
        DownloadJobsModel model(service);
        QAbstractItemModelTester tester(&model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        QSignalSpy changed(&model, &QAbstractItemModel::dataChanged);
        const auto edited = value(model, DownloadJobsModel::JobIdRole, 1).toString();
        model.setSongTitles({{edited, QStringLiteral("Mar aberto")}});
        QCOMPARE(changed.size(), 1);
        QCOMPARE(changed.front().at(2).value<QList<int>>(),
                 (QList<int>{Qt::DisplayRole, DownloadJobsModel::TitleRole}));
        QCOMPARE(value(model, DownloadJobsModel::TitleRole).toString(), QStringLiteral("Audio"));
        QCOMPARE(value(model, DownloadJobsModel::TitleRole, 1).toString(), QStringLiteral("Mar aberto"));
        QCOMPARE(value(model, Qt::DisplayRole, 1).toString(), QStringLiteral("Mar aberto"));
        model.setSongTitles({{edited, QStringLiteral("Mar aberto")}});
        QCOMPARE(changed.size(), 1);
        model.setSongTitles({});
        QCOMPARE(value(model, DownloadJobsModel::TitleRole, 1).toString(), QStringLiteral("Second"));
    }

    void onlyADownloadThatLeavesASongCanBeEdited() {
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        const auto receipt = service.submit(request());
        QCOMPARE(service.submit(request(other_request_id, "Second")).error, DownloadSubmissionError::None);
        DownloadJobsModel model(service);
        QVERIFY(value(model, DownloadJobsModel::CanEditSongRole).toBool());
        service.tick(0);
        model.refresh();
        QVERIFY(value(model, DownloadJobsModel::CanEditSongRole).toBool());
        QVERIFY(service.cancel(receipt.job_ids[0]));
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("cancelling"));
        QVERIFY(!value(model, DownloadJobsModel::CanEditSongRole).toBool());
        execution.update.state = DownloadExecutionState::Cancelled;
        service.tick(1);
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("cancelled"));
        QVERIFY(!value(model, DownloadJobsModel::CanEditSongRole).toBool());
        service.tick(2);
        execution.update = {
            .job_id = execution.active_id, .state = DownloadExecutionState::Failed, .error = DownloadFailure::Network};
        service.tick(3);
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::StateRole, 1).toString(), QStringLiteral("failed"));
        QVERIFY(!value(model, DownloadJobsModel::CanEditSongRole, 1).toBool());
    }

    void refreshAppendsAndProgressDoesNotResetRowsOrFocus() {
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        DownloadJobsModel model(service);
        QAbstractItemModelTester tester(&model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        QSignalSpy inserted(&model, &QAbstractItemModel::rowsInserted);
        QSignalSpy changed(&model, &QAbstractItemModel::dataChanged);
        QSignalSpy reset(&model, &QAbstractItemModel::modelReset);
        QSignalSpy summary(&model, &DownloadJobsModel::summaryChanged);
        QCOMPARE(service.submit(request()).error, DownloadSubmissionError::None);
        model.refresh();
        QCOMPARE(model.rowCount(), 1);
        QCOMPARE(inserted.size(), 1);
        QCOMPARE(summary.size(), 1);
        const QPersistentModelIndex selected(model.index(0, 0));
        const auto selected_id = selected.data(DownloadJobsModel::JobIdRole);
        QCOMPARE(service.submit(request(other_request_id, "Second")).error, DownloadSubmissionError::None);
        model.refresh();
        QCOMPARE(model.rowCount(), 2);
        QCOMPARE(inserted.size(), 2);
        QCOMPARE(summary.size(), 2);
        service.tick(0);
        model.refresh();
        execution.update.completed_units = 25;
        execution.update.total_units = 100;
        service.tick(1);
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("downloading"));
        QCOMPARE(value(model, DownloadJobsModel::CompletedUnitsRole).toULongLong(), qulonglong{25});
        QCOMPARE(value(model, DownloadJobsModel::TotalUnitsRole).toULongLong(), qulonglong{100});
        QCOMPARE(value(model, DownloadJobsModel::ProgressRatioRole).toDouble(), 0.25);
        QVERIFY(!value(model, DownloadJobsModel::IndeterminateRole).toBool());
        QVERIFY(changed.size() >= 1);
        QCOMPARE(summary.size(), 2);
        QCOMPARE(reset.size(), 0);
        QVERIFY(selected.isValid());
        QCOMPARE(selected.row(), 0);
        QCOMPARE(selected.data(DownloadJobsModel::JobIdRole), selected_id);
        QCOMPARE(value(model, DownloadJobsModel::TitleRole, 1).toString(), QStringLiteral("Second"));
        const auto changes = changed.size();
        model.refresh();
        QCOMPARE(changed.size(), changes);
        QCOMPARE(inserted.size(), 2);
        QCOMPARE(summary.size(), 2);
    }

    void reentrantActionFromChangedSignalDoesNotRestoreStaleJobState() {
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        auto input = request();
        input.items.push_back(input.items[0]);
        const auto receipt = service.submit(input);
        QCOMPARE(receipt.error, DownloadSubmissionError::None);
        DownloadJobsModel model(service);
        QAbstractItemModelTester tester(&model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        const QPersistentModelIndex selected(model.index(1, 0));
        const auto second_id = QString::fromStdString(receipt.job_ids[1]);
        bool attempted = false;
        bool cancelled = false;
        QObject::connect(&model, &QAbstractItemModel::dataChanged, &model, [&] {
            model.refresh();
            if (!attempted) {
                attempted = true;
                cancelled = model.cancel(second_id);
            }
        });
        service.tick(0);
        model.refresh();
        QVERIFY(attempted);
        QVERIFY(cancelled);
        QCOMPARE(service.snapshot()[1].state, DownloadJobState::Cancelled);
        QCOMPARE(value(model, DownloadJobsModel::StateRole, 1).toString(), QStringLiteral("cancelled"));
        QCOMPARE(model.activeCount(), 1);
        QVERIFY(selected.isValid());
        QCOMPARE(selected.row(), 1);
        QCOMPARE(selected.data(DownloadJobsModel::JobIdRole).toString(), second_id);
        QCOMPARE(execution.starts, 1);
        QCOMPARE(execution.cancellations, 0);
    }

    void reentrantRefreshDuringInsertionKeepsOneRowPerAdmittedJob() {
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        DownloadJobsModel model(service);
        bool attempted = false;
        DownloadSubmissionResult second;
        QObject::connect(&model, &QAbstractItemModel::rowsAboutToBeInserted, &model, [&] {
            if (!attempted) {
                attempted = true;
                second = service.submit(request(other_request_id, "Second"));
                model.refresh();
            }
        });
        const auto first = service.submit(request());
        QCOMPARE(first.error, DownloadSubmissionError::None);
        model.refresh();
        QVERIFY(attempted);
        QCOMPARE(second.error, DownloadSubmissionError::None);
        QCOMPARE(model.rowCount(), 2);
        QCOMPARE(model.activeCount(), 2);
        QCOMPARE(value(model, DownloadJobsModel::JobIdRole, 0).toString(), QString::fromStdString(first.job_ids[0]));
        QCOMPARE(value(model, DownloadJobsModel::JobIdRole, 1).toString(), QString::fromStdString(second.job_ids[0]));
        QAbstractItemModelTester tester(&model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        QCOMPARE(execution.starts, 0);
    }

    void unknownProgressAndPhaseChangesRemainHonest() {
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        QCOMPARE(service.submit(request()).error, DownloadSubmissionError::None);
        DownloadJobsModel model(service);
        QVERIFY(value(model, DownloadJobsModel::IndeterminateRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::TotalUnitsRole).isValid());
        QCOMPARE(value(model, DownloadJobsModel::ProgressRatioRole).toDouble(), 0.0);
        service.tick(0);
        execution.update.phase = DownloadPhase::Converting;
        execution.update.completed_units = 3;
        execution.update.total_units = 10;
        service.tick(1);
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("converting"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(), QStringLiteral("Convertendo para MP3"));
        QCOMPARE(value(model, DownloadJobsModel::ProgressRatioRole).toDouble(), 0.3);
        execution.update.phase = DownloadPhase::Publishing;
        execution.update.completed_units = 0;
        execution.update.total_units.reset();
        service.tick(2);
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("publishing"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(), QStringLiteral("Finalizando arquivo"));
        QVERIFY(value(model, DownloadJobsModel::IndeterminateRole).toBool());
        QVERIFY(value(model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
    }

    void cancellationTargetsExactIdAndWaitsForAcknowledgement() {
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        const auto receipt = service.submit(request());
        QCOMPARE(receipt.error, DownloadSubmissionError::None);
        const auto id = QString::fromStdString(receipt.job_ids[0]);
        DownloadJobsModel model(service);
        QVERIFY(!model.cancel(id + QStringLiteral("-wrong")));
        service.tick(0);
        model.refresh();
        QVERIFY(model.cancel(id));
        QCOMPARE(execution.cancellations, 1);
        QCOMPARE(execution.cancelled_id, receipt.job_ids[0]);
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("cancelling"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(), QStringLiteral("Cancelando"));
        QVERIFY(!value(model, DownloadJobsModel::CanRemoveRole).toBool());
        QCOMPARE(model.activeCount(), 1);
        QVERIFY(!value(model, DownloadJobsModel::CanCancelRole).toBool());
        execution.update.state = DownloadExecutionState::Cancelled;
        service.tick(1);
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("cancelled"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(), QStringLiteral("Cancelado"));
        QVERIFY(value(model, DownloadJobsModel::CanRemoveRole).toBool());
        QCOMPARE(model.activeCount(), 0);
        QCOMPARE(model.completedCount(), 0);
        QVERIFY(!model.cancel(id));
        QCOMPARE(importer.calls, 0);
        QVERIFY(value(model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
    }

    void failedImportExposesOnlyFinalFileAndExplicitRetryDoesNotRedownload() {
        Execution execution;
        Importer importer;
        importer.accepted = false;
        DownloadService service(execution, importer, "model");
        const auto receipt = service.submit(request());
        QCOMPARE(receipt.error, DownloadSubmissionError::None);
        const auto id = QString::fromStdString(receipt.job_ids[0]);
        DownloadJobsModel model(service);
        service.tick(0);
        execution.update.state = DownloadExecutionState::Published;
        execution.update.phase = DownloadPhase::Publishing;
        execution.update.completed_units = 1;
        execution.update.total_units = 1;
        execution.update.published_mp3 = finalPath();
        service.tick(1);
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("import_failed"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(),
                 QStringLiteral("Baixado · falta adicionar à fila"));
        QCOMPARE(value(model, DownloadJobsModel::OutputPathRole).toString(),
                 QString::fromStdWString(finalPath().wstring()));
        QVERIFY(!value(model, DownloadJobsModel::ErrorTextRole).toString().isEmpty());
        QVERIFY(value(model, DownloadJobsModel::CanRetryImportRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanCancelRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanRemoveRole).toBool());
        QCOMPARE(model.activeCount(), 0);
        QCOMPARE(model.completedCount(), 0);
        QCOMPARE(importer.calls, 1);
        model.refresh();
        QCOMPARE(importer.calls, 1);
        QVERIFY(!model.retryImport(id + QStringLiteral("-wrong")));
        QCOMPARE(importer.calls, 1);
        importer.accepted = true;
        QVERIFY(model.retryImport(id));
        QCOMPARE(importer.calls, 2);
        QCOMPARE(importer.last_id, receipt.job_ids[0]);
        QCOMPARE(importer.last_path, finalPath());
        QCOMPARE(execution.starts, 1);
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("completed"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(), QStringLiteral("Concluído"));
        QVERIFY(value(model, DownloadJobsModel::ErrorTextRole).toString().isEmpty());
        QVERIFY(!value(model, DownloadJobsModel::CanRetryImportRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::IndeterminateRole).toBool());
        QCOMPARE(value(model, DownloadJobsModel::ProgressRatioRole).toDouble(), 1.0);
        QCOMPARE(model.completedCount(), 1);
        QVERIFY(!model.retryImport(id));
        QCOMPARE(importer.calls, 2);
    }

    void typedFailuresHaveSafeActionableText_data() {
        QTest::addColumn<int>("error");
        const std::vector<DownloadFailure> errors{
            DownloadFailure::Unavailable,   DownloadFailure::Network,          DownloadFailure::Expired,
            DownloadFailure::Restricted,    DownloadFailure::UnsupportedMedia, DownloadFailure::NoAudio,
            DownloadFailure::LimitExceeded, DownloadFailure::Conversion,       DownloadFailure::Publication,
            DownloadFailure::Timeout,       DownloadFailure::InvalidResult,    DownloadFailure::SourceRejected};
        for (const auto error : errors)
            QTest::newRow(qPrintable(QString::number(static_cast<int>(error)))) << static_cast<int>(error);
    }

    void typedFailuresHaveSafeActionableText() {
        QFETCH(int, error);
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        QCOMPARE(service.submit(request()).error, DownloadSubmissionError::None);
        DownloadJobsModel model(service);
        service.tick(0);
        execution.update.state = DownloadExecutionState::Failed;
        execution.update.error = static_cast<DownloadFailure>(error);
        service.tick(1);
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("failed"));
        QCOMPARE(value(model, DownloadJobsModel::StatusTextRole).toString(), QStringLiteral("Falhou"));
        const auto text = value(model, DownloadJobsModel::ErrorTextRole).toString();
        QVERIFY(!text.isEmpty());
        QVERIFY(!text.contains(QStringLiteral("https:")));
        QVERIFY(!text.contains(QStringLiteral("private-token")));
        QVERIFY(!value(model, DownloadJobsModel::CanCancelRole).toBool());
        QVERIFY(!value(model, DownloadJobsModel::CanRetryImportRole).toBool());
        QVERIFY(value(model, DownloadJobsModel::OutputPathRole).toString().isEmpty());
        QCOMPARE(model.activeCount(), 0);
    }

    void sourceRefusalIsToldApartFromTheAppsOwnChecks() {
        const auto failureText = [](DownloadFailure error) {
            Execution execution;
            Importer importer;
            DownloadService service(execution, importer, "model");
            const auto submitted = service.submit(request()).error == DownloadSubmissionError::None;
            DownloadJobsModel model(service);
            service.tick(0);
            execution.update.state = DownloadExecutionState::Failed;
            execution.update.error = error;
            service.tick(1);
            model.refresh();
            return submitted ? value(model, DownloadJobsModel::ErrorTextRole).toString() : QString{};
        };
        const auto refused = failureText(DownloadFailure::SourceRejected);
        const auto restricted = failureText(DownloadFailure::Restricted);
        const auto invalid = failureText(DownloadFailure::InvalidResult);
        QVERIFY(!refused.isEmpty());
        QVERIFY2(refused.contains(QStringLiteral("recusou")), qPrintable(refused));
        QVERIFY2(restricted.contains(QStringLiteral("por segurança")), qPrintable(restricted));
        QVERIFY(refused != restricted);
        // The service must keep the new failure instead of collapsing it into an invalid result.
        QVERIFY(refused != invalid);
    }

    void failureTextsSayWhatToDo_data() {
        QTest::addColumn<int>("error");
        QTest::addColumn<QString>("expected");
        const auto row = [](const char* name, DownloadFailure error, const char16_t* text) {
            QTest::newRow(name) << static_cast<int>(error) << QString::fromUtf16(text);
        };
        row("unavailable", DownloadFailure::Unavailable,
            u"Os downloads não estão disponíveis agora. Tente novamente mais tarde.");
        row("network", DownloadFailure::Network, u"A conexão caiu. Confira a internet e escolha a mídia novamente.");
        row("expired", DownloadFailure::Expired, u"O link expirou. Atualize a página e escolha a mídia novamente.");
        row("restricted", DownloadFailure::Restricted,
            u"O RC Music bloqueou este download por segurança. Escolha outra mídia.");
        row("source rejected", DownloadFailure::SourceRejected,
            u"O site recusou o acesso ao áudio. O link pode ter expirado ou estar restrito; tente baixar novamente.");
        row("unsupported", DownloadFailure::UnsupportedMedia,
            u"Formato não compatível. Selecione outro áudio ou vídeo.");
        row("no audio", DownloadFailure::NoAudio, u"Este arquivo não contém áudio. Selecione outra mídia.");
        row("limit", DownloadFailure::LimitExceeded,
            u"O download passou de um limite. Confira o tamanho da mídia ou arquive downloads encerrados.");
        row("conversion", DownloadFailure::Conversion,
            u"Não foi possível converter o áudio em MP3. Selecione outra mídia.");
        row("publication", DownloadFailure::Publication,
            u"Não foi possível salvar o arquivo. Confira o espaço livre e a permissão da pasta de downloads.");
        row("import", DownloadFailure::Import,
            u"O MP3 está pronto, mas não entrou na fila. Tente adicionar novamente.");
        row("timeout", DownloadFailure::Timeout,
            u"O download excedeu o tempo limite. Verifique a rede e tente novamente.");
        row("invalid result", DownloadFailure::InvalidResult,
            u"O arquivo baixado não passou na verificação. Escolha outra mídia.");
    }

    void failureTextsSayWhatToDo() {
        QFETCH(int, error);
        QFETCH(QString, expected);
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        QCOMPARE(service.submit(request()).error, DownloadSubmissionError::None);
        DownloadJobsModel model(service);
        service.tick(0);
        execution.update.state = DownloadExecutionState::Failed;
        execution.update.error = static_cast<DownloadFailure>(error);
        service.tick(1);
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::ErrorTextRole).toString(), expected);
    }

    void retryReasonsSayWhatToDo_data() {
        QTest::addColumn<int>("status");
        QTest::addColumn<QString>("expected");
        const auto row = [](const char* name, DownloadRetryStatus status, const char16_t* text) {
            QTest::newRow(name) << static_cast<int>(status) << QString::fromUtf16(text);
        };
        row("source unavailable", DownloadRetryStatus::SourceUnavailable,
            u"O link da mídia não foi guardado depois que o RC Music reiniciou. Envie o item novamente pelo "
            u"navegador.");
        row("recovery required", DownloadRetryStatus::RecoveryRequired,
            u"Revise os arquivos deste download antes de baixar novamente. Depois, se precisar, envie o item "
            u"novamente pelo navegador.");
        row("limit exceeded", DownloadRetryStatus::LimitExceeded,
            u"O histórico chegou a um limite. Arquive downloads encerrados antes de tentar novamente.");
        row("unavailable", DownloadRetryStatus::Unavailable,
            u"Espere as tarefas pendentes deste download terminarem para tentar novamente.");
    }

    void retryReasonsSayWhatToDo() {
        QFETCH(int, status);
        QFETCH(QString, expected);
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        const auto receipt = service.submit(request());
        QCOMPARE(receipt.error, DownloadSubmissionError::None);
        DownloadJobsModel model(service);
        model.setDownloadRetryStatuses(
            {{QString::fromStdString(receipt.job_ids[0]), static_cast<DownloadRetryStatus>(status)}});
        QCOMPARE(value(model, DownloadJobsModel::RetryDownloadReasonRole).toString(), expected);
    }

    void importFailedRetryReasonPointsToTheQueueRetry() {
        Execution execution;
        Importer importer;
        importer.accepted = false;
        DownloadService service(execution, importer, "model");
        const auto receipt = service.submit(request());
        const auto id = QString::fromStdString(receipt.job_ids[0]);
        DownloadJobsModel model(service);
        service.tick(0);
        execution.update.state = DownloadExecutionState::Published;
        execution.update.phase = DownloadPhase::Publishing;
        execution.update.completed_units = 1;
        execution.update.total_units = 1;
        execution.update.published_mp3 = finalPath();
        service.tick(1);
        model.refresh();
        QCOMPARE(value(model, DownloadJobsModel::StateRole).toString(), QStringLiteral("import_failed"));
        model.setDownloadRetryStatuses({{id, DownloadRetryStatus::NotFailed}});
        QCOMPARE(value(model, DownloadJobsModel::RetryDownloadReasonRole).toString(),
                 QStringLiteral("O MP3 já está pronto e pode ir para a fila sem baixar outra vez."));
        const auto role = model.roleNames().key("downloadInformation", -1);
        // The information names the action the card offers.
        const auto information = value(model, role).toString().split(QLatin1Char{'\n'});
        QVERIFY2(information.contains(QStringLiteral("Recuperação: adicionar à fila")),
                 qPrintable(information.join(QLatin1Char{'\n'})));
    }

    void reviewAndValidationTextsNeverSayImport() {
        const auto saysImport = [](const QString& text) {
            return text.contains(QStringLiteral("importad")) || text.contains(QStringLiteral("preservad"));
        };
        for (const auto outcome :
             {DownloadRecoveryReviewOutcome::Unverified, DownloadRecoveryReviewOutcome::OwnedPartial,
              DownloadRecoveryReviewOutcome::CleanupCandidate, DownloadRecoveryReviewOutcome::PlannedWithoutFiles,
              DownloadRecoveryReviewOutcome::OwnedFinalCandidate, DownloadRecoveryReviewOutcome::Missing,
              DownloadRecoveryReviewOutcome::Conflict, DownloadRecoveryReviewOutcome::Unreadable,
              DownloadRecoveryReviewOutcome::HistoryMissing, DownloadRecoveryReviewOutcome::HistoryInvalid,
              DownloadRecoveryReviewOutcome::HistoryFuture, DownloadRecoveryReviewOutcome::Discarded,
              DownloadRecoveryReviewOutcome::DiscardIncomplete, DownloadRecoveryReviewOutcome::DiscardUnconfirmed,
              DownloadRecoveryReviewOutcome::PlannedClosureUnconfirmed}) {
            RecoveryModelHarness h;
            QVERIFY(h.restored);
            QVERIFY(h.reviewed(QStringLiteral("previous-1"), outcome));
            const auto text = value(h.model, DownloadJobsModel::ReviewTextRole).toString();
            QVERIFY2(!text.isEmpty() && !saysImport(text), qPrintable(text));
        }
        for (const auto outcome :
             {DownloadRecoveryValidationOutcome::Validated, DownloadRecoveryValidationOutcome::Unverified,
              DownloadRecoveryValidationOutcome::OwnedPartial, DownloadRecoveryValidationOutcome::Missing,
              DownloadRecoveryValidationOutcome::Conflict, DownloadRecoveryValidationOutcome::Unreadable,
              DownloadRecoveryValidationOutcome::HistoryMissing, DownloadRecoveryValidationOutcome::HistoryInvalid,
              DownloadRecoveryValidationOutcome::HistoryFuture, DownloadRecoveryValidationOutcome::InvalidMedia,
              DownloadRecoveryValidationOutcome::Timeout, DownloadRecoveryValidationOutcome::PublicationUnconfirmed}) {
            RecoveryModelHarness h;
            QVERIFY(h.restored);
            h.model.setValidationAvailable(true);
            QVERIFY(h.reviewed(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
            QVERIFY(h.model.beginValidation(QStringLiteral("previous-1")));
            QVERIFY(h.model.finishValidation(QStringLiteral("previous-1"), outcome));
            const auto text = value(h.model, DownloadJobsModel::ValidationTextRole).toString();
            QVERIFY2(!text.isEmpty() && !saysImport(text), qPrintable(text));
        }
        {
            // Released comes only after a release; ImportReady never reaches the model and shares Validated's text.
            RecoveryModelHarness h;
            QVERIFY(h.restored);
            h.model.setValidationAvailable(true);
            QVERIFY(h.reviewed(QStringLiteral("previous-1"), DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
            QVERIFY(h.model.beginValidation(QStringLiteral("previous-1")));
            QVERIFY(
                h.model.finishValidation(QStringLiteral("previous-1"), DownloadRecoveryValidationOutcome::Validated));
            QVERIFY(h.model.beginValidationRelease(QStringLiteral("previous-1")));
            QVERIFY(
                h.model.finishValidation(QStringLiteral("previous-1"), DownloadRecoveryValidationOutcome::Released));
            const auto text = value(h.model, DownloadJobsModel::ValidationTextRole).toString();
            QVERIFY2(!text.isEmpty() && !saysImport(text), qPrintable(text));
            QVERIFY(!h.model.finishValidation(QStringLiteral("previous-1"),
                                              DownloadRecoveryValidationOutcome::ImportReady));
        }
    }

    void recoveryTextsSayNothingWasDeleted_data() {
        QTest::addColumn<QString>("kind");
        QTest::addColumn<int>("outcome");
        QTest::addColumn<QString>("expected");
        QTest::newRow("review conflict")
            << QStringLiteral("review") << static_cast<int>(DownloadRecoveryReviewOutcome::Conflict)
            << QStringLiteral("Os arquivos não batem com o histórico. Nada foi apagado; não use este resultado como "
                              "um áudio validado. Você pode verificar novamente.");
        QTest::newRow("review unreadable")
            << QStringLiteral("review") << static_cast<int>(DownloadRecoveryReviewOutcome::Unreadable)
            << QStringLiteral("Não foi possível verificar os arquivos. Nada foi apagado; verifique o acesso às pastas "
                              "e tente novamente.");
        QTest::newRow("review history invalid")
            << QStringLiteral("review") << static_cast<int>(DownloadRecoveryReviewOutcome::HistoryInvalid)
            << QStringLiteral("O histórico de arquivos não pôde ser validado. Nada foi apagado; não remova os dados "
                              "para tentar recuperar este áudio.");
        QTest::newRow("review history future")
            << QStringLiteral("review") << static_cast<int>(DownloadRecoveryReviewOutcome::HistoryFuture)
            << QStringLiteral("O histórico de arquivos pertence a uma versão mais nova. Nada foi apagado; use uma "
                              "versão compatível do RC Music.");
        QTest::newRow("review unreadable while the review is unavailable")
            << QStringLiteral("unavailable") << static_cast<int>(DownloadRecoveryReviewOutcome::Unreadable)
            << QStringLiteral("Não foi possível verificar os arquivos. Reinicie o RC Music antes de tentar novamente. "
                              "Nada foi apagado.");
        QTest::newRow("validation unreadable")
            << QStringLiteral("validation") << static_cast<int>(DownloadRecoveryValidationOutcome::Unreadable)
            << QStringLiteral("Não foi possível validar o arquivo. Verifique o acesso às pastas e tente novamente; "
                              "nada foi adicionado à fila.");
    }
    void recoveryTextsSayNothingWasDeleted() {
        QFETCH(QString, kind);
        QFETCH(int, outcome);
        QFETCH(QString, expected);
        const auto id = QStringLiteral("previous-1");
        RecoveryModelHarness h;
        QVERIFY(h.restored);
        if (kind == QStringLiteral("validation")) {
            h.model.setValidationAvailable(true);
            QVERIFY(h.reviewed(id, DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
            QVERIFY(h.model.beginValidation(id));
            QVERIFY(h.model.finishValidation(id, static_cast<DownloadRecoveryValidationOutcome>(outcome)));
            QCOMPARE(value(h.model, DownloadJobsModel::ValidationTextRole).toString(), expected);
            return;
        }
        QVERIFY(h.reviewed(id, static_cast<DownloadRecoveryReviewOutcome>(outcome)));
        if (kind == QStringLiteral("unavailable"))
            h.model.setReviewUnavailable();
        QCOMPARE(value(h.model, DownloadJobsModel::ReviewTextRole).toString(), expected);
    }

    void reviewAndValidationTextsGiveTheExactNewGuidance() {
        const auto id = QStringLiteral("previous-1");
        const auto validated = [&](RecoveryModelHarness& h) {
            h.model.setValidationAvailable(true);
            h.model.setRecoveredImportAvailable(true);
            QVERIFY(h.reviewed(id, DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
            QVERIFY(h.model.beginValidation(id));
            QVERIFY(h.model.finishValidation(id, DownloadRecoveryValidationOutcome::Validated));
        };
        const auto validationText = [](RecoveryModelHarness& h) {
            return value(h.model, DownloadJobsModel::ValidationTextRole).toString();
        };
        const auto reviewText = [](RecoveryModelHarness& h) {
            return value(h.model, DownloadJobsModel::ReviewTextRole).toString();
        };
        {
            RecoveryModelHarness h;
            QVERIFY(h.restored);
            h.model.setValidationAvailable(true);
            QVERIFY(h.reviewed(id, DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
            QVERIFY(h.model.beginValidation(id));
            QCOMPARE(validationText(h),
                     QStringLiteral("Validando o MP3 local; nada será adicionado à fila nem alterado."));
        }
        {
            RecoveryModelHarness h;
            QVERIFY(h.restored);
            validated(h);
            QCOMPARE(validationText(h),
                     QStringLiteral("MP3 validado, mas ainda fora da fila. Quando terminar, use Liberar validação; "
                                    "isso não adiciona nem apaga o arquivo."));
            QVERIFY(h.model.beginValidationRelease(id));
            QCOMPARE(validationText(h), QStringLiteral("Liberando a validação e os arquivos…"));
            QVERIFY(h.model.finishValidation(id, DownloadRecoveryValidationOutcome::Released));
            QCOMPARE(validationText(h),
                     QStringLiteral("Validação liberada. O arquivo não foi adicionado à fila nem apagado."));
        }
        {
            RecoveryModelHarness h;
            QVERIFY(h.restored);
            validated(h);
            QVERIFY(h.model.beginRecoveredImportPreparation(id));
            QVERIFY(h.model.beginRecoveredImportHandoff(id));
            QVERIFY(h.model.finishRecoveredImport(id, DownloadImportState::Pending));
            QCOMPARE(validationText(h), QStringLiteral("Adicionando à fila…"));
        }
        {
            RecoveryModelHarness h;
            QVERIFY(h.restored);
            validated(h);
            QVERIFY(h.model.beginRecoveredImportPreparation(id));
            QVERIFY(h.model.beginRecoveredImportHandoff(id));
            QVERIFY(h.model.finishRecoveredImport(id, DownloadImportState::Failed));
            QCOMPARE(validationText(h),
                     QStringLiteral("Não foi possível confirmar que a faixa entrou na fila. Tente adicionar "
                                    "novamente; ela não será duplicada."));
        }
        {
            RecoveryModelHarness h;
            QVERIFY(h.restored);
            h.model.setDiscardSupported(true);
            QVERIFY(h.reviewed(id, DownloadRecoveryReviewOutcome::OwnedPartial));
            QCOMPARE(reviewText(h),
                     QStringLiteral("Arquivos parciais encontrados e mantidos. Não há áudio pronto para adicionar; "
                                    "escolha a mídia novamente se precisar."));
            QVERIFY(h.model.beginReview(id, DownloadRecoveryReviewAction::DiscardPartials));
            QCOMPARE(reviewText(h),
                     QStringLiteral("Encerrando a recuperação. Os temporários deste download que ainda existirem "
                                    "podem ser apagados."));
        }
        {
            RecoveryModelHarness h;
            QVERIFY(h.restored);
            QVERIFY(h.reviewed(id, DownloadRecoveryReviewOutcome::OwnedFinalCandidate));
            QCOMPARE(reviewText(h),
                     QStringLiteral("Arquivo final encontrado, ainda não validado nem adicionado à fila. Nada foi "
                                    "alterado."));
        }
        {
            RecoveryModelHarness h;
            QVERIFY(h.restored);
            QVERIFY(h.reviewed(id, DownloadRecoveryReviewOutcome::DiscardIncomplete));
            QCOMPARE(reviewText(h),
                     QStringLiteral("Nem todos os temporários foram apagados; parte pode ter sido removida. O MP3 "
                                    "final não é apagado. Verifique novamente antes de outra tentativa."));
        }
        {
            RecoveryModelHarness h;
            QVERIFY(h.restored);
            QVERIFY(h.reviewed(id, DownloadRecoveryReviewOutcome::DiscardUnconfirmed));
            QCOMPARE(reviewText(h),
                     QStringLiteral("O descarte não foi registrado no histórico. Alguns temporários podem ter sido "
                                    "apagados; o MP3 final não é apagado. Não dá para garantir que o histórico foi "
                                    "salvo."));
        }
    }

    void safeBoundsLiteralTitlesAndNoReadSideEffects() {
        Execution execution;
        Importer importer;
        DownloadService service(execution, importer, "model");
        const std::string title = "<img src=x onerror=alert(1)> & música";
        QCOMPARE(service.submit(request(request_id, title)).error, DownloadSubmissionError::None);
        DownloadJobsModel model(service);
        DownloadJobsModel other(service);
        QCOMPARE(value(model, DownloadJobsModel::TitleRole).toString(), QString::fromStdString(title));
        const auto roles = model.roleNames();
        QVERIFY(!model.data({}).isValid());
        QVERIFY(!model.data(model.index(-1, 0)).isValid());
        QVERIFY(!model.data(model.index(1, 0)).isValid());
        QVERIFY(!model.data(model.index(0, 1)).isValid());
        QVERIFY(!model.data(other.index(0, 0), DownloadJobsModel::TitleRole).isValid());
        QVERIFY(!model.data(model.index(0, 0), Qt::UserRole + 500).isValid());
        QCOMPARE(model.rowCount(model.index(0, 0)), 0);
        for (int pass = 0; pass < 3; ++pass) {
            model.refresh();
            for (auto role = roles.cbegin(); role != roles.cend(); ++role) {
                const auto visible = value(model, role.key()).toString();
                QVERIFY(!visible.contains(QStringLiteral("private-token")));
                QVERIFY(!visible.contains(QStringLiteral("https://media.example.test")));
            }
        }
        QVERIFY(!model.cancel(QString{}));
        QVERIFY(!model.retryImport(QString{}));
        QCOMPARE(execution.starts, 0);
        QCOMPARE(execution.polls, 0);
        QCOMPARE(execution.cancellations, 0);
        QCOMPARE(importer.calls, 0);
    }
};

QTEST_APPLESS_MAIN(DownloadJobsModelTests)
#include "DownloadJobsModelTests.moc"
