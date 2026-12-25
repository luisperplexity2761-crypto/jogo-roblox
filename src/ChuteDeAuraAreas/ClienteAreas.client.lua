-- Areas: treino de poder, forca dos goleiros, portoes e viagem entre os campos. Tudo que vale ponto e decidido no servidor.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local pasta = script.Parent
local C = require(pasta:WaitForChild("ConfigAreas"))
local Cadeiras = require(pasta:WaitForChild("ConfigCadeiras"))
local remotos = pasta:WaitForChild("Remotos")
local contexto = pasta:WaitForChild("ContextoAreas")
local acaoTreinar = contexto:WaitForChild("Treinar")
local Efeitos = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura"):WaitForChild("Efeitos"))
local Interface = require(game:GetService("ReplicatedStorage").ChuteDeAura:WaitForChild("Interface")) -- letra, botao e tamanho iguais aos da tela principal
local jogador = Players.LocalPlayer
local mapa = workspace:WaitForChild("ChuteDeAuraAreas")

local BRANCO, ESCURO = Color3.new(1, 1, 1), Color3.fromRGB(20, 16, 44)
local OURO, VERDE, CINZA = Color3.fromRGB(255, 215, 70), Color3.fromRGB(50, 200, 95), Color3.fromRGB(95, 100, 125)
local FONTE, IMPACTO = Interface.FONTE or Font.fromEnum(Enum.Font.FredokaOne), Font.fromEnum(Enum.Font.LuckiestGuy)
local rng = Random.new()

local locais = Instance.new("Folder")
locais.Name = "ChuteDeAuraAreasLocal"
locais.Parent = workspace

local function raizMinha()
	return jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
end
local function animar(o, tempo, alvo, estilo, direcao)
	local t = TweenService:Create(o, TweenInfo.new(tempo, estilo or Enum.EasingStyle.Quad, direcao or Enum.EasingDirection.Out), alvo)
	t:Play()
	return t
end

-- sons -------------------------------------------------------------
local saida = Instance.new("AudioDeviceOutput")
saida.Parent = locais
local sons = {}
for nome, s in { treino = { "action_jump_land.mp3", 0.35 }, quebra = { "impact_explosion_03.mp3", 0.45 }, abre = { "action_get_up.mp3", 0.8 } } do
	local a = Instance.new("AudioPlayer")
	a.Asset, a.Volume, a.Parent = "rbxasset://sounds/" .. s[1], s[2], locais
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance, w.Parent = a, saida, a
	sons[nome] = a
end
local function tocar(nome, tom)
	local a = sons[nome]
	a.PlaybackSpeed, a.TimePosition = tom or 1, 0
	a:Play()
end

-- tela -------------------------------------------------------------
local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end
local function canto(pai, r)
	novo("UICorner", { CornerRadius = UDim.new(0, r) }, pai)
end
local function brilho(pai)
	novo("UIGradient", { Rotation = 90, Color = ColorSequence.new(BRANCO, Color3.fromRGB(190, 190, 205)) }, pai)
