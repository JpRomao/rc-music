# Redesenho da interface, fatia 10: Ouvir junto — plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para executar este plano tarefa por tarefa. Os passos usam caixas (`- [ ]`) para acompanhamento.

**Objetivo:** dar à página Ouvir junto do modo Aurora o desenho aprovado e as três confirmações da sala:
- sem sala: um cartão de começo com “Criar sala” (principal) e “Entrar com link” (tonal), e o formulário ao lado, com − N + para a quantidade e um segmentado para a duração. O aviso de privacidade vira um diálogo;
- anfitrião: “Copiar link” e ⋯ no cabeçalho; à esquerda, o pedido para entrar em destaque e o cartão “Na sala”, com avatar redondo, nome, chips de cargo e ⋯ por pessoa; à direita, os cartões “Convite”, “Cargos” (resumo com “Editar cargos…”) e “Pessoas conhecidas”;
- convidado: “Sair da sala” (perigo) no cabeçalho; à esquerda, “Na sala” e “Playlists do anfitrião” recolhíveis; à direita, “Sua conexão” (estado e ajuste de sincronia − +) e “Sua música”;
- o menu da pessoa vira um diálogo, com o cargo num seletor e as sete permissões num segmentado de três estados; “Cargos” vira um diálogo próprio;
- **comportamento novo 6 do spec:** “Expulsar”, “Expulsar e bloquear” e “Fechar sala” pedem confirmação, com o botão de perigo preenchido;
- os textos revisados da área (anexo `RoomText.qml`, `ListeningRoomBinding.cpp`, 3.1, 3.2 e 4.6, mais `QueueText` e `ApplicationText` da sala).

**Arquitetura:**
- **C++:** só textos (`ListeningRoomBinding.cpp`, `ApplicationText.hpp:15`). Binding, protocolo, sincronia, papéis dos modelos e regras de cargo não mudam.
- **Peças:**
  - `AuroraSegmented` ganha `maximumWidth`: acima dele, as opções dividem a largura e o texto quebra linha, sem elipse (M11);
  - `AuroraStepper` ganha `formatValue` (texto do valor, com plural ou sinal) e `description`, e lê o valor com `+`, `-` ou `−`;
  - entram quatro ícones novos.
- **Página:** `ListeningRoomPanel.qml` continua sendo o `PageSurface` da sala, já só Aurora (`embedded: true`, sem ramo de fixture). Os cartões usam a peça nova `RoomCard.qml`; as linhas de pessoa, `RoomMemberRow.qml`; o diálogo da pessoa, `RoomMemberDialog.qml` (substitui `RoomMemberMenu.qml`); e o de cargos, `RoomRolesDialog.qml` (substitui `RoomRolesEditor.qml`).
- **Casca:** `Main.qml` passa `compact` à página, e `inlinePageClosingAllowed` passa a respeitar `roomPanel.blockingUiOpen`.

**Stack:** C++20, Qt 6.11.2 Quick/QML com estilo Basic, Qt Test e Qt Quick Test, CMake/Ninja.

**Spec:** [2026-11-22-ui-redesign-design.md](../specs/2026-11-22-ui-redesign-design.md). Seções usadas:
- “Peças” 2 (tipos de botão; perigo preenchido só no botão que confirma uma ação destrutiva), 5 (segmentado), 12 (diálogos e confirmação, `:196-198`) e 14 (aviso, `:200-203`);
- “Casca › Páginas” (sem botão de fechar, Esc mantido, rolagem única) e “Telas › Ouvir junto” (`:307-327`);
- “Comportamento novo” 6 (`:409`, as três confirmações da sala);
- “Acessibilidade” (`:436-447`), “Testes e validação” (`:453`, testes Quick das confirmações), “Ordem das fatias” (fatia 10) e “Riscos” (`:490`: a sala não muda binding, protocolo nem sincronia).

O anexo de textos é o [2026-11-22-ui-redesign-copy.md](../specs/2026-11-22-ui-redesign-copy.md), seções `RoomText.qml (20)`, `ListeningRoomBinding.cpp (13)`, 3.1 (“tente novamente”), 3.2 (plurais), 4.6 (Ouvir junto), 6 (dúvidas da sala) e o glossário (“anfitrião”, “pessoa”, “cancelar convite”, “RC Music”, “faixa”, reticências). O anexo prevalece sobre o spec e o mockup.

Os mockups aprovados ficam em `out/product/ui-redesign-mockups-20261122/gerador/` (no checkout principal), só para leitura:
- `sala.mjs`: as três telas, o diálogo da pessoa e o de cargos;
- `kit.mjs`: mapa de ícones.

O formato e as convenções vêm dos planos [8](2026-11-28-ui-redesign-playlists.md) e [9](2026-11-29-ui-redesign-atividade.md).

## Restrições globais

As mesmas do [plano 9](2026-11-29-ui-redesign-atividade.md) (“Restrições globais”), que repetem as dos planos 2 a 8, com estes ajustes:

- **Sem ramo de fixture:** a sala só abre com `inlinePages` (`Main.openRoomPage`, `:499-510`), o botão da barra lateral só aparece com `hasRoom && editorial`, e `ListeningRoomPanel` já é `embedded: true`. Não há `Loader` exclusivo nem conteúdo legado nesta fatia. Os ids de hoje que a fatia mantém estão na tabela “Ids”; os que saem estão em cada tarefa.
- **Arquivos congelados passam sem edição:** `tst_empty_shell`, `tst_high_contrast`, `tst_lifecycle`, `tst_lifecycle_transitions`, `tst_keyboard_shortcuts`, `tst_keyboard_exit`, `tst_keyboard_full_journey`, `tst_aurora_shell`, `tst_lyrics_reader` e os casos com `testPlayerPresenter` de `tst_preferences` e `tst_accessibility_*`. `tst_preferences` usa `room-output-offset` (o `RoomOutputOffsetField` das Preferências), que esta fatia não toca. Se um deles precisar mudar, pare.
- **Regra de negócio:** a única mudança de comportamento do produto são as três confirmações. Binding, protocolo, sincronia, convite, cargos, permissões e modelos ficam como estão. O que a página mostra vem do binding de hoje; o que ela não tem como dado fica fora (ver “Achados”).
- **Texto visível** só em `*Text.qml`, com `qsTr`.
  - O scanner (`tests/ui/qtest/ShellUiContractTests.cpp`, ctest `rc_music.ui.contract`) recusa literais com letras em qualquer outro lugar, inclusive em comentários; strings entre aspas em comentário também falham. Aceita literais só em `objectName`, `iconName`, `controlId`, `trailingIconName` e `leadingIconName`. Literais sem letras (como `" · "`) e os de só pontuação de `^[+\-−×✕✓▶⏮⏭🔊🔇]+$` passam.
  - Nada de ternário com literais: escolhas de texto viram funções no catálogo (`RoomText.peopleCount(n)`, `RoomText.guestStatusText(state, host)` etc.).
  - `"transparent"` só direto em `color:` ou `border.color:`.
  - Duas lacunas no mesmo texto se preenchem numa passada só, com `NavigationText.fillTwo`, nunca `.arg(a).arg(b)`. Uma lacuna só usa `.arg()`. Isso vale para `overrideName` e `permissionForRole`, que hoje usam `.arg().arg()`.
- **Traduções:** o `.ts` é curado à mão e só guarda plurais. Esta fatia cria dois: `hostCapacity` e `roleHolders` viram funções com `%n`. Acrescente à mão o contexto `RoomText` a `src/ui/translations/music-player_pt_BR.ts`, depois de `PlaylistsText`, no molde dele:
  - fonte `Até %n pessoas além de você`, comentário `Pessoas que cabem na sala além do anfitrião`, formas `Até %n pessoa além de você` e `Até %n pessoas além de você`;
  - fonte `%n pessoas com este cargo`, comentário `Pessoas com um cargo da sala`, formas `%n pessoa com este cargo` e `%n pessoas com este cargo`.

  Nunca rode o alvo `m0_qt_shell_ui_lupdate` nem `develop.ps1 format -Apply`. Formate só os arquivos tocados, com `qmlformat` ou `clang-format` 19.1.1 em modo de conferência.
- **Fontes:** todo `Text` novo define família e tamanho com tokens do contrato.
- **Foco (fatos medidos no Qt 6.11.2):**
  - um popup é uma cerca de Tab;
  - o foco volta no `closed`, não no `aboutToHide`. Um item de menu ou um botão de diálogo que abre outro diálogo adia a abertura para o `closed` do primeiro;
  - um `Dialog` Basic precisa de `header: null` (o `AuroraDialog` já faz);
  - `CloseOnEscape` engole os atalhos da janela;
  - listas virtualizadas com foco usam `cacheBuffer: 0`. As listas da sala (pessoas, pedidos, conhecidas, cargos) têm no máximo algumas dezenas de linhas e usam `Repeater` dentro do cartão, sem virtualização;
  - um `ScrollView` com `clip` corta também o anel de foco: os cartões têm margem `ringBleed` (`2 + contract.focusRingWidth`);
  - `KeyNavigation` é recíproco: nunca aponte de item oculto para item de fora.
- **Menus:** o ⋯ do cabeçalho do anfitrião abre só por `AuroraMenu.openFrom`, ancorado no botão. A flag de teclado vem do gatilho (Enter e Espaço no botão contam como teclado; o clique, não). Um item que abre diálogo adia a abertura para o `closed` do menu. Não há gatilho novo de Shift+F10 nesta fatia.
- **Testes Quick:**
  - rodam com `QT_FATAL_WARNINGS=1`;
  - sem esperas de tempo novas: use `tryVerify`, `tryCompare` e `waitForPolish`. Antes de clicar num menu ou diálogo, espere `opened`, não `visible`;
  - **nenhum teste desta fatia toca som nem usa rede.** Os testes Quick usam o `fakeRoom` de `tst_listening_room.qml` e de `tst_listening_room_roles.qml` e o driver de presenter de teste. `rc_music.room.binding` roda sem backend de áudio (`guest_backend` nulo) e `rc_music.room.end-to-end` usa o player determinístico silencioso, por `127.0.0.1`. Se alguém quiser conferir uma sala real com som, isso pede aviso e permissão do mantenedor antes e fica fora das execuções padrão;
  - para rodar uma só função, use o nome do `TestCase` como prefixo: `ListeningRoomPage::test_x` em `tst_listening_room.qml`, `ListeningRoomRoles::test_x` em `tst_listening_room_roles.qml`, `AuroraChoices::test_x` em `tst_aurora_choices.qml`.
- **TDD:** cada mudança de comportamento da UI (as três confirmações, o diálogo da pessoa, o de cargos, as ordens de Tab, o recolher das playlists, o bloqueio de Esc) começa por um teste que falha. Troca de texto troca o pino com a mesma força e, onde o anexo diz “—”, cria o pino.
- **Arquivos QML novos** entram em `cmake/RcMusicUi.cmake`, ao lado de `RoomText.qml` (`:176`): `RoomCard.qml`, `RoomMemberRow.qml`, `RoomMemberDialog.qml` e `RoomRolesDialog.qml`. `RoomMemberMenu.qml` (`:194`) e `RoomRolesEditor.qml` (`:193`) saem do CMake e do disco quando ficam sem uso (tarefa 5). `RoomOutputOffsetField.qml` e `ListenerAvatar.qml` ficam: as Preferências, o perfil e a fila os usam.
- **Ícones:** quatro novos, do Phosphor regular (`phosphor-icons/core`, commit `2b75f3ad12b420c9504ef05df8d2564a28f8500e`), no formato de `assets/icons/external.svg` (`viewBox="0 0 256 256"`, `fill="currentColor"`):
  - `sign-out.svg` (`sign-out`), para “Sair da sala”;
  - `upload.svg` (`upload-simple`), para “Adicionar do computador” e `queue-room-upload`;
  - `prohibit.svg` (`prohibit`), para “Expulsar e bloquear” e “Cancelar convite”;
  - `user-minus.svg` (`user-minus`), para “Expulsar”.

  O aviso em `packaging/windows/notices/phosphor/` já cobre o conjunto. Os outros já existem: `people` (o `users-three` da sala), `link`, `copy`, `pencil`, `more`, `close`, `check`, `check-circle`, `hourglass`, `warning`, `caret-down`, `caret-right`, `plus`, `minus`, `arrow`, `trash`.
