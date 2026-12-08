import QtQuick
import QtQuick.Controls
import MusicPlayer.M0

// Numeric field with minus and plus buttons: buttons at the ends and the editable value in the center.
SpinBox {
    id: control

    required property ShellUiContract contract
    required property string controlId
    required property string label
    // Text from the catalog of whoever uses it, such as s or ms; empty adds nothing.
    property string suffix: ""
    // Function that receives the value and returns the shown text, from the catalog of whoever uses it; null shows the value and the suffix.
    property var formatValue: null
    // Accessible description, for example what the value adjusts.
    property string description: ""

    readonly property bool fieldFocused: control.activeFocus || input.activeFocus

    objectName: controlId
    editable: true
    activeFocusOnTab: true
    hoverEnabled: true
    opacity: interaction.opacity
    padding: 0
    leftPadding: contract.controlTargetMinimum
    rightPadding: contract.controlTargetMinimum
    implicitWidth: 160
    implicitHeight: contract.controlTargetMinimum
    Accessible.role: Accessible.SpinBox
    Accessible.id: controlId
    Accessible.name: label
    Accessible.description: description
    Accessible.focusable: enabled

    textFromValue: (value, locale) => {
        if (control.formatValue)
            return control.formatValue(value);
        return suffix.length > 0 ? String(value) + " " + suffix : String(value);
    }
    // Accepts the sign before the number: plus, hyphen or the typographic minus (U+2212).
    valueFromText: (text, locale) => {
        const found = text.match(/[+\-−]?[0-9]+/);
        return found ? parseInt(found[0].replace(/−/, "-"), 10) : control.value;
    }

    contentItem: TextInput {
        id: input
        objectName: "stepper-input"
        text: control.displayText
        font.family: control.contract.bodyFontFamily
        font.pixelSize: control.contract.typeBody
        color: interaction.inactive && control.contract.highContrast ? control.contract.disabledTextColor : control.contract.textPrimaryColor
        selectionColor: control.contract.accentColor
        selectedTextColor: control.contract.accentTextColor
        horizontalAlignment: Qt.AlignHCenter
        verticalAlignment: Qt.AlignVCenter
        readOnly: !control.editable
        // Not typed into, the text is no Tab stop of its own: the stepper is one stop either way.
        activeFocusOnTab: control.editable
        // The validator takes the catalog text around the number, so numbers are only preferred, not enforced.
        inputMethodHints: Qt.ImhPreferNumbers
        // A single number, with optional sign, surrounded by the catalog's text without digits: the shown text is accepted again.
        validator: RegularExpressionValidator {
            regularExpression: /^[^0-9+\-−]*[+\-−]?[0-9]*[^0-9]*$/
        }
        Accessible.ignored: true
    }

    down.indicator: Rectangle {
        objectName: "stepper-down"
        x: control.mirrored ? control.width - width : 0
        width: control.contract.controlTargetMinimum
        height: control.contract.controlTargetMinimum
        radius: control.contract.radiusControl
        color: control.down.pressed ? control.contract.selectionColor : control.down.hovered ? control.contract.hoverColor : "transparent"

        ShellIcon {
            anchors.centerIn: parent
            iconName: "minus"
            color: control.contract.highContrast && control.value <= control.from ? control.contract.disabledTextColor : interaction.ink(control.contract.textPrimaryColor)
            opacity: control.contract.highContrast || control.value > control.from ? 1 : 0.4
        }
    }

    up.indicator: Rectangle {
        objectName: "stepper-up"
        x: control.mirrored ? 0 : control.width - width
        width: control.contract.controlTargetMinimum
        height: control.contract.controlTargetMinimum
        radius: control.contract.radiusControl
        color: control.up.pressed ? control.contract.selectionColor : control.up.hovered ? control.contract.hoverColor : "transparent"

        ShellIcon {
            anchors.centerIn: parent
            iconName: "plus"
            color: control.contract.highContrast && control.value >= control.to ? control.contract.disabledTextColor : interaction.ink(control.contract.textPrimaryColor)
            opacity: control.contract.highContrast || control.value < control.to ? 1 : 0.4
        }
    }

    background: Item {
        Rectangle {
            objectName: "stepper-center"
            x: control.contract.controlTargetMinimum
            width: control.width - 2 * control.contract.controlTargetMinimum
            height: parent.height
            color: control.contract.highContrast ? control.contract.canvasColor : interaction.tint(control.contract.surfaceColor)
            border.width: control.contract.highContrast ? 2 : 0
            border.color: interaction.inactive ? control.contract.disabledTextColor : control.fieldFocused ? control.contract.accentColor : control.contract.textPrimaryColor

            Rectangle {
                objectName: "field-line"
                visible: !control.contract.highContrast
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: control.fieldFocused ? 2 : 1
                color: control.fieldFocused ? control.contract.focusColor : control.contract.textSecondaryColor
            }
        }
    }

    // The ring marks the editable center, between the minus and plus buttons.
    AuroraFocusRing {
        target: control
        contract: control.contract
        shown: control.fieldFocused
        areaX: control.contract.controlTargetMinimum
        areaWidth: control.width - 2 * control.contract.controlTargetMinimum
    }

    AuroraInteraction {
        id: interaction
        contract: control.contract
        enabled: control.enabled
        // The center is the field: the hover of the minus and plus buttons does not tint it.
        hovered: control.hovered && !control.up.hovered && !control.down.hovered
    }
}
