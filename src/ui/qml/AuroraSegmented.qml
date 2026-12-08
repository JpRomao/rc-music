pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// Segmented switch: a group of exclusive options, in the radio group pattern.
// Only the chosen option enters the Tab order; the arrows move and choose.
// Whoever mirrors an external state should drive currentIndex with a Binding element
// and write the new value back in onActivated, since choosing assigns currentIndex.
FocusScope {
    id: root

    required property ShellUiContract contract
    required property string controlId
    required property string label
    // List of texts, one per option.
    required property var options
    // -1 leaves the switch without a choice: no option checked, and the first is the Tab stop until a choice is made.
    property int currentIndex: 0
    readonly property bool hasChoice: currentIndex >= 0 && currentIndex < options.length
    // Where Shift+Tab goes from the chosen option; empty follows the window order.
    property Item backtabItem: null
    // Maximum width of the switch. When the sum of the natural widths exceeds it, the options split the width equally
    // and the text wraps by word, without ellipsis; all grow to the height of the tallest text.
    property real maximumWidth: Infinity
    // The limit as the layout uses it: a negative one counts as no room, never as less.
    readonly property real effectiveMaximumWidth: Math.max(0, maximumWidth)
    // The narrowest an option gets when the options share a small width: the padding of its label and a little text.
    readonly property real minimumWrappedOptionWidth: 48

    // Sum of the option widths without line wrapping, measured by a hidden text for each.
    readonly property real naturalWidth: {
        let total = 0;
        for (const child of row.children) {
            if (child !== repeater)
                total += child.naturalWidth;
        }
        return total;
    }
    // No room at all is a limit the owner has not laid out yet (a row before its first layout): the options keep their
    // natural width until there is one, so the first layout is not a tall column of broken words.
    readonly property bool wraps: effectiveMaximumWidth > 0 && naturalWidth > effectiveMaximumWidth
    readonly property real optionHeight: {
        if (!wraps)
            return contract.controlTargetMinimum;
        let tallest = 0;
        for (const child of row.children) {
            if (child !== repeater)
                tallest = Math.max(tallest, child.labelHeight);
        }
        return Math.max(contract.controlTargetMinimum, tallest + 12);
    }

    signal activated(int index)

    objectName: controlId
    activeFocusOnTab: false
    implicitWidth: row.implicitWidth
    implicitHeight: optionHeight
    width: implicitWidth
    height: implicitHeight
    opacity: groupInteraction.opacity
    Accessible.role: Accessible.Grouping
    Accessible.id: controlId
    Accessible.name: label

    // Chooses the option and takes focus to it; only signals when the choice changes.
    function select(index) {
        if (!enabled || index < 0 || index >= options.length)
            return;
        const changed = index !== currentIndex;
        // Focus changes first: the option that loses it cannot leave the Tab order with focus.
        const target = repeater.itemAt(index);
        if (target)
            target.forceActiveFocus(Qt.TabFocusReason);
        currentIndex = index;
        if (changed)
            activated(index);
    }

    Rectangle {
        id: rail
        objectName: "segmented-rail"
        anchors.fill: parent
        radius: root.contract.radiusControl
        color: root.contract.highContrast ? root.contract.canvasColor : root.contract.selectionColor
        border.width: root.contract.highContrast ? 2 : 0
        border.color: groupInteraction.inactive ? root.contract.disabledTextColor : root.contract.textPrimaryColor

        Row {
            id: row
            height: parent.height

            Repeater {
                id: repeater
                model: root.options

                delegate: Item {
                    id: option

                    required property int index
                    required property var modelData
                    readonly property bool chosen: option.index === root.currentIndex
                    readonly property bool hovered: hover.hovered
                    readonly property bool down: tap.pressed
                    readonly property bool filled: chosen && !(root.contract.highContrast && groupInteraction.inactive)
                    readonly property real naturalWidth: Math.max(64, naturalLabel.implicitWidth + 32)
                    readonly property real labelHeight: segmentLabel.height

                    objectName: root.controlId + "-" + option.index
                    width: root.wraps ? Math.max(root.minimumWrappedOptionWidth, root.effectiveMaximumWidth / root.options.length) : naturalWidth
                    height: root.optionHeight
                    // An option with focus stays in the Tab order even if the choice changes from outside.
                    activeFocusOnTab: chosen || activeFocus || (!root.hasChoice && option.index === 0)
                    KeyNavigation.backtab: root.backtabItem
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: String(option.modelData)
                    Accessible.checkable: true
                    Accessible.checked: chosen
                    Accessible.focusable: root.enabled
                    Accessible.focused: activeFocus
                    Accessible.onPressAction: root.select(option.index)

                    Keys.onPressed: event => {
                        let target = -1;
                        if (event.key === Qt.Key_Left)
                            target = option.index - 1;
                        else if (event.key === Qt.Key_Right)
                            target = option.index + 1;
                        else if (event.key === Qt.Key_Home)
                            target = 0;
                        else if (event.key === Qt.Key_End)
                            target = root.options.length - 1;
                        else if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                            target = option.index;
                        else
                            return;
                        root.select(target);
                        event.accepted = true;
                    }

                    HoverHandler {
                        id: hover
                    }
                    TapHandler {
                        id: tap
                        onTapped: root.select(option.index)
                    }

                    AuroraInteraction {
                        id: interaction
                        contract: root.contract
                        enabled: option.enabled
                        hovered: option.hovered
                        pressed: option.down
                    }

                    Rectangle {
                        objectName: "segment-pill"
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: root.contract.radiusControl - 3
                        visible: option.filled || (!root.contract.highContrast && (option.hovered || option.down))
                        color: {
                            if (root.contract.highContrast)
                                return option.filled ? root.contract.accentColor : root.contract.canvasColor;
                            return option.chosen ? interaction.tint(root.contract.surfaceColor) : interaction.tint(root.contract.selectionColor);
                        }
                    }

                    // Measures the label's natural width; the visible label may wrap, and measuring by it
                    // would tie the option's width, and the label's own, to the wrapped text.
                    // It is measured in the chosen (bold) weight for every option, so the wrap decision
                    // does not change when the choice moves.
                    Text {
                        id: naturalLabel
                        visible: false
                        text: segmentLabel.text
                        font.family: segmentLabel.font.family
                        font.pixelSize: segmentLabel.font.pixelSize
                        font.weight: Font.DemiBold
                    }

                    Text {
                        id: segmentLabel
                        objectName: "segment-label"
                        anchors.horizontalCenter: parent.horizontalCenter
                        // Without wrapping, the width comes from the hidden text: reading the label's own implicit width, which still
                        // wraps when the decision changes, would close a loop.
                        width: root.wraps ? Math.max(0, option.width - 32) : naturalLabel.implicitWidth
                        y: (parent.height - height) / 2 - 2
                        text: String(option.modelData)
                        // A word wider than the option breaks inside it instead of overflowing.
                        wrapMode: root.wraps ? Text.Wrap : Text.NoWrap
                        horizontalAlignment: Text.AlignHCenter
                        font.family: root.contract.bodyFontFamily
                        font.pixelSize: root.contract.typeBody
                        font.weight: option.chosen ? Font.DemiBold : Font.Normal
                        color: {
                            if (groupInteraction.inactive && root.contract.highContrast)
                                return root.contract.disabledTextColor;
                            if (option.chosen)
                                return root.contract.highContrast ? root.contract.accentTextColor : root.contract.accentColor;
                            return root.contract.textPrimaryColor;
                        }
                    }

                    // The mark sits under the last line, at the width of the widest line when the text wraps.
                    Rectangle {
                        objectName: "state-mark"
                        width: root.wraps ? segmentLabel.contentWidth : segmentLabel.width
                        height: 3
                        radius: 1.5
                        x: segmentLabel.x + (segmentLabel.width - width) / 2
                        y: segmentLabel.y + segmentLabel.height + 1
                        color: root.contract.highContrast ? groupInteraction.ink(root.contract.accentTextColor) : root.contract.accentColor
                        visible: option.chosen
                    }

                    AuroraFocusRing {
                        target: option
                        contract: root.contract
                        targetRadius: root.contract.radiusControl
                        inside: true
                    }
                }
            }
        }
    }

    AuroraInteraction {
        id: groupInteraction
        contract: root.contract
        enabled: root.enabled
    }
}
