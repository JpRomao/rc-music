import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// Floating notice over the window: icon, title and actions in one row, an indeterminate progress bar, a counts line
// and advice. Whoever uses it positions it; the piece is not a Popup, so it does not fence Tab, and it announces
// nothing on its own.
Control {
    id: root

    required property ShellUiContract contract
    required property string controlId
    property string iconName: "folder-open"
    property string title
    // The counts line, below the bar.
    property string text
    // Extra text, wrapped; when empty, it disappears.
    property string advice
    // The AuroraNotice tones: with Warning and Error, the icon and the left stripe take the tone color.
    property int tone: AuroraNotice.Info
    // Shows the bar.
    property bool busy: false
    // Animates the bar; with reduced motion, whoever uses it passes false and the bar stays still, in view.
    property bool running: false
    property string barObjectName: controlId + "-bar"
    // The object names of the counts line and the advice; whoever uses it can give its own.
    property string textObjectName: "floating-notice-text"
    property string adviceObjectName: "floating-notice-advice"
    // AuroraButton buttons (Quiet or Tonal) to the right of the title.
    default property alias actions: actionsRow.data

    readonly property bool toned: tone === AuroraNotice.Warning || tone === AuroraNotice.Error
    // When the whole title and the actions do not fit together in the first row, the actions drop to a row of
    // their own at the end of the card, on the right, and the title gets the full width.
    readonly property bool actionsBelow: actionsRow.implicitWidth > 0 && titleRow.spacing * 2 + icon.implicitWidth + titleText.implicitWidth + actionsRow.implicitWidth > availableWidth
    readonly property color toneColor: tone === AuroraNotice.Error ? contract.errorColor : (tone === AuroraNotice.Warning ? contract.warningColor : contract.textSecondaryColor)

    ControlsText {
        id: controlsText
    }

    objectName: controlId
    topPadding: 14
    bottomPadding: 14
    leftPadding: 16
    rightPadding: 16
    implicitWidth: 380
    implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding

    Accessible.role: Accessible.StaticText
    Accessible.id: controlId
    Accessible.name: controlsText.noticeName(controlsText.noticeName(title, text), advice)

    background: Rectangle {
        radius: root.contract.radiusLarge
        color: root.contract.highContrast ? root.contract.canvasColor : root.contract.surfaceRaisedColor
        border.width: root.contract.highContrast ? 2 : 0
        border.color: root.contract.textPrimaryColor

        AuroraShadow {
            contract: root.contract
            radius: parent.radius
        }
        // The left stripe, between the corner curves.
        Rectangle {
            objectName: "floating-notice-stripe"
            visible: root.toned
            x: parent.border.width
            y: parent.radius
            width: 3
            height: Math.max(0, parent.height - 2 * parent.radius)
            radius: 1.5
            color: root.toneColor
        }
    }

    contentItem: ColumnLayout {
        spacing: 8

        RowLayout {
            id: titleRow
            spacing: 12
            Layout.fillWidth: true

            ShellIcon {
                id: icon
                objectName: "floating-notice-icon"
                iconName: root.iconName
                size: 20
                color: root.toneColor
                Layout.alignment: Qt.AlignVCenter
            }
            Text {
                id: titleText
                objectName: "floating-notice-title"
                visible: text.length > 0
                text: root.title
                textFormat: Text.PlainText
                color: root.contract.textPrimaryColor
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeBody
                font.weight: Font.DemiBold
                maximumLineCount: 1
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
            }
            // The actions live here or, without room, in the end row (actionsBelow).
            RowLayout {
                id: actionsRow
                parent: root.actionsBelow ? bottomRow : titleRow
                spacing: 8
                visible: children.length > 0
                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            }
        }
        // Indeterminate bar: a 30% stretch runs from left to right, in a loop, only with running.
        // Stopped, it shows the track with the stretch at the start.
        Rectangle {
            id: bar
            objectName: root.barObjectName
            readonly property bool running: root.busy && root.running
            visible: root.busy
            implicitHeight: 4
            radius: 2
            color: root.contract.highContrast ? root.contract.canvasColor : root.contract.dividerColor
            border.width: root.contract.highContrast ? 1 : 0
            border.color: root.contract.textPrimaryColor
            clip: true
            Layout.fillWidth: true
            Layout.preferredHeight: 4
            Accessible.role: Accessible.ProgressBar
            Accessible.name: root.title

            onRunningChanged: {
                if (!running)
                    segment.x = 0;
            }

            Rectangle {
                id: segment
                objectName: "floating-notice-bar-segment"
                x: 0
                width: bar.width * 0.3
                height: bar.height
                radius: 2
                color: root.contract.accentColor
            }
            NumberAnimation {
                objectName: "floating-notice-bar-sweep"
                target: segment
                property: "x"
                from: -segment.width
                to: bar.width
                duration: 1200
                loops: Animation.Infinite
                running: bar.running
            }
        }
        Text {
            objectName: root.textObjectName
            visible: text.length > 0
            text: root.text
            textFormat: Text.PlainText
            color: root.contract.textSecondaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Text {
            objectName: root.adviceObjectName
            visible: text.length > 0
            text: root.advice
            textFormat: Text.PlainText
            color: root.contract.textPrimaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
        // The actions row for when they do not fit beside the title.
        RowLayout {
            id: bottomRow
            objectName: "floating-notice-bottom-actions"
            visible: root.actionsBelow
            spacing: 0
            Layout.fillWidth: true

            Item {
                Layout.fillWidth: true
            }
        }
    }
}
