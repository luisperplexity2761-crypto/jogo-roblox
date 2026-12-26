# Entrega 23-linguas v1

- **O que mudou:**
  - `Tradutor` refeito: abre sempre em inglês dos EUA e tem 5 línguas (EN, PT-BR, PT-PT, ES, FR). A troca continua no botão Idioma, em Ajustes.
  - Novos módulos `TextosJogo` (frases) e `TextosCraques` (120 falas).
  - `Premios`: aceita e salva as línguas novas; quem tinha "pt" salvo passa para "pt-br".
  - `Salvar`: mensagens de desconexão em inglês.
  - `Servidor` e `ServidorAreas`: lista de jogadores do Roblox com Goals, Crystals e Power.
  - `EmoteController` e `ClienteCadeiras`: comparavam o texto da tela, que agora muda com a língua.
  - Cópia de antes em `ServerStorage.Backup_Antes_das_Linguas`.
- **Testado de verdade (Play no Studio, PC):** abre em inglês com a conta em pt-br; janelas principais; chute defendido e gol com voo, recorde, roleta e fala; treino na cadeira; troca pelas 5 línguas; francês salvo depois de fechar e abrir; volta ao inglês. A varredura de todos os textos do código também passou.
- **Não testado:** troca de craques entre dois jogadores, eventos ao vivo, emotes VIP, celular e console.
- **Como o Luis testa:** feche o Play e abra outro. Tudo deve estar em inglês. Se você já tocou no botão de idioma antes, o jogo abre em português: a escolha ficou salva. Em Ajustes, toque no botão de idioma para passar pelas 5 línguas.
- **Dúvidas e riscos:**
  - Texto novo sem linha em `TextosJogo` aparece em português para todos.
  - Os passes "Moedas em Dobro" e "Treino em Dobro" estão com nome em português no painel do Roblox, e é esse nome que aparece na janela de compra.
  - `ServidorAreas` no Studio já usa `PortalZ`, mudança de outra pessoa que ainda não foi exportada; no repositório continua `RuaZ`.
  - Nomes dos craques não foram traduzidos; o painel do dono ficou em português.
  - A descrição da aura Suprema em português e o "SECRETO GARANTIZADO" em espanhol ficam apertados no espaço.
