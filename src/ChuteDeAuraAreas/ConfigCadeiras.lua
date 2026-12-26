--!strict
-- Cadeira extensora: todos os numeros do treino de perna. Servidor e cliente usam os mesmos.
-- Cada cadeira do mapa tem um peso fixo: o atributo "Carga" dela e a posicao na lista C.Cargas.
local C = {}

C.Etiqueta = "CadeiraExtensora" -- toda cadeira do mapa tem esta tag

-- Os 4 pesos de cada campo, do mais leve ao mais pesado.
-- vezes = poder ganho em cada repeticao; poder = quanto precisa ter para usar (o primeiro e sempre 0)
type Peso = { kg: number, vezes: number, poder: number }
local PESOS: { { Peso } } = {
	{ { kg = 5, vezes = 2, poder = 0 }, { kg = 10, vezes = 2.5, poder = 30 }, { kg = 15, vezes = 3, poder = 80 }, { kg = 20, vezes = 4, poder = 150 } },
	{ { kg = 25, vezes = 5, poder = 0 }, { kg = 30, vezes = 6, poder = 250 }, { kg = 40, vezes = 7, poder = 400 }, { kg = 50, vezes = 8, poder = 600 } },
	{ { kg = 60, vezes = 9, poder = 0 }, { kg = 70, vezes = 10, poder = 1500 }, { kg = 85, vezes = 12, poder = 2500 }, { kg = 100, vezes = 14, poder = 4000 } },
	{ { kg = 120, vezes = 16, poder = 0 }, { kg = 150, vezes = 20, poder = 8000 }, { kg = 180, vezes = 25, poder = 15000 }, { kg = 220, vezes = 32, poder = 25000 } },
	{ { kg = 260, vezes = 40, poder = 0 }, { kg = 300, vezes = 52, poder = 50000 }, { kg = 350, vezes = 68, poder = 90000 }, { kg = 400, vezes = 85, poder = 150000 } },
	{ { kg = 500, vezes = 110, poder = 0 }, { kg = 600, vezes = 145, poder = 300000 }, { kg = 800, vezes = 185, poder = 550000 }, { kg = 1000, vezes = 240, poder = 900000 } },
}

-- aparencia da faixa em cada campo e a cor de cada um dos 4 pesos
type Estilo = { nome: string, grossura: number, faixas: number, corrente: boolean, brilha: boolean }
local ESTILOS: { Estilo } = {
	{ nome = "FAIXA", grossura = 0.16, faixas = 1, corrente = false, brilha = false },
	{ nome = "FAIXA GROSSA", grossura = 0.3, faixas = 1, corrente = false, brilha = false },
	{ nome = "FAIXA DUPLA", grossura = 0.24, faixas = 2, corrente = false, brilha = false },
	{ nome = "CORRENTE", grossura = 0.24, faixas = 1, corrente = true, brilha = false },
	{ nome = "CORRENTE DUPLA", grossura = 0.24, faixas = 2, corrente = true, brilha = false },
	{ nome = "CORRENTE DE AURA", grossura = 0.26, faixas = 2, corrente = true, brilha = true },
}
local CORES = { Color3.fromRGB(80, 215, 110), Color3.fromRGB(60, 145, 255), Color3.fromRGB(235, 65, 75), Color3.fromRGB(185, 85, 255) }
local ACO = Color3.fromRGB(150, 155, 170)

export type Carga = { campo: number, nome: string, kg: number, poder: number, vezes: number, faixa: Color3, grossura: number, faixas: number, corrente: boolean, brilha: boolean, discos: number, raio: number, peso: Color3 }
C.Cargas = {} :: { Carga }
for campo, pesos in PESOS do
	local e = ESTILOS[campo]
	for i, p in pesos do
		local n = #C.Cargas -- os discos crescem a cada carga
		table.insert(C.Cargas, {
			campo = campo, nome = e.nome, kg = p.kg, poder = p.poder, vezes = p.vezes,
			faixa = if e.corrente and not e.brilha then ACO else CORES[i], grossura = e.grossura, faixas = e.faixas, corrente = e.corrente, brilha = e.brilha,
			discos = i, raio = 0.55 + n * 0.031, peso = CORES[i],
		})
	end
