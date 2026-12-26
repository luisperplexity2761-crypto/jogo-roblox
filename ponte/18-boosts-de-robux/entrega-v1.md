# Entrega 18-boosts-de-robux v1

- **O que mudou:** módulos novos `ChuteDeAura.Boosts` (níveis, preços, ids e contas) e `ChuteDeAura.BoostsUI` (janela). Botão BOOSTS no `ClienteCadeiras`. O efeito entra em `Passes.forca` (chute), `ServidorAreas.treinar` (treino) e `Servidor` (dinheiro e sorte). A posse é conferida no servidor, em `Extras`. Backup: `ServerStorage.Backup_Antes_dos_Boosts`.
- **Testado de verdade (Studio, PC):** 6 testes das contas; treino x5 com a loja (4 x 1,2 x 2 x 5 = 48 por repetição); dinheiro x5 (43 virou 215); sorte (2,04 x 2 x 5 = 20,4); botão, janela, ordem dos níveis e nível máximo. Pedidos inválidos ao servidor foram ignorados.
- **Não testado:** compra de verdade (os 20 passes ainda não existem), botão VER CHANCES desta janela, bloqueio por região, celular, console e controle.
- **Como o Luis testa:** Play, sentar na cadeira, BOOSTS, botão roxo TESTAR (de graça, só no Studio e só naquele teste).
- **Para vender:** criar os 20 passes, colar cada número em `id` no módulo `Boosts` e publicar. Com `id = 0` nada aparece para os jogadores.
- **Dúvidas e riscos:** x5 em tudo mais a loja deixa o jogo curto. No Roblox, Moedas em Dobro custa 149 e Treino em Dobro custa 199: caros perto dos boosts.
- **Cópia em `src/`:** os arquivos exportados trazem também mudanças que a equipe já tinha feito no Studio (passes, cristais e auras). `SistemaAuras` e `LojaAuras` ainda não estão no repositório.
