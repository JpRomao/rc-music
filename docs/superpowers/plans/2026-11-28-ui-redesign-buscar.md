# Redesenho da interface, fatia 7: Buscar — plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para executar este plano tarefa por tarefa. Os passos usam caixas (`- [ ]`) para acompanhamento.

**Objetivo:** dar à página Buscar do modo Aurora o desenho aprovado:
- chave “Buscar / Colar links” no lugar do botão marcável;
- campo de busca grande com “Buscar” (principal), que vira “Cancelar busca” durante a busca;
- resultados sem miniatura: número, título, “canal · duração”, selo “Com letra” quando `hasLyricsPage`, ícone “Abrir no YouTube” e “Baixar” (tonal), ou “Pedido” em `success` quando já pedido;
- Colar links com área preenchida, “Consultar links”, status, “Baixar todos” (principal) e um problema por linha, em Aviso e com ícone;
- o menu do resultado do YouTube (Baixar · Abrir no YouTube), com o clique duplo e o Enter sem efeito;
- os textos revisados da área (anexo `SearchText` e `OnlineSearchBinding.cpp`).

**Arquitetura:**
- **C++:** só textos de `OnlineSearchBinding.cpp`, com pinos novos em `OnlineSearchBindingTests.cpp`. Nenhuma regra nova: o binding já recusa o pedido repetido, o id fora da lista e o pedido durante outra admissão.
- **Peças:** `AuroraTextArea.qml` (nova, campo de várias linhas no desenho do campo) e `AuroraTextField` com `large` e `maximumLength`. Ícones novos `youtube` e `link`.
- **Página:** `SearchPanel.qml` é refeita sobre as peças. O delegado vira `SearchResultRow.qml` e o menu vira `SearchResultMenu.qml`, os dois só da Buscar. A lista passa a ler um `ListModel` da própria página, sincronizado com `onlineSearch.results` por id, para não recriar as linhas a cada `changed()` do binding.
- **Casca:** `Main.qml` passa `compact` à página e soma `!searchPanel.blockingUiOpen` ao `windowContextFree`.

**Stack:** C++20, Qt 6.11.2 Quick/QML com estilo Basic, Qt Test e Qt Quick Test, CMake/Ninja.

**Spec:** [2026-11-22-ui-redesign-design.md](../specs/2026-11-22-ui-redesign-design.md). Seções usadas:
- decisões do construtor (“a Busca fica sem miniatura”);
- “Peças” 1, 2, 3, 9, 11, 14 e 16;
- “Telas › Buscar” e “Janela mínima”;
- “Comportamento novo” 5, linha “Resultado do YouTube” da tabela;
- “Acessibilidade”, “Testes e validação”, “Ordem das fatias” (fatia 7) e “Riscos › M0”.

O anexo de textos é o [2026-11-22-ui-redesign-copy.md](../specs/2026-11-22-ui-redesign-copy.md), seções `SearchText.qml`, `OnlineSearchBinding.cpp`, 3.1 (R1), 4.3 e o glossário (“Buscar”, “Atividade”, “pedido”). Os mockups aprovados são `out/product/ui-redesign-mockups-20261122/gerador/biblioteca.mjs` (seção “Buscar”: `resultRow`, `searchResults`, `searchLinks`), `menus.mjs` (“Resultado do YouTube”) e o item 7 de `decisoes.md`. O formato e as convenções vêm dos planos [5](2026-11-28-ui-redesign-biblioteca.md) e [6](2026-11-28-ui-redesign-menus.md).

## Restrições globais

As mesmas do [plano 6](2026-11-28-ui-redesign-menus.md) (“Restrições globais”), que repetem as dos planos 2 a 5, com estes ajustes:

- **Fixture M0 intacto:**
  - a página Buscar só abre no Aurora (`Main.openSearch` exige `inlinePages`), então não há ramo congelado dentro de `SearchPanel`. O `SearchPanel` continua instanciado (oculto) nos builds do fixture: confira com `rg` que nenhum id novo (`search-mode*`, `search-result*`, `search-menu-*`, `search-requested`, `search-links-cancel`, `search-link-issue-*`) já exista em outro arquivo;
  - passam **sem edição**: `tst_empty_shell`, `tst_high_contrast`, `tst_lifecycle`, `tst_lifecycle_transitions`, `tst_keyboard_shortcuts`, `tst_keyboard_exit`, `tst_keyboard_full_journey`, `tst_aurora_shell`, `tst_lyrics_reader` e os casos com `testPlayerPresenter` de `tst_preferences` e `tst_accessibility_*`. Nenhum deles toca a Buscar hoje. Se um precisar mudar, pare: é sinal de que o ramo congelado foi tocado.
- **Texto visível** só em `*Text.qml`, com `qsTr`.
  - O scanner (`tests/ui/qtest/ShellUiContractTests.cpp`, ctest `rc_music.ui.contract`) recusa literais em qualquer outro lugar, inclusive em comentários; strings entre aspas em comentário também falham. Aceita literais só em `objectName`, `iconName`, `controlId`, `trailingIconName` e `leadingIconName`.
  - Nada de ternário com literais: escolhas de texto viram funções no catálogo. O delegado de hoje (`SearchPanel.qml:208`, `:284`, `:285`) tem ternários com texto e sai inteiro.
  - `"transparent"` só direto em `color:` ou `border.color:`.
  - Duas lacunas no mesmo texto se preenchem numa passada só, com `NavigationText.fillTwo`, nunca `.arg(a).arg(b)`.
- **Traduções:** o `.ts` é curado à mão e só guarda plurais. Esta fatia não cria plural, então o `.ts` não muda. Nunca rode o alvo `m0_qt_shell_ui_lupdate` nem `develop.ps1 format -Apply`. Formate só os arquivos tocados, com `qmlformat` ou `clang-format`.
- **Fontes:** todo `Text` novo define família e tamanho com tokens do contrato.
- **Foco (fatos medidos no Qt 6.11.2):**
  - um popup é uma cerca de Tab;
  - o foco volta no `closed`, não no `aboutToHide`;
  - um `Dialog` Basic precisa de `header: null` (esta fatia não cria diálogo);
  - `CloseOnEscape` engole os atalhos da janela;
  - listas horizontais ou virtualizadas usam `cacheBuffer: 0`;
  - `KeyNavigation` é recíproco: use relés, nunca aponte de item oculto para item de fora.
