# Entrega 16-ceu-pintado v1

Começou como `15-ceu-pintado`; virou 16 porque o Antigravity usou o 15 para a abertura de mapa.

- **O que mudou:** o Campinho (mundo 1) tem céu próprio, pintado em 2D: nuvens fofas, montanhas, cidade, estádio ao longe e mar em volta da ilha. No Studio: `ChuteDeAuraAreas.CeuCampinho` (Sky novo) e `MundosCeu` (campo `pintado`). O céu antigo continua em Lighting e vale nos outros mundos de dia.
- **Imagens no Roblox:** Ft 138003244216848, Bk 125056546872782, Lf 118058804011938, Rt 83067837288461, Up 125897959914267, Dn 100846857406137.
- **Testado de verdade (Play, PC):** céu no parque, no estádio e de cima; troca entre os 6 mundos, ida e volta; as 6 imagens carregam; um chute com gol.
- **Não testado:** o voo ao espaço rodando (só conferido no código: o painel de fundo cobre a tela); celular e console.
- **Como o Luis testa:** Play no Campinho e olhar em volta. No modo de edição aparece o céu antigo.
- **Voltar atrás:** apagar `pintado = "CeuCampinho"` em `MundosCeu`.
- **Riscos:** na hora do teste, a `Interface` deu erro na linha 533 ("attempt to index function with 'id'", lista de passes). Não é desta tarefa; o trecho já estava diferente logo depois.
