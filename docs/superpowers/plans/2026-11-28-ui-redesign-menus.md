# Redesenho da interface, fatia 6: menu da faixa em todo lugar — plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para executar este plano tarefa por tarefa. Os passos usam caixas (`- [ ]`) para acompanhamento.

**Objetivo:** levar o menu da faixa a todos os lugares desta fatia, com o mesmo gesto em todos (botão direito, ⋯, tecla Menu e Shift+F10, foco no primeiro item, Esc devolve o foco):
- **Fila**, na gaveta e na estante “Na sua fila” da Início: Tocar agora · Versões da letra… · Tentar tocar novamente (se falhou) · Localizar arquivo… (se indisponível) · ─ · Mover para cima · Mover para baixo · ─ · Remover da fila;
- **Biblioteca** na estante “Da sua biblioteca” da Início, com ▶, + e ⋯ nos cartões, reusando o menu da página Biblioteca;
- **“Nova playlist…”** no submenu “Adicionar à playlist ›”, nos dois lugares da Biblioteca.

Também fecha as pendências dos planos 4 e 5 que são desta fatia: a ocorrência relocalizada que não pode ser tocada pela Início, o `nextQueueTitle` que não avisa quando a próxima linha muda sem `stateChanged`, o guia de uso que ainda diz “Tentar reproduzir novamente” e o clique direito que falta nos cartões da grade da Biblioteca.

**Arquitetura:**
- **C++:**
  - `PlayerPresenter` passa a recalcular `nextQueueTitle` quando o modelo da fila muda e só avisa quando o valor muda;
  - `PlaylistsBinding::createPlaylistWith` cria a playlist e põe os arquivos nela numa só gravação; `LibraryBinding::addToNewPlaylist` a chama por uma seam nova, ligada no `main.cpp`.
- **Peças:** `AuroraMenu` ganha `openFrom` (abre, foca o primeiro item usável quando veio do teclado e devolve o foco no `closed` sem roubá-lo de quem a ação abriu). `AuroraMenuItem` ganha a ação de pressionar do leitor de tela. `AuroraTrackCard` ganha o pedido de menu (botão direito, Menu, Shift+F10), `enqueueShown` e ⋯ também no indisponível. Ícone novo `retry`. Diálogo novo `PlaylistNameDialog.qml` (nome de playlist), que a fatia 8 reusa.
- **Menus por lugar:** `QueueTrackMenu.qml` (novo) e `LibraryTrackMenu.qml` (existente), os dois feitos só de `AuroraMenu`, `AuroraMenuItem` e `AuroraMenuSeparator`. `LibraryTrackActions.qml` (novo) junta o menu da Biblioteca, a confirmação de remover e o diálogo de nova playlist com as chamadas ao binding, e serve à página e à Início.
- **Gaveta:** o menu Basic `queue-row-menu` fica só no fixture; o Aurora usa `QueueTrackMenu` com os mesmos ids, em `Loader`s exclusivos. As linhas ganham ⋯ só no Aurora.
- **Início:** as duas estantes ganham as ações do cartão e o menu do seu lugar; `HomePage.blockingUiOpen` entra no `windowContextFree` do `Main`.

**Stack:** C++20, Qt 6.11.2 Quick/QML com estilo Basic, Qt Test e Qt Quick Test, CMake/Ninja.

**Spec:** [2026-11-22-ui-redesign-design.md](../specs/2026-11-22-ui-redesign-design.md). Seções usadas:
- decisões 7 e 8 (“Menus da faixa por lugar: Estão certos”);
- “Peças” 2, 11, 12 e 16;
- “Telas › Início” e “Telas › Gaveta da Fila”;
- “Comportamento novo” 2, 4 (só o que não é playlist), 5 e 8, com a tabela de menus por lugar;
- “Acessibilidade › Teclado” e “Leitor de tela”;
- “Ordem das fatias”, que separa esta fatia da 7 (Buscar) e da 8 (Playlists).

O anexo de textos é o [2026-11-22-ui-redesign-copy.md](../specs/2026-11-22-ui-redesign-copy.md), seções `QueueText.qml`, 4.1, 4.4 e o glossário. Os mockups aprovados são `out/product/ui-redesign-mockups-20261122/gerador/menus.mjs`, `home.mjs`, `biblioteca.mjs` e os itens 7 e 10 de `decisoes.md`. O formato e as convenções vêm do [plano 5](2026-11-28-ui-redesign-biblioteca.md).

## Restrições globais

As mesmas do [plano 5](2026-11-28-ui-redesign-biblioteca.md) (“Restrições globais”), que repetem as dos planos 2, 3 e 4, com estes ajustes:

- **Fixture M0 intacto:**
  - os ramos `!inlinePages`, `!editorial`, `!overlayMode` e `usesFrozenFixture` não mudam de aparência, ordem de Tab, ids nem textos. O Aurora é escolhido por `!presenter.usesFrozenFixture`;
  - passam **sem edição**: `tst_empty_shell`, `tst_high_contrast`, `tst_lifecycle`, `tst_lifecycle_transitions`, `tst_keyboard_shortcuts`, `tst_keyboard_exit`, `tst_keyboard_full_journey`, `tst_aurora_shell`, `tst_lyrics_reader` e os casos com `testPlayerPresenter` de `tst_preferences` e `tst_accessibility_*`;
  - `tst_empty_shell` abre `queue-row-menu` pela tecla Menu no fixture: o menu Basic continua lá, igual;
  - se um deles precisar mudar, pare: é sinal de que o ramo congelado foi tocado.
- **Ids que existem nos dois modos** vivem em `Loader`s de `active` exclusivo. Nesta fatia isso vale para `queue-row-menu` e os `queue-menu-*`: o Basic no `Loader` com `!overlayMode`, o `QueueTrackMenu` no `Loader` com `overlayMode`. Confira com `rg` antes de criar `home-queue-*`, `home-library-*` e `queue-row-more`.
- **Texto visível** só em `*Text.qml`, com `qsTr`.
  - O scanner (`tests/ui/qtest/ShellUiContractTests.cpp`) recusa literais em qualquer outro lugar, comentários incluídos. Aceita só `objectName`, `iconName`, `controlId`, `trailingIconName` e `leadingIconName`. Por isso o prefixo de ids de um menu é a propriedade `controlId` (ex.: `controlId: "home-queue"`), nunca uma propriedade de nome livre.
  - Nada de ternário com literais: escolhas de texto viram funções no catálogo.
  - `"transparent"` só direto em `color:` ou `border.color:`.
  - Duas lacunas no mesmo texto se preenchem numa passada só, com `NavigationText.fillTwo`, nunca `.arg(a).arg(b)`.
  - Quando o anexo troca uma chave que o fixture mostra, crie uma chave nova para o Aurora e mantenha a antiga. As chaves de `QueueText` trocadas aqui (`retry`, `retryDescription`, `retrying`, `locateDescription`, `sourceRelocated`, `manageLyrics`) só aparecem com `!usesFrozenFixture`, então a troca é direta. `sourceUnavailable` (“Arquivo não disponível.”) e `remove` (“Remover”) são fixados por `tst_empty_shell` e **não** mudam nesta fatia.
- **Traduções:** o `.ts` (`src/ui/translations/music-player_pt_BR.ts`) é curado à mão e só guarda plurais. Esta fatia não cria plural, então o `.ts` não muda. Nunca rode o alvo `m0_qt_shell_ui_lupdate` nem `develop.ps1 format -Apply`. Formate só os arquivos tocados, com `qmlformat` ou `clang-format`.
- **Fontes:** todo `Text` do Aurora define família e tamanho com tokens do contrato.
- **Foco (fatos medidos no Qt 6.11.2):**
  - um popup é uma cerca de Tab;
  - no `aboutToHide` o popup já soltou o foco, então devolva o foco no `closed`;
  - `CloseOnEscape` engole os atalhos da janela;
  - `KeyNavigation` é recíproco: use relés de tamanho zero e não aponte de item oculto para item de fora;
  - listas horizontais ou virtualizadas usam `cacheBuffer: 0`;
  - um `Dialog` Basic com `title` desenha o próprio cabeçalho: use `header: null`;
  - nada focável fica sob gaveta, menu ou diálogo.
