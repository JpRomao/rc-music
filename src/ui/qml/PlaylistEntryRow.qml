import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// A track of a playlist: number, title with the path (or the missing-file line) and, on hover or on the current row
// of the focused list, the move up, move down and more buttons; a missing file also shows Localizar. The list owns
// the focus and the keyboard (the row takes none), so the buttons stay out of the Tab order and every action is
// also in the row menu. Own piece, like the queue row, wearing the tokens of the library row.
ItemDelegate {
    id: root
    required property ShellUiContract contract
    property int number: 0
    property string title
    property string artist
    property string path
    // False when the file is gone: the line under the title says so and Localizar is always in view.
    property bool available: true
    // The current row of the focused list: the view keeps the keyboard focus, so the screen reader follows this.
    property bool cursorFocused: false
    property bool canMoveUp: true
    property bool canMoveDown: true
    // False while the file cannot be replaced (a save waits or a file chooser is open): Localizar stays in view, off.
    property bool canLocate: true
    signal moveUpRequested
    signal moveDownRequested
    signal locateRequested
    signal moreRequested(Item opener)
    signal contextMenuRequested(Item opener)
    signal activated
    // True when the last press of the more button did not come from the pointer (a screen reader): the menu then takes the focus.
    property bool moreByKeyboard: false
    property bool morePressedByPointer: false

    readonly property bool actionsShown: rowHover.hovered || cursorFocused
    // In high contrast the current row of a focused list wears the system selection: its ground and its ink.
    // A row whose file is gone keeps the window ground and the outline: its warning ink and Localizar do not read on
    // the selection.
    readonly property bool selected: contract.highContrast && cursorFocused && available
    readonly property color secondaryInk: {
        if (selected)
            return contract.accentTextColor;
        return actionsShown ? contract.textPrimaryColor : contract.textSecondaryColor;
    }
    readonly property color titleInk: selected ? contract.accentTextColor : contract.textPrimaryColor

    implicitWidth: 900
    implicitHeight: 52
    leftPadding: contract.spacingUnit * 2
    rightPadding: contract.spacingUnit * 2
    topPadding: 0
    bottomPadding: 0
    focusPolicy: Qt.NoFocus
    hoverEnabled: true
    Accessible.role: Accessible.ListItem
    Accessible.name: library.rowName(title, artist, available)
    Accessible.description: controls.sentencePair(path, library.rowDescription(available))
    Accessible.focusable: true
    Accessible.focused: cursorFocused
    Accessible.onPressAction: {
        if (root.available)
            root.activated();
    }

    onDoubleClicked: {
        if (root.available)
            root.activated();
    }

    HoverHandler {
        id: rowHover
    }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: root.contextMenuRequested(root)
    }

    background: Rectangle {
        objectName: "playlist-entry-background"
        radius: root.contract.radiusControl
        color: root.selected ? root.contract.selectionColor : (root.actionsShown ? root.contract.hoverColor : "transparent")
        border.width: root.contract.highContrast && root.actionsShown && !root.selected ? 2 : 0
        border.color: root.contract.textPrimaryColor
    }

    contentItem: RowLayout {
        spacing: root.contract.spacingUnit * 2
        Text {
            objectName: "playlist-entry-number"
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
                objectName: "playlist-entry-title"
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
                spacing: 4
                ShellIcon {
                    objectName: "playlist-entry-detail-icon"
                    visible: !root.available
                    iconName: "warning"
                    size: 14
                    color: root.contract.warningColor
                    Layout.alignment: Qt.AlignVCenter
                }
                Text {
                    objectName: "playlist-entry-detail"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: root.available ? root.path : labels.missingEntry(root.path)
                    textFormat: Text.PlainText
                    elide: Text.ElideMiddle
                    maximumLineCount: 1
                    color: root.available ? root.secondaryInk : root.contract.warningColor
                    font.family: root.contract.bodyFontFamily
                    font.pixelSize: root.contract.typeCaption
                    Accessible.ignored: true
                }
            }
        }
        AuroraButton {
            objectName: "playlist-entry-locate"
            Layout.alignment: Qt.AlignVCenter
            visible: !root.available
            contract: root.contract
            controlId: "playlist-entry-locate"
            kind: AuroraButton.Quiet
            compact: true
            leftPadding: 8
            iconName: "folder-open"
            enabled: root.canLocate
            activeFocusOnTab: false
            focusPolicy: Qt.NoFocus
            text: library.locateShort
            Accessible.name: library.locate.arg(root.title)
            onClicked: root.locateRequested()
        }
        AuroraIconButton {
            objectName: "playlist-entry-up"
            Layout.alignment: Qt.AlignVCenter
            visible: root.actionsShown
            enabled: root.canMoveUp
            contract: root.contract
            controlId: "playlist-entry-up"
            iconName: "arrow-up"
            drawnSize: 32
            tonal: root.selected
            activeFocusOnTab: false
            focusPolicy: Qt.NoFocus
            text: labels.moveTrackUp
            onClicked: root.moveUpRequested()
        }
        AuroraIconButton {
            objectName: "playlist-entry-down"
            Layout.alignment: Qt.AlignVCenter
            visible: root.actionsShown
            enabled: root.canMoveDown
            contract: root.contract
            controlId: "playlist-entry-down"
            iconName: "arrow-down"
            drawnSize: 32
            tonal: root.selected
            activeFocusOnTab: false
            focusPolicy: Qt.NoFocus
            text: labels.moveTrackDown
            onClicked: root.moveDownRequested()
        }
        AuroraIconButton {
            id: moreButton
            objectName: "playlist-entry-more"
            Layout.alignment: Qt.AlignVCenter
            visible: root.actionsShown
            contract: root.contract
            controlId: "playlist-entry-more"
            iconName: "more"
            drawnSize: 32
            tonal: true
            activeFocusOnTab: false
            focusPolicy: Qt.NoFocus
            text: controls.moreActionsFor.arg(root.title)
            onPressed: root.morePressedByPointer = true
            onClicked: {
                // A click that no pointer press began comes from a screen reader.
                root.moreByKeyboard = !root.morePressedByPointer;
                root.morePressedByPointer = false;
                root.moreRequested(moreButton);
            }
        }
    }

    AuroraFocusRing {
        target: root
        contract: root.contract
        inside: true
        targetRadius: root.contract.radiusControl
        shown: root.cursorFocused
    }

    PlaylistsText {
        id: labels
    }
    LibraryText {
        id: library
    }
    ControlsText {
        id: controls
    }
}
