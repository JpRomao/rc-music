import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0
import "QuickTestSupport.js" as Support

// The edges of the Aurora shell (slice 14): every page at the minimum window, in the light, dark and high contrast
// themes. ctest also runs this file with QT_SCALE_FACTOR=2 (rc_music.ui.quick-scale2.tst_aurora_edge_cases).
TestCase {
    id: testCase
    name: "AuroraEdgeCases"
    when: windowShown
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    readonly property PlayerPresenter presenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property ShellUiContract contract: testProductUiContract // qmllint disable unqualified
    readonly property string longTitle: "Uma faixa de título muito comprido que não cabe na linha da janela mínima"
    property var shell

    // The library: a handful of records with long names, one of them gone.
    ListModel {
        id: libraryRecords
    }
    ListModel {
        id: libraryRecent
    }
    QtObject {
        id: fakeLibrary
        property bool ready: true
        property bool busy: false
        property int count: 0
        property int visibleCount: 0
        property bool hasPendingChange: false
        property bool canRetrySave: false
        property string statusText: "Sua biblioteca está pronta."
        property bool statusProblem: false
        property string filterText: ""
        property string playingRecordId: ""
        property var model: libraryRecords
        property var recentModel: libraryRecent
        property bool canLocate: true
        property string artworkBase: ""
        property var downloadJobs: []
        function enqueue(id) {
            return true;
        }
        function playNow(id) {
            return true;
        }
        function remove(id) {
            return true;
        }
        function locate(id) {
            return true;
        }
        function cancelLocate() {
        }
        function addToPlaylist(id, playlist) {
            return true;
        }
        function retryLoad() {
            return true;
        }
        function retrySave() {
            return true;
        }
    }

    // The online search with two results already found.
    QtObject {
        id: fakeSearch
        property bool available: true
        property bool busy: false
        property bool requesting: false
        property bool searched: true
        property string query: ""
        property string statusText: ""
        property bool linksMode: false
        property bool canDownloadAll: false
        property var linkIssues: []
        property var results: [
            {
                videoId: "aB0-_Cd1EF2",
                title: testCase.longTitle,
                channel: "Lia Campos",
                durationText: "3:37",
                requested: false,
                hasLyricsPage: true
            },
            {
                videoId: "Zz9_-Yy8Xx7",
                title: "Já pedida",
                channel: "Rui Alves",
                durationText: "4:01",
                requested: true,
                hasLyricsPage: false
            }
        ]
        function search(text) {
            return true;
        }
        function cancel() {
        }
        function download(id) {
            return true;
        }
        function openPreview(id) {
            return true;
        }
        function lookupLinks(text) {
            return true;
        }
        function downloadAll() {
            return true;
        }
    }

    // Two playlists, the first open with a long name.
    QtObject {
        id: fakePlaylists
        property bool ready: true
        property bool busy: false
        property bool interactionAllowed: true
        property bool hasPendingChange: false
        property bool canRetrySave: false
        property bool canAddFiles: true
        property bool canReplaceFile: true
        property string statusText: ""
        property string selectedPlaylistId: "1"
        property var playlists: [
            {
                id: "1",
                name: testCase.longTitle,
                count: 3,
                visibleToRoom: true,
                coverPaths: []
            },
            {
                id: "2",
                name: "Estrada",
                count: 12,
                visibleToRoom: false,
                coverPaths: []
            }
        ]
        property var entries: [
            {
                id: "11",
                title: "Primeira.mp3",
                path: "C:/Edge/Primeira.mp3"
            },
            {
                id: "12",
                title: testCase.longTitle + ".mp3",
                path: "C:/Edge/Longa.mp3"
            },
            {
                id: "13",
                title: "Terceira.mp3",
                path: "C:/Edge/Terceira.mp3"
            }
        ]
        function selectPlaylist(id) {
            selectedPlaylistId = id;
            return true;
        }
        function createPlaylist(name) {
            return true;
        }
        function renamePlaylist(id, name) {
            return true;
        }
        function deletePlaylist(id) {
            return false;
        }
        function setPlaylistVisibleToRoom(id, visible) {
            return true;
        }
        function saveQueueAsPlaylist(name) {
            return true;
        }
        function addQueueToPlaylist(id) {
            return true;
        }
        function requestAddFiles(id) {
            return true;
        }
        function requestReplaceFile(id, entry) {
            return true;
        }
        function removeEntry(id, entry) {
            return true;
        }
        function moveEntry(id, entry, destination) {
            return true;
        }
        function enqueuePlaylist(id) {
            return true;
        }
        function playPlaylistNow(id) {
            return true;
        }
        function playEntryNow(id, entry) {
            return true;
        }
        function enqueueEntry(id, entry) {
            return true;
        }
        function retrySave() {
            return true;
        }
        function discardPending() {
            return true;
        }
        function discardUnsavedChange() {
            return true;
        }
        function retryLoad() {
            return true;
        }
    }

    // Activity: a finished download with a long title and a failed one.
    ListModel {
        id: activityJobs
        function cancel(jobId) {
            return true;
        }
        function retryImport(jobId) {
            return true;
        }
    }
    QtObject {
        id: fakeDownloads
        property var jobsModel: activityJobs
        property string statusText: "Downloads disponíveis"
        property string warningText: ""
        property string historyCapacityText: ""
        property string downloadDirectoryText: "C:/Músicas/Uma pasta de downloads com um nome comprido o bastante para ser cortado"
        property bool downloadDirectoryPending: false
        property string downloadDirectoryStatus: ""
        property bool downloadDirectoryProblem: false
        property bool canArchiveSettled: false
        property bool canCloseAfterFinalSaveFailure: false
        property bool canRetryAdmission: false
        property bool canRetryArchive: false
        property bool canRetryFinalSave: false
        property bool canRetryStartup: false
        property bool canRenewNamespace: false
        property string archiveConsentToken: ""
        property string importConsentJobId: ""
        property string importConsentToken: ""
        property string discardConsentJobId: ""
        property string discardConsentToken: ""
        property bool discardConsentWithoutFiles: false
        property var lyrics: null
        function openDownloadDirectory() {
            return true;
        }
    }

    // The listening room outside a room: it offers to create one and to join one.
    QtObject {
        id: fakeRoom
        property bool available: true
        property int role: 0
        property string state: "idle"
        property bool busy: false
        property string inviteLink: ""
        property ListModel members: ListModel {}
        property ListModel pendingRequests: ListModel {}
        property ListModel queue: ListModel {}
        property ListModel roles: ListModel {}
        property ListModel knownPeople: ListModel {}
        property int initialRoleId: 1
        readonly property int permissionCount: 7
        readonly property int offeredPermissionCount: 6
        property int permissions: 0
        property bool canSkip: false
        property bool canPause: false
        property bool canEditQueue: false
        property ListModel catalog: ListModel {}
        property bool canAddFromRoom: false
        property bool canAddPlaylist: false
        property bool canUploadOwnTracks: false
        property bool uploading: false
        property bool roomPlaying: false
        property bool roomHasCurrent: false
        property bool rosterUnsaved: false
        readonly property int memberCount: members.count
        property string hostNickname: ""
        property int maxListeners: 5
        property bool untilRevoked: false
        property string errorText: ""
        property bool privacyNoticeRequired: false
        readonly property int minimumListeners: 1
        readonly property int maximumListeners: 10
        readonly property int defaultListeners: 5
        function openRoom(listeners, revocable) {
            return false;
        }
        function closeRoom() {
        }
        function revoke() {
        }
        function copyLink() {
            return true;
        }
        function approve(fingerprint) {
            return true;
        }
        function reject(fingerprint) {
            return true;
        }
        function join(link) {
            return true;
        }
        function leave() {
        }
        function acknowledgePrivacyNotice() {
        }
        function dismissError() {
        }
        function roomAddItem(entryId) {
            return true;
        }
        function roomAddPlaylist(playlistId) {
            return true;
        }
        function roomUploadOwnTrack() {
            return true;
        }
        function assignRole(fingerprint, roleId) {
            return true;
        }
        function setOverride(fingerprint, permission, value) {
            return true;
        }
        function person(fingerprint) {
            return {
                known: true,
                roleId: 1,
                blocked: false,
                overrides: [-1, -1, -1, -1, -1, -1, -1]
            };
        }
        function kick(fingerprint) {
            return true;
        }
        function block(fingerprint) {
            return true;
        }
        function unblock(fingerprint) {
            return true;
        }
    }

    // A profile already set up, so no first-run dialog covers the pages.
    QtObject {
        id: fakeProfile
        property bool needsSetup: false
        property bool available: true
        property string nickname: "Lia"
        property int avatarIndex: 7
        readonly property int avatarCount: 20
        readonly property url avatarSource: avatarIndex >= 0 ? "qrc:/rc_music/avatars/avatar-" + String(avatarIndex + 1).padStart(2, "0") + ".svg" : ""
        function acceptsNickname(text) {
            return text.length > 0 && text.length <= 32;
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

    // A lyrics source with ten synced verses, for the lyrics drawer of the final captures.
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
        property var readerVerses: ["A maré trouxe o vidro de volta", "E a areia guardou o teu nome", "Eu contei as ondas até a hora", "Em que o céu se acende e some", "Maré de vidro, leva devagar", "O que eu não soube te dizer", "Se a luz voltar pelo mar", "Eu ainda vou estar aqui pra ver", "A cidade dorme na janela", "E o rádio insiste na canção"].map((text, index) => ({
                    text: text,
                    timeMs: index * 20000
                }))
        property int activeReaderVerse: 4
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

    Component {
        id: shellComponent
        Main {
            uiContract: testCase.contract
            presenter: testCase.presenter
            library: fakeLibrary
            onlineSearch: fakeSearch
            playlists: fakePlaylists
            downloads: fakeDownloads
            room: fakeRoom
            profile: fakeProfile
        }
    }

    function fillLibrary() {
        libraryRecords.clear();
        for (let index = 0; index < 8; ++index) {
            libraryRecords.append({
                recordId: String(index + 1),
                title: index === 0 ? longTitle : "Faixa " + (index + 1),
                artist: index === 0 ? "Um artista de nome bastante comprido para a coluna" : "Lia Campos",
                album: "Depois da Chuva",
                durationText: "3:3" + index,
                available: index !== 2,
                fileName: "faixa" + index + ".mp3"
            });
        }
        fakeLibrary.count = libraryRecords.count;
        fakeLibrary.visibleCount = libraryRecords.count;
    }
    function fillActivity() {
        activityJobs.clear();
        const rows = [["1", "completed", "Concluído", ""], ["2", "failed", "Falhou", "O YouTube recusou o pedido."]];
        for (const row of rows) {
            activityJobs.append({
                "jobId": row[0],
                "title": row[0] === "1" ? longTitle : "Áudio " + row[0],
                "state": row[1],
                "statusText": row[2],
                "completedUnits": 0,
                "totalUnits": 0,
                "indeterminate": false,
                "progressRatio": 0,
                "errorText": row[3],
                "canCancel": false,
                "canRetryImport": false,
                "canRetryDownload": false,
                "retryDownloadReason": "",
                "canReviewFiles": false,
                "canDiscardPartials": false,
                "recoveryWithoutFiles": false,
                "canValidateMedia": false,
                "canImportRecovered": false,
                "canReleaseValidation": false,
                "canRemove": false,
                "canEditSong": false,
                "reviewText": "",
                "reviewBusy": false,
                "validationText": "",
                "validationBusy": false
            });
        }
    }

    function init() {
        driver.resetLocalScenario();
        driver.setHighContrast(false, false);
        presenter.setThemePreference(PlayerPresenter.LightTheme);
        fillLibrary();
        fillActivity();
        fakePlaylists.selectedPlaylistId = "1";
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        shell.requestActivate();
        tryCompare(shell, "active", true);
        tryCompare(shell.contentItem, "width", 720);
        tryCompare(shell.contentItem, "height", 520);
    }
    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        resetRoom();
        presenter.cancelWindowNotice();
        driver.setTrayAvailable(false);
        driver.resetLocalScenario();
        driver.setHighContrast(false, false);
        presenter.setThemePreference(PlayerPresenter.SystemTheme);
    }

    readonly property var pages: [
        {
            page: "home",
            open: "",
            panel: "state-layer"
        },
        {
            page: "library",
            open: "openLibrary",
            panel: "library-panel"
        },
        {
            page: "search",
            open: "openSearch",
            panel: "search-panel"
        },
        {
            page: "playlists",
            open: "openPlaylists",
            panel: "playlists-panel"
        },
        {
            page: "activity",
            open: "openDownloads",
            panel: "downloads-panel"
        },
        {
            page: "room",
            open: "openRoomPage",
            panel: "room-panel"
        },
        {
            page: "settings",
            open: "openPreferences",
            panel: "preferences-panel"
        },
        {
            page: "profile",
            open: "openProfile",
            panel: "preferences-panel"
        }
    ]
    function rows(themes) {
        const found = [];
        for (const theme of themes) {
            for (const entry of pages) {
                found.push({
                    tag: entry.page + "-" + theme,
                    page: entry.page,
                    open: entry.open,
                    panel: entry.panel,
                    theme: theme
                });
            }
        }
        return found;
    }

    // Puts the shell in the theme of the row, with a track playing, on the page of the row.
    function showPage(data) {
        if (data.theme === "high-contrast") {
            driver.setHighContrast(true, false);
            tryVerify(() => contract.highContrast);
        } else {
            presenter.setThemePreference(data.theme === "dark" ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme);
            tryCompare(contract, "darkTheme", data.theme === "dark");
            verify(!contract.highContrast);
        }
        driver.enqueueLocalSelection(["C:/Edge/" + longTitle + ".mp3", "C:/Edge/Segunda.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        driver.publishLocalPosition(41000, 180000);
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        if (data.open.length > 0)
            shell[data.open]();
        const panel = findChild(shell, data.panel);
        verify(panel, data.panel);
        if (data.open.length > 0)
            tryCompare(panel, "opened", true);
        tryVerify(() => panel.visible && panel.height > 0);
        verify(waitForPolish(shell));
        Support.capturesSettled(testCase, shell.contentItem);
        return panel;
    }

    function isFlickable(item) {
        return item.flickableDirection !== undefined && item.contentY !== undefined;
    }
    function isText(item) {
        return item.truncated !== undefined && item.lineCount !== undefined && item.elide !== undefined;
    }
    function shown(item) {
        return item.visible && item.opacity > 0;
    }
    // Calls visit on every shown item under root, in tree order. A Flickable that scrolls sideways keeps its content
    // to itself: what it moves past the edge is meant to be scrolled to.
    function walk(item, visit, insideSideScroller) {
        if (!shown(item))
            return;
        visit(item, insideSideScroller);
        const sideways = isFlickable(item) && item.contentWidth > item.width + 1;
        const items = item.children || [];
        for (let index = 0; index < items.length; ++index)
            walk(items[index], visit, insideSideScroller || sideways);
    }
    function rectOf(item) {
        const point = item.mapToItem(shell.contentItem, 0, 0);
        return {
            x: point.x,
            y: point.y,
            right: point.x + item.width,
            bottom: point.y + item.height
        };
    }
    function describe(item) {
        let name = String(item.objectName);
        for (let node = item.parent; node && name.indexOf("/") < 0 && node !== shell.contentItem; node = node.parent) {
            if (String(node.objectName).length > 0)
                name = node.objectName + "/" + name;
        }
        return name.length > 0 ? name : String(item);
    }
    function isInside(item, ancestor) {
        for (let node = item; node; node = node.parent) {
            if (node === ancestor)
                return true;
        }
        return false;
    }

    function test_minimumWindowKeepsEssentialsInside_data() {
        return rows(["light", "dark", "high-contrast"]);
    }
    function test_minimumWindowKeepsEssentialsInside(data) {
        const panel = showPage(data);
        const width = shell.contentItem.width;
        const height = shell.contentItem.height;
        for (const name of ["side-navigation", "workspace-header", "player-footer", "transport-bar"]) {
            const item = findChild(shell, name);
            verify(item && shown(item), name);
            const box = rectOf(item);
            verify(box.x >= -1 && box.y >= -1 && box.right <= width + 1 && box.bottom <= height + 1, name + " inside the window: " + JSON.stringify(box));
        }
        const footer = findChild(shell, "player-footer");
        const header = findChild(shell, "workspace-header");
        // The first Tab stop after the header is in the page, whole, and above the player.
        header.themeButton.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => header.themeButton.activeFocus);
        keyClick(Qt.Key_Tab);
        const first = shell.activeFocusItem;
        verify(first && isInside(first, panel), "the first stop after the header is in the page: " + (first ? describe(first) : "none"));
        tryVerify(() => {
            const box = rectOf(first);
            return box.x >= -1 && box.y >= -1 && box.right <= width + 1 && box.bottom <= footer.y + 1;
        }, 2000, describe(first) + " is whole in the window above the player: " + JSON.stringify(rectOf(first)));
        // Nothing passes the right edge of the window, unless a sideways scroller holds it.
        const outside = [];
        walk(shell.contentItem, function (item, held) {
            if (held || item.width <= 0 || item.height <= 0)
                return;
            const box = rectOf(item);
            if (box.right > width + 1)
                outside.push(describe(item) + " ends at " + box.right);
        }, false);
        compare(outside, [], "items past the right edge");
    }

    // Every ancestor that clips what it holds, the nearest first.
    function clipsOf(item) {
        const found = [];
        for (let node = item.parent; node; node = node.parent) {
            if (node.clip)
                found.push(node);
        }
        return found;
    }
    // The item is whole inside each of its clipping ancestors: none of them cuts any of it.
    function verifyInsideClip(item, context) {
        const clippers = clipsOf(item);
        verify(clippers.length > 0, context + " has a clipping ancestor");
        for (const clipper of clippers) {
            const corner = item.mapToItem(clipper, 0, 0);
            const box = {
                x: corner.x,
                y: corner.y,
                right: corner.x + item.width,
                bottom: corner.y + item.height
            };
            verify(box.x >= -0.5 && box.y >= -0.5 && box.right <= clipper.width + 0.5 && box.bottom <= clipper.height + 0.5, context + " inside " + describe(clipper) + " (" + clipper.width + "x" + clipper.height + "): " + JSON.stringify(box));
        }
    }
    // A control at the edge of the page keeps its whole focus ring, and a card its whole shadow, in view: the page
    // does not cut them at the edge of its column.
    function test_edgeRingsAndShadowsStayInsideTheirClip_data() {
        const found = [];
        for (const width of [1440, 720]) {
            for (const entry of [["home", "", "state-layer", "open-audio", "ring"], ["library", "openLibrary", "library-panel", "library-filter", "ring"], ["room", "openRoomPage", "room-panel", "room-start", "shadow"]]) {
                found.push({
                    tag: entry[0] + "-" + width,
                    width: width,
                    height: width === 1440 ? 900 : 520,
                    open: entry[1],
                    panel: entry[2],
                    control: entry[3],
                    part: entry[4]
                });
            }
        }
        return found;
    }
    function test_edgeRingsAndShadowsStayInsideTheirClip(data) {
        shell.width = data.width;
        shell.height = data.height;
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        const panel = showPage({
            theme: "light",
            open: data.open,
            panel: data.panel
        });
        const control = findChild(panel, data.control);
        verify(control && control.visible, data.control);
        if (data.part === "ring") {
            control.forceActiveFocus(Qt.TabFocusReason);
            tryVerify(() => control.activeFocus);
            const ring = findChild(control, "focus-ring");
            verify(ring, data.control + " has a focus ring");
            tryVerify(() => ring.visible);
            verify(waitForPolish(shell));
            verifyInsideClip(ring, data.tag + " focus ring");
        } else {
            const shadow = findChild(control, "surface-shadow");
            verify(shadow && shadow.visible, data.control + " casts a shadow");
            let layers = 0;
            for (const layer of shadow.children) {
                if (!(layer instanceof Rectangle))
                    continue;
                ++layers;
                verifyInsideClip(layer, data.tag + " shadow layer " + layers);
            }
            verify(layers > 0, "the shadow has layers");
        }
    }

    // Each page's own scroll bar runs where no clipping ancestor cuts it, so it is drawn and can be dragged, and it
    // shows when the page scrolls in the minimum window.
    function test_pageBarStaysInsideEveryClip_data() {
        return pages.filter(entry => entry.open.length > 0).map(entry => ({
                    tag: entry.page,
                    open: entry.open,
                    panel: entry.panel
                }));
    }
    function test_pageBarStaysInsideEveryClip(data) {
        const panel = showPage({
            theme: "light",
            open: data.open,
            panel: data.panel
        });
        const viewport = findChild(panel, "page-viewport");
        verify(viewport && viewport.visible, "the page has its viewport");
        const bar = viewport.ScrollBar.vertical;
        verify(bar, "the page has a vertical bar");
        verify(bar.width > 0 && bar.height > 0, "the bar has a size");
        verifyInsideClip(bar, data.tag + " page bar");
        if (viewport.contentHeight > viewport.height + 0.5)
            verify(bar.size < 1, data.tag + " scrolls, so its bar has a thumb: " + bar.size);
    }

    // High contrast always shows the home's scroll bar: it keeps to the margin, clear of the page and of the focus ring
    // of a control at the page's edge, instead of lying over them.
    function test_highContrastHomeBarKeepsClearOfThePage_data() {
        return [
            {
                tag: "1440",
                width: 1440,
                height: 900
            },
            {
                tag: "720",
                width: 720,
                height: 520
            }
        ];
    }
    function test_highContrastHomeBarKeepsClearOfThePage(data) {
        shell.width = data.width;
        shell.height = data.height;
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        const layer = showPage({
            theme: "high-contrast",
            open: "",
            panel: "state-layer"
        });
        const bar = layer.ScrollBar.vertical;
        verify(bar, "the home has a vertical bar");
        tryVerify(() => bar.size > 0 && bar.size < 1, 2000, "the home scrolls: " + bar.size);
        verify(bar.background.visible, "high contrast draws the bar");
        const page = findChild(layer, "home-page-loader").item;
        verify(page);
        const pageRight = page.mapToItem(shell.contentItem, page.width, 0).x;
        const barLeft = bar.mapToItem(shell.contentItem, 0, 0).x;
        const ringRoom = 2 + contract.focusRingWidth;
        verify(barLeft >= pageRight + ringRoom, "the bar starts at " + barLeft + ", within the page or its focus rings, which end at " + (pageRight + ringRoom));
        verify(barLeft + bar.width <= shell.contentItem.width, "the bar ends at " + (barLeft + bar.width) + " inside the window");
        const open = findChild(page, "open-audio");
        const openRight = open.mapToItem(shell.contentItem, open.width, 0).x;
        verify(openRight <= pageRight + 0.5, "Abrir áudio ends at " + openRight + " inside the page");
    }

    function test_elidedTextKeepsFullAccessibleName_data() {
        return rows(["light", "dark", "high-contrast"]);
    }
    function test_elidedTextKeepsFullAccessibleName(data) {
        showPage(data);
        const missing = [];
        let elided = 0;
        walk(shell.contentItem, function (item) {
            if (!isText(item) || !item.truncated || String(item.text).length === 0)
                return;
            ++elided;
            const text = String(item.text);
            // The name of the text itself or of the nearest named control around it.
            let named = item;
            while (named && named !== shell.contentItem && String(named.Accessible.name).length === 0)
                named = named.parent;
            const name = named && named !== shell.contentItem ? String(named.Accessible.name) : "";
            if (name.indexOf(text) < 0)
                missing.push(describe(item) + " shows \"" + text + "\" named \"" + name + "\"");
        }, false);
        compare(missing, [], "elided texts without their whole text in the accessible name (" + elided + " elided)");
    }

    function test_highContrastTextUsesContractColors_data() {
        return rows(["high-contrast"]);
    }
    function test_highContrastTextUsesContractColors(data) {
        showPage(data);
        const colors = [];
        for (const key in contract) {
            if (/Color$/.test(key) && typeof contract[key] === "string")
                colors.push(key);
        }
        verify(colors.indexOf("textPrimaryColor") >= 0 && colors.indexOf("accentColor") >= 0, "the contract colors: " + colors);
        const foreign = [];
        walk(shell.contentItem, function (item) {
            if (!isText(item) || String(item.text).length === 0)
                return;
            if (!colors.some(key => Qt.colorEqual(item.color, contract[key])))
                foreign.push(describe(item) + " \"" + item.text + "\" " + item.color);
        }, false);
        compare(foreign, [], "texts painted outside the contract colors");
    }

    // Final captures (slice 14, task 11): evidence for visual review. Without RC_MUSIC_UI_ARTIFACT_DIR each scene is
    // opened and rendered once (1440x900, light; at QT_SCALE_FACTOR=2, 720x520 light with the device-pixel size of the
    // window grab checked). With the variable set, every scene is saved at 1440x900 and 720x520 in the three themes,
    // and at scale 2 the light 720x520 row with the suffix -scale2. Names: <scene>-<width>-<theme>[-scale2].png.
    readonly property var captureScenes: ["home", "library", "search", "playlists", "activity", "room", "room-requests", "settings", "profile", "queue", "lyrics", "track-menu", "dialog", "close-notice"]
    function test_finalCaptures_data() {
        const requested = driver.environmentValue("QT_SCALE_FACTOR");
        const scaled = requested.length > 0 && Number(requested) !== 1;
        const saving = driver.artifactPath("probe.png").length > 0;
        const found = [];
        for (const scene of captureScenes) {
            for (const width of [1440, 720]) {
                for (const theme of ["light", "dark", "high-contrast"]) {
                    if (scaled && (width !== 720 || theme !== "light"))
                        continue;
                    if (!saving && !scaled && (width !== 1440 || theme !== "light"))
                        continue;
                    found.push({
                        tag: scene + "-" + width + "-" + theme + (scaled ? "-scale2" : ""),
                        scene: scene,
                        width: width,
                        height: width === 1440 ? 900 : 520,
                        theme: theme,
                        suffix: scaled ? "-scale2" : ""
                    });
                }
            }
        }
        return found;
    }
    function fillHostRoom() {
        fakeRoom.role = 1;
        fakeRoom.state = "open";
        fakeRoom.inviteLink = "https://sala.example/r#convite";
        fakeRoom.untilRevoked = true;
        const people = [["Joao", true, true], ["Lia", false, false], ["Ana", false, false]];
        for (const person of people) {
            fakeRoom.members.append({
                fingerprint: "fp-" + person[0],
                nickname: person[0],
                avatarSource: "qrc:/rc_music/avatars/avatar-03.svg",
                isHost: person[1],
                isSelf: person[2],
                hasSyncDrift: person[0] === "Lia",
                syncDriftMs: person[0] === "Lia" ? 35 : 0
            });
        }
        fakeRoom.roles.append({
            roleId: 1,
            name: "Ouvinte",
            permissions: 0,
            initial: true,
            holders: 2
        });
        fakeRoom.pendingRequests.append({
            fingerprint: "fp-Bia",
            nickname: "Bia",
            avatarSource: "qrc:/rc_music/avatars/avatar-05.svg",
            isHost: false,
            isSelf: false
        });
    }
    function resetRoom() {
        fakeRoom.role = 0;
        fakeRoom.state = "idle";
        fakeRoom.inviteLink = "";
        fakeRoom.members.clear();
        fakeRoom.roles.clear();
        fakeRoom.pendingRequests.clear();
    }
    function test_finalCaptures(data) {
        // The room and the tray notice are shared fakes: cleanup() puts them back even when a row fails.
        const pageEntry = pages.find(entry => entry.page === data.scene || (data.scene === "room-requests" && entry.page === "room"));
        shell.width = data.width;
        shell.height = data.height;
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        if (data.scene === "room-requests")
            fillHostRoom();
        if (pageEntry) {
            showPage({
                theme: data.theme,
                open: pageEntry.open,
                panel: pageEntry.panel
            });
        } else {
            showPage({
                theme: data.theme,
                open: "",
                panel: "state-layer"
            });
            if (data.scene === "lyrics")
                shell.lyrics = captureLyrics;
            if (data.scene === "queue" || data.scene === "track-menu" || data.scene === "dialog") {
                shell.setQueueOpen(true);
                const drawer = findChild(shell, "queue-panel");
                tryVerify(() => drawer.visible);
                const list = findChild(drawer, "queue-list");
                tryVerify(() => list.itemAtIndex(0) !== null);
                if (data.scene === "track-menu") {
                    list.currentIndex = 0;
                    list.forceActiveFocus(Qt.TabFocusReason);
                    tryCompare(list, "activeFocus", true);
                    keyClick(Qt.Key_Menu);
                    tryCompare(findChild(shell, "queue-row-menu"), "opened", true);
                } else if (data.scene === "dialog") {
                    const clear = findChild(drawer, "queue-clear");
                    tryVerify(() => clear.visible && clear.enabled);
                    clear.Accessible.pressAction();
                    tryCompare(findChild(shell, "queue-clear-confirmation"), "opened", true);
                }
            } else if (data.scene === "lyrics") {
                const button = findChild(shell, "player-lyrics");
                tryVerify(() => button.enabled);
                mouseClick(button);
                tryCompare(findChild(shell, "lyrics-reader"), "opened", true);
                tryVerify(() => findChild(shell, "lyrics-drawer").visible);
            } else if (data.scene === "close-notice") {
                driver.setTrayAvailable(true);
                presenter.cancelWindowNotice();
                presenter.setTrayNoticeEnabled(true);
                shell.close();
                tryCompare(presenter, "windowNotice", PlayerPresenter.TrayCloseNotice);
                tryCompare(findChild(shell, "window-notice"), "opened", true);
            }
        }
        verify(waitForPolish(shell));
        Support.capturesSettled(testCase, shell.contentItem);
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const ratio = shell.devicePixelRatio;
        const artifact = driver.artifactPath(data.scene + "-" + data.width + "-" + data.theme + data.suffix + ".png");
        if (ratio === 1) {
            const image = grabImage(shell.contentItem);
            compare(image.width, data.width);
            compare(image.height, data.height);
            if (artifact.length > 0)
                image.save(artifact);
        } else {
            // The item grab is in logical pixels: the window grab has the device pixels, to see how icons are drawn.
            const size = driver.saveWindowGrab(shell, artifact);
            compare(size.width, data.width * ratio);
            compare(size.height, data.height * ratio);
        }
    }

    function test_scaleEntryRunsAtRequestedRatio() {
        const requested = driver.environmentValue("QT_SCALE_FACTOR");
        const ratio = requested.length > 0 ? Number(requested) : 1;
        verify(ratio > 0, "QT_SCALE_FACTOR " + requested);
        compare(shell.devicePixelRatio, ratio);
        compare(shell.width, 720);
        compare(shell.height, 520);
    }
}
