-- Desenho das auras (so no cliente). Cada visual junta camadas prontas: chamas, nucleo, faiscas, fumaca, aneis, cometas, raios e pecas orbitando.
--   local a = Visual.criar(personagem, aura, pasta)   a:atualizar(dt, forca, corDaCarga, detalhe)   a:remover()
-- Para um visual novo: crie Visual.Modelos.nome = function(a, c1, c2, c3) ... end e use o nome no CatalogoAuras.
local TweenService = game:GetService("TweenService")
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local T = "rbxasset://textures/particles/"
local FOGO, BRILHO, FUMACA = T .. "fire_main.dds", T .. "sparkles_main.dds", T .. "smoke_main.dds"
local BRANCO, PRETO = Color3.new(1, 1, 1), Color3.new()
local CIMA = Enum.NormalId.Top
local VOLTA = math.pi * 2
local rng = Random.new()

local Visual = { calmo = false }
-- >>> TAMANHO DAS AURAS <<< 1 = tamanho original. Vale para todas: particulas, aneis, rastros, pecas e luz.
local TAMANHO = 1.25
local ALTURA = 1.12 -- quanto os rastros sobem a mais
local QUANTIDADE = 1.12 -- particulas a mais, para o efeito maior nao ficar ralo
local Aura = {}
Aura.__index = Aura

-- { tempo, valor, variacao }
local function ns(...)
	local k = {}
	for i, v in { ... } do
		k[i] = NumberSequenceKeypoint.new(v[1], v[2], v[3] or 0)
	end
	return NumberSequence.new(k)
end
-- { tempo, cor }
local function cs(...)
	local k = {}
	for i, v in { ... } do
		k[i] = ColorSequenceKeypoint.new(v[1], v[2])
	end
	return ColorSequence.new(k)
end
local function faixa(a, b)
	return NumberRange.new(a, b or a)
end
local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end
local function fantasma(nome, tamanho, pai)
	return novo("Part", {
		Name = nome, Size = tamanho, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, CFrame = CF(0, -500, 0),
	}, pai)
end

local function maior(seq, vezes)
	local k = {}
	for i, p in seq.Keypoints do
		k[i] = NumberSequenceKeypoint.new(p.Time, p.Value * vezes, p.Envelope * vezes)
	end
	return NumberSequence.new(k)
end

-- camadas -------------------------------------------------------------
-- onde = "chao" (disco nos pes), "corpo" (volume do corpo) ou um Attachment
function Aura:emite(onde, nome, taxa, props)
	local pai = if onde == "chao" then self.chao elseif onde == "corpo" then self.corpo else onde
	local e = Instance.new("ParticleEmitter")
	e.Name, e.LightInfluence, e.EmissionDirection = nome, 0, CIMA
	if typeof(onde) == "string" then
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Cylinder, Enum.ParticleEmitterShapeStyle.Volume
	end
	for k, v in props do
		e[k] = v
	end
	e.Size, e.Speed = maior(e.Size, TAMANHO), NumberRange.new(e.Speed.Min * TAMANHO, e.Speed.Max * TAMANHO)
	e.Rate = 0
	e.Parent = pai
	table.insert(self.emissores, { e = e, taxa = taxa * QUANTIDADE, cor = e.Color })
	return e
end

-- labaredas presas ao corpo: borda escura atras, corpo colorido e miolo claro
function Aura:chamas(altura, largura, taxa, c1, c2, c3)
	local function chama(nome, q, tam, vel, cor, luz, transp, z)
		self:emite("chao", nome, taxa * q, {
			Texture = FOGO, LockedToPart = true, Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
			Color = cor, LightEmission = luz, Brightness = 2.6, Lifetime = faixa(0.45, 0.85), Speed = faixa(vel * 0.7, vel), SpreadAngle = Vector2.new(5, 5), Rotation = faixa(-14, 14), RotSpeed = faixa(-25, 25),
			Squash = ns({ 0, 0.2 }, { 1, 1.1 }), Size = ns({ 0, tam * 0.55 }, { 0.3, tam, tam * 0.15 }, { 1, tam * 0.08 }), Transparency = ns({ 0, 1 }, { 0.15, transp, 0.08 }, { 0.6, transp + 0.12, 0.08 }, { 1, 1 }), ZOffset = z,
		})
	end
	chama("Borda", 0.8, 3.4 * largura, altura * 1.7, cs({ 0, c1 }, { 0.5, c3 }, { 1, c3 }), 0.5, 0.3, -1.9)
	chama("Labareda", 1, 2.7 * largura, altura * 1.5, cs({ 0, c2:Lerp(c1, 0.3) }, { 0.3, c1 }, { 1, c1:Lerp(c3, 0.5) }), 0.75, 0.2, -1.4)
	chama("Miolo", 0.6, 1.6 * largura, altura * 1.15, cs({ 0, BRANCO }, { 0.4, c2 }, { 1, c1 }), 0.9, 0.45, -1)
	chama("Frente", 0.25, 1.5 * largura, altura * 1.2, cs({ 0, c2 }, { 1, c1 }), 0.6, 0.78, 1.2)
end

-- brilho macio atras do peito: da profundidade sem esconder o personagem
function Aura:nucleo(tamanho, cor, transp)
	self:emite(self.peito, "Nucleo", 5, {
		Texture = FUMACA, LockedToPart = true, Color = cs({ 0, cor:Lerp(BRANCO, 0.35) }, { 1, cor }), LightEmission = 0.9, Brightness = 1.2, Lifetime = faixa(0.9, 1.3), Speed = faixa(0), RotSpeed = faixa(-40, 40), Rotation = faixa(0, 360),
		Size = ns({ 0, tamanho * 0.7 }, { 0.5, tamanho }, { 1, tamanho * 0.8 }), Transparency = ns({ 0, 1 }, { 0.4, transp or 0.82 }, { 1, 1 }), ZOffset = -2.4,
	})