- **Escopo:** nenhuma chamada de rede nova, nenhum serviço novo. O servidor de apresentação, o arquivo `room-roles.json` e o protocolo não mudam.
- **Sem dependência nova e sem telemetria.**
- **Commits:**
  - pequenos e atômicos, em Conventional Commits no imperativo em português, terminando com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`;
  - a documentação muda no mesmo commit da mudança que a afeta (`docs/user-guide.md`, seção “Ouvir junto”, `:96-118`);
  - mudança de `src/` nunca vai num commit `test:`;
  - nunca use `git stash` sem nome: a pilha é compartilhada entre worktrees.
- **Capturas:** confira cada uma a olho, nos dois tamanhos e nos dois temas, antes de dar a tarefa por pronta.

### Comandos

Ambiente: `QT_QPA_PLATFORM=offscreen`, `QSG_RHI_BACKEND=software`, `QT_QUICK_CONTROLS_STYLE=Basic` e `QT_FATAL_WARNINGS=1`.

Um diretório de build, relativo à worktree: `$b='out/product/tests'`. Ele já tem `RC_MUSIC_LISTENING_ROOM=ON` (com `RC_MUSIC_ROOM_SIGNALING_ORIGIN` vazio). Antes do primeiro Red, `ctest --test-dir $b -N -R '<regex da linha Sala>'` tem de listar os cinco testes da linha “Sala”. O que não aparecer fica registrado como **não executado**, com o motivo, e nunca conta como aprovado.

| Para | Comando | Passou quando |
|---|---|---|
| Compilar os testes Quick | `cmake --build $b --target rc_music_ui_quick_tests rc_music_ui_contract_tests` | sem erro |
| Um arquivo Quick | `& "$b/tests/ui/rc_music_ui_quick_tests.exe" -input tests/ui/quick/<arquivo>.qml -import "$b/tests/ui/qml" -o -,txt` | `Totals: N passed, 0 failed` |
| Uma função Quick | o mesmo, com `ListeningRoomPage::test_<nome>` (ou o `TestCase` do arquivo) no fim | `Totals: 1 passed, 0 failed` |
| Contrato de UI | `ctest --test-dir $b -R '^rc_music\.ui\.contract$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Compilar os da sala | `cmake --build $b --target rc_music_listening_room_binding_tests rc_music_room_end_to_end_tests rc_music_room_roles_model_tests` (confira os nomes com `ctest -N -V`) | sem erro |
| Sala | `ctest --test-dir $b -R '^rc_music\.(room\.(binding\|end-to-end\|roles-model\|host-state)\|listening-room\.build-boundary)$' --output-on-failure --no-tests=error` | `100% tests passed`, 5 testes |
| Smokes de processo | `ctest --test-dir $b -R '^rc_music\.process\.(combined-startup\|error-recovery\|tray-lifecycle)$' --output-on-failure --no-tests=error` | `100% tests passed` |

`rc_music.room.end-to-end` tem `TIMEOUT 180`: rode a linha “Sala” em segundo plano. Antes de qualquer smoke de processo, recompile `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests`: um executável velho deu verde falso na fatia 8.

A validação completa roda uma vez, na tarefa 8.

## Foco da revisão

1. **Uma ação destrutiva sem confirmação, ou na pessoa errada.** Expulsar, bloquear ou fechar a sala acontece direto, ou o confirmar age em outra pessoa porque a lista mudou com o diálogo aberto.
   - Esperado: os três passam por `AuroraConfirmDialog` com o confirmar DangerFilled; o alvo é a impressão digital guardada ao abrir, nunca o índice; o diálogo fecha quando a pessoa sai ou a sala acaba; um `confirmed` atrasado não chama o binding.
   - Testes: tarefa 6, `test_kickAndBlockAskFirst`, `test_closingTheRoomAsksFirst` e `test_confirmationsFollowTheirPersonAndRoom`.
2. **O foco se perde depois de confirmar ou cancelar.** A pessoa expulsa leva o ⋯ junto, e a sala fechada leva a página do anfitrião junto.
   - Esperado: cancelar volta ao ⋯ da pessoa ou ao ⋯ do cabeçalho; expulsar leva ao ⋯ da próxima pessoa, ou da anterior, ou a `room-copy-link`; fechar a sala leva a `room-create`. Nunca à barra lateral nem a item nenhum.
   - Teste: tarefa 6, `test_roomConfirmationsReturnFocus`.
3. **Esc e atalhos vazam com um diálogo ou menu aberto.** Hoje `inlinePageClosingAllowed` (`Main.qml:112`) não olha `roomPanel.blockingUiOpen`.
   - Esperado: com o aviso de privacidade, o menu do cabeçalho, o diálogo da pessoa, o de cargos ou uma confirmação aberta, Esc fecha só ele; Espaço, M, F1, F2 e Ctrl+L não agem; a página não fecha.
   - Testes: tarefa 3, `test_openRoomDialogsBlockPageClosing`; tarefa 6, `test_roomDialogsHoldEscAndShortcuts`.
4. **A janela de 720×520 corta a sala.** O segmentado da duração (“Até você fechar o RC Music” / “Até você cancelar o convite”) passa de 400 px, e o diálogo da pessoa tem sete linhas de três estados.
   - Esperado: uma coluna só, o segmentado quebra linha dentro da largura sem elipse, o diálogo da pessoa cabe e rola por dentro levando o foco à vista, o anel de 3 px não é cortado.
   - Testes: tarefa 2, `test_segmentedWrapsWithinItsMaximumWidth`; tarefa 7, `test_minimumWindowKeepsTheRoomReachable`.
5. **Controles do anfitrião para o convidado, ou dado interno na tela.** O convidado vê ⋯ de pessoa, “Editar cargos…” ou “Cancelar convite”; o anfitrião vê “Sair da sala”; uma impressão digital (`fp-…`) aparece em texto ou nome acessível.
   - Esperado: cada papel vê só os seus controles; o chip de cargo vem de `knownPeople` e nunca mostra a impressão digital; o texto da sala é o do anexo.
   - Teste: tarefa 7, `test_hostAndGuestSeeOnlyTheirControls`.

## Decisões deste plano

- **Escopo:** a fatia 10 do spec e o comportamento novo 6. Ficam fora:
  - qualquer mudança no binding, no protocolo, na sincronia ou nos modelos;
  - o selo da sala no player (`RoomText.badge*`), que é do dono do player;
  - o `RoomOutputOffsetField` das Preferências (fatia 11);
  - dados que o binding não publica: “Tocando agora”, “Conectando…” e “Pedido feito agora” por pessoa, a contagem “4 de 5” (ver “Achados”, 7).
- **Estados da página** (o `role` e o `state` de hoje):

  | Quando | Cabeçalho (ações) | Conteúdo |
  |---|---|---|
  | `!available` | nenhuma | `room-unavailable` (`AuroraEmptyState`, ícone `people`, título `unavailable`, dica `unavailableHint`, sem ações) |
  | `role === 0` | nenhuma | cartão de começo `room-start`; com o passo “criar” ou “entrar”, o cartão do formulário ao lado (ou abaixo, na janela compacta) |
  | `role === 1` | `room-copy-link`, `room-host-more` | colunas do anfitrião |
  | `role === 2` | `room-leave` | colunas do convidado |

  Em todos os estados com `available`, `room-error` (`AuroraNotice` Error) aparece no topo do conteúdo quando `errorText` não está vazio, com o texto do binding como `title` e `secondaryActionText: dismissError` (“Fechar aviso”), que chama `dismissError()`. `room-preparing` (texto de `preparing` em `textSecondaryColor`) aparece com `busy`.
- **Cabeçalho:** `PageHeader` editorial com `NavigationText.listenTogetherEyebrow`, `listenTogether` e `listenTogetherDescription`, como hoje. Na janela compacta, `titleOnly`, como Biblioteca, Playlists e Atividade. Sem botão de fechar: Esc fecha a página pelo `PageSurface` quando nada bloqueia.
- **Colunas:** com `compact` falso, duas colunas: a esquerda ocupa o resto e a direita tem 330 px. Com `compact`, uma coluna, com a direita depois da esquerda. Os cartões usam `RoomCard`.
- **`RoomCard` (`Rectangle`):** `required contract`, `title: string`, `controlId`, `default property alias content`. Fundo `surfaceColor`, raio 12, margens internas 20, espaço 12, título em `headingFontFamily` e `typeSection`; em alto contraste, contorno de 2 px em `textPrimaryColor` e sem sombra. `Accessible.role: Accessible.Grouping`, `Accessible.name: title`. Margem externa `ringBleed` para o anel dos filhos.
- **Sem sala:**
  - `room-start` (`RoomCard` sem título): `AuroraIconCircle` de 64 px com `people`, título `idleTitle` em `headingFontFamily` (ver “Textos”), dica `idleHint`, `room-create` (`AuroraButton` Primary, ícone `people`, `create`) e `room-join-start` (Tonal, ícone `link`, `joinStart`). Os dois chamam o `begin(step)` de hoje.
  - `room-host-form` (`RoomCard`, título `create`), só no passo “criar”:
    - `room-capacity`: `AuroraStepper`, `label: capacity`, `from: room.minimumListeners`, `to: room.maximumListeners`, valor inicial `room.defaultListeners`, `formatValue: n => roomText.peopleCount(n)` (“1 pessoa”, “5 pessoas”);
    - `room-duration`: `AuroraSegmented`, `label: duration`, opções `[untilAppCloses, untilRevoked]`, `maximumWidth` igual à largura útil do cartão;
    - `room-open` (Primary, ícone `arrow`, `open`) chama `room.openRoom(capacidade, durationIndex === 1)`; `room-back` (Quiet, `back`) volta ao começo.
  - `room-join-form` (`RoomCard`, título `joinStart`), só no passo “entrar”: `room-link-field` (`AuroraTextField`, `label: linkField`, `placeholderText: linkPlaceholder`; Enter entra), `room-join` (Primary, ícone `arrow`, `join`, habilitado com texto) e `room-join-back` (Quiet, `back`).
  - Largura do formulário: 400 px com `compact` falso; a largura da coluna com `compact`.
  - Foco: ao abrir a página, `room-create`; ao escolher “criar”, `room-capacity`; ao escolher “entrar”, `room-link-field`; “Voltar” leva ao botão que abriu o formulário.
- **Aviso de privacidade (`room-privacy-notice`, `AuroraDialog`, `closable: false`, título `privacyTitle`):** substitui o passo de aviso de hoje. Corpo `room-privacy-text` (`privacyNotice`, quebra de linha). Ações `room-privacy-back` (Quiet, `back`) e `room-privacy-accept` (Primary, `privacyAccept`), com `initialFocusItem` em `room-privacy-accept`. Aceitar chama `acknowledgePrivacyNotice()` e abre o formulário pedido (o foco vai ao primeiro campo, `previousFocus = null`). Voltar ou Esc fecham, e o foco volta ao botão que abriu.
- **Anfitrião, coluna esquerda:**
  - `room-requests` (`RoomCard`, título `requestsTitle`, fundo `selectionColor`), só com pedidos. Uma linha por pedido: `AuroraAvatar` de 36 px, `room-request-name` (`requestName`), `room-reject` (`AuroraButton` Quiet compacto, `reject`, nome `rejectName`) e `room-approve` (Primary compacto, ícone `check`, `approve`, nome `approveName`). A ordem visual e de Tab é Recusar, Aceitar.
  - `room-members` (`RoomCard`, título `membersTitle`): um `RoomMemberRow` por pessoa de `room.members`.
