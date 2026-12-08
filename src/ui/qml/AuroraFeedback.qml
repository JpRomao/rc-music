import QtQuick
import MusicPlayer.M0

// Inline feedback, like the copy confirmation: icon and text in the tone color.
Row {
    id: root

    enum Tone {
        Success,
        Warning,
        Error
    }

    required property ShellUiContract contract
    property string text
    property int tone: AuroraFeedback.Success

    // Longer than this, the text wraps; negative means no limit.
    property real maximumWidth: -1
    property color inkColor: toneColor
    readonly property color toneColor: tone === AuroraFeedback.Error ? contract.errorColor : (tone === AuroraFeedback.Warning ? contract.warningColor : contract.successColor)

    spacing: 6
    visible: text.length > 0
    Accessible.role: Accessible.StaticText
    Accessible.name: text

    ShellIcon {
        id: icon
        objectName: "feedback-icon"
        iconName: root.tone === AuroraFeedback.Error ? "warning-circle" : (root.tone === AuroraFeedback.Warning ? "warning" : "check-circle")
        size: 16
        color: root.inkColor
        anchors.verticalCenter: parent.verticalCenter
    }
    Text {
        objectName: "feedback-text"
        text: root.text
        textFormat: Text.PlainText
        color: root.inkColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeCaption
        wrapMode: Text.Wrap
        width: root.maximumWidth < 0 ? implicitWidth : Math.min(implicitWidth, Math.max(0, root.maximumWidth - icon.width - root.spacing))
        anchors.verticalCenter: parent.verticalCenter
    }
}