end

-- pontos de luz que sobem e somem piscando
function Aura:faiscas(taxa, tamanho, c1, c2, props)
	local base = {
		Texture = BRILHO, Color = cs({ 0, c2 }, { 0.3, c1:Lerp(c2, 0.35) }, { 1, c1 }), LightEmission = 0.9, Brightness = 2.2, Lifetime = faixa(0.7, 1.5), Speed = faixa(2, 5.5), SpreadAngle = Vector2.new(35, 35), Acceleration = V(0, 3, 0), Drag = 1,
		Rotation = faixa(0, 360), RotSpeed = faixa(-140, 140), Size = ns({ 0, 0 }, { 0.2, tamanho, tamanho * 0.3 }, { 0.6, tamanho * 0.5 }, { 1, 0 }), Transparency = ns({ 0, 0.4 }, { 0.2, 0 }, { 0.7, 0.2 }, { 1, 1 }),
	}
	for k, v in props or {} do
		base[k] = v
	end
	return self:emite("chao", "Faiscas", taxa, base)
end

-- riscos rapidos de energia para cima
function Aura:riscos(taxa, c1, c2, vel)
	self:emite("chao", "Riscos", taxa, {
		Texture = BRILHO, LockedToPart = true, Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = faixa(90), Squash = NumberSequence.new(2.2), Color = cs({ 0, c2 }, { 1, c1 }), LightEmission = 0.9, Brightness = 3,
		Lifetime = faixa(0.3, 0.6), Speed = faixa(vel * 0.6, vel), SpreadAngle = Vector2.new(4, 4), Size = ns({ 0, 0.15 }, { 0.3, 0.6 }, { 1, 0 }), Transparency = ns({ 0, 0.5 }, { 0.3, 0 }, { 1, 1 }),
	})
end

-- nevoa rente ao chao
function Aura:nevoa(taxa, tamanho, cor, luz, transp)
	self:emite("chao", "Nevoa", taxa, {
		Texture = FUMACA, Color = ColorSequence.new(cor, cor:Lerp(PRETO, 0.2)), LightEmission = luz, Lifetime = faixa(1.2, 2), Speed = faixa(0.6, 1.8), SpreadAngle = Vector2.new(80, 80), Drag = 1.5, Rotation = faixa(0, 360), RotSpeed = faixa(-30, 30),
		Size = ns({ 0, tamanho * 0.4 }, { 1, tamanho, tamanho * 0.2 }), Transparency = ns({ 0, 1 }, { 0.25, transp }, { 1, 1 }), ZOffset = -0.8,
	})
end

-- anel de luz com cauda, que gira. op = raio, altura, largura, giro, inclina, cor, cor2, balanco, onda (cresce e some)
function Aura:anel(op)
	op.cor2 = (op.cor2 or op.cor):Lerp(op.cor, 0.5) -- claro demais vira branco na tela
	op.raio, op.largura = op.raio * TAMANHO, op.largura * TAMANHO
	local a, b = novo("Attachment", { Name = "AnelA" }, self.chao), novo("Attachment", { Name = "AnelB" }, self.chao)
	local feixes = {}
	for i = 1, 2 do
		feixes[i] = novo("Beam", {
			Attachment0 = if i == 1 then a else b, Attachment1 = if i == 1 then b else a, FaceCamera = true, Segments = 18, LightEmission = 0.5, LightInfluence = 0, Brightness = 1.35,
			Color = if i == 1 then ColorSequence.new(op.cor, op.cor2 or op.cor) else ColorSequence.new(op.cor2 or op.cor, op.cor),
			Transparency = if op.onda then NumberSequence.new(1) elseif i == 1 then ns({ 0, 1 }, { 1, 0.45 }) else ns({ 0, 0.45 }, { 0.5, 0.05 }, { 0.85, 0.1 }, { 1, 1 }), Width0 = op.largura, Width1 = op.largura,
		}, self.chao)
		table.insert(self.feixes, feixes[i])
	end
	table.insert(self.aneis, { a = a, b = b, feixes = feixes, op = op, fase = rng:NextNumber(0, VOLTA) })
end

-- ponta brilhante com rastro (Trail), orbitando. op = raio, vel, fase, altura(t), cor, cor2, largura, vida
function Aura:cometa(op)
	local a, b = novo("Attachment", { Name = "CometaA" }, self.chao), novo("Attachment", { Name = "CometaB" }, self.chao)
	local r = novo("Trail", {
		Attachment0 = a, Attachment1 = b, Lifetime = op.vida or 0.4, MinLength = 0.05, FaceCamera = true, LightEmission = op.luz or 0.5, LightInfluence = 0, Brightness = 1.4,
		Color = ColorSequence.new(op.cor2:Lerp(op.cor, 0.4), op.cor), WidthScale = ns({ 0, 1 }, { 1, 0 }), Transparency = ns({ 0, 0.05 }, { 0.6, 0.45 }, { 1, 1 }),
	}, self.chao)
	table.insert(self.rastros, r)
	self:emite(a, "Ponta", 14, {
		Texture = BRILHO, LockedToPart = true, Color = ColorSequence.new(op.cor2, op.cor), LightEmission = 0.9, Brightness = 2, Lifetime = faixa(0.12, 0.2), Speed = faixa(0), Rotation = faixa(0, 360), Size = ns({ 0, op.largura * 2.6 }, { 1, op.largura }), Transparency = ns({ 0, 0.1 }, { 1, 1 }),
	})
	op.raio, op.largura = op.raio * TAMANHO, op.largura * TAMANHO -- so agora: a ponta ja cresce no emite
	table.insert(self.cometas, { a = a, b = b, op = op })
	return a
