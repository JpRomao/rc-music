pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// The page as the frozen M0 fixture shows it: close button, glyph buttons and plain dialogs.
// PlaylistsPanel keeps the state and the rules; this item only draws them.
ColumnLayout {
    id: root
    objectName: "playlists-legacy-content"
    required property var panel
    NavigationText {
        id: navigationLabels
    }
    PlaylistsText {
        id: playlistsText
    }
    readonly property bool blockingUiOpen: nameDialog.visible || deleteDialog.visible || abandonDialog.visible
    spacing: root.panel.contract.spacingUnit * 2
    Accessible.role: root.panel.embedded ? Accessible.Pane : Accessible.Dialog
    Accessible.name: playlistsText.title
    PageHeader {
        Layout.fillWidth: true
        contract: root.panel.contract
        editorial: root.panel.embedded
        eyebrow: root.panel.embedded ? navigationLabels.playlistsEyebrow : ""
        title: playlistsText.title
        description: root.panel.embedded ? navigationLabels.playlistsDescription : ""
        legacyTitleSize: root.panel.contract.typeSection
    }
    RowLayout {
        Layout.fillWidth: true
        AccessibleTransportButton {
            id: createButton
            objectName: "playlist-create"
            primary: root.panel.embedded
            contract: root.panel.contract
            text: playlistsText.create
            enabled: root.panel.canEdit
            onClicked: root.panel.openName("create")
        }
        AccessibleTransportButton {
            objectName: "playlist-save-queue"
            contract: root.panel.contract
            text: playlistsText.saveQueue
            enabled: root.panel.canEdit
            onClicked: root.panel.openName("saveQueue")
        }
        Item {
            Layout.fillWidth: true
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: root.panel.embedded ? 224 : 100
        spacing: root.panel.contract.spacingUnit * 3
        ColumnLayout {
            Layout.preferredWidth: 190
            Layout.minimumWidth: 180
            Layout.fillHeight: true
            LibraryList {
                id: playlistList
                objectName: "playlists-list"
                Layout.fillWidth: true
                Layout.fillHeight: true
                model: root.panel.playlists !== null ? root.panel.playlists.playlists : []
                selectionAllowed: root.panel.canEdit
                selectedId: root.panel.selectedPlaylistId
                Accessible.name: playlistsText.savedPlaylists
                onRowActivated: rowId => root.panel.playlists.selectPlaylist(rowId)
                ScrollBar.vertical: AccessibleScrollBar {
                    contract: root.panel.contract
                }
                delegate: LibraryRow {
                    required property var modelData
                    width: playlistList.width
                    contract: root.panel.contract
                    primaryText: modelData.name
                    secondaryText: playlistsText.trackCount.arg(modelData.count)
                    primaryObjectName: "playlist-row-name"
                    editorial: root.panel.embedded
                    highlighted: root.panel.selectedPlaylistId === modelData.id
                    cursorFocused: playlistList.activeFocus && ListView.isCurrentItem
                    enabled: playlistList.selectionAllowed
                    onClicked: playlistList.activateRow(modelData.id, Qt.MouseFocusReason)
                }
                Text {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: playlistList.count === 0
                    text: playlistsText.empty
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    color: root.panel.contract.textSecondaryColor
                }
            }
            RowLayout {
                Layout.fillWidth: true
                AccessibleTransportButton {
                    objectName: "playlist-rename"
                    contract: root.panel.contract
                    text: playlistsText.rename
                    enabled: root.panel.canEdit && root.panel.selectedPlaylist !== null
                    onClicked: root.panel.openName("rename")
                }
                AccessibleTransportButton {
                    objectName: "playlist-delete"
                    contract: root.panel.contract
                    text: playlistsText.deleteAction
                    enabled: root.panel.canEdit && root.panel.selectedPlaylist !== null
                    onClicked: root.panel.requestDelete()
                }
            }
            PreferenceToggle {
                id: roomVisibility
                Layout.fillWidth: true
                contract: root.panel.contract
                controlId: "playlist-room-visibility"
                text: playlistsText.visibleToRoom
                value: root.panel.selectedPlaylist !== null && root.panel.selectedPlaylist.visibleToRoom === true
                visible: root.panel.selectedPlaylist !== null
                enabled: root.panel.canEdit && root.panel.selectedPlaylist !== null
                onValueEdited: checked => {
                    root.panel.playlists.setPlaylistVisibleToRoom(root.panel.selectedPlaylistId, checked);
                    // The saved list, not the click, decides the state shown.
                    roomVisibility.checked = Qt.binding(() => roomVisibility.value);
                }
            }
        }
        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            color: root.panel.embedded && !root.panel.contract.highContrast ? root.panel.contract.dividerColor : root.panel.contract.borderColor
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            ColumnLayout {
                // Detail header of the selected list (Aurora): eyebrow, serif name, track count.
                objectName: "playlist-detail-header"
                visible: root.panel.embedded && root.panel.selectedPlaylist !== null
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.bottomMargin: 8
                spacing: 4
                Text {
                    objectName: "playlist-detail-eyebrow"
                    Layout.fillWidth: true
                    text: playlistsText.detailEyebrow
                    textFormat: Text.PlainText
                    font.family: root.panel.contract.bodyFontFamily
                    font.pixelSize: root.panel.contract.typeEyebrow
                    font.letterSpacing: 1.2
                    color: root.panel.contract.textSecondaryColor
                }
                Text {
                    objectName: "playlist-detail-name"
                    Layout.fillWidth: true
                    text: root.panel.selectedPlaylist !== null ? root.panel.selectedPlaylist.name : ""
                    textFormat: Text.PlainText
                    font.family: root.panel.contract.headingFontFamily
                    font.pixelSize: root.panel.contract.typeSection
                    color: root.panel.contract.textPrimaryColor
                    elide: Text.ElideRight
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                }
                Text {
                    objectName: "playlist-detail-meta"
                    Layout.fillWidth: true
                    text: playlistsText.trackCount.arg(root.panel.selectedPlaylist !== null ? root.panel.selectedPlaylist.count : 0)
                    textFormat: Text.PlainText
                    font.family: root.panel.contract.bodyFontFamily
                    font.pixelSize: root.panel.contract.typeCaption
                    color: root.panel.contract.textSecondaryColor
                }
            }
            LibraryList {
                id: entryList
                objectName: "playlist-entries"
                Layout.fillWidth: true
                Layout.fillHeight: true
                model: root.panel.playlists !== null ? root.panel.playlists.entries : []
                selectionAllowed: root.panel.canEdit
                selectedId: root.panel.selectedEntryId
                Accessible.name: playlistsText.tracks
                onRowActivated: rowId => root.panel.selectedEntryId = rowId
                ScrollBar.vertical: AccessibleScrollBar {
                    contract: root.panel.contract
                }
                delegate: LibraryRow {
                    required property var modelData
                    width: entryList.width
                    contract: root.panel.contract
                    primaryText: modelData.title
                    secondaryText: modelData.path
                    primaryObjectName: "playlist-entry-title"
                    editorial: root.panel.embedded
                    highlighted: root.panel.selectedEntryId === modelData.id
                    cursorFocused: entryList.activeFocus && ListView.isCurrentItem
                    enabled: entryList.selectionAllowed
                    onClicked: entryList.activateRow(modelData.id, Qt.MouseFocusReason)
                }
                Text {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: entryList.count === 0
                    text: root.panel.selectedPlaylist === null ? playlistsText.selectPlaylist : playlistsText.emptyPlaylist
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    color: root.panel.contract.textSecondaryColor
                }
            }
            Flow {
                Layout.fillWidth: true
                spacing: root.panel.contract.spacingUnit * 2
                AccessibleTransportButton {
                    objectName: "playlist-move-up"
                    contract: root.panel.contract
                    text: "↑"
                    accessibleName: playlistsText.moveTrackUp
                    enabled: root.panel.canEdit && root.panel.selectedEntry !== null && root.panel.selectedEntryIndex > 0
                    onClicked: root.panel.playlists.moveEntry(root.panel.selectedPlaylistId, root.panel.selectedEntryId, root.panel.selectedEntryIndex - 1)
                }
                AccessibleTransportButton {
                    objectName: "playlist-move-down"
                    contract: root.panel.contract
                    text: "↓"
                    accessibleName: playlistsText.moveTrackDown
                    enabled: root.panel.canEdit && root.panel.selectedEntry !== null && root.panel.selectedEntryIndex + 1 < entryList.count
                    onClicked: root.panel.playlists.moveEntry(root.panel.selectedPlaylistId, root.panel.selectedEntryId, root.panel.selectedEntryIndex + 1)
                }
                AccessibleTransportButton {
                    objectName: "playlist-remove-entry"
                    contract: root.panel.contract
                    text: playlistsText.remove
                    accessibleName: playlistsText.removeTrack
                    enabled: root.panel.canEdit && root.panel.selectedEntry !== null
                    onClicked: root.panel.playlists.removeEntry(root.panel.selectedPlaylistId, root.panel.selectedEntryId)
                }
                AccessibleTransportButton {
                    objectName: "playlist-locate-file"
                    contract: root.panel.contract
                    text: playlistsText.locate
                    enabled: root.panel.canEdit && root.panel.selectedPlaylist !== null && root.panel.selectedEntry !== null && root.panel.playlists.canReplaceFile === true
                    onClicked: {
                        if (!enabled || !root.panel.opened || nameDialog.visible || deleteDialog.visible || abandonDialog.visible)
                            return;
                        root.panel.playlists.requestReplaceFile(root.panel.selectedPlaylistId, root.panel.selectedEntryId);
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
            }
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: root.panel.contract.spacingUnit * 2
        AccessibleTransportButton {
            objectName: "playlist-add-files"
            contract: root.panel.contract
            text: playlistsText.addFiles
            enabled: root.panel.canEdit && root.panel.selectedPlaylist !== null && root.panel.playlists.canAddFiles
            onClicked: root.panel.playlists.requestAddFiles(root.panel.selectedPlaylistId)
        }
        AccessibleTransportButton {
            objectName: "playlist-add-queue"
            contract: root.panel.contract
            text: playlistsText.addCurrentQueue
            enabled: root.panel.canEdit && root.panel.selectedPlaylist !== null && root.panel.queueHasTracks
            onClicked: root.panel.playlists.addQueueToPlaylist(root.panel.selectedPlaylistId)
        }
        AccessibleTransportButton {
            objectName: "playlist-enqueue"
            primary: root.panel.embedded
            contract: root.panel.contract
            text: playlistsText.addToQueue
            enabled: root.panel.canEdit && root.panel.selectedPlaylist !== null && root.panel.selectedPlaylist.count > 0
            onClicked: root.panel.playlists.enqueuePlaylist(root.panel.selectedPlaylistId)
        }
        Item {
            Layout.fillWidth: true
        }
    }
    Text {
        id: statusLabel
        objectName: "playlists-status"
        Layout.fillWidth: true
        text: root.panel.playlists !== null ? root.panel.playlists.statusText : ""
        textFormat: Text.PlainText
        maximumLineCount: 2
        elide: Text.ElideRight
        wrapMode: Text.WordWrap
        color: root.panel.contract.textPrimaryColor
        Accessible.role: Accessible.StaticText
        Accessible.name: text
        function announceResult() {
            if (root.panel.opened && !root.panel.busy && text.length > 0)
                statusLabel.Accessible.announce(text, Accessible.Polite);
        }
        onTextChanged: {
            if (root.panel.opened)
                Qt.callLater(announceResult);
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: root.panel.contract.spacingUnit * 2
        AccessibleTransportButton {
            id: retrySaveButton
            objectName: "playlists-retry-save"
            contract: root.panel.contract
            text: playlistsText.retrySave
            visible: root.panel.playlists !== null && root.panel.playlists.canRetrySave
            enabled: root.panel.interactionAllowed && !root.panel.busy
            onClicked: root.panel.playlists.retrySave()
        }
        AccessibleTransportButton {
            objectName: "playlists-discard-pending"
            contract: root.panel.contract
            text: playlistsText.reloadFromDisk
            visible: root.panel.playlists !== null && root.panel.playlists.hasPendingChange
            enabled: root.panel.interactionAllowed && !root.panel.busy
            onClicked: root.panel.playlists.discardPending()
        }
        AccessibleTransportButton {
            id: abandonButton
            objectName: "playlists-abandon-pending"
            contract: root.panel.contract
            text: playlistsText.discardEdit
            visible: root.panel.playlists !== null && root.panel.playlists.hasPendingChange
            enabled: root.panel.canAbandonPending
            onClicked: {
                if (root.panel.opened && root.panel.canAbandonPending) {
                    root.panel.abandonOwner = root.panel.playlists;
                    abandonDialog.open();
                }
            }
        }
        AccessibleTransportButton {
            id: retryLoadButton
            objectName: "playlists-retry-load"
            contract: root.panel.contract
            text: playlistsText.retryLoad
            visible: !root.panel.ready && !root.panel.busy
            enabled: root.panel.interactionAllowed && !root.panel.busy
            onClicked: root.panel.playlists.retryLoad()
        }
        Item {
            Layout.fillWidth: true
        }
        AccessibleTransportButton {
            objectName: "playlists-close"
            contract: root.panel.contract
            flat: root.panel.embedded
            iconName: root.panel.embedded ? "close" : ""
            iconWithText: true
            text: playlistsText.close
            onClicked: root.panel.close()
        }
    }
    component LibraryList: ListView {
        id: list
        required property bool selectionAllowed
        required property string selectedId
        property string cursorId: ""
        signal rowActivated(string rowId)

        activeFocusOnTab: selectionAllowed && count > 0
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        keyNavigationEnabled: false
        Accessible.role: Accessible.List
        Accessible.focusable: activeFocusOnTab
        Accessible.focused: activeFocus

        function indexOfId(rowId) {
            const rows = model || [];
            for (let index = 0; index < rows.length; ++index) {
                if (rows[index].id === rowId)
                    return index;
            }
            return -1;
        }
        function moveCursor(index, reveal) {
            const rows = model || [];
            const next = rows.length > 0 ? Math.max(0, Math.min(index, rows.length - 1)) : -1;
            cursorId = next < 0 ? "" : rows[next].id;
            currentIndex = next;
            if (reveal && next >= 0)
                positionViewAtIndex(next, ListView.Contain);
        }
        function restoreCursor(preferredId) {
            const preferred = indexOfId(preferredId);
            moveCursor(preferred >= 0 ? preferred : indexOfId(selectedId), activeFocus);
        }
        function activateRow(rowId, reason) {
            const index = indexOfId(rowId);
            if (!selectionAllowed || index < 0)
                return;
            moveCursor(index, true);
            forceActiveFocus(reason);
            rowActivated(rowId);
        }

        Component.onCompleted: restoreCursor(selectedId)
        onModelChanged: restoreCursor(cursorId)
        onSelectedIdChanged: restoreCursor(selectedId)
        onActiveFocusChanged: {
            if (activeFocus)
                restoreCursor(cursorId);
        }
        Keys.onPressed: event => {
            if (!selectionAllowed || count === 0 || (event.modifiers !== Qt.NoModifier && event.modifiers !== Qt.KeypadModifier))
                return;
            switch (event.key) {
            case Qt.Key_Up:
                moveCursor(currentIndex - 1, true);
                break;
            case Qt.Key_Down:
                moveCursor(currentIndex + 1, true);
                break;
            case Qt.Key_Home:
                moveCursor(0, true);
                break;
            case Qt.Key_End:
                moveCursor(model.length - 1, true);
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                if (!event.isAutoRepeat)
                    activateRow(cursorId, Qt.TabFocusReason);
                break;
            default:
                return;
            }
            event.accepted = true;
        }
    }
    component LibraryRow: ItemDelegate {
        id: row
        required property ShellUiContract contract
        property string primaryText: ""
        property string secondaryText: ""
        property string primaryObjectName: ""
        property bool cursorFocused: false
        property bool editorial: false
        implicitHeight: 58
        activeFocusOnTab: false
        focusPolicy: Qt.NoFocus
        Accessible.role: Accessible.ListItem
        Accessible.name: primaryText + (secondaryText.length > 0 ? " · " + secondaryText : "")
        Accessible.focusable: enabled
        Accessible.focused: cursorFocused
        Accessible.selectable: true
        Accessible.selected: highlighted
        Accessible.onPressAction: {
            if (enabled)
                clicked();
        }
        background: Rectangle {
            color: row.editorial && !row.contract.highContrast ? (row.highlighted ? row.contract.selectionColor : (row.hovered && row.enabled ? row.contract.hoverColor : "transparent")) : (row.highlighted ? row.contract.surfaceColor : "transparent")
            radius: row.contract.radiusSmall
            border.width: row.cursorFocused ? 3 : (row.highlighted && (!row.editorial || row.contract.highContrast) ? 1 : 0)
            border.color: row.cursorFocused ? row.contract.focusColor : row.contract.accentColor
        }
        contentItem: Column {
            spacing: row.contract.spacingUnit
            Text {
                objectName: row.primaryObjectName
                width: parent.width
                text: row.primaryText
                textFormat: Text.PlainText
                color: row.contract.textPrimaryColor
                elide: Text.ElideRight
                font.bold: true
                Accessible.ignored: true
            }
            Text {
                width: parent.width
                text: row.secondaryText
                textFormat: Text.PlainText
                color: row.contract.textSecondaryColor
                elide: Text.ElideMiddle
                Accessible.ignored: true
            }
        }
    }
    // Popups are not laid out; the host keeps them out of the layout.
    Item {
        Layout.preferredWidth: 0
        Layout.preferredHeight: 0
        visible: false
        Dialog {
            id: nameDialog
            objectName: "playlist-name-dialog"
            parent: Overlay.overlay
            anchors.centerIn: parent
            width: Math.min(480, parent ? parent.width - root.panel.contract.spacingUnit * 8 : 480)
            modal: true
            focus: true
            popupType: Popup.Item
            closePolicy: Popup.CloseOnEscape
            padding: root.panel.contract.spacingUnit * 3
            onOpened: {
                nameField.forceActiveFocus(Qt.TabFocusReason);
                nameField.selectAll();
            }
            onClosed: {
                root.panel.nameTarget = null;
                root.panel.nameOwner = null;
                root.panel.nameMode = "";
            }
            contentItem: ColumnLayout {
                spacing: root.panel.contract.spacingUnit * 2
                Accessible.role: Accessible.Dialog
                Accessible.name: root.panel.nameDialogTitle
                Text {
                    Layout.fillWidth: true
                    text: root.panel.nameDialogTitle
                    textFormat: Text.PlainText
                    color: root.panel.contract.textPrimaryColor
                    font.bold: true
                }
                TextField {
                    id: nameField
                    objectName: "playlist-name"
                    Layout.fillWidth: true
                    implicitHeight: root.panel.contract.controlTargetPreferred
                    placeholderText: playlistsText.name
                    maximumLength: 256
                    selectByMouse: true
                    Accessible.name: placeholderText
                    onAccepted: nameSubmit.clicked()
                }
                Text {
                    Layout.fillWidth: true
                    visible: root.panel.nameRejected || !root.panel.nameTargetCurrent
                    text: !root.panel.nameTargetCurrent ? playlistsText.selectionChanged : playlistsText.editRejected
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    color: root.panel.contract.textPrimaryColor
                }
                RowLayout {
                    Layout.fillWidth: true
                    Item {
                        Layout.fillWidth: true
                    }
                    AccessibleTransportButton {
                        contract: root.panel.contract
                        text: playlistsText.cancel
                        onClicked: nameDialog.reject()
                    }
                    AccessibleActionButton {
                        id: nameSubmit
                        controlId: "playlist-name-submit"
                        contract: root.panel.contract
                        text: playlistsText.save
                        enabled: root.panel.nameTargetCurrent && nameField.text.trim().length > 0
                        onClicked: {
                            if (!enabled || root.panel.nameOwner === null)
                                return;
                            const owner = root.panel.nameOwner;
                            const name = nameField.text.trim();
                            const accepted = root.panel.nameMode === "rename" ? owner.renamePlaylist(root.panel.nameTarget.id, name) : (root.panel.nameMode === "saveQueue" ? owner.saveQueueAsPlaylist(name) : owner.createPlaylist(name));
                            if (accepted)
                                nameDialog.accept();
                            else
                                root.panel.nameRejected = true;
                        }
                    }
                }
            }
        }
        Dialog {
            id: deleteDialog
            objectName: "playlist-delete-dialog"
            parent: Overlay.overlay
            anchors.centerIn: parent
            width: Math.min(480, parent ? parent.width - root.panel.contract.spacingUnit * 8 : 480)
            modal: true
            focus: true
            popupType: Popup.Item
            closePolicy: Popup.CloseOnEscape
            padding: root.panel.contract.spacingUnit * 3
            onClosed: {
                root.panel.deleteTarget = null;
                root.panel.deleteOwner = null;
            }
            contentItem: ColumnLayout {
                spacing: root.panel.contract.spacingUnit * 2
                Accessible.role: Accessible.Dialog
                Accessible.name: playlistsText.deletePlaylist
                Text {
                    Layout.fillWidth: true
                    text: playlistsText.confirmDelete
                    textFormat: Text.PlainText
                    color: root.panel.contract.textPrimaryColor
                    font.bold: true
                }
                Text {
                    objectName: "playlist-delete-name"
                    Layout.fillWidth: true
                    text: root.panel.deleteTarget !== null ? root.panel.deleteTarget.name : ""
                    textFormat: Text.PlainText
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                    elide: Text.ElideRight
                    color: root.panel.contract.textPrimaryColor
                }
                Text {
                    Layout.fillWidth: true
                    text: playlistsText.deleteAdvice
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    color: root.panel.contract.textSecondaryColor
                }
                Text {
                    Layout.fillWidth: true
                    visible: root.panel.deleteRejected || !root.panel.deleteTargetCurrent
                    text: !root.panel.deleteTargetCurrent ? playlistsText.selectionChanged : playlistsText.deleteRejected
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    color: root.panel.contract.textPrimaryColor
                }
                RowLayout {
                    Layout.fillWidth: true
                    Item {
                        Layout.fillWidth: true
                    }
                    AccessibleTransportButton {
                        contract: root.panel.contract
                        text: playlistsText.cancel
                        onClicked: deleteDialog.reject()
                    }
                    AccessibleActionButton {
                        id: deleteSubmit
                        controlId: "playlist-delete-submit"
                        contract: root.panel.contract
                        text: playlistsText.deletePlaylist
                        enabled: root.panel.deleteTargetCurrent
                        onClicked: {
                            if (!enabled || root.panel.deleteOwner === null)
                                return;
                            if (root.panel.deleteOwner.deletePlaylist(root.panel.deleteTarget.id))
                                deleteDialog.accept();
                            else
                                root.panel.deleteRejected = true;
                        }
                    }
                }
            }
        }
        Dialog {
            id: abandonDialog
            objectName: "playlist-abandon-dialog"
            parent: Overlay.overlay
            anchors.centerIn: parent
            width: Math.min(480, parent ? parent.width - root.panel.contract.spacingUnit * 8 : 480)
            modal: true
            focus: true
            popupType: Popup.Item
            closePolicy: Popup.CloseOnEscape
            padding: root.panel.contract.spacingUnit * 3
            onOpened: abandonCancel.forceActiveFocus(Qt.TabFocusReason)
            onClosed: {
                Qt.callLater(function () {
                    if (abandonDialog.visible)
                        return;
                    root.panel.abandonOwner = null;
                    if (!root.panel.opened || !root.panel.interactionAllowed)
                        return;
                    if (abandonButton.visible && abandonButton.enabled)
                        abandonButton.forceActiveFocus(Qt.TabFocusReason);
                    else if (retryLoadButton.visible && retryLoadButton.enabled)
                        retryLoadButton.forceActiveFocus(Qt.TabFocusReason);
                });
            }
            contentItem: ColumnLayout {
                spacing: root.panel.contract.spacingUnit * 2
                Accessible.role: Accessible.Dialog
                Accessible.name: playlistsText.discardTitle
                Text {
                    Layout.fillWidth: true
                    text: playlistsText.confirmDiscard
                    textFormat: Text.PlainText
                    color: root.panel.contract.textPrimaryColor
                    font.bold: true
                }
                Text {
                    Layout.fillWidth: true
                    text: playlistsText.discardAdvice
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    color: root.panel.contract.textSecondaryColor
                }
                RowLayout {
                    Layout.fillWidth: true
                    Item {
                        Layout.fillWidth: true
                    }
                    AccessibleTransportButton {
                        id: abandonCancel
                        objectName: "playlist-abandon-cancel"
                        contract: root.panel.contract
                        text: playlistsText.cancel
                        onClicked: abandonDialog.reject()
                    }
                    AccessibleTransportButton {
                        objectName: "playlist-abandon-confirm"
                        contract: root.panel.contract
                        text: playlistsText.confirmDiscardAction
                        enabled: root.panel.abandonTargetCurrent
                        onClicked: {
                            if (abandonDialog.opened && root.panel.abandonTargetCurrent)
                                root.panel.abandonOwner.discardUnsavedChange();
                        }
                    }
                }
            }
        }
    }
    function focusInitial() {
        if (focusSaveRecovery())
            return;
        if (retryLoadButton.visible && retryLoadButton.enabled)
            retryLoadButton.forceActiveFocus(Qt.TabFocusReason);
        else if (playlistList.count > 0)
            playlistList.forceActiveFocus(Qt.TabFocusReason);
        else
            createButton.forceActiveFocus(Qt.TabFocusReason);
    }
    function focusSaveRecovery(): bool {
        if (!retrySaveButton.visible || !retrySaveButton.enabled)
            return false;
        retrySaveButton.forceActiveFocus(Qt.TabFocusReason);
        return true;
    }
    function openNameDialog() {
        nameField.text = root.panel.nameMode === "rename" && root.panel.nameTarget !== null ? root.panel.nameTarget.name : "";
        nameDialog.open();
    }
    function openDeleteDialog() {
        deleteDialog.open();
    }
    function closeEditDialogs() {
        nameDialog.close();
        deleteDialog.close();
    }
    function closeAbandonDialog() {
        if (abandonDialog.visible)
            abandonDialog.close();
    }
    function closeDialogs() {
        closeEditDialogs();
        abandonDialog.close();
    }
}
