-- Palco escuro da revelacao do craque SECRETO, com telao, arco redondo, chafarizes de faisca, lasers e raios,
-- e a carta que entra ao lado dele. Tudo local: fica longe do mapa, dentro de uma caixa preta. Quem manda no tempo e o EntradaSecreto.
-- Eixos: o craque termina na origem olhando para -Z; o arco e o telao ficam atras dele, em +Z.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local pasta = script.Parent
local Config = require(pasta:WaitForChild("Config"))
local Modelos = require(pasta:WaitForChild("Modelos"))
local Interface = require(pasta:WaitForChild("Interface"))
local TelaExtra = require(pasta:WaitForChild("TelaExtra"))

local Palco = {}

-- >>> AJUSTE AQUI <<<
Palco.NomeNoTelao = "KICK AN EGG"
Palco.VoltaDasCores = 0.55 -- voltas do arco-iris por segundo no telao
Palco.Chafarizes = { { 7.4, -13 }, { 10.5, -5 }, { 6.2, 3 }, { 8.6, 10.5 } } -- X e Z de cada par, na ordem em que acendem (sem tapar os monitores)

local V = Vector3.new
local BRANCO, PRETO = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local OURO = Color3.fromRGB(255, 220, 75)
local PARTICULA = "rbxasset://textures/particles/"
local sin, cos, rad, pi, clamp = math.sin, math.cos, math.rad, math.pi, math.clamp

local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end

