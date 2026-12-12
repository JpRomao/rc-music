import QtQuick
import QtTest
import MusicPlayer.M0
import "QuickTestSupport.js" as Support

// "Editar informações" over the whole window: the dialog the binding opens, the notice of what went wrong and the
// queue's menu. The other pages test their own menu entries.
TestCase {
    id: testCase
    name: "SongEdit"
    when: windowShown
    readonly property PlayerPresenter presenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    property var shell: null
    readonly property var fieldNames: ["song-edit-title", "song-edit-artist", "song-edit-album", "song-edit-year", "song-edit-track"]

    QtObject {
        id: fake
        property string title: "Mar"
        property string artist: "Lia"
        property string album: ""
        property string year: "1999"
        property string track: "3"
        property string fileName: "Mar - Lia"
        property string problem: ""
        property var calls: []
        // The fields the next save refuses.
        property var refuse: []
        // The files of the queue by the ID of their rows.
        property var queued: ({})
        // What editMany() found in common.
        property int manyCount: 3
        property int manySkipped: 0
        property string manyArtist: "Lia"
        property string manyAlbum: ""
        property string manyYear: "1999"
        property bool artistVaries: false
        property bool albumVaries: true
        property bool yearVaries: false
        signal opened
        signal openedMany
        function saveMany(fields) {
            calls = calls.concat(["many:" + JSON.stringify(fields)]);
            return refuse;
        }
        function canEdit(path) {
            return path.toLowerCase().endsWith(".mp3");
        }
        function queuedFile(id) {
            return queued[id] ?? "";
        }
        function editFile(path) {
            calls = calls.concat(["file:" + path]);
        }
        function editDownload(jobId) {
            calls = calls.concat(["download:" + jobId]);
        }
        function save(newTitle, newArtist, newAlbum, newYear, newTrack) {
            calls = calls.concat(["save:" + [newTitle, newArtist, newAlbum, newYear, newTrack].join("|")]);
            return refuse;
        }
        function dismissProblem() {
            problem = "";
        }
    }
    Component {
        id: shellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testCase.presenter
            songEdit: fake
        }
    }

    Component {
        id: productShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testCase.presenter
            songEdit: fake
        }
    }

    function init() {
        driver.resetLocalScenario();
        fake.calls = [];
        fake.refuse = [];
        fake.queued = ({});
        fake.problem = "";
        fake.album = "";
        fake.manyCount = 3;
        fake.manySkipped = 0;
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        shell.requestActivate();
        tryVerify(() => shell.active);
    }
    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        presenter.setThemePreference(PlayerPresenter.LightTheme);
        driver.resetLocalScenario();
    }
    function dialog() {
        return findChild(shell, "song-edit");
    }
    function field(name) {
        const found = findChild(dialog().contentItem, name);
        verify(found, name);
        return found;
    }
    function values() {
        return fieldNames.map(name => field(name).text);
    }
    function openDialog() {
        fake.opened();
        verify(dialog(), "the dialog is made when it is needed");
        tryCompare(dialog(), "opened", true);
    }

    function manyDialog() {
        return findChild(shell, "song-edit-many");
    }
    function manyField(name) {
        const found = findChild(manyDialog().contentItem, "song-edit-many-" + name);
        verify(found, name);
        return found;
    }
    function openManyDialog() {
        fake.openedMany();
        verify(manyDialog(), "the dialog is made when it is needed");
        tryCompare(manyDialog(), "opened", true);
    }

    function test_manyOpensWithCommonValuesAndVariesHint() {
        verify(!manyDialog());
        const before = shell.activeFocusItem;
        openManyDialog();
        compare(manyDialog().title, "Editar 3 músicas");
        compare(findChild(manyDialog().contentItem, "song-edit-many-advice").text, "O nome e o arquivo de cada música não mudam.");
        compare(["artist", "album", "year"].map(name => manyField(name).text), ["Lia", "", "1999"]);
        compare(["artist", "album", "year"].map(name => manyField(name).Accessible.name), ["Artista", "Álbum", "Ano"]);
        compare(manyField("album").placeholderText, "Vários", "the songs differ there");
        compare(manyField("artist").placeholderText, "");
        verify(!findChild(manyDialog().contentItem, "song-edit-many-skipped").visible);
        verify(!findChild(manyDialog().contentItem, "song-edit-title"), "the name is not edited for all");
        tryCompare(manyField("artist"), "activeFocus", true);
        verify(!shell.windowShortcutsEnabled, "the keys belong to the form");
        mouseClick(findChild(manyDialog().contentItem, "song-edit-many-cancel"));
        tryCompare(manyDialog(), "visible", false);
        compare(fake.calls, []);
        tryCompare(shell, "activeFocusItem", before);
        fake.manyCount = 1;
        openManyDialog();
        compare(manyDialog().title, "Editar 1 música");
    }
    function test_manySavesOnlyTouchedFields() {
        openManyDialog();
        manyField("album").text = "Costa";
        // Typed and put back: untouched.
        manyField("year").text = "2000";
        manyField("year").text = "1999";
        mouseClick(findChild(manyDialog().contentItem, "song-edit-many-save"));
        compare(fake.calls, ['many:{"album":"Costa"}']);
        tryCompare(manyDialog(), "visible", false);
        // An emptied field clears it in all; Enter saves from any field.
        fake.calls = [];
        openManyDialog();
        compare(manyField("album").text, "", "the next time starts from the songs again");
        manyField("artist").text = "";
        manyField("artist").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(fake.calls, ['many:{"artist":""}']);
        tryCompare(manyDialog(), "visible", false);
        // Nothing touched: nothing is saved.
        fake.calls = [];
        openManyDialog();
        mouseClick(findChild(manyDialog().contentItem, "song-edit-many-save"));
        compare(fake.calls, []);
        tryCompare(manyDialog(), "visible", false);
    }
    function test_aVariedFieldCanBeCleared() {
        openManyDialog();
        manyField("album").text = "x";
        manyField("album").text = "";
        mouseClick(findChild(manyDialog().contentItem, "song-edit-many-save"));
        compare(fake.calls, ['many:{"album":""}'], "emptied, it clears the album of every song");
    }
    function test_spacesAroundACommonValueChangeNothing() {
        openManyDialog();
        manyField("artist").text = " Lia ";
        mouseClick(findChild(manyDialog().contentItem, "song-edit-many-save"));
        compare(fake.calls, []);
    }
    function test_manyShowsFieldErrors() {
        openManyDialog();
        fake.refuse = ["year"];
        manyField("year").text = "abc";
        mouseClick(findChild(manyDialog().contentItem, "song-edit-many-save"));
        compare(fake.calls, ['many:{"year":"abc"}']);
        verify(manyDialog().visible, "a refused field keeps the form open");
        const error = name => findChild(manyDialog().contentItem, "song-edit-many-" + name + "-error");
        compare(["artist", "album", "year"].filter(name => error(name).visible), ["year"]);
        compare(error("year").text, "Use um número de 1 a 9999.");
        tryCompare(manyField("year"), "activeFocus", true);
    }
    function test_manyEscapeChangesNothing() {
        openManyDialog();
        manyField("artist").text = "Ana";
        keyClick(Qt.Key_Escape);
        tryCompare(manyDialog(), "visible", false);
        compare(fake.calls, []);
    }
    function test_manyTellsAboutSkipped_data() {
        return [
            {
                tag: "one",
                skipped: 1,
                text: "1 música não pode ser editada e fica como estava."
            },
            {
                tag: "many",
                skipped: 2,
                text: "2 músicas não podem ser editadas e ficam como estavam."
            }
        ];
    }
    function test_manyTellsAboutSkipped(data) {
        fake.manySkipped = data.skipped;
        openManyDialog();
        const skipped = findChild(manyDialog().contentItem, "song-edit-many-skipped");
        verify(skipped.visible);
        compare(skipped.text, data.text);
    }
    function test_theFormStartsWithWhatTheSongHas() {
        verify(!dialog());
        verify(shell.windowShortcutsEnabled);
        const before = shell.activeFocusItem;
        openDialog();
        compare(dialog().title, "Editar informações");
        compare(findChild(dialog().contentItem, "song-edit-advice").text, "O nome do arquivo não muda.");
        compare(values(), ["Mar", "Lia", "", "1999", "3"]);
        compare(fieldNames.map(name => field(name).Accessible.name), ["Nome", "Artista", "Álbum", "Ano", "Faixa"]);
        compare(field("song-edit-title").placeholderText, "Mar - Lia", "without a name, the song goes by its file");
        tryCompare(field("song-edit-title"), "activeFocus", true);
        compare(field("song-edit-title").cursorPosition, 0);
        verify(!shell.windowShortcutsEnabled, "the keys belong to the form");
        verify(!findChild(shell, "source-drop-area").enabled, "nothing is dropped on it");
        // Year and track share a row.
        compare(field("song-edit-year").mapToItem(null, 0, 0).y, field("song-edit-track").mapToItem(null, 0, 0).y);
        mouseClick(findChild(dialog().contentItem, "song-edit-cancel"));
        tryCompare(dialog(), "visible", false);
        compare(fake.calls, []);
        tryVerify(() => shell.windowShortcutsEnabled);
        tryCompare(shell, "activeFocusItem", before);
    }
    function test_savingSendsWhatWasTyped() {
        openDialog();
        field("song-edit-title").text = "Mar aberto";
        field("song-edit-album").text = "Costa";
        mouseClick(findChild(dialog().contentItem, "song-edit-save"));
        compare(fake.calls, ["save:Mar aberto|Lia|Costa|1999|3"]);
        tryCompare(dialog(), "visible", false);
        // The next time starts from the song again.
        openDialog();
        compare(values(), ["Mar", "Lia", "", "1999", "3"]);
    }
    function test_enterSavesFromAnyField_data() {
        return fieldNames.map(name => ({
                    tag: name
                }));
    }
    function test_enterSavesFromAnyField(data) {
        openDialog();
        field(data.tag).forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(fake.calls, ["save:Mar|Lia||1999|3"]);
        tryCompare(dialog(), "visible", false);
    }
    function test_escapeLeavesTheSongAsItWas() {
        openDialog();
        field("song-edit-title").text = "Outro";
        keyClick(Qt.Key_Escape);
        tryCompare(dialog(), "visible", false);
        compare(fake.calls, []);
    }
    function test_aRefusedFieldSaysWhy() {
        openDialog();
        fake.refuse = ["artist", "year"];
        mouseClick(findChild(dialog().contentItem, "song-edit-save"));
        compare(fake.calls.length, 1);
        verify(dialog().visible);
        tryCompare(field("song-edit-artist"), "activeFocus", true);
        const error = name => findChild(dialog().contentItem, name + "-error");
        compare(fieldNames.filter(name => error(name).visible), ["song-edit-artist", "song-edit-year"]);
        compare(error("song-edit-artist").text, "Este texto é longo demais.");
        compare(error("song-edit-year").text, "Use um número de 1 a 9999.");
        compare(field("song-edit-year").Accessible.description, "Use um número de 1 a 9999.");
        fake.refuse = [];
        keyClick(Qt.Key_Return);
        compare(fake.calls.length, 2);
        tryCompare(dialog(), "visible", false);
        // The errors do not come back with the dialog.
        openDialog();
        compare(fieldNames.filter(name => error(name).visible), []);
    }
    function test_theFormFitsTheSmallestWindow() {
        shell.width = shell.minimumWidth;
        shell.height = shell.minimumHeight;
        openDialog();
        verify(waitForRendering(shell.contentItem));
        for (const name of ["song-edit-cancel", "song-edit-save"]) {
            const button = findChild(dialog().contentItem, name);
            const corner = button.mapToItem(null, button.width, button.height);
            verify(corner.x <= shell.width && corner.y <= shell.height, name);
        }
    }
    function test_aProblemIsShownUntilDismissed() {
        const notice = findChild(shell, "song-edit-problem");
        verify(notice);
        verify(!notice.visible);
        fake.problem = "Não foi possível abrir as informações de “Mar”.";
        tryCompare(notice, "visible", true);
        compare(notice.advice, fake.problem);
        compare(notice.tone, AuroraNotice.Warning);
        verify(waitForRendering(shell.contentItem));
        const footer = findChild(shell, "player-footer");
        verify(notice.x >= 0 && notice.x + notice.width <= shell.width);
        verify(notice.y >= 0 && notice.y + notice.height <= footer.y);
        mouseClick(findChild(shell, "song-edit-problem-dismiss"));
        compare(fake.problem, "");
        verify(!notice.visible);
    }

    function test_songEditCaptures_data() {
        const rows = [];
        for (const scene of ["form", "refused", "problem", "menu", "details"]) {
            for (const size of [[1440, 900], [720, 520]]) {
                for (const dark of [false, true])
                    rows.push({
                        tag: scene + "-" + size[0] + "-" + (dark ? "dark" : "light"),
                        scene: scene,
                        width: size[0],
                        height: size[1],
                        dark: dark
                    });
            }
        }
        return rows;
    }
    function test_songEditCaptures(data) {
        // The product contract, as the app paints it, with the theme of the local presenter.
        shell.destroy();
        shell = createTemporaryObject(productShellComponent, null);
        verify(shell);
        shell.width = data.width;
        shell.height = data.height;
        shell.requestActivate();
        tryVerify(() => shell.active);
        presenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme);
        tryCompare(shell.uiContract, "darkTheme", data.dark);
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        if (data.scene === "form" || data.scene === "refused") {
            fake.album = "Costa";
            openDialog();
            if (data.scene === "refused") {
                fake.refuse = ["year"];
                field("song-edit-year").text = "mil";
                mouseClick(findChild(dialog().contentItem, "song-edit-save"));
                tryCompare(field("song-edit-year"), "activeFocus", true);
            }
        } else if (data.scene === "problem") {
            fake.problem = "Não foi possível mudar as informações de “Mar aberto”. O arquivo pode estar protegido contra gravação.";
            tryCompare(findChild(shell, "song-edit-problem"), "visible", true);
        } else {
            const list = seedQueue(["C:/Music/Maré alta - Lia Campos.mp3", "C:/Music/Sol de março - Vento Lento.mp3"]);
            if (data.scene === "menu") {
                queueEntry(list, 1);
            } else {
                shell.setQueueOpen(false);
                findChild(shell, "track-details-playing").forceActiveFocus(Qt.TabFocusReason);
                keyClick(Qt.Key_Return);
                tryCompare(findChild(shell, "track-details-panel"), "opened", true);
            }
        }
        Support.capturesSettled(testCase, shell.contentItem);
        verify(waitForPolish(shell));
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, data.width);
        compare(image.height, data.height);
        const artifact = driver.artifactPath("aurora-song-edit-" + data.scene + "-" + data.width + "-" + (data.dark ? "dark" : "light") + ".png");
        if (artifact.length > 0)
            image.save(artifact);
    }
    function seedQueue(paths) {
        driver.enqueueLocalSelection(paths);
        verify(presenter.openAudio());
        const list = findChild(shell, "queue-list");
        tryCompare(list, "count", paths.length);
        driver.publishLocalReady();
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        shell.setQueueOpen(true);
        tryVerify(() => list.visible && list.activeFocus);
        list.forceLayout();
        paths.forEach((path, index) => fake.queued[list.itemAtIndex(index).occurrenceId] = path);
        return list;
    }
    function queueEntry(list, index) {
        list.currentIndex = index;
        list.positionViewAtIndex(index, ListView.Contain);
        list.forceLayout();
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Menu);
        const menu = findChild(shell, "queue-row-menu");
        tryCompare(menu, "opened", true);
        return findChild(shell, "queue-menu-edit");
    }
    function test_theQueueEditsTheFileOfItsRow() {
        const list = seedQueue(["C:/Music/A.mp3", "C:/Music/B.mp3", "C:/Music/C.flac"]);
        let entry = queueEntry(list, 1);
        compare(entry.text, "Editar informações…");
        compare(entry.iconName, "pencil");
        verify(entry.visible && entry.enabled);
        mouseClick(entry);
        compare(fake.calls, [], "the form waits for the menu to close");
        const menu = findChild(shell, "queue-row-menu");
        tryCompare(menu, "visible", false);
        tryCompare(fake, "calls", ["file:C:/Music/B.mp3"]);
        // A menu that only closes asks for nothing.
        queueEntry(list, 0);
        keyClick(Qt.Key_Escape);
        tryCompare(menu, "visible", false);
        wait(0);
        compare(fake.calls.length, 1);
        entry = queueEntry(list, 2);
        verify(entry.visible && !entry.enabled);
        compare(entry.Accessible.description, "Só músicas em MP3 podem ter as informações editadas.");
    }
    function test_theHomeQueueEditsTheFileOfItsCard() {
        const list = seedQueue(["C:/Music/A.mp3", "C:/Music/B.mp3"]);
        verify(list);
        shell.setQueueOpen(false);
        const menu = findChild(shell, "home-queue-row-menu");
        verify(menu);
        compare(menu.songEdit, fake);
        compare(findChild(shell, "home-library-track-menu").songEdit, fake);
    }
    function test_withoutTheBindingTheMenuHasNoEntry() {
        shell.songEdit = null;
        const list = seedQueue(["C:/Music/A.mp3"]);
        const entry = queueEntry(list, 0);
        verify(!entry.visible);
        compare(entry.height, 0);
    }
    function test_theDetailsEditTheSongThatPlays() {
        seedQueue(["C:/Music/A.mp3"]);
        shell.setQueueOpen(false);
        tryVerify(() => presenter.detailsAvailable);
        const opener = findChild(shell, "track-details-playing");
        opener.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const panel = findChild(shell, "track-details-panel");
        tryCompare(panel, "opened", true);
        const edit = findChild(panel.contentItem, "details-edit");
        verify(edit);
        compare(edit.text, "Editar informações…");
        tryCompare(edit, "visible", true);
        // The taller card does not spread the rows of the one beside it.
        const rowY = name => findChild(panel.contentItem, name).mapToItem(null, 0, 0).y;
        tryVerify(() => rowY("details-container-value") === rowY("details-title-value"));
        compare(rowY("details-codec-value"), rowY("details-artist-value"));
        edit.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(fake.calls, ["file:C:/Music/A.mp3"]);
        // The form opens over the details and gives the focus back to the button.
        openDialog();
        tryCompare(field("song-edit-title"), "activeFocus", true);
        wait(0);
        verify(field("song-edit-title").activeFocus);
        keyClick(Qt.Key_Escape);
        tryCompare(dialog(), "visible", false);
        verify(panel.opened);
        tryCompare(edit, "activeFocus", true);
        shell.songEdit = null;
        verify(!edit.visible);
    }
}