- **Menus:** abrem só por `AuroraMenu.openFrom`, ancorados na linha. A flag de teclado vem do gatilho: a tecla Menu e Shift+F10 contam como teclado, e o botão direito não. Um item que abre um diálogo do app adia a abertura para o `closed` do menu; nenhum item desta fatia abre diálogo (“Abrir no YouTube” chama o navegador do sistema direto, como “Localizar arquivo…”). O convidado de sala não tem menus de faixa (`menusEnabled: !window.roomGuest`); o resultado do YouTube não é uma faixa, e a regra não se aplica a ele (ver “Decisões”).
- **Testes Quick:**
  - rodam com `QT_FATAL_WARNINGS=1`;
  - sem esperas de tempo novas: use `tryVerify`, `tryCompare` e `waitForPolish`. Antes de clicar num menu, espere `opened`, não `visible`;
  - nenhum teste toca som; a Buscar usa o `finder` falso de `tst_search.qml`, sem rede.
  - para rodar uma só função, use o prefixo do `TestCase` (`SearchPage::test_x`, `AuroraFields::test_x`, `ColorContrast::test_x`).
- **TDD:** a única mudança de comportamento é o menu do resultado (tarefa 5), com teste Quick do gesto; a regra que ele usa já está fixada em C++ (ver tarefa 5). Troca de texto troca o pino com a mesma força e, onde o anexo diz “—”, cria o pino.
- **Arquivos QML novos** entram em `cmake/RcMusicUi.cmake`: `AuroraTextArea.qml`, `SearchResultRow.qml` e `SearchResultMenu.qml`. Os ícones entram sozinhos pelo `file(GLOB … assets/icons/*.svg)`.
- **Ícones:** dois novos, do Phosphor regular (`phosphor-icons/core`, commit `2b75f3ad12b420c9504ef05df8d2564a28f8500e`), no formato de `assets/icons/external.svg` (`viewBox="0 0 256 256"`, `fill="currentColor"`): `youtube.svg` (`youtube-logo`) e `link.svg` (`link`). “Baixar” usa `activity`, que já é o `download-simple`. O aviso em `packaging/windows/notices/phosphor/` já cobre o conjunto. Os outros já existem: `search`, `check-circle`, `warning`, `lyrics`.
- **Escopo remoto:** nenhuma chamada de rede nova, nenhum serviço novo, nenhuma miniatura (ADR-0006, ADR-0019 e `agents.md` §10). A página continua usando só `search`, `cancel`, `lookupLinks`, `download`, `downloadAll` e `openPreview` do binding.
- **Sem dependência nova e sem telemetria.**
- **Commits:** pequenos, atômicos, Conventional Commits no imperativo em português, terminando com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. A documentação muda no mesmo commit da mudança que a afeta. Mudança de `src/` nunca vai num commit `test:` (pendência do plano 6).
- **Capturas:** confira cada uma a olho, nos dois tamanhos e nos dois temas, antes de dar a tarefa por pronta.

### Comandos

Ambiente: `QT_QPA_PLATFORM=offscreen`, `QSG_RHI_BACKEND=software`, `QT_QUICK_CONTROLS_STYLE=Basic` e `QT_FATAL_WARNINGS=1`. O diretório de build é `$b='out/product/tests'` (relativo à worktree).

| Para | Comando | Passou quando |
|---|---|---|
| Compilar os testes de UI | `cmake --build $b --target rc_music_ui_quick_tests rc_music_ui_contract_tests rc_music_online_search_binding_tests` | sem erro |
| Um arquivo Quick | `& "$b/tests/ui/rc_music_ui_quick_tests.exe" -input tests/ui/quick/<arquivo>.qml -import "$b/tests/ui/qml" -o -,txt` | `Totals: N passed, 0 failed` |
| Uma função Quick | o mesmo, com `SearchPage::test_<nome>` no fim | `Totals: 1 passed, 0 failed` |
| Binding da busca | `ctest --test-dir $b -R '^rc_music\.online-search\.binding$' --output-on-failure --no-tests=error` | `100% tests passed` |
| Contrato de UI | `ctest --test-dir $b -R '^rc_music\.ui\.contract$' --output-on-failure --no-tests=error` | `100% tests passed` |

A validação completa roda uma vez, na tarefa 6.

## Foco da revisão

1. **Pedir um resultado longe do topo.** O binding republica a lista inteira a cada `changed()` (status, admissão, `requested`). Hoje o `ListView` lê esse array direto: a lista recria as linhas, volta ao topo e a linha atual vira a primeira assim que o pedido é aceito. Esperado: a posição, a linha atual e os próprios delegados ficam, e só a linha pedida troca “Baixar” por “Pedido”. Teste: tarefa 4, `test_requestingKeepsTheListWhereItWas`.
2. **Os resultados mudam com o menu aberto.** Uma busca nova termina, uma consulta de links termina ou o componente some. O menu fecha, e um gatilho atrasado não pede nada. Teste: tarefa 5, `test_resultMenuClosesWhenTheResultsChange`.
3. **Tab preso na área de links.** O `TextArea` do Qt insere tabulação e não deixa o teclado sair. Esperado: Tab e Shift+Tab saem da área, como em qualquer campo. Testes: tarefa 2, `test_tabLeavesTheTextArea`; tarefa 3, `test_linksModeTabOrder`.
4. **Janela de 720×520 com Colar links e 20 problemas.** A parte fixa passa da altura. Esperado: só então a página rola, o controle com foco fica à vista e nada sai da janela. Teste: tarefa 3, `test_manyLinkIssuesStayReachableInTheMinimumWindow`.
5. **Título ou canal com `%1`, `%2`, CJK ou muito longo.** O nome acessível, o subtítulo e os nomes dos botões mostram o texto literal, e o título longo é cortado na tela com o nome inteiro para o leitor de tela. Testes: tarefa 4, `test_titlesWithPlaceholdersStayLiteral` e `test_resultsFitTheMinimumWindow`.

## Decisões deste plano

- **Escopo:** a fatia 7 do spec, mais o menu do resultado do YouTube, que o [plano 6](2026-11-28-ui-redesign-menus.md) deixou para cá. Ficam fora:
  - a página Atividade e os textos dela (fatia 9), inclusive “Downloads” no guia (`docs/user-guide.md:150-152`);
  - um estado vazio da Buscar antes da primeira busca: nem o spec nem o mockup o pedem.
- **Chave “Buscar / Colar links”** (`search-mode`, `AuroraSegmented`, opções `search-mode-0` e `search-mode-1`, rótulo “Modo de busca”):
  - o estado é `SearchPanel.linksChosen: bool`, da página, e substitui o `linksToggle.checked` de hoje. O `onlineSearch.linksMode` continua dizendo só que os resultados vieram de links, e continua governando “Baixar todos”. A lista mostra os resultados do binding nos dois modos, como hoje;
  - `currentIndex` segue `linksChosen` por um `Binding` (convenção das peças), e `onActivated` grava a escolha e leva o foco à entrada do modo: `search-field` em Buscar e `search-links-field` em Colar links, como o botão de hoje faz;
  - a escolha dura enquanto o app roda (a página não é recriada) e define o foco ao abrir a página.
