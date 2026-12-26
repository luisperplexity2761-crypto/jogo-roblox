# Entrega 36-ritmo-do-treino-e-moedas v1

O código está só no Studio: o `src` está atrasado em relação a ele. Cópia de antes em `ServerStorage.Backup_Antes_do_Ritmo_e_Moedas` (o texto de cada script, com o caminho no atributo `Caminho`).

**Treino**
- `ConfigCadeiras`: `RitmoParado = 5`, `Embalo = 2` e a função `instante`. `Ritmo` (1,6) agora é só a repetição rápida.
- `ServidorCadeiras`: decide o ritmo de cada repetição e avisa pelo atributo `CadeiraRitmo`. `VisualCadeira` estica o movimento e o verde junto.
- `ClienteCadeiras` e `TextosJogo`: o botão diz "verde: x2 e mais rápido", nas línguas do jogo.

**Moedas**
- `Config`: `MoedasCraque` e `moedasCraque`, usados por `Clube`, `Album`, `TimeUI` e `IndexUI`. `bonusCraque` ficou só para o treino.
- `ConfigAreas`: preço dos portais 2 a 6. `Grupo`: baú de 500 para 200. Códigos de presente: moedas menores.

**Testado (com o código novo, fora do Play)**
- Servidor da cadeira com relógio e jogador simulados, 5 min na cadeira x2: parado 60 repetições e +120; sempre no verde 184 e +736; acertando uma sim, uma não, 182 e +546; tocando cedo demais, igual a parado; com o passe, 184 e +736.
- Testes automáticos: 95 passaram e 1 falhou. A falha é antiga: `Clube_Test` espera a primeira meta de renascer em 500, e ela é 1000.

**Testado no Play (PC, perfil zerado de teste)**
- Cadeira: parado, uma repetição a cada 5 s; no verde, a cada 1,6 s; parou de acertar, mais 2 rápidas e volta a 5 s. Tecla Q e texto do botão em inglês certos.
- Portal 2: recusou com 999 moedas e abriu com 1.000. Placas dos 6 portais com o preço novo.
- Gol com o exclusivo do mundo 1: 347 moedas, igual à conta. Álbum e Time mostram +120%. Nenhum erro no Output.

**Não testado**
- Tela do Index, baú do grupo, códigos, celular, console, duas pessoas juntas e o ritmo de verdade nos mundos 2 a 7.
