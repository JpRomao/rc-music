pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// The information of a song, or of a download on its way: name, artist, album, year and track. openForm() starts with
// what the binding has; the dialog stays open while the binding refuses a field.
AuroraDialog {
    id: dialog

    required property var songEdit
    // The fields the last save refused.
    property var refused: []

    controlId: "song-edit"
    title: labels.title
    initialFocusItem: titleField.input

    function openForm() {
        refused = [];
        fill(titleField, songEdit.title);
        fill(artistField, songEdit.artist);
        fill(albumField, songEdit.album);
        fill(yearField, songEdit.year);
        fill(trackField, songEdit.track);
        open();
    }
    function fill(field, value) {
        field.text = value;
        // A long value is read from its start.
        field.input.cursorPosition = 0;
    }
    function save() {
        refused = songEdit.save(titleField.text, artistField.text, albumField.text, yearField.text, trackField.text);
        if (refused.length === 0) {
            close();
            return;
        }
        const field = [titleField, artistField, albumField, yearField, trackField].find(entry => entry.hasError);
        if (field)
            field.input.forceActiveFocus(Qt.TabFocusReason);
    }
    function errorOf(field, text) {
        return refused.indexOf(field) >= 0 ? text : "";
    }

    component Labeled: ColumnLayout {
        id: labeled
        required property ShellUiContract contract
        required property string label
        spacing: 4
        AuroraFieldLabel {
            contract: labeled.contract
            secondary: true
            text: labeled.label
        }
    }

    Text {
        objectName: "song-edit-advice"
        width: parent ? parent.width : implicitWidth
        text: labels.advice
        textFormat: Text.PlainText
        color: dialog.contract.textPrimaryColor
        font.family: dialog.contract.bodyFontFamily
        font.pixelSize: dialog.contract.typeBody
        wrapMode: Text.Wrap
    }
    Labeled {
        width: parent ? parent.width : implicitWidth
        contract: dialog.contract
        label: labels.songTitle
        AuroraTextField {
            id: titleField
            Layout.fillWidth: true
            contract: dialog.contract
            controlId: "song-edit-title"
            label: labels.songTitle
            placeholderText: dialog.songEdit !== null ? dialog.songEdit.fileName : ""
            errorText: dialog.errorOf("title", labels.textTooLong)
            onAccepted: dialog.save()
        }
    }
    Labeled {
        width: parent ? parent.width : implicitWidth
        contract: dialog.contract
        label: labels.artist
        AuroraTextField {
            id: artistField
            Layout.fillWidth: true
            contract: dialog.contract
            controlId: "song-edit-artist"
            label: labels.artist
            errorText: dialog.errorOf("artist", labels.textTooLong)
            onAccepted: dialog.save()
        }
    }
    Labeled {
        width: parent ? parent.width : implicitWidth
        contract: dialog.contract
        label: labels.album
        AuroraTextField {
            id: albumField
            Layout.fillWidth: true
            contract: dialog.contract
            controlId: "song-edit-album"
            label: labels.album
            errorText: dialog.errorOf("album", labels.textTooLong)
            onAccepted: dialog.save()
        }
    }
    RowLayout {
        width: parent ? parent.width : implicitWidth
        spacing: 16
        Labeled {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop
            contract: dialog.contract
            label: labels.year
            AuroraTextField {
                id: yearField
                Layout.fillWidth: true
                contract: dialog.contract
                controlId: "song-edit-year"
                label: labels.year
                errorText: dialog.errorOf("year", labels.numberInvalid)
                onAccepted: dialog.save()
            }
        }
        Labeled {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop
            contract: dialog.contract
            label: labels.track
            AuroraTextField {
                id: trackField
                Layout.fillWidth: true
                contract: dialog.contract
                controlId: "song-edit-track"
                label: labels.track
                errorText: dialog.errorOf("track", labels.numberInvalid)
                onAccepted: dialog.save()
            }
        }
    }

    actions: [
        AuroraButton {
            contract: dialog.contract
            controlId: "song-edit-cancel"
            kind: AuroraButton.Quiet
            text: controls.cancel
            onClicked: dialog.close()
        },
        AuroraButton {
            contract: dialog.contract
            controlId: "song-edit-save"
            kind: AuroraButton.Primary
            text: labels.save
            onClicked: dialog.save()
        }
    ]

    SongEditText {
        id: labels
    }
    ControlsText {
        id: controls
    }
}
