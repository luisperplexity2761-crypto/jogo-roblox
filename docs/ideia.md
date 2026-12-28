# Ideia do jogo

## Decidido pelo Luis em 25/12/2026
- O tema é **futebol**: lançar a bola e revelar **craques de futebol**.
- **Nome do jogo: "Kick an Egg for Soccer Players"** (26/12/2026).
- O Luis cuida da **interface (UI)**.
- Estilo da interface: ícones coloridos com contorno grosso, como nos kits da UIverse (créditos em `docs/ferramentas.md`).
- Por enquanto é só um esboço.
- Treino da força do chute: **cadeira extensora nos 6 campos**. Sentou, treina sozinho, devagar (1 repetição a cada 5 s, decisão do Luis em 26/12/2026); tocar no verde dobra e deixa as próximas 2 repetições rápidas (1,6 s). Quem erra uma vez não perde o ritmo; quem para volta aos 5 s. O passe Treino Perfeito mantém o ritmo rápido sozinho. Números em `RitmoParado` e `Embalo`. Cada cadeira tem peso fixo, 4 pesos por campo e 1 cadeira de cada, que várias pessoas usam ao mesmo tempo (cada um se vê sozinho nela). O multiplicador é o ganho base e só cresce de campo em campo: x2 a x4 no Campinho até x110 a x240 no Reino. Começo fácil para segurar o jogador e final um pouco mais demorado. Pesos maiores pedem poder mínimo. Números em `ConfigCadeiras`.
- **Sorte da bola sem sorteio:** a altura dá de 1X a 10X, e a Sorte do jogador (loja, aura, craques e renascimentos) multiplica isso até 100X. Só chega a 100X com altura e Sorte no máximo. Números em `PatamaresSorte` (`ZonasVoo`), `SorteCheia` e `CurvaSorte` (`Config`).
- **Superchute:** com poder de 10 vezes a resistência da rede do campo, a bola vai reta, sem anéis e sem goleiro, fura a rede e segue rápido para o espaço. Vale como se tivesse passado pelos 3 anéis. Números em `SuperVezes` e `DuracaoSuper`.
- **Sorteio puro (26/12/2026):** cada gol é um sorteio novo e independente. O multiplicador aumenta a chance do Secreto na mesma proporção (20X = 20 vezes), e errar vários seguidos não muda nada. A única ajuda é o pity, que não mexe na chance do Secreto. Continuam, por serem prêmios anunciados: o Secreto do 7º dia do prêmio diário e o evento Eclipse.
- **Pity (26/12/2026):** Epic Pity (25), Legendary Pity (250) e Mythic Pity (1.500). São craques seguidos sem aquela raridade ou melhor; ao encher, ela vem garantida. O contador aparece na aba CRAQUES, fica salvo e vale para todos os mundos. Com Craques em Triplo, cada craque conta 1. Limites escolhidos pelo Claude, à espera do Luis; números em `Config.Pity`.
- **Só a força fura a rede (26/12/2026):** a sorte não ajuda mais a bola a ir para o espaço. O Secreto não depende do espaço: pode sair em qualquer gol, com chance menor quando a rede segura. Número em `SorteRedeTeto` (`Config`), agora 0.
- **Distância proporcional à força:** com 500 de força, que fura a rede do Campinho, o melhor chute chega a 100 m. O dobro de força dá o dobro de metros. Número em `MetrosNaRede` (`ZonasVoo`).
- **Risco arco-íris:** no meio da faixa verde, bem fino. Quem acerta tem 90% de chance de o goleiro não alcançar a bola e 30% mais sorte no craque. Goleiro mais forte que o jogador continua pegando.
- **Voo:** subida um pouco mais rápida e queda bem mais rápida, com efeito de meteoro. Tempos em `ZonasVoo.planejar`.
- **Força dos craques:** o craque em campo (o capitão) multiplica a força ganha no treino, na cadeira e nas ilhas. Não aumenta o chute. De x1,2 (Comum do Campinho) a x6,6 (Secreto do Reino). Reservas e edições não contam. Número em `Config.TreinoCraque`.
- **Boost de velocidade de correr**, comprado com moedas na Loja: 10 níveis, de 16 até o limite de 100. Números em `ConfigVelocidade` (preços são proposta do Claude).
- **Boosts de Robux (26/12/2026):** o Luis quer o jogo bem pay to win. 5 tipos (Chute, Treino, Dinheiro, Sorte e Tudo), de x2 a x5, em ordem e para sempre. O nível maior substitui o menor e o resultado multiplica o passe da loja (x3 com o dobro = x6).
  - **Preços em Robux (26/12/2026):** compra progressiva. Avulsos 3, 5, 7 e 9, ou x5 direto por 18; Tudo 9, 15, 21 e 27, ou x5 direto por 54. Números e ids em `Boosts`.
  - **Developer products:** os boosts são 25 produtos, que devem ficar escondidos (Unlisted) para ninguém pular níveis pela página do jogo. O módulo `Compras`, no servidor, confere o recibo e guarda a compra. **À venda desde 26/12/2026.** Os 25 passes antigos ficam fora de venda. Compras únicas, como Double Coins e Double Training, continuam game passes.
  - **Onde aparecem:** na cadeira, só força (Treino e Chute). Chute também ao lado da barra. Sorte em pop-up no espaço e Dinheiro em pop-up depois do gol, no alto da tela e sem insistir. Quem minimiza ou recusa vê só uma caixinha no alto, que reabre com um toque. Tudo, Dinheiro e Sorte na aba PASSES. Tempos dos pop-ups em `OfertasUI`.
