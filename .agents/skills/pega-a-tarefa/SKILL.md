---
name: pega-a-tarefa
description: >-
  Faz uma tarefa do jogo de Roblox escrita na pasta ponte. Use quando o usuário disser
  "pega a tarefa <id>", "faz a tarefa <id>" ou "aplica os ajustes da tarefa <id>".
---

# Pega a tarefa

1. Rode `git pull --rebase` e leia `ponte/ESTADO.txt`. Se `VEZ` não for `ANTIGRAVITY`, ou `TAREFA` for outra, pare e avise o Luis.
2. Leia `ponte/<id>/tarefa.md`. Se a etapa for `ajustes vN`, leia também `ponte/<id>/ajustes-vN.md` e faça a versão N+1.
3. Se a tarefa usar o Studio, confira se o mapa aberto é o deste jogo. Se houver dúvida, pergunte antes de alterar.
4. Faça só o que foi pedido, mexendo só no que a tarefa lista.
5. Teste como a tarefa manda. Se mexeu no Studio, peça ao Luis para salvar como `jogo.rbxl` nesta pasta e espere ele confirmar.
6. Escreva `ponte/<id>/entrega-vN.md` seguindo `ponte/_modelos/entrega.md`.
7. Mude `ponte/ESTADO.txt` para `VEZ: LUIS` e `ETAPA: entrega vN`.
8. Faça commit só dos arquivos que você mudou (nunca `git add .`), `git pull --rebase` e `git push`. Se der conflito, pare e mostre ao Luis.
9. Diga como testar e termine com: **"Testa e manda pro Claude: `revisa a tarefa do jogo <id>:` + o que você achou."**
