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
local Kit = require(game:GetService("ReplicatedStorage").ChuteDeAura:WaitForChild("Kit"))
local jogador = Players.LocalPlayer
local mapa = workspace:WaitForChild("ChuteDeAuraAreas")

local BRANCO, ESCURO = Color3.new(1, 1, 1), Color3.fromRGB(20, 16, 44)
local OURO, VERDE, CINZA = Color3.fromRGB(255, 215, 70), Color3.fromRGB(50, 200, 95), Color3.fromRGB(95, 100, 125)
local FONTE, IMPACTO = Interface.FONTE or Font.fromEnum(Enum.Font.FredokaOne), Font.fromEnum(Enum.Font.LuckiestGuy)

local locais = Instance.new("Folder")
locais.Name = "ChuteDeAuraAreasLocal"
locais.Parent = workspace

local function animar(o, tempo, alvo, estilo, direcao)
	local t = TweenService:Create(o, TweenInfo.new(tempo, estilo or Enum.EasingStyle.Quad, direcao or Enum.EasingDirection.Out), alvo)
	t:Play()
	return t
end

-- sons -------------------------------------------------------------
local tocar = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura"):WaitForChild("SomEstadio")).tocar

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
local function avisar(t, tempo) -- os avisos do jogo todo dividem a mesma pilha
	Kit.avisar(t, OURO, tempo)
end

