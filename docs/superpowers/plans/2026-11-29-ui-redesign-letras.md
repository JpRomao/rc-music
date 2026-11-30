# Redesenho da interface, fatia 12: diálogos de letra — plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para executar este plano tarefa por tarefa. Os passos usam caixas (`- [ ]`) para acompanhamento.

**Objetivo:** dar aos três diálogos de letra o desenho aprovado e aplicar os textos revisados da área:
- **Versões da letra:**
  - lista de escolha única, em que a marcada é a versão em uso, com selos;
  - “Buscar no LRCLIB” e “Adicionar versão” no topo, e um ⋯ com “Salvar letra atual” e “Gerar romaji”;
  - “Editar versão” e “Excluir versão…” no ⋯ de cada linha e no botão direito;
  - a recuperação vira um aviso em faixa;
  - o formulário usa as peças de campo, caixa de seleção e caixinha de marcar;
  - excluir pede confirmação em vermelho.
- **Buscar no LRCLIB:**
  - campos em grade e a nota de privacidade com cadeado;
  - gravações numa lista de escolha única com selos (Sincronizada, Instrumental, “duração diferente”);
  - formato numa chave e prévia em superfície;
  - um botão principal por vez;
  - “Salvar versão” tonal e “Busca exata” discreto.
- **Letra da faixa baixada:** o mesmo desenho, com “Colar letra” e “Abrir no Letras.mus.br” onde existem hoje.
- **Textos:** os do anexo para `LyricsText` e para os textos do C++ que chegam a essas telas (`LyricsBinding`, `DownloadLyricsBinding`, `DownloadLyricsLookup` e `QtLyricsService`).
- **Pendências da letra** deixadas pelos planos 3 e 6 para esta fatia, na gaveta da Letra.

**Arquitetura:**
- **Sem ramo de fixture:** os três diálogos não têm hoje ramo Aurora × legado, e nenhum teste congelado os abre. No fixture, `window.lyrics` é `null` (Versões e LRCLIB nunca abrem), e `tst_downloads_fixture` não abre a Letra baixada. Por isso cada diálogo muda no lugar, sem `Loader` duplo (ver “Achados”, 1).
- **Peças (tarefa 3):**
  - nova `AuroraChoiceList.qml`: lista de escolha única com rádio, título, detalhe, selos, texto à direita e ⋯ por linha. É uma parada de Tab; o cursor fica separado da escolha;
  - `AuroraSegmented` aceita `currentIndex: -1` (nenhuma marcada);
  - `AuroraDialog` zera `previousFocus` depois de devolver o foco;
  - ícone `lock`.
- **Versões:**
  - `LyricsVariantsPanel.qml` passa a ter um `AuroraDialog` na raiz;
  - o formulário interno e a confirmação viram `AuroraDialog` e `AuroraConfirmDialog`;
  - a interface pública (`open`, `openForAdd`, `openForRomaji`, `openQueuedManager`, `openQueuedForm`, `focusRecordingSearch`, `managerToken`, `childDialogOpen`, `versionKinds` e sinais) não muda.
- **LRCLIB:**
  - o `queryDialog` sai de `LyricsPanel.qml:520-1033` para `LyricsSearchDialog.qml` (refatoração pura, num commit próprio);
  - depois vira `AuroraDialog`;
  - `LyricsPanel` continua dono do roteamento de foco no `closed`.
- **Letra baixada:** `DownloadLyricsPanel.qml` passa a ter um `AuroraDialog` na raiz, com a mesma interface (`contract`, `backend`, `restoreFocusItem`, `versionKinds`, `togglePaste`, `saveVersion`, `stagedVersions`, `pasteFromLetras`).
- **C++ (tarefas 1 e 2):**
  - `synchronized` nas linhas de versão (`LyricsBinding`) e nos formatos das gravações (`DownloadLyricsBinding`), para os selos;
  - as trocas de texto do anexo;
  - `tr()` em `QtLyricsService`.
  - Nenhum protocolo, persistência ou regra de salvar muda.

**Stack:** C++20, Qt 6.11.2 Quick/QML com estilo Basic, Qt Test e Qt Quick Test, CMake/Ninja.

**Spec:** [2026-11-22-ui-redesign-design.md](../specs/2026-11-22-ui-redesign-design.md). Seções usadas:
- “Peças” (`:171-205`: botões e tipos, selo, chave, caixa de seleção, campo, caixinha, diálogo, aviso, menu);
- “Telas › Diálogos de letra” (`:357-370`);
- “Acessibilidade” (`:436-447`), “Testes e validação” (`:449-456`), “Ordem das fatias” (fatia 12, `:471`) e “Riscos” (`:485-491`).

O anexo de textos é o [2026-11-22-ui-redesign-copy.md](../specs/2026-11-22-ui-redesign-copy.md), nas seções:
- `LyricsText.qml (51)`;
- `DownloadLyricsBinding.cpp (15)`, `LyricsBinding.cpp (31)`, `DownloadLyricsLookup.cpp (4)` e `QtLyricsService.cpp (2)`;
- 3.1 (`LyricsBinding.cpp:1103`) e 3.3 (`tr()` em `QtLyricsService`);
- o glossário: faixa, salvar (não “guardar”), descartar alterações, tipo de versão e reticências.

O anexo prevalece sobre o spec e o mockup, e nenhum texto pode prometer o que o app não faz.

O mockup aprovado é `dialogos-e-avisos.html`, com fonte em `out/product/ui-redesign-mockups-20261122/gerador/dialogos.mjs` (no checkout principal, só para leitura):
- Versões a 660 px, no tema claro;
- LRCLIB a 700 px, no tema escuro.

Ele não desenha a Letra baixada, o formulário, a recuperação nem a confirmação. Esses vêm do texto do spec e das “Decisões” abaixo.

O formato e as convenções vêm dos planos [10](2026-11-29-ui-redesign-ouvir-junto.md) e [11](2026-11-29-ui-redesign-configuracoes.md).

## Restrições globais

As mesmas do [plano 11](2026-11-29-ui-redesign-configuracoes.md) (“Restrições globais”), com estes ajustes:

- **Fixture congelado:** nenhum dos três diálogos tem ramo de fixture. Os congelados não os abrem e passam sem edição em todas as tarefas:
  - `tst_empty_shell`, `tst_high_contrast`, `tst_lifecycle`, `tst_lifecycle_transitions`;
  - `tst_keyboard_shortcuts`, `tst_keyboard_exit`, `tst_keyboard_full_journey`;
  - `tst_aurora_shell`, `tst_lyrics_reader`;
  - os casos com `testPlayerPresenter` de `tst_preferences` e os auxiliares que eles chamam;
  - `tst_accessibility_*`.

  `tst_lyrics_reader` hospeda o `LyricsReader` (tarefa 9). Se um congelado precisar mudar, pare.
- **C++ permitido nesta fatia**, só para:
  - acrescentar `synchronized` aos mapas (tarefa 1);
  - trocar os textos do anexo e envolver em `tr()` os de `QtLyricsService` (tarefa 2).

  Nada de binding novo, sinal novo, mudança de regra de salvar, de busca ou de privacidade.
- **Texto visível** só em `*Text.qml` com `qsTr`, ou no C++ com `tr()`.
  - O scanner (`rc_music.ui.contract`) recusa literais com letras fora disso, inclusive em comentários.
  - Literais são aceitos só em `objectName`, `iconName`, `controlId`, `trailingIconName`, `leadingIconName` e `*ObjectName`.
  - Nada de ternário com literais. Duas lacunas se preenchem com `NavigationText.fillTwo`.
- **Traduções:** `src/ui/translations/music-player_pt_BR.ts` não muda; a fatia não cria plural. Nunca rode o alvo `m0_qt_shell_ui_lupdate` nem `develop.ps1 format -Apply`. Formate só os arquivos tocados, com `qmlformat` 6.11.2 ou `clang-format` 19.1.1 em modo de conferência.
- **Fontes:** todo `Text` novo define família e tamanho com tokens do contrato.
- **Foco (fatos medidos no Qt 6.11.2, além dos do plano 11):**
  - um item de menu que abre um diálogo adia a abertura para o `closed` do menu (padrão `nextPopup` dos planos 9 e 10; `tst_downloads` fixa essa ordem para a Letra baixada);
  - diálogos empilhados (formulário sobre Versões, confirmação sobre Versões, LRCLIB sobre Versões) fecham de dentro para fora, e Esc fecha só o mais interno;
  - uma lista virtualizada com foco usa `cacheBuffer: 0`.
- **Testes Quick:**
  - `QT_FATAL_WARNINGS=1`;
  - sem esperas de tempo novas; antes de clicar num diálogo, menu ou popup, espere `opened`;
  - **nenhum teste desta fatia toca som nem usa rede**: o LRCLIB, o Letras e o LyricFind são os falsos dos testes. Os testes de `tst_lyrics_variants` e `tst_lyrics` sobem a casca com o player silencioso de hoje.
  - Para rodar uma função, use o prefixo do `TestCase`: `LyricsVariants::`, `Lyrics::`, `DownloadLyrics::`, `Downloads::`, `AuroraChoices::`, `AuroraDialogs::`, `ShellIcons::`. Confira o nome real no arquivo.
