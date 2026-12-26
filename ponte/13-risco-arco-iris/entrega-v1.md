# Entrega 13-risco-arco-iris v1

**Pedido do Luis:** faixa verde um pouco maior e, no meio, um risquinho arco-íris bem curto: gol quase certo mesmo perto do goleiro e um pouco mais de sorte.

**O que mudou** (números em `Config`)
- `PerfeitoMin` e `PerfeitoMax`: 0,74 a 0,96 (era 0,80 a 0,95).
- `ArcoIrisMin` e `ArcoIrisMax`: 0,835 a 0,865, cerca de 0,03 s.
- `ArcoIrisGol` 0,9: o servidor sorteia e, em 90% das vezes, o goleiro não alcança a bola. Para fora continua sendo fora.
- `ArcoIrisSorte` 1,3: multiplica a sorte do sorteio do craque. Vale também tudo do chute perfeito.
- Goleiro mais forte que o jogador (`certeiro`) continua pegando tudo.

**Testado no Studio:** 3 gols com a bola reta e o goleiro a 1,2, 4 e 10,2 studs; pelo teclado, 2 chutes no arco-íris, 2 gols. Barra, título e revelação do craque vistos na tela.
