import QtQuick
import QtQml.Models
import QtQuick.Controls
import MusicPlayer.M0

PageSurface {
    id: root

    readonly property bool archiveAvailable: downloads !== null && downloads.canArchiveSettled === true
    readonly property bool archiveRetryAvailable: downloads !== null && downloads.canRetryArchive === true
    property var archiveConsentOwner: null
    property string archiveConsentToken: ""
    readonly property bool archiveConsentCurrent: archiveAvailable && archiveConsentOwner === downloads && archiveConsentToken.length > 0 && downloads.archiveConsentToken === archiveConsentToken
    property var closeConsentOwner: null
    property string closeConsentWarning: ""
    property var informationOwner: null
    property string informationJobId: ""
    property string informationText: ""
    // How the last copy of the information went; the fixture shows it as text.
    property int copyState: DownloadInformationDialog.CopyState.None
    readonly property string copyFeedback: labels.copyFeedback(copyState)
    property Item informationRestoreFocusItem: null
    property var discardConsentOwner: null
    property string discardConsentJobId: ""
    property string discardConsentToken: ""
    property bool discardConsentWithoutFiles: false
    property Item discardRestoreFocusItem: null
    readonly property bool discardConsentCurrent: opened && !lyricsDialog.visible && discardConsentOwner !== null && discardConsentOwner === downloads && discardConsentToken.length > 0 && downloads.discardConsentJobId === discardConsentJobId && downloads.discardConsentToken === discardConsentToken && discardConsentWithoutFiles === (downloads.discardConsentWithoutFiles === true)
    // The downloads the person is asked about before they leave the list, and what their files are.
    property var removalOwner: null
    property var removalJobIds: []
    property int removalFiles: 0
    // The downloads whose song the player has open: their files stay.
    property var removalKept: []
    readonly property bool removalAvailable: downloads !== null && typeof downloads.removeDownloads === "function"
    readonly property bool removalReady: removalAvailable && downloads.canRemoveDownloads === true
    property var importConsentOwner: null
    property string importConsentJobId: ""
    property string importConsentToken: ""
    property var importConsentRow: null
    property Item importRestoreFocusItem: null
    readonly property bool importConsentCurrent: importConsentOwner !== null && importConsentOwner === downloads && importConsentToken.length > 0 && downloads.importConsentJobId === importConsentJobId && downloads.importConsentToken === importConsentToken && importConsentRow !== null && importConsentRow.jobId === importConsentJobId && importConsentRow.canImportRecovered && !importConsentRow.validationBusy && importConsentRow.validationIdentityCurrent() && content !== null && content.jobsList.itemAtIndex(importConsentRow.index) === importConsentRow
    readonly property bool closeWithoutSaveAvailable: downloads !== null && downloads.canCloseAfterFinalSaveFailure
    required property ShellUiContract contract
    property var downloads: null
    property var songEdit: null
    property var playlists: null
    // 0 all, 1 with errors, 2 completed, 3 queued, 4 downloading.
    property int jobFilter: 0
    // The window is narrow: the Aurora page keeps only the title and tighter spacing.
    property bool compact: false
    // ADR-0019: the library's confirmed download ledger, for the destinations line.
    property var library: null
    readonly property bool openFolderAvailable: downloads !== null && typeof downloads.openDownloadDirectory === "function" && typeof downloads.downloadDirectoryText === "string" && downloads.downloadDirectoryText.length > 0
    readonly property bool directoryActionPending: openFolderAvailable && downloads.downloadDirectoryPending === true
    readonly property var lyricsBackend: downloads !== null && typeof downloads.lyrics !== "undefined" ? downloads.lyrics : null
    readonly property bool lyricsAvailable: lyricsBackend !== null && lyricsBackend.hasRequest
    property Item fallbackFocusItem: null
    property bool focusRestoreAllowed: true
    property Item restoreFocusItem: null
    readonly property bool retryAdmissionAvailable: downloads !== null && downloads.canRetryAdmission
    readonly property bool retryFinalSaveAvailable: downloads !== null && downloads.canRetryFinalSave
    readonly property bool retryStartupAvailable: downloads !== null && downloads.canRetryStartup
    readonly property bool renewNamespaceAvailable: downloads !== null && downloads.canRenewNamespace
    readonly property string warning: downloads !== null ? downloads.warningText : ""

    // The dialogs the content draws; the panel opens and closes them by kind.
    enum DialogKind {
        Archive,
        Import,
        Discard,
        Exit,
        Information,
        Remove
    }
    // The loaded content: the Aurora page or the frozen fixture. Both answer the same calls.
    readonly property var content: contentLoader.item
    readonly property Item focusRelayBefore: relayBefore
    readonly property Item focusRelayAfter: relayAfter
    readonly property var filteredJobsModel: filteredJobs

    signal exitRequested

    function rowIdentityCurrent(row) {
        return opened && downloads !== null && row !== null && row.validationIdentityCurrent() && content !== null && content.jobsList.itemAtIndex(row.index) === row;
    }
    function rowActionAllowed(row) {
        return rowIdentityCurrent(row) && !anyDialogOpen() && !lyricsDialog.visible;
    }
    function showInformation(row, opener) {
        if (!rowActionAllowed(row) || typeof downloads.downloadInformation !== "function")
            return;
        const owner = downloads;
        const jobId = row.jobId;
        const text = owner.downloadInformation(jobId);
        if (!text || owner !== downloads || !rowIdentityCurrent(row) || row.jobId !== jobId)
            return;
        informationOwner = owner;
        informationJobId = jobId;
        informationText = text;
        copyState = DownloadInformationDialog.CopyState.None;
        informationRestoreFocusItem = opener;
        openDialog(DownloadsPanel.DialogKind.Information, opener);
    }
    function invalidateInformation() {
        informationOwner = null;
        informationJobId = "";
        informationText = "";
        copyState = DownloadInformationDialog.CopyState.None;
        closeDialog(DownloadsPanel.DialogKind.Information);
    }
    function refreshInformation() {
        if (!dialogOpen(DownloadsPanel.DialogKind.Information))
            return;
        if (!opened || informationOwner === null || informationOwner !== downloads) {
            invalidateInformation();
            return;
        }
        const text = informationOwner.downloadInformation(informationJobId);
        if (!text) {
            invalidateInformation();
            return;
        }
        if (informationText !== text) {
            informationText = text;
            copyState = DownloadInformationDialog.CopyState.None;
        }
    }
    function copyInformation() {
        refreshInformation();
        if (!dialogOpened(DownloadsPanel.DialogKind.Information) || informationOwner === null || informationOwner !== downloads || typeof informationOwner.copyDownloadInformation !== "function")
            return;
        const owner = informationOwner;
        const jobId = informationJobId;
        const copied = owner.copyDownloadInformation(jobId) === true;
        if (dialogOpened(DownloadsPanel.DialogKind.Information) && informationOwner === owner && downloads === owner && informationJobId === jobId)
            copyState = copied ? DownloadInformationDialog.CopyState.Copied : DownloadInformationDialog.CopyState.Failed;
    }

    function canPromptArchive() {
        return opened && archiveAvailable && !anyDialogOpen() && !lyricsDialog.visible;
    }
    function requestArchiveConsent() {
        if (!canPromptArchive())
            return;
        const owner = downloads;
        if (owner.requestArchiveConfirmation() !== true || !owner)
            return;
        const token = owner.archiveConsentToken;
        if (owner !== downloads || !canPromptArchive() || !token) {
            if (token)
                owner.cancelArchiveConfirmation(token);
            return;
        }
        archiveConsentOwner = owner;
        archiveConsentToken = token;
        openDialog(DownloadsPanel.DialogKind.Archive, null);
    }
    function invalidateArchiveConsent() {
        const owner = archiveConsentOwner;
        const token = archiveConsentToken;
        archiveConsentOwner = null;
        archiveConsentToken = "";
        if (owner !== null && token.length > 0)
            owner.cancelArchiveConfirmation(token);
        closeDialog(DownloadsPanel.DialogKind.Archive);
    }
    function confirmArchiveConsent() {
        if (!opened || !dialogOpened(DownloadsPanel.DialogKind.Archive) || !archiveConsentCurrent)
            return;
        const owner = archiveConsentOwner;
        const token = archiveConsentToken;
        archiveConsentOwner = null;
        archiveConsentToken = "";
        owner.confirmArchive(token);
        closeDialog(DownloadsPanel.DialogKind.Archive);
    }
    function canPromptDiscard() {
        return opened && downloads !== null && !anyDialogOpen() && !lyricsDialog.visible;
    }
    function requestDiscardConsent(jobId, opener) {
        if (!canPromptDiscard())
            return;
        const owner = downloads;
        if (owner.requestDiscardPartials(jobId) !== true || !owner)
            return;
        const token = owner.discardConsentToken;
        const jobMatches = owner.discardConsentJobId === jobId;
        if (owner !== downloads || !canPromptDiscard() || !jobMatches || !token) {
            if (jobMatches && token)
                owner.cancelDiscardPartialsConfirmation(jobId, token);
            return;
        }
        discardConsentOwner = owner;
        discardConsentJobId = jobId;
        discardConsentWithoutFiles = owner.discardConsentWithoutFiles === true;
        discardConsentToken = token;
        discardRestoreFocusItem = opener;
        if (discardConsentCurrent)
            openDialog(DownloadsPanel.DialogKind.Discard, opener);
        else
            invalidateDiscardConsent();
    }
    function invalidateDiscardConsent() {
        const owner = discardConsentOwner;
        const jobId = discardConsentJobId;
        const token = discardConsentToken;
        discardConsentOwner = null;
        discardConsentJobId = "";
        discardConsentToken = "";
        discardConsentWithoutFiles = false;
        if (owner !== null && token.length > 0)
            owner.cancelDiscardPartialsConfirmation(jobId, token);
        closeDialog(DownloadsPanel.DialogKind.Discard);
    }
    function confirmDiscardConsent() {
        if (!dialogOpened(DownloadsPanel.DialogKind.Discard) || !discardConsentCurrent)
            return;
        const owner = discardConsentOwner;
        const jobId = discardConsentJobId;
        const token = discardConsentToken;
        owner.confirmDiscardPartials(jobId, token);
        invalidateDiscardConsent();
    }
    function requestRecoveredImportConsent(jobId, opener, row) {
        if (!opened || downloads === null || anyDialogOpen() || !row || !row.canImportRecovered || row.validationBusy || !row.validationIdentityCurrent() || row.jobId !== jobId || content === null || content.jobsList.itemAtIndex(row.index) !== row)
            return;
        const owner = downloads;
        if (owner.requestRecoveredImport(jobId) !== true)
            return;
        importConsentOwner = owner;
        importConsentJobId = owner.importConsentJobId;
        importConsentToken = owner.importConsentToken;
        importConsentRow = row;
        importRestoreFocusItem = opener;
        if (importConsentCurrent)
            openDialog(DownloadsPanel.DialogKind.Import, opener);
        else
            invalidateImportConsent();
    }
    function invalidateImportConsent() {
        const owner = importConsentOwner;
        const jobId = importConsentJobId;
        const token = importConsentToken;
        importConsentOwner = null;
        importConsentJobId = "";
        importConsentToken = "";
        importConsentRow = null;
        if (owner !== null && token.length > 0)
            owner.cancelRecoveredImportConfirmation(jobId, token);
        closeDialog(DownloadsPanel.DialogKind.Import);
    }
    function confirmImportConsent() {
        if (!dialogOpened(DownloadsPanel.DialogKind.Import) || !importConsentCurrent)
            return;
        const owner = importConsentOwner;
        const jobId = importConsentJobId;
        const token = importConsentToken;
        owner.confirmRecoveredImport(jobId, token);
        invalidateImportConsent();
    }

    function requestRemoval(jobIds, opener) {
        if (!opened || !removalReady || jobIds.length === 0 || anyDialogOpen() || lyricsDialog.visible)
            return;
        const files = downloads.removableFiles(jobIds);
        removalOwner = downloads;
        removalJobIds = jobIds;
        removalFiles = files.count;
        removalKept = files.kept;
        openDialog(DownloadsPanel.DialogKind.Remove, opener);
    }
    function invalidateRemoval() {
        removalOwner = null;
        closeDialog(DownloadsPanel.DialogKind.Remove);
    }
    // True when the binding took the removal: it starts now and reports its result later.
    function confirmRemoval(deleteFiles: bool): bool {
        if (!dialogOpened(DownloadsPanel.DialogKind.Remove) || !removalReady || removalOwner !== downloads)
            return false;
        return removalOwner.removeDownloads(removalJobIds, deleteFiles, removalKept) === true;
    }
    // Esc ends the selection before it closes the page; false when there is none.
    function endSelection(): bool {
        return content !== null && typeof content.endSelection === "function" && content.endSelection();
    }

    function confirmCloseWithoutSave() {
        if (!dialogOpened(DownloadsPanel.DialogKind.Exit) || !closeWithoutSaveAvailable || closeConsentOwner !== downloads || closeConsentWarning !== warning)
            return;
        const owner = closeConsentOwner;
        invalidateCloseConsent();
        if (owner.closeAfterFinalSaveFailure() === true)
            root.exitRequested();
    }
    function invalidateCloseConsent() {
        closeConsentOwner = null;
        closeConsentWarning = "";
        closeDialog(DownloadsPanel.DialogKind.Exit);
    }
    function dialogOpen(kind): bool {
        return content !== null && content.dialogOpen(kind);
    }
    function anyDialogOpen(): bool {
        return [DownloadsPanel.DialogKind.Archive, DownloadsPanel.DialogKind.Import, DownloadsPanel.DialogKind.Discard, DownloadsPanel.DialogKind.Exit, DownloadsPanel.DialogKind.Information, DownloadsPanel.DialogKind.Remove].some(kind => dialogOpen(kind));
    }
    function dialogOpened(kind): bool {
        return content !== null && content.dialogOpened(kind);
    }
    function openDialog(kind, opener) {
        if (content !== null)
            content.openDialog(kind, opener);
    }
    function closeDialog(kind) {
        if (content !== null)
            content.closeDialog(kind);
    }
    // Takes the focus to what the attention notice offers; false when it offers nothing.
    function focusAttention(): bool {
        return content !== null && typeof content.focusAttention === "function" && content.focusAttention();
    }
    function openLyrics(opener) {
        if (!lyricsAvailable)
            return;
        lyricsDialog.restoreFocusItem = opener;
        lyricsDialog.open();
    }
    function openFrom(opener) {
        if (downloads === null)
            return;
        restoreFocusItem = opener;
        open();
    }
    function requestCloseWithoutSave() {
        if (!closeWithoutSaveAvailable || anyDialogOpen())
            return;
        closeConsentOwner = downloads;
        closeConsentWarning = warning;
        openDialog(DownloadsPanel.DialogKind.Exit, null);
    }
    // Activity filters: each job state belongs to at most one filter; cancelled
    // jobs appear only when every job is shown.
    function jobMatchesFilter(state) {
        switch (jobFilter) {
        case 1:
            return state === "failed" || state === "import_failed" || state === "interrupted";
        case 2:
            return state === "completed" || state === "importing" || state === "imported";
        case 3:
            return state === "queued";
        case 4:
            return state === "downloading" || state === "converting" || state === "publishing" || state === "cancelling";
        }
        return true;
    }
    function emptyText() {
        switch (jobFilter) {
        case 1:
            return labels.emptyErrors;
        case 2:
            return labels.emptyCompleted;
        case 3:
            return labels.emptyQueued;
        case 4:
            return labels.emptyActive;
        }
        return labels.empty;
    }
    // A relay target can be missing or disabled, for instance while the app exits: the focus then
    // follows the window's own Tab chain past this page.
    function relayFocus(target, fallback, reason) {
        const next = target && target.visible && target.enabled ? target : fallback;
        if (next)
            next.forceActiveFocus(reason);
    }

    // Embedded, the page viewport clips the content itself, and reaches sideBleed into the margins for the rings,
    // the shadows and the scroll bar: a clip here would cut them at the page edge.
    clip: !embedded
    closePolicy: Popup.CloseOnEscape
    dim: false
    focus: true
    modal: !embedded
    objectName: "downloads-panel"
    padding: embedded ? 0 : contract.spacingUnit * 3
    popupType: Popup.Item

    background: Rectangle {
        // Inline Aurora pages sit on the canvas; the legacy dialog keeps its card.
        border.color: root.contract.borderColor
        border.width: root.embedded ? 0 : (root.contract.highContrast ? 2 : 1)
        color: root.embedded ? root.contract.canvasColor : root.contract.surfaceRaisedColor
        radius: root.embedded ? 0 : root.contract.radiusMedium

        // KeyNavigation is reciprocal: a target outside the page would get its own Tab/Shift+Tab rewired into this
        // page, even while it is hidden. The page points at these relays instead and they hand the focus on.
        Item {
            id: relayBefore
            objectName: "focus-relay-before"
            width: 0
            height: 0
            activeFocusOnTab: false
            Accessible.ignored: true
            onActiveFocusChanged: {
                if (activeFocus)
                    root.relayFocus(root.previousFocusItem, root.nextItemInFocusChain(false), Qt.BacktabFocusReason);
            }
        }
        Item {
            id: relayAfter
            objectName: "focus-relay-after"
            width: 0
            height: 0
            activeFocusOnTab: false
            Accessible.ignored: true
            onActiveFocusChanged: {
                if (activeFocus)
                    root.relayFocus(root.nextFocusItem, relayAfter.nextItemInFocusChain(true), Qt.TabFocusReason);
            }
        }
    }
    contentItem: Loader {
        id: contentLoader

        Accessible.name: root.embedded ? navigationLabels.activity : labels.title
        Accessible.role: root.embedded ? Accessible.Pane : Accessible.Dialog
        objectName: "downloads-content"
        sourceComponent: root.embedded ? root.auroraContent : root.legacyContent
    }
    // The fixture dialog keeps its content; the inline page draws the Aurora one.
    property Component legacyContent: Component {
        DownloadsLegacyContent {
            panel: root
        }
    }
    property Component auroraContent: Component {
        DownloadsAuroraContent {
            panel: root
        }
    }

    onAboutToHide: {
        invalidateRemoval();
        invalidateInformation();
        invalidateArchiveConsent();
        invalidateCloseConsent();
        invalidateDiscardConsent();
        invalidateImportConsent();
    }
    onArchiveConsentCurrentChanged: {
        if (!archiveConsentCurrent)
            Qt.callLater(function () {
                if (!root.archiveConsentCurrent)
                    root.invalidateArchiveConsent();
            });
    }
    onDiscardConsentCurrentChanged: {
        if (!discardConsentCurrent)
            Qt.callLater(function () {
                if (!root.discardConsentCurrent)
                    root.invalidateDiscardConsent();
            });
    }
    onImportConsentCurrentChanged: {
        if (!importConsentCurrent)
            Qt.callLater(function () {
                if (!root.importConsentCurrent)
                    root.invalidateImportConsent();
            });
    }
    onCloseWithoutSaveAvailableChanged: {
        if (!closeWithoutSaveAvailable)
            invalidateCloseConsent();
    }
    onClosed: {
        lyricsDialog.restoreFocusItem = null;
        lyricsDialog.close();
        const target = restoreFocusItem;
        restoreFocusItem = null;
        Qt.callLater(function () {
            if (root.visible || !root.focusRestoreAllowed)
                return;
            const destination = target && target.visible && target.enabled ? target : root.fallbackFocusItem;
            if (destination && destination.visible && destination.enabled)
                destination.forceActiveFocus(Qt.TabFocusReason);
        });
    }
    onDownloadsChanged: {
        endSelection();
        invalidateRemoval();
        invalidateInformation();
        invalidateArchiveConsent();
        invalidateCloseConsent();
        invalidateDiscardConsent();
        invalidateImportConsent();
        if (downloads === null)
            close();
    }
    blockingUiOpen: content !== null && content.blockingUiOpen || lyricsDialog.visible
    onSurfaceOpened: {
        if (content !== null)
            content.focusInitial();
    }
    onJobFilterChanged: jobStateFilter.invalidate()
    onWarningChanged: invalidateCloseConsent()

    NavigationText {
        id: navigationLabels
    }
    DownloadText {
        id: labels
    }
    // The proxy accepts only item models, so it never receives null.
    ListModel {
        id: noJobs
    }
    SortFilterProxyModel {
        id: filteredJobs

        model: root.downloads !== null && !!root.downloads.jobsModel ? root.downloads.jobsModel : noJobs

        filters: [
            FunctionFilter {
                id: jobStateFilter

                enabled: root.jobFilter !== 0

                function filter(data: RoleData): bool {
                    return root.jobMatchesFilter(data.state);
                }
            }
        ]
    }

    component RoleData: QtObject {
        property string state
    }
    Connections {
        target: root.downloads !== null ? root.downloads.jobsModel : null
        function onDataChanged() {
            root.refreshInformation();
        }
        function onRowsRemoved() {
            root.refreshInformation();
        }
        function onModelReset() {
            root.refreshInformation();
        }
    }
    DownloadLyricsPanel {
        id: lyricsDialog
        contract: root.contract
        backend: root.lyricsBackend
    }
}
