# Entrega 06-cadeira-compartilhada v1

**Pedido do Luis:** uma cadeira de cada peso, várias pessoas na mesma, câmera solta ao sair e animação de força melhor.

**O que mudou**
- 24 cadeiras (4 por campo). `Assento` agora é uma peça comum: o servidor prende o jogador no lugar e cada um tem o seu treino.
- Atributos do jogador: `Cadeira` (número da carga), `CadeiraRep` e `NaCadeira`.
- `VisualCadeira`: cada tela mostra uma pessoa por cadeira (a própria ou quem chegou primeiro), esconde as outras e mostra "👥 N TREINANDO".
- Animação por etapas em `ConfigCadeiras` (`PERNA`, `FORCA`, `TRONCO`, `GRITO`): prepara, trava, arranca, segura, solta e recomeça.
- `ClienteCadeiras`: `soltarCamera` devolve câmera, zoom e alvo em qualquer saída.
- Antigo em `ServerStorage.Backup_Cadeiras_Uma_Pessoa`.

**Testado no Studio**
- Dois jogadores simulados na mesma cadeira: ganho certo para os dois, um sai e o outro continua.
- Sair pelo comando do botão, espaço, viajar, morrer, sair na hora e câmera travada de propósito.
- x4: +40 em 16 s; com PERFEITO e 200 pedidos, só o limite normal.

**Não testado**
- Mais de dois jogadores, avatar R6, celular, controle e console.
