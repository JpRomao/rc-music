pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// One download of the Atividade list: the state icon, the title, the status lines, where the MP3 went and, for a
// running job, a thin progress bar. On the right, at most one action that fits the state and the ⋯ of the rest.
// The list owns the keyboard: only the current card puts its two buttons in the Tab order.
ItemDelegate {
    id: root

    // The one action the card offers, the first that applies.
    enum PrimaryKind {
        None,
        Cancel,
        Retry,
        RetryImport,
        ImportRecovered,
        Review
    }

    required property ShellUiContract contract
    required property var model
    required property int index
    required property string jobId
    required property string title
    required property string statusText
    required property string errorText
    required property bool indeterminate
    required property real progressRatio
    required property bool canCancel
    required property bool canRetryImport
    required property bool canRetryDownload
    required property string retryDownloadReason
    required property bool canReviewFiles
    required property bool canDiscardPartials
    required property bool canValidateMedia
    required property bool canImportRecovered
    required property bool canReleaseValidation
    required property bool reviewBusy
    required property string reviewText
    required property bool validationBusy
    required property string validationText
    required property bool canRemove

    // The binding the card acts on, and the library's ledger of confirmed downloads.
    property var downloads: null
    property var library: null
    // The page is open: the actions that need the page check it.
    property bool pageOpened: false
    // The current card of the focused list: the list keeps the focus, so the screen reader follows this.
    property bool cursorFocused: false
    // The list is choosing the downloads to remove: the whole card is a check mark and its actions wait.
    property bool selecting: false
    property bool marked: false
    // Whether the selection can mark it: it can leave the list, or it keeps a song to act on.
    property bool canMark: canRemove
    // Only the current card puts its buttons in the Tab order.
    property bool actionsInTab: false
    // Where Tab goes after the ⋯.
    property Item tabExit: null
    // True when the last press of the ⋯ did not come from the pointer: the menu then takes the focus.
    property bool moreByKeyboard: false
    property bool morePressedByPointer: false
    // The binding and the job the card was made for: a card kept across a change acts on neither.
    property var validationOwner: null
    property string validationJobId: ""

    readonly property string jobState: model.state
    readonly property bool canEditSong: model.canEditSong === true
    readonly property alias primaryControl: primaryButton
    readonly property alias moreControl: moreButton
    readonly property bool reviewApplies: canReviewFiles || reviewBusy
    readonly property string reviewActionText: {
        if (reviewBusy)
            return labels.reviewingFiles;
        return reviewText.length > 0 ? labels.reviewFilesAgain : labels.reviewFiles;
    }
    readonly property int primaryKind: {
        if (canCancel)
            return DownloadCard.PrimaryKind.Cancel;
        if (jobState === "failed")
            return DownloadCard.PrimaryKind.Retry;
        if (canRetryImport)
            return DownloadCard.PrimaryKind.RetryImport;
        if (canImportRecovered)
            return DownloadCard.PrimaryKind.ImportRecovered;
        if (reviewApplies)
            return DownloadCard.PrimaryKind.Review;
        return DownloadCard.PrimaryKind.None;
    }
    readonly property bool primaryEnabled: {
        switch (primaryKind) {
        case DownloadCard.PrimaryKind.Cancel:
            return canCancel;
        case DownloadCard.PrimaryKind.Retry:
            return canRetryDownload && pageOpened && validationIdentityCurrent();
        case DownloadCard.PrimaryKind.RetryImport:
            return canRetryImport;
        case DownloadCard.PrimaryKind.ImportRecovered:
            return canImportRecovered && !validationBusy && validationIdentityCurrent();
        case DownloadCard.PrimaryKind.Review:
            return canReviewFiles && !reviewBusy;
        }
        return false;
    }
    // How the action looks, by kind: its text, its button kind and its icon.
    readonly property var primaryLook: {
        switch (primaryKind) {
        case DownloadCard.PrimaryKind.Cancel:
            return {
                text: labels.cancel,
                kind: AuroraButton.Quiet,
                iconName: ""
            };
        case DownloadCard.PrimaryKind.Retry:
            return {
                text: labels.retryDownload,
                kind: AuroraButton.Tonal,
                iconName: "retry"
            };
        case DownloadCard.PrimaryKind.RetryImport:
            return {
                text: labels.importRecovered,
                kind: AuroraButton.Tonal,
                iconName: "plus"
            };
        case DownloadCard.PrimaryKind.ImportRecovered:
            return {
                text: labels.importRecoveredAction,
                kind: AuroraButton.Tonal,
                iconName: "plus"
            };
        case DownloadCard.PrimaryKind.Review:
            return {
                text: root.reviewActionText,
                kind: AuroraButton.Tonal,
                iconName: "check-circle"
            };
        }
        return {
            text: "",
            kind: AuroraButton.Quiet,
            iconName: ""
        };
    }
    // The state of the job and what it allows: the menu closes when any of it changes.
    readonly property string stateToken: [jobState, canCancel, canRetryImport, canRetryDownload, canReviewFiles, reviewBusy, canDiscardPartials, canValidateMedia, validationBusy, canImportRecovered, canReleaseValidation].join()
    // Where a finished MP3 went: ready, in the playback queue, in the library.
    readonly property bool fileReady: jobState === "completed" || jobState === "imported" || jobState === "import_failed"
    readonly property bool queued: jobState === "completed" || jobState === "imported"
    readonly property bool inLibrary: library !== null && library.downloadJobs.indexOf(jobId) >= 0
    readonly property bool progressShown: jobState === "downloading" || jobState === "converting" || jobState === "publishing" || jobState === "cancelling" || jobState === "importing"
    readonly property var stateLook: lookOf(jobState)
    // In high contrast the current card of a focused list wears the system selection: its ground and its ink.
    readonly property bool selected: contract.highContrast && cursorFocused
    readonly property color primaryInk: selected ? contract.accentTextColor : contract.textPrimaryColor
    // The card works as a checkbox.
    readonly property bool markable: selecting && canMark
    readonly property color checkInk: {
        if (selected)
            return contract.accentTextColor;
        if (marked)
            return contract.accentColor;
        return contract.highContrast ? contract.textPrimaryColor : contract.textSecondaryColor;
    }
    // Why the download cannot leave the list yet, during the selection.
    readonly property string removalBlock: {
        if (!selecting || canRemove || canMark)
            return "";
        if (canCancel)
            return labels.removeAfterCancel;
        if (jobState === "import_failed")
            return labels.removeAfterQueue;
        return labels.removeAfterFinish;
    }
    readonly property color secondaryInk: selected ? contract.accentTextColor : contract.textSecondaryColor

    // Off, the retry says why.
    readonly property string primaryDescription: {
        if (primaryKind === DownloadCard.PrimaryKind.Retry && !primaryEnabled)
            return retryDownloadReason;
        return "";
    }

    signal primaryTriggered(Item opener)
    signal moreRequested(Item opener)
    signal contextMenuRequested(Item opener)

    function validationIdentityCurrent(): bool {
        return downloads !== null && validationOwner === downloads && validationJobId.length > 0 && validationJobId === jobId;
    }
    // Only when nothing took the focus meanwhile.
    function keepFocusAfterPrimary() {
        const window = root.Window.window;
        const current = window ? window.activeFocusItem : null;
        const fellBack = !current || !current.visible || current === window.contentItem || current === root.ListView.view || current === root;
        if (!moreButton.visible || !fellBack)
            return;
        moreButton.forceActiveFocus(Qt.TabFocusReason);
    }
    // The chips read as one line.
    function destinationsText(): string {
        const parts = [labels.mp3Ready];
        if (queued)
            parts.push(labels.inQueue);
        if (inLibrary)
            parts.push(labels.inLibrary);
        else if (library !== null)
            parts.push(labels.libraryPending);
        return labels.destinationsLine(parts);
    }
    // The state icon and its ink, by job state.
    function lookOf(state: string): var {
        switch (state) {
        case "queued":
            return {
                iconName: "clock",
                ink: root.contract.textSecondaryColor
            };
        case "downloading":
        case "publishing":
            return {
                iconName: "activity",
                ink: root.contract.accentColor
            };
        case "converting":
        case "importing":
        case "cancelling":
            return {
                iconName: "hourglass",
                ink: root.contract.accentColor
            };
        case "failed":
        case "import_failed":
            return {
                iconName: "warning",
                ink: root.contract.errorColor
            };
        case "interrupted":
            return {
                iconName: "warning",
                ink: root.contract.warningColor
            };
        case "completed":
        case "imported":
            return {
                iconName: "check-circle",
                ink: root.contract.successColor
            };
        case "cancelled":
            return {
                iconName: "close",
                ink: root.contract.textSecondaryColor
            };
        }
        return {
            iconName: "clock",
            ink: root.contract.textSecondaryColor
        };
    }

    Component.onCompleted: {
        validationOwner = downloads;
        validationJobId = jobId;
    }

    topPadding: 14
    bottomPadding: 14
    leftPadding: 12
    rightPadding: 12
    focusPolicy: Qt.NoFocus
    hoverEnabled: true
    Accessible.role: markable ? Accessible.CheckBox : Accessible.ListItem
    Accessible.name: title
    Accessible.description: removalBlock.length > 0 ? labels.destinationsLine([statusText, removalBlock]) : statusText
    Accessible.checkable: markable
    Accessible.checked: markable && marked
    Accessible.onToggleAction: root.clicked()
    Accessible.onPressAction: root.clicked()
    Accessible.focusable: true
    Accessible.focused: cursorFocused
    // Set here, so the buttons' Shift+Tab back to the card cannot rewire it.
    // During the selection the buttons are hidden, and the Tab goes past them.
    KeyNavigation.tab: primaryButton.visible && primaryButton.enabled ? primaryButton : moreButton

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: root.contextMenuRequested(root)
    }

    background: Rectangle {
        objectName: "download-card-background"
        radius: 12
        color: root.selected ? root.contract.selectionColor : root.contract.surfaceColor
        border.width: root.contract.highContrast ? 2 : 0
        border.color: root.contract.textPrimaryColor
    }

    contentItem: RowLayout {
        spacing: 14

        // The check mark, drawn as the checkbox's. A download that cannot leave keeps the space empty.
        Item {
            objectName: "download-check-space"
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 10
            implicitWidth: 20
            implicitHeight: 20
            visible: root.selecting

            Rectangle {
                objectName: "download-check"
                anchors.fill: parent
                visible: root.canMark
                radius: 6
                color: root.marked ? root.checkInk : "transparent"
                border.width: 2
                border.color: root.checkInk

                ShellIcon {
                    objectName: "check-icon"
                    anchors.centerIn: parent
                    iconName: "check"
                    size: 14
                    color: root.selected ? root.contract.selectionColor : root.contract.accentTextColor
                    visible: root.marked
                }
            }
        }
        AuroraIconCircle {
            objectName: "download-state-icon"
            Layout.alignment: Qt.AlignTop
            contract: root.contract
            diameter: 40
            iconSize: 20
            iconName: root.stateLook.iconName
            iconColor: root.contract.highContrast ? root.contract.textPrimaryColor : root.stateLook.ink
            Accessible.ignored: true
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignTop
            spacing: 2

            Text {
                objectName: "download-title"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: root.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                color: root.primaryInk
                font.family: root.contract.headingFontFamily
                font.pixelSize: root.contract.typeSubtitle
                Accessible.ignored: true
            }
            Text {
                objectName: "download-status"
                Layout.fillWidth: true
                text: root.statusText
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: root.secondaryInk
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeCaption
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            Text {
                objectName: "download-remove-blocked"
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.removalBlock
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: root.secondaryInk
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeCaption
                Accessible.ignored: true
            }
            Text {
                objectName: "download-error"
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.errorText
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: root.selected ? root.contract.accentTextColor : (root.contract.highContrast ? root.contract.textPrimaryColor : root.contract.errorColor)
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeCaption
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            Text {
                objectName: "download-review-status"
                Layout.fillWidth: true
                // A validation supersedes its stale observation.
                visible: text.length > 0 && root.validationText.length === 0
                text: root.reviewText
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: root.secondaryInk
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeCaption
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            Text {
                objectName: "download-validation-status"
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.validationText
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: root.secondaryInk
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeCaption
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            Text {
                objectName: "download-retry-reason"
                Layout.fillWidth: true
                visible: (root.jobState === "failed" || root.jobState === "interrupted") && text.length > 0
                text: root.retryDownloadReason
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: root.secondaryInk
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeCaption
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            Flow {
                objectName: "download-destinations"
                Layout.fillWidth: true
                Layout.topMargin: 6
                visible: root.fileReady
                spacing: 6
                Accessible.role: Accessible.StaticText
                Accessible.name: root.destinationsText()

                AuroraChip {
                    objectName: "download-chip-ready"
                    contract: root.contract
                    tone: AuroraChip.Success
                    iconName: "check"
                    text: labels.mp3Ready
                    Accessible.ignored: true
                }
                AuroraChip {
                    objectName: "download-chip-queue"
                    visible: root.queued
                    contract: root.contract
                    tone: AuroraChip.Success
                    iconName: "check"
                    text: labels.inQueue
                    Accessible.ignored: true
                }
                AuroraChip {
                    objectName: "download-chip-library"
                    visible: root.inLibrary
                    contract: root.contract
                    tone: AuroraChip.Success
                    iconName: "check"
                    text: labels.inLibrary
                    Accessible.ignored: true
                }
                AuroraChip {
                    objectName: "download-chip-library-pending"
                    visible: root.library !== null && !root.inLibrary
                    contract: root.contract
                    tone: AuroraChip.Neutral
                    iconName: "clock"
                    text: labels.libraryPending
                    Accessible.ignored: true
                }
            }
            ProgressBar {
                id: progress

                objectName: "download-progress"
                Layout.fillWidth: true
                Layout.topMargin: 6
                Layout.preferredHeight: 4
                visible: root.progressShown
                from: 0
                to: 1
                value: root.progressRatio
                indeterminate: root.indeterminate
                Accessible.name: labels.progress
                Accessible.description: root.statusText

                background: Rectangle {
                    implicitHeight: 4
                    radius: 2
                    color: root.contract.highContrast ? root.contract.canvasColor : root.contract.dividerColor
                    border.width: root.contract.highContrast ? 1 : 0
                    border.color: root.contract.textPrimaryColor
                }
                contentItem: Item {
                    property real sweep: 0

                    clip: true

                    NumberAnimation on sweep {
                        objectName: "download-progress-sweep"
                        duration: 1000
                        from: -progress.width / 3
                        to: progress.width
                        loops: Animation.Infinite
                        // Reduced motion and high contrast keep the bar still.
                        running: progress.indeterminate && progress.visible && root.pageOpened && !root.contract.highContrast && root.contract.panelTransitionMs > 0
                    }

                    Rectangle {
                        color: root.contract.highContrast ? root.contract.textPrimaryColor : root.contract.accentColor
                        height: parent.height
                        radius: 2
                        width: progress.indeterminate ? parent.width / 3 : parent.width * progress.visualPosition
                        x: progress.indeterminate ? parent.sweep : 0
                    }
                }
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignTop
            spacing: 4

            AuroraButton {
                id: primaryButton

                Layout.alignment: Qt.AlignVCenter
                contract: root.contract
                controlId: "download-primary"
                compact: true
                visible: !root.selecting && root.primaryKind !== DownloadCard.PrimaryKind.None
                enabled: root.primaryEnabled
                // On the selection of high contrast the action carries its own outlined canvas, as the playlist rows do.
                kind: root.selected ? AuroraButton.Tonal : root.primaryLook.kind
                iconName: root.primaryLook.iconName
                text: root.primaryLook.text
                // Never off under the focus: the item that holds it keeps its stop until it lets go.
                activeFocusOnTab: root.actionsInTab || activeFocus
                Accessible.name: labels.actionName(root.title, primaryButton.text)
                description: root.primaryDescription
                KeyNavigation.tab: moreButton
                // Back to the card: the list's own navigation focus, as ↑ and ↓ leave it.
                KeyNavigation.backtab: root

                onClicked: root.primaryTriggered(primaryButton)

                // Off in high contrast the button drops its fill: the canvas under it keeps its label off the selection.
                Rectangle {
                    objectName: "download-primary-ground"
                    z: -2
                    visible: root.selected
                    y: primaryButton.background.y
                    width: primaryButton.width
                    height: primaryButton.background.height
                    radius: root.contract.radiusControl
                    color: root.contract.canvasColor
                }
                // The action went away under the focus (a cancel that took): the ⋯ of the same card keeps it.
                onActiveFocusChanged: {
                    if (!activeFocus && !(visible && enabled))
                        Qt.callLater(root.keepFocusAfterPrimary);
                }
            }
            AuroraIconButton {
                id: moreButton

                Layout.alignment: Qt.AlignVCenter
                visible: !root.selecting
                contract: root.contract
                controlId: "download-more"
                iconName: "more"
                tonal: true
                drawnSize: 32
                iconSize: 16
                text: controls.moreActionsFor.arg(root.title)
                // Never off under the focus: the item that holds it keeps its stop until it lets go.
                activeFocusOnTab: root.actionsInTab || activeFocus
                KeyNavigation.tab: root.tabExit
                KeyNavigation.backtab: primaryButton.visible && primaryButton.enabled ? primaryButton : root

                onPressed: root.morePressedByPointer = true
                onClicked: {
                    // A click that no pointer press began comes from the keyboard or a screen reader.
                    root.moreByKeyboard = !root.morePressedByPointer;
                    root.morePressedByPointer = false;
                    root.moreRequested(moreButton);
                }
            }
        }
    }

    AuroraFocusRing {
        target: root
        contract: root.contract
        inside: true
        targetRadius: 12
        shown: root.cursorFocused
    }

    DownloadText {
        id: labels
    }
    ControlsText {
        id: controls
    }
}
