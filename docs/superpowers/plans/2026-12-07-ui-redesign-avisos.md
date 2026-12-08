# Redesenho Aurora, fatia 13: avisos e bandeja — plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para executar este plano tarefa por tarefa. Os passos usam caixas (`- [ ]`) para acompanhamento.

**Objetivo:** levar ao desenho Aurora os avisos da janela e o menu da bandeja:
- os avisos de configurações e de sessão viram uma faixa no topo da página;
- a confirmação de substituir passa a usar perigo preenchido;
- a importação de arquivos vira um cartão flutuante com barra;
- a bandeja indisponível e o “continuar na bandeja” viram diálogos padrão;
- a sobreposição de soltar ganha raio de 16 px;
- o menu nativo da bandeja é reorganizado;
- os textos do anexo e as pendências dos planos anteriores destinadas a esta fatia são aplicados.

**Arquitetura:**
- **Faixa e cartão:** são um componente só nos dois modos e mudam no lugar. A faixa usa `AuroraNotice`. O cartão usa uma peça nova, `AuroraFloatingNotice`.
- **Avisos da janela:** passam a ter um `Loader` por modo, no molde dos detalhes da faixa (`Main.qml:1097-1130`).
  - O fixture continua com o `WindowNotice` de hoje, que os congelados fixam.
  - O modo Aurora ganha `WindowNoticeDialog`, sobre o `AuroraDialog`.
- **Bandeja:** o menu continua nativo (`QtShellPlatform`). Mudam só a ordem, os separadores e o título, que deixa de ser clicável.

**Stack:** C++20, Qt 6.11.2 Quick (estilo Basic), CMake/CTest, Qt Quick Test, Catch2/Qt Test.

**Spec:** [`docs/superpowers/specs/2026-11-22-ui-redesign-design.md`](../specs/2026-11-22-ui-redesign-design.md):
- peças 8 (caixinha de marcar), 12 (diálogo) e 14 (aviso);
- “Avisos” e “Bandeja”, nas linhas 372-378.

Os textos estão no [anexo](../specs/2026-11-22-ui-redesign-copy.md):
- `PreferencesText.qml (41)`, linhas 39-71;
- `SourceImportText.qml (4)`;
- `LifecycleText.hpp (3)`;
- `ApplicationText.hpp (8)`;
- a seção 4.7.

**Mockups:**
- `dialogos-e-avisos.html`: “Avisos, claro” e “Fechar para a bandeja, escuro”;
- `estreita-contraste-bandeja.html`: “Menu da bandeja”.

A fonte deles está em `out/product/ui-redesign-mockups-20261122/gerador/` (no checkout principal, só para leitura). O cartão do mockup tem:
- 380 px de largura, raio 14, sombra, a 32 px da borda direita e logo acima da linha do verso;
- uma linha com `folder-open` 20 px, o estado em negrito e “Cancelar” discreto;
- a barra de 4 px;
- as contagens em 12 px.

O formato e as convenções vêm dos planos [11](2026-11-29-ui-redesign-configuracoes.md) e [12](2026-11-29-ui-redesign-letras.md).

## Restrições globais

As mesmas do [plano 12](2026-11-29-ui-redesign-letras.md) (“Restrições globais”), com estes ajustes:

- **Fixture congelado.**
  - **Passam sem edição** em todas as tarefas:
    - `tst_empty_shell`, `tst_high_contrast`, `tst_lifecycle`, `tst_lifecycle_transitions`;
    - `tst_keyboard_shortcuts`, `tst_keyboard_exit`, `tst_keyboard_full_journey`;
    - `tst_aurora_shell`, `tst_lyrics_reader`;
    - os casos com `testPlayerPresenter` de `tst_preferences`;
    - `tst_accessibility_*`.
  - **O que eles fixam desta fatia:**
    - `tst_lifecycle*` e `tst_keyboard_exit` fixam o `WindowNotice` do fixture: `window-notice` é `Popup`, o `contentItem` tem `Accessible.role` `Dialog`, o fundo é `#010102` em alto contraste e o foco inicial fica em `window-notice-confirm`. Também fixam os textos “O player continuará na bandeja. Use Sair para encerrar.” e “Não há bandeja disponível neste ambiente. Ao fechar, a janela é minimizada normalmente.”;
    - `tst_accessibility_visual_motion` (modo Aurora) fixa `source-import-busy-indicator` (`visible`; `running` com movimento normal e falso com movimento reduzido) e `source-import-progress` com texto;
    - `tst_accessibility_state_focus` fixa o foco em `source-import-cancel`;
    - `tst_accessibility_announcements` fixa `source-import-status.accessibilityAnnouncement` e o texto de `selectingFiles` (ver “Achados”, 1).

  Se um congelado precisar mudar, pare.
- **Fixture idêntico em textos, ids e ordem de Tab.** O `WindowNotice` do fixture continua lendo os textos de hoje por chaves `legacy*` de `LifecycleText`. O cartão de importação e a faixa de avisos não aparecem nos congelados do fixture e mudam no lugar.
- **C++ permitido nesta fatia** só para:
  - textos (tarefa 2 e tarefa 7);
  - o menu da bandeja (tarefa 3).

  Nada de sinal, propriedade ou regra nova no `PlayerPresenter`. As regras de quando cada aviso aparece não mudam.
- **Texto visível** só em `*Text.qml` com `qsTr`, ou no C++ com `tr()`. As regras do scanner, `fillTwo` e “nada de ternário com literais” são as do plano 12.
- **Traduções:** `src/ui/translations/music-player_pt_BR.ts` não muda. Nunca rode o alvo `m0_qt_shell_ui_lupdate` nem `develop.ps1 format -Apply`.
  - Os plurais da seção 3.2 do anexo já são `%n` com formas no `.ts`.
  - O zero se resolve no catálogo, sem `numerus` novo (tarefa 7).
- **Peças compartilhadas:** o passo de “ver passar” de toda tarefa que mexe em `AuroraNotice`, `AuroraDialog`, `AuroraCheckBox` ou na peça nova roda também a linha “Congelados” e as suítes dos consumidores, listadas na tarefa. Toda tarefa que mexe em `Main.qml` roda a linha “Casca”.
- **Testes Quick:**
  - `QT_FATAL_WARNINGS=1`;
  - sem esperas de tempo novas; antes de clicar num diálogo ou popup, espere `opened`;
  - nenhum teste desta fatia toca som nem usa rede;
  - para rodar uma função, use o prefixo do `TestCase` (confira o nome real no arquivo).
- **Testes que mudam junto** (nenhum perde força; onde a peça muda, o teste passa a usar a API dela e verifica o mesmo):
  - `tst_preference_persistence_notice.qml` (reescrito na tarefa 4);
  - `tst_local_source_drop.qml`, `tst_audio_file_selection.qml` e `tst_aurora_navigation.qml:435-437` (tarefa 5);
  - `tst_track_details.qml:716-717` (tarefa 6);
  - `tests/qt/QtShellPlatformTests.cpp`, `tests/ui/qtest/ShellPlatformBindingTests.cpp` e `tests/process/support/ShellLifecycleSmoke.hpp` (tarefa 3);
  - `ShellUiContractTests.cpp:887-900` (tarefa 2).
