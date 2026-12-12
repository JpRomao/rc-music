# Seleção de várias músicas — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Marcar várias faixas na Biblioteca e vários downloads na Atividade e agir sobre todos de uma vez.

**Architecture:** Versões em lista das ações que já existem (`LibraryBinding`, `SongEditBinding`, `DownloadPlaylists`),
expostas ao QML; seleção em QML no molde de `DownloadSelection.qml`; um diálogo de edição de várias.

**Tech Stack:** C++20, Qt 6.11 Quick, Qt Test, Quick Test, CMake/Ninja.

**Spec:** `docs/superpowers/specs/2026-12-12-multi-select-design.md`

## Global Constraints

- Textos visíveis em `*Text.qml`, com `qsTr`, em português; nada visível fora dos catálogos (`rc_music.ui.contract`).
- Invocáveis do `PlayerPresenter` retornam `bool` (`rc_music.ui.presenter`); os novos ficam fora dele.
- Edição de várias: só Artista, Álbum e Ano; "Vários" como dica quando os valores diferem; só muda campo mexido.
- Remover da biblioteca nunca apaga arquivo nem mexe na fila, nas playlists ou no que toca.
- Ação só atinge o que está marcado e visível no filtro.
- Builds e testes: `out/product/h/mk.ps1 <alvo>` e `out/product/h/ct.ps1 <filtro>`; validação final
  `scripts/develop.ps1 validate -BuildDirectory out/product/validate-yt -Jobs 6`.

## Review Focus

- Filtro muda com faixas marcadas: as escondidas perdem a marca antes de qualquer ação (Task 4, teste de filtro).
- Seleção com faixa que sai da biblioteca por outro caminho (Lixeira, outra janela): a marca some (Task 4).
- Edição de várias com uma faixa que não é MP3 no meio: as outras mudam, o aviso diz quantas ficaram (Task 2).
- Campo mexido e deixado vazio apaga em todas; campo não mexido fica intacto mesmo com valores diferentes (Task 2).
- Atividade com marcados mistos (baixando + encerrado + com erro): cada botão age só nos que se aplicam (Task 6).

---

### Task 1: Ações em lista na `LibraryBinding`

**Files:** Modify `src/presentation/LibraryBinding.hpp`, `src/presentation/LibraryBinding.cpp`; Test
`tests/qt/LibraryBindingTests.cpp`.

**Interfaces — Produces:**
- `Q_INVOKABLE bool enqueueMany(const QStringList& record_ids)` — um só `appender` com os caminhos, na ordem dada.
- `Q_INVOKABLE bool addManyToPlaylist(const QStringList& record_ids, const QString& playlist_id)`
- `Q_INVOKABLE bool addManyToNewPlaylist(const QStringList& record_ids, const QString& name)`
- `Q_INVOKABLE bool removeMany(const QStringList& record_ids)` — uma gravação; `false` se nenhum saiu.
- `Q_INVOKABLE QStringList recordPaths(const QStringList& record_ids) const` — caminhos dos conhecidos, na ordem.
- IDs desconhecidos são ignorados; lista sem nenhum conhecido devolve `false` sem chamar nada.

- [ ] Testes: `manyRecordsGoToTheQueueInOneCall` (um apêndice com 2 caminhos na ordem), `manyRecordsGoToAPlaylist`,
  `manyRecordsMakeANewPlaylist`, `manyRecordsLeaveInOneSave` (uma gravação; arquivos e fila intocados),
  `unknownRecordsAreSkippedAndNothingIsCalledForNone`. Rodar e ver falhar (não compila).
- [ ] Implementar reaproveitando `recordId`/`confirmed.find` das versões de um só.
- [ ] Verde: `ct.ps1 "LibraryBinding"`. Commit `feat: age em várias faixas da biblioteca de uma vez`.

### Task 2: Edição de várias na `SongEditBinding`

**Files:** Modify `src/presentation/SongEditBinding.hpp/.cpp`; Test `tests/qt/SongEditBindingTests.cpp`.

**Interfaces — Produces:**
- `Q_INVOKABLE void editMany(const QStringList& files, const QStringList& job_ids)` — lê as tags dos arquivos MP3
  num worker (os não MP3 são contados e ignorados); downloads sem arquivo usam título/artista do download e a
  edição guardada. Responde com `openedMany()`.
