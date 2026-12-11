import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// Asks for the names of a music before it is downloaded and for the playlist it joins. Everything but the playlist
// comes filled in. The file name follows the music and the artist until the person writes another one.
AuroraDialog {
    id: dialog

    property var onlineSearch: null
    property var playlists: null
    property string videoId: ""
    // The lists as they were when the form opened, so the chosen row never changes meaning under the person.
    property var listedPlaylists: []
    property bool fileNameEdited: false
    // Why the last attempt was refused; the form stays open with it.
    property string refusal: ""
    readonly property string music: musicField.text.trim()
    readonly property string artist: artistField.text.trim()
    readonly property string defaultFileName: labels.fileNameFor(music, artist)
    readonly property bool ready: music.length > 0 && artist.length > 0 && onlineSearch !== null && onlineSearch.available && !onlineSearch.requesting

    controlId: "search-download-form"
    title: labels.formTitle
    initialFocusItem: musicField.input
    // The button that opened the form leaves the row once the music is requested: the page takes the focus back.
    restoresFocus: false

    onDefaultFileNameChanged: {
        if (!fileNameEdited)
            fileField.text = defaultFileName;
    }

    function openFor(id, videoTitle, suggestion) {
        videoId = id;
        subtitle = videoTitle;
        refusal = "";
        fileNameEdited = false;
        musicField.text = suggestion.music;
        artistField.text = suggestion.artist;
        fileField.text = defaultFileName;
        listedPlaylists = playlists !== null && playlists.ready ? playlists.playlists : [];
        playlistField.currentIndex = 0;
        open();
    }
    function accept() {
        if (!ready)
            return;
        const list = playlistField.currentIndex > 0 ? listedPlaylists[playlistField.currentIndex - 1].id : "";
        if (onlineSearch.download(videoId, music, artist, fileField.text, list))
            close();
        else
            refusal = onlineSearch.statusText;
    }

    ColumnLayout {
        width: parent ? parent.width : implicitWidth
        spacing: 4
        AuroraFieldLabel {
            contract: dialog.contract
            text: labels.musicField
        }
        AuroraTextField {
            id: musicField
            Layout.fillWidth: true
            contract: dialog.contract
            controlId: "search-download-music"
            label: labels.musicField
            maximumLength: 200
            errorText: dialog.music.length === 0 ? labels.musicMissing : ""
            onAccepted: dialog.accept()
        }
    }
    ColumnLayout {
        width: parent ? parent.width : implicitWidth
        spacing: 4
        AuroraFieldLabel {
            contract: dialog.contract
            text: labels.artistField
        }
        AuroraTextField {
            id: artistField
            Layout.fillWidth: true
            contract: dialog.contract
            controlId: "search-download-artist"
            label: labels.artistField
            maximumLength: 200
            errorText: dialog.artist.length === 0 ? labels.artistMissing : ""
            onAccepted: dialog.accept()
        }
    }
    ColumnLayout {
        width: parent ? parent.width : implicitWidth
        spacing: 4
        AuroraFieldLabel {
            contract: dialog.contract
            text: labels.fileField
        }
        AuroraTextField {
            id: fileField
            Layout.fillWidth: true
            contract: dialog.contract
            controlId: "search-download-file"
            label: labels.fileField
            maximumLength: 403
            placeholderText: dialog.defaultFileName
            onAccepted: dialog.accept()
        }
        Connections {
            target: fileField.input
            function onTextEdited() {
                dialog.fileNameEdited = fileField.text.trim().length > 0;
            }
        }
    }
    ColumnLayout {
        width: parent ? parent.width : implicitWidth
        spacing: 4
        AuroraFieldLabel {
            contract: dialog.contract
            text: labels.playlistField
        }
        AuroraSelect {
            id: playlistField
            Layout.fillWidth: true
            contract: dialog.contract
            controlId: "search-download-playlist"
            label: labels.playlistField
            model: [labels.noPlaylist].concat(dialog.listedPlaylists.map(list => list.name))
        }
    }
    AuroraFeedback {
        objectName: "search-download-refusal"
        contract: dialog.contract
        tone: AuroraFeedback.Error
        maximumWidth: parent ? parent.width : -1
        text: dialog.refusal
    }

    actions: [
        AuroraButton {
            contract: dialog.contract
            controlId: "search-download-cancel"
            kind: AuroraButton.Quiet
            text: controls.cancel
            onClicked: dialog.close()
        },
        AuroraButton {
            contract: dialog.contract
            controlId: "search-download-confirm"
            kind: AuroraButton.Primary
            iconName: "activity"
            text: labels.download
            enabled: dialog.ready
            onClicked: dialog.accept()
        }
    ]

    SearchText {
        id: labels
    }
    ControlsText {
        id: controls
    }
}