- **Testes Quick:** rodam com `QT_FATAL_WARNINGS=1`; sem esperas de tempo novas (use `tryVerify`, `tryCompare` e `waitForPolish`); nenhum teste toca som real (o `PresenterPlaybackBackend` falso nos testes C++, a biblioteca falsa e o driver nos Quick).
- **TDD:** cada mudança de comportamento começa por um teste que falha pelo motivo certo. Troca de texto ajusta o pino com a mesma força.
- **Arquivos QML novos** entram em `cmake/RcMusicUi.cmake`: `QueueTrackMenu.qml`, `LibraryTrackActions.qml` e `PlaylistNameDialog.qml`. Os ícones entram sozinhos pelo `file(GLOB … assets/icons/*.svg)`.
- **Ícones:** um novo, `assets/icons/retry.svg`, do Phosphor regular `arrow-clockwise` (`phosphor-icons/core`, commit `2b75f3ad12b420c9504ef05df8d2564a28f8500e`), no formato de `assets/icons/external.svg` (`viewBox="0 0 256 256"`, `fill="currentColor"`). O aviso em `packaging/windows/notices/phosphor/` já cobre o conjunto. Os outros já existem: `play`, `lyrics`, `folder-open`, `arrow-up`, `arrow-down`, `minus`, `plus`, `more`, `playlist`, `trash`, `caret-right`, `warning`.
- **Sem dependência nova, sem telemetria e sem rede.**
- **Commits:** pequenos, atômicos, Conventional Commits no imperativo em português, terminando com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. A documentação muda no mesmo commit da mudança que a afeta.
- **Capturas:** confira cada uma a olho, nos dois tamanhos e nos dois temas, antes de dar a tarefa por pronta.

### Comandos

Ambiente: `QT_QPA_PLATFORM=offscreen`, `QSG_RHI_BACKEND=software`, `QT_QUICK_CONTROLS_STYLE=Basic` e `QT_FATAL_WARNINGS=1`. O diretório de build é `$b='out/product/tests'` (relativo à worktree).

| Para | Comando | Passou quando |
|---|---|---|
| Compilar os testes de UI | `cmake --build $b --target rc_music_ui_quick_tests rc_music_ui_contract_tests` | sem erro |
| Um arquivo Quick | `& "$b/tests/ui/rc_music_ui_quick_tests.exe" -input tests/ui/quick/<arquivo>.qml -import "$b/tests/ui/qml" -o -,txt` | `Totals: N passed, 0 failed` |
| Presenter | `ctest --test-dir $b -R '^rc_music\.ui\.presenter$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Biblioteca e playlists | `ctest --test-dir $b -R '^rc_music\.(library\.binding\|playlists\.binding)$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Smokes de processo | `ctest --test-dir $b -R '^rc_music\.process\.(combined-startup\|error-recovery\|tray-lifecycle)$' --output-on-failure --no-tests=error` | `100% tests passed` |

A suíte Quick inteira (`rc_music.ui.quick`), o contrato, o `build-boundary`, os smokes e o `all_qmllint` rodam uma vez, na tarefa 9.

## Foco da revisão

1. **O menu devolve o foco e rouba o de quem a ação abriu.** “Versões da letra…”, “Localizar arquivo…”, “Remover da biblioteca…” e “Nova playlist…” abrem diálogo ou seletor enquanto o menu ainda some. O foco tem de ficar no que abriu; só volta ao alvo do menu quando ninguém o pegou. Testes: tarefa 3, `test_closingDoesNotStealFocusFromWhatTheItemOpened`; tarefa 4, `test_lyricsVersionsFromTheMenuKeepTheDialogFocus`.
2. **O alvo do menu muda enquanto ele está aberto.** A faixa avança, a linha é removida ou reordenada por outro caminho. Na gaveta isso já tem teste (`tst_local_queue_menu_context`); na Início, o menu fecha quando o cartão some e um gatilho atrasado não age em outra faixa. Teste: tarefa 6, `test_homeQueueMenuClosesWhenItsTrackLeaves`.
3. **Menu na borda da janela de 720×520.** O menu da Fila tem 7 itens à vista e dois separadores. Aberto pelo último cartão da estante ou pela última linha da gaveta, ele fica inteiro dentro da janela. Testes: tarefa 4, `test_queueMenuStaysInsideTheMinimumWindow`; tarefa 6, `test_homeQueueMenuStaysInsideTheMinimumWindow`.
4. **Atalhos da janela com um menu da Início aberto.** Espaço, M, F1, F2, Shift+→ e Ctrl+L não agem, e Esc fecha só o menu, sem sair da Início. Teste: tarefa 6, `test_homeMenusOwnTheirKeys`.
5. **Nome de playlist em branco, longo ou com `%2`.** “Criar playlist” fica desabilitado só com espaços; o nome vai inteiro para o binding; o aviso preenche título e nome numa passada só. Testes: tarefa 2, `createPlaylistWithRefusesBlankNamesEmptyPathsAndBusyBindings`; tarefa 7, `test_newPlaylistFromTheMenu`.

## Decisões deste plano

- **Escopo:** a fatia 6 do spec. Ficam para os planos donos:
  - **plano 7 (Buscar):** o menu do resultado do YouTube (Baixar · Abrir no YouTube) e o clique duplo que não faz nada;
  - **plano 8 (Playlists):** o menu da faixa de playlist, Tocar agora e Adicionar à fila por faixa de playlist e da playlist inteira. O `PlaylistNameDialog` desta fatia fica pronto para Nova playlist, Renomear e Salvar fila como playlist de lá;
  - **fatia 14:** trocar o delegado da gaveta por `AuroraTrackRow`. O delegado da Fila é o mesmo do fixture; esta fatia só acrescenta o ⋯ no Aurora, num `Loader`.
  - **Convidado de sala:** a lista da sala (`room-queue-list`) continua sem menu da faixa, como hoje, porque o que ele pode fazer depende das permissões da sala e já está na barra e em Alt+↑/↓ e Delete. Os cartões da Início do convidado continuam desabilitados (`openingEnabled` falso), sem menu.
- **Um componente por lugar, não um só para tudo:** o spec pede que nenhuma tela reimplemente a **peça** menu. A peça é `AuroraMenu`/`AuroraMenuItem`/`AuroraMenuSeparator`, e todo menu é feito só dela. Cada lugar da tabela tem itens, condições e ações próprios, e cada um é usado em duas telas: `LibraryTrackMenu` (página Biblioteca e estante da Início) e `QueueTrackMenu` (gaveta e estante da Início). Um componente único com um “lugar” trocaria quatro conjuntos de condições por `if`s e juntaria ações que não se cruzam. O comportamento comum (abrir, foco no primeiro item, devolver o foco, leitor de tela) fica na peça, não nos dois menus.
- **Abrir o menu (`AuroraMenu.openFrom`):**
  - `function openFrom(anchor: Item, focusTarget: Item, x: real, y: real, keyboard: bool)` faz `popup(anchor, x, y)` e guarda `focusTarget`;
  - com `keyboard`, no `opened` o foco vai ao primeiro item `visible`, `enabled`, com altura maior que 0 e `focusPolicy` diferente de `NoFocus`; com o mouse, nenhum item recebe foco;
  - no `closed`, o foco volta a `focusTarget` só se ele está visível e habilitado **e** o foco da janela está vazio, no `contentItem` da janela ou dentro do próprio menu. Se outro popup ou controle pegou o foco, nada muda. Isso substitui o `keyboardOpened` do `LibraryTrackMenu` e o `onClosed` da `LibraryPanel`;
  - posição: pelo ⋯, o menu pende da borda direita do botão (`opener.width - menu.implicitWidth`, `opener.height`); pelo teclado ou botão direito numa linha, da coluna de ações da linha; num cartão, do centro da capa. O `Menu` Basic mantém o popup dentro da janela; o teste de 720×520 confere.
