import QtQuick
import MusicPlayer.M0

// Linha de uma seção das Configurações: à esquerda, o nome e a explicação; à direita, o controle, ao centro.
// Empilhada (stacked, ou mais estreita que 480 px), o controle desce para baixo do nome, à esquerda.
// A linha não é parada de Tab nem tem nome acessível: cada controle tem o seu.
Item {
    id: root

    required property ShellUiContract contract
    property string label
    // Vazia, some.
    property string description
    property string controlId
    property string rowObjectName: "preferences-row-" + controlId
    // A última linha da seção não tem divisor.
    property bool last: false
    property bool stacked: false
    default property alias control: slot.data
    // Uma ação da linha toda, à direita do nome e antes do controle na ordem de Tab.
    // Só cabe na linha empilhada: com ela, a linha sempre empilha.
    property alias accessory: accessorySlot.data

    readonly property bool stackedLayout: stacked || width < 480 || accessorySlot.children.length > 0
    // Largura que o controle pode usar: a linha inteira quando empilhada, metade dela lado a lado.
    readonly property real controlWidth: stackedLayout ? width : Math.floor(width / 2)
    readonly property real verticalPadding: 14
    readonly property real gap: stackedLayout ? 10 : 24
    readonly property real sideBySideHeight: Math.max(texts.height, slot.height)
    // Altura da linha do nome na linha empilhada: o nome ou a ação ao lado, o que for mais alto.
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