- **`RoomMemberRow` (`Item`, altura mínima 56):** `required contract`, `fingerprint`, `nickname`, `avatarSource`, `isHost`, `isSelf`, `hasSyncDrift`, `syncDriftMs`, `roleName: string`, `actionsShown: bool`; sinal `actionsRequested(Item opener)`.
  - `AuroraAvatar` de 36 px (redondo); `room-member-name` (o apelido, peso 600, elipse à direita, uma linha);
  - chips: `room-member-host` (`AuroraChip` Accent, `hostTag`) quando `isHost`; `room-member-role-chip` (Neutral, `roleName`) quando `roleName` não está vazio e não é o anfitrião; `room-member-self` (Neutral, `selfTag`) quando `isSelf`;
  - `room-member-sync-drift` (`syncDrift` com `+N`/`−N` como hoje, `typeCaption`, `textSecondaryColor`) quando `hasSyncDrift`;
  - `room-member-actions` (`AuroraIconButton` tonal de 32 px, ícone `more`, `text: memberActionsName.arg(nickname)`), visível com `actionsShown` (`role === 1 && !isHost && !isSelf`);
  - `Accessible.name` da linha: o apelido e os chips, unidos por `" · "`; nunca a impressão digital.
- **Cargo de cada pessoa:** `room.members` não tem `roleName`. A página monta `roleNamesByFingerprint` (`var`) a partir de `room.knownPeople`, por um `Instantiator` de `QtObject` (`fingerprint`, `roleName`) que refaz o mapa em `onObjectAdded`, `onObjectRemoved` e na mudança de `roleName` de cada objeto. Só o anfitrião tem `knownPeople`; o convidado vê só o chip “anfitrião”.
- **Anfitrião, coluna direita:**
  - `room-invite` (`RoomCard`, título `inviteTitle`):
    - `room-invite-link`: `AuroraTextField` com `readOnly`, `label: linkField`, o `room.inviteLink` (Ctrl+A e Ctrl+C funcionam);
    - `room-invite-copy`: `AuroraIconButton`, ícone `copy`, `text: copyLink`;
    - `room-invite-capacity` (`hostCapacity(room.maxListeners)`) e `room-invite-duration` (`untilAppCloses` ou `untilRevoked`, por `room.untilRevoked`), em `typeCaption`;
    - `room-revoke` (Quiet, ícone `prohibit`, `revoke`), só com `room.untilRevoked`, como hoje;
    - `room-link-copied`: `AuroraFeedback` Success com `linkCopied`, depois de copiar por qualquer um dos dois botões.
  - `room-roles` (`RoomCard`, título `rolesTitle`): `room-roles-edit` (Tonal, ícone `pencil`, `editRoles`, “Editar cargos…”) e uma linha por cargo, `room-role-summary-<roleId>`: o nome, o chip `initialTag` (Neutral) no cargo inicial e `roleHolders(holders)` em `typeCaption`.
  - `room-known` (`RoomCard`, título `knownTitle`), só com pessoas conhecidas fora da sala ou bloqueadas, como hoje: `AuroraAvatar` de 32 px, `room-known-name` (o apelido), `room-known-blocked` (`AuroraChip` Error, `blockedTag`) quando bloqueada e `room-unblock` (Quiet, `unblock`, nome `unblockName`).
  - `room-roster-unsaved`: `AuroraNotice` Warning com `rosterUnsaved` no topo da coluna esquerda, com o anúncio de hoje.
- **Menu do cabeçalho (`room-host-menu`, `AuroraMenu`, aberto por `room-host-more`, `AuroraIconButton` de 40 px, ícone `more`, `text: ControlsText.moreActions`):**

  | Id | Texto | Ícone | Visível quando | Faz |
  |---|---|---|---|---|
  | `room-host-menu-revoke` | `revoke` (“Cancelar convite”) | `prohibit` | `room.untilRevoked` | `room.revoke()`, como `room-revoke` |
  | `room-host-menu-roles` | `editRoles` (“Editar cargos…”) | `pencil` | sempre | abre `room-roles-dialog` depois do `closed` |
  | ─ | | | antes do item de perigo | |
  | `room-host-menu-close` | `closeRoomItem` (“Fechar sala…”) | `close` (perigo) | sempre | abre `room-close-confirmation` depois do `closed` (tarefa 6; na tarefa 4, `closeRoom()` direto, com o texto `close`) |

  Abre com `openFrom(room-host-more, root, …, keyboard)`. Fecha quando `role` deixa de ser 1.
- **Diálogo da pessoa (`RoomMemberDialog`, `AuroraDialog`, `controlId: "room-member-dialog"`, `closable`, × com o nome `closeMenu`, `preferredWidth: 600`):**
  - guarda `fingerprint` e `nickname` ao abrir (`openFor(fingerprint, nickname, opener)`), e `person` vem de `room.person(fingerprint)` como hoje;
  - topo: `AuroraAvatar` de 56 px, o apelido como título (`headingFontFamily`) e `room-member-dialog-sync` (`syncDrift`) quando houver;
  - `room-member-role`: `AuroraSelect`, `label: memberRole.arg(nickname)` (“Cargo de Lia”), os cargos de `room.roles`; escolher chama `room.assignRole(fp, roleId)`. É o `initialFocusItem`;
  - `room-member-permissions-title`: `memberPermissionsTitle.arg(nickname)` (“Permissões de Lia”);
  - sete linhas: o nome da permissão (`permissionName(i)`), a descrição (`permissionDescription(i)`, `typeCaption`) e `room-member-override-<i>`: `AuroraSegmented`, `label: fillTwo(overrideName, permissionName(i), nickname)` (“Pular (Lia)”), opções `[overrideFromRole, overrideAllow, overrideDeny]`. O índice 0 é `-1` (como o cargo), 1 é `1` (liberar) e 2 é `0` (negar). Escolher chama `room.setOverride(fp, i, valor)`;
  - rodapé, depois de um divisor: `room-member-kick` (`AuroraButton` Danger, ícone `user-minus`, `kick`, nome `kickName`) e `room-member-block` (Danger, ícone `prohibit`, `block`, nome `blockName`). Na tarefa 5 eles agem como hoje; na tarefa 6 abrem as confirmações;
  - fecha quando a pessoa sai de `room.members` ou `role` deixa de ser 1. O foco volta ao `room-member-actions` da pessoa.
- **Diálogo de cargos (`RoomRolesDialog`, `AuroraDialog`, `controlId: "room-roles-dialog"`, título `rolesWindowTitle`, `closable`, `preferredWidth: 720`):**
  - `room-roles-hint` (`rolesHint`) e `room-initial-role` (`AuroraSelect`, `label: initialRole`), com a regra de hoje;
  - à esquerda (200 px; acima, quando a janela não comporta), `room-roles-list`: um botão por cargo, `room-role-<roleId>` (nome e `roleHolders(holders)`), com o escolhido marcado em `selectionColor`; abaixo, `room-new-role-name` (`AuroraTextField`, `label: newRoleName`, `placeholderText: newRolePlaceholder`) e `room-create-role` (Quiet, ícone `plus`, `createRole`), com o fluxo de hoje;
  - à direita, o cargo escolhido: `room-role-name` (`AuroraTextField`, `label: roleNameField.arg(nome)`, grava em `accepted` e `editingFinished` como hoje), sete `room-role-permission-<i>` (`AuroraSwitch`, `label: permissionName(i)`, `description: permissionDescription(i)`, `Accessible.name: fillTwo(permissionForRole, permissionName(i), nome)`) e `room-role-remove` (Danger, ícone `trash`, `removeRole`, nome `removeRoleName`), desabilitado no cargo inicial com a descrição `chooseAnotherInitialRole`;
  - `room-roles-message`: `AuroraFeedback` Error com as mensagens de hoje (`roleRefused`, `chooseAnotherInitialRole`);
  - abre por `room-roles-edit` ou pelo menu do cabeçalho; o foco inicial é `room-initial-role`; ao fechar, volta a quem abriu.
- **As três confirmações (`AuroraConfirmDialog`, `destructive: true`, o foco abre em Cancelar):**

  | Id (`controlId`) | Aberta por | Pergunta | Consequência | Confirmar | Chama |
  |---|---|---|---|---|---|
  | `room-kick-confirmation` | `room-member-kick`, depois do `closed` do diálogo da pessoa | `kickTitle.arg(apelido)` | `kickAdvice.arg(apelido)` | `kick` (“Expulsar”) | `room.kick(fp)` |
  | `room-block-confirmation` | `room-member-block`, idem | `blockTitle.arg(apelido)` | `blockAdvice.arg(apelido)` | `block` (“Expulsar e bloquear”) | `room.block(fp)` |
  | `room-close-confirmation` | `room-host-menu-close`, depois do `closed` do menu | `closeRoomTitle` | `closeRoomAdvice` | `close` (“Fechar sala”) | `room.closeRoom()` |

  - Alvo: as de pessoa guardam `fingerprint` e `nickname` ao abrir. `confirmEnabled: root.role === 1 && root.memberPresent(fingerprint)`. A de fechar tem `confirmEnabled: root.role === 1`.
  - Sumiço: a página fecha a confirmação de pessoa quando a impressão digital sai de `room.members` (pelo `onObjectRemoved` do `Instantiator` de `room.members`) e qualquer uma quando `role` deixa de ser 1. Todo `onConfirmed` confere de novo `role` e `memberPresent` antes de chamar o binding.
  - Volta do foco (`previousFocus`):
    - cancelar ou Esc: as de pessoa voltam ao `room-member-actions` da pessoa (que ainda está na sala); a de fechar volta a `room-host-more`;
    - confirmar Expulsar ou Expulsar e bloquear: `previousFocus = null`, e a página chama `focusAfterMemberLeft(index)`: o ⋯ da próxima pessoa, senão o da anterior, senão `room-copy-link`;
    - confirmar Fechar sala: `previousFocus = null`; o `onRoleChanged` de hoje mostra o começo e foca `room-create`;
    - a confirmação fechada pelo sumiço segue a mesma regra do confirmar.
  - `closeDialogs()` fecha menu, diálogos e confirmações quando a página fecha.
- **Convidado, coluna esquerda:**
  - `room-members` como no anfitrião, sem ⋯ e sem chip de cargo;
  - `room-catalog` (`RoomCard`, título `catalogTitle`), só com `hasCatalog`:
    - sem permissão de adicionar, `room-catalog-no-permission` (`AuroraNotice` Info, `catalogNoPermission`) e as listas sem botões, como hoje;
    - uma linha por playlist: `room-catalog-toggle` (`AuroraIconButton`, ícone `caret-down` aberto e `caret-right` fechado, `text`: o nome da playlist, `Accessible.expandable` e `Accessible.expanded`), `room-catalog-playlist-name` e `room-catalog-add-all` (Tonal compacto, ícone `plus`, `addAll`, nome `addAllName`);
    - as faixas da playlist aberta: `room-catalog-entry-<entryId>` com `room-catalog-entry-title` (título e artista, como hoje) e `room-catalog-add` (`AuroraIconButton`, ícone `plus`, `text: addItemName.arg(título)`);
    - todas as playlists começam abertas; a página guarda as fechadas por `playlistId`.
- **Convidado, coluna direita:**
  - `room-connection` (`RoomCard`, título `connectionTitle`): `room-guest-status` com o texto de `guestStatus()` de hoje e um `ShellIcon` (`check-circle` em `successColor` em `joined`, `hourglass` em `textSecondaryColor` em `connecting` e `waiting`, `warning` em `warningColor` em `reconnecting`); `room-guest-output-offset` (`AuroraStepper`, `label: outputOffset`, `description: outputOffsetHint`, `stepSize: 10`, os limites de hoje, `formatValue` com sinal: `+10 ms`, `0 ms`, `−10 ms` por `outputOffsetValue`), ligado à preferência do presenter como o `RoomOutputOffsetField` de hoje; e `room-guest-output-offset-hint` (`outputOffsetHint`, `typeCaption`);
  - `room-own-music` (`RoomCard`, título `ownMusicTitle`), só com a permissão de enviar, como hoje: `room-upload-own` (Tonal, ícone `upload`, `uploadOwn`, nome `uploadOwnName`) e `room-uploading` (`uploading`) durante o envio.
