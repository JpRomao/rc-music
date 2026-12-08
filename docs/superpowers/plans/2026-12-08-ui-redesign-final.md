# Redesenho Aurora, fatia 14: passada final — plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para executar este plano tarefa por tarefa. Os passos usam caixas (`- [ ]`) para acompanhamento.

**Objetivo:** fechar o redesenho Aurora antes do aceite visual do mantenedor:
- casos de borda: janela de 720×520, alto contraste e escala;
- remoção do que ficou morto (arquivos, ícones, chaves e membros que nem o Aurora nem o fixture M0 usam) e das cópias que sobraram;
- as pendências que os planos 3 a 13 destinaram à fatia 14;
- guia do usuário, estado do projeto e a frase antiga da bandeja na especificação de UX.

**Arquitetura:**
- Nada de função nova nem de regra nova no `PlayerPresenter`. A fatia só remove, funde e corrige bordas.
- As cópias viram uma peça ou um auxiliar só:
  - o foco dos avisos da janela vai para `WindowNoticeFocus.qml`;
  - os rótulos de campo vão para `AuroraFieldLabel.qml`;
  - a detecção de teclado do ⋯ vai para `AuroraIconButton`;
  - os auxiliares de teste vão para `tests/ui/quick/QuickTestSupport.js`.
- O `rc_music.ui.quick` de processo único vira uma entrada ctest por arquivo, o que resolve o `TIMEOUT` e permite rodar o arquivo de bordas também com `QT_SCALE_FACTOR=2`.

**Stack:** C++20, Qt 6.11.2 Quick (estilo Basic), CMake/CTest, Qt Quick Test, Catch2/Qt Test.

**Spec:** [`docs/superpowers/specs/2026-11-22-ui-redesign-design.md`](../specs/2026-11-22-ui-redesign-design.md):
- “Ordem das fatias”, item 14;
- “Acessibilidade”, “Janela mínima, escala e DPI”: nada essencial sai da tela, e textos longos são elididos com o nome completo acessível;
- “Testes e validação”, “Capturas”: o alto contraste é capturado no fim;
- “Deixado ao construtor”: sem duas implementações no fim.

As pendências vêm da seção “Fatia 14” das notas `ui-redesign-plano3..13-*-pendencias.md` (pasta de notas da sessão). O formato e as convenções vêm dos planos [12](2026-11-29-ui-redesign-letras.md) e [13](2026-12-07-ui-redesign-avisos.md).

## Restrições globais

As mesmas do [plano 13](2026-12-07-ui-redesign-avisos.md) (“Restrições globais”), com estes ajustes:

- **Fixture congelado.**
  - **Passam sem edição** em todas as tarefas:
    - `tst_empty_shell`, `tst_high_contrast`, `tst_lifecycle`, `tst_lifecycle_transitions`;
    - `tst_keyboard_shortcuts`, `tst_keyboard_exit`, `tst_keyboard_full_journey`;
    - `tst_aurora_shell`, `tst_lyrics_reader`;
    - os casos com `testPlayerPresenter` de `tst_preferences`;
    - `tst_accessibility_*` (os `wait(0)` deles ficam).
  - O fixture segue idêntico em textos, ids, ordem de Tab e aparência. Se um congelado precisar mudar, pare.
- **Vivo é o que um dos dois modos usa.** Um arquivo, ícone, chave ou membro só sai se nem o Aurora nem o fixture o usam, por tipo, por `Loader.source`, por nome montado em texto ou por teste. O que só os testes usam sai junto com o teste, e só se o teste fixa algo que não existe mais no produto.
- **C++ permitido nesta fatia** só para:
  - remover membros mortos do `ShellUiContract` (tarefa 4);
  - o ramo morto de `ListeningRoomHost` (tarefa 7).

  Nada de sinal, propriedade ou regra nova no `PlayerPresenter`.
- **Texto visível:** só em `*Text.qml` com `qsTr`, ou no C++ com `tr()`. Valem o scanner, o `fillTwo` e “nada de ternário com literais”. Chave que fica sem uso sai no mesmo commit.
- **Traduções:** `src/ui/translations/music-player_pt_BR.ts` não muda. Nunca rode o alvo `m0_qt_shell_ui_lupdate` nem `develop.ps1 format -Apply`. Fundir chaves com o mesmo texto não muda o `.ts`.
- **Comentários de código em inglês.** Os comentários em português dos arquivos QML (cerca de 160 linhas em 28 arquivos) passam para o inglês numa tarefa só (tarefa 10), sem mudar código. Até lá, comentário novo já entra em inglês.
- **Peças compartilhadas:** toda tarefa que mexe numa peça `Aurora*`, em `AccessibleScrollBar` ou em `Main.qml` roda as linhas “Congelados” e “Casca”, além das suítes dos consumidores listadas na tarefa.
- **Testes Quick:**
  - `QT_FATAL_WARNINGS=1`;
  - sem esperas de tempo novas; antes de clicar num diálogo ou popup, espere `opened`;
  - nenhum teste toca som nem usa rede; nenhum subagente abre o app;
  - para rodar uma função, use o prefixo do `TestCase` (confira o nome real no arquivo).