- **Arquivos QML novos** entram em `cmake/RcMusicUi.cmake`, junto das peças Aurora:
  - `AuroraFloatingNotice.qml`;
  - `WindowNoticeDialog.qml`, depois de `WindowNotice.qml`.

  Arquivos de teste Quick novos entram pela regra de hoje da pasta (`tests/ui/CMakeLists.txt`).
- **Ícones:** todos já existem (`folder-open`, `warning`, `warning-circle`, `info`, `check-circle`, `close`). Nenhum novo.
- **Peças antigas:**
  - `AccessibleTransportButton`, `AccessibleActionButton`, `QueueActionButton`, `PreferenceToggle` e o `BusyIndicator` saem dos componentes que esta fatia muda, salvo o `WindowNotice` do fixture;
  - os arquivos que outros ainda usam ficam no disco (fatia 14).

### Comandos

Os comandos são os do [plano 12](2026-11-29-ui-redesign-letras.md) (“Comandos”): ambiente, `PATH`, `$b='out/product/tests'`, “Um arquivo Quick”, “Uma função Quick”, “Congelados”, “Contrato de UI” e “Smokes de processo”. Mudam estas linhas:

| Para | Comando | Passou quando |
|---|---|---|
| Listar | `ctest --test-dir $b -N -R '^rc_music\.(ui\.(quick\|contract\|build-boundary)\|shell\.platform\|process\.tray-lifecycle)'` lista os alvos usados; confira os nomes reais dos testes de `QtShellPlatformTests` e de `ShellPlatformBindingTests` | o que faltar fica registrado como **não executado**, com o motivo |
| Compilar | `cmake --build $b --target rc_music_ui_quick_tests rc_music_ui_contract_tests` mais os alvos de `QtShellPlatformTests`, `ShellPlatformBindingTests`, `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests` | sem erro |
| C++ da bandeja | `ctest --test-dir $b -R '<nomes de QtShellPlatformTests e ShellPlatformBindingTests>' --output-on-failure --no-tests=error` | `100% tests passed` |
| C++ dos downloads | `ctest --test-dir $b -R '<nomes de DownloadJobsModelTests, PlayerDownloadImportTests e PlayerDownloadsCompositionTests>' --output-on-failure --no-tests=error` | `100% tests passed` |
| Casca | “Um arquivo Quick” para `tst_aurora_navigation`, `tst_aurora_composition` e `tst_track_details` | 0 failed em cada |

- Antes de qualquer smoke, recompile `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests`.
- No máximo 2 processos de teste ou build ao mesmo tempo.
- O aborto `AuroraInteraction: Cannot find member data` / `'ink' is not a function` já existe no `main`. Nunca corrija nem esconda. Rode o arquivo de novo uma vez e registre. Se abortar de novo, rode função a função e relate as duas coisas.
- A validação completa roda uma vez, na tarefa 8.

## Foco da revisão

1. **O aviso da janela muda de modo e some.** O `Loader` troca o `WindowNotice` pelo diálogo Aurora, e algum dos 9 lugares de `Main.qml` que leem `windowNotice.visible` passa a ler um item nulo. O efeito: um `TypeError` na partida, atalhos ativos com o aviso aberto, ou o soltar habilitado por baixo dele.
   - **Esperado:** `window.windowNoticeVisible` (bool) substitui cada leitura e nunca lê nulo. Com o diálogo Aurora aberto, Espaço não pausa, o soltar fica desligado e `interactionAllowed` da faixa é falso.
   - **Testes:** tarefa 6, `test_auroraNoticeBlocksShortcutsDropAndBand`. Também a linha “Congelados” (fixture) sem edição.
2. **O consentimento de substituir vaza para outro aviso.** A confirmação está aberta (ou o clique já foi dado), e o aviso, o escopo ou a revisão mudam antes do “Substituir”.
   - **Esperado:** a confirmação se revoga e `replacementConfirmed` não é emitido. A revisão emitida é sempre a do aviso que abriu a confirmação.
   - **Testes:** tarefa 4, `test_changedWarningIdentityRequiresNewConsent` e `test_confirmationConsumesConsentBeforeReentrantActivation`, de hoje e com a mesma força sobre o `AuroraConfirmDialog`.
3. **O cartão de importação rouba o foco ou empurra a página.** O usuário sai do cartão durante a busca e, quando ela termina, o foco volta ao “Fechar”. Ou o cartão, a faixa e a linha do verso se sobrepõem a 720×520.
   - **Esperado:**
     - o cartão só leva o foco à ação final se ele já estava no cartão;
     - a altura de `state-layer` não muda com o cartão;
     - o cartão fica inteiro na janela, acima da linha do verso (ou do player, sem ela), sem cobrir o player.
   - **Testes:** tarefa 5:
     - `test_terminalDoesNotStealFocusAfterCancelLosesItToPreferences` e `test_programmaticDismissDoesNotRestoreFocusAfterUserLeavesAction` (de hoje);
     - `test_cardFloatsAboveTheVerseLineWithoutPushingThePage` (novo, a 720×520 e a 1440×900).
4. **O título da bandeja ainda age.** Com o título desabilitado, um `trigger()` programático, a ativação por teclado no menu ou o smoke ainda restauram a janela pelo título. Ou um separador fica habilitado e quebra a verificação de “tudo desabilitado ao sair”.
   - **Esperado:**
     - o título fica sempre desabilitado e não está ligado a `restoreRequested`;
     - os separadores não contam como ações;
     - Mostrar/Ocultar continua restaurando.
   - **Testes:** tarefa 3, `titleIsNeverActionable` e `pendingExitDisablesEveryActionButSeparators`, e o smoke `tray-lifecycle` restaurando por `tray-show-hide`.
5. **O diálogo da bandeja devolve o foco ao lugar errado.** Ao fechar por Esc, “Cancelar” ou “Continuar”, ou quando o presenter cancela o aviso sozinho, o foco vai para o conteúdo da janela ou fica no diálogo fechado.
   - **Esperado:**
     - o foco volta a quem o tinha antes do aviso, se ele ainda puder recebê-lo, senão ao botão de Configurações da lateral;
     - durante a saída (`presenter.exiting`), o foco não é movido;
     - Esc cancela o aviso no presenter.
   - **Testes:** tarefa 6, `test_auroraNoticeReturnsFocusOnEveryWayOut`.

## Decisões deste plano

- **Escopo:** a fatia 13 do spec, os textos da área no anexo e as pendências destinadas a esta fatia (tarefa 7). Ficam fora:
  - o `WindowNotice` do fixture e os textos que os congelados fixam;
  - `selectingFiles` (ver “Achados”, 1);
  - `ShellUiContract.cpp:194` (`preferencesTitle`, só do fixture);
  - os avisos dentro das páginas, que já são `AuroraNotice` desde as fatias 9 a 12;
  - `docs/m0/README.md`, que é histórico do M0 e continua descrevendo o menu de então.
