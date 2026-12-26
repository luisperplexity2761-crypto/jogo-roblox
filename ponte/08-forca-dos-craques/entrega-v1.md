# Entrega 08-forca-dos-craques v1

**Pedido do Luis:** multiplicador de força também nos craques. Escolhas dele: aumenta só o ganho do treino, tamanho médio.

**O que mudou**
- `Config.TreinoCraque` (ajuste) e `Config.treinoCraque(craque)`: 1 + raiz do bônus de moedas do craque, arredondado em 0,1.
- `ServidorAreas.treinar`: ganho = cadeira x renascimento x craque em campo. Vale para cadeira, PERFEITO e ilhas.
- Tela: `Album` (ficha), `TimeUI` (capitão) e `ClienteCadeiras` (linha da cadeira) mostram o multiplicador.

| Campo | Comum | Raro | Épico | Lendário | Mítico | Secreto |
|---|---|---|---|---|---|---|
| Campinho | 1,2 | 1,4 | 1,5 | 1,8 | 2,1 | 2,7 |
| Praia | 1,3 | 1,5 | 1,7 | 2 | 2,4 | 3,2 |
| Neve | 1,4 | 1,6 | 1,9 | 2,2 | 2,8 | 3,8 |
| Vulcão | 1,5 | 1,8 | 2,1 | 2,6 | 3,2 | 4,5 |
| Galáxia | 1,6 | 2 | 2,4 | 3 | 3,8 | 5,4 |
| Reino | 1,7 | 2,3 | 2,8 | 3,5 | 4,5 | 6,6 |

**Testado no Studio (PC)**
- Cadeira x4: +4 sem craque, +4,8 com Comum, +6 com Épico, +9 com Épico e 1 renascimento. PERFEITO dá o mesmo valor de novo.
- Trocar de craque sentado muda o ganho na repetição seguinte. Secreto na reserva não conta.
- Ilha Solar com Secreto do Reino e 1 renascimento: +3.564, igual à conta.
- Textos cabem no álbum, no time e na cadeira. A linha da cadeira foi alargada depois; nessa versão só vi sem craque, no iPhone simulado.

**Não testado**
- Celular com um craque em campo (o Play foi encerrado no meio), controle, console e dois jogadores.

**Riscos**
- O craque multiplica junto com renascimento e ilhas, que entraram depois da estimativa de tempo mostrada ao Luis. O final pode ficar rápido demais. Para reduzir, baixar `bonus` em `Config.TreinoCraque`.
- A linha da cadeira não mostra o bônus de renascimento, só cadeira e craque.
