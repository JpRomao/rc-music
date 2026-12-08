import QtQuick
import MusicPlayer.M0

// State rules shared by the interactive Aurora pieces: disabled opacity
// and hover and pressed layer over the resting color.
// Inputs are booleans: whoever uses it binds each one to the control's right state.
QtObject {
    id: root
    required property ShellUiContract contract
    required property bool enabled
    property bool hovered: false
    property bool pressed: false
    // Strength of the hover and pressed layer; lower where colored text would lose contrast.
    property real layerScale: 1

    readonly property bool inactive: !enabled
    // In high contrast the disabled state does not fade: the color changes.
    readonly property real opacity: contract.highContrast || enabled ? 1 : 0.4
    readonly property color layerColor: Qt.color(contract.textPrimaryColor)

    // Ink color: in high contrast and disabled it becomes the disabled color.
    function ink(color) {
        return contract.highContrast && inactive ? contract.disabledTextColor : color;
    }

    function tint(rest) {
        if (pressed)
            return Qt.tint(rest, Qt.rgba(layerColor.r, layerColor.g, layerColor.b, 0.12 * layerScale));
        if (hovered)
            return Qt.tint(rest, Qt.rgba(layerColor.r, layerColor.g, layerColor.b, 0.06 * layerScale));
        return rest;
    }
}
