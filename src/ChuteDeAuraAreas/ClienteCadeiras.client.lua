-- Cadeira extensora: comandos e tela de quem esta treinando. Quem da poder e o servidor.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local pasta = script.Parent
local C = require(pasta:WaitForChild("ConfigCadeiras"))
local Areas = require(pasta:WaitForChild("ConfigAreas"))
local Visual = require(pasta:WaitForChild("VisualCadeira"))
local jogo = ReplicatedStorage:WaitForChild("ChuteDeAura")
local Interface = require(jogo:WaitForChild("Interface"))
local Config = require(jogo:WaitForChild("Config"))
local Efeitos = require(jogo:WaitForChild("Efeitos"))
local remoto = pasta:WaitForChild("Remotos"):WaitForChild("Cadeira")
local acaoTreinar = pasta:WaitForChild("ContextoAreas"):WaitForChild("Treinar")
local jogador = Players.LocalPlayer
local locais = workspace:WaitForChild("ChuteDeAuraAreasLocal")

local BRANCO, ESCURO = Color3.new(1, 1, 1), Color3.fromRGB(12, 12, 30)
local VERDE, OURO = Color3.fromRGB(70, 235, 120), Color3.fromRGB(255, 215, 70)
local IMPACTO = Font.fromEnum(Enum.Font.LuckiestGuy)

-- sons -------------------------------------------------------------
local saida = Instance.new("AudioDeviceOutput")
saida.Parent = locais
local sons = {}
for nome, s in { peso = { "action_jump_land.mp3", 0.7 }, perfeito = { "action_jump.mp3", 0.6 }, carga = { "action_get_up.mp3", 0.8 } } do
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

-- cadeiras de todo mundo ---------------------------------------------
local function minhaCadeira(todas)
	for _, v in todas do
		if v.minha then
			return v
		end
	end
	return nil
end
local todas = Visual.ligar(locais, function(v, chao)
	if (chao - workspace.CurrentCamera.CFrame.Position).Magnitude < 60 then
		Efeitos.onda(chao + Vector3.new(0, 0.1, 0), Vector3.yAxis, v.dados.peso, 3 + v.dados.raio * 2, 0.3, 0.3)
		if v.minha then
			tocar("peso", 1.25 - v.dados.raio * 0.4)
		end
	end
end)

-- tela ---------------------------------------------------------------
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
local function borda(pai, g, cor)
	novo("UIStroke", { Color = cor or ESCURO, Thickness = g, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, pai)
end
local function texto(pai, props)
	local t = novo("TextLabel", { BackgroundTransparency = 1, FontFace = Interface.FONTE, TextColor3 = BRANCO, TextSize = 20 }, pai)
	for k, v in props do
		t[k] = v
	end
	novo("UIStroke", { Color = ESCURO, Thickness = 2.5, LineJoinMode = Enum.LineJoinMode.Round }, t)
	return t
end

local gui = novo("ScreenGui", { Name = "ChuteDeAuraCadeira", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 7, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = false }, jogador:WaitForChild("PlayerGui"))
local quadro = novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
local info = novo("Frame", { Size = UDim2.fromOffset(470, 60), BackgroundTransparency = 1 }, quadro)
local nomeCarga = texto(info, { Position = UDim2.fromOffset(-85, 0), Size = UDim2.fromOffset(640, 30), TextSize = 23, TextScaled = true })
novo("UITextSizeConstraint", { MaxTextSize = 23 }, nomeCarga)
local trilho = novo("Frame", { Position = UDim2.fromOffset(35, 36), Size = UDim2.fromOffset(400, 20), BackgroundColor3 = ESCURO }, info)
canto(trilho, 10)
borda(trilho, 3)
local progresso = novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = OURO, BorderSizePixel = 0 }, trilho)
canto(progresso, 10)
local textoProgresso = texto(trilho, { Size = UDim2.fromScale(1, 1), TextSize = 18, ZIndex = 3 })

