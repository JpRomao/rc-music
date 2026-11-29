# Redesenho da interface, fatia 8: Playlists e Tocar agora — plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para executar este plano tarefa por tarefa. Os passos usam caixas (`- [ ]`) para acompanhamento.

**Objetivo:** dar à página Playlists do modo Aurora o desenho aprovado e entregar o comportamento “Tocar agora” da playlist e da faixa de playlist:
- cabeçalho editorial sem botão de fechar, com “Salvar fila como playlist…” (tonal) e “Nova playlist” (principal);
- lista de playlists à esquerda (250 px; 200 px na janela compacta), com mosaico 2×2, nome, “N faixas” e “na sala”;
- cartão da playlist aberta à direita, com mosaico, rótulo, nome com serifa, contagem e o interruptor “Visível para a sala”. Embaixo, os botões “Tocar agora” (principal), “Adicionar à fila”, “Adicionar arquivos…” e ⋯ (menu da playlist);
- faixas numeradas, com o arquivo ausente em Aviso e “Localizar”, e ↑, ↓ e ⋯ na linha sob o mouse ou atual;
- o menu da faixa de playlist da tabela do spec, com clique duplo e Enter tocando agora;
- a linha de recuperação vira um aviso em faixa, com a ação de recuperar e as outras no ⋯ do aviso;
- diálogos de nome, excluir e descartar sobre as peças;
- os textos revisados da área (anexo `PlaylistsText`, `PlaylistsBinding.cpp` e 4.2).

**Arquitetura:**
- **C++:**
  - `PlayerPresenter::playSourcesNow` já recebe uma lista de caminhos. Com vários, passa a tentar os inseridos em ordem até um abrir;
  - `PlaylistsBinding` ganha a porta `QueuePlayer` e três ações: `playPlaylistNow`, `playEntryNow` e `enqueueEntry`. Elas leem o catálogo confirmado e não mexem no aviso do binding;
  - `playlists` ganha `coverPaths`;
  - `LibraryBinding` ganha `recordForPath`, a consulta por caminho que já existe por dentro (`id_by_path`). Ela dá o título, o artista, a capa e a disponibilidade de cada faixa.
- **Peças:**
  - `AuroraNotice` ganha o ⋯;
  - `AuroraConfirmDialog` e `PlaylistNameDialog` ganham `errorText`, `confirmEnabled` e a opção de esperar a resposta antes de fechar;
  - entram três ícones novos;
  - são novos, só das Playlists: `PlaylistMosaic.qml`, `PlaylistEntryRow.qml`, `PlaylistMenu.qml` e `PlaylistTrackMenu.qml`.
- **Página:**
  - `PlaylistsPanel.qml` atende os dois modos. O conteúdo de hoje sai, sem mudança de desenho, para `PlaylistsLegacyContent.qml`, carregado só no fixture (`!embedded`);
  - o conteúdo Aurora é carregado só no modo Aurora, por um `Loader` exclusivo;
  - as faixas vêm de um `ListModel` da página, sincronizado por id de entrada.
- **Casca:** `Main.qml` passa `compact`, `roomGuest` e `library` à página. `blockingUiOpen` passa a cobrir menus e diálogos Aurora.

**Stack:** C++20, Qt 6.11.2 Quick/QML com estilo Basic, Qt Test e Qt Quick Test, CMake/Ninja.

**Spec:** [2026-11-22-ui-redesign-design.md](../specs/2026-11-22-ui-redesign-design.md). Seções usadas:
- decisões do construtor 7 (“Playlist ganha Tocar agora”) e 15 (“1ª, depois sorteio”);
- “Peças” 1 a 4, 9, 11, 12, 14 e 16;
- “Casca › Páginas” (sem botão de fechar, rolagem única), “Telas › Playlists” e “Janela mínima”;
- “Comportamento novo” 2 a 5, linha “Faixa de playlist” da tabela;
- “Acessibilidade”, “Testes e validação”, “Ordem das fatias” (fatia 8) e “Riscos › M0”.

O anexo de textos é o [2026-11-22-ui-redesign-copy.md](../specs/2026-11-22-ui-redesign-copy.md), seções `PlaylistsText.qml`, `PlaylistsBinding.cpp`, 3.2 (plural), 4.1 (⋯), 4.2 e o glossário (“playlist”, “alterações”, “cópia de segurança”, “versão mais nova do RC Music”).

Os mockups aprovados ficam em `out/product/ui-redesign-mockups-20261122/gerador/`:
- `playlists.mjs`: lista, cartão, linha de faixa, menu da playlist e diálogo de excluir;
- `menus.mjs`: “Faixa de uma playlist”;
- `kit.mjs`: mapa de ícones;
- `decisoes.md`, itens 9, 10 e 14.

O formato e as convenções vêm dos planos [5](2026-11-28-ui-redesign-biblioteca.md), [6](2026-11-28-ui-redesign-menus.md) e [7](2026-11-28-ui-redesign-buscar.md).

## Restrições globais

As mesmas do [plano 6](2026-11-28-ui-redesign-menus.md) (“Restrições globais”), que repetem as dos planos 2 a 5, com estes ajustes:

- **Fixture M0 intacto:**
  - ao contrário da Buscar, o `PlaylistsPanel` atende os dois modos. Em `Main.qml` ele é `embedded: window.inlinePages`, e no fixture abre como o diálogo `legacy-page-dialog` do `PageSurface`;
  - o desenho de hoje fica, sem mudança visual, em `PlaylistsLegacyContent.qml`, que só é carregado com `!embedded`. O conteúdo Aurora só é carregado com `embedded`;
  - os ids que os dois conteúdos repetem (`playlist-create`, `playlists-list`, `playlist-entries`, `playlist-room-visibility`, `playlist-enqueue`, `playlist-add-files`, `playlists-status`, `playlist-name-dialog`, `playlist-delete-dialog` e outros) nunca coexistem;
  - o ramo do fixture continua com o botão de fechar, os glifos “↑”/“↓” e os três `Dialog` Basic. Os textos que o anexo troca valem nos dois ramos: nenhum teste congelado toca as playlists (`git grep -c playlist` dá 0 em todos eles);
  - passam **sem edição**: `tst_empty_shell`, `tst_high_contrast`, `tst_lifecycle`, `tst_lifecycle_transitions`, `tst_keyboard_shortcuts`, `tst_keyboard_exit`, `tst_keyboard_full_journey`, `tst_aurora_shell`, `tst_lyrics_reader` e os casos com `testPlayerPresenter` de `tst_preferences` e `tst_accessibility_*`. Se um precisar mudar, pare: é sinal de que o ramo congelado foi tocado.
- **Texto visível** só em `*Text.qml`, com `qsTr`.
  - O scanner (`tests/ui/qtest/ShellUiContractTests.cpp`, ctest `rc_music.ui.contract`) recusa literais em qualquer outro lugar, inclusive em comentários; strings entre aspas em comentário também falham. Aceita literais só em `objectName`, `iconName`, `controlId`, `trailingIconName` e `leadingIconName`.
  - Nada de ternário com literais: escolhas de texto viram funções no catálogo.
  - `"transparent"` só direto em `color:` ou `border.color:`.
  - Duas lacunas no mesmo texto se preenchem numa passada só, com `NavigationText.fillTwo`, nunca `.arg(a).arg(b)`. Uma lacuna só usa `.arg()`.
- **Traduções:** o `.ts` é curado à mão e só guarda plurais. Esta fatia cria um plural: o `trackCount` das playlists. Acrescente à mão o contexto `PlaylistsText` a `src/ui/translations/music-player_pt_BR.ts`, depois de `LibraryText`:
  - fonte `%n faixa` e comentário `Quantidade de faixas da playlist`;
  - formas `%n faixa` e `%n faixas`, no molde de `NavigationText`.

  Nunca rode o alvo `m0_qt_shell_ui_lupdate` nem `develop.ps1 format -Apply`. Formate só os arquivos tocados, com `qmlformat` ou `clang-format`.
- **Fontes:** todo `Text` novo define família e tamanho com tokens do contrato.
- **Foco (fatos medidos no Qt 6.11.2):**
  - um popup é uma cerca de Tab;
  - o foco volta no `closed`, não no `aboutToHide`;
  - um `Dialog` Basic precisa de `header: null`;
  - `CloseOnEscape` engole os atalhos da janela;
  - listas virtualizadas com foco usam `cacheBuffer: 0`;
  - `KeyNavigation` é recíproco: use relés, nunca aponte de item oculto para item de fora.
- **Menus:**
  - abrem só por `AuroraMenu.openFrom`, ancorados na linha ou no botão que os abriu;
  - a flag de teclado vem do gatilho: a tecla Menu e Shift+F10 contam como teclado, e o botão direito não;
  - Shift+F10 exige `event.modifiers === Qt.ShiftModifier` exato (a pendência do plano 7 sobre os modificadores vale para os gatilhos novos);
  - um item que abre um diálogo do app (“Renomear…”, “Excluir playlist…”, “Descartar alterações…”) adia a abertura para o `closed` do menu;
  - “Localizar arquivo…” e “Adicionar arquivos…” abrem o seletor nativo pelo binding, também depois do `closed`.
- **Convidado de sala (`window.roomGuest`):** não muda a reprodução nem a fila.
  - O presenter já recusa as duas ações (`localSourcesBlocked`).
  - Na página, “Tocar agora” e “Adicionar à fila” (da playlist e da faixa) ficam desabilitados, com `QueueText.guestLocalQueueHeld` como descrição acessível.
  - Os menus continuam para o convidado, porque também editam a playlist, que é dele (ver “Decisões”).
- **Testes Quick:**
  - rodam com `QT_FATAL_WARNINGS=1`;
  - sem esperas de tempo novas: use `tryVerify`, `tryCompare` e `waitForPolish`. Antes de clicar num menu ou diálogo, espere `opened`, não `visible`;
  - nenhum teste toca som: a página usa o `playlistsBackend` falso de `tst_playlists.qml`, e o presenter usa o backend falso dos cenários.
  - para rodar uma só função, use o nome do `TestCase` do arquivo como prefixo (`PlaylistsPanel::test_x`, `ColorContrast::test_x`; confira o `name:` de cada arquivo).
- **TDD:** as mudanças de comportamento são “Tocar agora” e “Adicionar à fila” por faixa (C++ na tarefa 2, gesto na tarefa 7) e a regra de pular a primeira faixa que não abre (tarefa 2). Cada uma começa por um teste que falha. Troca de texto troca o pino com a mesma força e, onde o anexo diz “—”, cria o pino.
- **Arquivos QML novos** entram em `cmake/RcMusicUi.cmake`: `PlaylistsLegacyContent.qml`, `PlaylistMosaic.qml`, `PlaylistEntryRow.qml`, `PlaylistMenu.qml` e `PlaylistTrackMenu.qml`. Os ícones entram sozinhos pelo `file(GLOB … assets/icons/*.svg)`.
- **Ícones:** três novos, do Phosphor regular (`phosphor-icons/core`, commit `2b75f3ad12b420c9504ef05df8d2564a28f8500e`), no formato de `assets/icons/external.svg` (`viewBox="0 0 256 256"`, `fill="currentColor"`):
  - `pencil.svg` (`pencil-simple`);
  - `file-audio.svg` (`file-audio`);
  - `list-plus.svg` (`list-plus`).

  O aviso em `packaging/windows/notices/phosphor/` já cobre o conjunto. Os outros já existem: `play`, `plus`, `more`, `queue`, `playlist`, `people` (o `users-three` da sala), `arrow-up`, `arrow-down`, `folder-open`, `trash`, `minus`, `warning`.
