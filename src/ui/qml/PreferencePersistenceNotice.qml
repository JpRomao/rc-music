import QtQuick
import MusicPlayer.M0 as M0

FocusScope {
    id: root
    objectName: "preference-persistence-notice"
    required property M0.ShellUiContract contract
    required property int warning
    required property int warningScope
    required property string warningRevision
    required property Item fallbackFocusItem
    required property bool interactionAllowed
    property Item replacementRestoreFocusItem: null
    property string replacementIntentRevision: ""
    property bool replacementIntentActive: false
    property int replacementFocusRevision: 0
    property int lastAnnouncedWarning: -1
    property int lastAnnouncedWarningScope: -1
    property bool actionOwnedFocus: false
    property bool focusRestorePending: false
    property int focusTransferRevision: 0
    readonly property bool replacementConfirmationOpen: replacementConfirmation.opened
    readonly property bool dismissAvailable: warning === M0.PlayerPresenter.RecoveredFromBackup || warning === M0.PlayerPresenter.UsingDefaults
    readonly property bool retryAvailable: warning === M0.PlayerPresenter.SaveFailed
    readonly property bool replacementAvailable: warning === M0.PlayerPresenter.FutureVersion
    readonly property bool reviewAvailable: warningScope !== M0.PlayerPresenter.SessionPersistence
    readonly property string warningTitle: titleForWarning()
    readonly property string warningMessage: messageForWarning()
    readonly property string replacementActionText: replacementActionForScope()
    readonly property string replacementConfirmationTitle: replacementTitleForScope()
    readonly property string replacementConfirmationMessage: replacementMessageForScope()
    readonly property string warningActionText: warningActionForWarning()
    signal reviewRequested
    signal dismissRequested
    signal retryRequested
    signal replacementConfirmed(string revision)
    visible: warning !== M0.PlayerPresenter.NoPreferenceWarning
    enabled: visible && interactionAllowed
    // Hidden, the band takes no room in the page's layout.
    implicitHeight: visible ? band.implicitHeight : 0
    Accessible.role: Accessible.AlertMessage
    Accessible.name: warningTitle + ". " + warningMessage

    PreferencesText {
        id: labels
    }

    function titleForWarning() {
        if (warningScope === M0.PlayerPresenter.SessionPersistence) {
            switch (warning) {
            case M0.PlayerPresenter.RecoveredFromBackup:
                return labels.sessionRecoveredTitle;
            case M0.PlayerPresenter.UsingDefaults:
                return labels.sessionDefaultsTitle;
            case M0.PlayerPresenter.FutureVersion:
                return labels.sessionFutureVersionTitle;
            case M0.PlayerPresenter.SaveFailed:
                return labels.sessionSaveFailedTitle;
            default:
                return "";
            }
        }
        if (warningScope === M0.PlayerPresenter.CombinedPersistence)
            return labels.combinedWarningTitle;
        switch (warning) {
        case M0.PlayerPresenter.RecoveredFromBackup:
            return labels.recoveredTitle;
        case M0.PlayerPresenter.UsingDefaults:
            return labels.defaultsTitle;
        case M0.PlayerPresenter.FutureVersion:
            return labels.futureVersionTitle;
        case M0.PlayerPresenter.SaveFailed:
            return labels.saveFailedTitle;
        default:
            return "";
        }
    }

    function messageForWarning() {
        if (warningScope === M0.PlayerPresenter.SessionPersistence) {
            switch (warning) {
            case M0.PlayerPresenter.RecoveredFromBackup:
                return labels.sessionRecoveredMessage;
            case M0.PlayerPresenter.UsingDefaults:
                return labels.sessionDefaultsMessage;
            case M0.PlayerPresenter.FutureVersion:
                return labels.sessionFutureVersionMessage;
            case M0.PlayerPresenter.SaveFailed:
                return labels.sessionSaveFailedMessage;
            default:
                return "";
            }
        }
        if (warningScope === M0.PlayerPresenter.CombinedPersistence) {
            switch (warning) {
            case M0.PlayerPresenter.RecoveredFromBackup:
                return labels.combinedRecoveredMessage;
            case M0.PlayerPresenter.UsingDefaults:
                return labels.combinedDefaultsMessage;
            case M0.PlayerPresenter.FutureVersion:
                return labels.combinedFutureVersionMessage;
            case M0.PlayerPresenter.SaveFailed:
                return labels.combinedSaveFailedMessage;
            default:
                return "";
            }
        }
        switch (warning) {
        case M0.PlayerPresenter.RecoveredFromBackup:
            return labels.recoveredMessage;
        case M0.PlayerPresenter.UsingDefaults:
            return labels.defaultsMessage;
        case M0.PlayerPresenter.FutureVersion:
            return labels.futureVersionMessage;
        case M0.PlayerPresenter.SaveFailed:
            return labels.saveFailedMessage;
        default:
            return "";
        }
    }

    function toneForWarning() {
        switch (warning) {
        case M0.PlayerPresenter.RecoveredFromBackup:
            return AuroraNotice.Info;
        case M0.PlayerPresenter.SaveFailed:
            return AuroraNotice.Error;
        default:
            return AuroraNotice.Warning;
        }
    }

    // The warning's own action: close it, save again or ask to replace the newer data.
    function warningActionForWarning() {
        if (dismissAvailable)
            return labels.dismissWarning;
        if (retryAvailable)
            return labels.retrySave;
        if (replacementAvailable)
            return replacementActionText;
        return "";
    }

    function replacementActionForScope() {
        if (warningScope === M0.PlayerPresenter.SessionPersistence)
            return labels.replaceSession;
        if (warningScope === M0.PlayerPresenter.CombinedPersistence)
            return labels.replaceLocalData;
        return labels.replacePreferences;
    }

    function replacementTitleForScope() {
        if (warningScope === M0.PlayerPresenter.SessionPersistence)
            return labels.replaceSessionConfirmationTitle;
        if (warningScope === M0.PlayerPresenter.CombinedPersistence)
            return labels.replaceLocalDataConfirmationTitle;
        return labels.replaceConfirmationTitle;
    }

    function replacementMessageForScope() {
        if (warningScope === M0.PlayerPresenter.SessionPersistence)
            return labels.replaceSessionConfirmationMessage;
        if (warningScope === M0.PlayerPresenter.CombinedPersistence)
            return labels.replaceLocalDataConfirmationMessage;
        return labels.replaceConfirmationMessage;
    }

    function isUsableFocusTarget(item) {
        return item && item.enabled && item.visible;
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

    function restoreFallbackAfterWarningChange() {
        const window = root.Window.window;
        const ownedFocus = actionOwnedFocus || (window && containsFocusItem(window.activeFocusItem));
        ++focusTransferRevision;
        focusRestorePending = ownedFocus;
        if (!ownedFocus)
            return;
        schedulePendingFocusRestore();
    }

    function schedulePendingFocusRestore() {
        const revision = focusTransferRevision;
        Qt.callLater(function () {
            if (revision !== root.focusTransferRevision || !root.focusRestorePending)
                return;
            if (!root.interactionAllowed || replacementConfirmation.opened)
                return;
            root.focusRestorePending = false;
            root.actionOwnedFocus = false;
            if (root.isUsableFocusTarget(root.fallbackFocusItem))
                root.fallbackFocusItem.forceActiveFocus(Qt.TabFocusReason);
        });
    }

    // The band's second button, which shows the warning's action next to the review.
    function secondaryButton() {
        const row = band.primaryButton.parent;
        for (let index = 0; index < row.children.length; ++index) {
            const child = row.children[index];
            if (child !== band.primaryButton && child.visible && child.text === band.secondaryActionText)
                return child;
        }
        return null;
    }

    function triggerWarningAction(opener) {
        if (dismissAvailable)
            dismissRequested();
        else if (retryAvailable)
            retryRequested();
        else if (replacementAvailable)
            openReplacementConfirmation(opener);
    }

    function announceWarning() {
        if (warning === M0.PlayerPresenter.NoPreferenceWarning) {
            lastAnnouncedWarning = -1;
            lastAnnouncedWarningScope = -1;
            return;
        }
        if (lastAnnouncedWarning === warning && lastAnnouncedWarningScope === warningScope)
            return;
        lastAnnouncedWarning = warning;
        lastAnnouncedWarningScope = warningScope;
        const politeness = warning === M0.PlayerPresenter.FutureVersion || warning === M0.PlayerPresenter.SaveFailed ? Accessible.Assertive : Accessible.Polite;
        root.Accessible.announce(root.Accessible.name, politeness);
    }

    function scheduleAnnouncement() {
        const observedWarning = warning;
        const observedWarningScope = warningScope;
        Qt.callLater(function () {
            if (root.warning === observedWarning && root.warningScope === observedWarningScope)
                root.announceWarning();
        });
    }

    function openReplacementConfirmation(opener) {
        if (!interactionAllowed || warning !== M0.PlayerPresenter.FutureVersion || warningRevision.length === 0 || replacementConfirmation.visible)
            return;
        replacementRestoreFocusItem = opener;
        replacementIntentRevision = warningRevision;
        replacementIntentActive = true;
        ++replacementFocusRevision;
        replacementConfirmation.open();
    }

    function consumeReplacementIntent() {
        replacementIntentActive = false;
        replacementIntentRevision = "";
        ++replacementFocusRevision;
    }

    function invalidateReplacementConfirmation() {
        if (!replacementIntentActive && !replacementConfirmation.visible && !replacementConfirmation.opened)
            return;
        consumeReplacementIntent();
        if (replacementConfirmation.visible || replacementConfirmation.opened)
            replacementConfirmation.close();
    }

    function confirmReplacement() {
        if (!replacementConfirmation.opened || !replacementIntentActive || replacementIntentRevision !== warningRevision || warning !== M0.PlayerPresenter.FutureVersion || !interactionAllowed)
            return;
        const revision = replacementIntentRevision;
        consumeReplacementIntent();
        replacementConfirmation.close();
        replacementConfirmed(revision);
    }

    onWarningChanged: {
        restoreFallbackAfterWarningChange();
        invalidateReplacementConfirmation();
        if (warning === M0.PlayerPresenter.NoPreferenceWarning) {
            lastAnnouncedWarning = -1;
            lastAnnouncedWarningScope = -1;
        } else {
            scheduleAnnouncement();
        }
    }
    onWarningScopeChanged: {
        invalidateReplacementConfirmation();
        if (warning === M0.PlayerPresenter.NoPreferenceWarning) {
            lastAnnouncedWarningScope = -1;
        } else {
            scheduleAnnouncement();
        }
    }
    onWarningRevisionChanged: invalidateReplacementConfirmation()
    onInteractionAllowedChanged: {
        if (!interactionAllowed)
            invalidateReplacementConfirmation();
        else if (interactionAllowed && focusRestorePending)
            schedulePendingFocusRestore();
    }
    Component.onCompleted: scheduleAnnouncement()

    // The band's actions own the focus while it is inside the band; leaving the band gives it back.
    Connections {
        target: root.Window.window
        function onActiveFocusItemChanged() {
            const item = root.Window.window.activeFocusItem;
            if (!root.visible || !root.interactionAllowed || root.focusRestorePending || !item)
                return;
            root.actionOwnedFocus = root.containsFocusItem(item);
        }
    }

    // The root stays the alert and announces it; the band only draws it, so it is not read twice.
    AuroraNotice {
        id: band
        anchors.fill: parent
        contract: root.contract
        controlId: "preference-persistence-notice"
        tone: root.toneForWarning()
        title: root.warningTitle
        text: root.warningMessage
        primaryActionText: root.reviewAvailable ? labels.reviewPreferences : root.warningActionText
        secondaryActionText: root.reviewAvailable ? root.warningActionText : ""
        Accessible.ignored: true
        onPrimaryTriggered: {
            if (root.reviewAvailable)
                root.reviewRequested();
            else
                root.triggerWarningAction(band.primaryButton);
        }
        onSecondaryTriggered: root.triggerWarningAction(root.secondaryButton())
    }

    AuroraConfirmDialog {
        id: replacementConfirmation
        contract: root.contract
        controlId: "preference-replacement-confirmation"
        destructive: true
        question: root.replacementConfirmationTitle
        consequence: root.replacementConfirmationMessage
        confirmText: labels.confirmReplacement
        cancelText: labels.cancelReplacement
        // The notice consumes the consent and closes the dialog itself; a stale consent leaves it as it is.
        closesOnConfirm: false
        // The focus goes back to the button that opened it, or to the fallback, only while interaction is allowed.
        restoresFocus: false

        onConfirmed: root.confirmReplacement()
        onAboutToHide: root.consumeReplacementIntent()
        onClosed: {
            const requested = root.replacementRestoreFocusItem;
            const revision = root.replacementFocusRevision;
            root.replacementRestoreFocusItem = null;
            if (root.interactionAllowed)
                Qt.callLater(function () {
                    if (revision !== root.replacementFocusRevision || replacementConfirmation.opened || !root.interactionAllowed)
                        return;
                    const destination = root.isUsableFocusTarget(requested) ? requested : root.fallbackFocusItem;
                    if (root.isUsableFocusTarget(destination))
                        destination.forceActiveFocus(Qt.TabFocusReason);
                });
        }
    }
}
