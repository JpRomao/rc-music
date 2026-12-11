pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// What a library track can do, wherever its menu opens (the library page and the home shelf): the menu, the
// confirmation of a removal and the calls to the binding. A zero-size item that takes no layout slot. The owner keeps
// the feedback line, the see-queue button and the focus after a removal: this piece only tells it what happened.
Item {
    id: root

    required property ShellUiContract contract
    // The prefix of every id: the menu, its items and the dialogs.
    property string controlId
    property var library: null
    property var playlists: null
    property var songEdit: null
    // False while a file chooser or a locate is open, or the app is leaving.
    property bool openingEnabled: true

    // A confirmation or a failure to show, whether it is a failure, and whether it offers to see the queue.
    signal noticeRequested(string text, bool problem, bool offerQueue)
    // A locate request: whether the binding took it, and so whether its own status is to be shown.
    signal locateStarted(bool started)
    // A confirmed removal: whether the binding took it. The catalog changes later, when the save is done.
    signal removeSettled(bool landed)
    // A confirmed removal is about to be asked of the binding: the owner notes the catalog as it is now.
    signal removeStarting
    // The removal confirmation is gone, confirmed or not: the owner settles the focus then.
    signal removalClosed

    readonly property var playlistChoices: playlists !== null && playlists.ready ? playlists.playlists : []
    // The menu, its playlists submenu or a dialog is on screen.
    readonly property bool open: menu.visible || menu.submenuOpen || removing || newPlaylist.visible
    // The removal confirmation is on screen.
    readonly property bool removing: removeConfirmation.visible
    // The menu hangs from the right edge of the button or the actions column, so it needs its own width.
    readonly property real menuWidth: menu.implicitWidth
    // The menu closes before the removal dialog opens, so the focus goes back to the page first.
    property bool removePending: false
    property string removeId: ""
    property string removeTitle: ""
    // The same for the new playlist's dialog: the track it is for, kept from the menu.
    property bool newPlaylistPending: false
    property string newPlaylistRecordId: ""
    property string newPlaylistTrackTitle: ""
    readonly property bool playlistsEditable: library !== null && playlists !== null && playlists.ready && playlists.interactionAllowed && !playlists.busy

    width: 0
    height: 0

    LibraryText {
        id: libraryText
    }
    NavigationText {
        id: navigationLabels
    }
    PlaylistsText {
        id: playlistsText
    }

    // Opens the menu of a track at (x, y) of the anchor. The focus returns to the target when the menu closes.
    function openMenu(anchor, focusTarget, x, y, keyboard, recordId, title, available) {
        menu.recordId = recordId;
        menu.recordTitle = title;
        menu.available = available;
        menu.filePath = songEdit !== null ? library.recordPath(recordId) : "";
        menu.openFrom(anchor, focusTarget, x, y, keyboard);
    }
    // The menu's own rule for a focus that nothing took on purpose; it holds after the card the menu hung from is gone.
    // Ask it only after this menu has opened once: it caches the window of its anchor then.
    function focusIsRecoverable(current) {
        return menu.focusIsRecoverable(current);
    }
    // A missing file or a busy file chooser cannot play: nothing happens and no failure is shown for it.
    function playNow(recordId, available) {
        if (!openingEnabled || !available)
            return;
        const played = library.playNow(recordId);
        noticeRequested(libraryText.playNowNotice(played), !played, false);
    }
    function enqueue(recordId, title) {
        const added = library.enqueue(recordId);
        noticeRequested(added ? libraryText.enqueued.arg(title) : libraryText.enqueueFailed, !added, added);
    }
    function addToPlaylist(recordId, title, playlistId, playlistName) {
        const added = library.addToPlaylist(recordId, playlistId);
        noticeRequested(added ? navigationLabels.fillTwo(libraryText.addedToPlaylist, title, playlistName) : libraryText.addToPlaylistFailed, !added, false);
    }
    // The binding creates the playlist and adds the track in one save; the name shown is the one it keeps.
    function addToNewPlaylist(recordId, title, name) {
        const added = library.addToNewPlaylist(recordId, name);
        noticeRequested(added ? navigationLabels.fillTwo(libraryText.addedToPlaylist, title, name.trim()) : libraryText.addToPlaylistFailed, !added, false);
    }
    function locate(recordId) {
        locateStarted(library.locate(recordId));
    }
    // Closes everything this piece opened, when the owner leaves the screen.
    function dismiss() {
        removePending = false;
        newPlaylistPending = false;
        removeConfirmation.close();
        newPlaylist.close();
        menu.close();
    }
    function requestRemove() {
        removeId = menu.recordId;
        removeTitle = menu.recordTitle;
        removePending = true;
    }

    LibraryTrackMenu {
        id: menu
        objectName: root.controlId + "-track-menu"
        contract: root.contract
        controlId: root.controlId
        title: recordTitle
        playlists: root.playlistChoices
        playlistsEditable: root.playlistsEditable
        playEnabled: root.openingEnabled
        canLocate: root.library !== null && root.library.canLocate
        songEdit: root.songEdit
        onPlayRequested: root.playNow(recordId, available)
        onEnqueueRequested: root.enqueue(recordId, recordTitle)
        onPlaylistChosen: (id, name) => root.addToPlaylist(recordId, recordTitle, id, name)
        onLocateRequested: root.locate(recordId)
        onRemoveRequested: root.requestRemove()
        onNewPlaylistRequested: {
            root.newPlaylistRecordId = recordId;
            root.newPlaylistTrackTitle = recordTitle;
            root.newPlaylistPending = true;
        }
        onClosed: {
            if (root.removePending) {
                root.removePending = false;
                removeConfirmation.open();
            }
            if (root.newPlaylistPending) {
                root.newPlaylistPending = false;
                newPlaylist.name = "";
                newPlaylist.open();
            }
        }
    }
    AuroraConfirmDialog {
        id: removeConfirmation
        contract: root.contract
        controlId: root.controlId + "-remove-confirmation"
        destructive: true
        question: libraryText.removeTitle.arg(root.removeTitle)
        consequence: libraryText.removeAdvice
        confirmText: libraryText.removeConfirm
        onConfirmed: {
            root.removeStarting();
            root.removeSettled(root.library.remove(root.removeId));
        }
        onClosed: root.removalClosed()
    }
    PlaylistNameDialog {
        id: newPlaylist
        contract: root.contract
        controlId: root.controlId + "-new-playlist"
        heading: playlistsText.create
        label: playlistsText.name
        advice: libraryText.newPlaylistAdvice.arg(root.newPlaylistTrackTitle)
        confirmText: libraryText.createPlaylistAction
        onNameAccepted: name => root.addToNewPlaylist(root.newPlaylistRecordId, root.newPlaylistTrackTitle, name)
    }
}