-- painel de areas --------------------------------------------------
local painelBloco = bloco(Vector2.new(0.5, 0.5), UDim2.fromOffset(620, 640), function() return UDim2.fromScale(0.5, 0.5) end)
painelBloco.Visible, painelBloco.ZIndex = false, 10
local corpoPainel, _, _, fechar = Kit.moldura(painelBloco, "ÁREAS", "mapa", Kit.CORES.roxo)
local linhas, cadeados = {}, {}
local ICONES_AREA = { "trevo", "estrela", "cristal", "vulcao", "gema", "coroa" }
local lista = novo("ScrollingFrame", { Position = UDim2.fromOffset(14, 80), Size = UDim2.new(1, -22, 1, -94), BackgroundTransparency = 1, BorderSizePixel = 0, Selectable = false, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 8 }, corpoPainel)
novo("UIListLayout", { Padding = UDim.new(0, 13), SortOrder = Enum.SortOrder.LayoutOrder }, lista)
novo("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingBottom = UDim.new(0, 8) }, lista)
for i, a in C.Areas do
	local cor, esquerda = a.cor, Enum.TextXAlignment.Left
	local f = Kit.placa(lista, { cor:Lerp(BRANCO, 0.3), cor:Lerp(ESCURO, 0.45) }, { Name = "Area" .. i, LayoutOrder = i, Size = UDim2.new(1, -18, 0, 122) }, { studs = 0.55, borda = 4, anel = 3, raio = 10 })
	Kit.icone(f, ICONES_AREA[i] or "estrela", { Position = UDim2.new(1, -310, 0, 0), Size = UDim2.fromOffset(120, 120), ImageTransparency = 0.5, Rotation = 10 })
	texto(f, { Position = UDim2.fromOffset(16, 8), Size = UDim2.fromOffset(390, 36), Text = `{i}. {a.nome}`, TextSize = 27, TextXAlignment = esquerda }, 3.5)
	texto(f, { Position = UDim2.fromOffset(16, 46), Size = UDim2.fromOffset(390, 24), Text = `Gol x{C.curto(a.premio)}  •  Treino até x{Cadeiras.numero(select(2, Cadeiras.faixaDoCampo(i)))}`, TextSize = 17, TextXAlignment = esquerda })
	texto(f, { Position = UDim2.fromOffset(16, 74), Size = UDim2.fromOffset(390, 24), Text = `Goleiro {a.craque}: força {C.curto(a.goleiro)}`, TextSize = 16, TextXAlignment = esquerda })
	cadeados[i] = Kit.icone(f, "cadeado", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -70, 0, 4), Size = UDim2.fromOffset(60, 60) })
	local b = botao(f, { Name = "Ir", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10), Size = UDim2.fromOffset(176, 48), TextSize = 21 }, VERDE)
	b.Activated:Connect(function()
		local max = jogador:GetAttribute("AreaMax") or 1
		if i <= max then
			if workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
				painelBloco.Visible = false
				Kit.cortina(function()
					remotos.Viajar:FireServer(i)
					task.wait(0.35)
				end)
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
		tela:SetAttribute("ListaAreas", listaAberta or jogador:GetAttribute("NaCadeira") == true) -- treinando, o menu fica escondido
		avisoBloco.Visible = not janela
		local emotes = jogador.PlayerGui:FindFirstChild("EmoteMenu")
		direita.Visible = not janela and not listaAberta and not (emotes and emotes:GetAttribute("Ocupado"))
	end
	avisoBloco.ZIndex = 20
	tela:GetAttributeChangedSignal("JanelaAberta"):Connect(organizar)
	painelBloco:GetPropertyChangedSignal("Visible"):Connect(organizar)
	organizar()
	task.spawn(function() -- o menu de emotes abre em cima do botao de treinar
		local emotes = jogador.PlayerGui:WaitForChild("EmoteMenu", 30)
		if emotes then
			emotes:GetAttributeChangedSignal("Ocupado"):Connect(organizar)
			organizar()
		end
	end)
	abrir.Event:Connect(function() painelBloco.Visible = not painelBloco.Visible end)
	campo.Event:Connect(function()
		if workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
			Kit.cortina(function()
				remotos.Viajar:FireServer(0)
				task.wait(0.35)
			end)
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
	local treino = placa(C.treino(i) + Vector3.new(-8, 14, -7), 16, 5, 110)
	local menor, maior = Cadeiras.faixaDoCampo(i)
	linha(treino, 0, 0.4, "CADEIRA EXTENSORA", a.cor)
	linha(treino, 0.42, 0.32, `FORÇA x{Cadeiras.numero(menor)} ATÉ x{Cadeiras.numero(maior)}`, BRANCO)
	linha(treino, 0.77, 0.23, "SENTE E TREINE SOZINHO", OURO)
	local gol = placa(C.localChute(i) + Vector3.new(35, 12.5, -158), 22, 6, 260) -- ao lado do gol, para nao cobrir o placar
	linha(gol, 0, 0.36, `🧤 {a.craque}`, BRANCO)
	linha(gol, 0.36, 0.2, `{string.rep("★", a.estrelas)} {a.raridade}`, a.cor)
	linha(gol, 0.56, 0.2, `FORÇA {C.curto(a.goleiro)}`, BRANCO)
	placas[i] = linha(gol, 0.77, 0.23, "", OURO)
end

-- portoes: cada jogador ve abertos so os que comprou ---------------
local revelada = nil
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
	elseif abre <= max and (jogador:GetAttribute("CampoEmCena") ~= abre or revelada == abre) then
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
		cadeados[i].Visible = i > max
		if i <= max then
			b.Text, b.BackgroundColor3 = "IR", Color3.fromRGB(30, 165, 255)
		else
			b.Text = `{if i == max + 1 then "ABRIR" else "🔒"} {C.curto(a.preco)}`
			b.BackgroundColor3 = if i == max + 1 and pode then VERDE else CINZA
		end
	end
	for i, l in placas do
		local mais = not C.goleiroMaisForte(i, poder)
		l.Text = if mais then "VOCÊ É MAIS FORTE!" else `VOCÊ TEM {C.curto(poder)}: TREINE!`
		l.TextColor3 = if mais then Color3.fromRGB(110, 255, 150) else Color3.fromRGB(255, 125, 115)
	end
end
for _, nome in { "Poder", "Moedas" } do
	jogador:GetAttributeChangedSignal(nome):Connect(atualizarTela)
end
jogador:GetAttributeChangedSignal("CampoEmCena"):Connect(function()
	if not jogador:GetAttribute("CampoEmCena") then revelada = nil end
	atualizarPortoes()
end)
jogador:GetAttributeChangedSignal("AreaMax"):Connect(function()
	atualizarTela()
	atualizarPortoes()
end)
atualizarTela()
atualizarPortoes()
-- esconde o resto da tela enquanto a lista de campos esta aberta
painelBloco:GetPropertyChangedSignal("Visible"):Connect(function()
	Kit.desfocar("areas", painelBloco.Visible)
	if painelBloco.Visible then
		Kit.entrar(lista)
	end
	if telaPrincipal then
		telaPrincipal:SetAttribute("ListaAreas", painelBloco.Visible or nil)
	end
end)

-- respostas do servidor --------------------------------------------
local emCena = false
-- cobre a tela por um instante com a cor do mundo e some aos poucos
local function clarao(cor)
	local g = novo("ScreenGui", { Name = "ClaraoPortal", IgnoreGuiInset = true, DisplayOrder = 60, ResetOnSpawn = false }, jogador.PlayerGui)
	local f = novo("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = cor:Lerp(BRANCO, 0.35) }, g)
	animar(f, 0.55, { BackgroundTransparency = 1 })
	task.delay(0.6, g.Destroy, g)
end
local function revelar(id)
	if emCena then return end
	emCena = true
	painelBloco.Visible = false
	local cam = workspace.CurrentCamera
	local char = jogador.Character
	local tipo, fov, inicio, foco = cam.CameraType, cam.FieldOfView, cam.CFrame, cam.Focus
	local campo = C.localChute(id)
	local centro = campo + Vector3.new(0, 0, -40)
	local portao = C.portal(id - 1, 1) + Vector3.new(0, 10, 0)
	local a = C.Areas[id]
	local dono = tipo ~= Enum.CameraType.Scriptable
	local originais = {}
	local function raiz()
		if not char or char ~= jogador.Character or cam ~= workspace.CurrentCamera
			or cam.CameraType ~= Enum.CameraType.Scriptable then return nil end
		return char:FindFirstChild("HumanoidRootPart")
	end
	local function mover(pos, alvo, tempo, zoom)
		if not raiz() then return false end
		local tween = animar(cam, tempo, {
			CFrame = CFrame.lookAt(pos, alvo), Focus = CFrame.new(alvo), FieldOfView = zoom
		}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		return tween.Completed:Wait() == Enum.PlaybackState.Completed and raiz() ~= nil
	end
	local function abrir()
		-- Corpo e arco sobem juntos. A porta continua visível até o fim do movimento.
		local grupo = mapa:FindFirstChild("Campo" .. (id - 1)) or mapa
		for _, p in grupo:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("Abre") == id
				and (p.Name == "Cadeado" or p.Name == "CadeadoArco") then
				originais[p] = p.CFrame
				animar(p, 0.52, {CFrame = p.CFrame + Vector3.new(0, 3.2, 0)}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			end
		end
		tocar("abre", 1.1)
		task.wait(0.34)
		for p in originais do
			if p.Parent then animar(p, 0.23, {Transparency = 1}) end
		end
		Efeitos.estrela(portao + Vector3.new(-1.4, 3.2, 0), a.cor, 9, 0.25)
		task.wait(0.32)
		if not raiz() then return false end
		for p, cf in originais do
			if p.Parent then
				p.Transparency = 1
				p.CFrame = cf
			end
		end
		revelada = id
		atualizarPortoes()
		tocar("quebra", 0.85)
		Efeitos.onda(portao, Vector3.xAxis, a.cor, 24, 0.6)
		Efeitos.particulas(portao, a.cor, 38, 0.8, 30)
		task.wait(0.76)
		return raiz() ~= nil
	end
	local function descer()
		-- Aguarda a posição replicada antes de seguir o jogador em movimento.
		local limite = os.clock() + 2.4
		while raiz() and C.areaEm(raiz().Position) ~= id do
			if os.clock() >= limite then return end
			RunService.RenderStepped:Wait()
		end
		local de, alvoInicial, zoom = cam.CFrame.Position, cam.Focus.Position, cam.FieldOfView
		local distancia = math.clamp((inicio.Position - foco.Position).Magnitude, 8, 19)
		local tempo = 0
		while tempo < 1.18 do
			tempo += RunService.RenderStepped:Wait()
			local root = raiz()
			if not root then return end
			local t = TweenService:GetValue(math.min(1, tempo/1.18), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local alvo = root.Position + Vector3.new(0, 1.5, 0)
			local ponto = alvo + Vector3.new(0, 0.34, 0.94).Unit * distancia
			local olhar = alvoInicial:Lerp(alvo, t)
			cam.CFrame = CFrame.lookAt(de:Lerp(ponto, t), olhar)
			cam.Focus = CFrame.new(olhar)
			cam.FieldOfView = zoom + (fov - zoom) * t
		end
	end
	local ok, err = pcall(function()
		if not dono then return end
		cam.CameraType = Enum.CameraType.Scriptable
		if workspace.StreamingEnabled then
			task.spawn(function() pcall(function() jogador:RequestStreamAroundAsync(portao, 1.5) end) end)
			task.spawn(function() pcall(function() jogador:RequestStreamAroundAsync(centro, 3) end) end)
		end
		local aspecto = math.clamp(cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1), 0.42, 1)
		-- cada campo e um mundo: de longe a camera corta com um clarao, nunca atravessa o vazio voando
		if (cam.CFrame.Position - portao).Magnitude > 700 then
			clarao(a.cor)
			cam.CFrame = CFrame.lookAt(portao + Vector3.new(-60, 14, 8), portao)
		end
		if not mover(portao + Vector3.new(-32/aspecto, 4, 2), portao + Vector3.yAxis, 0.95, 53) then return end
		task.wait(0.18)
		if not raiz() or not abrir() then return end
		clarao(a.cor)
		cam.CFrame = CFrame.lookAt(centro + Vector3.new(-150, 260/aspecto, 330), centro)
		cam.Focus = CFrame.new(centro)
		if not mover(centro + Vector3.new(-25, 225/aspecto, 150), centro, 1.35, 68) then return end
		task.wait(0.8)
		descer()
	end)
	if dono and cam.Parent and cam.CameraType == Enum.CameraType.Scriptable then
		cam.FieldOfView = fov
		if not ok or jogador.Character ~= char then cam.CFrame, cam.Focus = inicio, foco end
		cam.CameraType = tipo
	end
	emCena = false
	revelada = id
	atualizarPortoes()
	if not ok then warn("Cena de abertura", err) end
	avisar(`{a.icone} {string.upper(a.nome)} ABERTA! Gols valem x{C.curto(a.premio)}`, 5)
end

remotos.Evento.OnClientEvent:Connect(function(tipo, d)
	if tipo == "Aviso" then
		avisar(d)
	elseif tipo == "AreaAberta" then
		revelar(d.area)
	end
end)

-- a cada quadro ----------------------------------------------------
RunService.RenderStepped:Connect(function()
	local cinema = workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable
	gui.Enabled = not cinema
	local modo = UserInputService.PreferredInput
	local tecla = if modo == Enum.PreferredInput.Touch then "" elseif modo == Enum.PreferredInput.Gamepad then "  [Y]" else "  [Q]"
	-- o botao leva ate a melhor cadeira (ClienteCadeiras cuida do resto)
	botaoTreinar.Text = `💪 TREINAR{tecla}\nmelhor cadeira`
	botaoTreinar.Visible = not jogador:GetAttribute("NaCadeira") and not jogador:GetAttribute("MundoTreino")
end)

task.delay(6, function()
	if (jogador:GetAttribute("AreaMax") or 1) == 1 and jogador:GetAttribute("GuiaFeito") then -- quem e novo ja tem o guia
		avisar("Treine seu poder, faça gols e junte moedas para abrir o próximo campo!", 7)
	end
end)
