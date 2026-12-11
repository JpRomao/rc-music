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
    property var playlists: null
    property var songEdit: null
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
    // True while a menu or a dialog of a shelf is open (a menu fades out for a moment after closing): the window shortcuts stand down.
    readonly property bool blockingUiOpen: queueMenu.visible || libraryActions.open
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
    property string menuTitle: ""
    property string lyricRequestId: ""
    property string lyricRequestTitle: ""
    // Where the focus goes once the menu has closed after a removal: the place of the removed card, or -1.
    property int removedRow: -1
    // The line under the heading of the library shelf: what the last action there did, or the library status
    // after a locate. It leaves with the home.
    property string libraryNotice: ""
    property bool libraryNoticeProblem: false
    property bool libraryStatusShown: false
    // After a confirmed removal of a library card the focus goes to the card that took its place, once the catalog changes.
    property bool removeFocusArmed: false
    property int removeFocusTotal: 0
    property int removeFocusRow: -1
    property int libraryMenuRow: -1
    readonly property int libraryTotal: library !== null ? library.count : 0
    readonly property bool libraryStatusFeedback: libraryStatusShown && library !== null && library.statusText.length > 0
    onLibraryTotalChanged: {
        if (removeFocusArmed && !libraryActions.removing)
            Qt.callLater(root.settleFocusAfterRemove);
    }
    onVisibleChanged: {
        if (visible)
            return;
        libraryNotice = "";
        libraryNoticeProblem = false;
        libraryStatusShown = false;
        removeFocusArmed = false;
        queueMenu.close();
        libraryActions.dismiss();
    }
    onMenusEnabledChanged: {
        if (!menusEnabled) {
            queueMenu.close();
            libraryActions.dismiss();
        }
    }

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
    // The menu hangs from the button that opened it, or beside the card. The card says whether a key (or a
    // screen reader) or the pointer asked for it; only the first moves the focus into the menu.
    function openQueueMenu(card, opener, keyboard) {
        if (!root.menusEnabled || !card)
            return;
        root.menuCard = card;
        root.menuOccurrenceId = card.occurrenceId;
        root.menuTitle = card.displayTitle;
        if (opener !== card)
            queueMenu.openFrom(opener, card, opener.width - queueMenu.implicitWidth, opener.height, keyboard);
        else
            queueMenu.openFrom(card, card, card.width + 8, 0, keyboard);
    }
    // The delegate declares the card members it reads; the property only knows an Item.
    // qmllint disable missing-property
    function menuErrorCode() {
        if (!root.menuCard)
            return "";
        return root.menuCard.errorCode;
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
    // qmllint enable missing-property
    function finishQueueMenu() {
        const lyricId = root.lyricRequestId;
        const removedRow = root.removedRow;
        root.lyricRequestId = "";
        root.removedRow = -1;
        root.menuCard = null;
        root.menuOccurrenceId = "";
        root.menuTitle = "";
        if (lyricId.length > 0)
            root.queueLyricsRequested(lyricId, root.lyricRequestTitle);
        else if (removedRow >= 0)
            root.focusAfterRemoval(removedRow);
    }
    // The menu of a library card hangs from the button that opened it, or beside the card.
    function openLibraryMenu(card, opener, keyboard) {
        if (!root.menusEnabled || !root.openingEnabled || !card)
            return;
        root.libraryMenuRow = card.index;
        if (opener !== card)
            libraryActions.openMenu(opener, card, opener.width - libraryActions.menuWidth, opener.height, keyboard, card.recordId, card.title, card.available);
        else
            libraryActions.openMenu(card, card, card.width + 8, 0, keyboard, card.recordId, card.title, card.available);
    }
    function disarmWhenNothingLanded() {
        if (removeFocusArmed && library !== null && !library.hasPendingChange && libraryTotal === removeFocusTotal)
            removeFocusArmed = false;
    }
    // Where the focus goes once the confirmation closes and the catalog has changed: the card that took the removed
    // place (the one before it for the last), or open-audio when the shelf is gone. A focus that sits somewhere else
    // on purpose stays.
    function settleFocusAfterRemove() {
        // Only a confirmed removal that the catalog accepted settles by the removal row; a cancel, Esc or a refusal
        // leaves the focus on the card whose menu opened the confirmation.
        const confirmed = removeFocusArmed;
        if (removeFocusArmed && libraryTotal !== removeFocusTotal)
            removeFocusArmed = false;
        const window = root.Window.window;
        if (!root.visible || !window || !libraryActions.focusIsRecoverable(window.activeFocusItem))
            return;
        const row = Math.max(0, confirmed ? root.removeFocusRow : root.libraryMenuRow);
        if (!removeFocusArmed)
            root.removeFocusRow = -1;
        if (root.libraryShown && libraryShelf.count > 0)
            libraryShelf.focusCard(Math.min(row, libraryShelf.count - 1), 1);
        else
            openAudioButton.forceActiveFocus(Qt.TabFocusReason);
    }
    function focusAfterRemoval(row) {
        const window = root.Window.window;
        if (!window || !queueMenu.focusIsRecoverable(window.activeFocusItem))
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
            onMoreRequested: opener => root.openQueueMenu(queueCard, opener, queueCard.contextMenuByKeyboard)
            onContextMenuRequested: opener => root.openQueueMenu(queueCard, opener, queueCard.contextMenuByKeyboard)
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
        feedbackObjectName: "home-library-feedback"
        feedbackText: root.libraryStatusFeedback ? root.library.statusText : root.libraryNotice
        feedbackProblem: root.libraryStatusFeedback ? root.library.statusProblem : root.libraryNoticeProblem
        model: root.libraryShown ? root.library.recentModel : null
        onLinkTriggered: root.libraryRequested()
        // Only a shelf that hides inside a shown home moves the focus: leaving the whole home is the new page's to settle.
        onFocusLost: {
            if (root.visible)
                openAudioButton.forceActiveFocus(Qt.TabFocusReason);
        }
        // A click or Enter plays the track now; a failure shows on the feedback line.
        delegate: AuroraTrackCard {
            id: libraryCard
            required property var model
            required property int index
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
            // The card of a missing file stays enabled and in the Tab order, for its menu; it plays nothing.
            enabled: root.openingEnabled
            playEnabled: root.openingEnabled
            enqueueShown: root.menusEnabled
            moreShown: root.menusEnabled
            accessibleName: libraryText.playNowName.arg(model.title)
            Accessible.description: libraryText.cardDescription(playing, available)
            onActivated: libraryActions.playNow(recordId, available)
            onPlayRequested: libraryActions.playNow(recordId, available)
            onEnqueueRequested: libraryActions.enqueue(recordId, model.title)
            onMoreRequested: opener => root.openLibraryMenu(libraryCard, opener, libraryCard.contextMenuByKeyboard)
            onContextMenuRequested: opener => root.openLibraryMenu(libraryCard, opener, libraryCard.contextMenuByKeyboard)
        }
        // Inside the shelf, not the page layout: a zero-size item there would still take a slot and the spacing.
        LibraryTrackActions {
            id: libraryActions
            contract: root.contract
            controlId: "home-library"
            library: root.library
            playlists: root.playlists
            songEdit: root.songEdit
            openingEnabled: root.openingEnabled
            onNoticeRequested: (text, problem, offerQueue) => {
                root.libraryStatusShown = false;
                root.libraryNotice = text;
                root.libraryNoticeProblem = problem;
            }
            onLocateStarted: started => {
                root.libraryNotice = "";
                root.libraryStatusShown = started;
            }
            onRemoveStarting: {
                root.removeFocusTotal = root.libraryTotal;
                root.removeFocusRow = root.libraryMenuRow;
            }
            onRemoveSettled: landed => root.removeFocusArmed = landed
            onRemovalClosed: {
                root.settleFocusAfterRemove();
                root.disarmWhenNothingLanded();
            }
        }
    }
    QueueTrackMenu {
        id: queueMenu
        objectName: "home-queue-row-menu"
        contract: root.contract
        presenter: root.presenter
        controlId: "home-queue"
        occurrenceId: root.menuOccurrenceId
        title: root.menuTitle
        row: root.menuCard ? root.menuCard.index : -1 // qmllint disable missing-property
        queueCount: queueShelf.count
        available: root.menuCard ? root.menuCard.available : true // qmllint disable missing-property
        errorCode: root.menuErrorCode()
        targetValid: root.menuCard !== null && root.menuCard.occurrenceId === root.menuOccurrenceId // qmllint disable missing-property
        lyricsShown: root.lyricVariantActionSupported
        lyricsEnabled: root.lyricVariantActionAvailable && root.openingEnabled && !root.presenter.usesFrozenFixture
        editEnabled: !root.presenter.exiting && !root.presenter.usesFrozenFixture
        songEdit: root.songEdit
        // A card that leaves the queue takes its menu with it.
        onTargetValidChanged: {
            if (!targetValid && visible)
                close();
        }
        // The delegate declares the card members these read.
        // qmllint disable missing-property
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
        // qmllint enable missing-property
        onMoveRequested: offset => root.moveQueueCard(offset)
        onRemoveRequested: root.removeQueueCard()
        onClosed: root.finishQueueMenu()
    }
}