local function seq(...) -- pares tempo, valor
	local a, pontos = { ... }, {}
	for i = 1, #a, 2 do
		table.insert(pontos, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(pontos)
end

function Palco.montar(pai, origem, craque, corSecreto)
	local m = novo("Model", { Name = "PalcoSecreto" }, pai)
	local base = CFrame.new(origem)
	local function peca(nome, tam, cf, cor, mat, transp)
		return novo("Part", {
			Name = nome, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth,
			Size = tam, CFrame = base * cf, Color = cor, Material = mat or Enum.Material.SmoothPlastic, Transparency = transp or 0,
		}, m)
	end
	local NEON = Enum.Material.Neon

	-- caixa preta e gramado
	for _, p in {
		{ V(100, 1, 100), V(0, 38, 5) }, { V(1, 40, 100), V(-50, 18, 5) }, { V(1, 40, 100), V(50, 18, 5) },
		{ V(100, 40, 1), V(0, 18, 55) }, { V(100, 40, 1), V(0, 18, -45) },
	} do
		peca("Caixa", p[1], CFrame.new(p[2]), PRETO)
	end
	local gramado = peca("Gramado", V(100, 1, 100), CFrame.new(0, -0.5, 5), Color3.fromRGB(26, 62, 34))
	-- pintado numa tela sem depender das luzes: a iluminacao do Roblox leva ate 2 s para chegar num lugar novo
	local pintura = novo("SurfaceGui", { Face = Enum.NormalId.Top, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 10, LightInfluence = 0 }, gramado)
	for i = 0, 19 do
		novo("Frame", { Position = UDim2.fromScale(0, i / 20), Size = UDim2.fromScale(1, 0.0505), BorderSizePixel = 0, BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(30, 88, 46) else Color3.fromRGB(39, 110, 57) }, pintura)
	end
	for _, tam in { UDim2.fromScale(1, 0.0035), UDim2.fromScale(0.0035, 1) } do -- linhas do campo
		novo("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = tam, BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(190, 200, 195), ZIndex = 2 }, pintura)
	end

	-- luzes pequenas da arquibancada, em curva no fundo, e celulares piscando no escuro
	local fileira = {}
	for i = 0, 30 do
		local a = rad(-62 + 124 * i / 30)
		local p = peca("Refletor", V(0.55, 0.55, 0.55), CFrame.new(sin(a) * 45, 12.5, 6 + cos(a) * 44), BRANCO, NEON, 1)
		p.Shape = Enum.PartType.Ball
		table.insert(fileira, p)
	end
	local plateia = peca("Plateia", V(84, 9, 1), CFrame.new(0, 6.5, 50), PRETO, nil, 1)
	local celulares = novo("ParticleEmitter", {
		Texture = PARTICULA .. "sparkles_main.dds", Rate = 45, Lifetime = NumberRange.new(0.5, 1.4), Speed = NumberRange.new(0), LightEmission = 1, LightInfluence = 0,
		Size = seq(0, 0, 0.5, 0.55, 1, 0), Transparency = NumberSequence.new(0.25), Enabled = false,
	}, plateia)

	-- arco redondo atras do craque: placas escuras entre dois fios de neon
	local fiosArco = {}
	local CENTRO, RAIO, N = V(0, 6.6, 13), 8.2, 36
	for i = 0, N - 1 do
		local a = 2 * pi * i / N
		local cf = CFrame.new(CENTRO) * CFrame.Angles(0, 0, a)
		if CENTRO.Y + sin(a + pi / 2) * RAIO > -0.8 then
			peca("Arco", V(1.62, 1.3, 0.5), cf * CFrame.new(0, RAIO, 0), if i % 2 == 0 then Color3.fromRGB(16, 18, 26) else Color3.fromRGB(26, 29, 40))
			table.insert(fiosArco, peca("Fio", V(1.36, 0.16, 0.56), cf * CFrame.new(0, RAIO - 0.72, 0), BRANCO, NEON, 1))
			table.insert(fiosArco, peca("Fio", V(1.6, 0.16, 0.56), cf * CFrame.new(0, RAIO + 0.72, 0), BRANCO, NEON, 1))
		end
	end
	-- nevoa clara dentro do arco: e ela que recorta a silhueta
	local neblina = peca("Neblina", V(0.2, 0.2, 0.2), CFrame.new(0, 5.6, 14), PRETO, nil, 1)
	local n0, n1 = novo("Attachment", { Position = V(0, -8, 0) }, neblina), novo("Attachment", { Position = V(0, 8, 0) }, neblina)
	local clarao = novo("Beam", {
		Attachment0 = n0, Attachment1 = n1, FaceCamera = true, Segments = 1, Width0 = 16, Width1 = 16, Texture = PARTICULA .. "smoke_main.dds",
		TextureMode = Enum.TextureMode.Stretch, TextureLength = 1, TextureSpeed = 0, LightEmission = 1, LightInfluence = 0, Brightness = 2,
		Color = ColorSequence.new(Color3.fromRGB(190, 225, 245)), Transparency = NumberSequence.new(1),
	}, neblina)

	-- telao curvo por cima do arco e dois monitores com as pistas
	local telas = {}
	local function tela(nome, tam, cf, texto)
		peca("Moldura" .. nome, tam + V(0.5, 0.5, -0.1), cf * CFrame.new(0, 0, 0.25), Color3.fromRGB(12, 13, 20))
		local p = peca(nome, tam, cf, PRETO)
		local g = novo("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0, Brightness = 1.5 }, p)
		local fundo = novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = PRETO, BorderSizePixel = 0, ClipsDescendants = true }, g)
		local t = novo("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.78), BackgroundTransparency = 1, TextScaled = true,
			FontFace = Interface.FONTE, TextColor3 = BRANCO, Text = texto or "", TextTransparency = 1,
		}, fundo)
		local q = { fundo = fundo, t = t, escala = novo("UIScale", {}, t), acesa = false }
		table.insert(telas, q)
		return q
	end
	local telao = tela("Telao", V(23, 4.4, 0.4), CFrame.new(0, 18.4, 15), Palco.NomeNoTelao)
	local asas = {}
	for _, lado in { -1, 1 } do
		table.insert(asas, tela("Asa", V(9, 4.4, 0.4), CFrame.new(lado * 15.7, 18.4, 13.4) * CFrame.Angles(0, lado * -rad(20), 0)))
	end
	-- na tela, +X e o lado esquerdo de quem olha
	local pistas = {
		tela("PistaPais", V(9, 5, 0.4), CFrame.new(14.6, 5.4, 13.5) * CFrame.Angles(0, rad(-16), 0)),
		tela("PistaPosicao", V(9, 5, 0.4), CFrame.new(-14.6, 5.4, 13.5) * CFrame.Angles(0, rad(16), 0)),
	}

	-- barras de luz coloridas nas laterais e atras
	local barras = {}
	for _, lado in { -1, 1 } do
		for k = 0, 3 do
			table.insert(barras, peca("Barra", V(24, 0.28, 0.28), CFrame.new(lado * 31, 2 + k * 2.6, 20 - k * 0.4) * CFrame.Angles(0, lado * -rad(24), 0), BRANCO, NEON, 1))
		end
	end

	-- chafarizes de faisca, em pares dos dois lados do caminho
	local chafarizes = {}
	for i, lugar in Palco.Chafarizes do
		chafarizes[i] = {}
		for _, lado in { -1, 1 } do
			local bico = peca("Bico", V(0.8, 0.5, 0.8), CFrame.new(lado * lugar[1], 0.25, lugar[2]), Color3.fromRGB(20, 22, 30))
			local faisca = novo("ParticleEmitter", {
				Texture = PARTICULA .. "sparkles_main.dds", Rate = 130, Lifetime = NumberRange.new(0.4, 0.75), Speed = NumberRange.new(19, 31), SpreadAngle = Vector2.new(7, 7),
				EmissionDirection = Enum.NormalId.Top, Acceleration = V(0, -26, 0), Drag = 0.6, Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
				Squash = NumberSequence.new(1.4), Size = seq(0, 0.5, 0.6, 0.38, 1, 0), LightEmission = 1, LightInfluence = 0, Brightness = 3,
				Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, BRANCO), ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 240, 150)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 150, 60)) }),
				Transparency = seq(0, 0, 0.75, 0.15, 1, 1), Enabled = false,
			}, bico)
			local coluna = novo("Beam", {
				Attachment0 = novo("Attachment", { Position = V(0, 0.2, 0) }, bico), Attachment1 = novo("Attachment", { Position = V(0, 10, 0) }, bico),
				FaceCamera = true, Segments = 1, Width0 = 0.7, Width1 = 1.8, LightEmission = 1, LightInfluence = 0, Brightness = 2.5,
				Color = ColorSequence.new(BRANCO, Color3.fromRGB(255, 225, 120)), Transparency = seq(0, 0.35, 0.35, 0.75, 1, 1), Enabled = false,
			}, bico)
			local luz = novo("PointLight", { Range = 15, Brightness = 0, Color = Color3.fromRGB(255, 236, 190), Shadows = false }, bico)
			table.insert(chafarizes[i], { faisca = faisca, coluna = coluna, luz = luz, ligado = nil })
		end
	end

	-- lasers que varrem o palco a partir do telao
	local lasers = {}
	local teto = peca("Teto", V(1, 1, 1), CFrame.new(0, 16, 14), PRETO, nil, 1)
	for i = 1, 6 do
		local x = (i - 3.5) * 5
		local a1 = novo("Attachment", { Position = V(x, -16, -16) }, teto)
		lasers[i] = {
			x = x, a1 = a1,
			b = novo("Beam", {
				Attachment0 = novo("Attachment", { Position = V(x * 0.8, 0, 0) }, teto), Attachment1 = a1, FaceCamera = true, Segments = 1,
				Width0 = 0.12, Width1 = 0.3, LightEmission = 1, LightInfluence = 0, Brightness = 3, Transparency = seq(0, 0.2, 1, 0.75), Enabled = false,
			}, teto),
		}
	end

	-- raios em volta do arco
	local raios = {}
	for i = 1, 4 do
		local pontos, partes = {}, {}
		for k = 1, 7 do
			partes[k] = peca("Raio", V(0.16, 0.16, 1), CFrame.new(0, -5, 0), corSecreto:Lerp(BRANCO, 0.5), NEON, 1)
		end
		raios[i] = { pontos = pontos, partes = partes }
	end
	local function sortearRaio(r, i)
		local a = rad(90 * i + math.random(-35, 35))
		local de = CENTRO + V(cos(a) * RAIO, math.max(sin(a) * RAIO, -5.5), -0.6)
		local ate = de + V(cos(a) * math.random(9, 15), sin(a) * 5 + math.random(-3, 4), math.random(-6, 1))
		local antes = de
		for k, p in r.partes do
			local alvo = de:Lerp(ate, k / 7) + V(math.random(-12, 12), math.random(-12, 12), math.random(-6, 6)) / 10
			p.Size = V(0.17, 0.17, (alvo - antes).Magnitude + 0.08)
			p.CFrame = base * CFrame.lookAt((antes + alvo) / 2, alvo)
			antes = alvo
		end
	end

	-- luz do craque: so acende na revelacao
	local frente = peca("LuzFrente", V(0.2, 0.2, 0.2), CFrame.lookAt(V(4, 8, -13), V(0, 3, 0)), PRETO, nil, 1)
	local foco = novo("SpotLight", { Face = Enum.NormalId.Front, Angle = 46, Range = 34, Brightness = 0, Color = Color3.fromRGB(255, 247, 235), Shadows = false }, frente)
	local contras = {}
	for _, lado in { -1, 1 } do
		local p = peca("LuzTras", V(0.2, 0.2, 0.2), CFrame.new(lado * 5, 6, 4.5), PRETO, nil, 1)
		table.insert(contras, novo("PointLight", { Range = 13, Brightness = 0, Color = corSecreto, Shadows = false }, p))
	end

	local estado = { nevoa = 0, cores = false, lasers = false, raios = false, revelado = false }
	local proximoRaio, ligadoTelao = 0, nil
	local P = { modelo = m, origem = origem }

	function P.chafariz(i, agora)
		for _, c in chafarizes[i] do
			c.ligado = agora
			c.faisca.Enabled, c.coluna.Enabled = true, true
			c.faisca:Emit(35)
		end
	end
	function P.fundo() -- acende a arquibancada
		celulares.Enabled = true
		for _, p in fileira do
			p.Transparency = 0
		end
	end
	function P.telao(agora)
		ligadoTelao = agora
		telao.acesa, telao.t.TextTransparency = true, 0
		for _, a in asas do
			a.acesa = true
		end
	end
	function P.arco()
		estado.nevoa = 0.75
		for _, p in fiosArco do
			p.Transparency = 0
		end
	end
	function P.pista(i, texto)
		local q = pistas[i]
		q.acesa, q.t.Text, q.t.TextTransparency = true, texto, 0
		q.escala.Scale = 1.7
		TweenService:Create(q.escala, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	function P.numero(texto) -- terceira pista, nas duas pontas do telao
		for _, q in asas do
			q.t.Text, q.t.TextTransparency = texto, 0
			q.escala.Scale = 1.7
			TweenService:Create(q.escala, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	function P.cores()
		estado.cores, estado.lasers = true, true
		for _, b in barras do
			b.Transparency = 0
		end
		for _, l in lasers do
			l.b.Enabled = true
		end
	end
	function P.raios(sim)
		estado.raios = sim
	end
	function P.revelar()
		estado.revelado = true
		foco.Brightness = 0.25
		for _, l in contras do
			l.Brightness = 0.35
		end
	end

	function P.atualizar(agora, carga, calmo)
		local matiz = (agora * (if calmo then 0.15 else Palco.VoltaDasCores)) % 1
		local cor = if estado.cores then Color3.fromHSV(matiz, 0.85, 1) else Color3.fromRGB(235, 242, 255)
		local pisca = if calmo or not ligadoTelao then 1 else (if agora - ligadoTelao < 0.05 then 1 elseif agora - ligadoTelao < 0.1 then 0.15 else 1)
		for _, q in telas do
			if q.acesa then
				q.fundo.BackgroundColor3 = if estado.cores then cor else PRETO:Lerp(Color3.fromRGB(40, 48, 66), pisca)
			end
		end
		telao.t.TextTransparency = if telao.acesa then 1 - pisca else 1
		for i, b in barras do
			if estado.cores then
				b.Color = Color3.fromHSV((matiz + i * 0.045) % 1, 0.85, 1)
			end
		end
		for _, p in fiosArco do
			p.Color = if estado.cores then cor:Lerp(BRANCO, 0.45) else BRANCO
		end
		for _, par in chafarizes do
			for _, c in par do
				if c.ligado then
					local k = 1 + 1.5 * math.exp(-6 * (agora - c.ligado)) + (if calmo then 0 else 0.25 * math.noise(agora * 9, c.ligado * 7))
					c.coluna.Width0, c.coluna.Width1 = 0.7 * k, 1.8 * k
					c.luz.Brightness = (if estado.revelado then 0.12 else 1.5) * k -- depois da revelacao quase apaga: senao clareia a pele do craque
				end
			end
		end
		if estado.lasers then
			for i, l in lasers do
				l.a1.Position = V(l.x * 1.5 + 7 * sin(agora * 1.7 + i * 1.3), -16, -16 + 9 * cos(agora * 1.3 + i))
				l.b.Color = ColorSequence.new(Color3.fromHSV((matiz + i * 0.09) % 1, 0.6, 1))
			end
		end
		if estado.raios then
			if agora >= proximoRaio then
				proximoRaio = agora + (if calmo then 0.4 else 0.07)
				for i, r in raios do
					sortearRaio(r, i)
				end
			end
		end
		for i, r in raios do
			for _, p in r.partes do
				p.Transparency = if estado.raios and (calmo or math.noise(agora * 6, i * 3.7) > -0.15) then 0 else 1
			end
		end
		clarao.Transparency = NumberSequence.new(clamp(1 - estado.nevoa * (if estado.revelado then 0.6 else 1) - 0.4 * carga, 0.05, 1))
		if estado.revelado then
			for _, l in contras do
				l.Color = cor:Lerp(BRANCO, 0.7)
			end
		end
	end

	return P
end

-- A carta: entra girando, com foto, numero, posicao, pais, nome, raridade e a chance. Devolve { entrar, atualizar, destruir }.
function Palco.carta(r, craque, corSecreto)
	local raridade = Config.Raridades[craque.raridade]
	local gui = novo("ScreenGui", { Name = "CartaSecreto", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local vp = workspace.CurrentCamera.ViewportSize
	local deitado = vp.X > vp.Y * 1.1
	-- desenhada em 340 x 480 e ampliada para caber em qualquer tela
	local escalaTela = if deitado then vp.Y * 0.66 / 480 else math.min(vp.X * 0.5 / 340, vp.Y * 0.36 / 480)
	local giro = novo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = if deitado then UDim2.fromScale(0.27, 0.46) else UDim2.fromScale(0.5, 0.27),
		Size = UDim2.fromOffset(340, 480), BackgroundTransparency = 1,
	}, gui)
	local escala = novo("UIScale", { Scale = escalaTela }, giro)
	local corpo = novo("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, giro)
	novo("UICorner", { CornerRadius = UDim.new(0, 26) }, corpo)
	local borda = novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BRANCO, BorderSizePixel = 0 }, corpo)
	local moldura = novo("UIGradient", {
		Rotation = 45,
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, corSecreto), ColorSequenceKeypoint.new(0.35, BRANCO), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(150, 90, 255)), ColorSequenceKeypoint.new(1, corSecreto) }),
	}, borda)
	-- o miolo tem largura fixa: enquanto a carta gira, ela so e recortada, sem espremer o texto
	local miolo = novo("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(324, 464), BackgroundColor3 = BRANCO, BorderSizePixel = 0, ClipsDescendants = true }, corpo)
	novo("UICorner", { CornerRadius = UDim.new(0, 20) }, miolo)
	novo("UIGradient", { Rotation = 75, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(14, 60, 74)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(28, 20, 70)), ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 8, 22)) }) }, miolo)
	for i = 1, 5 do -- riscos diagonais no fundo
		novo("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.1 + i * 0.17, 0.36), Size = UDim2.fromOffset(if i % 2 == 0 then 10 else 26, 640), Rotation = 28, BackgroundColor3 = corSecreto, BackgroundTransparency = 0.82, BorderSizePixel = 0 }, miolo)
	end

	local foto = novo("ViewportFrame", { Position = UDim2.fromOffset(30, 10), Size = UDim2.fromOffset(324, 320), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 175, 195), LightColor = BRANCO, LightDirection = V(0.6, -1, 1), ZIndex = 2 }, miolo)
	local boneco = Modelos.craque(craque.id, 1)
	Modelos.mexer(boneco, { bracoE = CFrame.Angles(0, 0, rad(-9)), bracoD = CFrame.Angles(0, 0, rad(9)) })
	Modelos.posar(boneco, CFrame.new(), 1, 1)
	boneco.Parent = foto
	local altura = boneco:GetExtentsSize().Y
	local camera = novo("Camera", { FieldOfView = 30 }, foto)
	camera.CFrame = CFrame.lookAt(V(1.6, altura * 0.72, -altura * 1.45), V(-0.25, altura * 0.63, 0))
	foto.CurrentCamera = camera

	local function texto(props, contorno)
		local t = novo("TextLabel", { BackgroundTransparency = 1, FontFace = Interface.FONTE, TextColor3 = BRANCO, TextScaled = true, Text = "", ZIndex = 4 }, miolo)
		for k, v in props do
			t[k] = v
		end
		novo("UIStroke", { Color = Color3.fromRGB(8, 8, 24), Thickness = contorno or 3 }, t)
		return t
	end
	texto({ Text = craque.numero or "", Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(86, 74), TextXAlignment = Enum.TextXAlignment.Left }, 4)
	texto({ Text = craque.selo or "", Position = UDim2.fromOffset(16, 84), Size = UDim2.fromOffset(80, 30), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = corSecreto })
	texto({ Text = craque.posicao or "", Position = UDim2.fromOffset(16, 114), Size = UDim2.fromOffset(100, 24), TextXAlignment = Enum.TextXAlignment.Left })
	local faixa = novo("Frame", { Position = UDim2.fromOffset(0, 318), Size = UDim2.fromOffset(324, 146), BackgroundColor3 = Color3.fromRGB(8, 8, 24), BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 3 }, miolo)
	novo("Frame", { Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = corSecreto, BorderSizePixel = 0, ZIndex = 3 }, faixa)
	texto({ Text = craque.nome, Position = UDim2.fromOffset(14, 330), Size = UDim2.fromOffset(296, 44) }, 3)
	texto({ Text = raridade.nome, Position = UDim2.fromOffset(40, 374), Size = UDim2.fromOffset(244, 46), TextColor3 = corSecreto }, 4)
	texto({ Text = Config.textoUmEm(craque.umEm), Position = UDim2.fromOffset(50, 422), Size = UDim2.fromOffset(224, 30), TextColor3 = OURO }, 3)
	-- brilho que atravessa a carta
	local brilho = novo("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.6, 0.5), Size = UDim2.fromOffset(80, 700), Rotation = 22, BackgroundColor3 = BRANCO, BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 6 }, miolo)
	novo("UIGradient", { Transparency = seq(0, 1, 0.5, 0, 1, 1) }, brilho)

	-- selo e ganhos ficam fora da carta
	local selo = novo("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(318, 22), Size = UDim2.fromOffset(120, 46), Rotation = 12, BackgroundColor3 = if r.novo then OURO else Color3.fromRGB(205, 215, 230),
		FontFace = Interface.FONTE, TextSize = 28, TextColor3 = Color3.fromRGB(26, 20, 50), Text = if r.novo then "NOVO!" else `x{r.quantidade}`, ZIndex = 8, Visible = false,
	}, giro)
	novo("UICorner", { CornerRadius = UDim.new(0, 12) }, selo)
	local escalaSelo = novo("UIScale", {}, selo)
	local ganhos = novo("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(170, 492), Size = UDim2.fromOffset(460, 66), BackgroundTransparency = 1, FontFace = Interface.FONTE, TextSize = 26, TextColor3 = BRANCO,
		Text = `+{TelaExtra.curto(r.moedas)} 💵  +{r.cristais} 💎\n"{craque.bordao}"`, Visible = false,
	}, giro)
	novo("UIStroke", { Color = Color3.fromRGB(8, 8, 24), Thickness = 3 }, ganhos)

	local C = { gui = gui, deitado = deitado, vivo = true }
	function C.entrar(curto)
		gui.Enabled = true
		escala.Scale = escalaTela * 1.25
		TweenService:Create(escala, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = escalaTela }):Play()
		TweenService:Create(corpo, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
		task.delay(if curto then 0.1 else 0.4, function()
			if not C.vivo then
				return
			end
			selo.Visible, ganhos.Visible = true, true
			escalaSelo.Scale = 2
			TweenService:Create(escalaSelo, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			brilho.Position = UDim2.fromScale(-0.6, 0.5)
			TweenService:Create(brilho, TweenInfo.new(0.8, Enum.EasingStyle.Sine), { Position = UDim2.fromScale(1.6, 0.5) }):Play()
		end)
	end
	function C.atualizar(t)
		moldura.Rotation = (45 + t * 110) % 360
		giro.Rotation = -2 + sin(t * 1.6) * 1.2
	end
	function C.destruir()
		C.vivo = false
		gui:Destroy()
	end
	return C
end

return Palco
