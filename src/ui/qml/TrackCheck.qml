import QtQuick
import MusicPlayer.M0

// The check mark of a track that can be marked for a batch action, drawn as a checkbox. Takes no focus: the list or
// the grid keeps it, and the row or card says to the screen reader whether it is checked.
Rectangle {
    id: root

    required property ShellUiContract contract
    property bool marked: false
    // The row or card wears the system selection (high contrast): the mark takes its ink.
    property bool selected: false
    readonly property color ink: {
        if (selected)
            return contract.accentTextColor;
        if (marked)
            return contract.accentColor;
        return contract.highContrast ? contract.textPrimaryColor : contract.textSecondaryColor;
    }

    implicitWidth: 20
    implicitHeight: 20
    radius: 6
    color: marked ? ink : (contract.highContrast ? "transparent" : contract.surfaceColor)
    border.width: 2
    border.color: ink
    Accessible.ignored: true

    ShellIcon {
        objectName: "check-icon"
        anchors.centerIn: parent
        iconName: "check"
        size: 14
        color: root.selected ? root.contract.selectionColor : root.contract.accentTextColor
        visible: root.marked
    }
}
