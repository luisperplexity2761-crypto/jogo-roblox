# Entrega 19-teste-do-top-global v1

**Pedido do Luis:** simular 5 jogadores diferentes e ver se o top é do mundo ou só do servidor.

**Resultado: é do mundo todo.** Nenhum código do jogo foi mudado.

**Como foi testado**
- 5 partidas no Studio, uma por vez, cada uma com um jogador simulado, usando o código do `Ranking` apontado para um DataStore de teste (`RankSimulacao...`).
- Na sexta partida, só com o Luis no servidor, os 5 apareceram nas placas de Força e Dinheiro, na ordem certa.
- Quem volta com menos força mantém o recorde; o dinheiro desce para o valor atual.
- O top real já tinha 3 contas, e uma delas mudou durante o teste, vinda de um servidor publicado.
- Os dados de teste foram apagados.

**Defeito encontrado, ainda não corrigido:** em `buscarNomes`, uma única conta inválida entre os 10 primeiros faz a Roblox recusar a lista toda. Todos os que não estão no servidor viram "Jogador" até essa conta sair do top. Correção: se a lista falhar, buscar um por um.

**Não testado:** 5 contas reais em 5 servidores publicados ao mesmo tempo.
