pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// ADR-0019: the permanent library page, opening in List view. Only confirmed records appear; removing touches
// the catalog alone. The header, the bar and the feedback line stay fixed: the list (or the grid) fills the rest
// of the page and is the only thing that scrolls.
PageSurface {
    id: root
    NavigationText {
        id: navigationLabels
    }
    LibraryText {
        id: libraryText
    }
    objectName: "library-panel"
    required property ShellUiContract contract
    property var library: null
    property var playlists: null
    property var songEdit: null
    // The narrow window: a title-only header, no columns header, no album column and rows of 52.
    property bool compact: false
    // Whether the player is playing now: the wave and the badge of the current track need it.
    property bool playbackPlaying: false
    // False while a file chooser or a locate is open, or the app is leaving.
    property bool openingEnabled: true
    signal queueRequested
    signal openAudioRequested(Item opener)
    // The last confirmation or failure of an action, and whether it was a failure.
    property string notice: ""
    property bool noticeProblem: false
    // The see-queue button shows only after a track was added to the queue.
    property bool seeQueueShown: false
    // After a locate request, the binding's own outcome is shown.
    property bool showStatus: false
    // ADR-0019: the library opens in List; Covers is the alternative.
    property bool showCovers: false
    // After a confirmed removal the focus goes where the row's place went; it waits for the catalog's own change.
    property bool removeFocusArmed: false
    property int removeFocusTotal: 0
    readonly property bool ready: library !== null && library.ready
    readonly property int total: library !== null ? library.count : 0
    readonly property int visibleTotal: library !== null ? library.visibleCount : 0
    readonly property bool filtered: library !== null && library.filterText.trim().length > 0
    readonly property string artworkBase: library !== null ? library.artworkBase : ""
    readonly property string playingId: library !== null ? library.playingRecordId : ""
    readonly property bool retryNeeded: library !== null && library.statusProblem && library.statusText.length > 0 && (!ready || library.canRetrySave)
    readonly property bool loadingShown: library !== null && !ready && !retryNeeded && library.statusText.length > 0
    readonly property bool statusFeedback: showStatus && !retryNeeded && library !== null && library.statusText.length > 0
    readonly property string feedbackText: statusFeedback ? library.statusText : notice
    readonly property bool feedbackProblem: statusFeedback ? library.statusProblem : noticeProblem
    readonly property Item activeView: showCovers ? grid : list
    // The tracks marked for a batch action.
    readonly property LibrarySelection selection: LibrarySelection {
        model: root.library !== null ? root.library.model : null
    }
    embedded: true
    padding: 0
    focus: true
    onTotalChanged: {
        if (removeFocusArmed && !actions.removing)
            Qt.callLater(root.settleFocusAfterRemove);
    }
    blockingUiOpen: actions.open || selectionBar.open
    onSurfaceOpened: {
        if (ready && total > 0)
            filterField.input.forceActiveFocus(Qt.TabFocusReason);
        else if (retryNotice.visible)
            retryNotice.primaryButton.forceActiveFocus(Qt.TabFocusReason);
    }
    onClosed: {
        actions.dismiss();
        selectionBar.close();
        selection.end();
        removeFocusArmed = false;
        notice = "";
        seeQueueShown = false;
        if (library !== null)
            library.cancelLocate();
    }

    function selectItem(view, index) {
        view.currentIndex = index;
        view.forceActiveFocus(Qt.MouseFocusReason);
    }
    // A click that marks a track: Shift marks from the last one clicked.
    function mark(view, index, recordId, modifiers) {
        selectItem(view, index);
        if (modifiers & Qt.ShiftModifier)
            selection.extendTo(recordId);
        else
            selection.toggle(recordId);
    }
    // The list takes the focus, so the keyboard marks the current track at once.
    function beginSelection() {
        selection.begin();
        const view = showCovers ? grid : list;
        view.currentIndex = Math.max(0, view.currentIndex);
        view.forceActiveFocus(Qt.TabFocusReason);
    }
    // False when there was no selection to end.
    function endSelection(): bool {
        if (!selection.active)
            return false;
        selectionBar.close();
        selection.end();
        if (visible)
            activeView.forceActiveFocus(Qt.OtherFocusReason);
        return true;
    }
    function toggleCurrent() {
        const item = currentEntry();
        if (item !== null)
            selection.toggle(item.model.recordId);
    }
    // A missing file or a busy file chooser cannot play: nothing happens and no failure is shown for it.
    function playNow(recordId, available) {
        actions.playNow(recordId, available);
    }
    function enqueue(recordId, title) {
        actions.enqueue(recordId, title);
    }
    function locate(recordId) {
        actions.locate(recordId);
    }
    function showTrackMenu(view, index, recordId, title, available, opener, x, y, keyboard) {
        view.currentIndex = index;
        actions.openMenu(opener, view, x, y, keyboard, recordId, title, available);
    }
    // A menu opened from a button hangs from the button's right edge, so it stays inside the window.
    function showMenuFromButton(view, index, recordId, title, available, opener, keyboard) {
        showTrackMenu(view, index, recordId, title, available, opener, opener.width - actions.menuWidth, opener.height, keyboard);
    }
    // A card of the grid: the keyboard flag is the one the card read from what asked for the menu.
    function showCardMenu(cell, card, opener, x, y) {
        showTrackMenu(grid, cell.index, cell.model.recordId, cell.model.title, cell.model.available, opener, x, y, card.contextMenuByKeyboard);
    }
    // The current row of the list or the grid: the keyboard acts on it.
    function currentEntry() {
        const item = showCovers ? grid.currentItem : list.currentItem;
        // The delegates declare `model` themselves; the view only knows them as items.
        // qmllint disable missing-property
        return item !== null && item.model !== undefined && item.model.recordId !== undefined ? item : null;
        // qmllint enable missing-property
    }
    function playCurrent(event) {
        event.accepted = true;
        if (selection.active) {
            toggleCurrent();
            return;
        }
        const item = currentEntry();
        if (item !== null)
            playNow(item.model.recordId, item.model.available);
    }
    function openMenuForCurrent(event) {
        event.accepted = true;
        const item = currentEntry();
        if (item === null)
            return;
        const entry = item.model;
        if (activeView === list)
            showTrackMenu(list, list.currentIndex, entry.recordId, entry.title, entry.available, item, item.actionsColumnX + item.actionsWidth - actions.menuWidth, item.height, true);
        else
            showTrackMenu(grid, grid.currentIndex, entry.recordId, entry.title, entry.available, item, item.width / 2, item.height / 2, true);
    }
    function moveCurrent(view, index) {
        view.currentIndex = Math.max(0, Math.min(view.count - 1, index));
        view.positionViewAtIndex(view.currentIndex, view === list ? ListView.Contain : GridView.Contain);
    }
    // What the views do not do by themselves: the ends, whole screens and the keyboard form of the context menu.
    function viewKeyPressed(view, event) {
        const entry = view.currentItem;
        const rowHeight = entry !== null ? entry.height : 1;
        const columns = view === grid ? Math.max(1, Math.floor((grid.width - grid.leftMargin) / grid.cellWidth)) : 1;
        const screen = Math.max(1, Math.floor(view.height / (view === grid ? grid.cellHeight : rowHeight))) * columns;
        event.accepted = true;
        if (event.key === Qt.Key_Home)
            moveCurrent(view, 0);
        else if (event.key === Qt.Key_End)
            moveCurrent(view, view.count - 1);
        else if (event.key === Qt.Key_PageDown)
            moveCurrent(view, view.currentIndex + screen);
        else if (event.key === Qt.Key_PageUp)
            moveCurrent(view, view.currentIndex - screen);
        else if (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))
            openMenuForCurrent(event);
        else if (selection.active && event.key === Qt.Key_Space && !event.isAutoRepeat)
            toggleCurrent();
        else if (selection.active && event.key === Qt.Key_Escape)
            endSelection();
        else if (selection.active && event.key === Qt.Key_A && event.modifiers === Qt.ControlModifier)
            selection.markAll();
        else
            event.accepted = false;
    }
    // A removal that the binding finished without changing the catalog (the save failed) must not claim the focus
    // at some later, unrelated change of the count.
    function disarmWhenNothingLanded() {
        if (removeFocusArmed && library !== null && !library.hasPendingChange && total === removeFocusTotal)
            removeFocusArmed = false;
    }
    // Where the focus goes once the confirmation closes: the row that took the removed row's place, the filter when
    // the filtered list emptied, or the empty state's action when the catalog did.
    function settleFocusAfterRemove() {
        if (removeFocusArmed && total !== removeFocusTotal)
            removeFocusArmed = false;
        if (!visible)
            return;
        const emptyState = libraryEmpty.item as AuroraEmptyState;
        if (ready && total === 0 && emptyState !== null)
            emptyState.primaryButton.forceActiveFocus(Qt.OtherFocusReason);
        else if (ready && total > 0 && visibleTotal === 0)
            filterField.input.forceActiveFocus(Qt.OtherFocusReason);
        else
            activeView.forceActiveFocus(Qt.OtherFocusReason);
    }
    function retryFromNotice() {
        if (library.canRetrySave)
            library.retrySave();
        else
            library.retryLoad();
    }

    // The record of a view's current entry, or none.
    function currentRecordId(view) {
        const item = view.currentItem;
        // The delegates declare `model` themselves; the view only knows them as items.
        // qmllint disable missing-property
        if (item === null || item.model === undefined || item.model.recordId === undefined)
            return "";
        return item.model.recordId;
        // qmllint enable missing-property
    }
    // Makes the entry of a record current again, and shows it.
    function restoreCurrent(view, recordId) {
        if (recordId.length === 0 || library === null)
            return;
        const row = library.model.rowOf(recordId);
        if (row < 0)
            return;
        view.currentIndex = row;
        view.positionViewAtIndex(row, view === list ? ListView.Contain : GridView.Contain);
    }
    // The current record of each view while the model resets.
    property string listResetId: ""
    property string gridResetId: ""

    Connections {
        target: root.library
        function onHasPendingChangeChanged() {
            Qt.callLater(root.disarmWhenNothingLanded);
        }
    }
    // A filter change that splits into too many blocks resets the model (LibraryListModel): each view finds its
    // current record again by id, so the list does not jump while that record still matches.
    Connections {
        target: root.library !== null ? root.library.model : null
        function onModelAboutToBeReset() {
            root.listResetId = root.currentRecordId(list);
            root.gridResetId = root.currentRecordId(grid);
        }
        function onModelReset() {
            root.restoreCurrent(list, root.listResetId);
            root.restoreCurrent(grid, root.gridResetId);
        }
    }

    background: Rectangle {
        color: root.contract.canvasColor
    }
    contentItem: ColumnLayout {
        spacing: root.contract.spacingUnit * 2
        Accessible.role: Accessible.Pane
        Accessible.name: navigationLabels.library

        PageHeader {
            Layout.fillWidth: true
            contract: root.contract
            editorial: true
            titleOnly: root.compact
            eyebrow: navigationLabels.libraryEyebrow
            title: navigationLabels.library
            description: navigationLabels.libraryDescription
            legacyTitleSize: root.contract.typeSection
        }
        Text {
            objectName: "library-status"
            Layout.fillWidth: true
            visible: root.loadingShown
            text: root.library !== null ? root.library.statusText : ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: root.contract.textSecondaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeBody
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.ready && root.total > 0
            spacing: root.contract.spacingUnit * 2
            AuroraTextField {
                id: filterField
                Layout.fillWidth: true
                Layout.maximumWidth: 420
                Layout.alignment: Qt.AlignVCenter
                contract: root.contract
                controlId: "library-filter"
                label: libraryText.filterName
                leadingIconName: "search"
                placeholderText: libraryText.filterPlaceholder
                text: root.library !== null ? root.library.filterText : ""
                Connections {
                    target: filterField.input
                    function onTextEdited() {
                        root.removeFocusArmed = false;
                        root.library.filterText = filterField.text;
                    }
                }
            }
            Text {
                objectName: "library-count"
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: libraryText.countLine(root.visibleTotal, root.total, root.filtered)
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.contract.textSecondaryColor
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeCaption
            }
            AuroraButton {
                id: selectButton
                Layout.alignment: Qt.AlignVCenter
                visible: !root.selection.active
                contract: root.contract
                controlId: "library-select"
                kind: AuroraButton.Quiet
                compact: true
                text: libraryText.select
                onClicked: root.beginSelection()
            }
            AuroraSegmented {
                id: viewChoice
                Layout.alignment: Qt.AlignVCenter
                contract: root.contract
                controlId: "library-view"
                label: libraryText.viewChoice
                options: [libraryText.listView, libraryText.coversView]
                onActivated: index => root.showCovers = index === 1
                Binding {
                    target: viewChoice
                    property: "currentIndex"
                    value: root.showCovers ? 1 : 0
                }
            }
        }
        LibrarySelectionBar {
            id: selectionBar
            Layout.fillWidth: true
            contract: root.contract
            selection: root.selection
            library: root.library
            playlists: root.playlists
            songEdit: root.songEdit
            onNoticeRequested: (text, problem, offerQueue) => {
                root.showStatus = false;
                root.notice = text;
                root.noticeProblem = problem;
                root.seeQueueShown = offerQueue;
            }
            onFinished: root.activeView.forceActiveFocus(Qt.OtherFocusReason)
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.feedbackText.length > 0 || root.seeQueueShown
            spacing: root.contract.spacingUnit * 2
            AuroraFeedback {
                objectName: "library-feedback"
                Layout.alignment: Qt.AlignVCenter
                contract: root.contract
                text: root.feedbackText
                tone: root.feedbackProblem ? AuroraFeedback.Error : AuroraFeedback.Success
            }
            AuroraButton {
                id: seeQueue
                Layout.alignment: Qt.AlignVCenter
                visible: root.seeQueueShown
                contract: root.contract
                controlId: "library-see-queue"
                kind: AuroraButton.Quiet
                compact: true
                text: navigationLabels.seeQueue
                onClicked: root.queueRequested()
            }
            Item {
                Layout.fillWidth: true
            }
        }
        AuroraNotice {
            id: retryNotice
            Layout.fillWidth: true
            visible: root.retryNeeded
            contract: root.contract
            controlId: "library-status-notice"
            tone: AuroraNotice.Error
            text: root.library !== null ? root.library.statusText : ""
            primaryActionText: libraryText.retryAction(root.library !== null && root.library.canRetrySave, root.library !== null && !root.library.busy)
            onPrimaryTriggered: root.retryFromNotice()
        }
        // The empty states exist only with a library: the frozen fixture shows its own and shares the ids inside.
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: libraryEmpty.implicitHeight
            visible: root.ready && root.total === 0
            Loader {
                id: libraryEmpty
                anchors.centerIn: parent
                width: Math.min(parent.width, 480)
                active: root.library !== null
                sourceComponent: AuroraEmptyState {
                    contract: root.contract
                    controlId: "library-empty"
                    iconName: "library"
                    title: libraryText.emptyTitle
                    hint: libraryText.emptyAdvice
                    primaryActionText: root.contract.openAudioText
                    primaryButton.enabled: root.openingEnabled
                    onPrimaryTriggered: root.openAudioRequested(primaryButton)
                }
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: noMatches.implicitHeight
            visible: root.ready && root.total > 0 && root.visibleTotal === 0
            Loader {
                id: noMatches
                anchors.centerIn: parent
                width: Math.min(parent.width, 480)
                active: root.library !== null
                sourceComponent: AuroraEmptyState {
                    contract: root.contract
                    controlId: "library-no-matches"
                    iconName: "search"
                    title: libraryText.noMatches.arg(root.library !== null ? root.library.filterText.trim() : "")
                }
            }
        }
        // The header of the columns reads the same measures as the rows (AuroraTrackColumns).
        Item {
            id: columns
            objectName: "library-columns"
            AuroraTrackColumns {
                id: measures
                width: columns.width
                compact: root.compact
            }
            Layout.fillWidth: true
            Layout.preferredHeight: numberHeader.implicitHeight
            visible: root.ready && root.visibleTotal > 0 && !root.showCovers && !root.compact
            HeaderText {
                id: numberHeader
                objectName: "library-column-0"
                x: measures.sidePadding
                width: measures.numberWidth
                horizontalAlignment: Text.AlignHCenter
                text: libraryText.numberHeader
            }
            HeaderText {
                objectName: "library-column-1"
                x: measures.titleX
                width: measures.titleWidth
                text: libraryText.trackHeader
            }
            HeaderText {
                objectName: "library-column-2"
                x: measures.albumX
                width: measures.albumWidth
                visible: !root.compact
                text: libraryText.albumHeader
            }
            HeaderText {
                objectName: "library-column-3"
                x: measures.durationX
                width: measures.durationWidth
                horizontalAlignment: Text.AlignRight
                text: libraryText.timeHeader
            }
        }
        ListView {
            id: list
            objectName: "library-list"
            visible: root.ready && root.visibleTotal > 0 && !root.showCovers
            Layout.fillWidth: true
            Layout.fillHeight: true
            // One row is all the page asks for: the list takes the rest of the height and is the only scroller.
            Layout.preferredHeight: root.compact ? 52 : 56
            clip: true
            reuseItems: true
            cacheBuffer: 0
            boundsBehavior: Flickable.StopAtBounds
            activeFocusOnTab: true
            keyNavigationEnabled: true
            model: root.library !== null ? root.library.model : null
            ScrollBar.vertical: AccessibleScrollBar {
                contract: root.contract
            }
            Keys.onReturnPressed: event => root.playCurrent(event)
            Keys.onEnterPressed: event => root.playCurrent(event)
            Keys.onMenuPressed: event => root.openMenuForCurrent(event)
            Keys.onPressed: event => root.viewKeyPressed(list, event)
            Accessible.role: Accessible.List
            Accessible.name: navigationLabels.library
            delegate: AuroraTrackRow {
                id: row
                required property int index
                required property var model
                readonly property bool isPlayingRecord: root.playingId.length > 0 && model.recordId === root.playingId
                objectName: "library-row-" + model.recordId
                width: list.width
                contract: root.contract
                number: index + 1
                title: model.title
                subtitle: model.artist.length > 0 ? model.artist : libraryText.unknownArtist
                album: model.album
                durationText: model.durationText
                artworkSource: root.artworkBase.length > 0 ? root.artworkBase + model.recordId : ""
                available: model.available
                compact: root.compact
                current: isPlayingRecord
                playing: isPlayingRecord && root.playbackPlaying
                highlighted: ListView.isCurrentItem && list.activeFocus
                cursorFocused: highlighted
                locateEnabled: root.library !== null && root.library.canLocate
                accessibleName: libraryText.rowName(model.title, model.artist, model.available)
                description: libraryText.rowDescription(model.available)
                selecting: root.selection.active
                marked: root.selection.marked.includes(model.recordId)
                markable: true
                onMarkRequested: modifiers => root.mark(list, index, model.recordId, modifiers)
                onClicked: root.selectItem(list, index)
                playEnabled: root.openingEnabled
                onActivated: root.playNow(model.recordId, model.available)
                onPlayRequested: root.playNow(model.recordId, model.available)
                onEnqueueRequested: root.enqueue(model.recordId, model.title)
                onLocateRequested: root.locate(model.recordId)
                onMoreRequested: opener => root.showMenuFromButton(list, index, model.recordId, model.title, model.available, opener, row.moreByKeyboard)
                onContextMenuRequested: opener => root.showTrackMenu(list, index, model.recordId, model.title, model.available, opener, row.actionsColumnX + row.actionsWidth - actions.menuWidth, row.height, false)
            }
        }
        GridView {
            id: grid
            objectName: "library-grid"
            readonly property real ringBleed: 2 + root.contract.focusRingWidth
            readonly property int gap: 24
            visible: root.ready && root.visibleTotal > 0 && root.showCovers
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: cellHeight
            clip: true
            reuseItems: true
            cacheBuffer: 0
            boundsBehavior: Flickable.StopAtBounds
            activeFocusOnTab: true
            keyNavigationEnabled: true
            leftMargin: ringBleed
            topMargin: ringBleed
            cellWidth: cardMetrics.coverSize + gap
            cellHeight: cardMetrics.cardHeight + gap
            model: root.library !== null ? root.library.model : null
            ScrollBar.vertical: AccessibleScrollBar {
                contract: root.contract
            }
            Keys.onReturnPressed: event => root.playCurrent(event)
            Keys.onEnterPressed: event => root.playCurrent(event)
            Keys.onMenuPressed: event => root.openMenuForCurrent(event)
            Keys.onPressed: event => root.viewKeyPressed(grid, event)
            Accessible.role: Accessible.List
            Accessible.name: navigationLabels.library
            AuroraTrackCardMetrics {
                id: cardMetrics
                contract: root.contract
            }
            delegate: Item {
                id: cell
                required property int index
                required property var model
                readonly property bool isPlayingRecord: root.playingId.length > 0 && model.recordId === root.playingId
                width: grid.cellWidth
                height: grid.cellHeight
                AuroraTrackCard {
                    id: card
                    objectName: "library-card-" + cell.model.recordId
                    contract: root.contract
                    title: cell.model.title
                    subtitle: cell.model.artist.length > 0 ? cell.model.artist : libraryText.unknownArtist
                    artworkSource: root.artworkBase.length > 0 ? root.artworkBase + cell.model.recordId : ""
                    playing: cell.isPlayingRecord && root.playbackPlaying
                    unavailableBadge: !cell.model.available
                    activateOnClick: false
                    // The grid keeps the focus: a click only makes the card the current one.
                    focusPolicy: Qt.NoFocus
                    highlighted: cell.GridView.isCurrentItem && grid.activeFocus
                    cursorFocused: highlighted
                    accessibleName: libraryText.rowName(cell.model.title, cell.model.artist, cell.model.available)
                    Accessible.description: libraryText.cardDescription(playing, cell.model.available)
                    onSelected: root.selectItem(grid, cell.index)
                    selecting: root.selection.active
                    marked: root.selection.marked.includes(cell.model.recordId)
                    markable: true
                    onMarkRequested: modifiers => root.mark(grid, cell.index, cell.model.recordId, modifiers)
                    playEnabled: root.openingEnabled
                    onActivated: root.playNow(cell.model.recordId, cell.model.available)
                    onPlayRequested: root.playNow(cell.model.recordId, cell.model.available)
                    onEnqueueRequested: root.enqueue(cell.model.recordId, cell.model.title)
                    onMoreRequested: opener => root.showCardMenu(cell, card, opener, opener.width - actions.menuWidth, opener.height)
                    onContextMenuRequested: opener => root.showCardMenu(cell, card, opener, opener.width / 2, opener.height / 2)
                }
            }
        }
    }
    component HeaderText: Text {
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeEyebrow
        font.letterSpacing: 1.2
        Accessible.ignored: true
    }
    LibraryTrackActions {
        id: actions
        contract: root.contract
        controlId: "library"
        library: root.library
        playlists: root.playlists
        songEdit: root.songEdit
        openingEnabled: root.openingEnabled
        onNoticeRequested: (text, problem, offerQueue) => {
            root.showStatus = false;
            root.notice = text;
            root.noticeProblem = problem;
            root.seeQueueShown = offerQueue;
        }
        onLocateStarted: started => {
            root.notice = "";
            root.seeQueueShown = false;
            root.showStatus = started;
        }
        onRemoveStarting: root.removeFocusTotal = root.total
        onRemoveSettled: landed => root.removeFocusArmed = landed
        onRemovalClosed: {
            root.settleFocusAfterRemove();
            root.disarmWhenNothingLanded();
        }
    }
}
