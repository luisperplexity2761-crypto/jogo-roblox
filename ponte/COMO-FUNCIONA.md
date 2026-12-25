# Ponte do jogo: Claude e Antigravity

Os dois trabalham na mesma pasta, **um de cada vez**. O Luis leva as frases de um para o outro.

## O ciclo

1. O Luis diz ao Claude o que quer.
2. O Claude escreve `ponte/<id>/tarefa.md` e passa a vez.
3. No Antigravity: `pega a tarefa <id>`. Ele faz, testa e escreve a entrega.
4. O Luis testa no Studio.
5. No Claude: `revisa a tarefa do jogo <id>:` e o que achou. O Claude revisa e escreve os ajustes, ou encerra se o Luis aprovar.

`<id>` é número e nome curto, como `01-nome-da-tarefa`.

## A vez

`ESTADO.txt` vale para o projeto inteiro, incluindo o Studio:

- `VEZ`: LUIS, CLAUDE, ANTIGRAVITY ou AMIGO
- `TAREFA`: o id, ou nenhuma
- `ETAPA`: sem tarefa, tarefa, entrega vN, ajustes vN ou aprovado vN
- `ATUALIZADO`: data e quem mudou

Regras:

- Só quem está na vez altera arquivos ou o Studio. Os outros podem ler.
- Com `VEZ: LUIS`, o Luis decide quem começa. Um pedido direto dele passa a vez para quem ele pediu.
- Quem pega a vez faz `git pull --rebase`, muda o estado, e envia (commit e push) antes de começar.
- Só passe a vez com tudo salvo e enviado ao GitHub.
- O amigo trabalha em outro computador: para ele, o estado só vale depois do `git pull`.

## Divisão inicial (o Luis pode mudar)

- **Luis:** decide, testa e aprova.
- **Claude:** plano, código do servidor e revisão.
- **Antigravity:** cenário, modelos, efeitos e telas.

Para o Claude: nesta pasta vale esta ponte, não a skill `ponte-antigravity`, que é de outro projeto.
