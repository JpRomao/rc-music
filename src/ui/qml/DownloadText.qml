import QtQuick

QtObject {
    readonly property string archive: qsTr("Arquivar encerrados")
    readonly property string archiveAdvice: qsTr("Os downloads encerrados saem da lista. Os MP3, as letras salvas e a fila continuam como estão. O RC Music continua lembrando desses pedidos para não baixar o mesmo novamente.")
    readonly property string archiveTitle: qsTr("Arquivar downloads encerrados?")
    readonly property string confirmArchive: qsTr("Arquivar")
    readonly property string cancel: qsTr("Cancelar")
    readonly property string close: qsTr("Fechar downloads")
    readonly property string closeWithoutSave: qsTr("Sair sem salvar o histórico…")
    readonly property string closeWithoutSaveAdvice: qsTr("O histórico de downloads não foi salvo, e as últimas mudanças podem se perder. Nenhum arquivo será apagado.")
    readonly property string closeWithoutSaveTitle: qsTr("Sair sem salvar o histórico?")
    readonly property string closeWithoutSaveAction: qsTr("Sair sem salvar")
    readonly property string empty: qsTr("Nenhum download ainda.")
    readonly property string emptyActive: qsTr("Nenhum download em andamento.")
    readonly property string emptyCompleted: qsTr("Nenhum download concluído.")
    readonly property string emptyErrors: qsTr("Nenhum download com erro.")
    readonly property string emptyQueued: qsTr("Nenhum download aguardando.")
    readonly property string filterActive: qsTr("Baixando")
    readonly property string filterAll: qsTr("Todos")
    readonly property string filterChoice: qsTr("Filtrar atividade")
    readonly property string filterCompleted: qsTr("Concluídos")
    readonly property string filterErrors: qsTr("Com erro")
    readonly property string filterQueued: qsTr("Aguardando")
    readonly property string openFolder: qsTr("Abrir pasta de downloads")
    readonly property string keepOpen: qsTr("Voltar")
    readonly property string cancelDiscard: qsTr("Cancelar")
    readonly property string confirmDiscard: qsTr("Encerrar recuperação")
    readonly property string cancelValidation: qsTr("Cancelar validação")
    readonly property string progress: qsTr("Progresso do download")
    readonly property string discardPartials: qsTr("Encerrar recuperação…")
    readonly property string discardPartialsAdvice: qsTr("O RC Music confere os arquivos novamente e pode apagar os temporários deste download que ainda existirem. O MP3 final, se existir, continua. Depois de encerrar todos os itens, você pode arquivar o download.")
    readonly property string discardWithoutFilesAdvice: qsTr("A verificação não encontrou os arquivos deste download. O RC Music confere mais uma vez antes de encerrar. Depois de encerrar todos os itens, você pode arquivar o download.")
    readonly property string discardTitle: qsTr("Encerrar a recuperação deste download?")
    readonly property string reviewFiles: qsTr("Verificar arquivos")
    readonly property string reviewingFiles: qsTr("Verificando arquivos…")
    readonly property string reviewFilesAgain: qsTr("Verificar novamente")
    readonly property string validateMedia: qsTr("Validar MP3")
    readonly property string releaseValidation: qsTr("Liberar validação")
    readonly property string importRecovered: qsTr("Adicionar à fila")
    readonly property string importRecoveredAction: qsTr("Adicionar à fila…")
    readonly property string importRecoveredAdvice: qsTr("O MP3 validado vai para a fila, sem começar a tocar. O arquivo continua onde está.")
    readonly property string importRecoveredTitle: qsTr("Adicionar à fila?")
    readonly property string retryAdmission: qsTr("Tentar salvar o download novamente")
    readonly property string retryArchive: qsTr("Tentar arquivar novamente")
    readonly property string retryFinalSave: qsTr("Tentar salvar o histórico novamente")
    readonly property string retryImport: qsTr("Tentar adicionar à fila novamente")
    readonly property string retryDownload: qsTr("Tentar novamente")
    readonly property string information: qsTr("Informações do download")
    readonly property string copyInformation: qsTr("Copiar informações")
    readonly property string copied: qsTr("Informações copiadas.")
    readonly property string copyFailed: qsTr("Não foi possível copiar as informações.")
    readonly property string closeInformation: qsTr("Fechar")
    readonly property string retryStartup: qsTr("Tentar carregar o histórico novamente")
    readonly property string recoverHistory: qsTr("Recuperar histórico")
    readonly property string lyricsBusy: qsTr("Buscando letra…")
    readonly property string reviewLyrics: qsTr("Revisar letras")
    readonly property string reviewLyricsName: qsTr("Revisar letras das faixas baixadas")
    readonly property string title: qsTr("Downloads")
    readonly property string mp3Ready: qsTr("MP3 pronto")
    readonly property string inQueue: qsTr("Na fila")
    readonly property string inLibrary: qsTr("Na biblioteca")
    readonly property string libraryPending: qsTr("Ainda não está na biblioteca")
    // Where a finished MP3 went, read as one line: each place joined to the next.
    readonly property string destinationsPair: qsTr("%1 · %2")
    // The accessible name of a card action: the download, then the action.
    readonly property string actionFor: qsTr("%1: %2")
    readonly property string select: qsTr("Selecionar")
    readonly property string selectAll: qsTr("Selecionar tudo")
    readonly property string removeMarked: qsTr("Remover…")
    readonly property string removeFromList: qsTr("Remover da lista…")
    readonly property string confirmRemove: qsTr("Remover")
    readonly property string confirmRemoveFiles: qsTr("Remover e apagar")
    readonly property string removeNoFiles: qsTr("Nenhum arquivo de música será apagado.")
    readonly property string removeOpenSong: qsTr("A música aberta no player só pode sair da lista agora. O arquivo continua no computador.")
    readonly property string removeKeepsOpenSong: qsTr("A música aberta no player não será apagada e continua na lista.")
    readonly property string removeRestoreAdvice: qsTr("Se restaurar da Lixeira, adicione de novo ao RC Music.")
    // Why a download cannot leave the list yet.
    readonly property string removeAfterCancel: qsTr("Cancele antes de remover")
    readonly property string removeAfterQueue: qsTr("Adicione à fila antes de remover")
    readonly property string removeAfterFinish: qsTr("Espere terminar para remover")
    property NavigationText navigation: NavigationText {}

    function actionName(title, action) {
        return navigation.fillTwo(actionFor, title, action);
    }
    function destinationsLine(places) {
        if (places.length === 0)
            return "";
        return places.slice(1).reduce((line, place) => navigation.fillTwo(destinationsPair, line, place), places[0]);
    }
    // What the information dialog says about the last copy (DownloadInformationDialog.CopyState).
    function copyFeedback(state: int): string {
        switch (state) {
        case DownloadInformationDialog.CopyState.Copied:
            return copied;
        case DownloadInformationDialog.CopyState.Failed:
            return copyFailed;
        }
        return "";
    }
    readonly property string addToPlaylistFailed: qsTr("Não foi possível adicionar à playlist agora. Confira a página Playlists e tente novamente.")
    function addedToPlaylist(count, name) {
        return qsTr("%n música foi para a playlist “%1”.", "Downloads marcados numa playlist", count).arg(name);
    }
    function selectedCount(count) {
        return count === 0 ? qsTr("Nenhum selecionado") : qsTr("%n selecionado", "Downloads marcados para remover", count);
    }
    function removeTitle(count) {
        return qsTr("Remover %n download da lista?", "Pergunta antes de remover downloads", count);
    }
    function deleteFiles(count) {
        return qsTr("Apagar também os arquivos MP3", "Opção ao remover downloads", count);
    }
    // What happens when only the items leave the list.
    function removeKeepsFiles(files, openSong) {
        if (files === 0)
            return openSong ? removeOpenSong : removeNoFiles;
        return qsTr("As músicas continuam no computador e no RC Music.", "Músicas dos downloads removidos", files + (openSong ? 1 : 0));
    }
    function removeWarning(files, openSong) {
        const trash = qsTr("%n arquivo vai para a Lixeira e sai da fila, da biblioteca e das playlists.", "Arquivos dos downloads removidos", files);
        return openSong ? trash + " " + removeKeepsOpenSong : trash;
    }
    function lyricsToReview(count) {
        return qsTr("%n faixa baixada tem letra para revisar", "Faixas baixadas com letra para revisar", count);
    }
}
