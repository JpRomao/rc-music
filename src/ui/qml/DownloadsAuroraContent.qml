pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// The Aurora Atividade page: editorial header with the folder action, one attention notice,
// the filters with the archive action, and the list. DownloadsPanel keeps the state and the
// rules; this item draws them and answers the calls the panel makes (dialogOpen, openDialog
// and kin). The rows and the dialogs are still the fixture's until their Aurora versions land.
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

    readonly property bool blockingUiOpen: attentionMenu.visible || cardMenu.visible || informationDialog.visible || archiveConfirmation.visible || discardConfirmation.visible || importConfirmation.visible || exitConfirmation.visible
    readonly property var jobsList: jobsListView
    required property var panel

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
    // The opener is kept by the panel, which restores the focus when the dialog closes.
    function openDialog(kind, opener) {
        const dialog = dialogFor(kind);
        if (dialog !== null)
            dialog.open();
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
        return attention.moreButton;
    }
    function focusAttentionMore(): bool {
        const more = attentionMore();
        if (!root.usable(more))
            return false;
        more.forceActiveFocus(Qt.TabFocusReason);
        return true;
    }
    function filterStop() {
        return filters.visible ? descendant(filters, filters.controlId + "-" + filters.currentIndex) : null;
    }
    // The first usable stop of the page: the folder action, the notice's action, the chosen filter.
    function focusInitial() {
        const target = [openFolderButton, attention.primaryButton, filterStop()].find(item => root.usable(item));
        (target || jobsListView).forceActiveFocus(Qt.TabFocusReason);
    }
    function focusAttention(): bool {
        const target = [attention.primaryButton, attentionMore()].find(item => root.usable(item));
        if (!target)
            return false;
        target.forceActiveFocus(Qt.TabFocusReason);
        return true;
    }
    // Tab from the list: the action of the current card, else its ⋯.
    function firstCardControl() {
        const card = jobsListView.currentItem as DownloadCard;
        if (!card)
            return root.panel.focusRelayAfter;
        return root.usable(card.primaryControl) ? card.primaryControl : card.moreControl;
    }
    // The stop right before the list; the bindings read what decides it, so they follow it.
    function lastTopControl() {
        const chosen = filters.visible && filters.currentIndex >= 0 ? filterStop() : null;
        const stops = [openFolderButton, attention.primaryButton, attention.moreShown ? attentionMore() : null, chosen, archiveButton].filter(item => root.usable(item));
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
    function cardsPerScreen(): int {
        const card = jobsListView.currentItem;
        const screen = Math.min(jobsListView.height, root.panel.height - 2 * root.panel.padding);
        return card ? Math.max(1, Math.floor(screen / (card.height + jobsListView.spacing))) : 1;
    }
    // Read with the empty list, which stays a stop: what the filter shows nothing of.
    function emptyListDescription(): string {
        if (jobsListView.count > 0)
            return "";
        return root.panel.emptyText();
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
        if (!card || index < 0 || jobsListView.itemAtIndex(index) !== card || !root.panel.rowActionAllowed(card))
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

    NavigationText {
        id: navigationLabels
    }
    DownloadText {
        id: labels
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
    Connections {
        target: root.panel
        function onAboutToHide() {
            root.exitPending = false;
            root.lyricsPending = false;
            attentionMenu.close();
            root.closeCardMenu();
        }
    }

    PageHeader {
        Layout.fillWidth: true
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
            onEnabledChanged: {
                if (!enabled && activeFocus)
                    root.focusInitial();
            }
        }
    }
    Text {
        Accessible.name: text
        Accessible.role: Accessible.StaticText
        Layout.fillWidth: true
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
        objectName: "downloads-folder-feedback"
        contract: root.panel.contract
        // The binding says whether the message reports a failure; the success message gets the success tone.
        tone: root.panel.downloads !== null && root.panel.downloads.downloadDirectoryProblem === true ? AuroraFeedback.Error : AuroraFeedback.Success
        maximumWidth: root.width
        text: root.panel.openFolderAvailable && typeof root.panel.downloads.downloadDirectoryStatus === "string" ? root.panel.downloads.downloadDirectoryStatus : ""
    }
    AuroraNotice {
        id: attention

        Layout.fillWidth: true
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
        primaryButton.Accessible.name: root.lyricsFirst && !root.lyricsBusy ? labels.reviewLyricsName : attention.primaryActionText
        moreShown: root.attentionMenuShown

        onPrimaryTriggered: root.runAttention(root.attention, attention.primaryButton)
        onMoreRequested: opener => {
            root.attentionOpener = opener;
            attentionMenu.openFrom(opener, opener, opener.width - attentionMenu.implicitWidth, opener.height, attention.moreByKeyboard);
        }
    }
    Flow {
        objectName: "downloads-toolbar"
        Layout.fillWidth: true
        spacing: 8
        visible: root.panel.downloads !== null

        AuroraSegmented {
            id: filters

            contract: root.panel.contract
            controlId: "downloads-filters"
            label: labels.filterChoice
            options: [labels.filterAll, labels.filterErrors, labels.filterCompleted, labels.filterQueued, labels.filterActive]
            visible: root.panel.downloads !== null

            onActivated: index => root.panel.jobFilter = index
        }
        Binding {
            target: filters
            property: "currentIndex"
            value: root.panel.jobFilter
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
        Layout.minimumHeight: scrollsItself ? minimum : Math.max(contentHeight, minimum)
        Layout.preferredHeight: Layout.minimumHeight
        activeFocusOnTab: true
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 0
        clip: true
        interactive: scrollsItself
        keyNavigationEnabled: false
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

            onClicked: {
                root.moveCursor(card.index);
                card.forceActiveFocus(Qt.MouseFocusReason);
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
                root.moveCursor(currentIndex - root.cardsPerScreen());
                break;
            case Qt.Key_PageDown:
                root.moveCursor(currentIndex + root.cardsPerScreen());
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

        Popup {
            id: informationDialog
            closePolicy: Popup.CloseOnEscape
            dim: false
            focus: true
            modal: true
            objectName: "download-information-dialog"
            padding: root.panel.contract.spacingUnit * 3
            parent: root.panel.parent
            popupType: Popup.Item
            width: Math.min(root.panel.width, 600)
            height: Math.min(root.panel.height, 480)
            x: root.panel.x + (root.panel.width - width) / 2
            y: root.panel.y + (root.panel.height - height) / 2
            background: Rectangle {
                color: root.panel.contract.surfaceRaisedColor
                border.color: root.panel.contract.borderColor
                border.width: root.panel.contract.highContrast ? 2 : 1
                radius: root.panel.contract.radiusMedium
            }
            contentItem: ColumnLayout {
                Accessible.name: labels.information
                Accessible.role: Accessible.Dialog
                spacing: root.panel.contract.spacingUnit * 2
                ScrollView {
                    id: informationScroll
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    TextArea {
                        id: informationDetails
                        width: informationScroll.availableWidth
                        objectName: "download-information-text"
                        text: root.panel.informationText
                        textFormat: TextEdit.PlainText
                        readOnly: true
                        selectByMouse: true
                        activeFocusOnTab: true
                        wrapMode: TextEdit.Wrap
                        color: root.panel.contract.textPrimaryColor
                        selectionColor: root.panel.contract.accentColor
                        selectedTextColor: root.panel.contract.accentTextColor
                        Accessible.name: labels.information
                        KeyNavigation.tab: copyInformationButton
                        KeyNavigation.backtab: closeInformationButton
                        background: Rectangle {
                            color: root.panel.contract.surfaceColor
                            border.width: informationDetails.activeFocus ? 3 : 1
                            border.color: informationDetails.activeFocus ? root.panel.contract.focusColor : root.panel.contract.borderColor
                            radius: root.panel.contract.radiusSmall
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    objectName: "download-copy-feedback"
                    text: root.panel.copyFeedback
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: root.panel.contract.textPrimaryColor
                    Accessible.name: text
                    Accessible.role: Accessible.StaticText
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: root.panel.contract.spacingUnit
                    AccessibleTransportButton {
                        id: copyInformationButton
                        contract: root.panel.contract
                        objectName: "download-copy-information"
                        text: labels.copyInformation
                        KeyNavigation.tab: closeInformationButton
                        KeyNavigation.backtab: informationDetails
                        onClicked: root.panel.copyInformation()
                    }
                    AccessibleTransportButton {
                        id: closeInformationButton
                        contract: root.panel.contract
                        objectName: "download-information-close"
                        text: labels.closeInformation
                        KeyNavigation.tab: informationDetails
                        KeyNavigation.backtab: copyInformationButton
                        onClicked: root.panel.invalidateInformation()
                    }
                }
            }
            onOpened: informationDetails.forceActiveFocus(Qt.TabFocusReason)
            onClosed: {
                root.panel.invalidateInformation();
                const target = root.panel.informationRestoreFocusItem;
                root.panel.informationRestoreFocusItem = null;
                Qt.callLater(function () {
                    if (root.panel.opened && !informationDialog.visible) {
                        const destination = target && target.visible && target.enabled ? target : jobsListView;
                        destination.forceActiveFocus(Qt.TabFocusReason);
                    }
                });
            }
        }
        DownloadConfirmation {
            id: archiveConfirmation

            objectName: "downloads-archive-confirmation"
            contract: root.panel.contract
            host: root.panel
            title: labels.archive
            advice: labels.archiveAdvice
            cancelText: labels.cancel
            cancelObjectName: "downloads-cancel-archive"
            confirmText: labels.confirmArchive
            confirmObjectName: "downloads-confirm-archive"
            confirmEnabled: root.panel.archiveConsentCurrent

            onCancelRequested: root.panel.invalidateArchiveConsent()
            onConfirmRequested: root.panel.confirmArchiveConsent()
            onClosed: {
                root.panel.invalidateArchiveConsent();
                Qt.callLater(function () {
                    if (!root.panel.opened || archiveConfirmation.visible)
                        return;
                    if (root.usable(archiveButton))
                        archiveButton.forceActiveFocus(Qt.TabFocusReason);
                    else
                        root.focusInitial();
                });
            }
        }

        DownloadConfirmation {
            id: importConfirmation

            objectName: "download-import-confirmation"
            contract: root.panel.contract
            host: root.panel
            title: labels.importRecovered
            advice: labels.importRecoveredAdvice
            adviceObjectName: "download-import-advice"
            cancelText: labels.cancel
            cancelObjectName: "download-import-cancel"
            confirmText: labels.importRecovered
            confirmObjectName: "download-import-confirm"
            confirmEnabled: root.panel.importConsentCurrent

            onCancelRequested: root.panel.invalidateImportConsent()
            onConfirmRequested: root.panel.confirmImportConsent()
            onClosed: {
                root.panel.invalidateImportConsent();
                const target = root.panel.importRestoreFocusItem;
                root.panel.importRestoreFocusItem = null;
                Qt.callLater(function () {
                    if (root.panel.opened) {
                        const destination = target && target.visible && target.enabled ? target : jobsListView;
                        destination.forceActiveFocus(Qt.TabFocusReason);
                    }
                });
            }
        }

        DownloadConfirmation {
            id: discardConfirmation

            objectName: "downloads-discard-confirmation"
            contract: root.panel.contract
            host: root.panel
            title: labels.confirmDiscard
            advice: root.panel.discardConsentWithoutFiles ? labels.discardWithoutFilesAdvice : labels.discardPartialsAdvice
            adviceObjectName: "download-discard-advice"
            cancelText: labels.cancelDiscard
            cancelObjectName: "download-discard-cancel"
            confirmText: labels.confirmDiscard
            confirmObjectName: "download-discard-confirm"
            confirmEnabled: root.panel.discardConsentCurrent

            onCancelRequested: root.panel.invalidateDiscardConsent()
            onConfirmRequested: root.panel.confirmDiscardConsent()
            onClosed: {
                root.panel.invalidateDiscardConsent();
                const target = root.panel.discardRestoreFocusItem;
                root.panel.discardRestoreFocusItem = null;
                Qt.callLater(function () {
                    if (root.panel.opened) {
                        const destination = target && target.visible && target.enabled ? target : jobsListView;
                        destination.forceActiveFocus(Qt.TabFocusReason);
                    }
                });
            }
        }

        DownloadConfirmation {
            id: exitConfirmation

            objectName: "downloads-exit-confirmation"
            contract: root.panel.contract
            host: root.panel
            title: labels.closeWithoutSave
            advice: labels.closeWithoutSaveAdvice
            cancelText: labels.keepOpen
            cancelObjectName: "downloads-cancel-close-without-save"
            confirmText: labels.closeWithoutSave
            confirmObjectName: "downloads-confirm-close-without-save"
            confirmEnabled: root.panel.closeWithoutSaveAvailable && root.panel.closeConsentOwner === root.panel.downloads && root.panel.closeConsentWarning === root.panel.warning

            onCancelRequested: root.panel.invalidateCloseConsent()
            onConfirmRequested: root.panel.confirmCloseWithoutSave()
            onClosed: {
                root.panel.closeConsentOwner = null;
                root.panel.closeConsentWarning = "";
                // The consent came from the notice's ⋯; the focus goes back there.
                Qt.callLater(function () {
                    if (!root.panel.opened || exitConfirmation.visible)
                        return;
                    if (!root.focusAttentionMore())
                        root.focusInitial();
                });
            }
        }
        DownloadMenu {
            id: cardMenu

            contract: root.panel.contract
            controlId: "download"
            title: root.menuCard?.title ?? ""
            identityCurrent: root.menuCardCurrent
            informationAvailable: root.panel.downloads !== null && typeof root.panel.downloads.downloadInformation === "function"
            reviewShown: root.menuCard !== null && root.menuCard.reviewApplies && root.menuCard.primaryKind !== DownloadCard.PrimaryKind.Review
            reviewText: root.menuCard?.reviewActionText ?? ""
            reviewEnabled: root.menuCard !== null && root.menuCard.canReviewFiles && !root.menuCard.reviewBusy
            reviewBusy: root.menuCard !== null && root.menuCard.reviewBusy
            canValidateMedia: root.menuCard !== null && root.menuCard.canValidateMedia
            validationBusy: root.menuCard !== null && root.menuCard.validationBusy
            canReleaseValidation: root.menuCard !== null && root.menuCard.canReleaseValidation
            releaseText: root.menuCard !== null && root.menuCard.validationBusy ? labels.cancelValidation : labels.releaseValidation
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
                root.closeCardMenu();
                if (information)
                    root.panel.showInformation(card, opener);
                else if (discard)
                    root.panel.requestDiscardConsent(card.jobId, opener);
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
