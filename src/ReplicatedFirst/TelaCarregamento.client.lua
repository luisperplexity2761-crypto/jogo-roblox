-- Tela de carregamento e escolha PC ou MOBILE. Fica em ReplicatedFirst para aparecer antes de tudo,
-- por isso desenha sozinha, sem usar Kit nem Interface (que ainda nao chegaram).
-- MOBILE liga o atributo GraficosLeves do jogador (ver StarterPlayerScripts.GraficosLeves). PC deixa tudo normal.
-- A escolha nao e salva: a mesma conta pode entrar hoje no celular e amanha no PC. Da para mudar em Ajustes.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- >>> AJUSTE AQUI <<<
local TEMPO_MINIMO = 2.5 -- segundos de barra, mesmo se carregar antes
local TEMPO_LIMITE = 25 -- depois disso abre a escolha de qualquer jeito
local QUADROS_FRACO = 45 -- PC abaixo disto (quadros por segundo) e tratado como fraco
local QUADROS_MEDIDOS = 75
local BASE = Vector2.new(1000, 580) -- tamanho do desenho

local rgb = Color3.fromRGB
local BRANCO, CONTORNO = Color3.new(1, 1, 1), rgb(12, 12, 30)
local FONTE = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local TITULO = Font.fromEnum(Enum.Font.LuckiestGuy)
local MEIO = Vector2.new(0.5, 0.5)

local jogador = Players.LocalPlayer
local calmo = GuiService.ReducedMotionEnabled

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
local function borda(pai, grossura, cor)
	return novo("UIStroke", { Color = cor or CONTORNO, Thickness = grossura, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pai)
end
local function degrade(pai, a, b)
	novo("UIGradient", { Rotation = 90, Color = ColorSequence.new(a, b) }, pai)
end
local function texto(pai, props)
	local t = novo("TextLabel", { BackgroundTransparency = 1, AutoLocalize = false, FontFace = FONTE, TextColor3 = BRANCO, TextSize = 22, Text = "" }, pai)
	for k, v in props do
		t[k] = v
	end
	novo("UIStroke", { Color = CONTORNO, Thickness = if t.TextSize >= 28 then 3.5 else 2.5 }, t)
	return t
end
local function ir(o, tempo, alvo, estilo)
	local t = TweenService:Create(o, TweenInfo.new(if calmo then 0 else tempo, estilo or Enum.EasingStyle.Quad), alvo)
	t:Play()
	return t
end

-- desenho ------------------------------------------------------------
local gui = novo("ScreenGui", { Name = "TelaCarregamento", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 200 }, nil)
-- TextButton: segura cliques e toques para nao chegarem ao jogo
local fundo = novo("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BRANCO, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Modal = true, Selectable = false, ClipsDescendants = true }, gui)
degrade(fundo, rgb(28, 74, 160), rgb(14, 24, 62))
-- gramado em faixas, no rodape
local gramado = novo("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.24), BackgroundColor3 = rgb(58, 170, 72), BorderSizePixel = 0 }, fundo)
for i = 0, 5 do
	novo("Frame", { Position = UDim2.fromScale(i / 6, 0), Size = UDim2.fromScale(1 / 12, 1), BackgroundColor3 = rgb(48, 150, 62), BorderSizePixel = 0 }, gramado)
end
novo("Frame", { Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = BRANCO, BorderSizePixel = 0 }, gramado)

local palco = novo("Frame", { AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(BASE.X, BASE.Y), BackgroundTransparency = 1 }, fundo)
local escala = novo("UIScale", {}, palco)
local function medirTela()
	local t = gui.AbsoluteSize
	if t.X > 0 and t.Y > 0 then
		escala.Scale = math.clamp(math.min(t.X / (BASE.X + 40), t.Y / (BASE.Y + 20)), 0.3, 1.6)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(medirTela)

-- o simbolo da bola e vazado: um circulo branco atras, com o desenho escuro por cima
local function desenharBola(pai, posicao, tamanho)
	local b = novo("Frame", { AnchorPoint = MEIO, Position = posicao, Size = UDim2.fromOffset(tamanho, tamanho), BackgroundColor3 = BRANCO, BorderSizePixel = 0, ZIndex = 3 }, pai)
	novo("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b)
	novo("TextLabel", { AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.3, 1.3), BackgroundTransparency = 1, AutoLocalize = false, Text = "⚽", TextSize = tamanho * 1.12, TextColor3 = CONTORNO, ZIndex = 4 }, b)
	return b
end

-- 1: carregando
local carga = novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, palco)
local rotulo = texto(carga, { AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(900, 90), FontFace = TITULO, TextSize = 72, Text = "LOADING" })
local trilho = novo("Frame", { AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromOffset(640, 34), BackgroundColor3 = rgb(21, 24, 47), BorderSizePixel = 0 }, carga)
canto(trilho, 17)
borda(trilho, 4)
local cheio = novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = BRANCO, BorderSizePixel = 0 }, trilho)
canto(cheio, 17)
degrade(cheio, rgb(220, 255, 90), rgb(90, 200, 40))
local bola = desenharBola(trilho, UDim2.fromScale(0, 0.5), 54)
local porcento = texto(carga, { AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromOffset(300, 40), TextSize = 28, Text = "0%" })

