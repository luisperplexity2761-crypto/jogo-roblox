# Entrega 22-popups-menores v1

- **O que mudou:** só `ChuteDeAura.OfertasUI`. Pop-ups da Sorte e do Dinheiro com 78% do tamanho e no alto da tela. Botão de minimizar ao lado do X. Quem minimiza, recusa, desiste da compra ou deixa passar vê uma caixinha no alto à esquerda; tocar nela reabre. Backup: `ServerStorage.Backup_Antes_dos_Popups_Menores`.
- **Menos insistente:** o mesmo pop-up só abre sozinho de novo depois de 3 minutos (10 se tocou no X). Antes eram 45 segundos e 3 minutos.
- **Testado de verdade (Studio, PC):** um gol completo com os dois pop-ups, minimizar o Chute, reabrir a Sorte pela caixinha e minimizar de novo.
- **Não testado:** o X nesta versão, desistir de uma compra de verdade (os passes não existem), celular e console. O tamanho final da caixinha foi visto ao vivo, mas não depois de gravado.
- **Ajustes fáceis:** `TAMANHO`, `DESCANSO`, `RECUSOU` e `DURA`, no alto do `OfertasUI`.
