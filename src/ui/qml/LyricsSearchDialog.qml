pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// The LRCLIB search of the lyrics panel. The panel owns the focus routing when it closes: it reads the target,
// then calls releaseTarget().
Dialog {
    id: root
    LyricsText {
        id: lyricsText
    }
    objectName: "lyrics-query-dialog"
    required property ShellUiContract contract
    // What the host panel shows: its lyrics backend, its track and whether it is enabled and visible.
    property var lyrics: null
    property string trackIdentity: ""
    property bool hostEnabled: true
    property bool hostVisible: true
    property bool searchAvailable: false
    // The versions panel that launches the managed search.
    property bool variantsOpen: false
    property string variantsManagerToken: ""
    property string track: ""
    property var backend: null
    property bool managedTarget: false
    property string managerToken: ""
    property string targetTitle: ""
    property bool showingResults: false
    property int recordingIndex: -1
    property int formatIndex: -1
    property string choiceRevision: ""
    property bool saveAttempted: false
    property bool saveRequested: false
    property string completedSaveStatus: ""
    readonly property bool queuedTarget: managerToken.length > 0
    readonly property bool targetAvailable: root.hostEnabled && backend !== null && backend === root.lyrics && (!managedTarget || root.variantsOpen) && (queuedTarget ? root.variantsManagerToken === managerToken && backend.queuedManagerSearchAvailable === true : root.hostVisible && track === root.trackIdentity)
    readonly property bool current: visible && targetAvailable
    readonly property var trackMetadata: current && !queuedTarget && !showingResults ? ({
            title: backend.title ?? "",
            artist: backend.artist ?? "",
            album: backend.album ?? "",
            durationMs: backend.durationMs ?? 0
        }) : null
    readonly property bool searching: current && backend.recordingSearchBusy === true
    readonly property var recordings: current ? (backend.recordingCandidates ?? []) : []
    readonly property var selected: current && choiceRevision === backend.recordingSearchRevision ? recordings[recordingIndex] ?? null : null
    readonly property bool canApply: selected !== null && (selected.instrumental === true || formatIndex >= 0) && !searching
    readonly property bool configuredLookup: current && !managedTarget && backend.lyricFindConfigured === true
    readonly property bool canSave: current && (queuedTarget ? backend.queuedManagerCanEdit === true : backend.canSaveRecording === true)
    readonly property bool savePending: current && saveRequested && backend.pendingRecordingSaveRevision === choiceRevision
    readonly property bool canRetrySave: savePending && backend.variantsCanRetrySave === true
    readonly property string writerStatus: current ? (queuedTarget ? backend.queuedManagerStatus : backend.variantsStatusText ?? "") : ""
    readonly property string saveStatus: !current || !saveAttempted ? "" : saveRequested ? (completedSaveStatus || writerStatus) : lyricsText.saveRejected
    readonly property string dialogHeading: managedTarget ? lyricsText.searchLrclib : lyricsText.searchOnline
    readonly property int queryDuration: durationField.text.length ? Number(durationField.text) : 0
    readonly property bool canSubmit: current && (queuedTarget || root.searchAvailable) && !searching && titleField.text.trim().length > 0 && (durationField.text.length === 0 || durationField.acceptableInput && queryDuration <= 86400)

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(632, parent ? parent.width - root.contract.spacingUnit * 6 : 632)
    modal: true
    focus: true
    popupType: Popup.Item
    closePolicy: Popup.CloseOnEscape
    padding: root.contract.spacingUnit * 3
    onOpened: titleField.forceActiveFocus(Qt.TabFocusReason)
    onTargetAvailableChanged: Qt.callLater(closeIfTargetUnavailable)
    onTrackMetadataChanged: {
        if (!trackMetadata)
            return;
        titleField.refreshDefault(trackMetadata.title);
        artistField.refreshDefault(trackMetadata.artist);
        albumField.refreshDefault(trackMetadata.album);
        durationField.refreshDefault(durationText(trackMetadata.durationMs));
    }
    onSavePendingChanged: {
        if (current && saveRequested && !savePending)
            Qt.callLater(captureSaveStatus);
    }
    function durationText(durationMs) {
        const seconds = Math.round(durationMs / 1000);
        return seconds > 0 ? String(seconds) : "";
    }

    function openForTarget(managed, token, title, artist, album, durationMs, displayTitle = title) {
        if (visible)
            return;
        track = root.trackIdentity;
        managedTarget = managed;
        managerToken = token;
        targetTitle = displayTitle;
        backend = root.lyrics;
        titleField.resetDefault(title);
        artistField.resetDefault(artist);
        albumField.resetDefault(album);
        durationField.resetDefault(durationText(durationMs));
        if (targetAvailable) {
            open();
        } else {
            backend = null;
            managedTarget = false;
            managerToken = "";
        }
    }

    function closeIfTargetUnavailable() {
        if (visible && !targetAvailable)
            close();
    }

    // Leaves the target after the dialog has closed; the host reads the target first, to route the focus back.
    function releaseTarget() {
        if (backend && typeof backend.cancelRecordingSearch === "function")
            backend.cancelRecordingSearch();
        backend = null;
        managedTarget = false;
        managerToken = "";
        showingResults = false;
        resetChoice();
    }

    function captureSaveStatus() {
        if (current && saveRequested && !savePending)
            completedSaveStatus = writerStatus;
    }

    function resetChoice() {
        recordingIndex = -1;
        formatIndex = -1;
        choiceRevision = "";
        versionName.text = "";
        completedSaveStatus = "";
        saveAttempted = false;
        saveRequested = false;
    }

    function recordingLabel(recording) {
        const parts = [recording.title, recording.artist, recording.album].filter(value => !!value);
        const seconds = Math.round((recording.durationMs ?? 0) / 1000);
        if (seconds > 0) {
            parts.push(lyricsText.recordingTime.arg(Math.floor(seconds / 60)).arg(String(seconds % 60).padStart(2, "0")));
            if (queryDuration > 0 && Math.abs(seconds - queryDuration) > 3)
                parts.push(lyricsText.differentDuration);
        }
        if (recording.instrumental)
            parts.push(lyricsText.instrumental);
        return parts.join(" · ");
    }

    background: Rectangle {
        color: root.contract.surfaceRaisedColor
        radius: root.contract.radiusMedium
        border.width: 1
        border.color: root.contract.borderColor
    }
    contentItem: ColumnLayout {
        spacing: root.contract.spacingUnit * 2
        Accessible.role: Accessible.Dialog
        Accessible.name: root.dialogHeading

        Text {
            Layout.fillWidth: true
            text: root.dialogHeading
            textFormat: Text.PlainText
            color: root.contract.textPrimaryColor
            font.bold: true
            font.pixelSize: root.contract.typeTitle
            Accessible.ignored: true
        }
        Text {
            Layout.fillWidth: true
            visible: root.managedTarget && root.targetTitle.length > 0
            text: lyricsText.saveForTrack.arg(root.targetTitle)
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.contract.textPrimaryColor
            Accessible.role: Accessible.StaticText
            Accessible.name: text
        }
        Text {
            objectName: "lyrics-query-notice"
            Layout.fillWidth: true
            visible: !root.showingResults
            text: lyricsText.recordingPrivacy
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.contract.textSecondaryColor
            Accessible.role: Accessible.StaticText
            Accessible.name: text
        }
        Text {
            Layout.fillWidth: true
            visible: root.configuredLookup && !root.showingResults
            text: lyricsText.exactPrivacy
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.contract.textSecondaryColor
            Accessible.role: Accessible.StaticText
        }
        GridLayout {
            Layout.fillWidth: true
            visible: !root.showingResults
            columns: 2
            columnSpacing: root.contract.spacingUnit * 2
            rowSpacing: root.contract.spacingUnit

            QueryLabel {
                text: titleField.Accessible.name
            }
            QueryMetadataField {
                id: titleField
                objectName: "lyrics-query-title"
                Accessible.name: lyricsText.trackTitle
                placeholderText: lyricsText.titleHint
                onAccepted: artistField.forceActiveFocus(Qt.TabFocusReason)
            }
            QueryLabel {
                text: artistField.Accessible.name
            }
            QueryMetadataField {
                id: artistField
                objectName: "lyrics-query-artist"
                Accessible.name: lyricsText.artist
                placeholderText: lyricsText.artistHint
                onAccepted: albumField.forceActiveFocus(Qt.TabFocusReason)
            }
            QueryLabel {
                text: albumField.Accessible.name
            }
            QueryMetadataField {
                id: albumField
                objectName: "lyrics-query-album"
                Accessible.name: lyricsText.album
                onAccepted: durationField.forceActiveFocus(Qt.TabFocusReason)
            }
            QueryLabel {
                text: durationField.Accessible.name
            }
            QueryMetadataField {
                id: durationField
                objectName: "lyrics-query-duration"
                Accessible.name: lyricsText.durationSeconds
                inputMethodHints: Qt.ImhDigitsOnly
                maximumLength: 5
                validator: RegularExpressionValidator {
                    regularExpression: /[0-9]{1,5}/
                }
                onAccepted: submitButton.forceActiveFocus(Qt.TabFocusReason)
            }
        }
        Text {
            objectName: "lyrics-recording-status"
            Layout.fillWidth: true
            visible: root.showingResults && text.length > 0
            text: root.current ? (root.backend.recordingSearchStatus ?? "") : ""
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.contract.textSecondaryColor
            Accessible.role: Accessible.StaticText
        }
        RecordingChoice {
            id: recordingChoice
            objectName: "lyrics-recording-choice"
            visible: root.showingResults && root.recordings.length > 0
            enabled: !root.savePending
            model: [lyricsText.chooseRecording].concat(root.recordings.map(recording => root.recordingLabel(recording)))
            currentIndex: root.recordingIndex + 1
            Accessible.name: lyricsText.recordings
            onActivated: index => {
                if (!enabled)
                    return;
                root.resetChoice();
                if (index <= 0)
                    return;
                root.choiceRevision = root.backend.recordingSearchRevision;
                root.recordingIndex = index - 1;
                const recording = root.selected;
                if (recording && recording.formats.length === 1)
                    root.formatIndex = 0;
                if (recording)
                    versionName.text = recording.title;
            }
        }
        RecordingChoice {
            objectName: "lyrics-recording-format"
            visible: root.showingResults && model.length > 2
            enabled: !root.savePending
            model: [lyricsText.chooseFormat].concat(root.selected?.formats.map(format => format.label) ?? [])
            currentIndex: root.formatIndex + 1
            Accessible.name: lyricsText.format
            onActivated: index => {
                if (!enabled || root.formatIndex === index - 1)
                    return;
                root.formatIndex = index - 1;
                root.completedSaveStatus = "";
                root.saveAttempted = false;
                root.saveRequested = false;
            }
        }
        ScrollView {
            id: previewScroll
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(root.contract.controlTargetPreferred * 2, Math.min(144, root.parent ? root.parent.height - 350 : 144))
            visible: root.showingResults && preview.text.length > 0
            contentWidth: availableWidth
            clip: true
            TextArea {
                id: preview
                objectName: "lyrics-recording-preview"
                readOnly: true
                selectByMouse: true
                textFormat: Text.PlainText
                wrapMode: TextEdit.Wrap
                text: root.canApply && root.formatIndex >= 0 ? root.backend.previewRecording(root.recordingIndex, root.formatIndex, root.choiceRevision) : ""
                color: root.contract.textPrimaryColor
                selectionColor: root.contract.accentColor
                selectedTextColor: root.contract.accentTextColor
                Accessible.name: lyricsText.recordingPreview
                Accessible.focusable: true
            }
        }
        QueryField {
            id: versionName
            visible: root.showingResults && root.canApply && root.formatIndex >= 0 && (root.canSave || root.saveRequested)
            readOnly: root.saveRequested
            Accessible.name: lyricsText.versionName
            placeholderText: Accessible.name
            maximumLength: 128
        }
        Text {
            Layout.fillWidth: true
            visible: root.showingResults && text.length > 0
            text: root.saveStatus
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.contract.textSecondaryColor
            Accessible.role: Accessible.StaticText
        }
        RowLayout {
            Layout.fillWidth: true
            AccessibleTransportButton {
                contract: root.contract
                visible: !root.showingResults && root.configuredLookup
                enabled: visible && root.canSubmit && artistField.text.trim().length > 0
                text: lyricsText.exactLookup
                onClicked: {
                    if (enabled && root.backend.search(titleField.text.trim(), artistField.text.trim()))
                        root.accept();
                }
            }
            AccessibleTransportButton {
                contract: root.contract
                visible: root.showingResults
                enabled: root.current && !root.savePending
                text: lyricsText.editSearch
                onClicked: {
                    if (!enabled)
                        return;
                    root.backend.cancelRecordingSearch();
                    root.resetChoice();
                    root.showingResults = false;
                    titleField.forceActiveFocus(Qt.TabFocusReason);
                }
            }
            Item {
                Layout.fillWidth: true
            }
            AccessibleTransportButton {
                id: cancelButton
                objectName: "lyrics-query-cancel"
                contract: root.contract
                text: root.showingResults && !root.searching ? lyricsText.close : lyricsText.cancel
                onClicked: root.reject()
            }
            AccessibleActionButton {
                id: submitButton
                controlId: "lyrics-query-submit"
                contract: root.contract
                text: lyricsText.searchAction
                visible: !root.showingResults
                enabled: visible && root.canSubmit
                onClicked: {
                    if (!enabled)
                        return;
                    root.resetChoice();
                    root.showingResults = true;
                    const title = titleField.text.trim();
                    const artist = artistField.text.trim();
                    const album = albumField.text.trim();
                    const durationMs = root.queryDuration * 1000;
                    if (root.queuedTarget)
                        root.backend.searchQueuedRecordings(root.managerToken, title, artist, album, durationMs);
                    else
                        root.backend.searchRecordings(title, artist, album, durationMs);
                    cancelButton.forceActiveFocus(Qt.TabFocusReason);
                }
            }
            AccessibleTransportButton {
                objectName: "lyrics-recording-save"
                contract: root.contract
                text: lyricsText.saveVersion
                visible: versionName.visible
                enabled: visible && root.canSave && versionName.text.trim().length > 0 && !root.saveRequested
                onClicked: {
                    if (!enabled)
                        return;
                    const index = root.recordingIndex;
                    const format = root.formatIndex;
                    const name = versionName.text.trim();
                    const revision = root.choiceRevision;
                    root.saveAttempted = true;
                    if (root.queuedTarget)
                        root.saveRequested = root.backend.saveQueuedRecording(root.managerToken, index, format, name, revision);
                    else if (root.managedTarget)
                        root.saveRequested = root.backend.saveManagedRecording(index, format, name, revision);
                    else
                        root.saveRequested = root.backend.saveRecording(index, format, name, revision);
                }
            }
            AccessibleTransportButton {
                objectName: "lyrics-recording-retry-save"
                contract: root.contract
                text: lyricsText.retrySave
                visible: root.canRetrySave
                enabled: visible
                onClicked: {
                    if (enabled)
                        root.backend.retryRecordingSave(root.choiceRevision);
                }
            }
            AccessibleActionButton {
                controlId: "lyrics-recording-use"
                contract: root.contract
                text: root.selected?.instrumental ? lyricsText.markInstrumental : lyricsText.useForSession
                visible: !root.managedTarget && root.showingResults && root.recordings.length > 0
                enabled: visible && root.canApply && root.backend.variantsBusy !== true && root.backend.variantsHasPendingChange !== true
                onClicked: {
                    if (enabled && root.backend.useRecording(root.recordingIndex, root.formatIndex, root.choiceRevision))
                        root.accept();
                }
            }
        }
    }

    component QueryLabel: Text {
        color: root.contract.textPrimaryColor
        textFormat: Text.PlainText
        Accessible.ignored: true
    }

    component QueryField: TextField {
        id: field
        Layout.fillWidth: true
        implicitHeight: root.contract.controlTargetPreferred
        maximumLength: 512
        activeFocusOnTab: true
        selectByMouse: true
        color: root.contract.textPrimaryColor
        placeholderTextColor: root.contract.textSecondaryColor
        selectionColor: root.contract.accentColor
        selectedTextColor: root.contract.accentTextColor
        Accessible.role: Accessible.EditableText
        Accessible.id: objectName
        Accessible.focusable: enabled
        Accessible.focused: activeFocus
        background: Rectangle {
            color: root.contract.surfaceColor
            radius: root.contract.radiusSmall
            border.width: field.activeFocus ? 3 : 1
            border.color: field.activeFocus ? root.contract.focusColor : root.contract.borderColor
        }
    }

    component QueryMetadataField: QueryField {
        property bool manuallyEdited: false
        onTextEdited: manuallyEdited = true

        function resetDefault(value) {
            manuallyEdited = false;
            text = value;
        }

        function refreshDefault(value) {
            if (!manuallyEdited && text !== value)
                text = value;
        }
    }

    component RecordingChoice: ComboBox {
        id: choice
        Layout.fillWidth: true
        implicitHeight: root.contract.controlTargetPreferred
        activeFocusOnTab: true
        Accessible.id: objectName
        Accessible.focusable: enabled
        Accessible.focused: activeFocus
        contentItem: Text {
            text: choice.displayText
            textFormat: Text.PlainText
            color: root.contract.textPrimaryColor
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        delegate: ItemDelegate {
            id: entry
            required property int index
            width: choice.width
            text: choice.textAt(entry.index)
            highlighted: choice.highlightedIndex === entry.index
            contentItem: Text {
                text: entry.text
                textFormat: Text.PlainText
                color: root.contract.textPrimaryColor
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
        background: Rectangle {
            color: root.contract.surfaceColor
            radius: root.contract.radiusSmall
            border.width: choice.activeFocus ? 3 : 1
            border.color: choice.activeFocus ? root.contract.focusColor : root.contract.borderColor
        }
    }
}
