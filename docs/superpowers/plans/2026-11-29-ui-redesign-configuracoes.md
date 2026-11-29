# Redesenho da interface, fatia 11: Configurações, Perfil, primeiro uso e Detalhes da faixa — plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para executar este plano tarefa por tarefa. Os passos usam caixas (`- [ ]`) para acompanhamento.

> **Tamanho.** As quatro telas cabem em 10 tarefas, cada uma com entrega testável, mas o risco se concentra em duas trocas de estrutura (o `Loader` exclusivo das Configurações, tarefa 2, e o par de `Loader` dos Detalhes, tarefa 8). Se o mantenedor preferir merges menores, o corte natural é:
> - **11a** — Configurações, Perfil e primeiro uso: tarefas 1 a 7, mais a 10 só com as cenas dessas telas;
> - **11b** — Detalhes da faixa: tarefas 8 e 9, mais a 10 com as cenas dos Detalhes.
>
> A tarefa 1 (peças) serve às duas partes e fica na 11a. Sem resposta, o plano roda inteiro, na ordem.

**Objetivo:** dar às Configurações, ao Perfil, ao diálogo de primeiro uso e aos Detalhes da faixa do modo Aurora o desenho aprovado:
- **Configurações:** as abas viram uma coluna à esquerda, com ícone (Geral, Reprodução, Aparência, Downloads, Perfil); o título repetido da seção sai; cada opção é uma linha (nome e explicação à esquerda, controle à direita); segmentados para “Ao fechar a janela”, “Ao terminar a fila”, “Tema” e “Movimento”; interruptores para “Restaurar última sessão” e “Iniciar minimizado” (com o motivo quando desabilitado); botão tonal para os Aplicativos padrão; − + para os segundos e para a sincronia; caixa de seleção para a saída de áudio; caminho e “Alterar pasta…” para os downloads; sem botão de fechar;
- **Perfil:** avatar grande, apelido com “Salvar apelido” e “Apelido salvo.” visível em sucesso, grade de avatares redondos (o escolhido com anel em Destaque, o foco com anel próprio) e “Usar imagem própria…”;
- **Primeiro uso:** continua obrigatório; título com serifa, a mensagem, o erro no campo, a grade e “Continuar” visivelmente desabilitado enquanto inválido;
- **Detalhes da faixa:** diálogo com capa de 96 px, sobretítulo, título com serifa, artista · álbum e ×; cartões Faixa e Áudio lado a lado, Arquivo e Diagnóstico abaixo; caminho num campo só de leitura com “Copiar caminho”; mostrar e ocultar o diagnóstico;
- **comportamento novo 7 do spec (parte desta fatia):** “Caminho copiado.”, “Diagnóstico copiado.” e “Apelido salvo.” aparecem na tela, além de serem anunciados;
- os textos revisados da área (anexo `PreferencesText` `:5-:38`, `TrackDetailsText`, `ProfileText`, `NavigationText` `:41-:42`).

**Arquitetura:**
- **C++:** nenhuma mudança. Presenter, binding de perfil, preferências e detalhes ficam como estão; `ShellUiContract.cpp:194` não muda (ver “Achados”, 1).
- **Peças (tarefa 1):**
  - `AuroraStepper`: o validador do campo editável aceita o texto que o próprio `formatValue` produz, com mais de uma palavra antes ou depois do número;
  - `AuroraDialog`: cabeçalho com `eyebrow`, `subtitle`, `titleSize` e um item à esquerda (`headerLeading`); `closeText`, `closeControlId`, `scrollObjectName` e `maximumHeight`; a rolagem usa `AccessibleScrollBar`;
  - quatro ícones novos.
- **Configurações:** `PreferencesPanel.qml` continua sendo o `PageSurface` da página, com o estado, os seletores nativos e as funções de hoje. O conteúdo vira um `Loader` exclusivo, como `DownloadsPanel`: `PreferencesLegacyContent.qml` (o de hoje, para o fixture) e `PreferencesAuroraContent.qml` (novo). Peças novas da página: `PreferencesTabButton.qml` (aba da coluna) e `SettingsRow.qml` (linha nome/explicação/controle).
- **Perfil:** a aba Perfil é parte de `PreferencesAuroraContent`. `AvatarPicker` passa a desenhar avatares redondos com `AuroraAvatar`, para as Configurações e o primeiro uso.
- **Primeiro uso:** `ProfileSetupDialog.qml` passa a ser um `AuroraDialog` não fechável, no lugar.
- **Detalhes:** a formatação sai de `TrackDetailsPanel.qml` para `TrackDetailsFormat.qml`, usada pelos dois modos. `Main.qml` troca o `TrackDetailsPanel` direto por dois `Loader` exclusivos (o legado, `TrackDetailsPanel`, e o novo `TrackDetailsDialog.qml`, sobre o `AuroraDialog`) e uma fachada `trackDetails`, no molde da confirmação de limpar da `QueuePanel`.

**Stack:** C++20, Qt 6.11.2 Quick/QML com estilo Basic, Qt Test e Qt Quick Test, CMake/Ninja.

**Spec:** [2026-11-22-ui-redesign-design.md](../specs/2026-11-22-ui-redesign-design.md). Seções usadas:
- “Peças” (`:171-205`): botões e tipos, segmentado, interruptor, passo, caixa de seleção, campo, avatar, diálogo, retorno;
- “Casca › Páginas” (`:207-220`: sem botão de fechar, Esc mantido, rolagem única);
- “Telas”: Configurações (`:329-342`), Perfil e primeiro uso (`:344-348`), Detalhes da faixa (`:350-355`);
- “Comportamento novo” 7 (`:410`, retornos visíveis);
- “Acessibilidade” (`:436-447`), “Testes e validação” (`:449-456`), “Ordem das fatias” (fatia 11, `:470`) e “Riscos” (`:485-491`: o fixture congelado não muda).

O anexo de textos é o [2026-11-22-ui-redesign-copy.md](../specs/2026-11-22-ui-redesign-copy.md), seções `PreferencesText.qml (41)` (só as linhas `:5-:38`; as `:39-:71` são dos avisos de dados salvos, fatia 13), `TrackDetailsText.qml (12)`, `ProfileText.qml (4)`, `NavigationText.qml:41-:42`, `ShellUiContract.cpp:194`, 2.1 (Configurações × Preferências), o glossário (“Configurações”, “Configurações do Windows”, “faixa”, “RC Music”, reticências) e a seção 6. O anexo prevalece sobre o spec e o mockup, e nenhum texto pode prometer o que o app não faz.

Os mockups aprovados ficam em `out/product/ui-redesign-mockups-20261122/gerador/` (no checkout principal), só para leitura:
- `config.mjs`: Reprodução (claro), Geral (escuro), Perfil (escuro), primeiro uso (claro) e Detalhes (escuro);
- `kit.mjs`: mapa de ícones (`sliders` → `faders`, `download` → `download-simple`, `user` → `user-circle`, `cover` → `image`).

O formato e as convenções vêm dos planos [9](2026-11-29-ui-redesign-atividade.md) e [10](2026-11-29-ui-redesign-ouvir-junto.md).

## Restrições globais

As mesmas do [plano 10](2026-11-29-ui-redesign-ouvir-junto.md) (“Restrições globais”), que repetem as dos planos 2 a 9, com estes ajustes:

- **Fixture congelado:** as Configurações e os Detalhes têm ramo de fixture. `inlinePages = !presenter.usesFrozenFixture` (`Main.qml:51`); `testPlayerPresenter`, `testPendingExitPresenter` e `testDetailsFixturePresenter` são fixture (ramo legado); `testLocalPlayerPresenter` é Aurora.
  - As Configurações do fixture continuam sendo o diálogo de hoje, desenhado por `PreferencesLegacyContent.qml`, com os mesmos ids, a mesma ordem de Tab e os mesmos textos fixados.
  - Os Detalhes do fixture continuam sendo o `TrackDetailsPanel.qml` de hoje.
  - O perfil e o primeiro uso só existem com `profile` (Aurora); o fixture não os mostra.
- **Arquivos congelados passam sem edição:** `tst_empty_shell`, `tst_high_contrast`, `tst_lifecycle`, `tst_lifecycle_transitions`, `tst_keyboard_shortcuts`, `tst_keyboard_exit`, `tst_keyboard_full_journey`, `tst_aurora_shell`, `tst_lyrics_reader`, os casos com `testPlayerPresenter` de `tst_preferences` (`test_downloadFolderPickerUsesCurrentPreferenceAndRejectsStaleSelection`, `test_preferencesJourney`, `test_initialSystemDarkIsAppliedBeforeCreatingTheWindow`, e os auxiliares que eles chamam: `enterText`, `luminance`, `verifyChoiceContrast`, `selectChoice`, `verifyControl`, `verifyFocusCycle`) e os de `tst_accessibility_*`. Vários deles abrem as Configurações do fixture: `tst_high_contrast` (`start-minimized`, `preferences-high-contrast-note`, `theme-mode`, `skip-backward-seconds`), `tst_keyboard_exit` e `tst_keyboard_shortcuts` (`skip-forward-seconds`), `tst_lifecycle_transitions` (`preferences-close`). Todos passam porque o ramo legado não muda. Se um deles precisar mudar, pare.
- **Como mudar as Preferências sem editar os congelados:**
  - o conteúdo de hoje vai inteiro para `PreferencesLegacyContent.qml` (tarefa 2, refatoração sem mudança de comportamento, com os congelados verdes antes e depois);
  - os textos que um teste congelado fixa ficam no ramo legado por chaves `legacy*` com o texto de hoje (ver “Textos” e “Achados”, 1);
  - os dois casos Aurora de `tst_preferences` (`test_roomOutputOffsetIsAdjustedByKeyboardWithinItsLimits` e `test_audioOutputChoiceUsesConfirmedIdentityAcrossTopologyChanges`) mudam de arquivo para o novo `tests/ui/quick/tst_settings.qml` (tarefas 3 e 4), com a mesma força. O auxiliar `verifyFocusCycle` de `tst_preferences` não é editado, nem no ramo `embedded`, que fica sem uso (fatia 14).
- **Regra de negócio:** a única mudança de comportamento do produto é o comportamento novo 7 (retornos visíveis). As trocas de controle (texto → passo, lista → segmentado, caixa → interruptor) preservam o que cada preferência grava e quando grava, salvo o que “Achados”, 6, pede para decidir.
- **Texto visível** só em `*Text.qml`, com `qsTr`.
  - O scanner (`tests/ui/qtest/ShellUiContractTests.cpp`, ctest `rc_music.ui.contract`) recusa literais com letras em qualquer outro lugar, inclusive em comentários; strings entre aspas em comentário também falham. Aceita literais só em `objectName`, `iconName`, `controlId`, `trailingIconName` e `leadingIconName`. Literais sem letras (como `" · "`) e os de só pontuação de `^[+\-−×✕✓▶⏮⏭🔊🔇]+$` passam.
  - Nada de ternário com literais: escolhas de texto viram funções no catálogo.
  - O scanner recusa literal de texto em atribuição: estados que hoje seriam uma string viram `int` com constantes (como o `pendingFocus` do plano 10).
  - `"transparent"` só direto em `color:` ou `border.color:`.
  - Duas lacunas no mesmo texto se preenchem numa passada só, com `NavigationText.fillTwo`, nunca `.arg(a).arg(b)`.
- **Traduções:** o `.ts` é curado à mão e só guarda plurais. Esta fatia não cria plural, e `src/ui/translations/music-player_pt_BR.ts` não muda. Nunca rode o alvo `m0_qt_shell_ui_lupdate` nem `develop.ps1 format -Apply`. Formate só os arquivos tocados, com `qmlformat` 6.11.2 ou `clang-format` 19.1.1 em modo de conferência.
- **Fontes:** todo `Text` novo define família e tamanho com tokens do contrato.
- **Foco (fatos medidos no Qt 6.11.2):**
  - um popup é uma cerca de Tab;
  - o foco volta no `closed`, não no `aboutToHide`. Um botão de diálogo que abre outro diálogo adia a abertura para o `closed` do primeiro;
  - um `Dialog` Basic precisa de `header: null` (o `AuroraDialog` já faz);
  - `CloseOnEscape` engole os atalhos da janela;
  - listas virtualizadas com foco usam `cacheBuffer: 0`. A grade de avatares tem 20 itens e `interactive: false`: todos ficam criados;
  - um `ScrollView` com `clip` corta também o anel de foco: a página usa `PageSurface.revealMargin` e as peças, `ringBleed` (`2 + contract.focusRingWidth`);
  - `KeyNavigation` é recíproco: nunca aponte de item oculto para item de fora;
  - um `AuroraStepper` editável é uma parada de Tab só, com o foco no `SpinBox` ou no `stepper-input`; os testes olham `fieldFocused`, não `activeFocusItem`.
