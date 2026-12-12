import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "ColorContrast"
    when: windowShown
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    readonly property var presenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property var contract: testShellUiContract // qmllint disable unqualified
    property var shell

    Component {
        id: shellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
        }
    }

    // The grid of avatars with the fourth one chosen, on the product contract.
    Component {
        id: avatarPickerComponent
        AvatarPicker {
            contract: testProductUiContract // qmllint disable unqualified
            selectedIndex: 3
        }
    }

    // A single-choice list with the second row chosen, on the product contract.
    Component {
        id: choiceListComponent
        AuroraChoiceList {
            contract: testProductUiContract // qmllint disable unqualified
            controlId: "contrast-choices"
            label: "Versões"
            width: 400
            selectedKey: "b"
            rows: [
                {
                    key: "a",
                    title: "Primeira"
                },
                {
                    key: "b",
                    title: "Segunda"
                }
            ]
        }
    }

    // A floating notice with its bar shown and still, on the product contract.
    Component {
        id: floatingNoticeComponent
        AuroraFloatingNotice {
            contract: testProductUiContract // qmllint disable unqualified
            controlId: "contrast-floating-notice"
            title: "Procurando"
            busy: true
        }
    }

    Component {
        id: primaryActionComponent
        AccessibleActionButton {
            contract: testShellUiContract // qmllint disable unqualified
            controlId: "contrast-primary-action"
            text: "Abrir áudio"
        }
    }

    // Just enough of a lyrics binding for the Aurora shell to offer the verse line and the lyrics drawer.
    QtObject {
        id: fakeLyrics
        property string title: "Cantiga"
        property string artist: "Artista"
        property string album: "Disco"
        property int durationMs: 180000
        property string statusText: ""
        property string currentLine: "Primeiro verso"
        property string previousLine: ""
        property string nextLine: "Segundo verso"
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
        property var readerVerses: [
            {
                text: "Verso passado",
                timeMs: 1000
            },
            {
                text: "Verso atual",
                timeMs: 2000
            },
            {
                text: "Verso seguinte",
                timeMs: 3000
            }
        ]
        property int activeReaderVerse: 1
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
    }

    Component {
        id: auroraShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
            lyrics: fakeLyrics
        }
    }

    // Just enough of a library catalog for the Aurora library page: three records (one gone).
    ListModel {
        id: libraryRecords
        ListElement {
            recordId: "3"
            title: "Canção do Mar"
            artist: "Lia Campos"
            album: "Depois da Chuva"
            durationText: "3:37"
            available: true
            fileName: "Canção do Mar.mp3"
        }
        ListElement {
            recordId: "4"
            title: "faixa sem nome"
            artist: ""
            album: ""
            durationText: ""
            available: false
            fileName: "faixa sem nome.flac"
        }
        ListElement {
            recordId: "5"
            title: "Faixa ao vivo"
            artist: "Rui Alves"
            album: "Ao Vivo"
            durationText: "4:01"
            available: true
            fileName: "ao vivo.mp3"
        }
    }
    ListModel {
        id: libraryRecent
    }
    QtObject {
        id: libraryFake
        property bool ready: true
        property bool busy: false
        property int count: 3
        property int visibleCount: 3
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

    Component {
        id: libraryShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
            lyrics: fakeLyrics
            library: libraryFake
        }
    }

    // Just enough of the online search for the Aurora Buscar page: a list with a lyrics badge, a requested row and link problems.
    QtObject {
        id: fakeSearch
        property bool available: true
        property bool busy: false
        property bool requesting: false
        property bool searched: true
        property string query: ""
        property string statusText: ""
        property bool linksMode: true
        property bool canDownloadAll: false
        property var linkIssues: ["Linha 3: não é um link do YouTube nem do Letras."]
        property var results: [
            {
                videoId: "aB0-_Cd1EF2",
                title: "Canção do Mar",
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
    Component {
        id: searchShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
            lyrics: fakeLyrics
            onlineSearch: fakeSearch
        }
    }

    // Just enough of the playlists for the Aurora page: two lists in the room, the first open with a missing file in the middle.
    QtObject {
        id: playlistsFake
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
                name: "Favoritas",
                count: 3,
                visibleToRoom: true,
                coverPaths: []
            },
            {
                id: "2",
                name: "Estrada",
                count: 12,
                visibleToRoom: true,
                coverPaths: []
            }
        ]
        property var entries: [
            {
                id: "11",
                title: "Primeira.mp3",
                path: "C:/Contrast/Primeira.mp3"
            },
            {
                id: "12",
                title: "Perdida.mp3",
                path: "E:/Contrast/Perdida.mp3"
            },
            {
                id: "13",
                title: "Terceira.mp3",
                path: "C:/Contrast/Terceira.mp3"
            }
        ]
        function selectPlaylist(id) {
            selectedPlaylistId = id;
            return true;
        }
        function deletePlaylist(id) {
            return false;
        }
        function retrySave() {
            return true;
        }
        function retryLoad() {
            return true;
        }
    }
    QtObject {
        id: playlistsLibraryFake
        signal changed
        property string artworkBase: "qrc:/rc_music/avatars/avatar-"
        function recordForPath(path) {
            if (path === "E:/Contrast/Perdida.mp3")
                return {
                    recordId: "02.svg",
                    title: "Perdida",
                    artist: "",
                    available: false
                };
            return {};
        }
    }
    Component {
        id: playlistsShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
            lyrics: fakeLyrics
            playlists: playlistsFake
        }
    }

    // Just enough of the downloads binding for the Aurora Atividade page: a queued job, a failed one and a finished one
    // that is not in the library yet.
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
        id: activityFake
        property var jobsModel: activityJobs
        property string statusText: "Downloads disponíveis"
        property string warningText: ""
        property string historyCapacityText: ""
        property string downloadDirectoryText: "C:/Músicas"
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
    }
    Component {
        id: activityShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
            lyrics: fakeLyrics
            library: libraryFake
            downloads: activityFake
        }
    }
    function addActivityJob(jobId, state, status, error) {
        activityJobs.append({
            "jobId": jobId,
            "title": "Áudio " + jobId,
            "state": state,
            "statusText": status,
            "completedUnits": 0,
            "totalUnits": 0,
            "indeterminate": false,
            "progressRatio": 0,
            "errorText": error,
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

    // Replaces the fixture shell with the Aurora one, with nothing opened yet.
    function startAurora(dark) {
        shell.destroy();
        shell = null;
        driver.resetLocalScenario();
        driver.setSystemAppearance(dark, true);
        shell = createTemporaryObject(auroraShellComponent, null);
        verify(shell);
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
        compare(shell.uiContract.darkTheme, dark);
        return shell.uiContract;
    }

    // The Aurora shell playing the second of three tracks.
    function openAurora(dark) {
        startAurora(dark);
        driver.enqueueLocalSelection(["C:/Contrast/Primeira.mp3", "C:/Contrast/Segunda.mp3", "C:/Contrast/Terceira.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        verify(presenter.nextTrack());
        tryCompare(presenter, "currentQueueIndex", 1);
        verify(waitForPolish(shell));
        return shell.uiContract;
    }

    // The Aurora shell on the library page. With `playing`, record 3 is the track that plays, as the player reports it.
    function openLibraryPage(dark, playing) {
        shell.destroy();
        shell = null;
        driver.resetLocalScenario();
        driver.setSystemAppearance(dark, true);
        libraryFake.playingRecordId = "";
        libraryFake.statusProblem = false;
        libraryFake.statusText = "Sua biblioteca está pronta.";
        shell = createTemporaryObject(libraryShellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryVerify(() => testCase.shell.active);
        compare(shell.uiContract.darkTheme, dark);
        if (playing) {
            driver.enqueueLocalSelection(["C:/Contrast/Primeira.mp3"]);
            findChild(shell, "open-audio").Accessible.pressAction();
            tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
            driver.publishLocalPlaying();
            tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
            libraryFake.playingRecordId = "3";
        }
        mouseClick(findChild(shell, "library"));
        const panel = findChild(shell, "library-panel");
        tryCompare(panel, "opened", true);
        verify(waitForPolish(shell));
        return panel;
    }

    // The Aurora shell on the search page, opened from the sidebar.
    function openSearchPage(dark) {
        shell.destroy();
        shell = null;
        driver.resetLocalScenario();
        driver.setSystemAppearance(dark, true);
        shell = createTemporaryObject(searchShellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryVerify(() => testCase.shell.active);
        compare(shell.uiContract.darkTheme, dark);
        mouseClick(findChild(shell, "search"));
        const panel = findChild(shell, "search-panel");
        tryCompare(panel, "opened", true);
        verify(waitForPolish(shell));
        return panel;
    }
    function searchRow(panel, id) {
        const list = findChild(panel, "search-results");
        tryVerify(() => list.visible && list.height > 0 && findChild(list, "search-row-" + id) !== null);
        return findChild(list, "search-row-" + id);
    }
    function searchGround(row, canvas) {
        const background = findChild(row, "search-result-background");
        verify(background && background.visible);
        return composite(Qt.color(background.color), canvas, 1);
    }

    // The Aurora shell on the playlists page, opened from the sidebar; the library is the page's alone.
    function openPlaylistsPage(dark) {
        shell.destroy();
        shell = null;
        driver.resetLocalScenario();
        driver.setSystemAppearance(dark, true);
        playlistsFake.hasPendingChange = false;
        playlistsFake.canRetrySave = false;
        playlistsFake.selectedPlaylistId = "1";
        shell = createTemporaryObject(playlistsShellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryVerify(() => testCase.shell.active);
        compare(shell.uiContract.darkTheme, dark);
        const panel = findChild(shell, "playlists-panel");
        panel.library = playlistsLibraryFake;
        mouseClick(findChild(shell, "playlists"));
        tryCompare(panel, "opened", true);
        verify(waitForPolish(shell));
        return panel;
    }
    function playlistRow(panel, index) {
        const list = findChild(panel, "playlists-list");
        tryVerify(() => list.itemAtIndex(index) !== null);
        return list.itemAtIndex(index);
    }
    function playlistEntry(panel, index) {
        const list = findChild(panel, "playlist-entries");
        tryVerify(() => list.itemAtIndex(index) !== null);
        return list.itemAtIndex(index);
    }

    function libraryRow(panel, id) {
        const list = findChild(panel, "library-list");
        tryVerify(() => findChild(list, "library-row-" + id) !== null);
        return findChild(list, "library-row-" + id);
    }

    function libraryCard(panel, id) {
        const grid = findChild(panel, "library-grid");
        tryVerify(() => findChild(grid, "library-card-" + id) !== null);
        return findChild(grid, "library-card-" + id);
    }

    // The rendered ground of a row: its own background laid over the page canvas.
    function rowGround(row, canvas) {
        const background = findChild(row, "track-row-background");
        verify(background && background.visible);
        return composite(Qt.color(background.color), canvas, 1);
    }

    function hoverRow(row) {
        mouseMove(row, row.width / 2, row.height / 2);
        tryVerify(() => row.actionsShown);
    }

    function restRows() {
        mouseMove(shell.contentItem, shell.width - 2, 2);
    }

    function openQueueDrawer() {
        shell.setQueueOpen(true);
        const drawer = findChild(shell, "queue-panel");
        tryVerify(() => drawer.visible);
        const list = findChild(drawer, "queue-list");
        tryCompare(list, "count", 3);
        tryVerify(() => list.itemAtIndex(2) !== null);
        verify(waitForPolish(shell));
        return drawer;
    }

    function luminance(color) {
        function linear(value) {
            return value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4);
        }
        return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b);
    }

    function composite(foreground, background, opacity) {
        const alpha = foreground.a * opacity;
        return Qt.rgba(foreground.r * alpha + background.r * (1 - alpha), foreground.g * alpha + background.g * (1 - alpha), foreground.b * alpha + background.b * (1 - alpha), 1);
    }

    function verifyContrast(foreground, background, minimum, context) {
        const first = luminance(foreground);
        const second = luminance(background);
        const ratio = (Math.max(first, second) + 0.05) / (Math.min(first, second) + 0.05);
        verify(ratio >= minimum, context + ": " + ratio + " < " + minimum);
    }

    function themes() {
        return [
            {
                tag: "light",
                dark: false
            },
            {
                tag: "dark",
                dark: true
            }
        ];
    }

    function init() {
        driver.resetLocalScenario();
        driver.setHighContrast(false, false);
        testPlayerPresenter.setThemePreference(PlayerPresenter.SystemTheme); // qmllint disable unqualified
        testPlayerPresenter.setMotionPreference(PlayerPresenter.SystemMotion); // qmllint disable unqualified
        driver.setSystemAppearance(false, true);
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
        const paths = [];
        for (let index = 0; index < 20; ++index)
            paths.push("C:/Contrast/Track-" + index + ".mp3");
        driver.enqueueLocalSelection(paths);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
    }

    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        driver.resetLocalScenario();
        driver.setSystemAppearance(false, false);
    }

    function applyTheme(data) {
        driver.setSystemAppearance(data.dark, true);
        compare(contract.darkTheme, data.dark);
        compare(contract.highContrast, false);
        verify(waitForPolish(shell));
    }

    function test_publishedTextPairsInBothThemes_data() {
        return themes();
    }
    function test_publishedTextPairsInBothThemes(data) {
        applyTheme(data);
        for (const backgroundName of ["canvasColor", "surfaceColor", "surfaceRaisedColor"]) {
            const background = Qt.darker(contract[backgroundName], 1);
            for (const foregroundName of ["textPrimaryColor", "textSecondaryColor", "errorColor", "warningColor", "successColor"])
                verifyContrast(Qt.darker(contract[foregroundName], 1), background, 4.5, foregroundName + " on " + backgroundName);
        }
        verifyContrast(Qt.darker(contract.accentTextColor, 1), Qt.darker(contract.accentColor, 1), 4.5, "selection text");
        const action = createTemporaryObject(primaryActionComponent, shell.contentItem, {
            x: 8,
            y: 8,
            z: 50
        });
        verify(action && action.enabled && action.visible);
        mouseMove(shell.contentItem, shell.width - 2, 2);
        tryVerify(function () {
            return !action.hovered && !action.down;
        });
        verifyContrast(action.contentItem.color, action.background.color, 4.5, "primary action normal");
        mouseMove(action);
        verify(action.hovered);
        verifyContrast(action.contentItem.color, action.background.color, 4.5, "primary action hovered");
        mousePress(action);
        try {
            verify(action.down);
            verifyContrast(action.contentItem.color, action.background.color, 4.5, "primary action pressed");
        } finally {
            mouseRelease(action);
        }
        action.forceActiveFocus(Qt.TabFocusReason);
        verify(action.activeFocus);
        verifyContrast(action.background.border.color, action.background.color, 3, "primary action focused");
    }

    function test_sliderIndicatorsContrastWithActualCanvas_data() {
        return themes();
    }
    function test_sliderIndicatorsContrastWithActualCanvas(data) {
        applyTheme(data);
        for (const name of ["progress", "volume"]) {
            const slider = findChild(shell, name);
            verify(slider && slider.visible && slider.enabled, name);
            verify(!slider.visualFocus, name + " must start without its focus outline");
            if (slider.edge) {
                // Player C: the edge track is a divider line; the filled part and the marker carry the position.
                verify(Qt.colorEqual(slider.background.color, contract.dividerColor), name + " edge track");
                verifyContrast(slider.handle.color, shell.color, 3, name + " marker");
                verify(Qt.colorEqual(findChild(slider, "slider-marker-ring").color, contract.surfaceColor), name + " marker ring");
            } else {
                verifyContrast(slider.background.color, shell.color, 3, name + " unfilled track");
                verifyContrast(slider.handle.border.color, shell.color, 3, name + " handle outline");
                verifyContrast(slider.handle.border.color, slider.handle.color, 3, name + " handle interior");
            }
            verifyContrast(slider.fillColor, shell.color, 3, name + " filled track");
            slider.forceActiveFocus(Qt.TabFocusReason);
            verify(slider.visualFocus && slider.focusIndicatorVisible);
            verifyContrast(slider.edge ? slider.handle.color : slider.handle.border.color, shell.color, 3, name + " focused handle");
            const focus = findChild(slider, "slider-focus-indicator");
            verify(focus && focus.visible && focus.border.width >= 1);
            verifyContrast(focus.border.color, shell.color, 3, name + " outer focus indicator");
            findChild(shell, "play-pause").forceActiveFocus(Qt.TabFocusReason);
        }
    }

    function test_activeQueueScrollThumbIncludesOpacity_data() {
        return themes();
    }
    function test_activeQueueScrollThumbIncludesOpacity(data) {
        applyTheme(data);
        keyClick(Qt.Key_L, Qt.ControlModifier);
        const queue = findChild(shell, "queue-list");
        const bar = findChild(shell, "queue-scrollbar");
        verify(queue && bar);
        tryVerify(function () {
            return queue.visible && queue.count === 20 && bar.size < 1;
        });
        compare(bar.policy, ScrollBar.AsNeeded);
        bar.active = true;
        const thumb = bar.contentItem;
        tryVerify(function () {
            return thumb.visible && thumb.opacity > 0;
        });
        verify(bar.enabled && bar.opacity === 1);
        const background = Qt.darker(contract.surfaceColor, 1);
        verifyContrast(composite(thumb.color, background, thumb.opacity), background, 3, "active queue thumb including opacity");
    }

    function test_verseLineTextContrast_data() {
        return themes();
    }
    function test_verseLineTextContrast(data) {
        const aurora = openAurora(data.dark);
        const line = findChild(shell, "lyrics-line");
        verify(line && line.visible);
        const surface = Qt.darker(aurora.surfaceColor, 1);
        const background = composite(Qt.color(line.color), surface, 1);
        verify(Qt.colorEqual(background, surface), "the line sits on the surface");
        for (const name of ["lyrics-line-current", "lyrics-line-next"]) {
            const text = findChild(line, name);
            verify(text && text.visible, name);
            verifyContrast(Qt.color(text.color), background, 4.5, name + " on the verse line, " + data.tag);
        }
        const icon = findChild(line, "lyrics-line-icon");
        verify(icon && icon.visible);
        verifyContrast(Qt.color(icon.color), background, 3, "verse line icon, " + data.tag);
    }

    function test_drawerCurrentVerseContrast_data() {
        return themes();
    }
    function test_drawerCurrentVerseContrast(data) {
        const aurora = openAurora(data.dark);
        mouseClick(findChild(shell, "player-lyrics"));
        const reader = findChild(shell, "lyrics-reader");
        tryCompare(reader, "opened", true);
        const list = findChild(reader, "lyrics-reader-verses");
        tryVerify(() => list.itemAtIndex(0) && list.itemAtIndex(1) && list.itemAtIndex(2));
        findChild(shell, "lyrics-drawer-close").forceActiveFocus(Qt.TabFocusReason);
        const surface = Qt.darker(aurora.surfaceColor, 1);
        const current = list.itemAtIndex(1);
        verify(Qt.colorEqual(current.contentItem.color, aurora.accentColor));
        const background = composite(Qt.color(current.background.color), surface, 1);
        verifyContrast(Qt.color(current.contentItem.color), background, 4.5, "current verse on the lyrics drawer, " + data.tag);
        verifyContrast(Qt.color(list.itemAtIndex(0).contentItem.color), surface, 4.5, "past verse on the lyrics drawer, " + data.tag);
        verifyContrast(Qt.color(list.itemAtIndex(2).contentItem.color), surface, 4.5, "next verse on the lyrics drawer, " + data.tag);
    }

    function test_queueStatusAndNowContrast_data() {
        return themes();
    }
    function test_queueStatusAndNowContrast(data) {
        const aurora = openAurora(data.dark);
        const drawer = openQueueDrawer();
        const list = findChild(drawer, "queue-list");
        const surface = Qt.darker(aurora.surfaceColor, 1);
        const row = list.itemAtIndex(1);
        verify(row.ListView.isCurrentItem && row.isPlaying);
        const rowBackground = composite(Qt.color(row.background.color), surface, 1);
        const title = findChild(row, "queue-row-title");
        verify(Qt.colorEqual(title.color, aurora.accentColor));
        verifyContrast(Qt.color(title.color), rowBackground, 4.5, "current row title on its row, " + data.tag);
        const icon = findChild(row, "queue-row-now-icon");
        verify(icon && icon.visible && icon.iconName === "waveform");
        verifyContrast(Qt.color(icon.color), rowBackground, 3, "waveform icon on the current row, " + data.tag);
        // The warning text on the plain drawer surface, where an ordinary row sits.
        verifyContrast(Qt.darker(aurora.warningColor, 1), surface, 4.5, "warning status on the drawer surface, " + data.tag);
        // A hovered ordinary row: the status must also hold on the hover layer.
        const other = list.itemAtIndex(0);
        mouseMove(other, other.width / 2, other.height / 2);
        tryVerify(() => other.hovered);
        const hoverBackground = composite(Qt.color(other.background.color), surface, 1);
        verifyContrast(Qt.darker(aurora.warningColor, 1), hoverBackground, 4.5, "warning status on a hovered row, " + data.tag);
    }

    function test_queueRowMoreContrast_data() {
        return themes();
    }
    function test_queueRowMoreContrast(data) {
        const aurora = openAurora(data.dark);
        const drawer = openQueueDrawer();
        const list = findChild(drawer, "queue-list");
        // The playing row is the current one (selection ground); another row hovered shows the hover ground.
        const current = list.itemAtIndex(1);
        verify(current.ListView.isCurrentItem);
        const other = list.itemAtIndex(0);
        mouseMove(other, other.width / 2, other.height / 2);
        tryVerify(() => other.hovered);
        for (const entry of [
            {
                row: current,
                ground: aurora.selectionColor,
                name: "selection"
            },
            {
                row: other,
                ground: aurora.hoverColor,
                name: "hover"
            }
        ]) {
            const more = findChild(entry.row, "queue-row-more");
            tryVerify(() => more !== null && more.visible);
            const icon = more.contentItem.children[0];
            verifyContrast(Qt.color(icon.color), Qt.darker(entry.ground, 1), 3, "queue row more icon on " + entry.name + ", " + data.tag);
        }
    }

    function test_queueHighContrastRowMoreContrast_data() {
        return [
            {
                tag: "dark",
                light: false
            },
            {
                tag: "light",
                light: true
            }
        ];
    }
    function test_queueHighContrastRowMoreContrast(data) {
        openAurora(false);
        driver.setHighContrast(true, data.light);
        const hc = shell.uiContract;
        tryVerify(() => hc.highContrast);
        const drawer = openQueueDrawer();
        const list = findChild(drawer, "queue-list");
        restRows();
        list.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => list.activeFocus);
        const canvas = Qt.darker(hc.canvasColor, 1);
        // The current row and a hovered row wear the system selection: the more button's icon must read on it.
        const current = list.itemAtIndex(1);
        verify(current.ListView.isCurrentItem);
        const other = list.itemAtIndex(0);
        mouseMove(other, other.width / 2, other.height / 2);
        tryVerify(() => other.hovered);
        for (const row of [current, other]) {
            const ground = composite(Qt.color(row.background.color), canvas, 1);
            verify(Qt.colorEqual(ground, hc.selectionColor), "the row wears the selection, " + data.tag + ": " + ground);
            const more = findChild(row, "queue-row-more");
            tryVerify(() => more !== null && more.visible);
            const circle = findChild(more, "icon-button-background");
            const fill = circle.color.a > 0 ? composite(Qt.color(circle.color), ground, 1) : ground;
            verifyContrast(Qt.color(more.contentItem.children[0].color), fill, 3, "queue row more icon on row " + row.index + ", " + data.tag);
        }
    }

    function test_unavailableCurrentRowStatusContrast_data() {
        return themes();
    }
    function test_unavailableCurrentRowStatusContrast(data) {
        shell.destroy();
        shell = null;
        driver.resetLocalScenario();
        driver.setSystemAppearance(data.dark, true);
        shell = createTemporaryObject(auroraShellComponent, null);
        verify(shell);
        shell.requestActivate();
        tryVerify(() => testCase.shell.active);
        const aurora = shell.uiContract;
        compare(aurora.darkTheme, data.dark);
        driver.enqueueLocalSelection(["C:/Contrast/Arquivo movido.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalSourceUnavailable();
        tryCompare(presenter, "playbackState", PlayerPresenter.Error);
        shell.setQueueOpen(true);
        const drawer = findChild(shell, "queue-panel");
        tryVerify(() => drawer.visible);
        const list = findChild(drawer, "queue-list");
        tryVerify(() => list.itemAtIndex(0) !== null);
        const surface = Qt.darker(aurora.surfaceColor, 1);
        const failing = list.itemAtIndex(0);
        const status = findChild(failing, "queue-row-status");
        tryVerify(() => status.visible);
        verify(Qt.colorEqual(status.color, aurora.warningColor));
        list.currentIndex = 0;
        tryVerify(() => failing.ListView.isCurrentItem);
        const background = composite(Qt.color(failing.background.color), surface, 1);
        verifyContrast(Qt.color(status.color), background, 4.5, "warning status on the selected row, " + data.tag);
        verifyContrast(Qt.color(findChild(failing, "queue-row-title").color), background, 4.5, "unavailable selected title, " + data.tag);
    }

    function test_clearQueueInkContrast_data() {
        return themes();
    }
    function test_clearQueueInkContrast(data) {
        const aurora = openAurora(data.dark);
        const drawer = openQueueDrawer();
        const surface = Qt.darker(aurora.surfaceColor, 1);
        const clear = findChild(drawer, "queue-clear");
        verify(clear && clear.visible && clear.enabled && clear.errorInk);
        const label = findChild(clear, "button-label");
        const icon = findChild(clear, "button-icon");
        mouseMove(shell.contentItem, shell.width - 2, 2);
        tryVerify(() => !clear.hovered && !clear.down);
        function check(state) {
            const background = composite(Qt.color(clear.background.color), surface, 1);
            verifyContrast(Qt.color(label.color), background, 4.5, "Limpar fila " + state + ", " + data.tag);
            verifyContrast(Qt.color(icon.color), background, 3, "trash icon " + state + ", " + data.tag);
        }
        check("at rest");
        mouseMove(clear, clear.width / 2, clear.height / 2);
        tryVerify(() => clear.hovered);
        check("hovered");
        mousePress(clear, clear.width / 2, clear.height / 2);
        try {
            verify(clear.down);
            check("pressed");
        } finally {
            mouseRelease(clear, clear.width / 2, clear.height / 2);
        }
    }

    function test_clearQueueInkUsesSystemColorsInHighContrast() {
        openAurora(false);
        const drawer = openQueueDrawer();
        driver.setHighContrast(true, false);
        const hc = shell.uiContract;
        tryVerify(() => hc.highContrast);
        const clear = findChild(drawer, "queue-clear");
        const label = findChild(clear, "button-label");
        verify(Qt.colorEqual(label.color, hc.textPrimaryColor), "the ink is the system text color, not a custom red");
        verify(Qt.colorEqual(findChild(clear, "button-icon").color, hc.textPrimaryColor));
        const surface = Qt.darker(hc.surfaceColor, 1);
        verifyContrast(Qt.color(label.color), surface, 4.5, "Limpar fila in high contrast");
        mouseMove(clear, clear.width / 2, clear.height / 2);
        tryVerify(() => clear.hovered);
        compare(clear.background.border.width, 2);
        verifyContrast(Qt.color(clear.background.border.color), composite(Qt.color(clear.background.color), surface, 1), 3, "hover outline in high contrast");
    }

    function test_heroTextContrast_data() {
        return themes();
    }
    function test_heroTextContrast(data) {
        const aurora = openAurora(data.dark);
        const hero = findChild(shell, "home-hero");
        verify(Qt.colorEqual(hero.color, aurora.surfaceColor), "the hero is painted on the surface");
        const surface = Qt.darker(aurora.surfaceColor, 1);
        for (const name of ["hero-eyebrow", "hero-artist-album"]) {
            const text = findChild(hero, name);
            verify(text && text.visible, name);
            verifyContrast(Qt.color(text.color), surface, 4.5, name + " on the hero, " + data.tag);
        }
    }

    function test_shelfTextContrast_data() {
        return themes();
    }
    function test_shelfTextContrast(data) {
        // The first of three files is gone, so the queue shelf also has a warning subtitle.
        const aurora = startAurora(data.dark);
        driver.enqueueLocalSelection(["C:/Contrast/Movida.mp3", "C:/Contrast/Segunda.mp3", "C:/Contrast/Terceira.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        const first = presenter.currentOccurrenceId;
        driver.publishLocalSourceUnavailable();
        tryVerify(() => presenter.currentOccurrenceId !== first);
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        verify(waitForPolish(shell));
        const canvas = Qt.darker(aurora.canvasColor, 1);
        const shelf = findChild(shell, "home-queue-shelf");
        tryVerify(() => shelf.visible);
        const subtitle = findChild(shelf, "shelf-subtitle");
        verify(subtitle.visible && subtitle.text.length > 0);
        verifyContrast(Qt.color(subtitle.color), canvas, 4.5, "shelf subtitle, " + data.tag);
        const list = findChild(shelf, "home-queue-list");
        tryCompare(list, "count", 3);
        tryVerify(() => list.itemAtIndex(0) !== null && list.itemAtIndex(1) !== null);
        const available = findChild(list.itemAtIndex(1), "shelf-card-subtitle");
        verifyContrast(Qt.color(available.color), canvas, 4.5, "card subtitle, " + data.tag);
        const unavailable = findChild(list.itemAtIndex(0), "shelf-card-subtitle");
        verify(Qt.colorEqual(unavailable.color, aurora.warningColor), "the missing file warns");
        verifyContrast(Qt.color(unavailable.color), canvas, 4.5, "warning card subtitle, " + data.tag);
    }

    function test_playingBadgeContrast_data() {
        return themes();
    }
    function test_playingBadgeContrast(data) {
        openAurora(data.dark);
        // The chip shows only while the track plays.
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 3);
        tryVerify(() => list.itemAtIndex(1) !== null);
        const badge = findChild(list.itemAtIndex(1), "shelf-card-playing");
        verify(badge && badge.visible);
        // The chip sits over the cover; its own background is opaque enough to be the ground of its label.
        const background = findChild(badge, "chip-background");
        const ground = composite(Qt.color(background.color), Qt.darker(shell.uiContract.canvasColor, 1), 1);
        verifyContrast(Qt.color(findChild(badge, "chip-label").color), ground, 4.5, "playing badge, " + data.tag);
    }

    function test_stateIconsContrast_data() {
        return themes();
    }
    function test_stateIconsContrast(data) {
        const aurora = startAurora(data.dark);
        const surface = Qt.darker(aurora.surfaceColor, 1);
        const empty = findChild(shell, "home-empty");
        verify(empty && empty.visible);
        const emptyCircle = findChild(empty, "empty-icon-circle");
        verifyContrast(Qt.color(findChild(emptyCircle, "empty-icon").color), composite(Qt.color(emptyCircle.color), surface, 1), 3, "empty icon, " + data.tag);
        driver.enqueueLocalSelection(["C:/Contrast/Arquivo movido.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalSourceUnavailable();
        tryCompare(presenter, "playbackState", PlayerPresenter.Error);
        verify(waitForPolish(shell));
        const errorCircle = findChild(shell, "error-icon-circle");
        verify(errorCircle && errorCircle.visible);
        verifyContrast(Qt.color(findChild(errorCircle, "empty-icon").color), composite(Qt.color(errorCircle.color), surface, 1), 3, "error icon, " + data.tag);
    }

    function test_libraryRowTextContrast_data() {
        return themes();
    }
    function test_libraryRowTextContrast(data) {
        const panel = openLibraryPage(data.dark, true);
        const aurora = shell.uiContract;
        const canvas = Qt.darker(aurora.canvasColor, 1);
        const hover = composite(Qt.color(aurora.hoverColor), canvas, 1);
        restRows();
        const quiet = libraryRow(panel, "5");
        tryVerify(() => !quiet.actionsShown);
        verify(Qt.colorEqual(rowGround(quiet, canvas), canvas), "a resting row sits on the canvas");
        for (const name of ["track-row-number", "track-row-subtitle", "track-row-album", "track-row-duration"]) {
            const text = findChild(quiet, name);
            verify(text && text.visible && text.text.length > 0, name);
            verifyContrast(Qt.color(text.color), canvas, 4.5, name + " on the canvas, " + data.tag);
        }
        const playingRow = libraryRow(panel, "3");
        verify(playingRow.current && playingRow.playing);
        const title = findChild(playingRow, "track-row-title");
        verify(title.visible && Qt.colorEqual(title.color, aurora.accentColor), "the playing title is the accent");
        verifyContrast(Qt.color(title.color), canvas, 4.5, "playing title on the canvas, " + data.tag);
        // The hovered row: the secondary texts turn primary and the number gives way to the play button.
        hoverRow(quiet);
        verify(Qt.colorEqual(rowGround(quiet, canvas), hover), "a hovered row sits on the hover color");
        verify(!findChild(quiet, "track-row-number").visible);
        for (const name of ["track-row-subtitle", "track-row-album", "track-row-duration"]) {
            const text = findChild(quiet, name);
            verify(text.visible && text.text.length > 0, name);
            verifyContrast(Qt.color(text.color), hover, 4.5, name + " on the hover row, " + data.tag);
        }
        verifyContrast(Qt.color(findChild(quiet, "track-row-title").color), hover, 4.5, "title on the hover row, " + data.tag);
        hoverRow(playingRow);
        verify(Qt.colorEqual(rowGround(playingRow, canvas), hover));
        verify(Qt.colorEqual(findChild(playingRow, "track-row-title").color, aurora.accentColor));
        verifyContrast(Qt.color(findChild(playingRow, "track-row-title").color), hover, 4.5, "playing title on the hover row, " + data.tag);
    }

    function test_libraryUnavailableContrast_data() {
        return themes();
    }
    function test_libraryUnavailableContrast(data) {
        const panel = openLibraryPage(data.dark, false);
        const aurora = shell.uiContract;
        const canvas = Qt.darker(aurora.canvasColor, 1);
        const hover = composite(Qt.color(aurora.hoverColor), canvas, 1);
        restRows();
        const gone = libraryRow(panel, "4");
        verify(!gone.available);
        tryVerify(() => !gone.actionsShown);
        const warning = findChild(gone, "track-row-unavailable");
        verify(warning && warning.visible);
        verify(Qt.colorEqual(warning.color, aurora.warningColor), "the warning is the warning color");
        const title = findChild(gone, "track-row-title");
        verify(title.visible);
        verifyContrast(Qt.color(warning.color), canvas, 4.5, "unavailable warning on the canvas, " + data.tag);
        verifyContrast(Qt.color(title.color), canvas, 4.5, "unavailable title on the canvas, " + data.tag);
        hoverRow(gone);
        verify(Qt.colorEqual(rowGround(gone, canvas), hover));
        verifyContrast(Qt.color(warning.color), hover, 4.5, "unavailable warning on the hover row, " + data.tag);
        verifyContrast(Qt.color(title.color), hover, 4.5, "unavailable title on the hover row, " + data.tag);
    }

    // The unavailable cover card dims its cover and texts to 60%, as in the mockup (content that is unavailable is
    // exempt from the text contrast); the chip is not dimmed and keeps the full ratio on its own ground.
    function test_libraryUnavailableCardContrast_data() {
        return themes();
    }
    function test_libraryUnavailableCardContrast(data) {
        const panel = openLibraryPage(data.dark, false);
        mouseClick(findChild(panel, "library-view-1"));
        tryVerify(() => findChild(panel, "library-grid").visible);
        restRows();
        const gone = libraryCard(panel, "4");
        const badge = findChild(gone, "shelf-card-unavailable");
        verify(badge.visible);
        compare(gone.opacity * badge.opacity, 1, "nothing dims the chip");
        const chip = findChild(badge, "chip-background");
        compare(chip.color.a, 1, "the chip ground is opaque");
        const label = findChild(badge, "chip-label");
        verifyContrast(Qt.color(label.color), Qt.color(chip.color), 4.5, "unavailable chip label, " + data.tag);
    }

    function test_libraryIconsContrast_data() {
        return themes();
    }
    function test_libraryIconsContrast(data) {
        const panel = openLibraryPage(data.dark, true);
        const aurora = shell.uiContract;
        const canvas = Qt.darker(aurora.canvasColor, 1);
        const hover = composite(Qt.color(aurora.hoverColor), canvas, 1);
        restRows();
        const playingRow = libraryRow(panel, "3");
        tryVerify(() => !playingRow.actionsShown);
        const wave = findChild(playingRow, "track-row-wave");
        verify(wave && wave.visible);
        verifyContrast(Qt.color(wave.color), canvas, 3, "playing wave on the canvas, " + data.tag);
        // The play button: a filled circle over the hover row, with the icon in the accent's text color.
        const quiet = libraryRow(panel, "5");
        hoverRow(quiet);
        const play = findChild(quiet, "track-row-play");
        verify(play && play.visible && play.enabled);
        const circle = findChild(play, "icon-button-background");
        const disc = composite(Qt.color(circle.color), hover, 1);
        const icon = play.contentItem.children[0];
        verify(icon && icon.visible);
        verifyContrast(Qt.color(icon.color), disc, 3, "play icon on its circle, " + data.tag);
        // The focus ring of the current row of a focused list, over the row's own ground.
        restRows();
        const list = findChild(panel, "library-list");
        list.currentIndex = 2;
        list.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => quiet.highlighted);
        const ring = quiet.children.find(child => child.objectName === "focus-ring");
        verify(ring && ring.visible && ring.border.width >= 1);
        verifyContrast(Qt.color(ring.border.color), rowGround(quiet, canvas), 3, "row focus ring, " + data.tag);
    }

    function test_libraryBadgesContrast_data() {
        return themes();
    }
    function test_libraryBadgesContrast(data) {
        const panel = openLibraryPage(data.dark, true);
        const canvas = Qt.darker(shell.uiContract.canvasColor, 1);
        mouseClick(findChild(panel, "library-view-1"));
        tryVerify(() => findChild(panel, "library-grid").visible);
        const cards = {
            "shelf-card-playing": libraryCard(panel, "3"),
            "shelf-card-unavailable": libraryCard(panel, "4")
        };
        for (const name of Object.keys(cards)) {
            const badge = findChild(cards[name], name);
            verify(badge && badge.visible, name);
            const background = findChild(badge, "chip-background");
            const label = findChild(badge, "chip-label");
            verify(label.visible && label.text.length > 0, name);
            // The chip sits over the cover; its own background is the ground of its label.
            const ground = composite(Qt.color(background.color), canvas, 1);
            verifyContrast(Qt.color(label.color), ground, 4.5, name + " label, " + data.tag);
            verifyContrast(Qt.color(findChild(badge, "chip-icon").color), ground, 3, name + " icon, " + data.tag);
        }
    }

    function test_libraryFeedbackContrast_data() {
        return themes();
    }
    function test_libraryFeedbackContrast(data) {
        const panel = openLibraryPage(data.dark, false);
        const aurora = shell.uiContract;
        const canvas = Qt.darker(aurora.canvasColor, 1);
        // Locating a missing file is the library's own status line: the catalog's text, as success or as error.
        restRows();
        const locate = findChild(libraryRow(panel, "4"), "track-row-locate");
        tryVerify(() => locate.visible && locate.enabled);
        mouseClick(locate);
        const feedback = findChild(panel, "library-feedback");
        const text = findChild(feedback, "feedback-text");
        tryVerify(() => feedback.visible && text.text.length > 0);
        verify(Qt.colorEqual(text.color, aurora.successColor), "a plain status is a success");
        verifyContrast(Qt.color(text.color), canvas, 4.5, "success feedback, " + data.tag);
        verifyContrast(Qt.color(findChild(feedback, "feedback-icon").color), canvas, 3, "success icon, " + data.tag);
        libraryFake.statusText = "Não foi possível salvar a biblioteca.";
        libraryFake.statusProblem = true;
        tryVerify(() => Qt.colorEqual(text.color, aurora.errorColor));
        verify(feedback.visible);
        verifyContrast(Qt.color(text.color), canvas, 4.5, "error feedback, " + data.tag);
        verifyContrast(Qt.color(findChild(feedback, "feedback-icon").color), canvas, 3, "error icon, " + data.tag);
    }

    function test_libraryHighContrastRowContrast_data() {
        return [
            {
                tag: "dark",
                light: false
            },
            {
                tag: "light",
                light: true
            }
        ];
    }
    function test_libraryHighContrastRowContrast(data) {
        const panel = openLibraryPage(false, true);
        driver.setHighContrast(true, data.light);
        const hc = shell.uiContract;
        tryVerify(() => hc.highContrast);
        verify(waitForPolish(shell));
        const canvas = Qt.darker(hc.canvasColor, 1);
        const list = findChild(panel, "library-list");
        restRows();
        list.forceActiveFocus(Qt.TabFocusReason);
        // The current row, playing or gone or plain: the selection ground carries every text and icon.
        for (const entry of [
            {
                at: 0,
                id: "3"
            },
            {
                at: 1,
                id: "4"
            },
            {
                at: 2,
                id: "5"
            }
        ]) {
            list.currentIndex = entry.at;
            const current = libraryRow(panel, entry.id);
            tryVerify(() => current.highlighted);
            const ground = rowGround(current, canvas);
            // A missing file keeps the window ground: its disabled play button has none of its own.
            const expected = current.available ? Qt.darker(hc.selectionColor, 1) : Qt.darker(hc.hoverColor, 1);
            verify(Math.abs(ground.r - expected.r) + Math.abs(ground.g - expected.g) + Math.abs(ground.b - expected.b) < 0.01, "row " + entry.id + " ground, " + data.tag + ": " + ground + " vs " + expected);
            const names = ["track-row-title", "track-row-subtitle", "track-row-album", "track-row-duration"];
            if (!current.available)
                names.push("track-row-unavailable");
            for (const name of names) {
                const text = findChild(current, name);
                verify(text && text.visible, name);
                if (text.text.length > 0)
                    verifyContrast(Qt.color(text.color), ground, 4.5, name + " on the current row " + entry.id + ", " + data.tag);
            }
            const buttons = ["track-row-play", "track-row-enqueue", "track-row-more"];
            for (const name of buttons) {
                const button = findChild(current, name);
                if (!button.visible)
                    continue;
                const circle = findChild(button, "icon-button-background");
                const fill = circle.color.a > 0 ? composite(Qt.color(circle.color), ground, 1) : ground;
                verifyContrast(Qt.color(button.contentItem.children[0].color), fill, 3, name + " icon on the current row " + entry.id + ", " + data.tag);
            }
        }
        // The wave of the playing row, when the row is not current, sits on the canvas.
        const playingRow = libraryRow(panel, "3");
        tryVerify(() => !playingRow.highlighted);
        const wave = findChild(playingRow, "track-row-wave");
        verify(wave.visible);
        verifyContrast(Qt.color(wave.color), rowGround(playingRow, canvas), 3, "wave on the canvas, " + data.tag);
        verifyContrast(Qt.color(findChild(playingRow, "track-row-title").color), rowGround(playingRow, canvas), 4.5, "playing title on the canvas, " + data.tag);
    }

    function test_searchHighContrastCurrentRow_data() {
        return [
            {
                tag: "light",
                light: true
            },
            {
                tag: "dark",
                light: false
            }
        ];
    }
    function test_searchHighContrastCurrentRow(data) {
        const panel = openSearchPage(false);
        driver.setHighContrast(true, data.light);
        const hc = shell.uiContract;
        tryVerify(() => hc.highContrast);
        verify(waitForPolish(shell));
        restRows();
        const list = findChild(panel, "search-results");
        list.forceActiveFocus(Qt.TabFocusReason);
        const asked = searchRow(panel, "Zz9_-Yy8Xx7");
        const plain = searchRow(panel, "aB0-_Cd1EF2");
        // The current row of the focused list wears the system selection: every icon and text sits on it.
        for (const current of [plain, asked]) {
            list.currentIndex = current.number - 1;
            tryVerify(() => current.selected);
            const preview = findChild(current, "search-preview");
            const icon = preview.contentItem.children[0];
            verify(icon.visible);
            // The button carries its own canvas fill on the selection, so the icon is measured on that fill.
            verify(preview.hasFill, "preview fill, " + data.tag);
            verifyContrast(Qt.color(icon.color), Qt.color(preview.fillColor), 3, "youtube icon on the current row, " + data.tag);
        }
        const askedGround = composite(Qt.color(findChild(asked, "search-result-background").color), Qt.darker(hc.canvasColor, 1), 1);
        const requested = findChild(asked, "search-requested");
        verify(requested.visible);
        verifyContrast(Qt.color(findChild(requested, "feedback-text").color), askedGround, 4.5, "Pedido on the current row, " + data.tag);
        verifyContrast(Qt.color(findChild(requested, "feedback-icon").color), askedGround, 3, "Pedido icon on the current row, " + data.tag);
    }

    function test_searchResultContrast_data() {
        return themes();
    }
    function test_searchResultContrast(data) {
        const panel = openSearchPage(data.dark);
        const aurora = shell.uiContract;
        const canvas = Qt.darker(aurora.canvasColor, 1);
        const hover = composite(Qt.color(aurora.hoverColor), canvas, 1);
        restRows();
        const plain = searchRow(panel, "aB0-_Cd1EF2");
        const asked = searchRow(panel, "Zz9_-Yy8Xx7");
        tryVerify(() => Qt.colorEqual(searchGround(plain, canvas), canvas));
        for (const name of ["search-result-number", "search-result-title", "search-result-subtitle"]) {
            const text = findChild(plain, name);
            verify(text && text.visible && text.text.length > 0, name);
            verifyContrast(Qt.color(text.color), canvas, 4.5, name + " on the canvas, " + data.tag);
        }
        const mark = findChild(findChild(asked, "search-requested"), "feedback-text");
        verify(mark.visible);
        verifyContrast(Qt.color(mark.color), canvas, 4.5, "Pedido on the canvas, " + data.tag);
        const icon = findChild(plain, "search-preview").contentItem.children[0];
        verify(icon.visible);
        verifyContrast(Qt.color(icon.color), canvas, 3, "youtube icon on the canvas, " + data.tag);
        const badge = findChild(plain, "search-result-lyrics");
        const chip = findChild(badge, "chip-background");
        verifyContrast(Qt.color(findChild(badge, "chip-label").color), composite(Qt.color(chip.color), canvas, 1), 4.5, "badge text on the badge, " + data.tag);
        // The hovered row: the number and the subtitle turn primary.
        mouseMove(plain, plain.width / 2, plain.height / 2);
        tryVerify(() => Qt.colorEqual(searchGround(plain, canvas), hover));
        for (const name of ["search-result-number", "search-result-title", "search-result-subtitle"]) {
            verifyContrast(Qt.color(findChild(plain, name).color), hover, 4.5, name + " on the hover row, " + data.tag);
        }
        verify(Qt.colorEqual(findChild(plain, "search-result-subtitle").color, aurora.textPrimaryColor));
        verifyContrast(Qt.color(findChild(plain, "search-preview").contentItem.children[0].color), hover, 3, "youtube icon on the hover row, " + data.tag);
        mouseMove(asked, asked.width / 2, asked.height / 2);
        tryVerify(() => Qt.colorEqual(searchGround(asked, canvas), hover));
        verifyContrast(Qt.color(mark.color), hover, 4.5, "Pedido on the hover row, " + data.tag);
        restRows();
        // The link problems sit on the canvas of the page.
        mouseClick(findChild(panel, "search-mode-1"));
        const issue = findChild(findChild(panel, "search-link-issue-0"), "feedback-text");
        tryVerify(() => issue.visible);
        verify(Qt.colorEqual(issue.color, aurora.warningColor));
        verifyContrast(Qt.color(issue.color), canvas, 4.5, "link problem on the canvas, " + data.tag);
    }

    function test_playlistContrast_data() {
        return themes();
    }
    function test_playlistContrast(data) {
        const panel = openPlaylistsPage(data.dark);
        const aurora = shell.uiContract;
        const canvas = Qt.darker(aurora.canvasColor, 1);
        restRows();
        // The open list: the accent name and, as the light theme asks, the primary ink for the rest on the selection.
        const selected = playlistRow(panel, 0);
        verify(selected.highlighted);
        const selection = composite(Qt.color(selected.background.color), canvas, 1);
        verify(Qt.colorEqual(selected.background.color, aurora.selectionColor), "the open list sits on the selection");
        const selectedName = findChild(selected, "playlist-row-name");
        verify(Qt.colorEqual(selectedName.color, aurora.accentColor), "the open list's name is the accent");
        verifyContrast(Qt.color(selectedName.color), selection, 4.5, "open list name on the selection, " + data.tag);
        for (const name of ["playlist-row-meta", "playlist-row-room-text"]) {
            const text = findChild(selected, name);
            verify(text && text.visible && text.text.length > 0, name);
            verifyContrast(Qt.color(text.color), selection, 4.5, name + " on the selection, " + data.tag);
        }
        verifyContrast(Qt.color(findChild(selected, "playlist-row-room-icon").color), selection, 3, "room icon on the selection, " + data.tag);
        // Another list rests on the canvas.
        const other = playlistRow(panel, 1);
        verify(!other.highlighted);
        for (const name of ["playlist-row-name", "playlist-row-meta", "playlist-row-room-text"]) {
            const text = findChild(other, name);
            verify(text && text.visible && text.text.length > 0, name);
            verifyContrast(Qt.color(text.color), canvas, 4.5, name + " on the canvas, " + data.tag);
        }
        verifyContrast(Qt.color(findChild(other, "playlist-row-room-icon").color), canvas, 3, "room icon on the canvas, " + data.tag);
        // The missing file of the open list, on the card and on the hovered row, with the row buttons over it.
        const card = findChild(panel, "playlist-card");
        const surface = composite(Qt.color(card.color), canvas, 1);
        verify(Qt.colorEqual(card.color, aurora.surfaceColor), "the card is the surface");
        const gone = playlistEntry(panel, 1);
        tryVerify(() => !gone.available);
        tryVerify(() => !gone.actionsShown);
        const detail = findChild(gone, "playlist-entry-detail");
        verify(Qt.colorEqual(detail.color, aurora.warningColor));
        verifyContrast(Qt.color(detail.color), surface, 4.5, "missing file on the card, " + data.tag);
        mouseMove(gone, gone.width / 2, gone.height / 2);
        tryVerify(() => gone.actionsShown);
        const hover = composite(Qt.color(findChild(gone, "playlist-entry-background").color), surface, 1);
        verify(Qt.colorEqual(hover, composite(Qt.color(aurora.hoverColor), surface, 1)), "a hovered track sits on the hover color");
        verifyContrast(Qt.color(detail.color), hover, 4.5, "missing file on the hovered row, " + data.tag);
        verifyContrast(Qt.color(findChild(gone, "playlist-entry-number").color), hover, 4.5, "number on the hovered row, " + data.tag);
        for (const name of ["playlist-entry-up", "playlist-entry-down", "playlist-entry-more"]) {
            const button = findChild(gone, name);
            verify(button.visible && button.enabled, name);
            const circle = findChild(button, "icon-button-background");
            const fill = circle.color.a > 0 ? composite(Qt.color(circle.color), hover, 1) : hover;
            verifyContrast(Qt.color(button.contentItem.children[0].color), fill, 3, name + " icon on the hovered row, " + data.tag);
        }
        restRows();
        // The recovery notice: its text and its more button on the notice ground.
        playlistsFake.hasPendingChange = true;
        playlistsFake.canRetrySave = true;
        playlistsFake.statusText = "Não foi possível confirmar se a playlist foi salva. Tente salvar novamente ou recarregue do disco.";
        const notice = findChild(panel, "playlists-recovery");
        tryVerify(() => notice.visible);
        verify(waitForPolish(shell));
        const noticeGround = composite(Qt.color(notice.background.color), surface, 1);
        const more = findChild(notice, "playlists-recovery-more");
        verify(more.visible);
        const moreCircle = findChild(more, "icon-button-background");
        const moreFill = moreCircle.color.a > 0 ? composite(Qt.color(moreCircle.color), noticeGround, 1) : noticeGround;
        verifyContrast(Qt.color(more.contentItem.children[0].color), moreFill, 3, "recovery more icon on the notice, " + data.tag);
        verifyContrast(Qt.color(findChild(notice, "notice-text").color), noticeGround, 4.5, "recovery text on the notice, " + data.tag);
        playlistsFake.hasPendingChange = false;
        playlistsFake.canRetrySave = false;
        tryVerify(() => !notice.visible);
        // A refused deletion: the error line on the raised dialog.
        panel.requestDelete();
        const dialog = findChild(shell, "playlist-delete-dialog");
        tryCompare(dialog, "opened", true);
        // The actions row settles after the dialog opens.
        verify(waitForPolish(shell));
        mouseClick(findChild(dialog, "playlist-delete-dialog-confirm"));
        const error = findChild(dialog, "playlist-delete-dialog-error");
        tryVerify(() => error.visible);
        const raised = composite(Qt.color(dialog.background.color), canvas, 1);
        verifyContrast(Qt.color(findChild(error, "feedback-text").color), raised, 4.5, "dialog error on the raised surface, " + data.tag);
        verifyContrast(Qt.color(findChild(error, "feedback-icon").color), raised, 3, "dialog error icon on the raised surface, " + data.tag);
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
    }

    function test_playlistHighContrastSelection_data() {
        return [
            {
                tag: "dark",
                light: false
            },
            {
                tag: "light",
                light: true
            }
        ];
    }
    function test_playlistHighContrastSelection(data) {
        const panel = openPlaylistsPage(false);
        driver.setHighContrast(true, data.light);
        const hc = shell.uiContract;
        tryVerify(() => hc.highContrast);
        verify(waitForPolish(shell));
        restRows();
        const canvas = Qt.darker(hc.canvasColor, 1);
        // The open list wears the system selection: every text and the room icon sit on it.
        const selected = playlistRow(panel, 0);
        verify(selected.highlighted);
        const selection = composite(Qt.color(selected.background.color), canvas, 1);
        for (const name of ["playlist-row-name", "playlist-row-meta", "playlist-row-room-text"]) {
            const text = findChild(selected, name);
            verify(text && text.visible, name);
            verifyContrast(Qt.color(text.color), selection, 4.5, name + " on the high contrast selection, " + data.tag);
        }
        verifyContrast(Qt.color(findChild(selected, "playlist-row-room-icon").color), selection, 3, "room icon on the high contrast selection, " + data.tag);
        const other = playlistRow(panel, 1);
        for (const name of ["playlist-row-name", "playlist-row-meta", "playlist-row-room-text"])
            verifyContrast(Qt.color(findChild(other, name).color), canvas, 4.5, name + " on the high contrast canvas, " + data.tag);
    }

    function test_playlistHighContrastMissingCurrentEntry_data() {
        return [
            {
                tag: "dark",
                light: false
            },
            {
                tag: "light",
                light: true
            }
        ];
    }
    function test_playlistHighContrastMissingCurrentEntry(data) {
        const panel = openPlaylistsPage(false);
        driver.setHighContrast(true, data.light);
        const hc = shell.uiContract;
        tryVerify(() => hc.highContrast);
        verify(waitForPolish(shell));
        restRows();
        const canvas = Qt.darker(hc.canvasColor, 1);
        const surface = composite(Qt.color(findChild(panel, "playlist-card").color), canvas, 1);
        // The missing file is the current row of the focused track list: its warning ink and Localizar need a ground they read on.
        const list = findChild(panel, "playlist-entries");
        const gone = playlistEntry(panel, 1);
        tryVerify(() => !gone.available);
        list.currentIndex = 1;
        list.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => gone.cursorFocused);
        verify(waitForPolish(shell));
        const ground = composite(Qt.color(findChild(gone, "playlist-entry-background").color), surface, 1);
        for (const name of ["playlist-entry-number", "playlist-entry-title", "playlist-entry-detail"]) {
            const text = findChild(gone, name);
            verify(text && text.visible, name);
            verifyContrast(Qt.color(text.color), ground, 4.5, name + " on the missing current row, " + data.tag);
        }
        verifyContrast(Qt.color(findChild(gone, "playlist-entry-detail-icon").color), ground, 3, "warning icon on the missing current row, " + data.tag);
        const locate = findChild(gone, "playlist-entry-locate");
        verify(locate.visible);
        const locateGround = findChild(locate, "button-background");
        const fill = locateGround.color.a > 0 ? composite(Qt.color(locateGround.color), ground, 1) : ground;
        verifyContrast(Qt.color(findChild(locate, "button-label").color), fill, 4.5, "Localizar on the missing current row, " + data.tag);
        verifyContrast(Qt.color(findChild(locate, "button-icon").color), fill, 3, "Localizar icon on the missing current row, " + data.tag);
    }

    // Ouvir junto: the inks of the room cards, measured on the product tokens. The chips (anfitrião, bloqueada) on the
    // card and on their own selection-colored ground, the sync difference on the card, and a request on its card.
    function test_roomInksKeepContrast_data() {
        return themes();
    }
    function test_roomInksKeepContrast(data) {
        driver.setSystemAppearance(data.dark, true);
        const aurora = testProductUiContract; // qmllint disable unqualified
        tryCompare(aurora, "darkTheme", data.dark);
        compare(aurora.highContrast, false);
        const canvas = Qt.darker(aurora.canvasColor, 1);
        const card = composite(Qt.color(aurora.surfaceColor), canvas, 1);
        const chipGround = composite(Qt.color(aurora.selectionColor), card, 1);
        for (const name of ["accentColor", "errorColor"]) {
            verifyContrast(Qt.color(aurora[name]), card, 4.5, name + " chip on the card, " + data.tag);
            verifyContrast(Qt.color(aurora[name]), chipGround, 4.5, name + " chip on its ground, " + data.tag);
        }
        verifyContrast(Qt.color(aurora.textSecondaryColor), card, 4.5, "sync difference on the card, " + data.tag);
        const request = composite(Qt.color(aurora.selectionColor), canvas, 1);
        verifyContrast(Qt.color(aurora.textPrimaryColor), request, 4.5, "a request on its card, " + data.tag);
    }

    function test_profileRingsKeepContrast_data() {
        return themes();
    }
    // The ring of the chosen avatar is a state mark: 3:1 on the ground it is drawn on, the Settings card or the first-use dialog.
    function test_profileRingsKeepContrast(data) {
        driver.setSystemAppearance(data.dark, true);
        const aurora = testProductUiContract; // qmllint disable unqualified
        tryCompare(aurora, "darkTheme", data.dark);
        compare(aurora.highContrast, false);
        const canvas = Qt.darker(aurora.canvasColor, 1);
        for (const groundName of ["surfaceColor", "surfaceRaisedColor"]) {
            const picker = createTemporaryObject(avatarPickerComponent, shell.contentItem);
            verify(picker);
            verify(picker.avatarBackgroundColor !== undefined, "the picker takes the color of its ground");
            picker.avatarBackgroundColor = aurora[groundName];
            tryVerify(() => picker.itemAtIndex(3) !== null);
            const avatar = findChild(picker.itemAtIndex(3), "avatar-option-avatar");
            verify(avatar, "the option draws its avatar");
            verify(Qt.colorEqual(avatar.backgroundColor, aurora[groundName]), "the avatar is drawn on " + groundName);
            const ring = findChild(avatar, "avatar-selection-ring");
            verify(ring && ring.visible, "the chosen avatar has its ring");
            verify(Qt.colorEqual(ring.border.color, aurora.accentColor));
            const ground = composite(Qt.color(aurora[groundName]), canvas, 1);
            verifyContrast(Qt.color(ring.border.color), ground, 3, "chosen ring on " + groundName + ", " + data.tag);
            picker.destroy();
        }
    }

    function test_choiceRadioRingKeepsContrast_data() {
        return themes();
    }
    // The ring of an unchosen radio is the only mark that the row can be chosen: 3:1 on the raised surface of a dialog.
    function test_choiceRadioRingKeepsContrast(data) {
        driver.setSystemAppearance(data.dark, true);
        const aurora = testProductUiContract; // qmllint disable unqualified
        tryCompare(aurora, "darkTheme", data.dark);
        compare(aurora.highContrast, false);
        const list = createTemporaryObject(choiceListComponent, shell.contentItem);
        verify(list);
        tryVerify(() => list.rowAt(0) !== null);
        const ring = findChild(list.rowAt(0), "choice-radio");
        verify(ring, "the unchosen row draws its radio");
        verify(!findChild(list.rowAt(0), "choice-radio-dot").visible, "the first row is not chosen");
        const ground = composite(Qt.color(aurora.surfaceRaisedColor), Qt.darker(aurora.canvasColor, 1), 1);
        verifyContrast(Qt.color(ring.border.color), ground, 3, "unchosen radio ring on surfaceRaisedColor, " + data.tag);
    }

    function test_floatingNoticeBarSegmentKeepsContrast_data() {
        return themes();
    }
    // The moving segment is all an indeterminate bar shows: 3:1 on its track, laid over the raised surface.
    function test_floatingNoticeBarSegmentKeepsContrast(data) {
        driver.setSystemAppearance(data.dark, true);
        const aurora = testProductUiContract; // qmllint disable unqualified
        tryCompare(aurora, "darkTheme", data.dark);
        compare(aurora.highContrast, false);
        const notice = createTemporaryObject(floatingNoticeComponent, shell.contentItem);
        verify(notice);
        verify(Qt.colorEqual(notice.background.color, aurora.surfaceRaisedColor), "the notice is a raised surface");
        const bar = findChild(notice, "contrast-floating-notice-bar");
        verify(bar && bar.visible, "the bar shows while busy");
        const segment = findChild(bar, "floating-notice-bar-segment");
        verify(segment && segment.visible, "the bar draws its segment");
        const surface = composite(Qt.color(notice.background.color), Qt.darker(aurora.canvasColor, 1), 1);
        const track = composite(Qt.color(bar.color), surface, 1);
        verifyContrast(Qt.color(segment.color), track, 3, "bar segment on its track, " + data.tag);
    }

    function test_activityCardInksKeepContrast_data() {
        return themes();
    }
    function test_activityCardInksKeepContrast(data) {
        shell.destroy();
        shell = null;
        driver.resetLocalScenario();
        driver.setSystemAppearance(data.dark, true);
        activityJobs.clear();
        addActivityJob("waiting", "queued", "Aguardando", "");
        addActivityJob("broken", "failed", "Falhou", "O servidor recusou o pedido.");
        addActivityJob("done", "completed", "Concluído", "");
        shell = createTemporaryObject(activityShellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryVerify(() => testCase.shell.active);
        const aurora = shell.uiContract;
        compare(aurora.darkTheme, data.dark);
        mouseClick(findChild(shell, "downloads"));
        const panel = findChild(shell, "downloads-panel");
        tryCompare(panel, "opened", true);
        verify(waitForPolish(shell));
        const list = findChild(panel, "downloads-list");
        const card = function (index) {
            tryVerify(() => list.itemAtIndex(index) !== null);
            return list.itemAtIndex(index);
        };
        const canvas = Qt.darker(aurora.canvasColor, 1);
        // The card is the surface; its texts sit on it.
        const waiting = card(0);
        const background = findChild(waiting, "download-card-background");
        verify(Qt.colorEqual(background.color, aurora.surfaceColor), "a download is a card on the surface");
        const surface = composite(Qt.color(background.color), canvas, 1);
        verifyContrast(Qt.color(findChild(waiting, "download-status").color), surface, 4.5, "status on the card, " + data.tag);
        // The clock of a queued job, in the secondary ink, on its selection-colored circle.
        const circle = findChild(waiting, "download-state-icon");
        compare(circle.iconName, "clock");
        const clock = findChild(circle, "empty-icon");
        verify(Qt.colorEqual(clock.color, aurora.textSecondaryColor));
        verify(Qt.colorEqual(circle.color, aurora.selectionColor));
        verifyContrast(Qt.color(clock.color), composite(Qt.color(circle.color), surface, 1), 3, "clock on its circle, " + data.tag);
        const error = findChild(card(1), "download-error");
        verify(error.visible && error.text.length > 0);
        verifyContrast(Qt.color(error.color), surface, 4.5, "error on the card, " + data.tag);
        // The chips: their own selection-colored ground over the card.
        const done = card(2);
        for (const name of ["download-chip-ready", "download-chip-library-pending"]) {
            const chip = findChild(done, name);
            verify(chip && chip.visible, name);
            const chipGround = findChild(chip, "chip-background");
            verify(Qt.colorEqual(chipGround.color, aurora.selectionColor), name);
            const ground = composite(Qt.color(chipGround.color), surface, 1);
            verifyContrast(Qt.color(findChild(chip, "chip-label").color), ground, 4.5, name + " label, " + data.tag);
            verifyContrast(Qt.color(findChild(chip, "chip-icon").color), ground, 3, name + " icon, " + data.tag);
        }
        compare(findChild(done, "download-chip-ready").tone, AuroraChip.Success);
        compare(findChild(done, "download-chip-library-pending").tone, AuroraChip.Neutral);
    }
    // In high contrast the current card of the focused list wears the system selection: its action, on or off, keeps
    // its label readable on the ground actually painted beside it.
    function test_activityPrimaryKeepsContrastOnTheCurrentCardInHighContrast_data() {
        return [
            {
                tag: "cancel",
                state: "queued",
                cancel: true,
                enabled: true,
                text: "Cancelar"
            },
            {
                tag: "retry-off",
                state: "failed",
                cancel: false,
                enabled: false,
                text: "Tentar novamente"
            }
        ];
    }
    function test_activityPrimaryKeepsContrastOnTheCurrentCardInHighContrast(data) {
        shell.destroy();
        shell = null;
        driver.resetLocalScenario();
        driver.setSystemAppearance(false, true);
        driver.setHighContrast(true, false);
        activityJobs.clear();
        addActivityJob("first", data.state, "Estado", "");
        activityJobs.setProperty(0, "canCancel", data.cancel);
        shell = createTemporaryObject(activityShellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryVerify(() => testCase.shell.active);
        const hc = shell.uiContract;
        tryVerify(() => hc.highContrast);
        mouseClick(findChild(shell, "downloads"));
        const panel = findChild(shell, "downloads-panel");
        tryCompare(panel, "opened", true);
        const list = findChild(panel, "downloads-list");
        list.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(list, "activeFocus", true);
        tryVerify(() => list.currentItem !== null);
        const card = list.currentItem;
        tryVerify(() => card.cursorFocused);
        verify(Qt.colorEqual(findChild(card, "download-card-background").color, hc.selectionColor), "the current card wears the selection");
        const primary = findChild(card, "download-primary");
        verify(primary.visible);
        compare(primary.text, data.text);
        compare(primary.enabled, data.enabled);
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        // The ground inside the button, beside its label: what the label is actually read on.
        const background = findChild(primary, "button-background");
        const point = background.mapToItem(shell.contentItem, 5, background.height / 2);
        const ground = image.pixel(Math.round(point.x), Math.round(point.y));
        const label = findChild(primary, "button-label");
        verifyContrast(Qt.color(label.color), Qt.color(ground), 4.5, data.tag + " label on the current card");
        verifyContrast(Qt.color(findChild(card, "download-title").color), Qt.color(findChild(card, "download-card-background").color), 4.5, "title on the current card");
    }
}