end
local function traco(pai, cor, g)
	return novo("UIStroke", { Color = cor, Thickness = g, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pai)
end
local function texto(pai, props, g)
	local t = novo("TextLabel", { BackgroundTransparency = 1, FontFace = FONTE, TextColor3 = BRANCO, TextSize = 22 }, pai)
	for k, v in props do
		t[k] = v
	end
	novo("UIStroke", { Color = ESCURO, Thickness = g or 2.5 }, t)
	return t
end

local gui = novo("ScreenGui", { Name = "ChuteDeAuraAreas", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 6 }, jogador:WaitForChild("PlayerGui"))
local blocos = {}
-- posicao = funcao que recebe a escala, para acompanhar a tela do estadio
local function bloco(ancora, tamanho, posicao)
	local f = novo("Frame", { BackgroundTransparency = 1, AnchorPoint = ancora, Size = tamanho }, gui)
	table.insert(blocos, { f = f, escala = novo("UIScale", {}, f), posicao = posicao })
	return f
end
local function botao(pai, props, cor)
	local sombra = novo("Frame", { BorderSizePixel = 0 }, pai)
	canto(sombra, 18)
	traco(sombra, ESCURO, 4)
	local b = novo("TextButton", { BackgroundColor3 = cor, FontFace = FONTE, TextColor3 = BRANCO, TextSize = 24, AutoButtonColor = false, ZIndex = 2 }, pai)
	for k, v in props do
		b[k] = v
	end
	canto(b, 18)
	brilho(b)
	novo("UIStroke", { Color = ESCURO, Thickness = 2.5 }, b)
	local escala = novo("UIScale", {}, b)
	local function igualar()
		sombra.Position, sombra.Size = b.Position + UDim2.fromOffset(0, 7), b.Size
		sombra.AnchorPoint, sombra.Visible = b.AnchorPoint, b.Visible
		sombra.BackgroundColor3 = b.BackgroundColor3:Lerp(Color3.new(), 0.5)
	end
	b:GetPropertyChangedSignal("Visible"):Connect(igualar)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(igualar)
	igualar()
	b.MouseButton1Down:Connect(function() animar(escala, 0.08, { Scale = 0.92 }) end)
	b.MouseButton1Up:Connect(function() animar(escala, 0.25, { Scale = 1 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() animar(escala, 0.12, { Scale = 1 }) end)
	return b, escala
end

botao = Interface.botao or botao

local cima = bloco(Vector2.new(0, 1), UDim2.fromOffset(200, 82), function(s) return UDim2.new(0, 14, 0.45, -98 * s) end)
local poderQuadro = novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(70, 40, 120) }, cima)
canto(poderQuadro, 20)
brilho(poderQuadro)
traco(poderQuadro, Color3.fromRGB(215, 110, 255), 3)
local poderEscala = novo("UIScale", {}, poderQuadro)
texto(poderQuadro, { Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 22), Text = "💪 PODER", TextSize = 18, TextColor3 = Color3.fromRGB(230, 190, 255) })
local poderTexto = texto(poderQuadro, { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 50), TextSize = 42, FontFace = IMPACTO, Text = "1" }, 4)

local meio = bloco(Vector2.new(0, 0), UDim2.fromOffset(200, 132), function(s) return UDim2.new(0, 14, 0.45, 92 * s) end)
local botaoAreas = botao(meio, { Size = UDim2.fromOffset(190, 60), Text = "🗺️ ÁREAS", TextSize = 26 }, Color3.fromRGB(255, 140, 50))
local metaTrilho = novo("Frame", { Position = UDim2.fromOffset(0, 100), Size = UDim2.fromOffset(190, 16), BackgroundColor3 = ESCURO }, meio)
canto(metaTrilho, 8)
traco(metaTrilho, ESCURO, 3)
local metaBarra = novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = OURO }, metaTrilho)
canto(metaBarra, 8)
local metaTexto = texto(meio, { Position = UDim2.fromOffset(-5, 76), Size = UDim2.fromOffset(200, 20), TextSize = 15 })

local direita = bloco(Vector2.new(1, 0.5), UDim2.fromOffset(220, 104), function() return UDim2.new(1, -18, 0.46, 0) end)
local botaoTreinar = botao(direita, { Size = UDim2.fromOffset(220, 90), TextSize = 22, Text = "TREINAR" }, Color3.fromRGB(165, 80, 255))
acaoTreinar:WaitForChild("Toque").UIButton = botaoTreinar

