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
local CadeadoPortal = require(pasta:WaitForChild("CadeadoPortal"))
local jogador = Players.LocalPlayer
local mapa = workspace:WaitForChild("ChuteDeAuraAreas")

local BRANCO, ESCURO = Color3.new(1, 1, 1), Color3.fromRGB(20, 16, 44)
local OURO, VERDE, CINZA = Color3.fromRGB(255, 215, 70), Color3.fromRGB(50, 200, 95), Color3.fromRGB(95, 100, 125)
local FONTE, IMPACTO = Interface.FONTE or Font.fromEnum(Enum.Font.FredokaOne), Font.fromEnum(Enum.Font.LuckiestGuy)

local locais = Instance.new("Folder")
locais.Name = "ChuteDeAuraAreasLocal"
locais.Parent = workspace
CadeadoPortal.iniciar(locais)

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
-- O controle entra na lista ao abrir o painel e B devolve o foco ao campo.
local ctxAreas = novo("InputContext",{Name="ControleAreas",Priority=2200,Enabled=false,Sink=true},gui)
local voltar = novo("InputAction",{Type=Enum.InputActionType.Bool},ctxAreas)
novo("InputBinding",{KeyCode=Enum.KeyCode.ButtonB},voltar)
voltar.Pressed:Connect(function() painelBloco.Visible=false end)
fechar.NextSelectionDown = linhas[1]
for i,b in linhas do
	b.NextSelectionUp = linhas[i-1] or fechar
	b.NextSelectionDown = linhas[i+1] or fechar
end
painelBloco:GetPropertyChangedSignal("Visible"):Connect(function()
	ctxAreas.Enabled = painelBloco.Visible
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		game:GetService("GuiService").SelectedObject = if painelBloco.Visible then fechar else nil
	end
end)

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
		local limpo = jogador.PlayerGui:GetAttribute("HUDOculto") or jogador.PlayerGui:GetAttribute("OfertaAberta")
		avisoBloco.Visible = not janela and not limpo
		local emotes = jogador.PlayerGui:FindFirstChild("EmoteMenu")
		direita.Visible = not limpo and not janela and not listaAberta and not (emotes and emotes:GetAttribute("Ocupado"))
	end
	avisoBloco.ZIndex = 20
	jogador.PlayerGui:GetAttributeChangedSignal("HUDOculto"):Connect(organizar)
	jogador.PlayerGui:GetAttributeChangedSignal("OfertaAberta"):Connect(organizar)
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
			e = math.min(if Interface.modoToque(altura) then math.clamp(s,0.68,1) else s*0.85,(gui.AbsoluteSize.X-22)/620)
			b.f.Size = UDim2.fromOffset(620, math.min(640, (altura - 16) / e))
		end
		local pos = b.posicao(e)
		local largura = gui.AbsoluteSize.X
		if b.f == direita and Interface.modoToque(altura) then
			local base = math.min(largura/1280,altura/720)
			local retrato = largura < altura
			local cab = math.max(0.22,math.min(math.max(base,0.5),(largura-(if retrato then 14 else 158))/916))
			e = math.min(math.clamp(base,0.51,1),largura*0.31/220)
			pos = UDim2.new(1,-9,0,7+69*cab+3+64*math.min(math.max(cab,0.52),(largura-14)/700)+5+50*e)
		elseif b.f == direita and (game:GetService("GuiService"):IsTenFootInterface() or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad) then
			e = math.min(1.2,s)
			pos = UDim2.new(0.96,0,0.46,0)
		elseif b.f == avisoBloco then
			e = math.min(e,(largura-24)/760)
			pos = UDim2.fromScale(0.5,0.50)
		end
		b.escala.Scale = e
		b.f.Position = pos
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
	elseif p.Name == "Cadeado" or p.Name == "CadeadoArco" then
		-- Substituidos no cliente pelo cadeado 3D tematico e correntes 3D (CadeadoPortal)
		p.CanCollide = false
		p.Transparency = 1
	elseif abre <= max and (jogador:GetAttribute("CampoEmCena") ~= abre or revelada == abre) then
		p.CanCollide = false
		animar(p, 0.45, { Transparency = 1 })
	elseif p.Name == "Barreira" then
		p.CanCollide = true
		p.Transparency = 0.25
	end
