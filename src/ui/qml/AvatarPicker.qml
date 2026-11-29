pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// One Tab stop for the bundled avatars: arrows move, Space or Enter chooses,
// and a click chooses directly. Each avatar is round; the chosen one keeps the ring of the
// Aurora avatar, and the focus adds a round ring outside it, inside the cell.
GridView {
    id: root
    required property ShellUiContract contract
    property int selectedIndex: -1
    property int avatarCount: 20
    property string optionObjectName: ""
    // Set by the owner from the width it has: Math.min(10, Math.max(4, Math.floor(width / cellSize))).
    property int columns: 10
    // The color of the ground under the grid: the round avatars cover their corners with it.
    property color avatarBackgroundColor: contract.surfaceColor
    readonly property int cellSize: contract.controlTargetPreferred + contract.spacingUnit * 2
    signal avatarChosen(int index)

    function choose(index) {
        if (index < 0 || index >= count)
            return;
        currentIndex = index;
        avatarChosen(index);
    }
    function syncCurrent() {
        if (selectedIndex >= 0 && selectedIndex < count)
            currentIndex = selectedIndex;
    }

    implicitWidth: columns * cellSize
    implicitHeight: Math.ceil(avatarCount / columns) * cellSize
    cellWidth: cellSize
    cellHeight: cellSize
    model: avatarCount
    interactive: false
    clip: false
    keyNavigationEnabled: true
    keyNavigationWraps: false
    activeFocusOnTab: true
    highlightFollowsCurrentItem: false
    Accessible.role: Accessible.List
    Accessible.name: labels.avatar
    Accessible.focusable: true
    Component.onCompleted: syncCurrent()
    onSelectedIndexChanged: syncCurrent()
    onCountChanged: syncCurrent()
    onActiveFocusChanged: {
        if (activeFocus && currentIndex < 0)
            currentIndex = Math.max(0, selectedIndex);
    }
    Keys.onSpacePressed: event => {
        root.choose(root.currentIndex);
        event.accepted = true;
    }
    Keys.onReturnPressed: event => {
        root.choose(root.currentIndex);
        event.accepted = true;
    }
    Keys.onEnterPressed: event => {
        root.choose(root.currentIndex);
        event.accepted = true;
    }

    ProfileText {
        id: labels
    }

    delegate: Item {
        id: cell
        required property int index
        readonly property bool selected: index === root.selectedIndex
        readonly property bool focused: GridView.isCurrentItem && root.activeFocus
        objectName: root.optionObjectName + "avatar-option-" + index
        width: root.cellWidth
        height: root.cellHeight
        Accessible.role: Accessible.RadioButton
        Accessible.name: labels.avatarOption.replace("{number}", index + 1)
        Accessible.checkable: true
        Accessible.checked: selected
        Accessible.focusable: true
        Accessible.focused: focused
        Accessible.onPressAction: root.choose(index)

        AuroraAvatar {
            objectName: "avatar-option-avatar"
            anchors.centerIn: parent
            contract: root.contract
            size: root.cellSize - 16
            backgroundColor: root.avatarBackgroundColor
            selected: cell.selected
            source: "qrc:/rc_music/avatars/avatar-" + String(cell.index + 1).padStart(2, "0") + ".svg"
        }
        // Round, along the edge of the cell: outside the ring of the choice, which sits 4 px around the avatar.
        AuroraFocusRing {
            target: cell
            contract: root.contract
            inside: true
            shown: cell.focused
            targetRadius: width / 2
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.forceActiveFocus(Qt.MouseFocusReason);
                root.choose(cell.index);
            }
        }
    }
}