end

-- raio quebrado que aparece por um instante. Usa sempre os mesmos feixes.
function Aura:raios(quantos, cor, claro, pausa)
	for _ = 1, quantos do
		local pontos, feixes = {}, {}
		for i = 1, 5 do
			pontos[i] = novo("Attachment", { Name = "Raio" }, self.corpo)
			if i > 1 then
				feixes[i - 1] = novo("Beam", {
					Attachment0 = pontos[i - 1], Attachment1 = pontos[i], FaceCamera = true, Segments = 1, LightEmission = 1, LightInfluence = 0, Brightness = 4, Color = ColorSequence.new(claro, cor),
					Width0 = (0.3 - i * 0.04) * TAMANHO, Width1 = (0.26 - i * 0.04) * TAMANHO, Transparency = NumberSequence.new(0), Enabled = false,
				}, self.corpo)
			end
		end
		table.insert(self.relampagos, { pontos = pontos, feixes = feixes, pausa = pausa, espera = rng:NextNumber(0, pausa), aceso = 0 })
	end
end

-- cintilacao em volta do corpo todo: brilhos grandes que acendem e apagam no lugar
function Aura:cintilar(c1, c2)
	self:emite("corpo", "Cintilar", 5, {
		Texture = BRILHO, Color = cs({ 0, c2 }, { 0.5, c1:Lerp(c2, 0.3) }, { 1, c1 }), LightEmission = 0.9, Brightness = 2.2, Lifetime = faixa(0.45, 0.8), Speed = faixa(0.1, 0.5), SpreadAngle = Vector2.new(180, 180), Rotation = faixa(-20, 20), RotSpeed = faixa(-50, 50),
		Size = ns({ 0, 0 }, { 0.35, 1, 0.3 }, { 0.55, 0.65, 0.2 }, { 1, 0 }), Transparency = ns({ 0, 0.2 }, { 0.35, 0 }, { 1, 1 }),
	})
end

-- pecas solidas orbitando. op = quantas, raio, vel, altura(t, i), gira, tamanho(i), cor(i), material, forma, malha
function Aura:orbita(op)
	op.raio *= TAMANHO
	for i = 1, op.quantas do
		local p = fantasma("Orbita", op.tamanho(i) * TAMANHO, self.pasta)
		p.Color, p.Material, p.Transparency = op.cor(i), op.material or Enum.Material.Neon, 0
		if op.forma then
			p.Shape = op.forma
		end
		if op.malha then
			novo("SpecialMesh", { MeshType = op.malha }, p)
		end
		table.insert(self.orbitas, { p = p, op = op, i = i, fase = i / op.quantas * VOLTA })
	end
end

-- visuais -----------------------------------------------------------------
-- c1 = principal, c2 = clara, c3 = escura (cores do catalogo)
local M = {}
Visual.Modelos = M

function M.faisca(a, c1, c2, c3)
	a:nucleo(5, c1, 0.86)
	a:faiscas(14, 0.55, c1, c2)
	a:faiscas(8, 0.3, c3, c1, { Speed = faixa(5, 9), SpreadAngle = Vector2.new(60, 60), Acceleration = V(0, -12, 0), Lifetime = faixa(0.5, 0.9) })
	a:nevoa(3, 3, c1, 0.6, 0.88)
	for i = 0, 1 do
		a:cometa({ raio = 2.1, vel = 3.4, fase = i * math.pi, cor = c1, cor2 = c2, largura = 0.22, vida = 0.35, altura = function(t) return 2.6 + math.sin(t * 1.6 + i * math.pi) * 1.7 end })
	end
	a:anel({ raio = 2.1, altura = 0.15, largura = 0.18, giro = 2.4, cor = c1, cor2 = c2 })
	a:anel({ onda = 1.8, raio = 4, altura = 0.1, largura = 0.35, giro = 0, cor = c1, cor2 = c2 })
end

function M.chama(a, c1, c2, c3)
	a:chamas(6, 1, 26, c1, c2, c3)
	a:nucleo(6.5, c1, 0.82)
	a:faiscas(14, 0.42, c1, c2)
	a:riscos(9, c1, c2, 20)
	a:nevoa(3, 3.6, c3, 0.3, 0.8)
	a:anel({ raio = 2.5, altura = 0.12, largura = 0.24, giro = 3, cor = c1, cor2 = c2 })
	a:anel({ onda = 1.5, raio = 5, altura = 0.1, largura = 0.5, giro = 0, cor = c1, cor2 = c2 })
end

