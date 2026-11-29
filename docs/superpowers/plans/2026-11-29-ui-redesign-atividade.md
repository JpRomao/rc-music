# Redesenho da interface, fatia 9: Atividade — plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para executar este plano tarefa por tarefa. Os passos usam caixas (`- [ ]`) para acompanhamento.

**Objetivo:** dar à página Atividade do modo Aurora o desenho aprovado:
- cabeçalho editorial sem botão de fechar, com “Abrir pasta de downloads” (tonal);
- a pilha de botões de largura inteira do topo vira **um** aviso, que só aparece quando há algo a fazer. A ação principal fica no aviso, e as outras no ⋯ dele;
- filtros num seletor segmentado, com “Arquivar encerrados” (discreto) ao lado;
- cada download vira um cartão: ícone de estado num círculo, título com serifa, linha de estado (erro em Erro), chips de destino, barra de 4 px quando ativo, **uma** ação principal por estado e ⋯ com o resto;
- confirmações e “Informações do download” sobre as peças de diálogo;
- os textos revisados da área (anexo `DownloadText.qml`, `DownloadJobsModel.cpp`, `DownloadApplicationBinding.cpp`, `BrowserMediaPanel.cpp` e 4.5).

**Arquitetura:**
- **C++:** só textos (`DownloadJobsModel`, `DownloadApplicationBinding`, `BrowserMediaPanel`). Nenhum papel, sinal ou regra de capacidade muda: o modelo já publica `canCancel`, `canRetryImport`, `canRetryDownload`, `canReviewFiles`, `canDiscardPartials`, `canValidateMedia`, `canReleaseValidation`, `canImportRecovered` e os estados de revisão e de validação.
- **Peças:**
  - `AuroraConfirmDialog` ganha `cancelText` (para “Voltar”);
  - `AuroraIconCircle` ganha `diameter` e `iconSize` (o cartão usa 40 px e 20 px);
  - `AuroraTextArea` ganha `readOnly` e `wraps` (texto das informações);
  - entram três ícones novos;
  - são novos, só da Atividade: `DownloadCard.qml`, `DownloadMenu.qml` e `DownloadInformationDialog.qml`.
- **Página:** `DownloadsPanel.qml` atende os dois modos, como o `PlaylistsPanel` da fatia 8. O conteúdo de hoje sai, sem mudança de desenho, para `DownloadsLegacyContent.qml`, carregado só no fixture (`!embedded`). O conteúdo Aurora (`DownloadsAuroraContent.qml`) só é carregado com `embedded`, por um `Loader` exclusivo. A raiz guarda o estado de consentimento (tokens, donos, identidade da linha) e as regras.
- **Casca:** `Main.qml` passa `compact` à página. `blockingUiOpen` passa a cobrir os menus e diálogos Aurora.

**Stack:** C++20, Qt 6.11.2 Quick/QML com estilo Basic, Qt Test e Qt Quick Test, CMake/Ninja.

**Spec:** [2026-11-22-ui-redesign-design.md](../specs/2026-11-22-ui-redesign-design.md). Seções usadas:
- “Peças” 5 (segmentado, “filtros da Atividade”), 9 (chips, “destinos do download”), 12 (diálogos; substitui `DownloadConfirmation` no Aurora) e 14 (aviso);
- “Casca › Páginas” (sem botão de fechar, Esc mantido, rolagem única) e “Telas › Atividade” (`:295-305`);
- “Comportamento novo” 5 (itens condicionais só quando valem) e 8 (os botões de cada download vão ao ⋯ do cartão);
- “Acessibilidade” (movimento reduzido: a barra indeterminada continua desligada), “Testes e validação” (o aviso único da Atividade) e “Ordem das fatias” (fatia 9).

O anexo de textos é o [2026-11-22-ui-redesign-copy.md](../specs/2026-11-22-ui-redesign-copy.md), seções `DownloadText.qml`, `DownloadJobsModel.cpp`, `DownloadApplicationBinding.cpp`, `BrowserMediaPanel.cpp` (só as linhas da Atividade), 3.1 (“Nada foi apagado”, “adicionar à fila”), 4.5 e o glossário (“Atividade”, “download”, “pedido”, “fila”, reticências). Achados 9, 10 e 30 do anexo.

Os mockups aprovados ficam em `out/product/ui-redesign-mockups-20261122/gerador/` (no checkout principal):
- `playlists.mjs`, `:82-131`: a página Atividade (`playlists-atividade-v2.html`, SHA `6a013c9d…` na tabela do spec);
- `kit.mjs`: mapa de ícones;
- `decisoes.md`, item 14 (páginas sem fechar).

O formato e as convenções vêm dos planos [7](2026-11-28-ui-redesign-buscar.md) e [8](2026-11-28-ui-redesign-playlists.md).

## Restrições globais

As mesmas do [plano 8](2026-11-28-ui-redesign-playlists.md) (“Restrições globais”), que repetem as dos planos 2 a 7, com estes ajustes:

- **Fixture M0 intacto:**
  - o `DownloadsPanel` atende os dois modos. Em `Main.qml` ele é `embedded: window.inlinePages`, e no fixture abre como o diálogo `legacy-page-dialog` do `PageSurface`;
  - o desenho de hoje fica, sem mudança visual, em `DownloadsLegacyContent.qml`, que só é carregado com `!embedded`. O conteúdo Aurora só é carregado com `embedded`;
  - os ids que os dois conteúdos repetem (`downloads-open-folder`, `downloads-filters`, `downloads-list`, `downloads-archive`, `download-status`, `download-progress`, `download-information-dialog`, `download-information-text`, `download-copy-information`, `download-import-confirmation`, `downloads-discard-confirmation` e outros) nunca coexistem;
  - o ramo do fixture continua com `downloads-close`, a pilha de botões, os `RadioButton` de filtro, as linhas com todos os botões e o `DownloadConfirmation`. Os textos que o anexo troca valem nos dois ramos;
  - `rc_music.ui.download-binding` (`DownloadApplicationBindingTests.cpp:405-480`) usa o presenter congelado e dirige o ramo do fixture (`downloads`, `downloads-panel`, `download-information`, `download-information-dialog`, `download-information-text`, `download-copy-information`, `download-retry`). Ele passa **sem edição** de ids; só os pinos de texto do anexo mudam;
  - passam **sem edição**: `tst_empty_shell`, `tst_high_contrast`, `tst_lifecycle`, `tst_lifecycle_transitions`, `tst_keyboard_shortcuts`, `tst_keyboard_exit`, `tst_keyboard_full_journey`, `tst_aurora_shell`, `tst_lyrics_reader` e os casos com `testPlayerPresenter` de `tst_preferences` e `tst_accessibility_*`. Só `tst_preferences` cita downloads, e só na seção de preferências, que esta fatia não toca. Se um deles precisar mudar, pare: é sinal de que o ramo congelado foi tocado.
- **Texto visível** só em `*Text.qml`, com `qsTr`.
  - O scanner (`tests/ui/qtest/ShellUiContractTests.cpp`, ctest `rc_music.ui.contract`) recusa literais em qualquer outro lugar, inclusive em comentários; strings entre aspas em comentário também falham. Aceita literais só em `objectName`, `iconName`, `controlId`, `trailingIconName` e `leadingIconName`.
  - Nada de ternário com literais: escolhas de texto viram funções no catálogo (`DownloadText.primaryText(kind)`, `stateIcon` etc.).
  - `"transparent"` só direto em `color:` ou `border.color:`.
  - Duas lacunas no mesmo texto se preenchem numa passada só, com `NavigationText.fillTwo`, nunca `.arg(a).arg(b)`. Uma lacuna só usa `.arg()`.
- **Traduções:** o `.ts` é curado à mão e só guarda plurais. Esta fatia cria um plural: `lyricsToReview`. Acrescente à mão o contexto `DownloadText` a `src/ui/translations/music-player_pt_BR.ts`, em ordem alfabética de contexto:
  - fonte `%n faixa baixada tem letra para revisar` e comentário `Faixas baixadas com letra para revisar`;
  - formas `%n faixa baixada tem letra para revisar` e `%n faixas baixadas têm letra para revisar`, no molde de `PlaylistsText`.

  Nunca rode o alvo `m0_qt_shell_ui_lupdate` nem `develop.ps1 format -Apply`. Formate só os arquivos tocados, com `qmlformat` ou `clang-format`.
- **Fontes:** todo `Text` novo define família e tamanho com tokens do contrato.
- **Foco (fatos medidos no Qt 6.11.2):**
  - um popup é uma cerca de Tab;
  - o foco volta no `closed`, não no `aboutToHide`, por isso um item de menu que abre diálogo adia a abertura para o `closed` do menu;
  - um `Dialog` Basic precisa de `header: null`;
  - `CloseOnEscape` engole os atalhos da janela;
  - listas virtualizadas com foco usam `cacheBuffer: 0`;
  - um `ScrollView` com `clip` corta também o anel de foco: o anel do cartão fica dentro do delegado;
  - `KeyNavigation` é recíproco: use os relés `focus-relay-before` e `focus-relay-after` de hoje, nunca aponte de item oculto para item de fora.
- **Menus:**
  - abrem só por `AuroraMenu.openFrom`, ancorados no cartão ou no botão que os abriu;
  - a flag de teclado vem do gatilho: a tecla Menu e Shift+F10 contam como teclado, e o botão direito não;
  - Shift+F10 exige `event.modifiers === Qt.ShiftModifier` exato;
  - um item que abre diálogo do app (“Encerrar recuperação…”, “Informações do download”, “Sair sem salvar o histórico…”) adia a abertura para o `closed` do menu;
  - “Revisar letras” no ⋯ do aviso abre o `lyricsDialog` de hoje, também depois do `closed`.
- **Testes Quick:**
  - rodam com `QT_FATAL_WARNINGS=1`;
  - sem esperas de tempo novas: use `tryVerify`, `tryCompare` e `waitForPolish`. Antes de clicar num menu ou diálogo, espere `opened`, não `visible`;
  - nenhum teste toca som nem rede: a página usa o binding falso e o `ListModel` de jobs de `tst_downloads.qml`;
  - para rodar uma só função, use o nome do `TestCase` do arquivo como prefixo (`OptionalDownloads::test_x` em `tst_downloads.qml`; confira o `name:` de cada arquivo).
