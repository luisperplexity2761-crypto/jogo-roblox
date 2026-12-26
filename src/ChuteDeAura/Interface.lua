-- Monta a tela do jogo e devolve as pecas que o Cliente usa.
-- Visual inspirado no UI Pack da UIverse (icones de @gvesster). Numeros e cores ficam em ESTILO, ICONES e MENU.
-- Ligacao com a tela das areas (ClienteAreas), dentro de PlayerGui.ChuteDeAura:
--   AbrirAreas e IrAoCampo: BindableEvents dos botoes Areas e Campo.
--   atributo NasAreas = true: esconde o botao de chute a gol. atributo ListaAreas = true: esconde o menu.
--   atributo JanelaAberta: esta tela avisa que ha uma janela aberta.
--   Interface.botao, FONTE e fator(altura): mesmo visual e tamanho para outras telas.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Config = require(script.Parent.Config)
local Modelos = require(script.Parent.Modelos)
local Album = require(script.Parent.Album)
local V = require(script.Parent.ConfigVelocidade)
local TelaExtra = require(script.Parent.TelaExtra)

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
	fatorPC = 0.72, -- no PC tudo fica menor que no celular; aumente para crescer
	chuteira = "rbxassetid://97637811491916",
	janela = Vector2.new(780, 540),
	margem = 14,
	margemTV = 0.04, -- a TV pode cortar as bordas
	contorno = Color3.fromRGB(12, 12, 30),
}
-- posicao na folha de icones, contando a partir de 0
local ICONES = {
	presente = 0, engrenagem = 6, mapa = 7, casa = 31, estrela = 11, coroa = 12, interrogacao = 19, trevo = 20,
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
	{ id = "album", nome = "Craques", craque = "neymaravilha" },
	{ id = "areas", nome = "Áreas", icone = "mapa" },
	{ id = "campo", nome = "Campo", icone = "casa" },
	{ id = "premios", nome = "Prêmios", icone = "trofeu" },
	{ id = "time", nome = "Time", icone = "estrela" },
	{ id = "renascer", nome = "Renascer", icone = "coroa" },
	{ id = "eventos", nome = "Eventos", icone = "presente" },
	{ id = "ajustes", nome = "Ajustes", icone = "engrenagem" }, -- a ajuda abre por aqui
}
local COMO_JOGAR = {
	"1. Vá até o círculo no campo.",
	"2. Segure o botão de chute e solte na zona verde. No risco colorido, o gol é quase certo!",
	"3. No voo, guie a bola pelos anéis e desvie do goleiro.",
	"4. Cada gol revela um craque. Quanto mais sorte, mais raro!",
	"5. Goleiro mais forte que você sempre defende. Treine para passar dele!",
	"6. Junte moedas para abrir novas áreas.",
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
		BackgroundTransparency = 1, FontFace = FONTE, TextColor3 = BRANCO, TextSize = 22, Size = UDim2.fromScale(1, 1), Text = "", -- sem isto pisca "Label"
	}, pai)
	for k, v in props do
		t[k] = v
	end
	novo("UIStroke", { Color = ESTILO.contorno, Thickness = if t.TextSize >= 28 then 3.5 else 2.5, LineJoinMode = Enum.LineJoinMode.Round }, t)
	return t
end

local function icone(pai, nome, props)
	if nome == "moeda" then return TelaExtra.cedula(pai, props) end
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
	tamanhoTexto = tamanhoTexto or props.TextSize or 22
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

-- a tela das areas usa o mesmo botao, a mesma letra e o mesmo tamanho
Interface.botao, Interface.FONTE = botao, FONTE
local function modoToque(altura)
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch or (UserInputService.TouchEnabled and altura < ESTILO.alturaCelular)
end
function Interface.fator(altura)
	return if modoToque(altura) then 1.3 elseif GuiService:IsTenFootInterface() then 1 else ESTILO.fatorPC