- **Lição do plano 10:** o passo 4 de toda tarefa que mexe numa peça compartilhada (`AuroraChoiceList`, `AuroraSegmented`, `AuroraDialog`, `AuroraNotice`, `AuroraSelect`, `LyricsReader`) roda também a linha “Congelados” e as suítes dos outros consumidores da peça, listadas na tarefa. Toda tarefa que mexe em `LyricsPanel.qml` ou `Main.qml` roda a linha “Casca”.
- **TDD:** cada mudança de comportamento começa por um teste que falha. Uma troca de texto troca o pino com a mesma força e, onde o anexo diz “—”, cria o pino. A refatoração da tarefa 6 (passo 1) exige as suítes relevantes verdes antes e depois, sem teste novo artificial.
- **Testes que mudam junto:**
  - `tst_lyrics_variants.qml`, `tst_lyrics.qml` (só os trechos dos diálogos), `tst_download_lyrics.qml` e `tst_downloads.qml` (só os testes de abrir a Letra baixada);
  - `ShellUiContractTests.cpp:864-905`: continua criando `LyricsVariantsPanel` e `DownloadLyricsPanel` só com `contract` e lendo `versionKinds`. Os dois arquivos não mudam de nome.

  Nenhum pino perde força. Onde a API do teste era de `ComboBox` e a peça vira `AuroraChoiceList`, o teste passa a usar a API da lista (linhas, `chosen`, `selectedKey`) e verifica o mesmo.
- **Arquivos QML novos** entram em `cmake/RcMusicUi.cmake`, ao lado dos parentes:
  - `AuroraChoiceList.qml` junto das peças Aurora, perto de `AuroraSegmented.qml`;
  - `LyricsSearchDialog.qml` depois de `LyricsVariantsPanel.qml` (`:158`).

  Arquivos de teste Quick novos entram pela regra de hoje da pasta (confira em `tests/ui/CMakeLists.txt`).
- **Ícone novo:** `lock.svg` (Phosphor regular `lock`, `phosphor-icons/core` commit `2b75f3ad12b420c9504ef05df8d2564a28f8500e`), no formato de `assets/icons/external.svg` (`viewBox="0 0 256 256"`, `fill="currentColor"`), com o catálogo de `tst_shell_icons.qml`. Os demais já existem: `search`, `plus`, `more`, `pencil`, `trash`, `check`, `play`, `external`, `retry`.
- **Peças antigas:**
  - `AccessibleTransportButton`, `AccessibleActionButton`, `FieldLabel`, `PreferenceToggle` e as peças internas (`VersionInput`, `QueryField`, `QueryMetadataField`, `RecordingChoice`, `FormInput`, `FormChoice`, `LyricsInput`) saem dos três diálogos;
  - os arquivos que outros ainda usam ficam no disco (fatia 14);
  - componentes inline que ficarem sem uso saem no mesmo commit.

### Comandos

Ambiente: `QT_QPA_PLATFORM=offscreen`, `QSG_RHI_BACKEND=software`, `QT_QUICK_CONTROLS_STYLE=Basic`, `QT_FATAL_WARNINGS=1` e `QT_QPA_FONTDIR=C:/WINDOWS/Fonts`. O `PATH` inclui `out/product/qt-network-sdk/bin`, o `install/bin` do TagLib e o `bin` do libdatachannel (do checkout principal).

Um diretório de build, relativo à worktree: `$b='out/product/tests'`. Antes do primeiro Red:
- `ctest --test-dir $b -N -R '^rc_music\.(ui\.(quick|contract|build-boundary)|lyrics\.(binding|service|download-binding|download-lookup))$'` tem de listar os sete;
- o que não aparecer fica registrado como **não executado**, com o motivo, e nunca conta como aprovado.

| Para | Comando | Passou quando |
|---|---|---|
| Compilar | `cmake --build $b --target rc_music_ui_quick_tests rc_music_ui_contract_tests rc_music_lyrics_binding_tests rc_music_lyrics_service_tests rc_music_download_lyrics_binding_tests rc_music_download_lyrics_lookup_tests` | sem erro |
| C++ da letra | `ctest --test-dir $b -R '^rc_music\.lyrics\.(binding\|service\|download-binding\|download-lookup)$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Um arquivo Quick | `& "$b/tests/ui/rc_music_ui_quick_tests.exe" -input tests/ui/quick/<arquivo>.qml -import "$b/tests/ui/qml" -o -,txt` | `Totals: N passed, 0 failed` |
| Uma função Quick | o mesmo, com `<TestCase>::test_<nome>` no fim | `Totals: 1 passed, 0 failed` |
| Congelados | “Um arquivo Quick” para cada um de `tst_empty_shell`, `tst_high_contrast`, `tst_lifecycle`, `tst_lifecycle_transitions`, `tst_keyboard_shortcuts`, `tst_keyboard_exit`, `tst_keyboard_full_journey`, `tst_aurora_shell`, `tst_lyrics_reader`, `tst_preferences`, `tst_accessibility_announcements`, `tst_accessibility_state_focus` e `tst_accessibility_visual_motion` | 0 failed em cada |
| Casca | “Um arquivo Quick” para `tst_aurora_navigation`, `tst_aurora_composition` e `tst_lyrics` | 0 failed em cada |
| Contrato de UI | `ctest --test-dir $b -R '^rc_music\.ui\.contract$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Smokes de processo | `ctest --test-dir $b -R '^rc_music\.process\.(combined-startup\|error-recovery\|tray-lifecycle)$' --output-on-failure --no-tests=error` | `100% tests passed` |

- Antes de qualquer smoke, recompile `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests`.
- No máximo 2 processos de teste ou build ao mesmo tempo.
- O aborto `AuroraInteraction: Cannot find member data` / `'ink' is not a function` já existe no `main`. Nunca corrija nem esconda: rode o arquivo de novo uma vez e registre. Se abortar de novo, rode função a função e relate as duas coisas.
- A validação completa roda uma vez, na tarefa 10.

## Foco da revisão

1. **Uma ação cai na versão errada.** O ⋯ de uma linha (ou o botão direito) abre sobre uma versão que não é a marcada, e o modelo muda (reordena, some, troca de faixa ou de dono) antes do clique no item ou na confirmação.
   - Esperado: “Editar versão” e “Excluir versão…” agem só sobre o `id` da linha capturado na abertura do menu. Se esse `id` sair do modelo, o menu e a confirmação se revogam e nada é chamado.
   - Testes: tarefa 4, `test_rowMenuActsOnItsOwnVersionAndRevokesWhenItLeaves`, e `test_changedSelectionCannotRedirectAConfirmedRemoval` (de hoje, com a mesma força).
2. **Mover é confundido com escolher.** Setas, Home, End, o clique no ⋯ da linha e o botão direito mudam a versão em uso ou a gravação escolhida.
   - Esperado: só clique na linha, Enter ou Espaço escolhem. Setas movem o cursor; o ⋯ e o botão direito abrem o menu sem escolher.
   - Testes: tarefa 3, `test_choiceListMovesWithoutChoosing` e `test_rowMoreAndContextMenuDoNotChoose`; tarefa 4, `test_keyboardCanChooseASavedVersionWithoutTransportShortcuts` (de hoje, adaptado).
3. **Dois botões principais.** O LRCLIB ou a Letra baixada mostram dois `Primary` ao mesmo tempo, ou nenhum quando há algo a fazer.
   - Esperado: LRCLIB com “Buscar” no formulário, e “Usar sem salvar” nos resultados fora do modo gerenciado. No modo gerenciado, “Salvar versão” fica tonal e não há principal. Na Letra baixada, “Salvar …” quando há o que salvar; senão “Buscar letra”.
   - Testes: tarefa 6, `test_onlyOnePrimaryActionAtATime`; tarefa 7, `test_downloadedLyricsHasOnePrimaryAction`.
4. **Atalhos e Esc vazam com um popup aberto sobre as Versões.** Com o ⋯ do topo, o ⋯ de uma linha, a confirmação ou o formulário abertos, Espaço pausa, ← → buscam, ou Esc fecha mais de um nível.
   - Esperado: `LyricsPanel.dialogOpen` fica verdadeiro com qualquer um deles; Esc fecha só o mais interno e devolve o foco a quem o abriu.
   - Testes: tarefa 4, `test_menusAndConfirmationKeepShortcutsOffAndEscapeClosesOnlyTheInnermost`; tarefa 5, `test_keyboardEscapeReturnsFocusAndCannotTogglePlayback` (de hoje, com a mesma força).
5. **A janela de 720×520 corta alguma coisa.** Versões com 18 linhas e o aviso; o formulário; o LRCLIB com resultados, chave e prévia; a Letra baixada no modo colar com o lote.
   - Esperado: o diálogo fica dentro da janela; o corpo rola; levada pelo Tab, cada parada fica à vista com o anel de foco; nada sai da janela.
   - Testes: tarefa 4, `test_minimumWindowContainsThePanelAndScrollableEditor` (de hoje, estendido); tarefa 6, `test_searchFitsTheMinimumWindow`; tarefa 8, `test_dialogFitsTheMinimumWindowAndItsFormCanScroll` (de hoje, estendido ao modo colar).

## Decisões deste plano

- **Escopo:** a fatia 12 do spec, os textos da área e as pendências da gaveta destinadas a esta fatia (tarefa 9). Ficam fora:
  - os avisos de dados salvos e da janela (fatia 13);
  - a contagem de letras da Atividade (pergunta do plano 9);
  - qualquer mudança de binding além de `synchronized`;
  - as chaves `reviewSave` e `reviewLyricsSave`, que só a faixa legada usa (o texto proposto já existe como `reviewChanges` e `reviewChangesName`).
