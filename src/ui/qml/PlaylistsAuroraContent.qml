pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// The playlists page of the Aurora workspace: the header with Save queue as playlist and New playlist, the chooser on
// the left and the card of the open list on the right, with its tracks. The two lists scroll side by side; the page
// only scrolls when not even the header, the top of the card and one track fit. PlaylistsPanel keeps the state and
// the rules; this item draws them and owns the menus and the dialogs.
Item {
    id: root
    objectName: "playlists-aurora-content"
    required property var panel
    readonly property ShellUiContract contract: panel.contract
    readonly property var playlists: panel.playlists
    readonly property var selected: panel.selectedPlaylist
    readonly property string selectedName: selected !== null ? String(selected.name) : ""
    readonly property bool selectedVisible: selected !== null && selected.visibleToRoom === true
    readonly property int playlistCount: playlists !== null && panel.ready ? playlists.playlists.length : 0
    // Without a catalog the recovery notice takes the place of the chooser and the card.
    readonly property bool chooserShown: panel.ready && playlistCount > 0
    readonly property bool saveRecovery: playlists !== null && playlists.canRetrySave === true
    readonly property bool loadRecovery: playlists !== null && !panel.ready && !panel.busy
    readonly property bool recoveryShown: playlists !== null && (saveRecovery || playlists.hasPendingChange === true || loadRecovery)
    readonly property int trackMenuIndex: panel.entryIndex(trackMenu.entryId)
    // The row of the menu track in the list the page draws.
    readonly property int trackMenuRow: panel.entryRow(trackMenu.entryId)
    // A missing file can be pointed to its new place: the row button and the menu item follow the same rule.
    readonly property bool canLocate: panel.canEdit && playlists !== null && playlists.canReplaceFile === true
    readonly property bool blockingUiOpen: playlistMenu.visible || trackMenu.visible || recoveryMenu.visible || nameDialog.visible || deleteDialog.visible || discardDialog.visible
    // A menu item that opens something else waits for its menu to close, so the focus is back on the page first.
    property bool renamePending: false
    property bool deletePending: false
    property bool discardPending: false
    property string locatePendingId: ""
    property string deleteName: ""
    // After a deletion or a discard the focus moves on its own once the dialog is gone.
    property bool focusAfterDeletePending: false
    property bool focusRecoveryPending: false
    // The narrow window keeps the card tighter, so the header, the top of the card and one track fit without scrolling.
    readonly property real cardPadding: panel.compact ? 16 : 20
    readonly property real cardSpacing: panel.compact ? 8 : 16
    readonly property real rowHeight: 52
    // Room for the focus ring of the controls at the edges: the page viewport clips what passes it.
    readonly property real ringBleed: 2 + contract.focusRingWidth
    // The least height of the card: its padding, its header and one track.
    readonly property real cardMinimum: 2 * cardPadding + detailHeader.implicitHeight + cardSpacing + rowHeight + (feedbackLine.visible ? feedbackLine.implicitHeight + cardSpacing : 0)

    implicitWidth: 600
    // The recovery notice sits in the detail column, above the card: the gap after it is that column's spacing.
    implicitHeight: ringBleed + header.implicitHeight + (status.visible ? status.implicitHeight + column.spacing : 0) + column.spacing + (recovery.visible ? recovery.implicitHeight + detailColumn.spacing : 0) + (card.visible ? cardMinimum : (emptyState.visible ? emptyState.implicitHeight : 0))

    Accessible.role: Accessible.Pane
    Accessible.name: playlistsText.title

    NavigationText {
        id: navigationLabels
    }
    PlaylistsText {
        id: playlistsText
    }
    LibraryText {
        id: libraryText
    }
    QueueText {
        id: queueText
    }
    ControlsText {
        id: controlsText
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.topMargin: root.ringBleed
        anchors.leftMargin: root.ringBleed
        anchors.rightMargin: root.ringBleed
        spacing: root.panel.compact ? 8 : 12

        PageHeader {
            id: header
            Layout.fillWidth: true
            contract: root.contract
            eyebrow: navigationLabels.playlistsEyebrow
            title: playlistsText.title
            description: navigationLabels.playlistsDescription
            titleOnly: root.panel.compact

            AuroraButton {
                id: saveQueueButton
                contract: root.contract
                controlId: "playlist-save-queue"
                kind: AuroraButton.Tonal
                iconName: "queue"
                text: playlistsText.saveQueue
                enabled: root.panel.queueHasTracks && root.panel.canEdit
                onClicked: root.panel.openName("saveQueue")
            }
            AuroraButton {
                id: createButton
                contract: root.contract
                controlId: "playlist-create"
                kind: AuroraButton.Primary
                iconName: "plus"
                text: playlistsText.create
                enabled: root.panel.canEdit
                onClicked: root.panel.openName("create")
            }
        }
        Text {
            id: status
            objectName: "playlists-status"
            Layout.fillWidth: true
            // Close under the header: the line belongs to it.
            Layout.topMargin: 4 - column.spacing
            // The recovery notice says the same thing; the discreet line does not repeat it.
            visible: text.length > 0 && !recovery.visible
            text: root.playlists !== null ? root.playlists.statusText : ""
            textFormat: Text.PlainText
            maximumLineCount: 2
            elide: Text.ElideRight
            wrapMode: Text.WordWrap
            color: root.contract.textSecondaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            Accessible.role: Accessible.StaticText
            Accessible.name: text
            function announceResult() {
                if (root.panel.opened && !root.panel.busy && text.length > 0)
                    status.Accessible.announce(text, Accessible.Polite);
            }
            onTextChanged: {
                if (root.panel.opened)
                    Qt.callLater(announceResult);
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 16

            ListView {
                id: playlistList
                objectName: "playlists-list"
                Layout.preferredWidth: root.panel.compact ? 200 : 250
                Layout.fillHeight: true
                // The card's padding holds the ring of the track list; the chooser keeps the same room below it.
                Layout.bottomMargin: root.ringBleed
                visible: root.chooserShown
                model: root.chooserShown ? root.playlists.playlists : []
                clip: true
                cacheBuffer: 0
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: false
                // Hidden or empty, the list leaves the Tab order by its visibility.
                activeFocusOnTab: true
                Accessible.role: Accessible.List
                Accessible.name: playlistsText.savedPlaylists
                Accessible.focusable: activeFocusOnTab
                Accessible.focused: activeFocus
                ScrollBar.vertical: AccessibleScrollBar {
                    contract: root.contract
                }

                function indexOfId(id) {
                    const rows = root.chooserShown ? root.playlists.playlists : [];
                    for (let index = 0; index < rows.length; ++index) {
                        if (rows[index].id === id)
                            return index;
                    }
                    return -1;
                }
                function moveCursor(index) {
                    if (count === 0)
                        return;
                    currentIndex = Math.max(0, Math.min(index, count - 1));
                    positionViewAtIndex(currentIndex, ListView.Contain);
                }
                // The cursor follows the open list when the list changes from outside.
                function followSelection() {
                    const index = indexOfId(root.panel.selectedPlaylistId);
                    if (index >= 0)
                        currentIndex = index;
                    else if (currentIndex >= count)
                        currentIndex = count - 1;
                }
                // Selects the list of a row and, when it is the open one, opens its menu hanging from the row.
                function openMenuAt(index, keyboard) {
                    const row = itemAtIndex(index);
                    const id = root.playlists.playlists[index].id;
                    if (row === null || !root.panel.selectPlaylist(id) || root.panel.selectedPlaylistId !== id)
                        return;
                    currentIndex = index;
                    root.openPlaylistMenu(row, playlistList, 0, row.height, keyboard);
                }
                Component.onCompleted: followSelection()
                onCountChanged: followSelection()
                Connections {
                    target: root.panel
                    function onSelectedPlaylistIdChanged() {
                        playlistList.followSelection();
                    }
                }
                Keys.onPressed: event => {
                    if (count === 0)
                        return;
                    if (event.key === Qt.Key_F10 && event.modifiers === Qt.ShiftModifier) {
                        openMenuAt(currentIndex, true);
                        event.accepted = true;
                        return;
                    }
                    if (event.modifiers !== Qt.NoModifier && event.modifiers !== Qt.KeypadModifier)
                        return;
                    switch (event.key) {
                    case Qt.Key_Up:
                        moveCursor(currentIndex - 1);
                        break;
                    case Qt.Key_Down:
                        moveCursor(currentIndex + 1);
                        break;
                    case Qt.Key_Home:
                        moveCursor(0);
                        break;
                    case Qt.Key_End:
                        moveCursor(count - 1);
                        break;
                    case Qt.Key_Menu:
                        openMenuAt(currentIndex, true);
                        break;
                    case Qt.Key_Return:
                    case Qt.Key_Enter:
                    case Qt.Key_Space:
                        if (!event.isAutoRepeat && currentIndex >= 0)
                            root.panel.selectPlaylist(root.playlists.playlists[currentIndex].id);
                        break;
                    default:
                        return;
                    }
                    event.accepted = true;
                }

                delegate: ItemDelegate {
                    id: playlistRow
                    required property var modelData
                    required property int index
                    readonly property string rowId: String(modelData.id)
                    readonly property bool inRoom: modelData.visibleToRoom === true
                    readonly property bool cursorFocused: ListView.isCurrentItem && playlistList.activeFocus
                    readonly property bool highContrastSelection: root.contract.highContrast && highlighted
                    // On the selection the secondary texts take the primary ink: the secondary one falls short of 4.5:1 there.
                    readonly property color secondaryInk: {
                        if (highContrastSelection)
                            return root.contract.accentTextColor;
                        return highlighted || hovered ? root.contract.textPrimaryColor : root.contract.textSecondaryColor;
                    }
                    readonly property color nameInk: {
                        if (highContrastSelection)
                            return root.contract.accentTextColor;
                        return highlighted ? root.contract.accentColor : root.contract.textPrimaryColor;
                    }
                    objectName: "playlist-row-" + rowId
                    width: playlistList.width
                    height: 60
                    padding: 8
                    leftPadding: 8
                    rightPadding: 8
                    focusPolicy: Qt.NoFocus
                    hoverEnabled: true
                    highlighted: rowId === root.panel.selectedPlaylistId
                    Accessible.role: Accessible.ListItem
                    Accessible.name: playlistsText.rowName(String(modelData.name), Number(modelData.count), inRoom)
                    Accessible.focusable: true
                    Accessible.focused: cursorFocused
                    Accessible.selectable: true
                    Accessible.selected: highlighted
                    Accessible.onPressAction: playlistRow.choose()
                    function choose() {
                        playlistList.currentIndex = index;
                        playlistList.forceActiveFocus(Qt.MouseFocusReason);
                        root.panel.selectPlaylist(rowId);
                    }
                    onClicked: choose()
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: {
                            playlistList.forceActiveFocus(Qt.MouseFocusReason);
                            playlistList.openMenuAt(playlistRow.index, false);
                        }
                    }
                    background: Rectangle {
                        radius: root.contract.radiusControl
                        color: playlistRow.highlighted ? root.contract.selectionColor : (playlistRow.hovered ? root.contract.hoverColor : "transparent")
                        border.width: root.contract.highContrast && playlistRow.hovered && !playlistRow.highlighted ? 2 : 0
                        border.color: root.contract.textPrimaryColor
                    }
                    contentItem: RowLayout {
                        spacing: 12
                        PlaylistMosaic {
                            objectName: "playlist-row-mosaic"
                            contract: root.contract
                            size: 44
                            artworkSources: root.panel.artworkFor(playlistRow.modelData.coverPaths, root.panel.libraryRevision)
                            Layout.alignment: Qt.AlignVCenter
                        }
                        ColumnLayout {
                            spacing: 2
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignVCenter
                            Text {
                                objectName: "playlist-row-name"
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: String(playlistRow.modelData.name)
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                color: playlistRow.nameInk
                                font.family: root.contract.bodyFontFamily
                                font.pixelSize: root.contract.typeBody
                                font.weight: Font.DemiBold
                                Accessible.ignored: true
                            }
                            RowLayout {
                                spacing: 6
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Text {
                                    objectName: "playlist-row-meta"
                                    text: playlistsText.trackCount(Number(playlistRow.modelData.count))
                                    textFormat: Text.PlainText
                                    color: playlistRow.secondaryInk
                                    font.family: root.contract.bodyFontFamily
                                    font.pixelSize: root.contract.typeCaption
                                    Accessible.ignored: true
                                }
                                RowLayout {
                                    objectName: "playlist-row-room"
                                    visible: playlistRow.inRoom
                                    spacing: 4
                                    Layout.minimumWidth: 0
                                    Text {
                                        text: libraryText.subtitleSeparator
                                        textFormat: Text.PlainText
                                        color: playlistRow.secondaryInk
                                        font.family: root.contract.bodyFontFamily
                                        font.pixelSize: root.contract.typeCaption
                                        Accessible.ignored: true
                                    }
                                    ShellIcon {
                                        objectName: "playlist-row-room-icon"
                                        iconName: "people"
                                        size: 14
                                        color: playlistRow.secondaryInk
                                        Layout.alignment: Qt.AlignVCenter
                                    }
                                    Text {
                                        objectName: "playlist-row-room-text"
                                        Layout.minimumWidth: 0
                                        text: playlistsText.inRoom
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: playlistRow.secondaryInk
                                        font.family: root.contract.bodyFontFamily
                                        font.pixelSize: root.contract.typeCaption
                                        Accessible.ignored: true
                                    }
                                }
                                Item {
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                    AuroraFocusRing {
                        target: playlistRow
                        contract: root.contract
                        inside: true
                        targetRadius: root.contract.radiusControl
                        shown: playlistRow.cursorFocused
                    }
                }
            }
            ColumnLayout {
                id: detailColumn
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                spacing: 16

                AuroraNotice {
                    id: recovery
                    Layout.fillWidth: true
                    contract: root.contract
                    controlId: "playlists-recovery"
                    tone: AuroraNotice.Error
                    visible: root.recoveryShown
                    text: root.playlists !== null ? root.playlists.statusText : ""
                    primaryActionText: root.saveRecovery ? playlistsText.retrySave : (root.loadRecovery ? playlistsText.retryLoad : "")
                    primaryButton.enabled: root.panel.interactionAllowed && !root.panel.busy
                    moreShown: root.playlists !== null && root.playlists.hasPendingChange === true
                    onPrimaryTriggered: {
                        if (root.saveRecovery)
                            root.panel.retrySave();
                        else if (root.loadRecovery)
                            root.panel.retryLoad();
                    }
                    onMoreRequested: opener => recoveryMenu.openFrom(opener, opener, opener.width - recoveryMenu.implicitWidth, opener.height, recovery.moreByKeyboard)
                }
                AuroraEmptyState {
                    id: emptyState
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: 24
                    contract: root.contract
                    controlId: "playlists-empty"
                    visible: root.panel.ready && root.playlistCount === 0
                    iconName: "playlist"
                    title: playlistsText.empty
                }
                Rectangle {
                    id: card
                    objectName: "playlist-card"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: root.cardMinimum
                    visible: root.chooserShown
                    color: root.contract.surfaceColor
                    radius: 16
                    border.width: root.contract.highContrast ? 2 : 0
                    border.color: root.contract.textPrimaryColor

                    AuroraEmptyState {
                        id: noSelection
                        anchors.centerIn: parent
                        width: parent.width - 2 * root.cardPadding
                        contract: root.contract
                        controlId: "playlist-card-empty"
                        visible: root.selected === null
                        iconName: "playlist"
                        title: playlistsText.selectPlaylist
                    }
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: root.cardPadding
                        spacing: root.cardSpacing
                        visible: root.selected !== null

                        GridLayout {
                            id: detailHeader
                            objectName: "playlist-detail-header"
                            Layout.fillWidth: true
                            columns: 3
                            columnSpacing: root.panel.compact ? 16 : 20
                            rowSpacing: root.panel.compact ? 8 : 12

                            PlaylistMosaic {
                                objectName: "playlist-detail-mosaic"
                                contract: root.contract
                                size: root.panel.compact ? 72 : 112
                                artworkSources: root.panel.artworkFor(root.selected !== null ? root.selected.coverPaths : [], root.panel.libraryRevision)
                                Layout.alignment: Qt.AlignTop
                                Layout.row: 0
                                Layout.column: 0
                                Layout.rowSpan: root.panel.compact ? 1 : 2
                            }
                            ColumnLayout {
                                spacing: 4
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.alignment: Qt.AlignTop
                                Layout.row: 0
                                Layout.column: 1
                                Layout.columnSpan: 2
                                Text {
                                    objectName: "playlist-detail-eyebrow"
                                    Layout.fillWidth: true
                                    // Like the page header, the narrow window drops the eyebrow.
                                    visible: !root.panel.compact
                                    text: playlistsText.detailEyebrow
                                    textFormat: Text.PlainText
                                    font.family: root.contract.bodyFontFamily
                                    font.pixelSize: root.contract.typeEyebrow
                                    font.letterSpacing: 1.2
                                    color: root.contract.textSecondaryColor
                                }
                                Text {
                                    objectName: "playlist-detail-name"
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    text: root.selectedName
                                    textFormat: Text.PlainText
                                    font.family: root.contract.headingFontFamily
                                    font.pixelSize: root.contract.typeSection
                                    color: root.contract.textPrimaryColor
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    Accessible.role: Accessible.Heading
                                    Accessible.name: root.selectedName
                                }
                                RowLayout {
                                    spacing: 12
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    Text {
                                        objectName: "playlist-detail-meta"
                                        text: playlistsText.trackCount(root.selected !== null ? Number(root.selected.count) : 0)
                                        textFormat: Text.PlainText
                                        font.family: root.contract.bodyFontFamily
                                        font.pixelSize: root.contract.typeCaption
                                        color: root.contract.textSecondaryColor
                                    }
                                    AuroraSwitch {
                                        id: roomVisibility
                                        contract: root.contract
                                        controlId: "playlist-room-visibility"
                                        label: playlistsText.visibleToRoom
                                        text: playlistsText.visibleToRoom
                                        description: playlistsText.roomVisibilityDescription
                                        checked: root.selectedVisible
                                        enabled: root.panel.canEdit && root.selected !== null
                                        onToggled: {
                                            root.panel.setRoomVisibility(roomVisibility.checked);
                                            // The saved list, not the click, decides the state shown.
                                            roomVisibility.checked = Qt.binding(() => root.selectedVisible);
                                        }
                                    }
                                    Text {
                                        objectName: "playlist-room-visibility-label"
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        text: playlistsText.visibleToRoom
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        font.family: root.contract.bodyFontFamily
                                        font.pixelSize: root.contract.typeCaption
                                        color: root.contract.textPrimaryColor
                                        opacity: roomVisibility.opacity
                                        Accessible.ignored: true
                                        TapHandler {
                                            enabled: roomVisibility.enabled
                                            onTapped: roomVisibility.activate()
                                        }
                                    }
                                }
                            }
                            // The actions sit in the text column; in the narrow window they take the width under the smaller mosaic.
                            Flow {
                                id: actions
                                objectName: "playlist-actions"
                                spacing: 8
                                Layout.row: 1
                                Layout.column: root.panel.compact ? 0 : 1
                                Layout.columnSpan: root.panel.compact ? 2 : 1
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.preferredHeight: implicitHeight

                                AuroraButton {
                                    id: playButton
                                    contract: root.contract
                                    controlId: "playlist-play"
                                    compact: root.panel.compact
                                    kind: AuroraButton.Primary
                                    iconName: "play"
                                    text: libraryText.playNow
                                    Accessible.name: playlistsText.playName.arg(root.selectedName)
                                    description: root.panel.roomGuest ? queueText.guestLocalQueueHeld : ""
                                    enabled: root.panel.playEnabled
                                    onClicked: root.panel.playPlaylist()
                                }
                                AuroraButton {
                                    contract: root.contract
                                    controlId: "playlist-enqueue"
                                    compact: root.panel.compact
                                    // The narrow card keeps the four actions in one row: the secondary ones draw their icon only.
                                    iconOnly: root.panel.compact
                                    kind: AuroraButton.Tonal
                                    iconName: "plus"
                                    text: playlistsText.addToQueue
                                    Accessible.name: playlistsText.enqueueName.arg(root.selectedName)
                                    description: root.panel.roomGuest ? queueText.guestLocalQueueHeld : ""
                                    enabled: root.panel.canPlay && root.selected !== null && Number(root.selected.count) > 0 && !root.panel.roomGuest
                                    onClicked: root.panel.enqueueSelected()
                                }
                                AuroraButton {
                                    contract: root.contract
                                    controlId: "playlist-add-files"
                                    compact: root.panel.compact
                                    iconOnly: root.panel.compact
                                    kind: AuroraButton.Tonal
                                    iconName: "file-audio"
                                    text: playlistsText.addFiles
                                    enabled: root.panel.canEdit && root.selected !== null && root.playlists.canAddFiles === true
                                    onClicked: root.panel.addFilesToSelected()
                                }
                            }
                            AuroraIconButton {
                                id: moreButton
                                // Beside the actions, at the end of their row.
                                Layout.row: 1
                                Layout.column: 2
                                Layout.alignment: Qt.AlignTop | Qt.AlignRight
                                contract: root.contract
                                controlId: "playlist-more"
                                iconName: "more"
                                tonal: true
                                text: controlsText.moreActionsFor.arg(root.selectedName)
                                property bool pressedByPointer: false
                                onPressed: pressedByPointer = true
                                onClicked: {
                                    // A click that no pointer press began comes from the keyboard or a screen reader.
                                    const keyboard = !pressedByPointer;
                                    pressedByPointer = false;
                                    root.openPlaylistMenu(moreButton, moreButton, moreButton.width - playlistMenu.implicitWidth, moreButton.height, keyboard);
                                }
                            }
                        }
                        AuroraFeedback {
                            id: feedbackLine
                            objectName: "playlists-feedback"
                            Layout.fillWidth: true
                            contract: root.contract
                            maximumWidth: detailHeader.width
                            text: root.panel.feedbackText
                            tone: root.panel.feedbackProblem ? AuroraFeedback.Error : AuroraFeedback.Success
                        }
                        ListView {
                            id: entryList
                            objectName: "playlist-entries"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: root.rowHeight
                            visible: count > 0
                            model: root.panel.entriesModel
                            clip: true
                            cacheBuffer: 0
                            boundsBehavior: Flickable.StopAtBounds
                            keyNavigationEnabled: false
                            // Empty, the list hides and leaves the Tab order by its visibility.
                            activeFocusOnTab: true
                            Accessible.role: Accessible.List
                            Accessible.name: playlistsText.tracks
                            Accessible.focusable: activeFocusOnTab
                            Accessible.focused: activeFocus
                            ScrollBar.vertical: AccessibleScrollBar {
                                contract: root.contract
                            }

                            function moveCursor(index) {
                                if (count === 0)
                                    return;
                                currentIndex = Math.max(0, Math.min(index, count - 1));
                                positionViewAtIndex(currentIndex, ListView.Contain);
                            }
                            function openCurrentMenu() {
                                if (currentIndex < 0 || currentItem === null)
                                    return;
                                root.openTrackMenu(currentItem, currentIndex, true);
                            }
                            Connections {
                                target: root.panel
                                function onEntriesReset() {
                                    entryList.currentIndex = entryList.count > 0 ? 0 : -1;
                                    entryList.positionViewAtBeginning();
                                }
                            }
                            Keys.onPressed: event => {
                                if (count === 0)
                                    return;
                                if (event.key === Qt.Key_F10 && event.modifiers === Qt.ShiftModifier) {
                                    openCurrentMenu();
                                    event.accepted = true;
                                    return;
                                }
                                if (event.modifiers !== Qt.NoModifier && event.modifiers !== Qt.KeypadModifier)
                                    return;
                                const page = Math.max(1, Math.floor(height / root.rowHeight));
                                switch (event.key) {
                                case Qt.Key_Up:
                                    moveCursor(currentIndex - 1);
                                    break;
                                case Qt.Key_Down:
                                    moveCursor(currentIndex + 1);
                                    break;
                                case Qt.Key_Home:
                                    moveCursor(0);
                                    break;
                                case Qt.Key_End:
                                    moveCursor(count - 1);
                                    break;
                                case Qt.Key_PageUp:
                                    moveCursor(currentIndex - page);
                                    break;
                                case Qt.Key_PageDown:
                                    moveCursor(currentIndex + page);
                                    break;
                                case Qt.Key_Menu:
                                    openCurrentMenu();
                                    break;
                                case Qt.Key_Return:
                                case Qt.Key_Enter:
                                    if (!event.isAutoRepeat && currentIndex >= 0)
                                        root.panel.playEntry(currentIndex);
                                    break;
                                default:
                                    return;
                                }
                                event.accepted = true;
                            }

                            delegate: PlaylistEntryRow {
                                id: entryRow
                                required property int index
                                required property var model
                                readonly property string entryId: String(model.entryId)
                                objectName: "playlist-entry-" + entryId
                                title: String(model.title)
                                artist: String(model.artist)
                                path: String(model.path)
                                available: model.available === true
                                width: entryList.width
                                contract: root.contract
                                number: index + 1
                                cursorFocused: ListView.isCurrentItem && entryList.activeFocus
                                canMoveUp: root.panel.canEdit && index > 0
                                canMoveDown: root.panel.canEdit && index < entryList.count - 1
                                canLocate: root.canLocate
                                onClicked: {
                                    entryList.currentIndex = index;
                                    entryList.forceActiveFocus(Qt.MouseFocusReason);
                                }
                                onActivated: root.panel.playEntry(index)
                                onMoveUpRequested: root.panel.moveEntry(entryId, -1)
                                onMoveDownRequested: root.panel.moveEntry(entryId, 1)
                                onLocateRequested: root.panel.locateEntry(entryId)
                                onMoreRequested: opener => root.openTrackMenu(entryRow, index, entryRow.moreByKeyboard)
                                onContextMenuRequested: opener => root.openTrackMenu(entryRow, index, false)
                            }
                        }
                        AuroraEmptyState {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            contract: root.contract
                            controlId: "playlist-entries-empty"
                            visible: entryList.count === 0
                            iconName: "playlist"
                            title: playlistsText.emptyPlaylist
                        }
                    }
                }
                Item {
                    // Keeps the notice and the empty state at the top when the card is not there.
                    Layout.fillHeight: true
                    visible: !card.visible
                }
            }
        }
    }

    PlaylistMenu {
        id: playlistMenu
        contract: root.contract
        playlistName: root.selectedName
        hasTracks: root.selected !== null && Number(root.selected.count) > 0
        queueHasTracks: root.panel.queueHasTracks
        canEdit: root.panel.canEdit
        canPlay: root.panel.canPlay
        openingEnabled: root.panel.openingEnabled
        roomGuest: root.panel.roomGuest
        onPlayRequested: root.panel.playPlaylist()
        onEnqueueRequested: root.panel.enqueueSelected()
        onAddQueueRequested: root.panel.addQueueToSelected()
        onRenameRequested: root.renamePending = true
        onDeleteRequested: root.deletePending = true
        onClosed: {
            if (root.renamePending) {
                root.renamePending = false;
                root.panel.openName("rename");
            }
            if (root.deletePending) {
                root.deletePending = false;
                root.panel.requestDelete();
            }
        }
    }
    PlaylistTrackMenu {
        id: trackMenu
        contract: root.contract
        controlId: "playlist-track"
        first: root.trackMenuIndex === 0
        last: root.playlists !== null && root.trackMenuIndex === root.playlists.entries.length - 1
        canEdit: root.panel.canEdit
        canLocate: root.canLocate
        canPlay: root.panel.canPlay
        openingEnabled: root.panel.openingEnabled
        roomGuest: root.panel.roomGuest
        songEdit: root.panel.songEdit
        onPlayRequested: root.panel.playEntry(root.trackMenuRow)
        onEnqueueRequested: root.panel.enqueueEntryAt(root.trackMenuRow)
        onMoveRequested: offset => root.panel.moveEntry(trackMenu.entryId, offset)
        onRemoveRequested: root.panel.removeEntry(trackMenu.entryId)
        onLocateRequested: root.locatePendingId = trackMenu.entryId
        onClosed: {
            const pending = root.locatePendingId;
            root.locatePendingId = "";
            trackMenu.entryId = "";
            if (pending.length > 0)
                root.panel.locateEntry(pending);
        }
    }
    AuroraMenu {
        id: recoveryMenu
        objectName: "playlists-recovery-menu"
        contract: root.contract
        implicitWidth: 248
        onClosed: {
            if (root.discardPending) {
                root.discardPending = false;
                root.openDiscardDialog();
            }
        }
        AuroraMenuItem {
            contract: root.contract
            controlId: "playlists-recovery-menu-reload"
            iconName: "retry"
            text: playlistsText.reloadFromDisk
            enabled: root.panel.interactionAllowed && !root.panel.busy
            onTriggered: {
                if (enabled)
                    root.panel.reloadFromDisk();
            }
        }
        AuroraMenuItem {
            contract: root.contract
            controlId: "playlists-recovery-menu-discard"
            iconName: "trash"
            text: playlistsText.discardEdit
            danger: true
            enabled: root.panel.canAbandonPending
            onTriggered: {
                if (enabled)
                    root.discardPending = true;
            }
        }
    }

    PlaylistNameDialog {
        id: nameDialog
        contract: root.contract
        controlId: "playlist-name-dialog"
        heading: root.panel.nameDialogTitle
        label: playlistsText.name
        advice: playlistsText.nameAdvice(root.panel.nameMode)
        confirmText: playlistsText.save
        closesOnAccept: false
        confirmEnabled: root.panel.nameTargetCurrent
        errorText: root.nameError()
        onNameAccepted: name => {
            if (root.panel.submitName(name))
                nameDialog.close();
        }
        onClosed: {
            root.panel.nameTarget = null;
            root.panel.nameOwner = null;
            root.panel.nameMode = "";
            root.panel.nameRejected = false;
            root.panel.nameSubmitted = false;
        }
    }
    AuroraConfirmDialog {
        id: deleteDialog
        contract: root.contract
        controlId: "playlist-delete-dialog"
        question: playlistsText.deleteQuestion(root.deleteName)
        consequence: playlistsText.deleteAdvice
        confirmText: playlistsText.deletePlaylist
        destructive: true
        closesOnConfirm: false
        confirmEnabled: root.panel.deleteTargetCurrent
        errorText: root.deleteError()
        onConfirmed: {
            if (!root.panel.confirmDelete())
                return;
            // The list is gone: the focus goes to the chooser or to New playlist, not back to its menu.
            deleteDialog.previousFocus = null;
            root.focusAfterDeletePending = true;
            deleteDialog.close();
        }
        onClosed: {
            if (root.focusAfterDeletePending) {
                root.focusAfterDeletePending = false;
                Qt.callLater(root.focusAfterDelete);
            }
            root.panel.deleteTarget = null;
            root.panel.deleteOwner = null;
            root.panel.deleteRejected = false;
            root.panel.deleteSubmitted = false;
        }
    }
    AuroraConfirmDialog {
        id: discardDialog
        contract: root.contract
        controlId: "playlist-discard-dialog"
        question: playlistsText.confirmDiscard
        consequence: playlistsText.discardAdvice
        confirmText: playlistsText.confirmDiscardAction
        destructive: true
        closesOnConfirm: false
        confirmEnabled: root.panel.abandonTargetCurrent
        onConfirmed: {
            if (!root.panel.abandonTargetCurrent)
                return;
            root.panel.abandonOwner.discardUnsavedChange();
            // Accepted or not, the notice says what happened: the focus goes to it.
            discardDialog.previousFocus = null;
            root.focusRecoveryPending = true;
            discardDialog.close();
        }
        onClosed: {
            if (root.focusRecoveryPending) {
                root.focusRecoveryPending = false;
                Qt.callLater(root.focusRecovery);
            }
            root.panel.abandonOwner = null;
        }
    }

    function nameError() {
        if (root.panel.nameOwner === null)
            return "";
        if (!root.panel.nameTargetCurrent && !root.panel.nameSubmitted)
            return playlistsText.selectionChanged;
        return root.panel.nameRejected ? playlistsText.editRejected : "";
    }
    function deleteError() {
        if (root.panel.deleteOwner === null)
            return "";
        if (!root.panel.deleteTargetCurrent && !root.panel.deleteSubmitted)
            return playlistsText.selectionChanged;
        return root.panel.deleteRejected ? playlistsText.deleteRejected : "";
    }
    function openPlaylistMenu(anchor, target, x, y, keyboard) {
        if (root.selected === null)
            return;
        playlistMenu.openFrom(anchor, target, x, y, keyboard);
    }
    function openTrackMenu(row, index, keyboard) {
        if (row === null || index < 0 || index >= root.panel.entriesModel.count)
            return;
        const entry = root.panel.entriesModel.get(index);
        entryList.currentIndex = index;
        trackMenu.entryId = entry.entryId;
        trackMenu.title = entry.title;
        trackMenu.available = entry.available;
        trackMenu.filePath = entry.path;
        trackMenu.openFrom(row, entryList, row.width - trackMenu.implicitWidth, row.height, keyboard);
    }
    // The track menu closes when its entry leaves the open playlist.
    function syncTrackMenu() {
        if (trackMenu.entryId.length > 0 && root.panel.entryIndex(trackMenu.entryId) < 0) {
            trackMenu.entryId = "";
            trackMenu.close();
        }
    }
    function closeMenus() {
        root.renamePending = false;
        root.deletePending = false;
        root.locatePendingId = "";
        trackMenu.entryId = "";
        playlistMenu.close();
        trackMenu.close();
    }
    function focusAfterDelete() {
        if (!root.panel.opened)
            return;
        if (playlistList.visible && playlistList.count > 0)
            playlistList.forceActiveFocus(Qt.TabFocusReason);
        else if (createButton.enabled)
            createButton.forceActiveFocus(Qt.TabFocusReason);
    }
    function focusRecovery() {
        if (!root.panel.opened || !root.panel.interactionAllowed)
            return;
        if (recovery.visible && recovery.primaryButton.visible && recovery.primaryButton.enabled)
            recovery.primaryButton.forceActiveFocus(Qt.TabFocusReason);
        else
            focusInitial();
    }
    function focusInitial() {
        if (focusSaveRecovery())
            return;
        if (root.loadRecovery && recovery.primaryButton.visible && recovery.primaryButton.enabled)
            recovery.primaryButton.forceActiveFocus(Qt.TabFocusReason);
        else if (playlistList.visible && playlistList.count > 0)
            playlistList.forceActiveFocus(Qt.TabFocusReason);
        else
            createButton.forceActiveFocus(Qt.TabFocusReason);
    }
    function focusSaveRecovery(): bool {
        if (!root.saveRecovery || !recovery.visible || !recovery.primaryButton.visible || !recovery.primaryButton.enabled)
            return false;
        recovery.primaryButton.forceActiveFocus(Qt.TabFocusReason);
        return true;
    }
    function openNameDialog() {
        nameDialog.name = root.panel.nameMode === "rename" && root.panel.nameTarget !== null ? root.panel.nameTarget.name : "";
        nameDialog.open();
    }
    function openDeleteDialog() {
        root.deleteName = root.panel.deleteTarget !== null ? root.panel.deleteTarget.name : "";
        deleteDialog.open();
    }
    function openDiscardDialog() {
        if (!root.panel.opened || !root.panel.canAbandonPending)
            return;
        root.panel.abandonOwner = root.playlists;
        discardDialog.open();
    }
    // A dialog closed by leaving the page gives the focus back to nothing: the page it came from is gone.
    function closeEditDialogs() {
        nameDialog.previousFocus = null;
        deleteDialog.previousFocus = null;
        nameDialog.close();
        deleteDialog.close();
    }
    function closeAbandonDialog() {
        if (discardDialog.visible)
            discardDialog.close();
    }
    function closeDialogs() {
        root.focusAfterDeletePending = false;
        root.focusRecoveryPending = false;
        root.discardPending = false;
        closeMenus();
        recoveryMenu.close();
        closeEditDialogs();
        discardDialog.previousFocus = null;
        discardDialog.close();
    }
}
