import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// Aviso flutuante sobre a janela: ícone, título e ações numa linha, barra de progresso indeterminada, contagem e
// conselho. Quem usa o posiciona; a peça não é um Popup, então não cerca o Tab, e não anuncia nada sozinha.
Control {
    id: root

    required property ShellUiContract contract
    required property string controlId
    property string iconName: "folder-open"
    property string title
    // A linha de contagens, abaixo da barra.
    property string text
    // Texto extra, com quebra de linha; vazio, some.
    property string advice
    // Os tons do AuroraNotice: em Warning e Error, o ícone e o traço da esquerda levam a cor do tom.
    property int tone: AuroraNotice.Info
    // Mostra a barra.
    property bool busy: false
    // Anima a barra; com movimento reduzido, quem usa passa falso e a barra fica parada à vista.
    property bool running: false
    property string barObjectName: controlId + "-bar"
    // Os nomes da linha de contagens e do conselho; quem usa pode dar os seus.
    property string textObjectName: "floating-notice-text"
    property string adviceObjectName: "floating-notice-advice"
    // Botões AuroraButton (Quiet ou Tonal) à direita do título.
    default property alias actions: actionsRow.data

    readonly property bool toned: tone === AuroraNotice.Warning || tone === AuroraNotice.Error
    // Quando o título inteiro e as ações não cabem juntos na primeira linha, as ações descem para uma linha
    // própria no fim do cartão, à direita, e o título fica com a largura toda.
    readonly property bool actionsBelow: actionsRow.implicitWidth > 0 && titleRow.spacing * 2 + icon.implicitWidth + titleText.implicitWidth + actionsRow.implicitWidth > availableWidth
    readonly property color toneColor: tone === AuroraNotice.Error ? contract.errorColor : (tone === AuroraNotice.Warning ? contract.warningColor : contract.textSecondaryColor)

    ControlsText {
        id: controlsText
    }

    objectName: controlId
    topPadding: 14
    bottomPadding: 14
    leftPadding: 16
    rightPadding: 16
    implicitWidth: 380
    implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding

    Accessible.role: Accessible.StaticText
    Accessible.id: controlId
    Accessible.name: controlsText.noticeName(controlsText.noticeName(title, text), advice)

    background: Rectangle {
        radius: root.contract.radiusLarge
        color: root.contract.highContrast ? root.contract.canvasColor : root.contract.surfaceRaisedColor
        border.width: root.contract.highContrast ? 2 : 0
        border.color: root.contract.textPrimaryColor

        AuroraShadow {
            contract: root.contract
            radius: parent.radius
        }
        // O traço da esquerda, entre as curvas dos cantos.
        Rectangle {
            objectName: "floating-notice-stripe"
            visible: root.toned
            x: parent.border.width
            y: parent.radius
            width: 3
            height: Math.max(0, parent.height - 2 * parent.radius)
            radius: 1.5
            color: root.toneColor
        }
    }

    contentItem: ColumnLayout {
        spacing: 8

        RowLayout {
            id: titleRow
            spacing: 12
            Layout.fillWidth: true

            ShellIcon {
                id: icon
                objectName: "floating-notice-icon"
                iconName: root.iconName
                size: 20
                color: root.toneColor
                Layout.alignment: Qt.AlignVCenter
            }
            Text {
                id: titleText
                objectName: "floating-notice-title"
                visible: text.length > 0
                text: root.title
                textFormat: Text.PlainText
                color: root.contract.textPrimaryColor
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeBody
                font.weight: Font.DemiBold
                maximumLineCount: 1
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
            }
            // As ações moram aqui ou, sem espaço, na linha do fim (actionsBelow).
            RowLayout {
                id: actionsRow
                parent: root.actionsBelow ? bottomRow : titleRow
                spacing: 8
                visible: children.length > 0
                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            }
        }
        // Barra indeterminada: um trecho de 30% corre da esquerda para a direita, em laço, só com running.
        // Parada, mostra o trilho com o trecho no início.
        Rectangle {
            id: bar
            objectName: root.barObjectName
            readonly property bool running: root.busy && root.running
            visible: root.busy
            implicitHeight: 4
            radius: 2
            color: root.contract.highContrast ? root.contract.canvasColor : root.contract.dividerColor
            border.width: root.contract.highContrast ? 1 : 0
            border.color: root.contract.textPrimaryColor
            clip: true
            Layout.fillWidth: true
            Layout.preferredHeight: 4
            Accessible.role: Accessible.ProgressBar
            Accessible.name: root.title

            onRunningChanged: {
                if (!running)
                    segment.x = 0;
            }

            Rectangle {
                id: segment
                objectName: "floating-notice-bar-segment"
                x: 0
                width: bar.width * 0.3
                height: bar.height
                radius: 2
                color: root.contract.accentColor
            }
            NumberAnimation {
                objectName: "floating-notice-bar-sweep"
                target: segment
                property: "x"
                from: -segment.width
                to: bar.width
                duration: 1200
                loops: Animation.Infinite
                running: bar.running
            }
        }
        Text {
            objectName: root.textObjectName
            visible: text.length > 0
            text: root.text
            textFormat: Text.PlainText
            color: root.contract.textSecondaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Text {
            objectName: root.adviceObjectName
            visible: text.length > 0
            text: root.advice
            textFormat: Text.PlainText
            color: root.contract.textPrimaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
        // A linha das ações quando elas não cabem ao lado do título.
        RowLayout {
            id: bottomRow
            objectName: "floating-notice-bottom-actions"
            visible: root.actionsBelow
            spacing: 0
            Layout.fillWidth: true

            Item {
                Layout.fillWidth: true
            }
        }
    }
}
