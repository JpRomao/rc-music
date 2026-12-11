pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// The menu of a library track: play now, enqueue, add to a playlist (or to a new one), edit its information, locate (only
// for a missing file) and remove.
AuroraMenu {
    id: root

    // The prefix of every item id.
    property string controlId
    property string recordId
    property string recordTitle
    property bool available: true
    property bool canLocate: false
    // What edits the information of a song, and the file to edit.
    property var songEdit: null
    property string filePath
    // False while the player cannot open anything (a file chooser is open).
    property bool playEnabled: true
    // Saved playlists, each with `id` and `name`.
    property var playlists: []
    // False while the playlists cannot change (not loaded, busy or a file chooser is open): none can be created.
    property bool playlistsEditable: false

    signal playRequested
    signal enqueueRequested
    signal playlistChosen(string id, string name)
    signal newPlaylistRequested
    signal locateRequested
    signal removeRequested

    // The playlists submenu is a popup of its own: the page counts it as open UI too.
    readonly property bool submenuOpen: playlistMenu.visible

    implicitWidth: 248

    LibraryText {
        id: labels
    }

    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-play"
        iconName: "play"
        text: labels.playNow
        shortcutText: labels.playNowShortcut
        enabled: root.available && root.playEnabled
        Accessible.description: root.available ? labels.playNowDescription : labels.unavailableReason
        onTriggered: root.playRequested()
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-enqueue"
        iconName: "plus"
        text: labels.enqueueAction
        enabled: root.available
        Accessible.description: root.available ? labels.enqueueDescription : labels.unavailableReason
        onTriggered: root.enqueueRequested()
    }
    AuroraMenu {
        id: playlistMenu
        objectName: root.controlId + "-menu-playlists"
        contract: root.contract
        iconName: "playlist"
        title: labels.addToPlaylistAction
        itemDescription: labels.unavailableDescription(root.available)
        enabled: root.available

        Instantiator {
            model: root.playlists
            delegate: AuroraMenuItem {
                id: choice
                required property var modelData
                contract: root.contract
                controlId: root.controlId + "-playlist-choice-" + choice.modelData.id
                text: choice.modelData.name
                onTriggered: root.playlistChosen(choice.modelData.id, choice.modelData.name)
            }
            onObjectAdded: (index, object) => playlistMenu.insertItem(index, object)
            onObjectRemoved: (index, object) => playlistMenu.removeItem(object)
        }
        AuroraMenuItem {
            contract: root.contract
            controlId: root.controlId + "-playlist-none"
            text: labels.noPlaylists
            visible: root.playlists.length === 0
            enabled: false
            height: visible ? implicitHeight : 0
        }
        AuroraMenuSeparator {
            contract: root.contract
            visible: root.playlists.length > 0
            height: visible ? implicitHeight : 0
        }
        AuroraMenuItem {
            contract: root.contract
            controlId: root.controlId + "-playlist-new"
            iconName: "plus"
            text: labels.newPlaylistAction
            enabled: root.playlistsEditable
            onTriggered: {
                if (enabled)
                    root.newPlaylistRequested();
            }
        }
    }
    SongEditMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-edit"
        songEdit: root.songEdit
        path: root.filePath
        available: root.available
    }
    AuroraMenuItem {
        id: locateItem
        contract: root.contract
        controlId: root.controlId + "-menu-locate"
        iconName: "folder-open"
        text: labels.locateAction
        visible: !root.available && root.canLocate
        enabled: visible
        height: visible ? implicitHeight : 0
        onTriggered: root.locateRequested()
    }
    AuroraMenuSeparator {
        contract: root.contract
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-remove"
        iconName: "trash"
        text: labels.removeAction
        danger: true
        onTriggered: root.removeRequested()
    }
}
