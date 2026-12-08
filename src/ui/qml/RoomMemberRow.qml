import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// A person in the room: avatar, nickname, the chips (host, role, you), the sync difference and, for the
// host looking at another person, the role and permissions button. The fingerprint is only the key: it never shows.
Item {
    id: root

    required property ShellUiContract contract
    // The roles of a row of room.members.
    required property string fingerprint
    required property string nickname
    required property url avatarSource
    required property bool isHost
    required property bool isSelf
    required property bool hasSyncDrift
    required property int syncDriftMs
    property string roleName: ""
    property bool actionsShown: false
    readonly property bool roleShown: roleName.length > 0 && !isHost
    // The ⋯ button: the keyboard goes back to it when this person's dialog closes.
    readonly property alias actionsButton: actions

    signal actionsRequested(Item opener)

    objectName: "room-member-row"
    implicitWidth: row.implicitWidth
    implicitHeight: Math.max(56, row.implicitHeight)
    Accessible.role: Accessible.ListItem
    Accessible.name: [nickname, isHost ? roomText.hostTag : "", roleShown ? roleName : "", isSelf ? roomText.selfTag : ""].filter(part => part.length > 0).join(" · ")
    Accessible.description: hasSyncDrift ? drift.text : ""

    RoomText {
        id: roomText
    }

    RowLayout {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.contract.spacingUnit

        AuroraAvatar {
            objectName: "room-member-avatar"
            contract: root.contract
            source: root.avatarSource
            size: 36
        }
        Text {
            objectName: "room-member-name"
            Layout.fillWidth: true
            Layout.maximumWidth: implicitWidth
            text: root.nickname
            textFormat: Text.PlainText
            elide: Text.ElideRight
            maximumLineCount: 1
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeBody
            font.weight: Font.DemiBold
            color: root.contract.textPrimaryColor
            Accessible.ignored: true
        }
        AuroraChip {
            objectName: "room-member-host"
            visible: root.isHost
            contract: root.contract
            tone: AuroraChip.Accent
            text: roomText.hostTag
            Accessible.ignored: true
        }
        AuroraChip {
            objectName: "room-member-role-chip"
            visible: root.roleShown
            contract: root.contract
            text: root.roleName
            Accessible.ignored: true
        }
        AuroraChip {
            objectName: "room-member-self"
            visible: root.isSelf
            contract: root.contract
            text: roomText.selfTag
            Accessible.ignored: true
        }
        Text {
            id: drift
            objectName: "room-member-sync-drift"
            visible: root.hasSyncDrift
            text: roomText.syncDrift.arg(roomText.signedMs(root.syncDriftMs))
            textFormat: Text.PlainText
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            color: root.contract.textSecondaryColor
            Accessible.ignored: true
        }
        Item {
            Layout.fillWidth: true
        }
        AuroraIconButton {
            id: actions
            contract: root.contract
            controlId: "room-member-actions"
            iconName: "more"
            tonal: true
            drawnSize: 32
            visible: root.actionsShown
            text: roomText.memberActionsName.arg(root.nickname)
            onClicked: root.actionsRequested(actions)
        }
    }
}