end
local function atualizarPortoes()
	for _, p in mapa:GetDescendants() do
		if p:IsA("BasePart") then
			atualizarPortao(p)
		end
	end
	CadeadoPortal.sincronizar(jogador:GetAttribute("AreaMax") or 1, jogador:GetAttribute("CampoEmCena"), revelada)
end
mapa.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") then
		atualizarPortao(d.Parent)
	elseif d:IsA("BasePart") and d:GetAttribute("Abre") then
		atualizarPortao(d)
	end
end)

-- placares ---------------------------------------------------------
local Passes = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura"):WaitForChild("Passes"))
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
	poder = Passes.poderDoChute(jogador)
	for i, l in placas do
		local mais = not C.goleiroMaisForte(i, poder)
		l.Text = if mais then "VOCÊ É MAIS FORTE!" else `VOCÊ TEM {C.curto(poder)}: TREINE!`
		l.TextColor3 = if mais then Color3.fromRGB(110, 255, 150) else Color3.fromRGB(255, 125, 115)
	end
end
for _, nome in { "Poder", "Moedas", "PasseForca", "BoostChute", "BoostTudo", "AuraEquipada" } do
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
local ACENTOS = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ö"] = "Ö", ["ú"] = "Ú", ["ü"] = "Ü", ["ç"] = "Ç", ["ñ"] = "Ñ" }
local function maiusculas(nome)
	return (string.upper(nome):gsub(utf8.charpattern, ACENTOS))