- **Escopo:** nenhuma chamada de rede, nenhum serviço novo. O formato de `playlists.json` não muda.
- **Sem dependência nova e sem telemetria.**
- **Commits:**
  - pequenos e atômicos, em Conventional Commits no imperativo em português, terminando com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`;
  - a documentação muda no mesmo commit da mudança que a afeta;
  - mudança de `src/` nunca vai num commit `test:` (pendência do plano 6).
- **Capturas:** confira cada uma a olho, nos dois tamanhos e nos dois temas, antes de dar a tarefa por pronta.

### Comandos

Ambiente: `QT_QPA_PLATFORM=offscreen`, `QSG_RHI_BACKEND=software`, `QT_QUICK_CONTROLS_STYLE=Basic` e `QT_FATAL_WARNINGS=1`. O diretório de build é `$b='out/product/tests'` (relativo à worktree).

| Para | Comando | Passou quando |
|---|---|---|
| Compilar os testes | `cmake --build $b --target rc_music_ui_quick_tests rc_music_ui_contract_tests rc_music_ui_presenter_tests rc_music_playlists_binding_tests rc_music_playlists_restart_tests rc_music_library_binding_tests` | sem erro |
| Um arquivo Quick | `& "$b/tests/ui/rc_music_ui_quick_tests.exe" -input tests/ui/quick/<arquivo>.qml -import "$b/tests/ui/qml" -o -,txt` | `Totals: N passed, 0 failed` |
| Uma função Quick | o mesmo, com `PlaylistsPanel::test_<nome>` no fim | `Totals: 1 passed, 0 failed` |
| Presenter | `ctest --test-dir $b -R '^rc_music\.ui\.presenter$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Playlists e Biblioteca | `ctest --test-dir $b -R '^rc_music\.(playlists\.(binding\|restart)\|library\.binding)$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Contrato de UI | `ctest --test-dir $b -R '^rc_music\.ui\.contract$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Smokes de processo | `ctest --test-dir $b -R '^rc_music\.process\.(combined-startup\|error-recovery\|tray-lifecycle)$' --output-on-failure --no-tests=error` | `100% tests passed` |

A validação completa roda uma vez, na tarefa 8.

## Foco da revisão

1. **Tocar agora uma playlist com Aleatório ligado, ou com a primeira faixa ausente.**
   - Esperado com Aleatório: a playlist entra inteira logo depois da atual, a primeira toca, e a seguinte sai do sorteio de sempre, entre tudo o que vem depois na fila (decisão 15).
   - Hoje, se a primeira não abre, `playSourcesNow` devolve `false` com a playlist já inserida. Assim, “Tente novamente” duplicaria a playlist na fila. Esperado: toca a primeira que abrir, e só falha quando nenhuma abre.
   - Testes: tarefa 2, `playSourcesNowWithSeveralPathsAndShuffleStartsTheFirstThenDraws` e `playSourcesNowStartsTheFirstInsertedFileThatOpens`.
2. **A playlist muda durante a ação.** Um salvamento está em curso, a seleção muda, a entrada sai ou é reordenada com o menu da faixa aberto, ou a página fecha.
   - Esperado: tocar lê o catálogo confirmado, nunca o pendente;
   - o menu fecha quando o alvo some, e um gatilho atrasado não age em outra entrada.
   - Testes: tarefa 2, `playingReadsTheConfirmedCatalogWhileASaveRuns`; tarefa 6, `test_trackMenuClosesWhenItsEntryLeaves`.
3. **Duplicatas e reordenação.** O mesmo arquivo duas vezes na playlist. Mover, remover, localizar e tocar agem na ocorrência (id de entrada), nunca no caminho. Depois de “Mover para cima”, a mesma entrada continua atual e com foco, e os delegados não são recriados. Testes: tarefa 6, `test_duplicateEntriesUseStableIdentityForMoveAndRemove` (reforçado) e `test_movingAnEntryKeepsItCurrentAndFocused`.
4. **Convidado de sala.** “Tocar agora” e “Adicionar à fila” ficam desabilitados com o motivo, na página e nos menus. A chamada direta ao binding também não muda a fila, porque o presenter recusa. Testes: tarefa 2, `playEntryNowIsRefusedWhenThePlayerRefuses`; tarefa 7, `test_roomGuestCannotPlayOrEnqueue`.
5. **Janela de 720×520.**
   - A lista de 200 px e o cartão dividem a largura. Os quatro botões do cartão quebram linha em vez de sair da janela, e o nome longo é cortado com o nome inteiro para o leitor de tela.
   - O controle com foco fica inteiro à vista, inclusive o anel dos controles de borda (`ringBleed`).
   - Nada rola dentro de algo que rola.
   - Teste: tarefa 6, `test_minimumWindowKeepsEveryPlaylistActionReachable`.

## Decisões deste plano

- **Escopo:** a fatia 8 do spec, mais o que o [plano 6](2026-11-28-ui-redesign-menus.md) deixou para cá: o menu da faixa de playlist, “Tocar agora” e “Adicionar à fila” por faixa e “Tocar agora” da playlist inteira. Ficam fora:
  - atalhos Alt+↑/↓ e Delete nas faixas da playlist: o spec os mantém só na fila;
  - arrastar para reordenar;
  - destacar a faixa que está tocando na playlist.
- **Dois conteúdos exclusivos:**
  - `PlaylistsPanel` (o `PageSurface`) guarda o estado e as regras de hoje: `nameMode`, `nameTarget`, `nameOwner`, `deleteTarget`, `abandonOwner`, `snapshotCurrent`, `canEdit`, `revokeFileSelection` e outras;
  - `contentItem` passa a ser um `Loader` (`playlists-content`) com `sourceComponent: root.embedded ? auroraContent : legacyContent`;
  - `PlaylistsLegacyContent.qml` recebe `required property PlaylistsPanel panel` e leva o `ColumnLayout` e os três `Dialog` de hoje, trocando `root.` por `panel.`;
  - `focusSaveRecovery()`, `openName(mode)` e `requestDelete()` continuam na raiz e delegam ao conteúdo carregado. `blockingUiOpen` lê `contentLoader.item.blockingUiOpen`.
- **Sem botão de fechar no Aurora:** Esc continua fechando a página pelo `PageSurface` quando nada bloqueia (`blockingUiOpen`). O `playlists-close` fica só no fixture.
- **Cabeçalho:** `PageHeader` com o eyebrow, o título e a descrição de hoje (`NavigationText`). Na janela compacta, `titleOnly`, como a Biblioteca. As ações à direita:
  - `playlist-save-queue`: Tonal, ícone `queue`, “Salvar fila como playlist…”, habilitado com `queueHasTracks && canEdit`;
  - `playlist-create`: Primary, ícone `plus`, “Nova playlist”, habilitado com `canEdit`.
- **Layout (medidas de `playlists.mjs`):**
  - `RowLayout` com `playlists-list` (250 px, 200 px em `compact`) e `playlist-card` (fundo `surfaceColor`, raio 16, margem 20) preenchendo o resto;
  - a página não rola enquanto o cabeçalho, o topo do cartão e uma linha de faixa couberem. A lista de playlists e `playlist-entries` preenchem a altura e rolam cada uma por si, lado a lado, nunca dentro de uma página que rola (spec, “Rolagem única”). Só quando nem isso cabe o `PageSurface` rola, como na Buscar;
  - sem playlists, `playlists-empty` (`AuroraEmptyState`, ícone `playlist`, título `empty`) ocupa o lugar dos dois, sem ações próprias: as do cabeçalho já estão à vista.
- **Lista de playlists (`playlists-list`, `ListView`):**
  - uma parada de Tab. ↑/↓/Home/End movem o cursor; Enter e Espaço selecionam, como hoje; o clique seleciona;
  - o botão direito, a tecla Menu e Shift+F10 selecionam a linha e abrem o menu da playlist ancorado nela;
  - `cacheBuffer: 0`;
  - delegados `playlist-row-<id>`, de 60 px: `PlaylistMosaic` de 44 px (`playlist-row-mosaic`), `playlist-row-name` (DemiBold; `accentColor` na selecionada) e `playlist-row-meta` (`trackCount`). Quando `visibleToRoom`, a linha mostra também `playlist-row-room` (ícone `people` de 14 px e “na sala”, em `textSecondaryColor`);
  - a selecionada tem fundo `selectionColor`, sem borda;
  - `Accessible.name` vem de `PlaylistsText.rowName(name, count, visibleToRoom)`.
- **Cartão (`playlist-card`):**
  - `playlist-detail-header`:
    - `playlist-detail-mosaic` (112 px; 72 px em `compact`);
    - `playlist-detail-eyebrow` (`detailEyebrow`);
    - `playlist-detail-name` (`headingFontFamily`, `typeSection`, cortado à direita com o nome inteiro no `Accessible.name`);
    - `playlist-detail-meta` (`trackCount`);
    - `playlist-room-visibility` (`AuroraSwitch`, rótulo `visibleToRoom`, descrição `roomVisibilityDescription`).
  - `playlist-actions` (`Flow`, para quebrar linha na janela compacta):
    - `playlist-play`: Primary, `play`, “Tocar agora”, nome `playName`; entra na tarefa 7;
    - `playlist-enqueue`: Tonal, `plus`, “Adicionar à fila”, nome `enqueueName`;
    - `playlist-add-files`: Tonal, `file-audio`, “Adicionar arquivos…”;
    - `playlist-more`: `AuroraIconButton` tonal, `more`, nome `ControlsText.moreActionsFor(nome)`.
  - Abaixo deles, `playlists-feedback` (`AuroraFeedback`), com o resultado das ações da página. O texto vem de `LibraryText.playNowNotice` e `enqueued`/`enqueueFailed`, como na Biblioteca. Some quando a seleção muda.
  - `playlists-status` (o aviso do binding, que anuncia com educação como hoje) fica numa linha discreta sob o cabeçalho da página. Some quando o aviso de recuperação mostra o mesmo texto.
- **Menu da playlist (`PlaylistMenu`, `AuroraMenu`, `objectName` `playlist-menu`, `title` = nome da playlist):**

  | Id | Texto | Ícone | Habilitado |
  |---|---|---|---|
  | `playlist-menu-play` | Tocar agora | `play` | playlist com faixas, `!roomGuest` (tarefa 7) |
  | `playlist-menu-enqueue` | Adicionar à fila | `plus` | playlist com faixas, `!roomGuest`, `canEdit` |
  | ─ | | | |
  | `playlist-menu-add-queue` | Adicionar faixas da fila | `list-plus` | `queueHasTracks && canEdit` |
  | `playlist-menu-rename` | Renomear… | `pencil` | `canEdit` |
  | ─ | | | |
  | `playlist-menu-delete` | Excluir playlist… | `trash` (perigo) | `canEdit` |

  O ⋯ do cartão e a linha da lista abrem o mesmo menu (ver “Achados”, 4).
- **Faixas (`playlist-entries`, `ListView`, modelo da Biblioteca):**
  - **uma** parada de Tab. ↑/↓ movem a linha atual, Home/End vão às pontas, PageUp/PageDown andam uma tela;
  - na tarefa 7, Enter e o clique duplo tocam agora. O clique simples torna a linha atual e foca a lista;
  - a tecla Menu e Shift+F10 abrem o menu da linha atual; o botão direito e o ⋯ abrem o da linha clicada, que vira a atual;
  - `cacheBuffer: 0`, sem `reuseItems`;
  - os botões da linha (↑, ↓, ⋯, Localizar) têm `activeFocusOnTab: false` e `focusPolicy: Qt.NoFocus`: pelo teclado, tudo está no menu;
  - a linha atual da lista com foco usa o anel interno de 3 px e é o foco acessível (`cursorFocused`, `Accessible.focused`);
  - sem faixas, `playlist-entries-empty` (`AuroraEmptyState`, título `emptyPlaylist`).
- **Modelo das faixas:** `PlaylistsPanel` guarda `entriesModel` (`ListModel`) e o sincroniza com `syncEntries()` quando `playlists.changed()` ou `library.changed()` chega:
  1. mesmos ids na mesma ordem: `setProperty` só nos papéis que mudaram;
  2. um id mudou de lugar e o resto manteve a ordem: `move`;
  3. os ids comuns mantêm a ordem: `remove` e `insert` dos outros;
  4. se não, `clear()` e `append()`, e a lista volta ao topo.

  Os papéis são `entryId`, `path`, `title`, `artist`, `recordId` e `available`, cada um normalizado no tipo do papel. O título e o artista vêm de `library.recordForPath(path)` quando a Biblioteca conhece o arquivo. Se não conhece, o título é o nome do arquivo (o `title` do binding), o artista fica vazio e `available` é verdadeiro.
- **Linha de faixa (`PlaylistEntryRow`, `ItemDelegate`, 52 px):**
  - número (`index + 1`) em `textSecondaryColor`, 22 px de coluna;
  - título em DemiBold e, embaixo, `playlist-entry-detail`: o caminho em `textSecondaryColor` ou, com `!available`, `PlaylistsText.missingEntry(path)` em `warningColor` com o ícone `warning`;
  - à direita, com `!available`, `playlist-entry-locate` (Quiet compacto, `folder-open`, “Localizar”, nome `LibraryText.locate`), sempre à vista;
  - no hover ou na linha atual com foco, `playlist-entry-up`, `playlist-entry-down` (`AuroraIconButton` de 32 px, nomes `moveTrackUp`/`moveTrackDown`, desabilitados nas pontas) e `playlist-entry-more` (nome `moreActionsFor(título)`);
  - fundo `hoverColor` no hover e na linha atual com foco; nesses fundos o número e o caminho passam a `textPrimaryColor` (o mesmo 4,37:1 da Buscar);
  - `Accessible.name` é `LibraryText.rowName(title, artist, available)`; a descrição é `LibraryText.rowHint` (tarefa 7);
  - alto contraste: contorno de 2 px em `textPrimaryColor` no hover, seleção do sistema na linha atual com foco.
- **Menu da faixa (`PlaylistTrackMenu`, `AuroraMenu`, `objectName` `playlist-track-menu`, `controlId: "playlist-track"`, `title` = título da faixa), na ordem do spec:**

  | Id | Texto | Ícone | Habilitado |
  |---|---|---|---|
  | `playlist-track-menu-play` | Tocar agora | `play` | `available && !roomGuest` (tarefa 7) |
  | `playlist-track-menu-enqueue` | Adicionar à fila | `plus` | `available && !roomGuest` (tarefa 7) |
  | ─ | | | |
  | `playlist-track-menu-up` | Mover para cima | `arrow-up` | não é a primeira, `canEdit` |
  | `playlist-track-menu-down` | Mover para baixo | `arrow-down` | não é a última, `canEdit` |
  | `playlist-track-menu-locate` | Localizar arquivo… | `folder-open` | `playlists.canReplaceFile` |
  | ─ | | | |
  | `playlist-track-menu-remove` | Remover da playlist | `minus` (perigo) | `canEdit` |

  - Um item desabilitado diz o motivo na descrição acessível: `unavailableReason` para o arquivo ausente e `guestLocalQueueHeld` para o convidado.
  - Abre com `openFrom(row, list, row.width - menu.implicitWidth, row.height, keyboard)`.
  - Todo `onTriggered` confere o próprio `enabled`. A página confere que a entrada ainda existe na playlist selecionada antes de chamar o binding. O menu fecha quando a entrada sai, quando a seleção muda e quando a página fecha.
- **Tocar agora (tarefas 2 e 7):**
  - a playlist manda todos os caminhos, na ordem, a `playSourcesNow`. A faixa manda só o dela;
  - “Adicionar à fila” da faixa usa o mesmo `QueueAppender` da playlist (`appendPlaylistSources`) com um caminho;
  - as três ações leem o catálogo confirmado (`library`), não o pendente, e valem durante um salvamento: o binding exige `allowed() && ready`, sem `!busy` nem `!pending`. A UI não desabilita “Tocar agora” durante o salvamento;
  - “Adicionar à fila” da playlist inteira passa à mesma regra (ver “Achados”, 9).
- **Recuperação (`playlists-recovery`, `AuroraNotice` Error, no topo do cartão ou no lugar dele quando não há catálogo):**
  - texto: `playlists.statusText`;
  - ação principal: “Tentar salvar novamente” (`retrySave`) com `canRetrySave`; “Tentar carregar novamente” (`retryLoad`) sem catálogo e sem ocupação;
  - o ⋯ do aviso (`playlists-recovery-more`) abre `playlists-recovery-menu`, com:
    - `playlists-recovery-menu-reload`: “Recarregar do disco”, chama `discardPending`;
    - `playlists-recovery-menu-discard`: “Descartar alterações…”, abre o diálogo de descarte.
  - As condições de visibilidade e de habilitação são as do ramo de hoje, sem mudança.
  - `focusSaveRecovery()` foca `playlists-recovery-primary`.
- **Diálogos:**
  - `playlist-name-dialog` (`PlaylistNameDialog`) atende Nova playlist, Salvar fila como playlist e Renomear, com os títulos de hoje (`create`, `saveQueueTitle`, `renameTitle`) e o botão `save`. Ele usa `closesOnAccept: false`: fecha só quando o binding aceita.
    - Se o binding recusa, `errorText` mostra `editRejected`.
    - Se o alvo deixa de valer (`!nameTargetCurrent`), `errorText` mostra `selectionChanged`, e `confirmEnabled` cai.
  - `playlist-delete-dialog` (`AuroraConfirmDialog`, `destructive`):
    - pergunta `confirmDelete` com o nome, consequência `deleteAdvice` e botão `deletePlaylist`;
    - `closesOnConfirm: false`, com `deleteRejected` ou `selectionChanged` em `errorText` e `confirmEnabled` igual a `deleteTargetCurrent`.
  - `playlist-discard-dialog` (`AuroraConfirmDialog`, `destructive`): pergunta `confirmDiscard`, consequência `discardAdvice`, botão `confirmDiscardAction` e `confirmEnabled` igual a `abandonTargetCurrent`.
  - Os três herdam do `AuroraDialog` o `header: null` e a volta do foco.
- **Convidado de sala:** a página recebe `roomGuest` de `Main` e o aplica só às ações que mudam a fila. Os menus ficam, porque também editam a playlist, que é do convidado; a Buscar decidiu o mesmo.
- **Textos:** o anexo prevalece sobre o spec e o mockup. Onde nenhum dos dois dá o texto, a fatia reusa o catálogo da Biblioteca e da Fila, como o anexo 4.2 pede para as ações por faixa.

### Textos novos e trocados

Exatos. Um plural novo (`trackCount`).

| Onde | Chave ou linha | Texto |
|---|---|---|
| `PlaylistsText.qml:8` | `saveQueue` (troca) | `Salvar fila como playlist…` |
| `PlaylistsText.qml:10` | `trackCount` (vira função `trackCount(count)`) | `qsTr("%n faixa", "Quantidade de faixas da playlist", count)`: “1 faixa”, “23 faixas” |
| `PlaylistsText.qml:11` | `empty` (troca) | `Você ainda não tem playlists. Use Nova playlist ou salve a fila como playlist.` |
| `PlaylistsText.qml:18` | `emptyPlaylist` (troca) | `Esta playlist está vazia. Adicione arquivos ou as faixas da fila.` |
| `PlaylistsText.qml:21` | `remove` (troca) | `Remover da playlist` |
| `PlaylistsText.qml:25` | `addCurrentQueue` (troca) | `Adicionar faixas da fila` |
| `PlaylistsText.qml:27` | `retrySave` (troca) | `Tentar salvar novamente` |
| `PlaylistsText.qml:29` | `discardEdit` (troca) | `Descartar alterações…` |
| `PlaylistsText.qml:30` | `retryLoad` (troca) | `Tentar carregar novamente` |
| `PlaylistsText.qml:33` | `selectionChanged` (troca) | `A playlist selecionada mudou. Cancele e escolha a playlist novamente.` |
| `PlaylistsText.qml:34` | `editRejected` (troca) | `Não foi possível fazer essa alteração. Confira o nome e tente novamente.` |
| `PlaylistsText.qml:38` | `confirmDelete` (troca, ganha `%1`) | `Excluir “%1”?` |
| `PlaylistsText.qml:39` | `deleteAdvice` (troca) | `Só a playlist é excluída. Os arquivos, a biblioteca e a fila continuam como estão.` |
| `PlaylistsText.qml:40` | `deleteRejected` (troca) | `Não foi possível excluir a playlist agora. Tente novamente.` |
| `PlaylistsText.qml:41` | `discardTitle` (troca) | `Descartar alterações?` |
| `PlaylistsText.qml:42` | `confirmDiscard` (troca) | `Descartar alterações?` |
| `PlaylistsText.qml:43` | `discardAdvice` (troca) | `As alterações não salvas serão descartadas. Se uma tentativa anterior já tiver gravado parte delas, essa parte continua salva.` |
| `PlaylistsText.qml:44` | `confirmDiscardAction` (troca) | `Descartar alterações` |
| `PlaylistsText` | `playName` (novo, anexo 4.2) | `Tocar a playlist %1 agora` |
| `PlaylistsText` | `enqueueName` (novo, anexo 4.2) | `Adicionar a playlist %1 à fila` |
| `PlaylistsText` | `roomVisibilityDescription` (novo, anexo 4.2) | `Quem está na sua sala pode ver esta playlist e, com permissão, adicionar faixas dela.` |
| `PlaylistsText` | `inRoom` (novo, spec) | `na sala` |
| `PlaylistsText` | `renameAction` (novo) | `Renomear…` |
| `PlaylistsText` | `deleteMenuAction` (novo) | `Excluir playlist…` |
| `PlaylistsText` | `dotPair` (novo) | `%1 · %2` |
| `PlaylistsText` | `rowName(name, count, visibleToRoom)` (função) | `fillTwo(titleAndArtist, nome, trackCount(count))`; quando visível, `fillTwo(titleAndArtist, isso, visibleToRoom)` |
| `PlaylistsText` | `missingEntry(path)` (função) | `fillTwo(dotPair, ErrorText.sourceUnavailableTitle, caminho)`: “Arquivo não encontrado · C:/…” |
| `PlaylistsText` | `deleteQuestion(name)` (função) | `confirmDelete.arg(nome)` |
| `PlaylistsBinding.cpp:78` | aviso | `Não foi possível fazer essa alteração. Confira o nome e a playlist selecionada.` |
| `PlaylistsBinding.cpp:97` | aviso | `Playlists recuperadas da cópia de segurança.` |
| `PlaylistsBinding.cpp:101-102` | aviso | `As playlists no disco são de uma versão mais nova do RC Music. Suas alterações continuam abertas, sem salvar.` |
| `PlaylistsBinding.cpp:103-104` | aviso | `Não foi possível recarregar as playlists. Suas alterações continuam abertas, sem salvar.` |
| `PlaylistsBinding.cpp:109-110` | aviso | `As playlists foram salvas por uma versão mais nova do RC Music. Nada foi alterado.` |
| `PlaylistsBinding.cpp:111-113` | aviso | `Não foi possível carregar as playlists. Nada foi alterado. Tente novamente.` |
| `PlaylistsBinding.cpp:125-126` | aviso | `As playlists no disco são de uma versão mais nova do RC Music. Nada foi gravado. Recarregue do disco.` |
| `PlaylistsBinding.cpp:127-128` | aviso | `Não foi possível confirmar se a playlist foi salva. Tente salvar novamente ou recarregue do disco.` |
| `PlaylistsBinding.cpp:231` | aviso | `Não foi possível abrir a janela de arquivos. Tente novamente.` |
| `PlaylistsBinding.cpp:345` | aviso | `Não foi possível copiar as faixas da fila. Tente novamente.` |
| `PlaylistsBinding.cpp:503` (o anexo diz `:492`) | aviso | `Alterações descartadas. Recarregue as playlists para editar novamente.` |

Reusados sem mudança:
- de `PlaylistsText`: `renameTitle`, `saveQueueTitle`, `create`, `title`, `visibleToRoom`, `detailEyebrow`, `moveTrackUp`, `moveTrackDown`, `locate`, `addFiles`, `addToQueue`, `reloadFromDisk`, `name`, `cancel`, `save` e `deletePlaylist`;
- de `LibraryText`: `playNow`, `playNowName`, `playNowNotice`, `enqueueAction`, `enqueue`, `enqueueDescription`, `enqueued`, `enqueueFailed`, `rowName`, `rowHint`, `unavailableReason`, `locate` e `locateShort`;
- de outros catálogos: `QueueText.moveUp`, `moveDown` e `guestLocalQueueHeld`, `ControlsText.moreActions` e `moreActionsFor`, `ErrorText.sourceUnavailableTitle`.

`rename`, `deleteAction`, `close`, `savedPlaylists`, `tracks`, `selectPlaylist` e `removeTrack` ficam para o ramo do fixture.

O pino `tst_empty_shell.qml:513` que o anexo dá para `remove` é do `QueueText` (“Remover” da barra da fila) e não muda. Os outros pinos do anexo dizem “—”; esta fatia os cria. As linhas citadas são da branch `feat/ui-redesign-playlists` em `ae61a2f`; confira antes de editar.

---

### Task 1: textos do binding das playlists

**Arquivos:**
- Modificar: `src/presentation/PlaylistsBinding.cpp` (`:78`, `:97`, `:101-113`, `:125-128`, `:231`, `:345`, `:503`)
- Testes: `tests/qt/PlaylistsBindingTests.cpp`, `tests/ui/quick/tst_playlists.qml` (`:17`)

**Interfaces:**
- Produz: só textos; nenhuma assinatura muda.

- [ ] **Passo 1: testes que falham**, no molde de `failedSaveRetainsTheCandidateForExplicitRetryAndBlocksExit` e `invalidFutureOrUnavailableDocumentsCannotBeOverwritten`:
  - `loadNoticesNameTheAppVersionAndSayWhatHappened`: o store devolve `RecoveredFromBackup`, `FutureVersion` sem edição pendente e uma falha de leitura sem edição pendente. Esperado: `statusText()` igual às linhas `:97`, `:109` e `:111` da tabela;
  - `reloadNoticesKeepThePendingChangeOpen`: com edição pendente, `FutureVersion` e falha de leitura dão `:101` e `:103`;
  - `saveNoticesSayWhatToDo`: `BlockedByFutureVersion` e falha de gravação dão `:125` e `:127`;
  - `editAndSelectionNoticesAreConcrete`:
    - uma edição que o núcleo recusa (`createPlaylist` com um nome que `create` não aceita, ou `moveEntry` para uma entrada que não existe) dá `:78`, pelo `invalid()`;
    - o localizador falso que devolve `AudioFileLocationStatus::Failed` depois de `requestReplaceFile` dá `:231`;
    - um `QueueReader` que falha em `addQueueToPlaylist`, no molde de `failureToReadTheQueueCannotPersistAnInventedEmptyPlaylist`, dá `:345`;
    - `discardUnsavedChange` dá `:503`.
  - Os testes existentes continuam verdes sem edição.

  Em `tst_playlists.qml:17`, `saveFailure` passa ao texto novo da linha `:127`, com os mesmos asserts.
- [ ] **Passo 2: ver falhar** (`rc_music.playlists.binding`).
- [ ] **Passo 3: trocar os textos** da tabela, sem outra mudança.
- [ ] **Passo 4: ver passar** `rc_music.playlists.binding`, `rc_music.playlists.restart` e `tst_playlists`.
- [ ] **Passo 5: commit** `fix: revisa os avisos das playlists`

### Task 2: Tocar agora a playlist e a faixa (C++)

**Arquivos:**
- Modificar:
  - `src/presentation/PlayerPresenter.cpp` (`playSourcesNow`, ~l.2215);
  - `src/presentation/PlaylistsBinding.hpp` e `src/presentation/PlaylistsBinding.cpp`;
  - `src/app/main.cpp` (~l.832-844).
- Testes: `tests/ui/qtest/PlayerPresenterTests.cpp`, `tests/qt/PlaylistsBindingTests.cpp`

**Interfaces:**
- Produz:
  - `PlaylistsBinding::QueuePlayer = std::function<bool(Paths)>` e `void setQueuePlayer(QueuePlayer)`;
  - `Q_INVOKABLE bool playPlaylistNow(const QString& id)`;
  - `Q_INVOKABLE bool playEntryNow(const QString& playlist_id, const QString& entry_id)`;
  - `Q_INVOKABLE bool enqueueEntry(const QString& playlist_id, const QString& entry_id)`, pelo `QueueAppender` que já existe;
  - `Impl::playable()` = `allowed() && ready`, usado pelas três e por `enqueuePlaylist`.
  - As quatro leem `impl_->library` (o catálogo confirmado), protegem a chamada com `callback_active` e o `QPointer` como `enqueuePlaylist`, e devolvem `false` se a porta lança. As três novas não mudam `statusText()`: o retorno visível é da página.
  - `PlayerPresenter::playSourcesNow`: com vários caminhos, tenta `loadInsertedOccurrence` em `index`, `index + 1`, … até um abrir. Os que não abrem ficam marcados indisponíveis, e o retorno é `false` só quando nenhum abre. Com um caminho, nada muda.

- [ ] **Passo 1: testes que falham.** Em `PlayerPresenterTests.cpp`, no molde dos `playSourcesNow*` (l.1035-1241):
  - `playSourcesNowInsertsSeveralAfterTheCurrentTrackAndStartsTheFirst`: com A tocando em [A, B, C], `{x, y, z}` dá [A, x, y, z, B, C]. Um só `rowsInserted` de 3 linhas, `x` carregado e índice atual 1. Quando `x` acaba, `y` carrega;
  - `playSourcesNowWithSeveralPathsAndShuffleStartsTheFirstThenDraws`, com `setQueueShuffleSeedForTest`:
    - Aleatório ligado em [A, B, C] com A atual; `{x, y, z}` carrega `x`;
    - com 20 sementes, a próxima é sempre uma de {y, z, B, C}, nunca A, e ao menos uma vez não é `y`;
    - `x` não volta a tocar no ciclo;
  - `playSourcesNowStartsTheFirstInsertedFileThatOpens`: `load_results = {InvalidArgument, Ok}` com `{x, y}` devolve `true`, `x` indisponível, `y` atual e tocando. Com `{InvalidArgument, InvalidArgument}`, devolve `false`, os dois ficam na fila indisponíveis e a faixa atual não muda;
  - `playSourcesNowRefusesInvalidInputAndGuestRooms` ganha `{x, y}` recusado pelo convidado, sem mudar a fila.

  Em `PlaylistsBindingTests.cpp`, com um `QueuePlayer` e um `QueueAppender` que registram:
  - `playingAPlaylistSendsItsPathsInOrderWithDuplicates`: a playlist [a, b, a] manda {a, b, a}. Uma playlist vazia, um id inválido e um binding sem `QueuePlayer` devolvem `false` sem chamar a porta. `statusText()` não muda;
  - `playingOrEnqueuingAnEntrySendsOnlyThatOccurrence`: com [a, b, a], `playEntryNow(p, id da 3ª)` manda {a} e `enqueueEntry(p, id da 2ª)` manda {b}. A entrada de outra playlist e a entrada removida devolvem `false`;
  - `playingReadsTheConfirmedCatalogWhileASaveRuns`: com uma remoção pendente (`store->release = false`), `playPlaylistNow` manda a playlist confirmada, ainda com a entrada removida, e devolve `true`. `enqueuePlaylist` também passa durante o salvamento;
  - `playEntryNowIsRefusedWhenThePlayerRefuses`: a porta devolve `false` (o presenter recusa o convidado) e o binding devolve `false`. A porta que lança também dá `false`;
  - `playingIsClosedDuringExitAndInsideTheCallback`: depois de `prepareExit()`, ou chamado de dentro da própria porta, devolve `false` sem chamar de novo.
- [ ] **Passo 2: ver falhar** (`rc_music.ui.presenter`, `rc_music.playlists.binding`).
- [ ] **Passo 3: implementar** conforme as Interfaces. Em `main.cpp`, logo depois de criar o binding: `playlists_binding->setQueuePlayer([&presenter] (auto paths) { return presenter.playSourcesNow(paths); });`, como o `setQueuePlayer` da Biblioteca. Os guias de uso mudam só na tarefa 7, quando o gesto aparece na tela.
- [ ] **Passo 4: ver passar** `rc_music.ui.presenter`, `rc_music.playlists.binding`, `rc_music.playlists.restart` e o smoke `rc_music.process.combined-startup`.
- [ ] **Passo 5: commit** `feat: toca agora uma playlist ou uma faixa dela`

### Task 3: capas e arquivos ausentes das faixas da playlist (C++)

**Arquivos:**
- Modificar:
  - `src/presentation/LibraryBinding.hpp` e `src/presentation/LibraryBinding.cpp`;
  - `src/presentation/PlaylistsBinding.cpp` (`playlists()`, `createPlaylistWith`).
- Testes: `tests/qt/LibraryBindingTests.cpp`, `tests/qt/PlaylistsBindingTests.cpp`

**Interfaces:**
- Produz:
  - `Q_INVOKABLE QVariantMap LibraryBinding::recordForPath(const QString& path) const`:
    - devolve `{recordId, title, artist, available}` do registro confirmado cujo caminho nativo é exatamente `path`, pelo `id_by_path` de hoje (`LibraryBinding.cpp:121`);
    - devolve um mapa vazio quando a Biblioteca não conhece o arquivo ou não está pronta;
    - a conversão de `QString` para caminho é o inverso de `pathText`;
  - cada item de `PlaylistsBinding::playlists()` ganha `coverPaths` (`QStringList`, até 4 caminhos distintos, na ordem da playlist).

- [ ] **Passo 1: testes que falham:**
  - `LibraryBindingTests::recordForPathFindsOnlyConfirmedRecordsByExactPath`:
    - um registro em `C:/Música/日本 %1.mp3` volta com id, título, artista e `available`;
    - o mesmo caminho com outra caixa ou outro separador volta vazio, como o `playingRecordId` de hoje;
    - antes de carregar, volta vazio;
    - depois de remover o registro, volta vazio;
  - `PlaylistsBindingTests::coverPathsAreTheFirstFourDistinctPaths`: [a, b, a, c, d, e] dá [a, b, c, d]; uma playlist vazia dá `[]`. O valor só muda depois do salvamento confirmado.
- [ ] **Passo 2: ver falhar** (`rc_music.library.binding`, `rc_music.playlists.binding`).
- [ ] **Passo 3: implementar.**
- [ ] **Passo 4: ver passar** os dois.
- [ ] **Passo 5: commit** `feat: mostra capas e arquivos ausentes nas faixas das playlists`
- [ ] **Passo 6 (pendência do plano 6):** `createPlaylistWith` é a terceira cópia do bloco criar, pendente e salvar. Passe-o por `impl_->mutate`, sem mudar comportamento. `aNewPlaylistWithFilesIsPublishedOnlyAfterSaved` e `createPlaylistWithRefusesBlankNamesEmptyPathsAndBusyBindings` ficam verdes antes e depois, sem edição. Commit `refactor: cria a playlist com faixas pelo mesmo caminho das outras edições`

### Task 4: peças — ⋯ do aviso, diálogos que esperam a resposta, mosaico, linha de faixa e ícones

**Arquivos:**
- Criar:
  - `src/ui/qml/PlaylistMosaic.qml` e `src/ui/qml/PlaylistEntryRow.qml` (e acrescentar em `cmake/RcMusicUi.cmake`);
  - `assets/icons/pencil.svg`, `assets/icons/file-audio.svg` e `assets/icons/list-plus.svg`.
- Modificar: `src/ui/qml/AuroraNotice.qml`, `src/ui/qml/AuroraConfirmDialog.qml` e `src/ui/qml/PlaylistNameDialog.qml`.
- Testes:
  - `tests/ui/quick/tst_aurora_surfaces.qml` (aviso) e `tst_aurora_dialogs.qml` (diálogos);
  - `tst_aurora_tracks.qml` (linha e mosaico), `tst_shell_icons.qml` e `tst_aurora_pieces_visual.qml` (galeria).

**Interfaces:**
- Produz:
  - `AuroraNotice`: `moreShown: bool` (padrão `false`) e o sinal `moreRequested(Item opener)`. O botão `<controlId>-more` é um `AuroraIconButton` `more` de 32 px, nome `ControlsText.moreActions`, depois das ações, no tom do aviso (ver M5, que fica com a fatia 13);
  - `AuroraConfirmDialog`:
    - `confirmEnabled: bool` (padrão `true`) e `errorText: string`;
    - `closesOnConfirm: bool` (padrão `true`): com `false`, confirmar só emite `confirmed`, e o dono chama `close()`;
    - `<controlId>-error` é um `AuroraFeedback` Error, visível com texto;
  - `PlaylistNameDialog`:
    - `errorText` (vai ao `errorText` do `AuroraTextField`);
    - `confirmEnabled: bool` (padrão `true`, somado a `nameValid`);
    - `closesOnAccept: bool` (padrão `true`);
  - `PlaylistMosaic` (`Item`):
    - `required contract`, `artworkSources: list<url>` (até 4) e `size: real`;
    - com 0 fontes, a capa padrão (`contract.trackSource`) inteira; com 1 a 3, a primeira inteira; com 4, a grade 2×2 de `TrackArtwork`;
    - raio 8 (44 px) ou 12 (≥ 72 px) e `Accessible.ignored: true`;
  - `PlaylistEntryRow` (`ItemDelegate`):
    - `required contract`, `number: int`, `title`, `artist`, `path`, `available: bool`, `cursorFocused: bool`, `canMoveUp: bool`, `canMoveDown: bool` e `actionsShown` (hover ou atual com foco);
    - sinais `moveUpRequested()`, `moveDownRequested()`, `locateRequested()`, `moreRequested(Item opener)`, `contextMenuRequested(Item opener)` e `activated()` (clique duplo);
    - ids `playlist-entry-number`, `-title`, `-detail`, `-locate`, `-up`, `-down`, `-more` e `-background`;
  - ícones `pencil`, `file-audio` e `list-plus`.

- [ ] **Passo 1: testes que falham:**
  - `tst_aurora_surfaces.qml`:
    - `test_noticeMoreOpensFromItsButton`: com `moreShown`, `<id>-more` aparece depois das ações, tem o nome “Mais ações” e emite `moreRequested` com ele mesmo; sem `moreShown`, fica oculto e fora do Tab;
    - `test_noticeMoreFitsTheMinimumWidth`: a 720 px, o texto quebra e o ⋯ continua inteiro.
  - `tst_aurora_dialogs.qml`:
    - `test_confirmCanWaitForTheOwner`: com `closesOnConfirm: false`, confirmar emite `confirmed` e o diálogo continua `opened`. Com `confirmEnabled: false`, o botão fica desabilitado. `errorText` aparece em `<id>-error` com `errorColor` e entra na descrição acessível do botão de confirmar;
    - `test_nameDialogCanWaitAndShowAnError`: com `closesOnAccept: false`, Enter emite `nameAccepted` e o diálogo fica aberto. `errorText` aparece no campo. `confirmEnabled: false` desabilita o confirmar mesmo com nome válido;
    - os casos de hoje do `PlaylistNameDialog` (Biblioteca) continuam sem edição.
  - `tst_aurora_tracks.qml`:
    - `test_mosaicUsesFourCoversOrTheFirst`: 0, 1 e 4 fontes dão 1, 1 e 4 imagens, no tamanho e raio certos;
    - `test_entryRowShowsTheMissingFileInWarning`: com `available: false`, `-detail` mostra “Arquivo não encontrado · C:/x.mp3” em `warningColor` com o ícone `warning`, e `-locate` está à vista com o nome “Localizar Faixa”. Com `available`, `-detail` mostra o caminho em `textSecondaryColor`, e `-locate` fica oculto;
    - `test_entryRowShowsMoveAndMoreOnHoverOrCursor`: ↑, ↓ e ⋯ só com hover ou `cursorFocused`. Ficam fora do Tab (`activeFocusOnTab` falso). ↑ fica desabilitado com `canMoveUp: false`. Cada botão emite o seu sinal;
    - `test_entryRowTextsStayLiteral`: o título “%2 日本” e o caminho “C:/%1/a.mp3” aparecem literais no texto e no nome acessível;
    - `test_entryRowHighContrast`: contorno de 2 px no hover, sem sombra.
  - `tst_shell_icons.qml`: acrescente `"pencil"`, `"file-audio"` e `"list-plus"` ao `catalog`.
  - `tst_aurora_pieces_visual.qml`: um aviso com ⋯, uma linha de faixa ausente e um mosaico na galeria (os três temas, sem aviso).
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as Interfaces. Os três SVGs são os do Phosphor regular no commit fixado, conferidos byte a byte com a fonte.
- [ ] **Passo 4: ver passar** `tst_aurora_surfaces`, `tst_aurora_dialogs`, `tst_aurora_tracks`, `tst_shell_icons` e `tst_aurora_pieces_visual`. Sem edição, rode também `tst_library` (usa o `PlaylistNameDialog`) e `tst_preference_persistence_notice` (usa o `AuroraNotice`).
- [ ] **Passo 5: commit** `feat: dá às peças o ⋯ do aviso, diálogos que esperam a resposta e a linha de faixa da playlist`

### Task 5: separar o conteúdo do fixture

**Arquivos:**
- Criar: `src/ui/qml/PlaylistsLegacyContent.qml` (e acrescentar em `cmake/RcMusicUi.cmake`), `tests/ui/quick/tst_playlists_fixture.qml`
- Modificar: `src/ui/qml/PlaylistsPanel.qml`

**Interfaces:**
- Produz:
  - `PlaylistsLegacyContent` (`ColumnLayout`): `required property PlaylistsPanel panel`, mais `blockingUiOpen`, `openNameDialog()`, `openDeleteDialog()` e `focusSaveRecovery(): bool`. Leva o `contentItem` de hoje e os três `Dialog` sem mudança de desenho;
  - `PlaylistsPanel`: `contentLoader` (`objectName` `playlists-content`); `legacyContent` e `auroraContent` (`Component`). Nesta tarefa, os dois carregam `PlaylistsLegacyContent`: o conteúdo Aurora entra na tarefa 6.

É um `refactor:`. Nenhum comportamento muda, e o teste novo caracteriza o ramo do fixture antes da mudança.

- [ ] **Passo 1: teste de caracterização, verde antes de mudar.** `tst_playlists_fixture.qml` (`TestCase` `PlaylistsFixture`) cria a casca com o presenter congelado, no molde de `tst_empty_shell.qml`, e o `playlistsBackend` falso de `tst_playlists.qml`, com duas playlists. Ele confere:
  - `test_fixtureOpensTheLegacyDialog`: clicar em `playlists` abre `legacy-page-dialog` (espere `opened`) com `playlists-close`, `playlist-create`, `playlists-list` e `playlist-move-up` (texto “↑”);
  - `test_fixtureNameAndDeleteDialogsStillWork`: “Nova playlist” abre `playlist-name-dialog`, e `playlist-name-submit` chama `createPlaylist`. “Excluir” abre `playlist-delete-dialog`, e `playlist-delete-submit` chama `deletePlaylist`. O foco volta ao botão de origem;
  - `test_fixtureCloseReturnsFocusToTheSidebar`: `playlists-close` fecha e o foco vai a `playlists`.

  Rode-o e veja passar no código de hoje.
- [ ] **Passo 2: mover** o conteúdo e os diálogos para `PlaylistsLegacyContent.qml`, trocando `root.` por `panel.`. Na raiz ficam o estado, as funções e os `Connections` que o estado usa, e as funções públicas delegam ao conteúdo.
- [ ] **Passo 3: ver passar, sem edição,** `tst_playlists_fixture`, `tst_playlists`, `tst_playlist_page_lifecycle`, `tst_aurora_pages`, `tst_aurora_navigation`, `tst_aurora_composition` e `tst_library`, mais o contrato `rc_music.ui.contract`.
- [ ] **Passo 4: commit** `refactor: separa o conteúdo das playlists do fixture`

### Task 6: página, cartão, menus e recuperação no Aurora

**Arquivos:**
- Criar: `src/ui/qml/PlaylistMenu.qml` e `src/ui/qml/PlaylistTrackMenu.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar:
  - `src/ui/qml/PlaylistsPanel.qml` (o `auroraContent`, `entriesModel` e `syncEntries`);
  - `src/ui/qml/PlaylistsText.qml`, `src/ui/qml/PlaylistsLegacyContent.qml` (só `trackCount` e `confirmDelete` com o nome);
  - `src/ui/qml/Main.qml` (passar `compact`, `library` e `roomGuest`, ~l.726);
  - `src/ui/translations/music-player_pt_BR.ts` (plural);
  - `docs/user-guide.md` (`:5-11`) e `docs/playlists.md` (`:9-44`, só a seção de uso).