- **Testes Quick:**
  - rodam com `QT_FATAL_WARNINGS=1`;
  - sem esperas de tempo novas: use `tryVerify`, `tryCompare` e `waitForPolish`. Antes de clicar num diálogo ou popup, espere `opened`, não `visible`. As esperas que já existem (`tst_profile.qml:133`, `:203`, `:209`; `tst_track_details.qml:220`, `:246`, `:457`) ficam como estão;
  - **nenhum teste desta fatia toca som nem usa rede.** Os testes usam o driver de presenter de teste e o perfil falso de `tst_profile.qml`; a troca de saída de áudio é a do driver (`setLocalAudioOutputs`), que não abre dispositivo. Se alguém quiser conferir a saída de áudio ou a sincronia com som real, isso pede aviso e permissão do mantenedor antes e fica fora das execuções padrão;
  - para rodar uma só função, use o nome do `TestCase` como prefixo: `AuroraSettings::test_x` (`tst_settings.qml`, novo), `ShellPreferences::test_x` (`tst_preferences.qml`), `ListenerProfile::test_x` (`tst_profile.qml`), `TrackDetails::test_x` (`tst_track_details.qml`), `DetailsScrollContrast::test_x`, `AuroraChoices::test_x`, `AuroraDialogs::test_x`, `AuroraPages::test_x`, `ShellIcons::test_x`.
- **Lição do plano 10:** o passo 4 de toda tarefa que mexe numa peça compartilhada (`AuroraStepper`, `AuroraDialog`, `AvatarPicker`, `TrackDetailsField`, `RoomOutputOffsetField`) roda também os congelados (linha “Congelados” de “Comandos”) e as suítes dos outros consumidores da peça, listadas na tarefa. Toda tarefa que monta a casca (`Main.qml`) roda a linha “Casca”.
- **TDD:** cada mudança de comportamento da UI começa por um teste que falha. Troca de texto troca o pino com a mesma força e, onde o anexo diz “—”, cria o pino. Refatoração (tarefas 2 e 8) exige as suítes relevantes verdes antes e depois, sem teste novo artificial.
- **Arquivos QML novos** entram em `cmake/RcMusicUi.cmake`, ao lado dos parentes:
  - `PreferencesLegacyContent.qml`, `PreferencesAuroraContent.qml`, `PreferencesTabButton.qml` e `SettingsRow.qml`, depois de `PreferencesText.qml` (`:192`);
  - `TrackDetailsFormat.qml` e `TrackDetailsDialog.qml`, depois de `TrackDetailsText.qml` (`:199`).

  Nenhum arquivo sai do disco nesta fatia: `PreferenceChoice`, `PreferenceToggle`, `PreferenceSecondsField`, `RoomOutputOffsetField` e `TrackDetailsPanel` continuam no ramo legado (e `PreferenceToggle` também na `DownloadLyricsPanel`, na `PlaylistsLegacyContent` e na `WindowNotice`); `ListenerAvatar` continua na `QueuePanel`.
- **Ícones:** quatro novos, do Phosphor regular (`phosphor-icons/core`, commit `2b75f3ad12b420c9504ef05df8d2564a28f8500e`), no formato de `assets/icons/external.svg` (`viewBox="0 0 256 256"`, `fill="currentColor"`):
  - `sliders.svg` (`faders`), aba Geral;
  - `download.svg` (`download-simple`), aba Downloads;
  - `user.svg` (`user-circle`), aba Perfil;
  - `image.svg` (`image`), “Usar imagem própria…”.

  O aviso em `packaging/windows/notices/phosphor/` já cobre o conjunto. Os outros já existem: `play`, `sun`, `external`, `folder-open`, `check`, `check-circle`, `copy`, `close`, `arrow`, `caret-down`, `caret-right`, `minus`, `plus`.
- **Escopo:** nenhuma chamada de rede nova, nenhum serviço novo, nenhum formato de arquivo novo. O perfil, as preferências e a sessão gravam como hoje.
- **Sem dependência nova e sem telemetria.**
- **Commits:**
  - pequenos e atômicos, em Conventional Commits no imperativo em português, terminando com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`;
  - a documentação muda no mesmo commit da mudança que a afeta (`docs/user-guide.md`: “Metadados e detalhes” `:84-88`, “Perfil” `:90-94`, “Preferências, bandeja e restauração” `:121-133` e a menção ao ajuste de sincronia em `:109`);
  - mudança de `src/` nunca vai num commit `test:`, `docs:` ou `chore:`. A chave morta `ProfileText.currentAvatar` sai no commit `feat:` da tarefa 7, não num `chore:`;
  - nunca use `git stash` sem nome: a pilha é compartilhada entre worktrees. Nunca `reset`, `clean`, `rebase` nem `amend`.
- **Capturas:** confira cada uma a olho, nos dois tamanhos e nos dois temas, antes de dar a tarefa 10 por pronta.

### Comandos

Ambiente: `QT_QPA_PLATFORM=offscreen`, `QSG_RHI_BACKEND=software`, `QT_QUICK_CONTROLS_STYLE=Basic` e `QT_FATAL_WARNINGS=1`.

Um diretório de build, relativo à worktree: `$b='out/product/tests'`. Antes do primeiro Red, `ctest --test-dir $b -N -R '^rc_music\.ui\.(quick|contract|build-boundary)$'` tem de listar os três testes. O que não aparecer fica registrado como **não executado**, com o motivo, e nunca conta como aprovado.

| Para | Comando | Passou quando |
|---|---|---|
| Compilar os testes Quick | `cmake --build $b --target rc_music_ui_quick_tests rc_music_ui_contract_tests` | sem erro |
| Um arquivo Quick | `& "$b/tests/ui/rc_music_ui_quick_tests.exe" -input tests/ui/quick/<arquivo>.qml -import "$b/tests/ui/qml" -o -,txt` | `Totals: N passed, 0 failed` |
| Uma função Quick | o mesmo, com `<TestCase>::test_<nome>` no fim | `Totals: 1 passed, 0 failed` |
| Congelados | “Um arquivo Quick” para cada um de `tst_empty_shell`, `tst_high_contrast`, `tst_lifecycle`, `tst_lifecycle_transitions`, `tst_keyboard_shortcuts`, `tst_keyboard_exit`, `tst_keyboard_full_journey`, `tst_aurora_shell`, `tst_lyrics_reader`, `tst_preferences`, `tst_accessibility_announcements`, `tst_accessibility_state_focus` e `tst_accessibility_visual_motion` | 0 failed em cada |
| Casca | “Um arquivo Quick” para `tst_aurora_navigation`, `tst_aurora_composition` e `tst_playlists` | 0 failed em cada |
| Contrato de UI | `ctest --test-dir $b -R '^rc_music\.ui\.contract$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Smokes de processo | `ctest --test-dir $b -R '^rc_music\.process\.(combined-startup\|error-recovery\|tray-lifecycle)$' --output-on-failure --no-tests=error` | `100% tests passed` |

Antes de qualquer smoke de processo, recompile `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests`: um executável velho deu verde falso na fatia 8.

A validação completa roda uma vez, na tarefa 10.

## Foco da revisão

1. **O fixture muda de cara ou de comportamento.** Um id, um texto fixado, a ordem de Tab ou o fechar das Configurações legadas mudam; ou os dois conteúdos (ou os dois Detalhes) existem ao mesmo tempo e `findChild` acha o errado.
   - Esperado: `PreferencesLegacyContent` é o conteúdo de hoje; só um `Loader` de cada par fica ativo; os congelados passam sem edição em todas as tarefas.
   - Testes: a linha “Congelados” no passo 4 de cada tarefa; tarefa 2, `test_onlyOneSettingsContentExists`; tarefa 8, `test_onlyOneDetailsSurfaceExists`.
2. **O foco se perde.** Ao trocar de aba, ao voltar de um seletor nativo (pasta, imagem), ao salvar o apelido, ao fechar os Detalhes com o controle focado sumindo, ou quando um aviso da janela disputa o foco com os Detalhes.
   - Esperado: a aba escolhida fica com o foco; os seletores devolvem o foco ao botão que os abriu; “Salvar apelido” mantém o foco no campo ou no botão; os Detalhes seguem as regras de hoje (`reconcilePanelFocus`, `fallbackFocusItem`, `focusRestoreAllowed`).
   - Testes: tarefa 3, `test_tabColumnMovesBetweenSectionsAndKeepsFocus`; tarefa 5, `test_downloadFolderPickerReturnsFocus`; tarefa 6, `test_savingTheNicknameShowsAndAnnouncesTheResult`; tarefa 9, os testes locais de `tst_track_details` com a mesma força.
3. **Esc e atalhos vazam com um popup aberto.** A lista da saída de áudio, um seletor nativo, os Detalhes ou o primeiro uso abertos, e Esc fecha a página, ou Espaço pausa.
   - Esperado: Esc fecha só o popup; o primeiro uso ignora Esc; Espaço num passo editável não pausa.
   - Testes: tarefa 4, `test_audioOutputListHoldsEscape`; tarefa 7, `test_dialogStaysOpenOnEscape`; `tst_aurora_pages::test_inlinePageDoesNotTrapTabAndEditorsOwnTheirKeys`.
4. **A janela de 720×520 corta alguma coisa.** A coluna de abas, “Abrir Aplicativos padrão do Windows”, a grade de 20 avatares, os cartões Faixa e Áudio lado a lado.
   - Esperado: as linhas empilham (nome em cima, controle embaixo) quando o cartão é estreito; a grade ajusta as colunas à largura; os Detalhes ficam em uma coluna quando o corpo do diálogo é estreito; o anel de 3 px não é cortado; nada sai da janela.
   - Testes: tarefa 3, `test_minimumWindowKeepsSettingsReachable`; tarefa 6, `test_avatarGridFitsTheMinimumWindow`; tarefa 9, `test_detailsFitTheMinimumWindow`.
5. **Um valor muda sem a pessoa pedir.** O passo grava a cada tecla, aceita fora de 1–300 ou de ±500, perde o sinal; a saída de áudio troca de identidade quando a lista muda; o tema ou o movimento gravam ao só passar o foco.
   - Esperado: os passos gravam no `valueModified`, dentro dos limites; a sincronia usa um só formatador com sinal (`RoomText.outputOffsetText`); a saída segue a identidade confirmada (teste de hoje, movido); os segmentados gravam só no `activated`.
   - Testes: tarefa 4, `test_secondsSteppersCommitWithinTheirLimits`, `test_roomOutputOffsetIsAdjustedByKeyboardWithinItsLimits` e `test_audioOutputChoiceUsesConfirmedIdentityAcrossTopologyChanges`; tarefa 5, `test_themeAndMotionSaveOnlyWhenChosen`.

## Decisões deste plano

- **Escopo:** a fatia 11 do spec e o comportamento novo 7 nas três telas desta fatia. Ficam fora:
  - os avisos de dados salvos (`PreferencesText.qml:39-:71`, `PreferencePersistenceNotice`) e os erros de saída de áudio (`ErrorText.qml:16`, `:19`): fatia 13 (“Avisos e bandeja”);
  - “Informações copiadas.” da Atividade: já entrou na fatia 9 (o anúncio fica com a passada de acessibilidade);
  - `ShellUiContract.cpp:194` (“Preferências” do fixture): não muda (ver “Achados”, 1);
  - qualquer mudança em C++.

### Configurações

- **Página (`PreferencesPanel`, `PageSurface`, `objectName: "preferences-panel"`):** guarda o que guarda hoje (`section`, `requestedSection`, `profileSection`, os `profile*`, `directoryChoiceOwner`, `audioOutputSelectionRejected`, `downloadFolderAvailable`, `profileSectionAvailable`, `profileEditable`, `audioOutputDevices`, `selectedAudioOutputIndex`), os dois seletores nativos (`preferences-download-directory-picker` e `preferences-avatar-image-picker`) e as funções de hoje. O que hoje lê um id do conteúdo passa pela fachada `content` (`contentLoader.item`), que os dois conteúdos implementam com a mesma interface (ver tarefa 2).
  - `contentItem: Loader { objectName: "preferences-content"; sourceComponent: root.embedded ? root.auroraContent : root.legacyContent }`, como `DownloadsPanel.qml:381-399`.
  - `compact: bool` novo (passado pela casca, como as outras páginas) e `revealMargin` igual ao `ringBleed`.
  - `blockingUiOpen`: os dois seletores, como hoje, mais `content.popupOpen` (a lista da saída de áudio aberta, no Aurora).
