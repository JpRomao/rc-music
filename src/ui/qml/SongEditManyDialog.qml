pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MusicPlayer.M0

// The artist, album and year of several songs at once. A field starts with what all the songs share, or empty with a
// hint when they differ; save() sends only the fields the person changed, so the rest stays as each song had it.
AuroraDialog {
    id: dialog

    required property var songEdit
    // The fields the last save refused.
    property var refused: []
    // What each field started with, and the fields the person changed since.
    property var initial: ({})
    property var touched: ({})
    property bool filling: false
    readonly property var fields: ({
            artist: artistField,
            album: albumField,
            year: yearField
        })

    controlId: "song-edit-many"
    title: songEdit !== null ? labels.manyTitle(songEdit.manyCount) : ""
    initialFocusItem: artistField.input

    function openForm() {
        refused = [];
        initial = {
            artist: songEdit.manyArtist,
            album: songEdit.manyAlbum,
            year: songEdit.manyYear
        };
        touched = {};
        filling = true;
        for (const name in fields) {
            fields[name].text = initial[name];
            fields[name].input.cursorPosition = 0;
        }
        filling = false;
        open();
    }
    function save() {
        const changed = {};
        // A field that showed the hint is sent once changed, even emptied: that clears it in every song. A shared value
        // is sent only when it is really another one, not the same with spaces around it.
        for (const name in fields) {
            if (touched[name] && (varies(name) || fields[name].text.trim() !== initial[name].trim()))
                changed[name] = fields[name].text;
        }
        if (Object.keys(changed).length === 0) {
            close();
            return;
        }
        refused = songEdit.saveMany(changed);
        if (refused.length === 0) {
            close();
            return;
        }
        const first = [artistField, albumField, yearField].find(field => field.hasError);
        if (first)
            first.input.forceActiveFocus(Qt.TabFocusReason);
    }
    function varies(name: string): bool {
        if (name === "artist")
            return songEdit.artistVaries;
        if (name === "album")
            return songEdit.albumVaries;
        return songEdit.yearVaries;
    }
    function edited(field: Item) {
        if (filling)
            return;
        for (const name in fields) {
            if (fields[name] === field)
                touched[name] = true;
        }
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
        objectName: "song-edit-many-advice"
        width: parent ? parent.width : implicitWidth
        text: labels.manyAdvice
        textFormat: Text.PlainText
        color: dialog.contract.textPrimaryColor
        font.family: dialog.contract.bodyFontFamily
        font.pixelSize: dialog.contract.typeBody
        wrapMode: Text.Wrap
    }
    Text {
        objectName: "song-edit-many-skipped"
        width: parent ? parent.width : implicitWidth
        visible: dialog.songEdit !== null && dialog.songEdit.manySkipped > 0
        text: dialog.songEdit !== null ? labels.skipped(dialog.songEdit.manySkipped) : ""
        textFormat: Text.PlainText
        color: dialog.contract.textSecondaryColor
        font.family: dialog.contract.bodyFontFamily
        font.pixelSize: dialog.contract.typeBody
        wrapMode: Text.Wrap
    }
    Labeled {
        width: parent ? parent.width : implicitWidth
        contract: dialog.contract
        label: labels.artist
        AuroraTextField {
            id: artistField
            Layout.fillWidth: true
            contract: dialog.contract
            controlId: "song-edit-many-artist"
            onTextChanged: dialog.edited(artistField)
            label: labels.artist
            placeholderText: dialog.songEdit !== null && dialog.songEdit.artistVaries ? labels.varies : ""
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
            controlId: "song-edit-many-album"
            onTextChanged: dialog.edited(albumField)
            label: labels.album
            placeholderText: dialog.songEdit !== null && dialog.songEdit.albumVaries ? labels.varies : ""
            errorText: dialog.errorOf("album", labels.textTooLong)
            onAccepted: dialog.save()
        }
    }
    Labeled {
        // As wide as the year in the form of one song.
        width: parent ? (parent.width - 16) / 2 : implicitWidth
        contract: dialog.contract
        label: labels.year
        AuroraTextField {
            id: yearField
            Layout.fillWidth: true
            contract: dialog.contract
            controlId: "song-edit-many-year"
            onTextChanged: dialog.edited(yearField)
            label: labels.year
            placeholderText: dialog.songEdit !== null && dialog.songEdit.yearVaries ? labels.varies : ""
            errorText: dialog.errorOf("year", labels.numberInvalid)
            onAccepted: dialog.save()
        }
    }

    actions: [
        AuroraButton {
            contract: dialog.contract
            controlId: "song-edit-many-cancel"
            kind: AuroraButton.Quiet
            text: controls.cancel
            onClicked: dialog.close()
        },
        AuroraButton {
            contract: dialog.contract
            controlId: "song-edit-many-save"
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
