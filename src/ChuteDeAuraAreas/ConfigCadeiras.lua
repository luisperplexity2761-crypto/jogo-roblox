--!strict
-- Cadeira extensora: todos os numeros do treino de perna. Servidor e cliente usam os mesmos.
-- Cada cadeira do mapa tem um peso fixo: o atributo "Carga" dela e a posicao na lista C.Cargas.
local C = {}

C.Etiqueta = "CadeiraExtensora" -- toda cadeira do mapa tem esta tag

-- Os 4 pesos de cada campo, do mais leve ao mais pesado.
-- vezes = poder ganho em cada repeticao; poder = quanto precisa ter para usar (o primeiro e sempre 0)
type Peso = { kg: number, vezes: number, poder: number }
local PESOS: { { Peso } } = {
	{ { kg = 5, vezes = 1.25, poder = 0 }, { kg = 10, vezes = 1.5, poder = 50 }, { kg = 15, vezes = 1.75, poder = 100 }, { kg = 20, vezes = 2, poder = 200 } },
	{ { kg = 25, vezes = 2.25, poder = 0 }, { kg = 30, vezes = 3, poder = 250 }, { kg = 40, vezes = 3.75, poder = 400 }, { kg = 50, vezes = 4.5, poder = 600 } },
	{ { kg = 60, vezes = 6, poder = 0 }, { kg = 70, vezes = 8, poder = 1500 }, { kg = 85, vezes = 10, poder = 2500 }, { kg = 100, vezes = 12, poder = 4000 } },
	{ { kg = 120, vezes = 16, poder = 0 }, { kg = 150, vezes = 20, poder = 8000 }, { kg = 180, vezes = 25, poder = 15000 }, { kg = 220, vezes = 32, poder = 25000 } },
	{ { kg = 260, vezes = 45, poder = 0 }, { kg = 300, vezes = 60, poder = 50000 }, { kg = 350, vezes = 80, poder = 90000 }, { kg = 400, vezes = 100, poder = 150000 } },
	{ { kg = 500, vezes = 150, poder = 0 }, { kg = 600, vezes = 200, poder = 300000 }, { kg = 800, vezes = 250, poder = 550000 }, { kg = 1000, vezes = 320, poder = 900000 } },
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
C.Sobe = 0.5
C.Segura = 0.42
C.Desce = 0.5
C.Duracao = C.Sobe + C.Segura + C.Desce -- precisa ser menor que o Ritmo
C.PerfeitoDe = 0.48 -- tocar com a perna em cima dobra a repeticao
C.PerfeitoAte = 0.94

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

-- Quanto a perna esta esticada (0 a 1) no instante t da repeticao.
function C.esticada(t: number): number
	if t <= 0 or t >= C.Duracao then
		return 0
	elseif t < C.Sobe then
		return math.sin(t / C.Sobe * math.pi / 2)
	elseif t < C.Sobe + C.Segura then
		return 1
	end
	local k = (t - C.Sobe - C.Segura) / C.Desce
	return 1 - k * k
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
