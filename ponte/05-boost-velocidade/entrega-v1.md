# Entrega 05-boost-velocidade v1

**Pedido do Luis:** gastar moedas em níveis de velocidade; mais nível, mais velocidade; limite 100.

**O que mudou**
- Novos: `ConfigVelocidade` (níveis e preços), `Velocidade` (servidor: cobra, salva e aplica) e `VelocidadeCliente` (devolve a velocidade certa depois do chute).
- `Interface`: segunda linha da Loja. `Salvar`: campo `velocidade` (nível). `Painel` e `PainelCliente`: nível da velocidade.

**Testado no Studio**
- Sem moedas, compra do nível 1 ao 10, preço exato, 50 pedidos juntos, limite 100, morrer, chutar, painel e Voltar.
- Correndo com W: 100.
- Botão da Loja: o Luis comprou até o nível 10 com cliques.

**Não testado**
- DataStore de verdade, celular e controle.
