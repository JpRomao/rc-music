# Estado do projeto — RC Music

**Revisado em:** 2026-12-08.

Este arquivo é um índice do estado vigente, não um diário de desenvolvimento. A sequência de trabalho e as evidências de cada incremento ficam na [seção 17 do plano](development-plan.md#17-próxima-sequência-segura). Relatos históricos não substituem esse checkpoint. Requisitos e decisões continuam nas suas fontes de verdade, conforme [agents.md](../agents.md).

## 1. Estado vigente

- **Stack aceita:** C++20, Qt Quick/QML, Qt Multimedia/FFmpeg e TagLib, conforme [ADR-0005](architecture/decisions/0005-windows-product-stack.md). Rust/Tauri e A/B não são pré-requisitos do produto Windows.
- **Unidade de produto existente:** núcleo, aplicação gráfica, testes e receitas Windows estão na raiz. Não é necessário promover novamente o experimento ou reimplementar o player. Consulte o [build desktop](desktop-build.md), o [núcleo independente](core-build.md) e os [comandos locais](development-commands.md).
- **Identidade preservada:** RC Music é o nome aceito; identificadores e dados locais `MusicPlayer` permanecem conforme [ADR-0004](architecture/decisions/0004-rc-music-identity.md).
- **Prontidão:** implementação, teste automatizado, validação nativa, instalação e aprovação de distribuição são estados distintos. M1 e a release 0.1 continuam abertos pelos seus gates residuais; isso não torna ausentes as funcionalidades já implementadas.
- **Decisão vigente:** [ADR-0018](architecture/decisions/0018-aurora-and-lidarr-removal.md): retirada integral do Lidarr e migração incremental para Aurora. Após a fundação, foram implementadas páginas integradas de playlists/atividade/preferências, cabeçalho, destaque horizontal, prateleira da fila real e player persistente compacto; [resultado, evidências e limites](delivery/aurora-native-pages-20261115.md). As 14 fatias do redesenho estão em `main` e o mantenedor fez o aceite visual em 2026-12-09. Ele decidiu gerar o instalador antes da passada de acessibilidade, que segue aberta.

| Área | Implementação existente | Aceitação ainda separada |
| --- | --- | --- |
| Player local | Reprodução, fila, seek, metadados/capas, temas, preferências, sessão pausada, bandeja e integrações Windows. [Manual](user-guide.md) | Jornadas nativas/empacotadas, acessibilidade final e cenários físicos aplicáveis. |
| Organização e letras | Playlists persistentes, LRC local, consulta explícita ao LRCLIB e versões de letras. [Playlists](playlists.md) · [Versões](lyrics-variants.md) | Aceitação nativa e cobertura de provedores; Letras.mus.br automático não está qualificado. |
| Lidarr | Retirado do escopo do aplicativo. FR-055 permanece **fora de escopo**, em R1.11; [histórico preservado](lidarr-integration.md). | Não há aceitação autenticada ou download real a continuar. Reintrodução exige nova decisão; servidores e dados pessoais ficam intactos. |
| Extensões Chromium | Clientes MV3 principal e YouTube, identidades/canais separados, seleção explícita e reenvio consentido após incerteza. [Principal](browser-extension.md) · [YouTube](youtube-audio-and-lyrics.md) | Instalação e jornada real no Brave; detecção não comprova aquisição. |
| Ponte e aquisição | Hosts Native Messaging, IPC, admissão durável, workers, conversão, publicação, recuperação e importação sem autoplay existem em composição opcional. [Bootstrap](player-downloads-bootstrap.md) · [Jobs](download-jobs.md) | Ativação instalada coerente, qualificação de isolamento e aquisição pública. Fixtures não comprovam esses gates. |
| Edições e pacotes | Lite sem engine interna, Completa com navegação WebView2 experimental e setups privados de ambas já gerados. [ADR-0006](architecture/decisions/0006-browser-editions-and-extensions.md) · [Instalador](windows-installer.md) | Navegação real, instalação/upgrade/uninstall, assinatura e distribuição. O guia do instalador identifica os candidatos atuais e seus checks. |

## 2. Prioridade atual: páginas e composição musical Aurora

As páginas nativas foram consolidadas em `26e2f0e`, a composição editorial em `86e37c6` e os consumidores/validador em `ab002ae`. A revisão independente retornou com correções; os três Important de seleção tardia/foco/virtualização foram corrigidos em `6dba923`, com Red→Green e nova integração agrupada. Dois Minor de apresentação/seleção continuam explícitos. Builds, testes, revisão e seis capturas Qt atuais estão no [relatório desta frente](delivery/aurora-native-pages-20261115.md). Não é conclusão das onze fases nem aceite visual humano.

A fatia 1 da paridade visual adicionou ao contrato os tokens Seleção, Hover e Divisória, a escala tipográfica e os breakpoints nomeados, e corrigiu o item selecionado da lateral, que no tema claro tinha a mesma cor do fundo. Detalhes no [mapeamento nativo da spec](superpowers/specs/2026-11-15-aurora-shell-design.md#tokens-da-referência-aceita). Decisões de 2026-11-16 no [ADR-0019](architecture/decisions/0019-internal-search-library-and-extension-retirement.md): busca online pelo próprio yt-dlp, biblioteca permanente aprovada (abre em Lista) e retirada da extensão quando o app cobrir buscar, baixar e importar. Na revisão do mesmo dia, a extensão ficou: será usada mais adiante para mídias fora do YouTube e do Letras. A fatia 2 trocou os glifos Unicode e o emoji da lateral, do botão de tema e do player por ícones de linha tingidos pelo tema e acrescentou a marca de três barras ([detalhes na spec](superpowers/specs/2026-11-15-aurora-shell-design.md#tokens-da-referência-aceita)). A fatia 3 deu ao player o transporte discreto do protótipo, com Letras, Fila e volume com porcentagem, e limitou o rodapé a 120 px. A fatia 4 deu às páginas o cabeçalho editorial e o breadcrumb, tirou o cartão e renomeou Downloads e Preferências para Atividade e Configurações. A fatia 5 transformou a fila e o leitor de letras em gavetas laterais sobre a tela inicial esmaecida. A fatia 6 deu a Playlists a lista de escolha discreta com cabeçalho de detalhe e a Configurações o índice de seções com títulos. A fatia 7 deixou a Atividade como lista sem cartões, com barra de progresso fina, e extraiu as confirmações para um componente comum. A fatia 8 deu à gaveta da fila o cabeçalho, os ícones e as linhas do protótipo; com ela, as oito fatias visuais planejadas estão concluídas. A trilha de robustez de downloads (2026-11-16) passou a:
- ignorar headers desconhecidos do resolvedor;
- separar a recusa da fonte (HTTP 401/403) do bloqueio do próprio app;
- baixar o áudio do YouTube em blocos com `Range`, retomando do último byte;
- resolver o vídeo de novo após uma recusa;
- aceitar Opus/WebM quando não houver AAC;
- trocar os hashes compilados do runtime YouTube por um manifesto assinado ([ADR-0020](architecture/decisions/0020-signed-youtube-runtime-manifest.md)).

Ficam pendentes nessa trilha: reconstruir o runtime do extractor (o seletor Opus só vale depois dele), integrar o modo assinado ao instalador e validar um download real no app. A biblioteca permanente do [ADR-0019](architecture/decisions/0019-internal-search-library-and-extension-retirement.md) já está no app:
- `library.json` com registro por caminho exato;
- ingresso local e downloads entram nela, sem ressuscitar remoções;
- página Biblioteca em Lista, com Capas (arte embutida lida sob demanda) como alternativa;
- Atividade dizendo se cada MP3 está pronto, na fila e na biblioteca;
- busca local sem acento e tags lidas em segundo plano;
- localizar arquivo, adicionar à fila e à playlist, e remover só o registro.

A busca online pelo próprio yt-dlp (L5) também está no código: página Buscar com até 12 vídeos por consulta, só metadados, Abrir no YouTube para conferir no navegador e Baixar enviando um pedido comum por ID. Ela usa o mesmo runtime verificado dos downloads e só aparece com o componente YouTube ativo.

O plano está em [2026-11-16-library-and-search](superpowers/plans/2026-11-16-library-and-search.md). O runtime foi reconstruído com yt-dlp 2026.10.26 e a jornada buscar → baixar → fila e biblioteca passou no app real. A Atividade já tem os filtros Com erro, Concluídos, Na fila e Baixando (L6). Na Buscar também dá para colar vários links do YouTube, com a página do Letras de cada um (L7, falta o runtime reconstruído para o teste real). Até três downloads rodam ao mesmo tempo (L8, [ADR-0021](architecture/decisions/0021-parallel-downloads.md)). Falta o teste real das três fatias com o runtime reconstruído.

Em 2026-12-11 o **Baixar** da Buscar passou a abrir um formulário com música, artista, nome do arquivo e playlist, já preenchido ([desenho](superpowers/specs/2026-12-10-youtube-download-form-design.md)). A playlist escolhida é guardada por job em `download-playlists.json` e aplicada quando o download entra na biblioteca, inclusive depois de reabrir o app ou de "Tentar novamente". No mesmo dia o resolvedor passou para o [yt-dlp 2026.12.6](youtube-audio-and-lyrics.md#atualização-do-yt-dlp-2026126).

A fundação `d4137db` e seu [instalador privado histórico](windows-installer.md#setup-aurora-de-d4137db) permanecem registrados, sem representar a fonte nova. A condição posterior do mantenedor bloqueia instaladores intermediários. Reprodução, dados, Qt Network, letras, downloads opcionais, playlists e stores foram preservados no recorte exercitado. Biblioteca permanente/ingresso, pesquisa/provider, paridade visual restante, instalação e gates de produção conservam seus próprios aceites.

A **sala de escuta** (ouvir junto com amigos) foi aceita em 2026-11-17 no [ADR-0022](architecture/decisions/0022-listening-room.md), com os requisitos FR-057–063 e NFR-LIMIT-005 e a exceção limitada de rede em NFR-PRIV-004. O [plano de execução](superpowers/plans/2026-11-17-listening-room.md) foi cumprido em código até a S12: perfil, convite, aprovação, cargos e permissões, transferência de arquivos, playlists visíveis e músicas de convidados, com servidor de apresentação em `services/room-signaling/`. A S1 mediu a sincronia antes do resto. O teste real da S13.1, com dois apps isolados no mesmo computador e um servidor local, mostrou diferença estável de 9,3 ms e achou e corrigiu falhas ([relato](listening-room-sync-spike.md#teste-real)). Os avisos de licença da libdatachannel já vão no runtime, e o host marca cada início cerca de 300 ms à frente (ver o ADR). Ver o [guia do usuário](user-guide.md#ouvir-junto).

Seguem abertos na sala de escuta:

- **S13.2, o teste entre redes diferentes:** o mantenedor precisa publicar o servidor (`wrangler deploy`) e usar um segundo computador. Sem ele, os requisitos FR-057–063 e NFR-LIMIT-005 não têm aceite.
- **Início à frente no app:** passou nos testes automatizados, mas ainda não foi ouvido; a medida de 9,3 ms é anterior a ele.
- **Instalador:** liberado pelo mantenedor depois do aceite visual; isso não dá aceite à S13.2.
- **Teste com amigos e Linux:** ainda não feitos.

### Continuidade preservada: navegador → aplicativo

O objetivo do mantenedor é navegar no Brave/Chromium, selecionar a mídia da página pela extensão e acompanhar sua aquisição no RC Music, com entrega final em MP3. Quando a fonte for MP4, extrair e converter seu áudio; não salvar o vídeo como resultado alternativo. O exemplo indicado é a [página de Bleach no Letras](https://www.letras.mus.br/bleach/1222774/). A aceitação deve exercitar a jornada completa, não apenas o popup simulado ou o recebimento de um pedido.

A extensão YouTube 0.1.2 detectou Asterisk na página Letras e entregou o pedido ao RC Music. O primeiro teste com User-Agent ainda retornou HTTP 403. Em 2026-11-13, o candidato isolado com yt-dlp 2026.10.26 recebeu o áudio, publicou um MP3 decodificável e persistiu uma importação na fila de teste. A instalação padrão e a jornada instalada da extensão principal com MP4 continuam com validação própria. [Resultado e evidência](youtube-audio-and-lyrics.md#atualização-do-yt-dlp-20261026)

A continuidade deve reaproveitar o que existe e distinguir:

1. **Descoberta:** identificar a fonte real e reconferir a seleção. A principal encontra mídia direta e frames acessíveis; frames de outra origem, blob/MSE e fontes protegidas não estão automaticamente cobertos. Não presumir a tecnologia do player de um site sem observá-la.
2. **Integração instalada:** conferir identidade da extensão, host registrado, canal compilado e ativação do componente no app. Compilar os opcionais não basta. O [perfil empacotado](packaged-download-profile.md) documenta o marcador e a configuração confiável.
3. **Formato de saída:** preservar o contrato existente de publicação/importação em MP3, inclusive extraindo áudio de MP4. Validar os bytes e a conversão real, sem apenas trocar a extensão do arquivo e sem ampliar o escopo para saída de vídeo.
4. **Conclusão observável:** progresso, cancelamento, erro acionável e arquivo final validado, sem sobrescrever arquivos pessoais, repetir pedidos automaticamente ou trocar a faixa em reprodução.

A separação principal/YouTube do ADR-0006 continua vigente. Um embed YouTube não vira mídia direta da principal. DRM, conteúdo restrito, cookies do navegador e bloqueios de acesso não devem ser contornados para produzir uma aparente aprovação.

### Redesenho Aurora: fatias 1 a 14 em `main`

A fatia 14 (passada final) fechou o redesenho em código: guia e especificação revistos, peças e código morto limpos, comentários em inglês, testes de bordas e uma rodada de 98 capturas finais ([notas da passada final](ui-tests.md#passada-final-fatia-14)). Ela também achou a causa dos abortos `AuroraInteraction` nos testes: o coletor de lixo incremental do Qt 6.11.2, desligado nos testes e no app ([comandos](development-commands.md)). O que falta, nesta ordem:

1. **Aceite visual do mantenedor:** feito em 2026-12-09, na casca real. Nas palavras dele: "Fiz os testes, está tudo funcionando certo". As 3 decisões e os 10 achados de desenho das capturas ficam aceitos como estão. A única exceção foi um clique no item da lateral da página já aberta, que tirava a seleção; foi corrigido em `e236ecfe`. As 12 perguntas do plano 13 também foram respondidas no mesmo dia: dez padrões ficam como estão; o spec passou a dizer três separadores no menu da bandeja, como o código; e o aviso de fechar perdeu a caixinha e passou a perguntar entre **Continuar na bandeja** e **Sair do RC Music**. As 25 perguntas dos planos 10 a 12 foram aceitas como recomendadas ("Aceito todas"). Mudaram cinco comportamentos: o aviso de expulsar diz que o cargo e os ajustes são esquecidos; **Cancelar convite** pergunta antes; a permissão reservada **Adicionar do YouTube** saiu das janelas de cargo; `Esc` no nome do cargo desiste do nome digitado; e, na **Letra baixada**, uma gravação com um só formato já vem com ele escolhido. O resto fica como está.
2. **Instalador:** o mantenedor escolheu gerá-lo antes da acessibilidade, com a resposta "Instalador direto". É o setup Lite, gerado de `main` limpo, sem instalação nem publicação.
3. **Passada de acessibilidade** própria, com NVDA, DPI e alto contraste nativos. Continua aberta; o instalador não a aprova. Ela inclui o pouco contraste dos avatares 05 e 12 no tema escuro, um problema do asset.

Os gates abaixo continuam como estavam: esta fatia não aprova release nem acessibilidade nativa.

## 3. Gates ainda abertos

- Passada de acessibilidade do redesenho (NVDA, DPI e alto contraste nativos); o aceite visual foi feito e o instalador veio antes dela, por decisão do mantenedor. Fila temporária não substitui biblioteca permanente nem dados reais de pesquisa.
- Qualificação física do isolamento e perfis de execução; um header, marcador de instalação ou ensaio offline não aprova produção remota.
- Brave/Native Messaging, WebView2, Explorer, Aplicativos Padrão e instalação/upgrade/uninstall reais, com escopo e autorização próprios.
- Corpus hostil, segurança/dependências, licenças/fontes, cobertura transitiva do SBOM, CRT e máquina limpa. [Gates](quality/quality-gates.md) · [Release](delivery/release-process.md)
- Evidência residual de cobertura e CI Windows, sem presumir provedor/runner ou apresentar testes focados como regressão global.
- Acessibilidade nativa/NVDA, DPI, alto contraste e cenários físicos ainda não aceitos. [Estratégia de testes](quality/testing-strategy.md)
- Linux e benchmarks continuam adiados, sem resultado presumido e sem reabrir a stack aceita.

Autorizações anteriores para gerar artefatos ou executar probes específicos não são autorização permanente para instalar, alterar Registro, elevar processos ou retomar interação nativa interrompida.

## 4. Evidência e manutenção deste índice

O [plano executável](development-plan.md), a [rastreabilidade](quality/traceability.md), o [runtime](windows-runtime.md) e os guias de cada componente conservam resultados e lacunas. Git preserva o histórico retirado deste resumo. Não reatribuir checks de um build a outro nem manter aqui uma segunda lista concorrente de próximas tarefas.

Ao atualizar este índice, mantenha contagens e recibos nos guias responsáveis. Separe checks executados agora, evidências anteriores, falhas conhecidas e validações pendentes.