- **`AuroraFloatingNotice` (peça nova, tarefa 1):**
  - **Propriedades:**
    - `required contract` e `controlId` (o `objectName` e o `Accessible.id`);
    - `iconName` (padrão `folder-open`), `title`, `text` (a linha de contagens) e `advice` (texto extra; some vazio);
    - `tone` (`AuroraNotice.Tone`: `Info`, `Warning` ou `Error`; padrão `Info`; em `Warning` e `Error`, o ícone e o traço da esquerda ganham a cor do tom);
    - `busy: bool` (mostra a barra), `running: bool` (anima a barra) e `barObjectName: string` (padrão `controlId + "-bar"`);
    - `actions`, a propriedade padrão da linha de ações à direita do título (botões `AuroraButton` Quiet ou Tonal do consumidor).
  - **Desenho:**
    - superfície `surfaceRaisedColor`, raio `radiusLarge` e `AuroraShadow` (como o `AuroraDialog`), com padding 14 × 16 e largura implícita de 380;
    - linha 1: ícone 20 px, título em `bodyFontFamily` peso 600 (elipse, uma linha) e as ações;
    - linha 2: a barra de 4 px, trilho `dividerColor` e preenchimento `accentColor`, raio 2 (com `borderColor` o trecho fica abaixo de 3:1). A barra é indeterminada: um trecho de 30% corre da esquerda para a direita em 1.200 ms, em laço, só com `running`. Parada, ela mostra o trilho com o trecho fixo no início;
    - linha 3: `text` em `typeCaption`, `textSecondaryColor`;
    - linha 4: `advice` em `typeCaption`, `textPrimaryColor`, com quebra.
  - **Alto contraste:** fundo `canvasColor`, borda de 2 px `textPrimaryColor`, sem sombra; trilho `canvasColor` com contorno de 1 px `textPrimaryColor` e trecho `accentColor` (o realce do sistema), para que o trecho se distinga do trilho.
  - **Acessibilidade:**
    - raiz `Accessible.role: StaticText`, com o nome dado pelo consumidor (padrão: título, texto e conselho, com “. ”);
    - a barra é `Accessible.role: ProgressBar` sem valor (indeterminada), com nome igual ao título;
    - a peça não anuncia nada sozinha.
  - **Posição:** é do consumidor. A peça não se ancora e não é um `Popup`, então não cerca o Tab.
- **Faixa de avisos (tarefa 4).** `PreferencePersistenceNotice.qml` continua sendo a raiz (`FocusScope`, mesmas entradas, sinais, `replacementConfirmationOpen` e anúncios). O desenho passa a ser um `AuroraNotice`:
  - `controlId`: `preference-persistence-notice`;
  - **título e texto:** os de hoje por aviso e escopo, com os textos novos;
  - **tom:**
    - recuperadas: `Info`;
    - padrão: `Warning`;
    - versão mais nova: `Warning`;
    - falha ao salvar: `Error`;
  - **ações:**
    - principal (`-primary`): “Abrir configurações”, quando o escopo não é só a sessão; senão, a ação do aviso;
    - secundária (`-secondary`): a ação do aviso, quando a principal é “Abrir configurações”.

    A ação do aviso é:
    - “Fechar aviso” em recuperadas e padrão;
    - “Tentar salvar novamente” na falha ao salvar;
    - “Substituir configurações…”, “Substituir sessão…” ou “Substituir configurações e sessão…” na versão mais nova.
  - **Lugar:** a faixa fica numa vaga, `preferenceNoticeSlot`, que é o primeiro filho de `mainLayout` (`Layout.fillWidth`), acima de `contentArea`, no topo da página e abaixo do cabeçalho. A faixa é declarada depois do cabeçalho e antes das páginas, e posta sobre a vaga, para o Tab ir do cabeçalho à faixa e dela à página (como filho literal de `mainLayout`, o Tab ia da página à faixa na Biblioteca e na Busca). A faixa empurra a página só enquanto existe. Invisível, não ocupa espaço. `Layout.bottomMargin` é de 16 px.
  - **Ordem de Tab:** a faixa vem depois do cabeçalho e antes da página: principal → secundária.
  - **Foco:** com a faixa sumindo e o foco nela, o foco vai ao `fallbackFocusItem`, como hoje.
  - **Confirmação de substituir:** `AuroraConfirmDialog` com `controlId: "preference-replacement-confirmation"` e `destructive: true`:
    - pergunta: `replace*ConfirmationTitle`;
    - consequência: `replace*ConfirmationMessage`;
    - `confirmText`: “Substituir”;
    - botões `-cancel` e `-confirm`; abre em Cancelar;
    - a revogação e o consentimento por revisão são os de hoje (`replacementIntentRevision`, `confirmReplacement()`).

    O foco volta ao botão que abriu, se ele ainda puder recebê-lo, senão ao `fallbackFocusItem`, só com `interactionAllowed`.
- **Cartão de importação (tarefa 5).** `SourceImportStatus.qml` continua sendo a raiz, com `objectName: "source-import-status"`, `accessibilityAnnouncement`, os anúncios e as regras de foco de hoje. O desenho passa a ser um `AuroraFloatingNotice`.
  - **Mapeamento:**
    - título: o estado de hoje;
    - texto: as contagens, como em `source-import-progress`;
    - conselho: `source-import-advice`;
    - tom: `Warning` em `CompletedWithIssues` e `Rejected`;
    - `busy`: `active`;
    - `running`: `active && !reducedMotion`;
    - `barObjectName`: `source-import-busy-indicator`.
  - **Ações:**
    - em `Discovering` e `Cancelling`: `source-import-cancel` (Quiet, “Cancelar”, nome acessível “Cancelar importação”; habilitado só em `Discovering`);
    - no fim: `source-import-recover` (Tonal, “Escolher outros arquivos”, só em `CompletedWithIssues` e `Rejected`) e `source-import-dismiss` (Quiet, “Fechar”, nome acessível “Fechar resumo da importação”).

    Os glifos × e ✓ saem.
  - **Posição** (em `Main.qml`):
    - largura `min(380, mainLayout.width)`;
    - `x` a 32 px da borda direita da janela (16 px com a janela compacta);
    - `y` 12 px acima do topo da linha do verso (`mainLayout.y + lyricsPanel.y`) quando ela está à vista, senão 12 px acima do `playerFooter`; com `audioSelectionStatus` à vista, acima dele;
    - `z: 30`, fora do layout, sem empurrar a página.
  - **Sobreposição de soltar:** `source-drop-overlay` passa a `radiusLarge` (16). O `source-drop-prompt` continua `radiusMedium`.
- **Avisos da janela (tarefa 6):**
  - **Fixture:** `legacyWindowNoticeLoader` (`active: !inlinePages`) carrega o `WindowNotice` de hoje, sem mudar uma linha dele. Ele passa a ler `labels.legacyTrayMessage`, `labels.legacyTrayNoticeEnabled` e `labels.legacyUnavailableMessage`.
  - **Aurora:** `auroraWindowNoticeLoader` (`active: inlinePages`) carrega `WindowNoticeDialog.qml`, um `AuroraDialog`:
    - `controlId: "window-notice"`, `closable: false`, `preferredWidth: 480`, `restoresFocus: false`;
    - título: `trayTitle` ou `unavailableTitle`;
    - corpo: `window-notice-message` (`textPrimaryColor`, quebra) e, só no aviso de fechar, `window-notice-enabled` (`AuroraCheckBox`, `trayNoticeEnabled`, ligado a `presenter.trayNoticeEnabled` e `setTrayNoticeEnabled`);
    - rodapé: `window-notice-cancel` (Quiet, “Cancelar”, só no aviso de fechar) e `window-notice-confirm` (Primary, “Continuar” ou “Entendi”);
    - `initialFocusItem`: `window-notice-confirm`;
    - Esc fecha e chama `cancelWindowNotice()` se o aviso ainda existe;
    - a devolução de foco copia `captureFocus()`/`restoreFocus()` do `WindowNotice` (item capturado, senão `fallbackFocusItem`, nunca durante a saída);
    - `focusFirst()` existe com o mesmo papel (o painel de Configurações chama ao fechar).
  - **`Main.qml`:** `readonly property var windowNotice` aponta para o item do `Loader` ativo, e `readonly property bool windowNoticeVisible` vale `windowNotice !== null && windowNotice.visible`. As leituras de `windowNotice.visible` passam a `windowNoticeVisible` (`:56`, `:108`, `:117`, `:659-660`, `:1091`, `:1170` e as demais que o grep achar). O `open()`/`close()` segue `presenter.windowNotice` nos dois.
