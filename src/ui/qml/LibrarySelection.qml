import QtQml

// The library tracks marked for a batch action. Only what the filter shows can be marked: a mark whose track the
// filter hides, or that leaves the library, goes away.
QtObject {
    id: root

    // The library's list model: recordIds() gives the tracks it shows, in order.
    property var model: null
    property bool active: false
    // The marked ids, in the order they were marked.
    property var marked: []
    // The last track a click marked or unmarked: Shift+click marks from it.
    property string anchorId: ""

    function visibleIds() {
        return model !== null ? model.recordIds() : [];
    }
    function begin() {
        marked = [];
        anchorId = "";
        active = true;
    }
    function end() {
        active = false;
        marked = [];
        anchorId = "";
    }
    function toggle(id: string) {
        if (!visibleIds().includes(id))
            return;
        active = true;
        marked = marked.includes(id) ? marked.filter(known => known !== id) : marked.concat([id]);
        anchorId = id;
    }
    // Marks every track shown from the last one clicked to this one.
    function extendTo(id: string) {
        const ids = visibleIds();
        const to = ids.indexOf(id);
        const from = ids.indexOf(anchorId);
        if (to < 0)
            return;
        if (from < 0) {
            toggle(id);
            return;
        }
        active = true;
        const already = new Set(marked);
        marked = marked.concat(ids.slice(Math.min(from, to), Math.max(from, to) + 1).filter(known => !already.has(known)));
        anchorId = id;
    }
    function markAll() {
        marked = visibleIds();
    }
    // The marks in the order the list shows them: the actions keep that order.
    function ordered() {
        const chosen = new Set(marked);
        return visibleIds().filter(id => chosen.has(id));
    }
    function refresh() {
        if (marked.length === 0 && anchorId.length === 0)
            return;
        const ids = new Set(visibleIds());
        const kept = marked.filter(id => ids.has(id));
        if (kept.length !== marked.length)
            marked = kept;
        if (!ids.has(anchorId))
            anchorId = "";
    }

    // Rows leave when the filter narrows or a track leaves the library; a filter change may also reset the model.
    readonly property Connections watch: Connections {
        target: root.model
        ignoreUnknownSignals: true

        function onRowsRemoved() {
            Qt.callLater(root.refresh);
        }
        function onModelReset() {
            Qt.callLater(root.refresh);
        }
    }
}