- **Cabeçalhos (`AuroraDialog`):**

  | Diálogo | `controlId` | Largura | Sobretítulo | Título | Subtítulo |
  |---|---|---|---|---|---|
  | Versões | `lyrics-variants-panel` | 660 | `lyricsEyebrow` (“Letra”) | `versionsTitle`; no modo fila, `trackVersions` com o título | `título · artista` da faixa atual (vazio some); no modo fila, vazio |
  | Formulário | `lyrics-variant-form` | 600 | `lyricsEyebrow` | o título do modo, como hoje | no modo `queued`, o alvo de hoje (`lyrics-variant-queued-target` passa a ser o `objectName` do subtítulo) |
  | LRCLIB | `lyrics-query-dialog` | 700 | `searchOnline` (“Buscar letra online”) | `searchLrclib` (“Buscar no LRCLIB”) nos dois modos | gerenciado: `saveForTrack` com o título; senão, vazio |
  | Letra baixada | `download-lyrics-panel` | 640 | `lyricsEyebrow` | `downloadedTitle` | `título · artista` do pedido (vazio some) |

  - O × de cada um mantém o id de hoje pelo `closeObjectName`:
    - Versões: `lyrics-variant-close`;
    - Formulário: `lyrics-variant-cancel`;
    - LRCLIB: `lyrics-query-cancel`;
    - Letra baixada: `download-lyrics-close`.
  - O × faz o que o “Fechar” ou o “Cancelar” de hoje fazem: Versões e LRCLIB fecham; o formulário rejeita; a Letra baixada só fecha a prévia, sem `dismiss`.
  - O rodapé “Fechar” das Versões e o “Cancelar” do formulário saem (o mockup não os tem).
  - `restoresFocus: false` nos quatro: o foco volta pelas regras de hoje (`LyricsPanel` e `restoreFocusItem`).
  - `maximumHeight`: Versões 640, formulário 680, LRCLIB 720, Letra baixada 640. A rolagem é a do diálogo, com os `scrollObjectName`:
    - `lyrics-variants-scroll`;
    - `lyrics-variant-form-scroll`;
    - `lyrics-query-scroll`;
    - `download-lyrics-scroll`.
- **`AuroraChoiceList` (tarefa 3):**
  - **Propriedades:**
    - `required contract`, `controlId` (o `objectName` e o `Accessible.id` da `ListView`) e `label` (nome acessível);
    - `rows: var`, uma lista de `{ key: string, title: string, detail: string, chips: [{ text, tone }], trailingText: string, hasMore: bool }`;
    - `selectedKey: string` (a marcada; `""` é uma chave válida, e nenhuma linha marcada se a chave não existe) e `currentIndex: int` (o cursor);
    - `compact: bool` (linhas de 46 px; senão 58 px);
    - `maximumVisibleRows: int` (padrão 5);
    - `titleObjectName: string` (padrão `controlId + "-title"`);
    - `moreText: string` (com `%1` = título da linha; padrão `ControlsText.moreActionsFor`).
  - **Sinais:** `chosen(int index, string key)` e `moreRequested(int index, string key, Item opener, bool keyboard)`.
  - **Funções:** `restoreCursor(string key)` e `rowAt(int index): Item`.
  - **Desenho:**
    - rádio de 18 px (anel de 2 px; a marcada com anel e miolo de 8 px em `accentColor`); título em `bodyFontFamily`, peso 600; selos `AuroraChip` à direita do título; detalhe em `textSecondaryColor` `typeCaption`, uma linha com elipse; texto à direita em `textSecondaryColor`;
    - linha marcada com fundo `selectionColor`, hover pela `AuroraInteraction`, raio 10 e anel de foco interno na linha do cursor quando a lista tem o foco;
    - o ⋯ (`AuroraIconButton`, `iconName: "more"`, 32 px, `objectName: controlId + "-more"`) só existe em linhas com `hasMore`. Ele aparece com o hover, na linha do cursor com foco e enquanto o menu daquela linha está aberto; não é parada de Tab.
  - **Teclado:**
    - uma parada de Tab, só com linhas e `enabled`;
    - ↑ ↓ Home End movem o cursor sem escolher;
    - Enter e Espaço escolhem;
    - a tecla Menu e Shift+F10 pedem o menu da linha do cursor (`keyboard: true`);
    - o botão direito numa linha pede o menu dela (`keyboard: false`) sem escolher.
  - **Acessibilidade:**
    - `List` com nome `label`;
    - linhas `ListItem` `selectable`, `selected` quando marcadas;
    - nome `título · detalhe · texto à direita` (as partes vazias somem);
    - os selos em `Accessible.description`, separados por “ · ”.
  - **Tamanho:** `implicitHeight = min(count, maximumVisibleRows)` linhas mais os espaços. Rola por dentro com `AccessibleScrollBar`, `cacheBuffer: 0`.
  - **Alto contraste:** anel do rádio e contorno da marcada em cores do sistema; o rádio desligado tem contraste de 3:1 sobre `surfaceRaisedColor` nos dois temas.
- **Versões:**
  - **Ordem visual do corpo:**
    1. aviso de recuperação `lyrics-variants-recovery` (`AuroraNotice`, Warning), quando a linha de recuperação de hoje apareceria. O texto é o status (`variantsStatusText` ou, no modo fila, `queuedManagerStatus`), e `lyrics-variants-status` some enquanto o aviso está à vista. A principal é “Tentar salvar novamente” se `variantsCanRetrySave`, senão a de recarregar. A secundária, recarregar, só aparece junto da principal de tentar. Recarregar é “Recarregar do disco…” ou, sem faixa, “Descartar alterações…”, e abre a confirmação de hoje;
    2. linha de ações:
       - `lyrics-variant-search-lrclib` (Tonal, compacto, `search`, “Buscar no LRCLIB”, visível como hoje);
       - `lyrics-variant-add` (Tonal, compacto, `plus`);
       - `lyrics-variant-more` (`AuroraIconButton` `more`, nome `ControlsText.moreActions`). Abre `lyrics-variants-more-menu` com `lyrics-variant-save-current` (“Salvar letra atual”) e `lyrics-variant-generate-romaji` (“Gerar romaji”), com a visibilidade e o `enabled` de hoje. Some se os dois itens estão ocultos;
    3. `lyrics-variants-status`, o status do romaji e a dica `selectCurrentToSave`, como hoje;
    4. com mais de um resultado online: `lyrics-online-candidates` (`AuroraSelect`, rótulo “Resultado da busca”) e `lyrics-online-preview` numa superfície (`surfaceColor`, raio 10);
    5. `lyrics-variants-list` (`AuroraChoiceList`, rótulo `versionsTitle`) com as linhas de `variantRows()` de hoje:
       - título = nome (`titleObjectName: "lyrics-variant-name"`), detalhe = `rowDetails` de hoje;
       - selo `Sincronizada` ou `Texto simples` (Neutral) só nas versões salvas, pelo `synchronized` da tarefa 1;
       - `hasMore` só nas versões salvas, com `canEdit`;
    6. `lyrics-variants-hint` (`versionsHint`, `typeCaption`, `textSecondaryColor`).
  - **Menu da linha** `lyrics-variant-row-menu`:
    - `lyrics-variant-edit` (`pencil`, “Editar versão”, visível se `prepareVariantEdit` existe);
    - um separador;
    - `lyrics-variant-remove` (`trash`, perigo, “Excluir versão…”).

    O `id` alvo é o da linha que abriu o menu, não a escolhida. Editar abre o formulário `edit` dessa versão (`prepareVariantEdit(id)`; no modo fila, `prepareQueuedVariantEdit(token, id)`). Excluir abre a confirmação dessa versão.
  - **Confirmação** `lyrics-variant-confirm` (`AuroraConfirmDialog`, `destructive: true`; botões `-cancel` e `-confirm`, corpo `confirm-consequence`):

    | Modo | Pergunta | Corpo | Botão |
    |---|---|---|---|
    | excluir | `deleteVersionTitle` com o nome | `deleteTrackVersionAdvice` (`fillTwo`: versão, faixa) ou `deleteVersionAdvice` | `deleteAction` |
    | recarregar | `reloadLyrics` | `reloadAdvice` | `reload` |
    | descartar sem faixa | `abandonPending` | `abandonWithoutTrackAdvice` | `abandon` |

    `confirmEnabled` segue o `confirmCurrent` de hoje. O alvo some, e a confirmação se revoga.
  - **Abrir:** foco na lista se `canSelect`, senão na principal do aviso, senão no ×.
  - **Devolução de foco:**
    - itens de menu: ao ⋯ que abriu, ou à lista quando o menu veio do teclado ou do botão direito;
    - confirmação: a quem abriu (o botão do aviso ou a lista), ou ao × se ele sumiu;
    - formulário: `add` → `lyrics-variant-add`; `current` e `romaji` → `lyrics-variant-more`; `edit` → a lista, com o cursor na versão editada; `queued` como hoje.
  - **`childDialogOpen`** passa a incluir os dois menus e a confirmação.
- **Formulário de versão** (corpo na ordem; `AuroraTextField`, `AuroraSelect`, `AuroraTextArea`, `AuroraCheckBox`; os ids são os de hoje):
  1. `lyrics-variant-import-lrc` (Tonal, compacto, “Importar arquivo LRC…”/“Lendo arquivo LRC…”, nos modos de hoje);
  2. `lyrics-variant-name-input`;
  3. grade com `lyrics-variant-language-input` e `lyrics-variant-script-input` (uma coluna abaixo de 480 px);
  4. `lyrics-variant-kind-input` (`AuroraSelect`, `model: versionKinds`, `textRole: "label"`, `valueRole: "value"`);
  5. `lyrics-variant-source-input`;
  6. `lyrics-variant-content-input` (`AuroraTextArea`, `visibleLines: 8`, `wraps: true`, com o conselho do modo no `placeholderText`);
  7. `lyrics-variant-generated-input`;
  8. `lyrics-variant-timing-input` (só `edit`);
  9. o erro `lyrics-variant-form-error` (`AuroraFeedback` Error, com o texto `*Rejected` de hoje).

  - **Rodapé:** `lyrics-variant-save-copy` (Tonal, só `edit`) e `lyrics-variant-submit` (Primary), com o `enabled` de hoje.
  - **Ordem de Tab:** a visual do `AuroraDialog`. As cadeias `KeyNavigation` de hoje saem. No modo `romaji`, os campos `readOnly` continuam paradas; os desabilitados não são.
