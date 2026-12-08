import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// Visible name above a field: it repeats the accessible name, so readers skip it.
Text {
    id: label

    required property ShellUiContract contract
    // Body-size secondary text (lyrics forms); false is the bold caption used by the room dialogs.
    property bool secondary: false

    Layout.fillWidth: true
    textFormat: Text.PlainText
    wrapMode: secondary ? Text.WordWrap : Text.Wrap
    color: secondary ? contract.textSecondaryColor : contract.textPrimaryColor
    font.family: contract.bodyFontFamily
    font.pixelSize: secondary ? contract.typeBody : contract.typeCaption
    font.weight: secondary ? Font.Normal : Font.DemiBold
    Accessible.ignored: true
}
