import QtQuick
import QtQuick.Controls
import MusicPlayer.M0

// A track card of a home shelf or of the library grid: the cover, a title of up to two lines and one subtitle
// line. The card is a button (click, Enter and the screen reader play it). The shelf walks the cards with Tab;
// the card only keeps the list's current index on itself.
ItemDelegate {
    id: root
    required property ShellUiContract contract
    property string title
    property string subtitle
    property bool subtitleWarning: false
    property url artworkSource
    property bool playing: false
    property string accessibleName
    // Shows the play, enqueue and more actions over the cover: on hover or highlight, or when the host says so.
    property bool actionsShown: (cardHover.hovered || highlighted || activeFocus) && !selecting
    // False when the track is already in the queue: only play and more stay.
    property bool enqueueShown: true
    // False where the host offers no track menu (a room guest): the more button stays away.
    property bool moreShown: true
    property bool unavailableBadge: false
    // False while the player cannot open anything: the play button and the activation do nothing.
    property bool playEnabled: true
    // A click plays at once (shelves); otherwise it only selects and the double click plays (grid).
    property bool activateOnClick: true
    // The current card of a focused view that keeps the keyboard focus itself: the screen reader follows this.
    property bool cursorFocused: false
    // The selection of several tracks (library grid): the cover shows the check mark, a click marks the card and the
    // actions stay away. Ctrl+click and Shift+click mark it even with the selection off, when markable.
    property bool selecting: false
    property bool marked: false
    property bool markable: false
    signal activated
    // A click that marks: the modifiers say whether it extends from the last mark (Shift).
    signal markRequested(int modifiers)
    signal selected
    signal playRequested
    signal enqueueRequested
    signal moreRequested(Item opener)
    signal contextMenuRequested(Item opener)
    // What asked for the menu last: a key or a screen reader (true) or the pointer (false). The host reads it in the
    // handler of contextMenuRequested and moreRequested, to put the focus in a menu a keyboard user opened.
    property bool contextMenuByKeyboard: false
    // True from the pointer press on the more button until its click.
    property bool morePressedByPointer: false

    readonly property int coverSize: metrics.coverSize

    width: coverSize
    implicitWidth: coverSize
    implicitHeight: metrics.cardHeight
    padding: 0
    // An unavailable card is dimmed as in the mockup (60%): the cover and the texts, not the chip, which keeps its
    // contrast; the reason is in the accessible description.
    readonly property real dimmedOpacity: unavailableBadge ? 0.6 : 1
    hoverEnabled: true
    focusPolicy: Qt.ClickFocus
    Accessible.role: selecting ? Accessible.CheckBox : Accessible.Button
    Accessible.checkable: selecting
    Accessible.checked: selecting && marked
    Accessible.name: accessibleName
    Accessible.focusable: enabled
    Accessible.focused: activeFocus || cursorFocused
    Accessible.onPressAction: {
        if (root.selecting)
            root.markRequested(Qt.NoModifier);
        else
            root.activate();
    }

    function activate() {
        if (root.enabled && !root.unavailableBadge && root.playEnabled)
            root.activated();
    }

    HoverHandler {
        id: cardHover
    }

    onClicked: {
        if (root.activateOnClick)
            activate();
        else if (root.enabled)
            root.selected();
    }
    onDoubleClicked: {
        if (!root.activateOnClick && !root.selecting)
            activate();
    }
    // A click that marks: any click while selecting, Ctrl+click and Shift+click when markable. The grab is passive,
    // so the card still becomes current; a double click marks and unmarks, and never plays while selecting.
    TapHandler {
        id: markTap
        enabled: root.selecting || root.markable
        acceptedButtons: Qt.LeftButton
        onTapped: {
            const modifiers = markTap.point.modifiers & (Qt.ControlModifier | Qt.ShiftModifier);
            if (root.selecting || modifiers !== Qt.NoModifier)
                root.markRequested(modifiers);
        }
    }
    Keys.onReturnPressed: event => {
        root.activate();
        event.accepted = true;
    }
    Keys.onEnterPressed: event => {
        root.activate();
        event.accepted = true;
    }
    Keys.onMenuPressed: event => {
        root.contextMenuByKeyboard = true;
        root.contextMenuRequested(root);
        event.accepted = true;
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier)) {
            root.contextMenuByKeyboard = true;
            root.contextMenuRequested(root);
            event.accepted = true;
        }
    }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: {
            root.contextMenuByKeyboard = false;
            root.contextMenuRequested(root);
        }
    }
    onActiveFocusChanged: {
        const view = root.ListView.view;
        if (!activeFocus || !view)
            return;
        const row = view.indexAt(root.x + root.width / 2, root.y + root.height / 2);
        if (row >= 0) {
            view.currentIndex = row;
            view.positionViewAtIndex(row, ListView.Contain);
        }
    }

    AuroraTrackCardMetrics {
        id: metrics
        contract: root.contract
    }

    background: null
    contentItem: Item {
        TrackArtwork {
            id: artwork
            objectName: "shelf-card-artwork"
            width: root.coverSize
            height: root.coverSize
            radius: root.contract.radiusMedium
            opacity: root.dimmedOpacity
            contract: root.contract
            source: root.artworkSource
        }
        TrackCheck {
            objectName: "shelf-card-check"
            x: 8
            y: 8
            visible: root.selecting
            contract: root.contract
            marked: root.marked
        }
        AuroraChip {
            objectName: "shelf-card-playing"
            x: 8
            y: artwork.height - height - 8
            visible: root.playing && !root.actionsShown
            contract: root.contract
            tone: AuroraChip.Accent
            iconName: "waveform"
            text: labels.playingBadge
            Accessible.ignored: true
        }
        AuroraChip {
            objectName: "shelf-card-unavailable"
            x: 8
            y: artwork.height - height - 8
            visible: root.unavailableBadge
            contract: root.contract
            tone: AuroraChip.Warning
            iconName: "warning"
            text: libraryLabels.unavailable
            Accessible.ignored: true
        }
        AuroraIconButton {
            id: playButton
            objectName: "shelf-card-play"
            x: artwork.width - 8 - drawnSize - (width - drawnSize) / 2
            y: artwork.height - 8 - drawnSize - (height - drawnSize) / 2
            visible: root.actionsShown
            enabled: !root.unavailableBadge && root.playEnabled
            contract: root.contract
            controlId: "shelf-card-play"
            iconName: "play"
            accent: true
            round: true
            activeFocusOnTab: false
            focusPolicy: Qt.NoFocus
            text: libraryLabels.playNowName.arg(root.title)
            onClicked: root.playRequested()
        }
        AuroraIconButton {
            objectName: "shelf-card-enqueue"
            x: artwork.width - 54 - drawnSize - (width - drawnSize) / 2
            y: playButton.y
            visible: root.actionsShown && root.enqueueShown && !root.unavailableBadge
            contract: root.contract
            controlId: "shelf-card-enqueue"
            iconName: "plus"
            raised: true
            round: true
            activeFocusOnTab: false
            focusPolicy: Qt.NoFocus
            text: libraryLabels.enqueue.arg(root.title)
            onClicked: root.enqueueRequested()
        }
        AuroraIconButton {
            id: moreButton
            objectName: "shelf-card-more"
            x: artwork.width - 8 - drawnSize - (width - drawnSize) / 2
            y: 8 - (height - drawnSize) / 2
            visible: root.actionsShown && root.moreShown
            contract: root.contract
            controlId: "shelf-card-more"
            iconName: "more"
            raised: true
            round: true
            drawnSize: 32
            activeFocusOnTab: false
            focusPolicy: Qt.NoFocus
            text: controlsLabels.moreActionsFor.arg(root.title)
            onPressed: root.morePressedByPointer = true
            onClicked: {
                // A click that no pointer press began comes from a screen reader.
                root.contextMenuByKeyboard = !root.morePressedByPointer;
                root.morePressedByPointer = false;
                root.moreRequested(moreButton);
            }
        }
        // The focused card, or the current card of a view that keeps the focus itself (the grid), as the list row.
        AuroraFocusRing {
            target: root
            contract: root.contract
            areaWidth: artwork.width
            areaHeight: artwork.height
            targetRadius: root.contract.radiusMedium
            shown: root.activeFocus || root.highlighted
        }
        Text {
            id: titleText
            objectName: "shelf-card-title"
            y: artwork.height + metrics.titleGap
            width: parent.width
            text: root.title
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeBody
            font.weight: Font.DemiBold
            color: root.contract.textPrimaryColor
            opacity: root.dimmedOpacity
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            textFormat: Text.PlainText
            Accessible.ignored: true
        }
        Text {
            objectName: "shelf-card-subtitle"
            y: titleText.y + titleText.height + metrics.subtitleGap
            width: parent.width
            text: root.subtitle
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            color: root.subtitleWarning ? root.contract.warningColor : root.contract.textSecondaryColor
            opacity: root.dimmedOpacity
            maximumLineCount: 1
            elide: Text.ElideRight
            textFormat: Text.PlainText
            Accessible.ignored: true
        }
    }

    NavigationText {
        id: labels
    }
    LibraryText {
        id: libraryLabels
    }
    ControlsText {
        id: controlsLabels
    }
}