- **Passes da loja (26/12/2026):** os 16 passes da aba PASSES existem no Roblox e estão à venda, além do Emotes VIP. Os 25 boosts foram postos à venda em 26/12/2026, com o ok do Luis. Números em `Passes`.
- Treinar fora do jogo (ganho offline): fica para depois. Não burlar a desconexão de 20 minutos do Roblox.
- **Menu de comemorações (emotes):** kit da UIverse adaptado, no botão do topo ou na tecla B. Os 17 emotes estão grátis; vender VIP ainda não foi decidido.
- **Ganhar o craque:** roleta de silhuetas que freia e para no craque, mostrando a raridade (Comum a Secreto) e, embaixo, o "1 in X" de cada um. Quando para, o "1 in X" do craque sobe de 1 até a chance dele, como no vídeo de referência, e aparece de novo no cartão final (o Luis pediu de volta em 2026-12-26). O número é a chance base, sem contar a sorte do chute. Ajustes em `RoletaCraque` e `Config.tempoSilhueta`.
- **Servidor de 8 pessoas (26/12/2026):** o limite por servidor caiu de 50 para 8. É configuração do place no Roblox, não código; quando lota, o Roblox abre outro servidor sozinho.
- **Fusão fora da ilha 1 (26/12/2026):** a máquina só existe na ilha 1. Nas outras ilhas há um botão FUSÃO embaixo do TREINAR, que abre a mesma janela; a cena acontece na ilha do jogador, com uma cópia temporária da máquina. Na ilha 1 continua sendo preciso ir até a máquina.
- **Entrada do Secreto (26/12/2026):** quem ganha um Secreto vê uma cena própria: o personagem do jogador confuso, com interrogações na cabeça, interrogação gigante, entrada do estádio, craque chegando no escuro, lâmpadas acendendo aos poucos e uma animação própria de cada um. São 13 segundos (3 da silhueta com SECRETO, 5 da entrada e 5 da animação); na primeira vez de cada secreto não dá para pular. Ainda não foi feita: tarefa 32, com o Antigravity.
- **Cena completa do Secreto (27/12/2026, começa só com o Lamine Animal):** depois do gol normal, a tela corta para uma cena de cerca de 28 s. O personagem de quem ganhou refaz o chute em câmera lenta, a rede estoura, a bola vai ao espaço com a sorte real daquele gol, e o craque dribla, marca e comemora num campo de futebol próprio, fora do estádio. No fim aparece a carta.
  - O sorteio não mudou, e o craque é guardado no servidor antes da cena. Na primeira vez não dá para pular; repetido, sim.
  - Gráficos leves usam um campo com menos peças. Avatar R6, modo calmo ou demora para montar caem na entrada antiga.
  - Os outros 6 Secretos continuam com a entrada antiga até o Luis aprovar a do Lamine. Ajustes em `CenaGol` e `Config.CenaCompleta`.
  - Só recursos do jogo, sem Blender (decisão do Luis).
- **Céu pintado:** fundo 2D no estilo dos vídeos do Ricks (céu azul limpo, nuvens fofas, montanhas em camadas, cidade e mar). Um céu próprio para cada um dos 6 mundos (os temas de cada um são escolha do Claude, à espera do Luis). Desenhos e cores em `assets/ceu/temas.py`.
- **Equipe fora do top:** quem usa o painel muda os próprios números, então não aparece no ranking do mundo, no do servidor nem na lista de jogadores. Contas no módulo `Donos`, do servidor.
- **Línguas (26/12/2026):** o jogo abre sempre em **inglês dos EUA**, para o público global. Em Ajustes o jogador troca para português do Brasil, português de Portugal, espanhol ou francês, e a escolha fica salva. Língua padrão em `Tradutor.PADRAO`.
  - No código, os textos continuam em português. **Todo texto novo que o jogador vê precisa de uma linha em `TextosJogo`**; fala de craque vai em `TextosCraques`. Sem isso, aparece em português para todos.
  - Os nomes dos craques são paródias em inglês, iguais em todas as línguas (26/12/2026). Lamine Animal ficou como estava, por decisão do Luis. Eles não são traduzidos, e o painel do dono fica em português.
