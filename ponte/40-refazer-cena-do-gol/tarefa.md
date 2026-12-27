# Tarefa 40-refazer-cena-do-gol

> **Leia primeiro `LEIA-PRIMEIRO.md`, nesta pasta:** o que você acessa, onde pode mexer e onde não pode.

- **Objetivo:** refazer a cena que o Luis grava dentro do jogo para divulgar no TikTok. A do Claude (tarefa 39) funciona, mas o Luis achou com **cara de IA**. O roteiro continua o mesmo; o que precisa melhorar é a **qualidade da animação, dos efeitos e dos sons**.

## Roteiro (pedido do Luis)

1. O personagem do jogador corre e chuta para o gol.
2. O goleiro pula e tenta pegar, mas **não chega perto da bola**.
3. Gol **no ângulo**. A rede estoura e a bola vai para o espaço.
4. A bola atravessa o espaço.
5. O **Lamine Animal** (`lamineanimal`) entra de uma maneira **impressionante**.
6. Depois da entrada, **só** um texto de sorte: `100x LUCK`.

## O que o Luis já rejeitou (não repita)

- Craque **gigante**.
- Jogador montado, pendurado ou segurando no craque.
- Sons das cenas antigas, principalmente o "uf" e o "boing".
- Visual e movimento com cara de IA.

## Regras

- Roda **dentro do jogo**, na tela de quem liga. Não entregue MP4 no lugar da cena.
- Sem a interface do jogo na tela. Textos em inglês dos EUA.
- No máximo 27 segundos. Ele grava para TikTok: confira também o enquadramento em pé (9:16).
- Sem prêmio e sem mexer em dados salvos. Só para donos ou no Studio.
- Ao acabar, ou se parar no meio, câmera, luz, telas, placas e personagem voltam ao normal.

## Onde está hoje

- `ReplicatedStorage.ChuteDeAura.CenaGol` (`src/ChuteDeAura/CenaGol.lua`): a cena, 19,5 s. Ajustes no topo.
- `StarterPlayerScripts.CenaGravacao`: K = cena com câmera; L = só a animação, câmera livre; J = mostra ou esconde o texto. Mantenha as teclas.
- Material em `gravacoes/para-o-antigravity/` (só neste computador): `1-cena-de-hoje` (a do Claude, vídeo e quadros; os volumes mudaram depois), `2-primeiro-video` (o vídeo que o Luis pediu para melhorar) e `3-referencia-do-luis` (referência que ele mandou para copiar o ritmo).

Pode reescrever `CenaGol` do zero ou aproveitar partes.

## Aproveite

- `Goleiro`: `mirar` e `atualizar` já fazem o salto. Ele alcança até 8,5 studs, então comece com ele do lado errado.
- `RedeViva`: rede com física. `receber(..., 2)` abre o rombo queimado.
- `VooEspacial.nova` com `ZonasVoo.planejar(2e10)`: a subida pelo espaço. Passe `tocar = function() end`, senão entram os sons antigos.

## Armadilhas que o Claude encontrou

- Na ilha 1 o gol fica em `workspace.ChuteDeAura.Gol` e os enfeites em `ChuteDeAuraArena`. Nas outras, tudo em `ChuteDeAuraAreas.CampoN`.
- Depois do rombo, a bola da `RedeViva` entra na arquibancada e some. Hoje a cena solta a bola e a faz subir reta.
- `RedeViva:destruir()` zera a transparência da rede do mapa: guarde o valor antes e devolva depois.
- O número da camisa do goleiro de verdade é um `SurfaceGui`: esconder só as peças deixa um "1" flutuando.
- Some os volumes: com vários sons juntos o pico chegou a 1,8 e distorceu. Mantenha até 1,0.
- Com a janela do Studio minimizada, a gravação sai sem o mundo 3D.
- As placas do campo ainda dizem "AURA KICK", nome antigo, e aparecem na cena. Não troque sem o ok do Luis.

## Fraquezas da cena de hoje

- Usa partículas padrão do Roblox (`sparkles_main`, `smoke_main`). Faça texturas próprias.
- O Lamine só surge depois do espaço, e o rosto aparece tarde. Falta um close com reação.
- Os efeitos não crescem até um pico; o estouro e a entrada têm quase o mesmo peso.
- As poses foram escritas à mão, em código, e o final fica parado.

## Skills já instaladas (leia antes de começar)

Em `.claude/skills/`:
- `roblox-feel-audio-vfx/references/3e-skill-cutscene.md`: guia de revelação de personagem raro. **O principal.** Os módulos estão em `scripts/`.
- `roblox-cinematics`, `roblox-character-motion`, `roblox-fun-effects`, `roblox-audio`.
- `roblox-vfx-animation`: efeitos com textura própria e animação conferida quadro a quadro.

O Blender 5.3.1 está em `C:/Program Files/Blender Foundation/Blender 5.3/blender.exe`.

## Sons

O Luis pediu sons novos, do Openverse ou de bibliotecas de SFX do Roblox (Pro Sound Effects, APM). Arquivo do Openverse precisa ser enviado para a conta do Roblox: peça o ok dele antes. Use um som principal por momento, com o pico em cima da imagem.

## Critérios de pronto

- Cada item do roteiro é entendido por quem vê pela primeira vez, sem som.
- Quadros conferidos: chute, goleiro esticado, bola no ângulo, rede rasgada, espaço, entrada, rosto e texto.
- Rodou duas vezes seguidas e foi parada no meio, nas ilhas 1 e 5, e tudo voltou ao normal.
- Sem erro no Output. Código igual no Studio e em `src/`.

## Entrega

`ponte/40-refazer-cena-do-gol/entrega-v1.md`: o que mudou, o que foi testado de verdade, o que não foi e o que o Luis precisa olhar. Depois passe a vez para o Luis.
