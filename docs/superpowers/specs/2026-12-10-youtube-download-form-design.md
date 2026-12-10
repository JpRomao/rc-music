# Formulário de download do YouTube

Aprovado pelo mantenedor em 2026-12-10 ("Pode fazer").

## O que muda

Na página **Buscar**, **Baixar** (no resultado e no menu dele) abre um formulário em vez de baixar na hora:

| Campo | Vem com | Obrigatório |
|---|---|---|
| Nome da música | o título do vídeo, sem sobras como "(Official Video)" | sim |
| Nome do artista | a parte antes do traço em "Artista - Música"; sem traço, o canal | sim |
| Nome do arquivo | `[música] - [artista]`, e acompanha os dois campos até ser editado | não (vazio volta ao padrão) |
| Playlist | "Nenhuma" e as playlists existentes | não |

- O palpite sai do título e do canal que a busca já devolveu. Não há segunda consulta ao YouTube.
- A música entra na playlist escolhida quando o download termina, mesmo que o programa tenha sido fechado no meio.
  Se a playlist foi apagada nesse meio tempo, a música fica só na biblioteca e na fila.
- **Baixar todos** (links colados) continua sem formulário e usa os valores automáticos.

## Como

- `YoutubeTrackName` (adapters): função pura título+canal → música+artista.
- `OnlineSearchBinding`: `downloadSuggestion(id)` e `download(id, música, artista, arquivo, playlist)`; emite
  `downloadAccepted(jobId, playlistId)` quando a admissão confirma o pedido.
- `DownloadPlaylists` (presentation): guarda job → playlist em `download-playlists.json` (v1, ao lado das
  playlists) e, quando o download entra na fila, pede `PlaylistsBinding::appendToPlaylist`. A escolha só sai do
  arquivo quando a playlist salva já contém a faixa, então repetir é seguro. Na abertura, os recibos da sessão
  reapresentam os downloads que terminaram sem chegar à playlist.
- "Tentar novamente" passa a escolha para o novo download.

## Alternativa descartada

Levar a playlist dentro do pedido (`YoutubeAudioItem`). O pedido é compartilhado com a extensão do navegador, o
checkpoint e a impressão digital da admissão; mudar os três formatos não traz nada que o job já não identifique.
