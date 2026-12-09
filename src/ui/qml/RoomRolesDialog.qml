pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// S10.1: the host's roles in their own window. The list of roles (with how many people have each) and the field
// for a new one sit on the left, above in a narrow window; the chosen role is edited on the right: its name, one
// switch per permission and Excluir cargo. The invite's initial role is chosen at the top and cannot be removed.
AuroraDialog {
    id: dialog

    property var room: null
    // One column in a narrow window: the list goes above the editor.
    property bool compact: false
    // Who opened the window: the keyboard goes back there when it closes.
    property Item opener: null
    property int selectedRoleId: -1
    property string message: ""
    // The roles as plain values. The binding's model resets on every change, so the editor reads these, which
    // stay put while the model is rebuilt.
    property var roleList: []
    // A name just sent to the binding: Enter also ends the editing, and the same name is not sent twice.
    property string renamedTo: ""
    readonly property bool available: room !== null && room.available && room.role === 1
    readonly property var selectedRole: roleList.find(role => role.roleId === dialog.selectedRoleId) || null
    readonly property string selectedName: selectedRole !== null ? selectedRole.name : ""
    readonly property int selectedPermissions: selectedRole !== null ? selectedRole.permissions : 0
    readonly property bool selectedIsInitial: available && selectedRole !== null && room.initialRoleId === selectedRoleId
    readonly property int initialIndex: available && initialChoice.count > 0 ? initialChoice.indexOfValue(room.initialRoleId) : -1
    readonly property real bodyWidth: width - 2 * margin

    controlId: "room-roles-dialog"
    title: roomText.rolesWindowTitle
    preferredWidth: 720
    initialFocusItem: initialChoice

    RoomText {
        id: roomText
    }
    NavigationText {
        id: navigationText
    }

    onAboutToShow: {
        previousFocus = opener;
        say("");
        newRoleName.text = "";
        rebuildRoles();
        selectedRoleId = available ? room.initialRoleId : -1;
        ensureSelection();
    }

    function say(text: string) {
        message = text;
    }
    function rememberRoles() {
        Qt.callLater(dialog.rebuildRoles);
    }
    function rebuildRoles() {
        const list = [];
        for (let index = 0; index < rolesWatch.count; ++index) {
            const role = rolesWatch.objectAt(index) as RoleEntry;
            if (role)
                list.push({
                    roleId: role.roleId,
                    name: role.name,
                    permissions: role.permissions
                });
        }
        roleList = list;
        renamedTo = "";
        ensureSelection();
    }
    // The chosen role went away: the initial role, or the first one, takes its place.
    function ensureSelection() {
        if (roleList.length === 0 || selectedRole !== null)
            return;
        const initial = available ? roleList.find(role => role.roleId === dialog.room.initialRoleId) : undefined;
        selectedRoleId = initial ? initial.roleId : roleList[0].roleId;
    }
    function chooseRole(roleId: int) {
        selectedRoleId = roleId;
        renamedTo = "";
    }
    function focusChosenRole() {
        for (let index = 0; index < rolesRepeater.count; ++index) {
            const button = rolesRepeater.itemAt(index) as RoleButton;
            if (button && button.roleId === selectedRoleId) {
                button.forceActiveFocus(Qt.TabFocusReason);
                return;
            }
        }
    }
    function setInitialRole(index: int) {
        if (available && room.setInitialRole(initialChoice.valueAt(index)))
            say("");
        // The choice writes currentIndex itself and breaks the binding, so bind it again to follow the room.
        initialChoice.currentIndex = Qt.binding(() => dialog.initialIndex);
    }
    function createRole() {
        const name = newRoleName.text.trim();
        if (!available || name.length === 0)
            return;
        const roleId = room.createRole(name, 0);
        if (roleId > 0) {
            newRoleName.text = "";
            say("");
            chooseRole(roleId);
        } else {
            say(roomText.roleRefused);
        }
    }
    function commitName() {
        const next = nameField.text.trim();
        if (!available || selectedRole === null || next === selectedName || next === renamedTo)
            return;
        if (room.renameRole(selectedRoleId, next)) {
            renamedTo = next;
            say("");
        } else {
            say(roomText.roleRefused);
            nameField.text = Qt.binding(() => dialog.selectedName);
        }
    }
    function permissionAllowed(permission: int): bool {
        return (selectedPermissions & (1 << permission)) !== 0;
    }
    function setPermission(permission: int, allowed: bool): bool {
        return available && selectedRole !== null && room.setRolePermission(selectedRoleId, permission, allowed);
    }
    function removeRole() {
        if (!available || selectedRole === null || selectedIsInitial)
            return;
        const result = room.removeRole(selectedRoleId);
        if (result === 1) {
            say(roomText.chooseAnotherInitialRole);
        } else if (result === 2) {
            say(roomText.roleRefused);
        } else {
            say("");
            // The button goes with its role: the keyboard moves to the role now chosen.
            Qt.callLater(dialog.focusChosenRole);
        }
    }

    // The roles, watched as values (see roleList).
    Instantiator {
        id: rolesWatch
        model: dialog.available ? dialog.room.roles : null
        delegate: RoleEntry {
            onNameChanged: dialog.rebuildRoles()
            onPermissionsChanged: dialog.rebuildRoles()
        }
        onObjectAdded: dialog.rememberRoles()
        onObjectRemoved: dialog.rememberRoles()
    }
    // A reset of the roles leaves the choice of the initial role where the binding says.
    Connections {
        target: dialog.available ? dialog.room.roles : null
        ignoreUnknownSignals: true
        function onModelReset() {
            initialChoice.currentIndex = Qt.binding(() => dialog.initialIndex);
        }
    }

    ColumnLayout {
        width: parent ? parent.width : implicitWidth
        spacing: 12

        Text {
            objectName: "room-roles-hint"
            Layout.fillWidth: true
            text: roomText.rolesHint
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: dialog.contract.bodyFontFamily
            font.pixelSize: dialog.contract.typeBody
            color: dialog.contract.textSecondaryColor
        }
        AuroraFieldLabel {
            contract: dialog.contract
            objectName: "room-initial-role-label"
            text: roomText.initialRole
        }
        AuroraSelect {
            id: initialChoice
            Layout.fillWidth: true
            Layout.maximumWidth: 320
            contract: dialog.contract
            controlId: "room-initial-role"
            label: roomText.initialRole
            model: dialog.available ? dialog.room.roles : null
            textRole: "name"
            valueRole: "roleId"
            currentIndex: dialog.initialIndex
            onActivated: index => dialog.setInitialRole(index)
        }
        AuroraFeedback {
            objectName: "room-roles-message"
            contract: dialog.contract
            tone: AuroraFeedback.Error
            text: dialog.message
            maximumWidth: dialog.bodyWidth
            Accessible.role: Accessible.AlertMessage
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.topMargin: 8
            columns: dialog.compact ? 1 : 2
            columnSpacing: 24
            rowSpacing: 16

            // The roles, then a new one.
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: dialog.compact
                Layout.preferredWidth: dialog.compact ? -1 : 200
                Layout.maximumWidth: dialog.compact ? Number.POSITIVE_INFINITY : 200
                spacing: 12

                ColumnLayout {
                    objectName: "room-roles-list"
                    Layout.fillWidth: true
                    spacing: 4
                    Accessible.role: Accessible.List
                    Accessible.name: roomText.rolesTitle
                    Repeater {
                        id: rolesRepeater
                        model: dialog.available ? dialog.room.roles : null
                        delegate: RoleButton {}
                    }
                }
                AuroraFieldLabel {
                    contract: dialog.contract
                    objectName: "room-new-role-name-label"
                    Layout.topMargin: 4
                    text: roomText.newRoleName
                }
                AuroraTextField {
                    id: newRoleName
                    Layout.fillWidth: true
                    contract: dialog.contract
                    controlId: "room-new-role-name"
                    label: roomText.newRoleName
                    placeholderText: roomText.newRolePlaceholder
                    maximumLength: 64
                    onAccepted: dialog.createRole()
                }
                AuroraButton {
                    contract: dialog.contract
                    controlId: "room-create-role"
                    kind: AuroraButton.Quiet
                    iconName: "plus"
                    enabled: newRoleName.text.trim().length > 0
                    text: roomText.createRole
                    onClicked: dialog.createRole()
                }
            }

            // The chosen role.
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: true
                visible: dialog.selectedRole !== null
                spacing: 12

                AuroraFieldLabel {
                    contract: dialog.contract
                    objectName: "room-role-name-label"
                    text: roomText.roleNameField.arg(dialog.selectedName)
                }
                AuroraTextField {
                    id: nameField
                    Layout.fillWidth: true
                    contract: dialog.contract
                    controlId: "room-role-name"
                    label: roomText.roleNameField.arg(dialog.selectedName)
                    text: dialog.selectedName
                    maximumLength: 64
                    onAccepted: dialog.commitName()
                    // Esc gives up the name being typed: the dialog closes without renaming the role.
                    onEscapePressed: nameField.text = Qt.binding(() => dialog.selectedName)
                }
                Connections {
                    target: nameField.input
                    function onEditingFinished() {
                        dialog.commitName();
                    }
                }
                Repeater {
                    // Only the permissions that exist: Adicionar do YouTube stays reserved.
                    model: dialog.available ? dialog.room.offeredPermissionCount : 0
                    delegate: RowLayout {
                        id: permissionRow
                        required property int index
                        Layout.fillWidth: true
                        spacing: 12
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                objectName: "room-role-permission-" + permissionRow.index + "-label"
                                Layout.fillWidth: true
                                text: roomText.permissionName(permissionRow.index)
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                font.family: dialog.contract.bodyFontFamily
                                font.pixelSize: dialog.contract.typeBody
                                color: dialog.contract.textPrimaryColor
                                Accessible.ignored: true
                            }
                            Text {
                                objectName: "room-role-permission-" + permissionRow.index + "-description"
                                Layout.fillWidth: true
                                text: roomText.permissionDescription(permissionRow.index)
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                font.family: dialog.contract.bodyFontFamily
                                font.pixelSize: dialog.contract.typeCaption
                                color: dialog.contract.textSecondaryColor
                                Accessible.ignored: true
                            }
                        }
                        AuroraSwitch {
                            id: permissionSwitch
                            Layout.alignment: Qt.AlignVCenter
                            contract: dialog.contract
                            controlId: "room-role-permission-" + permissionRow.index
                            label: navigationText.fillTwo(roomText.permissionForRole, roomText.permissionName(permissionRow.index), dialog.selectedName)
                            description: roomText.permissionDescription(permissionRow.index)
                            onToggled: {
                                // The role decides what is shown: a refused change goes back.
                                if (!dialog.setPermission(permissionRow.index, permissionSwitch.checked))
                                    permissionSwitch.checked = dialog.permissionAllowed(permissionRow.index);
                            }
                            Binding on checked {
                                value: dialog.permissionAllowed(permissionRow.index)
                            }
                        }
                    }
                }
                AuroraButton {
                    contract: dialog.contract
                    controlId: "room-role-remove"
                    kind: AuroraButton.Danger
                    iconName: "trash"
                    enabled: !dialog.selectedIsInitial
                    text: roomText.removeRole
                    description: dialog.selectedIsInitial ? roomText.chooseAnotherInitialRole : ""
                    Accessible.name: roomText.removeRoleName.arg(dialog.selectedName)
                    onClicked: dialog.removeRole()
                }
            }
        }
    }

    // One role of the binding, as a value the editor keeps across model resets.
    component RoleEntry: QtObject {
        required property int roleId
        required property string name
        required property int permissions
    }

    // One role in the list: its name and how many people have it; the chosen one is marked.
    component RoleButton: AbstractButton {
        id: roleButton
        required property int roleId
        required property string name
        required property int holders

        objectName: "room-role-" + roleId
        Layout.fillWidth: true
        checked: roleId === dialog.selectedRoleId
        activeFocusOnTab: true
        hoverEnabled: true
        implicitWidth: roleLabels.implicitWidth + leftPadding + rightPadding
        implicitHeight: Math.max(dialog.contract.controlTargetMinimum, roleLabels.implicitHeight + topPadding + bottomPadding)
        leftPadding: 12
        rightPadding: 12
        topPadding: 6
        bottomPadding: 6
        opacity: roleInteraction.opacity
        Accessible.role: Accessible.RadioButton
        Accessible.name: name
        Accessible.description: roomText.roleHolders(holders)
        Accessible.checkable: true
        Accessible.checked: checked
        Accessible.focusable: enabled
        Accessible.focused: activeFocus
        Accessible.onPressAction: roleButton.click()
        Keys.onReturnPressed: roleButton.click()
        Keys.onEnterPressed: roleButton.click()
        onClicked: dialog.chooseRole(roleId)

        background: Rectangle {
            radius: dialog.contract.radiusControl
            color: dialog.contract.highContrast ? dialog.contract.canvasColor : (roleButton.checked ? dialog.contract.selectionColor : (roleButton.hovered || roleButton.down ? dialog.contract.hoverColor : "transparent"))
            border.width: dialog.contract.highContrast && roleButton.checked ? 2 : 0
            border.color: dialog.contract.accentColor
        }
        contentItem: ColumnLayout {
            id: roleLabels
            spacing: 0
            Text {
                Layout.fillWidth: true
                text: roleButton.name
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: dialog.contract.bodyFontFamily
                font.pixelSize: dialog.contract.typeBody
                font.weight: roleButton.checked ? Font.DemiBold : Font.Normal
                color: dialog.contract.textPrimaryColor
                Accessible.ignored: true
            }
            Text {
                Layout.fillWidth: true
                text: roomText.roleHolders(roleButton.holders)
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: dialog.contract.bodyFontFamily
                font.pixelSize: dialog.contract.typeCaption
                color: dialog.contract.textSecondaryColor
                Accessible.ignored: true
            }
        }

        AuroraFocusRing {
            target: roleButton
            contract: dialog.contract
            targetRadius: dialog.contract.radiusControl
        }
        AuroraInteraction {
            id: roleInteraction
            contract: dialog.contract
            enabled: roleButton.enabled
            hovered: roleButton.hovered
            pressed: roleButton.down
        }
    }
}
