-- Anima os craques (bonecos de blocos): parado, corrida e comemoracoes.
-- Tudo por conta: nada de Humanoid nem Animator. Chame UMA funcao por quadro para cada modelo.
--   AnimaCraque.andar(m, cf, tempo, dt)    corrida; a velocidade sai do proprio cf
--   AnimaCraque.parado(m, cf, tempo)       respira e olha em volta
--   AnimaCraque.comemorar(m, cf, nome, t)  t = segundos desde o comeco da comemoracao
-- cf fica nos pes e a frente e -Z. O ultimo parametro (opcional) e a distancia da camera:
-- acima de 80 studs pula bracos e pernas e so mexe 1 quadro em cada 4; acima de 30 nao estica e mexe 1 em cada 2
-- (cada boneco tem ~35 pecas; 30 deles custam ~4 ms por quadro num PC).
local Config = require(script.Parent.Config)
local Modelos = require(script.Parent.Modelos)

local AnimaCraque = {}
local V, ZERO = Vector3.new, Vector3.zero
local sin, cos, abs, rad, pi = math.sin, math.cos, math.abs, math.rad, math.pi

-- Pose: angulos em graus. Braco/perna: X+ para a frente, Z+ para +X (fora no lado direito).
-- corpo gira o boneco inteiro, pos anda em studs (escala 1), amassa estica (+) ou achata (-),
-- mortal gira em volta da barriga e senta baixa o quadril ate o chao (1 = sentado).
local MEMBROS = { "bracoE", "bracoD", "pernaE", "pernaD", "cabeca", "tronco" }
local VETORES = { "bracoE", "bracoD", "pernaE", "pernaD", "cabeca", "tronco", "corpo", "pos" }
local NUMEROS = { "amassa", "mortal", "senta" }
local PERNA = 1.69 -- altura do quadril na escala 1
local LONGE, MEDIO = 80, 30
local TROCA = 0.16 -- segundos para passar de uma animacao para outra

local function nova()
	local p = {}
	for _, k in VETORES do
		p[k] = ZERO
	end
	for _, k in NUMEROS do
		p[k] = 0
	end
	return p
end

local estados = setmetatable({}, { __mode = "k" })
local function estadoDe(m)
	local e = estados[m]
	if not e then
		local semente = 0
		for i = 1, #m.Name do
			semente = (semente * 31 + string.byte(m.Name, i)) % 9973
		end
		e = {
			semente = semente, modo = nil, mudou = 0,
			alvo = nova(), visto = nova(), de = nova(), juntas = {}, fase = semente % 7, vel = 0, curva = 0, mola = 0, molaV = 0,
		}
		estados[m] = e
	end
	return e
end

-- ritmo -------------------------------------------------------------
local RITMO = {
	linear = function(k) return k end,
	suave = function(k) return k * k * (3 - 2 * k) end,
	entra = function(k) return k * k end,
	sai = function(k) return 1 - (1 - k) * (1 - k) end,
	estala = function(k) -- passa do ponto e volta
		local q = k - 1
		return 1 + 2.70158 * q * q * q + 1.70158 * q * q
	end,
	seco = function(k) return math.min(k * 4, 1) end, -- robo: chega rapido e trava
}

local function quadros(lista, t, p)
	local n = #lista
	local i = 1
	while i < n and lista[i + 1].t <= t do
		i += 1
	end
	local a, b = lista[i], lista[math.min(i + 1, n)]
	local k = if b == a then 1 else RITMO[b.r or "suave"](math.clamp((t - a.t) / (b.t - a.t), 0, 1))
	for _, c in VETORES do
		local x, y = a[c] or ZERO, b[c] or ZERO
		p[c] = if x == y then x else x + (y - x) * k
	end
	for _, c in NUMEROS do
		local x, y = a[c] or 0, b[c] or 0
		p[c] = x + (y - x) * k
	end
end

-- comemoracoes ------------------------------------------------------
local Festas = {}

