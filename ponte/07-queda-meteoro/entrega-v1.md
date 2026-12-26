# Entrega 07-queda-meteoro v1

**Pedido do Luis:** subida um pouco mais rápida, queda muito mais rápida com efeito de meteoro e sorte sem ser aleatória, crescendo normalmente.

**O que mudou**
- `ZonasVoo.planejar`: subida 23% mais curta e queda cerca de 4 vezes mais curta. Servidor e cliente usam o mesmo plano.
- Novo `MeteoroVoo`: cauda de fogo, fumaça, brasas, arco de ar quente e rachaduras em brasa. Ligado em `VooEspacial` (`cair` e `chegar`) e `AmbienteVoo`.
- `Config.sorteAltura` e `sorteBola`: sem dado; a sorte vem da altura (`PatamaresSorte`). `PlacarSorte` mostra esse mesmo número subindo.
- Cores e frases da sorte (`corSorte`, `travar`) usam limites novos: 5, 10, 20 e 50.
- `ZonasVoo_Test` atualizado com as regras novas. Antigo em `ServerStorage.Backup_Voo_Antes_do_Meteoro`.

**Atenção:** antes o dado podia dar até 10.000X. Agora o máximo é 100X. A tabela segue de perto a média antiga.

**Testado no Studio (PC)**
- Dois gols com a rede furada (966 mil m e 59 mil m), com vídeo do primeiro. 10 de 10 testes de `ZonasVoo_Test`.

**Não testado**
- Celular, controle, console, "menos efeitos" ligado e alturas acima de 1 milhão de metros em jogo.
