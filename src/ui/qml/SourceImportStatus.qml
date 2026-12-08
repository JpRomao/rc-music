import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// The file import status: a floating card (title, indeterminate bar, counts and advice) that Main.qml places above
// the verse line. The announcements and the focus rules live here; the card only draws.
AuroraFloatingNotice {
    id: root
    required property PlayerPresenter presenter
    property string accessibilityAnnouncement: ""
    property int lastAnnouncedState: -1
    property bool actionOwnedFocus: false
    property bool restoreFocusPending: false
    property int focusTransferRevision: 0
    property bool focusTakeoverAllowed: true
    readonly property bool active: presenter.sourceImportState === PlayerPresenter.Discovering || presenter.sourceImportState === PlayerPresenter.Cancelling
    readonly property bool terminal: presenter.sourceImportState === PlayerPresenter.Completed || presenter.sourceImportState === PlayerPresenter.CompletedWithIssues || presenter.sourceImportState === PlayerPresenter.Cancelled || presenter.sourceImportState === PlayerPresenter.Rejected
    readonly property bool recoveryAvailable: presenter.sourceImportState === PlayerPresenter.CompletedWithIssues || presenter.sourceImportState === PlayerPresenter.Rejected
    controlId: "source-import-status"
    barObjectName: "source-import-busy-indicator"
    textObjectName: "source-import-progress"
    adviceObjectName: "source-import-advice"
    visible: presenter.sourceImportState !== PlayerPresenter.Idle
    title: titleForState()
    text: replaceCounts(sourceText.progress)
    advice: adviceForState()
    tone: recoveryAvailable ? AuroraNotice.Warning : AuroraNotice.Info
    busy: active
    running: active && !contract.reducedMotion
    signal focusRestoreRequested
    signal audioFilesOpening(Item opener)

    SourceImportText {
        id: sourceText
    }

    function replaceCounts(template) {
        return template.replace("{accepted}", presenter.sourceImportAcceptedCount).replace("{inspected}", presenter.sourceImportInspectedCount).replace("{issues}", presenter.sourceImportIssueCount);
    }

    function containsFocusItem(item) {
        let current = item;
        while (current) {
            if (current === root)
                return true;
            current = current.parent;
        }
        return false;
    }

    function titleForState() {
        switch (presenter.sourceImportState) {
        case PlayerPresenter.Discovering:
            return sourceText.discovering;
        case PlayerPresenter.Cancelling:
            return sourceText.cancelling;
        case PlayerPresenter.Completed:
            return sourceText.completed;
        case PlayerPresenter.CompletedWithIssues:
            return sourceText.completedWithIssues;
        case PlayerPresenter.Cancelled:
            return sourceText.cancelled;
        case PlayerPresenter.Rejected:
            return sourceText.rejected;
        default:
            return "";
        }
    }

    function terminalAnnouncement() {
        switch (presenter.sourceImportState) {
        case PlayerPresenter.Completed:
        case PlayerPresenter.CompletedWithIssues:
            return replaceCounts(sourceText.completedAnnouncement);
        case PlayerPresenter.Cancelled:
            return replaceCounts(sourceText.cancelledAnnouncement);
        case PlayerPresenter.Rejected:
            return replaceCounts(sourceText.rejectedAnnouncement);
        default:
            return "";
        }
    }

    function adviceForState() {
        switch (presenter.sourceImportState) {
        case PlayerPresenter.CompletedWithIssues:
            return sourceText.completedWithIssuesAdvice;
        case PlayerPresenter.Rejected:
            return sourceText.rejectedAdvice;
        default:
            return "";
        }
    }

    function terminalAction() {
        return recoveryButton.visible ? recoveryButton : dismissButton;
    }

    function updateAnnouncement() {
        const state = presenter.sourceImportState;
        ++focusTransferRevision;
        if (state === PlayerPresenter.Idle) {
            const shouldRestoreFocus = restoreFocusPending;
            restoreFocusPending = false;
            actionOwnedFocus = false;
            if (shouldRestoreFocus) {
                Qt.callLater(function () {
                    if (root.presenter.sourceImportState === PlayerPresenter.Idle)
                        root.focusRestoreRequested();
                });
            }
        } else if (state === PlayerPresenter.Discovering) {
            restoreFocusPending = false;
            actionOwnedFocus = cancelButton.activeFocus;
        } else if (terminal && actionOwnedFocus) {
            const revision = focusTransferRevision;
            Qt.callLater(function () {
                if (revision !== root.focusTransferRevision || !root.terminal || !root.actionOwnedFocus)
                    return;
                if (!root.focusTakeoverAllowed) {
                    root.actionOwnedFocus = false;
                    return;
                }
                const action = root.terminalAction();
                if (root.visible && action.visible && action.enabled)
                    action.forceActiveFocus(Qt.TabFocusReason);
            });
        }
        if (state === PlayerPresenter.Idle || state === PlayerPresenter.Discovering || state === PlayerPresenter.Cancelling) {
            lastAnnouncedState = -1;
            accessibilityAnnouncement = "";
            return;
        }
        if (state === lastAnnouncedState)
            return;
        lastAnnouncedState = state;
        accessibilityAnnouncement = terminalAnnouncement();
        if (accessibilityAnnouncement.length > 0) {
            const politeness = state === PlayerPresenter.CompletedWithIssues || state === PlayerPresenter.Rejected ? Accessible.Assertive : Accessible.Polite;
            root.Accessible.announce(accessibilityAnnouncement, politeness);
        }
    }

    // The actions sit in a focus scope: when Cancel turns disabled under the focus, the focus stays inside the card,
    // so the terminal action can still take it back.
    FocusScope {
        id: actionScope
        implicitWidth: actionButtons.implicitWidth
        implicitHeight: actionButtons.implicitHeight
        Layout.alignment: Qt.AlignVCenter

        RowLayout {
            id: actionButtons
            anchors.fill: parent
            spacing: 8

            AuroraButton {
                id: cancelButton
                contract: root.contract
                controlId: "source-import-cancel"
                kind: AuroraButton.Quiet
                compact: true
                text: sourceText.cancel
                Accessible.name: sourceText.cancelImport
                visible: root.active
                enabled: root.presenter.sourceImportState === PlayerPresenter.Discovering
                onClicked: root.presenter.cancelSourceImport()
                onActiveFocusChanged: {
                    if (activeFocus)
                        root.actionOwnedFocus = true;
                    else if (root.presenter.sourceImportState === PlayerPresenter.Discovering)
                        root.actionOwnedFocus = false;
                }
            }

            AuroraButton {
                id: recoveryButton
                contract: root.contract
                controlId: "source-import-recover"
                kind: AuroraButton.Tonal
                compact: true
                text: sourceText.recover
                visible: root.recoveryAvailable
                enabled: visible && !root.presenter.exiting && !root.presenter.selectingAudioFiles && root.presenter.locatingOccurrenceId.length === 0
                onClicked: {
                    root.restoreFocusPending = false;
                    root.audioFilesOpening(recoveryButton);
                    if (!root.presenter.dismissSourceImportStatus()) {
                        root.restoreFocusPending = false;
                        return;
                    }
                    root.presenter.openAudio();
                }
                onActiveFocusChanged: {
                    if (activeFocus)
                        root.actionOwnedFocus = true;
                    else if (root.terminal)
                        root.actionOwnedFocus = false;
                }
            }

            AuroraButton {
                id: dismissButton
                contract: root.contract
                controlId: "source-import-dismiss"
                kind: AuroraButton.Quiet
                compact: true
                text: sourceText.close
                Accessible.name: sourceText.dismiss
                visible: root.terminal
                enabled: root.terminal
                onClicked: {
                    root.restoreFocusPending = dismissButton.activeFocus;
                    if (!root.presenter.dismissSourceImportStatus())
                        root.restoreFocusPending = false;
                }
                onActiveFocusChanged: {
                    if (activeFocus)
                        root.actionOwnedFocus = true;
                    else if (root.terminal)
                        root.actionOwnedFocus = false;
                }
            }
        }
    }

    onFocusTakeoverAllowedChanged: {
        if (!focusTakeoverAllowed)
            actionOwnedFocus = false;
    }

    Connections {
        target: root.presenter
        function onSourceImportChanged() {
            root.updateAnnouncement();
        }
    }

    Connections {
        target: root.Window.window
        enabled: root.actionOwnedFocus && root.active
        function onActiveFocusItemChanged() {
            const item = root.Window.window.activeFocusItem;
            if (item && !root.containsFocusItem(item))
                root.actionOwnedFocus = false;
        }
    }

    Component.onCompleted: updateAnnouncement()
}
