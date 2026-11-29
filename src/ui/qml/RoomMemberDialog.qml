pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// S10.1: what the host changes for one person in the room: the role, each permission as the role, allowed or denied,
// and the way out (kick, or kick and block). The person is shown by nickname and avatar; the fingerprint is only the
// key the binding uses. The page keeps the keyboard: it gives the focus back by fingerprint once the dialog closes.
AuroraDialog {
    id: dialog

    property var room: null
    property string fingerprint: ""
    property string nickname: ""
    // What the page reads from the row of this person in room.members.
    property url avatarSource
    property bool hasSyncDrift: false
    property int syncDriftMs: 0
    // room.person(fingerprint): the role and the per-permission overrides.
    property var person: ({})
    readonly property bool available: room !== null && room.available && room.role === 1
    readonly property var overrideChoices: [roomText.overrideFromRole, roomText.overrideAllow, roomText.overrideDeny]
    readonly property int roleIndex: roleChoice.count > 0 && person.known === true ? roleChoice.indexOfValue(person.roleId) : -1

    signal kickRequested(string fingerprint, string nickname)
    signal blockRequested(string fingerprint, string nickname)

    controlId: "room-member-dialog"
    title: nickname
    preferredWidth: 600
    initialFocusItem: roleChoice

    RoomText {
        id: roomText
    }
    NavigationText {
        id: navigationText
    }

    // The opener is the page's business: the dialog only keeps who it is about.
    function openFor(personFingerprint: string, personNickname: string, opener: Item) {
        fingerprint = personFingerprint;
        nickname = personNickname;
        reload();
        open();
    }
    function reload() {
        person = available && fingerprint.length > 0 ? room.person(fingerprint) : ({});
        roleChoice.currentIndex = Qt.binding(() => dialog.roleIndex);
    }
    // overrides: -1 as the role, 1 allowed, 0 denied <-> choices 0, 1, 2.
    function overrideIndex(permission: int): int {
        const overrides = person.overrides || [];
        const value = permission < overrides.length ? overrides[permission] : -1;
        if (value < 0)
            return 0;
        return value === 1 ? 1 : 2;
    }
    function overrideValue(index: int): int {
        if (index === 0)
            return -1;
        return index === 1 ? 1 : 0;
    }
    function assignRole(index: int) {
        if (available)
            room.assignRole(fingerprint, roleChoice.valueAt(index));
        reload();
    }
    function setOverride(permission: int, index: int) {
        if (available)
            room.setOverride(fingerprint, permission, overrideValue(index));
        reload();
    }

    // A role removed or renamed elsewhere changes what the choice shows.
    Connections {
        target: dialog.available ? dialog.room.roles : null
        ignoreUnknownSignals: true
        function onModelReset() {
            dialog.reload();
        }
    }

    ColumnLayout {
        width: parent ? parent.width : implicitWidth
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            AuroraAvatar {
                objectName: "room-member-dialog-avatar"
                contract: dialog.contract
                source: dialog.avatarSource
                size: 56
                backgroundColor: dialog.contract.highContrast ? dialog.contract.canvasColor : dialog.contract.surfaceRaisedColor
            }
            Text {
                objectName: "room-member-dialog-sync"
                Layout.fillWidth: true
                visible: dialog.hasSyncDrift
                text: roomText.syncDrift.arg(dialog.syncDriftMs > 0 ? "+" + dialog.syncDriftMs : dialog.syncDriftMs)
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.family: dialog.contract.bodyFontFamily
                font.pixelSize: dialog.contract.typeCaption
                color: dialog.contract.textSecondaryColor
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
        }

        DialogFieldLabel {
            objectName: "room-member-role-label"
            text: roomText.memberRole.arg(dialog.nickname)
        }
        AuroraSelect {
            id: roleChoice
            Layout.fillWidth: true
            Layout.maximumWidth: 320
            contract: dialog.contract
            controlId: "room-member-role"
            label: roomText.memberRole.arg(dialog.nickname)
            model: dialog.available ? dialog.room.roles : null
            textRole: "name"
            valueRole: "roleId"
            currentIndex: dialog.roleIndex
            onActivated: index => dialog.assignRole(index)
        }

        Text {
            objectName: "room-member-permissions-title"
            Layout.fillWidth: true
            Layout.topMargin: 8
            text: roomText.memberPermissionsTitle.arg(dialog.nickname)
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: dialog.contract.headingFontFamily
            font.pixelSize: dialog.contract.typeBody
            font.weight: Font.DemiBold
            color: dialog.contract.textPrimaryColor
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }

        Repeater {
            model: dialog.available ? dialog.room.permissionCount : 0
            delegate: ColumnLayout {
                id: permissionRow
                required property int index
                Layout.fillWidth: true
                spacing: 4
                Text {
                    objectName: "room-member-permission-" + permissionRow.index + "-label"
                    Layout.fillWidth: true
                    text: roomText.permissionName(permissionRow.index)
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    font.family: dialog.contract.bodyFontFamily
                    font.pixelSize: dialog.contract.typeBody
                    font.weight: Font.DemiBold
                    color: dialog.contract.textPrimaryColor
                    Accessible.ignored: true
                }
                Text {
                    objectName: "room-member-permission-" + permissionRow.index + "-description"
                    Layout.fillWidth: true
                    text: roomText.permissionDescription(permissionRow.index)
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    font.family: dialog.contract.bodyFontFamily
                    font.pixelSize: dialog.contract.typeCaption
                    color: dialog.contract.textSecondaryColor
                    Accessible.ignored: true
                }
                AuroraSegmented {
                    id: overrideChoice
                    contract: dialog.contract
                    controlId: "room-member-override-" + permissionRow.index
                    label: navigationText.fillTwo(roomText.overrideName, roomText.permissionName(permissionRow.index), dialog.nickname)
                    options: dialog.overrideChoices
                    maximumWidth: dialog.width - 2 * dialog.margin
                    onActivated: choice => {
                        dialog.setOverride(permissionRow.index, choice);
                        // The person decides what is shown, refused or not.
                        overrideChoice.currentIndex = dialog.overrideIndex(permissionRow.index);
                    }
                    Binding on currentIndex {
                        value: dialog.overrideIndex(permissionRow.index)
                    }
                }
            }
        }
    }

    // The way out, after the divider of the footer.
    actions: [
        AuroraButton {
            contract: dialog.contract
            controlId: "room-member-kick"
            kind: AuroraButton.Danger
            iconName: "user-minus"
            text: roomText.kick
            Accessible.name: roomText.kickName.arg(dialog.nickname)
            onClicked: {
                dialog.kickRequested(dialog.fingerprint, dialog.nickname);
                dialog.close();
            }
        },
        AuroraButton {
            contract: dialog.contract
            controlId: "room-member-block"
            kind: AuroraButton.Danger
            iconName: "prohibit"
            text: roomText.block
            Accessible.name: roomText.blockName.arg(dialog.nickname)
            onClicked: {
                dialog.blockRequested(dialog.fingerprint, dialog.nickname);
                dialog.close();
            }
        }
    ]

    // Visible name above a field: it repeats the accessible name, so readers skip it.
    component DialogFieldLabel: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font.family: dialog.contract.bodyFontFamily
        font.pixelSize: dialog.contract.typeCaption
        font.weight: Font.DemiBold
        color: dialog.contract.textPrimaryColor
        Accessible.ignored: true
    }
}
