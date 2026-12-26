# Revisao v2 (Claude, 2026-12-26)

O Luis pediu a cena no estilo da contratacao de jogador raro do eFootball (referencia: https://www.youtube.com/watch?v=-OPQF_c4WN4).
Isso substitui a entrada pelo portao, o breu e as "4 lampadas" da tarefa. O craque agora e uma silhueta inteira ate a revelacao.

- 4,6 a 6,35 s: camera na chuteira, cortes no braco e nas costas; chafarizes acendem par a par.
- 6,35 a 8,0 s: palco aberto com telao, arco, pistas de pais e posicao, cores e raios.
- 8,0 a 13,0 s: explosao, animacao do craque e a carta ao lado (nao usa mais `cena:cartao`).
- Palco e carta: `PalcoSecreto.lua`. Tempos: topo do `EntradaSecreto.lua`. `Config.tempoSilhueta(6)` continua 8.

## Testado no Play (PC, R15, superchute)
- As 6 cenas, 13 s cada, sem erro de script, pior quadro 38 ms. Pular o repetido. Camera, luz e telas voltam ao normal.

## Nao testado
- Celular e grafico leve, R6, gol sem espaco, personagem morto no meio, "pular repetidos", modo calmo, Triplo.
