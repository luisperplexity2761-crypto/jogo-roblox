-- Placa e bau do grupo, ao lado do portao do mundo 1. B.fazer() apaga e refaz workspace.ChuteDeAura.BauGrupo.
-- O convite e a tampa ficam em ReplicatedStorage.ChuteDeAura.GrupoCliente; o premio, em GrupoServidor.
local B = {}
B.Lugar = CFrame.new(425, 0, -3.5) * CFrame.Angles(0, math.rad(-32), 0) -- a frente (+Z) olha para quem nasce

local rgb, V, M = Color3.fromRGB, Vector3.new, Enum.Material
local MARINHO, OURO, BRANCO, ROXO, VERDE = rgb(30, 32, 78), rgb(255, 196, 40), rgb(238, 240, 255), rgb(128, 66, 226), rgb(110, 255, 140)

function B.fazer()
	local mapa = workspace.ChuteDeAura
	local velho = mapa:FindFirstChild("BauGrupo")
	if velho then
		velho:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "BauGrupo"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local function peca(nome, tam, cf, cor, mat, props, pai)
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Material, p.Anchored = nome, tam, cor, mat or M.SmoothPlastic, true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CFrame = B.Lugar * cf
		for k, v in props or {} do
			p[k] = v
		end
		p.Parent = pai or m
		return p
	end
	local function leve(e)
		local r = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
		for k, v in e or {} do
			r[k] = v
		end
		return r
	end
	local function letra(p, linhas)
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.Brightness = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0.1, 1.2
		for _, l in linhas do
			local t = Instance.new("TextLabel")
			t.AnchorPoint, t.Position, t.Size = Vector2.new(0.5, 0), UDim2.fromScale(0.5, l[2]), UDim2.fromScale(0.92, l[3])
			t.BackgroundTransparency, t.TextScaled, t.Text, t.TextColor3 = 1, true, l[1], l[4]
			t.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
			local s = Instance.new("UIStroke")
			s.Color, s.Thickness, s.Parent = rgb(20, 16, 44), 4, t
			t.Parent = g
		end
		g.Parent = p
	end

	peca("Base", V(13, 0.7, 7), CFrame.new(0, 0.35, 0), MARINHO)
	peca("BaseFriso", V(13.4, 0.25, 7.4), CFrame.new(0, 0.5, 0), OURO)
	-- placa
	for lado = -1, 1, 2 do
		peca("Poste", V(0.7, 13, 0.7), CFrame.new(lado * 5.6, 6.9, -2.6), OURO)
	end
	peca("PlacaLuz", V(13.2, 6.6, 0.4), CFrame.new(0, 10.4, -2.2), OURO, M.Neon, leve())
	letra(peca("Placa", V(12.6, 6, 0.6), CFrame.new(0, 10.4, -2.1), ROXO), {
		{ "ENTRE NO GRUPO!", 0.05, 0.27, BRANCO },
		{ "LJN STUDIO", 0.33, 0.2, rgb(255, 226, 90) },
		{ "CRAQUE GRÁTIS", 0.55, 0.19, BRANCO },
		{ "+10% MOEDAS", 0.75, 0.19, VERDE },
	})
	-- bau
	local X = -2.6
	peca("Caixa", V(5, 2.2, 3.2), CFrame.new(X, 1.8, 0.6), ROXO)
	peca("CaixaFundo", V(5.2, 0.4, 3.4), CFrame.new(X, 0.9, 0.6), OURO)
	peca("CaixaBorda", V(5.2, 0.35, 3.4), CFrame.new(X, 2.75, 0.6), OURO)
	peca("Tesouro", V(4.5, 0.2, 2.7), CFrame.new(X, 2.95, 0.6), rgb(255, 225, 90), M.Neon, leve())
	for lado = -1, 1, 2 do
		peca("Tira", V(0.5, 2.3, 3.4), CFrame.new(X + lado * 1.6, 1.85, 0.6), OURO)
	end
	local tampa = Instance.new("Model")
	tampa.Name = "Tampa"
	peca("Topo", V(5, 1.1, 3.2), CFrame.new(X, 3.6, 0.6), ROXO, nil, { CanCollide = false }, tampa)
	peca("Aba", V(5.2, 0.3, 3.4), CFrame.new(X, 3.2, 0.6), OURO, nil, { CanCollide = false }, tampa)
	for lado = -1, 1, 2 do
		peca("Tira", V(0.5, 1.2, 3.4), CFrame.new(X + lado * 1.6, 3.65, 0.6), OURO, nil, { CanCollide = false }, tampa)
	end
	peca("Fecho", V(0.9, 1.1, 0.3), CFrame.new(X, 3.1, 2.4), BRANCO, nil, leve(), tampa)
	tampa.WorldPivot = B.Lugar * CFrame.new(X, 3.1, -1) -- a dobradica
	tampa.Parent = m
	-- vitrine do craque
	peca("Vitrine", V(3.4, 1.3, 3.4), CFrame.new(3.3, 1.35, 0.6), BRANCO)
	peca("VitrineLuz", V(3.6, 0.2, 3.6), CFrame.new(3.3, 1.8, 0.6), VERDE, M.Neon, leve())

	local brilho = peca("Brilho", V(4, 0.5, 2.4), CFrame.new(X, 3.4, 0.6), OURO, nil, leve({ Transparency = 1 }))
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color, e.LightEmission, e.LightInfluence, e.Rate = ColorSequence.new(OURO, BRANCO), 0.6, 0, 8
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.8, 1.4), NumberRange.new(2, 4), Vector2.new(40, 40)
	e.Size, e.Parent = NumberSequence.new(0.5, 0), brilho

	local toque = peca("Toque", V(1, 1, 1), CFrame.new(0, 3.2, 3), BRANCO, nil, leve({ Transparency = 1 }))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText = "ENTRAR NO GRUPO", "Baú do grupo"
	prompt.KeyboardKeyCode, prompt.GamepadKeyCode = Enum.KeyCode.F, Enum.KeyCode.ButtonY
	prompt.MaxActivationDistance, prompt.RequiresLineOfSight, prompt.HoldDuration = 13, false, 0
	prompt.Enabled = false -- o cliente liga quando o progresso carrega
	prompt.Parent = toque
	m.WorldPivot = B.Lugar
	m.Parent = mapa
	return m
end

return B
