# Selecionar várias músicas na Biblioteca e na Atividade

Aprovado pelo mantenedor em 2026-12-12 ("Pode seguir"), sobre a proposta da conversa.

## Por quê

O pedido: "selecionar vários na biblioteca e realizar ação com os selecionados (remover da biblioteca por exemplo)"
e, na Atividade, "selecionar vários e editar todos de uma vez (colocar o mesmo artista ou playlist, nome e nome de
arquivo não devem poder) ou remover". Leitura nossa: organizar muitas músicas de uma vez, como as várias versões
baixadas da mesma faixa, sem abrir o menu de cada uma.

## Metas

- **Biblioteca:** marcar várias faixas e, de uma vez, adicioná-las à fila, adicioná-las a uma playlist (existente ou
  nova), editar as informações ou removê-las da biblioteca.
- **Atividade:** a seleção que já existe passa a oferecer também editar as informações e adicionar a uma playlist.
- **Edição de várias:** só Artista, Álbum e Ano. Nome e número da faixa não aparecem; o nome do arquivo nunca muda.

## Fora do escopo

- **Arquivar os selecionados.** Na Atividade, remover e arquivar dão quase no mesmo para quem usa; fica só
  **Remover…**. "Arquivar encerrados" continua como está.
- Seleção na Fila, nas Playlists e no Início.
- Tocar agora várias de uma vez e localizar arquivos em lote.

## Não pode acontecer

- Uma ação atingir faixas que não estão marcadas, ou faixas que o filtro escondeu depois de marcadas.
- A edição de várias mudar um campo que a pessoa não mexeu.
- Remover da biblioteca apagar arquivos, ou mexer na fila, nas playlists ou no que está tocando.

## Como fica

### Biblioteca

- **Selecionar**, no cabeçalho ao lado de Capas/Lista, liga a seleção. Cada linha (e cada capa) ganha uma caixa.
  Ctrl+clique marca uma faixa e já liga a seleção; Shift+clique marca do último marcado até ali. No teclado,
  Espaço marca a faixa atual enquanto a seleção está ligada. Esc, **Cancelar** ou sair da página desligam.
- A barra mostra "3 selecionadas · Selecionar tudo · Adicionar à fila · Adicionar à playlist · Editar
  informações… · Remover da biblioteca… · Cancelar". **Selecionar tudo** marca só o que o filtro mostra.
- Mudar o filtro tira a marca do que deixou de aparecer. Uma faixa que sai da biblioteca perde a marca.
- **Adicionar à fila:** todas no fim da fila, na ordem da lista.
- **Adicionar à playlist:** o mesmo submenu do menu da faixa, com as playlists e **Nova playlist…**; entram todas
  numa só gravação.
- **Remover da biblioteca…:** pergunta uma vez ("Remover 3 faixas da biblioteca?"), com o mesmo aviso de hoje, e
  remove numa só gravação. A seleção termina depois.
- **Editar informações…:** abre a edição de várias (abaixo). Fica desligado, com o motivo, quando nenhuma marcada é
  MP3.
- Clique e duplo clique continuam tocando quando a seleção está desligada. Com ela ligada, o clique marca.

### Atividade

- A seleção passa a marcar qualquer download que o filtro mostra e que tenha música (encerrado, baixando ou na
  fila), além dos que podem sair da lista. Os outros continuam dizendo o motivo.
- A barra ganha **Editar informações…** e **Adicionar à playlist**, ao lado de **Remover…**.
  - Cada ação vale para os marcados a que ela se aplica; o botão fica desligado quando não se aplica a nenhum.
    **Remover…** já diz no diálogo quantos saem.
  - **Adicionar à playlist** oferece as playlists existentes. Um download pronto entra na playlist já; um que
    ainda está baixando entra quando chegar, como a playlist de destino do formulário. **Nova playlist…** não
    aparece na Atividade (decisão nossa: a playlist nova precisaria existir antes de os downloads chegarem).
  - **Editar informações…** usa a mesma edição de várias. Um download ainda baixando guarda a edição para o
    arquivo que vai chegar, como já acontece com um só.

### Edição de várias

- Título "Editar 3 músicas". Campos Artista, Álbum e Ano.
- Cada campo começa com o valor comum. Quando as músicas têm valores diferentes, começa vazio com "Vários" como
  dica.
- Só muda o campo que a pessoa mexeu. Mexer e deixar vazio apaga aquele campo em todas.
- As mesmas regras de hoje: texto longo demais e ano fora de 1 a 9999 são recusados, e o campo diz o motivo.
- Músicas que não são MP3 ficam como estão; um aviso diz quantas. O que não couber nas edições pendentes (512)
  também é avisado.

## Como (decisões técnicas, nossas)

1. **`LibraryBinding`** ganha versões em lista: `enqueueMany`, `addManyToPlaylist`, `addManyToNewPlaylist` e
   `removeMany`, cada uma numa só chamada ao apêndice, ao criador ou à gravação.
2. **`SongEditBinding`** ganha `editMany(files, jobIds)`, que lê as informações num worker e abre o formulário com
   os valores comuns e o que varia, e `saveMany(fields)`, que recebe só os campos mexidos.
3. **Atividade:** um ponto de entrada para a playlist dos downloads (`DownloadPlaylists::choose` para os que não
   chegaram, `PlaylistsBinding::appendToPlaylist` para os prontos), exposto ao QML pelo binding dos downloads.
4. **QML:** `LibrarySelection.qml` no molde de `DownloadSelection.qml`; a seleção da Atividade passa a guardar
   quais ações cada marca aceita; um diálogo `SongEditManyDialog.qml` com textos em `SongEditText.qml`.
5. Testes: Catch2/Qt Test para os bindings, Quick tests para seleção, barra e diálogo; guia do usuário e
   `docs/ui-tests.md` atualizados.

## Alternativas descartadas

- **Editar todos os campos na edição de várias.** Nome e número da faixa iguais em várias músicas não fazem
  sentido, e o pedido os exclui.
- **Uma barra de ações fixa, sem modo de seleção.** Ocuparia espaço o tempo todo numa página que é para tocar.
- **Ações só para todos os marcados aceitarem.** "Selecionar tudo" numa Atividade misturada deixaria tudo
  desligado.