- Testes: `tests/ui/quick/tst_playlists.qml`, `tst_aurora_pages.qml`, `tst_aurora_navigation.qml`, `tst_playlist_page_lifecycle.qml` e `tst_color_contrast.qml`

**Interfaces:**
- Consome:
  - `AuroraNotice.moreShown`, `AuroraConfirmDialog.closesOnConfirm`, `confirmEnabled` e `errorText`;
  - `PlaylistNameDialog.closesOnAccept`, `PlaylistMosaic`, `PlaylistEntryRow` e os ícones (tarefa 4);
  - `recordForPath` e `coverPaths` (tarefa 3).
- Produz:
  - `PlaylistsPanel`:
    - `property bool compact`, `property bool roomGuest` e `property var library`;
    - `entriesModel`, `function syncEntries()`, `function entryRow(entryId: string): int` e `function openTrackMenu(row: Item, index: int, keyboard: bool)`;
    - os ids da seção “Decisões”.
  - `PlaylistMenu` (`AuroraMenu`): `playlistName`, `hasTracks`, `queueHasTracks`, `canEdit`, `roomGuest`; sinais `playRequested`, `enqueueRequested`, `addQueueRequested`, `renameRequested` e `deleteRequested`.
  - `PlaylistTrackMenu` (`AuroraMenu`): `controlId`, `entryId`, `title`, `available`, `first`, `last`, `canEdit`, `canLocate`, `roomGuest` e `readonly targetValid`; sinais `playRequested`, `enqueueRequested`, `moveRequested(int offset)`, `locateRequested` e `removeRequested`.
  - Nesta tarefa, `playlist-play`, `playlist-menu-play`, `playlist-track-menu-play`, `playlist-track-menu-enqueue` e o separador que os segue no menu da faixa existem, mas ficam ocultos (`visible: false`): são o comportamento novo da tarefa 7. `playlist-menu-enqueue` já funciona, porque chama o `enqueuePlaylist` de hoje.
  - Saem do ramo Aurora `playlists-close`, `playlist-rename`, `playlist-delete`, `playlist-add-queue`, `playlist-move-up`/`-down`, `playlist-remove-entry`, `playlist-locate-file`, `playlists-retry-save`, `playlists-discard-pending`, `playlists-abandon-pending`, `playlists-retry-load`, `playlist-name`, `playlist-name-submit`, `playlist-delete-name`, `playlist-delete-submit` e `playlist-abandon-*`. Continuam no fixture.

