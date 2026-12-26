# Entrega 32-premios-do-index v1

- **O que mudou:** Impossible dá o Rei Peleco (treino x9, como antes), All Stars dá o Neymaravilha 2011 (novo, x8, em Normal, Gold e Diamond) e Secret dá o Eusebicudo (novo, x8,5). Arquivos: `Elenco`, `Config`, `Index`, `Album`, `TextosCraques`, `Index_Test`. Backup: `ServerStorage.Backup_Antes_dos_Premios_do_Index`.
- **Testado de verdade (Play no Studio, PC):** 66 de 66 testes; os cinco prêmios somados num perfil falso; aba INDEX e fichas do All Stars e do Secret; ficha dos três craques no álbum, em inglês; nenhum erro no console.
- **Não testado:** apertar o botão de pegar esses prêmios com um jogador de verdade, a comemoração deles, celular, console e as outras línguas na tela.
- **Como o Luis testa:** Stars > INDEX > descer até All stars e IMPOSSIBLE; depois a aba SECRET.
- **Riscos:** quem já tinha pego o prêmio do All Stars, do Impossible ou do Secret não recebe o craque novo. O Impossible fecha no mesmo instante em que o All Stars Diamond. Ao publicar, reiniciar todos os servidores: um servidor antigo ainda dá os prêmios antigos e marca o index como pego. Ele não apaga os craques novos do save (`Salvar` guarda ids que não conhece).
