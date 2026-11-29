import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// Cartão da página Ouvir junto: fundo de superfície, raio 12, margens internas de 20 e um título opcional.
// Em alto contraste, contorno de 2 px e sem sombra. Quem o põe na página deixa a margem ringBleed em volta.
Rectangle {
    id: root

    required property ShellUiContract contract
    property string title: ""
    property string controlId: ""
    default property alias content: column.data
    readonly property real padding: 20
    // Largura útil, entre as margens internas.
    readonly property real contentWidth: Math.max(0, width - 2 * padding)
    // Folga do anel de foco: 2 px mais o anel.
    readonly property real ringBleed: 2 + contract.focusRingWidth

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
