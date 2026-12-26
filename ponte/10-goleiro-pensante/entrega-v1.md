# Entrega 10-goleiro-pensante v1

**Pedido do Luis:** a bola entra fácil demais; o goleiro precisa pensar e pegar mais.

**Antes:** ele andava num vaivém fixo, sem olhar a bola. Pegava de 13% a 28%, por acaso.

**O que mudou**
- `ConfigAreas`: `Cerebros` (dificuldade de cada campo), `pensar` (sorteio do servidor) e `goleiroNoVoo` (onde ele está em cada instante). `julgar` agora recebe a posição do goleiro.
- `ConfigAreas.alcance`: muita força reduz menos o alcance (mínimo 3,6; era 3,0).
- `Servidor`: sorteia a `defesa` de cada chute e lembra o lado dos últimos 4 gols (`ladosGol`, não é salvo).
- `Cliente`: desenha o goleiro com a mesma conta do servidor.

**Defesas em chutes simulados, campo 1 → campo 6**
- Reto: 62% → 82%. Canto cedo: 87% → 100%.
- Sempre o mesmo canto no fim: 25% → 69%. Alternando os cantos no fim: 14% → 44%.
- Finta (vai para um lado e troca no fim): 0% → 17%.

**Testado no Studio (PC):** 8 chutes no campo 1, servidor e cliente deram o mesmo resultado; 1 chute com o teclado, defesa vista na tela.

**Não testado:** campos 2 a 6 dentro do jogo, internet ruim, celular e controle. O superchute continua passando pelo goleiro.
