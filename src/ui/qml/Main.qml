import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

ApplicationWindow {
    id: window
    objectName: "mainWindow"
    required property ShellUiContract uiContract
    required property PlayerPresenter presenter
    property var downloads: null
    property var embeddedBrowser: null
    property var lyrics: null
    property var playlists: null
    property var library: null
    // Edits the information of a song or of a download, from their menus and from the details.
    property var songEdit: null
    property var onlineSearch: null
    property var profile: null
    // ADR-0022: the listening room binding; unavailable builds still show the page.
    property var room: null
    property bool startupReady: true
    width: uiContract.clientWidth
    height: uiContract.clientHeight
    minimumWidth: uiContract.minimumWidth
    minimumHeight: uiContract.minimumHeight
    title: uiContract.appName
    color: uiContract.canvasColor
    font: presenter.usesFrozenFixture ? uiContract.applicationFont : Qt.font({
        family: uiContract.bodyFontFamily,
        pixelSize: 14
    })
    palette.window: uiContract.canvasColor
    palette.base: uiContract.surfaceColor
    palette.alternateBase: uiContract.surfaceRaisedColor
    palette.windowText: uiContract.textPrimaryColor
    palette.text: uiContract.textPrimaryColor
    palette.button: uiContract.surfaceColor
    palette.buttonText: uiContract.textPrimaryColor
    palette.highlight: uiContract.accentColor
    palette.highlightedText: uiContract.accentTextColor
    palette.mid: uiContract.borderColor
    palette.midlight: uiContract.borderColor
    palette.dark: uiContract.textPrimaryColor
    palette.light: uiContract.surfaceRaisedColor
    palette.placeholderText: uiContract.textSecondaryColor
    contentItem.enabled: !presenter.exiting || downloadFinalSaveDecisionRequired
    visible: startupReady
    signal openAudioRequested
    property bool queueOpen: false
    // Aurora drawers: fixed width, at the right, from the top down to the player.
    readonly property int drawerWidth: 400
    readonly property bool inlinePages: !presenter.usesFrozenFixture
    // The Aurora pages clip this far out into the margins beside the page column: room for a focus ring (2 + 3 px)
    // and a card's shadow (12 px) at the column's edge, and, on the right, for the scroll bar (10 px) after the ring.
    readonly property real pageBleed: inlinePages ? 18 : 0
    // The track details of the mode in use: only one of the two loaders holds them.
    readonly property var trackDetails: inlinePages ? auroraDetailsLoader.item : legacyDetailsLoader.item
    readonly property bool trackDetailsOpen: trackDetails !== null && trackDetails.visible
    // The tray notice of the mode in use: only one of the two loaders holds it.
    readonly property var windowNotice: inlinePages ? auroraWindowNoticeLoader.item : legacyWindowNoticeLoader.item
    readonly property bool windowNoticeVisible: windowNotice !== null && windowNotice.visible
    // The dialog is made the first time it opens.
    readonly property bool songEditOpen: (songEditLoader.item !== null && songEditLoader.item.visible) || (songEditManyLoader.item !== null && songEditManyLoader.item.visible)
    // Closing the details gives the focus back only when nothing else holds the window.
    readonly property bool trackDetailsFocusRestoreAllowed: active && !presenter.exiting && !songEditOpen && !downloadsPanel.visible && !preferencesPanel.visible && !preferencePersistenceNotice.replacementConfirmationOpen && !windowNoticeVisible && !queuePanel.clearConfirmationOpen
    readonly property string currentPage: preferencesPanel.visible ? "preferences" : (libraryPanel.visible ? "library" : (searchPanel.visible ? "search" : (roomPanel.visible ? "room" : (playlistsPanel.visible ? "playlists" : (downloadsPanel.visible ? "downloads" : (queuePageActive ? "queue" : "home"))))))
    // Aurora pages hand the focus on to the verse line, then to the player.
    readonly property Item pageExitFocusItem: lineEntryAvailable ? lyricsPanel.lineEntryItem : transport.firstControl
    readonly property bool lineEntryAvailable: lyricsPanel.lineEntryItem !== null && lyricsPanel.visible && lyricsPanel.enabled && lyricsPanel.lineEntryItem.visible && lyricsPanel.lineEntryItem.enabled
    // A guest's queue is the room queue, there even when no local queue is loaded.
    readonly property bool roomGuest: room !== null && room.available && room.role === 2
    // False while a file chooser or a locate is open, or the app is leaving: nothing new can be opened.
    readonly property bool openingEnabled: !presenter.exiting && !presenter.selectingAudioFiles && presenter.locatingOccurrenceId.length === 0
    // The Aurora drawer stays open when its queue empties; it is only never opened empty.
    readonly property bool queuePageActive: queueOpen && (presenter.queueLoaded || roomGuest || inlinePages)
    // Aurora has no sidebar queue item: the shortcut depends on the queue itself, the fixture on the button.
    readonly property bool queueShortcutEnabled: (inlinePages ? windowContextFree : windowShortcutsEnabled) && (inlinePages ? ((presenter.queueLoaded || roomGuest || queueOpen) && !presenter.exiting) : queueButton.enabled) && !preferencesPanel.visible
    // The item focused when the Aurora drawer opened; the fixture keeps returning to the sidebar button.
    property Item queueReturnFocusItem: null
    // Set while a page opens the drawer from the player's own button: the page closing must not take the focus.
    property Item queueOpener: null
    // Who opened Settings from outside the Settings button; null means the button.
    property Item preferencesReturnFocusItem: null
    property alias queueButton: sideNavigation.queueButton
    property alias preferencesButton: sideNavigation.preferencesButton
    property alias playlistsButton: sideNavigation.playlistsButton
    property alias libraryButton: sideNavigation.libraryButton
    property alias searchButton: sideNavigation.searchButton
    property alias roomButton: sideNavigation.roomButton
    property alias downloadsButton: sideNavigation.downloadsButton
    property alias browserButton: sideNavigation.browserButton
    NavigationText {
        id: navigationText
    }
    ErrorText {
        id: errorText
    }
    SourceImportText {
        id: sourceImportText
    }
    DownloadText {
        id: downloadText
    }
    BrowserText {
        id: browserText
    }
    PlaybackAccessibilityStatus {
        contract: window.uiContract
        presenter: window.presenter
        errorLabels: errorText
    }
    readonly property bool downloadFinalSaveDecisionRequired: downloads !== null && (downloads.canRetryFinalSave || downloads.canCloseAfterFinalSaveFailure)
    readonly property bool profileSetupRequired: profile !== null && profile.needsSetup === true && startupReady && !presenter.exiting
    // Everything that silences the window shortcuts, except the lyrics reader holding the focus: the Aurora
    // drawer still lets Ctrl+L swap it for the queue.
    readonly property bool windowShortcutsEnabled: windowContextFree && !lyricsPanel.readerFocused
    readonly property bool windowContextFree: !profileSetupDialog.visible && (!playlistsPanel.visible || (inlinePages && !isInside(activeFocusItem, playlistsPanel.contentItem))) && (!libraryPanel.visible || !isInside(activeFocusItem, libraryPanel.contentItem)) && (!searchPanel.visible || !isInside(activeFocusItem, searchPanel.contentItem)) && (!roomPanel.visible || !isInside(activeFocusItem, roomPanel.contentItem)) && !libraryPanel.blockingUiOpen && !searchPanel.blockingUiOpen && !roomPanel.blockingUiOpen && !lyricsPanel.dialogOpen && (!downloadsPanel.visible || (inlinePages && !isInside(activeFocusItem, downloadsPanel.contentItem))) && !playlistsPanel.blockingUiOpen && !downloadsPanel.blockingUiOpen && !preferencesPanel.blockingUiOpen && !browserError.visible && !windowNoticeVisible && !queuePanel.clearConfirmationOpen && !queuePanel.contextMenuOpen && !homeBlockingUiOpen && !trackDetailsOpen && !songEditOpen && !preferencePersistenceNotice.replacementConfirmationOpen && openingEnabled
    readonly property bool navigationShortcutsEnabled: windowShortcutsEnabled && (!preferencesPanel.visible || (inlinePages && !isInside(activeFocusItem, preferencesPanel.contentItem))) && transport.enabled
    readonly property bool transportShortcutsEnabled: navigationShortcutsEnabled && transport.playbackEnabled
    readonly property bool primaryKeysEnabled: windowShortcutsEnabled && (!preferencesPanel.visible || (inlinePages && !isInside(activeFocusItem, preferencesPanel.contentItem))) && !focusOwnsTextInput()
    readonly property bool spaceShortcutEnabled: primaryKeysEnabled
    readonly property bool arrowShortcutsEnabled: primaryKeysEnabled
    readonly property bool seekShortcutsEnabled: arrowShortcutsEnabled && transportShortcutsEnabled && !transport.roomGuest && presenter.seekable && !presenter.seekPreviewActive && !presenter.seekPending
    // S10.1: a guest's transport keys send room intents; the binding refuses each one without its permission.
    readonly property bool roomKeysEnabled: room !== null && room.available && room.role === 2 && navigationShortcutsEnabled
    readonly property bool inlinePageClosingAllowed: inlinePages && currentPage !== "home" && currentPage !== "queue" && !playlistsPanel.blockingUiOpen && !libraryPanel.blockingUiOpen && !searchPanel.blockingUiOpen && !roomPanel.blockingUiOpen && !downloadsPanel.blockingUiOpen && !preferencesPanel.blockingUiOpen && !lyricsPanel.queryOpen && !browserError.visible && !windowNoticeVisible && !trackDetailsOpen && !songEditOpen && !preferencePersistenceNotice.replacementConfirmationOpen && !presenter.exiting && !presenter.selectingAudioFiles && presenter.locatingOccurrenceId.length === 0
    readonly property int homeQueueCount: homeLoader.item ? homeLoader.item.queueCount : 0
    // A menu of the home shelves is open: the window shortcuts stand down for it.
    readonly property bool homeBlockingUiOpen: homeLoader.item ? homeLoader.item.blockingUiOpen : false
    property int previousPlaybackState: -1
    property int playbackFocusRepairGeneration: 0
    property Item lastActiveFocusItem: null
    property Item audioSelectionRestoreItem: null
    property bool audioSelectionPending: false
    property bool audioSelectionTerminalObserved: false
    property int audioSelectionFocusRevision: 0
    property bool playlistExitRecoveryPending: false
    readonly property bool playlistsOpeningAllowed: playlists !== null && !presenter.exiting && !presenter.selectingAudioFiles && presenter.locatingOccurrenceId.length === 0

    Component.onCompleted: {
        previousPlaybackState = presenter.playbackState;
        revealDownloadFinalSaveFailure();
        syncProfileSetup();
    }
    onProfileSetupRequiredChanged: syncProfileSetup()
    // Only the drawer's own close returns the focus to its opener: any other way out forgets it.
    onQueueOpenChanged: {
        if (!queueOpen)
            queueReturnFocusItem = null;
    }

    function syncProfileSetup() {
        if (profileSetupRequired && !profileSetupDialog.visible)
            profileSetupDialog.open();
        else if (!profileSetupRequired && profileSetupDialog.visible)
            profileSetupDialog.close();
    }
    onActiveFocusItemChanged: {
        sideNavigation.revealFocus(activeFocusItem);
        // Reveal with the geometry of the next frame: a focus restored while a transient line (the file
        // picker status) still shrinks the home must not scroll it.
        homeRevealPending = true;
        update();
        if (activeFocusItem && !isPassiveFocusFallback(activeFocusItem))
            lastActiveFocusItem = activeFocusItem;
    }

    function isInside(item, ancestor) {
        while (item) {
            if (item === ancestor)
                return true;
            item = item.parent;
        }
        return false;
    }

    function revealHomeFocus(item) {
        if (!window.inlinePages || window.currentPage !== "home" || !item || !window.isInside(item, stateLayer))
            return;
        const point = item.mapToItem(stateLayer.contentItem, 0, 0);
        // A target already in full view keeps the page where it is: a click never makes it jump.
        if (point.y >= stateLayer.contentY && point.y + item.height <= stateLayer.contentY + stateLayer.height)
            return;
        // A target that fits the first screen shows the page from its top, so the title never scrolls away for it.
        if (point.y + item.height <= stateLayer.height) {
            stateLayer.contentY = 0;
            return;
        }
        if (point.y < stateLayer.contentY)
            stateLayer.contentY = Math.max(0, point.y);
        else if (point.y + item.height > stateLayer.contentY + stateLayer.height)
            stateLayer.contentY = Math.max(0, Math.min(stateLayer.contentHeight - stateLayer.height, point.y + item.height - stateLayer.height));
    }

    property bool homeRevealPending: false
    onAfterAnimating: {
        if (!homeRevealPending)
            return;
        homeRevealPending = false;
        revealHomeFocus(activeFocusItem);
    }

    function refreshHomeFocus() {
        if (window)
            window.revealHomeFocus(window.activeFocusItem);
    }

    function playbackFocusScope(state) {
        if (window.inlinePages)
            return homeLoader.item ? homeLoader.item.scopeFor(state) : null;
        const states = fixtureStates.item;
        if (!states)
            return null;
        if (state === PlayerPresenter.Unloaded)
            return states.emptyState;
        if (state === PlayerPresenter.Error)
            return states.errorState;
        return states.nowPlayingState;
    }

    function isPassiveFocusFallback(item) {
        return !item || item === contentItem || item === stateLayer || !item.activeFocusOnTab;
    }

    function transportEnabledForState(state) {
        return state === PlayerPresenter.Ready || state === PlayerPresenter.Paused || state === PlayerPresenter.Playing;
    }

    function focusPlaybackPrimary(state) {
        if (window.inlinePages && window.currentPage !== "home" && window.currentPage !== "queue") {
            const button = window.currentPage === "library" ? libraryButton : window.currentPage === "search" ? searchButton : window.currentPage === "room" ? roomButton : window.currentPage === "playlists" ? playlistsButton : (window.currentPage === "downloads" ? downloadsButton : preferencesButton);
            if (button.visible && button.enabled)
                button.forceActiveFocus(Qt.TabFocusReason);
            return;
        }
        if (window.queuePageActive) {
            queuePanel.focusCurrent();
            return;
        }
        if (window.inlinePages) {
            if (homeLoader.item)
                homeLoader.item.focusPrimary(state);
            return;
        }
        const scope = window.playbackFocusScope(state);
        if (scope)
            scope.focusPrimary();
    }

    function repairPlaybackStateFocus() {
        const nextState = presenter.playbackState;
        const oldState = previousPlaybackState;
        const oldScope = playbackFocusScope(previousPlaybackState);
        const nextScope = playbackFocusScope(nextState);
        previousPlaybackState = nextState;
        const focusBeforeTransition = isPassiveFocusFallback(activeFocusItem) ? lastActiveFocusItem : activeFocusItem;
        const focusCameFromDisappearingState = oldScope !== nextScope && isInside(focusBeforeTransition, oldScope);
        const playbackBecameUnavailable = transportEnabledForState(oldState) && !transportEnabledForState(nextState);
        const focusedSeekControlBecameUnavailable = transport.isSeekControl(focusBeforeTransition) && !presenter.seekable;
        const focusCameFromDisabledTransport = isInside(focusBeforeTransition, transport) && ((playbackBecameUnavailable && !transport.isAvailableNavigationControl(focusBeforeTransition)) || focusedSeekControlBecameUnavailable);
        if (!focusCameFromDisappearingState && !focusCameFromDisabledTransport)
            return;
        const repairSource = focusCameFromDisabledTransport ? transport : oldScope;

        const repairGeneration = ++playbackFocusRepairGeneration;
        Qt.callLater(function () {
            if (repairGeneration !== window.playbackFocusRepairGeneration || window.playbackFocusScope(window.presenter.playbackState) !== nextScope)
                return;
            const currentFocus = window.activeFocusItem;
            if (!window.isPassiveFocusFallback(currentFocus) && !window.isInside(currentFocus, repairSource))
                return;
            if (!window.active || !window.windowShortcutsEnabled || preferencesPanel.visible)
                return;
            if (focusCameFromDisabledTransport && window.transportEnabledForState(window.presenter.playbackState))
                transport.focusPrimary();
            else
                window.focusPlaybackPrimary(window.presenter.playbackState);
        });
    }

    Connections {
        target: window.presenter

        function onPlaybackChanged() {
            window.repairPlaybackStateFocus();
        }
        function onPlaylistExitRecoveryRequested() {
            window.playlistExitRecoveryPending = true;
            window.revealPlaylistExitRecovery();
        }
        function onStateChanged() {
            window.revealDownloadFinalSaveFailure();
            if (!window.audioSelectionPending)
                return;
            if (window.presenter.selectingAudioFiles) {
                if (window.audioSelectionTerminalObserved)
                    window.forgetAudioSelection();
                return;
            }
            window.audioSelectionTerminalObserved = true;
            const revision = window.audioSelectionFocusRevision;
            // Cancellation/rebinding need not emit Finished. Give a normal
            // completion its synchronous Finished before discarding ownership.
            Qt.callLater(function () {
                if (revision === window.audioSelectionFocusRevision && window.audioSelectionPending && !window.presenter.selectingAudioFiles)
                    window.forgetAudioSelection();
            });
        }
        function onAudioFileSelectionFinished(changed) {
            if (!window.audioSelectionPending)
                return;
            window.audioSelectionPending = false;
            window.audioSelectionTerminalObserved = false;
            const opener = window.audioSelectionRestoreItem;
            const revision = window.audioSelectionFocusRevision;
            window.audioSelectionRestoreItem = null;
            Qt.callLater(function () {
                if (revision !== window.audioSelectionFocusRevision || !window.active || !window.windowShortcutsEnabled || preferencesPanel.visible)
                    return;
                if (opener && opener.visible && opener.enabled)
                    opener.forceActiveFocus(Qt.TabFocusReason);
                else if (window.queueOpen && queuePanel.visible)
                    queuePanel.focusCurrent();
                else
                    window.focusPlaybackPrimary(window.presenter.playbackState);
            });
        }
    }

    function focusOwnsTextInput() {
        let item = activeFocusItem;
        while (item && item !== contentItem) {
            if (item instanceof TextInput || item instanceof TextEdit)
                return true;
            item = item.parent;
        }
        return false;
    }
    onClosing: close => {
        close.accepted = presenter.exitCommitted;
        if (!close.accepted)
            presenter.requestClose();
    }

    function setQueueOpen(open) {
        if (open && !presenter.queueLoaded && !roomGuest)
            return;
        // The Aurora drawers are exclusive. The queue's opener is whoever held the focus, unless that was inside
        // the lyrics drawer: then it is the lyrics drawer's own opener, which gets the focus back as it closes.
        // Closing the lyrics drawer leaves a focus held elsewhere where it is.
        const opensFromReader = window.inlinePages && open && lyricsPanel.readerFocused;
        const readerReturn = opensFromReader ? lyricsPanel.readerReturnItem() : null;
        if (window.inlinePages && open)
            lyricsPanel.closeReader();
        if (window.inlinePages && open) {
            libraryPanel.close();
            searchPanel.close();
            roomPanel.close();
            playlistsPanel.close();
            downloadsPanel.close();
            preferencesPanel.close();
        }
        const opener = queueReturnFocusItem;
        if (window.inlinePages && open && !queueOpen)
            queueReturnFocusItem = opensFromReader ? readerReturn : (queueOpener !== null ? queueOpener : window.activeFocusItem);
        queueOpen = open;
        queueOpener = null;
        Qt.callLater(function () {
            if (!window.active || !window.windowShortcutsEnabled || preferencesPanel.visible)
                return;
            if (window.queueOpen)
                queuePanel.focusCurrent();
            else
                window.restoreQueueFocus(opener);
        });
    }
    // The drawer opens with the given item (the player's queue button) as the one that gets the focus back.
    function openQueueFrom(opener) {
        queueOpener = opener;
        setQueueOpen(true);
        queueOpener = null;
    }
    // The lyrics drawer takes the place of the queue drawer and the focus with it.
    function closeQueueForLyrics() {
        queueOpen = false;
    }
    // F1 and F2 act on the player's own modes in the Aurora, with the queue open or not.
    function toggleShuffle() {
        if (!inlinePages)
            queuePanel.toggleShuffle();
        else if (transport.queueModesAvailable)
            presenter.toggleShuffleQueue();
    }
    function toggleRepeat() {
        if (!inlinePages)
            queuePanel.toggleRepeat();
        else if (transport.queueModesAvailable)
            presenter.toggleRepeatQueue();
    }
    function toggleQueue() {
        setQueueOpen(!queueOpen);
    }
    function prepareAudioSelection(opener) {
        audioSelectionRestoreItem = opener && opener.activeFocus ? opener : activeFocusItem;
        audioSelectionPending = !presenter.usesFrozenFixture;
        audioSelectionTerminalObserved = false;
        ++audioSelectionFocusRevision;
    }
    function forgetAudioSelection() {
        audioSelectionPending = false;
        audioSelectionTerminalObserved = false;
        audioSelectionRestoreItem = null;
        ++audioSelectionFocusRevision;
    }
    function openAudio(opener) {
        // S9.1: a guest's player belongs to the room until it leaves.
        if (roomGuest || presenter.exiting || presenter.selectingAudioFiles || presenter.locatingOccurrenceId.length > 0)
            return;
        prepareAudioSelection(opener);
        openAudioRequested();
        if (!presenter.openAudio())
            audioSelectionPending = false;
    }
    function changeVolume(percentagePoints) {
        const percent = presenter.volume * 100;
        presenter.setVolume(Math.max(0, Math.min(100, percent + percentagePoints)) / 100);
    }
    function openProfile() {
        if (preferencesPanel.opened) {
            preferencesPanel.section = preferencesPanel.profileSection;
            preferencesPanel.focusFirst();
        } else {
            preferencesPanel.requestedSection = preferencesPanel.profileSection;
            openPreferences();
            preferencesPanel.requestedSection = 0;
        }
        if (preferencesPanel.opened)
            preferencesReturnFocusItem = sideNavigation.profileChip;
    }
    function openPreferences() {
        if (!preferencesPanel.opened)
            preferencesReturnFocusItem = null;
        if ((!window.inlinePages && (playlistsPanel.visible || downloadsPanel.visible)) || presenter.exiting)
            return;
        queueOpen = false;
        if (window.inlinePages) {
            libraryPanel.close();
            searchPanel.close();
            roomPanel.close();
            playlistsPanel.close();
            downloadsPanel.close();
            if (trackDetails !== null)
                trackDetails.close();
        }
        if (preferencesPanel.opened)
            preferencesPanel.focusFirst();
        else
            preferencesPanel.open();
    }
    function openTrackDetails(opener) {
        if (playlistsPanel.visible || downloadsPanel.visible || presenter.exiting)
            return;
        queueOpen = false;
        if (trackDetails !== null)
            trackDetails.openFrom(opener);
    }
    function openDownloads() {
        if (downloads === null || presenter.selectingAudioFiles || presenter.locatingOccurrenceId.length > 0)
            return;
        queueOpen = false;
        libraryPanel.close();
        searchPanel.close();
        roomPanel.close();
        playlistsPanel.close();
        preferencesPanel.close();
        if (trackDetails !== null)
            trackDetails.close();
        downloadsPanel.openFrom(downloadsButton);
    }
    function openPlaylists() {
        if (!playlistsOpeningAllowed)
            return;
        queueOpen = false;
        libraryPanel.close();
        searchPanel.close();
        roomPanel.close();
        preferencesPanel.close();
        if (trackDetails !== null)
            trackDetails.close();
        downloadsPanel.close();
        playlistsPanel.open();
    }
    function openLibrary() {
        if (library === null || !window.inlinePages || presenter.exiting || presenter.selectingAudioFiles || presenter.locatingOccurrenceId.length > 0)
            return;
        queueOpen = false;
        playlistsPanel.close();
        preferencesPanel.close();
        if (trackDetails !== null)
            trackDetails.close();
        downloadsPanel.close();
        searchPanel.close();
        roomPanel.close();
        libraryPanel.open();
    }
    function openSearch() {
        if (onlineSearch === null || !onlineSearch.available || !window.inlinePages || presenter.exiting || presenter.selectingAudioFiles || presenter.locatingOccurrenceId.length > 0)
            return;
        queueOpen = false;
        libraryPanel.close();
        playlistsPanel.close();
        preferencesPanel.close();
        if (trackDetails !== null)
            trackDetails.close();
        downloadsPanel.close();
        roomPanel.close();
        searchPanel.open();
    }
    function openRoomPage() {
        if (room === null || !window.inlinePages || presenter.exiting || presenter.selectingAudioFiles || presenter.locatingOccurrenceId.length > 0)
            return;
        queueOpen = false;
        libraryPanel.close();
        searchPanel.close();
        playlistsPanel.close();
        preferencesPanel.close();
        if (trackDetails !== null)
            trackDetails.close();
        downloadsPanel.close();
        roomPanel.open();
    }
    function revealPlaylistExitRecovery() {
        if (!playlistExitRecoveryPending || !playlistsOpeningAllowed)
            return;
        playlistExitRecoveryPending = false;
        const alreadyOpen = playlistsPanel.opened;
        openPlaylists();
        if (alreadyOpen)
            playlistsPanel.focusSaveRecovery();
    }
    onPlaylistsOpeningAllowedChanged: revealPlaylistExitRecovery()
    // Every state change checks the failure again; only the failure itself (focusNotice) or the page
    // it opens takes the focus to the notice's action, and never from a dialog of the page.
    function revealDownloadFinalSaveFailure(focusNotice) {
        if (!downloadsPanel || !presenter.exiting || !downloadFinalSaveDecisionRequired)
            return;
        const wasVisible = downloadsPanel.visible;
        if (!wasVisible)
            openDownloads();
        if (window.inlinePages && downloadsPanel.visible && (focusNotice === true || !wasVisible) && !downloadsPanel.blockingUiOpen)
            downloadsPanel.focusAttention();
    }
    // Deferred: the content's enabled binding, which reads the same flag, must settle before the page opens.
    onDownloadFinalSaveDecisionRequiredChanged: Qt.callLater(window.revealDownloadFinalSaveFailure, true)
    function restoreFocusAfterSourceImport() {
        if (!window.active || !window.windowShortcutsEnabled || preferencesPanel.visible)
            return;
        if (window.queueOpen && queuePanel.visible)
            queuePanel.focusCurrent();
        else
            window.restoreQueueFocus(null);
    }
    function toggleTheme() {
        presenter.setThemePreference(uiContract.darkTheme ? PlayerPresenter.LightTheme : PlayerPresenter.DarkTheme);
    }
    function isFocusable(item) {
        return item !== null && item !== undefined && item.visible && item.enabled;
    }
    // Aurora: whoever opened the drawer, then the player's queue button, then play/pause.
    function restoreQueueFocus(opener) {
        if (window.inlinePages) {
            const target = [opener, transport.queueControl, transport.primaryControl].find(isFocusable);
            if (target) {
                target.forceActiveFocus(Qt.TabFocusReason);
                return;
            }
        } else if (queueButton.enabled) {
            queueButton.forceActiveFocus(Qt.TabFocusReason);
            return;
        }
        window.focusPlaybackPrimary(window.presenter.playbackState);
    }

    SideNavigation {
        id: sideNavigation
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: playerFooter.top
        width: window.inlinePages ? (window.width <= window.uiContract.compactWidth ? 68 : (window.width <= window.uiContract.wideWidth ? 196 : 224)) : (compact ? 144 : 224)
        compact: window.inlinePages ? window.width <= window.uiContract.compactWidth : window.width < 1000
        editorial: window.inlinePages
        contract: window.uiContract
        queueAvailable: window.presenter.queueLoaded || window.roomGuest
        queueActive: window.queuePageActive
        activePage: window.currentPage
        exiting: window.presenter.exiting
        hasPlaylists: window.playlists !== null
        hasLibrary: window.library !== null
        hasSearch: window.onlineSearch !== null && window.onlineSearch.available
        hasRoom: window.room !== null
        hasDownloads: window.downloads !== null
        hasBrowser: window.embeddedBrowser !== null
        libraryCount: window.library !== null && window.library.ready ? window.library.count : -1
        playlistCount: window.playlists !== null && window.playlists.ready ? window.playlists.playlists.length : -1
        downloadsExitRecovery: window.downloadFinalSaveDecisionRequired
        preferencesOpen: preferencesPanel.visible
        profile: window.profile
        onNowRequested: {
            if (window.inlinePages) {
                libraryPanel.close();
                searchPanel.close();
                roomPanel.close();
                playlistsPanel.close();
                downloadsPanel.close();
                preferencesPanel.close();
            }
            window.queueOpen = false;
            nowButton.forceActiveFocus(Qt.TabFocusReason);
        }
        onQueueRequested: window.toggleQueue()
        onPreferencesRequested: window.openPreferences()
        onProfileRequested: window.openProfile()
        onPlaylistsRequested: window.openPlaylists()
        onLibraryRequested: window.openLibrary()
        onSearchRequested: window.openSearch()
        onRoomRequested: window.openRoomPage()
        onDownloadsRequested: window.openDownloads()
        onThemeRequested: window.toggleTheme()
        onBrowserRequested: {
            window.embeddedBrowser.open();
            if (window.embeddedBrowser !== null && window.embeddedBrowser.errorText.length > 0)
                browserError.open();
        }
    }
    WorkspaceHeader {
        id: workspaceHeader
        anchors.left: sideNavigation.right
        anchors.right: parent.right
        anchors.top: parent.top
        height: implicitHeight
        visible: window.inlinePages
        contract: window.uiContract
        themeButtonActive: window.inlinePages
        darkTheme: window.uiContract.darkTheme
        exiting: window.presenter.exiting
        onThemeRequested: window.toggleTheme()
        pageTitle: window.currentPage === "home" ? navigationText.home : (window.currentPage === "queue" ? window.uiContract.queueTitle : (window.currentPage === "library" ? navigationText.library : window.currentPage === "search" ? navigationText.search : window.currentPage === "room" ? navigationText.listenTogether : window.currentPage === "playlists" ? navigationText.playlists : (window.currentPage === "downloads" ? navigationText.activity : navigationText.settings)))
    }
    // The settings and session band is drawn in its slot at the top of the main layout, and sits in the tree right
    // after the header, before the pages: Tab goes from the header to the band and then to the page.
    PreferencePersistenceNotice {
        id: preferencePersistenceNotice
        x: mainLayout.x + preferenceNoticeSlot.x
        y: mainLayout.y + preferenceNoticeSlot.y
        width: preferenceNoticeSlot.width
        contract: window.uiContract
        warning: window.presenter.preferenceWarning
        warningScope: window.presenter.persistenceWarningScope
        warningRevision: window.presenter.persistenceWarningRevision
        fallbackFocusItem: preferencesButton
        interactionAllowed: window.active && !window.presenter.exiting && !window.presenter.selectingAudioFiles && !playlistsPanel.visible && !downloadsPanel.visible && !preferencesPanel.visible && !window.trackDetailsOpen && !window.windowNoticeVisible && !queuePanel.clearConfirmationOpen
        onReviewRequested: window.openPreferences()
        onDismissRequested: window.presenter.dismissPreferenceWarning()
        onRetryRequested: window.presenter.retryPreferenceSave()
        onReplacementConfirmed: revision => window.presenter.confirmPreferenceReplacement(revision)
    }
    // Aurora's Tab order is sidebar, header, page, player: the pages sit in the tree between the header and the
    // main layout. The fixture opens them as dialogs, out of this order.
    PreferencesPanel {
        id: preferencesPanel
        sideBleed: window.pageBleed
        parent: window.contentItem
        embedded: window.inlinePages
        compact: window.width <= window.uiContract.compactWidth
        previousFocusItem: preferencesButton
        nextFocusItem: window.pageExitFocusItem
        width: embedded ? contentArea.width : Math.min(window.width - window.uiContract.spacingUnit * 12, 600)
        height: embedded ? contentArea.height : Math.min(contentArea.height, 400)
        x: embedded ? mainLayout.x + contentArea.x : (window.width - width) / 2
        y: mainLayout.y + contentArea.y
        contract: window.uiContract
        presenter: window.presenter
        downloads: window.downloads
        profile: window.profile
        onClosed: {
            if (!window.presenter.exiting) {
                if (window.windowNoticeVisible)
                    window.windowNotice.focusFirst();
                else {
                    const opener = window.preferencesReturnFocusItem;
                    const target = opener && opener.visible && opener.enabled ? opener : preferencesButton;
                    target.forceActiveFocus(Qt.TabFocusReason);
                }
            }
            window.preferencesReturnFocusItem = null;
        }
    }
    DownloadsPanel {
        id: downloadsPanel
        sideBleed: window.pageBleed
        parent: window.contentItem
        embedded: window.inlinePages
        compact: window.width <= window.uiContract.compactWidth
        // Aurora: Shift+Tab leaves the page for the header; the fixture's dialog keeps returning to its opener.
        previousFocusItem: window.inlinePages ? workspaceHeader.themeButton : downloadsButton
        nextFocusItem: window.pageExitFocusItem
        width: embedded ? contentArea.width : Math.min(window.width - window.uiContract.spacingUnit * 12, 760)
        height: embedded ? contentArea.height : Math.min(window.height - window.uiContract.spacingUnit * 12, 640)
        x: embedded ? mainLayout.x + contentArea.x : (window.width - width) / 2
        y: embedded ? mainLayout.y + contentArea.y : (window.height - height) / 2
        contract: window.uiContract
        downloads: window.downloads
        songEdit: window.songEdit
        playlists: window.playlists
        library: window.library
        fallbackFocusItem: downloadsButton
        focusRestoreAllowed: window.active && (!window.inlinePages || window.currentPage === "home") && (!window.presenter.exiting || window.downloadFinalSaveDecisionRequired)
        onExitRequested: window.presenter.requestExit()
    }
    LibraryPanel {
        id: libraryPanel
        sideBleed: window.pageBleed
        previousFocusItem: libraryButton
        nextFocusItem: window.pageExitFocusItem
        parent: window.contentItem
        x: mainLayout.x + contentArea.x
        y: mainLayout.y + contentArea.y
        width: contentArea.width
        height: contentArea.height
        contract: window.uiContract
        library: window.library
        playlists: window.playlists
        songEdit: window.songEdit
        compact: window.width <= window.uiContract.compactWidth
        playbackPlaying: window.presenter.playbackState === PlayerPresenter.Playing
        openingEnabled: window.openingEnabled
        enabled: !window.presenter.exiting
        onQueueRequested: window.openQueueFrom(transport.queueControl)
        onOpenAudioRequested: opener => window.openAudio(opener)
        onClosed: {
            if (window.queueOpener === null && window.active && !window.presenter.exiting && !searchPanel.visible && !roomPanel.visible && !playlistsPanel.visible && !downloadsPanel.visible && !preferencesPanel.visible && libraryButton.visible)
                libraryButton.forceActiveFocus(Qt.TabFocusReason);
        }
    }
    SearchPanel {
        id: searchPanel
        sideBleed: window.pageBleed
        previousFocusItem: searchButton
        nextFocusItem: window.pageExitFocusItem
        parent: window.contentItem
        x: mainLayout.x + contentArea.x
        y: mainLayout.y + contentArea.y
        width: contentArea.width
        height: contentArea.height
        contract: window.uiContract
        compact: window.width <= window.uiContract.compactWidth
        onlineSearch: window.onlineSearch
        playlists: window.playlists
        enabled: !window.presenter.exiting
        onClosed: {
            if (window.active && !window.presenter.exiting && !libraryPanel.visible && !roomPanel.visible && !playlistsPanel.visible && !downloadsPanel.visible && !preferencesPanel.visible && searchButton.visible)
                searchButton.forceActiveFocus(Qt.TabFocusReason);
        }
    }
    ListeningRoomPanel {
        id: roomPanel
        sideBleed: window.pageBleed
        previousFocusItem: roomButton
        nextFocusItem: window.pageExitFocusItem
        parent: window.contentItem
        x: mainLayout.x + contentArea.x
        y: mainLayout.y + contentArea.y
        width: contentArea.width
        height: contentArea.height
        contract: window.uiContract
        room: window.room
        presenter: window.presenter
        compact: window.width <= window.uiContract.compactWidth
        enabled: !window.presenter.exiting
        onClosed: {
            if (window.active && !window.presenter.exiting && !libraryPanel.visible && !searchPanel.visible && !playlistsPanel.visible && !downloadsPanel.visible && !preferencesPanel.visible && roomButton.visible)
                roomButton.forceActiveFocus(Qt.TabFocusReason);
        }
    }
    PlaylistsPanel {
        id: playlistsPanel
        sideBleed: window.pageBleed
        embedded: window.inlinePages
        previousFocusItem: playlistsButton
        nextFocusItem: window.pageExitFocusItem
        parent: embedded ? window.contentItem : Overlay.overlay
        x: embedded ? mainLayout.x + contentArea.x : (parent.width - width) / 2
        y: embedded ? mainLayout.y + contentArea.y : (parent.height - height) / 2
        width: embedded ? contentArea.width : Math.min(920, parent ? parent.width - contract.spacingUnit * 8 : 920)
        height: embedded ? contentArea.height : Math.min(680, parent ? parent.height - contract.spacingUnit * 8 : 680)
        contract: window.uiContract
        queueHasTracks: !window.presenter.usesFrozenFixture && window.presenter.queueLoaded
        playlists: window.playlists
        library: window.library
        songEdit: window.songEdit
        compact: window.width <= window.uiContract.compactWidth
        roomGuest: window.roomGuest
        openingEnabled: window.openingEnabled
        enabled: !window.presenter.exiting
        onClosed: {
            if (window.active && !window.presenter.exiting && !downloadsPanel.visible)
                playlistsButton.forceActiveFocus(Qt.TabFocusReason);
        }
    }
    ColumnLayout {
        id: mainLayout
        anchors.left: sideNavigation.right
        anchors.right: parent.right
        anchors.top: window.inlinePages ? workspaceHeader.bottom : parent.top
        anchors.bottom: playerFooter.top
        spacing: window.inlinePages ? 0 : 5
        // The compact window keeps thinner margins above and below the page, leaving the lists more of its height.
        readonly property real pageMargin: window.width <= window.uiContract.compactWidth ? window.uiContract.spacingUnit * 3 : 30
        anchors.margins: window.inlinePages ? pageMargin : window.uiContract.spacingUnit * 6
        // The verse line carries its own 12 px below it.
        anchors.bottomMargin: window.inlinePages ? (lyricsPanel.visible && lyricsPanel.lineVisible ? 0 : pageMargin) : window.uiContract.spacingUnit * 6
        anchors.leftMargin: window.inlinePages ? (window.width <= window.uiContract.compactWidth ? 23 : 38) : window.uiContract.spacingUnit * 6
        anchors.rightMargin: window.inlinePages ? (window.width <= window.uiContract.compactWidth ? 23 : 38) : window.uiContract.spacingUnit * 6
        // The settings and session band's room at the top of the page: hidden with the band, it takes none.
        Item {
            id: preferenceNoticeSlot
            visible: preferencePersistenceNotice.visible
            implicitHeight: preferencePersistenceNotice.implicitHeight
            Layout.fillWidth: true
            Layout.bottomMargin: 16
        }
        Item {
            id: contentArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            Flickable {
                id: stateLayer
                objectName: "state-layer"
                // Aurora keeps the home under the queue drawer, dimmed and out of the Tab order.
                visible: window.inlinePages ? (window.currentPage === "home" || window.currentPage === "queue") : !window.queuePageActive
                enabled: !window.presenter.exiting && !(window.inlinePages && window.queuePageActive)
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: -window.pageBleed
                anchors.rightMargin: -window.pageBleed
                contentWidth: width
                contentHeight: window.inlinePages ? Math.max(height, homeLoader.implicitHeight) : height
                interactive: window.inlinePages
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                clip: true
                onHeightChanged: {
                    if (window)
                        Qt.callLater(window.refreshHomeFocus);
                }
                onContentHeightChanged: {
                    if (window)
                        Qt.callLater(window.refreshHomeFocus);
                }
                ScrollBar.vertical: AccessibleScrollBar {
                    contract: window.uiContract
                }
                Loader {
                    id: homeLoader
                    objectName: "home-page-loader"
                    x: window.pageBleed
                    active: window.inlinePages
                    sourceComponent: HomePage {
                        width: stateLayer.width - 2 * window.pageBleed
                        contract: window.uiContract
                        presenter: window.presenter
                        labels: errorText
                        library: window.library
                        playlists: window.playlists
                        songEdit: window.songEdit
                        compact: window.width <= window.uiContract.compactWidth
                        lyricsAvailable: lyricsPanel.readerAvailable
                        openingEnabled: window.openingEnabled
                        menusEnabled: !window.roomGuest
                        lyricVariantActionSupported: lyricsPanel.queueVariantActionSupported
                        lyricVariantActionAvailable: lyricsPanel.queueVariantActionAvailable
                        locationFocusRestoreAllowed: window.active && window.windowShortcutsEnabled && !preferencesPanel.visible
                        onOpenAudioRequested: opener => window.openAudio(opener)
                        onDetailsRequested: opener => window.openTrackDetails(opener)
                        onLyricsRequested: opener => lyricsPanel.showReader(opener)
                        onAudioFilesOpening: opener => window.prepareAudioSelection(opener)
                        onQueueRequested: window.setQueueOpen(true)
                        onLibraryRequested: window.openLibrary()
                        onPlayRequested: occurrenceId => window.presenter.playQueueOccurrence(occurrenceId)
                        onQueueLyricsRequested: (occurrenceId, title) => lyricsPanel.openQueuedVariant(occurrenceId, title)
                    }
                }
                Text {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    visible: !window.inlinePages && parent.height > 500
                    text: navigationText.heading
                    textFormat: Text.PlainText
                    font.family: window.uiContract.headingFontFamily
                    font.pixelSize: window.uiContract.typeHeading
                    color: window.uiContract.textPrimaryColor
                    elide: Text.ElideRight
                }
                Loader {
                    id: fixtureStates
                    anchors.fill: parent
                    active: !window.inlinePages
                    sourceComponent: Item {
                        property alias emptyState: frozenEmptyState
                        property alias nowPlayingState: frozenNowPlayingState
                        property alias errorState: frozenErrorState
                        EmptyState {
                            id: frozenEmptyState
                            anchors.centerIn: parent
                            width: Math.min(parent.width > 0 ? parent.width : 560, 560)
                            compact: stateLayer.height < 400
                            visible: window.presenter.playbackState === PlayerPresenter.Unloaded
                            contract: window.uiContract
                            openingEnabled: window.openingEnabled
                            onOpenAudioRequested: opener => window.openAudio(opener)
                        }
                        NowPlayingState {
                            id: frozenNowPlayingState
                            anchors.centerIn: parent
                            width: Math.min(parent.width, 560)
                            visible: window.presenter.playbackState !== PlayerPresenter.Unloaded && window.presenter.playbackState !== PlayerPresenter.Error
                            contract: window.uiContract
                            presenter: window.presenter
                            compact: lyricsPanel.visible || stateLayer.height < 400
                            onOpenAudioRequested: opener => window.openAudio(opener)
                            onDetailsRequested: opener => window.openTrackDetails(opener)
                        }
                        ErrorState {
                            id: frozenErrorState
                            anchors.centerIn: parent
                            width: implicitWidth
                            visible: window.presenter.playbackState === PlayerPresenter.Error
                            contract: window.uiContract
                            presenter: window.presenter
                            labels: errorText
                            locationFocusRestoreAllowed: window.active && window.windowShortcutsEnabled && !preferencesPanel.visible
                            onAudioFilesOpening: opener => window.prepareAudioSelection(opener)
                            onDetailsRequested: opener => window.openTrackDetails(opener)
                        }
                    }
                }
            }
        }
        Text {
            id: audioSelectionStatus
            objectName: "audio-file-selection-status"
            Layout.fillWidth: true
            Layout.topMargin: window.inlinePages ? 8 : 0
            visible: window.presenter.selectingAudioFiles || window.presenter.audioFileSelectionFailed
            text: window.presenter.selectingAudioFiles ? sourceImportText.selectingFiles : sourceImportText.fileSelectionFailed
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            color: window.uiContract.textSecondaryColor
            Accessible.role: Accessible.StaticText
            Accessible.name: text
            property string lastAnnouncement: ""
            function updateAnnouncement() {
                const message = visible ? text : "";
                if (message === lastAnnouncement)
                    return;
                lastAnnouncement = message;
                if (message.length > 0)
                    Accessible.announce(message, Accessible.Polite);
            }
            onTextChanged: Qt.callLater(updateAnnouncement)
            onVisibleChanged: Qt.callLater(updateAnnouncement)
        }
        LyricsPanel {
            id: lyricsPanel
            Layout.fillWidth: true
            // The verse line sits 32 px (16 compact) from the edges of the area, not from the page margins. With the
            // lyrics drawer open it ends the same distance from the drawer's edge, so it stays in view beside it.
            Layout.leftMargin: window.inlinePages ? (compact ? 16 - mainLayout.anchors.leftMargin : 32 - mainLayout.anchors.leftMargin) : 0
            Layout.rightMargin: window.inlinePages ? (compact ? 16 - mainLayout.anchors.rightMargin : 32 - mainLayout.anchors.rightMargin) + (readerOpen ? window.drawerWidth : 0) : 0
            editorial: window.inlinePages
            compact: window.width <= window.uiContract.compactWidth
            visible: window.lyrics !== null && (window.presenter.hasCurrentTrack || queuedSaveFeedback || (typeof window.lyrics.variantsHasPendingChange !== "undefined" && window.lyrics.variantsHasPendingChange))
            contract: window.uiContract
            lyrics: window.lyrics
            trackIdentity: window.presenter.currentOccurrenceId
            hasCurrentTrack: window.presenter.hasCurrentTrack
            readerCanSeek: window.presenter.seekable && !transport.roomGuest
            readerBottomInset: playerFooter.height
            readerTextSize: window.presenter.lyricsTextSize
            drawerWidth: window.drawerWidth
            readerFallback: transport.lyricsControl
            readerExitItem: transport.firstControl
            enabled: !window.presenter.exiting
            onQueueCloseRequested: window.closeQueueForLyrics()
            onReaderSeekRequested: timeMs => transport.commitImmediateSeek(timeMs)
            onReaderTextSizeRequested: size => window.presenter.setLyricsTextSize(size)
            onQueuedVariantFormClosed: Qt.callLater(function () {
                if (queuePanel.visible && window.active && window.windowShortcutsEnabled)
                    queuePanel.listView.forceActiveFocus(Qt.TabFocusReason);
            })
        }
    }
    Rectangle {
        id: playerFooter
        objectName: "player-footer"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        // Aurora (player C): the transport bar is the whole player, its progress the top edge.
        height: window.inlinePages ? transport.implicitHeight : transport.implicitHeight + frozenIdentity.implicitHeight + window.uiContract.spacingUnit * 8
        color: window.uiContract.surfaceColor
        Rectangle {
            visible: !window.inlinePages
            width: parent.width
            height: 1
            color: window.uiContract.borderColor
            opacity: window.uiContract.highContrast ? 1 : 0.4
        }
        TransportBar {
            id: transport
            objectName: "transport-bar"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: window.inlinePages ? parent.top : undefined
            anchors.bottom: window.inlinePages ? undefined : parent.bottom
            anchors.margins: window.inlinePages ? 0 : window.uiContract.spacingUnit * 3
            contract: window.uiContract
            presenter: window.presenter
            compact: window.width <= window.uiContract.compactWidth
            enabled: !window.presenter.exiting && (playbackEnabled || window.presenter.canGoPrevious || window.presenter.canGoNext || queueAvailable || lyricsAvailable)
            queueCount: window.homeQueueCount
            queueAvailable: (window.presenter.queueLoaded && window.homeQueueCount > 0 || window.roomGuest) && !window.presenter.exiting
            lyricsAvailable: lyricsPanel.readerAvailable
            room: window.room
            onQueueRequested: window.setQueueOpen(true)
            onLyricsRequested: lyricsPanel.showReader(transport.lyricsControl)
        }
        // Fixture only: the persistent title above the transport. Aurora keeps the identity in the
        // transport bar; a Loader keeps the object names unique between the two.
        Loader {
            id: frozenIdentity
            active: !window.inlinePages
            visible: active
            anchors.left: parent.left
            anchors.leftMargin: window.uiContract.spacingUnit * 3
            anchors.top: parent.top
            anchors.topMargin: window.uiContract.spacingUnit * 3
            width: parent.width - window.uiContract.spacingUnit * 6
            sourceComponent: Item {
                objectName: "player-identity"
                implicitHeight: footerTitle.implicitHeight
                Text {
                    id: footerTitle
                    objectName: "player-track-title"
                    font: window.font
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    text: window.presenter.hasCurrentTrack ? window.presenter.currentTitle + (window.presenter.currentArtist.length > 0 ? " · " + window.presenter.currentArtist : "") : window.uiContract.emptyTitle
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: window.uiContract.textPrimaryColor
                    Accessible.name: text
                }
            }
        }
    }

    Rectangle {
        // Backdrop of the Aurora queue drawer; clicking it closes the drawer.
        objectName: "queue-scrim"
        x: 0
        y: 0
        width: queuePanel.x
        height: playerFooter.y
        z: 9
        visible: window.inlinePages && window.queuePageActive
        color: window.uiContract.scrimColor
        Accessible.ignored: true
        MouseArea {
            anchors.fill: parent
            onClicked: window.setQueueOpen(false)
        }
    }
    QueuePanel {
        id: queuePanel
        // Aurora: side drawer from the top to the player. Legacy: fills the content area.
        x: window.inlinePages ? window.width - width : mainLayout.x + contentArea.x + contentArea.width - width
        y: window.inlinePages ? 0 : mainLayout.y + contentArea.y
        height: window.inlinePages ? playerFooter.y : contentArea.height
        width: window.inlinePages ? window.drawerWidth : contentArea.width
        z: 10
        visible: window.queuePageActive
        overlayMode: window.inlinePages
        room: window.room
        songEdit: window.songEdit
        Rectangle {
            visible: window.inlinePages
            width: window.uiContract.highContrast ? 2 : 1
            height: parent.height
            z: 100
            color: window.uiContract.highContrast ? window.uiContract.borderColor : window.uiContract.dividerColor
            Accessible.ignored: true
        }
        contract: window.uiContract
        presenter: window.presenter
        lyricVariantActionSupported: lyricsPanel.queueVariantActionSupported
        lyricVariantActionAvailable: lyricsPanel.queueVariantActionAvailable
        locationFocusRestoreAllowed: window.active && window.windowShortcutsEnabled && !preferencesPanel.visible
        onCloseRequested: window.setQueueOpen(false)
        onOpenAudioRequested: window.openAudio()
        onPlayRequested: occurrenceId => window.presenter.playQueueOccurrence(occurrenceId)
        onAddLyricVariantRequested: (occurrenceId, displayTitle) => lyricsPanel.openQueuedVariant(occurrenceId, displayTitle)
    }
    SourceImportStatus {
        id: sourceImportStatus
        parent: window.contentItem
        // A floating card out of the layout, so it never pushes the page: 12 px above the verse line (above the player
        // without it, above the file selection status while it shows), 32 px from the right edge (16 compact).
        readonly property real anchorY: audioSelectionStatus.visible ? mainLayout.y + audioSelectionStatus.y : (lyricsPanel.visible && lyricsPanel.lineVisible ? mainLayout.y + lyricsPanel.y : playerFooter.y)
        width: Math.min(380, mainLayout.width)
        x: window.width - width - (window.width <= window.uiContract.compactWidth ? 16 : 32)
        y: Math.max(mainLayout.y, anchorY - height - 12)
        z: 30
        contract: window.uiContract
        presenter: window.presenter
        focusTakeoverAllowed: window.active && window.windowShortcutsEnabled && !preferencesPanel.visible
        onFocusRestoreRequested: window.restoreFocusAfterSourceImport()
        onAudioFilesOpening: opener => window.prepareAudioSelection(opener)
    }
    // One loader per mode, exclusive and synchronous; window.trackDetails reads the active one.
    Loader {
        id: legacyDetailsLoader
        active: !window.inlinePages
        sourceComponent: trackDetailsPanelComponent
    }
    Loader {
        id: auroraDetailsLoader
        active: window.inlinePages
        sourceComponent: trackDetailsDialogComponent
    }
    Component {
        id: trackDetailsPanelComponent
        TrackDetailsPanel {
            parent: window.contentItem
            width: Math.min(window.width - window.uiContract.spacingUnit * 12, 760)
            height: Math.min(window.height - window.uiContract.spacingUnit * 12, 640)
            x: (window.width - width) / 2
            y: (window.height - height) / 2
            contract: window.uiContract
            presenter: window.presenter
            fallbackFocusItem: preferencesButton
            focusRestoreAllowed: window.trackDetailsFocusRestoreAllowed
        }
    }
    Component {
        id: trackDetailsDialogComponent
        TrackDetailsDialog {
            contract: window.uiContract
            presenter: window.presenter
            fallbackFocusItem: preferencesButton
            focusRestoreAllowed: window.trackDetailsFocusRestoreAllowed
            songEdit: window.songEdit
        }
    }
    Loader {
        id: songEditLoader
        active: false
        sourceComponent: SongEditDialog {
            contract: window.uiContract
            songEdit: window.songEdit
        }
    }
    Loader {
        id: songEditManyLoader
        active: false
        sourceComponent: SongEditManyDialog {
            contract: window.uiContract
            songEdit: window.songEdit
        }
    }
    Connections {
        target: window.songEdit
        function onOpenedMany() {
            if (window.presenter.exiting)
                return;
            songEditManyLoader.active = true;
            songEditManyLoader.item.openForm();
        }
        function onOpened() {
            if (window.presenter.exiting)
                return;
            songEditLoader.active = true;
            songEditLoader.item.openForm();
        }
        function onProblemChanged() {
            if (window.songEdit.problem.length > 0)
                songEditProblem.Accessible.announce(window.songEdit.problem, Accessible.Polite);
        }
    }
    SongEditText {
        id: songEditText
    }
    // What went wrong with an edit, above the card of the files being added.
    AuroraFloatingNotice {
        id: songEditProblem
        parent: window.contentItem
        visible: window.songEdit !== null && window.songEdit.problem.length > 0
        width: sourceImportStatus.width
        x: sourceImportStatus.x
        y: Math.max(mainLayout.y, (sourceImportStatus.visible ? sourceImportStatus.y : sourceImportStatus.anchorY) - height - 12)
        z: 30
        contract: window.uiContract
        controlId: "song-edit-problem"
        iconName: "warning"
        tone: AuroraNotice.Warning
        title: songEditText.title
        advice: window.songEdit !== null ? window.songEdit.problem : ""
        AuroraButton {
            contract: window.uiContract
            controlId: "song-edit-problem-dismiss"
            kind: AuroraButton.Quiet
            compact: true
            text: songEditText.dismiss
            onClicked: {
                const focused = activeFocus;
                window.songEdit.dismissProblem();
                if (focused)
                    window.restoreFocusAfterSourceImport();
            }
        }
    }
    // One loader per mode, exclusive and synchronous; window.windowNotice reads the active one.
    Loader {
        id: legacyWindowNoticeLoader
        active: !window.inlinePages
        sourceComponent: windowNoticeComponent
    }
    Loader {
        id: auroraWindowNoticeLoader
        active: window.inlinePages
        sourceComponent: windowNoticeDialogComponent
    }
    Component {
        id: windowNoticeComponent
        WindowNotice {
            parent: window.contentItem
            width: Math.min(window.width - window.uiContract.spacingUnit * 12, 560)
            x: (window.width - width) / 2
            y: (window.height - height) / 2
            contract: window.uiContract
            presenter: window.presenter
            fallbackFocusItem: preferencesButton
        }
    }
    Component {
        id: windowNoticeDialogComponent
        WindowNoticeDialog {
            contract: window.uiContract
            presenter: window.presenter
            fallbackFocusItem: preferencesButton
        }
    }

    Connections {
        target: window.embeddedBrowser
        function onErrorChanged() {
            if (window.embeddedBrowser !== null && window.embeddedBrowser.errorText.length > 0)
                browserError.open();
        }
    }
    Dialog {
        id: browserError
        objectName: "embedded-browser-error"
        anchors.centerIn: parent
        width: Math.min(window.width - window.uiContract.spacingUnit * 8, 460)
        title: browserText.unavailable
        modal: true
        standardButtons: Dialog.Ok
        contentItem: Label {
            text: window.embeddedBrowser !== null ? window.embeddedBrowser.errorText : ""
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
        }
        onClosed: browserButton.forceActiveFocus()
    }
    DropArea {
        id: sourceDropArea
        parent: window.contentItem
        objectName: "source-drop-area"
        anchors.fill: parent
        z: 100
        enabled: !window.presenter.usesFrozenFixture && !window.presenter.exiting && !window.presenter.selectingAudioFiles && !window.presenter.sourceImportActive && !playlistsPanel.visible && !downloadsPanel.visible && !preferencesPanel.visible && !window.trackDetailsOpen && !window.songEditOpen && !preferencePersistenceNotice.replacementConfirmationOpen && !window.windowNoticeVisible && !queuePanel.clearConfirmationOpen
        property bool dragActive: false
        property bool overQueue: false
        property int acceptedDropAction: Qt.IgnoreAction
        property int insertionIndex: window.presenter.queueModel.rowCount()

        function updateInsertion(x, y) {
            const queuePoint = queuePanel.mapFromItem(sourceDropArea, x, y);
            const queueIndex = queuePanel.dropInsertionIndexAt(queuePoint.x, queuePoint.y);
            overQueue = queueIndex >= 0;
            insertionIndex = overQueue ? queueIndex : window.presenter.queueModel.rowCount();
        }

        function rejectDrag(drag) {
            drag.accepted = false;
            dragActive = false;
            overQueue = false;
            acceptedDropAction = Qt.IgnoreAction;
        }

        onEntered: drag => {
            if (!drag.hasUrls) {
                rejectDrag(drag);
                return;
            }
            updateInsertion(drag.x, drag.y);
            drag.accept(Qt.CopyAction);
            acceptedDropAction = Qt.CopyAction;
            dragActive = true;
        }
        onPositionChanged: drag => {
            if (!drag.hasUrls) {
                rejectDrag(drag);
                return;
            }
            updateInsertion(drag.x, drag.y);
            drag.accept(Qt.CopyAction);
            acceptedDropAction = Qt.CopyAction;
            dragActive = true;
        }
        onExited: {
            dragActive = false;
            overQueue = false;
            acceptedDropAction = Qt.IgnoreAction;
        }
        onDropped: drop => {
            if (!drop.hasUrls) {
                rejectDrag(drop);
                return;
            }
            updateInsertion(drop.x, drop.y);
            const imported = window.presenter.importDroppedUrls(drop.urls, insertionIndex);
            if (imported)
                drop.accept(Qt.CopyAction);
            else
                drop.accepted = false;
            dragActive = false;
            overQueue = false;
            acceptedDropAction = Qt.IgnoreAction;
        }

        Rectangle {
            id: sourceDropOverlay
            objectName: "source-drop-overlay"
            anchors.fill: parent
            visible: sourceDropArea.dragActive
            color: window.uiContract.highContrast ? "transparent" : Qt.alpha(window.uiContract.accentColor, 0.12)
            border.width: window.uiContract.highContrast ? 4 : 2
            border.color: window.uiContract.focusColor
            radius: window.uiContract.radiusLarge
            z: 1
            Accessible.ignored: true

            Rectangle {
                objectName: "source-drop-prompt"
                anchors.centerIn: parent
                width: Math.min(parent.width - window.uiContract.spacingUnit * 12, prompt.implicitWidth + window.uiContract.spacingUnit * 8)
                height: prompt.implicitHeight + window.uiContract.spacingUnit * 6
                color: window.uiContract.surfaceRaisedColor
                radius: window.uiContract.radiusMedium
                border.width: window.uiContract.highContrast ? 2 : 1
                border.color: window.uiContract.focusColor

                Text {
                    id: prompt
                    anchors.centerIn: parent
                    width: Math.max(0, parent.width - window.uiContract.spacingUnit * 4)
                    text: sourceImportText.dropPrompt
                    textFormat: Text.PlainText
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: window.uiContract.textPrimaryColor
                    font.bold: true
                    Accessible.ignored: true
                }
            }
        }

        Rectangle {
            id: queueDropIndicator
            objectName: "queue-drop-indicator"
            property int insertionIndex: sourceDropArea.insertionIndex
            readonly property point listOrigin: visible ? sourceDropArea.mapFromItem(queuePanel.listView, 0, 0) : Qt.point(0, 0)
            x: listOrigin.x
            y: {
                if (!visible)
                    return 0;
                const top = listOrigin.y;
                const bottom = top + queuePanel.listView.height - height;
                const proposed = top + queuePanel.dropIndicatorViewportY(insertionIndex) - height / 2;
                return Math.max(top, Math.min(bottom, proposed));
            }
            width: queuePanel.listView.width
            height: window.uiContract.highContrast ? 4 : 3
            radius: height / 2
            color: window.uiContract.focusColor
            visible: sourceDropArea.dragActive && sourceDropArea.overQueue && insertionIndex >= 0
            z: 2
            Accessible.ignored: true
        }
    }

    Shortcut {
        sequence: "Ctrl+O"
        context: Qt.WindowShortcut
        autoRepeat: false
        enabled: window.windowShortcutsEnabled && !preferencesPanel.visible && (!window.presenter.usesFrozenFixture || window.presenter.playbackState === PlayerPresenter.Unloaded)
        onActivated: window.openAudio()
    }
    Shortcut {
        sequence: "Space"
        context: Qt.WindowShortcut
        autoRepeat: false
        enabled: window.spaceShortcutEnabled
        // Reserve Space even in Empty/Loading/Error: never click the last button.
        onActivated: {
            if (window.roomKeysEnabled)
                window.room.roomTogglePlayback();
            else if (window.transportShortcutsEnabled)
                window.presenter.togglePlayback();
        }
    }
    Shortcut {
        sequence: "M"
        context: Qt.WindowShortcut
        autoRepeat: false
        enabled: window.primaryKeysEnabled
        onActivated: {
            if (window.transportShortcutsEnabled)
                window.presenter.toggleMute();
        }
    }
    Shortcut {
        sequence: "Left"
        context: Qt.WindowShortcut
        enabled: window.arrowShortcutsEnabled
        onActivated: {
            if (window.roomKeysEnabled)
                window.room.roomSeekBy(-window.presenter.skipBackwardSeconds * 1000);
            else if (window.seekShortcutsEnabled)
                window.presenter.skipBackward();
        }
    }
    Shortcut {
        sequence: "Right"
        context: Qt.WindowShortcut
        enabled: window.arrowShortcutsEnabled
        onActivated: {
            if (window.roomKeysEnabled)
                window.room.roomSeekBy(window.presenter.skipForwardSeconds * 1000);
            else if (window.seekShortcutsEnabled)
                window.presenter.skipForward();
        }
    }
    Shortcut {
        sequence: "Up"
        context: Qt.WindowShortcut
        enabled: window.arrowShortcutsEnabled
        onActivated: {
            if (window.transportShortcutsEnabled)
                window.changeVolume(1);
        }
    }
    Shortcut {
        sequence: "Down"
        context: Qt.WindowShortcut
        enabled: window.arrowShortcutsEnabled
        onActivated: {
            if (window.transportShortcutsEnabled)
                window.changeVolume(-1);
        }
    }
    Shortcut {
        sequence: "Ctrl+Q"
        // Bypass the preferences popup's shortcut context, but only in this active window.
        context: Qt.ApplicationShortcut
        autoRepeat: false
        enabled: window.active && window.windowShortcutsEnabled
        onActivated: window.presenter.requestExit()
    }
    Shortcut {
        sequence: "Ctrl+L"
        context: Qt.WindowShortcut
        autoRepeat: false
        enabled: window.queueShortcutEnabled
        onActivated: window.toggleQueue()
    }
    Shortcut {
        sequences: ["Shift+Left", "Ctrl+Left"]
        context: Qt.WindowShortcut
        enabled: window.primaryKeysEnabled
        onActivated: {
            if (window.roomKeysEnabled)
                window.room.roomPrevious();
            else if (window.navigationShortcutsEnabled && window.presenter.canGoPrevious)
                window.presenter.previousTrack();
        }
    }
    Shortcut {
        sequences: ["Shift+Right", "Ctrl+Right"]
        context: Qt.WindowShortcut
        enabled: window.primaryKeysEnabled
        onActivated: {
            if (window.roomKeysEnabled)
                window.room.roomNext();
            else if (window.navigationShortcutsEnabled && window.presenter.canGoNext)
                window.presenter.nextTrack();
        }
    }
    Shortcut {
        sequence: "F1"
        context: Qt.WindowShortcut
        autoRepeat: false
        enabled: window.primaryKeysEnabled
        onActivated: window.toggleShuffle()
    }
    ProfileSetupDialog {
        id: profileSetupDialog
        contract: window.uiContract
        profile: window.profile
        legacyTexts: !window.inlinePages
        fallbackFocusItem: sideNavigation.nowButton
    }
    Shortcut {
        sequence: "F2"
        context: Qt.WindowShortcut
        autoRepeat: false
        enabled: window.primaryKeysEnabled
        onActivated: window.toggleRepeat()
    }
    Shortcut {
        sequence: "Esc"
        context: Qt.WindowShortcut
        autoRepeat: false
        enabled: window.inlinePageClosingAllowed || (window.windowShortcutsEnabled && window.queueOpen && !preferencesPanel.visible)
        onActivated: {
            if (window.inlinePageClosingAllowed) {
                // The Activity's and the Library's selections end before their page closes.
                if (downloadsPanel.endSelection() || libraryPanel.endSelection())
                    return;
                preferencesPanel.close();
                libraryPanel.close();
                searchPanel.close();
                roomPanel.close();
                playlistsPanel.close();
                downloadsPanel.close();
            } else {
                window.setQueueOpen(false);
            }
        }
    }
    Shortcut {
        sequence: "Ctrl+,"
        // Refocusing an open modal needs the same active-window exception as Ctrl+Q.
        context: Qt.ApplicationShortcut
        autoRepeat: false
        enabled: window.active && window.windowShortcutsEnabled
        onActivated: window.openPreferences()
    }
}