- **Cabeçalho:** `PageHeader` editorial com `NavigationText.settingsEyebrow`, `settings` e `settingsDescription` (textos novos do anexo). Na janela compacta, `titleOnly`, como Biblioteca, Playlists, Atividade e Ouvir junto. **Sem botão de fechar:** Esc fecha a página pelo `PageSurface` quando nada bloqueia. `NavigationText.closeSettings` fica sem uso e sai do catálogo na tarefa 3.
- **Coluna de abas (`preferences-tabs`, `ColumnLayout`, 200 px; 160 px com `compact`):** uma `PreferencesTabButton` por seção, na ordem de hoje e com os ids de hoje:

  | Id | Texto | Ícone | Visível quando |
  |---|---|---|---|
  | `preferences-general` | `contract.sectionGeneral` | `sliders` | sempre |
  | `preferences-playback` | `contract.sectionPlayback` | `play` | sempre |
  | `preferences-appearance` | `contract.sectionAppearance` | `sun` | sempre |
  | `preferences-downloads` | `PreferencesText.downloads` | `download` | `downloadFolderAvailable` |
  | `preferences-profile` | `ProfileText.section` | `user` | `profileSectionAvailable` |

  - **`PreferencesTabButton` (`AbstractButton`):** `required contract`, `controlId`, `iconName`; `checkable`, `autoExclusive`; altura 40, raio `radiusControl`, ícone de 18 px, espaço 12, texto em `bodyFontFamily`/`typeBody` com elipse à direita. Marcada: fundo `selectionColor`, texto e ícone em `accentColor`, peso 600; em alto contraste, contorno de 2 px em `textPrimaryColor` na marcada e sem fundo tonal. Hover pelo `AuroraInteraction`. Anel de foco `AuroraFocusRing`. `Accessible.role: Accessible.PageTab`, `Accessible.checkable: true`, `Accessible.checked: checked`, `Accessible.id: controlId`, `Accessible.name: text`. `flat: true` (propriedade só de leitura, para o teste de hoje que olha `tab.flat` continuar com o mesmo sentido: aba discreta).
  - Cada aba é uma parada de Tab, como hoje (ver “Achados”, 9). ↑ e ↓ também movem entre as abas visíveis e escolhem a seção, sem sair da coluna.
  - Abrir a página foca a aba da seção atual (`focusFirst()`): a Geral numa abertura comum, a Perfil quando quem abriu foi o chip do perfil (ver “Achados”, 10).
- **Cartão da seção (`preferences-section`, `Rectangle`):** fundo `surfaceColor`, raio 16, margens internas 22 na horizontal e 6 na vertical; em alto contraste, contorno de 2 px em `textPrimaryColor`. Uma seção por vez (`StackLayout`), como hoje. Sem título da seção: os `preferences-section-title-*` saem do Aurora (ficam no legado, ocultos como hoje).
- **`SettingsRow` (`Item`):** `required contract`, `label: string`, `description: string` (vazia esconde), `controlId` (vira `objectName: "preferences-row-" + controlId`), `last: bool` (sem divisor), `stacked: bool` e `default property alias control`. Lado a lado: à esquerda, o nome (peso 600, `typeBody`) e a explicação (`typeCaption`, `textSecondaryColor`, quebra de linha); à direita, o controle, alinhado ao centro. Empilhada (`stacked`, ou largura menor que 480): o controle vai para baixo do nome, alinhado à esquerda, com a largura do cartão. Divisor de 1 px em `dividerColor` (em alto contraste, `borderColor`) embaixo, salvo em `last`. A linha não é parada de Tab nem tem nome acessível próprio: cada controle tem o seu.
- **Geral:**

  | Linha (`label`) | Explicação | Controle |
  |---|---|---|
  | `closeBehavior` (“Ao fechar a janela”) | — | `close-behavior`: `AuroraSegmented`, `label: closeBehavior`, opções `[minimizeToTray, exitApp]`, `currentIndex` pela preferência; `activated(i)` chama `setClosePreference` como hoje |
  | `restoreSession` | — | `restore-session`: `AuroraSwitch`, `label: restoreSession`; `toggled` chama `setRestoreLastSession(checked)` |
  | `startMinimized` | `trayRequired` quando `!trayAvailable` | `start-minimized`: `AuroraSwitch`, `label: startMinimized`, `description: trayRequired` quando `!trayAvailable`, `enabled: trayAvailable \|\| checked` (como hoje) |
  | `defaultApps` (“Aplicativos padrão”, ver “Achados”, 3), só com `defaultAppsSettingsSupported` | `openDefaultAppsSettingsDescription` | `open-default-apps-settings`: `AuroraButton` Tonal, ícone `external`, `text: openDefaultAppsSettings`, `description` com o motivo de hoje quando desabilitado (`defaultAppsSettingsUnavailable` ou `defaultAppsSettingsOpening`); abaixo, `default-apps-settings-feedback` (`AuroraFeedback`, `Error` em `Failed`, `Warning` em indisponível), com o anúncio `Assertive` de hoje (`announceDefaultAppsSettingsFeedback`) |

  - `preferences-memory-note` (`memoryNote`, `typeCaption`, `textSecondaryColor`) fica no fim do cartão da Geral, não em todas as seções (ver “Achados”, 4).
- **Reprodução:**

  | Linha | Explicação | Controle |
  |---|---|---|
  | `backwardSeconds` | — | `skip-backward-seconds`: `AuroraStepper`, `from: 1`, `to: 300`, `stepSize: 1`, sem sufixo (ver “Achados”, 3), editável; `valueModified` chama `setSkipBackwardSeconds(value)` |
  | `forwardSeconds` | — | `skip-forward-seconds`: idem, com `setSkipForwardSeconds` |
  | `queueEnd` | — | `queue-end-behavior`: `AuroraSegmented`, opções `[keepSelection, clearSelection]`; `activated(i)` chama `setQueueEndPreference` como hoje |
  | `audioOutput`, só com `audioOutputSelectionSupported` | o texto de `audio-output-device-feedback` de hoje, quando houver | `audio-output-device`: `AuroraSelect`, `label: audioOutput`, `model: [systemDefaultAudioOutput] + nomes`, `currentIndex: selectedAudioOutputIndex`, `displayText: missingAudioOutput` com índice −1 (como hoje), `description` com o retorno; `activated(i)` chama `selectAudioOutput(i)`. `audio-output-device-feedback` fica como `AuroraFeedback` (`Error` em `audioOutputSelectionRejected`, neutro no resto) abaixo do controle, com o texto de hoje |
  | `roomOutputOffset` (“Ajuste de sincronia na sala”) | `roomOutputOffsetHint` | `room-output-offset`: `AuroraStepper`, `stepSize: 10`, `from`/`to` do presenter, `formatValue: ms => roomText.outputOffsetText(ms)`, `description: roomOutputOffsetHint`, editável; `valueModified` chama `setRoomOutputOffsetMs(value)`; `enabled: !presenter.exiting` |

  - Os dois passos de segundos ficam em linhas próprias (o mockup as põe uma sobre a outra).
  - O retorno da saída de áudio não é anunciado hoje (`StaticText`); continua assim (passada de acessibilidade).
- **Aparência:**
  - `theme-mode`: `AuroraSegmented`, `label: theme`, opções `[contract.themeSystem, contract.themeLight, contract.themeDark]`; `activated(i)` grava como hoje;
  - `motion-mode`: `AuroraSegmented`, `label: motion`, opções `[contract.motionSystem, contract.motionReduced]`;
  - `preferences-high-contrast-note` (`highContrastActive`, texto novo), só com `contract.highContrast`, no topo do cartão, como `AuroraNotice` Info sem ações (`controlId: "preferences-high-contrast-note"`; o nome acessível é o texto).
- **Downloads:** linha `downloadDirectory` (“Pasta padrão de downloads”, empilhada sempre):
  - `preferences-download-directory`: o caminho, `Text` em `typeCaption`, fonte monoespaçada do contrato se houver (senão `bodyFontFamily`), fundo `canvasColor` num retângulo de 36 px com raio `radiusControl`, elipse no meio e o caminho inteiro no nome acessível;
  - `preferences-change-download-directory`: `AuroraButton` Tonal, ícone `folder-open`, `changeDownloadDirectory` (“Alterar pasta…”), habilitado como hoje; chama `chooseDownloadDirectory()`;
  - `preferences-download-directory-feedback`: o status de hoje, em `typeCaption`, como hoje.
- **Perfil:**
  - topo: `preferences-profile-avatar` (`AuroraAvatar` de 64 px, redondo) e `preferences-profile-name` (o apelido salvo, `headingFontFamily`, 24 px, elipse); divisor;
  - linha `nickname` (“Apelido”, empilhada): `preferences-profile-nickname` (`AuroraTextField`, `label: nickname`, `maximumLength: 128`, `errorText`: `saveFailed` com `profileNicknameRejected`, `nicknameInvalid` com rascunho inválido, vazio no resto; Enter salva) e, ao lado, `preferences-profile-save` (`AuroraButton` Tonal, ícone `check`, `saveNickname`, habilitado como hoje); abaixo, `preferences-profile-feedback` (`AuroraFeedback` Success com `nicknameSaved`, só depois de salvar, e anunciado `Polite` uma vez);
  - linha `avatar` (“Avatar”, empilhada): à direita do nome, `preferences-profile-custom-avatar` (`AuroraButton` Tonal compacto, ícone `image`, `customAvatar` “Usar imagem própria…”); `preferences-profile-custom-avatar-note` (`customAvatarActive`, quando `avatarIndex < 0`); `preferences-profile-avatar-picker` (`AvatarPicker`, `optionObjectName: "preferences-"`, colunas pela largura); `preferences-profile-custom-avatar-feedback` (`AuroraFeedback` Error com `customAvatarRejected`);
  - `preferences-profile-unavailable` (`AuroraNotice` Warning sem ações, `unavailable`) no lugar de tudo isso quando o perfil não pode ser editado.
- **`AvatarPicker` (todos os consumidores):** cada opção é um `AuroraAvatar` redondo de 44 px; a escolhida tem anel de 3 px em `accentColor` com folga de 3 px em `surfaceColor` (no primeiro uso, `surfaceRaisedColor`, por `ringBackground: color`); o foco tem o anel do `AuroraFocusRing` com raio cheio, fora do anel da escolha. `columns` passa a ser ligado de fora; os consumidores dão `Math.max(4, Math.floor(largura / cellSize))`. A navegação e os ids de hoje ficam (`<optionObjectName>avatar-option-<i>`, uma parada de Tab, setas, Espaço e Enter escolhem, clique escolhe).

### Primeiro uso

- **`ProfileSetupDialog` (`AuroraDialog`, `controlId: "profile-setup-dialog"`, `closable: false`, `closePolicy: Popup.NoAutoClose`, `preferredWidth: 640`, `title: setupTitle`, `titleSize: contract.typeHeading`, `subtitle: setupMessage`):**
  - `headerLeading`: `profile-current-avatar` (`AuroraAvatar` de 72 px, redondo, `source` do perfil);
  - corpo: linha `nickname` (`SettingsRow` empilhada, sem divisor) com `profile-nickname` (`AuroraTextField`, `maximumLength: 128`, `errorText`: `saveFailed` depois de uma falha, `nicknameInvalid` com rascunho inválido; o erro aparece embaixo do campo como `profile-nickname-error`; Enter tenta salvar) e linha `avatar` com `profile-avatar-picker` (`AvatarPicker`, `optionObjectName: ""`);
  - ação: `profile-continue` (`AuroraButton` Primary, ícone `arrow`, `continueLabel`, `enabled: draftValid`); desabilitado, segue o estado desabilitado da peça (opacidade e, em alto contraste, `disabledTextColor`);
  - `initialFocusItem`: `profile-nickname`. Ao fechar (perfil salvo), o foco vai a `fallbackFocusItem` (`sideNavigation.nowButton`), por `Qt.callLater`, como hoje.
  - Esc não fecha; os atalhos da janela continuam calados (`windowContextFree` já olha `profileSetupDialog.visible`).

### Detalhes da faixa

