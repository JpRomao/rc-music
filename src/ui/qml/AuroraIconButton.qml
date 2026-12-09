import QtQuick
import QtQuick.Controls
import MusicPlayer.M0

AbstractButton {
    id: control

    required property ShellUiContract contract
    required property string controlId
    required property string iconName
    property bool tonal: false
    // Accent: full circle or square in accentColor, with the icon in accentTextColor.
    property bool accent: false
    // Elevated: elevated surface background with shadow, to overlay a cover.
    property bool raised: false
    property bool round: false
    // Drawn size; the touch area keeps the contract's minimum.
    property int drawnSize: 40
    property int iconSize: 20
    // Reason for the disabled state, or shortcut: goes to the screen reader and the tooltip.
    property string description
    // False on an open/close button: it stays checkable for the screen reader, but the icon already says the state,
    // so the checked state gets no dot or fill.
    property bool drawsChecked: true
    readonly property bool shownChecked: checked && drawsChecked

    // Disabled in high contrast: the color changes instead of fading.
    readonly property bool hcDisabled: contract.highContrast && interaction.inactive
    readonly property bool outlined: contract.highContrast && (tonal || raised) && !shownChecked && !accent
    readonly property bool hasFill: {
        if (hcDisabled)
            return false;
        if (contract.highContrast)
            return shownChecked || outlined || accent;
        return tonal || accent || raised || shownChecked || hovered || down;
    }
    // Only applies with hasFill; without a fill the background has no color.
    readonly property color fillColor: {
        if (contract.highContrast)
            return shownChecked || accent ? contract.accentColor : contract.canvasColor;
        let rest = tonal || shownChecked ? contract.selectionColor : contract.hoverColor;
        if (accent)
            rest = contract.accentColor;
        else if (raised)
            rest = contract.surfaceRaisedColor;
        if (down || (hovered && (tonal || shownChecked || accent || raised)))
            return interaction.tint(rest);
        return rest;
    }
    readonly property color foregroundColor: {
        if (hcDisabled)
            return contract.disabledTextColor;
        if (accent || (shownChecked && contract.highContrast))
            return contract.accentTextColor;
        if (shownChecked)
            return contract.accentColor;
        return contract.textPrimaryColor;
    }

    objectName: controlId
    Accessible.role: Accessible.Button
    Accessible.id: controlId
    Accessible.name: text
    Accessible.description: description
    Accessible.checkable: checkable
    Accessible.checked: checked
    Accessible.focusable: enabled
    Accessible.focused: activeFocus
    // The screen reader does not trigger a disabled control.
    Accessible.onPressAction: {
        if (control.enabled)
            control.activate();
    }
    activeFocusOnTab: true
    hoverEnabled: true
    opacity: interaction.opacity
    implicitWidth: contract.controlTargetMinimum
    implicitHeight: contract.controlTargetMinimum
    width: implicitWidth
    height: implicitHeight
    // The tooltip names the icon-only button also for keyboard users. It is its own tooltip, in plain text:
    // the name may carry a web title, and the shared tooltip would read markup in it (and load images).
    readonly property ToolTip toolTip: tip
    // True when the last activation came from Space, Enter or Return, false when it came from the pointer. Read it
    // in onClicked to decide whether a menu opened by the button focuses its first item.
    readonly property bool lastActivationByKeyboard: internal.keyboard

    QtObject {
        id: internal

        property bool keyboard: false
        property bool spaceDown: false
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space && !event.isAutoRepeat) {
            internal.spaceDown = true;
            internal.keyboard = true;
        }
    }
    Keys.onReleased: event => {
        if (event.key === Qt.Key_Space && !event.isAutoRepeat)
            internal.spaceDown = false;
    }
    onPressed: {
        // Space also raises pressed; only a press without Space held is the pointer.
        if (!internal.spaceDown)
            internal.keyboard = false;
    }
    // A Space press that never sees its release (cancelled, or the focus moved while it was held) must not make the
    // next pointer click read as keyboard.
    onCanceled: internal.spaceDown = false
    onActiveFocusChanged: {
        if (!activeFocus)
            internal.spaceDown = false;
    }

    Keys.onReturnPressed: event => {
        activate();
        event.accepted = true;
    }
    Keys.onEnterPressed: event => {
        activate();
        event.accepted = true;
    }
    function activate() {
        internal.keyboard = true;
        if (checkable) {
            toggle();
            toggled();
        }
        clicked();
    }

    ControlsText {
        id: controlsText
    }
    ToolTip {
        id: tip

        text: controlsText.toolTip(control.text, control.description)
        visible: (control.hovered || control.visualFocus) && control.text.length > 0
        delay: 600
    }
    Binding {
        target: tip.contentItem
        property: "textFormat"
        value: Text.PlainText
    }

    background: Rectangle {
        objectName: "icon-button-background"
        x: (control.width - width) / 2
        y: (control.height - height) / 2
        width: control.drawnSize
        height: control.drawnSize
        radius: control.round ? width / 2 : control.contract.radiusControl
        color: control.hasFill ? control.fillColor : "transparent"
        // In high contrast the full accent variant always gets the outline, even without hover.
        border.width: control.hcDisabled || control.outlined || (control.contract.highContrast && (control.accent || (control.hovered && !control.shownChecked))) ? 2 : 0
        border.color: control.hcDisabled ? control.contract.disabledTextColor : (control.contract.highContrast && control.hovered && !control.accent ? control.contract.accentColor : control.contract.textPrimaryColor)

        AuroraShadow {
            contract: control.contract
            radius: parent.radius
            visible: control.raised && !control.contract.highContrast
        }
    }

    contentItem: Item {
        ShellIcon {
            anchors.centerIn: parent
            iconName: control.iconName
            size: control.iconSize
            color: control.foregroundColor
        }
    }

    Rectangle {
        objectName: "state-mark"
        width: 4
        height: 4
        radius: 2
        x: (control.width - width) / 2
        y: control.height - height - 4
        // Disabled in high contrast, the dot is the only checked mark: it gets the disabled color.
        color: control.contract.highContrast ? interaction.ink(control.contract.accentTextColor) : control.contract.accentColor
        visible: control.shownChecked
    }

    AuroraInteraction {
        id: interaction
        contract: control.contract
        enabled: control.enabled
        hovered: control.hovered
        pressed: control.down
    }

    AuroraFocusRing {
        target: control
        contract: control.contract
        targetRadius: control.round ? control.drawnSize / 2 : control.contract.radiusControl
        areaX: (control.width - control.drawnSize) / 2
        areaY: (control.height - control.drawnSize) / 2
        areaWidth: control.drawnSize
        areaHeight: control.drawnSize
    }
}