- **Leitor de tela no menu:** `AuroraMenuItem` ganha `Accessible.onPressAction: if (enabled) click()`. Cada item tem nome (o texto) e, quando desabilitado ou condicional, descrição com o motivo. O teclado com leitor de tela usa as mesmas teclas (Menu, Shift+F10, setas, Enter).
- **Menu da Fila (`QueueTrackMenu`), na ordem do mockup:**

  | Id (sufixo de `controlId`) | Texto | Ícone | Atalho | Visível | Habilitado |
  |---|---|---|---|---|---|
  | `-menu-play-now` | Tocar agora | `play` | Enter | sempre | alvo válido e (disponível ou relocalizado com `retryEnabled`) |
  | `-menu-add-lyrics-variant` | Versões da letra… | `lyrics` | — | `lyricsShown` | alvo válido, disponível e `lyricsEnabled` |
  | `-menu-retry` | Tentar tocar novamente | `retry` | — | indisponível, ou é a que está sendo tentada | alvo válido e `retryEnabled` |
  | `-menu-locate` | Localizar arquivo… | `folder-open` | — | indisponível e `presenter.fileLocationAvailable` | alvo válido e `locateEnabled` |
  | separador | | | | | |
  | `-menu-move-up` | Mover para cima | `arrow-up` | Alt+↑ | sempre | `editEnabled` e `row > 0` |
  | `-menu-move-down` | Mover para baixo | `arrow-down` | Alt+↓ | sempre | `editEnabled` e `row < count - 1` |
  | separador | | | | | |
  | `-menu-remove` | Remover da fila | `minus`, `danger` | Delete | sempre | `editEnabled` |

  - Oculto é `visible: false`, `enabled: false` e altura 0, como no `LibraryTrackMenu`.
  - `retryEnabled` e `locateEnabled` são calculados no menu, a partir do `presenter`, com as condições de hoje de `QueuePanel.selectedRetryAvailable` e `selectedLocationAvailable`. Esses dois `readonly` do `QueuePanel` ficam só para o menu do fixture.
  - Todo `onTriggered` confere o próprio `enabled` antes de emitir: um gatilho atrasado de um item desabilitado não faz nada (`test_removedMenuTargetClosesAndMakesStaleActionsInert` chama `triggered()` direto).
  - O atalho “Delete” repete o texto da dica da barra (`QueueText.shortcutRemove`), não o “Del” do mockup: um nome só para a tecla.
- **Textos da Fila:** o anexo prevalece sobre os rótulos da tabela do spec, porque o spec manda os textos definitivos seguirem a seção “Textos”. “Gerenciar letras” vira “Versões da letra…” (o nome do diálogo que abre) e “Tentar reproduzir novamente” vira “Tentar tocar novamente” (igual ao erro). O guia de uso (`docs/user-guide.md:19`, `:49-51`, `:170`, `:172`) e `docs/lyrics-variants.md` (`:13`, `:25`, `:33`) mudam no mesmo commit. `docs/development-plan.md` e `docs/architecture/architecture.md` são registros históricos dos marcos e não mudam.
- **Ocorrência relocalizada (pendência do plano 4):** depois de “Localizar arquivo…” numa linha que não toca, a ocorrência fica indisponível com `errorCode` `source_relocated` até alguém tocá-la. Ela passa a contar como tocável: o gesto principal (clique duplo e Enter na gaveta, clique e Enter na Início) e “Tocar agora” chamam `presenter.retryQueueOccurrence`, que abre o arquivo novo, o torna o atual, toca e o confirma disponível. As outras indisponíveis continuam sem tocar pelo gesto; o menu oferece “Tentar tocar novamente” e “Localizar arquivo…”. Na Início, o cartão relocalizado mostra o subtítulo “Arquivo localizado” e a descrição `sourceRelocated`.
- **Cartões indisponíveis na Início ficam alcançáveis:** com o menu em todo lugar, “Localizar arquivo…” e “Tentar tocar novamente” precisam ser alcançáveis pelo teclado. Os cartões das duas estantes ficam habilitados e no Tab sempre que `openingEnabled`, inclusive os indisponíveis (antes eram pulados); o clique e o Enter num indisponível não fazem nada (exceto o relocalizado), e a descrição acessível dá o motivo, como na linha indisponível da Biblioteca. Isso revê a regra do plano 5 (“o indisponível está desabilitado”).
- **Ações sobre o cartão (`AuroraTrackCard`):**
  - `actionsShown` passa a ser verdadeiro também com o foco no cartão (`cardHover.hovered || highlighted || activeFocus`); a Início deixa de forçar `false`;
  - `enqueueShown: bool` (padrão `true`): a estante da fila usa `false`, porque a faixa já está na fila. Fica ▶ e ⋯;
  - ⋯ aparece também no indisponível, para o mouse chegar a “Localizar arquivo…”. O + continua oculto e o ▶ desabilitado no indisponível. Isso revê a decisão 9 do plano 5;
  - `signal contextMenuRequested(Item opener)`: botão direito no cartão, e a tecla Menu ou Shift+F10 com o foco no cartão. Na grade da Biblioteca, que guarda o foco na vista, o botão direito do cartão passa a abrir o menu (hoje não abre).
- **“Nova playlist…”:**
  - no submenu “Adicionar à playlist ›”, sempre por último: depois das playlists, com separador, ou logo abaixo de “Nenhuma playlist ainda”, como o anexo pede;
  - habilitado só com `playlists !== null && playlists.ready && playlists.interactionAllowed && !playlists.busy`;
  - abre `PlaylistNameDialog` (`AuroraDialog` com `header: null`, título “Nova playlist”, campo “Nome da playlist”, a frase “<título> entra na playlist nova.”, “Cancelar” e “Criar playlist” principal). “Criar playlist” fica desabilitado enquanto o nome sem espaços nas pontas está vazio; Enter no campo confirma;
  - confirma com `library.addToNewPlaylist(recordId, nome)`. O binding cria e acrescenta numa só gravação (`createPlaylistWith`), porque duas chamadas seguidas falhariam: a segunda encontra o binding ocupado com a primeira gravação. A seleção da página Playlists não muda, como em “Adicionar à playlist”;
  - o resultado usa os textos de hoje: `addedToPlaylist` (com `fillTwo`) em Sucesso, ou `addToPlaylistFailed` em Erro.
- **Ações da Biblioteca compartilhadas (`LibraryTrackActions`):** um `Item` de tamanho zero que contém `LibraryTrackMenu`, `AuroraConfirmDialog` de remover e `PlaylistNameDialog`, e faz as chamadas ao binding que hoje estão na `LibraryPanel` (`playNow`, `enqueue`, `addToPlaylist`, `addToNewPlaylist`, `locate`, `remove`). Com `controlId: "library"`, os ids de hoje ficam iguais (`library-track-menu`, `library-menu-*`, `library-playlist-choice-<id>`, `library-playlist-none`, `library-remove-confirmation`). Com `controlId: "home-library"`, a Início ganha `home-library-track-menu`, `home-library-menu-*` e assim por diante. A página continua dona da linha de confirmação, de “Ver fila” e do foco depois de remover; a peça só avisa (`noticeRequested`, `locateStarted`, `removeSettled`).
- **Retorno das ações na Início:** a estante da biblioteca ganha `home-library-feedback` (`AuroraFeedback`), logo abaixo do cabeçalho da estante, com os mesmos textos e tons da Biblioteca e sem “Ver fila” (a estante da fila está na mesma página). Ele some quando a Início deixa de ser a página atual. Tocar agora bem-sucedido não mostra mensagem, como na Biblioteca; a falha mostra `playNowFailed`. O mockup não mostra essa linha; é a peça 14 do spec (“linha de confirmação curta”), para nenhuma ação da Início falhar em silêncio.
- **Ações da Fila na Início:** a estante não reusa as funções da gaveta, que dependem da lista dela. A `HomePage` liga os sinais do `QueueTrackMenu` direto ao presenter: tocar (`playQueueOccurrence`, ou `retryQueueOccurrence` no relocalizado), `retryQueueOccurrence`, `locateQueueOccurrence`, `moveQueueOccurrence(id, index ± 1)` com o anúncio `movedAnnouncement` da gaveta, e `removeQueueOccurrence`. “Versões da letra…” emite `queueLyricsRequested(occurrenceId, title)`, que o `Main` liga a `lyricsPanel.openQueuedVariant`. O alvo é o próprio cartão: `targetValid` é `targetCard !== null && targetCard.occurrenceId === occurrenceId`, e a linha vem do `index` vivo do cartão; se o cartão some, o menu fecha.
- **Foco depois das ações na Início:**
  - mover: o cartão movido continua com o foco (o `ListView` move o mesmo delegado);
  - remover da fila: o foco vai ao cartão que ocupou o lugar, ao anterior se era o último, ou a `open-audio` se a estante sumiu (`HomeShelf.focusLost`, que já existe);
  - remover da biblioteca: o mesmo, quando `removeSettled(true)` chega depois de a gravação confirmar; com `removeSettled(false)`, o foco volta ao cartão.
