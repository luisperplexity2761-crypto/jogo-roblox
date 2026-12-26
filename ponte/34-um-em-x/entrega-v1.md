# Entrega 34-um-em-x v1

**Pedido do Luis:** trazer de volta o "1 in X" embaixo da raridade, subindo como no vídeo de referência, para ocupar um bom tempo da animação.

**O que mudou**
- `RoletaCraque`: cada silhueta da roleta mostra o "1 in X" dela, pequeno, embaixo da raridade. Quando para, o número sobe de 1 até a chance do craque, troca de cor em cada raridade que passa e fica parado antes do clarão. O cartão final também mostra.
- `Config.tempoSilhueta`: Comum a Mítico passou de 2,1 / 3 / 3,5 / 4 / 6 s para 2,7 / 3,8 / 4,6 / 5,4 / 7,2 s. O Secreto continua em 8 s.
- `Cliente.revelar`: som subindo, tranco e onda em cada troca de cor.
- `PlacarSorte`: só expõe `corUmEm`.
- Ajustes no topo do `RoletaCraque`: `Subida`, `Parada`, `ChanceRoleta`.

**Testado no Play (PC, em inglês), sem erro no console**
- Comum (1 in 15), Mítico (1 in 50,000) e Secreto (1 in 100,000), os dois últimos vistos em vídeo.
- Repetido pulado com [E] no começo da subida: o cartão entra na hora e não sobra número na tela.

**Falta testar:** Raro, Épico e Lendário (mesmo código), o som de ouvido, celular e console. Depois do vídeo do Mítico, as linhas do cartão subiram um pouco; só foram revistas no Secreto.

**Cuidados**
- O número é a chance base, sem contar a sorte do chute.
- No Secreto a subida dura só 0,5 s, porque a cena dele reserva 1 s para essa parte (`EntradaSecreto.Tempos`).
- O `Config` e o `Cliente` do Studio têm também um "chute novo" de outra pessoa, que ainda não está aqui. Não gravar os do repositório por cima.

**Voltar atrás:** `ServerStorage.Backup_Antes_do_1_em_X`.
