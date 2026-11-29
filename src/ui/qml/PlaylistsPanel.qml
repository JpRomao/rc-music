pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

PageSurface {
    id: root
    PlaylistsText {
        id: playlistsText
    }
    objectName: "playlists-panel"
    required property ShellUiContract contract
    required property bool queueHasTracks
    property var playlists: null
    property var fileSelectionOwner: null
    property string selectedEntryId: ""
    property string nameMode: ""
    property var nameTarget: null
    property var nameOwner: null
    property var deleteTarget: null
    property var deleteOwner: null
    property var abandonOwner: null
    property bool nameRejected: false
    property bool deleteRejected: false
    readonly property bool ready: playlists !== null && playlists.ready
    readonly property bool busy: playlists !== null && playlists.busy
    readonly property bool interactionAllowed: enabled && playlists !== null && playlists.interactionAllowed
    readonly property bool canEdit: ready && interactionAllowed && !busy && !playlists.hasPendingChange
    readonly property bool canAbandonPending: interactionAllowed && !busy && playlists.hasPendingChange
    readonly property string selectedPlaylistId: playlists !== null ? playlists.selectedPlaylistId : ""
    readonly property var selectedPlaylist: playlistForId(selectedPlaylistId)
    readonly property var selectedEntry: entryForId(selectedEntryId)
    readonly property int selectedEntryIndex: entryIndex(selectedEntryId)
    readonly property bool nameTargetCurrent: nameOwner === playlists && canEdit && (nameMode === "create" || nameMode === "saveQueue" || (nameMode === "rename" && snapshotCurrent(nameTarget)))
    readonly property bool deleteTargetCurrent: deleteOwner === playlists && canEdit && snapshotCurrent(deleteTarget)
    readonly property bool abandonTargetCurrent: abandonOwner !== null && abandonOwner === playlists && canAbandonPending
    readonly property PlaylistsLegacyContent content: contentLoader.item as PlaylistsLegacyContent
    readonly property string nameDialogTitle: nameMode === "rename" ? playlistsText.renameTitle : (nameMode === "saveQueue" ? playlistsText.saveQueueTitle : playlistsText.create)
    parent: Overlay.overlay
    anchors.centerIn: embedded ? undefined : parent
    width: Math.min(920, parent ? parent.width - contract.spacingUnit * 8 : 920)
    height: Math.min(680, parent ? parent.height - contract.spacingUnit * 8 : 680)
    padding: embedded ? 0 : contract.spacingUnit * 3
    modal: !embedded
    focus: true
    popupType: Popup.Item
    closePolicy: Popup.CloseOnEscape
    function revokeFileSelection(owner) {
        if (owner && typeof owner.cancelFileSelection === "function")
            owner.cancelFileSelection();
    }
    onPlaylistsChanged: {
        const previous = fileSelectionOwner;
        fileSelectionOwner = playlists;
        if (previous !== playlists)
            revokeFileSelection(previous);
    }
    onAboutToHide: revokeFileSelection(playlists)
    Component.onCompleted: fileSelectionOwner = playlists
    Component.onDestruction: revokeFileSelection(fileSelectionOwner)
    onSelectedPlaylistIdChanged: selectedEntryId = ""
    onAbandonTargetCurrentChanged: {
        if (!abandonTargetCurrent && content !== null)
            content.closeAbandonDialog();
    }
    onInteractionAllowedChanged: {
        if (!interactionAllowed) {
            if (content !== null)
                content.closeEditDialogs();
            if (visible)
                close();
        }
    }
    blockingUiOpen: content !== null && content.blockingUiOpen
    onSurfaceOpened: {
        if (content !== null)
            content.focusInitial();
    }
    onClosed: {
        if (content !== null)
            content.closeDialogs();
    }
    function focusSaveRecovery(): bool {
        return content !== null && content.focusSaveRecovery();
    }
    function playlistForId(id) {
        if (playlists === null || id.length === 0)
            return null;
        const rows = playlists.playlists;
        for (let index = 0; index < rows.length; ++index) {
            if (rows[index].id === id)
                return rows[index];
        }
        return null;
    }
    function entryIndex(id) {
        if (playlists === null || id.length === 0)
            return -1;
        const rows = playlists.entries;
        for (let index = 0; index < rows.length; ++index) {
            if (rows[index].id === id)
                return index;
        }
        return -1;
    }
    function entryForId(id) {
        const index = entryIndex(id);
        return index >= 0 ? playlists.entries[index] : null;
    }
    function snapshotCurrent(snapshot) {
        if (snapshot === null || snapshot.id !== selectedPlaylistId)
            return false;
        const row = playlistForId(snapshot.id);
        return row !== null && row.name === snapshot.name;
    }
    function openName(mode) {
        if (!canEdit || (mode === "rename" && selectedPlaylist === null))
            return;
        nameMode = mode;
        nameOwner = playlists;
        nameTarget = selectedPlaylist !== null ? {
            id: selectedPlaylist.id,
            name: selectedPlaylist.name
        } : null;
        nameRejected = false;
        if (content !== null)
            content.openNameDialog();
    }
    function requestDelete() {
        if (!canEdit || selectedPlaylist === null)
            return;
        deleteOwner = playlists;
        deleteTarget = {
            id: selectedPlaylist.id,
            name: selectedPlaylist.name
        };
        deleteRejected = false;
        if (content !== null)
            content.openDeleteDialog();
    }
    background: Rectangle {
        // Inline Aurora pages sit on the canvas; the legacy dialog keeps its card.
        color: root.embedded ? root.contract.canvasColor : root.contract.surfaceRaisedColor
        radius: root.embedded ? 0 : root.contract.radiusMedium
        border.width: root.embedded ? 0 : 1
        border.color: root.contract.borderColor
    }
    contentItem: Loader {
        id: contentLoader
        objectName: "playlists-content"
        sourceComponent: root.embedded ? root.auroraContent : root.legacyContent
    }
    // The Aurora content arrives in a later task; both branches draw the same content for now.
    property Component legacyContent: Component {
        PlaylistsLegacyContent {
            panel: root
        }
    }
    property Component auroraContent: Component {
        PlaylistsLegacyContent {
            panel: root
        }
    }
}
