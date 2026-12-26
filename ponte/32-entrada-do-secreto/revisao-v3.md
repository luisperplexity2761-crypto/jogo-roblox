# Revisao v3 (Claude, 2026-12-26)

Pedido do Luis: melhorar o comeco (interrogacoes) e, se preciso, alongar a parte de ganhar o craque.

- 3,0 a 6,35 s: o personagem do jogador fica no palco escuro, sob um holofote. 8 interrogacoes 3D pulam em volta, sobem girando
  e viram uma gigante, que voa na camera. Modulo novo: `InterrogacaoSecreto.lua`.
- Entrada e palco: de 3,4 para 4,85 s, com a terceira pista (numero). Comemoracao com a carta: de 5 para 5,8 s.
- Total: 17 s. `Config.tempoSilhueta(6)` passou de 8 para 11.2 e precisa continuar igual a `EntradaSecreto.Tempos.revelacao`.

## Testado no Play (PC, R15)
- Webvarez, Puskannon e Dembothe inteiros, sem erro, pior quadro 41 ms. Anuncio do servidor cerca de 3 s depois da revelacao.
- Pular o repetido no meio do holofote. Camera, luz e personagem voltam ao normal. Som sem estouro.

## Nao testado
- Lamine, Endkick e Zigoal nesta versao; celular e grafico leve; R6; gol sem espaco; morrer no meio; "pular repetidos"; modo calmo; Triplo.