- **Cabeçalho do convidado:** `room-leave`: `AuroraButton` Danger (sem preencher), ícone `sign-out`, `leave`. Sem confirmação (o spec não pede; ver “Achados”, 20).
- **Fila da sala:** `queue-room-upload` (`QueuePanel`) troca o ícone `plus` por `upload` (pendência do plano 3).
- **Alto contraste:** cartões com contorno de 2 px; chips e botões das peças; o pedido em destaque troca o fundo `selectionColor` por contorno de 2 px em `accentColor`; o estado da conexão mantém o texto, não só a cor.

### Ordem de Tab

| Papel | Ordem |
|---|---|
| sem sala | `room-create` → `room-join-start` → (formulário de criar) `room-capacity` → `room-duration` → `room-open` → `room-back` / (formulário de entrar) `room-link-field` → `room-join` → `room-join-back` |
| anfitrião | `room-copy-link` → `room-host-more` → por pedido, `room-reject` → `room-approve` → por pessoa com ⋯, `room-member-actions` → `room-invite-link` → `room-invite-copy` → `room-revoke` → `room-roles-edit` → por bloqueada, `room-unblock` |
| convidado | `room-leave` → por playlist, `room-catalog-toggle` → `room-catalog-add-all` → `room-catalog-add` de cada faixa aberta → `room-guest-output-offset` → `room-upload-own` |

`room-error-secondary` entra antes da primeira parada do conteúdo quando o aviso aparece. Depois da última parada, o Tab sai pela borda da página (`nextFocusItem`), como hoje. Shift+Tab faz o caminho inverso. Com `compact`, a ordem é a mesma.

### Janela de 720×520

- uma coluna; os cartões ocupam a largura da coluna;
- `room-duration` recebe `maximumWidth` igual à largura útil do formulário e quebra linha dentro dela;
- o diálogo da pessoa e o de cargos ficam com `min(preferredWidth, janela − 32)` e rolam por dentro; o item com foco fica à vista (`revealItem` do `AuroraDialog`);
- no diálogo de cargos, a lista fica acima do editor;
- apelidos longos cortam com elipse e ficam inteiros no nome acessível.

### Ids

Mantidos (os testes de hoje os usam): `room-panel`, `room-unavailable`, `room-error`, `room-preparing`, `room-create`, `room-join-start`, `room-privacy-notice`, `room-privacy-accept`, `room-privacy-back`, `room-capacity`, `room-duration`, `room-open`, `room-back`, `room-link-field`, `room-join`, `room-join-back`, `room-invite-link`, `room-copy-link`, `room-revoke`, `room-link-copied`, `room-request-name`, `room-approve`, `room-reject`, `room-known-name`, `room-unblock`, `room-guest-status`, `room-upload-own`, `room-uploading`, `room-leave`, `room-guest-output-offset`, `room-member-name`, `room-member-sync-drift`, `room-member-actions`, `room-member-role`, `room-member-override-<i>`, `room-member-kick`, `room-member-block`, `room-initial-role`, `room-new-role-name`, `room-create-role`, `room-roles-message`, `room-roster-unsaved`, `room-catalog-title`, `room-catalog-no-permission`, `room-catalog-playlist-name`, `room-catalog-add-all`, `room-catalog-entry-<entryId>`, `room-catalog-entry-title`, `room-catalog-add`.

Saem: `room-close` (vira `room-host-menu-close`), `room-error-dismiss` (vira `room-error-secondary`, da peça), `room-member-menu` e `room-member-close` (viram `room-member-dialog` e `room-member-dialog-close`), `room-roles-editor` (vira `room-roles-dialog`), `room-role-name-<id>` e `room-role-<id>-permission-<i>` (viram `room-role-name` e `room-role-permission-<i>` do cargo escolhido), `room-role-remove-<id>` (vira `room-role-remove`).

Novos: `room-start`, `room-host-form`, `room-join-form`, `room-privacy-text`, `room-host-more`, `room-host-menu` (`-revoke`, `-roles`, `-close`), `room-requests`, `room-members`, `room-member-host`, `room-member-role-chip`, `room-member-self`, `room-invite`, `room-invite-copy`, `room-invite-capacity`, `room-invite-duration`, `room-roles`, `room-roles-edit`, `room-role-summary-<roleId>`, `room-known`, `room-known-blocked`, `room-member-dialog` (`-close`, `-sync`), `room-member-permissions-title`, `room-roles-dialog` (`-close`), `room-roles-hint`, `room-roles-list`, `room-role-<roleId>`, `room-role-name`, `room-role-permission-<i>`, `room-role-remove`, `room-kick-confirmation`, `room-block-confirmation`, `room-close-confirmation` (cada uma com `-cancel` e `-confirm`), `room-catalog`, `room-catalog-toggle`, `room-connection`, `room-guest-output-offset-hint`, `room-own-music`.

Atenção: o chip de cargo da linha é `room-member-role-chip`, para não colidir com `room-member-role`, o seletor do diálogo.

### Textos novos e trocados

Exatos. Dois plurais novos (`hostCapacity`, `roleHolders`).

| Onde | Chave | Texto |
|---|---|---|
| `RoomText.qml:4` | `unavailable` (troca) | `Ouvir junto não está disponível nesta versão` |
| `RoomText.qml:5` | `unavailableHint` (troca) | `Esta versão do RC Music não inclui o servidor que conecta as salas.` |
| `RoomText.qml:10` | `privacyNotice` (troca) | `Como em chamadas de voz, quem está na mesma sala consegue ver o endereço IP dos outros. Só convide quem você conhece.` |
| `RoomText.qml:16` | `untilAppCloses` (troca) | `Até você fechar o RC Music` |
| `RoomText.qml:17` | `untilRevoked` (troca) | `Até você cancelar o convite` |
| `RoomText.qml:27` | `hostCapacity(count)` (vira função) | `qsTr("Até %n pessoas além de você", "Pessoas que cabem na sala além do anfitrião", count)` |
| `RoomText.qml:38` | `revoke` (troca) | `Cancelar convite` |
| `RoomText.qml:68` | `chooseAnotherInitialRole` (troca) | `Para excluir, escolha outro cargo inicial` |
| `RoomText.qml:69` | `rosterUnsaved` (troca) | `Não foi possível salvar os cargos, ajustes e bloqueios. Eles valem só até a sala fechar.` |
| `RoomText.qml:71` | `roleHolders(count)` (vira função) | `qsTr("%n pessoas com este cargo", "Pessoas com um cargo da sala", count)` |
| `RoomText.qml:75` | `permissionAddFromRoom` (troca) | `Adicionar faixas das playlists` |
| `RoomText.qml:76` | `permissionAddPlaylist` (troca) | `Adicionar playlists inteiras` |
| `RoomText.qml:78` | `permissionUploadOwnTracks` (troca) | `Enviar faixas do computador` |
| `RoomText.qml:92` | `overrideName` (troca) | `%1 (%2)` |
| `RoomText.qml:98` | `catalogTitle` (troca) | `Playlists do anfitrião` |
| `RoomText.qml:99` | `catalogNoPermission` (troca) | `Para adicionar faixas destas playlists à fila, peça permissão ao anfitrião.` |
| `RoomText.qml:103` | `addAllName` (troca) | `Adicionar todas as faixas de %1` |
| `RoomText.qml:105` | `uploadOwn` (troca) | `Adicionar do computador` |
| `RoomText.qml:106` | `uploadOwnName` (troca) | `Adicionar uma faixa do seu computador à fila da sala` |
| `RoomText.qml:107` | `uploading` (troca) | `Enviando sua faixa…` |
| `RoomText` | `kickTitle` (novo, 4.6) | `Expulsar %1?` |
| `RoomText` | `kickAdvice` (novo, 4.6) | `%1 sai da sala agora. Com o convite, pode pedir para entrar novamente.` |
| `RoomText` | `blockTitle` (novo, 4.6) | `Expulsar e bloquear %1?` |
| `RoomText` | `blockAdvice` (novo, 4.6) | `%1 sai da sala e não consegue mais entrar nas suas salas. Você pode desbloquear depois em Pessoas conhecidas.` |
| `RoomText` | `closeRoomTitle` (novo, 4.6) | `Fechar a sala?` |
| `RoomText` | `closeRoomAdvice` (novo, 4.6, ver “Achados”, 2) | `Todas as pessoas saem da sala agora. A sua fila continua com você, sem as faixas que as pessoas enviaram do computador.` |
| `RoomText` | `closeRoomItem` (novo, reticências do glossário) | `Fechar sala…` |
| `RoomText` | `rolesWindowTitle` (novo, 4.6) | `Cargos da sala` |
| `RoomText` | `editRoles` (novo, 4.6) | `Editar cargos…` |
| `RoomText` | `permissionDescription(index)` (função nova, 4.6) | `Próxima, anterior e mudar a posição` · `Pausar e continuar` · `Faixas das playlists visíveis para a sala` · `Uma playlist visível inteira` · `Remover e reordenar` · `Enviar arquivos seus para o anfitrião` · `Reservado` (índices 0 a 6, no molde de `permissionName`) |
| `RoomText` | `peopleCount(count)` (função nova) | `onePerson` com 1, senão `people.arg(count)` (reusa os textos de hoje) |
| `RoomText` | `idleTitle` (novo, mockup, ver “Achados”, 5) | `Ouça junto, ao mesmo tempo` |
| `RoomText` | `memberPermissionsTitle` (novo, spec, ver “Achados”, 5) | `Permissões de %1` |
| `RoomText` | `connectionTitle` (novo, spec, ver “Achados”, 5) | `Sua conexão` |
| `RoomText` | `ownMusicTitle` (novo, spec, ver “Achados”, 5) | `Sua música` |
| `QueueText.qml:61` | `hostControls` (troca) | `O anfitrião controla` |
| `QueueText.qml:62` | `hostNotAllowed` (troca) | `O anfitrião não liberou` |

Textos do C++ (linhas de hoje, conferidas em `b12e42f`):

| Onde | Linha | Texto |
|---|---|---|
| `ListeningRoomBinding.cpp` | `:201` | `Esse link de convite não é válido. Confira se copiou o link inteiro.` |
| | `:509`, `:535` | `Não foi possível enviar a sua faixa. Tente novamente.` |
| | `:523` | `Esse arquivo não é um áudio que o RC Music toca. Escolha outro.` |
| | `:526` | `O arquivo passa de 50 MiB. Escolha um menor.` |
| | `:529`, `:555` | `Você não tem permissão para isso nesta sala.` |
| | `:647` | `Não foi possível preparar a sala neste computador. Tente novamente.` |
| | `:693` | `Não foi possível abrir a sala. Tente novamente.` (3.1) |
| | `:773` | `O servidor da sala usa outra versão do RC Music. Atualize o RC Music para abrir salas.` |
| | `:779` | `Não foi possível conectar à internet para abrir a sala. Verifique a conexão e tente novamente.` (3.1) |
| | `:894` | `A sala está cheia.` |
| | `:909` | `O anfitrião tirou você da sala.` |
| | `:912`, `:929` | `A sala usa outra versão do RC Music. Atualize o RC Music para entrar.` |
| | `:920` | `Não foi possível conectar ao servidor da sala. Verifique a conexão e tente novamente.` (3.1) |
| | `:923` | `Não foi possível conectar ao anfitrião. Verifique a conexão e tente novamente.` (3.1) |
| `ApplicationText.hpp` | `:15` (`roomUploadDialogTitle`) | `Escolher faixa para a sala` |

