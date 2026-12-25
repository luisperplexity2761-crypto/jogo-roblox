-- Efeitos visuais do cliente: chute, rastro, gol, torcida e aura estilo anime.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Config = require(script.Parent.Config)

local Efeitos = {}
local T = "rbxasset://textures/particles/"
local FOGO, BRILHO, FUMACA = T .. "fire_main.dds", T .. "sparkles_main.dds", T .. "smoke_main.dds"
local BRANCO = Color3.new(1, 1, 1)
local rng = Random.new()
local pasta

function Efeitos.iniciar(p)
	pasta = p
end

local function ns(...)
	local k = {}
	for _, v in { ... } do
		table.insert(k, NumberSequenceKeypoint.new(v[1], v[2], v[3] or 0))
	end
	return NumberSequence.new(k)
end

local function fantasma(pos, tamanho)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = tamanho or Vector3.one
	p.CFrame = if typeof(pos) == "CFrame" then pos else CFrame.new(pos)
	p.Parent = pasta
	return p
end

local function emissor(pai, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightInfluence = 0
	for k, v in props do
		e[k] = v
	end
	e.Parent = pai
	return e
end

-- Anel de luz fino que cresce (dois Beams em semicirculo).
function Efeitos.onda(pos, normal, cor, diametro, duracao, largura)
	duracao = duracao or 0.45
	largura = largura or math.clamp(diametro * 0.09, 0.4, 2.6)
	local p = fantasma(CFrame.lookAlong(pos, normal))
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Axis, b.Axis = Vector3.yAxis, -Vector3.yAxis
	a.Parent, b.Parent = p, p
	local feixes = {}
	for i = 1, 2 do
		local f = Instance.new("Beam")
		f.Attachment0, f.Attachment1 = if i == 1 then a else b, if i == 1 then b else a
		f.FaceCamera, f.Segments = true, 24
		f.Color = ColorSequence.new(cor)
		f.LightEmission, f.LightInfluence, f.Brightness = 0.6, 0, 4
		f.Parent = p
		feixes[i] = f
	end
	local t = 0
	local con
	con = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local k = math.min(t / duracao, 1)
		local r = diametro / 2 * (1 - (1 - k) ^ 3) + 0.1
		a.Position, b.Position = Vector3.new(-r, 0, 0), Vector3.new(r, 0, 0)
		for _, f in feixes do
			f.CurveSize0, f.CurveSize1 = r * 4 / 3, r * 4 / 3
			f.Width0, f.Width1 = largura * (1 - k), largura * (1 - k)
			f.Transparency = NumberSequence.new(k * k)
		end
		if k >= 1 then
			con:Disconnect()
			p:Destroy()
		end
	end)
end

-- Faiscas esticadas que explodem, freiam e caem.
function Efeitos.particulas(pos, cor, quantidade, tamanho, velocidade)
	local p = fantasma(pos)
	emissor(p, {
		Texture = BRILHO, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, BRANCO), ColorSequenceKeypoint.new(0.25, cor), ColorSequenceKeypoint.new(1, cor:Lerp(Color3.new(), 0.45)) }),
		LightEmission = 0.5, Brightness = 5, Lifetime = NumberRange.new(0.3, 0.8), Speed = NumberRange.new(velocidade * 0.8, velocidade * 2),
		Drag = 6, Acceleration = Vector3.new(0, -18, 0), SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rotation = NumberRange.new(90), Squash = ns({ 0, 1.6 }, { 0.6, 0.4 }, { 1, 0 }), Size = ns({ 0, tamanho }, { 0.5, tamanho * 0.7 }, { 1, 0 }),
	}):Emit(math.ceil(quantidade * 0.6))
	emissor(p, {
		Texture = BRILHO, Color = ColorSequence.new(cor), LightEmission = 0.8, Brightness = 3, Lifetime = NumberRange.new(0.5, 1.3),
		Speed = NumberRange.new(velocidade * 0.2, velocidade), Drag = 4, SpreadAngle = Vector2.new(180, 180), RotSpeed = NumberRange.new(-180, 180),
		Size = ns({ 0, 0 }, { 0.15, tamanho * 0.8 }, { 1, 0 }),
	}):Emit(math.ceil(quantidade * 0.4))
	task.delay(1.8, p.Destroy, p)
end

