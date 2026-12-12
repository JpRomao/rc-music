# Playlists locais do RC Music

O recurso está implementado no Windows. Os [instaladores de `f8a593b`](windows-installer.md#setups-de-f8a593b) incluem adição direta, localização de arquivos, navegação por teclado e recuperação de salvamento ao sair. A aceitação nativa e instalada segue pendente.

O mantenedor colocou playlists nomeadas como próxima prioridade em FR-056/M6.6. O [ADR-0015](architecture/decisions/0015-named-playlists.md) registra o domínio puro, a persistência local e a composição do painel. Lite e Completa usam o mesmo recurso, independente da fila em reprodução.

## Criar e organizar

1. Abra **Playlists** no player e escolha **Nova playlist**, no cabeçalho, para criar uma lista vazia. Informe o nome e confirme **Salvar**.
2. Para copiar a fila que está no player, escolha **Salvar fila como playlist…**, também no cabeçalho, e informe o nome da nova lista. A fila e a música atual são preservadas.
3. Escolha uma playlist à esquerda e use **Adicionar arquivos…**, no cartão, para escolher faixas locais diretamente. Quando a fila tiver faixas, use **Adicionar faixas da fila**, no ⋯ do cartão, para copiá-las. As duas ações acrescentam as faixas na ordem recebida e permitem duplicatas.
4. Em cada faixa, use **↑** e **↓** para mudar a ordem, ou o ⋯ da faixa para **Mover para cima**, **Mover para baixo**, **Localizar arquivo…** e **Remover da playlist**. Se o arquivo mudou de lugar, a faixa mostra **Localizar**; escolha o novo caminho. A ação atualiza só a entrada selecionada e mantém sua posição e as duplicatas. A edição preserva a fila em reprodução e os arquivos de áudio.
5. Use **Renomear…**, no ⋯ do cartão, para alterar o nome da lista escolhida. **Excluir playlist…** pede confirmação do alvo; somente a playlist é removida.
6. Com uma playlist selecionada, a chave **Visível para a sala** define se ela é mostrada aos convidados de uma sala de escuta ([ADR-0022](architecture/decisions/0022-listening-room.md)), que podem pôr as músicas dela na fila da sala conforme as permissões (veja **Ouvir junto** no [guia do usuário](user-guide.md)). Toda playlist começa privada; a escolha é gravada como as demais edições.

Listas e entradas possuem IDs próprios: nomes iguais e faixas repetidas são permitidos. Nomes e paths são apresentados como texto simples. Trocar a seleção ou alterar o alvo de uma confirmação não deve redirecionar a ação para outra lista.

Cada lista é uma parada só do **Tab**. Use **↑** e **↓** para mover o foco; **Home** e **End** vão à primeira ou última linha, e na lista de faixas **Page Up** e **Page Down** avançam uma página. Na lista de playlists, **Enter** ou **Espaço** abre a lista em foco. A tecla **Menu** ou **Shift+F10** abre o ⋯ da linha em foco. A seleção usa o ID da ocorrência, inclusive quando a lista muda de ordem.

## Adicionar músicas à fila

Com o painel aberto, o leitor de tela anuncia mudanças de resultado, como a confirmação de ingresso, uma falha de gravação ou a confirmação após tentar salvar novamente. O foco fica no controle em uso. A suíte Qt Quick passou em 27 casos. Logs em `out/product/test-runs/playlist-announcements-20261111/`.

Escolha a lista desejada e clique em **Adicionar à fila**, no cartão ou no ⋯ dela. Suas faixas são acrescentadas ao fim da fila atual, na ordem salva, com novas ocorrências de fila. A ação preserva a seleção e a reprodução correntes. Para tocar, use **Tocar agora**: a playlist entra logo depois da faixa atual e começa pela primeira, com **Aleatório** sorteando as seguintes. Enter, o clique duplo e o menu de uma faixa tocam só ela, e **Adicionar à fila** da faixa continua indo para o fim da fila. Convidados de uma sala de escuta ficam sem essas ações.

### Tocar agora (camada de apresentação)

`PlaylistsBinding` oferece `playPlaylistNow`, `playEntryNow` e `enqueueEntry`, que a página das playlists usa nos gestos **Tocar agora** do cartão, do ⋯ e das faixas. Tocar agora insere os caminhos logo depois da faixa atual e começa a tocar a primeira faixa inserida que abrir, por `PlayerPresenter::playSourcesNow`; a playlist manda todos os caminhos, na ordem salva e com as duplicatas, e uma faixa manda só o dela. As três ações leem o catálogo confirmado e valem durante um salvamento. O convidado de uma sala continua recusado pelo presenter.

Limitação: a regra "a primeira que abre" só é observável com o backend de teste, que recusa o arquivo na hora. O backend real aceita a abertura de um arquivo ausente e falha depois, de forma assíncrona; nesse caso a primeira faixa é a que toca e a falha aparece como erro do player naquela faixa, sem pular para a seguinte. Nada aqui promete pular arquivos ausentes com o backend real.

Abrir uma playlist apenas mostra seu conteúdo. Salvar, editar, renomear ou excluir uma lista não inicia áudio, consulta remota ou download. A persistência da lista não depende da opção de restaurar a sessão do player.

### Capas e arquivos ausentes (camada de apresentação)

Cada item de `PlaylistsBinding::playlists()` traz `coverPaths`: até quatro caminhos distintos, na ordem da playlist, para o mosaico da capa. O valor segue o catálogo salvo e só muda depois do salvamento confirmado.

`LibraryBinding::recordForPath(path)` devolve `{recordId, title, artist, available}` do registro confirmado cujo caminho é exatamente `path` (mesma caixa e mesmo separador) ou um mapa vazio. Não faz E/S: usa o índice por caminho já montado, porque `library.changed` também dispara a cada mudança de filtro. Um arquivo que a Biblioteca não conhece conta como disponível para a página: só um registro conhecido e marcado como indisponível aparece como ausente.

## Salvamento e erros

O painel mostra a operação de salvamento e só publica a edição nas listas após o reconhecimento **Saved** do store. Enquanto há trabalho ativo, a operação de arquivos roda em um worker e novas edições ficam indisponíveis até sua conclusão; o áudio conserva seu fluxo normal.

O seletor de arquivos abre de forma assíncrona e vincula a seleção à playlist escolhida. Cancelar o diálogo, trocar o alvo ou iniciar a saída invalida a seleção pendente. Após a confirmação dos arquivos, o salvamento segue o mesmo fluxo das outras edições.

Na [composição Aurora nova](superpowers/specs/2026-11-15-aurora-shell-design.md), sair da página ou trocar seu binding também revoga o seletor/localizador pendente, inclusive se a resposta chegar depois e o owner anterior continuar vivo. Isso não descarta nem cancela uma gravação já aceita. O novo contrato foi exercitado no binding real com portas controladas; a interação física com o diálogo nativo e a jornada instalada continuam pendentes.

**Localizar arquivo…** abre um seletor de um único arquivo e vincula o resultado à entrada escolhida. O novo caminho só aparece após a confirmação do salvamento. Use **Adicionar à fila** para incluir as faixas com os caminhos atualizados.

Se o salvamento falhar, o aviso acima do cartão oferece **Tentar salvar novamente**, que submete a mesma edição. **Recarregar do disco**, no ⋯ do aviso, só substitui o catálogo exibido e descarta a edição pendente após uma leitura válida. Se a leitura falhar, a edição continua disponível em memória e o catálogo confirmado permanece visível com a seleção atual. Uma gravação sem confirmação pode já estar no disco e reaparecer após uma recarga bem-sucedida.

Para abrir mão da edição em memória, escolha **Descartar alterações…**, no ⋯ do aviso, e confirme. O descarte mantém os arquivos e a fila como estão. Use **Tentar carregar novamente** para voltar a editar a partir do catálogo no disco. Se havia uma saída em espera, escolha **Sair** novamente para encerrar.

Ao escolher **Sair** durante o salvamento ou a recarga de uma edição pendente, o app aguarda o resultado por até 2 segundos antes de iniciar o encerramento. Se a operação falhar ou o prazo acabar, o player reabre **Playlists** e conserva a edição em memória. Quando a falha já é conhecida, o painel abre imediatamente com foco em **Tentar salvar novamente**. Também é possível escolher **Recarregar do disco**, no ⋯ do aviso. Se a operação terminar depois do prazo, escolha **Sair** novamente quando quiser encerrar.

Quando não for possível carregar o catálogo, use **Tentar carregar novamente** depois de conferir a disponibilidade dos arquivos na pasta de configuração. Versão futura e dados inválidos são preservados; o app não grava uma lista vazia sobre esses documentos por consequência do erro.

## Arquivos e limites

A playlist escolhida no formulário de download fica em `download-playlists.json`, por job, até a música chegar; daí sai do arquivo. **Adicionar à playlist** na seleção da Atividade soma outras playlists ao mesmo job, sem trocar a do formulário. O arquivo guarda até 256 escolhas: o formulário tira a mais antiga para caber, e a seleção da Atividade não tira nenhuma: com pouco espaço, ela não adiciona nada e diz que não conseguiu. O catálogo usa `playlists.json`, `playlists.json.bak` e `playlists.json.lock`, na pasta de configuração do RC Music. Ele contém nomes, IDs, a visibilidade de cada lista (esquema versão 2; arquivos da versão 1 carregam como privados) e referências aos arquivos locais; o store não abre, altera ou apaga esses áudios. O backup conserva a versão anterior do primário válido e pode recuperar uma leitura quando o primário estiver inválido ou ausente. A leitura não repara os arquivos automaticamente.

| Limite | Valor |
|---|---:|
| Playlists no catálogo | 128 |
| Entradas somadas entre todas as listas | 10.000 |
| Nome de playlist | 256 bytes UTF-8 |
| Path de cada entrada | 32.768 unidades nativas |
| Payload de nomes e paths | 8 MiB |
| Documento JSON | 16 MiB |

Os IDs são strings decimais no JSON, preservando exatamente valores acima de `2^53`. A versão inicial recusa registros incompletos/malformados e excesso de limites, sem carregar um subconjunto silenciosamente. O lock é cooperativo e sem espera; uma instância ocupada ou um documento indisponível produz um resultado acionável para tentar novamente.

Importação/exportação M3U8 permanece uma evolução posterior. A primeira entrega usa as listas salvas do próprio app, sem banco de dados, conta ou rede.

## Evidência de implementação

Os recibos locais ficam em `out/product/test-runs/playlists-implementation-20261104/`. Os Reds foram observados antes das respectivas implementações: domínio 20 casos falhando; store 33 falhas e binding 9; painel sem a propriedade de composição; restart com filho recusando o fluxo ainda ausente. Regressões adicionais cobriram leitura de fila com exceção/saída reentrante, papéis acessíveis dos diálogos e confirmação da adição à fila quando um observador falha depois do commit. Essa última falha não pode induzir o chamador a repetir uma adição já efetivada.

| Check final do recorte | Resultado |
|---|---|
| Domínio puro | 20 casos, 228 assertions |
| Store / binding Qt | 35 / 15 casos, incluindo inicialização e encerramento do Qt Test |
| Painel Quick isolado / suíte Quick | 16 / 319 casos |
| Restart de playlists | 3 casos Qt Test; gravação e leitura em dois processos distintos |
| Presenter / importação durável | 306 / 79 casos |
| Codecs compartilhados de download / navegador | 188 / 68 casos |
| Core Release sem Qt, no Windows | 274/274 CTest |
| Builds Release Lite ON, Lite OFF e Completa OFF | Passaram; as duas composições OFF expõem zero testes |
| `all_qmllint` | Passou sem avisos |
| Formato | 17 C++ alterados e todos os 69 QML; comparação normalizada da saída de `qmlformat`, sem `--check` |
| Documentação / rastreabilidade | 90 Markdown, 86 requisitos, 17 checks e 82 etapas; 489 referências válidas |

A regressão inicial passou 286/287 CTest; a única falha era um clique do teste Quick antes do polimento do layout. O harness passou a aguardar visibilidade/polimento e a verificar a separação dos botões, mantendo o clique real. A seleção final Quick + restart passou 2/2 CTest e os cinco alvos de presenter/importação/restart de preferências, sessão e startup passaram 5/5 após a última correção. Essas seleções complementam a regressão inicial; não são uma nova execução integral de toda a suíte.

O teste de restart preserva nomes Unicode, IDs, ordem, duplicatas e hashes de todos os arquivos no diretório entre a leitura e seu encerramento. Os testes usam portas falsas e diretórios temporários próprios, sem depender de músicas pessoais. O grafo do aplicativo inclui domínio/store/binding/painel nas duas edições; o navegador permanece exclusivo da Completa, e fontes de teste, Registry e WFP não entram nesses grafos de produção.

Não houve instalação, registro no host, uso de perfis AppContainer, benchmark ou alteração de dados pessoais. Os seis arquivos AppContainer em andamento e os cinco artefatos congelados anteriores foram preservados. Os instaladores existentes não foram regenerados neste incremento. FR-056/M6.6 continua **em andamento** até a aceitação nativa e empacotada; estes checks não encerram acessibilidade nativa, Linux, durabilidade após perda de energia nem os gates globais do plano.

### Adição direta de arquivos — 2026-11-10

O Red do painel teve **14 passagens e 4 falhas** pela ausência do botão. O Red do binding falhou ao compilar pela ausência da porta na composição e das operações de seleção. Após a implementação, o build Windows Release do player e `all_qmllint` passaram. A seleção final passou **4/4 CTest**, com **358 casos Quick**, **17 do binding**, **4 de restart** e **35 do store**. O caso de restart abre um catálogo salvo em outro processo e confere Unicode, ordem, IDs e duplicatas com zero leituras ou alterações da fila. Os logs estão em `out/product/test-runs/playlist-direct-files-20261110/`. A validação automatizada usa um seletor falso e mantém pendentes a interação com o diálogo nativo e a aceitação instalada.

### Localização de arquivo na playlist

O Red confirmou a ausência da substituição no núcleo, no binding, no restart e no painel. O fechamento passou **307 casos do núcleo**, **4/4 CTest selecionados com 66 casos Qt**, **19 casos Quick**, build Release e `all_qmllint`. A regressão de symlink do núcleo registrou a limitação de permissões deste Windows. Um segundo processo leu o novo caminho Unicode do catálogo real com os mesmos IDs e ordem. Os hashes das três fixtures de áudio foram preservados e a fila ficou intacta. O diálogo foi simulado nessa jornada. Logs em `out/product/test-runs/playlist-locate-20261111/`.

### Navegação por teclado

O teste Quick do painel reproduziu a falha de **End** na versão anterior. A regressão agora navega até listas e faixas fora da área visível, reordena as entradas entre o movimento do foco e a seleção e verifica o ID enviado à ação **Mover para cima**. A reprodução, o volume e a fila conservam o estado durante a navegação. O painel passou **20 casos Qt Quick**, além do build Release e lint QML. Logs em `out/product/test-runs/playlist-keyboard-lidarr-results-20261111/`.

O teste de cópia da fila reproduziu o botão ativo com a fila vazia. O painel passou **20 casos Qt Quick**, incluindo a transição de fila vazia para preenchida e de volta a vazia. Logs em `out/product/test-runs/lidarr-auth-recovery-20261111/quick-registered-playlists.log`.

### Recuperação ao sair

No Red, três regressões do presenter e três do painel falharam porque a saída avançava antes da confirmação da gravação. O Green verificou a falha já conhecida, a falha durante a espera, a saída após salvamento confirmado e o vencimento do prazo sem encerrar o app após um resultado tardio. O teste do painel conserva a faixa em reprodução e confirma o foco e a ação por teclado em **Tentar salvar**. Os checks passaram **3/3 CTest**, com **313 casos do presenter**, **19 do binding** e **388 Quick**. O build Release do player, o lint QML e a inspeção do grafo de produção também passaram. Logs em `out/product/test-runs/playlist-exit-20261111/`. A jornada instalada e a validação com leitor de tela permanecem pendentes.

### Recarga após falha de salvamento

Quatro regressões reproduziram o descarte prematuro da edição no início da leitura. O binding agora mantém o catálogo confirmado, a seleção e a edição enquanto a recarga está ativa. Uma leitura indisponível, inválida ou de versão futura conserva a edição e mantém disponível a tentativa explícita de salvar. A recarga válida substitui o catálogo e encerra a edição pendente. Passaram **22 casos Qt** do binding e o build Release Windows. Logs em `out/product/test-runs/playlist-reload-20261111/`. Esta correção está no build local posterior aos setups de `f8a593b`.

### Descarte de edição pendente

Os Reds reproduziram a ausência da ação no binding e no painel e a saída automática quando a edição era removida entre duas consultas do presenter. O Green passou **24 casos do binding, 314 do presenter e 26 do painel Qt Quick**, incluindo confirmação, Escape, recusa durante operação ativa e descarte sem acesso ao catálogo ou à fila. A regressão do presenter exige um novo **Sair**, mesmo quando o descarte acontece antes da próxima consulta. O build Release Windows e o lint QML passaram. Logs em `out/product/test-runs/playlist-discard-20261111/`. A correção está no build local posterior aos setups de `f8a593b`.
