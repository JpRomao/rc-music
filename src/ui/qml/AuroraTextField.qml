import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// Filled field, without outline: the line at the base marks the state (normal, focus, error)
// and the focus ring appears around the field with active focus.
ColumnLayout {
    id: root

    required property ShellUiContract contract
    required property string controlId
    required property string label
    property alias text: field.text
    property alias placeholderText: field.placeholderText
    property alias readOnly: field.readOnly
    property alias maximumLength: field.maximumLength
    property bool large: false
    property string errorText: ""
    property string leadingIconName: ""
    readonly property alias input: field
    readonly property bool hasError: errorText.length > 0
    readonly property real fieldRadius: large ? contract.radiusMedium : contract.radiusControl

    signal accepted
    // Esc reaches the field before a dialog's Esc shortcut closes the dialog, so a form can give up the text first.
    signal escapePressed

    activeFocusOnTab: false
    spacing: 4

    TextField {
        id: field
        objectName: root.controlId
        Layout.fillWidth: true
        implicitHeight: root.large ? root.contract.controlTargetPreferred : root.contract.controlTargetMinimum
        activeFocusOnTab: true
        hoverEnabled: true
        opacity: interaction.opacity
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        color: interaction.inactive && root.contract.highContrast ? root.contract.disabledTextColor : root.contract.textPrimaryColor
        placeholderTextColor: root.contract.textSecondaryColor
        selectionColor: root.contract.accentColor
        selectedTextColor: root.contract.accentTextColor
        verticalAlignment: TextInput.AlignVCenter
        leftPadding: root.leadingIconName.length > 0 ? 40 : 12
        rightPadding: 12
        topPadding: 0
        bottomPadding: 0
        Accessible.id: root.controlId
        Accessible.name: root.label
        Accessible.description: root.hasError ? root.errorText : ""
        onAccepted: root.accepted()
        Keys.onShortcutOverride: event => {
            if (event.key === Qt.Key_Escape)
                root.escapePressed();
        }

        background: Rectangle {
            objectName: "field-background"
            radius: root.fieldRadius
            color: root.contract.highContrast ? root.contract.canvasColor : interaction.tint(root.contract.surfaceColor)
            border.width: root.contract.highContrast ? 2 : 0
            border.color: interaction.inactive ? root.contract.disabledTextColor : (field.activeFocus || root.hasError) ? root.contract.accentColor : root.contract.textPrimaryColor

            Rectangle {
                objectName: "field-line"
                visible: !root.contract.highContrast
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: field.activeFocus || root.hasError ? 2 : 1
                color: root.hasError ? root.contract.errorColor : field.activeFocus ? root.contract.focusColor : root.contract.textSecondaryColor
            }
        }

        ShellIcon {
            objectName: "field-icon"
            iconName: root.leadingIconName
            color: root.contract.textSecondaryColor
            x: 12
            anchors.verticalCenter: parent.verticalCenter
        }

        AuroraFocusRing {
            target: field
            contract: root.contract
            targetRadius: root.fieldRadius
        }
    }

    Text {
        objectName: root.controlId + "-error"
        visible: root.hasError
        text: root.errorText
        color: root.contract.errorColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeCaption
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Accessible.ignored: true
    }

    AuroraInteraction {
        id: interaction
        contract: root.contract
        enabled: field.enabled
        hovered: field.hovered
    }
}
