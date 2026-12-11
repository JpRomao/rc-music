pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// The menu of a track of a playlist, in the order of the spec: play now, add to the queue and edit the information, then
// move up, move down and locate, and, apart, the removal. It acts on one occurrence (entryId): the same file twice is two
// entries. Every item checks its own state before it asks, and the page checks that the entry is still in the open
// playlist.
AuroraMenu {
    id: root

    // The prefix of every item id.
    property string controlId
    property string entryId
    property bool available: true
    property bool first: false
    property bool last: false
    // True while the playlists can change: loaded, not saving, nothing pending and no file chooser open.
    property bool canEdit: false
    // True while a missing file can be replaced (the file chooser is free).
    property bool canLocate: false
    // True while a track can go to the queue: loaded and allowed, even during a save.
    property bool canPlay: false
    // False while the player cannot open anything (a file chooser is open).
    property bool openingEnabled: true
    // A guest of a listening room: the queue is the host's, so the actions on it wait.
    property bool roomGuest: false
    // What edits the information of a song, and the file to edit.
    property var songEdit: null
    property string filePath
    // The menu still names an entry of the open playlist; the page clears entryId when the entry leaves.
    readonly property bool targetValid: entryId.length > 0

    signal playRequested
    signal enqueueRequested
    signal moveRequested(int offset)
    signal locateRequested
    signal removeRequested

    objectName: controlId + "-menu"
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

    // The description of a queue action: the reason it is off (the file is gone, or the queue is the host queue) or what it does.
    function queueReason(works: string): string {
        if (!available)
            return library.unavailableReason;
        if (roomGuest)
            return queue.guestLocalQueueHeld;
        return works;
    }

    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-play"
        iconName: "play"
        text: library.playNow
        shortcutText: library.playNowShortcut
        enabled: root.targetValid && root.available && root.canPlay && root.openingEnabled && !root.roomGuest
        Accessible.name: library.playNowName.arg(root.title)
        Accessible.description: root.queueReason(library.playNowDescription)
        onTriggered: {
            if (enabled)
                root.playRequested();
        }
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-enqueue"
        iconName: "plus"
        text: library.enqueueAction
        enabled: root.targetValid && root.available && root.canPlay && !root.roomGuest
        Accessible.description: root.queueReason(library.enqueueDescription)
        onTriggered: {
            if (enabled)
                root.enqueueRequested();
        }
    }
    SongEditMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-edit"
        songEdit: root.songEdit
        path: root.filePath
        available: root.available
        targetValid: root.targetValid
    }
    AuroraMenuSeparator {
        objectName: root.controlId + "-menu-separator-play"
        contract: root.contract
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-up"
        iconName: "arrow-up"
        text: queue.moveUp
        enabled: root.targetValid && !root.first && root.canEdit
        onTriggered: {
            if (enabled)
                root.moveRequested(-1);
        }
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-down"
        iconName: "arrow-down"
        text: queue.moveDown
        enabled: root.targetValid && !root.last && root.canEdit
        onTriggered: {
            if (enabled)
                root.moveRequested(1);
        }
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-locate"
        iconName: "folder-open"
        text: library.locateAction
        enabled: root.targetValid && root.canLocate
        onTriggered: {
            if (enabled)
                root.locateRequested();
        }
    }
    AuroraMenuSeparator {
        objectName: root.controlId + "-menu-separator-remove"
        contract: root.contract
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-remove"
        iconName: "minus"
        text: labels.remove
        danger: true
        enabled: root.targetValid && root.canEdit
        onTriggered: {
            if (enabled)
                root.removeRequested();
        }
    }
}
