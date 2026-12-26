# Entrega 26-boosts-como-produtos v1

- **O que mudou:** os 5 boosts são vendidos por 25 developer products, em ordem (x2 a x5) ou com o x5 direto. Módulo novo `Compras`: confere o recibo, guarda a compra num DataStore próprio e só então confirma ao Roblox. Mudaram também `Boosts`, `BoostsUI`, `OfertasUI`, `Extras` e `Boosts_Test`. Os 20 passes que estavam à venda foram fechados. Backup: `ServerStorage.Backup_Antes_dos_Produtos`.
- **Testado de verdade (Play no Studio, PC):** 10 testes das contas; recibos falsos no cofre de teste (x2, x3, recibo repetido, nível menor, produto desconhecido e jogador ausente); compra guardada depois de fechar e abrir; janela dos boosts mostra "COMING SOON" com os produtos fora de venda.
- **Não testado:** compra de verdade, preços reais e x5 direto na tela (só aparecem com os produtos à venda), pop-ups com preço, celular e console.
- **Para vender, nesta ordem:** 1) publicar o jogo; 2) pôr os 25 produtos à venda e conferir que estão Unlisted; 3) comprar um x2 e conferir se continua depois de sair e entrar. Vender antes de publicar faz a pessoa pagar sem receber.
- **Falta:** imagens dos produtos (as de `assets/passes` servem). O Luis precisa liberar essa pasta para envio no Studio.
- **Atenção:** o `Extras` exportado traz também o prêmio do dia 7 (Secreto garantido), mudança de outra sessão. `Premios` e `Servidor`, que completam essa mudança, estão no Studio e ainda não foram exportados.
