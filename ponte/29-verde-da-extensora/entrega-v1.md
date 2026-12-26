# Entrega 29-verde-da-extensora v1

**Pedido do Luis:** acertar o verde da cadeira extensora não dava o dobro.

**Causa**
- Clicar em cima do verde não fazia nada: só o botão azul e as teclas funcionavam, mas a tela manda tocar no verde.
- No acerto, o número verde mostrava só o bônus (+6,6 de novo), então parecia não dobrar.

**O que mudou** (só `ClienteCadeiras`)
- A barra inteira aceita clique e toque. Continua valendo a hora do toque, não o lugar.
- O número verde mostra o total já dobrado: `x2  +13,2`.
- O servidor e o valor pago não mudaram.

**Testado no Studio (PC)**
- Antes: 2 cliques no verde, 0 contados. Depois: 7 acertos clicando no verde, os 7 pagos em dobro.
- Clique duplo não paga duas vezes. Botão azul e tecla Q continuam funcionando.

**Problema conhecido, não corrigido**
- Internet muito lenta (500 ms de ida e volta): toque no fim do verde não é pago (0 de 3), porque o servidor já começou a repetição seguinte. Com 300 ms pagou 3 de 3.

**Não testado:** celular, controle e console.

**Falta o Luis fazer:** publicar e reiniciar os servidores.
