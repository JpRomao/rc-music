pragma ComponentBehavior: Bound

import QtQml
import QtQml.Models

// The downloads marked to leave the list, or to act on their songs. Only what the list shows and lets go, or what
// keeps a song when songsMarkable, can be marked: a mark whose download leaves the list, or can no longer be marked,
// goes away.
QtObject {
    id: root

    // The list as it is shown: its rows have the jobId, canRemove and canEditSong roles.
    required property var model
    // Whether the downloads that keep a song can be marked for what is done with songs.
    property bool songsMarkable: false
    property bool active: false
    // The marked ids, in the order they were marked.
    property var marked: []
    // The ids that can leave the list, that keep a song, and that can be marked, in the order of the list.
    property var removable: []
    property var songs: []
    property var markable: []
    // The marked ids each action applies to, in the order of the list.
    readonly property var removableMarked: removable.filter(id => marked.includes(id))
    readonly property var songMarked: songs.filter(id => marked.includes(id))

    function begin() {
        refresh();
        marked = [];
        active = true;
    }
    function end() {
        active = false;
        marked = [];
    }
    function toggle(jobId: string) {
        if (!markable.includes(jobId))
            return;
        marked = marked.includes(jobId) ? marked.filter(id => id !== jobId) : marked.concat([jobId]);
    }
    function markAll() {
        refresh();
        marked = markable.slice();
    }
    function refresh() {
        const leaving = [];
        const withSong = [];
        const ids = [];
        for (let index = 0; index < rows.count; ++index) {
            const row = rows.objectAt(index) as Row;
            if (!row)
                continue;
            if (row.canRemove)
                leaving.push(row.jobId);
            if (row.canEditSong)
                withSong.push(row.jobId);
            if (row.canRemove || (songsMarkable && row.canEditSong))
                ids.push(row.jobId);
        }
        if (leaving.join() !== removable.join())
            removable = leaving;
        if (withSong.join() !== songs.join())
            songs = withSong;
        if (ids.join() !== markable.join())
            markable = ids;
        const kept = marked.filter(id => ids.includes(id));
        if (kept.length !== marked.length)
            marked = kept;
    }
    // Once the change is done: a list that is rebuilt whole keeps the marks of what it still shows.
    function refreshLater() {
        Qt.callLater(refresh);
    }

    component Row: QtObject {
        required property string jobId
        required property bool canRemove
        required property bool canEditSong
    }
    onSongsMarkableChanged: refreshLater()

    readonly property Instantiator rows: Instantiator {
        model: root.model

        delegate: Row {
            onCanRemoveChanged: root.refreshLater()
            onCanEditSongChanged: root.refreshLater()
        }
        onObjectAdded: root.refreshLater()
        onObjectRemoved: root.refreshLater()
    }
}
