import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0

// The Settings page: one content at a time, PreferencesAuroraContent for the local
// presenter and the frozen fixture dialog (PreferencesLegacyContent) for the fixture presenter.
TestCase {
    id: testCase
    name: "AuroraSettings"
    when: windowShown
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    readonly property PlayerPresenter localPresenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property PlayerPresenter fixturePresenter: testPlayerPresenter // qmllint disable unqualified
    property var shell
    property int savedClosePreference: PlayerPresenter.MinimizeToTray
    property bool savedRestoreLastSession: true
    property int savedSkipBackwardSeconds: 10
    property int savedSkipForwardSeconds: 10
    property int savedQueueEndPreference: PlayerPresenter.StopKeepSelection
    property int savedRoomOutputOffsetMs: 0
    property int savedFixtureRoomOutputOffsetMs: 0
    property int savedThemePreference: PlayerPresenter.SystemTheme
    property int savedMotionPreference: PlayerPresenter.SystemMotion

    QtObject {
        id: fakeProfile
        property bool needsSetup: false
        property bool available: true
        property string nickname: "Bia"
        property int avatarIndex: 7
        readonly property int avatarCount: 20
        readonly property url avatarSource: avatarIndex >= 0 ? "qrc:/rc_music/avatars/avatar-" + String(avatarIndex + 1).padStart(2, "0") + ".svg" : ""
        function acceptsNickname(text) {
            const value = text.replace(/^ +| +$/g, "");
            return value.length > 0 && value.length <= 32;
        }
        function setNickname(text) {
            return false;
        }
        function chooseBundledAvatar(index) {
            return false;
        }
        function chooseCustomAvatar(file) {
            return false;
        }
    }
    // The download folder of the full shell: one more of the same fake, kept for the whole file.
    readonly property QtObject fakeDownloads: downloadsComponent.createObject(testCase)
    // The download folder the page edits, as in tst_preferences: it counts and keeps the folders it is given.
    Component {
        id: downloadsComponent

        QtObject {
            property url downloadDirectory: "file:///C:/Audio/Downloads"
            property string downloadDirectoryText: "C:/Audio/Downloads"
            property string downloadDirectoryStatus: ""
            property bool downloadDirectoryPending: false
            property url requestedDirectory
            property int folderChanges: 0
            property bool canCloseAfterFinalSaveFailure: false
            property bool canRetryFinalSave: false
            property bool canArchiveSettled: false
            property bool canRetryArchive: false
            property bool canRetryStartup: false
            property bool canRenewNamespace: false
            property bool canRetryAdmission: false
            property string warningText: ""
            property string statusText: ""
            property var jobsModel: null

            function setDownloadDirectory(directory) {
                requestedDirectory = directory;
                ++folderChanges;
                return true;
            }
        }
    }
    SignalSpy {
        id: activatedSpy
        signalName: "activated"
    }

    Component {
        id: localShellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testCase.localPresenter
        }
    }
    Component {
        id: fullShellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testCase.localPresenter
            profile: fakeProfile
            downloads: testCase.fakeDownloads
        }
    }
    // The product wiring: the local presenter's appearance preferences drive this contract (testShellUiContract follows the fixture presenter).
    Component {
        id: productShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testCase.localPresenter
        }
    }
    // The product wiring with a profile and the downloads, so the captures show the five tabs.
    Component {
        id: productFullShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testCase.localPresenter
            profile: fakeProfile
            downloads: testCase.fakeDownloads
        }
    }
    Component {
        id: fixtureShellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testPlayerPresenter // qmllint disable unqualified
        }
    }
    // A row with an action beside its name, on its own.
    Component {
        id: rowWithAccessoryComponent
        SettingsRow {
            contract: testShellUiContract // qmllint disable unqualified
            controlId: "probe"
            label: "Probe"
            accessory: Rectangle {
                objectName: "probe-accessory"
                width: 40
                height: 20
            }
            Rectangle {
                objectName: "probe-control"
                width: 40
                height: 20
            }
        }
    }

    function init() {
        verify(fakeDownloads);
        savedClosePreference = localPresenter.closePreference;
        savedRestoreLastSession = localPresenter.restoreLastSession;
        savedSkipBackwardSeconds = localPresenter.skipBackwardSeconds;
        savedSkipForwardSeconds = localPresenter.skipForwardSeconds;
        savedQueueEndPreference = localPresenter.queueEndPreference;
        savedRoomOutputOffsetMs = localPresenter.roomOutputOffsetMs;
        savedFixtureRoomOutputOffsetMs = fixturePresenter.roomOutputOffsetMs;
        savedThemePreference = localPresenter.themePreference;
        savedMotionPreference = localPresenter.motionPreference;
    }
    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        activatedSpy.target = null;
        activatedSpy.clear();
        localPresenter.setStartMinimized(false);
        localPresenter.setClosePreference(savedClosePreference);
        localPresenter.setRestoreLastSession(savedRestoreLastSession);
        localPresenter.setSkipBackwardSeconds(savedSkipBackwardSeconds);
        localPresenter.setSkipForwardSeconds(savedSkipForwardSeconds);
        localPresenter.setQueueEndPreference(savedQueueEndPreference);
        localPresenter.setRoomOutputOffsetMs(savedRoomOutputOffsetMs);
        fixturePresenter.setRoomOutputOffsetMs(savedFixtureRoomOutputOffsetMs);
        localPresenter.setThemePreference(savedThemePreference);
        localPresenter.setMotionPreference(savedMotionPreference);
        driver.setHighContrast(false, false);
        driver.setTrayAvailable(false);
        driver.resetDefaultAppsSettings();
        driver.refreshLocalPlatformAvailability();
        driver.resetLocalScenario();
    }

    // Counts every item of the window's visual tree with this objectName, from the root item, so the overlay that holds the popups counts too.
    function countInWindow(name) {
        let root = shell.contentItem;
        while (root.parent)
            root = root.parent;
        return countNamed(root, name);
    }
    function countNamed(item, name) {
        if (!item)
            return 0;
        let count = item.objectName === name ? 1 : 0;
        const children = item.children;
        if (children !== undefined) {
            for (let index = 0; index < children.length; ++index)
                count += countNamed(children[index], name);
        }
        return count;
    }
    function inside(item, ancestor) {
        while (item) {
            if (item === ancestor)
                return true;
            item = item.parent;
        }
        return false;
    }
    function createShell(component, width, height) {
        driver.resetLocalScenario();
        shell = createTemporaryObject(component, null);
        verify(shell);
        shell.width = width === undefined ? 1440 : width;
        shell.height = height === undefined ? 900 : height;
        shell.requestActivate();
        tryCompare(shell, "active", true);
    }
    function openSettings(component, width, height) {
        createShell(component, width, height);
        mouseClick(findChild(shell, "preferences"));
        const panel = findChild(shell, "preferences-panel");
        verify(panel);
        tryCompare(panel, "opened", true);
        return panel;
    }
    // Runs after every call already queued with Qt.callLater, such as the announcement of a feedback.
    function flushCallLater() {
        let flushed = false;
        Qt.callLater(() => {
            flushed = true;
        });
        tryVerify(() => flushed);
    }
    function isInsideWindow(item) {
        const point = item.mapToItem(shell.contentItem, 0, 0);
        return point.x >= 0 && point.y >= 0 && point.x + item.width <= shell.width + 0.5 && point.y + item.height <= shell.height + 0.5;
    }
    function verifyInsideWindow(item) {
        const point = item.mapToItem(shell.contentItem, 0, 0);
        verify(point.x >= 0 && point.y >= 0, item.objectName + " starts inside the window");
        verify(point.x + item.width <= shell.width + 0.5, item.objectName + " ends inside the window horizontally");
        verify(point.y + item.height <= shell.height + 0.5, item.objectName + " ends inside the window vertically");
    }
    function luminance(color) {
        function linear(value) {
            return value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4);
        }
        return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b);
    }
    // The text of an option of an Aurora select: the label beside its check mark.
    function optionLabel(row) {
        for (const item of row.contentItem.children) {
            if (item instanceof Text)
                return item;
        }
        return null;
    }
    // Every option of the select's popup is a plain-text row at least 40 px high, readable on its own background.
    function verifyChoiceContrast(control) {
        const list = control.popup.contentItem;
        for (let index = 0; index < control.count; ++index) {
            list.positionViewAtIndex(index, ListView.Contain);
            list.forceLayout();
            tryVerify(() => list.itemAtIndex(index) !== null);
            const row = list.itemAtIndex(index);
            verify(row.height >= 40, control.objectName + " option " + index + " height: " + row.height);
            const label = optionLabel(row);
            verify(label, control.objectName + " option " + index + " has a label");
            compare(label.text, control.textAt(index));
            compare(label.textFormat, Text.PlainText);
            const foreground = luminance(label.color);
            const background = luminance(row.background.visible && row.background.color.a > 0 ? row.background.color : control.popup.background.color);
            const ratio = (Math.max(foreground, background) + 0.05) / (Math.min(foreground, background) + 0.05);
            verify(ratio >= 4.5, control.objectName + " option " + index + " contrast: " + ratio);
        }
        list.positionViewAtIndex(control.highlightedIndex, ListView.Contain);
    }
    function selectChoice(control, index, confirmedIndex = index) {
        control.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        tryVerify(() => control.popup.opened);
        keyClick(Qt.Key_Home);
        for (let step = 0; step < index; ++step)
            keyClick(Qt.Key_Down);
        verifyChoiceContrast(control);
        keyClick(Qt.Key_Return);
        tryVerify(() => !control.popup.visible);
        compare(control.currentIndex, confirmedIndex);
    }
    function verifyControl(control, name) {
        verify(control);
        compare(control.Accessible.name, name);
        compare(control.Accessible.id, control.objectName);
        verify(control.width >= 40);
        verify(control.height >= 40);
        verifyInsideWindow(control);
    }
    // A stepper is one stop whether the focus is on it or on its text; anything else has the focus itself.
    function hasFocus(item) {
        return item.fieldFocused !== undefined ? item.fieldFocused : item.activeFocus;
    }
    // Tab walks the items in order and then leaves the page for the shell; Shift+Tab walks back and leaves it too.
    function verifyPageCycle(panel, items) {
        items[0].forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => hasFocus(items[0]), 5000, items[0].objectName + " takes the focus");
        for (let index = 1; index < items.length; ++index) {
            keyClick(Qt.Key_Tab);
            tryVerify(() => hasFocus(items[index]), 5000, "Tab reaches " + items[index].objectName);
        }
        keyClick(Qt.Key_Tab);
        tryVerify(() => !shell.isInside(shell.activeFocusItem, panel.contentItem), 5000, "The page must release Tab to the persistent shell");
        keyClick(Qt.Key_Backtab);
        tryVerify(() => hasFocus(items[items.length - 1]), 5000, "Shift+Tab comes back to " + items[items.length - 1].objectName);
        for (let index = items.length - 2; index >= 0; --index) {
            keyClick(Qt.Key_Backtab);
            tryVerify(() => hasFocus(items[index]), 5000, "Shift+Tab reaches " + items[index].objectName);
        }
        keyClick(Qt.Key_Backtab);
        tryVerify(() => !shell.isInside(shell.activeFocusItem, panel.contentItem), 5000, "Shift+Tab leaves the page from its first tab");
    }
    // Clears the field, then types one character at a time, as a person does.
    function typeInto(field, text) {
        field.selectAll();
        keyClick(Qt.Key_Backspace);
        compare(field.text, "");
        for (const letter of text)
            keyClick(letter);
        compare(field.text, text);
    }
    function openPlayback() {
        const panel = openSettings(localShellComponent);
        mouseClick(findChild(panel, "preferences-playback"));
        tryCompare(panel, "section", 1);
        tryVerify(() => findChild(panel, "room-output-offset").visible);
        return panel;
    }

    // The action beside the name only exists in a stacked row: a row that has one stacks at any width.
    function test_rowWithAnAccessoryIsAlwaysStacked() {
        const row = createTemporaryObject(rowWithAccessoryComponent, testCase, {
            width: 700
        });
        verify(row);
        verify(!row.stacked);
        verify(row.stackedLayout, "a row with an action beside its name stacks at 700 px");
        const accessory = findChild(row, "probe-accessory");
        compare(accessory.mapToItem(row, 0, 0).x, row.width - accessory.width, "the action sits at the right end of the name line");
        const control = findChild(row, "probe-control");
        verify(control.mapToItem(row, 0, 0).y >= accessory.mapToItem(row, 0, 0).y + accessory.height, "the control goes under the name");
    }
    function test_onlyOneSettingsContentExists_data() {
        return [
            {
                tag: "aurora",
                fixture: false
            },
            {
                tag: "fixture",
                fixture: true
            }
        ];
    }
    function test_onlyOneSettingsContentExists(data) {
        const panel = openSettings(data.fixture ? fixtureShellComponent : localShellComponent);
        compare(panel.embedded, !data.fixture);
        const content = findChild(shell, "preferences-content");
        verify(content, "the page loads its content through preferences-content");
        verify(content.item !== null, "preferences-content has loaded its item");
        compare(panel.content, content.item);
        compare(panel.content.aurora, !data.fixture, "the Aurora page draws the Aurora content, the fixture the legacy one");
        compare(countInWindow("preferences-general"), 1);
        if (data.fixture)
            verify(findChild(shell, "preferences-close"));
    }
    function test_bothContentsImplementTheFacade_data() {
        return test_onlyOneSettingsContentExists_data();
    }
    // The panel calls these through panel.content; a missing member would only show up at run time.
    function test_bothContentsImplementTheFacade(data) {
        const panel = openSettings(data.fixture ? fixtureShellComponent : localShellComponent);
        const content = panel.content;
        verify(content !== null);
        for (const name of ["focusFirst", "focusDownloadDirectoryButton", "focusCustomAvatarButton", "resetSecondsDrafts"])
            compare(typeof content[name], "function", name);
        compare(typeof content.nicknameText, "string");
        compare(typeof content.popupOpen, "boolean");
        compare(typeof content.changeDownloadDirectoryEnabled, "boolean");
        compare(typeof content.aurora, "boolean");
        verify(content.defaultAppsSettingsFeedbackItem !== undefined && content.defaultAppsSettingsFeedbackItem !== null, "the default apps feedback item is exposed");
        compare(content.defaultAppsSettingsFeedbackItem.objectName, "default-apps-settings-feedback");
    }
    function test_settingsPageHasATabColumnAndNoClose() {
        const panel = openSettings(localShellComponent);
        const contract = panel.contract;
        const tabs = findChild(panel, "preferences-tabs");
        const section = findChild(panel, "preferences-section");
        verify(tabs && tabs.visible, "the page has a tab column");
        verify(section && section.visible, "the page has a section card");
        verify(tabs.mapToItem(null, 0, 0).x + tabs.width <= section.mapToItem(null, 0, 0).x, "the tabs sit left of the section");
        const expected = [
            {
                name: "preferences-general",
                text: "Geral",
                icon: "sliders"
            },
            {
                name: "preferences-playback",
                text: "Reprodução",
                icon: "play"
            },
            {
                name: "preferences-appearance",
                text: "Aparência",
                icon: "sun"
            }
        ];
        for (const tab of expected) {
            const item = findChild(panel, tab.name);
            verify(item && item.visible, tab.name + " is visible");
            verify(inside(item, tabs), tab.name + " is in the tab column");
            compare(item.text, tab.text);
            compare(item.iconName, tab.icon);
            compare(findChild(item, "tab-icon").iconName, tab.icon);
            compare(item.Accessible.role, Accessible.PageTab);
            compare(item.Accessible.name, tab.text);
            compare(item.Accessible.id, tab.name);
            verify(item.Accessible.checkable);
        }
        verify(!findChild(panel, "preferences-downloads").visible, "no downloads tab without a download folder");
        verify(!findChild(panel, "preferences-profile").visible, "no profile tab without a profile");
        const general = findChild(panel, "preferences-general");
        verify(general.checked);
        verify(general.Accessible.checked);
        verify(Qt.colorEqual(general.background.color, contract.selectionColor), String(general.background.color));
        verify(Qt.colorEqual(findChild(general, "tab-label").color, contract.accentColor));
        verify(Qt.colorEqual(findChild(general, "tab-icon").color, contract.accentColor));
        compare(findChild(general, "tab-label").font.weight, Font.DemiBold);
        compare(findChild(shell, "preferences-close"), null, "the Aurora page has no close button");
        compare(findChild(shell, "preferences-section-title-general"), null, "the Aurora sections have no titles");
        const header = findChild(panel, "page-header");
        compare(findChild(header, "page-eyebrow").text, "AJUSTES DO RC MUSIC");
        compare(findChild(header, "page-title").text, "Configurações");
        compare(findChild(header, "page-description").text, "Aparência, reprodução, downloads e perfil.");
    }
    function test_tabColumnMovesBetweenSectionsAndKeepsFocus() {
        const panel = openSettings(localShellComponent);
        const general = findChild(panel, "preferences-general");
        const playback = findChild(panel, "preferences-playback");
        const appearance = findChild(panel, "preferences-appearance");
        tryCompare(general, "activeFocus", true);
        keyClick(Qt.Key_Down);
        tryCompare(playback, "activeFocus", true);
        compare(panel.section, 1);
        verify(playback.checked && !general.checked);
        tryVerify(() => findChild(panel, "skip-forward-seconds").visible);
        keyClick(Qt.Key_Down);
        tryCompare(appearance, "activeFocus", true);
        compare(panel.section, 2);
        keyClick(Qt.Key_Down);
        verify(appearance.activeFocus, "Down stops at the last visible tab");
        compare(panel.section, 2);
        keyClick(Qt.Key_Up);
        tryCompare(playback, "activeFocus", true);
        compare(panel.section, 1);
        keyClick(Qt.Key_Up);
        keyClick(Qt.Key_Up);
        verify(general.activeFocus, "Up stops at the first tab");
        compare(panel.section, 0);
        keyClick(Qt.Key_Down);
        tryCompare(playback, "activeFocus", true);
        // Each tab is a Tab stop; after the last one, Tab enters the section.
        keyClick(Qt.Key_Tab);
        tryCompare(appearance, "activeFocus", true);
        compare(panel.section, 1, "Tab moves the focus without choosing a section");
        keyClick(Qt.Key_Tab);
        tryCompare(findChild(panel, "skip-backward-seconds"), "activeFocus", true);
        shell.destroy();
        shell = null;

        fakeProfile.available = true;
        const full = openSettings(fullShellComponent);
        const names = ["preferences-general", "preferences-playback", "preferences-appearance", "preferences-downloads", "preferences-profile"];
        const icons = ["sliders", "play", "sun", "download", "user"];
        for (let index = 0; index < names.length; ++index) {
            const tab = findChild(full, names[index]);
            verify(tab && tab.visible, names[index]);
            compare(tab.iconName, icons[index]);
        }
        compare(findChild(full, "preferences-downloads").text, "Downloads");
        compare(findChild(full, "preferences-profile").text, "Perfil");
        tryCompare(findChild(full, "preferences-general"), "activeFocus", true);
        for (let index = 1; index < names.length; ++index) {
            keyClick(Qt.Key_Down);
            tryCompare(findChild(full, names[index]), "activeFocus", true);
            compare(full.section, index);
        }
        keyClick(Qt.Key_Escape);
        tryVerify(() => !full.visible);
        mouseClick(findChild(shell, "profile-chip"));
        tryCompare(full, "opened", true);
        compare(full.section, full.profileSection);
        tryCompare(findChild(full, "preferences-profile"), "activeFocus", true);
    }
    function test_generalSectionUsesRowsSegmentedAndSwitches() {
        verify(localPresenter.setClosePreference(PlayerPresenter.MinimizeToTray) || localPresenter.closePreference === PlayerPresenter.MinimizeToTray);
        const panel = openSettings(localShellComponent);
        const contract = panel.contract;
        const section = findChild(panel, "preferences-section");

        const closeBehavior = findChild(panel, "close-behavior");
        verify(closeBehavior instanceof AuroraSegmented, "close-behavior is a segmented choice");
        verify(inside(closeBehavior, section));
        compare(closeBehavior.label, "Ao fechar a janela");
        compare(closeBehavior.Accessible.name, "Ao fechar a janela");
        compare(closeBehavior.options.length, 2);
        compare(closeBehavior.options[0], "Continuar na bandeja");
        compare(closeBehavior.options[1], "Sair do RC Music");
        compare(closeBehavior.currentIndex, 0);
        const closeRow = findChild(panel, "preferences-row-close-behavior");
        verify(closeRow && closeRow.visible);
        compare(closeRow.label, "Ao fechar a janela");
        compare(findChild(closeRow, "settings-row-label").text, "Ao fechar a janela");
        verify(inside(closeBehavior, closeRow));
        const stay = findChild(closeBehavior, "close-behavior-0");
        const quit = findChild(closeBehavior, "close-behavior-1");
        compare(stay.Accessible.name, "Continuar na bandeja");
        compare(quit.Accessible.name, "Sair do RC Music");

        // Passing through with Tab does not choose; the arrows move and choose; Space on the chosen one does not choose again.
        activatedSpy.target = closeBehavior;
        activatedSpy.clear();
        const restoreSession = findChild(panel, "restore-session");
        findChild(panel, "preferences-appearance").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(stay, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(restoreSession, "activeFocus", true);
        compare(activatedSpy.count, 0);
        compare(localPresenter.closePreference, PlayerPresenter.MinimizeToTray);
        keyClick(Qt.Key_Backtab);
        tryCompare(stay, "activeFocus", true);
        keyClick(Qt.Key_Right);
        tryCompare(quit, "activeFocus", true);
        compare(activatedSpy.count, 1);
        compare(localPresenter.closePreference, PlayerPresenter.Exit);
        compare(closeBehavior.currentIndex, 1);
        keyClick(Qt.Key_Space);
        compare(activatedSpy.count, 1);
        compare(localPresenter.closePreference, PlayerPresenter.Exit);
        keyClick(Qt.Key_Tab);
        tryCompare(restoreSession, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(quit, "activeFocus", true);
        compare(activatedSpy.count, 1);
        // The choice follows the preference when it changes elsewhere.
        verify(localPresenter.setClosePreference(PlayerPresenter.MinimizeToTray));
        tryCompare(closeBehavior, "currentIndex", 0);
        verify(localPresenter.setClosePreference(PlayerPresenter.Exit));
        tryCompare(closeBehavior, "currentIndex", 1);

        verify(restoreSession instanceof AuroraSwitch, "restore-session is a switch");
        compare(restoreSession.label, "Restaurar última sessão");
        compare(restoreSession.Accessible.name, "Restaurar última sessão");
        compare(restoreSession.Accessible.role, Accessible.CheckBox);
        compare(restoreSession.checked, localPresenter.restoreLastSession);
        compare(findChild(panel, "preferences-row-restore-session").label, "Restaurar última sessão");
        const restoreBefore = localPresenter.restoreLastSession;
        restoreSession.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        compare(localPresenter.restoreLastSession, !restoreBefore);
        compare(restoreSession.checked, !restoreBefore);

        const startMinimized = findChild(panel, "start-minimized");
        const startRow = findChild(panel, "preferences-row-start-minimized");
        verify(startMinimized instanceof AuroraSwitch, "start-minimized is a switch");
        compare(startMinimized.label, "Iniciar minimizado");
        compare(startRow.label, "Iniciar minimizado");
        verify(!localPresenter.trayAvailable);
        verify(!startMinimized.enabled, "without a tray, start minimized cannot be turned on");
        compare(startMinimized.Accessible.description, "Precisa da bandeja do sistema, que não está disponível agora.");
        compare(startRow.description, "Precisa da bandeja do sistema, que não está disponível agora.");
        verify(findChild(startRow, "settings-row-description").visible);
        driver.setTrayAvailable(true);
        driver.refreshLocalPlatformAvailability();
        tryCompare(startMinimized, "enabled", true);
        compare(startMinimized.Accessible.description, "");
        compare(startRow.description, "");
        verify(!findChild(startRow, "settings-row-description").visible);
        startMinimized.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        verify(localPresenter.startMinimized);

        const defaultApps = findChild(panel, "open-default-apps-settings");
        verify(defaultApps instanceof AuroraButton, "open-default-apps-settings is an Aurora button");
        compare(defaultApps.kind, AuroraButton.Tonal);
        compare(defaultApps.iconName, "external");
        compare(defaultApps.text, "Abrir Aplicativos padrão do Windows");
        compare(defaultApps.Accessible.name, "Abrir Aplicativos padrão do Windows");
        compare(defaultApps.Accessible.description, "", "the button's description is only the reason it is off");
        const defaultAppsRow = findChild(panel, "preferences-row-open-default-apps-settings");
        compare(defaultAppsRow.label, "Aplicativos padrão");
        compare(findChild(defaultAppsRow, "settings-row-label").text, "Aplicativos padrão");
        compare(defaultAppsRow.description, "Abre as Configurações do Windows em outra janela.");
        compare(findChild(defaultAppsRow, "settings-row-description").text, "Abre as Configurações do Windows em outra janela.");

        const memoryNote = findChild(panel, "preferences-memory-note");
        verify(memoryNote.visible);
        verify(inside(memoryNote, section));
        compare(memoryNote.text, "As configurações ficam salvas neste computador. Ao restaurar a última sessão, a faixa volta pausada. Ao iniciar minimizado, o RC Music abre direto na bandeja, se ela estiver disponível.");
        compare(memoryNote.font.pixelSize, contract.typeCaption);
        verify(Qt.colorEqual(memoryNote.color, contract.textSecondaryColor));
        mouseClick(findChild(panel, "preferences-playback"));
        tryVerify(() => !memoryNote.visible, 5000, "the memory note belongs to the General section only");
        tryVerify(() => findChild(panel, "skip-forward-seconds").visible);
    }
    // The fixture's default apps journey (tst_preferences), on the Aurora page and with the new texts.
    function test_defaultAppsFeedbackIsVisibleAndAnnounced() {
        const panel = openSettings(localShellComponent);
        driver.resetDefaultAppsSettings();
        driver.refreshLocalPlatformAvailability();
        const defaultApps = findChild(panel, "open-default-apps-settings");
        const feedback = findChild(panel, "default-apps-settings-feedback");
        verify(defaultApps && defaultApps.visible && defaultApps.enabled);
        verify(feedback instanceof AuroraFeedback, "the feedback is the Aurora piece");
        verify(!feedback.visible);
        driver.setDefaultAppsSettingsResult(2);
        driver.clearAccessibleAnnouncements();
        defaultApps.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryVerify(() => driver.defaultAppsSettingsCalls() === 1);
        tryVerify(() => feedback.visible);
        compare(feedback.text, "Não foi possível abrir Aplicativos padrão. No Windows, abra Configurações > Aplicativos > Aplicativos padrão.");
        compare(feedback.tone, AuroraFeedback.Error);
        compare(feedback.Accessible.role, Accessible.AlertMessage);
        compare(feedback.Accessible.name, feedback.text);
        // The row lays its control out at the next polish.
        tryVerify(() => isInsideWindow(feedback), 5000, "the feedback is inside the window");
        tryVerify(() => driver.accessibleAnnouncementCount() === 1);
        compare(driver.lastAccessibleAnnouncement(), feedback.text);
        compare(driver.lastAccessibleAnnouncementPoliteness(), Accessible.Assertive);
        driver.setDefaultAppsSettingsResult(0);
        keyClick(Qt.Key_Return);
        tryVerify(() => driver.defaultAppsSettingsCalls() === 2);
        tryVerify(() => !feedback.visible);
        driver.setDefaultAppsSettingsAvailable(false);
        driver.refreshLocalPlatformAvailability();
        verify(!defaultApps.enabled);
        compare(defaultApps.Accessible.description, "A página Aplicativos padrão do Windows não está disponível.");
        verify(feedback.visible);
        compare(feedback.text, "A página Aplicativos padrão do Windows não está disponível.");
        compare(feedback.tone, AuroraFeedback.Warning);
        tryVerify(() => driver.accessibleAnnouncementCount() === 2);
        compare(driver.lastAccessibleAnnouncement(), feedback.text);
        driver.setTrayAvailable(true);
        driver.refreshLocalPlatformAvailability();
        driver.setTrayAvailable(false);
        driver.refreshLocalPlatformAvailability();
        flushCallLater();
        compare(driver.accessibleAnnouncementCount(), 2);
        driver.setDefaultAppsSettingsAvailable(true);
        driver.refreshLocalPlatformAvailability();
        verify(defaultApps.enabled);
        verify(!feedback.visible);
        driver.setDefaultAppsSettingsSupported(false);
        driver.refreshLocalPlatformAvailability();
        verify(!defaultApps.visible);
        verify(!feedback.visible);
        verify(!findChild(panel, "preferences-row-open-default-apps-settings").visible, "the row goes away with the button");
        driver.setDefaultAppsSettingsSupported(true);
        driver.refreshLocalPlatformAvailability();
        verify(defaultApps.visible);
        verify(defaultApps.enabled);
        // Leaving the page and coming back does not announce the same feedback again.
        keyClick(Qt.Key_Escape);
        tryVerify(() => !panel.visible);
        driver.setDefaultAppsSettingsAvailable(false);
        driver.refreshLocalPlatformAvailability();
        flushCallLater();
        compare(driver.accessibleAnnouncementCount(), 2);
    }
    // The item takes the focus and stays, with its focus ring, inside the page viewport and the window.
    function verifyFocusedInView(panel, item) {
        const ringBleed = 2 + panel.contract.focusRingWidth;
        const viewport = findChild(panel, "page-viewport");
        verify(item.enabled, item.objectName);
        item.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => hasFocus(item), 5000, item.objectName + " takes the focus");
        verify(waitForPolish(shell));
        tryVerify(() => {
            const point = item.mapToItem(viewport, 0, 0);
            return point.x - ringBleed >= -0.5 && point.y - ringBleed >= -0.5 && point.x + item.width + ringBleed <= viewport.width + 0.5 && point.y + item.height + ringBleed <= viewport.height + 0.5;
        }, 5000, item.objectName + " and its focus ring are inside the page viewport");
        verifyInsideWindow(item);
    }
    // Every option of the segmented choice shows its whole text, inside the option and inside the row.
    function verifySegmentedWhole(panel, choice) {
        const row = findChild(panel, "preferences-row-" + choice.objectName);
        verify(choice.width <= row.width + 0.5, choice.objectName + " fits its row");
        for (let index = 0; index < choice.options.length; ++index) {
            const option = findChild(choice, choice.objectName + "-" + index);
            const label = findChild(option, "segment-label");
            verify(!label.truncated, choice.objectName + " option " + index + " has no ellipsis");
            verify(label.contentWidth <= option.width + 0.5, choice.objectName + " option " + index + " is as wide as its text");
            verify(label.y >= 0 && label.y + label.height <= option.height + 0.5, choice.objectName + " option " + index + " is as tall as its text");
        }
    }
    // The page may be scrolled away from the tabs: the focus brings the tab into view, and Space chooses it.
    function chooseTabByKeyboard(panel, name, section) {
        const tab = findChild(panel, name);
        tab.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(tab, "activeFocus", true);
        keyClick(Qt.Key_Space);
        tryCompare(panel, "section", section);
    }
    function test_minimumWindowKeepsSettingsReachable() {
        createShell(localShellComponent, 720, 520);
        driver.setTrayAvailable(true);
        driver.refreshLocalPlatformAvailability();
        tryCompare(shell.contentItem, "height", 520);
        mouseClick(findChild(shell, "preferences"));
        const panel = findChild(shell, "preferences-panel");
        tryCompare(panel, "opened", true);
        verify(panel.compact);
        verify(waitForPolish(shell));
        const ringBleed = 2 + panel.contract.focusRingWidth;
        compare(panel.revealMargin, ringBleed);
        compare(findChild(panel, "preferences-tabs").width, 160);
        verify(findChild(findChild(panel, "page-header"), "page-title").visible);
        verify(!findChild(findChild(panel, "page-header"), "page-description").visible, "the compact page keeps only the title");
        for (const name of ["close-behavior", "restore-session", "start-minimized", "open-default-apps-settings"]) {
            const row = findChild(panel, "preferences-row-" + name);
            verify(row && row.visible, name);
            verify(row.stackedLayout, name + " row is stacked in the narrow card");
        }
        compare(findChild(findChild(panel, "open-default-apps-settings"), "button-label").truncated, false, "the long default apps action is whole");
        const closeBehavior = findChild(panel, "close-behavior");
        verify(closeBehavior.width <= findChild(panel, "preferences-row-close-behavior").width + 0.5);
        for (const item of [findChild(panel, "preferences-general"), findChild(panel, "preferences-playback"), findChild(panel, "preferences-appearance"), findChild(closeBehavior, "close-behavior-0"), findChild(panel, "restore-session"), findChild(panel, "start-minimized"), findChild(panel, "open-default-apps-settings")])
            verifyFocusedInView(panel, item);

        chooseTabByKeyboard(panel, "preferences-playback", 1);
        const queueEnd = findChild(panel, "queue-end-behavior");
        tryVerify(() => queueEnd.visible);
        verify(waitForPolish(shell));
        verifySegmentedWhole(panel, queueEnd);
        for (const item of [findChild(panel, "skip-backward-seconds"), findChild(panel, "skip-forward-seconds"), findChild(queueEnd, "queue-end-behavior-" + queueEnd.currentIndex), findChild(panel, "audio-output-device"), findChild(panel, "room-output-offset")])
            verifyFocusedInView(panel, item);

        chooseTabByKeyboard(panel, "preferences-appearance", 2);
        const theme = findChild(panel, "theme-mode");
        const motion = findChild(panel, "motion-mode");
        tryVerify(() => theme.visible && motion.visible);
        verify(waitForPolish(shell));
        verifySegmentedWhole(panel, theme);
        verifySegmentedWhole(panel, motion);
        for (const item of [findChild(theme, "theme-mode-" + theme.currentIndex), findChild(motion, "motion-mode-" + motion.currentIndex)])
            verifyFocusedInView(panel, item);

        shell.downloads = testCase.fakeDownloads;
        const downloadsTab = findChild(panel, "preferences-downloads");
        tryVerify(() => downloadsTab.visible);
        chooseTabByKeyboard(panel, "preferences-downloads", 3);
        const folder = findChild(panel, "preferences-download-directory");
        const change = findChild(panel, "preferences-change-download-directory");
        tryVerify(() => change.visible);
        verifyFocusedInView(panel, change);
        verifyInsideWindow(folder);
        compare(findChild(change, "button-label").truncated, false, "the change folder action is whole");
    }
    // S9.1: the listening room's output offset, keyboard-adjustable in steps of 10 ms within ±500 ms.
    function test_roomOutputOffsetIsAdjustedByKeyboardWithinItsLimits() {
        verify(localPresenter.setRoomOutputOffsetMs(490) || localPresenter.roomOutputOffsetMs === 490);
        const panel = openPlayback();
        const field = findChild(panel, "room-output-offset");
        verify(field && field.visible);
        verify(field instanceof AuroraStepper, "room-output-offset is an Aurora stepper");
        compare(field.label, "Ajuste de sincronia na sala");
        compare(field.Accessible.name, "Ajuste de sincronia na sala");
        compare(field.Accessible.description, "Se o seu som chega depois do som dos outros, como com fones Bluetooth, use um valor positivo para tocar antes.");
        verify(!field.editable, "a typed value could fall off the 10 ms grid");
        compare(field.stepSize, 10);
        compare(field.from, localPresenter.roomOutputOffsetMinimumMs);
        compare(field.to, localPresenter.roomOutputOffsetMaximumMs);
        const row = findChild(panel, "preferences-row-room-output-offset");
        verify(row && row.visible);
        compare(row.label, "Ajuste de sincronia na sala");
        compare(row.description, "Se o seu som chega depois do som dos outros, como com fones Bluetooth, use um valor positivo para tocar antes.");
        verify(inside(field, row));
        compare(field.displayText, "+490 ms");
        field.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => field.fieldFocused);
        keyClick(Qt.Key_Up);
        compare(localPresenter.roomOutputOffsetMs, 500);
        keyClick(Qt.Key_Up);
        compare(localPresenter.roomOutputOffsetMs, 500);
        compare(field.displayText, "+500 ms");
        keyClick(Qt.Key_Down);
        compare(localPresenter.roomOutputOffsetMs, 490);
        // − and + step too.
        mouseClick(findChild(field, "stepper-up"));
        compare(localPresenter.roomOutputOffsetMs, 500);
        mouseClick(findChild(field, "stepper-down"));
        mouseClick(findChild(field, "stepper-down"));
        compare(localPresenter.roomOutputOffsetMs, 480);
        compare(field.displayText, "+480 ms");
        // After a step, the stepper still follows the preference.
        verify(localPresenter.setRoomOutputOffsetMs(0));
        tryCompare(field, "value", 0);
        compare(field.displayText, "0 ms");
        verify(localPresenter.setRoomOutputOffsetMs(-10));
        tryCompare(field, "displayText", "−10 ms");
        // Not editable, it is one Tab stop: from the audio output, Tab reaches it and the next Tab leaves the page.
        findChild(panel, "audio-output-device").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryVerify(() => field.fieldFocused);
        keyClick(Qt.Key_Tab);
        tryVerify(() => !shell.isInside(shell.activeFocusItem, panel.contentItem), 5000, "the offset is the last stop of the page");
    }
    function test_secondsSteppersCommitWithinTheirLimits() {
        verify(localPresenter.setSkipBackwardSeconds(10) || localPresenter.skipBackwardSeconds === 10);
        verify(localPresenter.setSkipForwardSeconds(30) || localPresenter.skipForwardSeconds === 30);
        const panel = openPlayback();
        const steppers = [
            {
                name: "skip-backward-seconds",
                label: "Segundos para retroceder",
                value: 10
            },
            {
                name: "skip-forward-seconds",
                label: "Segundos para avançar",
                value: 30
            }
        ];
        for (const expected of steppers) {
            const stepper = findChild(panel, expected.name);
            verify(stepper && stepper.visible, expected.name);
            verify(stepper instanceof AuroraStepper, expected.name + " is an Aurora stepper");
            compare(stepper.label, expected.label);
            compare(stepper.Accessible.name, expected.label);
            verify(stepper.editable, expected.name + " takes a typed number");
            compare(stepper.from, 1);
            compare(stepper.to, 300);
            compare(stepper.stepSize, 1);
            compare(stepper.value, expected.value);
            compare(stepper.displayText, String(expected.value), "the seconds have no unit");
            const row = findChild(panel, "preferences-row-" + expected.name);
            verify(row && row.visible && inside(stepper, row));
            compare(row.label, expected.label);
        }
        const backward = findChild(panel, "skip-backward-seconds");
        const forward = findChild(panel, "skip-forward-seconds");
        const input = findChild(backward, "stepper-input");
        verify(input instanceof TextInput);
        backward.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => backward.fieldFocused);
        keyClick(Qt.Key_Up);
        compare(localPresenter.skipBackwardSeconds, 11);
        keyClick(Qt.Key_Down);
        compare(localPresenter.skipBackwardSeconds, 10);
        input.forceActiveFocus(Qt.TabFocusReason);
        // Typing does not write until the number is confirmed.
        input.selectAll();
        keyClick(Qt.Key_Backspace);
        keyClick(Qt.Key_2);
        compare(localPresenter.skipBackwardSeconds, 10);
        keyClick(Qt.Key_0);
        compare(input.text, "20");
        compare(localPresenter.skipBackwardSeconds, 10);
        keyClick(Qt.Key_Return);
        compare(localPresenter.skipBackwardSeconds, 20);
        compare(backward.displayText, "20");
        typeInto(input, "301");
        compare(localPresenter.skipBackwardSeconds, 20);
        keyClick(Qt.Key_Return);
        compare(localPresenter.skipBackwardSeconds, 300, "a number above the limit stops at 300");
        compare(backward.displayText, "300");
        typeInto(input, "0");
        keyClick(Qt.Key_Return);
        compare(localPresenter.skipBackwardSeconds, 1, "a number below the limit stops at 1");
        compare(backward.displayText, "1");
        // Leaving the field without Enter writes too.
        typeInto(input, "45");
        compare(localPresenter.skipBackwardSeconds, 1);
        keyClick(Qt.Key_Tab);
        tryVerify(() => forward.fieldFocused);
        compare(localPresenter.skipBackwardSeconds, 45);
        compare(backward.displayText, "45");
        keyClick(Qt.Key_Up);
        compare(localPresenter.skipForwardSeconds, 31);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Down);
        compare(localPresenter.skipForwardSeconds, 29);
        // After a step, both steppers still follow the preference.
        verify(localPresenter.setSkipBackwardSeconds(12));
        tryCompare(backward, "value", 12);
        compare(backward.displayText, "12");
        verify(localPresenter.setSkipForwardSeconds(15));
        tryCompare(forward, "value", 15);
        compare(forward.displayText, "15");
    }
    function test_queueEndIsASegmentedChoice() {
        verify(localPresenter.setQueueEndPreference(PlayerPresenter.StopKeepSelection) || localPresenter.queueEndPreference === PlayerPresenter.StopKeepSelection);
        const panel = openPlayback();
        const choice = findChild(panel, "queue-end-behavior");
        verify(choice instanceof AuroraSegmented, "queue-end-behavior is a segmented choice");
        compare(choice.label, "Ao terminar a fila");
        compare(choice.Accessible.name, "Ao terminar a fila");
        compare(choice.options.length, 2);
        compare(choice.options[0], "Parar e manter seleção");
        compare(choice.options[1], "Parar e limpar seleção");
        compare(choice.currentIndex, 0);
        const row = findChild(panel, "preferences-row-queue-end-behavior");
        verify(row && row.visible && inside(choice, row));
        compare(row.label, "Ao terminar a fila");
        const keep = findChild(choice, "queue-end-behavior-0");
        const clear = findChild(choice, "queue-end-behavior-1");
        compare(keep.Accessible.name, "Parar e manter seleção");
        compare(clear.Accessible.name, "Parar e limpar seleção");

        // Passing through with Tab does not choose; → chooses; Space on the chosen one does not choose again.
        activatedSpy.target = choice;
        activatedSpy.clear();
        const output = findChild(panel, "audio-output-device");
        findChild(panel, "skip-forward-seconds").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(keep, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(output, "activeFocus", true);
        compare(activatedSpy.count, 0);
        compare(localPresenter.queueEndPreference, PlayerPresenter.StopKeepSelection);
        keyClick(Qt.Key_Backtab);
        tryCompare(keep, "activeFocus", true);
        keyClick(Qt.Key_Right);
        tryCompare(clear, "activeFocus", true);
        compare(activatedSpy.count, 1);
        compare(localPresenter.queueEndPreference, PlayerPresenter.StopClearSelection);
        compare(choice.currentIndex, 1);
        keyClick(Qt.Key_Space);
        compare(activatedSpy.count, 1);
        compare(localPresenter.queueEndPreference, PlayerPresenter.StopClearSelection);
        keyClick(Qt.Key_Tab);
        tryCompare(output, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(clear, "activeFocus", true);
        compare(activatedSpy.count, 1);
        // After a choice by keyboard, the choice still follows the preference.
        verify(localPresenter.setQueueEndPreference(PlayerPresenter.StopKeepSelection));
        tryCompare(choice, "currentIndex", 0);
        verify(localPresenter.setQueueEndPreference(PlayerPresenter.StopClearSelection));
        tryCompare(choice, "currentIndex", 1);
    }
    function test_audioOutputListHoldsEscape() {
        const panel = openPlayback();
        verify(driver.setLocalAudioOutputs(["first", "second"], ["Saída A", "Saída B"]));
        const choice = findChild(panel, "audio-output-device");
        verify(choice instanceof AuroraSelect);
        tryCompare(choice, "count", 3);
        verify(!panel.blockingUiOpen);
        choice.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        tryCompare(choice.popup, "opened", true);
        verify(panel.content.popupOpen, "the content says its list is open");
        verify(panel.blockingUiOpen, "an open list blocks the page");
        verify(!shell.inlinePageClosingAllowed, "Esc must not close the page under an open list");
        keyClick(Qt.Key_Escape);
        tryVerify(() => !choice.popup.visible);
        verify(panel.visible, "Esc closed only the list");
        verify(panel.opened);
        tryCompare(choice, "activeFocus", true);
        verify(!panel.blockingUiOpen);
        compare(localPresenter.selectedAudioOutputId, "", "closing the list chooses nothing");
        keyClick(Qt.Key_Escape);
        tryVerify(() => !panel.visible, 5000, "a second Esc closes the page");
    }
    function test_noAudioOutputSaysSo() {
        const panel = openPlayback();
        verify(driver.setLocalAudioOutputs([], []));
        const choice = findChild(panel, "audio-output-device");
        tryCompare(choice, "count", 1);
        compare(choice.currentText, "Padrão do sistema");
        const feedback = findChild(panel, "audio-output-device-feedback");
        tryVerify(() => feedback.visible);
        compare(feedback.text, "Nenhuma saída de áudio encontrada.");
        compare(choice.Accessible.description, "Nenhuma saída de áudio encontrada.");
        verify(inside(feedback, findChild(panel, "preferences-row-audio-output-device")));
        // Not an error: a plain caption in the secondary color.
        const note = findChild(feedback, "audio-output-device-note");
        verify(note && note.visible);
        compare(note.text, "Nenhuma saída de áudio encontrada.");
        compare(note.font.pixelSize, panel.contract.typeCaption);
        verify(Qt.colorEqual(note.color, panel.contract.textSecondaryColor));
        verify(!findChild(feedback, "audio-output-device-error").visible);
        verify(driver.setLocalAudioOutputs(["first"], ["Saída A"]));
        tryVerify(() => !feedback.visible);
    }
    // Tab skips the General controls that cannot be used and leaves the page after the last one.
    function test_generalTabOrderSkipsDisabledControls() {
        const panel = openSettings(localShellComponent);
        driver.setDefaultAppsSettingsAvailable(false);
        driver.refreshLocalPlatformAvailability();
        const closeBehavior = findChild(panel, "close-behavior");
        const startMinimized = findChild(panel, "start-minimized");
        const defaultApps = findChild(panel, "open-default-apps-settings");
        verify(!localPresenter.trayAvailable);
        tryCompare(startMinimized, "enabled", false);
        tryCompare(defaultApps, "enabled", false);
        verify(defaultApps.visible);
        const tabs = [findChild(panel, "preferences-general"), findChild(panel, "preferences-playback"), findChild(panel, "preferences-appearance")];
        verifyPageCycle(panel, tabs.concat([closeBehavior, findChild(panel, "restore-session")]));
        driver.setTrayAvailable(true);
        driver.setDefaultAppsSettingsAvailable(true);
        driver.refreshLocalPlatformAvailability();
        tryCompare(startMinimized, "enabled", true);
        tryCompare(defaultApps, "enabled", true);
        verifyPageCycle(panel, tabs.concat([closeBehavior, findChild(panel, "restore-session"), startMinimized, defaultApps]));
    }
    function test_audioOutputChoiceUsesConfirmedIdentityAcrossTopologyChanges() {
        driver.resetLocalScenario();
        createShell(localShellComponent);
        shell.width = shell.minimumWidth;
        shell.height = shell.minimumHeight;
        keyClick(Qt.Key_Comma, Qt.ControlModifier);
        const panel = findChild(shell, "preferences-panel");
        tryCompare(panel, "opened", true);
        mouseClick(findChild(shell, "preferences-playback"));
        const choice = findChild(shell, "audio-output-device");
        verify(choice && choice.visible, "Playback preferences expose a supported audio output choice");
        verify(choice instanceof AuroraSelect, "audio-output-device is an Aurora select");
        verifyControl(choice, "Saída de áudio");
        compare(choice.currentIndex, 0);
        compare(choice.currentText, "Padrão do sistema");
        const feedback = findChild(shell, "audio-output-device-feedback");
        verify(feedback);
        try {
            verify(driver.setLocalAudioOutputs(["first", "second"], ["<b>Saída A</b>", "Saída B"]));
            tryCompare(choice, "count", 3);
            compare(choice.textAt(1), "<b>Saída A</b>");
            compare(choice.contentItem.textFormat, Text.PlainText, "a device name is shown as it is, never as markup");
            verify(!feedback.visible);
            verifyPageCycle(panel, [findChild(shell, "preferences-general"), findChild(shell, "preferences-playback"), findChild(shell, "preferences-appearance"), findChild(shell, "skip-backward-seconds"), findChild(shell, "skip-forward-seconds"), findChild(shell, "queue-end-behavior"), choice, findChild(shell, "room-output-offset")]);
            selectChoice(choice, 2);
            compare(localPresenter.selectedAudioOutputId, "second");
            compare(driver.localAudioOutputSelectionCount(), 1);

            verify(driver.setLocalAudioOutputs(["second", "first"], ["Saída B", "<b>Saída A</b>"]));
            tryCompare(choice, "currentIndex", 1);
            compare(choice.currentText, "Saída B");
            verify(driver.setLocalAudioOutputs(["first"], ["<b>Saída A</b>"]));
            tryCompare(choice, "currentIndex", -1);
            compare(localPresenter.selectedAudioOutputId, "second");
            compare(choice.displayText, "Saída indisponível");
            verify(feedback.visible);
            verifyControl(choice, "Saída de áudio");
            compare(driver.localAudioOutputSelectionCount(), 1);
            verify(driver.setLocalAudioOutputs(["first", "third"], ["<b>Saída A</b>", "Saída C"]));
            tryCompare(choice, "count", 3);
            tryCompare(choice, "currentIndex", -1);
            compare(choice.displayText, "Saída indisponível");
            compare(driver.localAudioOutputSelectionCount(), 1);

            selectChoice(choice, 0);
            compare(localPresenter.selectedAudioOutputId, "");
            compare(driver.localAudioOutputSelectionCount(), 2);
            verify(!feedback.visible);
            driver.rejectNextLocalAudioOutputSelection();
            selectChoice(choice, 1, 0);
            compare(localPresenter.selectedAudioOutputId, "");
            verify(feedback.visible);
            verify(feedback.text.includes("Não foi possível"));
            compare(choice.Accessible.description, feedback.text);
            const error = findChild(feedback, "audio-output-device-error");
            verify(error instanceof AuroraFeedback && error.visible, "a refused choice is an error feedback");
            compare(error.tone, AuroraFeedback.Error);
            verify(!findChild(feedback, "audio-output-device-note").visible);
        } finally {
            driver.resetLocalScenario();
        }
    }
    // F12: from System, → chooses Light and → again Dark; Space on the chosen one and Tab passing through choose nothing.
    function test_themeAndMotionSaveOnlyWhenChosen() {
        verify(localPresenter.setThemePreference(PlayerPresenter.SystemTheme) || localPresenter.themePreference === PlayerPresenter.SystemTheme);
        verify(localPresenter.setMotionPreference(PlayerPresenter.SystemMotion) || localPresenter.motionPreference === PlayerPresenter.SystemMotion);
        const panel = openSettings(productShellComponent);
        const contract = panel.contract;
        compare(contract, testProductUiContract); // qmllint disable unqualified
        const appearance = findChild(panel, "preferences-appearance");
        mouseClick(appearance);
        tryCompare(panel, "section", 2);
        const section = findChild(panel, "preferences-section");
        const theme = findChild(panel, "theme-mode");
        const motion = findChild(panel, "motion-mode");
        tryVerify(() => theme.visible && motion.visible);
        const expected = [
            {
                choice: theme,
                label: "Tema",
                options: ["Sistema", "Claro", "Escuro"]
            },
            {
                choice: motion,
                label: "Movimento",
                options: ["Sistema", "Reduzido"]
            }
        ];
        for (const entry of expected) {
            const choice = entry.choice;
            verify(choice instanceof AuroraSegmented, choice.objectName + " is a segmented choice");
            verify(inside(choice, section));
            compare(choice.label, entry.label);
            compare(choice.Accessible.name, entry.label);
            compare(choice.options.length, entry.options.length);
            for (let index = 0; index < entry.options.length; ++index) {
                compare(choice.options[index], entry.options[index]);
                compare(findChild(choice, choice.objectName + "-" + index).Accessible.name, entry.options[index]);
            }
            compare(choice.currentIndex, 0);
            const row = findChild(panel, "preferences-row-" + choice.objectName);
            verify(row && row.visible && inside(choice, row));
            compare(row.label, entry.label);
            compare(findChild(row, "settings-row-label").text, entry.label);
        }
        const themeSystem = findChild(theme, "theme-mode-0");
        const themeLight = findChild(theme, "theme-mode-1");
        const themeDark = findChild(theme, "theme-mode-2");
        const motionSystem = findChild(motion, "motion-mode-0");
        const motionReduced = findChild(motion, "motion-mode-1");

        // Tab passing through both choices writes nothing, and the page ends after the motion choice.
        activatedSpy.target = theme;
        activatedSpy.clear();
        appearance.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(themeSystem, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(motionSystem, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => !shell.isInside(shell.activeFocusItem, panel.contentItem), 5000, "the motion choice is the last stop of the page");
        keyClick(Qt.Key_Backtab);
        tryCompare(motionSystem, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(themeSystem, "activeFocus", true);
        compare(activatedSpy.count, 0);
        compare(localPresenter.themePreference, PlayerPresenter.SystemTheme);
        compare(localPresenter.motionPreference, PlayerPresenter.SystemMotion);

        // The arrows move and choose; each choice is written and the contract follows it.
        keyClick(Qt.Key_Right);
        tryCompare(themeLight, "activeFocus", true);
        compare(activatedSpy.count, 1);
        compare(localPresenter.themePreference, PlayerPresenter.LightTheme);
        compare(theme.currentIndex, 1);
        tryVerify(() => !contract.darkTheme, 5000, "the light theme is applied");
        keyClick(Qt.Key_Right);
        tryCompare(themeDark, "activeFocus", true);
        compare(activatedSpy.count, 2);
        compare(localPresenter.themePreference, PlayerPresenter.DarkTheme);
        compare(theme.currentIndex, 2);
        tryVerify(() => contract.darkTheme, 5000, "the dark theme is applied");
        const darkCanvas = Qt.color(contract.canvasColor);
        keyClick(Qt.Key_Space);
        compare(activatedSpy.count, 2, "Space on the chosen option does not choose again");
        compare(localPresenter.themePreference, PlayerPresenter.DarkTheme);
        // From Dark, ← chooses Light again: the contract leaves the dark theme, so the Light step is seen to switch it.
        keyClick(Qt.Key_Left);
        tryCompare(themeLight, "activeFocus", true);
        compare(activatedSpy.count, 3);
        compare(localPresenter.themePreference, PlayerPresenter.LightTheme);
        compare(theme.currentIndex, 1);
        tryVerify(() => !contract.darkTheme, 5000, "choosing Light from Dark applies the light theme");
        verify(!Qt.colorEqual(contract.canvasColor, darkCanvas), "the light canvas is not the dark one: " + contract.canvasColor);
        // After a choice by keyboard, the choice still follows the preference.
        verify(localPresenter.setThemePreference(PlayerPresenter.SystemTheme));
        tryCompare(theme, "currentIndex", 0);
        verify(localPresenter.setThemePreference(PlayerPresenter.LightTheme));
        tryCompare(theme, "currentIndex", 1);
        compare(activatedSpy.count, 3);

        activatedSpy.target = motion;
        activatedSpy.clear();
        motionSystem.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(motionSystem, "activeFocus", true);
        compare(activatedSpy.count, 0);
        compare(localPresenter.motionPreference, PlayerPresenter.SystemMotion);
        keyClick(Qt.Key_Right);
        tryCompare(motionReduced, "activeFocus", true);
        compare(activatedSpy.count, 1);
        compare(localPresenter.motionPreference, PlayerPresenter.ReducedMotion);
        compare(motion.currentIndex, 1);
        tryVerify(() => contract.reducedMotion, 5000, "reduced motion is applied");
        keyClick(Qt.Key_Space);
        compare(activatedSpy.count, 1);
        compare(localPresenter.motionPreference, PlayerPresenter.ReducedMotion);
        verify(localPresenter.setMotionPreference(PlayerPresenter.SystemMotion));
        tryCompare(motion, "currentIndex", 0);
        compare(activatedSpy.count, 1);
        verifyPageCycle(panel, [findChild(panel, "preferences-general"), findChild(panel, "preferences-playback"), appearance, themeLight, motionSystem]);
    }
    function test_highContrastNoteUsesTheNewText() {
        driver.setHighContrast(true, false);
        const panel = openSettings(localShellComponent);
        mouseClick(findChild(panel, "preferences-appearance"));
        tryCompare(panel, "section", 2);
        const note = findChild(panel, "preferences-high-contrast-note");
        verify(note instanceof AuroraNotice, "the note is the Aurora notice");
        tryVerify(() => note.visible);
        compare(note.tone, AuroraNotice.Info);
        compare(note.Accessible.name, "O alto contraste do Windows está ligado. O tema escolhido volta quando você desligá-lo.");
        compare(note.Accessible.id, "preferences-high-contrast-note");
        compare(findChild(note, "notice-text").text, "O alto contraste do Windows está ligado. O tema escolhido volta quando você desligá-lo.");
        verify(!note.primaryButton.visible && !note.moreButton.visible, "the note has no actions");
        verify(inside(note, findChild(panel, "preferences-section")));
        const theme = findChild(panel, "theme-mode");
        verify(waitForPolish(shell));
        verify(note.mapToItem(null, 0, 0).y + note.height <= theme.mapToItem(null, 0, 0).y, "the note sits at the top of the card");
        verifyInsideWindow(note);
        driver.setHighContrast(false, false);
        tryVerify(() => !note.visible, 5000, "without high contrast, the note goes away");
    }
    // The Aurora page with the fixture's folder journey (tst_preferences): the path in plain text and the picker that gives the focus back.
    function test_downloadFolderPickerReturnsFocus() {
        const panel = openSettings(localShellComponent);
        const contract = panel.contract;
        const tab = findChild(panel, "preferences-downloads");
        verify(tab && !tab.visible, "no downloads tab without downloads");

        const downloads = createTemporaryObject(downloadsComponent, testCase);
        downloads.downloadDirectory = Qt.resolvedUrl(".");
        shell.downloads = downloads;
        tryCompare(tab, "visible", true);
        compare(tab.iconName, "download");
        compare(tab.text, "Downloads");
        mouseClick(tab);
        tryCompare(panel, "section", 3);
        const folder = findChild(panel, "preferences-download-directory");
        const button = findChild(panel, "preferences-change-download-directory");
        const feedback = findChild(panel, "preferences-download-directory-feedback");
        const picker = findChild(shell, "preferences-download-directory-picker");
        verify(folder && feedback && picker);
        tryVerify(() => button.visible);
        verify(inside(folder, findChild(panel, "preferences-section")));

        const row = findChild(panel, "preferences-row-download-directory");
        verify(row && row.visible);
        compare(row.label, "Pasta padrão de downloads");
        compare(findChild(row, "settings-row-label").text, "Pasta padrão de downloads");
        verify(row.stackedLayout, "the folder row is always stacked");
        verify(inside(folder, row) && inside(button, row) && inside(feedback, row));

        // The path: plain text in the caption size, on the canvas, cut in the middle, whole in the accessible name.
        compare(folder.text, "C:/Audio/Downloads");
        compare(folder.textFormat, Text.PlainText);
        compare(folder.Accessible.name, "C:/Audio/Downloads");
        compare(folder.Accessible.role, Accessible.StaticText);
        compare(folder.font.family, contract.bodyFontFamily);
        compare(folder.font.pixelSize, contract.typeCaption);
        compare(folder.elide, Text.ElideMiddle);
        const well = findChild(panel, "preferences-download-directory-well");
        verify(well && inside(folder, well));
        compare(well.height, 36);
        compare(well.radius, contract.radiusControl);
        verify(Qt.colorEqual(well.color, contract.canvasColor), String(well.color));
        const longPath = "C:/Users/Ouvinte/Documents/" + "Musica/Downloads/Colecoes/Gravacoes ao vivo/Edicoes especiais/".repeat(4) + "<b>Novembro</b>";
        downloads.downloadDirectoryText = longPath;
        tryCompare(folder, "text", longPath);
        compare(folder.Accessible.name, longPath, "the accessible name keeps the whole path");
        verify(folder.implicitWidth > folder.width, "the long path is wider than its well");
        tryVerify(() => folder.truncated, 5000, "a long path is cut in the middle");
        verify(folder.width <= well.width + 0.5);
        downloads.downloadDirectoryText = "C:/Audio/Downloads";

        verify(button instanceof AuroraButton, "the change folder button is an Aurora button");
        compare(button.kind, AuroraButton.Tonal);
        compare(button.iconName, "folder-open");
        compare(button.text, "Alterar pasta…");
        verifyControl(button, "Alterar pasta…");
        downloads.downloadDirectoryPending = true;
        tryCompare(button, "enabled", false);
        downloads.downloadDirectoryPending = false;
        tryCompare(button, "enabled", true);

        // Cancelling writes nothing and gives the focus back to the button.
        button.forceActiveFocus(Qt.TabFocusReason);
        verify(!panel.blockingUiOpen);
        keyClick(Qt.Key_Return);
        tryCompare(picker, "visible", true);
        verify(panel.blockingUiOpen, "the open picker blocks the page");
        tryVerify(() => !button.activeFocus, 5000, "the open picker holds the focus");
        picker.reject();
        tryCompare(picker, "visible", false);
        compare(downloads.folderChanges, 0);
        tryCompare(button, "activeFocus", true);
        verify(!panel.blockingUiOpen);

        // Accepting writes the chosen folder; the status shows below and the focus comes back.
        keyClick(Qt.Key_Return);
        tryCompare(picker, "visible", true);
        tryVerify(() => !button.activeFocus, 5000, "the open picker holds the focus");
        const selected = Qt.resolvedUrl("..");
        picker.selectedFolder = selected;
        compare(picker.selectedFolder.toString(), selected.toString());
        picker.accept();
        tryCompare(picker, "visible", false);
        compare(downloads.folderChanges, 1);
        compare(downloads.requestedDirectory.toString(), selected.toString());
        downloads.downloadDirectoryText = "D:/Música/MP3";
        downloads.downloadDirectoryStatus = "Pasta atualizada.";
        tryCompare(folder, "text", "D:/Música/MP3");
        tryCompare(feedback, "text", "Pasta atualizada.");
        verify(feedback.visible);
        compare(feedback.Accessible.name, "Pasta atualizada.");
        compare(feedback.font.pixelSize, contract.typeCaption);
        tryCompare(button, "activeFocus", true);
        // The focus comes back by Qt.callLater; once it has, the section is one Tab stop: the button, after the tabs.
        flushCallLater();
        verifyPageCycle(panel, [findChild(panel, "preferences-general"), findChild(panel, "preferences-playback"), findChild(panel, "preferences-appearance"), tab, button]);

        // New downloads under an open picker close it, and a late accept writes nothing.
        button.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(picker, "visible", true);
        shell.downloads = createTemporaryObject(downloadsComponent, testCase);
        tryCompare(picker, "visible", false);
        picker.accepted();
        compare(downloads.folderChanges, 1);
        compare(shell.downloads.folderChanges, 0);
    }
    // In high contrast the canvas and the card are the same color: the folder well keeps a 2 px outline that stands out from the card.
    function test_downloadFolderWellKeepsItsOutlineInHighContrast() {
        driver.setHighContrast(true, false);
        const panel = openSettings(fullShellComponent);
        const contract = panel.contract;
        tryCompare(contract, "highContrast", true);
        chooseTabByKeyboard(panel, "preferences-downloads", 3);
        const well = findChild(panel, "preferences-download-directory-well");
        verify(well);
        tryVerify(() => well.visible);
        compare(well.border.width, 2);
        verify(Qt.colorEqual(well.border.color, contract.textPrimaryColor), String(well.border.color));
        const outline = luminance(well.border.color);
        const card = luminance(Qt.color(contract.surfaceColor));
        const ratio = (Math.max(outline, card) + 0.05) / (Math.min(outline, card) + 0.05);
        verify(ratio >= 3, "the outline contrasts 3:1 with the card, got " + ratio);
        driver.setHighContrast(false, false);
        tryCompare(well.border, "width", 0);
    }
    // Side by side, the audio output keeps the right edge of the row even when the refusal below it is wider.
    function test_audioOutputStaysRightAlignedWithAWideFeedback() {
        const panel = openPlayback();
        verify(driver.setLocalAudioOutputs(["first", "second"], ["Saída A", "Saída B"]));
        const choice = findChild(panel, "audio-output-device");
        tryCompare(choice, "count", 3);
        const row = findChild(panel, "preferences-row-audio-output-device");
        verify(!row.stackedLayout, "the row is side by side in the wide window");
        verify(waitForPolish(shell));
        const rightEdge = () => choice.mapToItem(row, 0, 0).x + choice.width;
        compare(rightEdge(), row.width);
        driver.rejectNextLocalAudioOutputSelection();
        selectChoice(choice, 1, 0);
        const error = findChild(panel, "audio-output-device-error");
        tryVerify(() => error.visible);
        verify(error.width > choice.width, "the refusal is wider than the choice: " + error.width + " > " + choice.width);
        verify(waitForPolish(shell));
        tryVerify(() => Math.abs(rightEdge() - row.width) < 0.5, 5000, "the choice keeps the right edge of the row: " + rightEdge() + " of " + row.width);
    }
    // The fixture keeps the room offset field of today, with the one signed format of the room.
    function test_fixtureRoomOutputOffsetShowsTheSignedFormat() {
        const panel = openSettings(fixtureShellComponent);
        mouseClick(findChild(panel, "preferences-playback"));
        tryCompare(panel, "section", 1);
        const field = findChild(panel, "room-output-offset");
        verify(field && field.visible);
        verify(!(field instanceof AuroraStepper), "the fixture keeps its own field");
        const cases = [
            {
                value: 490,
                text: "+490 ms"
            },
            {
                value: 0,
                text: "0 ms"
            },
            {
                value: -10,
                text: "−10 ms"
            }
        ];
        for (const entry of cases) {
            verify(fixturePresenter.setRoomOutputOffsetMs(entry.value) || fixturePresenter.roomOutputOffsetMs === entry.value);
            tryCompare(field, "value", entry.value);
            compare(field.displayText, entry.text);
            compare(field.contentItem.text, entry.text);
        }
    }

    // Every flickable shown under this item: the page and the lists it holds.
    function scrollers(item, found) {
        if (!item.visible)
            return found;
        if (item.flickableDirection !== undefined && item.contentY !== undefined)
            found.push(item);
        const items = item.children || [];
        for (let index = 0; index < items.length; ++index)
            scrollers(items[index], found);
        return found;
    }
    // Nothing scrolls, and each bar is at rest, not fading in or out.
    function scrollBarsSettled(): bool {
        for (const view of scrollers(shell.contentItem, [])) {
            if (view.moving)
                return false;
            const bar = view.ScrollBar.vertical;
            if (bar && bar.contentItem && bar.contentItem.opacity !== 0 && bar.contentItem.opacity !== 1)
                return false;
        }
        return true;
    }
    // Captures of the Settings (slice 11): General without a tray, with the reason in view, and Playback with two
    // outputs and the room offset at +20 ms; in high contrast, General and the Downloads folder. They are evidence for
    // visual review; no scene plays sound.
    function test_settingsCaptures_data() {
        const rows = [];
        for (const scene of ["geral", "reproducao"]) {
            for (const size of [[1440, 900], [720, 520]]) {
                for (const dark of [false, true]) {
                    rows.push({
                        tag: scene + "-" + size[0] + "-" + (dark ? "dark" : "light"),
                        scene: scene,
                        width: size[0],
                        height: size[1],
                        dark: dark,
                        highContrast: false
                    });
                }
            }
        }
        for (const scene of ["geral", "downloads"]) {
            rows.push({
                tag: scene + "-1440-hc",
                scene: scene,
                width: 1440,
                height: 900,
                dark: false,
                highContrast: true
            });
        }
        return rows;
    }
    function test_settingsCaptures(data) {
        const state = localPresenter.playbackState;
        const plays = driver.localPlayCount();
        driver.resetLocalScenario();
        driver.setTrayAvailable(false);
        driver.refreshLocalPlatformAvailability();
        if (data.scene === "reproducao") {
            verify(driver.setLocalAudioOutputs(["first", "second"], ["Saída A", "Saída B"]));
            verify(localPresenter.setRoomOutputOffsetMs(20) || localPresenter.roomOutputOffsetMs === 20);
        }
        const downloads = createTemporaryObject(downloadsComponent, testCase);
        downloads.downloadDirectoryText = "C:/Users/Bia/Música/Downloads do RC Music";
        shell = createTemporaryObject(productFullShellComponent, null);
        verify(shell);
        shell.downloads = downloads;
        shell.width = data.width;
        shell.height = data.height;
        shell.requestActivate();
        tryCompare(shell, "active", true);
        verify(localPresenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme) || localPresenter.themePreference === (data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme));
        driver.setHighContrast(data.highContrast, false);
        tryCompare(shell.uiContract, "highContrast", data.highContrast);
        if (!data.highContrast)
            tryCompare(shell.uiContract, "darkTheme", data.dark);
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        mouseClick(findChild(shell, "preferences"));
        const panel = findChild(shell, "preferences-panel");
        verify(panel);
        tryCompare(panel, "opened", true);
        tryCompare(panel, "compact", data.width === 720);
        if (data.scene === "geral") {
            const startMinimized = findChild(panel, "start-minimized");
            tryVerify(() => startMinimized.visible);
            verify(!startMinimized.enabled, "without a tray, start minimized is off");
            verify(findChild(findChild(panel, "preferences-row-start-minimized"), "settings-row-description").visible, "the reason is in view");
            verify(findChild(panel, "preferences-memory-note").visible);
        } else if (data.scene === "reproducao") {
            chooseTabByKeyboard(panel, "preferences-playback", 1);
            const choice = findChild(panel, "audio-output-device");
            tryVerify(() => choice.visible && choice.count === 3);
            const offset = findChild(panel, "room-output-offset");
            tryCompare(offset, "displayText", "+20 ms");
            // At 720×520 the offset is below the fold: the focus brings it into view.
            if (data.width === 720)
                verifyFocusedInView(panel, offset);
        } else {
            chooseTabByKeyboard(panel, "preferences-downloads", 3);
            const folder = findChild(panel, "preferences-download-directory");
            tryVerify(() => folder.visible);
            compare(folder.text, "C:/Users/Bia/Música/Downloads do RC Music");
        }
        tryVerify(scrollBarsSettled, 2000, "the scroll bars stopped fading");
        verify(waitForPolish(shell));
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, data.width);
        compare(image.height, data.height);
        const variant = data.highContrast ? "hc" : (data.dark ? "dark" : "light");
        const artifact = driver.artifactPath("aurora-configuracoes-" + data.scene + "-" + data.width + "-" + variant + ".png");
        if (artifact.length > 0)
            image.save(artifact);
        compare(driver.localPlayCount(), plays, "the captures never ask the player to play");
        compare(localPresenter.playbackState, state, "the captures never start or stop the audio");
    }
}
