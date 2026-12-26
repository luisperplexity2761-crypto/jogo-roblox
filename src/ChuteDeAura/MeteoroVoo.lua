-- Meteoro: fogo, fumaca, brasas e a onda de choque em volta da bola na queda, e o chao em brasa depois da batida.
-- Usado so pelo VooEspacial. Tudo fica na pasta do voo e some junto com ela.
local Z = require(script.Parent.ZonasVoo)
local Efeitos = require(script.Parent.Efeitos)
local Meteoro = {}
Meteoro.__index = Meteoro

local V = Vector3.new
local rgb = Color3.fromRGB
local BRANCO, BRASA, FUMACA = Color3.new(1, 1, 1), rgb(200, 30, 10), rgb(60, 48, 46)

local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end

function Meteoro.novo(voo)
	local calmo = voo.ui.calmo
	local self = setmetatable({ calmo = calmo, feixes = {} }, Meteoro)
	-- o +Y da peca aponta para tras do meteoro, de onde ele veio
	local p = novo("Part", { Name = "Meteoro", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, Position = Z.Centro }, voo.pastaVoo)
	self.p = p
	local a, b = novo("Attachment", { Position = V(0, -1.6, 0) }, p), novo("Attachment", { Position = V(0, 38, 0) }, p)
	-- cauda: do vermelho largo ao miolo quase branco
	for i, c in { { 9, BRASA, 0.72 }, { 6.6, Z.Fogo, 0.55 }, { 4.6, Z.Fogo:Lerp(Z.Faisca, 0.45), 0.4 }, { 2.8, Z.Faisca, 0.25 }, { 1.3, Z.Faisca:Lerp(BRANCO, 0.75), 0.1 } } do
		local f = novo("Beam", {
			Attachment0 = a, Attachment1 = b, FaceCamera = true, Segments = 1, Enabled = false, Color = ColorSequence.new(c[2], c[2]:Lerp(BRASA, 0.5)),
			LightEmission = 0.6, LightInfluence = 0, Brightness = 1.4, Transparency = NumberSequence.new(c[3], 1), ZOffset = -2 + i * 0.05,
		}, p)
		table.insert(self.feixes, { f = f, l0 = math.min(c[1], 5.4), l1 = c[1] * 0.35 })
	end
	-- arco de ar quente na frente da bola
	local baixo = -Vector3.yAxis
	local e = novo("Attachment", { Position = V(-3.1, 2.6, 0) }, p)
	local d = novo("Attachment", { Position = V(3.1, 2.6, 0) }, p)
	e.Axis, d.Axis = baixo, baixo
	self.arcos = {}
	for i, c in { { 1.5, Z.Fogo, 0.45 }, { 0.6, Z.Faisca:Lerp(BRANCO, 0.5), 0.1 } } do
		local f = novo("Beam", {
			Attachment0 = e, Attachment1 = d, CurveSize0 = 7.6, CurveSize1 = -7.6, FaceCamera = true, Segments = 24, Enabled = false, Color = ColorSequence.new(c[2]), LightEmission = 0.8,
			LightInfluence = 0, Brightness = 2, ZOffset = 1, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, c[3]), NumberSequenceKeypoint.new(1, 1) }),
		}, p)
		self.arcos[i] = { f = f, l = c[1] }
	end
	local parte = if calmo then 0.4 else 1
	self.gases = {
		novo("ParticleEmitter", { -- fumaca escura
			Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(rgb(120, 60, 40), FUMACA), LightEmission = 0, LightInfluence = 0, Rate = 34 * parte, Enabled = false,
			Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(34, 52), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(9, 9), LockedToPart = true,
			Size = NumberSequence.new(3, 7.5), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.55), NumberSequenceKeypoint.new(1, 1) }), RotSpeed = NumberRange.new(-120, 120), Rotation = NumberRange.new(0, 360), ZOffset = -3,
		}, p),
		novo("ParticleEmitter", { -- chamas
			Texture = "rbxasset://textures/particles/fire_main.dds", Color = ColorSequence.new(Z.Faisca, Z.Fogo), LightEmission = 0.8, LightInfluence = 0, Rate = 90 * parte, Enabled = false,
			Lifetime = NumberRange.new(0.18, 0.4), Speed = NumberRange.new(26, 48), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(11, 11), LockedToPart = true,
			Size = NumberSequence.new(5, 0.4), Transparency = NumberSequence.new(0.15, 1), RotSpeed = NumberRange.new(-120, 120), Rotation = NumberRange.new(0, 360),
		}, p),
		novo("ParticleEmitter", { -- brasas que escapam
			Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Z.Faisca, BRASA), LightEmission = 1, LightInfluence = 0, Brightness = 3, Rate = 70 * parte, Enabled = false,
			Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(30, 70), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(34, 34), LockedToPart = true, Size = NumberSequence.new(0.8, 0),
		}, p),
	}
	self.luz = novo("PointLight", { Color = Z.Fogo, Range = 26, Brightness = 0 }, p)
	return self
end

function Meteoro:ligar(sim)
	if self.ligado == sim then
		return
	end
	self.ligado = sim
	for _, lista in { self.feixes, self.arcos } do
		for _, q in lista do
			q.f.Enabled = sim
		end
	end
	for _, g in self.gases do
		g.Enabled = sim
	end
end

-- tras = direcao de onde o meteoro vem; forca de 0 a 1
function Meteoro:atualizar(pos, tras, forca, tv)
	self:ligar(true)
	local lado = tras:Cross(Vector3.zAxis).Unit
	self.p.CFrame = CFrame.fromMatrix(pos, lado, tras)
	local chama = forca * (1 + (if self.calmo then 0.03 else 0.12) * math.sin(tv * 47) + 0.06 * math.sin(tv * 83))
	for _, q in self.feixes do
		q.f.Width0, q.f.Width1 = q.l0 * chama, q.l1 * chama
	end
	for _, q in self.arcos do
		q.f.Width0, q.f.Width1 = q.l * chama, q.l * chama
	end
	self.luz.Brightness = 3 * chama
end

-- explosao no chao
function Meteoro:bater(chao)
	self:ligar(false)
	self.p.CFrame = CFrame.new(chao + V(0, 1, 0))
	local parte = if self.calmo then 0.4 else 1
	for i, g in self.gases do
		g:Clear()
		g.LockedToPart, g.SpreadAngle, g.Drag = false, Vector2.new(75, 75), 4
		g:Emit(math.floor(({ 12, 24, 40 })[i] * parte))
	end
	Efeitos.particulas(chao + V(0, 1, 0), Z.Fogo, 40 * parte, 1.4, 44)
	self.luz.Brightness = 8
end

-- as rachaduras ficam em brasa e esfriam
function Meteoro:esfriar(b, cratera)
	local quente = math.clamp(1 - b / 1.1, 0, 1)
	self.luz.Brightness = 8 * quente * quente
	for _, q in cratera do
		if q.p.Name == "Fenda" or q.p.Name == "Cratera" then
			self.cores = self.cores or {}
			local frio = self.cores[q.p] or q.p.Color
			self.cores[q.p] = frio
			q.p.Material = if quente > 0.05 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			q.p.Color = frio:Lerp(if q.p.Name == "Fenda" then Z.Fogo:Lerp(Z.Faisca, 0.4) else Z.Fogo, quente)
		end
	end
end

return Meteoro
