import QtQuick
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
    property var shell
    property int savedClosePreference: PlayerPresenter.MinimizeToTray
    property bool savedRestoreLastSession: true
    property int savedSkipBackwardSeconds: 10
    property int savedSkipForwardSeconds: 10
    property int savedQueueEndPreference: PlayerPresenter.StopKeepSelection
    property int savedRoomOutputOffsetMs: 0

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
    QtObject {
        id: fakeDownloads
        property url downloadDirectory: "file:///C:/Audio/Downloads"
        property string downloadDirectoryText: "C:/Audio/Downloads"
        property string downloadDirectoryStatus: ""
        property bool downloadDirectoryPending: false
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
            return true;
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
            downloads: fakeDownloads
        }
    }
    Component {
        id: fixtureShellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testPlayerPresenter // qmllint disable unqualified
        }
    }

    function init() {
        savedClosePreference = localPresenter.closePreference;
        savedRestoreLastSession = localPresenter.restoreLastSession;
        savedSkipBackwardSeconds = localPresenter.skipBackwardSeconds;
        savedSkipForwardSeconds = localPresenter.skipForwardSeconds;
        savedQueueEndPreference = localPresenter.queueEndPreference;
        savedRoomOutputOffsetMs = localPresenter.roomOutputOffsetMs;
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
        const viewport = findChild(panel, "page-viewport");
        const focusables = [findChild(panel, "preferences-general"), findChild(panel, "preferences-playback"), findChild(panel, "preferences-appearance"), findChild(closeBehavior, "close-behavior-0"), findChild(panel, "restore-session"), findChild(panel, "start-minimized"), findChild(panel, "open-default-apps-settings")];
        for (const item of focusables) {
            verify(item.enabled, item.objectName);
            item.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(item, "activeFocus", true);
            verify(waitForPolish(shell));
            tryVerify(() => {
                const point = item.mapToItem(viewport, 0, 0);
                return point.x - ringBleed >= -0.5 && point.y - ringBleed >= -0.5 && point.x + item.width + ringBleed <= viewport.width + 0.5 && point.y + item.height + ringBleed <= viewport.height + 0.5;
            }, 5000, item.objectName + " and its focus ring are inside the page viewport");
            verifyInsideWindow(item);
        }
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
        driver.setLocalAudioOutputs([], []);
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
}