- [ ] **Passo 1: testes que falham.** Em `tst_playlists.qml`, os testes de hoje passam aos ids e gestos novos com a mesma força. Todo diálogo e menu é esperado por `opened` (pendência do plano 5), e as funções da raiz (`openName`, `nameOwner`) continuam testadas. Testes novos:
  - `test_headerActionsAreSaveQueueAndNewPlaylist`:
    - `playlist-save-queue` é Tonal, ícone `queue`, “Salvar fila como playlist…”, desabilitado com a fila vazia;
    - `playlist-create` é Primary, ícone `plus`, “Nova playlist”;
    - não há `playlists-close`;
    - Esc fecha a página e devolve o foco a `playlists`.
  - `test_chooserRowsShowMosaicCountAndRoom`:
    - “Favoritas 日本 %2”, com 1 faixa e visível para a sala, mostra “1 faixa” e “na sala” (ícone `people`), com o nome “Favoritas 日本 %2, 1 faixa, Visível para a sala”;
    - outra, com 3 faixas e privada, mostra “3 faixas”, sem “na sala”;
    - o mosaico usa `artworkBase + recordId` das faixas que a Biblioteca falsa conhece.
  - `test_cardShowsTheOpenPlaylist`:
    - nome com serifa, `playlist-detail-meta` “3 faixas”, `playlist-room-visibility` com a descrição do anexo;
    - `playlist-enqueue` Tonal com o nome “Adicionar a playlist Favoritas 日本 %2 à fila”;
    - `playlist-add-files` Tonal com ícone `file-audio`;
    - `playlist-more` com “Mais ações para Favoritas 日本 %2”.
  - `test_playlistMenuOffersRenameAddQueueAndDelete`:
    - `playlist-more`, o botão direito na linha da lista e a tecla Menu na lista abrem `playlist-menu` (espere `opened`), com os itens na ordem da tabela;
    - “Renomear…” abre `playlist-name-dialog` só depois do `closed` do menu, com o foco no campo;
    - “Excluir playlist…” abre `playlist-delete-dialog` com a pergunta “Excluir “Favoritas 日本 %2”?”, o foco em Cancelar e o confirmar DangerFilled “Excluir playlist”;
    - com a fila vazia, “Adicionar faixas da fila” fica desabilitado.
  - `test_nameDialogStaysOpenUntilTheBindingAccepts`: com `createPlaylist` recusando, o diálogo continua aberto com “Não foi possível fazer essa alteração. Confira o nome e tente novamente.”. Aceitando, fecha e o foco volta a `playlist-create`;
  - `test_entriesAreOneTabStopWithArrows`:
    - Tab de `playlist-more` foca `playlist-entries`, com a linha 0 atual, anel e `cursorFocused`;
    - ↓, End, Home e PageDown movem a linha atual;
    - ↑, ↓, ⋯ e Localizar da linha têm `activeFocusOnTab` falso;
    - o Tab seguinte sai da página.
  - `test_entriesShowTagTitlesAndMissingFiles`: a faixa que a Biblioteca falsa conhece mostra o título e o artista dela. A desconhecida mostra o nome do arquivo. A indisponível mostra “Arquivo não encontrado · …” em Aviso e “Localizar”, que chama `requestReplaceFile` com a ocorrência dela;
  - `test_trackMenuFollowsTheSpecTable`:
    - o botão direito na linha 2 abre `playlist-track-menu` com o título dela, e a linha 2 vira a atual;
    - com Tocar agora e Adicionar à fila ainda ocultos, os itens visíveis seguem a ordem da tabela, sem separador sobrando no topo;
    - “Mover para cima” fica desabilitado na primeira linha;
    - “Remover da playlist” (`minus`, perigo) chama `removeEntry` com o id da ocorrência;
    - a tecla Menu e Shift+F10 abrem o menu da linha atual com o foco no primeiro item habilitado; Esc fecha só o menu e o foco volta à lista;
    - Ctrl+Shift+F10 não abre o menu.
  - `test_duplicateEntriesUseStableIdentityForMoveAndRemove` (reforçado): ↑ e ↓ da linha e os itens do menu agem na ocorrência certa entre duplicatas.
  - `test_movingAnEntryKeepsItCurrentAndFocused`: com 30 entradas, a 20 atual e a lista rolada até ela:
    - “Mover para cima” pelo menu, seguido de uma republicação com a ordem nova, deixa a mesma entrada atual na 19;
    - o mesmo objeto de delegado continua em `playlist-entry-<id>`, com o foco na lista;
    - outra playlist volta a lista ao topo.
  - `test_trackMenuClosesWhenItsEntryLeaves`: com o menu da entrada X aberto, remover X por fora fecha o menu, e `playlist-track-menu-remove.triggered()` depois disso não chama nada. Trocar a playlist selecionada também fecha.
  - `test_recoveryNoticeOffersRetryAndMore`:
    - com `canRetrySave`, `playlists-recovery` é Error, com o texto do binding e o primário “Tentar salvar novamente”;
    - o ⋯ abre “Recarregar do disco” (chama `discardPending`) e “Descartar alterações…”, que abre `playlist-discard-dialog` depois do `closed`, com “Descartar alterações?” e o botão “Descartar alterações”;
    - sem catálogo, o primário é “Tentar carregar novamente”.
  - `test_failedPlaylistSaveBlocksExitAndOpensRecovery` e `test_playlistSaveFailureDuringExitRestoresRecovery` passam a esperar o foco em `playlists-recovery-primary`.
  - `test_trackMenuOwnsItsKeys`, no molde de `tst_aurora_composition::test_homeMenusOwnTheirKeys`: com o menu aberto, Espaço, M, F1, F2, Shift+→ e Ctrl+L não mudam reprodução, mudo, modos, faixa nem a gaveta. Esc não fecha a página.
  - `test_minimumWindowKeepsEveryPlaylistActionReachable` (substitui `test_minimumWindowKeepsMainActionsVisible`), a 720×520:
    - a lista mede 200 px;
    - os quatro botões do cartão ficam dentro do cartão, sem se sobrepor (quebram linha);
    - o nome de 200 caracteres é cortado e continua inteiro no `Accessible.name`;
    - Tab de `playlist-save-queue` até `playlist-entries` deixa cada controle focado inteiro, com o anel, dentro de `page-viewport` e acima de `player-footer`.
  - `test_keyboardSelectsOffscreenPlaylistAndEntryBeforeInvokingRowAction`: a ordem de Tab passa a ser `playlist-save-queue`, `playlist-create`, `playlists-list`, `playlist-room-visibility`, `playlist-enqueue`, `playlist-add-files`, `playlist-more` e `playlist-entries`. A ação da linha é feita pelo menu.

  Em `tst_aurora_pages.qml`:
  - a linha `playlists` de `test_pagesUseTheEditorialHeaderWithoutACard` ganha `close: ""`. Com `close` vazio, o teste verifica que `findChild(panel, "playlists-close")` é `null`;
  - `test_playlistsShowAChooserAndADetailHeader` passa a esperar “1 faixa”, `playlist-create.primary` e `playlist-enqueue` Tonal. O primário do cartão (`playlist-play`) entra na tarefa 7;
  - a linha `playlists` de `test_pageResizeKeepsTheSameFocusedActionVisible` usa `playlist-create`, e a `recovery-with-lyrics` usa `playlists-recovery-primary`.

  Em `tst_aurora_navigation.qml`, o caso `playlists` ganha `stops: ["playlist-save-queue", "playlist-create", "playlists-list"]`.

  `tst_playlist_page_lifecycle.qml` continua com os mesmos asserts. Se um id mudar, troque o id, não o assert.

  Em `tst_color_contrast.qml`, `test_playlistContrast` (claro e escuro):
  - o nome selecionado em `accentColor` sobre `selectionColor` com 4,5:1;
  - “na sala” e a contagem com 4,5:1 sobre `canvasColor`;
  - o aviso de arquivo ausente com 4,5:1 sobre `surfaceColor` e `hoverColor`;
  - os ícones ↑ ↓ ⋯ com 3:1 sobre `hoverColor`.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”:
  - `auroraContent` carrega o conteúdo novo, e a raiz soma os menus e diálogos Aurora a `blockingUiOpen`;
  - `trackCount` vira função nos dois ramos, e o `.ts` ganha o plural;
  - `Main.qml` passa `compact: window.width <= window.uiContract.compactWidth`, `library: window.library` e `roomGuest: window.roomGuest`;
  - no guia de uso (`docs/user-guide.md:5-11`), troque os dois primeiros parágrafos e o último:
    - **Salvar fila como playlist…** e **Nova playlist** no cabeçalho;
    - **Adicionar arquivos…** e o ⋯ do cartão (**Adicionar faixas da fila**, **Renomear…**, **Excluir playlist…**);
    - ↑, ↓ e ⋯ na faixa, e **Localizar** no arquivo ausente;
    - o teclado da lista de faixas (uma parada, setas, tecla `Menu` e `Shift+F10`);
    - o aviso de recuperação com **Tentar salvar novamente** e, no ⋯, **Recarregar do disco** e **Descartar alterações…**;
  - em `docs/playlists.md`, atualize os nomes das ações em `:9-44` (sem tocar as seções históricas de evidência, `:85` em diante).