- **Menu da bandeja (tarefa 3).** A ordem passa a ser esta:
  1. `tray-current-track`, sempre desabilitado e sem ligação a `restoreRequested`;
  2. um separador;
  3. `tray-play-pause`, `tray-previous` e `tray-next`;
  4. um separador;
  5. `tray-show-hide`;
  6. um separador;
  7. `tray-exit`.

  O primeiro separador não está na lista do spec, mas separa o título da reprodução como no mockup (“Achados”, 3).
  - **Título:**
    - `LifecycleText.trayTrackTitle` (“%1 · %2”), com título e artista da faixa atual (ou de contexto);
    - com o artista vazio, só o título; sem faixa, `noTrack`;
    - a elipse de 280 px, o `&&` e o `simplified()` continuam.
  - O ícone da bandeja (clique e clique duplo) continua restaurando.

### Ordem de Tab

| Tela | Ordem |
|---|---|
| Faixa de avisos | … cabeçalho → `preference-persistence-notice-primary` → [`-secondary`] → página … |
| Confirmação de substituir | `preference-replacement-confirmation-cancel` → `-confirm` → volta a Cancelar |
| Cartão de importação | depois dos controles do player (`player-queue`), pela posição na árvore de `Main.qml`: [`source-import-cancel`] ou [`source-import-recover`] → [`source-import-dismiss`] → volta ao início do ciclo (medido na tarefa 5; antes da linha do verso, o cartão ficaria sob a gaveta da Fila) |
| Aviso de fechar (Aurora) | `window-notice-enabled` → `window-notice-cancel` → `window-notice-confirm` → volta ao início |
| Bandeja indisponível (Aurora) | `window-notice-confirm` |

Entre colchetes: só quando visível e habilitado. O cartão entra na ordem pela posição dele na árvore de `Main.qml`. Confira e registre a ordem real no relato da tarefa 5.

### Janela de 720×520

- A faixa quebra o texto em várias linhas, e as duas ações ficam visíveis. Se não cabem lado a lado, a linha de ações quebra, como o `AuroraNotice` já faz.
- O cartão tem `min(380, mainLayout.width)` de largura e fica inteiro na janela, sem cobrir o player.
- Os diálogos da janela seguem a regra de largura e altura do `AuroraDialog`.

### Ids

| Bloco | Mantidos | Novos | Saíram |
|---|---|---|---|
| Faixa | `preference-persistence-notice`, `preference-replacement-confirmation` | `preference-persistence-notice-primary`, `-secondary`, `preference-replacement-confirmation-cancel`, `-confirm` | `preference-persistence-background`, `-title`, `-message`, `-review`, `-dismiss`, `-retry`, `-replace`, `preference-replacement-background`, `-message`, `-cancel`, `-confirm` |
| Cartão | `source-import-status`, `-busy-indicator` (agora a barra), `-progress`, `-advice`, `-cancel`, `-recover`, `-dismiss`, `source-drop-area`, `source-drop-overlay`, `source-drop-prompt`, `queue-drop-indicator` | — | — |
| Janela (Aurora) | `window-notice`, `-message`, `-cancel`, `-confirm`, `-enabled` | — | — |
| Bandeja | as seis ações | — | — |

### Textos novos e trocados

- **`PreferencesText`:**
  - aplicar exatamente a proposta do anexo nas linhas 39-71;
  - as três ações de substituir levam reticências, porque abrem uma confirmação (como no plano 12, “Achados”, 2): “Substituir configurações…”, “Substituir sessão…” e “Substituir configurações e sessão…”;
  - `confirmReplacement` (“Substituir”) e `cancelReplacement` (“Cancelar”) não mudam.
- **`SourceImportText`:**
  - `fileSelectionFailed`, `completedWithIssuesAdvice` e `rejectedAdvice`, exatamente como no anexo;
  - novos: `cancelImport` (“Cancelar importação”) e `close` (“Fechar”). `cancel` (“Cancelar”) e `dismiss` (“Fechar resumo da importação”) continuam;
  - `selectingFiles` não muda (“Achados”, 1).
- **`LifecycleText.hpp`:**
  - `trayMessage`, `trayNoticeEnabled` e `unavailableMessage` recebem a proposta do anexo;
  - os textos de hoje passam a `legacyTrayMessage`, `legacyTrayNoticeEnabled` e `legacyUnavailableMessage`, só para o `WindowNotice` do fixture;
  - novo: `trayTrackTitle` (“%1 · %2”), com o comentário de tradutor “Título · artista da faixa atual no menu da bandeja”.
- **`ApplicationText.hpp`:** aplicar exatamente a proposta do anexo nas linhas 18, 25, 30, 32, 34, 36 e 37. A linha 15 já foi aplicada: confira.
- **Pendências** (tarefa 7):
  - `NavigationText.noTracks` (“Nenhuma faixa”), `PlaylistsText.noTracks` (“Nenhuma faixa”), `QueueText.noTracks` (“Nenhuma faixa”), `NavigationText.noPlaylists` (“Nenhuma playlist”) e `RoomText.noRoleHolders` (“Ninguém com este cargo”);
  - `RoomText.signedMs(ms)`;
  - os quatro textos de download em “Tarefa 7”.

---

### Task 1: peça — aviso flutuante com barra

**Arquivos:**
- Criar: `src/ui/qml/AuroraFloatingNotice.qml` (em `cmake/RcMusicUi.cmake`).
- Modificar: `docs/ui-tests.md` (“Peças Aurora”).
- Testes: `tests/ui/quick/tst_aurora_surfaces.qml` e `tst_color_contrast.qml`.

**Interfaces:**
- Produz `AuroraFloatingNotice`, como em “Decisões”: `contract`, `controlId`, `iconName`, `title`, `text`, `advice`, `tone`, `busy`, `running`, `barObjectName`, `actions` (propriedade padrão).

- [ ] **Passo 1: testes que falham.** Em `tst_aurora_surfaces.qml`, com um aviso de título “Procurando”, texto “Adicionados: 1”, um botão Quiet nas ações e `busy: true`:
  - `test_floatingNoticeShowsTitleTextBarAndActions`:
    - o título, o texto e o botão estão à vista, e `advice` vazio some;
    - a barra (`<controlId>-bar`) é visível, com 4 px de altura e `Accessible.role` `ProgressBar`;
    - `implicitWidth == 380`;
    - o fundo é `surfaceRaisedColor` com raio `radiusLarge`;
    - `busy: false` esconde a barra;
  - `test_floatingNoticeBarRunsOnlyWhenAsked`: com `running: true`, a barra tem `running` verdadeiro e a animação roda. Com `running: false`, ela continua visível e a animação para;
  - `test_floatingNoticeTones`: em `Warning` e `Error`, o ícone tem a cor do tom; em `Info`, `textSecondaryColor`;
  - `test_floatingNoticeHighContrast`: fundo `canvasColor`, borda de 2 px e sem sombra visível; o trecho da barra tem cor diferente da do trilho;
  - `test_floatingNoticeIsNotATabFence`: com um botão antes e outro depois do aviso, o Tab passa do anterior ao botão do aviso e dele ao seguinte.

  Em `tst_color_contrast.qml`: o trecho da barra tem 3:1 sobre o trilho nos dois temas.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar.** A animação é uma `NumberAnimation` do `x` do trecho, `loops: Animation.Infinite` e `running: root.busy && root.running`. Não use `Timer`. A sombra é a do `AuroraDialog`.
