import QtQuick
import MusicPlayer.M0

// Asks for the name of a playlist: a field, a sentence that says what the name is for, Cancel and the confirmation.
// The owner sets `name` before it opens (empty for a new playlist) and answers `nameAccepted`. Enter in the field
// confirms, and a name of spaces only cannot be confirmed.
AuroraDialog {
    id: dialog

    required property string heading
    required property string label
    required property string advice
    required property string confirmText
    property alias name: field.text
    readonly property bool nameValid: field.text.trim().length > 0

    signal nameAccepted(string name)

    title: heading
    initialFocusItem: field.input

    function accept() {
        if (!nameValid)
            return;
        dialog.nameAccepted(field.text);
        dialog.close();
    }

    Text {
        objectName: "playlist-name-advice"
        width: parent ? parent.width : implicitWidth
        text: dialog.advice
        textFormat: Text.PlainText
        color: dialog.contract.textPrimaryColor
        font.family: dialog.contract.bodyFontFamily
        font.pixelSize: dialog.contract.typeBody
        wrapMode: Text.Wrap
    }
    AuroraTextField {
        id: field
        width: parent ? parent.width : implicitWidth
        contract: dialog.contract
        controlId: dialog.controlId + "-name"
        label: dialog.label
        onAccepted: dialog.accept()
    }

    actions: [
        AuroraButton {
            contract: dialog.contract
            controlId: dialog.controlId + "-cancel"
            kind: AuroraButton.Quiet
            text: nameControls.cancel
            onClicked: dialog.close()
        },
        AuroraButton {
            contract: dialog.contract
            controlId: dialog.controlId + "-confirm"
            kind: AuroraButton.Primary
            text: dialog.confirmText
            enabled: dialog.nameValid
            onClicked: dialog.accept()
        }
    ]

    ControlsText {
        id: nameControls
    }
}
