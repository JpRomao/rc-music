import QtQuick

QtObject {
    readonly property string selectingFiles: qsTr("Aguardando seleção de arquivos…")
    readonly property string fileSelectionFailed: qsTr("Não foi possível abrir a janela de arquivos. Tente novamente.")
    readonly property string dropPrompt: qsTr("Solte para adicionar à fila")
    readonly property string discovering: qsTr("Procurando arquivos de áudio…")
    readonly property string cancelling: qsTr("Cancelando importação…")
    readonly property string completed: qsTr("Importação concluída")
    readonly property string completedWithIssues: qsTr("Importação concluída com itens ignorados")
    readonly property string cancelled: qsTr("Importação cancelada")
    readonly property string rejected: qsTr("Não foi possível importar os itens")
    readonly property string progress: qsTr("Adicionados: {accepted} · Examinados: {inspected} · Ignorados: {issues}")
    readonly property string completedWithIssuesAdvice: qsTr("Alguns itens não são áudios que o RC Music toca ou não puderam ser lidos.")
    readonly property string rejectedAdvice: qsTr("Escolha arquivos ou pastas deste computador.")
    readonly property string cancel: qsTr("Cancelar")
    readonly property string cancelImport: qsTr("Cancelar importação")
    readonly property string close: qsTr("Fechar")
    readonly property string dismiss: qsTr("Fechar resumo da importação")
    readonly property string recover: qsTr("Escolher outros arquivos")
    readonly property string completedAnnouncement: qsTr("Importação concluída. Adicionados: {accepted}. Ignorados: {issues}.")
    readonly property string cancelledAnnouncement: qsTr("Importação cancelada. Adicionados: {accepted}. Ignorados: {issues}.")
    readonly property string rejectedAnnouncement: qsTr("A importação não foi iniciada. Ignorados: {issues}.")
}