- [ ] **Passo 4: ver passar:**
  - `tst_playlists`, `tst_playlists_fixture`, `tst_playlist_page_lifecycle`, `tst_aurora_pages`, `tst_aurora_navigation` e `tst_aurora_menus` (sem edição);
  - `tst_color_contrast`, função a função se o arquivo abortar (ver tarefa 8);
  - o contrato `rc_music.ui.contract`.
- [ ] **Passo 5: commit** `feat: redesenha a página Playlists`

### Task 7: Tocar agora na página

**Arquivos:**
- Modificar:
  - `src/ui/qml/PlaylistsPanel.qml`, `src/ui/qml/PlaylistMenu.qml` e `src/ui/qml/PlaylistTrackMenu.qml` (mostrar os itens Tocar agora e Adicionar à fila da faixa);
  - `src/ui/qml/PlaylistEntryRow.qml` (descrição `rowHint`);
  - `docs/user-guide.md` (`:11`), `docs/playlists.md` (`:24`).
- Testes: `tests/ui/quick/tst_playlists.qml`, `tst_aurora_pages.qml`

**Interfaces:**
- Consome: `playPlaylistNow`, `playEntryNow` e `enqueueEntry` (tarefa 2); os menus e `entriesModel` (tarefa 6).
- Produz:
  - `PlaylistsPanel`: `function playPlaylist()`, `function playEntry(index: int)` e `function enqueueEntryAt(index: int)`, que conferem o alvo e chamam o binding;
  - `feedbackText`, `feedbackProblem`, `playlist-play` e os itens Tocar agora dos menus à vista;
  - a raiz expõe `playEnabled` (`!roomGuest && openingEnabled` e a playlist com faixas) para o botão e os menus.

