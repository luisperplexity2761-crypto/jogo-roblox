# Entrega 28-vender-repetidos v1

- **O que mudou:** aba VENDER no Time (vender sobras, auto-venda por raridade e guardar para Gold e Diamond) e botão VENDER em cada carta. Módulos novos: `Venda` e `Venda_Test`. Mudaram `Liga`, `Servidor`, `Premios`, `TimeUI`, `Cliente` e `TextosJogo`. Backup: `ServerStorage.Backup_Antes_da_Venda_de_Repetidos`.
- **Resolve o bloqueio da tarefa 27:** na simulação, a mochila de 250 vagas fecha até o Diamond (pico de 204 vagas), desde que o jogador funda assim que puder.
- **Testado de verdade (Play no Studio, PC, um jogador):** 64 de 64 testes; vender carta e sobras; pedidos falsos não pagam; mochila cheia sem auto-venda não dá craque e com auto-venda dá; marcação salva ao sair e entrar; tela em inglês.
- **Não testado:** celular, console, as outras línguas na tela e venda durante uma troca entre dois jogadores.
- **Limite conhecido:** com a mochila cheia e nada sobrando, ainda é preciso fundir, ampliar ou vender à mão. A tela avisa.
- **Continua faltando da 27:** as 15 badges (o Luis precisa liberar `assets/badges` no Studio) e reiniciar todos os servidores ao publicar.