- **Casca (`Main.qml`):** dois `Loader` síncronos e exclusivos, `legacyDetailsLoader` (`active: !inlinePages`, `TrackDetailsPanel`) e `auroraDetailsLoader` (`active: inlinePages`, `TrackDetailsDialog`), e a fachada `readonly property var trackDetails` (o item do ativo) com `readonly property bool trackDetailsOpen: trackDetails !== null && trackDetails.visible`. Os usos de hoje de `trackDetailsPanel` (`:103`, `:112`, `:438`, `:449`, `:460`, `:471`, `:481`, `:494`, `:507`, `:1078`, `:1135`) passam à fachada. Os dois recebem `fallbackFocusItem: preferencesButton` e o `focusRestoreAllowed` de hoje (`:1094`).
- **`TrackDetailsFormat.qml` (`QtObject`):** `formatInteger`, `formatText`, `formatDuration`, `metadataFieldName`, `metadataReadFailure`, `formatDiagnostic` e `formatDiagnostics`, movidos de `TrackDetailsPanel.qml:40-159` sem mudança. Os dois Detalhes o usam.
- **`TrackDetailsDialog` (`AuroraDialog`, `controlId: "track-details-panel"`, `closeControlId: "track-details-close"`, `closeText: TrackDetailsText.close`, `scrollObjectName: "track-details-scroll"`, `preferredWidth: 760`, `maximumHeight: 640`):**
  - mesma interface do legado: `presenter`, `fallbackFocusItem`, `focusRestoreAllowed`, `openFrom(opener)`, `close()`, `diagnosticsExpanded`;
  - cabeçalho: `headerLeading` com `track-details-cover` (`TrackArtwork` de 96 px, raio 12, `presenter.currentArtworkSource`); `eyebrow: contract.detailsTitle`; `title`: `detailsTitle` com `hasDetailsTitle`, senão `detailsFileName`, senão `contract.detailsTitle`; `titleSize: contract.typeHeading`; `subtitle`: artista e álbum que existirem, unidos por `" · "`;
  - corpo: uma grade de duas colunas (uma só quando a largura útil do corpo é menor que 560): `details-track-card` (Faixa: título, artista, álbum, número, ano, duração) e `details-audio-card` (Áudio: contêiner, codec, taxa de bits, taxa de amostragem, canais, profundidade); abaixo, ocupando as duas colunas, `details-file-card` (Arquivo: nome, tamanho, modificado; o caminho) e `details-diagnostics-card` (Diagnóstico). Cada cartão: fundo `surfaceColor`, raio 12, margens 14/16, título em peso 700 (`Accessible.role: Heading`); em alto contraste, contorno de 2 px. Os campos são `TrackDetailsField` com `labelWidth: 130` e os ids de hoje (`details-<campo>-value`);
  - caminho: `details-file-path-value` (`AuroraTextField` só de leitura, `label: filePath`, o caminho, `Ctrl+A` e `Ctrl+C` funcionam; sem caminho, mostra o “Não informado” de hoje) e `details-copy-path` (`AuroraButton` Tonal compacto, ícone `copy`, `copyPath`); `details-path-copied` (`AuroraFeedback` Success, `pathCopied`) depois de copiar, com o anúncio `Polite` de hoje;
  - diagnóstico: sem diagnóstico, `details-diagnostics-empty` (`noDiagnostics`); com, `details-diagnostics-toggle` (`AuroraButton` Quiet, ícone `caret-right` fechado e `caret-down` aberto, `showDiagnostics`/`hideDiagnostics`, `checkable`, `Accessible.checked` como hoje), e aberto, `details-diagnostics-value` (`AuroraTextArea` só de leitura, `wraps`, texto puro) e `details-copy-diagnostics` (Tonal compacto, `copy`, `copyDiagnostics`); `details-diagnostics-copied` (`AuroraFeedback` Success, `diagnosticsCopied`) depois de copiar, com o anúncio de hoje;
  - os retornos somem quando o diálogo fecha, quando a faixa dos Detalhes muda e quando o outro é copiado;
  - foco: ao abrir, `track-details-close` (como hoje) e o anúncio `opened`; a ordem é × → caminho → Copiar caminho → Mostrar diagnóstico → diagnóstico → Copiar diagnóstico; a reconciliação de hoje (`activePanelControl`, `reconcilePanelFocus`, `observePanelFocus`, `lastFocusItem`) é portada; ao fechar, o foco vai a quem abriu ou ao `fallbackFocusItem`, por `Qt.callLater` com revisão, só com `focusRestoreAllowed` (o `previousFocus` do `AuroraDialog` fica `null`);
  - alto contraste: o diálogo usa o fundo opaco e o contorno de 2 px da peça.

### Ordem de Tab

| Tela | Ordem |
|---|---|
| Configurações (todas as seções) | abas visíveis, de cima para baixo → controles da seção, de cima para baixo → borda da página (`nextFocusItem`); Shift+Tab inverso |
| Geral | `close-behavior` (uma parada; setas trocam) → `restore-session` → `start-minimized` (só habilitado) → `open-default-apps-settings` (só suportado e habilitado) |
| Reprodução | `skip-backward-seconds` → `skip-forward-seconds` → `queue-end-behavior` → `audio-output-device` (se suportado) → `room-output-offset` |
| Aparência | `theme-mode` → `motion-mode` |
| Downloads | `preferences-change-download-directory` |
| Perfil | `preferences-profile-nickname` → `preferences-profile-save` (só habilitado) → `preferences-profile-custom-avatar` → `preferences-profile-avatar-picker` (uma parada) |
| Primeiro uso | `profile-nickname` → `profile-avatar-picker` → `profile-continue` (só habilitado) → de volta ao campo (cerca do popup) |
| Detalhes | `track-details-close` → `details-file-path-value` → `details-copy-path` → `details-diagnostics-toggle` → `details-diagnostics-value` → `details-copy-diagnostics` (cada um só quando existe) → de volta ao × |

No Perfil, a ordem segue a ordem visual: o botão “Usar imagem própria…” fica à direita do rótulo “Avatar”, acima da grade.

### Janela de 720×520

- Configurações: a coluna de abas fica com 160 px; o cartão fica com o resto; as linhas empilham abaixo de 480 px de largura; o segmentado usa `maximumWidth` igual à largura útil da linha e quebra linha sem elipse; “Abrir Aplicativos padrão do Windows” fica inteiro numa linha empilhada; a grade de avatares ajusta as colunas.
- Primeiro uso: o diálogo fica com `min(640, janela − 48)` e rola por dentro (`reveal` da peça); a grade ajusta as colunas.
- Detalhes: o diálogo fica com `min(760, janela − 48)` × `min(altura, janela − 48, 640)`; abaixo de 560 de corpo, uma coluna; o item focado fica à vista.

### Ids

Mantidos (os testes de hoje os usam): `preferences-panel`, `preferences-general`, `preferences-playback`, `preferences-appearance`, `preferences-downloads`, `preferences-profile`, `close-behavior`, `restore-session`, `start-minimized`, `open-default-apps-settings`, `default-apps-settings-feedback`, `skip-backward-seconds`, `skip-forward-seconds`, `queue-end-behavior`, `audio-output-device`, `audio-output-device-feedback`, `room-output-offset`, `theme-mode`, `motion-mode`, `preferences-high-contrast-note`, `preferences-download-directory`, `preferences-change-download-directory`, `preferences-download-directory-feedback`, `preferences-download-directory-picker`, `preferences-avatar-image-picker`, `preferences-memory-note`, `preferences-profile-unavailable`, `preferences-profile-avatar`, `preferences-profile-nickname`, `preferences-profile-save`, `preferences-profile-feedback`, `preferences-profile-custom-avatar-note`, `preferences-profile-avatar-picker`, `preferences-avatar-option-<i>`, `preferences-profile-custom-avatar`, `preferences-profile-custom-avatar-feedback`, `profile-setup-dialog`, `profile-current-avatar`, `profile-nickname`, `profile-nickname-error`, `profile-avatar-picker`, `avatar-option-<i>`, `profile-continue`, `track-details-panel`, `track-details-close`, `track-details-scroll`, `details-<campo>-value`, `details-file-path-value`, `details-copy-path`, `details-diagnostics-empty`, `details-diagnostics-toggle`, `details-diagnostics-value`, `details-copy-diagnostics`.

Saem do Aurora (o legado os mantém): `preferences-close` e `preferences-section-title-<seção>`; `details-scrollbar` (a barra da peça se chama `dialog-scrollbar`).

Novos: `preferences-content`, `preferences-tabs`, `preferences-section`, `preferences-row-<controlId>`, `close-behavior-<i>`, `queue-end-behavior-<i>`, `theme-mode-<i>`, `motion-mode-<i>`, `preferences-profile-name`, `preferences-profile-nickname-error`, `track-details-cover`, `details-track-card`, `details-audio-card`, `details-file-card`, `details-diagnostics-card`, `details-path-copied`, `details-diagnostics-copied`, e nas peças `dialog-eyebrow`, `dialog-subtitle`, `dialog-scrollbar`.

### Textos novos e trocados

Exatos. Nenhum plural novo.

| Onde | Chave | Texto |
|---|---|---|
| `PreferencesText.qml:5` | `closeBehavior` (troca) | `Ao fechar a janela` |
| `PreferencesText.qml:6` | `minimizeToTray` (troca) | `Continuar na bandeja` |
| `PreferencesText.qml:7` | `exitApp` (troca) | `Sair do RC Music` |
| `PreferencesText.qml:10` | `trayRequired` (troca) | `Precisa da bandeja do sistema, que não está disponível agora.` |
| `PreferencesText.qml:15` | `openDefaultAppsSettings` (troca) | `Abrir Aplicativos padrão do Windows` |
| `PreferencesText.qml:16` | `openDefaultAppsSettingsDescription` (troca) | `Abre as Configurações do Windows em outra janela.` |
| `PreferencesText.qml:17` | `defaultAppsSettingsOpening` (troca) | `Abrindo as Configurações do Windows…` |
| `PreferencesText.qml:18` | `defaultAppsSettingsUnavailable` (troca) | `A página Aplicativos padrão do Windows não está disponível.` |
| `PreferencesText.qml:19` | `defaultAppsSettingsFailed` (troca) | `Não foi possível abrir Aplicativos padrão. No Windows, abra Configurações > Aplicativos > Aplicativos padrão.` |
| `PreferencesText.qml:30` | `noAudioOutputs` (troca) | `Nenhuma saída de áudio encontrada.` |
| `PreferencesText.qml:37` | `highContrastActive` (troca) | `O alto contraste do Windows está ligado. O tema escolhido volta quando você desligá-lo.` |
| `PreferencesText.qml:38` | `memoryNote` (troca) | `As configurações ficam salvas neste computador. Ao restaurar a última sessão, a faixa volta pausada. Ao iniciar minimizado, o RC Music abre direto na bandeja, se ela estiver disponível.` |
| `PreferencesText` | `legacyCloseBehavior` (nova, só legado, ver “Achados”, 1) | `Ao fechar` |
| `PreferencesText` | `legacyOpenDefaultAppsSettings` (idem) | `Abrir Aplicativos Padrão` |
| `PreferencesText` | `legacyOpenDefaultAppsSettingsDescription` (idem) | `Abre as configurações oficiais do Windows em outra janela.` |
| `PreferencesText` | `legacyDefaultAppsSettingsUnavailable` (idem) | `As configurações de Aplicativos Padrão do Windows não estão disponíveis.` |
| `PreferencesText` | `legacyDefaultAppsSettingsFailed` (idem) | `Não foi possível abrir Aplicativos Padrão. Abra Configurações > Aplicativos > Aplicativos Padrão.` |
| `PreferencesText` | `legacyHighContrastActive` (idem) | `O alto contraste do sistema está ativo. O tema escolhido será usado quando ele for desativado.` |
| `PreferencesText` | `legacyMemoryNote` (idem) | `As preferências são salvas localmente. Quando a restauração da última sessão está ativa, ela é retomada pausada; iniciar minimizado mantém o aplicativo na bandeja quando ela está disponível.` |
| `PreferencesText` | `defaultApps` (nova, mockup, ver “Achados”, 3) | `Aplicativos padrão` |
| `PreferencesText` | `roomOutputOffsetValue` (sai, tarefa 4) | — (o formatador único é `RoomText.outputOffsetText`) |
| `NavigationText.qml:56` (anexo `:41`) | `settingsEyebrow` (troca) | `AJUSTES DO RC MUSIC` |
| `NavigationText.qml:57` (anexo `:42`) | `settingsDescription` (troca) | `Aparência, reprodução, downloads e perfil.` |
| `NavigationText.qml:51` | `closeSettings` (sai, tarefa 3) | — |
| `TrackDetailsText.qml:20` | `modifiedUtc` (troca) | `Modificado em (UTC)` |
| `TrackDetailsText.qml:31` | `noDiagnostics` (troca) | `Nenhum problema encontrado.` |
| `TrackDetailsText.qml:39` | `metadataSourceUnavailable` (troca) | `Não foi possível abrir o arquivo para ler as informações da faixa.` |
| `TrackDetailsText.qml:40` | `metadataUnsupportedFormat` (troca) | `O RC Music não lê as informações deste formato de arquivo.` |
| `TrackDetailsText.qml:41` | `metadataInvalidData` (troca) | `As informações deste arquivo estão danificadas.` |
| `TrackDetailsText.qml:42` | `metadataReadFailed` (troca) | `Não foi possível ler as informações deste arquivo.` |
| `TrackDetailsText.qml:47` | `artworkEncodedBytesExceeded` (troca) | `A capa não foi carregada porque é grande demais ({bytes} bytes).` |
| `TrackDetailsText.qml:48` | `artworkAxisPixelsExceeded` (troca) | `A capa não foi carregada porque é grande demais ({width} × {height} px).` |
| `TrackDetailsText.qml:49` | `artworkPixelCountExceeded` (troca) | `A capa não foi carregada porque tem pixels demais.` |
| `TrackDetailsText.qml:50` | `artworkInvalidData` (troca) | `A capa não foi carregada porque está danificada.` |
| `TrackDetailsText.qml:51` | `metadataReadCancelled` (troca) | `A leitura das informações foi cancelada.` |
| `TrackDetailsText.qml:52` | `metadataReadExpired` (troca) | `A leitura das informações demorou demais.` |
| `ProfileText.qml:5` | `setupMessage` (troca) | `Escolha um apelido e um avatar. Eles aparecem para quem ouvir música junto com você. Dá para mudar depois em Configurações > Perfil.` |
| `ProfileText.qml:7` | `nicknameInvalid` (troca) | `Use de 1 a 32 caracteres, sem espaços repetidos nem caracteres especiais.` |
| `ProfileText.qml:11` | `currentAvatar` (sai, tarefa 7) | — |
| `ProfileText.qml:23` (anexo `:21`) | `unavailable` (troca) | `Não foi possível ler o seu perfil, ou ele foi criado por uma versão mais nova do RC Music. Ele não será alterado até você fechar o RC Music.` |

