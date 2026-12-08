import QtQuick
import QtQuick.Controls
import MusicPlayer.M0

// Aurora menu item: icon, text, right-aligned shortcut and arrow when it opens a submenu.
MenuItem {
    id: item

    required property ShellUiContract contract
    required property string controlId
    property string iconName
    property string shortcutText
    property bool danger: false

    readonly property bool hasSubMenu: subMenu !== null
    readonly property color restInk: danger ? contract.errorColor : contract.textPrimaryColor

    // Width from the content (icon, text, shortcut and arrow), with a minimum of 200.
    implicitWidth: Math.max(200, contentItem.implicitWidth + leftPadding + rightPadding)
    implicitHeight: contract.controlTargetMinimum
    leftPadding: 12
    rightPadding: 12
    topPadding: 0
    bottomPadding: 0
    spacing: 10
    hoverEnabled: true
    opacity: interaction.opacity
    font.family: contract.bodyFontFamily
    font.pixelSize: contract.typeBody
    objectName: controlId
    Accessible.role: Accessible.MenuItem
    Accessible.id: controlId
    Accessible.name: text
    Accessible.onPressAction: {
        if (enabled)
            click();
    }

    // The mouse highlight uses hoverColor; the keyboard's current item gets the inner ring.
    background: Rectangle {
        objectName: "menu-item-background"
        radius: item.contract.radiusControl
        color: item.highlighted && (item.contract.highContrast || !item.visualFocus) ? (item.contract.highContrast ? item.contract.accentColor : item.contract.hoverColor) : "transparent"
    }

    // Submenu arrow: the Menu positions the MenuItem's arrow indicator.
    arrow: ShellIcon {
        objectName: "menu-item-caret"
        iconName: item.hasSubMenu ? "caret-right" : ""
        color: item.highlighted && item.contract.highContrast ? item.contract.accentTextColor : interaction.ink(item.contract.textSecondaryColor)
        x: item.width - width - item.rightPadding
        y: (item.height - height) / 2
    }

    contentItem: Item {
        implicitWidth: (icon.visible ? icon.width + item.spacing : 0) + label.implicitWidth + (shortcut.visible ? shortcut.implicitWidth + item.spacing : 0) + (item.hasSubMenu ? 28 : 0)
        implicitHeight: item.contract.controlTargetMinimum

        ShellIcon {
            id: icon
            objectName: "menu-item-icon"
            iconName: item.iconName
            color: label.color
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            id: label
            objectName: "menu-item-label"
            anchors.left: icon.visible ? icon.right : parent.left
            anchors.leftMargin: icon.visible ? item.spacing : 0
            anchors.right: shortcut.visible ? shortcut.left : parent.right
            anchors.rightMargin: shortcut.visible ? item.spacing : item.hasSubMenu ? 28 : 0
            anchors.verticalCenter: parent.verticalCenter
            text: item.text
            font: item.font
            elide: Text.ElideRight
            color: item.highlighted && item.contract.highContrast ? item.contract.accentTextColor : interaction.ink(item.restInk)
        }
        Text {
            id: shortcut
            objectName: "menu-item-shortcut"
            visible: item.shortcutText.length > 0
            anchors.right: parent.right
            anchors.rightMargin: item.hasSubMenu ? 28 : 0
            anchors.verticalCenter: parent.verticalCenter
            text: item.shortcutText
            font.family: item.font.family
            font.pixelSize: item.contract.typeCaption
            color: item.highlighted ? (item.contract.highContrast ? item.contract.accentTextColor : item.contract.textPrimaryColor) : interaction.ink(item.contract.textSecondaryColor)
        }
    }

    AuroraFocusRing {
        target: item
        contract: item.contract
        inside: true
        targetRadius: item.contract.radiusControl
        shown: item.visualFocus
    }

    AuroraInteraction {
        id: interaction
        contract: item.contract
        enabled: item.enabled
        hovered: item.hovered
        pressed: item.down
    }
}
