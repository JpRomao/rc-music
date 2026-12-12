import QtQuick

QtObject {
    readonly property string action: qsTr("Editar informações…")
    readonly property string title: qsTr("Editar informações")
    readonly property string advice: qsTr("O nome do arquivo não muda.")
    readonly property string songTitle: qsTr("Nome")
    readonly property string artist: qsTr("Artista")
    readonly property string album: qsTr("Álbum")
    readonly property string year: qsTr("Ano")
    readonly property string track: qsTr("Faixa")
    readonly property string save: qsTr("Salvar")
    readonly property string dismiss: qsTr("Fechar")
    readonly property string textTooLong: qsTr("Este texto é longo demais.")
    readonly property string numberInvalid: qsTr("Use um número de 1 a 9999.")
    readonly property string onlyMp3: qsTr("Só músicas em MP3 podem ter as informações editadas.")
    readonly property string manyAdvice: qsTr("O nome e o arquivo de cada música não mudam.")
    readonly property string varies: qsTr("Vários")
    readonly property string fileMissing: qsTr("Arquivo não encontrado. Localize o arquivo para editar as informações.")

    function manyTitle(count: int): string {
        return count === 1 ? qsTr("Editar 1 música") : qsTr("Editar %1 músicas").arg(count);
    }
    function skipped(count: int): string {
        return count === 1 ? qsTr("1 música não pode ser editada e fica como estava.") : qsTr("%1 músicas não podem ser editadas e ficam como estavam.").arg(count);
    }
}
