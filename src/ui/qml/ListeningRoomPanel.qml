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
    // Where the keyboard goes once the privacy notice has closed: nowhere new (the notice gives it back to
    // its opener) or the first field of the form the notice opened. A literal would be visible text to the catalog check.
    readonly property int focusAfterNoticeNone: 0
    readonly property int focusAfterNoticeForm: 1
    property int pendingFocus: focusAfterNoticeNone
    property bool linkCopied: false
    readonly property real ringBleed: 2 + contract.focusRingWidth
    // The form is 400 px beside the start card, or the page width under it. It comes from the page, never from the
    // card: the duration wraps inside the card, and a width read back from the card would loop through the layout.
    readonly property real formWidth: compact ? width - 2 * ringBleed : 400
    // The privacy notice and the per-person menu hold the keyboard while they are open.
    blockingUiOpen: privacyDialog.visible || memberMenu.opened
    // S11.2: a guest's view of the host's playlists visible to the room.
    readonly property var catalog: available && role === 2 ? room.catalog : null
    readonly property bool hasCatalog: !!catalog && catalog.count > 0
    embedded: true
    padding: 0
    focus: true
    onSurfaceOpened: {
        if (role === 0)
            step = startStep;
        Qt.callLater(root.focusFirst);
    }
    onAboutToHide: {
        pendingFocus = focusAfterNoticeNone;
        privacyDialog.close();
    }
    onRoleChanged: {
        linkCopied = false;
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
        pendingFocus = focusAfterNoticeForm;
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
        }

        AuroraEmptyState {
            Layout.fillWidth: true
            Layout.topMargin: root.contract.spacingUnit * 4
            Layout.leftMargin: root.ringBleed
            Layout.rightMargin: root.ringBleed
            visible: !root.available
            contract: root.contract
            controlId: "room-unavailable"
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

                Text {
                    objectName: "room-capacity-label"
                    Layout.fillWidth: true
                    text: roomText.capacity
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    font.family: root.contract.bodyFontFamily
                    font.pixelSize: root.contract.typeCaption
                    font.weight: Font.DemiBold
                    color: root.contract.textPrimaryColor
                    Accessible.ignored: true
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
                Text {
                    objectName: "room-duration-label"
                    Layout.fillWidth: true
                    Layout.topMargin: root.contract.spacingUnit
                    text: roomText.duration
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    font.family: root.contract.bodyFontFamily
                    font.pixelSize: root.contract.typeCaption
                    font.weight: Font.DemiBold
                    color: root.contract.textPrimaryColor
                    Accessible.ignored: true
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

                Text {
                    objectName: "room-link-field-label"
                    Layout.fillWidth: true
                    text: roomText.linkField
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    font.family: root.contract.bodyFontFamily
                    font.pixelSize: root.contract.typeCaption
                    font.weight: Font.DemiBold
                    color: root.contract.textPrimaryColor
                    Accessible.ignored: true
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

        // Hosting: the invite, who is in and who asks to come in.
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.available && root.role === 1
            spacing: root.contract.spacingUnit * 2
            Text {
                text: roomText.inviteTitle
                textFormat: Text.PlainText
                font.family: root.contract.headingFontFamily
                font.pixelSize: root.contract.typeSection
                color: root.contract.textPrimaryColor
            }
            Text {
                objectName: "room-invite-link"
                Layout.fillWidth: true
                text: root.available ? root.room.inviteLink : ""
                textFormat: Text.PlainText
                wrapMode: Text.WrapAnywhere
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeBody
                color: root.contract.textPrimaryColor
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            Text {
                Layout.fillWidth: true
                text: root.available ? roomText.hostCapacity.arg(root.room.maxListeners) : ""
                textFormat: Text.PlainText
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeCaption
                color: root.contract.textSecondaryColor
            }
            RowLayout {
                spacing: root.contract.spacingUnit
                AccessibleTransportButton {
                    id: copyButton
                    objectName: "room-copy-link"
                    contract: root.contract
                    primary: true
                    text: roomText.copyLink
                    onClicked: root.linkCopied = root.room.copyLink()
                }
                AccessibleTransportButton {
                    objectName: "room-revoke"
                    contract: root.contract
                    visible: root.available && root.room.untilRevoked
                    text: roomText.revoke
                    onClicked: root.room.revoke()
                }
                // Until the host menu arrives, this button carries the id of the menu item that replaces it.
                AccessibleTransportButton {
                    objectName: "room-host-menu-close"
                    contract: root.contract
                    flat: true
                    iconName: "close"
                    iconWithText: true
                    text: roomText.close
                    onClicked: root.room.closeRoom()
                }
            }
            Text {
                objectName: "room-link-copied"
                visible: root.linkCopied
                text: roomText.linkCopied
                textFormat: Text.PlainText
                font.family: root.contract.bodyFontFamily
                font.pixelSize: root.contract.typeCaption
                color: root.contract.textSecondaryColor
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            Text {
                visible: root.available && root.room.pendingRequests.count > 0
                text: roomText.requestsTitle
                textFormat: Text.PlainText
                font.family: root.contract.headingFontFamily
                font.pixelSize: root.contract.typeSection
                color: root.contract.textPrimaryColor
            }
            Repeater {
                model: root.available ? root.room.pendingRequests : null
                delegate: RowLayout {
                    id: request
                    required property string fingerprint
                    required property string nickname
                    required property url avatarSource
                    Layout.fillWidth: true
                    spacing: root.contract.spacingUnit
                    ListenerAvatar {
                        source: request.avatarSource
                        size: 32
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
                    AccessibleTransportButton {
                        objectName: "room-approve"
                        contract: root.contract
                        primary: true
                        text: roomText.approve
                        accessibleName: roomText.approveName.arg(request.nickname)
                        onClicked: root.room.approve(request.fingerprint)
                    }
                    AccessibleTransportButton {
                        objectName: "room-reject"
                        contract: root.contract
                        text: roomText.reject
                        accessibleName: roomText.rejectName.arg(request.nickname)
                        onClicked: root.room.reject(request.fingerprint)
                    }
                }
            }

            // S10.1: roles, then everyone the host knows (blocked people can be let back in).
            RoomRolesEditor {
                objectName: "room-roles-editor"
                Layout.fillWidth: true
                contract: root.contract
                room: root.room
            }
            Text {
                visible: root.available && root.room.knownPeople.count > 0
                text: roomText.knownTitle
                textFormat: Text.PlainText
                font.family: root.contract.headingFontFamily
                font.pixelSize: root.contract.typeSection
                color: root.contract.textPrimaryColor
            }
            Repeater {
                model: root.available && root.role === 1 ? root.room.knownPeople : null
                delegate: RowLayout {
                    id: known
                    required property string fingerprint
                    required property string nickname
                    required property url avatarSource
                    required property string roleName
                    required property bool blocked
                    Layout.fillWidth: true
                    spacing: root.contract.spacingUnit
                    Accessible.role: Accessible.ListItem
                    Accessible.name: knownName.text
                    Accessible.description: roomText.knownRole.arg(known.roleName)
                    ListenerAvatar {
                        source: known.avatarSource
                        size: 32
                    }
                    Text {
                        id: knownName
                        objectName: "room-known-name"
                        Layout.fillWidth: true
                        text: known.nickname + (known.blocked ? " · " + roomText.blockedTag : "")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.family: root.contract.bodyFontFamily
                        font.pixelSize: root.contract.typeBody
                        color: root.contract.textPrimaryColor
                    }
                    Text {
                        text: roomText.knownRole.arg(known.roleName)
                        textFormat: Text.PlainText
                        font.family: root.contract.bodyFontFamily
                        font.pixelSize: root.contract.typeCaption
                        color: root.contract.textSecondaryColor
                    }
                    AccessibleTransportButton {
                        objectName: "room-unblock"
                        visible: known.blocked
                        contract: root.contract
                        text: roomText.unblock
                        accessibleName: roomText.unblockName.arg(known.nickname)
                        onClicked: root.room.unblock(known.fingerprint)
                    }
                }
            }
        }

        // A guest: how the room is going, and the way out.
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.available && root.role === 2
            spacing: root.contract.spacingUnit * 2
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
            // S12.1: one of the guest's own audio files to the room's queue.
            AccessibleTransportButton {
                objectName: "room-upload-own"
                visible: root.available && root.room.canUploadOwnTracks
                contract: root.contract
                iconName: "plus"
                iconWithText: true
                text: roomText.uploadOwn
                accessibleName: roomText.uploadOwnName
                onClicked: root.room.roomUploadOwnTrack()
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
            AccessibleTransportButton {
                id: leaveButton
                objectName: "room-leave"
                contract: root.contract
                iconName: "close"
                iconWithText: true
                text: roomText.leave
                onClicked: root.room.leave()
            }
            RoomOutputOffsetField {
                Layout.fillWidth: true
                visible: root.presenter !== null
                contract: root.contract
                controlId: "room-guest-output-offset"
                label: roomText.outputOffset
                hint: roomText.outputOffsetHint
                valueFormat: roomText.outputOffsetValue
                value: root.presenter !== null ? root.presenter.roomOutputOffsetMs : 0
                minimum: root.presenter !== null ? root.presenter.roomOutputOffsetMinimumMs : 0
                maximum: root.presenter !== null ? root.presenter.roomOutputOffsetMaximumMs : 0
                onValueEdited: value => root.presenter.setRoomOutputOffsetMs(value)
            }
        }

        // Everyone in the room, host first as the room sends it.
        Text {
            visible: root.available && root.role !== 0 && root.room.members.count > 0
            text: roomText.membersTitle
            textFormat: Text.PlainText
            font.family: root.contract.headingFontFamily
            font.pixelSize: root.contract.typeSection
            color: root.contract.textPrimaryColor
        }
        Repeater {
            model: root.available && root.role !== 0 ? root.room.members : null
            delegate: RowLayout {
                id: member
                required property string fingerprint
                required property string nickname
                required property url avatarSource
                required property bool isHost
                required property bool isSelf
                required property bool hasSyncDrift
                required property int syncDriftMs
                Layout.fillWidth: true
                spacing: root.contract.spacingUnit
                Accessible.role: Accessible.ListItem
                Accessible.name: memberName.text
                Accessible.description: member.hasSyncDrift ? memberDrift.text : ""
                ListenerAvatar {
                    source: member.avatarSource
                    size: 32
                }
                Text {
                    id: memberName
                    objectName: "room-member-name"
                    Layout.fillWidth: true
                    text: member.nickname + (member.isHost ? " · " + roomText.hostTag : "") + (member.isSelf ? " · " + roomText.selfTag : "")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: root.contract.bodyFontFamily
                    font.pixelSize: root.contract.typeBody
                    color: root.contract.textPrimaryColor
                }
                Text {
                    id: memberDrift
                    objectName: "room-member-sync-drift"
                    visible: member.hasSyncDrift
                    text: roomText.syncDrift.arg(member.syncDriftMs > 0 ? "+" + member.syncDriftMs : member.syncDriftMs)
                    textFormat: Text.PlainText
                    font.family: root.contract.bodyFontFamily
                    font.pixelSize: root.contract.typeBody
                    color: root.contract.textSecondaryColor
                }
                AccessibleTransportButton {
                    id: memberActions
                    objectName: "room-member-actions"
                    visible: root.role === 1 && !member.isHost && !member.isSelf
                    contract: root.contract
                    flat: true
                    text: roomText.memberActions
                    accessibleName: roomText.memberActionsName.arg(member.nickname)
                    onClicked: memberMenu.openFor(member.fingerprint, member.nickname, memberActions)
                }
            }
        }

        // S11.2, a guest: the host's playlists visible to the room, to add one track or a whole list.
        Text {
            objectName: "room-catalog-title"
            visible: root.hasCatalog
            text: roomText.catalogTitle
            textFormat: Text.PlainText
            font.family: root.contract.headingFontFamily
            font.pixelSize: root.contract.typeSection
            color: root.contract.textPrimaryColor
        }
        Text {
            objectName: "room-catalog-no-permission"
            Layout.fillWidth: true
            visible: root.hasCatalog && !root.room.canAddFromRoom && !root.room.canAddPlaylist
            text: roomText.catalogNoPermission
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            color: root.contract.textSecondaryColor
            Accessible.role: Accessible.StaticText
            Accessible.name: text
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
                Layout.fillWidth: true
                sourceComponent: kind === "playlist" ? catalogPlaylist : catalogEntry

                Component {
                    id: catalogPlaylist
                    RowLayout {
                        spacing: root.contract.spacingUnit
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
                        AccessibleTransportButton {
                            objectName: "room-catalog-add-all"
                            visible: root.room.canAddPlaylist
                            enabled: catalogRow.entryCount > 0
                            contract: root.contract
                            text: roomText.addAll
                            accessibleName: roomText.addAllName.arg(catalogRow.name)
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
                        AccessibleTransportButton {
                            objectName: "room-catalog-add"
                            visible: root.room.canAddFromRoom
                            contract: root.contract
                            flat: true
                            text: roomText.addItem
                            accessibleName: roomText.addItemName.arg(catalogRow.shownTitle)
                            onClicked: root.room.roomAddItem(catalogRow.entryId)
                        }
                    }
                }
            }
        }
        Item {
            Layout.fillHeight: true
        }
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
            const target = root.pendingFocus === root.focusAfterNoticeForm ? root.stepFocusTarget() : null;
            root.pendingFocus = root.focusAfterNoticeNone;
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

    RoomMemberMenu {
        id: memberMenu
        contract: root.contract
        room: root.room
    }
}
