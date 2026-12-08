pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// Dialogo modal Aurora: veu na janela inteira, superficie elevada, titulo
// (com sobretitulo, subtitulo e item a esquerda opcionais), conteudo rolavel
// e acoes alinhadas a direita. Devolve o foco a quem abriu.
// Cabecalho, corpo e rodape ficam numa so coluna, na ordem visual: e essa a
// ordem de Tab e de leitura.
Dialog {
    id: dialog

    required property ShellUiContract contract
    required property string controlId
    property bool closable: true
    property int preferredWidth: 480
    // Altura que o diálogo não passa, além da janela; sem teto, só a janela limita.
    property real maximumHeight: Infinity
    // Linha curta acima do título e frase abaixo dele, ambas do catálogo de quem usa; vazias, somem.
    property string eyebrow: ""
    property string subtitle: ""
    // Nome do subtítulo, para quem o fixa com o id de hoje.
    property string subtitleObjectName: "dialog-subtitle"
    property int titleSize: contract.typeSection
    // Item à esquerda do bloco de título, como um avatar; vazio, não ocupa espaço.
    property alias headerLeading: leadingSlot.data
    property string closeText: controlsText.close
    property string closeObjectName: controlId + "-close"
    property string scrollObjectName: "dialog-scroll"
    readonly property alias closeItem: closeButton
    // Falso quando quem usa devolve o foco por conta própria ao fechar. Mesmo falso, se o foco ainda estiver no
    // diálogo ao fechar, o Qt o devolve sozinho: ao popup aberto de baixo ou ao item que tinha o foco na janela.
    // O diálogo devolve o foco uma vez só: previousFocus fica nulo depois de usado.
    property bool restoresFocus: true
    // Conteudo do corpo, que rola quando passa da altura disponivel.
    default property alias content: bodyColumn.data
    // Botoes do rodape, alinhados a direita.
    property alias actions: footerRow.data

    property Item previousFocus: null
    // Controle que recebe o foco ao abrir. Vazio, vale o primeiro controle do
    // corpo, depois o botao de fechar e por fim a primeira acao do rodape.
    property Item initialFocusItem: null

    readonly property real margin: 24
    // Espaço do anel de foco em volta de um controle: folga de 2 px mais o anel.
    readonly property real ringRoom: contract.focusRingWidth + 2

    ControlsText {
        id: controlsText
    }

    // Popup não leva Accessible; o controlId fica no objectName.
    objectName: controlId
    parent: Overlay.overlay
    anchors.centerIn: parent
    modal: true
    closePolicy: Popup.CloseOnEscape
    padding: 0
    width: Math.min(preferredWidth, parent ? parent.width - 2 * margin : preferredWidth)
    height: Math.min(implicitHeight, parent ? parent.height - 2 * margin : implicitHeight, maximumHeight)

    onAboutToShow: previousFocus = parent ? parent.Window.activeFocusItem : null
    onOpened: {
        const target = initialFocusItem ? initialFocusItem : firstFocusTarget();
        if (target)
            target.forceActiveFocus(Qt.OtherFocusReason);
    }
    onClosed: {
        // Not onto an item of a page that went away while the dialog was open: the open page keeps the focus.
        if (restoresFocus && previousFocus && previousFocus.visible)
            previousFocus.forceActiveFocus();
        previousFocus = null;
    }

    function contains(area, item) {
        for (let node = item; node; node = node.parent) {
            if (node === area)
                return true;
        }
        return false;
    }
    function firstInside(area) {
        const next = area.nextItemInFocusChain(true);
        return next && contains(area, next) ? next : null;
    }
    // Rola o corpo até o controle com foco, com o anel, ficar inteiro na vista.
    // Um controle com rolagem própria (a área de texto) nomeia o quadro, que é o que
    // aparece; o texto atrás dele cresce com o conteúdo. A rolagem fica nos limites.
    function reveal(item) {
        if (!item || !contains(bodyColumn, item))
            return;
        const view = scroll.contentItem as Flickable;
        if (!view)
            return;
        const shown = item.revealItem ? item.revealItem : item;
        const top = shown.mapToItem(view.contentItem, 0, 0).y - ringRoom;
        const bottom = top + shown.height + 2 * ringRoom;
        const last = Math.max(0, view.contentHeight - view.height);
        if (top < view.contentY)
            view.contentY = Math.max(0, top);
        else if (bottom > view.contentY + view.height)
            view.contentY = Math.min(last, bottom - view.height);
    }
    function firstFocusTarget() {
        const body = firstInside(bodyColumn);
        if (body)
            return body;
        if (closeButton.visible)
            return closeButton;
        return firstInside(footerRow);
    }

    Overlay.modal: Rectangle {
        objectName: "dialog-scrim"
        color: dialog.contract.scrimColor
    }

    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: dialog.contract.panelTransitionMs
        }
    }
    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1
            to: 0
            duration: dialog.contract.panelTransitionMs
        }
    }

    background: Rectangle {
        radius: dialog.contract.radiusLarge
        color: dialog.contract.highContrast ? dialog.contract.canvasColor : dialog.contract.surfaceRaisedColor
        border.width: dialog.contract.highContrast ? 2 : 0
        border.color: dialog.contract.textPrimaryColor

        AuroraShadow {
            contract: dialog.contract
            radius: parent.radius
        }
        // Uma pressão no diálogo fica nele. Um controle feito de handler, como uma opção da chave, aceita o ponto sem
        // segurá-lo; sem esta guarda, a pressão seguiria até os handlers de baixo: do diálogo de baixo ou da janela.
        // A guarda segura o ponto que ninguém do diálogo segurou e não o cede a handler nenhum; os controles e a
        // rolagem do diálogo, que pegam o ponto antes ou o tomam como item, seguem iguais.
        TapHandler {
            acceptedButtons: Qt.AllButtons
            gesturePolicy: TapHandler.WithinBounds
            grabPermissions: PointerHandler.ApprovesTakeOverByItems
        }
    }

    // Cabecalho e rodape vivem dentro do conteudo, nao nas areas do Dialog.
    header: null
    footer: null

    contentItem: ColumnLayout {
        spacing: 0

        RowLayout {
            objectName: "dialog-header"
            // The gaps live in the margins below: a visible slot with nothing in it would still take a spacing.
            spacing: 0
            Layout.fillWidth: true

            Item {
                id: leadingSlot
                // Only a shown child gives the slot its size, so an invisible one reserves nothing.
                readonly property bool shown: visibleChildren.length > 0
                implicitWidth: childrenRect.width
                implicitHeight: childrenRect.height
                Layout.preferredWidth: shown ? implicitWidth : 0
                Layout.preferredHeight: shown ? implicitHeight : 0
                Layout.alignment: Qt.AlignTop
                Layout.leftMargin: shown ? dialog.margin : 0
                Layout.topMargin: shown ? 20 : 0
                Layout.bottomMargin: shown ? 8 : 0
                Layout.rightMargin: shown ? 16 : 0
            }

            ColumnLayout {
                spacing: 4
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Layout.leftMargin: leadingSlot.shown ? 0 : dialog.margin
                Layout.topMargin: 20
                Layout.bottomMargin: 8
                Layout.rightMargin: dialog.closable ? 8 : dialog.margin

                Text {
                    objectName: "dialog-eyebrow"
                    visible: text.length > 0
                    text: dialog.eyebrow
                    textFormat: Text.PlainText
                    color: dialog.contract.accentColor
                    font.family: dialog.contract.bodyFontFamily
                    font.pixelSize: dialog.contract.typeEyebrow
                    font.letterSpacing: 1.2
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                // O título quebra linha: a pergunta da confirmação nomeia o que some.
                // Três linhas com reticências são só uma guarda.
                Text {
                    objectName: "dialog-title"
                    text: dialog.title
                    // Titles name what they act on (a playlist, a track): those names stay literal.
                    textFormat: Text.PlainText
                    color: dialog.contract.textPrimaryColor
                    font.family: dialog.contract.headingFontFamily
                    font.pixelSize: dialog.titleSize
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                    Layout.fillWidth: true
                }
                Text {
                    objectName: dialog.subtitleObjectName
                    visible: text.length > 0
                    text: dialog.subtitle
                    textFormat: Text.PlainText
                    color: dialog.contract.textSecondaryColor
                    font.family: dialog.contract.bodyFontFamily
                    font.pixelSize: dialog.contract.typeBody
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
            }
            AuroraIconButton {
                id: closeButton
                visible: dialog.closable
                contract: dialog.contract
                controlId: dialog.closeObjectName
                iconName: "close"
                text: dialog.closeText
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: 12
                Layout.rightMargin: 12
                onClicked: dialog.close()
            }
        }

        ScrollView {
            id: scroll
            objectName: dialog.scrollObjectName
            // O Tab num diálogo alto leva o controle com foco para dentro da vista.
            readonly property Item focusedItem: Window.activeFocusItem
            onFocusedItemChanged: dialog.reveal(focusedItem)
            clip: true
            contentWidth: availableWidth
            contentHeight: bodyColumn.implicitHeight + 2 * dialog.ringRoom
            implicitHeight: contentHeight + topPadding + bottomPadding
            leftPadding: dialog.margin - dialog.ringRoom
            rightPadding: dialog.margin - dialog.ringRoom
            topPadding: 0
            bottomPadding: 16 - dialog.ringRoom
            Layout.fillWidth: true
            Layout.fillHeight: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            // A barra corre na margem direita, fora do corpo, como a do estilo.
            ScrollBar.vertical: AccessibleScrollBar {
                objectName: "dialog-scrollbar"
                contract: dialog.contract
                parent: scroll
                x: scroll.mirrored ? 0 : scroll.width - width
                y: scroll.topPadding
                height: scroll.availableHeight
            }

            // A rolagem recorta no seu interior: o corpo fica recuado o bastante
            // para o anel de foco dos controles caber dentro do recorte.
            Column {
                id: bodyColumn
                x: dialog.ringRoom
                y: dialog.ringRoom
                width: scroll.availableWidth - 2 * dialog.ringRoom
                spacing: 12
            }
        }

        Item {
            objectName: "dialog-footer"
            implicitHeight: footerRow.children.length > 0 ? footerRow.implicitHeight + 24 : 0
            visible: footerRow.children.length > 0
            Layout.fillWidth: true

            Rectangle {
                width: parent.width
                height: 1
                color: dialog.contract.dividerColor
            }
            RowLayout {
                id: footerRow
                anchors.right: parent.right
                anchors.rightMargin: dialog.margin
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
            }
        }
    }
}
