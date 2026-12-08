import QtQuick
import MusicPlayer.M0

// Focus ring: 3 px in focusColor, separated from the target by a 2 px gap,
// visible only with active focus. Meant to be a child of the target; whoever marks another
// area adjusts areaX, areaY, areaWidth and areaHeight, in the coordinates of the ring's parent.
// With inside, the ring stays inside the area, for flush items (menus and lists).
Rectangle {
    id: root
    required property Item target
    required property ShellUiContract contract
    property real targetRadius: 0
    property real areaX: 0
    property real areaY: 0
    property real areaWidth: target.width
    property real areaHeight: target.height
    // When the ring shows; by default, with the target's active focus.
    property bool shown: target.activeFocus
    property bool inside: false

    readonly property real gap: 2
    readonly property real outset: inside ? 0 : gap + contract.focusRingWidth

    objectName: "focus-ring"
    x: areaX - outset
    y: areaY - outset
    width: areaWidth + 2 * outset
    height: areaHeight + 2 * outset
    radius: targetRadius + outset
    color: "transparent"
    border.width: contract.focusRingWidth
    border.color: contract.focusColor
    visible: shown
    z: 10
}
