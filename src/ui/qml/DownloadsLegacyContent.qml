pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// The page as the frozen M0 fixture shows it: close button, button stack, filter buttons,
// full row buttons and plain popups. DownloadsPanel keeps the state and the rules; this
// item draws them and answers the calls the panel makes (dialogOpen, openDialog and kin).
ColumnLayout {
    id: root

    readonly property bool blockingUiOpen: informationDialog.visible || archiveConfirmation.visible || discardConfirmation.visible || importConfirmation.visible || exitConfirmation.visible
    readonly property var jobsList: jobsListView
    required property var panel

    objectName: "downloads-legacy-content"
    spacing: root.panel.contract.spacingUnit * 2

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
    function focusInitial() {
        closeButton.forceActiveFocus(Qt.TabFocusReason);
    }
    // The fixture has no attention notice: nothing to focus, and the focus stays where it is.
    function focusAttention(): bool {
        return false;
    }
    function firstRowControl() {
        const controls = rowControls(jobsListView.currentItem);
        return controls.length > 0 ? controls[0] : (root.panel.embedded ? root.panel.focusRelayAfter : closeButton);
    }
    function lastRowControl() {
        const controls = rowControls(jobsListView.currentItem);
        return controls.length > 0 ? controls[controls.length - 1] : (jobsListView.currentItem || jobsListView);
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
        return index >= 0 && index + 1 < controls.length ? controls[index + 1] : (root.panel.embedded ? root.panel.focusRelayAfter : closeButton);
    }
    function nextTopControl(item, backwards) {
        const controls = topControls();
        const index = controls.indexOf(item);
        if (backwards)
            return index > 0 ? controls[index - 1] : (root.panel.embedded ? root.panel.focusRelayBefore : lastRowControl());
        return index >= 0 && index + 1 < controls.length ? controls[index + 1] : (jobsListView.currentItem || jobsListView);
    }
    function lastTopControl() {
        const controls = topControls();
        return controls.length > 0 ? controls[controls.length - 1] : closeButton;
    }
    // The filter group is a single Tab stop (the active filter); the arrow keys
    // move between filters, as in a radio group.
    function filterButtons() {
        return [filterAllButton, filterErrorsButton, filterCompletedButton, filterQueuedButton, filterActiveButton];
    }
    function moveFilter(step) {
        const buttons = filterButtons();
        const index = (root.panel.jobFilter + step + buttons.length) % buttons.length;
        root.panel.jobFilter = index;
        buttons[index].forceActiveFocus(Qt.TabFocusReason);
    }
    function showRow(index) {
        jobsListView.currentIndex = index;
        jobsListView.positionViewAtIndex(index, ListView.Contain);
    }
    function topControls() {
        return [closeButton, openFolderButton, lyricsButton, archiveButton, retryStartupButton, renewNamespaceButton, retryAdmissionButton, retryFinalSaveButton, closeWithoutSaveButton, filterButtons()[root.panel.jobFilter]].filter(function (item) {
            return item && item.visible && item.enabled;
        });
    }

    NavigationText {
        id: navigationLabels
    }
    DownloadText {
        id: labels
    }

    PageHeader {
        Layout.fillWidth: true
        contract: root.panel.contract
        editorial: root.panel.embedded
        eyebrow: root.panel.embedded ? navigationLabels.activityEyebrow : ""
        title: root.panel.embedded ? navigationLabels.activity : labels.title
        description: root.panel.embedded ? navigationLabels.activityDescription : ""

        AccessibleTransportButton {
            id: openFolderButton

            KeyNavigation.backtab: root.nextTopControl(openFolderButton, true)
            KeyNavigation.tab: root.nextTopControl(openFolderButton, false)
            contract: root.panel.contract
            enabled: root.panel.openFolderAvailable && !root.panel.directoryActionPending
            objectName: "downloads-open-folder"
            text: labels.openFolder
            visible: root.panel.openFolderAvailable

            onClicked: {
                if (root.panel.opened && openFolderButton.enabled)
                    root.panel.downloads.openDownloadDirectory();
            }
            onEnabledChanged: {
                if (!enabled && activeFocus)
                    closeButton.forceActiveFocus(Qt.TabFocusReason);
            }
        }
        AccessibleTransportButton {
            id: closeButton

            KeyNavigation.backtab: root.nextTopControl(closeButton, true)
            KeyNavigation.tab: root.nextTopControl(closeButton, false)
            accessibleName: root.panel.embedded ? navigationLabels.closeActivity : labels.close
            contract: root.panel.contract
            flat: root.panel.embedded
            iconName: root.panel.embedded ? "close" : ""
            objectName: "downloads-close"
            text: "✕"

            onClicked: root.panel.close()
        }
    }
    AccessibleTransportButton {
        id: lyricsButton
        Layout.fillWidth: true
        contract: root.panel.contract
        objectName: "downloads-lyrics"
        text: root.panel.lyricsBackend !== null && root.panel.lyricsBackend.busy ? labels.lyricsBusy : labels.reviewLyrics
        accessibleName: text
        visible: root.panel.lyricsAvailable
        enabled: root.panel.lyricsAvailable
        KeyNavigation.backtab: root.nextTopControl(lyricsButton, true)
        KeyNavigation.tab: root.nextTopControl(lyricsButton, false)
        onClicked: {
            if (!root.panel.lyricsAvailable)
                return;
            root.panel.openLyrics(lyricsButton);
        }
    }
    Text {
        Accessible.name: text
        Accessible.role: Accessible.StaticText
        Layout.fillWidth: true
        color: root.panel.contract.textSecondaryColor
        objectName: "downloads-status"
        text: root.panel.downloads !== null ? root.panel.downloads.statusText : ""
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
    }
    Text {
        Accessible.name: text
        Accessible.role: Accessible.StaticText
        Layout.fillWidth: true
        color: root.panel.contract.textSecondaryColor
        objectName: "downloads-folder-feedback"
        text: root.panel.openFolderAvailable && typeof root.panel.downloads.downloadDirectoryStatus === "string" ? root.panel.downloads.downloadDirectoryStatus : ""
        textFormat: Text.PlainText
        visible: text.length > 0
        wrapMode: Text.Wrap
    }
    Text {
        Accessible.name: text
        Accessible.role: Accessible.StaticText
        Layout.fillWidth: true
        color: root.panel.contract.textSecondaryColor
        objectName: "downloads-capacity"
        text: root.panel.downloads !== null && typeof root.panel.downloads.historyCapacityText !== "undefined" ? root.panel.downloads.historyCapacityText : ""
        textFormat: Text.PlainText
        visible: text.length > 0
        wrapMode: Text.Wrap
    }
    Text {
        Accessible.name: text
        Accessible.role: Accessible.StaticText
        Layout.fillWidth: true
        color: root.panel.contract.highContrast ? root.panel.contract.textPrimaryColor : root.panel.contract.warningColor
        objectName: "downloads-warning"
        text: root.panel.warning
        textFormat: Text.PlainText
        visible: text.length > 0
        wrapMode: Text.Wrap
    }
    AccessibleTransportButton {
        id: archiveButton

        KeyNavigation.backtab: root.nextTopControl(archiveButton, true)
        KeyNavigation.tab: root.nextTopControl(archiveButton, false)
        Layout.fillWidth: true
        contract: root.panel.contract
        enabled: visible
        objectName: "downloads-archive"
        text: root.panel.archiveRetryAvailable ? labels.retryArchive : labels.archive
        visible: root.panel.archiveAvailable || root.panel.archiveRetryAvailable

        onClicked: {
            if (root.panel.archiveRetryAvailable) {
                if (root.panel.downloads.retryArchive() === true)
                    closeButton.forceActiveFocus(Qt.TabFocusReason);
            } else {
                root.panel.requestArchiveConsent();
            }
        }
    }
    AccessibleTransportButton {
        id: retryStartupButton

        KeyNavigation.backtab: root.nextTopControl(retryStartupButton, true)
        KeyNavigation.tab: root.nextTopControl(retryStartupButton, false)
        Layout.fillWidth: true
        contract: root.panel.contract
        enabled: root.panel.retryStartupAvailable
        objectName: "downloads-retry-startup"
        text: labels.retryStartup
        visible: root.panel.retryStartupAvailable

        onClicked: {
            if (root.panel.retryStartupAvailable)
                root.panel.downloads.retryStartup();
        }
    }
    AccessibleTransportButton {
        id: renewNamespaceButton

        KeyNavigation.backtab: root.nextTopControl(renewNamespaceButton, true)
        KeyNavigation.tab: root.nextTopControl(renewNamespaceButton, false)
        Layout.fillWidth: true
        contract: root.panel.contract
        enabled: root.panel.renewNamespaceAvailable
        objectName: "downloads-renew-namespace"
        text: labels.recoverHistory
        visible: root.panel.renewNamespaceAvailable

        onClicked: {
            if (root.panel.renewNamespaceAvailable)
                root.panel.downloads.renewNamespace();
        }
    }
    AccessibleTransportButton {
        id: retryAdmissionButton

        KeyNavigation.backtab: root.nextTopControl(retryAdmissionButton, true)
        KeyNavigation.tab: root.nextTopControl(retryAdmissionButton, false)
        Layout.fillWidth: true
        contract: root.panel.contract
        enabled: root.panel.retryAdmissionAvailable
        objectName: "downloads-retry-admission"
        text: labels.retryAdmission
        visible: root.panel.retryAdmissionAvailable

        onClicked: {
            if (root.panel.retryAdmissionAvailable)
                root.panel.downloads.retryAdmission();
        }
    }
    AccessibleTransportButton {
        id: retryFinalSaveButton

        KeyNavigation.backtab: root.nextTopControl(retryFinalSaveButton, true)
        KeyNavigation.tab: root.nextTopControl(retryFinalSaveButton, false)
        Layout.fillWidth: true
        contract: root.panel.contract
        enabled: root.panel.retryFinalSaveAvailable
        objectName: "downloads-retry-final-save"
        text: labels.retryFinalSave
        visible: root.panel.retryFinalSaveAvailable

        onClicked: {
            if (root.panel.retryFinalSaveAvailable)
                root.panel.downloads.retryFinalSave();
        }
    }
    AccessibleTransportButton {
        id: closeWithoutSaveButton

        KeyNavigation.backtab: root.nextTopControl(closeWithoutSaveButton, true)
        KeyNavigation.tab: root.nextTopControl(closeWithoutSaveButton, false)
        Layout.fillWidth: true
        contract: root.panel.contract
        enabled: root.panel.closeWithoutSaveAvailable
        objectName: "downloads-close-without-save"
        text: labels.closeWithoutSave
        visible: root.panel.closeWithoutSaveAvailable

        onClicked: root.panel.requestCloseWithoutSave()
    }
    Flow {
        Accessible.name: labels.filterChoice
        Accessible.role: Accessible.Grouping
        Layout.fillWidth: true
        objectName: "downloads-filters"
        spacing: root.panel.contract.spacingUnit
        visible: root.panel.downloads !== null

        AccessibleTransportButton {
            id: filterAllButton

            KeyNavigation.backtab: root.nextTopControl(filterAllButton, true)
            KeyNavigation.tab: root.nextTopControl(filterAllButton, false)
            checkable: true
            checked: root.panel.jobFilter === 0
            contract: root.panel.contract
            flat: true
            objectName: "downloads-filter-all"
            text: labels.filterAll

            Keys.onLeftPressed: root.moveFilter(-1)
            Keys.onRightPressed: root.moveFilter(1)
            onClicked: root.panel.jobFilter = 0
        }
        AccessibleTransportButton {
            id: filterErrorsButton

            KeyNavigation.backtab: root.nextTopControl(filterErrorsButton, true)
            KeyNavigation.tab: root.nextTopControl(filterErrorsButton, false)
            checkable: true
            checked: root.panel.jobFilter === 1
            contract: root.panel.contract
            flat: true
            objectName: "downloads-filter-errors"
            text: labels.filterErrors

            Keys.onLeftPressed: root.moveFilter(-1)
            Keys.onRightPressed: root.moveFilter(1)
            onClicked: root.panel.jobFilter = 1
        }
        AccessibleTransportButton {
            id: filterCompletedButton

            KeyNavigation.backtab: root.nextTopControl(filterCompletedButton, true)
            KeyNavigation.tab: root.nextTopControl(filterCompletedButton, false)
            checkable: true
            checked: root.panel.jobFilter === 2
            contract: root.panel.contract
            flat: true
            objectName: "downloads-filter-completed"
            text: labels.filterCompleted

            Keys.onLeftPressed: root.moveFilter(-1)
            Keys.onRightPressed: root.moveFilter(1)
            onClicked: root.panel.jobFilter = 2
        }
        AccessibleTransportButton {
            id: filterQueuedButton

            KeyNavigation.backtab: root.nextTopControl(filterQueuedButton, true)
            KeyNavigation.tab: root.nextTopControl(filterQueuedButton, false)
            checkable: true
            checked: root.panel.jobFilter === 3
            contract: root.panel.contract
            flat: true
            objectName: "downloads-filter-queued"
            text: labels.filterQueued

            Keys.onLeftPressed: root.moveFilter(-1)
            Keys.onRightPressed: root.moveFilter(1)
            onClicked: root.panel.jobFilter = 3
        }
        AccessibleTransportButton {
            id: filterActiveButton

            KeyNavigation.backtab: root.nextTopControl(filterActiveButton, true)
            KeyNavigation.tab: root.nextTopControl(filterActiveButton, false)
            checkable: true
            checked: root.panel.jobFilter === 4
            contract: root.panel.contract
            flat: true
            objectName: "downloads-filter-active"
            text: labels.filterActive

            Keys.onLeftPressed: root.moveFilter(-1)
            Keys.onRightPressed: root.moveFilter(1)
            onClicked: root.panel.jobFilter = 4
        }
    }
    ListView {
        id: jobsListView

        readonly property bool navigationFocused: activeFocus && (Window.activeFocusItem === jobsListView || (currentItem !== null && Window.activeFocusItem === currentItem))

        Accessible.focusable: true
        Accessible.focused: navigationFocused && currentItem === null
        Accessible.name: labels.title
        Accessible.role: Accessible.List
        KeyNavigation.backtab: root.lastTopControl()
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
            KeyNavigation.backtab: root.lastTopControl()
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
            if (navigationFocused && count > 0 && (event.modifiers === Qt.NoModifier || event.modifiers === Qt.KeypadModifier) && (event.key === Qt.Key_Home || event.key === Qt.Key_End)) {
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
        Text {
            Accessible.name: text
            Accessible.role: Accessible.StaticText
            anchors.centerIn: parent
            color: root.panel.contract.textSecondaryColor
            horizontalAlignment: Text.AlignHCenter
            objectName: "downloads-empty"
            text: root.panel.emptyText()
            textFormat: Text.PlainText
            visible: jobsListView.count === 0
            width: parent.width
            wrapMode: Text.Wrap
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
                    const target = archiveButton.visible && archiveButton.enabled ? archiveButton : closeButton;
                    target.forceActiveFocus(Qt.TabFocusReason);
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
            title: labels.closeWithoutSaveTitle
            advice: labels.closeWithoutSaveAdvice
            cancelText: labels.keepOpen
            cancelObjectName: "downloads-cancel-close-without-save"
            confirmText: labels.closeWithoutSaveAction
            confirmObjectName: "downloads-confirm-close-without-save"
            confirmEnabled: root.panel.closeWithoutSaveAvailable && root.panel.closeConsentOwner === root.panel.downloads && root.panel.closeConsentWarning === root.panel.warning

            onCancelRequested: root.panel.invalidateCloseConsent()
            onConfirmRequested: root.panel.confirmCloseWithoutSave()
            onClosed: {
                root.panel.closeConsentOwner = null;
                root.panel.closeConsentWarning = "";
                Qt.callLater(function () {
                    if (root.panel.opened && closeWithoutSaveButton.visible && closeWithoutSaveButton.enabled)
                        closeWithoutSaveButton.forceActiveFocus(Qt.TabFocusReason);
                });
            }
        }
    }
}
