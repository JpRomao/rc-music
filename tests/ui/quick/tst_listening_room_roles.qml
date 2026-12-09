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
        // Like the binding, kicking and blocking take the person out of the room inside the call, unless refused.
        property bool refusesRemoval: false
        function kick(fingerprint) {
            record("kick:" + fingerprint);
            if (refusesRemoval)
                return false;
            replaceMembers(withoutMember(fingerprint));
            return true;
        }
        function block(fingerprint) {
            record("block:" + fingerprint);
            if (refusesRemoval)
                return false;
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
            record("close");
            role = 0;
            state = "idle";
        }
        function revoke() {
            record("revoke");
            role = 0;
            state = "idle";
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
        fakeRoom.privacyNoticeRequired = false;
        fakeRoom.refusesRemoval = false;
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
        const closing = shell;
        if (closing)
            closing.destroy();
        shell = null;
        tryVerify(() => !Qt.isQtObject(closing), 1000, "the window was deleted");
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
        // Choosing DJ again keeps it chosen, by keyboard and by mouse.
        keyClick(Qt.Key_Space);
        verify(dj.checked, "a second Space");
        mouseClick(dj);
        verify(dj.checked, "a click on the chosen role");

        // Every permission is a switch with its name and description in view, and says which role it belongs to.
        // Adicionar do YouTube does not exist yet, so the window does not offer it.
        compare(findItem(dialog.contentItem, "room-role-permission-6"), null, "no reserved permission");
        for (let index = 0; index < 6; ++index) {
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
        compare(findItem(dialog.contentItem, "room-member-permission-6-label"), null, "no reserved permission");
        for (let index = 0; index < 6; ++index) {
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

        // Expulsar e bloquear asks first; confirming takes Lia out, and only the host is left: Copiar link.
        block.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls[fakeRoom.calls.length - 1], "override:fp-lia:1:-1", "nothing happens before the confirmation");
        const confirmation = findChild(shell, "room-block-confirmation");
        verify(confirmation, "room-block-confirmation");
        tryCompare(confirmation, "opened", true);
        verify(!dialog.visible);
        mouseClick(inDialog(confirmation, "room-block-confirmation-confirm"));
        compare(fakeRoom.calls[fakeRoom.calls.length - 1], "block:fp-lia");
        tryVerify(() => !confirmation.visible);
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

    function biaRow() {
        return memberRow("fp-bia", "Bia", "avatar-01", false);
    }
    function menuItem(menu, name) {
        for (let index = 0; index < menu.count; ++index) {
            if (menu.itemAt(index).objectName === name)
                return menu.itemAt(index);
        }
        return null;
    }
    function popupShown(name) {
        const popup = findChild(shell, name);
        return popup !== null && popup.visible;
    }
    // The page looks again only once a change of the people is over (Qt.callLater). Later calls run in the order they
    // were asked: once this one has run, the page's look has too.
    function settleLaterCalls() {
        let done = false;
        Qt.callLater(() => {
            done = true;
        });
        tryVerify(() => done, 1000, "the later calls ran");
    }
    // The keyboard is on an item of the page, never nowhere.
    function focusInPage(panel) {
        const focused = shell.activeFocusItem;
        verify(focused !== null, "something holds the keyboard");
        for (let node = focused; node; node = node.parent) {
            if (node === panel)
                return focused;
        }
        fail("the keyboard left the page: " + focused.objectName);
        return null;
    }
    // Expulsar or Expulsar e bloquear in the person's dialog: nothing happens yet, and the confirmation opens only
    // once the dialog has closed.
    function askAbout(nickname, button, name) {
        tryVerify(() => testCase.findAll(testCase.shell.contentItem, "room-member-row", []).some(row => row.visible && row.nickname === nickname), 1000, nickname);
        const dialog = openMemberDialog(nickname);
        let shownWithTheDialog = null;
        const watchHiding = () => {
            if (!dialog.visible && shownWithTheDialog === null)
                shownWithTheDialog = testCase.popupShown(name);
        };
        dialog.visibleChanged.connect(watchHiding);
        inDialog(dialog, button).forceActiveFocus(Qt.TabFocusReason);
        const before = fakeRoom.calls;
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls, before, "nothing happens before the confirmation");
        const confirmation = findChild(shell, name);
        verify(confirmation, name);
        tryCompare(confirmation, "opened", true);
        dialog.visibleChanged.disconnect(watchHiding);
        compare(shownWithTheDialog, false, "the confirmation opens once the person's dialog has closed");
        verify(!dialog.visible);
        return confirmation;
    }
    // Fechar sala… in the host menu: nothing happens yet, and the confirmation opens only once the menu has closed.
    function askToCloseRoom() {
        const more = visibleChild("room-host-more");
        const menu = findChild(shell, "room-host-menu");
        verify(menu, "room-host-menu");
        more.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(menu, "opened", true);
        const close = menuItem(menu, "room-host-menu-close");
        verify(close, "room-host-menu-close");
        let shownWithTheMenu = null;
        const watchHiding = () => {
            if (!menu.visible && shownWithTheMenu === null)
                shownWithTheMenu = testCase.popupShown("room-close-confirmation");
        };
        menu.visibleChanged.connect(watchHiding);
        const before = fakeRoom.calls;
        mouseClick(close);
        compare(fakeRoom.calls, before, "nothing happens before the confirmation");
        compare(close.text, "Fechar sala…");
        compare(close.iconName, "close");
        verify(close.danger, "closing the room is the dangerous item");
        const confirmation = findChild(shell, "room-close-confirmation");
        verify(confirmation, "room-close-confirmation");
        tryCompare(confirmation, "opened", true);
        menu.visibleChanged.disconnect(watchHiding);
        compare(shownWithTheMenu, false, "the confirmation opens once the menu has closed");
        verify(!menu.visible);
        return confirmation;
    }

    function test_kickAndBlockAskFirst_data() {
        return [
            {
                tag: "kick",
                button: "room-member-kick",
                confirmation: "room-kick-confirmation",
                question: "Expulsar Lia?",
                consequence: "Lia sai da sala agora. Com o convite, pode pedir para entrar novamente. O cargo e os ajustes dessa pessoa são esquecidos.",
                confirmText: "Expulsar",
                call: "kick:fp-lia"
            },
            {
                tag: "block",
                button: "room-member-block",
                confirmation: "room-block-confirmation",
                question: "Expulsar e bloquear Lia?",
                consequence: "Lia sai da sala e não consegue mais entrar nas suas salas. Você pode desbloquear depois em Pessoas conhecidas.",
                confirmText: "Expulsar e bloquear",
                call: "block:fp-lia"
            }
        ];
    }
    // Comportamento novo 6: Expulsar and Expulsar e bloquear ask first, with the danger button filled.
    function test_kickAndBlockAskFirst(data) {
        addLia();
        createShell();
        const panel = openPage();
        let confirmation = askAbout("Lia", data.button, data.confirmation);
        verify(panel.blockingUiOpen);
        compare(confirmation.title, data.question);
        compare(inDialog(confirmation, "dialog-title").text, data.question);
        compare(inDialog(confirmation, "confirm-consequence").text, data.consequence);
        const cancel = inDialog(confirmation, data.confirmation + "-cancel");
        const confirm = inDialog(confirmation, data.confirmation + "-confirm");
        tryVerify(() => cancel.activeFocus, 1000, "the keyboard opens on Cancelar");
        compare(cancel.text, "Cancelar");
        compare(confirm.text, data.confirmText);
        compare(confirm.kind, AuroraButton.DangerFilled);
        verify(confirm.enabled);
        // No fingerprint is ever shown.
        for (const item of descendants(confirmation.contentItem, []))
            verify(String(item.text || "").indexOf("fp-") < 0 && String(item.Accessible.name || "").indexOf("fp-") < 0, item.objectName);

        // Cancelar calls nothing.
        mouseClick(cancel);
        tryVerify(() => !confirmation.visible);
        compare(fakeRoom.calls, []);
        verify(!panel.blockingUiOpen);

        // Confirming calls the room once.
        confirmation = askAbout("Lia", data.button, data.confirmation);
        mouseClick(inDialog(confirmation, data.confirmation + "-confirm"));
        tryVerify(() => !confirmation.visible);
        compare(fakeRoom.calls, [data.call]);
        verify(!panel.blockingUiOpen);
    }

    // Comportamento novo 6: Fechar sala… asks first.
    function test_closingTheRoomAsksFirst() {
        createShell();
        const panel = openPage();
        let confirmation = askToCloseRoom();
        verify(panel.blockingUiOpen);
        compare(confirmation.title, "Fechar a sala?");
        compare(inDialog(confirmation, "confirm-consequence").text, "Todas as pessoas saem da sala agora. A sua fila continua com você, sem as faixas que as pessoas enviaram do computador.");
        const cancel = inDialog(confirmation, "room-close-confirmation-cancel");
        const confirm = inDialog(confirmation, "room-close-confirmation-confirm");
        tryVerify(() => cancel.activeFocus, 1000, "the keyboard opens on Cancelar");
        compare(cancel.text, "Cancelar");
        compare(confirm.text, "Fechar sala");
        compare(confirm.kind, AuroraButton.DangerFilled);
        verify(confirm.enabled);
        mouseClick(cancel);
        tryVerify(() => !confirmation.visible);
        compare(fakeRoom.calls, []);
        compare(fakeRoom.role, 1);

        confirmation = askToCloseRoom();
        mouseClick(inDialog(confirmation, "room-close-confirmation-confirm"));
        tryVerify(() => !confirmation.visible);
        compare(fakeRoom.calls, ["close"]);
        // The page is back at the start.
        verify(visibleChild("room-start").visible);
        verify(!findChild(shell, "room-host-more").visible);
        verify(!panel.blockingUiOpen);
    }

    function askToRevoke() {
        const more = visibleChild("room-host-more");
        const menu = findChild(shell, "room-host-menu");
        verify(menu, "room-host-menu");
        more.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(menu, "opened", true);
        const revoke = menuItem(menu, "room-host-menu-revoke");
        verify(revoke && revoke.visible, "room-host-menu-revoke");
        const before = fakeRoom.calls;
        mouseClick(revoke);
        compare(fakeRoom.calls, before, "nothing happens before the confirmation");
        tryVerify(() => !menu.visible);
        const confirmation = findChild(shell, "room-revoke-confirmation");
        verify(confirmation, "room-revoke-confirmation");
        tryCompare(confirmation, "opened", true);
        return confirmation;
    }
    // Plano 10, pergunta 3: Cancelar convite ends the room too, so it asks first, like Fechar sala….
    function test_cancellingTheInviteAsksFirst() {
        fakeRoom.untilRevoked = true;
        createShell();
        const panel = openPage();
        let confirmation = askToRevoke();
        verify(panel.blockingUiOpen);
        compare(confirmation.title, "Cancelar o convite?");
        compare(inDialog(confirmation, "confirm-consequence").text, "O link do convite deixa de funcionar e todas as pessoas saem da sala agora. A sua fila continua com você, sem as faixas que as pessoas enviaram do computador.");
        const cancel = inDialog(confirmation, "room-revoke-confirmation-cancel");
        tryVerify(() => cancel.activeFocus, 1000, "the keyboard opens on Cancelar");
        compare(cancel.text, "Cancelar");
        const confirm = inDialog(confirmation, "room-revoke-confirmation-confirm");
        compare(confirm.text, "Cancelar convite");
        compare(confirm.kind, AuroraButton.DangerFilled);
        verify(confirm.enabled);
        mouseClick(cancel);
        tryVerify(() => !confirmation.visible);
        compare(fakeRoom.calls, []);
        compare(fakeRoom.role, 1);
        tryVerify(() => visibleChild("room-host-more").activeFocus, 1000, "Cancelar returns to Mais ações");

        confirmation = askToRevoke();
        mouseClick(inDialog(confirmation, "room-revoke-confirmation-confirm"));
        tryVerify(() => !confirmation.visible);
        compare(fakeRoom.calls, ["revoke"]);
        verify(visibleChild("room-start").visible);
        tryVerify(() => findChild(testCase.shell, "room-create").activeFocus, 1000, "the start card after the room ends");
        verify(!panel.blockingUiOpen);
    }

    // Plano 10, pergunta 7: Esc in the roles window gives up the name being typed; Enter still renames.
    function test_escapeGivesUpTheRoleNameBeingTyped() {
        createShell();
        openPage();
        tryVerify(() => findChild(testCase.shell, "room-copy-link").activeFocus);
        tabTo("room-roles-edit");
        keyClick(Qt.Key_Return);
        const dialog = findChild(shell, "room-roles-dialog");
        verify(dialog);
        tryCompare(dialog, "opened", true);
        let field = inDialog(dialog, "room-role-name");
        tryCompare(field, "text", "Ouvinte");
        field.forceActiveFocus(Qt.TabFocusReason);
        field.selectAll();
        for (const letter of "Plateia")
            keyClick(letter);
        compare(field.text, "Plateia");
        keyClick(Qt.Key_Escape);
        tryVerify(() => !dialog.visible);
        compare(fakeRoom.calls.filter(call => call.startsWith("rename:")), [], "Esc keeps the old name");

        const edit = visibleChild("room-roles-edit");
        edit.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(dialog, "opened", true);
        field = inDialog(dialog, "room-role-name");
        tryCompare(field, "text", "Ouvinte");
        field.forceActiveFocus(Qt.TabFocusReason);
        field.selectAll();
        for (const letter of "Plateia")
            keyClick(letter);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls.filter(call => call.startsWith("rename:")), ["rename:1:Plateia"], "Enter renames");
        keyClick(Qt.Key_Escape);
        tryVerify(() => !dialog.visible);
        compare(fakeRoom.calls.filter(call => call.startsWith("rename:")), ["rename:1:Plateia"], "Esc after Enter renames nothing more");
    }

    // Foco 1: a confirmation follows its person by fingerprint and its room; a late answer calls nothing.
    function test_confirmationsFollowTheirPersonAndRoom() {
        fakeRoom.replaceMembers([hostRow(), anaRow(), liaRow()]);
        createShell();
        const panel = openPage();

        // Lia leaves: her confirmation closes, and an answer after that does nothing.
        let confirmation = askAbout("Lia", "room-member-kick", "room-kick-confirmation");
        fakeRoom.replaceMembers([hostRow(), anaRow()]);
        tryVerify(() => !confirmation.visible, 1000, "Lia left");
        confirmation.confirmed();
        compare(fakeRoom.calls, []);

        // Ana, before Lia in the list, leaves: the confirmation is about Lia, not about a place in the list.
        fakeRoom.replaceMembers([hostRow(), anaRow(), liaRow()]);
        confirmation = askAbout("Lia", "room-member-kick", "room-kick-confirmation");
        fakeRoom.replaceMembers([hostRow(), liaRow()]);
        settleLaterCalls();
        verify(confirmation.opened, "Lia is still in the room");
        verify(confirmation.confirmEnabled);
        mouseClick(inDialog(confirmation, "room-kick-confirmation-confirm"));
        compare(fakeRoom.calls, ["kick:fp-lia"]);
        tryVerify(() => !confirmation.visible);

        // Blocking: Expulsar e bloquear turns off the moment Lia leaves.
        fakeRoom.replaceMembers([hostRow(), liaRow()]);
        confirmation = askAbout("Lia", "room-member-block", "room-block-confirmation");
        const block = inDialog(confirmation, "room-block-confirmation-confirm");
        verify(block.enabled);
        fakeRoom.replaceMembers([hostRow()]);
        compare(confirmation.confirmEnabled, false, "off at once");
        verify(!block.enabled);
        tryVerify(() => !confirmation.visible, 1000, "Lia left");
        confirmation.confirmed();
        compare(fakeRoom.calls, ["kick:fp-lia"]);

        // The room ends: each of the three closes, and a late answer calls nothing.
        const asks = [["room-kick-confirmation", "room-member-kick"], ["room-block-confirmation", "room-member-block"], ["room-close-confirmation", ""]];
        for (const [name, button] of asks) {
            fakeRoom.role = 1;
            fakeRoom.state = "open";
            fakeRoom.replaceMembers([hostRow(), liaRow()]);
            confirmation = button.length > 0 ? askAbout("Lia", button, name) : askToCloseRoom();
            fakeRoom.role = 0;
            fakeRoom.state = "idle";
            tryVerify(() => !confirmation.visible, 1000, name);
            verify(!panel.blockingUiOpen, name);
            confirmation.confirmed();
            compare(fakeRoom.calls, ["kick:fp-lia"], name);
        }

        // A confirmation answers only while it stands: once closed by any path, a late answer calls nothing, even
        // with the room as it was. The page hides (an answer during the fade-out, and after it).
        fakeRoom.role = 1;
        fakeRoom.state = "open";
        fakeRoom.replaceMembers([hostRow(), liaRow()]);
        confirmation = askAbout("Lia", "room-member-kick", "room-kick-confirmation");
        panel.close();
        confirmation.confirmed();
        tryVerify(() => !confirmation.visible, 1000, "the page hid");
        confirmation.confirmed();
        compare(fakeRoom.calls, ["kick:fp-lia"], "the page hid");

        // Lia leaves and comes back.
        openPage();
        confirmation = askAbout("Lia", "room-member-block", "room-block-confirmation");
        fakeRoom.replaceMembers([hostRow()]);
        tryVerify(() => !confirmation.visible, 1000, "Lia left");
        fakeRoom.replaceMembers([hostRow(), liaRow()]);
        verify(panel.memberPresent("fp-lia"));
        confirmation.confirmed();
        compare(fakeRoom.calls, ["kick:fp-lia"], "Lia came back");

        // The room ends and another opens: the old answer does not close the new room.
        confirmation = askToCloseRoom();
        fakeRoom.role = 0;
        fakeRoom.state = "idle";
        tryVerify(() => !confirmation.visible, 1000, "the room ended");
        fakeRoom.role = 1;
        fakeRoom.state = "open";
        confirmation.confirmed();
        compare(fakeRoom.calls, ["kick:fp-lia"], "another room");
        compare(fakeRoom.role, 1);
    }

    // Foco 2: where the keyboard goes once a confirmation has closed.
    function test_roomConfirmationsReturnFocus() {
        fakeRoom.replaceMembers([hostRow(), liaRow(), biaRow()]);
        createShell();
        const panel = openPage();

        // Cancelar and Esc go back to Lia's ⋯.
        let confirmation = askAbout("Lia", "room-member-kick", "room-kick-confirmation");
        mouseClick(inDialog(confirmation, "room-kick-confirmation-cancel"));
        tryVerify(() => !confirmation.visible);
        tryVerify(() => testCase.actionsOf("Lia").activeFocus, 1000, "Cancelar returns to Lia's ⋯");
        focusInPage(panel);
        confirmation = askAbout("Lia", "room-member-block", "room-block-confirmation");
        keyClick(Qt.Key_Escape);
        tryVerify(() => !confirmation.visible);
        tryVerify(() => testCase.actionsOf("Lia").activeFocus, 1000, "Esc returns to Lia's ⋯");
        focusInPage(panel);
        compare(fakeRoom.calls, []);
        compare(shell.currentPage, "room");

        // Confirming: the person after Lia, Bia.
        confirmation = askAbout("Lia", "room-member-kick", "room-kick-confirmation");
        mouseClick(inDialog(confirmation, "room-kick-confirmation-confirm"));
        compare(fakeRoom.calls, ["kick:fp-lia"]);
        tryVerify(() => !confirmation.visible);
        tryVerify(() => testCase.actionsOf("Bia").activeFocus, 1000, "the person after Lia");
        focusInPage(panel);

        // Nobody after Bia: the person before her, Ana. Confirmed from the keyboard.
        fakeRoom.replaceMembers([hostRow(), anaRow(), biaRow()]);
        confirmation = askAbout("Bia", "room-member-block", "room-block-confirmation");
        const block = inDialog(confirmation, "room-block-confirmation-confirm");
        block.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls, ["kick:fp-lia", "block:fp-bia"]);
        tryVerify(() => !confirmation.visible);
        tryVerify(() => testCase.actionsOf("Ana").activeFocus, 1000, "the person before Bia");
        focusInPage(panel);

        // Nobody else: Copiar link.
        confirmation = askAbout("Ana", "room-member-kick", "room-kick-confirmation");
        mouseClick(inDialog(confirmation, "room-kick-confirmation-confirm"));
        tryVerify(() => !confirmation.visible);
        tryVerify(() => testCase.findChild(testCase.shell, "room-copy-link").activeFocus, 1000, "nobody left: Copiar link");
        focusInPage(panel);

        // Closing the room: Cancelar goes back to Mais ações; Fechar sala, to Criar sala.
        confirmation = askToCloseRoom();
        mouseClick(inDialog(confirmation, "room-close-confirmation-cancel"));
        tryVerify(() => !confirmation.visible);
        tryVerify(() => testCase.findChild(testCase.shell, "room-host-more").activeFocus, 1000, "back to Mais ações");
        focusInPage(panel);
        confirmation = askToCloseRoom();
        const close = inDialog(confirmation, "room-close-confirmation-confirm");
        close.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls[fakeRoom.calls.length - 1], "close");
        tryVerify(() => !confirmation.visible);
        tryVerify(() => testCase.findChild(testCase.shell, "room-create").activeFocus, 1000, "the start card after the room closes");
        focusInPage(panel);
    }

    // The room refuses to take the person out: she stays, and the keyboard goes back to her ⋯, not to the next person.
    function test_aRefusedRemovalKeepsTheKeyboardOnThePerson() {
        fakeRoom.replaceMembers([hostRow(), liaRow(), biaRow()]);
        fakeRoom.refusesRemoval = true;
        createShell();
        const panel = openPage();
        let confirmation = askAbout("Lia", "room-member-kick", "room-kick-confirmation");
        mouseClick(inDialog(confirmation, "room-kick-confirmation-confirm"));
        compare(fakeRoom.calls, ["kick:fp-lia"]);
        tryVerify(() => !confirmation.visible);
        verify(panel.memberPresent("fp-lia"));
        tryVerify(() => testCase.actionsOf("Lia").activeFocus, 1000, "Lia is still here: her ⋯");
        verify(!testCase.actionsOf("Bia").activeFocus);
        focusInPage(panel);

        confirmation = askAbout("Lia", "room-member-block", "room-block-confirmation");
        const block = inDialog(confirmation, "room-block-confirmation-confirm");
        block.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls, ["kick:fp-lia", "block:fp-lia"]);
        tryVerify(() => !confirmation.visible);
        tryVerify(() => testCase.actionsOf("Lia").activeFocus, 1000, "Lia is still here: her ⋯");
        focusInPage(panel);
    }

    function commands() {
        return [driver.localLoadCount(), driver.localUnloadCount(), driver.localPlayCount(), driver.localPauseCount(), driver.localSeekCount()];
    }
    function keyState() {
        return [localPresenter.currentOccurrenceId, localPresenter.playbackState, localPresenter.muted, localPresenter.shuffleQueueEnabled, localPresenter.repeatQueueEnabled, localPresenter.positionMs, shell.currentPage, shell.queueOpen].join();
    }
    function openRoomPopup(tag) {
        if (tag === "privacy") {
            const create = visibleChild("room-create");
            create.forceActiveFocus(Qt.TabFocusReason);
            keyClick(Qt.Key_Return);
            const notice = findChild(shell, "room-privacy-notice");
            verify(notice, "room-privacy-notice");
            tryCompare(notice, "opened", true);
            return notice;
        }
        if (tag === "host-menu") {
            const more = visibleChild("room-host-more");
            more.forceActiveFocus(Qt.TabFocusReason);
            keyClick(Qt.Key_Return);
            const menu = findChild(shell, "room-host-menu");
            verify(menu, "room-host-menu");
            tryCompare(menu, "opened", true);
            return menu;
        }
        if (tag === "member-dialog")
            return openMemberDialog("Lia");
        if (tag === "roles-dialog")
            return openRolesDialog();
        if (tag === "close")
            return askToCloseRoom();
        return askAbout("Lia", "room-member-" + tag, "room-" + tag + "-confirmation");
    }
    function test_roomDialogsHoldEscAndShortcuts_data() {
        return [
            {
                tag: "privacy",
                neutral: "room-privacy-back"
            },
            {
                tag: "host-menu",
                neutral: "room-host-menu-roles"
            },
            {
                tag: "member-dialog",
                neutral: "room-member-dialog-close"
            },
            {
                tag: "roles-dialog",
                neutral: "room-roles-dialog-close"
            },
            {
                tag: "kick",
                neutral: "room-kick-confirmation-cancel"
            },
            {
                tag: "block",
                neutral: "room-block-confirmation-cancel"
            },
            {
                tag: "close",
                neutral: "room-close-confirmation-cancel"
            }
        ];
    }
    // Foco 3: an open popup of the page holds Esc and the window shortcuts; closing the page closes it.
    function test_roomDialogsHoldEscAndShortcuts(data) {
        if (data.tag === "privacy") {
            fakeRoom.role = 0;
            fakeRoom.state = "idle";
            fakeRoom.privacyNoticeRequired = true;
        } else {
            addLia();
        }
        createShell();
        // A playing track: the transport keys have something to act on.
        driver.enqueueLocalSelection(["C:/Música/Uma.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(localPresenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        tryCompare(localPresenter, "playbackState", PlayerPresenter.Playing);
        const panel = openPage();
        let popup = openRoomPopup(data.tag);
        compare(shell.windowContextFree, false, "the window shortcuts stand down");
        compare(shell.spaceShortcutEnabled, false, "Space stands down");
        compare(shell.inlinePageClosingAllowed, false, "Esc does not close the page");
        // A neutral control holds the keyboard: Space and letters would act on the controls that open with focus.
        const neutral = data.tag === "host-menu" ? menuItem(popup, data.neutral) : inDialog(popup, data.neutral);
        verify(neutral, data.neutral);
        neutral.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => neutral.activeFocus, 1000, data.neutral);
        const audio = commands();
        const state = keyState();
        const calls = fakeRoom.calls;
        keyClick(Qt.Key_M);
        keyClick(Qt.Key_F1);
        keyClick(Qt.Key_F2);
        keyClick(Qt.Key_L, Qt.ControlModifier);
        verify(popup.visible, "the popup is still open");
        compare(commands(), audio);
        compare(keyState(), state);
        compare(fakeRoom.calls, calls);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !popup.visible);
        compare(shell.currentPage, "room");
        verify(panel.visible, "Esc closes only the popup");
        // Positive control: with the popup gone and the keyboard out of the page, M acts in this shell.
        findChild(shell, "room").forceActiveFocus(Qt.TabFocusReason);
        tryCompare(shell, "windowContextFree", true);
        const muted = localPresenter.muted;
        keyClick(Qt.Key_M);
        tryCompare(localPresenter, "muted", !muted);
        keyClick(Qt.Key_M);
        tryCompare(localPresenter, "muted", muted);

        // Closing the page closes the popup too.
        popup = openRoomPopup(data.tag);
        panel.close();
        tryVerify(() => !popup.visible);
        verify(!panel.blockingUiOpen);
        compare(fakeRoom.calls, calls);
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
        // Nobody with the role reads as a phrase, not as "0 pessoas".
        fakeRoom.roles.setProperty(1, "holders", 0);
        tryCompare(findItem(findItem(card, "room-role-summary-2"), "room-role-summary-holders"), "text", "Ninguém com este cargo");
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
            compare(button.Accessible.description, "O anfitrião não liberou", button.objectName);
            verify(button.toolTipText.indexOf("O anfitrião não liberou") >= 0, button.objectName);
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
        compare(pause.disabledReason, "O anfitrião não liberou");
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
        compare(progress.Accessible.description, "O anfitrião controla");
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
        compare(remove.Accessible.description, "O anfitrião não liberou");
        compare(list.Accessible.description, "O anfitrião não liberou");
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
