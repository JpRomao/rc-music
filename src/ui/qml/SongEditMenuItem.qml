import QtQuick
import MusicPlayer.M0

// "Editar informações…" of a song, by its file, or of a download, by its job. It asks the binding once the menu is
// gone, so the dialog gives the focus back to the page. Without the binding it is not there.
AuroraMenuItem {
    id: item

    property var songEdit: null
    property string path
    property string jobId
    // The target has something to edit.
    property bool shown: true
    // The file is there.
    property bool available: true
    // The menu still names its target.
    property bool targetValid: true
    readonly property bool editable: jobId.length > 0 || (songEdit !== null && path.length > 0 && songEdit.canEdit(path))
    // What the menu was asked to edit, kept until it closes: its owner forgets the target then.
    property string pendingPath
    property string pendingJobId

    iconName: "pencil"
    text: labels.action
    visible: songEdit !== null && shown
    enabled: visible && targetValid && available && editable
    height: visible ? implicitHeight : 0
    Accessible.description: !available ? labels.fileMissing : (editable ? "" : labels.onlyMp3)
    onTriggered: {
        if (enabled) {
            pendingPath = path;
            pendingJobId = jobId;
        }
    }

    function ask(wantedPath, wantedJobId) {
        if (songEdit === null)
            return;
        if (wantedJobId.length > 0)
            songEdit.editDownload(wantedJobId);
        else if (wantedPath.length > 0)
            songEdit.editFile(wantedPath);
    }

    Connections {
        target: item.menu
        function onClosed() {
            const wantedPath = item.pendingPath;
            const wantedJobId = item.pendingJobId;
            item.pendingPath = "";
            item.pendingJobId = "";
            Qt.callLater(item.ask, wantedPath, wantedJobId);
        }
    }
    SongEditText {
        id: labels
    }
}
