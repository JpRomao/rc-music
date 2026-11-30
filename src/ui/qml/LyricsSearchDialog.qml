pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// The LRCLIB search of the lyrics panel. The panel owns the focus routing when it closes: it reads the target,
// then calls releaseTarget().
// One primary action at a time: Buscar on the form; on the results, the use action outside the managed mode, and
// none in the managed mode, where saving is the only way out.
AuroraDialog {
    id: root
    LyricsText {
        id: lyricsText
    }
    controlId: "lyrics-query-dialog"
    preferredWidth: 700
    maximumHeight: 720
    eyebrow: lyricsText.searchOnline
    title: lyricsText.searchLrclib
    subtitle: managedTarget && targetTitle.length > 0 ? lyricsText.saveForTrack.arg(targetTitle) : ""
    closeObjectName: "lyrics-query-cancel"
    scrollObjectName: "lyrics-query-scroll"
    // The host panel hands the focus back when the dialog closes.
    restoresFocus: false
    initialFocusItem: titleField.input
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
    readonly property var recordingRows: recordings.map((recording, index) => recordingRow(recording, index))
    readonly property var selected: current && choiceRevision === backend.recordingSearchRevision ? recordings[recordingIndex] ?? null : null
    readonly property var selectedFormats: selected ? (selected.formats ?? []) : []
    readonly property bool canApply: selected !== null && (selected.instrumental === true || formatIndex >= 0) && !searching
    readonly property string choiceHint: nextChoiceText()
    readonly property bool configuredLookup: current && !managedTarget && backend.lyricFindConfigured === true
    readonly property bool canSave: current && (queuedTarget ? backend.queuedManagerCanEdit === true : backend.canSaveRecording === true)
    readonly property bool savePending: current && saveRequested && backend.pendingRecordingSaveRevision === choiceRevision
    readonly property bool canRetrySave: savePending && backend.variantsCanRetrySave === true
    readonly property string writerStatus: current ? (queuedTarget ? backend.queuedManagerStatus : backend.variantsStatusText ?? "") : ""
    readonly property string saveStatus: !current || !saveAttempted ? "" : saveRequested ? (completedSaveStatus || writerStatus) : lyricsText.saveRejected
    readonly property int queryDuration: durationField.text.length ? Number(durationField.text) : 0
    readonly property bool canSubmit: current && (queuedTarget || root.searchAvailable) && !searching && titleField.text.trim().length > 0 && (durationField.text.length === 0 || durationField.input.acceptableInput && queryDuration <= 86400)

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

    // One row of the recordings list: title, artist and album; the time on the right; chips for the synchronized
    // formats, a duration more than 3 s away from the query, and an instrumental recording.
    function recordingRow(recording, index) {
        const chips = [];
        if ((recording.formats ?? []).some(format => format.synchronized === true))
            chips.push({
                text: lyricsText.syncedChip,
                tone: AuroraChip.Neutral
            });
        let time = "";
        const seconds = Math.round((recording.durationMs ?? 0) / 1000);
        if (seconds > 0) {
            time = lyricsText.recordingTime.arg(Math.floor(seconds / 60)).arg(String(seconds % 60).padStart(2, "0"));
            if (queryDuration > 0 && Math.abs(seconds - queryDuration) > 3)
                chips.push({
                    text: lyricsText.differentDuration,
                    tone: AuroraChip.Warning
                });
        }
        if (recording.instrumental)
            chips.push({
                text: lyricsText.instrumental,
                tone: AuroraChip.Neutral
            });
        return {
            key: String(index),
            title: [recording.title, recording.artist, recording.album].filter(value => !!value).join(" · "),
            detail: "",
            chips: chips,
            trailingText: time,
            hasMore: false
        };
    }

    // What is still missing before the recording can be used or saved.
    function nextChoiceText() {
        if (!current || recordings.length === 0)
            return "";
        if (selected === null)
            return lyricsText.chooseRecording;
        if (selected.instrumental !== true && formatIndex < 0)
            return lyricsText.chooseFormat;
        return "";
    }

    // The exact search, when offered, sends more: its own notice follows.
    function privacyText() {
        const notes = [lyricsText.recordingPrivacy];
        if (configuredLookup)
            notes.push(lyricsText.exactPrivacy);
        return notes.join(" ");
    }

    function chooseRecording(index) {
        if (!recordingList.enabled)
            return;
        resetChoice();
        choiceRevision = backend.recordingSearchRevision;
        recordingIndex = index;
        const recording = selected;
        if (recording && recording.formats.length === 1)
            formatIndex = 0;
        if (recording)
            versionName.text = recording.title;
    }

    // The form: the four fields in a grid, two columns with the dialog at its full width, one when the window
    // narrows it, as at the minimum window.
    GridLayout {
        width: parent ? parent.width : implicitWidth
        visible: !root.showingResults
        columns: root.width < root.preferredWidth ? 1 : 2
        columnSpacing: 16
        rowSpacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 4
            LabelText {
                text: lyricsText.trackTitle
            }
            MetadataField {
                id: titleField
                controlId: "lyrics-query-title"
                label: lyricsText.trackTitle
                placeholderText: lyricsText.titleHint
                onAccepted: artistField.input.forceActiveFocus(Qt.TabFocusReason)
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 4
            LabelText {
                text: lyricsText.artist
            }
            MetadataField {
                id: artistField
                controlId: "lyrics-query-artist"
                label: lyricsText.artist
                placeholderText: lyricsText.artistHint
                onAccepted: albumField.input.forceActiveFocus(Qt.TabFocusReason)
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 4
            LabelText {
                text: lyricsText.album
            }
            MetadataField {
                id: albumField
                controlId: "lyrics-query-album"
                label: lyricsText.album
                onAccepted: durationField.input.forceActiveFocus(Qt.TabFocusReason)
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 4
            LabelText {
                text: lyricsText.durationSeconds
            }
            MetadataField {
                id: durationField
                controlId: "lyrics-query-duration"
                label: lyricsText.durationSeconds
                maximumLength: 5
                onAccepted: submitButton.forceActiveFocus(Qt.TabFocusReason)

                RegularExpressionValidator {
                    id: durationValidator
                    regularExpression: /[0-9]{1,5}/
                }
                Binding {
                    target: durationField.input
                    property: "validator"
                    value: durationValidator
                }
                Binding {
                    target: durationField.input
                    property: "inputMethodHints"
                    value: Qt.ImhDigitsOnly
                }
            }
        }
    }
    // What the search sends, beside a lock.
    RowLayout {
        id: notice
        objectName: "lyrics-query-notice"
        readonly property string text: root.privacyText()
        width: parent ? parent.width : implicitWidth
        visible: !root.showingResults
        spacing: 8
        Accessible.role: Accessible.StaticText
        Accessible.name: text

        ShellIcon {
            objectName: "lyrics-query-notice-icon"
            iconName: "lock"
            size: 14
            color: root.contract.textSecondaryColor
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: Math.max(0, (noticeText.fontInfo.pixelSize * 1.3 - size) / 2)
        }
        Text {
            id: noticeText
            Layout.fillWidth: true
            text: notice.text
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.contract.textSecondaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            Accessible.ignored: true
        }
    }
    Text {
        objectName: "lyrics-recording-status"
        width: parent ? parent.width : implicitWidth
        visible: root.showingResults && text.length > 0
        text: root.current ? (root.backend.recordingSearchStatus ?? "") : ""
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        Accessible.role: Accessible.StaticText
    }
    // The next step, until the recording can be used or saved; also the reason the use action waits.
    Text {
        objectName: "lyrics-recording-hint"
        width: parent ? parent.width : implicitWidth
        visible: root.showingResults && text.length > 0
        text: root.choiceHint
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeCaption
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    AuroraChoiceList {
        id: recordingList
        contract: root.contract
        controlId: "lyrics-recording-choice"
        label: lyricsText.recordings
        compact: true
        width: parent ? parent.width : implicitWidth
        height: implicitHeight
        visible: root.showingResults && root.recordings.length > 0
        enabled: !root.savePending
        rows: root.recordingRows
        selectedKey: root.selected !== null ? String(root.recordingIndex) : ""
        onChosen: index => root.chooseRecording(index)
    }
    // The format of the chosen recording, only when it has two or more; none is chosen until the person picks one.
    RowLayout {
        width: parent ? parent.width : implicitWidth
        visible: root.showingResults && root.selectedFormats.length > 1
        spacing: 12

        Text {
            Layout.fillWidth: true
            text: lyricsText.format
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.contract.textPrimaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeBody
            font.weight: Font.DemiBold
            Accessible.ignored: true
        }
        AuroraSegmented {
            id: formatChoice
            contract: root.contract
            controlId: "lyrics-recording-format"
            label: lyricsText.format
            options: root.selectedFormats.map(format => format.label)
            maximumWidth: root.width / 2
            enabled: !root.savePending
            onActivated: index => {
                if (!enabled || root.formatIndex === index)
                    return;
                root.formatIndex = index;
                root.completedSaveStatus = "";
                root.saveAttempted = false;
                root.saveRequested = false;
            }
        }
        Binding {
            target: formatChoice
            property: "currentIndex"
            value: root.formatIndex
        }
    }
    AuroraTextArea {
        id: preview
        contract: root.contract
        controlId: "lyrics-recording-preview"
        label: lyricsText.recordingPreview
        width: parent ? parent.width : implicitWidth
        visibleLines: 5
        readOnly: true
        wraps: true
        visible: root.showingResults && text.length > 0
        text: root.canApply && root.formatIndex >= 0 ? root.backend.previewRecording(root.recordingIndex, root.formatIndex, root.choiceRevision) : ""

        Binding {
            target: preview.input
            property: "textFormat"
            value: TextEdit.PlainText
        }
    }
    ColumnLayout {
        width: parent ? parent.width : implicitWidth
        visible: root.showingResults && root.canApply && root.formatIndex >= 0 && (root.canSave || root.saveRequested)
        spacing: 4
        LabelText {
            text: lyricsText.versionName
        }
        AuroraTextField {
            id: versionName
            Layout.fillWidth: true
            contract: root.contract
            controlId: "lyrics-recording-name"
            label: lyricsText.versionName
            readOnly: root.saveRequested
            maximumLength: 128
        }
    }
    Text {
        width: parent ? parent.width : implicitWidth
        visible: root.showingResults && text.length > 0
        text: root.saveStatus
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        Accessible.role: Accessible.StaticText
    }

    actions: [
        AuroraButton {
            contract: root.contract
            controlId: "lyrics-query-exact"
            kind: AuroraButton.Quiet
            visible: !root.showingResults && root.configuredLookup
            enabled: visible && root.canSubmit && artistField.text.trim().length > 0
            text: lyricsText.exactLookup
            onClicked: {
                if (enabled && root.backend.search(titleField.text.trim(), artistField.text.trim()))
                    root.accept();
            }
        },
        AuroraButton {
            id: submitButton
            contract: root.contract
            controlId: "lyrics-query-submit"
            kind: AuroraButton.Primary
            iconName: "search"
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
                editButton.forceActiveFocus(Qt.TabFocusReason);
            }
        },
        AuroraButton {
            id: editButton
            contract: root.contract
            controlId: "lyrics-query-edit"
            kind: AuroraButton.Quiet
            visible: root.showingResults
            enabled: root.current && !root.savePending
            text: lyricsText.editSearch
            onClicked: {
                if (!enabled)
                    return;
                root.backend.cancelRecordingSearch();
                root.resetChoice();
                root.showingResults = false;
                titleField.input.forceActiveFocus(Qt.TabFocusReason);
            }
        },
        AuroraButton {
            contract: root.contract
            controlId: "lyrics-recording-retry-save"
            kind: AuroraButton.Tonal
            text: lyricsText.retrySave
            visible: root.canRetrySave
            enabled: visible
            onClicked: {
                if (enabled)
                    root.backend.retryRecordingSave(root.choiceRevision);
            }
        },
        AuroraButton {
            contract: root.contract
            controlId: "lyrics-recording-save"
            kind: AuroraButton.Tonal
            iconName: "check"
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
        },
        AuroraButton {
            contract: root.contract
            controlId: "lyrics-recording-use"
            kind: AuroraButton.Primary
            iconName: "play"
            text: root.selected?.instrumental ? lyricsText.markInstrumental : lyricsText.useForSession
            description: root.choiceHint
            visible: !root.managedTarget && root.showingResults && root.recordings.length > 0
            enabled: visible && root.canApply && root.backend.variantsBusy !== true && root.backend.variantsHasPendingChange !== true
            onClicked: {
                if (enabled && root.backend.useRecording(root.recordingIndex, root.formatIndex, root.choiceRevision))
                    root.accept();
            }
        }
    ]

    component LabelText: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        wrapMode: Text.WordWrap
        Accessible.ignored: true
    }

    // A field that follows the late tags of the track until the person edits it.
    component MetadataField: AuroraTextField {
        id: field
        property bool manuallyEdited: false
        Layout.fillWidth: true
        contract: root.contract
        maximumLength: 512

        function resetDefault(value) {
            manuallyEdited = false;
            text = value;
        }

        function refreshDefault(value) {
            if (!manuallyEdited && text !== value)
                text = value;
        }

        Connections {
            target: field.input
            function onTextEdited() {
                field.manuallyEdited = true;
            }
        }
    }
}
