import QtQuick
import MusicPlayer.M0

// A row of a Configurações section: on the left, the name and the explanation; on the right, the control, centered.
// Stacked (stacked, or narrower than 480 px), the control drops below the name, on the left.
// The row is not a Tab stop and has no accessible name: each control has its own.
Item {
    id: root

    required property ShellUiContract contract
    property string label
    // Empty, it disappears.
    property string description
    property string controlId
    property string rowObjectName: "preferences-row-" + controlId
    // The section's last row has no divider.
    property bool last: false
    property bool stacked: false
    default property alias control: slot.data
    // An action for the whole row, to the right of the name and before the control in the Tab order.
    // It only fits in the stacked row: with it, the row always stacks.
    property alias accessory: accessorySlot.data

    readonly property bool stackedLayout: stacked || width < 480 || accessorySlot.children.length > 0
    // Width the control can use: the whole row when stacked, half of it side by side.
    readonly property real controlWidth: stackedLayout ? width : Math.floor(width / 2)
    readonly property real verticalPadding: 14
    readonly property real gap: stackedLayout ? 10 : 24
    readonly property real sideBySideHeight: Math.max(texts.height, slot.height)
    // Height of the name line in the stacked row: the name or the action beside it, whichever is taller.
    readonly property real headHeight: Math.max(texts.height, accessorySlot.height)
    readonly property real accessoryWidth: accessorySlot.width > 0 ? accessorySlot.width + gap : 0

    objectName: rowObjectName
    implicitHeight: 2 * verticalPadding + (stackedLayout ? headHeight + gap + slot.height : sideBySideHeight) + (last ? 0 : 1)

    Column {
        id: texts
        x: 0
        y: root.stackedLayout ? root.verticalPadding + (root.headHeight - height) / 2 : root.verticalPadding + (root.sideBySideHeight - height) / 2
        width: root.stackedLayout ? Math.max(0, root.width - root.accessoryWidth) : Math.max(0, root.width - slot.width - root.gap)
        spacing: 2

        Text {
            objectName: "settings-row-label"
            width: parent.width
            text: root.label
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeBody
            font.weight: Font.DemiBold
            color: root.contract.textPrimaryColor
            Accessible.ignored: true
        }
        Text {
            objectName: "settings-row-description"
            width: parent.width
            visible: text.length > 0
            text: root.description
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            color: root.contract.textSecondaryColor
        }
    }

    Row {
        id: accessorySlot
        x: root.width - width
        y: root.verticalPadding + (root.headHeight - height) / 2
        visible: root.stackedLayout
    }

    Column {
        id: slot
        x: root.stackedLayout ? 0 : root.width - width
        y: root.stackedLayout ? root.verticalPadding + root.headHeight + root.gap : root.verticalPadding + (root.sideBySideHeight - height) / 2
        spacing: 6
    }

    Rectangle {
        objectName: "settings-row-divider"
        visible: !root.last
        y: root.height - 1
        width: root.width
        height: 1
        color: root.contract.highContrast ? root.contract.borderColor : root.contract.dividerColor
        Accessible.ignored: true
    }
}
