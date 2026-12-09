pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// ADR-0022 (S7.3): the listen-together page. Hosts a room over the local queue or joins one by invite link.
// The page only shows the binding's state and forwards choices; the room rules live in C++.
PageSurface {
    id: root
    NavigationText {
        id: navigationLabels
    }
    RoomText {
        id: roomText
    }
    ControlsText {
        id: controlsText
    }
    objectName: "room-panel"
    required property ShellUiContract contract
    property var room: null
    // S9.1: the output offset is a preference of the player.
    property var presenter: null
    // One column in a narrow window: the form goes under the start card.
    property bool compact: false
    readonly property bool available: room !== null && room.available
    readonly property int role: available ? room.role : 0
    readonly property bool busy: available && room.busy
    // Steps outside a room: the start card alone, or with the host form or the join form beside it.
    readonly property int startStep: 0
    readonly property int hostStep: 1
    readonly property int joinStep: 2
    property int step: startStep
    property int stepAfterNotice: hostStep
    // Where the keyboard goes once a popup has closed, decided when it was answered (F5): nowhere new (the popup
    // gives it back as it decides), the first field of the form the privacy notice opened, the person after the one a
    // confirmation took out, or the start card after the room closed. A literal would be visible text to the catalog check.
    readonly property int focusNone: 0
    readonly property int focusForm: 1
    readonly property int focusNextPerson: 2
    readonly property int focusStart: 3
    property int pendingFocus: focusNone
    // What opens once the popup on screen has closed: an item of the host menu or a button of the person's dialog
    // asked for it.
    readonly property int nextPopupNone: 0
    readonly property int nextPopupRoles: 1
    readonly property int nextPopupKick: 2
    readonly property int nextPopupBlock: 3
    readonly property int nextPopupClose: 4
    readonly property int nextPopupRevoke: 5
    property int nextPopup: nextPopupNone
    // The people with a ⋯, by fingerprint, as they were when the person's dialog or a confirmation opened: where the
    // keyboard goes when that person leaves.
    property var memberOrder: []
    property bool linkCopied: false
    // S11.2: the host's playlists the guest has closed, by playlist id; every playlist starts open.
    property var collapsedPlaylists: ({})
    // S10.1: the role name of each person the host knows, by fingerprint, for the chips of the people in the room.
    property var roleNamesByFingerprint: ({})
    // How many known people the host sees: those out of the room or blocked.
    property int knownShownCount: 0
    readonly property real ringBleed: 2 + contract.focusRingWidth
    // The form is 400 px beside the start card, or the page width under it. It comes from the page, never from the
    // card: the duration wraps inside the card, and a width read back from the card would loop through the layout.
    // Before the page has a width, it is 0, never negative.
    readonly property real formWidth: compact ? Math.max(0, width - 2 * ringBleed) : 400
    // The privacy notice, the dialogs of a person and of the roles, the host menu and the three confirmations hold the
    // keyboard while open.
    blockingUiOpen: privacyDialog.visible || memberDialog.visible || rolesDialog.visible || hostMenu.visible || kickConfirmation.visible || blockConfirmation.visible || closeConfirmation.visible || revokeConfirmation.visible
    // S11.2: a guest's view of the host's playlists visible to the room.
    readonly property var catalog: available && role === 2 ? room.catalog : null
    readonly property bool hasCatalog: !!catalog && catalog.count > 0
    embedded: true
    padding: 0
    // The page scrolls to the focused control with room for its focus ring.
    revealMargin: ringBleed
    focus: true
    onSurfaceOpened: {
        if (role === 0)
            step = startStep;
        Qt.callLater(root.focusFirst);
    }
    onAboutToHide: closeDialogs()
    onRoleChanged: {
        linkCopied = false;
        collapsedPlaylists = {};
        if (role !== 1)
            closeHostPopups();
        if (role === 0)
            step = startStep;
        if (visible)
            Qt.callLater(root.focusFirst);
    }

    function stepFocusTarget() {
        if (!available)
            return null;
        if (role === 1)
            return copyButton;
        if (role === 2)
            return leaveButton;
        if (step === hostStep)
            return capacityStepper;
        if (step === joinStep)
            return linkField.input;
        return createButton;
    }
    function focusItem(target) {
        if (visible && target !== null && target.visible && target.enabled)
            target.forceActiveFocus(Qt.TabFocusReason);
    }
    // A popup holding the keyboard keeps it: the focus moves once it has closed.
    function focusFirst() {
        if (!blockingUiOpen)
            focusItem(stepFocusTarget());
    }
    function showStep(next) {
        step = next;
        if (visible && !blockingUiOpen)
            Qt.callLater(root.focusFirst);
    }
    // Voltar hides the form and gives the keyboard back to the button that opened it.
    function backToStart(opener) {
        step = startStep;
        focusItem(opener);
    }
    function begin(next) {
        if (!available || busy)
            return;
        room.dismissError();
        if (room.privacyNoticeRequired) {
            stepAfterNotice = next;
            privacyDialog.open();
        } else {
            showStep(next);
        }
    }
    function acknowledgeNotice() {
        room.acknowledgePrivacyNotice();
        pendingFocus = focusForm;
        step = stepAfterNotice;
        privacyDialog.previousFocus = null;
        privacyDialog.close();
    }
    function openRoom() {
        if (available && !busy)
            room.openRoom(capacityStepper.value, durationChoice.currentIndex === 1);
    }
    function joinRoom() {
        if (available && !busy && linkField.text.trim().length > 0)
            room.join(linkField.text.trim());
    }
    function copyLink() {
        if (available && role === 1)
            linkCopied = room.copyLink();
    }
    // The host menu hangs from its button; from the keyboard its first item, Editar cargos…, takes the focus.
    function openHostMenu(keyboard) {
        if (!available || role !== 1)
            return;
        hostMenu.openFrom(hostMoreButton, hostMoreButton, hostMoreButton.width - hostMenu.implicitWidth, hostMoreButton.height, keyboard);
    }
    // The roles window, from Editar cargos… in the card or in the host menu; the keyboard goes back to the opener.
    function openRolesDialog(opener: Item) {
        if (!available || role !== 1)
            return;
        rolesDialog.opener = opener;
        rolesDialog.open();
    }
    // The people in the room now, as the watcher holds them.
    function watchedMembers(): var {
        const members = [];
        for (let index = 0; index < membersWatch.count; ++index) {
            const member = membersWatch.objectAt(index) as RoomMember;
            if (member)
                members.push(member);
        }
        return members;
    }
    function memberPresent(fingerprint: string): bool {
        return watchedMembers().some(member => member.fingerprint === fingerprint);
    }
    function memberFor(fingerprint: string): RoomMember {
        return watchedMembers().find(member => member.fingerprint === fingerprint) ?? null;
    }
    // The ⋯ of a person in the rows shown now: the rows are rebuilt whenever someone comes or goes.
    function memberActionsFor(fingerprint: string): Item {
        const card = hostMembers.item as MembersCard;
        return card ? card.actionsFor(fingerprint) : null;
    }
    // Everything the page opens over itself closes with it.
    function closeDialogs() {
        pendingFocus = focusNone;
        privacyDialog.close();
        closeHostPopups();
    }
    // The host's menu, dialogs and confirmations: they close when the page does or when the room is no longer hosted.
    // Cancelar convite, from Mais ações or from the invite card: it ends the room too, so it asks first.
    function askToRevoke(askedFrom: Item) {
        if (!available || role !== 1)
            return;
        revokeConfirmation.askedFrom = askedFrom;
        revokeConfirmation.open();
    }
    function closeHostPopups() {
        nextPopup = nextPopupNone;
        hostMenu.close();
        memberDialog.close();
        rolesDialog.close();
        kickConfirmation.close();
        blockConfirmation.close();
        closeConfirmation.close();
        revokeConfirmation.close();
    }
    function rememberMemberOrder() {
        memberOrder = watchedMembers().filter(member => !member.isHost && !member.isSelf).map(member => member.fingerprint);
    }
    function openMemberDialog(fingerprint: string, nickname: string, opener: Item) {
        if (!available || role !== 1)
            return;
        rememberMemberOrder();
        memberDialog.openFor(fingerprint, nickname, opener);
        showMemberDetails();
    }
    // Expulsar or Expulsar e bloquear, asked once the person's dialog has closed, while the person is still there.
    function askAboutPerson(confirmation: PersonConfirmation, fingerprint: string, nickname: string): bool {
        if (!stillHosting(fingerprint))
            return false;
        rememberMemberOrder();
        confirmation.fingerprint = fingerprint;
        confirmation.nickname = nickname;
        confirmation.open();
        return true;
    }
    // An answer is checked again when it comes: the person may have left, or the room closed, meanwhile.
    function stillHosting(fingerprint: string): bool {
        return available && role === 1 && memberPresent(fingerprint);
    }
    // What the dialog shows of the person's row: the avatar and the sync difference.
    function showMemberDetails() {
        const member = memberFor(memberDialog.fingerprint);
        if (!member)
            return;
        memberDialog.avatarSource = member.avatarSource;
        memberDialog.hasSyncDrift = member.hasSyncDrift;
        memberDialog.syncDriftMs = member.syncDriftMs;
    }
    // After the people model has been rebuilt: the dialog and a confirmation close only if their person is really gone.
    function checkDepartures() {
        if (memberDialog.visible && !memberPresent(memberDialog.fingerprint))
            memberDialog.close();
        else if (memberDialog.visible)
            showMemberDetails();
        for (const confirmation of [kickConfirmation, blockConfirmation]) {
            if (confirmation.visible && !memberPresent(confirmation.fingerprint))
                confirmation.close();
        }
    }
    // The person left: the next person with a ⋯, else the one before, else Copiar link.
    function focusAfterMemberLeft(fingerprint: string) {
        const at = memberOrder.indexOf(fingerprint);
        const after = at < 0 ? [] : memberOrder.slice(at + 1);
        const before = at < 0 ? [] : memberOrder.slice(0, at).reverse();
        for (const candidate of after.concat(before)) {
            const target = memberPresent(candidate) ? memberActionsFor(candidate) : null;
            if (target !== null && target.visible && target.enabled) {
                focusItem(target);
                return;
            }
        }
        focusItem(copyButton);
    }
    // Back to the person's ⋯ in the rows of now; if the person left, the one after.
    function focusOnPerson(fingerprint: string) {
        const target = memberPresent(fingerprint) ? memberActionsFor(fingerprint) : null;
        if (target !== null && target.visible && target.enabled)
            focusItem(target);
        else
            focusAfterMemberLeft(fingerprint);
    }
    // A person's confirmation has closed. Confirmed (or the person left): the person after. Cancelled: the person's ⋯.
    function focusAfterPersonConfirmation(fingerprint: string) {
        const next = pendingFocus;
        pendingFocus = focusNone;
        if (role !== 1)
            Qt.callLater(root.focusFirst);
        else if (next === focusNextPerson)
            focusAfterMemberLeft(fingerprint);
        else
            focusOnPerson(fingerprint);
    }
    function knownShown(present, blocked) {
        return !present || blocked;
    }
    function rememberKnownPeople() {
        Qt.callLater(root.rebuildKnownPeople);
    }
    function rebuildKnownPeople() {
        const names = {};
        let shown = 0;
        for (let index = 0; index < knownPeopleWatch.count; ++index) {
            const person = knownPeopleWatch.objectAt(index) as KnownPerson;
            if (!person)
                continue;
            names[person.fingerprint] = person.roleName;
            if (knownShown(person.present, person.blocked))
                ++shown;
        }
        roleNamesByFingerprint = names;
        knownShownCount = shown;
    }
    function togglePlaylist(playlistId: string) {
        const next = Object.assign({}, collapsedPlaylists);
        if (next[playlistId])
            delete next[playlistId];
        else
            next[playlistId] = true;
        collapsedPlaylists = next;
    }
    function leaveRoom() {
        if (available && role === 2)
            room.leave();
    }
    // How far the guest's connection got, for its icon and color: 0 connecting or waiting, 1 reconnecting, 2 in.
    function connectionLevel(): int {
        if (!available || room.state === "connecting" || room.state === "waiting")
            return 0;
        if (room.state === "reconnecting")
            return 1;
        return 2;
    }
    function guestStatus() {
        if (!available)
            return "";
        if (room.state === "connecting")
            return roomText.connecting;
        if (room.state === "waiting")
            return roomText.waiting;
        if (room.state === "reconnecting")
            return roomText.reconnecting;
        return room.hostNickname.length > 0 ? roomText.joined.arg(room.hostNickname) : roomText.joinedUnnamed;
    }

    background: Rectangle {
        color: root.contract.canvasColor
        border.width: 0
    }
    contentItem: ColumnLayout {
        spacing: root.contract.spacingUnit * 2
        Accessible.role: Accessible.Pane
        Accessible.name: navigationLabels.listenTogether

        PageHeader {
            Layout.fillWidth: true
            Layout.topMargin: root.ringBleed
            Layout.leftMargin: root.ringBleed
            Layout.rightMargin: root.ringBleed
            contract: root.contract
            editorial: true
            eyebrow: navigationLabels.listenTogetherEyebrow
            title: navigationLabels.listenTogether
            description: navigationLabels.listenTogetherDescription
            titleOnly: root.compact

            AuroraButton {
                id: copyButton
                contract: root.contract
                controlId: "room-copy-link"
                kind: AuroraButton.Primary
                iconName: "copy"
                visible: root.available && root.role === 1
                text: roomText.copyLink
                onClicked: root.copyLink()
            }
            AuroraIconButton {
                id: hostMoreButton
                contract: root.contract
                controlId: "room-host-more"
                iconName: "more"
                drawnSize: 40
                visible: root.available && root.role === 1
                text: controlsText.moreActions
                onClicked: root.openHostMenu(hostMoreButton.lastActivationByKeyboard)
            }
            AuroraButton {
                id: leaveButton
                contract: root.contract
                controlId: "room-leave"
                kind: AuroraButton.Danger
                iconName: "sign-out"
                visible: root.available && root.role === 2
                text: roomText.leave
                onClicked: root.leaveRoom()
            }
        }

        AuroraEmptyState {
            Layout.fillWidth: true
            Layout.topMargin: root.contract.spacingUnit * 4
            Layout.leftMargin: root.ringBleed
            Layout.rightMargin: root.ringBleed
            visible: !root.available
            contract: root.contract
            controlId: "room-unavailable"
            // The page is always created next to the home: its title and hint must not answer for the home's
            // empty-title and empty-hint.
            titleObjectName: controlId + "-title"
            hintObjectName: controlId + "-hint"
            iconName: "people"
            title: roomText.unavailable
            hint: roomText.unavailableHint
        }

        AuroraNotice {
            Layout.fillWidth: true
            Layout.leftMargin: root.ringBleed
            Layout.rightMargin: root.ringBleed
            visible: root.available && root.room.errorText.length > 0
            contract: root.contract
            controlId: "room-error"
            tone: AuroraNotice.Error
            title: root.available ? root.room.errorText : ""
            secondaryActionText: roomText.dismissError
            onSecondaryTriggered: {
                root.room.dismissError();
                Qt.callLater(root.focusFirst);
            }
        }

        Text {
            objectName: "room-preparing"
            Layout.fillWidth: true
            Layout.leftMargin: root.ringBleed
            Layout.rightMargin: root.ringBleed
            visible: root.busy
            text: roomText.preparing
            textFormat: Text.PlainText
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeBody
            color: root.contract.textSecondaryColor
            Accessible.role: Accessible.StaticText
            Accessible.name: text
        }

        // Outside a room: the start card, and the form it opens beside it (under it in a narrow window).
        GridLayout {
            Layout.fillWidth: true
            // A nested layout fills by default; the cards keep their own height.
            Layout.fillHeight: false
            Layout.leftMargin: root.ringBleed
            Layout.rightMargin: root.ringBleed
            visible: root.available && root.role === 0
            columns: root.compact ? 1 : 2
            columnSpacing: root.contract.spacingUnit * 2
            rowSpacing: root.contract.spacingUnit * 2

            RoomCard {
                Layout.fillWidth: true
                Layout.fillHeight: !root.compact
                Layout.alignment: Qt.AlignTop
                contract: root.contract
                controlId: "room-start"

                AuroraIconCircle {
                    contract: root.contract
                    iconName: "people"
                }
                Text {
                    objectName: "room-idle-title"
                    Layout.fillWidth: true
                    text: roomText.idleTitle
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    font.family: root.contract.headingFontFamily
                    font.pixelSize: root.contract.typeTitle
                    color: root.contract.textPrimaryColor
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                }
                Text {
                    objectName: "room-idle-hint"
                    Layout.fillWidth: true
                    Layout.maximumWidth: 440
                    text: roomText.idleHint
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    font.family: root.contract.bodyFontFamily
                    font.pixelSize: root.contract.typeBody
                    color: root.contract.textSecondaryColor
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: root.contract.spacingUnit
                    spacing: root.contract.spacingUnit
                    AuroraButton {
                        id: createButton
                        contract: root.contract
                        controlId: "room-create"
                        kind: AuroraButton.Primary
                        iconName: "people"
                        enabled: !root.busy
                        text: roomText.create
                        onClicked: root.begin(root.hostStep)
                    }
                    AuroraButton {
                        id: joinStartButton
                        contract: root.contract
                        controlId: "room-join-start"
                        kind: AuroraButton.Tonal
                        iconName: "link"
                        enabled: !root.busy
                        text: roomText.joinStart
                        onClicked: root.begin(root.joinStep)
                    }
                }
            }

            // Host form: how many people and how long the invite lasts.
            RoomCard {
                id: hostForm
                Layout.preferredWidth: root.formWidth
                Layout.alignment: Qt.AlignTop
                visible: root.step === root.hostStep
                contract: root.contract
                controlId: "room-host-form"
                title: roomText.create

                AuroraFieldLabel {
                    contract: root.contract
                    objectName: "room-capacity-label"
                    text: roomText.capacity
                }
                AuroraStepper {
                    id: capacityStepper
                    contract: root.contract
                    controlId: "room-capacity"
                    // Room for the widest value, 10 pessoas, between the minus and plus buttons.
                    implicitWidth: 200
                    label: roomText.capacity
                    from: root.available ? root.room.minimumListeners : 1
                    to: root.available ? root.room.maximumListeners : 1
                    value: root.available ? root.room.defaultListeners : 1
                    formatValue: count => roomText.peopleCount(count)
                    enabled: !root.busy
                }
                AuroraFieldLabel {
                    contract: root.contract
                    objectName: "room-duration-label"
                    Layout.topMargin: root.contract.spacingUnit
                    text: roomText.duration
                }
                AuroraSegmented {
                    id: durationChoice
                    contract: root.contract
                    controlId: "room-duration"
                    label: roomText.duration
                    options: [roomText.untilAppCloses, roomText.untilRevoked]
                    maximumWidth: root.formWidth - 2 * hostForm.padding
                    enabled: !root.busy
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: root.contract.spacingUnit
                    spacing: root.contract.spacingUnit
                    AuroraButton {
                        contract: root.contract
                        controlId: "room-open"
                        kind: AuroraButton.Primary
                        iconName: "arrow"
                        enabled: !root.busy
                        text: roomText.open
                        onClicked: root.openRoom()
                    }
                    AuroraButton {
                        contract: root.contract
                        controlId: "room-back"
                        kind: AuroraButton.Quiet
                        text: roomText.back
                        onClicked: root.backToStart(createButton)
                    }
                }
            }

            // Join form: paste the invite.
            RoomCard {
                Layout.preferredWidth: root.formWidth
                Layout.alignment: Qt.AlignTop
                visible: root.step === root.joinStep
                contract: root.contract
                controlId: "room-join-form"
                title: roomText.joinStart

                AuroraFieldLabel {
                    contract: root.contract
                    objectName: "room-link-field-label"
                    text: roomText.linkField
                }
                AuroraTextField {
                    id: linkField
                    Layout.fillWidth: true
                    contract: root.contract
                    controlId: "room-link-field"
                    label: roomText.linkField
                    placeholderText: roomText.linkPlaceholder
                    maximumLength: 2048
                    enabled: !root.busy
                    onAccepted: root.joinRoom()
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: root.contract.spacingUnit
                    spacing: root.contract.spacingUnit
                    AuroraButton {
                        contract: root.contract
                        controlId: "room-join"
                        kind: AuroraButton.Primary
                        iconName: "arrow"
                        enabled: !root.busy && linkField.text.trim().length > 0
                        text: roomText.join
                        onClicked: root.joinRoom()
                    }
                    AuroraButton {
                        contract: root.contract
                        controlId: "room-join-back"
                        kind: AuroraButton.Quiet
                        text: roomText.back
                        onClicked: root.backToStart(joinStartButton)
                    }
                }
            }
        }

        // Hosting, in two columns (one in a narrow window): who asks to come in and who is in, then the invite,
        // the people the host knows and the roles.
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: false
            Layout.leftMargin: root.ringBleed
            Layout.rightMargin: root.ringBleed
            visible: root.available && root.role === 1
            columns: root.compact ? 1 : 2
            columnSpacing: root.contract.spacingUnit * 2
            rowSpacing: root.contract.spacingUnit * 2

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: root.contract.spacingUnit * 2

                // S10.1: the roles file did not take the last change; it lasts only until the room closes.
                AuroraNotice {
                    id: rosterUnsavedNotice
                    Layout.fillWidth: true
                    visible: root.available && root.role === 1 && root.room.rosterUnsaved === true
                    contract: root.contract
                    controlId: "room-roster-unsaved"
                    tone: AuroraNotice.Warning
                    title: roomText.rosterUnsaved
                    onVisibleChanged: {
                        if (visible)
                            rosterUnsavedNotice.Accessible.announce(title, Accessible.Assertive);
                    }
                }

                RoomCard {
                    id: requestsCard
                    Layout.fillWidth: true
                    visible: root.available && root.role === 1 && root.room.pendingRequests.count > 0
                    contract: root.contract
                    controlId: "room-requests"
                    title: roomText.requestsTitle
                    // A request stands out: the selection color, or a 2 px accent outline in high contrast.
                    color: root.contract.highContrast ? root.contract.surfaceColor : root.contract.selectionColor
                    border.color: root.contract.highContrast ? root.contract.accentColor : root.contract.textPrimaryColor

                    Repeater {
                        model: root.available && root.role === 1 ? root.room.pendingRequests : null
                        delegate: RowLayout {
                            id: request
                            required property string fingerprint
                            required property string nickname
                            required property url avatarSource
                            Layout.fillWidth: true
                            spacing: root.contract.spacingUnit
                            AuroraAvatar {
                                contract: root.contract
                                source: request.avatarSource
                                size: 36
                                backgroundColor: requestsCard.color
                            }
                            Text {
                                objectName: "room-request-name"
                                Layout.fillWidth: true
                                text: roomText.requestName.arg(request.nickname)
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: root.contract.bodyFontFamily
                                font.pixelSize: root.contract.typeBody
                                color: root.contract.textPrimaryColor
                            }
                            AuroraButton {
                                contract: root.contract
                                controlId: "room-reject"
                                kind: AuroraButton.Quiet
                                compact: true
                                text: roomText.reject
                                Accessible.name: roomText.rejectName.arg(request.nickname)
                                onClicked: root.room.reject(request.fingerprint)
                            }
                            AuroraButton {
                                contract: root.contract
                                controlId: "room-approve"
                                kind: AuroraButton.Primary
                                compact: true
                                iconName: "check"
                                text: roomText.approve
                                Accessible.name: roomText.approveName.arg(request.nickname)
                                onClicked: root.room.approve(request.fingerprint)
                            }
                        }
                    }
                }

                Loader {
                    id: hostMembers
                    Layout.fillWidth: true
                    active: root.available && root.role === 1
                    visible: active && root.room.members.count > 0
                    sourceComponent: membersCard
                }
            }

            ColumnLayout {
                Layout.fillWidth: root.compact
                Layout.preferredWidth: root.compact ? -1 : 330
                Layout.maximumWidth: root.compact ? Number.POSITIVE_INFINITY : 330
                Layout.alignment: Qt.AlignTop
                spacing: root.contract.spacingUnit * 2

                RoomCard {
                    Layout.fillWidth: true
                    contract: root.contract
                    controlId: "room-invite"
                    title: roomText.inviteTitle

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: root.contract.spacingUnit
                        AuroraTextField {
                            id: inviteLinkField
                            Layout.fillWidth: true
                            contract: root.contract
                            controlId: "room-invite-link"
                            label: roomText.linkField
                            readOnly: true
                            text: root.available ? root.room.inviteLink : ""
                            // The link reads from its start.
                            onTextChanged: inviteLinkField.input.cursorPosition = 0
                        }
                        AuroraIconButton {
                            contract: root.contract
                            controlId: "room-invite-copy"
                            iconName: "copy"
                            text: roomText.copyLink
                            onClicked: root.copyLink()
                        }
                    }
                    Text {
                        objectName: "room-invite-capacity"
                        Layout.fillWidth: true
                        text: root.available && root.role === 1 ? roomText.hostCapacity(root.room.maxListeners) : ""
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        font.family: root.contract.bodyFontFamily
                        font.pixelSize: root.contract.typeCaption
                        color: root.contract.textSecondaryColor
                    }
                    Text {
                        objectName: "room-invite-duration"
                        Layout.fillWidth: true
                        text: root.available && root.room.untilRevoked ? roomText.untilRevoked : roomText.untilAppCloses
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        font.family: root.contract.bodyFontFamily
                        font.pixelSize: root.contract.typeCaption
                        color: root.contract.textSecondaryColor
                    }
                    AuroraButton {
                        id: revokeButton
                        contract: root.contract
                        controlId: "room-revoke"
                        kind: AuroraButton.Quiet
                        iconName: "prohibit"
                        visible: root.available && root.room.untilRevoked
                        text: roomText.revoke
                        onClicked: root.askToRevoke(revokeButton)
                    }
                    AuroraFeedback {
                        objectName: "room-link-copied"
                        contract: root.contract
                        tone: AuroraFeedback.Success
                        visible: root.linkCopied
                        text: roomText.linkCopied
                    }
                }

                // S10.1: the roles at a glance; Editar cargos… opens the roles window.
                RoomCard {
                    Layout.fillWidth: true
                    visible: root.available && root.role === 1
                    contract: root.contract
                    controlId: "room-roles"
                    title: roomText.rolesTitle

                    AuroraButton {
                        id: rolesEditButton
                        contract: root.contract
                        controlId: "room-roles-edit"
                        kind: AuroraButton.Tonal
                        iconName: "pencil"
                        text: roomText.editRoles
                        onClicked: root.openRolesDialog(rolesEditButton)
                    }
                    Repeater {
                        model: root.available && root.role === 1 ? root.room.roles : null
                        delegate: RowLayout {
                            id: roleSummary
                            required property int roleId
                            required property string name
                            required property bool initial
                            required property int holders
                            objectName: "room-role-summary-" + roleId
                            Layout.fillWidth: true
                            spacing: root.contract.spacingUnit
                            Accessible.role: Accessible.ListItem
                            Accessible.name: [roleSummary.name, roleSummary.initial ? roomText.initialTag : "", roomText.roleHolders(roleSummary.holders)].filter(part => part.length > 0).join(" · ")
                            Text {
                                objectName: "room-role-summary-name"
                                Layout.fillWidth: true
                                Layout.maximumWidth: implicitWidth
                                text: roleSummary.name
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: root.contract.bodyFontFamily
                                font.pixelSize: root.contract.typeBody
                                color: root.contract.textPrimaryColor
                                Accessible.ignored: true
                            }
                            AuroraChip {
                                objectName: "room-role-summary-initial"
                                visible: roleSummary.initial
                                contract: root.contract
                                text: roomText.initialTag
                                Accessible.ignored: true
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                            Text {
                                objectName: "room-role-summary-holders"
                                text: roomText.roleHolders(roleSummary.holders)
                                textFormat: Text.PlainText
                                font.family: root.contract.bodyFontFamily
                                font.pixelSize: root.contract.typeCaption
                                color: root.contract.textSecondaryColor
                                Accessible.ignored: true
                            }
                        }
                    }
                }

                // S10.1: everyone the host knows who is out of the room or blocked (blocked people can be let back in).
                RoomCard {
                    Layout.fillWidth: true
                    visible: root.available && root.role === 1 && root.knownShownCount > 0
                    contract: root.contract
                    controlId: "room-known"
                    title: roomText.knownTitle

                    Repeater {
                        model: root.available && root.role === 1 ? root.room.knownPeople : null
                        delegate: RowLayout {
                            id: known
                            required property string fingerprint
                            required property string nickname
                            required property url avatarSource
                            required property bool blocked
                            required property bool present
                            Layout.fillWidth: true
                            visible: root.knownShown(known.present, known.blocked)
                            spacing: root.contract.spacingUnit
                            Accessible.role: Accessible.ListItem
                            Accessible.name: [known.nickname, known.blocked ? roomText.blockedTag : ""].filter(part => part.length > 0).join(" · ")
                            AuroraAvatar {
                                objectName: "room-known-avatar"
                                contract: root.contract
                                source: known.avatarSource
                                size: 32
                            }
                            Text {
                                objectName: "room-known-name"
                                Layout.fillWidth: true
                                text: known.nickname
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: root.contract.bodyFontFamily
                                font.pixelSize: root.contract.typeBody
                                color: root.contract.textPrimaryColor
                                Accessible.ignored: true
                            }
                            AuroraChip {
                                objectName: "room-known-blocked"
                                visible: known.blocked
                                contract: root.contract
                                tone: AuroraChip.Error
                                text: roomText.blockedTag
                                Accessible.ignored: true
                            }
                            AuroraButton {
                                contract: root.contract
                                controlId: "room-unblock"
                                kind: AuroraButton.Quiet
                                compact: true
                                visible: known.blocked
                                text: roomText.unblock
                                Accessible.name: roomText.unblockName.arg(known.nickname)
                                onClicked: root.room.unblock(known.fingerprint)
                            }
                        }
                    }
                }
            }
        }

        // A guest, in two columns (one in a narrow window): who is in and the host's playlists, then the connection
        // and the guest's own music.
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: false
            Layout.leftMargin: root.ringBleed
            Layout.rightMargin: root.ringBleed
            visible: root.available && root.role === 2
            columns: root.compact ? 1 : 2
            columnSpacing: root.contract.spacingUnit * 2
            rowSpacing: root.contract.spacingUnit * 2

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: root.contract.spacingUnit * 2

                Loader {
                    Layout.fillWidth: true
                    active: root.available && root.role === 2
                    visible: active && root.room.members.count > 0
                    sourceComponent: membersCard
                }

                // S11.2: the host's playlists visible to the room, to add one track or a whole list. Each playlist
                // opens and closes on its own.
                RoomCard {
                    Layout.fillWidth: true
                    visible: root.hasCatalog
                    contract: root.contract
                    controlId: "room-catalog"
                    title: roomText.catalogTitle

                    AuroraNotice {
                        Layout.fillWidth: true
                        visible: root.hasCatalog && !root.room.canAddFromRoom && !root.room.canAddPlaylist
                        contract: root.contract
                        controlId: "room-catalog-no-permission"
                        tone: AuroraNotice.Info
                        title: roomText.catalogNoPermission
                    }
                    // One row per playlist, then one per track: rows the catalog keeps stay, with their keyboard focus.
                    Repeater {
                        model: root.catalog
                        delegate: Loader {
                            id: catalogRow
                            required property string kind
                            required property string playlistId
                            required property string entryId
                            required property string name
                            required property string title
                            required property string artist
                            required property int entryCount
                            readonly property string shownTitle: title.length > 0 ? title : roomText.untitled
                            readonly property bool isPlaylist: kind === "playlist"
                            readonly property bool open: !root.collapsedPlaylists[playlistId]
                            Layout.fillWidth: true
                            // The tracks of a closed playlist leave the page and the Tab order.
                            visible: isPlaylist || open
                            sourceComponent: isPlaylist ? catalogPlaylist : catalogEntry

                            Component {
                                id: catalogPlaylist
                                RowLayout {
                                    spacing: root.contract.spacingUnit
                                    AuroraIconButton {
                                        id: toggle
                                        // Qt 6.11 has no expanded state for screen readers: the toggle is a real
                                        // checkable button, checked while open, without drawing it pressed.
                                        readonly property bool expanded: catalogRow.open
                                        contract: root.contract
                                        controlId: "room-catalog-toggle"
                                        iconName: toggle.expanded ? "caret-down" : "caret-right"
                                        drawnSize: 32
                                        text: catalogRow.name
                                        checkable: true
                                        checked: toggle.expanded
                                        drawsChecked: false
                                        // Click, Enter and Space flip checked once by themselves; the binding holds,
                                        // so collapsedPlaylists stays the source of truth.
                                        onClicked: root.togglePlaylist(catalogRow.playlistId)
                                    }
                                    Text {
                                        objectName: "room-catalog-playlist-name"
                                        Layout.fillWidth: true
                                        text: catalogRow.name
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        font.family: root.contract.bodyFontFamily
                                        font.pixelSize: root.contract.typeBody
                                        font.weight: Font.DemiBold
                                        color: root.contract.textPrimaryColor
                                        Accessible.role: Accessible.Heading
                                        Accessible.name: text
                                    }
                                    AuroraButton {
                                        contract: root.contract
                                        controlId: "room-catalog-add-all"
                                        kind: AuroraButton.Tonal
                                        compact: true
                                        iconName: "plus"
                                        visible: root.available && root.role === 2 && root.room.canAddPlaylist
                                        enabled: catalogRow.entryCount > 0
                                        text: roomText.addAll
                                        Accessible.name: roomText.addAllName.arg(catalogRow.name)
                                        onClicked: root.room.roomAddPlaylist(catalogRow.playlistId)
                                    }
                                }
                            }
                            Component {
                                id: catalogEntry
                                RowLayout {
                                    objectName: "room-catalog-entry-" + catalogRow.entryId
                                    spacing: root.contract.spacingUnit
                                    Accessible.role: Accessible.ListItem
                                    Accessible.name: catalogRow.shownTitle
                                    Accessible.description: catalogRow.artist
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        // Under the playlist's name, past its toggle: the whole target, which the
                                        // icon button takes from the contract whatever its drawn size.
                                        Layout.leftMargin: root.contract.controlTargetMinimum + root.contract.spacingUnit
                                        spacing: 0
                                        Text {
                                            objectName: "room-catalog-entry-title"
                                            Layout.fillWidth: true
                                            text: catalogRow.shownTitle
                                            textFormat: Text.PlainText
                                            elide: Text.ElideRight
                                            font.family: root.contract.bodyFontFamily
                                            font.pixelSize: root.contract.typeBody
                                            color: root.contract.textPrimaryColor
                                            Accessible.ignored: true
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            visible: text.length > 0
                                            text: catalogRow.artist
                                            textFormat: Text.PlainText
                                            elide: Text.ElideRight
                                            font.family: root.contract.bodyFontFamily
                                            font.pixelSize: root.contract.typeCaption
                                            color: root.contract.textSecondaryColor
                                            Accessible.ignored: true
                                        }
                                    }
                                    AuroraIconButton {
                                        contract: root.contract
                                        controlId: "room-catalog-add"
                                        iconName: "plus"
                                        drawnSize: 32
                                        visible: root.available && root.role === 2 && root.room.canAddFromRoom
                                        text: roomText.addItemName.arg(catalogRow.shownTitle)
                                        onClicked: root.room.roomAddItem(catalogRow.entryId)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: root.compact
                Layout.preferredWidth: root.compact ? -1 : 330
                Layout.maximumWidth: root.compact ? Number.POSITIVE_INFINITY : 330
                Layout.alignment: Qt.AlignTop
                spacing: root.contract.spacingUnit * 2

                // How the room is going for this guest, and the sync offset of its sound.
                RoomCard {
                    Layout.fillWidth: true
                    contract: root.contract
                    controlId: "room-connection"
                    title: roomText.connectionTitle

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: root.contract.spacingUnit
                        // Hourglass while connecting or waiting, a warning while reconnecting, a check once in.
                        ShellIcon {
                            objectName: "room-guest-status-icon"
                            Layout.alignment: Qt.AlignTop
                            iconName: ["hourglass", "warning", "check-circle"][root.connectionLevel()]
                            color: [root.contract.textSecondaryColor, root.contract.warningColor, root.contract.successColor][root.connectionLevel()]
                        }
                        Text {
                            objectName: "room-guest-status"
                            Layout.fillWidth: true
                            text: root.guestStatus()
                            textFormat: Text.PlainText
                            wrapMode: Text.WordWrap
                            font.family: root.contract.bodyFontFamily
                            font.pixelSize: root.contract.typeBody
                            color: root.contract.textPrimaryColor
                            Accessible.role: Accessible.StaticText
                            Accessible.name: text
                        }
                    }
                    // S9.1: the output offset is a preference of the player; the Preferences page shows it too.
                    AuroraFieldLabel {
                        contract: root.contract
                        objectName: "room-guest-output-offset-label"
                        Layout.topMargin: root.contract.spacingUnit
                        visible: root.presenter !== null
                        text: roomText.outputOffset
                    }
                    AuroraStepper {
                        id: offsetStepper
                        visible: root.presenter !== null
                        contract: root.contract
                        controlId: "room-guest-output-offset"
                        label: roomText.outputOffset
                        description: roomText.outputOffsetHint
                        // In steps of 10 ms, as the Preferences page: a typed value could fall off the grid.
                        editable: false
                        stepSize: 10
                        from: root.presenter !== null ? root.presenter.roomOutputOffsetMinimumMs : 0
                        to: root.presenter !== null ? root.presenter.roomOutputOffsetMaximumMs : 0
                        value: root.presenter !== null ? root.presenter.roomOutputOffsetMs : 0
                        formatValue: milliseconds => roomText.outputOffsetText(milliseconds)
                        onValueModified: root.presenter.setRoomOutputOffsetMs(offsetStepper.value)
                    }
                    Text {
                        objectName: "room-guest-output-offset-hint"
                        Layout.fillWidth: true
                        visible: root.presenter !== null
                        text: roomText.outputOffsetHint
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        font.family: root.contract.bodyFontFamily
                        font.pixelSize: root.contract.typeCaption
                        color: root.contract.textSecondaryColor
                        Accessible.ignored: true
                    }
                }

                // S12.1: one of the guest's own audio files to the room's queue, with the permission. A track already
                // going up keeps the card, and its progress, even if the permission goes away meanwhile.
                RoomCard {
                    Layout.fillWidth: true
                    visible: root.available && root.role === 2 && (root.room.canUploadOwnTracks || root.room.uploading)
                    contract: root.contract
                    controlId: "room-own-music"
                    title: roomText.ownMusicTitle

                    AuroraButton {
                        visible: root.available && root.room.canUploadOwnTracks
                        contract: root.contract
                        controlId: "room-upload-own"
                        kind: AuroraButton.Tonal
                        iconName: "upload"
                        text: roomText.uploadOwn
                        Accessible.name: roomText.uploadOwnName
                        onClicked: {
                            if (root.available && root.role === 2)
                                root.room.roomUploadOwnTrack();
                        }
                    }
                    Text {
                        objectName: "room-uploading"
                        Layout.fillWidth: true
                        visible: root.available && root.room.uploading
                        text: roomText.uploading
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                        font.family: root.contract.bodyFontFamily
                        font.pixelSize: root.contract.typeCaption
                        color: root.contract.textSecondaryColor
                        Accessible.role: Accessible.StaticText
                        Accessible.name: text
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }

    // Everyone in the room, host first as the room sends it. Only the host sees the role chips and the ⋯.
    Component {
        id: membersCard
        MembersCard {}
    }
    // The offset follows the preference after a step too, when the Preferences page changes it.
    Connections {
        target: root.presenter
        function onRoomOutputOffsetMsChanged() {
            offsetStepper.value = root.presenter.roomOutputOffsetMs;
        }
    }
    component MembersCard: RoomCard {
        contract: root.contract
        controlId: "room-members"
        title: roomText.membersTitle

        // The ⋯ of a person, found by fingerprint in the rows of now.
        function actionsFor(fingerprint: string): Item {
            for (let index = 0; index < memberRows.count; ++index) {
                const row = memberRows.itemAt(index) as RoomMemberRow;
                if (row && row.fingerprint === fingerprint)
                    return row.actionsButton;
            }
            return null;
        }

        Repeater {
            id: memberRows
            model: root.available && root.role !== 0 ? root.room.members : null
            delegate: RoomMemberRow {
                id: member
                Layout.fillWidth: true
                contract: root.contract
                roleName: root.role === 1 ? (root.roleNamesByFingerprint[member.fingerprint] || "") : ""
                actionsShown: root.role === 1 && !member.isHost && !member.isSelf
                onActionsRequested: opener => root.openMemberDialog(member.fingerprint, member.nickname, opener)
            }
        }
    }

    // F1: the people in the room, watched for the person's dialog. The binding rebuilds this model on every arrival
    // and departure, so a removal, like a new sync difference, only schedules a look once the rebuild is over.
    Instantiator {
        id: membersWatch
        model: root.available && root.role === 1 ? root.room.members : null
        delegate: RoomMember {
            onHasSyncDriftChanged: Qt.callLater(root.checkDepartures)
            onSyncDriftMsChanged: Qt.callLater(root.checkDepartures)
        }
        onObjectRemoved: Qt.callLater(root.checkDepartures)
    }

    // One person in the room, as the person's dialog reads it.
    component RoomMember: QtObject {
        required property string fingerprint
        required property url avatarSource
        required property bool isHost
        required property bool isSelf
        required property bool hasSyncDrift
        required property int syncDriftMs
    }

    // S10.1: the known people of the host, watched for the role chips and for what Pessoas conhecidas shows.
    Instantiator {
        id: knownPeopleWatch
        model: root.available && root.role === 1 ? root.room.knownPeople : null
        delegate: KnownPerson {
            onFingerprintChanged: root.rememberKnownPeople()
            onRoleNameChanged: root.rememberKnownPeople()
            onPresentChanged: root.rememberKnownPeople()
            onBlockedChanged: root.rememberKnownPeople()
        }
        onObjectAdded: root.rememberKnownPeople()
        onObjectRemoved: root.rememberKnownPeople()
    }

    // One known person, as the role chips and Pessoas conhecidas read it.
    component KnownPerson: QtObject {
        required property string fingerprint
        required property string roleName
        required property bool present
        required property bool blocked
    }

    // FR-058: the one-time notice before the first room. Accepting opens the asked form; Voltar and Esc go back.
    AuroraDialog {
        id: privacyDialog
        contract: root.contract
        controlId: "room-privacy-notice"
        title: roomText.privacyTitle
        closable: false
        initialFocusItem: privacyAccept
        onClosed: {
            const target = root.pendingFocus === root.focusForm ? root.stepFocusTarget() : null;
            root.pendingFocus = root.focusNone;
            root.focusItem(target);
        }

        Text {
            objectName: "room-privacy-text"
            width: parent ? parent.width : implicitWidth
            text: roomText.privacyNotice
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeBody
            color: root.contract.textPrimaryColor
            Accessible.role: Accessible.StaticText
            Accessible.name: text
        }

        actions: [
            AuroraButton {
                contract: root.contract
                controlId: "room-privacy-back"
                kind: AuroraButton.Quiet
                text: roomText.back
                onClicked: privacyDialog.close()
            },
            AuroraButton {
                id: privacyAccept
                contract: root.contract
                controlId: "room-privacy-accept"
                kind: AuroraButton.Primary
                text: roomText.privacyAccept
                onClicked: root.acknowledgeNotice()
            }
        ]
    }

    // More actions of the host: edit the roles and, after the separator, cancel the invite (when it lasts until
    // cancelled) and close the room.
    AuroraMenu {
        id: hostMenu
        objectName: "room-host-menu"
        contract: root.contract
        // The room ended meanwhile: the start card takes the keyboard once the menu is gone. Editar cargos… and
        // Fechar sala… open their window only now, from the button the menu gave the keyboard back to.
        onClosed: {
            const next = root.nextPopup;
            root.nextPopup = root.nextPopupNone;
            if (root.role !== 1)
                Qt.callLater(root.focusFirst);
            else if (next === root.nextPopupRoles)
                root.openRolesDialog(hostMoreButton);
            else if (next === root.nextPopupClose)
                closeConfirmation.open();
            else if (next === root.nextPopupRevoke)
                root.askToRevoke(hostMoreButton);
        }

        AuroraMenuItem {
            contract: root.contract
            controlId: "room-host-menu-roles"
            iconName: "pencil"
            text: roomText.editRoles
            onTriggered: root.nextPopup = root.nextPopupRoles
        }
        AuroraMenuSeparator {
            objectName: "room-host-menu-separator"
            contract: root.contract
        }
        // Cancelling the invite ends the room too, so it asks first like Fechar sala…, with which it sits in the
        // danger group, never where the keyboard starts.
        AuroraMenuItem {
            contract: root.contract
            controlId: "room-host-menu-revoke"
            iconName: "prohibit"
            danger: true
            text: roomText.revoke
            visible: root.available && root.role === 1 && root.room.untilRevoked
            enabled: visible
            height: visible ? implicitHeight : 0
            onTriggered: root.nextPopup = root.nextPopupRevoke
        }
        AuroraMenuItem {
            contract: root.contract
            controlId: "room-host-menu-close"
            iconName: "close"
            danger: true
            text: roomText.closeRoomItem
            onTriggered: root.nextPopup = root.nextPopupClose
        }
    }

    // S10.1: the role and the permissions of one person. Expulsar and Expulsar e bloquear ask first, once the dialog
    // has closed.
    RoomMemberDialog {
        id: memberDialog
        contract: root.contract
        room: root.room
        // The keyboard goes back by fingerprint (the rows are rebuilt), never to an item kept from the opening.
        onAboutToShow: previousFocus = null
        onClosed: {
            const next = root.nextPopup;
            root.nextPopup = root.nextPopupNone;
            if (root.role !== 1) {
                Qt.callLater(root.focusFirst);
                return;
            }
            const confirmation = next === root.nextPopupKick ? kickConfirmation : (next === root.nextPopupBlock ? blockConfirmation : null);
            if (confirmation === null || !root.askAboutPerson(confirmation, memberDialog.fingerprint, memberDialog.nickname))
                root.focusOnPerson(memberDialog.fingerprint);
        }
        onKickRequested: root.nextPopup = root.nextPopupKick
        onBlockRequested: root.nextPopup = root.nextPopupBlock
    }

    // Comportamento novo 6: Expulsar, Expulsar e bloquear, Cancelar convite and Fechar sala ask first. A confirmation
    // answers once, and only while it stands: armed when it opens, disarmed by any way it closes (fade-out included)
    // and by the answer.
    component RoomConfirmation: AuroraConfirmDialog {
        property bool armed: false
        contract: root.contract
        destructive: true
        // The keyboard goes back by fingerprint or to Mais ações, never to an item kept from the opening.
        onAboutToShow: {
            previousFocus = null;
            armed = true;
        }
        onAboutToHide: armed = false
        // True once, for the answer to a confirmation still standing.
        function takeAnswer(): bool {
            const standing = armed;
            armed = false;
            return standing;
        }
    }
    // A person's confirmation keeps who it is about by fingerprint and closes when that person leaves or the room is
    // no longer hosted.
    component PersonConfirmation: RoomConfirmation {
        property string fingerprint: ""
        property string nickname: ""
        confirmEnabled: root.role === 1 && root.memberPresent(fingerprint)
        onClosed: root.focusAfterPersonConfirmation(fingerprint)
    }
    PersonConfirmation {
        id: kickConfirmation
        controlId: "room-kick-confirmation"
        question: roomText.kickTitle.arg(kickConfirmation.nickname)
        consequence: roomText.kickAdvice.arg(kickConfirmation.nickname)
        confirmText: roomText.kick
        onConfirmed: {
            if (!kickConfirmation.takeAnswer() || !root.stillHosting(kickConfirmation.fingerprint))
                return;
            // Refused, the person stays: the keyboard goes back to the person's ⋯.
            root.pendingFocus = root.room.kick(kickConfirmation.fingerprint) ? root.focusNextPerson : root.focusNone;
        }
    }
    PersonConfirmation {
        id: blockConfirmation
        controlId: "room-block-confirmation"
        question: roomText.blockTitle.arg(blockConfirmation.nickname)
        consequence: roomText.blockAdvice.arg(blockConfirmation.nickname)
        confirmText: roomText.block
        onConfirmed: {
            if (!blockConfirmation.takeAnswer() || !root.stillHosting(blockConfirmation.fingerprint))
                return;
            // Refused, the person stays: the keyboard goes back to the person's ⋯.
            root.pendingFocus = root.room.block(blockConfirmation.fingerprint) ? root.focusNextPerson : root.focusNone;
        }
    }
    // Ending the room. Confirmed: the start card, once the room is gone. Cancelled: back to the button that asked.
    component EndRoomConfirmation: RoomConfirmation {
        property Item askedFrom: hostMoreButton
        confirmEnabled: root.role === 1
        function takeEnding(): bool {
            if (!takeAnswer() || !root.available || root.role !== 1)
                return false;
            root.pendingFocus = root.focusStart;
            return true;
        }
        onClosed: {
            const next = root.pendingFocus;
            root.pendingFocus = root.focusNone;
            if (root.role !== 1 || next === root.focusStart)
                Qt.callLater(root.focusFirst);
            else
                root.focusItem(askedFrom);
        }
    }
    EndRoomConfirmation {
        id: closeConfirmation
        controlId: "room-close-confirmation"
        question: roomText.closeRoomTitle
        consequence: roomText.closeRoomAdvice
        confirmText: roomText.close
        onConfirmed: {
            if (closeConfirmation.takeEnding())
                root.room.closeRoom();
        }
    }
    EndRoomConfirmation {
        id: revokeConfirmation
        controlId: "room-revoke-confirmation"
        question: roomText.revokeTitle
        consequence: roomText.revokeAdvice
        confirmText: roomText.revoke
        onConfirmed: {
            if (revokeConfirmation.takeEnding())
                root.room.revoke();
        }
    }

    // S10.1: the roles of the host, in their own window.
    RoomRolesDialog {
        id: rolesDialog
        contract: root.contract
        room: root.room
        compact: root.compact
        onClosed: {
            if (root.role !== 1)
                Qt.callLater(root.focusFirst);
        }
    }
}
