# Entrega 21-donos-fora-do-top v1

**Pedido do Luis:** quem tem o painel de dono não pode aparecer no top do mundo nem no do servidor.

**O que mudou**
- Módulo novo `ServerScriptService.ChuteDeAura.Donos`: uma lista só. `PAINEL` libera o painel e tira do top; `FORA_DO_TOP` só tira do top.
- `Painel` usa essa lista no lugar de `ADMINS`. Quem tinha o painel continua tendo.
- `Ranking`: a equipe não grava nota nova e as notas antigas não aparecem.
- `Servidor`: os números da equipe não aparecem na lista de jogadores do Roblox.
- `Festival`: a equipe não lidera a Copa do chute (os eventos estão desligados hoje).

**Contas fora do top:** o criador do jogo, nathan2445677, roblox_user_689553353, Dkzn33 e Zknathanboy (sem painel).

**Testado no Studio:** top de teste com as 5 contas e 2 jogadores comuns; só os comuns apareceram. O painel continua abrindo para o criador. Sem erros.

**Não testado:** a Copa do chute e o jogo publicado.

**Cuidado:** as notas antigas da equipe continuam no DataStore. Se RankForca for registrado na aba Global do Creator Hub, elas aparecem lá até serem apagadas.

**Voltar atrás:** `ServerStorage.Backup_Antes_dos_Donos_Fora_do_Top`.