function M.gelo(a, c1, c2, c3)
	a:nucleo(6.5, c1, 0.82)
	a:nevoa(9, 4.6, c1:Lerp(BRANCO, 0.45), 0.35, 0.68)
	-- flocos caindo em volta
	a:emite("corpo", "Flocos", 16, {
		Texture = BRILHO, Color = ColorSequence.new(BRANCO, c1), LightEmission = 0.7, Brightness = 2, Lifetime = faixa(1.2, 2), Speed = faixa(0.6, 2), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, -2.2, 0), Drag = 0.8, Rotation = faixa(0, 360), RotSpeed = faixa(-120, 120),
		Size = ns({ 0, 0 }, { 0.2, 0.36, 0.12 }, { 1, 0.1 }), Transparency = ns({ 0, 1 }, { 0.2, 0.05 }, { 0.7, 0.3 }, { 1, 1 }),
	})
	a:faiscas(6, 0.5, c1, c2, { Speed = faixa(1, 2.5) })
	a:orbita({
		quantas = 5, raio = 2.9, vel = 1.1, gira = 0.9, material = Enum.Material.SmoothPlastic, malha = Enum.MeshType.Sphere,
		tamanho = function(i) return V(0.34, 1.25 + (i % 2) * 0.45, 0.34) end, cor = function(i) return if i % 2 == 0 then c1 else c2 end, altura = function(t, i) return 2.7 + math.sin(t * 1.5 + i * 1.9) * 0.9 end,
	})
	for i = 0, 1 do
		a:cometa({ raio = 2.5, vel = 2.2, fase = i * math.pi, cor = c3, cor2 = c2, largura = 0.3, vida = 0.6, altura = function(t) return 0.6 + (t * 0.45 + i * 0.5) % 1 * 4.6 end })
	end
	a:anel({ raio = 2.8, altura = 0.14, largura = 0.3, giro = -1.6, cor = c1, cor2 = c2 })
	a:anel({ onda = 2.4, raio = 5.5, altura = 0.1, largura = 0.6, giro = 0, cor = c2, cor2 = c1 })
end

function M.trovao(a, c1, c2, c3)
	a:nucleo(7, c3, 0.78)
	a:nevoa(6, 4.4, c3:Lerp(PRETO, 0.35), 0.15, 0.62)
	a:riscos(16, c1, c2, 30)
	a:faiscas(12, 0.4, c1, c2, { Speed = faixa(6, 13), SpreadAngle = Vector2.new(70, 70), Acceleration = V(0, -18, 0), Lifetime = faixa(0.35, 0.75), Drag = 2 })
	a:raios(3, c1, c2, 0.32)
	a:raios(1, c3, c2, 0.5)
	for i = 0, 2 do
		a:cometa({ raio = 2.4, vel = 6.5, fase = i * VOLTA / 3, cor = if i == 1 then c3 else c1, cor2 = c2, largura = 0.18, vida = 0.24, altura = function(t) return 2.8 + math.sin(t * 4.6 + i * 2.1) * 2 end })
	end
	a:anel({ raio = 2.6, altura = 0.14, largura = 0.24, giro = 7, cor = c1, cor2 = c2 })
	a:anel({ onda = 1.1, raio = 6, altura = 0.1, largura = 0.5, giro = 0, cor = c1, cor2 = c3 })
end

function M.sombra(a, c1, c2, c3)
	-- fumaca escura de verdade (sem luz somada) para o roxo aparecer por cima
	a:emite("chao", "Trevas", 22, {
		Texture = FUMACA, LockedToPart = true, Color = cs({ 0, c1:Lerp(c3, 0.6) }, { 0.4, c3 }, { 1, c3:Lerp(PRETO, 0.6) }), LightEmission = 0, Lifetime = faixa(0.9, 1.5), Speed = faixa(3.4, 5.4), SpreadAngle = Vector2.new(14, 14), Rotation = faixa(0, 360), RotSpeed = faixa(-70, 70),
		Size = ns({ 0, 1.4 }, { 0.4, 2.9, 0.4 }, { 1, 1 }), Transparency = ns({ 0, 1 }, { 0.2, 0.3 }, { 0.6, 0.5 }, { 1, 1 }), ZOffset = -1.8,
	})
	a:chamas(5, 0.85, 12, c1, c2, c3)
	a:nucleo(6.5, c1, 0.8)
	a:nevoa(7, 5, c3, 0, 0.45)
	a:faiscas(13, 0.42, c1, c2, { Speed = faixa(1.5, 4) })
	for i = 0, 2 do -- helice subindo, como tentaculos
		a:cometa({ raio = 2.2, vel = 3.2, fase = i * VOLTA / 3, cor = c3:Lerp(c1, 0.5), cor2 = c1, largura = 0.42, vida = 0.75, luz = 0.4, altura = function(t) return 0.3 + (t * 0.5 + i / 3) % 1 * 5.4 end })
	end
	a:anel({ raio = 2.7, altura = 0.14, largura = 0.4, giro = -2.6, cor = c1, cor2 = c2 })
	a:anel({ raio = 1.9, altura = 0.18, largura = 0.2, giro = 3.8, cor = c2, cor2 = c1 })
	a:anel({ onda = 1.8, raio = 5.5, altura = 0.1, largura = 0.6, giro = 0, cor = c1, cor2 = c3 })
end

