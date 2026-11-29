pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import MusicPlayer.M0

// First launch: asks for the nickname and shows the drawn avatar, which can be changed here.
// It cannot be dismissed (no close button, Esc does nothing); it closes once the profile is saved.
AuroraDialog {
    id: root
    property var profile: null
    property Item fallbackFocusItem: null
    property bool saveFailed: false
    // The frozen fixture keeps the texts of the M0 shell (the legacy keys).
    property bool legacyTexts: false
    readonly property bool draftValid: profile !== null && profile.acceptsNickname(nicknameField.text)
    readonly property bool draftInvalid: nicknameField.text.length > 0 && !draftValid

    controlId: "profile-setup-dialog"
    closable: false
    closePolicy: Popup.NoAutoClose
    preferredWidth: 640
    title: labels.setupTitle
    titleSize: contract.typeHeading
    subtitle: labels.setupMessageFor(legacyTexts)
    initialFocusItem: nicknameField.input
    // Once the profile is saved the focus goes to the fallback item, not back to what had it before.
    restoresFocus: false

    function submit() {
        if (!draftValid)
            return;
        saveFailed = !profile.setNickname(nicknameField.text);
    }

    ProfileText {
        id: labels
    }
    onAboutToShow: {
        saveFailed = false;
        nicknameField.text = profile !== null ? profile.nickname : "";
    }
    onClosed: {
        if (fallbackFocusItem && fallbackFocusItem.enabled && fallbackFocusItem.visible)
            Qt.callLater(function () {
                root.fallbackFocusItem.forceActiveFocus(Qt.TabFocusReason);
            });
    }
    // Editing the nickname hides the error of the last save.
    Connections {
        target: nicknameField.input
        function onTextEdited() {
            root.saveFailed = false;
        }
    }

    headerLeading: AuroraAvatar {
        objectName: "profile-current-avatar"
        contract: root.contract
        size: 72
        // The corners take the color of the dialog.
        backgroundColor: root.contract.surfaceRaisedColor
        source: root.profile !== null ? root.profile.avatarSource : ""
    }

    SettingsRow {
        id: nicknameRow
        width: parent ? parent.width : implicitWidth
        contract: root.contract
        controlId: "nickname"
        rowObjectName: "profile-row-nickname"
        label: labels.nickname
        stacked: true
        last: true

        AuroraTextField {
            id: nicknameField
            width: nicknameRow.controlWidth
            contract: root.contract
            controlId: "profile-nickname"
            label: labels.nickname
            maximumLength: 128
            // The failed save, then the invalid draft, under the field.
            errorText: labels.nicknameError(root.saveFailed, root.draftInvalid, root.legacyTexts)
            onAccepted: root.submit()
        }
    }
    SettingsRow {
        id: avatarRow
        width: parent ? parent.width : implicitWidth
        contract: root.contract
        controlId: "avatar"
        rowObjectName: "profile-row-avatar"
        label: labels.avatar
        stacked: true
        last: true

        AvatarPicker {
            id: avatarPicker
            objectName: "profile-avatar-picker"
            contract: root.contract
            // As many columns as the dialog holds, from 4 to 10.
            columns: Math.min(10, Math.max(4, Math.floor(avatarRow.controlWidth / avatarPicker.cellSize)))
            avatarBackgroundColor: root.contract.surfaceRaisedColor
            avatarCount: root.profile !== null ? root.profile.avatarCount : 0
            selectedIndex: root.profile !== null ? root.profile.avatarIndex : -1
            onAvatarChosen: index => {
                if (root.profile !== null)
                    root.profile.chooseBundledAvatar(index);
            }
        }
    }

    actions: [
        AuroraButton {
            contract: root.contract
            controlId: "profile-continue"
            kind: AuroraButton.Primary
            iconName: "arrow"
            text: labels.continueLabel
            enabled: root.draftValid
            onClicked: root.submit()
        }
    ]
}
