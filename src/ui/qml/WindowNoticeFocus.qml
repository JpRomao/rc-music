import QtQuick
import QtQuick.Templates as T
import MusicPlayer.M0

// Focus hand-over shared by the two window notices (WindowNotice, WindowNoticeDialog).
// It follows presenter.windowNotice, remembers the item that had the focus when the notice opens and gives
// it back when the notice closes: to that item, else to the fallback, never during the exit.
QtObject {
    id: root

    // A T.Popup on purpose: the fixture Popup and the AuroraDialog (a Dialog) both fit.
    required property T.Popup popup
    required property PlayerPresenter presenter
    required property Item fallbackFocusItem
    property Item restoreFocusItem: null
    property int displayedNotice: PlayerPresenter.NoNotice
    property int focusRestoreRevision: 0
    property int restoredFocusRevision: -1

    default property list<QtObject> data

    function captureFocus() {
        const host = popup.parent;
        if (!popup.visible && host && host.Window.window)
            restoreFocusItem = host.Window.window.activeFocusItem;
    }
    function restoreFocus() {
        if (presenter.exiting)
            return;
        const host = popup.parent;
        const windowContentItem = host && host.Window.window ? host.Window.window.contentItem : null;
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
        // The popup is gone while the window tears down; the signal can still arrive.
        if (!popup)
            return;
        if (presenter.windowNotice === PlayerPresenter.NoNotice)
            popup.close();
        else {
            displayedNotice = presenter.windowNotice;
            if (!popup.visible)
                captureFocus();
            popup.open();
        }
    }

    data: [
        Connections {
            target: root.presenter
            function onLifecycleChanged() {
                root.synchronizeNotice();
            }
        },
        Connections {
            target: root.popup
            function onAboutToShow() {
                ++root.focusRestoreRevision;
            }
            function onAboutToHide() {
                const revision = ++root.focusRestoreRevision;
                Qt.callLater(function () {
                    if (revision !== root.focusRestoreRevision || root.popup.opened || root.presenter.windowNotice !== PlayerPresenter.NoNotice)
                        return;
                    root.restoreFocusOnce(revision);
                });
            }
            function onClosed() {
                if (root.presenter.windowNotice !== PlayerPresenter.NoNotice)
                    root.presenter.cancelWindowNotice();
                if (!root.popup.visible && !root.popup.opened)
                    root.restoreFocusOnce(root.focusRestoreRevision);
            }
        }
    ]
}