Reusados sem mudança: os outros textos de `RoomText` (`create`, `joinStart`, `idleHint`, `privacyTitle`, `privacyAccept`, `capacity`, `onePerson`, `people`, `duration`, `open`, `back`, `linkField`, `linkPlaceholder`, `join`, `preparing`, `inviteTitle`, `copyLink`, `linkCopied`, `membersTitle`, `requestsTitle`, `requestName`, `approve`, `reject`, `approveName`, `rejectName`, `hostTag`, `syncDrift`, `selfTag`, `close`, `leave`, `connecting`, `waiting`, `joined`, `joinedUnnamed`, `outputOffset`, `outputOffsetHint`, `outputOffsetValue`, `reconnecting`, `dismissError`, `rolesTitle`, `rolesHint`, `initialRole`, `initialTag`, `roleNameField`, `newRoleName`, `newRolePlaceholder`, `createRole`, `removeRole`, `removeRoleName`, `roleRefused`, `permissionForRole`, as permissões que o anexo não troca, `knownTitle`, `blockedTag`, `unblock`, `unblockName`, `memberActions`, `memberActionsName`, `memberRole`, `overrideFromRole`, `overrideAllow`, `overrideDeny`, `kick`, `kickName`, `block`, `blockName`, `closeMenu`, `addItem`, `addItemName`, `addAll`, `untitled`); de outros catálogos, `NavigationText.listenTogether*` e `fillTwo`, `ControlsText.moreActions`. `knownRole` e `memberMenuTitle` ficam sem uso e saem do catálogo na tarefa em que a última referência sai (tarefas 4 e 5). Os `badge*` ficam com o dono do player.

---

### Task 1: textos da sala no C++

**Arquivos:**
- Modificar: `src/presentation/ListeningRoomBinding.cpp` (linhas da tabela) e `src/presentation/ApplicationText.hpp:15`
- Testes: `tests/qt/ListeningRoomBindingTests.cpp`, `tests/qt/ListeningRoomEndToEndTests.cpp` (`:631`), `tests/ui/qtest/ShellUiContractTests.cpp` (pino do título) e `tests/ui/quick/tst_listening_room.qml` (literais do falso)

**Interfaces:**
- Produz: só textos; nenhuma assinatura, sinal ou regra muda.

- [ ] **Passo 0: conferir `$b`** com `ctest -N` (linha “Sala” de “Comandos”, cinco testes). Registre o que faltar.
- [ ] **Passo 1: testes que falham.**
  - `ListeningRoomBindingTests.cpp`: os pinos de hoje passam aos textos novos com a mesma força (`:275` convite inválido, `:335` preparar a sala, `:454` sala cheia com ponto, `:984` sem permissão, `:1159` e `:1166` arquivo que não é áudio, `:1171` 50 MiB). Novo `guestEndingsSayWhoAndWhatToDo`, no molde dos testes de `RoomBye` de hoje: o fim por expulsão dá `:909` e o de versão diferente dá `:912`, exatos; nenhum texto de erro do binding contém “app”, “tente de novo” nem “música” (varra os motivos de fim que o teste já sabe provocar);
  - `ListeningRoomEndToEndTests.cpp:631`: “A sala está cheia.”;
  - `ShellUiContractTests.cpp`: novo `namesTheRoomUploadDialogForATrack`, ao lado de `classifiesSingleInstanceFailuresThroughTheTextCatalog`: `ApplicationText::roomUploadDialogTitle()` é “Escolher faixa para a sala”;
  - `tst_listening_room.qml`: os literais do falso (`:840-841` arquivo inválido, `:863-866` sala cheia) passam aos textos novos, para a página mostrar o que o C++ publica.
- [ ] **Passo 2: ver falhar** `rc_music.room.binding`, `rc_music.room.end-to-end` e `rc_music.ui.contract`.
- [ ] **Passo 3: trocar os textos** da tabela, sem outra mudança.
- [ ] **Passo 4: ver passar** a linha “Sala” de “Comandos”, o contrato e `tst_listening_room`. No guia (`docs/user-guide.md:96-118`), troque “Arquivo de áudio inválido”, “A música passa de 50 MiB.”, “Você foi removido da sala.”, “A sala está cheia” e “tente de novo” pelos textos novos.
- [ ] **Passo 5: commit** `fix: revisa os textos da sala no C++`

### Task 2: peças — segmentado que quebra linha, passo com texto próprio e ícones

**Arquivos:**
- Criar: `assets/icons/sign-out.svg`, `assets/icons/upload.svg`, `assets/icons/prohibit.svg` e `assets/icons/user-minus.svg`
- Modificar: `src/ui/qml/AuroraSegmented.qml` e `src/ui/qml/AuroraStepper.qml`
- Testes: `tests/ui/quick/tst_aurora_choices.qml`, `tst_shell_icons.qml` e `tst_aurora_pieces_visual.qml`

**Interfaces:**
- Produz:
  - `AuroraSegmented.maximumWidth: real`, padrão `Infinity`. Com a soma das larguras naturais acima dele, cada opção fica com `maximumWidth / options.length`, o texto quebra por palavra (`Text.WordWrap`, centrado), a altura de todas cresce até caber o texto mais alto mais 12 px, nunca abaixo de `controlTargetMinimum`, e a marca de estado segue a última linha. Nunca há elipse; o `Accessible.name` de cada opção continua o texto inteiro. Abaixo do limite, nada muda (M11);
  - `AuroraStepper.formatValue: var` (função `value => string`), padrão `null`, que mantém o texto de hoje (`valor` e `suffix`). Com ela, `textFromValue` devolve `formatValue(value)`;
  - `AuroraStepper.description: string`, no `Accessible.description`;
  - `AuroraStepper.valueFromText` aceita `+`, `-` e `−` (U+2212) antes do número, e o validador aceita o mesmo;
  - ícones `sign-out`, `upload`, `prohibit` e `user-minus`.

- [ ] **Passo 1: testes que falham:**
  - `tst_aurora_choices.qml`, `test_segmentedWrapsWithinItsMaximumWidth`: duas opções longas (literais do teste, de 30 caracteres cada) com `maximumWidth: 240` dão `width <= 240`, as duas opções com 120 px, `lineCount > 1` no rótulo, a mesma altura nas duas, altura `>= controlTargetMinimum`, nenhum rótulo com elipse (`truncated` falso) e o `Accessible.name` inteiro. Sem `maximumWidth`, a largura é a de hoje (`test_segmentedIsOneTabStop` continua verde);
  - `tst_aurora_choices.qml`, `test_stepperFormatsItsValueAndReadsSigns`: com `formatValue` que dá `"+" + v + " ms"` para positivos e `"−" + (-v) + " ms"` para negativos (literais do teste), `stepSize: 10`, `from: -500`, `to: 500`: ↑ dá `displayText` “+10 ms”; ↓↓ dá “−10 ms” e `value` −10; digitar “−30” e Enter dá −30; digitar “+40” dá 40. Com `description`, o `Accessible.description` é ela. Sem `formatValue`, `test_stepperStepsAndEdits` continua verde;
  - `tst_shell_icons.qml`: acrescente `"sign-out"`, `"upload"`, `"prohibit"` e `"user-minus"` ao `catalog`;
  - `tst_aurora_pieces_visual.qml`: um segmentado com `maximumWidth` estreito e um passo com sinal na galeria (os três temas, sem aviso).
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as Interfaces. Os quatro SVGs são os do Phosphor regular no commit fixado, conferidos byte a byte com a fonte.
- [ ] **Passo 4: ver passar** os arquivos do passo 1. Sem edição, rode também os que usam as duas peças: `tst_downloads` (filtros), `tst_preferences` e `tst_aurora_composition` (se usarem o passo ou o segmentado; confira com `grep`).
- [ ] **Passo 5: commit** `feat: dá às peças o segmentado que quebra linha, o passo com texto próprio e os ícones da sala`

### Task 3: sem sala — começo, formulários, aviso de privacidade e Esc

**Arquivos:**
- Criar: `src/ui/qml/RoomCard.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar:
  - `src/ui/qml/ListeningRoomPanel.qml` (cabeçalho, estados, começo, formulários, aviso; `blockingUiOpen` vira uma ligação da propriedade do `PageSurface`, sem redeclarar, o que tira o aviso antigo do `qmllint` em `:37`);
  - `src/ui/qml/RoomText.qml` (`unavailable`, `unavailableHint`, `privacyNotice`, `untilAppCloses`, `untilRevoked`, `idleTitle`, `peopleCount`);
  - `src/ui/qml/Main.qml` (`compact` na página, como `:661`; `!roomPanel.blockingUiOpen` em `inlinePageClosingAllowed`, `:112`);
  - `docs/user-guide.md` (começo da seção “Ouvir junto”).
- Testes: `tests/ui/quick/tst_listening_room.qml`, `tst_aurora_navigation.qml` (sem edição) e `tst_aurora_pages.qml`

**Interfaces:**
- Consome: `AuroraEmptyState`, `AuroraNotice`, `AuroraIconCircle`, `AuroraButton`, `AuroraStepper.formatValue`, `AuroraSegmented.maximumWidth`, `AuroraTextField`, `AuroraDialog`, `PageHeader`.
- Produz:
  - `ListeningRoomPanel.compact: bool`; `blockingUiOpen` ligado a `privacyDialog.visible` (e, nas próximas tarefas, aos outros popups);
  - `RoomCard` das “Decisões”;
  - os ids de “Sem sala” e do aviso de privacidade;
  - saem `room-error-dismiss` (vira `room-error-secondary`) e o passo de aviso dentro da página (`noticeStep` vira o diálogo).

- [ ] **Passo 1: testes que falham.** Em `tst_listening_room.qml`, os testes de hoje passam aos ids e peças novos com a mesma força. Em especial:
  - `test_withoutAnOriginThePageSaysTheRoomIsUnavailable`: `room-unavailable` é um `AuroraEmptyState` com `title` “Ouvir junto não está disponível nesta versão”, a dica nova e nenhuma ação; nada da página recebe foco;
  - `test_theHostFormOffersOneToTenListenersAndTwoDurations`: `room-capacity` é um `AuroraStepper` com `from` 1, `to` 10, valor 5 e `displayText` “5 pessoas”; ↓ quatro vezes dá “1 pessoa”; `room-duration` é um `AuroraSegmented` com `room-duration-0` “Até você fechar o RC Music” e `room-duration-1` “Até você cancelar o convite”; abrir sem mudar chama `open:5:false`;
  - `test_theChosenCapacityAndDurationReachTheRoom`: ↑ até 10 e → no segmentado chamam `open:10:true`;
  - `test_thePrivacyNoticeAppearsOnceOnFirstUse`: `room-privacy-notice` é um diálogo (espere `opened`) com `room-privacy-text` contendo “endereço IP” e “quem está na mesma sala”, o foco em `room-privacy-accept`; Enter aceita, fecha o diálogo e foca `room-capacity`; na segunda vez, o formulário abre direto; `room-privacy-back` e Esc fecham e devolvem o foco ao botão de origem;
  - `test_anErrorIsShownAndCanBeDismissed`: `room-error` é um `AuroraNotice` Error com `title` “A sala está cheia.”; `room-error-secondary` (“Fechar aviso”) chama `dismissError`.

  Testes novos:
  - `test_noRoomShowsTheStartCardAndOneFormBesideIt`: sem sala, `room-start` tem o círculo de 64 px com `people`, o título “Ouça junto, ao mesmo tempo”, a dica de hoje, `room-create` Primary com `people` e `room-join-start` Tonal com `link`; o foco abre em `room-create`. “Criar sala” mostra `room-host-form` ao lado (`x` maior que o do começo, com `compact` falso) e foca `room-capacity`; “Voltar” esconde o formulário e devolve o foco a `room-create`. “Entrar com link” mostra `room-join-form` e foca `room-link-field`; `room-join` fica desabilitado sem texto; “Voltar” devolve o foco a `room-join-start`;
  - `test_openRoomDialogsBlockPageClosing`: com `room-privacy-notice` aberto, `shell.inlinePageClosingAllowed` é falso e `roomPanel.blockingUiOpen` é verdadeiro; Esc fecha só o diálogo, e a página continua aberta (`currentPage` “room”). Fechado, `inlinePageClosingAllowed` volta a verdadeiro.

  Em `tst_aurora_pages.qml`, inclua a página da sala na tabela de `test_pagesUseTheEditorialHeaderWithoutACard_data`, se a tabela listar as páginas Aurora, sem `room-close`. `tst_aurora_navigation.qml` (linha `room`, `pageless`) passa sem edição: a sala indisponível não tem parada.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. No guia, o começo da seção diz: “Criar sala” e “Entrar com link”; o aviso de privacidade aparece numa janela, na primeira vez; a quantidade com − e +; a duração “Até você fechar o RC Music” ou “Até você cancelar o convite”; e troca “Sala indisponível neste build” e “participantes”.
- [ ] **Passo 4: ver passar** `tst_listening_room`, `tst_aurora_pages`, `tst_aurora_navigation`, `tst_aurora_choices` e o contrato. Rode `all_qmllint` e confira que o aviso de `ListeningRoomPanel.qml:37` sumiu.
- [ ] **Passo 5: commit** `feat: dá à página Ouvir junto o começo, os formulários e o aviso de privacidade do Aurora`

### Task 4: anfitrião — cabeçalho, pedidos, pessoas, convite, cargos e conhecidas

**Arquivos:**
- Criar: `src/ui/qml/RoomMemberRow.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar:
  - `src/ui/qml/ListeningRoomPanel.qml` (colunas do anfitrião, `room-host-menu`, `roleNamesByFingerprint`, `focusAfterMemberLeft`);
  - `src/ui/qml/RoomText.qml` (`hostCapacity` e `roleHolders` viram funções; `revoke`; tira `knownRole`) e `src/ui/translations/music-player_pt_BR.ts` (os dois plurais);
  - `docs/user-guide.md` (anfitrião: convite, “Cancelar convite”, pessoas).