function M.inferno(a, c1, c2, c3)
	a:chamas(8.5, 1.35, 34, c1, c2, c3)
	a:nucleo(8.5, c1, 0.78)
	a:emite("chao", "Fumo", 7, {
		Texture = FUMACA, Color = cs({ 0, c3 }, { 0.3, Color3.fromRGB(46, 28, 28) }, { 1, Color3.fromRGB(20, 16, 18) }), LightEmission = 0, Lifetime = faixa(1.4, 2.2), Speed = faixa(6, 9), SpreadAngle = Vector2.new(10, 10), Rotation = faixa(0, 360), RotSpeed = faixa(-50, 50), Drag = 0.8,
		Size = ns({ 0, 1.2 }, { 1, 4.4 }), Transparency = ns({ 0, 1 }, { 0.35, 0.62 }, { 1, 1 }), ZOffset = -2.6,
	})
	a:faiscas(24, 0.34, c1, c2, { Speed = faixa(6, 13), SpreadAngle = Vector2.new(28, 28), Acceleration = V(0, 2, 0), Lifetime = faixa(0.8, 1.7) })
	a:riscos(12, c1, c2, 26)
	for i = 0, 2 do
		local ponta = a:cometa({ raio = 3, vel = 3.6, fase = i * VOLTA / 3, cor = c3, cor2 = c1, largura = 0.6, vida = 0.45, altura = function(t) return 2.6 + math.sin(t * 2.1 + i * 2.1) * 1.3 end })
		a:emite(ponta, "BolaDeFogo", 22, {
			Texture = FOGO, Color = cs({ 0, c2 }, { 0.4, c1 }, { 1, c3 }), LightEmission = 0.7, Brightness = 2, Lifetime = faixa(0.25, 0.42), Speed = faixa(0.5, 1.6), SpreadAngle = Vector2.new(180, 180), Rotation = faixa(0, 360),
			Size = ns({ 0, 0.95 }, { 1, 0.1 }), Transparency = ns({ 0, 0.15 }, { 0.6, 0.4 }, { 1, 1 }),
		})
	end
	a:anel({ raio = 3, altura = 0.14, largura = 0.45, giro = 2.2, cor = c1, cor2 = c2 })
	a:anel({ onda = 1.2, raio = 7, altura = 0.1, largura = 0.9, giro = 0, cor = c1, cor2 = c2 })
end

function M.galaxia(a, c1, c2, c3)
	a:nucleo(8.5, c1, 0.76)
	a:nevoa(6, 5, c1:Lerp(PRETO, 0.35), 0.35, 0.62)
	-- poeira cosmica de duas cores girando em volta do corpo
	for _, cor in { c1, c3 } do
		a:emite("corpo", "Poeira", 7, {
			Texture = FUMACA, LockedToPart = true, Color = cs({ 0, cor }, { 1, cor:Lerp(PRETO, 0.4) }), LightEmission = 0.55, Lifetime = faixa(1.2, 2), Speed = faixa(0.4, 1.4), SpreadAngle = Vector2.new(180, 180), Rotation = faixa(0, 360), RotSpeed = faixa(30, 80),
			Size = ns({ 0, 1.2 }, { 0.5, 3, 0.5 }, { 1, 1.6 }), Transparency = ns({ 0, 1 }, { 0.4, 0.74 }, { 1, 1 }), ZOffset = -2,
		})
	end
	a:emite("corpo", "Estrelas", 20, {
		Texture = BRILHO, Color = cs({ 0, BRANCO }, { 0.5, c2 }, { 1, c3 }), LightEmission = 1, Brightness = 3, Lifetime = faixa(0.6, 1.4), Speed = faixa(0.2, 1.2), SpreadAngle = Vector2.new(180, 180), Rotation = faixa(0, 90), RotSpeed = faixa(-60, 60),
		Size = ns({ 0, 0 }, { 0.3, 0.5, 0.3 }, { 0.5, 0.18 }, { 0.7, 0.42 }, { 1, 0 }), Transparency = ns({ 0, 0 }, { 0.8, 0.1 }, { 1, 1 }),
	})
	a:faiscas(8, 0.36, c3, c2)
	a:anel({ raio = 3.3, altura = 2.9, largura = 0.34, giro = 2, inclina = A(0.42, 0, 0.2), cor = c2, cor2 = BRANCO })
	a:anel({ raio = 2.8, altura = 2.9, largura = 0.24, giro = -2.8, inclina = A(-0.5, 0, 0.34), cor = c3, cor2 = c1 })
	a:anel({ raio = 2.7, altura = 0.14, largura = 0.36, giro = 1.4, cor = c1, cor2 = c2 })
	a:anel({ onda = 1.7, raio = 6.5, altura = 0.1, largura = 0.7, giro = 0, cor = c3, cor2 = c2 })
	local planetas = { c2, c3, Color3.fromRGB(255, 200, 90) }
	a:orbita({
		quantas = 3, raio = 3.6, vel = 1.3, gira = 1, material = Enum.Material.Neon, forma = Enum.PartType.Ball,
		tamanho = function(i) return Vector3.one * (0.42 + i * 0.12) end, cor = function(i) return planetas[(i - 1) % 3 + 1]:Lerp(PRETO, 0.12) end, altura = function(t, i) return 3 + math.sin(t * 1.3 + i * VOLTA / 3) * 1.5 end,
	})
	for i = 0, 1 do
		a:cometa({ raio = 3.1, vel = 2.8, fase = i * math.pi + 0.8, cor = if i == 0 then c3 else c1, cor2 = c2, largura = 0.26, vida = 0.7, altura = function(t) return 3 + math.sin(t * 2.8 + i * math.pi) * 1.8 end })
	end
end

