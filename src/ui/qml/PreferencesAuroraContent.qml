pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// The Aurora Settings page: editorial header, a column of tabs and one section card at a time.
// PreferencesPanel keeps the state and the rules; this item draws them and answers the calls the
// panel makes through its content facade (focusFirst, nicknameText and kin).
// The General section is the Aurora one. Playback, Appearance, Downloads and Profile are, for now,
// copies of the sections of PreferencesLegacyContent as the inline page drew them; each one is
// rewritten in its own task of the redesign.
ColumnLayout {
    id: root

    required property var panel
    // The facade the panel reads; every Settings content answers the same names.
    readonly property bool aurora: true
    readonly property bool popupOpen: false
    readonly property bool changeDownloadDirectoryEnabled: changeDownloadDirectoryButton.enabled
    readonly property Item defaultAppsSettingsFeedbackItem: defaultAppsSettingsFeedback
    property alias nicknameText: profileNicknameField.text

    // Room for the focus ring of the controls at the edges: the page viewport clips what passes it.
    readonly property real ringBleed: 2 + root.panel.contract.focusRingWidth
    // The tabs in section order; a hidden tab is skipped by the arrows.
    readonly property var tabs: [generalTab, playbackTab, appearanceTab, downloadsTab, profileTab]
    readonly property var sections: [generalSection, playbackSection, appearanceSection, downloadsSection, profileSection]

    objectName: "preferences-aurora-content"
    spacing: root.panel.compact ? 16 : 24

    function focusFirst() {
        const tab = root.tabs[root.panel.section];
        (tab && tab.visible ? tab : generalTab).forceActiveFocus(Qt.TabFocusReason);
    }
    function focusDownloadDirectoryButton() {
        const target = changeDownloadDirectoryButton.enabled ? changeDownloadDirectoryButton : downloadsTab;
        target.forceActiveFocus(Qt.TabFocusReason);
    }
    function focusCustomAvatarButton() {
        customAvatarButton.forceActiveFocus(Qt.TabFocusReason);
    }
    function resetSecondsDrafts() {
        backwardField.resetDraft();
        forwardField.resetDraft();
    }
    // The arrows move to the next visible tab and choose its section, keeping the focus in the column.
    function moveTab(from, step) {
        const shown = root.tabs.filter(tab => tab.visible);
        const target = shown[shown.indexOf(from) + step];
        if (!target)
            return;
        target.forceActiveFocus(Qt.TabFocusReason);
        root.panel.section = root.tabs.indexOf(target);
    }

    NavigationText {
        id: navigationLabels
    }
    PreferencesText {
        id: labels
    }
    ProfileText {
        id: profileLabels
    }
    PageHeader {
        Layout.fillWidth: true
        Layout.topMargin: root.ringBleed
        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        contract: root.panel.contract
        eyebrow: navigationLabels.settingsEyebrow
        title: navigationLabels.settings
        description: navigationLabels.settingsDescription
        titleOnly: root.panel.compact
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: root.ringBleed
        Layout.rightMargin: root.ringBleed
        Layout.bottomMargin: root.ringBleed
        Layout.alignment: Qt.AlignTop
        spacing: root.panel.compact ? 16 : 24

        ColumnLayout {
            objectName: "preferences-tabs"
            Layout.preferredWidth: root.panel.compact ? 160 : 200
            Layout.maximumWidth: Layout.preferredWidth
            Layout.alignment: Qt.AlignTop
            spacing: 4

            PreferencesTabButton {
                id: generalTab
                Layout.fillWidth: true
                contract: root.panel.contract
                controlId: "preferences-general"
                iconName: "sliders"
                text: root.panel.contract.sectionGeneral
                checked: root.panel.section === 0
                onClicked: root.panel.section = 0
                onMoveRequested: step => root.moveTab(generalTab, step)
            }
            PreferencesTabButton {
                id: playbackTab
                Layout.fillWidth: true
                contract: root.panel.contract
                controlId: "preferences-playback"
                iconName: "play"
                text: root.panel.contract.sectionPlayback
                checked: root.panel.section === 1
                onClicked: root.panel.section = 1
                onMoveRequested: step => root.moveTab(playbackTab, step)
            }
            PreferencesTabButton {
                id: appearanceTab
                Layout.fillWidth: true
                contract: root.panel.contract
                controlId: "preferences-appearance"
                iconName: "sun"
                text: root.panel.contract.sectionAppearance
                checked: root.panel.section === 2
                onClicked: root.panel.section = 2
                onMoveRequested: step => root.moveTab(appearanceTab, step)
            }
            PreferencesTabButton {
                id: downloadsTab
                Layout.fillWidth: true
                contract: root.panel.contract
                controlId: "preferences-downloads"
                iconName: "download"
                text: labels.downloads
                visible: root.panel.downloadFolderAvailable
                checked: root.panel.section === 3
                onClicked: root.panel.section = 3
                onMoveRequested: step => root.moveTab(downloadsTab, step)
            }
            PreferencesTabButton {
                id: profileTab
                Layout.fillWidth: true
                contract: root.panel.contract
                controlId: "preferences-profile"
                iconName: "user"
                text: profileLabels.section
                visible: root.panel.profileSectionAvailable
                checked: root.panel.section === 4
                onClicked: root.panel.section = 4
                onMoveRequested: step => root.moveTab(profileTab, step)
            }
        }
        Rectangle {
            objectName: "preferences-section"
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            Layout.preferredHeight: sectionStack.height + 2 * 6
            color: root.panel.contract.surfaceColor
            radius: 16
            border.width: root.panel.contract.highContrast ? 2 : 0
            border.color: root.panel.contract.textPrimaryColor

            StackLayout {
                id: sectionStack
                x: 22
                y: 6
                width: Math.max(0, parent.width - 2 * 22)
                // Only the shown section counts: the card follows its height, not the tallest one.
                height: root.sections[root.panel.section] ? root.sections[root.panel.section].implicitHeight : 0
                currentIndex: root.panel.section

                ColumnLayout {
                    id: generalSection
                    spacing: 0

                    SettingsRow {
                        id: closeBehaviorRow
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "close-behavior"
                        label: labels.closeBehavior

                        AuroraSegmented {
                            id: closeBehaviorChoice
                            contract: root.panel.contract
                            controlId: "close-behavior"
                            label: labels.closeBehavior
                            options: [labels.minimizeToTray, labels.exitApp]
                            maximumWidth: closeBehaviorRow.controlWidth
                            onActivated: index => root.panel.presenter.setClosePreference(index === 1 ? PlayerPresenter.Exit : PlayerPresenter.MinimizeToTray)
                        }
                    }
                    // The choice follows the preference; choosing assigns currentIndex, so a plain binding would break.
                    Binding {
                        target: closeBehaviorChoice
                        property: "currentIndex"
                        value: root.panel.presenter.closePreference === PlayerPresenter.Exit ? 1 : 0
                    }
                    SettingsRow {
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "restore-session"
                        label: labels.restoreSession

                        AuroraSwitch {
                            contract: root.panel.contract
                            controlId: "restore-session"
                            label: labels.restoreSession
                            checked: root.panel.presenter.restoreLastSession
                            onToggled: root.panel.presenter.setRestoreLastSession(checked)
                        }
                    }
                    SettingsRow {
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "start-minimized"
                        label: labels.startMinimized
                        description: root.panel.presenter.trayAvailable ? "" : labels.trayRequired
                        last: !defaultAppsRow.visible

                        AuroraSwitch {
                            contract: root.panel.contract
                            controlId: "start-minimized"
                            label: labels.startMinimized
                            description: root.panel.presenter.trayAvailable ? "" : labels.trayRequired
                            checked: root.panel.presenter.startMinimized
                            enabled: root.panel.presenter.trayAvailable || checked
                            onToggled: root.panel.presenter.setStartMinimized(checked)
                        }
                    }
                    SettingsRow {
                        id: defaultAppsRow
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "open-default-apps-settings"
                        label: labels.defaultApps
                        description: labels.openDefaultAppsSettingsDescription
                        visible: root.panel.presenter.defaultAppsSettingsSupported
                        last: true

                        AuroraButton {
                            contract: root.panel.contract
                            controlId: "open-default-apps-settings"
                            kind: AuroraButton.Tonal
                            iconName: "external"
                            text: labels.openDefaultAppsSettings
                            // Only the reason it is off; the row says what it does.
                            description: !root.panel.presenter.defaultAppsSettingsAvailable ? labels.defaultAppsSettingsUnavailable : (root.panel.presenter.defaultAppsSettingsState === PlayerPresenter.Opening ? labels.defaultAppsSettingsOpening : "")
                            enabled: root.panel.presenter.defaultAppsSettingsAvailable && root.panel.presenter.defaultAppsSettingsState !== PlayerPresenter.Opening && !root.panel.presenter.exiting
                            onClicked: root.panel.presenter.openDefaultAppsSettings()
                        }
                        AuroraFeedback {
                            id: defaultAppsSettingsFeedback
                            readonly property bool unavailable: !root.panel.presenter.defaultAppsSettingsAvailable || root.panel.presenter.defaultAppsSettingsState === PlayerPresenter.Unavailable
                            objectName: "default-apps-settings-feedback"
                            contract: root.panel.contract
                            maximumWidth: defaultAppsRow.controlWidth
                            tone: unavailable ? AuroraFeedback.Warning : AuroraFeedback.Error
                            text: unavailable ? labels.defaultAppsSettingsUnavailable : labels.defaultAppsSettingsFailed
                            visible: root.panel.presenter.defaultAppsSettingsSupported && (unavailable || root.panel.presenter.defaultAppsSettingsState === PlayerPresenter.Failed)
                            Accessible.role: Accessible.AlertMessage
                            Accessible.id: objectName
                        }
                    }
                    Connections {
                        target: root.panel.presenter
                        function onDefaultAppsSettingsChanged() {
                            Qt.callLater(root.panel.announceDefaultAppsSettingsFeedback);
                        }
                    }
                    Text {
                        objectName: "preferences-memory-note"
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        Layout.bottomMargin: 14
                        text: labels.memoryNote
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                        font.family: root.panel.contract.bodyFontFamily
                        font.pixelSize: root.panel.contract.typeCaption
                        color: root.panel.contract.textSecondaryColor
                    }
                }
                ColumnLayout {
                    id: playbackSection
                    spacing: root.panel.contract.spacingUnit
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: root.panel.contract.spacingUnit * 2
                        spacing: root.panel.contract.spacingUnit * 3
                        PreferenceSecondsField {
                            id: backwardField
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            contract: root.panel.contract
                            controlId: "skip-backward-seconds"
                            label: labels.backwardSeconds
                            errorText: labels.invalidSeconds
                            value: root.panel.presenter.skipBackwardSeconds
                            onValueEdited: value => root.panel.presenter.setSkipBackwardSeconds(value)
                        }
                        PreferenceSecondsField {
                            id: forwardField
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            contract: root.panel.contract
                            controlId: "skip-forward-seconds"
                            label: labels.forwardSeconds
                            errorText: labels.invalidSeconds
                            value: root.panel.presenter.skipForwardSeconds
                            onValueEdited: value => root.panel.presenter.setSkipForwardSeconds(value)
                        }
                    }
                    PreferenceChoice {
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "queue-end-behavior"
                        label: labels.queueEnd
                        options: [labels.keepSelection, labels.clearSelection]
                        selected: root.panel.presenter.queueEndPreference === PlayerPresenter.StopClearSelection ? 1 : 0
                        onValueActivated: index => root.panel.presenter.setQueueEndPreference(index === 1 ? PlayerPresenter.StopClearSelection : PlayerPresenter.StopKeepSelection)
                    }
                    PreferenceChoice {
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "audio-output-device"
                        label: labels.audioOutput
                        options: [labels.systemDefaultAudioOutput].concat(root.panel.audioOutputDevices.map(device => device.label))
                        selected: root.panel.selectedAudioOutputIndex
                        unselectedText: labels.missingAudioOutput
                        accessibleDescription: audioOutputFeedback.text
                        visible: root.panel.presenter.audioOutputSelectionSupported
                        enabled: !root.panel.presenter.exiting
                        onValueActivated: index => root.panel.selectAudioOutput(index)
                    }
                    RoomOutputOffsetField {
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "room-output-offset"
                        label: labels.roomOutputOffset
                        hint: labels.roomOutputOffsetHint
                        valueFormat: labels.roomOutputOffsetValue
                        value: root.panel.presenter.roomOutputOffsetMs
                        minimum: root.panel.presenter.roomOutputOffsetMinimumMs
                        maximum: root.panel.presenter.roomOutputOffsetMaximumMs
                        enabled: !root.panel.presenter.exiting
                        onValueEdited: value => root.panel.presenter.setRoomOutputOffsetMs(value)
                    }
                    Text {
                        id: audioOutputFeedback
                        objectName: "audio-output-device-feedback"
                        Layout.fillWidth: true
                        Layout.bottomMargin: root.panel.contract.spacingUnit * 2
                        text: root.panel.audioOutputSelectionRejected ? labels.audioOutputSelectionFailed : root.panel.selectedAudioOutputIndex < 0 ? labels.missingAudioOutputMessage : root.panel.audioOutputDevices.length === 0 ? labels.noAudioOutputs : ""
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                        font.pixelSize: root.panel.contract.typeCaption
                        color: root.panel.audioOutputSelectionRejected ? root.panel.contract.errorColor : root.panel.contract.textSecondaryColor
                        visible: root.panel.presenter.audioOutputSelectionSupported && text.length > 0
                        Accessible.role: Accessible.StaticText
                        Accessible.id: objectName
                        Accessible.name: text
                    }
                }
                ColumnLayout {
                    id: appearanceSection
                    spacing: root.panel.contract.spacingUnit
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: root.panel.contract.spacingUnit * 2
                        Layout.bottomMargin: root.panel.contract.spacingUnit * 2
                        spacing: root.panel.contract.spacingUnit * 3
                        PreferenceChoice {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            contract: root.panel.contract
                            controlId: "theme-mode"
                            label: labels.theme
                            options: [root.panel.contract.themeSystem, root.panel.contract.themeLight, root.panel.contract.themeDark]
                            selected: root.panel.presenter.themePreference === PlayerPresenter.DarkTheme ? 2 : (root.panel.presenter.themePreference === PlayerPresenter.LightTheme ? 1 : 0)
                            onValueActivated: index => root.panel.presenter.setThemePreference([PlayerPresenter.SystemTheme, PlayerPresenter.LightTheme, PlayerPresenter.DarkTheme][index])
                        }
                        PreferenceChoice {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            contract: root.panel.contract
                            controlId: "motion-mode"
                            label: labels.motion
                            options: [root.panel.contract.motionSystem, root.panel.contract.motionReduced]
                            selected: root.panel.presenter.motionPreference === PlayerPresenter.ReducedMotion ? 1 : 0
                            onValueActivated: index => root.panel.presenter.setMotionPreference(index === 1 ? PlayerPresenter.ReducedMotion : PlayerPresenter.SystemMotion)
                        }
                    }
                    Text {
                        objectName: "preferences-high-contrast-note"
                        Layout.fillWidth: true
                        Layout.bottomMargin: root.panel.contract.spacingUnit * 2
                        text: labels.highContrastActive
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                        color: root.panel.contract.textSecondaryColor
                        visible: root.panel.contract.highContrast
                        Accessible.id: objectName
                        Accessible.name: text
                    }
                }
                ColumnLayout {
                    id: downloadsSection
                    spacing: root.panel.contract.spacingUnit

                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: root.panel.contract.spacingUnit * 2
                        color: root.panel.contract.textPrimaryColor
                        text: labels.downloadDirectory
                        textFormat: Text.PlainText
                    }
                    Text {
                        Accessible.name: text
                        Accessible.role: Accessible.StaticText
                        Layout.fillWidth: true
                        color: root.panel.contract.textSecondaryColor
                        maximumLineCount: 3
                        elide: Text.ElideMiddle
                        objectName: "preferences-download-directory"
                        text: root.panel.downloadFolderAvailable ? root.panel.downloads.downloadDirectoryText : ""
                        textFormat: Text.PlainText
                        wrapMode: Text.WrapAnywhere
                    }
                    AccessibleTransportButton {
                        id: changeDownloadDirectoryButton

                        contract: root.panel.contract
                        enabled: root.panel.downloadFolderAvailable && root.panel.downloads.downloadDirectoryPending !== true && !root.panel.presenter.exiting
                        objectName: "preferences-change-download-directory"
                        text: labels.changeDownloadDirectory
                        accessibleName: labels.changeDownloadDirectory

                        onClicked: root.panel.chooseDownloadDirectory()
                    }
                    Text {
                        Accessible.name: text
                        Accessible.role: Accessible.StaticText
                        Layout.fillWidth: true
                        Layout.bottomMargin: root.panel.contract.spacingUnit * 2
                        color: root.panel.contract.textSecondaryColor
                        objectName: "preferences-download-directory-feedback"
                        text: root.panel.downloadFolderAvailable ? root.panel.downloads.downloadDirectoryStatus : ""
                        textFormat: Text.PlainText
                        visible: text.length > 0
                        wrapMode: Text.Wrap
                    }
                }
                ColumnLayout {
                    id: profileSection
                    spacing: root.panel.contract.spacingUnit
                    Text {
                        objectName: "preferences-profile-unavailable"
                        Layout.fillWidth: true
                        Layout.topMargin: root.panel.contract.spacingUnit * 2
                        visible: root.panel.profileSectionAvailable && !root.panel.profileEditable
                        text: profileLabels.unavailable
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                        color: root.panel.contract.textSecondaryColor
                        Accessible.role: Accessible.StaticText
                        Accessible.id: objectName
                        Accessible.name: text
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: root.panel.contract.spacingUnit * 2
                        visible: root.panel.profileEditable
                        spacing: root.panel.contract.spacingUnit * 2
                        ListenerAvatar {
                            objectName: "preferences-profile-avatar"
                            size: 56
                            source: root.panel.profileEditable ? root.panel.profile.avatarSource : ""
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: root.panel.contract.spacingUnit
                            Text {
                                Layout.fillWidth: true
                                text: profileLabels.nickname
                                textFormat: Text.PlainText
                                color: root.panel.contract.textPrimaryColor
                                Accessible.ignored: true
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                TextField {
                                    id: profileNicknameField
                                    objectName: "preferences-profile-nickname"
                                    Layout.fillWidth: true
                                    implicitHeight: root.panel.contract.controlTargetPreferred
                                    maximumLength: 128
                                    selectByMouse: true
                                    activeFocusOnTab: true
                                    color: root.panel.contract.textPrimaryColor
                                    selectionColor: root.panel.contract.accentColor
                                    selectedTextColor: root.panel.contract.accentTextColor
                                    Accessible.role: Accessible.EditableText
                                    Accessible.id: objectName
                                    Accessible.name: profileLabels.nickname
                                    Accessible.description: profileFeedback.visible ? profileFeedback.text : ""
                                    Accessible.focusable: enabled
                                    Accessible.focused: activeFocus
                                    onTextEdited: {
                                        root.panel.profileNicknameRejected = false;
                                        root.panel.profileNicknameSaved = false;
                                    }
                                    onAccepted: root.panel.saveProfileNickname()
                                    background: Rectangle {
                                        color: root.panel.contract.surfaceColor
                                        radius: root.panel.contract.radiusSmall
                                        border.width: profileNicknameField.activeFocus ? 3 : 1
                                        border.color: profileNicknameField.activeFocus ? root.panel.contract.focusColor : (root.panel.profileDraftInvalid ? root.panel.contract.errorColor : root.panel.contract.borderColor)
                                    }
                                }
                                AccessibleTransportButton {
                                    objectName: "preferences-profile-save"
                                    contract: root.panel.contract
                                    text: profileLabels.saveNickname
                                    accessibleName: profileLabels.saveNickname
                                    enabled: root.panel.profileDraftValid && profileNicknameField.text !== root.panel.profile.nickname && !root.panel.presenter.exiting
                                    onClicked: root.panel.saveProfileNickname()
                                }
                            }
                        }
                    }
                    Text {
                        id: profileFeedback
                        objectName: "preferences-profile-feedback"
                        Layout.fillWidth: true
                        visible: root.panel.profileEditable && text.length > 0
                        text: root.panel.profileNicknameRejected ? profileLabels.saveFailed : (root.panel.profileDraftInvalid ? profileLabels.nicknameInvalid : (root.panel.profileNicknameSaved ? profileLabels.nicknameSaved : ""))
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                        font.pixelSize: root.panel.contract.typeCaption
                        color: root.panel.profileNicknameRejected || root.panel.profileDraftInvalid ? root.panel.contract.errorColor : root.panel.contract.textSecondaryColor
                        Accessible.role: Accessible.AlertMessage
                        Accessible.id: objectName
                        Accessible.name: text
                    }
                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: root.panel.contract.spacingUnit
                        visible: root.panel.profileEditable
                        text: profileLabels.avatar
                        textFormat: Text.PlainText
                        color: root.panel.contract.textPrimaryColor
                        Accessible.ignored: true
                    }
                    Text {
                        objectName: "preferences-profile-custom-avatar-note"
                        Layout.fillWidth: true
                        visible: root.panel.profileEditable && root.panel.profile.avatarIndex < 0
                        text: profileLabels.customAvatarActive
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                        font.pixelSize: root.panel.contract.typeCaption
                        color: root.panel.contract.textSecondaryColor
                        Accessible.role: Accessible.StaticText
                        Accessible.id: objectName
                        Accessible.name: text
                    }
                    AvatarPicker {
                        objectName: "preferences-profile-avatar-picker"
                        visible: root.panel.profileEditable
                        Layout.preferredWidth: implicitWidth
                        Layout.preferredHeight: implicitHeight
                        contract: root.panel.contract
                        optionObjectName: "preferences-"
                        avatarCount: root.panel.profileEditable ? root.panel.profile.avatarCount : 0
                        selectedIndex: root.panel.profileEditable ? root.panel.profile.avatarIndex : -1
                        onAvatarChosen: index => {
                            if (root.panel.opened && root.panel.section === 4 && root.panel.profileEditable && !root.panel.presenter.exiting)
                                root.panel.profile.chooseBundledAvatar(index);
                        }
                    }
                    AccessibleTransportButton {
                        id: customAvatarButton
                        objectName: "preferences-profile-custom-avatar"
                        visible: root.panel.profileEditable
                        contract: root.panel.contract
                        text: profileLabels.customAvatar
                        accessibleName: profileLabels.customAvatar
                        enabled: root.panel.profileEditable && !root.panel.avatarImagePickerOpen && !root.panel.presenter.exiting
                        onClicked: root.panel.chooseCustomAvatar()
                    }
                    Text {
                        objectName: "preferences-profile-custom-avatar-feedback"
                        Layout.fillWidth: true
                        Layout.bottomMargin: root.panel.contract.spacingUnit * 2
                        visible: root.panel.profileEditable && root.panel.customAvatarRejected
                        text: profileLabels.customAvatarRejected
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                        font.pixelSize: root.panel.contract.typeCaption
                        color: root.panel.contract.errorColor
                        Accessible.role: Accessible.AlertMessage
                        Accessible.id: objectName
                        Accessible.name: text
                    }
                }
            }
        }
    }
    Item {
        Layout.fillHeight: true
    }
}
