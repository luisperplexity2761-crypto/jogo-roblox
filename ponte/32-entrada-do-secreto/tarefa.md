# Tarefa 32-entrada-do-secreto

- **Objetivo:** hoje o Secreto usa a mesma roleta dos outros, só que mais longa, e o jogador sente que "só demora". Ele precisa ter uma cena de cinema só dele: o craque entra no estádio no escuro e as luzes o revelam.

## A cena (pedido do Luis)

Vale para todo gol que dá Secreto, tenha a bola ido ao espaço ou não. O ovo racha como hoje (3,8 s). A cena começa quando ele abre e **substitui** a roleta longa e a silhueta parada. Não some as duas.

| Tempo | O que aparece | Som |
|---|---|---|
| 0,0 a 2,0 | A roleta de silhuetas gira e freia | cliques |
| 2,0 a 3,0 | Para numa **silhueta preta** e carimba **SECRETO**. Use uma silhueta genérica, igual para os seis, para não entregar quem é | batida forte |
| 3,0 a 4,0 | Corta para o **personagem do próprio jogador**, no círculo de chute, de frente e da cintura para cima. Ele olha para os lados, coça a cabeça, e 3 ou 4 **interrogações pequenas** pulam em volta da cabeça dele | um "hã?" curto e um pop por interrogação |
| 4,0 a 4,6 | As interrogações viram **uma só, que cresce até tomar a tela inteira** e vira a passagem para a próxima imagem | subida grave e batida |
| 4,6 a 5,5 | **Entrada do estádio** do campo atual, vista de baixo, com a câmera avançando para o portão. As luzes se apagam | torcida some, disjuntor |
| 5,5 a 6,1 | **Breu.** O craque já está andando, mas não se vê nem a silhueta | só passos |
| 6,1 a 7,6 | **4 lâmpadas acendem, uma a uma**, enquanto ele anda até a câmera: 1ª chuteiras, 2ª pernas, 3ª corpo e número, 4ª quase o rosto | estalo por lâmpada, cada vez mais forte |
| 7,6 a 8,0 | Pausa curta. Todos os refletores acendem e ele aparece **por completo** | silêncio, explosão, torcida |
| 8,0 a 13,0 | **Animação própria do craque, 5 segundos.** O cartão (nome, SECRETO, NOVO!, ganhos) entra logo no começo | som de gol |

**Total: 13 segundos depois que o ovo abre** (3 da silhueta + 5 da entrada + 5 da animação do craque). O ovo rachando, 3,8 s, vem antes e não muda.

Os três blocos (3, 5 e 5 segundos) foram definidos pelo Luis. Dentro de cada bloco, ajuste o ritmo se ficar melhor. A interrogação só existe no Secreto. Antes das lâmpadas, a tela só pode dizer que é SECRETO, nunca quem é. Nome e cartão só depois da última luz.

## Os 6 secretos e a animação de cada um

São os da posição 20 de cada campo em `Config.Campos`. **O rótulo do `Elenco` engana:** `Config.Faixas` troca a raridade, e Maradonut, Mexe e Reinaldo não são secretos.

Hoje três deles repetem `robo` e dois repetem `soco`. As ideias abaixo são sugestões do Claude; pode melhorar, mas as seis precisam ser bem diferentes e claras. Cada uma dura 5 segundos: começo, golpe principal e pose final parada.

| Campo | id | Bordão | Animação sugerida |
|---|---|---|---|
| 1 Campinho | `teioso` | Peguei a bola na teia. | Agacha, lança uma teia com a mão, puxa a bola e a segura |
| 2 Praia | `dimbale` | Perna boa? As duas. | Embaixadinha trocando de perna, para a bola e aponta para as duas |
| 3 Neve | `endricaco` | Pequeno só no RG. | Bate no peito, flexiona os braços e pisa forte, com onda no chão |
| 4 Vulcão | `zicoria` | Falta? Já é gol. | Ajeita a bola, dois passos, cobra a falta perto da câmera e abre os braços |
| 5 Galáxia | `lamineanimal` | Dever de casa: 3 gols. | Dribla para os lados, mostra 3 dedos e cruza os braços |
| 6 Reino | `puskanhao` | Canhota de canhão. Bum! | Carrega a perna esquerda, chuta com recuo de canhão e sopra a chuteira |

## Como encaixar

- Função `revelar(r, placar)` do `Cliente`. O chute com e sem espaço passa por ali. Desvie só quando `Config.Raridades[craque.raridade].ordem == 6`, depois que o ovo abre.
- Crie um módulo novo, `ReplicatedStorage.ChuteDeAura.EntradaSecreto`, com todos os tempos no topo em `-- >>> AJUSTE AQUI <<<`.
- Reaproveite `Modelos.craque`, `AnimaCraque.andar` (caminhada), `RoletaCraque` (silhuetas e `cena:cartao`) e `Efeitos`. `cena:parar()` carimba a raridade: aqui ele entra aos 2,0 s.
- As seis animações ficam no módulo novo. **Não troque o campo `festa`**, que também é usado pelo craque que segue o jogador e pelas silhuetas.
- **Entrada:** portão em X do campo, Z -15 (`PilarPortao` a 15,5 studs para cada lado e `CornijaPortao` em Y 28,8). Igual nos 6 campos: `ChuteDeAura.Arquibancada.Casca` no campo 1 e `ChuteDeAuraAreas.CampoN.Estadio` nos outros. Posição a partir de `localChute()`: Z +45.
- O streaming está ligado: peça a região antes, durante o ovo, e tenha um plano B se ela não chegar (por exemplo, um corredor montado localmente).
- **O jogo é de dia** (ClockTime 12,9). Só escurecer o `Lighting` pode não dar breu. Pode usar um corredor fechado montado localmente, igual nos 6 campos, com lâmpadas próprias. Confira que o craque some mesmo.
- Tudo só na tela de quem ganhou. Os outros jogadores não veem luz apagada nem o craque.