- [ ] **Passo 4: ver passar:**
  - `tst_aurora_surfaces` e `tst_color_contrast`;
  - `tst_aurora_pieces_visual`;
  - a linha “Congelados” e o contrato.
- [ ] **Passo 5: commit** `feat: cria o aviso flutuante com barra de progresso`

### Task 2: C++ — textos da bandeja e da abertura de arquivos

**Arquivos:**
- Modificar:
  - `src/presentation/LifecycleText.hpp`: textos novos, chaves `legacy*` e `trayTrackTitle`;
  - `src/ui/qml/WindowNotice.qml`: só as três leituras passam a `legacy*`;
  - a origem de `ApplicationText.hpp` (confira o caminho);
  - `docs/user-guide.md`, se ele cita algum desses textos.
- Testes:
  - `tests/ui/qtest/ShellUiContractTests.cpp`: `:887-900`, e `:940`, que fixa `LifecycleText`;
  - os QML que fixam esses textos (grep pelo texto de hoje). Os congelados não mudam.

**Interfaces:**
- Produz:
  - `LifecycleText.trayMessage`, `trayNoticeEnabled` e `unavailableMessage` (novos);
  - `legacyTrayMessage`, `legacyTrayNoticeEnabled` e `legacyUnavailableMessage` (os de hoje);
  - `trayTrackTitle` (“%1 · %2”).

- [ ] **Passo 1: pinos que falham.** Em `ShellUiContractTests.cpp`:
  - um `QCOMPARE` do texto inteiro novo para cada linha de `ApplicationText` da tabela, no teste que já chega a ela;
  - os seis textos de `LifecycleText` (três novos e três `legacy*`) e `trayTrackTitle`, no teste da linha `:940`.
- [ ] **Passo 2: ver falhar** (contrato).
- [ ] **Passo 3: implementar** as trocas e as chaves. O `WindowNotice` do fixture passa a ler as `legacy*`, sem outra mudança. O `.ts` não muda.
- [ ] **Passo 4: ver passar:**
  - o contrato;
  - `tst_lifecycle`, `tst_lifecycle_transitions` e `tst_keyboard_exit` (congelados, sem edição, com os textos de hoje);
  - `tst_aurora_choices`;
  - `tst_track_details`.
- [ ] **Passo 5: commit** `fix: revê os textos da bandeja e da abertura de arquivos`

### Task 3: menu nativo da bandeja

**Arquivos:**
- Modificar:
  - `src/adapters/QtShellPlatform.cpp` (`:76-105`, `updateMenu` `:419-433`) e, se precisar, `QtShellPlatform.hpp`;
  - `src/presentation/ShellPlatformBinding.hpp` (`:62-64`: título e artista);
  - `src/app/main.cpp` (`:510-517`, se `TrayMenuLabels` ganhar o padrão do título);
  - `tests/process/support/ShellLifecycleSmoke.hpp` (`:91-98`);
  - `docs/process-tests.md`.
- Testes: `tests/qt/QtShellPlatformTests.cpp` e `tests/ui/qtest/ShellPlatformBindingTests.cpp`.

**Interfaces:**
- Consome: `LifecycleText.trayTrackTitle` (tarefa 2).
- Produz:
  - a ordem e os separadores de “Decisões”;
  - `TrayMenuState.title` já montado pelo binding (“título · artista”);
  - `TrayMenuLabels` ganha `track_title_pattern`, se o adaptador montar o título. Escolha um só lugar e registre.

- [ ] **Passo 1: testes que falham.** Em `QtShellPlatformTests.cpp`:
  - `createsOwnedTrayAndMenuWithStableActions` passa a conferir também os separadores: as ações, separadores incluídos, são título, separador, reproduzir, anterior, próxima, separador, mostrar/ocultar, separador e sair;
  - `titleIsNeverActionable` (novo): o título fica desabilitado com interação habilitada e desabilitada, e `title->trigger()` não emite `restoreRequested`;
  - `pendingExitDisablesAndCancelledExitRestoresEveryMenuAction` deixa de exigir o título habilitado;
  - `showHideAndTitleRestoreFollowActualWindowVisibility` deixa de contar o `trigger()` do título como restauração, e o número esperado de `restoreRequested` cai em um;
  - o laço de `:970-992` passa a pular `isSeparator()` e ganha o nome `pendingExitDisablesEveryActionButSeparators`, se for um caso próprio.

  Em `ShellPlatformBindingTests.cpp`: com faixa de título “Maré” e artista “Lia”, o título do menu é “Maré · Lia”. Sem artista, é “Maré”. Sem faixa, é o `noTrack` do teste.
- [ ] **Passo 2: ver falhar** (linha “C++ da bandeja”).
- [ ] **Passo 3: implementar.**
  - Use `menu_->addSeparator()` entre os grupos.
  - Tire o `connect` do título e use `setEnabled(false)` sempre.
  - O título é montado no binding com `LifecycleText::trayTrackTitle()` e preenchido numa passada só, sem `.arg().arg()`.

  No smoke, `current_track->trigger()` passa a `show_hide->trigger()`, com a mesma espera da janela e do aviso. Em `docs/process-tests.md`, descreva o passo novo.
- [ ] **Passo 4: ver passar:**
  - a linha “C++ da bandeja”;
  - o contrato;
  - o smoke `rc_music.process.tray-lifecycle`, depois de recompilar `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests`.
- [ ] **Passo 5: commit** `feat: organiza o menu da bandeja com título fixo e separadores`

### Task 4: faixa de avisos no topo da página e confirmação de substituir

**Arquivos:**
- Modificar:
  - `src/ui/qml/PreferencePersistenceNotice.qml` (o desenho; as regras de foco, consentimento e anúncio ficam);
  - `src/ui/qml/PreferencesText.qml` (linhas 39-71 do anexo);
  - `src/ui/qml/Main.qml` (a faixa vai para `mainLayout`);
  - `docs/user-guide.md`, se ele cita esses avisos.
- Testes: `tests/ui/quick/tst_preference_persistence_notice.qml` (reescrito).

**Interfaces:**
- Consome: `AuroraNotice` (`controlId`, `tone`, `title`, `text`, `primaryActionText`, `secondaryActionText`, `primaryButton`, `primaryTriggered`, `secondaryTriggered`) e `AuroraConfirmDialog` (`question`, `consequence`, `confirmText`, `destructive`, `confirmed`).
- Produz: a mesma API de raiz de hoje (`required` de entrada, sinais `reviewRequested`, `dismissRequested`, `retryRequested`, `replacementConfirmed(revision)`, `replacementConfirmationOpen`).

