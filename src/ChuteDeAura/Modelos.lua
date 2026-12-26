--!strict
-- Constroi a bola-ovo e os craques com pecas simples (nada copiado de outros jogos).
local Config = require(script.Parent.Config)
local Boneco = require(script.Parent.Boneco)
local Modelos = {}

local function peca(pai: Instance, nome: string, tamanho: Vector3, cf: CFrame, cor: Color3, forma: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.CFrame = cf
	p.Color = cor
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	if forma then
		p.Shape = forma
	end
	p.Parent = pai
	return p
end

local function esferaAchatada(p: Part)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
end

-- Usa a malha 3D da pasta Arte, se existir. Devolve nil para cair no modelo de pecas.
local function malha(nome: string): MeshPart?
	local arte = script.Parent:FindFirstChild("Arte")
	local original = arte and arte:FindFirstChild(nome)
	if original and original:IsA("MeshPart") then
		return original:Clone()
	end
	return nil
end

-- Brilhos que marcam os craques mais raros.
local function enfeitar(raiz: BasePart, raridade: Config.Raridade)
	if raridade.ordem < 3 then
		return
	end
	local luz = Instance.new("PointLight")
	luz.Color = raridade.cor
	luz.Range = 8
	luz.Brightness = 1 + raridade.ordem * 0.25
	luz.Parent = raiz
	local meio = Instance.new("Attachment")
	meio.Position = Vector3.new(0, 1.6, 0)
	meio.Parent = raiz
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), raridade.cor)
	e.LightEmission, e.LightInfluence = 0.8, 0
	e.Rate = 4 + (raridade.ordem - 3) * 5
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new(0.45, 0)
	e.Parent = meio
end

-- >>> AJUSTE AQUI <<< cores do craque dourado (2) e do diamante (3)
local EDICOES = {
	[2] = { escuro = Color3.fromRGB(176, 92, 0), claro = Color3.fromRGB(255, 228, 84), brilho = Color3.fromRGB(255, 205, 45) },
	[3] = { escuro = Color3.fromRGB(8, 84, 200), claro = Color3.fromRGB(180, 246, 255), brilho = Color3.fromRGB(60, 190, 255) },
}
-- pinta o craque inteiro de ouro ou diamante e poe brilhos. As outras edicoes ficam como estao.
function Modelos.edicao(m: Model?, k: number?): Model?
	local e = EDICOES[k or 1]
	if not m or not e then
		return m
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local c = p.Color
			p.Color = e.escuro:Lerp(e.claro, 0.2 + 0.8 * (c.R * 0.3 + c.G * 0.59 + c.B * 0.11)) -- claro continua claro, para dar para reconhecer
			p.Reflectance = 0.1
		elseif p:IsA("Decal") and p.Parent and p.Parent.Name == "Tronco" then
			p.Color3 = e.claro
		end
	end
	local raiz = m.PrimaryPart :: BasePart
	local luz = Instance.new("PointLight")
	luz.Name, luz.Color, luz.Range, luz.Brightness = "LuzEdicao", e.brilho, 9, 1.4
	luz.Parent = raiz
	local meio = Instance.new("Attachment")
	meio.Name, meio.Position = "BrilhoEdicao", Vector3.new(0, 2.4, 0)
	meio.Parent = raiz
	local b = Instance.new("ParticleEmitter")
	b.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	b.Color = ColorSequence.new(e.claro, e.brilho)
	b.LightEmission, b.LightInfluence, b.Rate = 0.7, 0, 9
	b.Lifetime, b.Speed = NumberRange.new(0.6, 1.1), NumberRange.new(1.5, 3.5)
	b.SpreadAngle, b.Size = Vector2.new(180, 180), NumberSequence.new(0.5, 0)
	b.Parent = meio
	return m
end

-- posar: pes em cf, esticando ou achatando. mexer: gira bracos, pernas, cabeca e tronco.
Modelos.posar, Modelos.mexer = Boneco.posar, Boneco.mexer

-- Ovo-bola de cada area (esculpidos em Arte.Ovos pelo ServerStorage.ConstrutorOvos). raio em studs.
function Modelos.bola(raio: number, dourada: boolean, area: number?): Model
	local arte = script.Parent:FindFirstChild("Arte")
	local ovos = arte and arte:FindFirstChild("Ovos")
	local ovo = ovos and ovos:FindFirstChild(if dourada then "OvoDourado" else "Ovo" .. (area or 1))
	if ovo and ovo:IsA("Model") and ovo.PrimaryPart then
		local novo = ovo:Clone()
		novo.Name = "BolaOvo"
		novo:ScaleTo(2.5 * raio / (novo.PrimaryPart :: BasePart).Size.Y)
		novo:PivotTo(CFrame.identity)
		return novo
	end
	local m = Instance.new("Model")
	local pronta = malha(if dourada then "bolaDourada" else "bola")
	if pronta then
		m.Name = "BolaOvo"
		pronta.Name = "Casca"
		pronta.Size *= 2.5 * raio / pronta.Size.Y
		pronta.CFrame = CFrame.new()
		pronta.Parent = m
		m.PrimaryPart = pronta
		return m
	end
	m.Name = "BolaOvo"
	local base = if dourada then Color3.fromRGB(255, 200, 50) else Color3.fromRGB(250, 250, 255)
	local gomo = if dourada then Color3.fromRGB(140, 75, 10) else Color3.fromRGB(28, 30, 48)
	local casca = peca(m, "Casca", Vector3.new(2, 2.5, 2) * raio, CFrame.new(), base)
	esferaAchatada(casca)
	local direcoes = { Vector3.yAxis, -Vector3.yAxis }
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		table.insert(direcoes, Vector3.new(math.cos(a), 0.5, math.sin(a)).Unit)
		table.insert(direcoes, Vector3.new(math.cos(a + math.pi / 5), -0.5, math.sin(a + math.pi / 5)).Unit)
	end
	for _, d in direcoes do
		local ponto = Vector3.new(d.X, d.Y * 1.25, d.Z) * raio
		local normal = Vector3.new(d.X, d.Y / 1.25, d.Z).Unit
		local g = peca(m, "Gomo", Vector3.new(0.75, 0.75, 0.16) * raio, CFrame.lookAlong(ponto * 0.985, normal), gomo)
		esferaAchatada(g)
	end
	m.PrimaryPart = casca
	return m
end

-- Boneco do craque. O pivo fica nos pes, olhando para -Z.
function Modelos.craque(id: string, escala: number): Model?
	local c = Config.craque(id)
	if not c then
		return nil
	end
	local raridade = Config.Raridades[c.raridade]
	local m = Boneco.criar(c, 1)
	if raridade.ordem >= 4 then
		enfeitar(m.PrimaryPart, raridade)
	end
	if escala ~= 1 then
		m:ScaleTo(escala)
	end
	return m
end

return Modelos
