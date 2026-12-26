# 37: tirar discos voadores e avião

Pedido do Luis: tirar os discos voadores ("UF") e o avião ("Boeing").

- Galáxia: saíram os 5 discos do céu e o da frente do estádio, com o raio e o círculo no chão.
- Voo da bola: saiu o avião da estratosfera (200 a 1000 m). O foguete continua.
- Os construtores do mapa (Mapa5 e ConstrutorEstadio) não criam mais os discos.
- Ficaram: foguetes, satélites, estações, planetas e a comemoração "aviao" (braços abertos).
- Para voltar: `ServerStorage.Backup_Ovnis_e_Aviao`. Cada peça guarda o lugar de origem no atributo PaiOriginal.

Testado: fotos da Galáxia depois da mudança e cena do voo até 900 m rodada por código no Play, sem erro.
Não testado: um chute normal, jogado do começo ao fim.