- **Arquivos QML novos** entram em `cmake/RcMusicUi.cmake`, junto das peças Aurora. Arquivos que saem, saem de lá no mesmo commit.
- **Ícones:** nenhum novo.
- **Sem instalador**, sem instalação no host e sem publicação.

### Comandos

Os do [plano 12](2026-11-29-ui-redesign-letras.md) (“Comandos”): ambiente, `PATH`, `$b='out/product/tests'`, “Um arquivo Quick”, “Uma função Quick”, “Congelados”, “Contrato de UI” e “Smokes de processo”. Mudam estas linhas:

| Para | Comando | Passou quando |
|---|---|---|
| Compilar | `cmake --build $b --target rc_music_ui_quick_tests rc_music_ui_contract_tests` (mais os alvos C++ que a tarefa tocar) | sem erro |
| Casca | “Um arquivo Quick” para `tst_aurora_navigation`, `tst_aurora_composition`, `tst_aurora_pages` e `tst_track_details` | 0 failed em cada |
| Quick por arquivo (depois da tarefa 1) | `ctest --test-dir $b -L quick -j2 --output-on-failure --no-tests=error` | `100% tests passed` |

- Antes de qualquer smoke, recompile `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests`.
- No máximo 2 processos de teste ou build ao mesmo tempo.
- O aborto `AuroraInteraction: Cannot find member data` / `'ink' is not a function` já existe no `main`. Nunca corrija nem esconda. Rode o arquivo de novo uma vez e registre. Se abortar de novo, rode função a função e relate as duas coisas.
- A validação completa roda uma vez, na tarefa 12.

## Foco da revisão

1. **Sai algo que um dos modos ainda carrega.** Um arquivo, ícone ou chave removido era lido por `Loader.source`, por um nome de ícone montado em texto (`"play-" + x`), por `objectName` buscado num teste, ou só pelo fixture. O efeito é um `TypeError`, um ícone vazio ou um aviso fatal na partida.
   - **Esperado:** nada sai sem a prova da tarefa 4 (busca por tipo, por texto e por padrão montado). Os congelados e a suíte inteira passam sem edição.
   - **Testes:** tarefa 4, linhas “Congelados” e “Casca”; tarefa 12, “Quick por arquivo”.
2. **O foco dos avisos da janela muda de tempo.** Com o auxiliar comum, o foco volta duas vezes, volta durante a saída, ou o `Qt.callLater` lê o aviso já trocado.
   - **Esperado:** o mesmo de hoje nos dois modos. O foco volta uma vez, a quem o tinha (se ainda pode recebê-lo) ou ao `fallbackFocusItem`, e nunca com `presenter.exiting`.
   - **Testes:** tarefa 3, `test_auroraNoticeReturnsFocusOnEveryWayOut` e `test_continueAndExitLeaveTheFocusRight` (de hoje, sem edição); congelados `tst_lifecycle*` e `tst_keyboard_exit`.
3. **Um arquivo Quick some da suíte sem ninguém ver.** Com uma entrada por arquivo, um `tst_*.qml` fica sem entrada, ou uma entrada roda zero testes e passa.
   - **Esperado:** cada `tst_*.qml` tem exatamente uma entrada `rc_music.ui.quick.<nome>`. Uma entrada que roda zero testes falha.
   - **Testes:** tarefa 1, `rc_music.ui.quick-registration` (novo, compara a lista de arquivos com a de entradas) e a propriedade `FAIL_REGULAR_EXPRESSION` de cada entrada.
4. **A escala quebra a janela mínima.** Com `QT_SCALE_FACTOR=2` a 720×520 lógicos, o arredondamento empurra um controle para fora, corta um texto sem elipse ou deixa um ícone sem a nitidez do dobro.
   - **Esperado:** nada essencial sai da janela, e a entrada de escala roda de fato com `devicePixelRatio` 2. A nitidez dos ícones é conferida nas capturas a 2× (tarefa 11), porque o QML não expõe o tamanho carregado da imagem.
   - **Testes:** tarefa 9, `tst_aurora_edge_cases` rodado pela entrada `rc_music.ui.quick-scale2.tst_aurora_edge_cases`, com `test_scaleEntryRunsAtRequestedRatio`.
5. **O alto contraste perde uma cor do sistema.** Uma peça fundida (rótulo, aviso, barra de rolagem) passa a pintar com uma cor fixa ou com um token comum em alto contraste.
   - **Esperado:** em alto contraste, todo texto visível das páginas Aurora usa uma cor do `ShellUiContract`.
   - **Testes:** tarefa 9, `test_highContrastTextUsesContractColors`; tarefa 6, `test_fieldLabelFollowsHighContrast`.

## Decisões deste plano

- **Escopo:** o item 14 do spec e as seções “Fatia 14” das notas. A seção “Passada de acessibilidade” das notas fica para a passada de acessibilidade, que vem depois do aceite visual. Ficam fora também:
  - o Shift+F10 com outros modificadores (descartado no plano 7, ruling 12);
  - a criação de todos os cartões no modo de rolagem da Atividade (M6 do plano 9). É desempenho com histórico longo, não uma borda visível, e mexer na lista arrisca a ordem de Tab que a fatia 9 fixou. Fica registrado;
  - o menu do cartão da Atividade que fecha quando outra revisão começa (plano 9: seguro, sem correção);
  - o `invalid type id 4097` de `DownloadJobsModelTests` e o `rc_music.ui.player-downloads-composition` sem configuração (fora da UI).