- **TDD:** esta fatia não muda regra de negócio: as capacidades, os tokens e os estados vêm do C++ de hoje. As mudanças de comportamento da UI são a ação principal por estado, o menu do cartão, o aviso único e as ordens de Tab. Cada uma começa por um teste que falha. Troca de texto troca o pino com a mesma força e, onde o anexo diz “—”, cria o pino.
- **Arquivos QML novos** entram em `cmake/RcMusicUi.cmake`, ao lado de `DownloadText.qml` (`:202`): `DownloadsLegacyContent.qml`, `DownloadsAuroraContent.qml`, `DownloadCard.qml`, `DownloadMenu.qml` e `DownloadInformationDialog.qml`. Os ícones entram sozinhos pelo `file(GLOB … assets/icons/*.svg)`.
- **Ícones:** três novos, do Phosphor regular (`phosphor-icons/core`, commit `2b75f3ad12b420c9504ef05df8d2564a28f8500e`), no formato de `assets/icons/external.svg` (`viewBox="0 0 256 256"`, `fill="currentColor"`):
  - `hourglass.svg` (`hourglass-medium`);
  - `clock.svg` (`clock`);
  - `copy.svg` (`copy`).

  O aviso em `packaging/windows/notices/phosphor/` já cobre o conjunto. Os outros já existem: `activity` (o `download-simple`), `warning`, `warning-circle`, `check`, `check-circle`, `close`, `retry`, `plus`, `more`, `info`, `file-audio`, `folder-open`, `trash`, `lyrics`.