Os `legacy*` são lidos só por `PreferencesLegacyContent.qml`. As outras trocas valem para os dois modos (ver “Achados”, 2).

Reusados sem mudança: `PreferencesText.close` (só legado), `restoreSession`, `startMinimized`, `downloads`, `downloadDirectory`, `changeDownloadDirectory`, `chooseDownloadDirectory`, `backwardSeconds`, `forwardSeconds`, `invalidSeconds` (só legado), `queueEnd`, `keepSelection`, `clearSelection`, `audioOutput`, `systemDefaultAudioOutput`, `missingAudioOutput`, `missingAudioOutputMessage`, `roomOutputOffset`, `roomOutputOffsetHint`, `audioOutputSelectionFailed`, `theme`, `motion`; `ProfileText.setupTitle`, `nickname`, `saveFailed`, `avatar`, `avatarOption`, `continueLabel`, `section`, `saveNickname`, `nicknameSaved`, `customAvatar`, `chooseCustomAvatar`, `customAvatarFilter`, `customAvatarRejected`, `customAvatarActive`; os outros de `TrackDetailsText`; `RoomText.outputOffsetText` e `outputOffsetValue`; `ControlsText.close`; do contrato C++, `detailsTitle`, `preferencesTitle` (só legado), `sectionGeneral`, `sectionPlayback`, `sectionAppearance`, `themeSystem`, `themeLight`, `themeDark`, `motionSystem`, `motionReduced`.

---

### Task 1: peças — passo com texto livre, cabeçalho do diálogo e ícones

**Arquivos:**
- Criar: `assets/icons/sliders.svg`, `assets/icons/download.svg`, `assets/icons/user.svg` e `assets/icons/image.svg`
- Modificar: `src/ui/qml/AuroraStepper.qml` (validador), `src/ui/qml/AuroraDialog.qml` (cabeçalho, ids, altura máxima, barra de rolagem)
- Testes: `tests/ui/quick/tst_aurora_choices.qml`, `tst_aurora_dialogs.qml` e `tst_shell_icons.qml`

**Interfaces:**
- Consome: `AccessibleScrollBar` (`contract`), `AuroraIconButton`.
- Produz:
  - `AuroraStepper`: o `RegularExpressionValidator` do `stepper-input` aceita um número (com `+`, `-` ou `−` opcionais) cercado de qualquer texto sem dígitos, antes e depois, com espaços (por exemplo `/^[^0-9+\-−]*[+\-−]?[0-9]*[^0-9]*$/`). `valueFromText` continua achando o primeiro número com sinal;
  - `AuroraDialog`: `eyebrow: string` (vazio esconde; `dialog-eyebrow`, `typeEyebrow`, `accentColor`), `subtitle: string` (vazio esconde; `dialog-subtitle`, `typeBody`, `textSecondaryColor`, quebra de linha), `titleSize: int` (padrão `contract.typeSection`), `property alias headerLeading: <slot>.data` (à esquerda do bloco de título, alinhado ao topo; vazio não ocupa espaço), `closeText: string` (padrão `ControlsText.close`), `closeControlId: string` (padrão `controlId + "-close"`), `scrollObjectName: string` (padrão `"dialog-scroll"`), `maximumHeight: real` (padrão `Infinity`; `height = min(implicitHeight, janela − 2 × margin, maximumHeight)`) e a rolagem vertical com `AccessibleScrollBar` (`objectName: "dialog-scrollbar"`, a horizontal desligada). Os padrões mantêm todos os diálogos de hoje como estão;
  - os quatro ícones.

- [ ] **Passo 0: conferir `$b`** com `ctest -N` (ver “Comandos”). Registre o que faltar.
- [ ] **Passo 1: testes que falham.**
  - `tst_aurora_choices.qml`, novo `test_editableStepperAcceptsItsOwnFormattedText`: um `AuroraStepper` editável com `formatValue: n => "Até " + n + " pessoas além de você"` (literal permitido no teste), de 1 a 10. Digitar no `stepper-input` “Até 7 pessoas além de você” deixa `acceptableInput` verdadeiro, e Enter dá `value` 7; com `formatValue` de sinal (`+20 ms`), “−30 ms” dá −30; com sufixo vazio, “12” dá 12; “1a2” não é aceito;
  - `tst_aurora_dialogs.qml`, novo `test_dialogHeaderCarriesEyebrowSubtitleAndLeadingItem`: com `eyebrow`, `subtitle`, `titleSize: contract.typeHeading` e um `Rectangle` de 96 px em `headerLeading`, `dialog-eyebrow` e `dialog-subtitle` mostram os textos, o título usa `typeHeading`, o item fica à esquerda do título e acima do corpo; sem eles, `dialog-eyebrow` e `dialog-subtitle` ficam invisíveis e a altura do cabeçalho é a de hoje;
  - `tst_aurora_dialogs.qml`, novo `test_dialogNamesItsCloseAndScrollAndCapsItsHeight`: com `closeControlId: "x-close"`, `closeText` próprio e `scrollObjectName: "x-scroll"`, os ids e o nome acessível do × seguem; com `maximumHeight: 300` e corpo alto, `height` é 300 e a barra `dialog-scrollbar` é um `AccessibleScrollBar` que rola; o teste de hoje (`:252-254`, `track-details-close` “Fechar”) continua igual;
  - `tst_shell_icons.qml`: `sliders`, `download`, `user` e `image` entram no `catalog` (`:12`).
- [ ] **Passo 2: ver falhar** as três funções novas e `ShellIcons`.
- [ ] **Passo 3: implementar** conforme “Interfaces”. Os SVG vêm do commit do Phosphor indicado, só com `viewBox` e `fill="currentColor"`.
- [ ] **Passo 4: ver passar** `tst_aurora_choices`, `tst_aurora_dialogs`, `tst_shell_icons` e o contrato. Consumidores das peças: `tst_listening_room` e `tst_listening_room_roles` (passos e diálogos da sala), `tst_playlists`, `tst_playlists_fixture`, `tst_downloads`, `tst_downloads_fixture`, `tst_library`, `tst_local_queue_crud`, `tst_local_queue_deferred_focus`, `tst_primary_keyboard`, `tst_aurora_pages`, `tst_aurora_composition`, `tst_keyboard_full_journey` e a linha “Congelados”.
- [ ] **Passo 5: commit** `feat: dá ao diálogo Aurora sobretítulo, subtítulo e item à esquerda, e ao passo texto livre`

### Task 2: Configurações — conteúdo legado num `Loader` exclusivo

Refatoração sem mudança de comportamento: os dois modos ainda mostram o conteúdo de hoje.

**Arquivos:**
- Criar: `src/ui/qml/PreferencesLegacyContent.qml` e `src/ui/qml/PreferencesAuroraContent.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar: `src/ui/qml/PreferencesPanel.qml`
- Testes: novo `tests/ui/quick/tst_settings.qml` (`TestCase` `AuroraSettings`)

**Interfaces:**
- Consome: o estado e as funções de `PreferencesPanel` (via `panel: PreferencesPanel`).
- Produz:
  - `PreferencesPanel.contentItem` é um `Loader` (`preferences-content`) com `legacyContent`/`auroraContent`, como `DownloadsPanel.qml:381-399`; `readonly property var content: contentLoader.item`;
  - os dois conteúdos implementam: `focusFirst()`, `focusDownloadDirectoryButton()` (o botão “Alterar pasta…” se habilitado, senão a aba Downloads), `focusCustomAvatarButton()`, `resetSecondsDrafts()` (o legado chama `resetDraft()` dos dois campos; o Aurora não faz nada), `nicknameText: string` (lido e escrito pela página), `defaultAppsSettingsFeedbackItem: Item` (o `Text`/peça que anuncia), `popupOpen: bool` (o legado dá `false`) e `changeDownloadDirectoryEnabled: bool`;
  - as funções de hoje da página (`focusFirst`, `chooseDownloadDirectory`, `restoreDownloadDirectoryFocus`, `resetProfileDraft`, `saveProfileNickname`, `chooseCustomAvatar`, `finishCustomAvatarChoice`, `announceDefaultAppsSettingsFeedback`, `onAboutToShow`, `onClosed`) passam a ler o conteúdo pela fachada; `profileDraftValid` e `profileDraftInvalid` leem `content.nicknameText`;
  - `PreferencesLegacyContent.qml`: o `contentItem` de hoje, movido; `root.` vira `panel.`; os ramos `embedded` são resolvidos com `false` (somem os títulos de seção, os divisores e o ícone do fechar do Aurora; tudo o que o fixture mostra fica igual);
  - `PreferencesAuroraContent.qml`: nesta tarefa, o mesmo conteúdo com os ramos `embedded` resolvidos com `true` (o Aurora de hoje). As tarefas 3 a 6 o substituem seção por seção.

- [ ] **Passo 1: caracterizar.** Rode `tst_preferences`, `tst_profile`, `tst_aurora_pages`, `tst_audio_file_selection`, `tst_local_source_drop`, `tst_primary_keyboard`, `tst_local_transport_recovery`, `tst_local_queue_crud`, `tst_playlist_page_lifecycle`, a linha “Congelados” e a linha “Casca”, e guarde as contagens. Crie `tst_settings.qml` com o `Main` local (`testLocalPlayerPresenter`) e o fixture (`testPlayerPresenter`) e o teste `test_onlyOneSettingsContentExists`: no Aurora, `preferences-content` tem `item` com `embedded` verdadeiro e existe um só `preferences-general` na árvore (contando com `findChild` em todas as crianças); no fixture, idem com o conteúdo legado e `preferences-close` presente. Ele passa hoje no fixture e falha no Aurora só pela falta de `preferences-content` (Red pelo motivo certo).
- [ ] **Passo 2: ver falhar** `AuroraSettings::test_onlyOneSettingsContentExists`.
- [ ] **Passo 3: mover** conforme “Interfaces”, sem mudar texto, id, ordem nem regra.
- [ ] **Passo 4: ver passar** `tst_settings` e as mesmas suítes do passo 1, com as mesmas contagens, mais o contrato. `all_qmllint` sem aviso novo.
- [ ] **Passo 5: commit** `refactor: separa o conteúdo das Configurações em legado e Aurora`

### Task 3: Configurações — coluna de abas, linhas e a seção Geral

**Arquivos:**
- Criar: `src/ui/qml/PreferencesTabButton.qml` e `src/ui/qml/SettingsRow.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar:
  - `src/ui/qml/PreferencesAuroraContent.qml` (cabeçalho sem ×, coluna de abas, cartão, seção Geral; as outras seções seguem como na tarefa 2 dentro do cartão);
  - `src/ui/qml/PreferencesLegacyContent.qml` (lê as chaves `legacy*`);
  - `src/ui/qml/PreferencesPanel.qml` (`compact`, `revealMargin`, `focusFirst` foca a aba da seção atual no Aurora);
  - `src/ui/qml/PreferencesText.qml` (`:5`, `:6`, `:7`, `:10`, `:15-:19`, `:38`, `defaultApps` e as `legacy*` de `:5`, `:15`, `:16`, `:18`, `:19`, `:38`);
  - `src/ui/qml/NavigationText.qml` (`settingsEyebrow`, `settingsDescription`; tira `closeSettings`);
  - `src/ui/qml/Main.qml` (`compact` na página, como `DownloadsPanel` em `:661`);
  - `docs/user-guide.md` (“Preferências, bandeja e restauração”: a coluna de abas, “Ao fechar a janela”, “Continuar na bandeja”, “Sair do RC Music”, os interruptores e “Abrir Aplicativos padrão do Windows”; o nome da página é “Configurações”).
- Testes: `tests/ui/quick/tst_settings.qml`, `tst_aurora_pages.qml`, `tst_profile.qml` (sem edição) e `tst_aurora_navigation.qml` (sem edição)

**Interfaces:**
- Consome: `PageHeader`, `AuroraSegmented` (`maximumWidth`), `AuroraSwitch`, `AuroraButton`, `AuroraFeedback`, `AuroraFocusRing`, `AuroraInteraction`, `ShellIcon`, os ícones da tarefa 1.
- Produz: `PreferencesTabButton` e `SettingsRow` das “Decisões”; `PreferencesPanel.compact: bool`; os ids da Geral e da coluna; sai `preferences-close` do Aurora.