- **Ctest por arquivo (tarefa 1).**
  - Uma função CMake, `rc_music_add_quick_test(<arquivo> [SCALE <fator>])`, em `tests/ui/CMakeLists.txt`, cria uma entrada por `tst_*.qml`, achado por `file(GLOB ... CONFIGURE_DEPENDS)`.
  - **Nome:** `rc_music.ui.quick.<nome sem .qml>`, por exemplo `rc_music.ui.quick.tst_library`. Com `SCALE 2`: `rc_music.ui.quick-scale2.<nome>`, com `QT_SCALE_FACTOR=2` no ambiente.
  - **Comando:** o mesmo executável, com `-input <arquivo>` no lugar da pasta, `-import` e `-o -,txt`.
  - **Propriedades:** `LABELS "ui;qt;quick"`, `TIMEOUT 600`, o `ENVIRONMENT` e o `PATH` de hoje, e `FAIL_REGULAR_EXPRESSION "Totals: 0 passed"`.
  - A entrada única `rc_music.ui.quick` sai. A regex `rc_music\.ui\.quick` dos documentos continua pegando as novas.
  - `rc_music.ui.quick-registration` é um script CMake (`-P`) que compara os `tst_*.qml` da pasta com `ctest -N -L quick` e falha com a lista do que faltar.
- **Auxiliares de teste (tarefa 2):** `tests/ui/quick/QuickTestSupport.js` (`.pragma library`), importado com `import "QuickTestSupport.js" as Support`. Recebe as funções copiadas hoje, com a assinatura da cópia mais completa. Quando uma função precisa do `TestCase` (`tryCompare`, `waitForRendering`), ele entra como primeiro parâmetro.
- **Foco dos avisos (tarefa 3):** `WindowNoticeFocus.qml` é um `QtObject` com `required property Popup popup`, `required property PlayerPresenter presenter` e `required property Item fallbackFocusItem`. Guarda `restoreFocusItem`, `displayedNotice`, `focusRestoreRevision` e `restoredFocusRevision`. Tem `captureFocus()`, `restoreFocus()`, `restoreFocusOnce(revision)` e `synchronizeNotice()`, e liga `aboutToShow`, `aboutToHide`, `closed` e `presenter.lifecycleChanged` por `Connections`. `WindowNotice` e `WindowNoticeDialog` mantêm na raiz as propriedades e funções que os testes leem, como aliases e repasses.
- **Rótulo de campo (tarefa 6):** `AuroraFieldLabel.qml` é um `Text` com `required property ShellUiContract contract` e `property bool secondary: false`:
  - `false`: `typeCaption`, `Font.DemiBold`, `textPrimaryColor`, `wrapMode: Text.Wrap` (o estilo de hoje da sala);
  - `true`: `typeBody`, peso normal, `textSecondaryColor`, `wrapMode: Text.WordWrap` (o estilo de hoje das letras);
  - nos dois: `bodyFontFamily`, `PlainText`, `Layout.fillWidth: true`, `Accessible.ignored: true`.

  Cada consumidor mantém o estilo que tem hoje, então nada muda na tela.
- **Teclado do ⋯ (tarefa 6):** `AuroraIconButton` ganha `readonly property bool lastActivationByKeyboard`. É verdadeira quando o último `clicked` veio de Espaço, Enter ou Return, e falsa quando veio do ponteiro. `ListeningRoomPanel`, `LyricsVariantsPanel` e `LyricsReader` passam a lê-la e perdem `pointerPress` e `spacePress`.
- **Janela de 720×520 (tarefa 9):**
  - **Biblioteca:** cinco linhas inteiras à vista, como pede o mockup `compacto.mjs`. O orçamento medido no plano 5 é: cabeçalho de 60 px, margens da casca de 30 px em cima e embaixo, página de 310 px, lista de 219 px (4 linhas). As margens de cima e de baixo da casca no compacto caem para `spacingUnit * 3` (12 px). Se ainda faltar altura, a lista fica com 4 linhas e a diferença vai para o relatório; a altura da linha não muda.
  - **Buscar:** com a área de links aberta, ao menos um resultado inteiro à vista. A área de links usa menos `visibleLines` quando a janela está na altura mínima.
  - **Playlists:** no estado de recuperação e com um retorno, a página não rola junto com a lista. Uma rolagem só.
- **Escala (tarefas 1 e 9):** a escala é a do Windows (DPI), que o Qt aplica como `devicePixelRatio`. O layout lógico não muda. O que se prova é que nada sai da janela e que os ícones carregam no dobro. O tamanho de texto do Windows não é seguido pelo Qt Quick e fica fora.

---

### Task 1: build — uma entrada ctest por arquivo Quick

**Files:**
- Modify: `tests/ui/CMakeLists.txt:368-383`
- Create: `tests/ui/QuickRegistrationCheck.cmake`
- Modify: `docs/development-commands.md` (seção do Quick) e `docs/ui-tests.md` (como rodar)

**Interfaces:**
- Produces: `rc_music_add_quick_test(<arquivo> [SCALE <fator>])`, usada pela tarefa 9 para `tst_aurora_edge_cases.qml` com `SCALE 2`.