O fake `playlistsBackend` ganha `playPlaylistNow`, `playEntryNow` e `enqueueEntry`, que registram em `calls` e devolvem `accept` (padrão `true`).

- [ ] **Passo 1: testes que falham** em `tst_playlists.qml`:
  - `test_playNowPlaysTheWholePlaylist`:
    - `playlist-play` é Primary, ícone `play`, “Tocar agora”, com o nome “Tocar a playlist Favoritas 日本 %2 agora”;
    - o clique chama `playPlaylistNow` com o id selecionado, e nenhum retorno aparece;
    - com `accept = false`, `playlists-feedback` mostra “Não foi possível tocar agora. Tente novamente.” em `errorColor`;
    - numa playlist vazia, o botão fica desabilitado.
  - `test_enterAndDoubleClickPlayTheEntryNow`: com a lista focada e ↓, Enter chama `playEntryNow` com a ocorrência da linha 1. O clique duplo na linha 3 chama com a da 3. A linha atual e o foco ficam;
  - `test_trackMenuPlaysOrEnqueuesTheEntry`:
    - o menu da linha 2 começa por “Tocar agora” (`play`, nome “Tocar Faixa agora”) e “Adicionar à fila” (`plus`, descrição “Entra no fim da fila.”);
    - “Adicionar à fila” chama `enqueueEntry` e mostra ““Faixa” foi para o fim da fila.” em `successColor`.
  - `test_missingEntryCannotPlay`: na faixa indisponível, Enter e o clique duplo não chamam nada, e os dois itens ficam desabilitados com a descrição “Arquivo não encontrado. Localize o arquivo para tocar a faixa.”. “Localizar arquivo…” continua habilitado;
  - `test_playlistMenuPlaysToo`: `playlist-menu-play` chama `playPlaylistNow`; `playlist-menu-enqueue` chama `enqueuePlaylist`;
  - `test_roomGuestCannotPlayOrEnqueue`: com `shell.roomGuest` (sala falsa com `role === 2`):
    - `playlist-play`, `playlist-enqueue` e os quatro itens de tocar e enfileirar ficam desabilitados, com a descrição “Durante a sala você ouve a fila do anfitrião. A sua fila volta quando você sair.”;
    - Enter e o clique duplo não chamam nada;
    - “Remover da playlist” e “Renomear…” continuam habilitados.
  - `test_feedbackLeavesWithTheSelection`: o retorno some quando outra playlist é selecionada e quando a página fecha;
  - `test_playNowWorksWhileASaveRuns`: com `busy`, `playlist-play` e Enter continuam chamando o binding (as edições ficam desabilitadas, como hoje).

  Em `tst_aurora_pages.qml`, `test_playlistsShowAChooserAndADetailHeader` volta a exigir um primário no cartão: `playlist-play.primary`.

  Em `tst_playlists.qml`, `test_keyboardSelectsOffscreenPlaylistAndEntryBeforeInvokingRowAction` ganha `playlist-play` entre `playlist-room-visibility` e `playlist-enqueue` na ordem de Tab, e `test_minimumWindowKeepsEveryPlaylistActionReachable` passa a contar os quatro botões do cartão.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. A lista trata Enter e o clique duplo (o `activated` da linha). No guia de uso (`:11`), troque “Escolher a lista não inicia áudio; para tocar, use a fila do player.” por **Tocar agora**: a playlist entra logo depois da faixa atual e começa pela primeira, com **Aleatório** sorteando as seguintes. Diga também que Enter, o clique duplo e o menu de uma faixa tocam só ela, e que **Adicionar à fila** continua indo para o fim. Em `docs/playlists.md:24`, o mesmo, no lugar de “para tocar, escolha explicitamente uma ocorrência no player”.