- [ ] **Passo 1: testes que falham.** Em `tst_settings.qml`:
  - `test_settingsPageHasATabColumnAndNoClose`: no Aurora, `preferences-tabs` fica à esquerda de `preferences-section`; as abas visíveis são Geral, Reprodução e Aparência (sem downloads nem perfil), com os ícones `sliders`, `play` e `sun`; a marcada tem fundo `selectionColor` e texto `accentColor`; não há `preferences-close` nem `preferences-section-title-general`; o eyebrow é “AJUSTES DO RC MUSIC” e a descrição, “Aparência, reprodução, downloads e perfil.”;
  - `test_tabColumnMovesBetweenSectionsAndKeepsFocus`: o foco abre em `preferences-general`; ↓ leva a `preferences-playback` e mostra a Reprodução (`skip-forward-seconds` visível), com o foco na aba; Tab sai da coluna para o primeiro controle da seção; com perfil e downloads, a coluna tem cinco abas com `download` e `user`; abrir pelo chip do perfil foca `preferences-profile`;
  - `test_generalSectionUsesRowsSegmentedAndSwitches`: `close-behavior` é um `AuroraSegmented` com “Continuar na bandeja” e “Sair do RC Music”; → e Espaço gravam `PlayerPresenter.Exit` (o passar do foco não grava); `restore-session` e `start-minimized` são `AuroraSwitch` com os nomes de hoje; sem bandeja, `start-minimized` fica desabilitado com a descrição “Precisa da bandeja do sistema, que não está disponível agora.” e volta a habilitar com bandeja; `open-default-apps-settings` é Tonal com `external`, nome “Abrir Aplicativos padrão do Windows” e descrição “Abre as Configurações do Windows em outra janela.”; a linha dele se chama “Aplicativos padrão”; `preferences-memory-note` tem o texto novo e fica só na Geral;
  - `test_defaultAppsFeedbackIsVisibleAndAnnounced`: o molde de `tst_preferences.qml:386-428` no Aurora, com os textos novos (“Não foi possível abrir Aplicativos padrão. No Windows, abra Configurações > Aplicativos > Aplicativos padrão.” e “A página Aplicativos padrão do Windows não está disponível.”), o mesmo papel, os mesmos anúncios e a mesma contagem;
  - `test_minimumWindowKeepsSettingsReachable`: a 720×520, a coluna tem 160 px, as linhas da Geral estão empilhadas, cada controle está dentro da janela e, com foco, dentro do `page-viewport` com o anel (folga de `ringBleed`).

  Em `tst_aurora_pages.qml`:
  - a linha `settings` de `test_pagesUseTheEditorialHeaderWithoutACard_data` passa a `close: ""` e `absentClose: "preferences-close"`;
  - `test_settingsUseQuietTabsAndSectionTitles` vira `test_settingsUseATabColumnWithoutSectionTitles`, com a mesma força: a aba é discreta (`flat`), clicar em Reprodução a marca (`checked`) e mostra `skip-forward-seconds`; nenhum `preferences-section-title-*` existe no Aurora; a seção visível fica dentro de `preferences-section`.

  `tst_aurora_navigation.qml` (linha `preferences`) e `tst_profile.qml` passam sem edição.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. O legado lê `legacyCloseBehavior`, `legacyOpenDefaultAppsSettings`, `legacyOpenDefaultAppsSettingsDescription`, `legacyDefaultAppsSettingsUnavailable`, `legacyDefaultAppsSettingsFailed` e `legacyMemoryNote` nos mesmos lugares de hoje; as outras trocas desta tarefa (`:6`, `:7`, `:10`, `:17`) chegam também ao legado (ver “Achados”, 2).
- [ ] **Passo 4: ver passar** `tst_settings`, `tst_aurora_pages`, `tst_profile`, `tst_audio_file_selection`, `tst_local_source_drop`, `tst_primary_keyboard`, `tst_local_transport_recovery`, `tst_local_queue_crud`, `tst_playlist_page_lifecycle`, a linha “Casca”, a linha “Congelados” (em especial `tst_preferences`, `tst_high_contrast`, `tst_keyboard_exit`, `tst_lifecycle_transitions`) e o contrato.
- [ ] **Passo 5: commit** `feat: dá às Configurações a coluna de abas, as linhas e a seção Geral do Aurora`

### Task 4: Configurações — Reprodução com passos, segmentado, seleção e sincronia

**Arquivos:**
- Modificar:
  - `src/ui/qml/PreferencesAuroraContent.qml` (seção Reprodução);
  - `src/ui/qml/RoomOutputOffsetField.qml` (tira `signedText` e `valueFormat`; usa `RoomText.outputOffsetText`, com o mesmo texto de hoje);
  - `src/ui/qml/PreferencesLegacyContent.qml` (tira o `valueFormat` do campo de sincronia);
  - `src/ui/qml/PreferencesText.qml` (`noAudioOutputs`; tira `roomOutputOffsetValue`);
  - `docs/user-guide.md` (Reprodução: − e + nos segundos e na sincronia; a menção de `:109`).
- Testes: `tests/ui/quick/tst_settings.qml`, `tst_preferences.qml` (só tira os dois casos Aurora, que vão para `tst_settings`) e `tst_aurora_pages.qml`

**Interfaces:**
- Consome: `AuroraStepper` (com o validador da tarefa 1), `AuroraSegmented`, `AuroraSelect`, `AuroraFeedback`, `RoomText.outputOffsetText`.
- Produz: os ids da Reprodução; `PreferencesAuroraContent.popupOpen` ligado a `audio-output-device.popup.visible`; um só formatador de sincronia com sinal (`RoomText.outputOffsetText`) para a sala, as Configurações e o campo legado.

- [ ] **Passo 1: testes que falham.** Em `tst_settings.qml`:
  - `test_roomOutputOffsetIsAdjustedByKeyboardWithinItsLimits` (movido de `tst_preferences.qml:220-246`, com a mesma força): `room-output-offset` é um `AuroraStepper` com nome “Ajuste de sincronia na sala” e a descrição da dica; `displayText` “+490 ms”; ↑ dá 500 e para em 500 (“+500 ms”); ↓ dá 490; com 0, “0 ms”; com −10, “−10 ms” (sinal tipográfico). Novo: digitar “−30 ms” e Enter grava −30;
  - `test_audioOutputChoiceUsesConfirmedIdentityAcrossTopologyChanges` (movido de `:248-305`, com a mesma força): `audio-output-device` é um `AuroraSelect`; o ciclo de foco da página (com um auxiliar novo do arquivo, `verifyPageCycle`, que trata um passo como uma parada só pelo `fieldFocused`) é `preferences-general`, `preferences-playback`, `preferences-appearance`, `skip-backward-seconds`, `skip-forward-seconds`, `queue-end-behavior`, `audio-output-device`, `room-output-offset` e sai da página; Shift+Tab volta pelo mesmo caminho até a primeira aba e sai pela borda de cima; o resto (identidade confirmada, “Saída indisponível”, recusa) igual. O `verifyChoiceContrast` do arquivo passa a olhar o `popup` do `AuroraSelect`;
  - `test_secondsSteppersCommitWithinTheirLimits`: `skip-backward-seconds` e `skip-forward-seconds` são `AuroraStepper` de 1 a 300 com os valores do presenter; ↑ e ↓ gravam ±1; digitar “20” e Enter grava 20; “301” e Enter grava 300; “0” grava 1; perder o foco sem Enter também grava; nenhuma tecla intermediária grava (o presenter só muda no `valueModified`);
  - `test_queueEndIsASegmentedChoice`: `queue-end-behavior` com “Parar e manter seleção” e “Parar e limpar seleção”; → e Espaço gravam `StopClearSelection`;
  - `test_audioOutputListHoldsEscape`: com a lista de `audio-output-device` aberta (espere `opened`), `preferences-panel.blockingUiOpen` é verdadeiro e `shell.inlinePageClosingAllowed` é falso; Esc fecha só a lista e o foco fica no seletor; outro Esc fecha a página;
  - `test_noAudioOutputSaysSo`: sem saídas, o retorno diz “Nenhuma saída de áudio encontrada.”.

  Em `tst_preferences.qml`, tire os dois casos movidos (e `localShellComponent`/`localPresenter` se ficarem sem uso); os casos de fixture e os auxiliares não mudam.

  Em `tst_aurora_pages.qml`, com a mesma força:
  - `test_inlinePageDoesNotTrapTabAndEditorsOwnTheirKeys`: o editor é o `stepper-input` de `skip-backward-seconds` (`instanceof TextInput`); Espaço nele não pausa; o Tab sai da página;
  - `test_pageResizeKeepsTheSameFocusedActionVisible` (linha `preferences`): a ação focada continua sendo `skip-forward-seconds` (`fieldFocused` antes e depois do redimensionamento, no lugar de `shell.activeFocusItem === action`), e fica dentro do `page-viewport`.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. `RoomOutputOffsetField` passa a instanciar `RoomText` e a mostrar `outputOffsetText(n)`: o legado mostra o mesmo “+490 ms” de hoje.
- [ ] **Passo 4: ver passar** `tst_settings`, `tst_aurora_pages`, `tst_listening_room` (o passo e o formatador da sala), `tst_aurora_choices`, a linha “Congelados” (em especial `tst_preferences`, `tst_high_contrast`, `tst_keyboard_exit`, `tst_keyboard_shortcuts`), a linha “Casca” e o contrato.
- [ ] **Passo 5: commit** `feat: dá à Reprodução das Configurações passos, segmentado, seleção e um só formato de sincronia`

### Task 5: Configurações — Aparência e Downloads

**Arquivos:**
- Modificar:
  - `src/ui/qml/PreferencesAuroraContent.qml` (seções Aparência e Downloads);
  - `src/ui/qml/PreferencesLegacyContent.qml` (lê `legacyHighContrastActive`);
  - `src/ui/qml/PreferencesText.qml` (`highContrastActive` e `legacyHighContrastActive`);
  - `docs/user-guide.md` (Aparência e a pasta de downloads).
- Testes: `tests/ui/quick/tst_settings.qml`

**Interfaces:**
- Consome: `AuroraSegmented`, `AuroraNotice`, `AuroraButton`, os seletores nativos da página.
- Produz: os ids de Aparência e Downloads; `focusDownloadDirectoryButton()` do Aurora.

- [ ] **Passo 1: testes que falham.** Em `tst_settings.qml`:
  - `test_themeAndMotionSaveOnlyWhenChosen`: `theme-mode` (três opções do contrato) e `motion-mode` (duas) são `AuroraSegmented`; mover o foco entre eles não grava; → e Espaço em `theme-mode` gravam `DarkTheme` e o contrato troca de tema; o mesmo em `motion-mode` grava `ReducedMotion`;
  - `test_highContrastNoteUsesTheNewText`: com `driver.setHighContrast(true, false)`, `preferences-high-contrast-note` aparece com “O alto contraste do Windows está ligado. O tema escolhido volta quando você desligá-lo.” como nome acessível; sem alto contraste, some;
  - `test_downloadFolderPickerReturnsFocus` (o molde Aurora de `tst_preferences.qml:157-218`, com o mesmo `downloadsComponent`): sem `downloads`, a aba some; com, aparece com `download`; `preferences-download-directory` mostra o caminho em texto puro e o nome acessível inteiro; `preferences-change-download-directory` é Tonal com `folder-open` e “Alterar pasta…”, desabilita com `downloadDirectoryPending`; cancelar o seletor não grava e devolve o foco ao botão; aceitar grava a pasta pedida, o status aparece em `preferences-download-directory-feedback` e o foco volta ao botão; trocar `downloads` com o seletor aberto fecha o seletor e um `accepted()` atrasado não grava; com o seletor aberto, `blockingUiOpen` é verdadeiro.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”.
- [ ] **Passo 4: ver passar** `tst_settings`, `tst_downloads` (a pasta vem do mesmo `downloads`), a linha “Congelados” (em especial `tst_high_contrast` e `tst_preferences`, que fixam o texto legado) e o contrato.
- [ ] **Passo 5: commit** `feat: dá à Aparência e aos Downloads das Configurações segmentados e o caminho da pasta`

### Task 6: Perfil nas Configurações e avatares redondos

**Arquivos:**
- Modificar:
  - `src/ui/qml/PreferencesAuroraContent.qml` (seção Perfil);
  - `src/ui/qml/PreferencesPanel.qml` (anúncio de “Apelido salvo.”; `nicknameText` pela fachada);
  - `src/ui/qml/AvatarPicker.qml` (avatares redondos com `AuroraAvatar`, anel da escolha, anel de foco, `ringBackground`);
  - `src/ui/qml/ProfileText.qml` (`nicknameInvalid`, `unavailable`);
  - `docs/user-guide.md` (“Perfil”: “Apelido salvo.” na tela, a grade redonda).
- Testes: `tests/ui/quick/tst_profile.qml` e `tst_color_contrast.qml`

**Interfaces:**
- Consome: `AuroraAvatar` (`selected`, `backgroundColor`), `AuroraTextField` (`errorText`), `AuroraButton`, `AuroraFeedback`, `AuroraNotice`, `AuroraFocusRing`, o ícone `image`.
- Produz: os ids do Perfil; `AvatarPicker.ringBackground: color`; `focusCustomAvatarButton()` do Aurora.