- **Barra do modo Buscar:** `search-mode`, `search-field` (`AuroraTextField` com `large`, `leadingIconName: "search"`, `maximumLength: 400`, desabilitado durante a busca) e, no mesmo lugar, `search-submit` (`AuroraButton` Primary, ícone `search`, “Buscar”, habilitado com texto) ou `search-cancel` (Tonal, “Cancelar busca”, só durante a busca). Em Colar links, o campo e os dois botões somem e a chave fica sozinha na barra, como no mockup.
- **Modo Colar links:** `search-links-box` com `search-links-field` (`AuroraTextArea`, rótulo `linksField`, placeholder `linksPlaceholder`, 4 linhas à vista) e uma linha de ações com `search-links-submit` (Tonal, ícone `link`, “Consultar links”) ou, durante a consulta, `search-links-cancel` (Tonal, “Cancelar busca”, chama `onlineSearch.cancel()`), o `search-status` no meio e `search-download-all` (Primary, ícone `activity`, “Baixar todos”, nome acessível `downloadAllName`, visível com `linksMode` e resultados, habilitado com `canDownloadAll`). O mockup tira a barra de busca nesse modo, então o cancelamento da consulta ganha um botão próprio aqui.
- **Status:** um só `search-status` (o mesmo id nos dois modos), na linha de ações: sozinho em Buscar, entre os botões em Colar links. Sem `onlineSearch`, mostra `unavailable`.
- **Problemas dos links:** `search-link-issues` vira uma coluna com um `AuroraFeedback` de tom Warning por linha (`search-link-issue-<i>`, ícone `warning`). A coluna mantém `Accessible.role: StaticText` e o nome com as linhas unidas por quebra de linha, como hoje; os filhos têm `Accessible.ignored: true`.
- **Cabeçalho:** o de hoje (`searchEyebrow`, `search`, `searchDescription`), sem botão de fechar; Esc continua fechando a página pelo `PageSurface`. Na janela compacta, `titleOnly`, como a Biblioteca. O eyebrow fica “BUSCAR / YOUTUBE” (o anexo não o troca; o mockup diz só “YouTube”).
- **Rolagem única:** a página não rola. O cabeçalho, a barra, a área de links, a linha de ações e os problemas ficam fixos, e `search-results` preenche o resto, com `Layout.preferredHeight` de uma linha, `cacheBuffer: 0` e o filler de hoje removido. A página só rola quando a parte fixa mais uma linha não cabe (o `PageSurface` já faz isso).
- **Lista de resultados (teclado, modelo da Biblioteca):**
  - `search-results` é **uma** parada de Tab; ↑/↓ movem a linha atual, Home/End vão às pontas;
  - Enter e o clique duplo não fazem nada (spec: “evita baixar sem querer”); o clique simples torna a linha atual e foca a lista;
  - a tecla Menu e Shift+F10 abrem o menu da linha atual; o botão direito abre o da linha clicada, que vira a atual;
  - os botões da linha têm `activeFocusOnTab: false` e `focusPolicy: Qt.NoFocus`. “Baixar” e “Abrir no YouTube” ficam alcançáveis pelo teclado no menu e, pelo leitor de tela, como botões da linha. Hoje o Tab passa por dois botões em cada linha;
  - a linha atual da lista com foco usa o anel interno de 3 px e é o foco acessível (`cursorFocused`, `Accessible.focused`), como em `AuroraTrackRow`.
- **Modelo da lista:** `SearchPanel` guarda um `ListModel` (`resultsModel`) e o sincroniza em `onResultsChanged` com `syncResults()`. Se os ids em ordem são os mesmos, só os papéis que mudaram recebem `setProperty`; se não, `clear()` e `append()` de tudo, e a lista volta ao topo. Cada campo entra normalizado no tipo do papel (`videoId`, `title`, `channel` e `durationText` como texto; `requested` e `hasLyricsPage` como booleano), porque um papel sem valor geraria aviso, que é fatal nos testes. Isso evita mudar o binding para um modelo C++.
- **Linha de resultado (`SearchResultRow`, `ItemDelegate`, altura 60, medidas de `biblioteca.mjs`):**
  - número (`index + 1`, sem zero à esquerda) em `textSecondaryColor`, 22 px de coluna;
  - título em DemiBold, cortado à direita; embaixo, `search-result-subtitle` com `SearchText.resultSubtitle(channel, durationText)` e, quando `hasLyricsPage`, o selo `search-result-lyrics` (`AuroraChip` Neutral, ícone `lyrics`, “Com letra”, nome acessível `lyricsBadgeName`);
  - à direita, `search-preview` (`AuroraIconButton`, `youtube`, `drawnSize: 36`, nome `previewName` com o título) e `search-download` (`AuroraButton` Tonal compacto, ícone `activity`, “Baixar”, nome `downloadName`, habilitado com `!requested && available && !requesting`) ou, quando pedido, `search-requested` (`AuroraFeedback` Success, “Pedido”, nome acessível `requestedName` com o título);
  - fundo `hoverColor` no hover e na linha atual com foco; nesses fundos o número e o subtítulo passam a `textPrimaryColor`, porque `textSecondaryColor` sobre `hoverColor` dá 4,37:1 no tema claro. “Pedido” em `successColor` sobre `hoverColor` dá 4,55:1 e fica;
  - `Accessible.name` é `SearchText.resultName(title, channel, durationText)` e `Accessible.description` é `SearchText.resultDescription(title, requested, hasLyricsPage)`;
  - alto contraste: contorno de 2 px em `textPrimaryColor` no hover, seleção do sistema na linha atual com foco, sem sombra.
- **Menu do resultado (`SearchResultMenu`, `AuroraMenu`, `controlId: "search"`):**

  | Id | Texto | Ícone | Habilitado | Descrição acessível |
  |---|---|---|---|---|
  | `search-menu-download` | Baixar | `activity` | alvo válido, `!requested`, `available` e `!requesting` | `requestedName` com o título, quando pedido |
  | `search-menu-preview` | Abrir no YouTube | `youtube` | alvo válido e `available` | — |

  - `objectName` `search-result-menu`; `title` é o título do resultado (o nome acessível de todo menu de faixa, desde a fatia 6);
  - abre com `openFrom(row, list, row.width - menu.implicitWidth, row.height, keyboard)`, ancorado na linha, pendendo da borda direita;
  - sem ⋯ na linha: o mockup não o mostra, e os dois itens já estão à vista como botões;
  - todo `onTriggered` confere o próprio `enabled`, e a página confere que o id ainda está na lista antes de chamar `download` ou `openPreview`;
  - a página mantém o `requested` do menu igual ao da linha a cada sincronização e fecha o menu quando o id sai da lista, quando `available` cai e quando a página fecha;
  - `SearchPanel.blockingUiOpen` é o menu aberto: Esc fecha só o menu, e `Main.windowContextFree` passa a exigir `!searchPanel.blockingUiOpen`, como a Biblioteca.
