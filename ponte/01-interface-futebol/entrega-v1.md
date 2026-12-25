# Entrega 01-interface-futebol v1

**O que mudou**
- Novo módulo `ReplicatedStorage.ChuteDeAura.InterfaceNova` (cópia em `src/ChuteDeAura/InterfaceNova.lua`).
- **Ainda não está ativo.** O jogo continua usando `Interface`, que estava sendo alterado por outra pessoa no Team Create.
- Agente `testador-de-telas` em `.claude/agents/`.

**Testado no simulador do Studio**
- Galaxy A06: tela inicial, Craques, Sorte, Loja, Ajustes, barra de força e começo do voo.
- PC 1366x768: tela inicial, abrir e fechar o álbum com o mouse.
- Xbox 1920x1080: tela inicial, seleção de botões, janelas, chute, gol, revelação e álbum.
- iPad: só a tela inicial.

**Não testado**
- Controle de verdade (seta para cima abre o menu, B fecha): o simulador envia esses botões como teclado.
- Celular e console reais, iPhone, e dois jogadores juntos.

**Problema em aberto**
- PODER, TREINAR e ÁREAS (novos, de outra pessoa) ficam em cima do menu no iPad e perto do placar no Xbox. Precisam entrar na mesma interface.

**Como ativar:** renomear `Interface` para `InterfaceAntiga` e `InterfaceNova` para `Interface`. Para voltar, desfazer os nomes.