- **Atalhos com menu aberto:** `Main.windowContextFree` passa a exigir `!homeBlockingUiOpen`, em que `homeBlockingUiOpen` lê `HomePage.blockingUiOpen` (menus, submenu e diálogos das duas estantes). `queuePanel.contextMenuOpen` passa a ler o menu ativo do modo.
- **`nextQueueTitle` (pendência do plano 4):** o presenter guarda o último valor publicado (`next_queue_title_`) e o recalcula em `stateChanged`, `preferencesChanged` e nos sinais do modelo da fila (`dataChanged`, `rowsInserted`, `rowsRemoved`, `rowsMoved`, `modelReset`). Só emite `nextQueueTitleChanged` quando o valor muda. Hoje o título da próxima linha só muda pelo presenter seguido de `stateChanged`; o teste fixa o contrato para a próxima mudança que vier só pelo modelo.

### Textos novos e trocados

Exatos. Nenhum plural novo.

| Catálogo | Chave | Texto |
|---|---|---|
| `QueueText` | `manageLyrics` (troca) | `Versões da letra…` |
| `QueueText` | `retry` (troca) | `Tentar tocar novamente` |
| `QueueText` | `retryDescription` (troca) | `Abre o mesmo arquivo novamente, sem mudar a fila.` |
| `QueueText` | `retrying` (troca) | `Tentando tocar novamente…` |
| `QueueText` | `locateDescription` (troca) | `Indica onde o arquivo está agora, sem parar o que está tocando.` |
| `QueueText` | `sourceRelocated` (troca) | `Arquivo localizado. Tente tocar a faixa para conferir.` |
| `QueueText` | `shortcutPlay` (novo) | `Enter` |
| `QueueText` | `relocatedShort` (novo) | `Arquivo localizado` |
| `QueueText` | `playNowDescription(available, relocated, errorCode)` (nova função) | `""` no disponível; `sourceRelocated` no relocalizado; `unavailableReason(errorCode)` no resto |
| `QueueText` | `cardSubtitle(available, relocated, artist, fallback)` (nova função) | o artista (ou `fallback`) no disponível; `relocatedShort` no relocalizado; `sourceUnavailable` no resto |
| `LibraryText` | `newPlaylistAction` (novo) | `Nova playlist…` |
| `LibraryText` | `newPlaylistAdvice` (novo) | `“%1” entra na playlist nova.` |
| `LibraryText` | `createPlaylistAction` (novo) | `Criar playlist` |

Os textos reusados sem mudança são estes:
- `QueueText.playNow`, `locate`, `moveUp`, `moveDown`, `removeFromQueue`, `shortcutMoveUp`, `shortcutMoveDown`, `shortcutRemove`, `movedAnnouncement`, `unavailableReason`, `sourceUnavailable`;
- `LibraryText.playNow`, `playNowName`, `playNowFailed`, `enqueue`, `enqueued`, `enqueueFailed`, `addedToPlaylist`, `addToPlaylistFailed`, `noPlaylists`, `cardDescription`;
- `PlaylistsText.create` (“Nova playlist”, título do diálogo) e `PlaylistsText.name` (“Nome da playlist”, rótulo do campo);
- `ControlsText.moreActionsFor` e `ControlsText.cancel`.

Confira cada troca contra o anexo antes do commit da tarefa 4; o anexo prevalece.

---

### Task 1: `nextQueueTitle` acompanha o modelo da fila

**Arquivos:**
- Modificar: `src/presentation/PlayerPresenter.hpp`/`.cpp` (conexões em `initializeLocalMode`, ~l.508)
- Testes: `tests/ui/qtest/PlayerPresenterTests.cpp`

**Interfaces:**
- Produz: o mesmo `Q_PROPERTY(QString nextQueueTitle … NOTIFY nextQueueTitleChanged)`, agora emitido só quando o valor muda. Privados: `QString next_queue_title_` e `void refreshNextQueueTitle()`.

- [ ] **Passo 1: testes que falham**, com `QSignalSpy` em `nextQueueTitleChanged` e as fontes `A.wav`, `B.wav`, `C.wav` (A atual), no molde de `nextQueueTitleNamesTheFollowingOccurrence`:
  - `nextQueueTitleNotifiesWhenTheFollowingRowChanges`:
    - `model->updateMetadata({2}, "Título da segunda", {}, {}, {})`, sem `stateChanged`, emite uma vez, e o valor é “Título da segunda”;
    - `model->updateMetadata({3}, "Outra", {}, {}, {})` não emite;
    - `model->markUnavailable({2}, "source_unavailable")` emite uma vez, e o valor é “Outra”;
    - `presenter.moveQueueOccurrence(ids[2], 1)` deixa “Outra” como próxima e não emite de novo; mover `ids[1]` de volta para 1 emite uma vez.
  - `nextQueueTitleStaysQuietWhenNothingItShowsChanged`: `setVolume`, `toggleRepeatQueue` e um `stateChanged` de posição não emitem; `toggleShuffleQueue` emite uma vez (o valor vira vazio).
- [ ] **Passo 2: ver falhar** (hoje cada `stateChanged` emite, e o modelo sozinho não emite).
- [ ] **Passo 3: implementar** conforme as “Decisões”. O primeiro valor é calculado no fim de `initializeLocalMode`; no fixture fica vazio.
- [ ] **Passo 4: ver passar** `rc_music.ui.presenter` inteiro (os três testes de `nextQueueTitle` de hoje continuam verdes) e `tst_aurora_composition::test_queueSubtitleNamesTheNextOnlyWhenKnown`.
- [ ] **Passo 5: commit** `fix: avisa o título da próxima faixa quando a fila muda`

### Task 2: criar playlist com a faixa a partir da biblioteca

**Arquivos:**
- Modificar: `src/presentation/PlaylistsBinding.hpp`/`.cpp`, `src/presentation/LibraryBinding.hpp`/`.cpp`, `src/app/main.cpp` (~l.910)
- Testes: `tests/qt/PlaylistsBindingTests.cpp`, `tests/qt/LibraryBindingTests.cpp`

**Interfaces:**
- Produz:
  - `[[nodiscard]] bool PlaylistsBinding::createPlaylistWith(const QString& name, Paths paths)`: chamada C++ confiável, não `Q_INVOKABLE`; uma só mutação (`create` + `append`) e uma só gravação, mantendo a seleção atual;
  - `using LibraryBinding::PlaylistCreator = std::function<bool(const QString&, Paths)>` e `void LibraryBinding::setPlaylistCreator(PlaylistCreator)`;
  - `Q_INVOKABLE bool LibraryBinding::addToNewPlaylist(const QString& record_id, const QString& name)`.