- **Convidado de sala:** o menu do resultado continua para o convidado. O resultado não é uma faixa da fila, “Baixar” já está à vista para ele, e a Biblioteca também não esconde o menu do convidado; tirar o menu só tiraria o caminho de teclado até “Baixar”.
- **Textos:** o anexo prevalece sobre o spec e o mockup. A chave diz “Buscar”, não “Pesquisar” (glossário). O texto `unavailable` do binding (`OnlineSearchBinding.cpp:93` e `:118`), que o anexo não lista, muda junto com `SearchText.unavailable`, por ser a mesma frase.

### Textos novos e trocados

Exatos. Nenhum plural novo.

| Onde | Chave ou linha | Texto |
|---|---|---|
| `SearchText` | `linksPlaceholder` (troca) | `Cole um link do YouTube por linha. Para levar a letra junto, cole o link do Letras na mesma linha ou na de baixo.` |
| `SearchText` | `requestedName` (troca) | `%1 já está na Atividade` |
| `SearchText` | `unavailable` (troca) | `A busca no YouTube só funciona com o componente de downloads ativo.` |
| `SearchText` | `modeName` (novo) | `Modo de busca` |
| `SearchText` | `searchMode` (novo) | `Buscar` |
| `SearchText` | `lyricsBadge` (novo) | `Com letra` |
| `SearchText` | `lyricsBadgeName` (novo) | `Letra encontrada no Letras` |
| `SearchText` | `channelAndDuration` (novo) | `%1 · %2` |
| `SearchText` | `descriptionPair` (novo) | `%1. %2` |
| `SearchText` | `resultSubtitle(channel, durationText)` (função) | o canal (ou `unknownChannel`); com duração, `fillTwo(channelAndDuration, canal, duração)` |
| `SearchText` | `resultName(title, channel, durationText)` (função) | `fillTwo(titleAndArtist, título, canal ou unknownChannel)`; com duração, `fillTwo(titleAndArtist, isso, duração)` |
| `SearchText` | `resultDescription(title, requested, hasLyricsPage)` (função) | `requestedName` preenchido, `lyricsBadgeName`, os dois com `fillTwo(descriptionPair, …)`, ou `""` |
| `OnlineSearchBinding.cpp:93`, `:118` | status | `A busca no YouTube só funciona com o componente de downloads ativo.` |
| `OnlineSearchBinding.cpp:194` | status | `Não foi possível consultar os links agora. Tente novamente.` |
| `OnlineSearchBinding.cpp:318` | status | `A busca online não respondeu. Confira a conexão e tente novamente.` |
| `OnlineSearchBinding.cpp:320` | status | `A busca demorou demais. Tente novamente.` |
| `OnlineSearchBinding.cpp:322` | status | `A busca devolveu uma resposta inesperada. Tente novamente.` |
| `OnlineSearchBinding.cpp:387` | status | `Os downloads estão ocupados agora. Confira a Atividade e tente novamente.` |
| `OnlineSearchBinding.cpp:389` | status | `Há downloads demais agora. Confira a Atividade antes de pedir outro.` |
| `OnlineSearchBinding.cpp:392` | status | `Não é possível baixar esse vídeo. Escolha outro resultado.` |
| `OnlineSearchBinding.cpp:394` | status | `Não foi possível confirmar o pedido. Confira a Atividade antes de tentar novamente.` |

`SearchText` lê `NavigationText` (`titleAndArtist`, `fillTwo`) por uma instância própria, como `LibraryText`. Reusados sem mudança: `placeholder`, `fieldName`, `submit`, `cancel`, `resultsName`, `download`, `downloadName`, `requested`, `preview`, `previewName`, `pasteLinks`, `linksField`, `linksSubmit`, `downloadAll`, `downloadAllName` e `unknownChannel`. O anexo diz “—” (sem pino) em todas as trocas; esta fatia cria os pinos. As linhas citadas são do `main` em `9928875`: confira antes de editar.

---

### Task 1: textos do binding da busca

**Arquivos:**
- Modificar: `src/presentation/OnlineSearchBinding.cpp` (`:93`, `:118`, `:194`, `:318-322`, `:387-394`)
- Testes: `tests/qt/OnlineSearchBindingTests.cpp`

**Interfaces:**
- Produz: só textos; nenhuma assinatura muda.

- [ ] **Passo 1: testes que falham**, no molde de `aRefusedAdmissionLeavesTheResultAvailable` e `emptyCancelledAndFailedSearchesHaveDistinctMessages`:
  - `refusedAdmissionsSayWhatToDo`: depois de `found(1)`, `download(first)` com `submission.error` em `Busy`, `LimitExceeded`, `InvalidRequest`, `UnsupportedSource` e `NotAvailable` deixa `statusText()` igual, nessa ordem, às linhas `:387`, `:389`, `:392`, `:392` e `:394` da tabela; o resultado continua sem `requested`;
  - `failedSearchesSayToTryAgain`: `OnlineSearchError::Unavailable`, `TimedOut` e `Failed` dão as linhas `:318`, `:320` e `:322`; com `state.refuse = true`, `lookupLinks("https://youtu.be/aB0-_Cd1EF2")` devolve `false` e dá a linha `:194`;
  - `anUnavailableSearchSaysWhatItNeeds`: um binding sem backend e um com `setBackend(nullptr, nullptr)` dão a linha `:93`.
  - `emptyCancelledAndFailedSearchesHaveDistinctMessages` continua verde sem edição.
- [ ] **Passo 2: ver falhar** (`rc_music.online-search.binding`).
- [ ] **Passo 3: trocar os textos** da tabela, sem outra mudança.
- [ ] **Passo 4: ver passar** `rc_music.online-search.binding` inteiro.
- [ ] **Passo 5: commit** `fix: revisa os avisos da busca no YouTube`

### Task 2: peças — área de texto, campo grande e ícones

**Arquivos:**
- Criar: `src/ui/qml/AuroraTextArea.qml` (e acrescentar em `cmake/RcMusicUi.cmake`), `assets/icons/youtube.svg`, `assets/icons/link.svg`
- Modificar: `src/ui/qml/AuroraTextField.qml`
- Testes: `tests/ui/quick/tst_aurora_fields.qml`, `tst_shell_icons.qml`, `tst_aurora_pieces_visual.qml` (galeria)