- **LRCLIB (`LyricsSearchDialog`):**
  - **Formulário** (`!showingResults`):
    - grade de 2 colunas (uma abaixo de 480 px) com `lyrics-query-title`, `lyrics-query-artist`, `lyrics-query-album` e `lyrics-query-duration` (`AuroraTextField`; a duração mantém o validador e o `inputMethodHints` de hoje pelo alias `input`);
    - `lyrics-query-notice`: linha com o ícone `lock` (14 px, `textSecondaryColor`), `recordingPrivacy` e, se `configuredLookup`, `exactPrivacy`.
  - **Rodapé do formulário:** `lyrics-query-exact` (Quiet, “Busca exata”, só `configuredLookup`) e `lyrics-query-submit` (Primary, “Buscar”, ícone `search`).
  - **Resultados** (`showingResults`):
    - `lyrics-recording-status`;
    - `lyrics-recording-choice` (`AuroraChoiceList`, `compact`, rótulo `recordings`). Cada linha tem:
      - título = `título · artista · álbum` (as partes vazias somem);
      - texto à direita = o tempo (`recordingTime`);
      - selos: `Sincronizada` se algum formato tem `synchronized`; `Instrumental`; e `duração diferente` (Warning) pela regra de hoje (mais de 3 s).
    - `lyrics-recording-format` (`AuroraSegmented`, rótulo `format`, opções = os `label` dos formatos). Só aparece com 2 ou mais formatos, com `currentIndex: -1` até a escolha (com 1 formato, ele é escolhido como hoje);
    - `lyrics-recording-preview` (`AuroraTextArea` `readOnly`, `wraps`, `visibleLines: 5`, `PlainText`);
    - `lyrics-recording-name` (`AuroraTextField`, “Nome da versão”, visível como hoje);
    - o status do salvamento.
  - **Rodapé dos resultados:**
    - `lyrics-query-edit` (Quiet, “Editar busca”);
    - `lyrics-recording-retry-save` (Tonal);
    - `lyrics-recording-save` (Tonal, `check`);
    - `lyrics-recording-use` (Primary, `play`, “Usar sem salvar”/“Marcar como instrumental”, só fora do modo gerenciado).
  - Escolher uma gravação faz o que o `onActivated` da `RecordingChoice` de hoje faz (revisão, formato único, nome sugerido).
  - **Foco:**
    - ao abrir, no título;
    - depois de “Buscar”, no `lyrics-query-edit`; “Editar busca” volta ao título;
    - quando os resultados chegam, o foco fica onde está.
  - Os modos gerenciado e da fila, a revogação e o `onClosed` (que chama `cancelRecordingSearch` e devolve o foco pelo `LyricsPanel`) não mudam.
- **Letra baixada:**
  - **Ordem visual do corpo:**
    1. o aviso de recuperação `download-lyrics-recovery` (`AuroraNotice`, Warning, texto `statusText`). A principal é `retryKeep` (“Tentar salvar novamente”) se `canRetrySave`, senão `discardAttempt` (“Descartar alterações…”). A secundária, `discardAttempt`, aparece só junto da principal de tentar e só com `pendingDiscardToken`. `download-lyrics-status` some enquanto o aviso está à vista;
    2. fora do modo colar, grade com `download-lyrics-title` e `download-lyrics-artist`;
    3. linha de ações:
       - `download-lyrics-search` (“Buscar letra”, `search`): Primary quando `!canSave`, senão Tonal;
       - `download-lyrics-paste` (Tonal, “Colar letra”/“Voltar à busca”);
       - `download-lyrics-open-letras-page` (Tonal, `external`);
    4. se `recordingSearchSupported` e fora do modo colar:
       - a nota de privacidade com `lock` (o texto de hoje);
       - `download-lyrics-search-recordings` (Quiet, “Ver outros resultados”);
       - `download-lyrics-close-recording-search` (Quiet, “Cancelar busca”/“Voltar ao resultado encontrado”);
    5. modo direto:
       - `download-lyrics-candidates` (`AuroraChoiceList`, rótulo `foundVersion`; título = o `label` do binding, sem selo);
       - a prévia `download-lyrics-preview` (`AuroraTextArea` `readOnly`, `PlainText`, `visibleLines: 6`), ou, com letra protegida, o crédito, o link e `download-lyrics-protected-preview` de hoje;
    6. modo gravações: `download-lyrics-recordings` (`AuroraChoiceList` como a do LRCLIB, com o `synchronized` da tarefa 1) e `download-lyrics-recording-formats` (`AuroraSegmented`, `-1` até a escolha);
    7. modo colar:
       - `download-lyrics-pasted-content` (`AuroraTextArea`, `visibleLines: 8`, `wraps`);
       - `download-lyrics-pasted-letras-source` (`AuroraCheckBox`, no lugar do `PreferenceToggle`);
    8. metadados, visíveis como hoje: `download-lyrics-version-name`; a grade com `download-lyrics-language` e `download-lyrics-script`; `download-lyrics-kind` (`AuroraSelect` com os três tipos, `currentIndex: -1` e `displayText` “Escolha o tipo” até a escolha);
    9. lote do Letras, visível como hoje:
       - `download-lyrics-staged` (“Prontas para salvar: %1”);
       - `download-lyrics-stage-version` (Tonal);
       - `download-lyrics-undo-staged-version` (Quiet).
  - **Rodapé:** `download-lyrics-dismiss` (Tonal, “Concluir revisão”) e `download-lyrics-save` (Primary quando `canSave`, `canSavePasted` ou há lote; senão Tonal).
  - **Descarte:** `download-lyrics-discard-confirmation` (`AuroraConfirmDialog`, `destructive: true`, pergunta `confirmDiscardAttempt`, corpo `discardAttemptAdvice`, botão `abandon`), com a revogação de hoje (`discardTargetCurrent`).
  - **Foco:**
    - ao abrir, no colado ou no título, como hoje;
    - a confirmação devolve o foco ao botão do aviso que a abriu, ou ao primeiro campo;
    - o `closed` devolve o foco a `restoreFocusItem` como hoje.
  - As cadeias `KeyNavigation` de hoje saem; a ordem de Tab é a visual.

### Ordem de Tab

| Tela | Ordem |
|---|---|
| Versões | `lyrics-variant-close` → [`lyrics-variants-recovery-primary` → `-secondary`] → `lyrics-variant-search-lrclib` → `lyrics-variant-add` → `lyrics-variant-more` → [`lyrics-online-candidates`] → `lyrics-variants-list` → volta ao × |
| Formulário | `lyrics-variant-cancel` → [`lyrics-variant-import-lrc`] → nome → idioma → escrita → tipo → [origem] → [conteúdo] → [gerado] → [tempos] → [`lyrics-variant-save-copy`] → `lyrics-variant-submit` |
| LRCLIB, formulário | `lyrics-query-cancel` → título → artista → álbum → duração → [`lyrics-query-exact`] → `lyrics-query-submit` |
| LRCLIB, resultados | `lyrics-query-cancel` → `lyrics-recording-choice` → [`lyrics-recording-format`] → [`lyrics-recording-preview`] → [`lyrics-recording-name`] → `lyrics-query-edit` → [retry] → [save] → [use] |
| Letra baixada | `download-lyrics-close` → [aviso] → [título → artista] → buscar → colar → [Letras] → [outros resultados / voltar] → [lista] → [formato] → [prévia ou link] → [colado → origem do Letras] → nome → idioma → escrita → tipo → [lote] → `download-lyrics-dismiss` → `download-lyrics-save` |

Entre colchetes: só quando visível e habilitado. Toda lista e toda chave segmentada é uma parada só.

### Janela de 720×520

- Os diálogos têm a largura `min(preferida, janela − 48)` e a altura `min(implícita, janela − 48, maximumHeight)`; o corpo rola.
- Abaixo de 480 px de corpo, as grades viram uma coluna.
- Levada pelo Tab, cada parada fica à vista com o anel de foco, pelo `reveal` do `AuroraDialog`.
- A lista das Versões mostra até 5 linhas e rola por dentro.

### Ids

| Diálogo | Mantidos | Novos | Saíram |
|---|---|---|---|
| Versões | `lyrics-variants-panel`, `-status`, `lyrics-online-candidates`, `lyrics-online-preview`, `lyrics-variant-search-lrclib`, `-add`, `-save-current` e `-generate-romaji` (agora itens do ⋯), `lyrics-variants-list`, `lyrics-variant-name`, `-edit` e `-remove` (agora itens do menu da linha), `-close` (o ×), `lyrics-variant-confirm` | `lyrics-variant-more`, `lyrics-variants-more-menu`, `lyrics-variants-list-more`, `lyrics-variant-row-menu`, `lyrics-variants-recovery` (`-primary`, `-secondary`), `lyrics-variants-hint`, `lyrics-variants-scroll`, `lyrics-variant-confirm-cancel`, `-confirm-confirm`, `confirm-consequence` | `lyrics-variant-retry`, `-reload`, `-confirm-submit`, `-confirm-text` |
| Formulário | `lyrics-variant-form`, `-import-lrc`, `-lrc-picker`, `-name-input`, `-language-input`, `-script-input`, `-kind-input`, `-source-input`, `-content-input`, `-generated-input`, `-timing-input`, `-queued-target`, `-form-scroll`, `-save-copy`, `-submit` | `lyrics-variant-cancel` (o ×), `lyrics-variant-form-error` | — |
| LRCLIB | `lyrics-query-dialog`, `-title`, `-artist`, `-album`, `-duration`, `-notice`, `-submit`, `-cancel` (o ×), `lyrics-recording-status`, `-choice`, `-format`, `-preview`, `-save`, `-retry-save`, `-use` | `lyrics-query-exact`, `lyrics-query-edit`, `lyrics-query-scroll`, `lyrics-recording-name` | — |
| Letra baixada | `download-lyrics-panel`, `-status`, `-title`, `-artist`, `-search`, `-paste`, `-open-letras-page`, `-search-recordings`, `-close-recording-search`, `-candidates`, `-recordings`, `-recording-formats`, `-preview`, `-provider-credit`, `-provider-link`, `-protected-preview`, `-pasted-content`, `-pasted-letras-source`, `-version-name`, `-language`, `-script`, `-kind`, `-stage-version`, `-undo-staged-version`, `-dismiss`, `-save`, `-close` (o ×), `-scroll`, `-discard-confirmation` | `download-lyrics-recovery` (`-primary`, `-secondary`), `download-lyrics-staged`, `download-lyrics-discard-confirmation-cancel`, `-confirm` | `download-lyrics-retry-save`, `-discard`, `-discard-cancel`, `-discard-confirm` |

