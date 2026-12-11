# Editar informações das músicas

Aprovado pelo mantenedor em 2026-12-11 ("Faça com que seja possível editar as informações (artista, nome da música,
etc.) de músicas já baixadas ou baixando"; desenho aprovado com "Pode fazer").

## O que muda

Um diálogo **Editar informações** com nome, artista, álbum, ano e faixa, aberto por **Editar informações…** no menu ⋯
da biblioteca, da fila, das playlists e da Atividade, e na tela de detalhes.

- **Música já baixada:** a mudança é gravada no próprio MP3. O nome do arquivo não muda.
- **Música baixando:** a edição fica guardada com o download, mesmo que o app seja fechado, e vale assim que o MP3
  entra na fila.
- **Música tocando:** o nome novo aparece na hora; o arquivo é gravado quando a música sair do player.
- **Fora do escopo:** capa, várias músicas de uma vez e arquivos que não são MP3.

Qualquer MP3 da biblioteca pode ser editado, inclusive os que não vieram de um download.

## Como

1. **Gravação segura** (`Mp3TagWriter`). Copia o MP3 para um arquivo temporário na mesma pasta, altera só os campos
   que mudaram (a capa, a letra e os outros dados ficam), confere a cópia e só então a troca pelo original. A
   conferência relê as informações e compara, byte a byte, o áudio da cópia com o do original. Qualquer falha apaga a
   cópia e deixa o original como estava.
2. **Edições pendentes** (`SongEdits`, `song-edits.json` na pasta de configuração). Guarda o que ainda não foi
   gravado no arquivo e as edições dos downloads da lista. Uma gravação por vez, fora da thread da interface. Espera
   enquanto a música está aberta no player ou a sala de escuta está ativa; arquivo em uso ou fora do lugar continua
   pendente; arquivo protegido ou inválido desiste e avisa. Ao sair, depois que o player solta o arquivo, tenta gravar
   o que faltou.
3. **Nome na hora** (`EditedMetadataExtractor`). Todo leitor de informações do app passa por ele, que põe a edição
   pendente por cima do que está no arquivo. A biblioteca, o player e a fila só precisam ler de novo.
4. **Fila.** As linhas passam a usar o nome que a biblioteca conhece. Antes, uma música ainda não tocada mostrava o
   nome do arquivo, e a edição sumiria da fila ao reabrir o app.
5. **Downloads.** A edição de um download em andamento fica ligada ao ID dele, acompanha "Tentar novamente" e passa
   para o arquivo quando o MP3 entra na fila. O cartão da Atividade mostra o nome editado.

## Alternativas descartadas

- **Guardar os nomes só no app.** Não apareceriam em outros players e se perderiam com o arquivo copiado.
- **Alterar o MP3 direto, sem cópia.** Uma queda de energia no meio estragaria a música.
- **Mudar o título dentro do pedido de download.** O pedido tem impressão digital, usada para reconhecer reenvios.
- **Interromper a música para gravar.** O áudio falharia a cada edição.