-- barra do tempo: treina sozinho; tocar quando o ponteiro passa no verde dobra a repeticao
local barra = novo("Frame", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(400, 26), BackgroundColor3 = Color3.fromRGB(70, 73, 95) }, quadro)
canto(barra, 10)
borda(barra, 4)
local zona = novo("Frame", { Position = UDim2.fromScale(C.PerfeitoDe / C.Ritmo, 0), Size = UDim2.fromScale((C.PerfeitoAte - C.PerfeitoDe) / C.Ritmo, 1), BackgroundColor3 = VERDE, BorderSizePixel = 0 }, barra)
borda(zona, 2, BRANCO)
local ponteiro = novo("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 10, 1, 14), BackgroundColor3 = BRANCO, ZIndex = 3 }, barra)
canto(ponteiro, 5)
borda(ponteiro, 3)

local esticar = Interface.botao(quadro, { Name = "Esticar", Size = UDim2.fromOffset(330, 88), Selectable = false, Text = "" }, Color3.fromRGB(30, 165, 235), 22)
local sair = Interface.botao(quadro, { Name = "Sair", Size = UDim2.fromOffset(126, 88), Text = "SAIR" }, Color3.fromRGB(230, 45, 70), 24)
local escalas = {}
for _, f in { info, barra, esticar, sair } do
	table.insert(escalas, novo("UIScale", {}, f))
end
local desceCamera = Vector3.zero

local aviso = texto(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromOffset(900, 90), TextSize = 46, FontFace = IMPACTO, Visible = false })
local escalaAviso = novo("UIScale", {}, aviso)
local tamanhoAviso, versaoAviso = 1, 0
local function avisar(t, cor, tempo)
	versaoAviso += 1
	local v = versaoAviso
	aviso.Text, aviso.TextColor3, aviso.Visible = t, cor, true
	escalaAviso.Scale = tamanhoAviso * 0.5
	TweenService:Create(escalaAviso, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = tamanhoAviso }):Play()
	task.delay(tempo, function()
		if v == versaoAviso then
			aviso.Visible = false
		end
	end)
end

local function ajustar()
	local tela = gui.AbsoluteSize
	if tela.Y < 1 then
		return
	end
	local toque = Interface.modoToque(tela.Y)
	local base = math.min(tela.X / 1280, tela.Y / 720)
	local s = if toque then math.max(base, 0.68) else math.max(base * Interface.fator(tela.Y), 0.5)
	tamanhoAviso = s
	for _, e in escalas do
		e.Scale = s
	end
	local m = if game:GetService("GuiService"):IsTenFootInterface() then tela.Y * 0.04 else 14
	if toque then
		-- polegar direito estica, esquerdo sai; o meio fica livre para ver a perna
		info.AnchorPoint, info.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 66 * s + 8)
		barra.Position = UDim2.new(0.5, 0, 1, -m)
		esticar.AnchorPoint, esticar.Position, esticar.Size = Vector2.new(1, 0.5), UDim2.new(1, -16, 0.43, 0), UDim2.fromOffset(230, 104)
		sair.AnchorPoint, sair.Position = Vector2.new(0, 0.5), UDim2.new(0, 16, 0.43, 0)
		desceCamera = Vector3.new(0, -1.6, 0)
	else
		info.AnchorPoint, info.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -m - 146 * s)
		barra.Position = UDim2.new(0.5, 0, 1, -m - 106 * s)
		esticar.AnchorPoint, esticar.Position, esticar.Size = Vector2.new(0, 1), UDim2.new(0.5, -235 * s, 1, -m), UDim2.fromOffset(330, 88)
		sair.AnchorPoint, sair.Position = Vector2.new(1, 1), UDim2.new(0.5, 235 * s, 1, -m)
		desceCamera = Vector3.new(0, -2.6, 0)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ajustar)
ajustar()

local function atualizarCarga()
	local v = minhaCadeira(todas)
	if not v then
		return
	end
	local poder = jogador:GetAttribute("Poder") or 1
	local carga = v.dados
	local id = jogador:GetAttribute("Craque")
	local craque = if id then Config.craque(id) else nil
	nomeCarga.Text = `{carga.nome} {C.numero(carga.kg)} KG  •  FORÇA x{C.numero(carga.vezes)}` .. (if craque then `  •  CRAQUE x{C.numero(Config.treinoCraque(craque))}` else "")
	nomeCarga.TextColor3 = carga.peso:Lerp(BRANCO, 0.35)
	local melhor = C.melhorCarga(carga.campo, poder)
	local proxima = C.Cargas[melhor + 1]
	if C.Cargas[melhor].vezes > carga.vezes then
		textoProgresso.Text = `Cadeira x{C.numero(C.Cargas[melhor].vezes)} liberada: saia e troque!`
		progresso.Size = UDim2.fromScale(1, 1)
	elseif proxima and proxima.campo == carga.campo then
		local de = C.Cargas[melhor].poder
		textoProgresso.Text = `Cadeira x{C.numero(proxima.vezes)}: {Areas.curto(poder)} / {Areas.curto(proxima.poder)} de poder`
		progresso.Size = UDim2.fromScale(math.clamp((poder - de) / (proxima.poder - de), 0, 1), 1)
	else
		textoProgresso.Text = if proxima then `Mais peso em: {Areas.Areas[proxima.campo].nome}` else "Peso máximo do jogo!"
		progresso.Size = UDim2.fromScale(1, 1)
	end