- [ ] **Passo 1: testes que falham.** Em `PlaylistsBindingTests.cpp`:
  - `aNewPlaylistWithFilesIsPublishedOnlyAfterSaved`: com “Primeira” (3) selecionada e `store->release = false`, `createPlaylistWith("Favoritas 日本 %2", {a})` devolve `true`, o binding fica `busy` e `playlists()` ainda tem 1; depois de liberar, há 2, a nova se chama “Favoritas 日本 %2”, tem só `a`, e `selectedPlaylistId()` continua “3”. A loja recebeu uma só gravação;
  - `createPlaylistWithRefusesBlankNamesEmptyPathsAndBusyBindings`: nome `"   "`, `paths` vazio e binding ocupado devolvem `false`, sem gravação nova.

  Em `LibraryBindingTests.cpp`:
  - `addingToANewPlaylistSendsTheNameAndTheRecordsFile`: com o criador capturando, `addToNewPlaylist(id, "Nova 日本")` devolve `true` e o criador recebe `("Nova 日本", {track(1)})`; id desconhecido, nome vazio, binding sem criador e criador que lança devolvem `false`; a contagem da biblioteca não muda.
- [ ] **Passo 2: ver falhar** (as funções não existem).
- [ ] **Passo 3: implementar.** `createPlaylistWith` usa `impl_->mutate` com `candidate.create(nameText(name))` e `candidate.append(*created, paths)` e `next_selection = impl_->selected`. `addToNewPlaylist` segue as guardas de `addToPlaylist`, mais nome não vazio depois de `trimmed()`. No `main.cpp`, `setPlaylistCreator` chama `playlists_binding->createPlaylistWith`, ao lado de `setPlaylistAppender`. Essa ligação só é coberta pelos smokes de processo da tarefa 9; registre isso no relato.
- [ ] **Passo 4: ver passar** `rc_music.playlists.binding`, `rc_music.playlists.restart` e `rc_music.library.binding`.
- [ ] **Passo 5: commit** `feat: cria uma playlist com a faixa a partir da biblioteca`

### Task 3: peças — menu que abre e devolve o foco, cartão com menu e ícone `retry`

**Arquivos:**
- Criar: `assets/icons/retry.svg`
- Modificar: `src/ui/qml/AuroraMenu.qml`, `src/ui/qml/AuroraMenuItem.qml`, `src/ui/qml/AuroraTrackCard.qml`, `src/ui/qml/LibraryTrackMenu.qml` (sai `keyboardOpened`), `src/ui/qml/LibraryPanel.qml` (passa a abrir por `openFrom` e larga o `onClosed` de foco)
- Testes: `tests/ui/quick/tst_aurora_menus.qml`, `tst_aurora_tracks.qml`, `tst_shell_icons.qml`

**Interfaces:**
- Produz:
  - `AuroraMenu.openFrom(anchor: Item, focusTarget: Item, x: real, y: real, keyboard: bool)` e `AuroraMenu.focusTarget: Item`;
  - `AuroraMenuItem`: `Accessible.onPressAction` que aciona o item habilitado;
  - `AuroraTrackCard`: `enqueueShown: bool` (padrão `true`), `signal contextMenuRequested(Item opener)`; `actionsShown` inclui `activeFocus`; `shelf-card-more` visível também com `unavailableBadge`;
  - ícone `retry`.

- [ ] **Passo 1: testes que falham.** Em `tst_aurora_menus.qml` (peças soltas, com o `hostMenuWithOpener` de hoje):
  - `test_keyboardOpenFocusesTheFirstUsableItem`: com o 1º item desabilitado, o 2º oculto (altura 0) e o 3º habilitado, `openFrom(opener, opener, 0, opener.height, true)` deixa o foco no 3º; com `keyboard` falso, nenhum item tem foco;
  - `test_closingReturnsFocusToTheTarget`: aberto por um botão com `focusTarget` numa lista ao lado, Esc fecha e o foco fica na lista;
  - `test_closingDoesNotStealFocusFromWhatTheItemOpened`: um item cujo `onTriggered` abre um `AuroraDialog` com campo; depois do `closed` do menu, o campo continua com o foco;
  - `test_hiddenTargetGetsNoFocusBack`: com o `focusTarget` ocultado enquanto o menu está aberto, fechar não lhe dá foco e não gera aviso;
  - `test_screenReaderPressTriggersTheItem`: `Accessible.pressAction()` num item habilitado emite `triggered` e fecha o menu; num desabilitado, nada.
  - `test_escReturnsFocusToOpener` continua verde sem edição.

  Em `tst_aurora_tracks.qml`:
  - `test_cardMenuKeysAndRightClick`: com o foco no cartão, a tecla Menu, Shift+F10 e o botão direito emitem `contextMenuRequested(card)` uma vez cada;
  - `test_focusedCardShowsItsActions`: o foco no cartão mostra `shelf-card-play` e `shelf-card-more`; o selo “Tocando” some enquanto elas aparecem;
  - `test_cardWithoutEnqueue`: com `enqueueShown` falso e as ações à vista, `shelf-card-enqueue` fica oculto, ▶ e ⋯ não;
  - `test_unavailableCardKeepsMore` (substitui `test_unavailableCardHidesEnqueueAndMore`, com os mesmos asserts de ▶ e +): no indisponível, `shelf-card-more` fica visível e habilitado e emite `moreRequested`.

  Em `tst_shell_icons.qml`, acrescente `"retry"` ao `catalog`.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. A `LibraryPanel` troca `trackMenu.keyboardOpened = true` + `popup` por `openFrom(…, list ou grid, …, keyboard)`; o foco depois de remover continua com ela.
- [ ] **Passo 4: ver passar** `tst_aurora_menus`, `tst_aurora_tracks`, `tst_shell_icons`, `tst_library` (sem edição, prova da refatoração) e `tst_aurora_composition`.
- [ ] **Passo 5: commit** `feat: abre o menu pelo teclado e devolve o foco sem roubá-lo`

### Task 4: menu da Fila na gaveta