- [ ] **Step 1:** Escreva `QuickRegistrationCheck.cmake` (`-D QUICK_DIR=... -D CTEST=... -D BUILD_DIR=...`). Ele lista `tst_*.qml`, roda `ctest -N -L quick` e falha com a mensagem `missing Quick entries: <lista>` se algum arquivo não tiver `rc_music.ui.quick.<nome>`. Registre `rc_music.ui.quick-registration`.
- [ ] **Step 2:** Configure e rode `ctest --test-dir $b -R '^rc_music\.ui\.quick-registration$' --output-on-failure`. Esperado: FAIL, com os 63 arquivos na lista, porque só existe a entrada única.
- [ ] **Step 3:** Escreva `rc_music_add_quick_test` como em “Decisões” e troque a entrada única pelo laço sobre o `GLOB`.
- [ ] **Step 4:** Rode de novo `rc_music.ui.quick-registration`, depois `ctest --test-dir $b -N -L quick | Select-String 'rc_music.ui.quick.tst_' | Measure-Object` (esperado: 63; 64 depois da tarefa 9) e `ctest --test-dir $b -R '^rc_music\.ui\.quick\.tst_(aurora_shell|window_notice_dialog)$' --output-on-failure` (esperado: `100% tests passed`).
- [ ] **Step 5:** Prove a guarda de zero testes: rode `ctest --test-dir $b -R '^rc_music\.ui\.quick\.tst_aurora_shell$'` com `-input` apontando para um arquivo sem `TestCase` (mude temporariamente a entrada num build à parte, ou rode o executável à mão e confira a saída `Totals: 0 passed`). Registre como foi feito. Nada disso entra no commit.
- [ ] **Step 6:** Atualize os dois documentos: rodar tudo é `ctest -L quick -j2`; um arquivo é `-R '^rc_music\.ui\.quick\.tst_<nome>$'`; o comentário de tempo da entrada única sai.
- [ ] **Step 7: Commit** `build: registra uma entrada ctest por arquivo Quick`.

### Task 2: test — auxiliares comuns e esperas fixas

**Files:**
- Create: `tests/ui/quick/QuickTestSupport.js`
- Modify: `tst_downloads`, `tst_local_source_drop`, `tst_lyrics`, `tst_lyrics_dialogs_contrast`, `tst_lyrics_variants`, `tst_notices_contrast`, `tst_preference_persistence_notice` (`capturesSettled`); `tst_downloads`, `tst_listening_room`, `tst_playlists`, `tst_profile`, `tst_settings`, `tst_track_details` (`scrollers`, `scrollBarsSettled`); `tst_listening_room_roles.qml:284,:933`; o `wait(0)` do `cleanup()` de `tst_lyrics_dialogs_contrast` e o da troca de casca nas capturas.

**Interfaces:**
- Produces: `Support.capturesSettled(testCase, ...)`, `Support.scrollers(root)`, `Support.scrollBarsSettled(testCase, root)`. As assinaturas exatas saem das cópias de hoje, como em “Decisões”. As tarefas 9 e 11 usam `capturesSettled`.

- [ ] **Step 1:** Compare as cópias. Se diferem, a comum é a mais completa, e a diferença fica num parâmetro com o padrão de hoje de cada arquivo. Anote as diferenças no relatório.
- [ ] **Step 2:** Rode cada arquivo da lista (“Um arquivo Quick”) e anote `Totals`. É a linha de base.
- [ ] **Step 3:** Crie `QuickTestSupport.js` e troque as cópias pelo `import`.
- [ ] **Step 4:** Troque cada `wait(0)` e `wait(50)` da lista por um `tryCompare` ou `tryVerify` na condição que ele esperava. Se não houver condição, mantenha-o e registre o motivo. Os `wait` dos congelados `tst_accessibility_*` ficam.
- [ ] **Step 5:** Rode os mesmos arquivos. Esperado: os mesmos `Totals` da linha de base, 0 failed. Rode também `rc_music.ui.contract`.
- [ ] **Step 6: Commit** `test: junta os auxiliares de captura e rolagem num arquivo comum`.

### Task 3: refactor — um só controle de foco para os avisos da janela

**Files:**
- Create: `src/ui/qml/WindowNoticeFocus.qml`
- Modify: `src/ui/qml/WindowNotice.qml:7-80`, `src/ui/qml/WindowNoticeDialog.qml:10-84`, `cmake/RcMusicUi.cmake` (depois de `WindowNoticeDialog.qml`)
- Test: `tests/ui/quick/tst_window_notice_dialog.qml` e os congelados (sem edição)

**Interfaces:**
- Produces: `WindowNoticeFocus`, como em “Decisões”.

- [ ] **Step 1:** Liste os membros da raiz dos dois avisos que os testes e o `Main.qml` leem (`grep` por `restoreFocusItem`, `displayedNotice`, `focusRestoreRevision`, `restoredFocusRevision`, `focusFirst`, `closeNotice`, `synchronizeNotice` em `tests/ui/quick` e `src/ui/qml`). Esses ficam na raiz.
- [ ] **Step 2:** Rode “Congelados”, `tst_window_notice_dialog` e “Casca” e anote `Totals`. É a linha de base de um refactor.
- [ ] **Step 3:** Crie `WindowNoticeFocus.qml` e passe os dois avisos a usá-lo. O `onOpened: focusFirst()` do fixture e o `initialFocusItem` do Aurora ficam onde estão.
- [ ] **Step 4:** Rode as mesmas linhas. Esperado: os mesmos `Totals`, 0 failed, e as duas cópias somem (o `diff` mostra a lógica só no auxiliar).
- [ ] **Step 5: Commit** `refactor: leva o foco dos avisos da janela a um auxiliar comum`.

