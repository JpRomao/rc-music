import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0

// Pins the playlists page as the frozen M0 fixture shows it: the page dialog
// with its own close button, the glyph buttons and the three plain dialogs.
TestCase {
    id: testCase
    name: "PlaylistsFixture"
    when: windowShown
    property var shell
    readonly property var backend: playlistsBackend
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
        readonly property bool canRetrySave: false
        property var calls: []
        function record(action, args) {
            calls = calls.concat([
                {
                    action: action,
                    args: args
                }
            ]);
            return true;
        }
        function selectPlaylist(id) {
            selectedPlaylistId = id;
            return record("select", [id]);
        }
        function createPlaylist(name) {
            return record("create", [name]);
        }
        function renamePlaylist(id, name) {
            return record("rename", [id, name]);
        }
        function deletePlaylist(id) {
            return record("delete", [id]);
        }
        function setPlaylistVisibleToRoom(id, visible) {
            return record("visibility", [id, visible]);
        }
        function saveQueueAsPlaylist(name) {
            return record("saveQueue", [name]);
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
        function retrySave() {
            return record("retrySave", []);
        }
        function discardPending() {
            return record("discardPending", []);
        }
        function discardUnsavedChange() {
            return record("discardUnsavedChange", []);
        }
        function retryLoad() {
            return record("retryLoad", []);
        }
    }
    Component {
        id: shellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testPlayerPresenter // qmllint disable unqualified
            playlists: testCase.backend
        }
    }
    function init() {
        backend.ready = true;
        backend.busy = false;
        backend.interactionAllowed = true;
        backend.hasPendingChange = false;
        backend.selectedPlaylistId = "1";
        backend.playlists = [
            {
                id: "1",
                name: "Favoritas",
                count: 2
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
                title: "Primeira",
                path: "C:/Music/primeira.mp3"
            },
            {
                id: "12",
                title: "Segunda faixa",
                path: "C:/Music/segunda.mp3"
            }
        ];
        backend.calls = [];
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 900;
        shell.height = 700;
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
    }
    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        wait(0);
    }
    function openPage() {
        const opener = findChild(shell, "playlists");
        verify(opener && opener.visible);
        mouseClick(opener);
        const dialog = findChild(findChild(shell, "playlists-panel"), "legacy-page-dialog");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        return dialog;
    }
    function openedDialog(name) {
        const dialog = findChild(shell, name);
        verify(dialog);
        tryCompare(dialog, "opened", true);
        return dialog;
    }
    function lastCall(action) {
        verify(backend.calls.length > 0);
        const call = backend.calls[backend.calls.length - 1];
        compare(call.action, action);
        return call;
    }
    function test_fixtureOpensTheLegacyDialog() {
        const dialog = openPage();
        verify(dialog.visible);
        verify(findChild(shell, "playlists-close"));
        verify(findChild(shell, "playlist-create"));
        verify(findChild(shell, "playlists-list"));
        const up = findChild(shell, "playlist-move-up");
        verify(up);
        compare(up.text, "↑");
        compare(findChild(shell, "playlist-move-down").text, "↓");
    }
    function test_fixtureNameAndDeleteDialogsStillWork() {
        openPage();
        const create = findChild(shell, "playlist-create");
        mouseClick(create);
        openedDialog("playlist-name-dialog");
        findChild(shell, "playlist-name").text = "Nova";
        mouseClick(findChild(shell, "playlist-name-submit"));
        compare(lastCall("create").args[0], "Nova");
        tryCompare(findChild(shell, "playlist-name-dialog"), "visible", false);
        tryVerify(function () {
            return create.activeFocus;
        });
        const remove = findChild(shell, "playlist-delete");
        mouseClick(remove);
        openedDialog("playlist-delete-dialog");
        mouseClick(findChild(shell, "playlist-delete-submit"));
        compare(lastCall("delete").args[0], "1");
        tryCompare(findChild(shell, "playlist-delete-dialog"), "visible", false);
        tryVerify(function () {
            return remove.activeFocus;
        });
    }
    function test_fixtureCloseReturnsFocusToTheSidebar() {
        const dialog = openPage();
        mouseClick(findChild(shell, "playlists-close"));
        tryCompare(dialog, "visible", false);
        tryVerify(function () {
            return findChild(shell, "playlists").activeFocus;
        });
    }
    function test_fixtureOpeningFocusesTheListOrTheCreateButton() {
        openPage();
        tryVerify(function () {
            return findChild(shell, "playlists-list").activeFocus;
        });
        findChild(shell, "playlists-panel").close();
        backend.playlists = [];
        backend.entries = [];
        openPage();
        tryVerify(function () {
            return findChild(shell, "playlist-create").activeFocus;
        });
    }
    function test_fixtureClosingThePageClosesItsDialogs() {
        const dialog = openPage();
        mouseClick(findChild(shell, "playlist-create"));
        openedDialog("playlist-name-dialog");
        findChild(shell, "playlists-panel").close();
        tryCompare(dialog, "visible", false);
        tryCompare(findChild(shell, "playlist-name-dialog"), "visible", false);
        mouseClick(findChild(shell, "playlists"));
        tryCompare(dialog, "opened", true);
        mouseClick(findChild(shell, "playlist-delete"));
        openedDialog("playlist-delete-dialog");
        findChild(shell, "playlists-panel").close();
        tryCompare(findChild(shell, "playlist-delete-dialog"), "visible", false);
    }
    function test_fixtureLosingInteractionClosesDialogsAndThePage() {
        const dialog = openPage();
        mouseClick(findChild(shell, "playlist-create"));
        openedDialog("playlist-name-dialog");
        backend.interactionAllowed = false;
        tryCompare(findChild(shell, "playlist-name-dialog"), "visible", false);
        tryCompare(dialog, "visible", false);
    }
}
