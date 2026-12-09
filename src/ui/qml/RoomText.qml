import QtQml

QtObject {
    readonly property string unavailable: qsTr("Ouvir junto não está disponível nesta versão")
    readonly property string unavailableHint: qsTr("Esta versão do RC Music não inclui o servidor que conecta as salas.")
    readonly property string create: qsTr("Criar sala")
    readonly property string joinStart: qsTr("Entrar com link")
    readonly property string idleTitle: qsTr("Ouça junto, ao mesmo tempo")
    readonly property string idleHint: qsTr("Crie uma sala e mande o convite, ou cole o link que alguém mandou para você.")
    readonly property string privacyTitle: qsTr("Antes da primeira sala")
    readonly property string privacyNotice: qsTr("Como em chamadas de voz, quem está na mesma sala consegue ver o endereço IP dos outros. Só convide quem você conhece.")
    readonly property string privacyAccept: qsTr("Entendi")
    readonly property string capacity: qsTr("Quantas pessoas podem entrar")
    readonly property string onePerson: qsTr("1 pessoa")
    readonly property string people: qsTr("%1 pessoas")
    readonly property string duration: qsTr("Duração do convite")
    readonly property string untilAppCloses: qsTr("Até você fechar o RC Music")
    readonly property string untilRevoked: qsTr("Até você cancelar o convite")
    readonly property string open: qsTr("Abrir sala")
    readonly property string back: qsTr("Voltar")
    readonly property string linkField: qsTr("Link de convite")
    readonly property string linkPlaceholder: qsTr("Cole aqui o link que você recebeu")
    readonly property string join: qsTr("Entrar")
    readonly property string preparing: qsTr("Preparando a sala…")
    readonly property string inviteTitle: qsTr("Convite")
    readonly property string copyLink: qsTr("Copiar link")
    readonly property string linkCopied: qsTr("Link copiado.")
    readonly property string membersTitle: qsTr("Na sala")
    readonly property string requestsTitle: qsTr("Pedidos para entrar")
    readonly property string requestName: qsTr("%1 quer entrar")
    readonly property string approve: qsTr("Aceitar")
    readonly property string reject: qsTr("Recusar")
    readonly property string approveName: qsTr("Aceitar %1")
    readonly property string rejectName: qsTr("Recusar %1")
    readonly property string hostTag: qsTr("anfitrião")
    readonly property string syncDrift: qsTr("diferença de sincronia: %1 ms")
    readonly property string selfTag: qsTr("você")
    readonly property string revoke: qsTr("Cancelar convite")
    readonly property string close: qsTr("Fechar sala")
    readonly property string leave: qsTr("Sair da sala")
    readonly property string connecting: qsTr("Conectando à sala…")
    readonly property string waiting: qsTr("Esperando o anfitrião aceitar seu pedido…")
    readonly property string joined: qsTr("Você está na sala de %1.")
    readonly property string joinedUnnamed: qsTr("Você está na sala.")
    readonly property string outputOffset: qsTr("Ajuste de sincronia")
    readonly property string outputOffsetHint: qsTr("Se o seu som chega depois do som dos outros, como com fones Bluetooth, use um valor positivo para tocar antes.")
    readonly property string outputOffsetValue: qsTr("%1 ms")
    readonly property string reconnecting: qsTr("A conexão caiu. Tentando voltar à sala…")
    readonly property string dismissError: qsTr("Fechar aviso")
    // %2 is the host nickname, filled last so its text is never read as a placeholder.
    readonly property string badge: qsTr("Na sala de %2 · %1 pessoas")
    readonly property string badgeOne: qsTr("Na sala de %1 · 1 pessoa")
    readonly property string badgeUnnamed: qsTr("Na sala · %1 pessoas")
    readonly property string badgeUnnamedOne: qsTr("Na sala · 1 pessoa")
    readonly property string badgeSelf: qsTr("Sua sala · %1 pessoas")
    readonly property string badgeSelfOne: qsTr("Sua sala · 1 pessoa")
    readonly property string badgeJoining: qsTr("Entrando na sala…")
    readonly property string rolesTitle: qsTr("Cargos")
    readonly property string rolesWindowTitle: qsTr("Cargos da sala")
    readonly property string editRoles: qsTr("Editar cargos…")
    readonly property string rolesHint: qsTr("O que cada cargo pode fazer na sala. As mudanças valem na hora para quem está na sala.")
    readonly property string initialRole: qsTr("Cargo inicial do convite")
    readonly property string initialTag: qsTr("cargo inicial")
    readonly property string roleNameField: qsTr("Nome do cargo %1")
    readonly property string newRoleName: qsTr("Nome do novo cargo")
    readonly property string newRolePlaceholder: qsTr("Por exemplo, Amigos")
    readonly property string createRole: qsTr("Criar cargo")
    readonly property string removeRole: qsTr("Excluir cargo")
    readonly property string removeRoleName: qsTr("Excluir o cargo %1")
    readonly property string chooseAnotherInitialRole: qsTr("Para excluir, escolha outro cargo inicial")
    readonly property string rosterUnsaved: qsTr("Não foi possível salvar os cargos, ajustes e bloqueios. Eles valem só até a sala fechar.")
    readonly property string roleRefused: qsTr("Não foi possível salvar o cargo. Use um nome que ainda não existe.")
    readonly property string permissionForRole: qsTr("%1 — cargo %2")
    readonly property string permissionSkip: qsTr("Pular")
    readonly property string permissionPause: qsTr("Pausar")
    readonly property string permissionAddFromRoom: qsTr("Adicionar faixas das playlists")
    readonly property string permissionAddPlaylist: qsTr("Adicionar playlists inteiras")
    readonly property string permissionEditQueue: qsTr("Editar fila")
    readonly property string permissionUploadOwnTracks: qsTr("Enviar faixas do computador")
    readonly property string permissionAddYoutube: qsTr("Adicionar do YouTube")
    readonly property string permissionSkipDescription: qsTr("Próxima, anterior e mudar a posição")
    readonly property string permissionPauseDescription: qsTr("Pausar e continuar")
    readonly property string permissionAddFromRoomDescription: qsTr("Faixas das playlists visíveis para a sala")
    readonly property string permissionAddPlaylistDescription: qsTr("Uma playlist visível inteira")
    readonly property string permissionEditQueueDescription: qsTr("Remover e reordenar")
    readonly property string permissionUploadOwnTracksDescription: qsTr("Enviar arquivos seus para o anfitrião")
    readonly property string permissionAddYoutubeDescription: qsTr("Reservado")
    readonly property string knownTitle: qsTr("Pessoas conhecidas")
    readonly property string blockedTag: qsTr("bloqueada")
    readonly property string unblock: qsTr("Desbloquear")
    readonly property string unblockName: qsTr("Desbloquear %1")
    readonly property string memberActionsName: qsTr("Cargo e permissões de %1")
    readonly property string memberRole: qsTr("Cargo de %1")
    readonly property string memberPermissionsTitle: qsTr("Permissões de %1")
    readonly property string overrideFromRole: qsTr("Como o cargo")
    readonly property string overrideAllow: qsTr("Liberar")
    readonly property string overrideDeny: qsTr("Negar")
    readonly property string overrideName: qsTr("%1 (%2)")
    readonly property string kick: qsTr("Expulsar")
    readonly property string kickName: qsTr("Expulsar %1")
    readonly property string block: qsTr("Expulsar e bloquear")
    readonly property string blockName: qsTr("Expulsar e bloquear %1")
    readonly property string kickTitle: qsTr("Expulsar %1?")
    readonly property string kickAdvice: qsTr("%1 sai da sala agora. Com o convite, pode pedir para entrar novamente. O cargo e os ajustes dessa pessoa são esquecidos.")
    readonly property string blockTitle: qsTr("Expulsar e bloquear %1?")
    readonly property string blockAdvice: qsTr("%1 sai da sala e não consegue mais entrar nas suas salas. Você pode desbloquear depois em Pessoas conhecidas.")
    readonly property string revokeTitle: qsTr("Cancelar o convite?")
    readonly property string revokeAdvice: qsTr("O link do convite deixa de funcionar e todas as pessoas saem da sala agora. A sua fila continua com você, sem as faixas que as pessoas enviaram do computador.")
    readonly property string closeRoomItem: qsTr("Fechar sala…")
    readonly property string closeRoomTitle: qsTr("Fechar a sala?")
    readonly property string closeRoomAdvice: qsTr("Todas as pessoas saem da sala agora. A sua fila continua com você, sem as faixas que as pessoas enviaram do computador.")
    readonly property string catalogTitle: qsTr("Playlists do anfitrião")
    readonly property string catalogNoPermission: qsTr("Para adicionar faixas destas playlists à fila, peça permissão ao anfitrião.")
    readonly property string addItemName: qsTr("Adicionar %1")
    readonly property string addAll: qsTr("Adicionar todas")
    readonly property string addAllName: qsTr("Adicionar todas as faixas de %1")
    readonly property string untitled: qsTr("Sem título")
    readonly property string uploadOwn: qsTr("Adicionar do computador")
    readonly property string uploadOwnName: qsTr("Adicionar uma faixa do seu computador à fila da sala")
    readonly property string uploading: qsTr("Enviando sua faixa…")
    readonly property string connectionTitle: qsTr("Sua conexão")
    readonly property string ownMusicTitle: qsTr("Sua música")

    function hostCapacity(count) {
        return qsTr("Até %n pessoas além de você", "Pessoas que cabem na sala além do anfitrião", count);
    }

    readonly property string noRoleHolders: qsTr("Ninguém com este cargo")

    function roleHolders(count) {
        if (count === 0)
            return noRoleHolders;
        return qsTr("%n pessoas com este cargo", "Pessoas com um cargo da sala", count);
    }

    // Milliseconds with one sign style everywhere: +35, 0 and −120 (U+2212, never the hyphen).
    function signedMs(milliseconds) {
        if (milliseconds > 0)
            return "+" + milliseconds;
        if (milliseconds < 0)
            return "−" + (-milliseconds);
        return String(milliseconds);
    }

    // The guest's output offset with its sign: +10 ms, 0 ms, −10 ms.
    function outputOffsetText(milliseconds) {
        return outputOffsetValue.arg(signedMs(milliseconds));
    }

    function peopleCount(count) {
        if (count === 1)
            return onePerson;
        return people.arg(count);
    }

    function permissionName(index) {
        switch (index) {
        case 0:
            return permissionSkip;
        case 1:
            return permissionPause;
        case 2:
            return permissionAddFromRoom;
        case 3:
            return permissionAddPlaylist;
        case 4:
            return permissionEditQueue;
        case 5:
            return permissionUploadOwnTracks;
        default:
            return permissionAddYoutube;
        }
    }

    function permissionDescription(index) {
        switch (index) {
        case 0:
            return permissionSkipDescription;
        case 1:
            return permissionPauseDescription;
        case 2:
            return permissionAddFromRoomDescription;
        case 3:
            return permissionAddPlaylistDescription;
        case 4:
            return permissionEditQueueDescription;
        case 5:
            return permissionUploadOwnTracksDescription;
        default:
            return permissionAddYoutubeDescription;
        }
    }
}