end

-- tempos de uma repeticao, em segundos
C.Ritmo = 1.6 -- quem esta sentado faz uma repeticao inteira a cada tanto tempo, sem tocar em nada
C.Prepara = 0.18 -- respira e se inclina para a frente
C.Sobe = 0.7 -- puxa: trava no meio, quase perde e arranca
C.Segura = 0.37
C.Desce = 0.25
C.Duracao = C.Prepara + C.Sobe + C.Segura + C.Desce -- precisa ser menor que o Ritmo
C.PerfeitoDe = 0.84 -- tocar com a perna em cima dobra a repeticao
C.PerfeitoAte = 1.28

-- Pode usar esta carga? (campo aberto e poder suficiente)
function C.liberada(carga: Carga, poder: number, areaMax: number): boolean
	return carga.campo <= areaMax and poder >= carga.poder
end

-- A carga mais pesada do campo que este poder ja libera.
function C.melhorCarga(campo: number, poder: number): number
	local melhor = 1
	for i, c in C.Cargas do
		if c.campo == campo and (c.poder == 0 or poder >= c.poder) then
			melhor = i
		end
	end
	return melhor
end

-- Menor e maior multiplicador de um campo.
function C.faixaDoCampo(campo: number): (number, number)
	local pesos = PESOS[campo]
	return pesos[1].vezes, pesos[#pesos].vezes
end

-- Passa macio de um valor para o outro. lista = { { tempo, valor }, ... } em ordem.
local function quadros(lista: { { number } }, t: number): number
	if t <= lista[1][1] then
		return lista[1][2]
	end
	for i = 2, #lista do
		local a, b = lista[i - 1], lista[i]
		if t < b[1] then
			local k = (t - a[1]) / (b[1] - a[1])
			return a[2] + (b[2] - a[2]) * k * k * (3 - 2 * k)
		end
	end
	return lista[#lista][2]
end
local cima = C.Prepara + C.Sobe
local solta = cima + C.Segura
local PERNA = { { 0, 0 }, { C.Prepara, 0 }, { C.Prepara + C.Sobe * 0.24, 0.38 }, { C.Prepara + C.Sobe * 0.5, 0.5 }, { C.Prepara + C.Sobe * 0.66, 0.43 }, { cima, 1 }, { solta, 1 }, { C.Duracao, 0 } }
local FORCA = { { 0, 0 }, { C.Prepara, 0.25 }, { C.Prepara + C.Sobe * 0.3, 0.8 }, { C.Prepara + C.Sobe * 0.66, 1 }, { cima, 1 }, { solta, 0.75 }, { C.Duracao, 0 } }
local TRONCO = { { 0, 0 }, { C.Prepara, -0.7 }, { C.Prepara + C.Sobe * 0.35, 0.55 }, { C.Prepara + C.Sobe * 0.66, 0.65 }, { cima, 1 }, { solta, 0.85 }, { C.Duracao, -0.4 }, { C.Ritmo, 0 } }
local GRITO = { { C.Prepara + C.Sobe * 0.6, 0 }, { cima, 1 }, { solta, 0.8 }, { C.Duracao, 0 } }

-- Tudo no instante t da repeticao:
function C.esticada(t: number): number -- quanto a perna esta esticada (0 a 1)
	return quadros(PERNA, t)
end
function C.esforco(t: number): number -- quanta forca o corpo mostra (0 a 1)
	return quadros(FORCA, t)
end
function C.tronco(t: number): number -- -1 inclinado para a frente, 1 jogado para tras
	return quadros(TRONCO, t)
end
function C.grito(t: number): number -- cabeca jogada para tras na arrancada final (0 a 1)
	return quadros(GRITO, t)
end

-- 1.25 vira "1,25" e 1000 vira "1.000"
function C.numero(n: number): string
	local s = string.format("%.2f", n)
	s = s:gsub("0+$", ""):gsub("%.$", ""):gsub("%.", ",")
	if n >= 1000 then
		s = s:gsub("^(%d+)(%d%d%d)", "%1.%2")
	end
	return s
end

return C
