# Entrega 11-distancia-proporcional v1

**Pedido do Luis:** com 500 de força a rede estoura e a bola ia a 50 mil metros. Deve chegar no máximo a 100 m, e o resto ser proporcional.

**Causa:** a conta começava em 10.000 m e crescia elevada à 5ª potência.

**O que mudou**
- `Config.metros`: proporcional à força do chute. `ZonasVoo.MetrosNaRede = 100` é o melhor chute com 500 de força. O campo não muda mais a distância.
- `ZonasVoo.Zonas`: limites novos (0, 200, 1.000, 5.000, 25.000, 125.000 m). Quem fura a rede do campo N chega à zona N.
- `ZonasVoo.PatamaresSorte`: refeita para a escala nova. Ao furar a rede: cerca de 1,5X a 1,8X no campo 1 e 4,4X a 5X no campo 6. 10X com 10 milhões de metros.
- `ZonasVoo_Test` atualizado, com um teste da regra dos 100 m.

**Testado no Studio:** 18 de 18 testes automáticos; 2 gols reais com 500 de força deram 69 m e 67 m.

**Atenção**
- Recordes salvos antes estão na escala antiga e não foram mexidos: quase ninguém vai bater. Zerar depende do Luis.
- Renascimentos aumentam a força do chute (15% cada, até 3), então 500 de força com 3 renascimentos pode chegar a 145 m.