### Task 4: chore — remover o que nenhum modo usa

**Files:** a lista de “Mortos” abaixo, mais `cmake/RcMusicUi.cmake`, `src/presentation/ShellUiContract.{hpp,cpp}` e `tests/ui/qtest/ShellUiContractTests.cpp` (confira o caminho).

**Mortos** (inventário em `plano14-dead-code.md`, no scratchpad da sessão; 0 ícones e 0 chaves de texto mortos):
- **QML:** `src/ui/qml/AuroraFloatingCard.qml` (`cmake/RcMusicUi.cmake:246`). Só os testes o usam: `tst_aurora_composition.qml:1605-1610` (`floatingCardComponent`), `tst_aurora_pieces_visual.qml:421` e `tst_aurora_surfaces.qml:72`. Saem junto os casos que só testam essa peça; um caso que testa outra coisa com ela troca por `AuroraFloatingNotice`.
- **Membros QML:** `HomePage.qml:25` `openAudioControl`; `QueuePanel.qml:49` `observedCurrentOccurrenceId`; `readonly property bool aurora` em `PreferencesLegacyContent.qml:17` e `PreferencesAuroraContent.qml:16` (confiança média: confira `Loader.item.aurora` e `findChild` nos testes antes).
- **`ShellUiContract`** (só os testes C++ leem): `queuePanelMinimumWidth`, `queuePanelMaximumWidth`, `skipBackwardName`, `skipForwardName` e `actionRetry`, com os campos de layout que só eles usam e os asserts de `ShellUiContractTests`.
- **Ficam**, com ruling: os `Q_PROPERTY` do `PlayerPresenter`, do `LifecycleText`, do `DownloadJobsModel`, do `LyricsBinding` e do `OnlineSearchBinding` que só testes C++ ou chamadas C++ usam. São o contrato observável do presenter que os testes C++ fixam, não peças de UI.

- [ ] **Step 1:** Para cada item, refaça a prova (busca pelo tipo, por `Loader.source`, pelo texto do nome, por padrões montados e nos testes). Item com qualquer uso sai da lista e vai para o relatório, com a evidência.
- [ ] **Step 2:** Rode “Congelados” e “Casca” e anote `Totals`.
- [ ] **Step 3:** Remova `AuroraFloatingCard.qml`, a linha do CMake e os casos de teste que só a testam. Compile.
- [ ] **Step 4:** Rode “Congelados”, “Casca”, `rc_music.ui.contract` e os arquivos Quick que citavam os itens. Esperado: os mesmos `Totals`, 0 failed.
- [ ] **Step 5: Commit** `chore: remove o cartão flutuante sem uso`.
- [ ] **Step 6:** Remova os membros QML e os do `ShellUiContract` da lista. Compile `rc_music_ui_contract_tests` e os alvos que incluem `ShellUiContract.hpp`, e rode `rc_music.ui.contract`, “Congelados” e “Casca”. O `.ts` não muda (as frases saem só do código).
- [ ] **Step 7: Commit** `chore: remove membros de contrato e de página sem uso`.

### Task 5: fix — bordas das peças

**Files:**
- Modify: `src/ui/qml/AuroraNotice.qml`, `AccessibleScrollBar.qml`, `AuroraDialog.qml:163`, `AuroraStepper.qml:290`, `AuroraSegmented.qml`, `PreferencePersistenceNotice.qml`, e os consumidores que buscam o botão secundário do aviso pelo texto
- Test: o arquivo de peças que já cobre cada uma: `tst_aurora_surfaces` (aviso e cartão flutuante), `tst_aurora_dialogs` (diálogo), `tst_aurora_fields` (seletor numérico), `tst_aurora_choices` (segmentado), `tst_details_scroll_contrast` (barra de rolagem); mais `tst_preference_persistence_notice`

**Interfaces:**
- Produces: `AuroraNotice.secondaryButton` (alias do botão secundário, como `primaryButton`).

- [ ] **Step 1: Testes que falham:**
  - `test_noticeExposesSecondaryButton`: `notice.secondaryButton` existe, tem o texto de `secondaryText` e segue `enabled`;
  - `test_replacementConfirmationOpenCoversTransitions`: `replacementConfirmationOpen` é verdadeiro do `open()` até o fim da transição de saída (`visible || opened`);
  - `test_highContrastScrollBarOnlyWhenScrollable`: em alto contraste, `AccessibleScrollBar` com `size >= 1` não pinta (o corpo da confirmação de exclusão das letras);
  - `test_dialogWithoutLeadingReservesNoSpace`: `AuroraDialog` sem `headerLeading` visível põe o título na borda do padding;
  - `test_stepperHintMatchesAcceptedText`: o `inputMethodHints` do `AuroraStepper` bate com o que o validador aceita;
  - `test_segmentedWrapsByWidestOption`: a quebra do `AuroraSegmented` não muda quando a opção escolhida muda; `maximumWidth` negativo ou zero não gera largura negativa;
  - `test_floatingNoticeWithoutActionsHasNoEmptyRow`: `AuroraFloatingNotice` sem ações não reserva a linha.