local function luzRapida(pos, cor, forca, alcance, tempo)
	local p = fantasma(pos)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = cor, forca, alcance, false
	l.Parent = p
	TweenService:Create(l, TweenInfo.new(tempo), { Brightness = 0 }):Play()
	task.delay(tempo + 0.1, p.Destroy, p)
end

local function estrela(pos, cor, tamanho, vida)
	local p = fantasma(pos)
	for _, c in { { cor, tamanho, 3, 0 }, { BRANCO, tamanho * 0.55, 10, 1 } } do
		emissor(p, {
			Texture = BRILHO, Color = ColorSequence.new(c[1]), LightEmission = 0.8, Brightness = c[3], ZOffset = 2 + c[4],
			Lifetime = NumberRange.new(vida), Speed = NumberRange.new(0.001), Rotation = NumberRange.new(0, 90), RotSpeed = NumberRange.new(120),
			Size = ns({ 0, c[2] * 0.4 }, { 0.3, c[2] }, { 1, 0 }),
		}):Emit(2)
	end
	task.delay(vida + 0.2, p.Destroy, p)
end
Efeitos.estrela = estrela

function Efeitos.quadroImpacto(cor, forca)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "ImpactoChute"
	cc.TintColor = BRANCO:Lerp(cor, 0.25 * forca)
	cc.Contrast, cc.Saturation = 0.45 * forca, 0.35 * forca
	cc.Parent = Lighting
	TweenService:Create(cc, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TintColor = BRANCO, Contrast = 0, Saturation = 0 }):Play()
	task.delay(0.4, cc.Destroy, cc)
end

-- O chute: clarao, aneis de vento, poeira rente ao chao, faiscas e grama voando.
function Efeitos.impacto(pos, cor, forca, perfeito)
	local g = if perfeito then 1.6 else 0.7 + forca * 0.4
	estrela(pos, cor, 13 * g, 0.16)
	luzRapida(pos, cor, 6 * g, 30, 0.45)
	Efeitos.quadroImpacto(cor, if perfeito then 1 else 0.4)
	local chao = Vector3.new(pos.X, 0.6, pos.Z)
	Efeitos.onda(chao, Vector3.yAxis, cor, 26 * g, 0.5)
	Efeitos.particulas(pos, cor, 34 * g, 1.1, 38 * g)
	for i = 0, if perfeito then 3 else 1 do
		task.delay(0.03 + i * 0.07, function()
			Efeitos.onda(pos - Vector3.new(0, 0, i * 7), Vector3.zAxis, if i % 2 == 0 then cor else BRANCO, (15 + i * 5) * g, 0.4)
		end)
	end
	local p = fantasma(chao)
	emissor(p, {
		Texture = FUMACA, Color = ColorSequence.new(Color3.fromRGB(232, 240, 215), Color3.fromRGB(150, 165, 130)), LightInfluence = 0.6,
		Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(18, 34), Drag = 5, EmissionDirection = Enum.NormalId.Top,
		Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, SpreadAngle = Vector2.new(82, 82),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Size = ns({ 0, 1.2 }, { 0.3, 3.4 }, { 1, 5 }),
		Transparency = ns({ 0, 0.35 }, { 0.5, 0.65 }, { 1, 1 }),
	}):Emit(math.floor(18 * g))
	task.delay(1.3, p.Destroy, p)
	for i = 1, math.floor(9 * g) do
		local t = Instance.new("Part")
		t.Size = Vector3.new(rng:NextNumber(0.2, 0.6), 0.15, rng:NextNumber(0.2, 0.6))
		t.Color = if i % 3 == 0 then Color3.fromRGB(105, 75, 48) else Color3.fromRGB(70, 160, 66)
		t.Material = Enum.Material.Grass
		t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = false, false, false, false
		t.Position = chao + Vector3.new(rng:NextNumber(-1.5, 1.5), 0.3, rng:NextNumber(-1, 1))
		t.Parent = pasta
		t.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-16, 16), rng:NextNumber(18, 42), rng:NextNumber(-22, 10))
		t.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-20, 20), rng:NextNumber(-20, 20), 0)
		task.delay(1.2, t.Destroy, t)
	end
end