-- 2: escolha
local escolha = novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, palco)
local pergunta = texto(escolha, { AnchorPoint = MEIO, Position = UDim2.fromOffset(500, 58), Size = UDim2.fromOffset(960, 80), FontFace = TITULO, TextSize = 56 })
local rodape = texto(escolha, { AnchorPoint = MEIO, Position = UDim2.fromOffset(500, 545), Size = UDim2.fromOffset(960, 40), TextSize = 24 })

local function cartao(nome, x, a, b)
	local c = novo("TextButton", { Name = nome, AnchorPoint = MEIO, Position = UDim2.fromOffset(x, 315), Size = UDim2.fromOffset(400, 370), BackgroundColor3 = BRANCO, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, escolha)
	canto(c, 26)
	borda(c, 6)
	degrade(c, a, b)
	local zoom = novo("UIScale", {}, c)
	local function foco(sim)
		ir(zoom, 0.12, { Scale = if sim then 1.05 else 1 })
	end
	c.MouseEnter:Connect(function() foco(true) end)
	c.MouseLeave:Connect(function() foco(false) end)
	c.SelectionGained:Connect(function() foco(true) end)
	c.SelectionLost:Connect(function() foco(false) end)
	local titulo = texto(c, { Position = UDim2.fromOffset(0, 210), Size = UDim2.new(1, 0, 0, 66), FontFace = TITULO, TextSize = 58 })
	local linha = texto(c, { Position = UDim2.fromOffset(16, 280), Size = UDim2.new(1, -32, 0, 70), TextSize = 26, TextWrapped = true })
	return c, titulo, linha
end
local function bloco(pai, x, y, l, h, cor, raio, contorno)
	local f = novo("Frame", { AnchorPoint = MEIO, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(l, h), BackgroundColor3 = cor, BorderSizePixel = 0 }, pai)
	canto(f, raio)
	if contorno then
		borda(f, contorno)
	end
	return f
end
local pc, tituloPC, linhaPC = cartao("PC", 270, rgb(104, 218, 255), rgb(20, 90, 210))
bloco(pc, 200, 176, 34, 34, rgb(150, 160, 185), 4, 4)
bloco(pc, 200, 194, 120, 14, rgb(200, 208, 225), 7, 4)
bloco(pc, 200, 98, 220, 134, rgb(40, 44, 66), 12, 5)
bloco(pc, 200, 98, 196, 110, rgb(120, 225, 130), 6)
desenharBola(pc, UDim2.fromOffset(200, 98), 58)
local mobile, tituloMobile, linhaMobile = cartao("Mobile", 730, rgb(150, 255, 110), rgb(30, 160, 60))
bloco(mobile, 200, 112, 102, 176, rgb(40, 44, 66), 18, 5)
bloco(mobile, 200, 106, 84, 140, rgb(104, 200, 255), 8)
bloco(mobile, 200, 188, 26, 7, rgb(200, 208, 225), 4)
desenharBola(mobile, UDim2.fromOffset(200, 106), 48)
local selo = novo("Frame", { Name = "Recomendado", AnchorPoint = MEIO, Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(290, 50), BackgroundColor3 = BRANCO, BorderSizePixel = 0, Visible = false, ZIndex = 5 }, mobile)
canto(selo, 25)
borda(selo, 5)
degrade(selo, rgb(255, 240, 150), rgb(255, 160, 0))
local textoSelo = texto(selo, { Size = UDim2.fromScale(1, 1), TextSize = 27, ZIndex = 6 })

gui.Parent = jogador:WaitForChild("PlayerGui")
medirTela()
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- carregamento -------------------------------------------------------
local inicio = os.clock()
local alvo, visto = 0.05, 0
local animando = RunService.RenderStepped:Connect(function(dt)
	visto += (alvo - visto) * math.min(dt * 4, 1)
	cheio.Size = UDim2.fromScale(visto, 1)
	bola.Position = UDim2.fromScale(visto, 0.5)
	if not calmo then
		bola.Rotation = visto * 1400
		rotulo.Text = "LOADING" .. string.rep(".", math.floor((os.clock() - inicio) * 2.5) % 4)
	end
	porcento.Text = math.floor(visto * 100 + 0.5) .. "%"
end)

-- cada etapa e real; se alguma demorar demais, segue sem ela
local function etapa(valor, pronto)
	while not pronto() and os.clock() - inicio < TEMPO_LIMITE do
		task.wait(0.1)
	end
	alvo = valor
end
etapa(0.4, function() return game:IsLoaded() end)
etapa(0.6, function() return jogador.PlayerGui:FindFirstChild("ChuteDeAura") ~= nil end)
etapa(0.75, function() return jogador:GetAttribute("Ajustes") ~= nil end) -- progresso salvo e lingua
etapa(0.85, function() return jogador.Character ~= nil and jogador.Character:FindFirstChild("HumanoidRootPart") ~= nil end)

-- O Roblox nao conta qual e o PC. O jeito e medir os quadros com o jogo ja carregado; a mediana ignora engasgos.
local function pcFraco(): boolean
	local tempos = table.create(QUADROS_MEDIDOS)
	for i = 1, QUADROS_MEDIDOS do
		tempos[i] = RunService.RenderStepped:Wait()
		if os.clock() - inicio > TEMPO_LIMITE + 5 then
			break
		end
	end
	table.sort(tempos)
	return 1 / tempos[math.ceil(#tempos / 2)] < QUADROS_FRACO
end
local console = GuiService:IsTenFootInterface()
local function noToque(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
local fraco = not console and not noToque() and pcFraco()
while os.clock() - inicio < TEMPO_MINIMO do
	task.wait()
end
alvo = 1
task.wait(if calmo then 0 else 0.7)

-- escolha --------------------------------------------------------------
local traduzir = function(s: string): string
	return s
end
local modulo = ReplicatedStorage:FindFirstChild("ChuteDeAura") and ReplicatedStorage.ChuteDeAura:FindFirstChild("Tradutor")
if modulo then
	local ok, Tradutor = pcall(require, modulo)
	if ok then
		traduzir = Tradutor.traduzir
	end
end
local function escrever()
	local toque = noToque()
	pergunta.Text = traduzir("ONDE VOCÊ ESTÁ JOGANDO?")
	tituloPC.Text = if console then "CONSOLE" else "PC"
	linhaPC.Text = traduzir("Gráficos completos")
	tituloMobile.Text = traduzir("CELULAR")
	linhaMobile.Text = traduzir("Gráficos leves, jogo mais fluido")
	textoSelo.Text = traduzir("RECOMENDADO")
	selo.Visible = toque or fraco
	rodape.Text = traduzir(if fraco and not toque then "Seu PC deve rodar melhor com os gráficos leves." else "Você pode mudar isso em Ajustes.")
end
escrever()
local trocaEntrada = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(escrever)

carga.Visible, escolha.Visible = false, true
animando:Disconnect()
if not calmo then
	escolha.Position = UDim2.fromScale(0, 0.08)
	ir(escolha, 0.35, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Back)
end
-- controle: precisa de um botao ja selecionado, senao o jogador fica preso aqui
local function selecionar()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and GuiService.SelectedObject ~= pc and GuiService.SelectedObject ~= mobile then
		GuiService.SelectedObject = pc
	end
end

local escolhido = false
local function escolher(leve)
	if escolhido then
		return
	end
	escolhido = true
	trocaEntrada:Disconnect()
	jogador:SetAttribute("GraficosLeves", leve)
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	fundo.Modal = false
	ir(palco, 0.25, { Position = UDim2.fromScale(0.5, -0.6) })
	ir(fundo, 0.4, { Position = UDim2.fromScale(0, -1.05) }, Enum.EasingStyle.Quint)
	task.wait(if calmo then 0 else 0.45)
	gui:Destroy()
end
pc.Activated:Connect(function() escolher(false) end)
mobile.Activated:Connect(function() escolher(true) end)
while not escolhido do
	selecionar()
	task.wait(0.25)
end