end
jogador:GetAttributeChangedSignal("Poder"):Connect(atualizarCarga)
jogador:GetAttributeChangedSignal("Craque"):Connect(atualizarCarga)

-- numero que sobe do pe
local function numero(t, cor, tamanho)
	local pe = jogador.Character and (jogador.Character:FindFirstChild("RightFoot") or jogador.Character:FindFirstChild("Right Leg"))
	if not pe then
		return
	end
	local p = novo("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2, Position = pe.Position + Vector3.new(0, 1, 0) }, locais)
	local g = novo("BillboardGui", { Size = UDim2.fromOffset(260, 60), AlwaysOnTop = true, LightInfluence = 0 }, p)
	texto(g, { Size = UDim2.fromScale(1, 1), Text = t, TextColor3 = cor, TextSize = tamanho, FontFace = IMPACTO })
	TweenService:Create(g, TweenInfo.new(0.8), { StudsOffsetWorldSpace = Vector3.new(0, 3, 0) }):Play()
	task.delay(0.85, p.Destroy, p)
end

-- comandos -------------------------------------------------------------
local contexto = novo("InputContext", { Name = "ContextoCadeira", Priority = 3500, Sink = true, Enabled = false }, gui)
local acaoEsticar = novo("InputAction", { Name = "Esticar", Type = Enum.InputActionType.Bool }, contexto)
for _, tecla in { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY } do
	novo("InputBinding", { Name = tecla.Name, KeyCode = tecla }, acaoEsticar)
end
novo("InputBinding", { Name = "Toque", UIButton = esticar }, acaoEsticar)

local tentou = -1 -- repeticao em que ja tocou: so uma chance de PERFEITO em cada
acaoEsticar.Pressed:Connect(function()
	local v = minhaCadeira(todas)
	if not v then
		return
	end
	local t = v:tempo()
	if t > 0.2 and t < C.Duracao and tentou ~= v.inicio then
		tentou = v.inicio
		if t >= C.PerfeitoDe and t <= C.PerfeitoAte then
			remoto:FireServer("Perfeito")
		else
			avisar(if t < C.PerfeitoDe then "CEDO!" else "TARDE!", Color3.fromRGB(255, 130, 100), 0.4)
		end
	end
end)

-- com o album ou outra janela aberta, nao senta nem mostra o painel do treino
local function janelaAberta()
	local tela = jogador.PlayerGui:FindFirstChild("ChuteDeAura")
	return tela ~= nil and tela:GetAttribute("JanelaAberta") == true
end

local function levantar()
	if jogador:GetAttribute("NaCadeira") then
		remoto:FireServer("Sair")
	end
end
UserInputService.JumpRequest:Connect(levantar) -- pular tambem levanta
sair.Activated:Connect(levantar)

-- o botao TREINAR leva ate a cadeira mais pesada que o jogador aguenta
acaoTreinar.Pressed:Connect(function()
	local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
	if raiz and not janelaAberta() and not jogador:GetAttribute("NaCadeira") and workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
		remoto:FireServer("Ir")
	end
end)

remoto.OnClientEvent:Connect(function(tipo, valor)
	if tipo == "Rep" then
		numero("+" .. C.numero(valor), BRANCO, 28)
	elseif tipo == "Perfeito" then
		numero("+" .. C.numero(valor), VERDE, 38)
		avisar("PERFEITO!", VERDE, 0.6)
		tocar("perfeito", 1.3)
		local pe = jogador.Character and (jogador.Character:FindFirstChild("RightFoot") or jogador.Character:FindFirstChild("Right Leg"))
		if pe then
			Efeitos.particulas(pe.Position, VERDE, 14, 0.6, 14)
		end
	elseif tipo == "NovaCarga" then
		local c = C.Cargas[valor]
		avisar(`{C.numero(c.kg)} KG LIBERADO!\nTROQUE PARA A CADEIRA x{C.numero(c.vezes)}`, c.peso:Lerp(BRANCO, 0.25), 2.6)
		tocar("carga", 1.1)
		atualizarCarga()
	elseif tipo == "Pesado" then
		local antes = gui.Enabled
		gui.Enabled = true
		quadro.Visible = antes
		avisar(`PESADO DEMAIS! PRECISA DE {Areas.curto(C.Cargas[valor].poder)} DE PODER`, OURO, 2)
		task.delay(2, function()
			if not jogador:GetAttribute("NaCadeira") then
				gui.Enabled = false
			end
		end)
	end
end)

-- senta e levanta ---------------------------------------------------------
-- a camera volta a seguir o boneco em qualquer saida: pular, botao Sair, viajar ou morrer
local ZOOM_MINIMO, ZOOM_MAXIMO = jogador.CameraMinZoomDistance, jogador.CameraMaxZoomDistance
local function soltarCamera()
	jogador.CameraMinZoomDistance, jogador.CameraMaxZoomDistance = ZOOM_MINIMO, ZOOM_MAXIMO
	local hum = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
	local cam = workspace.CurrentCamera
	if hum then
		hum.CameraOffset = Vector3.zero
		cam.CameraSubject = hum
	end
	cam.CameraType = Enum.CameraType.Custom
end
local sentou = false
local function trocar()
	local sim = jogador:GetAttribute("NaCadeira") == true
	if sim then
		local hum = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.CameraOffset = desceCamera -- deixa o peso acima do painel
		end
	elseif sentou then
		soltarCamera()
	end
	sentou = sim
	gui.Enabled, quadro.Visible = sim, sim
	contexto.Enabled = sim
	aviso.Visible = false
	ProximityPromptService.Enabled = not sim
	local tela = jogador.PlayerGui:FindFirstChild("ChuteDeAura")
	if tela then
		-- esconde o botao de chute e o menu enquanto treina
		tela:SetAttribute("NasAreas", sim or nil)
		tela:SetAttribute("ListaAreas", sim or nil)
	end
	if not sim then
		return
	end
	-- o atributo da cadeira pode chegar um pouco depois
	local v
	for _ = 1, 40 do
		v = minhaCadeira(todas)
		if v then
			break
		end
		task.wait(0.05)
	end
	if not v or not jogador:GetAttribute("NaCadeira") then
		return
	end
	atualizarCarga()
	-- mostra a perna e o peso de frente, um pouco de lado; depois a camera fica livre
	local s = v.assento.CFrame
	local cam = workspace.CurrentCamera
	jogador.CameraMaxZoomDistance = 13
	jogador.CameraMinZoomDistance = 13
	local olhar = CFrame.lookAt((s * CFrame.new(7.5, 4.5, -8)).Position, (s * CFrame.new(0, 1, 0)).Position)
	for _ = 1, 8 do -- insiste um pouco: a camera do jogo ainda esta acompanhando o corpo ate a cadeira
		if not jogador:GetAttribute("NaCadeira") then
			return -- ja saiu: soltarCamera cuidou de tudo
		end
		cam.CFrame = olhar
		RunService.PreRender:Wait()
	end
	task.wait(0.2)
	jogador.CameraMinZoomDistance, jogador.CameraMaxZoomDistance = ZOOM_MINIMO, ZOOM_MAXIMO
end
jogador:GetAttributeChangedSignal("NaCadeira"):Connect(trocar)
trocar()

RunService.PreRender:Connect(function()
	if not contexto.Enabled then
		return
	end
	quadro.Visible = not janelaAberta()
	local v = minhaCadeira(todas)
	local t = if v then v:tempo() else C.Ritmo
	ponteiro.Position = UDim2.fromScale(math.clamp(t / C.Ritmo, 0, 1), 0.5)
	local agora = v ~= nil and tentou ~= v.inicio and t >= C.PerfeitoDe and t <= C.PerfeitoAte
	local modo = UserInputService.PreferredInput
	local tecla = if modo == Enum.PreferredInput.Touch then "" elseif modo == Enum.PreferredInput.Gamepad then " [X]" else " [Q]"
	local t2 = if agora then "AGORA! x2" .. tecla else "TREINO AUTOMÁTICO\ntoque no verde: x2" .. tecla
	if esticar.Text ~= t2 then
		esticar.Text = t2
		esticar.BackgroundColor3 = if agora then Color3.fromRGB(40, 185, 75) else Color3.fromRGB(30, 165, 235)
	end
end)
