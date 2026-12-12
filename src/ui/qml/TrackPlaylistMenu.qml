pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// The playlists several tracks can go to at once: the saved playlists and, where the tracks are already files,
// a new one.
AuroraMenu {
    id: root

    // The prefix of every item id.
    property string controlId
    // Saved playlists, each with `id` and `name`.
    property var playlists: []
    // Whether the new playlist item is offered, and whether a playlist can be created now.
    property bool newShown: true
    property bool playlistsEditable: false

    signal playlistChosen(string id, string name)
    signal newPlaylistRequested

    implicitWidth: 248

    LibraryText {
        id: labels
    }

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
        onObjectAdded: (index, object) => root.insertItem(index, object)
        onObjectRemoved: (index, object) => root.removeItem(object)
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
        visible: root.newShown && root.playlists.length > 0
        height: visible ? implicitHeight : 0
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-playlist-new"
        iconName: "plus"
        text: labels.newPlaylistAction
        visible: root.newShown
        height: visible ? implicitHeight : 0
        enabled: root.newShown && root.playlistsEditable
        onTriggered: {
            if (enabled)
                root.newPlaylistRequested();
        }
    }
}