- Testes: `tests/ui/quick/tst_listening_room.qml`, `tst_listening_room_roles.qml` e `tst_color_contrast.qml`

**Interfaces:**
- Consome: `RoomCard`, `AuroraAvatar`, `AuroraChip`, `AuroraIconButton`, `AuroraButton`, `AuroraMenu`, `AuroraMenuItem`, `AuroraMenuSeparator`, `AuroraTextField.readOnly`, `AuroraFeedback`, `AuroraNotice`, os ícones da tarefa 2.
- Produz:
  - `RoomMemberRow` das “Decisões”;
  - `ListeningRoomPanel.roleNamesByFingerprint: var`, `memberPresent(fingerprint): bool` (pelo `Instantiator` de `room.members`), `focusAfterMemberLeft(index: int)` e `openHostMenu(keyboard: bool)`;
  - `RoomText.hostCapacity(count)` e `roleHolders(count)`;
  - os ids do anfitrião; sai `room-close` (o menu tem `room-host-menu-close`, que nesta tarefa chama `closeRoom()` direto, com o texto `close`, como o botão de hoje).
  - O ⋯ de cada pessoa ainda abre o `RoomMemberMenu` de hoje; o diálogo entra na tarefa 5.

- [ ] **Passo 1: testes que falham.** Os testes de hoje passam aos ids novos com a mesma força. Em especial, `test_aPendingRequestOffersAcceptAndRejectByKeyboard`: o foco abre em `room-copy-link`; o Tab passa por `room-host-more`, `room-reject` e `room-approve`, nessa ordem; Enter em `room-approve` chama `approve`, Espaço em `room-reject` chama `reject`. Testes novos:
  - `test_theHostHeaderCopiesAndOffersMoreActions`: `room-copy-link` é Primary com `copy` e “Copiar link”; copiar mostra `room-link-copied` (“Link copiado.”, Success). `room-host-more` abre `room-host-menu` por Enter (espere `opened`; o foco no primeiro item) com “Cancelar convite” (só com `untilRevoked`), “Editar cargos…” e, depois de um separador, “Fechar sala” em perigo; não há `room-close`. Esc fecha só o menu e devolve o foco a `room-host-more`;
  - `test_theInviteCardShowsTheLinkLimitAndDuration`: `room-invite-link` é um campo só de leitura com o link; `room-invite-copy` copia e mostra o mesmo retorno; `room-invite-capacity` diz “Até 4 pessoas além de você” com 4 e “Até 1 pessoa além de você” com 1; `room-invite-duration` diz “Até você cancelar o convite” com `untilRevoked`; `room-revoke` é Quiet com `prohibit` e “Cancelar convite”, e chama `revoke`;
  - `test_membersShowAvatarNameAndChips`: o anfitrião tem o chip Accent “anfitrião”; a pessoa com cargo DJ em `knownPeople` tem o chip Neutral “DJ” (`room-member-role-chip`); a própria pessoa tem “você”; trocar o cargo em `knownPeople` troca o chip; o ⋯ só aparece nas outras pessoas, com o nome “Cargo e permissões de Lia”; nenhum texto nem nome acessível da linha contém “fp-”;
  - `test_theRolesCardSummarizesEachRole`: uma linha por cargo com o nome, o chip “cargo inicial” no inicial e “1 pessoa com este cargo” / “2 pessoas com este cargo”; `room-roles-edit` é Tonal com `pencil` e “Editar cargos…”;
  - `test_knownPeopleShowBlockedAsAChip` (em `tst_listening_room_roles.qml`, substitui o assert “Caio · bloqueada” de `test_aBlockedPersonIsLetBackInFromTheKnownList` com a mesma força): `room-known-name` é “Caio”, `room-known-blocked` é Error com “bloqueada”; “Desbloquear” chama `unblock` e o chip some.

  Em `tst_color_contrast.qml`, `test_roomInksKeepContrast`: o chip Accent, o chip Error, a diferença de sincronia em `textSecondaryColor` e o pedido sobre `selectionColor`, nos temas claro e escuro, com o mínimo de hoje para texto (4,5:1).
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. Os plurais entram à mão no `.ts`. No guia, “Revogar convite” vira “Cancelar convite” (e diz que também fecha a sala, como hoje), os cartões “Convite”, “Na sala” e “Pessoas conhecidas” e o ⋯ do cabeçalho.
- [ ] **Passo 4: ver passar** `tst_listening_room`, `tst_listening_room_roles`, `tst_color_contrast` (função a função se o arquivo abortar, ver tarefa 8), `tst_aurora_player` e o contrato.
- [ ] **Passo 5: commit** `feat: mostra a sala do anfitrião em cartões com o menu Mais ações`

### Task 5: diálogo da pessoa e diálogo de cargos

