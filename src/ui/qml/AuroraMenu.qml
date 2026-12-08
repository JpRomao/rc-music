import QtQuick
import QtQuick.Controls
import MusicPlayer.M0

// Aurora elevated menu: shadowed background, fade entry and 40 px items.
Menu {
    id: menu

    required property ShellUiContract contract
    // Icon of the item that opens this menu, when it is a submenu.
    property string iconName
    // Accessible description of the item that opens this menu, when it is a submenu (for example, why it is off).
    property string itemDescription
    // Width of the widest item; each item has a minimum of 200.
    readonly property real widestItem: {
        let widest = 200;
        for (let i = 0; i < count; ++i) {
            const entry = itemAt(i);
            if (entry)
                widest = Math.max(widest, entry.implicitWidth);
        }
        return widest;
    }

    // Where the focus goes when the menu closes without anything else taking it.
    property Item focusTarget: null
    // Opened from the keyboard: the focus starts on the first usable item.
    property bool keyboardOpened: false
    // The item that held the window focus when the menu opened, and the item the menu hangs from.
    property Item opener: null
    property Item anchorItem: null
    // The window of the anchor, kept for the rules below once the anchor is gone (its card left the list).
    property var anchorWindow: null

    // Opens the menu at (x, y) of the anchor. With the keyboard the focus starts on the first usable item; on close it
    // returns to the focus target, unless an item action moved the focus somewhere on purpose.
    function openFrom(anchor, target, x, y, keyboard) {
        focusTarget = target;
        keyboardOpened = keyboard;
        anchorItem = anchor;
        const window = anchor ? anchor.Window.window : null;
        anchorWindow = window;
        opener = window ? window.activeFocusItem : null;
        popup(anchor, x, y);
    }
    function isWithin(ancestor, item) {
        for (let node = item; node; node = node.parent) {
            if (node === ancestor)
                return true;
        }
        return false;
    }
    // True when nothing took the focus on purpose while the menu was open. The root item of the window, the only one
    // without a parent, is the window's own nothing-focused state.
    function focusIsRecoverable(current) {
        if (!current)
            return true;
        const window = anchorWindow;
        return isWithin(contentItem, current) || (window && (current === window.contentItem || current.parent === null)) || isWithin(anchorItem, current) || (opener && current === opener);
    }
    function focusFirstUsableItem() {
        for (let i = 0; i < count; ++i) {
            const entry = itemAt(i);
            if (entry && entry.enabled && entry.visible && entry.height > 0 && entry.focusPolicy !== Qt.NoFocus) {
                currentIndex = i;
                entry.forceActiveFocus(Qt.TabFocusReason);
                break;
            }
        }
    }
    function returnFocus() {
        const target = focusTarget;
        const window = anchorWindow;
        const recoverable = focusIsRecoverable(window ? window.activeFocusItem : null);
        keyboardOpened = false;
        opener = null;
        if (recoverable && target && target.visible && target.enabled)
            target.forceActiveFocus(Qt.OtherFocusReason);
    }
    onOpened: {
        if (keyboardOpened)
            focusFirstUsableItem();
    }
    onClosed: returnFocus()

    // The accessible description of an item the delegate builds: its submenu's, when it opens one.
    function submenuDescription(subMenu) {
        if (subMenu)
            return subMenu.itemDescription;
        return "";
    }

    padding: 6
    popupType: Popup.Item
    // Follows the widest item, capped at the window width.
    implicitWidth: Math.min(widestItem + leftPadding + rightPadding, Overlay.overlay ? Overlay.overlay.width : Number.POSITIVE_INFINITY)

    delegate: AuroraMenuItem {
        // Inside the delegate the id points to the Menu's base type.
        contract: menu.contract // qmllint disable missing-property
        // An item created from an Action takes its objectName as controlId; one from a submenu, the submenu's.
        controlId: action ? action.objectName : (subMenu ? subMenu.objectName : "") // qmllint disable missing-property
        iconName: subMenu ? subMenu.iconName : "" // qmllint disable missing-property
        Accessible.description: menu.submenuDescription(subMenu) // qmllint disable missing-property
    }

    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: menu.contract.panelTransitionMs
        }
    }
    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1
            to: 0
            duration: menu.contract.panelTransitionMs
        }
    }

    background: Rectangle {
        radius: menu.contract.radiusMedium
        color: menu.contract.highContrast ? menu.contract.canvasColor : menu.contract.surfaceRaisedColor
        border.width: menu.contract.highContrast ? 2 : 0
        border.color: menu.contract.textPrimaryColor

        AuroraShadow {
            contract: menu.contract
            radius: parent.radius
        }
    }
}
