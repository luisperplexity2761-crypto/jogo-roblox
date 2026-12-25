--!strict
-- Constroi a bola-ovo e os craques com pecas simples (nada copiado de outros jogos).
local Config = require(script.Parent.Config)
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

-- Ovo com gomos de bola de futebol. raio em studs.
function Modelos.bola(raio: number, dourada: boolean): Model
	local m = Instance.new("Model")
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

-- Miniatura do craque. O pivo fica nos pes, olhando para -Z.
function Modelos.craque(id: string, escala: number): Model?
	local c = Config.craque(id)
	if not c then
		return nil
	end
	local raridade = Config.Raridades[c.raridade]
	local m = Instance.new("Model")
	m.Name = c.id
	local pele = if c.id == "zero" then Color3.fromRGB(35, 40, 60) else Color3.fromRGB(235, 185, 140)
	local raiz = peca(m, "Raiz", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), pele)
	raiz.Transparency = 1
	peca(m, "Camisa", Vector3.new(1.5, 1.4, 0.9), CFrame.new(0, 1.6, 0), c.camisa)
	peca(m, "Faixa", Vector3.new(0.34, 1.41, 0.92), CFrame.new(0, 1.6, 0), c.detalhe)
	peca(m, "Cabeca", Vector3.new(1.7, 1.7, 1.7), CFrame.new(0, 3.05, 0), pele, Enum.PartType.Ball)
	peca(m, "Cabelo", Vector3.new(1.35, 0.5, 1.35), CFrame.new(0, 3.72, 0.1), c.detalhe)
	for _, s in { -1, 1 } do
		peca(m, "Braco", Vector3.new(0.45, 1.3, 0.5), CFrame.new(s * 1, 1.65, 0) * CFrame.Angles(0, 0, s * 0.3), c.camisa)
		peca(m, "Perna", Vector3.new(0.55, 0.9, 0.6), CFrame.new(s * 0.4, 0.5, 0), c.detalhe)
		peca(m, "Chuteira", Vector3.new(0.6, 0.3, 0.95), CFrame.new(s * 0.4, 0.15, -0.15), Color3.fromRGB(25, 25, 35))
		local olho = peca(m, "Olho", Vector3.new(0.24, 0.42, 0.12), CFrame.new(s * 0.32, 3.1, -0.8), Color3.fromRGB(20, 20, 30))
		if raridade.ordem >= 5 then
			olho.Material = Enum.Material.Neon
			olho.Color = raridade.cor
		end
	end
	local costas = peca(m, "Numero", Vector3.new(1.3, 1.2, 0.05), CFrame.new(0, 1.6, 0.48), c.camisa)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.Parent = costas
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = c.numero
	t.TextScaled = true
	t.FontFace = Font.fromEnum(Enum.Font.LuckiestGuy)
	t.TextColor3 = c.detalhe
	t.Parent = gui
	if raridade.ordem >= 4 then
		local coroa = peca(m, "Coroa", Vector3.new(0.35, 1.5, 1.5), CFrame.new(0, 4.1, 0.1) * CFrame.Angles(0, 0, math.pi / 2), raridade.cor, Enum.PartType.Cylinder)
		coroa.Material = Enum.Material.Neon
	end
	if raridade.ordem >= 3 then
		local luz = Instance.new("PointLight")
		luz.Color = raridade.cor
		luz.Range = 8
		luz.Brightness = 1.5
		luz.Parent = raiz
	end
	m.PrimaryPart = raiz
	m:ScaleTo(escala)
	return m
end

return Modelos
