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

    readonly property bool blockingUiOpen: attentionMenu.visible || informationDialog.visible || archiveConfirmation.visible || discardConfirmation.visible || importConfirmation.visible || exitConfirmation.visible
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
    function firstRowControl() {
        const controls = rowControls(jobsListView.currentItem);
        return controls.length > 0 ? controls[0] : root.panel.focusRelayAfter;
    }
    function rowControls(row) {
        if (!row)
            return [];
        return [row.cancelControl, row.retryControl, row.downloadRetryControl, row.reviewControl, row.discardControl, row.validateControl, row.importRecoveredControl, row.releaseValidationControl, row.informationControl].filter(function (item) {
            return item && item.visible && item.enabled;
        });
    }
    function nextRowControl(row, item, backwards) {
        const controls = rowControls(row);
        const index = controls.indexOf(item);
        if (backwards)
            return index > 0 ? controls[index - 1] : row;
        return index >= 0 && index + 1 < controls.length ? controls[index + 1] : root.panel.focusRelayAfter;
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
    function showRow(index) {
        jobsListView.currentIndex = index;
        jobsListView.positionViewAtIndex(index, ListView.Contain);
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

        Accessible.focusable: true
        Accessible.focused: navigationFocused && currentItem === null
        Accessible.name: labels.title
        Accessible.role: Accessible.List
        KeyNavigation.tab: root.firstRowControl()
        Layout.fillHeight: true
        Layout.fillWidth: true
        Layout.minimumHeight: root.panel.embedded ? 120 : 0
        activeFocusOnTab: true
        clip: true
        keyNavigationWraps: true
        model: root.panel.downloads !== null && !!root.panel.downloads.jobsModel ? root.panel.filteredJobsModel : null
        objectName: "downloads-list"
        spacing: root.panel.contract.spacingUnit * 2

        ScrollBar.vertical: ScrollBar {}
        delegate: Item {
            id: row

            required property bool canCancel
            required property bool canRetryImport
            required property bool canRetryDownload
            required property string retryDownloadReason
            required property var model
            readonly property string jobState: model.state
            required property bool canReviewFiles
            required property bool canDiscardPartials
            required property bool canValidateMedia
            required property bool canImportRecovered
            required property bool canReleaseValidation
            property alias cancelControl: cancelButton
            required property string errorText
            required property bool indeterminate
            required property int index
            required property string jobId
            required property real progressRatio
            property alias retryControl: retryButton
            property alias downloadRetryControl: downloadRetryButton
            property alias informationControl: informationButton
            property alias reviewControl: reviewButton
            property alias discardControl: discardButton
            property alias validateControl: validateButton
            property alias importRecoveredControl: importRecoveredButton
            property alias releaseValidationControl: releaseValidationButton
            required property bool reviewBusy
            required property string reviewText
            required property bool validationBusy
            required property string validationText
            required property string statusText
            required property string title
            readonly property bool cursorFocused: jobsListView.navigationFocused && ListView.isCurrentItem
            property var validationOwner: null
            property string validationJobId: ""

            Accessible.focusable: true
            Accessible.focused: cursorFocused
            Accessible.name: row.title
            Accessible.role: Accessible.ListItem
            KeyNavigation.tab: root.firstRowControl()

            function validationIdentityCurrent() {
                return root.panel.downloads !== null && validationOwner === root.panel.downloads && validationJobId.length > 0 && validationJobId === jobId;
            }

            Component.onCompleted: {
                validationOwner = root.panel.downloads;
                validationJobId = jobId;
            }

            height: rowLayout.implicitHeight + root.panel.contract.spacingUnit * 4
            width: jobsListView.width

            Rectangle {
                // Aurora: a list item on the canvas (focus ring only); legacy: a bordered card.
                objectName: "download-row-background"
                anchors.fill: parent
                border.color: row.cursorFocused ? root.panel.contract.focusColor : root.panel.contract.borderColor
                border.width: row.cursorFocused ? 3 : (root.panel.embedded ? 0 : 1)
                color: root.panel.embedded ? "transparent" : root.panel.contract.surfaceColor
                radius: root.panel.contract.radiusSmall
            }
            Rectangle {
                objectName: "download-row-divider"
                visible: root.panel.embedded
                anchors.top: parent.top
                width: parent.width
                height: 1
                color: root.panel.contract.highContrast ? root.panel.contract.borderColor : root.panel.contract.dividerColor
                Accessible.ignored: true
            }
            ColumnLayout {
                id: rowLayout

                anchors.left: parent.left
                anchors.margins: root.panel.contract.spacingUnit * 2
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: root.panel.contract.spacingUnit

                Text {
                    Accessible.name: text
                    Accessible.role: Accessible.StaticText
                    Layout.fillWidth: true
                    color: root.panel.contract.textPrimaryColor
                    font: root.panel.embedded ? Qt.font({
                        family: root.panel.contract.headingFontFamily,
                        pixelSize: root.panel.contract.typeSubtitle
                    }) : Qt.font({
                        bold: true
                    })
                    objectName: "download-title"
                    text: row.title
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                }
                Text {
                    Accessible.name: text
                    Accessible.role: Accessible.StaticText
                    Layout.fillWidth: true
                    color: root.panel.contract.textSecondaryColor
                    objectName: "download-status"
                    text: row.statusText
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                }
                Text {
                    // Where a finished MP3 went: ready, in the playback queue, in the library.
                    readonly property bool fileReady: row.jobState === "completed" || row.jobState === "imported" || row.jobState === "import_failed"
                    readonly property bool queued: row.jobState === "completed" || row.jobState === "imported"
                    readonly property bool inLibrary: root.panel.library !== null && root.panel.library.downloadJobs.indexOf(row.jobId) >= 0
                    Accessible.name: text
                    Accessible.role: Accessible.StaticText
                    Layout.fillWidth: true
                    visible: fileReady
                    color: root.panel.contract.textSecondaryColor
                    objectName: "download-destinations"
                    text: [labels.mp3Ready, queued ? labels.inQueue : "", inLibrary ? labels.inLibrary : (root.panel.library !== null ? labels.libraryPending : "")].filter(part => part.length > 0).join(" · ")
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                }
                ProgressBar {
                    id: progress

                    Accessible.description: row.statusText
                    Accessible.name: labels.progress
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.panel.embedded ? 4 : 12
                    from: 0
                    indeterminate: row.indeterminate
                    objectName: "download-progress"
                    to: 1
                    value: row.progressRatio

                    background: Rectangle {
                        // Aurora: thin track in the divider tone; legacy: bordered 12 px bar.
                        border.color: root.panel.contract.borderColor
                        border.width: root.panel.embedded && !root.panel.contract.highContrast ? 0 : 1
                        color: root.panel.embedded && !root.panel.contract.highContrast ? root.panel.contract.dividerColor : root.panel.contract.surfaceRaisedColor
                        implicitHeight: root.panel.embedded ? 4 : 12
                        radius: root.panel.embedded ? 2 : 3
                    }
                    contentItem: Item {
                        property real sweep: 0

                        clip: true

                        NumberAnimation on sweep {
                            duration: 1000
                            from: -progress.width / 3
                            loops: Animation.Infinite
                            running: progress.indeterminate && progress.visible && root.panel.visible && !root.panel.contract.highContrast && root.panel.contract.panelTransitionMs > 0
                            to: progress.width
                        }

                        Rectangle {
                            color: root.panel.contract.accentColor
                            height: parent.height
                            radius: root.panel.embedded ? 2 : 3
                            width: progress.indeterminate ? parent.width / 3 : parent.width * progress.visualPosition
                            x: progress.indeterminate ? parent.sweep : 0
                        }
                    }
                }
                Text {
                    Accessible.name: text
                    Accessible.role: Accessible.StaticText
                    Layout.fillWidth: true
                    color: root.panel.contract.highContrast ? root.panel.contract.textPrimaryColor : root.panel.contract.errorColor
                    objectName: "download-error"
                    text: row.errorText
                    textFormat: Text.PlainText
                    visible: text.length > 0
                    wrapMode: Text.Wrap
                }
                Text {
                    Accessible.name: text
                    Accessible.role: Accessible.StaticText
                    Layout.fillWidth: true
                    color: root.panel.contract.textSecondaryColor
                    objectName: "download-review-status"
                    text: row.reviewText
                    textFormat: Text.PlainText
                    visible: text.length > 0 && row.validationText.length === 0
                    wrapMode: Text.Wrap
                }
                Text {
                    Accessible.name: text
                    Accessible.role: Accessible.StaticText
                    Layout.fillWidth: true
                    color: root.panel.contract.textSecondaryColor
                    objectName: "download-validation-status"
                    text: row.validationText
                    textFormat: Text.PlainText
                    visible: text.length > 0
                    wrapMode: Text.Wrap
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: root.panel.contract.spacingUnit
                    visible: true

                    AccessibleTransportButton {
                        id: cancelButton

                        KeyNavigation.backtab: root.nextRowControl(row, cancelButton, true)
                        KeyNavigation.tab: root.nextRowControl(row, cancelButton, false)
                        contract: root.panel.contract
                        enabled: row.canCancel
                        objectName: "download-cancel"
                        text: labels.cancel
                        visible: row.canCancel

                        onActiveFocusChanged: {
                            if (activeFocus)
                                root.showRow(row.index);
                        }
                        onClicked: {
                            if (row.canCancel && root.panel.downloads !== null)
                                root.panel.downloads.jobsModel.cancel(row.jobId);
                        }
                    }
                    AccessibleTransportButton {
                        id: retryButton

                        KeyNavigation.backtab: root.nextRowControl(row, retryButton, true)
                        KeyNavigation.tab: root.nextRowControl(row, retryButton, false)
                        contract: root.panel.contract
                        enabled: row.canRetryImport
                        objectName: "download-retry-import"
                        text: labels.retryImport
                        visible: row.canRetryImport

                        onActiveFocusChanged: {
                            if (activeFocus)
                                root.showRow(row.index);
                        }
                        onClicked: {
                            if (row.canRetryImport && root.panel.downloads !== null)
                                root.panel.downloads.jobsModel.retryImport(row.jobId);
                        }
                    }
                    AccessibleTransportButton {
                        id: downloadRetryButton

                        KeyNavigation.backtab: root.nextRowControl(row, downloadRetryButton, true)
                        KeyNavigation.tab: root.nextRowControl(row, downloadRetryButton, false)
                        contract: root.panel.contract
                        enabled: row.canRetryDownload && root.panel.opened && row.validationIdentityCurrent()
                        objectName: "download-retry"
                        text: labels.retryDownload
                        visible: row.jobState === "failed"
                        onActiveFocusChanged: {
                            if (activeFocus)
                                root.showRow(row.index);
                        }
                        onClicked: {
                            if (row.canRetryDownload && root.panel.rowActionAllowed(row) && typeof root.panel.downloads.retryDownload === "function")
                                root.panel.downloads.retryDownload(row.jobId);
                        }
                    }
                    AccessibleTransportButton {
                        id: reviewButton

                        KeyNavigation.backtab: root.nextRowControl(row, reviewButton, true)
                        KeyNavigation.tab: root.nextRowControl(row, reviewButton, false)
                        contract: root.panel.contract
                        enabled: row.canReviewFiles && !row.reviewBusy
                        objectName: "download-review-files"
                        text: row.reviewBusy ? labels.reviewingFiles : row.reviewText.length > 0 ? labels.reviewFilesAgain : labels.reviewFiles
                        visible: row.canReviewFiles || row.reviewBusy

                        onActiveFocusChanged: {
                            if (activeFocus)
                                root.showRow(row.index);
                        }
                        onClicked: {
                            if (row.canReviewFiles && !row.reviewBusy && root.panel.downloads !== null)
                                root.panel.downloads.reviewFiles(row.jobId);
                        }
                    }
                    AccessibleTransportButton {
                        id: discardButton

                        KeyNavigation.backtab: root.nextRowControl(row, discardButton, true)
                        KeyNavigation.tab: root.nextRowControl(row, discardButton, false)
                        contract: root.panel.contract
                        enabled: row.canDiscardPartials && !row.reviewBusy
                        objectName: "download-discard-partials"
                        text: labels.discardPartials
                        visible: row.canDiscardPartials

                        onActiveFocusChanged: {
                            if (activeFocus)
                                root.showRow(row.index);
                        }
                        onClicked: {
                            if (row.canDiscardPartials && !row.reviewBusy)
                                root.panel.requestDiscardConsent(row.jobId, discardButton);
                        }
                    }
                    AccessibleTransportButton {
                        id: validateButton

                        KeyNavigation.backtab: root.nextRowControl(row, validateButton, true)
                        KeyNavigation.tab: root.nextRowControl(row, validateButton, false)
                        contract: root.panel.contract
                        enabled: row.canValidateMedia && !row.validationBusy && row.validationIdentityCurrent()
                        objectName: "download-validate-media"
                        text: labels.validateMedia
                        visible: row.canValidateMedia

                        onActiveFocusChanged: {
                            if (activeFocus)
                                root.showRow(row.index);
                        }
                        onClicked: {
                            if (root.panel.opened && row.canValidateMedia && !row.validationBusy && row.validationIdentityCurrent() && jobsListView.itemAtIndex(row.index) === row)
                                root.panel.downloads.validateMedia(row.validationJobId);
                        }
                    }
                    AccessibleTransportButton {
                        id: importRecoveredButton

                        KeyNavigation.backtab: root.nextRowControl(row, importRecoveredButton, true)
                        KeyNavigation.tab: root.nextRowControl(row, importRecoveredButton, false)
                        contract: root.panel.contract
                        enabled: row.canImportRecovered && !row.validationBusy && row.validationIdentityCurrent()
                        objectName: "download-import-recovered"
                        text: labels.importRecovered
                        visible: row.canImportRecovered

                        onActiveFocusChanged: {
                            if (activeFocus)
                                root.showRow(row.index);
                        }
                        onClicked: {
                            if (root.panel.opened && row.canImportRecovered && !row.validationBusy && row.validationIdentityCurrent() && jobsListView.itemAtIndex(row.index) === row)
                                root.panel.requestRecoveredImportConsent(row.validationJobId, importRecoveredButton, row);
                        }
                    }
                    AccessibleTransportButton {
                        id: releaseValidationButton

                        KeyNavigation.backtab: root.nextRowControl(row, releaseValidationButton, true)
                        KeyNavigation.tab: root.nextRowControl(row, releaseValidationButton, false)
                        contract: root.panel.contract
                        enabled: row.canReleaseValidation && row.validationIdentityCurrent()
                        objectName: "download-release-validation"
                        text: row.validationBusy ? labels.cancelValidation : labels.releaseValidation
                        visible: row.canReleaseValidation

                        onActiveFocusChanged: {
                            if (activeFocus)
                                root.showRow(row.index);
                        }
                        onClicked: {
                            if (root.panel.opened && row.canReleaseValidation && row.validationIdentityCurrent() && jobsListView.itemAtIndex(row.index) === row)
                                root.panel.downloads.releaseValidation(row.validationJobId);
                        }
                    }
                    AccessibleTransportButton {
                        id: informationButton

                        KeyNavigation.backtab: root.nextRowControl(row, informationButton, true)
                        KeyNavigation.tab: root.nextRowControl(row, informationButton, false)
                        contract: root.panel.contract
                        enabled: root.panel.opened && row.validationIdentityCurrent() && typeof root.panel.downloads.downloadInformation === "function"
                        objectName: "download-information"
                        text: labels.information
                        onActiveFocusChanged: {
                            if (activeFocus)
                                root.showRow(row.index);
                        }
                        onClicked: root.panel.showInformation(row, informationButton)
                    }
                }
                Text {
                    Accessible.name: text
                    Accessible.role: Accessible.StaticText
                    Layout.fillWidth: true
                    color: root.panel.contract.textSecondaryColor
                    objectName: "download-retry-reason"
                    text: row.retryDownloadReason
                    textFormat: Text.PlainText
                    visible: (row.jobState === "failed" || row.jobState === "interrupted") && text.length > 0
                    wrapMode: Text.Wrap
                }
            }
        }

        Keys.onPressed: event => {
            // The row's Shift+Tab reaches the list too: both leave for the stop above.
            if (event.key === Qt.Key_Backtab) {
                root.lastTopControl().forceActiveFocus(Qt.BacktabFocusReason);
                event.accepted = true;
            } else if (navigationFocused && count > 0 && (event.modifiers === Qt.NoModifier || event.modifiers === Qt.KeypadModifier) && (event.key === Qt.Key_Home || event.key === Qt.Key_End)) {
                root.showRow(event.key === Qt.Key_Home ? 0 : count - 1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Space || event.key === Qt.Key_M || event.key === Qt.Key_F1 || event.key === Qt.Key_F2) {
                event.accepted = true;
            }
        }

        Rectangle {
            Accessible.ignored: true
            anchors.fill: parent
            border.color: root.panel.contract.focusColor
            border.width: jobsListView.navigationFocused && jobsListView.currentItem === null ? 3 : 0
            color: "transparent"
            radius: root.panel.contract.radiusSmall
            z: 2
        }
        AuroraEmptyState {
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
