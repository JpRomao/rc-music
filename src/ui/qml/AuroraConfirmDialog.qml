import QtQuick
import MusicPlayer.M0

// Aurora confirmation: question, consequence, Cancelar and confirm.
// Focus opens on Cancelar; confirming emits the signal and, by default, closes. With
// closesOnConfirm false the owner waits for the answer, shows errorText if it fails
// and calls close(). The Popup carries no Accessible, so the consequence (and the error)
// is the buttons' description.
AuroraDialog {
    id: dialog

    required property string question
    required property string consequence
    required property string confirmText
    property bool destructive: false
    property bool confirmEnabled: true
    property bool closesOnConfirm: true
    property string errorText: ""
    property string cancelText: confirmControls.cancel

    signal confirmed

    closable: false
    title: question
    initialFocusItem: cancelButton

    Text {
        objectName: "confirm-consequence"
        width: parent ? parent.width : implicitWidth
        text: dialog.consequence
        textFormat: Text.PlainText
        color: dialog.contract.textPrimaryColor
        font.family: dialog.contract.bodyFontFamily
        font.pixelSize: dialog.contract.typeBody
        wrapMode: Text.Wrap
    }
    AuroraFeedback {
        objectName: dialog.controlId + "-error"
        contract: dialog.contract
        tone: AuroraFeedback.Error
        text: dialog.errorText
        maximumWidth: parent ? parent.width : -1
    }

    actions: [
        AuroraButton {
            id: cancelButton
            contract: dialog.contract
            controlId: dialog.controlId + "-cancel"
            kind: AuroraButton.Quiet
            text: dialog.cancelText
            description: dialog.consequence
            onClicked: dialog.close()
        },
        AuroraButton {
            contract: dialog.contract
            controlId: dialog.controlId + "-confirm"
            kind: dialog.destructive ? AuroraButton.DangerFilled : AuroraButton.Primary
            text: dialog.confirmText
            enabled: dialog.confirmEnabled
            description: confirmControls.sentencePair(dialog.errorText, dialog.consequence)
            onClicked: {
                dialog.confirmed();
                if (dialog.closesOnConfirm)
                    dialog.close();
            }
        }
    ]

    ControlsText {
        id: confirmControls
    }
}