-- Cometa atras da bola. Devolve uma funcao para apagar.
function Efeitos.rastro(bola, cor, perfeito, dourada)
	local casca = bola.PrimaryPart
	local pecas = {}
	local function fita(meia, vida, corFita, brilho, transp)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = casca, casca
		a0.Position, a1.Position = Vector3.new(meia, 0, 0), Vector3.new(-meia, 0, 0)
		local r = Instance.new("Trail")
		r.Attachment0, r.Attachment1 = a0, a1
		r.Color = ColorSequence.new(corFita, cor)
		r.LightEmission, r.LightInfluence, r.Brightness, r.Lifetime = 0.6, 0, brilho, vida
		r.Transparency = ns({ 0, transp }, { 0.4, transp + 0.2 }, { 1, 1 })
		r.WidthScale = NumberSequence.new(1, 0)
		r.FaceCamera = true
		r.Parent = casca
		table.insert(pecas, r)
	end
	fita(1.7, 0.5, cor, 2.5, 0.35)
	fita(0.7, 0.32, BRANCO, 6, 0)
	table.insert(pecas, emissor(casca, {
		Texture = FOGO, Rate = if perfeito then 90 else 45, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, BRANCO:Lerp(cor, 0.4)), ColorSequenceKeypoint.new(0.35, cor), ColorSequenceKeypoint.new(1, cor:Lerp(Color3.new(), 0.6)) }),
		LightEmission = 0.6, Brightness = 3, Lifetime = NumberRange.new(0.2, 0.45), Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Size = ns({ 0, if perfeito then 4.2 else 2.6 }, { 1, 0.3 }), Transparency = ns({ 0, 0.3 }, { 1, 1 }), ZOffset = -1,
	}))
	table.insert(pecas, emissor(casca, {
		Texture = BRILHO, Rate = if dourada then 70 else 30, Color = ColorSequence.new(if dourada then Color3.fromRGB(255, 225, 120) else cor), LightEmission = 0.7, Brightness = 5,
		Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(2, 9), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -8, 0), RotSpeed = NumberRange.new(-200, 200),
		Size = ns({ 0, 0.9 }, { 1, 0 }),
	}))
	local luz = Instance.new("PointLight")
	luz.Color, luz.Range, luz.Brightness = cor, 20, if perfeito then 4 else 2
	luz.Parent = casca
	return function()
		for _, p in pecas do
			p.Enabled = false
		end
	end
end

function Efeitos.gol(pos, cor)
	estrela(pos, cor, 22, 0.25)
	luzRapida(pos, cor, 8, 45, 0.6)
	for i = 0, 2 do
		task.delay(i * 0.09, Efeitos.onda, pos, Vector3.zAxis, if i == 1 then BRANCO else cor, 24 + i * 12, 0.55)
	end
	Efeitos.particulas(pos, cor, 70, 1.6, 55)
	local cores = { Color3.fromRGB(255, 80, 95), Color3.fromRGB(70, 175, 255), Color3.fromRGB(255, 215, 70), Color3.fromRGB(120, 235, 140), Color3.fromRGB(200, 110, 255) }
	for _, s in { -1, 1 } do
		local p = fantasma(CFrame.new(Config.LocalChute.X + s * 21, 2, pos.Z + 4) * CFrame.Angles(0, 0, s * 0.35))
		for _, c in cores do
			emissor(p, {
				Texture = T .. "SquareParticle.png", Color = ColorSequence.new(c), LightInfluence = 0.3, Lifetime = NumberRange.new(1.8, 3), Speed = NumberRange.new(35, 70), Drag = 2,
				Acceleration = Vector3.new(0, -14, 0), SpreadAngle = Vector2.new(28, 28), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400),
				Size = NumberSequence.new(0.45), Squash = ns({ 0, -1 }, { 0.3, 1 }, { 0.6, -1 }, { 1, 1 }), Transparency = ns({ 0, 0 }, { 0.8, 0 }, { 1, 1 }),
			}):Emit(14)
		end
		task.delay(3.2, p.Destroy, p)
	end
end