- **Escopo:** nenhuma chamada de rede nova, nenhum serviço novo. Os formatos do checkpoint e do histórico de downloads não mudam. Os popups das extensões (`extensions/chromium/*/popup.html`) ficam fora (ver “Achados”, 10).
- **Sem dependência nova e sem telemetria.**
- **Commits:**
  - pequenos e atômicos, em Conventional Commits no imperativo em português, terminando com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`;
  - a documentação muda no mesmo commit da mudança que a afeta;
  - mudança de `src/` nunca vai num commit `test:`.
- **Capturas:** confira cada uma a olho, nos dois tamanhos e nos dois temas, antes de dar a tarefa por pronta.

### Comandos

Ambiente: `QT_QPA_PLATFORM=offscreen`, `QSG_RHI_BACKEND=software`, `QT_QUICK_CONTROLS_STYLE=Basic` e `QT_FATAL_WARNINGS=1`.

Dois diretórios de build, relativos à worktree:
- `$b='out/product/tests'`: o de sempre. Tem os testes Quick, o contrato, o presenter e os smokes de processo. **Não** tem os testes de download (os opcionais estão desligados no cache).
- `$d='out/product/atividade-downloads'`: novo, só para esta fatia. Configure-o uma vez, antes da tarefa 1, com os mesmos `-D` de `$b` (confira em `$b/CMakeCache.txt`) mais `-DRC_MUSIC_BUILD_BROWSER_INTEGRATION=ON -DRC_MUSIC_BUILD_DOWNLOADS=ON -DRC_MUSIC_BUILD_DOWNLOAD_PERSISTENCE=ON -DRC_MUSIC_BUILD_DOWNLOAD_NETWORK=ON -DRC_MUSIC_BUILD_EMBEDDED_BROWSER=ON`, e os dois caches de FFmpeg da receita de `docs/download-conversion.md:243` (`RC_MUSIC_DOWNLOAD_TEST_FFMPEG` e `RC_MUSIC_DOWNLOAD_TEST_FFPROBE`). As variáveis de Qt, Catch2 e Ninja são as de `docs/browser-extension.md:131-135`.

  Antes do primeiro Red, `ctest --test-dir $d -N -R '<regex de Downloads abaixo>'` tem de listar os sete testes da linha “Downloads”. O que não aparecer (por exemplo, o navegador embutido sem o SDK do WebView2) fica registrado como **não executado**, com o motivo, e nunca conta como aprovado.

| Para | Comando | Passou quando |
|---|---|---|
| Compilar os testes Quick | `cmake --build $b --target rc_music_ui_quick_tests rc_music_ui_contract_tests` | sem erro |
| Um arquivo Quick | `& "$b/tests/ui/rc_music_ui_quick_tests.exe" -input tests/ui/quick/<arquivo>.qml -import "$b/tests/ui/qml" -o -,txt` | `Totals: N passed, 0 failed` |
| Uma função Quick | o mesmo, com `OptionalDownloads::test_<nome>` no fim | `Totals: 1 passed, 0 failed` |
| Contrato de UI | `ctest --test-dir $b -R '^rc_music\.ui\.contract$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Compilar os de download | `cmake --build $d --target rc_music_DownloadJobsModel_tests rc_music_ui_download_binding_tests rc_music_ui_download_recovery_review_tests rc_music_ui_download_recovery_validation_tests rc_music_BrowserMediaPanel_tests rc_music_test_shell` (confira os nomes com `ctest -N -V`) | sem erro |
| Downloads | `ctest --test-dir $d -R '^rc_music\.(browser\.DownloadJobsModel\|ui\.download-(binding\|recovery-review\|recovery-validation\|import)\|embedded-browser\.BrowserMediaPanel\|process\.downloads-composition)$' --output-on-failure --no-tests=error` | `100% tests passed`, 7 testes |
| Busca online | `ctest --test-dir $b -R '^rc_music\.online-search\.binding$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Smokes de processo | `ctest --test-dir $b -R '^rc_music\.process\.(combined-startup\|error-recovery\|tray-lifecycle)$' --output-on-failure --no-tests=error` | `100% tests passed` |

Antes de qualquer smoke de processo, recompile `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests` no diretório usado: um executável velho deu verde falso na fatia 8.

A validação completa roda uma vez, na tarefa 7.

## Foco da revisão

1. **O ramo do fixture muda sem querer.** O `DownloadsPanel` é também o diálogo do fixture, e `rc_music.ui.download-binding` o dirige por id. Esperado: o mesmo desenho, os mesmos ids e o mesmo foco no fixture; só os textos do anexo mudam. Testes: tarefa 3, `tst_downloads_fixture.qml` (verde antes e depois de mover) e `rc_music.ui.download-binding` sem edição de ids.
2. **O download muda com um menu ou um diálogo aberto.** O item sai da lista, muda de estado, é arquivado, ou o binding troca o token de consentimento.
   - Esperado: o menu do cartão fecha quando o download sai ou perde a ação; um gatilho atrasado não age em outro download; o confirmar de um diálogo cai (`confirmEnabled: false`) quando o token deixa de valer, como hoje.
   - Testes: tarefa 5, `test_cardMenuClosesWhenItsDownloadLeaves`; tarefa 6, `test_confirmationsFollowTheirDownloadAndToken`.
3. **Ação principal errada para o estado.** Um cartão mostra duas ações, uma ação que o modelo não permite, ou nenhuma quando há uma. Esperado: a ordem da tabela “Ação principal” (Cancelar, Tentar novamente, Adicionar à fila, Adicionar à fila…, Verificar arquivos), e o resto no ⋯. Teste: tarefa 5, `test_primaryActionFollowsTheState_data`, com uma linha por estado e por combinação de capacidades.
4. **O aviso único esconde a saída.** Com o histórico sem salvar, a Atividade precisa oferecer “Tentar salvar o histórico novamente” e “Sair sem salvar o histórico…”, e `Main.revealDownloadFinalSaveFailure` precisa levar o foco até lá. Esperado: a prioridade da tabela do aviso; o resto no ⋯ do aviso; a letra para revisar nunca passa à frente de uma recuperação. Testes: tarefa 4, `test_attentionNoticeShowsTheMostUrgentAction_data` e `test_finalSaveFailureRevealsTheNotice`.
5. **Teclado e janela de 720×520.**
   - A lista é uma parada de Tab; o Tab seguinte alcança a ação principal e o ⋯ **do cartão atual**, e depois sai pela borda da página.
   - O cartão atual fica inteiro à vista, com o anel de 3 px sem corte.
   - O segmentado de cinco opções e “Arquivar encerrados” quebram linha em vez de sair da janela; o título longo é cortado com elipse e inteiro no nome acessível.
   - Esc fecha a página só quando nada bloqueia.
   - Testes: tarefa 5, `test_cardsAreOneTabStopWithTheirActions` e `test_minimumWindowKeepsTheActivityReachable`.

## Decisões deste plano

- **Escopo:** a fatia 9 do spec. Ficam fora:
  - o chip “Com letra”: o `DownloadJobSnapshot` não tem dado de letra (ver “Achados”, 4);
  - contar várias letras para revisar: o binding guarda um pedido por vez (ver “Achados”, 3);
  - os textos das extensões do navegador (ver “Achados”, 10);
  - qualquer mudança no `DownloadLyricsPanel`: a Atividade só muda de onde ele abre.
- **Dois conteúdos exclusivos:**
  - `DownloadsPanel` (o `PageSurface`) guarda o estado e as regras de hoje: os consentimentos de arquivar, descartar, adicionar e sair (dono e token), as informações (dono, `jobId`, texto, retorno da cópia), `rowIdentityCurrent`, `rowActionAllowed`, `jobFilter`, `jobMatchesFilter`, `emptyText`, os `request*`/`confirm*`/`invalidate*` e o `lyricsDialog`;
  - `contentItem` passa a ser um `Loader` (`downloads-content`) com `sourceComponent: root.embedded ? auroraContent : legacyContent`;
  - os dois conteúdos recebem `required property DownloadsPanel panel` e implementam a mesma interface: `readonly property ListView jobsList`, `readonly property bool blockingUiOpen`, `function focusInitial()`, `function focusAttention(): bool` e `function openDialog(kind: string, opener: Item)` / `closeDialog(kind: string)`, com `kind` entre `archive`, `import`, `discard`, `exit` e `information`;
  - as funções da raiz que hoje abrem um `Popup` passam a chamar `contentLoader.item.openDialog(...)`. `blockingUiOpen` lê `contentLoader.item.blockingUiOpen || lyricsDialog.visible`.
- **Sem botão de fechar no Aurora:** Esc continua fechando a página pelo `PageSurface` quando nada bloqueia. `downloads-close` fica só no fixture. Ao abrir, o foco vai a `focusInitial()`: `downloads-open-folder` se estiver habilitado, senão a ação principal do aviso, senão `downloads-filters`. Quando o botão com foco se desabilita, o foco passa ao próximo dessa mesma ordem (hoje vai a `downloads-close`).
- **Cabeçalho:** `PageHeader` com o eyebrow, o título e a descrição de hoje (`NavigationText.activityEyebrow`, `activity`, `activityDescription`). Na janela compacta, `titleOnly`, como Biblioteca e Playlists. À direita, `downloads-open-folder`: `AuroraButton` Tonal, ícone `folder-open`, “Abrir pasta de downloads”, com a regra de habilitação de hoje.
- **Linhas discretas sob o cabeçalho:**
  - `downloads-status` (o `statusText` do binding, em `textSecondaryColor`, anunciado com educação como hoje). Some quando o aviso mostra o mesmo texto;
  - `downloads-capacity` (o texto de capacidade de hoje, ver “Achados”, 11);
  - `downloads-folder-feedback` passa a `AuroraFeedback`, com o tom de hoje.
- **Aviso único (`downloads-attention`, `AuroraNotice`, `moreShown` quando o ⋯ tem itens):** substitui a pilha `downloads-lyrics`, `downloads-warning`, `downloads-retry-startup`, `downloads-renew-namespace`, `downloads-retry-admission`, `downloads-retry-final-save` e `downloads-close-without-save`. Aparece só quando há ao menos uma ação da tabela ou um `warningText`.

  | Prioridade | Quando | Ação principal (`downloads-attention-primary`) | Tom |
  |---|---|---|---|
  | 1 | `canRetryFinalSave` | `retryFinalSave` | Error |
  | 2 | `canRetryStartup` | `retryStartup` | Error |
  | 3 | `canRenewNamespace` | `recoverHistory` | Error |
  | 4 | `canRetryAdmission` | `retryAdmission` | Error |
  | 5 | `lyricsAvailable` | `reviewLyrics` (ou `lyricsBusy`, desabilitado), nome acessível `reviewLyricsName` | Info, ícone `lyrics` |
  | — | só `warningText` | nenhuma | Warning |

  - Título e texto: nas linhas 1 a 4 e na linha só de aviso, o título é o `statusText` do binding e o texto é o `warningText`. Na linha 5, o título é `lyricsToReview(1)` e o texto é o título da faixa (`lyrics.title`).
  - O ⋯ do aviso (`downloads-attention-more`) abre `downloads-attention-menu` (`AuroraMenu`) com as ações disponíveis que não são a principal, na ordem da tabela, mais `downloads-attention-menu-exit` (“Sair sem salvar o histórico…”, perigo) quando `canCloseWithoutSave`. Cada item chama a mesma função da raiz que o botão de hoje.
  - “Revisar letras” abre o `lyricsDialog` com `restoreFocusItem` no botão principal do aviso, ou em `downloads-attention-more` quando veio do menu.
  - `focusAttention()` foca `downloads-attention-primary` ou, sem ele, `downloads-attention-more`. `Main.revealDownloadFinalSaveFailure` passa a chamá-lo.
- **Barra de ferramentas (`downloads-toolbar`, `Flow`, para quebrar linha na janela compacta):**
  - `downloads-filters`: `AuroraSegmented`, `controlId: "downloads-filters"`, `label: filterChoice`, opções `filterAll`, `filterErrors`, `filterCompleted`, `filterQueued`, `filterActive` (“Todos”, “Com erro”, “Concluídos”, “Aguardando”, “Baixando”), `currentIndex: panel.jobFilter`. Uma parada de Tab; as setas movem. O mapa de estados por filtro é o `jobMatchesFilter` de hoje, sem mudança;
  - `downloads-archive`: `AuroraButton` Quiet compacto, ícone `check`, texto `archive` (“Arquivar encerrados”), ou `retryArchive` quando `canRetryArchive`, com as regras de hoje (`canPromptArchive` abre a confirmação; o outro chama a nova tentativa).
- **Lista (`downloads-list`, `ListView`):**
  - **uma** parada de Tab. ↑/↓ movem o cartão atual, Home/End vão às pontas, PageUp/PageDown andam uma tela. Enter não faz nada (para não cancelar um download por engano). Espaço, M, F1 e F2 continuam engolidos, como hoje;
  - o Tab seguinte, a partir da lista, foca a ação principal do cartão atual, depois o ⋯ dele, depois sai pelo relé. Shift+Tab faz o caminho inverso. Os botões dos outros cartões têm `activeFocusOnTab: false`;
  - a tecla Menu e Shift+F10 abrem o menu do cartão atual; o botão direito e o ⋯ abrem o do cartão clicado, que vira o atual;
  - `cacheBuffer: 0`, sem `reuseItems`, `spacing` de 8 px, `AccessibleScrollBar`;
  - sem itens no filtro, `downloads-empty` (`AuroraEmptyState`, ícone `activity`, título `emptyText()`), sem ações próprias.
- **Cartão (`DownloadCard`, `ItemDelegate`, medidas de `playlists.mjs:82-131`):**
  - fundo `surfaceColor`, raio 12, margens 14/12, espaço 8; o cartão atual da lista com foco tem o anel interno de 3 px e é o foco acessível (`cursorFocused`, `Accessible.focused`);
  - `download-state-icon`: `AuroraIconCircle` de 40 px, ícone de 20 px, pela tabela “Ícone de estado”;
  - `download-title`: `headingFontFamily`, `typeSubtitle` (17 px), uma linha, elipse à direita; o título inteiro vai ao `Accessible.name` do cartão;
  - `download-status` (12 px, `textSecondaryColor`), `download-error` (12 px, `errorColor`), `download-review-status` e `download-validation-status` com o texto e as regras de hoje;
  - `download-destinations`: `Flow` de `AuroraChip`, pela regra de hoje (`fileReady`, `queued`, `inLibrary` com `library.downloadJobs`): `mp3Ready`, `inQueue` e `inLibrary` em Success com `check`; `libraryPending` em Neutral com `clock`. O `Accessible.name` do `Flow` é o texto unido de hoje;
  - `download-progress`: 4 px, sobre `dividerColor`, visível só em `downloading`, `converting`, `publishing`, `cancelling` e `importing`. A varredura indeterminada continua ligada só com `!highContrast && panelTransitionMs > 0`;
  - `download-primary`: `AuroraButton` compacto, pela tabela “Ação principal”, com `Accessible.name` `DownloadText.actionName(título, texto)` (“%1: %2”). Some quando não há ação;
  - `download-more`: `AuroraIconButton` tonal de 32 px, ícone `more`, nome `ControlsText.moreActionsFor(título)`;
  - `download-retry-reason`: a descrição acessível de `download-primary` quando a ação é Tentar novamente e está desabilitada (`retryDownloadReason`);
  - alto contraste: contorno de 2 px em `textPrimaryColor`, sem sombra, seleção do sistema no cartão atual com foco.
- **Ícone de estado:**

  | Estado | Ícone | Cor |
  |---|---|---|
  | `queued` | `clock` | `textSecondaryColor` |
  | `downloading`, `publishing` | `activity` | `accentColor` |
  | `converting`, `importing`, `cancelling` | `hourglass` | `accentColor` |
  | `failed`, `import_failed` | `warning` | `errorColor` |
  | `interrupted` | `warning` | `warningColor` |
  | `completed`, `imported` | `check-circle` | `successColor` |
  | `cancelled` | `close` | `textSecondaryColor` |

  O mapa fica em `DownloadCard` como uma função de estado para `{icon, tone}`; os nomes de ícone são literais em `iconName`.
- **Ação principal (`download-primary`), primeira linha que vale:**

  | # | Quando | Texto | Tipo e ícone | Chama |
  |---|---|---|---|---|
  | 1 | `canCancel` | `cancel` (“Cancelar”) | Quiet | `cancelJob` |
  | 2 | estado `failed` | `retryDownload` (“Tentar novamente”), habilitado com `canRetryDownload` | Tonal, `retry` | `retryDownload` |
  | 3 | `canRetryImport` | `importRecovered` (“Adicionar à fila”) | Tonal, `plus` | `retryImport` |
  | 4 | `canImportRecovered` | `importRecoveredAction` (“Adicionar à fila…”) | Tonal, `plus` | abre a confirmação de adicionar |
  | 5 | `canReviewFiles` ou revisão em curso | `reviewFiles`, `reviewingFiles` (desabilitado) ou `reviewFilesAgain`, pela regra de hoje | Tonal, `check-circle` | `reviewFiles` |
  | 6 | outro caso | nenhuma | — | — |

  O anexo 4.5 dá Falhou, Baixado/falta adicionar, Interrompido, Ativo e Adicionado; as linhas 4 e 5 desdobram “Interrompido” (ver “Achados”, 13). Cada clique confere `rowActionAllowed` e a identidade da linha, como hoje.
- **Menu do cartão (`DownloadMenu`, `AuroraMenu`, `objectName` `download-menu`, `controlId: "download-menu"`, `title` = título do download):**

  | Id | Texto | Ícone | Visível quando | Habilitado |
  |---|---|---|---|---|
  | `download-menu-information` | Informações do download | `info` | sempre | sempre |
  | `download-menu-review` | o texto de revisão de hoje | `check-circle` | revisão vale e não é a principal | sem revisão em curso |
  | `download-menu-validate` | Validar MP3 | `file-audio` | `canValidateMedia` | `!validationBusy` |
  | `download-menu-release` | `releaseValidation` ou `cancelValidation`, pela regra de hoje | `close` | `canReleaseValidation` | sempre |
  | ─ | | | antes de um item de perigo | |
  | `download-menu-discard` | Encerrar recuperação… | `trash` (perigo) | `canDiscardPartials` | sempre |

  - Os itens condicionais só existem quando valem (comportamento 5); um separador nunca sobra no começo ou no fim.
  - Abre com `openFrom(card, list, card.width - menu.implicitWidth, card.height, keyboard)`.
  - O menu guarda `jobId` e `stateToken` (estado + capacidades) ao abrir. Todo `onTriggered` confere o próprio `enabled` e `panel.rowActionAllowed`. O menu fecha quando o download sai do filtro, muda de estado ou a página fecha.
- **Diálogos (todos com `header: null` e a volta do foco herdados do `AuroraDialog`):**
  - `downloads-archive-confirmation` (`AuroraConfirmDialog`, `controlId: "downloads-archive-confirmation"`): pergunta `archiveTitle`, consequência `archiveAdvice`, botão `confirmArchive`, Primary, `confirmEnabled` igual ao consentimento de arquivar vigente;
  - `download-import-confirmation` (`controlId: "download-import"`, ids `download-import-cancel` e `download-import-confirm`, como os testes de composição esperam): pergunta `importRecoveredTitle`, consequência `importRecoveredAdvice`, botão `importRecovered`, Primary;
  - `downloads-discard-confirmation` (`controlId: "download-discard"`, ids `download-discard-cancel` e `download-discard-confirm`): pergunta `discardTitle`, consequência `discardPartialsAdvice` ou `discardWithoutFilesAdvice`, botão `confirmDiscard`, `destructive`;
  - `downloads-exit-confirmation` (`controlId: "downloads-exit-confirmation"`): pergunta `closeWithoutSaveTitle`, consequência `closeWithoutSaveAdvice`, `cancelText: keepOpen` (“Voltar”), botão `closeWithoutSaveAction` (“Sair sem salvar”), `destructive`;
  - `download-information-dialog` (`DownloadInformationDialog`, `AuroraDialog`, `closable`, × com nome `closeInformation`):
    - título `information`;
    - `download-information-text`: `AuroraTextArea` com `readOnly`, `wraps`, `label: information`, 10 linhas visíveis, o texto do modelo; Ctrl+A e Ctrl+C funcionam;
    - `download-copy-feedback`: `AuroraFeedback` Success com `copied` ou Error com `copyFailed`;
    - ação `download-copy-information`: Tonal, ícone `copy`, `copyInformation`;
    - o texto acompanha o download enquanto aberto (`refreshInformation` de hoje) e o diálogo fecha quando o download sai.
  - Cada `confirmed` chama a função `confirm*` da raiz de hoje, que confere o token. O diálogo fecha sozinho (`closesOnConfirm` padrão), e o foco volta ao `opener`: o botão de origem ou, vindo de um menu, o ⋯ do cartão ou do aviso.
- **Textos:** o anexo prevalece sobre o spec e o mockup. Onde nenhum dos dois dá o texto, a fatia reusa o catálogo (`ControlsText.moreActionsFor`, `NavigationText.activity*`).

### Textos novos e trocados

Exatos. Um plural novo (`lyricsToReview`).

| Onde | Chave ou linha | Texto |
|---|---|---|
| `DownloadText.qml:4` | `archive` (troca) | `Arquivar encerrados` |
| `DownloadText.qml:5` | `archiveAdvice` (troca) | `Os downloads encerrados saem da lista. Os MP3, as letras salvas e a fila continuam como estão. O RC Music continua lembrando desses pedidos para não baixar o mesmo novamente.` |
| `DownloadText` | `archiveTitle` (novo, anexo 4.5) | `Arquivar downloads encerrados?` |
| `DownloadText.qml:9` | `closeWithoutSave` (troca, ver “Achados”, 6) | `Sair sem salvar o histórico…` |
| `DownloadText` | `closeWithoutSaveTitle` (novo, anexo 4.5) | `Sair sem salvar o histórico?` |
| `DownloadText` | `closeWithoutSaveAction` (novo, anexo 4.5) | `Sair sem salvar` |
| `DownloadText.qml:10` | `closeWithoutSaveAdvice` (troca) | `O histórico de downloads não foi salvo, e as últimas mudanças podem se perder. Nenhum arquivo será apagado.` |
| `DownloadText.qml:11` | `empty` (troca, ver “Achados”, 12) | `Nenhum download ainda.` |
| `DownloadText.qml:15` | `emptyQueued` (troca) | `Nenhum download aguardando.` |
| `DownloadText.qml:21` | `filterQueued` (troca) | `Aguardando` |
| `DownloadText.qml:29` | `discardPartialsAdvice` (troca) | `O RC Music confere os arquivos novamente e pode apagar os temporários deste download que ainda existirem. O MP3 final, se existir, continua. Depois de encerrar todos os itens, você pode arquivar o download.` |
| `DownloadText.qml:30` | `discardWithoutFilesAdvice` (troca) | `A verificação não encontrou os arquivos deste download. O RC Music confere mais uma vez antes de encerrar. Depois de encerrar todos os itens, você pode arquivar o download.` |
| `DownloadText` | `discardTitle` (novo, anexo 4.5) | `Encerrar a recuperação deste download?` |
| `DownloadText.qml:32` | `reviewingFiles` (troca) | `Verificando arquivos…` |
| `DownloadText.qml:33` | `reviewFilesAgain` (troca) | `Verificar novamente` |
| `DownloadText.qml:37` | `importRecoveredAdvice` (troca) | `O MP3 validado vai para a fila, sem começar a tocar. O arquivo continua onde está.` |
| `DownloadText` | `importRecoveredTitle` (novo, anexo 4.5) | `Adicionar à fila?` |
| `DownloadText` | `importRecoveredAction` (novo, spec) | `Adicionar à fila…` |
| `DownloadText.qml:38` | `retryAdmission` (troca) | `Tentar salvar o download novamente` |
| `DownloadText.qml:39` | `retryArchive` (troca) | `Tentar arquivar novamente` |
| `DownloadText.qml:41` | `retryImport` (troca) | `Tentar adicionar à fila novamente` |
| `DownloadText.qml:47` | `closeInformation` (troca) | `Fechar` |
| `DownloadText.qml:54` | `inQueue` (troca) | `Na fila` |
| `DownloadText.qml:56` | `libraryPending` (troca, ver “Achados”, 12) | `Ainda não está na biblioteca` |
| `DownloadText` | `lyricsToReview(count)` (função, anexo 4.5) | `qsTr("%n faixa baixada tem letra para revisar", "Faixas baixadas com letra para revisar", count)`: “1 faixa baixada tem letra para revisar”, “2 faixas baixadas têm letra para revisar” |
| `DownloadText` | `reviewLyricsName` (novo, anexo 4.5) | `Revisar letras das faixas baixadas` |
| `DownloadText` | `actionFor` (novo, anexo 4.5) | `%1: %2` |
| `DownloadText` | `actionName(title, action)` (função) | `fillTwo(actionFor, título, ação)` |

Textos do C++. As linhas são as do anexo, que valem no código de hoje (`DownloadJobsModel.cpp` não mudou desde `dd41755`); algumas frases ocupam duas linhas.

| Onde | Linha | Texto |
|---|---|---|
| `DownloadJobsModel.cpp` | `:57` (Queued) | `Aguardando` |
| | `:73` (ImportFailed) | `Baixado · falta adicionar à fila` |
| | `:75` (Interrupted) | `Interrompido · precisa de revisão` |
| | `:77` (Importing) | `Adicionando à fila…` |
| | `:79` (Imported) | `Adicionado à fila` |
| | `:89` | `Os downloads não estão disponíveis agora. Tente novamente mais tarde.` |
| | `:91` | `A conexão caiu. Confira a internet e escolha a mídia novamente.` |
| | `:93` | `O link expirou. Atualize a página e escolha a mídia novamente.` |
| | `:95-96` | `O RC Music bloqueou este download por segurança. Escolha outra mídia.` |
| | `:98-99` | `O site recusou o acesso ao áudio. O link pode ter expirado ou estar restrito; tente baixar novamente.` |
| | `:105-106` | `O download passou de um limite. Confira o tamanho da mídia ou arquive downloads encerrados.` |
| | `:110-111` | `Não foi possível salvar o arquivo. Confira o espaço livre e a permissão da pasta de downloads.` |
| | `:113` | `O MP3 está pronto, mas não entrou na fila. Tente adicionar novamente.` |
| | `:117` | `O arquivo baixado não passou na verificação. Escolha outra mídia.` |
| | `:134-135` | `O link da mídia não foi guardado depois que o RC Music reiniciou. Envie o item novamente pelo navegador.` |
| | `:139-141` | `Revise os arquivos deste download antes de baixar novamente. Depois, se precisar, envie o item novamente pelo navegador.` |
| | `:144-146` | `O MP3 já está pronto. Use “Tentar adicionar à fila novamente”; não é preciso baixar outra vez.` |
| | `:149-150` | `O histórico chegou a um limite. Arquive downloads encerrados antes de tentar novamente.` |
| | `:152-153` | `Espere as tarefas pendentes deste download terminarem para tentar novamente.` |
| | `:213` | `Arquivos parciais encontrados e mantidos. Não há áudio pronto para adicionar; escolha a mídia novamente se precisar.` |
| | `:222` | `Arquivo final encontrado, ainda não validado nem adicionado à fila. Nada foi alterado.` |
| | `:228` | `Os arquivos não batem com o histórico. Nada foi apagado; não use este resultado como um áudio validado. Você pode verificar novamente.` |
| | `:232`, `:280` | trocar “Tudo foi preservado” por `Nada foi apagado` (regra 3.1), o resto igual |
| | `:247` | `Nem todos os temporários foram apagados; parte pode ter sido removida. O MP3 final não é apagado. Verifique novamente antes de outra tentativa.` |
| | `:250` | `O descarte não foi registrado no histórico. Alguns temporários podem ter sido apagados; o MP3 final não é apagado. Não dá para garantir que o histórico foi salvo.` |
| | `:264` | `MP3 validado, mas ainda fora da fila. Quando terminar, use Liberar validação; isso não adiciona nem apaga o arquivo.` |
| | `:267` | `Validação liberada. O arquivo não foi adicionado à fila nem apagado.` |
| | `:269`, `:277`, `:297`, `:416` | trocar “Nada foi importado” por `Nada foi adicionado à fila` (regra 3.1), o resto igual |
| | `:376` | `Encerrando a recuperação. Os temporários deste download que ainda existirem podem ser apagados.` |
| | `:382` | trocar “Tudo foi preservado.” por `Nada foi apagado.` |
| | `:421` | `Liberando a validação e os arquivos…` |
| | `:425` | `Adicionando à fila…` |
| | `:427` | `Não foi possível confirmar que a faixa entrou na fila. Tente adicionar novamente; ela não será duplicada.` |
| | `:500` | `tentar adicionar à fila novamente` |
| `DownloadApplicationBinding.cpp` | `:209`, `:271` | `Escolha uma pasta deste computador em que o RC Music possa gravar, na mesma unidade da pasta de downloads padrão.` |
| | `:1480` | `As vagas para adicionar à fila continuam reservadas. Use Tentar salvar novamente no aviso sobre a sessão.` |
| | `:1490` | `Não foi possível confirmar a retomada. Tente novamente.` |
| | `:1493` | `Não foi possível salvar o pedido. O download só começa depois que ele for salvo.` |
| | `:1502` | `Não foi possível confirmar o arquivamento. A lista continua como estava.` |
| | `:1507` | `Feche e abra o RC Music novamente para conferir a fila. Tentar carregar o histórico não resolve isso. Nada foi apagado.` |
| | `:1510` | `Não foi possível conferir o histórico de downloads. Use Recuperar histórico para verificar novamente. Nada será apagado.` |
| | `:1513` | `O histórico de downloads não bate com o que entrou na fila. Nada foi apagado, mas novos downloads ficam bloqueados até esses históricos serem revisados.` |
| | `:1517` | `Não foi possível conferir o histórico. Nada foi apagado.` |
| | `:1528` (status) | `Não foi possível salvar o histórico` |
| | `:1529` | `Tente salvar novamente ou saia sem salvar o histórico.` |
| | `:1558` | trocar “Tudo foi preservado” por `Nada foi apagado` |
| | `:1563` | trocar “Nada foi importado” por `Nada foi adicionado à fila` |
| | `:1581` | `O histórico chegou ao limite de downloads. Arquive os encerrados para pedir novos.` |
| | `:1583` | `O histórico chegou ao limite de itens. Arquive os encerrados para pedir novos.` |
| | `:1586` | `O histórico chegou ao limite de dados. Arquive os encerrados para pedir novos.` |
| `BrowserMediaPanel.cpp` | `:319` | `Pedido aceito. Acompanhe em Atividade.` |
| | `:321` | `Os downloads estão ocupados agora. Confira a Atividade antes de tentar novamente.` |
| | `:324` | `Não foi possível aceitar a seleção. Confira as mídias e selecione novamente.` |
| | `:326` | `O pedido passou do limite de downloads. Confira a Atividade antes de tentar novamente.` |
| | `:328` | `Não foi possível confirmar o pedido. Confira a Atividade antes de tentar novamente.` |
| | `:371` (dica) | `Conferir novamente e enviar a seleção para download.` |

Reusados sem mudança:
- de `DownloadText`: `confirmArchive`, `cancel`, `keepOpen`, `confirmDiscard`, `cancelValidation`, `progress`, `discardPartials`, `reviewFiles`, `validateMedia`, `releaseValidation`, `importRecovered`, `retryFinalSave`, `retryDownload`, `information`, `copyInformation`, `copied`, `copyFailed`, `retryStartup`, `recoverHistory`, `lyricsBusy`, `reviewLyrics`, `openFolder`, `filterAll`, `filterErrors`, `filterCompleted`, `filterActive`, `filterChoice`, `emptyActive`, `emptyCompleted`, `emptyErrors`, `mp3Ready` e `inLibrary`;
- de outros catálogos: `NavigationText.activity`, `activityEyebrow`, `activityDescription` e `fillTwo`, `ControlsText.moreActions` e `moreActionsFor`.

`close` (“Fechar downloads”), `title` (“Downloads”) e `cancelDiscard` ficam para o ramo do fixture. A capacidade (`DownloadApplicationBinding.cpp:1572`) não está no anexo e não muda (ver “Achados”, 11). As linhas `:64`, `:68` e `:398` de `BrowserMediaPanel.cpp` são da Navegar e ficam com ela. `SearchText.qml:21` (`requestedName`) já diz “%1 já está na Atividade” desde a fatia 7.

---

### Task 1: textos dos downloads no C++

**Arquivos:**
- Modificar: `src/adapters/DownloadJobsModel.cpp`, `src/presentation/DownloadApplicationBinding.cpp` e `src/presentation/BrowserMediaPanel.cpp` (linhas da tabela)
- Testes: `tests/qt/DownloadJobsModelTests.cpp`, `tests/ui/qtest/DownloadApplicationBindingTests.cpp`, `tests/qt/BrowserMediaPanelTests.cpp` (`:92`) e `tests/ui/quick/tst_downloads.qml` (literais de estado do modelo falso)

**Interfaces:**
- Produz: só textos; nenhuma assinatura, papel ou regra muda.

- [ ] **Passo 0: configurar `$d`** como em “Comandos” e conferir com `ctest -N` que os sete testes aparecem. Registre os que faltarem.
- [ ] **Passo 1: testes que falham.**
  - `DownloadJobsModelTests.cpp`: os pinos de hoje passam aos textos novos com a mesma força (`:651` “Adicionado à fila”, `:702` “Interrompido · precisa de revisão”, `:735` “Adicionando à fila…”, `:851` “Aguardando”, `:1047` “Baixado · falta adicionar à fila”). Novos, no molde dos casos de `errorText` e `retryReason` de hoje:
    - `failureTextsSayWhatToDo`: uma linha por `DownloadFailure` da tabela (`:89` a `:117`), com o texto exato;
    - `retryReasonsSayWhatToDo`: `SourceUnavailable`, `RecoveryRequired`, `NotFailed` com `ImportFailed`, `LimitExceeded` e `Unavailable` dão `:134` a `:152`;
    - `reviewAndValidationTextsNeverSayImport`: para todos os resultados de revisão e validação, nenhum texto contém “importad” nem “preservado”, e `:222`, `:247`, `:264`, `:267`, `:376`, `:421`, `:425` e `:427` dão o texto exato. A linha “Recuperação” das informações diz `tentar adicionar à fila novamente`.
  - `DownloadApplicationBindingTests.cpp`: `:2275` passa ao texto novo de `:95`. Novo `bindingNoticesSayWhatToDo`, no molde dos testes de falha de admissão, de arquivamento e de gravação final de hoje: `:1490`, `:1493`, `:1502`, `:1528`/`:1529` e um dos limites (`:1581`) dão o texto exato.
  - `BrowserMediaPanelTests.cpp:92`: `showsAccepted` passa a exigir “Acompanhe em Atividade” em vez de “fila de downloads”. Novo `submissionHintsNameTheActivity`: ocupado, recusado, limite e não confirmado dão `:321` a `:328`, e nenhum contém “fila de downloads” nem “painel Downloads”.
  - `tst_downloads.qml`: os literais de estado do modelo falso (`:467`, `:468`, `:492`, `:495`) passam aos textos novos, para a página mostrar o que o C++ publica.
- [ ] **Passo 2: ver falhar** (`rc_music.browser.DownloadJobsModel`, `rc_music.ui.download-binding`, `rc_music.embedded-browser.BrowserMediaPanel`).
- [ ] **Passo 3: trocar os textos** da tabela, sem outra mudança.
- [ ] **Passo 4: ver passar** a linha “Downloads” de “Comandos” e `tst_downloads`.
- [ ] **Passo 5: commit** `fix: revisa os textos dos downloads e chama a página de Atividade`

### Task 2: peças — botão Voltar do diálogo, círculo menor, texto só de leitura e ícones

**Arquivos:**
- Criar: `assets/icons/hourglass.svg`, `assets/icons/clock.svg` e `assets/icons/copy.svg`
- Modificar: `src/ui/qml/AuroraConfirmDialog.qml`, `src/ui/qml/AuroraIconCircle.qml` e `src/ui/qml/AuroraTextArea.qml`
- Testes: `tests/ui/quick/tst_aurora_dialogs.qml`, `tst_aurora_surfaces.qml` (círculo), `tst_aurora_fields.qml` (área de texto), `tst_shell_icons.qml` e `tst_aurora_pieces_visual.qml`

**Interfaces:**
- Produz:
  - `AuroraConfirmDialog.cancelText: string`, padrão `ControlsText.cancel`;
  - `AuroraIconCircle.diameter: real` (padrão 64) e `iconSize: real` (padrão 28);
  - `AuroraTextArea.readOnly: bool` (padrão `false`) e `wraps: bool` (padrão `false`, que mantém `TextEdit.NoWrap`; com `true`, `TextEdit.Wrap`). Com `readOnly`, o campo continua na ordem de Tab, seleciona com o mouse e o teclado e copia, mas não aceita texto, colar nem recortar;
  - ícones `hourglass`, `clock` e `copy`.

- [ ] **Passo 1: testes que falham:**
  - `tst_aurora_dialogs.qml`, `test_confirmCanNameItsCancel`: com `cancelText: "Voltar"` (literal do teste), `<id>-cancel` mostra “Voltar” e é o nome acessível; sem `cancelText`, “Cancelar”. Esc continua cancelando;
  - `tst_aurora_surfaces.qml`, `test_iconCircleTakesASize`: `diameter: 40` e `iconSize: 20` dão 40×40 e o ícone de 20; sem eles, 64 e 28;
  - `tst_aurora_fields.qml`, `test_readOnlyTextAreaSelectsAndCopiesButNeverEdits`: com `readOnly`, digitar, colar, recortar e Backspace não mudam `text`; Ctrl+A seleciona tudo; `activeFocusOnTab` continua verdadeiro. `test_textAreaCanWrap`: com `wraps`, uma linha mais larga que o campo quebra (`lineCount > 1`) e a barra horizontal some;
  - `tst_shell_icons.qml`: acrescente `"hourglass"`, `"clock"` e `"copy"` ao `catalog`;
  - `tst_aurora_pieces_visual.qml`: um círculo de 40 px e uma área de texto só de leitura na galeria (os três temas, sem aviso).
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as Interfaces. Os três SVGs são os do Phosphor regular no commit fixado, conferidos byte a byte com a fonte.
- [ ] **Passo 4: ver passar** os arquivos do passo 1. Sem edição, rode também `tst_playlists` e `tst_library` (usam o `AuroraConfirmDialog`), `tst_search` (a caixa de links do `SearchPanel.qml:304` é uma `AuroraTextArea`) e `tst_aurora_pages` (usa o `AuroraIconCircle` nos vazios).
- [ ] **Passo 5: commit** `feat: dá às peças o cancelar com outro nome, o círculo menor e o texto só de leitura`

### Task 3: separar o conteúdo do fixture

**Arquivos:**
- Criar: `src/ui/qml/DownloadsLegacyContent.qml` (e acrescentar em `cmake/RcMusicUi.cmake`), `tests/ui/quick/tst_downloads_fixture.qml`
- Modificar: `src/ui/qml/DownloadsPanel.qml`

**Interfaces:**
- Produz:
  - `DownloadsLegacyContent` (`ColumnLayout`): `required property DownloadsPanel panel` e a interface comum das “Decisões” (`jobsList`, `blockingUiOpen`, `focusInitial()`, `focusAttention()`, `openDialog(kind, opener)`, `closeDialog(kind)`). Leva o `contentItem` de hoje, o `download-information-dialog` e os quatro `DownloadConfirmation`, sem mudança de desenho;
  - `DownloadsPanel`: `contentLoader` (`objectName` `downloads-content`), `legacyContent` e `auroraContent` (`Component`). Nesta tarefa, os dois carregam `DownloadsLegacyContent`: o conteúdo Aurora entra na tarefa 4. O `lyricsDialog` e os relés ficam na raiz.

É um `refactor:`. Nenhum comportamento muda, e o teste novo caracteriza o ramo do fixture antes da mudança.

- [ ] **Passo 1: teste de caracterização, verde antes de mudar.** `tst_downloads_fixture.qml` (`TestCase` `DownloadsFixture`) cria a casca com o presenter congelado, no molde de `tst_empty_shell.qml`, e o binding falso de `tst_downloads.qml`, com um download falho, um interrompido com revisão disponível e um concluído. Ele confere:
  - `test_fixtureOpensTheLegacyDialog`: clicar em `downloads` abre `legacy-page-dialog` (espere `opened`) com `downloads-close` (texto “✕”), `downloads-open-folder`, `downloads-filter-all` a `-active` e uma linha com `download-retry`, `download-review-files` e `download-information`;
  - `test_fixtureConfirmationsStillUseTheLegacyPopup`: com o consentimento de arquivar disponível, `downloads-archive` abre `downloads-archive-confirmation` com `downloads-cancel-archive` e `downloads-confirm-archive`; confirmar chama `confirmArchive` com o token. O foco volta ao botão de origem;
  - `test_fixtureInformationCopies`: `download-information` abre `download-information-dialog`; `download-copy-information` copia e mostra `download-copy-feedback`; `download-information-close` fecha e devolve o foco;
  - `test_fixtureCloseReturnsFocusToTheSidebar`: `downloads-close` fecha e o foco vai a `downloads`.

  Rode-o e veja passar no código de hoje. Confira também se `rc_music.process.downloads-composition` carrega o ramo do fixture (o test shell sem `M0_QT_COMBINED_AUDIO` carrega o pacote do fixture) e anote o resultado na seção de `docs/ui-tests.md` da tarefa 7.
- [ ] **Passo 2: mover** o conteúdo e os diálogos para `DownloadsLegacyContent.qml`, trocando `root.` por `panel.`. Na raiz ficam o estado, as funções e os `Connections` que o estado usa; as funções que abriam um `Popup` delegam ao conteúdo pela interface. `firstRowControl`, `rowControls`, `nextTopControl` e as outras funções de ordem de Tab do fixture vão com o conteúdo.
- [ ] **Passo 3: ver passar, sem edição,** `tst_downloads_fixture`, `tst_downloads`, `tst_download_lyrics`, `tst_aurora_pages`, `tst_aurora_navigation`, o contrato `rc_music.ui.contract` e, em `$d`, `rc_music.ui.download-binding`, `rc_music.ui.download-recovery-review` e `rc_music.ui.download-recovery-validation`.
- [ ] **Passo 4: commit** `refactor: separa o conteúdo da Atividade do fixture`

### Task 4: página Aurora — cabeçalho, aviso único, filtros e vazio

**Arquivos:**
- Criar: `src/ui/qml/DownloadsAuroraContent.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar:
  - `src/ui/qml/DownloadsPanel.qml` (`auroraContent`, `compact`);
  - `src/ui/qml/DownloadText.qml` (chaves do aviso e dos filtros) e `src/ui/translations/music-player_pt_BR.ts` (plural);
  - `src/ui/qml/Main.qml` (passar `compact`, ~l.649; `revealDownloadFinalSaveFailure`, ~l.521, chama `focusAttention()`).
