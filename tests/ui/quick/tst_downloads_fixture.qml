import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0

// Pins the Activity page as the frozen M0 fixture shows it: the page dialog
// with its own close button, the filter buttons, the full row buttons and the
// plain consent popups.
TestCase {
    id: testCase
    name: "DownloadsFixture"
    when: windowShown
    property var shell
    readonly property var backend: downloadsBackend

    ListModel {
        id: jobs
    }
    QtObject {
        id: downloadsBackend
        property string archiveConsentToken: ""
        property int archiveRequests: 0
        property int archives: 0
        property bool canArchiveSettled: false
        property bool canCloseAfterFinalSaveFailure: false
        property bool canRetryAdmission: false
        property bool canRetryArchive: false
        property bool canRetryFinalSave: false
        property bool canRetryStartup: false
        property bool canRenewNamespace: false
        property string downloadDirectoryText: "C:/Músicas"
        property bool downloadDirectoryPending: false
        property string downloadDirectoryStatus: ""
        property var jobsModel: jobs
        property var downloadRetries: []
        property var reviewedIds: []
        property var copiedIds: []
        property string historyCapacityText: ""
        property string statusText: "Downloads disponíveis"
        property string warningText: ""

        function downloadInformation(jobId) {
            return "ID: " + jobId + "\nEstado: failed";
        }
        function copyDownloadInformation(jobId) {
            copiedIds = copiedIds.concat([jobId]);
            return true;
        }
        function openDownloadDirectory() {
            return true;
        }
        function retryDownload(jobId) {
            downloadRetries = downloadRetries.concat([jobId]);
            return true;
        }
        function reviewFiles(jobId) {
            reviewedIds = reviewedIds.concat([jobId]);
            return true;
        }
        function requestArchiveConfirmation() {
            archiveConsentToken = "archive-" + ++archiveRequests;
            return true;
        }
        function cancelArchiveConfirmation(token) {
            if (archiveConsentToken === token)
                archiveConsentToken = "";
        }
        function confirmArchive(token) {
            if (!canArchiveSettled || archiveConsentToken !== token)
                return false;
            ++archives;
            archiveConsentToken = "";
            canArchiveSettled = false;
            return true;
        }
    }
    Component {
        id: shellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testPlayerPresenter // qmllint disable unqualified
            downloads: testCase.backend
        }
    }
    function addJob(jobId, state, status, canRetryDownload, canReviewFiles) {
        jobs.append({
            "jobId": jobId,
            "title": "Áudio " + jobId,
            "state": state,
            "statusText": status,
            "completedUnits": 3,
            "totalUnits": 10,
            "indeterminate": false,
            "progressRatio": 0.3,
            "errorText": "",
            "canCancel": false,
            "canRetryImport": false,
            "canRetryDownload": canRetryDownload,
            "retryDownloadReason": "",
            "canReviewFiles": canReviewFiles,
            "canDiscardPartials": false,
            "recoveryWithoutFiles": false,
            "canValidateMedia": false,
            "canImportRecovered": false,
            "canReleaseValidation": false,
            "canRemove": false,
            "reviewText": "",
            "reviewBusy": false,
            "validationText": "",
            "validationBusy": false
        });
    }
    function init() {
        jobs.clear();
        addJob("failed-a", "failed", "Falhou", true, false);
        addJob("interrupted-b", "interrupted", "Interrompido", false, true);
        addJob("completed-c", "completed", "Concluído", false, false);
        backend.canArchiveSettled = true;
        backend.archiveConsentToken = "";
        backend.archives = 0;
        backend.downloadRetries = [];
        backend.reviewedIds = [];
        backend.copiedIds = [];
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 900;
        shell.height = 700;
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
    }
    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        wait(0);
    }
    function openPage() {
        const opener = findChild(shell, "downloads");
        verify(opener && opener.visible);
        mouseClick(opener);
        const dialog = findChild(findChild(shell, "downloads-panel"), "legacy-page-dialog");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        return dialog;
    }
    function openedDialog(name) {
        const dialog = findChild(shell, name);
        verify(dialog);
        tryCompare(dialog, "opened", true);
        return dialog;
    }
    function rowControl(rowIndex, name) {
        const list = findChild(shell, "downloads-list");
        verify(list);
        tryVerify(function () {
            return list.itemAtIndex(rowIndex) !== null;
        });
        return findChild(list.itemAtIndex(rowIndex), name);
    }
    function test_fixtureOpensTheLegacyDialog() {
        const dialog = openPage();
        verify(dialog.visible);
        const close = findChild(shell, "downloads-close");
        verify(close);
        compare(close.text, "✕");
        verify(findChild(shell, "downloads-open-folder"));
        const names = ["all", "errors", "completed", "queued", "active"];
        for (let index = 0; index < names.length; ++index)
            verify(findChild(shell, "downloads-filter-" + names[index]), names[index]);
        const retry = rowControl(0, "download-retry");
        verify(retry && retry.visible);
        const review = rowControl(1, "download-review-files");
        verify(review && review.visible);
        const information = rowControl(0, "download-information");
        verify(information && information.visible);
    }
    function test_fixtureConfirmationsStillUseTheLegacyPopup() {
        openPage();
        const archive = findChild(shell, "downloads-archive");
        verify(archive && archive.visible);
        mouseClick(archive);
        const confirmation = openedDialog("downloads-archive-confirmation");
        verify(findChild(shell, "downloads-cancel-archive"));
        const token = backend.archiveConsentToken;
        verify(token.length > 0);
        mouseClick(findChild(shell, "downloads-confirm-archive"));
        compare(backend.archives, 1);
        tryCompare(confirmation, "visible", false);
        tryVerify(function () {
            return findChild(shell, "downloads-close").activeFocus;
        });
    }
    function test_fixtureInformationCopies() {
        openPage();
        const information = rowControl(0, "download-information");
        mouseClick(information);
        const dialog = openedDialog("download-information-dialog");
        compare(findChild(shell, "download-information-text").text, backend.downloadInformation("failed-a"));
        mouseClick(findChild(shell, "download-copy-information"));
        compare(backend.copiedIds, ["failed-a"]);
        verify(findChild(shell, "download-copy-feedback").text.length > 0);
        mouseClick(findChild(shell, "download-information-close"));
        tryCompare(dialog, "visible", false);
        tryVerify(function () {
            return information.activeFocus;
        });
    }
    function test_fixtureCancelingTheArchiveReturnsFocusToTheArchiveButton() {
        openPage();
        const archive = findChild(shell, "downloads-archive");
        verify(archive && archive.visible);
        mouseClick(archive);
        const confirmation = openedDialog("downloads-archive-confirmation");
        mouseClick(findChild(shell, "downloads-cancel-archive"));
        tryCompare(confirmation, "visible", false);
        compare(backend.archives, 0);
        tryVerify(function () {
            return archive.activeFocus;
        });
        // The panel moves the focus again in a deferred call after the popup closes.
        wait(0);
        verify(waitForPolish(shell));
        verify(archive.activeFocus);
    }
    function test_fixtureAttentionDoesNotMoveTheFocus() {
        openPage();
        const panel = findChild(shell, "downloads-panel");
        verify(panel && panel.content);
        tryVerify(function () {
            return findChild(shell, "downloads-close").activeFocus;
        });
        const before = shell.activeFocusItem;
        compare(panel.content.focusAttention(), false);
        compare(shell.activeFocusItem, before);
    }
    // The exit consent asks its question and names its action without the menu's ellipsis.
    function test_fixtureExitConfirmationAsksAndNamesItsAction() {
        backend.canCloseAfterFinalSaveFailure = true;
        openPage();
        mouseClick(findChild(shell, "downloads-close-without-save"));
        const confirmation = openedDialog("downloads-exit-confirmation");
        compare(confirmation.contentItem.Accessible.name, "Sair sem salvar o histórico?");
        compare(findChild(shell, "downloads-confirm-close-without-save").text, "Sair sem salvar");
        mouseClick(findChild(shell, "downloads-cancel-close-without-save"));
        tryCompare(confirmation, "visible", false);
        backend.canCloseAfterFinalSaveFailure = false;
    }
    function test_fixtureCloseReturnsFocusToTheSidebar() {
        const dialog = openPage();
        mouseClick(findChild(shell, "downloads-close"));
        tryCompare(dialog, "visible", false);
        tryVerify(function () {
            return findChild(shell, "downloads").activeFocus;
        });
    }
}
