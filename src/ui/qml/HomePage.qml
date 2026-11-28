pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

ColumnLayout {
    id: root
    objectName: "home-page"
    required property ShellUiContract contract
    required property PlayerPresenter presenter
    required property ErrorText labels
    property var library: null
    property bool compact: false
    property bool lyricsAvailable: false
    property bool openingEnabled: true
    // False for a room guest, whose player belongs to the room: the cards offer no menu.
    property bool menusEnabled: true
    property bool lyricVariantActionSupported: false
    property bool lyricVariantActionAvailable: false
    property bool locationFocusRestoreAllowed: true
    readonly property int queueCount: queueShelf.count
    readonly property bool libraryShown: library !== null && library.ready && library.count > 0
    readonly property Item openAudioControl: openAudioButton
    // True while a menu of a shelf is open (it fades out for a moment after closing): the window shortcuts stand down.
    readonly property bool blockingUiOpen: queueMenu.visible
    // The announcement of the last move, for the screen reader and the tests.
    property string accessibilityAnnouncement: ""
    signal openAudioRequested(Item opener)
    signal detailsRequested(Item opener)
    signal lyricsRequested(Item opener)
    signal audioFilesOpening(Item opener)
    signal queueRequested
    signal libraryRequested
    signal playRequested(string occurrenceId)
    signal queueLyricsRequested(string occurrenceId, string title)
    spacing: 26

    // The card whose menu is open, and the lyric versions it asked for (they open when the menu has closed).
    property Item menuCard: null
    property string menuOccurrenceId: ""
    property string lyricRequestId: ""
    property string lyricRequestTitle: ""
    // Where the focus goes once the menu has closed after a removal: the place of the removed card, or -1.
    property int removedRow: -1

    NavigationText {
        id: navigationText
    }
    QueueText {
        id: queueText
    }
    LibraryText {
        id: libraryText
    }
    // The focus scope that owns a playback state: its items vanish with the state.
    function scopeFor(state) {
        if (state === PlayerPresenter.Unloaded)
            return hero.emptyScope;
        if (state === PlayerPresenter.Error)
            return hero.errorScope;
        return hero.nowPlayingScope;
    }
    // The open-audio action lives in the header, outside every state scope, so only the error has a primary of its own.
    function focusPrimary(state) {
        if (state === PlayerPresenter.Error)
            hero.errorState.focusPrimary();
        else
            openAudioButton.forceActiveFocus(Qt.TabFocusReason);
    }

    // A click, Enter or the play button: a track that plays is played, a located file is opened again.
    function playQueueCard(occurrenceId, available, relocated) {
        if (available)
            root.playRequested(occurrenceId);
        else if (relocated && queueMenu.canRetry(occurrenceId, available))
            root.presenter.retryQueueOccurrence(occurrenceId);
    }
    // The menu hangs from the button that opened it, or from the middle of the cover. Right click and the Menu key
    // both ask through the card; the pointer over the card tells the click from the key.
    function openQueueMenu(card, opener, keyboard) {
        if (!root.menusEnabled || !card)
            return;
        root.menuCard = card;
        root.menuOccurrenceId = card.occurrenceId;
        if (opener !== card)
            queueMenu.openFrom(opener, card, opener.width - queueMenu.implicitWidth, opener.height, keyboard);
        else
            queueMenu.openFrom(card, card, card.coverSize / 2, card.coverSize / 2, keyboard);
    }
    function moveQueueCard(offset) {
        const card = root.menuCard;
        if (!card)
            return;
        const destination = card.index + offset;
        const displayTitle = card.displayTitle.length > 0 ? card.displayTitle : card.occurrenceId;
        if (!root.presenter.moveQueueOccurrence(card.occurrenceId, destination))
            return;
        const message = queueText.movedAnnouncement.replace("{position}", destination + 1).replace("{total}", queueShelf.count).split("{title}").join(displayTitle);
        root.accessibilityAnnouncement = message;
        queueShelf.Accessible.announce(message, Accessible.Polite);
    }
    function removeQueueCard() {
        const card = root.menuCard;
        if (!card)
            return;
        // The focus follows the card only when it was on the shelf; the removal then leaves the place to its heir.
        root.removedRow = queueShelf.insideShelf(queueMenu.opener) ? card.index : -1;
        root.presenter.removeQueueOccurrence(card.occurrenceId);
    }
    // The lyric versions of the occurrence whose menu was opened. The menu closes first and the request leaves on its
    // `closed`: Qt hands the focus back when a popup finishes closing, which would take it from the form the request opens.
    function requestLyricVersions() {
        const card = root.menuCard;
        if (!card)
            return;
        root.lyricRequestId = card.occurrenceId;
        root.lyricRequestTitle = card.displayTitle;
        queueMenu.close();
    }
    function finishQueueMenu() {
        const lyricId = root.lyricRequestId;
        const removedRow = root.removedRow;
        root.lyricRequestId = "";
        root.removedRow = -1;
        root.menuCard = null;
        root.menuOccurrenceId = "";
        if (lyricId.length > 0)
            root.queueLyricsRequested(lyricId, root.lyricRequestTitle);
        else if (removedRow >= 0)
            root.focusAfterRemoval(removedRow);
    }
    function focusAfterRemoval(row) {
        const window = root.Window.window;
        // The card that had the focus is gone, so the menu cannot say whether it is still free. Nothing, the window's
        // root item (the only item without a parent), the shelf or the menu hold it while it is free; anything else
        // took it on purpose.
        const current = window ? window.activeFocusItem : null;
        if (!window || (current && current.parent !== null && !queueShelf.insideShelf(current) && !queueMenu.isWithin(queueMenu.contentItem, current)))
            return;
        if (queueShelf.count > 0)
            queueShelf.focusCard(Math.min(row, queueShelf.count - 1), 1);
        else
            openAudioButton.forceActiveFocus(Qt.TabFocusReason);
    }

    PageHeader {
        objectName: "home-header"
        Layout.fillWidth: true
        contract: root.contract
        eyebrow: navigationText.space
        title: navigationText.heading
        description: navigationText.pageDescription
        AuroraButton {
            id: openAudioButton
            contract: root.contract
            controlId: "open-audio"
            kind: AuroraButton.Primary
            iconName: "folder-open"
            text: root.contract.openAudioText
            enabled: root.openingEnabled
            onClicked: root.openAudioRequested(openAudioButton)
        }
    }
    HomeHero {
        id: hero
        Layout.fillWidth: true
        contract: root.contract
        presenter: root.presenter
        labels: root.labels
        compact: root.compact
        lyricsAvailable: root.lyricsAvailable
        locationFocusRestoreAllowed: root.locationFocusRestoreAllowed
        onDetailsRequested: opener => root.detailsRequested(opener)
        onLyricsRequested: opener => root.lyricsRequested(opener)
        onAudioFilesOpening: opener => root.audioFilesOpening(opener)
    }
    HomeShelf {
        id: queueShelf
        Layout.fillWidth: true
        visible: root.presenter.queueLoaded && count > 0
        contract: root.contract
        controlId: "home-queue-shelf"
        listObjectName: "home-queue-list"
        linkObjectName: "home-see-queue"
        title: navigationText.queueShelf
        subtitle: root.presenter.nextQueueTitle.length > 0 ? navigationText.fillTwo(navigationText.queueNext, queueText.trackCount(count), root.presenter.nextQueueTitle) : queueText.trackCount(count)
        linkText: navigationText.seeQueue
        linkEnabled: root.openingEnabled && count > 0
        cardsFocusable: root.openingEnabled
        model: root.presenter.queueModel
        onLinkTriggered: root.queueRequested()
        onFocusLost: {
            if (root.visible)
                openAudioButton.forceActiveFocus(Qt.TabFocusReason);
        }
        // The model object, not required roles: the card has its own title, and the fixture's queue has no cover role.
        delegate: AuroraTrackCard {
            id: queueCard
            required property var model
            required property int index
            readonly property string occurrenceId: model.occurrenceId
            readonly property string displayTitle: model.title.length > 0 ? model.title : model.fileName
            readonly property bool available: model.available
            readonly property var errorCode: model.errorCode
            readonly property bool relocated: queueMenu.isRelocated(available, errorCode)
            readonly property bool current: occurrenceId === root.presenter.currentOccurrenceId
            contract: root.contract
            title: displayTitle
            subtitle: queueText.cardSubtitle(available, relocated, model.artist, navigationText.localAudio)
            subtitleWarning: !available && !relocated
            artworkSource: current && root.presenter.currentArtworkSource.toString().length > 0 ? root.presenter.currentArtworkSource : (model.artworkSource ?? "")
            playing: current && root.presenter.playbackState === PlayerPresenter.Playing
            enabled: root.openingEnabled
            // The track is already in the queue: play and more only.
            enqueueShown: false
            moreShown: root.menusEnabled
            playEnabled: available || queueMenu.canPlayRelocated(occurrenceId, available, errorCode)
            accessibleName: navigationText.playTrack.arg(displayTitle)
            Accessible.description: queueText.playNowDescription(available, relocated, errorCode)
            onActivated: root.playQueueCard(occurrenceId, available, relocated)
            onPlayRequested: root.playQueueCard(occurrenceId, available, relocated)
            onMoreRequested: opener => root.openQueueMenu(queueCard, opener, false)
            onContextMenuRequested: opener => root.openQueueMenu(queueCard, opener, queueCard.activeFocus && !queueCard.hovered)
        }
    }
    HomeShelf {
        id: libraryShelf
        Layout.fillWidth: true
        visible: root.libraryShown
        contract: root.contract
        controlId: "home-library-shelf"
        listObjectName: "home-library-list"
        linkObjectName: "home-see-library"
        title: navigationText.libraryShelf
        subtitle: navigationText.trackCount(root.libraryShown ? root.library.count : 0)
        linkText: navigationText.seeLibrary
        linkEnabled: root.openingEnabled
        cardsFocusable: root.openingEnabled
        model: root.libraryShown ? root.library.recentModel : null
        onLinkTriggered: root.libraryRequested()
        // Only a shelf that hides inside a shown home moves the focus: leaving the whole home is the new page's to settle.
        onFocusLost: {
            if (root.visible)
                openAudioButton.forceActiveFocus(Qt.TabFocusReason);
        }
        // A click or Enter plays the track now; a failure shows on the hero, which has the track's error.
        delegate: AuroraTrackCard {
            required property var model
            required property string recordId
            required property string artist
            required property bool available
            readonly property string artistText: artist.length > 0 ? artist : navigationText.localAudio
            readonly property string artworkBase: root.library !== null ? root.library.artworkBase : ""
            readonly property bool current: root.library !== null && root.library.playingRecordId === recordId
            contract: root.contract
            title: model.title
            subtitle: artistText
            unavailableBadge: !available
            artworkSource: artworkBase.length > 0 ? artworkBase + recordId : ""
            playing: current && root.presenter.playbackState === PlayerPresenter.Playing
            enabled: root.openingEnabled && available
            actionsShown: false
            accessibleName: libraryText.playNowName.arg(model.title)
            Accessible.description: libraryText.cardDescription(playing, available)
            onActivated: root.library.playNow(recordId)
        }
    }
    QueueTrackMenu {
        id: queueMenu
        objectName: "home-queue-row-menu"
        contract: root.contract
        presenter: root.presenter
        controlId: "home-queue"
        occurrenceId: root.menuOccurrenceId
        row: root.menuCard ? root.menuCard.index : -1
        queueCount: queueShelf.count
        available: root.menuCard ? root.menuCard.available : true
        errorCode: root.menuCard ? root.menuCard.errorCode : ""
        targetValid: root.menuCard !== null && root.menuCard.occurrenceId === root.menuOccurrenceId
        lyricsShown: root.lyricVariantActionSupported
        lyricsEnabled: root.lyricVariantActionAvailable && root.openingEnabled && !root.presenter.usesFrozenFixture
        editEnabled: !root.presenter.exiting && !root.presenter.usesFrozenFixture
        // A card that leaves the queue takes its menu with it.
        onTargetValidChanged: {
            if (!targetValid && visible)
                close();
        }
        onPlayRequested: {
            const card = root.menuCard;
            if (card)
                root.playQueueCard(card.occurrenceId, card.available, card.relocated);
        }
        onLyricsRequested: root.requestLyricVersions()
        onRetryRequested: {
            if (root.menuCard)
                root.presenter.retryQueueOccurrence(root.menuCard.occurrenceId);
        }
        onLocateRequested: {
            if (root.menuCard)
                root.presenter.locateQueueOccurrence(root.menuCard.occurrenceId);
        }
        onMoveRequested: offset => root.moveQueueCard(offset)
        onRemoveRequested: root.removeQueueCard()
        onClosed: root.finishQueueMenu()
    }
}