- Propriedades (NOTIFY `openedMany`): `int manyCount` (músicas editáveis), `int manySkipped` (não MP3),
  `QString manyArtist`, `manyAlbum`, `manyYear` (o valor comum ou vazio), `bool artistVaries`, `albumVaries`,
  `yearVaries`.
- `Q_INVOKABLE QStringList saveMany(const QVariantMap& fields)` — chaves só entre `artist`, `album`, `year`, só as
  mexidas; devolve os campos inválidos (como `save`); aplica `SongEdits::editSong` por arquivo e `editDownload` por
  job; arquivo que vem de download também atualiza o nome mostrado do download, como em `save`. Falha de espaço →
  `problem` "Algumas músicas não puderam ser guardadas. Tente de novo mais tarde.".

- [ ] Testes: `editManyShowsWhatIsCommonAndWhatVaries` (dois MP3 com mesmo artista e álbuns diferentes →
  `manyArtist` comum, `albumVaries` true), `saveManyChangesOnlyTheTouchedField` (só `artist` muda; álbum de cada um
  intacto), `anEmptiedFieldClearsItInAll`, `aFileThatIsNotMp3IsLeftAsItWas` (`manySkipped == 1`, edição só no MP3),
  `aDownloadStillComingKeepsTheEditForItsFile`, `anInvalidYearIsRefusedForAll` (`saveMany({year:"0"}) == {"year"}`,
  nada guardado). Ver falhar.
- [ ] Implementar; leitura como `editFile`, uma tarefa só para todos os arquivos; `abandonReading` vale para ela.
- [ ] Verde: `ct.ps1 "SongEditBinding|song-edits"`. Commit `feat: edita várias músicas de uma vez`.

### Task 3: Playlist para vários downloads

**Files:** Modify `src/presentation/DownloadPlaylists.hpp/.cpp`, `src/presentation/DownloadApplicationBinding.hpp/.cpp`,
`src/app/main.cpp`; Test `tests/qt/DownloadPlaylistsTests.cpp`, `tests/ui/qtest/DownloadApplicationBindingTests.cpp`.

**Interfaces — Produces:**
- `bool DownloadPlaylists::add(const QString& playlist_id, const std::vector<DownloadSong>& songs)` — os
  `confirmed` vão num só `appendToPlaylist`; os outros viram `choose(job, playlist)`. `false` se nada entrou.
- `DownloadApplicationBinding`: `using PlaylistAdder = std::function<bool(const QString& playlist_id,
  std::vector<DownloadSong>)>`, `void setPlaylistAdder(PlaylistAdder)`,
  `Q_INVOKABLE bool addToPlaylist(const QStringList& job_ids, const QString& playlist_id)` (só os jobs que têm
  música: `DownloadService::songs()` filtrado pelos IDs); `Q_INVOKABLE QStringList songJobs(const QStringList&
  job_ids) const` — os que têm música (para a tela saber a que se aplica).
- `main.cpp` liga o adder a `download_playlists->add`.

- [ ] Testes: `readyFilesJoinAtOnceAndTheRestWhenTheyArrive` (DownloadPlaylists), `onlyDownloadsWithASongGoTo
  APlaylist` (binding: job com falha fica de fora, adder recebe 2). Ver falhar.
- [ ] Implementar. Verde: `ct.ps1 "DownloadPlaylists|download-binding"`. Commit `feat: põe vários downloads numa playlist`.

### Task 4: Seleção na Biblioteca

**Files:** Create `src/ui/qml/LibrarySelection.qml`; Modify `src/ui/qml/LibraryPanel.qml`,
`src/ui/qml/LibraryTrackActions.qml`, `src/ui/qml/AuroraTrackRow.qml`, `src/ui/qml/AuroraTrackCard.qml`,
`src/ui/qml/LibraryText.qml`, `cmake/RcMusicUi.cmake` (registro do QML novo), `src/ui/translations/*.ts` se o
projeto exigir; Test `tests/ui/quick/tst_library.qml`; Docs `docs/user-guide.md`, `docs/ui-tests.md`.

**Interfaces:**
- Consumes: Task 1.
- `LibrarySelection` (QtObject): `required property var model`; `active`, `marked: []`, `visibleIds: []`;
  `begin()`, `end()`, `toggle(id)`, `extendTo(id)` (Shift: do último marcado até `id`, na ordem visível),
  `markAll()`, `refresh()` (marca só o que o modelo mostra).
