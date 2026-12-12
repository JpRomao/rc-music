pragma ComponentBehavior: Bound

import QtQuick
import QtTest
import MusicPlayer.M0
import "QuickTestSupport.js" as Support

TestCase {
    id: testCase

    property var downloads
    readonly property var scenarioFactory: testScenarioDriver // qmllint disable unqualified
    property var scenario: null
    property var driver: null
    property var presenter: null
    property var shell
    // The captures set the theme of the product contract; cleanup() gives the light theme back even when a check fails.
    property bool themeChanged: false
    // The product contract follows the theme preference of the local presenter, which the captures need for the dark theme.
    readonly property PlayerPresenter themePresenter: testLocalPlayerPresenter // qmllint disable unqualified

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
            "canRemove": false,
            "canEditSong": false,
            "reviewText": "",
            "reviewBusy": false,
            "validationText": "",
            "validationBusy": false,
            "outputPath": "C:/private/never-show-me.mp3",
            "url": "https://private.invalid/never-show-me?token=secret"
        });
    }
    function cleanup() {
        if (themeChanged) {
            themePresenter.setThemePreference(PlayerPresenter.LightTheme);
            themeChanged = false;
        }
        if (shell)
            shell.destroy();
        shell = null;
        wait(0);
        downloads = null;
        if (driver) {
            driver.setHighContrast(false, false);
            driver.setSystemAppearance(false, false);
        }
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
    // The page has one download menu; its entries are found by name.
    function cardMenu() {
        const menu = findChild(shell, "download-menu");
        verify(menu, "the page has the download menu");
        return menu;
    }
    function menuEntry(name) {
        return attentionMenuItem(cardMenu(), "download-menu-" + name);
    }
    function shownCardMenuEntries() {
        const menu = cardMenu();
        const shown = [];
        for (let index = 0; index < menu.count; ++index) {
            const entry = menu.itemAt(index);
            if (entry && entry.visible && entry.height > 0)
                shown.push(entry.objectName.replace("download-menu-", ""));
        }
        return shown;
    }
    // The page scrolls a card into view, as the keyboard does, before the pointer reaches it.
    function revealCard(card) {
        findChild(shell, "downloads-panel").revealFocusedItem(card);
        verify(waitForPolish(shell));
        return card;
    }
    function openCardMenu(card) {
        const more = findChild(card, "download-more");
        verify(more && more.visible && more.enabled, "the card offers more actions");
        clickVisible(more);
        const menu = cardMenu();
        tryCompare(menu, "opened", true);
        return menu;
    }
    function openCardMenuByKeyboard(card) {
        const more = findChild(card, "download-more");
        verify(more && more.visible && more.enabled, "the card offers more actions");
        more.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const menu = cardMenu();
        tryCompare(menu, "opened", true);
        return menu;
    }
    function triggerCardMenuItem(card, name) {
        const menu = openCardMenu(card);
        const entry = menuEntry(name);
        verify(entry && entry.visible && entry.enabled, name);
        mouseClick(entry);
        tryCompare(menu, "visible", false);
    }
    function shownChips(card) {
        return ["ready", "queue", "library", "library-pending"].filter(name => findChild(card, "download-chip-" + name).visible);
    }
    function test_cardShowsStateTitleStatusAndDestinations() {
        const name = "Música 日本 %2 — uma gravação ao vivo com um nome comprido demais para caber numa linha do cartão";
        addJob("active", "downloading", "Baixando", true, false, false, 0.5);
        jobs.setProperty(0, "title", name);
        addJob("done", "completed", "Concluído", false, false, false, 1);
        addJob("outside", "imported", "Adicionado à fila", false, false, false, 1);
        libraryLedger.downloadJobs = ["done"];
        shell.library = libraryLedger;
        const panel = openDownloads();
        verify(panel.embedded);
        const aurora = shell.uiContract;
        const running = rowAt(0);
        const ground = findChild(running, "download-card-background");
        verify(Qt.colorEqual(ground.color, aurora.surfaceColor), "a download is a card on the surface");
        compare(ground.radius, 12);
        const icon = findChild(running, "download-state-icon");
        compare(icon.width, 40);
        compare(icon.height, 40);
        compare(findChild(icon, "empty-icon").size, 20);
        compare(icon.iconName, "activity");
        verify(Qt.colorEqual(icon.iconColor, aurora.accentColor));
        const title = findChild(running, "download-title");
        compare(title.text, name);
        compare(title.textFormat, Text.PlainText);
        compare(title.font.family, aurora.headingFontFamily);
        compare(title.font.pixelSize, aurora.typeSubtitle);
        compare(title.elide, Text.ElideRight);
        verify(title.truncated, "a long title ends in an ellipsis");
        compare(running.Accessible.name, name, "the whole title is the card's name");
        compare(findChild(running, "download-status").text, "Baixando");
        const progress = findChild(running, "download-progress");
        verify(progress.visible);
        compare(progress.height, 4);
        verify(Qt.colorEqual(progress.background.color, aurora.dividerColor));
        verify(!findChild(running, "download-destinations").visible);
        compare(shownChips(running), []);

        const done = rowAt(1);
        const doneIcon = findChild(done, "download-state-icon");
        compare(doneIcon.iconName, "check-circle");
        verify(Qt.colorEqual(doneIcon.iconColor, aurora.successColor));
        verify(!findChild(done, "download-progress").visible, "a finished download has no bar");
        compare(shownChips(done), ["ready", "queue", "library"]);
        const texts = {
            "ready": "MP3 pronto",
            "queue": "Na fila",
            "library": "Na biblioteca"
        };
        for (const chipName of Object.keys(texts)) {
            const chip = findChild(done, "download-chip-" + chipName);
            compare(chip.text, texts[chipName]);
            compare(chip.tone, AuroraChip.Success, chipName);
            compare(chip.iconName, "check", chipName);
        }
        compare(findChild(done, "download-destinations").Accessible.name, "MP3 pronto · Na fila · Na biblioteca");

        const outside = rowAt(2);
        compare(shownChips(outside), ["ready", "queue", "library-pending"]);
        const pending = findChild(outside, "download-chip-library-pending");
        compare(pending.text, "Ainda não está na biblioteca");
        compare(pending.tone, AuroraChip.Neutral);
        compare(pending.iconName, "clock");
    }
    // The title comes from the website: the tip of the ⋯ names it as plain text, never as markup that loads an image.
    function test_cardMoreTipShowsTheWebTitleAsPlainText() {
        const title = "<b>WW</b><img src=\"https://example.invalid/x.png\" width=40 height=40>";
        addJob("web", "completed", "Concluído", false, false, false, 1);
        jobs.setProperty(0, "title", title);
        openDownloads();
        const more = findChild(rowAt(0), "download-more");
        verify(more && more.visible);
        more.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(more.toolTip, "visible", true);
        const shown = more.toolTip.contentItem;
        compare(shown.text, "Mais ações para " + title);
        compare(shown.textFormat, Text.PlainText);
        const plain = createTemporaryQmlObject("import QtQuick; Text { textFormat: Text.PlainText }", testCase);
        plain.font = shown.font;
        plain.width = shown.width;
        plain.wrapMode = shown.wrapMode;
        plain.text = shown.text;
        compare(shown.implicitHeight, plain.implicitHeight, "no image box in the tip");
    }
    function test_cardStateIconFollowsTheTable_data() {
        return [
            {
                tag: "queued",
                icon: "clock",
                ink: "textSecondaryColor"
            },
            {
                tag: "downloading",
                icon: "activity",
                ink: "accentColor"
            },
            {
                tag: "publishing",
                icon: "activity",
                ink: "accentColor"
            },
            {
                tag: "converting",
                icon: "hourglass",
                ink: "accentColor"
            },
            {
                tag: "importing",
                icon: "hourglass",
                ink: "accentColor"
            },
            {
                tag: "cancelling",
                icon: "hourglass",
                ink: "accentColor"
            },
            {
                tag: "failed",
                icon: "warning",
                ink: "errorColor"
            },
            {
                tag: "import_failed",
                icon: "warning",
                ink: "errorColor"
            },
            {
                tag: "interrupted",
                icon: "warning",
                ink: "warningColor"
            },
            {
                tag: "completed",
                icon: "check-circle",
                ink: "successColor"
            },
            {
                tag: "imported",
                icon: "check-circle",
                ink: "successColor"
            },
            {
                tag: "cancelled",
                icon: "close",
                ink: "textSecondaryColor"
            }
        ];
    }
    function test_cardStateIconFollowsTheTable(data) {
        addJob("job", data.tag, "Estado", false, false, false, 0);
        openDownloads();
        const icon = findChild(rowAt(0), "download-state-icon");
        compare(icon.iconName, data.icon);
        verify(Qt.colorEqual(icon.iconColor, shell.uiContract[data.ink]), data.ink);
    }
    // What a binding call left behind, by the name the table gives it.
    function recordedCalls(record) {
        switch (record) {
        case "cancelled":
            return jobs.cancelledIds;
        case "retried":
            return jobs.retriedIds;
        case "downloadRetries":
            return downloads.downloadRetries;
        case "importRequests":
            return downloads.importRequests;
        case "reviewed":
            return downloads.reviewedIds;
        }
        return [];
    }
    function test_primaryActionFollowsTheState_data() {
        return [
            {
                tag: "cancel",
                state: "downloading",
                caps: {
                    "canCancel": true
                },
                primary: DownloadCard.PrimaryKind.Cancel,
                text: "Cancelar",
                kind: AuroraButton.Quiet,
                icon: "",
                enabled: true,
                calls: "cancelled"
            },
            {
                tag: "retry",
                state: "failed",
                caps: {
                    "canRetryDownload": true
                },
                primary: DownloadCard.PrimaryKind.Retry,
                text: "Tentar novamente",
                kind: AuroraButton.Tonal,
                icon: "retry",
                enabled: true,
                calls: "downloadRetries"
            },
            {
                tag: "retry-unavailable",
                state: "failed",
                caps: {
                    "retryDownloadReason": "Envie este item novamente pelo navegador."
                },
                primary: DownloadCard.PrimaryKind.Retry,
                text: "Tentar novamente",
                kind: AuroraButton.Tonal,
                icon: "retry",
                enabled: false,
                description: "Envie este item novamente pelo navegador.",
                calls: "downloadRetries"
            },
            {
                tag: "retry-import",
                state: "import_failed",
                caps: {
                    "canRetryImport": true
                },
                primary: DownloadCard.PrimaryKind.RetryImport,
                text: "Adicionar à fila",
                kind: AuroraButton.Tonal,
                icon: "plus",
                enabled: true,
                calls: "retried"
            },
            {
                tag: "import-recovered",
                state: "interrupted",
                caps: {
                    "canImportRecovered": true
                },
                primary: DownloadCard.PrimaryKind.ImportRecovered,
                text: "Adicionar à fila…",
                kind: AuroraButton.Tonal,
                icon: "plus",
                enabled: true,
                calls: "importRequests"
            },
            {
                tag: "import-and-review",
                state: "interrupted",
                caps: {
                    "canImportRecovered": true,
                    "canReviewFiles": true
                },
                primary: DownloadCard.PrimaryKind.ImportRecovered,
                text: "Adicionar à fila…",
                kind: AuroraButton.Tonal,
                icon: "plus",
                enabled: true,
                menuReview: "Verificar arquivos",
                calls: "importRequests"
            },
            {
                tag: "review",
                state: "interrupted",
                caps: {
                    "canReviewFiles": true
                },
                primary: DownloadCard.PrimaryKind.Review,
                text: "Verificar arquivos",
                kind: AuroraButton.Tonal,
                icon: "check-circle",
                enabled: true,
                menuReview: "",
                calls: "reviewed"
            },
            {
                tag: "review-again",
                state: "interrupted",
                caps: {
                    "canReviewFiles": true,
                    "reviewText": "Arquivos parciais encontrados e mantidos."
                },
                primary: DownloadCard.PrimaryKind.Review,
                text: "Verificar novamente",
                kind: AuroraButton.Tonal,
                icon: "check-circle",
                enabled: true,
                calls: "reviewed"
            },
            {
                tag: "reviewing",
                state: "interrupted",
                caps: {
                    "reviewBusy": true
                },
                primary: DownloadCard.PrimaryKind.Review,
                text: "Verificando arquivos…",
                kind: AuroraButton.Tonal,
                icon: "check-circle",
                enabled: false,
                calls: "reviewed"
            },
            {
                tag: "imported",
                state: "imported",
                caps: {},
                primary: DownloadCard.PrimaryKind.None,
                text: "",
                calls: ""
            }
        ];
    }
    function test_primaryActionFollowsTheState(data) {
        addJob("job", data.state, "Estado", false, false, false, 0);
        jobs.setProperty(0, "title", "Música 日本 %2");
        for (const key of Object.keys(data.caps))
            jobs.setProperty(0, key, data.caps[key]);
        openDownloads();
        const card = rowAt(0);
        compare(card.primaryKind, data.primary);
        const primary = findChild(card, "download-primary");
        verify(primary);
        if (data.primary === DownloadCard.PrimaryKind.None) {
            verify(!primary.visible, "nothing to do: no action");
            primary.clicked();
            for (const record of ["cancelled", "retried", "downloadRetries", "importRequests", "reviewed"])
                compare(recordedCalls(record).length, 0, record);
            verify(findChild(card, "download-more").visible, "the information stays in the menu");
            return;
        }
        verify(primary.visible);
        verify(primary.compact);
        compare(primary.text, data.text);
        compare(primary.kind, data.kind);
        compare(primary.iconName, data.icon);
        compare(primary.Accessible.name, "Música 日本 %2: " + data.text);
        compare(primary.enabled, data.enabled);
        compare(primary.Accessible.description, data.description || "");
        if (data.menuReview !== undefined) {
            const menu = openCardMenu(card);
            const review = menuEntry("review");
            compare(review.visible, data.menuReview.length > 0, "the review is in the menu only when it is not the action");
            if (data.menuReview.length > 0) {
                compare(review.text, data.menuReview);
                verify(review.enabled);
            }
            keyClick(Qt.Key_Escape);
            tryCompare(menu, "visible", false);
        }
        if (data.enabled)
            clickVisible(primary);
        else
            primary.clicked();
        compare(recordedCalls(data.calls), data.enabled ? ["job"] : []);
    }
    function test_cardMenuHasOnlyWhatApplies() {
        addJob("plain", "failed", "Falhou", false, false, false, 0);
        addJob("recovery", "interrupted", "Interrompido", false, false, false, 0);
        for (const key of ["canValidateMedia", "canReleaseValidation", "canDiscardPartials"])
            jobs.setProperty(1, key, true);
        openDownloads();
        let menu = openCardMenu(rowAt(0));
        compare(menu.title, "Áudio plain");
        compare(shownCardMenuEntries(), ["information"], "no separator without a dangerous item");
        const information = menuEntry("information");
        compare(information.text, "Informações do download");
        compare(information.iconName, "info");
        verify(information.enabled);
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);

        menu = openCardMenu(rowAt(1));
        compare(menu.title, "Áudio recovery");
        compare(shownCardMenuEntries(), ["information", "validate", "release", "separator", "discard"]);
        const validate = menuEntry("validate");
        compare(validate.text, "Validar MP3");
        compare(validate.iconName, "file-audio");
        verify(validate.enabled);
        const release = menuEntry("release");
        compare(release.text, "Liberar validação");
        compare(release.iconName, "close");
        verify(release.enabled);
        const discard = menuEntry("discard");
        compare(discard.text, "Encerrar recuperação…");
        compare(discard.iconName, "trash");
        verify(discard.danger);
        verify(discard.enabled);
        // The end of the recovery asks only once the menu is gone.
        const popup = findChild(shell, "downloads-discard-confirmation");
        let shownWithTheMenu = false;
        const watch = function () {
            shownWithTheMenu = shownWithTheMenu || popup.visible;
        };
        discard.triggered.connect(watch);
        menu.aboutToHide.connect(watch);
        mouseClick(discard);
        tryCompare(menu, "visible", false);
        tryCompare(popup, "opened", true);
        discard.triggered.disconnect(watch);
        menu.aboutToHide.disconnect(watch);
        verify(!shownWithTheMenu, "the confirmation waits for the menu's closed");
        compare(downloads.discardConsentJobId, "recovery");
        keyClick(Qt.Key_Escape);
        tryCompare(popup, "visible", false);

        // A validation running: no second one, and the release cancels it.
        jobs.setProperty(1, "validationBusy", true);
        menu = openCardMenu(rowAt(1));
        verify(menuEntry("validate").visible);
        verify(!menuEntry("validate").enabled, "no second validation while one runs");
        compare(menuEntry("release").text, "Cancelar validação");
        verify(menuEntry("release").enabled);
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);

        // A review running: the end of the recovery waits for it.
        jobs.setProperty(1, "validationBusy", false);
        jobs.setProperty(1, "reviewBusy", true);
        menu = openCardMenu(rowAt(1));
        verify(menuEntry("discard").visible);
        verify(!menuEntry("discard").enabled, "no end of the recovery while the files are checked");
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        compare(downloads.validatedIds.length, 0);
        compare(downloads.discardRevision, 1, "only the first end of the recovery reached the binding");
    }
    function test_cardsAreOneTabStopWithTheirActions() {
        addJob("cancel-first", "queued", "Aguardando", true, false, true, 0);
        addJob("retry-second", "import_failed", "Baixado · falta adicionar à fila", false, true, false, 1);
        addJob("history-third", "imported", "Adicionado à fila", false, false, false, 1);
        for (let index = 3; index < 12; ++index)
            addJob("job-" + index, "queued", "Aguardando", true, false, true, 0);
        downloads.canArchiveSettled = true;
        const panel = openDownloads();
        const list = findChild(shell, "downloads-list");
        const archive = findChild(shell, "downloads-archive");
        archive.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(list, "activeFocus", true);
        compare(list.currentIndex, 0);
        const top = rowAt(0);
        const next = rowAt(1);
        verify(top.cursorFocused && !next.cursorFocused);
        compare(top.Accessible.role, Accessible.ListItem);
        compare(top.Accessible.focused, true);
        compare(top.Accessible.name, "Áudio cancel-first");
        compare(next.Accessible.focused, false);
        const ring = findChild(top, "focus-ring");
        verify(ring && ring.visible, "the current card of the focused list shows the ring");
        compare(ring.border.width, 3);
        verify(!findChild(next, "focus-ring").visible);
        // Only the current card puts its buttons in the Tab order.
        verify(top.primaryControl.activeFocusOnTab && top.moreControl.activeFocusOnTab);
        verify(!next.primaryControl.activeFocusOnTab && !next.moreControl.activeFocusOnTab);

        keyClick(Qt.Key_Down);
        tryCompare(list, "currentIndex", 1);
        verify(!top.cursorFocused && next.cursorFocused);
        compare(top.Accessible.focused, false);
        compare(next.Accessible.focused, true);
        verify(!top.primaryControl.activeFocusOnTab && next.primaryControl.activeFocusOnTab);
        keyClick(Qt.Key_Return);
        keyClick(Qt.Key_Enter);
        compare(jobs.cancelledIds.length, 0, "Enter on the list does nothing");
        compare(jobs.retriedIds.length, 0);
        keyClick(Qt.Key_End);
        tryCompare(list, "currentIndex", 11);
        keyClick(Qt.Key_Home);
        tryCompare(list, "currentIndex", 0);
        keyClick(Qt.Key_PageDown);
        tryVerify(() => list.currentIndex > 0, 5000, "PageDown moves a screen");
        keyClick(Qt.Key_PageUp);
        tryCompare(list, "currentIndex", 0);
        verify(list.activeFocus);

        // Tab: the action of the current card, its ⋯, then out of the page; Shift+Tab comes back the same way.
        // The cards that left the view on the way were destroyed: read the current one again.
        keyClick(Qt.Key_Down);
        tryCompare(list, "currentIndex", 1);
        const second = list.currentItem;
        keyClick(Qt.Key_Tab);
        tryCompare(second.primaryControl, "activeFocus", true);
        compare(second.primaryControl.text, "Adicionar à fila");
        keyClick(Qt.Key_Tab);
        tryCompare(second.moreControl, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => !inside(shell.activeFocusItem, panel.contentItem));
        keyClick(Qt.Key_Backtab);
        tryCompare(second.moreControl, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(second.primaryControl, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(shell, "activeFocusItem", second);
        verify(list.activeFocus && second.cursorFocused);
        compare(list.currentIndex, 1);
        keyClick(Qt.Key_Backtab);
        tryCompare(archive, "activeFocus", true);

        // A card with no action goes straight to its ⋯.
        keyClick(Qt.Key_Tab);
        tryCompare(list, "activeFocus", true);
        keyClick(Qt.Key_Down);
        tryCompare(list, "currentIndex", 2);
        const third = list.currentItem;
        verify(!third.primaryControl.visible);
        keyClick(Qt.Key_Tab);
        tryCompare(third.moreControl, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(shell, "activeFocusItem", third);

        // The action works from the keyboard, and the ⋯ keeps the focus when the action goes away.
        keyClick(Qt.Key_Home);
        tryCompare(list, "currentIndex", 0);
        const first = list.currentItem;
        keyClick(Qt.Key_Tab);
        tryCompare(first.primaryControl, "activeFocus", true);
        keyClick(Qt.Key_Return);
        compare(jobs.cancelledIds, ["cancel-first"]);
        jobs.setProperty(0, "canCancel", false);
        tryCompare(first.moreControl, "activeFocus", true);
        verify(!first.primaryControl.visible);
        compare(jobs.retriedIds.length, 0);
    }
    // Pins the "one screen" meaning of PageDown/PageUp with cards of unequal height. It documents existing behaviour
    // (no Red phase): the move lands on the farthest card whose top is within a screen of the current card's top.
    // It is deliberately not an exact undo: PageUp measures from the card it lands on.
    function test_pageDownMovesOneScreenFromTheCurrentCardWithUnequalHeights() {
        for (let index = 0; index < 16; ++index) {
            if (index % 3 === 1) {
                addJob("tall-" + index, "failed", "Falhou", false, false, false, 0);
                jobs.setProperty(index, "errorText", "O site recusou o acesso ao áudio. Escolha a mídia novamente.");
            } else {
                addJob("short-" + index, "queued", "Aguardando", true, false, true, 0);
            }
        }
        const panel = openDownloads();
        const list = findChild(shell, "downloads-list");
        const heights = [];
        for (let index = 0; index < 16; ++index)
            heights.push(rowAt(index).height);
        verify(Math.max(...heights) > Math.min(...heights) + 0.5, "the cards differ in height: " + heights);
        const tops = [0];
        for (let index = 1; index < 16; ++index)
            tops.push(tops[index - 1] + heights[index - 1] + list.spacing);
        const screen = Math.min(list.height, panel.height - 2 * panel.padding);
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Home);
        tryCompare(list, "currentIndex", 0);
        for (let step = 0; step < 5; ++step)
            keyClick(Qt.Key_Down);
        tryCompare(list, "currentIndex", 5);
        keyClick(Qt.Key_PageDown);
        tryVerify(() => list.currentIndex > 5, 5000, "PageDown moves forward");
        const landed = list.currentIndex;
        verify(tops[landed] - tops[5] <= screen + 0.5, "the landing card's top is within a screen of the starting card's top");
        verify(landed === 15 || tops[landed + 1] - tops[5] > screen, "no farther card's top is within a screen");
        keyClick(Qt.Key_PageUp);
        tryVerify(() => list.currentIndex < landed, 5000, "PageUp moves back");
        verify(tops[landed] - tops[list.currentIndex] <= screen + 0.5, "PageUp lands within a screen of the card it left");
    }
    function test_cardMenuOpensFromKeyboardAndRightClick() {
        addJob("first", "queued", "Aguardando", true, false, true, 0);
        addJob("second", "failed", "Falhou", false, false, false, 0);
        addJob("third", "completed", "Concluído", false, false, false, 1);
        const panel = openDownloads();
        const list = findChild(shell, "downloads-list");
        const menu = cardMenu();
        list.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(list, "activeFocus", true);
        keyClick(Qt.Key_Menu);
        tryCompare(menu, "opened", true);
        compare(menu.title, "Áudio first");
        tryCompare(menuEntry("information"), "activeFocus", true);
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        // Back to the list's navigation focus, on the card of the menu.
        tryCompare(shell, "activeFocusItem", list.currentItem);
        verify(list.currentItem.cursorFocused);
        verify(panel.opened, "Esc closes only the menu");

        keyClick(Qt.Key_Down);
        tryCompare(list, "currentIndex", 1);
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        tryCompare(menu, "opened", true);
        compare(menu.title, "Áudio second");
        tryCompare(menuEntry("information"), "activeFocus", true);
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        // Back to the list's navigation focus, on the card of the menu.
        tryCompare(shell, "activeFocusItem", list.currentItem);
        verify(list.currentItem.cursorFocused);
        keyClick(Qt.Key_F10, Qt.ControlModifier | Qt.ShiftModifier);
        verify(!menu.visible, "Ctrl+Shift+F10 is not the menu key");

        // The right button makes the card current and opens its menu.
        const third = revealCard(rowAt(2));
        mouseClick(third, third.width / 2, third.height / 2, Qt.RightButton);
        tryCompare(menu, "opened", true);
        compare(list.currentIndex, 2);
        compare(menu.title, "Áudio third");
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        // Back to the list's navigation focus, on the card of the menu.
        tryCompare(shell, "activeFocusItem", list.currentItem);
        verify(list.currentItem.cursorFocused);
        verify(panel.opened);
    }
    function test_cardMenuClosesWhenItsDownloadLeaves_data() {
        return [
            {
                tag: "archived"
            },
            {
                tag: "filtered"
            },
            {
                tag: "state"
            },
            {
                tag: "page-closed"
            }
        ];
    }
    function test_cardMenuClosesWhenItsDownloadLeaves(data) {
        addJob("other", "queued", "Aguardando", true, false, true, 0);
        addJob("leaving", "interrupted", "Interrompido", false, false, false, 0);
        jobs.setProperty(1, "canDiscardPartials", true);
        const panel = openDownloads();
        const menu = openCardMenu(rowAt(1));
        compare(menu.title, "Áudio leaving");
        const discard = menuEntry("discard");
        verify(discard.visible && discard.enabled);
        switch (data.tag) {
        case "archived":
            jobs.remove(1);
            break;
        case "filtered":
            panel.jobFilter = 3;
            break;
        case "state":
            jobs.setProperty(1, "state", "cancelled");
            break;
        case "page-closed":
            panel.close();
            break;
        }
        // Off at once, while the menu may still be showing for the turn its close waits.
        verify(!discard.enabled, "a menu that lost its download cannot act, even before it closes");
        tryCompare(menu, "visible", false);
        verify(!discard.enabled, "a menu that lost its download cannot act");
        discard.triggered();
        verify(!findChild(shell, "downloads-discard-confirmation").visible);
        compare(downloads.discardConsentToken, "");
        compare(downloads.discardRevision, 0);
    }
    function test_cardMenuOwnsItsKeys() {
        driver.enqueueLocalSelection(["C:/Music/A.mp3", "C:/Music/B.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        addJob("waiting", "queued", "Aguardando", true, false, true, 0);
        const panel = openDownloads();
        const menu = openCardMenu(rowAt(0));
        const state = function () {
            return [presenter.playbackState, presenter.muted, presenter.shuffleQueueEnabled, presenter.repeatQueueEnabled, shell.queueOpen, driver.localPauseCount(), driver.localSeekCount(), driver.localLoadCount()].join();
        };
        const before = state();
        keyClick(Qt.Key_Space);
        keyClick(Qt.Key_M);
        keyClick(Qt.Key_F1);
        keyClick(Qt.Key_F2);
        keyClick(Qt.Key_L, Qt.ControlModifier);
        verify(menu.visible, "the menu is still open");
        compare(state(), before);
        compare(jobs.cancelledIds.length, 0);
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        verify(panel.opened, "Esc closes the menu, not the page");
        compare(state(), before);
    }
    function test_reducedMotionKeepsTheProgressStill_data() {
        return [
            {
                tag: "moving",
                reduced: false,
                contrast: false,
                running: true
            },
            {
                tag: "reduced-motion",
                reduced: true,
                contrast: false,
                running: false
            },
            {
                tag: "high-contrast",
                reduced: false,
                contrast: true,
                running: false
            }
        ];
    }
    function test_reducedMotionKeepsTheProgressStill(data) {
        driver.setSystemAppearance(false, data.reduced);
        driver.setHighContrast(data.contrast, false);
        compare(shell.uiContract.panelTransitionMs > 0, !data.reduced);
        addJob("active", "downloading", "Baixando", true, false, true, 0);
        openDownloads();
        const card = rowAt(0);
        verify(findChild(card, "download-progress").indeterminate);
        const sweep = findChild(card, "download-progress-sweep");
        verify(sweep, "the indeterminate bar has its sweep");
        compare(sweep.running, data.running);
    }
    function test_minimumWindowKeepsTheActivityReachable_data() {
        return [
            {
                tag: "without-notice",
                notice: false,
                pageScrolls: false
            },
            {
                tag: "with-notice",
                notice: true,
                pageScrolls: true
            }
        ];
    }
    function test_minimumWindowKeepsTheActivityReachable(data) {
        const count = 12;
        for (let index = 0; index < count; ++index) {
            addJob("job-" + index, "queued", "Aguardando", true, false, true, 0);
            jobs.setProperty(index, "title", "Música 日本 %2 — uma gravação ao vivo com um nome comprido demais " + index);
        }
        downloads.canArchiveSettled = true;
        if (data.notice) {
            downloads.canRenewNamespace = true;
            downloads.warningText = "Não foi possível conferir o histórico de downloads. Use Recuperar histórico para verificar novamente. Nada será apagado. Um texto mais longo continua aqui para passar de duas linhas.";
        }
        const panel = openDownloads();
        compare(shell.width, 720);
        compare(shell.height, 520);
        compare(findChild(shell, "downloads-attention").visible, data.notice);
        // The toolbar wraps rather than spill out of the window.
        for (const name of ["downloads-filters", "downloads-archive"]) {
            const item = findChild(shell, name);
            verify(item && item.visible, name);
            const p = item.mapToItem(shell.contentItem, 0, 0);
            verify(p.x >= 0, name);
            verify(p.x + item.width <= shell.width + 0.5, name + " fits the width");
        }
        const list = findChild(shell, "downloads-list");
        const viewport = findChild(panel, "page-viewport");
        verify(viewport);
        // One scroll only: the list scrolls inside a page that does not, or the page scrolls a list that does not.
        const pageScrolls = viewport.contentHeight > viewport.height + 0.5;
        // The rule: the list scrolls when one card fits under the top of the page; otherwise the page scrolls.
        compare(pageScrolls, list.room < list.minimum, "the page scrolls only when no card fits under its top");
        compare(pageScrolls, data.pageScrolls, "at 720×520 the mode the room asks for");
        compare(list.interactive, !pageScrolls, "nothing scrolls inside something that scrolls");
        if (pageScrolls)
            verify(list.height >= list.contentHeight - 0.5, "a list that does not scroll shows every card");
        const title = findChild(rowAt(0), "download-title");
        verify(title.truncated, "a long title ends in an ellipsis");
        compare(rowAt(0).Accessible.name, jobs.get(0).title);
        list.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(list, "activeFocus", true);
        keyClick(Qt.Key_End);
        tryCompare(list, "currentIndex", count - 1);
        verify(waitForPolish(shell));
        const card = list.currentItem;
        verify(card.cursorFocused);
        verify(findChild(card, "focus-ring").visible);
        const footer = findChild(shell, "player-footer");
        tryVerify(function () {
            const inList = card.mapToItem(list, 0, 0);
            const inPage = card.mapToItem(viewport, 0, 0);
            const inWindow = card.mapToItem(shell.contentItem, 0, 0);
            return inList.y >= -0.5 && inList.y + card.height <= list.height + 0.5 && inPage.y >= -0.5 && inPage.y + card.height <= viewport.height + 0.5 && inWindow.y + card.height <= footer.y + 0.5;
        }, 5000, "the current card and its ring are whole in view");
    }
    function test_failedDownloadRetryUsesOnlyCurrentExactRowIdentity() {
        addJob("failed-a", "failed", "Falhou", false, false, false, 0);
        jobs.setProperty(0, "canRetryDownload", true);
        jobs.setProperty(0, "retryDownloadReason", "Uma nova tentativa será salva antes de iniciar.");
        const panel = openDownloads();
        const row = rowAt(0);
        const retry = findChild(row, "download-primary");
        verify(retry && retry.visible && retry.enabled, "Failed downloads need a distinct retry action");
        verifyTarget(retry);
        compare(retry.text, "Tentar novamente");
        compare(retry.Accessible.name, "Áudio failed-a: Tentar novamente");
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
        const more = findChild(row, "download-more");
        openCardMenuByKeyboard(row);
        const information = menuEntry("information");
        verify(information && information.visible && information.enabled, "History needs selectable/copyable information");
        tryCompare(information, "activeFocus", true);
        keyClick(Qt.Key_Return);
        const dialog = findChild(shell, "download-information-dialog");
        const text = findChild(shell, "download-information-text");
        const copy = findChild(shell, "download-copy-information");
        const close = findChild(shell, "download-information-dialog-close");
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
        const feedback = findChild(findChild(shell, "download-copy-feedback"), "feedback-text");
        compare(feedback.text, "Informações copiadas.");
        compare(feedback.textFormat, Text.PlainText);
        downloads.copyAccepted = false;
        keyClick(Qt.Key_Return);
        compare(feedback.text, "Não foi possível copiar as informações.");
        keyClick(Qt.Key_Tab);
        tryCompare(close, "activeFocus", true);
        keyClick(Qt.Key_Escape);
        tryCompare(more, "activeFocus", true);
        verify(!dialog.visible);
        compare(presenter.playbackState, PlayerPresenter.Unloaded);
    }
    function test_informationRevokesRemovedHistoryAndChangedBackend() {
        addJob("history-a", "failed", "Falhou", false, false, false, 0);
        openDownloads();
        triggerCardMenuItem(rowAt(0), "information");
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
        verifyTarget(findChild(replacementRow, "download-more"));
        // triggerCardMenuItem checks that the new history enables its information.
        triggerCardMenuItem(replacementRow, "information");
        tryCompare(dialog, "opened", true);
        const old = downloads;
        shell.downloads = createTemporaryObject(bindingComponent, testCase);
        tryCompare(dialog, "visible", false);
        copy.clicked();
        compare(old.copiedIds.length, 0);
        compare(shell.downloads.copiedIds.length, 0);
    }
    // A binding that cannot describe its downloads leaves Informações off, as the row's button was.
    function test_informationNeedsABindingThatDescribesTheDownload() {
        addJob("history-a", "failed", "Falhou", false, false, false, 0);
        downloads = {
            "statusText": "Downloads disponíveis",
            "warningText": "",
            "canCloseAfterFinalSaveFailure": false,
            "canRetryAdmission": false,
            "canRetryFinalSave": false,
            "canRetryStartup": false,
            "canRenewNamespace": false,
            "jobsModel": jobs
        };
        verify(typeof downloads.downloadInformation === "undefined");
        openDownloads();
        const card = rowAt(0);
        verify(card.validationIdentityCurrent(), "the card is current for the binding");
        const menu = openCardMenu(card);
        const information = menuEntry("information");
        verify(information && information.visible, "the menu still lists the information");
        verify(!information.enabled, "without downloadInformation the information is off");
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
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
    function test_openingTheFolderFromTheKeyboardKeepsTheFocusInThePage_data() {
        return [
            {
                tag: "without-notice",
                admission: false,
                next: "filter"
            },
            {
                tag: "with-notice",
                admission: true,
                next: "downloads-attention-primary"
            }
        ];
    }
    // The binding turns the folder action off inside the call, under the focus: the next stop of the
    // initial order takes the focus, and Tab goes on inside the page.
    function test_openingTheFolderFromTheKeyboardKeepsTheFocusInThePage(data) {
        addJob("done", "completed", "Concluído", false, false, false, 1);
        downloads.canArchiveSettled = true;
        downloads.canRetryAdmission = data.admission;
        const panel = openDownloads();
        const openFolder = findChild(shell, "downloads-open-folder");
        tryCompare(openFolder, "activeFocus", true);
        keyClick(Qt.Key_Return);
        compare(downloads.folderOpens, 1);
        verify(downloads.downloadDirectoryPending);
        tryCompare(openFolder, "enabled", false);
        const next = data.next === "filter" ? filterOption(0) : findChild(shell, data.next);
        verify(next, data.next);
        tryCompare(next, "activeFocus", true);
        verify(findChild(next, "focus-ring").visible, "the stop that took the focus shows its ring");
        keyClick(Qt.Key_Tab);
        tryVerify(() => {
            const item = testCase.shell.activeFocusItem;
            return item !== null && item !== next && testCase.inside(item, panel.contentItem);
        }, 2000, "Tab goes on inside the page");
        downloads.downloadDirectoryPending = false;
        tryCompare(openFolder, "enabled", true);
    }
    function test_noticeActionThatGoesAwayLeavesTheFocusInThePage_data() {
        return [
            {
                tag: "notice-gone",
                focused: "downloads-attention-primary",
                warning: "",
                folder: true,
                next: "downloads-open-folder"
            },
            {
                tag: "primary-gone-notice-stays",
                focused: "downloads-attention-primary",
                warning: "Nada será apagado.",
                folder: true,
                next: "downloads-open-folder"
            },
            {
                tag: "more-gone",
                focused: "downloads-attention-more",
                warning: "",
                folder: true,
                next: "downloads-open-folder"
            },
            {
                tag: "more-gone-without-folder",
                focused: "downloads-attention-more",
                warning: "",
                folder: false,
                next: "downloads-attention-primary"
            }
        ];
    }
    // The action under the focus leaves with the capability: the first stop of the page takes the focus.
    function test_noticeActionThatGoesAwayLeavesTheFocusInThePage(data) {
        addJob("done", "completed", "Concluído", false, false, false, 1);
        if (!data.folder)
            downloads.downloadDirectoryText = "";
        downloads.warningText = data.warning;
        downloads.canRetryStartup = data.focused === "downloads-attention-more";
        downloads.canRetryAdmission = true;
        const panel = openDownloads();
        const focused = findChild(shell, data.focused);
        verifyTarget(focused);
        focused.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(focused, "activeFocus", true);
        downloads.canRetryAdmission = false;
        tryVerify(() => !focused.visible || !focused.enabled, 2000, "the focused action goes away");
        const next = findChild(shell, data.next);
        verify(next, data.next);
        tryCompare(next, "activeFocus", true);
        verify(findChild(next, "focus-ring").visible, "the stop that took the focus shows its ring");
        keyClick(Qt.Key_Tab);
        tryVerify(() => {
            const item = testCase.shell.activeFocusItem;
            return item !== null && item !== next && testCase.inside(item, panel.contentItem);
        }, 2000, "Tab goes on inside the page");
    }
    // The notice's lyrics action goes off (not away) while the search runs, under the focus: the first stop of the
    // page takes it, and Tab goes on inside the Activity.
    function test_disabledNoticeActionKeepsFocusInPage() {
        const lyrics = createTemporaryObject(lyricsComponent, testCase);
        downloads.lyrics = lyrics;
        const panel = openDownloads();
        const primary = findChild(shell, "downloads-attention-primary");
        verifyTarget(primary);
        primary.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(primary, "activeFocus", true);
        lyrics.busy = true;
        tryCompare(primary, "enabled", false);
        const first = findChild(shell, "downloads-open-folder");
        verify(first && first.visible && first.enabled, "the page has its first stop");
        tryCompare(first, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => {
            const item = testCase.shell.activeFocusItem;
            return item !== null && item !== first && testCase.inside(item, panel.contentItem);
        }, 2000, "Tab goes on inside the Activity");
    }
    // A focused list that was empty has no current card until a key moves it; the first download becomes it.
    function test_firstDownloadSelectsTheFocusedList() {
        openDownloads();
        const list = findChild(shell, "downloads-list");
        list.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(list, "activeFocus", true);
        compare(list.currentIndex, -1);
        addJob("first", "queued", "Aguardando", true, false, true, 0);
        tryCompare(list, "count", 1);
        tryCompare(list, "currentIndex", 0);
    }
    function test_shiftTabFromTheFirstStopLeavesThroughTheRelay_data() {
        return [
            {
                tag: "folder",
                folder: true,
                admission: false,
                first: "downloads-open-folder"
            },
            {
                tag: "notice-without-folder",
                folder: false,
                admission: true,
                first: "downloads-attention-primary"
            },
            {
                tag: "filter-without-folder",
                folder: false,
                admission: false,
                first: "filter"
            },
            {
                tag: "filter-while-the-folder-waits",
                folder: true,
                pending: true,
                admission: false,
                first: "filter"
            }
        ];
    }
    // Shift+Tab from the first usable stop leaves the page through the relay, whichever stop is first.
    function test_shiftTabFromTheFirstStopLeavesThroughTheRelay(data) {
        addJob("done", "completed", "Concluído", false, false, false, 1);
        if (!data.folder)
            downloads.downloadDirectoryText = "";
        downloads.downloadDirectoryPending = data.pending === true;
        downloads.canRetryAdmission = data.admission;
        const panel = openDownloads();
        const openFolder = findChild(shell, "downloads-open-folder");
        compare(openFolder.visible, data.folder);
        compare(openFolder.enabled, data.folder && data.pending !== true);
        // The relay hands the focus to the control the shell names, not to the window's own chain: name one
        // that the chain would not reach from the page.
        const before = findChild(shell, "downloads");
        verify(before && before.visible && before.enabled);
        panel.previousFocusItem = before;
        const first = data.first === "filter" ? filterOption(0) : findChild(shell, data.first);
        verify(first, data.first);
        first.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(first, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(shell, "activeFocusItem", before);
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
        const cancel = findChild(shell, "downloads-archive-confirmation-cancel");
        const confirm = findChild(shell, "downloads-archive-confirmation-confirm");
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
        const confirm = findChild(shell, "downloads-exit-confirmation-confirm");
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
        clickVisible(findChild(shell, "downloads-exit-confirmation-confirm"));
        compare(downloads.unsafeCloses, 1);
        verify(!downloads.exitObservedDuringAbandonment);
        compare(downloads.exitCallsObservedDuringAbandonment, 0);
        verify(!presenter.exiting, "A refused abandonment must not request exit");
        verify(!presenter.exitCommitted);
        compare(scenario.localExitCalls(), 0, "A refused abandonment must not exit the local platform");
    }
    // The question and the consequence an Aurora confirmation shows.
    function dialogTitle(dialog) {
        return findChild(dialog.contentItem, "dialog-title");
    }
    function dialogConsequence(dialog) {
        return findChild(dialog.contentItem, "confirm-consequence");
    }
    function test_archiveConfirmationNamesWhatHappens() {
        downloads.canArchiveSettled = true;
        openDownloads();
        const archive = findChild(shell, "downloads-archive");
        clickVisible(archive);
        const dialog = findChild(shell, "downloads-archive-confirmation");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        compare(dialogTitle(dialog).text, "Arquivar downloads encerrados?");
        const consequence = dialogConsequence(dialog);
        compare(consequence.text, "Os downloads encerrados saem da lista. Os MP3, as letras salvas e a fila continuam como estão. O RC Music continua lembrando desses pedidos para não baixar o mesmo novamente.");
        compare(consequence.textFormat, Text.PlainText);
        const cancel = findChild(shell, "downloads-archive-confirmation-cancel");
        const confirm = findChild(shell, "downloads-archive-confirmation-confirm");
        tryCompare(cancel, "activeFocus", true);
        compare(cancel.text, "Cancelar");
        compare(confirm.text, "Arquivar");
        compare(confirm.kind, AuroraButton.Primary);
        verify(confirm.enabled);
        verify(downloads.archiveConsentToken.length > 0);
        // The history fails to save after the confirmation: the archive action stays, as its retry.
        downloads.canRetryArchive = true;
        clickVisible(confirm);
        // The fake archives only with the token it handed out.
        compare(downloads.archives, 1);
        tryCompare(dialog, "visible", false);
        tryCompare(archive, "activeFocus", true);
        compare(archive.text, "Tentar arquivar novamente");
    }
    // Three downloads: two that can leave the list and one still running.
    function addRemovableJobs() {
        addJob("done", "completed", "Concluído", false, false, false, 1);
        addJob("live", "downloading", "Baixando", true, false, false, 0.4);
        addJob("gone", "failed", "Falhou", false, false, false, 0);
        jobs.setProperty(0, "canRemove", true);
        jobs.setProperty(2, "canRemove", true);
    }
    function selectionPart(name) {
        return findChild(shell, "downloads-selection-" + name);
    }
    function beginSelection() {
        const select = findChild(shell, "downloads-select");
        verify(select && select.visible && select.enabled, "the page offers the selection");
        clickVisible(select);
        tryCompare(findChild(shell, "downloads-selection"), "visible", true);
        verify(waitForPolish(shell));
    }
    function removalDialog() {
        return findChild(shell, "downloads-remove-confirmation");
    }
    function openRemovalDialog() {
        clickVisible(selectionPart("remove"));
        const dialog = removalDialog();
        tryCompare(dialog, "opened", true);
        return dialog;
    }
    function test_selectionMarksOnlyWhatCanLeaveTheList() {
        addJob("live", "downloading", "Baixando", true, false, false, 0.4);
        openDownloads();
        const select = findChild(shell, "downloads-select");
        verify(!select.visible, "nothing in the list can be removed");
        jobs.clear();
        addRemovableJobs();
        tryCompare(select, "visible", true);
        compare(select.text, "Selecionar");
        verifyTarget(select);
        verify(!findChild(rowAt(0), "download-check").visible);
        compare(rowAt(0).Accessible.role, Accessible.ListItem);

        beginSelection();
        verify(!findChild(shell, "downloads-toolbar").visible, "the selection takes the place of the toolbar");
        compare(selectionPart("count").text, "Nenhum selecionado");
        verify(!selectionPart("remove").enabled);
        ["all", "cancel"].forEach(name => verifyTarget(selectionPart(name)));
        const done = rowAt(0);
        const live = rowAt(1);
        for (const card of [done, live])
            verify(!card.primaryControl.visible && !card.moreControl.visible, "the actions of the cards wait");
        const box = findChild(done, "download-check");
        verify(box.visible && !findChild(box, "check-icon").visible);
        verify(!findChild(findChild(live, "download-check-space"), "download-check").visible, "no mark for what cannot leave");
        const reason = findChild(live, "download-remove-blocked");
        verify(reason.visible);
        compare(reason.text, "Cancele antes de remover");
        verify(!findChild(done, "download-remove-blocked").visible);
        compare(live.Accessible.role, Accessible.ListItem);
        compare(live.Accessible.description, "Baixando · Cancele antes de remover");
        compare(done.Accessible.role, Accessible.CheckBox);
        verify(done.Accessible.checkable && !done.Accessible.checked);

        clickVisible(done);
        compare(selectionPart("count").text, "1 selecionado");
        verify(findChild(box, "check-icon").visible && done.Accessible.checked);
        verify(selectionPart("remove").enabled);
        clickVisible(live);
        compare(selectionPart("count").text, "1 selecionado");
        clickVisible(selectionPart("all"));
        compare(selectionPart("count").text, "2 selecionados");
        clickVisible(done);
        compare(selectionPart("count").text, "1 selecionado");
        verify(!done.Accessible.checked);
        // A mark goes with the right to remove what it marks.
        jobs.setProperty(2, "canRemove", false);
        tryCompare(selectionPart("count"), "text", "Nenhum selecionado");
        mouseClick(done, done.width / 2, done.height / 2, Qt.RightButton);
        verify(!cardMenu().visible, "no card menu during the selection");
        clickVisible(done);
        compare(selectionPart("count").text, "1 selecionado");

        clickVisible(selectionPart("cancel"));
        verify(!findChild(shell, "downloads-selection").visible);
        verify(findChild(shell, "downloads-toolbar").visible);
        tryCompare(select, "activeFocus", true);
        verify(done.moreControl.visible && !box.visible);
        compare(done.Accessible.role, Accessible.ListItem);
        beginSelection();
        compare(selectionPart("count").text, "Nenhum selecionado", "a new selection starts empty");
        compare(downloads.removals, []);
    }
    function test_selectAllTakesOnlyWhatTheFilterShows() {
        addRemovableJobs();
        const panel = openDownloads();
        panel.jobFilter = 1;
        beginSelection();
        clickVisible(selectionPart("all"));
        compare(selectionPart("count").text, "1 selecionado");
        openRemovalDialog();
        clickVisible(findChild(shell, "downloads-remove-confirm"));
        compare(downloads.removals, ["gone:false"]);
    }
    function test_selectionEndsWithThePageOrWithNothingToRemove() {
        addRemovableJobs();
        const panel = openDownloads();
        const bar = findChild(shell, "downloads-selection");
        beginSelection();
        jobs.clear();
        tryCompare(bar, "visible", false);
        addRemovableJobs();
        tryCompare(findChild(shell, "downloads-select"), "visible", true);
        beginSelection();
        clickVisible(selectionPart("all"));
        openRemovalDialog();
        panel.close();
        tryCompare(removalDialog(), "visible", false);
        verify(!bar.visible);
        openDownloads();
        verify(!bar.visible && findChild(shell, "downloads-toolbar").visible);
        compare(downloads.removals, []);
    }
    function test_removalFromTheListKeepsTheFilesUnlessAsked() {
        downloads.removalFiles = {
            "count": 1,
            "kept": []
        };
        addRemovableJobs();
        openDownloads();
        beginSelection();
        clickVisible(selectionPart("all"));
        const remove = selectionPart("remove");
        let dialog = openRemovalDialog();
        compare(dialogTitle(dialog).text, "Remover 2 downloads da lista?");
        const cancel = findChild(shell, "downloads-remove-cancel");
        const confirm = findChild(shell, "downloads-remove-confirm");
        const files = findChild(shell, "downloads-remove-files");
        const warning = findChild(shell, "downloads-remove-warning");
        tryCompare(cancel, "activeFocus", true);
        compare(dialogConsequence(dialog).text, "A música continua no computador e no RC Music.");
        compare(files.text, "Apagar também o arquivo MP3");
        verify(files.visible && !files.checked && !warning.visible);
        compare(confirm.text, "Remover");
        compare(confirm.kind, AuroraButton.Primary);

        clickVisible(files);
        verify(files.checked && warning.visible);
        compare(warning.text, "1 arquivo vai para a Lixeira e sai da fila, da biblioteca e das playlists.");
        compare(warning.tone, AuroraFeedback.Warning);
        compare(files.Accessible.description, warning.text);
        compare(dialogConsequence(dialog).text, "Se restaurar da Lixeira, adicione de novo ao RC Music.");
        verify(confirm.Accessible.description.includes("Lixeira"));
        compare(confirm.text, "Remover e apagar");
        compare(confirm.kind, AuroraButton.DangerFilled);
        ["downloads-remove-files", "downloads-remove-cancel", "downloads-remove-confirm"].forEach(name => verifyTarget(findChild(shell, name)));
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        tryCompare(remove, "activeFocus", true);
        compare(downloads.removals, []);
        compare(selectionPart("count").text, "2 selecionados", "giving up keeps the selection");

        // The question never opens with the files already chosen.
        dialog = openRemovalDialog();
        verify(!files.checked && confirm.text === "Remover");
        clickVisible(confirm);
        compare(downloads.removals, ["done,gone:false"]);
        tryCompare(dialog, "visible", false);
        verify(!findChild(shell, "downloads-selection").visible, "the removal ends the selection");
        const list = findChild(shell, "downloads-list");
        tryCompare(list, "activeFocus", true);

        beginSelection();
        clickVisible(rowAt(0));
        dialog = openRemovalDialog();
        compare(dialogTitle(dialog).text, "Remover 1 download da lista?");
        clickVisible(files);
        clickVisible(confirm);
        compare(downloads.removals, ["done,gone:false", "done:true"]);
    }
    function test_removalSaysWhatHappensToTheFiles_data() {
        return [
            {
                tag: "no-file",
                count: 0,
                open: false,
                consequence: "Nenhum arquivo de música será apagado.",
                choice: ""
            },
            {
                tag: "open-song",
                count: 0,
                open: true,
                consequence: "A música aberta no player só pode sair da lista agora. O arquivo continua no computador.",
                choice: ""
            },
            {
                tag: "several",
                count: 3,
                open: false,
                consequence: "As músicas continuam no computador e no RC Music.",
                choice: "Apagar também os arquivos MP3",
                warning: "3 arquivos vão para a Lixeira e saem da fila, da biblioteca e das playlists."
            },
            {
                tag: "several-and-open-song",
                count: 2,
                open: true,
                consequence: "As músicas continuam no computador e no RC Music.",
                choice: "Apagar também os arquivos MP3",
                warning: "2 arquivos vão para a Lixeira e saem da fila, da biblioteca e das playlists. A música aberta no player não será apagada e continua na lista."
            }
        ];
    }
    function test_removalSaysWhatHappensToTheFiles(data) {
        downloads.removalFiles = {
            "count": data.count,
            "kept": data.open ? ["gone"] : []
        };
        addRemovableJobs();
        openDownloads();
        beginSelection();
        clickVisible(selectionPart("all"));
        const dialog = openRemovalDialog();
        compare(dialogConsequence(dialog).text, data.consequence);
        const files = findChild(shell, "downloads-remove-files");
        compare(files.visible, data.choice.length > 0);
        if (data.choice.length > 0) {
            compare(files.text, data.choice);
            clickVisible(files);
            compare(findChild(shell, "downloads-remove-warning").text, data.warning);
        }
        // What was told to stay goes along: the player may be on another song by now.
        clickVisible(findChild(shell, "downloads-remove-confirm"));
        compare(downloads.removalKept, downloads.removalFiles.kept);
        tryCompare(dialog, "visible", false);
    }
    function test_removalNeedsTheHistoryFreeAndAcceptance() {
        addRemovableJobs();
        openDownloads();
        beginSelection();
        clickVisible(selectionPart("all"));
        downloads.canRemoveDownloads = false;
        verify(!selectionPart("remove").enabled);
        downloads.canRemoveDownloads = true;
        const dialog = openRemovalDialog();
        const confirm = findChild(shell, "downloads-remove-confirm");
        downloads.canRemoveDownloads = false;
        verify(!confirm.enabled, "the history became busy meanwhile");
        downloads.canRemoveDownloads = true;
        downloads.removalAccepted = false;
        clickVisible(confirm);
        compare(downloads.removals, ["done,gone:false"]);
        tryCompare(dialog, "visible", false);
        compare(selectionPart("count").text, "2 selecionados", "a refused removal keeps the selection");
    }
    function test_cardMenuRemovesOneDownload() {
        addRemovableJobs();
        openDownloads();
        openCardMenu(rowAt(1));
        compare(shownCardMenuEntries(), ["information"], "a running download is cancelled first");
        keyClick(Qt.Key_Escape);
        tryCompare(cardMenu(), "visible", false);
        openCardMenu(rowAt(0));
        compare(shownCardMenuEntries(), ["information", "separator", "remove"]);
        const entry = menuEntry("remove");
        compare(entry.text, "Remover da lista…");
        compare(entry.iconName, "trash");
        downloads.canRemoveDownloads = false;
        verify(!entry.enabled);
        downloads.canRemoveDownloads = true;
        verify(entry.enabled);
        mouseClick(entry);
        const dialog = removalDialog();
        tryCompare(dialog, "opened", true);
        compare(dialogTitle(dialog).text, "Remover 1 download da lista?");
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        tryCompare(shell, "activeFocusItem", rowAt(0));
        compare(downloads.removals, []);
        triggerCardMenuItem(rowAt(0), "remove");
        tryCompare(dialog, "opened", true);
        clickVisible(findChild(shell, "downloads-remove-confirm"));
        compare(downloads.removals, ["done:false"]);
        verify(!findChild(shell, "downloads-selection").visible);
    }
    QtObject {
        id: songEditor
        property var edited: []
        property var editedMany: []
        property string problem: ""
        signal opened
        signal openedMany
        function queuedFile(_id) {
            return "";
        }
        function editMany(files, jobIds) {
            editedMany = editedMany.concat([files.join() + "|" + jobIds.join()]);
        }
        function editDownload(jobId) {
            edited = edited.concat([jobId]);
        }
    }
    QtObject {
        id: playlistsFake
        property bool ready: true
        property bool interactionAllowed: true
        property bool busy: false
        property bool hasPendingChange: false
        property bool canRetrySave: false
        property bool canAddFiles: true
        property bool canReplaceFile: true
        property string statusText: ""
        property string selectedPlaylistId: ""
        property var entries: []
        function selectPlaylist(id) {
            return true;
        }
        function retryLoad() {
            return true;
        }
        property var playlists: [
            {
                "id": "p1",
                "name": "Estrada"
            },
            {
                "id": "p2",
                "name": "Chuva"
            }
        ]
    }
    // Done (removable, with a song), live (a song on its way) and gone (removable, no song).
    function addMixedJobs() {
        addRemovableJobs();
        jobs.setProperty(0, "canEditSong", true);
        jobs.setProperty(1, "canEditSong", true);
    }
    function test_selectionMarksDownloadsWithASong() {
        addMixedJobs();
        openDownloads();
        beginSelection();
        verify(!selectionPart("edit").visible, "no edit without the binding");
        clickVisible(rowAt(1));
        compare(selectionPart("count").text, "Nenhum selecionado", "without song actions only removals mark");
        clickVisible(selectionPart("cancel"));
        shell.songEdit = songEditor;
        beginSelection();
        const live = rowAt(1);
        const box = findChild(live, "download-check");
        verify(box.visible, "a song on its way can be marked");
        verify(!findChild(live, "download-remove-blocked").visible);
        compare(live.Accessible.role, Accessible.CheckBox);
        clickVisible(rowAt(1));
        compare(selectionPart("count").text, "1 selecionado");
        verify(selectionPart("edit").enabled);
        verify(!selectionPart("remove").enabled, "it cannot leave the list yet");
        clickVisible(selectionPart("all"));
        compare(selectionPart("count").text, "3 selecionados");
    }
    function test_mixedSelectionActsOnWhatApplies() {
        shell.songEdit = songEditor;
        shell.playlists = playlistsFake;
        addMixedJobs();
        openDownloads();
        beginSelection();
        clickVisible(selectionPart("all"));
        // The playlist takes only the downloads with a song.
        clickVisible(selectionPart("playlist"));
        const menu = findChild(shell, "downloads-selection-playlists");
        tryCompare(menu, "opened", true);
        mouseClick(findChild(menu, "downloads-selection-playlist-choice-p2"));
        compare(downloads.playlistAdds, ["done,live>p2"]);
        tryCompare(findChild(shell, "downloads-selection-feedback"), "text", "2 músicas foram para a playlist “Chuva”.");
        verify(findChild(shell, "downloads-selection").visible, "the selection stays for the next action");
        // The removal takes only what can leave the list.
        const dialog = openRemovalDialog();
        compare(dialogTitle(dialog).text, "Remover 2 downloads da lista?");
        clickVisible(findChild(shell, "downloads-remove-confirm"));
        compare(downloads.removals, ["done,gone:false"]);
    }
    function test_aFailedPlaylistAddSaysSo() {
        shell.songEdit = songEditor;
        shell.playlists = playlistsFake;
        downloads.playlistAccepted = false;
        addMixedJobs();
        openDownloads();
        beginSelection();
        clickVisible(rowAt(0));
        clickVisible(selectionPart("playlist"));
        const menu = findChild(shell, "downloads-selection-playlists");
        tryCompare(menu, "opened", true);
        mouseClick(findChild(menu, "downloads-selection-playlist-choice-p1"));
        tryCompare(findChild(shell, "downloads-selection-feedback"), "text", "Não foi possível adicionar à playlist agora. Confira a página Playlists e tente novamente.");
    }
    function test_editManyFromActivity() {
        songEditor.editedMany = [];
        shell.songEdit = songEditor;
        addMixedJobs();
        openDownloads();
        beginSelection();
        clickVisible(rowAt(2));
        verify(!selectionPart("edit").enabled, "gone left no song");
        clickVisible(rowAt(1));
        clickVisible(rowAt(0));
        verify(selectionPart("edit").enabled);
        compare(selectionPart("edit").text, "Editar informações…");
        clickVisible(selectionPart("edit"));
        compare(songEditor.editedMany, ["|done,live"], "in the order of the list, not of the clicks");
    }
    function test_noNewPlaylistInActivity() {
        shell.songEdit = songEditor;
        shell.playlists = playlistsFake;
        addMixedJobs();
        openDownloads();
        beginSelection();
        clickVisible(rowAt(0));
        clickVisible(selectionPart("playlist"));
        const menu = findChild(shell, "downloads-selection-playlists");
        tryCompare(menu, "opened", true);
        verify(!findChild(menu, "downloads-selection-playlist-new").visible);
        verify(findChild(menu, "downloads-selection-playlist-choice-p1").visible);
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
    }
    function test_cardMenuEditsTheInformationOfTheSong() {
        songEditor.edited = [];
        addJob("failed", "failed", "Falhou", false, false, false, 0);
        addJob("active", "downloading", "Baixando", true, false, false, 0.5);
        jobs.setProperty(1, "canEditSong", true);
        openDownloads();
        openCardMenu(rowAt(1));
        compare(shownCardMenuEntries(), ["information"], "there is nothing to edit with");
        keyClick(Qt.Key_Escape);
        tryCompare(cardMenu(), "visible", false);
        shell.songEdit = songEditor;
        openCardMenu(rowAt(0));
        compare(shownCardMenuEntries(), ["information"], "this one leaves no song");
        keyClick(Qt.Key_Escape);
        tryCompare(cardMenu(), "visible", false);
        openCardMenu(rowAt(1));
        compare(shownCardMenuEntries(), ["information", "edit"]);
        compare(menuEntry("edit").text, "Editar informações…");
        compare(menuEntry("edit").iconName, "pencil");
        mouseClick(menuEntry("edit"));
        tryCompare(cardMenu(), "visible", false);
        tryCompare(songEditor, "edited", ["active"]);
        tryCompare(shell, "activeFocusItem", rowAt(1));
    }
    function test_cardMenuHasNoRemovalWithoutItsBinding() {
        downloads = createTemporaryObject(plainBindingComponent, testCase);
        addRemovableJobs();
        openDownloads();
        verify(!findChild(shell, "downloads-select").visible);
        openCardMenu(rowAt(0));
        compare(shownCardMenuEntries(), ["information"]);
    }
    function test_selectionFromTheKeyboard() {
        driver.enqueueLocalSelection(["C:/Music/A.mp3", "C:/Music/B.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        const pauses = driver.localPauseCount();
        addRemovableJobs();
        const panel = openDownloads();
        const list = findChild(shell, "downloads-list");
        const bar = findChild(shell, "downloads-selection");
        const select = findChild(shell, "downloads-select");
        const dialog = removalDialog();
        const count = selectionPart("count");

        // Outside the selection, Delete asks about the current download alone.
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Delete);
        verify(!dialog.visible, "a running download does not leave");
        keyClick(Qt.Key_Home);
        keyClick(Qt.Key_Delete);
        tryCompare(dialog, "opened", true);
        compare(dialogTitle(dialog).text, "Remover 1 download da lista?");
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        tryCompare(shell, "activeFocusItem", list.currentItem);

        select.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(bar, "visible", true);
        tryCompare(shell, "activeFocusItem", list.currentItem);
        keyClick(Qt.Key_Space);
        compare(count.text, "1 selecionado");
        keyClick(Qt.Key_Return);
        compare(count.text, "Nenhum selecionado");
        keyClick(Qt.Key_Delete);
        verify(!dialog.visible, "nothing is marked");
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Space);
        compare(count.text, "Nenhum selecionado");
        keyClick(Qt.Key_A, Qt.ControlModifier);
        compare(count.text, "2 selecionados");
        keyClick(Qt.Key_Menu);
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        verify(!cardMenu().visible);
        keyClick(Qt.Key_Delete);
        tryCompare(dialog, "opened", true);
        compare(dialogTitle(dialog).text, "Remover 2 downloads da lista?");
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);

        // Shift+Tab walks the bar back to the folder; Tab from the list leaves the page.
        list.currentItem.forceActiveFocus(Qt.TabFocusReason);
        for (const name of ["cancel", "remove", "all"]) {
            keyClick(Qt.Key_Backtab);
            tryCompare(selectionPart(name), "activeFocus", true);
        }
        keyClick(Qt.Key_Backtab);
        tryCompare(findChild(shell, "downloads-open-folder"), "activeFocus", true);
        for (const name of ["all", "remove", "cancel"]) {
            keyClick(Qt.Key_Tab);
            tryCompare(selectionPart(name), "activeFocus", true);
        }
        keyClick(Qt.Key_Tab);
        tryCompare(list, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => !inside(shell.activeFocusItem, panel.contentItem));

        list.currentItem.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Escape);
        verify(!bar.visible && panel.opened, "Esc ends the selection first");
        verify(list.activeFocus);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !panel.visible);
        compare(driver.localPauseCount(), pauses);
        compare(downloads.removals, []);
    }
    function test_removalResultIsShownUntilThePageCloses() {
        addRemovableJobs();
        const panel = openDownloads();
        const feedback = findChild(shell, "downloads-removal-feedback");
        verify(!feedback.visible);
        downloads.removalText = "2 downloads removidos da lista.";
        verify(feedback.visible);
        compare(feedback.text, "2 downloads removidos da lista.");
        compare(feedback.tone, AuroraFeedback.Success);
        downloads.removalProblem = true;
        compare(feedback.tone, AuroraFeedback.Error);
        panel.close();
        compare(downloads.removalText, "");
        openDownloads();
        downloads.removalText = "1 download removido da lista.";
        beginSelection();
        verify(!feedback.visible, "a new selection clears the last result");
    }
    function test_recoveredImportConfirmation() {
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 1);
        jobs.setProperty(0, "canImportRecovered", true);
        openDownloads();
        const action = rowAt(0).primaryControl;
        clickVisible(action);
        const dialog = findChild(shell, "download-import-confirmation");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        compare(dialogTitle(dialog).text, "Adicionar à fila?");
        compare(dialogConsequence(dialog).text, "O MP3 validado vai para a fila, sem começar a tocar. O arquivo continua onde está.");
        compare(dialogConsequence(dialog).textFormat, Text.PlainText);
        const cancel = findChild(shell, "download-import-cancel");
        const confirm = findChild(shell, "download-import-confirm");
        tryCompare(cancel, "activeFocus", true);
        compare(cancel.text, "Cancelar");
        compare(confirm.text, "Adicionar à fila");
        compare(confirm.kind, AuroraButton.Primary);
        verify(confirm.enabled);
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        tryCompare(action, "activeFocus", true);
        compare(downloads.importedIds.length, 0);
    }
    function test_discardConfirmationIsDestructive_data() {
        return [
            {
                tag: "temporaries",
                withoutFiles: false,
                consequence: "O RC Music confere os arquivos novamente e pode apagar os temporários deste download que ainda existirem. O MP3 final, se existir, continua. Depois de encerrar todos os itens, você pode arquivar o download."
            },
            {
                tag: "without-files",
                withoutFiles: true,
                consequence: "A verificação não encontrou os arquivos deste download. O RC Music confere mais uma vez antes de encerrar. Depois de encerrar todos os itens, você pode arquivar o download."
            }
        ];
    }
    function test_discardConfirmationIsDestructive(data) {
        addJob("partials-a", "interrupted", "Interrompido", false, false, false, 0.3);
        jobs.setProperty(0, "canDiscardPartials", true);
        jobs.setProperty(0, "recoveryWithoutFiles", data.withoutFiles);
        openDownloads();
        const card = rowAt(0);
        const more = findChild(card, "download-more");
        const menu = openCardMenuByKeyboard(card);
        const discard = menuEntry("discard");
        discard.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(menu, "visible", false);
        const dialog = findChild(shell, "downloads-discard-confirmation");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        compare(dialogTitle(dialog).text, "Encerrar a recuperação deste download?");
        compare(dialogConsequence(dialog).text, data.consequence);
        compare(dialogConsequence(dialog).textFormat, Text.PlainText);
        const cancel = findChild(shell, "download-discard-cancel");
        const confirm = findChild(shell, "download-discard-confirm");
        tryCompare(cancel, "activeFocus", true);
        compare(cancel.text, "Cancelar");
        compare(confirm.text, "Encerrar recuperação");
        compare(confirm.kind, AuroraButton.DangerFilled);
        verify(confirm.enabled);
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        tryCompare(more, "activeFocus", true);
        compare(downloads.discardedIds.length, 0);
    }
    function test_exitConfirmationOffersBack() {
        downloads.warningText = "Não foi possível salvar o histórico de downloads.";
        downloads.canCloseAfterFinalSaveFailure = true;
        openDownloads();
        const more = findChild(shell, "downloads-attention-more");
        triggerAttentionItem("downloads-attention-menu-exit");
        const dialog = findChild(shell, "downloads-exit-confirmation");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        compare(dialogTitle(dialog).text, "Sair sem salvar o histórico?");
        compare(dialogConsequence(dialog).text, "O histórico de downloads não foi salvo, e as últimas mudanças podem se perder. Nenhum arquivo será apagado.");
        compare(dialogConsequence(dialog).textFormat, Text.PlainText);
        const back = findChild(shell, "downloads-exit-confirmation-cancel");
        const confirm = findChild(shell, "downloads-exit-confirmation-confirm");
        tryCompare(back, "activeFocus", true);
        compare(back.text, "Voltar");
        compare(confirm.text, "Sair sem salvar");
        compare(confirm.kind, AuroraButton.DangerFilled);
        keyClick(Qt.Key_Return);
        tryCompare(dialog, "visible", false);
        tryCompare(more, "activeFocus", true);
        compare(downloads.unsafeCloses, 0);
        verify(!presenter.exiting);
        triggerAttentionItem("downloads-attention-menu-exit");
        tryCompare(dialog, "opened", true);
        clickVisible(confirm);
        compare(downloads.unsafeCloses, 1);
        verify(presenter.exitCommitted);
    }
    // Each confirmation acts only on the consent it opened with: once that is gone, its confirm is off or the
    // dialog is closed, and a late confirmed() reaches nothing.
    function test_confirmationsFollowTheirDownloadAndToken() {
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 1);
        jobs.setProperty(0, "canImportRecovered", true);
        addJob("partials-b", "interrupted", "Interrompido", false, false, false, 0.3);
        jobs.setProperty(1, "canDiscardPartials", true);
        downloads.canArchiveSettled = true;
        openDownloads();

        clickVisible(findChild(shell, "downloads-archive"));
        const archive = findChild(shell, "downloads-archive-confirmation");
        tryCompare(archive, "opened", true);
        const archiveConfirm = findChild(shell, "downloads-archive-confirmation-confirm");
        downloads.archiveConsentToken = "archive-elsewhere";
        tryVerify(() => !archiveConfirm.enabled || !archive.visible, 5000, "the archive confirmation follows its token");
        archive.confirmed();
        tryCompare(archive, "visible", false);
        archive.confirmed();
        compare(downloads.archiveConfirmCalls, 0, "a late confirmation does not reach the binding");
        compare(downloads.archives, 0);

        triggerCardMenuItem(rowAt(1), "discard");
        const discard = findChild(shell, "downloads-discard-confirmation");
        tryCompare(discard, "opened", true);
        const discardConfirm = findChild(shell, "download-discard-confirm");
        downloads.discardConsentToken = "discard-elsewhere";
        tryVerify(() => !discardConfirm.enabled || !discard.visible, 5000, "the discard confirmation follows its token");
        discard.confirmed();
        tryCompare(discard, "visible", false);
        discard.confirmed();
        compare(downloads.discardConfirmCalls, 0, "a late confirmation does not reach the binding");
        compare(downloads.discardedIds.length, 0);

        clickVisible(rowAt(0).primaryControl);
        const importing = findChild(shell, "download-import-confirmation");
        tryCompare(importing, "opened", true);
        const importConfirm = findChild(shell, "download-import-confirm");
        jobs.remove(0);
        tryVerify(() => !importConfirm.enabled || !importing.visible, 5000, "the import confirmation follows its download");
        importing.confirmed();
        tryCompare(importing, "visible", false);
        importing.confirmed();
        compare(downloads.importedIds.length, 0);

        downloads.warningText = "Não foi possível salvar o histórico de downloads.";
        downloads.canCloseAfterFinalSaveFailure = true;
        triggerAttentionItem("downloads-attention-menu-exit");
        const exit = findChild(shell, "downloads-exit-confirmation");
        tryCompare(exit, "opened", true);
        const exitConfirm = findChild(shell, "downloads-exit-confirmation-confirm");
        downloads.warningText = "O histórico mudou.";
        tryVerify(() => !exitConfirm.enabled || !exit.visible, 5000, "the exit confirmation follows the failure it was opened for");
        exit.confirmed();
        tryCompare(exit, "visible", false);
        exit.confirmed();
        compare(downloads.unsafeCloses, 0);
        verify(!presenter.exiting);
    }
    function verticalBar(view) {
        const children = view.children;
        for (let index = 0; index < children.length; ++index) {
            const child = children[index];
            if (child.orientation === Qt.Vertical && child.size !== undefined)
                return child;
        }
        return null;
    }
    // Information longer than the area opens at its top: the dialog does not scroll past the frame, and the area scrolls.
    function test_longInformationOpensAtTheTop() {
        addJob("history-a", "failed", "Falhou", false, false, false, 0);
        downloads.informationTail = "\nFase dos contadores: downloading\nUnidades concluídas na fase: 3\nUnidades totais na fase: 10\nNova tentativa: Revise os arquivos deste download antes de baixar novamente. Depois, se precisar, envie o item novamente pelo navegador.\nArquivo final: ainda não validado nem adicionado à fila\nTemporários: nenhum reconhecido\nRevisão: Os arquivos não batem com o histórico. Nada foi apagado; não use este resultado como um áudio validado. Você pode verificar novamente.\nValidação: nenhuma";
        openDownloads();
        triggerCardMenuItem(rowAt(0), "information");
        const dialog = findChild(shell, "download-information-dialog");
        tryCompare(dialog, "opened", true);
        const text = findChild(shell, "download-information-text");
        tryCompare(text, "activeFocus", true);
        verify(waitForPolish(shell));
        verify(text.lineCount > 10, "the information is longer than the area: " + text.lineCount);
        const body = findChild(dialog.contentItem, "dialog-scroll").contentItem;
        compare(body.contentY, 0);
        const frame = findChild(dialog.contentItem, "textarea-frame");
        const top = frame.mapToItem(body, 0, 0).y;
        verify(top >= 0 && top + frame.height <= body.height + 0.5, "the whole frame is in view: " + top + " " + frame.height + " " + body.height);
        const bar = verticalBar(frame);
        verify(bar, "the area has its vertical bar");
        verify(bar.visible && bar.size < 1, "the area scrolls the rest of the information");
        keyClick(Qt.Key_Tab);
        tryCompare(findChild(shell, "download-copy-information"), "activeFocus", true);
        compare(body.contentY, 0);
    }
    function test_informationDialogShowsCopiesAndCloses() {
        addJob("history-a", "failed", "Falhou", false, false, false, 0);
        jobs.setProperty(0, "title", "Música %1 日本");
        openDownloads();
        const card = rowAt(0);
        const more = findChild(card, "download-more");
        const menu = openCardMenuByKeyboard(card);
        const dialog = findChild(shell, "download-information-dialog");
        verify(dialog);
        // The dialog opens only once the menu is gone.
        const order = [];
        const menuClosing = function () {
            order.push(dialog.visible ? "menu-closing-after-dialog" : "menu-closing");
        };
        const dialogShown = function () {
            order.push(menu.visible || menu.opened ? "dialog-before-menu-closed" : "dialog");
        };
        menu.aboutToHide.connect(menuClosing);
        dialog.aboutToShow.connect(dialogShown);
        const entry = menuEntry("information");
        entry.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(dialog, "opened", true);
        menu.aboutToHide.disconnect(menuClosing);
        dialog.aboutToShow.disconnect(dialogShown);
        compare(order, ["menu-closing", "dialog"]);
        compare(dialogTitle(dialog).text, "Informações do download");
        const close = findChild(shell, "download-information-dialog-close");
        verify(close && close.visible);
        compare(close.Accessible.name, "Fechar");
        const text = findChild(shell, "download-information-text");
        tryCompare(text, "activeFocus", true);
        compare(text.text, downloads.downloadInformation("history-a"));
        verify(text.text.includes("Música %1 日本"), "the information is shown literally");
        compare(text.textFormat, TextEdit.PlainText);
        verify(text.readOnly);
        compare(text.wrapMode, TextEdit.Wrap);
        compare(text.Accessible.name, "Informações do download");
        keyClick(Qt.Key_A, Qt.ControlModifier);
        compare(text.selectedText, text.text);
        const copy = findChild(shell, "download-copy-information");
        compare(copy.text, "Copiar informações");
        compare(copy.kind, AuroraButton.Tonal);
        compare(copy.iconName, "copy");
        const feedback = findChild(shell, "download-copy-feedback");
        verify(!feedback.visible);
        keyClick(Qt.Key_Tab);
        tryCompare(copy, "activeFocus", true);
        keyClick(Qt.Key_Return);
        compare(downloads.copiedIds, ["history-a"]);
        tryCompare(feedback, "visible", true);
        compare(dialog.copyState, DownloadInformationDialog.CopyState.Copied);
        compare(findChild(feedback, "feedback-text").text, "Informações copiadas.");
        compare(feedback.tone, AuroraFeedback.Success);
        downloads.copyAccepted = false;
        keyClick(Qt.Key_Return);
        compare(dialog.copyState, DownloadInformationDialog.CopyState.Failed);
        compare(findChild(feedback, "feedback-text").text, "Não foi possível copiar as informações.");
        compare(feedback.tone, AuroraFeedback.Error);
        verify(Qt.colorEqual(findChild(feedback, "feedback-text").color, shell.uiContract.errorColor));
        // The text follows its download while the dialog is open; the feedback was about the old text.
        jobs.setProperty(0, "title", "Música renomeada");
        tryVerify(() => text.text.includes("Música renomeada"));
        compare(text.text, downloads.downloadInformation("history-a"));
        verify(!feedback.visible);
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        tryCompare(more, "activeFocus", true);
        // The download that leaves closes the dialog.
        triggerCardMenuItem(card, "information");
        tryCompare(dialog, "opened", true);
        jobs.clear();
        tryCompare(dialog, "visible", false);
    }
    function test_finishedDownloadsSayWhereTheMp3Went() {
        addJob("in-library", "completed", "Concluído", false, false, false, 1);
        addJob("pending", "imported", "Adicionado à fila", false, false, false, 1);
        addJob("not-queued", "import_failed", "Baixado · falta adicionar à fila", false, true, false, 1);
        addJob("running", "downloading", "Baixando", true, false, false, 0.3);
        shell.library = libraryLedger;
        openDownloads();
        compare(findChild(rowAt(0), "download-destinations").Accessible.name, "MP3 pronto · Na fila · Na biblioteca");
        compare(shownChips(rowAt(0)), ["ready", "queue", "library"]);
        compare(findChild(rowAt(1), "download-destinations").Accessible.name, "MP3 pronto · Na fila · Ainda não está na biblioteca");
        compare(shownChips(rowAt(1)), ["ready", "queue", "library-pending"]);
        compare(findChild(rowAt(2), "download-destinations").Accessible.name, "MP3 pronto · Ainda não está na biblioteca");
        compare(shownChips(rowAt(2)), ["ready", "library-pending"]);
        verify(!findChild(rowAt(3), "download-destinations").visible);
        libraryLedger.downloadJobs = ["in-library", "pending"];
        const second = findChild(rowAt(1), "download-destinations");
        tryVerify(() => second.Accessible.name === "MP3 pronto · Na fila · Na biblioteca", 5000, second.Accessible.name);
        compare(shownChips(rowAt(1)), ["ready", "queue", "library"]);
        shell.library = null;
        const first = findChild(rowAt(0), "download-destinations");
        tryVerify(() => first.Accessible.name === "MP3 pronto · Na fila", 5000, first.Accessible.name);
        compare(shownChips(rowAt(0)), ["ready", "queue"]);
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
        const cancel = findChild(rowAt(1), "download-primary");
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
        const primary = findChild(row, "download-primary");
        verify(!primary.visible, "imported history has no action");
        primary.clicked();
        const menu = openCardMenu(row);
        compare(shownCardMenuEntries(), ["information"]);
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        verify(!visibleText(row).includes("never-show-me"));
        compare(jobs.cancelledIds.length, 0);
        compare(jobs.retriedIds.length, 0);
    }
    function test_interruptedFilesReviewUsesOnlyStableJobIdAndIsKeyboardAccessible() {
        addJob("interrupted-a", "interrupted", "Interrompido · precisa de revisão", false, false, false, 0.3);
        jobs.setProperty(0, "canReviewFiles", true);
        openDownloads();
        const row = rowAt(0);
        const review = findChild(row, "download-primary");
        const more = findChild(row, "download-more");
        verifyTarget(review);
        compare(review.text, "Verificar arquivos");
        compare(review.Accessible.name, "Áudio interrupted-a: Verificar arquivos");
        compare(review.iconName, "check-circle");
        review.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(downloads.reviewedIds.length, 1);
        compare(downloads.reviewedIds[0], "interrupted-a");
        jobs.setProperty(0, "reviewBusy", true);
        jobs.setProperty(0, "canReviewFiles", false);
        jobs.setProperty(0, "reviewText", "Verificando arquivos locais; nada será alterado.");
        tryCompare(review, "enabled", false);
        compare(review.text, "Verificando arquivos…");
        tryCompare(more, "activeFocus", true);
        verify(visibleText(row).includes("Verificando arquivos locais"));
        jobs.setProperty(0, "reviewBusy", false);
        jobs.setProperty(0, "canReviewFiles", true);
        jobs.setProperty(0, "reviewText", "Arquivo final encontrado, ainda não validado nem adicionado à fila.");
        tryCompare(review, "text", "Verificar novamente");
        verify(!visibleText(row).includes("never-show-me"));
        compare(jobs.cancelledIds.length, 0);
        compare(jobs.retriedIds.length, 0);
        compare(presenter.playbackState, PlayerPresenter.Unloaded);
        verify(more.activeFocus);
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
        const card = rowAt(0);
        const more = findChild(card, "download-more");
        verifyTarget(more);
        const menu = openCardMenuByKeyboard(card);
        const discard = menuEntry("discard");
        compare(discard.text, "Encerrar recuperação…");
        compare(discard.Accessible.name, discard.text);
        discard.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(menu, "visible", false);
        compare(downloads.discardedIds.length, 0);
        const popup = findChild(shell, "downloads-discard-confirmation");
        verify(popup);
        tryVerify(function () {
            return popup.opened;
        });
        const advice = visibleText(popup.contentItem);
        verify(advice.includes("MP3 final"));
        verify(advice.includes("temporários deste download que ainda existirem"));
        verify(advice.includes("arquivar o download"));
        compare(findChild(popup.contentItem, "confirm-consequence").textFormat, Text.PlainText);
        compare(findChild(shell, "download-discard-cancel").Accessible.name, "Cancelar");
        verify(popup.x >= 0 && popup.y >= 0);
        verify(popup.x + popup.width <= shell.width && popup.y + popup.height <= shell.height);
        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !popup.visible;
        });
        compare(downloads.discardedIds.length, 0);
        compare(downloads.discardConsentToken, "");
        tryCompare(more, "activeFocus", true);
        triggerCardMenuItem(card, "discard");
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
        triggerCardMenuItem(rowAt(0), "discard");
        const popup = findChild(shell, "downloads-discard-confirmation");
        const cancel = findChild(shell, "download-discard-cancel");
        const confirm = findChild(shell, "download-discard-confirm");
        tryCompare(popup, "opened", true);
        tryCompare(cancel, "activeFocus", true);
        compare(findChild(popup.contentItem, "confirm-consequence").text, "A verificação não encontrou os arquivos deste download. O RC Music confere mais uma vez antes de encerrar. Depois de encerrar todos os itens, você pode arquivar o download.");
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
        triggerCardMenuItem(rowAt(0), "discard");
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
        triggerCardMenuItem(rowAt(0), "discard");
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
        triggerCardMenuItem(rowAt(0), "discard");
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
        const cancel = findChild(first, "download-primary");
        verifyTarget(cancel);
        verify(cancel.enabled);
        clickVisible(cancel);
        compare(jobs.cancelledIds.length, 1);
        compare(jobs.cancelledIds[0], "cancel-a");
        jobs.remove(0);
        const second = rowAt(0);
        const retry = findChild(second, "download-primary");
        verifyTarget(retry);
        compare(retry.text, "Adicionar à fila");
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
        tryCompare(last.primaryControl, "activeFocus", true);
        keyClick(Qt.Key_Return);
        compare(jobs.cancelledIds, ["job-39"]);
        keyClick(Qt.Key_Backtab);
        // Back to the card: the list's navigation focus.
        tryCompare(shell, "activeFocusItem", last);
        verify(last.cursorFocused);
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
    // From the notice's ⋯: the lyrics open once the menu has closed, and give the focus back to the ⋯. The
    // dangerous exit stands apart, after a separator.
    function test_lyricsReviewFromTheNoticeMenuOpensAfterTheMenuCloses() {
        downloads.canRetryFinalSave = true;
        downloads.canCloseAfterFinalSaveFailure = true;
        downloads.lyrics = createTemporaryObject(lyricsComponent, testCase);
        const panel = openDownloads();
        const more = findChild(shell, "downloads-attention-more");
        verifyTarget(more);
        more.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const menu = findChild(shell, "downloads-attention-menu");
        tryCompare(menu, "opened", true);
        const shown = [];
        for (let index = 0; index < menu.count; ++index) {
            const entry = menu.itemAt(index);
            if (entry && entry.visible && entry.height > 0)
                shown.push(entry instanceof AuroraMenuSeparator ? "separator" : entry.objectName.replace("downloads-attention-menu-", ""));
        }
        compare(shown, ["review-lyrics", "separator", "exit"]);
        const dialog = findChild(shell, "download-lyrics-panel");
        verify(dialog && !dialog.visible);
        // The page opens the lyrics from the menu's closed: the menu is gone when they begin to show.
        const order = [];
        const menuHidden = () => {
            if (!menu.visible)
                order.push("menu hidden, lyrics shown: " + dialog.visible);
        };
        const lyricsOpening = () => order.push("lyrics opening, menu shown: " + menu.visible);
        menu.visibleChanged.connect(menuHidden);
        dialog.aboutToShow.connect(lyricsOpening);
        mouseClick(attentionMenuItem(menu, "downloads-attention-menu-review-lyrics"));
        tryCompare(dialog, "opened", true);
        menu.visibleChanged.disconnect(menuHidden);
        dialog.aboutToShow.disconnect(lyricsOpening);
        compare(order, ["menu hidden, lyrics shown: false", "lyrics opening, menu shown: false"]);
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        tryCompare(more, "activeFocus", true);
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
        const cancel = findChild(confirmation, "downloads-exit-confirmation-cancel");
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
    function test_edgeControlsKeepTheirFocusRingInView_data() {
        return [
            {
                tag: "720x520",
                width: 720,
                height: 520,
                wraps: true
            },
            {
                tag: "1440x900",
                width: 1440,
                height: 900,
                wraps: false
            }
        ];
    }
    // The page viewport clips what passes its edges: the ring of a control at an edge must still be whole.
    function test_edgeControlsKeepTheirFocusRingInView(data) {
        addJob("done", "completed", "Concluído", false, false, false, 1);
        downloads.canArchiveSettled = true;
        shell.width = data.width;
        shell.height = data.height;
        const panel = openDownloads();
        const viewport = findChild(panel, "page-viewport");
        const filters = findChild(shell, "downloads-filters");
        const archive = findChild(shell, "downloads-archive");
        // The narrow window wraps the archive action to a line of its own, against the left edge.
        compare(archive.y > filters.y, data.wraps);
        for (const name of ["downloads-open-folder", "downloads-archive"]) {
            const control = findChild(shell, name);
            control.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(control, "activeFocus", true);
            verify(waitForPolish(shell));
            const ring = findChild(control, "focus-ring");
            tryCompare(ring, "visible", true);
            tryVerify(() => {
                const p = ring.mapToItem(viewport, 0, 0);
                return p.x >= -0.5 && p.y >= -0.5 && p.x + ring.width <= viewport.width + 0.5 && p.y + ring.height <= viewport.height + 0.5;
            }, 2000, name + " keeps its whole ring in view");
        }
    }
    function test_emptyActivityUsesTheEmptyState() {
        openDownloads();
        const empty = findChild(shell, "downloads-empty");
        verify(empty && empty.visible);
        compare(findChild(empty, "empty-title").text, "Nenhum download ainda.");
        compare(findChild(empty, "empty-icon").iconName, "activity");
        verify(!findChild(empty, "downloads-empty-primary").visible, "the empty state has no action of its own");
        verify(!findChild(empty, "downloads-empty-secondary").visible);
        const list = findChild(shell, "downloads-list");
        verify(list.activeFocusOnTab, "the empty list is still the list's stop");
        compare(list.Accessible.role, Accessible.List);
        compare(list.Accessible.name, "Atividade");
        compare(list.Accessible.description, "Nenhum download ainda.");
        // A stop the eye can find: the list's own ring, as the cards wear it, whole inside the clipped list.
        const ring = findChild(list, "focus-ring");
        verify(!ring || !ring.visible, "no ring before the list has the focus");
        list.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(list, "activeFocus", true);
        verify(ring && ring.visible, "the focused empty list shows its ring");
        compare(ring.border.width, 3);
        verify(Qt.colorEqual(ring.border.color, shell.uiContract.focusColor));
        const corner = ring.mapToItem(list, 0, 0);
        verify(corner.x >= -0.5 && corner.y >= -0.5 && corner.x + ring.width <= list.width + 0.5 && corner.y + ring.height <= list.height + 0.5, "the clip of the list does not cut the ring");
        clickVisible(filterOption(3));
        tryCompare(findChild(empty, "empty-title"), "text", "Nenhum download aguardando.");
        compare(list.Accessible.description, "Nenhum download aguardando.");
        list.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(list, "activeFocus", true);
        verify(ring.visible, "the ring follows the focus back to the empty list");
        addJob("waiting", "queued", "Aguardando", true, false, true, 0);
        tryCompare(empty, "visible", false);
        compare(list.Accessible.description, "");
        // The first download becomes the current card of the focused list, and wears the ring instead of the list.
        tryVerify(() => list.currentItem !== null);
        tryCompare(ring, "visible", false);
        verify(findChild(list.currentItem, "focus-ring").visible, "the current card wears the ring");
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
        const confirm = findChild(shell, "downloads-exit-confirmation-confirm");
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
        verifyTarget(findChild(rowAt(0), "download-primary"));
        verifyTarget(findChild(rowAt(0), "download-more"));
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
        const more = findChild(row, "download-more");
        verifyTarget(more);
        compare(downloads.validatedIds.length, 0, "Opening the panel never validates media");
        let menu = openCardMenuByKeyboard(row);
        const validate = menuEntry("validate");
        compare(validate.text, "Validar MP3");
        compare(validate.Accessible.name, "Validar MP3");
        keyClick(Qt.Key_Down);
        tryCompare(validate, "activeFocus", true);
        keyClick(Qt.Key_Return);
        tryCompare(menu, "visible", false);
        compare(downloads.validatedIds.length, 1);
        compare(downloads.validatedIds[0], "final-a");
        tryCompare(more, "activeFocus", true);
        jobs.setProperty(0, "canValidateMedia", false);
        jobs.setProperty(0, "validationBusy", true);
        jobs.setProperty(0, "canReleaseValidation", true);
        jobs.setProperty(0, "validationText", "Validando o MP3 local; nada será adicionado à fila nem alterado.");
        verify(waitForPolish(shell));
        verify(!findChild(row, "download-review-status").visible, "Validation supersedes its stale observation text");
        menu = openCardMenu(row);
        verify(!menuEntry("validate").visible);
        const release = menuEntry("release");
        verify(release.visible && release.enabled);
        compare(release.text, "Cancelar validação");
        compare(release.Accessible.name, "Cancelar validação");
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        jobs.setProperty(0, "validationBusy", false);
        const message = "<b>MP3 validado localmente; ainda fora da fila.</b>";
        jobs.setProperty(0, "validationText", message);
        menu = openCardMenu(row);
        compare(release.text, "Liberar validação");
        compare(release.Accessible.name, "Liberar validação");
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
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
        triggerCardMenuItem(row, "release");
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
        const menu = openCardMenu(row);
        const validate = menuEntry("validate");
        const release = menuEntry("release");
        verify(validate !== null, "The menu holds the guarded validation item");
        verify(release !== null, "The menu holds the guarded release item");
        verify(!validate.visible && !validate.enabled);
        verify(!release.visible && !release.enabled);
        compare(shownCardMenuEntries(), ["information"]);
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        validate.triggered();
        release.triggered();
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
        const panel = findChild(shell, "downloads-panel");
        const row = rowAt(0);
        const more = row.moreControl;
        verifyTarget(more);
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(more, "activeFocus", true);
        keyClick(Qt.Key_Return);
        const menu = cardMenu();
        tryCompare(menu, "opened", true);
        tryCompare(menuEntry("information"), "activeFocus", true);
        keyClick(Qt.Key_Down);
        tryCompare(menuEntry("validate"), "activeFocus", true);
        keyClick(Qt.Key_Up);
        tryCompare(menuEntry("information"), "activeFocus", true);
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        tryCompare(more, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => !inside(shell.activeFocusItem, panel.contentItem));
        keyClick(Qt.Key_Backtab);
        tryCompare(more, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(shell, "activeFocusItem", row);
        jobs.setProperty(0, "canValidateMedia", false);
        jobs.setProperty(0, "canReleaseValidation", true);
        jobs.setProperty(0, "validationBusy", true);
        verify(waitForPolish(shell));
        keyClick(Qt.Key_Tab);
        tryCompare(more, "activeFocus", true);
        keyClick(Qt.Key_Return);
        tryCompare(menu, "opened", true);
        tryCompare(menuEntry("information"), "activeFocus", true);
        // The hidden validation is skipped: the next item is the release.
        keyClick(Qt.Key_Down);
        tryCompare(menuEntry("release"), "activeFocus", true);
        keyClick(Qt.Key_Return);
        tryCompare(menu, "visible", false);
        compare(downloads.releasedIds.length, 1);
        compare(downloads.releasedIds[0], "final-a");
        tryCompare(more, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => !inside(shell.activeFocusItem, panel.contentItem));
        keyClick(Qt.Key_Backtab);
        tryCompare(more, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(shell, "activeFocusItem", row);
    }
    function test_validationActionsRecheckLiveCapabilitiesRowIdentityAndOwner() {
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 0);
        jobs.setProperty(0, "canValidateMedia", true);
        jobs.setProperty(0, "canReleaseValidation", true);
        openDownloads();
        const row = rowAt(0);
        let menu = openCardMenu(row);
        const validate = menuEntry("validate");
        const release = menuEntry("release");
        verify(validate.enabled && release.enabled);
        // Revoked capabilities close the menu, and its items stay quiet.
        jobs.setProperty(0, "canValidateMedia", false);
        jobs.setProperty(0, "canReleaseValidation", false);
        verify(!validate.enabled && !release.enabled, "revoked capabilities turn the items off before the menu closes");
        tryCompare(menu, "visible", false);
        validate.triggered();
        release.triggered();
        compare(downloads.validatedIds.length, 0);
        compare(downloads.releasedIds.length, 0);
        jobs.setProperty(0, "canValidateMedia", true);
        jobs.setProperty(0, "canReleaseValidation", true);
        menu = openCardMenu(row);
        jobs.setProperty(0, "jobId", "replacement-row");
        verify(!validate.enabled && !release.enabled, "a recycled row turns the items off before the menu closes");
        tryCompare(menu, "visible", false);
        validate.triggered();
        release.triggered();
        compare(downloads.validatedIds.length, 0, "A recycled row cannot retarget a previous validation item");
        compare(downloads.releasedIds.length, 0, "A recycled row cannot release another job");
        jobs.setProperty(0, "jobId", "final-a");
        menu = openCardMenu(rowAt(0));
        const previous = downloads;
        const replacement = createTemporaryObject(bindingComponent, testCase);
        verify(replacement);
        downloads = replacement;
        shell.downloads = replacement;
        verify(!validate.enabled && !release.enabled, "a new owner turns the items off before the menu closes");
        tryCompare(menu, "visible", false);
        validate.triggered();
        release.triggered();
        compare(previous.validatedIds.length, 0);
        compare(previous.releasedIds.length, 0);
        compare(replacement.validatedIds.length, 0, "An old delegate cannot act on its replacement owner");
        compare(replacement.releasedIds.length, 0);
    }
    function test_recoveredImportRequiresSeparateOneShotConsentWithoutAutoplay() {
        addJob("final-a", "interrupted", "Interrompido", false, false, false, 1);
        jobs.setProperty(0, "canImportRecovered", true);
        jobs.setProperty(0, "canReleaseValidation", true);
        jobs.setProperty(0, "validationText", "MP3 validado; ainda fora da fila.");
        openDownloads();
        const row = rowAt(0);
        const action = row.primaryControl;
        verifyTarget(action);
        compare(action.text, "Adicionar à fila…");
        compare(action.Accessible.name, "Áudio final-a: Adicionar à fila…");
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
        const advice = findChild(popup.contentItem, "confirm-consequence");
        verify(advice);
        compare(advice.textFormat, Text.PlainText);
        verify(advice.text.includes("fila"));
        verify(advice.text.includes("sem começar a tocar"));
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
        const action = rowAt(0).primaryControl;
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
        const action = row.primaryControl;
        verify(action !== undefined);
        verify(!action.visible || !action.enabled);
        action.clicked();
        compare(downloads.importRequests.length, 0);
        jobs.setProperty(0, "state", "importing");
        jobs.setProperty(0, "validationBusy", true);
        jobs.setProperty(0, "validationText", "Aguardando a confirmação da fila; o arquivo continua protegido.");
        jobs.setProperty(0, "canReleaseValidation", false);
        action.clicked();
        const release = menuEntry("release");
        verify(!release.visible || !release.enabled);
        release.triggered();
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
        clickVisible(row.primaryControl);
        const popup = findChild(shell, "download-import-confirmation");
        verify(popup);
        tryVerify(function () {
            return popup.opened;
        });
        panel.requestDiscardConsent("all-actions", row.moreControl);
        panel.requestCloseWithoutSave();
        verify(!findChild(shell, "downloads-discard-confirmation").visible);
        verify(!findChild(shell, "downloads-exit-confirmation").visible);
        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !popup.visible;
        });
        triggerCardMenuItem(row, "discard");
        const discardPopup = findChild(shell, "downloads-discard-confirmation");
        tryVerify(function () {
            return discardPopup.opened;
        });
        row.primaryControl.clicked();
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
        const action = row.primaryControl;
        const more = row.moreControl;
        verifyTarget(action);
        verifyTarget(more);
        action.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(more, "activeFocus", true);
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
        verifyTarget(row.primaryControl);
        compare(row.primaryControl.text, "Verificar arquivos");
        verifyTarget(row.moreControl);
        const menu = openCardMenu(row);
        const entry = menuEntry(data.retained ? "release" : "validate");
        verify(entry.visible && entry.enabled);
        const corner = entry.mapToItem(shell.contentItem, 0, 0);
        verify(corner.x >= 0 && corner.y >= 0);
        verify(corner.x + entry.width <= shell.width + 0.5 && corner.y + entry.height <= shell.height + 0.5, "the menu fits the window");
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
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
    function test_activityCaptures_data() {
        const rows = [];
        for (const scene of ["list", "menu", "recovery", "information", "selection", "removal"]) {
            for (const size of [[1440, 900], [720, 520]]) {
                for (const dark of [false, true]) {
                    rows.push({
                        tag: scene + "-" + size[0] + "-" + (dark ? "dark" : "light"),
                        scene: scene,
                        width: size[0],
                        // The wide list shows its five downloads whole: the window is taller than the others.
                        height: scene === "list" && size[0] === 1440 ? 1040 : size[1],
                        dark: dark
                    });
                }
            }
        }
        return rows;
    }
    function test_activityCaptures(data) {
        const state = presenter.playbackState;
        // The product contract, as the app paints it, with the theme of the local presenter.
        shell.destroy();
        shell = createTemporaryObject(productShellComponent, null);
        verify(shell);
        shell.width = data.width;
        shell.height = data.height;
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
        themeChanged = true;
        themePresenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme);
        tryCompare(shell.uiContract, "darkTheme", data.dark);
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        downloads.canArchiveSettled = true;
        if (data.scene === "list") {
            addJob("live", "downloading", "Baixando · 64%", true, false, false, 0.64);
            jobs.setProperty(0, "title", "Lia Campos — Maré de Vidro (ao vivo)");
            addJob("convert", "converting", "Convertendo para MP3", true, false, true, 0);
            jobs.setProperty(1, "title", "Orange Range — Asterisk");
            addJob("gone", "failed", "Falhou", false, false, false, 0);
            jobs.setProperty(2, "title", "Vento Lento — Sol de Março");
            jobs.setProperty(2, "errorText", "O site recusou o acesso ao áudio. Escolha a mídia novamente.");
            jobs.setProperty(2, "canRetryDownload", true);
            addJob("done", "completed", "Concluído", false, false, false, 1);
            jobs.setProperty(3, "title", "Lia Campos — Luz de Inverno [clipe oficial]");
            addJob("next", "queued", "Aguardando", true, false, true, 0);
            jobs.setProperty(4, "title", "Maré Alta — Segunda de manhã");
            libraryLedger.downloadJobs = ["done"];
            shell.library = libraryLedger;
            const lyrics = createTemporaryObject(lyricsComponent, testCase);
            lyrics.title = "Luz de Inverno";
            downloads.lyrics = lyrics;
            openDownloads();
            compare(findChild(shell, "downloads-attention").tone, AuroraNotice.Info, "the lyrics notice");
            compare(shownChips(rowAt(3)), ["ready", "queue", "library"]);
            compare(rowAt(4).statusText, "Aguardando");
            const list = findChild(shell, "downloads-list");
            list.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(list, "activeFocus", true);
            keyClick(Qt.Key_Home);
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);
            tryCompare(list, "currentIndex", 2);
            const failed = list.currentItem;
            verify(failed.cursorFocused && findChild(failed, "focus-ring").visible, "the failed download is the current card");
            compare(failed.primaryControl.text, "Tentar novamente");
            if (data.width === 1440) {
                compare(list.count, 5);
                verify(list.contentHeight <= list.height, "the five downloads fit the list: " + list.contentHeight + " of " + list.height);
                for (let index = 0; index < list.count; ++index) {
                    const card = list.itemAtIndex(index);
                    const top = card.mapToItem(list, 0, 0).y;
                    verify(top >= 0 && top + card.height <= list.height, "card " + index + " is whole");
                }
            }
        } else if (data.scene === "menu") {
            addJob("live", "downloading", "Baixando · 30%", true, false, false, 0.3);
            jobs.setProperty(0, "title", "Lia Campos — Maré de Vidro (ao vivo)");
            addJob("stopped", "interrupted", "Interrompido · precisa de revisão", false, false, false, 0.3);
            jobs.setProperty(1, "title", "Orange Range — Asterisk");
            jobs.setProperty(1, "reviewText", "Arquivo final encontrado, ainda não validado nem adicionado à fila.");
            for (const key of ["canReviewFiles", "canValidateMedia", "canDiscardPartials"])
                jobs.setProperty(1, key, true);
            addJob("done", "completed", "Concluído", false, false, false, 1);
            jobs.setProperty(2, "title", "Lia Campos — Luz de Inverno [clipe oficial]");
            openDownloads();
            const list = findChild(shell, "downloads-list");
            list.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(list, "activeFocus", true);
            keyClick(Qt.Key_Home);
            keyClick(Qt.Key_Down);
            tryCompare(list, "currentIndex", 1);
            keyClick(Qt.Key_Menu);
            const menu = cardMenu();
            tryCompare(menu, "opened", true);
            compare(menu.title, "Orange Range — Asterisk");
            tryCompare(menuEntry("information"), "activeFocus", true);
            compare(shownCardMenuEntries(), ["information", "validate", "separator", "discard"]);
        } else if (data.scene === "recovery") {
            addJob("done", "completed", "Concluído", false, false, false, 1);
            jobs.setProperty(0, "title", "Lia Campos — Luz de Inverno [clipe oficial]");
            addJob("gone", "failed", "Falhou", false, false, false, 0);
            jobs.setProperty(1, "title", "Vento Lento — Sol de Março");
            jobs.setProperty(1, "errorText", "O site recusou o acesso ao áudio. Escolha a mídia novamente.");
            jobs.setProperty(1, "canRetryDownload", true);
            downloads.statusText = "Não foi possível salvar o histórico";
            downloads.warningText = "Tente salvar novamente ou saia sem salvar o histórico.";
            downloads.canRetryFinalSave = true;
            downloads.canCloseAfterFinalSaveFailure = true;
            openDownloads();
            compare(findChild(shell, "downloads-attention").tone, AuroraNotice.Error, "the unsaved history notice");
            const menu = openAttentionMenu();
            compare(shownAttentionItems(menu).map(entry => entry.objectName), ["downloads-attention-menu-exit"]);
        } else if (data.scene === "selection" || data.scene === "removal") {
            addJob("done", "completed", "Concluído", false, false, false, 1);
            jobs.setProperty(0, "title", "Lia Campos — Luz de Inverno [clipe oficial]");
            addJob("live", "downloading", "Baixando · 64%", true, false, false, 0.64);
            jobs.setProperty(1, "title", "Lia Campos — Maré de Vidro (ao vivo)");
            addJob("gone", "failed", "Falhou", false, false, false, 0);
            jobs.setProperty(2, "title", "Vento Lento — Sol de Março");
            jobs.setProperty(2, "errorText", "O site recusou o acesso ao áudio. Escolha a mídia novamente.");
            jobs.setProperty(0, "canRemove", true);
            jobs.setProperty(2, "canRemove", true);
            openDownloads();
            beginSelection();
            clickVisible(selectionPart("all"));
            clickVisible(rowAt(0));
            clickVisible(rowAt(0));
            if (data.scene === "removal") {
                openRemovalDialog();
                clickVisible(findChild(shell, "downloads-remove-files"));
            }
        } else {
            addJob("gone", "failed", "Falhou", false, false, false, 0);
            jobs.setProperty(0, "title", "Vento Lento — Sol de Março");
            jobs.setProperty(0, "errorText", "O site recusou o acesso ao áudio. Escolha a mídia novamente.");
            jobs.setProperty(0, "canRetryDownload", true);
            downloads.informationTail = "\nNova tentativa: disponível\nArquivo final: nenhum\nTemporários: nenhum reconhecido\nValidação: nenhuma";
            openDownloads();
            triggerCardMenuItem(rowAt(0), "information");
            const dialog = findChild(shell, "download-information-dialog");
            tryCompare(dialog, "opened", true);
            const copy = findChild(shell, "download-copy-information");
            mouseClick(copy);
            compare(downloads.copiedIds, ["gone"]);
            const feedback = findChild(shell, "download-copy-feedback");
            tryCompare(feedback, "visible", true);
            compare(findChild(feedback, "feedback-text").text, "Informações copiadas.");
        }
        // The menus and the dialog have run their entry at opened; the bars of the lists fade on their own.
        Support.scrollBarsSettled(testCase, null, {
            "views": function () {
                return [findChild(shell, "downloads-list"), findChild(findChild(shell, "downloads-panel"), "page-viewport"), findChild(shell, "textarea-frame")];
            }
        });
        verify(waitForPolish(shell));
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, data.width);
        compare(image.height, data.height);
        const artifact = driver.artifactPath("aurora-activity-" + data.scene + "-" + data.width + "-" + (data.dark ? "dark" : "light") + ".png");
        if (artifact.length > 0)
            image.save(artifact);
        compare(presenter.playbackState, state, "the captures never start or stop the audio");
    }
    // Captures of the downloaded lyrics (slice 12), opened from the Activity's notice: the direct mode with a found
    // version chosen by the keyboard, and the paste mode with two Letras versions waiting in the batch. Nothing is
    // saved, looked up or played.
    function test_downloadedLyricsCaptures_data() {
        const rows = [];
        for (const scene of ["baixada", "baixada-colar"]) {
            for (const size of [[1440, 900], [720, 520]]) {
                for (const dark of [false, true]) {
                    rows.push({
                        tag: scene + "-" + size[0] + "-" + (dark ? "dark" : "light"),
                        scene: scene,
                        width: size[0],
                        height: size[1],
                        dark: dark
                    });
                }
            }
        }
        return rows;
    }
    function test_downloadedLyricsCaptures(data) {
        const state = presenter.playbackState;
        shell.destroy();
        shell = createTemporaryObject(productShellComponent, null);
        verify(shell);
        shell.width = data.width;
        shell.height = data.height;
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
        themeChanged = true;
        themePresenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme);
        tryCompare(shell.uiContract, "darkTheme", data.dark);
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        addJob("done", "completed", "Concluído", false, false, false, 1);
        jobs.setProperty(0, "title", "Lia Campos — Maré de Vidro [clipe oficial]");
        const lyrics = createTemporaryObject(captureLyricsComponent, testCase);
        downloads.lyrics = lyrics;
        openDownloads();
        const primary = findChild(shell, "downloads-attention-primary");
        compare(primary.text, "Revisar letras");
        primary.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const dialog = findChild(shell, "download-lyrics-panel");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        verify(waitForPolish(shell));
        if (data.scene === "baixada") {
            const candidates = findChild(dialog.contentItem, "download-lyrics-candidates");
            tryVerify(() => candidates.visible && candidates.rows.length === 2);
            candidates.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(candidates, "activeFocus", true);
            keyClick(Qt.Key_Home);
            keyClick(Qt.Key_Space);
            compare(candidates.selectedKey, candidates.rows[0].key);
            tryCompare(findChild(dialog.contentItem, "download-lyrics-preview"), "visible", true);
        } else {
            mouseClick(findChild(dialog.contentItem, "download-lyrics-paste"));
            const content = findChild(dialog.contentItem, "download-lyrics-pasted-content");
            tryVerify(() => content.visible && content.activeFocus);
            dialog.pasteFromLetras = true;
            const name = findChild(dialog.contentItem, "download-lyrics-version-name");
            const language = findChild(dialog.contentItem, "download-lyrics-language");
            const kind = findChild(dialog.contentItem, "download-lyrics-kind");
            const stage = findChild(dialog.contentItem, "download-lyrics-stage-version");
            const versions = [["Original", "ja", 0, "海のガラス、言えなかったことを運んで\n砂に残ったものが戻ってくる"], ["Tradução", "pt", 2, "Maré de vidro, leva o que eu não disse\nVolta na areia o que ficou"]];
            for (const version of versions) {
                content.text = version[3];
                name.text = version[0];
                language.text = version[1];
                kind.currentIndex = version[2];
                tryVerify(() => stage.visible && stage.enabled);
                stage.clicked();
            }
            const staged = findChild(dialog.contentItem, "download-lyrics-staged");
            tryCompare(staged, "text", "Prontas para salvar: Original, Tradução");
            compare(findChild(dialog.contentItem, "download-lyrics-save").kind, AuroraButton.Primary);
            verify(waitForPolish(shell));
            // The batch row comes after its label: showing the row shows the whole batch.
            dialog.reveal(findChild(dialog.contentItem, "download-lyrics-undo-staged-version"));
        }
        Support.capturesSettled(testCase, testCase.shell.contentItem.parent);
        verify(waitForPolish(shell));
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, data.width);
        compare(image.height, data.height);
        const artifact = driver.artifactPath("aurora-letras-" + data.scene + "-" + data.width + "-" + (data.dark ? "dark" : "light") + ".png");
        if (artifact.length > 0)
            image.save(artifact);
        compare(lyrics.calls, [], "the captures neither look up nor save");
        compare(presenter.playbackState, state, "the captures never start or stop the audio");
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
    // A binding with no removal, as an older one.
    Component {
        id: plainBindingComponent

        QtObject {
            property bool canArchiveSettled: false
            property bool canCloseAfterFinalSaveFailure: false
            property bool canRetryAdmission: false
            property bool canRetryArchive: false
            property bool canRetryFinalSave: false
            property bool canRetryStartup: false
            property bool canRenewNamespace: false
            property var jobsModel: jobs
            property string statusText: ""
            property string warningText: ""

            function downloadInformation(jobId) {
                return jobId;
            }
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
            // Every confirmation that reaches the binding, valid token or not.
            property int archiveConfirmCalls: 0
            property int discardConfirmCalls: 0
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
            property bool canRemoveDownloads: true
            property bool removalAccepted: true
            property var removals: []
            property var removalFiles: ({
                    "count": 1,
                    "kept": []
                })
            property string removalText: ""
            property bool removalProblem: false
            // Lines the real model adds to the information, for the long cases.
            property string informationTail: ""

            function removableFiles(jobIds) {
                return removalFiles;
            }
            // The downloads that keep a song: the rows that can edit one.
            function songJobs(jobIds) {
                const songs = [];
                for (let index = 0; index < jobs.count; ++index) {
                    if (jobs.get(index).canEditSong && jobIds.includes(jobs.get(index).jobId))
                        songs.push(jobs.get(index).jobId);
                }
                return jobIds.filter(id => songs.includes(id));
            }
            property var playlistAdds: []
            property bool playlistAccepted: true
            function addToPlaylist(jobIds, playlistId) {
                playlistAdds = playlistAdds.concat([jobIds.join() + ">" + playlistId]);
                return playlistAccepted;
            }
            property var removalKept: []
            function removeDownloads(jobIds, deleteFiles, kept) {
                removalKept = kept;
                removals = removals.concat([jobIds.join() + ":" + deleteFiles]);
                return removalAccepted;
            }
            function dismissRemovalText() {
                removalText = "";
                removalProblem = false;
            }
            function retryDownload(jobId) {
                downloadRetries = downloadRetries.concat([jobId]);
                return true;
            }
            function downloadInformation(jobId) {
                for (let index = 0; index < jobs.count; ++index) {
                    if (jobs.get(index).jobId === jobId)
                        return "Título: <b>Áudio literal</b> " + jobs.get(index).title + "\nID: " + jobId + "\nEstado: failed\nFalha: no-audio\nUnidades na fase: 9007199254740993\nRecuperação: nenhuma" + informationTail;
                }
                return "";
            }
            function copyDownloadInformation(jobId) {
                copiedIds = copiedIds.concat([jobId]);
                return copyAccepted;
            }
            // As the real binding, the check of the folder starts inside the call and the action waits for it.
            function openDownloadDirectory() {
                if (downloadDirectoryPending)
                    return false;
                ++folderOpens;
                downloadDirectoryPending = true;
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
                ++archiveConfirmCalls;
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
                ++discardConfirmCalls;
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
    // The downloaded lyrics as the captures show them: two found versions, the LRCLIB search and the Letras page. Every
    // action only records its name, so a capture can tell that nothing was looked up or saved.
    Component {
        id: captureLyricsComponent

        QtObject {
            property bool hasRequest: true
            property bool busy: false
            property string title: "Maré de Vidro"
            property string artist: "Lia Campos"
            property string album: ""
            property string requestToken: "request-capture"
            property string statusText: "Confira as versões encontradas antes de salvar."
            property var candidates: [
                {
                    index: 0,
                    label: "Original · Letras.mus.br",
                    text: "[00:12.00]海のガラス、言えなかったことを運んで\n[00:18.40]砂に残ったものが戻ってくる\n[00:24.80]雨が窓から消したもの",
                    synced: true
                },
                {
                    index: 1,
                    label: "Tradução · Letras.mus.br",
                    text: "Maré de vidro, leva o que eu não disse\nVolta na areia o que ficou\nTudo que a chuva apagou da janela",
                    synced: false
                }
            ]
            property bool canSave: true
            property bool canSavePasted: true
            property bool canRetry: true
            property bool canRetrySave: false
            property bool canDismiss: true
            property bool hasLyricsPage: true
            property bool lyricsCopyProtected: false
            property bool recordingSearchBusy: false
            property string recordingResultToken: ""
            property var recordings: []
            property string lyricsAttribution: ""
            property string pendingDiscardToken: ""
            property var calls: []

            function record(name) {
                calls = calls.concat([name]);
                return true;
            }
            function retry(title, artist) {
                return record("retry");
            }
            function searchRecordings(token, title, artist) {
                return record("searchRecordings");
            }
            function cancelRecordingSearch() {
                record("cancelRecordingSearch");
            }
            function previewRecordingCandidate(requestToken, resultToken, id, format) {
                return "";
            }
            function saveRecordingCandidate(requestToken, resultToken, id, format) {
                return record("saveRecordingCandidate");
            }
            function saveCandidate(index, name, language, script, kind) {
                return record("saveCandidate");
            }
            function savePasted(token, content, name, language, script, kind, lyricsPageSource) {
                return record("savePasted");
            }
            function saveLetrasVersions(token, versions) {
                return record("saveLetrasVersions");
            }
            function openLyricsPage(token) {
                return record("openLyricsPage");
            }
            function retrySave() {
                return record("retrySave");
            }
            function discardPendingSave(requestToken, discardToken) {
                return record("discardPendingSave");
            }
            function dismiss() {
                return record("dismiss");
            }
        }
    }
    Component {
        id: shellComponent

        Main {
            presenter: testCase.presenter
            uiContract: testShellUiContract // qmllint disable unqualified
        }
    }
    Component {
        id: productShellComponent

        Main {
            presenter: testCase.presenter
            uiContract: testProductUiContract // qmllint disable unqualified
        }
    }
}
