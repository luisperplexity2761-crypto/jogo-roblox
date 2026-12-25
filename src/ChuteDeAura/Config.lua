--!strict
-- Chute de Aura: todos os numeros do jogo ficam aqui.
local Config = {}

Config.LocalChute = Vector3.new(400, 0.5, -60) -- mude junto com a pasta ChuteDeAura do mapa
Config.DistanciaMaxima = 12 -- ate onde o jogador pode estar do circulo
Config.Comprimento = 160 -- do circulo ate o gol
Config.MeiaLarguraGol = 17.5
Config.LimiteLateral = 27
Config.VelocidadeLateral = 26
Config.LarguraGoleiro = 4.2
Config.RaioAnel = 5
Config.PosicaoAneis = { 0.3, 0.55, 0.78 }
Config.Preparo = 0.45 -- camera lenta antes da bola sair

Config.SubidaBarra = 1.1 -- segundos para a barra encher
Config.PerfeitoMin = 0.8
Config.PerfeitoMax = 0.95
Config.ForcaMinima = 0.35 -- abaixo disso a bola nao chega

Config.ChanceDourada = 0.1
Config.GarantiaEpico = 20 -- gols seguidos sem Epico ou melhor
Config.SorteMaxima = 20
Config.TempoRevelacao = 4.2

Config.GiganteLocal = Vector3.new(472, 9.5, 0)
Config.GigantePrimeira = 60
Config.GiganteIntervalo = 240
Config.GiganteDuracao = 45

export type Raridade = { nome: string, peso: number, cor: Color3, bonus: number, ordem: number }
Config.Raridades = {
	Comum = { nome = "COMUM", peso = 60, cor = Color3.fromRGB(205, 215, 230), bonus = 0.05, ordem = 1 },
	Raro = { nome = "RARO", peso = 25, cor = Color3.fromRGB(70, 165, 255), bonus = 0.15, ordem = 2 },
	Epico = { nome = "ÉPICO", peso = 10, cor = Color3.fromRGB(185, 85, 255), bonus = 0.3, ordem = 3 },
	Lendario = { nome = "LENDÁRIO", peso = 4, cor = Color3.fromRGB(255, 190, 40), bonus = 0.6, ordem = 4 },
	Mitico = { nome = "MÍTICO", peso = 0.9, cor = Color3.fromRGB(255, 65, 95), bonus = 1.2, ordem = 5 },
	Secreto = { nome = "SECRETO", peso = 0.1, cor = Color3.fromRGB(60, 255, 200), bonus = 3, ordem = 6 },
} :: { [string]: Raridade }
Config.OrdemRaridades = { "Comum", "Raro", "Epico", "Lendario", "Mitico", "Secreto" }

export type Craque = { id: string, nome: string, raridade: string, camisa: Color3, detalhe: Color3, numero: string }
Config.Craques = {
	{ id = "ze", nome = "Zé Canelada", raridade = "Comum", camisa = Color3.fromRGB(235, 95, 80), detalhe = Color3.fromRGB(255, 255, 255), numero = "3" },
	{ id = "bolinha", nome = "Bolinha", raridade = "Comum", camisa = Color3.fromRGB(95, 200, 110), detalhe = Color3.fromRGB(255, 240, 120), numero = "14" },
	{ id = "pipoca", nome = "Pipoca Veloz", raridade = "Raro", camisa = Color3.fromRGB(60, 140, 255), detalhe = Color3.fromRGB(255, 255, 255), numero = "7" },
	{ id = "drible", nome = "Drible Doido", raridade = "Raro", camisa = Color3.fromRGB(40, 210, 220), detalhe = Color3.fromRGB(255, 90, 160), numero = "11" },
	{ id = "muralha", nome = "Muralha", raridade = "Epico", camisa = Color3.fromRGB(125, 60, 200), detalhe = Color3.fromRGB(230, 190, 255), numero = "1" },
	{ id = "trivela", nome = "Rei da Trivela", raridade = "Lendario", camisa = Color3.fromRGB(255, 180, 30), detalhe = Color3.fromRGB(110, 40, 20), numero = "8" },
	{ id = "trovao", nome = "Trovão 10", raridade = "Mitico", camisa = Color3.fromRGB(210, 30, 60), detalhe = Color3.fromRGB(255, 235, 90), numero = "10" },
	{ id = "zero", nome = "O Camisa 0", raridade = "Secreto", camisa = Color3.fromRGB(15, 18, 30), detalhe = Color3.fromRGB(60, 255, 200), numero = "0" },
} :: { Craque }