**Arquivos:**
- Criar: `src/ui/qml/RoomMemberDialog.qml` e `src/ui/qml/RoomRolesDialog.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Remover: `src/ui/qml/RoomMemberMenu.qml` e `src/ui/qml/RoomRolesEditor.qml` (e tirar de `cmake/RcMusicUi.cmake:193-194`)
- Modificar:
  - `src/ui/qml/ListeningRoomPanel.qml` (os dois diálogos, `blockingUiOpen`, o item `room-host-menu-roles`);
  - `src/ui/qml/RoomText.qml` (`overrideName`, `chooseAnotherInitialRole`, `rosterUnsaved`, as três permissões, `permissionDescription`, `rolesWindowTitle`, `editRoles`, `memberPermissionsTitle`; tira `memberMenuTitle`);
  - `docs/user-guide.md` (“Cargos” e “Cargo e permissões”).
- Testes: `tests/ui/quick/tst_listening_room_roles.qml`

**Interfaces:**
- Consome: `AuroraDialog`, `AuroraSelect`, `AuroraSegmented`, `AuroraSwitch`, `AuroraTextField`, `AuroraButton`, `AuroraFeedback`, `NavigationText.fillTwo`.
- Produz:
  - `RoomMemberDialog` (`AuroraDialog`): `required contract`, `room`, `fingerprint: string`, `nickname: string`, `openFor(fingerprint, nickname, opener)`; sinais `kickRequested(string fingerprint, string nickname)` e `blockRequested(string fingerprint, string nickname)`. Nesta tarefa, a página liga os dois sinais a `room.kick` e `room.block` direto (o comportamento de hoje); a tarefa 6 os troca pelas confirmações;
  - `RoomRolesDialog` (`AuroraDialog`): `required contract`, `room`, `selectedRoleId: int`, `say(message)` e as regras de `createRole`/`removeRole` de hoje;
  - `ListeningRoomPanel.openRolesDialog(opener: Item)`;
  - saem `room-member-menu`, `room-member-close`, `room-roles-editor`, `room-role-name-<id>`, `room-role-<id>-permission-<i>` e `room-role-remove-<id>`.

- [ ] **Passo 1: testes que falham.** Em `tst_listening_room_roles.qml`, os testes de hoje passam ao desenho novo com a mesma força:
  - `test_theRoleEditorWorksFromTheKeyboardAndNamesEachPermission`: abre `room-roles-dialog` por `room-roles-edit` (espere `opened`; título “Cargos da sala”; foco em `room-initial-role`); escolher DJ em `room-roles-list` mostra `room-role-name` “DJ” e as sete chaves com os nomes “Pular — cargo DJ” a “Adicionar do YouTube — cargo DJ”, com “Adicionar faixas das playlists”, “Adicionar playlists inteiras” e “Enviar faixas do computador” nos rótulos e a descrição de cada uma; Espaço numa chave chama `setRolePermission`; criar e renomear seguem o fluxo de hoje;
  - `test_theInitialRoleCannotBeRemovedUntilAnotherIsChosen`: `room-role-remove` do cargo inicial está desabilitado com a descrição “Para excluir, escolha outro cargo inicial”;
  - `test_theHostSetsAPersonsRoleAndOverridesAndKicksWithBlock`: o ⋯ de Lia abre `room-member-dialog` (espere `opened`) com o foco em `room-member-role` (“Cargo de Lia”, “Ouvinte”); ↓ chama `assign:fp-lia:2`; `room-member-permissions-title` é “Permissões de Lia”; `room-member-override-0` tem o nome “Pular (Lia)”, `-1` “Pausar (Lia)”, e o índice reflete a sobreposição de hoje; → em `-1` chama `override:fp-lia:1:1`, → de novo `1:0`, Home `1:-1`; `room-member-block` chama `block:fp-lia` (ainda sem confirmação nesta tarefa), o diálogo fecha e o foco vai ao ⋯ seguinte ou a `room-copy-link`;
  - `test_aRosterTheFileDidNotTakeShowsANotice`: `room-roster-unsaved` é um `AuroraNotice` Warning com o texto novo, anunciado uma vez.

  Testes novos:
  - `test_theMemberDialogFollowsItsPerson`: com o diálogo de Lia aberto, Lia sair de `room.members` fecha o diálogo; o foco vai a `focusAfterMemberLeft`. Com o diálogo aberto e o papel trocado para 0, ele fecha. Com Ana saindo e Lia ficando, o diálogo continua com Lia;
  - `test_theRolesDialogOpensFromTheMenuAfterItCloses`: “Editar cargos…” no menu do cabeçalho abre `room-roles-dialog` só depois do `closed` do menu; fechar pelo × (“Fechar”) devolve o foco a `room-host-more`; aberto por `room-roles-edit`, devolve a ele.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. Os nomes de duas lacunas usam `fillTwo`. No guia, “Cargos” passa a abrir em “Editar cargos…”, numa janela, e o ⋯ da pessoa abre uma janela com o cargo e as sete permissões (“Como o cargo”, “Liberar”, “Negar”).
- [ ] **Passo 4: ver passar** `tst_listening_room_roles`, `tst_listening_room`, o contrato e a linha “Sala” (o binding não mudou; confirma que os pinos C++ seguem).
- [ ] **Passo 5: commit** `feat: passa as permissões da pessoa e os cargos para diálogos Aurora`

### Task 6: confirmar antes de expulsar, bloquear e fechar a sala

Comportamento novo 6 do spec. É a única mudança de comportamento do produto nesta fatia.

**Arquivos:**
- Modificar:
  - `src/ui/qml/ListeningRoomPanel.qml` (as três confirmações, a ligação dos sinais do diálogo da pessoa, `room-host-menu-close`, `closeDialogs()`, `blockingUiOpen`);
  - `src/ui/qml/RoomText.qml` (`kickTitle`, `kickAdvice`, `blockTitle`, `blockAdvice`, `closeRoomTitle`, `closeRoomAdvice`, `closeRoomItem`);
  - `docs/user-guide.md` (expulsar, bloquear e fechar a sala pedem confirmação).
- Testes: `tests/ui/quick/tst_listening_room_roles.qml` (o `fakeRoom` ganha `closeRoom()`, que registra `close` e passa `role` a 0, se ainda não tiver)

**Interfaces:**
- Consome: `AuroraConfirmDialog` (`destructive`, `confirmEnabled`, `previousFocus`), `RoomMemberDialog.kickRequested`/`blockRequested`, `memberPresent`, `focusAfterMemberLeft`.
- Produz:
  - `room-kick-confirmation`, `room-block-confirmation` e `room-close-confirmation`, cada um com `fingerprint` e `nickname` (os de pessoa), pelas “Decisões”;
  - `ListeningRoomPanel.requestKick(fingerprint, nickname, opener)`, `requestBlock(fingerprint, nickname, opener)`, `requestClose(opener)` e `closeDialogs()`;
  - `room-host-menu-close` passa a `closeRoomItem` (“Fechar sala…”).

- [ ] **Passo 1: testes que falham:**
  - `test_kickAndBlockAskFirst_data` (linhas `kick` e `block`): no diálogo de Lia, `room-member-kick` (ou `-block`) fecha o diálogo da pessoa e, depois do `closed`, abre a confirmação (espere `opened`). Nada foi chamado ainda. A pergunta é “Expulsar Lia?” (ou “Expulsar e bloquear Lia?”), a consequência é o texto do anexo com “Lia”, o foco está em `-cancel` (“Cancelar”), e `-confirm` é DangerFilled com “Expulsar” (ou “Expulsar e bloquear”). `-cancel` não chama nada; `-confirm` chama `kick:fp-lia` (ou `block:fp-lia`) uma vez;
  - `test_closingTheRoomAsksFirst`: `room-host-menu-close` (“Fechar sala…”, perigo) abre `room-close-confirmation` só depois do `closed` do menu, com “Fechar a sala?”, a consequência da tabela, o foco em Cancelar e o confirmar DangerFilled “Fechar sala”. Cancelar não chama nada; confirmar chama `close` uma vez e a página volta ao começo;
  - `test_confirmationsFollowTheirPersonAndRoom` (Foco 1):
    - com a confirmação de Lia aberta, Lia sair de `room.members` fecha a confirmação; um `confirmed()` emitido depois não chama `kick`;
    - com a confirmação de Lia aberta e Ana saindo antes dela na lista, a confirmação continua e o confirmar chama `kick:fp-lia` (o alvo é a impressão digital, não o índice);
    - com qualquer das três abertas, `role` passar a 0 fecha a confirmação, e um `confirmed()` atrasado não chama o binding;
    - com a de bloquear aberta, `confirmEnabled` fica falso no mesmo instante em que Lia sai;
  - `test_roomConfirmationsReturnFocus` (Foco 2):
    - cancelar a de Lia devolve o foco ao `room-member-actions` de Lia; Esc também;
    - confirmar a de Lia, com Bia depois dela, leva o foco ao ⋯ de Bia; sem ninguém depois, ao ⋯ de quem vem antes; sem ninguém, a `room-copy-link`;
    - cancelar a de fechar devolve o foco a `room-host-more`; confirmar leva a `room-create`;
    - em nenhum caso o foco fica sem item (`Window.activeFocusItem` não nulo e dentro da página);
  - `test_roomDialogsHoldEscAndShortcuts_data` (Foco 3), uma linha por popup: `room-privacy-notice`, `room-host-menu`, `room-member-dialog`, `room-roles-dialog` e as três confirmações. Com cada um aberto (espere `opened`): `shell.inlinePageClosingAllowed` é falso; Espaço, M, F1, F2 e Ctrl+L não mudam reprodução, mudo, modos nem a gaveta (no molde de `tst_aurora_composition::test_homeMenusOwnTheirKeys`); Esc fecha só o popup e a página continua aberta. Fechar a página por `roomPanel.close()` fecha o popup (`closeDialogs()`).
- [ ] **Passo 2: ver falhar.** `test_kickAndBlockAskFirst` tem de falhar porque o binding é chamado sem confirmação (o comportamento de hoje).
- [ ] **Passo 3: implementar** conforme as “Decisões”. No guia, a parte de expulsar diz que o RC Music pergunta antes, o que acontece em cada caso (o texto do anexo) e que fechar a sala também pergunta e o que fica com o anfitrião.
- [ ] **Passo 4: ver passar** `tst_listening_room_roles`, `tst_listening_room`, `tst_aurora_composition`, o contrato e a linha “Sala”.
- [ ] **Passo 5: commit** `feat: confirma antes de expulsar, bloquear e fechar a sala`

### Task 7: convidado — pessoas, playlists do anfitrião, conexão e música

**Arquivos:**
- Modificar:
  - `src/ui/qml/ListeningRoomPanel.qml` (colunas do convidado, `room-leave`, recolher das playlists);
  - `src/ui/qml/RoomText.qml` (`catalogTitle`, `catalogNoPermission`, `addAllName`, `uploadOwn`, `uploadOwnName`, `uploading`, `connectionTitle`, `ownMusicTitle`);
  - `src/ui/qml/QueueText.qml` (`:61-62`) e `src/ui/qml/QueuePanel.qml` (ícone de `queue-room-upload`);
  - `docs/user-guide.md` (convidado).
- Testes: `tests/ui/quick/tst_listening_room.qml`, `tst_listening_room_roles.qml` e `tst_aurora_player.qml` (`:1204`, `:1212`)

**Interfaces:**
- Consome: `RoomCard`, `RoomMemberRow`, `AuroraStepper.formatValue` e `description`, `AuroraNotice`, `AuroraIconButton`, os ícones `sign-out` e `upload`.
- Produz:
  - `ListeningRoomPanel.collapsedPlaylists: var` (mapa `playlistId → true`) e `togglePlaylist(playlistId)`;
  - os ids do convidado; o `RoomOutputOffsetField` sai da página (continua nas Preferências).

- [ ] **Passo 1: testes que falham.** Os testes de hoje passam ao desenho novo com a mesma força:
  - `test_aGuestCannotChangeShuffleOrRepeat`, `test_aGuestsTransportFollowsItsPermissions` e `tst_aurora_player.qml:1204`/`:1212`: “O anfitrião controla” e “O anfitrião não liberou”;
  - `test_aGuestAdjustsTheOutputOffsetByKeyboard`: `room-guest-output-offset` é um `AuroraStepper` com o nome “Ajuste de sincronia”, a descrição com “Bluetooth” e “0 ms”; o foco abre em `room-leave`, e o Tab (sem catálogo) vai ao passo; ↑ dá 10 e “+10 ms”, ↓↓ dá −10 e “−10 ms”; mudar a preferência por fora dá 250;
  - `test_aGuestAddsFromTheHostsPlaylists`: `room-catalog-title` é “Playlists do anfitrião”; `room-catalog-add-all` tem o nome “Adicionar todas as faixas de Festa”; `room-catalog-add` adiciona como hoje;
  - `test_aGuestSendsItsOwnTrackOnlyWithThePermission`: `room-upload-own` é Tonal com `upload`, “Adicionar do computador” e o nome novo; `room-uploading` é “Enviando sua faixa…”; `queue-room-upload` usa o ícone `upload`.

  Testes novos:
  - `test_theGuestHeaderLeavesTheRoom`: `room-leave` é Danger (não preenchido) com `sign-out` e “Sair da sala”, e chama `leave` sem confirmação;
  - `test_theHostsPlaylistsCollapse`: as playlists começam abertas; `room-catalog-toggle` (nome “Festa”, `Accessible.expanded` verdadeiro, ícone `caret-down`) fecha a playlist: as faixas dela somem e saem do Tab, o ícone vira `caret-right` e `Accessible.expanded` fica falso; abrir de novo devolve as faixas; o foco fica no botão;
  - `test_theGuestConnectionShowsItsState_data` (`connecting`, `waiting`, `joined`, `reconnecting`): `room-guest-status` mostra o texto de hoje e o ícone da tabela das “Decisões”;
  - `test_hostAndGuestSeeOnlyTheirControls` (Foco 5): como convidado, não existem visíveis `room-member-actions`, `room-copy-link`, `room-host-more`, `room-roles`, `room-known`, `room-invite` nem `room-requests`, e as linhas de pessoa não têm chip de cargo; como anfitrião, não existem visíveis `room-leave`, `room-catalog`, `room-connection` nem `room-own-music`; nos dois papéis, nenhum `Text` visível nem `Accessible.name` da página contém “fp-” (varra a árvore);
  - `test_minimumWindowKeepsTheRoomReachable` (Foco 4), a 720×520, nos três estados:
    - sem sala, com o formulário de criar: uma coluna; `room-duration` cabe na largura do formulário, com as duas opções em mais de uma linha e sem elipse; `room-open` fica à vista depois do Tab;
    - anfitrião com três pessoas, um pedido e duas conhecidas: uma coluna; Tab até `room-unblock` leva cada item com foco inteiro à vista, com o anel sem corte; nada rola dentro de algo que rola;
    - `room-member-dialog` cabe na janela (largura até 688), e Tab até `room-member-block` o mantém à vista;
    - convidado: `room-guest-output-offset` e `room-upload-own` ficam à vista depois do Tab.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. No guia, o convidado: “Sair da sala”, “Playlists do anfitrião” (abrir e fechar), “Sua conexão” com o ajuste de sincronia, “Adicionar do computador” e “O anfitrião controla”.
- [ ] **Passo 4: ver passar** `tst_listening_room`, `tst_listening_room_roles`, `tst_aurora_player`, `tst_queue` (se citar `queue-room-upload`; confira com `grep`) e o contrato.
- [ ] **Passo 5: commit** `feat: dá ao convidado a sala em cartões, com a conexão e a música dele`

### Task 8: capturas, documentação e validação da fatia

**Arquivos:**
- Modificar: `tests/ui/quick/tst_listening_room.qml` (capturas), `docs/ui-tests.md`
- Capturas em `out/product/ui-redesign-captures/ouvir-junto` (não versionadas)

- [ ] **Passo 1: capturas.** Acrescente `test_roomCaptures`, a 1440×900 e 720×520, nos temas claro e escuro, com `RC_MUSIC_UI_ARTIFACT_DIR` e o `driver.artifactPath`, no molde de `tst_playlists::test_playlistsCaptures` (com `testProductUiContract`), sem espera fixa (`tryVerify` em `opened` e `waitForPolish`). As cenas são:
  - `start`: sem sala, com o formulário de criar aberto;
  - `host`: anfitrião com um pedido, três pessoas (uma com cargo DJ e sincronia), o convite com `untilRevoked`, dois cargos e uma conhecida bloqueada;
  - `guest`: convidado com duas playlists (uma fechada), a conexão em `joined` e a permissão de enviar;
  - `member`: o diálogo de Lia com uma sobreposição;
  - `close`: a confirmação de fechar a sala.

  Os nomes ficam `aurora-ouvir-junto-<cena>-<1440|720>-<light|dark>.png`. Abra as 20 imagens e confira:
  - que batem com `sala.mjs`, salvo o que as “Decisões” e os “Achados” tiram;
  - que nenhum texto fica cortado sem elipse nem sobreposto, e nada sai da janela a 720×520;
  - que o perigo (preenchido só no confirmar), o sucesso, o aviso e o chip Accent aparecem na cor certa nos dois temas.
- [ ] **Passo 2: `docs/ui-tests.md`.** Acrescente a seção “Ouvir junto (fatia 10)”, no formato de “Atividade (fatia 9)”, com:
  - a página só Aurora (sem fixture) e os estados;
  - os ids mantidos, novos e os que saíram (tabela “Ids”);
  - os arquivos novos `RoomCard.qml`, `RoomMemberRow.qml`, `RoomMemberDialog.qml` e `RoomRolesDialog.qml`, os removidos `RoomMemberMenu.qml` e `RoomRolesEditor.qml`, e os ícones `sign-out`, `upload`, `prohibit` e `user-minus`;
  - a tabela das três confirmações, com o alvo, o sumiço e a volta do foco;
  - a ordem de Tab de cada papel e a regra de 720×520;
  - que nenhum teste da sala toca som (o falso nos testes Quick; o player silencioso por `127.0.0.1` em `rc_music.room.end-to-end`);
  - a pasta das capturas.

  Na seção “Peças Aurora”, acrescente `maximumWidth` à linha do segmentado e `formatValue`/`description` à do passo, em `tst_aurora_choices`.
- [ ] **Passo 3: validação da fatia:**
  - cada arquivo de `tests/ui/quick` num processo próprio, com `QT_FATAL_WARNINGS=1` (0 failed em cada). Rode também o `rc_music.ui.quick` de processo único uma vez;
  - registre, sem filtrar nem esconder: `tst_color_contrast` como arquivo inteiro e o `rc_music.ui.quick` de processo único podem abortar no aviso `AuroraInteraction: Cannot find member data`, que já existe no `main`. Se abortar, rode o arquivo função a função e relate as duas coisas;
  - `rc_music.ui.contract` e `rc_music.ui.build-boundary`;
  - a linha “Sala” de “Comandos” (cinco testes), em segundo plano;
  - os smokes `rc_music.process.combined-startup`, `error-recovery` e `tray-lifecycle`, depois de recompilar `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests`: a casca de produção carrega os arquivos novos sem aviso;
  - `all_qmllint`, onde só vale o aviso antigo de `NavigationButton.qml:2` (o de `ListeningRoomPanel.qml:37` saiu na tarefa 3).

  Relate à parte o que passou, o que falhou e o que ficou pendente. Registre como riscos residuais:
  - uma sala real, com duas máquinas, servidor de apresentação e som, não foi usada; os testes usam o falso e o player silencioso;
  - o leitor de tela real não foi usado: a consequência das confirmações como descrição, o `Accessible.expanded` das playlists e o `AuroraFeedback` de “Link copiado.” (que não é anunciado) ficam para a passada de acessibilidade;
  - “Cancelar convite” fecha a sala sem confirmação (ver “Achados”, 4).
- [ ] **Passo 4: commit** `test: grava as capturas da Ouvir junto e documenta a fatia 10`

---

## Pendências de planos anteriores

Incluídas, porque são da sala ou de algo que uma tarefa dela já toca:
- **Plano 1, M11 (segmentado sem largura nem elipse):** a tarefa 2 dá `maximumWidth` com quebra de linha. A Atividade (plano 9) deixou para cá; os filtros dela continuam sem `maximumWidth` e passam sem edição.
- **Planos 3 a 9, aviso antigo do `qmllint` em `ListeningRoomPanel.qml:37`:** a tarefa 3 liga a propriedade do `PageSurface` em vez de redeclarar; a tarefa 8 confere.
- **Plano 3, `queue-room-upload` com o ícone `plus`:** a tarefa 7 troca por `upload`.
- **Plano 3, o anfitrião com a fila local vazia vê `queue-empty`:** está certo (a fila do anfitrião é a local); a fatia não muda, e a seção de `docs/ui-tests.md` registra o motivo.
- **Plano 6, menus:** abrir só por `openFrom`, a flag de teclado vinda do gatilho, o diálogo adiado para o `closed` e o menu que fecha quando a sala acaba (tarefa 4).
- **Plano 6, commits:** mudança de `src/` fica fora do commit `test:` da tarefa 8.
- **Plano 6, aborto `AuroraInteraction`:** registrado na validação da tarefa 8, sem filtro.
- **Plano 8, recompilar os executáveis antes dos smokes:** “Comandos” e tarefa 8.
- **Plano 9, `tst_listening_room:529` adaptado:** continua verde; a tarefa 7 não o toca além dos textos.

Deixadas para os donos:
- **`AuroraButton.iconOnly` sem teste (plano 8):** a sala não o usa (os ⋯ e o copiar são `AuroraIconButton`); fica com a primeira fatia que o reusar;
- **`AuroraSegmented.backtabItem` sem teste de peça (plano 9):** a sala não o usa; fatia 14;
- **Shift+F10 com modificadores nos quatro lugares antigos (plano 7):** fatia 14. A sala não cria gatilho novo;
- **“0 faixa” e o plural com 0 (plano 8):** `roleHolders(0)` também diz “0 pessoa com este cargo”, pela regra de plural do pt_BR do Qt; fatia 13, junto com `sentencePair`;
- **o leitor de tela lê a consequência das confirmações (plano 1) e o `AuroraFeedback` não anunciado (plano 9):** passada de acessibilidade;
- **o player cresce até 8 px na janela compacta com o selo da sala (plano 2):** dono do player;
- **`RoomOutputOffsetField` e `room-output-offset` nas Preferências:** fatia 11.

## Achados do rascunho

1. **A sala não tem ramo de fixture.** `Main.openRoomPage` só abre com `inlinePages`, e o painel já é `embedded: true`. Proposta: mudar a página no lugar, sem o `Loader` exclusivo dos planos 8 e 9, e manter `tst_aurora_navigation` (linha `room`, `pageless`) sem edição.
2. **[Decisão do mantenedor] O corpo de “Fechar sala” do anexo não bate com o código.** O anexo propõe “O que está tocando continua com você” e pede para confirmar. `ListeningRoomHost::end(Closed)` manda `RoomBye` a todos, tira da fila do anfitrião as faixas que convidados enviaram do computador (`guest_items_`) e desliga a ordem da sala; as faixas que vieram das playlists ficam. Se a faixa atual era de um convidado, ela sai. Proposta: “Todas as pessoas saem da sala agora. A sua fila continua com você, sem as faixas que as pessoas enviaram do computador.” Se o mantenedor preferir o texto do anexo, é a troca de uma chave e de um pino.
3. **[Decisão do mantenedor] Expulsar esquece a pessoa.** O anexo pede para confirmar se quem é expulso precisa de aprovação para voltar. Sim: `kick` tira a pessoa das conhecidas, com o cargo e os ajustes, e ela precisa pedir de novo. O corpo do anexo (“Com o convite, pode pedir para entrar novamente.”) está certo. Proposta: usar o anexo como está; se o mantenedor quiser avisar que o cargo e os ajustes se perdem, acrescentar “O cargo e os ajustes dela são esquecidos.” ao fim.
4. **[Decisão do mantenedor] “Cancelar convite” também fecha a sala.** `revoke()` encerra a sala (`end(Revoked)`) e apaga o convite salvo, mas o spec só pede confirmação para as três ações. Proposta: não acrescentar uma quarta confirmação nesta fatia (seria regra nova fora do spec), manter o texto “Cancelar convite” do anexo e registrar o risco na tarefa 8. Se o mantenedor quiser, a quarta confirmação segue o molde de `room-close-confirmation`, com a pergunta “Cancelar o convite?” e um corpo que diga que a sala fecha.
5. **[Decisão do mantenedor] Textos fora do anexo.** O spec e o mockup dão rótulos que o anexo não tem: `idleTitle` (“Ouça junto, ao mesmo tempo”, do mockup), `memberPermissionsTitle` (“Permissões de %1”), `connectionTitle` (“Sua conexão”) e `ownMusicTitle` (“Sua música”), do spec, e `closeRoomItem` (“Fechar sala…”, reticências do glossário). Proposta: usá-los como estão, escritos no estilo do anexo; o mantenedor confirma ou troca antes da tarefa 3.
6. **O modelo de pessoas não tem o nome do cargo.** `room.members` publica `isHost` e `isSelf`, não `roleName`. Proposta: o mapa `roleNamesByFingerprint` a partir de `room.knownPeople`, sem mudar o binding; o convidado não tem `knownPeople` e vê só o chip “anfitrião”.
7. **Linhas do mockup sem dado.** “Tocando agora” e “Conectando…” por pessoa, “Pedido feito agora”, a contagem “4 de 5” no título de “Na sala”, a descrição do cabeçalho por estado (“Você abriu a sala. 3 pessoas ouvem com você.”), “Conectado e no tempo da sala”, “Mande um arquivo seu para a fila da sala.” e “N faixas” no cabeçalho de cada playlist. O binding não publica o estado de cada pessoa nem a hora do pedido, e o resto não está no anexo. Proposta: deixar fora; a conexão usa o `guestStatus()` de hoje; o cabeçalho mantém a descrição de hoje. `entryCount` existe no catálogo e pode virar “N faixas” numa fatia de textos, com plural.
8. **[Decisão do mantenedor] “Copiar convite” ou “Copiar link”.** O spec chama o botão do cabeçalho de “Copiar convite”; o catálogo tem “Copiar link” e o anexo não o troca. Proposta: “Copiar link” no cabeçalho e no ícone do cartão, que fazem o mesmo; os dois botões com o mesmo nome são aceitáveis porque estão em lugares diferentes e um é só ícone.
9. **“Novo cargo” precisa de nome.** O spec dá um botão “Novo cargo” na lista; `createRole(name, perms)` exige o nome. Proposta: manter o campo “Nome do novo cargo” e “Criar cargo” sob a lista, como hoje.
10. **Ajuste de sincronia com sinal.** O `RoomOutputOffsetField` (`SpinBox` próprio, `editable: false`) mostra `+N`/`−N`, e as Preferências o usam com testes congelados. Proposta: a página da sala usa o `AuroraStepper` com `formatValue` e editável (com `+`, `-` e `−`), e o campo antigo fica nas Preferências até a fatia 11.
11. **O segmentado da duração não cabe.** “Até você fechar o RC Music” e “Até você cancelar o convite” somam cerca de 440 px, mais que o cartão de 360 px do mockup. Proposta: o cartão do formulário passa a 400 px e o segmentado ganha `maximumWidth` com quebra de linha (M11), sem elipse, para não esconder a diferença entre as duas opções.
12. **O aviso de privacidade vira diálogo.** O spec pede; hoje é um passo da página. Proposta: `AuroraDialog` sem ×, com “Voltar” e “Entendi”; Esc equivale a “Voltar”, e nada é gravado sem “Entendi”.
13. **Id do botão de fechar o aviso de erro.** O `AuroraNotice` nomeia a ação secundária `<controlId>-secondary`. Proposta: `room-error-dismiss` vira `room-error-secondary`, e o teste muda com a mesma força.
14. **[Decisão do mantenedor] A permissão “Adicionar do YouTube” não faz nada hoje.** O anexo mantém o rótulo com a descrição “Reservado”. Proposta: mostrar como o anexo, com a descrição; o mantenedor decide se a linha some do diálogo da pessoa e do de cargos até a função existir.
15. **Plural com 0.** `roleHolders(0)` sai “0 pessoa com este cargo” pela regra do pt_BR. Proposta: deixar com a fatia 13, que trata “0 faixa”.
16. **Textos da sala fora de `RoomText`.** `QueueText.hostControls`/`hostNotAllowed` (“O host…”) e `ApplicationText::roomUploadDialogTitle` são da área da sala. Proposta: incluí-los aqui (tarefas 1 e 7), com os pinos de `tst_listening_room`, `tst_listening_room_roles` e `tst_aurora_player`.
17. **Ordem Recusar, Aceitar.** Hoje a ordem é Aceitar, Recusar; o mockup põe Recusar (discreto) antes de Aceitar (principal). Proposta: a ordem do mockup, também no Tab, e o teste de teclado muda com a mesma força.
18. **Chip de cargo × seletor de cargo.** O id `room-member-role` já é do seletor do diálogo, que os testes usam. Proposta: o chip da linha é `room-member-role-chip`.
19. **As listas da sala não precisam de virtualização.** Pedidos, pessoas (até 11), conhecidas e cargos são curtos. Proposta: `Repeater` dentro dos cartões, com cada botão na ordem de Tab, em vez de uma lista de uma parada só como na Atividade.
20. **“Sair da sala” sem confirmação.** O spec dá o tipo perigo, mas não pede confirmação, e sair não apaga nada do convidado. Proposta: sem confirmação, como hoje.
21. **Nenhum teste toca som.** Os testes Quick usam o falso; `rc_music.room.binding` roda sem backend de áudio; `rc_music.room.end-to-end` usa o player silencioso por `127.0.0.1`. Uma conferência manual com som, numa sala real, fica fora desta fatia e pediria aviso e permissão antes.