### Textos novos e trocados

- **`LyricsText`:** aplicar exatamente a proposta do anexo em todas as linhas de `LyricsText.qml (51)`, salvo estas exceções:
  - `reviewSave` e `reviewLyricsSave` não mudam (ver “Escopo”);
  - `abandonChange` passa a “Descartar alterações…” e `discardAttempt` também, com reticências, porque abrem uma confirmação (glossário; ver “Achados”, 2);
  - `discardAttemptTitle` sai, porque fica sem uso: a confirmação usa `confirmDiscardAttempt` (“Descartar alterações?”);
  - `deleteVersionTitle` (“Excluir a versão “%1”?”) recebe o nome pela QML;
  - `deleteTrackVersionAdvice` é preenchido com `fillTwo`.
- **Chaves de `LyricsText` fora do anexo:**
  - `deleteVersion`: “Excluir versão…” (abre a confirmação);
  - `reloadFromDisk`: “Recarregar do disco…” (abre a confirmação);
  - `versionsHint` (novo): “Escolher uma versão já a usa. Editar e excluir ficam no ⋯ de cada versão (ou no botão direito).”;
  - `syncedChip` (novo): “Sincronizada”;
  - `plainTextChip` (novo): “Texto simples”.
- Toda chave que ficar sem uso na fatia sai no commit que deixou de usá-la, incluindo `trySave` ou `retryKeep` se um deles sobrar.
- **C++:** aplicar exatamente a proposta das seções `DownloadLyricsBinding.cpp (15)`, `LyricsBinding.cpp (31)`, `DownloadLyricsLookup.cpp (4)` e `QtLyricsService.cpp (2)`, mais a linha `LyricsBinding.cpp:1103` da regra R1. Envolva em `tr()` (ou `QCoreApplication::translate("QtLyricsService", …)` se a classe não for `QObject`) os 12 textos de `QtLyricsService.cpp`.

---

### Task 1: C++ — `synchronized` nas versões e nos formatos baixados

**Arquivos:**
- Modificar: `src/presentation/LyricsBinding.cpp` (`variantFields` passa a levar `synchronized`; `variantEditFields` deixa de inserir o seu) e `src/presentation/DownloadLyricsBinding.cpp` (`recordings()`: cada formato leva `synchronized`)
- Testes: `tests/qt/LyricsBindingTests.cpp`, `tests/qt/DownloadLyricsBindingTests.cpp` (confira os caminhos)

**Interfaces:**
- Produz:
  - `lyrics.variants[i].synchronized: bool` e `lyrics.queuedManagerVariants[i].synchronized: bool`, verdadeiro quando o conteúdo tem tempos LRC;
  - `downloads.lyrics.recordings[i].formats[j].synchronized: bool`, como já existe em `LyricsBinding::recordingCandidates`.

- [ ] **Passo 1: testes que falham.**
  - Em `LyricsBindingTests`: uma versão com `[00:01.00]` tem `synchronized == true` em `variants()` e em `queuedManagerVariants()`; uma versão de texto simples tem `false`; `prepareVariantEdit` continua devolvendo `synchronized`.
  - Em `DownloadLyricsBindingTests`: um resultado com um formato sincronizado e outro simples devolve `[true, false]` na ordem, ao lado dos `label`.
- [ ] **Passo 2: ver falhar** (linha “C++ da letra”).
- [ ] **Passo 3: implementar.** Use o `parseLrc` que `variantEditFields` já usa.
- [ ] **Passo 4: ver passar** a linha “C++ da letra”.
- [ ] **Passo 5: commit** `feat: informa se cada versão e cada formato baixado têm tempos`

### Task 2: C++ — textos revistos da letra

**Arquivos:**
- Modificar: `src/presentation/LyricsBinding.cpp`, `src/presentation/DownloadLyricsBinding.cpp`, a origem de `DownloadLyricsLookup.cpp` e a de `QtLyricsService.cpp` (confira os caminhos), mais `docs/user-guide.md` se ele cita algum desses textos
- Testes: `LyricsBindingTests.cpp`, `DownloadLyricsBindingTests.cpp`, `DownloadLyricsLookupTests.cpp`, `QtLyricsServiceTests.cpp` e os QML que fixam algum desses textos (grep pelo texto de hoje)

**Interfaces:** nenhuma nova. Os textos são os de “Textos novos e trocados”, parte C++.

- [ ] **Passo 1: pinos que falham.**
  - Para cada linha das quatro seções do anexo, um `QCOMPARE` (ou `CHECK`) do texto inteiro novo, no teste que já chega àquele caminho. Os erros do LRCLIB pedem um teste por tipo de falha, nos dois bindings.
  - Os três pinos parciais que quebram são trocados por pinos do texto inteiro:
    - `LyricsBindingTests.cpp:1589` (`"outra faixa"`);
    - `:1711` (`"pendente"`);
    - `DownloadLyricsLookupTests.cpp:110` (`"indispon"`).
  - Uma linha que nenhum teste alcança sem estrutura nova vai no relato como **sem pino**, com o motivo.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** as trocas, a linha R1 e o `tr()` dos 12 textos de `QtLyricsService`. O `.ts` não muda.
- [ ] **Passo 4: ver passar:**
  - a linha “C++ da letra”;
  - o contrato;
  - `tst_lyrics`, `tst_lyrics_variants`, `tst_download_lyrics` e `tst_downloads`, que mostram textos do binding.
- [ ] **Passo 5: commit** `fix: revê os textos da letra que vêm do C++`

### Task 3: peças — lista de escolha única, chave sem escolha, foco do diálogo e cadeado

**Arquivos:**
- Criar: `src/ui/qml/AuroraChoiceList.qml` (em `cmake/RcMusicUi.cmake`) e `assets/icons/lock.svg`
- Modificar:
  - `src/ui/qml/AuroraSegmented.qml` (`currentIndex: -1`);
  - `src/ui/qml/AuroraDialog.qml` (`previousFocus = null` depois de devolver o foco; o comentário de `restoresFocus` diz que o Qt devolve o foco sozinho quando ele ainda está no popup);
  - `docs/ui-tests.md` (“Peças Aurora”).
- Testes: `tests/ui/quick/tst_aurora_choices.qml`, `tst_aurora_dialogs.qml`, `tst_shell_icons.qml`, `tst_color_contrast.qml`

**Interfaces:**
- Produz: `AuroraChoiceList` como em “Decisões”; `AuroraSegmented.currentIndex: -1` (nenhuma marcada); o ícone `lock`.

- [ ] **Passo 1: testes que falham.** Em `tst_aurora_choices.qml`, com uma lista de 8 linhas (`maximumVisibleRows: 5`), duas com `hasMore` e uma com selos e texto à direita:
  - `test_choiceListIsOneTabStopWithItsRows`: Tab entra na lista, e o próximo Tab sai; `Accessible.role` é `List`, com nome `label`; a linha marcada tem `Accessible.selected`; o nome de uma linha é `título · detalhe · 3:37`, e a descrição traz os selos com “ · ”;
  - `test_choiceListMovesWithoutChoosing`: ↓, ↑, Home e End mudam `currentIndex` e nunca emitem `chosen`; Enter e Espaço emitem `chosen(index, key)` da linha do cursor; clicar numa linha emite `chosen` dela; `restoreCursor("k3")` põe o cursor na linha `k3`;
  - `test_rowMoreAndContextMenuDoNotChoose`: o ⋯ só existe em linhas com `hasMore`; clicar nele emite `moreRequested(index, key, opener, false)`, não `chosen`, e não tira o foco da lista; o botão direito numa linha emite `moreRequested(…, false)`; Menu e Shift+F10 emitem `moreRequested(cursor, …, true)`; numa linha sem `hasMore`, nada;
  - `test_choiceListShowsAtMostItsVisibleRowsAndScrolls`: `implicitHeight` cobre 5 linhas; End leva a linha 8 à vista; `itemAtIndex(7)` existe e `itemAtIndex(0)` pode não existir (`cacheBuffer: 0`); a linha marcada tem fundo `selectionColor`; `compact` dá linhas de 46 px, e o padrão, de 58;
  - `test_segmentedWithoutChoiceMarksNothing`: `AuroraSegmented` com `currentIndex: -1` não tem opção `checked`; Tab entra na primeira opção; Espaço a escolhe e emite `activated(0)`.

  Em `tst_aurora_dialogs.qml`: `test_restoredFocusIsNotRestoredTwice`. Abra o diálogo a partir de A, feche (o foco volta a A), mova o foco para B e chame `close()` de novo, ou feche um segundo diálogo empilhado: o foco continua em B.

  Em `tst_color_contrast.qml`: o anel do rádio desligado tem 3:1 sobre `surfaceRaisedColor` nos dois temas.

  Em `tst_shell_icons.qml`: `lock` no catálogo.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar.** O teclado copia o comportamento de `LyricsVariantsPanel.qml:713-739` (cursor separado da escolha). O ⋯ é `activeFocusOnTab: false`. O hover vem da `AuroraInteraction`.