**Interfaces:**
- Produz:
  - `AuroraTextField.large: bool` (padrão `false`; com ele, altura `controlTargetPreferred` e raio `radiusMedium`) e `AuroraTextField.maximumLength` (alias de `field.maximumLength`);
  - `AuroraTextArea` (`ColumnLayout`, como o campo): `required contract`, `required controlId`, `required label`, `text` e `placeholderText` (aliases), `readonly input` (o `TextArea`), `visibleLines: int` (padrão 4). O `TextArea` interno leva `objectName` e `Accessible.id` = `controlId`, `Accessible.name` = `label`, `wrapMode: TextEdit.NoWrap`, fica num `ScrollView` com altura de `visibleLines` linhas, tem o fundo, a linha de baixo, o contorno de alto contraste e o anel de foco do `AuroraTextField`, e trata Tab e Shift+Tab passando o foco ao próximo e ao anterior da cadeia (`nextItemInFocusChain`), com `Qt.TabFocusReason` e `Qt.BacktabFocusReason`;
  - ícones `youtube` e `link`.

- [ ] **Passo 1: testes que falham.** Em `tst_aurora_fields.qml`:
  - `test_largeSearchField`: com `large`, o `input` mede 44 de altura e o fundo tem raio `radiusMedium`; sem `large`, 40, como hoje; `maximumLength: 5` corta a digitação em 5 caracteres;
  - `test_textAreaIsFilledWithALine`: fundo `surfaceColor` sem borda, `field-line` de 1 px em `textSecondaryColor`, que vira 2 px em `focusColor` com foco; o anel de foco aparece só com foco;
  - `test_textAreaControlIdAndName`: `findChild(root, controlId)` é o `TextArea`, com `Accessible.id` e `Accessible.name` certos e o placeholder em `textSecondaryColor`;
  - `test_textAreaScrollsLongContent`: com 20 linhas, a altura da peça não muda e o conteúdo rola;
  - `test_tabLeavesTheTextArea`: entre dois botões, Tab dentro da área foca o seguinte, Shift+Tab o anterior, e o texto não ganha tabulação;
  - `test_textAreaHighContrast`: contorno de 2 px em `textPrimaryColor` (e `accentColor` com foco), sem `field-line`.

  Em `tst_shell_icons.qml`, acrescente `"youtube"` e `"link"` ao `catalog`. Em `tst_aurora_pieces_visual.qml`, ponha uma `AuroraTextArea` e um `AuroraTextField` com `large` na galeria (os três temas, sem aviso).
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as Interfaces. Os dois SVGs são os do Phosphor regular no commit fixado, conferidos byte a byte com a fonte.
- [ ] **Passo 4: ver passar** `tst_aurora_fields`, `tst_shell_icons`, `tst_aurora_pieces_visual` e, sem edição, `tst_library` (que usa o `AuroraTextField`).
- [ ] **Passo 5: commit** `feat: dá às peças a área de texto e o campo de busca grande`

### Task 3: barra, chave e Colar links

**Arquivos:**
- Modificar: `src/ui/qml/SearchPanel.qml` (cabeçalho, barra, área de links, linha de ações, problemas), `src/ui/qml/SearchText.qml`, `src/ui/qml/Main.qml` (passar `compact`, ~l.690)
- Testes: `tests/ui/quick/tst_search.qml`, `tst_aurora_navigation.qml`

**Interfaces:**
- Consome: `AuroraTextField.large`/`maximumLength`, `AuroraTextArea`, ícone `link` (tarefa 2).
- Produz:
  - `SearchPanel`: `property bool compact`, `property bool linksChosen`; ids `search-mode` (`-0`, `-1`), `search-field`, `search-submit`, `search-cancel`, `search-links-box`, `search-links-field`, `search-links-submit`, `search-links-cancel`, `search-status`, `search-download-all`, `search-link-issues` e `search-link-issue-<i>`. Sai `search-links-toggle`;
  - `SearchText`: `modeName`, `searchMode` e as trocas `linksPlaceholder` e `unavailable`.

- [ ] **Passo 1: testes que falham** em `tst_search.qml`:
  - `test_theSearchOpensAsAPageWithTheFieldFocused` (mais asserts): `search-mode` tem `label` “Modo de busca”, opções “Buscar” e “Colar links” e `currentIndex` 0; `search-field` mede 44 e tem `maximumLength` 400; `search-submit` é Primary, ícone `search`, desabilitado;
  - `test_enterRunsTheSearchAndABusySearchCanBeCancelled` continua com os mesmos asserts, e `search-cancel` diz “Cancelar busca”;
  - `test_severalLinksCanBePastedAtOnce` (troca o botão pela chave, mesmos asserts): `search-mode-1` diz “Colar links”; `search-links-field` oculto antes, visível e com foco depois do clique; `search-field` e `search-submit` ocultos nesse modo; o placeholder é o texto novo exato; `search-links-submit` é Tonal com ícone `link` e diz “Consultar links”; `findChild(issues, "search-link-issue-0")` mostra “Linha 3: não é um link do YouTube nem do Letras.” em `warningColor`, com o ícone `warning`; `search-download-all` é Primary, ícone `activity`, nome acessível “Baixar todos os links listados”; o resto continua igual;
  - `test_statusAndLinkIssuesAreReadByAssistiveTechnology` (mais um caso): com duas linhas, `search-link-issues` tem dois filhos e o nome acessível é as duas linhas unidas por quebra de linha;
  - `test_aLinksLookupCanBeCancelled`: em Colar links, consultar deixa `search-links-cancel` visível (“Cancelar busca”) no lugar de `search-links-submit`; clicá-lo soma 1 em `cancels`;
  - `test_choosingAModeMovesTheFocusToItsField`: com o foco em `search-mode-0`, → escolhe Colar links e o foco vai a `search-links-field`; Shift+Tab volta a `search-mode-1`; ← escolhe Buscar e o foco vai a `search-field`. Fechar e reabrir a página em Colar links abre com o foco em `search-links-field`;
  - `test_linksModeTabOrder`: com texto colado, resultados e `canDownloadAll`, Tab de `search-mode-1` passa por `search-links-field`, `search-links-submit`, `search-download-all` e `search-results`; Shift+Tab faz o caminho de volta;
  - `test_searchBarFitsTheMinimumWindow`: a 720×520, o cabeçalho mostra só o título; `search-mode`, `search-field` e `search-submit` ficam dentro da página, sem se sobrepor, e cada `segment-label` mostra o texto inteiro (largura ≥ `implicitWidth`);
  - `test_manyLinkIssuesStayReachableInTheMinimumWindow`: a 720×520, com 20 problemas e 6 resultados, Tab de `search-mode-1` até `search-results` deixa cada controle focado inteiro dentro de `page-viewport` e acima de `player-footer`;
  - `test_reviewedSearchCopy`: um `SearchText` mostra `unavailable` e `requestedName` exatos da tabela.

  Em `tst_aurora_navigation.qml`, o caso `search` de `test_tabFollowsSidebarHeaderPageAndPlayerOnEveryPage` ganha `stops: ["search-mode-0", "search-field"]`.

  Ajuste `test_resultsScrollInsideASmallWindowWithTheLinksBoxOpen` para abrir Colar links por `search-mode-1`, com os mesmos asserts.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. O `onSurfaceOpened` foca a entrada do modo escolhido; `Main.qml` passa `compact: window.width <= window.uiContract.compactWidth`. Os resultados continuam no delegado de hoje até a tarefa 4.