end
Interface.modoToque = modoToque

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

	-- sequencia, poder, aura e moedas no topo ------------------------------------
	local placar = area({ Name = "Placar" })
	novo("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6), FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center }, placar)
	local function linha(ordem, nomeIcone, largura, cores)
		local f = novo("Frame", { LayoutOrder = ordem, Size = UDim2.fromOffset(largura, 50), BackgroundTransparency = 1 }, placar)
		if nomeIcone == "moeda" or ICONES[nomeIcone] then
			icone(f, nomeIcone, { Size = UDim2.fromOffset(50, 50) })
		else
			novo("ImageLabel", { Name = "Icone", BackgroundTransparency = 1, Image = nomeIcone, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromOffset(50, 50) }, f)
		end
		local t = texto(f, { Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -58, 1, 0), TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left })
		if cores then
			degrade(t, cores)
		end
		return t, f
	end
	local linhaMoedas
	ui.moedas, linhaMoedas = linha(4, "moeda", 170, CORES.verde)
	ui.sequencia = linha(1, "fogo", 130)
	local textoPoder, linhaPoder = linha(2, ESTILO.chuteira, 160)
	local linhaAura
	ui.aura, linhaAura = linha(3, "estrela", 330)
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
	local menu = area({ Name = "Menu", Size = UDim2.fromOffset(294, 304) })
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
	-- bolinha vermelha: ja da para comprar alguma coisa ali
	local function alertaEm(id)
		local a = novo("Frame", { Name = "Alerta", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(80, 12), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(255, 60, 75), Visible = false, ZIndex = 3 }, botoesMenu[id].Corpo)
		canto(a, 14)
		borda(a, 3)
		texto(a, { Text = "!", TextSize = 20 })
		return a
	end
	local alerta, alertaAreas = alertaEm("loja"), alertaEm("areas")
	-- quem cuida das areas escuta estes dois avisos
	local abrirAreas = novo("BindableEvent", { Name = "AbrirAreas" }, gui)
	local irAoCampo = novo("BindableEvent", { Name = "IrAoCampo" }, gui)
	botoesMenu.areas.Activated:Connect(function() abrirAreas:Fire() end)
	botoesMenu.campo.Activated:Connect(function() irAoCampo:Fire() end)
	local dicaMenu = novo("ImageLabel", { Name = "DicaControle", BackgroundTransparency = 1, Size = UDim2.fromOffset(44, 44), Visible = false }, gui)
	local escalaDica = novo("UIScale", {}, dicaMenu)
	table.insert(escalas, escalaDica)

	-- baixo: barra de forca e botao de chute -------------------------------
	local baixo = area({ Name = "Chute", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(440, 150) })
	ui.barra = novo("Frame", { Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(440, 38), BackgroundColor3 = BRANCO, Visible = false }, baixo)
	canto(ui.barra, 12)
	borda(ui.barra, 4)
	novo("UIGradient", { Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(235, 55, 70)), ColorSequenceKeypoint.new(Config.GreatMin - 0.02, Color3.fromRGB(235, 55, 70)),
		ColorSequenceKeypoint.new(Config.GreatMin, Color3.fromRGB(255, 215, 50)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 215, 50)),
	}) }, ui.barra)
	local zona = novo("Frame", {
		Position = UDim2.fromScale(Config.PerfeitoMin, 0), Size = UDim2.fromScale(Config.PerfeitoMax - Config.PerfeitoMin, 1),
		BackgroundColor3 = Color3.fromRGB(60, 235, 110), BorderSizePixel = 0,
	}, ui.barra)
	borda(zona, 2, BRANCO)
	local ARCO_IRIS = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 90)), ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 165, 45)), ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 240, 70)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(70, 230, 120)), ColorSequenceKeypoint.new(0.8, Color3.fromRGB(65, 165, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 90, 255)),
	})
	local risco = novo("Frame", {
		Name = "ArcoIris", Position = UDim2.new(Config.ArcoIrisMin, 0, 0, -5), Size = UDim2.new(Config.ArcoIrisMax - Config.ArcoIrisMin, 0, 1, 10),
		BackgroundColor3 = BRANCO, BorderSizePixel = 0, ZIndex = 2,
	}, ui.barra)
	borda(risco, 2, BRANCO)
	novo("UIGradient", { Rotation = 90, Color = ARCO_IRIS }, risco)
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
	local tituloArco = novo("UIGradient", { Color = ARCO_IRIS, Enabled = false }, ui.titulo)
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
		if ui.calmo then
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
	-- "toque para pular" na revelacao de craque repetido
	local pularArea = area({ Name = "Pular", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.88), Size = UDim2.fromOffset(400, 40) })
	local pularTexto = texto(pularArea, { TextSize = 24 })
	pularArea.Visible = false
	function ui.dicaPular(sim)
		local modo = UserInputService.PreferredInput
		pularTexto.Text = if modo == Enum.PreferredInput.Touch then "Toque para pular" elseif modo == Enum.PreferredInput.Gamepad then "[X] para pular" else "[E] para pular"
		pularArea.Visible = sim
	end
	local faixaArea = area({ Name = "Avisos", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(700, 46), ZIndex = 20 })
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

	require(script.Parent.Central).iniciar(janela,ui,botao,FONTE,CORES,botoesMenu)
	require(script.Parent.PremiosUI).iniciar(janela,botao,FONTE,CORES,alertaEm("premios"))
	-- craques
	local conteudo
	ui.painel, conteudo, ui.painelTitulo, ui.fechar = janela("album", "", "trofeu", CORES.roxo)
	-- o Album desenha so as cartas que aparecem: sao mais de 130 craques
	conteudo.Visible = false
	ui.painelTitulo.Size, ui.painelTitulo.TextSize = UDim2.new(1, -190, 0, 42), 26
	local seloNovo = novo("Frame", { Name = "SeloNovo", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -4), Size = UDim2.fromOffset(52, 24), BackgroundColor3 = Color3.fromRGB(255, 60, 75), Visible = false, ZIndex = 3 }, ui.album)
	canto(seloNovo, 8)
	borda(seloNovo, 2)
	texto(seloNovo, { Text = "NOVO", TextSize = 14, ZIndex = 3 })
	local album = Album.criar({
		novo = novo, texto = texto, canto = canto, borda = borda, placa = placa, botao = botao, icone = icone, animar = animar,
		contorno = ESTILO.contorno, cinza = CORES.carta,
	}, ui.painel.Fundo, ui.painel.Fundo.Topo, ui, function(tem) seloNovo.Visible = tem end)
	ui.painel:GetPropertyChangedSignal("Visible"):Connect(function() album.abrir(ui.painel.Visible) end)
	function ui.abrirPainel(sim)
		ui.painel.Visible = sim
	end

	-- cada linha tem icone, explicacao e um botao
	local VERDE, CINZA = Color3.fromRGB(40, 185, 75), Color3.fromRGB(95, 100, 125)
	local function opcao(pai, ordem, nomeIcone, mensagem)
		local cartao = placa(pai, CORES.carta, { LayoutOrder = ordem, Size = UDim2.new(1, -8, 0, 116) }, 0.85)
		canto(cartao, 14)
		borda(cartao, 4)
		icone(cartao, nomeIcone, { Position = UDim2.fromOffset(12, 13), Size = UDim2.fromOffset(90, 90) })
		local t = texto(cartao, { Position = UDim2.fromOffset(112, 8), Size = UDim2.new(1, -384, 1, -16), TextSize = 20, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = mensagem })
		local b = botao(cartao, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(248, 80) }, VERDE, 22)
		return b, t, cartao
	end

	-- loja: o que ja da para comprar com moedas
	local areaLoja, loja = janela("loja", "LOJA", "sacola", CORES.vermelho)
	ui.sorte = opcao(loja, 1, "trevo", "Mais sorte: cada gol tem mais chance de revelar um craque raro.")
	local botaoVelocidade, textoVelocidade = opcao(loja, 2, "fogo", "")
	local botaoProxima, textoProxima, cartaoProxima = opcao(loja, 3, "mapa", "")
	botaoProxima.Text = "VER ÁREAS"
	botaoProxima.Activated:Connect(function()
		areaLoja.Visible = false
		abrirAreas:Fire()
	end)

	-- chuteira: mais poder no treino. Quase nao tem fim, entao as moedas sempre servem para alguma coisa
	do
		local jogador = Players.LocalPlayer
		local botaoChuteira, textoChuteira, cartao = opcao(loja, 4, "estrela", "")
		cartao.Icone.Image, cartao.Icone.ImageRectSize, cartao.Icone.ImageRectOffset = ESTILO.chuteira, Vector2.zero, Vector2.zero
		local function atualizarChuteira()
			local nivel, moedas = jogador:GetAttribute("Chuteira") or 0, jogador:GetAttribute("Moedas") or 0
			local maxima = nivel >= Config.ChuteiraMaxima
			local agora = string.format("%.1f", Config.treinoChuteira(nivel))
			textoChuteira.Text = if maxima then `Chuteira nível máximo!\nTreino x{agora}` else `Chuteira nível {nivel}: mais poder no treino\nTreino x{agora} → x{string.format("%.1f", Config.treinoChuteira(nivel + 1))}`
			botaoChuteira.Text = if maxima then "NÍVEL MÁXIMO" else `NÍVEL {nivel + 1}\n💵 {TelaExtra.curto(Config.custoChuteira(nivel))}`
			botaoChuteira.BackgroundColor3 = if not maxima and moedas >= Config.custoChuteira(nivel) then VERDE else CINZA
		end
		for _, nome in { "Chuteira", "Moedas" } do
			jogador:GetAttributeChangedSignal(nome):Connect(atualizarChuteira)
		end
		atualizarChuteira()
		botaoChuteira.Activated:Connect(function()
			script.Parent.Remotos:WaitForChild("Extras"):FireServer("Chuteira")
		end)
		-- game passes: so aparecem quando tiverem id no modulo Passes
		for i, passe in require(script.Parent.Passes) do
			if passe.id > 0 then
				local b = opcao(loja, 4 + i, passe.icone, `{passe.nome}\n{passe.texto}`)
				local preco = nil -- o preco vem do Roblox, para nunca ficar diferente do real
				local function pintar()
					local tem = jogador:GetAttribute(passe.atributo) == true
					b.Text = if tem then "É SEU!" elseif preco then `COMPRAR\n{preco} Robux` else "COMPRAR"
					b.BackgroundColor3 = if tem then CINZA else VERDE
				end
				jogador:GetAttributeChangedSignal(passe.atributo):Connect(pintar)
				pintar()
				task.spawn(function()
					local ok, info = pcall(function()
						return game:GetService("MarketplaceService"):GetProductInfoAsync(passe.id, Enum.InfoType.GamePass)
					end)
					preco = if ok and info then info.PriceInRobux else nil
					pintar()
				end)
				b.Activated:Connect(function()
					if not jogador:GetAttribute(passe.atributo) then
						game:GetService("MarketplaceService"):PromptGamePassPurchase(jogador, passe.id)
					end
				end)
			end
		end
	end

	-- boost de velocidade: o servidor (Velocidade) confere as moedas e o nivel
	do
		local jogador = Players.LocalPlayer
		local function atualizarVelocidade()
			local nivel, moedas = jogador:GetAttribute("Velocidade") or 0, jogador:GetAttribute("Moedas") or 0
			local proximo = V.Niveis[nivel + 1]
			textoVelocidade.Text = if proximo then `Correr mais rápido: nível {nivel} de {#V.Niveis}\nVelocidade {V.velocidade(nivel)} → {proximo.velocidade}` else `Correr mais rápido: nível máximo!\nVelocidade {V.velocidade(nivel)}`
			botaoVelocidade.Text = if proximo then `NÍVEL {nivel + 1}\n💵 {TelaExtra.curto(proximo.preco)}` else "VELOCIDADE MÁXIMA"
			botaoVelocidade.BackgroundColor3 = if proximo and moedas >= proximo.preco then VERDE else CINZA
		end
		for _, nome in { "Velocidade", "Moedas" } do
			jogador:GetAttributeChangedSignal(nome):Connect(atualizarVelocidade)
		end
		atualizarVelocidade()
		botaoVelocidade.Activated:Connect(function()
			script.Parent.Remotos:WaitForChild("ComprarVelocidade"):FireServer()
		end)
	end

	-- ajustes: o servidor (Extras) guarda; "mudados" tem so o que o jogador escolheu
	local _, ajustes = janela("ajustes", "AJUSTES", "engrenagem", CORES.cinza)
	local mudados, aplicar = {}, {}
	local aplicando, enviando, carregou = true, false, false -- aplicando: a tela esta se montando, nada mudou de verdade
	local function enviarAjustes()
		if enviando or not carregou then
			return
		end
		enviando = true
		task.delay(1, function()
			enviando = false
			script.Parent.Remotos:WaitForChild("Extras"):FireServer("Ajustes", mudados)
		end)
	end
	local function guardarAjuste(nome, valor)
		if not aplicando then
			mudados[nome] = valor
			enviarAjustes()
		end
	end
	local function chave(ordem, nomeIcone, mensagem, ligado, mudar)
		local b = opcao(ajustes, ordem, nomeIcone, mensagem)
		local function pintar()
			b.Text = if ligado then "LIGADO" else "DESLIGADO"
			b.BackgroundColor3 = if ligado then VERDE else CINZA
		end
		b.Activated:Connect(function()
			ligado = not ligado
			pintar()
			mudar(ligado)
		end)
		pintar()
		return function(valor)
			ligado = valor
			pintar()
			mudar(ligado)
		end
	end
	local Sons = require(script.Parent:WaitForChild("SomEstadio"))
	local function volume(ordem, id, titulo, cor)
		local card = placa(ajustes, CORES.carta, { Name="Volume"..id, LayoutOrder=ordem, Size=UDim2.new(1,-8,0,84) }, .86)
		canto(card,14)
		borda(card,3)
		texto(card,{Position=UDim2.fromOffset(18,0),Size=UDim2.fromOffset(151,84),Text=titulo,TextSize=20,TextXAlignment=Enum.TextXAlignment.Left})
		local menos = botao(card,{Name="Menos",Position=UDim2.fromOffset(172,14),Size=UDim2.fromOffset(54,56),Text="-"},cor,27)
		local mais = botao(card,{Name="Mais",Position=UDim2.new(1,-153,0,14),Size=UDim2.fromOffset(54,56),Text="+"},cor,26)
		local valor=texto(card,{Name="Percentual",Position=UDim2.new(1,-98,0,0),Size=UDim2.fromOffset(94,84),TextSize=19})
		local alvo=novo("TextButton",{Name="Barra",Position=UDim2.fromOffset(247,10),Size=UDim2.new(1,-422,0,64),Text="",AutoButtonColor=false,BackgroundTransparency=1,Selectable=false},card)
		alvo:SetAttribute("SemClique",true)
		local trilho=novo("Frame",{Position=UDim2.fromOffset(0,24),Size=UDim2.new(1,0,0,16),BackgroundColor3=Color3.fromRGB(21,24,47),BorderSizePixel=0},alvo)
		canto(trilho,8)
		local cheio=novo("Frame",{BackgroundColor3=cor,BorderSizePixel=0},trilho)
		canto(cheio,8)
		local cursor=novo("Frame",{AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(28,28),BackgroundColor3=BRANCO,BorderSizePixel=0},trilho)
		canto(cursor,14)
		borda(cursor,3)
		local function mudar(n)
			n=math.clamp(math.round(n),0,100)
			Sons.ajustar(id,n)
			valor.Text=tostring(n).."%"
			cursor.Position=UDim2.fromScale(n/100,.5)
			cheio.Size=UDim2.fromScale(n/100,1)
			guardarAjuste(id,n)
		end
		aplicar[id]=mudar
		local function posicao(x)
			mudar((x-trilho.AbsolutePosition.X)*100/math.max(trilho.AbsoluteSize.X,1))
		end
		local arrasto
		alvo.InputBegan:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
				arrasto=input
				posicao(input.Position.X)
			end
		end)
		local mov=UserInputService.InputChanged:Connect(function(input)
			if arrasto and (input==arrasto or (arrasto.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement)) then
				posicao(input.Position.X)
			end
		end)
		local fim=UserInputService.InputEnded:Connect(function(input)
			if input==arrasto then arrasto=nil end
		end)
		alvo.Destroying:Connect(function() mov:Disconnect() fim:Disconnect() end)
		menos.Activated:Connect(function() mudar(Sons.volume(id)-5) end)
		mais.Activated:Connect(function() mudar(Sons.volume(id)+5) end)
		mudar(Sons.volume(id))
	end
	volume(1,"Geral","Volume geral",Color3.fromRGB(44,161,244))
	volume(2,"Musica","Música lo-fi",Color3.fromRGB(153,91,231))
	volume(3,"Efeitos","Efeitos",Color3.fromRGB(26,189,133))

	local calmoDe = chave(4, "fogo", "Confete e clarões fortes", not calmo, function(ligado)
		ui.calmo = not ligado
		guardarAjuste("calmo", not ligado)
	end)
	aplicar.calmo = function(v) calmoDe(not v) end
	ui.pularRepetidos = false
	aplicar.pularRepetidos = chave(5, "trevo", "Pular sozinho a revelação de craque repetido", false, function(ligado)
		ui.pularRepetidos = ligado
		guardarAjuste("pularRepetidos", ligado)
	end)
	local convitesDe = chave(6, "estrela", "Aceitar convites de troca", true, function(ligado) guardarAjuste("semConvites", not ligado) end)
	aplicar.semConvites = function(v) convitesDe(not v) end
	local botaoAjuda = opcao(ajustes, 7, "interrogacao", "Como jogar")
	botaoAjuda.Text = "ABRIR AJUDA"
	botaoAjuda.Activated:Connect(function() janelas.ajuda.area.Visible = true end)
	aplicando = false
	-- o que estava salvo chega quando o progresso carrega; o que ja foi mexido nesta tela vale mais
	local function receberAjustes()
		local bruto = Players.LocalPlayer:GetAttribute("Ajustes")
		if carregou or typeof(bruto) ~= "string" then
			return
		end
		local ok, salvos = pcall(function() return game:GetService("HttpService"):JSONDecode(bruto) end)
		carregou = true
		local mexeu = next(mudados) ~= nil
		aplicando = true
		for nome, valor in if ok and typeof(salvos) == "table" then salvos else {} do
			if mudados[nome] == nil and aplicar[nome] then
				mudados[nome] = valor
				aplicar[nome](valor)
			end
		end
		aplicando = false
		if mexeu then
			enviarAjustes()
		end
	end
	Players.LocalPlayer:GetAttributeChangedSignal("Ajustes"):Connect(receberAjustes)
	receberAjustes()

	-- poder e proxima area, quando o mapa tem areas
	local pastaAreas = game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAuraAreas", 5)
	local moduloAreas = pastaAreas and pastaAreas:WaitForChild("ConfigAreas", 5)
	if moduloAreas then
		local Areas = require(moduloAreas)
		local jogador = Players.LocalPlayer
		local function atualizarAreas()
			local moedas = jogador:GetAttribute("Moedas") or 0
			textoPoder.Text = Areas.curto(jogador:GetAttribute("Poder") or 1)
			local proxima = Areas.Areas[(jogador:GetAttribute("AreaMax") or 1) + 1]
			local pode = proxima ~= nil and moedas >= proxima.preco
			alertaAreas.Visible = pode
			botaoProxima.BackgroundColor3 = if pode then VERDE else CINZA
			textoProxima.Text = if proxima then `Próxima área: {proxima.nome}\n{Areas.curto(moedas)} de {Areas.curto(proxima.preco)} moedas` else "Você já abriu todas as áreas!"
		end
		for _, nome in { "Poder", "AreaMax", "Moedas" } do
			jogador:GetAttributeChangedSignal(nome):Connect(atualizarAreas)
		end
		atualizarAreas()
	else
		linhaPoder.Visible, cartaoProxima.Visible = false, false
		botoesMenu.areas.Visible, botoesMenu.campo.Visible = false, false
	end
	function ui.podeMelhorar(sim)
		alerta.Visible = sim
		ui.sorte.BackgroundColor3 = if sim then VERDE else CINZA
	end

	local _, ajuda = janela("ajuda", "COMO JOGAR", "interrogacao", CORES.azul)
	texto(ajuda, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 24, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = table.concat(COMO_JOGAR, "\n\n") })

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
		local livre = aberta == nil and not gui:GetAttribute("ListaAreas")
		menu.Visible = ui.chutar.Visible and not ui.barra.Visible and livre
		baixo.Visible = livre and not gui:GetAttribute("NasAreas") -- nas areas vale o botao de chutar ovo
		gui:SetAttribute("JanelaAberta", aberta ~= nil)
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
				GuiService.SelectedObject = if j.area.Visible then j.fechar elseif menu.Visible and janelaAberta() == nil then botaoDono or botoesMenu.ajustes else GuiService.SelectedObject
			end
		end)
		-- o album ja e aberto e fechado pelo Cliente
		if id ~= "album" then
			if botaoDono then -- a ajuda abre pelos ajustes
				botaoDono.Activated:Connect(function() j.area.Visible = true end)
			end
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
	gui:GetAttributeChangedSignal("NasAreas"):Connect(atualizarVisivel)
	gui:GetAttributeChangedSignal("ListaAreas"):Connect(atualizarVisivel)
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
		-- o arranjo e o mesmo em todo aparelho; so o tamanho e a margem mudam
		local toque = modoToque(tela.Y)
		local tv = GuiService:IsTenFootInterface()
		local base = math.min(tela.X / ESTILO.telaBase.X, tela.Y / ESTILO.telaBase.Y)
		local s = math.clamp(if toque or tv then base else base * ESTILO.fatorPC, if toque then ESTILO.escalaMinimaToque else ESTILO.escalaMinima, ESTILO.escalaMaxima)
		for _, e in escalas do
			e.Scale = s
		end
		local mx = if tv then tela.X * ESTILO.margemTV else ESTILO.margem
		local my = if tv then tela.Y * ESTILO.margemTV else ESTILO.margem

		-- placar no topo e menu logo abaixo: o canto de baixo fica livre para o analogico e o pulo
		local topo = if tv then my else 2
		local abaixo = topo + 66 * s + 8
		placar.AnchorPoint, placar.Position, placar.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, topo), UDim2.fromOffset(880, 66)
		local escalaMenu = menu:FindFirstChildOfClass("UIScale")
		if escalaMenu and toque then escalaMenu.Scale = math.min(s,math.max(0.41,(tela.Y-abaixo-85)/304)) end
		menu.Position = UDim2.fromOffset(mx, abaixo)
		dicaMenu.Position = UDim2.fromOffset(mx, abaixo + 310 * s)
		baixo.Position = UDim2.new(0.5, 0, 1, -my)
		ui.setas.Position = UDim2.new(0.5, 0, 1, -my)
		faixaArea.Position = UDim2.new(0.5, 0, 0, abaixo)

		-- a janela usa toda a altura que tiver e rola o que nao couber
		local sj = math.min(if toque then math.max(s, 0.78) elseif tv then s else base * 0.9, (tela.X - 16) / ESTILO.janela.X)
		for _, j in escalasJanela do
			j.escala.Scale = sj
			j.area.Size = UDim2.fromOffset(ESTILO.janela.X, math.min(ESTILO.janela.Y, (tela.Y - 20) / sj))
			if j.area == ui.painel then -- o album aproveita mais a tela
				local w, h = math.min(1080, (tela.X - 16) / sj), math.min(640, (tela.Y - 20) / sj)
				j.area.Size, ui.escalaJanela = UDim2.fromOffset(w, h), sj
				album.redimensionar(w, h)
			end
		end
		atualizarVisivel()
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ajustar)
	ajustar()

	local versaoTitulo, versaoFaixa = 0, 0
	function ui.mostrarTitulo(t, sub, cor, duracao) -- sem cor = arco-iris
		versaoTitulo += 1
		local v = versaoTitulo
		ui.titulo.Text, ui.titulo.TextColor3, ui.titulo.Visible = t, cor or BRANCO, true
		tituloArco.Enabled = cor == nil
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
