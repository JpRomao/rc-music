import QtQuick
import QtTest
import MusicPlayer.M0

// The tray notices of the Aurora shell: standard dialogs over the local presenter, with the tray from the driver.
// Continuing marks the close notice as seen for the rest of the presenter's life, and exiting cannot be undone:
// both happen on a dedicated presenter from the driver's scenarios, never on the shared one.
TestCase {
    id: testCase
    name: "WindowNoticeDialog"
    when: windowShown

    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    readonly property PlayerPresenter presenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property ShellUiContract contract: testShellUiContract // qmllint disable unqualified

    Component {
        id: localShellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
        }
    }

    // The product wiring for the captures: the local presenter's theme preference drives this contract.
    Component {
        id: productShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
        }
    }

    // The dialog alone, over a fresh presenter whose tray is never there: only its own code moves the focus.
    Component {
        id: noticeHostComponent
        Window {
            id: host
            property alias notice: hostedNotice
            property alias fallback: fallbackButton
            property PlayerPresenter noticePresenter: null
            width: 720
            height: 520
            visible: true
            color: testCase.contract.canvasColor
            AuroraButton {
                id: fallbackButton
                contract: testCase.contract
                controlId: "notice-fallback"
                text: "Configurações"
                x: 20
                y: 20
            }
            WindowNoticeDialog {
                id: hostedNotice
                contract: testCase.contract
                presenter: host.noticePresenter
                fallbackFocusItem: fallbackButton
            }
        }
    }

    function init() {
        driver.resetLocalScenario();
        driver.setHighContrast(false, false);
        driver.setTrayAvailable(true);
        presenter.cancelWindowNotice();
        presenter.setTrayNoticeEnabled(true);
        verify(!presenter.exiting);
        compare(presenter.windowNotice, PlayerPresenter.NoNotice);
    }
    // The dedicated presenters of the case, with the objects built over them, released in the cleanup.
    property var scenarios: []
    function openScenario() {
        const scenario = driver.createDownloadsScenario();
        verify(scenario);
        const entry = {
            "scenario": scenario,
            "objects": []
        };
        scenarios.push(entry);
        return entry;
    }
    function cleanup() {
        while (scenarios.length > 0) {
            const entry = scenarios.pop();
            for (const object of entry.objects) {
                if (object)
                    object.destroy();
            }
            wait(0);
            verify(driver.releaseDownloadsScenario(entry.scenario));
        }
        presenter.cancelWindowNotice();
        driver.setHighContrast(false, false);
        driver.setTrayAvailable(true);
    }

    function child(item, name) {
        const found = findChild(item, name);
        verify(found, "missing child " + name);
        return found;
    }
    function sameColor(actual, expected, context) {
        verify(Qt.colorEqual(actual, expected), context + ": " + actual + " != " + expected);
    }
    function createShell(width, height) {
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        shell.width = width;
        shell.height = height;
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });
        return shell;
    }
    // Closes the window and waits for the notice the presenter asks for.
    function openNotice(shell, expected, noticePresenter) {
        shell.close();
        compare((noticePresenter || presenter).windowNotice, expected);
        const notice = child(shell, "window-notice");
        tryVerify(function () {
            return notice.opened;
        });
        return notice;
    }
    function waitClosed(notice) {
        tryVerify(function () {
            return !notice.visible;
        });
        wait(0);
    }
    function focusOpener(shell) {
        const opener = child(shell, "theme-toggle");
        verify(opener.visible && opener.enabled);
        opener.forceActiveFocus(Qt.TabFocusReason);
        verify(opener.activeFocus);
        return opener;
    }
    function focusName(shell) {
        const focused = shell.activeFocusItem;
        return String(focused) + ":" + (focused ? focused.objectName : "none");
    }

    function test_auroraNoticeBlocksShortcutsDropAndBand() {
        const shell = createShell(1440, 900);
        driver.enqueueLocalSelection(["C:/Música/Aviso da bandeja.mp3"]);
        mouseClick(child(shell, "open-audio"));
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalReady();
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        const dropArea = child(shell, "source-drop-area");
        const band = child(shell, "preference-persistence-notice");
        verify(!shell.windowNoticeVisible);
        verify(dropArea.enabled);
        verify(band.interactionAllowed);

        const notice = openNotice(shell, PlayerPresenter.TrayCloseNotice);
        verify(shell.windowNoticeVisible);
        verify(!shell.windowShortcutsEnabled, "The window shortcuts read the notice");
        compare(shell.windowNotice, notice);
        verify(!dropArea.enabled, "Dropping stays off under the notice");
        verify(!band.interactionAllowed, "The settings band waits for the notice");
        // The message takes no keys: Space reaches only the window shortcut, which the notice turns off.
        const message = child(shell, "window-notice-message");
        message.forceActiveFocus(Qt.TabFocusReason);
        const pauses = driver.localPauseCount();
        keyClick(Qt.Key_Space);
        compare(driver.localPauseCount(), pauses);
        compare(presenter.playbackState, PlayerPresenter.Playing);
        verify(notice.opened);

        verify(presenter.cancelWindowNotice());
        waitClosed(notice);
        verify(!shell.windowNoticeVisible);
        verify(dropArea.enabled);
        verify(band.interactionAllowed);
        keyClick(Qt.Key_Space);
        compare(driver.localPauseCount(), pauses + 1, "Space pauses again once the notice is gone");
    }

    function test_auroraNoticeReturnsFocusOnEveryWayOut() {
        const shell = createShell(1440, 900);
        const preferencesButton = child(shell, "preferences");

        let opener = focusOpener(shell);
        let notice = openNotice(shell, PlayerPresenter.TrayCloseNotice);
        const confirm = child(shell, "window-notice-confirm");
        verify(confirm.activeFocus);
        keyClick(Qt.Key_Escape);
        waitClosed(notice);
        compare(presenter.windowNotice, PlayerPresenter.NoNotice);
        verify(opener.activeFocus, "Esc: " + focusName(shell));

        notice = openNotice(shell, PlayerPresenter.TrayCloseNotice);
        mouseClick(child(shell, "window-notice-cancel"));
        waitClosed(notice);
        compare(presenter.windowNotice, PlayerPresenter.NoNotice);
        verify(opener.activeFocus, "Cancel: " + focusName(shell));

        notice = openNotice(shell, PlayerPresenter.TrayCloseNotice);
        verify(presenter.cancelWindowNotice());
        waitClosed(notice);
        verify(opener.activeFocus, "Presenter: " + focusName(shell));

        // Nothing held the focus: it goes to the settings button.
        shell.contentItem.forceActiveFocus();
        verify(!opener.activeFocus);
        notice = openNotice(shell, PlayerPresenter.TrayCloseNotice);
        keyClick(Qt.Key_Escape);
        waitClosed(notice);
        verify(preferencesButton.activeFocus, "Fallback: " + focusName(shell));

        // The opener left while the notice was open: the settings button again.
        opener = focusOpener(shell);
        notice = openNotice(shell, PlayerPresenter.TrayCloseNotice);
        opener.visible = false;
        verify(presenter.cancelWindowNotice());
        waitClosed(notice);
        verify(preferencesButton.activeFocus, "Gone opener: " + focusName(shell));
        opener.visible = true;
    }

    // The close notice offers both ways out; quitting cannot be undone, so each input runs on a dedicated presenter.
    function test_exitChoiceQuitsTheApp_data() {
        return [
            {
                tag: "mouse",
                key: 0
            },
            {
                tag: "return",
                key: Qt.Key_Return
            },
            {
                tag: "space",
                key: Qt.Key_Space
            }
        ];
    }

    function test_exitChoiceQuitsTheApp(data) {
        const entry = openScenario();
        const exitingPresenter = entry.scenario.presenter;
        entry.scenario.setTrayAvailable(true);
        const shell = createTemporaryObject(localShellComponent, null, {
            "presenter": exitingPresenter
        });
        verify(shell);
        entry.objects.push(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });
        const hides = entry.scenario.localHideCalls();
        const notice = openNotice(shell, PlayerPresenter.TrayCloseNotice, exitingPresenter);
        const exit = child(shell, "window-notice-exit");
        if (data.key === 0) {
            mouseClick(exit);
        } else {
            exit.forceActiveFocus(Qt.TabFocusReason);
            keyClick(data.key);
        }
        tryVerify(function () {
            return exitingPresenter.exiting;
        });
        compare(exitingPresenter.windowNotice, PlayerPresenter.NoNotice);
        compare(entry.scenario.localHideCalls(), hides, "Quitting does not hide to the tray first");
        waitClosed(notice);
    }

    function test_closeNoticeIsAStandardDialog() {
        const shell = createShell(1440, 900);
        const notice = openNotice(shell, PlayerPresenter.TrayCloseNotice);
        compare(notice.controlId, "window-notice");
        verify(!notice.closable);
        verify(!notice.closeItem.visible, "The close notice has no close button");
        compare(notice.preferredWidth, 480);
        verify(notice.modal);
        compare(child(notice, "dialog-title").text, "Fechar a janela");
        const message = child(shell, "window-notice-message");
        compare(message.text, "Escolha se o RC Music continua aberto na bandeja ou sai de vez.");
        sameColor(message.color, contract.textPrimaryColor, "message");
        compare(message.wrapMode, Text.Wrap);
        compare(message.font.family, contract.bodyFontFamily);
        compare(message.font.pixelSize, contract.typeBody);
        compare(findChild(shell, "window-notice-enabled"), null, "The notice has no checkbox");
        const cancel = child(shell, "window-notice-cancel");
        const exit = child(shell, "window-notice-exit");
        const confirm = child(shell, "window-notice-confirm");
        verify(cancel.visible);
        compare(cancel.text, "Cancelar");
        compare(cancel.kind, AuroraButton.Quiet);
        verify(exit.visible);
        compare(exit.text, "Sair do RC Music");
        compare(exit.kind, AuroraButton.Tonal);
        compare(confirm.text, "Continuar na bandeja");
        compare(confirm.kind, AuroraButton.Primary);
        verify(confirm.activeFocus, "The notice opens on Continue in the tray");

        const order = [cancel, exit, confirm];
        for (let round = 0; round < 2; ++round) {
            for (let index = 0; index < order.length; ++index) {
                keyClick(Qt.Key_Tab);
                verify(order[index].activeFocus, "Tab " + index + ": " + focusName(shell));
            }
        }
        for (let index = order.length - 2; index >= 0; --index) {
            keyClick(Qt.Key_Backtab);
            verify(order[index].activeFocus, "Backtab " + index + ": " + focusName(shell));
        }
        keyClick(Qt.Key_Backtab);
        verify(confirm.activeFocus, "Backtab wraps to Continue in the tray");
    }

    function test_noticeFitsTheMinimumWindow() {
        const shell = createShell(720, 520);
        const notice = openNotice(shell, PlayerPresenter.TrayCloseNotice);
        waitForPolish(notice.contentItem);
        const surface = notice.background;
        const corner = surface.mapToItem(null, 0, 0);
        verify(corner.x >= 0 && corner.y >= 0, "inside the window at the top left");
        verify(corner.x + surface.width <= shell.width, "inside the window at the right");
        verify(corner.y + surface.height <= shell.height, "inside the window at the bottom");
        verify(notice.width <= 480);
        for (const name of ["window-notice-cancel", "window-notice-exit", "window-notice-confirm"]) {
            const control = child(shell, name);
            const point = control.mapToItem(null, 0, 0);
            verify(point.x >= 0 && point.y >= 0 && point.x + control.width <= shell.width && point.y + control.height <= shell.height, name + " inside the window");
        }
    }

    // Captures of the window notices (slice 13): closing to the tray and closing without a tray, on the Home page with
    // a track loaded, at 1440x900 and 720x520, light and dark. They are evidence for visual review; no scene plays
    // sound, and the notice is cancelled by the cleanup, never continued.
    function test_noticeCaptures_data() {
        const rows = [];
        for (const scene of ["bandeja", "bandeja-indisponivel"]) {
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
    function test_noticeCaptures(data) {
        const product = testProductUiContract; // qmllint disable unqualified
        const savedTheme = presenter.themePreference;
        const theme = data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme;
        driver.setTrayAvailable(data.scene === "bandeja");
        const shell = createTemporaryObject(productShellComponent, null);
        verify(shell);
        try {
            shell.width = data.width;
            shell.height = data.height;
            verify(presenter.setThemePreference(theme) || presenter.themePreference === theme);
            tryCompare(product, "darkTheme", data.dark);
            tryCompare(shell.contentItem, "width", data.width);
            tryCompare(shell.contentItem, "height", data.height);
            shell.requestActivate();
            tryVerify(function () {
                return shell.active;
            });
            driver.enqueueLocalSelection(["C:/Música/Lia Campos/Maré de Vidro.mp3", "C:/Música/Lia Campos/Volta na Areia.mp3"]);
            child(shell, "open-audio").Accessible.pressAction();
            tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
            driver.publishNamedLocalMetadata("Maré de Vidro", "Lia Campos", "Depois da Chuva", 246000);
            tryCompare(presenter, "currentTitle", "Maré de Vidro");
            const plays = driver.localPlayCount();
            const state = presenter.playbackState;

            const notice = openNotice(shell, data.scene === "bandeja" ? PlayerPresenter.TrayCloseNotice : PlayerPresenter.TrayUnavailableNotice);
            tryCompare(child(shell, "window-notice-confirm"), "activeFocus", true);
            compare(child(shell, "window-notice-exit").visible, data.scene === "bandeja");
            mouseMove(child(notice, "dialog-title"), 1, 1);
            const surface = notice.background;
            const corner = surface.mapToItem(null, 0, 0);
            verify(corner.x >= 0 && corner.y >= 0 && corner.x + surface.width <= data.width && corner.y + surface.height <= data.height, "the notice is inside the window");
            verify(waitForPolish(shell));
            shell.update();
            verify(waitForRendering(shell.contentItem));
            const image = grabImage(shell.contentItem);
            compare(image.width, data.width);
            compare(image.height, data.height);
            const artifact = driver.artifactPath("aurora-avisos-" + data.tag + ".png");
            if (artifact.length > 0)
                image.save(artifact);
            compare(driver.localPlayCount(), plays, "the captures never ask the player to play");
            compare(presenter.playbackState, state, "the captures never start or stop the audio");
            presenter.cancelWindowNotice();
            waitClosed(notice);
        } finally {
            presenter.setThemePreference(savedTheme);
        }
    }

    function test_noticeHighContrast() {
        driver.setHighContrast(true, false);
        verify(contract.highContrast);
        const shell = createShell(1440, 900);
        const notice = openNotice(shell, PlayerPresenter.TrayCloseNotice);
        mouseMove(shell.contentItem, 1, 1);
        sameColor(notice.background.color, contract.canvasColor, "surface");
        sameColor(notice.background.color, "#010102", "system window color");
        compare(notice.background.border.width, 2);
        sameColor(notice.background.border.color, contract.textPrimaryColor, "outline");
        verify(child(shell, "window-notice-exit").outlined, "The exit choice keeps its outline in high contrast");
        sameColor(child(shell, "window-notice-message").color, "#FAFAFA", "system text");
    }

    function test_unavailableNoticeHasOnlyItsAction() {
        driver.setTrayAvailable(false);
        const shell = createShell(1440, 900);
        const opener = focusOpener(shell);
        const notice = openNotice(shell, PlayerPresenter.TrayUnavailableNotice);
        compare(notice.controlId, "window-notice");
        verify(!notice.closeItem.visible);
        compare(child(notice, "dialog-title").text, "Bandeja indisponível");
        compare(child(shell, "window-notice-message").text, "A bandeja do sistema não está disponível. Ao fechar, a janela só é minimizada.");
        const confirm = child(shell, "window-notice-confirm");
        compare(confirm.text, "Entendi");
        compare(confirm.kind, AuroraButton.Primary);
        verify(confirm.activeFocus);
        verify(!child(shell, "window-notice-cancel").visible, "No Cancel without the tray");
        verify(!child(shell, "window-notice-exit").visible, "No exit choice without the tray");
        keyClick(Qt.Key_Tab);
        verify(confirm.activeFocus, "Understood is the only stop");
        mouseClick(confirm);
        waitClosed(notice);
        compare(presenter.windowNotice, PlayerPresenter.NoNotice);
        verify(opener.activeFocus, "Understood: " + focusName(shell));
    }

    function test_exitLeavesTheFocusWhereItIs() {
        const entry = openScenario();
        const exitingPresenter = entry.scenario.presenter;
        verify(!exitingPresenter.exiting);
        const host = createTemporaryObject(noticeHostComponent, testCase, {
            "noticePresenter": exitingPresenter
        });
        verify(host);
        entry.objects.push(host);
        host.requestActivate();
        tryVerify(function () {
            return host.active;
        });
        const notice = host.notice;
        const confirm = findChild(notice.contentItem, "window-notice-confirm");
        verify(confirm);

        // Nothing held the focus: closing the notice hands it to the fallback.
        host.contentItem.forceActiveFocus();
        verify(exitingPresenter.requestClose());
        compare(exitingPresenter.windowNotice, PlayerPresenter.TrayUnavailableNotice);
        tryVerify(function () {
            return notice.opened && confirm.activeFocus;
        });
        verify(exitingPresenter.cancelWindowNotice());
        waitClosed(notice);
        verify(host.fallback.activeFocus, "Cancel hands the focus to the fallback");

        // The same notice, closed by the exit: the focus is not moved.
        host.fallback.focus = false;
        host.contentItem.forceActiveFocus();
        verify(!host.fallback.activeFocus);
        verify(exitingPresenter.requestClose());
        tryVerify(function () {
            return notice.opened && confirm.activeFocus;
        });
        verify(exitingPresenter.requestExit());
        verify(exitingPresenter.exiting);
        compare(exitingPresenter.windowNotice, PlayerPresenter.NoNotice);
        waitClosed(notice);
        verify(!host.fallback.activeFocus, "The exit moved the focus to the fallback");
    }

    // Continuing marks the notice as seen and the exit cannot be undone, so both run on a dedicated presenter.
    function test_continueAndExitLeaveTheFocusRight() {
        const entry = openScenario();
        const presenter = entry.scenario.presenter;
        const scenario = entry.scenario;
        scenario.setTrayAvailable(true);
        verify(presenter.setTrayNoticeEnabled(true) || presenter.trayNoticeEnabled);
        const shell = createTemporaryObject(localShellComponent, null, {
            "presenter": presenter
        });
        verify(shell);
        entry.objects.push(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });
        const preferencesButton = child(shell, "preferences");
        const opener = focusOpener(shell);
        const hides = scenario.localHideCalls();
        const notice = openNotice(shell, PlayerPresenter.TrayCloseNotice, presenter);
        mouseClick(child(shell, "window-notice-confirm"));
        waitClosed(notice);
        compare(presenter.windowNotice, PlayerPresenter.NoNotice);
        compare(scenario.localHideCalls(), hides + 1);
        verify(opener.activeFocus, "Continue: " + focusName(shell));

        // During the exit the focus stays where Qt leaves it: neither the opener nor the settings button.
        scenario.setTrayAvailable(false);
        openNotice(shell, PlayerPresenter.TrayUnavailableNotice, presenter);
        const confirm = child(shell, "window-notice-confirm");
        verify(confirm.activeFocus);
        verify(presenter.requestExit());
        verify(presenter.exiting);
        waitClosed(notice);
        verify(!opener.activeFocus, "Exit moved the focus to the opener");
        verify(!preferencesButton.activeFocus, "Exit moved the focus to the settings button");
    }
}
