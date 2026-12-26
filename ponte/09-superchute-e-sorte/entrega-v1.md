# Entrega 09-superchute-e-sorte v1

**O que mudou**
- `Config.sorteBola(furo, metros, fator)` e `Config.fatorSorte(multSorte)`: altura até 10X, Sorte do jogador até 10 vezes mais. O servidor manda `fatorSorte` e a tela usa a mesma conta.
- `Config.superChute(poder, area)`: decidido no servidor. Sem anéis nem direção, 0,45 s até a rede, cena da rede em 0,8 s e subida com 70% do tempo.
- Botão mostra "SUPERCHUTE" quando está valendo. `Interface`: títulos não piscam mais "Label".
- `ZonasVoo_Test` atualizado. Antigo em `ServerStorage.Backup_Antes_do_Superchute`.

**Testado no Studio (PC)**
- Superchute com 5.000 de poder, solto fora do verde: gol direto, 4,91X sem Sorte.
- Sorte cheia e altura máxima: 100X no servidor e na tela.
- 16 de 16 testes automáticos.

**Não testado**
- Chute normal medido depois da mudança (o Luis estava usando o Studio; ele fez gols e não houve erro no console).
- Superchute nos campos 2 a 6 e com lag. Celular e console: só quando o Luis pedir.
