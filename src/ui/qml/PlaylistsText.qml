import QtQuick

QtObject {
    readonly property string renameTitle: qsTr("Renomear playlist")
    readonly property string saveQueueTitle: qsTr("Salvar fila como playlist")
    readonly property string create: qsTr("Nova playlist")
    readonly property string title: qsTr("Playlists")
    readonly property string saveQueue: qsTr("Salvar fila como playlist…")
    readonly property string savedPlaylists: qsTr("Playlists salvas")
    readonly property string empty: qsTr("Você ainda não tem playlists. Use Nova playlist ou salve a fila como playlist.")
    readonly property string rename: qsTr("Renomear")
    readonly property string deleteAction: qsTr("Excluir")
    readonly property string visibleToRoom: qsTr("Visível para a sala")
    readonly property string tracks: qsTr("Faixas da playlist")
    readonly property string detailEyebrow: qsTr("PLAYLIST")
    readonly property string selectPlaylist: qsTr("Selecione uma playlist.")
    readonly property string emptyPlaylist: qsTr("Esta playlist está vazia. Adicione arquivos ou as faixas da fila.")
    readonly property string moveTrackUp: qsTr("Mover faixa para cima")
    readonly property string moveTrackDown: qsTr("Mover faixa para baixo")
    readonly property string remove: qsTr("Remover da playlist")
    readonly property string removeTrack: qsTr("Remover faixa da playlist")
    readonly property string locate: qsTr("Localizar arquivo…")
    readonly property string addFiles: qsTr("Adicionar arquivos…")
    readonly property string addCurrentQueue: qsTr("Adicionar faixas da fila")
    readonly property string addToQueue: qsTr("Adicionar à fila")
    readonly property string retrySave: qsTr("Tentar salvar novamente")
    readonly property string reloadFromDisk: qsTr("Recarregar do disco")
    readonly property string discardEdit: qsTr("Descartar alterações…")
    readonly property string retryLoad: qsTr("Tentar carregar novamente")
    readonly property string close: qsTr("Fechar")
    readonly property string name: qsTr("Nome da playlist")
    readonly property string selectionChanged: qsTr("A playlist selecionada mudou. Cancele e escolha a playlist novamente.")
    readonly property string editRejected: qsTr("Não foi possível fazer essa alteração. Confira o nome e tente novamente.")
    readonly property string cancel: qsTr("Cancelar")
    readonly property string save: qsTr("Salvar")
    readonly property string deletePlaylist: qsTr("Excluir playlist")
    readonly property string confirmDelete: qsTr("Excluir “%1”?")
    readonly property string deleteAdvice: qsTr("Só a playlist é excluída. Os arquivos, a biblioteca e a fila continuam como estão.")
    readonly property string deleteRejected: qsTr("Não foi possível excluir a playlist agora. Tente novamente.")
    readonly property string discardTitle: qsTr("Descartar alterações?")
    readonly property string confirmDiscard: qsTr("Descartar alterações?")
    readonly property string discardAdvice: qsTr("As alterações não salvas serão descartadas. Se uma tentativa anterior já tiver gravado parte delas, essa parte continua salva.")
    readonly property string confirmDiscardAction: qsTr("Descartar alterações")
    readonly property string dotPair: qsTr("%1 · %2")
    readonly property string playName: qsTr("Tocar a playlist %1 agora")
    readonly property string enqueueName: qsTr("Adicionar a playlist %1 à fila")
    readonly property string roomVisibilityDescription: qsTr("Quem está na sua sala pode ver esta playlist e, com permissão, adicionar faixas dela.")
    readonly property string inRoom: qsTr("na sala")
    readonly property string renameAction: qsTr("Renomear…")
    readonly property string deleteMenuAction: qsTr("Excluir playlist…")
    readonly property string createAdvice: qsTr("A playlist nova começa vazia. Depois, adicione arquivos ou as faixas da fila.")
    readonly property string saveQueueAdvice: qsTr("As faixas da fila entram na playlist nova, na mesma ordem. A fila continua como está.")
    readonly property string renameAdvice: qsTr("Só o nome muda. As faixas continuam na playlist.")

    readonly property string noTracks: qsTr("Nenhuma faixa")

    // “Nenhuma faixa”, “1 faixa”, “23 faixas”: the plural lives in the translation file.
    function trackCount(count) {
        if (count === 0)
            return noTracks;
        return qsTr("%n faixa", "Quantidade de faixas da playlist", count);
    }
    // The name a screen reader hears for a list of the chooser: its name, its size and, when the room sees it, that too.
    function rowName(name, count, visible) {
        const sized = navigation.fillTwo(navigation.titleAndArtist, name, trackCount(count));
        if (!visible)
            return sized;
        return navigation.fillTwo(navigation.titleAndArtist, sized, visibleToRoom);
    }
    function deleteQuestion(name) {
        return confirmDelete.arg(name);
    }
    // The sentence under the name field: what the name is for in each mode of the dialog.
    function nameAdvice(mode) {
        switch (mode) {
        case "rename":
            return renameAdvice;
        case "saveQueue":
            return saveQueueAdvice;
        default:
            return createAdvice;
        }
    }

    // The line under a track whose file is gone: the reason and the path, one pass so a placeholder in the path stays literal.
    function missingEntry(path) {
        return navigation.fillTwo(dotPair, errors.sourceUnavailableTitle, path);
    }

    property NavigationText navigation: NavigationText {}
    property ErrorText errors: ErrorText {}
}
