import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0
import "QuickTestSupport.js" as Support

TestCase {
    id: testCase
    name: "PlaylistsPanel"
    when: windowShown
    readonly property var scenarioFactory: testScenarioDriver // qmllint disable unqualified
    property var scenario: null
    readonly property var driver: scenario ? scenario.driver : null
    readonly property PlayerPresenter presenter: scenario ? scenario.presenter : null
    readonly property var backend: playlistsBackend
    property var shell
    property bool exitObserved: false
    // The captures set the theme of the shared presenter; cleanup() gives the light theme back even when a check fails.
    property bool themeChanged: false
    readonly property string saveFailure: "Não foi possível confirmar se a playlist foi salva. Tente salvar novamente ou recarregue do disco."
    readonly property string artworkBase: "qrc:/rc_music/avatars/avatar-"
    Connections {
        target: testCase.presenter
        function onLifecycleChanged() {
            if (testCase.presenter.exiting)
                testCase.exitObserved = true;
        }
    }
    QtObject {
        id: playlistsBackend
        property bool ready: true
        property bool busy: false
        property bool interactionAllowed: true
        property string statusText: "Playlists salvas"
        property string selectedPlaylistId: "1"
        property var playlists: []
        property var entries: []
        property bool canAddFiles: true
        property bool canReplaceFile: true
        property bool hasPendingChange: false
        readonly property bool canRetrySave: hasPendingChange && !busy && interactionAllowed && testCase.presenter !== null && !testCase.presenter.exiting
        property var calls: []
        // Actions the fake refuses, as the binding does when the name or the state is not accepted.
        property var refuse: []
        // What the player answers to a play or enqueue call: false is a refusal.
        property bool accept: true
        // True makes an accepted edit start a save at once, as the binding does: busy, with the change pending.
        property bool savesStartBusy: false
        function record(action, args) {
            calls = calls.concat([
                {
                    action: action,
                    args: args
                }
            ]);
            return refuse.indexOf(action) < 0;
        }
        function save(action, args) {
            const accepted = record(action, args);
            if (accepted && savesStartBusy) {
                busy = true;
                hasPendingChange = true;
            }
            return accepted;
        }
        function selectPlaylist(id) {
            selectedPlaylistId = id;
            return record("select", [id]);
        }
        function createPlaylist(name) {
            return save("create", [name]);
        }
        function renamePlaylist(id, name) {
            return save("rename", [id, name]);
        }
        function deletePlaylist(id) {
            return save("delete", [id]);
        }
        function setPlaylistVisibleToRoom(id, visible) {
            return record("visibility", [id, visible]);
        }
        function saveQueueAsPlaylist(name) {
            return save("saveQueue", [name]);
        }
        function addQueueToPlaylist(id) {
            return record("addQueue", [id]);
        }
        function requestAddFiles(id) {
            return record("addFiles", [id]);
        }
        function requestReplaceFile(id, entry) {
            return record("replaceFile", [id, entry]);
        }
        function removeEntry(id, entry) {
            return record("removeEntry", [id, entry]);
        }
        function moveEntry(id, entry, destination) {
            return record("moveEntry", [id, entry, destination]);
        }
        function enqueuePlaylist(id) {
            return record("enqueue", [id]);
        }
        function playPlaylistNow(id) {
            return record("playNow", [id]) && accept;
        }
        function playEntryNow(id, entry) {
            return record("playEntry", [id, entry]) && accept;
        }
        function enqueueEntry(id, entry) {
            return record("enqueueEntry", [id, entry]) && accept;
        }
        function retrySave() {
            return record("retrySave", []);
        }
        function discardPending() {
            return record("discardPending", []);
        }
        function discardUnsavedChange() {
            if (!record("discardUnsavedChange", []) || !canRetrySave)
                return false;
            hasPendingChange = false;
            ready = false;
            return true;
        }
        function retryLoad() {
            return record("retryLoad", []);
        }
    }
    // The library, as far as the playlists page asks it: the record of a path, by exact path, and the artwork base.
    QtObject {
        id: libraryBackend
        signal changed
        property string artworkBase: testCase.artworkBase
        property var records: ({})
        function recordForPath(path) {
            const record = records[path];
            return record !== undefined ? record : {};
        }
    }
    QtObject {
        id: optionalDownloads
        property bool canCloseAfterFinalSaveFailure: false
        property bool canRetryAdmission: false
        property bool canRetryFinalSave: false
        property bool canRetryStartup: false
        property bool canRenewNamespace: false
        property string warningText: ""
        property string statusText: "Downloads"
        property string importConsentJobId: ""
        property string importConsentToken: ""
        property string discardConsentJobId: ""
        property string discardConsentToken: ""
        property var jobsModel: null
    }
    QtObject {
        id: optionalBrowser
        property string errorText: ""
        signal errorChanged
        function open() {
        }
    }
    QtObject {
        id: optionalProfile
        readonly property bool needsSetup: false
        readonly property bool available: true
        readonly property string nickname: "Bia"
        readonly property url avatarSource: "qrc:/rc_music/avatars/avatar-01.svg"
        readonly property int avatarIndex: 0
        readonly property int avatarCount: 20
        function acceptsNickname(text) {
            return text.length > 0;
        }
    }
    // A room where the player is a guest (role 2): only what the shell and its pages read, with no network.
    QtObject {
        id: guestRoom
        property bool available: true
        property int role: 2
        property string state: "connected"
        property bool busy: false
        property string inviteLink: ""
        property ListModel members: ListModel {}
        property ListModel pendingRequests: ListModel {}
        property ListModel queue: ListModel {}
        property ListModel roles: ListModel {}
        property ListModel knownPeople: ListModel {}
        property ListModel catalog: ListModel {}
        property int permissions: 0
        property bool canSkip: false
        property bool canPause: false
        property bool canEditQueue: false
        property bool canAddFromRoom: false
        property bool canAddPlaylist: false
        property bool canUploadOwnTracks: false
        property bool uploading: false
        property bool roomPlaying: false
        property bool roomHasCurrent: false
        property bool rosterUnsaved: false
        readonly property int memberCount: members.count
        property string hostNickname: "Bia"
        property string errorText: ""
        property bool privacyNoticeRequired: false
        property int maxListeners: 5
        property bool untilRevoked: false
        readonly property int minimumListeners: 1
        readonly property int maximumListeners: 10
        readonly property int defaultListeners: 5
    }
    Component {
        id: shellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testCase.presenter
            playlists: testCase.backend
        }
    }
    // The product contract follows the theme preference of the local presenter, which the captures need for the dark theme.
    readonly property PlayerPresenter themePresenter: testLocalPlayerPresenter // qmllint disable unqualified
    Component {
        id: productShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testCase.presenter
            playlists: testCase.backend
        }
    }
    function init() {
        scenario = scenarioFactory.createDownloadsScenario();
        verify(scenario && driver && presenter);
        scenario.bindPlaylistExitState(backend);
        exitObserved = false;
        driver.resetLocalScenario();
        backend.ready = true;
        backend.busy = false;
        backend.interactionAllowed = true;
        backend.canAddFiles = true;
        backend.canReplaceFile = true;
        backend.hasPendingChange = false;
        backend.refuse = [];
        backend.accept = true;
        backend.savesStartBusy = false;
        backend.statusText = "Playlists salvas";
        backend.selectedPlaylistId = "1";
        backend.playlists = [
            {
                id: "1",
                name: "<b>Favoritas 日本</b>",
                count: 3
            },
            {
                id: "2",
                name: "Segunda",
                count: 0
            }
        ];
        backend.entries = [
            {
                id: "11",
                title: "<b>Faixa original</b>",
                path: "C:/Music/duplicate.mp3"
            },
            {
                id: "12",
                title: "<b>Faixa original</b>",
                path: "C:/Music/duplicate.mp3"
            },
            {
                id: "13",
                title: "Outra faixa",
                path: "C:/Music/other.mp3"
            }
        ];
        backend.calls = [];
        libraryBackend.records = {};
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
    }
    function cleanup() {
        if (themeChanged) {
            themePresenter.setThemePreference(PlayerPresenter.LightTheme);
            themeChanged = false;
        }
        if (shell)
            shell.destroy();
        shell = null;
        wait(0);
        if (scenario)
            verify(scenarioFactory.releaseDownloadsScenario(scenario));
        scenario = null;
    }
    function page() {
        return findChild(shell, "playlists-panel");
    }
    function clickVisible(item) {
        const surface = page();
        if (surface && surface.embedded) {
            surface.revealFocusedItem(item);
            verify(waitForPolish(shell));
            const point = item.mapToItem(shell.contentItem, 0, 0);
            verify(point.x >= 0 && point.y >= 0);
            verify(point.x + item.width <= shell.width + 1);
            verify(point.y + item.height <= findChild(shell, "player-footer").y + 1 || !shell.isInside(item, surface.contentItem));
        }
        mouseClick(item);
    }
    function openPanel() {
        const opener = findChild(shell, "playlists");
        verify(opener && opener.visible);
        clickVisible(opener);
        tryCompare(page(), "visible", true);
        verify(waitForPolish(shell));
    }
    function rowAt(listName, index) {
        const list = findChild(shell, listName);
        verify(list);
        list.positionViewAtIndex(index, ListView.Contain);
        verify(waitForPolish(shell));
        tryVerify(function () {
            return list.itemAtIndex(index) !== null;
        });
        return list.itemAtIndex(index);
    }
    // Puts the library in the page alone: the shell's other pages keep theirs.
    function useLibrary(records) {
        libraryBackend.records = records;
        page().library = libraryBackend;
        libraryBackend.changed();
    }
    function loadQueue() {
        driver.enqueueLocalSelection(["C:/Music/queued.mp3"]);
        verify(presenter.openAudio());
        tryCompare(presenter, "queueLoaded", true);
    }
    function openedDialog(name) {
        const dialog = findChild(shell, name);
        verify(dialog, name);
        tryCompare(dialog, "opened", true);
        return dialog;
    }
    function openedMenu(name) {
        const menu = findChild(shell, name);
        verify(menu, name);
        tryCompare(menu, "opened", true);
        return menu;
    }
    function closedMenu(menu) {
        tryCompare(menu, "visible", false);
        return menu;
    }
    // The items a person sees, in order: hidden items and separators take no room.
    function shownItems(menu) {
        const names = [];
        for (let index = 0; index < menu.count; ++index) {
            const item = menu.itemAt(index);
            if (item && item.visible && item.height > 0)
                names.push(item.objectName);
        }
        return names;
    }
    function menuItem(menu, name) {
        const item = findChild(menu, name);
        verify(item, name);
        return item;
    }
    function choose(menu, name) {
        const item = menuItem(menu, name);
        verify(item.visible && item.enabled, name);
        mouseClick(item);
    }
    function openPlaylistMenu() {
        clickVisible(findChild(shell, "playlist-more"));
        return openedMenu("playlist-menu");
    }
    function openTrackMenuAt(index) {
        const row = rowAt("playlist-entries", index);
        mouseClick(row, row.width / 2, row.height / 2, Qt.RightButton);
        return openedMenu("playlist-track-menu");
    }
    function submitName(value) {
        const dialog = openedDialog("playlist-name-dialog");
        const field = findChild(dialog, "playlist-name-dialog-name");
        verify(field);
        field.text = value;
        clickVisible(findChild(dialog, "playlist-name-dialog-confirm"));
        return dialog;
    }
    function openRename() {
        const menu = openPlaylistMenu();
        choose(menu, "playlist-menu-rename");
        return openedDialog("playlist-name-dialog");
    }
    function openDelete() {
        const menu = openPlaylistMenu();
        choose(menu, "playlist-menu-delete");
        return openedDialog("playlist-delete-dialog");
    }
    function lastCall(action) {
        verify(backend.calls.length > 0);
        const call = backend.calls[backend.calls.length - 1];
        compare(call.action, action);
        return call;
    }
    function callsOf(action) {
        return backend.calls.filter(call => call.action === action);
    }
    function useFavorites(count, visibleToRoom) {
        backend.playlists = [
            {
                id: "1",
                name: "Favoritas 日本 %2",
                count: count,
                visibleToRoom: visibleToRoom,
                coverPaths: ["C:/Music/known-a.mp3", "C:/Music/unknown.mp3", "C:/Music/known-b.mp3"]
            },
            {
                id: "2",
                name: "Segunda",
                count: 3,
                visibleToRoom: false,
                coverPaths: []
            }
        ];
    }
    function test_openingIsInertAndExternalTextIsPlain() {
        const state = presenter.playbackState;
        openPanel();
        compare(backend.calls.length, 0);
        const name = findChild(rowAt("playlists-list", 0), "playlist-row-name");
        const title = findChild(rowAt("playlist-entries", 0), "playlist-entry-title");
        compare(name.text, "<b>Favoritas 日本</b>");
        compare(name.textFormat, Text.PlainText);
        compare(title.text, "<b>Faixa original</b>");
        compare(title.textFormat, Text.PlainText);
        compare(presenter.playbackState, state);
    }
    function test_headerActionsAreSaveQueueAndNewPlaylist() {
        openPanel();
        const saveQueue = findChild(shell, "playlist-save-queue");
        verify(saveQueue && saveQueue.visible);
        compare(saveQueue.kind, AuroraButton.Tonal);
        compare(saveQueue.iconName, "queue");
        compare(saveQueue.text, "Salvar fila como playlist…");
        verify(!saveQueue.enabled, "an empty queue has nothing to save");
        const create = findChild(shell, "playlist-create");
        verify(create && create.visible && create.enabled);
        compare(create.kind, AuroraButton.Primary);
        compare(create.iconName, "plus");
        compare(create.text, "Nova playlist");
        compare(findChild(shell, "playlists-close"), null, "the Aurora page has no close button");
        loadQueue();
        tryCompare(saveQueue, "enabled", true);
        tryCompare(findChild(shell, "playlists-list"), "activeFocus", true);
        keyClick(Qt.Key_Escape);
        tryCompare(page(), "visible", false);
        tryCompare(findChild(shell, "playlists"), "activeFocus", true);
        compare(backend.calls.length, 0);
    }
    function test_chooserRowsShowMosaicCountAndRoom() {
        useFavorites(1, true);
        openPanel();
        useLibrary({
            "C:/Music/known-a.mp3": {
                recordId: "01.svg",
                title: "A",
                artist: "",
                available: true
            },
            "C:/Music/known-b.mp3": {
                recordId: "02.svg",
                title: "B",
                artist: "",
                available: true
            }
        });
        const list = findChild(shell, "playlists-list");
        const favorite = rowAt("playlists-list", 0);
        compare(favorite.objectName, "playlist-row-1");
        compare(favorite.height, 60);
        compare(findChild(favorite, "playlist-row-name").text, "Favoritas 日本 %2");
        compare(findChild(favorite, "playlist-row-meta").text, "1 faixa");
        const room = findChild(favorite, "playlist-row-room");
        verify(room && room.visible);
        compare(findChild(room, "playlist-row-room-text").text, "na sala");
        const people = findChild(room, "playlist-row-room-icon");
        compare(people.iconName, "people");
        compare(people.size, 14);
        compare(favorite.Accessible.name, "Favoritas 日本 %2, 1 faixa, Visível para a sala");
        const mosaic = findChild(favorite, "playlist-row-mosaic");
        compare(mosaic.size, 44);
        tryCompare(mosaic.artworkSources, "length", 2);
        compare(mosaic.artworkSources[0].toString(), artworkBase + "01.svg");
        compare(mosaic.artworkSources[1].toString(), artworkBase + "02.svg");
        const other = rowAt("playlists-list", 1);
        compare(findChild(other, "playlist-row-meta").text, "3 faixas");
        verify(!findChild(other, "playlist-row-room").visible);
        compare(other.Accessible.name, "Segunda, 3 faixas");
        compare(findChild(other, "playlist-row-mosaic").artworkSources.length, 0);
        compare(list.cacheBuffer, 0);
        compare(backend.calls.length, 0);
    }
    // Without an artwork folder a known file has no cover: no bare record id is built as a source.
    function test_artworkForIgnoresEmptyBase() {
        useFavorites(1, true);
        openPanel();
        libraryBackend.artworkBase = "";
        useLibrary({
            "C:/Music/known-a.mp3": {
                recordId: "01.svg",
                title: "A",
                artist: "",
                available: true
            }
        });
        const favorite = rowAt("playlists-list", 0);
        const mosaic = findChild(favorite, "playlist-row-mosaic");
        compare(mosaic.artworkSources.length, 0);
        libraryBackend.artworkBase = testCase.artworkBase;
    }
    // An empty playlist reads "Nenhuma faixa", in its row and on its card; one track stays "1 faixa".
    function test_emptyCountsReadNaturally() {
        for (const [count, text] of [[0, "Nenhuma faixa"], [1, "1 faixa"]]) {
            useFavorites(count, false);
            if (!page() || !page().visible)
                openPanel();
            const row = rowAt("playlists-list", 0);
            tryCompare(findChild(row, "playlist-row-meta"), "text", text);
            compare(row.Accessible.name, "Favoritas 日本 %2, " + text);
            tryCompare(findChild(findChild(shell, "playlist-card"), "playlist-detail-meta"), "text", text);
        }
    }
    function test_cardShowsTheOpenPlaylist() {
        useFavorites(3, false);
        openPanel();
        const card = findChild(shell, "playlist-card");
        verify(card && card.visible);
        const name = findChild(card, "playlist-detail-name");
        compare(name.text, "Favoritas 日本 %2");
        compare(name.font.family, shell.uiContract.headingFontFamily);
        compare(name.font.pixelSize, shell.uiContract.typeSection);
        compare(findChild(card, "playlist-detail-eyebrow").text, "PLAYLIST");
        compare(findChild(card, "playlist-detail-meta").text, "3 faixas");
        const visibility = findChild(card, "playlist-room-visibility");
        compare(visibility.Accessible.name, "Visível para a sala");
        compare(visibility.Accessible.description, "Quem está na sua sala pode ver esta playlist e, com permissão, adicionar faixas dela.");
        const enqueue = findChild(card, "playlist-enqueue");
        compare(enqueue.kind, AuroraButton.Tonal);
        compare(enqueue.iconName, "plus");
        compare(enqueue.text, "Adicionar à fila");
        compare(enqueue.Accessible.name, "Adicionar a playlist Favoritas 日本 %2 à fila");
        const addFiles = findChild(card, "playlist-add-files");
        compare(addFiles.kind, AuroraButton.Tonal);
        compare(addFiles.iconName, "file-audio");
        compare(addFiles.text, "Adicionar arquivos…");
        const more = findChild(card, "playlist-more");
        compare(more.iconName, "more");
        verify(more.tonal);
        compare(more.Accessible.name, "Mais ações para Favoritas 日本 %2");
        const play = findChild(card, "playlist-play");
        verify(play && play.visible);
        compare(backend.calls.length, 0);
    }
    function test_playlistMenuOffersRenameAddQueueAndDelete() {
        useFavorites(3, false);
        openPanel();
        let menu = openPlaylistMenu();
        compare(menu.title, "Favoritas 日本 %2");
        compare(shownItems(menu), ["playlist-menu-play", "playlist-menu-enqueue", "playlist-menu-separator-edit", "playlist-menu-add-queue", "playlist-menu-rename", "playlist-menu-separator-delete", "playlist-menu-delete"]);
        compare(menuItem(menu, "playlist-menu-play").text, "Tocar agora");
        compare(menuItem(menu, "playlist-menu-play").iconName, "play");
        compare(menuItem(menu, "playlist-menu-enqueue").iconName, "plus");
        compare(menuItem(menu, "playlist-menu-add-queue").text, "Adicionar faixas da fila");
        compare(menuItem(menu, "playlist-menu-add-queue").iconName, "list-plus");
        verify(!menuItem(menu, "playlist-menu-add-queue").enabled, "an empty queue adds nothing");
        compare(menuItem(menu, "playlist-menu-rename").text, "Renomear…");
        compare(menuItem(menu, "playlist-menu-rename").iconName, "pencil");
        const remove = menuItem(menu, "playlist-menu-delete");
        compare(remove.text, "Excluir playlist…");
        compare(remove.iconName, "trash");
        verify(remove.danger);
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        tryCompare(findChild(shell, "playlist-more"), "activeFocus", true);

        // The row of the list opens the same menu, for the row it was opened on.
        const other = rowAt("playlists-list", 1);
        mouseClick(other, other.width / 2, other.height / 2, Qt.RightButton);
        menu = openedMenu("playlist-menu");
        compare(lastCall("select").args[0], "2");
        compare(menu.title, "Segunda");
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        const list = findChild(shell, "playlists-list");
        tryCompare(list, "activeFocus", true);
        keyClick(Qt.Key_Up);
        keyClick(Qt.Key_Menu);
        menu = openedMenu("playlist-menu");
        compare(lastCall("select").args[0], "1");
        compare(menu.title, "Favoritas 日本 %2");
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        tryCompare(list, "activeFocus", true);
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        menu = openedMenu("playlist-menu");
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        keyClick(Qt.Key_F10, Qt.ShiftModifier | Qt.ControlModifier);
        verify(!menu.visible, "Ctrl+Shift+F10 is not the menu key");

        // Renomear opens the name dialog once the menu is gone, with the name in the field.
        menu = openPlaylistMenu();
        choose(menu, "playlist-menu-rename");
        const rename = openedDialog("playlist-name-dialog");
        verify(!menu.visible, "the dialog waits for the menu to close");
        compare(rename.title, "Renomear playlist");
        const field = findChild(rename, "playlist-name-dialog-name");
        tryCompare(field, "activeFocus", true);
        compare(field.text, "Favoritas 日本 %2");
        keyClick(Qt.Key_Escape);
        tryCompare(rename, "visible", false);

        // Excluir asks, naming the playlist; Cancelar has the focus and the confirmation is the danger button.
        const dialog = openDelete();
        compare(dialog.title, "Excluir “Favoritas 日本 %2”?");
        tryCompare(findChild(dialog, "playlist-delete-dialog-cancel"), "activeFocus", true);
        const confirm = findChild(dialog, "playlist-delete-dialog-confirm");
        compare(confirm.kind, AuroraButton.DangerFilled);
        compare(confirm.text, "Excluir playlist");
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        compare(callsOf("delete").length, 0);
        compare(callsOf("rename").length, 0);
    }
    function test_nameDialogStaysOpenUntilTheBindingAccepts() {
        openPanel();
        backend.refuse = ["create"];
        const create = findChild(shell, "playlist-create");
        clickVisible(create);
        const dialog = submitName("Nova");
        compare(lastCall("create").args[0], "Nova");
        verify(dialog.opened, "a refused name keeps the dialog open");
        const error = findChild(dialog, "playlist-name-dialog-name-error");
        tryCompare(error, "visible", true);
        compare(error.text, "Não foi possível fazer essa alteração. Confira o nome e tente novamente.");
        backend.refuse = [];
        clickVisible(findChild(dialog, "playlist-name-dialog-confirm"));
        tryCompare(dialog, "visible", false);
        compare(callsOf("create").length, 2);
        tryCompare(create, "activeFocus", true);
    }
    // Accepted, the dialog closes while the save it started runs: no error shows on the way out, not even to a screen reader.
    function acceptWithoutError(dialog, confirmName, errorName) {
        const shown = [];
        const record = function () {
            if (dialog.errorText.length > 0)
                shown.push(dialog.errorText);
        };
        dialog.errorTextChanged.connect(record);
        clickVisible(findChild(dialog, confirmName));
        verify(backend.busy, "the accepted edit started a save");
        if (errorName.length > 0)
            verify(!findChild(dialog, errorName).visible, "no error while the dialog leaves");
        compare(dialog.errorText, "");
        tryCompare(dialog, "visible", false);
        dialog.errorTextChanged.disconnect(record);
        compare(shown.join(" | "), "");
        backend.busy = false;
        backend.hasPendingChange = false;
    }
    function test_acceptedEditsCloseWithoutAFalseError() {
        openPanel();
        loadQueue();
        backend.savesStartBusy = true;

        clickVisible(findChild(shell, "playlist-create"));
        let dialog = openedDialog("playlist-name-dialog");
        findChild(dialog, "playlist-name-dialog-name").text = "Nova";
        acceptWithoutError(dialog, "playlist-name-dialog-confirm", "playlist-name-dialog-name-error");
        compare(lastCall("create").args[0], "Nova");

        clickVisible(findChild(shell, "playlist-save-queue"));
        dialog = openedDialog("playlist-name-dialog");
        findChild(dialog, "playlist-name-dialog-name").text = "Fila";
        acceptWithoutError(dialog, "playlist-name-dialog-confirm", "playlist-name-dialog-name-error");
        compare(lastCall("saveQueue").args[0], "Fila");

        dialog = openRename();
        findChild(dialog, "playlist-name-dialog-name").text = "Renomeada";
        acceptWithoutError(dialog, "playlist-name-dialog-confirm", "playlist-name-dialog-name-error");
        compare(lastCall("rename").args[1], "Renomeada");

        dialog = openDelete();
        acceptWithoutError(dialog, "playlist-delete-dialog-confirm", "");
        compare(lastCall("delete").args[0], "1");
    }
    function test_createAndSaveQueueHaveSeparateExplicitActions() {
        openPanel();
        loadQueue();
        clickVisible(findChild(shell, "playlist-create"));
        compare(backend.calls.length, 0);
        submitName("Nova 日本");
        compare(lastCall("create").args[0], "Nova 日本");
        tryCompare(findChild(shell, "playlist-name-dialog"), "visible", false);
        clickVisible(findChild(shell, "playlist-save-queue"));
        compare(backend.calls.length, 1);
        submitName("Fila favorita");
        compare(lastCall("saveQueue").args[0], "Fila favorita");
    }
    // While the save of a new playlist runs the button is off under the focus; when the save fails and the button is
    // back, the focus is there again instead of waiting on the content.
    function test_failedSaveAfterNewPlaylistReturnsFocus() {
        openPanel();
        backend.savesStartBusy = true;
        const create = findChild(shell, "playlist-create");
        clickVisible(create);
        submitName("Nova falha");
        lastCall("create");
        tryCompare(findChild(shell, "playlist-name-dialog"), "visible", false);
        tryCompare(create, "enabled", false);
        // The save fails and stays pending: the recovery notice takes the focus.
        backend.busy = false;
        const retry = findChild(shell, "playlists-recovery-primary");
        tryCompare(retry, "visible", true);
        // The retry lands: the notice leaves and the button is back.
        backend.hasPendingChange = false;
        tryCompare(create, "enabled", true);
        tryCompare(create, "activeFocus", true);
    }
    function test_renameCapturesPlaylistAndDoesNotRetargetChangedSelection() {
        openPanel();
        const dialog = openRename();
        findChild(dialog, "playlist-name-dialog-name").text = "Renomeada";
        backend.selectedPlaylistId = "2";
        wait(0);
        const submit = findChild(dialog, "playlist-name-dialog-confirm");
        verify(!dialog.visible || !submit.enabled);
        if (dialog.visible)
            compare(findChild(dialog, "playlist-name-dialog-name-error").text, "A playlist selecionada mudou. Cancele e escolha a playlist novamente.");
        compare(backend.calls.length, 0);
    }
    function test_roomVisibilityToggleIsNamedAndSetsTheSelectedList() {
        openPanel();
        const toggle = findChild(shell, "playlist-room-visibility");
        verify(toggle !== null);
        compare(toggle.text, "Visível para a sala");
        compare(toggle.Accessible.name, "Visível para a sala");
        compare(findChild(shell, "playlist-room-visibility-label").text, "Visível para a sala");
        compare(toggle.checked, false);
        compare(backend.calls.length, 0);
        clickVisible(toggle);
        const call = lastCall("visibility");
        compare(call.args[0], "1");
        compare(call.args[1], true);
        compare(toggle.checked, false, "the saved list, not the click, decides the state shown");
        backend.playlists = [
            {
                id: "1",
                name: "<b>Favoritas 日本</b>",
                count: 3,
                visibleToRoom: true
            },
            backend.playlists[1]];
        tryCompare(toggle, "checked", true);
        clickVisible(toggle);
        compare(lastCall("visibility").args[1], false);
        backend.canAddFiles = true;
        backend.hasPendingChange = true;
        tryCompare(toggle, "enabled", false);
    }
    function test_deleteRequiresConfirmationForTheCapturedList() {
        openPanel();
        const dialog = openDelete();
        compare(backend.calls.length, 0);
        compare(dialog.title, "Excluir “<b>Favoritas 日本</b>”?");
        compare(findChild(dialog, "dialog-title").textFormat, Text.PlainText);
        compare(findChild(dialog, "confirm-consequence").text, "Só a playlist é excluída. Os arquivos, a biblioteca e a fila continuam como estão.");
        clickVisible(findChild(dialog, "playlist-delete-dialog-confirm"));
        compare(lastCall("delete").args[0], "1");
        tryCompare(dialog, "visible", false);
    }
    function test_confirmedDeleteMovesTheFocusToTheChooserOrNewPlaylist() {
        openPanel();
        let dialog = openDelete();
        clickVisible(findChild(dialog, "playlist-delete-dialog-confirm"));
        compare(lastCall("delete").args[0], "1");
        // The binding drops the list; one is left, so the chooser takes the focus.
        backend.playlists = [backend.playlists[1]];
        backend.selectedPlaylistId = "2";
        tryCompare(dialog, "visible", false);
        tryCompare(findChild(shell, "playlists-list"), "activeFocus", true);

        dialog = openDelete();
        clickVisible(findChild(dialog, "playlist-delete-dialog-confirm"));
        compare(lastCall("delete").args[0], "2");
        // No list is left: Nova playlist takes the focus.
        backend.playlists = [];
        backend.selectedPlaylistId = "";
        tryCompare(dialog, "visible", false);
        tryCompare(findChild(shell, "playlist-create"), "activeFocus", true);
    }
    function test_deleteRefusedByTheBindingStaysOpenWithTheReason() {
        openPanel();
        backend.refuse = ["delete"];
        const dialog = openDelete();
        clickVisible(findChild(dialog, "playlist-delete-dialog-confirm"));
        compare(lastCall("delete").args[0], "1");
        verify(dialog.opened);
        tryCompare(findChild(dialog, "feedback-text"), "text", "Não foi possível excluir a playlist agora. Tente novamente.");
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
    }
    function test_deletedOrChangedPlaylistCannotReuseAConfirmation() {
        openPanel();
        const dialog = openDelete();
        backend.playlists = [
            {
                id: "2",
                name: "Replacement",
                count: 0
            }
        ];
        backend.selectedPlaylistId = "2";
        wait(0);
        verify(!dialog.visible || !findChild(dialog, "playlist-delete-dialog-confirm").enabled);
        compare(backend.calls.length, 0);
    }
    function test_duplicateEntriesUseStableIdentityForMoveAndRemove() {
        openPanel();
        // The arrows of the row, under the pointer.
        let row = rowAt("playlist-entries", 1);
        mouseMove(row, row.width / 2, row.height / 2);
        tryCompare(row, "actionsShown", true);
        verify(waitForPolish(shell));
        mouseClick(findChild(row, "playlist-entry-up"));
        compare(lastCall("moveEntry").args, ["1", "12", 0]);
        row = rowAt("playlist-entries", 0);
        mouseMove(row, row.width / 2, row.height / 2);
        tryCompare(row, "actionsShown", true);
        verify(waitForPolish(shell));
        verify(!findChild(row, "playlist-entry-up").enabled, "the first row cannot go up");
        mouseClick(findChild(row, "playlist-entry-down"));
        compare(lastCall("moveEntry").args, ["1", "11", 1]);
        // The menu of each duplicate acts on its own occurrence.
        let menu = openTrackMenuAt(1);
        choose(menu, "playlist-track-menu-remove");
        compare(lastCall("removeEntry").args, ["1", "12"]);
        closedMenu(menu);
        menu = openTrackMenuAt(0);
        choose(menu, "playlist-track-menu-down");
        compare(lastCall("moveEntry").args, ["1", "11", 1]);
        closedMenu(menu);
        menu = openTrackMenuAt(1);
        choose(menu, "playlist-track-menu-up");
        compare(lastCall("moveEntry").args, ["1", "12", 0]);
        compare(backend.calls.length, 5);
    }
    function test_queueIngressRequiresItsOwnAction() {
        openPanel();
        let menu = openPlaylistMenu();
        const addQueue = menuItem(menu, "playlist-menu-add-queue");
        verify(addQueue.visible);
        verify(!presenter.queueLoaded);
        verify(!addQueue.enabled);
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        clickVisible(rowAt("playlists-list", 1));
        compare(lastCall("select").args[0], "2");
        compare(callsOf("enqueue").length, 0);
        backend.selectedPlaylistId = "1";

        loadQueue();
        menu = openPlaylistMenu();
        tryCompare(addQueue, "enabled", true);
        choose(menu, "playlist-menu-add-queue");
        compare(lastCall("addQueue").args[0], "1");
        closedMenu(menu);

        verify(presenter.clearQueue());
        tryCompare(page(), "opened", true, 5000, "Emptying the queue must not navigate away from playlists");
        menu = openPlaylistMenu();
        tryCompare(addQueue, "enabled", false);
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        clickVisible(findChild(shell, "playlist-enqueue"));
        compare(lastCall("enqueue").args[0], "1");
        menu = openPlaylistMenu();
        choose(menu, "playlist-menu-enqueue");
        compare(lastCall("enqueue").args[0], "1");
        compare(callsOf("enqueue").length, 2);
    }
    function test_statusAnnouncesChangedResultsWithoutTakingFocus() {
        driver.clearAccessibleAnnouncements();
        openPanel();
        wait(0);
        compare(driver.accessibleAnnouncementCount(), 0);

        const enqueue = findChild(shell, "playlist-enqueue");
        enqueue.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(lastCall("enqueue").args[0], "1");
        const enqueued = "Faixas adicionadas à fila. Escolha uma faixa para tocar.";
        backend.statusText = enqueued;
        tryVerify(() => driver.accessibleAnnouncementCount() === 1);
        compare(driver.lastAccessibleAnnouncement(), enqueued);
        compare(driver.lastAccessibleAnnouncementPoliteness(), Accessible.Polite);
        verify(enqueue.activeFocus);
        const status = findChild(shell, "playlists-status");
        verify(status.visible);
        compare(status.text, enqueued);

        backend.statusText = enqueued;
        backend.busy = true;
        backend.statusText = "Salvando playlist…";
        wait(0);
        compare(driver.accessibleAnnouncementCount(), 1);
        backend.hasPendingChange = true;
        backend.statusText = saveFailure;
        backend.busy = false;
        tryVerify(() => driver.accessibleAnnouncementCount() === 2);
        compare(driver.lastAccessibleAnnouncement(), saveFailure);
        // The recovery notice says it; the discreet line does not repeat it.
        tryCompare(findChild(shell, "playlists-recovery"), "visible", true);
        verify(!status.visible);

        const retry = findChild(shell, "playlists-recovery-primary");
        retry.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        lastCall("retrySave");
        backend.busy = true;
        backend.statusText = "Salvando playlist…";
        wait(0);
        compare(driver.accessibleAnnouncementCount(), 2);
        backend.hasPendingChange = false;
        backend.statusText = "Playlist salva.";
        backend.busy = false;
        tryVerify(() => driver.accessibleAnnouncementCount() === 3);
        compare(driver.lastAccessibleAnnouncement(), "Playlist salva.");

        findChild(shell, "playlist-create").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Escape);
        tryCompare(page(), "visible", false);
        backend.statusText = "Suas playlists estão prontas.";
        wait(0);
        openPanel();
        wait(0);
        compare(driver.accessibleAnnouncementCount(), 3);
    }
    function test_addFilesTargetsSelectedEmptyPlaylistWithoutQueueActions() {
        openPanel();
        clickVisible(rowAt("playlists-list", 1));
        compare(lastCall("select").args[0], "2");
        backend.entries = [];
        const empty = findChild(shell, "playlist-entries-empty");
        tryCompare(empty, "visible", true);
        compare(findChild(empty, "empty-title").text, "Esta playlist está vazia. Adicione arquivos ou as faixas da fila.");
        const addFiles = findChild(shell, "playlist-add-files");
        verify(addFiles && addFiles.visible && addFiles.enabled);
        compare(addFiles.Accessible.name, "Adicionar arquivos…");
        addFiles.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        compare(lastCall("addFiles").args[0], "2");
        compare(backend.calls.length, 2);
    }
    function test_addFilesRequiresPickerAndSelectedPlaylist() {
        openPanel();
        const addFiles = findChild(shell, "playlist-add-files");
        verify(addFiles && addFiles.enabled);
        backend.canAddFiles = false;
        verify(!addFiles.enabled);
        backend.canAddFiles = true;
        backend.selectedPlaylistId = "";
        verify(!addFiles.enabled);
        // Without a selected playlist the card says so and offers nothing.
        const empty = findChild(shell, "playlist-card-empty");
        tryCompare(empty, "visible", true);
        compare(findChild(empty, "empty-title").text, "Selecione uma playlist.");
        verify(!findChild(shell, "playlist-more").visible);
        compare(backend.calls.length, 0);
    }
    function test_locateFileUsesTheSelectedOccurrenceAndRejectsStaleActions() {
        const playback = presenter.playbackState;
        openPanel();
        let menu = openTrackMenuAt(1);
        const locate = menuItem(menu, "playlist-track-menu-locate");
        compare(locate.text, "Localizar arquivo…");
        compare(locate.iconName, "folder-open");
        verify(locate.enabled);
        choose(menu, "playlist-track-menu-locate");
        closedMenu(menu);
        compare(lastCall("replaceFile").args, ["1", "12"]);
        compare(presenter.playbackState, playback);

        menu = openTrackMenuAt(1);
        backend.busy = true;
        verify(!locate.enabled);
        locate.triggered();
        backend.busy = false;
        backend.canReplaceFile = false;
        verify(!locate.enabled);
        locate.triggered();
        backend.canReplaceFile = true;
        backend.selectedPlaylistId = "2";
        closedMenu(menu);
        verify(!locate.enabled);
        locate.triggered();
        wait(0);
        compare(backend.calls.length, 1);
    }
    function test_busyAndUnconfirmedSaveKeepEditsClosedButOfferRecovery() {
        openPanel();
        loadQueue();
        backend.busy = true;
        for (const name of ["playlist-create", "playlist-save-queue", "playlist-add-files", "playlist-room-visibility"])
            verify(!findChild(shell, name).enabled, name);
        // Adding to the queue reads the confirmed catalog: a save in progress does not hold it.
        verify(findChild(shell, "playlist-enqueue").enabled);
        let menu = openPlaylistMenu();
        for (const name of ["playlist-menu-add-queue", "playlist-menu-rename", "playlist-menu-delete"])
            verify(!menuItem(menu, name).enabled, name);
        verify(menuItem(menu, "playlist-menu-enqueue").enabled);
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        menu = openTrackMenuAt(1);
        for (const name of ["playlist-track-menu-up", "playlist-track-menu-down", "playlist-track-menu-locate", "playlist-track-menu-remove"])
            verify(!menuItem(menu, name).enabled, name);
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        backend.busy = false;
        backend.hasPendingChange = true;
        const notice = findChild(shell, "playlists-recovery");
        tryCompare(notice, "visible", true);
        const retry = findChild(shell, "playlists-recovery-primary");
        tryCompare(retry, "visible", true);
        compare(callsOf("retrySave").length, 0);
        clickVisible(retry);
        lastCall("retrySave");
        clickVisible(findChild(shell, "playlists-recovery-more"));
        menu = openedMenu("playlists-recovery-menu");
        choose(menu, "playlists-recovery-menu-reload");
        lastCall("discardPending");
    }
    function openDiscardDialog() {
        const opener = findChild(shell, "playlists-recovery-more");
        verify(opener);
        tryVerify(function () {
            return opener.visible && opener.enabled;
        });
        verify(waitForPolish(shell));
        clickVisible(opener);
        const menu = openedMenu("playlists-recovery-menu");
        choose(menu, "playlists-recovery-menu-discard");
        const dialog = openedDialog("playlist-discard-dialog");
        verify(!menu.visible, "the dialog waits for the menu to close");
        return dialog;
    }
    function test_refusedDiscardKeepsTheNoticeAndItsFocus() {
        openPanel();
        backend.hasPendingChange = true;
        const notice = findChild(shell, "playlists-recovery");
        tryVerify(() => notice.visible);
        backend.refuse = ["discardUnsavedChange"];
        const dialog = openDiscardDialog();
        clickVisible(findChild(dialog, "playlist-discard-dialog-confirm"));
        lastCall("discardUnsavedChange");
        tryCompare(dialog, "visible", false);
        verify(backend.hasPendingChange, "the refused discard keeps the edit");
        verify(notice.visible, "the notice still offers the recovery");
        const primary = findChild(notice, "playlists-recovery-primary");
        tryCompare(primary, "activeFocus", true);
        verify(shell.isInside(shell.activeFocusItem, notice));
    }
    function test_pendingPlaylistDiscardRequiresExplicitConfirmation() {
        openPanel();
        const opener = findChild(shell, "playlists-recovery-more");
        verify(opener);
        verify(!opener.visible || !opener.enabled);
        backend.busy = true;
        backend.hasPendingChange = true;
        tryVerify(() => opener.visible);
        clickVisible(opener);
        const menu = openedMenu("playlists-recovery-menu");
        verify(!menuItem(menu, "playlists-recovery-menu-discard").enabled);
        verify(!menuItem(menu, "playlists-recovery-menu-reload").enabled);
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        backend.busy = false;

        const confirmedPlaylists = backend.playlists;
        const confirmedEntries = backend.entries;
        const selection = backend.selectedPlaylistId;
        const dialog = openDiscardDialog();
        compare(dialog.title, "Descartar alterações?");
        const cancel = findChild(dialog, "playlist-discard-dialog-cancel");
        const confirm = findChild(dialog, "playlist-discard-dialog-confirm");
        compare(confirm.text, "Descartar alterações");
        compare(confirm.kind, AuroraButton.DangerFilled);
        tryCompare(cancel, "activeFocus", true);
        compare(backend.calls.length, 0);
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        verify(backend.hasPendingChange);
        compare(backend.calls.length, 0);

        openDiscardDialog();
        clickVisible(cancel);
        tryCompare(dialog, "visible", false);
        verify(backend.hasPendingChange);
        compare(backend.calls.length, 0);

        openDiscardDialog();
        clickVisible(confirm);
        tryCompare(dialog, "visible", false);
        lastCall("discardUnsavedChange");
        compare(backend.calls.length, 1);
        verify(!backend.hasPendingChange);
        compare(backend.playlists, confirmedPlaylists);
        compare(backend.entries, confirmedEntries);
        compare(backend.selectedPlaylistId, selection);
        verify(!findChild(shell, "playlist-create").enabled);
        const reload = findChild(shell, "playlists-recovery-primary");
        tryCompare(reload, "visible", true);
        compare(reload.text, "Tentar carregar novamente");
        tryCompare(reload, "activeFocus", true);
        verify(!presenter.exiting && !presenter.exitCommitted && !exitObserved);
        compare(scenario.localExitCalls(), 0);
        verify(presenter.requestExit());
        tryCompare(presenter, "exitCommitted", true);
        compare(scenario.localExitCalls(), 1);
    }
    function test_pendingPlaylistDiscardRevokesUnavailableConfirmation_data() {
        return [
            {
                tag: "busy",
                field: "busy",
                value: true
            },
            {
                tag: "resolved",
                field: "hasPendingChange",
                value: false
            }
        ];
    }
    function test_pendingPlaylistDiscardRevokesUnavailableConfirmation(data) {
        openPanel();
        backend.hasPendingChange = true;
        const dialog = openDiscardDialog();
        const confirm = findChild(dialog, "playlist-discard-dialog-confirm");
        verify(confirm.enabled);
        backend[data.field] = data.value;
        tryVerify(function () {
            return !dialog.visible || !confirm.enabled;
        });
        compare(backend.calls.length, 0);
    }
    function test_recoveryNoticeOffersRetryAndMore() {
        openPanel();
        backend.hasPendingChange = true;
        backend.statusText = saveFailure;
        const notice = findChild(shell, "playlists-recovery");
        tryCompare(notice, "visible", true);
        compare(notice.tone, AuroraNotice.Error);
        compare(notice.text, saveFailure);
        verify(notice.moreShown);
        const primary = findChild(notice, "playlists-recovery-primary");
        compare(primary.text, "Tentar salvar novamente");
        verify(primary.visible && primary.enabled);
        clickVisible(findChild(notice, "playlists-recovery-more"));
        let menu = openedMenu("playlists-recovery-menu");
        compare(shownItems(menu), ["playlists-recovery-menu-reload", "playlists-recovery-menu-discard"]);
        compare(menuItem(menu, "playlists-recovery-menu-reload").text, "Recarregar do disco");
        compare(menuItem(menu, "playlists-recovery-menu-discard").text, "Descartar alterações…");
        choose(menu, "playlists-recovery-menu-reload");
        compare(lastCall("discardPending").args, []);
        closedMenu(menu);
        const dialog = openDiscardDialog();
        compare(dialog.title, "Descartar alterações?");
        compare(findChild(dialog, "confirm-consequence").text, "As alterações não salvas serão descartadas. Se uma tentativa anterior já tiver gravado parte delas, essa parte continua salva.");
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        // Without a catalog the notice offers to load again, and nothing else.
        backend.hasPendingChange = false;
        backend.ready = false;
        backend.statusText = "Não foi possível carregar as playlists. Nada foi alterado. Tente novamente.";
        tryCompare(primary, "text", "Tentar carregar novamente");
        verify(notice.visible && !notice.moreShown);
        verify(!findChild(shell, "playlists-list").visible);
        clickVisible(primary);
        lastCall("retryLoad");
    }
    function playTrackForExit() {
        driver.enqueueLocalSelection(["C:/Music/playing.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        return presenter.currentOccurrenceId;
    }
    function verifyExitRecovery(occurrence) {
        tryCompare(page(), "opened", true, 1000);
        compare(presenter.exiting, false);
        compare(presenter.exitCommitted, false);
        compare(scenario.localExitCalls(), 0);
        compare(presenter.playbackState, PlayerPresenter.Playing);
        compare(presenter.currentOccurrenceId, occurrence);
        compare(backend.hasPendingChange, true);
        compare(findChild(shell, "playlists-recovery").text, saveFailure);
        const retry = findChild(shell, "playlists-recovery-primary");
        const more = findChild(shell, "playlists-recovery-more");
        verify(retry.visible && retry.enabled && more.visible && more.enabled);
        tryCompare(retry, "activeFocus", true);
        compare(backend.calls.length, 0);
    }
    function test_failedPlaylistSaveBlocksExitAndOpensRecovery() {
        const occurrence = playTrackForExit();
        backend.hasPendingChange = true;
        backend.statusText = saveFailure;
        verify(!page().visible);

        verify(!presenter.requestExit());

        verifyExitRecovery(occurrence);
        compare(exitObserved, false);
        keyClick(Qt.Key_Space);
        lastCall("retrySave");
        compare(backend.calls.length, 1);
    }
    function test_playlistSaveFailureDuringExitRestoresRecovery() {
        const occurrence = playTrackForExit();
        backend.hasPendingChange = true;
        backend.busy = true;

        verify(presenter.requestExit());
        verify(!presenter.exiting && !presenter.exitCommitted && !exitObserved);
        compare(scenario.localExitCalls(), 0);
        verify(!page().visible);
        backend.statusText = saveFailure;
        backend.busy = false;

        verifyExitRecovery(occurrence);
        compare(exitObserved, false);
    }
    function test_confirmedPlaylistSaveAllowsExit() {
        backend.hasPendingChange = true;
        backend.busy = true;

        verify(presenter.requestExit());
        verify(!presenter.exiting && !presenter.exitCommitted && !exitObserved);
        compare(scenario.localExitCalls(), 0);
        backend.hasPendingChange = false;
        backend.busy = false;

        tryCompare(presenter, "exitCommitted", true, 1000);
        compare(exitObserved, true);
        compare(scenario.localExitCalls(), 1);
        verify(!page().visible);
        compare(backend.calls.length, 0);
    }
    function test_unreadableLibraryOffersReloadWithoutCreatingOrDiscardingLists() {
        openPanel();
        backend.ready = false;
        backend.statusText = "Não foi possível abrir as playlists.";
        verify(!findChild(shell, "playlist-create").enabled);
        clickVisible(findChild(shell, "playlists-recovery-primary"));
        lastCall("retryLoad");
        compare(backend.calls.length, 1);
    }
    function test_modalBlocksPlayerKeysAndRestoresFocus() {
        openPanel();
        compare(shell.windowShortcutsEnabled, false);
        const muted = presenter.muted;
        clickVisible(findChild(shell, "playlist-create"));
        const dialog = openedDialog("playlist-name-dialog");
        findChild(dialog, "playlist-name-dialog-name").forceActiveFocus();
        keyClick(Qt.Key_M);
        compare(presenter.muted, muted);
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        keyClick(Qt.Key_Escape);
        tryCompare(page(), "visible", false);
        tryCompare(findChild(shell, "playlists"), "activeFocus", true);
        compare(shell.windowShortcutsEnabled, true);
    }
    function test_entriesAreOneTabStopWithArrows() {
        backend.entries = Array.from({
            length: 12
        }, (_, i) => ({
                    id: String(201 + i),
                    title: "Faixa " + (i + 1),
                    path: "C:/Music/faixa-" + (i + 1) + ".mp3"
                }));
        // Tall enough for a screen of several tracks, so PageDown has a screen to walk.
        shell.width = 1280;
        shell.height = 860;
        openPanel();
        const entries = findChild(shell, "playlist-entries");
        compare(entries.cacheBuffer, 0);
        findChild(shell, "playlist-more").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryCompare(entries, "activeFocus", true);
        compare(entries.currentIndex, 0);
        const first = rowAt("playlist-entries", 0);
        verify(first.cursorFocused);
        verify(first.Accessible.focused);
        const ring = findChild(first, "focus-ring");
        verify(ring && ring.visible, "the current row shows the ring");
        for (const name of ["playlist-entry-up", "playlist-entry-down", "playlist-entry-more"]) {
            const button = findChild(first, name);
            verify(button.visible, name);
            verify(!button.activeFocusOnTab, name);
            compare(button.focusPolicy, Qt.NoFocus);
        }
        keyClick(Qt.Key_Down);
        compare(entries.currentIndex, 1);
        keyClick(Qt.Key_End);
        compare(entries.currentIndex, 11);
        keyClick(Qt.Key_Home);
        compare(entries.currentIndex, 0);
        keyClick(Qt.Key_PageDown);
        verify(entries.currentIndex > 1, "PageDown walks a screen, at " + entries.currentIndex);
        keyClick(Qt.Key_PageUp);
        compare(entries.currentIndex, 0);
        keyClick(Qt.Key_Tab);
        tryVerify(() => !shell.isInside(shell.activeFocusItem, page().contentItem), 2000, "the next Tab leaves the page");
        compare(backend.calls.length, 0);
    }
    // Both lists scroll with the contract's bar, like every Aurora list: its thumb and, in high contrast, its opaque track.
    function test_listsUseTheAccessibleScrollBar() {
        openPanel();
        for (const name of ["playlists-list", "playlist-entries"]) {
            const list = findChild(shell, name);
            verify(list && list.visible, name);
            const bar = list.ScrollBar.vertical;
            verify(bar, name);
            verify(bar.contract === page().contract, name + " uses AccessibleScrollBar");
            verify(!bar.activeFocusOnTab, name);
        }
    }
    function test_entriesShowTagTitlesAndMissingFiles() {
        backend.entries = backend.entries.concat([
            {
                id: "14",
                title: "perdida.mp3",
                path: "E:/Backup/perdida.mp3"
            }
        ]);
        openPanel();
        useLibrary({
            "C:/Music/duplicate.mp3": {
                recordId: "01.svg",
                title: "Canção do Mar",
                artist: "Lia Campos",
                available: true
            },
            "E:/Backup/perdida.mp3": {
                recordId: "02.svg",
                title: "Fio da Manhã",
                artist: "",
                available: false
            }
        });
        const known = rowAt("playlist-entries", 0);
        tryCompare(findChild(known, "playlist-entry-title"), "text", "Canção do Mar");
        compare(known.Accessible.name, "Canção do Mar, Lia Campos");
        compare(findChild(known, "playlist-entry-detail").text, "C:/Music/duplicate.mp3");
        verify(!findChild(known, "playlist-entry-locate").visible);
        const unknown = rowAt("playlist-entries", 2);
        compare(findChild(unknown, "playlist-entry-title").text, "Outra faixa");
        compare(unknown.Accessible.name, "Outra faixa, Artista desconhecido");
        verify(unknown.available, "a file the library does not know counts as available");
        const gone = rowAt("playlist-entries", 3);
        compare(findChild(gone, "playlist-entry-title").text, "Fio da Manhã");
        const detail = findChild(gone, "playlist-entry-detail");
        compare(detail.text, "Arquivo não encontrado · E:/Backup/perdida.mp3");
        verify(Qt.colorEqual(detail.color, shell.uiContract.warningColor));
        const locate = findChild(gone, "playlist-entry-locate");
        verify(locate.visible);
        compare(locate.text, "Localizar");
        mouseClick(locate);
        compare(lastCall("replaceFile").args, ["1", "14"]);
        compare(backend.calls.length, 1);
    }
    function test_missingFileLocateWaitsLikeTheMenuItem() {
        backend.entries = backend.entries.concat([
            {
                id: "14",
                title: "perdida.mp3",
                path: "E:/Backup/perdida.mp3"
            }
        ]);
        openPanel();
        useLibrary({
            "E:/Backup/perdida.mp3": {
                recordId: "02.svg",
                title: "Fio da Manhã",
                artist: "",
                available: false
            }
        });
        const locate = findChild(rowAt("playlist-entries", 3), "playlist-entry-locate");
        tryVerify(() => locate.visible);
        verify(locate.enabled);
        backend.hasPendingChange = true;
        tryVerify(() => !locate.enabled, 5000, "a save waiting for recovery keeps Localizar off, as in the track menu");
        backend.hasPendingChange = false;
        backend.canReplaceFile = false;
        tryVerify(() => !locate.enabled, 5000, "an open file chooser keeps Localizar off");
        backend.canReplaceFile = true;
        tryVerify(() => locate.enabled);
    }
    function test_trackMenuFollowsTheSpecTable() {
        openPanel();
        const list = findChild(shell, "playlist-entries");
        let menu = openTrackMenuAt(2);
        compare(list.currentIndex, 2);
        compare(menu.title, "Outra faixa");
        compare(shownItems(menu), ["playlist-track-menu-play", "playlist-track-menu-enqueue", "playlist-track-menu-separator-play", "playlist-track-menu-up", "playlist-track-menu-down", "playlist-track-menu-locate", "playlist-track-menu-separator-remove", "playlist-track-menu-remove"]);
        compare(menuItem(menu, "playlist-track-menu-up").text, "Mover para cima");
        compare(menuItem(menu, "playlist-track-menu-up").iconName, "arrow-up");
        compare(menuItem(menu, "playlist-track-menu-down").text, "Mover para baixo");
        compare(menuItem(menu, "playlist-track-menu-down").iconName, "arrow-down");
        verify(menuItem(menu, "playlist-track-menu-up").enabled);
        verify(!menuItem(menu, "playlist-track-menu-down").enabled, "the last row cannot go down");
        const remove = menuItem(menu, "playlist-track-menu-remove");
        compare(remove.text, "Remover da playlist");
        compare(remove.iconName, "minus");
        verify(remove.danger);
        choose(menu, "playlist-track-menu-remove");
        compare(lastCall("removeEntry").args, ["1", "13"]);
        closedMenu(menu);

        menu = openTrackMenuAt(0);
        verify(!menuItem(menu, "playlist-track-menu-up").enabled, "the first row cannot go up");
        keyClick(Qt.Key_Escape);
        closedMenu(menu);

        // The keyboard opens the menu of the current row, on its first usable item; Esc gives the list back.
        list.forceActiveFocus(Qt.TabFocusReason);
        list.currentIndex = 1;
        keyClick(Qt.Key_Menu);
        menu = openedMenu("playlist-track-menu");
        compare(menu.title, "<b>Faixa original</b>");
        tryCompare(menuItem(menu, "playlist-track-menu-play"), "activeFocus", true);
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        tryCompare(list, "activeFocus", true);
        verify(page().visible, "Esc closes only the menu");
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        menu = openedMenu("playlist-track-menu");
        tryCompare(menuItem(menu, "playlist-track-menu-play"), "activeFocus", true);
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        tryCompare(list, "activeFocus", true);
        keyClick(Qt.Key_F10, Qt.ShiftModifier | Qt.ControlModifier);
        verify(!menu.visible, "Ctrl+Shift+F10 is not the menu key");
        compare(backend.calls.length, 1);
    }
    QtObject {
        id: songEditor
        property var files: []
        property string problem: ""
        signal opened
        signal openedMany
        function queuedFile(_id) {
            return "";
        }
        function canEdit(path) {
            return path.endsWith(".mp3");
        }
        function editFile(path) {
            files = files.concat([path]);
        }
    }
    function test_trackMenuEditsTheInformationOfItsFile() {
        songEditor.files = [];
        shell.songEdit = songEditor;
        openPanel();
        const menu = openTrackMenuAt(2);
        compare(shownItems(menu).slice(0, 4), ["playlist-track-menu-play", "playlist-track-menu-enqueue", "playlist-track-menu-edit", "playlist-track-menu-separator-play"]);
        compare(menuItem(menu, "playlist-track-menu-edit").text, "Editar informações…");
        choose(menu, "playlist-track-menu-edit");
        closedMenu(menu);
        tryCompare(songEditor, "files", ["C:/Music/other.mp3"]);
        compare(backend.calls.length, 0);
    }
    function test_movingAnEntryKeepsItCurrentAndFocused() {
        const ids = Array.from({
            length: 30
        }, (_, i) => String(301 + i));
        backend.entries = ids.map((id, i) => ({
                    id: id,
                    title: "Faixa " + (i + 1),
                    path: "C:/Music/move-" + (i + 1) + ".mp3"
                }));
        openPanel();
        const list = findChild(shell, "playlist-entries");
        list.forceActiveFocus(Qt.TabFocusReason);
        list.currentIndex = 20;
        list.positionViewAtIndex(20, ListView.Contain);
        verify(waitForPolish(shell));
        const moved = ids[20];
        const delegate = findChild(list, "playlist-entry-" + moved);
        verify(delegate);
        keyClick(Qt.Key_Menu);
        const menu = openedMenu("playlist-track-menu");
        choose(menu, "playlist-track-menu-up");
        compare(lastCall("moveEntry").args, ["1", moved, 19]);
        closedMenu(menu);
        const order = backend.entries.slice();
        const entry = order.splice(20, 1)[0];
        order.splice(19, 0, entry);
        backend.entries = order;
        tryCompare(list, "currentIndex", 19);
        compare(findChild(list, "playlist-entry-" + moved), delegate, "the row is moved, not rebuilt");
        compare(list.currentItem, delegate);
        tryCompare(list, "activeFocus", true);
        // Another playlist starts from the top.
        backend.selectedPlaylistId = "2";
        backend.entries = [
            {
                id: "401",
                title: "Primeira da Segunda",
                path: "C:/Music/segunda-1.mp3"
            }
        ];
        tryCompare(list, "currentIndex", 0);
        tryVerify(() => list.atYBeginning);
    }
    function test_trackMenuClosesWhenItsEntryLeaves() {
        openPanel();
        let menu = openTrackMenuAt(2);
        const remove = menuItem(menu, "playlist-track-menu-remove");
        backend.entries = backend.entries.slice(0, 2);
        closedMenu(menu);
        remove.triggered();
        wait(0);
        compare(backend.calls.length, 0);
        menu = openTrackMenuAt(1);
        backend.selectedPlaylistId = "2";
        closedMenu(menu);
        remove.triggered();
        wait(0);
        compare(backend.calls.length, 0);
    }
    function test_trackMenuOwnsItsKeys() {
        playTrackForExit();
        openPanel();
        const menu = openTrackMenuAt(1);
        compare(shell.windowContextFree, false, "an open track menu silences the window shortcuts");
        const state = [presenter.currentOccurrenceId, presenter.playbackState, presenter.muted, presenter.shuffleQueueEnabled, presenter.repeatQueueEnabled, presenter.positionMs, shell.currentPage, shell.queueOpen].join();
        keyClick(Qt.Key_Space);
        keyClick(Qt.Key_M);
        keyClick(Qt.Key_F1);
        keyClick(Qt.Key_F2);
        keyClick(Qt.Key_Right, Qt.ShiftModifier);
        keyClick(Qt.Key_L, Qt.ControlModifier);
        verify(menu.visible, "the menu is still open");
        compare([presenter.currentOccurrenceId, presenter.playbackState, presenter.muted, presenter.shuffleQueueEnabled, presenter.repeatQueueEnabled, presenter.positionMs, shell.currentPage, shell.queueOpen].join(), state);
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        verify(page().visible, "Esc closes the menu, not the page");
        compare(shell.currentPage, "playlists");
        compare(backend.calls.length, 0);
    }
    function test_keyboardSelectsOffscreenPlaylistAndEntryBeforeInvokingRowAction() {
        const count = 40;
        backend.playlists = Array.from({
            length: count
        }, (_, i) => ({
                    id: String(i + 1),
                    name: "Playlist " + (i + 1),
                    count: count
                }));
        backend.entries = Array.from({
            length: count
        }, (_, i) => ({
                    id: String(101 + i),
                    title: "Faixa repetida",
                    path: "C:/Music/duplicate.mp3"
                }));
        driver.enqueueLocalSelection(["C:/Music/playing.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
        const volume = presenter.volume;
        const occurrence = presenter.currentOccurrenceId;
        const loads = driver.localLoadCount();
        const plays = driver.localPlayCount();
        const seeks = driver.localSeekCount();

        openPanel();
        const lists = findChild(shell, "playlists-list");
        const entries = findChild(shell, "playlist-entries");
        tryCompare(lists, "activeFocus", true);
        compare(shell.windowShortcutsEnabled, false);
        compare(backend.calls.length, 0);
        keyClick(Qt.Key_Down);
        tryCompare(lists, "currentIndex", 1);
        compare(backend.selectedPlaylistId, "1");
        keyClick(Qt.Key_End);
        tryCompare(lists, "currentIndex", count - 1);
        tryVerify(function () {
            const row = lists.itemAtIndex(count - 1);
            return row && row.mapToItem(lists, 0, row.height).y <= lists.height + 1;
        });
        keyClick(Qt.Key_Return);
        tryCompare(backend, "selectedPlaylistId", "40");
        compare(lastCall("select").args[0], "40");

        for (const name of ["playlist-room-visibility", "playlist-play", "playlist-enqueue", "playlist-add-files", "playlist-more"]) {
            keyClick(Qt.Key_Tab);
            tryCompare(findChild(shell, name), "activeFocus", true);
        }
        keyClick(Qt.Key_Tab);
        tryCompare(entries, "activeFocus", true);
        keyClick(Qt.Key_End);
        tryCompare(entries, "currentIndex", count - 1);
        const reordered = backend.entries.slice();
        reordered.splice(2, 0, reordered.pop());
        backend.entries = reordered;
        tryCompare(entries, "currentIndex", 2);
        tryCompare(entries, "activeFocus", true);
        keyClick(Qt.Key_Menu);
        const menu = openedMenu("playlist-track-menu");
        // The menu opens on its first usable item, Tocar agora; two Downs reach Mover para cima.
        tryCompare(menuItem(menu, "playlist-track-menu-play"), "activeFocus", true);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Down);
        tryCompare(menuItem(menu, "playlist-track-menu-up"), "activeFocus", true);
        keyClick(Qt.Key_Return);
        compare(lastCall("moveEntry").args, ["40", "140", 1]);
        compare(backend.calls.length, 2);
        compare(presenter.playbackState, PlayerPresenter.Playing);
        compare(presenter.volume, volume);
        compare(presenter.currentOccurrenceId, occurrence);
        compare(driver.localLoadCount(), loads);
        compare(driver.localPlayCount(), plays);
        compare(driver.localSeekCount(), seeks);
    }
    function test_nameDialogExposesAccessibleModeAndKeyboardSubmission() {
        openPanel();
        loadQueue();
        const cases = [
            {
                button: "playlist-create",
                title: "Nova playlist",
                action: "create"
            },
            {
                button: "playlist-save-queue",
                title: "Salvar fila como playlist",
                action: "saveQueue"
            },
            {
                button: "",
                title: "Renomear playlist",
                action: "rename"
            }
        ];
        for (const scenario of cases) {
            let dialog;
            if (scenario.button.length > 0) {
                clickVisible(findChild(shell, scenario.button));
                dialog = openedDialog("playlist-name-dialog");
            } else {
                dialog = openRename();
            }
            compare(dialog.title, scenario.title);
            compare(findChild(dialog, "dialog-title").Accessible.role, Accessible.Heading);
            compare(findChild(dialog, "dialog-title").text, scenario.title);
            verify(findChild(dialog, "playlist-name-advice").text.length > 0);
            const field = findChild(dialog, "playlist-name-dialog-name");
            tryCompare(field, "activeFocus", true);
            field.text = "Playlist acessível";
            keyClick(Qt.Key_Return);
            const call = lastCall(scenario.action);
            compare(call.args[call.args.length - 1], "Playlist acessível");
            tryCompare(dialog, "visible", false);
        }
    }
    function test_deleteDialogHasAccessibleNameAndEscapeCancelsBeforeExplicitMouseConfirmation() {
        openPanel();
        let dialog = openDelete();
        compare(findChild(dialog, "dialog-title").Accessible.name, "Excluir “<b>Favoritas 日本</b>”?");
        keyClick(Qt.Key_Escape);
        tryCompare(dialog, "visible", false);
        compare(backend.calls.length, 0);
        dialog = openDelete();
        clickVisible(findChild(dialog, "playlist-delete-dialog-confirm"));
        compare(lastCall("delete").args[0], "1");
        tryCompare(dialog, "visible", false);
    }
    function test_minimumWindowKeepsEveryPlaylistActionReachable() {
        const longName = "Uma playlist de nome muito comprido ".repeat(6).slice(0, 200);
        compare(longName.length, 200);
        backend.playlists = [
            {
                id: "1",
                name: longName,
                count: 3
            },
            backend.playlists[1]];
        openPanel();
        loadQueue();
        const surface = page();
        const contract = shell.uiContract;
        const list = findChild(shell, "playlists-list");
        compare(list.width, 200);
        const card = findChild(shell, "playlist-card");
        const buttons = ["playlist-play", "playlist-enqueue", "playlist-add-files", "playlist-more"].map(name => findChild(card, name));
        const rects = buttons.map(button => {
            verify(button.visible);
            const p = button.mapToItem(card, 0, 0);
            verify(p.x >= 0 && p.y >= 0 && p.x + button.width <= card.width + 1 && p.y + button.height <= card.height + 1, button.objectName + " inside the card");
            return {
                x: p.x,
                y: p.y,
                width: button.width,
                height: button.height
            };
        });
        for (let i = 0; i < rects.length; ++i) {
            for (let j = i + 1; j < rects.length; ++j) {
                const a = rects[i];
                const b = rects[j];
                verify(a.x + a.width <= b.x || b.x + b.width <= a.x || a.y + a.height <= b.y || b.y + b.height <= a.y, buttons[i].objectName + " overlaps " + buttons[j].objectName);
            }
        }
        const name = findChild(card, "playlist-detail-name");
        verify(name.truncated, "the long name is cut");
        compare(name.Accessible.name, longName);
        // Every stop of the page, with its focus ring, in view and above the player.
        const viewport = findChild(surface, "page-viewport");
        const footer = findChild(shell, "player-footer");
        const ring = contract.focusRingWidth + 2;
        const stops = ["playlist-save-queue", "playlist-create", "playlists-list", "playlist-room-visibility", "playlist-play", "playlist-enqueue", "playlist-add-files", "playlist-more", "playlist-entries"];
        findChild(shell, stops[0]).forceActiveFocus(Qt.TabFocusReason);
        for (let index = 0; index < stops.length; ++index) {
            const item = findChild(shell, stops[index]);
            if (index > 0)
                keyClick(Qt.Key_Tab);
            tryCompare(item, "activeFocus", true);
            verify(waitForPolish(shell));
            tryVerify(() => {
                const p = item.mapToItem(viewport, 0, 0);
                const bottom = item.mapToItem(shell.contentItem, 0, item.height).y;
                return p.x - ring >= -1 && p.y - ring >= -1 && p.x + item.width + ring <= viewport.width + 1 && p.y + item.height + ring <= viewport.height + 1 && bottom + ring <= footer.y + 1;
            }, 2000, stops[index] + " is whole in view with its ring");
        }
        // The page itself does not scroll: the two lists scroll side by side.
        verify(viewport.contentHeight <= viewport.height + 1, "page content " + viewport.contentHeight + " in " + viewport.height);
        // The line of a refused play is in the card and one track still shows; the page may then scroll by that line.
        backend.accept = false;
        clickVisible(findChild(card, "playlist-play"));
        tryCompare(feedbackLine(), "visible", true);
        verify(waitForPolish(shell));
        const line = feedbackLine().mapToItem(card, 0, 0);
        verify(line.y >= 0 && line.y + feedbackLine().height <= card.height + 1, "feedback inside the card");
        verify(findChild(card, "playlist-entries").height >= 52, "one track still shows");
        verify(viewport.contentHeight <= viewport.height + feedbackLine().height + 1, "page content with feedback " + viewport.contentHeight + " in " + viewport.height);
    }
    // At 720×520 a line of feedback alone no longer scrolls the page. With the recovery notice too, the header, the
    // notice and the least card (its header and one track) are taller than the page, so the page scrolls (plan 14,
    // task 9 ruling); its scroll then reaches the bottom of the card, with the track list still one row tall.
    function test_recoveryStateScrollsToTheWholeCard() {
        openPanel();
        loadQueue();
        backend.accept = false;
        clickVisible(findChild(shell, "playlist-play"));
        tryCompare(feedbackLine(), "visible", true);
        verify(waitForPolish(shell));
        const viewport = findChild(page(), "page-viewport");
        verify(viewport.contentHeight <= viewport.height, "page content with feedback " + viewport.contentHeight + " in " + viewport.height);
        backend.hasPendingChange = true;
        backend.statusText = saveFailure;
        const notice = findChild(shell, "playlists-recovery");
        tryCompare(notice, "visible", true);
        verify(feedbackLine().visible, "the line of the refused play stays");
        verify(waitForPolish(shell));
        const card = findChild(shell, "playlist-card");
        const content = findChild(shell, "playlists-aurora-content");
        const bottom = card.mapToItem(content, 0, card.height).y;
        verify(bottom <= viewport.contentHeight + 1, "the card ends at " + bottom + ", past the page content " + viewport.contentHeight);
        verify(findChild(shell, "playlist-entries").height >= 52, "one track still shows");
    }
    function joinAsGuest() {
        shell.room = guestRoom;
        tryCompare(shell, "roomGuest", true);
    }
    function feedbackLine() {
        return findChild(shell, "playlists-feedback");
    }
    function test_playNowPlaysTheWholePlaylist() {
        useFavorites(3, false);
        openPanel();
        const play = findChild(shell, "playlist-play");
        verify(play && play.visible && play.enabled);
        compare(play.kind, AuroraButton.Primary);
        compare(play.iconName, "play");
        compare(play.text, "Tocar agora");
        compare(play.Accessible.name, "Tocar a playlist Favoritas 日本 %2 agora");
        clickVisible(play);
        compare(lastCall("playNow").args, ["1"]);
        compare(backend.calls.length, 1);
        verify(!feedbackLine().visible, "a played list says nothing: the player says it");

        backend.accept = false;
        clickVisible(play);
        compare(backend.calls.length, 2);
        const feedback = feedbackLine();
        tryCompare(feedback, "visible", true);
        compare(findChild(feedback, "feedback-text").text, "Não foi possível tocar agora. Tente novamente.");
        verify(Qt.colorEqual(findChild(feedback, "feedback-text").color, shell.uiContract.errorColor));

        backend.accept = true;
        clickVisible(play);
        compare(backend.calls.length, 3);
        tryCompare(feedback, "visible", false);

        backend.playlists = [backend.playlists[0],
            {
                id: "2",
                name: "Vazia",
                count: 0
            }
        ];
        backend.selectedPlaylistId = "2";
        tryCompare(findChild(shell, "playlist-detail-meta"), "text", "Nenhuma faixa");
        verify(!findChild(shell, "playlist-play").enabled, "an empty playlist cannot play");
    }
    function test_enterAndDoubleClickPlayTheEntryNow() {
        openPanel();
        const list = findChild(shell, "playlist-entries");
        list.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(list, "activeFocus", true);
        keyClick(Qt.Key_Down);
        compare(list.currentIndex, 1);
        keyClick(Qt.Key_Return);
        compare(lastCall("playEntry").args, ["1", "12"]);
        compare(backend.calls.length, 1);
        compare(list.currentIndex, 1);
        verify(list.activeFocus);
        const row = rowAt("playlist-entries", 2);
        mouseDoubleClickSequence(row, row.width / 2, row.height / 2);
        compare(lastCall("playEntry").args, ["1", "13"]);
        compare(backend.calls.length, 2);
        compare(list.currentIndex, 2);
        verify(list.activeFocus);
        verify(rowAt("playlist-entries", 1).Accessible.description.indexOf("Clique duas vezes para tocar.") >= 0);
    }
    // While the player cannot open anything (a file chooser is open or the app is leaving), nothing plays now. Main
    // binds openingEnabled; the test sets it on the page. Adding one track to the queue opens nothing, so it goes on (F29).
    function test_closedOpeningHoldsPlayingButNotEnqueueing() {
        openPanel();
        page().openingEnabled = false;
        const play = findChild(shell, "playlist-play");
        verify(play.visible && !play.enabled, "Tocar agora waits");
        verify(!page().playPlaylist());
        const list = findChild(shell, "playlist-entries");
        list.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(list, "activeFocus", true);
        keyClick(Qt.Key_Down);
        compare(list.currentIndex, 1);
        keyClick(Qt.Key_Return);
        const row = rowAt("playlist-entries", 2);
        mouseDoubleClickSequence(row, row.width / 2, row.height / 2);
        compare(list.currentIndex, 2);
        compare(callsOf("playNow").length, 0);
        compare(callsOf("playEntry").length, 0);
        compare(backend.calls.length, 0);
        verify(!feedbackLine().visible, "a held play says nothing");

        const menu = openTrackMenuAt(1);
        verify(!menuItem(menu, "playlist-track-menu-play").enabled);
        choose(menu, "playlist-track-menu-enqueue");
        closedMenu(menu);
        compare(lastCall("enqueueEntry").args, ["1", "12"]);
        verify(page().enqueueEntryAt(2));
        compare(lastCall("enqueueEntry").args, ["1", "13"]);
        compare(backend.calls.length, 2);
        compare(callsOf("playEntry").length, 0);
    }
    function test_trackMenuPlaysOrEnqueuesTheEntry() {
        backend.entries = [
            {
                id: "11",
                title: "Primeira",
                path: "C:/Music/first.mp3"
            },
            {
                id: "12",
                title: "Faixa",
                path: "C:/Music/track.mp3"
            }
        ];
        openPanel();
        let menu = openTrackMenuAt(1);
        const play = menuItem(menu, "playlist-track-menu-play");
        const enqueue = menuItem(menu, "playlist-track-menu-enqueue");
        compare(shownItems(menu).slice(0, 2), ["playlist-track-menu-play", "playlist-track-menu-enqueue"]);
        compare(play.text, "Tocar agora");
        compare(play.iconName, "play");
        compare(play.Accessible.name, "Tocar Faixa agora");
        compare(enqueue.text, "Adicionar à fila");
        compare(enqueue.iconName, "plus");
        compare(enqueue.Accessible.description, "Entra no fim da fila.");
        choose(menu, "playlist-track-menu-enqueue");
        compare(lastCall("enqueueEntry").args, ["1", "12"]);
        closedMenu(menu);
        const feedback = feedbackLine();
        tryCompare(feedback, "visible", true);
        compare(findChild(feedback, "feedback-text").text, "“Faixa” foi para o fim da fila.");
        verify(Qt.colorEqual(findChild(feedback, "feedback-text").color, shell.uiContract.successColor));

        menu = openTrackMenuAt(0);
        choose(menu, "playlist-track-menu-play");
        compare(lastCall("playEntry").args, ["1", "11"]);
        closedMenu(menu);

        backend.accept = false;
        menu = openTrackMenuAt(1);
        choose(menu, "playlist-track-menu-enqueue");
        closedMenu(menu);
        compare(findChild(feedback, "feedback-text").text, "Não foi possível adicionar à fila agora. Tente novamente.");
        verify(Qt.colorEqual(findChild(feedback, "feedback-text").color, shell.uiContract.errorColor));
    }
    function test_missingEntryCannotPlay() {
        openPanel();
        useLibrary({
            "C:/Music/other.mp3": {
                recordId: "01.svg",
                title: "Outra",
                artist: "",
                available: false
            }
        });
        const list = findChild(shell, "playlist-entries");
        tryCompare(rowAt("playlist-entries", 2), "available", false);
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_End);
        compare(list.currentIndex, 2);
        keyClick(Qt.Key_Return);
        const row = rowAt("playlist-entries", 2);
        mouseDoubleClickSequence(row, row.width / 4, row.height / 2);
        compare(backend.calls.length, 0);
        const menu = openTrackMenuAt(2);
        for (const name of ["playlist-track-menu-play", "playlist-track-menu-enqueue"]) {
            const item = menuItem(menu, name);
            verify(!item.enabled, name);
            compare(item.Accessible.description, "Arquivo não encontrado. Localize o arquivo para tocar a faixa.");
        }
        verify(menuItem(menu, "playlist-track-menu-locate").enabled);
        compare(backend.calls.length, 0);
    }
    function test_playlistMenuPlaysToo() {
        useFavorites(3, false);
        openPanel();
        let menu = openPlaylistMenu();
        choose(menu, "playlist-menu-play");
        compare(lastCall("playNow").args, ["1"]);
        closedMenu(menu);
        menu = openPlaylistMenu();
        choose(menu, "playlist-menu-enqueue");
        compare(lastCall("enqueue").args, ["1"]);
        compare(backend.calls.length, 2);
        closedMenu(menu);
        verify(!feedbackLine().visible, "the binding's own notice answers the whole playlist: no second line");
    }
    function test_enqueueOfThePlaylistLeavesNoFeedbackOfItsOwn() {
        useFavorites(3, false);
        openPanel();
        backend.accept = false;
        clickVisible(findChild(shell, "playlist-play"));
        tryCompare(feedbackLine(), "visible", true);
        clickVisible(findChild(shell, "playlist-enqueue"));
        lastCall("enqueue");
        tryCompare(feedbackLine(), "visible", false);
    }
    function test_roomGuestCannotPlayOrEnqueue() {
        useFavorites(3, false);
        openPanel();
        joinAsGuest();
        const reason = "Durante a sala você ouve a fila do anfitrião. A sua fila volta quando você sair.";
        for (const name of ["playlist-play", "playlist-enqueue"]) {
            const button = findChild(shell, name);
            verify(!button.enabled, name);
            compare(button.Accessible.description, reason);
        }
        let menu = openPlaylistMenu();
        for (const name of ["playlist-menu-play", "playlist-menu-enqueue"]) {
            const item = menuItem(menu, name);
            verify(!item.enabled, name);
            compare(item.Accessible.description, reason);
        }
        verify(menuItem(menu, "playlist-menu-rename").enabled);
        keyClick(Qt.Key_Escape);
        closedMenu(menu);
        const list = findChild(shell, "playlist-entries");
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const row = rowAt("playlist-entries", 1);
        mouseDoubleClickSequence(row, row.width / 2, row.height / 2);
        compare(backend.calls.length, 0);
        menu = openTrackMenuAt(1);
        for (const name of ["playlist-track-menu-play", "playlist-track-menu-enqueue"]) {
            const item = menuItem(menu, name);
            verify(!item.enabled, name);
            compare(item.Accessible.description, reason);
        }
        verify(menuItem(menu, "playlist-track-menu-remove").enabled);
        compare(backend.calls.length, 0);
    }
    function test_feedbackLeavesWithTheSelection() {
        useFavorites(3, false);
        openPanel();
        backend.accept = false;
        clickVisible(findChild(shell, "playlist-play"));
        tryCompare(feedbackLine(), "visible", true);
        backend.selectedPlaylistId = "2";
        tryCompare(feedbackLine(), "visible", false);
        backend.selectedPlaylistId = "1";
        clickVisible(findChild(shell, "playlist-play"));
        tryCompare(feedbackLine(), "visible", true);
        page().close();
        tryCompare(page(), "visible", false);
        compare(page().feedbackText, "");
    }
    function test_playNowWorksWhileASaveRuns() {
        useFavorites(3, false);
        openPanel();
        backend.busy = true;
        verify(!findChild(shell, "playlist-add-files").enabled);
        const play = findChild(shell, "playlist-play");
        verify(play.enabled);
        clickVisible(play);
        compare(lastCall("playNow").args, ["1"]);
        const list = findChild(shell, "playlist-entries");
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Return);
        compare(lastCall("playEntry").args, ["1", "12"]);
        compare(backend.calls.length, 2);
    }
    function test_remainingOptionalNavigationActionsFitTogether() {
        shell.downloads = optionalDownloads;
        shell.embeddedBrowser = optionalBrowser;
        shell.profile = optionalProfile;
        wait(0);
        verify(waitForPolish(shell));
        const viewport = findChild(shell, "navigation-viewport");
        verify(viewport);
        let previousBottom = -1;
        for (const name of ["now", "playlists", "downloads", "embedded-browser", "theme-toggle", "preferences", "profile-chip"]) {
            const button = findChild(shell, name);
            const boundary = name === "theme-toggle" && shell.inlinePages ? findChild(shell, "workspace-header") : viewport;
            verify(button && button.visible);
            if (button.enabled) {
                button.forceActiveFocus(Qt.TabFocusReason);
                tryVerify(() => button.activeFocus);
            }
            tryVerify(() => {
                const point = button.mapToItem(boundary, 0, 0);
                return point.x >= 0 && point.y >= 0 && point.x + button.width <= boundary.width && point.y + button.height <= boundary.height;
            }, 5000, name + " must be reachable inside its actual clipped viewport or header");
            if (boundary === viewport) {
                const y = button.mapToItem(viewport.contentItem, 0, 0).y;
                verify(y >= previousBottom, name + " y=" + y + " previousBottom=" + previousBottom);
                previousBottom = y + button.height;
            }
        }
    }

    function test_playlistsCaptures_data() {
        const rows = [];
        for (const scene of ["playlist", "menu", "recovery", "delete"]) {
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
    function test_playlistsCaptures(data) {
        const state = presenter.playbackState;
        backend.playlists = [
            {
                id: "1",
                name: "Favoritas 日本",
                count: 4,
                visibleToRoom: true,
                coverPaths: ["C:/Music/duplicate.mp3", "C:/Music/other.mp3", "E:/Backup/perdida.mp3"]
            },
            {
                id: "2",
                name: "Estrada de sábado",
                count: 12,
                visibleToRoom: false,
                coverPaths: ["C:/Music/other.mp3"]
            },
            {
                id: "3",
                name: "Segunda",
                count: 0,
                visibleToRoom: false,
                coverPaths: []
            }
        ];
        backend.entries = backend.entries.concat([
            {
                id: "14",
                title: "perdida.mp3",
                path: "E:/Backup/perdida.mp3"
            }
        ]);
        shell.destroy();
        shell = createTemporaryObject(productShellComponent, null);
        verify(shell);
        shell.width = data.width;
        shell.height = data.height;
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
        themeChanged = true;
        themePresenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme);
        tryCompare(shell.uiContract, "darkTheme", data.dark);
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        openPanel();
        useLibrary({
            "C:/Music/duplicate.mp3": {
                recordId: "01.svg",
                title: "Canção do Mar",
                artist: "Lia Campos",
                available: true
            },
            "C:/Music/other.mp3": {
                recordId: "02.svg",
                title: "Maré Alta",
                artist: "Lia Campos",
                available: true
            },
            "E:/Backup/perdida.mp3": {
                recordId: "03.svg",
                title: "Fio da Manhã",
                artist: "",
                available: false
            }
        });
        const gone = rowAt("playlist-entries", 3);
        tryCompare(findChild(gone, "playlist-entry-title"), "text", "Fio da Manhã");
        if (data.scene === "playlist") {
            const hovered = rowAt("playlist-entries", 1);
            mouseMove(hovered, hovered.width / 2, hovered.height / 2);
            tryCompare(hovered, "actionsShown", true);
        } else if (data.scene === "menu") {
            const list = findChild(shell, "playlist-entries");
            list.currentIndex = 1;
            list.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(list, "activeFocus", true);
            keyClick(Qt.Key_Menu);
            openedMenu("playlist-track-menu");
        } else if (data.scene === "recovery") {
            backend.hasPendingChange = true;
            backend.statusText = saveFailure;
            const notice = findChild(shell, "playlists-recovery");
            tryCompare(notice, "visible", true);
            clickVisible(findChild(notice, "playlists-recovery-more"));
            openedMenu("playlists-recovery-menu");
        } else {
            openDelete();
        }
        // The menus and the dialog have run their entry at opened; the bars of the lists fade on their own.
        Support.scrollBarsSettled(testCase, null, {
            "views": function () {
                return [findChild(shell, "playlists-list"), findChild(shell, "playlist-entries")];
            },
            // No list scrolls and each thumb is at the opacity AccessibleScrollBar gives it, not on the way there.
            "targetOpacity": function (list, bar) {
                const shown = shell.uiContract.highContrast ? bar.size < 1 : (bar.policy === ScrollBar.AlwaysOn || (bar.active && bar.size < 1));
                return shown ? 1 : 0;
            }
        });
        verify(waitForPolish(shell));
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, data.width);
        compare(image.height, data.height);
        const artifact = driver.artifactPath("aurora-playlists-" + data.scene + "-" + data.width + "-" + (data.dark ? "dark" : "light") + ".png");
        if (artifact.length > 0)
            image.save(artifact);
        compare(presenter.playbackState, state, "the captures never start or stop the audio");
    }
}
