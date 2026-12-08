import QtQml

QtObject {
    readonly property string close: qsTr("Fechar")
    readonly property string cancel: qsTr("Cancelar")
    readonly property string moreActions: qsTr("Mais ações")
    readonly property string moreActionsFor: qsTr("Mais ações para %1")

    // Tooltip of a control: the name and, when it exists, the description (reason or shortcut).
    function toolTip(name: string, description: string): string {
        if (description.length === 0)
            return name;
        return navigation.fillTwo(qsTr("%1 — %2"), name, description);
    }

    // Accessible name of a notice: title and text, when both exist.
    function noticeName(title: string, text: string): string {
        if (title.length === 0 || text.length === 0)
            return title + text;
        return navigation.fillTwo(qsTr("%1. %2"), title, text);
    }

    // Two sentences in one description: the failure first, then what the action does. fillTwo fills both in one
    // pass, so a placeholder inside the first value is never replaced by the second.
    function sentencePair(first: string, second: string): string {
        if (first.length === 0 || second.length === 0)
            return first + second;
        return navigation.fillTwo(qsTr("%1 %2"), first, second);
    }

    property NavigationText navigation: NavigationText {}
}
