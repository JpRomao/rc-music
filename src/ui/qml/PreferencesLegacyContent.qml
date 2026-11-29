pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// The Settings content as the frozen M0 fixture shows it, and for now the Aurora page too.
// PreferencesPanel keeps the state and the rules; this item draws them and answers the calls
// the panel makes through its content facade (focusFirst, nicknameText and kin).
ColumnLayout {
    id: root

    required property var panel
    // The facade the panel reads; every Settings content answers the same names.
    readonly property bool popupOpen: false
    readonly property bool changeDownloadDirectoryEnabled: changeDownloadDirectoryButton.enabled
    readonly property Item defaultAppsSettingsFeedbackItem: defaultAppsSettingsFeedback
    property alias nicknameText: profileNicknameField.text

    spacing: root.panel.contract.spacingUnit * 2

    function focusFirst() {
        generalButton.forceActiveFocus(Qt.TabFocusReason);
    }
    function focusDownloadDirectoryButton() {
        const target = changeDownloadDirectoryButton.enabled ? changeDownloadDirectoryButton : downloadsSectionButton;
        target.forceActiveFocus(Qt.TabFocusReason);
    }
    function focusCustomAvatarButton() {
        customAvatarButton.forceActiveFocus(Qt.TabFocusReason);
    }
    function resetSecondsDrafts() {
        backwardField.resetDraft();
        forwardField.resetDraft();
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
        contract: root.panel.contract
        editorial: root.panel.embedded
        eyebrow: root.panel.embedded ? navigationLabels.settingsEyebrow : ""
        title: root.panel.embedded ? navigationLabels.settings : root.panel.contract.preferencesTitle
        description: root.panel.embedded ? navigationLabels.settingsDescription : ""
        AccessibleTransportButton {
            objectName: "preferences-close"
            contract: root.panel.contract
            flat: root.panel.embedded
            iconName: root.panel.embedded ? "close" : ""
            text: "✕"
            accessibleName: root.panel.embedded ? navigationLabels.closeSettings : labels.close
            onClicked: root.panel.close()
        }
    }
    RowLayout {
        Layout.fillWidth: true
        AccessibleTransportButton {
            id: generalButton
            objectName: "preferences-general"
            flat: root.panel.embedded
            Layout.fillWidth: true
            contract: root.panel.contract
            text: root.panel.contract.sectionGeneral
            checkable: true
            autoExclusive: true
            checked: root.panel.section === 0
            Accessible.checkable: true
            Accessible.checked: checked
            onClicked: root.panel.section = 0
        }
        AccessibleTransportButton {
            objectName: "preferences-playback"
            flat: root.panel.embedded
            Layout.fillWidth: true
            contract: root.panel.contract
            text: root.panel.contract.sectionPlayback
            checkable: true
            autoExclusive: true
            checked: root.panel.section === 1
            Accessible.checkable: true
            Accessible.checked: checked
            onClicked: root.panel.section = 1
        }
        AccessibleTransportButton {
            objectName: "preferences-appearance"
            flat: root.panel.embedded
            Layout.fillWidth: true
            contract: root.panel.contract
            text: root.panel.contract.sectionAppearance
            checkable: true
            autoExclusive: true
            checked: root.panel.section === 2
            Accessible.checkable: true
            Accessible.checked: checked
            onClicked: root.panel.section = 2
        }
        AccessibleTransportButton {
            id: downloadsSectionButton

            objectName: "preferences-downloads"
            flat: root.panel.embedded
            Layout.fillWidth: true
            contract: root.panel.contract
            text: labels.downloads
            visible: root.panel.downloadFolderAvailable
            checkable: true
            autoExclusive: true
            checked: root.panel.section === 3
            Accessible.checkable: true
            Accessible.checked: checked
            onClicked: root.panel.section = 3
        }
        AccessibleTransportButton {
            objectName: "preferences-profile"
            flat: root.panel.embedded
            Layout.fillWidth: true
            contract: root.panel.contract
            text: profileLabels.section
            visible: root.panel.profileSectionAvailable
            checkable: true
            autoExclusive: true
            checked: root.panel.section === 4
            Accessible.checkable: true
            Accessible.checked: checked
            onClicked: root.panel.section = 4
        }
    }
    StackLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        currentIndex: root.panel.section
        ColumnLayout {
            Text {
                objectName: "preferences-section-title-general"
                visible: root.panel.embedded
                Layout.fillWidth: true
                Layout.topMargin: root.panel.contract.spacingUnit * 2
                text: root.panel.contract.sectionGeneral
                textFormat: Text.PlainText
                font.family: root.panel.contract.headingFontFamily
                font.pixelSize: root.panel.contract.typeSection
                color: root.panel.contract.textPrimaryColor
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            Rectangle {
                visible: root.panel.embedded
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                Layout.bottomMargin: root.panel.contract.spacingUnit * 2
                color: root.panel.contract.highContrast ? root.panel.contract.borderColor : root.panel.contract.dividerColor
                Accessible.ignored: true
            }
            spacing: root.panel.contract.spacingUnit
            PreferenceChoice {
                Layout.fillWidth: true
                contract: root.panel.contract
                controlId: "close-behavior"
                label: labels.closeBehavior
                options: [labels.minimizeToTray, labels.exitApp]
                selected: root.panel.presenter.closePreference === PlayerPresenter.Exit ? 1 : 0
                onValueActivated: index => root.panel.presenter.setClosePreference(index === 1 ? PlayerPresenter.Exit : PlayerPresenter.MinimizeToTray)
            }
            RowLayout {
                Layout.fillWidth: true
                PreferenceToggle {
                    Layout.fillWidth: true
                    contract: root.panel.contract
                    controlId: "restore-session"
                    text: labels.restoreSession
                    value: root.panel.presenter.restoreLastSession
                    onValueEdited: value => root.panel.presenter.setRestoreLastSession(value)
                }
                PreferenceToggle {
                    Layout.fillWidth: true
                    contract: root.panel.contract
                    controlId: "start-minimized"
                    text: labels.startMinimized
                    value: root.panel.presenter.startMinimized
                    enabled: root.panel.presenter.trayAvailable || value
                    onValueEdited: value => root.panel.presenter.setStartMinimized(value)
                }
            }
            Text {
                Layout.fillWidth: true
                text: labels.trayRequired
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                color: root.panel.contract.textSecondaryColor
                visible: !root.panel.presenter.trayAvailable
            }
            AccessibleTransportButton {
                id: defaultAppsSettingsButton
                objectName: "open-default-apps-settings"
                Layout.fillWidth: true
                visible: root.panel.presenter.defaultAppsSettingsSupported
                contract: root.panel.contract
                text: labels.openDefaultAppsSettings
                accessibleName: labels.openDefaultAppsSettings
                shortcutHint: labels.openDefaultAppsSettingsDescription
                disabledReason: !root.panel.presenter.defaultAppsSettingsAvailable ? labels.defaultAppsSettingsUnavailable : (root.panel.presenter.defaultAppsSettingsState === PlayerPresenter.Opening ? labels.defaultAppsSettingsOpening : "")
                enabled: root.panel.presenter.defaultAppsSettingsAvailable && root.panel.presenter.defaultAppsSettingsState !== PlayerPresenter.Opening && !root.panel.presenter.exiting
                onClicked: root.panel.presenter.openDefaultAppsSettings()
            }
            Text {
                id: defaultAppsSettingsFeedback
                objectName: "default-apps-settings-feedback"
                Layout.fillWidth: true
                text: !root.panel.presenter.defaultAppsSettingsAvailable || root.panel.presenter.defaultAppsSettingsState === PlayerPresenter.Unavailable ? labels.defaultAppsSettingsUnavailable : labels.defaultAppsSettingsFailed
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                font.pixelSize: root.panel.contract.typeCaption
                color: root.panel.presenter.defaultAppsSettingsState === PlayerPresenter.Failed ? root.panel.contract.errorColor : root.panel.contract.textSecondaryColor
                visible: root.panel.presenter.defaultAppsSettingsSupported && (!root.panel.presenter.defaultAppsSettingsAvailable || root.panel.presenter.defaultAppsSettingsState === PlayerPresenter.Unavailable || root.panel.presenter.defaultAppsSettingsState === PlayerPresenter.Failed)
                Accessible.role: Accessible.AlertMessage
                Accessible.id: objectName
                Accessible.name: text
            }
            Connections {
                target: root.panel.presenter
                function onDefaultAppsSettingsChanged() {
                    Qt.callLater(root.panel.announceDefaultAppsSettingsFeedback);
                }
            }
            Item {
                Layout.fillHeight: true
            }
        }
        ColumnLayout {
            Text {
                objectName: "preferences-section-title-playback"
                visible: root.panel.embedded
                Layout.fillWidth: true
                Layout.topMargin: root.panel.contract.spacingUnit * 2
                text: root.panel.contract.sectionPlayback
                textFormat: Text.PlainText
                font.family: root.panel.contract.headingFontFamily
                font.pixelSize: root.panel.contract.typeSection
                color: root.panel.contract.textPrimaryColor
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            Rectangle {
                visible: root.panel.embedded
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                Layout.bottomMargin: root.panel.contract.spacingUnit * 2
                color: root.panel.contract.highContrast ? root.panel.contract.borderColor : root.panel.contract.dividerColor
                Accessible.ignored: true
            }
            spacing: root.panel.contract.spacingUnit
            RowLayout {
                Layout.fillWidth: true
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
            Item {
                Layout.fillHeight: true
            }
        }
        ColumnLayout {
            Text {
                objectName: "preferences-section-title-appearance"
                visible: root.panel.embedded
                Layout.fillWidth: true
                Layout.topMargin: root.panel.contract.spacingUnit * 2
                text: root.panel.contract.sectionAppearance
                textFormat: Text.PlainText
                font.family: root.panel.contract.headingFontFamily
                font.pixelSize: root.panel.contract.typeSection
                color: root.panel.contract.textPrimaryColor
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            Rectangle {
                visible: root.panel.embedded
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                Layout.bottomMargin: root.panel.contract.spacingUnit * 2
                color: root.panel.contract.highContrast ? root.panel.contract.borderColor : root.panel.contract.dividerColor
                Accessible.ignored: true
            }
            RowLayout {
                Layout.fillWidth: true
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
                text: labels.highContrastActive
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                color: root.panel.contract.textSecondaryColor
                visible: root.panel.contract.highContrast
                Accessible.id: objectName
                Accessible.name: text
            }
            Item {
                Layout.fillHeight: true
            }
        }
        ColumnLayout {
            Text {
                objectName: "preferences-section-title-downloads"
                visible: root.panel.embedded
                Layout.fillWidth: true
                Layout.topMargin: root.panel.contract.spacingUnit * 2
                text: labels.downloads
                textFormat: Text.PlainText
                font.family: root.panel.contract.headingFontFamily
                font.pixelSize: root.panel.contract.typeSection
                color: root.panel.contract.textPrimaryColor
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            Rectangle {
                visible: root.panel.embedded
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                Layout.bottomMargin: root.panel.contract.spacingUnit * 2
                color: root.panel.contract.highContrast ? root.panel.contract.borderColor : root.panel.contract.dividerColor
                Accessible.ignored: true
            }
            spacing: root.panel.contract.spacingUnit

            Text {
                Layout.fillWidth: true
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
                color: root.panel.contract.textSecondaryColor
                objectName: "preferences-download-directory-feedback"
                text: root.panel.downloadFolderAvailable ? root.panel.downloads.downloadDirectoryStatus : ""
                textFormat: Text.PlainText
                visible: text.length > 0
                wrapMode: Text.Wrap
            }
            Item {
                Layout.fillHeight: true
            }
        }
        ColumnLayout {
            spacing: root.panel.contract.spacingUnit
            Text {
                objectName: "preferences-section-title-profile"
                visible: root.panel.embedded
                Layout.fillWidth: true
                Layout.topMargin: root.panel.contract.spacingUnit * 2
                text: profileLabels.section
                textFormat: Text.PlainText
                font.family: root.panel.contract.headingFontFamily
                font.pixelSize: root.panel.contract.typeSection
                color: root.panel.contract.textPrimaryColor
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            Rectangle {
                visible: root.panel.embedded
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                Layout.bottomMargin: root.panel.contract.spacingUnit * 2
                color: root.panel.contract.highContrast ? root.panel.contract.borderColor : root.panel.contract.dividerColor
                Accessible.ignored: true
            }
            Text {
                objectName: "preferences-profile-unavailable"
                Layout.fillWidth: true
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
            Item {
                Layout.fillHeight: true
            }
        }
    }
    Text {
        objectName: "preferences-memory-note"
        Layout.fillWidth: true
        text: labels.memoryNote
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        font.pixelSize: root.panel.contract.typeCaption
        color: root.panel.contract.textSecondaryColor
    }
}
