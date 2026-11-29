pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// The cover of a playlist: the first cover whole, or a 2x2 grid when it has four. Without covers it wears the
// default cover. Decorative: the name and the count beside it say what it is.
Item {
    id: root
    required property ShellUiContract contract
    // Up to four covers, in the order of the playlist; the rest is ignored.
    property list<url> artworkSources
    property real size: 44
    readonly property real gap: 2
    readonly property real radius: size >= 72 ? 12 : 8
    readonly property bool grid: artworkSources.length >= 4
    readonly property int tileCount: grid ? 4 : 1
    readonly property real tileSize: grid ? (size - gap) / 2 : size

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size
    Accessible.ignored: true

    Repeater {
        model: root.tileCount

        TrackArtwork {
            required property int index
            objectName: "playlist-mosaic-tile-" + index
            imageObjectName: "playlist-mosaic-image-" + index
            contract: root.contract
            x: root.grid ? (index % 2) * (root.tileSize + root.gap) : 0
            y: root.grid ? Math.floor(index / 2) * (root.tileSize + root.gap) : 0
            width: root.tileSize
            height: root.tileSize
            radius: root.grid ? Math.max(2, root.radius / 2) : root.radius
            source: root.artworkSources.length > 0 ? root.artworkSources[index] : root.contract.trackSource
        }
    }
}
