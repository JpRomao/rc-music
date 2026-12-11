# Remover downloads da lista

Aprovado pelo mantenedor em 2026-12-11 ("Pode fazer"; e, em seguida, "Deve ser possível apenas remover da lista
(sem apagar o arquivo) também").

## O que muda

Na página **Atividade**, downloads encerrados podem sair da lista, um ou vários de uma vez:

- **Selecionar** põe uma caixa em cada cartão; a barra vira "2 selecionados · Selecionar tudo · Remover… ·
  Cancelar". "Selecionar tudo" marca só o que o filtro mostra.
- O menu ⋯ de cada cartão ganha **Remover da lista…**.
- O diálogo tem a caixa **Apagar também os arquivos MP3**, desmarcada por padrão.
  - Desmarcada: o item sai só da lista. A música continua no computador, na fila, na biblioteca e nas playlists.
  - Marcada: o MP3 vai para a Lixeira do Windows e sai da fila, da biblioteca e das playlists. Da Lixeira ele pode
    ser restaurado, mas precisa ser adicionado de novo ao RC Music.
- Ficam de fora downloads em andamento, na fila ou com recuperação pendente.
- A música aberta no player não é apagada, e o app diz isso. O item dela fica na lista.
- Remover tira o item do histórico de verdade: libera a vaga dele (são 128).

## Como

1. **Histórico.** O recibo do pedido guarda `removed_job_ids`: os itens retirados enquanto outros do mesmo pedido
   continuam na lista. Os IDs originais ficam em `job_ids`, porque um reenvio do pedido ainda precisa responder com
   eles. Quando o último item sai, o pedido vira recibo arquivado, como já acontece em "Arquivar encerrados". O JSON
   do histórico usa a versão 4 só quando há itens retirados; as versões 1 a 3 continuam legíveis.
2. **Serviço.** `canRemove`, `stageRemoval`, `confirmRemoval` e `discardRemoval`. A remoção preparada guarda apenas
   IDs, então os outros downloads continuam andando enquanto o histórico é salvo. As importações dos itens
   retirados são aposentadas na sessão, como as dos arquivados.
3. **Controlador.** `removeJobs(ids)` salva o histórico sem os itens e só então os tira da lista. Se o salvamento
   falhar, nada sai da lista e o estado volta ao normal.
4. **Arquivos.** Primeiro os MP3 vão para a Lixeira, fora da thread da interface (`QFile::moveToTrash`, que recusa
   apagar de vez); depois o histórico é salvo. Arquivo que já não existe conta como apagado. Arquivo em uso ou o da
   música aberta no player fica, e o item também.
5. **Fila, biblioteca e playlists.** Com o arquivo na Lixeira, o caminho dele sai dos três.
6. **Tela.** Seleção, menu, diálogo e o aviso do resultado.

## Alternativas descartadas

- **Só esconder o item.** Não libera a vaga, e ele volta se a marca se perder.
- **Dividir o pedido em vários recibos.** O ID do pedido é único e identifica o reenvio.
- **Apagar de vez.** Não tem volta.