- [ ] **Passo 4: ver passar:**
  - `tst_aurora_choices`, `tst_aurora_dialogs`, `tst_shell_icons` e `tst_color_contrast`;
  - os consumidores do segmentado: `tst_settings`, `tst_library`, `tst_listening_room` e `tst_downloads`;
  - os consumidores do diálogo: `tst_track_details`, `tst_profile`, `tst_playlists` e `tst_listening_room_roles`;
  - a linha “Congelados” e o contrato.
- [ ] **Passo 5: commit** `feat: cria a lista de escolha única, aceita chave sem escolha e não devolve o foco duas vezes`

### Task 4: Versões no diálogo Aurora

**Arquivos:**
- Modificar:
  - `src/ui/qml/LyricsVariantsPanel.qml` (raiz e painel; o formulário fica para a tarefa 5, só trocando o que a raiz exige);
  - `src/ui/qml/LyricsText.qml` (chaves das Versões e da confirmação);
  - `src/ui/qml/LyricsPanel.qml` (só se `childDialogOpen` ou o retorno de foco pedirem).
- Testes: `tests/ui/quick/tst_lyrics_variants.qml`

**Interfaces:**
- Consome: `AuroraChoiceList` (tarefa 3), `AuroraDialog`, `AuroraConfirmDialog`, `AuroraNotice`, `AuroraMenu`, `AuroraSelect`, `AuroraButton`, `AuroraIconButton` e `synchronized` (tarefa 1).
- Produz: a interface pública de hoje do `LyricsVariantsPanel`, mais os ids da tabela.

- [ ] **Passo 1: testes que falham.** Adapte os testes de hoje com a mesma força:
  - `openPanel` e `rowAt` usam `lyrics-variants-list` (`rowAt` da peça);
  - os cliques em `-save-current` e `-generate-romaji` passam por `lyrics-variant-more`, esperando o menu `opened`;
  - os cliques em `-edit` e `-remove` passam pelo ⋯ da linha;
  - a confirmação usa `-confirm-confirm` e `confirm-consequence`;
  - a recuperação usa `lyrics-variants-recovery-primary` e `-secondary`;
  - os textos fixados passam aos do anexo:
    - “Descartar alterações…”;
    - “Descartar alterações?”;
    - o corpo de `abandonWithoutTrackAdvice`, com os trechos “Nenhuma faixa está selecionada para recarregar” e “se parte delas já tiver sido gravada”;
    - o botão “Descartar alterações”;
  - `test_busyAndPendingChangesBlockMutationsButAllowExplicitRetry` passa a exigir que as duas ações do aviso tenham tamanho e não se sobreponham;
  - `test_keyboardCanChooseASavedVersionWithoutTransportShortcuts` passa a exigir a ordem de Tab da tabela (a lista, depois o ×), com as mesmas teclas e a mesma virtualização (`itemAtIndex(16) === null` com o cursor no topo).

  Testes novos:
  - `test_versionsHeaderActionsAndHint`: sobretítulo “Letra”, título “Versões da letra”, subtítulo `título · artista`; “Buscar no LRCLIB” e “Adicionar versão” são Tonal compactos; o ⋯ tem nome “Mais ações” e abre “Salvar letra atual” e “Gerar romaji” com o `enabled` de hoje; `lyrics-variants-hint` mostra `versionsHint`; não há botão “Fechar” no rodapé;
  - `test_rowsShowSyncChipsAndOnlySavedVersionsHaveMore`: versões salvas com selo “Sincronizada” ou “Texto simples” e ⋯; as linhas “Letra do arquivo ou da busca” e “Sem letra” sem selo e sem ⋯;
  - `test_rowMenuActsOnItsOwnVersionAndRevokesWhenItLeaves`: com a versão 1 marcada, o ⋯ da versão 2 → “Editar versão” chama `prepareVariantEdit("2")`; o ⋯ da versão 2 → “Excluir versão…” abre a confirmação com “Excluir a versão “<nome 2>”?” e confirmar chama `removeVariant("2")`; a seleção continua na 1. Com o menu ou a confirmação abertos e a versão 2 removida do modelo pelo backend, o menu fecha, a confirmação fica sem confirmar, e nada é chamado;
  - `test_rightClickAndMenuKeyOpenTheRowMenuWithoutChoosing`: o botão direito na versão 2 e Shift+F10 com o cursor nela abrem `lyrics-variant-row-menu` sem chamar `selectVariant`; Esc devolve o foco à lista;
  - `test_menusAndConfirmationKeepShortcutsOffAndEscapeClosesOnlyTheInnermost`: com o ⋯ do topo, o menu da linha e a confirmação abertos (um por vez), `shell.windowShortcutsEnabled` é falso, Espaço não pausa, e Esc fecha só o popup, com as Versões ainda abertas;
  - `test_recoveryNoticeCarriesTheRecoveryActions`: com mudança pendente e `variantsCanRetrySave`, o aviso mostra o status, “Tentar salvar novamente” (principal) e “Recarregar do disco…”, e o `lyrics-variants-status` está oculto; sem `canRetrySave`, a principal é “Recarregar do disco…”; sem faixa, “Descartar alterações…”; a confirmação de excluir é `destructive` (botão `DangerFilled`);
  - `test_minimumWindowContainsThePanelAndScrollableEditor` (de hoje) ganha: com 18 linhas e o aviso a 720×520, as Versões cabem na janela e cada parada levada pelo Tab fica à vista.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. A lógica de hoje fica: `variantRows`, `rowDetails`, `canSelect`, `canEdit`, `confirmCurrent`, os modos da fila e a revogação.
- [ ] **Passo 4: ver passar:**
  - `tst_lyrics_variants`;
  - `tst_lyrics`;
  - `tst_aurora_composition` e `tst_local_queue_menu_context` (as entradas pela fila e pela Início);
  - a linha “Casca”, a linha “Congelados” e o contrato.
- [ ] **Passo 5: commit** `feat: mostra as Versões da letra em lista de escolha, com menu por versão e aviso de recuperação`

### Task 5: formulário de versão nas peças Aurora

**Arquivos:**
- Modificar: `src/ui/qml/LyricsVariantsPanel.qml` (`formDialog`), `src/ui/qml/LyricsText.qml` (chaves do formulário)
- Testes: `tests/ui/quick/tst_lyrics_variants.qml`, `tst_lyrics.qml` (`test_japaneseLyricsOfferRomajiAndReturnFocusAfterReview`)

**Interfaces:**
- Consome: `AuroraDialog`, `AuroraTextField`, `AuroraSelect`, `AuroraTextArea`, `AuroraCheckBox`, `AuroraFeedback`, `AuroraButton`.
- Produz: o `formDialog` com os ids da tabela e o `openForm(mode)` de hoje.

- [ ] **Passo 1: testes que falham.** Adapte os testes de hoje com a mesma força: o tipo é `AuroraSelect` (`currentIndex`, `currentText`); o conteúdo e os campos continuam com `text` e `readOnly`. Testes novos:
  - `test_formUsesAuroraFieldsAndShowsItsError`: rótulos visíveis acima dos campos; o tipo em `AuroraSelect`; “Importar arquivo LRC…” Tonal; uma recusa do backend mostra `lyrics-variant-form-error` (Error), com o texto do modo (por exemplo, `addRejected` novo: “Não foi possível adicionar a versão. Confira o nome e o texto; o texto pode ter passado do tamanho permitido.”); não há botão “Cancelar” no rodapé, e o × (`lyrics-variant-cancel`) rejeita;
  - `test_formTabFollowsTheVisualOrder`: a ordem de Tab da tabela nos modos `add`, `edit` e `romaji` (o romaji pula os desabilitados);
  - `test_formFocusReturnsToItsOpener`: `add` → `lyrics-variant-add`; `current` (pelo ⋯) → `lyrics-variant-more`; `edit` (pelo menu da linha) → a lista, com o cursor na versão editada; `queued` como hoje.

  Os pinos de texto do formulário passam ao anexo: `pasteAdvice`, `lyricsOrLrc`, `generatedText`, `optionalOrigin`, `importLrc`, `readingLrc`, `selectLrc` e os quatro `*Rejected`.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. Os `enabled`, os modos, o seletor `.lrc` e os tokens de hoje ficam.
- [ ] **Passo 4: ver passar** `tst_lyrics_variants`, `tst_lyrics`, a linha “Casca”, a linha “Congelados” e o contrato.
- [ ] **Passo 5: commit** `feat: monta o formulário de versão com as peças de campo do Aurora`

### Task 6: LRCLIB num arquivo próprio e no diálogo Aurora

**Arquivos:**
- Criar: `src/ui/qml/LyricsSearchDialog.qml` (em `cmake/RcMusicUi.cmake`)
- Modificar: `src/ui/qml/LyricsPanel.qml` (o `queryDialog` passa a ser um `LyricsSearchDialog`), `src/ui/qml/LyricsText.qml` (chaves do LRCLIB)
- Testes: `tests/ui/quick/tst_lyrics.qml`, `tst_lyrics_variants.qml`

**Interfaces:**
- Consome: `AuroraChoiceList`, `AuroraSegmented` (`-1`), `lock` (tarefa 3), `AuroraDialog`, `AuroraTextField`, `AuroraTextArea`, `AuroraButton`.
- Produz: `LyricsSearchDialog` com:
  - `required contract`;
  - `property var backend`;
  - `property string variantsManagerToken` (ligado a `variantsPanel.managerToken`);
  - as funções e propriedades de hoje: `openForTarget(managed, token, title, artist, album, durationMs, displayTitle)`, `managedTarget`, `managerToken`, `queuedTarget`, `targetAvailable`, `showingResults`, `searching` e `closeIfTargetUnavailable()`.

  `LyricsPanel` mantém `id: queryDialog` e o seu `onClosed`.