function M.divina(a, c1, c2, c3)
	a:nucleo(9, c1, 0.74)
	a:chamas(8, 1.15, 18, c1, c2, c1:Lerp(Color3.fromRGB(255, 120, 40), 0.5))
	a:riscos(16, c1, c2, 24)
	a:faiscas(18, 0.55, c1, c2)
	a:nevoa(5, 4.6, c2, 0.6, 0.82)
	-- plumas de luz caindo devagar, balancando
	a:emite(a.alto, "Plumas", 6, {
		Texture = BRILHO, Color = cs({ 0, BRANCO }, { 0.6, c2 }, { 1, c1 }), LightEmission = 0.7, Brightness = 2, Lifetime = faixa(1.8, 2.8), Speed = faixa(1.5, 3.4), SpreadAngle = Vector2.new(90, 90), Acceleration = V(0, -2.4, 0), Drag = 1.2, Rotation = faixa(0, 360), RotSpeed = faixa(-90, 90),
		Squash = ns({ 0, -1.4 }, { 0.3, 1.2 }, { 0.6, -1.4 }, { 1, 1.2 }), Size = ns({ 0, 0 }, { 0.15, 0.62, 0.16 }, { 0.8, 0.5 }, { 1, 0 }), Transparency = ns({ 0, 0.3 }, { 0.2, 0 }, { 0.8, 0.2 }, { 1, 1 }),
	})
	-- aureola em cima da cabeca
	a:anel({ raio = 1.25, altura = 6.7, largura = 0.34, giro = 1.6, balanco = 0.12, cor = c2, cor2 = c1 })
	a:anel({ raio = 1.25, altura = 6.7, largura = 0.2, giro = -2.4, balanco = 0.12, cor = c1, cor2 = c2 })
	a:anel({ raio = 3.1, altura = 0.14, largura = 0.4, giro = 1.8, cor = c1, cor2 = c2 })
	a:anel({ raio = 2.3, altura = 0.18, largura = 0.24, giro = -3, cor = c3, cor2 = c2 })
	a:anel({ onda = 1.6, raio = 7, altura = 0.1, largura = 0.8, giro = 0, cor = c1, cor2 = c2 })
	for i = 0, 3 do
		a:cometa({ raio = 2.7, vel = if i % 2 == 0 then 2.4 else -2.4, fase = i * math.pi / 2, cor = if i % 2 == 0 then c1 else c3, cor2 = c2, largura = 0.3, vida = 0.65, altura = function(t) return 0.4 + (t * 0.4 + i / 4) % 1 * 6 end })
	end
end

-- asas de luz presas nas costas: viram junto com o personagem e batem devagar
function Aura:asas(penas, cor, cor2)
	self.costas = fantasma("Costas", V(0.2, 0.2, 0.2), self.pasta)
	self.penas = {}
	for lado = -1, 1, 2 do
		for i = 1, penas do
			local a, b = novo("Attachment", { Name = "Raiz" }, self.costas), novo("Attachment", { Name = "Ponta" }, self.costas)
			local mistura = cor:Lerp(cor2, (i - 1) / math.max(penas - 1, 1))
			local f = novo("Beam", {
				Attachment0 = a, Attachment1 = b, FaceCamera = true, Segments = 12, LightEmission = 0.55, LightInfluence = 0, Brightness = 1.6, Color = ColorSequence.new(mistura:Lerp(BRANCO, 0.35), mistura),
				Width0 = 0.35, Width1 = 0.08, Transparency = ns({ 0, 0.25 }, { 0.3, 0.05 }, { 0.75, 0.25 }, { 1, 1 }),
			}, self.costas)
			table.insert(self.feixes, f)
			table.insert(self.penas, { a = a, b = b, f = f, lado = lado, k = (i - 1) / math.max(penas - 1, 1) })
		end
	end
end

function M.suprema(a, c1, c2, c3)
	a.arcoIris = 0 -- aneis, rastros e asas passeiam pelas cores
	a:nucleo(10, c1, 0.74)
	a:nucleo(6.5, c2, 0.8)
	a:chamas(9, 1.35, 26, c1, c2, c3)
	a:nevoa(7, 5.4, c3:Lerp(c1, 0.3), 0.4, 0.62)
	a:riscos(18, c1, c2, 28)
	a:faiscas(22, 0.55, c1, c2)
	a:faiscas(10, 0.4, c3, Color3.fromRGB(110, 240, 255), { Speed = faixa(5, 11), SpreadAngle = Vector2.new(50, 50) })
	a:asas(6, c2, c1)
	a:raios(2, c1, c2, 0.45)
	-- coroa: aureola e pontas de cristal em cima da cabeca
	a:anel({ raio = 1.15, altura = 6.6, largura = 0.26, giro = 2, balanco = 0.12, cor = c2, cor2 = BRANCO })
	a:orbita({
		quantas = 6, raio = 0.95, vel = 1.2, gira = 0, material = Enum.Material.Neon, malha = Enum.MeshType.Sphere,
		tamanho = function(i) return V(0.18, if i % 2 == 0 then 0.95 else 0.6, 0.18) end, cor = function(i) return if i % 2 == 0 then c1 else c2 end, altura = function(t) return 7.1 + math.sin(t * 2) * 0.12 end,
	})
	-- laminas de energia em volta do corpo
	a:orbita({
		quantas = 6, raio = 3.5, vel = -1.5, gira = 0, material = Enum.Material.Neon, malha = Enum.MeshType.Sphere,
		tamanho = function() return V(0.2, 1.7, 0.36) end, cor = function(i) return if i % 3 == 0 then c2 elseif i % 3 == 1 then c1 else c3 end, altura = function(t, i) return 2.9 + math.sin(t * 1.8 + i * 1.05) * 1.1 end,
	})
	a:anel({ raio = 3.3, altura = 2.9, largura = 0.3, giro = 2.4, inclina = A(0.45, 0, 0.25), cor = c1, cor2 = c2 })
	a:anel({ raio = 3.3, altura = 2.9, largura = 0.3, giro = -2.4, inclina = A(-0.45, 0, -0.25), cor = c3, cor2 = c1 })
	a:anel({ raio = 3.2, altura = 0.14, largura = 0.45, giro = 2, cor = c1, cor2 = c2 })
	a:anel({ raio = 2.2, altura = 0.18, largura = 0.26, giro = -3.4, cor = c3, cor2 = c2 })
	a:anel({ onda = 1.3, raio = 8, altura = 0.1, largura = 1, giro = 0, cor = c1, cor2 = c2 })
	a:anel({ onda = 2.1, raio = 6, altura = 0.12, largura = 0.6, giro = 0, cor = c3, cor2 = c1 })
	for i = 0, 3 do
		a:cometa({ raio = 2.9, vel = if i % 2 == 0 then 3 else -3, fase = i * math.pi / 2, cor = if i % 2 == 0 then c1 else c3, cor2 = c2, largura = 0.36, vida = 0.7, altura = function(t) return 0.4 + (t * 0.45 + i / 4) % 1 * 6 end })
	end
