import QtQuick
import MusicPlayer.M0

// Círculo com um ícone (64 px e ícone de 28 por padrão): a peça de cima dos estados vazio e de erro.
Rectangle {
    id: root

    required property ShellUiContract contract
    property string iconName
    property real diameter: 64
    property real iconSize: 28
    property color iconColor: contract.highContrast ? contract.textPrimaryColor : contract.accentColor

    objectName: "empty-icon-circle"
    implicitWidth: diameter
    implicitHeight: diameter
    radius: diameter / 2
    color: contract.highContrast ? contract.canvasColor : contract.selectionColor
    border.width: contract.highContrast ? 2 : 0
    border.color: contract.textPrimaryColor

    ShellIcon {
        objectName: "empty-icon"
        anchors.centerIn: parent
        iconName: root.iconName
        size: root.iconSize
        color: root.iconColor
    }
}
