pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// The menu of a playlist, from the more button of the card or from its row in the chooser: play now and add to the
// queue, then the edits (the queue's tracks, the name) and, apart, the deletion. Every item checks its own state
// before it asks: a screen reader can trigger an item the menu shows disabled.
AuroraMenu {
    id: root

    property string playlistName
    property bool hasTracks: false
    property bool queueHasTracks: false
    // True while the playlists can change: loaded, not saving, nothing pending and no file chooser open.
    property bool canEdit: false
    // True while the playlist can go to the queue: loaded and allowed, even during a save.
    property bool canPlay: false
    // False while the player cannot open anything (a file chooser is open).
    property bool openingEnabled: true
    // A guest of a listening room: the queue is the host's, so the actions on it wait.
    property bool roomGuest: false

    signal playRequested
    signal enqueueRequested
    signal addQueueRequested
    signal renameRequested
    signal deleteRequested

    objectName: "playlist-menu"
    title: playlistName
    implicitWidth: 248

    PlaylistsText {
        id: labels
    }
    LibraryText {
        id: library
    }
    QueueText {
        id: queue
    }

    AuroraMenuItem {
        contract: root.contract
        controlId: "playlist-menu-play"
        iconName: "play"
        text: library.playNow
        // Tocar agora arrives with the next task.
        visible: false
        height: visible ? implicitHeight : 0
        enabled: root.hasTracks && root.canPlay && root.openingEnabled && !root.roomGuest
        onTriggered: {
            if (enabled)
                root.playRequested();
        }
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: "playlist-menu-enqueue"
        iconName: "plus"
        text: labels.addToQueue
        enabled: root.hasTracks && root.canPlay && !root.roomGuest
        Accessible.description: root.roomGuest ? queue.guestLocalQueueHeld : ""
        onTriggered: {
            if (enabled)
                root.enqueueRequested();
        }
    }
    AuroraMenuSeparator {
        objectName: "playlist-menu-separator-edit"
        contract: root.contract
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: "playlist-menu-add-queue"
        iconName: "list-plus"
        text: labels.addCurrentQueue
        enabled: root.queueHasTracks && root.canEdit
        onTriggered: {
            if (enabled)
                root.addQueueRequested();
        }
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: "playlist-menu-rename"
        iconName: "pencil"
        text: labels.renameAction
        enabled: root.canEdit
        onTriggered: {
            if (enabled)
                root.renameRequested();
        }
    }
    AuroraMenuSeparator {
        objectName: "playlist-menu-separator-delete"
        contract: root.contract
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: "playlist-menu-delete"
        iconName: "trash"
        text: labels.deleteMenuAction
        danger: true
        enabled: root.canEdit
        onTriggered: {
            if (enabled)
                root.deleteRequested();
        }
    }
}