end

-- uso ----------------------------------------------------------------------
function Visual.criar(char, aura, pai)
	local raiz, hum = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	local desenhar = M[aura.visual]
	if not raiz or not hum or not desenhar then
		return nil
	end
	local self = setmetatable({
		char = char, raiz = raiz, aura = aura, t = rng:NextNumber(0, 10), vida = 0, taxaAtual = -1,
		emissores = {}, feixes = {}, rastros = {}, aneis = {}, cometas = {}, relampagos = {}, orbitas = {},
	}, Aura)
	-- distancia do centro do personagem ate o chao, em R6 e R15
	self.pe = -(raiz.Size.Y / 2 + (if hum.RigType == Enum.HumanoidRigType.R6 then 2 else hum.HipHeight))
	self.pasta = novo("Folder", { Name = "Aura_" .. char.Name }, pai)
	self.chao, self.corpo = fantasma("Chao", V(2.8, 0.2, 2.8), self.pasta), fantasma("Corpo", V(4.4, 5.4, 4.4), self.pasta)
	self.peito = novo("Attachment", { Name = "Peito" }, self.corpo)
	self.alto = novo("Attachment", { Name = "Alto", Position = V(0, 3.4, 0) }, self.corpo)
	local c1, c2, c3 = aura.cores[1], aura.cores[2], aura.cores[3]
	self.contorno = novo("Highlight", { Name = "Contorno", Adornee = char, FillColor = c1, OutlineColor = c2, FillTransparency = 1, OutlineTransparency = 1, DepthMode = Enum.HighlightDepthMode.Occluded }, self.pasta)
	self.luz = novo("PointLight", { Color = c1, Range = 14 * TAMANHO, Brightness = 0, Shadows = false }, self.corpo)
	self:posicionar()
	desenhar(self, c1, c2, c3)
	self:cintilar(c1, c2)
	return self
end

function Aura:posicionar()
	local p = self.raiz.Position
	self.chao.CFrame = CF(p.X, p.Y + self.pe + 0.15, p.Z)
	self.corpo.CFrame = CF(p)
end

-- cor da carga perfeita por cima da cor da aura (nil = volta ao normal)
function Aura:tingir(cor)
	if cor == self.tinta then
		return
	end
	self.tinta = cor
	for _, e in self.emissores do
		e.e.Color = if cor and e.e.LightEmission > 0.2 then ColorSequence.new(cor:Lerp(BRANCO, 0.6), cor) else e.cor
	end
	local c = self.aura.cores
	self.contorno.FillColor, self.contorno.OutlineColor, self.luz.Color = cor or c[1], if cor then cor:Lerp(BRANCO, 0.4) else c[2], cor or c[1]
end

