# Entrega 04-treino-automatico v1

**O que mudou**
- 48 cadeiras: 8 em `Campo1` a `Campo6` `.Academia`, com a tag `CadeiraExtensora` e o atributo `Carga` (1 a 24, posição em `ConfigCadeiras.Cargas`).
- `ConfigCadeiras`: tabela `PESOS` (kg, multiplicador, poder mínimo) e `Ritmo`. É ali que se ajusta o equilíbrio.
- `ServidorCadeiras`: repetição automática, peso mínimo conferido no servidor, botão Treinar leva à melhor cadeira livre.
- `ClienteCadeiras` e `VisualCadeira`: tela do treino automático e placa em cada cadeira.
- `ConfigAreas`, `ServidorAreas` e `ClienteAreas`: saiu o treino antigo (base, paredão, toque no botão e `ganho`).
- Antigo guardado em `ServerStorage.Backup_Treino_Antes_do_Automatico`.

**Testado no Studio (PC)**
- Os 24 pesos dão o ganho exato. Automático: +12,5 em 16 s na x1,25.
- Cadeira bloqueada recusa pelo botão e à força; aviso de peso liberado; Treinar, PERFEITO e Sair com teclado e mouse.
- 600 comandos falsos em 20 s não passaram do limite normal de quem acerta todos os PERFEITOS.

**Não testado**
- Duas pessoas ao mesmo tempo, cadeiras todas ocupadas, treino longo de 20 min, avatar R6, celular, controle e console (o Luis dispensou o teste nos 3 aparelhos).

**Falta o Luis fazer**
- Baixar o limite de 60 para uns 16 jogadores por servidor, nas configurações do jogo.

**Ajuste pedido pelo Luis (25/12/2026):** começo mais fácil (Campinho x2 a x4) e final um pouco mais difícil (Reino x110 a x240). Os testes acima foram feitos com os multiplicadores anteriores; só a tabela `PESOS` mudou.
