import QtQuick
import MusicPlayer.M0

// The measures of a track card. A shelf or a grid reads the height from here and not from the cards it built: they
// come and go while the view lays itself out, and a height that follows them makes the view lay itself out again.
QtObject {
    id: root
    required property ShellUiContract contract
    readonly property int coverSize: 150
    readonly property int titleGap: 10
    readonly property int subtitleGap: 4
    // Room for two title lines, so every card has the same height; the subtitle follows the rendered title and the free room stays below it.
    readonly property real cardHeight: coverSize + titleGap + Math.ceil(titleMetrics.height * 2) + subtitleGap + Math.ceil(captionMetrics.height)
    readonly property FontMetrics titleMetrics: FontMetrics {
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        font.weight: Font.DemiBold
    }
    readonly property FontMetrics captionMetrics: FontMetrics {
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeCaption
    }
}
