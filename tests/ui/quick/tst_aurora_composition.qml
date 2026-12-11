import QtQuick
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "AuroraComposition"
    when: windowShown
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    readonly property PlayerPresenter presenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property ShellUiContract contract: testProductUiContract // qmllint disable unqualified
    property var shell
    Component {
        id: shellComponent
        Main {
            uiContract: testCase.contract
            presenter: testCase.presenter
        }
    }
    ListModel {
        id: fakeRecords
    }
    ListModel {
        id: fakeRecent
    }
    QtObject {
        id: fakeLyrics
        property string title: "Cantiga"
        property string artist: "Artista"
        property string album: "Disco"
        property int durationMs: 180000
        property string statusText: ""
        property string currentLine: "Primeiro verso"
        property string nextLine: "Segundo verso"
        property string plainText: ""
        property bool hasSyncedLyrics: true
        property bool busy: false
        property bool canSearch: true
        property bool lyricsCopyProtected: false
    }
    QtObject {
        id: captureLyrics
        property string title: "Maré de Vidro"
        property string artist: "Lia Campos"
        property string album: "Depois da Chuva"
        property int durationMs: 217000
        property string statusText: "Letra sincronizada"
        property string currentLine: "Maré de vidro, leva devagar"
        property string previousLine: "Em que o céu se acende e some"
        property string nextLine: "O que eu não soube te dizer"
        property string plainText: ""
        property bool hasSyncedLyrics: true
        property bool busy: false
        property bool canSearch: true
        property bool lyricsCopyProtected: false
        property bool lyricFindConfigured: false
        property var variants: []
        property bool variantsReady: true
        property bool variantsCanEdit: true
        property bool variantsBusy: false
        property string variantsStatusText: ""
        property bool variantsCanRetrySave: false
        property bool variantsHasPendingChange: false
        property string selectedVariantId: ""
        property var readerVerses: []
        property int activeReaderVerse: -1
        property string romajiSourceRevision: ""
        property string romajiStatusText: ""
        property bool canGenerateRomaji: false
        property string lyricsAttribution: ""
        property bool recordingSearchBusy: false
        property string recordingSearchStatus: ""
        property string recordingSearchRevision: ""
        property var recordingCandidates: []
        property bool canSaveRecording: false
        signal romajiDraftReady(string token, string content)
        function generateRomaji() {
            return "";
        }
        function discardRomaji(token) {
        }
        function searchRecordings(title, artist, album, duration) {
            return true;
        }
        function previewRecording(index, format, revision) {
            return "";
        }
        function useRecording(index, format, revision) {
            return false;
        }
        function cancelRecordingSearch() {
        }
    }
    QtObject {
        id: fakeLibrary
        property bool ready: true
        property bool busy: false
        property int count: 128
        property int visibleCount: 0
        property bool hasPendingChange: false
        property bool canRetrySave: false
        property string statusText: ""
        property string filterText: ""
        property string playingRecordId: ""
        property bool statusProblem: false
        property var model: fakeRecords
        property var recentModel: fakeRecent
        property bool canLocate: false
        property string artworkBase: ""
        property var played: []
        property var enqueued: []
        property var playlistAdds: []
        property var newPlaylists: []
        property var removed: []
        property var located: []
        property bool removeResult: true
        function playNow(id) {
            played = played.concat([id]);
            return true;
        }
        function enqueue(id) {
            enqueued = enqueued.concat([id]);
            return true;
        }
        function addToPlaylist(id, playlist) {
            playlistAdds = playlistAdds.concat([id + ":" + playlist]);
            return true;
        }
        function addToNewPlaylist(id, name) {
            newPlaylists = newPlaylists.concat([id + ":" + name]);
            return true;
        }
        // As the binding does: the call is accepted now and the catalog changes once the save is done.
        function remove(id) {
            removed = removed.concat([id]);
            if (!removeResult)
                return false;
            Qt.callLater(commitRemoval, id);
            return true;
        }
        function commitRemoval(id) {
            for (let row = 0; row < fakeRecent.count; ++row) {
                if (fakeRecent.get(row).recordId === id) {
                    fakeRecent.remove(row);
                    break;
                }
            }
            count = count - 1;
        }
        function locate(id) {
            located = located.concat([id]);
            return true;
        }
        function retryLoad() {
            return true;
        }
        function cancelLocate() {
        }
        function retrySave() {
            return true;
        }
    }
    QtObject {
        id: fakePlaylists
        property bool ready: true
        property bool busy: false
        property bool interactionAllowed: true
        property bool hasPendingChange: false
        property bool canRetrySave: false
        property bool canAddFiles: false
        property bool canReplaceFile: false
        property string statusText: ""
        property string selectedPlaylistId: ""
        property var playlists: [
            {
                id: "a",
                name: "Uma",
                count: 0
            },
            {
                id: "b",
                name: "Outra",
                count: 0
            }
        ]
        property var entries: []
        function retryLoad() {
            return true;
        }
    }
    QtObject {
        id: fakeSearch
        property bool available: true
        property bool busy: false
        property bool requesting: false
        property bool searched: false
        property string query: ""
        property string statusText: ""
        property var results: []
        property bool linksMode: false
        property var linkIssues: []
        property bool canDownloadAll: false
    }
    QtObject {
        id: fakeRoom
        property bool available: false
        property int role: 0
    }
    QtObject {
        id: fakeDownloads
        property bool canCloseAfterFinalSaveFailure: false
        property bool canRetryAdmission: false
        property bool canRetryFinalSave: false
        property bool canRetryStartup: false
        property bool canRenewNamespace: false
        property string warningText: ""
        property string statusText: ""
        property string importConsentJobId: ""
        property string importConsentToken: ""
        property string discardConsentJobId: ""
        property string discardConsentToken: ""
        property var jobsModel: null
    }
    QtObject {
        id: fakeProfile
        property bool needsSetup: false
        property bool available: true
        property string nickname: "Bia"
        property int avatarIndex: 7
        readonly property int avatarCount: 20
        readonly property url avatarSource: "qrc:/rc_music/avatars/avatar-08.svg"
        property var customAvatars: []
        function acceptsNickname(text) {
            return text.length > 0;
        }
        function setNickname(text) {
            return false;
        }
        function chooseBundledAvatar(index) {
            return false;
        }
        function chooseCustomAvatar(file) {
            return false;
        }
    }
    QtObject {
        id: fakeBrowser
        property string errorText: ""
        signal errorChanged
        function open() {
        }
    }

    // The captures show the whole sidebar: counts, the profile chip and the external window icon.
    function mountShellBackends() {
        fakeProfile.needsSetup = false;
        shell.library = fakeLibrary;
        shell.playlists = fakePlaylists;
        shell.onlineSearch = fakeSearch;
        shell.room = fakeRoom;
        shell.downloads = fakeDownloads;
        shell.embeddedBrowser = fakeBrowser;
        shell.profile = fakeProfile;
        wait(0);
        verify(waitForPolish(shell));
    }
    function init() {
        driver.resetLocalScenario();
        driver.setLocalQueueArtworkBase("");
        fakeLibrary.ready = true;
        fakeLibrary.count = 128;
        fakeLibrary.played = [];
        fakeLibrary.enqueued = [];
        fakeLibrary.playlistAdds = [];
        fakeLibrary.newPlaylists = [];
        fakeLibrary.removed = [];
        fakeLibrary.located = [];
        fakeLibrary.removeResult = true;
        fakeLibrary.canLocate = false;
        fakeLibrary.playingRecordId = "";
        fakeRecent.clear();
        driver.setHighContrast(false, false);
        driver.setSystemAppearance(false, false);
        presenter.setThemePreference(PlayerPresenter.LightTheme);
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryCompare(shell, "active", true);
    }
    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        driver.resetLocalScenario();
        driver.setLocalQueueArtworkBase("");
        driver.setHighContrast(false, false);
        presenter.setThemePreference(PlayerPresenter.SystemTheme);
    }
    function loadQueue() {
        driver.enqueueLocalSelection(["C:/Fixture/Primeira.mp3", "C:/Fixture/Repetida.mp3", "C:/Fixture/Repetida.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        driver.publishLocalPosition(41000, 180000);
        presenter.setVolume(0.52);
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
    }
    function commands() {
        return [driver.localLoadCount(), driver.localUnloadCount(), driver.localPlayCount(), driver.localPauseCount(), driver.localSeekCount()];
    }
    function point(item) {
        return item.mapToItem(shell.contentItem, 0, 0);
    }
    function assertControlInside(item) {
        verify(item && item.visible && item.width >= 40 && item.height >= 40);
        const p = point(item);
        verify(p.x >= 0 && p.y >= 0);
        verify(p.x + item.width <= shell.width + 1);
        verify(p.y + item.height <= shell.height + 1);
    }
    function test_editorialHomeShowsRealQueueAndKeepsIdentity() {
        loadQueue();
        const audio = commands();
        const identity = presenter.currentOccurrenceId;
        const header = findChild(shell, "workspace-header");
        verify(header && header.visible, "The musical workspace needs its own header");
        const list = findChild(shell, "home-queue-list");
        verify(list, "The initial page must project the real queue");
        tryCompare(list, "count", 3);
        verify(waitForPolish(shell));
        const cover = findChild(shell, "cover-track");
        const title = findChild(shell, "current-title");
        verify(point(title).x >= point(cover).x + cover.width + 20, "The hero must be horizontal rather than a centered compact player");
        compare(title.text, "Primeira");
        const transport = findChild(shell, "transport-bar");
        findChild(shell, "home-see-queue").Accessible.pressAction();
        tryCompare(shell, "currentPage", "queue");
        findChild(shell, "now").Accessible.pressAction();
        tryCompare(shell, "currentPage", "home");
        compare(findChild(shell, "transport-bar"), transport);
        compare(presenter.currentOccurrenceId, identity);
        compare(presenter.positionMs, 41000);
        compare(presenter.volume, 0.52);
        compare(commands(), audio);
    }
    function test_queueCardsKeepExactOccurrenceIdentity() {
        driver.setLocalQueueArtworkBase("image://queueart/");
        loadQueue();
        const list = findChild(shell, "home-queue-list");
        verify(list);
        tryCompare(list, "count", 3);
        list.forceLayout();
        tryVerify(() => list.itemAtIndex(2) !== null);
        const second = list.itemAtIndex(1);
        const third = list.itemAtIndex(2);
        verify(second.occurrenceId !== third.occurrenceId, "Duplicate paths are distinct queue occurrences");
        compare(second.displayTitle, "Repetida");
        compare(third.displayTitle, "Repetida");
        const thirdId = third.occurrenceId;
        const audio = commands();
        driver.publishArtworkLocalMetadata();
        tryVerify(() => presenter.currentArtworkSource.toString().length > 0);
        tryCompare(list.itemAtIndex(0), "displayTitle", "Título controlado");
        const secondCover = findChild(second, "shelf-card-artwork").source.toString();
        compare(secondCover, "image://queueart/" + occurrenceValue(second.occurrenceId), "Each card shows its own occurrence's cover");
        verify(secondCover !== presenter.currentArtworkSource.toString(), "Do not attribute the playing track's cover to another occurrence");
        compare(commands(), audio);
        const loads = driver.localLoadCount();
        third.Accessible.pressAction();
        tryCompare(presenter, "currentOccurrenceId", thirdId);
        compare(driver.localLoadCount(), loads + 1, "Only explicit card playback issues the load");
        verify(presenter.removeQueueOccurrence(second.occurrenceId));
        tryCompare(list, "count", 2);
        list.forceLayout();
        tryVerify(() => list.itemAtIndex(1) !== null);
        compare(list.itemAtIndex(1).occurrenceId, thirdId);
    }
    function occurrenceValue(occurrenceId) {
        return occurrenceId.substring(occurrenceId.indexOf("-") + 1);
    }
    function shelfCard(list, index) {
        list.positionViewAtIndex(index, ListView.Contain);
        list.forceLayout();
        tryVerify(() => list.itemAtIndex(index) !== null);
        return list.itemAtIndex(index);
    }
    function test_queueShelfMatchesTheMockup() {
        driver.setLocalQueueArtworkBase("image://queueart/");
        loadEightTracks(true);
        verify(waitForPolish(shell));
        const shelf = findChild(shell, "home-queue-shelf");
        tryVerify(() => shelf.visible);
        compare(findChild(shelf, "shelf-title").text, "Na sua fila");
        const see = findChild(shelf, "home-see-queue");
        compare(see.text, "Ver fila");
        const list = findChild(shelf, "home-queue-list");
        tryCompare(list, "count", 8);
        tryCompare(presenter, "currentQueueIndex", 1);
        for (let index = 0; index < 3; ++index) {
            const card = shelfCard(list, index);
            compare(card.width, 150);
            const artwork = findChild(card, "shelf-card-artwork");
            compare(artwork.width, 150);
            compare(artwork.height, 150);
            compare(findChild(card, "shelf-card-playing").visible, index === 1, "only the current card says it is playing");
        }
        compare(findChild(findChild(shelfCard(list, 1), "shelf-card-playing"), "chip-label").text, "Tocando");
        const third = shelfCard(list, 2);
        compare(third.Accessible.name, "Tocar Cais");
        compare(findChild(third, "shelf-card-artwork").source.toString(), "image://queueart/" + occurrenceValue(third.occurrenceId));
        see.Accessible.pressAction();
        tryCompare(shell, "currentPage", "queue");
    }
    // The chip says what the hero says: only a track that is playing is "playing".
    function test_playingChipFollowsThePlaybackState() {
        loadQueue();
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 3);
        const chip = findChild(shelfCard(list, 0), "shelf-card-playing");
        verify(chip.visible);
        driver.publishLocalPaused();
        tryCompare(presenter, "playbackState", PlayerPresenter.Paused);
        tryCompare(chip, "visible", false);
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        tryCompare(chip, "visible", true);
        // An output error keeps the same occurrence current instead of moving on to the next one.
        driver.publishLocalOutputError(false);
        tryCompare(presenter, "playbackState", PlayerPresenter.Error);
        compare(presenter.currentQueueIndex, 0);
        tryCompare(chip, "visible", false);
    }
    function test_queueSubtitleNamesTheNextOnlyWhenKnown() {
        loadEightTracks(true);
        const subtitle = findChild(findChild(shell, "home-queue-shelf"), "shelf-subtitle");
        tryCompare(subtitle, "text", "8 faixas, a próxima é “Cais”");
        verify(presenter.toggleShuffleQueue());
        tryCompare(subtitle, "text", "8 faixas");
        verify(presenter.toggleShuffleQueue());
        verify(!presenter.shuffleQueueEnabled);
        tryVerify(() => subtitle.text.startsWith("8 faixas, a próxima é “"));
        const list = findChild(shell, "home-queue-list");
        verify(presenter.playQueueOccurrence(shelfCard(list, 7).occurrenceId));
        tryCompare(presenter, "currentQueueIndex", 7);
        tryCompare(subtitle, "text", "8 faixas");
        verify(presenter.clearQueue());
        driver.enqueueLocalSelection(["C:/Música/Sozinha.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        tryCompare(subtitle, "text", "1 faixa");
    }
    // The queue of eight scrolled to its end. The card moved first is what makes a replaced queue build cards while the
    // old ones are released.
    function scrolledReorderedQueue() {
        loadEightTracks(true);
        const list = findChild(shell, "home-queue-list");
        verify(presenter.moveQueueOccurrence(shelfCard(list, 6).occurrenceId, 7));
        shelfCard(list, 7);
        verify(list.contentX > 0);
        return list;
    }
    function test_shelfHeightDoesNotFollowTheBuiltCards() {
        const list = scrolledReorderedQueue();
        const cardHeight = shelfCard(list, 7).height;
        verify(cardHeight > 0);
        compare(list.height, cardHeight, "the list is as tall as its cards");
        verify(presenter.clearQueue());
        tryVerify(() => list.contentItem.children.every(child => child.occurrenceId === undefined));
        compare(list.height, cardHeight, "releasing every card keeps the height");
    }
    // A height read from the built cards fell to zero in the middle of the release: the scroll bar then moved the list,
    // which built cards again and ended in a binding loop. A hidden window does not lay the list out between the two.
    function test_replacingTheQueueInAHiddenWindowHasNoBindingLoop() {
        const list = scrolledReorderedQueue();
        shell.visible = false;
        verify(presenter.clearQueue());
        driver.enqueueLocalSelection(["C:/Música/Sozinha.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        tryCompare(list, "count", 1);
        shell.visible = true;
        tryVerify(() => list.itemAtIndex(0) !== null);
        compare(list.itemAtIndex(0).displayTitle, "Sozinha");
        compare(list.height, list.itemAtIndex(0).height);
    }
    function test_cardTitleWrapsToTwoLinesAndKeepsTheFullName() {
        loadQueue();
        const longTitle = "Palavra longa ".repeat(9).substring(0, 120);
        compare(longTitle.length, 120);
        driver.publishNamedLocalMetadata(longTitle, "Artista", "");
        const list = findChild(shell, "home-queue-list");
        const card = shelfCard(list, 0);
        const title = findChild(card, "shelf-card-title");
        tryCompare(title, "text", longTitle);
        verify(waitForPolish(shell));
        compare(title.elide, Text.ElideRight);
        verify(title.lineCount <= 2, "the title takes at most two lines, got " + title.lineCount);
        compare(title.lineCount, 2, "a long title wraps instead of being cut on one line");
        verify(title.truncated);
        compare(card.Accessible.name, "Tocar " + longTitle);
    }
    function homeQueueMenu() {
        return findChild(shell, "home-queue-row-menu");
    }
    // The menu opened from the focused card with the Menu key, the way a keyboard user does.
    function openHomeQueueMenuByKey(card) {
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        keyClick(Qt.Key_Menu);
        const menu = homeQueueMenu();
        verify(menu);
        tryCompare(menu, "opened", true);
        return menu;
    }
    function closeHomeQueueMenu(menu) {
        menu.close();
        tryVerify(() => !menu.visible);
    }
    function test_unavailableQueueCardSaysWhyAndOffersItsMenu_data() {
        return [
            {
                tag: "retry",
                action: "home-queue-menu-retry"
            },
            {
                tag: "locate",
                action: "home-queue-menu-locate"
            }
        ];
    }
    function test_unavailableQueueCardSaysWhyAndOffersItsMenu(data) {
        driver.setLocalQueueArtworkBase("image://queueart/");
        loadEightTracks(true);
        verify(waitForPolish(shell));
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 8);
        const first = shelfCard(list, 0);
        const firstId = first.occurrenceId;
        verify(first.enabled, "an unavailable card is reachable");
        const subtitle = findChild(first, "shelf-card-subtitle");
        compare(subtitle.text, "Arquivo não disponível.");
        verify(Qt.colorEqual(subtitle.color, contract.warningColor), "the unavailable file is a warning");
        compare(findChild(first, "shelf-card-artwork").source.toString(), "", "no cover is read for a missing file");
        compare(first.Accessible.description, "Arquivo não disponível.");
        const see = findChild(shell, "home-see-queue");
        see.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(see, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => shelfCard(list, 0).activeFocus, 5000, "Tab reaches the unavailable card; focus: " + shell.activeFocusItem);
        // Enter and a click load nothing: only the menu offers a way out.
        const loads = driver.localLoadCount();
        const current = presenter.currentOccurrenceId;
        keyClick(Qt.Key_Return);
        mouseClick(first, 20, 20);
        compare(driver.localLoadCount(), loads);
        compare(presenter.currentOccurrenceId, current);
        first.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(first, "activeFocus", true);
        const menu = openHomeQueueMenuByKey(first);
        const play = findChild(shell, "home-queue-menu-play-now");
        verify(play.visible && !play.enabled, "the unavailable track cannot be played from the menu");
        const retry = findChild(shell, "home-queue-menu-retry");
        const locate = findChild(shell, "home-queue-menu-locate");
        verify(retry.visible && retry.enabled);
        verify(locate.visible && locate.enabled);
        compare(retry.text, "Tentar tocar novamente");
        compare(locate.text, "Localizar arquivo…");
        findChild(shell, data.action).Accessible.pressAction();
        tryVerify(() => !menu.visible);
        if (data.action === "home-queue-menu-retry") {
            tryCompare(presenter, "retryingOccurrenceId", firstId);
            driver.publishLocalSourceUnavailable();
            tryCompare(presenter, "retryingOccurrenceId", "");
        } else {
            tryCompare(presenter, "locatingOccurrenceId", firstId);
            driver.cancelLocalLocation();
            tryCompare(presenter, "locatingOccurrenceId", "");
        }
    }
    function prepareRelocatedCard() {
        driver.enqueueLocalSelection(["C:/Música/Duplicada.mp3", "C:/Música/Duplicada.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalSourceUnavailable();
        tryCompare(presenter, "currentQueueIndex", 1);
        driver.publishLocalReady();
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 2);
        const missingId = shelfCard(list, 0).occurrenceId;
        verify(presenter.locateQueueOccurrence(missingId));
        tryCompare(presenter, "locatingOccurrenceId", missingId);
        driver.completeLocalLocation("C:/Música/Relocalizada 日本語.mp3");
        tryCompare(presenter, "locatingOccurrenceId", "");
        return missingId;
    }
    function test_relocatedQueueCardPlaysFromHome() {
        const missingId = prepareRelocatedCard();
        const list = findChild(shell, "home-queue-list");
        const card = shelfCard(list, 0);
        tryCompare(card, "occurrenceId", missingId);
        tryCompare(findChild(card, "shelf-card-subtitle"), "text", "Arquivo localizado");
        compare(card.Accessible.description, "Arquivo localizado. Tente tocar a faixa para conferir.");
        verify(!card.available, "the occurrence stays unavailable until it plays");
        verify(findChild(card, "shelf-card-play").enabled, "a located file can be played");
        const loadsBefore = driver.localLoadCount();
        mouseClick(card, 20, 20);
        tryCompare(presenter, "retryingOccurrenceId", missingId);
        compare(presenter.currentOccurrenceId, missingId);
        compare(driver.localLoadCount(), loadsBefore + 1);
        compare(driver.localLoadedPath(loadsBefore), "C:/Música/Relocalizada 日本語.mp3");
    }
    function fillRecent(total) {
        for (let index = 0; index < total; ++index)
            fakeRecent.append({
                recordId: String(200 - index),
                title: "Faixa " + index,
                artist: "Artista " + index,
                available: index !== 3
            });
    }
    function test_libraryShelfCardsPlayNow() {
        fillRecent(12);
        mountShellBackends();
        const shelf = findChild(shell, "home-library-shelf");
        tryVerify(() => shelf.visible);
        compare(findChild(shelf, "shelf-title").text, "Da sua biblioteca");
        compare(findChild(shelf, "shelf-subtitle").text, "128 faixas");
        const list = findChild(shelf, "home-library-list");
        tryCompare(list, "count", 12);
        const card = shelfCard(list, 0);
        compare(card.Accessible.role, Accessible.Button);
        compare(card.Accessible.name, "Tocar Faixa 0 agora");
        compare(findChild(card, "shelf-card-title").text, "Faixa 0");
        compare(findChild(card, "shelf-card-subtitle").text, "Artista 0");
        const unavailableCard = shelfCard(list, 3);
        // As in the mockup: the artist stays in the subtitle, the chip says it, the card is dimmed, the reason is read.
        compare(findChild(unavailableCard, "shelf-card-subtitle").text, "Artista 3");
        verify(findChild(unavailableCard, "shelf-card-unavailable").visible);
        compare(findChild(unavailableCard, "shelf-card-unavailable").text, "Indisponível");
        for (const name of ["shelf-card-artwork", "shelf-card-title", "shelf-card-subtitle"])
            compare(findChild(unavailableCard, name).opacity, 0.6, name);
        compare(findChild(unavailableCard, "shelf-card-unavailable").opacity, 1);
        // The card of a missing file stays enabled: its menu reaches the locate item.
        compare(unavailableCard.enabled, true);
        compare(unavailableCard.Accessible.description, "Arquivo não encontrado. Localize o arquivo para tocar a faixa.");
        verify(!findChild(card, "shelf-card-playing").visible);
        mouseClick(card);
        tryCompare(fakeLibrary, "played", ["200"]);
        const second = shelfCard(list, 1);
        second.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(second, "activeFocus", true);
        keyClick(Qt.Key_Return);
        tryCompare(fakeLibrary, "played", ["200", "199"]);
        mouseClick(unavailableCard);
        compare(fakeLibrary.played.length, 2, "an unavailable card plays nothing");
        // The wave badge follows the track that plays, and only while it plays.
        loadQueue();
        fakeLibrary.playingRecordId = "200";
        tryVerify(() => findChild(shelfCard(list, 0), "shelf-card-playing").visible);
        compare(shelfCard(list, 0).Accessible.description, "Tocando");
        verify(!findChild(shelfCard(list, 1), "shelf-card-playing").visible);
        driver.publishLocalPaused();
        tryCompare(presenter, "playbackState", PlayerPresenter.Paused);
        tryVerify(() => !findChild(shelfCard(list, 0), "shelf-card-playing").visible);
        const see = findChild(shelf, "home-see-library");
        compare(see.text, "Ver toda a biblioteca");
        see.Accessible.pressAction();
        tryCompare(shell, "currentPage", "library");
    }
    function homeLibraryMenu() {
        return findChild(shell, "home-library-track-menu");
    }
    function homeLibraryFeedback() {
        return findChild(shell, "home-library-feedback");
    }
    // The menu opened from the focused library card with the Menu key.
    function openHomeLibraryMenuByKey(card) {
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        keyClick(Qt.Key_Menu);
        const menu = homeLibraryMenu();
        verify(menu);
        tryCompare(menu, "opened", true);
        return menu;
    }
    function closeHomeLibraryMenu(menu) {
        menu.close();
        tryVerify(() => !menu.visible);
    }
    // The playlists submenu of the open menu, opened with the pointer.
    function openHomePlaylistSubmenu(menu) {
        const entry = menu.itemAt(2);
        mouseClick(entry);
        tryCompare(entry.subMenu, "opened", true);
        return entry.subMenu;
    }
    // Hover and focus show the actions of a library card; the play button plays, the plus enqueues.
    function test_libraryCardsShowTheirActions() {
        fillRecent(5);
        mountShellBackends();
        loadQueue();
        fakeLibrary.playingRecordId = "200";
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 5);
        // The focus scrolls the home to the shelf, so the pointer lands on its cards.
        const second = shelfCard(list, 1);
        second.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(second, "activeFocus", true);
        verify(waitForPolish(shell));
        const idle = shelfCard(list, 4);
        for (const name of ["shelf-card-play", "shelf-card-enqueue", "shelf-card-more"])
            verify(!findChild(idle, name).visible, name + " hides at rest");
        // The playing chip shows at rest and gives way to the actions while they show.
        const playing = shelfCard(list, 0);
        tryVerify(() => findChild(playing, "shelf-card-playing").visible);
        mouseMove(playing, 40, 90);
        tryCompare(playing, "hovered", true);
        for (const name of ["shelf-card-play", "shelf-card-enqueue", "shelf-card-more"])
            verify(findChild(playing, name).visible, name + " shows on hover");
        verify(!findChild(playing, "shelf-card-playing").visible, "the actions take the place of the playing chip");
        // The focus shows them too.
        idle.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(idle, "activeFocus", true);
        for (const name of ["shelf-card-play", "shelf-card-enqueue", "shelf-card-more"])
            verify(findChild(idle, name).visible, name + " shows on focus");
        // An unavailable card keeps the more button, which leads to the locate item; it has no play or plus.
        const missing = shelfCard(list, 3);
        mouseMove(missing, 40, 90);
        tryCompare(missing, "hovered", true);
        verify(findChild(missing, "shelf-card-more").visible);
        verify(!findChild(missing, "shelf-card-enqueue").visible);
        verify(!findChild(missing, "shelf-card-play").enabled);
        // The play button plays the track now.
        mouseMove(second, 40, 90);
        tryCompare(second, "hovered", true);
        mouseClick(findChild(second, "shelf-card-play"));
        tryCompare(fakeLibrary, "played", ["199"]);
        // The plus enqueues it and the feedback line says so, in the success tone, without a link to the queue.
        verify(!homeLibraryFeedback().visible);
        mouseMove(second, 40, 90);
        mouseClick(findChild(second, "shelf-card-enqueue"));
        tryCompare(fakeLibrary, "enqueued", ["199"]);
        const feedback = homeLibraryFeedback();
        tryVerify(() => feedback.visible);
        compare(findChild(feedback, "feedback-text").text, "“Faixa 1” foi para o fim da fila.");
        compare(findChild(feedback, "feedback-icon").iconName, "check-circle");
        const shelf = findChild(shell, "home-library-shelf");
        verify(!findChild(shelf, "library-see-queue"), "the queue shelf is on the same page: no link to the queue");
        // It sits just below the heading of the shelf, above the cards.
        const heading = findChild(shelf, "shelf-title").mapToItem(shelf, 0, 0).y;
        const line = feedback.mapToItem(shelf, 0, 0).y;
        const cardsTop = list.mapToItem(shelf, 0, 0).y;
        verify(line > heading && line + feedback.height <= cardsTop, "the line sits between the heading and the cards");
    }
    function test_libraryCardMenuOnHome() {
        fillRecent(5);
        fakeLibrary.canLocate = true;
        mountShellBackends();
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 5);
        const card = shelfCard(list, 1);
        // Opened by the pointer, the menu has no focused item: while it is open the window shortcuts stand down.
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        verify(waitForPolish(shell));
        mouseMove(card, 40, 90);
        tryCompare(card, "hovered", true);
        mouseClick(findChild(card, "shelf-card-more"));
        const menu = homeLibraryMenu();
        tryCompare(menu, "opened", true);
        compare(shell.windowContextFree, false);
        const audio = commands();
        const state = homeKeyState();
        keyClick(Qt.Key_Space);
        keyClick(Qt.Key_M);
        verify(menu.visible, "the menu is still open");
        compare(commands(), audio);
        compare(homeKeyState(), state);
        compare(fakeLibrary.played, []);
        closeHomeLibraryMenu(menu);
        // Opened with the Menu key, the focus starts on the first item and the items are those of the library.
        openHomeLibraryMenuByKey(card);
        tryCompare(findChild(shell, "home-library-menu-play"), "activeFocus", true);
        const names = [];
        for (let index = 0; index < menu.count; ++index)
            names.push(menu.itemAt(index).objectName);
        compare(names.filter(name => name.length > 0), ["home-library-menu-play", "home-library-menu-enqueue", "home-library-menu-playlists", "home-library-menu-edit", "home-library-menu-locate", "home-library-menu-remove"]);
        compare(findChild(shell, "home-library-menu-play").text, "Tocar agora");
        compare(menu.title, card.title);
        // An open menu, and below it each dialog, silences the window shortcuts and gives them back on close.
        const page = findChild(shell, "home-page");
        verify(page.blockingUiOpen);
        compare(findChild(shell, "home-library-menu-remove").text, "Remover da biblioteca…");
        verify(!findChild(shell, "home-library-menu-locate").visible, "an available track has nothing to locate");
        // A playlist of the submenu gets the track.
        openHomePlaylistSubmenu(menu);
        const choice = findChild(shell, "home-library-playlist-choice-a");
        verify(choice);
        compare(choice.text, "Uma");
        mouseClick(choice);
        compare(fakeLibrary.playlistAdds, ["199:a"]);
        const feedback = homeLibraryFeedback();
        tryVerify(() => feedback.visible);
        compare(findChild(feedback, "feedback-text").text, "“Faixa 1” foi para a playlist “Uma”.");
        tryVerify(() => !menu.visible);
        // The new-playlist item opens the name dialog; Esc gives the focus back to the card.
        const again = openHomeLibraryMenuByKey(card);
        openHomePlaylistSubmenu(again);
        const create = findChild(shell, "home-library-playlist-new");
        verify(create);
        compare(create.text, "Nova playlist…");
        mouseClick(create);
        const dialog = findChild(shell, "home-library-new-playlist");
        tryCompare(dialog, "opened", true);
        tryCompare(findChild(shell, "home-library-new-playlist-name"), "activeFocus", true);
        verify(page.blockingUiOpen, "the name dialog blocks the window shortcuts");
        compare(shell.windowContextFree, false);
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        tryCompare(page, "blockingUiOpen", false);
        compare(shell.windowContextFree, true);
        tryVerify(() => card.activeFocus, 5000, "focus: " + shell.activeFocusItem);
        compare(shell.currentPage, "home");
        compare(fakeLibrary.newPlaylists, []);
        // Esc closes only the menu, and the card has the focus again.
        const third = openHomeLibraryMenuByKey(card);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !third.visible);
        tryCompare(card, "activeFocus", true);
        compare(shell.currentPage, "home");
    }
    // The notice shows the trimmed name, with the placeholders of the name left alone.
    function test_newPlaylistFromTheHomeMenu() {
        fillRecent(3);
        mountShellBackends();
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 3);
        const menu = openHomeLibraryMenuByKey(shelfCard(list, 1));
        openHomePlaylistSubmenu(menu);
        mouseClick(findChild(shell, "home-library-playlist-new"));
        const dialog = findChild(shell, "home-library-new-playlist");
        tryCompare(dialog, "opened", true);
        compare(findChild(dialog, "playlist-name-advice").text, "“Faixa 1” entra na playlist nova.");
        tryCompare(findChild(shell, "home-library-new-playlist-name"), "activeFocus", true);
        const field = findChild(shell, "home-library-new-playlist-name");
        for (const letter of "  Favoritas ")
            keyClick(letter);
        field.insert(field.cursorPosition, "%2");
        for (const letter of "  ")
            keyClick(letter);
        keyClick(Qt.Key_Return);
        compare(fakeLibrary.newPlaylists, ["199:  Favoritas %2  "]);
        tryCompare(dialog, "visible", false);
        const feedback = homeLibraryFeedback();
        tryVerify(() => feedback.visible);
        compare(findChild(feedback, "feedback-text").text, "“Faixa 1” foi para a playlist “Favoritas %2”.");
        tryVerify(() => shelfCard(list, 1).activeFocus, 5000, "focus: " + shell.activeFocusItem);
    }
    function confirmHomeLibraryRemoval(card) {
        openHomeLibraryMenuByKey(card);
        findChild(shell, "home-library-menu-remove").Accessible.pressAction();
        const confirmation = findChild(shell, "home-library-remove-confirmation");
        tryCompare(confirmation, "opened", true);
        verify(confirmation.title.indexOf(card.title) >= 0);
        return confirmation;
    }
    function test_removingALibraryCardFromHome() {
        fillRecent(5);
        mountShellBackends();
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 5);
        const confirmation = confirmHomeLibraryRemoval(shelfCard(list, 1));
        mouseClick(findChild(confirmation, "home-library-remove-confirmation-confirm"));
        tryCompare(confirmation, "visible", false);
        tryCompare(fakeLibrary, "removed", ["199"]);
        tryCompare(list, "count", 4);
        // The card that took the place has the focus.
        tryVerify(() => shelfCard(list, 1).activeFocus, 5000, "focus: " + shell.activeFocusItem);
        compare(shelfCard(list, 1).recordId, "198");
        // The last card: the one before it.
        const last = shelfCard(list, 3);
        const lastId = last.recordId;
        const again = confirmHomeLibraryRemoval(last);
        mouseClick(findChild(again, "home-library-remove-confirmation-confirm"));
        tryCompare(fakeLibrary, "removed", ["199", lastId]);
        tryCompare(list, "count", 3);
        tryVerify(() => shelfCard(list, 2).activeFocus, 5000, "focus: " + shell.activeFocusItem);
    }
    // Cancel, and Esc, leave the focus on the card the confirmation was asked for, whatever the row.
    function test_cancellingALibraryRemovalKeepsTheFocusOnItsCard_data() {
        return [
            {
                tag: "cancel",
                close: "button"
            },
            {
                tag: "escape",
                close: "escape"
            }
        ];
    }
    function test_cancellingALibraryRemovalKeepsTheFocusOnItsCard(data) {
        fillRecent(5);
        mountShellBackends();
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 5);
        const page = findChild(shell, "home-page");
        const card = shelfCard(list, 3);
        const confirmation = confirmHomeLibraryRemoval(card);
        verify(page.blockingUiOpen, "the confirmation blocks the window shortcuts");
        compare(shell.windowContextFree, false);
        if (data.close === "button")
            mouseClick(findChild(confirmation, "home-library-remove-confirmation-cancel"));
        else
            keyClick(Qt.Key_Escape);
        tryCompare(confirmation, "visible", false);
        tryCompare(page, "blockingUiOpen", false);
        compare(shell.windowContextFree, true);
        compare(fakeLibrary.removed, []);
        tryVerify(() => shelfCard(list, 3).activeFocus, 5000, "focus: " + shell.activeFocusItem);
        compare(list.count, 5);
    }
    function test_removingTheOnlyLibraryCardMovesTheFocusToOpenAudio() {
        fillRecent(1);
        fakeLibrary.count = 1;
        mountShellBackends();
        const shelf = findChild(shell, "home-library-shelf");
        tryVerify(() => shelf.visible);
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 1);
        const confirmation = confirmHomeLibraryRemoval(shelfCard(list, 0));
        mouseClick(findChild(confirmation, "home-library-remove-confirmation-confirm"));
        tryVerify(() => !shelf.visible);
        tryVerify(() => findChild(shell, "open-audio").activeFocus, 5000, "focus: " + shell.activeFocusItem);
    }
    function test_aRefusedLibraryRemovalReturnsTheFocusToTheCard() {
        fillRecent(3);
        fakeLibrary.removeResult = false;
        mountShellBackends();
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 3);
        const card = shelfCard(list, 1);
        const confirmation = confirmHomeLibraryRemoval(card);
        mouseClick(findChild(confirmation, "home-library-remove-confirmation-confirm"));
        tryCompare(confirmation, "visible", false);
        compare(fakeLibrary.removed, ["199"]);
        tryVerify(() => card.activeFocus, 5000, "focus: " + shell.activeFocusItem);
        compare(list.count, 3);
    }
    // The card of a missing file is enabled and in the Tab order, so its menu can reach the locate item.
    function test_unavailableLibraryCardIsReachable() {
        fillRecent(5);
        fakeLibrary.canLocate = true;
        mountShellBackends();
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 5);
        const missing = shelfCard(list, 3);
        verify(missing.enabled);
        shelfCard(list, 2).forceActiveFocus(Qt.TabFocusReason);
        tryCompare(shelfCard(list, 2), "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => shelfCard(list, 3).activeFocus, 5000, "focus: " + shell.activeFocusItem);
        // The click and Enter on it play nothing and show nothing.
        mouseClick(missing);
        keyClick(Qt.Key_Return);
        compare(fakeLibrary.played, []);
        verify(!homeLibraryFeedback().visible);
        const menu = openHomeLibraryMenuByKey(missing);
        verify(!findChild(shell, "home-library-menu-play").enabled);
        const locate = findChild(shell, "home-library-menu-locate");
        verify(locate.visible);
        verify(locate.enabled);
        locate.Accessible.pressAction();
        tryVerify(() => !menu.visible);
        compare(fakeLibrary.located, ["197"]);
        // Without a way to locate, the item stays away.
        fakeLibrary.canLocate = false;
        const plain = openHomeLibraryMenuByKey(missing);
        verify(!findChild(shell, "home-library-menu-locate").visible);
        closeHomeLibraryMenu(plain);
    }
    // The feedback belongs to the home: it does not wait there for the user's return.
    function test_homeFeedbackLeavesWithTheHome() {
        fillRecent(3);
        mountShellBackends();
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 3);
        const card = shelfCard(list, 0);
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        mouseClick(findChild(card, "shelf-card-enqueue"));
        const feedback = homeLibraryFeedback();
        tryVerify(() => feedback.visible);
        findChild(shell, "home-see-library").Accessible.pressAction();
        tryCompare(shell, "currentPage", "library");
        findChild(shell, "now").Accessible.pressAction();
        tryCompare(shell, "currentPage", "home");
        verify(waitForPolish(shell));
        verify(!feedback.visible, "the notice of the last visit is gone");
    }
    // The open file chooser is a real reason to refuse opening; the room guest is refused by the presenter itself.
    function test_libraryShelfCardsAreDisabledWithoutOpening() {
        fillRecent(3);
        mountShellBackends();
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 3);
        verify(shelfCard(list, 0).enabled);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "selectingAudioFiles", true);
        tryCompare(shelfCard(list, 0), "enabled", false);
        tryCompare(shelfCard(list, 1), "enabled", false);
        // A guard, not a Red: no menu opens on a disabled card. Any key press ends the chooser of the test, so the
        // Menu key cannot be tried here: a disabled card cannot take the focus for it.
        const menu = homeLibraryMenu();
        mouseClick(shelfCard(list, 0), 75, 75, Qt.RightButton);
        verify(!menu.visible, "a right click opens no menu while the player cannot open anything");
        tryCompare(presenter, "selectingAudioFiles", true);
        const see = findChild(shell, "home-see-library");
        see.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        verify(!focusIsInside(list), "the disabled cards are out of the Tab order");
        driver.cancelLocalAudioSelection();
        tryCompare(presenter, "selectingAudioFiles", false);
        tryCompare(shelfCard(list, 0), "enabled", true);
    }
    function focusIsInside(list) {
        for (let item = shell.activeFocusItem; item; item = item.parent) {
            if (item === list)
                return true;
        }
        return false;
    }
    // A guard on the page: a save that only changes another record leaves the shelf where it was. The real
    // fix, the model without a reset, is C++ work with its own test; the fake model never resets.
    function test_libraryShelfKeepsItsPlaceOnSave() {
        fillRecent(12);
        mountShellBackends();
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 12);
        const card = shelfCard(list, 8);
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        verify(waitForPolish(shell));
        const before = list.contentX;
        verify(before > 0, "the list is scrolled to the eighth card");
        fakeRecent.setProperty(2, "artist", "Outro artista");
        // The changed card is only looked at: asking for it by index would scroll the list to it.
        tryVerify(() => list.itemAtIndex(2) !== null && findChild(list.itemAtIndex(2), "shelf-card-subtitle").text === "Outro artista");
        compare(list.contentX, before);
        verify(list.itemAtIndex(8).activeFocus, "the focus stays on the eighth card");
    }
    // Opening the library from the shelf link hides the whole home: the focus goes to the library, not to open-audio.
    function test_openingTheLibraryFromTheShelfLinkKeepsTheFocusThere() {
        fillRecent(3);
        mountShellBackends();
        const see = findChild(shell, "home-see-library");
        tryVerify(() => see.visible);
        see.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(see, "activeFocus", true);
        keyClick(Qt.Key_Return);
        tryCompare(shell, "currentPage", "library");
        const panel = findChild(shell, "library-panel");
        tryVerify(() => focusInside(panel), 5000, "focus: " + shell.activeFocusItem);
        verify(!findChild(shell, "open-audio").activeFocus);
        // The calls the hide deferred run before this marker, and the layout settles: then the focus is checked again.
        let settled = false;
        Qt.callLater(() => settled = true);
        tryVerify(() => settled);
        verify(waitForPolish(shell));
        verify(focusInside(panel), "the focus stays in the library; now: " + shell.activeFocusItem);
    }
    // A click on a card starts playback and leaves the home shown: the focus stays on the home.
    function test_clickingAShelfCardKeepsTheFocusOnTheHome() {
        fillRecent(3);
        mountShellBackends();
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 3);
        const card = shelfCard(list, 0);
        mouseClick(card);
        tryCompare(fakeLibrary, "played", ["200"]);
        tryCompare(card, "activeFocus", true);
        verify(!findChild(shell, "open-audio").activeFocus);
    }
    function focusInside(root) {
        for (let item = shell.activeFocusItem; item; item = item.parent) {
            if (item === root)
                return true;
        }
        return false;
    }
    function test_focusLeavesAHidingLibraryShelfForOpenAudio() {
        fillRecent(3);
        mountShellBackends();
        const shelf = findChild(shell, "home-library-shelf");
        tryVerify(() => shelf.visible);
        const see = findChild(shell, "home-see-library");
        see.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(see, "activeFocus", true);
        fakeLibrary.ready = false;
        tryVerify(() => !shelf.visible);
        tryVerify(() => findChild(shell, "open-audio").activeFocus, 5000, "focus: " + shell.activeFocusItem);
        fakeLibrary.ready = true;
        tryVerify(() => shelf.visible);
        const card = shelfCard(findChild(shell, "home-library-list"), 1);
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        fakeLibrary.ready = false;
        tryVerify(() => !shelf.visible);
        tryVerify(() => findChild(shell, "open-audio").activeFocus, 5000, "focus: " + shell.activeFocusItem);
    }
    function test_libraryShelfHidesWithoutTracks() {
        fakeRecent.append({
            recordId: "1",
            title: "Faixa",
            artist: "Artista",
            available: true
        });
        const shelf = findChild(shell, "home-library-shelf");
        verify(shelf);
        compare(shell.library, null);
        verify(!shelf.visible, "no library, no shelf");
        mountShellBackends();
        tryVerify(() => shelf.visible);
        fakeLibrary.count = 0;
        tryVerify(() => !shelf.visible, 5000, "an empty library shows no shelf");
    }
    // The user's text is substituted once: a title with a placeholder keeps it literally.
    function test_shelfTextsKeepPlaceholdersInTitles() {
        fakeRecent.append({
            recordId: "1",
            title: "Faixa %2 ao vivo",
            artist: "Artista",
            available: true
        });
        mountShellBackends();
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 1);
        compare(shelfCard(list, 0).Accessible.name, "Tocar Faixa %2 ao vivo agora");
        driver.enqueueLocalSelection(["C:/Música/Primeira.mp3", "C:/Música/Cem %1 por cento.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        const subtitle = findChild(findChild(shell, "home-queue-shelf"), "shelf-subtitle");
        tryCompare(subtitle, "text", "2 faixas, a próxima é “Cem %1 por cento”");
    }
    function assertActionsShown(card) {
        verify(findChild(card, "shelf-card-play").visible, "the play button shows");
        verify(findChild(card, "shelf-card-more").visible, "the more button shows");
        verify(!findChild(card, "shelf-card-enqueue").visible, "a card of the queue has no enqueue button");
    }
    function test_queueCardsShowPlayAndMore() {
        loadQueue();
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 3);
        const idle = shelfCard(list, 2);
        for (const name of ["shelf-card-play", "shelf-card-enqueue", "shelf-card-more"])
            verify(!findChild(idle, name).visible, name + " hides at rest");
        // The pointer shows the actions.
        const target = shelfCard(list, 1);
        const targetId = target.occurrenceId;
        mouseMove(target, 40, 90);
        tryCompare(target, "hovered", true);
        assertActionsShown(target);
        // The actions take the place of the playing chip of the card that plays.
        const playingCard = shelfCard(list, 0);
        tryVerify(() => findChild(playingCard, "shelf-card-playing").visible);
        mouseMove(playingCard, 40, 90);
        tryCompare(playingCard, "hovered", true);
        verify(!findChild(playingCard, "shelf-card-playing").visible, "the actions hide the playing chip");
        mouseMove(target, 40, 90);
        tryCompare(target, "hovered", true);
        // So does the focus.
        idle.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(idle, "activeFocus", true);
        assertActionsShown(idle);
        // The play button plays the occurrence.
        mouseClick(findChild(target, "shelf-card-play"));
        tryCompare(presenter, "currentOccurrenceId", targetId);
        // The more button and the right button open the queue menu for the card.
        const menu = homeQueueMenu();
        mouseMove(target, 40, 90);
        tryCompare(target, "hovered", true);
        mouseClick(findChild(target, "shelf-card-more"));
        tryCompare(menu, "opened", true);
        compare(menu.occurrenceId, targetId);
        const expected = [["home-queue-menu-play-now", "Tocar agora", "Enter"], ["home-queue-menu-move-up", "Mover para cima", "Alt+↑"], ["home-queue-menu-move-down", "Mover para baixo", "Alt+↓"], ["home-queue-menu-remove", "Remover da fila", "Delete"]];
        for (const row of expected) {
            const item = findChild(shell, row[0]);
            verify(item && item.visible, row[0]);
            compare(item.text, row[1]);
            compare(item.shortcutText, row[2]);
        }
        for (const name of ["home-queue-menu-add-lyrics-variant", "home-queue-menu-retry", "home-queue-menu-locate"])
            verify(!findChild(shell, name).visible, name + " is for a track that offers it");
        closeHomeQueueMenu(menu);
        const other = shelfCard(list, 2);
        mouseClick(other, 75, 75, Qt.RightButton);
        tryCompare(menu, "opened", true);
        compare(menu.occurrenceId, other.occurrenceId);
        closeHomeQueueMenu(menu);
    }
    function test_queueCardMenuFromTheKeyboard() {
        loadQueue();
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 3);
        const card = shelfCard(list, 1);
        for (const key of [
            {
                code: Qt.Key_Menu,
                modifiers: Qt.NoModifier
            },
            {
                code: Qt.Key_F10,
                modifiers: Qt.ShiftModifier
            }
        ]) {
            card.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(card, "activeFocus", true);
            keyClick(key.code, key.modifiers);
            const menu = homeQueueMenu();
            tryCompare(menu, "opened", true);
            tryCompare(findChild(shell, "home-queue-menu-play-now"), "activeFocus", true);
            compare(menu.occurrenceId, card.occurrenceId);
            keyClick(Qt.Key_Escape);
            tryVerify(() => !menu.visible);
            tryCompare(card, "activeFocus", true);
            compare(shell.currentPage, "home", "Esc closes the menu and stays on the home");
        }
    }
    // The pointer resting over the focused card does not turn the Menu key into a mouse gesture: the focus enters the menu.
    function test_menuKeysFocusTheFirstItemWithThePointerOverTheCard() {
        loadQueue();
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 3);
        const card = shelfCard(list, 1);
        mouseMove(card, 40, 90);
        tryCompare(card, "hovered", true);
        for (const key of [
            {
                code: Qt.Key_Menu,
                modifiers: Qt.NoModifier
            },
            {
                code: Qt.Key_F10,
                modifiers: Qt.ShiftModifier
            }
        ]) {
            card.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(card, "activeFocus", true);
            keyClick(key.code, key.modifiers);
            const menu = homeQueueMenu();
            tryCompare(menu, "opened", true);
            tryCompare(findChild(shell, "home-queue-menu-play-now"), "activeFocus", true);
            closeHomeQueueMenu(menu);
        }
    }
    // The more button reached by a screen reader (a press action, no pointer) is a keyboard gesture too.
    function test_moreButtonPressActionFocusesTheFirstItem() {
        loadQueue();
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 3);
        const card = shelfCard(list, 1);
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        const more = findChild(card, "shelf-card-more");
        tryCompare(more, "visible", true);
        more.Accessible.pressAction();
        const menu = homeQueueMenu();
        tryCompare(menu, "opened", true);
        compare(menu.occurrenceId, card.occurrenceId);
        tryCompare(findChild(shell, "home-queue-menu-play-now"), "activeFocus", true);
    }
    function test_locatingFromTheCardMenuReturnsTheFocusToTheCard_data() {
        return [
            {
                tag: "cancelled",
                finish: "cancel"
            },
            {
                tag: "completed",
                finish: "complete"
            }
        ];
    }
    function test_locatingFromTheCardMenuReturnsTheFocusToTheCard(data) {
        loadEightTracks(true);
        verify(waitForPolish(shell));
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 8);
        const first = shelfCard(list, 0);
        const id = first.occurrenceId;
        const menu = openHomeQueueMenuByKey(first);
        findChild(shell, "home-queue-menu-locate").Accessible.pressAction();
        tryCompare(presenter, "locatingOccurrenceId", id);
        tryVerify(() => !menu.visible);
        if (data.finish === "cancel")
            driver.cancelLocalLocation();
        else
            driver.completeLocalLocation("C:/Música/Achada.mp3");
        tryCompare(presenter, "locatingOccurrenceId", "");
        tryVerify(() => shelfCard(list, 0).activeFocus, 5000, "the card has the focus again; now: " + shell.activeFocusItem);
    }
    function homeKeyState() {
        return [presenter.currentOccurrenceId, presenter.playbackState, presenter.muted, presenter.shuffleQueueEnabled, presenter.repeatQueueEnabled, presenter.positionMs, shell.currentPage, shell.queueOpen].join();
    }
    function test_homeMenusOwnTheirKeys() {
        loadQueue();
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 3);
        const card = shelfCard(list, 1);
        mouseMove(card, 40, 90);
        tryCompare(card, "hovered", true);
        mouseClick(findChild(card, "shelf-card-more"));
        const menu = homeQueueMenu();
        tryCompare(menu, "opened", true);
        // The popup swallows keys of its own accord; the window must also stand down for as long as the menu shows,
        // fade-out included, whatever holds the focus.
        compare(shell.windowContextFree, false, "an open home menu silences the window shortcuts");
        const audio = commands();
        const state = homeKeyState();
        keyClick(Qt.Key_Space);
        keyClick(Qt.Key_M);
        keyClick(Qt.Key_F1);
        keyClick(Qt.Key_F2);
        keyClick(Qt.Key_Right, Qt.ShiftModifier);
        keyClick(Qt.Key_L, Qt.ControlModifier);
        verify(menu.visible, "the menu is still open");
        compare(commands(), audio);
        compare(homeKeyState(), state);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !menu.visible);
        compare(shell.currentPage, "home");
        compare(shell.windowContextFree, true, "the shortcuts are back once the menu is gone");
        // With the menu closed the same keys act again.
        keyClick(Qt.Key_M);
        tryCompare(presenter, "muted", true);
    }
    function test_queueCardMenuActions_data() {
        return [
            {
                tag: "play-now",
                index: 3,
                action: "home-queue-menu-play-now"
            },
            {
                tag: "move-up",
                index: 2,
                action: "home-queue-menu-move-up"
            },
            {
                tag: "move-down",
                index: 1,
                action: "home-queue-menu-move-down"
            },
            {
                tag: "remove",
                index: 2,
                action: "home-queue-menu-remove"
            },
            {
                tag: "remove-last",
                index: 7,
                action: "home-queue-menu-remove"
            }
        ];
    }
    function queueOrder(list) {
        const order = [];
        for (let index = 0; index < list.count; ++index)
            order.push(shelfCard(list, index).occurrenceId);
        return order;
    }
    function test_queueCardMenuActions(data) {
        loadEightTracks(false);
        verify(waitForPolish(shell));
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 8);
        const subtitle = findChild(findChild(shell, "home-queue-shelf"), "shelf-subtitle");
        tryCompare(subtitle, "text", "8 faixas, a próxima é “Luz de Inverno”");
        // Reading the order scrolls the shelf, which rebuilds its cards: take the card after it.
        const order = queueOrder(list);
        const card = shelfCard(list, data.index);
        const id = card.occurrenceId;
        const title = card.displayTitle;
        const menu = openHomeQueueMenuByKey(card);
        findChild(shell, data.action).Accessible.pressAction();
        tryVerify(() => !menu.visible);
        if (data.tag === "play-now") {
            tryCompare(presenter, "currentOccurrenceId", id);
        } else if (data.tag === "move-up" || data.tag === "move-down") {
            const destination = data.tag === "move-up" ? data.index - 1 : data.index + 1;
            order.splice(data.index, 1);
            order.splice(destination, 0, id);
            tryCompare(subtitle, "text", "8 faixas, a próxima é “Cais”");
            tryCompare(card, "activeFocus", true);
            tryVerify(() => queueOrder(list).join() === order.join());
            compare(driver.lastAccessibleAnnouncement(), title + " movida para a posição " + (destination + 1) + " de 8.");
        } else {
            tryCompare(list, "count", 7);
            verify(queueOrder(list).indexOf(id) < 0, "the card left the shelf");
            const heirIndex = Math.min(data.index, 6);
            tryVerify(() => shelfCard(list, heirIndex).activeFocus, 5000, "the heir has the focus; now: " + shell.activeFocusItem);
        }
    }
    function test_homeQueueMenuClosesWhenItsTrackLeaves() {
        loadEightTracks(false);
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 8);
        const card = shelfCard(list, 2);
        const id = card.occurrenceId;
        const menu = openHomeQueueMenuByKey(card);
        compare(menu.title, card.displayTitle);
        verify(presenter.removeQueueOccurrence(id));
        tryVerify(() => !menu.visible);
        tryCompare(list, "count", 7);
        findChild(shell, "home-queue-menu-remove").triggered();
        findChild(shell, "home-queue-menu-play-now").triggered();
        verify(waitForPolish(shell));
        compare(list.count, 7, "a late trigger removes nothing");
    }
    function test_removingTheLastQueueCardMovesTheFocusToOpenAudio() {
        driver.enqueueLocalSelection(["C:/Música/Sozinha.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        const shelf = findChild(shell, "home-queue-shelf");
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 1);
        const menu = openHomeQueueMenuByKey(shelfCard(list, 0));
        findChild(shell, "home-queue-menu-remove").Accessible.pressAction();
        tryVerify(() => !shelf.visible);
        tryVerify(() => !menu.visible);
        tryVerify(() => findChild(shell, "open-audio").activeFocus, 5000, "focus: " + shell.activeFocusItem);
    }
    function test_homeQueueMenuStaysInsideTheMinimumWindow() {
        shell.width = 720;
        shell.height = 520;
        loadEightTracks(false);
        verify(waitForPolish(shell));
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 8);
        let last = null;
        for (let index = 0; index < 8; ++index) {
            const item = list.itemAtIndex(index);
            if (item && item.mapToItem(shell.contentItem, 0, 0).x + item.width <= shell.width)
                last = item;
        }
        verify(last, "a card is visible");
        const menu = openHomeQueueMenuByKey(last);
        const origin = menu.background.mapToItem(shell.contentItem, 0, 0);
        verify(origin.x >= 0 && origin.y >= 0);
        verify(origin.x + menu.background.width <= shell.width + 0.5);
        verify(origin.y + menu.background.height <= shell.height + 0.5);
    }
    // A queue whose every file is gone has no card to focus: Tab and Backtab cross the shelf both ways.
    function test_allUnavailableQueueShelfDoesNotTrapFocus() {
        fakeRecent.append({
            recordId: "1",
            title: "Faixa",
            artist: "Artista",
            available: true
        });
        mountShellBackends();
        driver.enqueueLocalSelection(["C:/Música/Ausente 1.mp3", "C:/Música/Ausente 2.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        const first = presenter.currentOccurrenceId;
        driver.publishLocalSourceUnavailable();
        tryVerify(() => presenter.currentOccurrenceId !== first);
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalSourceUnavailable();
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 2);
        tryVerify(() => !shelfCard(list, 0).available && !shelfCard(list, 1).available, 5000, "every queue card is unavailable");
        const seeQueue = findChild(shell, "home-see-queue");
        const seeLibrary = findChild(shell, "home-see-library");
        tryVerify(() => findChild(shell, "home-queue-shelf").visible && seeQueue.enabled && seeLibrary.visible);
        // The unavailable cards are reachable: one Tab each, then the library link, and back the same way.
        seeQueue.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(seeQueue, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryVerify(() => shelfCard(list, 0).activeFocus, 5000, "first card; focus: " + shell.activeFocusItem);
        keyClick(Qt.Key_Tab);
        tryVerify(() => shelfCard(list, 1).activeFocus, 5000, "second card; focus: " + shell.activeFocusItem);
        keyClick(Qt.Key_Tab);
        tryCompare(seeLibrary, "activeFocus", true);
        keyClick(Qt.Key_Backtab);
        tryVerify(() => shelfCard(list, 1).activeFocus, 5000, "back to the second card; focus: " + shell.activeFocusItem);
        keyClick(Qt.Key_Backtab);
        tryVerify(() => shelfCard(list, 0).activeFocus, 5000, "back to the first card; focus: " + shell.activeFocusItem);
        keyClick(Qt.Key_Backtab);
        tryCompare(seeQueue, "activeFocus", true);
    }
    function test_headerHeroAndFooterUseSeparateResponsiveRegions_data() {
        return [
            {
                tag: "wide-light",
                width: 1440,
                height: 900,
                dark: false
            },
            {
                tag: "wide-dark",
                width: 1440,
                height: 900,
                dark: true
            },
            {
                tag: "medium-light",
                width: 1024,
                height: 768,
                dark: false
            },
            {
                tag: "medium-dark",
                width: 1024,
                height: 768,
                dark: true
            },
            {
                tag: "minimum-light",
                width: 720,
                height: 520,
                dark: false
            },
            {
                tag: "minimum-dark",
                width: 720,
                height: 520,
                dark: true
            }
        ];
    }
    function test_headerHeroAndFooterUseSeparateResponsiveRegions(data) {
        loadQueue();
        mountShellBackends();
        shell.width = data.width;
        shell.height = data.height;
        presenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme);
        tryCompare(contract, "darkTheme", data.dark);
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        verify(waitForPolish(shell));
        const header = findChild(shell, "workspace-header");
        const footer = findChild(shell, "player-footer");
        const home = findChild(shell, "state-layer");
        verify(header && header.visible);
        compare(header.height, 60);
        verify(point(home).y >= header.height);
        verify(point(home).y + home.height <= footer.y + 1);
        // Player C: the track identity sits inside the player, beside the controls.
        const identity = findChild(shell, "player-identity");
        verify(identity && identity.visible);
        let identityOwner = identity.parent;
        while (identityOwner && identityOwner.objectName !== "transport-bar")
            identityOwner = identityOwner.parent;
        verify(identityOwner, "the identity belongs to the transport bar");
        assertControlInside(identity);
        verify(footer.height <= (data.width >= 1200 ? 130 : 184), "The footer must not remain a full-width enlarged compact player");
        compare(footer.y + footer.height, shell.height);
        for (const name of ["now", "player-queue", "preferences", "theme-toggle", "play-pause", "mute", "player-shuffle", "player-repeat"])
            assertControlInside(findChild(shell, name));
        // The compact window drops the volume bar and keeps the mute button.
        if (data.width > 900)
            assertControlInside(findChild(shell, "volume"));
        else
            verify(!findChild(shell, "volume").visible, "the compact player hides the volume bar");
        // The progress is the 24 px exception: the player's full-width top edge.
        const progress = findChild(shell, "progress");
        verify(progress && progress.visible);
        compare(progress.height, 24);
        compare(point(progress).x, point(footer).x);
        compare(point(progress).y, point(footer).y);
        compare(progress.width, footer.width);
        if (data.width === 720) {
            compare(findChild(shell, "side-navigation").width, 68);
            verify(home.contentHeight > home.height, "The small workspace must scroll instead of squeezing controls");
        }
        // The sidebar pieces the captures must show; the compact sidebar keeps the icons only.
        const compactSidebar = data.width <= contract.compactWidth;
        compare(findChild(findChild(shell, "library"), "navigation-count").visible, !compactSidebar);
        compare(findChild(findChild(shell, "playlists"), "navigation-count").visible, !compactSidebar);
        compare(findChild(findChild(shell, "embedded-browser"), "navigation-trailing-icon").visible, !compactSidebar);
        assertControlInside(findChild(shell, "profile-chip"));
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, data.width);
        compare(image.height, data.height);
        // The capture is evidence for visual review: saved only when RC_MUSIC_UI_ARTIFACT_DIR is set.
        const artifact = driver.artifactPath("aurora-redesign-" + data.tag + ".png");
        if (artifact.length > 0)
            image.save(artifact);
    }
    function test_homeKeepsFocusedActionVisibleWhenResized() {
        loadQueue();
        const action = findChild(shell, "open-audio");
        action.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(action, "activeFocus", true);
        shell.width = 720;
        shell.height = 520;
        tryCompare(shell.contentItem, "height", 520);
        verify(waitForPolish(shell));
        const home = findChild(shell, "state-layer");
        tryVerify(() => {
            const p = action.mapToItem(home, 0, 0);
            return p.y >= 0 && p.y + action.height <= home.height + 1;
        }, 5000, "Resizing must reveal the already focused action, without refocusing it");
        assertControlInside(action);
    }
    function test_homeHeaderOffersOpenAudio() {
        const header = findChild(shell, "home-header");
        verify(header && header.visible);
        compare(findChild(header, "page-eyebrow").text, "SEU ESPAÇO MUSICAL");
        compare(findChild(header, "page-title").text, "Bom ter sua música por perto.");
        compare(findChild(header, "page-description").text, "O que está tocando, sua fila e sua biblioteca.");
        const open = findChild(header, "open-audio");
        verify(open);
        compare(open.kind, AuroraButton.Primary);
        compare(open.iconName, "folder-open");
        compare(open.height, 40);
        verify(open.visible && open.enabled);
        loadQueue();
        verify(open.visible && open.enabled, "Abrir áudio stays available with a track playing");
    }
    function test_emptyHeroUsesTheEmptyStatePiece() {
        const empty = findChild(shell, "home-empty");
        verify(empty && empty.visible);
        compare(findChild(empty, "empty-title").text, "Abra um áudio para começar");
        compare(findChild(empty, "empty-hint").text, "ou arraste arquivos para esta janela");
        verify(!findChild(shell, "home-empty-primary").visible);
        verify(!findChild(shell, "home-empty-secondary").visible);
        const hero = findChild(shell, "home-hero");
        compare(hero.border.width, 0);
        compare(hero.radius, 16);
    }
    Component {
        id: floatingNoticeComponent
        AuroraFloatingNotice {
            contract: testCase.contract
            controlId: "shadow-control"
        }
    }
    // How many AuroraShadow items under the root are visible: the shadow hides itself in high contrast.
    function visibleShadows(root) {
        let count = 0;
        const stack = [root];
        while (stack.length > 0) {
            const item = stack.pop();
            if (item.objectName === "surface-shadow" && item.visible)
                ++count;
            for (const child of item.children)
                stack.push(child);
        }
        return count;
    }
    function test_homeHighContrast() {
        // The control: the same search sees the shadow of a real Aurora surface, and sees it leave in high contrast.
        const card = createTemporaryObject(floatingNoticeComponent, shell.contentItem);
        verify(card);
        compare(visibleShadows(card), 1, "the search finds the shadow of a floating notice");
        driver.setHighContrast(true, false);
        tryVerify(() => contract.highContrast);
        compare(visibleShadows(card), 0, "the search sees the notice shadow go away in high contrast");
        loadEightTracks(true);
        verify(waitForPolish(shell));
        const hero = findChild(shell, "home-hero");
        compare(hero.border.width, 2);
        verify(Qt.colorEqual(hero.border.color, contract.textPrimaryColor), "the hero outline is the system text color");
        compare(visibleShadows(hero), 0, "no shadow inside the hero");
        compare(visibleShadows(hero.parent), 0, "no shadow beside the hero");
        for (const id of ["track-details-playing", "home-lyrics"]) {
            const button = findChild(hero, id);
            verify(button && button.visible, id);
            compare(button.background.border.width, 2, id + " is outlined");
        }
        verify(Qt.colorEqual(findChild(hero, "hero-eyebrow").color, contract.textSecondaryColor));
        verify(Qt.colorEqual(findChild(hero, "hero-artist-album").color, contract.textSecondaryColor));
        verify(Qt.colorEqual(findChild(hero, "current-title").color, contract.textPrimaryColor));
        const shelf = findChild(shell, "home-queue-shelf");
        tryVerify(() => shelf.visible);
        verify(Qt.colorEqual(findChild(shelf, "shelf-title").color, contract.textPrimaryColor));
        verify(Qt.colorEqual(findChild(shelf, "shelf-subtitle").color, contract.textSecondaryColor));
        const list = findChild(shelf, "home-queue-list");
        tryCompare(list, "count", 8);
        const missing = findChild(shelfCard(list, 0), "shelf-card-subtitle");
        verify(Qt.colorEqual(missing.color, contract.warningColor));
        verify(Qt.colorEqual(findChild(shelfCard(list, 2), "shelf-card-subtitle").color, contract.textSecondaryColor));
        verify(Qt.colorEqual(findChild(shelfCard(list, 2), "shelf-card-title").color, contract.textPrimaryColor));
        // The error state: the same outline on the hero and on its tonal button.
        verify(presenter.clearQueue());
        driver.enqueueLocalSelection(["C:/Música/Arquivo movido.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalSourceUnavailable();
        tryCompare(presenter, "playbackState", PlayerPresenter.Error);
        verify(waitForPolish(shell));
        compare(hero.border.width, 2);
        const details = findChild(hero, "track-details-error");
        verify(details && details.visible);
        compare(details.background.border.width, 2);
        compare(findChild(hero, "error-icon-circle").border.width, 2);
        verify(Qt.colorEqual(findChild(findChild(hero, "error-icon-circle"), "empty-icon").color, contract.textPrimaryColor));
    }
    function test_playingHeroMatchesTheMockup() {
        loadQueue();
        verify(waitForPolish(shell));
        const cover = findChild(shell, "cover-track");
        compare(cover.width, 168);
        compare(cover.height, 168);
        const title = findChild(shell, "current-title");
        compare(title.font.family, contract.headingFontFamily);
        compare(title.font.pixelSize, 36);
        const artistAlbum = findChild(shell, "hero-artist-album");
        compare(artistAlbum.text, "");
        driver.publishCompleteLocalMetadata();
        tryCompare(artistAlbum, "text", "Artista · Álbum");
        driver.enqueueLocalSelection(["C:/Fixture/So artista.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "currentTitle", "So artista");
        compare(artistAlbum.text, "");
        driver.publishNamedLocalMetadata("So artista", "Artista", "");
        tryCompare(artistAlbum, "text", "Artista");
        const details = findChild(shell, "track-details-playing");
        compare(details.text, "Detalhes da faixa");
        // The lyrics button needs both lyrics and a current track.
        const lyricsButton = findChild(shell, "home-lyrics");
        compare(lyricsButton.text, "Letra");
        verify(!lyricsButton.enabled);
        mountShellBackends();
        shell.lyrics = captureLyrics;
        tryVerify(() => lyricsButton.enabled);
        const reader = findChild(shell, "lyrics-reader");
        mouseClick(lyricsButton);
        tryCompare(reader, "opened", true);
        keyClick(Qt.Key_Escape);
        tryCompare(reader, "opened", false);
        tryCompare(lyricsButton, "activeFocus", true);
        // A placeholder inside the tags stays text: the album keeps its own slot.
        driver.enqueueLocalSelection(["C:/Fixture/Marcadores.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "currentTitle", "Marcadores");
        driver.publishNamedLocalMetadata("Marcadores", "AC%2DC %1", "Álbum");
        tryCompare(artistAlbum, "text", "AC%2DC %1 · Álbum");
    }
    // The error's recovery actions use the hero's width: one centered line when they fit, and every
    // wrapped line centered on its own when they do not.
    function test_errorActionsLinesAreCentered_data() {
        return [
            {
                tag: "wide",
                width: 1440,
                height: 900,
                oneLine: true
            },
            {
                tag: "minimum",
                width: 720,
                height: 520,
                oneLine: false
            }
        ];
    }
    function test_errorActionsLinesAreCentered(data) {
        shell.width = data.width;
        shell.height = data.height;
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        driver.enqueueLocalSelection(["C:/Música/Arquivo movido.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalSourceUnavailable();
        tryCompare(presenter, "playbackState", PlayerPresenter.Error);
        tryVerify(() => presenter.canRetryCurrentOccurrence && presenter.canLocateCurrentOccurrence);
        verify(waitForPolish(shell));
        const state = findChild(shell, "error-state");
        const lines = {};
        for (const name of ["error-open-audio", "error-retry-occurrence", "error-locate-occurrence", "track-details-error"]) {
            const action = findChild(state, name);
            verify(action && action.visible, name);
            const p = action.mapToItem(state, 0, 0);
            const key = Math.round(p.y);
            if (!lines[key])
                lines[key] = {
                    left: p.x,
                    right: p.x + action.width
                };
            lines[key].left = Math.min(lines[key].left, p.x);
            lines[key].right = Math.max(lines[key].right, p.x + action.width);
        }
        const keys = Object.keys(lines);
        if (data.oneLine)
            compare(keys.length, 1, "the hero has room for every action in one line");
        for (const key of keys) {
            const line = lines[key];
            const middle = (line.left + line.right) / 2;
            verify(Math.abs(middle - state.width / 2) <= 1, "line at " + key + " is centered: " + middle + " vs " + state.width / 2);
        }
    }
    function test_compactHeroAtMinimumWindow() {
        mountShellBackends();
        shell.lyrics = fakeLyrics;
        loadQueue();
        shell.width = 720;
        shell.height = 520;
        tryCompare(shell.contentItem, "width", 720);
        tryCompare(shell.contentItem, "height", 520);
        verify(waitForPolish(shell));
        compare(findChild(shell, "cover-track").width, 96);
        compare(findChild(shell, "current-title").font.pixelSize, 24);
        const details = findChild(shell, "track-details-playing");
        compare(details.text, "Detalhes");
        compare(details.Accessible.name, "Detalhes da faixa");
        // The verse line no longer makes the hero compact: only the window width does.
        shell.width = 960;
        shell.height = 640;
        tryCompare(shell.contentItem, "width", 960);
        tryCompare(shell.contentItem, "height", 640);
        verify(waitForPolish(shell));
        tryVerify(() => findChild(shell, "lyrics-line").visible);
        compare(findChild(shell, "cover-track").width, 168);
        compare(findChild(shell, "current-title").font.pixelSize, 36);
    }
    function test_heroElidesLongMetadataAtMinimumWindow() {
        const longTitle = "T".repeat(200);
        const longArtist = "A".repeat(200);
        shell.width = 720;
        shell.height = 520;
        tryCompare(shell.contentItem, "height", 520);
        loadQueue();
        driver.publishNamedLocalMetadata(longTitle, longArtist, "");
        const title = findChild(shell, "current-title");
        tryCompare(title, "text", longTitle);
        verify(waitForPolish(shell));
        compare(title.elide, Text.ElideRight);
        compare(title.Accessible.name, longTitle);
        const hero = findChild(shell, "home-hero");
        for (const name of ["track-details-playing", "home-lyrics"]) {
            const button = findChild(shell, name);
            compare(button.height, 40);
            const inHero = button.mapToItem(hero, 0, 0);
            verify(inHero.x >= 0 && inHero.y >= 0 && inHero.x + button.width <= hero.width && inHero.y + button.height <= hero.height, name + " stays inside the hero");
            const inWindow = point(button);
            verify(inWindow.x + button.width <= shell.width && inWindow.y + button.height <= shell.height, name + " stays inside the window");
        }
    }
    function test_queueCardTabRevealsTheFocusedOccurrence() {
        driver.enqueueLocalSelection(["C:/Fixture/1.mp3", "C:/Fixture/2.mp3", "C:/Fixture/3.mp3", "C:/Fixture/4.mp3", "C:/Fixture/5.mp3", "C:/Fixture/6.mp3", "C:/Fixture/7.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 7);
        list.forceLayout();
        tryVerify(() => list.itemAtIndex(6) !== null);
        const audio = commands();
        list.itemAtIndex(0).forceActiveFocus(Qt.TabFocusReason);
        for (let index = 1; index < 7; ++index) {
            keyClick(Qt.Key_Tab);
            const card = list.itemAtIndex(index);
            tryCompare(card, "activeFocus", true);
            const p = card.mapToItem(list, 0, 0);
            verify(p.x >= -1 && p.x + card.width <= list.width + 1, "Tab must scroll the horizontal shelf to occurrence " + index);
        }
        compare(commands(), audio);
    }
    function test_virtualizedShelfUsesModelOrderForTabAndBacktab() {
        const sources = [];
        for (let index = 0; index < 24; ++index)
            sources.push("C:/Fixture/Virtual " + index + ".mp3");
        driver.enqueueLocalSelection(sources);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        shell.width = 720;
        shell.height = 520;
        tryCompare(shell.contentItem, "width", 720);
        verify(waitForPolish(shell));
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 24);
        list.cacheBuffer = 0;
        const ids = [];
        for (let index = 0; index < list.count; ++index) {
            list.positionViewAtIndex(index, ListView.Contain);
            list.forceLayout();
            tryVerify(() => list.itemAtIndex(index) !== null);
            ids.push(list.itemAtIndex(index).occurrenceId);
        }
        list.positionViewAtIndex(0, ListView.Beginning);
        list.forceLayout();
        tryVerify(() => list.itemAtIndex(0) !== null);
        list.itemAtIndex(0).forceActiveFocus(Qt.TabFocusReason);
        const audio = commands();
        function verifyFocused(index) {
            tryCompare(list, "currentIndex", index);
            tryVerify(() => list.currentItem !== null && list.currentItem.activeFocus);
            compare(list.currentItem.occurrenceId, ids[index]);
            const p = list.currentItem.mapToItem(list, 0, 0);
            verify(p.x >= -1 && p.x + list.currentItem.width <= list.width + 1);
        }
        for (let index = 0; index < ids.length; ++index) {
            verifyFocused(index);
            keyClick(Qt.Key_Tab);
        }
        verify(!shell.isInside(shell.activeFocusItem, list), "Tab must exit at the model's last occurrence");
        keyClick(Qt.Key_Backtab);
        for (let index = ids.length - 1; index >= 0; --index) {
            verifyFocused(index);
            keyClick(Qt.Key_Backtab);
        }
        tryCompare(findChild(shell, "home-see-queue"), "activeFocus", true);
        list.positionViewAtIndex(10, ListView.Contain);
        list.forceLayout();
        tryVerify(() => list.itemAtIndex(10) !== null);
        list.itemAtIndex(10).forceActiveFocus(Qt.TabFocusReason);
        const focusedId = ids[10];
        const movedId = ids[19];
        verify(presenter.moveQueueOccurrence(movedId, 5));
        ids.splice(19, 1);
        ids.splice(5, 0, movedId);
        tryVerify(() => list.currentItem !== null && list.currentItem.occurrenceId === focusedId);
        keyClick(Qt.Key_Tab);
        verifyFocused(ids.indexOf(focusedId) + 1);
        const nextId = list.currentItem.occurrenceId;
        verify(presenter.removeQueueOccurrence(ids[2]));
        ids.splice(2, 1);
        tryVerify(() => list.currentItem !== null && list.currentItem.occurrenceId === nextId);
        keyClick(Qt.Key_Backtab);
        verifyFocused(ids.indexOf(focusedId));
        compare(commands(), audio, "Focus, reorder and removal of other occurrences must not play audio");
    }
    function test_verseLineSitsAboveThePlayer_data() {
        return [
            {
                tag: "wide",
                width: 1440,
                height: 900,
                lineHeight: 48
            },
            {
                tag: "compact",
                width: 720,
                height: 520,
                lineHeight: 40
            }
        ];
    }
    function test_verseLineSitsAboveThePlayer(data) {
        loadQueue();
        mountShellBackends();
        shell.lyrics = fakeLyrics;
        shell.width = data.width;
        shell.height = data.height;
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        verify(waitForPolish(shell));
        const line = findChild(shell, "lyrics-line");
        const footer = findChild(shell, "player-footer");
        tryVerify(() => line.visible);
        compare(line.height, data.lineHeight);
        compare(Math.round(point(footer).y - (point(line).y + line.height)), 12);
        // The page and the line do not overlap.
        const layer = findChild(shell, "state-layer");
        verify(point(layer).y + layer.height <= point(line).y + 1);
    }
    // Synchronized lyrics without a current track: the panel is hidden, so no verse line is there to supply the
    // 12 px below the page, and the page keeps its own 30 px margin above the player.
    function test_pageKeepsItsBottomMarginWithoutAShownVerseLine() {
        mountShellBackends();
        shell.lyrics = fakeLyrics;
        verify(waitForPolish(shell));
        const panel = findChild(shell, "lyrics-panel");
        verify(panel.lineVisible, "the lyrics say a line would be shown");
        verify(!panel.visible, "but there is no current track, so the panel is hidden");
        const layer = findChild(shell, "state-layer");
        const footer = findChild(shell, "player-footer");
        compare(Math.round(footer.y - (point(layer).y + layer.height)), 30);
        // With a track the line is shown and the page gives its margin to the line.
        loadQueue();
        tryVerify(() => panel.visible);
        verify(waitForPolish(shell));
        const line = findChild(shell, "lyrics-line");
        tryVerify(() => line.visible);
        compare(Math.round(footer.y - (point(line).y + line.height)), 12);
    }
    // Plain-text lyrics show no verse line: the panel is visible with no height, and the layout spacing must not
    // add a gap, so the page ends exactly 30 px above the player.
    function test_hiddenVerseLineAddsNoGap() {
        mountShellBackends();
        captureLyrics.hasSyncedLyrics = false;
        captureLyrics.plainText = "Letra em texto simples";
        shell.lyrics = captureLyrics;
        loadQueue();
        const panel = findChild(shell, "lyrics-panel");
        tryVerify(() => panel.visible);
        verify(waitForPolish(shell));
        compare(panel.implicitHeight, 0);
        const layer = findChild(shell, "state-layer");
        const footer = findChild(shell, "player-footer");
        compare(Math.round(footer.y - (point(layer).y + layer.height)), 30);
    }
    // Captures of the plan 3 scenes: the verse line, both drawers, the empty queue and the clear confirmation.
    // They are evidence for visual review and are saved only when RC_MUSIC_UI_ARTIFACT_DIR is set.
    readonly property var captureVerses: ["A maré trouxe o vidro de volta", "E a areia guardou o teu nome", "Eu contei as ondas até a hora", "Em que o céu se acende e some", "Maré de vidro, leva devagar", "O que eu não soube te dizer", "Se a luz voltar pelo mar", "Eu ainda vou estar aqui pra ver", "A cidade dorme na janela", "E o rádio insiste na canção"]
    // Every track gets its duration (2:41 to 4:12) by being played once, so the queue knows its total. With
    // missingFirst the first file is then gone: the player moves on to the second and the first row shows the status.
    function loadEightTracks(missingFirst) {
        const names = ["Maré de Vidro", "Luz de Inverno", "Cais", "Papel de Seda", "Arquivo movido", "Estação Norte", "Janela", "Rádio Distante"];
        const durations = [217000, 192000, 161000, 205000, 252000, 233000, 178000, 199000];
        driver.enqueueLocalSelection(names.map(name => "C:/Música/" + name + ".mp3"));
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", names.length);
        const ids = [];
        for (let index = 0; index < names.length; ++index) {
            list.positionViewAtIndex(index, ListView.Contain);
            list.forceLayout();
            tryVerify(() => list.itemAtIndex(index) !== null);
            ids.push(list.itemAtIndex(index).occurrenceId);
        }
        function playOnce(index, position) {
            if (index > 0 || presenter.currentOccurrenceId !== ids[0])
                verify(presenter.playQueueOccurrence(ids[index]));
            tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
            driver.publishLocalPlaying();
            driver.publishLocalPosition(position, durations[index]);
            tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
            // The queue row learns its length from the track's metadata.
            driver.publishNamedLocalMetadata(names[index], "", "", durations[index]);
            tryVerify(() => driver.localMetadataPollsPending() === 0);
        }
        for (let index = 0; index < names.length; ++index)
            playOnce(index, 0);
        // Back to the scene's track: the first one, or the second after the first fails to load.
        verify(presenter.playQueueOccurrence(ids[0]));
        tryCompare(presenter, "currentOccurrenceId", ids[0]);
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        if (missingFirst) {
            driver.publishLocalSourceUnavailable();
            tryVerify(() => presenter.currentOccurrenceId !== ids[0]);
            tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
            driver.publishLocalPlaying();
            driver.publishLocalPosition(41000, durations[1]);
        } else {
            driver.publishLocalPlaying();
            driver.publishLocalPosition(41000, durations[0]);
        }
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
    }
    // The loop above leaves the shelf scrolled to its end. The captures show it from the first card.
    function showQueueShelfStart() {
        const list = findChild(shell, "home-queue-list");
        list.positionViewAtIndex(0, ListView.Beginning);
        list.forceLayout();
        tryVerify(() => list.itemAtIndex(0) !== null);
    }
    function saveCapture(scene, data) {
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, data.width);
        compare(image.height, data.height);
        const artifact = driver.artifactPath("aurora-gavetas-" + scene + "-" + data.width + "-" + (data.dark ? "dark" : "light") + ".png");
        if (artifact.length > 0)
            image.save(artifact);
    }
    function test_drawerCaptures_data() {
        const rows = [];
        for (const scene of ["verse-line", "lyrics-drawer", "lyrics-empty", "queue", "queue-empty", "queue-clear"]) {
            for (const size of [[1440, 900], [720, 520]]) {
                for (const dark of [false, true]) {
                    rows.push({
                        tag: scene + "-" + size[0] + "-" + (dark ? "dark" : "light"),
                        scene: scene,
                        width: size[0],
                        height: size[1],
                        dark: dark
                    });
                }
            }
        }
        return rows;
    }
    function test_drawerCaptures(data) {
        const lyricsScene = data.scene.startsWith("lyrics") || data.scene === "verse-line";
        if (lyricsScene) {
            const empty = data.scene === "lyrics-empty";
            captureLyrics.hasSyncedLyrics = !empty;
            captureLyrics.readerVerses = empty ? [] : testCase.captureVerses.map((text, index) => ({
                        text: text,
                        timeMs: index * 20000
                    }));
            captureLyrics.activeReaderVerse = empty ? -1 : 4;
            captureLyrics.title = "Maré de Vidro";
            captureLyrics.statusText = empty ? "" : "Letra sincronizada";
        }
        mountShellBackends();
        if (lyricsScene)
            shell.lyrics = captureLyrics;
        shell.width = data.width;
        shell.height = data.height;
        presenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme);
        tryCompare(contract, "darkTheme", data.dark);
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        loadEightTracks(data.scene === "queue");
        // The empty lyrics drawer names the track the player has, not a fixed title.
        if (data.scene === "lyrics-empty")
            captureLyrics.title = presenter.currentTitle;
        showQueueShelfStart();
        verify(waitForPolish(shell));
        const audio = commands();
        if (data.scene === "verse-line") {
            tryVerify(() => findChild(shell, "lyrics-line").visible);
            // Opening the audio left the focus on the page's lower action, and the home keeps a focused action
            // visible by scrolling (the shorter page above the verse line makes that a few pixels). The capture
            // shows the page from its top, with the focus on the header.
            findChild(shell, "theme-toggle").forceActiveFocus(Qt.TabFocusReason);
            const layer = findChild(shell, "state-layer");
            layer.contentY = 0;
            tryCompare(layer, "contentY", 0);
        } else if (lyricsScene) {
            const button = findChild(shell, "player-lyrics");
            tryVerify(() => button.enabled);
            mouseClick(button);
            tryCompare(findChild(shell, "lyrics-reader"), "opened", true);
            tryVerify(() => findChild(shell, "lyrics-drawer").visible);
            if (data.scene === "lyrics-empty")
                tryVerify(() => findChild(shell, "lyrics-drawer-empty").visible);
        } else {
            shell.setQueueOpen(true);
            const drawer = findChild(shell, "queue-panel");
            tryVerify(() => drawer.visible);
            const list = findChild(drawer, "queue-list");
            tryVerify(() => list.itemAtIndex(0) !== null);
            if (data.scene === "queue") {
                tryVerify(() => findChild(list.itemAtIndex(0), "queue-row-status").visible);
            } else if (data.scene === "queue-empty") {
                verify(presenter.clearQueue());
                tryVerify(() => findChild(drawer, "queue-empty").visible);
            } else if (data.scene === "queue-clear") {
                const clear = findChild(drawer, "queue-clear");
                tryVerify(() => clear.visible && clear.enabled);
                clear.Accessible.pressAction();
                tryVerify(() => findChild(shell, "queue-clear-confirmation").visible);
            }
        }
        wait(300);
        verify(waitForPolish(shell));
        saveCapture(data.scene, data);
        compare(commands().slice(2), audio.slice(2), "the captures never start or stop the audio");
    }
    // Captures of the home (slice 4): empty, playing, playing with the verse line, and the missing-file error.
    // They are evidence for visual review and are saved only when RC_MUSIC_UI_ARTIFACT_DIR is set.
    function test_homeCaptures_data() {
        const rows = [];
        for (const scene of ["home-empty", "home-playing", "home-playing-lyrics", "home-error"]) {
            for (const size of [[1440, 900], [720, 520]]) {
                for (const dark of [false, true]) {
                    rows.push({
                        tag: scene + "-" + size[0] + "-" + (dark ? "dark" : "light"),
                        scene: scene,
                        width: size[0],
                        height: size[1],
                        dark: dark
                    });
                }
            }
        }
        return rows;
    }
    function test_homeCaptures(data) {
        const recent = [["Maré de Vidro", "Lia Campos"], ["Luz de Inverno", "Coral do Sul"], ["Cais", "Rui Amaral"], ["Papel de Seda", "Lia Campos"], ["Estação Norte", "Orquestra de Câmara"], ["Janela", "Dani Ferraz"], ["Rádio Distante", "Coral do Sul"], ["Areia", "Mar Aberto"], ["Farol", "Rui Amaral"], ["Fio de Prata", "Dani Ferraz"], ["Ventania", "Mar Aberto"], ["Última Estação", "Lia Campos"]];
        recent.forEach((row, index) => fakeRecent.append({
                recordId: String(300 - index),
                title: row[0],
                artist: row[1],
                available: true
            }));
        mountShellBackends();
        shell.width = data.width;
        shell.height = data.height;
        presenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme);
        tryCompare(contract, "darkTheme", data.dark);
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        driver.setLocalQueueArtworkBase("image://queueart/");
        if (data.scene === "home-playing" || data.scene === "home-playing-lyrics") {
            loadEightTracks(true);
            showQueueShelfStart();
            if (data.scene === "home-playing-lyrics") {
                shell.lyrics = captureLyrics;
                captureLyrics.title = presenter.currentTitle;
                tryVerify(() => findChild(shell, "home-lyrics").visible);
            }
        } else if (data.scene === "home-error") {
            driver.enqueueLocalSelection(["C:/Música/Arquivo movido.mp3"]);
            findChild(shell, "open-audio").Accessible.pressAction();
            tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
            driver.publishLocalSourceUnavailable();
            tryCompare(presenter, "playbackState", PlayerPresenter.Error);
            tryVerify(() => presenter.canLocateCurrentOccurrence);
        } else {
            tryVerify(() => findChild(shell, "home-empty").visible);
            tryVerify(() => findChild(shell, "home-library-shelf").visible);
        }
        verify(waitForPolish(shell));
        const audio = commands();
        findChild(shell, "theme-toggle").forceActiveFocus(Qt.TabFocusReason);
        const layer = findChild(shell, "state-layer");
        layer.contentY = 0;
        tryCompare(layer, "contentY", 0);
        wait(300);
        verify(waitForPolish(shell));
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, data.width);
        compare(image.height, data.height);
        const artifact = driver.artifactPath("aurora-inicio-" + data.scene + "-" + data.width + "-" + (data.dark ? "dark" : "light") + ".png");
        if (artifact.length > 0)
            image.save(artifact);
        compare(commands(), audio, "the captures never start or stop the audio");
    }
    // Captures of the track menus (slice 6): the queue drawer with an unavailable row, the home queue shelf, the home
    // library shelf with its playlists submenu, and the new playlist dialog. They are evidence for visual review and
    // are saved only when RC_MUSIC_UI_ARTIFACT_DIR is set.
    function test_menuCaptures_data() {
        const rows = [];
        for (const scene of ["queue-menu", "home-queue-menu", "home-library-menu", "new-playlist"]) {
            for (const size of [[1440, 900], [720, 520]]) {
                for (const dark of [false, true]) {
                    rows.push({
                        tag: scene + "-" + size[0] + "-" + (dark ? "dark" : "light"),
                        scene: scene,
                        width: size[0],
                        height: size[1],
                        dark: dark
                    });
                }
            }
        }
        return rows;
    }
    // Scrolls the home so the card sits near the top of the page, where its menu has room below or above.
    function showCardForCapture(card) {
        const layer = findChild(shell, "state-layer");
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        verify(waitForPolish(shell));
        const top = card.mapToItem(layer.contentItem, 0, 0).y;
        layer.contentY = Math.max(0, Math.min(top - 130, layer.contentHeight - layer.height));
        verify(waitForPolish(shell));
    }
    function test_menuCaptures(data) {
        fillRecent(12);
        fakeLibrary.canLocate = true;
        mountShellBackends();
        shell.width = data.width;
        shell.height = data.height;
        presenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme);
        tryCompare(contract, "darkTheme", data.dark);
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        driver.setLocalQueueArtworkBase("image://queueart/");
        loadEightTracks(true);
        showQueueShelfStart();
        verify(waitForPolish(shell));
        const audio = commands();
        let menu = null;
        if (data.scene === "queue-menu") {
            shell.setQueueOpen(true);
            const drawer = findChild(shell, "queue-panel");
            tryVerify(() => drawer.visible);
            const list = findChild(drawer, "queue-list");
            tryVerify(() => list.itemAtIndex(0) !== null);
            list.currentIndex = 0;
            list.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(list, "activeFocus", true);
            keyClick(Qt.Key_Menu);
            menu = findChild(shell, "queue-row-menu");
            verify(menu);
            tryCompare(menu, "opened", true);
        } else if (data.scene === "home-queue-menu") {
            const card = shelfCard(findChild(shell, "home-queue-list"), 1);
            showCardForCapture(card);
            menu = openHomeQueueMenuByKey(card);
        } else {
            const list = findChild(shell, "home-library-list");
            tryCompare(list, "count", 12);
            const card = shelfCard(list, 1);
            showCardForCapture(card);
            mouseMove(card, 40, 90);
            tryCompare(card, "hovered", true);
            menu = openHomeLibraryMenuByKey(card);
            const submenu = openHomePlaylistSubmenu(menu);
            verify(submenu);
            if (data.scene === "new-playlist") {
                mouseClick(findChild(shell, "home-library-playlist-new"));
                const dialog = findChild(shell, "home-library-new-playlist");
                tryCompare(dialog, "opened", true);
                tryCompare(findChild(shell, "home-library-new-playlist-name"), "activeFocus", true);
                // The key events carry only ASCII, so the name is inserted whole.
                findChild(shell, "home-library-new-playlist-name").insert(0, "Favoritas de verão");
            }
        }
        wait(300);
        verify(waitForPolish(shell));
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, data.width);
        compare(image.height, data.height);
        const artifact = driver.artifactPath("aurora-menus-" + data.scene + "-" + data.width + "-" + (data.dark ? "dark" : "light") + ".png");
        if (artifact.length > 0)
            image.save(artifact);
        compare(commands(), audio, "the captures never start or stop the audio");
    }
    // Clearing the queue with the shelf scrolled back to its first card made the ListView warn "DelegateModel::cancel:
    // index out range" (a fatal warning in the suite) about half of the time: the cards beyond the view were still
    // being built asynchronously, by the cache buffer, when the rows went away. The shelves build only what shows.
    function test_shelvesBuildOnlyTheVisibleCards() {
        mountShellBackends();
        for (const name of ["home-queue-list", "home-library-list"])
            compare(findChild(shell, name).cacheBuffer, 0, name);
    }
    function test_clearingAScrolledQueueShelfDoesNotWarn() {
        mountShellBackends();
        shell.width = 720;
        shell.height = 520;
        tryCompare(shell.contentItem, "width", 720);
        for (let round = 0; round < 4; ++round) {
            loadEightTracks(false);
            showQueueShelfStart();
            verify(waitForPolish(shell));
            shell.setQueueOpen(true);
            const drawer = findChild(shell, "queue-panel");
            tryVerify(() => drawer.visible);
            tryVerify(() => findChild(drawer, "queue-list").itemAtIndex(0) !== null);
            verify(presenter.clearQueue());
            tryVerify(() => findChild(drawer, "queue-empty").visible);
            wait(300);
            shell.setQueueOpen(false);
            tryVerify(() => !drawer.visible);
        }
    }
    function test_emptyHomeDoesNotInventACollection() {
        const list = findChild(shell, "home-queue-list");
        verify(list);
        compare(list.count, 0);
        verify(findChild(shell, "home-empty").visible);
        verify(!findChild(shell, "home-queue-shelf").visible);
        assertControlInside(findChild(shell, "open-audio"));
        compare(findChild(shell, "library-results"), null);
        compare(commands(), [0, 0, 0, 0, 0]);
    }
}
