pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// Lista de escolha única: cada linha tem rádio, título, selos, detalhe, texto à direita e, com hasMore, um ⋯.
// A lista é uma parada de Tab só. O cursor (currentIndex) fica separado da escolha (selectedKey): setas, Home e
// End movem o cursor; Enter, Espaço e o clique escolhem. O ⋯, o botão direito, a tecla Menu e Shift+F10 pedem o
// menu da linha sem escolher. A lista não grava a escolha: quem a usa atualiza selectedKey em onChosen.
ListView {
    id: root

    required property ShellUiContract contract
    required property string controlId
    required property string label
    // Uma entrada por linha, com key, title, detail, chips (cada um com text e tone), trailingText e hasMore.
    property var rows: []
    // A chave marcada; a chave vazia vale como qualquer outra, e uma chave que não existe deixa tudo desmarcado.
    property string selectedKey: ""
    property bool compact: false
    property int maximumVisibleRows: 5
    property string titleObjectName: controlId + "-title"
    // Nome do ⋯ de cada linha, com %1 no lugar do título da linha.
    property string moreText: controlsText.moreActionsFor
    // Verdadeiro enquanto o menu pedido pela última linha está aberto: o ⋯ dela continua à vista.
    property bool moreMenuOpen: false

    readonly property int rowHeight: compact ? 46 : 58
    readonly property int rowCount: rows ? rows.length : 0
    readonly property int visibleRows: Math.min(rowCount, maximumVisibleRows)
    // A barra só aparece quando a lista rola, e então as linhas acabam onde ela começa.
    readonly property real rowWidth: width - (verticalBar.visible ? verticalBar.width : 0)

    // Chave da linha do cursor, para ele seguir a linha quando as linhas mudam.
    property string cursorKey: ""
    property bool cursorKept: false
    // Chave da linha que pediu o menu por último.
    property string moreKey: ""

    signal chosen(int index, string key)
    signal moreRequested(int index, string key, Item opener, bool keyboard)

    function keyAt(index) {
        return String(rows[index].key);
    }
    function indexOfKey(key) {
        for (let index = 0; index < rowCount; ++index) {
            if (keyAt(index) === key)
                return index;
        }
        return -1;
    }
    function rowAt(index) {
        return itemAtIndex(index);
    }
    function moveCursor(index, reveal) {
        if (rowCount === 0) {
            currentIndex = -1;
            return;
        }
        const next = Math.max(0, Math.min(index, rowCount - 1));
        cursorKey = keyAt(next);
        cursorKept = true;
        currentIndex = next;
        if (reveal)
            positionViewAtIndex(next, ListView.Contain);
    }
    // Leva o cursor à linha da chave; sem ela, à marcada; sem marcada, à primeira.
    function restoreCursor(key) {
        let index = indexOfKey(key);
        if (index < 0)
            index = indexOfKey(selectedKey);
        moveCursor(index < 0 ? 0 : index, true);
    }
    // Depois de uma troca de linhas ou ao ganhar o foco: o cursor segue a linha onde a pessoa o deixou; se ela não o
    // moveu, ou a linha saiu, fica na marcada, que pode ainda não ter chegado, sem se prender a ela.
    function syncCursor(reveal) {
        const kept = cursorKept ? indexOfKey(cursorKey) : -1;
        if (kept >= 0) {
            moveCursor(kept, reveal);
            return;
        }
        cursorKept = false;
        if (rowCount === 0) {
            currentIndex = -1;
            return;
        }
        const marked = indexOfKey(selectedKey);
        currentIndex = marked < 0 ? 0 : marked;
        if (reveal)
            positionViewAtIndex(currentIndex, ListView.Contain);
    }
    function choose(index, reason) {
        if (!enabled || index < 0 || index >= rowCount)
            return;
        moveCursor(index, true);
        forceActiveFocus(reason);
        chosen(index, keyAt(index));
    }
    function requestMore(index, keyboard) {
        if (!enabled || index < 0 || index >= rowCount || rows[index].hasMore !== true)
            return false;
        const row = rowAt(index);
        const opener = row ? row.moreButton : null;
        if (!opener)
            return false;
        moveCursor(index, keyboard);
        moreKey = keyAt(index);
        moreRequested(index, moreKey, opener, keyboard);
        return true;
    }

    objectName: controlId
    // O modelo é o número de linhas, e cada linha lê a sua entrada de rows: linhas novas com o mesmo número só
    // atualizam as que existem, que guardam o cursor, o ⋯ do menu aberto e a rolagem.
    model: rowCount
    spacing: 2
    implicitHeight: visibleRows > 0 ? visibleRows * rowHeight + (visibleRows - 1) * spacing : 0
    clip: true
    // Sem cache, como toda lista virtualizada com foco: só as linhas à vista e a do cursor existem.
    cacheBuffer: 0
    boundsBehavior: Flickable.StopAtBounds
    keyNavigationEnabled: false
    activeFocusOnTab: enabled && rowCount > 0
    opacity: groupInteraction.opacity
    Accessible.role: Accessible.List
    Accessible.id: controlId
    Accessible.name: label
    Accessible.focusable: activeFocusOnTab
    Accessible.focused: activeFocus

    onModelChanged: syncCursor(activeFocus)
    // Com o mesmo número de linhas o modelo não muda; com outro, onModelChanged sincroniza depois da troca. Aqui
    // rowCount pode ainda ter o número antigo, então a conta vem de rows.
    onRowsChanged: {
        if (count === (rows ? rows.length : 0))
            syncCursor(activeFocus);
    }
    onActiveFocusChanged: {
        if (activeFocus)
            syncCursor(true);
    }
    Keys.onPressed: event => {
        if (!enabled || rowCount === 0)
            return;
        if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && event.modifiers === Qt.ShiftModifier)) {
            if (requestMore(currentIndex, true))
                event.accepted = true;
            return;
        }
        if (event.modifiers !== Qt.NoModifier && event.modifiers !== Qt.KeypadModifier)
            return;
        switch (event.key) {
        case Qt.Key_Up:
            moveCursor(currentIndex - 1, true);
            break;
        case Qt.Key_Down:
            moveCursor(currentIndex + 1, true);
            break;
        case Qt.Key_Home:
            moveCursor(0, true);
            break;
        case Qt.Key_End:
            moveCursor(rowCount - 1, true);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            if (!event.isAutoRepeat)
                choose(currentIndex, Qt.TabFocusReason);
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    ControlsText {
        id: controlsText
    }
    AuroraInteraction {
        id: groupInteraction
        contract: root.contract
        enabled: root.enabled
    }

    ScrollBar.vertical: AccessibleScrollBar {
        id: verticalBar
        objectName: root.controlId + "-scrollbar"
        contract: root.contract
        visible: root.contentHeight > root.height
    }

    delegate: Item {
        id: row

        required property int index
        readonly property var entry: (root.rows ?? [])[index] ?? ({})
        readonly property string key: String(entry.key)
        readonly property string title: entry.title !== undefined ? String(entry.title) : ""
        readonly property string detail: entry.detail !== undefined ? String(entry.detail) : ""
        readonly property string trailingText: entry.trailingText !== undefined ? String(entry.trailingText) : ""
        readonly property var chips: entry.chips !== undefined ? entry.chips : []
        readonly property bool hasMore: entry.hasMore === true
        readonly property bool marked: key === root.selectedKey
        // Quando a janela fecha, a lista pode sumir antes das linhas, e o hover, o cursor e o tema que mudam ainda
        // reavaliam o que depende deles. Por isso o que vem da lista fica nestas cópias, que só a lista reavalia, e o
        // resto da linha lê só a própria linha.
        readonly property ShellUiContract contract: root.contract
        readonly property bool listFocused: root.activeFocus
        readonly property bool listEnabled: root.enabled
        readonly property bool menuOpenHere: root.moreMenuOpen && root.moreKey === key
        readonly property bool cursorFocused: listFocused && ListView.isCurrentItem
        readonly property bool hovered: hover.hovered
        readonly property bool moreShown: hasMore && listEnabled && (hovered || cursorFocused || menuOpenHere)
        readonly property Item moreButton: moreLoader.item as Item

        width: root.rowWidth
        height: root.rowHeight
        Accessible.role: Accessible.ListItem
        Accessible.name: [title, detail, trailingText].filter(part => part.length > 0).join(" · ")
        Accessible.description: chips.map(chip => String(chip.text)).join(" · ")
        Accessible.focusable: row.listEnabled
        Accessible.focused: cursorFocused
        Accessible.selectable: true
        Accessible.selected: marked
        Accessible.onPressAction: root.choose(row.index, Qt.OtherFocusReason)

        HoverHandler {
            id: hover
            enabled: row.listEnabled
        }
        TapHandler {
            id: tap
            enabled: row.listEnabled
            onTapped: root.choose(row.index, Qt.MouseFocusReason)
        }
        TapHandler {
            enabled: row.listEnabled
            acceptedButtons: Qt.RightButton
            onTapped: root.requestMore(row.index, false)
        }

        AuroraInteraction {
            id: interaction
            contract: row.contract
            enabled: row.listEnabled
            hovered: row.hovered
            pressed: tap.pressed
        }

        Rectangle {
            objectName: "choice-row-background"
            anchors.fill: parent
            radius: row.contract.radiusControl
            color: {
                if (row.contract.highContrast)
                    return Qt.rgba(0, 0, 0, 0);
                if (row.marked)
                    return interaction.tint(row.contract.selectionColor);
                if (interaction.pressed)
                    return interaction.tint(row.contract.hoverColor);
                return row.hovered ? row.contract.hoverColor : Qt.rgba(0, 0, 0, 0);
            }
            // Em alto contraste a marcada leva o contorno na cor de destaque do sistema, e o hover, na cor do texto.
            border.width: row.contract.highContrast && (row.marked || row.hovered) ? 2 : 0
            border.color: row.marked ? interaction.ink(row.contract.accentColor) : row.contract.textPrimaryColor
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: row.hasMore ? 4 : 12
            spacing: root.compact ? 12 : 14

            Rectangle {
                objectName: "choice-radio"
                implicitWidth: 18
                implicitHeight: 18
                radius: 9
                color: "transparent"
                border.width: 2
                border.color: {
                    if (row.marked)
                        return interaction.ink(row.contract.accentColor);
                    return interaction.ink(row.contract.highContrast ? row.contract.textPrimaryColor : row.contract.textSecondaryColor);
                }
                Layout.alignment: Qt.AlignVCenter

                Rectangle {
                    objectName: "choice-radio-dot"
                    anchors.centerIn: parent
                    width: 8
                    height: 8
                    radius: 4
                    color: interaction.ink(row.contract.accentColor)
                    visible: row.marked
                }
            }

            ColumnLayout {
                spacing: 2
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter

                RowLayout {
                    spacing: 8
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0

                    Text {
                        objectName: root.titleObjectName
                        text: row.title
                        textFormat: Text.PlainText
                        color: interaction.ink(row.contract.textPrimaryColor)
                        font.family: row.contract.bodyFontFamily
                        font.pixelSize: row.contract.typeBody
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        Accessible.ignored: true
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.maximumWidth: implicitWidth
                    }
                    Repeater {
                        model: row.chips
                        delegate: AuroraChip {
                            required property var modelData
                            contract: row.contract
                            text: String(modelData.text)
                            tone: modelData.tone !== undefined ? modelData.tone : AuroraChip.Neutral
                            Accessible.ignored: true
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                }
                Text {
                    objectName: "choice-row-detail"
                    visible: text.length > 0
                    text: row.detail
                    textFormat: Text.PlainText
                    color: interaction.ink(row.contract.textSecondaryColor)
                    font.family: row.contract.bodyFontFamily
                    font.pixelSize: row.contract.typeCaption
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    Accessible.ignored: true
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                }
            }

            Text {
                objectName: "choice-row-trailing"
                visible: text.length > 0
                text: row.trailingText
                textFormat: Text.PlainText
                color: interaction.ink(row.contract.textSecondaryColor)
                font.family: row.contract.bodyFontFamily
                font.pixelSize: row.contract.typeCaption
                Accessible.ignored: true
                Layout.alignment: Qt.AlignVCenter
            }

            // O ⋯ só existe nas linhas com hasMore; o espaço dele fica reservado para o texto não pular.
            Loader {
                id: moreLoader
                active: row.hasMore
                visible: active
                Layout.preferredWidth: row.contract.controlTargetMinimum
                Layout.preferredHeight: row.contract.controlTargetMinimum
                Layout.alignment: Qt.AlignVCenter
                sourceComponent: AuroraIconButton {
                    contract: row.contract
                    controlId: root.controlId + "-more"
                    iconName: "more"
                    drawnSize: 32
                    iconSize: 16
                    tonal: true
                    visible: row.moreShown
                    activeFocusOnTab: false
                    focusPolicy: Qt.NoFocus
                    text: root.moreText.arg(row.title)
                    onClicked: root.requestMore(row.index, false)
                }
            }
        }

        AuroraFocusRing {
            target: row
            contract: row.contract
            targetRadius: row.contract.radiusControl
            inside: true
            shown: row.cursorFocused
        }
    }
}
