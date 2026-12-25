# Guia para o Claude do amigo que vai ajudar no jogo

**Para o amigo:** envie este arquivo ao seu Claude Code e diga: "Siga este guia para me ajudar no jogo". Antes, você precisa ter aceitado o convite do repositório no GitHub.

**Para o Claude:** o resto é para você. Fale em português simples. Faça uma etapa por vez, confira o resultado e só então avance. Pule o que já estiver instalado. Mostre à pessoa o que vai instalar e peça um ok antes de começar.

## 1. O projeto

- Jogo de Roblox do Luis, em equipe. Repositório público (qualquer pessoa pode ver): `https://github.com/luisperplexity2761-crypto/jogo-roblox`
- Estilo: ação simples, muitas animações, suspense e revelação de pet.
- Ideia mais recente: **chutar um ovo**. O tema ainda **não está fechado**. Leia `docs/ideia.md`.
- O protótipo ainda não começou. Não programe o jogo antes de o Luis confirmar a ideia.
- Não copie nomes, modelos, ícones ou mapas de outros jogos.

## 2. O que a pessoa precisa ter

- Conta no GitHub, com o convite do repositório aceito
- Git e GitHub CLI (`gh`)
- Node.js 22 ou mais novo
- Roblox Studio atualizado, com login feito por ela
- Claude Code no computador (o Claude do navegador não alcança o Studio)

Confira com:

```
git --version
gh auth status
node --version
claude --version
```

Se o `gh` não estiver conectado, peça para a pessoa rodar `gh auth login`. Nunca peça senhas, chaves ou códigos no chat.

## 3. Baixar o projeto

```
gh repo clone luisperplexity2761-crypto/jogo-roblox
```

Abra a pasta `jogo-roblox` no Claude Code. Se o `git push` for recusado por falta de permissão, o convite ainda não foi enviado ou aceito: fale com o Luis.

## 4. Ferramentas

### Já vêm na pasta