- Testes: `tests/ui/quick/tst_downloads.qml`, `tst_aurora_pages.qml` e `tst_aurora_navigation.qml`

**Interfaces:**
- Consome: `AuroraNotice` (`moreShown`, `moreRequested`), `AuroraSegmented`, `AuroraEmptyState`, `AuroraFeedback`, `PageHeader` e a interface da tarefa 3.
- Produz:
  - `DownloadsPanel.compact: bool`;
  - `DownloadsAuroraContent` (`ColumnLayout`) com a interface comum e os ids das “Decisões”: `downloads-open-folder`, `downloads-status`, `downloads-capacity`, `downloads-folder-feedback`, `downloads-attention` (`-primary`, `-more`), `downloads-attention-menu` (`-menu-exit` e um item por ação da tabela), `downloads-toolbar`, `downloads-filters` (`-0` a `-4`), `downloads-archive`, `downloads-list` e `downloads-empty`;
  - `DownloadText.lyricsToReview(count)` e `reviewLyricsName`.
  - Nesta tarefa, a lista mostra cada download num `DownloadCard` provisório só com título e estado; os cartões completos entram na tarefa 5, e os diálogos Aurora, na tarefa 6. Até lá, `openDialog` do conteúdo Aurora abre os mesmos `DownloadConfirmation` do ramo do fixture.
  - Saem do ramo Aurora `downloads-close`, `downloads-lyrics`, `downloads-warning`, `downloads-retry-startup`, `downloads-renew-namespace`, `downloads-retry-admission`, `downloads-retry-final-save`, `downloads-close-without-save` e `downloads-filter-all` a `-active`. Continuam no fixture.

