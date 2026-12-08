import QtQuick
import QtQuick.Controls
import MusicPlayer.M0

// Menu separator: 1 px line with 6 px of vertical margin.
MenuSeparator {
    id: separator

    required property ShellUiContract contract

    leftPadding: 6
    rightPadding: 6
    topPadding: 6
    bottomPadding: 6

    contentItem: Rectangle {
        implicitHeight: 1
        color: separator.contract.dividerColor
    }
}
