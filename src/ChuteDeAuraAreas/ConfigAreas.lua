--!strict
-- Areas de chute: cada area tem campo, gol e goleiro proprios. Servidor e cliente usam os mesmos numeros.
-- Todas sao copias do campo 1 (Config.LocalChute) andando para o lado, em X. Entre elas so se passa por portal.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura"):WaitForChild("Config"))
local C = {}

C.Espaco = 5000 -- cada area e um mundo separado: longe o bastante para nunca ver o vizinho
C.InicioX = Config.LocalChute.X
C.RuaZ = 38 -- meio da avenida
C.PortalZ = 32 -- meio dos portais, nas pontas da avenida: mais para dentro, para nao entrar no muro
C.PortalX = 170 -- distancia do portal ate o meio do campo: ida em +X, volta em -X

-- craque, raridade e estrelas = quem defende o gol, do mais fraco ao melhor (visual em ServerStorage.ConstrutorGoleiros)
-- goleiro = FORCA dele: quem tem menos poder que isso NUNCA faz gol neste campo (ele pega 100%). Deve sempre subir de um
-- campo para o outro e ficar abaixo da rede (Config.ResistenciaRede). velocidade = quao rapido ele anda; premio = vezes nas moedas do gol
export type Area = { nome: string, icone: string, preco: number, cor: Color3, premio: number, goleiro: number, velocidade: number, craque: string, raridade: string, estrelas: number }
C.Areas = {
	{ nome = "Campinho", icone = "⚽", preco = 0, cor = Color3.fromRGB(90, 220, 110), premio = 1, goleiro = 20, velocidade = 1.3, craque = "Cassiglove", raridade = "COMUM", estrelas = 1 },
	{ nome = "Praia do Gol", icone = "🏖️", preco = 480, cor = Color3.fromRGB(255, 205, 90), premio = 5, goleiro = 600, velocidade = 1.45, craque = "Rogério Senior", raridade = "RARO", estrelas = 2 },
	{ nome = "Neve Gelada", icone = "❄️", preco = 6000, cor = Color3.fromRGB(130, 225, 255), premio = 25, goleiro = 4000, velocidade = 1.6, craque = "Manuel Noper", raridade = "ÉPICO", estrelas = 3 },
	{ nome = "Vulcão Furioso", icone = "🌋", preco = 60000, cor = Color3.fromRGB(255, 100, 45), premio = 125, goleiro = 25000, velocidade = 1.75, craque = "Taffarsave", raridade = "LENDÁRIO", estrelas = 4 },
	{ nome = "Galáxia da Bola", icone = "🪐", preco = 500000, cor = Color3.fromRGB(175, 95, 255), premio = 625, goleiro = 150000, velocidade = 1.9, craque = "Gigi Bufforever", raridade = "LENDÁRIO", estrelas = 5 },
	{ nome = "Reino da Aura", icone = "👑", preco = 4000000, cor = Color3.fromRGB(255, 215, 80), premio = 3125, goleiro = 900000, velocidade = 2.1, craque = "Lev Yashow", raridade = "SECRETO", estrelas = 6 },
} :: { Area }

-- Academia do campo; os pesos e multiplicadores ficam em ConfigCadeiras.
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

-- Portal no chao: lado 1 = proximo mundo, -1 = mundo anterior.
function C.portal(area: number, lado: number): Vector3
	return Vector3.new(C.localChute(area).X + lado * C.PortalX, 0, C.PortalZ)
end

-- Onde se aparece ao sair de um portal e para onde se olha.
function C.chegada(area: number, lado: number): (Vector3, Vector3)
	return C.portal(area, lado) - Vector3.new(lado * 16, 0, 0), Vector3.new(-lado, 0, 0)
end

function C.posicaoBola(p: number, x: number, forca: number, area: number): Vector3
	return Config.posicaoBola(p, x, forca) + C.desvio(area)
end

-- >>> AJUSTE AQUI A DIFICULDADE DO GOLEIRO, um por campo <<<
-- reflexo = segundos ate ele perceber o que a bola fez; corrida = studs por segundo (a bola anda de lado a Config.VelocidadeLateral)
-- leitura = quantos segundos a frente ele adivinha a curva; erro = quanto ele pode se posicionar torto
-- aposta = chance de escolher um canto antes da hora; memoria = quanto essa chance sobe com quem so chuta no canto
export type Cerebro = { reflexo: number, corrida: number, leitura: number, erro: number, aposta: number, memoria: number }
C.Cerebros = {
	{ reflexo = 0.29, corrida = 16, leitura = 0.35, erro = 4.8, aposta = 0.18, memoria = 0.25 },
	{ reflexo = 0.27, corrida = 17.5, leitura = 0.35, erro = 4.5, aposta = 0.18, memoria = 0.3 },
	{ reflexo = 0.255, corrida = 18.5, leitura = 0.4, erro = 4.2, aposta = 0.18, memoria = 0.35 },
	{ reflexo = 0.24, corrida = 19.5, leitura = 0.4, erro = 4, aposta = 0.18, memoria = 0.4 },
	{ reflexo = 0.22, corrida = 21, leitura = 0.45, erro = 3.8, aposta = 0.18, memoria = 0.45 },
	{ reflexo = 0.19, corrida = 23, leitura = 0.45, erro = 3.6, aposta = 0.18, memoria = 0.5 },
} :: { Cerebro }
-- goleiro mais forte que o jogador: acompanha a bola sem errar
C.CerebroForte = { reflexo = 0.1, corrida = 34, leitura = 0, erro = 0, aposta = 0, memoria = 0 } :: Cerebro
C.AlcanceNormal = 5.8 -- studs que ele alcanca para cada lado; maior = pega mais bola que passa perto
C.AlcanceTotal = 100 -- maior que o gol inteiro: nada passa
C.ApostaQuando = 0.9 -- segundos antes da chegada em que ele se joga para o canto escolhido
C.ApostaLonge = 8.5 -- ate onde ele vai nessa aposta
C.GolsLembrados = 4 -- quantos gols seus ele lembra

