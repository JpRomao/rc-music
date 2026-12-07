import QtQuick
import QtTest
import MusicPlayer.M0

// The high contrast captures of the lyrics dialogs (slice 12): the versions with the menu of a row open, the recovery
// notice over a list that scrolls, the confirmation of a removal with its danger button, and the LRCLIB results with
// the chips, the format switch and the preview. They live in their own file because a second shell in the
// process of another test aborted a run in slice 11. The scenes are the ones of tst_lyrics_variants and tst_lyrics;
// they are evidence for visual review, and no scene plays sound or uses the network.
TestCase {
    id: testCase
    name: "LyricsDialogsContrast"
    when: windowShown
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    readonly property PlayerPresenter presenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property var backend: lyricsBackend
    property var shell

    // The lyrics binding as the versions and the LRCLIB search read it; every action only records its name.
    QtObject {
        id: lyricsBackend
        property string title: "Maré de Vidro"
        property string artist: "Lia Campos"
        property string album: "Depois da Chuva"
        property int durationMs: 246000
        property string statusText: "Letra sincronizada"
        property string currentLine: "Maré de vidro, leva o que eu não disse"
        property string previousLine: ""
        property string nextLine: "Volta na areia o que ficou"
        property string plainText: ""
        property bool hasSyncedLyrics: true
        property bool busy: false
        property bool canSearch: true
        property var onlineLyricsCandidates: []
        readonly property int selectedOnlineLyricsCandidate: -1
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
        property bool recordingSearchBusy: false
        property string recordingSearchStatus: ""
        property string recordingSearchRevision: "query-1"
        property var recordingCandidates: []
        property bool canSaveRecording: true
        property var calls: []
        function record(action) {
            calls = calls.concat([action]);
            return true;
        }
        function searchRecordings(title, artist, album, durationMs) {
            return record("searchRecordings");
        }
        function previewRecording(index, format, revision) {
            return revision === recordingSearchRevision && index === 1 && format === 0 ? "<b>Other recording</b>" : "";
        }
        function useRecording(index, format, revision) {
            return record("useRecording");
        }
        function saveManagedRecording(index, format, name, revision) {
            return record("saveManagedRecording");
        }
        function cancelRecordingSearch() {
            recordingSearchBusy = false;
            recordingCandidates = [];
        }
        function selectVariant(id) {
            return record("select");
        }
        function addVariant(name, language, script, source, kind, content, generated) {
            return record("add");
        }
        function saveCurrentLyrics(name, language, script, kind, revision) {
            return record("saveCurrent");
        }
        function removeVariant(id) {
            return record("remove");
        }
        function prepareVariantEdit(id) {
            record("prepareEdit");
            return {};
        }
        function cancelVariantEdit(token) {
        }
        function retryVariantsSave() {
            return record("retry");
        }
        function reloadVariants() {
            return record("reload");
        }
    }
    Component {
        id: shellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testCase.presenter
            lyrics: testCase.backend
        }
    }
    function init() {
        driver.resetLocalScenario();
        driver.setHighContrast(false, false);
        backend.variants = [
            {
                id: "1",
                name: "Original",
                language: "ja",
                script: "Jpan",
                source: "Encarte do disco",
                kind: "original",
                generated: false,
                synchronized: true
            },
            {
                id: "2",
                name: "Romaji",
                language: "ja",
                script: "Latn",
                source: "",
                kind: "romanized",
                generated: true,
                synchronized: false
            },
            {
                id: "3",
                name: "Tradução",
                language: "pt",
                script: "Latn",
                source: "Minha tradução",
                kind: "translation",
                generated: false,
                synchronized: true
            }
        ];
        backend.selectedVariantId = "1";
        backend.variantsStatusText = "Versões guardadas";
        backend.variantsHasPendingChange = false;
        backend.variantsCanRetrySave = false;
        backend.recordingSearchBusy = false;
        backend.recordingCandidates = [];
        backend.calls = [];
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
        tryCompare(shell.contentItem, "width", 1440);
        tryCompare(shell.contentItem, "height", 900);
        driver.enqueueLocalSelection(["C:/Music/lyrics-contrast.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
    }
    function cleanup() {
        driver.setHighContrast(false, false);
        if (shell)
            shell.destroy();
        shell = null;
        wait(0);
        driver.resetLocalScenario();
    }
    function openDrawerAction(name) {
        const reader = findChild(shell, "lyrics-reader");
        if (!reader.visible) {
            const player = findChild(shell, "player-lyrics");
            tryVerify(() => player.enabled);
            mouseClick(player);
            tryCompare(reader, "opened", true);
        }
        const control = findChild(shell, name);
        tryVerify(() => control.visible && control.enabled, 5000, name + " is available");
        // The toolbar lays out on the next frame.
        verify(waitForPolish(shell));
        mouseClick(control);
    }
    function recording(id, title, album, durationMs, formats, instrumental = false) {
        return {
            id: id,
            title: title,
            artist: "Lia",
            album: album,
            durationMs: durationMs,
            instrumental: instrumental,
            formats: formats
        };
    }
    function synced() {
        return {
            label: "Sincronizada",
            synchronized: true
        };
    }
    function plain() {
        return {
            label: "Texto simples",
            synchronized: false
        };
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
    function test_highContrastCaptures_data() {
        return [
            {
                tag: "versoes-1440-hc",
                scene: "versoes"
            },
            {
                tag: "versoes-aviso-1440-hc",
                scene: "versoes-aviso"
            },
            {
                tag: "versoes-excluir-1440-hc",
                scene: "versoes-excluir"
            },
            {
                tag: "lrclib-1440-hc",
                scene: "lrclib"
            }
        ];
    }
    function test_highContrastCaptures(data) {
        const contract = testProductUiContract; // qmllint disable unqualified
        const state = presenter.playbackState;
        const plays = driver.localPlayCount();
        driver.setHighContrast(true, false);
        tryCompare(contract, "highContrast", true);
        if (data.scene === "versoes-aviso") {
            // Eight versions: the list scrolls, so the bar shows beside the rows.
            const more = [];
            for (let index = 4; index <= 8; ++index) {
                more.push(Object.assign({}, backend.variants[index % 3], {
                    id: String(index),
                    name: backend.variants[index % 3].name + " " + index
                }));
            }
            backend.variants = backend.variants.concat(more);
            backend.variantsStatusText = "Não foi possível confirmar se a versão foi salva. Tente salvar novamente ou recarregue as versões do disco.";
            backend.variantsHasPendingChange = true;
            backend.variantsCanRetrySave = true;
            openDrawerAction("lyrics-drawer-versions");
            const panel = findChild(shell, "lyrics-variants-panel");
            tryCompare(panel, "opened", true);
            const list = findChild(shell, "lyrics-variants-list");
            compare(list.rows.length, 10);
            verify(findChild(shell, "lyrics-variants-recovery").visible);
            tryCompare(findChild(shell, "lyrics-variants-recovery-primary"), "activeFocus", true);
            verify(list.contentHeight > list.height, "the versions scroll inside the list");
            verify(findChild(list, "lyrics-variants-list-scrollbar").visible, "the bar shows on a list that scrolls");
        } else if (data.scene === "versoes-excluir") {
            openDrawerAction("lyrics-drawer-versions");
            const panel = findChild(shell, "lyrics-variants-panel");
            tryCompare(panel, "opened", true);
            const list = findChild(shell, "lyrics-variants-list");
            tryCompare(list, "activeFocus", true);
            verify(!findChild(list, "lyrics-variants-list-scrollbar").visible, "no bar on a list that does not scroll");
            keyClick(Qt.Key_Down);
            tryCompare(list, "currentIndex", 2);
            keyClick(Qt.Key_Menu);
            const menu = findChild(shell, "lyrics-variant-row-menu");
            tryCompare(menu, "opened", true);
            let remove = null;
            for (let index = 0; index < menu.count; ++index) {
                if (menu.itemAt(index) && menu.itemAt(index).objectName === "lyrics-variant-remove")
                    remove = menu.itemAt(index);
            }
            verify(remove && remove.enabled);
            mouseClick(remove);
            tryCompare(menu, "visible", false);
            const confirmation = findChild(shell, "lyrics-variant-confirm");
            tryCompare(confirmation, "opened", true);
            const confirm = findChild(confirmation.contentItem, "lyrics-variant-confirm-confirm");
            verify(confirm && confirm.visible && confirm.enabled);
            compare(confirm.kind, AuroraButton.DangerFilled);
            mouseMove(findChild(confirmation.contentItem, "dialog-title"), 1, 1);
        } else if (data.scene === "versoes") {
            openDrawerAction("lyrics-drawer-versions");
            const panel = findChild(shell, "lyrics-variants-panel");
            tryCompare(panel, "opened", true);
            const list = findChild(shell, "lyrics-variants-list");
            tryCompare(list, "activeFocus", true);
            compare(list.rows.length, 5);
            compare(list.currentIndex, 1);
            keyClick(Qt.Key_Down);
            tryCompare(list, "currentIndex", 2);
            keyClick(Qt.Key_Menu);
            tryCompare(findChild(shell, "lyrics-variant-row-menu"), "opened", true);
        } else {
            openDrawerAction("lyrics-drawer-search");
            const dialog = findChild(shell, "lyrics-query-dialog");
            tryCompare(dialog, "opened", true);
            const submit = findChild(shell, "lyrics-query-submit");
            tryVerify(() => submit.visible && submit.enabled);
            mouseClick(submit);
            backend.recordingCandidates = [recording("1", "Maré de Vidro", "Depois da Chuva", 246000, [synced()]), recording("2", "Maré de Vidro (ao vivo)", "Teatro Municipal", 261000, [synced(), plain()]), recording("3", "Maré de Vidro", "Singles", 245000, [], true), recording("4", "Maré de Vidro (versão estendida)", "Depois da Chuva — edição especial", 247000, [plain()]), recording("5", "Maré de Vidro", "", 246000, [plain()]), recording("6", "Maré de Vidro (acústica)", "Sessões", 244000, [synced(), plain()])];
            const list = findChild(shell, "lyrics-recording-choice");
            tryVerify(() => list.visible && list.rows.length === 6);
            verify(waitForPolish(shell));
            tryVerify(() => list.rowAt(1) !== null);
            mouseClick(list.rowAt(1));
            const format = findChild(shell, "lyrics-recording-format");
            tryVerify(() => format.visible);
            compare(format.currentIndex, -1);
            verify(waitForPolish(shell));
            mouseClick(findChild(format, "lyrics-recording-format-0"));
            tryCompare(findChild(shell, "lyrics-recording-preview"), "text", "<b>Other recording</b>");
            mouseMove(findChild(dialog.contentItem, "dialog-title"), 1, 1);
            verify(waitForPolish(shell));
            dialog.reveal(format);
        }
        tryVerify(function () {
            return testCase.capturesSettled(testCase.shell.contentItem.parent);
        }, 2000, "the views and scroll bars stopped moving");
        verify(waitForPolish(shell));
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, 1440);
        compare(image.height, 900);
        const artifact = driver.artifactPath("aurora-letras-" + data.tag + ".png");
        if (artifact.length > 0)
            image.save(artifact);
        compare(backend.calls, ["searchRecordings"].slice(0, data.scene === "lrclib" ? 1 : 0), "the captures only search, on the fake LRCLIB");
        compare(driver.localPlayCount(), plays, "the captures never ask the player to play");
        compare(presenter.playbackState, state, "the captures never start or stop the audio");
    }
}
