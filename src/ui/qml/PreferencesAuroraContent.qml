pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// The Aurora Settings page: editorial header, a column of tabs and one section card at a time.
// PreferencesPanel keeps the state and the rules; this item draws them and answers the calls the
// panel makes through its content facade (focusFirst, nicknameText and kin).
// Every section is drawn here with the Aurora pieces; nothing is shared with PreferencesLegacyContent.
ColumnLayout {
    id: root

    required property var panel
    // The facade the panel reads; every Settings content answers the same names.
    readonly property bool aurora: true
    // The list of audio outputs is open: Esc closes it, not the page.
    readonly property bool popupOpen: audioOutputChoice.popup !== null && audioOutputChoice.popup.visible
    readonly property bool changeDownloadDirectoryEnabled: changeDownloadDirectoryButton.enabled
    readonly property Item defaultAppsSettingsFeedbackItem: defaultAppsSettingsFeedback
    // The result of a saved nickname, which the panel announces.
    readonly property Item profileFeedbackItem: profileFeedback
    property alias nicknameText: profileNicknameField.text

    // Room for the focus ring of the controls at the edges: the page viewport clips what passes it.
    readonly property real ringBleed: root.panel.ringBleed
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
    // Save nickname and Enter in the field save only a change: the saved nickname is not saved (nor announced) again.
    function saveChangedNickname() {
        if (root.panel.profileEditable && profileNicknameField.text !== root.panel.profile.nickname)
            root.panel.saveProfileNickname();
    }
    // The steppers show the saved preferences again: when the page opens or closes, and after a preference changes.
    function resetSecondsDrafts() {
        backwardStepper.value = root.panel.presenter.skipBackwardSeconds;
        forwardStepper.value = root.panel.presenter.skipForwardSeconds;
        roomOutputOffsetStepper.value = root.panel.presenter.roomOutputOffsetMs;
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
    RoomText {
        id: roomLabels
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
                    spacing: 0

                    SettingsRow {
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "skip-backward-seconds"
                        label: labels.backwardSeconds

                        AuroraStepper {
                            id: backwardStepper
                            contract: root.panel.contract
                            controlId: "skip-backward-seconds"
                            label: labels.backwardSeconds
                            from: 1
                            to: 300
                            value: root.panel.presenter.skipBackwardSeconds
                            onValueModified: root.panel.presenter.setSkipBackwardSeconds(value)
                        }
                    }
                    SettingsRow {
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "skip-forward-seconds"
                        label: labels.forwardSeconds

                        AuroraStepper {
                            id: forwardStepper
                            contract: root.panel.contract
                            controlId: "skip-forward-seconds"
                            label: labels.forwardSeconds
                            from: 1
                            to: 300
                            value: root.panel.presenter.skipForwardSeconds
                            onValueModified: root.panel.presenter.setSkipForwardSeconds(value)
                        }
                    }
                    SettingsRow {
                        id: queueEndRow
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "queue-end-behavior"
                        label: labels.queueEnd

                        AuroraSegmented {
                            id: queueEndChoice
                            contract: root.panel.contract
                            controlId: "queue-end-behavior"
                            label: labels.queueEnd
                            options: [labels.keepSelection, labels.clearSelection]
                            maximumWidth: queueEndRow.controlWidth
                            onActivated: index => root.panel.presenter.setQueueEndPreference(index === 1 ? PlayerPresenter.StopClearSelection : PlayerPresenter.StopKeepSelection)
                        }
                    }
                    // The choice follows the preference; choosing assigns currentIndex, so a plain binding would break.
                    Binding {
                        target: queueEndChoice
                        property: "currentIndex"
                        value: root.panel.presenter.queueEndPreference === PlayerPresenter.StopClearSelection ? 1 : 0
                    }
                    SettingsRow {
                        id: audioOutputRow
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "audio-output-device"
                        label: labels.audioOutput
                        visible: root.panel.presenter.audioOutputSelectionSupported

                        AuroraSelect {
                            id: audioOutputChoice
                            contract: root.panel.contract
                            controlId: "audio-output-device"
                            label: labels.audioOutput
                            description: audioOutputFeedback.text
                            width: Math.min(280, audioOutputRow.controlWidth)
                            // Side by side, the slot can be as wide as the feedback below: the choice keeps the right edge of the row.
                            x: audioOutputRow.stackedLayout ? 0 : parent.width - width
                            model: [labels.systemDefaultAudioOutput].concat(root.panel.audioOutputDevices.map(device => device.label))
                            currentIndex: root.panel.selectedAudioOutputIndex
                            displayText: currentIndex < 0 ? labels.missingAudioOutput : currentText
                            enabled: !root.panel.presenter.exiting
                            // The list shows the confirmed output: a choice the presenter refuses goes back to it.
                            function restoreConfirmedSelection() {
                                if (currentIndex !== root.panel.selectedAudioOutputIndex)
                                    currentIndex = Qt.binding(() => root.panel.selectedAudioOutputIndex);
                            }
                            onModelChanged: {
                                if (popup.visible)
                                    popup.close();
                                Qt.callLater(audioOutputChoice.restoreConfirmedSelection);
                            }
                            onActivated: index => {
                                root.panel.selectAudioOutput(index);
                                restoreConfirmedSelection();
                            }
                        }
                        // The feedback is not announced: a plain caption, or the error piece when the choice was refused.
                        Item {
                            id: audioOutputFeedback
                            readonly property bool rejected: root.panel.audioOutputSelectionRejected
                            readonly property string text: rejected ? labels.audioOutputSelectionFailed : (root.panel.selectedAudioOutputIndex < 0 ? labels.missingAudioOutputMessage : (root.panel.audioOutputDevices.length === 0 ? labels.noAudioOutputs : ""))
                            objectName: "audio-output-device-feedback"
                            visible: text.length > 0
                            implicitWidth: rejected ? audioOutputError.width : audioOutputNote.width
                            implicitHeight: rejected ? audioOutputError.height : audioOutputNote.height
                            width: implicitWidth
                            height: implicitHeight
                            Accessible.role: Accessible.StaticText
                            Accessible.id: objectName
                            Accessible.name: text

                            Text {
                                id: audioOutputNote
                                objectName: "audio-output-device-note"
                                visible: !audioOutputFeedback.rejected
                                width: Math.min(implicitWidth, audioOutputRow.controlWidth)
                                text: audioOutputFeedback.text
                                textFormat: Text.PlainText
                                wrapMode: Text.WordWrap
                                font.family: root.panel.contract.bodyFontFamily
                                font.pixelSize: root.panel.contract.typeCaption
                                color: root.panel.contract.textSecondaryColor
                                Accessible.ignored: true
                            }
                            AuroraFeedback {
                                id: audioOutputError
                                objectName: "audio-output-device-error"
                                contract: root.panel.contract
                                maximumWidth: audioOutputRow.controlWidth
                                tone: AuroraFeedback.Error
                                text: audioOutputFeedback.text
                                visible: audioOutputFeedback.rejected
                                Accessible.ignored: true
                            }
                        }
                    }
                    SettingsRow {
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "room-output-offset"
                        label: labels.roomOutputOffset
                        description: labels.roomOutputOffsetHint
                        last: true

                        AuroraStepper {
                            id: roomOutputOffsetStepper
                            contract: root.panel.contract
                            controlId: "room-output-offset"
                            label: labels.roomOutputOffset
                            description: labels.roomOutputOffsetHint
                            // In steps of 10 ms, as in the room: the presenter does not round a typed value to the grid.
                            editable: false
                            stepSize: 10
                            from: root.panel.presenter.roomOutputOffsetMinimumMs
                            to: root.panel.presenter.roomOutputOffsetMaximumMs
                            value: root.panel.presenter.roomOutputOffsetMs
                            formatValue: milliseconds => roomLabels.outputOffsetText(milliseconds)
                            enabled: !root.panel.presenter.exiting
                            onValueModified: root.panel.presenter.setRoomOutputOffsetMs(value)
                        }
                    }
                    // A step writes the value itself; the steppers follow the preferences again when they change.
                    Connections {
                        target: root.panel.presenter
                        function onPreferencesChanged() {
                            root.resetSecondsDrafts();
                        }
                    }
                }
                ColumnLayout {
                    id: appearanceSection
                    spacing: 0

                    // While high contrast is on, it rules the colors: the note says so, above the choices.
                    AuroraNotice {
                        Layout.fillWidth: true
                        Layout.topMargin: 14
                        contract: root.panel.contract
                        controlId: "preferences-high-contrast-note"
                        tone: AuroraNotice.Info
                        text: labels.highContrastActive
                        visible: root.panel.contract.highContrast
                    }
                    SettingsRow {
                        id: themeRow
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "theme-mode"
                        label: labels.theme

                        AuroraSegmented {
                            id: themeChoice
                            contract: root.panel.contract
                            controlId: "theme-mode"
                            label: labels.theme
                            options: [root.panel.contract.themeSystem, root.panel.contract.themeLight, root.panel.contract.themeDark]
                            maximumWidth: themeRow.controlWidth
                            onActivated: index => root.panel.presenter.setThemePreference([PlayerPresenter.SystemTheme, PlayerPresenter.LightTheme, PlayerPresenter.DarkTheme][index])
                        }
                    }
                    // The choice follows the preference; choosing assigns currentIndex, so a plain binding would break.
                    Binding {
                        target: themeChoice
                        property: "currentIndex"
                        value: root.panel.presenter.themePreference === PlayerPresenter.DarkTheme ? 2 : (root.panel.presenter.themePreference === PlayerPresenter.LightTheme ? 1 : 0)
                    }
                    SettingsRow {
                        id: motionRow
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "motion-mode"
                        label: labels.motion
                        last: true

                        AuroraSegmented {
                            id: motionChoice
                            contract: root.panel.contract
                            controlId: "motion-mode"
                            label: labels.motion
                            options: [root.panel.contract.motionSystem, root.panel.contract.motionReduced]
                            maximumWidth: motionRow.controlWidth
                            onActivated: index => root.panel.presenter.setMotionPreference(index === 1 ? PlayerPresenter.ReducedMotion : PlayerPresenter.SystemMotion)
                        }
                    }
                    Binding {
                        target: motionChoice
                        property: "currentIndex"
                        value: root.panel.presenter.motionPreference === PlayerPresenter.ReducedMotion ? 1 : 0
                    }
                }
                ColumnLayout {
                    id: downloadsSection
                    spacing: 0

                    SettingsRow {
                        id: downloadDirectoryRow
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "preferences-download-directory"
                        rowObjectName: "preferences-row-download-directory"
                        label: labels.downloadDirectory
                        stacked: true
                        last: true

                        // The path on the canvas, cut in the middle when it does not fit; the accessible name keeps it whole.
                        Rectangle {
                            objectName: "preferences-download-directory-well"
                            width: downloadDirectoryRow.controlWidth
                            height: 36
                            radius: root.panel.contract.radiusControl
                            color: root.panel.contract.canvasColor
                            // In high contrast the canvas is the card's color: the outline keeps the well in sight.
                            border.width: root.panel.contract.highContrast ? 2 : 0
                            border.color: root.panel.contract.textPrimaryColor

                            Text {
                                objectName: "preferences-download-directory"
                                x: 12
                                width: Math.max(0, parent.width - 24)
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.panel.downloadFolderAvailable ? root.panel.downloads.downloadDirectoryText : ""
                                textFormat: Text.PlainText
                                elide: Text.ElideMiddle
                                font.family: root.panel.contract.bodyFontFamily
                                font.pixelSize: root.panel.contract.typeCaption
                                color: root.panel.contract.textPrimaryColor
                                Accessible.role: Accessible.StaticText
                                Accessible.id: objectName
                                Accessible.name: text
                            }
                        }
                        AuroraButton {
                            id: changeDownloadDirectoryButton
                            contract: root.panel.contract
                            controlId: "preferences-change-download-directory"
                            kind: AuroraButton.Tonal
                            iconName: "folder-open"
                            text: labels.changeDownloadDirectory
                            enabled: root.panel.downloadFolderAvailable && root.panel.downloads.downloadDirectoryPending !== true && !root.panel.presenter.exiting
                            onClicked: root.panel.chooseDownloadDirectory()
                        }
                        Text {
                            objectName: "preferences-download-directory-feedback"
                            width: downloadDirectoryRow.controlWidth
                            visible: text.length > 0
                            text: root.panel.downloadFolderAvailable ? root.panel.downloads.downloadDirectoryStatus : ""
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            font.family: root.panel.contract.bodyFontFamily
                            font.pixelSize: root.panel.contract.typeCaption
                            color: root.panel.contract.textSecondaryColor
                            Accessible.role: Accessible.StaticText
                            Accessible.id: objectName
                            Accessible.name: text
                        }
                    }
                }
                ColumnLayout {
                    id: profileSection
                    spacing: 0

                    // A profile that cannot be read stays as it is: the notice replaces everything below.
                    AuroraNotice {
                        Layout.fillWidth: true
                        Layout.topMargin: 14
                        Layout.bottomMargin: 14
                        contract: root.panel.contract
                        controlId: "preferences-profile-unavailable"
                        tone: AuroraNotice.Warning
                        text: profileLabels.unavailable
                        visible: root.panel.profileSectionAvailable && !root.panel.profileEditable
                    }
                    // The top: the big round avatar and the saved nickname.
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 18
                        Layout.bottomMargin: 18
                        visible: root.panel.profileEditable
                        spacing: 16

                        AuroraAvatar {
                            objectName: "preferences-profile-avatar"
                            contract: root.panel.contract
                            size: 64
                            source: root.panel.profileEditable ? root.panel.profile.avatarSource : ""
                        }
                        Text {
                            objectName: "preferences-profile-name"
                            Layout.fillWidth: true
                            text: root.panel.profileEditable ? root.panel.profile.nickname : ""
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            font.family: root.panel.contract.headingFontFamily
                            font.pixelSize: root.panel.contract.typeSection
                            font.weight: Font.DemiBold
                            color: root.panel.contract.textPrimaryColor
                            Accessible.role: Accessible.StaticText
                            Accessible.id: objectName
                            Accessible.name: text
                        }
                    }
                    Rectangle {
                        objectName: "preferences-profile-divider"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        visible: root.panel.profileEditable
                        color: root.panel.contract.highContrast ? root.panel.contract.borderColor : root.panel.contract.dividerColor
                        Accessible.ignored: true
                    }
                    SettingsRow {
                        id: nicknameRow
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "nickname"
                        label: profileLabels.nickname
                        stacked: true
                        visible: root.panel.profileEditable

                        RowLayout {
                            width: nicknameRow.controlWidth
                            spacing: 12

                            AuroraTextField {
                                id: profileNicknameField
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignTop
                                contract: root.panel.contract
                                controlId: "preferences-profile-nickname"
                                label: profileLabels.nickname
                                maximumLength: 128
                                // The failed save, then the invalid draft, under the field.
                                errorText: profileLabels.nicknameError(root.panel.profileNicknameRejected, root.panel.profileDraftInvalid)
                                onAccepted: root.saveChangedNickname()
                            }
                            AuroraButton {
                                id: profileSaveButton
                                Layout.alignment: Qt.AlignTop
                                contract: root.panel.contract
                                controlId: "preferences-profile-save"
                                kind: AuroraButton.Tonal
                                iconName: "check"
                                text: profileLabels.saveNickname
                                // As before, on while there is a valid change to save; after a save by mouse it keeps the focus
                                // (and so stays on) until the focus leaves, as the more button of AuroraNotice does.
                                enabled: !root.panel.presenter.exiting && root.panel.profileDraftValid && (profileNicknameField.text !== root.panel.profile.nickname || profileSaveButton.activeFocus)
                                onClicked: root.saveChangedNickname()
                            }
                        }
                        // Editing the nickname hides the result and the error of the last save.
                        Connections {
                            target: profileNicknameField.input
                            function onTextEdited() {
                                root.panel.profileNicknameRejected = false;
                                root.panel.profileNicknameSaved = false;
                            }
                        }
                        AuroraFeedback {
                            id: profileFeedback
                            objectName: "preferences-profile-feedback"
                            contract: root.panel.contract
                            maximumWidth: nicknameRow.controlWidth
                            tone: AuroraFeedback.Success
                            text: profileLabels.nicknameSaved
                            visible: root.panel.profileEditable && root.panel.profileNicknameSaved
                            Accessible.id: objectName
                        }
                    }
                    SettingsRow {
                        id: avatarRow
                        Layout.fillWidth: true
                        contract: root.panel.contract
                        controlId: "avatar"
                        label: profileLabels.avatar
                        stacked: true
                        last: true
                        visible: root.panel.profileEditable

                        accessory: AuroraButton {
                            id: customAvatarButton
                            contract: root.panel.contract
                            controlId: "preferences-profile-custom-avatar"
                            kind: AuroraButton.Tonal
                            compact: true
                            iconName: "image"
                            text: profileLabels.customAvatar
                            enabled: root.panel.profileEditable && !root.panel.avatarImagePickerOpen && !root.panel.presenter.exiting
                            onClicked: root.panel.chooseCustomAvatar()
                        }

                        Text {
                            objectName: "preferences-profile-custom-avatar-note"
                            width: avatarRow.controlWidth
                            visible: root.panel.profileEditable && root.panel.profile.avatarIndex < 0
                            text: profileLabels.customAvatarActive
                            textFormat: Text.PlainText
                            wrapMode: Text.WordWrap
                            font.family: root.panel.contract.bodyFontFamily
                            font.pixelSize: root.panel.contract.typeCaption
                            color: root.panel.contract.textSecondaryColor
                            Accessible.role: Accessible.StaticText
                            Accessible.id: objectName
                            Accessible.name: text
                        }
                        AvatarPicker {
                            id: avatarPicker
                            objectName: "preferences-profile-avatar-picker"
                            contract: root.panel.contract
                            optionObjectName: "preferences-"
                            // As many columns as the card holds, from 4 to 10.
                            columns: Math.min(10, Math.max(4, Math.floor(avatarRow.controlWidth / avatarPicker.cellSize)))
                            avatarCount: root.panel.profileEditable ? root.panel.profile.avatarCount : 0
                            selectedIndex: root.panel.profileEditable ? root.panel.profile.avatarIndex : -1
                            onAvatarChosen: index => {
                                if (root.panel.opened && root.panel.section === 4 && root.panel.profileEditable && !root.panel.presenter.exiting)
                                    root.panel.profile.chooseBundledAvatar(index);
                            }
                        }
                        AuroraFeedback {
                            objectName: "preferences-profile-custom-avatar-feedback"
                            contract: root.panel.contract
                            maximumWidth: avatarRow.controlWidth
                            tone: AuroraFeedback.Error
                            text: profileLabels.customAvatarRejected
                            visible: root.panel.profileEditable && root.panel.customAvatarRejected
                            Accessible.role: Accessible.AlertMessage
                            Accessible.id: objectName
                        }
                    }
                }
            }
        }
    }
    Item {
        Layout.fillHeight: true
    }
}
