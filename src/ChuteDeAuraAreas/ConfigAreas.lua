--!strict
-- Areas de chute: cada area tem campo, gol e goleiro proprios. Servidor e cliente usam os mesmos numeros.
-- Todas sao copias do campo 1 (Config.LocalChute) andando para o lado, em X.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura"):WaitForChild("Config"))
local C = {}

C.Espaco = 200 -- distancia entre um campo e o proximo
C.InicioX = Config.LocalChute.X
C.RuaZ = 38 -- meio da avenida que liga os campos

-- craque, raridade e estrelas = quem defende o gol, do mais fraco ao melhor (visual em ServerStorage.ConstrutorGoleiros)
-- goleiro = poder dele; velocidade = quao rapido ele anda; ganho = poder por treino; premio = vezes nas moedas do gol
export type Area = { nome: string, icone: string, preco: number, cor: Color3, ganho: number, premio: number, goleiro: number, velocidade: number, craque: string, raridade: string, estrelas: number }
C.Areas = {
	{ nome = "Campinho", icone = "⚽", preco = 0, cor = Color3.fromRGB(90, 220, 110), ganho = 1, premio = 1, goleiro = 20, velocidade = 1.3, craque = "Cassião", raridade = "COMUM", estrelas = 1 },
	{ nome = "Praia do Gol", icone = "🏖️", preco = 400, cor = Color3.fromRGB(255, 205, 90), ganho = 4, premio = 5, goleiro = 600, velocidade = 1.45, craque = "Rogério Sênior", raridade = "RARO", estrelas = 2 },
	{ nome = "Neve Gelada", icone = "❄️", preco = 3000, cor = Color3.fromRGB(130, 225, 255), ganho = 16, premio = 25, goleiro = 4000, velocidade = 1.6, craque = "Manuel Nãoer", raridade = "ÉPICO", estrelas = 3 },
	{ nome = "Vulcão Furioso", icone = "🌋", preco = 18000, cor = Color3.fromRGB(255, 100, 45), ganho = 64, premio = 125, goleiro = 25000, velocidade = 1.75, craque = "Taffarelo", raridade = "LENDÁRIO", estrelas = 4 },
	{ nome = "Galáxia da Bola", icone = "🪐", preco = 110000, cor = Color3.fromRGB(175, 95, 255), ganho = 256, premio = 625, goleiro = 150000, velocidade = 1.9, craque = "Gigi Bufão", raridade = "LENDÁRIO", estrelas = 5 },
	{ nome = "Reino da Aura", icone = "👑", preco = 650000, cor = Color3.fromRGB(255, 215, 80), ganho = 1024, premio = 3125, goleiro = 900000, velocidade = 2.1, craque = "Lev Yashow", raridade = "SECRETO", estrelas = 6 },
} :: { Area }

-- Treino: ficar na base treina sozinho; o botao TREINAR soma mais.
C.IntervaloBase = 0.5
C.IntervaloClique = 0.18
C.RaioBase = 8
C.VezesBase = 3
C.LugarTreino = Vector3.new(-45, 0, 68) -- a partir do circulo de chute

function C.desvio(area: number): Vector3
	return Vector3.new((area - 1) * C.Espaco, 0, 0)
end

-- Circulo de chute da area.
function C.localChute(area: number): Vector3
	return Config.LocalChute + C.desvio(area)
end

function C.treino(area: number): Vector3
	return C.localChute(area) + C.LugarTreino
end

-- Area em que uma posicao esta (antes do campo 1 tambem conta como 1).
function C.areaEm(p: Vector3): number
	return math.clamp(math.floor((p.X - C.InicioX) / C.Espaco + 0.5) + 1, 1, #C.Areas)
end

function C.posicaoBola(p: number, x: number, forca: number, area: number): Vector3
	return Config.posicaoBola(p, x, forca) + C.desvio(area)
end

-- Posicao lateral do goleiro, a partir do meio do gol.
function C.goleiroX(tempo: number, area: number): number
	return 11.5 * math.sin(tempo * C.Areas[area].velocidade)
end

-- Quanto o goleiro alcanca para cada lado: menos se voce for mais forte, mais se for mais fraco.
function C.alcance(area: number, poder: number): number
	local razao = poder / C.Areas[area].goleiro
	if razao < 1 then
		return Config.LarguraGoleiro + 1.4 * (1 - razao)
	end
	return Config.LarguraGoleiro - 1.2 * math.min(math.log10(razao), 1)
end

-- "GOL", "FRACO", "FORA" ou "DEFENDEU"
function C.julgar(forca: number, x: number, chegada: number, area: number, alcance: number): string
	if forca < Config.ForcaMinima then
		return "FRACO"
	elseif math.abs(x) > Config.MeiaLarguraGol then
		return "FORA"
	elseif math.abs(x - C.goleiroX(chegada, area)) < alcance then
		return "DEFENDEU"
	end
	return "GOL"
end

-- Moedas do gol: valem mais em cada area e com mais poder.
function C.multGol(area: number, poder: number): number
	return C.Areas[area].premio * (1 + math.log10(poder + 1) * 0.2)
end

local SUFIXOS = { "", "K", "M", "B", "T", "Qa", "Qi" }
function C.curto(n: number): string
	local i = 1
	while n >= 1000 and i < #SUFIXOS do
		n /= 1000
		i += 1
	end
	if i == 1 then
		return tostring(math.floor(n))
	end
	local s = string.format("%.1f", math.floor(n * 10) / 10)
	return (s:gsub("%.0$", "")) .. SUFIXOS[i]
end

return C