-- corre, pula girando e cai de peito aberto
local SALTO = {
	{ t = 0 },
	{ t = 0.16, r = "sai", amassa = -0.2, bracoE = V(-45, 0, -15), bracoD = V(-45, 0, 15), tronco = V(-14, 0, 0) },
	{ t = 0.4, r = "sai", amassa = 0.12, pos = V(0, 1.5, 0), corpo = V(0, 210, 0), bracoE = V(150, 0, -25), bracoD = V(150, 0, 25), pernaE = V(-25, 0, -6), pernaD = V(20, 0, 6) },
	{ t = 0.62, r = "entra", amassa = 0.05, corpo = V(0, 360, 0), bracoE = V(60, 0, -60), bracoD = V(60, 0, 60), pernaE = V(0, 0, -18), pernaD = V(0, 0, 18) },
	{ t = 0.7, r = "sai", amassa = -0.24, corpo = V(0, 360, 0), bracoE = V(-22, 0, -38), bracoD = V(-22, 0, 38), pernaE = V(0, 0, -26), pernaD = V(0, 0, 26), tronco = V(-10, 0, 0) },
	{ t = 0.95, r = "estala", corpo = V(0, 360, 0), bracoE = V(-28, 0, -42), bracoD = V(-28, 0, 42), pernaE = V(0, 0, -20), pernaD = V(0, 0, 20), tronco = V(10, 0, 0), cabeca = V(14, 0, 0) },
}
function Festas.salto(t, p)
	quadros(SALTO, t, p)
	if t > 0.95 then
		p.amassa = sin((t - 0.95) * 26) * 0.03 * math.max(1 - (t - 0.95), 0)
	end
end

local DEDOS = {
	{ t = 0 },
	{ t = 0.2, r = "sai", amassa = -0.12, cabeca = V(-22, 0, 0), bracoE = V(20, 0, 10), bracoD = V(20, 0, -10) },
	{ t = 0.5, r = "estala", amassa = 0.05, cabeca = V(26, 0, 0), tronco = V(9, 0, 0), bracoE = V(168, 0, -12), bracoD = V(168, 0, 12) },
}
function Festas.dedos_ceu(t, p)
	quadros(DEDOS, t, p)
	if t > 0.5 then
		local s = sin((t - 0.5) * 5)
		p.bracoE += V(s * 9, 0, 0)
		p.bracoD -= V(s * 9, 0, 0)
		p.corpo = V(0, s * 7, s * 3)
		p.amassa = 0.03 + abs(s) * 0.03
	end
end

local CRUZADOS = {
	{ t = 0 },
	{ t = 0.18, r = "sai", bracoE = V(45, 0, -65), bracoD = V(45, 0, 65), amassa = 0.06 },
	{ t = 0.4, r = "estala", bracoE = V(54, 0, 52), bracoD = V(68, 0, -52), tronco = V(4, 0, 0), cabeca = V(6, 0, 0), pernaE = V(0, 0, -11), pernaD = V(0, 0, 11), amassa = -0.05 },
	{ t = 0.6, bracoE = V(54, 0, 52), bracoD = V(68, 0, -52), tronco = V(4, 0, 0), cabeca = V(6, 0, 0), pernaE = V(0, 0, -11), pernaD = V(0, 0, 11) },
}
function Festas.bracos_cruzados(t, p)
	quadros(CRUZADOS, t, p)
	if t > 0.6 then -- balanca a cabeca como quem diz "eu avisei"
		p.cabeca = V(4 - abs(sin((t - 0.6) * 4)) * 14, sin((t - 0.6) * 2) * 14, 0)
		p.amassa = sin(t * 5) * 0.015
	end
end

function Festas.samba(t, p)
	local e = math.min(t / 0.2, 1)
	local s, d = sin(t * 13), sin(t * 6.5)
	p.pernaE, p.pernaD = V(s * 30 * e, 0, -5), V(-s * 30 * e, 0, 5)
	p.tronco = V(-4, s * 16 * e, d * 9 * e)
	p.cabeca = V(4, -s * 10 * e, -d * 9 * e)
	p.bracoE, p.bracoD = V((95 + d * 45) * e, 0, -28 * e), V((95 - d * 45) * e, 0, 28 * e)
	p.corpo = V(0, d * 24 * e, 0)
	p.pos = V(d * 0.45 * e, abs(s) * 0.22 * e, 0)
	p.amassa = (abs(s) - 0.5) * 0.1 * e