Config.Auras = {
	{ nome = "Sem aura", minimo = 0, cor = Color3.fromRGB(200, 205, 220) },
	{ nome = "Faísca", minimo = 30, cor = Color3.fromRGB(255, 205, 70) },
	{ nome = "Chama Azul", minimo = 150, cor = Color3.fromRGB(60, 150, 255) },
	{ nome = "Aura Suprema", minimo = 500, cor = Color3.fromRGB(200, 80, 255) },
}

function Config.craque(id: string): Craque?
	for _, c in Config.Craques do
		if c.id == id then
			return c
		end
	end
	return nil
end

function Config.nivelAura(aura: number): number
	local nivel = 1
	for i, a in Config.Auras do
		if aura >= a.minimo then
			nivel = i
		end
	end
	return nivel
end

function Config.custoSorte(nivel: number): number
	return math.floor(50 * 1.6 ^ nivel)
end

-- Chances finais (0 a 1) de cada raridade para uma sorte.
function Config.chances(sorte: number): { [string]: number }
	local total, r = 0, {}
	for id, raridade in Config.Raridades do
		local peso = if id == "Comum" then raridade.peso else raridade.peso * sorte
		r[id] = peso
		total += peso
	end
	for id, peso in r do
		r[id] = peso / total
	end
	return r
end

-- A barra sobe e desce enquanto o jogador segura.
function Config.forca(segurou: number): number
	local fase = (segurou / Config.SubidaBarra) % 2
	return if fase <= 1 then fase else 2 - fase
end

function Config.duracaoVoo(forca: number): number
	return 3.3 - 0.8 * forca
end

function Config.fimVoo(forca: number): number
	return if forca < Config.ForcaMinima then 0.3 + 0.5 * forca / Config.ForcaMinima else 1
end

function Config.posicaoBola(p: number, x: number, forca: number): Vector3
	local fim = Config.fimVoo(forca)
	local altura = 7 + 10 * forca
	local q = math.clamp(p / fim, 0, 1)
	local y = 2 + 4 * altura * q * (1 - q) + (if fim == 1 then 4 * q else 0)
	return Vector3.new(Config.LocalChute.X + x, y, Config.LocalChute.Z - Config.Comprimento * p)
end

function Config.goleiroX(tempo: number): number
	return 11.5 * math.sin(tempo * 1.3)
end

-- Posicao lateral da bola no instante t do voo, a partir das mudancas de direcao.
-- Cliente e servidor usam esta mesma conta, por isso sempre concordam.
export type Mudanca = { t: number, direcao: number }
function Config.simularX(mudancas: { Mudanca }, t: number): number
	local x = 0
	for i, m in mudancas do
		if m.t >= t then
			break
		end
		local prox = mudancas[i + 1]
		local ate = if prox then math.min(prox.t, t) else t
		x = math.clamp(x + m.direcao * Config.VelocidadeLateral * (ate - m.t), -Config.LimiteLateral, Config.LimiteLateral)
	end
	return x
end

-- "GOL", "FRACO", "FORA" ou "DEFENDEU". chegada = hora do servidor em que a bola chega.
function Config.julgar(forca: number, x: number, chegada: number): string
	if forca < Config.ForcaMinima then
		return "FRACO"
	elseif math.abs(x) > Config.MeiaLarguraGol then
		return "FORA"
	elseif math.abs(x - Config.goleiroX(chegada)) < Config.LarguraGoleiro then
		return "DEFENDEU"
	end
	return "GOL"
end

return Config