-- forca = 1 parado, cresce ate 2.3 carregando o chute. detalhe = 1 perto, menor longe da camera.
function Aura:atualizar(dt, forca, corCarga, detalhe)
	if self.acabou or not self.raiz.Parent then
		return
	end
	self.t += dt
	self.vida = math.min(self.vida + dt / 0.6, 1)
	local t, vida = self.t, self.vida
	self:posicionar()
	self:tingir(corCarga)

	local taxa = math.floor(vida * forca * detalhe * 10 + 0.5) / 10
	if taxa ~= self.taxaAtual then
		self.taxaAtual = taxa
		for _, e in self.emissores do
			e.e.Rate = e.taxa * taxa
		end
	end
	local pulso = math.sin(t * 4) * 0.5 + 0.5
	self.luz.Brightness = (1 + pulso * 0.5 + (forca - 1) * 1.6) * vida
	self.contorno.FillTransparency = 1 - (0.08 + pulso * 0.05 + (forca - 1) * 0.1) * vida
	self.contorno.OutlineTransparency = 1 - (0.62 + pulso * 0.12) * vida

	if self.arcoIris and not self.tinta and t - self.arcoIris > 0.1 then
		self.arcoIris = t
		local matiz = t * 0.09
		for i, f in self.feixes do
			f.Color = ColorSequence.new(Color3.fromHSV((matiz + i * 0.03) % 1, 0.55, 1), Color3.fromHSV((matiz + i * 0.03 + 0.14) % 1, 0.75, 1))
		end
		for i, r in self.rastros do
			r.Color = ColorSequence.new(Color3.fromHSV((matiz + i * 0.25) % 1, 0.5, 1), Color3.fromHSV((matiz + i * 0.25 + 0.15) % 1, 0.85, 1))
		end
		self.contorno.OutlineColor = Color3.fromHSV(matiz % 1, 0.45, 1)
	end
	if self.costas then
		self.costas.CFrame = self.raiz.CFrame * CF(0, 0.7, 0.65)
		local bate = math.sin(t * 2.6) * 0.16
		for _, p in self.penas do
			local ang = math.rad(68 - p.k * 88) + bate * (1 - p.k * 0.4) -- da pena mais alta para a mais baixa
			local longe = (4.4 - p.k * 2) * TAMANHO * (0.2 + vida * 0.8)
			p.a.CFrame = CF(p.lado * 0.25, -p.k * 0.5, 0) * A(0, 0, if p.lado > 0 then 0.9 else math.pi - 0.9)
			p.b.CFrame = CF(p.lado * (0.3 + math.cos(ang) * longe), math.sin(ang) * longe, 0.7 + p.k * 0.3) * A(0, 0, if p.lado > 0 then ang - 0.9 else math.pi - ang + 0.9)
			p.f.CurveSize0, p.f.CurveSize1 = longe * 0.35, longe * 0.35
			p.f.Width0, p.f.Width1 = 0.75 * TAMANHO * (1 - p.k * 0.35) * vida, 0.12 * vida
		end
	end

	for _, n in self.aneis do
		local op = n.op
		local raio, altura = op.raio, op.altura
		if op.balanco then
			altura += math.sin(t * 2) * op.balanco
		end
		if op.onda then -- onda de energia que sai dos pes
			local k = if Visual.calmo then 1 else (t / op.onda * (0.7 + forca * 0.3) + n.fase) % 1
			raio *= 1 - (1 - k) ^ 2.4
			raio += 0.4
			for _, f in n.feixes do
				f.Transparency = NumberSequence.new(math.clamp(1 - (1 - k) * 0.7 * vida, 0, 1))
				f.Width0, f.Width1 = op.largura * (1 - k * 0.7), op.largura * (1 - k * 0.7)
			end
		else
			raio *= 0.4 + vida * 0.6
		end
		local centro = CF(0, altura, 0) * (op.inclina or CFrame.identity) * A(0, n.fase + t * op.giro, 0)
		n.a.CFrame, n.b.CFrame = centro * CF(-raio, 0, 0) * A(0, -math.pi / 2, 0), centro * CF(raio, 0, 0) * A(0, math.pi / 2, 0)
		local curva = raio * 4 / 3
		for _, f in n.feixes do
			f.CurveSize0, f.CurveSize1 = curva, curva
		end
	end
	for _, c in self.cometas do
		local op = c.op
		local ang, y = op.fase + t * op.vel, op.altura(t) * ALTURA
		-- quem sobe em helice volta para o chao: sem desligar, o rastro riscaria o ar
		local pos = V(math.cos(ang) * op.raio, y, math.sin(ang) * op.raio)
		local pulou = c.y and math.abs(y - c.y) > 2
		c.y = y
		if pulou then
			c.sumir = 0.06
		end
		c.a.Position, c.b.Position = pos + V(0, op.largura / 2, 0), pos - V(0, op.largura / 2, 0)
	end
	for i, r in self.rastros do
		local c = self.cometas[i]
		if c.sumir then
			c.sumir -= dt
			r.Enabled = false
			r:Clear()
			if c.sumir <= 0 then
				c.sumir = nil
			end
		elseif not r.Enabled then
			r.Enabled = true
		end
	end
	for _, r in self.relampagos do
		r.aceso -= dt
		r.espera -= dt * forca
		if r.espera <= 0 and not Visual.calmo then
			r.espera, r.aceso = rng:NextNumber(0.4, 1.6) * r.pausa, rng:NextNumber(0.05, 0.11)
			local ang = rng:NextNumber(0, VOLTA)
			local ponto = V(math.cos(ang) * 1.7, rng:NextNumber(-2.6, 1), math.sin(ang) * 1.7)
			for i, p in r.pontos do
				p.Position = ponto
				ang += rng:NextNumber(-0.7, 0.7)
				local longe = rng:NextNumber(1.2, 2.5) * TAMANHO
				ponto = V(math.cos(ang) * longe, ponto.Y + rng:NextNumber(0.3, 1.2), math.sin(ang) * longe)
			end
		end
		for _, f in r.feixes do
			f.Enabled = r.aceso > 0
		end
	end
	for _, o in self.orbitas do
		local op = o.op
		local ang = o.fase + t * op.vel
		local raio = op.raio * (0.3 + vida * 0.7)
		o.p.CFrame = self.chao.CFrame * CF(math.cos(ang) * raio, op.altura(t, o.i), math.sin(ang) * raio) * A(0, -ang + t * op.gira, 0.25)
		o.p.Transparency = 1 - vida
	end
end

-- some aos poucos; agora = true apaga na hora. Pode chamar mais de uma vez.
function Aura:remover(agora)
	if self.acabou then
		return
	end
	self.acabou = true
	if agora then
		self.pasta:Destroy()
		return
	end
	for _, e in self.emissores do
		e.e.Enabled = false
	end
	for _, r in self.rastros do
		r.Enabled = false
	end
	for _, r in self.relampagos do
		for _, f in r.feixes do
			f.Enabled = false
		end
	end
	local info = TweenInfo.new(0.35)
	for _, f in self.feixes do
		TweenService:Create(f, info, { Width0 = 0, Width1 = 0 }):Play()
	end
	for _, o in self.orbitas do
		TweenService:Create(o.p, info, { Transparency = 1 }):Play()
	end
	TweenService:Create(self.contorno, info, { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	TweenService:Create(self.luz, info, { Brightness = 0 }):Play()
	task.delay(2, self.pasta.Destroy, self.pasta)
end

return Visual
