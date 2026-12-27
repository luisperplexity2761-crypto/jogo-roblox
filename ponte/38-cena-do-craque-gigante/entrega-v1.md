# 38 - entrega v1: cena do craque gigante para gravar

Pedido do Luis: a animacao rodando dentro do jogo, para ele gravar com a propria camera. Referencia: silhueta gigante atras do jogador.

- `ChuteDeAura.CenaGigante` (novo): cena de 17 s. Ajustes no topo (craque, tamanho, distancia).
- `StarterPlayerScripts.CenaGravacao` (novo): K = com camera; L = so a animacao; J = textos. So no Studio ou para quem tem o Painel do dono.
- Nada do jogo foi alterado: `EntradaSecreto` continua igual, a cena so aparece na tela de quem liga, sem premio e sem dados salvos.

## Testado no Play (PC)
- Ilhas 1 e 5: cena inteira com K. Ilha 5: L com a camera parada e com a camera livre (Shift+P), J, e parar no meio.
- Depois da cena: camera, luz, telas, personagem e aura voltam ao normal. Sem erro no Output. 100 quadros por segundo.

## Nao testado
- Outras ilhas, outros craques, avatar R6, celular, jogo publicado. O som foi medido, nao ouvido.