## O personagem do jogador

- É o avatar de verdade de quem ganhou, com as roupas e acessórios dele. Precisa funcionar em R6 e R15 e com avatares de tamanhos diferentes: enquadre pela cabeça.
- Pode usar o próprio personagem ou uma cópia local. Se usar o próprio, a pose e as interrogações não devem aparecer para os outros jogadores, e ele volta à pose e ao lugar normais no fim.
- Se o personagem não existir na hora (morreu ou está renascendo), pule este trecho e comece direto na interrogação gigante, mantendo o tempo total.
- `Poses` já anima o personagem do jogador: veja se dá para aproveitar.

## Regra do servidor (cuidado principal)

- O servidor solta o prêmio e **anuncia o craque para todos** em `tempoOvo + Config.tempoSilhueta(6) + 1,1` segundos. Se a cena demorar mais que isso, o nome vaza antes da revelação.
- `Config.tempoSilhueta(6)` precisa ser igual ao tempo entre o ovo abrir e o craque aparecer por completo. Com a tabela acima, muda de 7 para **8**. Se mudar o ritmo, mude junto.
- O cartão precisa entrar até 1 s depois de ele aparecer. Os 5 s da animação vêm depois da revelação e não entram nessa conta.
- Se o aparelho travar, a cena segue o relógio e corta caminho; não atrasa.
- A roleta calcula a duração por esse mesmo número: passe 2,0 s para ela no Secreto.

## Casos extremos

- **Repetido:** continua podendo pular com toque, clique, [E] ou X, em qualquer ponto da cena, e respeita "pular repetidos". Pulou, vai direto ao craque com o cartão.
- **Primeira vez de cada secreto** (`r.novo`): nunca pula, nem com toque, tecla ou "pular repetidos".
- **Passe Craques em Triplo:** `mostrarTrio` continua aparecendo depois da cena.
- **`ui.calmo`:** sem piscar forte, com clarão e tremor fracos. Para todos, no máximo 3 piscadas de tela inteira por segundo.
- **Fim da cena, personagem morto ou erro no meio:** câmera, luzes, sons e interface sempre voltam ao normal. `MundosCeu` e `AmbienteVoo` também mexem no `Lighting`: guarde e devolva os valores que encontrou.
- **Textos:** todo texto novo que o jogador vê precisa de linha em `TextosJogo` (o jogo abre em inglês). A interrogação não precisa.

## Pode mexer em
`EntradaSecreto` (novo), `revelar` no `Cliente`, o sexto número de `Config.tempoSilhueta` e, só se precisar, `RoletaCraque`, `TextosJogo` e `Poses`.

## Não mexer em
`Servidor`, sorteio e chances, dados salvos, as outras 5 raridades, a interface fora da cena e o mapa salvo. Não gastar créditos nem Robux.

## Antes de gravar no Studio
1. O mapa é Team Create e pode haver um Play aberto. Não pare um Play que você não abriu; peça ao Luis.
2. Compare o `Cliente` do Studio com `src/ChuteDeAura/Cliente.client.lua`. Se forem diferentes, avise antes de gravar.
3. Guarde uma cópia do que for mudar em `ServerStorage.Backup_Antes_da_Entrada_do_Secreto`.
4. Leia `.claude/skills/roblox-vfx-animation/SKILL.md`.
5. No fim, exporte os módulos mudados para `src/ChuteDeAura/`.

## Como testar (computador)
Celular e console só se o Luis pedir. No painel do dono, escolha o craque como o próximo do gol e faça gol no campo dele. Não toque em GUARDAR.

1. Os 6 secretos, cada um no seu campo, gravados em vídeo do começo ao fim.
2. Um chute que fura a rede e vai ao espaço e um que não vai.
3. Primeira vez: tentar pular e confirmar que não dá. Repetido: deixar passar, pular no breu e usar "pular repetidos".
4. Triplo, se der para ligar no teste.
5. O anúncio e o prêmio só saem depois que o craque aparece.
6. Um Comum e um Mítico continuam iguais a antes.
7. Depois da cena: câmera, luz, som e interface normais, chute seguinte funcionando e nenhum erro no Output.

## Fica pronto quando
- O personagem do jogador aparece confuso, com as interrogações, antes da interrogação gigante.
- No breu não dá para ver nem o contorno, e cada lâmpada mostra um pouco mais.
- As seis animações são diferentes entre si.
- O nome nunca aparece antes do craque.
- A entrega diz o que foi testado de verdade e o que não foi.