- [ ] **Step 2:** Rode e confirme cada falha pelo motivo certo.
- [ ] **Step 3:** Corrija cada peça. O `PreferencePersistenceNotice` e os testes que buscavam o botão secundário pelo texto passam a usar `secondaryButton`.
- [ ] **Step 4:** Rode os testes novos, os arquivos das peças, “Congelados”, “Casca” e as suítes dos consumidores de `AuroraNotice` (`tst_downloads`, `tst_lyrics`, `tst_lyrics_variants`, `tst_download_lyrics`, `tst_preference_persistence_notice`).
- [ ] **Step 5: Commit** `fix: acerta bordas do aviso, da barra de rolagem, do diálogo, do seletor e do segmentado`.

### Task 6: refactor — rótulo de campo e teclado do ⋯ numa peça só

**Files:**
- Create: `src/ui/qml/AuroraFieldLabel.qml`
- Modify: `DownloadLyricsPanel.qml:879`, `ListeningRoomPanel.qml:1311` e `:376-395`, `LyricsSearchDialog.qml:557`, `LyricsVariantsPanel.qml:671` e o ⋯, `RoomMemberDialog.qml:226`, `RoomRolesDialog.qml:438`, `LyricsReader.qml:263-272`, `AuroraIconButton.qml`, `cmake/RcMusicUi.cmake`
- Test: `tst_aurora_fields` (`test_fieldLabelStyles`, `test_fieldLabelFollowsHighContrast`) e `tst_aurora_buttons` (`test_iconButtonReportsKeyboardActivation`)

**Interfaces:**
- Produces: `AuroraFieldLabel` e `AuroraIconButton.lastActivationByKeyboard`, como em “Decisões”.

- [ ] **Step 1: Testes que falham:**
  - `test_fieldLabelStyles`: com `secondary: false`, `font.pixelSize === contract.typeCaption`, `font.weight === Font.DemiBold`, `color === contract.textPrimaryColor`; com `secondary: true`, `typeBody`, `Font.Normal`, `textSecondaryColor`; `Accessible.ignored` nos dois;
  - `test_fieldLabelFollowsHighContrast`: no contrato de alto contraste, as duas cores são as do contrato;
  - `test_iconButtonReportsKeyboardActivation`: Espaço e Enter dão `true`; clique do mouse dá `false`; um clique depois de Espaço volta a `false`.
- [ ] **Step 2:** Rode e confirme as falhas.
- [ ] **Step 3:** Crie a peça e a propriedade. Troque as seis cópias do rótulo e as três detecções.
- [ ] **Step 4:** Rode os testes novos, `tst_listening_room`, `tst_listening_room_roles`, `tst_lyrics_variants`, `tst_lyrics_dialogs_contrast`, `tst_download_lyrics`, `tst_lyrics`, “Congelados” (inclui `tst_lyrics_reader`) e “Casca”. Esperado: 0 failed, e os testes de menu aberto por teclado de hoje passam sem edição.
- [ ] **Step 5: Commit** `refactor: junta os rótulos de campo e a detecção de teclado do ⋯ nas peças`.

### Task 7: refactor — cópias e restos no código das telas

**Files:**
- Modify: `TrackDetailsDialog.qml`, `TrackDetailsPanel.qml`, `TrackDetailsFormat.qml` (valores formatados); `LyricsSearchDialog.qml`, `DownloadLyricsPanel.qml` e um `LyricsRecordingRows.js` novo (construtor das linhas de gravação); `ListeningRoomPanel.qml` (laço de `membersWatch`, `currentIndex` por `Qt.binding` com comentário); `src/presentation/ListeningRoomHost.cpp:693` (ramo morto); `PlaylistsPanel.qml:190-199` (`artworkFor` com base vazia); o `reduce` de `destinationsPair`; `LyricsText.qml` (chaves de texto igual); `ControlsText.noticeName` (`fillTwo`); 
- Test: `tst_track_details`, `tst_lyrics`, `tst_download_lyrics`, `tst_listening_room*`, `tst_playlists`, `tst_downloads`, `ListeningRoomHost` C++, `rc_music.ui.contract`

- [ ] **Step 1:** Escreva `test_artworkForIgnoresEmptyBase` em `tst_playlists`: com `artworkBase` vazio, `artworkFor` devolve o padrão de hoje para “sem capa”, sem montar uma URL. Rode e confirme a falha.
- [ ] **Step 2:** Corrija `artworkFor`. Rode. **Commit** `fix: protege a capa da playlist sem pasta de capas`.
- [ ] **Step 3:** Rode as suítes da lista e anote `Totals` (linha de base do refactor).
- [ ] **Step 4:** Faça as fusões:
  - os valores formatados (bitrate, taxa, profundidade, tamanho) passam a vir só de `TrackDetailsFormat`;
  - o construtor das linhas de gravação vai para `LyricsRecordingRows.js`;
  - o laço de `membersWatch` vira uma função;
  - o ramo morto de `ListeningRoomHost` sai (prove que é inalcançável no relatório);
  - o `reduce` ganha valor inicial;
  - as chaves de `LyricsText` com o mesmo texto viram uma só por par (`retrySave`/`trySave`/`retryKeep`, `abandonChange`/`discardAttempt`, `abandonPending`/`confirmDiscardAttempt`, `versionType`/`versionKind`, `saveAsNew`/`keepAsNew`, `choose*`/`select*`, `lyricsOrLrc`/`pastedLyricsOrLrc`); confira que o texto é idêntico antes de fundir;
  - `ControlsText.noticeName` passa por `NavigationText.fillTwo`.
