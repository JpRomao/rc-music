import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0

// S10.1: roles, per-person overrides and moderation on the host's room page, and a guest's controls
// following its permissions, over a fake room: no network, no audio.
TestCase {
    id: testCase
    name: "ListeningRoomRoles"
    when: windowShown
    readonly property PlayerPresenter localPresenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    property var shell

    QtObject {
        id: fakeRoom
        property bool available: true
        property int role: 1
        property string state: "open"
        property bool busy: false
        property string inviteLink: "https://sala.example/r#convite"
        property ListModel members: ListModel {}
        property ListModel pendingRequests: ListModel {}
        property ListModel queue: ListModel {}
        property ListModel roles: ListModel {}
        property ListModel knownPeople: ListModel {}
        readonly property int memberCount: members.count
        property string hostNickname: "Joao"
        property int maxListeners: 5
        property bool untilRevoked: false
        property string errorText: ""
        property bool privacyNoticeRequired: false
        readonly property int minimumListeners: 1
        readonly property int maximumListeners: 10
        readonly property int defaultListeners: 5
        property int initialRoleId: 1
        readonly property int permissionCount: 7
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
        property var calls: []
        function record(call) {
            calls = calls.concat([call]);
        }
        function roleRow(roleId) {
            for (let row = 0; row < roles.count; ++row) {
                if (roles.get(row).roleId === roleId)
                    return row;
            }
            return -1;
        }
        function createRole(name, mask) {
            record("create:" + name + ":" + mask);
            const id = roles.count + 1;
            roles.append({
                roleId: id,
                name: name,
                permissions: mask,
                initial: false,
                holders: 0
            });
            return id;
        }
        // A name the binding refuses (already taken, for example).
        property string refusedRoleName: ""
        function renameRole(roleId, name) {
            record("rename:" + roleId + ":" + name);
            if (name === refusedRoleName)
                return false;
            roles.setProperty(roleRow(roleId), "name", name);
            return true;
        }
        function setRolePermission(roleId, permission, allowed) {
            record("permission:" + roleId + ":" + permission + ":" + allowed);
            const row = roleRow(roleId);
            const mask = roles.get(row).permissions;
            roles.setProperty(row, "permissions", allowed ? (mask | (1 << permission)) : (mask & ~(1 << permission)));
            return true;
        }
        function removeRole(roleId) {
            record("remove:" + roleId);
            if (roleId === initialRoleId)
                return 1;
            roles.remove(roleRow(roleId));
            return 0;
        }
        function setInitialRole(roleId) {
            record("initial:" + roleId);
            initialRoleId = roleId;
            return true;
        }
        property int personRoleId: 1
        property var personOverrides: [-1, -1, -1, -1, -1, -1, -1]
        function assignRole(fingerprint, roleId) {
            record("assign:" + fingerprint + ":" + roleId);
            personRoleId = roleId;
            return true;
        }
        function setOverride(fingerprint, permission, value) {
            record("override:" + fingerprint + ":" + permission + ":" + value);
            const next = personOverrides.slice();
            next[permission] = value;
            personOverrides = next;
            return true;
        }
        // The binding resets its people model on every arrival and departure: everyone is removed, then added back.
        function replaceMembers(rows) {
            members.clear();
            for (const row of rows)
                members.append(row);
        }
        function withoutMember(fingerprint) {
            const rows = [];
            for (let row = 0; row < members.count; ++row) {
                const member = members.get(row);
                if (member.fingerprint !== fingerprint)
                    rows.push({
                        fingerprint: member.fingerprint,
                        nickname: member.nickname,
                        avatarSource: member.avatarSource,
                        isHost: member.isHost,
                        isSelf: member.isSelf,
                        hasSyncDrift: member.hasSyncDrift,
                        syncDriftMs: member.syncDriftMs
                    });
            }
            return rows;
        }
        // Like the binding, kicking and blocking take the person out of the room inside the call.
        function kick(fingerprint) {
            record("kick:" + fingerprint);
            replaceMembers(withoutMember(fingerprint));
            return true;
        }
        function block(fingerprint) {
            record("block:" + fingerprint);
            replaceMembers(withoutMember(fingerprint));
            return true;
        }
        function unblock(fingerprint) {
            record("unblock:" + fingerprint);
            knownPeople.setProperty(0, "blocked", false);
            return true;
        }
        function person(fingerprint) {
            return {
                known: true,
                roleId: personRoleId,
                blocked: false,
                overrides: personOverrides
            };
        }
        function roomNext() {
            record("next");
            return canSkip;
        }
        function roomPrevious() {
            record("previous");
            return canSkip;
        }
        function roomTogglePlayback() {
            record("toggle");
            return canPause;
        }
        function roomSeekBy(deltaMs) {
            record("seek:" + deltaMs);
            return canSkip;
        }
        function roomRemove(itemId) {
            record("remove-item:" + itemId);
            return canEditQueue;
        }
        function roomMove(itemId, destination) {
            record("move-item:" + itemId + ":" + destination);
            return canEditQueue;
        }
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
            errorText = "";
        }
    }

    Component {
        id: shellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testCase.localPresenter
            room: fakeRoom
        }
    }

    function init() {
        fakeRoom.role = 1;
        fakeRoom.state = "open";
        fakeRoom.members.clear();
        fakeRoom.queue.clear();
        fakeRoom.roles.clear();
        fakeRoom.knownPeople.clear();
        fakeRoom.initialRoleId = 1;
        fakeRoom.permissions = 0;
        fakeRoom.canSkip = false;
        fakeRoom.canPause = false;
        fakeRoom.canEditQueue = false;
        fakeRoom.roomPlaying = false;
        fakeRoom.roomHasCurrent = false;
        fakeRoom.rosterUnsaved = false;
        fakeRoom.refusedRoleName = "";
        fakeRoom.untilRevoked = false;
        fakeRoom.calls = [];
        fakeRoom.personRoleId = 1;
        fakeRoom.personOverrides = [-1, -1, -1, -1, -1, -1, -1];
        fakeRoom.roles.append({
            roleId: 1,
            name: "Ouvinte",
            permissions: 0,
            initial: true,
            holders: 0
        });
        fakeRoom.roles.append({
            roleId: 2,
            name: "DJ",
            permissions: 127,
            initial: false,
            holders: 0
        });
        fakeRoom.members.append(hostRow());
    }
    function memberRow(fingerprint, nickname, avatar, isHost) {
        return {
            fingerprint: fingerprint,
            nickname: nickname,
            avatarSource: "qrc:/rc_music/avatars/" + avatar + ".svg",
            isHost: isHost,
            isSelf: isHost,
            hasSyncDrift: false,
            syncDriftMs: 0
        };
    }
    function hostRow() {
        return memberRow("fp-host", "Joao", "avatar-04", true);
    }
    function liaRow() {
        return memberRow("fp-lia", "Lia", "avatar-02", false);
    }
    function anaRow() {
        return memberRow("fp-ana", "Ana", "avatar-03", false);
    }
    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        wait(0);
        driver.resetLocalScenario();
    }
    function createShell() {
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 1100;
        shell.height = 720;
        shell.requestActivate();
        tryVerify(() => testCase.shell.active);
        return shell;
    }
    function openPage() {
        const button = findChild(shell, "room");
        verify(button);
        tryVerify(() => button.visible);
        mouseClick(button);
        const panel = findChild(shell, "room-panel");
        tryVerify(() => panel.visible);
        return panel;
    }
    // Repeater delegates are visual children only, so findChild (the object tree) misses them.
    function findItem(parent, name) {
        const items = parent.children || [];
        for (let index = 0; index < items.length; ++index) {
            if (items[index].objectName === name)
                return items[index];
            const found = findItem(items[index], name);
            if (found)
                return found;
        }
        return null;
    }
    function findAll(parent, name, found) {
        const items = parent.children || [];
        for (let index = 0; index < items.length; ++index) {
            if (items[index].objectName === name)
                found.push(items[index]);
            findAll(items[index], name, found);
        }
        return found;
    }
    function descendants(parent, found) {
        const items = parent.children || [];
        for (let index = 0; index < items.length; ++index) {
            found.push(items[index]);
            descendants(items[index], found);
        }
        return found;
    }
    // The one visible item of that name (Repeater rows repeat their names).
    function shownItem(name) {
        let shown = null;
        tryVerify(() => {
            shown = findAll(testCase.shell.contentItem, name, []).find(item => item.visible) || null;
            return shown !== null;
        }, 1000, name);
        return shown;
    }
    function visibleChild(name) {
        const item = findChild(shell, name) || findItem(shell.contentItem, name) || findItem(shell.overlay, name);
        verify(item, name);
        tryVerify(() => item.visible, 1000, name);
        return item;
    }
    // Reaches an item with Tab alone, as someone without a mouse would.
    function tabTo(name) {
        for (let step = 0; step < 120; ++step) {
            const focused = shell.activeFocusItem;
            if (focused && (focused.objectName === name || (focused.parent && focused.parent.objectName === name)))
                return focused;
            keyClick(Qt.Key_Tab);
        }
        fail("Tab never reached " + name);
        return null;
    }
    function addLia() {
        fakeRoom.members.append(liaRow());
    }
    // A control inside an open dialog (the dialog body is a popup: findChild misses Repeater rows).
    function inDialog(dialog, name) {
        const item = findItem(dialog.contentItem, name);
        verify(item, name);
        return item;
    }
    // The ⋯ of a person as the page shows it now (the rows are rebuilt whenever someone comes or goes).
    function actionsOf(nickname) {
        const rows = findAll(shell.contentItem, "room-member-row", []).filter(row => row.visible && row.nickname === nickname);
        verify(rows.length === 1, nickname);
        return findItem(rows[0], "room-member-actions");
    }
    function openMemberDialog(nickname) {
        const actions = actionsOf(nickname);
        actions.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const dialog = findChild(shell, "room-member-dialog");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        return dialog;
    }
    function openRolesDialog() {
        const edit = visibleChild("room-roles-edit");
        edit.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const dialog = findChild(shell, "room-roles-dialog");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        return dialog;
    }
    readonly property var permissionNames: ["Pular", "Pausar", "Adicionar faixas das playlists", "Adicionar playlists inteiras", "Editar fila", "Enviar faixas do computador", "Adicionar do YouTube"]
    readonly property var permissionDescriptions: ["Próxima, anterior e mudar a posição", "Pausar e continuar", "Faixas das playlists visíveis para a sala", "Uma playlist visível inteira", "Remover e reordenar", "Enviar arquivos seus para o anfitrião", "Reservado"]

    function test_theRoleEditorWorksFromTheKeyboardAndNamesEachPermission() {
        fakeRoom.roles.setProperty(1, "holders", 2);
        createShell();
        const panel = openPage();
        tryVerify(() => findChild(testCase.shell, "room-copy-link").activeFocus);
        // Editar cargos… is a Tab stop of the page; Enter opens the roles window on the initial role.
        tabTo("room-roles-edit");
        keyClick(Qt.Key_Return);
        const dialog = findChild(shell, "room-roles-dialog");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        compare(dialog.title, "Cargos da sala");
        compare(inDialog(dialog, "dialog-title").text, "Cargos da sala");
        verify(panel.blockingUiOpen);
        const initial = inDialog(dialog, "room-initial-role");
        tryVerify(() => initial.activeFocus);
        compare(inDialog(dialog, "room-roles-hint").text, "O que cada cargo pode fazer na sala. As mudanças valem na hora para quem está na sala.");
        compare(inDialog(dialog, "room-initial-role-label").text, "Cargo inicial do convite");
        const field = inDialog(dialog, "room-role-name");
        compare(field.text, "Ouvinte");
        compare(field.Accessible.name, "Nome do cargo Ouvinte");
        compare(inDialog(dialog, "room-role-name-label").text, "Nome do cargo Ouvinte");

        // The list names each role and how many people have it; choosing DJ shows DJ.
        const list = inDialog(dialog, "room-roles-list");
        const dj = findItem(list, "room-role-2");
        verify(dj, "DJ is in the list");
        compare(dj.Accessible.name, "DJ");
        compare(dj.Accessible.description, "2 pessoas com este cargo");
        // The button already carries the name and the holders: its texts stay out of the reader.
        const djTexts = descendants(dj.contentItem, []).filter(item => item.text !== undefined);
        compare(djTexts.map(item => item.text), ["DJ", "2 pessoas com este cargo"]);
        for (const text of djTexts)
            verify(text.Accessible.ignored, "ignored: " + text.text);
        verify(findItem(list, "room-role-1").checked, "the initial role starts chosen");
        verify(!dj.checked);
        dj.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        tryCompare(field, "text", "DJ");
        verify(dj.checked);
        compare(inDialog(dialog, "room-role-name-label").text, "Nome do cargo DJ");

        // Every permission is a switch with its name and description in view, and says which role it belongs to.
        for (let index = 0; index < 7; ++index) {
            const box = inDialog(dialog, "room-role-permission-" + index);
            compare(box.Accessible.name, permissionNames[index] + " — cargo DJ");
            compare(box.Accessible.role, Accessible.CheckBox);
            compare(box.description, permissionDescriptions[index]);
            compare(box.Accessible.description, permissionDescriptions[index]);
            verify(box.activeFocusOnTab);
            verify(box.checked, "DJ has every permission");
            compare(inDialog(dialog, "room-role-permission-" + index + "-label").text, permissionNames[index]);
            compare(inDialog(dialog, "room-role-permission-" + index + "-description").text, permissionDescriptions[index]);
        }

        // Creating: type the name and press Enter; the new role is the one being edited.
        tabTo("room-new-role-name");
        compare(inDialog(dialog, "room-new-role-name").Accessible.name, "Nome do novo cargo");
        compare(inDialog(dialog, "room-new-role-name-label").text, "Nome do novo cargo");
        keyClick("A");
        for (const letter of "migos")
            keyClick(letter);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls, ["create:Amigos:0"]);
        tryCompare(field, "text", "Amigos");
        compare(inDialog(dialog, "room-new-role-name").text, "");
        verify(findItem(list, "room-role-3"));

        // Space on a switch sets the permission of the chosen role.
        tabTo("room-role-permission-0");
        keyClick(Qt.Key_Space);
        keyClick(Qt.Key_Tab);
        verify(inDialog(dialog, "room-role-permission-1").activeFocus);
        keyClick(Qt.Key_Space);
        compare(fakeRoom.calls, ["create:Amigos:0", "permission:3:0:true", "permission:3:1:true"]);
        verify(inDialog(dialog, "room-role-permission-0").checked);
        verify(inDialog(dialog, "room-role-permission-1").checked);
        verify(!inDialog(dialog, "room-role-permission-2").checked);
        compare(inDialog(dialog, "room-role-permission-0").Accessible.name, "Pular — cargo Amigos");

        // Renaming is typing a new name and pressing Enter.
        compare(field.Accessible.name, "Nome do cargo Amigos");
        field.forceActiveFocus(Qt.TabFocusReason);
        field.selectAll();
        for (const letter of "Turma")
            keyClick(letter);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls[fakeRoom.calls.length - 1], "rename:3:Turma");
        tryCompare(field, "text", "Turma");
    }

    function test_theInitialRoleCannotBeRemovedUntilAnotherIsChosen() {
        createShell();
        openPage();
        const dialog = openRolesDialog();
        const remove = inDialog(dialog, "room-role-remove");
        compare(remove.text, "Excluir cargo");
        compare(remove.Accessible.name, "Excluir o cargo Ouvinte");
        compare(remove.kind, AuroraButton.Danger);
        compare(remove.iconName, "trash");
        verify(!remove.enabled, "the initial role cannot be removed");
        compare(remove.description, "Para excluir, escolha outro cargo inicial");
        compare(remove.Accessible.description, "Para excluir, escolha outro cargo inicial");
        mouseClick(remove);
        compare(fakeRoom.calls, []);
        compare(fakeRoom.roles.count, 2);

        const initial = inDialog(dialog, "room-initial-role");
        compare(initial.Accessible.name, "Cargo inicial do convite");
        compare(initial.currentText, "Ouvinte");
        initial.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Down);
        compare(fakeRoom.initialRoleId, 2);
        tryCompare(initial, "currentText", "DJ");
        tryVerify(() => remove.enabled);
        compare(remove.description, "");
        remove.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls, ["initial:2", "remove:1"]);
        compare(fakeRoom.roles.count, 1);
        // The window moves on to the initial role, and the keyboard to its place in the list.
        tryCompare(inDialog(dialog, "room-role-name"), "text", "DJ");
        tryVerify(() => testCase.findItem(dialog.contentItem, "room-role-2").activeFocus);
        verify(!inDialog(dialog, "room-roles-message").visible);

        // A name the binding refuses shows the error and keeps the old name.
        fakeRoom.refusedRoleName = "Ouvinte";
        const field = inDialog(dialog, "room-role-name");
        field.forceActiveFocus(Qt.TabFocusReason);
        field.selectAll();
        for (const letter of "Ouvinte")
            keyClick(letter);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls[fakeRoom.calls.length - 1], "rename:2:Ouvinte");
        const message = inDialog(dialog, "room-roles-message");
        tryVerify(() => message.visible);
        compare(message.text, "Não foi possível salvar o cargo. Use um nome que ainda não existe.");
        compare(message.tone, AuroraFeedback.Error);
        compare(message.Accessible.role, Accessible.AlertMessage);
        tryCompare(field, "text", "DJ");
    }

    function test_theHostSetsAPersonsRoleAndOverridesAndKicksWithBlock() {
        addLia();
        fakeRoom.personOverrides = [-1, -1, 1, 0, -1, -1, -1];
        createShell();
        const panel = openPage();
        const actions = shownItem("room-member-actions");
        compare(actions.Accessible.name, "Cargo e permissões de Lia");
        actions.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const dialog = findChild(shell, "room-member-dialog");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        verify(panel.blockingUiOpen);
        compare(dialog.title, "Lia");
        compare(dialog.width, 600);
        compare(inDialog(dialog, "room-member-dialog-avatar").size, 56);
        compare(inDialog(dialog, "room-member-dialog-close").text, "Fechar");
        const role = inDialog(dialog, "room-member-role");
        tryVerify(() => role.activeFocus);
        compare(role.Accessible.name, "Cargo de Lia");
        compare(inDialog(dialog, "room-member-role-label").text, "Cargo de Lia");
        compare(role.currentText, "Ouvinte");
        keyClick(Qt.Key_Down);
        compare(fakeRoom.calls, ["assign:fp-lia:2"]);
        tryCompare(role, "currentText", "DJ");
        compare(inDialog(dialog, "room-member-permissions-title").text, "Permissões de Lia");

        // Each permission: its name and description, and Como o cargo, Liberar or Negar for Lia, from today's overrides.
        for (let index = 0; index < 7; ++index) {
            compare(inDialog(dialog, "room-member-permission-" + index + "-label").text, permissionNames[index]);
            compare(inDialog(dialog, "room-member-permission-" + index + "-description").text, permissionDescriptions[index]);
            const choice = inDialog(dialog, "room-member-override-" + index);
            compare(choice.Accessible.name, permissionNames[index] + " (Lia)");
            compare(choice.options, ["Como o cargo", "Liberar", "Negar"]);
        }
        compare(inDialog(dialog, "room-member-override-2").currentIndex, 1, "Adicionar faixas das playlists allowed");
        compare(inDialog(dialog, "room-member-override-3").currentIndex, 2, "Adicionar playlists inteiras denied");

        // Pausar (permission 1): allowed, denied, then back to the role, with the arrows and Home.
        keyClick(Qt.Key_Tab);
        const skip = inDialog(dialog, "room-member-override-0");
        tryVerify(() => skip.activeFocus);
        compare(skip.Accessible.name, "Pular (Lia)");
        compare(skip.currentIndex, 0);
        keyClick(Qt.Key_Tab);
        const pause = inDialog(dialog, "room-member-override-1");
        tryVerify(() => pause.activeFocus);
        compare(pause.Accessible.name, "Pausar (Lia)");
        keyClick(Qt.Key_Right);
        compare(fakeRoom.calls, ["assign:fp-lia:2", "override:fp-lia:1:1"]);
        compare(pause.currentIndex, 1);
        keyClick(Qt.Key_Right);
        compare(fakeRoom.calls[fakeRoom.calls.length - 1], "override:fp-lia:1:0");
        compare(pause.currentIndex, 2);
        keyClick(Qt.Key_Home);
        compare(fakeRoom.calls[fakeRoom.calls.length - 1], "override:fp-lia:1:-1");
        compare(pause.currentIndex, 0);

        const kick = inDialog(dialog, "room-member-kick");
        compare(kick.text, "Expulsar");
        compare(kick.Accessible.name, "Expulsar Lia");
        compare(kick.kind, AuroraButton.Danger);
        compare(kick.iconName, "user-minus");
        const block = inDialog(dialog, "room-member-block");
        compare(block.text, "Expulsar e bloquear");
        compare(block.Accessible.name, "Expulsar e bloquear Lia");
        compare(block.kind, AuroraButton.Danger);
        compare(block.iconName, "prohibit");
        // No fingerprint is ever shown.
        for (const item of descendants(dialog.contentItem, []))
            verify(String(item.text || "").indexOf("fp-") < 0 && String(item.Accessible.name || "").indexOf("fp-") < 0, item.objectName);

        // Expulsar e bloquear acts at once in this slice; Lia leaves, and only the host is left: Copiar link.
        block.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls[fakeRoom.calls.length - 1], "block:fp-lia");
        tryVerify(() => !dialog.visible);
        tryVerify(() => testCase.findChild(testCase.shell, "room-copy-link").activeFocus, 1000, "nobody left after Lia: Copiar link");
        verify(!panel.blockingUiOpen);
    }

    // F1: the people model resets on every arrival and departure; the dialog follows its person by fingerprint.
    function test_theMemberDialogFollowsItsPerson() {
        fakeRoom.replaceMembers([hostRow(), liaRow(), anaRow()]);
        createShell();
        const panel = openPage();
        let dialog = openMemberDialog("Lia");
        verify(panel.memberPresent("fp-lia"));
        verify(!panel.memberPresent("fp-nobody"));

        // Lia leaves: the dialog closes, and the keyboard goes to the next person, Ana.
        fakeRoom.replaceMembers([hostRow(), anaRow()]);
        tryVerify(() => !dialog.visible);
        verify(!panel.memberPresent("fp-lia"));
        tryVerify(() => testCase.actionsOf("Ana").activeFocus, 1000, "the next person after Lia");

        // Ana's dialog closes when the room ends.
        dialog = openMemberDialog("Ana");
        fakeRoom.role = 0;
        fakeRoom.state = "idle";
        tryVerify(() => !dialog.visible);
        verify(!panel.blockingUiOpen);

        // Ana leaves and Lia stays: Lia's dialog stays open, and closing it returns to Lia's ⋯ of now.
        fakeRoom.role = 1;
        fakeRoom.state = "open";
        fakeRoom.replaceMembers([hostRow(), liaRow(), anaRow()]);
        dialog = openMemberDialog("Lia");
        compare(inDialog(dialog, "room-member-dialog-sync").visible, false);
        // Lia's row of now brings a sync difference: only checkDepartures, with the dialog still open, shows it.
        const liaWithDrift = liaRow();
        liaWithDrift.hasSyncDrift = true;
        liaWithDrift.syncDriftMs = 35;
        fakeRoom.replaceMembers([hostRow(), liaWithDrift]);
        tryVerify(() => testCase.inDialog(dialog, "room-member-dialog-sync").visible, 1000, "the departures check ran");
        verify(dialog.opened, "Lia is still in the room");
        compare(dialog.title, "Lia");
        compare(dialog.fingerprint, "fp-lia");
        mouseClick(inDialog(dialog, "room-member-dialog-close"));
        tryVerify(() => !dialog.visible);
        tryVerify(() => testCase.actionsOf("Lia").activeFocus, 1000, "back to the ⋯ of Lia, rebuilt by the reset");

        // The last person leaves: the one before her, else Copiar link.
        fakeRoom.replaceMembers([hostRow(), anaRow(), liaRow()]);
        dialog = openMemberDialog("Lia");
        fakeRoom.replaceMembers([hostRow(), anaRow()]);
        tryVerify(() => !dialog.visible);
        tryVerify(() => testCase.actionsOf("Ana").activeFocus, 1000, "the person before Lia");

        // F16: in the minimum window the dialog keeps a margin.
        shell.width = 720;
        shell.height = 520;
        tryVerify(() => panel.compact);
        dialog = openMemberDialog("Ana");
        verify(dialog.width <= 672, "dialog width " + dialog.width);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !dialog.visible);
    }

    function test_theRolesDialogOpensFromTheMenuAfterItCloses() {
        createShell();
        const panel = openPage();
        const more = visibleChild("room-host-more");
        const menu = findChild(shell, "room-host-menu");
        const dialog = findChild(shell, "room-roles-dialog");
        verify(menu, "room-host-menu");
        verify(dialog, "room-roles-dialog");
        // The window starts only once the menu is gone.
        const menuShownAtOpening = [];
        dialog.aboutToShow.connect(() => menuShownAtOpening.push(menu.visible || menu.opened));
        more.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(menu, "opened", true);
        let roles = null;
        for (let index = 0; index < menu.count; ++index) {
            if (menu.itemAt(index).objectName === "room-host-menu-roles")
                roles = menu.itemAt(index);
        }
        verify(roles, "room-host-menu-roles");
        compare(roles.text, "Editar cargos…");
        compare(roles.iconName, "pencil");
        verify(!roles.danger);
        tryVerify(() => roles.activeFocus, 1000, "without a revocable invite the keyboard starts on Editar cargos…");
        keyClick(Qt.Key_Return);
        tryCompare(dialog, "opened", true);
        compare(menuShownAtOpening, [false]);
        verify(!menu.visible);
        tryVerify(() => testCase.inDialog(dialog, "room-initial-role").activeFocus);
        verify(panel.blockingUiOpen);
        compare(shell.inlinePageClosingAllowed, false);
        const close = inDialog(dialog, "room-roles-dialog-close");
        compare(close.text, "Fechar");
        mouseClick(close);
        tryVerify(() => !dialog.visible);
        tryVerify(() => more.activeFocus, 1000, "back to Mais ações");
        verify(!panel.blockingUiOpen);

        // From the card, Esc returns to Editar cargos….
        const edit = visibleChild("room-roles-edit");
        edit.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(dialog, "opened", true);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !dialog.visible);
        tryVerify(() => edit.activeFocus, 1000, "back to Editar cargos…");
        compare(shell.currentPage, "room");

        // In the minimum window the dialog keeps a margin and the list sits above the editor.
        shell.width = 720;
        shell.height = 520;
        tryVerify(() => panel.compact);
        edit.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(dialog, "opened", true);
        verify(dialog.width <= 672, "dialog width " + dialog.width);
        const list = inDialog(dialog, "room-roles-list");
        const field = inDialog(dialog, "room-role-name");
        verify(list.mapToItem(null, 0, 0).y + list.height <= field.mapToItem(null, 0, 0).y, "the list above the editor");
        keyClick(Qt.Key_Escape);
        tryVerify(() => !dialog.visible);
    }

    function test_theRolesCardSummarizesEachRole() {
        fakeRoom.roles.setProperty(0, "holders", 1);
        fakeRoom.roles.setProperty(1, "holders", 2);
        createShell();
        openPage();
        const card = visibleChild("room-roles");
        compare(findChild(card, "room-roles-title").text, "Cargos");
        const listener = findItem(card, "room-role-summary-1");
        const dj = findItem(card, "room-role-summary-2");
        verify(listener, "room-role-summary-1");
        verify(dj, "room-role-summary-2");
        compare(findItem(listener, "room-role-summary-name").text, "Ouvinte");
        compare(findItem(dj, "room-role-summary-name").text, "DJ");
        const initialChip = findItem(listener, "room-role-summary-initial");
        verify(initialChip.visible);
        compare(initialChip.text, "cargo inicial");
        compare(initialChip.tone, AuroraChip.Neutral);
        verify(!findItem(dj, "room-role-summary-initial").visible);
        compare(findItem(listener, "room-role-summary-holders").text, "1 pessoa com este cargo");
        compare(findItem(dj, "room-role-summary-holders").text, "2 pessoas com este cargo");
        const edit = findItem(card, "room-roles-edit");
        verify(edit && edit.visible);
        compare(edit.kind, AuroraButton.Tonal);
        compare(edit.iconName, "pencil");
        compare(edit.text, "Editar cargos…");
        // The old inline editor is gone.
        verify(!findItem(shell.contentItem, "room-roles-editor"));
        verify(!findItem(shell.contentItem, "room-role-name-1"));
    }

    function test_aBlockedPersonIsLetBackInFromTheKnownList() {
        fakeRoom.knownPeople.append({
            fingerprint: "fp-caio",
            nickname: "Caio",
            avatarSource: "qrc:/rc_music/avatars/avatar-01.svg",
            roleId: 1,
            roleName: "Ouvinte",
            blocked: true,
            present: false
        });
        createShell();
        openPage();
        compare(visibleChild("room-known-name").text, "Caio");
        compare(visibleChild("room-known-blocked").text, "bloqueada");
        const unblock = visibleChild("room-unblock");
        compare(unblock.text, "Desbloquear");
        compare(unblock.Accessible.name, "Desbloquear Caio");
        tryVerify(() => findChild(testCase.shell, "room-copy-link").activeFocus);
        tabTo("room-unblock");
        keyClick(Qt.Key_Space);
        compare(fakeRoom.calls, ["unblock:fp-caio"]);
        tryVerify(() => !findItem(testCase.shell.contentItem, "room-unblock").visible);
        compare(findItem(shell.contentItem, "room-known-name").text, "Caio");
        verify(!findItem(shell.contentItem, "room-known-blocked").visible);
    }

    function addKnown(fingerprint, nickname, present, blocked) {
        fakeRoom.knownPeople.append({
            fingerprint: fingerprint,
            nickname: nickname,
            avatarSource: "qrc:/rc_music/avatars/avatar-01.svg",
            roleId: 1,
            roleName: "Ouvinte",
            blocked: blocked,
            present: present
        });
    }

    // Pessoas conhecidas lists who is out of the room or blocked; the blocked mark is an error chip.
    function test_knownPeopleShowBlockedAsAChip() {
        addKnown("fp-caio", "Caio", false, true);
        addKnown("fp-bia", "Bia", true, false);
        addKnown("fp-duda", "Duda", false, false);
        createShell();
        openPage();
        const known = visibleChild("room-known");
        compare(findChild(known, "room-known-title").text, "Pessoas conhecidas");
        const shownNames = () => testCase.findAll(known, "room-known-name", []).filter(item => item.visible).map(item => item.text);
        tryVerify(() => shownNames().length === 2);
        compare(shownNames(), ["Caio", "Duda"]);
        const chips = findAll(known, "room-known-blocked", []).filter(item => item.visible);
        compare(chips.length, 1, "only Caio is blocked");
        const chip = chips[0];
        compare(chip.text, "bloqueada");
        compare(chip.tone, AuroraChip.Error);
        const unblocks = findAll(known, "room-unblock", []).filter(item => item.visible);
        compare(unblocks.length, 1);
        const unblock = unblocks[0];
        compare(unblock.text, "Desbloquear");
        compare(unblock.kind, AuroraButton.Quiet);
        compare(unblock.Accessible.name, "Desbloquear Caio");
        const avatar = findItem(known, "room-known-avatar");
        verify(avatar && avatar.visible);
        compare(avatar.size, 32);
        mouseClick(unblock);
        compare(fakeRoom.calls, ["unblock:fp-caio"]);
        tryVerify(() => !chip.visible);
        verify(!unblock.visible);
        compare(shownNames(), ["Caio", "Duda"]);

        // Everyone known is in the room and free: the card goes.
        fakeRoom.knownPeople.setProperty(0, "present", true);
        verify(known.visible);
        fakeRoom.knownPeople.setProperty(2, "present", true);
        tryVerify(() => !known.visible);
    }

    function joinAsGuest() {
        fakeRoom.role = 2;
        fakeRoom.state = "joined";
        fakeRoom.roomHasCurrent = true;
        fakeRoom.roomPlaying = true;
        fakeRoom.queue.append({
            itemId: "7",
            title: "Primeira",
            artist: "Artista",
            addedBy: "Joao",
            avatarSource: "qrc:/rc_music/avatars/avatar-04.svg",
            available: true,
            current: true
        });
        fakeRoom.queue.append({
            itemId: "8",
            title: "Segunda",
            artist: "Artista",
            addedBy: "Joao",
            avatarSource: "qrc:/rc_music/avatars/avatar-04.svg",
            available: true,
            current: false
        });
    }

    function test_aGuestsTransportFollowsItsPermissions() {
        joinAsGuest();
        createShell();
        const pause = findChild(shell, "play-pause");
        const next = findChild(shell, "next");
        const previous = findChild(shell, "previous");
        verify(pause && next && previous);
        for (const button of [pause, next, previous]) {
            verify(!button.enabled, button.objectName);
            compare(button.Accessible.description, "O host não liberou", button.objectName);
            verify(button.toolTipText.indexOf("O host não liberou") >= 0, button.objectName);
        }
        compare(pause.accessibleName, shell.uiContract.actionPause);
        keyClick(Qt.Key_Space);
        compare(fakeRoom.calls, ["toggle"]);

        // The host allows Pausar: the next state enables pause, and it becomes a room intent.
        fakeRoom.canPause = true;
        tryVerify(() => pause.enabled);
        compare(pause.Accessible.description, "Espaço");
        mouseClick(pause);
        compare(fakeRoom.calls, ["toggle", "toggle"]);
        verify(!next.enabled);

        fakeRoom.canSkip = true;
        tryVerify(() => next.enabled && previous.enabled);
        mouseClick(next);
        mouseClick(previous);
        keySequence("Shift+Right");
        compare(fakeRoom.calls, ["toggle", "toggle", "next", "previous", "next"]);

        // An individual override taking Pausar away disables it again.
        fakeRoom.canPause = false;
        tryVerify(() => !pause.enabled);
        compare(pause.disabledReason, "O host não liberou");
    }

    function test_aRosterTheFileDidNotTakeShowsANotice() {
        createShell();
        openPage();
        const notice = findItem(shell.contentItem, "room-roster-unsaved");
        verify(notice);
        verify(!notice.visible);
        driver.clearAccessibleAnnouncements();
        fakeRoom.rosterUnsaved = true;
        tryVerify(() => notice.visible);
        const text = "Não foi possível salvar os cargos, ajustes e bloqueios. Eles valem só até a sala fechar.";
        // A warning notice at the top of the left column, above the people in the room.
        compare(notice.tone, AuroraNotice.Warning);
        compare(notice.title, text);
        compare(notice.text, "");
        compare(notice.Accessible.role, Accessible.AlertMessage);
        compare(notice.Accessible.name, text);
        const members = visibleChild("room-members");
        tryVerify(() => notice.mapToItem(null, 0, 0).y + notice.height <= members.mapToItem(null, 0, 0).y, 1000, "above Na sala");
        verify(Math.abs(notice.mapToItem(null, 0, 0).x - members.mapToItem(null, 0, 0).x) < 1, "in the left column");
        // Screen readers hear it once, when it appears.
        tryVerify(() => testCase.driver.accessibleAnnouncementCount() === 1);
        compare(driver.lastAccessibleAnnouncement(), text);
        fakeRoom.rosterUnsaved = false;
        tryVerify(() => !notice.visible);
        wait(50);
        compare(driver.accessibleAnnouncementCount(), 1);
    }

    // Even when the local player still mirrors the shared backend, a guest never seeks it: only the
    // room moves the music (the ±s buttons and keys send room intents).
    function test_aGuestNeverSeeksTheLocalPlayer() {
        fakeRoom.role = 0;
        fakeRoom.state = "idle";
        createShell();
        driver.enqueueLocalSelection(["C:/Música/Uma.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(localPresenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        driver.publishLocalPosition(30000);
        tryCompare(localPresenter, "playbackState", PlayerPresenter.Playing);
        const progress = findChild(shell, "progress");
        tryVerify(() => progress.enabled);

        joinAsGuest();
        tryVerify(() => !progress.enabled);
        compare(progress.Accessible.description, "O host controla");
        mousePress(progress, progress.width * 0.25, progress.height / 2);
        mouseMove(progress, progress.width * 0.7, progress.height / 2);
        mouseRelease(progress, progress.width * 0.7, progress.height / 2);
        progress.value = 90000;
        // A verse tapped in the lyrics reader asks the transport for the same seek.
        findChild(shell, "transport-bar").commitImmediateSeek(60000);
        verify(!findChild(shell, "lyrics-panel").readerCanSeek);
        compare(driver.localSeekCount(), 0);
        verify(!localPresenter.seekPreviewActive && !localPresenter.seekPending);
        compare(fakeRoom.calls, []);
    }

    function test_aGuestEditsTheRoomQueueOnlyWithPermission() {
        joinAsGuest();
        createShell();
        shell.setQueueOpen(true);
        tryVerify(() => findChild(testCase.shell, "queue-panel").visible);
        const list = visibleChild("room-queue-list");
        list.currentIndex = 1;
        const remove = findChild(shell, "queue-remove");
        const up = findChild(shell, "queue-move-up");
        verify(!remove.enabled);
        verify(!up.enabled);
        compare(remove.Accessible.description, "O host não liberou");
        compare(list.Accessible.description, "O host não liberou");
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Delete);
        compare(fakeRoom.calls, []);

        fakeRoom.canEditQueue = true;
        tryVerify(() => remove.enabled && up.enabled);
        compare(remove.Accessible.description, "Delete");
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Up, Qt.AltModifier);
        compare(fakeRoom.calls, ["move-item:8:0"]);
        compare(list.currentIndex, 0);
        keyClick(Qt.Key_Delete);
        compare(fakeRoom.calls, ["move-item:8:0", "remove-item:7"]);
    }
}