end
-- cobre a tela por um instante com a cor do mundo e some aos poucos
local function clarao(cor, forca, duracao)
	local g = novo("ScreenGui", { Name = "ClaraoPortal", IgnoreGuiInset = true, DisplayOrder = 60, ResetOnSpawn = false }, jogador.PlayerGui)
	local f = novo("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = cor:Lerp(BRANCO, 0.35), BackgroundTransparency = 1 - (forca or 1) }, g)
	animar(f, duracao or 0.5, { BackgroundTransparency = 1 })
	task.delay((duracao or 0.5) + 0.08, g.Destroy, g)
end
-- O pedido de streaming pode acabar antes das arquibancadas chegarem.
-- Confere os grupos do servidor e aquece só os recursos visuais do destino.
local function prepararVista(id, esperado, centro, cameraAtiva)
	local estado = { pronto = false, encerrado = false }
	if workspace.StreamingEnabled then
		task.spawn(function()
			pcall(function() jogador:RequestStreamAroundAsync(centro, 5) end)
		end)
	end
	task.spawn(function()
		if not esperado or not esperado.Estadio then return end
		local function verificar()
			local destino = mapa:FindFirstChild("Campo"..id)
			if not destino then return nil end
			local recursos = {}
			for nome, total in esperado do
				local grupo = if nome == "Pista" then destino else destino:FindFirstChild(nome)
				if not grupo then return nil end
				local lista = if nome == "Pista" then grupo:GetChildren() else grupo:GetDescendants()
				if #lista < total then return nil end
				local n = 0
				for _, p in lista do
					if p:IsA("BasePart") then n += 1 end
					if p:IsA("MeshPart") or p:IsA("SpecialMesh") or p:IsA("Decal") or p:IsA("ImageLabel") then
						table.insert(recursos, p)
					end
				end
				if n < total then return nil end
			end
			return recursos
		end
		local limite = os.clock() + 10
		while not estado.encerrado and cameraAtiva() and os.clock() < limite do
			local recursos = verificar()
			if recursos then
				local completo = true
				local ok = pcall(function()
					game:GetService("ContentProvider"):PreloadAsync(recursos, function(_, status)
						if status ~= Enum.AssetFetchStatus.Success then completo = false end
					end)
				end)
				if not ok or not completo then return end
				RunService.RenderStepped:Wait()
				RunService.RenderStepped:Wait()
				if verificar() then
					estado.pronto = true
					return
				end
			end
			task.wait(0.16)
		end
	end)
	return estado
end

local function revelar(id, esperado)
	if emCena then return end
	emCena = true
	painelBloco.Visible = false
	local cam = workspace.CurrentCamera
	local char = jogador.Character
	local tipo, fov, inicio, foco = cam.CameraType, cam.FieldOfView, cam.CFrame, cam.Focus
	local campo = C.localChute(id)
	local centro = campo + Vector3.new(0, 0, -40)
	local portao = C.portal(id - 1, 1) + Vector3.new(0, 11.5, 0)
	local a = C.Areas[id]
	local dono = tipo ~= Enum.CameraType.Scriptable
	local calmo = Kit.calmo == true
	local cenaGui
	local function raiz()
		if not char or char ~= jogador.Character or cam ~= workspace.CurrentCamera
			or cam.CameraType ~= Enum.CameraType.Scriptable then return nil end
		return char:FindFirstChild("HumanoidRootPart")
	end
	local function posicionarCam(pos, alvo, zoom, rollGraus, tremor)
		local abalo = Vector3.zero
		local roll = if calmo then 0 else math.rad(rollGraus or 0)
		if not calmo and tremor and tremor > 0.001 then
			local ag = os.clock() * 48
			abalo = Vector3.new(0, math.cos(ag * 0.85), math.sin(ag)) * tremor
		end
		cam.CFrame = CFrame.lookAt(pos + abalo, alvo) * CFrame.Angles(0, 0, roll)
		cam.Focus = CFrame.new(alvo)
		cam.FieldOfView = zoom
	end
	local ok, err = pcall(function()
		if not dono then return end
		cam.CameraType = Enum.CameraType.Scriptable
		if workspace.StreamingEnabled then
			task.spawn(function() pcall(function() jogador:RequestStreamAroundAsync(portao, 1.5) end) end)
		end
		local vista = prepararVista(id, esperado, centro, raiz)

		-- Tarjas cinematograficas + carimbo do mundo novo
		cenaGui = novo("ScreenGui", { Name = "CenaAberturaMapa", IgnoreGuiInset = true, DisplayOrder = 55, ResetOnSpawn = false }, jogador.PlayerGui)
		local tarjaCima = novo("Frame", { AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.fromRGB(8, 8, 20), BorderSizePixel = 0 }, cenaGui)
		local tarjaBaixo = novo("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.fromRGB(8, 8, 20), BorderSizePixel = 0 }, cenaGui)
		animar(tarjaCima, 0.25, { Size = UDim2.fromScale(1, 0.075) })
		animar(tarjaBaixo, 0.25, { Size = UDim2.fromScale(1, 0.075) })

		local carimbo = novo("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.22), Size = UDim2.fromOffset(780, 120), BackgroundTransparency = 1, Visible = false }, cenaGui)
		local carimboEscala = novo("UIScale", { Scale = 0.01 }, carimbo)
		texto(carimbo, { Position = UDim2.fromScale(0, 0), Size = UDim2.new(1, 0, 0, 64), Text = `{a.icone} {maiusculas(a.nome)} ABERTA!`, TextSize = 48, FontFace = IMPACTO, TextScaled = true }, 5)
		texto(carimbo, { Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 34), Text = `⚽ GOLS x{C.curto(a.premio)}   •   🧤 {a.craque}`, TextSize = 24, TextColor3 = a.cor:Lerp(BRANCO, 0.2) }, 3.5)

		CadeadoPortal.iniciarCena(id)
		local aspecto = math.clamp(cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1), 0.48, 1)
		local alvoCadeado = portao + Vector3.new(-2.2, -0.1, 0)

		-- Cada campo e um mundo: de longe a camera corta com um clarao para a avenida do portal
		if (cam.CFrame.Position - portao).Magnitude > 700 then
			clarao(a.cor, if calmo then 0.25 else 0.7, 0.35)
			cam.CFrame = CFrame.lookAt(portao + Vector3.new(-34 / aspecto, -3.5, 14), alvoCadeado)
		end

		-- FASE 1 (0.62s): Orbita 3D low-angle vindo da avenida ate o close 3/4 com camera torta (-8 deg)
		local dePos = cam.CFrame.Position
		local deAlvo = cam.Focus.Position
		local deFov = cam.FieldOfView
		local fimPos1 = portao + Vector3.new(-13.8 / aspecto, -1.1, 4.6)
		local t = 0
		while t < 0.62 do
			t += RunService.RenderStepped:Wait()
			if not raiz() then return end
			local k = math.min(t / 0.62, 1)
			local s = 1 - (1 - k) ^ 3
			posicionarCam(dePos:Lerp(fimPos1, s), deAlvo:Lerp(alvoCadeado, s), deFov + (50 - deFov) * s, -8 * s, 0)
			CadeadoPortal.posar(id, CFrame.identity, Vector3.one, 0, 0, k * 0.38, 0, 0, nil)
		end

		-- FASE 2 (0.76s): Tensao 3D + 3 trancos crescentes com mola + rachaduras Neon + correntes vibrando
		local fimPos2 = portao + Vector3.new(-11.0 / aspecto, -0.4, 3.2)
		local trancos = { 0.08, 0.28, 0.48 }
		local trancoFeito = 0
		t = 0
		while t < 0.76 do
			t += RunService.RenderStepped:Wait()
			if not raiz() then return end
			local k = math.min(t / 0.76, 1)
			for i, inst in trancos do
				if i > trancoFeito and t >= inst then
					trancoFeito = i
					tocar("clique", 0.9 + i * 0.12)
					Efeitos.particulas(alvoCadeado + Vector3.new(-1.2, 0, 0), a.cor, 8 + i * 3, 0.45, 16)
				end
			end
			local sy, sz, sx, rx, dy = 1, 1, 1, 0, 0
			for i, inst in trancos do
				local dk = t - inst
				if dk >= 0 and dk < 0.18 then
					local amp = (0.11 + (i - 1) * 0.05) * math.exp(-dk * 15)
					local w = math.cos(dk * 46)
					sy += amp * w
					sz -= amp * 0.75 * w
					sx -= amp * 0.5 * w
					rx += (if i % 2 == 1 then 1 else -1) * 0.22 * math.exp(-dk * 12)
					dy += 0.55 * math.sin(math.clamp(dk / 0.14, 0, 1) * math.pi)
				end
			end
			local agacha = math.clamp((t - 0.63) / 0.13, 0, 1)
			if agacha > 0 then
				local kc = agacha ^ 3
				sy = sy + (0.78 - sy) * kc
				sz = sz + (1.22 - sz) * kc
				sx = sx + (1.18 - sx) * kc
				dy -= 0.45 * kc
				rx += math.sin(t * 115) * 0.08 * kc
			end
			local vib = if calmo then 0 else math.sin(t * 72) * 0.15 * k
			CadeadoPortal.posar(id, CFrame.new(0, dy, 0) * CFrame.Angles(rx, 0, 0), Vector3.new(sx, sy, sz), 0, 0, 0.38 + k * 0.62, k, vib, nil)
			local s = TweenService:GetValue(k, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			posicionarCam(fimPos1:Lerp(fimPos2, s), alvoCadeado, 50 - 7 * k - 2.5 * agacha, -8 - 3 * k, 0.05 + k * 0.16)
		end

		-- FASE 3 (0.40s): CLACK! Arco 3D salta +2.15 studs e gira +108 deg para fora em 3D!
		tocar("abre", 1.12)
		Efeitos.estrela(portao + Vector3.new(-2.4, 2.2, -1.45), BRANCO:Lerp(a.cor, 0.35), 8, 0.22)
		local fimPos3 = portao + Vector3.new(-11.8 / aspecto, 0.2, -2.0)
		t = 0
		while t < 0.40 do
			t += RunService.RenderStepped:Wait()
			if not raiz() then return end
			local k = math.min(t / 0.40, 1)
			local subida = 2.15 * CadeadoPortal.backOut(math.min(t / 0.17, 1), 2.4)
			local giro = math.rad(108) * CadeadoPortal.backOut(math.clamp((t - 0.04) / 0.23, 0, 1), 2.0)
			local rec = math.exp(-t * 11)
			local sy = 1 + 0.16 * rec * math.cos(t * 34)
			local sz = 1 - 0.12 * rec * math.cos(t * 34)
			local easeK = 1 - (1 - math.min(t * 5.5, 1)) ^ 3
			CadeadoPortal.posar(
				id,
				CFrame.new(0, -0.5 * rec, 0) * CFrame.Angles(-0.14 * easeK, -0.18 * easeK, 0),
				Vector3.new(1, sy, sz),
				subida,
				giro,
				1,
				1,
				0,
				nil
			)
			local s = TweenService:GetValue(k, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local punch = math.exp(-k * 7) * 5.2
			local roll = -11 * (1 - CadeadoPortal.backOut(math.min(k * 1.65, 1), 1.6))
			posicionarCam(fimPos2:Lerp(fimPos3, s), alvoCadeado + Vector3.new(0, 0.45, 0), 45 - punch, roll, math.exp(-k * 8) * 0.25)
		end

		-- FASE 4 (0.66s): Estouro 3D das correntes + barreira abre + VOO ATRAVESSANDO O ARO DO PORTAL!
		revelada = id
		atualizarPortoes()
		tocar("quebra", 0.88)
		Efeitos.onda(portao, Vector3.xAxis, a.cor, 26, 0.55)
		Efeitos.onda(portao, Vector3.xAxis, BRANCO, 18, 0.38)
		Efeitos.particulas(portao, a.cor, 44, 0.9, 36)
		if not calmo then
			clarao(BRANCO, 0.32, 0.16)
		end
		local cruzouFlash = false
		t = 0
		while t < 0.66 do
			t += RunService.RenderStepped:Wait()
			if not raiz() then return end
			local k = math.min(t / 0.66, 1)
			local dy = 7.5 * t - 0.5 * 52 * t * t
			CadeadoPortal.posar(
				id,
				CFrame.new(-8.5 * t, dy, -4.2 * t) * CFrame.Angles(-0.14 - t * 6.2, -0.18 + t * 4.5, t * 3.2),
				Vector3.one,
				2.15,
				math.rad(108),
				0.3,
				0,
				0,
				t
			)
			local voo = math.clamp((k - 0.16) / 0.84, 0, 1) ^ 3
			local camPos = fimPos3:Lerp(portao + Vector3.new(5.5, 0, 0), voo)
			local camAlvo = (alvoCadeado + Vector3.new(0, 0.45, 0)):Lerp(portao + Vector3.new(35, 0, 0), voo)
			posicionarCam(camPos, camAlvo, 46 + 32 * voo, math.sin(k * math.pi) * 3.5, math.exp(-k * 5) * 0.42)
			if not cruzouFlash and t >= 0.54 then
				cruzouFlash = true
				clarao(a.cor, if calmo then 0.45 else 0.92, 0.48)
			end
		end

		CadeadoPortal.encerrarCena(id, jogador:GetAttribute("AreaMax") or id, jogador:GetAttribute("CampoEmCena"), revelada)

		-- FASE 5: só revela a vista panorâmica com o estádio no aparelho.
		local cortina = novo("Frame", {
			Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 8,
			BackgroundColor3 = if calmo then ESCURO:Lerp(a.cor, 0.18) else a.cor:Lerp(BRANCO, 0.35),
		}, cenaGui)
		-- A câmera já está no destino quando o céu local troca por trás da transição.
		local craneInicio = centro + Vector3.new(-86, 196 / aspecto, 220)
		local alvoInicio = centro + Vector3.new(0, 9, -12)
		posicionarCam(craneInicio, alvoInicio, 68, 0, 0)
		local limiteVista = os.clock() + 5.5
		local espera = os.clock()
		local titulo
		while (not vista.pronto or os.clock() - espera < 0.12) and os.clock() < limiteVista do
			if not raiz() then return end
			if not titulo and os.clock() - espera > 0.22 then
				animar(cortina, 0.5, {BackgroundColor3 = ESCURO:Lerp(a.cor, 0.18)})
				titulo = texto(cortina, {
					ZIndex = 9, AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.49),
					Size = UDim2.fromScale(0.7,0.068), FontFace = IMPACTO, TextScaled = true,
					Text = maiusculas(a.nome),
				}, 3)
				local faixa = novo("Frame", {
					ZIndex = 9, AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.56),
					Size = UDim2.fromScale(0.02,0.005), BackgroundColor3 = a.cor, BorderSizePixel = 0,
				}, cortina)
				animar(faixa, 4.8, {Size=UDim2.fromScale(0.42,0.005)}, Enum.EasingStyle.Sine)
			end
			RunService.RenderStepped:Wait()
		end
		vista.encerrado = true
		-- Em conexão lenta, evita expor o mapa vazio e reencontra o jogador.
		local panoramica = vista.pronto
		if not panoramica and (not raiz() or C.areaEm(raiz().Position) ~= id) then return end
		local craneFim = campo + Vector3.new(-14, 48 / aspecto, 130)
		local alvoFim = campo + Vector3.new(0, 6, -55)
		local duracao = 2.55
		if not panoramica then
			local chegada = raiz().Position
			craneInicio, craneFim = chegada + Vector3.new(-6,11,22), chegada + Vector3.new(-2,8,18)
			alvoInicio, alvoFim = chegada + Vector3.new(0,2,-4), chegada + Vector3.new(0,2,-4)
			duracao = 1.1
		end
		posicionarCam(craneInicio, alvoInicio, 68, 0, 0)
		RunService.RenderStepped:Wait()
		if not raiz() then return end
		for _, item in cortina:GetChildren() do item:Destroy() end
		animar(cortina, 0.38, {BackgroundTransparency = 1})
		local mostrouCarimbo = false
		t = 0
		while t < duracao do
			t += RunService.RenderStepped:Wait()
			if not raiz() then return end
			local k = math.min(t / duracao, 1)
			local s = TweenService:GetValue(k, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local arco = if panoramica and not calmo then Vector3.new(19, 12, 0)*math.sin(s*math.pi) else Vector3.zero
			posicionarCam(craneInicio:Lerp(craneFim, s) + arco, alvoInicio:Lerp(alvoFim, s), 68 - 6*s, 0, 0)
			if not mostrouCarimbo and t >= 0.22 then
				mostrouCarimbo = true
				carimbo.Visible = true
				local sc = math.clamp(cam.ViewportSize.Y / 720, 0.55, 1.15)
				animar(carimboEscala, 0.34, { Scale = sc }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			end
		end

		-- FASE 6: Aguarda o teleporte replicado do servidor (em 4.95s) sem congelar a camera e pousa no jogador!
		local limite = os.clock() + 2.4
		local deriva = 0
		while raiz() and C.areaEm(raiz().Position) ~= id do
			local dt = RunService.RenderStepped:Wait()
			if os.clock() >= limite then return end
			deriva += dt
			posicionarCam(craneFim + Vector3.new(deriva * 4, -deriva * 3, -deriva * 4), alvoFim, 62, 0, 0)
		end

		local de = cam.CFrame.Position
		local alvoInicial = cam.Focus.Position
		local zoomDe = cam.FieldOfView
		local distancia = math.clamp((inicio.Position - foco.Position).Magnitude, 8, 19)
		local tempo = 0
		local recolheu = false
		while tempo < 1.12 do
			tempo += RunService.RenderStepped:Wait()
			local root = raiz()
			if not root then return end
			local k = math.min(1, tempo / 1.12)
			local s = TweenService:GetValue(k, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local alvo = root.Position + Vector3.new(0, 1.5, 0)
			local ponto = alvo + Vector3.new(0, 0.34, 0.94).Unit * distancia
			local olhar = alvoInicial:Lerp(alvo, s)
			cam.CFrame = CFrame.lookAt(de:Lerp(ponto, s), olhar)
			cam.Focus = CFrame.new(olhar)
			cam.FieldOfView = zoomDe + (fov - zoomDe) * s
			if not recolheu and k >= 0.65 then
				recolheu = true
				animar(tarjaCima, 0.35, { Size = UDim2.fromScale(1, 0) })
				animar(tarjaBaixo, 0.35, { Size = UDim2.fromScale(1, 0) })
				animar(carimboEscala, 0.25, { Scale = 0.01 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end
	end)
	if cenaGui and cenaGui.Parent then
		cenaGui:Destroy()
	end
	if dono and cam.Parent and cam.CameraType == Enum.CameraType.Scriptable then
		cam.FieldOfView = fov
		if not ok or jogador.Character ~= char then cam.CFrame, cam.Focus = inicio, foco end
		cam.CameraType = tipo
	end
	emCena = false
	revelada = id
	CadeadoPortal.encerrarCena(id, jogador:GetAttribute("AreaMax") or 1, jogador:GetAttribute("CampoEmCena"), revelada)
	atualizarPortoes()
	if not ok then warn("Cena de abertura", err) end
	avisar(`{a.icone} {maiusculas(a.nome)} ABERTA! Gols valem x{C.curto(a.premio)}`, 5)
end

remotos.Evento.OnClientEvent:Connect(function(tipo, d)
	if tipo == "Aviso" then
		avisar(d)
	elseif tipo == "AreaAberta" then
		revelar(d.area, d.estadio)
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