end

local DESLIZE = {
	{ t = 0, pos = V(0, 0, 2.6) },
	{ t = 0.22, r = "linear", pos = V(0, 0.75, 1.7), corpo = V(-10, 0, 0), bracoE = V(-50, 0, -20), bracoD = V(-50, 0, 20), pernaE = V(30, 0, 0), pernaD = V(-20, 0, 0) },
	{ t = 0.42, r = "entra", senta = 0.86, amassa = -0.12, pos = V(0, 0, 0.6), pernaE = V(-80, 0, -10), pernaD = V(-80, 0, 10), bracoE = V(40, 0, -60), bracoD = V(40, 0, 60), tronco = V(-8, 0, 0) },
	{ t = 0.95, r = "sai", senta = 0.86, pos = V(0, 0, -1), pernaE = V(-80, 0, -12), pernaD = V(-80, 0, 12), bracoE = V(125, 0, -42), bracoD = V(125, 0, 42), tronco = V(20, 0, 0), cabeca = V(18, 0, 0) },
}
function Festas.deslize(t, p)
	quadros(DESLIZE, t, p)
	if t > 0.95 then
		local s = sin((t - 0.95) * 9)
		p.bracoE += V(s * 10, 0, 0)
		p.bracoD += V(s * 10, 0, 0)
		p.amassa = s * 0.025
	end
end

local ROBO = {
	{ t = 0 },
	{ t = 0.25, r = "seco", bracoE = V(90, 0, 0), bracoD = V(0, 0, 8), cabeca = V(0, 40, 0), amassa = -0.03 },
	{ t = 0.5, r = "seco", bracoE = V(90, 0, 0), bracoD = V(90, 0, 0), cabeca = V(0, -40, 0), corpo = V(0, 25, 0) },
	{ t = 0.75, r = "seco", bracoE = V(0, 0, -90), bracoD = V(0, 0, 90), corpo = V(0, 25, 0), tronco = V(0, 0, 10) },
	{ t = 1, r = "seco", bracoE = V(0, 0, -90), bracoD = V(170, 0, 0), corpo = V(0, -25, 0), tronco = V(0, 0, -10), cabeca = V(0, 30, 0) },
	{ t = 1.25, r = "seco", bracoE = V(170, 0, 0), bracoD = V(0, 0, 90), corpo = V(0, -25, 0), tronco = V(0, 0, 10), cabeca = V(0, -30, 0) },
	{ t = 1.5, r = "seco", bracoE = V(90, 0, 0), bracoD = V(90, 0, 0), tronco = V(-22, 0, 0) },
	{ t = 1.75, r = "seco", bracoE = V(-25, 0, -40), bracoD = V(-25, 0, 40), pernaE = V(0, 0, -16), pernaD = V(0, 0, 16), cabeca = V(12, 0, 0), amassa = 0.05 },
}
function Festas.robo(t, p)
	quadros(ROBO, t, p)
end

local MEDITAR = {
	{ t = 0 },
	{ t = 0.2, r = "sai", pos = V(0, 1.1, 0), amassa = 0.1, bracoE = V(70, 0, -40), bracoD = V(70, 0, 40) },
	{ t = 0.42, r = "entra", senta = 1, amassa = -0.18, pernaE = V(84, 0, -26), pernaD = V(84, 0, 26), bracoE = V(38, 0, -30), bracoD = V(38, 0, 30) },
	{ t = 0.85, r = "estala", senta = 1, pos = V(0, 0.7, 0), pernaE = V(84, 0, -26), pernaD = V(84, 0, 26), bracoE = V(48, 0, -34), bracoD = V(48, 0, 34), cabeca = V(-8, 0, 0) },
}
function Festas.meditar(t, p)
	quadros(MEDITAR, t, p)
	if t > 0.85 then -- fica flutuando
		p.pos += V(0, sin((t - 0.85) * 2.6) * 0.22, 0)
		p.corpo = V(0, sin((t - 0.85) * 1.3) * 10, 0)
	end
