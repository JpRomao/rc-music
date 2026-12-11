pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import MusicPlayer.M0

PageSurface {
    id: root
    PlaylistsText {
        id: playlistsText
    }
    LibraryText {
        id: libraryText
    }
    objectName: "playlists-panel"
    required property ShellUiContract contract
    required property bool queueHasTracks
    property var playlists: null
    property var songEdit: null
    // The library tells the titles, artists and covers of the files it knows; without it the page shows file names.
    property var library: null
    // The narrow window: a shorter chooser, a smaller mosaic and the header without its eyebrow and description.
    property bool compact: false
    // A guest of a listening room: the queue is the host's, so the actions that change it wait.
    property bool roomGuest: false
    // False while the player cannot open anything (a file chooser is open or the app is leaving).
    property bool openingEnabled: true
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
    // Set while the binding answers the dialog and kept once it accepts: the save it starts makes the target look
    // changed, and that is no error of the dialog that leaves.
    property bool nameSubmitted: false
    property bool deleteSubmitted: false
    // Grows each time the library changes, so the covers of the lists are read again.
    property int libraryRevision: 0
    // The playlist the tracks of entriesModel belong to.
    property string entriesPlaylistId: ""
    readonly property bool ready: playlists !== null && playlists.ready
    readonly property bool busy: playlists !== null && playlists.busy
    readonly property bool interactionAllowed: enabled && playlists !== null && playlists.interactionAllowed
    readonly property bool canEdit: ready && interactionAllowed && !busy && !playlists.hasPendingChange
    // Going to the queue reads the confirmed catalog: a save in progress or a pending change does not hold it.
    readonly property bool canPlay: ready && interactionAllowed
    readonly property bool canAbandonPending: interactionAllowed && !busy && playlists.hasPendingChange
    readonly property string selectedPlaylistId: playlists !== null ? playlists.selectedPlaylistId : ""
    readonly property var selectedPlaylist: playlistForId(selectedPlaylistId)
    readonly property var selectedEntry: entryForId(selectedEntryId)
    readonly property int selectedEntryIndex: entryIndex(selectedEntryId)
    readonly property var entriesSource: playlists !== null ? playlists.entries : []
    readonly property bool nameTargetCurrent: nameOwner === playlists && canEdit && (nameMode === "create" || nameMode === "saveQueue" || (nameMode === "rename" && snapshotCurrent(nameTarget)))
    readonly property bool deleteTargetCurrent: deleteOwner === playlists && canEdit && snapshotCurrent(deleteTarget)
    readonly property bool abandonTargetCurrent: abandonOwner !== null && abandonOwner === playlists && canAbandonPending
    // The open playlist can go to the player now: loaded, allowed, with tracks, and not the host's queue.
    readonly property bool playEnabled: canPlay && openingEnabled && !roomGuest && selectedPlaylist !== null && Number(selectedPlaylist.count) > 0
    // The line under the card's actions: what a play or an enqueue of one track answered. The binding says nothing of them.
    property string feedbackText: ""
    property bool feedbackProblem: false
    // The loaded content: the Aurora page or the frozen fixture. Both answer the same calls.
    readonly property var content: contentLoader.item
    readonly property string nameDialogTitle: nameMode === "rename" ? playlistsText.renameTitle : (nameMode === "saveQueue" ? playlistsText.saveQueueTitle : playlistsText.create)
    // The tracks of the open playlist as the page draws them, with what the library knows of each file.
    readonly property ListModel entriesModel: ListModel {}
    // The tracks changed playlist or changed beyond a move, an insertion or a removal: the list starts again at the top.
    signal entriesReset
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
    Component.onCompleted: {
        fileSelectionOwner = playlists;
        syncEntries();
    }
    Component.onDestruction: revokeFileSelection(fileSelectionOwner)
    onSelectedPlaylistIdChanged: {
        selectedEntryId = "";
        clearFeedback();
        if (content !== null && typeof content.closeMenus === "function")
            content.closeMenus();
        Qt.callLater(syncEntries);
    }
    onEntriesSourceChanged: {
        if (content !== null && typeof content.syncTrackMenu === "function")
            content.syncTrackMenu();
        Qt.callLater(syncEntries);
    }
    onLibraryChanged: {
        ++libraryRevision;
        Qt.callLater(syncEntries);
    }
    Connections {
        target: root.library
        ignoreUnknownSignals: true
        function onChanged() {
            ++root.libraryRevision;
            Qt.callLater(root.syncEntries);
        }
    }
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
        clearFeedback();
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
    // The row of an entry in entriesModel, or -1.
    function entryRow(entryId: string): int {
        for (let index = 0; index < entriesModel.count; ++index) {
            if (entriesModel.get(index).entryId === entryId)
                return index;
        }
        return -1;
    }
    function snapshotCurrent(snapshot) {
        if (snapshot === null || snapshot.id !== selectedPlaylistId)
            return false;
        const row = playlistForId(snapshot.id);
        return row !== null && row.name === snapshot.name;
    }
    // What the library knows of a file, or null when it does not know it.
    function libraryRecord(path) {
        if (library === null || typeof library.recordForPath !== "function")
            return null;
        const record = library.recordForPath(path);
        if (!record || record.recordId === undefined || String(record.recordId).length === 0)
            return null;
        return record;
    }
    // Up to four covers of a list, from the files the library knows. The revision is there so a binding reads it again.
    function artworkFor(paths, revision) {
        const sources = [];
        if (library === null || !paths || String(library.artworkBase).length === 0)
            return sources;
        for (let index = 0; index < paths.length && sources.length < 4; ++index) {
            const record = libraryRecord(String(paths[index]));
            if (record !== null)
                sources.push(String(library.artworkBase) + String(record.recordId));
        }
        return sources;
    }
    // One track as the page draws it: the library's title and artist when it knows the file, else the file name.
    function entryRecord(row) {
        const path = String(row.path);
        const known = libraryRecord(path);
        return {
            entryId: String(row.id),
            path: path,
            title: known !== null && known.title !== undefined ? String(known.title) : String(row.title),
            artist: known !== null && known.artist !== undefined ? String(known.artist) : "",
            recordId: known !== null ? String(known.recordId) : "",
            available: known === null || known.available !== false
        };
    }
    function sameOrder(first, second) {
        if (first.length !== second.length)
            return false;
        for (let index = 0; index < first.length; ++index) {
            if (first[index] !== second[index])
                return false;
        }
        return true;
    }
    // Writes only the roles that changed, so the rows stay and nothing is drawn twice.
    function updateRoles(rows) {
        for (let index = 0; index < rows.length; ++index) {
            const current = entriesModel.get(index);
            const changes = {};
            let changed = false;
            for (const key in rows[index]) {
                if (current[key] !== rows[index][key]) {
                    changes[key] = rows[index][key];
                    changed = true;
                }
            }
            if (changed)
                entriesModel.set(index, changes);
        }
    }
    // One entry moved and the others kept their order: the moved one is at one end of the stretch that differs.
    function findMove(before, after) {
        if (before.length !== after.length)
            return null;
        let first = 0;
        while (first < before.length && before[first] === after[first])
            ++first;
        if (first === before.length)
            return null;
        let last = before.length - 1;
        while (before[last] === after[last])
            --last;
        // The one move that turns the old order into the new: the first changed row went down, or the last came up.
        const moves = [
            {
                from: first,
                to: last
            },
            {
                from: last,
                to: first
            }
        ];
        for (const move of moves) {
            const trial = before.slice();
            trial.splice(move.to, 0, trial.splice(move.from, 1)[0]);
            if (sameOrder(trial, after))
                return move;
        }
        return null;
    }
    // Removes the entries that left and inserts the new ones, when the entries both lists share keep their order.
    function applyEdits(before, rows) {
        const after = rows.map(row => row.entryId);
        const kept = before.filter(id => after.indexOf(id) >= 0);
        if (kept.length === 0 || !sameOrder(kept, after.filter(id => before.indexOf(id) >= 0)))
            return false;
        for (let index = before.length - 1; index >= 0; --index) {
            if (after.indexOf(before[index]) < 0)
                entriesModel.remove(index);
        }
        for (let index = 0; index < rows.length; ++index) {
            if (index >= entriesModel.count || entriesModel.get(index).entryId !== rows[index].entryId)
                entriesModel.insert(index, rows[index]);
        }
        return true;
    }
    // Brings entriesModel to the entries of the open playlist, keeping the rows that stay.
    function syncEntries() {
        const source = entriesSource;
        const rows = [];
        for (let index = 0; index < source.length; ++index)
            rows.push(entryRecord(source[index]));
        const samePlaylist = entriesPlaylistId === selectedPlaylistId;
        entriesPlaylistId = selectedPlaylistId;
        const before = [];
        for (let index = 0; index < entriesModel.count; ++index)
            before.push(entriesModel.get(index).entryId);
        const after = rows.map(row => row.entryId);
        if (samePlaylist) {
            if (sameOrder(before, after)) {
                updateRoles(rows);
                return;
            }
            const move = findMove(before, after);
            if (move !== null) {
                entriesModel.move(move.from, move.to, 1);
                updateRoles(rows);
                return;
            }
            if (applyEdits(before, rows)) {
                updateRoles(rows);
                return;
            }
        }
        entriesModel.clear();
        for (let index = 0; index < rows.length; ++index)
            entriesModel.append(rows[index]);
        entriesReset();
    }
    function selectPlaylist(id) {
        if (!canEdit || playlistForId(id) === null)
            return false;
        if (id === selectedPlaylistId)
            return true;
        return playlists.selectPlaylist(id) !== false;
    }
    function setRoomVisibility(visible) {
        if (!canEdit || selectedPlaylist === null)
            return false;
        return playlists.setPlaylistVisibleToRoom(selectedPlaylistId, visible);
    }
    function clearFeedback() {
        feedbackText = "";
        feedbackProblem = false;
    }
    function showFeedback(text: string, problem: bool) {
        feedbackText = text;
        feedbackProblem = problem;
    }
    // Plays the open playlist from its first track, right after the current one.
    function playPlaylist(): bool {
        clearFeedback();
        if (!playEnabled)
            return false;
        const played = playlists.playPlaylistNow(selectedPlaylistId);
        showFeedback(libraryText.playNowNotice(played), !played);
        return played;
    }
    // The track at a row of entriesModel, when it can go to the player: still in the open playlist, its file there.
    function playableEntry(index: int): var {
        if (!canPlay || roomGuest || selectedPlaylist === null || index < 0 || index >= entriesModel.count)
            return null;
        const entry = entriesModel.get(index);
        if (!entry.available || entryIndex(entry.entryId) < 0)
            return null;
        return entry;
    }
    function playEntry(index: int): bool {
        clearFeedback();
        const entry = playableEntry(index);
        if (entry === null || !openingEnabled)
            return false;
        const played = playlists.playEntryNow(selectedPlaylistId, entry.entryId);
        showFeedback(libraryText.playNowNotice(played), !played);
        return played;
    }
    function enqueueEntryAt(index: int): bool {
        clearFeedback();
        const entry = playableEntry(index);
        if (entry === null)
            return false;
        const queued = playlists.enqueueEntry(selectedPlaylistId, entry.entryId);
        showFeedback(queued ? libraryText.enqueued.arg(entry.title) : libraryText.enqueueFailed, !queued);
        return queued;
    }
    function enqueueSelected() {
        // The binding answers for the whole playlist with its own notice: the line under the card stays empty.
        clearFeedback();
        if (!canPlay || roomGuest || selectedPlaylist === null || selectedPlaylist.count === 0)
            return false;
        return playlists.enqueuePlaylist(selectedPlaylistId);
    }
    function addQueueToSelected() {
        if (!canEdit || !queueHasTracks || selectedPlaylist === null)
            return false;
        return playlists.addQueueToPlaylist(selectedPlaylistId);
    }
    function addFilesToSelected() {
        if (!canEdit || selectedPlaylist === null || !playlists.canAddFiles)
            return false;
        return playlists.requestAddFiles(selectedPlaylistId);
    }
    // The calls on one entry check that it is still in the open playlist: a menu can outlive its row.
    function moveEntry(entryId, offset) {
        const index = entryIndex(entryId);
        const destination = index + offset;
        if (!canEdit || index < 0 || destination < 0 || destination >= playlists.entries.length)
            return false;
        return playlists.moveEntry(selectedPlaylistId, entryId, destination);
    }
    function removeEntry(entryId) {
        if (!canEdit || entryIndex(entryId) < 0)
            return false;
        return playlists.removeEntry(selectedPlaylistId, entryId);
    }
    function locateEntry(entryId) {
        if (!canEdit || !opened || playlists.canReplaceFile !== true || entryIndex(entryId) < 0)
            return false;
        return playlists.requestReplaceFile(selectedPlaylistId, entryId);
    }
    function retrySave() {
        if (playlists === null || !playlists.canRetrySave || !interactionAllowed || busy)
            return false;
        return playlists.retrySave();
    }
    function retryLoad() {
        if (playlists === null || ready || busy || !interactionAllowed)
            return false;
        return playlists.retryLoad();
    }
    function reloadFromDisk() {
        if (playlists === null || !playlists.hasPendingChange || !interactionAllowed || busy)
            return false;
        return playlists.discardPending();
    }
    // Opens the menu of the track at a row of the list; the keyboard puts the focus on its first usable item.
    function openTrackMenu(row: Item, index: int, keyboard: bool) {
        if (content !== null && typeof content.openTrackMenu === "function")
            content.openTrackMenu(row, index, keyboard);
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
        nameSubmitted = false;
        if (content !== null)
            content.openNameDialog();
    }
    // Asks the binding for the name the dialog holds; false keeps the dialog open with the reason.
    function submitName(name) {
        if (!nameTargetCurrent || nameOwner === null)
            return false;
        const owner = nameOwner;
        const trimmed = name.trim();
        let accepted = false;
        nameSubmitted = true;
        if (nameMode === "rename")
            accepted = owner.renamePlaylist(nameTarget.id, trimmed);
        else if (nameMode === "saveQueue")
            accepted = owner.saveQueueAsPlaylist(trimmed);
        else
            accepted = owner.createPlaylist(trimmed);
        nameRejected = !accepted;
        nameSubmitted = accepted;
        return accepted;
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
        deleteSubmitted = false;
        if (content !== null)
            content.openDeleteDialog();
    }
    // Deletes the list the confirmation names; false keeps the confirmation open with the reason.
    function confirmDelete() {
        if (!deleteTargetCurrent || deleteOwner === null)
            return false;
        deleteSubmitted = true;
        const deleted = deleteOwner.deletePlaylist(deleteTarget.id);
        deleteRejected = !deleted;
        deleteSubmitted = deleted;
        return deleted;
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
    property Component legacyContent: Component {
        PlaylistsLegacyContent {
            panel: root
        }
    }
    property Component auroraContent: Component {
        PlaylistsAuroraContent {
            panel: root
        }
    }
}
