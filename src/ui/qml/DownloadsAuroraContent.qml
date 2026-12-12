pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// The Aurora Atividade page: editorial header with the folder action, one attention notice,
// the filters with the archive action, and the list. DownloadsPanel keeps the state and the
// rules; this item draws them and answers the calls the panel makes (dialogOpen, openDialog
// and kin).
ColumnLayout {
    id: root

    // What the attention notice offers first, in priority order (the table in the plan).
    enum Attention {
        None,
        FinalSave,
        Startup,
        History,
        Admission,
        Lyrics
    }

    readonly property bool blockingUiOpen: attentionMenu.visible || cardMenu.visible || selectionPlaylistMenu.visible || removalConfirmation.visible || informationDialog.visible || archiveConfirmation.visible || discardConfirmation.visible || importConfirmation.visible || exitConfirmation.visible
    readonly property var jobsList: jobsListView
    required property var panel

    // Room for the focus ring of the controls at the edges: the page viewport clips what passes it.
    readonly property real ringBleed: 2 + root.panel.contract.focusRingWidth
    readonly property bool lyricsBusy: root.panel.lyricsAvailable && root.panel.lyricsBackend.busy === true
    readonly property int attention: {
        if (root.panel.retryFinalSaveAvailable)
            return DownloadsAuroraContent.Attention.FinalSave;
        if (root.panel.retryStartupAvailable)
            return DownloadsAuroraContent.Attention.Startup;
        if (root.panel.renewNamespaceAvailable)
            return DownloadsAuroraContent.Attention.History;
        if (root.panel.retryAdmissionAvailable)
            return DownloadsAuroraContent.Attention.Admission;
        if (root.panel.lyricsAvailable)
            return DownloadsAuroraContent.Attention.Lyrics;
        return DownloadsAuroraContent.Attention.None;
    }
    // The menu holds every available action but the main one, in the same order.
    readonly property bool menuFinalSave: root.attention !== DownloadsAuroraContent.Attention.FinalSave && root.panel.retryFinalSaveAvailable
    readonly property bool menuStartup: root.attention !== DownloadsAuroraContent.Attention.Startup && root.panel.retryStartupAvailable
    readonly property bool menuHistory: root.attention !== DownloadsAuroraContent.Attention.History && root.panel.renewNamespaceAvailable
    readonly property bool menuAdmission: root.attention !== DownloadsAuroraContent.Attention.Admission && root.panel.retryAdmissionAvailable
    readonly property bool menuLyrics: root.attention !== DownloadsAuroraContent.Attention.Lyrics && root.panel.lyricsAvailable
    readonly property bool attentionMenuShown: root.menuFinalSave || root.menuStartup || root.menuHistory || root.menuAdmission || root.menuLyrics || root.panel.closeWithoutSaveAvailable
    readonly property bool attentionShown: root.attention !== DownloadsAuroraContent.Attention.None || root.panel.warning.length > 0 || root.panel.closeWithoutSaveAvailable
    readonly property bool lyricsFirst: root.attention === DownloadsAuroraContent.Attention.Lyrics
    readonly property string statusText: root.panel.downloads !== null && typeof root.panel.downloads.statusText === "string" ? root.panel.downloads.statusText : ""
    // The ⋯ of the notice: where the focus goes back after its menu and the dialogs it opens.
    property Item attentionOpener: null
    // A menu item that opens an app dialog waits for the menu's closed.
    property bool exitPending: false
    property bool lyricsPending: false
    property bool informationPending: false
    property bool discardPending: false
    property bool removePending: false
    // The card the download menu opened for, and the state it had then.
    property DownloadCard menuCard: null
    property string menuStateToken: ""
    // The menu still names a download that is in the list, in the state it had, under the same binding.
    readonly property bool menuCardCurrent: cardMenu.targetValid && root.menuCard !== null && root.menuCard.jobId === cardMenu.jobId && root.menuCard.stateToken === root.menuStateToken && root.menuCard.validationIdentityCurrent() && root.panel.opened && jobsListView.itemAtIndex(root.menuCard.index) === root.menuCard

    objectName: "downloads-aurora-content"
    spacing: root.panel.compact ? 12 : 16

    function attentionActionText(kind: int): string {
        switch (kind) {
        case DownloadsAuroraContent.Attention.FinalSave:
            return labels.retryFinalSave;
        case DownloadsAuroraContent.Attention.Startup:
            return labels.retryStartup;
        case DownloadsAuroraContent.Attention.History:
            return labels.recoverHistory;
        case DownloadsAuroraContent.Attention.Admission:
            return labels.retryAdmission;
        case DownloadsAuroraContent.Attention.Lyrics:
            return root.lyricsBusy ? labels.lyricsBusy : labels.reviewLyrics;
        }
        return "";
    }
    // Each action checks its live capability again, as the buttons of the fixture do.
    function runAttention(kind: int, opener: Item) {
        switch (kind) {
        case DownloadsAuroraContent.Attention.FinalSave:
            if (root.panel.retryFinalSaveAvailable)
                root.panel.downloads.retryFinalSave();
            break;
        case DownloadsAuroraContent.Attention.Startup:
            if (root.panel.retryStartupAvailable)
                root.panel.downloads.retryStartup();
            break;
        case DownloadsAuroraContent.Attention.History:
            if (root.panel.renewNamespaceAvailable)
                root.panel.downloads.renewNamespace();
            break;
        case DownloadsAuroraContent.Attention.Admission:
            if (root.panel.retryAdmissionAvailable)
                root.panel.downloads.retryAdmission();
            break;
        case DownloadsAuroraContent.Attention.Lyrics:
            if (root.panel.lyricsAvailable && !root.lyricsBusy)
                root.panel.openLyrics(opener);
            break;
        }
    }
    function dialogFor(kind) {
        switch (kind) {
        case DownloadsPanel.DialogKind.Archive:
            return archiveConfirmation;
        case DownloadsPanel.DialogKind.Import:
            return importConfirmation;
        case DownloadsPanel.DialogKind.Discard:
            return discardConfirmation;
        case DownloadsPanel.DialogKind.Exit:
            return exitConfirmation;
        case DownloadsPanel.DialogKind.Information:
            return informationDialog;
        case DownloadsPanel.DialogKind.Remove:
            return removalConfirmation;
        }
        return null;
    }
    function dialogOpen(kind): bool {
        const dialog = dialogFor(kind);
        return dialog !== null && dialog.visible;
    }
    function dialogOpened(kind): bool {
        const dialog = dialogFor(kind);
        return dialog !== null && dialog.opened;
    }
    // Where a dialog the panel opens with no opener gives the focus back: the archive action, or the notice's ⋯.
    function defaultOpener(kind) {
        switch (kind) {
        case DownloadsPanel.DialogKind.Archive:
            return archiveButton;
        case DownloadsPanel.DialogKind.Exit:
            return attentionMore();
        }
        return null;
    }
    // The dialog gives the focus back to its opener: the button, or the ⋯ of the menu, it came from.
    function openDialog(kind, opener) {
        const dialog = dialogFor(kind);
        if (dialog === null)
            return;
        dialog.opener = opener ? opener : defaultOpener(kind);
        dialog.open();
        if (dialog.opener)
            dialog.previousFocus = dialog.opener;
    }
    // Once the dialog has closed, its opener takes the focus back; when it is gone or off, the fallback decides.
    function restoreFocus(dialog, target, fallback) {
        Qt.callLater(function () {
            if (!root || !root.panel.opened || dialog.visible)
                return;
            if (root.usable(target))
                target.forceActiveFocus(Qt.TabFocusReason);
            else
                fallback();
        });
    }
    function focusList() {
        jobsListView.forceActiveFocus(Qt.TabFocusReason);
    }
    function closeDialog(kind) {
        const dialog = dialogFor(kind);
        if (dialog !== null && dialog.visible)
            dialog.close();
    }
    function usable(item): bool {
        return item !== null && item !== undefined && item.visible && item.enabled;
    }
    // The items the pieces build (the notice's ⋯, the chosen filter) are found by their ids.
    function descendant(item, name: string) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        const children = item.children;
        for (let index = 0; index < children.length; ++index) {
            const found = descendant(children[index], name);
            if (found)
                return found;
        }
        return null;
    }
    function attentionMore() {
        return attentionNotice.moreButton;
    }
    function filterStop() {
        return filters.visible ? descendant(filters, filters.controlId + "-" + filters.currentIndex) : null;
    }
    // The first usable stop of the page: the folder action, the notice's action, the chosen filter.
    function focusInitial() {
        const target = [openFolderButton, attentionNotice.primaryButton, filterStop()].find(item => root.usable(item));
        (target || jobsListView).forceActiveFocus(Qt.TabFocusReason);
    }
    // Only when nothing took the focus meanwhile: it fell to the frame of the page, to the window or to an
    // item gone from view.
    function keepFocusInPage() {
        const window = root.Window.window;
        const current = window ? window.activeFocusItem : null;
        const fellBack = !current || !current.visible || current === window.contentItem || current === root || current === root.parent;
        if (root.panel.opened && fellBack)
            root.focusInitial();
    }
    function leaveGoneNoticeAction(action) {
        if (action.activeFocus && !root.usable(action))
            Qt.callLater(root.focusInitialFrom, action);
    }
    // Only when the gone action still holds the focus: nothing else took it meanwhile.
    function focusInitialFrom(action) {
        if (root.panel.opened && action.activeFocus && !root.usable(action))
            root.focusInitial();
    }
    // The first usable stop of the page, in Tab order. Whichever it is (the folder action can be hidden or
    // waiting), Shift+Tab from it leaves the page through the relay, as from the folder action.
    function firstStop() {
        const stops = [openFolderButton, attentionNotice.primaryButton, attentionNotice.moreShown ? attentionMore() : null, filterStop(), markAllButton];
        return stops.find(item => root.usable(item)) || null;
    }
    function backtabFrom(item) {
        return item !== null && root.firstStop() === item ? root.panel.focusRelayBefore : null;
    }
    function focusAttention(): bool {
        const target = [attentionNotice.primaryButton, attentionMore()].find(item => root.usable(item));
        if (!target)
            return false;
        target.forceActiveFocus(Qt.TabFocusReason);
        return true;
    }
    // Tab from the list: the action of the current card, else its ⋯.
    function firstCardControl() {
        const card = jobsListView.currentItem as DownloadCard;
        if (!card || root.selection.active)
            return root.panel.focusRelayAfter;
        return root.usable(card.primaryControl) ? card.primaryControl : card.moreControl;
    }
    // The stop right before the list; the bindings read what decides it, so they follow it.
    function lastTopControl() {
        const chosen = filters.visible && filters.currentIndex >= 0 ? filterStop() : null;
        const stops = [openFolderButton, attentionNotice.primaryButton, attentionNotice.moreShown ? attentionMore() : null, chosen, selectButton, archiveButton, markAllButton, editMarkedButton, playlistMarkedButton, removeMarkedButton, cancelSelectionButton].filter(item => root.usable(item));
        return stops.length > 0 ? stops[stops.length - 1] : root.panel.focusRelayBefore;
    }
    function reclaimFocus() {
        const window = root.Window.window;
        const item = window ? window.activeFocusItem : null;
        if (!root.panel.opened || !item || item.visible)
            return;
        if (root.usable(root.panel.lastFocusItem))
            root.panel.lastFocusItem.forceActiveFocus(Qt.OtherFocusReason);
        else
            root.focusInitial();
    }
    function moveCursor(index) {
        if (jobsListView.count === 0)
            return;
        jobsListView.currentIndex = Math.max(0, Math.min(index, jobsListView.count - 1));
        jobsListView.positionViewAtIndex(jobsListView.currentIndex, ListView.Contain);
        // When the page scrolls instead of the list, the page brings the card into view.
        if (!jobsListView.scrollsItself)
            root.panel.revealFocusedItem(jobsListView.currentItem);
    }
    // The card a screen away (direction 1 down, -1 up): the farthest one whose top is within a screen of the current
    // card's top. The distance is measured between tops, as the view lays the cards out; a screen is this definition,
    // not an exact undo (PageUp measures from the card it lands on). A card not created yet counts as tall as the
    // current one; the move is at least one.
    function pageTarget(direction: int): int {
        const current = jobsListView.currentIndex;
        const card = jobsListView.currentItem;
        if (!card)
            return current + direction;
        const screen = Math.min(jobsListView.height, root.panel.height - 2 * root.panel.padding);
        let index = current;
        let travelled = 0;
        while (index + direction >= 0 && index + direction < jobsListView.count) {
            const passed = jobsListView.itemAtIndex(direction > 0 ? index : index + direction);
            travelled += (passed ? passed.height : card.height) + jobsListView.spacing;
            if (travelled > screen)
                break;
            index += direction;
        }
        return index === current ? current + direction : index;
    }
    // Read with the empty list, which stays a stop: what the filter shows nothing of.
    function emptyListDescription(): string {
        if (jobsListView.count > 0)
            return "";
        return root.panel.emptyText();
    }
    // The list takes the focus, so the keyboard marks the current download at once.
    function beginSelection() {
        if (root.panel.removalAvailable)
            root.panel.downloads.dismissRemovalText();
        selectionFeedback.text = "";
        root.selection.begin();
        root.moveCursor(Math.max(0, jobsListView.currentIndex));
        (jobsListView.currentItem || jobsListView).forceActiveFocus(Qt.TabFocusReason);
    }
    function endSelection(): bool {
        if (!root.selection.active)
            return false;
        const held = [markAllButton, editMarkedButton, playlistMarkedButton, removeMarkedButton, cancelSelectionButton].some(button => button.activeFocus);
        selectionPlaylistMenu.close();
        selectionFeedback.text = "";
        root.selection.end();
        if (held)
            Qt.callLater(root.focusAfterSelection);
        return true;
    }
    function focusAfterSelection() {
        if (!root.panel.opened)
            return;
        if (root.usable(selectButton))
            selectButton.forceActiveFocus(Qt.TabFocusReason);
        else
            root.focusList();
    }
    function toggleMark(card) {
        if (root.selection.active && card && card.canMark && root.panel.rowIdentityCurrent(card))
            root.selection.toggle(card.jobId);
    }
    // The keys of the removal in the list; false leaves the key to the rest of the page.
    function removalKey(event): bool {
        const card = jobsListView.currentItem as DownloadCard;
        const plain = event.modifiers === Qt.NoModifier || event.modifiers === Qt.KeypadModifier;
        if (event.key === Qt.Key_Delete && plain) {
            if (root.selection.active)
                root.panel.requestRemoval(root.selection.removableMarked, card);
            else if (card && card.canRemove && root.panel.rowActionAllowed(card))
                root.panel.requestRemoval([card.jobId], card);
            return true;
        }
        if (!root.selection.active)
            return false;
        if (event.key === Qt.Key_A && event.modifiers === Qt.ControlModifier) {
            root.selection.markAll();
            return true;
        }
        if (plain && (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
            if (!event.isAutoRepeat)
                root.toggleMark(card);
            return true;
        }
        return false;
    }
    // Every action checks the card's row identity and its own live state first, as the buttons of the fixture do.
    function runPrimary(card, opener) {
        root.moveCursor(card.index);
        if (!card.primaryEnabled || !root.panel.rowActionAllowed(card))
            return;
        const downloads = root.panel.downloads;
        switch (card.primaryKind) {
        case DownloadCard.PrimaryKind.Cancel:
            downloads.jobsModel.cancel(card.jobId);
            break;
        case DownloadCard.PrimaryKind.Retry:
            if (typeof downloads.retryDownload === "function")
                downloads.retryDownload(card.jobId);
            break;
        case DownloadCard.PrimaryKind.RetryImport:
            downloads.jobsModel.retryImport(card.jobId);
            break;
        case DownloadCard.PrimaryKind.ImportRecovered:
            root.panel.requestRecoveredImportConsent(card.validationJobId, opener, card);
            break;
        case DownloadCard.PrimaryKind.Review:
            downloads.reviewFiles(card.jobId);
            break;
        }
    }
    // The menu hangs from the card and gives the focus back to the ⋯ that opened it, else to the card: the list's
    // navigation focus (the list is a focus scope and would hand it to the button it last held).
    function openCardMenu(card, index, keyboard) {
        if (root.selection.active || !card || index < 0 || jobsListView.itemAtIndex(index) !== card || !root.panel.rowActionAllowed(card))
            return;
        root.moveCursor(index);
        const target = card.moreControl.activeFocus ? card.moreControl : card;
        root.menuCard = card;
        root.menuStateToken = card.stateToken;
        cardMenu.jobId = card.jobId;
        cardMenu.openFrom(card, target, card.width - cardMenu.implicitWidth, card.height, keyboard);
    }
    function closeStaleCardMenu() {
        if (!root.menuCardCurrent && cardMenu.targetValid)
            root.closeCardMenu();
    }
    // The menu no longer names its download: it closes, and nothing it holds can act.
    function closeCardMenu() {
        cardMenu.jobId = "";
        root.menuCard = null;
        root.menuStateToken = "";
        root.informationPending = false;
        root.discardPending = false;
        root.removePending = false;
        cardMenu.close();
    }
    // Later, not inside the change: closing writes what the binding reads. Until then the items are already off.
    onMenuCardCurrentChanged: {
        if (!menuCardCurrent && cardMenu.targetValid)
            Qt.callLater(root.closeStaleCardMenu);
    }
    onAttentionShownChanged: {
        if (!attentionShown)
            attentionMenu.close();
    }

    // Not a child of the layout: it draws nothing.
    readonly property DownloadSelection selection: DownloadSelection {
        model: root.panel.filteredJobsModel
        songsMarkable: root.songActionsAvailable
        // Nothing left to choose.
        onMarkableChanged: {
            if (markable.length === 0)
                root.endSelection();
        }
    }
    // What the selection can do with the songs of the marked downloads.
    readonly property bool songEditAvailable: root.panel.songEdit !== null && root.panel.downloads !== null && typeof root.panel.downloads.songJobs === "function"
    readonly property bool playlistAddAvailable: root.panel.playlists !== null && root.panel.downloads !== null && typeof root.panel.downloads.addToPlaylist === "function" && typeof root.panel.downloads.songJobs === "function"
    readonly property bool songActionsAvailable: songEditAvailable || playlistAddAvailable
    function editMarked() {
        root.panel.songEdit.editMany([], root.panel.downloads.songJobs(root.selection.songMarked));
    }
    function addMarkedToPlaylist(playlistId, name) {
        const jobs = root.panel.downloads.songJobs(root.selection.songMarked);
        const added = jobs.length > 0 && root.panel.downloads.addToPlaylist(jobs, playlistId) === true;
        selectionFeedback.problem = !added;
        selectionFeedback.text = added ? labels.addedToPlaylist(jobs.length, name) : labels.addToPlaylistFailed;
    }
    NavigationText {
        id: navigationLabels
    }
    DownloadText {
        id: labels
    }
    LibraryText {
        id: libraryLabels
    }
    SongEditText {
        id: songEditText
    }
    // A popup of another page that ends its closing gives the focus back to where it was before it
    // opened, even on a page hidden by now; the open page takes it back.
    Connections {
        target: root.Window.window
        function onActiveFocusItemChanged() {
            const item = root.Window.window.activeFocusItem;
            if (root.panel.opened && item && !item.visible)
                Qt.callLater(root.reclaimFocus);
        }
    }
    // The notice's action under the focus leaves with its capability, or the notice with the last one. Qt keeps
    // the focus on the hidden button, so the first stop of the page takes it, once the change is done.
    Connections {
        target: attentionNotice.primaryButton
        function onVisibleChanged() {
            root.leaveGoneNoticeAction(attentionNotice.primaryButton);
        }
        // Off under the focus (the search runs): Qt lets the focus fall to the page's frame, not to a stop.
        function onActiveFocusChanged() {
            if (!attentionNotice.primaryButton.activeFocus && !attentionNotice.primaryButton.enabled)
                Qt.callLater(root.keepFocusInPage);
        }
    }
    Connections {
        target: attentionNotice.moreButton
        function onVisibleChanged() {
            root.leaveGoneNoticeAction(attentionNotice.moreButton);
        }
    }
    Connections {
        target: root.panel
        function onAboutToHide() {
            root.exitPending = false;
            root.lyricsPending = false;
            attentionMenu.close();
            root.closeCardMenu();
            root.selection.end();
            if (root.panel.removalAvailable)
                root.panel.downloads.dismissRemovalText();
        }
    }

    PageHeader {
        Layout.fillWidth: true
        Layout.topMargin: root.ringBleed
        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        contract: root.panel.contract
        eyebrow: navigationLabels.activityEyebrow
        title: navigationLabels.activity
        description: navigationLabels.activityDescription
        titleOnly: root.panel.compact

        AuroraButton {
            id: openFolderButton

            KeyNavigation.backtab: root.panel.focusRelayBefore
            contract: root.panel.contract
            controlId: "downloads-open-folder"
            kind: AuroraButton.Tonal
            iconName: "folder-open"
            enabled: root.panel.openFolderAvailable && !root.panel.directoryActionPending
            text: labels.openFolder
            visible: root.panel.openFolderAvailable

            onClicked: {
                if (root.panel.opened && openFolderButton.enabled)
                    root.panel.downloads.openDownloadDirectory();
            }
            // The binding turns the action off inside the call, and Qt lets the focus go to the page's frame
            // before enabled changes: the next stop of the initial order takes it, once the change is done.
            onActiveFocusChanged: {
                if (!activeFocus && !enabled)
                    Qt.callLater(root.keepFocusInPage);
            }
        }
    }
    Text {
        Accessible.name: text
        Accessible.role: Accessible.StaticText
        Layout.fillWidth: true
        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        color: root.panel.contract.textSecondaryColor
        font.family: root.panel.contract.bodyFontFamily
        font.pixelSize: root.panel.contract.typeCaption
        objectName: "downloads-status"
        text: root.statusText
        textFormat: Text.PlainText
        // The notice shows the same status as its title; the line would repeat it.
        visible: text.length > 0 && !(root.attentionShown && !root.lyricsFirst)
        wrapMode: Text.Wrap
    }
    Text {
        Accessible.name: text
        Accessible.role: Accessible.StaticText
        Layout.fillWidth: true
        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        color: root.panel.contract.textSecondaryColor
        font.family: root.panel.contract.bodyFontFamily
        font.pixelSize: root.panel.contract.typeCaption
        objectName: "downloads-capacity"
        text: root.panel.downloads !== null && typeof root.panel.downloads.historyCapacityText !== "undefined" ? root.panel.downloads.historyCapacityText : ""
        textFormat: Text.PlainText
        visible: text.length > 0
        wrapMode: Text.Wrap
    }
    AuroraFeedback {
        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        objectName: "downloads-folder-feedback"
        contract: root.panel.contract
        // The binding says whether the message reports a failure; the success message gets the success tone.
        tone: root.panel.downloads !== null && root.panel.downloads.downloadDirectoryProblem === true ? AuroraFeedback.Error : AuroraFeedback.Success
        maximumWidth: root.width - 2 * root.ringBleed
        text: root.panel.openFolderAvailable && typeof root.panel.downloads.downloadDirectoryStatus === "string" ? root.panel.downloads.downloadDirectoryStatus : ""
    }
    AuroraFeedback {
        id: removalFeedback

        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        objectName: "downloads-removal-feedback"
        contract: root.panel.contract
        tone: root.panel.removalAvailable && root.panel.downloads.removalProblem === true ? AuroraFeedback.Error : AuroraFeedback.Success
        maximumWidth: root.width - 2 * root.ringBleed
        text: root.panel.removalAvailable ? root.panel.downloads.removalText : ""

        function announceResult() {
            if (root.panel.opened && text.length > 0)
                removalFeedback.Accessible.announce(text, Accessible.Polite);
        }
        onTextChanged: Qt.callLater(announceResult)
    }
    AuroraNotice {
        id: attentionNotice

        Layout.fillWidth: true
        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        contract: root.panel.contract
        controlId: "downloads-attention"
        visible: root.attentionShown
        tone: {
            if (root.lyricsFirst)
                return AuroraNotice.Info;
            if (root.attention !== DownloadsAuroraContent.Attention.None || root.panel.closeWithoutSaveAvailable)
                return AuroraNotice.Error;
            return AuroraNotice.Warning;
        }
        iconName: tone === AuroraNotice.Info ? "lyrics" : (tone === AuroraNotice.Error ? "warning-circle" : "warning")
        title: root.lyricsFirst ? labels.lyricsToReview(1) : root.statusText
        text: root.lyricsFirst ? root.panel.lyricsBackend.title : root.panel.warning
        maximumTextLines: root.panel.compact ? 2 : 0
        primaryActionText: root.attentionActionText(root.attention)
        primaryButton.enabled: !(root.lyricsFirst && root.lyricsBusy)
        primaryButton.Accessible.name: root.lyricsFirst && !root.lyricsBusy ? labels.reviewLyricsName : attentionNotice.primaryActionText
        primaryButton.KeyNavigation.backtab: root.backtabFrom(attentionNotice.primaryButton)
        moreButton.KeyNavigation.backtab: root.backtabFrom(attentionNotice.moreButton)
        moreShown: root.attentionMenuShown

        onPrimaryTriggered: root.runAttention(root.attention, attentionNotice.primaryButton)
        onMoreRequested: opener => {
            root.attentionOpener = opener;
            attentionMenu.openFrom(opener, opener, opener.width - attentionMenu.implicitWidth, opener.height, attentionNotice.moreByKeyboard);
        }
    }
    Flow {
        objectName: "downloads-toolbar"
        Layout.fillWidth: true
        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        spacing: 8
        visible: root.panel.downloads !== null && !root.selection.active

        AuroraSegmented {
            id: filters

            contract: root.panel.contract
            controlId: "downloads-filters"
            label: labels.filterChoice
            options: [labels.filterAll, labels.filterErrors, labels.filterCompleted, labels.filterQueued, labels.filterActive]
            visible: root.panel.downloads !== null
            backtabItem: root.backtabFrom(root.filterStop())

            onActivated: index => root.panel.jobFilter = index
        }
        Binding {
            target: filters
            property: "currentIndex"
            value: root.panel.jobFilter
        }
        AuroraButton {
            id: selectButton

            contract: root.panel.contract
            controlId: "downloads-select"
            kind: AuroraButton.Quiet
            compact: true
            text: labels.select
            visible: (root.panel.removalAvailable && root.selection.removable.length > 0) || (root.selection.songsMarkable && root.selection.songs.length > 0)

            onClicked: root.beginSelection()
        }
        AuroraButton {
            id: archiveButton

            contract: root.panel.contract
            controlId: "downloads-archive"
            kind: AuroraButton.Quiet
            compact: true
            iconName: "check"
            enabled: visible
            text: root.panel.archiveRetryAvailable ? labels.retryArchive : labels.archive
            visible: root.panel.archiveAvailable || root.panel.archiveRetryAvailable

            onClicked: {
                if (root.panel.archiveRetryAvailable) {
                    if (root.panel.downloads.retryArchive() === true && !archiveButton.activeFocus)
                        root.focusInitial();
                } else {
                    root.panel.requestArchiveConsent();
                }
            }
        }
    }

    // The selection takes the place of the toolbar.
    Flow {
        objectName: "downloads-selection"
        Layout.fillWidth: true
        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        spacing: 8
        visible: root.selection.active

        Text {
            objectName: "downloads-selection-count"
            height: markAllButton.height
            rightPadding: 8
            verticalAlignment: Text.AlignVCenter
            text: labels.selectedCount(root.selection.marked.length)
            textFormat: Text.PlainText
            color: root.panel.contract.textPrimaryColor
            font.family: root.panel.contract.bodyFontFamily
            font.pixelSize: root.panel.contract.typeBody
            Accessible.role: Accessible.StaticText
            Accessible.name: text
        }
        AuroraButton {
            id: markAllButton

            KeyNavigation.backtab: root.backtabFrom(markAllButton)
            contract: root.panel.contract
            controlId: "downloads-selection-all"
            kind: AuroraButton.Quiet
            compact: true
            text: labels.selectAll

            onClicked: root.selection.markAll()
        }
        AuroraButton {
            id: editMarkedButton

            contract: root.panel.contract
            controlId: "downloads-selection-edit"
            kind: AuroraButton.Quiet
            compact: true
            iconName: "pencil"
            visible: root.songEditAvailable
            enabled: visible && root.selection.songMarked.length > 0
            text: songEditText.action

            onClicked: root.editMarked()
        }
        AuroraButton {
            id: playlistMarkedButton

            contract: root.panel.contract
            controlId: "downloads-selection-playlist"
            kind: AuroraButton.Quiet
            compact: true
            iconName: "plus"
            visible: root.playlistAddAvailable
            enabled: visible && root.selection.songMarked.length > 0
            text: libraryLabels.addToPlaylistAction

            onClicked: {
                selectionPlaylistMenu.parent = playlistMarkedButton;
                selectionPlaylistMenu.y = playlistMarkedButton.height;
                selectionPlaylistMenu.open();
            }
        }
        AuroraButton {
            id: removeMarkedButton

            contract: root.panel.contract
            controlId: "downloads-selection-remove"
            kind: AuroraButton.Tonal
            compact: true
            iconName: "trash"
            visible: root.panel.removalAvailable
            enabled: root.selection.removableMarked.length > 0 && root.panel.removalReady
            text: labels.removeMarked

            onClicked: root.panel.requestRemoval(root.selection.removableMarked, removeMarkedButton)
            onActiveFocusChanged: {
                if (!activeFocus && !enabled)
                    Qt.callLater(root.keepFocusInPage);
            }
        }
        AuroraButton {
            id: cancelSelectionButton

            contract: root.panel.contract
            controlId: "downloads-selection-cancel"
            kind: AuroraButton.Quiet
            compact: true
            text: labels.cancel

            onClicked: root.endSelection()
        }

        TrackPlaylistMenu {
            id: selectionPlaylistMenu
            objectName: "downloads-selection-playlists"
            contract: root.panel.contract
            controlId: "downloads-selection"
            newShown: false
            playlists: root.panel.playlists !== null && root.panel.playlists.ready ? root.panel.playlists.playlists : []
            onPlaylistChosen: (id, name) => root.addMarkedToPlaylist(id, name)
        }
    }
    // What the last action on the songs of the selection did.
    AuroraFeedback {
        id: selectionFeedback

        property bool problem: false

        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        objectName: "downloads-selection-feedback"
        contract: root.panel.contract
        tone: problem ? AuroraFeedback.Error : AuroraFeedback.Success
        maximumWidth: root.width - 2 * root.ringBleed
        visible: root.selection.active && text.length > 0
        onTextChanged: {
            if (root.panel.opened && text.length > 0)
                selectionFeedback.Accessible.announce(text, Accessible.Polite);
        }
    }

    ListView {
        id: jobsListView

        readonly property bool navigationFocused: activeFocus && (Window.activeFocusItem === jobsListView || (currentItem !== null && Window.activeFocusItem === currentItem))
        // Shift+Tab leaves the list for the last stop above it. Keys, not KeyNavigation: KeyNavigation would
        // also give that stop a Tab back to the list, and the stops of the pieces keep their own order.
        readonly property Item backtabItem: root.lastTopControl()
        // The page reveals the current card, not the whole list, when the list takes the focus.
        readonly property Item revealItem: currentItem !== null ? currentItem : jobsListView
        // Room under the top of the page, and the least the list needs: one card (its ring is inside), or the empty state.
        readonly property real room: root.panel.height - 2 * root.panel.padding - y
        readonly property real minimum: count > 0 && currentItem !== null ? currentItem.height : emptyState.implicitHeight
        // One scroll only: the list scrolls when a card fits under the top of the page; otherwise the page scrolls
        // and the list shows every card.
        readonly property bool scrollsItself: room >= minimum

        Accessible.focusable: true
        Accessible.focused: navigationFocused && currentItem === null
        Accessible.name: navigationLabels.activity
        Accessible.description: root.emptyListDescription()
        Accessible.role: Accessible.List
        Layout.fillHeight: true
        Layout.fillWidth: true
        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        Layout.minimumHeight: scrollsItself ? minimum : Math.max(contentHeight, minimum)
        Layout.preferredHeight: Layout.minimumHeight
        activeFocusOnTab: true
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 0
        clip: true
        interactive: scrollsItself
        keyNavigationEnabled: false
        // The first download of a focused empty list becomes its current card, as the first key would.
        onCountChanged: {
            if (activeFocus && count > 0 && currentIndex < 0)
                currentIndex = 0;
        }
        model: root.panel.downloads !== null && !!root.panel.downloads.jobsModel ? root.panel.filteredJobsModel : null
        objectName: "downloads-list"
        spacing: 8

        ScrollBar.vertical: AccessibleScrollBar {
            contract: root.panel.contract
        }
        delegate: DownloadCard {
            id: card

            width: jobsListView.width
            contract: root.panel.contract
            downloads: root.panel.downloads
            library: root.panel.library
            pageOpened: root.panel.opened
            cursorFocused: jobsListView.navigationFocused && ListView.isCurrentItem
            actionsInTab: ListView.isCurrentItem
            tabExit: root.panel.focusRelayAfter
            selecting: root.selection.active
            canMark: root.selection.markable.includes(card.jobId)
            marked: root.selection.marked.includes(card.jobId)

            onClicked: {
                root.moveCursor(card.index);
                card.forceActiveFocus(Qt.MouseFocusReason);
                root.toggleMark(card);
            }
            onPrimaryTriggered: opener => root.runPrimary(card, opener)
            onMoreRequested: opener => root.openCardMenu(card, card.index, card.moreByKeyboard)
            onContextMenuRequested: opener => {
                card.forceActiveFocus(Qt.MouseFocusReason);
                root.openCardMenu(card, card.index, false);
            }
        }

        Keys.onPressed: event => {
            // A card's Shift+Tab reaches the list too: both leave for the stop above.
            if (event.key === Qt.Key_Backtab) {
                root.lastTopControl().forceActiveFocus(Qt.BacktabFocusReason);
                event.accepted = true;
                return;
            }
            // Tab goes to the current card's action. Keys, not KeyNavigation: KeyNavigation would also make the list
            // the Shift+Tab of that action, over the card the action names.
            if (event.key === Qt.Key_Tab) {
                root.firstCardControl().forceActiveFocus(Qt.TabFocusReason);
                event.accepted = true;
                return;
            }
            if (navigationFocused && root.removalKey(event)) {
                event.accepted = true;
                return;
            }
            // The player's keys stay out of the page, wherever the focus is in the list.
            if (event.key === Qt.Key_Space || event.key === Qt.Key_M || event.key === Qt.Key_F1 || event.key === Qt.Key_F2) {
                event.accepted = true;
                return;
            }
            if (!navigationFocused || count === 0)
                return;
            if (event.key === Qt.Key_F10 && event.modifiers === Qt.ShiftModifier) {
                root.openCardMenu(currentItem, currentIndex, true);
                event.accepted = true;
                return;
            }
            if (event.modifiers !== Qt.NoModifier && event.modifiers !== Qt.KeypadModifier)
                return;
            switch (event.key) {
            case Qt.Key_Up:
                root.moveCursor(currentIndex - 1);
                break;
            case Qt.Key_Down:
                root.moveCursor(currentIndex + 1);
                break;
            case Qt.Key_Home:
                root.moveCursor(0);
                break;
            case Qt.Key_End:
                root.moveCursor(count - 1);
                break;
            case Qt.Key_PageUp:
                root.moveCursor(root.pageTarget(-1));
                break;
            case Qt.Key_PageDown:
                root.moveCursor(root.pageTarget(1));
                break;
            case Qt.Key_Menu:
                root.openCardMenu(currentItem, currentIndex, true);
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
                // Enter does nothing, so no download is cancelled by mistake.
                break;
            default:
                return;
            }
            event.accepted = true;
        }

        // The empty list is still a stop: its ring, as the cards wear it, on the list itself and inside its clip.
        AuroraFocusRing {
            parent: jobsListView
            target: jobsListView
            contract: root.panel.contract
            inside: true
            targetRadius: 12
            shown: jobsListView.navigationFocused && jobsListView.currentItem === null
        }
        AuroraEmptyState {
            id: emptyState

            // On the list itself, not on its content, so it stays centered in the visible area.
            parent: jobsListView
            anchors.centerIn: parent
            width: parent.width - 32
            contract: root.panel.contract
            controlId: "downloads-empty"
            iconName: "activity"
            title: root.panel.emptyText()
            visible: jobsListView.count === 0
        }
    }

    // Popups are not laid out; the host keeps them out of the layout.
    Item {
        Layout.preferredHeight: 0
        Layout.preferredWidth: 0
        visible: false

        DownloadInformationDialog {
            id: informationDialog

            // Where the focus goes back to: the ⋯ of the card, or the card, that opened the menu.
            property Item opener: null

            contract: root.panel.contract
            text: root.panel.informationText
            copyState: root.panel.copyState

            onCopyRequested: root.panel.copyInformation()
            onClosed: {
                root.panel.invalidateInformation();
                root.restoreFocus(informationDialog, informationDialog.opener, root.focusList);
            }
        }
        AuroraConfirmDialog {
            id: archiveConfirmation

            property Item opener: null

            contract: root.panel.contract
            controlId: "downloads-archive-confirmation"
            question: labels.archiveTitle
            consequence: labels.archiveAdvice
            confirmText: labels.confirmArchive
            confirmEnabled: root.panel.archiveConsentCurrent

            onConfirmed: root.panel.confirmArchiveConsent()
            onClosed: {
                root.panel.invalidateArchiveConsent();
                root.restoreFocus(archiveConfirmation, archiveConfirmation.opener, root.focusInitial);
            }
        }
        AuroraConfirmDialog {
            id: removalConfirmation

            property Item opener: null
            // The choice as the text tells it: the checkbox, when hidden, deletes nothing.
            readonly property bool deletesFiles: root.panel.removalFiles > 0 && deleteFilesBox.checked
            readonly property string warning: labels.removeWarning(root.panel.removalFiles, root.panel.removalKept.length > 0)

            objectName: "downloads-remove-confirmation"
            contract: root.panel.contract
            controlId: "downloads-remove"
            question: labels.removeTitle(root.panel.removalJobIds.length)
            consequence: deletesFiles ? labels.removeRestoreAdvice : labels.removeKeepsFiles(root.panel.removalFiles, root.panel.removalKept.length > 0)
            confirmText: deletesFiles ? labels.confirmRemoveFiles : labels.confirmRemove
            destructive: deletesFiles
            confirmEnabled: root.panel.removalReady && root.panel.removalOwner === root.panel.downloads

            onAboutToShow: deleteFilesBox.checked = false
            onConfirmed: {
                if (root.panel.confirmRemoval(removalConfirmation.deletesFiles)) {
                    removalConfirmation.opener = null;
                    root.selection.end();
                }
            }
            onClosed: {
                root.panel.invalidateRemoval();
                root.restoreFocus(removalConfirmation, removalConfirmation.opener, root.focusList);
            }

            AuroraCheckBox {
                id: deleteFilesBox

                width: parent ? parent.width : implicitWidth
                contract: root.panel.contract
                controlId: "downloads-remove-files"
                text: labels.deleteFiles(root.panel.removalFiles)
                visible: root.panel.removalFiles > 0
                Accessible.description: removalConfirmation.deletesFiles ? removalConfirmation.warning : ""
            }
            AuroraFeedback {
                objectName: "downloads-remove-warning"
                contract: root.panel.contract
                tone: AuroraFeedback.Warning
                maximumWidth: parent ? parent.width : -1
                text: removalConfirmation.deletesFiles ? removalConfirmation.warning : ""
            }
        }
        AuroraConfirmDialog {
            id: importConfirmation

            property Item opener: null

            objectName: "download-import-confirmation"
            contract: root.panel.contract
            controlId: "download-import"
            question: labels.importRecoveredTitle
            consequence: labels.importRecoveredAdvice
            confirmText: labels.importRecovered
            confirmEnabled: root.panel.importConsentCurrent

            onConfirmed: root.panel.confirmImportConsent()
            onClosed: {
                root.panel.invalidateImportConsent();
                root.restoreFocus(importConfirmation, importConfirmation.opener, root.focusList);
            }
        }
        AuroraConfirmDialog {
            id: discardConfirmation

            property Item opener: null

            objectName: "downloads-discard-confirmation"
            contract: root.panel.contract
            controlId: "download-discard"
            question: labels.discardTitle
            consequence: root.panel.discardConsentWithoutFiles ? labels.discardWithoutFilesAdvice : labels.discardPartialsAdvice
            confirmText: labels.confirmDiscard
            destructive: true
            confirmEnabled: root.panel.discardConsentCurrent

            onConfirmed: root.panel.confirmDiscardConsent()
            onClosed: {
                root.panel.invalidateDiscardConsent();
                root.restoreFocus(discardConfirmation, discardConfirmation.opener, root.focusList);
            }
        }
        AuroraConfirmDialog {
            id: exitConfirmation

            property Item opener: null

            contract: root.panel.contract
            controlId: "downloads-exit-confirmation"
            question: labels.closeWithoutSaveTitle
            consequence: labels.closeWithoutSaveAdvice
            cancelText: labels.keepOpen
            confirmText: labels.closeWithoutSaveAction
            destructive: true
            confirmEnabled: root.panel.closeWithoutSaveAvailable && root.panel.closeConsentOwner === root.panel.downloads && root.panel.closeConsentWarning === root.panel.warning

            onConfirmed: root.panel.confirmCloseWithoutSave()
            onClosed: {
                root.panel.closeConsentOwner = null;
                root.panel.closeConsentWarning = "";
                root.restoreFocus(exitConfirmation, exitConfirmation.opener, root.focusInitial);
            }
        }
        DownloadMenu {
            id: cardMenu

            contract: root.panel.contract
            controlId: "download"
            title: root.menuCard?.title ?? ""
            identityCurrent: root.menuCardCurrent
            informationAvailable: root.panel.downloads !== null && typeof root.panel.downloads.downloadInformation === "function"
            songEdit: root.panel.songEdit
            editShown: root.menuCard !== null && root.menuCard.canEditSong
            reviewShown: root.menuCard !== null && root.menuCard.reviewApplies && root.menuCard.primaryKind !== DownloadCard.PrimaryKind.Review
            reviewText: root.menuCard?.reviewActionText ?? ""
            reviewEnabled: root.menuCard !== null && root.menuCard.canReviewFiles && !root.menuCard.reviewBusy
            reviewBusy: root.menuCard !== null && root.menuCard.reviewBusy
            canValidateMedia: root.menuCard !== null && root.menuCard.canValidateMedia
            validationBusy: root.menuCard !== null && root.menuCard.validationBusy
            canReleaseValidation: root.menuCard !== null && root.menuCard.canReleaseValidation
            releaseText: root.menuCard !== null && root.menuCard.validationBusy ? labels.cancelValidation : labels.releaseValidation
            removeShown: root.panel.removalAvailable && root.menuCard !== null && root.menuCard.canRemove
            removeEnabled: root.panel.removalReady
            canDiscardPartials: root.menuCard !== null && root.menuCard.canDiscardPartials

            // Information and the end of the recovery open a dialog: they wait for the menu's closed.
            onInformationRequested: {
                if (root.menuCardCurrent && root.panel.rowActionAllowed(root.menuCard))
                    root.informationPending = true;
            }
            onDiscardRequested: {
                if (root.menuCardCurrent && root.panel.rowActionAllowed(root.menuCard))
                    root.discardPending = true;
            }
            onRemoveRequested: {
                if (root.menuCardCurrent && root.panel.rowActionAllowed(root.menuCard))
                    root.removePending = true;
            }
            onReviewRequested: {
                const card = root.menuCard;
                if (root.menuCardCurrent && root.panel.rowActionAllowed(card) && card.canReviewFiles && !card.reviewBusy)
                    root.panel.downloads.reviewFiles(card.jobId);
            }
            onValidateRequested: {
                const card = root.menuCard;
                if (root.menuCardCurrent && root.panel.rowActionAllowed(card) && card.canValidateMedia && !card.validationBusy)
                    root.panel.downloads.validateMedia(card.validationJobId);
            }
            onReleaseRequested: {
                const card = root.menuCard;
                if (root.menuCardCurrent && root.panel.rowActionAllowed(card) && card.canReleaseValidation)
                    root.panel.downloads.releaseValidation(card.validationJobId);
            }
            onClosed: {
                const card = root.menuCard;
                const opener = cardMenu.focusTarget;
                const information = root.informationPending && root.menuCardCurrent;
                const discard = root.discardPending && root.menuCardCurrent && card.canDiscardPartials && !card.reviewBusy;
                const remove = root.removePending && root.menuCardCurrent && card.canRemove;
                root.closeCardMenu();
                if (information)
                    root.panel.showInformation(card, opener);
                else if (discard)
                    root.panel.requestDiscardConsent(card.jobId, opener);
                else if (remove)
                    root.panel.requestRemoval([card.jobId], opener);
            }
        }
        AuroraMenu {
            id: attentionMenu

            objectName: "downloads-attention-menu"
            contract: root.panel.contract

            onClosed: {
                if (root.exitPending) {
                    root.exitPending = false;
                    root.panel.requestCloseWithoutSave();
                }
                if (root.lyricsPending) {
                    root.lyricsPending = false;
                    root.runAttention(DownloadsAuroraContent.Attention.Lyrics, root.attentionOpener);
                }
            }

            AuroraMenuItem {
                contract: root.panel.contract
                controlId: "downloads-attention-menu-retry-final-save"
                iconName: "retry"
                text: labels.retryFinalSave
                visible: root.menuFinalSave
                enabled: root.menuFinalSave
                height: visible ? implicitHeight : 0
                onTriggered: {
                    if (enabled)
                        root.runAttention(DownloadsAuroraContent.Attention.FinalSave, root.attentionOpener);
                }
            }
            AuroraMenuItem {
                contract: root.panel.contract
                controlId: "downloads-attention-menu-retry-startup"
                iconName: "retry"
                text: labels.retryStartup
                visible: root.menuStartup
                enabled: root.menuStartup
                height: visible ? implicitHeight : 0
                onTriggered: {
                    if (enabled)
                        root.runAttention(DownloadsAuroraContent.Attention.Startup, root.attentionOpener);
                }
            }
            AuroraMenuItem {
                contract: root.panel.contract
                controlId: "downloads-attention-menu-recover-history"
                iconName: "retry"
                text: labels.recoverHistory
                visible: root.menuHistory
                enabled: root.menuHistory
                height: visible ? implicitHeight : 0
                onTriggered: {
                    if (enabled)
                        root.runAttention(DownloadsAuroraContent.Attention.History, root.attentionOpener);
                }
            }
            AuroraMenuItem {
                contract: root.panel.contract
                controlId: "downloads-attention-menu-retry-admission"
                iconName: "retry"
                text: labels.retryAdmission
                visible: root.menuAdmission
                enabled: root.menuAdmission
                height: visible ? implicitHeight : 0
                onTriggered: {
                    if (enabled)
                        root.runAttention(DownloadsAuroraContent.Attention.Admission, root.attentionOpener);
                }
            }
            AuroraMenuItem {
                contract: root.panel.contract
                controlId: "downloads-attention-menu-review-lyrics"
                iconName: "lyrics"
                text: root.lyricsBusy ? labels.lyricsBusy : labels.reviewLyrics
                visible: root.menuLyrics
                enabled: root.menuLyrics && !root.lyricsBusy
                height: visible ? implicitHeight : 0
                // The lyrics dialog opens once the menu has closed.
                onTriggered: {
                    if (enabled)
                        root.lyricsPending = true;
                }
            }
            AuroraMenuSeparator {
                contract: root.panel.contract
                visible: root.panel.closeWithoutSaveAvailable && (root.menuFinalSave || root.menuStartup || root.menuHistory || root.menuAdmission || root.menuLyrics)
                height: visible ? implicitHeight : 0
            }
            AuroraMenuItem {
                contract: root.panel.contract
                controlId: "downloads-attention-menu-exit"
                iconName: "close"
                danger: true
                text: labels.closeWithoutSave
                visible: root.panel.closeWithoutSaveAvailable
                enabled: root.panel.closeWithoutSaveAvailable
                height: visible ? implicitHeight : 0
                // The consent dialog opens once the menu has closed.
                onTriggered: {
                    if (enabled)
                        root.exitPending = true;
                }
            }
        }
    }
}