- [ ] **Passo 1: testes que falham.** Em `tst_profile.qml`, `invalidNickname` (`:12`) passa a “Use de 1 a 32 caracteres, sem espaços repetidos nem caracteres especiais.”, e os testes de hoje passam com a mesma força. Testes novos:
  - `test_settingsProfileShowsTheAvatarAndNameOnTop`: `preferences-profile-avatar` é um `AuroraAvatar` redondo de 64 px com a fonte do perfil; `preferences-profile-name` mostra “Bia” em `headingFontFamily`;
  - `test_savingTheNicknameShowsAndAnnouncesTheResult`: depois de “Salvar apelido” (Tonal com `check`), `preferences-profile-feedback` é um `AuroraFeedback` Success visível com “Apelido salvo.”, e o driver registra um anúncio `Polite` com esse texto; editar o campo esconde o retorno; com `saveResult` falso, o erro “Não foi possível salvar o perfil. Tente novamente.” aparece em `preferences-profile-nickname-error` (embaixo do campo), não no retorno; com rascunho inválido, o erro do apelido aparece no mesmo lugar e “Salvar apelido” fica desabilitado; o foco fica no botão depois de salvar com o mouse e no campo depois de Enter;
  - `test_avatarGridUsesRoundAvatarsWithRings`: cada `preferences-avatar-option-<i>` contém um `AuroraAvatar` redondo; a escolhida tem `selected` (anel `accentColor`); a com foco mostra o `AuroraFocusRing`; nome acessível “Avatar 13” e `Accessible.checked` como hoje;
  - `test_avatarGridFitsTheMinimumWindow`: a 720×520, a grade do Perfil tem as colunas que cabem no cartão (no mínimo 4), todas as opções dentro da janela depois de rolar até elas;
  - `test_customAvatarButtonAndFeedback`: `preferences-profile-custom-avatar` é Tonal com `image` e “Usar imagem própria…”, ao lado de “Avatar”; recusar a imagem mostra `preferences-profile-custom-avatar-feedback` (Error) e devolve o foco ao botão; `preferences-profile-custom-avatar-note` aparece com `avatarIndex` −1;
  - `test_settingsShowsAnUnavailableProfileWithoutEditing` (de hoje, com a mesma força): `preferences-profile-unavailable` é um `AuroraNotice` com o texto novo de `unavailable`.

  Em `tst_color_contrast.qml`, `test_profileRingsKeepContrast`: o anel da escolha (`accentColor`) sobre `surfaceColor` e sobre `surfaceRaisedColor`, nos dois temas, com o mínimo de 3:1 para marca de estado.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. O primeiro uso ganha a grade redonda já nesta tarefa (a peça é a mesma); o resto do diálogo muda na tarefa 7.
- [ ] **Passo 4: ver passar** `tst_profile`, `tst_color_contrast` (função a função se o arquivo abortar, ver tarefa 10), `tst_settings`, `tst_aurora_badges` (o `AuroraAvatar`), `tst_listening_room` (avatares da sala), a linha “Congelados” e o contrato.
- [ ] **Passo 5: commit** `feat: dá ao Perfil o avatar grande, o retorno visível e a grade de avatares redondos`

### Task 7: primeiro uso no diálogo Aurora

**Arquivos:**
- Modificar:
  - `src/ui/qml/ProfileSetupDialog.qml` (vira `AuroraDialog`);
  - `src/ui/qml/ProfileText.qml` (`setupMessage`; tira `currentAvatar`);
  - `src/ui/qml/Main.qml` (`ProfileSetupDialog` sem `parent`, `x`, `y` e `width` próprios: o `AuroraDialog` centraliza no `Overlay`);
  - `docs/user-guide.md` (“Perfil”: o primeiro uso diz onde mudar depois).
- Testes: `tests/ui/quick/tst_profile.qml`

**Interfaces:**
- Consome: `AuroraDialog` (tarefa 1: `headerLeading`, `subtitle`, `titleSize`), `AuroraAvatar`, `AuroraTextField`, `SettingsRow`, `AvatarPicker`, `AuroraButton`.
- Produz: o diálogo das “Decisões”; mesma interface de hoje (`profile`, `fallbackFocusItem`, `saveFailed`, `draftValid`, `draftInvalid`, `submit()`).

- [ ] **Passo 1: testes que falham.** Em `tst_profile.qml`, os testes de hoje passam com a mesma força (`waitForSetup` espera `opened` e o foco no campo; `test_tabWalksFieldAvatarGridAndContinue` com a ordem campo → grade → Continuar → campo). Testes novos:
  - `test_setupDialogLooksLikeTheAuroraDialog`: `profile-setup-dialog` tem o véu (`dialog-scrim`), o título “Como você quer aparecer?” em `headingFontFamily` e `typeHeading`, `dialog-subtitle` com a mensagem nova (termina em “Configurações > Perfil.”), `profile-current-avatar` redondo de 72 px à esquerda do título e nenhum ×;
  - `test_continueLooksDisabledUntilTheNicknameIsValid`: `profile-continue` é Primary com `arrow`; desabilitado, tem a opacidade de desabilitado da peça (e, em alto contraste, `disabledTextColor`); com “Ana”, fica habilitado com a opacidade cheia;
  - `test_nicknameErrorSitsUnderTheField`: com “Ana  Bia”, `profile-nickname-error` mostra o texto novo de `nicknameInvalid` logo abaixo do campo (`y` maior que o do campo e menor que o da grade), e o campo tem o erro na descrição acessível;
  - `test_setupDialogFitsTheMinimumWindow`: a 720×520, o diálogo cabe na janela, rola por dentro e Tab até `profile-continue` o deixa à vista.

  `test_dialogStaysOpenOnEscape` continua como está.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. `ProfileText.currentAvatar` sai do catálogo neste commit (nenhuma QML o lê).
- [ ] **Passo 4: ver passar** `tst_profile`, `tst_aurora_dialogs`, a linha “Casca”, a linha “Congelados” e o contrato.
- [ ] **Passo 5: commit** `feat: mostra o primeiro uso no diálogo Aurora, com o erro no campo e Continuar apagado`

### Task 8: Detalhes — formatação compartilhada e um `Loader` por modo

Refatoração sem mudança de comportamento: os dois modos ainda mostram o `TrackDetailsPanel` de hoje.

**Arquivos:**
- Criar: `src/ui/qml/TrackDetailsFormat.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar: `src/ui/qml/TrackDetailsPanel.qml` (usa `TrackDetailsFormat`), `src/ui/qml/Main.qml` (dois `Loader`, a fachada `trackDetails` e `trackDetailsOpen`)
- Testes: `tests/ui/quick/tst_track_details.qml`

**Interfaces:**
- Consome: `TrackDetailsText`.
- Produz:
  - `TrackDetailsFormat` das “Decisões” (`required property TrackDetailsText labels`);
  - `Main.trackDetails: var` e `Main.trackDetailsOpen: bool`; `legacyDetailsLoader` e `auroraDetailsLoader`, os dois com `TrackDetailsPanel` nesta tarefa (o Aurora troca de componente na tarefa 9).

- [ ] **Passo 1: caracterizar.** Rode `tst_track_details`, `tst_details_scroll_contrast`, `tst_accessibility_state_focus`, `tst_error_microcopy`, `tst_metadata_layout`, `tst_file_location`, `tst_aurora_composition`, `tst_aurora_navigation`, `tst_lyrics` e a linha “Congelados”, e guarde as contagens. Novo `test_onlyOneDetailsSurfaceExists` em `tst_track_details.qml`: no Aurora e no fixture, abrir os Detalhes deixa um só `track-details-panel` na árvore e `shell.trackDetailsOpen` verdadeiro; fechar deixa falso. Falha hoje só pela falta de `trackDetailsOpen` (Red pelo motivo certo).
- [ ] **Passo 2: ver falhar** `TrackDetails::test_onlyOneDetailsSurfaceExists`.
- [ ] **Passo 3: mover** conforme “Interfaces”, sem mudar texto, id, ordem nem regra. Os onze usos de `trackDetailsPanel` em `Main.qml` passam a `trackDetails`/`trackDetailsOpen`.
- [ ] **Passo 4: ver passar** `tst_track_details` e as mesmas suítes do passo 1, com as mesmas contagens, mais a linha “Casca” e o contrato.
- [ ] **Passo 5: commit** `refactor: compartilha a formatação dos Detalhes e separa um Loader por modo`

### Task 9: Detalhes da faixa no diálogo Aurora

**Arquivos:**
- Criar: `src/ui/qml/TrackDetailsDialog.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar:
  - `src/ui/qml/Main.qml` (`auroraDetailsLoader` usa `TrackDetailsDialog`);
  - `src/ui/qml/TrackDetailsField.qml` (`labelWidth: int`, padrão 152);
  - `src/ui/qml/TrackDetailsText.qml` (as linhas da tabela);
  - `docs/user-guide.md` (“Metadados e detalhes”: a capa, os cartões, “Caminho copiado.” e “Diagnóstico copiado.” na tela).
- Testes: `tests/ui/quick/tst_track_details.qml` e `tst_details_scroll_contrast.qml`

**Interfaces:**
- Consome: `AuroraDialog` (tarefa 1), `TrackArtwork`, `TrackDetailsField`, `TrackDetailsFormat`, `AuroraTextField` (`readOnly`), `AuroraTextArea` (`readOnly`, `wraps`), `AuroraButton`, `AuroraFeedback`.
- Produz: `TrackDetailsDialog` das “Decisões”, com a interface do `TrackDetailsPanel`; os ids novos dos Detalhes.

- [ ] **Passo 1: testes que falham.** Em `tst_track_details.qml`:
  - `test_fixtureDetailsAreModalCompleteAndFocusSafe` (fixture, ramo legado): só o pino de `:119` troca para “Nenhum problema encontrado.”, com a mesma força (ver “Achados”, 2);
  - `test_localPartialDetailsUpdateCopyAndRemainActionableOnError` (Aurora), com a mesma força: o caminho é um campo só de leitura com o texto; copiar põe o caminho no clipboard e mostra `details-path-copied` (“Caminho copiado.”, Success) e o anúncio; o ciclo de foco é o de hoje; com a janela de 800 de altura, `panel.height` é `min(panel.implicitHeight, 640)`, e de volta a 520, 472; o pino de `:274` passa a “As informações deste arquivo estão danificadas.”; o resto igual;
  - `test_byteCountsBeyondJavaScriptSafeIntegerRemainExact`: o pino de `:398` passa a “(9.007.199.254.740.991 bytes)”;
  - os outros dois testes locais passam com a mesma força.

  Testes novos:
  - `test_detailsHeaderShowsCoverTitleAndArtistAlbum`: `track-details-cover` tem 96 px e a capa atual; `dialog-eyebrow` é “Detalhes da faixa”; o título é o `detailsTitle` em `headingFontFamily`/`typeHeading`; `dialog-subtitle` é “artista · álbum”, só o artista sem álbum, e vazio (oculto) sem os dois; sem título nos metadados, o título é o nome do arquivo; `track-details-close` tem o nome “Fechar detalhes”;
  - `test_trackAndAudioCardsSitSideBySide`: a 1440×900, `details-track-card` e `details-audio-card` têm o mesmo `y` e `x` diferentes; `details-file-card` e `details-diagnostics-card` ficam abaixo, com a largura das duas colunas; o rótulo de modificação é “Modificado em (UTC)”;
  - `test_copyingTheDiagnosticsShowsItsFeedback`: abrir o diagnóstico (o botão troca de `caret-right` para `caret-down` e de texto), copiar mostra `details-diagnostics-copied` (“Diagnóstico copiado.”) e esconde `details-path-copied`; fechar e reabrir não mostra retorno;
  - `test_detailsFitTheMinimumWindow`: a 720×520, os cartões estão numa coluna se o corpo tiver menos de 560 de largura (senão em duas), nada sai do diálogo nem da janela, e o item com foco fica à vista ao rolar com Tab.

  Em `tst_details_scroll_contrast.qml`, o mesmo teste, com a mesma força: `track-details-scroll` é a rolagem do diálogo; a barra é `dialog-scrollbar` e a cor de fundo do contraste é a do `background` do diálogo.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. As trocas de `TrackDetailsText` chegam também ao fixture (ver “Achados”, 2).
- [ ] **Passo 4: ver passar** `tst_track_details`, `tst_details_scroll_contrast`, `tst_accessibility_state_focus` (`details-copy-path` com foco e Esc), `tst_error_microcopy`, `tst_metadata_layout`, `tst_file_location`, `tst_lyrics`, `tst_aurora_dialogs`, a linha “Casca”, a linha “Congelados” e o contrato.
- [ ] **Passo 5: commit** `feat: mostra os Detalhes da faixa no diálogo Aurora, com capa, cartões e retornos visíveis`

### Task 10: capturas, documentação e validação da fatia

**Arquivos:**
- Modificar: `tests/ui/quick/tst_settings.qml`, `tst_profile.qml` e `tst_track_details.qml` (capturas), `docs/ui-tests.md`
- Capturas em `out/product/ui-redesign-captures/configuracoes` (não versionadas)

- [ ] **Passo 1: capturas.** Acrescente `test_settingsCaptures` (em `tst_settings`), `test_profileCaptures` (em `tst_profile`) e `test_detailsCaptures` (em `tst_track_details`), a 1440×900 e 720×520, nos temas claro e escuro, com `RC_MUSIC_UI_ARTIFACT_DIR` e o `driver.artifactPath`, no molde de `tst_playlists::test_playlistsCaptures` (com `testProductUiContract`), sem espera fixa (`tryVerify` em `opened` e `waitForPolish`). As cenas são:
  - `geral`: Configurações, Geral, sem bandeja (o motivo à vista);
  - `reproducao`: Reprodução com duas saídas e a sincronia em +20 ms;
  - `perfil`: Perfil depois de “Salvar apelido” (o retorno à vista), com o avatar 3 escolhido e o foco na grade;
  - `primeiro-uso`: o primeiro uso com o erro do apelido;
  - `detalhes`: os Detalhes com caminho copiado e o diagnóstico aberto.

  Os nomes ficam `aurora-configuracoes-<cena>-<1440|720>-<light|dark>.png`. Abra as 20 imagens e confira:
  - que batem com `config.mjs`, salvo o que as “Decisões” e os “Achados” tiram;
  - que nenhum texto fica cortado sem elipse nem sobreposto, e nada sai da janela a 720×520;
  - que o sucesso, o erro, o anel da escolha e o estado desabilitado de “Continuar” aparecem na cor certa nos dois temas.
