import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// Empty screen: icon in a circle, title, hint and up to two actions.
ColumnLayout {
    id: root

    required property ShellUiContract contract
    required property string controlId
    property string iconName
    property string title
    property string hint
    property string primaryActionText
    property string secondaryActionText
    // Names of the title and the hint. An empty state always created next to another, like the room's next to the home's,
    // swaps the two so it does not answer by the other's name.
    property string titleObjectName: "empty-title"
    property string hintObjectName: "empty-hint"
    property alias primaryButton: primary
    property alias secondaryButton: secondary

    signal primaryTriggered
    signal secondaryTriggered

    // The root is not accessible; the name stays in the objectName, and each button has its own.
    objectName: controlId
    spacing: 8

    AuroraIconCircle {
        contract: root.contract
        iconName: root.iconName
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: 8
    }
    Text {
        objectName: root.titleObjectName
        text: root.title
        color: root.contract.textPrimaryColor
        font.family: root.contract.headingFontFamily
        font.pixelSize: root.contract.typeTitle
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        Accessible.role: Accessible.Heading
        Accessible.name: text
        Layout.fillWidth: true
    }
    Text {
        objectName: root.hintObjectName
        visible: text.length > 0
        text: root.hint
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        Layout.fillWidth: true
    }
    RowLayout {
        spacing: 8
        visible: root.primaryActionText.length > 0 || root.secondaryActionText.length > 0
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 8

        AuroraButton {
            id: primary
            contract: root.contract
            controlId: root.controlId + "-primary"
            kind: AuroraButton.Primary
            text: root.primaryActionText
            visible: text.length > 0
            onClicked: root.primaryTriggered()
        }
        AuroraButton {
            id: secondary
            contract: root.contract
            controlId: root.controlId + "-secondary"
            kind: AuroraButton.Tonal
            text: root.secondaryActionText
            visible: text.length > 0
            onClicked: root.secondaryTriggered()
        }
    }
}
