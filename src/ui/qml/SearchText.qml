import QtQml

// Strings of the online search page (ADR-0019).
QtObject {
    readonly property string placeholder: qsTr("Música, artista ou álbum…")
    readonly property string fieldName: qsTr("Buscar no YouTube")
    readonly property string modeName: qsTr("Modo de busca")
    readonly property string searchMode: qsTr("Buscar")
    readonly property string submit: qsTr("Buscar")
    readonly property string cancel: qsTr("Cancelar busca")
    readonly property string resultsName: qsTr("Resultados da busca")
    readonly property string download: qsTr("Baixar")
    readonly property string formTitle: qsTr("Baixar música")
    readonly property string musicField: qsTr("Nome da música")
    readonly property string musicMissing: qsTr("Escreva o nome da música.")
    readonly property string artistField: qsTr("Nome do artista")
    readonly property string artistMissing: qsTr("Escreva o nome do artista.")
    readonly property string fileField: qsTr("Nome do arquivo")
    readonly property string defaultFileName: qsTr("%1 - %2")
    readonly property string playlistField: qsTr("Adicionar à playlist")
    readonly property string noPlaylist: qsTr("Nenhuma")
    readonly property string downloadName: qsTr("Baixar o áudio de %1")
    readonly property string requested: qsTr("Pedido")
    readonly property string preview: qsTr("Abrir no YouTube")
    readonly property string pasteLinks: qsTr("Colar links")
    readonly property string linksField: qsTr("Links do YouTube e do Letras")
    readonly property string linksPlaceholder: qsTr("Cole um link do YouTube por linha. Para levar a letra junto, cole o link do Letras na mesma linha ou na de baixo.")
    readonly property string linksSubmit: qsTr("Consultar links")
    readonly property string downloadAll: qsTr("Baixar todos")
    readonly property string downloadAllName: qsTr("Baixar todos os links listados")
    readonly property string previewName: qsTr("Abrir %1 no YouTube")
    readonly property string requestedName: qsTr("%1 já está na Atividade")
    readonly property string unknownChannel: qsTr("Canal desconhecido")
    readonly property string lyricsBadge: qsTr("Com letra")
    readonly property string lyricsBadgeName: qsTr("Letra encontrada no Letras")
    readonly property string channelAndDuration: qsTr("%1 · %2")
    readonly property string descriptionPair: qsTr("%1. %2")
    // One line per problem, the way a screen reader gets the whole list.
    function joinLines(lines) {
        return lines.join("\n");
    }
    function channelOrUnknown(channel) {
        return channel.length > 0 ? channel : unknownChannel;
    }
    // The line under a result title: the channel, then the length when there is one.
    function resultSubtitle(channel, durationText) {
        const named = channelOrUnknown(channel);
        if (durationText.length === 0)
            return named;
        return navigation.fillTwo(channelAndDuration, named, durationText);
    }
    // The file name a download gets when none is written.
    function fileNameFor(music, artist) {
        if (music.length === 0 || artist.length === 0)
            return music + artist;
        return navigation.fillTwo(defaultFileName, music, artist);
    }
    // What a screen reader says for a row: title, channel and length, each placeholder-safe.
    function resultName(title, channel, durationText) {
        const named = navigation.fillTwo(navigation.titleAndArtist, title, channelOrUnknown(channel));
        if (durationText.length === 0)
            return named;
        return navigation.fillTwo(navigation.titleAndArtist, named, durationText);
    }
    // The extra facts of a row: that it is in Activity already and that a Letras page came along.
    function resultDescription(title, requested, hasLyricsPage) {
        const asked = requestedName.replace(/%1/g, () => title);
        if (requested && hasLyricsPage)
            return navigation.fillTwo(descriptionPair, asked, lyricsBadgeName);
        if (requested)
            return asked;
        if (hasLyricsPage)
            return lyricsBadgeName;
        return "";
    }
    property NavigationText navigation: NavigationText {}
    readonly property string unavailable: qsTr("A busca no YouTube só funciona com o componente de downloads ativo.")
}
