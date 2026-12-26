# Entrega 33-arredores-e-ilhas v1

Pedido direto do Luis ao Claude, feito ao mesmo tempo que a tarefa 32. Só cenário: nenhum script do jogo foi alterado e a vez não mudou.

- **O que mudou no Studio:**
  - `workspace.ArredoresMundos.Campo1` a `Campo8` (novo): tudo o que fica fora do muro.
    1. Campinho: rio com ponte, fazenda, vila, lago, campinhos de treino, parque com roda-gigante, morros fechando a borda.
    2. Praia: orla curva, coqueiros, quiosques, vôlei, píeres, farol, navio, recifes, golfinhos e baleia.
    3. Neve: rio congelado, cabanas, bondinho, pista de esqui, pinheiros, pinguins.
    4. Vulcão: rios de lava ligando os lagos, castelo, mina, ossadas de dragão, cristais.
    5. Galáxia: borda com cúpulas e antenas, 14 ilhotas, naves, cometas e uma espiral de estrelas embaixo.
    6. Reino: varandas, jardins flutuantes com cachoeira, balões, arco-íris e tapete de nuvens.
    7. Doces: vila de pão de mel, trenzinho, algodão-doce, rosquinhas.
    8. Dinossauros: rio, pontes de corda, acampamento, manada, selva.
  - `workspace.Novos_EmConstrucao.Campo7` e `Campo8`: ganharam `Estadio`, `Torcida` (cores próprias) e `Academia` (4 cadeiras cada). A lava do vulcão da ilha 8 foi refeita.
  - `workspace.Baseplate`: alinhada ao gramado de fora. Tamanho e lugar antigos nos atributos `TamanhoAntigo` e `PosicaoAntiga`.
  - `ServerStorage`: `ConstrutorArredores`, `MoldesArredores`, `ModelosTorcida.Tema7` e `Tema8`, `Novos.ConstrutorIlhas`; temas 7 e 8 em `ConstrutorEstadio`. Cópia de antes em `Backup_Antes_Ilhas_7_8`.
- **Por que uma pasta separada:** a abertura de cada mapa espera carregar todas as peças de `CampoN.Mundo`. Não mover o cenário novo para lá.
- **Testado de verdade (modo Edit):** fotos do alto e da altura do jogador; nenhuma peça nova dentro do muro; nenhuma com colisão, toque ou sombra; continuam só 24 cadeiras com a etiqueta do jogo.
- **Câmera da abertura (conta feita com os números de `ClienteAreas`, mapas 2 a 6):** passa a pelo menos 22 studs do cenário novo e nada tapa a vista do estádio.
- **Medido num Play já aberto (só leitura, PC, Campinho):** as 1.307 peças novas carregaram, as dos outros mapas ficaram fora da memória, 85 quadros por segundo e nenhum erro.
- **Não testado:** os mapas 2 a 6 no Play, celular, console e o peso em aparelho fraco. São de 827 a 1.307 peças novas por mapa.
- **Como o Luis testa:** Play, Painel do Dono, `AreaMax` = 6, passear pelas Áreas e chutar olhando o fundo. As ilhas 7 e 8 só dá para ver no Studio.
- **As ilhas 7 e 8 estão fechadas.** Falta para abrir: preços e goleiros em `ConfigAreas`, craques das ilhas, força da rede, cadeiras (`ConstrutorIlhas.ligarCadeiras`), céu próprio, Index com 8 ilhas e o portal saindo da ilha 6. Mexe em economia e dados salvos: precisa do ok do Luis.
  - Textos novos para `TextosJogo`: TERRA DOS DOCES, VALE DOS DINOSSAUROS, ALGODÃO DOCE, BRIGADEIRO, OVO FRITO, ESPETINHO.
- **Ilhas 9 a 12:** existem só com o gramado. Não foram feitas.
- **Voltar atrás:** apagar `workspace.ArredoresMundos`. Refazer um mapa: `require(game.ServerStorage.ConstrutorArredores:Clone()).montar(N)`.
