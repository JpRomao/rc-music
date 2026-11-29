import QtQuick
import MusicPlayer.M0

// What the app knows about one download, as plain text to read, select and copy. The owner gives the text,
// keeps it current and says how the last copy went; the dialog asks for the copy.
AuroraDialog {
    id: dialog

    enum CopyState {
        None,
        Copied,
        Failed
    }

    property string text
    property int copyState: DownloadInformationDialog.CopyState.None

    readonly property DownloadText labels: DownloadText {}

    signal copyRequested

    function copyFeedback(): string {
        switch (dialog.copyState) {
        case DownloadInformationDialog.CopyState.Copied:
            return dialog.labels.copied;
        case DownloadInformationDialog.CopyState.Failed:
            return dialog.labels.copyFailed;
        }
        return "";
    }

    controlId: "download-information-dialog"
    title: dialog.labels.information
    preferredWidth: 560

    AuroraTextArea {
        // The area wraps, so it takes the width of the body.
        width: parent ? parent.width : implicitWidth
        contract: dialog.contract
        controlId: "download-information-text"
        label: dialog.labels.information
        text: dialog.text
        readOnly: true
        wraps: true
        visibleLines: 10
    }
    AuroraFeedback {
        objectName: "download-copy-feedback"
        contract: dialog.contract
        tone: dialog.copyState === DownloadInformationDialog.CopyState.Failed ? AuroraFeedback.Error : AuroraFeedback.Success
        text: dialog.copyFeedback()
        maximumWidth: parent ? parent.width : -1
    }

    actions: [
        AuroraButton {
            contract: dialog.contract
            controlId: "download-copy-information"
            kind: AuroraButton.Tonal
            iconName: "copy"
            text: dialog.labels.copyInformation
            onClicked: dialog.copyRequested()
        }
    ]
}
