import QtQuick

QtObject {
    readonly property string archive: qsTr("Arquivar encerrados")
    readonly property string archiveAdvice: qsTr("Os pedidos encerrados disponíveis para arquivamento sairão do histórico após salvar. Os MP3, as letras salvas e a fila de reprodução serão preservados. O mesmo pedido continua registrado para evitar downloads duplicados.")
    readonly property string confirmArchive: qsTr("Arquivar")
    readonly property string cancel: qsTr("Cancelar")
    readonly property string close: qsTr("Fechar downloads")
    readonly property string closeWithoutSave: qsTr("Sair sem salvar o histórico…")
    readonly property string closeWithoutSaveAdvice: qsTr("O histórico de downloads não foi salvo. Sair agora pode perder os últimos estados. Os arquivos não serão removidos.")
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
    readonly property string discardPartialsAdvice: qsTr("Após nova verificação, o RC Music poderá remover os arquivos temporários ainda presentes deste download. O MP3 final, se existir, será preservado. Quando todos os itens estiverem encerrados, você poderá arquivar o pedido.")
    readonly property string discardWithoutFilesAdvice: qsTr("A verificação confirmou a ausência dos arquivos locais esperados. O RC Music fará uma nova verificação antes de registrar o encerramento. Depois de encerrar todos os itens, você poderá arquivar o pedido.")
    readonly property string reviewFiles: qsTr("Verificar arquivos")
    readonly property string reviewingFiles: qsTr("Verificando arquivos…")
    readonly property string reviewFilesAgain: qsTr("Verificar novamente")
    readonly property string validateMedia: qsTr("Validar MP3")
    readonly property string releaseValidation: qsTr("Liberar validação")
    readonly property string importRecovered: qsTr("Adicionar à fila")
    readonly property string importRecoveredAction: qsTr("Adicionar à fila…")
    readonly property string importRecoveredAdvice: qsTr("Adicionar este áudio validado à fila? A inclusão aguardará a confirmação de gravação e não iniciará a reprodução. O arquivo será preservado.")
    readonly property string retryAdmission: qsTr("Tentar salvar o download novamente")
    readonly property string retryArchive: qsTr("Tentar arquivar novamente")
    readonly property string retryFinalSave: qsTr("Tentar salvar o histórico novamente")
    readonly property string retryImport: qsTr("Tentar adicionar à fila novamente")
    readonly property string retryDownload: qsTr("Tentar novamente")
    readonly property string information: qsTr("Informações do download")
    readonly property string copyInformation: qsTr("Copiar informações")
    readonly property string copied: qsTr("Informações copiadas.")
    readonly property string copyFailed: qsTr("Não foi possível copiar as informações.")
    readonly property string closeInformation: qsTr("Voltar aos downloads")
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
    property NavigationText navigation: NavigationText {}

    function actionName(title, action) {
        return navigation.fillTwo(actionFor, title, action);
    }
    function destinationsLine(places) {
        return places.reduce((line, place) => navigation.fillTwo(destinationsPair, line, place));
    }
    function lyricsToReview(count) {
        return qsTr("%n faixa baixada tem letra para revisar", "Faixas baixadas com letra para revisar", count);
    }
}
