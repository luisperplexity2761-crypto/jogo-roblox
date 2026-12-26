# Entrega 15-abertura-de-mapa v1

- **O que mudou (arquivos e objetos do Studio):**
  - Novo `ReplicatedStorage.ChuteDeAuraAreas.CadeadoPortal` (`src/ChuteDeAuraAreas/CadeadoPortal.lua`): monta no cliente (`workspace.ChuteDeAuraAreasLocal`) o cadeado 3D volumétrico temático e as correntes 3D cruzadas para cada um dos 5 portais de compra (Praia do Gol, Neve Gelada, Vulcão Furioso, Galáxia da Bola e Reino da Aura), com arco em U vazado que sobe e gira 108° em 3D, rachaduras Neon, fechadura com `PointLight` e movimentação em lote via `BulkMoveTo`.
  - Atualizado `ReplicatedStorage.ChuteDeAuraAreas.ClienteAreas` (`src/ChuteDeAuraAreas/ClienteAreas.client.lua`):
    - Esconde no cliente os blocos antigos `Cadeado`/`CadeadoArco` sem alterar colisão nem `ProximityPrompt` do servidor (`ServidorAreas` intocado).
    - Nova cena `revelar(id)` em 6 fases sincronizada com os tempos do servidor (`4.95 s` teleporte / `6.6 s` fim de `CampoEmCena`): chegada em órbita 3D low-angle com câmera torta, tensão com 3 trancos e rachaduras Neon, destrava mecânica do arco 3D com *punch* de FOV, estouro das correntes 3D + voo atravessando o aro do portal com clarão, sobrevoo curvo (crane-shot) no novo mundo com carimbo UIverse (corrigindo acentos em maiúsculas como `VULCÃO` e `GALÁXIA`) e pouso suave atrás do personagem.
    - Respeita `Kit.calmo` (reduz tremor, inclinação e clarões).
    - Restaura `Barreira` e o cadeado 3D fechado caso `AreaMax` diminua (ex.: testes pelo Painel do Dono).
  - Backup criado no Studio em `ServerStorage.Backup_Antes_da_Abertura_de_Mapa` (`ClienteAreas` anterior).
- **Testado de verdade:**
  - Playtest no Studio (PC): carregamento sem erros no console e criação/sincronização correta dos cadeados 3D nos portais trancados (`CadeadoPortal_3` a `CadeadoPortal_6`, mantendo o portal 2 já aberto escondido).
  - Validação programática das 5 áreas (`2` a `6`) passando por todas as poses (`fechado`, `tensão`, `arco aberto +2.15 studs / +108°` confirmado saindo `-3.12 studs` para fora da barreira, `explosão` e `encerrarCena`).
- **Não testado:**
  - Compra real de ponta a ponta assistida em vídeo no Playtest para cada um dos 5 mundos, nem teste em tela de celular/console ou com `Kit.calmo` ligado.
- **Como o Luis testa:**
  1. Dê Play no Studio (ou abra o Painel do Dono para ajustar `AreaMax` e moedas para testar os vários portais).
  2. Chegue perto de um portal fechado (ou clique em **ABRIR** no menu **Áreas**).
  3. Confira o cadeado 3D temático + correntes no portal fechado, a destrava com o arco girando em 3D, o voo atravessando o portal, o sobrevoo no mapa novo com o carimbo e o encaixe da câmera atrás do boneco.
  4. Lembre de salvar no Studio como `jogo.rbxl` dentro de `C:\jogo-roblox` se quiser guardar o backup no arquivo local.
- **Dúvidas e riscos:**
  - Se o aparelho demorar muito no streaming do mundo novo, a fase 6 mantém uma deriva suave por até `2.4 s` esperando a posição replicada do jogador; se passar disso, devolve a câmera de forma segura sem travar o jogador.
  - **Voltar atrás:** restaurar `ClienteAreas` de `ServerStorage.Backup_Antes_da_Abertura_de_Mapa` e apagar `ReplicatedStorage.ChuteDeAuraAreas.CadeadoPortal`.
