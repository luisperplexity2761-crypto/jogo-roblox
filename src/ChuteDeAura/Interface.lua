-- Monta a tela do jogo e devolve as pecas que o Cliente usa.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Config = require(script.Parent.Config)

local Interface = {}
local FONTE = Font.fromEnum(Enum.Font.FredokaOne)
local ESCURO = Color3.fromRGB(22, 20, 48)

local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end

local function canto(pai, raio)
	novo("UICorner", { CornerRadius = UDim.new(0, raio) }, pai)
end

local function texto(pai, props)
	local t = novo("TextLabel", {
		BackgroundTransparency = 1, FontFace = FONTE, TextColor3 = Color3.new(1, 1, 1), TextSize = 22,
	}, pai)
	for k, v in props do
		t[k] = v
	end
	novo("UIStroke", { Color = ESCURO, Thickness = 2.5 }, t)
	return t
end

local function botao(pai, props, cor)
	local b = novo("TextButton", {
		BackgroundColor3 = cor, FontFace = FONTE, TextColor3 = Color3.new(1, 1, 1), TextSize = 22, AutoButtonColor = true,
	}, pai)
	for k, v in props do
		b[k] = v
	end
	canto(b, 14)
	novo("UIStroke", { Color = ESCURO, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	return b
end

function Interface.criar()
	local gui = novo("ScreenGui", {
		Name = "ChuteDeAura", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local ui = { gui = gui }

	local function escalavel(props)
		props.BackgroundTransparency = 1
		local f = novo("Frame", props, gui)
		local e = novo("UIScale", {}, f)
		return f, e
	end
	local escalas = {}
	local function area(props)
		local f, e = escalavel(props)
		table.insert(escalas, e)
		return f
	end

	-- topo: moedas, aura e sequencia
	local topo = area({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(560, 74) })
	local function placar(x, largura, cor)
		local f = novo("Frame", { Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(largura, 40), BackgroundColor3 = ESCURO, BackgroundTransparency = 0.15 }, topo)
		canto(f, 20)
		novo("UIStroke", { Color = cor, Thickness = 2 }, f)
		return texto(f, { Size = UDim2.fromScale(1, 1), TextColor3 = cor, Text = "" })
	end
	ui.moedas = placar(0, 170, Color3.fromRGB(255, 215, 80))
	ui.aura = placar(180, 200, Color3.fromRGB(110, 225, 255))
	ui.sequencia = placar(390, 170, Color3.fromRGB(255, 130, 90))
	local trilho = novo("Frame", { Position = UDim2.fromOffset(180, 48), Size = UDim2.fromOffset(200, 10), BackgroundColor3 = ESCURO }, topo)
	canto(trilho, 5)
	ui.auraBarra = novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(110, 225, 255) }, trilho)
	canto(ui.auraBarra, 5)
	ui.auraMeta = texto(topo, { Position = UDim2.fromOffset(130, 58), Size = UDim2.fromOffset(300, 20), TextSize = 15 })

	-- esquerda: melhorar sorte e album
	local lado = area({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.42, 0), Size = UDim2.fromOffset(170, 130) })
	ui.sorte = botao(lado, { Size = UDim2.fromOffset(170, 60), TextSize = 18 }, Color3.fromRGB(60, 180, 95))
	ui.album = botao(lado, { Position = UDim2.fromOffset(0, 70), Size = UDim2.fromOffset(170, 54), Text = "ÁLBUM" }, Color3.fromRGB(125, 85, 235))

	-- baixo: barra de forca e botao de chute
	local baixo = area({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(420, 170) })
	ui.barra = novo("Frame", { Position = UDim2.fromOffset(0, 26), Size = UDim2.fromOffset(420, 38), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false }, baixo)
	canto(ui.barra, 12)
	novo("UIStroke", { Color = ESCURO, Thickness = 4 }, ui.barra)
	novo("UIGradient", { Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(235, 65, 75)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 185, 60)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 130, 60)),
	}) }, ui.barra)
	local zona = novo("Frame", {
		Position = UDim2.fromScale(Config.PerfeitoMin, 0), Size = UDim2.fromScale(Config.PerfeitoMax - Config.PerfeitoMin, 1),
		BackgroundColor3 = Color3.fromRGB(60, 235, 110), BorderSizePixel = 0,
	}, ui.barra)
	novo("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }, zona)
	ui.ponteiro = novo("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 10, 1, 18), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3 }, ui.barra)
	canto(ui.ponteiro, 5)
	novo("UIStroke", { Color = ESCURO, Thickness = 3 }, ui.ponteiro)
	ui.chutar = botao(baixo, { Position = UDim2.fromOffset(60, 84), Size = UDim2.fromOffset(300, 76), TextSize = 26 }, Color3.fromRGB(30, 165, 235))

	-- direcao no voo (toque e mouse)
	ui.setas = area({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(420, 100) })
	ui.setas.Visible = false
	ui.esquerda = botao(ui.setas, { Size = UDim2.fromOffset(130, 100), Text = "<", TextSize = 60 }, Color3.fromRGB(30, 165, 235))
	ui.direita = botao(ui.setas, { Position = UDim2.fromOffset(290, 0), Size = UDim2.fromOffset(130, 100), Text = ">", TextSize = 60 }, Color3.fromRGB(30, 165, 235))
	ui.dica = texto(ui.setas, { Position = UDim2.fromOffset(130, 0), Size = UDim2.fromOffset(160, 100), TextSize = 18, TextWrapped = true, Text = "Passe pelos anéis e desvie do goleiro!" })

	-- mensagens grandes
	local centro = area({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(900, 170) })
	ui.titulo = texto(centro, { Size = UDim2.fromOffset(900, 95), TextSize = 78, Visible = false, FontFace = Font.fromEnum(Enum.Font.LuckiestGuy) })
	ui.tituloEscala = novo("UIScale", {}, ui.titulo)
	ui.sub = texto(centro, { Position = UDim2.fromOffset(0, 98), Size = UDim2.fromOffset(900, 60), TextSize = 28, Visible = false })
	local faixaArea = area({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 94), Size = UDim2.fromOffset(700, 44) })
	ui.faixa = novo("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = ESCURO, BackgroundTransparency = 0.1, FontFace = FONTE, TextSize = 22, TextColor3 = Color3.fromRGB(255, 220, 90), Visible = false }, faixaArea)
	canto(ui.faixa, 14)
	ui.clarao = novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 0 }, gui)

	-- album
	local painelArea = area({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 440), ZIndex = 10 })
	painelArea.Visible = false
	ui.painel = painelArea
	local painel = novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(38, 34, 78) }, painelArea)
	canto(painel, 20)
	novo("UIStroke", { Color = Color3.fromRGB(150, 110, 255), Thickness = 4 }, painel)
	ui.painelTitulo = texto(painel, { Position = UDim2.fromOffset(20, 10), Size = UDim2.fromOffset(500, 40), TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left })
	ui.fechar = botao(painel, { Position = UDim2.fromOffset(556, 10), Size = UDim2.fromOffset(52, 44), Text = "X", TextSize = 24 }, Color3.fromRGB(230, 65, 80))
	local grade = novo("Frame", { Position = UDim2.fromOffset(20, 64), Size = UDim2.fromOffset(580, 270), BackgroundTransparency = 1 }, painel)
	novo("UIGridLayout", { CellSize = UDim2.fromOffset(137, 128), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grade)
	ui.cartas = {}
	for i, c in Config.Craques do
		local r = Config.Raridades[c.raridade]
		local carta = novo("Frame", { BackgroundColor3 = ESCURO, LayoutOrder = i }, grade)
		canto(carta, 12)
		novo("UIStroke", { Color = r.cor, Thickness = 3 }, carta)
		local numero = texto(carta, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 56), TextSize = 46, TextColor3 = r.cor })
		local nome = texto(carta, { Position = UDim2.fromOffset(4, 62), Size = UDim2.new(1, -8, 0, 32), TextSize = 16, TextWrapped = true })
		texto(carta, { Position = UDim2.fromOffset(0, 98), Size = UDim2.new(1, 0, 0, 22), TextSize = 13, TextColor3 = r.cor, Text = r.nome })
		ui.cartas[c.id] = { numero = numero, nome = nome, carta = carta }
	end
	ui.chances = texto(painel, { Position = UDim2.fromOffset(20, 342), Size = UDim2.fromOffset(580, 88), TextSize = 16, TextWrapped = true, RichText = true })

	local camera = workspace.CurrentCamera
	local function ajustar()
		local v = camera.ViewportSize
		local s = math.clamp(math.min(v.Y / 760, v.X / 1000), 0.45, 1.3)
		for _, e in escalas do
			e.Scale = s
		end
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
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
