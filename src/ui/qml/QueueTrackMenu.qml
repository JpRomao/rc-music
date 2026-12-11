pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// The menu of a queue occurrence: play now, lyric versions, edit the information, retry and locate (only for a track that
// does not play), move and remove. The owner binds the target (`occurrenceId`, its live row and state) and the actions.
AuroraMenu {
    id: root

    required property PlayerPresenter presenter
    // The prefix of every item id.
    property string controlId
    property string occurrenceId
    // The row of the target and the number of rows in the queue (the menu's own `count` counts items).
    property int row: -1
    property int queueCount: 0
    property bool available: true
    property var errorCode: ""
    // False once the target left the queue or is not the one the menu was opened for: every item is off.
    property bool targetValid: false
    property bool lyricsShown: false
    property bool lyricsEnabled: false
    property bool editEnabled: false
    // What edits the information of a song.
    property var songEdit: null

    // The single rule for a track that does not play: relocated, and whether it may be retried now.
    function isRelocated(trackAvailable, trackErrorCode) {
        return !trackAvailable && trackErrorCode === "source_relocated";
    }
    function canRetry(trackOccurrenceId, trackAvailable) {
        return !presenter.usesFrozenFixture && !presenter.exiting && !presenter.selectingAudioFiles && trackOccurrenceId.length > 0 && !trackAvailable && presenter.retryingOccurrenceId.length === 0 && presenter.locatingOccurrenceId.length === 0 && presenter.playbackState !== PlayerPresenter.Loading;
    }
    function canPlayRelocated(trackOccurrenceId, trackAvailable, trackErrorCode) {
        return isRelocated(trackAvailable, trackErrorCode) && canRetry(trackOccurrenceId, trackAvailable);
    }
    readonly property bool relocated: isRelocated(available, errorCode)
    readonly property bool retryEnabled: canRetry(occurrenceId, available)
    readonly property bool locateEnabled: !presenter.usesFrozenFixture && presenter.fileLocationAvailable && !presenter.exiting && !presenter.selectingAudioFiles && occurrenceId.length > 0 && !available && presenter.retryingOccurrenceId.length === 0 && presenter.locatingOccurrenceId.length === 0
    readonly property bool playEnabled: targetValid && (available || canPlayRelocated(occurrenceId, available, errorCode))

    signal playRequested
    signal lyricsRequested
    signal retryRequested
    signal locateRequested
    signal moveRequested(int offset)
    signal removeRequested

    implicitWidth: 248

    QueueText {
        id: labels
    }

    AuroraMenuItem {
        id: playItem
        contract: root.contract
        controlId: root.controlId + "-menu-play-now"
        iconName: "play"
        text: labels.playNow
        shortcutText: labels.shortcutPlay
        enabled: root.playEnabled
        Accessible.description: labels.playNowDescription(root.available, root.relocated, root.errorCode)
        onTriggered: {
            if (playItem.enabled)
                root.playRequested();
        }
    }
    AuroraMenuItem {
        id: lyricsItem
        contract: root.contract
        controlId: root.controlId + "-menu-add-lyrics-variant"
        iconName: "lyrics"
        text: labels.manageLyrics
        visible: root.lyricsShown
        enabled: visible && root.targetValid && root.available && root.lyricsEnabled
        height: visible ? implicitHeight : 0
        onTriggered: {
            if (lyricsItem.enabled)
                root.lyricsRequested();
        }
    }
    SongEditMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-edit"
        songEdit: root.songEdit
        path: root.songEdit !== null && root.available ? root.presenter.queuedFilePath(root.occurrenceId) : ""
        available: root.available
        targetValid: root.targetValid
    }
    AuroraMenuItem {
        id: retryItem
        contract: root.contract
        controlId: root.controlId + "-menu-retry"
        iconName: "retry"
        text: labels.retry
        visible: root.occurrenceId.length > 0 && (!root.available || root.occurrenceId === root.presenter.retryingOccurrenceId)
        enabled: visible && root.targetValid && root.retryEnabled
        height: visible ? implicitHeight : 0
        Accessible.description: root.presenter.retryingOccurrenceId.length > 0 ? labels.retrying : labels.retryDescription
        onTriggered: {
            if (retryItem.enabled)
                root.retryRequested();
        }
    }
    AuroraMenuItem {
        id: locateItem
        contract: root.contract
        controlId: root.controlId + "-menu-locate"
        iconName: "folder-open"
        text: labels.locate
        visible: root.occurrenceId.length > 0 && !root.available && root.presenter.fileLocationAvailable
        enabled: visible && root.targetValid && root.locateEnabled
        height: visible ? implicitHeight : 0
        Accessible.description: root.presenter.locatingOccurrenceId.length > 0 ? labels.locating : labels.locateDescription
        onTriggered: {
            if (locateItem.enabled)
                root.locateRequested();
        }
    }
    AuroraMenuSeparator {
        contract: root.contract
    }
    AuroraMenuItem {
        id: moveUpItem
        contract: root.contract
        controlId: root.controlId + "-menu-move-up"
        iconName: "arrow-up"
        text: labels.moveUp
        shortcutText: labels.shortcutMoveUp
        enabled: root.targetValid && root.editEnabled && root.row > 0
        onTriggered: {
            if (moveUpItem.enabled)
                root.moveRequested(-1);
        }
    }
    AuroraMenuItem {
        id: moveDownItem
        contract: root.contract
        controlId: root.controlId + "-menu-move-down"
        iconName: "arrow-down"
        text: labels.moveDown
        shortcutText: labels.shortcutMoveDown
        enabled: root.targetValid && root.editEnabled && root.row >= 0 && root.row < root.queueCount - 1
        onTriggered: {
            if (moveDownItem.enabled)
                root.moveRequested(1);
        }
    }
    AuroraMenuSeparator {
        contract: root.contract
    }
    AuroraMenuItem {
        id: removeItem
        contract: root.contract
        controlId: root.controlId + "-menu-remove"
        iconName: "minus"
        text: labels.removeFromQueue
        shortcutText: labels.shortcutRemove
        danger: true
        enabled: root.targetValid && root.editEnabled
        onTriggered: {
            if (removeItem.enabled)
                root.removeRequested();
        }
    }
}
