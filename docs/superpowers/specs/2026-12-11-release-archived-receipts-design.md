# Liberar os recibos mais antigos do histórico de downloads

Aprovado pelo mantenedor em 2026-12-11 ("Pode implementar").

## O problema

Cada pedido que sai inteiro da lista de downloads vira um recibo arquivado, para um reenvio idêntico não baixar a
música de novo. Cabem 256, e nenhum saía. Com o arquivo cheio, **Remover da lista** e **Limpar histórico** eram
recusados, a lista não esvaziava e, com 128 itens, nenhum download novo entrava.

## O que muda

- Quando falta espaço, saem os recibos mais antigos, só quantos forem necessários. Os 256 mais recentes ficam.
- Nenhum arquivo é tocado: MP3, fila, biblioteca e playlists continuam como estão.
- Um pedido cujo recibo já saiu é tratado como novo. O navegador e a busca geram um ID novo a cada clique, e um
  reenvio só acontece logo depois do primeiro envio.

## Como

1. **Histórico.** O checkpoint ganha `released_job_ids`: os IDs dos itens cujos recibos saíram, do mais antigo para o
   mais novo. O JSON usa a versão 5 só quando essa lista existe; as versões 1 a 4 continuam legíveis. Uma versão
   anterior do RC Music não abre a versão 5: bloqueia os downloads, sem apagar nada.
2. **Serviço.** `stageSettledArchive` e `stageRemoval` liberam os recibos que passam de 256 no mesmo salvamento que
   tira os itens da lista.
3. **Sessão.** Depois do `Saved` do histórico, a sessão esquece os IDs aposentados desses itens. Na abertura, um ID
   aposentado precisa aparecer entre os arquivados, os retirados ou os liberados. Assim, fechar entre os dois
   salvamentos não bloqueia o histórico, e a sessão não chega ao limite de 5.120 IDs.
4. **Limite.** Cabem 1.280 IDs liberados, o máximo que uma limpeza pode soltar (64 pedidos de 20 itens). Acima disso,
   saem os mais antigos que a sessão salva já esqueceu. Se ela ainda lembra de todos, a remoção é recusada, como
   antes. Enquanto um ID está na lista, ele também prova ao journal de ownership que a vaga pode ser reaproveitada.

## Alternativas descartadas

- **Aumentar o limite.** Só adia o problema.
- **Limpar a sessão antes do histórico.** Mantém o formato, mas cada remoção espera dois salvamentos, e uma cópia
  antiga da sessão, recuperada do backup ou guardada pela sala de escuta, citaria IDs que o histórico já não conhece.

## Custo aceito

Se só o arquivo do histórico for trocado por uma cópia antiga, o app não bloqueia mais por causa dos itens já
liberados e esquecidos. Eles aparecem para revisão ou, se estavam na fila, baixam de novo.
