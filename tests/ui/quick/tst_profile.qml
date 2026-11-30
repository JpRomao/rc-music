import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "ListenerProfile"
    when: windowShown
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    readonly property PlayerPresenter localPresenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property ShellUiContract productContract: testProductUiContract // qmllint disable unqualified
    readonly property string invalidNickname: "Use de 1 a 32 caracteres, sem espaços repetidos nem caracteres especiais."
    // The frozen fixture keeps the texts of the M0 shell.
    readonly property string unavailableProfile: "Não foi possível ler o seu perfil, ou ele foi criado por uma versão mais nova do RC Music. Ele não será alterado até você fechar o RC Music."
    readonly property string setupMessage: "Escolha um apelido e um avatar. Eles aparecem para quem ouvir música junto com você. Dá para mudar depois em Configurações > Perfil."
    readonly property string legacySetupMessage: "Escolha um apelido e um avatar. Eles aparecem para quem ouvir música junto com você. Dá para mudar depois em Configurações."
    readonly property string legacyInvalidNickname: "O apelido precisa ter de 1 a 32 caracteres, numa linha só, sem espaços repetidos nem caracteres especiais."
    readonly property string legacyUnavailable: "O perfil não pode ser lido ou foi criado por uma versão mais recente do RC Music. Ele não será alterado nesta execução."
    property var shell

    QtObject {
        id: fakeProfile
        property bool needsSetup: true
        property bool available: true
        property string nickname: ""
        property int avatarIndex: 7
        readonly property int avatarCount: 20
        readonly property url avatarSource: avatarIndex >= 0 ? "qrc:/rc_music/avatars/avatar-" + String(avatarIndex + 1).padStart(2, "0") + ".svg" : ""
        property bool saveResult: true
        property var nicknames: []
        property var customAvatars: []
        function trimmed(text) {
            return text.replace(/^ +| +$/g, "");
        }
        function acceptsNickname(text) {
            const value = trimmed(text);
            return value.length > 0 && value.length <= 32 && !/ {2}|[\t\n]/.test(value);
        }
        function setNickname(text) {
            nicknames = nicknames.concat([text]);
            if (!saveResult || !acceptsNickname(text))
                return false;
            nickname = trimmed(text);
            needsSetup = false;
            return true;
        }
        function chooseBundledAvatar(index) {
            if (index < 0 || index >= avatarCount)
                return false;
            avatarIndex = index;
            return true;
        }
        function chooseCustomAvatar(file) {
            customAvatars = customAvatars.concat([file]);
            return false;
        }
    }

    Component {
        id: shellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testCase.localPresenter
            profile: fakeProfile
        }
    }
    Component {
        id: productShellComponent
        Main {
            uiContract: testCase.productContract
            presenter: testCase.localPresenter
            profile: fakeProfile
        }
    }
    Component {
        id: fixtureShellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testPlayerPresenter // qmllint disable unqualified
            profile: fakeProfile
        }
    }
    Component {
        id: shellWithoutProfileComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testCase.localPresenter
        }
    }

    function init() {
        fakeProfile.needsSetup = true;
        fakeProfile.available = true;
        fakeProfile.nickname = "";
        fakeProfile.avatarIndex = 7;
        fakeProfile.saveResult = true;
        fakeProfile.nicknames = [];
        fakeProfile.customAvatars = [];
    }
    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        localPresenter.setThemePreference(PlayerPresenter.SystemTheme);
        driver.setHighContrast(false, false);
        wait(0);
    }
    function createShell(component, width, height) {
        shell = createTemporaryObject(component || shellComponent, null);
        verify(shell);
        shell.width = width === undefined ? 900 : width;
        shell.height = height === undefined ? 640 : height;
        shell.requestActivate();
        tryVerify(() => testCase.shell.active);
        return shell;
    }
    function setupDialog() {
        return findChild(shell, "profile-setup-dialog");
    }
    function waitForSetup() {
        const dialog = setupDialog();
        verify(dialog);
        tryVerify(() => dialog.opened);
        const field = findChild(shell, "profile-nickname");
        tryVerify(() => field.activeFocus);
        return dialog;
    }
    function typeText(text) {
        for (let index = 0; index < text.length; ++index)
            keyClick(text[index]);
    }

    function test_dialogAppearsWithoutProfileAndContinueStartsDisabled() {
        createShell();
        waitForSetup();
        const field = findChild(shell, "profile-nickname");
        const continueButton = findChild(shell, "profile-continue");
        compare(field.text, "");
        verify(!continueButton.enabled);
        verify(!findChild(shell, "profile-nickname-error").visible);
        const current = findChild(shell, "profile-current-avatar");
        compare(String(current.source), "qrc:/rc_music/avatars/avatar-08.svg");
    }
    function test_dialogStaysOpenOnEscape() {
        createShell();
        const dialog = waitForSetup();
        keyClick(Qt.Key_Escape);
        wait(50);
        verify(dialog.opened);
    }
    function test_invalidNicknameExplainsWhyAndValidOneContinues() {
        createShell();
        const dialog = waitForSetup();
        const continueButton = findChild(shell, "profile-continue");
        const error = findChild(shell, "profile-nickname-error");
        typeText("Ana  Bia");
        verify(!continueButton.enabled);
        verify(error.visible);
        compare(error.text, invalidNickname);
        keyClick(Qt.Key_A, Qt.ControlModifier);
        typeText("Ana");
        verify(continueButton.enabled);
        verify(!error.visible);
        mouseClick(continueButton);
        compare(fakeProfile.nicknames, ["Ana"]);
        tryVerify(() => !dialog.visible);
    }
    function test_failedSaveKeepsTheDialogWithAMessage() {
        fakeProfile.saveResult = false;
        createShell();
        const dialog = waitForSetup();
        typeText("Ana");
        keyClick(Qt.Key_Return);
        compare(fakeProfile.nicknames, ["Ana"]);
        verify(dialog.opened);
        verify(findChild(shell, "profile-nickname-error").visible);
    }
    function test_tabWalksFieldAvatarGridAndContinue() {
        createShell();
        waitForSetup();
        const field = findChild(shell, "profile-nickname");
        const picker = findChild(shell, "profile-avatar-picker");
        const continueButton = findChild(shell, "profile-continue");
        typeText("Ana");
        keyClick(Qt.Key_Tab);
        tryVerify(() => picker.activeFocus);
        keyClick(Qt.Key_Tab);
        tryVerify(() => continueButton.activeFocus);
        keyClick(Qt.Key_Tab);
        tryVerify(() => field.activeFocus);
        keyClick(Qt.Key_Backtab);
        tryVerify(() => continueButton.activeFocus);
        keyClick(Qt.Key_Backtab);
        tryVerify(() => picker.activeFocus);
    }
    function test_choosingAnAvatarFromTheGridChangesTheIndex() {
        createShell();
        waitForSetup();
        const picker = findChild(shell, "profile-avatar-picker");
        tryVerify(() => picker.itemAtIndex(3) !== null);
        compare(picker.itemAtIndex(3).objectName, "avatar-option-3");
        mouseClick(picker.itemAtIndex(3));
        compare(fakeProfile.avatarIndex, 3);
        verify(picker.activeFocus);
        keyClick(Qt.Key_Right);
        compare(fakeProfile.avatarIndex, 3);
        keyClick(Qt.Key_Space);
        compare(fakeProfile.avatarIndex, 4);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Return);
        compare(fakeProfile.avatarIndex, 14);
        compare(String(findChild(shell, "profile-current-avatar").source), "qrc:/rc_music/avatars/avatar-15.svg");
    }
    function test_noDialogWhenTheProfileExistsOrIsAbsent() {
        fakeProfile.needsSetup = false;
        fakeProfile.nickname = "Bia";
        createShell();
        wait(50);
        verify(!setupDialog() || !setupDialog().visible);
        shell.destroy();
        shell = null;
        wait(0);
        createShell(shellWithoutProfileComponent);
        wait(50);
        verify(!setupDialog() || !setupDialog().visible);
    }
    function test_settingsProfileSectionChangesNicknameAndAvatar() {
        fakeProfile.needsSetup = false;
        fakeProfile.nickname = "Bia";
        createShell();
        shell.openPreferences();
        const tab = findChild(shell, "preferences-profile");
        tryVerify(() => tab && tab.visible);
        mouseClick(tab);
        const field = findChild(shell, "preferences-profile-nickname");
        tryVerify(() => field.visible);
        compare(field.text, "Bia");
        const save = findChild(shell, "preferences-profile-save");
        verify(!save.enabled);
        field.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_A, Qt.ControlModifier);
        typeText("Bia Lima");
        verify(save.enabled);
        mouseClick(save);
        compare(fakeProfile.nicknames, ["Bia Lima"]);
        compare(fakeProfile.nickname, "Bia Lima");
        const picker = findChild(shell, "preferences-profile-avatar-picker");
        tryVerify(() => picker.visible && picker.itemAtIndex(12) !== null);
        compare(picker.itemAtIndex(12).objectName, "preferences-avatar-option-12");
        mouseClick(picker.itemAtIndex(12));
        compare(fakeProfile.avatarIndex, 12);
        verify(findChild(shell, "preferences-profile-custom-avatar").visible);
    }
    function test_settingsShowsAnUnavailableProfileWithoutEditing() {
        fakeProfile.needsSetup = false;
        fakeProfile.available = false;
        fakeProfile.avatarIndex = -1;
        createShell();
        wait(50);
        verify(!setupDialog() || !setupDialog().visible);
        shell.openPreferences();
        const tab = findChild(shell, "preferences-profile");
        tryVerify(() => tab && tab.visible);
        mouseClick(tab);
        const notice = findChild(shell, "preferences-profile-unavailable");
        tryVerify(() => notice.visible);
        verify(!findChild(shell, "preferences-profile-nickname").visible);
        verify(notice instanceof AuroraNotice, "the unavailable profile is an Aurora notice");
        compare(notice.tone, AuroraNotice.Warning);
        compare(findChild(notice, "notice-text").text, unavailableProfile);
        compare(notice.Accessible.name, unavailableProfile);
        compare(notice.Accessible.id, "preferences-profile-unavailable");
        verify(!notice.primaryButton.visible && !notice.moreButton.visible, "the notice has no actions");
        for (const name of ["preferences-profile-avatar", "preferences-profile-name", "preferences-profile-save", "preferences-profile-avatar-picker", "preferences-profile-custom-avatar"])
            verify(!findChild(shell, name).visible, name + " is hidden while the profile cannot be edited");
    }

    function readyProfile(nickname) {
        fakeProfile.needsSetup = false;
        fakeProfile.nickname = nickname === undefined ? "Bia" : nickname;
    }
    function test_sidebarProfileChipOpensProfileSettings() {
        readyProfile();
        createShell();
        const chip = findChild(shell, "profile-chip");
        verify(chip && chip.visible);
        const preferencesButton = findChild(shell, "preferences");
        verify(chip.mapToItem(null, 0, 0).y > preferencesButton.mapToItem(null, 0, 0).y);
        compare(findChild(shell, "profile-chip-nickname").text, "Bia");
        compare(findChild(shell, "profile-chip-caption").text, "Seu perfil");
        compare(String(findChild(shell, "profile-chip-avatar").source), String(fakeProfile.avatarSource));
        const panel = findChild(shell, "preferences-panel");
        mouseClick(chip);
        tryVerify(() => panel.visible);
        compare(panel.section, panel.profileSection);
        tryVerify(() => findChild(shell, "preferences-profile-nickname").visible);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !panel.visible);
        tryVerify(() => chip.activeFocus);
        keyClick(Qt.Key_Return);
        tryVerify(() => panel.visible);
        compare(panel.section, panel.profileSection);
        tryVerify(() => findChild(shell, "preferences-profile-nickname").visible);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !panel.visible);
        tryVerify(() => chip.activeFocus);
    }
    function test_chipChangesSectionWhenSettingsIsAlreadyOpen() {
        readyProfile();
        createShell();
        const panel = findChild(shell, "preferences-panel");
        shell.openPreferences();
        tryVerify(() => panel.visible);
        compare(panel.section, 0);
        mouseClick(findChild(shell, "profile-chip"));
        compare(panel.section, panel.profileSection);
        verify(panel.visible);
        tryVerify(() => findChild(shell, "preferences-profile-nickname").visible);
        // A later plain opening still starts on the first section.
        shell.openPreferences();
        panel.close();
        shell.openPreferences();
        tryVerify(() => panel.visible);
        compare(panel.section, 0);
    }
    // Settings opened from its own button, then moved to Profile by the chip: Esc returns to the chip.
    function test_escapeAfterTheChipChangedTheSectionReturnsToTheChip() {
        readyProfile();
        createShell();
        const panel = findChild(shell, "preferences-panel");
        const chip = findChild(shell, "profile-chip");
        findChild(shell, "preferences").Accessible.pressAction();
        tryVerify(() => panel.visible);
        compare(panel.section, 0);
        mouseClick(chip);
        compare(panel.section, panel.profileSection);
        tryVerify(() => findChild(shell, "preferences-profile-nickname").visible);
        tryVerify(() => shell.activeFocusItem && !chip.activeFocus);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !panel.visible);
        tryVerify(() => chip.activeFocus);
        verify(!findChild(shell, "preferences").activeFocus);
    }
    function test_profileChipIsAvatarOnlyWhenCompact() {
        readyProfile();
        createShell();
        shell.width = 720;
        shell.height = 520;
        verify(waitForPolish(shell));
        const chip = findChild(shell, "profile-chip");
        verify(chip.visible);
        verify(!findChild(shell, "profile-chip-nickname").visible);
        verify(!findChild(shell, "profile-chip-caption").visible);
        verify(findChild(shell, "profile-chip-avatar").visible);
        compare(chip.Accessible.name, "Abrir seu perfil");
        compare(chip.Accessible.description, "Bia");
        compare(chip.toolTipText, "Abrir seu perfil");
        verify(chip.width >= 40 && chip.height >= 40);
    }
    function test_profileChipHandlesMissingProfileAndEmptyNickname() {
        createShell(shellWithoutProfileComponent);
        verify(!findChild(shell, "profile-chip").visible);
        shell.destroy();
        shell = null;
        wait(0);
        fakeProfile.needsSetup = false;
        fakeProfile.available = false;
        createShell();
        verify(!findChild(shell, "profile-chip").visible);
        fakeProfile.available = true;
        tryVerify(() => findChild(shell, "profile-chip").visible);
        compare(findChild(shell, "profile-chip").Accessible.description, "");
        verify(!findChild(shell, "profile-chip-nickname").visible);
        compare(findChild(shell, "profile-chip-caption").text, "Seu perfil");
        fakeProfile.avatarIndex = -1;
        tryVerify(() => findChild(shell, "profile-chip-avatar").showsFallback);
        verify(findChild(findChild(shell, "profile-chip-avatar"), "avatar-fallback").visible);
    }
    function luminance(color) {
        function linear(value) {
            return value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4);
        }
        return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b);
    }
    function verifyContrast(foreground, background, context) {
        const first = luminance(foreground);
        const second = luminance(background);
        const ratio = (Math.max(first, second) + 0.05) / (Math.min(first, second) + 0.05);
        verify(ratio >= 4.5, context + ": " + ratio);
    }
    function test_profileChipContrast_data() {
        return [
            {
                tag: "light",
                dark: false
            },
            {
                tag: "dark",
                dark: true
            }
        ];
    }
    function test_profileChipContrast(data) {
        readyProfile();
        localPresenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme);
        createShell(productShellComponent);
        tryCompare(productContract, "darkTheme", data.dark);
        const chip = findChild(shell, "profile-chip");
        const nickname = findChild(shell, "profile-chip-nickname");
        const caption = findChild(shell, "profile-chip-caption");
        const navigation = findChild(shell, "side-navigation");
        verify(chip.visible);
        verifyContrast(nickname.color, navigation.color, "nickname on navigation");
        verifyContrast(caption.color, navigation.color, "caption on navigation");
        mouseMove(chip, chip.width / 2, chip.height / 2);
        tryVerify(() => chip.hovered);
        verifyContrast(nickname.color, Qt.color(productContract.hoverColor), "nickname on hover");
        verifyContrast(caption.color, Qt.color(productContract.hoverColor), "caption on hover");
        compare(caption.color, Qt.color(productContract.textPrimaryColor));
    }

    function inside(item, ancestor) {
        while (item) {
            if (item === ancestor)
                return true;
            item = item.parent;
        }
        return false;
    }
    function topOf(item) {
        return item.mapToItem(null, 0, 0).y;
    }
    function leftOf(item) {
        return item.mapToItem(null, 0, 0).x;
    }
    function verifyInsideWindow(item) {
        const point = item.mapToItem(shell.contentItem, 0, 0);
        verify(point.x >= -0.5 && point.y >= -0.5, item.objectName + " starts inside the window");
        verify(point.x + item.width <= shell.width + 0.5, item.objectName + " ends inside the window horizontally");
        verify(point.y + item.height <= shell.height + 0.5, item.objectName + " ends inside the window vertically");
    }
    // The Settings page on the Profile section of a ready profile ("Bia", avatar 8).
    function openProfileSettings(width, height) {
        readyProfile();
        createShell(shellComponent, width, height);
        shell.openPreferences();
        const panel = findChild(shell, "preferences-panel");
        tryVerify(() => panel.opened);
        const tab = findChild(shell, "preferences-profile");
        tryVerify(() => tab && tab.visible);
        mouseClick(tab);
        tryCompare(panel, "section", panel.profileSection);
        tryVerify(() => findChild(panel, "preferences-profile-nickname").visible);
        verify(waitForPolish(shell));
        return panel;
    }
    // The round avatar drawn inside an option of the grid.
    function optionAvatar(option) {
        return findChild(option, "avatar-option-avatar");
    }
    function avatarFile(index) {
        return "qrc:/rc_music/avatars/avatar-" + String(index + 1).padStart(2, "0") + ".svg";
    }

    function test_settingsProfileShowsTheAvatarAndNameOnTop() {
        const panel = openProfileSettings();
        const contract = panel.contract;
        const section = findChild(panel, "preferences-section");
        const avatar = findChild(panel, "preferences-profile-avatar");
        verify(avatar instanceof AuroraAvatar, "the profile avatar is the round Aurora avatar");
        verify(avatar.visible);
        compare(avatar.size, 64);
        compare(avatar.width, 64);
        compare(avatar.height, 64);
        compare(String(avatar.source), String(fakeProfile.avatarSource));
        verify(Qt.colorEqual(avatar.backgroundColor, contract.surfaceColor), "the corners take the color of the card: " + avatar.backgroundColor);
        verify(!avatar.selected, "the big avatar has no selection ring");
        const name = findChild(panel, "preferences-profile-name");
        verify(name && name.visible);
        compare(name.text, "Bia");
        compare(name.textFormat, Text.PlainText);
        compare(name.font.family, contract.headingFontFamily);
        compare(name.font.pixelSize, 24);
        compare(name.elide, Text.ElideRight);
        compare(name.Accessible.name, "Bia");
        verify(inside(avatar, section) && inside(name, section));
        const field = findChild(panel, "preferences-profile-nickname");
        verify(leftOf(name) >= leftOf(avatar) + avatar.width, "the name sits right of the avatar");
        verify(topOf(name) < topOf(avatar) + avatar.height && topOf(name) + name.height > topOf(avatar), "the name is on the avatar's line");
        verify(topOf(avatar) + avatar.height <= topOf(field), "the avatar and the name are above the nickname");
        const nicknameRow = findChild(panel, "preferences-row-nickname");
        verify(nicknameRow && inside(field, nicknameRow));
        compare(findChild(nicknameRow, "settings-row-label").text, "Apelido");
        verify(nicknameRow.stackedLayout, "the nickname row is stacked");
        // The top follows the saved profile.
        fakeProfile.nickname = "Ana";
        tryCompare(name, "text", "Ana");
        fakeProfile.avatarIndex = 2;
        tryVerify(() => String(avatar.source) === avatarFile(2));
        // A long name is cut, not wrapped.
        fakeProfile.nickname = "Bia".repeat(10) + " " + "Lima".repeat(6);
        tryVerify(() => name.truncated, 5000, "a long name ends with an ellipsis");
        verify(leftOf(name) + name.width <= leftOf(section) + section.width + 0.5);
    }
    function test_savingTheNicknameShowsAndAnnouncesTheResult() {
        const panel = openProfileSettings();
        const field = findChild(panel, "preferences-profile-nickname");
        const save = findChild(panel, "preferences-profile-save");
        const feedback = findChild(panel, "preferences-profile-feedback");
        const error = findChild(panel, "preferences-profile-nickname-error");
        verify(save instanceof AuroraButton, "Save nickname is an Aurora button");
        compare(save.kind, AuroraButton.Tonal);
        compare(save.iconName, "check");
        compare(save.text, "Salvar apelido");
        compare(save.Accessible.name, "Salvar apelido");
        verify(feedback instanceof AuroraFeedback, "the result is the Aurora feedback");
        verify(error, "the nickname error has its own place");
        verify(!save.enabled, "nothing to save yet");
        verify(!feedback.visible && !error.visible);
        verify(topOf(save) < topOf(field) + field.height && leftOf(save) >= leftOf(field) + field.width, "Save sits beside the field");

        // Saving with the mouse shows the result, announces it once and keeps the focus on the button.
        field.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_A, Qt.ControlModifier);
        typeText("Bia Lima");
        verify(save.enabled);
        const before = driver.accessibleAnnouncementCount();
        mouseClick(save);
        compare(fakeProfile.nicknames, ["Bia Lima"]);
        tryVerify(() => feedback.visible);
        compare(feedback.tone, AuroraFeedback.Success);
        compare(feedback.text, "Apelido salvo.");
        compare(findChild(feedback, "feedback-text").text, "Apelido salvo.");
        compare(feedback.Accessible.name, "Apelido salvo.");
        compare(driver.accessibleAnnouncementCount(), before + 1);
        compare(driver.lastAccessibleAnnouncement(), "Apelido salvo.");
        compare(driver.lastAccessibleAnnouncementPoliteness(), Accessible.Polite);
        verify(!error.visible);
        compare(findChild(panel, "preferences-profile-name").text, "Bia Lima");
        verify(save.activeFocus, "a save by mouse keeps the focus on the button");
        verify(waitForPolish(shell));
        verify(topOf(feedback) >= topOf(save) + save.height, "the result is below the button: " + topOf(feedback) + " / " + (topOf(save) + save.height));
        // Kept on while it holds the focus, the button does not save the same nickname again; it turns off once the focus leaves.
        mouseClick(save);
        compare(fakeProfile.nicknames, ["Bia Lima"], "the same nickname is not saved again");
        compare(driver.accessibleAnnouncementCount(), before + 1);
        verify(feedback.visible);

        // Editing hides it; Enter saves again and keeps the focus on the field.
        field.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => !save.enabled, 5000, "with nothing to save, Save turns off once the focus leaves it");
        keyClick(Qt.Key_End);
        typeText("x");
        tryVerify(() => !feedback.visible, 5000, "editing hides the result");
        keyClick(Qt.Key_Return);
        compare(fakeProfile.nicknames, ["Bia Lima", "Bia Limax"]);
        tryVerify(() => feedback.visible);
        compare(driver.accessibleAnnouncementCount(), before + 2);
        verify(field.activeFocus, "Enter keeps the focus on the field");

        // A failed save shows its error under the field, not in the result, and announces no success.
        fakeProfile.saveResult = false;
        typeText("y");
        verify(!feedback.visible);
        keyClick(Qt.Key_Return);
        compare(fakeProfile.nicknames, ["Bia Lima", "Bia Limax", "Bia Limaxy"]);
        tryVerify(() => error.visible);
        compare(error.text, "Não foi possível salvar o perfil. Tente novamente.");
        verify(!feedback.visible, "the failure is not shown as the result");
        compare(driver.accessibleAnnouncementCount(), before + 2);
        compare(field.Accessible.description, "Não foi possível salvar o perfil. Tente novamente.");
        verify(waitForPolish(shell));
        verify(topOf(error) >= topOf(field) + field.height, "the error is under the field");
        verify(Math.abs(leftOf(error) - leftOf(field)) <= 4.5, "the error lines up with the field");
        verify(leftOf(error) + error.width <= leftOf(save) + 0.5, "the error stays under the field, left of the button");

        // An invalid draft shows its reason in the same place and turns Save off.
        fakeProfile.saveResult = true;
        keyClick(Qt.Key_A, Qt.ControlModifier);
        typeText("Ana  Bia");
        tryVerify(() => error.visible);
        compare(error.text, invalidNickname);
        verify(!save.enabled, "Save is off with an invalid nickname");
        verify(!feedback.visible);
        compare(field.Accessible.description, invalidNickname);
        keyClick(Qt.Key_Return);
        compare(fakeProfile.nicknames.length, 3, "Enter does not save an invalid nickname");
    }
    function test_avatarGridUsesRoundAvatarsWithRings() {
        const panel = openProfileSettings();
        const contract = panel.contract;
        const picker = findChild(panel, "preferences-profile-avatar-picker");
        tryVerify(() => picker.visible && picker.count === 20);
        verify(Qt.colorEqual(picker.avatarBackgroundColor, contract.surfaceColor), "the corners take the color of the card");
        for (let index = 0; index < 20; ++index) {
            tryVerify(() => picker.itemAtIndex(index) !== null);
            const option = picker.itemAtIndex(index);
            compare(option.objectName, "preferences-avatar-option-" + index);
            const avatar = optionAvatar(option);
            verify(avatar instanceof AuroraAvatar, "option " + index + " draws a round Aurora avatar");
            compare(avatar.size, picker.cellSize - 16);
            compare(String(avatar.source), avatarFile(index));
            verify(Qt.colorEqual(avatar.backgroundColor, picker.avatarBackgroundColor));
            compare(avatar.selected, index === 7, "only the chosen avatar is selected");
            const ring = findChild(avatar, "avatar-selection-ring");
            compare(ring.visible, index === 7);
            verify(Qt.colorEqual(ring.border.color, contract.accentColor));
            compare(option.Accessible.role, Accessible.RadioButton);
            compare(option.Accessible.name, "Avatar " + (index + 1));
            compare(option.Accessible.checked, index === 7);
            const focusRing = findChild(option, "focus-ring");
            verify(focusRing, "option " + index + " has a focus ring");
            verify(!focusRing.visible, "no focus ring without the focus");
        }
        compare(picker.itemAtIndex(12).Accessible.name, "Avatar 13");

        // The focused option shows a round focus ring, outside the chosen ring and inside its cell.
        picker.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => picker.activeFocus);
        compare(picker.currentIndex, 7);
        const focused = picker.itemAtIndex(7);
        const focusRing = findChild(focused, "focus-ring");
        tryVerify(() => focusRing.visible);
        verify(Qt.colorEqual(focusRing.border.color, contract.focusColor));
        compare(focusRing.border.width, contract.focusRingWidth);
        compare(focusRing.radius, focusRing.width / 2, "the focus ring is round");
        const ringPoint = focusRing.mapToItem(focused, 0, 0);
        verify(ringPoint.x >= -0.5 && ringPoint.y >= -0.5 && ringPoint.x + focusRing.width <= focused.width + 0.5 && ringPoint.y + focusRing.height <= focused.height + 0.5, "the focus ring stays inside its cell");
        const chosenRing = findChild(optionAvatar(focused), "avatar-selection-ring");
        const chosenPoint = chosenRing.mapToItem(focused, 0, 0);
        verify(ringPoint.x + focusRing.border.width <= chosenPoint.x + 0.5, "the focus ring is outside the chosen ring");
        verify(ringPoint.y + focusRing.border.width <= chosenPoint.y + 0.5, "the focus ring is outside the chosen ring vertically");

        // The arrows move the focus ring; Space chooses, and the ring of the choice follows.
        keyClick(Qt.Key_Right);
        tryVerify(() => findChild(picker.itemAtIndex(8), "focus-ring").visible);
        verify(!focusRing.visible);
        compare(fakeProfile.avatarIndex, 7);
        keyClick(Qt.Key_Space);
        compare(fakeProfile.avatarIndex, 8);
        tryVerify(() => optionAvatar(picker.itemAtIndex(8)).selected);
        verify(!optionAvatar(picker.itemAtIndex(7)).selected);
        verify(picker.itemAtIndex(8).Accessible.checked);
        verify(!picker.itemAtIndex(7).Accessible.checked);
        mouseClick(picker.itemAtIndex(12));
        compare(fakeProfile.avatarIndex, 12);
        tryVerify(() => optionAvatar(picker.itemAtIndex(12)).selected);
        tryVerify(() => findChild(picker.itemAtIndex(12), "focus-ring").visible);
    }
    function test_avatarGridFitsTheMinimumWindow_data() {
        return [
            {
                tag: "720x520",
                width: 720,
                height: 520
            },
            {
                tag: "1100x700",
                width: 1100,
                height: 700
            }
        ];
    }
    // The grid takes the columns that fit the card, at least 4 and at most 10, and every option can be seen.
    function test_avatarGridFitsTheMinimumWindow(data) {
        const panel = openProfileSettings(data.width, data.height);
        const section = findChild(panel, "preferences-section");
        const viewport = findChild(panel, "page-viewport");
        const picker = findChild(panel, "preferences-profile-avatar-picker");
        const row = findChild(panel, "preferences-row-avatar");
        verify(row && inside(picker, row));
        tryVerify(() => picker.visible && picker.count === 20);
        const columns = picker.columns;
        verify(columns >= 4 && columns <= 10, "columns: " + columns);
        verify(columns * picker.cellSize <= row.width + 0.5, columns + " columns fit the row of " + row.width);
        verify(columns === 10 || (columns + 1) * picker.cellSize > row.width, "as many columns as fit: " + columns + " in " + row.width);
        compare(picker.width, columns * picker.cellSize);
        compare(picker.height, Math.ceil(20 / columns) * picker.cellSize);
        const cardLeft = leftOf(section);
        verify(leftOf(picker) >= cardLeft - 0.5 && leftOf(picker) + picker.width <= cardLeft + section.width + 0.5, "the grid stays inside the card");
        verify(topOf(picker) + picker.height <= topOf(section) + section.height + 0.5, "the card holds the whole grid");
        // The arrows walk the whole grid; the page scrolls to each option in turn, with its focus ring.
        const ringBleed = 2 + panel.contract.focusRingWidth;
        picker.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => picker.activeFocus);
        for (let step = picker.currentIndex; step > 0; --step)
            keyClick(Qt.Key_Left);
        compare(picker.currentIndex, 0);
        for (let index = 0; index < 20; ++index) {
            if (index > 0)
                keyClick(Qt.Key_Right);
            compare(picker.currentIndex, index);
            const option = picker.itemAtIndex(index);
            tryVerify(() => findChild(option, "focus-ring").visible, 5000, "option " + index + " shows its focus ring");
            verify(waitForPolish(shell));
            tryVerify(() => {
                const point = option.mapToItem(viewport, 0, 0);
                return point.x >= -0.5 && point.y >= -0.5 && point.x + option.width <= viewport.width + 0.5 && point.y + option.height <= viewport.height + 0.5;
            }, 5000, "option " + index + " is inside the page viewport");
            const point = option.mapToItem(viewport, 0, 0);
            verify(point.y - ringBleed >= -0.5 && point.y + option.height + ringBleed <= viewport.height + 0.5, "option " + index + " keeps the reveal margin");
            verifyInsideWindow(option);
        }
        compare(fakeProfile.avatarIndex, 7, "walking the grid chooses nothing");
    }
    function test_customAvatarButtonAndFeedback() {
        const panel = openProfileSettings();
        const button = findChild(panel, "preferences-profile-custom-avatar");
        verify(button instanceof AuroraButton, "Use your own image is an Aurora button");
        compare(button.kind, AuroraButton.Tonal);
        compare(button.iconName, "image");
        verify(button.compact);
        compare(button.text, "Usar imagem própria…");
        compare(button.Accessible.name, "Usar imagem própria…");
        compare(findChild(button, "button-label").truncated, false);
        // Beside the "Avatar" name, above the grid.
        const row = findChild(panel, "preferences-row-avatar");
        verify(row && inside(button, row));
        compare(row.label, "Avatar");
        const label = findChild(row, "settings-row-label");
        compare(label.text, "Avatar");
        const picker = findChild(panel, "preferences-profile-avatar-picker");
        verify(leftOf(button) >= leftOf(label) + label.contentWidth, "the button is right of the name");
        verify(topOf(button) < topOf(label) + label.height && topOf(button) + button.height > topOf(label), "the button is on the name's line");
        verify(leftOf(button) + button.width <= leftOf(row) + row.width + 0.5);
        verify(topOf(button) + button.height <= topOf(picker), "the button is above the grid");
        // Tab: nickname, then the button (Save is off), then the grid, then out of the page.
        const field = findChild(panel, "preferences-profile-nickname");
        field.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(button, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(picker, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => !shell.isInside(shell.activeFocusItem, panel.contentItem), 5000, "the grid is the last stop of the page");
        keyClick(Qt.Key_Backtab);
        tryCompare(picker, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryCompare(button, "activeFocus", true);

        // A refused image shows the error below the grid and gives the focus back to the button.
        const imagePicker = findChild(shell, "preferences-avatar-image-picker");
        const feedback = findChild(panel, "preferences-profile-custom-avatar-feedback");
        verify(!feedback.visible);
        keyClick(Qt.Key_Return);
        tryCompare(imagePicker, "visible", true);
        verify(panel.blockingUiOpen);
        imagePicker.selectedFile = Qt.resolvedUrl("tst_profile.qml");
        imagePicker.accept();
        tryCompare(imagePicker, "visible", false);
        compare(fakeProfile.customAvatars.length, 1);
        tryVerify(() => feedback.visible);
        verify(feedback instanceof AuroraFeedback, "the refusal is the Aurora feedback");
        compare(feedback.tone, AuroraFeedback.Error);
        compare(feedback.text, "Não foi possível usar essa imagem. Escolha um PNG ou JPEG de até 2 MiB.");
        verify(waitForPolish(shell));
        verify(topOf(feedback) >= topOf(picker) + picker.height, "the refusal is below the grid: " + topOf(feedback) + " / " + (topOf(picker) + picker.height));
        tryCompare(button, "activeFocus", true);

        // With an image of its own, the note says how to go back to a bundled avatar.
        const note = findChild(panel, "preferences-profile-custom-avatar-note");
        verify(!note.visible);
        fakeProfile.avatarIndex = -1;
        tryVerify(() => note.visible);
        compare(note.text, "Você está usando uma imagem própria. Escolha um avatar abaixo para trocar.");
        compare(note.font.pixelSize, panel.contract.typeCaption);
        compare(note.font.family, panel.contract.bodyFontFamily);
        verify(inside(note, row));
        verify(waitForPolish(shell));
        verify(topOf(note) + note.height <= topOf(picker), "the note is above the grid");
        verify(!optionAvatar(picker.itemAtIndex(7)).selected, "no bundled avatar is chosen");
    }
    // The frozen fixture keeps the profile texts of the M0 shell, in the first use and in its Settings dialog.
    function test_fixtureKeepsTheProfileTextsOfToday() {
        createShell(fixtureShellComponent);
        waitForSetup();
        typeText("Ana  Bia");
        const setupError = findChild(shell, "profile-nickname-error");
        tryVerify(() => setupError.visible);
        compare(setupError.text, legacyInvalidNickname);
        compare(dialogChild(setupDialog(), "dialog-subtitle").text, legacySetupMessage);
        shell.destroy();
        shell = null;
        wait(0);

        fakeProfile.needsSetup = false;
        fakeProfile.available = false;
        createShell(fixtureShellComponent);
        shell.openPreferences();
        const tab = findChild(shell, "preferences-profile");
        tryVerify(() => tab && tab.visible);
        mouseClick(tab);
        const unavailable = findChild(shell, "preferences-profile-unavailable");
        tryVerify(() => unavailable.visible);
        compare(unavailable.text, legacyUnavailable);
        verify(!(unavailable instanceof AuroraNotice), "the fixture keeps its plain text");
        fakeProfile.available = true;
        const field = findChild(shell, "preferences-profile-nickname");
        tryVerify(() => field.visible);
        field.forceActiveFocus(Qt.TabFocusReason);
        typeText("Ana  Bia");
        const feedback = findChild(shell, "preferences-profile-feedback");
        tryVerify(() => feedback.visible);
        compare(feedback.text, legacyInvalidNickname);
    }

    // QtTest does not walk into a popup: the search starts at the item of the popup, as child() in tst_aurora_dialogs.
    function dialogChild(dialog, name) {
        const found = findChild(dialog.contentItem.parent, name);
        verify(found, "missing child " + name);
        return found;
    }
    function sameColor(actual, expected, context) {
        verify(Qt.colorEqual(actual, expected), context + ": " + actual + " != " + expected);
    }
    // The scrims shown in the window right now.
    function shownScrims() {
        const found = [];
        for (const item of shell.Overlay.overlay.children) {
            if (item.objectName === "dialog-scrim" && item.visible && item.opacity > 0)
                found.push(item);
        }
        return found;
    }
    function verifyRoundOptions(picker, context) {
        tryVerify(() => picker.count === 20);
        for (let index = 0; index < 20; ++index) {
            tryVerify(() => picker.itemAtIndex(index) !== null);
            const avatar = optionAvatar(picker.itemAtIndex(index));
            verify(avatar instanceof AuroraAvatar, context + ": option " + index + " draws a round Aurora avatar");
            sameColor(avatar.backgroundColor, picker.avatarBackgroundColor, context + ": corners of option " + index);
        }
    }

    function test_setupDialogLooksLikeTheAuroraDialog() {
        createShell();
        const dialog = waitForSetup();
        const contract = dialog.contract;
        verify(dialog instanceof AuroraDialog, "the first use is an Aurora dialog");
        const scrims = shownScrims();
        compare(scrims.length, 1, "the scrim of the dialog covers the window");
        compare(scrims[0].width, shell.width);
        compare(scrims[0].height, shell.height);
        sameColor(scrims[0].color, contract.scrimColor, "scrim");

        const title = dialogChild(dialog, "dialog-title");
        compare(title.text, "Como você quer aparecer?");
        compare(title.font.family, contract.headingFontFamily);
        compare(title.font.pixelSize, contract.typeHeading);
        const subtitle = dialogChild(dialog, "dialog-subtitle");
        verify(subtitle.visible);
        compare(subtitle.text, setupMessage);
        verify(subtitle.text.endsWith("Configurações > Perfil."), "it says where to change it later");

        // The current avatar, round and 72 px, left of the title.
        const avatar = dialogChild(dialog, "profile-current-avatar");
        verify(avatar instanceof AuroraAvatar, "the current avatar is the round Aurora avatar");
        compare(avatar.size, 72);
        compare(avatar.width, 72);
        compare(avatar.height, 72);
        compare(String(avatar.source), avatarFile(7));
        verify(!avatar.selected, "the current avatar has no selection ring");
        sameColor(avatar.backgroundColor, contract.surfaceRaisedColor, "corners of the current avatar");
        verify(inside(avatar, dialogChild(dialog, "dialog-header")), "the avatar is in the header");
        verify(leftOf(avatar) + avatar.width <= leftOf(title), "the avatar is left of the title");
        verify(topOf(avatar) < topOf(title) + title.height && topOf(avatar) + avatar.height > topOf(title), "the avatar is on the title's line");

        // Nothing closes it: no ×, and Esc does not count.
        verify(!dialog.closable);
        verify(!dialog.closeItem.visible, "no close button");
        compare(dialog.closePolicy, Popup.NoAutoClose);

        // The body: the nickname row, then the avatar row with the round grid on the color of the dialog.
        const field = findChild(shell, "profile-nickname");
        const picker = dialogChild(dialog, "profile-avatar-picker");
        const nicknameRow = dialogChild(dialog, "profile-row-nickname");
        const avatarRow = dialogChild(dialog, "profile-row-avatar");
        verify(inside(field, nicknameRow) && inside(picker, avatarRow));
        compare(findChild(nicknameRow, "settings-row-label").text, "Apelido");
        compare(findChild(avatarRow, "settings-row-label").text, "Avatar");
        verify(nicknameRow.stackedLayout && avatarRow.stackedLayout, "both rows are stacked");
        verify(topOf(nicknameRow) + nicknameRow.height <= topOf(avatarRow) + 0.5, "the nickname row comes first");
        verify(!findChild(dialog.contentItem.parent, "preferences-row-nickname"), "the rows do not take the names of the Settings rows");
        sameColor(picker.avatarBackgroundColor, contract.surfaceRaisedColor, "corners of the grid");
        verifyRoundOptions(picker, "first use");
    }
    // The fixture draws the same pieces: the grid of the first use and the one of its Settings dialog sit on the raised surface.
    function test_fixtureAvatarGridsTakeTheRaisedSurface() {
        createShell(fixtureShellComponent);
        const dialog = waitForSetup();
        const setupPicker = dialogChild(dialog, "profile-avatar-picker");
        sameColor(setupPicker.avatarBackgroundColor, dialog.contract.surfaceRaisedColor, "first use of the fixture");
        verifyRoundOptions(setupPicker, "first use of the fixture");
        shell.destroy();
        shell = null;
        wait(0);

        fakeProfile.needsSetup = false;
        fakeProfile.nickname = "Bia";
        createShell(fixtureShellComponent);
        shell.openPreferences();
        const tab = findChild(shell, "preferences-profile");
        tryVerify(() => tab && tab.visible);
        mouseClick(tab);
        const picker = findChild(shell, "preferences-profile-avatar-picker");
        tryVerify(() => picker.visible);
        sameColor(picker.avatarBackgroundColor, shell.uiContract.surfaceRaisedColor, "Settings of the fixture");
        verifyRoundOptions(picker, "Settings of the fixture");
    }
    function test_continueLooksDisabledUntilTheNicknameIsValid_data() {
        return [
            {
                tag: "standard",
                highContrast: false
            },
            {
                tag: "high-contrast",
                highContrast: true
            }
        ];
    }
    function test_continueLooksDisabledUntilTheNicknameIsValid(data) {
        driver.setHighContrast(data.highContrast, false);
        createShell(productShellComponent);
        tryCompare(productContract, "highContrast", data.highContrast);
        const dialog = waitForSetup();
        const button = dialogChild(dialog, "profile-continue");
        verify(button instanceof AuroraButton, "Continue is an Aurora button");
        compare(button.kind, AuroraButton.Primary);
        compare(button.iconName, "arrow");
        compare(button.text, "Continuar");
        compare(button.Accessible.name, "Continuar");
        verify(inside(button, dialogChild(dialog, "dialog-footer")), "Continue is in the footer");
        const label = findChild(button, "button-label");
        verify(!button.enabled);
        if (data.highContrast) {
            compare(button.opacity, 1, "high contrast changes the color instead of fading");
            sameColor(label.color, productContract.disabledTextColor, "disabled label");
        } else {
            compare(button.opacity, 0.4, "the disabled opacity of the piece");
        }
        typeText("Ana");
        tryVerify(() => button.enabled);
        compare(button.opacity, 1);
        sameColor(label.color, productContract.accentTextColor, "enabled label");
    }
    function test_nicknameErrorSitsUnderTheField() {
        createShell();
        const dialog = waitForSetup();
        const contract = dialog.contract;
        const field = findChild(shell, "profile-nickname");
        const picker = dialogChild(dialog, "profile-avatar-picker");
        const error = dialogChild(dialog, "profile-nickname-error");
        const row = dialogChild(dialog, "profile-row-nickname");
        typeText("Ana  Bia");
        tryVerify(() => error.visible);
        compare(error.text, invalidNickname);
        compare(error.font.family, contract.bodyFontFamily);
        compare(error.font.pixelSize, contract.typeCaption);
        sameColor(error.color, contract.errorColor, "error");
        verify(inside(field, row) && inside(error, row), "the error belongs to the nickname row");
        verify(waitForPolish(shell));
        const fieldBottom = topOf(field) + field.height;
        verify(topOf(error) >= fieldBottom - 0.5, "the error is under the field");
        verify(topOf(error) - fieldBottom <= 8, "the error is right under the field: " + (topOf(error) - fieldBottom));
        verify(topOf(error) + error.height <= topOf(picker), "the error is above the grid");
        verify(Math.abs(leftOf(error) - leftOf(field)) <= 4.5, "the error lines up with the field");
        compare(field.Accessible.description, invalidNickname);

        // A failed save shows its own reason in the same place; editing hides it.
        keyClick(Qt.Key_A, Qt.ControlModifier);
        typeText("Ana");
        tryVerify(() => !error.visible);
        compare(field.Accessible.description, "");
        fakeProfile.saveResult = false;
        keyClick(Qt.Key_Return);
        compare(fakeProfile.nicknames, ["Ana"]);
        tryVerify(() => error.visible);
        compare(error.text, "Não foi possível salvar o perfil. Tente novamente.");
        compare(field.Accessible.description, "Não foi possível salvar o perfil. Tente novamente.");
        typeText("x");
        tryVerify(() => !error.visible);
    }
    // At 720x520 the dialog keeps a margin of 24 around it; with the error of a failed save the body is taller than
    // the room left and scrolls inside, and each Tab stop is in view with its focus ring.
    function test_setupDialogFitsTheMinimumWindow() {
        fakeProfile.saveResult = false;
        createShell(shellComponent, 720, 520);
        const dialog = waitForSetup();
        verify(waitForPolish(shell));
        compare(dialog.width, Math.min(640, shell.width - 48));
        const box = dialog.contentItem.parent;
        verifyInsideWindow(box);
        verify(Math.abs(leftOf(box) - (shell.width - box.width) / 2) <= 1, "centered horizontally");
        const scroll = dialogChild(dialog, "dialog-scroll");
        const view = scroll.contentItem;
        const field = findChild(shell, "profile-nickname");
        const picker = dialogChild(dialog, "profile-avatar-picker");
        const continueButton = dialogChild(dialog, "profile-continue");
        verify(inside(field, scroll) && inside(picker, scroll), "the body is in the scrolling part of the dialog");
        // The grid takes the columns that fit the body.
        verify(picker.columns >= 4 && picker.columns * picker.cellSize <= scroll.availableWidth, picker.columns + " columns in " + scroll.availableWidth);
        verify(picker.columns === 10 || (picker.columns + 1) * picker.cellSize > scroll.availableWidth, "as many columns as fit");

        typeText("Ana");
        keyClick(Qt.Key_Return);
        tryVerify(() => findChild(shell, "profile-nickname-error").visible);
        verify(waitForPolish(shell));
        compare(dialog.height, shell.height - 48, "the dialog takes the height of the window, less the margins");
        verifyInsideWindow(box);
        tryVerify(() => view.contentHeight > view.height, 5000, "the body is taller than the room it has: " + view.contentHeight + " / " + view.height);
        // Inside the part of the body in view, with room for the focus ring.
        function shownInBody(item) {
            const point = item.mapToItem(view, 0, 0);
            return point.y - dialog.ringRoom >= -0.5 && point.y + item.height + dialog.ringRoom <= view.height + 0.5;
        }
        keyClick(Qt.Key_Tab);
        tryVerify(() => picker.activeFocus);
        tryVerify(() => shownInBody(picker), 5000, "the grid is in view");
        keyClick(Qt.Key_Tab);
        tryVerify(() => continueButton.activeFocus);
        verifyInsideWindow(continueButton);
        keyClick(Qt.Key_Tab);
        tryVerify(() => field.activeFocus);
        tryVerify(() => shownInBody(field), 5000, "the field is in view");
    }
    // Enter in the Settings nickname saves only a change, as the Save button does.
    function test_enterWithoutAChangeDoesNotSaveAgain() {
        const panel = openProfileSettings();
        const field = findChild(panel, "preferences-profile-nickname");
        const feedback = findChild(panel, "preferences-profile-feedback");
        field.forceActiveFocus(Qt.TabFocusReason);
        const before = driver.accessibleAnnouncementCount();
        keyClick(Qt.Key_Return);
        compare(fakeProfile.nicknames, [], "the saved nickname is not saved again");
        compare(driver.accessibleAnnouncementCount(), before);
        verify(!feedback.visible);
        keyClick(Qt.Key_End);
        typeText("x");
        keyClick(Qt.Key_Return);
        compare(fakeProfile.nicknames, ["Biax"]);
        compare(driver.accessibleAnnouncementCount(), before + 1);
        keyClick(Qt.Key_Return);
        compare(fakeProfile.nicknames, ["Biax"], "Enter again does not save the same nickname");
        compare(driver.accessibleAnnouncementCount(), before + 1, "nor announces it again");
        verify(feedback.visible, "the result of the last save stays");
    }

    // Every flickable shown under this item: the page, the dialog's body and the lists they hold.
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
        const roots = [shell.contentItem];
        const dialog = setupDialog();
        if (dialog && dialog.visible)
            roots.push(dialog.contentItem.parent);
        for (const root of roots) {
            for (const view of scrollers(root, [])) {
                if (view.moving)
                    return false;
                const bar = view.ScrollBar.vertical;
                if (bar && bar.contentItem && bar.contentItem.opacity !== 0 && bar.contentItem.opacity !== 1)
                    return false;
            }
        }
        return true;
    }
    // Captures of the Profile (slice 11): the Settings section after "Salvar apelido", with avatar 3 chosen and the
    // focus on the grid, and the first use with the error of the nickname; the Profile also in high contrast, for the
    // rings. They are evidence for visual review; no scene plays sound.
    function test_profileCaptures_data() {
        const rows = [];
        for (const scene of ["perfil", "primeiro-uso"]) {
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
        rows.push({
            tag: "perfil-1440-hc",
            scene: "perfil",
            width: 1440,
            height: 900,
            dark: false,
            highContrast: true
        });
        return rows;
    }
    function test_profileCaptures(data) {
        const state = localPresenter.playbackState;
        const plays = driver.localPlayCount();
        if (data.scene === "perfil")
            readyProfile();
        createShell(productShellComponent, data.width, data.height);
        verify(localPresenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme) || localPresenter.themePreference === (data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme));
        driver.setHighContrast(data.highContrast, false);
        tryCompare(productContract, "highContrast", data.highContrast);
        if (!data.highContrast)
            tryCompare(productContract, "darkTheme", data.dark);
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        if (data.scene === "perfil") {
            shell.openPreferences();
            const panel = findChild(shell, "preferences-panel");
            tryVerify(() => panel.opened);
            const tab = findChild(shell, "preferences-profile");
            tryVerify(() => tab && tab.visible);
            tab.forceActiveFocus(Qt.TabFocusReason);
            keyClick(Qt.Key_Space);
            tryCompare(panel, "section", panel.profileSection);
            const field = findChild(panel, "preferences-profile-nickname");
            tryVerify(() => field.visible);
            field.forceActiveFocus(Qt.TabFocusReason);
            tryVerify(() => field.activeFocus);
            keyClick(Qt.Key_A, Qt.ControlModifier);
            typeText("Bia Lima");
            const save = findChild(panel, "preferences-profile-save");
            verify(save.enabled);
            save.forceActiveFocus(Qt.TabFocusReason);
            keyClick(Qt.Key_Space);
            compare(fakeProfile.nicknames, ["Bia Lima"]);
            const feedback = findChild(panel, "preferences-profile-feedback");
            tryVerify(() => feedback.visible);
            // Avatar 3 by the keyboard: from the chosen one (8), five to the left, and Space.
            const picker = findChild(panel, "preferences-profile-avatar-picker");
            picker.forceActiveFocus(Qt.TabFocusReason);
            tryVerify(() => picker.activeFocus);
            compare(picker.currentIndex, 7);
            for (let step = 0; step < 5; ++step)
                keyClick(Qt.Key_Left);
            keyClick(Qt.Key_Space);
            compare(fakeProfile.avatarIndex, 2);
            tryVerify(() => optionAvatar(picker.itemAtIndex(2)).selected);
            tryVerify(() => findChild(picker.itemAtIndex(2), "focus-ring").visible);
            verify(feedback.visible, "choosing an avatar keeps the result of the nickname");
        } else {
            const dialog = waitForSetup();
            typeText("Ana  Bia");
            const error = dialogChild(dialog, "profile-nickname-error");
            tryVerify(() => error.visible);
            compare(error.text, invalidNickname);
            const continueButton = dialogChild(dialog, "profile-continue");
            verify(!continueButton.enabled, "Continue is off with an invalid nickname");
            verify(waitForPolish(shell));
            // At 720×520 the dialog leaves 8 px to scroll: Continue stays in the window with the error open.
            verifyInsideWindow(continueButton);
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
