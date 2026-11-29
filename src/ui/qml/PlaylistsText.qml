import QtQuick

QtObject {
    readonly property string renameTitle: qsTr("Renomear playlist")
    readonly property string saveQueueTitle: qsTr("Salvar fila como playlist")
    readonly property string create: qsTr("Nova playlist")
    readonly property string title: qsTr("Playlists")
    readonly property string saveQueue: qsTr("Salvar fila como…")
    readonly property string savedPlaylists: qsTr("Playlists salvas")
    readonly property string trackCount: qsTr("%1 faixas")
    readonly property string empty: qsTr("Suas playlists aparecerão aqui.")
    readonly property string rename: qsTr("Renomear")
    readonly property string deleteAction: qsTr("Excluir")
    readonly property string visibleToRoom: qsTr("Visível para a sala")
    readonly property string tracks: qsTr("Faixas da playlist")
    readonly property string detailEyebrow: qsTr("PLAYLIST")
    readonly property string selectPlaylist: qsTr("Selecione uma playlist.")
    readonly property string emptyPlaylist: qsTr("Esta playlist está vazia.")
    readonly property string moveTrackUp: qsTr("Mover faixa para cima")
    readonly property string moveTrackDown: qsTr("Mover faixa para baixo")
    readonly property string remove: qsTr("Remover")
    readonly property string removeTrack: qsTr("Remover faixa da playlist")
    readonly property string locate: qsTr("Localizar arquivo…")
    readonly property string addFiles: qsTr("Adicionar arquivos…")
    readonly property string addCurrentQueue: qsTr("Adicionar fila atual")
    readonly property string addToQueue: qsTr("Adicionar à fila")
    readonly property string retrySave: qsTr("Tentar salvar")
    readonly property string reloadFromDisk: qsTr("Recarregar do disco")
    readonly property string discardEdit: qsTr("Descartar edição…")
    readonly property string retryLoad: qsTr("Tentar abrir novamente")
    readonly property string close: qsTr("Fechar")
    readonly property string name: qsTr("Nome da playlist")
    readonly property string selectionChanged: qsTr("A seleção mudou. Cancele e escolha a playlist novamente.")
    readonly property string editRejected: qsTr("Não foi possível aceitar esta alteração. Confira o nome e o estado das playlists.")
    readonly property string cancel: qsTr("Cancelar")
    readonly property string save: qsTr("Salvar")
    readonly property string deletePlaylist: qsTr("Excluir playlist")
    readonly property string confirmDelete: qsTr("Excluir playlist?")
    readonly property string deleteAdvice: qsTr("Somente a lista será excluída. Os arquivos de áudio e a fila atual serão mantidos.")
    readonly property string deleteRejected: qsTr("Não foi possível aceitar a exclusão. Confira o estado das playlists.")
    readonly property string discardTitle: qsTr("Descartar edição pendente")
    readonly property string confirmDiscard: qsTr("Descartar edição pendente?")
    readonly property string discardAdvice: qsTr("A edição em memória será descartada. Uma tentativa de salvamento anterior pode já ter gravado a edição no disco.")
    readonly property string confirmDiscardAction: qsTr("Descartar edição")
    readonly property string dotPair: qsTr("%1 · %2")

    // The line under a track whose file is gone: the reason and the path, one pass so a placeholder in the path stays literal.
    function missingEntry(path) {
        return navigation.fillTwo(dotPair, errors.sourceUnavailableTitle, path);
    }

    property NavigationText navigation: NavigationText {}
    property ErrorText errors: ErrorText {}
}