end

function Festas.aviao(t, p)
	local e = math.min(t / 0.25, 1)
	local a = t * 4.6
	local s = sin(t * 15)
	p.bracoE, p.bracoD = V(0, 0, -88 * e), V(0, 0, 88 * e)
	p.pernaE, p.pernaD = V(s * 42 * e, 0, 0), V(-s * 42 * e, 0, 0)
	p.pos = V(sin(a) * 1.15, abs(s) * 0.25 * e, (1 - cos(a)) * 0.55)
	p.corpo = V(-12 * e, -cos(a) * 38 * e, -cos(a) * 20 * e)
	p.amassa = (abs(s) - 0.5) * 0.07
end

-- maos juntas na frente do peito (la em cima a cabeca grande nao deixa ver)
local CORACAO = {
	{ t = 0 },
	{ t = 0.18, r = "sai", amassa = -0.14, bracoE = V(20, 0, -30), bracoD = V(20, 0, 30) },
	{ t = 0.45, r = "estala", bracoE = V(62, 0, 40), bracoD = V(62, 0, -40), cabeca = V(6, 0, 0) },
}
function Festas.coracao(t, p)
	quadros(CORACAO, t, p)
	if t > 0.45 then
		local s = sin((t - 0.45) * 5.5)
		local bate = abs(sin((t - 0.45) * 5.5)) ^ 3 * 12 -- o coracao pulsa
		p.bracoE += V(bate, 0, 0)
		p.bracoD += V(bate, 0, 0)
		p.corpo = V(0, 0, s * 9)
		p.cabeca = V(6, 0, -s * 14)
		p.pos = V(s * 0.25, abs(s) * 0.3, 0)
		p.amassa = (abs(s) - 0.5) * 0.09
	end
end

local SOCO = {
	{ t = 0 },
	{ t = 0.14, r = "sai", amassa = -0.2, bracoD = V(-50, 0, 10), bracoE = V(35, 0, 0), tronco = V(-12, -18, 0) },
	{ t = 0.38, r = "sai", amassa = 0.14, pos = V(0, 1.2, 0), bracoD = V(176, 0, 4), bracoE = V(38, 0, 18), pernaE = V(48, 0, 0), pernaD = V(-28, 0, 0), tronco = V(6, 18, 0), cabeca = V(18, 0, 0) },
	{ t = 0.6, r = "entra", bracoD = V(120, 0, 6), bracoE = V(30, 0, 10) },
	{ t = 0.68, r = "sai", amassa = -0.18, bracoD = V(20, 0, 8), bracoE = V(20, 0, -8), tronco = V(-14, 0, 0) },
}
function Festas.soco(t, p)
	if t < 1.36 then
		quadros(SOCO, t % 0.68, p)
	else -- termina com o punho fechado para o alto
		quadros(SOCO, 0.38, p)
		p.pos, p.pernaE, p.pernaD = ZERO, V(0, 0, -12), V(0, 0, 12)
		p.bracoD += V(sin(t * 14) * 10, 0, 0)
		p.amassa = sin(t * 14) * 0.02
	end
end

local MORTAL = {
	{ t = 0 },
	{ t = 0.18, r = "sai", amassa = -0.24, bracoE = V(-55, 0, -10), bracoD = V(-55, 0, 10), tronco = V(-16, 0, 0) },
	{ t = 0.46, r = "sai", amassa = 0.1, pos = V(0, 2.2, 0), mortal = 190, bracoE = V(70, 0, 0), bracoD = V(70, 0, 0), pernaE = V(75, 0, 0), pernaD = V(75, 0, 0) },
	{ t = 0.74, r = "entra", mortal = 360, bracoE = V(120, 0, -30), bracoD = V(120, 0, 30) },
	{ t = 0.82, r = "sai", mortal = 360, amassa = -0.24, bracoE = V(40, 0, -70), bracoD = V(40, 0, 70), tronco = V(-14, 0, 0) },
	{ t = 1.1, r = "estala", mortal = 360, bracoE = V(160, 0, -35), bracoD = V(160, 0, 35), pernaE = V(0, 0, -14), pernaD = V(0, 0, 14), cabeca = V(12, 0, 0) },
}
function Festas.mortal(t, p)
	quadros(MORTAL, t, p)