- [ ] **Passo 2: `docs/ui-tests.md`.** Acrescente a seção “Configurações, perfil e detalhes (fatia 11)”, no formato de “Ouvir junto (fatia 10)”, com:
  - os dois ramos (fixture e Aurora) das Configurações e dos Detalhes, os `Loader` exclusivos e a fachada `trackDetails`;
  - os ids mantidos, novos e os que saíram do Aurora (tabela “Ids”);
  - os arquivos novos (`PreferencesLegacyContent`, `PreferencesAuroraContent`, `PreferencesTabButton`, `SettingsRow`, `TrackDetailsFormat`, `TrackDetailsDialog`, `tst_settings.qml`) e os ícones `sliders`, `download`, `user` e `image`;
  - as chaves `legacy*` e por que existem;
  - a ordem de Tab de cada tela e a regra de 720×520;
  - que nenhum teste da fatia toca som;
  - a pasta das capturas.

  Na seção “Peças Aurora”, acrescente o validador do passo em `tst_aurora_choices` e o cabeçalho, os ids, a altura máxima e a barra do diálogo em `tst_aurora_dialogs`.
- [ ] **Passo 3: validação da fatia:**
  - cada arquivo de `tests/ui/quick` num processo próprio, com `QT_FATAL_WARNINGS=1` (0 failed em cada). Rode também o `rc_music.ui.quick` de processo único uma vez;
  - registre, sem filtrar nem esconder: `tst_color_contrast` como arquivo inteiro e o `rc_music.ui.quick` de processo único podem abortar no aviso `AuroraInteraction: Cannot find member data`, que já existe no `main`. Se abortar, rode o arquivo função a função e relate as duas coisas;
  - `rc_music.ui.contract` e `rc_music.ui.build-boundary`;
  - os smokes `rc_music.process.combined-startup`, `error-recovery` e `tray-lifecycle`, depois de recompilar `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests`: a casca de produção carrega os arquivos novos sem aviso;
  - `all_qmllint`, onde só vale o aviso antigo de `NavigationButton.qml:2`.

  Relate à parte o que passou, o que falhou e o que ficou pendente. Registre como riscos residuais:
  - a saída de áudio e a sincronia não foram conferidas com som real; os testes usam o driver;
  - o leitor de tela real não foi usado: o retorno de “Apelido salvo.” e dos Detalhes é anunciado pela chamada de hoje, mas o `AuroraFeedback` em si não é; as abas como `PageTab` ficam para a passada de acessibilidade;
  - os seletores nativos de pasta e de imagem só foram exercitados pelos testes (`accept`/`reject`), não pela janela do Windows.
- [ ] **Passo 4: commit** `test: grava as capturas das Configurações, do Perfil e dos Detalhes e documenta a fatia 11`

---

## Pendências de planos anteriores

Incluídas, porque são desta área ou de algo que uma tarefa dela já toca:
- **Plano 10, `RoomOutputOffsetField` das Preferências para o `AuroraStepper`:** a tarefa 4 troca no Aurora; o campo legado fica com o fixture.
- **Plano 10, `outputOffsetText` duplica `signedText`:** a tarefa 4 tira `RoomOutputOffsetField.signedText` e o `valueFormat`; o formatador único é `RoomText.outputOffsetText`, que a sala, as Configurações e o campo legado usam. `PreferencesText.roomOutputOffsetValue` sai.
- **Plano 10, o validador do passo editável aceita só uma palavra depois do número:** a tarefa 1 aceita o texto do próprio `formatValue`, com várias palavras antes e depois.
- **Plano 1, `AuroraDialog` com `Qt.OtherFocusReason`:** já está em `AuroraDialog.qml:50`; nada a fazer.
- **Plano 6, commits:** mudança de `src/` fica fora dos commits `test:`; a chave morta `currentAvatar` sai num `feat:` (tarefa 7).
- **Plano 6, aborto `AuroraInteraction`:** registrado na validação da tarefa 10, sem filtro.
- **Plano 8, recompilar os executáveis antes dos smokes:** “Comandos” e tarefa 10.
- **Plano 10, lição dos congelados:** a linha “Congelados” está no passo 4 de toda tarefa.

Deixadas para os donos:
- **Fatia 13 (avisos e textos):**
  - os textos dos avisos de dados salvos (`PreferencesText.qml:39-:71`) e de `ErrorText.qml:16`, `:19` (“Preferências > Reprodução” → “Configurações > Reprodução”);
  - os dois sinais de menos na mesma página (`-120 ms` com hífen nas pessoas da sala, `−10 ms` no ajuste): `RoomText.signedMs` única. Esta fatia só junta o formatador do ajuste;
  - “0 pessoa com este cargo” e “0 faixa”.
- **Fatia 14 (bordas, código morto):**
  - o ramo `embedded` do `verifyFocusCycle` de `tst_preferences`, que fica sem uso (o auxiliar é congelado);
  - a seção Perfil do `PreferencesLegacyContent`, inalcançável no fixture (sem `profile`);
  - `FieldLabel`/`DialogFieldLabel` em três cópias (esta fatia usa `SettingsRow` e não cria uma quarta);
  - `AuroraSegmented.backtabItem` sem teste de peça, o limiar de quebra com o peso da opção escolhida;
  - `ListenerAvatar` (quadrado) ainda na `QueuePanel`.
- **Passada de acessibilidade:** `AuroraFeedback` não anunciado (os retornos desta fatia são anunciados pela chamada da página); `Accessible.expanded` do botão do diagnóstico (o Qt 6.11 não tem); o `PageTab` das abas no leitor real.
- **`AuroraButton.iconOnly` sem teste (plano 8):** esta fatia não o usa.

## Achados do rascunho

1. **[Decisão do mantenedor] Textos que um teste congelado fixa no fixture.** O anexo troca `PreferencesText.qml:5`, `:15`, `:16`, `:18`, `:19`, `:37` e `:38`, mas os casos de fixture de `tst_preferences` (`:355`, `:358`, `:361`, `:365-366`, `:396`, `:418`, `:420`, `:453`) e `tst_high_contrast.qml:180` fixam o texto de hoje no ramo legado. Do mesmo jeito, a linha `ShellUiContract.cpp:194` (“Preferências” → “Configurações”, só no fixture) é fixada por `tst_preferences.qml:318` e por `fixture.v1.json:40`, `FixtureRepositoryTests.cpp:333` e `ShellUiContractTests.cpp:313`. Proposta: o Aurora usa o anexo; o legado lê chaves `legacy*` com o texto de hoje (sete chaves, tabela “Textos”); `ShellUiContract.cpp:194` não muda. A alternativa (editar os congelados) está fora do que o plano pode fazer.
2. **[Decisão do mantenedor] Trocas sem pino congelado chegam ao fixture.** As trocas de `PreferencesText` `:6`, `:7`, `:10`, `:17`, `:30`, de `TrackDetailsText` e de `ProfileText` ficam nas chaves compartilhadas, e o fixture passa a mostrar o texto novo (o desenho do fixture não muda). Só `tst_track_details.qml:119`, num caso de fixture não congelado, troca o pino com a mesma força. Proposta: assim, para não duplicar mais chaves. A alternativa é uma chave `legacy*` para cada troca (mais doze), com o fixture idêntico ao de hoje.
3. **[Decisão do mantenedor] Textos fora do anexo e unidade dos segundos.** O mockup dá o rótulo “Aplicativos padrão” à linha do botão (`defaultApps`, novo) e mostra “5 s” nos passos dos segundos. Proposta: usar “Aplicativos padrão” e deixar os segundos sem unidade (o rótulo já diz “Segundos para…”; uma unidade pediria uma chave nova, `%1 s`, e o leitor de tela diria “5 s”). O mantenedor confirma ou pede a unidade.
4. **[Decisão do mantenedor] Onde fica a nota de memória.** Hoje `preferences-memory-note` aparece embaixo de todas as seções; o texto novo fala de restaurar a sessão e de iniciar minimizado, que são da Geral, e o mockup não a mostra. Proposta: só no fim da Geral. Alternativa: no pé do cartão, em todas as seções, como hoje.
5. **Configurações têm ramo de fixture com testes congelados.** Proposta: o `Loader` exclusivo dos planos 8 e 9 (tarefa 2, refatoração com os congelados verdes antes e depois) e os casos Aurora num arquivo novo (`tst_settings.qml`), para não editar o auxiliar congelado `verifyFocusCycle`.
6. **[Decisão do mantenedor] Os segundos deixam de gravar a cada tecla.** Hoje `PreferenceSecondsField` grava a cada edição válida e mostra “Use um número inteiro entre 1 e 300.” para o resto, sem gravar. O `AuroraStepper` grava no `valueModified` (Enter, perder o foco, ↑, ↓, − e +) e prende o valor entre 1 e 300 (“301” vira 300). Proposta: o comportamento do passo, sem mensagem de erro (não há como sair do intervalo); o legado fica como hoje. Alternativa: manter a validação ao vivo com a mensagem embaixo do passo, o que pede um modo novo na peça.
7. **Retornos visíveis e anunciados.** O `AuroraFeedback` é `StaticText` e não anuncia. Proposta: o retorno visível é a peça, e o anúncio continua a ser a chamada de hoje (`Accessible.announce`, `Polite`), uma vez por ação, como já fazem os Detalhes e como “Informações copiadas.” deveria fazer. Os erros do apelido vão para baixo do campo (`errorText`), e o retorno embaixo do botão fica só para o sucesso.
8. **Título dos Detalhes sem metadados.** O mockup supõe título, artista e álbum. Proposta: título → nome do arquivo → “Detalhes da faixa”; o subtítulo junta só o que existir; com nada, ele some.
9. **Abas como paradas de Tab.** O spec manda setas na chave segmentada, na grade de avatares e nas listas, e não fala das abas. Proposta: cada aba continua uma parada (como hoje e como o teste de identidade da saída de áudio espera), e ↑/↓ também movem entre elas. Uma só parada com setas mudaria a ordem fixada em `tst_settings` e o hábito de hoje.
10. **[Decisão do mantenedor] O foco ao abrir pelo chip do perfil.** Hoje `focusFirst()` foca sempre a aba Geral, mesmo quando o chip abre o Perfil. Proposta: no Aurora, focar a aba da seção aberta (Perfil pelo chip, Geral numa abertura comum); o fixture não muda. `tst_local_source_drop`, `tst_audio_file_selection` e `tst_accessibility_state_focus` esperam `preferences-general` numa abertura comum e continuam verdes.
11. **Os Detalhes do fixture são o mesmo `TrackDetailsPanel`.** O fixture abre os Detalhes (`test_fixtureDetailsAreModalCompleteAndFocusSafe`) e fixa a largura de 672 e o papel `Dialog`. Proposta: dois `Loader` exclusivos e uma fachada (tarefas 8 e 9), no molde da confirmação de limpar da `QueuePanel`, e a formatação num `TrackDetailsFormat` compartilhado, para não duplicar a lógica.
12. **O `AuroraDialog` não tinha onde pôr a capa nem o nome “Fechar detalhes”.** Proposta: a tarefa 1 dá à peça `headerLeading`, `eyebrow`, `subtitle`, `titleSize`, `closeText`, `closeControlId`, `scrollObjectName` e `maximumHeight`, com padrões que não mudam os diálogos de hoje, e troca a barra de rolagem pela `AccessibleScrollBar` (o teste de contraste dos Detalhes pede o polegar com 3:1 e a cor de alto contraste).
13. **A grade de 20 avatares não cabe em 720×520.** Com 10 colunas, ela tem 540 px; o cartão do Perfil tem cerca de 380. Proposta: as colunas acompanham a largura (no mínimo 4), nas Configurações e no primeiro uso.
14. **“Abrir Aplicativos padrão do Windows” é longo.** O texto novo tem cerca de 280 px. Proposta: a linha empilha abaixo de 480 px de largura, e o botão fica inteiro, sem elipse.
15. **A sincronia da sala tem dois rótulos.** As Configurações dizem “Ajuste de sincronia na sala” e a sala, “Ajuste de sincronia”, com a mesma dica. Proposta: manter os dois (cada um no seu contexto) e só juntar o formatador do valor.
16. **Nenhum teste toca som.** A saída de áudio é a do driver (`setLocalAudioOutputs`), que não abre dispositivo, e a sincronia só grava a preferência. Uma conferência manual com som fica fora desta fatia e pediria aviso e permissão antes.
