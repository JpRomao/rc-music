pragma ComponentBehavior: Bound
import QtQuick
import MusicPlayer.M0

// Tray notices of the Aurora shell, as a standard dialog: closing to the tray, or the tray is not there.
// It follows presenter.windowNotice like the legacy WindowNotice and gives the focus back the same way: to the
// item that had it, else to the fallback, never during the exit. Esc cancels the notice in the presenter.
AuroraDialog {
    id: root

    required property PlayerPresenter presenter
    required property Item fallbackFocusItem
    property Item restoreFocusItem: null
    property int displayedNotice: PlayerPresenter.NoNotice
    property int focusRestoreRevision: 0
    property int restoredFocusRevision: -1
    readonly property bool closeNotice: displayedNotice === PlayerPresenter.TrayCloseNotice
    readonly property string messageText: closeNotice ? labels.trayMessage : labels.unavailableMessage

    controlId: "window-notice"
    closable: false
    preferredWidth: 480
    restoresFocus: false
    title: closeNotice ? labels.trayTitle : labels.unavailableTitle
    initialFocusItem: confirmButton

    LifecycleText {
        id: labels
    }

    function focusFirst() {
        confirmButton.forceActiveFocus(Qt.TabFocusReason);
    }
    function captureFocus() {
        if (!visible && parent && parent.Window.window)
            restoreFocusItem = parent.Window.window.activeFocusItem;
    }
    function restoreFocus() {
        if (presenter.exiting)
            return;
        const windowContentItem = parent && parent.Window.window ? parent.Window.window.contentItem : null;
        const restoreTargetAvailable = restoreFocusItem && restoreFocusItem.parent && restoreFocusItem !== windowContentItem && restoreFocusItem.enabled && restoreFocusItem.visible;
        const target = restoreTargetAvailable ? restoreFocusItem : fallbackFocusItem;
        target.forceActiveFocus(Qt.TabFocusReason);
    }
    function restoreFocusOnce(revision) {
        if (restoredFocusRevision === revision)
            return;
        restoredFocusRevision = revision;
        restoreFocus();
    }
    function synchronizeNotice() {
        if (presenter.windowNotice === PlayerPresenter.NoNotice)
            close();
        else {
            displayedNotice = presenter.windowNotice;
            if (!visible)
                captureFocus();
            open();
        }
    }
    Component.onCompleted: synchronizeNotice()
    Connections {
        target: root.presenter
        function onLifecycleChanged() {
            root.synchronizeNotice();
        }
    }
    onAboutToShow: ++focusRestoreRevision
    onAboutToHide: {
        const revision = ++focusRestoreRevision;
        Qt.callLater(function () {
            if (revision !== root.focusRestoreRevision || root.opened || root.presenter.windowNotice !== PlayerPresenter.NoNotice)
                return;
            root.restoreFocusOnce(revision);
        });
    }
    onClosed: {
        if (presenter.windowNotice !== PlayerPresenter.NoNotice)
            presenter.cancelWindowNotice();
        if (!visible && !opened)
            restoreFocusOnce(focusRestoreRevision);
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
    AuroraCheckBox {
        id: enabledBox
        width: parent ? parent.width : implicitWidth
        contract: root.contract
        controlId: "window-notice-enabled"
        text: labels.trayNoticeEnabled
        visible: root.closeNotice
        checked: root.presenter.trayNoticeEnabled
        onToggled: {
            root.presenter.setTrayNoticeEnabled(checked);
            // The box shows the presenter's answer, also after a refused change.
            checked = Qt.binding(() => root.presenter.trayNoticeEnabled);
        }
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
            id: confirmButton
            contract: root.contract
            controlId: "window-notice-confirm"
            kind: AuroraButton.Primary
            text: root.closeNotice ? labels.continueAction : labels.dismissAction
            description: root.messageText
            onClicked: root.presenter.confirmWindowNotice()
        }
    ]
}