- [ ] **Passo 4: ver passar** `tst_playlists`, `tst_aurora_pages`, `tst_aurora_navigation`, `rc_music.playlists.binding` e o contrato.
- [ ] **Passo 5: commit** `feat: toca agora a playlist e a faixa pela página Playlists`

### Task 8: capturas, documentação e validação da fatia

**Arquivos:**
- Modificar: `tests/ui/quick/tst_playlists.qml` (capturas), `docs/ui-tests.md`
- Capturas em `out/product/ui-redesign-captures/playlists` (não versionadas)

- [ ] **Passo 1: capturas.** Acrescente `test_playlistsCaptures`, a 1440×900 e 720×520, nos temas claro e escuro, com `RC_MUSIC_UI_ARTIFACT_DIR` e o `driver.artifactPath`, no molde de `tst_aurora_composition::test_menuCaptures`. As cenas são:
  - `playlist`: três playlists (uma “na sala”), o cartão com mosaico, uma faixa em hover com ↑ ↓ ⋯ e uma ausente com “Localizar”;
  - `menu`: o menu da faixa aberto pelo teclado;
  - `recovery`: o aviso de recuperação com o menu do ⋯ aberto;
  - `delete`: a confirmação de excluir.

  Os nomes ficam `aurora-playlists-<cena>-<largura>-<light|dark>.png`. Abra as 16 imagens e confira:
  - que batem com `playlists.mjs` e com “Faixa de uma playlist” de `menus.mjs`;
  - que nenhum texto fica cortado sem elipse nem sobreposto, e nada sai da janela a 720×520;
  - que o aviso de arquivo ausente e o botão de perigo aparecem na cor certa nos dois temas.
- [ ] **Passo 2: `docs/ui-tests.md`.** Acrescente a seção “Playlists (fatia 8)”, no formato de “Buscar (fatia 7)”, com:
  - os dois conteúdos exclusivos (`playlists-content`) e o teste do fixture;
  - os ids novos e os que saíram do Aurora (tarefa 6);
  - os arquivos novos `PlaylistsLegacyContent.qml`, `PlaylistMosaic.qml`, `PlaylistEntryRow.qml`, `PlaylistMenu.qml` e `PlaylistTrackMenu.qml`, mais os ícones `pencil`, `file-audio` e `list-plus`;
  - a ordem de Tab e o teclado das duas listas;
  - as duas tabelas de menu, a regra do convidado de sala e “Tocar agora” durante o salvamento;
  - o `ListModel` sincronizado por id, com o `move`, e o motivo;
  - a rolagem e a pasta das capturas.

  Na seção “Peças Aurora”, acrescente o ⋯ do `AuroraNotice` e o `closesOnConfirm` e o `confirmEnabled` dos diálogos às linhas de `tst_aurora_surfaces` e `tst_aurora_dialogs`.
