-- Monta a tela do jogo e devolve as pecas que o Cliente usa.
-- Visual inspirado no UI Pack da UIverse (icones de @gvesster). Numeros e cores ficam em ESTILO, ICONES e MENU.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Config = require(script.Parent.Config)
local Modelos = require(script.Parent.Modelos)

local Interface = {}

local BRANCO, PRETO = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local FONTE = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local FONTE_TITULO = Font.fromEnum(Enum.Font.LuckiestGuy)
local ESTILO = {
	studs = "rbxassetid://6927295847",
	folhaIcones = "rbxassetid://80802791043649", -- 8 x 8 icones de 128 px
	telaBase = Vector2.new(1280, 720), -- o desenho foi feito para este tamanho
	escalaMinima = 0.5,
	escalaMaxima = 1.8,
	escalaMinimaToque = 0.68, -- no celular os botoes precisam caber no dedo
	alturaCelular = 500,
	janela = Vector2.new(780, 540),
	margem = 14,
	margemTV = 0.04, -- a TV pode cortar as bordas
	contorno = Color3.fromRGB(12, 12, 30),
}
-- posicao na folha de icones, contando a partir de 0
local ICONES = {
	presente = 0, engrenagem = 6, estrela = 11, coroa = 12, moeda = 15, interrogacao = 19, trevo = 20,
	fogo = 23, sacola = 30, trofeu = 33, fechar = 56,
}
local CORES = {
	vermelho = { Color3.fromRGB(255, 110, 110), Color3.fromRGB(200, 20, 30) },
	verde = { Color3.fromRGB(150, 255, 110), Color3.fromRGB(30, 175, 60) },
	azul = { Color3.fromRGB(104, 218, 255), Color3.fromRGB(20, 90, 210) },
	roxo = { Color3.fromRGB(200, 150, 255), Color3.fromRGB(110, 40, 200) },
	dourado = { Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 160, 0) },
	cinza = { Color3.fromRGB(200, 205, 215), Color3.fromRGB(110, 115, 130) },
	campo = { Color3.fromRGB(46, 96, 74), Color3.fromRGB(20, 48, 44) },
	carta = { Color3.fromRGB(70, 73, 88), Color3.fromRGB(34, 36, 48) },
}
-- botoes da esquerda, na ordem em que aparecem (3 por linha)
local MENU = {
	{ id = "loja", nome = "Loja", icone = "sacola" },
	{ id = "album", nome = "Craques", craque = "trovao" },
	{ id = "melhorias", nome = "Sorte", icone = "trevo" },
	{ id = "presentes", nome = "Presentes", icone = "presente" },
	{ id = "ajustes", nome = "Ajustes", icone = "engrenagem" },
	{ id = "ajuda", nome = "Ajuda", icone = "interrogacao" },
}
local COMO_JOGAR = {
	"1. Vá até o círculo no campo.",
	"2. Segure o botão de chute e solte na zona verde.",
	"3. No voo, guie a bola pelos anéis e desvie do goleiro.",
	"4. Cada gol revela um craque. Quanto mais sorte, mais raro!",
}

-- pecas basicas -----------------------------------------------------
local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end

local function canto(pai, raio)
	return novo("UICorner", { CornerRadius = UDim.new(0, raio) }, pai)
end