- [ ] **Passo 1: testes que falham.** Em `tst_downloads.qml`, os testes de hoje passam aos ids novos com a mesma força. Testes novos:
  - `test_headerHasOpenFolderAndNoClose`: `downloads-open-folder` é Tonal com `folder-open`; não há `downloads-close`; Esc fecha a página e devolve o foco a `downloads`; com um diálogo aberto, Esc fecha só o diálogo;
  - `test_attentionNoticeShowsTheMostUrgentAction_data`, uma linha por prioridade da tabela do aviso e uma com tudo ligado ao mesmo tempo: confere o tom, o texto de `-primary`, o título, o texto e os itens de `downloads-attention-menu` na ordem (espere `opened`). Com tudo ligado, a principal é “Tentar salvar o histórico novamente”, e o menu termina em “Sair sem salvar o histórico…” (perigo);
  - `test_attentionNoticeOffersLyricsReview`: só com letra pendente, o aviso é Info com o ícone `lyrics`, o título “1 faixa baixada tem letra para revisar”, o título da faixa como texto e a principal “Revisar letras”, com o nome “Revisar letras das faixas baixadas”. Com `busy`, “Buscando letra…” desabilitado. Clicar abre o `lyricsDialog`, e ao fechar o foco volta a `downloads-attention-primary`;
  - `test_attentionNoticeHidesWhenNothingIsPending`: sem ações nem `warningText`, `downloads-attention` fica oculto e fora do Tab; com só `warningText`, aparece em Warning sem principal nem ⋯;
  - `test_finalSaveFailureRevealsTheNotice`: com a gravação final falha, `Main.revealDownloadFinalSaveFailure()` abre a Atividade com o foco em `downloads-attention-primary`; “Sair sem salvar o histórico…” no ⋯ abre a confirmação de sair só depois do `closed` do menu;
  - `test_activityFiltersAreOneTabStopWithArrowKeys` (reforçado): `downloads-filters` é um `AuroraSegmented` com “Todos”, “Com erro”, “Concluídos”, “Aguardando” e “Baixando”; → e ← trocam o filtro e a lista; o filtro de hoje continua valendo para cada estado;
  - `test_archiveSitsBesideTheFilters`: `downloads-archive` é Quiet com `check` e “Arquivar encerrados”; com `canRetryArchive`, “Tentar arquivar novamente” chama a nova tentativa;
  - `test_emptyActivityUsesTheEmptyState`: sem downloads, `downloads-empty` mostra “Nenhum download ainda.” com o ícone `activity`; no filtro Aguardando, “Nenhum download aguardando.”.

  Em `tst_aurora_pages.qml`, a linha `activity` de `test_pagesUseTheEditorialHeaderWithoutACard_data` passa a exigir a ausência de `downloads-close`, como a linha `playlists`; `test_downloadsEmptyPageDoesNotCreateAKeyboardIsland` passa a focar `downloads-open-folder`.

  Em `tst_aurora_navigation.qml`, o caso `activity` (~l.716) e `test_activityRelaysFollowTheTabChainWithoutATarget` passam a partir de `downloads-open-folder`; `test_activityPageTabReachesTheVerseLine` continua alcançando `lyrics-line-open` sem edição de asserts.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. O plural entra à mão no `.ts`.