- [ ] **Passo 1: testes que falham.** Reescreva `tst_preference_persistence_notice.qml`. Cada função de hoje continua, com a mesma força, sobre os ids e textos novos. As de ordem de Tab e de foco passam a usar `-primary`, `-secondary`, `-cancel` e `-confirm`. Acrescente:
  - `test_bandMapsEachWarningToItsToneAndActions`: uma linha por par (aviso, escopo) dos 12, com:
    - o tom;
    - o texto da principal e o da secundária;
    - o que cada uma emite (`reviewRequested`, `dismissRequested`, `retryRequested` ou a abertura da confirmação);
    - os textos inteiros do anexo, com as reticências de substituir;
  - `test_bandHasNoYellowBorderAndUsesSelection`: o fundo do `AuroraNotice` é `selectionColor`, sem borda de `warningColor`;
  - `test_replacementConfirmationIsDestructive`: a confirmação é `AuroraConfirmDialog`, `-confirm` é `DangerFilled`, abre com foco em `-cancel`, e Tab alterna Cancelar ↔ Substituir;
  - `test_minimumWindowKeepsEveryBannerActionVisible` (de hoje, sobre os ids novos).
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar.**
  - Troque o banner pelo `AuroraNotice` e o `Popup` pelo `AuroraConfirmDialog` (`restoresFocus: false`; a devolução é a de hoje).
  - As chaves `KeyNavigation` saem.
  - Em `Main.qml`, a faixa deixa de ser overlay (sai `parent`, `x`, `y` e `z`) e vira o primeiro filho de `mainLayout`.
  - Toda chave de `PreferencesText` que ficar sem uso sai no mesmo commit (por exemplo, títulos e cores do banner).
- [ ] **Passo 4: ver passar:**
  - `tst_preference_persistence_notice`;
  - `tst_settings` e `tst_aurora_surfaces`;
  - a linha “Casca”, a linha “Congelados” e o contrato.
- [ ] **Passo 5: commit** `feat: mostra os avisos de configurações e sessão numa faixa no topo da página`

### Task 5: cartão flutuante de importação e sobreposição de soltar

**Arquivos:**
- Modificar:
  - `src/ui/qml/SourceImportStatus.qml`;
  - `src/ui/qml/SourceImportText.qml`;
  - `src/ui/qml/Main.qml` (posição do cartão em `:1066-1078`; raio da sobreposição em `:1231-1266`).
- Testes:
  - `tests/ui/quick/tst_local_source_drop.qml`;
  - `tst_audio_file_selection.qml` (`:106`, texto de `fileSelectionFailed`);
  - `tst_aurora_navigation.qml:435-437`.

**Interfaces:**
- Consome: `AuroraFloatingNotice` (tarefa 1).
- Produz: a API de raiz de hoje (`objectName`, `accessibilityAnnouncement`, `focusTakeoverAllowed`, `focusRestoreRequested` e `audioFilesOpening(opener)`).

- [ ] **Passo 1: testes que falham.**
  - Em `tst_local_source_drop.qml`:
    - `test_progressCancelAndDismissAreObservableAndAccessible` (de hoje) passa a conferir:
      - `cancel.text == "Cancelar"` e `cancel.Accessible.name == "Cancelar importação"`;
      - `dismiss.text == "Fechar"` e `dismiss.Accessible.name == "Fechar resumo da importação"`;
      - que nenhum texto de botão é “×” ou “✓”;
      - `source-import-busy-indicator` com `Accessible.role` `ProgressBar`;
    - `test_partialFailureKeepsValidFilesAndAnnouncesCompletionOnce` passa a conferir o conselho novo inteiro;
    - `test_remoteAndMissingUrlsAreRejectedWithoutDiscovery` passa a conferir `rejectedAdvice` inteiro;
    - `test_cardFloatsAboveTheVerseLineWithoutPushingThePage` (novo), a 720×520 e a 1440×900, com e sem linha do verso:
      - o cartão fica inteiro na janela;
      - a borda direita fica a 16 ou 32 px da janela;
      - a base fica 12 px acima do topo da linha do verso (ou do player, sem ela);
      - a largura é `min(380, mainLayout.width)`;
      - a altura de `state-layer` não muda;
    - `test_dropOverlayUsesTheLargeRadius` (novo): `source-drop-overlay.radius == radiusLarge` durante o arrasto.
  - Em `tst_aurora_navigation.qml:435-437`: a posição esperada passa à regra nova.
  - Em `tst_audio_file_selection.qml:106`: o texto novo de `fileSelectionFailed`.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar.**
  - Troque o desenho pelo `AuroraFloatingNotice` e tire `BusyIndicator`, `QueueActionButton` e `AccessibleActionButton`.
  - As regras de foco, anúncio e `restoreFocusPending` não mudam.
  - Em `Main.qml`, a posição e o raio de “Decisões”.
  - Registre no relato a ordem de Tab real do cartão.
- [ ] **Passo 4: ver passar:**
  - `tst_local_source_drop`, `tst_audio_file_selection` e `tst_aurora_navigation`;
  - `tst_accessibility_visual_motion`, `tst_accessibility_state_focus` e `tst_accessibility_announcements` (congelados, sem edição);
  - a linha “Casca”, a linha “Congelados” e o contrato.
- [ ] **Passo 5: commit** `feat: mostra a importação num cartão flutuante com barra e arredonda a área de soltar`

### Task 6: diálogos de bandeja no modo Aurora

**Arquivos:**
- Criar:
  - `src/ui/qml/WindowNoticeDialog.qml` (em `cmake/RcMusicUi.cmake`);
  - `tests/ui/quick/tst_window_notice_dialog.qml`.
- Modificar:
  - `src/ui/qml/Main.qml` (os dois `Loader`, `windowNotice`, `windowNoticeVisible` e as leituras);
  - `tests/ui/quick/tst_track_details.qml:716-717`, se a forma de achar o aviso mudar.

**Interfaces:**
- Consome:
  - `AuroraDialog` e `AuroraCheckBox`;
  - `LifecycleText` (tarefa 2);
  - `presenter.windowNotice`, `trayNoticeEnabled`, `confirmWindowNotice()`, `cancelWindowNotice()`, `setTrayNoticeEnabled(bool)` e `exiting`.
- Produz:
  - `window.windowNotice` (o item ativo);
  - `window.windowNoticeVisible: bool`;
  - `WindowNoticeDialog.focusFirst()`.

- [ ] **Passo 1: testes que falham.** Em `tst_window_notice_dialog.qml`, com a casca local (`testLocalPlayerPresenter`, o mesmo caminho de `tst_track_details`) e a bandeja disponível pelo driver:
  - `test_closeNoticeIsAStandardDialog`: fechar a janela abre `window-notice` (`opened`); ele é um `AuroraDialog`, sem ×, com:
    - título “Continuar na bandeja”;
    - mensagem “O RC Music continua aberto na bandeja. Para fechar de vez, use Sair no menu da bandeja.”;
    - `window-notice-enabled` (`AuroraCheckBox`, marcado, “Continuar avisando até fechar o RC Music”);
    - “Cancelar” (Quiet) e “Continuar” (Primary);
    - o foco em “Continuar”. Tab percorre caixinha → Cancelar → Continuar e volta;
  - `test_checkboxTurnsOffTheSessionNotice`: desmarcar a caixinha chama `setTrayNoticeEnabled(false)`;
  - `test_unavailableNoticeHasOnlyItsAction`: sem bandeja, a mensagem é “A bandeja do sistema não está disponível. Ao fechar, a janela só é minimizada.”, o único botão é “Entendi”, e não há caixinha nem “Cancelar”;
  - `test_auroraNoticeReturnsFocusOnEveryWayOut`: por Esc (`cancelWindowNotice` chamado), “Cancelar”, “Continuar” e cancelamento pelo presenter, o foco volta ao item que o tinha. Sem ele, o foco vai ao botão de Configurações. Durante a saída, o foco não se move;
  - `test_auroraNoticeBlocksShortcutsDropAndBand`: com o aviso aberto:
    - `windowNoticeVisible` é verdadeiro;
    - Espaço não muda a reprodução;
    - `source-drop-area.enabled` é falso;
    - o `interactionAllowed` da faixa de avisos é falso;
  - `test_noticeFitsTheMinimumWindow`: a 720×520, o diálogo fica dentro da janela;
  - `test_noticeHighContrast`: fundo `canvasColor`, borda de 2 px, e a caixinha marcada em cores do sistema.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar.**
  - Crie `WindowNoticeDialog.qml` como em “Decisões”.
  - Em `Main.qml`, troque o `WindowNotice` direto pelos dois `Loader` e as leituras por `windowNoticeVisible`.
  - O `WindowNotice` do fixture não muda, salvo as chaves `legacy*` da tarefa 2.
