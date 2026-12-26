# Entrega 27-index-do-stars v1

- **O que mudou:** aba INDEX no Stars, 12 craques novos (11 exclusivos e o secreto Puskanhão), Rei Peleco como prêmio dos secretos, chance mínima de 1% com sorte alta e bloqueio de troca dos exclusivos. Módulos novos: `Index`, `IndexServidor`, `IndexUI`, `Index_Test`. Backup: `ServerStorage.Backup_Antes_do_Index`.
- **Testado de verdade (Play no Studio, PC, um jogador):** 55 de 55 testes; jogador antigo começa com o que já tinha; pegar prêmio Normal, Gold e Secret; pedido incompleto, repetido ou inventado não dá nada; gol e fusão marcam o index; oferecer exclusivo em troca é recusado; tela em inglês sem erro no Output.
- **Não testado:** troca entre dois jogadores, badges (ainda não existem), sair e entrar com prêmio pego, celular, console e as outras línguas na tela.
- **Badges:** faltam as 15. O Luis precisa liberar `C:\jogo-roblox\assets\badges` no Studio (Assistant Settings > MCP Permissions > Local file access). São 5 grátis por dia; criar sempre com `expectedCost=0`, para nunca gastar Robux. Depois, colar os ids em `Index.Badges`.
- **Problema aberto, da mochila (não é desta tarefa):** não há como se livrar de cartas repetidas. Numa simulação com sorte 500, quem busca tudo em Diamond enche as 250 vagas na ilha 2 e as 750 do passe na ilha 5, e para de receber craques. Falta vender ou soltar repetidos.
- **Export:** este commit traz também mudanças de outras pessoas que só estavam no Studio (mochila, time maior, máquina de fusão, ovo dourado desligado e outras). `Codigos` ficou de fora de propósito, porque o repositório é público.