-- A torcida mais perto pula.
local pulando = false
local bases = setmetatable({}, { __mode = "k" })
function Efeitos.torcidaPula(torcida, centro, tempo)
	if pulando then
		return
	end
	pulando = true
	local lista = {}
	for _, m in torcida:GetChildren() do
		local tronco = m.PrimaryPart
		if tronco then
			table.insert(lista, { m = m, d = (tronco.Position - centro).Magnitude })
		end
	end
	table.sort(lista, function(a, b) return a.d < b.d end)
	local partes, fases = {}, {}
	for i = 1, math.min(#lista, 130) do
		local fase = rng:NextNumber(0, 6)
		for _, p in lista[i].m:GetChildren() do
			if p:IsA("BasePart") then
				bases[p] = bases[p] or p.CFrame
				table.insert(partes, p)
				table.insert(fases, fase)
			end
		end
	end
	local t, cfs = 0, table.create(#partes)
	local con
	con = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local fim = t >= tempo
		local k = math.min((tempo - t) * 2, 1)
		for i, p in partes do
			cfs[i] = if fim then bases[p] else bases[p] + Vector3.new(0, math.abs(math.sin(t * 8 + fases[i])) * 1.3 * k, 0)
		end
		workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		if fim then
			con:Disconnect()
			pulando = false
		end
	end)
end

-- AURA -------------------------------------------------------------
-- nivel 2 Faisca, 3 Chama Azul, 4 Aura Suprema
local Aura = {}
Aura.__index = Aura

function Efeitos.aura(char, nivel, corFixa)
	local raiz = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum or nivel < 2 then
		return nil
	end
	local self = setmetatable({}, Aura)
	self.char, self.raiz, self.nivel = char, raiz, nivel
	self.cor = corFixa or Config.Auras[nivel].cor
	self.pe = -(raiz.Size.Y / 2 + (if hum.RigType == Enum.HumanoidRigType.R6 then 2 else hum.HipHeight))
	self.emissores, self.raios, self.pedras = {}, {}, {}
	self.relogioOnda, self.relogioRaio, self.t = 0, 0, 0
	local base = fantasma(raiz.CFrame, Vector3.new(3.4, 0.2, 3.4))
	base.Name = "AuraBase"
	self.base = base
	local g = 0.75 + nivel * 0.18
	local function chama(nome, taxa, tamanho, vel, corDentro, corFora, brilho, transp, z)
		local e = emissor(base, {
			Name = nome, Texture = FOGO, Rate = taxa, LockedToPart = true, EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
			Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
			Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, corDentro), ColorSequenceKeypoint.new(0.4, corFora), ColorSequenceKeypoint.new(1, corFora:Lerp(Color3.new(), 0.35)) }),
			LightEmission = 0.75, Brightness = brilho, Lifetime = NumberRange.new(0.4, 0.75), Speed = NumberRange.new(vel * 0.75, vel), SpreadAngle = Vector2.new(4, 4),
			Rotation = NumberRange.new(-12, 12), Squash = ns({ 0, 0.3 }, { 1, 1.1 }), Size = ns({ 0, tamanho * 0.7 }, { 0.3, tamanho }, { 1, 0.15 }), Transparency = ns({ 0, 1 }, { 0.12, transp }, { 0.6, transp + 0.1 }, { 1, 1 }), ZOffset = z,
		})
		table.insert(self.emissores, { e = e, taxa = taxa })
	end
	self.chama = chama
	local cor = self.cor
	chama("Fora", 34 + nivel * 8, 4.2 * g, 11 * g, cor, cor, 2.5, 0.35, -1.6)
	chama("Dentro", 26 + nivel * 5, 2.6 * g, 9 * g, BRANCO, cor:Lerp(BRANCO, 0.45), 4, 0.35, -1.2)
	chama("Frente", 9, 2.2 * g, 10 * g, cor:Lerp(BRANCO, 0.3), cor, 2, 0.72, 1.2)
	local function solto(taxa, props)
		props.Rate = taxa
		table.insert(self.emissores, { e = emissor(base, props), taxa = taxa })
	end
	solto(6 + nivel * 5, {
		Name = "Riscos", Texture = BRILHO, LockedToPart = true, Color = ColorSequence.new(BRANCO, cor), LightEmission = 0.8, Brightness = 6, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rotation = NumberRange.new(90), Squash = NumberSequence.new(2), Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(14, 26), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(5, 5),
		Size = ns({ 0, 0.5 }, { 1, 0 }),
	})
	solto(5 + nivel * 4, {
		Name = "Brilhos", Texture = BRILHO, Color = ColorSequence.new(cor:Lerp(BRANCO, 0.4)), LightEmission = 0.9, Brightness = 5, Lifetime = NumberRange.new(0.7, 1.4), Speed = NumberRange.new(2, 6),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, 4, 0), RotSpeed = NumberRange.new(-120, 120), Size = ns({ 0, 0 }, { 0.2, 0.55 }, { 1, 0 }),
	})
	local h = Instance.new("Highlight") -- contorno brilhante do desenho
	h.Name = "AuraContorno"
	h.FillColor, h.OutlineColor = cor, cor:Lerp(BRANCO, 0.35)
	h.FillTransparency, h.OutlineTransparency = 0.82, 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = char
	h.Parent = base
	self.contorno = h
	local luz = Instance.new("PointLight")
	luz.Color, luz.Range, luz.Shadows = cor, 9 + nivel * 3, false
	luz.Parent = base
	self.luz = luz
	if nivel >= 3 then
		for i = 1, nivel * 2 do
			local p = fantasma(raiz.Position, Vector3.new(0.35, 0.3, 0.4) * rng:NextNumber(0.6, 1.2))
			p.Transparency, p.Color, p.Material = 0, Color3.fromRGB(95, 92, 88), Enum.Material.Slate
			self.pedras[i] = { p = p, a = i / (nivel * 2) * math.pi * 2, f = rng:NextNumber(), r = rng:NextNumber(2.4, 3.8) }
		end
	end
	self.forca = 1
	return self
