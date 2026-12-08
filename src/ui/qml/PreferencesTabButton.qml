import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// Tab of the Configurações column: icon and section name. The checked one uses the Seleção tone; the others have no background.
// Each tab is a Tab stop; ↑ and ↓ request the neighboring tab, which whoever assembles the column focuses and chooses.
AbstractButton {
    id: control

    required property ShellUiContract contract
    required property string controlId
    required property string iconName

    // Tonal background: the checked one always, the others only under the pointer; never in high contrast.
    readonly property bool hasFill: !contract.highContrast && (checked || hovered || down)
    readonly property color inkColor: {
        if (contract.highContrast && interaction.inactive)
            return contract.disabledTextColor;
        return checked ? contract.accentColor : contract.textPrimaryColor;
    }

    signal moveRequested(int step)

    objectName: controlId
    checkable: true
    autoExclusive: true
    activeFocusOnTab: true
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: interaction.opacity
    font.family: contract.bodyFontFamily
    font.pixelSize: contract.typeBody
    font.weight: checked ? Font.DemiBold : Font.Normal
    leftPadding: 12
    rightPadding: 12
    topPadding: 0
    bottomPadding: 0
    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
    implicitHeight: 40
    Accessible.role: Accessible.PageTab
    Accessible.id: controlId
    Accessible.name: text
    Accessible.checkable: true
    Accessible.checked: checked
    Accessible.focusable: enabled
    Accessible.focused: activeFocus
    // The screen reader does not trigger a disabled tab.
    Accessible.onPressAction: {
        if (control.enabled)
            control.clicked();
    }

    Keys.onUpPressed: event => {
        control.moveRequested(-1);
        event.accepted = true;
    }
    Keys.onDownPressed: event => {
        control.moveRequested(1);
        event.accepted = true;
    }
    Keys.onReturnPressed: event => {
        control.clicked();
        event.accepted = true;
    }
    Keys.onEnterPressed: event => {
        control.clicked();
        event.accepted = true;
    }

    background: Rectangle {
        objectName: "tab-background"
        radius: control.contract.radiusControl
        color: control.hasFill ? interaction.tint(control.checked ? control.contract.selectionColor : control.contract.hoverColor) : "transparent"
        // In high contrast there is no tonal background: the checked one gets an outline, and the hover, an outline in the accent color.
        border.width: control.contract.highContrast && (control.checked || control.hovered) ? 2 : 0
        border.color: control.checked ? control.contract.textPrimaryColor : control.contract.accentColor
    }

    contentItem: RowLayout {
        spacing: 12
        ShellIcon {
            objectName: "tab-icon"
            iconName: control.iconName
            size: 18
            color: control.inkColor
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            objectName: "tab-label"
            text: control.text
            textFormat: Text.PlainText
            font: control.font
            color: control.inkColor
            elide: Text.ElideRight
            maximumLineCount: 1
            verticalAlignment: Text.AlignVCenter
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
        }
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
        targetRadius: control.contract.radiusControl
    }
}