-- O goleiro ganha de quem tem menos poder que a forca dele.
function C.goleiroMaisForte(area: number, poder: number): boolean
	return poder < C.Areas[area].goleiro
end

-- Humor do goleiro neste chute; so o servidor sorteia. gols = onde entraram os ultimos gols (lado, em studs).
-- certeiro = o goleiro e mais forte e vai pegar com certeza
export type Defesa = { erro: number, aposta: number, certeiro: boolean? }
function C.pensar(area: number, gols: { number }, rng: Random, poder: number): Defesa
	if C.goleiroMaisForte(area, poder) then
		return { erro = 0, aposta = 0, certeiro = true }
	end
	local cerebro = C.Cerebros[area]
	local lado, canto = 0, 0
	for _, x in gols do
		lado += math.clamp(x / 12, -1, 1) / C.GolsLembrados
		canto += math.min(math.abs(x) / 12, 1) / C.GolsLembrados
	end
	local aposta = 0
	if rng:NextNumber() < cerebro.aposta + cerebro.memoria * canto then
		aposta = if rng:NextNumber() < 0.5 + 0.4 * lado then 1 else -1
	end
	return { erro = rng:NextNumber(-cerebro.erro, cerebro.erro), aposta = aposta }
end

-- Onde o goleiro esta t segundos depois do chute: ve a bola com atraso, le a curva e corre ate la.
-- Cliente e servidor usam esta mesma conta, em passos fixos, por isso sempre concordam.
function C.goleiroNoVoo(mudancas: { Config.Mudanca }, t: number, inicio: number, duracao: number, area: number, defesa: Defesa): number
	local cerebro = if defesa.certeiro then C.CerebroForte else C.Cerebros[area]
	local x = C.goleiroX(inicio, area)
	local bola, visto, i, s = 0, 0, 0, 0 -- bola = onde ele viu a bola; visto = ate que instante ele ja viu
	t = math.min(t, duracao)
	while s < t do
		local dt = math.min(1 / 60, t - s)
		s += dt
		local ve = s - cerebro.reflexo
		local alvo = 0
		if ve > 0 then
			while true do
				local prox = mudancas[i + 1]
				local ate = if prox and prox.t < ve then prox.t else ve
				local direcao = if i > 0 then mudancas[i].direcao else 0
				bola = math.clamp(bola + direcao * Config.VelocidadeLateral * (ate - visto), -Config.LimiteLateral, Config.LimiteLateral)
				visto = ate
				if not prox or prox.t >= ve then
					break
				end
				i += 1
			end
			local direcao = if i > 0 then mudancas[i].direcao else 0
			alvo = bola + direcao * Config.VelocidadeLateral * math.min(cerebro.leitura, duracao - ve)
		end
		if defesa.aposta ~= 0 and duracao - s < C.ApostaQuando and math.abs(alvo) < 7 then
			alvo = defesa.aposta * C.ApostaLonge
		end
		alvo = math.clamp(alvo + defesa.erro, -13.8, 13.8) -- nao sai do gol
		x += math.clamp(alvo - x, -cerebro.corrida * dt, cerebro.corrida * dt)
	end
	return x
end

-- Posicao lateral do goleiro enquanto ninguem chuta, a partir do meio do gol.
function C.goleiroX(tempo: number, area: number): number
	return 11.5 * math.sin(tempo * C.Areas[area].velocidade)
end

-- Quanto o goleiro alcanca para cada lado: o gol inteiro se ele for mais forte; senao, menos quanto mais forte voce for.
function C.alcance(area: number, poder: number): number
	if C.goleiroMaisForte(area, poder) then
		return C.AlcanceTotal
	end
	local razao = poder / C.Areas[area].goleiro
	return C.AlcanceNormal - 0.5 * math.min(math.log10(razao), 1)
end

-- "GOL", "FRACO", "FORA" ou "DEFENDEU". goleiro = onde ele esta quando a bola chega.
function C.julgar(forca: number, x: number, goleiro: number, alcance: number): string
	if forca < Config.ForcaMinima then
		return "FRACO"
	elseif math.abs(x) > Config.MeiaLarguraGol then
		return "FORA"
	elseif math.abs(x - goleiro) < alcance then
		return "DEFENDEU"
	end
	return "GOL"
end

-- Moedas do gol: valem mais em cada area e com mais poder.
function C.multGol(area: number, poder: number): number
	return C.Areas[area].premio * (1 + math.log10(poder + 1) * 0.2)
end

-- Aplicar os multiplicadores antes de arredondar, inclusive no chute perfeito.
C.PremioErro = 2
C.PremioGigante = 85
function C.premioGol(area: number, poder: number, bonus: number, perfeito: boolean, dourada: boolean): number
	return math.floor(13 * bonus * (if perfeito then 2 else 1) * (if dourada then 3 else 1) * C.multGol(area, poder))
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