- [ ] **Passo 1: refatoração.**
  - Mova o `queryDialog` e os componentes inline `QueryLabel`, `QueryField`, `QueryMetadataField` e `RecordingChoice` para `LyricsSearchDialog.qml`, sem mudar comportamento, ids ou aparência.
  - As referências a `variantsPanel` dentro dele passam pelas propriedades da interface. O roteamento de foco do `closed` fica no `LyricsPanel`.
  - `tst_lyrics` e `tst_lyrics_variants` verdes antes e depois.
  - Commit: `refactor: tira a busca no LRCLIB do LyricsPanel para um arquivo próprio`.
- [ ] **Passo 2: testes que falham.** Adapte os testes de hoje com a mesma força:
  - `lyrics-recording-choice` passa a ser a lista: `rows.length`, o título da linha 1 e `chosen` no lugar de `count`, `textAt` e `activated`;
  - `lyrics-recording-preview` continua `PlainText`;
  - o foco depois de “Buscar” passa a `lyrics-query-edit`;
  - o Esc durante a busca continua cancelando e devolvendo o foco.

  Testes novos:
  - `test_searchFormHasGridPrivacyLockAndOnePrimary`: sobretítulo “Buscar letra online”, título “Buscar no LRCLIB”, subtítulo “Salvar letra em “<faixa>”” só no modo gerenciado; os quatro campos em duas colunas a 1440 × 900 e em uma a 720 × 520; `lyrics-query-notice` com o ícone `lock`; “Busca exata” é Quiet e só aparece com o LyricFind configurado; “Buscar” é o único `Primary`;
  - `test_recordingsAreAChoiceListWithChips`: com três gravações (uma sincronizada, uma com 15 s de diferença e uma instrumental), as linhas têm `título · artista · álbum`, o tempo à direita e os selos “Sincronizada”, “duração diferente” (Warning) e “Instrumental”; escolher a linha 2 faz o que o `activated(2)` de hoje fazia;
  - `test_formatIsASegmentedChoiceWithoutDefault`: com dois formatos, `lyrics-recording-format` começa sem escolha, e “Usar sem salvar” e “Salvar versão” ficam desabilitados até escolher; com um formato, a chave some e o formato é escolhido;
  - `test_onlyOnePrimaryActionAtATime`: no formulário, só “Buscar” é `Primary`; nos resultados fora do modo gerenciado, só “Usar sem salvar” (ou “Marcar como instrumental”); no modo gerenciado, nenhum `Primary`, com “Salvar versão” Tonal;
  - `test_searchFitsTheMinimumWindow`: a 720×520, com resultados, chave, prévia e nome, o diálogo cabe, e cada parada levada pelo Tab fica à vista.

  Os pinos de texto passam ao anexo: “Título”, “Digite o título”, “Digite o artista”, “Escolha a gravação”, “Escolha o formato”, “Busca exata”, “Usar sem salvar”, `exactPrivacy` e `saveForTrack` com aspas.
- [ ] **Passo 3: ver falhar.**
- [ ] **Passo 4: implementar** conforme as “Decisões”. `recordingLabel` sai e dá lugar ao mapeamento para as linhas. As regras de revisão, revogação e “duração diferente” ficam.
- [ ] **Passo 5: ver passar** `tst_lyrics`, `tst_lyrics_variants`, a linha “Casca”, a linha “Congelados” e o contrato.
- [ ] **Passo 6: commit** `feat: mostra a busca no LRCLIB com gravações em lista, formato em chave e um botão principal`

### Task 7: Letra baixada — diálogo, busca e resultados

**Arquivos:**
- Modificar: `src/ui/qml/DownloadLyricsPanel.qml` (raiz, campos, busca, modo direto, modo gravações, metadados e rodapé) e `src/ui/qml/LyricsText.qml` (chaves da busca)
- Testes: `tests/ui/quick/tst_download_lyrics.qml`, `tst_downloads.qml`

**Interfaces:**
- Consome: `AuroraChoiceList`, `AuroraSegmented` (`-1`), `lock`, `AuroraDialog`, `AuroraTextField`, `AuroraTextArea`, `AuroraSelect`, `AuroraButton`, `synchronized` (tarefa 1).
- Produz: a interface pública de hoje do `DownloadLyricsPanel`, com os ids da tabela.

- [ ] **Passo 1: testes que falham.** Adapte os testes de hoje com a mesma força:
  - `candidates`, `recordings` e `recording-formats` passam à API da lista e da chave:
    - `rows` e `chosen` no lugar de `textAt`, `activated` e `currentIndex`;
    - “sem escolha” no lugar de `displayText`;
  - `kind` continua um `ComboBox` (`AuroraSelect`) e começa em “Escolha o tipo”;
  - `field("save").text` passa a “Salvar como nova versão”;
  - o “Fechar” é o ×;
  - em `tst_downloads`, os testes de abrir a letra pelo aviso e pelo ⋯ passam como estão (`objectName`, `opened`, `aboutToShow`, ordem menu → diálogo, foco de volta).

  Testes novos:
  - `test_downloadedLyricsHeaderAndActions`: sobretítulo “Letra”, título “Letra da faixa baixada”, subtítulo `título · artista`; título e artista em grade; “Colar letra” e “Abrir no Letras.mus.br” são Tonal; a nota com `lock`; “Ver outros resultados” é Quiet;
  - `test_downloadedLyricsHasOnePrimaryAction`: sem o que salvar, “Buscar letra” é o único `Primary`; com um candidato escolhido e nome e tipo preenchidos, “Salvar como nova versão” é o único `Primary`, e “Buscar letra” é Tonal;
  - `test_recordingsAndFormatsAreChoices`: no modo gravações, as linhas têm selos e tempo; o formato começa sem escolha; a prévia sai só com gravação e formato escolhidos, como hoje.

  Os pinos de texto passam ao anexo: “Ver outros resultados”, “Voltar ao resultado encontrado”, `lookupPrivacy` e “Tipo de versão”/“Escolha o tipo”.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”, sem o modo colar, o lote e o descarte (tarefa 8). Eles continuam funcionando com as peças de hoje até lá.
- [ ] **Passo 4: ver passar:**
  - `tst_download_lyrics`, `tst_downloads` e `tst_downloads_fixture` (o fixture da Atividade abre este diálogo pelo `downloads-lyrics`);
  - a linha “Congelados” e o contrato.
- [ ] **Passo 5: commit** `feat: mostra a letra da faixa baixada no diálogo Aurora, com resultados em lista`

### Task 8: Letra baixada — colar, lote do Letras, recuperação e descarte

**Arquivos:**
- Modificar: `src/ui/qml/DownloadLyricsPanel.qml` (modo colar, lote, aviso de recuperação e confirmação) e `src/ui/qml/LyricsText.qml` (chaves do lote e do descarte)
- Testes: `tests/ui/quick/tst_download_lyrics.qml`

**Interfaces:**
- Consome: `AuroraNotice`, `AuroraConfirmDialog`, `AuroraTextArea`, `AuroraCheckBox`.
- Produz: os ids da tabela para o colar, o lote, o aviso e o descarte.

- [ ] **Passo 1: testes que falham.** Adapte com a mesma força:
  - `test_discardDraftRequiresKeyboardConfirmationAndKeepsReviewOpen`:
    - a confirmação é `download-lyrics-discard-confirmation`, aberta pela ação do aviso;
    - o foco inicial fica em `-cancel`; Tab vai a `-confirm`; Enter confirma;
    - o foco volta ao aviso ou ao primeiro campo;
    - o nome do botão é “Descartar alterações…”;
  - `test_retrySaveIsSeparateFromLookup`: a ação de tentar passa a ser `download-lyrics-recovery-primary`, com “Tentar salvar novamente”;
  - `test_letrasVersionsAreSubmittedTogether`: `download-lyrics-staged` mostra “Prontas para salvar: 2”, e a origem do Letras é uma `AuroraCheckBox`;
  - `test_dialogFitsTheMinimumWindowAndItsFormCanScroll`: também no modo colar, com o lote à vista; `field("scroll")` é a rolagem do diálogo.

  Testes novos:
  - `test_recoveryNoticeCarriesRetryAndDiscard`: com `canRetrySave` e `pendingDiscardToken`, o aviso mostra `statusText`, “Tentar salvar novamente” (principal) e “Descartar alterações…” (secundária), e `download-lyrics-status` está oculto; só com o token, a principal é “Descartar alterações…”; a confirmação é `destructive`, com “Descartar alterações?” e o corpo do anexo;
  - `test_staleDiscardConfirmationIsRevoked`: com a confirmação aberta e o token trocado pelo backend, confirmar não chama `discardPendingSave` (mesma força de `test_staleDraftConfirmationCannotDiscard`).

  Os pinos de texto passam ao anexo: “Salvar versões”, “Salvar como nova versão”, “Tentar salvar novamente”, “Prontas para salvar: %1” e `discardAttemptAdvice`.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. `discardAttemptTitle` sai do catálogo, e `PreferenceToggle` e as peças internas sem uso saem do arquivo.
- [ ] **Passo 4: ver passar** `tst_download_lyrics`, `tst_downloads`, `tst_downloads_fixture`, a linha “Congelados” e o contrato.
- [ ] **Passo 5: commit** `feat: leva a recuperação e o descarte da letra baixada para o aviso e a confirmação do Aurora`

### Task 9: gaveta da Letra — pendências dos planos 3 e 6

