# Entrega 12-menu-de-emotes v1

**Pedido do Luis:** colocar no jogo o menu da UIverse que estava solto no mapa ("UIverse Emote Menu (Free)"), adaptado ao nosso jogo.

**O que mudou no Studio**
- `StarterGui.EmoteMenu` e `StarterGui.EmoteTopbarButton`: o kit instalado, em português, com cantos arredondados e o verde das nossas janelas.
- Abre no botão redondo do topo ou na tecla **B**. São 17 emotes, todos grátis, lista em `EmoteMenu.EmoteConfig`.
- **VIP pago desligado.** Só volta se alguém colocar um ID em `SubscriptionId` ou `VipGamePassId` no `EmoteConfig`. Sem ID, o servidor também libera tudo.
- Só funciona com o jogador livre: fecha e solta o personagem no chute, no voo, na cadeira, com outra janela aberta e com o Painel do dono. O sinal é `ChuteDeAura.Menu.Visible`.
- O cartão de velocidade foi para a direita, acima do botão de chute.
- `ClienteAreas`: o botão TREINAR some enquanto o menu está aberto (atributo `Ocupado` do `EmoteMenu`).
- O volume segue o canal de efeitos do jogo.

**Cuidados**
- O kit roda isolado (`Sandboxed`), como veio da loja. Por isso não pode dar `require` nos módulos do jogo. Não desligar.
- Não renomear `EmoteMenu`: o botão do topo, o `SomEstadio` e o `ClienteAreas` procuram esse nome.
- O código do kit **não está neste repositório**: ele é público e o autor não permite reenvio. O kit fica só no Studio.

**Voltar atrás:** apagar os dois itens de `StarterGui` e restaurar o `ClienteAreas` de `ServerStorage.Backup_Antes_do_Menu_de_Emotes`. O kit original também está nessa pasta.
O `ClienteAreas` do backup é de 25/12; se ele mudar depois, tire só o trecho dos emotes.

**Testado no Studio (PC):** abrir pelo botão e pela tecla B, tocar emote, buscar sem acento ("danca", "HEROI"), chutar com emote tocando, B durante o voo, cadeira, lista de Áreas, Loja e Painel do dono. E e B digitados na busca não chutam nem fecham o menu. Sem erros no console.

**Não testado:** celular, tablet, console e controle; dois jogadores se vendo dançar; ligar o VIP pago; jogo publicado.
