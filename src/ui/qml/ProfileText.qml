import QtQuick

QtObject {
    readonly property string setupTitle: qsTr("Como você quer aparecer?")
    readonly property string setupMessage: qsTr("Escolha um apelido e um avatar. Eles aparecem para quem ouvir música junto com você. Dá para mudar depois em Configurações > Perfil.")
    readonly property string nickname: qsTr("Apelido")
    readonly property string nicknameInvalid: qsTr("Use de 1 a 32 caracteres, sem espaços repetidos nem caracteres especiais.")
    readonly property string saveFailed: qsTr("Não foi possível salvar o perfil. Tente novamente.")
    readonly property string avatar: qsTr("Avatar")
    readonly property string avatarOption: qsTr("Avatar {number}")
    readonly property string continueLabel: qsTr("Continuar")
    readonly property string section: qsTr("Perfil")
    readonly property string saveNickname: qsTr("Salvar apelido")
    readonly property string nicknameSaved: qsTr("Apelido salvo.")
    readonly property string customAvatar: qsTr("Usar imagem própria…")
    readonly property string chooseCustomAvatar: qsTr("Escolher imagem do avatar")
    readonly property string customAvatarFilter: qsTr("Imagens PNG ou JPEG (*.png *.jpg *.jpeg)")
    readonly property string customAvatarRejected: qsTr("Não foi possível usar essa imagem. Escolha um PNG ou JPEG de até 2 MiB.")
    readonly property string customAvatarActive: qsTr("Você está usando uma imagem própria. Escolha um avatar abaixo para trocar.")
    readonly property string yourProfile: qsTr("Seu perfil")
    readonly property string openProfile: qsTr("Abrir seu perfil")
    readonly property string unavailable: qsTr("Não foi possível ler o seu perfil, ou ele foi criado por uma versão mais nova do RC Music. Ele não será alterado até você fechar o RC Music.")
    // The frozen fixture keeps the texts of the M0 shell: read only by PreferencesLegacyContent and, through the functions below, by the first use with the fixture.
    readonly property string legacySetupMessage: qsTr("Escolha um apelido e um avatar. Eles aparecem para quem ouvir música junto com você. Dá para mudar depois em Configurações.")
    readonly property string legacyNicknameInvalid: qsTr("O apelido precisa ter de 1 a 32 caracteres, numa linha só, sem espaços repetidos nem caracteres especiais.")
    readonly property string legacyUnavailable: qsTr("O perfil não pode ser lido ou foi criado por uma versão mais recente do RC Music. Ele não será alterado nesta execução.")

    // The error under the nickname field: the failed save first, then the invalid draft; none otherwise.
    // The fixture (legacy) keeps its own reason for the invalid draft.
    function nicknameError(saveRejected, draftInvalid, legacy) {
        if (saveRejected)
            return saveFailed;
        if (!draftInvalid)
            return "";
        return legacy ? legacyNicknameInvalid : nicknameInvalid;
    }
    // The sentence under the title of the first use, as the fixture had it with legacy.
    function setupMessageFor(legacy) {
        return legacy ? legacySetupMessage : setupMessage;
    }
}