- [ ] **Passo 4: ver passar** `tst_downloads`, `tst_downloads_fixture`, `tst_aurora_pages`, `tst_aurora_navigation`, `tst_download_lyrics` e o contrato.
- [ ] **Passo 5: commit** `feat: dá à Atividade o cabeçalho, o aviso único e os filtros do Aurora`

### Task 5: cartões, ação principal e menu do download

**Arquivos:**
- Criar: `src/ui/qml/DownloadCard.qml` e `src/ui/qml/DownloadMenu.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar: `src/ui/qml/DownloadsAuroraContent.qml`, `src/ui/qml/DownloadText.qml` (`importRecoveredAction`, `actionFor`, `actionName`)
- Testes:
  - `tests/ui/quick/tst_downloads.qml` e `tst_color_contrast.qml`;
  - `tests/ui/qtest/DownloadRecoveryReviewCompositionTests.cpp` e `DownloadRecoveryValidationCompositionTests.cpp` (dirigem o Aurora por id).

**Interfaces:**
- Consome: `AuroraIconCircle.diameter` e `iconSize`, os ícones (tarefa 2), `AuroraChip`, `AuroraButton`, `AuroraIconButton`, `AuroraMenu`, `AuroraMenuItem` e `AccessibleScrollBar`.
- Produz:
  - `DownloadCard` (`ItemDelegate`): `required contract`, os papéis do modelo que a linha de hoje exige, `library`, `cursorFocused: bool`, `actionsInTab: bool` (só o cartão atual), `readonly property string primaryKind` (`cancel`, `retry`, `retryImport`, `importRecovered`, `review` ou vazio) e sinais `primaryTriggered(Item opener)`, `moreRequested(Item opener)` e `contextMenuRequested(Item opener)`. Ids das “Decisões”;
  - `DownloadMenu` (`AuroraMenu`): `jobId`, `title`, `reviewShown`, `reviewText`, `reviewEnabled`, `canValidateMedia`, `validationBusy`, `canReleaseValidation`, `releaseText`, `canDiscardPartials` e `readonly targetValid`; sinais `informationRequested`, `reviewRequested`, `validateRequested`, `releaseRequested` e `discardRequested`;
  - `DownloadsAuroraContent.openCardMenu(card: Item, index: int, keyboard: bool)`.
  - Saem do ramo Aurora `download-cancel`, `download-retry-import`, `download-retry`, `download-review-files`, `download-discard-partials`, `download-validate-media`, `download-import-recovered`, `download-release-validation` e `download-information` (os botões da linha), `download-row-background` e `download-row-divider`. Continuam no fixture.

- [ ] **Passo 1: testes que falham.** Em `tst_downloads.qml`:
  - `test_cardShowsStateTitleStatusAndDestinations`: um download “Música 日本 %2” baixando mostra `download-state-icon` de 40 px com `activity` em `accentColor`, o título com serifa e elipse (nome acessível inteiro), `download-status` “Baixando”, `download-progress` de 4 px e nenhum chip. Um concluído e já na fila mostra `check-circle` em `successColor`, os chips “MP3 pronto” e “Na fila” (Success, `check`) e nenhuma barra. Um fora da biblioteca mostra “Ainda não está na biblioteca” (Neutral, `clock`);
  - `test_cardStateIconFollowsTheTable_data`: uma linha por estado da tabela “Ícone de estado”;
  - `test_primaryActionFollowsTheState_data`: uma linha por linha da tabela “Ação principal”, mais `interrupted` com `canImportRecovered` e `canReviewFiles` ao mesmo tempo (a principal é “Adicionar à fila…”, e o menu ganha a revisão), `failed` sem `canRetryDownload` (desabilitado, com o motivo na descrição) e `imported` (sem principal). Confere o texto, o tipo, o ícone, o nome “Música 日本 %2: Cancelar” e a chamada ao binding;
  - `test_cardMenuHasOnlyWhatApplies`: o ⋯ abre `download-menu` (espere `opened`) com o título do download. Com só “Informações”, não há separador. Com `canValidateMedia`, `canReleaseValidation` e `canDiscardPartials`, os itens seguem a tabela, “Encerrar recuperação…” é perigo e abre `downloads-discard-confirmation` só depois do `closed`. Com `validationBusy`, “Validar MP3” fica desabilitado;
  - `test_cardsAreOneTabStopWithTheirActions` (substitui `test_keyboardShowsWhichVisibleDownloadOwnsItsActions` e `test_validationActionsWrapAndKeepTheEightControlFocusOrder`, com a mesma força):
    - Tab de `downloads-archive` foca `downloads-list`, com o cartão 0 atual, anel de 3 px e `cursorFocused`;
    - ↓, End, Home e PageDown movem o cartão atual; Enter não chama nada;
    - Tab foca `download-primary` do cartão atual, Tab foca o `download-more` dele, e o Tab seguinte sai pela borda da página; Shift+Tab volta pelo mesmo caminho;
    - os botões dos outros cartões têm `activeFocusOnTab` falso;
    - um cartão sem principal vai direto ao ⋯;
  - `test_cardMenuOpensFromKeyboardAndRightClick`: a tecla Menu e Shift+F10 na lista abrem o menu do cartão atual com o foco no primeiro item habilitado; Ctrl+Shift+F10 não abre; o botão direito no cartão 2 o torna atual e abre o menu dele; Esc fecha só o menu e o foco volta à lista;
  - `test_cardMenuClosesWhenItsDownloadLeaves`: com o menu do download X aberto, X arquivado, filtrado para fora ou com o estado trocado fecha o menu, e `download-menu-discard.triggered()` depois disso não chama nada. Fechar a página também fecha o menu;
  - `test_cardMenuOwnsItsKeys`, no molde de `tst_aurora_composition::test_homeMenusOwnTheirKeys`: com o menu aberto, Espaço, M, F1, F2 e Ctrl+L não mudam reprodução, mudo, modos nem a gaveta; Esc não fecha a página;
  - `test_reducedMotionKeepsTheProgressStill`: com `panelTransitionMs: 0` ou alto contraste, a barra indeterminada não anima (o mesmo assert do teste de hoje, no cartão);
  - `test_minimumWindowKeepsTheActivityReachable`: a 720×520, o segmentado e “Arquivar encerrados” cabem na largura (quebrando linha se preciso), o título longo é cortado com elipse, e o cartão atual com foco fica inteiro à vista, com o anel sem corte, depois de End. Nada rola dentro de algo que rola.

  Em `tst_color_contrast.qml`, `test_activityCardInksKeepContrast`: o estado, o erro, os chips Success e Neutral e o ícone `clock` em `textSecondaryColor` sobre `surfaceColor` e `selectionColor`, nos temas claro e escuro, com o mínimo de hoje para texto (4,5:1) e ícone (3:1).

  Em `DownloadRecoveryReviewCompositionTests.cpp` e `DownloadRecoveryValidationCompositionTests.cpp`, os passos que clicam `download-review-files`, `download-validate-media`, `download-release-validation`, `download-discard-partials` e `download-import-recovered` passam a usar `download-primary` (quando a tabela o faz principal) ou o item de `download-menu`, com os mesmos asserts de efeito. O pino `:398` passa a “Verificar novamente”.
- [ ] **Passo 2: ver falhar** (os testes Quick e, em `$d`, os dois de composição).
- [ ] **Passo 3: implementar** conforme as “Decisões”. A escolha da principal é a primeira linha que vale da tabela “Ação principal”; o menu mostra a revisão só quando ela não é a principal.
- [ ] **Passo 4: ver passar** `tst_downloads`, `tst_downloads_fixture`, `tst_color_contrast` (função a função se o arquivo abortar, ver tarefa 7), `tst_aurora_pages`, `tst_aurora_navigation`, o contrato e, em `$d`, `rc_music.ui.download-recovery-review` e `rc_music.ui.download-recovery-validation`.
- [ ] **Passo 5: commit** `feat: mostra cada download num cartão com uma ação e o menu Mais ações`

### Task 6: diálogos da Atividade nas peças Aurora

**Arquivos:**
- Criar: `src/ui/qml/DownloadInformationDialog.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar:
  - `src/ui/qml/DownloadsAuroraContent.qml` (os cinco diálogos);
  - `src/ui/qml/DownloadText.qml` (`archiveTitle`, `importRecoveredTitle`, `closeWithoutSaveTitle`, `closeWithoutSaveAction`, `discardTitle` e as trocas da tabela que faltarem);
  - `docs/user-guide.md` (`:146-168`, seção “Downloads”).
