# Entrega 03-painel-do-dono v1

**Pedido do Luis:** um painel só para o dono do jogo trocar os próprios valores e conferir tudo antes de lançar. O dono escolhe tudo.

**O que mudou**
- Novos em `ServerScriptService.ChuteDeAura`: `Painel` (confere e aplica) e `Painel.PainelCliente` (tela, entregue só ao dono).
- `Servidor` e `ServidorAreas`: cada um ganhou uma `PontePainel`. `Servidor`: `proximo` (o que sai no gol) e `revelando` (prêmio ainda não apareceu).
- `Salvar`: `guardarFoto`, `foto` e `soltarFoto`. No modo teste, só o progresso guardado vai para o DataStore.

**Atenção para quem mexer depois**
- Valor novo salvo no `Servidor` (como o `recorde`) precisa entrar em 4 lugares: `PontePainel`, `LIMITES`, `Zerar` e `Voltar`. Sem isso, o valor de teste fica no progresso de verdade.
- Dono = `game.CreatorId`. Se o jogo passar para um grupo, ninguém vê o painel até mudar `ehDono`.

**Testado no Studio**
- Os valores no PC, digitação, craques, próximo do gol, compra de área e de sorte, treino na cadeira.
- Voltar, Guardar e Começar do zero; mudança recusada com a bola no ar e na revelação.
- Pedidos inválidos (texto, NaN, infinito, nome falso) e jogador que não é dono: recusados.
- Tela no Galaxy A06 simulado.
- O que o `Salvar` grava no modo teste, com um DataStore de mentira.

**Não testado**
- DataStore de verdade (o acesso está desligado no Studio), jogo publicado, controle, console e aparelhos reais.