**Arquivos:**
- Modificar: `src/ui/qml/LyricsReader.qml` e `src/ui/qml/LyricsPanel.qml` (só os pontos abaixo)
- Testes: `tests/ui/quick/tst_lyrics.qml`

As pendências, das notas dos planos 3 e 6, com o estado conferido no passo 1:
1. “Voltar ao verso atual” e o botão do LyricFind da gaveta usam `AccessibleTransportButton` (`LyricsPanel.qml` ~`:407` e `LyricsReader.qml:314`). Passam a `AuroraButton` (Tonal, compacto), com o mesmo nome acessível e o mesmo `objectName`. Os usos que só existem na faixa legada do fixture (`!editorial`) não mudam.
2. O ⋯ da gaveta (`LyricsReader.qml:237`) abre com `moreMenu.popup(…)`. Passa a `openFrom(moreButton, …, keyboard)`, como os menus da fatia 6: o foco volta ao ⋯ e o teclado abre com o primeiro item focado.
3. Os espaçamentos literais 6 e 2 da barra da gaveta (`LyricsReader` ~`:202` e ~`:241`) passam a tokens ou múltiplos de `spacingUnit`.
4. `lyrics-drawer-status` repete o sobretítulo “Letra sincronizada”. O status some quando é igual ao sobretítulo.
5. Os versos clicáveis perderam o hover no Aurora. Voltam a ter o hover da `AuroraInteraction`.
6. Com título e artista vazios, o subtítulo da gaveta fica “Versão: X · ”. As partes vazias somem, sem separador solto.

- [ ] **Passo 1: confira** cada item no código. O que já estiver resolvido vai ao relato como “já resolvido”, sem mudança.
- [ ] **Passo 2: testes que falham** em `tst_lyrics.qml`, um por item aberto:
  - `test_drawerButtonsUseAuroraButtons`;
  - `test_drawerMoreMenuOpensFromItsButtonAndReturnsFocus` (Enter no ⋯ abre com `lyrics-drawer-romaji` focado; Esc devolve o foco ao ⋯);
  - `test_drawerStatusDoesNotRepeatTheEyebrow`;
  - `test_clickableVersesShowHover`;
  - `test_drawerSubtitleSkipsEmptyParts`.

  O item 3 é mecânico e não pede teste.
- [ ] **Passo 3: ver falhar.**
- [ ] **Passo 4: implementar.**
- [ ] **Passo 5: ver passar:**
  - `tst_lyrics`;
  - `tst_lyrics_reader` (congelado, sem edição);
  - `tst_color_contrast` e `tst_aurora_composition`;
  - a linha “Congelados” e o contrato.
- [ ] **Passo 6: commit** `fix: acerta botões, menu, status, hover e subtítulo da gaveta da Letra`

### Task 10: capturas, documentação e validação da fatia

**Arquivos:**
- Modificar: `tests/ui/quick/tst_lyrics_variants.qml`, `tst_lyrics.qml`, `tst_downloads.qml` (capturas), `docs/ui-tests.md`, `docs/user-guide.md`
- Criar: `tests/ui/quick/tst_lyrics_dialogs_contrast.qml`, só com as capturas em alto contraste (a 2ª casca no mesmo processo abortou `tst_track_details` no plano 11)
- Capturas em `out/product/ui-redesign-captures/letras` (não versionadas)

- [ ] **Passo 1: capturas.** No molde de `tst_track_details::test_detailsCaptures` (`RC_MUSIC_UI_ARTIFACT_DIR`, `driver.artifactPath`, `tryVerify` em `opened`, `waitForPolish`, sem espera fixa), a 1440×900 e a 720×520, nos temas claro e escuro, grave estas cenas:
  - `versoes`: 5 linhas, a 2ª marcada, o menu da 3ª aberto;
  - `versoes-aviso`: o aviso de recuperação;
  - `formulario`: o formulário `add` com o erro à vista;
  - `lrclib`: resultados com os três selos, a chave e a prévia;
  - `baixada`: o modo direto com um candidato escolhido;
  - `baixada-colar`: o modo colar com duas versões no lote.

  Os nomes ficam `aurora-letras-<cena>-<1440|720>-<light|dark>.png`. Em `tst_lyrics_dialogs_contrast.qml`, grave `versoes` e `lrclib` em alto contraste (`-1440-hc`).

  Abra as 26 imagens e confira:
  - que batem com `dialogos.mjs`, salvo o que as “Decisões” e os “Achados” tiram;
  - que nenhum texto fica cortado sem elipse nem sobreposto, e nada sai da janela a 720×520;
  - que o rádio, os selos, o aviso e o botão de perigo aparecem nas cores certas nos dois temas.
- [ ] **Passo 2: `docs/ui-tests.md`.** Acrescente a seção “Diálogos de letra (fatia 12)”, no formato da “Configurações, perfil e detalhes (fatia 11)”, com:
  - por que não há ramo de fixture;
  - os arquivos novos (`AuroraChoiceList`, `LyricsSearchDialog`, `tst_lyrics_dialogs_contrast.qml`) e o ícone `lock`;
  - a descrição de cada diálogo, com ids e testes;
  - a ordem de Tab, a regra de 720×520 e a tabela de ids;
  - que nenhum teste toca som nem usa rede;
  - as capturas.

  Em “Peças Aurora”, acrescente a `AuroraChoiceList`, a chave sem escolha e o foco devolvido uma vez.

  Em `docs/user-guide.md`, atualize as seções das versões da letra, da busca no LRCLIB e da letra da faixa baixada:
  - o ⋯ de cada versão e o botão direito;
  - o aviso de recuperação;
  - “Usar sem salvar”;
  - os nomes novos.
- [ ] **Passo 3: validação da fatia:**
  - cada arquivo de `tests/ui/quick` num processo próprio, com `QT_FATAL_WARNINGS=1` (0 failed em cada). Rode também o `rc_music.ui.quick` de processo único uma vez;
  - o aborto `AuroraInteraction` é registrado como em “Comandos”, nunca filtrado;
  - a linha “C++ da letra”, `rc_music.ui.contract` e `rc_music.ui.build-boundary`;
  - os smokes, depois de recompilar `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests`;
  - `all_qmllint`, onde só vale o aviso antigo de `NavigationButton.qml:2`.

  Relate à parte o que passou, o que falhou e o que ficou pendente. Riscos residuais:
  - nenhum LRCLIB, Letras ou LyricFind real foi usado;
  - o seletor `.lrc` nativo só foi exercitado pelos testes;
  - nenhum leitor de tela real foi usado (os selos na descrição e o aviso como `AlertMessage` ficam para a passada de acessibilidade);
  - nenhum som tocou.
- [ ] **Passo 4: commit** `test: grava as capturas dos diálogos de letra e documenta a fatia 12`

---

## Pendências de planos anteriores

Entram nesta fatia:
- **Plano 3:** os seis itens da “Fatia 12 (diálogos da letra)” (tarefa 9).
- **Plano 6:** o ⋯ da gaveta passa a `openFrom` (tarefa 9).
- **Plano 1:** M6, o ⋯ do `AuroraNotice` nas Versões, sai como **fechado**. As Versões têm duas ações de recuperação, que cabem como principal e secundária do aviso. O spec pede o ⋯ do aviso só na Atividade (`:297`).
- **Plano 11:** o foco movido duas vezes pelo `AuroraDialog` (`previousFocus`) e o comentário de `restoresFocus` (tarefa 3). A fatia empilha diálogos, e o defeito passaria a aparecer.

Continuam onde estão:
- **Plano 7:** `AuroraTextArea` sem `errorText` (passada de acessibilidade). Os erros dos formulários usam `AuroraFeedback` abaixo.
- **Plano 9:** a contagem de letras da Atividade (pergunta ao mantenedor).
- **Plano 3, passada de acessibilidade:** o Esc fora da gaveta; o foco das Versões e da Busca abertas pelo “Revisar” da linha; os atalhos com o foco no leitor.
- **Fatia 14:** os demais itens de peças.

## Achados do rascunho

Os padrões abaixo valem até a resposta do mantenedor, no fim da fatia.

1. **Fixture da Atividade.** A Letra baixada também muda no fixture (`DownloadsLegacyContent` abre o mesmo diálogo). O spec diz que o fixture não muda, mas nenhum teste congelado abre esse diálogo, e manter uma cópia legada de 850 linhas criaria duas implementações da mesma lógica de tokens. Padrão: muda no lugar. Custo se errado: um `Loader` duplo com o arquivo de hoje copiado para o fixture.
2. **Reticências.** O anexo propõe “Descartar alterações” sem reticências para `abandonChange` e `discardAttempt`, mas os dois abrem confirmação. O glossário pede “…” nesse caso, como em “Limpar fila…” e “Fechar sala…”. Padrão: com reticências, também em “Excluir versão…” e “Recarregar do disco…”. Os botões de confirmar ficam sem reticências.
3. **Textos fora do anexo:** `versionsHint`, os selos “Sincronizada” e “Texto simples”, e o uso de `ControlsText.moreActionsFor` (“Mais ações para %1”) no ⋯ de cada versão. Padrão: os do mockup e do catálogo.
4. **Detalhes das linhas fixas.** O mockup mostra “Letra que veio com o arquivo” e “Não mostrar letra para esta faixa” como detalhe das linhas “Letra do arquivo ou da busca” e “Sem letra”. Esses textos não estão no anexo. Padrão: as linhas ficam sem detalhe.
5. **Editar e excluir qualquer versão.** Hoje só se edita ou exclui a versão em uso. O spec põe as ações no ⋯ de cada versão, e o plano faz isso (a escolha não muda). Padrão: como o spec.
6. **Subtítulo do LRCLIB fora do modo gerenciado.** O mockup só mostra o modo gerenciado (“Salvar letra em …”). Padrão: vazio fora dele.