end

-- Raio curto e quebrado em volta do corpo.
function Aura:raio()
	local a = rng:NextNumber(0, math.pi * 2)
	local centro = self.base.Position
	local ponto = centro + Vector3.new(math.cos(a) * 2, rng:NextNumber(0.5, 2), math.sin(a) * 2)
	for i = 1, 4 do
		local prox = ponto + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.4, 1.4), rng:NextNumber(-1, 1))
		local p = fantasma(CFrame.lookAt((ponto + prox) / 2, prox), Vector3.new(0.09, 0.09, (prox - ponto).Magnitude + 0.05))
		p.Transparency, p.Material, p.Color = 0, Enum.Material.Neon, self.cor:Lerp(BRANCO, 0.7)
		task.delay(rng:NextNumber(0.05, 0.12), p.Destroy, p)
		ponto = prox
	end
end

function Aura:atualizar(dt)
	if not self.raiz.Parent then
		return
	end
	self.t += dt
	local f = self.forca
	self.base.CFrame = CFrame.new(self.raiz.Position + Vector3.new(0, self.pe + 0.2, 0))
	local pulso = math.sin(self.t * 7) * 0.5 + 0.5
	self.luz.Brightness = (1 + self.nivel * 0.7 + pulso * 0.8) * f
	self.contorno.FillTransparency = 0.88 - pulso * 0.1 - (f - 1) * 0.1
	if self.taxaAtual ~= f then
		self.taxaAtual = f
		for _, e in self.emissores do
			e.e.Rate = e.taxa * f
		end
	end
	if self.nivel >= 3 or f > 1.2 then
		self.relogioOnda += dt * f
		if self.relogioOnda > 0.95 then
			self.relogioOnda = 0
			Efeitos.onda(self.base.Position, Vector3.yAxis, self.cor, 9 + self.nivel * 2, 0.6, 0.6)
		end
	end
	if self.nivel >= 4 or f > 1.6 then
		self.relogioRaio -= dt
		if self.relogioRaio <= 0 then
			self.relogioRaio = rng:NextNumber(0.08, 0.3)
			self:raio()
		end
	end
	for _, d in self.pedras do
		d.f = (d.f + dt * 0.45) % 1
		local a = d.a + self.t * 0.8
		d.p.CFrame = CFrame.new(self.base.Position + Vector3.new(math.cos(a) * d.r, d.f * 5, math.sin(a) * d.r)) * CFrame.Angles(self.t * 2, a, 0)
		d.p.Transparency = math.max(d.f * 3 - 2, 0)
	end
end

function Aura:mudarCor(cor)
	if cor == self.cor then
		return
	end
	self.cor = cor
	local claro = cor:Lerp(BRANCO, 0.4)
	for _, e in self.emissores do
		local n = e.e.Name
		e.e.Color = if n == "Dentro" or n == "Riscos" then ColorSequence.new(BRANCO, claro) else ColorSequence.new(claro, cor)
	end
	self.contorno.FillColor, self.contorno.OutlineColor, self.luz.Color = cor, claro, cor
end

function Aura:destruir()
	self.base:Destroy()
	for _, d in self.pedras do
		d.p:Destroy()
	end
end

return Efeitos
