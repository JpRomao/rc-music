import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// A result of the online search: number, title with channel, length and the badge of a Letras page, then the
// preview and the download (or the mark that it was requested). The list owns the focus and the keyboard (the row
// takes none), so the two buttons stay out of the Tab order; they stay in the row for the pointer and for a screen
// reader, and the row menu offers the same two actions to the keyboard.
ItemDelegate {
    id: root
    required property ShellUiContract contract
    property int number: 0
    property string title
    property string channel
    property string durationText
    // True once the download of this result was sent to Activity.
    property bool requested: false
    // True when a Letras link came along with the result.
    property bool hasLyricsPage: false
    property bool downloadEnabled: true
    property bool previewEnabled: true
    // The current row of the focused list: the view keeps the keyboard focus, so the screen reader follows this.
    property bool cursorFocused: false
    signal downloadRequested
    signal previewRequested
    signal contextMenuRequested(Item opener)

    readonly property bool emphasized: rowHover.hovered || highlighted
    // In high contrast the current row of a focused list wears the system selection: its ground and its ink.
    readonly property bool selected: contract.highContrast && highlighted
    readonly property color secondaryInk: {
        if (selected)
            return contract.accentTextColor;
        return emphasized ? contract.textPrimaryColor : contract.textSecondaryColor;
    }
    readonly property color titleInk: selected ? contract.accentTextColor : contract.textPrimaryColor

    implicitWidth: 900
    implicitHeight: 60
    leftPadding: contract.spacingUnit * 2
    rightPadding: contract.spacingUnit * 2
    topPadding: 0
    bottomPadding: 0
    focusPolicy: Qt.NoFocus
    hoverEnabled: true
    Accessible.role: Accessible.ListItem
    Accessible.name: labels.resultName(title, channel, durationText)
    Accessible.description: labels.resultDescription(title, requested, hasLyricsPage)
    Accessible.focusable: true
    Accessible.focused: cursorFocused

    HoverHandler {
        id: rowHover
    }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: root.contextMenuRequested(root)
    }

    background: Rectangle {
        objectName: "search-result-background"
        color: root.selected ? root.contract.selectionColor : (root.emphasized ? root.contract.hoverColor : "transparent")
        border.width: root.contract.highContrast && root.emphasized && !root.selected ? 2 : 0
        border.color: root.contract.textPrimaryColor
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: root.contract.highContrast ? root.contract.borderColor : root.contract.dividerColor
        }
    }

    contentItem: RowLayout {
        spacing: root.contract.spacingUnit * 2
        Text {
            objectName: "search-result-number"
            Layout.preferredWidth: 22
            Layout.alignment: Qt.AlignVCenter
            text: root.number
            textFormat: Text.PlainText
            color: root.secondaryInk
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            Accessible.ignored: true
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            spacing: 2
            Text {
                objectName: "search-result-title"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: root.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                color: root.titleInk
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeBody
                font.weight: Font.DemiBold
                Accessible.ignored: true
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: root.contract.spacingUnit
                Text {
                    objectName: "search-result-subtitle"
                    Layout.minimumWidth: 0
                    Layout.alignment: Qt.AlignVCenter
                    text: labels.resultSubtitle(root.channel, root.durationText)
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: root.secondaryInk
                    font.family: root.contract.bodyFontFamily
                    font.pixelSize: root.contract.typeCaption
                    Accessible.ignored: true
                }
                AuroraChip {
                    objectName: "search-result-lyrics"
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.hasLyricsPage
                    contract: root.contract
                    iconName: "lyrics"
                    text: labels.lyricsBadge
                    Accessible.name: labels.lyricsBadgeName
                }
                Item {
                    Layout.fillWidth: true
                }
            }
        }
        AuroraIconButton {
            Layout.alignment: Qt.AlignVCenter
            contract: root.contract
            controlId: "search-preview"
            iconName: "youtube"
            tonal: root.selected
            drawnSize: 36
            enabled: root.previewEnabled
            activeFocusOnTab: false
            focusPolicy: Qt.NoFocus
            text: labels.previewName.replace(/%1/g, () => root.title)
            onClicked: root.previewRequested()
        }
        AuroraButton {
            Layout.alignment: Qt.AlignVCenter
            contract: root.contract
            controlId: "search-download"
            visible: !root.requested
            enabled: root.downloadEnabled
            kind: AuroraButton.Tonal
            compact: true
            iconName: "activity"
            activeFocusOnTab: false
            focusPolicy: Qt.NoFocus
            text: labels.download
            Accessible.name: labels.downloadName.replace(/%1/g, () => root.title)
            onClicked: root.downloadRequested()
        }
        AuroraFeedback {
            objectName: "search-requested"
            Layout.alignment: Qt.AlignVCenter
            visible: root.requested
            contract: root.contract
            tone: AuroraFeedback.Success
            inkColor: root.selected ? root.contract.accentTextColor : toneColor
            text: labels.requested
            Accessible.name: labels.requestedName.replace(/%1/g, () => root.title)
        }
    }

    AuroraFocusRing {
        target: root
        contract: root.contract
        inside: true
        targetRadius: 0
        shown: root.highlighted
    }

    SearchText {
        id: labels
    }
}
