# Entrega 02-cadeira-extensora v1

**O que mudou**
- `Workspace.ChuteDeAuraAreas.Campo1.Academia`: piso e 4 cadeiras (tag `CadeiraExtensora`, atributo `Campo`).
- Novos: `ConfigCadeiras` (números), `VisualCadeira` (pose, faixa e peso), `ClienteCadeiras` (comandos e tela), `ServidorCadeiras` (ritmo e poder).
- `ServidorAreas`: ganhou `PontePoder`; no Campinho não há mais poder parado na base nem pelo botão.
- `ClienteAreas`: o botão Treinar leva até a cadeira; placa do treino nova.
- Paredão e base antigos do Campinho estão em `ServerStorage.Backup_Treino_Antigo_Campo1`.

**Testado no Studio**
- PC 1366x768 e Galaxy A06: sentar, repetir, PERFEITO, treino lento, Sair. No PC, também pular para levantar.
- Cargas: leve, 20, 50 e 100 kg. 600 comandos falsos em 7 s renderam só 12 de poder.

**Não testado**
- Duas pessoas ao mesmo tempo, cadeiras cheias, avatar R6, controle, console e aparelhos reais.
- O treino dos outros 5 campos não foi mudado nem testado de novo.

**Copiar para outro campo:** duplicar a pasta `Academia`, trocar o atributo `Campo` de cada cadeira e ligar o campo em `ConfigCadeiras.Campos`. Os valores de poder se multiplicam pelo ganho do campo.
