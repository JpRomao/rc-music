# Remover da lista downloads interrompidos

Aprovado pelo mantenedor em 2026-12-12 ("Sim, faça com que remover da lista aceite também downloads interrompidos").

## Por quê

O filtro **Com erro** da Atividade mostra downloads que falharam, que não entraram na biblioteca e que foram
interrompidos (o app fechou no meio). Só os que falharam podiam sair da lista. Um interrompido exigia **Verificar
arquivos**, depois **Descartar** ou **Encerrar recuperação**, e só então **Remover da lista**. Quando o histórico de
arquivos do app não tinha registro do download, a verificação terminava sem confirmar nada, o descarte não aparecia
e o item ficava preso para sempre.

## O que muda

- **Remover da lista…**, o menu do cartão, a tecla Delete e a seleção aceitam downloads interrompidos.
- Antes de tirar cada interrompido da lista, o app faz sozinho a limpeza que o descarte já fazia:
  - apaga só os temporários que ele mesmo criou, conferidos de novo no momento;
  - um MP3 pronto nunca é apagado e continua onde está;
  - um download que ainda não tinha arquivos tem o registro encerrado, sem apagar nada;
  - um download sem registro no histórico de arquivos sai só da lista, sem mexer em arquivo nenhum.
- Se a limpeza não puder ser feita ou não se confirmar (arquivo em uso, histórico ilegível, outro download
  rodando), o item sai da lista mesmo assim, e nenhum arquivo é tocado além do que a limpeza confirmou.
- Downloads cuja importação recuperada ainda está em andamento continuam fora, como hoje.
- Downloads que não entraram na biblioteca (**Adicione à fila antes de remover**) ficam como estão: não fazem parte
  deste pedido.

## Como

1. **Serviço.** `removable` passa a aceitar `Interrupted`, com as mesmas exclusões de hoje (confirmação pendente e
   importação recuperada `Pending`). `settled`, usado no arquivamento, não muda. O modelo espelha a regra no papel
   `canRemove`.
2. **Remoção (`DownloadRemoval`).** Ganha uma fase **Liberando**, antes da Lixeira e do salvamento. Para cada
   interrompido escolhido, pede ao worker de recuperação `DiscardPartials`; se o resultado for `Unverified` (registro
   `Planned` ou ausente), pede `ConfirmPlannedWithoutFiles`. Qualquer outro resultado segue adiante. A fase usa o
   mesmo worker e a mesma sequência de IDs das verificações da tela, e só começa cada passo quando o binding permite
   (worker disponível, nenhuma verificação ou validação em curso, nenhum download executando).
3. **Binding.** Passa à remoção o worker, o gerador de IDs e a condição acima; a verificação da tela recusa começar
   enquanto a remoção estiver ocupada.
4. **Tela.** O cartão interrompido vira marcável na seleção; o motivo "Encerre a recuperação antes de remover" sai.

## Alternativas descartadas

- **Só liberar a linha, sem limpar.** Mais simples, mas deixaria temporários do app e registros abertos no
  histórico de arquivos, que tem limite de 128 e só libera registros com limpeza confirmada.
- **Uma ação nova no worker.** Juntaria os dois passos num só, mas mexeria no contrato da porta, nos resultados
  aceitos e nos textos; reaproveitar as duas ações existentes não muda a porta.
