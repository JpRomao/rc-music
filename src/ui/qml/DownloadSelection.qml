pragma ComponentBehavior: Bound

import QtQml
import QtQml.Models

// The downloads marked to leave the list. Only what the list shows and lets go can be marked: a mark whose download
// leaves the list, or can no longer leave it, goes away.
QtObject {
    id: root

    // The list as it is shown: its rows have the jobId and canRemove roles.
    required property var model
    property bool active: false
    // The marked ids, in the order they were marked.
    property var marked: []
    // Every id that can be marked, in the order of the list.
    property var removable: []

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
        if (!removable.includes(jobId))
            return;
        marked = marked.includes(jobId) ? marked.filter(id => id !== jobId) : marked.concat([jobId]);
    }
    function markAll() {
        refresh();
        marked = removable.slice();
    }
    function refresh() {
        const ids = [];
        for (let index = 0; index < rows.count; ++index) {
            const row = rows.objectAt(index) as Row;
            if (row && row.canRemove)
                ids.push(row.jobId);
        }
        if (ids.join() !== removable.join())
            removable = ids;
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
    }
    readonly property Instantiator rows: Instantiator {
        model: root.model

        delegate: Row {
            onCanRemoveChanged: root.refreshLater()
        }
        onObjectAdded: root.refreshLater()
        onObjectRemoved: root.refreshLater()
    }
}
