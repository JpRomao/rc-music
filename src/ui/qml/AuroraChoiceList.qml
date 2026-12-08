pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// Single-choice list: each row has a radio, title, badges, detail, trailing text and, with hasMore, a ⋯.
// The list is a single Tab stop. The cursor (currentIndex) is separate from the choice (selectedKey): arrows, Home and
// End move the cursor; Enter, Space and click choose. The ⋯, right button, Menu key and Shift+F10 request the
// row menu without choosing. The list does not store the choice: whoever uses it updates selectedKey in onChosen.
ListView {
    id: root

    required property ShellUiContract contract
    required property string controlId
    required property string label
    // One entry per row, with key, title, detail, chips (each with text and tone), trailingText and hasMore.
    property var rows: []
    // The checked key; the empty key counts like any other, and a key that does not exist leaves everything unchecked.
    property string selectedKey: ""
    property bool compact: false
    property int maximumVisibleRows: 5
    property string titleObjectName: controlId + "-title"
    // Name of each row's ⋯, with %1 in place of the row title.
    property string moreText: controlsText.moreActionsFor
    // True while the menu requested by the last row is open: its ⋯ stays in view.
    property bool moreMenuOpen: false

    readonly property int rowHeight: compact ? 46 : 58
    readonly property int rowCount: rows ? rows.length : 0
    readonly property int visibleRows: Math.min(rowCount, maximumVisibleRows)
    // The bar only appears when the list scrolls, and then the rows end where it begins.
    readonly property real rowWidth: width - (verticalBar.visible ? verticalBar.width : 0)

    // Key of the cursor row, so the cursor follows the row when the rows change.
    property string cursorKey: ""
    property bool cursorKept: false
    // Key of the row that requested the menu last.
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
    // Takes the cursor to the row of the key; without it, to the checked one; without a checked one, to the first.
    function restoreCursor(key) {
        let index = indexOfKey(key);
        if (index < 0)
            index = indexOfKey(selectedKey);
        moveCursor(index < 0 ? 0 : index, true);
    }
    // After a row swap or on gaining focus: the cursor follows the row where the person left it; if they did not
    // move it, or the row is gone, it stays on the checked one, which may not have arrived yet, without sticking to it.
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
    // The model is the number of rows, and each row reads its entry from rows: new rows with the same number only
    // update the existing ones, which keep the cursor, the open menu's ⋯ and the scroll position.
    model: rowCount
    spacing: 2
    implicitHeight: visibleRows > 0 ? visibleRows * rowHeight + (visibleRows - 1) * spacing : 0
    clip: true
    // No cache, like any virtualized list with focus: only the rows in view and the cursor's row exist.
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
    // With the same number of rows the model does not change; with another, onModelChanged syncs after the swap. Here
    // rowCount may still have the old number, so the count comes from rows.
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
        // When the window closes, the list may disappear before the rows, and the hover, cursor and theme that change still
        // re-evaluate what depends on them. So what comes from the list lives in these copies, which only the list re-evaluates, and the
        // rest of the row reads only its own row.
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
            // In high contrast the checked row gets the outline in the system accent color, and the hover, in the text color.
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

            // The ⋯ only exists on rows with hasMore; its space stays reserved so the text does not jump.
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
