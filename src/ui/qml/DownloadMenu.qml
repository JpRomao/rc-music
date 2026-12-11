pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// The Mais ações menu of a download: the information, the edition of its song, then the review when it is not the card's
// own action, the validation and its release and, apart, the removal from the list or the end of the recovery. Only what
// applies is there. Every item checks its own state before it asks; the page checks that the download is still the one
// the menu opened for.
AuroraMenu {
    id: root

    // The prefix of every item id.
    property string controlId
    // The download the menu acts on; the page clears it when the download leaves or changes.
    property string jobId
    readonly property bool targetValid: jobId.length > 0
    // The card's row identity is current (its binding and its job).
    property bool identityCurrent: false
    // The binding can describe its downloads.
    property bool informationAvailable: false
    // What edits the information of a song; this download leaves one.
    property var songEdit: null
    property bool editShown: false
    property bool reviewShown: false
    property string reviewText
    property bool reviewEnabled: false
    property bool reviewBusy: false
    property bool canValidateMedia: false
    property bool validationBusy: false
    property bool canReleaseValidation: false
    property string releaseText
    property bool removeShown: false
    property bool removeEnabled: false
    property bool canDiscardPartials: false

    signal informationRequested
    signal reviewRequested
    signal validateRequested
    signal releaseRequested
    signal removeRequested
    signal discardRequested

    objectName: controlId + "-menu"

    DownloadText {
        id: labels
    }

    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-information"
        iconName: "info"
        text: labels.information
        enabled: root.targetValid && root.identityCurrent && root.informationAvailable
        onTriggered: {
            if (enabled)
                root.informationRequested();
        }
    }
    SongEditMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-edit"
        songEdit: root.songEdit
        jobId: root.jobId
        shown: root.editShown
        targetValid: root.targetValid && root.identityCurrent
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-review"
        iconName: "check-circle"
        text: root.reviewText
        visible: root.reviewShown
        enabled: visible && root.targetValid && root.reviewEnabled
        height: visible ? implicitHeight : 0
        onTriggered: {
            if (enabled)
                root.reviewRequested();
        }
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-validate"
        iconName: "file-audio"
        text: labels.validateMedia
        visible: root.canValidateMedia
        enabled: visible && root.targetValid && !root.validationBusy && root.identityCurrent
        height: visible ? implicitHeight : 0
        onTriggered: {
            if (enabled)
                root.validateRequested();
        }
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-release"
        iconName: "close"
        text: root.releaseText
        visible: root.canReleaseValidation
        enabled: visible && root.targetValid && root.identityCurrent
        height: visible ? implicitHeight : 0
        onTriggered: {
            if (enabled)
                root.releaseRequested();
        }
    }
    // Information is always above it and an item that takes something away is below: the line never sits at an edge.
    AuroraMenuSeparator {
        objectName: root.controlId + "-menu-separator"
        contract: root.contract
        visible: root.removeShown || root.canDiscardPartials
        height: visible ? implicitHeight : 0
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-remove"
        iconName: "trash"
        text: labels.removeFromList
        danger: true
        visible: root.removeShown
        enabled: visible && root.targetValid && root.removeEnabled && root.identityCurrent
        height: visible ? implicitHeight : 0
        onTriggered: {
            if (enabled)
                root.removeRequested();
        }
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-discard"
        iconName: "trash"
        text: labels.discardPartials
        danger: true
        visible: root.canDiscardPartials
        // Not while the files are being checked.
        enabled: visible && root.targetValid && !root.reviewBusy && root.identityCurrent
        height: visible ? implicitHeight : 0
        onTriggered: {
            if (enabled)
                root.discardRequested();
        }
    }
}