- Testes: `tests/ui/quick/tst_downloads.qml`; em `$d`, os dois testes de composição de recuperação

**Interfaces:**
- Consome: `AuroraConfirmDialog.cancelText`, `AuroraTextArea.readOnly` e `wraps`, o ícone `copy` (tarefa 2) e `AuroraDialog`.
- Produz:
  - `DownloadInformationDialog` (`AuroraDialog`): `required contract`, `text: string`, `copyState: string` (vazio, `copied` ou `failed`) e o sinal `copyRequested()`. Ids `download-information-dialog`, `download-information-dialog-close`, `download-information-text`, `download-copy-feedback` e `download-copy-information`;
  - os quatro `AuroraConfirmDialog` das “Decisões”, com `confirmEnabled` ligado ao consentimento vigente da raiz.
  - Saem do ramo Aurora `downloads-cancel-archive`, `downloads-confirm-archive`, `download-import-advice`, `download-discard-advice`, `downloads-cancel-close-without-save`, `downloads-confirm-close-without-save` e `download-information-close`. Continuam no fixture.

- [ ] **Passo 1: testes que falham.** Em `tst_downloads.qml`, os testes de hoje das confirmações e das informações passam aos ids novos com a mesma força. Todo diálogo é esperado por `opened`. Testes novos:
  - `test_archiveConfirmationNamesWhatHappens`: “Arquivar encerrados” abre `downloads-archive-confirmation` com “Arquivar downloads encerrados?”, o texto do anexo, o foco em Cancelar e o confirmar Primary “Arquivar”; confirmar chama `confirmArchive` com o token e o foco volta a `downloads-archive`;
  - `test_recoveredImportConfirmation`: “Adicionar à fila…” abre `download-import-confirmation` com “Adicionar à fila?” e o botão Primary “Adicionar à fila”;
  - `test_discardConfirmationIsDestructive`: com e sem arquivos, a pergunta é “Encerrar a recuperação deste download?”, a consequência é a do caso, e o confirmar é DangerFilled “Encerrar recuperação”; aberto pelo menu, o foco volta ao `download-more` do cartão;
  - `test_exitConfirmationOffersBack`: o item do ⋯ do aviso abre `downloads-exit-confirmation` com “Sair sem salvar o histórico?”, `downloads-exit-confirmation-cancel` “Voltar” e o confirmar DangerFilled “Sair sem salvar”, que chama `confirmCloseWithoutSave`;
  - `test_confirmationsFollowTheirDownloadAndToken`: com cada diálogo aberto, o binding troca o token ou o download some. O confirmar fica desabilitado, e um `confirmed` atrasado não chama o binding;
  - `test_informationDialogShowsCopiesAndCloses`: `download-menu-information` abre `download-information-dialog` depois do `closed` do menu, com o título “Informações do download”, o × com o nome “Fechar” e o texto do modelo, literal (“%1 日本” não é preenchido), só de leitura, com quebra de linha. Ctrl+A seleciona tudo. “Copiar informações” (Tonal, `copy`) mostra “Informações copiadas.”; com a cópia falhando, “Não foi possível copiar as informações.” em Error. O texto acompanha o download enquanto aberto; o download que sai fecha o diálogo; o foco volta ao `download-more`.

  Nos dois testes de composição, `download-import-confirmation`, `download-import-confirm`, `download-discard-cancel` e `download-discard-confirm` continuam os mesmos ids; só a espera passa a `opened` onde for `visible`.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. No guia de uso, a seção passa a se chamar **Atividade** e diz: como abrir pela barra lateral; o aviso único e o ⋯ dele; os filtros (“Aguardando” no lugar de “Na fila”); o cartão com uma ação e **Mais ações**; “Adicionar à fila” no lugar de “importar”; “Arquivar encerrados”. O parágrafo de teclado (`:148`) passa a dizer: a lista é uma parada de Tab, as setas escolhem o download, Tab alcança a ação e o ⋯ dele, e a tecla Menu ou Shift+F10 abrem o menu. `:152` troca “fila de downloads” por “histórico de downloads” e “em **Downloads**” por “em **Atividade**”.
- [ ] **Passo 4: ver passar** `tst_downloads`, `tst_downloads_fixture`, o contrato e, em `$d`, a linha “Downloads” de “Comandos”.
- [ ] **Passo 5: commit** `feat: passa as confirmações e as informações da Atividade às peças Aurora`

### Task 7: capturas, documentação e validação da fatia

**Arquivos:**
- Modificar: `tests/ui/quick/tst_downloads.qml` (capturas), `docs/ui-tests.md`
- Capturas em `out/product/ui-redesign-captures/atividade` (não versionadas)

- [ ] **Passo 1: capturas.** Acrescente `test_activityCaptures`, a 1440×900 e 720×520, nos temas claro e escuro, com `RC_MUSIC_UI_ARTIFACT_DIR` e o `driver.artifactPath`, no molde de `tst_playlists::test_playlistsCaptures`, sem espera fixa (`tryVerify` em `opened` e `waitForPolish`). As cenas são:
  - `list`: o aviso de letra, os filtros, um download baixando, um convertendo, um falho, um concluído com chips e um aguardando, com o atual em foco;
  - `menu`: o menu de um download interrompido aberto pelo teclado;
  - `recovery`: o aviso de histórico sem salvar com o ⋯ aberto;
  - `information`: o diálogo de informações depois de copiar.

  Os nomes ficam `aurora-activity-<cena>-<largura>-<light|dark>.png`. Abra as 16 imagens e confira:
  - que batem com `playlists.mjs:82-131`;
  - que nenhum texto fica cortado sem elipse nem sobreposto, e nada sai da janela a 720×520;
  - que o erro, o aviso, o sucesso e o botão de perigo aparecem na cor certa nos dois temas.
- [ ] **Passo 2: `docs/ui-tests.md`.** Acrescente a seção “Atividade (fatia 9)”, no formato de “Playlists (fatia 8)”, com:
  - os dois conteúdos exclusivos (`downloads-content`), o teste do fixture e o que `rc_music.ui.download-binding` e `rc_music.process.downloads-composition` dirigem (anotado na tarefa 3);
  - os ids novos e os que saíram do Aurora (tarefas 4 a 6);
  - os arquivos novos `DownloadsLegacyContent.qml`, `DownloadsAuroraContent.qml`, `DownloadCard.qml`, `DownloadMenu.qml` e `DownloadInformationDialog.qml`, mais os ícones `hourglass`, `clock` e `copy`;
  - a tabela de prioridade do aviso, a tabela da ação principal e a do menu;
  - a ordem de Tab e o teclado da lista;
  - o diretório `$d` e os testes que só existem nele;
  - a pasta das capturas.

  Na seção “Peças Aurora”, acrescente `cancelText`, `diameter`/`iconSize` e `readOnly`/`wraps` às linhas de `tst_aurora_dialogs`, `tst_aurora_surfaces` e `tst_aurora_fields`. Em “Downloads opcionais compartilhados” (`:6-37`), troque o nome da página por Atividade e aponte para a seção nova.
