pragma ComponentBehavior: Bound

import QtQuick
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase

    property var downloads
    readonly property var scenarioFactory: testScenarioDriver // qmllint disable unqualified
    property var scenario: null
    property var driver: null
    property var presenter: null
    property var shell

    function addJob(jobId, state, status, canCancel, canRetryImport, indeterminate, progress) {
        jobs.append({
            "jobId": jobId,
            "title": "Áudio " + jobId,
            "state": state,
            "statusText": status,
            "completedUnits": 3,
            "totalUnits": 10,
            "indeterminate": indeterminate,
            "progressRatio": progress,
            "errorText": "",
            "canCancel": canCancel,
            "canRetryImport": canRetryImport,
            "canRetryDownload": false,
            "retryDownloadReason": "",
            "canReviewFiles": false,
            "canDiscardPartials": false,
            "recoveryWithoutFiles": false,
            "canValidateMedia": false,
            "canImportRecovered": false,
            "canReleaseValidation": false,
            "reviewText": "",
            "reviewBusy": false,
            "validationText": "",
            "validationBusy": false,
            "outputPath": "C:/private/never-show-me.mp3",
            "url": "https://private.invalid/never-show-me?token=secret"
        });
    }
    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        wait(0);
        downloads = null;
        if (driver)
            driver.setHighContrast(false, false);
        if (scenario)
            verify(scenarioFactory.releaseDownloadsScenario(scenario));
        scenario = null;
        driver = null;
        presenter = null;
    }
    function init() {
        scenario = scenarioFactory.createDownloadsScenario();
        verify(scenario);
        driver = scenario.driver;
        presenter = scenario.presenter;
        verify(driver && presenter);
        verify(!presenter.exiting && !presenter.exitCommitted, "Each case starts with a fresh lifecycle");
        compare(scenario.localExitCalls(), 0);
        driver.resetLocalScenario();
        driver.setHighContrast(false, false);
        jobs.clear();
        libraryLedger.downloadJobs = ["in-library"];
        jobs.cancelledIds = [];
        jobs.retriedIds = [];
        downloads = createTemporaryObject(bindingComponent, testCase);
        verify(downloads);
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
    }
    function inside(item, ancestor) {
        while (item) {
            if (item === ancestor)
                return true;
            item = item.parent;
        }
        return false;
    }
    // The options are Repeater delegates: findChild reaches them only through their row.
    function filterOption(index) {
        return findChild(findChild(shell, "downloads-filters"), "downloads-filters-" + index);
    }
    function clickVisible(item) {
        const page = findChild(shell, "downloads-panel");
        if (page && page.embedded) {
            page.revealFocusedItem(item);
            verify(waitForPolish(shell));
            const point = item.mapToItem(shell.contentItem, 0, 0);
            verify(point.x >= 0 && point.y >= 0);
            verify(point.x + item.width <= shell.width + 1);
            verify(point.y + item.height <= findChild(shell, "player-footer").y + 1 || !inside(item, page.contentItem));
        }
        mouseClick(item);
    }
    function openDownloads() {
        verify(shell.downloads !== undefined, "Main must expose an optional downloads binding");
        shell.downloads = downloads;
        const opener = findChild(shell, "downloads");
        verify(opener && opener.visible && opener.enabled, "The optional binding must expose Downloads");
        compare(opener.Accessible.name, "Atividade");
        opener.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const panel = findChild(shell, "downloads-panel");
        verify(panel);
        tryVerify(function () {
            return panel.opened;
        });
        verify(waitForPolish(shell));
        return panel;
    }
    function rowAt(index) {
        const list = findChild(shell, "downloads-list");
        verify(list);
        list.positionViewAtIndex(index, ListView.Contain);
        verify(waitForPolish(shell));
        tryVerify(function () {
            return list.itemAtIndex(index) !== null;
        });
        return list.itemAtIndex(index);
    }
    function test_auroraRowsSitOnTheCanvasWithAThinProgressBar() {
        addJob("active", "downloading", "Baixando", true, false, false, 0.5);
        const panel = openDownloads();
        verify(panel.embedded);
        const row = rowAt(0);
        findChild(shell, "downloads-open-folder").forceActiveFocus(Qt.TabFocusReason);
        const card = findChild(row, "download-row-background");
        verify(card);
        compare(card.border.width, 0, "a job is a list item, not a bordered card");
        compare(card.color.a, 0);
        const divider = findChild(row, "download-row-divider");
        verify(divider && divider.visible);
        verify(Qt.colorEqual(divider.color, shell.uiContract.dividerColor));
        const title = findChild(row, "download-title");
        compare(title.font.family, shell.uiContract.headingFontFamily);
        compare(title.font.pixelSize, shell.uiContract.typeSubtitle);
        const progress = findChild(row, "download-progress");
        compare(progress.height, 4);
        compare(progress.background.border.width, 0);
        verify(Qt.colorEqual(progress.background.color, shell.uiContract.dividerColor));
    }
    function test_failedDownloadRetryUsesOnlyCurrentExactRowIdentity() {
        addJob("failed-a", "failed", "Falhou", false, false, false, 0);
        jobs.setProperty(0, "canRetryDownload", true);
        jobs.setProperty(0, "retryDownloadReason", "Uma nova tentativa será salva antes de iniciar.");
        const panel = openDownloads();
        const row = rowAt(0);
        const retry = findChild(row, "download-retry");
        verify(retry && retry.visible && retry.enabled, "Failed downloads need a distinct retry action");
        verifyTarget(retry);
        compare(retry.Accessible.name, "Tentar novamente");
        retry.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(downloads.downloadRetries, ["failed-a"]);
        jobs.setProperty(0, "canRetryDownload", false);
        retry.clicked();
        compare(downloads.downloadRetries.length, 1);
        verify(findChild(row, "download-retry-reason").text.length > 0);
        const old = downloads;
        const replacement = createTemporaryObject(bindingComponent, testCase);
        shell.downloads = replacement;
        jobs.setProperty(0, "canRetryDownload", true);
        retry.clicked();
        compare(old.downloadRetries.length, 1);
        compare(replacement.downloadRetries.length, 0, "A retained delegate cannot act on a different owner");
        panel.close();
    }
    function test_informationIsSelectablePlainTextWithKeyboardCopyFeedback() {
        addJob("history-a", "failed", "Falhou", false, false, false, 0);
        jobs.setProperty(0, "retryDownloadReason", "Envie este item novamente pelo navegador.");
        openDownloads();
        const row = rowAt(0);
        const information = findChild(row, "download-information");
        verify(information && information.visible && information.enabled, "History needs selectable/copyable information");
        information.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const dialog = findChild(shell, "download-information-dialog");
        const text = findChild(shell, "download-information-text");
        const copy = findChild(shell, "download-copy-information");
        const close = findChild(shell, "download-information-close");
        tryCompare(dialog, "opened", true);
        tryCompare(text, "activeFocus", true);
        compare(text.textFormat, TextEdit.PlainText);
        verify(text.readOnly && text.selectByMouse && text.activeFocusOnTab);
        compare(text.text, downloads.downloadInformation("history-a"));
        keyClick(Qt.Key_A, Qt.ControlModifier);
        compare(text.selectedText, text.text);
        verify(!text.text.includes("never-show-me"));
        keyClick(Qt.Key_Tab);
        tryCompare(copy, "activeFocus", true);
        verifyTarget(copy);
        keyClick(Qt.Key_Return);
        compare(downloads.copiedIds, ["history-a"]);
        const feedback = findChild(shell, "download-copy-feedback");
        compare(feedback.text, "Informações copiadas.");
        compare(feedback.textFormat, Text.PlainText);
        downloads.copyAccepted = false;
        keyClick(Qt.Key_Return);
        compare(feedback.text, "Não foi possível copiar as informações.");
        keyClick(Qt.Key_Tab);
        tryCompare(close, "activeFocus", true);
        keyClick(Qt.Key_Escape);
        tryCompare(information, "activeFocus", true);
        verify(!dialog.visible);
        compare(presenter.playbackState, PlayerPresenter.Unloaded);
    }
    function test_informationRevokesRemovedHistoryAndChangedBackend() {
        addJob("history-a", "failed", "Falhou", false, false, false, 0);
        openDownloads();
        const information = findChild(rowAt(0), "download-information");
        verify(information);
        clickVisible(information);
        const dialog = findChild(shell, "download-information-dialog");
        const copy = findChild(shell, "download-copy-information");
        tryCompare(dialog, "opened", true);
        jobs.clear();
        tryCompare(dialog, "visible", false);
        copy.clicked();
        compare(downloads.copiedIds.length, 0);
        addJob("history-b", "failed", "Falhou", false, false, false, 0);
        const replacementRow = rowAt(0);
        compare(replacementRow.jobId, "history-b");
        verify(replacementRow.validationIdentityCurrent(), "New history must have a current delegate identity");
        const replacementInformation = findChild(replacementRow, "download-information");
        verify(replacementInformation.enabled, "New history must enable information");
        verifyTarget(replacementInformation);
        clickVisible(replacementInformation);
        tryCompare(dialog, "opened", true);
        const old = downloads;
        shell.downloads = createTemporaryObject(bindingComponent, testCase);
        tryCompare(dialog, "visible", false);
        copy.clicked();
        compare(old.copiedIds.length, 0);
        compare(shell.downloads.copiedIds.length, 0);
    }
    function test_absentBindingPreservesLocalPlayer() {
        compare(shell.downloads, null, "Downloads must be absent by default");
        const list = findChild(shell, "downloads-list");
        verify(list);
        compare(list.backtabItem, findChild(shell, "focus-relay-before"), "Hidden optional panels must still have a defined focus target");
        const opener = findChild(shell, "downloads");
        verify(!opener || !opener.visible);
        verify(findChild(shell, "preferences").visible);
        verify(findChild(shell, "open-audio").enabled);
        verify(shell.windowShortcutsEnabled);
        compare(presenter.playbackState, PlayerPresenter.Unloaded);
    }
    function test_openDownloadsFolderUsesCurrentBackendAndReportsFailure() {
        const panel = openDownloads();
        const openFolder = findChild(shell, "downloads-open-folder");
        verifyTarget(openFolder);
        compare(openFolder.Accessible.name, "Abrir pasta de downloads");
        verify(openFolder.visible && openFolder.enabled);
        // The page opens on its first action: there is no close button to start from.
        tryCompare(openFolder, "activeFocus", true);
        keyClick(Qt.Key_Return);
        compare(downloads.folderOpens, 1);
        verify(panel.opened);
        compare(presenter.playbackState, PlayerPresenter.Unloaded);

        downloads.downloadDirectoryPending = true;
        tryCompare(openFolder, "enabled", false);
        openFolder.clicked();
        compare(downloads.folderOpens, 1);
        downloads.downloadDirectoryPending = false;
        tryCompare(openFolder, "enabled", true);
        downloads.downloadDirectoryProblem = true;
        downloads.downloadDirectoryStatus = "Não foi possível abrir a pasta de downloads.";
        const feedback = findChild(shell, "downloads-folder-feedback");
        tryCompare(feedback, "visible", true);
        compare(findChild(feedback, "feedback-text").textFormat, Text.PlainText);
        compare(findChild(feedback, "feedback-text").text, downloads.downloadDirectoryStatus);
        compare(feedback.Accessible.name, downloads.downloadDirectoryStatus);
        // The tone follows the outcome the binding reports, never the words of the message.
        compare(feedback.tone, AuroraFeedback.Error);
        compare(findChild(feedback, "feedback-icon").iconName, "warning-circle");
        verify(Qt.colorEqual(findChild(feedback, "feedback-text").color, shell.uiContract.errorColor), String(findChild(feedback, "feedback-text").color));
        downloads.downloadDirectoryProblem = false;
        downloads.downloadDirectoryStatus = "Pasta definida para os próximos downloads.";
        tryCompare(feedback, "tone", AuroraFeedback.Success);
        compare(findChild(feedback, "feedback-icon").iconName, "check-circle");
        verify(Qt.colorEqual(findChild(feedback, "feedback-text").color, shell.uiContract.successColor), String(findChild(feedback, "feedback-text").color));
        downloads.downloadDirectoryText = "";
        tryCompare(openFolder, "visible", false);
    }
    function test_historyCapacityReportsExactCountersAtMinimumWindow() {
        downloads.historyCapacityText = "Histórico: 3/64 pedidos · 5/128 itens · 2048/1048576 bytes de pedidos";
        const panel = openDownloads();
        const capacity = findChild(shell, "downloads-capacity");
        verify(capacity, "Downloads must expose the retained history usage and limits");
        verify(capacity.visible);
        compare(capacity.text, downloads.historyCapacityText);
        compare(capacity.textFormat, Text.PlainText);
        compare(capacity.wrapMode, Text.Wrap);
        compare(capacity.Accessible.role, Accessible.StaticText);
        compare(capacity.Accessible.name, capacity.text);
        downloads.historyCapacityText = "Histórico: 64/64 pedidos · 128/128 itens · 1048576/1048576 bytes de pedidos";
        tryCompare(capacity, "text", downloads.historyCapacityText);
        verify(waitForPolish(shell));
        verify(panel.width <= 672 && panel.height <= 472);
        const position = capacity.mapToItem(shell.contentItem, 0, 0);
        verify(position.x >= 0 && position.y >= 0);
        verify(position.x + capacity.width <= shell.width + 0.5);
        verify(position.y + capacity.height <= shell.height + 0.5);
        verify(capacity.height >= capacity.implicitHeight);
        verifyTarget(findChild(shell, "downloads-open-folder"));
    }
    function test_historyCapacityHiddenWhenUnavailable() {
        openDownloads();
        const capacity = findChild(shell, "downloads-capacity");
        verify(capacity);
        verify(!capacity.visible);
        shell.downloads = {
            "statusText": "Downloads disponíveis",
            "warningText": "",
            "canCloseAfterFinalSaveFailure": false,
            "canRetryAdmission": false,
            "canRetryFinalSave": false,
            "canRetryStartup": false,
            "canRenewNamespace": false,
            "jobsModel": jobs
        };
        verify(waitForPolish(shell));
        compare(capacity.text, "");
        verify(!capacity.visible, "Backends without capacity support must keep the existing panel usable");
    }
    function test_archiveConfirmationStartsOnlyFromCurrentConsent() {
        const panel = openDownloads();
        const action = findChild(shell, "downloads-archive");
        verify(action, "Downloads must expose the conditional archive action");
        verify(!action.visible);
        downloads.canArchiveSettled = true;
        verifyTarget(action);
        tryCompare(findChild(shell, "downloads-open-folder"), "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(filterOption(0), "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(function () {
            return action.activeFocus;
        });
        keyClick(Qt.Key_Return);
        const confirmation = findChild(shell, "downloads-archive-confirmation");
        const cancel = findChild(shell, "downloads-cancel-archive");
        const confirm = findChild(shell, "downloads-confirm-archive");
        tryVerify(function () {
            return confirmation.opened && cancel.activeFocus;
        });
        compare(downloads.archives, 0);
        verify(visibleText(confirmation.contentItem).includes("fila"));
        verify(visibleText(confirmation.contentItem).includes("MP3"));
        verifyTarget(cancel);
        verifyTarget(confirm);
        verify(panel.width <= 672 && panel.height <= 472);
        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !confirmation.visible && action.activeFocus;
        });
        compare(downloads.archiveConsentToken, "");
        keyClick(Qt.Key_Return);
        tryVerify(function () {
            return confirmation.opened;
        });
        downloads.archiveConsentToken = "";
        tryVerify(function () {
            return !confirmation.visible;
        });
        compare(downloads.archives, 0);
        clickVisible(action);
        tryVerify(function () {
            return confirmation.opened;
        });
        clickVisible(confirm);
        compare(downloads.archives, 1);
        tryVerify(function () {
            return !confirmation.visible && !action.visible;
        });
    }
    function test_archiveSaveRetryUsesTheArchiveAction() {
        downloads.canRetryArchive = true;
        openDownloads();
        const action = findChild(shell, "downloads-archive");
        verifyTarget(action);
        verify(action.visible && action.enabled);
        verify(action.text.includes("novamente"));
        clickVisible(action);
        compare(downloads.archiveRetries, 1);
        compare(downloads.archives, 0);
        compare(downloads.finalSaveRetries, 0);
        compare(downloads.admissionRetries, 0);
        verify(!findChild(shell, "downloads-archive-confirmation").visible);
    }
    function test_archiveConfirmationDoesNotOpenAfterSynchronousPanelClose() {
        downloads.canArchiveSettled = true;
        const panel = openDownloads();
        downloads.onArchiveRequest = function () {
            panel.close();
        };
        clickVisible(findChild(shell, "downloads-archive"));
        tryVerify(function () {
            return !panel.visible;
        });
        verify(!findChild(shell, "downloads-archive-confirmation").visible);
        compare(downloads.archiveConsentToken, "");
        compare(downloads.archives, 0);
    }
    function test_finalSaveFailureRequiresExplicitSeparateConfirmation() {
        downloads.warningText = "Não foi possível salvar o histórico de downloads.";
        downloads.canCloseAfterFinalSaveFailure = true;
        openDownloads();
        const more = findChild(shell, "downloads-attention-more");
        verifyTarget(more);
        triggerAttentionItem("downloads-attention-menu-exit");
        compare(downloads.unsafeCloses, 0, "Opening the consent dialog is not consent");
        verify(!presenter.exiting, "Opening the consent dialog must not request exit");
        verify(!presenter.exitCommitted);
        compare(scenario.localExitCalls(), 0, "Opening consent must not exit the local platform");
        const confirmation = findChild(shell, "downloads-exit-confirmation");
        verify(confirmation);
        tryVerify(function () {
            return confirmation.opened;
        });
        verify(visibleText(confirmation.contentItem).includes("Sair sem salvar o histórico"));
        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !confirmation.visible;
        });
        compare(downloads.unsafeCloses, 0);
        verify(!presenter.exiting, "Cancelling consent must not request exit");
        verify(!presenter.exitCommitted);
        compare(scenario.localExitCalls(), 0, "Cancelling consent must not exit the local platform");
        // The consent came from the notice's ⋯: the focus goes back there.
        tryVerify(function () {
            return more.activeFocus;
        });
        triggerAttentionItem("downloads-attention-menu-exit");
        tryVerify(function () {
            return confirmation.opened;
        });
        const confirm = findChild(shell, "downloads-confirm-close-without-save");
        verifyTarget(confirm);
        clickVisible(confirm);
        compare(downloads.unsafeCloses, 1);
        verify(!downloads.exitObservedDuringAbandonment, "The owner must accept abandonment before a new exit intent");
        compare(downloads.exitCallsObservedDuringAbandonment, 0);
        verify(presenter.exiting, "A successful explicit choice must request actual app exit");
        verify(presenter.exitCommitted, "A successful explicit choice must commit actual app exit");
        compare(scenario.localExitCalls(), 1, "A successful explicit choice must exit the local platform exactly once");
    }
    function test_refusedHistoryAbandonmentDoesNotRequestExit() {
        downloads.acceptHistoryAbandonment = false;
        downloads.canCloseAfterFinalSaveFailure = true;
        openDownloads();
        triggerAttentionItem("downloads-attention-menu-exit");
        const confirmation = findChild(shell, "downloads-exit-confirmation");
        tryVerify(function () {
            return confirmation.opened;
        });
        clickVisible(findChild(shell, "downloads-confirm-close-without-save"));
        compare(downloads.unsafeCloses, 1);
        verify(!downloads.exitObservedDuringAbandonment);
        compare(downloads.exitCallsObservedDuringAbandonment, 0);
        verify(!presenter.exiting, "A refused abandonment must not request exit");
        verify(!presenter.exitCommitted);
        compare(scenario.localExitCalls(), 0, "A refused abandonment must not exit the local platform");
    }
    function test_finishedDownloadsSayWhereTheMp3Went() {
        addJob("in-library", "completed", "Concluído", false, false, false, 1);
        addJob("pending", "imported", "Adicionado à fila", false, false, false, 1);
        addJob("not-queued", "import_failed", "Baixado · falta adicionar à fila", false, true, false, 1);
        addJob("running", "downloading", "Baixando", true, false, false, 0.3);
        shell.library = libraryLedger;
        openDownloads();
        compare(findChild(rowAt(0), "download-destinations").text, "MP3 pronto · Na fila de reprodução · Na biblioteca");
        compare(findChild(rowAt(1), "download-destinations").text, "MP3 pronto · Na fila de reprodução · Biblioteca pendente");
        compare(findChild(rowAt(2), "download-destinations").text, "MP3 pronto · Biblioteca pendente");
        verify(!findChild(rowAt(3), "download-destinations").visible);
        libraryLedger.downloadJobs = ["in-library", "pending"];
        tryCompare(findChild(rowAt(1), "download-destinations"), "text", "MP3 pronto · Na fila de reprodução · Na biblioteca");
        shell.library = null;
        tryCompare(findChild(rowAt(0), "download-destinations"), "text", "MP3 pronto · Na fila de reprodução");
    }
    function shownJobIds() {
        const list = findChild(shell, "downloads-list");
        verify(waitForPolish(shell));
        const ids = [];
        for (let index = 0; index < list.count; ++index)
            ids.push(rowAt(index).jobId);
        return ids;
    }
    function test_activityFiltersByErrorsCompletedQueuedAndDownloading() {
        addJob("failed", "failed", "Falhou", false, false, false, 0);
        addJob("done", "completed", "Concluído", false, false, false, 1);
        addJob("waiting", "queued", "Aguardando", true, false, true, 0);
        addJob("running", "downloading", "Baixando", true, false, false, 0.3);
        addJob("imported", "imported", "Adicionado à fila", false, false, false, 1);
        addJob("stuck", "interrupted", "Interrompido · precisa de revisão", false, false, false, 0);
        addJob("broken-import", "import_failed", "Baixado · falta adicionar à fila", false, true, false, 1);
        addJob("converting", "converting", "Convertendo", true, false, true, 0);
        openDownloads();
        const options = [0, 1, 2, 3, 4].map(index => filterOption(index));
        const all = options[0];
        const errors = options[1];
        const completed = options[2];
        const queued = options[3];
        const active = options[4];
        for (const option of options)
            verifyTarget(option);
        compare(options.map(option => option.Accessible.name), ["Todos", "Com erro", "Concluídos", "Aguardando", "Baixando"]);
        verify(all.chosen);
        compare(shownJobIds().length, 8);

        clickVisible(errors);
        verify(errors.chosen && !all.chosen);
        compare(shownJobIds(), ["failed", "stuck", "broken-import"]);
        clickVisible(completed);
        compare(shownJobIds(), ["done", "imported"]);
        clickVisible(queued);
        compare(shownJobIds(), ["waiting"]);
        clickVisible(active);
        compare(shownJobIds(), ["running", "converting"]);

        // A job that changes state follows its new filter.
        jobs.setProperty(3, "state", "completed");
        tryCompare(findChild(shell, "downloads-list"), "count", 1);
        compare(shownJobIds(), ["converting"]);

        clickVisible(queued);
        jobs.setProperty(2, "state", "downloading");
        tryCompare(findChild(shell, "downloads-list"), "count", 0);
        compare(findChild(findChild(shell, "downloads-empty"), "empty-title").text, "Nenhum download aguardando.");
        clickVisible(errors);
        tryCompare(findChild(shell, "downloads-empty"), "visible", false);

        // Actions keep using the stable job ID of the filtered row.
        clickVisible(active);
        compare(shownJobIds(), ["waiting", "converting"]);
        const cancel = findChild(rowAt(1), "download-cancel");
        clickVisible(cancel);
        compare(jobs.cancelledIds, ["converting"]);

        clickVisible(all);
        compare(shownJobIds().length, 8);
    }
    function test_activityFiltersAreOneTabStopWithArrowKeys() {
        addJob("failed", "failed", "Falhou", false, false, false, 0);
        addJob("done", "completed", "Concluído", false, false, false, 1);
        addJob("waiting", "queued", "Aguardando", true, false, true, 0);
        const panel = openDownloads();
        const list = findChild(shell, "downloads-list");
        const filters = findChild(shell, "downloads-filters");
        verify(filters);
        compare(filters.label, "Filtrar atividade");
        compare(filters.options, ["Todos", "Com erro", "Concluídos", "Aguardando", "Baixando"]);
        compare(filters.Accessible.role, Accessible.Grouping);
        const option = index => filterOption(index);
        const openFolder = findChild(shell, "downloads-open-folder");
        openFolder.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(option(0), "activeFocus", true);
        // Only the chosen filter is a Tab stop.
        for (let index = 1; index < 5; ++index)
            verify(!option(index).activeFocusOnTab, "filter " + index);
        keyClick(Qt.Key_Right);
        tryCompare(option(1), "activeFocus", true);
        compare(panel.jobFilter, 1);
        compare(shownJobIds(), ["failed"]);
        keyClick(Qt.Key_Right);
        tryCompare(option(2), "activeFocus", true);
        compare(shownJobIds(), ["done"]);
        keyClick(Qt.Key_Right);
        tryCompare(option(3), "activeFocus", true);
        compare(shownJobIds(), ["waiting"]);
        keyClick(Qt.Key_Right);
        tryCompare(option(4), "activeFocus", true);
        compare(panel.jobFilter, 4);
        compare(shownJobIds().length, 0);
        compare(findChild(findChild(shell, "downloads-empty"), "empty-title").text, "Nenhum download em andamento.");
        keyClick(Qt.Key_Left);
        keyClick(Qt.Key_Left);
        keyClick(Qt.Key_Left);
        tryCompare(option(1), "activeFocus", true);
        compare(panel.jobFilter, 1);
        compare(shownJobIds(), ["failed"]);
        keyClick(Qt.Key_Tab);
        tryCompare(list, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(option(1), "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(openFolder, "activeFocus", true);
    }
    function test_importedHistoryIsFinalWithoutActionsOrFileCapability() {
        addJob("history", "imported", "Adicionado à fila", false, false, false, 1);
        openDownloads();
        const row = rowAt(0);
        compare(findChild(row, "download-status").text, "Adicionado à fila");
        compare(findChild(row, "download-progress").value, 1);
        verify(!findChild(row, "download-progress").indeterminate);
        const cancel = findChild(row, "download-cancel");
        const retry = findChild(row, "download-retry-import");
        verify(!cancel.visible || !cancel.enabled);
        verify(!retry.visible || !retry.enabled);
        verify(!visibleText(row).includes("never-show-me"));
        compare(jobs.cancelledIds.length, 0);
        compare(jobs.retriedIds.length, 0);
    }
    function test_interruptedFilesReviewUsesOnlyStableJobIdAndIsKeyboardAccessible() {
        addJob("interrupted-a", "interrupted", "Interrompido · precisa de revisão", false, false, false, 0.3);
        jobs.setProperty(0, "canReviewFiles", true);
        openDownloads();
        const row = rowAt(0);
        const review = findChild(row, "download-review-files");
        verifyTarget(review);
        compare(review.text, "Verificar arquivos");
        review.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(downloads.reviewedIds.length, 1);
        compare(downloads.reviewedIds[0], "interrupted-a");
        jobs.setProperty(0, "reviewBusy", true);
        jobs.setProperty(0, "canReviewFiles", false);
        jobs.setProperty(0, "reviewText", "Verificando arquivos locais; nada será alterado.");
        tryCompare(review, "enabled", false);
        verify(visibleText(row).includes("Verificando arquivos locais"));
        jobs.setProperty(0, "reviewBusy", false);
        jobs.setProperty(0, "canReviewFiles", true);
        jobs.setProperty(0, "reviewText", "Arquivo final encontrado, ainda não validado nem adicionado à fila.");
        tryCompare(review, "text", "Reverificar arquivos");
        verify(!visibleText(row).includes("never-show-me"));
        compare(jobs.cancelledIds.length, 0);
        compare(jobs.retriedIds.length, 0);
        compare(presenter.playbackState, PlayerPresenter.Unloaded);
        keyClick(Qt.Key_Tab);
        tryCompare(row.informationControl, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(function () {
            return !inside(shell.activeFocusItem, findChild(shell, "downloads-panel").contentItem);
        });
    }
    function test_partialDiscardRequiresSeparateConsentAndPreservesFinalAdvice() {
        addJob("partials-a", "interrupted", "Interrompido · precisa de revisão", false, false, false, 0.3);
        jobs.setProperty(0, "canReviewFiles", true);
        jobs.setProperty(0, "canDiscardPartials", true);
        jobs.setProperty(0, "reviewText", "Arquivos parciais encontrados e mantidos.");
        openDownloads();
        const discard = findChild(rowAt(0), "download-discard-partials");
        verifyTarget(discard);
        compare(discard.text, "Encerrar recuperação…");
        compare(discard.Accessible.name, discard.text);
        discard.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(downloads.discardedIds.length, 0);
        const popup = findChild(shell, "downloads-discard-confirmation");
        verify(popup);
        tryVerify(function () {
            return popup.opened;
        });
        const advice = visibleText(popup.contentItem);
        verify(advice.includes("MP3 final"));
        verify(advice.includes("temporários ainda presentes"));
        verify(advice.includes("arquivar o pedido"));
        compare(findChild(shell, "download-discard-advice").textFormat, Text.PlainText);
        compare(findChild(shell, "download-discard-cancel").Accessible.name, "Cancelar");
        verify(popup.x >= 0 && popup.y >= 0);
        verify(popup.x + popup.width <= shell.width && popup.y + popup.height <= shell.height);
        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !popup.visible;
        });
        compare(downloads.discardedIds.length, 0);
        compare(downloads.discardConsentToken, "");
        clickVisible(discard);
        tryVerify(function () {
            return popup.opened;
        });
        const confirm = findChild(shell, "download-discard-confirm");
        verifyTarget(confirm);
        compare(confirm.text, "Encerrar recuperação");
        compare(confirm.Accessible.name, confirm.text);
        clickVisible(confirm);
        compare(downloads.discardedIds.length, 1);
        compare(downloads.discardedIds[0], "partials-a");
        compare(presenter.playbackState, PlayerPresenter.Unloaded);
    }
    function test_plannedRecoveryExplainsThatConfirmationClosesTheRecord() {
        addJob("planned-a", "interrupted", "Interrompido", false, false, false, 0);
        jobs.setProperty(0, "canDiscardPartials", true);
        jobs.setProperty(0, "recoveryWithoutFiles", true);
        openDownloads();
        const discard = findChild(rowAt(0), "download-discard-partials");
        discard.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const popup = findChild(shell, "downloads-discard-confirmation");
        const cancel = findChild(shell, "download-discard-cancel");
        const confirm = findChild(shell, "download-discard-confirm");
        tryCompare(popup, "opened", true);
        tryCompare(cancel, "activeFocus", true);
        compare(findChild(shell, "download-discard-advice").text, "A verificação confirmou a ausência dos arquivos locais esperados. O RC Music fará uma nova verificação antes de registrar o encerramento. Depois de encerrar todos os itens, você poderá arquivar o pedido.");
        compare(downloads.discardedIds.length, 0);
        keyClick(Qt.Key_Tab);
        tryCompare(confirm, "activeFocus", true);
        keyClick(Qt.Key_Return);
        tryCompare(popup, "visible", false);
        compare(downloads.discardedIds.length, 1);
        compare(downloads.discardedIds[0], "planned-a");
        compare(downloads.archives, 0);
        compare(presenter.playbackState, PlayerPresenter.Unloaded);
    }
    function test_discardConsentCannotOpenAfterSynchronousCloseOrOwnerReplacement(data) {
        addJob("planned-a", "interrupted", "Interrompido", false, false, false, 0);
        jobs.setProperty(0, "canDiscardPartials", true);
        jobs.setProperty(0, "recoveryWithoutFiles", true);
        const panel = openDownloads();
        const original = downloads;
        const replacement = data.replaceOwner ? createTemporaryObject(bindingComponent, testCase) : null;
        if (replacement)
            verify(replacement.requestDiscardPartials("planned-a"));
        original.onDiscardRequest = function () {
            if (replacement) {
                downloads = replacement;
                shell.downloads = replacement;
            } else {
                panel.close();
            }
        };
        clickVisible(findChild(rowAt(0), "download-discard-partials"));
        verify(!findChild(shell, "downloads-discard-confirmation").visible);
        compare(original.discardConsentToken, "");
        compare(original.discardedIds.length, 0);
        if (replacement) {
            compare(replacement.discardConsentToken, "1");
            compare(replacement.discardedIds.length, 0);
        }
    }
    function test_discardConsentCannotOpenAfterSynchronousCloseOrOwnerReplacement_data() {
        return [
            {
                tag: "closed",
                replaceOwner: false
            },
            {
                tag: "replaced",
                replaceOwner: true
            }
        ];
    }
    function test_partialDiscardConsentCannotFollowAReplacedOwnerOrRevokedRevision() {
        addJob("partials-a", "interrupted", "Interrompido", false, false, false, 0);
        jobs.setProperty(0, "canDiscardPartials", true);
        openDownloads();
        clickVisible(findChild(rowAt(0), "download-discard-partials"));
        const popup = findChild(shell, "downloads-discard-confirmation");
        tryVerify(function () {
            return popup.opened;
        });
        const previous = downloads;
        previous.cancelDiscardPartialsConfirmation(previous.discardConsentJobId, previous.discardConsentToken);
        tryVerify(function () {
            return !popup.visible;
        });
        compare(previous.discardedIds.length, 0);
        clickVisible(findChild(rowAt(0), "download-discard-partials"));
        tryVerify(function () {
            return popup.opened;
        });
        const oldToken = previous.discardConsentToken;
        const replacement = createTemporaryObject(bindingComponent, testCase);
        verify(replacement);
        downloads = replacement;
        shell.downloads = replacement;
        tryVerify(function () {
            return !popup.visible;
        });
        compare(previous.discardConsentToken, "");
        verify(!previous.confirmDiscardPartials("partials-a", oldToken));
        compare(previous.discardedIds.length, 0);
        compare(replacement.discardedIds.length, 0);
    }
    function test_jobActionsUseCurrentStableIdsAndCapabilities() {
        addJob("cancel-a", "queued", "Aguardando", true, false, true, 0);
        addJob("retry-b", "import_failed", "Baixado · falta adicionar à fila", false, true, false, 1);
        openDownloads();
        const first = rowAt(0);
        const cancel = findChild(first, "download-cancel");
        verifyTarget(cancel);
        verify(cancel.enabled);
        clickVisible(cancel);
        compare(jobs.cancelledIds.length, 1);
        compare(jobs.cancelledIds[0], "cancel-a");
        jobs.remove(0);
        const second = rowAt(0);
        const retry = findChild(second, "download-retry-import");
        verifyTarget(retry);
        clickVisible(retry);
        compare(jobs.retriedIds.length, 1);
        compare(jobs.retriedIds[0], "retry-b");
        jobs.setProperty(0, "canRetryImport", false);
        tryVerify(function () {
            return !retry.visible || !retry.enabled;
        });
    }
    function test_pageFocusKeyboardAndReturnDoNotAffectPlayback() {
        driver.enqueueLocalSelection(["C:/Music/A.mp3", "C:/Music/B.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        addJob("active", "downloading", "Baixando", true, false, true, 0);
        const panel = openDownloads();
        verify(!panel.modal);
        compare(panel.contentItem.Accessible.role, Accessible.Pane);
        verify(!shell.windowShortcutsEnabled);
        verify(!findChild(shell, "source-drop-area").enabled);
        const first = findChild(shell, "downloads-open-folder");
        tryVerify(function () {
            return first.activeFocus;
        });
        const ring = findChild(first, "focus-ring");
        verify(ring && ring.visible && ring.border.width >= 3);
        let leftPage = false;
        for (let index = 0; index < 40; ++index) {
            keyClick(Qt.Key_Tab);
            if (!inside(shell.activeFocusItem, panel.contentItem)) {
                leftPage = true;
                break;
            }
        }
        verify(leftPage, "Tab must reach the persistent player instead of looping in a page");
        first.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Backtab);
        // Shift+Tab leaves the page for the header, the step before it in the Aurora order.
        tryCompare(findChild(shell, "theme-toggle"), "activeFocus", true);
        const list = findChild(shell, "downloads-list");
        // ListView is a focus scope; re-enter its navigation item rather than
        // restoring the last focused row action (the same target as the header).
        (list.currentItem || list).forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => shell.activeFocusItem === list || shell.activeFocusItem === list.currentItem);
        const pauses = driver.localPauseCount();
        const seeks = driver.localSeekCount();
        const loads = driver.localLoadCount();
        const volume = presenter.volume;
        const shuffle = presenter.shuffleQueueEnabled;
        const repeat = presenter.repeatQueueEnabled;
        [Qt.Key_Space, Qt.Key_M, Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down, Qt.Key_F1, Qt.Key_F2].forEach(function (key) {
            keyClick(key);
        });
        keyClick(Qt.Key_Right, Qt.ShiftModifier);
        keyClick(Qt.Key_Left, Qt.ShiftModifier);
        keyClick(Qt.Key_O, Qt.ControlModifier);
        keyClick(Qt.Key_Q, Qt.ControlModifier);
        verify(panel.visible);
        compare(driver.localPauseCount(), pauses);
        compare(driver.localSeekCount(), seeks);
        compare(driver.localLoadCount(), loads);
        compare(presenter.volume, volume);
        compare(presenter.shuffleQueueEnabled, shuffle);
        compare(presenter.repeatQueueEnabled, repeat);
        verify(!presenter.exiting && !presenter.selectingAudioFiles);
        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
        tryVerify(function () {
            return findChild(testCase.shell, "downloads").activeFocus;
        });
        verify(shell.windowShortcutsEnabled);
    }
    function test_keyboardShowsWhichVisibleDownloadOwnsItsActions() {
        addJob("cancel-first", "queued", "Aguardando", true, false, true, 0);
        addJob("retry-second", "import_failed", "Baixado · falta adicionar à fila", false, true, false, 1);
        openDownloads();
        const list = findChild(shell, "downloads-list");
        tryCompare(findChild(shell, "downloads-open-folder"), "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(filterOption(0), "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(list, "activeFocus", true);
        const first = rowAt(0);
        // Unfocused rows: no border on the Aurora canvas, a 1 px card in the legacy dialog.
        const restingBorder = findChild(shell, "downloads-panel").embedded ? 0 : 1;
        const second = rowAt(1);
        compare(first.children[0].border.width, 3);
        compare(second.children[0].border.width, restingBorder);
        compare(first.Accessible.role, Accessible.ListItem);
        compare(first.Accessible.focused, true);
        compare(first.Accessible.name, "Áudio cancel-first");
        compare(second.Accessible.focused, false);

        keyClick(Qt.Key_Down);
        tryCompare(list, "currentIndex", 1);
        compare(first.children[0].border.width, restingBorder);
        compare(second.children[0].border.width, 3);
        compare(first.Accessible.focused, false);
        compare(second.Accessible.focused, true);
        compare(second.Accessible.name, "Áudio retry-second");
        keyClick(Qt.Key_Tab);
        tryCompare(second.retryControl, "activeFocus", true);
        compare(second.Accessible.focused, false);
        keyClick(Qt.Key_Home);
        compare(list.currentIndex, 1);
        keyClick(Qt.Key_Return);
        compare(jobs.cancelledIds.length, 0);
        compare(jobs.retriedIds, ["retry-second"]);
    }
    function test_keyboardHomeAndEndReachDownloadsOutsideTheVisibleRows() {
        const count = 40;
        for (let index = 0; index < count; ++index)
            addJob("job-" + index, "queued", "Aguardando", true, false, true, 0);
        openDownloads();
        const list = findChild(shell, "downloads-list");
        tryCompare(findChild(shell, "downloads-open-folder"), "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(filterOption(0), "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(list, "activeFocus", true);
        verify(list.itemAtIndex(count - 1) === null);
        keyClick(Qt.Key_End);
        tryCompare(list, "currentIndex", count - 1);
        tryVerify(function () {
            const row = list.itemAtIndex(count - 1);
            return row && row.mapToItem(list, 0, row.height).y <= list.height + 1;
        });
        compare(jobs.cancelledIds.length, 0);
        const last = list.currentItem;
        keyClick(Qt.Key_Tab);
        tryCompare(last.cancelControl, "activeFocus", true);
        keyClick(Qt.Key_Return);
        compare(jobs.cancelledIds, ["job-39"]);
        keyClick(Qt.Key_Backtab);
        tryCompare(shell, "activeFocusItem", last);
        keyClick(Qt.Key_Home);
        tryCompare(list, "currentIndex", 0);
        tryVerify(function () {
            const row = list.itemAtIndex(0);
            return row && row.mapToItem(list, 0, 0).y >= -1;
        });
        compare(jobs.cancelledIds, ["job-39"]);
    }
    function test_ownerRetryActionsFollowLiveCapabilities() {
        downloads.canRetryStartup = true;
        downloads.canRetryAdmission = true;
        downloads.canRetryFinalSave = true;
        openDownloads();
        const primary = findChild(shell, "downloads-attention-primary");
        verifyTarget(primary);
        compare(primary.text, "Tentar salvar o histórico novamente");
        clickVisible(primary);
        compare(downloads.finalSaveRetries, 1);
        triggerAttentionItem("downloads-attention-menu-retry-startup");
        compare(downloads.startupRetries, 1);
        triggerAttentionItem("downloads-attention-menu-retry-admission");
        compare(downloads.admissionRetries, 1);
        compare(downloads.finalSaveRetries, 1);
        compare(downloads.startupRetries, 1);
        downloads.canRetryStartup = false;
        downloads.canRetryAdmission = false;
        downloads.canRetryFinalSave = false;
        const notice = findChild(shell, "downloads-attention");
        tryVerify(function () {
            return !notice.visible;
        });
        primary.clicked();
        const menu = findChild(shell, "downloads-attention-menu");
        for (const name of ["downloads-attention-menu-retry-startup", "downloads-attention-menu-retry-admission", "downloads-attention-menu-retry-final-save"]) {
            const entry = attentionMenuItem(menu, name);
            verify(!entry.visible || !entry.enabled, name);
            entry.triggered();
        }
        compare(downloads.finalSaveRetries, 1, "Revoked capabilities must not dispatch another command");
        compare(downloads.startupRetries, 1);
        compare(downloads.admissionRetries, 1);
    }
    function test_historyRecoveryUsesOnlyItsLiveCapability() {
        downloads.canRenewNamespace = true;
        downloads.warningText = "Nada será apagado.";
        const playback = presenter.playbackState;
        const loads = driver.localLoadCount();
        const panel = openDownloads();
        const recover = findChild(shell, "downloads-attention-primary");
        verifyTarget(recover);
        compare(recover.text, "Recuperar histórico");
        compare(recover.Accessible.name, recover.text);
        compare(findChild(shell, "downloads-attention-more").visible, false, "No other action: no startup retry behind a ⋯");
        compare(downloads.namespaceRenewals, 0);
        clickVisible(recover);
        compare(downloads.namespaceRenewals, 1);
        compare(downloads.startupRetries, 0);
        compare(presenter.playbackState, playback);
        compare(driver.localLoadCount(), loads);
        compare(jobs.count, 0);
        verify(panel.visible);
        downloads.canRenewNamespace = false;
        tryVerify(function () {
            return !recover.visible || !recover.enabled;
        });
        recover.clicked();
        compare(downloads.namespaceRenewals, 1, "Revoked recovery must not dispatch another command");
    }
    function test_conflictingReceiptsDoNotExposeAnIneffectiveRecoveryAction() {
        downloads.warningText = "O histórico de downloads não bate com o que entrou na fila. Nada foi apagado, mas novos downloads ficam bloqueados até esses históricos serem revisados.";
        const panel = openDownloads();
        const notice = findChild(shell, "downloads-attention");
        verify(notice.visible);
        compare(notice.tone, AuroraNotice.Warning);
        const recover = findChild(shell, "downloads-attention-primary");
        verify(recover);
        compare(recover.visible, false);
        compare(findChild(shell, "downloads-attention-more").visible, false);
        compare(findChild(notice, "notice-text").textFormat, Text.PlainText);
        compare(findChild(notice, "notice-text").text, downloads.warningText);
        recover.clicked();
        compare(downloads.namespaceRenewals, 0);
        compare(downloads.startupRetries, 0);
        verify(panel.visible);
    }
    function test_historyRecoveryFitsMinimumWindowAndKeepsKeyboardFocus(data) {
        driver.setSystemAppearance(data.dark, false);
        driver.setHighContrast(data.contrast, false);
        downloads.canRenewNamespace = true;
        downloads.warningText = "Não foi possível conferir o histórico de downloads. Use Recuperar histórico para verificar novamente. Nada será apagado. Um texto mais longo continua aqui para passar de duas linhas na janela mínima do aplicativo.";
        const panel = openDownloads();
        const recover = findChild(shell, "downloads-attention-primary");
        verifyTarget(recover);
        verify(panel.width <= 672 && panel.height <= 472);
        const position = recover.mapToItem(shell.contentItem, 0, 0);
        verify(position.x >= 0 && position.y >= 0);
        verify(position.x + recover.width <= shell.width + 0.5);
        verify(position.y + recover.height <= shell.height + 0.5);
        // The compact window keeps the notice to two lines; the whole text stays in its accessible name.
        const notice = findChild(shell, "downloads-attention");
        const text = findChild(notice, "notice-text");
        verify(text.lineCount <= 2, "lines: " + text.lineCount);
        verify(text.truncated);
        verify(notice.Accessible.name.includes(downloads.warningText));
        recover.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryVerify(function () {
            return filterOption(0).activeFocus;
        });
        keyClick(Qt.Key_Tab);
        tryVerify(function () {
            return findChild(shell, "downloads-list").activeFocus;
        });
        keyClick(Qt.Key_Backtab);
        keyClick(Qt.Key_Backtab);
        tryVerify(function () {
            return recover.activeFocus;
        });
        verify(!visibleText(panel.contentItem).includes("namespace"));
        compare(downloads.namespaceRenewals, 0);
    }
    function test_historyRecoveryFitsMinimumWindowAndKeepsKeyboardFocus_data() {
        return test_smallWindowUsesThemeAndKeepsControlsVisible_data();
    }
    function attentionMenuItem(menu, name) {
        for (let index = 0; index < menu.count; ++index) {
            const entry = menu.itemAt(index);
            if (entry && entry.objectName === name)
                return entry;
        }
        return null;
    }
    function shownAttentionItems(menu) {
        const shown = [];
        for (let index = 0; index < menu.count; ++index) {
            const entry = menu.itemAt(index);
            if (entry && entry.visible && entry.height > 0 && entry.objectName.indexOf("downloads-attention-menu-") === 0)
                shown.push(entry);
        }
        return shown;
    }
    function openAttentionMenu() {
        const more = findChild(shell, "downloads-attention-more");
        verify(more && more.visible, "the notice offers more actions");
        clickVisible(more);
        const menu = findChild(shell, "downloads-attention-menu");
        verify(menu);
        tryCompare(menu, "opened", true);
        return menu;
    }
    function triggerAttentionItem(name) {
        const menu = openAttentionMenu();
        const entry = attentionMenuItem(menu, name);
        verify(entry && entry.visible && entry.enabled, name);
        mouseClick(entry);
        tryCompare(menu, "visible", false);
    }
    function test_headerHasOpenFolderAndNoClose() {
        downloads.canArchiveSettled = true;
        const panel = openDownloads();
        verify(panel.compact, "720 px is a compact window");
        const header = findChild(panel, "page-header");
        verify(header && header.visible);
        compare(findChild(header, "page-title").text, "Atividade");
        verify(!findChild(header, "page-eyebrow").visible, "the compact window shows only the title");
        const openFolder = findChild(shell, "downloads-open-folder");
        verify(inside(openFolder, header), "the folder action sits in the header");
        compare(openFolder.kind, AuroraButton.Tonal);
        compare(openFolder.iconName, "folder-open");
        compare(openFolder.text, "Abrir pasta de downloads");
        compare(findChild(shell, "downloads-close"), null, "the Aurora page has no close button");
        tryCompare(openFolder, "activeFocus", true);
        // A dialog takes Esc first and the page stays.
        clickVisible(findChild(shell, "downloads-archive"));
        const confirmation = findChild(shell, "downloads-archive-confirmation");
        tryCompare(confirmation, "opened", true);
        keyClick(Qt.Key_Escape);
        tryCompare(confirmation, "visible", false);
        verify(panel.visible);
        compare(downloads.archives, 0);
        // Without one, Esc leaves the page and the focus goes back to its sidebar entry.
        openFolder.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Escape);
        tryCompare(panel, "visible", false);
        tryVerify(function () {
            return findChild(testCase.shell, "downloads").activeFocus;
        });
    }
    function test_attentionNoticeShowsTheMostUrgentAction_data() {
        const lyricsTitle = "1 faixa baixada tem letra para revisar";
        return [
            {
                tag: "final-save",
                flags: ["canRetryFinalSave"],
                tone: AuroraNotice.Error,
                primary: "Tentar salvar o histórico novamente",
                menu: []
            },
            {
                tag: "startup",
                flags: ["canRetryStartup"],
                tone: AuroraNotice.Error,
                primary: "Tentar carregar o histórico novamente",
                menu: []
            },
            {
                tag: "history",
                flags: ["canRenewNamespace"],
                tone: AuroraNotice.Error,
                primary: "Recuperar histórico",
                menu: []
            },
            {
                tag: "admission",
                flags: ["canRetryAdmission"],
                tone: AuroraNotice.Error,
                primary: "Tentar salvar o download novamente",
                menu: []
            },
            {
                tag: "lyrics",
                flags: [],
                lyrics: true,
                tone: AuroraNotice.Info,
                primary: "Revisar letras",
                title: lyricsTitle,
                text: "Original 日本語",
                menu: []
            },
            {
                tag: "warning-only",
                flags: [],
                tone: AuroraNotice.Warning,
                primary: "",
                menu: []
            },
            {
                tag: "everything",
                flags: ["canRetryFinalSave", "canRetryStartup", "canRenewNamespace", "canRetryAdmission", "canCloseAfterFinalSaveFailure"],
                lyrics: true,
                tone: AuroraNotice.Error,
                primary: "Tentar salvar o histórico novamente",
                menu: [["downloads-attention-menu-retry-startup", "Tentar carregar o histórico novamente"], ["downloads-attention-menu-recover-history", "Recuperar histórico"], ["downloads-attention-menu-retry-admission", "Tentar salvar o download novamente"], ["downloads-attention-menu-review-lyrics", "Revisar letras"], ["downloads-attention-menu-exit", "Sair sem salvar o histórico…"]]
            }
        ];
    }
    function test_attentionNoticeShowsTheMostUrgentAction(data) {
        downloads.statusText = "Estado do histórico";
        downloads.warningText = "Aviso do histórico";
        for (const flag of data.flags)
            downloads[flag] = true;
        if (data.lyrics)
            downloads.lyrics = createTemporaryObject(lyricsComponent, testCase);
        openDownloads();
        const notice = findChild(shell, "downloads-attention");
        verify(notice.visible);
        compare(notice.tone, data.tone);
        compare(findChild(notice, "notice-title").text, data.title !== undefined ? data.title : "Estado do histórico");
        compare(findChild(notice, "notice-text").text, data.text !== undefined ? data.text : "Aviso do histórico");
        const primary = findChild(shell, "downloads-attention-primary");
        compare(primary.visible, data.primary.length > 0);
        if (data.primary.length > 0) {
            compare(primary.text, data.primary);
            compare(primary.kind, AuroraButton.Primary);
            verify(primary.enabled);
        }
        const more = findChild(shell, "downloads-attention-more");
        compare(more.visible, data.menu.length > 0);
        if (data.menu.length === 0)
            return;
        const menu = openAttentionMenu();
        const shown = shownAttentionItems(menu);
        compare(shown.map(entry => [entry.objectName, entry.text]), data.menu);
        for (let index = 0; index < shown.length; ++index)
            compare(shown[index].danger, index === shown.length - 1, shown[index].objectName);
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        tryCompare(more, "activeFocus", true);
    }
    function test_attentionNoticeOffersLyricsReview() {
        const lyrics = createTemporaryObject(lyricsComponent, testCase);
        downloads.lyrics = lyrics;
        const panel = openDownloads();
        const notice = findChild(shell, "downloads-attention");
        verify(notice.visible);
        compare(notice.tone, AuroraNotice.Info);
        compare(findChild(notice, "notice-icon").iconName, "lyrics");
        compare(findChild(notice, "notice-title").text, "1 faixa baixada tem letra para revisar");
        compare(findChild(notice, "notice-text").text, "Original 日本語");
        const primary = findChild(shell, "downloads-attention-primary");
        compare(primary.text, "Revisar letras");
        compare(primary.Accessible.name, "Revisar letras das faixas baixadas");
        verify(!findChild(shell, "downloads-attention-more").visible);
        // The track title comes from the downloaded page: markup stays literal text.
        lyrics.title = "<img src=\"https://example.invalid/cover.png\">";
        compare(findChild(notice, "notice-text").text, lyrics.title);
        compare(findChild(notice, "notice-text").textFormat, Text.PlainText);
        lyrics.busy = true;
        tryCompare(primary, "enabled", false);
        compare(primary.text, "Buscando letra…");
        lyrics.busy = false;
        lyrics.title = "Original 日本語";
        tryCompare(primary, "enabled", true);
        clickVisible(primary);
        const dialog = findChild(shell, "download-lyrics-panel");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        tryCompare(primary, "activeFocus", true);
        verify(panel.visible);
    }
    function test_attentionNoticeHidesWhenNothingIsPending() {
        openDownloads();
        const notice = findChild(shell, "downloads-attention");
        verify(notice);
        verify(!notice.visible);
        const openFolder = findChild(shell, "downloads-open-folder");
        const filter = filterOption(0);
        tryCompare(openFolder, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(filter, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(openFolder, "activeFocus", true);
        downloads.warningText = "O histórico chegou a um limite. Arquive downloads encerrados antes de tentar novamente.";
        tryCompare(notice, "visible", true);
        compare(notice.tone, AuroraNotice.Warning);
        verify(!findChild(shell, "downloads-attention-primary").visible);
        verify(!findChild(shell, "downloads-attention-more").visible);
        // A notice without actions adds no Tab stop.
        keyClick(Qt.Key_Tab);
        tryCompare(filter, "activeFocus", true);
    }
    function test_finalSaveFailureRevealsTheNotice() {
        downloads.statusText = "Não foi possível salvar o histórico";
        downloads.warningText = "Tente salvar novamente ou saia sem salvar o histórico.";
        shell.downloads = downloads;
        const panel = findChild(shell, "downloads-panel");
        verify(!panel.visible);
        // The history fails to save while the app is leaving.
        verify(presenter.requestExit());
        verify(presenter.exiting);
        // Only the binding's flags change: the shell reacts to them on its own.
        downloads.canRetryFinalSave = true;
        downloads.canCloseAfterFinalSaveFailure = true;
        tryCompare(panel, "opened", true);
        const primary = findChild(shell, "downloads-attention-primary");
        compare(primary.text, "Tentar salvar o histórico novamente");
        tryCompare(primary, "activeFocus", true);
        const confirmation = findChild(shell, "downloads-exit-confirmation");
        const menu = openAttentionMenu();
        // The dialog opens only once the menu is gone: never over it, never before it starts closing.
        const order = [];
        const menuClosing = function () {
            order.push(confirmation.visible ? "menu-closing-after-dialog" : "menu-closing");
        };
        const dialogShown = function () {
            order.push(menu.visible || menu.opened ? "dialog-before-menu-closed" : "dialog");
        };
        menu.aboutToHide.connect(menuClosing);
        confirmation.aboutToShow.connect(dialogShown);
        const exit = attentionMenuItem(menu, "downloads-attention-menu-exit");
        compare(exit.text, "Sair sem salvar o histórico…");
        verify(exit.danger);
        mouseClick(exit);
        tryCompare(confirmation, "opened", true);
        menu.aboutToHide.disconnect(menuClosing);
        confirmation.aboutToShow.disconnect(dialogShown);
        compare(order, ["menu-closing", "dialog"]);
        compare(downloads.unsafeCloses, 0);
        keyClick(Qt.Key_Escape);
        tryCompare(confirmation, "visible", false);
        tryCompare(findChild(shell, "downloads-attention-more"), "activeFocus", true);
    }
    function test_finalSaveFailureFocusesTheNoticeOfTheOpenPage() {
        downloads.statusText = "Não foi possível salvar o histórico";
        const panel = openDownloads();
        const openFolder = findChild(shell, "downloads-open-folder");
        openFolder.forceActiveFocus(Qt.TabFocusReason);
        verify(presenter.requestExit());
        downloads.canRetryFinalSave = true;
        downloads.canCloseAfterFinalSaveFailure = true;
        const primary = findChild(shell, "downloads-attention-primary");
        tryCompare(primary, "activeFocus", true);
        verify(panel.opened);
    }
    function test_finalSaveRevealKeepsTheFocusOfAnOpenDialog() {
        downloads.statusText = "Não foi possível salvar o histórico";
        const panel = openDownloads();
        verify(presenter.requestExit());
        downloads.canRetryFinalSave = true;
        downloads.canCloseAfterFinalSaveFailure = true;
        const primary = findChild(shell, "downloads-attention-primary");
        tryVerify(() => primary.visible && primary.enabled && panel.enabled);
        triggerAttentionItem("downloads-attention-menu-exit");
        const confirmation = findChild(shell, "downloads-exit-confirmation");
        tryCompare(confirmation, "opened", true);
        const cancel = findChild(confirmation, "downloads-cancel-close-without-save");
        cancel.forceActiveFocus(Qt.TabFocusReason);
        // Every change of the player state checks the failure again; with a dialog open it leaves the focus alone.
        presenter.stateChanged();
        shell.revealDownloadFinalSaveFailure();
        wait(0);
        verify(confirmation.visible);
        verify(cancel.activeFocus, "the dialog keeps the focus: " + shell.activeFocusItem);
        verify(!primary.activeFocus);
        // Not even the failure itself takes the focus out of an open dialog.
        shell.revealDownloadFinalSaveFailure(true);
        verify(confirmation.visible);
        verify(cancel.activeFocus, "the failure leaves the dialog's focus alone: " + shell.activeFocusItem);
        verify(!primary.activeFocus);
        // Without a dialog, an open page keeps whatever has the focus: only the failure itself moves it.
        keyClick(Qt.Key_Escape);
        tryCompare(confirmation, "visible", false);
        const openFolder = findChild(shell, "downloads-open-folder");
        tryCompare(findChild(shell, "downloads-attention-more"), "activeFocus", true);
        openFolder.forceActiveFocus(Qt.TabFocusReason);
        presenter.stateChanged();
        shell.revealDownloadFinalSaveFailure();
        wait(0);
        verify(openFolder.activeFocus, "a state change does not move the focus: " + shell.activeFocusItem);
    }
    function test_archiveSitsBesideTheFilters() {
        downloads.canArchiveSettled = true;
        openDownloads();
        const toolbar = findChild(shell, "downloads-toolbar");
        verify(toolbar);
        const archive = findChild(shell, "downloads-archive");
        verify(inside(archive, toolbar), "the archive action sits in the toolbar");
        verify(inside(findChild(shell, "downloads-filters"), toolbar), "beside the filters");
        verifyTarget(archive);
        compare(archive.kind, AuroraButton.Quiet);
        compare(archive.iconName, "check");
        compare(archive.text, "Arquivar encerrados");
        verify(archive.compact);
        downloads.canArchiveSettled = false;
        downloads.canRetryArchive = true;
        tryCompare(archive, "text", "Tentar arquivar novamente");
        verifyTarget(archive);
        clickVisible(archive);
        compare(downloads.archiveRetries, 1);
        compare(downloads.archives, 0);
        verify(!findChild(shell, "downloads-archive-confirmation").visible);
    }
    function test_emptyActivityUsesTheEmptyState() {
        openDownloads();
        const empty = findChild(shell, "downloads-empty");
        verify(empty && empty.visible);
        compare(findChild(empty, "empty-title").text, "Nenhum download ainda.");
        compare(findChild(empty, "empty-icon").iconName, "activity");
        verify(!findChild(empty, "downloads-empty-primary").visible, "the empty state has no action of its own");
        verify(!findChild(empty, "downloads-empty-secondary").visible);
        clickVisible(filterOption(3));
        tryCompare(findChild(empty, "empty-title"), "text", "Nenhum download aguardando.");
        addJob("waiting", "queued", "Aguardando", true, false, true, 0);
        tryCompare(empty, "visible", false);
    }
    function test_revokedCloseCapabilityCannotReuseConsent() {
        downloads.canCloseAfterFinalSaveFailure = true;
        openDownloads();
        triggerAttentionItem("downloads-attention-menu-exit");
        const confirmation = findChild(shell, "downloads-exit-confirmation");
        tryVerify(function () {
            return confirmation.opened;
        });
        downloads.canCloseAfterFinalSaveFailure = false;
        const confirm = findChild(shell, "downloads-confirm-close-without-save");
        tryVerify(function () {
            return !confirmation.visible || !confirm.enabled;
        });
        compare(downloads.unsafeCloses, 0);
        verify(!presenter.exiting, "Revoked consent must not request exit");
        verify(!presenter.exitCommitted);
        compare(scenario.localExitCalls(), 0, "Revoked consent must not exit the local platform");
    }
    function test_rowsExposePlainStatusAndProgressWithoutPrivateFields() {
        addJob("active", "downloading", "Baixando", true, false, false, 0.3);
        jobs.setProperty(0, "title", "<b>Nome literal</b>");
        jobs.setProperty(0, "errorText", "<i>Erro literal</i>");
        downloads.statusText = "<b>Estado literal</b>";
        downloads.warningText = "<i>Aviso literal</i>";
        const panel = openDownloads();
        const row = rowAt(0);
        const title = findChild(row, "download-title");
        const status = findChild(row, "download-status");
        const error = findChild(row, "download-error");
        compare(title.text, "<b>Nome literal</b>");
        compare(status.text, "Baixando");
        compare(error.text, "<i>Erro literal</i>");
        compare(title.textFormat, Text.PlainText);
        compare(status.textFormat, Text.PlainText);
        compare(error.textFormat, Text.PlainText);
        compare(findChild(shell, "downloads-status").textFormat, Text.PlainText);
        const warning = findChild(findChild(shell, "downloads-attention"), "notice-text");
        compare(warning.textFormat, Text.PlainText);
        compare(warning.text, "<i>Aviso literal</i>");
        const progress = findChild(row, "download-progress");
        compare(progress.value, 0.3);
        verify(!progress.indeterminate);
        jobs.setProperty(0, "indeterminate", true);
        tryCompare(progress, "indeterminate", true);
        const rendered = visibleText(panel.contentItem);
        verify(!rendered.includes("never-show-me"));
        verify(!rendered.includes("token=secret"));
        compare(findChild(shell, "downloads-list").count, 1);
    }
    function test_smallWindowUsesThemeAndKeepsControlsVisible(data) {
        driver.setSystemAppearance(data.dark, false);
        driver.setHighContrast(data.contrast, false);
        addJob("active", "downloading", "Baixando", true, false, false, 0.5);
        const panel = openDownloads();
        verify(panel.width <= 672 && panel.height <= 472);
        // Inline Aurora pages sit on the canvas; the legacy dialog keeps its raised card.
        verify(Qt.colorEqual(panel.background.color, panel.embedded ? shell.uiContract.canvasColor : shell.uiContract.surfaceRaisedColor));
        compare(panel.background.color.a, 1);
        verify(Qt.colorEqual(findChild(rowAt(0), "download-title").color, shell.uiContract.textPrimaryColor));
        verifyTarget(findChild(shell, "downloads-open-folder"));
        verifyTarget(findChild(rowAt(0), "download-cancel"));
        if (data.contrast)
            verify(panel.embedded ? panel.background.border.width === 0 : panel.background.border.width >= 2);
    }
    function test_smallWindowUsesThemeAndKeepsControlsVisible_data() {
        return [
            {
                "tag": "light",
                "dark": false,
                "contrast": false
            },
            {
                "tag": "dark",
                "dark": true,
                "contrast": false
            },
            {
                "tag": "high-contrast",
                "dark": false,
                "contrast": true
            }
        ];
    }
    function test_recoveredMediaValidationIsExplicitAndDoesNotImportTheJob() {
        addJob("final-a", "interrupted", "Interrompido · precisa de revisão", false, false, false, 0.3);
        jobs.setProperty(0, "canValidateMedia", true);
        jobs.setProperty(0, "reviewText", "Arquivo final encontrado, ainda não validado nem adicionado à fila.");
        openDownloads();
        const row = rowAt(0);
        const validate = row.validateControl;
        verifyTarget(validate);
        compare(validate.text, "Validar MP3");
        compare(validate.Accessible.name, "Validar MP3");
        compare(downloads.validatedIds.length, 0, "Opening the panel never validates media");
        validate.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(downloads.validatedIds.length, 1);
        compare(downloads.validatedIds[0], "final-a");
        jobs.setProperty(0, "canValidateMedia", false);
        jobs.setProperty(0, "validationBusy", true);
        jobs.setProperty(0, "canReleaseValidation", true);
        jobs.setProperty(0, "validationText", "Validando MP3 local; nada será adicionado à fila.");
        tryVerify(function () {
            return !validate.visible || !validate.enabled;
        });
        const release = row.releaseValidationControl;
        verify(waitForPolish(shell));
        verifyTarget(release);
        verify(!findChild(row, "download-review-status").visible, "Validation supersedes its stale observation text");
        compare(release.text, "Cancelar validação");
        compare(release.Accessible.name, "Cancelar validação");
        jobs.setProperty(0, "validationBusy", false);
        const message = "<b>MP3 validado localmente; ainda fora da fila.</b>";
        jobs.setProperty(0, "validationText", message);
        tryCompare(release, "text", "Liberar validação");
        compare(release.Accessible.name, "Liberar validação");
        const status = findChild(row, "download-validation-status");
        verify(status);
        compare(status.text, message);
        compare(status.textFormat, Text.PlainText);
        compare(status.Accessible.name, message);
        verify(!visibleText(row).includes("conteúdo ainda não validado"));
        compare(jobs.get(0).state, "interrupted", "Validated is not Imported");
        compare(findChild(row, "download-status").text, "Interrompido · precisa de revisão");
        verify(!visibleText(row).includes("never-show-me"));
        verify(!visibleText(row).includes("token=secret"));
        clickVisible(release);
        compare(downloads.releasedIds.length, 1);
        compare(downloads.releasedIds[0], "final-a");
        compare(jobs.retriedIds.length, 0);
        compare(jobs.cancelledIds.length, 0);
        compare(downloads.discardedIds.length, 0);
        compare(presenter.playbackState, PlayerPresenter.Unloaded);
    }
    function test_validationControlsAreAbsentWithoutCapabilities() {
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 0);
        openDownloads();
        const row = rowAt(0);
        verify(row.validateControl !== undefined, "The row exposes the guarded validation control");
        verify(row.releaseValidationControl !== undefined, "The row exposes the guarded release control");
        verify(!row.validateControl.visible || !row.validateControl.enabled);
        verify(!row.releaseValidationControl.visible || !row.releaseValidationControl.enabled);
        row.validateControl.clicked();
        row.releaseValidationControl.clicked();
        compare(downloads.validatedIds.length, 0);
        compare(downloads.releasedIds.length, 0);
        const status = findChild(row, "download-validation-status");
        verify(status);
        verify(!status.visible);
    }
    function test_validationKeyboardNavigationIncludesBothActions() {
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 0);
        jobs.setProperty(0, "canValidateMedia", true);
        openDownloads();
        const list = findChild(shell, "downloads-list");
        const row = rowAt(0);
        const validate = row.validateControl;
        verifyTarget(validate);
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(validate, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(row.informationControl, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => !inside(shell.activeFocusItem, findChild(shell, "downloads-panel").contentItem));
        keyClick(Qt.Key_Backtab);
        tryCompare(row.informationControl, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(validate, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(list, "activeFocus", true);
        jobs.setProperty(0, "canValidateMedia", false);
        jobs.setProperty(0, "canReleaseValidation", true);
        jobs.setProperty(0, "validationBusy", true);
        const release = row.releaseValidationControl;
        verify(waitForPolish(shell));
        verifyTarget(release);
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(release, "activeFocus", true);
        keyClick(Qt.Key_Return);
        compare(downloads.releasedIds.length, 1);
        compare(downloads.releasedIds[0], "final-a");
        keyClick(Qt.Key_Tab);
        tryCompare(row.informationControl, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => !inside(shell.activeFocusItem, findChild(shell, "downloads-panel").contentItem));
        keyClick(Qt.Key_Backtab);
        tryCompare(row.informationControl, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(release, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(list, "activeFocus", true);
    }
    function test_validationActionsRecheckLiveCapabilitiesRowIdentityAndOwner() {
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 0);
        jobs.setProperty(0, "canValidateMedia", true);
        jobs.setProperty(0, "canReleaseValidation", true);
        openDownloads();
        const row = rowAt(0);
        const validate = row.validateControl;
        const release = row.releaseValidationControl;
        verifyTarget(validate);
        verifyTarget(release);
        jobs.setProperty(0, "canValidateMedia", false);
        jobs.setProperty(0, "canReleaseValidation", false);
        validate.clicked();
        release.clicked();
        compare(downloads.validatedIds.length, 0);
        compare(downloads.releasedIds.length, 0);
        jobs.setProperty(0, "canValidateMedia", true);
        jobs.setProperty(0, "canReleaseValidation", true);
        jobs.setProperty(0, "jobId", "replacement-row");
        validate.clicked();
        release.clicked();
        compare(downloads.validatedIds.length, 0, "A recycled row cannot retarget a previous validation control");
        compare(downloads.releasedIds.length, 0, "A recycled row cannot release another job");
        jobs.setProperty(0, "jobId", "final-a");
        const previous = downloads;
        const replacement = createTemporaryObject(bindingComponent, testCase);
        verify(replacement);
        downloads = replacement;
        shell.downloads = replacement;
        validate.clicked();
        release.clicked();
        compare(previous.validatedIds.length, 0);
        compare(previous.releasedIds.length, 0);
        compare(replacement.validatedIds.length, 0, "An old delegate cannot act on its replacement owner");
        compare(replacement.releasedIds.length, 0);
    }
    function test_validationActionsWrapAndKeepTheEightControlFocusOrder() {
        addJob("all-actions", "interrupted", "Interrompido", true, true, false, 0);
        jobs.setProperty(0, "canReviewFiles", true);
        jobs.setProperty(0, "canDiscardPartials", true);
        jobs.setProperty(0, "canValidateMedia", true);
        jobs.setProperty(0, "canImportRecovered", true);
        jobs.setProperty(0, "canReleaseValidation", true);
        openDownloads();
        const row = rowAt(0);
        const controls = [row.cancelControl, row.retryControl, row.reviewControl, row.discardControl, row.validateControl, row.importRecoveredControl, row.releaseValidationControl, row.informationControl];
        for (let index = 0; index < controls.length; ++index) {
            verifyTarget(controls[index]);
            verify(controls[index].Accessible.name.length > 0);
        }
        controls[0].forceActiveFocus(Qt.TabFocusReason);
        for (let index = 1; index < controls.length; ++index) {
            keyClick(Qt.Key_Tab);
            tryCompare(controls[index], "activeFocus", true);
        }
        keyClick(Qt.Key_Tab);
        tryVerify(() => !inside(shell.activeFocusItem, findChild(shell, "downloads-panel").contentItem));
        for (let index = controls.length - 1; index >= 0; --index) {
            keyClick(Qt.Key_Backtab);
            tryCompare(controls[index], "activeFocus", true);
        }
        keyClick(Qt.Key_Backtab);
        tryCompare(findChild(shell, "downloads-list"), "activeFocus", true);
        compare(downloads.validatedIds.length, 0);
        compare(downloads.releasedIds.length, 0);
    }
    function test_recoveredImportRequiresSeparateOneShotConsentWithoutAutoplay() {
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 1);
        jobs.setProperty(0, "canImportRecovered", true);
        jobs.setProperty(0, "canReleaseValidation", true);
        jobs.setProperty(0, "validationText", "MP3 validado; ainda fora da fila.");
        openDownloads();
        const row = rowAt(0);
        const action = row.importRecoveredControl;
        verifyTarget(action);
        compare(action.text, "Adicionar à fila");
        compare(action.Accessible.name, "Adicionar à fila");
        compare(downloads.importedIds.length, 0);
        clickVisible(action);
        const popup = findChild(shell, "download-import-confirmation");
        verify(popup);
        tryVerify(function () {
            return popup.opened;
        });
        const cancel = findChild(shell, "download-import-cancel");
        const confirm = findChild(shell, "download-import-confirm");
        verifyTarget(cancel);
        verifyTarget(confirm);
        tryCompare(cancel, "activeFocus", true);
        compare(downloads.importedIds.length, 0, "Opening consent never imports the audio");
        compare(downloads.releasedIds.length, 0);
        const advice = findChild(shell, "download-import-advice");
        verify(advice);
        compare(advice.textFormat, Text.PlainText);
        verify(advice.text.includes("fila"));
        verify(advice.text.includes("reprodução"));
        verify(!visibleText(popup.contentItem).includes("never-show-me"));
        verify(!visibleText(popup.contentItem).includes("token=secret"));
        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !popup.visible;
        });
        compare(downloads.importConsentToken, "");
        compare(downloads.importedIds.length, 0);
        compare(downloads.releasedIds.length, 0, "Cancelling consent keeps the validation retained");
        tryCompare(action, "activeFocus", true);
        clickVisible(action);
        tryVerify(function () {
            return popup.opened;
        });
        const token = downloads.importConsentToken;
        verify(token.length > 0);
        clickVisible(confirm);
        compare(downloads.importedIds.length, 1);
        compare(downloads.importedIds[0], "final-a");
        compare(downloads.importConsentToken, "");
        confirm.clicked();
        verify(!downloads.confirmRecoveredImport("final-a", token));
        compare(downloads.importedIds.length, 1, "A consumed token cannot import twice");
        compare(downloads.validatedIds.length, 0);
        compare(jobs.retriedIds.length, 0);
        compare(jobs.cancelledIds.length, 0);
        compare(presenter.playbackState, PlayerPresenter.Unloaded);
    }
    function test_recoveredImportConsentIsRevokedByLiveCapabilityIdentityTokenAndOwner() {
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 1);
        jobs.setProperty(0, "canImportRecovered", true);
        openDownloads();
        const action = rowAt(0).importRecoveredControl;
        verifyTarget(action);
        clickVisible(action);
        const popup = findChild(shell, "download-import-confirmation");
        verify(popup);
        tryVerify(function () {
            return popup.opened;
        });
        const token = downloads.importConsentToken;
        jobs.setProperty(0, "canImportRecovered", false);
        tryVerify(function () {
            return !popup.visible;
        });
        compare(downloads.importConsentToken, "");
        verify(!downloads.confirmRecoveredImport("final-a", token));
        action.clicked();
        compare(downloads.importedIds.length, 0);
        jobs.setProperty(0, "canImportRecovered", true);
        clickVisible(action);
        tryVerify(function () {
            return popup.opened;
        });
        jobs.setProperty(0, "jobId", "replacement-row");
        tryVerify(function () {
            return !popup.visible;
        });
        compare(downloads.importConsentToken, "");
        action.clicked();
        compare(downloads.importedIds.length, 0);
        jobs.setProperty(0, "jobId", "final-a");
        clickVisible(action);
        tryVerify(function () {
            return popup.opened;
        });
        downloads.cancelRecoveredImportConfirmation(downloads.importConsentJobId, downloads.importConsentToken);
        tryVerify(function () {
            return !popup.visible;
        });
        clickVisible(action);
        tryVerify(function () {
            return popup.opened;
        });
        const previous = downloads;
        const previousToken = previous.importConsentToken;
        const replacement = createTemporaryObject(bindingComponent, testCase);
        verify(replacement);
        downloads = replacement;
        shell.downloads = replacement;
        tryVerify(function () {
            return !popup.visible;
        });
        compare(previous.importConsentToken, "");
        verify(!previous.confirmRecoveredImport("final-a", previousToken));
        action.clicked();
        compare(previous.importedIds.length, 0);
        compare(replacement.importedIds.length, 0);
    }
    function test_recoveredImportIsUnavailableWithoutCapabilityAndDuringPersistence() {
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 1);
        openDownloads();
        const row = rowAt(0);
        verify(row.importRecoveredControl !== undefined);
        verify(!row.importRecoveredControl.visible || !row.importRecoveredControl.enabled);
        row.importRecoveredControl.clicked();
        compare(downloads.importRequests.length, 0);
        jobs.setProperty(0, "state", "importing");
        jobs.setProperty(0, "validationBusy", true);
        jobs.setProperty(0, "validationText", "Aguardando a confirmação da fila; o arquivo continua protegido.");
        jobs.setProperty(0, "canReleaseValidation", false);
        row.importRecoveredControl.clicked();
        row.releaseValidationControl.clicked();
        compare(downloads.importRequests.length, 0);
        compare(downloads.importedIds.length, 0);
        compare(downloads.releasedIds.length, 0);
        verify(visibleText(row).includes("Aguardando a confirmação da fila"));
        verify(!visibleText(row).includes("Adicionado à fila"));
        compare(presenter.playbackState, PlayerPresenter.Unloaded);
    }
    function test_recoveredImportConsentDoesNotStackWithOtherDialogs() {
        addJob("all-actions", "interrupted", "Interrompido", false, false, false, 1);
        jobs.setProperty(0, "canImportRecovered", true);
        jobs.setProperty(0, "canDiscardPartials", true);
        downloads.canCloseAfterFinalSaveFailure = true;
        downloads.warningText = "Não foi possível salvar o histórico.";
        const panel = openDownloads();
        const row = rowAt(0);
        clickVisible(row.importRecoveredControl);
        const popup = findChild(shell, "download-import-confirmation");
        verify(popup);
        tryVerify(function () {
            return popup.opened;
        });
        panel.requestDiscardConsent("all-actions", row.discardControl);
        panel.requestCloseWithoutSave();
        verify(!findChild(shell, "downloads-discard-confirmation").visible);
        verify(!findChild(shell, "downloads-exit-confirmation").visible);
        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !popup.visible;
        });
        clickVisible(row.discardControl);
        const discardPopup = findChild(shell, "downloads-discard-confirmation");
        tryVerify(function () {
            return discardPopup.opened;
        });
        row.importRecoveredControl.clicked();
        verify(!popup.visible);
        compare(downloads.importedIds.length, 0);
    }
    function test_recoveredImportConsentFitsMinimumWindowAndKeepsKeyboardFocus(data) {
        driver.setSystemAppearance(data.dark, false);
        driver.setHighContrast(data.contrast, false);
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 1);
        jobs.setProperty(0, "canImportRecovered", true);
        jobs.setProperty(0, "canReleaseValidation", true);
        openDownloads();
        const row = rowAt(0);
        const action = row.importRecoveredControl;
        const release = row.releaseValidationControl;
        verifyTarget(action);
        verifyTarget(release);
        action.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(release, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(action, "activeFocus", true);
        keyClick(Qt.Key_Return);
        const popup = findChild(shell, "download-import-confirmation");
        verify(popup);
        tryVerify(function () {
            return popup.opened;
        });
        const cancel = findChild(shell, "download-import-cancel");
        const confirm = findChild(shell, "download-import-confirm");
        tryCompare(cancel, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(confirm, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(cancel, "activeFocus", true);
        verify(waitForPolish(shell));
        verify(popup.x >= 0 && popup.y >= 0);
        verify(popup.x + popup.width <= shell.width + 0.5);
        verify(popup.y + popup.height <= shell.height + 0.5);
        verifyTarget(cancel);
        verifyTarget(confirm);
        verify(!visibleText(popup.contentItem).includes("never-show-me"));
        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !popup.visible;
        });
        tryCompare(action, "activeFocus", true);
        compare(downloads.importedIds.length, 0);
    }
    function test_recoveredImportConsentFitsMinimumWindowAndKeepsKeyboardFocus_data() {
        return [
            {
                "tag": "light",
                "dark": false,
                "contrast": false
            },
            {
                "tag": "dark",
                "dark": true,
                "contrast": false
            },
            {
                "tag": "high-contrast",
                "dark": false,
                "contrast": true
            }
        ];
    }
    function test_validationAtMinimumWindowKeepsControlsAndPlainStatusVisible(data) {
        driver.setSystemAppearance(data.dark, false);
        driver.setHighContrast(data.contrast, false);
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 0.5);
        jobs.setProperty(0, "canReviewFiles", true);
        jobs.setProperty(0, "canValidateMedia", !data.retained);
        jobs.setProperty(0, "canReleaseValidation", data.retained);
        jobs.setProperty(0, "validationText", "A validação de MP3 é somente leitura; ela não importa áudio, não retoma downloads e preserva os arquivos locais.");
        const panel = openDownloads();
        const row = rowAt(0);
        verify(panel.width <= 672 && panel.height <= 472);
        verifyTarget(row.reviewControl);
        verifyTarget(data.retained ? row.releaseValidationControl : row.validateControl);
        const status = findChild(row, "download-validation-status");
        verify(status);
        compare(status.textFormat, Text.PlainText);
        verify(Qt.colorEqual(status.color, shell.uiContract.textSecondaryColor));
        const p = status.mapToItem(shell.contentItem, 0, 0);
        verify(p.x >= 0 && p.y >= 0);
        verify(p.x + status.width <= shell.width + 0.5);
        verify(p.y + status.height <= shell.height + 0.5);
        verify(!visibleText(panel.contentItem).includes("never-show-me"));
        verify(!visibleText(panel.contentItem).includes("token=secret"));
    }
    function test_validationAtMinimumWindowKeepsControlsAndPlainStatusVisible_data() {
        return [
            {
                "tag": "light-validate",
                "dark": false,
                "contrast": false,
                "retained": false
            },
            {
                "tag": "dark-release",
                "dark": true,
                "contrast": false,
                "retained": true
            },
            {
                "tag": "contrast-release",
                "dark": false,
                "contrast": true,
                "retained": true
            }
        ];
    }
    function verifyTarget(control) {
        verify(control);
        verify(control.width >= 40 && control.height >= 40);
        const p = control.mapToItem(shell.contentItem, 0, 0);
        verify(p.x >= 0 && p.y >= 0);
        verify(p.x + control.width <= shell.width + 0.5);
        verify(p.y + control.height <= shell.height + 0.5);
    }
    function visibleText(item) {
        let result = "";
        if (!item || !item.visible)
            return result;
        if (typeof item.text === "string")
            result += item.text + "\n";
        const children = item.children || [];
        for (let index = 0; index < children.length; ++index)
            result += visibleText(children[index]);
        return result;
    }

    name: "OptionalDownloads"
    when: windowShown

    // This proxy and ListModel are UI-only harnesses. They neither execute a
    // download nor stand in for the production owner/binding integration tests.
    QtObject {
        id: libraryLedger
        property bool ready: true
        property bool busy: false
        property int count: 0
        property int visibleCount: 0
        property bool hasPendingChange: false
        property bool canRetrySave: false
        property bool canLocate: false
        property string artworkBase: ""
        property string statusText: ""
        property bool statusProblem: false
        property string filterText: ""
        property string playingRecordId: ""
        property var model: null
        property var downloadJobs: ["in-library"]
        function cancelLocate() {
        }
        function playNow(id) {
            return false;
        }
    }
    ListModel {
        id: jobs

        property var cancelledIds: []
        property var retriedIds: []

        function cancel(jobId) {
            cancelledIds = cancelledIds.concat([jobId]);
            return true;
        }
        function retryImport(jobId) {
            retriedIds = retriedIds.concat([jobId]);
            return true;
        }
    }
    Component {
        id: bindingComponent

        QtObject {
            property bool acceptHistoryAbandonment: true
            property int admissionRetries: 0
            property string archiveConsentToken: ""
            property int archiveRequests: 0
            property int archiveRetries: 0
            property int archives: 0
            property var onArchiveRequest: null
            property bool canArchiveSettled: false
            property bool canCloseAfterFinalSaveFailure: false
            property bool canRetryAdmission: false
            property bool canRetryArchive: false
            property bool canRetryFinalSave: false
            property bool canRetryStartup: false
            property bool canRenewNamespace: false
            property int finalSaveRetries: 0
            property string downloadDirectoryText: "C:/Músicas"
            property bool downloadDirectoryPending: false
            property string downloadDirectoryStatus: ""
            property bool downloadDirectoryProblem: false
            property int folderOpens: 0
            property bool exitObservedDuringAbandonment: false
            property int exitCallsObservedDuringAbandonment: -1
            property var jobsModel: jobs
            property var downloadRetries: []
            property var copiedIds: []
            property bool copyAccepted: true
            property int startupRetries: 0
            property int namespaceRenewals: 0
            property var reviewedIds: []
            property var discardedIds: []
            property var validatedIds: []
            property var releasedIds: []
            property var importedIds: []
            property var importRequests: []
            property string importConsentJobId: ""
            property string importConsentToken: ""
            property int importRevision: 0
            property string discardConsentJobId: ""
            property string discardConsentToken: ""
            property bool discardConsentWithoutFiles: false
            property int discardRevision: 0
            property var onDiscardRequest: null
            property string historyCapacityText: ""
            property var lyrics: null
            property string statusText: "Downloads disponíveis"
            property int unsafeCloses: 0
            property string warningText: ""

            function retryDownload(jobId) {
                downloadRetries = downloadRetries.concat([jobId]);
                return true;
            }
            function downloadInformation(jobId) {
                for (let index = 0; index < jobs.count; ++index) {
                    if (jobs.get(index).jobId === jobId)
                        return "Título: <b>Áudio literal</b>\nID: " + jobId + "\nEstado: failed\nFalha: no-audio\nUnidades na fase: 9007199254740993\nRecuperação: nenhuma";
                }
                return "";
            }
            function copyDownloadInformation(jobId) {
                copiedIds = copiedIds.concat([jobId]);
                return copyAccepted;
            }
            function openDownloadDirectory() {
                ++folderOpens;
                return true;
            }
            function closeAfterFinalSaveFailure() {
                ++unsafeCloses;
                exitObservedDuringAbandonment = testCase.presenter.exiting;
                exitCallsObservedDuringAbandonment = testCase.scenario.localExitCalls();
                return acceptHistoryAbandonment;
            }
            function retryAdmission() {
                ++admissionRetries;
            }
            function requestArchiveConfirmation() {
                archiveConsentToken = "archive-" + ++archiveRequests;
                if (onArchiveRequest)
                    onArchiveRequest();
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
            function retryArchive() {
                ++archiveRetries;
                canRetryArchive = false;
                return true;
            }
            function retryFinalSave() {
                ++finalSaveRetries;
            }
            function retryStartup() {
                ++startupRetries;
            }
            function renewNamespace() {
                ++namespaceRenewals;
                return true;
            }
            function reviewFiles(jobId) {
                reviewedIds = reviewedIds.concat([jobId]);
                return true;
            }
            function validateMedia(jobId) {
                validatedIds = validatedIds.concat([jobId]);
                return true;
            }
            function releaseValidation(jobId) {
                releasedIds = releasedIds.concat([jobId]);
                return true;
            }
            function requestRecoveredImport(jobId) {
                importRequests = importRequests.concat([jobId]);
                importConsentJobId = jobId;
                importConsentToken = String(++importRevision);
                return true;
            }
            function confirmRecoveredImport(jobId, token) {
                if (jobId !== importConsentJobId || token !== importConsentToken || token.length === 0)
                    return false;
                importConsentJobId = "";
                importConsentToken = "";
                importedIds = importedIds.concat([jobId]);
                return true;
            }
            function cancelRecoveredImportConfirmation(jobId, token) {
                if (jobId === importConsentJobId && token === importConsentToken) {
                    importConsentJobId = "";
                    importConsentToken = "";
                }
            }
            function requestDiscardPartials(jobId) {
                discardConsentWithoutFiles = false;
                for (let index = 0; index < jobs.count; ++index) {
                    const job = jobs.get(index);
                    if (job.jobId === jobId) {
                        discardConsentWithoutFiles = job.recoveryWithoutFiles;
                        break;
                    }
                }
                discardConsentJobId = jobId;
                discardConsentToken = String(++discardRevision);
                if (onDiscardRequest)
                    onDiscardRequest();
                return true;
            }
            function confirmDiscardPartials(jobId, token) {
                if (jobId !== discardConsentJobId || token !== discardConsentToken || token.length === 0)
                    return false;
                discardConsentJobId = "";
                discardConsentToken = "";
                discardConsentWithoutFiles = false;
                discardedIds = discardedIds.concat([jobId]);
                return true;
            }
            function cancelDiscardPartialsConfirmation(jobId, token) {
                if (jobId === discardConsentJobId && token === discardConsentToken) {
                    discardConsentJobId = "";
                    discardConsentToken = "";
                    discardConsentWithoutFiles = false;
                }
            }
        }
    }
    // The lyrics review the binding exposes, as tst_download_lyrics.qml fakes it: one pending request.
    Component {
        id: lyricsComponent

        QtObject {
            property bool hasRequest: true
            property bool busy: false
            property string title: "Original 日本語"
            property string artist: "Synthetic artist"
            property string album: ""
            property string requestToken: "request-a"
            property string statusText: "Confira as versões"
            property var candidates: []
            property bool canSave: false
            property bool canSavePasted: false
            property bool canRetry: true
            property bool canRetrySave: false
            property bool canDismiss: true
            property bool hasLyricsPage: false
            property bool lyricsCopyProtected: false
            property bool recordingSearchBusy: false
            property string recordingResultToken: ""
            property var recordings: []
            property string lyricsAttribution: ""
            property string pendingDiscardToken: ""
        }
    }
    Component {
        id: shellComponent

        Main {
            presenter: testCase.presenter
            uiContract: testShellUiContract // qmllint disable unqualified
        }
    }
}
