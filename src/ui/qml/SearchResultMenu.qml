pragma ComponentBehavior: Bound

import QtQuick
import MusicPlayer.M0

// The menu of an online search result: download it (unless it was already requested) or open it on YouTube. The page
// keeps the target in step with the list and closes the menu when the result leaves it; every item checks its own
// state again before it acts, so a late activation of a dismissed menu does nothing.
AuroraMenu {
    id: root

    // The prefix of every item id.
    property string controlId
    // The result the menu is for; empty when it has none.
    property string videoId
    // True once the download of that result was sent to Activity.
    property bool requested: false
    // False when the search cannot run (the downloads component is off).
    property bool available: true
    // True while a download request is being sent: only one at a time.
    property bool requesting: false
    readonly property bool targetValid: videoId.length > 0

    signal downloadRequested
    signal previewRequested

    implicitWidth: 248

    SearchText {
        id: labels
    }

    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-download"
        iconName: "activity"
        text: labels.download
        enabled: root.targetValid && !root.requested && root.available && !root.requesting
        Accessible.description: root.requested ? labels.requestedName.replace(/%1/g, () => root.title) : ""
        onTriggered: {
            if (enabled)
                root.downloadRequested();
        }
    }
    AuroraMenuItem {
        contract: root.contract
        controlId: root.controlId + "-menu-preview"
        iconName: "youtube"
        text: labels.preview
        enabled: root.targetValid && root.available
        onTriggered: {
            if (enabled)
                root.previewRequested();
        }
    }
}
