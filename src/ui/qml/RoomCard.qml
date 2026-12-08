import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// Card of the Ouvir junto page: surface background, radius 12, inner margins of 20 and an optional title.
// In high contrast, 2 px outline and no shadow. Whoever places it on the page leaves the ringBleed margin around it.
Rectangle {
    id: root

    required property ShellUiContract contract
    property string title: ""
    property string controlId: ""
    default property alias content: column.data
    readonly property real padding: 20
    // Usable width, between the inner margins.
    readonly property real contentWidth: Math.max(0, width - 2 * padding)

    objectName: controlId
    implicitWidth: column.implicitWidth + 2 * padding
    implicitHeight: column.implicitHeight + 2 * padding
    radius: 12
    color: contract.surfaceColor
    border.width: contract.highContrast ? 2 : 0
    border.color: contract.textPrimaryColor
    Accessible.role: Accessible.Grouping
    Accessible.name: title

    AuroraShadow {
        contract: root.contract
        radius: root.radius
    }

    ColumnLayout {
        id: column
        x: root.padding
        y: root.padding
        width: root.contentWidth
        spacing: 12

        Text {
            objectName: root.controlId + "-title"
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.title
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: root.contract.headingFontFamily
            font.pixelSize: root.contract.typeSection
            color: root.contract.textPrimaryColor
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
    }
}
