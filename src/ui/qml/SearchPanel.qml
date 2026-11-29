pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// ADR-0019: online search through the packaged yt-dlp, metadata only. Choosing
// a result sends an ordinary download request by video ID; the audio arrives in
// the library and the queue through Activity.
PageSurface {
    id: root
    NavigationText {
        id: navigationLabels
    }
    SearchText {
        id: searchText
    }
    objectName: "search-panel"
    required property ShellUiContract contract
    property var onlineSearch: null
    readonly property bool available: onlineSearch !== null && onlineSearch.available
    readonly property bool busy: available && onlineSearch.busy
    readonly property var results: available ? onlineSearch.results : []
    // L7: several YouTube links at once, each with an optional Letras page.
    readonly property bool linksMode: available && onlineSearch.linksMode === true
    readonly property var linkIssues: available && onlineSearch.linkIssues ? onlineSearch.linkIssues : []
    embedded: true
    padding: 0
    focus: true
    // Small windows keep only the title in the header.
    property bool compact: false
    // The page-level choice of the mode switch; it lasts while the app runs.
    property bool linksChosen: false
    // True while the keyboard sat on the bar when a search started, so it can follow the search.
    property bool keyboardOnBar: false
    readonly property Item modeField: linksChosen ? linksField.input : queryField.input
    onSurfaceOpened: {
        if (available)
            focusEntry();
    }
    onBusyChanged: {
        if (busy) {
            if (keyboardOnBar)
                Qt.callLater(root.focusCancel);
        } else if (keyboardOnBar) {
            Qt.callLater(root.returnFocusToField);
        }
    }

    function focusCancel() {
        const cancel = linksChosen ? linksCancel : searchCancel;
        if (busy && cancel.visible)
            cancel.forceActiveFocus(Qt.TabFocusReason);
    }
    // Only when the focus fell to the page or is still on the cancel button: a person who moved on keeps their place.
    function returnFocusToField() {
        if (!keyboardOnBar || busy)
            return;
        keyboardOnBar = false;
        const focused = root.Window.window ? root.Window.window.activeFocusItem : null;
        if (focused === null || focused === root || focused === searchCancel || focused === linksCancel)
            modeField.forceActiveFocus(Qt.TabFocusReason);
    }
    function submit() {
        if (available && !busy && queryField.text.trim().length > 0) {
            keyboardOnBar = queryField.input.activeFocus || submitButton.activeFocus;
            onlineSearch.search(queryField.text);
            if (!busy)
                keyboardOnBar = false;
        }
    }
    function submitLinks() {
        if (available && !busy && linksField.text.trim().length > 0) {
            keyboardOnBar = linksField.input.activeFocus || linksSubmit.activeFocus;
            onlineSearch.lookupLinks(linksField.text);
            if (!busy)
                keyboardOnBar = false;
        }
    }
    // The field is disabled while a search runs, so the keyboard goes to the mode's cancel button then.
    function focusEntry() {
        if (busy) {
            keyboardOnBar = true;
            focusCancel();
        } else {
            modeField.forceActiveFocus(Qt.TabFocusReason);
        }
    }
    function chooseMode(index) {
        linksChosen = index === 1;
        focusEntry();
    }

    background: Rectangle {
        color: root.contract.canvasColor
    }
    contentItem: ColumnLayout {
        spacing: root.contract.spacingUnit * 2
        Accessible.role: Accessible.Pane
        Accessible.name: navigationLabels.search

        PageHeader {
            Layout.fillWidth: true
            contract: root.contract
            editorial: true
            titleOnly: root.compact
            eyebrow: navigationLabels.searchEyebrow
            title: navigationLabels.search
            description: navigationLabels.searchDescription
            legacyTitleSize: root.contract.typeSection
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.available
            spacing: root.contract.spacingUnit
            AuroraSegmented {
                id: modeSwitch
                Layout.alignment: Qt.AlignVCenter
                contract: root.contract
                controlId: "search-mode"
                label: searchText.modeName
                options: [searchText.searchMode, searchText.pasteLinks]
                onActivated: index => root.chooseMode(index)
                Binding {
                    target: modeSwitch
                    property: "currentIndex"
                    value: root.linksChosen ? 1 : 0
                }
            }
            AuroraTextField {
                id: queryField
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                visible: !root.linksChosen
                enabled: !root.busy
                contract: root.contract
                controlId: "search-field"
                label: searchText.fieldName
                large: true
                leadingIconName: "search"
                maximumLength: 400
                placeholderText: searchText.placeholder
                onAccepted: root.submit()
            }
            AuroraButton {
                id: submitButton
                Layout.alignment: Qt.AlignVCenter
                contract: root.contract
                controlId: "search-submit"
                visible: !root.linksChosen && !root.busy
                enabled: queryField.text.trim().length > 0
                kind: AuroraButton.Primary
                iconName: "search"
                text: searchText.submit
                onClicked: root.submit()
            }
            AuroraButton {
                id: searchCancel
                Layout.alignment: Qt.AlignVCenter
                contract: root.contract
                controlId: "search-cancel"
                visible: !root.linksChosen && root.busy
                kind: AuroraButton.Tonal
                text: searchText.cancel
                onClicked: root.onlineSearch.cancel()
            }
        }
        ColumnLayout {
            objectName: "search-links-box"
            Layout.fillWidth: true
            visible: root.available && root.linksChosen
            spacing: root.contract.spacingUnit
            AuroraTextArea {
                id: linksField
                Layout.fillWidth: true
                enabled: !root.busy
                contract: root.contract
                controlId: "search-links-field"
                label: searchText.linksField
                placeholderText: searchText.linksPlaceholder
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: (root.available && root.linksChosen) || status.text.length > 0
            spacing: root.contract.spacingUnit * 2
            AuroraButton {
                id: linksSubmit
                Layout.alignment: Qt.AlignVCenter
                contract: root.contract
                controlId: "search-links-submit"
                visible: root.available && root.linksChosen && !root.busy
                enabled: linksField.text.trim().length > 0
                kind: AuroraButton.Tonal
                iconName: "link"
                text: searchText.linksSubmit
                onClicked: root.submitLinks()
            }
            AuroraButton {
                id: linksCancel
                Layout.alignment: Qt.AlignVCenter
                contract: root.contract
                controlId: "search-links-cancel"
                visible: root.available && root.linksChosen && root.busy
                kind: AuroraButton.Tonal
                text: searchText.cancel
                onClicked: root.onlineSearch.cancel()
            }
            Text {
                id: status
                objectName: "search-status"
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                Accessible.role: Accessible.StaticText
                Accessible.name: text
                visible: text.length > 0
                text: root.onlineSearch !== null ? root.onlineSearch.statusText : searchText.unavailable
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: root.contract.textSecondaryColor
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeBody
            }
            Item {
                Layout.fillWidth: true
                visible: status.text.length === 0
            }
            AuroraButton {
                Layout.alignment: Qt.AlignVCenter
                contract: root.contract
                controlId: "search-download-all"
                visible: root.linksChosen && root.linksMode && root.results.length > 0
                enabled: root.onlineSearch !== null && root.onlineSearch.canDownloadAll === true
                kind: AuroraButton.Primary
                iconName: "activity"
                text: searchText.downloadAll
                Accessible.name: searchText.downloadAllName
                onClicked: root.onlineSearch.downloadAll()
            }
        }
        ColumnLayout {
            objectName: "search-link-issues"
            Layout.fillWidth: true
            visible: root.linksChosen && root.linksMode && root.linkIssues.length > 0
            spacing: 2
            Accessible.role: Accessible.StaticText
            Accessible.name: searchText.joinLines(root.linkIssues)
            Repeater {
                model: root.linkIssues
                delegate: AuroraFeedback {
                    id: issue
                    required property int index
                    required property var modelData
                    objectName: "search-link-issue-" + issue.index
                    contract: root.contract
                    tone: AuroraFeedback.Warning
                    text: String(issue.modelData)
                    Accessible.ignored: true
                }
            }
        }
        ListView {
            id: list
            objectName: "search-results"
            visible: root.results.length > 0
            Layout.fillWidth: true
            // Asks for one row, then takes the room left on the page and
            // scrolls inside it, so the page itself does not grow past the
            // window and the search fields stay in view.
            Layout.fillHeight: true
            Layout.minimumHeight: Math.min(contentHeight, 60)
            Layout.preferredHeight: Math.min(contentHeight, 60)
            Layout.maximumHeight: contentHeight
            clip: true
            activeFocusOnTab: true
            keyNavigationEnabled: true
            model: root.results
            Accessible.role: Accessible.List
            Accessible.name: searchText.resultsName
            delegate: Rectangle {
                id: row
                required property int index
                required property var modelData
                readonly property string videoId: modelData.videoId
                readonly property string title: modelData.title
                readonly property string channel: modelData.channel
                readonly property string durationText: modelData.durationText
                readonly property bool requested: modelData.requested
                objectName: "search-row-" + videoId
                width: list.width
                height: 60
                color: hover.hovered || ListView.isCurrentItem ? root.contract.hoverColor : "transparent"
                Accessible.role: Accessible.ListItem
                Accessible.name: title + (channel.length > 0 ? ", " + channel : "") + (durationText.length > 0 ? ", " + durationText : "")
                HoverHandler {
                    id: hover
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: root.contract.highContrast ? root.contract.borderColor : root.contract.dividerColor
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: root.contract.spacingUnit
                    anchors.rightMargin: root.contract.spacingUnit
                    spacing: root.contract.spacingUnit * 2
                    Text {
                        Layout.preferredWidth: 32
                        text: String(row.index + 1).padStart(2, "0")
                        textFormat: Text.PlainText
                        color: root.contract.textSecondaryColor
                        font.family: root.contract.bodyFontFamily
                        font.pixelSize: root.contract.typeCaption
                        Accessible.ignored: true
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            Layout.fillWidth: true
                            text: row.title
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: root.contract.textPrimaryColor
                            font.family: root.contract.bodyFontFamily
                            font.pixelSize: root.contract.typeBody
                            Accessible.ignored: true
                        }
                        Text {
                            Layout.fillWidth: true
                            text: row.channel.length > 0 ? row.channel : searchText.unknownChannel
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: root.contract.textSecondaryColor
                            font.family: root.contract.bodyFontFamily
                            font.pixelSize: root.contract.typeCaption
                            Accessible.ignored: true
                        }
                    }
                    Text {
                        Layout.preferredWidth: 56
                        horizontalAlignment: Text.AlignRight
                        text: row.durationText
                        textFormat: Text.PlainText
                        color: root.contract.textSecondaryColor
                        font.family: root.contract.bodyFontFamily
                        font.pixelSize: root.contract.typeCaption
                        Accessible.ignored: true
                    }
                    AccessibleTransportButton {
                        objectName: "search-preview"
                        contract: root.contract
                        flat: true
                        iconName: "browser"
                        iconWithText: true
                        enabled: root.available
                        text: searchText.preview
                        accessibleName: searchText.previewName.arg(row.title)
                        onClicked: root.onlineSearch.openPreview(row.videoId)
                    }
                    AccessibleTransportButton {
                        objectName: "search-download"
                        contract: root.contract
                        flat: true
                        iconName: "arrow-down"
                        iconWithText: true
                        enabled: !row.requested && root.available && !root.onlineSearch.requesting
                        text: row.requested ? searchText.requested : searchText.download
                        accessibleName: (row.requested ? searchText.requestedName : searchText.downloadName).arg(row.title)
                        onClicked: root.onlineSearch.download(row.videoId)
                    }
                }
            }
        }
        Item {
            Layout.fillHeight: true
        }
    }
}