- [ ] **Passo 3: validação da fatia:**
  - cada arquivo de `tests/ui/quick` num processo próprio, com `QT_FATAL_WARNINGS=1` (0 failed em cada). Rode também o `rc_music.ui.quick` de processo único uma vez;
  - registre, sem filtrar nem esconder: `tst_color_contrast` como arquivo inteiro e o `rc_music.ui.quick` de processo único podem abortar no aviso `AuroraInteraction: Cannot find member data`, que já existe no `main`. Se abortar, rode o arquivo função a função e relate as duas coisas;
  - `rc_music.ui.contract`, `rc_music.ui.build-boundary` e `rc_music.online-search.binding` em `$b`;
  - em `$d`, a linha “Downloads” de “Comandos” (sete testes), depois de recompilar `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests`;
  - os smokes `rc_music.process.combined-startup`, `error-recovery` e `tray-lifecycle` em `$b`, depois de recompilar os mesmos dois executáveis: a casca de produção carrega os arquivos novos sem aviso;
  - `all_qmllint`, onde só valem os avisos antigos de `ListeningRoomPanel.qml:37` e `NavigationButton.qml:2`.

  Relate à parte o que passou, o que falhou e o que ficou pendente (inclusive os testes de `$d` que não puderam ser configurados). Registre como riscos residuais:
  - os downloads, a conversão e a revisão reais só correm nos testes de composição com o FFmpeg local; a página usa o binding falso;
  - os popups das extensões ainda dizem “painel Downloads”;
  - o leitor de tela real não foi usado, e o `AuroraFeedback` de “Informações copiadas.” não é anunciado (passada de acessibilidade).
- [ ] **Passo 4: commit** `test: grava as capturas da Atividade e documenta a fatia 9`

---

## Pendências de planos anteriores

Incluídas, porque são da Atividade ou de algo que uma tarefa dela já toca:
- **Plano 1, M6 (`AuroraNotice` com ⋯):** criado no plano 8; a tarefa 4 só liga `moreShown` no aviso único.
- **Plano 2, páginas sem fechar e ordem de Tab:** a tarefa 4 tira `downloads-close` do Aurora e fixa as paradas em `tst_aurora_navigation` e `tst_aurora_pages`, usando os relés da Atividade como modelo, sem apontar `KeyNavigation` para item oculto. A saída de Tab do diálogo do fixture (`firstControl`, aceita no plano 2) fica como está, caracterizada na tarefa 3.
- **Plano 2/3, Tab da Atividade até a linha de letra:** `test_activityPageTabReachesTheVerseLine` continua verde sem edição de asserts (tarefa 4).
- **Plano 6, menus:** abrir só por `openFrom`, a flag de teclado vinda do gatilho, o diálogo adiado para o `closed` e o menu que fecha quando o alvo some (tarefa 5).
- **Plano 6, commits:** mudança de `src/` fica fora do commit `test:` da tarefa 7.
- **Plano 6, aborto `AuroraInteraction`:** registrado na validação da tarefa 7, sem filtro.
- **Plano 7, `BrowserMediaPanel.cpp:321` com o texto antigo:** tarefa 1, com as outras linhas da Atividade.
- **Plano 7, `docs/user-guide.md` chama a página de “Downloads”:** tarefa 6.
- **Plano 7, Shift+F10 com modificadores:** os gatilhos novos (lista da Atividade) já exigem Shift exato, com teste (tarefa 5). Os quatro lugares antigos ficam com a fatia 14.
- **Plano 8, recompilar os executáveis antes dos smokes:** “Comandos” e tarefa 7.

Deixadas para os donos:
- **`AuroraTextArea` sem `errorText` nem descrição acessível (plano 7):** a Atividade só usa a área só de leitura, sem erro; fica com os formulários de letra (fatia 12). O comentário em português da peça fica com a fatia 13;
- **`AuroraButton.iconOnly` sem teste (plano 8):** a Atividade não o usa (o ⋯ é `AuroraIconButton`); fica com a primeira fatia que o reusar;
- a ação Tonal no aviso, M5 (fatia 13);
- o segmentado sem largura nem elipse, M11 (fatia Ouvir junto); aqui a barra só quebra linha;
- “0 faixa” e `sentencePair` (fatia 13);
- os Shift+F10 antigos, a caixa de links de 720, os testes fracos do `AuroraMenu` e as próximas edições de `tst_search` (fatia 14 e dono da Buscar);
- o ⋯ do leitor de letras com `popup()` e `tst_lyrics_variants` (fatia 12);
- os itens da passada de acessibilidade, inclusive o `AuroraFeedback` não anunciado;
- as linhas `:64`, `:68` e `:398` de `BrowserMediaPanel.cpp` (Navegar).

## Achados do rascunho

1. **O `DownloadsPanel` também é o diálogo do fixture, e um teste C++ o dirige.** `rc_music.ui.download-binding` usa o presenter congelado e clica ids do ramo de hoje. Proposta: o molde da fatia 8 — `DownloadsLegacyContent.qml` por um `Loader` exclusivo, o teste de caracterização `tst_downloads_fixture.qml` antes de mover, e o teste C++ sem edição de ids.
2. **Os testes de composição de recuperação dirigem o Aurora.** `DownloadRecoveryReviewCompositionTests` e `DownloadRecoveryValidationCompositionTests` usam um presenter de produção e clicam os botões da linha que vão para o ⋯. Proposta: atualizá-los na tarefa 5 com os mesmos asserts de efeito, mantendo os ids das confirmações para não mexer neles duas vezes.
3. **[Decisão do mantenedor] Sem contagem de letras.** O anexo 4.5 pede “%n faixas baixadas têm letra para revisar”, mas o `DownloadLyricsBinding` guarda um pedido por vez (`hasRequest`, `title`, `busy`), sem contagem. Proposta: o plural entra no catálogo e no `.ts`, chamado com 1; contar vários pedidos exige mudar o binding e fica para outra fatia, se o mantenedor quiser.
4. **[Decisão do mantenedor] Sem dado para “Com letra”.** O spec lista o chip “Com letra”, mas o `DownloadJobSnapshot` não diz se a letra foi salva. Proposta: deixar o chip fora nesta fatia; incluir pede um papel novo no modelo e decidir de onde vem a informação.
5. **Ação principal de “Baixado · falta adicionar à fila”.** O anexo 4.5 dá “Adicionar à fila”, e o anexo `:41` troca `retryImport` para “Tentar adicionar à fila novamente”, que o `:145` cita. Proposta: o botão do cartão diz “Adicionar à fila” (4.5); “Tentar adicionar à fila novamente” fica no fixture e nas informações, e o texto `:144-146` continua coerente porque é a explicação do motivo, não o rótulo.
6. **Reticências.** O spec escreve “Adicionar à fila…” e “Liberar validação…”; o anexo, sem reticências. Proposta, pelo glossário (reticências só quando abre diálogo): “Adicionar à fila…” no cartão do recuperado (abre confirmação), “Adicionar à fila” no confirmar; “Liberar validação” sem reticências (age direto); `closeWithoutSave` ganha “…” porque passa a abrir a confirmação, também no fixture.
7. **`AuroraConfirmDialog` sem `cancelText`.** O anexo 4.5 dá “Voltar / Sair sem salvar”, e a peça fixa “Cancelar”. Proposta: `cancelText` com padrão `ControlsText.cancel` (tarefa 2).
8. **Informações: × ou “Fechar”.** A peça 12 dá × aos diálogos que não são confirmação; o anexo troca `closeInformation` para “Fechar”. Proposta: × com o nome “Fechar” no Aurora e o botão “Fechar” no fixture; o rodapé Aurora só tem “Copiar informações”.
9. **O mockup dá “Adicionar à fila” a um download concluído.** O concluído já está na fila (`imported`) ou não tem passo pendente, e o anexo 4.5 diz “Adicionado → nenhuma”. Proposta: o anexo; o cartão concluído só tem o ⋯.
10. **[Decisão do mantenedor] Popups das extensões.** `extensions/chromium/main/popup.html:40` e `extensions/chromium/youtube/popup.html:28` dizem “Acompanhe… no painel Downloads do RC Music”, pinados em `tests/extensions/youtube-manifest.test.mjs:22`. O anexo não cobre as extensões. Proposta: deixar fora desta fatia; o mantenedor decide o texto (por exemplo, “…em Atividade, no RC Music”) e se as extensões entram no redesenho.
11. **[Decisão do mantenedor] Texto de capacidade.** `DownloadApplicationBinding.cpp:1572` (“%1/%2 pedidos · %3/%4 itens · %5/%6 bytes de pedidos”) usa “pedidos”, que o glossário reserva para a busca e a sala, e não está no anexo. Proposta: não mudar agora; pedir um texto ao mantenedor.
12. **[Decisão do mantenedor] Textos que o anexo manda confirmar.** “Nenhum download ainda.” supõe que o histórico sobrevive ao reinício, e “Ainda não está na biblioteca” troca “Biblioteca pendente” (anexo, seção 6). Proposta: aplicar os dois como o anexo propõe, porque o histórico é salvo (`archiveAdvice`, `:152` do guia), e reverter só se o mantenedor recusar.
13. **Principal do interrompido com vários passos.** O anexo 4.5 dá “Interrompido → Verificar arquivos” e põe “Validar MP3” no ⋯; o spec põe “Adicionar à fila…” entre as principais. Proposta: a tabela “Ação principal” (adicionar recuperado antes de verificar; validar sempre no ⋯). Assim, depois de verificar, a principal continua “Verificar novamente” enquanto o próximo passo, “Validar MP3”, fica no menu; se o mantenedor preferir o próximo passo como principal, é uma linha a mais na tabela.
14. **“Na fila” × “Aguardando”.** O mockup usa “Na fila” no filtro; o anexo troca por “Aguardando”, porque “fila” é só a de reprodução. Proposta: o anexo, no filtro, no estado e no vazio.
15. **Os testes de download não existem no build da worktree.** `out/product/tests` tem os opcionais desligados, e `out/product/browser-integration-tests` aponta para outro checkout. Proposta: o diretório `$d` de “Comandos”, conferido com `ctest -N` antes do primeiro Red; o que não configurar fica registrado como não executado.
16. **Pino de `BrowserMediaPanelTests`.** `:92` procura “fila de downloads”, que some com o texto novo de `:319`. Proposta: o pino passa a “Acompanhe em Atividade”, com o mesmo `contains`, e um teste novo fixa as outras dicas (tarefa 1).
17. **Segmentado de cinco opções a 720 px.** O `AuroraSegmented` não tem largura nem elipse (M11). Proposta: a barra é um `Flow`, e “Arquivar encerrados” desce de linha na janela compacta; a peça não muda aqui, e `test_minimumWindowKeepsTheActivityReachable` fixa que tudo cabe.
18. **Onde fica “Tentar arquivar novamente”.** Hoje o botão de arquivar troca de texto; o spec não diz se a falha de arquivar vai ao aviso. Proposta: continuar no botão da barra, porque a falha é da ação que o usuário acabou de fazer ali, e o `statusText` (`:1502`) já explica.
19. **Linhas da Navegar no anexo.** `BrowserMediaPanel.cpp:64`, `:68` e `:398` aparecem junto das da Atividade, mas são da página Navegar. Proposta: deixá-las com a fatia dona.