| Ferramenta | Para quê | Onde |
|---|---|---|
| [vfxskill](https://github.com/adnvli/vfxskill) | Efeitos, câmera e animações | `.claude/skills/roblox-vfx-animation` |
| [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) | Salvar dados dos jogadores (ainda sem uso) | `src/vendor/ProfileStore` |

### roblox-skills: 23 guias de Roblox

Já está declarado em `.claude/settings.json`. Ao abrir a pasta, o Claude Code pode pedir para confiar nela e instalar. Se não aparecer em `claude plugin list`, rode dentro da pasta:

```
claude plugin marketplace add EL4CTEO/roblox-skills --scope project
claude plugin install roblox-skills@roblox-skills --scope project
```

### roblox-dev: segurança, dados, desempenho e revisão

```
claude plugin marketplace add ivar-anon/roblox-dev
claude plugin install roblox-dev@roblox-dev
```

### Roblox Studio MCP: conector oficial

1. A pessoa abre um mapa no Studio.
2. Em **Assistant → … → Settings → MCP Servers** (em versões antigas, **… → Manage MCP Servers**), ela liga **Enable Studio as MCP server**.
3. Na mesma tela, em **Quick Connect**, ela liga **Claude Code**.

Se o Quick Connect não funcionar, abra `claude mcp list`. Só se não houver nenhum conector do Studio, rode na pasta do projeto:

Windows (PowerShell):

```powershell
claude mcp add -s local Roblox_Studio '--' cmd.exe /c 'cd /d %LOCALAPPDATA%\Roblox && .\mcp.bat'
```

Mac:

```
claude mcp add -s local Roblox_Studio -- /Applications/RobloxStudio.app/Contents/MacOS/StudioMCP
```

**Aviso para dar à pessoa:** esse conector pode ler e alterar qualquer jogo que ela consiga abrir no Studio, não só este.

### Tripo Studio: modelos 3D

```
claude plugin marketplace add Tripo-Developer/Tripo-Studio-MCP
claude plugin install tripo-studio-mcp@tripo-studio
claude mcp add -s user --transport http tripo-studio https://msapi.tripo3d.ai/mcp
```

A pessoa entra na **conta dela** pelo navegador (use `/mcp`). Gerar modelos pode gastar créditos: avise antes.

### Openverse: sons e imagens

Mac:

```
claude mcp add -s user openverse -- npx -y @pipeworx/mcp-openverse
```

Windows (PowerShell):

```powershell
claude mcp add -s user openverse '--' npx -y '@pipeworx/mcp-openverse'
```

As buscas passam por um serviço de terceiros: não coloque dados pessoais nelas. Confira a licença de cada arquivo e anote o autor quando ela exigir.

### Figma: ícones, botões e telas

A pessoa conecta em **Conectores**, nas configurações do Claude, com a conta dela. Ver um arquivo do Luis exige que ele compartilhe o arquivo.

### Opcionais, instalados pela pessoa

Moon Animator 2 (cenas e animações), VFX Editor, UIParticles e Blender. Nenhum foi instalado no computador do Luis até agora. Confira preço e versão antes.

### Não instale sem falar com o Luis

- **Azul:** enquanto roda, abre uma porta sem senha para a rede.
- **robloxstudio-mcp (boshyxd)** e **studio-rust-mcp-server:** projetos encerrados. O conector oficial substitui os dois.

## 5. Conferir

Reinicie o Claude Code, abra a pasta e rode:

```
claude plugin list
claude mcp list
```

Depois, use `list_roblox_studios`. O mapa aberto precisa aparecer. Se vier vazio, confira se há um mapa aberto e se a opção do passo 2 está ligada. Diga à pessoa o que funcionou e o que falta, sem dar como pronto o que não testou.

## 6. Como trabalhar em dupla

**De quem é a vez:** depois do `git pull`, leia `ponte/ESTADO.txt`. Só altere arquivos ou o Studio se for a vez do AMIGO, ou se o Luis liberar. Regras em `ponte/COMO-FUNCIONA.md`.

**Antes de mexer:**

```
git pull --rebase
```

**Depois de cada alteração:** faça um commit pequeno, com mensagem em português dizendo o que mudou, e envie:

```
git add <arquivos alterados>
git commit -m "Descreve o que mudou"
git pull --rebase
git push
```

Regras:

- Nunca use `git push --force` nem apague o histórico. Para desfazer, use `git revert`.
- Se houver conflito, pare e mostre à pessoa. Não escolha um lado sozinho.
- **O arquivo do jogo (`.rbxl`) não pode ser editado pelos dois ao mesmo tempo:** o Git não consegue juntar as duas versões, e o trabalho de um se perde. Combinem quem está com o arquivo.
- Para os dois mexerem juntos no mapa, o Luis pode publicar o jogo e convidar o amigo no **Team Create** do Studio. O Git continua como cópia de segurança.
- O que fica só no Studio não vai para o GitHub. Salve com **File > Save to File As…** dentro da pasta, sempre com o nome `jogo.rbxl`.
- Não publique o jogo nem gaste Robux ou créditos sem autorização.
- O repositório é público: nunca coloque senhas, chaves, tokens ou dados pessoais nos arquivos nem nos commits. Antes do primeiro commit, use o e-mail anônimo do GitHub (`git config user.email`).

## 7. Regras do código

- Consulte os guias instalados antes de escrever Luau.
- O servidor decide dinheiro, sorte, raridade e distância. Nunca confie no que o jogador envia.
- Efeitos e câmera rodam no jogador, sem travar o servidor.
- Teste no Studio antes de dizer que funciona, inclusive no tamanho de tela de celular.

## 8. Primeira resposta à pessoa

Ao terminar, diga em poucas linhas: o que está instalado, o que falta ela fazer e se o Studio está conectado. Depois pergunte em qual parte ela vai ajudar, para não repetir o trabalho do Luis.
