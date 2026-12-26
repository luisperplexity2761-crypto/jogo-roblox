# Entrega 35-tela-de-carregamento v1

Pedido direto do Luis ao Claude, feito ao mesmo tempo que a tarefa 32. A vez não mudou.

- **O que mudou:**
  - `ReplicatedFirst.TelaCarregamento` (novo): barra de carregamento e a escolha PC ou MOBILE. Só o clique em MOBILE liga os gráficos leves.
  - `StarterPlayerScripts.GraficosLeves` (novo): o modo leve, que não existia. Esconde 65% da torcida e tira sombras, raios de sol e parte das partículas.
  - `ArenaVida`, `TorcidaViva` e `MundosCliente`: param as animações, a neve e as brasas no modo leve.
  - `Interface`: opção "Light graphics" em Settings. `TextosJogo` e `Tradutor`: textos da tela.
- **Selo RECOMMENDED:** no MOBILE, para quem está no toque ou com PC abaixo de 45 quadros por segundo. É estimativa: o Roblox não informa o hardware.
- **Testado de verdade (Play no Studio, PC):** barra, botões PC e MOBILE, opção em Settings, mundo da neve, chute completo no modo leve e troca no meio do voo. Nenhum erro.
- **Medido no Campinho:** de 576 mil para 260 mil triângulos (-55%). Neste PC os quadros por segundo quase não mudaram (uns 90 nos dois).
- **Não testado:** celular, tablet, console e PC fraco de verdade. O selo só foi visto na tela por uma regra antiga, já retirada.
- **Como o Luis testa:** Play, escolher MOBILE e olhar a arquibancada; depois Settings > Light graphics.
- **Riscos:** a escolha não é salva e aparece a cada entrada.