- [ ] **Passo 3: validação da fatia:**
  - cada arquivo de `tests/ui/quick` num processo próprio, com `QT_FATAL_WARNINGS=1` (0 failed em cada). Rode também o `rc_music.ui.quick` de processo único uma vez;
  - registre, sem filtrar nem esconder: `tst_color_contrast` como arquivo inteiro e o `rc_music.ui.quick` de processo único podem abortar no aviso `AuroraInteraction: Cannot find member data`, que já existe no `main` (pendência do plano 6). Se `tst_color_contrast` abortar, rode-o função a função (`ColorContrast::test_<nome>`) e relate as duas coisas;
  - `rc_music.ui.contract`, `rc_music.ui.build-boundary`, `rc_music.ui.presenter`, `rc_music.playlists.binding`, `rc_music.playlists.restart`, `rc_music.playlists.store` e `rc_music.library.binding`;
  - os smokes `rc_music.process.combined-startup`, `error-recovery` e `tray-lifecycle`: a casca de produção carrega os arquivos novos sem aviso, e a saída com playlist pendente continua igual;
  - `all_qmllint`, onde só vale o aviso antigo de `ListeningRoomPanel.qml:37`.

  Relate à parte o que passou, o que falhou e o que ficou pendente. Registre como riscos residuais:
  - o sorteio com Aleatório só é coberto com o backend falso;
  - o seletor nativo de “Localizar” e “Adicionar arquivos…” continua simulado;
  - o leitor de tela real não foi usado.
- [ ] **Passo 4: commit** `test: grava as capturas das Playlists e documenta a fatia 8`

---

## Pendências de planos anteriores

Incluídas, porque são das Playlists ou de algo que uma tarefa delas já toca:
- **Plano 1, M6 (`AuroraNotice` sem ⋯):** a tarefa 4 cria o ⋯, e a recuperação das Playlists o usa. Atividade e Versões (fatias 9 e 12) só ligam `moreShown`.
- **Plano 2, páginas sem fechar e ordem de Tab:** a tarefa 6 tira `playlists-close` do Aurora e fixa as paradas em `tst_aurora_navigation` e `tst_aurora_pages`, sem enfraquecer os casos de Atividade e Configurações.
- **Plano 5, esperar `opened`:** `tst_playlists` troca as esperas por `visible` dos diálogos e menus por `opened` (a corrida entre `visible` e o clique). A parte de `tst_lyrics_variants` fica com a fatia 12.
- **Plano 6, menus:** abrir só por `openFrom`, a flag de teclado vinda do gatilho, o diálogo adiado para o `closed` e a reabertura num alvo novo (`test_trackMenuFollowsTheSpecTable`).
- **Plano 6, `createPlaylistWith` com o bloco repetido:** passo 6 da tarefa 3.
- **Plano 6, commits:** mudança de `src/` fica fora do commit `test:` da tarefa 8.
- **Plano 6, aborto `AuroraInteraction`:** registrado na validação da tarefa 8, sem filtro.
- **Plano 7, Shift+F10 com modificadores:** os gatilhos novos (as duas listas das Playlists) já exigem Shift exato, com teste. Os quatro lugares antigos ficam com a fatia 14.

Deixadas para os donos:
- a ação Tonal no aviso, M5 (fatia 13);
- o `errorText` da `AuroraTextArea` (fatia 9 ou letras);
- os Shift+F10 antigos, a grade da Biblioteca abrindo o menu do centro e os testes fracos do `AuroraMenu`, do `nextQueueTitle` e da Fila (fatia 14);
- o ⋯ do leitor de letras e `tst_lyrics_variants` (fatia 12);
- “Downloads” no guia de uso (fatia 9);
- as próximas edições de `tst_search` (dono da Buscar);
- a pergunta sobre “Letra encontrada no Letras” (mantenedor);
- os itens da passada de acessibilidade.

## Achados do rascunho

1. **O `PlaylistsPanel` também é o diálogo do fixture.** O spec trata Playlists como uma página Aurora, mas `Main.qml` usa o mesmo componente como `legacy-page-dialog` quando `usesFrozenFixture`. Nenhum teste congelado o toca, então o ramo não tinha cobertura. Proposta:
   - `PlaylistsLegacyContent.qml`, carregado só no fixture, por um `Loader` exclusivo;
   - um teste de caracterização (`tst_playlists_fixture.qml`) antes de mover;
   - os textos do anexo valem nos dois ramos.
2. **“Sem botão de fechar” × `tst_aurora_pages`.** O spec tira o fechar de todas as páginas, mas `test_pagesUseTheEditorialHeaderWithoutACard` e `test_pageResizeKeepsTheSameFocusedActionVisible` exigem `playlists-close`. Proposta: na linha `playlists`, verificar a ausência; Atividade e Configurações continuam exigindo o fechar até as fatias delas.
3. **Dados que o binding não tem.** O mosaico, o título com tags e “Arquivo não encontrado” precisam da Biblioteca, mas `PlaylistsBinding.entries` só tem o nome do arquivo e o caminho. Proposta:
   - `LibraryBinding::recordForPath`, pelo `id_by_path` que já existe, e `coverPaths` no binding das playlists;
   - a página junta os dois. Assim o binding das playlists não emite `changed` a cada mudança da Biblioteca, o que republicaria o catálogo para a sala (`room_binding.playlistsChanged`);
   - um arquivo que a Biblioteca não conhece conta como disponível.
4. **Menu da playlist.**
   - O spec lista no ⋯ do cartão só “Adicionar a fila atual, Renomear, Excluir playlist”;
   - a decisão 7 pede que o botão direito e o ⋯ ofereçam “Adicionar à fila”;
   - o mockup mostra só os três.

   Proposta: um menu só, aberto pelo ⋯ e pela linha da lista, que começa com Tocar agora e Adicionar à fila. Os dois repetem os botões, para que o botão direito na lista também os alcance.
5. **Menu da faixa.** O mockup de `playlists.mjs` mostra só Localizar e Remover; o spec e `menus.mjs` dão a lista completa. Proposta: a tabela do spec.
6. **Linha de faixa própria × peça 16.** O spec pede a linha de faixa compartilhada (`AuroraTrackRow`), mas as colunas dela são as da Biblioteca (álbum, duração, ▶ e + no hover), e a playlist precisa do número, do caminho, de ↑ ↓ e de “Localizar”. Proposta: `PlaylistEntryRow`, com as mesmas medidas, cores, anel e alto contraste da peça 16, sem estender a peça com modos.
7. **Primeira faixa que não abre.** Hoje, se o primeiro arquivo inserido falha, `playSourcesNow` devolve `false` com a playlist já na fila. O retorno “Tente novamente” duplicaria a playlist. Proposta: com vários caminhos, tocar o primeiro que abrir e marcar os outros indisponíveis; com um, nada muda. É uma leitura do “toca a primeira” do spec; confirme com o mantenedor.
8. **Decisão 15 já vale.** `advanceLocalOccurrence` sorteia entre as ocorrências não visitadas depois da atual, então “1ª, depois sorteio” sai do código de hoje. A tarefa 2 só fixa isso com sementes; nenhuma regra de sorteio muda.
9. **Tocar durante o salvamento.** `enqueuePlaylist` exige `editable()`, que cai durante qualquer salvamento ou edição pendente. Com a mesma regra, “Tocar agora” sumiria a cada edição. Proposta: as ações que só leem o catálogo confirmado exigem `allowed() && ready`, e “Adicionar à fila” da playlist passa à mesma regra.
10. **Textos fora do anexo.**
    - O aviso de `enqueuePlaylist` (`PlaylistsBinding.cpp:474-475`, “Faixas adicionadas à fila. Escolha uma faixa para tocar.”) não está no anexo, e a segunda frase deixa de valer com “Tocar agora”. Proposta: manter nesta fatia e pedir ao mantenedor um texto, por exemplo “As faixas de “%1” foram para o fim da fila.”.
    - “na sala”, “Renomear…” e “Excluir playlist…” não estão no anexo. As reticências seguem o glossário (abrem diálogo); o mockup não as tem.
    - “Nova playlist” no cabeçalho fica sem reticências, como o anexo, embora o item da Biblioteca diga “Nova playlist…”.
11. **“Adicionar a fila atual” × “Adicionar faixas da fila”.** O spec e o mockup dizem a primeira; o anexo aprovado, a segunda. Proposta: o anexo.
12. **Corpo de excluir.** O mockup mostra outra frase que a de `deleteAdvice`. Proposta: o anexo (`:39` proposto), com a pergunta nomeando a playlist.
13. **Plural no `.ts`.** O anexo 3.2 escreve a fonte como “%n faixas”, e as entradas de hoje usam o singular (“%n faixa”). Proposta: o singular, com o comentário do anexo, como `NavigationText` e `QueueText`. Os testes de n ≥ 2 continuam valendo, e um caso de n = 1 entra na tarefa 6.
14. **Pino do anexo para `remove`.** `tst_empty_shell.qml:513` lê o “Remover” do `QueueText` (a barra da fila), não o das playlists. Proposta: não editar esse teste congelado; o pino novo entra em `test_trackMenuFollowsTheSpecTable`.
15. **Linha do anexo deslocada.** O anexo cita `PlaylistsBinding.cpp:492` para “Edição descartada…”; no `main` atual o texto está em `:503`, e os de `:109` e `:111` ocupam várias linhas. A tabela usa as linhas de hoje.
16. **Convidado de sala.** A regra das fatias anteriores (`menusEnabled: !window.roomGuest`) tiraria do convidado o menu da faixa, mas esse menu também edita a playlist, que é dele. A Biblioteca não desabilita “Tocar agora” para o convidado: só mostra a falha depois. Proposta: aqui, menus para o convidado com as ações de fila desabilitadas e o motivo `QueueText.guestLocalQueueHeld`. Fica para a passada de acessibilidade decidir se a Biblioteca segue o mesmo.
17. **Duas listas com rolagem própria.** “Rolagem única” proíbe lista que rola dentro de página que rola, mas 128 playlists e 10 000 faixas não cabem sem rolar. Proposta: a página não rola (como a Buscar), e a lista de playlists e a de faixas rolam lado a lado. Só quando a parte fixa não cabe o `PageSurface` rola.
18. **Clique duplo na playlist.** A decisão 7 faz o clique duplo tocar “a obra”. Na lista de playlists, Enter e Espaço continuam selecionando, porque o teclado precisa disso. Proposta: não dar clique duplo à linha da lista nesta fatia, para que um clique a mais não toque uma playlist inteira sem querer. Confirme com o mantenedor.
19. **Sem atalhos de fila.** O spec mantém Alt+↑/↓ e Delete só na fila. As faixas da playlist ficam com o teclado pelo menu (tecla Menu e Shift+F10), como a Biblioteca.