- [ ] **Step 5:** Rode as mesmas suítes. Esperado: os mesmos `Totals`, 0 failed; `rc_music.ui.contract` verde; o `.ts` sem mudança (`git diff --stat src/ui/translations` vazio).
- [ ] **Step 6: Commit** `refactor: junta formatos, linhas de gravação e chaves repetidas`.

### Task 8: fix — foco que cai em lugar nenhum

**Files:**
- Modify: `DownloadsAuroraContent.qml:355-372` e a lista dos downloads; `PlaylistsAuroraContent.qml` (salvamento depois de Nova playlist); `LibraryPanel.qml` e `PlaylistsPanel.qml` (popup que devolve o foco a uma página oculta)
- Test: `tst_downloads`, `tst_playlists`, `tst_library`, `tst_aurora_navigation`, `tst_track_details`

- [ ] **Step 1: Testes que falham:**
  - `tst_downloads::test_disabledNoticeActionKeepsFocusInPage` (N1): foco em “Revisar letras” do aviso; `lyrics.busy` fica verdadeiro; o foco vai para a primeira parada da página e o Tab seguinte continua na Atividade;
  - `tst_downloads::test_firstDownloadSelectsTheFocusedList`: com a lista vazia focada, o primeiro download põe `currentIndex` em 0;
  - `tst_playlists::test_failedSaveAfterNewPlaylistReturnsFocus` (M5): depois de Nova playlist, o salvamento falha; o foco volta ao botão “Nova playlist” quando ele se habilita, e não fica no `Loader`;
  - `tst_aurora_navigation::test_closingPopupNeverFocusesHiddenPage`: um menu aberto na Biblioteca (e nas Playlists) fecha depois de a página trocar; o foco não fica em item de página oculta.
- [ ] **Step 2:** Rode e confirme as falhas.
- [ ] **Step 3:** Corrija. Para o N1, use o padrão do I2 (`onActiveFocusChanged` → `keepFocusInPage`). O `onEnabledChanged` de `moreButton` (`:366-368`) é morto, porque nada muda o `enabled` dele, e sai; o de `primaryButton` (`:358-360`) é disparado pelo binding da linha 481 e só sai se o novo padrão o substituir, com o teste provando. Para os popups, a volta do foco confere `visible` da página antes de focar.
- [ ] **Step 4:** Corrija o Backtab intermitente de `details-diagnostics-value` em `tst_track_details` com `waitForRendering` antes do `verifyFocusCycle` (só teste). Rode a função 5 vezes seguidas e registre.
- [ ] **Step 5:** Rode os arquivos da lista, “Congelados” e “Casca”.
- [ ] **Step 6: Commits** `fix: mantém o foco na página quando a ação some ou o popup fecha` e `test: espera a renderização antes do ciclo de foco dos detalhes`.

### Task 9: fix — janela de 720×520, alto contraste e escala

**Files:**
- Create: `tests/ui/quick/tst_aurora_edge_cases.qml`
- Modify: `tests/ui/CMakeLists.txt` (a entrada `SCALE 2` deste arquivo), `tests/ui/quick/quick_main.cpp` (só se faltar a leitura do ambiente), `Main.qml` (margens do compacto, se for a causa), `SearchPanel.qml`, `PlaylistsAuroraContent.qml`, `tst_library.qml:1637-1711` (de 4 para 5 linhas)

**Interfaces:**
- Consumes: `rc_music_add_quick_test(... SCALE 2)` (tarefa 1), `Support.capturesSettled` (tarefa 2).

- [ ] **Step 1: Testes que falham** em `tst_aurora_edge_cases.qml`, com dados `{page, theme}` para as páginas Início, Biblioteca, Buscar, Playlists, Atividade, Ouvir junto, Configurações e Perfil, nos temas claro, escuro e alto contraste, a 720×520:
  - `test_minimumWindowKeepsEssentialsInside`: a lateral, o topo, o player e a primeira parada de Tab da página ficam dentro da janela; nenhum item visível fora de um `Flickable` passa da borda direita;
  - `test_elidedTextKeepsFullAccessibleName`: todo `Text` visível com `truncated` tem um `Accessible.name` (dele ou do controle pai) com o texto inteiro;
  - `test_highContrastTextUsesContractColors`: em alto contraste, a cor de todo `Text` visível é igual a alguma propriedade `*Color` do contrato;
  - `test_scaleEntryRunsAtRequestedRatio`: quando o ambiente tem `QT_SCALE_FACTOR` (lido por um `Q_INVOKABLE` de teste já existente no `quick_main.cpp`, ou um novo só de teste), `Window.devicePixelRatio` da casca é esse fator; sem a variável, é 1;
  - em `tst_library`, a 720×520 a lista mostra 5 linhas inteiras;
  - em `tst_search`, `test_linksAreaKeepsOneWholeResultAtMinimumWindow`;
  - em `tst_playlists`, `test_recoveryStateScrollsOnlyOnce`: no estado de recuperação e com um retorno visível, só a lista rola (`page.contentHeight <= page.height`).
