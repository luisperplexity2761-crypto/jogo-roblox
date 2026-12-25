# Entrega 01-interface-futebol v2

**O que mudou**
- A interface nova está **ativa** no mapa (`ReplicatedStorage.ChuteDeAura.Interface`).
- PC, celular e console usam o mesmo arranjo. No PC tudo é menor: ajuste `ESTILO.fatorPC` (0.72).
- Menu: Loja (sorte e próxima área), Craques, Áreas, Campo (volta ao círculo), Ajustes (sons e efeitos) e Ajuda. Presentes saiu porque ainda não existe.
- `ClienteAreas` usa o mesmo botão e letra. A ligação entre as duas telas está explicada no topo de `Interface`.

**Testado no simulador do Studio**
- PC: menu, Loja, Ajustes (som desliga), Ajuda, Treinar, chute, gol e revelação. Sem erros no console.
- Galaxy A06: tela inicial e lista de campos.

**Não testado**
- Console nesta versão, controle, aparelhos reais, compra de sorte e compra de área.
- Os ajustes não ficam salvos quando o jogador sai.

**Voltar atrás:** a tela anterior está em `ServerStorage.Backup_Tela_Antes_da_UI_do_Luis`. O `ClienteAreas` de lá é de antes dos campos novos: não use.

**Para quem mexe no mapa:** o visual da tela é do Luis. Para telas novas, use `Interface.botao` e `Interface.FONTE`.
