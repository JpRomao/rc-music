import QtQuick
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "LyricsVariants"
    when: windowShown
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    readonly property PlayerPresenter presenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property var backend: lyricsBackend
    property var shell
    SignalSpy {
        id: versionsChosen
        signalName: "chosen"
    }
    SignalSpy {
        id: versionsMore
        signalName: "moreRequested"
    }
    QtObject {
        id: lyricsBackend
        property string title: "Test song"
        property string artist: "Artist"
        property string album: "Test album"
        property int durationMs: 123000
        property string statusText: "Letra atual"
        property string currentLine: "<b>Service verse</b>"
        property string previousLine: ""
        property string nextLine: ""
        property string plainText: ""
        property bool hasSyncedLyrics: true
        property bool busy: false
        property bool canSearch: true
        property var onlineLyricsCandidates: []
        property int onlineCandidateIndex: -1
        readonly property int selectedOnlineLyricsCandidate: selectedVariantId.length === 0 ? onlineCandidateIndex : -1
        property string currentLyricsRevision: "local-1"
        property var variants: []
        property string selectedVariantId: ""
        property bool variantsBusy: false
        property bool variantsReady: true
        property string variantsStatusText: "Versões guardadas"
        property bool variantsCanEdit: true
        property bool variantsCanRetrySave: false
        property bool variantsHasPendingChange: false
        property bool canSaveCurrentLyrics: true
        property bool canGenerateRomaji: false
        property string romajiSourceRevision: ""
        property string romajiStatusText: ""
        signal romajiDraftReady(string token, string content)
        property bool queueVariantAvailable: true
        property string queuedToken: ""
        property string queuedVariantStatusText: ""
        property bool queuedManagerBusy: false
        property bool queuedManagerCanEdit: true
        property bool queuedManagerSearchAvailable: true
        property var queuedLyricsMetadata: ({})
        property string queuedManagerStatus: "Versões da faixa na fila"
        property var queuedManagerVariants: []
        property var openQueuedManager: null
        property var closeQueuedManager: null
        property var prepareQueuedVariantEdit: null
        property var removeQueuedVariant: null
        property var queuedRomajiSource: null
        property var generateQueuedRomaji: null
        property bool recordingSearchBusy: false
        property string recordingSearchStatus: ""
        property string recordingSearchRevision: "matches-7"
        property var recordingCandidates: []
        property bool canSaveRecording: true
        property string pendingRecordingSaveRevision: ""
        property bool failRecordingSave: false
        // The backend refuses the next saves of the version form, without recording them.
        property bool rejectSaves: false
        property var calls: []
        signal importedVariantLrc(string token, string name, string content)
        function record(action, args) {
            calls = calls.concat([
                {
                    action: action,
                    args: args
                }
            ]);
            return true;
        }
        function search(title, artist) {
            return record("search", [title, artist]);
        }
        function searchRecordings(title, artist, album, durationMs) {
            recordingSearchBusy = true;
            return record("searchRecordings", [title, artist, album, durationMs]);
        }
        function searchQueuedRecordings(token, title, artist, album, durationMs) {
            recordingSearchBusy = true;
            return record("searchQueuedRecordings", [token, title, artist, album, durationMs]);
        }
        function previewRecording(index, format, revision) {
            return index === 0 && format === 1 && revision === recordingSearchRevision ? "<i>Text preview</i>" : "";
        }
        function saveManagedRecording(index, format, name, revision) {
            variantsStatusText = "Versão da letra salva.";
            return record("saveManagedRecording", [index, format, name, revision]);
        }
        function saveQueuedRecording(token, index, format, name, revision) {
            variantsHasPendingChange = failRecordingSave;
            variantsCanRetrySave = failRecordingSave;
            pendingRecordingSaveRevision = failRecordingSave ? revision : "";
            queuedManagerStatus = failRecordingSave ? "A gravação falhou." : "Versão da letra salva.";
            return record("saveQueuedRecording", [token, index, format, name, revision]);
        }
        function retryRecordingSave(revision) {
            if (revision !== pendingRecordingSaveRevision)
                return false;
            queuedManagerStatus = "Versão da letra salva.";
            pendingRecordingSaveRevision = "";
            variantsHasPendingChange = false;
            variantsCanRetrySave = false;
            return record("retryRecordingSave", [revision]);
        }
        function cancelRecordingSearch() {
            recordingSearchBusy = false;
            recordingCandidates = [];
            record("cancelSearchRecordings", []);
        }
        function selectVariant(id) {
            selectedVariantId = id;
            currentLine = id === "off" ? "" : id === "9007199254740993" ? "Romanized verse" : (id.length ? "日本語の行" : "<b>Service verse</b>");
            hasSyncedLyrics = id !== "off";
            return record("select", [id]);
        }
        function selectOnlineLyricsCandidate(index) {
            onlineCandidateIndex = index;
            currentLyricsRevision = "online-" + index;
            hasSyncedLyrics = index === 0;
            currentLine = hasSyncedLyrics ? "Letra sincronizada" : "";
            plainText = hasSyncedLyrics ? "Letra sincronizada" : "<b>Outra letra</b>";
            return record("selectOnline", [index]);
        }
        function addVariant(name, language, script, source, kind, content, generated) {
            if (rejectSaves)
                return false;
            return record("add", [name, language, script, source, kind, content, generated]);
        }
        function prepareQueuedVariant(occurrenceId) {
            record("prepareQueued", [occurrenceId]);
            queuedToken = "opaque-variant-token";
            return queuedToken;
        }
        function addQueuedVariant(token, name, language, script, source, kind, content, generated) {
            if (rejectSaves || token.length === 0 || token !== queuedToken)
                return false;
            queuedToken = "";
            variantsHasPendingChange = true;
            variantsBusy = true;
            queuedVariantStatusText = "Salvando versão da letra…";
            return record("addQueued", [token, name, language, script, source, kind, content, generated]);
        }
        function cancelQueuedVariant(token) {
            if (token.length > 0 && token === queuedToken) {
                queuedToken = "";
                record("cancelQueued", [token]);
            }
        }
        function saveCurrentLyrics(name, language, script, kind, revision) {
            return record("saveCurrent", [name, language, script, kind, selectedOnlineLyricsCandidate, revision]);
        }
        function generateRomaji() {
            record("generateRomaji", []);
            return "romaji-token";
        }
        function saveRomaji(token, name, content) {
            if (rejectSaves)
                return false;
            return record("saveRomaji", [token, name, content]);
        }
        function discardRomaji(token) {
            record("discardRomaji", [token]);
        }
        function removeVariant(id) {
            return record("remove", [id]);
        }
        function prepareVariantEdit(id) {
            record("prepareEdit", [id]);
            const variant = variants.find(row => row.id === id);
            return variant ? Object.assign({}, variant, {
                token: "edit-" + id,
                content: "[00:01.00]Saved verse",
                synchronized: true
            }) : {};
        }
        function saveVariantEdit(token, name, language, script, kind, content, asNew, editTiming) {
            if (rejectSaves)
                return false;
            return record("saveEdit", [token, name, language, script, kind, content, asNew, editTiming]);
        }
        function cancelVariantEdit(token) {
            record("cancelEdit", [token]);
        }
        function importVariantLrc(file, track, token) {
            return record("importLrc", [file.toString(), track, token]);
        }
        function retryVariantsSave() {
            return record("retry", []);
        }
        function reloadVariants() {
            return record("reload", []);
        }
    }
    Component {
        id: shellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testCase.presenter
            lyrics: testCase.backend
        }
    }
    // The product contract, which follows the theme preference of the local presenter: the captures need the dark theme.
    Component {
        id: productShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testCase.presenter
            lyrics: testCase.backend
        }
    }
    function init() {
        driver.resetLocalScenario();
        backend.title = "Test song";
        backend.artist = "Artist";
        backend.openQueuedManager = null;
        backend.closeQueuedManager = null;
        backend.queuedRomajiSource = null;
        backend.generateQueuedRomaji = null;
        backend.prepareQueuedVariantEdit = null;
        backend.removeQueuedVariant = null;
        backend.currentLine = "<b>Service verse</b>";
        backend.hasSyncedLyrics = true;
        backend.plainText = "";
        backend.onlineLyricsCandidates = [];
        backend.onlineCandidateIndex = -1;
        backend.currentLyricsRevision = "local-1";
        backend.variantsBusy = false;
        backend.variantsReady = true;
        backend.variantsCanEdit = true;
        backend.variantsCanRetrySave = false;
        backend.variantsHasPendingChange = false;
        backend.variantsStatusText = "Versões guardadas";
        backend.queueVariantAvailable = true;
        backend.queuedToken = "";
        backend.queuedVariantStatusText = "";
        backend.queuedManagerCanEdit = true;
        backend.queuedManagerSearchAvailable = true;
        backend.queuedLyricsMetadata = {};
        backend.queuedManagerStatus = "Versões da faixa na fila";
        backend.recordingSearchBusy = false;
        backend.recordingCandidates = [];
        backend.pendingRecordingSaveRevision = "";
        backend.failRecordingSave = false;
        backend.rejectSaves = false;
        backend.canSaveCurrentLyrics = true;
        backend.canGenerateRomaji = false;
        backend.romajiSourceRevision = "";
        backend.romajiStatusText = "";
        backend.selectedVariantId = "";
        backend.variants = [
            {
                id: "1",
                name: "<b>日本語 Original</b>",
                language: "ja",
                script: "Jpan",
                source: "<i>Local source</i>",
                kind: "original",
                generated: false,
                synchronized: true
            },
            {
                id: "9007199254740993",
                name: "Romaji",
                language: "ja",
                script: "Latn",
                source: "User",
                kind: "romanized",
                generated: true,
                synchronized: false
            }
        ];
        backend.calls = [];
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
        driver.enqueueLocalSelection(["C:/Music/lyrics-variants.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
    }
    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        wait(0);
        driver.resetLocalScenario();
    }
    function openManagerSearch() {
        // The queue menu hands the request over when it has closed, so the manager appears a moment later.
        tryVerify(function () {
            const found = findChild(shell, "lyrics-variant-search-lrclib");
            return found && found.visible && found.enabled;
        }, 5000, "Versões da letra oferece busca no LRCLIB");
        const panel = findChild(shell, "lyrics-variants-panel");
        tryCompare(panel, "opened", true);
        verify(waitForPolish(shell));
        const action = findChild(shell, "lyrics-variant-search-lrclib");
        mouseClick(action);
        const dialog = findChild(shell, "lyrics-query-dialog");
        tryCompare(dialog, "opened", true);
        return dialog;
    }
    function showRecordingForManager() {
        backend.recordingSearchBusy = false;
        backend.recordingCandidates = [
            {
                id: "9",
                title: "Match 1",
                artist: "Result artist",
                durationMs: 123000,
                album: "Result album",
                formats: [
                    {
                        label: "Sincronizada"
                    },
                    {
                        label: "Texto simples"
                    }
                ]
            }
        ];
        const recording = findChild(shell, "lyrics-recording-choice");
        tryVerify(() => recording.visible && recording.rows.length === 1);
        compare(recording.rows[0].title, "Match 1 · Result artist · Result album");
        recording.chosen(0, recording.rows[0].key);
        compare(recording.selectedKey, recording.rows[0].key);
        const format = findChild(shell, "lyrics-recording-format");
        tryCompare(format, "visible", true);
        compare(format.currentIndex, -1);
        format.select(1);
        compare(format.currentIndex, 1);
        const preview = findChild(shell, "lyrics-recording-preview");
        compare(preview.text, "<i>Text preview</i>");
        compare(preview.textFormat, Text.PlainText);
    }
    function test_currentManagerOffersExplicitLrclibPreviewAndSaveOnly() {
        const manager = openPanel();
        const dialog = openManagerSearch();
        compare(backend.calls.length, 0);
        compare(findChild(shell, "lyrics-query-title").text, "Test song");
        compare(findChild(shell, "lyrics-query-album").text, "Test album");
        compare(findChild(shell, "lyrics-query-duration").text, "123");
        mouseClick(findChild(shell, "lyrics-query-submit"));
        compare(lastCall("searchRecordings").args, ["Test song", "Artist", "Test album", 123000]);
        showRecordingForManager();
        verify(!findChild(shell, "lyrics-recording-use").visible);
        compare(backend.calls.length, 1);
        mouseClick(findChild(shell, "lyrics-recording-save"));
        compare(lastCall("saveManagedRecording").args, [0, 1, "Match 1", "matches-7"]);
        compare(backend.currentLine, "<b>Service verse</b>");
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "opened", false);
        tryCompare(manager, "opened", true);
        tryCompare(findChild(shell, "lyrics-variant-search-lrclib"), "activeFocus", true);
    }
    // The recordings list lies over the versions list: a click or a right click on a recording stays in the search.
    function test_clickingARecordingLeavesTheVersionsBelowAlone() {
        openPanel();
        const dialog = openManagerSearch();
        mouseClick(findChild(shell, "lyrics-query-submit"));
        backend.recordingSearchBusy = false;
        backend.recordingCandidates = [1, 2, 3].map(number => ({
                    id: String(number),
                    title: "Match " + number,
                    artist: "Result artist",
                    durationMs: 123000,
                    album: "",
                    formats: [
                        {
                            label: "Sincronizada",
                            synchronized: true
                        }
                    ]
                }));
        const recordings = findChild(shell, "lyrics-recording-choice");
        tryVerify(() => recordings.visible && recordings.rows.length === 3);
        verify(waitForPolish(shell));
        const versions = findChild(shell, "lyrics-variants-list");
        let overVersions = 0;
        for (let index = 0; index < 3; ++index) {
            tryVerify(() => recordings.rowAt(index) !== null);
            const row = recordings.rowAt(index);
            if (versions.contains(versions.mapFromItem(row, row.width / 2, row.height / 2)))
                ++overVersions;
            mouseClick(row);
            compare(recordings.selectedKey, recordings.rows[index].key);
            mouseClick(row, row.width / 2, row.height / 2, Qt.RightButton);
            verify(!findChild(shell, "lyrics-variant-row-menu").visible, "the right click opens no menu below");
        }
        verify(overVersions > 0, "a recording lies over the versions list");
        compare(backend.calls.filter(call => call.action === "select").length, 0);
        compare(backend.selectedVariantId, "");
        verify(dialog.opened);
    }
    // The deepest visible item of `item` under a point of `item`; a clipping item hides what lies outside it.
    function deepestAt(item, x, y) {
        const inside = item.contains(Qt.point(x, y));
        if (item.clip && !inside)
            return null;
        // Paint order: by z, then by place among the children.
        const children = Array.from(item.children).map((child, index) => ({
                    child: child,
                    index: index
                })).sort((a, b) => a.child.z - b.child.z || a.index - b.index).map(entry => entry.child);
        for (let index = children.length - 1; index >= 0; --index) {
            const child = children[index];
            if (!child.visible || child.opacity === 0)
                continue;
            const local = item.mapToItem(child, x, y);
            const found = deepestAt(child, local.x, local.y);
            if (found)
                return found;
        }
        return inside ? item : null;
    }
    // True when `item` or one of its ancestors up to `top` takes the keyboard focus: a control, not padding or a label.
    function inControl(item, top) {
        for (let node = item; node && node !== top; node = node.parent) {
            if (node.activeFocusOnTab || (node.focusPolicy !== undefined && node.focusPolicy !== Qt.NoFocus))
                return true;
        }
        return false;
    }
    function clipOf(item) {
        let node = item.parent;
        while (node && !node.clip)
            node = node.parent;
        return node;
    }
    // A point of the stacked dialog, in its overlay, that lies over a shown row of the versions list and lands on an
    // item `wanted` accepts.
    function pointOverVersions(dialog, wanted) {
        const versions = findChild(shell, "lyrics-variants-list");
        const viewport = clipOf(versions);
        const box = dialog.contentItem.parent;
        const overlay = dialog.parent;
        for (let index = 0; index < versions.count; ++index) {
            const row = versions.rowAt(index);
            if (!row)
                continue;
            for (let y = 1; y < row.height; y += 2) {
                for (let x = 1; x < row.width; x += 4) {
                    const point = row.mapToItem(overlay, x, y);
                    if (!versions.contains(versions.mapFromItem(overlay, point.x, point.y)) || !viewport.contains(viewport.mapFromItem(overlay, point.x, point.y)))
                        continue;
                    const local = box.mapFromItem(overlay, point.x, point.y);
                    if (!box.contains(local))
                        continue;
                    const item = deepestAt(box, local.x, local.y);
                    if (item && wanted(item, box))
                        return point;
                }
            }
        }
        return null;
    }
    // A left click, and a right one unless `leftOnly`, at `point` of the stacked dialog choose nothing below and open
    // no version menu. A field keeps its right click for its own edit menu.
    function clickLeavesVersionsAlone(dialog, point, what, leftOnly) {
        verify(point, what + " lies over a version row");
        const versions = findChild(shell, "lyrics-variants-list");
        const selected = versions.selectedKey;
        const variant = backend.selectedVariantId;
        versionsChosen.target = versions;
        versionsChosen.clear();
        versionsMore.target = versions;
        versionsMore.clear();
        mouseClick(dialog.parent, point.x, point.y);
        if (!leftOnly)
            mouseClick(dialog.parent, point.x, point.y, Qt.RightButton);
        verify(waitForPolish(shell));
        compare(versionsChosen.count, 0, what + ": no version is chosen below");
        compare(versionsMore.count, 0, what + ": no version menu is asked for below");
        verify(!findChild(shell, "lyrics-variant-row-menu").visible, what + ": no version menu opens below");
        compare(versions.selectedKey, selected, what + ": the marked version stays");
        compare(backend.selectedVariantId, variant, what + ": the version in use stays");
        compare(backend.calls.filter(call => call.action === "select").length, 0, what + ": nothing is selected below");
        verify(dialog.opened, what + ": the stacked dialog stays open");
    }
    function isText(item, box) {
        return item.text !== undefined && String(item.text).length > 0 && !inControl(item, box);
    }
    function isPadding(item, box) {
        return item.text === undefined && !inControl(item, box);
    }
    // The search lies over the versions list: a click on its hint, a label, its padding or a format stays in it.
    function test_clickingTheSearchLeavesTheVersionsBelowAlone() {
        shell.height = 900;
        openPanel();
        const dialog = openManagerSearch();
        mouseClick(findChild(shell, "lyrics-query-submit"));
        backend.recordingSearchBusy = false;
        backend.recordingCandidates = [
            {
                id: "9",
                title: "Match 1",
                artist: "Result artist",
                durationMs: 123000,
                album: "Result album",
                formats: [
                    {
                        label: "Sincronizada"
                    },
                    {
                        label: "Texto simples"
                    }
                ]
            }
        ];
        const recordings = findChild(shell, "lyrics-recording-choice");
        tryVerify(() => recordings.visible && recordings.rows.length === 1);
        recordings.chosen(0, recordings.rows[0].key);
        const hint = findChild(shell, "lyrics-recording-hint");
        const format = findChild(shell, "lyrics-recording-format");
        tryVerify(() => hint.visible && format.visible);
        verify(waitForPolish(shell));
        clickLeavesVersionsAlone(dialog, pointOverVersions(dialog, item => item === hint), "the hint");
        clickLeavesVersionsAlone(dialog, pointOverVersions(dialog, (item, box) => isText(item, box) && item.text === "Formato da letra"), "the format label");
        clickLeavesVersionsAlone(dialog, pointOverVersions(dialog, isPadding), "the padding");
        const option = findChild(format, "lyrics-recording-format-1");
        clickLeavesVersionsAlone(dialog, pointOverVersions(dialog, item => dialog.contains(option, item)), "a format option");
        compare(format.currentIndex, 1);
        const preview = findChild(shell, "lyrics-recording-preview");
        tryVerify(() => preview.visible);
        verify(waitForPolish(shell));
        clickLeavesVersionsAlone(dialog, pointOverVersions(dialog, item => dialog.contains(preview, item) && inControl(item, dialog.contentItem.parent)), "the preview", true);
    }
    // The version form lies over the versions list: a click on a label or its padding stays in it.
    function test_clickingTheVersionFormLeavesTheVersionsBelowAlone() {
        openAddForm();
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "opened", true);
        clickLeavesVersionsAlone(form, pointOverVersions(form, isText), "a label");
        clickLeavesVersionsAlone(form, pointOverVersions(form, isPadding), "the padding");
        clickLeavesVersionsAlone(form, pointOverVersions(form, inControl), "a field", true);
    }
    function test_queueManagerSearchSurvivesPlaybackAdvanceAndRetryDoesNotQueryAgain() {
        backend.queuedLyricsMetadata = {
            title: "Título oficial",
            artist: "Artista da faixa",
            album: "Álbum original",
            durationMs: 123000
        };
        backend.openQueuedManager = occurrence => {
            backend.record("openManager", [occurrence]);
            return "queue-manager";
        };
        const menu = openQueueVariantMenu();
        menu.action.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const manager = findChild(shell, "lyrics-variants-panel");
        tryCompare(manager, "visible", true);
        const dialog = openManagerSearch();
        compare(lastCall("openManager").args[0], menu.target);
        verify(menu.title !== "Título oficial");
        compare(findChild(shell, "lyrics-query-title").text, "Título oficial");
        compare(findChild(shell, "lyrics-query-artist").text, "Artista da faixa");
        mouseClick(findChild(shell, "lyrics-query-submit"));
        compare(lastCall("searchQueuedRecordings").args, ["queue-manager", "Título oficial", "Artista da faixa", "Álbum original", 123000]);
        const previous = presenter.currentOccurrenceId;
        driver.publishLocalSourceUnavailable();
        tryVerify(() => presenter.currentOccurrenceId !== previous && presenter.currentOccurrenceId !== menu.target);
        driver.publishLocalReady();
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        tryCompare(dialog, "opened", true);
        showRecordingForManager();
        verify(!findChild(shell, "lyrics-recording-use").visible);
        backend.failRecordingSave = true;
        mouseClick(findChild(shell, "lyrics-recording-save"));
        compare(lastCall("saveQueuedRecording").args, ["queue-manager", 0, 1, "Match 1", "matches-7"]);
        const retry = findChild(shell, "lyrics-recording-retry-save");
        tryCompare(retry, "visible", true);
        verify(!findChild(shell, "lyrics-recording-choice").enabled);
        mouseClick(retry);
        compare(lastCall("retryRecordingSave").args, ["matches-7"]);
        verify(!retry.visible);
        verify(findChild(shell, "lyrics-recording-choice").enabled);
        backend.variantsCanRetrySave = true;
        backend.pendingRecordingSaveRevision = "unrelated-write";
        verify(!retry.visible);
        compare(backend.calls.filter(call => call.action === "searchQueuedRecordings").length, 1);
        compare(backend.currentLine, "<b>Service verse</b>");
        backend.queuedManagerSearchAvailable = false;
        tryCompare(dialog, "opened", false);
        tryCompare(manager, "opened", true);
        verify(!findChild(shell, "lyrics-variant-search-lrclib").enabled);
    }
    function test_queueSearchLeavesMissingTagsBlankUntilEdited() {
        backend.openQueuedManager = () => "untagged-manager";
        const menu = openQueueVariantMenu();
        menu.action.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const dialog = openManagerSearch();
        const title = findChild(shell, "lyrics-query-title");
        const artist = findChild(shell, "lyrics-query-artist");
        const submit = findChild(shell, "lyrics-query-submit");
        verify(dialog.opened);
        compare(title.text, "");
        compare(artist.text, "");
        verify(!submit.enabled);
        title.text = "Título informado";
        artist.text = "Artista informado";
        mouseClick(submit);
        compare(lastCall("searchQueuedRecordings").args, ["untagged-manager", "Título informado", "Artista informado", "", 0]);
    }
    function openPanel() {
        const lyricsPanel = findChild(shell, "lyrics-panel");
        verify(lyricsPanel.variantsAvailable, "Versions must be available for a variants backend");
        // The real entry point: the player's lyrics button opens the drawer, whose toolbar opens the versions.
        const reader = findChild(shell, "lyrics-reader");
        if (!reader.visible) {
            const player = findChild(shell, "player-lyrics");
            tryVerify(() => player.enabled);
            mouseClick(player);
            tryCompare(reader, "opened", true);
        }
        const versions = findChild(shell, "lyrics-drawer-versions");
        tryVerify(() => versions.visible && versions.enabled);
        // The toolbar lays out on the next frame: the romaji button must have left the first button's place.
        const more = findChild(shell, "lyrics-drawer-more");
        tryVerify(() => !more.visible || more.mapToItem(reader.contentItem, 0, 0).x > versions.mapToItem(reader.contentItem, 0, 0).x);
        mouseClick(versions);
        const panel = findChild(shell, "lyrics-variants-panel");
        verify(panel);
        tryCompare(panel, "opened", true);
        verify(waitForPolish(shell));
        return panel;
    }
    function rowAt(index) {
        const list = findChild(shell, "lyrics-variants-list");
        verify(list);
        list.positionViewAtIndex(index, ListView.Contain);
        verify(waitForPolish(shell));
        tryVerify(function () {
            return list.rowAt(index) !== null;
        });
        return list.rowAt(index);
    }
    function menuItem(menu, name) {
        for (let index = 0; index < menu.count; ++index) {
            const entry = menu.itemAt(index);
            if (entry && entry.objectName === name)
                return entry;
        }
        return null;
    }
    function moreMenu() {
        const menu = findChild(shell, "lyrics-variants-more-menu");
        verify(menu, "the versions have a more menu");
        return menu;
    }
    // The ⋯ beside Adicionar versão, then one of its items; the item acts once the menu has closed.
    function openMoreMenu() {
        const more = findChild(shell, "lyrics-variant-more");
        tryVerify(() => more.visible && more.enabled);
        // The ⋯ may have just appeared: click it once the row of actions is laid out.
        verify(waitForPolish(shell));
        mouseClick(more);
        const menu = moreMenu();
        tryCompare(menu, "opened", true);
        return menu;
    }
    function chooseMoreAction(name) {
        const menu = openMoreMenu();
        const item = menuItem(menu, name);
        verify(item, name);
        tryVerify(() => item.visible && item.enabled, 5000, name + " is available");
        mouseClick(item);
        tryCompare(menu, "visible", false);
    }
    // The ⋯ of a version shows with the pointer over its row.
    function openRowMenu(index) {
        const row = rowAt(index);
        verify(row.moreButton, "row " + index + " has more actions");
        mouseMove(row, row.width / 2, row.height / 2);
        tryCompare(row.moreButton, "visible", true);
        mouseClick(row.moreButton);
        const menu = findChild(shell, "lyrics-variant-row-menu");
        verify(menu, "the versions have a row menu");
        tryCompare(menu, "opened", true);
        return menu;
    }
    function chooseRowAction(index, name) {
        const menu = openRowMenu(index);
        const item = menuItem(menu, name);
        verify(item && item.visible && item.enabled, name);
        mouseClick(item);
        tryCompare(menu, "visible", false);
    }
    function openedConfirmation() {
        const confirmation = findChild(shell, "lyrics-variant-confirm");
        verify(confirmation);
        tryCompare(confirmation, "opened", true);
        return confirmation;
    }
    function inConfirmation(confirmation, name) {
        const found = findChild(confirmation.contentItem, name);
        verify(found, name);
        return found;
    }
    function findByText(item, text) {
        if (!item)
            return null;
        if (item.text === text && item.visible)
            return item;
        for (let index = 0; index < item.children.length; ++index) {
            const found = findByText(item.children[index], text);
            if (found)
                return found;
        }
        return null;
    }
    function lastCall(action) {
        verify(backend.calls.length > 0);
        const call = backend.calls[backend.calls.length - 1];
        compare(call.action, action);
        return call;
    }
    function openAddForm() {
        openPanel();
        mouseClick(findChild(shell, "lyrics-variant-add"));
        tryCompare(findChild(shell, "lyrics-variant-form"), "visible", true);
        verify(waitForPolish(shell));
    }
    function openQueueVariantMenu() {
        driver.enqueueLocalSelection(["C:/Music/Segunda.flac", "C:/Music/日本語.flac"]);
        verify(presenter.addAudio());
        const list = findChild(shell, "queue-list");
        tryCompare(list, "count", 3);
        tryCompare(presenter, "selectingAudioFiles", false);
        shell.requestActivate();
        tryCompare(shell, "active", true);
        shell.setQueueOpen(true);
        tryCompare(list, "visible", true);
        wait(0);
        list.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(list, "activeFocus", true);
        list.currentIndex = 2;
        list.positionViewAtIndex(2, ListView.Contain);
        list.forceLayout();
        const target = list.currentItem.occurrenceId;
        const title = list.currentItem.title;
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Menu);
        tryCompare(findChild(shell, "queue-row-menu"), "opened", true);
        const action = findChild(shell, "queue-menu-add-lyrics-variant");
        verify(action && action.visible, "Queue row menu must offer a lyric variant");
        return {
            list: list,
            target: target,
            title: title,
            action: action
        };
    }
    function activateQueuedVariantAction(menu) {
        verify(menu.action.enabled);
        menu.action.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "visible", true);
        tryCompare(findChild(shell, "lyrics-variant-name-input"), "activeFocus", true);
        compare(lastCall("prepareQueued").args[0], menu.target);
        return form;
    }
    function showOnlineCandidates() {
        backend.onlineLyricsCandidates = [
            {
                index: 0,
                label: "Sincronizada"
            },
            {
                index: 1,
                label: "Texto simples"
            }
        ];
        backend.onlineCandidateIndex = 0;
        backend.currentLyricsRevision = "online-0";
        backend.plainText = "Letra sincronizada";
    }
    function chooseOnlineCandidate(choice, index) {
        choice.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(choice, "activeFocus", true);
        keyClick(Qt.Key_Space);
        tryCompare(choice.popup, "opened", true);
        keyClick(Qt.Key_Home);
        if (index === 1)
            keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Return);
        tryCompare(choice.popup, "visible", false);
        compare(lastCall("selectOnline").args[0], index);
    }
    function test_verseLineShowsPendingChangeAndReview() {
        backend.variantsHasPendingChange = true;
        backend.variantsBusy = false;
        backend.variantsStatusText = "Salvando versão da letra…";
        const status = findChild(shell, "lyrics-line-status");
        const review = findChild(shell, "lyrics-line-review");
        tryVerify(() => status.visible && review.visible);
        compare(status.text, "Salvando versão da letra…");
        compare(review.text, "Revisar alterações");
        compare(review.Accessible.name, "Revisar alterações não salvas da letra");
        verify(!findChild(shell, "lyrics-line-open").visible, "the notice has precedence over the verse");
        mouseClick(review);
        tryCompare(findChild(shell, "lyrics-variants-panel"), "visible", true);
        backend.variantsHasPendingChange = false;
        backend.variantsStatusText = "Versões guardadas";
        findChild(shell, "lyrics-variants-panel").close();
        tryVerify(() => findChild(shell, "lyrics-line-open").visible);
        tryCompare(findChild(shell, "lyrics-line-open"), "activeFocus", true);
    }
    function test_compactVerseLineKeepsTheNoticeAndItsReviewButton() {
        shell.width = 720;
        shell.height = 520;
        tryCompare(shell.contentItem, "width", 720);
        backend.variantsHasPendingChange = true;
        backend.variantsBusy = false;
        backend.variantsStatusText = "Salvando versão da letra…";
        const line = findChild(shell, "lyrics-line");
        const status = findChild(shell, "lyrics-line-status");
        const review = findChild(shell, "lyrics-line-review");
        tryVerify(() => status.visible && review.visible);
        verify(waitForPolish(shell));
        compare(line.height, 40);
        compare(status.text, "Salvando versão da letra…");
        compare(review.text, "Revisar alterações");
        compare(review.Accessible.name, "Revisar alterações não salvas da letra");
        const open = findChild(shell, "lyrics-line-open");
        verify(!open || !open.visible, "the notice has precedence over the verse");
        verify(!findChild(shell, "lyrics-line-current").visible);
        const corner = review.mapToItem(line, review.width, review.height);
        verify(corner.x <= line.width && corner.y <= line.height, "the review button stays inside the compact line");
        const statusEdge = status.mapToItem(line, status.width, 0);
        verify(statusEdge.x <= review.mapToItem(line, 0, 0).x + 1, "the status does not run under the button");
        mouseClick(review);
        tryCompare(findChild(shell, "lyrics-variants-panel"), "visible", true);
    }
    function test_queuedFeedbackNoticeShowsWithoutAPendingChange() {
        shell.width = 1280;
        shell.height = 800;
        tryCompare(shell.contentItem, "width", 1280);
        const panel = findChild(shell, "lyrics-panel");
        verify(!panel.variantsPending);
        backend.queuedVariantStatusText = "Versão da letra salva.";
        panel.queuedSaveFeedback = true;
        const status = findChild(shell, "lyrics-line-status");
        tryVerify(() => status.visible);
        compare(status.text, "Versão da letra salva.");
        verify(!findChild(shell, "lyrics-line-review").visible, "nothing to review without a pending change");
        const open = findChild(shell, "lyrics-line-open");
        verify(!open || !open.visible, "the notice has precedence over the verse");
        compare(findChild(shell, "lyrics-line").height, 48);
        compare(panel.lineEntryItem, null);
        panel.queuedSaveFeedback = false;
        tryVerify(() => findChild(shell, "lyrics-line-open").visible);
        verify(!status.visible);
    }
    function test_openingDoesNotSaveSearchOrChangePlaybackAndUsesPlainText() {
        const state = presenter.playbackState;
        const current = presenter.currentOccurrenceId;
        const panel = openPanel();
        compare(backend.calls.length, 0);
        compare(presenter.playbackState, state);
        compare(presenter.currentOccurrenceId, current);
        compare(shell.windowShortcutsEnabled, false);
        // The Aurora dialog is a Dialog in the native accessibility tree, named by its heading.
        const dialogAccessible = driver.accessibleSnapshot(panel.contentItem.parent);
        verify(dialogAccessible.valid);
        compare(dialogAccessible.role, Accessible.Dialog);
        const heading = findChild(panel.contentItem, "dialog-title");
        compare(heading.Accessible.role, Accessible.Heading);
        compare(heading.Accessible.name, "Versões da letra");
        const label = findChild(rowAt(1), "lyrics-variant-name");
        compare(label.text, "<b>日本語 Original</b>");
        compare(label.textFormat, Text.PlainText);
    }
    function test_selectingRomanizedAndCurrentVersionsPreservesExactIdsAndAudio() {
        const current = presenter.currentOccurrenceId;
        openPanel();
        mouseClick(rowAt(2));
        compare(lastCall("select").args[0], "9007199254740993");
        compare(findChild(shell, "lyrics-line-current").text, "Romanized verse");
        compare(presenter.currentOccurrenceId, current);
        compare(presenter.playbackState, PlayerPresenter.Playing);
        mouseClick(rowAt(0));
        compare(lastCall("select").args[0], "");
        compare(findChild(shell, "lyrics-line-current").text, "<b>Service verse</b>");
    }
    function test_keyboardCanTurnLyricsOffAndReopenTheSelectedOptionWithoutPausing() {
        backend.selectedVariantId = "1";
        showOnlineCandidates();
        const playing = presenter.currentOccurrenceId;
        const panel = openPanel();
        const list = findChild(shell, "lyrics-variants-list");
        tryCompare(list, "activeFocus", true);
        tryCompare(list, "currentIndex", 1);
        keyClick(Qt.Key_End);
        compare(list.currentItem.Accessible.name, "Sem letra");
        compare(backend.selectedVariantId, "1");
        keyClick(Qt.Key_Space);
        compare(lastCall("select").args, ["off"]);
        verify(list.currentItem.Accessible.selected);
        verify(!menuItem(moreMenu(), "lyrics-variant-save-current").enabled);
        // Sem letra is no saved version: it has no ⋯, and the menu key opens nothing.
        compare(list.currentItem.moreButton, null);
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        verify(!findChild(shell, "lyrics-variant-row-menu").visible);
        verify(!findChild(shell, "lyrics-online-candidates").visible);
        compare(presenter.playbackState, PlayerPresenter.Playing);
        compare(presenter.currentOccurrenceId, playing);
        panel.close();
        tryCompare(panel, "visible", false);
        openPanel();
        tryCompare(list, "activeFocus", true);
        compare(list.currentItem.Accessible.name, "Sem letra");
        keyClick(Qt.Key_Home);
        keyClick(Qt.Key_Return);
        compare(lastCall("select").args, [""]);
        tryCompare(findChild(shell, "lyrics-online-candidates"), "visible", true);
    }
    function test_addingLaterKeepsLanguageScriptSourceAndPlainTextSeparate() {
        openAddForm();
        const form = findChild(shell, "lyrics-variant-form");
        // The Aurora dialog is a Dialog in the native accessibility tree, named by its heading.
        const dialogAccessible = driver.accessibleSnapshot(form.contentItem.parent);
        verify(dialogAccessible.valid);
        compare(dialogAccessible.role, Accessible.Dialog);
        const heading = findChild(form.contentItem, "dialog-title");
        verify(heading, "the form has the Aurora heading");
        compare(heading.Accessible.role, Accessible.Heading);
        compare(heading.text, "Adicionar versão da letra");
        findChild(shell, "lyrics-variant-name-input").text = "Romanizada 日本";
        findChild(shell, "lyrics-variant-language-input").text = "ja";
        findChild(shell, "lyrics-variant-script-input").text = "Latn";
        findChild(shell, "lyrics-variant-source-input").text = "Local source";
        findChild(shell, "lyrics-variant-kind-input").currentIndex = 1;
        findChild(shell, "lyrics-variant-content-input").text = "[00:01.000]<b>Romaji</b>";
        findChild(shell, "lyrics-variant-generated-input").checked = true;
        mouseClick(findChild(shell, "lyrics-variant-submit"));
        const call = lastCall("add");
        compare(call.args.join("|"), "Romanizada 日本|ja|Latn|Local source|romanized|[00:01.000]<b>Romaji</b>|true");
        compare(backend.variants.length, 2); // UI cannot publish an unacknowledged save.
    }
    function test_importLrcPopulatesDraftAndWaitsForExplicitSave() {
        openAddForm();
        const input = findChild(shell, "lyrics-variant-content-input");
        const picker = findChild(shell, "lyrics-variant-lrc-picker");
        const choose = findChild(shell, "lyrics-variant-import-lrc");
        verify(picker && choose && choose.enabled);
        compare(choose.text, "Importar arquivo LRC…");
        compare(picker.title, "Escolher arquivo LRC");
        choose.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(picker, "visible", true);
        picker.reject();
        tryCompare(picker, "visible", false);
        compare(backend.calls.length, 0);
        tryCompare(choose, "activeFocus", true);
        keyClick(Qt.Key_Return);
        tryCompare(picker, "visible", true);
        const file = Qt.resolvedUrl("data/variant-import.lrc");
        selectLrcFixture(picker);
        tryCompare(picker, "visible", false);
        const request = lastCall("importLrc");
        compare(request.args[0], file.toString());
        compare(request.args[1], findChild(shell, "lyrics-panel").trackIdentity);
        verify(request.args[2].length > 0);
        // While the file is read, the button says so and cannot start a second read.
        compare(choose.text, "Lendo arquivo LRC…");
        verify(!choose.enabled);
        const save = findChild(shell, "lyrics-variant-submit");
        verify(!save.enabled);
        const lrc = "[00:01.000]日本語";
        backend.importedVariantLrc(request.args[2], "Imported lyrics", lrc);
        compare(input.text, lrc);
        compare(findChild(shell, "lyrics-variant-name-input").text, "Imported lyrics");
        compare(backend.calls.length, 1);
        verify(save.enabled);
        mouseClick(save);
        compare(lastCall("add").args[5], lrc);
    }
    function test_importLrcIgnoresResultForClosedForm() {
        openAddForm();
        const picker = findChild(shell, "lyrics-variant-lrc-picker");
        const choose = findChild(shell, "lyrics-variant-import-lrc");
        choose.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(picker, "visible", true);
        selectLrcFixture(picker);
        tryCompare(picker, "visible", false);
        const request = lastCall("importLrc");
        findChild(shell, "lyrics-variant-form").close();
        tryCompare(findChild(shell, "lyrics-variant-form"), "visible", false);
        mouseClick(findChild(shell, "lyrics-variant-add"));
        tryCompare(findChild(shell, "lyrics-variant-form"), "visible", true);
        backend.importedVariantLrc(request.args[2], "Stale", "[00:01.000]Stale");
        compare(findChild(shell, "lyrics-variant-content-input").text, "");
        compare(backend.calls.length, 1);
    }
    function selectLrcFixture(picker) {
        picker.currentFolder = Qt.resolvedUrl("data");
        const fileList = findChild(shell, "fileDialogListView");
        verify(fileList);
        tryCompare(fileList, "count", 1);
        tryVerify(() => fileList.itemAtIndex(0) && fileList.itemAtIndex(0).width > 0);
        mouseClick(fileList.itemAtIndex(0));
        compare(picker.selectedFile.toString(), Qt.resolvedUrl("data/variant-import.lrc").toString());
        picker.accept();
    }
    function test_translationHasItsOwnLabelAndSubmitsItsKind() {
        const versions = backend.variants.slice();
        versions.push({
            id: "9",
            name: "Português",
            language: "pt",
            script: "Latn",
            source: "Letras",
            kind: "translation",
            generated: false
        });
        backend.variants = versions;
        const panel = openPanel();
        verify(rowAt(3).Accessible.name.includes("Tradução · pt · Latn · Letras"));
        panel.close();
        tryCompare(panel, "visible", false);

        openAddForm();
        findChild(shell, "lyrics-variant-name-input").text = "Versão traduzida";
        findChild(shell, "lyrics-variant-content-input").text = "Uma linha de teste";
        const kindField = findChild(shell, "lyrics-variant-kind-input");
        kindField.currentIndex = 2;
        compare(kindField.currentText, "Tradução");
        mouseClick(findChild(shell, "lyrics-variant-submit"));
        compare(lastCall("add").args[4], "translation");
    }
    // The lyrics row of the queue menu, between "Tocar agora" and the first separator; the dialog it opens keeps the focus
    // when the menu closes. The text pin is the only part that fails against the Basic menu alone; the icon and the
    // order assertions fail with it.
    function test_lyricsVersionsFromTheMenuKeepTheDialogFocus() {
        const menu = openQueueVariantMenu();
        compare(menu.action.text, "Versões da letra…");
        compare(menu.action.iconName, "lyrics");
        compare(menu.action.Accessible.name, "Versões da letra…");
        const queueMenu = findChild(shell, "queue-row-menu");
        const order = [];
        for (let index = 0; index < queueMenu.count; ++index) {
            const entry = queueMenu.itemAt(index);
            if (entry.visible && entry.height > 0)
                order.push(entry.objectName.length > 0 ? entry.objectName : "separator");
        }
        compare(order.slice(0, 3).join(","), "queue-menu-play-now,queue-menu-add-lyrics-variant,separator");
        let closedCount = 0;
        queueMenu.closed.connect(function () {
            ++closedCount;
        });
        const form = activateQueuedVariantAction(menu);
        tryVerify(function () {
            return closedCount > 0 && !queueMenu.visible;
        });
        verify(form.visible);
        verify(findChild(shell, "lyrics-variant-name-input").activeFocus);
        compare(lastCall("prepareQueued").args[0], menu.target);
    }
    // The home shelf has the same row: its card opens the versions of its own occurrence and the dialog keeps the focus.
    function test_homeQueueCardMenuOpensTheLyricVersions() {
        driver.enqueueLocalSelection(["C:/Music/Segunda.flac", "C:/Music/日本語.flac"]);
        verify(presenter.addAudio());
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 3);
        tryCompare(presenter, "selectingAudioFiles", false);
        list.positionViewAtIndex(2, ListView.Contain);
        list.forceLayout();
        tryVerify(() => list.itemAtIndex(2) !== null);
        const card = list.itemAtIndex(2);
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        keyClick(Qt.Key_Menu);
        const menu = findChild(shell, "home-queue-row-menu");
        tryCompare(menu, "opened", true);
        const action = findChild(shell, "home-queue-menu-add-lyrics-variant");
        verify(action && action.visible && action.enabled, "the home menu offers the lyric versions");
        compare(action.text, "Versões da letra…");
        action.Accessible.pressAction();
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "visible", true);
        tryCompare(findChild(shell, "lyrics-variant-name-input"), "activeFocus", true);
        tryVerify(() => !menu.visible);
        verify(findChild(shell, "lyrics-variant-name-input").activeFocus);
        compare(lastCall("prepareQueued").args[0], card.occurrenceId);
    }
    function test_queueVariantKeepsItsTargetWhilePlaybackAdvances() {
        const menu = openQueueVariantMenu();
        const form = activateQueuedVariantAction(menu);
        const target = findChild(shell, "lyrics-variant-queued-target");
        verify(target && target.visible);
        compare(target.text, menu.title);
        compare(target.textFormat, Text.PlainText);
        compare(shell.windowShortcutsEnabled, false);
        const name = findChild(shell, "lyrics-variant-name-input");
        const submit = findChild(shell, "lyrics-variant-submit");
        name.text = "Romaji 日本";
        findChild(shell, "lyrics-variant-content-input").text = "[00:01.000]<b>Romaji</b>";
        backend.queueVariantAvailable = false;
        compare(name.enabled, true);
        compare(submit.enabled, false);
        const initial = presenter.currentOccurrenceId;
        driver.publishLocalSourceUnavailable();
        tryVerify(function () {
            return presenter.currentOccurrenceId !== initial && presenter.currentOccurrenceId !== menu.target;
        });
        driver.publishLocalReady();
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        const playing = presenter.currentOccurrenceId;
        const loads = driver.localLoadCount();
        const plays = driver.localPlayCount();
        compare(form.visible, true);
        compare(target.text, menu.title);
        compare(name.text, "Romaji 日本");
        backend.queueVariantAvailable = true;
        findChild(shell, "lyrics-variant-language-input").text = "ja";
        findChild(shell, "lyrics-variant-script-input").text = "Latn";
        findChild(shell, "lyrics-variant-source-input").text = "Origem local";
        findChild(shell, "lyrics-variant-kind-input").currentIndex = 1;
        findChild(shell, "lyrics-variant-generated-input").checked = true;
        // A refusal keeps the form open with the text of the queue.
        backend.rejectSaves = true;
        mouseClick(submit);
        const error = findChild(form.contentItem, "lyrics-variant-form-error");
        verify(error, "the form has its error line");
        tryCompare(error, "visible", true);
        compare(error.text, "Não foi possível salvar. Confira o texto; se a faixa mudou na fila, abra esta janela novamente.");
        verify(form.visible);
        backend.rejectSaves = false;
        mouseClick(submit);
        tryCompare(form, "visible", false);
        compare(lastCall("addQueued").args.join("|"), "opaque-variant-token|Romaji 日本|ja|Latn|Origem local|romanized|[00:01.000]<b>Romaji</b>|true");
        compare(backend.calls.length, 2);
        compare(backend.variants.length, 2);
        compare(presenter.currentOccurrenceId, playing);
        compare(presenter.playbackState, PlayerPresenter.Playing);
        compare(driver.localLoadCount(), loads);
        compare(driver.localPlayCount(), plays);
        compare(menu.list.count, 3);
        const status = findChild(shell, "lyrics-line-status");
        compare(status.text, "Salvando versão da letra…");
        verify(presenter.clearQueue());
        tryCompare(presenter, "hasCurrentTrack", false);
        backend.variantsStatusText = "Carregando versões da letra…";
        compare(status.text, "Salvando versão da letra…");
        backend.variantsBusy = false;
        backend.variantsCanRetrySave = true;
        compare(findChild(shell, "lyrics-line-review").text, "Revisar alterações");
        backend.variantsCanRetrySave = false;
        backend.queuedVariantStatusText = "Versão da letra salva.";
        backend.variantsHasPendingChange = false;
        compare(findChild(shell, "lyrics-panel").visible, true);
        compare(status.text, "Versão da letra salva.");
    }

    function test_queueManagerEditsAndRemovesExactRowWithoutSelectingItInThePlayer() {
        backend.openQueuedManager = occurrence => {
            backend.record("openManager", [occurrence]);
            return "queue-manager";
        };
        backend.closeQueuedManager = token => backend.record("closeManager", [token]);
        backend.prepareQueuedVariantEdit = (token, id) => {
            backend.record("prepareManagerEdit", [token, id]);
            return Object.assign({}, backend.queuedManagerVariants[0], {
                token: "queue-edit",
                content: "Queue lyrics",
                synchronized: false
            });
        };
        backend.removeQueuedVariant = (token, id) => backend.record("removeManager", [token, id]);
        backend.queuedManagerVariants = [
            {
                id: "queued-1",
                name: "Queued variant",
                language: "",
                script: "",
                source: "Letras",
                kind: "original",
                generated: false
            }
        ];
        const menu = openQueueVariantMenu();
        menu.action.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const panel = findChild(shell, "lyrics-variants-panel");
        tryCompare(panel, "visible", true);
        compare(lastCall("openManager").args[0], menu.target);
        const playing = presenter.currentOccurrenceId;
        compare(findChild(shell, "lyrics-variants-list").count, 1);
        tryVerify(() => rowAt(0) !== null);
        rowAt(0).Accessible.pressAction();
        chooseRowAction(0, "lyrics-variant-edit");
        tryCompare(findChild(shell, "lyrics-variant-form"), "visible", true);
        compare(lastCall("prepareManagerEdit").args.join("|"), "queue-manager|queued-1");
        mouseClick(findChild(shell, "lyrics-variant-submit"));
        tryCompare(findChild(shell, "lyrics-variant-form"), "visible", false);
        compare(lastCall("saveEdit").args[0], "queue-edit");
        chooseRowAction(0, "lyrics-variant-remove");
        const confirmation = openedConfirmation();
        verify(inConfirmation(confirmation, "confirm-consequence").text.includes(menu.title));
        mouseClick(inConfirmation(confirmation, "lyrics-variant-confirm-confirm"));
        compare(lastCall("removeManager").args.join("|"), "queue-manager|queued-1");
        compare(backend.selectedVariantId, "");
        compare(presenter.currentOccurrenceId, playing);
        panel.close();
        tryCompare(panel, "visible", false);
    }
    function test_queueVariantEscapeCancelsOnlyThePreparedTargetAndRestoresFocus() {
        const menu = openQueueVariantMenu();
        const form = activateQueuedVariantAction(menu);
        const current = presenter.currentOccurrenceId;
        const submit = findChild(shell, "lyrics-variant-submit");
        findChild(shell, "lyrics-variant-name-input").text = "Original";
        findChild(shell, "lyrics-variant-content-input").text = "日本語";
        keyClick(Qt.Key_Escape);
        tryCompare(form, "visible", false);
        tryCompare(menu.list, "activeFocus", true);
        compare(lastCall("cancelQueued").args[0], "opaque-variant-token");
        submit.Accessible.pressAction();
        compare(backend.calls.length, 2);
        compare(presenter.currentOccurrenceId, current);
        compare(presenter.playbackState, PlayerPresenter.Playing);
    }
    function test_savingCurrentLyricsDoesNotAskForReplacementText() {
        openPanel();
        chooseMoreAction("lyrics-variant-save-current");
        tryCompare(findChild(shell, "lyrics-variant-form"), "visible", true);
        findChild(shell, "lyrics-variant-name-input").text = "Original guardada";
        compare(findChild(shell, "lyrics-variant-content-input").visible, false);
        mouseClick(findChild(shell, "lyrics-variant-submit"));
        const saved = lastCall("saveCurrent");
        compare(saved.args[0], "Original guardada");
        compare(saved.args[5], "local-1");
        // Salvar letra atual came from the top ⋯: the focus goes back there.
        tryCompare(findChild(shell, "lyrics-variant-form"), "visible", false);
        tryCompare(findChild(shell, "lyrics-variant-more"), "activeFocus", true);
    }
    function test_reviewsGeneratedRomajiBeforeSavingIt() {
        backend.canGenerateRomaji = true;
        backend.romajiSourceRevision = "jp-1";
        const playing = presenter.currentOccurrenceId;
        openPanel();
        chooseMoreAction("lyrics-variant-generate-romaji");
        compare(lastCall("generateRomaji").args.length, 0);
        const form = findChild(shell, "lyrics-variant-form");
        compare(form.visible, false);
        backend.romajiDraftReady("romaji-token", "[00:01.000]Nihongo");
        tryCompare(form, "visible", true);
        const content = findChild(shell, "lyrics-variant-content-input");
        compare(content.text, "[00:01.000]Nihongo");
        compare(content.readOnly, false);
        compare(findChild(shell, "lyrics-variant-source-input").text, "pykakasi");
        verify(findChild(shell, "lyrics-variant-generated-input").checked);
        content.text = "[00:01.000]Nihon-go";
        // A refusal keeps the review open with the text of the romaji.
        backend.rejectSaves = true;
        mouseClick(findChild(shell, "lyrics-variant-submit"));
        const error = findChild(form.contentItem, "lyrics-variant-form-error");
        verify(error, "the form has its error line");
        tryCompare(error, "visible", true);
        compare(error.text, "Não foi possível salvar. Confira o texto e mantenha os tempos da letra original.");
        verify(form.visible);
        backend.rejectSaves = false;
        mouseClick(findChild(shell, "lyrics-variant-submit"));
        compare(lastCall("saveRomaji").args.join("|"), "romaji-token|Romaji|[00:01.000]Nihon-go");
        // Gerar romaji came from the top ⋯: the focus goes back there.
        tryCompare(form, "visible", false);
        tryCompare(findChild(shell, "lyrics-variant-more"), "activeFocus", true);
        compare(presenter.currentOccurrenceId, playing);
        compare(presenter.playbackState, PlayerPresenter.Playing);
    }

    function test_queueManagerReviewsRomajiFromTheSelectedSavedVersion() {
        backend.openQueuedManager = occurrence => "queue-manager";
        backend.queuedRomajiSource = (token, id) => token === "queue-manager" && id === "queued-japanese" ? {
                revision: "queued-revision",
                available: true,
                status: ""
            } : {};
        backend.generateQueuedRomaji = (token, id) => {
            backend.record("generateQueuedRomaji", [token, id]);
            return "queue-romaji";
        };
        backend.queuedManagerVariants = [
            {
                id: "queued-japanese",
                name: "Original japonês",
                language: "ja",
                script: "Jpan",
                source: "Letras",
                kind: "original",
                generated: false
            }
        ];
        const playing = presenter.currentOccurrenceId;
        const menu = openQueueVariantMenu();
        menu.action.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        // The manager opens once the queue menu has closed; only then its rows are the queued track's.
        const panel = findChild(shell, "lyrics-variants-panel");
        tryVerify(() => panel.managingQueue && panel.opened, 5000, "the queue manager opened");
        tryVerify(() => rowAt(0) !== null);
        rowAt(0).Accessible.pressAction();
        compare(panel.selectedId, "queued-japanese");
        chooseMoreAction("lyrics-variant-generate-romaji");
        compare(lastCall("generateQueuedRomaji").args.join("|"), "queue-manager|queued-japanese");
        backend.romajiDraftReady("queue-romaji", "[00:01.000]Nihongo");
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "visible", true);
        mouseClick(findChild(shell, "lyrics-variant-submit"));
        compare(lastCall("saveRomaji").args.join("|"), "queue-romaji|Romaji|[00:01.000]Nihongo");
        tryCompare(form, "visible", false);
        compare(presenter.currentOccurrenceId, playing);
        compare(presenter.playbackState, PlayerPresenter.Playing);
    }

    function test_onlineCandidatesCanBeChosenAndSavedWithoutChangingPlayback() {
        const occurrence = presenter.currentOccurrenceId;
        showOnlineCandidates();
        openPanel();
        const choice = findChild(shell, "lyrics-online-candidates");
        verify(choice);
        tryCompare(choice, "visible", true);
        compare(choice.count, 2);
        compare(choice.currentIndex, 0);
        compare(choice.Accessible.name, "Resultado da busca");
        compare(choice.contentItem.textFormat, Text.PlainText);
        const preview = findChild(shell, "lyrics-online-preview");
        verify(preview && preview.visible);
        compare(preview.textFormat, Text.PlainText);
        compare(backend.calls.length, 0);

        for (const index of [1, 0]) {
            chooseOnlineCandidate(choice, index);
            compare(choice.currentIndex, index);
            compare(preview.text, index === 1 ? "<b>Outra letra</b>" : "Letra sincronizada");
            if (index === 1) {
                const plainLyrics = findChild(shell, "lyrics-plain-text");
                compare(plainLyrics.text, "<b>Outra letra</b>");
                compare(plainLyrics.textFormat, Text.PlainText);
            } else {
                compare(findChild(shell, "lyrics-line-current").text, "Letra sincronizada");
            }
            chooseMoreAction("lyrics-variant-save-current");
            const form = findChild(shell, "lyrics-variant-form");
            tryCompare(form, "visible", true);
            const name = "Resultado " + index;
            findChild(shell, "lyrics-variant-name-input").text = name;
            mouseClick(findChild(shell, "lyrics-variant-submit"));
            const saved = lastCall("saveCurrent");
            compare(saved.args[0], name);
            compare(saved.args[4], index);
            compare(saved.args[5], "online-" + index);
            tryCompare(form, "visible", false);
        }
        compare(backend.calls.length, 4);
        compare(backend.variants.length, 2);
        compare(presenter.currentOccurrenceId, occurrence);
        compare(presenter.playbackState, PlayerPresenter.Playing);
    }

    function test_onlineCandidateChoiceIsHiddenForSingleResultsAndSavedVersions() {
        showOnlineCandidates();
        backend.onlineLyricsCandidates = [backend.onlineLyricsCandidates[0]];
        openPanel();
        const choice = findChild(shell, "lyrics-online-candidates");
        verify(choice);
        const preview = findChild(shell, "lyrics-online-preview");
        verify(preview);
        compare(choice.visible, false);
        compare(preview.visible, false);
        compare(menuItem(moreMenu(), "lyrics-variant-save-current").enabled, true);
        showOnlineCandidates();
        tryCompare(choice, "visible", true);
        mouseClick(rowAt(1));
        compare(lastCall("select").args[0], "1");
        tryCompare(choice, "visible", false);
        compare(preview.visible, false);
        mouseClick(rowAt(0));
        compare(lastCall("select").args[0], "");
        tryCompare(choice, "visible", true);
        compare(backend.calls.length, 2);
    }

    function test_newOnlineSearchCannotRetargetAnOpenSaveForm() {
        showOnlineCandidates();
        openPanel();
        chooseMoreAction("lyrics-variant-save-current");
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "visible", true);
        findChild(shell, "lyrics-variant-name-input").text = "Resposta antiga";
        const submit = findChild(shell, "lyrics-variant-submit");

        backend.currentLyricsRevision = "same-index-new-response";
        compare(backend.selectedOnlineLyricsCandidate, 0);
        tryCompare(form, "visible", false);
        submit.Accessible.pressAction();
        compare(backend.calls.length, 0);
    }
    function test_removalRequiresConfirmationOfTheSameVariant() {
        backend.selectedVariantId = "1";
        backend.title = "";
        openPanel();
        chooseRowAction(1, "lyrics-variant-remove");
        compare(backend.calls.length, 0);
        const confirmation = openedConfirmation();
        const confirm = inConfirmation(confirmation, "lyrics-variant-confirm-confirm");
        verify(confirm.visible && confirm.enabled);
        compare(confirm.text, "Excluir versão");
        const dialogAccessible = driver.accessibleSnapshot(confirmation.contentItem.parent);
        verify(dialogAccessible.valid);
        compare(dialogAccessible.role, Accessible.Dialog);
        const question = inConfirmation(confirmation, "dialog-title");
        compare(question.Accessible.role, Accessible.Heading);
        compare(question.text, "Excluir a versão “<b>日本語 Original</b>”?");
        compare(question.textFormat, Text.PlainText);
        // Without a track title the body names only the version.
        compare(inConfirmation(confirmation, "confirm-consequence").text, "A versão “<b>日本語 Original</b>” será excluída. O áudio e as outras versões continuam.");
        mouseClick(confirm);
        compare(lastCall("remove").args[0], "1");
    }
    function test_editSavedVersionUsesCapturedTokenAndPreservesTimesByDefault() {
        backend.selectedVariantId = "1";
        openPanel();
        chooseRowAction(1, "lyrics-variant-edit");
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "visible", true);
        compare(lastCall("prepareEdit").args[0], "1");
        const name = findChild(shell, "lyrics-variant-name-input");
        const source = findChild(shell, "lyrics-variant-source-input");
        const content = findChild(shell, "lyrics-variant-content-input");
        const timing = findChild(shell, "lyrics-variant-timing-input");
        verify(name && source && content && timing);
        compare(name.text, "<b>日本語 Original</b>");
        compare(content.text, "[00:01.00]Saved verse");
        verify(source.readOnly);
        verify(timing.visible && !timing.checked);
        name.text = "Revised";
        content.text = "[00:01.00]Revised verse";
        mouseClick(findChild(shell, "lyrics-variant-submit"));
        compare(lastCall("saveEdit").args, ["edit-1", "Revised", "ja", "Jpan", "original", "[00:01.00]Revised verse", false, false]);
        tryCompare(form, "visible", false);
        compare(presenter.playbackState, PlayerPresenter.Playing);
    }
    function test_editSavedVersionCanCreateCopyAndCancelWhenTargetChanges() {
        backend.selectedVariantId = "1";
        openPanel();
        chooseRowAction(1, "lyrics-variant-edit");
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "visible", true);
        const timing = findChild(shell, "lyrics-variant-timing-input");
        timing.checked = true;
        const content = findChild(shell, "lyrics-variant-content-input");
        content.text = "[00:02.00]Saved verse";
        compare(timing.checked, true);
        const copyButton = findChild(shell, "lyrics-variant-save-copy");
        verify(waitForPolish(shell));
        mouseClick(copyButton);
        compare(lastCall("saveEdit").args.slice(5), ["[00:02.00]Saved verse", true, true]);
        tryCompare(form, "visible", false);

        chooseRowAction(1, "lyrics-variant-edit");
        tryCompare(form, "visible", true);
        backend.selectedVariantId = "9007199254740993";
        tryCompare(form, "visible", false);
        compare(lastCall("cancelEdit").args[0], "edit-1");
        const calls = backend.calls.length;
        findChild(shell, "lyrics-variant-submit").Accessible.pressAction();
        compare(backend.calls.length, calls);
    }
    function test_changedSelectionCannotRedirectAConfirmedRemoval() {
        backend.selectedVariantId = "1";
        openPanel();
        chooseRowAction(1, "lyrics-variant-remove");
        const confirm = inConfirmation(openedConfirmation(), "lyrics-variant-confirm-confirm");
        verify(confirm.enabled);
        backend.selectedVariantId = "9007199254740993";
        wait(0);
        verify(!confirm.enabled);
        confirm.Accessible.pressAction();
        compare(backend.calls.length, 0);
    }
    function test_trackChangeRevokesFormsAndLateClicks() {
        openAddForm();
        findChild(shell, "lyrics-variant-name-input").text = "Old target";
        findChild(shell, "lyrics-variant-content-input").text = "Text";
        const submit = findChild(shell, "lyrics-variant-submit");
        const lyricsPanel = findChild(shell, "lyrics-panel");
        lyricsPanel.trackIdentity = "new-occurrence";
        tryCompare(findChild(shell, "lyrics-variants-panel"), "visible", false);
        tryCompare(findChild(shell, "lyrics-variant-form"), "visible", false);
        submit.Accessible.pressAction();
        compare(backend.calls.length, 0);
    }
    function test_backendReplacementRevokesAnOldFormOwner() {
        openAddForm();
        findChild(shell, "lyrics-variant-name-input").text = "Old backend";
        findChild(shell, "lyrics-variant-content-input").text = "Text";
        const submit = findChild(shell, "lyrics-variant-submit");
        shell.lyrics = null;
        tryCompare(findChild(shell, "lyrics-variant-form"), "visible", false);
        submit.Accessible.pressAction();
        compare(backend.calls.length, 0);
    }
    function test_busyAndPendingChangesBlockMutationsButAllowExplicitRetry() {
        backend.variantsBusy = true;
        backend.variantsCanEdit = false;
        openPanel();
        compare(findChild(shell, "lyrics-variant-add").enabled, false);
        compare(menuItem(moreMenu(), "lyrics-variant-save-current").enabled, false);
        backend.variantsBusy = false;
        backend.variantsHasPendingChange = true;
        backend.variantsCanRetrySave = true;
        const retry = findChild(shell, "lyrics-variants-recovery-primary");
        const reload = findChild(shell, "lyrics-variants-recovery-secondary");
        tryCompare(retry, "visible", true);
        tryCompare(reload, "visible", true);
        verify(waitForPolish(shell));
        compare(retry.enabled, true);
        compare(retry.text, "Tentar salvar novamente");
        compare(reload.text, "Recarregar do disco…");
        verify(retry.width > 0 && retry.height > 0);
        verify(reload.width > 0 && reload.height > 0);
        const retryPosition = retry.mapToItem(shell.contentItem, 0, 0);
        const reloadPosition = reload.mapToItem(shell.contentItem, 0, 0);
        const apart = retryPosition.x + retry.width <= reloadPosition.x || reloadPosition.x + reload.width <= retryPosition.x || retryPosition.y + retry.height <= reloadPosition.y || reloadPosition.y + reload.height <= retryPosition.y;
        verify(apart, "Retry and reload actions must occupy separate targets");
        mouseClick(retry);
        lastCall("retry");
    }
    function test_reloadingPendingChangeRequiresExplicitConfirmation() {
        backend.variantsCanEdit = false;
        backend.variantsHasPendingChange = true;
        backend.variantsCanRetrySave = true;
        openPanel();
        mouseClick(findChild(shell, "lyrics-variants-recovery-secondary"));
        compare(backend.calls.length, 0);
        const confirmation = openedConfirmation();
        compare(inConfirmation(confirmation, "dialog-title").text, "Recarregar as versões salvas?");
        compare(inConfirmation(confirmation, "confirm-consequence").text, "As alterações não salvas serão descartadas e as versões serão lidas novamente do disco. Se o salvamento já tiver sido concluído sem aviso, recarregar não o desfaz.");
        const confirm = inConfirmation(confirmation, "lyrics-variant-confirm-confirm");
        compare(confirm.text, "Recarregar");
        mouseClick(confirm);
        lastCall("reload");
    }
    function test_clearingTheQueueKeepsPendingRecoveryAccessibleWithoutClaimingADiskReload() {
        backend.variantsCanEdit = false;
        backend.variantsHasPendingChange = true;
        backend.variantsCanRetrySave = true;
        const panel = openPanel();
        verify(presenter.clearQueue());
        tryCompare(presenter, "hasCurrentTrack", false);
        tryCompare(findChild(shell, "lyrics-panel"), "visible", true);
        tryCompare(panel, "visible", false); // Changing the target revokes the old modal.
        // Without a current track the drawer does not open: the verse line's notice leads to the pending change.
        verify(!findChild(shell, "player-lyrics").enabled);
        const review = findChild(shell, "lyrics-line-review");
        tryVerify(() => review.visible && review.enabled);
        mouseClick(review);
        tryCompare(panel, "visible", true);
        verify(waitForPolish(shell));
        mouseClick(findChild(shell, "lyrics-variants-recovery-primary"));
        lastCall("retry");
        const abandon = findChild(shell, "lyrics-variants-recovery-secondary");
        compare(abandon.text, "Descartar alterações…");
        compare(abandon.enabled, true);
        mouseClick(abandon);
        compare(backend.calls.length, 1); // Abandonment still needs confirmation.
        const confirmation = openedConfirmation();
        compare(inConfirmation(confirmation, "dialog-title").text, "Descartar alterações?");
        const prompt = inConfirmation(confirmation, "confirm-consequence");
        verify(prompt.text.indexOf("Nenhuma faixa está selecionada para recarregar") >= 0);
        verify(prompt.text.indexOf("se parte delas já tiver sido gravada") >= 0);
        const submit = inConfirmation(confirmation, "lyrics-variant-confirm-confirm");
        compare(submit.text, "Descartar alterações");
        mouseClick(submit);
        lastCall("reload");
    }
    function test_singleAvailableVersionNeedsNoRomanizedCompanion() {
        backend.variants = [backend.variants[0]];
        openPanel();
        compare(findChild(shell, "lyrics-variants-list").count, 3);
        mouseClick(rowAt(1));
        compare(lastCall("select").args[0], "1");
    }
    // Tab from the × around the dialog: every stop is brought into the body's view, inside the window.
    function tabStopsInView(panel) {
        const close = findChild(panel.contentItem, "lyrics-variant-close");
        const view = findChild(panel.contentItem, "lyrics-variants-scroll").contentItem;
        close.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(close, "activeFocus", true);
        const stops = [];
        for (let step = 0; step < 16; ++step) {
            const item = shell.activeFocusItem;
            verify(item, "a stop holds the focus");
            if (step > 0 && item === close)
                return stops;
            // A row of the list holds the focus for the list; the stop is the named control.
            let stop = item;
            while (stop.objectName.length === 0 && stop.parent)
                stop = stop.parent;
            stops.push(stop.objectName);
            verify(waitForPolish(shell));
            const corner = item.mapToItem(shell.contentItem, 0, 0);
            verify(corner.x >= 0 && corner.y >= 0 && corner.x + item.width <= shell.width && corner.y + item.height <= shell.height, item.objectName + " inside the window");
            if (item !== close) {
                const shown = item.mapToItem(view, 0, 0);
                verify(shown.y >= -0.5 && shown.y + item.height <= view.height + 0.5, item.objectName + " in the body's view");
            }
            keyClick(Qt.Key_Tab);
        }
        fail("Tab never came back to the ×");
        return stops;
    }
    function test_minimumWindowContainsThePanelAndScrollableEditor() {
        backend.variants = Array.from({
            length: 16
        }, (_, index) => ({
                    id: String(index + 1),
                    name: "Version " + index,
                    language: "ja",
                    script: "Latn",
                    source: "",
                    kind: "romanized",
                    generated: false,
                    synchronized: index % 2 === 0
                }));
        backend.variantsHasPendingChange = true;
        backend.variantsCanRetrySave = true;
        const panel = openPanel();
        compare(findChild(shell, "lyrics-variants-list").count, 18);
        verify(findChild(shell, "lyrics-variants-recovery").visible);
        const panelTop = panel.background.mapToItem(shell.contentItem, 0, 0);
        verify(panelTop.x >= 0 && panelTop.y >= 0);
        verify(panelTop.x + panel.width <= shell.width);
        verify(panelTop.y + panel.height <= shell.height);
        compare(tabStopsInView(panel).join(","), "lyrics-variant-close,lyrics-variants-recovery-primary,lyrics-variants-recovery-secondary,lyrics-variant-search-lrclib,lyrics-variant-add,lyrics-variant-more");
        backend.variantsHasPendingChange = false;
        backend.variantsCanRetrySave = false;
        tryVerify(() => !findChild(shell, "lyrics-variants-recovery").visible);
        compare(tabStopsInView(panel).join(","), "lyrics-variant-close,lyrics-variant-search-lrclib,lyrics-variant-add,lyrics-variant-more,lyrics-variants-list");
        verify(panelTop.y + panel.height <= shell.height);
        // The Tab walk left the body scrolled to the list: bring Adicionar versão back into view first.
        const add = findChild(shell, "lyrics-variant-add");
        add.forceActiveFocus(Qt.TabFocusReason);
        verify(waitForPolish(shell));
        mouseClick(add);
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "opened", true);
        verify(waitForPolish(shell));
        verify(form.height <= shell.height);
        const scroll = findChild(shell, "lyrics-variant-form-scroll");
        verify(scroll && scroll.visible);
        const submit = findChild(shell, "lyrics-variant-submit");
        const submitTop = submit.mapToItem(shell.contentItem, 0, 0);
        verify(submitTop.y >= 0 && submitTop.y + submit.height <= shell.height);
    }
    function test_versionsHeaderActionsAndHint() {
        backend.canGenerateRomaji = true;
        backend.romajiSourceRevision = "jp-1";
        const panel = openPanel();
        compare(findChild(panel.contentItem, "dialog-eyebrow").text, "Letra");
        compare(findChild(panel.contentItem, "dialog-title").text, "Versões da letra");
        compare(findChild(panel.contentItem, "dialog-subtitle").text, "Test song · Artist");
        const search = findChild(shell, "lyrics-variant-search-lrclib");
        compare(search.text, "Buscar no LRCLIB");
        compare(search.kind, AuroraButton.Tonal);
        verify(search.compact);
        compare(search.iconName, "search");
        const add = findChild(shell, "lyrics-variant-add");
        compare(add.text, "Adicionar versão");
        compare(add.kind, AuroraButton.Tonal);
        verify(add.compact);
        compare(add.iconName, "plus");
        const more = findChild(shell, "lyrics-variant-more");
        compare(more.Accessible.name, "Mais ações");
        compare(more.iconName, "more");
        const menu = openMoreMenu();
        const saveCurrent = menuItem(menu, "lyrics-variant-save-current");
        compare(saveCurrent.text, "Salvar letra atual");
        verify(saveCurrent.visible);
        compare(saveCurrent.enabled, panel.canSaveCurrent);
        verify(saveCurrent.enabled);
        const romaji = menuItem(menu, "lyrics-variant-generate-romaji");
        compare(romaji.text, "Gerar romaji");
        verify(romaji.visible);
        compare(romaji.enabled, panel.canGenerateRomaji);
        verify(romaji.enabled);
        // With a menu open, the two top actions agree: both are disabled until it closes.
        verify(!search.enabled, "Buscar no LRCLIB waits for the menu");
        verify(!add.enabled, "Adicionar versão waits for the menu");
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        verify(panel.opened);
        tryCompare(more, "activeFocus", true);
        verify(add.enabled, "Adicionar versão is back with the menu closed");
        // Romaji without a source: its item hides, as the button did.
        backend.romajiSourceRevision = "";
        verify(!romaji.visible);
        const hint = findChild(shell, "lyrics-variants-hint");
        verify(hint.visible);
        compare(hint.text, "Escolher uma versão já a usa. Editar e excluir ficam no ⋯ de cada versão (ou no botão direito).");
        compare(hint.font.pixelSize, shell.uiContract.typeCaption);
        // The × of the header is the only way out: the footer is gone.
        const close = findChild(panel.contentItem, "lyrics-variant-close");
        compare(close.iconName, "close");
        verify(!findChild(panel.contentItem, "dialog-footer").visible);
        verify(!findByText(findChild(panel.contentItem, "lyrics-variants-scroll"), "Fechar"), "no Fechar button in the body");
    }
    function test_rowsShowSyncChipsAndOnlySavedVersionsHaveMore() {
        backend.selectedVariantId = "1";
        openPanel();
        const file = rowAt(0);
        compare(file.Accessible.name, "Letra do arquivo ou da busca");
        compare(file.Accessible.description, "");
        compare(file.moreButton, null);
        const original = rowAt(1);
        compare(original.Accessible.name, "<b>日本語 Original</b> · Original · ja · Jpan · <i>Local source</i>");
        compare(original.Accessible.description, "Sincronizada");
        verify(findByText(original, "Sincronizada"), "the synchronized chip is shown");
        verify(original.moreButton !== null);
        compare(original.moreButton.Accessible.name, "Mais ações para <b>日本語 Original</b>");
        const romaji = rowAt(2);
        compare(romaji.Accessible.name, "Romaji · Romanizada · ja · Latn · Gerada automaticamente · User");
        compare(romaji.Accessible.description, "Texto simples");
        verify(findByText(romaji, "Texto simples"), "the plain text chip is shown");
        verify(romaji.moreButton !== null);
        const off = rowAt(3);
        compare(off.Accessible.name, "Sem letra");
        compare(off.Accessible.description, "");
        compare(off.moreButton, null);
        // With a saved version in use, the panel says how to save the loaded lyrics.
        const panel = findChild(shell, "lyrics-variants-panel");
        verify(findByText(panel.contentItem, "Para salvar a letra carregada, selecione “Letra do arquivo ou da busca”."));
    }
    function test_rowMenuActsOnItsOwnVersionAndRevokesWhenItLeaves() {
        backend.selectedVariantId = "1";
        openPanel();
        chooseRowAction(2, "lyrics-variant-edit");
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "visible", true);
        compare(lastCall("prepareEdit").args[0], "9007199254740993");
        compare(findChild(shell, "lyrics-variant-name-input").text, "Romaji");
        verify(findChild(shell, "lyrics-variant-submit").enabled, "the edit of a version that is not in use can be saved");
        form.close();
        tryCompare(form, "visible", false);
        compare(lastCall("cancelEdit").args[0], "edit-9007199254740993");
        // The focus goes back to the list, with the cursor on the edited version, not on the one in use.
        const list = findChild(shell, "lyrics-variants-list");
        tryCompare(list, "activeFocus", true);
        compare(list.currentIndex, 2);
        compare(backend.selectedVariantId, "1");

        chooseRowAction(2, "lyrics-variant-remove");
        const confirmation = openedConfirmation();
        compare(inConfirmation(confirmation, "dialog-title").text, "Excluir a versão “Romaji”?");
        compare(inConfirmation(confirmation, "confirm-consequence").text, "A versão “Romaji” sai de “Test song”. O áudio e as outras versões continuam.");
        mouseClick(inConfirmation(confirmation, "lyrics-variant-confirm-confirm"));
        compare(lastCall("remove").args[0], "9007199254740993");
        tryCompare(confirmation, "visible", false);
        compare(backend.selectedVariantId, "1");
        verify(!backend.calls.some(call => call.action === "select"));

        // The version leaves while its menu is open: the menu closes and nothing acts.
        const versions = backend.variants.slice();
        const calls = backend.calls.length;
        const menu = openRowMenu(2);
        backend.variants = [versions[0]];
        tryCompare(menu, "visible", false);
        compare(backend.calls.length, calls);

        // The version leaves while its removal is being confirmed: the confirmation can no longer confirm.
        backend.variants = versions;
        chooseRowAction(2, "lyrics-variant-remove");
        tryCompare(confirmation, "opened", true);
        const confirm = inConfirmation(confirmation, "lyrics-variant-confirm-confirm");
        verify(confirm.enabled);
        backend.variants = [versions[0]];
        tryCompare(confirm, "enabled", false);
        confirm.Accessible.pressAction();
        mouseClick(confirm);
        compare(backend.calls.length, calls);
        verify(confirmation.visible);
        keyClick(Qt.Key_Escape);
        tryCompare(confirmation, "visible", false);
    }
    function test_rightClickAndMenuKeyOpenTheRowMenuWithoutChoosing() {
        backend.selectedVariantId = "1";
        openPanel();
        const list = findChild(shell, "lyrics-variants-list");
        tryCompare(list, "activeFocus", true);
        const row = rowAt(2);
        mouseClick(row, row.width / 3, row.height / 2, Qt.RightButton);
        const menu = findChild(shell, "lyrics-variant-row-menu");
        tryCompare(menu, "opened", true);
        compare(backend.selectedVariantId, "1");
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        tryCompare(list, "activeFocus", true);
        compare(list.currentIndex, 2);
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        tryCompare(menu, "opened", true);
        compare(backend.selectedVariantId, "1");
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        tryCompare(list, "activeFocus", true);
        compare(backend.calls.length, 0);
    }
    // The real binding sends one changed signal at every lyric line, and the panel reads the versions again: equal
    // content in a new array. Another version can also change, or arrive, while a row menu is open. The menu stays
    // open and in place, with the cursor and the ⋯ of its row, and still acts on its own version.
    function test_rowMenuSurvivesTheVersionsReadAgain() {
        const versions = backend.variants.slice();
        versions.push({
            id: "3",
            name: "Tradução",
            language: "pt",
            script: "Latn",
            source: "User",
            kind: "translation",
            generated: false,
            synchronized: true
        });
        backend.variants = versions;
        backend.selectedVariantId = "1";
        openPanel();
        const list = findChild(shell, "lyrics-variants-list");
        const menu = openRowMenu(3);
        compare(list.currentIndex, 3);
        const row = list.rowAt(3);
        const more = row.moreButton;
        verify(more && more.visible);
        const place = menu.contentItem.mapToItem(null, 0, 0);
        function stays(what) {
            verify(menu.opened, what + ": the row menu stays open");
            compare(list.currentIndex, 3, what + ": the cursor stays on its row");
            const now = menu.contentItem.mapToItem(null, 0, 0);
            compare(now.x, place.x, what + ": the menu stays in place");
            compare(now.y, place.y, what + ": the menu stays in place");
        }

        backend.variants = JSON.parse(JSON.stringify(backend.variants));
        verify(waitForPolish(shell));
        stays("equal versions");
        verify(list.rowAt(3) === row && row.moreButton === more && more.visible, "equal versions: the row and its ⋯ stay");

        const renamed = JSON.parse(JSON.stringify(backend.variants));
        renamed[0].source = "Encarte";
        backend.variants = renamed;
        verify(waitForPolish(shell));
        stays("another version changed");
        verify(list.rowAt(3) === row && row.moreButton === more && more.visible, "another version changed: the row and its ⋯ stay");

        const added = JSON.parse(JSON.stringify(backend.variants));
        added.push({
            id: "4",
            name: "Outra",
            language: "en",
            script: "Latn",
            source: "",
            kind: "translation",
            generated: false,
            synchronized: false
        });
        backend.variants = added;
        verify(waitForPolish(shell));
        stays("a version arrived");
        tryVerify(() => list.rowAt(3) !== null && list.rowAt(3).moreButton !== null && list.rowAt(3).moreButton.visible, 5000, "a version arrived: the ⋯ of the open menu shows on its row");

        const item = menuItem(menu, "lyrics-variant-edit");
        verify(item.enabled);
        mouseClick(item);
        tryCompare(menu, "visible", false);
        compare(lastCall("prepareEdit").args[0], "3", "the menu still acts on its own version");
    }
    function test_menusAndConfirmationKeepShortcutsOffAndEscapeClosesOnlyTheInnermost() {
        backend.selectedVariantId = "1";
        const panel = openPanel();
        const lyricsPanel = findChild(shell, "lyrics-panel");
        const list = findChild(shell, "lyrics-variants-list");
        function shortcutsOff(label) {
            compare(shell.windowShortcutsEnabled, false, label);
            verify(panel.childDialogOpen, label);
            verify(lyricsPanel.dialogOpen, label);
        }
        const topMenu = openMoreMenu();
        shortcutsOff("top menu");
        keyClick(Qt.Key_Space);
        compare(presenter.playbackState, PlayerPresenter.Playing);
        keyClick(Qt.Key_Escape);
        tryCompare(topMenu, "visible", false);
        verify(panel.opened);
        tryCompare(findChild(shell, "lyrics-variant-more"), "activeFocus", true);

        const rowMenu = openRowMenu(2);
        shortcutsOff("row menu");
        keyClick(Qt.Key_Space);
        compare(presenter.playbackState, PlayerPresenter.Playing);
        keyClick(Qt.Key_Escape);
        tryCompare(rowMenu, "visible", false);
        verify(panel.opened);
        tryCompare(list, "activeFocus", true);

        chooseRowAction(2, "lyrics-variant-remove");
        const confirmation = openedConfirmation();
        shortcutsOff("confirmation");
        // The focus opens on Cancelar: Espaço answers the confirmation, never the player.
        tryCompare(inConfirmation(confirmation, "lyrics-variant-confirm-cancel"), "activeFocus", true);
        keyClick(Qt.Key_Space);
        tryCompare(confirmation, "visible", false);
        compare(presenter.playbackState, PlayerPresenter.Playing);
        verify(panel.opened);
        chooseRowAction(2, "lyrics-variant-remove");
        tryCompare(confirmation, "opened", true);
        keyClick(Qt.Key_Escape);
        tryCompare(confirmation, "visible", false);
        verify(panel.opened);
        tryCompare(list, "activeFocus", true);
        compare(presenter.playbackState, PlayerPresenter.Playing);
        compare(backend.calls.length, 0);
    }
    function test_recoveryNoticeCarriesTheRecoveryActions() {
        backend.selectedVariantId = "1";
        const panel = openPanel();
        chooseRowAction(1, "lyrics-variant-remove");
        const confirmation = openedConfirmation();
        verify(confirmation.destructive);
        compare(inConfirmation(confirmation, "lyrics-variant-confirm-confirm").kind, AuroraButton.DangerFilled);
        keyClick(Qt.Key_Escape);
        tryCompare(confirmation, "visible", false);

        backend.variantsStatusText = "Outra faixa tem alterações não salvas.";
        backend.variantsHasPendingChange = true;
        backend.variantsCanRetrySave = true;
        const notice = findChild(shell, "lyrics-variants-recovery");
        tryCompare(notice, "visible", true);
        compare(notice.tone, AuroraNotice.Warning);
        compare(notice.text, "Outra faixa tem alterações não salvas.");
        verify(!findChild(shell, "lyrics-variants-status").visible, "the notice carries the status");
        const primary = findChild(shell, "lyrics-variants-recovery-primary");
        const secondary = findChild(shell, "lyrics-variants-recovery-secondary");
        compare(primary.text, "Tentar salvar novamente");
        compare(primary.kind, AuroraButton.Primary);
        verify(secondary.visible);
        compare(secondary.text, "Recarregar do disco…");
        backend.variantsCanRetrySave = false;
        tryCompare(primary, "text", "Recarregar do disco…");
        verify(!secondary.visible);
        backend.variantsHasPendingChange = false;
        tryCompare(notice, "visible", false);
        verify(findChild(shell, "lyrics-variants-status").visible);
        compare(findChild(shell, "lyrics-variants-status").text, "Outra faixa tem alterações não salvas.");

        // Without a track there is nothing to reload: the recovery discards, and it takes the focus on opening.
        backend.variantsHasPendingChange = true;
        verify(presenter.clearQueue());
        tryCompare(presenter, "hasCurrentTrack", false);
        tryCompare(panel, "visible", false);
        const review = findChild(shell, "lyrics-line-review");
        tryVerify(() => review.visible && review.enabled);
        mouseClick(review);
        tryCompare(panel, "opened", true);
        tryCompare(primary, "text", "Descartar alterações…");
        verify(!secondary.visible);
        tryCompare(primary, "activeFocus", true);
        compare(backend.calls.length, 0);
    }
    function test_keyboardEscapeReturnsFocusAndCannotTogglePlayback() {
        openAddForm();
        const name = findChild(shell, "lyrics-variant-name-input");
        tryCompare(name, "activeFocus", true);
        keyClick(Qt.Key_Escape);
        tryCompare(findChild(shell, "lyrics-variant-form"), "visible", false);
        // Adicionar versão opened the form: the focus goes back to it.
        tryCompare(findChild(shell, "lyrics-variant-add"), "activeFocus", true);
        compare(presenter.playbackState, PlayerPresenter.Playing);
        keyClick(Qt.Key_Escape);
        tryCompare(findChild(shell, "lyrics-variants-panel"), "visible", false);
        // The versions were launched from the drawer's toolbar: the focus goes back there.
        tryCompare(findChild(shell, "lyrics-drawer-versions"), "activeFocus", true);
    }
    function test_keyboardCanChooseASavedVersionWithoutTransportShortcuts() {
        const lastId = "9007199254740993";
        backend.variants = Array.from({
            length: 16
        }, (_, index) => ({
                    id: index === 15 ? lastId : String(index + 1),
                    name: "Version " + index,
                    language: "ja",
                    script: "Latn",
                    source: "",
                    kind: "romanized",
                    generated: false
                }));
        openPanel();
        const list = findChild(shell, "lyrics-variants-list");
        tryCompare(list, "activeFocus", true);
        compare(list.count, 18);
        verify(list.itemAtIndex(16) === null);
        keyClick(Qt.Key_End);
        tryCompare(list, "currentIndex", 17);
        keyClick(Qt.Key_Up);
        tryCompare(list, "currentIndex", 16);
        tryVerify(function () {
            const row = list.itemAtIndex(16);
            return row && row.mapToItem(list, 0, row.height).y <= list.height + 1;
        });
        compare(backend.calls.length, 0);
        const reordered = backend.variants.slice();
        reordered.splice(2, 0, reordered.pop());
        backend.variants = reordered;
        tryCompare(list, "currentIndex", 3);
        keyClick(Qt.Key_Return);
        compare(lastCall("select").args[0], lastId);
        // The list is the last stop: Tab goes around to the × of the header, then to the first action.
        keyClick(Qt.Key_Tab);
        tryCompare(findChild(shell, "lyrics-variant-close"), "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(findChild(shell, "lyrics-variant-search-lrclib"), "activeFocus", true);
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        tryCompare(findChild(shell, "lyrics-variant-close"), "activeFocus", true);
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        tryCompare(list, "activeFocus", true);
        keyClick(Qt.Key_Home);
        tryCompare(list, "currentIndex", 0);
        compare(backend.selectedVariantId, lastId);
        keyClick(Qt.Key_Space);
        compare(lastCall("select").args[0], "");
        keyClick(Qt.Key_Down);
        tryCompare(list, "currentIndex", 1);
        keyClick(Qt.Key_Up);
        tryCompare(list, "currentIndex", 0);
        compare(presenter.playbackState, PlayerPresenter.Playing);
    }
    function formPart(form, name) {
        const found = findChild(form.contentItem, name);
        verify(found, name);
        return found;
    }
    // A visible label sits right above its field, aligned with it, and is the field's accessible name.
    function labelAbove(form, text, field) {
        const label = findByText(form.contentItem, text);
        verify(label, "the label " + text + " is shown");
        const box = field.revealItem ? field.revealItem : field;
        const labelBottom = label.mapToItem(form.contentItem, 0, label.height).y;
        const fieldTop = box.mapToItem(form.contentItem, 0, 0).y;
        verify(labelBottom <= fieldTop + 0.5 && fieldTop - labelBottom < 16, text + " right above its field");
        compare(Math.round(label.mapToItem(form.contentItem, 0, 0).x), Math.round(box.mapToItem(form.contentItem, 0, 0).x));
        compare(field.Accessible.name, text);
    }
    function test_formUsesAuroraFieldsAndShowsItsError() {
        openAddForm();
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "opened", true);
        compare(formPart(form, "dialog-eyebrow").text, "Letra");
        compare(formPart(form, "dialog-title").text, "Adicionar versão da letra");
        const name = formPart(form, "lyrics-variant-name-input");
        const language = formPart(form, "lyrics-variant-language-input");
        const script = formPart(form, "lyrics-variant-script-input");
        const kind = formPart(form, "lyrics-variant-kind-input");
        const source = formPart(form, "lyrics-variant-source-input");
        const content = formPart(form, "lyrics-variant-content-input");
        const generated = formPart(form, "lyrics-variant-generated-input");
        // The Aurora pieces: filled fields with the state line, the select, the text area and the check box.
        for (const field of [name, language, script, source])
            compare(field.background.objectName, "field-background");
        compare(kind.controlId, "lyrics-variant-kind-input");
        compare(kind.background.objectName, "select-background");
        compare(kind.count, 3);
        compare(kind.currentText, "Original");
        compare(kind.currentValue, "original");
        compare(content.revealItem.objectName, "textarea-frame");
        // The advice is a caption below the text, not a placeholder that the content hides or the line cuts off.
        compare(content.placeholderText, "");
        compare(generated.controlId, "lyrics-variant-generated-input");
        compare(generated.text, "Texto gerado automaticamente");
        labelAbove(form, "Nome da versão", name);
        labelAbove(form, "Idioma (opcional)", language);
        labelAbove(form, "Escrita (opcional)", script);
        labelAbove(form, "Tipo de versão", kind);
        labelAbove(form, "Origem (opcional; o RC Music não abre este endereço)", source);
        labelAbove(form, "Letra em texto ou LRC", content);
        const importLrc = formPart(form, "lyrics-variant-import-lrc");
        compare(importLrc.text, "Importar arquivo LRC…");
        compare(importLrc.kind, AuroraButton.Tonal);
        verify(importLrc.compact);
        // Salvar is the primary action of the footer; there is no Cancelar: the × of the header rejects.
        const submit = formPart(form, "lyrics-variant-submit");
        compare(submit.kind, AuroraButton.Primary);
        compare(submit.text, "Salvar");
        verify(!findByText(formPart(form, "dialog-footer"), "Cancelar"), "no Cancelar in the footer");
        // The backend refuses: the error shows in Error under the fields and the form stays open.
        const error = formPart(form, "lyrics-variant-form-error");
        verify(!error.visible);
        name.text = "Recusada";
        content.text = "Texto";
        backend.rejectSaves = true;
        mouseClick(submit);
        tryCompare(error, "visible", true);
        compare(error.tone, AuroraFeedback.Error);
        compare(error.text, "Não foi possível adicionar a versão. Confira o nome e o texto; o texto pode ter passado do tamanho permitido.");
        // The body lays the line out on its next polish.
        tryVerify(() => error.mapToItem(form.contentItem, 0, 0).y > content.revealItem.mapToItem(form.contentItem, 0, 0).y, 5000, "the error comes after the fields");
        verify(form.visible);
        compare(backend.calls.length, 0);
        const cancel = formPart(form, "lyrics-variant-cancel");
        compare(cancel.iconName, "close");
        mouseClick(cancel);
        tryCompare(form, "visible", false);
        compare(backend.calls.length, 0);

        // Editar versão: its own title, Salvar como nova versão in Tonal and its own refusal; the × cancels the prepared edit.
        chooseRowAction(2, "lyrics-variant-edit");
        tryCompare(form, "opened", true);
        compare(formPart(form, "dialog-title").text, "Editar versão da letra");
        const copy = formPart(form, "lyrics-variant-save-copy");
        compare(copy.kind, AuroraButton.Tonal);
        compare(copy.text, "Salvar como nova versão");
        compare(submit.text, "Salvar alterações");
        verify(!error.visible, "a new form starts without the error");
        mouseClick(submit);
        tryCompare(error, "visible", true);
        compare(error.text, "Não foi possível salvar. Confira o texto e os tempos, ou reabra a versão se ela mudou.");
        mouseClick(cancel);
        tryCompare(form, "visible", false);
        compare(lastCall("cancelEdit").args[0], "edit-9007199254740993");
        verify(!backend.calls.some(call => call.action === "saveEdit"));
    }
    // The advice of the mode, whole, under the text: shown with the field filled, read with the field.
    function checkAdvice(form, expected, wraps) {
        const content = formPart(form, "lyrics-variant-content-input");
        const advice = formPart(form, "lyrics-variant-content-advice");
        verify(advice.visible, "the advice is shown");
        compare(advice.text, expected);
        compare(advice.font.pixelSize, shell.uiContract.typeCaption);
        compare(advice.font.family, shell.uiContract.bodyFontFamily);
        compare(advice.wrapMode, Text.Wrap);
        verify(waitForPolish(shell));
        tryVerify(() => advice.mapToItem(form.contentItem, 0, 0).y >= content.revealItem.mapToItem(form.contentItem, 0, content.revealItem.height).y - 0.5, 5000, "the advice is below the text");
        verify(!advice.truncated, "the advice is not cut off");
        if (wraps)
            verify(advice.lineCount > 1, "the advice wraps instead of running off the line");
        const left = advice.mapToItem(form.contentItem, 0, 0).x;
        verify(left >= 0 && left + advice.width <= form.width, "the advice stays inside the dialog");
        verify(advice.contentWidth <= advice.width + 0.5, "the advice fits its width");
        verify(content.Accessible.description.includes(expected), "the field is described by the advice");
    }
    function test_formShowsTheModeAdviceBelowTheText() {
        openAddForm();
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "opened", true);
        checkAdvice(form, "Cole a letra em texto ou no formato LRC. Os tempos do LRC são mantidos; texto sem tempos não fica sincronizado.", true);
        formPart(form, "lyrics-variant-content-input").text = "Texto";
        checkAdvice(form, "Cole a letra em texto ou no formato LRC. Os tempos do LRC são mantidos; texto sem tempos não fica sincronizado.", true);
        keyClick(Qt.Key_Escape);
        tryCompare(form, "visible", false);

        chooseRowAction(2, "lyrics-variant-edit");
        tryCompare(form, "opened", true);
        verify(formPart(form, "lyrics-variant-content-input").text.length > 0);
        checkAdvice(form, "Edite a letra. Os tempos ficam protegidos até você permitir alterações.", false);
        keyClick(Qt.Key_Escape);
        tryCompare(form, "visible", false);

        backend.canGenerateRomaji = true;
        backend.romajiSourceRevision = "jp-1";
        chooseMoreAction("lyrics-variant-generate-romaji");
        backend.romajiDraftReady("romaji-token", "[00:01.000]Nihongo");
        tryCompare(form, "opened", true);
        checkAdvice(form, "Revise a romanização e mantenha os tempos da letra.", false);
    }
    // The Tab walk of the form from its ×: every stop inside the window and, in the body, inside its view.
    function formTabStops(form) {
        const cancel = formPart(form, "lyrics-variant-cancel");
        const view = formPart(form, "lyrics-variant-form-scroll").contentItem;
        cancel.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(cancel, "activeFocus", true);
        const stops = [];
        for (let step = 0; step < 16; ++step) {
            const item = shell.activeFocusItem;
            verify(item, "a stop holds the focus");
            if (step > 0 && item === cancel)
                return stops;
            stops.push(item.objectName);
            verify(waitForPolish(shell));
            const shown = item.revealItem ? item.revealItem : item;
            const corner = shown.mapToItem(shell.contentItem, 0, 0);
            verify(corner.x >= 0 && corner.y >= 0 && corner.x + shown.width <= shell.width && corner.y + shown.height <= shell.height, item.objectName + " inside the window");
            let inBody = false;
            for (let node = item; node; node = node.parent)
                inBody = inBody || node === view;
            if (inBody) {
                const top = shown.mapToItem(view, 0, 0).y;
                verify(top >= -0.5 && top + shown.height <= view.height + 0.5, item.objectName + " in the body's view");
            }
            keyClick(Qt.Key_Tab);
        }
        fail("Tab never came back to the ×");
        return stops;
    }
    function test_formTabFollowsTheVisualOrder() {
        openAddForm();
        const form = findChild(shell, "lyrics-variant-form");
        tryCompare(form, "opened", true);
        formPart(form, "lyrics-variant-name-input").text = "Nova";
        formPart(form, "lyrics-variant-content-input").text = "Texto";
        compare(formTabStops(form).join(","), "lyrics-variant-cancel,lyrics-variant-import-lrc,lyrics-variant-name-input,lyrics-variant-language-input,lyrics-variant-script-input,lyrics-variant-kind-input,lyrics-variant-source-input,lyrics-variant-content-input,lyrics-variant-generated-input,lyrics-variant-submit");
        keyClick(Qt.Key_Escape);
        tryCompare(form, "visible", false);

        chooseRowAction(2, "lyrics-variant-edit");
        tryCompare(form, "opened", true);
        compare(formTabStops(form).join(","), "lyrics-variant-cancel,lyrics-variant-name-input,lyrics-variant-language-input,lyrics-variant-script-input,lyrics-variant-kind-input,lyrics-variant-source-input,lyrics-variant-content-input,lyrics-variant-timing-input,lyrics-variant-save-copy,lyrics-variant-submit");
        keyClick(Qt.Key_Escape);
        tryCompare(form, "visible", false);

        // Romaji: the read-only fields stay stops; the disabled type and generated mark are skipped.
        backend.canGenerateRomaji = true;
        backend.romajiSourceRevision = "jp-1";
        chooseMoreAction("lyrics-variant-generate-romaji");
        backend.romajiDraftReady("romaji-token", "[00:01.000]Nihongo");
        tryCompare(form, "opened", true);
        compare(formTabStops(form).join(","), "lyrics-variant-cancel,lyrics-variant-name-input,lyrics-variant-language-input,lyrics-variant-script-input,lyrics-variant-source-input,lyrics-variant-content-input,lyrics-variant-submit");
    }
    // The form gives the focus back to what opened it. The queue form keeps today's return to the queue list
    // (test_queueVariantEscapeCancelsOnlyThePreparedTargetAndRestoresFocus); romaji goes back to the ⋯
    // (test_reviewsGeneratedRomajiBeforeSavingIt).
    function test_formFocusReturnsToItsOpener() {
        openPanel();
        const form = findChild(shell, "lyrics-variant-form");
        const add = findChild(shell, "lyrics-variant-add");
        mouseClick(add);
        tryCompare(form, "opened", true);
        keyClick(Qt.Key_Escape);
        tryCompare(form, "visible", false);
        tryCompare(add, "activeFocus", true);

        chooseMoreAction("lyrics-variant-save-current");
        tryCompare(form, "opened", true);
        keyClick(Qt.Key_Escape);
        tryCompare(form, "visible", false);
        tryCompare(findChild(shell, "lyrics-variant-more"), "activeFocus", true);

        // Editing a version that is not the one in use: the × gives the focus to the list, on the edited version.
        chooseRowAction(2, "lyrics-variant-edit");
        tryCompare(form, "opened", true);
        mouseClick(formPart(form, "lyrics-variant-cancel"));
        tryCompare(form, "visible", false);
        const list = findChild(shell, "lyrics-variants-list");
        tryCompare(list, "activeFocus", true);
        compare(list.currentIndex, 2);
        compare(backend.selectedVariantId, "");
    }
    // True when no view of the window or of its popups is moving and no scroll bar is halfway through its fade.
    function capturesSettled(item) {
        if (!item)
            return true;
        if (item.moving === true)
            return false;
        if (item.policy !== undefined && item.size !== undefined && item.contentItem && item.contentItem.opacity !== 0 && item.contentItem.opacity !== 1)
            return false;
        for (let index = 0; index < item.children.length; ++index) {
            if (!capturesSettled(item.children[index]))
                return false;
        }
        return true;
    }
    function captureVariants(count) {
        const shapes = [
            {
                name: "Original",
                language: "ja",
                script: "Jpan",
                source: "Encarte do disco",
                kind: "original",
                generated: false,
                synchronized: true
            },
            {
                name: "Romaji",
                language: "ja",
                script: "Latn",
                source: "",
                kind: "romanized",
                generated: true,
                synchronized: false
            },
            {
                name: "Tradução",
                language: "pt",
                script: "Latn",
                source: "Minha tradução",
                kind: "translation",
                generated: false,
                synchronized: true
            }
        ];
        const variants = [];
        for (let index = 0; index < count; ++index) {
            const shape = shapes[index % shapes.length];
            variants.push(Object.assign({}, shape, {
                id: String(index + 1),
                name: index < shapes.length ? shape.name : shape.name + " " + (Math.floor(index / shapes.length) + 1)
            }));
        }
        return variants;
    }
    // Captures of the versions (slice 12): the list with the second row in use and the menu of the third open, the
    // recovery notice over a list that scrolls, and the add form with its error. They are evidence for visual review;
    // the player stays as it was and no scene plays sound.
    function test_versionsCaptures_data() {
        const rows = [];
        for (const scene of ["versoes", "versoes-aviso", "formulario"]) {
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
    function test_versionsCaptures(data) {
        const contract = testProductUiContract; // qmllint disable unqualified
        const savedTheme = presenter.themePreference;
        const state = presenter.playbackState;
        const plays = driver.localPlayCount();
        // The product contract, as the app paints it, with the theme of the local presenter.
        shell.destroy();
        shell = createTemporaryObject(productShellComponent, null);
        verify(shell);
        try {
            shell.width = data.width;
            shell.height = data.height;
            shell.requestActivate();
            tryVerify(function () {
                return testCase.shell.active;
            });
            verify(presenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme) || presenter.themePreference === (data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme));
            tryCompare(contract, "darkTheme", data.dark);
            tryCompare(shell.contentItem, "width", data.width);
            tryCompare(shell.contentItem, "height", data.height);
            backend.title = "Maré de Vidro";
            backend.artist = "Lia Campos";
            backend.currentLine = "Maré de vidro, leva o que eu não disse";
            backend.variants = captureVariants(data.scene === "versoes-aviso" ? 8 : 3);
            backend.selectedVariantId = "1";
            if (data.scene === "versoes-aviso") {
                backend.variantsStatusText = "Não foi possível confirmar se a versão foi salva. Tente salvar novamente ou recarregue as versões do disco.";
                backend.variantsHasPendingChange = true;
                backend.variantsCanRetrySave = true;
            }
            const panel = openPanel();
            const list = findChild(shell, "lyrics-variants-list");
            if (data.scene !== "versoes-aviso")
                tryCompare(list, "activeFocus", true);
            if (data.scene === "versoes") {
                compare(list.rows.length, 5);
                compare(list.selectedKey, "1");
                compare(list.currentIndex, 1);
                keyClick(Qt.Key_Down);
                tryCompare(list, "currentIndex", 2);
                keyClick(Qt.Key_Menu);
                const menu = findChild(shell, "lyrics-variant-row-menu");
                tryCompare(menu, "opened", true);
                compare(backend.selectedVariantId, "1");
            } else if (data.scene === "versoes-aviso") {
                compare(list.rows.length, 10);
                const notice = findChild(shell, "lyrics-variants-recovery");
                verify(notice.visible);
                compare(findChild(shell, "lyrics-variants-recovery-primary").text, "Tentar salvar novamente");
                verify(findChild(shell, "lyrics-variants-recovery-secondary").visible);
                // A change waits to be saved: the list cannot choose, and the focus opens on the notice's primary.
                tryCompare(findChild(shell, "lyrics-variants-recovery-primary"), "activeFocus", true);
                verify(list.contentHeight > list.height, "the versions scroll inside the list");
            } else {
                const add = findChild(shell, "lyrics-variant-add");
                add.forceActiveFocus(Qt.TabFocusReason);
                keyClick(Qt.Key_Return);
                const form = findChild(shell, "lyrics-variant-form");
                tryCompare(form, "opened", true);
                formPart(form, "lyrics-variant-name-input").text = "Tradução livre";
                formPart(form, "lyrics-variant-language-input").text = "pt";
                formPart(form, "lyrics-variant-content-input").text = "[00:12.00]Maré de vidro, leva o que eu não disse\n[00:18.40]Volta na areia o que ficou";
                backend.rejectSaves = true;
                const submit = formPart(form, "lyrics-variant-submit");
                submit.forceActiveFocus(Qt.TabFocusReason);
                keyClick(Qt.Key_Return);
                const error = formPart(form, "lyrics-variant-form-error");
                tryCompare(error, "visible", true);
                verify(waitForPolish(shell));
                form.reveal(error);
                compare(backend.calls.length, 0);
            }
            tryVerify(function () {
                return testCase.capturesSettled(testCase.shell.contentItem.parent);
            }, 2000, "the views and scroll bars stopped moving");
            verify(waitForPolish(shell));
            shell.update();
            verify(waitForRendering(shell.contentItem));
            const image = grabImage(shell.contentItem);
            compare(image.width, data.width);
            compare(image.height, data.height);
            const artifact = driver.artifactPath("aurora-letras-" + data.scene + "-" + data.width + "-" + (data.dark ? "dark" : "light") + ".png");
            if (artifact.length > 0)
                image.save(artifact);
            compare(driver.localPlayCount(), plays, "the versions never ask the player to play");
            compare(presenter.playbackState, state, "the captures never start or stop the audio");
            verify(panel.opened);
        } finally {
            presenter.setThemePreference(savedTheme);
        }
    }
}
