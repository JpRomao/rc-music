pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// The menu of a track of a playlist, in the order of the spec: play now and add to the queue, then move up, move down
// and locate, and, apart, the removal. It acts on one occurrence (entryId): the same file twice is two entries. Every
// item checks its own state before it asks, and the page checks that the entry is still in the open playlist.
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

    // The reason a queue action is off: the file is gone, or the queue is the host's.
    function queueReason() {
        if (!available)
            return library.unavailableReason;
        if (roomGuest)
            return queue.guestLocalQueueHeld;
        return "";
    }

    AuroraMenuItem {
        id: playItem
        contract: root.contract
        controlId: root.controlId + "-menu-play"
        iconName: "play"
        text: library.playNow
        // Tocar agora arrives with the next task.
        visible: false
        height: visible ? implicitHeight : 0
        enabled: root.targetValid && root.available && root.canPlay && root.openingEnabled && !root.roomGuest
        Accessible.description: root.queueReason()
        onTriggered: {
            if (enabled)
                root.playRequested();
        }
    }
    AuroraMenuItem {
        id: enqueueItem
        contract: root.contract
        controlId: root.controlId + "-menu-enqueue"
        iconName: "plus"
        text: library.enqueueAction
        // Adicionar à fila of one track arrives with the next task.
        visible: false
        height: visible ? implicitHeight : 0
        enabled: root.targetValid && root.available && root.canPlay && !root.roomGuest
        Accessible.description: root.queueReason()
        onTriggered: {
            if (enabled)
                root.enqueueRequested();
        }
    }
    AuroraMenuSeparator {
        objectName: root.controlId + "-menu-separator-play"
        contract: root.contract
        visible: playItem.visible || enqueueItem.visible
        height: visible ? implicitHeight : 0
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