- [ ] **Step 2:** Rode o arquivo normal e com `$env:QT_SCALE_FACTOR=2`. Anote o que falha e por quê.
- [ ] **Step 3:** Corrija cada falha na peça ou na página dona. Uma falha que é desenho (e não borda) fica registrada e sai do teste só com ruling no relatório.
- [ ] **Step 4:** Registre a entrada `rc_music_add_quick_test(tst_aurora_edge_cases.qml SCALE 2)`. Rode `ctest --test-dir $b -R 'tst_aurora_edge_cases|tst_library|tst_search|tst_playlists' --output-on-failure`, “Congelados” e “Casca”.
- [ ] **Step 5: Commit** `fix: mantém o essencial na janela mínima, no alto contraste e na escala 2`.

### Task 10: refactor — comentários do QML em inglês

**Files:** os arquivos de `src/ui/qml` com comentários em português (a contagem de hoje começa por `LyricsVariantsPanel`, `DownloadLyricsPanel`, `AuroraDialog`, `AuroraChoiceList`, `AuroraIconButton`, `SettingsRow`, `AuroraSegmented`, `AuroraStepper` e `AuroraMenu`).

- [ ] **Step 1:** Liste os comentários em português (`//` e `/* */`) dos arquivos QML. Textos dentro de `qsTr` não são comentários e não mudam.
- [ ] **Step 2:** Traduza cada um para um inglês curto e fiel. Nada além de comentários muda: o `git diff -w` só tem linhas que começam com `//` ou estão dentro de `/* */`.
- [ ] **Step 3:** Rode `rc_music.ui.contract` (o scanner também lê comentários) e “Casca”.
- [ ] **Step 4: Commit** `refactor: passa para o inglês os comentários do QML`.

### Task 11: test — capturas finais

**Files:**
- Modify: o harness de capturas que as fatias usam (`RC_MUSIC_UI_ARTIFACT_DIR` em `tst_aurora_composition` e nos arquivos de cada tela); sem código de produto

- [ ] **Step 1:** Gere, em `out/product/ui-redesign-captures/final/`, cada página Aurora (as oito da tarefa 9, mais a gaveta da Fila, a Letra, o menu da faixa, um diálogo e o aviso de fechar) em claro, escuro e alto contraste, a 1440×900 e a 720×520, e a 720×520 claro com `QT_SCALE_FACTOR=2`. Inclua o alto contraste de `room-requests`.
- [ ] **Step 2:** Abra cada imagem e anote no relatório o que parece errado. Não corrija aqui: o que for borda volta como achado da revisão; o que for desenho vai para o aceite do mantenedor.
- [ ] **Step 3:** Se o harness precisou de mudança, **Commit** `test: grava as capturas finais do redesenho`.

### Task 12: docs — guia, estado, especificação e validação final

**Files:**
- Modify: `docs/user-guide.md`, `docs/project-status.md`, `docs/product/ux-specification.md:150`, `docs/playlists.md:28`, `docs/ui-tests.md` (seção “Passada final (fatia 14)”)

- [ ] **Step 1:** `ux-specification.md` §7: a frase do aviso passa a dizer o que acontece: o aviso aparece ao fechar para a bandeja; depois de **Continuar** ele não volta naquela execução; a caixa “Continuar avisando até fechar o RC Music” pesa depois de **Cancelar**; a escolha não é salva entre execuções. Confira cada parte no `PlayerPresenter` antes de escrever.
- [ ] **Step 2:** `docs/playlists.md:28`: “quando o gesto aparecer na tela” vira o que existe (o gesto está na página).
- [ ] **Step 3:** `user-guide.md`: releia cada seção contra a tela Aurora e os textos do anexo (nomes das páginas, Configurações, Atividade, linha do verso, gavetas da Fila e da Letra, Tocar agora, menu da faixa, confirmações do Ouvir junto, avisos e bandeja). Corrija o que mudou de nome ou de lugar, com o caminho “Página > Ação”.
- [ ] **Step 4:** `project-status.md`: o redesenho tem as 14 fatias em `main`; falta o aceite visual do mantenedor, depois a passada de acessibilidade e o instalador; os gates abertos continuam como estão.
- [ ] **Step 5:** `ui-tests.md`: a seção nova com a entrada por arquivo, a entrada de escala, o arquivo de bordas, as capturas finais, os riscos e o que não foi rodado.
- [ ] **Step 6: Validação final** (uma vez, com no máximo 2 processos):
  - compile todos os alvos de teste de UI e `rc_music_test_shell`/`rc_music_shell_executable_smoke_tests`;
  - “Quick por arquivo” (`ctest -L quick -j2`), mais `rc_music.ui.quick-registration`;
  - `rc_music.ui.contract`, `rc_music.ui.build-boundary`, os C++ de UI tocados e os smokes;
  - `qmllint` dos arquivos QML tocados (o alvo `all_qmllint`, se existir no build);
  - o aborto `AuroraInteraction` registrado como em “Comandos”.
- [ ] **Step 7: Commit** `docs: atualiza guia, estado e especificação ao fim do redesenho`.