- [ ] **Passo 4: ver passar:**
  - `tst_window_notice_dialog` e `tst_track_details`;
  - `tst_aurora_dialogs` e `tst_aurora_choices`;
  - a linha “Casca” e a linha “Congelados”, com `tst_lifecycle`, `tst_lifecycle_transitions` e `tst_keyboard_exit` sem edição;
  - o contrato;
  - o smoke `tray-lifecycle`, que usa o fixture.
- [ ] **Passo 5: commit** `feat: mostra os avisos de bandeja como diálogos padrão no modo Aurora`

### Task 7: pendências dos planos 7 a 11

**Arquivos:**
- Modificar:
  - `src/ui/qml/NavigationText.qml`, `PlaylistsText.qml`, `QueueText.qml` e `RoomText.qml` (zeros e `signedMs`);
  - `ControlsText.qml` (`sentencePair`);
  - `RoomMemberRow.qml:91` e `RoomMemberDialog.qml:103`;
  - `TrackDetailsDialog.qml` (o retorno do diagnóstico);
  - `AuroraTextArea.qml` (o comentário);
  - `src/adapters/DownloadJobsModel.cpp:419`;
  - `src/presentation/DownloadApplicationBinding.cpp:1486`, `:1544` e `:1548`;
  - `docs/user-guide.md` (setas).
- Testes:
  - `tst_playlists.qml:1731`;
  - `tst_listening_room.qml:1331`, `:1347` e `:1388`;
  - `tst_listening_room_roles.qml`, `tst_queue_microcopy.qml`, `tst_aurora_navigation.qml` e `tst_track_details.qml` (`:860-890`);
  - `tst_downloads.qml:2847`;
  - `tests/qt/DownloadJobsModelTests.cpp:1357-1392`, `tests/ui/qtest/PlayerDownloadImportTests.cpp:1403` e `PlayerDownloadsCompositionTests.cpp:832`.

Os itens:
1. **Zero (plano 8 e plano 10).** `trackCount(0)` dá “0 faixa”, e `roleHolders(0)` dá “0 pessoas com este cargo” só pela fonte. Com 0, as funções passam a devolver as chaves novas de “Textos novos e trocados”; com 1 ou mais, o `%n` de hoje:
   - `NavigationText.trackCount` e `playlistCount`;
   - `PlaylistsText.trackCount`;
   - `QueueText.trackCount`;
   - `RoomText.roleHolders`.

   `LibraryText.countText` e `hostCapacity` não mudam: o total e a capacidade nunca chegam a 0 nessas telas. Confira e registre.
2. **`sentencePair` (plano 8).** `ControlsText.sentencePair` passa a usar `NavigationText.fillTwo` com o padrão “%1 %2” e mantém o atalho para as partes vazias. A regra é a mesma, sem teste novo; as suítes dos consumidores ficam verdes antes e depois.
3. **Sinal de menos (plano 10).** Novo `RoomText.signedMs(ms)`:
   - “+35” para positivo;
   - “−120”, com U+2212, para negativo;
   - “0” para zero.

   A diferença de sincronia (`RoomMemberRow`, `RoomMemberDialog`) e `outputOffsetText` passam a usá-lo. O pino `tst_listening_room.qml:1331` passa a “diferença de sincronia: −120 ms”.
4. **“Diagnóstico copiado.” (plano 11).** O retorno some ao recolher o diagnóstico e quando o texto do diagnóstico muda, como o do caminho já some quando o caminho muda.
5. **Textos de download (plano 9):**
   - `DownloadJobsModel.cpp:419`: “Validando o MP3 local; nada será adicionado à fila nem alterado.”;
   - `DownloadApplicationBinding.cpp:1486`: “Aguardando a sessão liberar vagas para adicionar à fila”;
   - `:1544`: “O histórico final não foi confirmado; o último estado salvo foi mantido.”;
   - `:1548`: “Registros de faixas adicionadas sem download correspondente foram mantidos.”

   O texto falso de `tst_downloads.qml:2847` passa a ser o de `:419`.
6. **Setas do guia (plano 11).** `docs/user-guide.md` troca “Configurações → X” por “Configurações > X”, como os diálogos (linhas ~64, 66, 92, 94 e 109). As setas dos atalhos (← →) ficam.
7. **Comentário (plano 7).** O comentário de cabeçalho de `AuroraTextArea.qml` passa ao inglês, como o das demais peças, sem mudar o sentido.

- [ ] **Passo 1: confira** cada item no código. O que já estiver resolvido vai ao relato como “já resolvido”, sem mudança.
- [ ] **Passo 2: testes que falham**, um por item com comportamento:
  - `test_emptyCountsReadNaturally`, em `tst_aurora_navigation` e `tst_playlists`: lateral, playlist e fila com 0, 1 e 2 faixas; os casos de playlist com 0 e 1;
  - um caso com 0 em `tst_listening_room_roles`;
  - `test_signedMillisecondsUseOneMinusSign` em `tst_listening_room`: +35, −120 e 0 na linha e no diálogo da pessoa; o deslocamento −10;
  - `test_diagnosticsCopiedClearsWhenCollapsedOrChanged` em `tst_track_details`;
  - os pinos C++ do item 5, com o texto inteiro.
- [ ] **Passo 3: ver falhar.**
- [ ] **Passo 4: implementar.**
- [ ] **Passo 5: ver passar:**
  - os arquivos citados;
  - a linha “C++ dos downloads” e `tst_downloads`;
  - a linha “Congelados” e o contrato.
- [ ] **Passo 6: commits**, um por natureza:
  - `fix: lê contagens zeradas, sinal de menos e retorno do diagnóstico como o resto do app`;
  - `fix: troca importação por adicionar à fila nos textos de download`;
  - `refactor: junta sentencePair ao fillTwo e passa ao inglês o comentário da área de texto` (itens 2 e 7);
  - `docs: alinha os caminhos de Configurações do guia aos diálogos` (item 6, só `docs/`).

### Task 8: capturas, documentação e validação da fatia

**Arquivos:**
- Modificar: `docs/ui-tests.md` e `docs/user-guide.md`.
- Testes: as capturas ficam nos arquivos das tarefas 4 a 6. Crie `tests/ui/quick/tst_notices_contrast.qml` só para as capturas em alto contraste.
- Capturas em `out/product/ui-redesign-captures/avisos` (não versionadas).