- **Index do Stars (26/12/2026):** aba INDEX com Normal, Gold e Diamond (6 ilhas e 5 raridades em cada) e Secret. Secreto não conta nos indexes comuns.
  - Cada index dá moedas, cristais e um **craque exclusivo**; o mesmo index em Gold ou Diamond dá o mesmo craque nessa edição. O secreto do Reino é o **Ferenc Puskannon**.
  - **Prêmios especiais:** Impossible dá o **King Pelegend** (Pelé), All Stars dá o **Neymarvelous 2011** (nas três edições) e os 6 secretos dão o **Euseboom** (Eusébio). O Neymarvelous Jr continua no sorteio do Reino. Quem já ganhou o King Pelegend fica com ele. Treino x20, x15 e x17 (números do Claude, no rework pedido pelo Luis em 26/12/2026).
  - **Prêmios misteriosos:** King Pelegend e Neymarvelous 2011 aparecem só como "???", sem nome nem rosto, até o jogador ganhar. O treino e as moedas ficam visíveis. Marca `misterio` em `Config.Exclusivos`.
  - O que já foi descoberto fica salvo para sempre. Craque recebido em troca não conta, e exclusivo não pode ser trocado.
  - **Chance mínima:** com sorte alta, quem não é secreto fica com uma chance mínima por gol: de 1% no mundo 1 a 0,4% no mundo 7. Antes, os comuns sumiam. Número em `Config.PisoChance`.
  - Prêmios e badges em `Index`; força dos exclusivos em `Config.Exclusivos`. Imagens das 15 badges em `assets/badges`.
- **7 mundos e 140 craques (26/12/2026):** o jogo vai só até a Terra dos Doces (mundo 7), com 20 craques por mundo. Isto vale no lugar do que diz "6 ilhas" ou "6 secretos" acima. Do Vale dos Dinossauros em diante, tudo fechado e fora do index; os mapas continuam guardados.
  - Saíram 17 craques pouco conhecidos fora do Brasil (como Arrascaeta, Pedro, Weverton e Gabigol) e entraram nomes mundiais (como Benzema, Figo, Agüero e Cole Palmer). Quem já tinha a carta continua com ela, marcada como fora do sorteio. Lista em `Config.LugarAntigo`.
  - **Dificuldade por mundo (rework de 26/12/2026):** de Épico para cima, o "1 em X" é multiplicado por 1 / 1,2 / 1,6 / 2 / 3 / 4 / 5, do mundo 1 ao 7. O Secreto vai de 1 em 100.000 a 1 em 500.000. Números em `Config.Dificuldade`.
  - **Prêmio do index de cada mundo:** proporcional ao mundo. Normal: de 1.500 moedas e 100 cristais (mundo 1) a 23,4 milhões e 500 cristais (mundo 7). O craque exclusivo é sempre mais forte que o Secreto do mundo: treino x3,4 / 4 / 4,8 / 5,8 / 7 / 8,5 / 10,5.
  - **Coleções dos 7 mundos**, da mais fácil à mais difícil: Comum x9, Raro x9,5, Épico x11, Lendário x12, Mítico x13, Completo x15, Secreto x17 e Impossível x20. Moedas e cristais seguem a mesma ordem. Números em `Config.Exclusivos` e `Index.Premios`.
  - O craque exclusivo do index do mundo 7 é o **Franck Blueberry** (Ribéry) (escolha do Claude, à espera do Luis).
- **Rework das moedas (26/12/2026):** estava fácil demais, porque o bônus de moeda do craque vinha do treino ao quadrado (até +36.100%). Agora moeda e treino são separados, e o treino dos craques não mudou.
  - Craques normais: de +4% (Comum) a +100% (Secreto) no mundo 1, e 15% maior a cada mundo. Exclusivos do Index: de +120% (mundo 1) a +950% (King Pelegend). Números em `Config.MoedasCraque`.
  - Portais 2 a 7: 1.000, 12 mil, 90 mil, 600 mil, 5 milhões e 40 milhões. Só o 7 ficou igual.
  - Moedas em dobro no chute perfeito, passes, boosts, saldos salvos e mundos já abertos não mudaram.
- **Venda de repetidos e auto-venda (26/12/2026):** aba VENDER no Time. Vender paga moedas pela raridade, pela ilha e pela edição, e nunca apaga o Index.
  - **Auto-venda:** o jogador marca as raridades (Comum a Mítico) e o que sobra sai depois de cada gol. Gold, Diamond, Secretos e Exclusivos nunca saem sozinhos.
  - **Guardar para Gold e Diamond** (ligado de fábrica): guarda até 15 cópias de quem falta em Diamond. Desligado, fica 1 cópia de cada.
  - Exclusivo não pode ser vendido, e quem está em campo fica com pelo menos uma cópia. O preço conta só até a melhor ilha do jogador. Números em `Venda`.
