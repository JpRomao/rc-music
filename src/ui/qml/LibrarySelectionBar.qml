pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// The bar of the library's selection: how many tracks are marked and what can be done with all of them at once.
// The actions follow the list's order; removal asks once.
Flow {
    id: root

    required property ShellUiContract contract
    required property LibrarySelection selection
    property var library: null
    property var playlists: null
    property var songEdit: null

    // A confirmation or a failure to show, whether it is a failure, and whether it offers to see the queue.
    signal noticeRequested(string text, bool problem, bool offerQueue)
    // The selection ended from the bar: the owner puts the focus back.
    signal finished

    readonly property int markedCount: selection.marked.length
    readonly property var playlistChoices: playlists !== null && playlists.ready ? playlists.playlists : []
    readonly property bool playlistsEditable: library !== null && playlists !== null && playlists.ready && playlists.interactionAllowed && !playlists.busy
    readonly property bool editable: songEdit !== null && library !== null && markedCount > 0 && library.recordPaths(selection.marked).some(path => songEdit.canEdit(path))
    // A menu or a dialog of the bar is on screen.
    readonly property bool open: playlistMenu.visible || removeConfirmation.visible || newPlaylist.visible
    // The ids the last removal or new playlist was asked for, kept while its dialog is open.
    property var pending: []

    spacing: 8
    visible: selection.active

    LibraryText {
        id: labels
    }
    PlaylistsText {
        id: playlistsText
    }
    SongEditText {
        id: editText
    }

    function close() {
        playlistMenu.close();
        removeConfirmation.close();
        newPlaylist.close();
    }
    function enqueueMarked() {
        const ids = selection.ordered();
        const added = library.enqueueMany(ids);
        noticeRequested(added ? labels.enqueuedMany(ids.length) : labels.enqueueFailed, !added, added);
    }
    function addMarked(playlistId, name) {
        const ids = selection.ordered();
        const added = library.addManyToPlaylist(ids, playlistId);
        noticeRequested(added ? labels.addedManyToPlaylist(ids.length, name) : labels.addToPlaylistFailed, !added, false);
    }
    function addMarkedToNew(name) {
        const added = library.addManyToNewPlaylist(pending, name);
        noticeRequested(added ? labels.addedManyToPlaylist(pending.length, name.trim()) : labels.addToPlaylistFailed, !added, false);
    }
    function editMarked() {
        songEdit.editMany(library.recordPaths(selection.ordered()), []);
    }

    Text {
        id: countText
        objectName: "library-selection-count"
        height: markAllButton.height
        rightPadding: 8
        verticalAlignment: Text.AlignVCenter
        text: labels.markedCount(root.markedCount)
        textFormat: Text.PlainText
        color: root.contract.textPrimaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        Accessible.role: Accessible.StaticText
        Accessible.name: text
        // Ctrl+A and Shift+click mark rows the screen reader is not on: it hears how many are marked.
        onTextChanged: {
            if (root.selection.active)
                countText.Accessible.announce(text, Accessible.Polite);
        }
    }
    AuroraButton {
        id: markAllButton
        contract: root.contract
        controlId: "library-selection-all"
        kind: AuroraButton.Quiet
        compact: true
        text: labels.selectAll
        onClicked: root.selection.markAll()
    }
    AuroraButton {
        contract: root.contract
        controlId: "library-selection-enqueue"
        kind: AuroraButton.Quiet
        compact: true
        iconName: "plus"
        enabled: root.markedCount > 0
        text: labels.enqueueAction
        onClicked: root.enqueueMarked()
    }
    AuroraButton {
        id: playlistButton
        contract: root.contract
        controlId: "library-selection-playlist"
        kind: AuroraButton.Quiet
        compact: true
        iconName: "playlist"
        enabled: root.markedCount > 0
        text: labels.addToPlaylistAction
        onClicked: playlistMenu.openFrom(playlistButton, playlistButton, 0, playlistButton.height, playlistButton.visualFocus)
    }
    AuroraButton {
        contract: root.contract
        controlId: "library-selection-edit"
        kind: AuroraButton.Quiet
        compact: true
        iconName: "pencil"
        enabled: root.editable
        text: editText.action
        Accessible.description: root.markedCount > 0 && !root.editable ? labels.noneMarkedMp3 : ""
        onClicked: root.editMarked()
    }
    AuroraButton {
        id: removeButton
        contract: root.contract
        controlId: "library-selection-remove"
        kind: AuroraButton.Tonal
        compact: true
        iconName: "trash"
        enabled: root.markedCount > 0 && root.library !== null && root.library.ready
        text: labels.removeAction
        onClicked: {
            root.pending = root.selection.ordered();
            removeConfirmation.open();
        }
    }
    AuroraButton {
        contract: root.contract
        controlId: "library-selection-cancel"
        kind: AuroraButton.Quiet
        compact: true
        text: labels.cancelSelection
        onClicked: {
            root.selection.end();
            root.finished();
        }
    }

    TrackPlaylistMenu {
        id: playlistMenu
        objectName: "library-selection-playlists"
        contract: root.contract
        controlId: "library-selection"
        playlists: root.playlistChoices
        playlistsEditable: root.playlistsEditable
        onPlaylistChosen: (id, name) => root.addMarked(id, name)
        onNewPlaylistRequested: {
            root.pending = root.selection.ordered();
            newPlaylist.name = "";
            Qt.callLater(newPlaylist.open);
        }
    }
    AuroraConfirmDialog {
        id: removeConfirmation
        contract: root.contract
        controlId: "library-selection-remove-confirmation"
        destructive: true
        question: labels.removeManyTitle(root.pending.length)
        consequence: labels.removeManyAdvice
        confirmText: labels.removeManyConfirm
        onConfirmed: {
            if (root.library.removeMany(root.pending)) {
                root.selection.end();
                root.finished();
            } else {
                root.noticeRequested(labels.removeFailed, true, false);
            }
        }
    }
    PlaylistNameDialog {
        id: newPlaylist
        contract: root.contract
        controlId: "library-selection-new-playlist"
        heading: playlistsText.create
        label: playlistsText.name
        advice: labels.newPlaylistManyAdvice(root.pending.length)
        confirmText: labels.createPlaylistAction
        onNameAccepted: name => root.addMarkedToNew(name)
    }
}
