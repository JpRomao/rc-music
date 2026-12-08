#pragma once

#include <QCoreApplication>
#include <QString>
#include <QStringList>

namespace music_player::m0 {

class ApplicationText final {
    Q_DECLARE_TR_FUNCTIONS(ApplicationText)

  public:
    [[nodiscard]] static QString locateAudioDialogTitle() { return tr("Localizar arquivo de áudio"); }
    [[nodiscard]] static QString playlistAudioDialogTitle() { return tr("Adicionar arquivos à playlist"); }
    [[nodiscard]] static QString roomUploadDialogTitle() { return tr("Escolher faixa para a sala"); }

    [[nodiscard]] static QString localAudioDialogFilter(const QStringList& patterns) {
        return tr("Arquivos de áudio (%1);;Todos os arquivos (*)").arg(patterns.join(QLatin1Char{' '}));
    }

    [[nodiscard]] static QString openSourcesFailureTitle() { return tr("Não foi possível abrir os arquivos"); }

    [[nodiscard]] static QString openSourcesFailureMessage(const QString& detail, const bool timed_out) {
        if (detail == QStringLiteral("invalidPaths"))
            return tr("Um dos arquivos tem um caminho inválido. Use o caminho completo ou abra os arquivos pelo RC "
                      "Music.");
        if (detail == QStringLiteral("tooManyPaths") || detail == QStringLiteral("payloadTooLarge"))
            return tr("A solicitação contém arquivos demais ou excede o limite permitido.");
        if (detail == QStringLiteral("queueFull"))
            return tr("O RC Music está ocupado. Tente novamente em instantes.");
        if (detail == QStringLiteral("temporarilyUnavailable"))
            return tr("O RC Music está terminando uma tarefa. Tente novamente em instantes.");
        if (detail == QStringLiteral("shuttingDown"))
            return tr("O RC Music está fechando. Abra os arquivos novamente daqui a pouco.");
        if (timed_out)
            return tr("O RC Music já está aberto, mas não respondeu a tempo. Tente novamente.");
        return tr("Não foi possível enviar os arquivos para o RC Music.");
    }
};

} // namespace music_player::m0
