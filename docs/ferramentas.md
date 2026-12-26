# Ferramentas do projeto

## Na pasta (vão no commit)
- **roblox-skills 1.2.0** (EL4CTEO, MIT): guias de Luau. Ligado em `.claude/settings.json`.
- **roblox-vfx-animation** (adnvli/vfxskill, MIT, commit f17b9a6): efeitos e animações. Em `.claude/skills/`.
- **ProfileStore 1.0.3** (MadStudioRoblox, Apache-2.0, commit 45c9847): salvar dados dos jogadores. Em `src/vendor/`, ainda sem uso.

## Só neste computador
- **Roblox Studio MCP**: conector oficial, ligado apenas neste projeto. Exige "Enable Studio as MCP server" ligado no Studio.
- **roblox-dev** (plugin da conta do Luis), **Tripo Studio**, **Figma** e **Openverse**.

## Não instalado
- **Azul** (2.7.0): enquanto roda, abre uma porta sem senha para a rede. Rever antes de usar.

## Antigravity
- Trabalha nesta pasta em revezamento com o Claude. Regras em `GEMINI.md` e `ponte/COMO-FUNCIONA.md`.
- O conector do Roblox Studio está configurado nele, mas ainda não foi testado neste projeto.

## Kits de interface (UIverse, conferidos em 25/12/2026)
- **HUD Kit**: base do visual da nossa tela. Interface por **UIverse**, ícones por **@gvesster**. Uso livre em jogos; não revender nem extrair os ícones para outro pacote.
- **Emote Menu (Free)**: menu de comemorações do jogo, por **UIverse**. Uso livre em jogos; não reenviar nem revender. Instalado só no Studio.
- **Steal Egg UI Kit** e **Nametag Kit**: guardados, ainda sem uso.
- **Admin V1**: não instalar por enquanto. É enorme (mais de mil scripts) e tem código que acessa a internet; não foi revisado por inteiro.
- Não coloque os arquivos `.rbxm` dos kits neste repositório: ele é público e os autores não permitem reenvio.

## Agente de teste
- `testador-de-telas` (`.claude/agents/`): confere celular, PC e console no simulador do Studio. Só relata.
