# Entrega 17-ceus-dos-mundos v1

- **O que mudou:** cada mundo tem céu pintado próprio. No Studio: 5 Skies novos em `ChuteDeAuraAreas` e as linhas de cada mundo em `MundosCeu`.
  - `CeuPraia`: Pão de Açúcar, ilhas com palmeiras, veleiros. `CeuNeve`: picos, pinheiros, aurora. `CeuVulcao`: vulcões em erupção e mar de lava. `CeuGalaxia`: nebulosa e planetas em toda a volta. `CeuReino`: castelos nas nuvens e arco-íris.
- **Luz também mudou:** o Roblox apaga o céu pintado quando a hora é de noite. O Vulcão foi de 18h21 para 12h e a Galáxia de 0h para 13h, com Brightness e Ambient mais baixos para manter o clima. A névoa (`ar`) ficou mais leve na Praia, na Neve, no Vulcão, na Galáxia e no Reino.
- **Arte:** `assets/ceu/temas.py` (cores e desenhos) e `pintar_ceu.py` (pincéis e recorte). Refazer: `python pintar_ceu.py praia`.
- **Testado de verdade (Play, PC):** os 6 mundos, cada um só com o seu céu e as 6 imagens carregadas; fotos em cada mundo; emendas medidas (até 1,2 de 255); superchute na Galáxia até o espaço e de volta, sem erro e sem o céu pintado aparecer no voo.
- **Não testado:** celular, console e o peso das imagens em aparelho fraco (6 imagens de 1024 por mundo).
- **Como o Luis testa:** Play, Painel do Dono, `AreaMax` = 6, e passear pelas Áreas. Depois, VOLTAR AO MEU PROGRESSO.
- **Voltar atrás:** apagar o `pintado = "..."` do mundo em `MundosCeu`; no Vulcão e na Galáxia, voltar também a linha inteira pelo commit anterior.

Imagens: IDs em cada Sky, dentro do Studio.
