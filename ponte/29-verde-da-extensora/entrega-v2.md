# Entrega 29-verde-da-extensora v2

**Decisão do Luis:** no toque perdido por internet muito lenta, só avisar, sem mudar o ganho.

**O que mudou**
- `ServidorCadeiras`: toque que chega fora da hora responde "Atrasado". Não paga nada.
- `ClienteCadeiras`: mostra o aviso por 1 segundo.
- `TextosJogo`: "SLOW INTERNET! x2 MISSED", com espanhol e francês.

**Testado no Studio (PC), 3 toques em cada caso, passe Treino Perfeito desligado**
- Sem atraso e com 300 ms: toques no verde pagos, nenhum aviso.
- 500 ms, começo do verde: 3 pagos, nenhum aviso. Fim do verde: 0 pagos, 3 avisos.
- O poder subiu exatamente a soma do que o servidor pagou.

**Não testado:** celular, controle, console, aviso em espanhol e francês.

**Falta o Luis fazer:** publicar e reiniciar os servidores.