end

-- dedo na boca: pede silencio para a torcida
local SILENCIO = {
	{ t = 0 },
	{ t = 0.4, r = "estala", bracoD = V(122, 0, -34), bracoE = V(-8, 0, -14), tronco = V(-8, 0, 0), cabeca = V(-4, 0, 0) },
}
function Festas.silencio(t, p)
	quadros(SILENCIO, t, p)
	local k = math.max(t - 0.4, 0)
	p.corpo = V(0, sin(k * 2.4) * 30, 0)
	p.cabeca += V(0, sin(k * 2.4) * 18, 0)
	p.amassa = sin(k * 5) * 0.015
end

-- embala o bebe de um lado para o outro
function Festas.embala(t, p)
	local e = math.min(t / 0.25, 1)
	local s = sin(t * 6)
	p.bracoE, p.bracoD = V(68 * e, 0, (26 + s * 22) * e), V(68 * e, 0, (-26 + s * 22) * e)
	p.tronco = V(-6, 0, s * 9 * e)
	p.cabeca = V(-12 * e, 0, s * 8 * e)
	p.pernaE, p.pernaD = V(0, 0, -8), V(0, 0, 8)
	p.pos = V(s * 0.2, abs(cos(t * 6)) * 0.12 * e, 0)
	p.amassa = (abs(s) - 0.5) * 0.05
end

-- dancinha de passo cruzado com os bracos embalando
function Festas.dancinha(t, p)
	local e = math.min(t / 0.18, 1)
	local s = sin(t * 11)
	p.pernaE, p.pernaD = V(math.max(s, 0) * 55 * e, 0, -math.max(-s, 0) * 14), V(math.max(-s, 0) * 55 * e, 0, math.max(s, 0) * 14)
	p.bracoE, p.bracoD = V((25 + s * 60) * e, 0, -14), V((25 + s * 60) * e, 0, 14)
	p.tronco, p.cabeca = V(-10 * e, 0, s * 5), V(8 * e, sin(t * 5.5) * 22, 0)
	p.pos = V(0, abs(cos(t * 11)) * 0.3 * e, 0)
	p.corpo = V(0, sin(t * 2.75) * 35 * e, 0)
	p.amassa = (0.5 - abs(s)) * 0.12 * e
end

-- reverencia de rei e bracos para a galera
local REVERENCIA = {
	{ t = 0 },
	{ t = 0.3, r = "sai", bracoD = V(60, 0, 80), bracoE = V(0, 0, -20), cabeca = V(8, 0, 0) },
	{ t = 0.6, r = "suave", tronco = V(-46, 0, 0), bracoD = V(62, 0, -44), bracoE = V(-55, 0, -14), cabeca = V(-10, 0, 0), pernaE = V(-14, 0, 0), pernaD = V(8, 0, 0) },
	{ t = 1.05, tronco = V(-46, 0, 0), bracoD = V(62, 0, -44), bracoE = V(-55, 0, -14), cabeca = V(-10, 0, 0), pernaE = V(-14, 0, 0), pernaD = V(8, 0, 0) },
	{ t = 1.35, r = "estala", tronco = V(10, 0, 0), bracoE = V(30, 0, -96), bracoD = V(30, 0, 96), cabeca = V(12, 0, 0), amassa = 0.04 },
}
function Festas.reverencia(t, p)
	quadros(REVERENCIA, t, p)
end

AnimaCraque.Nomes = {}
for nome in Festas do
	table.insert(AnimaCraque.Nomes, nome)
end
table.sort(AnimaCraque.Nomes)
AnimaCraque.Duracao = 2.4 -- segundos ate a comemoracao ficar completa