- [ ] **Passo 1: capturas.** No molde de `tst_track_details::test_detailsCaptures` (`RC_MUSIC_UI_ARTIFACT_DIR`, `driver.artifactPath`, `tryVerify` em `opened`, `waitForPolish`, sem espera fixa), a 1440×900 e a 720×520, nos temas claro e escuro, grave estas cenas:
  - `faixa`: a falha ao salvar as configurações na Início;
  - `faixa-substituir`: a confirmação de substituir aberta;
  - `importando`: o cartão em `Discovering`, com a linha do verso;
  - `importacao-fim`: o cartão em `CompletedWithIssues`;
  - `bandeja`: o aviso de fechar;
  - `bandeja-indisponivel`: o aviso sem bandeja.

  Os nomes ficam `aurora-avisos-<cena>-<1440|720>-<light|dark>.png`. Em `tst_notices_contrast.qml`, grave `faixa` e `importando` em alto contraste (`-1440-hc`).

  Abra as 26 imagens e confira:
  - que batem com os mockups, salvo o que as “Decisões” e os “Achados” tiram;
  - que nenhum texto fica cortado sem elipse nem sobreposto, e nada sai da janela a 720×520;
  - que o cartão não cobre o player nem a linha do verso.

  O menu nativo da bandeja não tem captura: ele é do Windows (risco residual).
- [ ] **Passo 2: `docs/ui-tests.md`.** Acrescente a seção “Avisos e bandeja (fatia 13)”, no formato da “Diálogos de letra (fatia 12)”, com:
  - por que o `WindowNotice` do fixture fica e o modo Aurora tem um `Loader` próprio;
  - os arquivos novos (`AuroraFloatingNotice`, `WindowNoticeDialog`, `tst_window_notice_dialog.qml`, `tst_notices_contrast.qml`);
  - a faixa, o cartão, os diálogos e o menu, com ids e testes;
  - a ordem de Tab, a regra de 720×520 e a tabela de ids;
  - que nenhum teste toca som nem usa rede;
  - as capturas.

  Em `docs/user-guide.md`, atualize:
  - os avisos de configurações e de sessão;
  - a importação de arquivos;
  - o fechar para a bandeja;
  - o menu da bandeja (o título não abre mais a janela: use Mostrar).
- [ ] **Passo 3: validação da fatia:**
  - cada arquivo de `tests/ui/quick` num processo próprio, com `QT_FATAL_WARNINGS=1` (0 failed em cada). Rode também o `rc_music.ui.quick` de processo único uma vez; o tempo dele perto do `TIMEOUT` de 1200 s já é pendência conhecida;
  - o aborto `AuroraInteraction` é registrado como em “Comandos”, nunca filtrado;
  - as linhas “C++ da bandeja” e “C++ dos downloads”, `rc_music.ui.contract` e `rc_music.ui.build-boundary`;
  - os smokes, depois de recompilar `rc_music_test_shell` e `rc_music_shell_executable_smoke_tests`;
  - `all_qmllint`, onde só vale o aviso antigo de `NavigationButton.qml:2`.

  Relate à parte o que passou, o que falhou e o que ficou pendente. Riscos residuais:
  - o menu da bandeja e a bandeja real do Windows não foram vistos na tela;
  - nenhum leitor de tela real foi usado;
  - nenhum som tocou.
- [ ] **Passo 4: commit** `test: grava as capturas dos avisos e documenta a fatia 13`

---

## Pendências de planos anteriores

Entram nesta fatia (tarefa 7):
- **Plano 7:** o comentário em português de `AuroraTextArea.qml`.
- **Plano 8:**
  - “0 faixa”;
  - `sentencePair` duplicando `fillTwo`.
- **Plano 9:**
  - “importado/importação/preservado” em `DownloadJobsModel` e `DownloadApplicationBinding`;
  - o `validationText` falso de `tst_downloads`.

  A citação antiga no anexo (`:695`) e no plano 9 (`:299`) é histórica e fica.
- **Plano 10:**
  - “0 pessoa com este cargo”;
  - os dois sinais de menos.
- **Plano 11:**
  - “Diagnóstico copiado.” à vista depois de recolher;
  - a seta “→” do guia.

Continuam onde estão:
- **`build:`:** o `rc_music.ui.quick` de processo único perto do `TIMEOUT` (`tests/ui/CMakeLists.txt:380`).
- **Fatia 14:**
  - os arquivos das peças antigas que ficarem sem uso;
  - as chaves da seção 3.4 do anexo.
- **Passada de acessibilidade:**
  - o anúncio da faixa como `AlertMessage` mais `announce`;
  - os itens dos planos 3, 7 e 12.
- **Perguntas ao mantenedor:** as dos planos 9 e 12.

## Achados do rascunho

Os padrões abaixo valem até a resposta do mantenedor, no fim da fatia.

1. **`selectingFiles` está fixado por um congelado.** O anexo propõe “Escolha os arquivos na janela que abriu…”, mas `tst_accessibility_announcements.qml:95` (congelado, modo Aurora) fixa “Aguardando seleção de arquivos…”. Padrão: o texto fica. Custo se errado: uma chave `legacy*` não resolve, porque o teste roda no modo Aurora; seria preciso descongelar o teste.
2. **A barra é indeterminada.** O mockup mostra 42%, mas a importação não sabe o total antes de terminar a busca, e o presenter não dá esse número. Padrão: barra indeterminada, parada com movimento reduzido. Ela é o próprio `source-import-busy-indicator` que o congelado exige. Custo se errado: um total no presenter, que está fora desta fatia.
3. **Separador depois do título.** O spec lista um separador depois das três ações de reprodução e outro depois de Mostrar/Ocultar. O mockup também separa o título da reprodução. Padrão: o do mockup, com três separadores.
4. **Título e artista no menu.** O spec fala só do título. O mockup aprovado mostra “Faixa · Artista”. Padrão: o do mockup, com o artista quando existe.
5. **O título desabilitado fica cinza.** No Windows, o jeito nativo de um item “não clicável” é o desabilitado, que fica cinza. Um `addSection` some no estilo do Windows. Padrão: desabilitado.
6. **Ações da faixa.** O spec diz “com as mesmas ações”, sem dizer qual é a principal. Padrão: “Abrir configurações” como principal quando existe, porque o mockup a põe primeiro; a ação do aviso como secundária.
7. **Tons da faixa.** O spec só pede “em Seleção e sem borda amarela”. Padrão: o tom muda só o ícone (recuperadas: `Info`; padrão e versão mais nova: `Warning`; falha ao salvar: `Error`).
8. **Zero.** As notas dos planos 8 e 10 deixaram a escolha entre “0 faixas” e “Nenhuma faixa”. Padrão: “Nenhuma faixa”, “Nenhuma playlist” e “Ninguém com este cargo”, que leem melhor sozinhos na lateral e nas linhas.
9. **Foco inicial do aviso de fechar.** A regra das confirmações é abrir em Cancelar, mas este aviso não destrói nada, e hoje ele abre em “Continuar”. Padrão: em “Continuar”, como hoje.
10. **Textos de download sem anexo.** As quatro frases do item 5 da tarefa 7 não estão no anexo; vêm do glossário (“adicionar à fila” no lugar de “importar”). Padrão: as do plano.