- `AuroraTrackRow`/`AuroraTrackCard`: `property bool selecting`, `property bool marked`; com `selecting`, clique
  pede `toggleRequested(modifiers)`; caixa visível; `Accessible.role` CheckBox e `checked`.
- Textos novos em `LibraryText.qml`: `select` "Selecionar", `selectAll` "Selecionar tudo", `cancelSelection`
  "Cancelar", `markedCount(n)` "%n selecionada(s)", `removeManyTitle(n)` "Remover %n faixa(s) da biblioteca?",
  `removedMany(n)`, `enqueuedMany(n)` "%n faixa(s) foram para o fim da fila.", `addedManyToPlaylist(n, nome)`,
  `editNoMp3` "Só músicas em MP3 podem ter as informações editadas.".

- [ ] Testes Quick: `test_selectButtonMarksRows`, `test_ctrlClickStartsSelection`, `test_shiftClickMarksARange`,
  `test_filterDropsHiddenMarks`, `test_selectAllMarksOnlyVisible`, `test_removeManyAsksOnceAndCallsRemoveMany`,
  `test_enqueueManyKeepsListOrder`, `test_playlistSubmenuAddsAll`, `test_escapeEndsSelection`,
  `test_clickPlaysOnlyWithoutSelection`. Fakes ganham os métodos da Task 1. Ver falhar.
- [ ] Implementar. Verde: `ct.ps1 "tst_library|contract"`. Atualizar guia e ui-tests. Commit
  `feat: seleciona várias faixas na biblioteca`.

### Task 5: Diálogo "Editar N músicas"

**Files:** Create `src/ui/qml/SongEditManyDialog.qml`; Modify `src/ui/qml/SongEditText.qml`, `LibraryPanel.qml`
(botão da barra), `cmake/RcMusicUi.cmake`; Test `tests/ui/quick/tst_song_edit.qml`.

**Interfaces:** Consumes Task 2 e Task 4. Textos: `manyTitle(n)` "Editar %n música(s)", `varies` "Vários",
`skipped(n)` "%n música(s) não são MP3 e ficaram como estavam.".

- [ ] Testes: `test_manyOpensWithCommonValuesAndVariesHint`, `test_manySavesOnlyTouchedFields` (fake recebe só
  `{artist}`), `test_manyShowsFieldErrors`, `test_manyEscapeChangesNothing`, `test_manyTellsAboutSkipped`. Ver falhar.
- [ ] Implementar. Verde: `ct.ps1 "tst_song_edit|contract"`. Commit `feat: diálogo para editar várias músicas`.

### Task 6: Atividade — editar e playlist nos selecionados

**Files:** Modify `src/ui/qml/DownloadSelection.qml`, `DownloadsAuroraContent.qml`, `DownloadsPanel.qml`,
`DownloadCard.qml`, `DownloadText.qml`; Test `tests/ui/quick/tst_downloads.qml`; Docs `docs/user-guide.md`,
`docs/ui-tests.md`.

**Interfaces:** Consumes Tasks 2, 3, 5.
- `DownloadSelection`: as linhas ganham o papel `hasSong` (já calculável no QML pelo estado: `leavesSong` igual ao
  modelo — usar `downloads.songJobs` da Task 3 para a decisão final); `markable` = `canRemove || hasSong`;
  `removableMarked`, `songMarked` (subconjuntos dos marcados).
- Barra: **Editar informações…** (desligado sem `songMarked`), **Adicionar à playlist** (submenu de playlists
  existentes, sem "Nova playlist…"), **Remover…** (só `removableMarked`, contagem no diálogo).

- [ ] Testes: `test_selectionMarksDownloadsWithASong`, `test_mixedSelectionActsOnWhatApplies` (Remover recebe só os
  removíveis; playlist só os com música), `test_editManyFromActivity` (abre `editMany([], jobs)`),
  `test_noNewPlaylistInActivity`. Ver falhar.
- [ ] Implementar. Verde: `ct.ps1 "tst_downloads|contract"`. Atualizar docs. Commit
  `feat: edita e põe na playlist os downloads selecionados`.

### Task 7: Validação e entrega

- [ ] `scripts/develop.ps1 validate -BuildDirectory out/product/validate-yt -Jobs 6` verde.
- [ ] Revisão do branch inteiro por um revisor independente; corrigir o que for confirmado.
- [ ] Push (`main` por fast-forward e o branch), instalador gerado.
