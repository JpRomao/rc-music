pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs as NativeDialogs
import MusicPlayer.M0

PageSurface {
    id: root
    objectName: "preferences-panel"
    required property ShellUiContract contract
    required property PlayerPresenter presenter
    property var downloads: null
    property var profile: null
    // The window is narrow: the Aurora page keeps only the title, a narrower tab column and stacked rows.
    property bool compact: false
    property int section: 0
    readonly property int profileSection: 4
    // Section for the next opening only; read and cleared in onAboutToShow.
    property int requestedSection: 0
    property bool profileNicknameRejected: false
    property bool profileNicknameSaved: false
    property bool customAvatarRejected: false
    property var directoryChoiceOwner: null
    property string announcedDefaultAppsSettingsFeedback: ""
    property bool audioOutputSelectionRejected: false
    readonly property bool downloadFolderAvailable: downloads !== null && typeof downloads.setDownloadDirectory === "function" && typeof downloads.downloadDirectoryText === "string" && downloads.downloadDirectoryText.length > 0
    readonly property bool profileSectionAvailable: profile !== null
    readonly property bool profileEditable: profileSectionAvailable && profile.available === true
    // The loaded content, null until the Loader has its item; every Settings content answers the same calls.
    readonly property var content: contentLoader.item
    readonly property bool avatarImagePickerOpen: avatarImagePicker.visible
    readonly property bool profileDraftValid: profileEditable && profile.acceptsNickname(content !== null ? content.nicknameText : "")
    readonly property bool profileDraftInvalid: profileEditable && content !== null && content.nicknameText.length > 0 && !profileDraftValid
    readonly property var audioOutputDevices: presenter.audioOutputSelectionSupported ? presenter.audioOutputDevices : []
    readonly property int selectedAudioOutputIndex: {
        const id = presenter.selectedAudioOutputId;
        if (id.length === 0)
            return 0;
        const index = audioOutputDevices.findIndex(device => device.id === id);
        return index < 0 ? -1 : index + 1;
    }
    // Room for the focus ring of the controls at the edges, kept when the page scrolls to the focused one.
    readonly property real ringBleed: 2 + contract.focusRingWidth
    revealMargin: ringBleed
    modal: !embedded
    dim: false
    focus: true
    // Embedded, the page viewport clips the content itself, and reaches sideBleed into the margins for the rings,
    // the shadows and the scroll bar: a clip here would cut them at the page edge.
    clip: !embedded
    popupType: Popup.Item
    closePolicy: Popup.CloseOnEscape
    padding: embedded ? 0 : contract.spacingUnit * 3

    NavigationText {
        id: navigationLabels
    }
    PreferencesText {
        id: labels
    }
    function focusFirst() {
        if (content !== null)
            content.focusFirst();
    }
    function chooseDownloadDirectory() {
        if (!opened || section !== 3 || content === null || !content.changeDownloadDirectoryEnabled || downloadDirectoryPicker.visible)
            return;
        directoryChoiceOwner = downloads;
        downloadDirectoryPicker.currentFolder = downloads.downloadDirectory;
        downloadDirectoryPicker.open();
        if (!downloadDirectoryPicker.visible)
            directoryChoiceOwner = null;
    }
    function finishDownloadDirectoryChoice(directory) {
        const owner = directoryChoiceOwner;
        directoryChoiceOwner = null;
        if (opened && section === 3 && downloadFolderAvailable && owner === downloads && !presenter.exiting)
            owner.setDownloadDirectory(directory);
        restoreDownloadDirectoryFocus();
    }
    function cancelDownloadDirectoryChoice() {
        directoryChoiceOwner = null;
        if (downloadDirectoryPicker.visible)
            downloadDirectoryPicker.close();
    }
    function restoreDownloadDirectoryFocus() {
        Qt.callLater(function () {
            if (root.opened && root.section === 3 && !downloadDirectoryPicker.visible && root.content !== null)
                root.content.focusDownloadDirectoryButton();
        });
    }
    function resetProfileDraft() {
        if (content !== null)
            content.nicknameText = profileEditable ? profile.nickname : "";
        profileNicknameRejected = false;
        profileNicknameSaved = false;
        customAvatarRejected = false;
    }
    function saveProfileNickname() {
        if (!opened || section !== 4 || !profileDraftValid || presenter.exiting || content === null)
            return;
        profileNicknameRejected = !profile.setNickname(content.nicknameText);
        profileNicknameSaved = !profileNicknameRejected;
        if (!profileNicknameSaved)
            return;
        content.nicknameText = profile.nickname;
        // The visible result is announced once per save; the fixture content has none to announce.
        const feedbackItem = content.profileFeedbackItem;
        if (feedbackItem !== null && feedbackItem !== undefined)
            feedbackItem.Accessible.announce(feedbackItem.text, Accessible.Polite);
    }
    function chooseCustomAvatar() {
        if (!opened || section !== 4 || !profileEditable || avatarImagePicker.visible || presenter.exiting)
            return;
        customAvatarRejected = false;
        avatarImagePicker.open();
    }
    function finishCustomAvatarChoice(file) {
        if (file !== null && opened && section === 4 && profileEditable && !presenter.exiting)
            customAvatarRejected = !profile.chooseCustomAvatar(file);
        Qt.callLater(function () {
            if (root.opened && root.section === 4 && !avatarImagePicker.visible && root.content !== null)
                root.content.focusCustomAvatarButton();
        });
    }
    function selectAudioOutput(index) {
        if (!opened || section !== 1 || !presenter.audioOutputSelectionSupported || presenter.exiting || index < 0 || index > audioOutputDevices.length)
            return;
        const id = index === 0 ? "" : audioOutputDevices[index - 1].id;
        audioOutputSelectionRejected = !presenter.selectAudioOutput(id);
    }
    function announceDefaultAppsSettingsFeedback() {
        const feedbackItem = content !== null ? content.defaultAppsSettingsFeedbackItem : null;
        const feedback = feedbackItem !== null && feedbackItem.visible ? feedbackItem.text : "";
        if (feedback.length === 0) {
            announcedDefaultAppsSettingsFeedback = "";
            return;
        }
        if (!root.opened || !root.visible || feedback === announcedDefaultAppsSettingsFeedback)
            return;
        announcedDefaultAppsSettingsFeedback = feedback;
        feedbackItem.Accessible.announce(feedback, Accessible.Assertive);
    }
    onAboutToShow: {
        section = requestedSection;
        requestedSection = 0;
        audioOutputSelectionRejected = false;
        if (content !== null)
            content.resetSecondsDrafts();
        resetProfileDraft();
    }
    blockingUiOpen: downloadDirectoryPicker.visible || avatarImagePicker.visible || content !== null && content.popupOpen
    onSurfaceOpened: focusFirst()
    onAboutToHide: {
        cancelDownloadDirectoryChoice();
        if (avatarImagePicker.visible)
            avatarImagePicker.close();
    }
    onProfileEditableChanged: {
        if (!profileSectionAvailable && section === 4) {
            section = 0;
            if (opened)
                focusFirst();
        }
        resetProfileDraft();
    }
    onDownloadsChanged: cancelDownloadDirectoryChoice()
    onSectionChanged: {
        if (section !== 3)
            cancelDownloadDirectoryChoice();
    }
    onDownloadFolderAvailableChanged: {
        if (!downloadFolderAvailable && section === 3) {
            section = 0;
            if (opened)
                focusFirst();
        }
    }
    onClosed: {
        if (content !== null)
            content.resetSecondsDrafts();
        announcedDefaultAppsSettingsFeedback = "";
    }
    NativeDialogs.FolderDialog {
        id: downloadDirectoryPicker

        objectName: "preferences-download-directory-picker"
        modality: Qt.WindowModal
        parentWindow: root.parent ? root.parent.Window.window : null
        popupType: Popup.Item
        title: labels.chooseDownloadDirectory

        onAccepted: root.finishDownloadDirectoryChoice(selectedFolder)
        onRejected: {
            root.directoryChoiceOwner = null;
            root.restoreDownloadDirectoryFocus();
        }
    }
    NativeDialogs.FileDialog {
        id: avatarImagePicker

        objectName: "preferences-avatar-image-picker"
        modality: Qt.WindowModal
        parentWindow: root.parent ? root.parent.Window.window : null
        popupType: Popup.Item
        title: profileLabels.chooseCustomAvatar
        nameFilters: [profileLabels.customAvatarFilter]
        fileMode: NativeDialogs.FileDialog.OpenFile

        onAccepted: root.finishCustomAvatarChoice(selectedFile)
        onRejected: root.finishCustomAvatarChoice(null)
    }
    ProfileText {
        id: profileLabels
    }
    background: Rectangle {
        // Inline Aurora pages sit on the canvas; the legacy dialog keeps its card.
        color: root.embedded ? root.contract.canvasColor : root.contract.surfaceRaisedColor
        radius: root.embedded ? 0 : root.contract.radiusMedium
        border.width: root.embedded ? 0 : 1
        border.color: root.contract.borderColor
    }
    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: root.contract.panelTransitionMs
        }
    }
    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1
            to: 0
            duration: root.contract.panelTransitionMs
        }
    }
    contentItem: Loader {
        id: contentLoader

        Accessible.role: root.embedded ? Accessible.Pane : Accessible.Dialog
        Accessible.name: root.embedded ? navigationLabels.settings : root.contract.preferencesTitle
        objectName: "preferences-content"
        sourceComponent: root.embedded ? root.auroraContent : root.legacyContent
    }
    // The fixture dialog keeps its content; the inline page draws the Aurora one.
    property Component legacyContent: Component {
        PreferencesLegacyContent {
            panel: root
        }
    }
    property Component auroraContent: Component {
        PreferencesAuroraContent {
            panel: root
        }
    }
}
