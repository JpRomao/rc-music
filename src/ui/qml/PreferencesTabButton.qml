import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// Aba da coluna das Configurações: ícone e nome da seção. A marcada usa o tom da Seleção; as outras ficam sem fundo.
// Cada aba é uma parada de Tab; ↑ e ↓ pedem a aba vizinha, que quem monta a coluna foca e escolhe.
AbstractButton {
    id: control

    required property ShellUiContract contract
    required property string controlId
    required property string iconName

    // Fundo tonal: a marcada sempre, as outras só sob o ponteiro; nunca em alto contraste.
    readonly property bool hasFill: !contract.highContrast && (checked || hovered || down)
    readonly property color inkColor: {
        if (contract.highContrast && interaction.inactive)
            return contract.disabledTextColor;
        return checked ? contract.accentColor : contract.textPrimaryColor;
    }

    signal moveRequested(int step)

    objectName: controlId
    checkable: true
    autoExclusive: true
    activeFocusOnTab: true
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: interaction.opacity
    font.family: contract.bodyFontFamily
    font.pixelSize: contract.typeBody
    font.weight: checked ? Font.DemiBold : Font.Normal
    leftPadding: 12
    rightPadding: 12
    topPadding: 0
    bottomPadding: 0
    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
    implicitHeight: 40
    Accessible.role: Accessible.PageTab
    Accessible.id: controlId
    Accessible.name: text
    Accessible.checkable: true
    Accessible.checked: checked
    Accessible.focusable: enabled
    Accessible.focused: activeFocus
    // O leitor de tela não aciona uma aba desabilitada.
    Accessible.onPressAction: {
        if (control.enabled)
            control.clicked();
    }

    Keys.onUpPressed: event => {
        control.moveRequested(-1);
        event.accepted = true;
    }
    Keys.onDownPressed: event => {
        control.moveRequested(1);
        event.accepted = true;
    }
    Keys.onReturnPressed: event => {
        control.clicked();
        event.accepted = true;
    }
    Keys.onEnterPressed: event => {
        control.clicked();
        event.accepted = true;
    }

    background: Rectangle {
        objectName: "tab-background"
        radius: control.contract.radiusControl
        color: control.hasFill ? interaction.tint(control.checked ? control.contract.selectionColor : control.contract.hoverColor) : "transparent"
        // Em alto contraste não há fundo tonal: a marcada ganha contorno, e o hover, contorno na cor de destaque.
        border.width: control.contract.highContrast && (control.checked || control.hovered) ? 2 : 0
        border.color: control.checked ? control.contract.textPrimaryColor : control.contract.accentColor
    }

    contentItem: RowLayout {
        spacing: 12
        ShellIcon {
            objectName: "tab-icon"
            iconName: control.iconName
            size: 18
            color: control.inkColor
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            objectName: "tab-label"
            text: control.text
            textFormat: Text.PlainText
            font: control.font
            color: control.inkColor
            elide: Text.ElideRight
            maximumLineCount: 1
            verticalAlignment: Text.AlignVCenter
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
        }
    }

    AuroraInteraction {
        id: interaction
        contract: control.contract
        enabled: control.enabled
        hovered: control.hovered
        pressed: control.down
    }

    AuroraFocusRing {
        target: control
        contract: control.contract
        targetRadius: control.contract.radiusControl
    }
}