**Arquivos:**
- Criar: `src/ui/qml/QueueTrackMenu.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar: `src/ui/qml/QueuePanel.qml`, `src/ui/qml/QueueText.qml`, `docs/user-guide.md`, `docs/lyrics-variants.md`
- Testes: `tests/ui/quick/tst_local_queue_menu_context.qml`, `tst_queue_microcopy.qml`, `tst_file_location.qml`, `tst_lyrics_variants.qml`, `tst_color_contrast.qml`

**Interfaces:**
- Consome: `AuroraMenu.openFrom`, ação de pressionar do `AuroraMenuItem`, ícone `retry` (tarefa 3).
- Produz:
  - `QueueTrackMenu` (`AuroraMenu`): propriedades `presenter`, `controlId` (prefixo dos itens), `occurrenceId`, `title`, `row: int`, `count: int`, `available`, `errorCode`, `targetValid`, `lyricsShown`, `lyricsEnabled`, `editEnabled`; `readonly` `relocated`, `playEnabled`, `retryEnabled`, `locateEnabled`; sinais `playRequested()`, `lyricsRequested()`, `retryRequested()`, `locateRequested()`, `moveRequested(int offset)`, `removeRequested()`; os itens da tabela das “Decisões”;
  - `QueuePanel`: `readonly property Menu rowMenu` (o menu do modo, de `fixtureRowMenu` ou `auroraRowMenu`); `openRowMenu(row: Item, opener: Item, keyboard: bool)`; id `queue-row-more` (só Aurora).

- [ ] **Passo 1: testes que falham** em `tst_local_queue_menu_context.qml`:
  - `test_queueMenuMatchesTheMockup`: pela tecla Menu na linha 2 disponível, `queue-row-menu` é um `AuroraMenu` (fundo `surfaceRaisedColor`) e mostra, nessa ordem, “Tocar agora” (`play`, atalho “Enter”), “Versões da letra…” (`lyrics`), separador, “Mover para cima” (`arrow-up`, “Alt+↑”), “Mover para baixo” (`arrow-down`, “Alt+↓”), separador e “Remover da fila” (`minus`, “Delete”, em `errorColor`); `queue-menu-retry` e `queue-menu-locate` ficam ocultos e com altura 0; o foco está em `queue-menu-play-now`. Na linha indisponível, “Tentar tocar novamente” (`retry`) e “Localizar arquivo…” (`folder-open`) aparecem, `queue-menu-play-now` fica desabilitado com o motivo na descrição e o foco começa em `queue-menu-retry`;
  - `test_moreButtonOpensTheRowMenu`: com o mouse sobre a linha 2, `queue-row-more` aparece com o nome “Mais ações para C” e `activeFocusOnTab` falso; clicá-lo abre o menu da linha 2 (que vira a atual) sem item focado; Esc fecha só o menu, `queue-panel` continua aberto e o foco fica em `queue-list`. Na linha atual com a lista focada, `queue-row-more` também aparece;
  - `test_rightClickOpensTheMenuOnTheClickedRow`: botão direito na linha 3 abre o menu dela;
  - `test_queueMenuStaysInsideTheMinimumWindow`: a 720×520, o menu da última linha visível, aberto pela tecla Menu, cabe inteiro na janela;
  - `test_listKeysKeepWorkingBesideTheMenu`: com o menu fechado, Alt+↑, Alt+↓ e Delete na lista agem na linha atual, como hoje;
  - `test_queueMenuHighContrast`: em alto contraste, o menu tem contorno de 2 px em `textPrimaryColor`, sem sombra, e o item destrutivo continua depois do separador, com o ícone.

  Em `tst_lyrics_variants.qml`, `test_lyricsVersionsFromTheMenuKeepTheDialogFocus`: “Versões da letra…” abre o diálogo de versões da ocorrência, e depois do `closed` do menu o foco continua dentro do diálogo.

  Em `tst_color_contrast.qml`, `test_queueRowMoreContrast`: o ícone de `queue-row-more` com 3:1 sobre `hoverColor` e sobre `selectionColor`, nos dois temas.

  Troque, com a mesma força, os pinos dos textos do anexo:
  - `tst_queue_microcopy.qml` (~l.100, 101, 123, 189, 193): “Tentar tocar novamente” e “Tentando tocar novamente…”;
  - `tst_file_location.qml`: `includes("sem parar")` (~l.181) e “Arquivo localizado. Tente tocar a faixa para conferir.” (~l.219);
  - os testes que hoje andam no menu Basic com Down/Enter ou `pressAction` (`tst_local_queue_menu_context`, `tst_queue_microcopy`, `tst_file_location`, `tst_primary_keyboard::test_contextMenuAndConfirmationOwnTheirKeys`, `tst_lyrics_variants` ~l.472) continuam com os mesmos ids e asserts; só mudam se a ordem de foco do primeiro item exigir.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”.
  - O `Menu` Basic vai, sem mudança, para um `Loader` `fixtureRowMenu` com `active: !root.overlayMode`; o `QueueTrackMenu` (`objectName: "queue-row-menu"`, `controlId: "queue"`) vai para `auroraRowMenu` com `active: root.overlayMode`. Todo `rowMenu.` do arquivo passa a ler `root.rowMenu`.
  - No Aurora, `openRowMenu` usa `openFrom(row, queueList, …, keyboard)`; os sinais do menu chamam `playRow`, `addLyricVariantRequested`, `retrySelected`, `locateSelected`, `moveSelected` e `removeSelected`, que no Aurora conferem o item correspondente do menu.
  - `queue-row-more` é um `AuroraIconButton` (`more`, `focusPolicy: Qt.NoFocus`) num `Loader` ativo só com `overlayMode`, numa vaga fixa de 40 px à direita da duração, para o título não mudar de largura no hover.
  - Troque os textos do `QueueText` da tabela. No guia de uso, “Gerenciar letras” vira “Versões da letra…” e “Tentar reproduzir novamente” vira “Tentar tocar novamente”; o parágrafo do menu da Fila (`:51`) passa a citar o ⋯ e os itens. Faça o mesmo em `docs/lyrics-variants.md`.
- [ ] **Passo 4: ver passar** `tst_local_queue_menu_context`, `tst_queue_microcopy`, `tst_file_location`, `tst_lyrics_variants`, `tst_primary_keyboard`, `tst_local_queue_crud`, `tst_error_microcopy`, `tst_color_contrast`, `tst_accessible_interface_tree` e, sem edição, `tst_empty_shell` e `tst_keyboard_full_journey`.
- [ ] **Passo 5: commit** `feat: dá à Fila o menu da faixa do Aurora`

### Task 5: a ocorrência relocalizada toca pela gaveta

**Arquivos:**
- Modificar: `src/ui/qml/QueuePanel.qml` (`playRow`, itens do menu), `src/ui/qml/QueueText.qml` (`playNowDescription`), `docs/user-guide.md` (`:170`)
- Testes: `tests/ui/quick/tst_file_location.qml`

**Interfaces:**
- Consome: `QueueTrackMenu.relocated` e `playEnabled` (tarefa 4).
- Produz: `QueueText.playNowDescription(available, relocated, errorCode)`.

- [ ] **Passo 1: testes que falham** em `tst_file_location.qml`, partindo do fim de `test_nonCurrentLocationPreservesPlaybackAndQueueSelection` (linha relocalizada, outra faixa tocando):
  - `test_relocatedOccurrencePlaysFromTheQueue` (dados `enter`, `double-click`, `menu`): `queue-menu-play-now` está habilitado com a descrição “Arquivo localizado. Tente tocar a faixa para conferir.”; o gesto do caso faz `retryingOccurrenceId` e `currentOccurrenceId` virarem a linha, `localLoadCount` sobe 1 e `localLoadedPath` é o caminho relocalizado; com `publishLocalReady`, a linha fica disponível;
  - `test_missingOccurrenceStillDoesNotPlay`: numa linha indisponível que não foi relocalizada, Enter e clique duplo não carregam nada, e `queue-menu-play-now` continua desabilitado com o motivo.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar.** `playRow` aceita a linha relocalizada e chama `presenter.retryQueueOccurrence`; o item “Tocar agora” do Aurora segue `playEnabled`. No guia de uso, acrescente ao parágrafo de `:170` que, depois de localizar, tocar a faixa (clique duplo, Enter ou **Tocar agora**) confere o arquivo novo.
- [ ] **Passo 4: ver passar** `tst_file_location`, `tst_queue_microcopy` e `tst_local_queue_menu_context`.
- [ ] **Passo 5: commit** `feat: toca a ocorrência relocalizada a partir da Fila`

### Task 6: estante “Na sua fila” com ações e menu

**Arquivos:**
- Modificar: `src/ui/qml/HomePage.qml`, `src/ui/qml/HomeShelf.qml` (só se `focusCard` precisar ser chamado de fora), `src/ui/qml/Main.qml` (instância ~l.789, `windowContextFree` ~l.103), `src/ui/qml/QueueText.qml` (`cardSubtitle`)
- Testes: `tests/ui/quick/tst_aurora_composition.qml`, `tst_aurora_navigation.qml`

**Interfaces:**
- Consome: `QueueTrackMenu` (tarefa 4); `AuroraTrackCard.enqueueShown`, `contextMenuRequested` (tarefa 3).
- Produz:
  - `HomePage`: propriedades `lyricVariantActionSupported`, `lyricVariantActionAvailable`, `readonly blockingUiOpen`; sinal `queueLyricsRequested(string occurrenceId, string title)`; id `home-queue-row-menu` (`QueueTrackMenu` com `controlId: "home-queue"`, itens `home-queue-menu-*`);
  - `Main.homeBlockingUiOpen`.

- [ ] **Passo 1: testes que falham** em `tst_aurora_composition.qml`:
  - `test_queueCardsShowPlayAndMore` (substitui a metade da fila de `test_hoveringAHomeCardShowsNoActions`): com o mouse ou o foco no cartão, `shelf-card-play` e `shelf-card-more` aparecem e `shelf-card-enqueue` não; ▶ toca a ocorrência (`currentOccurrenceId`); ⋯ e o botão direito abrem `home-queue-row-menu` com os itens e textos do menu da gaveta;
  - `test_queueCardMenuFromTheKeyboard`: com o foco no 2º cartão, a tecla Menu abre o menu com o foco em `home-queue-menu-play-now`; Esc fecha e o foco volta ao cartão; Shift+F10 faz o mesmo;
  - `test_homeMenusOwnTheirKeys`: com o menu aberto, Espaço, M, F1, F2, Shift+→ e Ctrl+L não mudam reprodução, mudo, modos, faixa nem a gaveta; Esc não sai da Início;
  - `test_queueCardMenuActions` (dados `play-now`, `move-up`, `move-down`, `remove`, `lyrics`): Tocar agora torna a faixa a atual; mover muda a ordem do modelo, o foco fica no cartão movido, `shelf-subtitle` nomeia a nova próxima e o leitor de tela recebe `movedAnnouncement`; remover tira o cartão e o foco vai ao que ocupou o lugar; “Versões da letra…” abre o diálogo de versões da ocorrência;
  - `test_homeQueueMenuClosesWhenItsTrackLeaves`: com o menu do 3º cartão aberto, `presenter.removeQueueOccurrence` dele fecha o menu, e `home-queue-menu-remove.triggered()` depois disso não remove nada;
  - `test_removingTheLastQueueCardMovesTheFocusToOpenAudio`: com um só cartão, remover pelo menu esconde a estante e o foco vai a `open-audio`;
  - `test_unavailableQueueCardSaysWhyAndOffersItsMenu` (substitui `test_unavailableQueueCardSaysSoAndIsSkipped`, com os mesmos asserts de subtítulo, cor e capa): o cartão indisponível está habilitado e no Tab, Enter e clique não carregam nada, a descrição é o motivo, e a tecla Menu mostra `home-queue-menu-retry` e `home-queue-menu-locate`, que tentam e localizam essa ocorrência;
  - `test_relocatedQueueCardPlaysFromHome`: depois de localizar uma ocorrência que não toca, o cartão mostra “Arquivo localizado”, a descrição é `sourceRelocated`, e o clique a toca por `retryQueueOccurrence`;
  - `test_homeQueueMenuStaysInsideTheMinimumWindow`: a 720×520, o menu do último cartão visível cabe na janela;
  - ajuste, com a mesma força, `test_allUnavailableQueueShelfDoesNotTrapFocus`: o Tab de `home-see-queue` passa pelos dois cartões e chega a `home-see-library`; o Backtab faz o caminho de volta.

  Em `tst_aurora_navigation.qml`, `test_homeTabOrder`: depois de `home-see-queue` vêm todos os cartões da fila, um por Tab, inclusive os indisponíveis.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”.
  - O cartão da fila usa `enqueueShown: false`, `enabled: root.openingEnabled`, `playEnabled` com disponível ou relocalizado, `subtitle: queueText.cardSubtitle(…)` e a descrição de `playNowDescription`; o `actionsShown: false` sai.
  - `onActivated` e `onPlayRequested` chamam `playQueueCard(occurrenceId, available, relocated)`; `onMoreRequested` e `onContextMenuRequested` abrem o menu com `openFrom(opener, card, …)`.
  - No `Main`, passe `lyricVariantActionSupported/Available` como na `QueuePanel`, ligue `queueLyricsRequested` a `lyricsPanel.openQueuedVariant` e some `!homeBlockingUiOpen` ao `windowContextFree`.
- [ ] **Passo 4: ver passar** `tst_aurora_composition`, `tst_aurora_navigation`, `tst_lyrics_variants`, `tst_listening_room` e, sem edição, `tst_empty_shell` e `tst_keyboard_full_journey`.
- [ ] **Passo 5: commit** `feat: leva o menu da Fila à estante da Início`

### Task 7: ações da Biblioteca compartilhadas, “Nova playlist…” e clique direito na grade

**Arquivos:**
- Criar: `src/ui/qml/LibraryTrackActions.qml`, `src/ui/qml/PlaylistNameDialog.qml` (e acrescentar os dois em `cmake/RcMusicUi.cmake`)
- Modificar: `src/ui/qml/LibraryTrackMenu.qml` (prefixo `controlId`, “Nova playlist…”), `src/ui/qml/LibraryPanel.qml`, `src/ui/qml/LibraryText.qml`
- Testes: `tests/ui/quick/tst_library.qml`, `tst_aurora_dialogs.qml`

**Interfaces:**
- Consome: `LibraryBinding.addToNewPlaylist` (tarefa 2); `AuroraMenu.openFrom`, `AuroraTrackCard.contextMenuRequested` (tarefa 3).
- Produz:
  - `PlaylistNameDialog` (`AuroraDialog`): propriedades `heading`, `label`, `advice`, `confirmText`, `name: string`; sinal `nameAccepted(string name)`; ids `<controlId>-name`, `<controlId>-confirm`, `<controlId>-cancel`;
  - `LibraryTrackMenu`: `controlId` (prefixo: `<controlId>-track-menu`, `<controlId>-menu-play|enqueue|playlists|locate|remove`, `<controlId>-playlist-choice-<id>`, `<controlId>-playlist-none`, `<controlId>-playlist-new`), `playlistsEditable: bool`, sinal `newPlaylistRequested()`;
  - `LibraryTrackActions` (`Item` de tamanho zero): propriedades `contract`, `controlId`, `library`, `playlists`, `openingEnabled`, `readonly open`; funções `openMenu(anchor: Item, focusTarget: Item, x: real, y: real, keyboard: bool, recordId: string, title: string, available: bool)`, `playNow(recordId: string, available: bool)`, `enqueue(recordId: string, title: string)`; sinais `noticeRequested(string text, bool problem, bool offerQueue)`, `locateStarted(bool started)`, `removeSettled(bool landed)`; ids `<controlId>-remove-confirmation` e `<controlId>-new-playlist`.

- [ ] **Passo 1: testes que falham.** Em `tst_aurora_dialogs.qml`, `test_playlistNameDialog`: abre com o foco no campo; “Criar playlist” desabilitado com o campo vazio ou só com espaços; Enter com nome válido emite `nameAccepted` com o texto e fecha; Esc fecha sem emitir e o foco volta a quem abriu; o diálogo não desenha cabeçalho Basic (`header` nulo).

  Em `tst_library.qml` (o `catalog` falso ganha `addToNewPlaylist(id, name)`, que registra `id:name` em `newPlaylists` e devolve `newPlaylistResult`; o `playlists` falso ganha `interactionAllowed` e `busy`):
  - `test_newPlaylistFromTheMenu`: no submenu da linha `3`, `library-playlist-new` (“Nova playlist…”, ícone `plus`) vem depois de um separador; sem playlists, vem logo abaixo de `library-playlist-none`. Acioná-lo abre `library-new-playlist` com o título “Nova playlist”, o campo “Nome da playlist”, a frase ““Faixa 3” entra na playlist nova.” e “Criar playlist”. Digitar “Favoritas 日本 %2” e Enter registra `3:Favoritas 日本 %2`, e `library-feedback` mostra, em Sucesso, “Faixa 3” e “Favoritas 日本 %2” preenchidos numa passada. Com `newPlaylistResult` falso, mostra “Não foi possível adicionar à playlist agora. Confira a página Playlists e tente novamente.” em Erro. Esc no diálogo devolve o foco a `library-list`, com a linha `3` atual. Com `playlists` nulo, não pronto, ocupado ou sem `interactionAllowed`, o item fica desabilitado;
  - `test_rightClickOnACardOpensItsMenu`: em Capas, botão direito em `library-card-5` abre `library-track-menu` para o `5`, que vira o cartão atual; Esc devolve o foco a `library-grid`;
  - `test_unavailableCardOffersMoreActions`: em Capas, com o mouse sobre o cartão indisponível, `shelf-card-more` aparece, e clicá-lo abre o menu com `library-menu-locate` visível.

  Todos os testes de hoje da `tst_library` continuam com os mesmos ids e asserts: a extração para `LibraryTrackActions` é uma refatoração.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”.
  - Faça primeiro a extração (`LibraryPanel` → `LibraryTrackActions`, com `controlId: "library"`) com a `tst_library` verde antes e depois, num commit próprio (`refactor: junta as ações da faixa da Biblioteca numa peça`).
  - Depois, o item, o diálogo e o clique direito da grade, com os textos novos de `LibraryText`.
- [ ] **Passo 4: ver passar** `tst_library`, `tst_aurora_dialogs`, `tst_aurora_menus`, `tst_aurora_navigation` e `tst_lyrics`.
- [ ] **Passo 5: commit** `feat: cria uma playlist pelo menu da faixa da Biblioteca`

### Task 8: estante “Da sua biblioteca” com ações e menu

**Arquivos:**
- Modificar: `src/ui/qml/HomePage.qml`, `src/ui/qml/Main.qml` (passar `playlists`), `docs/user-guide.md` (seção “Abrir música e organizar a fila”)
- Testes: `tests/ui/quick/tst_aurora_composition.qml`, `tst_aurora_navigation.qml`; a biblioteca falsa de `tst_aurora_composition` ganha `enqueue`, `addToPlaylist`, `addToNewPlaylist`, `remove`, `locate` e `canLocate`

**Interfaces:**
- Consome: `LibraryTrackActions` (tarefa 7); `HomePage.blockingUiOpen` (tarefa 6).
- Produz: `HomePage.playlists: var`; ids `home-library-track-menu`, `home-library-menu-*`, `home-library-playlist-*`, `home-library-remove-confirmation`, `home-library-new-playlist` e `home-library-feedback`.

- [ ] **Passo 1: testes que falham** em `tst_aurora_composition.qml`:
  - `test_libraryCardsShowTheirActions` (substitui a metade da biblioteca de `test_hoveringAHomeCardShowsNoActions`): com o mouse ou o foco, ▶, + e ⋯ aparecem; ▶ registra em `played`; + registra em `enqueued` e `home-library-feedback` mostra ““Faixa 1” foi para o fim da fila.” em Sucesso, sem “Ver fila”;
  - `test_libraryCardMenuOnHome`: a tecla Menu no cartão focado abre `home-library-track-menu` com o foco em `home-library-menu-play` e os itens da Biblioteca na mesma ordem; escolher `home-library-playlist-choice-7` registra `199:7` e o aviso; “Nova playlist…” abre `home-library-new-playlist`; Esc devolve o foco ao cartão; com o menu aberto, Espaço e M não agem;
  - `test_removingALibraryCardFromHome`: “Remover da biblioteca…” abre `home-library-remove-confirmation`; confirmar e a biblioteca falsa tirar o registro de `fakeRecent` deixam o foco no cartão que ocupou o lugar; com um só cartão, a estante some e o foco vai a `open-audio`; uma remoção recusada devolve o foco ao cartão;
  - `test_unavailableLibraryCardIsReachable` (troca o “o indisponível está desabilitado” de `test_libraryShelfCardsPlayNow`, mantendo o resto): o cartão indisponível está habilitado e no Tab, clique e Enter não registram nada, e com `canLocate` o menu mostra `home-library-menu-locate`, que chama `locate`;
  - `test_homeFeedbackLeavesWithTheHome`: depois de um aviso, abrir a Biblioteca e voltar deixa `home-library-feedback` oculto;
  - `test_libraryShelfCardsAreDisabledWithoutOpening` continua, e acrescenta que botão direito e tecla Menu não abrem menu.

  Em `tst_aurora_navigation.qml`, `test_homeTabOrder`: depois de `home-see-library`, todos os cartões da biblioteca, inclusive os indisponíveis.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. O cartão da biblioteca na Início usa `enabled: root.openingEnabled`, `playEnabled: root.openingEnabled` e as ações da `LibraryTrackActions` com `controlId: "home-library"`; o `actionsShown: false` sai. No guia de uso, acrescente uma frase: nas estantes da Início, ▶, ⋯, o botão direito, a tecla Menu e Shift+F10 oferecem as mesmas ações da Fila e da Biblioteca, e “Adicionar à playlist” tem “Nova playlist…”.
- [ ] **Passo 4: ver passar** `tst_aurora_composition`, `tst_aurora_navigation`, `tst_library`, `tst_lyrics`, `tst_listening_room` e, sem edição, `tst_empty_shell` e `tst_keyboard_full_journey`.
- [ ] **Passo 5: commit** `feat: leva o menu da Biblioteca à estante da Início`

### Task 9: capturas, documentação e validação da fatia

**Arquivos:**
- Modificar: `tests/ui/quick/tst_aurora_composition.qml` (capturas), `docs/ui-tests.md`
- Capturas em `out/product/ui-redesign-captures/menus` (não versionadas)

- [ ] **Passo 1: capturas.** Acrescente `test_menuCaptures`, a 1440×900 e 720×520, nos temas claro e escuro, com `RC_MUSIC_UI_ARTIFACT_DIR` e o `artifactPath` do driver. As cenas são:
  - `queue-menu`: a gaveta com o menu de uma linha indisponível aberto (Tentar tocar novamente e Localizar à vista) e o ⋯ da linha atual;
  - `home-queue-menu`: a Início com o menu de um cartão da fila aberto;
  - `home-library-menu`: a Início com ▶, + e ⋯ num cartão da biblioteca e o menu aberto com o submenu de playlists e “Nova playlist…”;
  - `new-playlist`: o diálogo “Nova playlist” com um nome digitado.

  Os nomes ficam `aurora-menus-<cena>-<largura>-<light|dark>.png`. Abra as 16 imagens e confira:
  - que batem com `menus.mjs` (itens, ícones, atalhos, separadores e o item destrutivo em Erro) e com `home.mjs`;
  - que nenhum menu sai da janela nem cobre o próprio cartão de onde saiu de um jeito que esconda o título;
  - que não há texto cortado nem sobreposto.
- [ ] **Passo 2: `docs/ui-tests.md`.** Acrescente a seção “Menu da faixa (fatia 6)”, no formato da “Biblioteca (fatia 5)”, com:
  - os ids novos e os que mudaram (`queue-row-more`; `queue-row-menu` como `QueueTrackMenu` no Aurora e Basic no fixture; `home-queue-row-menu` e `home-queue-menu-*`; `home-library-track-menu`, `home-library-menu-*`, `home-library-playlist-*`, `home-library-remove-confirmation`, `home-library-new-playlist`, `home-library-feedback`; `library-playlist-new` e `library-new-playlist`; os arquivos novos `QueueTrackMenu.qml`, `LibraryTrackActions.qml` e `PlaylistNameDialog.qml`);
  - o contrato de `AuroraMenu.openFrom` (foco no primeiro item pelo teclado, devolução no `closed` sem roubar foco);
  - a tabela de itens do menu da Fila e a regra da ocorrência relocalizada;
  - a ordem de Tab nova da Início (cartões indisponíveis incluídos) e o retorno `home-library-feedback`;
  - o `nextQueueTitle` que só avisa quando muda;
  - a pasta das capturas.

  Atualize também o parágrafo “Início” da seção “Biblioteca (fatia 5)”, que hoje diz que os cartões da Início não mostram ▶, + nem ⋯ e que pulam os indisponíveis.
- [ ] **Passo 3: validação da fatia:**
  - a suíte Quick inteira, `rc_music.ui.quick` (0 failed, 0 XFAIL);
  - `rc_music.ui.contract`, `rc_music.ui.build-boundary`, `rc_music.ui.presenter`, `rc_music.library.binding`, `rc_music.library.list-model`, `rc_music.playlists.binding` e `rc_music.playlists.restart`;
  - os smokes de processo `rc_music.process.combined-startup`, `rc_music.process.error-recovery` e `rc_music.process.tray-lifecycle`;
  - `all_qmllint`, onde só vale o aviso antigo de `ListeningRoomPanel.qml:37`.

  Relate à parte o que passou, o que falhou e o que ficou pendente. Registre como risco residual que as ligações do `main.cpp` (`setPlaylistCreator`, além das do plano 5) só são cobertas pelos smokes, sem teste que toque som.
- [ ] **Passo 4: commit** `test: grava as capturas dos menus e documenta a fatia 6`
