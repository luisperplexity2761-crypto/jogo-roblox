-- Monta a tela do jogo e devolve as pecas que o Cliente usa.
-- Visual inspirado no UI Pack da UIverse (icones de @gvesster). Numeros e cores ficam em ESTILO, ICONES e MENU.
-- Ligacao com a tela das areas (ClienteAreas), dentro de PlayerGui.ChuteDeAura:
--   AbrirAreas e IrAoCampo: BindableEvents dos botoes Areas e Campo.
--   atributo NasAreas = true: esconde o botao de chute a gol. atributo ListaAreas = true: esconde o menu.
--   atributo JanelaAberta: esta tela avisa que ha uma janela aberta.
--   AbrirAuras e atributo LojaAuras: ligacao com a loja de auras (StarterGui.LojaAuras).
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
local Kit = require(script.Parent.Kit)
local Passes = require(script.Parent.Passes)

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
local ICONES = Kit.ICONES
local CORES = Kit.CORES
-- abas do alto e blocos da esquerda, na ordem em que aparecem
local ABAS = {
	{ id = "passes", nome = "PASSES", icone = "coroa", cor = Color3.fromRGB(240, 150, 20) },
	{ id = "loja", nome = "LOJA", icone = "sacola", cor = Color3.fromRGB(214, 40, 58) },
	{ id = "auras", nome = "AURAS", icone = "cristal", cor = Color3.fromRGB(150, 70, 235) },
	{ id = "campo", nome = "CAMPO", icone = "casa", cor = Color3.fromRGB(80, 190, 45) },
	{ id = "areas", nome = "ÁREAS", icone = "bandeira", cor = Color3.fromRGB(250, 155, 10) },
}
local MENU = {
	{ id = "album", nome = "Craques", icone = "livro", cor = "azul", craque = "neymaravilha" },
	{ id = "time", nome = "Time", icone = "mochila", cor = "laranja" },
	{ id = "renascer", nome = "Renascer", icone = "renascer", cor = "rosa" },
	{ id = "premios", nome = "Prêmios", icone = "calendario", cor = "dourado" },
	{ id = "emotes", nome = "Emotes", icone = "rosto", cor = "limao" },
	{ id = "ajuda", nome = "Ajuda", icone = "interrogacao", cor = "aco" },
	{ id = "ajustes", nome = "Ajustes", icone = "engrenagem", cor = "cinza" },
}
local COMO_JOGAR = {
	"1. Vá até o círculo no campo.",
	"2. Segure o botão de chute e solte na zona verde. No risco colorido, o gol é quase certo!",
	"3. No voo, guie a bola pelos anéis e desvie do goleiro.",
	"4. Cada gol revela um craque. Quanto mais sorte, mais raro!",
	"5. Goleiro mais forte que você sempre defende. Treine para passar dele!",
	"6. Junte moedas para abrir novas áreas.",
	"7. Gols, missões e tempo de jogo dão cristais. Troque por auras no botão AURAS!",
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

local icone = Kit.icone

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

local animar, botao = Kit.animar, Kit.botao -- pecas do HUD Kit

-- a tela das areas usa o mesmo botao, a mesma letra e o mesmo tamanho
Interface.botao, Interface.FONTE = botao, FONTE
local function modoToque(altura)
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch or (UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad and UserInputService.TouchEnabled and altura < ESTILO.alturaCelular)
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

	-- sequencia, poder, cristais e moedas no topo ------------------------------------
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
	local linhaCristais
	ui.cristais, linhaCristais = linha(3, "cristal", 210)
	ui.cristais.Size = UDim2.new(1, -58, 0, 34)
	ui.auraNome = texto(linhaCristais, { Position = UDim2.fromOffset(60, 35), Size = UDim2.new(1, -60, 0, 22), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left }) -- aura em uso
	linhaCristais.Size = UDim2.fromOffset(210, 66)
	-- no PC e no console o dinheiro fica grande embaixo, como no kit; no celular ali fica o analogico, entao ele sobe
	local caixa = area({ Name = "Dinheiro", AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(380, 98) })
	local metaArea = texto(caixa, { Position = UDim2.fromOffset(4, 68), Size = UDim2.new(1, 0, 0, 26), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left })

	-- o numero de moedas sobe contando e o icone da um pulinho
	local pulo = novo("UIScale", {}, linhaMoedas.Icone)
	local function pular()
		pulo.Scale = 1.3
		TweenService:Create(pulo, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	local contador = novo("NumberValue", { Name = "MoedasMostradas", Value = -1 }, gui)
	local alvoMoedas = nil
	local function ganhou(n) -- "+X" sobe do contador
		if linhaMoedas.Parent ~= caixa then
			return
		end
		local t = texto(linhaMoedas, { Text = "+" .. Interface.curto(n), TextColor3 = Color3.fromRGB(150, 255, 120), TextSize = 28, Position = UDim2.fromOffset(72, -20), Size = UDim2.fromOffset(240, 32), TextXAlignment = Enum.TextXAlignment.Left })
		Kit.ir(t, 1.1, { Position = UDim2.fromOffset(72, -66), TextTransparency = 1 })
		Kit.ir(t:FindFirstChildOfClass("UIStroke"), 1.1, { Transparency = 1 })
		task.delay(1.1, t.Destroy, t)
	end
	contador.Changed:Connect(function(v) ui.moedas.Text = Interface.curto(v) end)
	function ui.atualizarPlacar(moedas, cristais, sequencia, aura)
		if alvoMoedas == nil then
			contador.Value = moedas
		elseif alvoMoedas ~= moedas then
			TweenService:Create(contador, TweenInfo.new(0.6), { Value = moedas }):Play()
			if moedas > alvoMoedas then
				pular()
				ganhou(moedas - alvoMoedas)
			end
		end
		alvoMoedas = moedas
		ui.sequencia.Text = `{sequencia}x`
		ui.cristais.Text = Interface.curto(cristais)
		ui.auraNome.Text, ui.auraNome.TextColor3 = if aura then aura.nome else "Sem aura", if aura then aura.cores[1]:Lerp(BRANCO, 0.25) else Color3.fromRGB(200, 205, 220)
	end

	-- menu da esquerda ---------------------------------------------------
	local menu = area({ Name = "Menu", Size = UDim2.fromOffset(212, 434) })
	novo("UIGridLayout", { CellSize = UDim2.fromOffset(100, 102), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder }, menu)
	local botoesMenu = {}
	for i, m in MENU do
		local b, _, face, im = Kit.ladrilho(menu, CORES[m.cor], { Name = m.id, LayoutOrder = i }, m.icone, m.nome)
		if m.craque then
			im.Visible = false
			retrato(face, Modelos.craque(m.craque, 1), Vector3.new(0, 2.2, 0), 9.2, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.78, 0.78) })
		end
		botoesMenu[m.id] = b
	end
	local abas = area({ Name = "Abas", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(916, 66) })
	novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, abas)
	for i, a in ABAS do
		local meio = a.id == "campo" -- a principal e um pouco maior
		botoesMenu[a.id] = Kit.botaoIcone(abas, { Name = a.id, LayoutOrder = i, Text = a.nome, Size = UDim2.fromOffset(if meio then 194 else 164, if meio then 64 else 56) }, a.cor, if meio then 28 else 24, a.icone)
	end
	Kit.etiqueta(botoesMenu.passes.Corpo, "TOP!", { Position = UDim2.fromOffset(-12, -9), Size = UDim2.fromOffset(50, 23), Rotation = -12, ZIndex = 3 })
	botoesMenu.emotes.Activated:Connect(function()
		local emotes = jogadorGui:FindFirstChild("EmoteMenu")
		local alternar = emotes and emotes:FindFirstChild("Toggle")
		if alternar then
			alternar:Fire()
		end
	end)
	ui.album = botoesMenu.album
	-- bolinha vermelha: ja da para comprar alguma coisa ali
	local function alertaEm(id)
		local a = novo("Frame", { Name = "Alerta", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(255, 60, 75), Visible = false, ZIndex = 3 }, botoesMenu[id].Corpo)
		canto(a, 14)
		borda(a, 3)
		texto(a, { Text = "!", TextSize = 20 })
		return a
	end
	local alerta, alertaAreas = alertaEm("loja"), alertaEm("areas")
	-- quem cuida das areas escuta estes dois avisos
	local abrirAreas = novo("BindableEvent", { Name = "AbrirAreas" }, gui)
	local irAoCampo = novo("BindableEvent", { Name = "IrAoCampo" }, gui)
	local abrirAuras = novo("BindableEvent", { Name = "AbrirAuras" }, gui) -- a loja de auras (StarterGui.LojaAuras) escuta
	botoesMenu.auras.Activated:Connect(function() abrirAuras:Fire() end)
	botoesMenu.areas.Activated:Connect(function() abrirAreas:Fire() end)
	botoesMenu.campo.Activated:Connect(function() irAoCampo:Fire() end)
	local dicaMenu = novo("ImageLabel", { Name = "DicaControle", BackgroundTransparency = 1, Size = UDim2.fromOffset(44, 44), Visible = false }, gui)
	local escalaDica = novo("UIScale", {}, dicaMenu)
	table.insert(escalas, escalaDica)

	-- atalhos das melhorias, com o preco embaixo: abrem a Loja
	local atalhosFora = false -- no celular ali fica o pulo
	local atalhos = area({ Name = "Melhorias", AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(300, 96) })
	novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, atalhos)
	do
		local jogador, precos = Players.LocalPlayer, {}
		for i, a in { { "Sorte", "trevo", "limao" }, { "Velocidade", "pocaoLaranja", "laranja" }, { "Chuteira", "subir", "azul", ESTILO.chuteira } } do
			local b = Kit.ladrilho(atalhos, CORES[a[3]], { Name = a[1], LayoutOrder = i, Size = UDim2.fromOffset(90, 94) }, a[2], "", { quantos = 4, letra = 16, imagem = a[4] })
			precos[a[1]] = b.Corpo.Nome
			b.Activated:Connect(function() gui.Janela_loja.Visible = true end)
		end
		local function atualizarPrecos()
			local moedas = jogador:GetAttribute("Moedas") or 0
			local sorte, chuteira = jogador:GetAttribute("Sorte") or 0, jogador:GetAttribute("Chuteira") or 0
			local velocidade = V.Niveis[(jogador:GetAttribute("Velocidade") or 0) + 1]
			for nome, custo in {
				Sorte = if sorte < Config.SorteMaxima then Config.custoSorte(sorte) else -1,
				Velocidade = if velocidade then velocidade.preco else -1,
				Chuteira = if chuteira < Config.ChuteiraMaxima then Config.custoChuteira(chuteira) else -1,
			} do
				precos[nome].Text = if custo < 0 then "MÁXIMO" else "💵" .. Interface.curto(custo)
				precos[nome].TextColor3 = if custo >= 0 and moedas >= custo then Color3.fromRGB(150, 255, 120) else BRANCO
			end
		end
		for _, nome in { "Moedas", "Sorte", "Velocidade", "Chuteira" } do
			jogador:GetAttributeChangedSignal(nome):Connect(atualizarPrecos)
		end
		atualizarPrecos()
	end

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
		gui:SetAttribute("Cinema",ligado)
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
	Kit.pilhaDeAvisos(faixaArea)
	Kit.camada = novo("Frame", { Name = "Estouros", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30 }, gui)

	-- janelas ------------------------------------------------------------
	local janelas = {} -- id -> { area, fechar }
	local escalasJanela = {}
	local function janela(id, titulo, nomeIcone, cores)
		local f = novo("Frame", { Name = "Janela_" .. id, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false, Active = true, ZIndex = 10 }, gui)
		table.insert(escalasJanela, { area = f, escala = novo("UIScale", {}, f) })
		local corpo, _, t, fechar = Kit.moldura(f, titulo, nomeIcone, cores)
		local conteudo = novo("ScrollingFrame", {
			Name = "Conteudo", Position = UDim2.fromOffset(16, 80), Size = UDim2.new(1, -26, 1, -94), BackgroundTransparency = 1, BorderSizePixel = 0, Selectable = false,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = BRANCO,
		}, corpo)
		novo("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, conteudo)
		novo("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 12), PaddingLeft = UDim.new(0, 4) }, conteudo)
		janelas[id] = { area = f, fechar = fechar }
		f:GetPropertyChangedSignal("Visible"):Connect(function()
			if f.Visible then
				Kit.entrar(conteudo)
			end
		end)
		return f, conteudo, t, fechar
	end

	require(script.Parent.Central).iniciar(janela,ui,botao,FONTE,CORES,botoesMenu)
	require(script.Parent.PremiosUI).iniciar(janela,botao,FONTE,CORES,alertaEm("premios"))
	-- craques
	local conteudo
	ui.painel, conteudo, ui.painelTitulo, ui.fechar = janela("album", "", "livro", CORES.azul)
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
	local alertaIndex = alertaEm("album")
	alertaIndex.Position = UDim2.fromOffset(6, 6) -- do outro lado do selo NOVO
	local index = require(script.Parent.IndexUI).criar(ui.painel.Fundo, ui.painel.Fundo.Topo, ui, alertaIndex)
	ui.painel:GetPropertyChangedSignal("Visible"):Connect(function()
		album.abrir(ui.painel.Visible)
		index.abrir(ui.painel.Visible)
	end)
	function ui.abrirPainel(sim)
		ui.painel.Visible = sim
	end

	local VERDE, CINZA, VERMELHO = Color3.fromRGB(40, 185, 75), Color3.fromRGB(95, 100, 125), Color3.fromRGB(214, 40, 58)
	-- linha dos ajustes: icone, explicacao e um botao
	local function opcao(pai, ordem, nomeIcone, mensagem)
		local cartao = Kit.placa(pai, CORES.carta, { LayoutOrder = ordem, Size = UDim2.new(1, -8, 0, 84) }, { studs = 0.85, raio = 10 })
		icone(cartao, nomeIcone, { Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(60, 60) })
		local t = texto(cartao, { Position = UDim2.fromOffset(90, 6), Size = UDim2.new(1, -300, 1, -12), TextSize = 20, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = mensagem })
		local b = botao(cartao, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(184, 56) }, VERDE, 21)
		return b, t, cartao
	end
	-- cartao da loja: icone flutuando nos raios, explicacao e botao com o preco
	local function produto(pai, ordem, nomeIcone, mensagem, cores)
		local cartao = Kit.placa(pai, cores, { LayoutOrder = ordem }, { studs = 0.6, borda = 4, anel = 3, raio = 10 })
		Kit.raios(cartao, 150, UDim2.new(0.5, 0, 0, 56))
		Kit.flutuar(icone(cartao, nomeIcone, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.fromOffset(98, 98) }))
		local t = texto(cartao, { Position = UDim2.fromOffset(8, 108), Size = UDim2.new(1, -16, 0, 68), TextSize = 16, TextWrapped = true, Text = mensagem })
		local b = botao(cartao, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 64) }, VERDE, 19)
		return b, t, cartao
	end
	local function gradeDeProdutos(pai, ordem, nome)
		Kit.secao(pai, ordem, nome)
		local g = novo("Frame", { Name = nome, LayoutOrder = ordem + 1, BackgroundTransparency = 1, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, pai)
		novo("UIGridLayout", { CellSize = UDim2.fromOffset(232, 260), CellPadding = UDim2.fromOffset(11, 11), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, g)
		return g
	end

	-- loja: o que ja da para comprar com moedas
	local areaLoja, loja = janela("loja", "LOJA", "sacola", CORES.vermelho)
	local melhorias = gradeDeProdutos(loja, 1, "MELHORIAS")
	ui.sorte = produto(melhorias, 1, "trevo", "Mais sorte: cada gol tem mais chance de revelar um craque raro.", CORES.limao)
	local botaoVelocidade, textoVelocidade = produto(melhorias, 2, "pocaoLaranja", "", CORES.laranja)
	Kit.secao(loja, 20, "PRÓXIMO CAMPO")
	local cartaoProxima, corProxima = Kit.placa(loja, CORES.azul, { Name = "Proxima", LayoutOrder = 21, Size = UDim2.new(1, -10, 0, 150) }, { studs = 0.55, borda = 4, anel = 3, raio = 10 })
	Kit.raios(cartaoProxima, 170, UDim2.fromOffset(84, 75))
	Kit.flutuar(icone(cartaoProxima, "mapa", { Position = UDim2.fromOffset(28, 18), Size = UDim2.fromOffset(114, 114) }))
	local textoProxima = texto(cartaoProxima, { Position = UDim2.fromOffset(166, 10), Size = UDim2.new(1, -180, 0, 66), TextSize = 23, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
	local barraProxima, contaProxima = Kit.barra(cartaoProxima, { Position = UDim2.fromOffset(166, 94), Size = UDim2.new(1, -404, 0, 34) }, CORES.limao)
	local botaoProxima = botao(cartaoProxima, { Name = "VerAreas", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.fromOffset(206, 56), Text = "VER ÁREAS" }, VERDE, 23)
	botaoProxima.Activated:Connect(function()
		areaLoja.Visible = false
		abrirAreas:Fire()
	end)

	-- chuteira: mais poder no treino. Quase nao tem fim, entao as moedas sempre servem para alguma coisa
	do
		local jogador = Players.LocalPlayer
		local botaoChuteira, textoChuteira, cartao = produto(melhorias, 3, "subir", "", CORES.azul)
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
	end

	-- game passes: a lista esta no modulo Passes. Sem numero (id = 0) so aparece no Studio, para testar
	do
		local jogador, Marketplace = Players.LocalPlayer, game:GetService("MarketplaceService")
		local estudio = game:GetService("RunService"):IsStudio()
		local ROXO, AZUL = Color3.fromRGB(150, 70, 235), Color3.fromRGB(30, 125, 235)
		local areaPasses, passes = janela("passes", "PASSES", "coroa", CORES.dourado)
		local aviso = Kit.placa(passes, CORES.carta, { Name = "Aviso", LayoutOrder = 1, Size = UDim2.new(1, -10, 0, 74) }, { studs = 0.85, raio = 10 })
		texto(aviso, { Position = UDim2.fromOffset(16, 4), Size = UDim2.new(1, -240, 1, -8), TextSize = 18, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = "Compre uma vez, é seu para sempre. Passes de sorte e força mudam as suas chances." })
		local verChances = botao(aviso, { Name = "VerChances", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(200, 52), Text = "VER CHANCES" }, AZUL, 20)
		verChances.Activated:Connect(function() ui.abrirPainel(true) end)
		require(script.Parent.BoostsUI).naLoja(passes, 2, gradeDeProdutos, produto, CORES)
		local grade = gradeDeProdutos(passes, 4, "VANTAGENS PARA SEMPRE")
		for i, passe in Passes.Lista do
			if passe.id == 0 and not estudio then
				continue
			end
			local b, _, cartao = produto(grade, i, passe.icone, `{passe.nome}\n{passe.texto}`, CORES[passe.cor])
			cartao.Name = passe.atributo
			if passe.bonecos then -- tres craques lado a lado no lugar do icone
				cartao.Icone.Visible = false
				local grupo = novo("Model", {}, nil)
				for lugar, id in passe.bonecos do
					local boneco = Modelos.craque(id, 1)
					boneco:PivotTo(CFrame.new(({ 2.9, 0.5, -2.9 })[lugar], 0, ({ 1.4, -1.2, -0.2 })[lugar]) * boneco:GetPivot())
					boneco.Parent = grupo
				end
				Kit.flutuar(retrato(cartao, grupo, Vector3.new(0, 2.5, 0), 12.5, { Name = "Bonecos", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.fromOffset(210, 106) }))
			end
			local preco = nil -- o preco vem do Roblox, para nunca ficar diferente do real
			local function pintar()
				local tem = Passes.tem(jogador, passe.atributo)
				if tem and passe.alternar then
					local ligado = Passes.ativo(jogador, passe.atributo)
					b.Text, b.BackgroundColor3 = if ligado then "LIGADO" else "DESLIGADO", if ligado then AZUL else VERMELHO
				elseif tem then
					b.Text, b.BackgroundColor3 = "É SEU!", CINZA
				elseif passe.id == 0 then
					b.Text, b.BackgroundColor3 = `TESTAR\n({passe.preco} Robux)`, ROXO
				elseif passe.sorte and jogador:GetAttribute("SorteLiberada") ~= true then
					b.Text, b.BackgroundColor3 = "INDISPONÍVEL\nNA SUA REGIÃO", CINZA
				else
					b.Text, b.BackgroundColor3 = if preco then `COMPRAR\n{preco} Robux` else "COMPRAR", VERDE
				end
			end
			for _, nome in { passe.atributo, passe.atributo .. "Off", "SorteLiberada" } do
				jogador:GetAttributeChangedSignal(nome):Connect(pintar)
			end
			pintar()
			if passe.id > 0 then
				task.spawn(function()
					local ok, info = pcall(function()
						return Marketplace:GetProductInfoAsync(passe.id, Enum.InfoType.GamePass)
					end)
					preco = if ok and info then info.PriceInRobux else nil
					pintar()
				end)
			end
			b.Activated:Connect(function()
				if Passes.tem(jogador, passe.atributo) or passe.id == 0 then
					script.Parent.Remotos:WaitForChild("Extras"):FireServer("Passe", passe.atributo) -- liga/desliga (ou testa no Studio)
				elseif not passe.sorte or jogador:GetAttribute("SorteLiberada") == true then
					Marketplace:PromptGamePassPurchase(jogador, passe.id)
				end
			end)
		end
		areaPasses.Name = "Janela_passes"
	end
	-- boosts da tela de treino: quem abre e o botao da cadeira (ClienteCadeiras)
	require(script.Parent.BoostsUI).iniciar(janela, gradeDeProdutos, produto, CORES, function() ui.abrirPainel(true) end)

	require(script.Parent.FusaoUI).iniciar(janela, ui, CORES) -- maquina de fusao: abre pelo prompt da maquina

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
			b.BackgroundColor3 = if ligado then VERDE else VERMELHO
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

	do -- idioma: cada toque passa para o proximo
		local Tradutor = require(script.Parent:WaitForChild("Tradutor"))
		Tradutor.iniciar()
		local b = opcao(ajustes, 0, "interrogacao", "Idioma")
		local function pintar()
			b.Text = Tradutor.NOMES[Tradutor.idioma()]
		end
		b.Activated:Connect(function()
			local i = table.find(Tradutor.ORDEM, Tradutor.idioma()) or 1
			local lingua = Tradutor.ORDEM[i % #Tradutor.ORDEM + 1]
			Tradutor.definir(lingua)
			pintar()
			guardarAjuste("idioma", lingua)
		end)
		aplicar.idioma = function(lingua)
			Tradutor.definir(lingua)
			pintar()
		end
		pintar()
	end

	do -- graficos leves: vale so neste aparelho e nesta partida (nao vai para o servidor); a TelaCarregamento usa o mesmo atributo
		local jogador = Players.LocalPlayer
		local levesDe = chave(4, "subir", "Gráficos leves, jogo mais fluido", jogador:GetAttribute("GraficosLeves") == true, function(ligado)
			jogador:SetAttribute("GraficosLeves", ligado)
		end)
		jogador:GetAttributeChangedSignal("GraficosLeves"):Connect(function() levesDe(jogador:GetAttribute("GraficosLeves") == true) end)
	end
	local calmoDe = chave(5, "fogo", "Confete e clarões fortes", not calmo, function(ligado)
		ui.calmo, Kit.calmo = not ligado, not ligado
		guardarAjuste("calmo", not ligado)
	end)
	aplicar.calmo = function(v) calmoDe(not v) end
	ui.pularRepetidos = false
	aplicar.pularRepetidos = chave(6, "trevo", "Pular sozinho a revelação de craque repetido", false, function(ligado)
		ui.pularRepetidos = ligado
		guardarAjuste("pularRepetidos", ligado)
	end)
	local convitesDe = chave(7, "estrela", "Aceitar convites de troca", true, function(ligado) guardarAjuste("semConvites", not ligado) end)
	aplicar.semConvites = function(v) convitesDe(not v) end
	local botaoAjuda = opcao(ajustes, 8, "interrogacao", "Como jogar")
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
			local vezes = Passes.forca(jogador)
			textoPoder.Text = Areas.curto(jogador:GetAttribute("Poder") or 1) .. (if vezes > 1 then ` x{vezes}` else "")
			local proxima = Areas.Areas[(jogador:GetAttribute("AreaMax") or 1) + 1]
			local pode = proxima ~= nil and moedas >= proxima.preco
			alertaAreas.Visible = pode
			botaoProxima.BackgroundColor3 = if pode then VERDE else CINZA
			textoProxima.Text = if proxima then `{proxima.nome}\nCada gol lá vale x{Areas.curto(proxima.premio)}` else "Você já abriu todas as áreas!"
			local parte = if proxima then `{Areas.curto(moedas)} / {Areas.curto(proxima.preco)}` else "TUDO ABERTO"
			local cor = if proxima then proxima.cor else Color3.fromRGB(255, 190, 40)
			corProxima.Color = ColorSequence.new(cor:Lerp(BRANCO, 0.35), cor:Lerp(PRETO, 0.35))
			barraProxima.Size = UDim2.fromScale(if proxima then math.clamp(moedas / proxima.preco, 0, 1) else 1, 1)
			contaProxima.Text = parte
			metaArea.Text = if proxima then `{proxima.nome}: {parte}` else "Todos os campos abertos!"
		end
		for _, nome in { "Poder", "AreaMax", "Moedas", "PasseForca", "BoostChute", "BoostTudo", "AuraEquipada" } do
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
	-- Uma tecla independente mantém a seta acessível mesmo com o HUD recolhido.
	local ctxHUD, alternarHUD = atalho("AlternarHUD", Enum.KeyCode.ButtonR3, 900)
	novo("InputBinding", {Name="Teclado", KeyCode=Enum.KeyCode.H}, alternarHUD)
	local seta = novo("TextButton", {
		Name="AlternarInterface", Text="", BackgroundTransparency=1, AutoButtonColor=false,
		Size=UDim2.fromOffset(44,44), ZIndex=35, Selectable=false,
	}, gui)
	local disco = novo("Frame", {
		Name="Disco", AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.5),
		Size=UDim2.fromOffset(28,28), BackgroundColor3=Color3.fromRGB(19,28,58),
		BackgroundTransparency=0.12, BorderSizePixel=0,
	}, seta)
	canto(disco,24)
	borda(disco,1.6,Color3.fromRGB(133,210,252))
	local chevron = novo("Frame",{Name="Seta", Size=UDim2.fromOffset(18,12),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundTransparency=1},disco)
	for _, lado in {-1,1} do
		local traco = novo("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(9+lado*3.3,6),Size=UDim2.fromOffset(11,3),BorderSizePixel=0,BackgroundColor3=BRANCO,Rotation=lado*42},chevron)
		canto(traco,2)
	end
	-- no celular a seta vira um X vermelho (fechar) e tres riscos (abrir de novo)
	local fecharHUD = icone(disco,"fechar",{Name="Fechar",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(20,20),Visible=false})
	local abrirHUD = novo("Frame",{Name="Abrir",Size=UDim2.fromOffset(18,16),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundTransparency=1,Visible=false},disco)
	for i = 0, 2 do
		canto(novo("Frame",{Position=UDim2.fromOffset(0,i*6.5),Size=UDim2.fromOffset(18,3),BorderSizePixel=0,BackgroundColor3=BRANCO},abrirHUD),2)
	end
	local dicaHUD = texto(seta,{Position=UDim2.new(0,0,1,-2),Size=UDim2.fromOffset(44,17),Text="R3",TextSize=15})
	local function alternar()
		if not seta.Visible or UserInputService:GetFocusedTextBox() then return end
		local recolher = not jogadorGui:GetAttribute("HUDOculto")
		if recolher then GuiService.SelectedObject = nil end
		jogadorGui:SetAttribute("HUDOculto",recolher)
	end
	seta.Activated:Connect(alternar)
	alternarHUD.Pressed:Connect(alternar)
	local function atualizarVisivel()
		local aberta = janelaAberta()
		-- ao carregar o chute, no voo e na revelacao a tela fica livre
		local lojaAuras = gui:GetAttribute("LojaAuras") == true
		local oferta = jogadorGui:GetAttribute("OfertaAberta") == true
		local oculto = jogadorGui:GetAttribute("HUDOculto") == true
		local livre = aberta == nil and not lojaAuras and not gui:GetAttribute("ListaAreas")
		local emJogo = ui.chutar.Visible and not ui.barra.Visible and livre and not gui:GetAttribute("Cinema")
		seta.Visible = emJogo and not oferta
		ctxHUD.Enabled = seta.Visible
		local toque = modoToque(gui.AbsoluteSize.Y)
		chevron.Rotation = if oculto then 180 else 0
		chevron.Visible, fecharHUD.Visible, abrirHUD.Visible = not toque, toque and not oculto, toque and oculto
		disco.BackgroundColor3 = if toque and not oculto then Color3.fromRGB(225,25,60) else Color3.fromRGB(19,28,58)
		dicaHUD.Visible = noControle()
		menu.Visible = emJogo and not oculto and not oferta
		placar.Visible = not oculto and not oferta and livre and not gui:GetAttribute("Cinema")
		caixa.Visible = placar.Visible
		faixaArea.Visible = not oculto and not oferta
		abas.Visible, atalhos.Visible = menu.Visible, menu.Visible and not atalhosFora
		Kit.desfocar("janela", aberta ~= nil)
		baixo.Visible = livre and not gui:GetAttribute("NasAreas") and not oferta and (not oculto or toque or ui.barra.Visible) -- sem teclado, o botao e o unico jeito de chutar
		gui:SetAttribute("JanelaAberta", aberta ~= nil or lojaAuras)
		dicaMenu.Visible = menu.Visible and noControle()
		gui:SetAttribute("EmChute", not ui.chutar.Visible or ui.barra.Visible)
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
	jogadorGui:GetAttributeChangedSignal("HUDOculto"):Connect(atualizarVisivel)
	jogadorGui:GetAttributeChangedSignal("OfertaAberta"):Connect(atualizarVisivel)
	gui:GetAttributeChangedSignal("Cinema"):Connect(atualizarVisivel)
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(atualizarVisivel)
	gui:GetAttributeChangedSignal("NasAreas"):Connect(atualizarVisivel)
	gui:GetAttributeChangedSignal("ListaAreas"):Connect(atualizarVisivel)
	gui:GetAttributeChangedSignal("LojaAuras"):Connect(atualizarVisivel)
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
		local toque = modoToque(tela.Y)
		local tv = noControle() and not toque
		local base = math.min(tela.X / ESTILO.telaBase.X, tela.Y / ESTILO.telaBase.Y)
		local s = math.clamp(base * (if tv then 0.82 else ESTILO.fatorPC), 0.50, 1.6)
		if toque then s = math.min(math.clamp(base,0.6,1.15),(tela.X-14)/500) end
		for _, e in escalas do e.Scale = s end
		local mx = if tv then tela.X * ESTILO.margemTV elseif toque then 8 else ESTILO.margem
		local my = if tv then tela.Y * ESTILO.margemTV elseif toque then 8 else ESTILO.margem
		local topo = if tv then my elseif toque then 7 else 4
		local retrato = toque and tela.X < tela.Y
		local cabecalho = if toque then math.min(math.max(base,0.5),(tela.X - (if retrato then 14 else 158))/916) else s
		cabecalho = math.max(0.22,cabecalho)
		local pontos = if toque then math.min(math.max(cabecalho,0.52),(tela.X-14)/700) else s
		abas.UIScale.Scale, placar.UIScale.Scale = cabecalho,pontos
		local yPlacar = topo + 69*cabecalho + 3
		local abaixo = yPlacar + 64*pontos + 5
		abas.Position = UDim2.new(0.5, if toque and not retrato then -14 else 0, 0, topo)
		placar.AnchorPoint, placar.Position, placar.Size = Vector2.new(0.5,0), UDim2.new(0.5,0,0,yPlacar), UDim2.fromOffset(880,66)
		-- Os mesmos blocos em duas colunas do PC; no celular o X fica em cima deles.
		local colunas = 2
		local larguraMenu = 110*colunas-8
		local alturaMenu = 110*math.ceil(#MENU/colunas)-8
		local yMenu, sm = math.max(66*s,(tela.Y-alturaMenu*s)/2-8), s
		local ySeta = if retrato then abaixo else 0
		if toque then
			local maior = math.clamp(base*1.3,0.56,0.85)
			yMenu = ySeta + 46
			sm = math.min(maior,(tela.Y-yMenu-8)/alturaMenu)
			if not retrato then -- deitado: ao lado das abas; se nao couber, embaixo do placar
				local aoLado = math.min(sm,(tela.X/2-14-458*cabecalho-mx-6)/larguraMenu)
				if aoLado >= 0.5 then
					sm = aoLado
				else
					yMenu = abaixo
					sm = math.min(maior,(tela.Y-yMenu-8)/alturaMenu)
				end
			end
			sm = math.max(sm,0.4)
		end
		menu.UIScale.Scale = sm
		menu.UIGridLayout.FillDirectionMaxCells = colunas
		menu.Size, menu.Position = UDim2.fromOffset(larguraMenu,alturaMenu), UDim2.fromOffset(mx,yMenu)
		dicaMenu.Position = UDim2.fromOffset(mx, yMenu+(alturaMenu+8)*sm)
		seta.AnchorPoint = Vector2.new(if toque then 0 else 1,0)
		seta.Position = if toque then UDim2.fromOffset(4,ySeta) else UDim2.new(1,-mx,0,topo)
		local diametro = if toque then 38 elseif tv then 30 else 24
		disco.Size = UDim2.fromOffset(diametro,diametro)
		if toque then
			baixo.UIScale.Scale = math.min(math.clamp(base,0.60,1.14),tela.X/(if retrato then 660 else 610))
			ui.setas.UIScale.Scale = math.min(s,(tela.X-32)/500)
			centro.UIScale.Scale = math.min(s,(tela.X-18)/900)
			faixaArea.UIScale.Scale = math.min(s,(tela.X-20)/700)
		end
		linhaMoedas.Parent = if toque then placar else caixa
		linhaMoedas.Size = if toque then UDim2.fromOffset(170, 50) else UDim2.fromOffset(380, 64)
		linhaMoedas.Icone.Size = if toque then UDim2.fromOffset(50, 50) else UDim2.fromOffset(64, 64)
		ui.moedas.TextSize = if toque then 28 else 46
		ui.moedas.Position = UDim2.fromOffset(if toque then 58 else 72, 0)
		metaArea.Visible, atalhosFora = not toque, toque
		caixa.Position, atalhos.Position = UDim2.new(0, mx, 1, -my), UDim2.new(1, -mx, 1, -my)
		baixo.Position = UDim2.new(0.5, 0, 1, -my)
		ui.setas.Position = UDim2.new(0.5, 0, 1, -my)
		faixaArea.Position = UDim2.new(0.5,0,0,abaixo)

		-- a janela usa toda a altura que tiver e rola o que nao couber
		local sj = math.min(if toque then math.clamp(s,0.68,1) elseif tv then s else base*0.9, (tela.X-2*mx)/ESTILO.janela.X)
		for _, j in escalasJanela do
			j.escala.Scale = sj
			j.area.Size = UDim2.fromOffset(ESTILO.janela.X, math.min(ESTILO.janela.Y, (tela.Y - 20) / sj))
			if j.area == ui.painel then -- o album aproveita mais a tela
				local w, h = math.min(1080, (tela.X - 16) / sj), math.min(640, (tela.Y - 20) / sj)
				j.area.Size, ui.escalaJanela = UDim2.fromOffset(w, h), sj
				album.redimensionar(w, h)
				index.redimensionar(w, h)
			end
		end
		atualizarVisivel()
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ajustar)
	ajustar()

	local versaoTitulo = 0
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
		Kit.avisar(t, cor, 3.5)
	end
	return ui
end

return Interface
