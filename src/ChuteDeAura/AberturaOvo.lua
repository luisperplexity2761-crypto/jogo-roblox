--!strict
-- Efeitos visuais da abertura do ovo e da bola. So roda no cliente.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Efeitos = {}

local filtro: ColorCorrectionEffect?

-- Escurece o cenario para o ovo virar o centro das atencoes.
function Efeitos.suspense(ligado: boolean)
	if not filtro then
		local f = Instance.new("ColorCorrectionEffect")
		f.Name = "SuspenseChute"
		f.Parent = Lighting
		filtro = f
	end
	local alvo = if ligado then { Brightness = -0.16, Contrast = 0.18, Saturation = -0.05 } else { Brightness = 0, Contrast = 0, Saturation = 0 }
	TweenService:Create(filtro :: ColorCorrectionEffect, TweenInfo.new(if ligado then 0.5 else 0.12), alvo):Play()
end

-- Rachaduras de luz na frente do ovo (lado +Z, virado para a camera).
function Efeitos.rachar(ovo: Model, raio: number, quantas: number, cor: Color3)
	local base = ovo:GetPivot()
	local function ponto(a: number, b: number): Vector3
		return Vector3.new(math.sin(a) * math.cos(b), math.sin(b) * 1.25, math.cos(a) * math.cos(b)) * raio * 1.0
	end
	for _ = 1, quantas do
		local a, b = (math.random() - 0.5) * 1.5, (math.random() - 0.5) * 1.5
		local rumo = math.random() * math.pi * 2
		local antes = ponto(a, b)
		for _ = 1, 4 do
			rumo += (math.random() - 0.5) * 2
			a = math.clamp(a + math.cos(rumo) * 0.26, -1.2, 1.2)
			b = math.clamp(b + math.sin(rumo) * 0.26, -1.1, 1.1)
			local agora = ponto(a, b)
			local tamanho = (agora - antes).Magnitude
			if tamanho > 0.05 then
				local p = Instance.new("Part")
				p.Name = "Rachadura"
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Material, p.Color = Enum.Material.Neon, cor:Lerp(Color3.new(1, 1, 1), 0.12)
				p.Size = Vector3.new(0.08, 0.08, tamanho + 0.05)
				p.CFrame = base * CFrame.lookAt((antes + agora) / 2, agora)
				p.Parent = ovo
			end
			antes = agora
		end
	end
end

function Efeitos.pintarRachaduras(ovo: Model, cor: Color3)
	for _, p in ovo:GetChildren() do
		if p.Name == "Rachadura" and p:IsA("BasePart") then
			p.Color = cor:Lerp(Color3.new(1, 1, 1), 0.12)
		end
	end
end

-- Coloca o ovo esticando ou achatando (escala nos eixos do proprio ovo). As rachaduras acompanham.
local formas = setmetatable({}, { __mode = "k" }) :: any
function Efeitos.posar(ovo: Model, cf: CFrame, escala: Vector3)
	local f = formas[ovo]
	if not f then
		f = {}
		formas[ovo] = f
	end
	local pivo = ovo:GetPivot()
	local partes, cfs = {}, {}
	for _, p in ovo:GetChildren() do
		if p:IsA("BasePart") then
			local d = f[p]
			if not d then
				d = { lugar = pivo:ToObjectSpace(p.CFrame), tamanho = p.Size }
				f[p] = d
			end
			if p == ovo.PrimaryPart or p.Name == "Nucleo" then
				local tamanho = d.tamanho * escala
				if (p.Size - tamanho).Magnitude > 0.004 then
					p.Size = tamanho
				end
			end
			table.insert(partes, p)
			table.insert(cfs, cf * (d.lugar.Rotation + d.lugar.Position * escala))
		end
	end
	workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Raios de luz girando atras do craque. Devolve a peca e a moldura que gira.
function Efeitos.raios(pos: Vector3, cor: Color3, tamanho: number, pai: Instance): (Part, Frame)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
	p.Size, p.Position = Vector3.one, pos
	p.Parent = pai
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(tamanho, tamanho)
	g.LightInfluence = 0
	g.Brightness = 1.6
	g.ClipsDescendants = false
	g.Adornee = p
	g.Parent = p
	local roda = Instance.new("Frame")
	roda.Size = UDim2.fromScale(1, 1)
	roda.BackgroundTransparency = 1
	roda.Parent = g
	for i = 0, 6 do
		local r = Instance.new("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(0.5, 0.5)
		r.Size = UDim2.fromScale(1, if i % 2 == 0 then 0.075 else 0.035)
		r.Rotation = i * 180 / 7
		r.BorderSizePixel = 0
		r.BackgroundColor3 = if i % 2 == 0 then cor else cor:Lerp(Color3.new(1, 1, 1), 0.6)
		r.Parent = roda
		local grad = Instance.new("UIGradient")
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.75), NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(0.7, 0.75), NumberSequenceKeypoint.new(1, 1),
		})
		grad.Parent = r
	end
	return p, roda
end

return Efeitos