local function borda(pai, grossura, cor)
	return novo("UIStroke", {
		Color = cor or ESTILO.contorno, Thickness = grossura, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, pai)
end

local function degrade(pai, cores)
	return novo("UIGradient", { Rotation = 90, Color = ColorSequence.new(cores[1], cores[2]) }, pai)
end

local function texto(pai, props)
	local t = novo("TextLabel", {
		BackgroundTransparency = 1, FontFace = FONTE, TextColor3 = BRANCO, TextSize = 22, Size = UDim2.fromScale(1, 1),
	}, pai)
	for k, v in props do
		t[k] = v
	end
	novo("UIStroke", { Color = ESTILO.contorno, Thickness = if t.TextSize >= 28 then 3.5 else 2.5, LineJoinMode = Enum.LineJoinMode.Round }, t)
	return t
end

local function icone(pai, nome, props)
	local i = ICONES[nome]
	local im = novo("ImageLabel", {
		Name = "Icone", BackgroundTransparency = 1, Image = ESTILO.folhaIcones, ScaleType = Enum.ScaleType.Fit,
		ImageRectOffset = Vector2.new(i % 8 * 128, i // 8 * 128), ImageRectSize = Vector2.new(128, 128),
	}, pai)
	for k, v in props do
		im[k] = v
	end
	return im
end

-- mostra um modelo 3D do proprio jogo dentro da tela
local function retrato(pai, modelo, alvo, distancia, props)
	local v = novo("ViewportFrame", {
		Name = "Icone", BackgroundTransparency = 1, Ambient = Color3.fromRGB(175, 175, 190), LightColor = BRANCO, LightDirection = Vector3.new(0.5, -1, 1),
	}, pai)
	for k, valor in props do
		v[k] = valor
	end
	local camera = novo("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt(alvo + Vector3.new(0.28, 0.12, -1).Unit * distancia, alvo) }, v)
	v.CurrentCamera = camera
	modelo.Parent = v
	return v
end

local function placa(pai, cores, props, transparencia, classe)
	local p = novo(classe or "ImageLabel", {
		Image = ESTILO.studs, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(44, 44), ImageTransparency = transparencia or 0.6,
		BackgroundColor3 = BRANCO, BorderSizePixel = 0,
	}, pai)
	for k, v in props do
		p[k] = v
	end
	return p, degrade(p, cores)
end

-- cresce com o mouse ou com a selecao do controle e afunda no clique
local function animar(b, alvo)
	local e = novo("UIScale", {}, alvo or b)
	local function ir(valor, tempo)
		TweenService:Create(e, TweenInfo.new(tempo), { Scale = valor }):Play()
	end
	b.MouseEnter:Connect(function() ir(1.08, 0.15) end)
	b.MouseLeave:Connect(function() ir(1, 0.15) end)
	b.SelectionGained:Connect(function() ir(1.12, 0.15) end)
	b.SelectionLost:Connect(function() ir(1, 0.15) end)
	b.MouseButton1Down:Connect(function() ir(0.92, 0.07) end)
	b.MouseButton1Up:Connect(function() ir(1, 0.12) end)
end

-- Botao 3D de studs. O Cliente muda Text e BackgroundColor3 direto no botao;
-- como o proprio botao e invisivel, copiamos os dois valores para a face desenhada.
local function botao(pai, props, cor, tamanhoTexto)
	local b = novo("TextButton", { AutoButtonColor = false, BackgroundTransparency = 1, TextTransparency = 1, BackgroundColor3 = cor }, pai)
	for k, v in props do
		b[k] = v
	end
	local corpo = novo("Frame", { Name = "Corpo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, b)
	canto(corpo, 12)
	borda(corpo, 4)
	local face, fundo = placa(corpo, CORES.azul, { Name = "Face", Size = UDim2.new(1, 0, 1, -7) }, 0.55)
	canto(face, 12)
	local rotulo = texto(face, { Name = "Rotulo", TextSize = tamanhoTexto, TextWrapped = true })
	local function copiar()
		local c = b.BackgroundColor3
		corpo.BackgroundColor3 = c:Lerp(PRETO, 0.5)
		fundo.Color = ColorSequence.new(c:Lerp(BRANCO, 0.35), c)
		rotulo.Text = b.Text
	end
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(copiar)
	b:GetPropertyChangedSignal("Text"):Connect(copiar)
	copiar()
	animar(b, corpo)
	return b, rotulo, face
end

function Interface.curto(n)
	if n >= 1e6 then
		return (string.format("%.1fM", n / 1e6):gsub("%.0M", "M"))
	elseif n >= 1e4 then
		return (string.format("%.1fK", n / 1e3):gsub("%.0K", "K"))
	end
	return tostring(math.floor(n))
end

function Interface.criar()
	local calmo = GuiService.ReducedMotionEnabled -- respeita quem desligou movimento nas configuracoes
	local jogadorGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- o clarao cobre a tela toda; o resto respeita o entalhe do celular e a barra do Roblox
	local guiClarao = novo("ScreenGui", { Name = "ChuteDeAuraClarao", ResetOnSpawn = false, DisplayOrder = 4, ScreenInsets = Enum.ScreenInsets.None }, jogadorGui)
	local gui = novo("ScreenGui", {
		Name = "ChuteDeAura", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	}, jogadorGui)
	local ui = { gui = gui, calmo = calmo }
	local tarjas = {}
	for i = 0, 1 do
		tarjas[i + 1] = novo("Frame", { AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0), BackgroundColor3 = PRETO, BorderSizePixel = 0 }, guiClarao)
	end
	ui.clarao = novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BRANCO, BackgroundTransparency = 1, BorderSizePixel = 0 }, guiClarao)

	local escalas = {}
	local function area(props)
		props.BackgroundTransparency = 1
		local f = novo("Frame", props, gui)
		table.insert(escalas, novo("UIScale", {}, f))
		return f
	end

	-- moedas, aura e sequencia: embaixo no PC e no console, no topo no celular ----
	local placar = area({ Name = "Placar" })
	local listaPlacar = novo("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, placar)
	local function linha(ordem, nomeIcone, largura, cores)
		local f = novo("Frame", { LayoutOrder = ordem, Size = UDim2.fromOffset(largura, 50), BackgroundTransparency = 1 }, placar)
		icone(f, nomeIcone, { Size = UDim2.fromOffset(50, 50) })
		local t = texto(f, { Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -58, 1, 0), TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left })
		if cores then
			degrade(t, cores)
		end
		return t, f
	end
	local linhaMoedas
	ui.moedas, linhaMoedas = linha(3, "moeda", 230, { Color3.fromRGB(255, 245, 170), Color3.fromRGB(255, 190, 40) })
	ui.sequencia = linha(1, "fogo", 230)
	local linhaAura
	ui.aura, linhaAura = linha(2, "estrela", 330)
	ui.aura.Size = UDim2.new(1, -58, 0, 28)
	ui.aura.TextSize = 24
	local trilho = novo("Frame", { Position = UDim2.fromOffset(60, 31), Size = UDim2.new(1, -66, 0, 9), BackgroundColor3 = ESTILO.contorno }, linhaAura)
	canto(trilho, 5)
	borda(trilho, 2)
	ui.auraBarra = novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(110, 225, 255), BorderSizePixel = 0 }, trilho)
	canto(ui.auraBarra, 5)
	ui.auraMeta = texto(linhaAura, { Position = UDim2.fromOffset(60, 42), Size = UDim2.new(1, -60, 0, 22), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left })
	linhaAura.Size = UDim2.fromOffset(330, 66)

	-- o numero de moedas sobe contando e o icone da um pulinho
	local pulo = novo("UIScale", {}, linhaMoedas.Icone)
	local function pular()
		pulo.Scale = 1.3
		TweenService:Create(pulo, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	local contador = novo("NumberValue", { Name = "MoedasMostradas", Value = -1 }, gui)
	local alvoMoedas = nil
	contador.Changed:Connect(function(v) ui.moedas.Text = Interface.curto(v) end)
	function ui.atualizarPlacar(moedas, nivel, sequencia)
		if alvoMoedas == nil then
			contador.Value = moedas
		elseif alvoMoedas ~= moedas then
			TweenService:Create(contador, TweenInfo.new(0.6), { Value = moedas }):Play()
			if moedas > alvoMoedas then
				pular()
			end
		end
		alvoMoedas = moedas
		ui.sequencia.Text = `{sequencia}x`
		local aura = Config.Auras[nivel]
		ui.aura.Text, ui.aura.TextColor3, ui.auraBarra.BackgroundColor3 = aura.nome, aura.cor, aura.cor
	end

	-- menu da esquerda ---------------------------------------------------
	local menu = area({ Name = "Menu", Size = UDim2.fromOffset(294, 200) })
	novo("UIGridLayout", { CellSize = UDim2.fromOffset(94, 96), CellPadding = UDim2.fromOffset(4, 6), SortOrder = Enum.SortOrder.LayoutOrder }, menu)
	local botoesMenu = {}
	for i, m in MENU do
		local b = novo("TextButton", { Name = m.id, LayoutOrder = i, Text = "", BackgroundTransparency = 1, AutoButtonColor = false }, menu)
		local corpo = novo("Frame", { Name = "Corpo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, b)
		local lugar = { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(76, 76) }
		if m.craque then
			retrato(corpo, Modelos.craque(m.craque, 1), Vector3.new(0, 2.2, 0), 9.2, lugar)
		else
			icone(corpo, m.icone, lugar)
		end
		texto(corpo, { Name = "Nome", Text = m.nome, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 6, 0, 26), TextSize = 19 })
		animar(b, corpo)
		botoesMenu[m.id] = b
	end
	ui.album = botoesMenu.album
	local alerta = novo("Frame", { Name = "Alerta", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(80, 12), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(255, 60, 75), Visible = false, ZIndex = 3 }, botoesMenu.melhorias.Corpo)
	canto(alerta, 14)
	borda(alerta, 3)
	texto(alerta, { Text = "!", TextSize = 20 })
	local dicaMenu = novo("ImageLabel", { Name = "DicaControle", BackgroundTransparency = 1, Size = UDim2.fromOffset(44, 44), Visible = false }, gui)
	local escalaDica = novo("UIScale", {}, dicaMenu)
	table.insert(escalas, escalaDica)

	-- baixo: barra de forca e botao de chute -------------------------------
	local baixo = area({ Name = "Chute", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(440, 150) })
	ui.barra = novo("Frame", { Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(440, 38), BackgroundColor3 = BRANCO, Visible = false }, baixo)
	canto(ui.barra, 12)
	borda(ui.barra, 4)
	novo("UIGradient", { Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(235, 65, 75)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 185, 60)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 130, 60)),
	}) }, ui.barra)
	local zona = novo("Frame", {
		Position = UDim2.fromScale(Config.PerfeitoMin, 0), Size = UDim2.fromScale(Config.PerfeitoMax - Config.PerfeitoMin, 1),
		BackgroundColor3 = Color3.fromRGB(60, 235, 110), BorderSizePixel = 0,
	}, ui.barra)
	borda(zona, 2, BRANCO)
	ui.ponteiro = novo("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 10, 1, 18), BackgroundColor3 = BRANCO, ZIndex = 3 }, ui.barra)
	canto(ui.ponteiro, 5)
	borda(ui.ponteiro, 3)
	local rotuloChute, faceChute
	ui.chutar, rotuloChute, faceChute = botao(baixo, { Name = "Chutar", Position = UDim2.fromOffset(40, 70), Size = UDim2.fromOffset(360, 80), Selectable = false }, Color3.fromRGB(30, 165, 235), 25)
	rotuloChute.Position, rotuloChute.Size = UDim2.fromOffset(74, 0), UDim2.new(1, -84, 1, 0)
	retrato(faceChute, Modelos.bola(1, false), Vector3.zero, 5.4, { Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(64, 64) })

	-- direcao no voo (toque e mouse) ----------------------------------------
	ui.setas = area({ Name = "Setas", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(500, 100) })
	ui.setas.Visible = false
	local azul = Color3.fromRGB(30, 165, 235)
	ui.esquerda = botao(ui.setas, { Size = UDim2.fromOffset(130, 100), Text = "<", Selectable = false }, azul, 60)
	ui.direita = botao(ui.setas, { Position = UDim2.fromOffset(370, 0), Size = UDim2.fromOffset(130, 100), Text = ">", Selectable = false }, azul, 60)
	ui.dica = texto(ui.setas, { Position = UDim2.fromOffset(136, 0), Size = UDim2.fromOffset(228, 100), TextSize = 21, TextWrapped = true, Text = "Passe pelos anéis e desvie do goleiro!" })

	-- mensagens grandes --------------------------------------------------
	local centro = area({ Name = "Mensagens", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromOffset(900, 170) })
	ui.titulo = texto(centro, { Size = UDim2.fromOffset(900, 95), TextSize = 78, Visible = false, FontFace = FONTE_TITULO })
	ui.tituloEscala = novo("UIScale", {}, ui.titulo)
	ui.sub = texto(centro, { Position = UDim2.fromOffset(0, 98), Size = UDim2.fromOffset(900, 70), TextSize = 28, Visible = false })
	-- selo da raridade enquanto o ovo treme
	local suspense = texto(centro, { Position = UDim2.fromOffset(0, -40), Size = UDim2.fromOffset(900, 90), TextSize = 60, FontFace = FONTE_TITULO, Visible = false })
	local suspenseEscala = novo("UIScale", {}, suspense)
	function ui.suspense(t, cor)
		suspense.Visible = t ~= nil
		if t then
			suspense.Text, suspense.TextColor3 = t, cor
			suspenseEscala.Scale = 1.4
			TweenService:Create(suspenseEscala, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	function ui.cinema(ligado)
		for _, t in tarjas do
			TweenService:Create(t, TweenInfo.new(0.35), { Size = UDim2.fromScale(1, if ligado then 0.09 else 0) }):Play()
		end
		placar.Visible = not ligado
	end
	function ui.confete(cores, quantos)
		if calmo then
			return
		end
		for i = 1, quantos do
			local lado = i % 2
			local f = novo("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(lado, 0.75), Size = UDim2.fromOffset(math.random(9, 16), math.random(14, 24)),
				BackgroundColor3 = cores[math.random(#cores)], BorderSizePixel = 0, Rotation = math.random(0, 360),
			}, guiClarao)
			local x = if lado == 0 then math.random(3, 55) / 100 else math.random(45, 97) / 100
			local sobe, cai = math.random(55, 90) / 100, math.random(140, 240) / 100
			TweenService:Create(f, TweenInfo.new(sobe), { Position = UDim2.fromScale(x, math.random(2, 45) / 100), Rotation = math.random(-400, 400) }):Play()
			task.delay(sobe, function()
				TweenService:Create(f, TweenInfo.new(cai, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(x, 1.08), Rotation = math.random(-900, 900) }):Play()
				task.delay(cai, f.Destroy, f)
			end)
		end
	end
	-- moedas saem do meio da tela e voam para o placar
	function ui.voarMoedas(quantas)
		for i = 1, math.min(quantas, 14) do
			task.delay(i * 0.045, function()
				local m = icone(gui, "moeda", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), ZIndex = 6 })
				TweenService:Create(m, TweenInfo.new(0.28), { Position = UDim2.new(0.5, math.random(-170, 170), 0.5, math.random(-110, 110)) }):Play()
				task.wait(0.3)
				local alvo = linhaMoedas.Icone.AbsolutePosition + linhaMoedas.Icone.AbsoluteSize / 2 - gui.AbsolutePosition
				TweenService:Create(m, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(alvo.X, alvo.Y), Size = UDim2.fromOffset(22, 22) }):Play()
				task.wait(0.46)
				m:Destroy()
				pular()
			end)
		end
	end
	local faixaArea = area({ Name = "Avisos", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(700, 46) })
	ui.faixa = novo("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = ESTILO.contorno, BackgroundTransparency = 0.1, FontFace = FONTE, TextSize = 22, TextColor3 = Color3.fromRGB(255, 220, 90), Visible = false,
	}, faixaArea)
	novo("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, ui.faixa)
	canto(ui.faixa, 14)

	-- janelas ------------------------------------------------------------
	local janelas = {} -- id -> { area, fechar }
	local escalasJanela = {}
	local function janela(id, titulo, nomeIcone, cores)
		local f = novo("Frame", { Name = "Janela_" .. id, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false, Active = true, ZIndex = 10 }, gui)
		table.insert(escalasJanela, { area = f, escala = novo("UIScale", {}, f) })
		local corpo = placa(f, CORES.campo, { Name = "Fundo", Size = UDim2.fromScale(1, 1), Active = true }, 0.85)
		canto(corpo, 16)
		borda(corpo, 5)
		local topo = placa(corpo, cores, { Name = "Topo", Size = UDim2.new(1, 0, 0, 66) }, 0.6)
		canto(topo, 16)
		borda(topo, 4)
		icone(topo, nomeIcone, { Position = UDim2.fromOffset(12, -8), Size = UDim2.fromOffset(78, 78) })
		local t = texto(topo, { Position = UDim2.fromOffset(100, 0), Size = UDim2.new(1, -180, 1, 0), TextSize = 30, Text = titulo, TextXAlignment = Enum.TextXAlignment.Left })
		local fechar, rotulo, face = botao(topo, { Name = "Fechar", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(66, 60) }, Color3.fromRGB(230, 45, 70), 24)
		rotulo.Visible = false
		icone(face, "fechar", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(34, 34) })
		local conteudo = novo("ScrollingFrame", {
			Name = "Conteudo", Position = UDim2.fromOffset(16, 78), Size = UDim2.new(1, -24, 1, -90), BackgroundTransparency = 1, BorderSizePixel = 0, Selectable = false,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = BRANCO,
		}, corpo)
		novo("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, conteudo)
		novo("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 12), PaddingLeft = UDim.new(0, 4) }, conteudo)
		janelas[id] = { area = f, fechar = fechar }
		return f, conteudo, t, fechar
	end

	-- craques
	local conteudo
	ui.painel, conteudo, ui.painelTitulo, ui.fechar = janela("album", "", "trofeu", CORES.roxo)
	local grade = novo("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, conteudo)
	novo("UIGridLayout", { CellSize = UDim2.fromOffset(172, 164), CellPadding = UDim2.fromOffset(10, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, grade)
	ui.cartas = {}
	for i, c in Config.Craques do
		local r = Config.Raridades[c.raridade]
		local carta, fundo = placa(grade, { r.cor:Lerp(BRANCO, 0.2), r.cor:Lerp(PRETO, 0.55) }, { Name = c.id, LayoutOrder = i, AutoButtonColor = false }, 0.75, "ImageButton")
		canto(carta, 12)
		local traco = borda(carta, 4)
		local foto = retrato(carta, Modelos.craque(c.id, 1), Vector3.new(0, 2.1, 0), 8.6, { Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 104) })
		local quantos = texto(carta, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(60, 26), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right })
		local usando = texto(carta, { Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(110, 24), TextSize = 17, Text = "EM CAMPO", TextColor3 = Color3.fromRGB(120, 255, 150), TextXAlignment = Enum.TextXAlignment.Left, Visible = false })
		local nome = texto(carta, { Position = UDim2.fromOffset(4, 104), Size = UDim2.new(1, -8, 0, 28), TextSize = 18 })
		texto(carta, { Position = UDim2.fromOffset(4, 132), Size = UDim2.new(1, -8, 0, 24), TextSize = 17, TextColor3 = r.cor:Lerp(BRANCO, 0.25), Text = r.nome })
		-- quem ainda nao saiu aparece so como silhueta
		local function mostrar(q, equipado)
			local tem = q > 0
			nome.Text = if tem then c.nome else "???"
			quantos.Text = if q > 1 then `x{q}` else ""
			usando.Visible = equipado
			traco.Color = if equipado then Color3.fromRGB(60, 225, 110) else ESTILO.contorno
			foto.ImageColor3 = if tem then BRANCO else PRETO
			fundo.Color = if tem then ColorSequence.new(r.cor:Lerp(BRANCO, 0.2), r.cor:Lerp(PRETO, 0.55)) else ColorSequence.new(CORES.carta[1], CORES.carta[2])
		end
		mostrar(0, false)
		animar(carta)
		ui.cartas[c.id] = { carta = carta, mostrar = mostrar }
	end
	function ui.abrirPainel(sim)
		ui.painel.Visible = sim
	end
	ui.chances = texto(conteudo, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 19, TextWrapped = true, RichText = true })

	-- sorte
	local _, melhorias = janela("melhorias", "MELHORIAS", "trevo", CORES.verde)
	local cartao = placa(melhorias, CORES.carta, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 230) }, 0.85)
	canto(cartao, 14)
	borda(cartao, 4)
	icone(cartao, "trevo", { Position = UDim2.fromOffset(20, 20), Size = UDim2.fromOffset(110, 110) })
	texto(cartao, { Position = UDim2.fromOffset(146, 20), Size = UDim2.new(1, -160, 0, 110), TextSize = 24, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		Text = "Mais sorte aumenta a chance de cada gol revelar um craque raro." })
	ui.sorte = botao(cartao, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(400, 78) }, Color3.fromRGB(40, 185, 75), 24)
	function ui.podeMelhorar(sim)
		alerta.Visible = sim
		ui.sorte.BackgroundColor3 = if sim then Color3.fromRGB(40, 185, 75) else Color3.fromRGB(95, 100, 125)
	end

	-- ajuda e telas que ainda nao existem
	local function aviso(id, titulo, nomeIcone, cores, mensagem)
		local _, c = janela(id, titulo, nomeIcone, cores)
		icone(c, nomeIcone, { LayoutOrder = 1, Size = UDim2.fromOffset(120, 120) })
		texto(c, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 25, TextWrapped = true, Text = mensagem })
	end
	aviso("ajuda", "COMO JOGAR", "interrogacao", CORES.vermelho, table.concat(COMO_JOGAR, "\n\n"))
	aviso("loja", "LOJA", "sacola", CORES.vermelho, "EM BREVE\n\nA loja ainda não foi criada.")
	aviso("presentes", "PRESENTES", "presente", CORES.dourado, "EM BREVE\n\nOs presentes ainda não foram criados.")
	aviso("ajustes", "AJUSTES", "engrenagem", CORES.cinza, "EM BREVE\n\nOs ajustes ainda não foram criados.")

	-- controle: seta para cima entra no menu, B fecha a janela ------------------
	local function atalho(nome, tecla, prioridade)
		local contexto = novo("InputContext", { Name = nome, Priority = prioridade, Enabled = false }, gui)
		local acao = novo("InputAction", { Name = "Acao", Type = Enum.InputActionType.Bool }, contexto)
		novo("InputBinding", { Name = "Controle", KeyCode = tecla }, acao)
		return contexto, acao
	end
	local ctxMenu, acaoMenu = atalho("ContextoMenu", Enum.KeyCode.DPadUp, 1000)
	local ctxFechar, acaoFechar = atalho("ContextoFechar", Enum.KeyCode.ButtonB, 2000)
	ctxFechar.Sink = true
	dicaMenu.Image = UserInputService:GetImageForKeyCode(Enum.KeyCode.DPadUp)

	local function noControle()
		return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad or GuiService:IsTenFootInterface()
	end
	local function janelaAberta()
		for id, j in janelas do
			if j.area.Visible then
				return id
			end
		end
		return nil
	end
	local function atualizarVisivel()
		local aberta = janelaAberta()
		-- ao carregar o chute, no voo e na revelacao a tela fica livre
		menu.Visible = ui.chutar.Visible and not ui.barra.Visible and aberta == nil
		baixo.Visible = aberta == nil
		linhaAura.Visible = aberta == nil -- a janela cobriria metade dela
		dicaMenu.Visible = menu.Visible and noControle()
		ctxMenu.Enabled = menu.Visible
		ctxFechar.Enabled = aberta ~= nil or (GuiService.SelectedObject ~= nil and GuiService.SelectedObject:IsDescendantOf(gui))
	end
	for id, j in janelas do
		local botaoDono = botoesMenu[id]
		j.area:GetPropertyChangedSignal("Visible"):Connect(function()
			if j.area.Visible then
				for outroId, outro in janelas do
					if outroId ~= id then
						outro.area.Visible = false
					end
				end
			end
			atualizarVisivel()
			if noControle() then
				GuiService.SelectedObject = if j.area.Visible then j.fechar elseif menu.Visible and janelaAberta() == nil then botaoDono else GuiService.SelectedObject
			end
		end)
		-- o album ja e aberto e fechado pelo Cliente
		if id ~= "album" then
			botaoDono.Activated:Connect(function() j.area.Visible = true end)
			j.fechar.Activated:Connect(function() j.area.Visible = false end)
		end
	end
	acaoMenu.Pressed:Connect(function()
		if GuiService.SelectedObject == nil then
			GuiService.SelectedObject = botoesMenu[MENU[1].id]
		end
	end)
	acaoFechar.Pressed:Connect(function()
		local aberta = janelaAberta()
		if aberta then
			janelas[aberta].area.Visible = false
		else
			GuiService.SelectedObject = nil
		end
	end)
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(atualizarVisivel)
	ui.chutar:GetPropertyChangedSignal("Visible"):Connect(atualizarVisivel)
	ui.barra:GetPropertyChangedSignal("Visible"):Connect(atualizarVisivel)
	ui.setas:GetPropertyChangedSignal("Visible"):Connect(function()
		if ui.setas.Visible then -- comecou o voo
			local aberta = janelaAberta()
			if aberta then
				janelas[aberta].area.Visible = false
			end
			GuiService.SelectedObject = nil
		end
	end)

	-- tamanho e lugar de cada parte em celular, PC e console ----------------------
	local function ajustar()
		local tela = gui.AbsoluteSize
		if tela.X < 1 or tela.Y < 1 then
			return
		end
		-- tela de toque pequena fica sempre no arranjo de celular, mesmo antes do primeiro toque
		local toque = UserInputService.PreferredInput == Enum.PreferredInput.Touch or (UserInputService.TouchEnabled and tela.Y < ESTILO.alturaCelular)
		local tv = GuiService:IsTenFootInterface()
		local s = math.clamp(math.min(tela.X / ESTILO.telaBase.X, tela.Y / ESTILO.telaBase.Y), if toque then ESTILO.escalaMinimaToque else ESTILO.escalaMinima, ESTILO.escalaMaxima)
		for _, e in escalas do
			e.Scale = s
		end
		local mx = if tv then tela.X * ESTILO.margemTV else ESTILO.margem
		local my = if tv then tela.Y * ESTILO.margemTV else ESTILO.margem

		if toque then
			-- o canto de baixo fica livre para o analogico e o pulo
			placar.AnchorPoint, placar.Position, placar.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 2), UDim2.fromOffset(810, 66)
			listaPlacar.FillDirection, listaPlacar.HorizontalAlignment = Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center
			menu.AnchorPoint, menu.Position = Vector2.zero, UDim2.fromOffset(mx, 66 * s + 8)
		else
			placar.AnchorPoint, placar.Position, placar.Size = Vector2.new(0, 1), UDim2.new(0, mx, 1, -my), UDim2.fromOffset(330, 178)
			listaPlacar.FillDirection, listaPlacar.HorizontalAlignment = Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Left
			menu.AnchorPoint, menu.Position = Vector2.new(0, 0.5), UDim2.new(0, mx, 0.42, 0)
		end
		dicaMenu.AnchorPoint, dicaMenu.Position = Vector2.new(0, 1), menu.Position - UDim2.fromOffset(0, 104 * s)
		baixo.Position = UDim2.new(0.5, 0, 1, -my)
		ui.setas.Position = UDim2.new(0.5, 0, 1, -my)
		faixaArea.Position = UDim2.new(0.5, 0, 0, if toque then 66 * s + 8 else my)

		-- a janela usa toda a altura que tiver e rola o que nao couber
		local sj = math.min(if toque then math.max(s, 0.78) else s, (tela.X - 16) / ESTILO.janela.X)
		for _, j in escalasJanela do
			j.escala.Scale = sj
			j.area.Size = UDim2.fromOffset(ESTILO.janela.X, math.min(ESTILO.janela.Y, (tela.Y - 20) / sj))
		end
		atualizarVisivel()
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ajustar)
	ajustar()

	local versaoTitulo, versaoFaixa = 0, 0
	function ui.mostrarTitulo(t, sub, cor, duracao)
		versaoTitulo += 1
		local v = versaoTitulo
		ui.titulo.Text, ui.titulo.TextColor3, ui.titulo.Visible = t, cor, true
		ui.sub.Text, ui.sub.Visible = sub or "", sub ~= nil
		ui.tituloEscala.Scale = 0.3
		TweenService:Create(ui.tituloEscala, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(duracao, function()
			if v == versaoTitulo then
				ui.titulo.Visible, ui.sub.Visible = false, false
			end
		end)
	end
	function ui.mostrarFaixa(t, cor)
		versaoFaixa += 1
		local v = versaoFaixa
		ui.faixa.Text, ui.faixa.TextColor3, ui.faixa.Visible = t, cor or Color3.fromRGB(255, 220, 90), true
		task.delay(3.5, function()
			if v == versaoFaixa then
				ui.faixa.Visible = false
			end
		end)
	end
	return ui
end

return Interface
