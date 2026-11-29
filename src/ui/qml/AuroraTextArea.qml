import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// Area de texto de varias linhas, com o mesmo desenho do AuroraTextField: fundo
// preenchido, linha na base como marca de estado e anel de foco em volta do quadro
// visivel (nao da altura do texto, que cresce com o conteudo). O quadro tem a altura
// de visibleLines linhas e o conteudo rola dentro dele. Tab e Shift+Tab passam o
// foco adiante e atras em vez de inserir tabulacao.
ColumnLayout {
    id: root

    required property ShellUiContract contract
    required property string controlId
    required property string label
    property alias text: area.text
    property alias placeholderText: area.placeholderText
    property int visibleLines: 4
    readonly property alias input: area

    activeFocusOnTab: false
    spacing: 4

    ScrollView {
        id: frame
        objectName: "textarea-frame"
        Layout.fillWidth: true
        Layout.preferredHeight: root.visibleLines * metrics.lineSpacing + area.topPadding + area.bottomPadding

        background: Rectangle {
            objectName: "field-background"
            radius: root.contract.radiusControl
            color: root.contract.highContrast ? root.contract.canvasColor : interaction.tint(root.contract.surfaceColor)
            border.width: root.contract.highContrast ? 2 : 0
            border.color: interaction.inactive ? root.contract.disabledTextColor : area.activeFocus ? root.contract.accentColor : root.contract.textPrimaryColor

            Rectangle {
                objectName: "field-line"
                visible: !root.contract.highContrast
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: area.activeFocus ? 2 : 1
                color: area.activeFocus ? root.contract.focusColor : root.contract.textSecondaryColor
            }

            AuroraFocusRing {
                target: frame
                contract: root.contract
                targetRadius: root.contract.radiusControl
                shown: area.activeFocus
            }
        }

        TextArea {
            id: area
            objectName: root.controlId
            // The page reveals the frame, not the text, which grows with the content.
            property Item revealItem: frame
            activeFocusOnTab: true
            hoverEnabled: true
            opacity: interaction.opacity
            wrapMode: TextEdit.NoWrap
            // The placeholder must not set the width of the empty box: it is elided inside the frame instead.
            implicitWidth: contentWidth + leftPadding + rightPadding
            // The frame draws the field; Basic high contrast would add a second border inside it.
            background: null
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeBody
            color: interaction.inactive && root.contract.highContrast ? root.contract.disabledTextColor : root.contract.textPrimaryColor
            placeholderTextColor: root.contract.textSecondaryColor
            selectionColor: root.contract.accentColor
            selectedTextColor: root.contract.accentTextColor
            leftPadding: 12
            rightPadding: 12
            topPadding: 8
            bottomPadding: 8
            Accessible.id: root.controlId
            Accessible.name: root.label

            Keys.onTabPressed: event => {
                nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason);
                event.accepted = true;
            }
            Keys.onBacktabPressed: event => {
                nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason);
                event.accepted = true;
            }
        }
    }

    FontMetrics {
        id: metrics
        font: area.font
    }

    AuroraInteraction {
        id: interaction
        contract: root.contract
        enabled: area.enabled
        hovered: area.hovered
    }
}
