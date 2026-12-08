import QtQuick
import QtQuick.Controls
import MusicPlayer.M0

AbstractButton {
    id: control

    required property ShellUiContract contract
    required property string controlId
    required property string iconName
    property bool tonal: false
    // Acento: círculo ou quadrado cheio em accentColor, com o ícone em accentTextColor.
    property bool accent: false
    // Elevado: fundo de superfície elevada com sombra, para sobrepor a uma capa.
    property bool raised: false
    property bool round: false
    // Tamanho desenhado; a área de toque continua com o mínimo do contrato.
    property int drawnSize: 40
    property int iconSize: 20
    // Motivo do desabilitado ou atalho: vai para o leitor de tela e para a dica.
    property string description
    // Falso num botão de abrir e fechar: ele segue marcável para o leitor de tela, mas o ícone já diz o estado,
    // então o ligado não ganha ponto nem preenchimento.
    property bool drawsChecked: true
    readonly property bool shownChecked: checked && drawsChecked

    // Desabilitado em alto contraste: troca de cor em vez de esmaecer.
    readonly property bool hcDisabled: contract.highContrast && interaction.inactive
    readonly property bool outlined: contract.highContrast && (tonal || raised) && !shownChecked && !accent
    readonly property bool hasFill: {
        if (hcDisabled)
            return false;
        if (contract.highContrast)
            return shownChecked || outlined || accent;
        return tonal || accent || raised || shownChecked || hovered || down;
    }
    // Só vale com hasFill; sem preenchimento o fundo fica sem cor.
    readonly property color fillColor: {
        if (contract.highContrast)
            return shownChecked || accent ? contract.accentColor : contract.canvasColor;
        let rest = tonal || shownChecked ? contract.selectionColor : contract.hoverColor;
        if (accent)
            rest = contract.accentColor;
        else if (raised)
            rest = contract.surfaceRaisedColor;
        if (down || (hovered && (tonal || shownChecked || accent || raised)))
            return interaction.tint(rest);
        return rest;
    }
    readonly property color foregroundColor: {
        if (hcDisabled)
            return contract.disabledTextColor;
        if (accent || (shownChecked && contract.highContrast))
            return contract.accentTextColor;
        if (shownChecked)
            return contract.accentColor;
        return contract.textPrimaryColor;
    }

    objectName: controlId
    Accessible.role: Accessible.Button
    Accessible.id: controlId
    Accessible.name: text
    Accessible.description: description
    Accessible.checkable: checkable
    Accessible.checked: checked
    Accessible.focusable: enabled
    Accessible.focused: activeFocus
    // O leitor de tela não aciona um controle desabilitado.
    Accessible.onPressAction: {
        if (control.enabled)
            control.activate();
    }
    activeFocusOnTab: true
    hoverEnabled: true
    opacity: interaction.opacity
    implicitWidth: contract.controlTargetMinimum
    implicitHeight: contract.controlTargetMinimum
    width: implicitWidth
    height: implicitHeight
    // A dica nomeia o botão só de ícone também para quem usa o teclado. É uma dica própria, em texto puro:
    // o nome pode trazer um título da web, e a dica compartilhada leria marcação nele (e carregaria imagens).
    readonly property ToolTip toolTip: tip
    // True when the last activation came from Space, Enter or Return, false when it came from the pointer. Read it
    // in onClicked to decide whether a menu opened by the button focuses its first item.
    readonly property bool lastActivationByKeyboard: internal.keyboard

    QtObject {
        id: internal

        property bool keyboard: false
        property bool spaceDown: false
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space && !event.isAutoRepeat) {
            internal.spaceDown = true;
            internal.keyboard = true;
        }
    }
    Keys.onReleased: event => {
        if (event.key === Qt.Key_Space && !event.isAutoRepeat)
            internal.spaceDown = false;
    }
    onPressed: {
        // Space also raises pressed; only a press without Space held is the pointer.
        if (!internal.spaceDown)
            internal.keyboard = false;
    }

    Keys.onReturnPressed: event => {
        activate();
        event.accepted = true;
    }
    Keys.onEnterPressed: event => {
        activate();
        event.accepted = true;
    }
    function activate() {
        internal.keyboard = true;
        if (checkable) {
            toggle();
            toggled();
        }
        clicked();
    }

    ControlsText {
        id: controlsText
    }
    ToolTip {
        id: tip

        text: controlsText.toolTip(control.text, control.description)
        visible: (control.hovered || control.visualFocus) && control.text.length > 0
        delay: 600
    }
    Binding {
        target: tip.contentItem
        property: "textFormat"
        value: Text.PlainText
    }

    background: Rectangle {
        objectName: "icon-button-background"
        x: (control.width - width) / 2
        y: (control.height - height) / 2
        width: control.drawnSize
        height: control.drawnSize
        radius: control.round ? width / 2 : control.contract.radiusControl
        color: control.hasFill ? control.fillColor : "transparent"
        // Em alto contraste a variante de acento cheia leva sempre o contorno, mesmo sem hover.
        border.width: control.hcDisabled || control.outlined || (control.contract.highContrast && (control.accent || (control.hovered && !control.shownChecked))) ? 2 : 0
        border.color: control.hcDisabled ? control.contract.disabledTextColor : (control.contract.highContrast && control.hovered && !control.accent ? control.contract.accentColor : control.contract.textPrimaryColor)

        AuroraShadow {
            contract: control.contract
            radius: parent.radius
            visible: control.raised && !control.contract.highContrast
        }
    }

    contentItem: Item {
        ShellIcon {
            anchors.centerIn: parent
            iconName: control.iconName
            size: control.iconSize
            color: control.foregroundColor
        }
    }

    Rectangle {
        objectName: "state-mark"
        width: 4
        height: 4
        radius: 2
        x: (control.width - width) / 2
        y: control.height - height - 4
        // Desabilitado em alto contraste, o ponto é a única marca de ligado: ganha a cor de desabilitado.
        color: control.contract.highContrast ? interaction.ink(control.contract.accentTextColor) : control.contract.accentColor
        visible: control.shownChecked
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
        targetRadius: control.round ? control.drawnSize / 2 : control.contract.radiusControl
        areaX: (control.width - control.drawnSize) / 2
        areaY: (control.height - control.drawnSize) / 2
        areaWidth: control.drawnSize
        areaHeight: control.drawnSize
    }
}
