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
    property var playlists: null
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
    blockingUiOpen: resultMenu.visible || downloadForm.visible
    onAvailableChanged: {
        if (!available) {
            closeResultMenu();
            downloadForm.close();
        }
    }
    onClosed: {
        closeResultMenu();
        downloadForm.close();
    }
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

    // The results the list shows. The binding publishes the whole array at every change, so the model is kept by
    // video id: the same ids only update the roles that changed, and the rows, the current row and the scroll stay.
    readonly property ListModel resultsModel: ListModel {}
    onResultsChanged: syncResults()
    Component.onCompleted: syncResults()

    function textOf(value) {
        if (value === undefined || value === null)
            return "";
        return String(value);
    }
    function normalizedResult(entry) {
        const source = entry !== undefined && entry !== null ? entry : ({});
        return {
            videoId: textOf(source.videoId),
            title: textOf(source.title),
            channel: textOf(source.channel),
            durationText: textOf(source.durationText),
            requested: source.requested === true,
            hasLyricsPage: source.hasLyricsPage === true
        };
    }
    function rowOf(videoId) {
        for (let index = 0; index < resultsModel.count; ++index) {
            if (resultsModel.get(index).videoId === videoId)
                return index;
        }
        return -1;
    }
    function syncResults() {
        const rows = [];
        for (let index = 0; index < results.length; ++index)
            rows.push(normalizedResult(results[index]));
        let same = rows.length === resultsModel.count;
        for (let index = 0; same && index < rows.length; ++index)
            same = resultsModel.get(index).videoId === rows[index].videoId;
        if (same) {
            for (let index = 0; index < rows.length; ++index) {
                const current = resultsModel.get(index);
                for (const role of Object.keys(rows[index])) {
                    if (current[role] !== rows[index][role])
                        resultsModel.setProperty(index, role, rows[index][role]);
                }
            }
        } else {
            // Back to the top first, so the view builds the new rows from its real start.
            list.positionViewAtBeginning();
            resultsModel.clear();
            for (const row of rows)
                resultsModel.append(row);
            list.currentIndex = 0;
            list.positionViewAtBeginning();
        }
        syncResultMenu();
        // The form asks about one listed result: without it there is nothing left to download.
        if (downloadForm.visible && rowOf(downloadForm.videoId) < 0)
            downloadForm.close();
    }
    // The menu follows its result: the same state as the row, and gone when the result left the list.
    function syncResultMenu() {
        if (!resultMenu.targetValid)
            return;
        const index = rowOf(resultMenu.videoId);
        if (index < 0)
            closeResultMenu();
        else
            resultMenu.requested = resultsModel.get(index).requested;
    }
    function closeResultMenu() {
        resultMenu.close();
        resultMenu.videoId = "";
    }
    function openResultMenu(row, index, keyboard) {
        if (index < 0 || index >= resultsModel.count)
            return;
        const entry = resultsModel.get(index);
        list.currentIndex = index;
        resultMenu.videoId = entry.videoId;
        resultMenu.title = entry.title;
        resultMenu.requested = entry.requested;
        resultMenu.openFrom(row, list, row.width - resultMenu.implicitWidth, row.height, keyboard);
    }
    function openMenuForCurrent() {
        const row = list.currentItem;
        if (row !== null)
            openResultMenu(row, list.currentIndex, true);
    }
    function selectResult(index) {
        list.currentIndex = index;
        list.forceActiveFocus(Qt.MouseFocusReason);
    }
    function requestDownload(videoId) {
        const index = rowOf(videoId);
        if (!available || index < 0 || resultsModel.get(index).requested || onlineSearch.requesting)
            return;
        downloadForm.openFor(videoId, resultsModel.get(index).title, onlineSearch.downloadSuggestion(videoId));
    }
    function requestPreview(videoId) {
        if (available && rowOf(videoId) >= 0)
            onlineSearch.openPreview(videoId);
    }
    function moveResult(index) {
        list.currentIndex = Math.max(0, Math.min(list.count - 1, index));
        list.positionViewAtIndex(list.currentIndex, ListView.Contain);
    }
    // What the list does not do by itself: the ends and whole screens. Enter does nothing, so nothing is downloaded by accident.
    function resultKeyPressed(event) {
        const entry = list.currentItem;
        const screen = Math.max(1, Math.floor(list.height / (entry !== null ? entry.height : 60)));
        event.accepted = true;
        if (event.key === Qt.Key_Home)
            moveResult(0);
        else if (event.key === Qt.Key_End)
            moveResult(list.count - 1);
        else if (event.key === Qt.Key_PageDown)
            moveResult(list.currentIndex + screen);
        else if (event.key === Qt.Key_PageUp)
            moveResult(list.currentIndex - screen);
        else if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier)))
            openMenuForCurrent();
        else
            event.accepted = false;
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
            visible: root.resultsModel.count > 0
            Layout.fillWidth: true
            // One row is all the page asks for: the list takes the rest of the height and is the only scroller.
            Layout.fillHeight: true
            Layout.minimumHeight: 60
            Layout.preferredHeight: 60
            clip: true
            cacheBuffer: 0
            boundsBehavior: Flickable.StopAtBounds
            activeFocusOnTab: true
            keyNavigationEnabled: true
            model: root.resultsModel
            ScrollBar.vertical: AccessibleScrollBar {
                contract: root.contract
            }
            Keys.onPressed: event => root.resultKeyPressed(event)
            Accessible.role: Accessible.List
            Accessible.name: searchText.resultsName
            delegate: SearchResultRow {
                id: row
                required property int index
                required property var model
                objectName: "search-row-" + model.videoId
                width: list.width
                contract: root.contract
                number: index + 1
                title: model.title
                channel: model.channel
                durationText: model.durationText
                requested: model.requested
                hasLyricsPage: model.hasLyricsPage
                downloadEnabled: !model.requested && root.available && !root.onlineSearch.requesting
                previewEnabled: root.available
                highlighted: ListView.isCurrentItem && list.activeFocus
                cursorFocused: highlighted
                onClicked: root.selectResult(index)
                onDownloadRequested: root.requestDownload(model.videoId)
                onPreviewRequested: root.requestPreview(model.videoId)
                onContextMenuRequested: opener => root.openResultMenu(opener, index, false)
            }
        }
        // While the list is hidden this keeps the header and the bar at the top of the page.
        Item {
            Layout.fillHeight: true
            visible: !list.visible
        }
    }
    SearchDownloadDialog {
        id: downloadForm
        contract: root.contract
        onlineSearch: root.onlineSearch
        playlists: root.playlists
        onClosed: {
            if (root.visible && list.visible)
                list.forceActiveFocus(Qt.OtherFocusReason);
        }
    }
    SearchResultMenu {
        id: resultMenu
        objectName: "search-result-menu"
        contract: root.contract
        controlId: "search"
        available: root.available
        requesting: root.available && root.onlineSearch.requesting === true
        onDownloadRequested: root.requestDownload(videoId)
        onPreviewRequested: root.requestPreview(videoId)
    }
}
