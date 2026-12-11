pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// Track details in the Aurora shell: the cover, the title and artist · album in the header, then
// the track, audio, file and diagnostics cards. Copying the path or the diagnostics shows its
// feedback under the action and announces it. It has the interface of the legacy TrackDetailsPanel.
AuroraDialog {
    id: root

    required property PlayerPresenter presenter
    required property Item fallbackFocusItem
    required property bool focusRestoreAllowed
    // What edits the information of a song.
    property var songEdit: null
    property Item restoreFocusItem: null
    property Item lastPanelFocusItem: null
    property bool diagnosticsExpanded: false
    property int focusTransferRevision: 0
    property bool pathCopied: false
    property bool diagnosticsCopied: false
    readonly property string diagnosticsText: detailsFormat.formatDiagnostics(presenter.detailsDiagnostics)
    readonly property string pathText: presenter.hasDetailsFilePath ? presenter.detailsFilePath : contract.notInformed
    // Below this body width the cards stack in one column.
    readonly property real twoColumnWidth: 560
    readonly property int cardSpacing: 12

    controlId: "track-details-panel"
    closeObjectName: "track-details-close"
    closeText: detailsLabels.close
    scrollObjectName: "track-details-scroll"
    preferredWidth: 760
    maximumHeight: 640
    eyebrow: contract.detailsTitle
    title: presenter.hasDetailsTitle ? presenter.detailsTitle : (presenter.hasDetailsFileName ? presenter.detailsFileName : contract.detailsTitle)
    titleSize: contract.typeHeading
    subtitle: detailsLabels.artistAndAlbum(presenter.hasDetailsArtist ? presenter.detailsArtist : "", presenter.hasDetailsAlbum ? presenter.detailsAlbum : "")
    initialFocusItem: closeItem
    // The dialog brings the focus back only when nothing else holds the window; the fallback below
    // covers an opener that disappeared meanwhile.
    restoresFocus: focusRestoreAllowed

    TrackDetailsText {
        id: detailsLabels
    }
    SongEditText {
        id: editLabels
    }
    TrackDetailsFormat {
        id: detailsFormat
        labels: detailsLabels
    }

    function openFrom(opener) {
        if (!presenter.detailsAvailable)
            return;
        restoreFocusItem = opener;
        diagnosticsExpanded = false;
        open();
    }

    function clearFeedback() {
        pathCopied = false;
        diagnosticsCopied = false;
    }

    function copyText(editor, feedback) {
        // Selecting all moves the cursor to the end and scrolls the box; putting it back keeps the first lines in view.
        const cursor = editor.cursorPosition;
        editor.selectAll();
        editor.copy();
        editor.deselect();
        editor.cursorPosition = cursor;
        pathCopied = feedback === pathFeedback;
        diagnosticsCopied = feedback === diagnosticsFeedback;
        feedback.Accessible.announce(feedback.text, Accessible.Polite);
    }

    function isUsableFocusTarget(item) {
        return item && item.enabled && item.visible;
    }

    function isUsablePanelControl(item) {
        if (!isUsableFocusTarget(item))
            return false;
        if (item === closeItem)
            return true;
        if (item === editButton)
            return true;
        if (item === pathField.input || item === copyPathButton)
            return presenter.hasDetailsFilePath;
        if (item === diagnosticsToggle)
            return presenter.hasDetailsDiagnostics;
        if (item === diagnosticsField.input || item === copyDiagnosticsButton)
            return presenter.hasDetailsDiagnostics && diagnosticsExpanded;
        return false;
    }

    function activePanelControl() {
        const controls = [closeItem, editButton, pathField.input, copyPathButton, diagnosticsToggle, diagnosticsField.input, copyDiagnosticsButton];
        for (const control of controls) {
            if (control.activeFocus && isUsablePanelControl(control))
                return control;
        }
        return null;
    }

    // Keeps the focused control in view after the dialog changes height (the window shrank).
    function revealFocusedControl() {
        if (!opened || !activePanelControl())
            return;
        const revision = focusTransferRevision;
        Qt.callLater(function () {
            if (root && revision === root.focusTransferRevision && root.opened)
                root.reveal(root.activePanelControl());
        });
    }

    function reconcilePanelFocus() {
        const revision = ++focusTransferRevision;
        Qt.callLater(function () {
            if (!root || revision !== root.focusTransferRevision || !root.opened || !root.focusRestoreAllowed)
                return;
            const current = root.activePanelControl();
            if (current) {
                root.reveal(current);
                return;
            }
            const target = root.isUsablePanelControl(root.lastPanelFocusItem) ? root.lastPanelFocusItem : root.closeItem;
            if (root.isUsablePanelControl(target))
                target.forceActiveFocus(Qt.TabFocusReason);
        });
    }

    function observePanelFocus(item) {
        if (item.activeFocus)
            lastPanelFocusItem = item;
        else if (opened)
            reconcilePanelFocus();
    }

    onFocusRestoreAllowedChanged: {
        if (focusRestoreAllowed && opened)
            reconcilePanelFocus();
    }
    onHeightChanged: revealFocusedControl()
    onOpened: {
        ++focusTransferRevision;
        lastPanelFocusItem = closeItem;
        cards.Accessible.announce(detailsLabels.opened, Accessible.Polite);
    }
    onClosed: {
        diagnosticsExpanded = false;
        clearFeedback();
        const target = restoreFocusItem;
        restoreFocusItem = null;
        lastPanelFocusItem = null;
        const revision = ++focusTransferRevision;
        if (focusRestoreAllowed)
            Qt.callLater(function () {
                if (!root || revision !== root.focusTransferRevision || root.opened || !root.focusRestoreAllowed)
                    return;
                const destination = root.isUsableFocusTarget(target) ? target : root.fallbackFocusItem;
                if (root.isUsableFocusTarget(destination))
                    destination.forceActiveFocus(Qt.TabFocusReason);
            });
    }
    // Another track in the details takes the feedback of the last copy away.
    onPathTextChanged: clearFeedback()
    // Collapsed or rewritten diagnostics take their copy feedback away too.
    onDiagnosticsExpandedChanged: {
        if (!diagnosticsExpanded)
            diagnosticsCopied = false;
    }
    onDiagnosticsTextChanged: diagnosticsCopied = false

    Connections {
        target: root.closeItem
        function onActiveFocusChanged() {
            root.observePanelFocus(root.closeItem);
        }
    }
    Connections {
        target: pathField.input
        function onActiveFocusChanged() {
            root.observePanelFocus(pathField.input);
        }
    }
    Connections {
        target: diagnosticsField.input
        function onActiveFocusChanged() {
            root.observePanelFocus(diagnosticsField.input);
        }
    }

    headerLeading: TrackArtwork {
        objectName: "track-details-cover"
        contract: root.contract
        implicitWidth: 96
        implicitHeight: 96
        width: 96
        height: 96
        radius: 12
        source: root.presenter.currentArtworkSource
    }

    component DetailsCard: Rectangle {
        id: card
        required property ShellUiContract contract
        required property string heading
        default property alias content: cardColumn.data

        color: contract.surfaceColor
        radius: 12
        border.width: contract.highContrast ? 2 : 0
        border.color: contract.textPrimaryColor
        implicitHeight: cardColumn.implicitHeight + 28
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop

        ColumnLayout {
            id: cardColumn
            // Not the bottom: a card as tall as a longer one beside it keeps its rows together.
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            anchors.topMargin: 14
            spacing: 8

            Text {
                text: card.heading
                textFormat: Text.PlainText
                color: card.contract.textPrimaryColor
                font.family: card.contract.bodyFontFamily
                font.pixelSize: card.contract.typeBody
                font.weight: Font.Bold
                elide: Text.ElideRight
                Accessible.role: Accessible.Heading
                Accessible.name: text
                Layout.fillWidth: true
            }
        }
    }

    component DetailsField: TrackDetailsField {
        id: field
        labelWidth: 130
        labelFont.family: field.contract.bodyFontFamily
        labelFont.pixelSize: field.contract.typeBody
        valueFont.family: field.contract.bodyFontFamily
        valueFont.pixelSize: field.contract.typeBody
        Layout.fillWidth: true
    }

    GridLayout {
        id: cards
        width: parent ? parent.width : implicitWidth
        columns: width < root.twoColumnWidth ? 1 : 2
        columnSpacing: root.cardSpacing
        rowSpacing: root.cardSpacing
        // One column holds a card; two share the width.
        readonly property real cellWidth: columns === 1 ? width : (width - columnSpacing) / 2

        DetailsCard {
            objectName: "details-track-card"
            contract: root.contract
            heading: detailsLabels.trackSection
            Layout.preferredWidth: cards.cellWidth
            Layout.fillHeight: true

            DetailsField {
                contract: root.contract
                controlId: "details-title"
                label: detailsLabels.title
                valueKnown: root.presenter.hasDetailsTitle
                valueText: root.presenter.detailsTitle
            }
            DetailsField {
                contract: root.contract
                controlId: "details-artist"
                label: detailsLabels.artist
                valueKnown: root.presenter.hasDetailsArtist
                valueText: root.presenter.detailsArtist
            }
            DetailsField {
                contract: root.contract
                controlId: "details-album"
                label: detailsLabels.album
                valueKnown: root.presenter.hasDetailsAlbum
                valueText: root.presenter.detailsAlbum
            }
            DetailsField {
                contract: root.contract
                controlId: "details-track-number"
                label: detailsLabels.trackNumber
                valueKnown: root.presenter.hasDetailsTrackNumber
                valueText: root.presenter.hasDetailsTrackNumber ? detailsFormat.formatInteger(root.presenter.detailsTrackNumber) : ""
            }
            DetailsField {
                contract: root.contract
                controlId: "details-year"
                label: detailsLabels.year
                valueKnown: root.presenter.hasDetailsYear
                valueText: root.presenter.hasDetailsYear ? Number(root.presenter.detailsYear).toString() : ""
            }
            DetailsField {
                contract: root.contract
                controlId: "details-duration"
                label: detailsLabels.duration
                valueKnown: root.presenter.hasDetailsDuration
                valueText: root.presenter.hasDetailsDuration ? detailsFormat.formatDuration(root.presenter.detailsDurationMs) : ""
            }
            AuroraButton {
                id: editButton
                contract: root.contract
                controlId: "details-edit"
                kind: AuroraButton.Tonal
                compact: true
                iconName: "pencil"
                text: editLabels.action
                visible: root.songEdit !== null && root.presenter.hasDetailsFilePath && root.songEdit.canEdit(root.presenter.detailsFilePath)
                onActiveFocusChanged: root.observePanelFocus(editButton)
                onClicked: root.songEdit.editFile(root.presenter.detailsFilePath)
            }
        }

        DetailsCard {
            objectName: "details-audio-card"
            contract: root.contract
            heading: detailsLabels.audioSection
            Layout.preferredWidth: cards.cellWidth
            Layout.fillHeight: true

            DetailsField {
                contract: root.contract
                controlId: "details-container"
                label: detailsLabels.container
                valueKnown: root.presenter.hasDetailsContainer
                valueText: root.presenter.detailsContainer
            }
            DetailsField {
                contract: root.contract
                controlId: "details-codec"
                label: detailsLabels.codec
                valueKnown: root.presenter.hasDetailsCodec
                valueText: root.presenter.detailsCodec
            }
            DetailsField {
                contract: root.contract
                controlId: "details-bitrate"
                label: detailsLabels.bitrate
                valueKnown: root.presenter.hasDetailsBitrate
                valueText: root.presenter.hasDetailsBitrate ? detailsFormat.formatBitrate(root.presenter.detailsBitrateBps) : ""
            }
            DetailsField {
                contract: root.contract
                controlId: "details-sample-rate"
                label: detailsLabels.sampleRate
                valueKnown: root.presenter.hasDetailsSampleRate
                valueText: root.presenter.hasDetailsSampleRate ? detailsFormat.formatSampleRate(root.presenter.detailsSampleRateHz) : ""
            }
            DetailsField {
                contract: root.contract
                controlId: "details-channels"
                label: detailsLabels.channels
                valueKnown: root.presenter.hasDetailsChannels
                valueText: root.presenter.hasDetailsChannels ? detailsFormat.formatInteger(root.presenter.detailsChannels) : ""
            }
            DetailsField {
                contract: root.contract
                controlId: "details-bit-depth"
                label: detailsLabels.bitDepth
                valueKnown: root.presenter.hasDetailsBitDepth
                valueText: root.presenter.hasDetailsBitDepth ? detailsFormat.formatBitDepth(root.presenter.detailsBitDepth) : ""
            }
        }

        DetailsCard {
            objectName: "details-file-card"
            contract: root.contract
            heading: detailsLabels.fileSection
            Layout.columnSpan: cards.columns
            Layout.preferredWidth: cards.width

            DetailsField {
                contract: root.contract
                controlId: "details-file-name"
                label: detailsLabels.fileName
                valueKnown: root.presenter.hasDetailsFileName
                valueText: root.presenter.detailsFileName
            }
            DetailsField {
                contract: root.contract
                controlId: "details-file-size"
                label: detailsLabels.fileSize
                valueKnown: root.presenter.hasDetailsFileSize
                valueText: root.presenter.hasDetailsFileSize ? detailsFormat.formatFileSize(root.presenter.detailsFileSizeBytesText) : ""
            }
            DetailsField {
                contract: root.contract
                controlId: "details-modified"
                label: detailsLabels.modifiedUtc
                valueKnown: root.presenter.hasDetailsModifiedUtc
                valueText: root.presenter.detailsModifiedUtc
            }
            Text {
                text: detailsLabels.filePath
                textFormat: Text.PlainText
                color: root.contract.textSecondaryColor
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeCaption
                Accessible.ignored: true
                Layout.fillWidth: true
            }
            RowLayout {
                spacing: 8
                Layout.fillWidth: true

                AuroraTextArea {
                    id: pathField
                    contract: root.contract
                    controlId: "details-file-path-value"
                    // The name carries the path, as the legacy details read it.
                    label: detailsLabels.filePath + ": " + root.pathText
                    text: root.pathText
                    readOnly: true
                    wraps: true
                    visibleLines: 2
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                }
                AuroraButton {
                    id: copyPathButton
                    contract: root.contract
                    controlId: "details-copy-path"
                    kind: AuroraButton.Tonal
                    compact: true
                    iconName: "copy"
                    text: detailsLabels.copyPath
                    enabled: root.presenter.hasDetailsFilePath
                    Layout.alignment: Qt.AlignTop
                    onActiveFocusChanged: root.observePanelFocus(copyPathButton)
                    onClicked: root.copyText(pathField.input, pathFeedback)
                }
            }
            AuroraFeedback {
                id: pathFeedback
                objectName: "details-path-copied"
                contract: root.contract
                text: detailsLabels.pathCopied
                visible: root.pathCopied
                maximumWidth: cards.width
            }
        }

        DetailsCard {
            objectName: "details-diagnostics-card"
            contract: root.contract
            heading: detailsLabels.diagnosticsSection
            Layout.columnSpan: cards.columns
            Layout.preferredWidth: cards.width

            Text {
                objectName: "details-diagnostics-empty"
                visible: !root.presenter.hasDetailsDiagnostics
                text: detailsLabels.noDiagnostics
                textFormat: Text.PlainText
                color: root.contract.textSecondaryColor
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeBody
                wrapMode: Text.Wrap
                Accessible.id: objectName
                Accessible.name: text
                Layout.fillWidth: true
            }
            AuroraButton {
                id: diagnosticsToggle
                contract: root.contract
                controlId: "details-diagnostics-toggle"
                kind: AuroraButton.Quiet
                compact: true
                iconName: root.diagnosticsExpanded ? "caret-down" : "caret-right"
                text: root.diagnosticsExpanded ? detailsLabels.hideDiagnostics : detailsLabels.showDiagnostics
                visible: root.presenter.hasDetailsDiagnostics
                enabled: visible
                checkable: true
                Accessible.checkable: true
                Accessible.checked: checked
                onActiveFocusChanged: root.observePanelFocus(diagnosticsToggle)
                onClicked: root.diagnosticsExpanded = !root.diagnosticsExpanded
            }
            // A click toggles the button itself; the expanded state stays the one source of checked.
            Binding {
                target: diagnosticsToggle
                property: "checked"
                value: root.diagnosticsExpanded
            }
            AuroraTextArea {
                id: diagnosticsField
                contract: root.contract
                controlId: "details-diagnostics-value"
                label: detailsLabels.diagnosticsSection + ": " + root.diagnosticsText
                text: root.diagnosticsText
                readOnly: true
                wraps: true
                visible: root.presenter.hasDetailsDiagnostics && root.diagnosticsExpanded
                Layout.fillWidth: true
            }
            AuroraButton {
                id: copyDiagnosticsButton
                contract: root.contract
                controlId: "details-copy-diagnostics"
                kind: AuroraButton.Tonal
                compact: true
                iconName: "copy"
                text: detailsLabels.copyDiagnostics
                visible: root.presenter.hasDetailsDiagnostics && root.diagnosticsExpanded
                enabled: visible
                onActiveFocusChanged: root.observePanelFocus(copyDiagnosticsButton)
                onClicked: root.copyText(diagnosticsField.input, diagnosticsFeedback)
            }
            AuroraFeedback {
                id: diagnosticsFeedback
                objectName: "details-diagnostics-copied"
                contract: root.contract
                text: detailsLabels.diagnosticsCopied
                visible: root.diagnosticsCopied
                maximumWidth: cards.width
            }
        }
    }

    // Without a path, the path field shows the unknown value and is not a Tab stop.
    Binding {
        target: pathField.input
        property: "activeFocusOnTab"
        value: root.presenter.hasDetailsFilePath
    }
}