- **Cenário externo e ilhas novas (26/12/2026):** o lado de fora do muro dos mapas é detalhado, sem área lisa. Fica em `workspace.ArredoresMundos`, feito por `ConstrutorArredores`. As ilhas 7 (Terra dos Doces) e 8 (Vale dos Dinossauros) estão montadas, mas **fechadas**: preços, craques e abertura ainda não foram decididos.
- **Baú do grupo LJN Studio (26/12/2026):** placa com baú ao lado do portão do Campinho. Quem entra no grupo do Roblox abre o baú uma vez e ganha 200 moedas (vezes o prêmio da melhor ilha), 50 cristais e um craque exclusivo, além de **+10% de moedas** em todo gol enquanto estiver no grupo.
  - O craque é o **Eljay Ennes** (nome e visual são do Claude, à espera do Luis). Vale o mesmo que um Raro da ilha 3: treino x1,6 e +13% de moedas. Não pode ser trocado nem vendido e não conta no Index.
  - Números em `Grupo`; quem confere e entrega é o `GrupoServidor`. A placa é refeita por `ConstrutorGrupo`.
  - **Passagem do jogo para o grupo:** o número do grupo e a conta do dono (`Donos.DONO`) são fixos, então o baú e o painel não dependem de quem é o dono do jogo.
- **Tela de carregamento e gráficos leves (26/12/2026):** ao entrar, barra de carregamento e a escolha PC ou MOBILE. Só o clique em MOBILE liga os gráficos leves; nada liga sozinho.
  - O selo RECOMMENDED aparece no MOBILE para quem está no toque ou com PC fraco. O Roblox não informa o hardware: PC fraco é uma estimativa, abaixo de 45 quadros por segundo logo depois de carregar. Números em `TelaCarregamento`.
  - Os gráficos leves escondem 65% da torcida (que é uns 80% do peso da tela) e param a animação dela, e tiram sombras, raios de sol, neve, brasas e parte das partículas. Também dá para ligar e desligar em Ajustes. Números em `GraficosLeves`.
  - A escolha não é salva: pergunta a cada entrada, porque a mesma conta joga em aparelhos diferentes (escolha do Claude, à espera do Luis).
- **Painel do dono:** o dono e as contas liberadas em `Donos.PAINEL` mudam os próprios valores para testar. O teste não é salvo, a não ser que o dono toque em GUARDAR.

## O que já existe no mapa (Studio, "Chute um ovo")
- Protótipo **Chute de Aura**: barra de força, voo com anéis, goleiro, gol e craques inventados por raridade. Cópia do código em `src/ChuteDeAura/`.
- O progresso é salvo pelo módulo `Salvar`.
- **Conflito a resolver:** o pedido original era distância em metros; o protótipo é gol com goleiro.

O que está abaixo é anterior a essa decisão.

## Pedido do Luis
- Jogo no estilo do vídeo de exemplo: ação simples, muitas animações, efeitos e revelação de pet.
- Ação escolhida: chutar um ovo.
- O ovo vai **para a frente**, não para cima. O resultado é a **distância em metros**.
- Muitas animações.

## Proposta do Claude (ainda NÃO confirmada pelo Luis)
- O ovo está vivo, tem perninhas e não quer ser chutado.
- Ciclo: treinar a perna, acertar o "PERFEITO!", chutar em câmera lenta, voar para a frente, quicar no tempo certo, chocar, ganhar dinheiro com o pet.
- Quanto mais longe, mais raro o pet.
- Ovo gigante que o servidor todo chuta junto.

## Primeira versão proposta
Um ovo, barra de força, chute em câmera lenta, 3 cenários com quique e 5 pets. Sem loja, trocas ou eventos.

## Cuidados
- O voo precisa depender do jogador, não ser só assistir.
- Não copiar nomes, modelos, ícones ou mapa do jogo de exemplo.
- Já existem jogos parecidos: precisamos de um diferencial claro (ver abaixo).

## Jogos parecidos (busca no Roblox em 25/12/2026)
| Jogo | Jogando na hora | Visitas | Direção |
|---|---|---|---|
| Throw An Egg Into Space (parece ser o do vídeo de exemplo) | 60 mil | 154 milhões | Para cima |
| Kick a Lucky Block | 4 mil | 2 bilhões | Distância |
| Kick an Egg to Space | 650 | 666 mil | Para cima |
| Fly Kick an Egg | 258 | 15 mil | Distância |
| Kick An Egg For Animals | 90 | 77 mil | Distância |
| Kick An Egg | 23 | 1,4 milhão | Distância |

## Falta decidir
- O que o jogador faz enquanto o ovo voa.
- Ovo vivo ou ovo normal.

