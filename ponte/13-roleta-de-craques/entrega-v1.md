# Entrega 13-roleta-de-craques v1

**Pedido do Luis:** ganhar o craque com a animação do vídeo de referência. Depois: tirar a contagem "1 em X" e deixar só a roleta das raridades.

**O que mudou**
- Novo `ReplicatedStorage.ChuteDeAura.RoletaCraque`: silhuetas de outros craques do mesmo campo trocam cada vez mais devagar, cada uma com a raridade dela. Para no craque sorteado, carimba a raridade, clarão, e entra o cartão (nome, raridade, selo NOVO! e ganhos).
- `Cliente`, função `revelar`: usa a roleta no lugar da contagem. Ajustes no topo do módulo (`Parada`, `Trocas`, `Freio`).
- `Config.tempoSilhueta` não mudou: o servidor usa esse tempo para soltar o prêmio.

**Testado no Play (PC)**
- Versão final: 1 Comum. Durou 2,1 s, sem erro, prêmio só depois do nome e nada sobrando na cena.
- Versão anterior, ainda com a contagem: Secreto e Comum, vistos em vídeo, e a revelação curta de um repetido.

**Falta testar**
- Versão final nas raridades de Raro a Secreto, e a parada com a raridade vista em vídeo.
- Pular com [E] no meio da roleta. Celular e console.

**Cuidados**
- O "pular repetidos" (`dicaPular`, `pararDePular`) foi feito por outra pessoa no Studio e não está no GitHub. Foi mantido no Studio; aqui só entrou a parte que a roleta usa. Não gravar o `Cliente` do repositório por cima do Studio.
- `PlacarSorte.passos` e `placar:chance` ficaram sem uso na revelação.

**Voltar atrás:** restaurar o `Cliente` de `ServerStorage.Backup_Antes_da_Roleta_de_Craques`. Se ele tiver mudado depois, trocar só a `revelar`.