- [ ] **Passo 4: ver passar** `tst_search`, `tst_aurora_navigation`, `tst_aurora_fields` e o contrato `rc_music.ui.contract`.
- [ ] **Passo 5: commit** `feat: redesenha a barra e o modo de colar links da Buscar`

### Task 4: resultados

**Arquivos:**
- Criar: `src/ui/qml/SearchResultRow.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar: `src/ui/qml/SearchPanel.qml` (modelo, lista, teclado), `src/ui/qml/SearchText.qml`, `docs/user-guide.md` (`:154`)
- Testes: `tests/ui/quick/tst_search.qml`, `tst_color_contrast.qml`

**Interfaces:**
- Consome: ícone `youtube` (tarefa 2); `SearchPanel.compact` (tarefa 3).
- Produz:
  - `SearchResultRow` (`ItemDelegate`): `required contract`, `number: int`, `title`, `channel`, `durationText`, `requested: bool`, `hasLyricsPage: bool`, `downloadEnabled: bool`, `previewEnabled: bool`, `cursorFocused: bool`; sinais `downloadRequested()`, `previewRequested()`, `contextMenuRequested(Item opener)`; ids `search-result-number`, `search-result-title`, `search-result-subtitle`, `search-result-lyrics`, `search-result-background`, `search-preview`, `search-download`, `search-requested`;
  - `SearchPanel`: `resultsModel` (`ListModel`), `function syncResults()`, `function rowOf(videoId: string): int`; delegados `search-row-<videoId>`;
  - `SearchText`: `lyricsBadge`, `lyricsBadgeName`, `channelAndDuration`, `descriptionPair`, `resultSubtitle`, `resultName`, `resultDescription` e a troca `requestedName`.

- [ ] **Passo 1: testes que falham** em `tst_search.qml`:
  - `test_eachResultOffersOneDownload` (mesmos dados, asserts mais fortes): a linha 1 tem o nome “Canção do Mar, Lia Campos, 3:37”, o número “1”, o título em DemiBold e o subtítulo “Lia Campos · 3:37”; `search-download` é Tonal, diz “Baixar”, tem ícone `activity` e o nome “Baixar o áudio de Canção do Mar”, e o clique registra o id; na linha pedida, `search-download` fica oculto e `search-requested` mostra “Pedido” em `successColor`, com o nome “Já pedida já está na Atividade”; o subtítulo dela é “Canal desconhecido”, sem “ · ”;
  - `test_eachResultCanBePreviewedInTheBrowser` (mesmos asserts, peça nova): `search-preview` tem ícone `youtube`, nome acessível “Abrir Já pedida no YouTube”, continua habilitado na linha pedida e o clique registra só a prévia;
  - `test_lyricsBadgeShowsOnlyWithALetrasPage`: com `hasLyricsPage`, `search-result-lyrics` mostra “Com letra” com o nome “Letra encontrada no Letras”, e a descrição da linha o inclui; sem ele (falso ou ausente), o selo fica oculto e nenhum aviso aparece;
  - `test_resultsAreOneTabStopWithArrows`: Tab de `search-submit` (com texto) foca `search-results` com a linha 0 atual, com anel e `cursorFocused`; ↓ e End movem a linha atual; `search-download` e `search-preview` têm `activeFocusOnTab` falso; o Tab seguinte sai da página;
  - `test_requestingKeepsTheListWhereItWas`: com 30 resultados, linha 20 atual e a lista rolada até ela, republicar a mesma lista com a 20 pedida mantém `currentIndex` 20, o `contentY` e o mesmo objeto em `search-row-<id20>`, que passa a mostrar “Pedido”;
  - `test_aNewSearchStartsAtTheTop`: uma lista com outros ids volta `currentIndex` a 0 e `contentY` a 0;
  - `test_whileARequestIsSentEveryDownloadWaits`: com `requesting`, todo `search-download` fica desabilitado e `search-preview` não;
  - `test_titlesWithPlaceholdersStayLiteral`: título “Faixa %2 日本” e canal “%1 Canal” dão o nome “Faixa %2 日本, %1 Canal, 3:37”, o subtítulo “%1 Canal · 3:37” e o botão “Baixar o áudio de Faixa %2 日本”;
  - `test_resultsFitTheMinimumWindow`: a 720×520, um título de 200 caracteres é cortado (`truncated`) e continua inteiro no nome acessível; `search-preview` e `search-download` ficam dentro da linha, à direita do subtítulo e do selo, sem se sobrepor;
  - `test_resultsScrollInsideASmallWindowWithTheLinksBoxOpen` (mais um assert): `page-viewport` não rola (`contentHeight` igual à `height`).

  Em `tst_color_contrast.qml`, `test_searchResultContrast` (claro e escuro, fundos `canvasColor` e `hoverColor`): título e subtítulo com 4,5:1 sobre o fundo em que aparecem (o subtítulo em `textPrimaryColor` no hover), “Pedido” com 4,5:1, o ícone `youtube` com 3:1, o texto do selo com 4,5:1 sobre o fundo do selo, e o problema de link (`warningColor`) com 4,5:1 sobre `canvasColor`.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. A lista não tem `reuseItems`, para o `requested` de uma linha nunca aparecer em outra. No guia de uso (`docs/user-guide.md:154`), troque o parágrafo da Buscar: a chave **Buscar / Colar links**, o selo **Com letra** quando um link do Letras vai junto, e **Pedido** no resultado já enviado à Atividade.
- [ ] **Passo 4: ver passar** `tst_search`, `tst_color_contrast` (função a função, se o arquivo abortar; ver tarefa 6) e `tst_aurora_navigation`.
- [ ] **Passo 5: commit** `feat: redesenha os resultados da Buscar`

### Task 5: menu do resultado do YouTube

**Arquivos:**
- Criar: `src/ui/qml/SearchResultMenu.qml` (e acrescentar em `cmake/RcMusicUi.cmake`)
- Modificar: `src/ui/qml/SearchPanel.qml`, `src/ui/qml/SearchResultRow.qml` (botão direito), `src/ui/qml/Main.qml` (`windowContextFree`, ~l.103), `docs/user-guide.md` (`:154`)
- Testes: `tests/ui/quick/tst_search.qml`

**Interfaces:**
- Consome: `AuroraMenu.openFrom` e `AuroraMenuItem` (fatia 6); `SearchResultRow.contextMenuRequested`, `SearchPanel.rowOf` (tarefa 4).
- Produz:
  - `SearchResultMenu` (`AuroraMenu`): `controlId`, `videoId`, `title` (do `Menu`), `requested: bool`, `available: bool`, `requesting: bool`, `readonly targetValid`; sinais `downloadRequested()` e `previewRequested()`; itens `<controlId>-menu-download` e `<controlId>-menu-preview`;
  - `SearchPanel`: `function openResultMenu(row: Item, index: int, keyboard: bool)`; `blockingUiOpen` ligado ao menu; id `search-result-menu`.

A regra que o menu usa já está fixada em C++ e não ganha Red artificial: `downloadingSendsAnOrdinaryRequestByVideoId` (id fora da lista e pedido repetido recusados), `aPendingAdmissionIsPolledUntilItCompletes` (nada durante outra admissão) e `previewOpensOnlyListedVideosInTheBrowser`. Rode-os sem edição no passo 4.

- [ ] **Passo 1: testes que falham** em `tst_search.qml`:
  - `test_rightClickOpensTheResultMenu`: botão direito na linha 2 abre `search-result-menu` (espere `opened`) com o título dela, a linha 2 vira a atual, os itens vêm na ordem “Baixar” (`activity`) e “Abrir no YouTube” (`youtube`), nenhum tem foco, e o menu cabe na janela; “Baixar” registra o id da linha 2, o menu fecha e o foco fica em `search-results`;
  - `test_menuKeyAndShiftF10OpenTheMenuOnTheCurrentRow`: com a lista focada e ↓, a tecla Menu abre o menu da linha 1 com o foco em `search-menu-download`; Esc fecha só o menu, o foco volta à lista e `shell.currentPage` continua “search”; Shift+F10 abre de novo, e Enter em `search-menu-preview` registra a prévia;
  - `test_requestedResultMenuOffersOnlyThePreview`: na linha pedida, `search-menu-download` fica desabilitado com a descrição “Já pedida já está na Atividade”, o foco do teclado começa em `search-menu-preview`, e `search-menu-download.triggered()` chamado direto não pede nada;
  - `test_doubleClickAndEnterDoNothing`: clique duplo numa linha e Enter na lista não registram download nem prévia e não abrem menu;
  - `test_resultMenuClosesWhenTheResultsChange`: com o menu da linha X aberto, uma lista nova sem X fecha o menu, e `search-menu-download.triggered()` depois disso não pede nada; com a mesma lista e X pedido, o menu continua aberto com “Baixar” desabilitado; `finder.available = false` também o fecha;
  - `test_reopeningTheMenuOnAnotherRowTargetsThatRow`: abrir na linha 1, Esc, botão direito na linha 3 e “Baixar” registram só o id da linha 3;
  - `test_resultMenuOwnsItsKeys`, no molde de `tst_aurora_composition::test_homeMenusOwnTheirKeys`: com uma faixa carregada e o menu aberto, Espaço, M, F1, F2, Shift+→ e Ctrl+L não mudam reprodução, mudo, modos, faixa nem a gaveta; Esc não fecha a página;
  - `test_whileARequestIsSentTheMenuWaits`: com `requesting`, `search-menu-download` fica desabilitado;
  - `test_closingThePageClosesTheMenu`: com o menu aberto, abrir a Biblioteca pela lateral fecha o menu e a página.
- [ ] **Passo 2: ver falhar.**
- [ ] **Passo 3: implementar** conforme as “Decisões”. A lista trata a tecla Menu e Shift+F10 (teclado) e a linha emite `contextMenuRequested` no botão direito (`TapHandler` de `Qt.RightButton`, não teclado). No guia de uso, acrescente uma frase: botão direito, tecla Menu e Shift+F10 num resultado abrem **Baixar** e **Abrir no YouTube**; o clique duplo e o Enter não baixam nada.
- [ ] **Passo 4: ver passar** `tst_search`, `tst_aurora_menus` (sem edição), `tst_aurora_navigation` e `rc_music.online-search.binding`.
- [ ] **Passo 5: commit** `feat: abre o menu do resultado do YouTube`

### Task 6: capturas, documentação e validação da fatia

**Arquivos:**
- Modificar: `tests/ui/quick/tst_search.qml` (capturas), `docs/ui-tests.md`
- Capturas em `out/product/ui-redesign-captures/buscar` (não versionadas)

- [ ] **Passo 1: capturas.** Acrescente `test_searchCaptures`, a 1440×900 e 720×520, nos temas claro e escuro, com `RC_MUSIC_UI_ARTIFACT_DIR` e o `driver.artifactPath`, no molde de `tst_aurora_composition::test_menuCaptures`. As cenas são:
  - `results`: modo Buscar com o campo preenchido, o status, uma linha em hover, uma pedida e uma com “Com letra”;
  - `busy`: “Cancelar busca” no lugar de “Buscar”, com o status de busca;
  - `links`: Colar links com texto, o status entre os botões, “Baixar todos” e dois problemas de linha;
  - `menu`: o menu de um resultado aberto pelo teclado.

  Os nomes ficam `aurora-buscar-<cena>-<largura>-<light|dark>.png`. Abra as 16 imagens e confira:
  - que batem com a seção “Buscar” de `biblioteca.mjs` (sem miniatura) e com “Resultado do YouTube” de `menus.mjs`;
  - que nenhum texto fica cortado sem elipse nem sobreposto, e nada sai da janela a 720×520;
  - que “Pedido” e os problemas de linha aparecem na cor certa nos dois temas.
- [ ] **Passo 2: `docs/ui-tests.md`.** Acrescente a seção “Buscar (fatia 7)”, no formato de “Menu da faixa (fatia 6)”, com:
  - os ids novos e os que mudaram (os da tarefa 3, os de `SearchResultRow`, `search-result-menu` e `search-menu-*`; sai `search-links-toggle`) e os arquivos novos `AuroraTextArea.qml`, `SearchResultRow.qml` e `SearchResultMenu.qml`, mais os ícones `youtube` e `link`;
  - a ordem de Tab nos dois modos e o teclado da lista (uma parada, Enter e clique duplo sem efeito, tecla Menu e Shift+F10);
  - a tabela do menu e a regra do convidado de sala;
  - o `ListModel` sincronizado por id e o motivo;
  - a rolagem única e a pasta das capturas.

  Na seção “Peças Aurora”, acrescente a `AuroraTextArea` e o `large` do campo à linha de `tst_aurora_fields`.
- [ ] **Passo 3: validação da fatia:**
  - cada arquivo de `tests/ui/quick` num processo próprio, com `QT_FATAL_WARNINGS=1` (0 failed em cada). Rode também o `rc_music.ui.quick` de processo único uma vez;
  - registre, sem filtrar nem esconder: `tst_color_contrast` como arquivo inteiro e o `rc_music.ui.quick` de processo único podem abortar no aviso `AuroraInteraction: Cannot find member data`, que já existe no `main` (pendência do plano 6). Se `tst_color_contrast` abortar, rode-o função a função (`ColorContrast::test_<nome>`) e relate as duas coisas;
  - `rc_music.ui.contract`, `rc_music.ui.build-boundary`, `rc_music.online-search.binding` e `rc_music.youtube.search`;
  - o smoke `rc_music.process.combined-startup` (a casca de produção carrega os arquivos novos sem aviso);
  - `all_qmllint`, onde só vale o aviso antigo de `ListeningRoomPanel.qml:37`.

  Relate à parte o que passou, o que falhou e o que ficou pendente. Registre como risco residual que “Abrir no YouTube” e “Baixar” de verdade (navegador e admissão reais) só são cobertos pelos testes C++ com backend falso, sem rede.
- [ ] **Passo 4: commit** `test: grava as capturas da Buscar e documenta a fatia 7`

---

## Pendências de planos anteriores

Incluídas, porque são da Buscar ou de algo que uma tarefa dela já toca:
- **Plano 2, páginas sem fechar e ordem de Tab:** a Buscar já não tem botão de fechar; a tarefa 3 fixa as paradas da página em `tst_aurora_navigation` e a ordem de Tab nos dois modos, sem `KeyNavigation` para fora.
- **Plano 1, M11 (chave segmentada a 720×520):** só a parte da Buscar. `test_searchBarFitsTheMinimumWindow` prova que as duas opções cabem inteiras. A elipse para opções longas continua com a fatia de Ouvir junto (10), dona das opções que não cabem.
- **Plano 6, menus:** abrir só por `openFrom`, a flag de teclado vinda do gatilho e a reabertura num alvo novo (`test_reopeningTheMenuOnAnotherRowTargetsThatRow`, que cobre na consumidora a lacuna de “reabertura” do `AuroraMenu`).
- **Planos 5 e 6, esperar `opened`:** todos os testes novos de menu esperam `opened` antes de clicar.
- **Plano 6, commits:** mudança de `src/` fica fora do commit `test:` da tarefa 6.
- **Plano 6, aborto `AuroraInteraction`:** registrado na validação da tarefa 6, sem filtro.

Deixadas para os donos: o ⋯ do leitor de letras (fatia 12), `AuroraNotice` sem ⋯ (fatias 8, 9 e 12), a ação Tonal no aviso (fatia 13), a grade da Biblioteca abrindo o menu do centro e os testes fracos do `AuroraMenu`, do `nextQueueTitle` e da Fila (fatia 14), e os itens da passada de acessibilidade.

## Achados do rascunho

1. **Estado da chave.** O spec diz “o mesmo estado `linksMode` de hoje”, mas hoje são dois estados: o botão marcável da página (`linksToggle.checked`) e o `linksMode` do binding (os resultados vieram de links). Proposta: a chave segue um estado da página (`linksChosen`), e `linksMode` continua governando “Baixar todos”.
2. **“Pesquisar” × “Buscar”.** O spec e o mockup dizem “Pesquisar / Colar links”; o anexo aprovado diz “Buscar”. Proposta: o anexo, pelo glossário.
3. **⋯ no resultado.** “Comportamento novo” 5 cita o ⋯ entre os gatilhos do menu, mas o mockup da linha não tem ⋯, e os dois itens do menu já estão à vista. Proposta: sem ⋯; o menu abre pelo botão direito, pela tecla Menu e por Shift+F10.
4. **Teclado da lista.** Hoje o Tab entra em cada botão de cada linha. Proposta: o modelo da Biblioteca (uma parada, setas, menu pelo teclado), com Enter sem efeito, como o spec pede. “Baixar” continua alcançável pelo teclado, no menu.
5. **Convidado de sala.** A regra “o convidado não tem menus de faixa” tiraria dele o caminho de teclado até “Baixar”, que continua à vista. Proposta: o menu do resultado fica para o convidado, porque o resultado não é uma faixa da fila; a Biblioteca também não esconde o menu do convidado.
6. **Cancelar a consulta de links.** O mockup tira a barra de busca em Colar links, e com ela o único “Cancelar busca” de hoje. Proposta: `search-links-cancel` na linha de ações desse modo.
7. **Texto `unavailable` no C++.** O anexo troca só `SearchText.qml:23`; o binding repete a mesma frase em `OnlineSearchBinding.cpp:93` e `:118`. Proposta: trocar as três.
8. **“Letra encontrada no Letras”.** O nome acessível aprovado diz que a letra foi encontrada, mas `hasLyricsPage` só quer dizer que um link do Letras foi colado; a letra vem depois, com o download. Proposta: seguir o anexo aprovado e pedir confirmação ao mantenedor; alternativa: “A letra vem junto, do link do Letras”.
9. **Ícone do YouTube.** O mapa de ícones do spec não tem “Abrir no YouTube”; o mockup usa `youtube-logo`, um glifo de marca do Phosphor (MIT). Proposta: seguir o mockup. “Baixar” reusa `activity`, que já é o `download-simple`, em vez de um SVG repetido.
10. **Lista recriada a cada `changed()`.** O binding republica o `QVariantList` inteiro, e o `ListView` recria as linhas e volta ao topo (Foco 1). Proposta: um `ListModel` na página, sincronizado por id, sem mudar o binding.
11. **Campo de várias linhas.** O spec proíbe a tela de reimplementar o campo, e não há peça de várias linhas. Proposta: a peça `AuroraTextArea`. O mockup usa fonte monoespaçada, que não tem token: fica a fonte do corpo.
12. **Contraste.** `textSecondaryColor` sobre `hoverColor` dá 4,37:1 no tema claro: o subtítulo usa `textPrimaryColor` no hover, como a linha da Biblioteca. “Pedido” em `successColor` sobre `hoverColor` dá 4,55:1 e passa, com pouca folga.
13. **Ícone de “Pedido”.** O mockup usa `check`; a peça de retorno (`AuroraFeedback`) usa `check-circle`. Proposta: a peça, sem variante nova.
14. **Fixture M0.** Nenhum teste congelado toca a Buscar, e a página só abre no Aurora. O `SearchPanel` continua instanciado no fixture, oculto: os ids novos são conferidos com `rg`.
15. **Eyebrow.** O mockup diz “YouTube”; o catálogo diz “BUSCAR / YOUTUBE”, e o anexo não o troca. Proposta: manter.
16. **Guia de uso fora da fatia.** `docs/user-guide.md:150-152` ainda chama a Atividade de “Downloads”. Fica para a fatia 9.
