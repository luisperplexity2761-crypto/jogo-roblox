# Guia de acesso: tarefa 40

Para o Antigravity. Leia antes de `tarefa.md`. Aqui está o que você tem, o que precisa abrir, o que pode mudar e onde não mexer.

## 1. Antes de começar, confira

| Confira | Como | Se falhar |
|---|---|---|
| A vez é sua | `git pull --rebase` e leia `ponte/ESTADO.txt`: `VEZ: ANTIGRAVITY` | Pare e avise o Luis |
| Pasta certa | `C:\jogo-roblox` | Peça ao Luis para abrir nela |
| Conector do Studio | Liste os Studios abertos com o conector `Roblox_Studio` | Peça ao Luis: abrir o Studio e ligar "Enable Studio as MCP server" |
| Mapa certo | "Chute um ovo", placeId 86090042861463 | Não altere nada e pergunte |
| Janela do Studio visível | Ela não pode estar minimizada | Sem isso as imagens saem sem o mundo 3D |
| Play fechado | Se já houver um Play aberto, é do Luis | Pergunte antes de parar |

O conector do Studio está configurado para você, mas o registro do projeto diz que ainda não foi testado. Faça primeiro uma leitura simples.

## 2. O que ler, nesta ordem

1. Este guia.
2. `ponte/40-refazer-cena-do-gol/tarefa.md`: roteiro, o que o Luis rejeitou, armadilhas e critérios.
3. `gravacoes/para-o-antigravity/`: veja a cena de hoje, o primeiro vídeo e a referência.
4. `.claude/skills/roblox-feel-audio-vfx/references/3e-skill-cutscene.md`: o guia principal.
5. `.claude/skills/roblox-vfx-animation/SKILL.md`, começando por `references/tools.md`.
6. `src/ChuteDeAura/CenaGol.lua` e `src/StarterPlayerScripts/CenaGravacao.client.lua`.

Abra só quando precisar: as skills `roblox-cinematics`, `roblox-character-motion`, `roblox-fun-effects` e `roblox-audio`. A `roblox-gfx` é de capa, não desta tarefa.

## 3. O que você tem

| Item | Onde | Observação |
|---|---|---|
| Código do jogo | `src/` | O Studio está à frente do repositório em algumas partes. Se diferirem, **vale o Studio** |
| Vídeos | `gravacoes/para-o-antigravity/` | Só neste computador, fora do GitHub |
| Skills | `.claude/skills/` | São arquivos de texto e scripts: leia direto da pasta |
| Blender 5.3.1 | `C:/Program Files/Blender Foundation/Blender 5.3/blender.exe` | Para texturas e malhas |
| Node e ffmpeg | No terminal | Para conferir animação e tirar quadros |
| Tripo | Conector seu | Gasta créditos: só com ok do Luis |
| Sons do Roblox | Loja do Roblox, pelo conector do Studio | Prefira Pro Sound Effects e APM |

## 4. O que você não tem

- **Openverse:** não está ligado em você. O site https://openverse.org é aberto, mas o som precisa ser enviado à conta do Roblox, com ok do Luis.
- **A conversa do Luis com o Claude.** O que importa está em `tarefa.md`. Se faltar algo, pergunte ao Luis.
- **O boneco de Blender da skill de capa.** Não é necessário aqui.
- **Ouvir os sons.** Se você só mediu, diga isso. Quem aprova o som é o Luis.

## 5. Onde pode mexer

| No Studio | No repositório |
|---|---|
| `ReplicatedStorage.ChuteDeAura.CenaGol` | `src/ChuteDeAura/CenaGol.lua` |
| `StarterPlayer.StarterPlayerScripts.CenaGravacao` | `src/StarterPlayerScripts/CenaGravacao.client.lua` |
| Módulos novos da cena, dentro de `ReplicatedStorage.ChuteDeAura`, com nome começando por `CenaGol` | `src/ChuteDeAura/`, com o mesmo nome |
| Nada | `ponte/40-refazer-cena-do-gol/entrega-vN.md` e `ponte/ESTADO.txt` |

O que a cena criar no Play deve ficar em uma pasta só dela e sumir no fim.

## 6. Pode usar, mas não altere

O jogo de verdade depende destes. Se precisar de algo diferente, copie para dentro da sua cena.

`Goleiro`, `RedeViva`, `VooEspacial`, `ZonasVoo`, `Modelos`, `AberturaOvo`, `Efeitos`, `Config`, `Elenco` e `ConfigAreas`.

## 7. Não mexa

- `Servidor`, `Cliente`, dados salvos, moedas, sorte, sorteio, lojas e passes.
- O mapa, os estádios, as placas e a interface. O mapa é Team Create: outras pessoas editam ao vivo.
- `EntradaSecreto` (a entrada que os jogadores veem) e `CenaGigante` (sem uso; só o Luis decide apagar).
- As pastas `Backup_...` do `ServerStorage`.
- `.claude/`, `GEMINI.md` e as tarefas antigas da `ponte/`.

## 8. Peça ok ao Luis antes de

- Publicar o jogo.
- Enviar som, textura, malha ou animação para a conta do Roblox. Diga quantos arquivos e quais.
- Gastar créditos do Tripo ou Robux.
- Instalar programa, plugin ou skill.
- Apagar qualquer coisa que você não criou.

O repositório é público: nada de senha, chave, e-mail ou vídeo de terceiros.

## 9. Ordem de trabalho

1. Escreva a lista de tomadas, com tempos, e mostre ao Luis.
2. Faça **só a entrada do Lamine** e mostre. Espere o ok dele.
3. Faça o resto: chute, goleiro, rede, espaço e texto.
4. Confira quadro a quadro, deitado e em pé (9:16).
5. Teste como `tarefa.md` pede, nas ilhas 1 e 5.
6. Copie o código final do Studio para `src/` e confira que ficou igual.
7. Escreva a entrega, passe a vez para o Luis e faça commit só dos seus arquivos.

Nesta tarefa não precisa gerar `jogo.rbxl`: só mudam scripts, e eles vão para `src/`.

## 10. Se der errado

A versão que funciona hoje está no commit `6f4a1fd`. Para recuperar o arquivo:

```
git checkout 6f4a1fd -- src/ChuteDeAura/CenaGol.lua
```

Depois recoloque esse código no Studio. Não use `git reset --hard` nem `push --force`.