local avisoBloco = bloco(Vector2.new(0.5, 0), UDim2.fromOffset(760, 50), function(s) return UDim2.new(0.5, 0, 0, 122 + 58 * s) end)
local aviso = novo("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), BackgroundColor3 = ESCURO, BackgroundTransparency = 0.05, FontFace = FONTE, TextSize = 24, TextColor3 = OURO, Visible = false }, avisoBloco)
canto(aviso, 25)
traco(aviso, OURO, 3)
novo("UIPadding", { PaddingLeft = UDim.new(0, 26), PaddingRight = UDim.new(0, 26) }, aviso)
local versaoAviso = 0
local function avisar(t, tempo)
	versaoAviso += 1
	local v = versaoAviso
	aviso.Text, aviso.Visible = t, true
	task.delay(tempo or 3, function()
		if v == versaoAviso then
			aviso.Visible = false
		end
	end)
end

-- painel de areas --------------------------------------------------
local painelBloco = bloco(Vector2.new(0.5, 0.5), UDim2.fromOffset(620, 640), function() return UDim2.fromScale(0.5, 0.5) end)
painelBloco.Visible, painelBloco.ZIndex = false, 10
local painel = novo("Frame", { Active = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(74, 58, 160) }, painelBloco)
canto(painel, 26)
brilho(painel)
traco(painel, ESCURO, 6)
texto(painel, { Position = UDim2.fromOffset(26, 14), Size = UDim2.fromOffset(420, 46), Text = "ESCOLHA O CAMPO", TextSize = 36, FontFace = IMPACTO, TextXAlignment = Enum.TextXAlignment.Left }, 4)
local fechar = botao(painel, { Position = UDim2.fromOffset(546, 12), Size = UDim2.fromOffset(58, 50), Text = "X", TextSize = 30, FontFace = IMPACTO }, Color3.fromRGB(255, 65, 85))
local linhas = {}
-- a lista rola quando a tela e baixa (celular)
local lista = novo("ScrollingFrame", { Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 1, -80), BackgroundTransparency = 1, BorderSizePixel = 0, Selectable = false, CanvasSize = UDim2.fromOffset(0, #C.Areas * 79 + 6), ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 8 }, painel)
for i, a in C.Areas do
	local cor = a.cor
	local f = novo("Frame", { Position = UDim2.fromOffset(22, 4 + (i - 1) * 79), Size = UDim2.fromOffset(576, 70), BackgroundColor3 = cor:Lerp(ESCURO, 0.5) }, lista)
	canto(f, 16)
	traco(f, cor, 3)
	texto(f, { Position = UDim2.fromOffset(16, 6), Size = UDim2.fromOffset(360, 32), Text = `{a.icone} {a.nome}`, TextSize = 25, TextXAlignment = Enum.TextXAlignment.Left })
	texto(f, { Position = UDim2.fromOffset(16, 38), Size = UDim2.fromOffset(360, 24), Text = `Gol x{C.curto(a.premio)}  •  Treino x{C.curto(a.ganho)}  •  Goleiro {C.curto(a.goleiro)}`, TextSize = 16, TextColor3 = cor:Lerp(BRANCO, 0.5), TextXAlignment = Enum.TextXAlignment.Left })
	local b = botao(f, { Position = UDim2.fromOffset(396, 8), Size = UDim2.fromOffset(166, 48), TextSize = 21 }, VERDE)
	b.Activated:Connect(function()
		local max = jogador:GetAttribute("AreaMax") or 1
		if i <= max then
			if workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
				remotos.Viajar:FireServer(i)
				painelBloco.Visible = false
			end
		elseif i == max + 1 then
			remotos.Comprar:FireServer()
		else
			avisar("Abra a área anterior primeiro!")
		end
	end)
	linhas[i] = b
end
botaoAreas.Activated:Connect(function() painelBloco.Visible = not painelBloco.Visible end)
fechar.Activated:Connect(function() painelBloco.Visible = false end)

-- a tela nova ja mostra o poder e tem os botoes Areas e Campo
local telaPrincipal
task.spawn(function()
	local tela = jogador.PlayerGui:WaitForChild("ChuteDeAura", 30)
	local abrir = tela and tela:WaitForChild("AbrirAreas", 5)
	local campo = abrir and tela:WaitForChild("IrAoCampo", 5)
	if not campo then
		return -- tela antiga: continua como era
	end
	telaPrincipal = tela
	cima.Visible, meio.Visible = false, false
	-- uma coisa de cada vez: com uma janela aberta, some o que ficaria por cima ou por baixo dela
	local function organizar()
		local janela, listaAberta = tela:GetAttribute("JanelaAberta") == true, painelBloco.Visible
		tela:SetAttribute("ListaAreas", listaAberta)
		avisoBloco.Visible = not janela
		direita.Visible = not janela and not listaAberta
	end
	avisoBloco.ZIndex = 20
	tela:GetAttributeChangedSignal("JanelaAberta"):Connect(organizar)
	painelBloco:GetPropertyChangedSignal("Visible"):Connect(organizar)
	organizar()
	abrir.Event:Connect(function() painelBloco.Visible = not painelBloco.Visible end)
	campo.Event:Connect(function()
		if workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
			remotos.Viajar:FireServer(0)
		end
	end)
end)

local function ajustar()
	local v = workspace.CurrentCamera.ViewportSize
	local s = math.clamp(math.min(v.Y / 760, v.X / 1100), 0.42, 1.3)
	local altura = gui.AbsoluteSize.Y
	local fator = if Interface.fator then Interface.fator(altura) else 1
	for _, b in blocos do
		local e = s * fator
		if b.f == painelBloco then
			e = if Interface.modoToque and Interface.modoToque(altura) then math.max(s, 0.9) else s * 0.85
			b.f.Size = UDim2.fromOffset(620, math.min(640, (altura - 16) / e))
		end
		b.escala.Scale = e
		b.f.Position = b.posicao(e)
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ajustar)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar) -- so aqui a altura util da tela ja esta certa
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
ajustar()

-- numeros que sobem ------------------------------------------------
local numeros = 0
local function numero(pos, t, cor, tamanho)
	if numeros >= 14 then
		return
	end
	numeros += 1
	local p = novo("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2, Position = pos }, locais)
	local g = novo("BillboardGui", { Size = UDim2.fromOffset(240, 60), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 120 }, p)
	local l = texto(g, { Size = UDim2.fromScale(1, 1), Text = t, TextColor3 = cor, TextSize = tamanho or 30, FontFace = IMPACTO }, 3.5)
	animar(g, 0.8, { StudsOffsetWorldSpace = Vector3.new(rng:NextNumber(-1.5, 1.5), 4, 0) })
	task.delay(0.45, function()
		animar(l, 0.35, { TextTransparency = 1 })
		animar(l:FindFirstChildOfClass("UIStroke"), 0.35, { Transparency = 1 })
	end)
	task.delay(0.85, function()
		p:Destroy()
		numeros -= 1
	end)
end

-- perna do chute ---------------------------------------------------
local pernaAte = 0
local function chutarPerna()
	local char = jogador.Character
	local r6 = char and char:FindFirstChild("Right Hip", true)
	local quadril = r6 or (char and char:FindFirstChild("RightHip", true))
	if os.clock() < pernaAte or not quadril or not pcall(function() return quadril.Transform end) then
		return
	end
	pernaAte = os.clock() + 0.24
	local t = 0
	local con
	con = RunService.PreSimulation:Connect(function(dt)
		t += dt
		if t > 0.24 or not quadril.Parent then
			con:Disconnect()
			return
		end
		local ang = if t < 0.07 then -0.6 * t / 0.07 elseif t < 0.13 then -0.6 + 2 * (t - 0.07) / 0.06 else 1.4 * (1 - (t - 0.13) / 0.11)
		quadril.Transform = if r6 then CFrame.Angles(0, 0, ang) else CFrame.Angles(ang, 0, 0)
	end)
end

-- uma bolinha para cada tipo de treino
local bola = novo("Part", { Shape = Enum.PartType.Ball, Size = Vector3.one * 1.3, Color = BRANCO, Material = Enum.Material.SmoothPlastic, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1 }, locais)
local versaoBola = 0
local function efeitoTreino(base, area)
	local raiz = raizMinha()
	if not raiz then
		return
	end
	chutarPerna()
	tocar("treino", 1.3 + rng:NextNumber() * 0.3)
	local cor = C.Areas[area].cor
	versaoBola += 1
	local v = versaoBola
	local pe = raiz.Position + raiz.CFrame.LookVector * 1.8 - Vector3.new(0, 2, 0)
	local destino = pe + Vector3.new(0, 6, 0)
	if base then
		destino = C.treino(area) + Vector3.new(-9.2, rng:NextNumber(3, 6), rng:NextNumber(-3, 3))
	end
	bola.Position, bola.Transparency = pe, 0
	animar(bola, 0.2, { Position = destino })
	task.delay(0.2, function()
		if v ~= versaoBola then
			return
		end
		if base then
			Efeitos.onda(destino, Vector3.xAxis, cor, 6, 0.25, 0.4)
		end
		animar(bola, 0.24, { Position = pe }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.45, function()
			if v == versaoBola then
				bola.Transparency = 1
			end
		end)
	end)
end

-- placas: treino e forca do goleiro --------------------------------
local placas = {}
for i, a in C.Areas do
	local function placa(pos, largura, altura, alcanceVisao)
		local p = novo("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2, Position = pos }, locais)
		return novo("BillboardGui", { Size = UDim2.fromScale(largura, altura), LightInfluence = 0, MaxDistance = alcanceVisao }, p)
	end
	local function linha(g, y, h, txt, cor)
		return texto(g, { Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, h), Text = txt, TextColor3 = cor, TextScaled = true, FontFace = IMPACTO }, 2.5)
	end
	local treino = placa(C.treino(i) + (if Cadeiras.Campos[i] then Vector3.new(-8, 13, -7) else Vector3.new(0, 9, 0)), 14, 4.4, 110)
	if Cadeiras.Campos[i] then
		linha(treino, 0, 0.42, "CADEIRA EXTENSORA", a.cor)
		linha(treino, 0.44, 0.28, "TREINE A FORÇA DO CHUTE", BRANCO)
		linha(treino, 0.76, 0.24, "SENTE E ESTIQUE A PERNA", OURO)
	else
		linha(treino, 0, 0.36, "TREINO DE PODER", a.cor)
		linha(treino, 0.36, 0.38, `+{C.curto(a.ganho * C.VezesBase)} PODER`, BRANCO)
		linha(treino, 0.76, 0.24, "FIQUE AQUI PARA TREINAR", OURO)
	end
	local gol = placa(C.localChute(i) + Vector3.new(35, 12.5, -158), 22, 6, 260) -- ao lado do gol, para nao cobrir o placar
	linha(gol, 0, 0.36, `🧤 {a.craque}`, BRANCO)
	linha(gol, 0.36, 0.2, `{string.rep("★", a.estrelas)} {a.raridade}`, a.cor)
	linha(gol, 0.56, 0.2, `FORÇA {C.curto(a.goleiro)}`, BRANCO)
	placas[i] = linha(gol, 0.77, 0.23, "", OURO)
end

-- portoes: cada jogador ve abertos so os que comprou ---------------
local function atualizarPortao(p)
	local abre = p:GetAttribute("Abre")
	if not abre then
		return
	end
	local max = jogador:GetAttribute("AreaMax") or 1
	if p.Name == "PontoCompra" then
		local prompt = p:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Enabled = abre > max
		end
	elseif abre <= max then
		p.CanCollide = false
		animar(p, 0.7, { Transparency = 1 })
	end
end
local function atualizarPortoes()
	for _, p in mapa:GetDescendants() do
		if p:IsA("BasePart") then
			atualizarPortao(p)
		end
	end
end
mapa.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") then
		atualizarPortao(d.Parent)
	elseif d:IsA("BasePart") and d:GetAttribute("Abre") then
		atualizarPortao(d)
	end
end)

-- placares ---------------------------------------------------------
local function atualizarTela()
	local poder, max, moedas = jogador:GetAttribute("Poder") or 1, jogador:GetAttribute("AreaMax") or 1, jogador:GetAttribute("Moedas") or 0
	poderTexto.Text = C.curto(poder)
	local prox = C.Areas[max + 1]
	metaTexto.Text = if prox then `{prox.nome}: {C.curto(moedas)}/{C.curto(prox.preco)}` else "Todas as áreas abertas!"
	animar(metaBarra, 0.3, { Size = UDim2.fromScale(if prox then math.clamp(moedas / prox.preco, 0, 1) else 1, 1) })
	local pode = prox ~= nil and moedas >= prox.preco
	metaBarra.BackgroundColor3 = if pode then VERDE else OURO
	for i, b in linhas do
		local a = C.Areas[i]
		if i <= max then
			b.Text, b.BackgroundColor3 = "IR", Color3.fromRGB(30, 165, 255)
		else
			b.Text = `{if i == max + 1 then "ABRIR" else "🔒"} {C.curto(a.preco)}`
			b.BackgroundColor3 = if i == max + 1 and pode then VERDE else CINZA
		end
	end
	for i, l in placas do
		local mais = poder >= C.Areas[i].goleiro
		l.Text = if mais then "VOCÊ É MAIS FORTE!" else "ELE É MAIS FORTE: TREINE!"
		l.TextColor3 = if mais then Color3.fromRGB(110, 255, 150) else Color3.fromRGB(255, 125, 115)
	end
end
for _, nome in { "Poder", "Moedas" } do
	jogador:GetAttributeChangedSignal(nome):Connect(atualizarTela)
end
jogador:GetAttributeChangedSignal("AreaMax"):Connect(function()
	atualizarTela()
	atualizarPortoes()
end)
atualizarTela()
atualizarPortoes()
-- esconde o resto da tela enquanto a lista de campos esta aberta
painelBloco:GetPropertyChangedSignal("Visible"):Connect(function()
	if telaPrincipal then
		telaPrincipal:SetAttribute("ListaAreas", painelBloco.Visible or nil)
	end
end)

-- respostas do servidor --------------------------------------------
remotos.Evento.OnClientEvent:Connect(function(tipo, d)
	local raiz = raizMinha()
	if tipo == "Treino" then
		if raiz then
			numero(raiz.Position + Vector3.new(rng:NextNumber(-2, 2), 2.5, 0), `+{C.curto(d.ganho)}`, if d.base then C.Areas[d.area].cor else BRANCO, if d.base then 32 else 25)
			efeitoTreino(d.base, d.area)
		end
		poderEscala.Scale = 1.08
		animar(poderEscala, 0.2, { Scale = 1 })
	elseif tipo == "Aviso" then
		avisar(d)
	elseif tipo == "AreaAberta" then
		local a = C.Areas[d.area]
		avisar(`{a.icone} {string.upper(a.nome)} ABERTA! Gols valem x{C.curto(a.premio)}`, 5)
		tocar("abre", 0.8)
		tocar("quebra", 0.8)
		painelBloco.Visible = false
		local portao = Vector3.new(C.localChute(d.area).X - C.Espaco / 2, 0, C.RuaZ)
		Efeitos.estrela(portao + Vector3.new(0, 10, 0), a.cor, 26, 0.3)
		Efeitos.onda(portao + Vector3.new(0, 10, 0), Vector3.xAxis, a.cor, 40, 0.7)
		Efeitos.particulas(portao + Vector3.new(0, 10, 0), a.cor, 60, 1.6, 50)
	end
end)

-- a cada quadro ----------------------------------------------------
local ultimoTreino = 0
RunService.RenderStepped:Connect(function()
	local raiz = raizMinha()
	local cinema = workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable
	gui.Enabled = not cinema
	local agora = os.clock()

	-- segurar repete
	if not cinema and raiz and acaoTreinar:GetState() and agora - ultimoTreino >= C.IntervaloClique then
		ultimoTreino = agora
		remotos.Treinar:FireServer()
	end
	local modo = UserInputService.PreferredInput
	local area = if raiz then math.min(C.areaEm(raiz.Position), jogador:GetAttribute("AreaMax") or 1) else 1
	local tecla = if modo == Enum.PreferredInput.Touch then "" elseif modo == Enum.PreferredInput.Gamepad then "  [Y]" else "  [Q]"
	-- onde tem cadeira, o botao leva ate ela (ClienteCadeiras cuida do resto)
	botaoTreinar.Text = `💪 TREINAR{tecla}\n{if Cadeiras.Campos[area] then "ir para a cadeira" else `+{C.curto(C.Areas[area].ganho)} por toque`}`
	botaoTreinar.Visible = not jogador:GetAttribute("NaCadeira")
end)

task.delay(6, function()
	if (jogador:GetAttribute("AreaMax") or 1) == 1 then
		avisar("Treine seu poder, faça gols e junte moedas para abrir o próximo campo!", 7)
	end
end)