-- Comemoracao propria de cada craque: campo "festa" do Config ou uma fixa tirada do id.
function AnimaCraque.festa(id)
	local c = Config.craque(id) :: any
	if c and c.festa and Festas[c.festa] then
		return c.festa
	end
	local h = 7
	for i = 1, #id do
		h = (h * 33 + string.byte(id, i)) % 100003
	end
	return AnimaCraque.Nomes[h % #AnimaCraque.Nomes + 1]
end

-- aplicar -------------------------------------------------------------
local function limpar(p)
	for _, k in VETORES do
		p[k] = ZERO
	end
	for _, k in NUMEROS do
		p[k] = 0
	end
	return p
end

local function volta(a) -- menor caminho: 350 graus vira -10
	return (a + 180) % 360 - 180
end

local function mudarModo(e, modo)
	if e.modo == modo then
		return
	end
	if e.modo then
		for _, k in VETORES do
			e.de[k] = e.visto[k]
		end
		for _, k in NUMEROS do
			e.de[k] = e.visto[k]
		end
		local c = e.de.corpo
		e.de.corpo = V(volta(c.X), volta(c.Y), volta(c.Z))
		e.de.mortal = volta(e.de.mortal)
		e.mudou = os.clock()
	end
	e.modo = modo
end

local function aplicar(m, e, cf, distancia)
	local longe = distancia ~= nil and distancia > LONGE
	if distancia and distancia > MEDIO then
		e.quadro = (e.quadro or e.semente) + 1
		if e.quadro % (if longe then 4 else 2) ~= 0 then
			return
		end
	end
	local p, v = e.alvo, e.visto
	local k = (os.clock() - e.mudou) / TROCA
	if k < 1 then
		k = RITMO.suave(math.max(k, 0))
		for _, c in VETORES do
			v[c] = e.de[c]:Lerp(p[c], k)
		end
		for _, c in NUMEROS do
			v[c] = e.de[c] + (p[c] - e.de[c]) * k
		end
	else
		for _, c in VETORES do
			v[c] = p[c]
		end
		for _, c in NUMEROS do
			v[c] = p[c]
		end
	end
	if not (longe and e.longe) then
		for _, c in MEMBROS do
			local a = v[c]
			e.juntas[c] = if longe or a == ZERO then nil else CFrame.Angles(rad(a.X), rad(a.Y), rad(a.Z))
		end
		Modelos.mexer(m, e.juntas)
	end
	e.longe = longe
	local escala = m:GetScale()
	local pos, c = v.pos, v.corpo
	if v.senta ~= 0 then
		pos -= V(0, v.senta * (PERNA - 0.42), 0)
	end
	local final = cf * CFrame.new(pos * escala) * CFrame.fromEulerAnglesYXZ(rad(c.X), rad(c.Y), rad(c.Z))
	if v.mortal ~= 0 then
		final *= CFrame.new(0, 2.2 * escala, 0) * CFrame.Angles(rad(v.mortal), 0, 0) * CFrame.new(0, -2.2 * escala, 0)
	end
	local s = math.clamp(v.amassa + e.mola, -0.35, 0.35)
	-- de 2 em 2 por cento: o olho nao percebe e o tamanho das pecas muda bem menos vezes
	s = if distancia and distancia > MEDIO then 0 else math.round(s * 50) / 50
	Modelos.posar(m, final, 1 - s * 0.6, 1 + s)
end

-- mola: estica subindo ou caindo e achata quando encosta no chao
local function molejo(e, cf, dt)
	local antes = e.cf or cf
	dt = math.clamp(dt, 0.001, 0.1)
	local dif = cf.Position - antes.Position
	local v = dif.Magnitude < 20 and dif / dt or ZERO
	local alvo = math.clamp(abs(v.Y) * 0.01, 0, 0.22)
	local passo = math.min(dt, 1 / 30)
	e.molaV += ((alvo - e.mola) * 320 - e.molaV * 15) * passo
	e.mola = math.clamp(e.mola + e.molaV * passo, -0.28, 0.28)
	if abs(e.mola) < 0.002 and abs(e.molaV) < 0.01 then
		e.mola = 0
	end
	local giro = math.asin(math.clamp(antes.LookVector:Cross(cf.LookVector).Y, -1, 1)) / dt
	e.cf = cf
	local k = 1 - math.exp(-10 * dt)
	e.vel += ((v * V(1, 0, 1)).Magnitude - e.vel) * k
	e.curva += (math.clamp(giro, -8, 8) - e.curva) * k
end

function AnimaCraque.andar(m, cf, tempo, dt, distancia)
	local e = estadoDe(m)
	molejo(e, cf, dt)
	mudarModo(e, "andar")
	local p = limpar(e.alvo)
	local forca = math.clamp(e.vel / 16, 0.45, 1.25)
	e.fase += dt * (6.5 + forca * 6)
	local s, c = sin(e.fase), cos(e.fase)
	local ar = abs(s)
	p.pernaE, p.pernaD = V(s * 52 * forca, 0, 0), V(-s * 52 * forca, 0, 0)
	p.bracoE, p.bracoD = V(-s * 62 * forca, 0, -9), V(s * 62 * forca, 0, 9)
	p.tronco = V(-9 * forca, s * 13 * forca, 0)
	p.cabeca = V(12 * forca, -s * 9 * forca, c * 3)
	p.corpo = V(-7 * forca, 0, math.clamp(e.curva * 4, -18, 18))
	p.pos = V(0, ar * 0.42 * forca, 0)
	p.amassa = (ar - 0.45) * 0.13
	if m.Name == "neymaravilha" then -- a cada poucos passos ele cai e sai rolando
		local k = (tempo % 3.6 - 2.5) / 1.1
		if k > 0 then
			local dobra = math.min(k * 6, (1 - k) * 6, 1)
			p.mortal = -720 * RITMO.suave(k)
			p.pos = V(0, -0.75 * dobra, 0)
			p.corpo, p.tronco, p.cabeca = ZERO, V(-24 * dobra, 0, 0), V(-20 * dobra, 0, 0)
			p.pernaE, p.pernaD = V(95 * dobra, 0, 0), V(95 * dobra, 0, 0)
			p.bracoE, p.bracoD = V(75 * dobra, 0, 14 * dobra), V(75 * dobra, 0, -14 * dobra)
		end
	end
	aplicar(m, e, cf, distancia)
end

function AnimaCraque.parado(m, cf, tempo, dt, distancia)
	local e = estadoDe(m)
	molejo(e, cf, dt or 1 / 60)
	mudarModo(e, "parado")
	local p = limpar(e.alvo)
	local t = tempo + e.semente
	local r = sin(t * 2.6)
	-- olha para um lado, espera, olha para o outro
	local passo = t * 0.45
	local i = math.floor(passo)
	local k = RITMO.suave(math.min((passo - i) * 5, 1))
	local a, b = math.noise(i * 0.73, e.semente * 0.31), math.noise((i + 1) * 0.73, e.semente * 0.31)
	local olhar = math.clamp((a + (b - a) * k) * 110, -48, 48)
	p.cabeca = V(r * 2, olhar, olhar * 0.08)
	p.tronco = V(r * 1.6, olhar * 0.16, sin(t * 1.3) * 2)
	p.bracoE, p.bracoD = V(sin(t * 1.3) * 5, 0, -5 - r * 2.5), V(-sin(t * 1.3) * 5, 0, 5 + r * 2.5)
	aplicar(m, e, cf, distancia)
end

function AnimaCraque.comemorar(m, cf, nome, t, distancia)
	local e = estadoDe(m)
	e.mola, e.molaV, e.cf, e.vel = 0, 0, cf, 0
	mudarModo(e, "festa")
	local p = limpar(e.alvo)
	t = math.max(t, 0);
	(Festas[nome] or Festas[AnimaCraque.festa(m.Name)])(t, p)
	aplicar(m, e, cf, distancia)
end

return AnimaCraque
