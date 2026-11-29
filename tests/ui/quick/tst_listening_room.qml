import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0

// "Ouvir junto" (ADR-0022, S7.3) over a fake room: no network, no audio.
TestCase {
    id: testCase
    name: "ListeningRoomPage"
    when: windowShown
    readonly property PlayerPresenter localPresenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    property var shell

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
        property var calls: []
        function record(call) {
            calls = calls.concat([call]);
        }
        function openRoom(listeners, revocable) {
            record("open:" + listeners + ":" + revocable);
            if (listeners < minimumListeners || listeners > maximumListeners)
                return false;
            role = 1;
            state = "open";
            inviteLink = "https://sala.example/r#convite";
            return true;
        }
        function closeRoom() {
            record("close");
            role = 0;
            state = "idle";
        }
        function revoke() {
            record("revoke");
        }
        function copyLink() {
            record("copy");
            return true;
        }
        function approve(fingerprint) {
            record("approve:" + fingerprint);
            return true;
        }
        function reject(fingerprint) {
            record("reject:" + fingerprint);
            return true;
        }
        function join(link) {
            record("join:" + link);
            return true;
        }
        function leave() {
            record("leave");
            role = 0;
            state = "idle";
        }
        function acknowledgePrivacyNotice() {
            record("privacy");
            privacyNoticeRequired = false;
        }
        function dismissError() {
            errorText = "";
        }
        function roomAddItem(entryId) {
            record("add:" + entryId);
            return true;
        }
        function roomAddPlaylist(playlistId) {
            record("addPlaylist:" + playlistId);
            return true;
        }
        function roomUploadOwnTrack() {
            record("upload");
            uploading = true;
            return true;
        }
    }

    ListModel {
        id: fakeRecords
    }
    ListModel {
        id: fakeRecent
        ListElement {
            recordId: "2"
            title: "Recente"
            artist: "Artista"
            available: true
        }
    }
    QtObject {
        id: fakeLibrary
        property bool ready: true
        property bool busy: false
        property int count: 1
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
        property var enqueued: []
        function enqueue(id) {
            enqueued = enqueued.concat([id]);
            return true;
        }
        function playNow(id) {
            return true;
        }
        function cancelLocate() {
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
        fakeRoom.available = true;
        fakeRoom.role = 0;
        fakeRoom.state = "idle";
        fakeRoom.busy = false;
        fakeRoom.inviteLink = "";
        fakeRoom.members.clear();
        fakeRoom.pendingRequests.clear();
        fakeRoom.queue.clear();
        fakeRoom.knownPeople.clear();
        fakeRoom.maxListeners = 5;
        fakeRoom.hostNickname = "";
        fakeRoom.untilRevoked = false;
        fakeRoom.errorText = "";
        fakeRoom.privacyNoticeRequired = false;
        fakeRoom.catalog.clear();
        fakeRoom.canAddFromRoom = false;
        fakeRoom.canAddPlaylist = false;
        fakeRoom.canUploadOwnTracks = false;
        fakeRoom.uploading = false;
        fakeRoom.calls = [];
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
    function visibleChild(name) {
        const item = findChild(shell, name) || findItem(shell.contentItem, name);
        verify(item, name);
        tryVerify(() => item.visible, 1000, name);
        return item;
    }

    function test_outsideARoomItOffersCreateAndJoin() {
        createShell();
        openPage();
        compare(shell.currentPage, "room");
        compare(visibleChild("room-create").text, "Criar sala");
        compare(visibleChild("room-join-start").text, "Entrar com link");
    }

    function inside(item, ancestor) {
        for (let node = item; node; node = node.parent) {
            if (node === ancestor)
                return true;
        }
        return false;
    }

    function test_withoutAnOriginThePageSaysTheRoomIsUnavailable() {
        fakeRoom.available = false;
        createShell();
        const panel = openPage();
        const unavailable = visibleChild("room-unavailable");
        compare(unavailable.iconName, "people");
        compare(unavailable.title, "Ouvir junto não está disponível nesta versão");
        compare(unavailable.hint, "Esta versão do RC Music não inclui o servidor que conecta as salas.");
        compare(findChild(unavailable, "empty-title").text, "Ouvir junto não está disponível nesta versão");
        compare(unavailable.primaryActionText, "");
        compare(unavailable.secondaryActionText, "");
        verify(!unavailable.primaryButton.visible);
        verify(!unavailable.secondaryButton.visible);
        verify(!findChild(shell, "room-create").visible);
        verify(!findChild(shell, "room-start").visible);
        // Nothing on the page takes the keyboard: the empty state has no stop.
        verify(!inside(shell.activeFocusItem, panel.contentItem), String(shell.activeFocusItem));
    }

    function test_theHostFormOffersOneToTenListenersAndTwoDurations() {
        createShell();
        openPage();
        mouseClick(visibleChild("room-create"));
        const capacity = visibleChild("room-capacity");
        tryVerify(() => capacity.fieldFocused, 1000, "the form opens on the capacity");
        compare(capacity.label, "Quantas pessoas podem entrar");
        compare(capacity.from, 1);
        compare(capacity.to, 10);
        compare(capacity.value, 5);
        compare(capacity.displayText, "5 pessoas");
        const duration = visibleChild("room-duration");
        compare(duration.label, "Duração do convite");
        compare(duration.options.length, 2);
        compare(duration.currentIndex, 0);
        compare(visibleChild("room-duration-0").Accessible.name, "Até você fechar o RC Music");
        compare(visibleChild("room-duration-1").Accessible.name, "Até você cancelar o convite");
        mouseClick(visibleChild("room-open"));
        compare(fakeRoom.calls, ["open:5:false"]);
        tryVerify(() => visibleChild("room-invite-link").text === "https://sala.example/r#convite");

        // Back outside the room, the steps go down to one person.
        fakeRoom.closeRoom();
        mouseClick(visibleChild("room-create"));
        const again = visibleChild("room-capacity");
        tryVerify(() => again.fieldFocused);
        compare(again.value, 5);
        for (let step = 0; step < 4; ++step)
            keyClick(Qt.Key_Down);
        compare(again.value, 1);
        compare(again.displayText, "1 pessoa");
    }

    function test_theChosenCapacityAndDurationReachTheRoom() {
        createShell();
        openPage();
        mouseClick(visibleChild("room-create"));
        const capacity = visibleChild("room-capacity");
        tryVerify(() => capacity.fieldFocused);
        for (let step = 0; step < 6; ++step)
            keyClick(Qt.Key_Up);
        compare(capacity.value, 10);
        compare(capacity.displayText, "10 pessoas");
        keyClick(Qt.Key_Tab);
        const first = visibleChild("room-duration-0");
        tryVerify(() => first.activeFocus, 1000, "the duration follows the capacity");
        keyClick(Qt.Key_Right);
        compare(visibleChild("room-duration").currentIndex, 1);
        mouseClick(visibleChild("room-open"));
        compare(fakeRoom.calls, ["open:10:true"]);
    }

    function test_noRoomShowsTheStartCardAndOneFormBesideIt() {
        createShell();
        const panel = openPage();
        verify(!panel.compact);
        const start = visibleChild("room-start");
        const circle = findChild(start, "empty-icon-circle");
        verify(circle && circle.visible);
        compare(circle.diameter, 64);
        compare(circle.width, 64);
        compare(circle.iconName, "people");
        const title = visibleChild("room-idle-title");
        compare(title.text, "Ouça junto, ao mesmo tempo");
        compare(title.font.family, shell.uiContract.headingFontFamily);
        compare(visibleChild("room-idle-hint").text, "Crie uma sala e mande o convite, ou cole o link que alguém mandou para você.");
        const create = visibleChild("room-create");
        compare(create.kind, AuroraButton.Primary);
        compare(create.iconName, "people");
        compare(create.text, "Criar sala");
        const joinStart = visibleChild("room-join-start");
        compare(joinStart.kind, AuroraButton.Tonal);
        compare(joinStart.iconName, "link");
        compare(joinStart.text, "Entrar com link");
        tryVerify(() => create.activeFocus, 1000, "the page opens on Criar sala");
        verify(!findChild(shell, "room-host-form").visible);
        verify(!findChild(shell, "room-join-form").visible);

        // "Criar sala": the form beside the start card, the focus on the capacity.
        keyClick(Qt.Key_Return);
        const hostForm = visibleChild("room-host-form");
        const capacity = visibleChild("room-capacity");
        tryVerify(() => capacity.fieldFocused, 1000, "the form opens on the capacity");
        tryVerify(() => hostForm.mapToItem(testCase.shell.contentItem, 0, 0).x > start.mapToItem(testCase.shell.contentItem, 0, 0).x, 1000, "the form sits beside the start card");
        tryCompare(hostForm, "width", 400);
        compare(findChild(hostForm, "room-host-form-title").text, "Criar sala");
        verify(!findChild(shell, "room-join-form").visible);
        mouseClick(visibleChild("room-back"));
        tryVerify(() => !hostForm.visible);
        tryVerify(() => create.activeFocus, 1000, "Voltar returns to Criar sala");

        // "Entrar com link": the other form, the focus on the link.
        mouseClick(joinStart);
        const joinForm = visibleChild("room-join-form");
        const field = visibleChild("room-link-field");
        tryVerify(() => field.activeFocus, 1000, "the form opens on the link");
        compare(field.Accessible.name, "Link de convite");
        compare(field.placeholderText, "Cole aqui o link que você recebeu");
        tryVerify(() => joinForm.mapToItem(testCase.shell.contentItem, 0, 0).x > start.mapToItem(testCase.shell.contentItem, 0, 0).x, 1000, "the join form sits beside the start card");
        compare(findChild(joinForm, "room-join-form-title").text, "Entrar com link");
        const join = visibleChild("room-join");
        verify(!join.enabled, "nothing to join without a link");
        field.text = "https://sala.example/r#abc";
        verify(join.enabled);
        field.text = "";
        verify(!hostForm.visible);
        mouseClick(visibleChild("room-join-back"));
        tryVerify(() => !joinForm.visible);
        tryVerify(() => joinStart.activeFocus, 1000, "Voltar returns to Entrar com link");
    }

    // A narrow window has one column: the form goes under the start card, as wide as it, and the duration wraps.
    function test_aNarrowWindowPutsTheFormUnderTheStartCard() {
        createShell();
        shell.width = 720;
        shell.height = 520;
        const panel = openPage();
        tryVerify(() => panel.compact);
        verify(!findChild(panel, "page-eyebrow").visible, "a narrow page shows only the title");
        const start = visibleChild("room-start");
        mouseClick(visibleChild("room-create"));
        const hostForm = visibleChild("room-host-form");
        tryVerify(() => hostForm.mapToItem(testCase.shell.contentItem, 0, 0).y >= start.mapToItem(testCase.shell.contentItem, 0, 0).y + start.height, 1000, "the form sits under the start card");
        tryCompare(hostForm, "width", start.width);
        compare(hostForm.mapToItem(shell.contentItem, 0, 0).x, start.mapToItem(shell.contentItem, 0, 0).x);
        const duration = visibleChild("room-duration");
        verify(duration.width <= hostForm.width - 40, String(duration.width));
        tryCompare(duration, "maximumWidth", hostForm.width - 40);
    }

    // True when the item is whole inside the part of the page the viewport shows.
    function shownInPage(panel, item) {
        const viewport = findChild(panel, "page-viewport");
        const top = item.mapToItem(viewport, 0, 0).y;
        return item.visible && top >= 0 && top + item.height <= viewport.height;
    }

    // The minimum window scrolls the page: the form the start card opens comes into view with the keyboard on it,
    // its main action follows the Tab, and the start card is still there above it.
    function test_theMinimumWindowScrollsToTheChosenForm() {
        createShell();
        shell.width = 720;
        shell.height = 520;
        const panel = openPage();
        tryVerify(() => panel.compact);
        const create = visibleChild("room-create");
        tryVerify(() => create.activeFocus);
        tryVerify(() => testCase.shownInPage(panel, create), 1000, "Criar sala is in view");

        mouseClick(create);
        const capacity = visibleChild("room-capacity");
        tryVerify(() => capacity.fieldFocused);
        tryVerify(() => testCase.shownInPage(panel, capacity), 1000, "the focused capacity is in view");
        keyClick(Qt.Key_Tab);
        keyClick(Qt.Key_Tab);
        const open = visibleChild("room-open");
        tryVerify(() => open.activeFocus);
        tryVerify(() => testCase.shownInPage(panel, open), 1000, "Abrir sala is in view");
        // Back up the Tab order, the start card comes into view again.
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        const joinStart = visibleChild("room-join-start");
        tryVerify(() => joinStart.activeFocus);
        tryVerify(() => testCase.shownInPage(panel, joinStart), 1000, "the start card is still reachable");

        mouseClick(joinStart);
        const field = visibleChild("room-link-field");
        tryVerify(() => field.activeFocus);
        tryVerify(() => testCase.shownInPage(panel, field), 1000, "the focused link field is in view");
        field.text = "https://sala.example/r#abc";
        keyClick(Qt.Key_Tab);
        const join = visibleChild("room-join");
        tryVerify(() => join.activeFocus);
        tryVerify(() => testCase.shownInPage(panel, join), 1000, "Entrar is in view");
        keyClick(Qt.Key_Tab);
        tryVerify(() => findChild(testCase.shell, "room-join-back").activeFocus);
        keyClick(Qt.Key_Return);
        tryVerify(() => joinStart.activeFocus);
        tryVerify(() => testCase.shownInPage(panel, joinStart), 1000, "Voltar brings the start card back into view");
    }

    // Each field has a visible label above it with its accessible name; the label stays out of the accessibility tree.
    function test_eachRoomFieldHasAVisibleLabelAboveIt() {
        createShell();
        const panel = openPage();
        const fields = [
            {
                start: "room-create",
                back: "room-back",
                field: "room-capacity",
                text: "Quantas pessoas podem entrar"
            },
            {
                start: "room-create",
                back: "room-back",
                field: "room-duration",
                text: "Duração do convite"
            },
            {
                start: "room-join-start",
                back: "room-join-back",
                field: "room-link-field",
                text: "Link de convite"
            }
        ];
        for (const data of fields) {
            mouseClick(visibleChild(data.start));
            const field = visibleChild(data.field);
            const label = findChild(panel, data.field + "-label");
            verify(label !== null, data.field);
            tryVerify(() => label.visible, 1000, data.field);
            compare(label.text, data.text);
            verify(label.Accessible.ignored, data.field);
            waitForPolish(panel.Window.window);
            const labelBottom = label.mapToItem(panel, 0, label.height).y;
            verify(labelBottom <= field.mapToItem(panel, 0, 0).y, data.field + " label above");
            mouseClick(visibleChild(data.back));
        }
    }

    function test_openRoomDialogsBlockPageClosing() {
        fakeRoom.privacyNoticeRequired = true;
        createShell();
        const panel = openPage();
        verify(shell.inlinePageClosingAllowed);
        verify(!panel.blockingUiOpen);
        mouseClick(visibleChild("room-create"));
        const notice = findChild(shell, "room-privacy-notice");
        verify(notice);
        tryCompare(notice, "opened", true);
        verify(panel.blockingUiOpen);
        verify(!shell.inlinePageClosingAllowed);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !notice.visible);
        compare(shell.currentPage, "room");
        verify(panel.visible);
        verify(!panel.blockingUiOpen);
        verify(shell.inlinePageClosingAllowed);
    }

    function test_joiningSendsThePastedLink() {
        createShell();
        openPage();
        mouseClick(visibleChild("room-join-start"));
        const field = visibleChild("room-link-field");
        tryVerify(() => field.activeFocus);
        field.text = "https://sala.example/r#abc";
        mouseClick(visibleChild("room-join"));
        compare(fakeRoom.calls, ["join:https://sala.example/r#abc"]);
    }

    function joinAsGuest() {
        fakeRoom.role = 2;
        fakeRoom.state = "joined";
        fakeRoom.hostNickname = "Joao";
        fakeRoom.members.append({
            fingerprint: "fp-host",
            nickname: "Joao",
            avatarSource: "qrc:/rc_music/avatars/avatar-04.svg",
            isHost: true,
            isSelf: false,
            hasSyncDrift: false,
            syncDriftMs: 0
        });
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
            addedBy: "Bia",
            avatarSource: "qrc:/rc_music/avatars/avatar-02.svg",
            available: false,
            current: false
        });
    }

    // Aurora has no sidebar queue item: a guest opens the room queue with Ctrl+L even without a local queue.
    function test_aGuestOpensTheRoomQueueWithCtrlL() {
        joinAsGuest();
        createShell();
        verify(!localPresenter.queueLoaded);
        findChild(shell, "now").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_L, Qt.ControlModifier);
        tryVerify(() => findChild(shell, "queue-panel").visible);
        compare(visibleChild("room-queue-list").count, 2);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !findChild(shell, "queue-panel").visible);
    }

    function test_guestSeesTheRoomListInsteadOfTheEmptyState() {
        joinAsGuest();
        createShell();
        verify(!localPresenter.queueLoaded);
        shell.setQueueOpen(true);
        const panel = findChild(shell, "queue-panel");
        tryVerify(() => panel.visible);
        verify(visibleChild("room-queue-list"));
        verify(!findChild(panel, "queue-empty") || !findChild(panel, "queue-empty").visible);
    }

    // S8.2: the guest's queue shows the room's items, "Carregando…" until a file arrives, and who added each.
    function test_aGuestQueueShowsLoadingItemsWithTheirAuthor() {
        joinAsGuest();
        createShell();
        shell.setQueueOpen(true);
        const panel = findChild(shell, "queue-panel");
        tryVerify(() => panel.visible);
        const list = visibleChild("room-queue-list");
        compare(list.count, 2);
        tryVerify(() => findItem(list, "room-queue-row-8") !== null);
        const loadingRow = findItem(list, "room-queue-row-8");
        const loading = findItem(loadingRow, "room-queue-loading");
        verify(loading.visible);
        compare(loading.text, "Carregando…");
        const avatar = findItem(loadingRow, "room-queue-avatar");
        verify(avatar.visible);
        compare(String(avatar.source), "qrc:/rc_music/avatars/avatar-02.svg");
        compare(findItem(loadingRow, "room-queue-title").text, "Segunda");
        verify(loadingRow.Accessible.description.indexOf("Carregando…") >= 0);
        verify(loadingRow.Accessible.description.indexOf("Bia") >= 0);
        const readyRow = findItem(list, "room-queue-row-7");
        verify(!findItem(readyRow, "room-queue-loading").visible);
        compare(String(findItem(readyRow, "room-queue-avatar").source), "qrc:/rc_music/avatars/avatar-04.svg");

        fakeRoom.queue.setProperty(1, "available", true);
        tryVerify(() => !findItem(findItem(list, "room-queue-row-8"), "room-queue-loading").visible);
    }

    // S8.2: on a guest, shuffle and repeat belong to the host.
    function test_aGuestCannotChangeShuffleOrRepeat() {
        createShell();
        driver.enqueueLocalSelection(["C:/Music/A.mp3", "C:/Music/B.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryVerify(() => localPresenter.queueLoaded);
        joinAsGuest();
        shell.setQueueOpen(true);
        tryVerify(() => findChild(testCase.shell, "queue-panel").visible);
        for (const name of ["player-shuffle", "player-repeat"]) {
            const button = findChild(shell, name);
            verify(button, name);
            verify(!button.enabled, name);
            compare(button.disabledReason, "O host controla", name);
            verify(button.toolTipText.indexOf("O host controla") >= 0, name);
            compare(button.Accessible.description, "O host controla", name);
        }
        const shuffled = localPresenter.shuffleQueueEnabled;
        const repeated = localPresenter.repeatQueueEnabled;
        keyClick(Qt.Key_F1);
        keyClick(Qt.Key_F2);
        compare(localPresenter.shuffleQueueEnabled, shuffled);
        compare(localPresenter.repeatQueueEnabled, repeated);

        // Back outside the room, they work again.
        fakeRoom.role = 0;
        fakeRoom.state = "idle";
        tryVerify(() => findChild(shell, "player-shuffle").enabled);
        verify(findChild(shell, "player-repeat").enabled);
        compare(findChild(shell, "player-shuffle").disabledReason, "");
        compare(findChild(shell, "player-repeat").disabledReason, "");
    }

    function test_f1F2DoNothingForAGuest() {
        joinAsGuest();
        createShell();
        const shuffled = localPresenter.shuffleQueueEnabled;
        const repeated = localPresenter.repeatQueueEnabled;
        keyClick(Qt.Key_F1);
        keyClick(Qt.Key_F2);
        compare(localPresenter.shuffleQueueEnabled, shuffled);
        compare(localPresenter.repeatQueueEnabled, repeated);
    }

    // The cards of the home shelf have a menu outside a room; a guest's player belongs to the room, so they have none.
    function test_aGuestsHomeQueueCardsHaveNoMenu() {
        createShell();
        driver.enqueueLocalSelection(["C:/Música/Primeira.mp3", "C:/Música/Segunda.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(localPresenter, "playbackState", PlayerPresenter.Loading);
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 2);
        tryVerify(() => list.itemAtIndex(1) !== null);
        const card = list.itemAtIndex(1);
        const menu = findChild(shell, "home-queue-row-menu");
        verify(menu);
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        verify(findChild(card, "shelf-card-more").visible, "outside a room the card offers its menu");
        keyClick(Qt.Key_Menu);
        tryCompare(menu, "opened", true);
        menu.close();
        tryVerify(() => !menu.visible);

        joinAsGuest();
        tryCompare(shell, "roomGuest", true);
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        verify(!findChild(card, "shelf-card-more").visible, "a guest's card has no more button");
        keyClick(Qt.Key_Menu);
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        verify(!menu.visible, "the Menu key opens nothing for a guest");
        mouseClick(card, 75, 75, Qt.RightButton);
        verify(!menu.visible, "a right click opens nothing for a guest");
    }

    // A menu open on the home goes away when the room makes the player a guest's: it no longer has a say.
    function test_aGuestJoiningClosesAnOpenHomeQueueMenu() {
        createShell();
        driver.enqueueLocalSelection(["C:/Música/Primeira.mp3", "C:/Música/Segunda.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(localPresenter, "playbackState", PlayerPresenter.Loading);
        const list = findChild(shell, "home-queue-list");
        tryCompare(list, "count", 2);
        tryVerify(() => list.itemAtIndex(1) !== null);
        const card = list.itemAtIndex(1);
        const menu = findChild(shell, "home-queue-row-menu");
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        keyClick(Qt.Key_Menu);
        tryCompare(menu, "opened", true);
        joinAsGuest();
        tryCompare(shell, "roomGuest", true);
        tryVerify(() => !menu.visible, 5000, "the menu closes for a guest");
    }

    function test_aGuestJoiningClosesAnOpenHomeLibraryMenu() {
        createShell();
        shell.library = fakeLibrary;
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 1);
        tryVerify(() => list.itemAtIndex(0) !== null);
        const card = list.itemAtIndex(0);
        const menu = findChild(shell, "home-library-track-menu");
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        keyClick(Qt.Key_Menu);
        tryCompare(menu, "opened", true);
        joinAsGuest();
        tryCompare(shell, "roomGuest", true);
        tryVerify(() => !menu.visible, 5000, "the menu closes for a guest");
    }

    // The library cards of the home follow the queue cards: a menu and a plus outside a room, neither for a guest.
    function test_aGuestsHomeLibraryCardsHaveNoMenuAndNoEnqueue() {
        createShell();
        shell.library = fakeLibrary;
        const list = findChild(shell, "home-library-list");
        tryCompare(list, "count", 1);
        tryVerify(() => list.itemAtIndex(0) !== null);
        const card = list.itemAtIndex(0);
        const menu = findChild(shell, "home-library-track-menu");
        verify(menu);
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        verify(findChild(card, "shelf-card-more").visible, "outside a room the card offers its menu");
        verify(findChild(card, "shelf-card-enqueue").visible, "outside a room the card offers the plus");
        keyClick(Qt.Key_Menu);
        tryCompare(menu, "opened", true);
        menu.close();
        tryVerify(() => !menu.visible);

        joinAsGuest();
        tryCompare(shell, "roomGuest", true);
        card.forceActiveFocus(Qt.TabFocusReason);
        tryCompare(card, "activeFocus", true);
        verify(!findChild(card, "shelf-card-more").visible, "a guest's card has no more button");
        verify(!findChild(card, "shelf-card-enqueue").visible, "a guest's card has no plus");
        keyClick(Qt.Key_Menu);
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        verify(!menu.visible, "the Menu key opens nothing for a guest");
        mouseClick(card, 75, 75, Qt.RightButton);
        verify(!menu.visible, "a right click opens nothing for a guest");
        compare(fakeLibrary.enqueued, []);
    }

    // S9.1: a guest's player belongs to the room; its own queue waits until it leaves.
    function test_aGuestCannotOpenOrAddLocalFiles() {
        joinAsGuest();
        createShell();
        shell.setQueueOpen(true);
        tryVerify(() => findChild(testCase.shell, "queue-panel").visible);
        const add = findChild(shell, "queue-add");
        verify(add);
        verify(!add.enabled);
        const reason = "Durante a sala você ouve a fila do anfitrião. A sua fila volta quando você sair.";
        compare(add.Accessible.description, reason);
        verify(add.toolTip.text.indexOf(reason) >= 0);
        keySequence("Ctrl+O");
        verify(!shell.audioSelectionPending);
        verify(!localPresenter.selectingAudioFiles);

        fakeRoom.role = 0;
        fakeRoom.state = "idle";
        verify(findChild(shell, "queue-add").enabled);
        compare(findChild(shell, "queue-add").Accessible.description, "");
    }

    function openAsHost() {
        fakeRoom.role = 1;
        fakeRoom.state = "open";
        fakeRoom.inviteLink = "https://sala.example/r#convite";
    }
    function addKnown(fingerprint, nickname, roleName, present, blocked) {
        fakeRoom.knownPeople.append({
            fingerprint: fingerprint,
            nickname: nickname,
            avatarSource: "qrc:/rc_music/avatars/avatar-01.svg",
            roleId: 1,
            roleName: roleName,
            blocked: blocked,
            present: present
        });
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
    function menuItem(menu, name) {
        for (let index = 0; index < menu.count; ++index) {
            const entry = menu.itemAt(index);
            if (entry && entry.objectName === name)
                return entry;
        }
        return null;
    }

    function test_aPendingRequestOffersAcceptAndRejectByKeyboard() {
        openAsHost();
        fakeRoom.pendingRequests.append({
            fingerprint: "fp-ana",
            nickname: "Ana",
            avatarSource: "qrc:/rc_music/avatars/avatar-02.svg",
            isHost: false,
            isSelf: false
        });
        createShell();
        openPage();
        const requests = visibleChild("room-requests");
        compare(findChild(requests, "room-requests-title").text, "Pedidos para entrar");
        verify(Qt.colorEqual(requests.color, shell.uiContract.selectionColor), String(requests.color));
        compare(visibleChild("room-request-name").text, "Ana quer entrar");
        const accept = visibleChild("room-approve");
        const refuse = visibleChild("room-reject");
        compare(accept.text, "Aceitar");
        compare(accept.kind, AuroraButton.Primary);
        compare(accept.iconName, "check");
        compare(accept.Accessible.name, "Aceitar Ana");
        compare(refuse.text, "Recusar");
        compare(refuse.kind, AuroraButton.Quiet);
        compare(refuse.Accessible.name, "Recusar Ana");
        verify(accept.activeFocusOnTab);
        verify(refuse.activeFocusOnTab);
        // Recusar comes before Aceitar, on screen and in the Tab order.
        verify(refuse.mapToItem(requests, 0, 0).x < accept.mapToItem(requests, 0, 0).x);
        // The page first focuses its main action, the invite link; then the header menu, then the request.
        tryVerify(() => findChild(testCase.shell, "room-copy-link").activeFocus);
        keyClick(Qt.Key_Tab);
        tryVerify(() => findChild(testCase.shell, "room-host-more").activeFocus, 1000, "Mais ações follows Copiar link");
        keyClick(Qt.Key_Tab);
        tryVerify(() => refuse.activeFocus, 1000, "Recusar follows Mais ações");
        keyClick(Qt.Key_Tab);
        tryVerify(() => accept.activeFocus, 1000, "Aceitar follows Recusar");
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls, ["approve:fp-ana"]);
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        tryVerify(() => refuse.activeFocus);
        keyClick(Qt.Key_Space);
        compare(fakeRoom.calls, ["approve:fp-ana", "reject:fp-ana"]);
    }

    function test_theHostHeaderCopiesAndOffersMoreActions() {
        openAsHost();
        fakeRoom.untilRevoked = true;
        createShell();
        const panel = openPage();
        const copy = visibleChild("room-copy-link");
        compare(copy.kind, AuroraButton.Primary);
        compare(copy.iconName, "copy");
        compare(copy.text, "Copiar link");
        verify(inside(copy, findChild(panel, "page-header")), "Copiar link sits in the page header");
        compare(findChild(shell, "room-close"), null);
        const copied = findChild(shell, "room-link-copied");
        verify(copied);
        verify(!copied.visible);
        tryVerify(() => copy.activeFocus, 1000, "the page opens on Copiar link");
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls, ["copy"]);
        tryVerify(() => copied.visible);
        compare(copied.text, "Link copiado.");
        compare(copied.tone, AuroraFeedback.Success);

        const more = visibleChild("room-host-more");
        compare(more.iconName, "more");
        compare(more.text, "Mais ações");
        compare(more.drawnSize, 40);
        verify(inside(more, findChild(panel, "page-header")), "Mais ações sits in the page header");
        const menu = findChild(shell, "room-host-menu");
        verify(menu);
        verify(!menu.visible);
        keyClick(Qt.Key_Tab);
        tryVerify(() => more.activeFocus);
        keyClick(Qt.Key_Return);
        tryCompare(menu, "opened", true);
        const revoke = menuItem(menu, "room-host-menu-revoke");
        const roles = menuItem(menu, "room-host-menu-roles");
        const separator = menuItem(menu, "room-host-menu-separator");
        const close = menuItem(menu, "room-host-menu-close");
        verify(revoke && roles && separator && close);
        compare(menu.count, 4);
        verify(menu.itemAt(0) === revoke && menu.itemAt(1) === roles && menu.itemAt(2) === separator && menu.itemAt(3) === close, "Cancelar convite, Editar cargos…, a separator, then Fechar sala");
        tryVerify(() => revoke.activeFocus, 1000, "the keyboard starts on the first item");
        compare(revoke.text, "Cancelar convite");
        compare(revoke.iconName, "prohibit");
        verify(!revoke.danger);
        compare(roles.text, "Editar cargos…");
        compare(roles.iconName, "pencil");
        verify(!roles.danger);
        verify(separator.visible);
        compare(close.text, "Fechar sala…");
        compare(close.iconName, "close");
        verify(close.danger, "closing the room is the dangerous item");
        // The open menu holds Esc: the page stays.
        verify(panel.blockingUiOpen);
        compare(shell.inlinePageClosingAllowed, false);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !menu.visible);
        tryVerify(() => more.activeFocus, 1000, "Esc returns to Mais ações");
        compare(shell.currentPage, "room");
        verify(panel.visible);
        verify(shell.inlinePageClosingAllowed);
        compare(fakeRoom.calls, ["copy"]);

        // Without a revocable invite the keyboard starts on Editar cargos…; the separator stays before Fechar sala.
        fakeRoom.untilRevoked = false;
        keyClick(Qt.Key_Space);
        tryCompare(menu, "opened", true);
        verify(!revoke.visible);
        verify(separator.visible);
        tryVerify(() => roles.activeFocus, 1000, "Space opens it from the keyboard too");
        // The room ending closes the menu.
        fakeRoom.role = 0;
        fakeRoom.state = "idle";
        tryVerify(() => !menu.visible);

        // Fechar sala… asks first; confirming closes the room, and the start card takes the keyboard.
        openAsHost();
        tryVerify(() => copy.activeFocus);
        mouseClick(more);
        tryCompare(menu, "opened", true);
        mouseClick(close);
        compare(fakeRoom.calls, ["copy"]);
        tryVerify(() => !menu.visible);
        const confirmation = findChild(shell, "room-close-confirmation");
        verify(confirmation, "room-close-confirmation");
        tryCompare(confirmation, "opened", true);
        mouseClick(findItem(confirmation.contentItem, "room-close-confirmation-confirm"));
        compare(fakeRoom.calls, ["copy", "close"]);
        tryVerify(() => !confirmation.visible);
        tryVerify(() => findChild(testCase.shell, "room-create").activeFocus, 1000, "the start card after the room closes");
    }

    function test_theInviteCardShowsTheLinkLimitAndDuration() {
        openAsHost();
        fakeRoom.maxListeners = 4;
        fakeRoom.untilRevoked = true;
        createShell();
        openPage();
        const invite = visibleChild("room-invite");
        compare(findChild(invite, "room-invite-title").text, "Convite");
        const link = visibleChild("room-invite-link");
        verify(inside(link, invite));
        verify(link.readOnly, "the link is read, not typed");
        compare(link.text, "https://sala.example/r#convite");
        compare(link.Accessible.name, "Link de convite");
        const copy = visibleChild("room-invite-copy");
        compare(copy.iconName, "copy");
        compare(copy.text, "Copiar link");
        const copied = findChild(shell, "room-link-copied");
        verify(!copied.visible);
        mouseClick(copy);
        compare(fakeRoom.calls, ["copy"]);
        tryVerify(() => copied.visible);
        compare(copied.text, "Link copiado.");
        compare(copied.tone, AuroraFeedback.Success);
        verify(inside(copied, invite));

        const capacity = visibleChild("room-invite-capacity");
        compare(capacity.text, "Até 4 pessoas além de você");
        compare(capacity.font.pixelSize, shell.uiContract.typeCaption);
        fakeRoom.maxListeners = 1;
        compare(capacity.text, "Até 1 pessoa além de você");
        const duration = visibleChild("room-invite-duration");
        compare(duration.text, "Até você cancelar o convite");
        compare(duration.font.pixelSize, shell.uiContract.typeCaption);

        const revoke = visibleChild("room-revoke");
        compare(revoke.kind, AuroraButton.Quiet);
        compare(revoke.iconName, "prohibit");
        compare(revoke.text, "Cancelar convite");
        verify(inside(revoke, invite));
        mouseClick(revoke);
        compare(fakeRoom.calls, ["copy", "revoke"]);

        // An invite that lasts until the app closes cannot be cancelled.
        fakeRoom.untilRevoked = false;
        tryVerify(() => !revoke.visible);
        compare(duration.text, "Até você fechar o RC Music");
    }

    function memberRows() {
        const members = visibleChild("room-members");
        return findAll(members, "room-member-row", []).filter(row => row.visible);
    }
    // Every text drawn inside the item.
    function texts(item, found) {
        if (typeof item.text === "string")
            found.push(item.text);
        const items = item.children || [];
        for (let index = 0; index < items.length; ++index)
            texts(items[index], found);
        return found;
    }

    function test_membersShowAvatarNameAndChips() {
        openAsHost();
        addMember("Joao", true, true);
        addMember("Lia", false, false);
        addMember("Ana", false, false);
        addKnown("fp-Lia", "Lia", "DJ", true, false);
        createShell();
        openPage();
        const members = visibleChild("room-members");
        compare(findChild(members, "room-members-title").text, "Na sala");
        tryVerify(() => testCase.memberRows().length === 3);
        const rows = memberRows();
        for (const row of rows) {
            verify(row.height >= 56, String(row.height));
            const avatar = findItem(row, "room-member-avatar");
            verify(avatar && avatar.visible);
            compare(avatar.size, 36);
            compare(String(avatar.source), "qrc:/rc_music/avatars/avatar-03.svg");
            const name = findItem(row, "room-member-name");
            compare(name.font.weight, Font.DemiBold);
            compare(name.elide, Text.ElideRight);
            compare(name.maximumLineCount, 1);
        }
        const host = rows[0];
        const lia = rows[1];
        const ana = rows[2];
        compare(findItem(host, "room-member-name").text, "Joao");
        const hostChip = findItem(host, "room-member-host");
        verify(hostChip.visible);
        compare(hostChip.text, "anfitrião");
        compare(hostChip.tone, AuroraChip.Accent);
        const selfChip = findItem(host, "room-member-self");
        verify(selfChip.visible);
        compare(selfChip.text, "você");
        compare(selfChip.tone, AuroraChip.Neutral);
        verify(!findItem(host, "room-member-role-chip").visible);
        verify(!findItem(host, "room-member-actions").visible, "no menu for the host");
        compare(host.Accessible.name, "Joao · anfitrião · você");

        compare(findItem(lia, "room-member-name").text, "Lia");
        const role = findItem(lia, "room-member-role-chip");
        verify(role.visible);
        compare(role.text, "DJ");
        compare(role.tone, AuroraChip.Neutral);
        verify(!findItem(lia, "room-member-host").visible);
        verify(!findItem(lia, "room-member-self").visible);
        compare(lia.Accessible.name, "Lia · DJ");
        const actions = findItem(lia, "room-member-actions");
        verify(actions.visible);
        compare(actions.iconName, "more");
        verify(actions.tonal);
        compare(actions.drawnSize, 32);
        compare(actions.Accessible.name, "Cargo e permissões de Lia");

        compare(findItem(ana, "room-member-name").text, "Ana");
        verify(!findItem(ana, "room-member-role-chip").visible, "Ana has no known role");
        verify(findItem(ana, "room-member-actions").visible);
        compare(ana.Accessible.name, "Ana");

        // A new role in the known list changes the chip.
        fakeRoom.knownPeople.setProperty(0, "roleName", "Ouvinte");
        tryCompare(role, "text", "Ouvinte");
        compare(lia.Accessible.name, "Lia · Ouvinte");
        // No text of the card, nor the name of a row or of its button, shows a fingerprint.
        const shown = texts(members, []);
        for (const row of rows)
            shown.push(row.Accessible.name, findItem(row, "room-member-actions").Accessible.name);
        verify(shown.length > 6);
        verify(shown.every(text => text.indexOf("fp-") < 0), shown.join(" | "));
    }

    function test_thePrivacyNoticeAppearsOnceOnFirstUse() {
        fakeRoom.privacyNoticeRequired = true;
        createShell();
        openPage();
        const create = visibleChild("room-create");
        const joinStart = visibleChild("room-join-start");
        const notice = findChild(shell, "room-privacy-notice");
        verify(notice);
        verify(!notice.visible);

        // Esc closes the notice and gives the keyboard back to the button that opened it.
        mouseClick(create);
        tryCompare(notice, "opened", true);
        compare(notice.title, "Antes da primeira sala");
        const text = findChild(notice, "room-privacy-text");
        verify(text && text.visible);
        verify(text.text.indexOf("endereço IP") >= 0, text.text);
        verify(text.text.indexOf("quem está na mesma sala") >= 0, text.text);
        compare(text.wrapMode, Text.Wrap);
        const understood = findChild(notice, "room-privacy-accept");
        compare(understood.text, "Entendi");
        compare(understood.kind, AuroraButton.Primary);
        const back = findChild(notice, "room-privacy-back");
        compare(back.text, "Voltar");
        compare(back.kind, AuroraButton.Quiet);
        verify(back.activeFocusOnTab);
        tryVerify(() => understood.activeFocus, 1000, "the notice opens on Entendi");
        verify(!findChild(shell, "room-capacity").visible);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !notice.visible);
        tryVerify(() => create.activeFocus, 1000, "Esc returns to Criar sala");
        compare(fakeRoom.calls, []);
        verify(!findChild(shell, "room-host-form").visible);

        // Voltar does the same from the other button.
        mouseClick(joinStart);
        tryCompare(notice, "opened", true);
        mouseClick(back);
        tryVerify(() => !notice.visible);
        tryVerify(() => joinStart.activeFocus, 1000, "Voltar returns to Entrar com link");
        compare(fakeRoom.calls, []);
        verify(!findChild(shell, "room-join-form").visible);

        // Enter accepts: the notice closes and the asked form takes the keyboard.
        mouseClick(create);
        tryCompare(notice, "opened", true);
        tryVerify(() => understood.activeFocus);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls, ["privacy"]);
        tryVerify(() => !notice.visible);
        const capacity = visibleChild("room-capacity");
        tryVerify(() => capacity.fieldFocused, 1000, "accepting opens the form on the capacity");

        // The second time the form opens at once.
        mouseClick(visibleChild("room-back"));
        mouseClick(joinStart);
        const field = visibleChild("room-link-field");
        tryVerify(() => field.activeFocus);
        verify(!notice.visible);
        compare(fakeRoom.calls, ["privacy"]);
    }

    function test_theTransportBadgeAppearsOnlyDuringARoom() {
        createShell();
        const badge = findChild(shell, "player-room-badge");
        verify(badge);
        verify(!badge.visible);
        fakeRoom.role = 2;
        fakeRoom.state = "joined";
        fakeRoom.hostNickname = "Bia";
        fakeRoom.members.append({
            fingerprint: "fp-bia",
            nickname: "Bia",
            avatarSource: "qrc:/rc_music/avatars/avatar-03.svg",
            isHost: true,
            isSelf: false,
            hasSyncDrift: false,
            syncDriftMs: 0
        });
        fakeRoom.members.append({
            fingerprint: "fp-eu",
            nickname: "Eu",
            avatarSource: "qrc:/rc_music/avatars/avatar-04.svg",
            isHost: false,
            isSelf: true,
            hasSyncDrift: false,
            syncDriftMs: 0
        });
        tryVerify(() => badge.visible);
        compare(badge.text, "Na sala de Bia · 2 pessoas");
        openPage();
        compare(visibleChild("room-leave").text, "Sair da sala");
        fakeRoom.role = 0;
        fakeRoom.state = "idle";
        tryVerify(() => !badge.visible);
    }

    function addMember(nickname, isHost, isSelf) {
        fakeRoom.members.append({
            fingerprint: "fp-" + nickname,
            nickname: nickname,
            avatarSource: "qrc:/rc_music/avatars/avatar-03.svg",
            isHost: isHost,
            isSelf: isSelf,
            hasSyncDrift: false,
            syncDriftMs: 0
        });
    }

    // A nickname is text, never a template; one person is "pessoa"; a guest still entering has no count.
    function test_theTransportBadgeTextIsSafeCountedAndKnowsAGuestStillEntering() {
        createShell();
        const badge = findChild(shell, "player-room-badge");
        fakeRoom.role = 2;
        fakeRoom.state = "connecting";
        tryVerify(() => badge.visible);
        compare(badge.text, "Entrando na sala…");
        fakeRoom.state = "waiting";
        compare(badge.text, "Entrando na sala…");
        fakeRoom.state = "joined";
        fakeRoom.hostNickname = "%2 e %1";
        addMember("%2 e %1", true, false);
        addMember("Eu", false, true);
        compare(badge.text, "Na sala de %2 e %1 · 2 pessoas");
        fakeRoom.role = 1;
        fakeRoom.state = "open";
        fakeRoom.hostNickname = "";
        fakeRoom.members.clear();
        addMember("Joao", true, true);
        compare(badge.text, "Sua sala · 1 pessoa");
        addMember("Bia", false, false);
        compare(badge.text, "Sua sala · 2 pessoas");
        fakeRoom.role = 0;
        fakeRoom.state = "idle";
        fakeRoom.members.clear();
        tryVerify(() => !badge.visible);
    }

    // S9.2: the host's member list shows each person's sync difference, never the fingerprint.
    function test_theHostSeesTheSyncDifferenceOfEachPerson() {
        fakeRoom.role = 1;
        fakeRoom.state = "open";
        fakeRoom.members.append({
            fingerprint: "fp-secreto-do-anfitriao",
            nickname: "Joao",
            avatarSource: "qrc:/rc_music/avatars/avatar-04.svg",
            isHost: true,
            isSelf: true,
            hasSyncDrift: false,
            syncDriftMs: 0
        });
        fakeRoom.members.append({
            fingerprint: "fp-secreto-da-ana",
            nickname: "Ana",
            avatarSource: "qrc:/rc_music/avatars/avatar-02.svg",
            isHost: false,
            isSelf: false,
            hasSyncDrift: true,
            syncDriftMs: 35
        });
        fakeRoom.members.append({
            fingerprint: "fp-secreto-do-caio",
            nickname: "Caio",
            avatarSource: "qrc:/rc_music/avatars/avatar-03.svg",
            isHost: false,
            isSelf: false,
            hasSyncDrift: true,
            syncDriftMs: -120
        });
        createShell();
        openPage();
        const drifts = [];
        const names = [];
        const collect = item => {
            if (item.objectName === "room-member-sync-drift" && item.visible)
                drifts.push(item.text);
            if (item.objectName === "room-member-name")
                names.push(item.text);
            for (let i = 0; item.children && i < item.children.length; ++i)
                collect(item.children[i]);
        };
        collect(testCase.shell.contentItem);
        compare(names.length, 3);
        compare(drifts, ["diferença de sincronia: +35 ms", "diferença de sincronia: -120 ms"]);
        verify(names.concat(drifts).every(text => text.indexOf("fp-") < 0));
    }

    // S9.1: a guest adjusts its output offset on the room page, by keyboard.
    function test_aGuestAdjustsTheOutputOffsetByKeyboard() {
        verify(localPresenter.setRoomOutputOffsetMs(0) || localPresenter.roomOutputOffsetMs === 0);
        joinAsGuest();
        createShell();
        openPage();
        const field = visibleChild("room-guest-output-offset");
        compare(field.Accessible.name, "Ajuste de sincronia");
        verify(field.Accessible.description.indexOf("Bluetooth") >= 0);
        compare(field.displayText, "0 ms");
        // The page focuses "Sair da sala" first; the offset is the next Tab stop.
        tryVerify(() => findChild(testCase.shell, "room-leave").activeFocus);
        keyClick(Qt.Key_Tab);
        tryVerify(() => field.activeFocus);
        keyClick(Qt.Key_Up);
        compare(localPresenter.roomOutputOffsetMs, 10);
        compare(field.displayText, "+10 ms");
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Down);
        compare(localPresenter.roomOutputOffsetMs, -10);
        compare(field.displayText, "−10 ms");
        // A change made elsewhere (the preferences page) shows here too.
        verify(localPresenter.setRoomOutputOffsetMs(250));
        compare(field.value, 250);
        verify(localPresenter.setRoomOutputOffsetMs(0));
    }

    // S11.2: a guest sees the host's visible playlists and adds one track or a whole list, by keyboard too,
    // only with the permissions.
    function catalogRow(kind, playlistId, entryId, name, title, artist, entryCount) {
        return {
            kind: kind,
            playlistId: playlistId,
            entryId: entryId,
            name: name,
            title: title,
            artist: artist,
            entryCount: entryCount
        };
    }

    function test_aGuestAddsFromTheHostsPlaylists() {
        joinAsGuest();
        fakeRoom.catalog.append(catalogRow("playlist", "5", "", "Festa", "", "", 2));
        fakeRoom.catalog.append(catalogRow("entry", "5", "6", "", "Primeira", "Artista", 0));
        fakeRoom.catalog.append(catalogRow("entry", "5", "7", "", "", "", 0));
        createShell();
        const panel = openPage();
        // The page first focuses "Sair da sala".
        tryVerify(() => findChild(testCase.shell, "room-leave").activeFocus);
        compare(visibleChild("room-catalog-title").text, "Playlists do host");
        compare(visibleChild("room-catalog-playlist-name").text, "Festa");
        const first = findItem(shell.contentItem, "room-catalog-entry-6");
        verify(first);
        compare(findItem(first, "room-catalog-entry-title").text, "Primeira");
        compare(first.Accessible.name, "Primeira");
        compare(first.Accessible.description, "Artista");
        compare(findItem(findItem(shell.contentItem, "room-catalog-entry-7"), "room-catalog-entry-title").text, "Sem título");

        // Without the permissions the lists show and the buttons do not.
        const addAll = findItem(shell.contentItem, "room-catalog-add-all");
        const addOne = findItem(first, "room-catalog-add");
        verify(addAll);
        verify(addOne);
        verify(!addAll.visible);
        verify(!addOne.visible);
        verify(visibleChild("room-catalog-no-permission").text.indexOf("permissão") >= 0);

        fakeRoom.canAddFromRoom = true;
        fakeRoom.canAddPlaylist = true;
        tryVerify(() => addAll.visible && addOne.visible);
        verify(!findChild(shell, "room-catalog-no-permission").visible);
        compare(addAll.text, "Adicionar todas");
        compare(addAll.Accessible.name, "Adicionar todas as músicas de Festa");
        compare(addOne.text, "Adicionar");
        compare(addOne.Accessible.name, "Adicionar Primeira");
        // The page scrolls to the focused track before the click: the members card sits above the lists.
        addOne.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => testCase.shownInPage(panel, addOne), 1000, "the track is in view");
        mouseClick(addOne);
        addAll.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(fakeRoom.calls, ["add:6", "addPlaylist:5"]);
        keyClick(Qt.Key_Tab);
        tryVerify(() => addOne.activeFocus);
        keyClick(Qt.Key_Space);
        compare(fakeRoom.calls, ["add:6", "addPlaylist:5", "add:6"]);

        // A track described later appears without recreating the others or taking the keyboard away.
        fakeRoom.catalog.setProperty(0, "entryCount", 3);
        fakeRoom.catalog.append(catalogRow("entry", "5", "8", "", "Terceira", "", 0));
        tryVerify(() => findItem(testCase.shell.contentItem, "room-catalog-entry-8") !== null);
        verify(findItem(shell.contentItem, "room-catalog-entry-6") === first);
        verify(findItem(shell.contentItem, "room-catalog-add-all") === addAll);
        verify(addOne.activeFocus);
        keyClick(Qt.Key_Tab);
        tryVerify(() => findItem(findItem(testCase.shell.contentItem, "room-catalog-entry-7"), "room-catalog-add").activeFocus);

        // Only "add whole lists": the track buttons go.
        fakeRoom.canAddFromRoom = false;
        tryVerify(() => !addOne.visible);
        verify(addAll.visible);

        // The room ends: the lists go.
        fakeRoom.catalog.clear();
        tryVerify(() => !findChild(testCase.shell, "room-catalog-title").visible);
    }

    // S12.1: "Adicionar música minha" only with the permission, on the room page and in the queue.
    function test_aGuestSendsItsOwnTrackOnlyWithThePermission() {
        joinAsGuest();
        createShell();
        openPage();
        const upload = findChild(shell, "room-upload-own");
        verify(upload);
        verify(!upload.visible);

        fakeRoom.canUploadOwnTracks = true;
        tryVerify(() => upload.visible);
        compare(upload.text, "Adicionar música minha");
        compare(upload.Accessible.name, "Adicionar uma música sua à fila da sala");
        verify(!findChild(shell, "room-uploading").visible);
        mouseClick(upload);
        compare(fakeRoom.calls, ["upload"]);
        compare(visibleChild("room-uploading").text, "Enviando sua música…");
        // A refused file says so.
        fakeRoom.uploading = false;
        fakeRoom.errorText = "Esse arquivo não é um áudio que o RC Music toca. Escolha outro.";
        compare(visibleChild("room-error").title, "Esse arquivo não é um áudio que o RC Music toca. Escolha outro.");
        tryVerify(() => !findChild(testCase.shell, "room-uploading").visible);
        fakeRoom.canUploadOwnTracks = false;
        tryVerify(() => !upload.visible);

        // The queue offers it too, with the same gate.
        shell.setQueueOpen(true);
        tryVerify(() => findChild(testCase.shell, "queue-panel").visible);
        const queueUpload = findChild(shell, "queue-room-upload");
        verify(queueUpload);
        verify(!queueUpload.visible);
        fakeRoom.canUploadOwnTracks = true;
        tryVerify(() => queueUpload.visible);
        compare(queueUpload.Accessible.name, "Adicionar uma música sua à fila da sala");
        verify(queueUpload.enabled);
        mouseClick(queueUpload);
        compare(fakeRoom.calls, ["upload", "upload"]);
        fakeRoom.canUploadOwnTracks = false;
        tryVerify(() => !queueUpload.visible);
    }

    function test_anErrorIsShownAndCanBeDismissed() {
        fakeRoom.errorText = "A sala está cheia.";
        createShell();
        openPage();
        const error = visibleChild("room-error");
        compare(error.tone, AuroraNotice.Error);
        compare(error.title, "A sala está cheia.");
        compare(error.secondaryActionText, "Fechar aviso");
        const dismiss = visibleChild("room-error-secondary");
        compare(dismiss.text, "Fechar aviso");
        compare(findChild(shell, "room-error-dismiss"), null);
        mouseClick(dismiss);
        compare(fakeRoom.errorText, "");
        tryVerify(() => !error.visible);
    }
}
