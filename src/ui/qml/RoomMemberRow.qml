import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// Uma pessoa na sala: avatar, apelido, os chips (anfitrião, cargo, você), a diferença de sincronia e, para o
// anfitrião olhando outra pessoa, o botão de cargo e permissões. A impressão digital é só a chave: nunca aparece.
Item {
    id: root

    required property ShellUiContract contract
    // Os papéis de uma linha de room.members.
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
    // O botão ⋯: o teclado volta a ele quando o diálogo desta pessoa fecha.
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
            text: roomText.syncDrift.arg(root.syncDriftMs > 0 ? "+" + root.syncDriftMs : root.syncDriftMs)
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
