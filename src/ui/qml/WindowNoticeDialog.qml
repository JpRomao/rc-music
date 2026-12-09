pragma ComponentBehavior: Bound
import QtQuick
import MusicPlayer.M0

// Tray notices of the Aurora shell, as a standard dialog: closing the window, or the tray is not there.
// It follows presenter.windowNotice like the legacy WindowNotice and gives the focus back the same way: to the
// item that had it, else to the fallback, never during the exit. Esc and Cancelar keep the window open; the close
// notice lets the person continue in the tray or quit, the two choices of the close preference.
AuroraDialog {
    id: root

    required property PlayerPresenter presenter
    required property Item fallbackFocusItem
    property alias displayedNotice: focusController.displayedNotice
    readonly property bool closeNotice: displayedNotice === PlayerPresenter.TrayCloseNotice
    readonly property string messageText: closeNotice ? labels.trayMessage : labels.unavailableMessage

    controlId: "window-notice"
    closable: false
    preferredWidth: 480
    restoresFocus: false
    title: closeNotice ? labels.closeTitle : labels.unavailableTitle
    initialFocusItem: confirmButton

    LifecycleText {
        id: labels
    }

    function focusFirst() {
        confirmButton.forceActiveFocus(Qt.TabFocusReason);
    }
    Component.onCompleted: focusController.synchronizeNotice()
    WindowNoticeFocus {
        id: focusController
        popup: root
        presenter: root.presenter
        fallbackFocusItem: root.fallbackFocusItem
    }

    Text {
        objectName: "window-notice-message"
        width: parent ? parent.width : implicitWidth
        text: root.messageText
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: root.contract.textPrimaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        Accessible.id: objectName
        Accessible.name: text
    }
    actions: [
        AuroraButton {
            contract: root.contract
            controlId: "window-notice-cancel"
            kind: AuroraButton.Quiet
            text: labels.cancelAction
            description: root.messageText
            visible: root.closeNotice
            onClicked: root.presenter.cancelWindowNotice()
        },
        AuroraButton {
            contract: root.contract
            controlId: "window-notice-exit"
            kind: AuroraButton.Tonal
            text: labels.exitAppAction
            description: root.messageText
            visible: root.closeNotice
            // The exit closes the notice itself and leaves the focus where it is.
            onClicked: root.presenter.requestExit()
        },
        AuroraButton {
            id: confirmButton
            contract: root.contract
            controlId: "window-notice-confirm"
            kind: AuroraButton.Primary
            text: root.closeNotice ? labels.keepInTrayAction : labels.dismissAction
            description: root.messageText
            onClicked: root.presenter.confirmWindowNotice()
        }
    ]
}
