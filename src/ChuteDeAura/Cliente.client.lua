-- Chute de Aura: tela, camera, efeitos e revelacao. O resultado vem sempre do servidor.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local pasta = script.Parent
local Config = require(pasta:WaitForChild("Config"))
local Clube = require(pasta:WaitForChild("Clube"))
local Modelos = require(pasta:WaitForChild("Modelos"))
local Interface = require(pasta:WaitForChild("Interface"))
local Ofertas = require(pasta:WaitForChild("OfertasUI")) -- pop-ups dos boosts de Robux
local Efeitos = require(pasta:WaitForChild("Efeitos"))
local Goleiro = require(pasta:WaitForChild("Goleiro"))
local AberturaOvo = require(pasta:WaitForChild("AberturaOvo"))
local Poses = require(pasta:WaitForChild("Poses"))
local TelaExtra = require(pasta:WaitForChild("TelaExtra"))
local RedeViva = require(pasta:WaitForChild("RedeViva"))
local FestaGol = require(pasta:WaitForChild("FestaGol"))
local ShowChute = require(pasta:WaitForChild("ShowChute"))
local ZonasVoo = require(pasta:WaitForChild("ZonasVoo"))
local VooEspacial = require(pasta:WaitForChild("VooEspacial"))
local PlacarSorte = require(pasta:WaitForChild("PlacarSorte"))
local AnimaCraque = require(pasta:WaitForChild("AnimaCraque"))
local RoletaCraque = require(pasta:WaitForChild("RoletaCraque"))
local EntradaSecreto = require(pasta:WaitForChild("EntradaSecreto"))
local CenaGol = require(pasta:WaitForChild("CenaGol"))
local Passes = require(pasta:WaitForChild("Passes"))
local Auras = require(game:GetService("ReplicatedStorage"):WaitForChild("SistemaAuras"):WaitForChild("AurasCliente"))
local remotos = pasta:WaitForChild("Remotos")
local ctxChute = pasta:WaitForChild("ContextoChute")
local ctxVoo = pasta:WaitForChild("ContextoVoo")
local acaoChute = ctxChute:WaitForChild("Chute")
local acaoCurva = ctxVoo:WaitForChild("Curva")
local jogador = Players.LocalPlayer
local mapa = workspace:WaitForChild("ChuteDeAura")
local mapaAreas = workspace:WaitForChild("ChuteDeAuraAreas")

-- campo em que o jogador esta: cada area tem circulo, gol e goleiro proprios
local Areas = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))
local campo = 1
local alcance = Config.LarguraGoleiro -- quanto o goleiro alcanca neste chute (vem do servidor)
local function localChute()
	return Areas.localChute(campo)
end
local function posicaoBola(p, x, forca)
	return Areas.posicaoBola(p, x, forca, campo)
end
local vooGoleiro = nil -- chute que o goleiro esta tentando pegar: { mudancas, t, inicio, duracao, defesa }
local xGoleiroVisto = nil
local function goleiroEm(t)
	local v = vooGoleiro
	return Areas.goleiroNoVoo(v.mudancas, t, v.inicio, v.duracao, campo, v.defesa)
end
-- onde desenhar o goleiro: seguindo a bola no chute, andando de um lado para o outro no resto do tempo
local function goleiroAgora(dt)
	local alvo = if vooGoleiro then goleiroEm(vooGoleiro.t) else Areas.goleiroX(workspace:GetServerTimeNow(), campo)
	local passo = (if vooGoleiro then 60 else 26) * dt -- sem pulos ao trocar de um para o outro
	xGoleiroVisto = if xGoleiroVisto then xGoleiroVisto + math.clamp(alvo - xGoleiroVisto, -passo, passo) else alvo
	return xGoleiroVisto
end
local ui = TelaExtra.completar(Interface.criar())
acaoChute:WaitForChild("Toque").UIButton = ui.chutar

local efeitos = Instance.new("Folder")
efeitos.Name = "ChuteDeAuraLocal"
efeitos.Parent = workspace
Efeitos.iniciar(efeitos)
local particulas, onda = Efeitos.particulas, Efeitos.onda

local estado = "livre" -- livre, carregando, esperando, voo, revelacao
local inicioCarga = 0
local resultado = nil
local toqueDirecao = 0
local tremor = 0
local versao = 0
local goleiro -- criado mais abaixo
local emRaspao = false
local goleiroPreso = nil -- posicao do goleiro enquanto ele segura a bola

-- sons -------------------------------------------------------------
local tocar = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura"):WaitForChild("SomEstadio")).tocar

-- efeitos ----------------------------------------------------------
local function clarao(cor, forca)
	if ui.semVFX or ui.calmo then return end
	ui.clarao.BackgroundColor3 = cor
	ui.clarao.BackgroundTransparency = 1 - math.min(forca, 0.38)
	TweenService:Create(ui.clarao, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
end

local function anel(pos, cor)
	local m = Instance.new("Model")
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color = Enum.Material.Neon, cor
		p.Size = Vector3.new(Config.RaioAnel * 0.42, 0.5, 0.5)
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, a) * CFrame.new(0, Config.RaioAnel, 0)
		p.Parent = m
	end
	m.Parent = efeitos
	return m
end

-- corre ate a bola durante o preparo; a pose do chute vem do atributo "Chutando"
local function correrParaBola(de, k, tipo)
	local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
	if raiz and de then
		raiz.CFrame = ShowChute.correr(tipo, de, localChute(), k)
		raiz.AssemblyLinearVelocity = Vector3.zero
	end
end

local festaPet = setmetatable({}, { __mode = "k" }) -- quando o craque de cada jogador comecou a comemorar
local function ouvirPoses(p)
	p:GetAttributeChangedSignal("Chutando"):Connect(function()
		local inicio = p:GetAttribute("Chutando")
		if p.Character and inicio then
			local tipo = p:GetAttribute("TipoChute") or "normal"
			Poses.tocar(p.Character, "chute_" .. tipo, inicio - Config.preparo(tipo) - workspace:GetServerTimeNow())
			-- o meu show comeca no voar, que ja sabe a cor da bola; os dos outros so quando estao perto
			local raiz = p.Character:FindFirstChild("HumanoidRootPart")
			if p ~= jogador and raiz and (raiz.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 130 then
				ShowChute.tocar(p.Character, tipo, Auras.cor(p), inicio, Areas.localChute(Areas.areaEm(raiz.Position)) + Vector3.new(0, 2, 0), false, true)
			end
		end
	end)
	p:GetAttributeChangedSignal("Gols"):Connect(function()
		if p ~= jogador and p.Character and (p:GetAttribute("Gols") or 0) > 0 then
			Poses.tocar(p.Character, "comemorar")
			festaPet[p] = os.clock()
		end
	end)
end
Players.PlayerAdded:Connect(ouvirPoses)
for _, p in Players:GetPlayers() do
	ouvirPoses(p)
end

-- camera -----------------------------------------------------------
local function cam()
	return workspace.CurrentCamera
end
local function posicionar(origem, alvo, fov)
	local c = cam()
	c.CameraType = Enum.CameraType.Scriptable
	-- tremor macio (ruido) em vez de sorteio; some para quem pediu menos movimento
	local forca, agora = if ui.calmo then 0 else tremor, os.clock() * 17
	local abalo = Vector3.new(math.noise(agora, 0.5), math.noise(agora, 7.5), math.noise(agora, 15.5)) * forca * 1.3
	c.CFrame = CFrame.lookAt(origem + abalo, alvo + abalo * 0.5) * CFrame.Angles(0, 0, math.noise(agora, 23.5) * forca * 0.05)
	c.FieldOfView = fov
end
-- mistura a camera de agora com uma anterior (corte suave)
local function misturar(de, fov, k)
	if k < 1 then
		local c = cam()
		k = 1 - (1 - k) ^ 3
		c.CFrame = de:Lerp(c.CFrame, k)
		c.FieldOfView = fov + (c.FieldOfView - fov) * k
	end
end
local fovCampo = 70
local function devolverCamera()
	local c = cam()
	c.CameraType = Enum.CameraType.Custom
	c.FieldOfView = fovCampo
end
-- sem chute nem cena, camera presa e imovel e defeito: devolve ao jogador.
-- (as ferramentas de teste do Studio prendem a camera se rodam durante o fim do chute)
local CAMERA_PRESA = 1 -- segundos parada antes de devolver
local presaDesde, presaEm = nil, nil
local function soltarCameraPresa()
	local c = cam()
	if estado ~= "livre" or c.CameraType ~= Enum.CameraType.Scriptable
		or jogador.PlayerGui:FindFirstChild("CenaAberturaMapa") or c.CFrame ~= presaEm then
		presaDesde, presaEm = os.clock(), c.CFrame
	elseif os.clock() - presaDesde > CAMERA_PRESA then
		devolverCamera()
	end
end

-- quem morre e renasce com a camera presa numa cena (chute, craque, fusao, mapa novo) fica com ela seguindo o corpo antigo,
-- que ja nao existe. Vale para qualquer cena: assim que a camera e solta, volta a seguir o personagem de agora.
local function seguirPersonagem()
	local c = cam()
	local alvo = c.CameraSubject
	if c.CameraType == Enum.CameraType.Custom and not (alvo and alvo:IsDescendantOf(workspace)) then
		local hum = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum:IsDescendantOf(workspace) then
			c.CameraSubject = hum
		end
	end
end

local passoSalvo
local function travar(sim)
	local hum = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
	if not hum then
		passoSalvo = nil
		return
	end
	if sim and not passoSalvo then
		passoSalvo = hum.WalkSpeed
		hum.WalkSpeed = 0
	elseif not sim and passoSalvo then
		hum.WalkSpeed = passoSalvo
		passoSalvo = nil
	end
end

local ouvindoPular = nil
local function pararDePular()
	if ouvindoPular then
		ouvindoPular:Disconnect()
		ouvindoPular = nil
	end
	ui.dicaPular(false)
end

local function liberar()
	estado = "livre"
	pararDePular()
	goleiroPreso, vooGoleiro = nil, nil
	ctxVoo.Enabled = false
	ui.setas.Visible = false
	ui.barra.Visible = false
	ui.cinema(false)
	ui.suspense(nil)
	AberturaOvo.suspense(false)
	if jogador.Character then
		Poses.parar(jogador.Character, "carregar")
	end
	tremor = 0
	travar(false)
	devolverCamera()
end

local function noCirculo()
	local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
	return raiz ~= nil and ((raiz.Position - localChute()) * Vector3.new(1, 0, 1)).Magnitude <= Config.DistanciaMaxima
end

-- chute ------------------------------------------------------------
local soltarEm = nil -- passes de chute perfeito e automatico: ponto da barra em que o chute sai sozinho
local function carregar(sozinho)
	if estado ~= "livre" or ui.gui:GetAttribute("JanelaAberta") or not noCirculo() then
		return
	end
	soltarEm = if Passes.ativo(jogador, "PassePerfeito") then (Config.ArcoIrisMin + Config.ArcoIrisMax) / 2 elseif sozinho then 0.6 + math.random() * 0.36 else nil
	fovCampo = cam().FieldOfView
	estado = "carregando"
	inicioCarga = os.clock()
	ui.barra.Visible = true
	Poses.tocar(jogador.Character, "carregar")
	remotos.Carregar:FireServer()
end

local function soltar()
	if estado ~= "carregando" then
		return
	end
	estado = "esperando"
	versao += 1
	local v = versao
	remotos.Chutar:FireServer(os.clock() - inicioCarga)
	task.delay(3, function()
		if estado == "esperando" and v == versao then
			liberar()
		end
	end)
end

acaoChute.Pressed:Connect(function() carregar(false) end)
acaoChute.Released:Connect(function()
	if not soltarEm then
		soltar()
	end
end)

-- passe de chute automatico: parado no circulo, chuta de novo sozinho. Andar ou abrir uma janela interrompe.
local paradoDesde = os.clock()
local function chutarSozinho()
	local hum = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
	if estado ~= "livre" or not hum or hum.MoveDirection.Magnitude > 0.05 or not Passes.ativo(jogador, "PasseAutoChute")
		or jogador:GetAttribute("NaCadeira") or not noCirculo() then
		paradoDesde = os.clock()
	elseif os.clock() - paradoDesde > 1.2 then
		paradoDesde = os.clock()
		carregar(true)
	end
end

local function dedo(botao, valor)
	botao.MouseButton1Down:Connect(function() toqueDirecao = valor end)
	botao.MouseButton1Up:Connect(function() toqueDirecao = 0 end)
	botao.MouseLeave:Connect(function() toqueDirecao = 0 end)
end
dedo(ui.esquerda, -1)
dedo(ui.direita, 1)

local MOTIVOS = {
	FRACO = "Chute fraco! Solte perto da zona verde.",
	FORA = "Pra fora! Volte para o meio no final.",
	DEFENDEU = "O goleiro pegou! Ele segue a bola: mude de lado na última hora.",
}

-- passe CRAQUES EM TRIPLO: depois da revelacao, os tres aparecem lado a lado (o mais raro no meio)
local function mostrarTrio(trio, centro)
	local BRANCO = Color3.new(1, 1, 1)
	local modelos, cores, sair = {}, {}, false
	for i, info in trio do
		local craque = Config.craque(info.craque)
		local r = Config.Raridades[craque.raridade]
		local m = Modelos.craque(craque.id, 0.2)
		local g = Instance.new("BillboardGui")
		g.Size, g.StudsOffsetWorldSpace, g.AlwaysOnTop, g.LightInfluence = UDim2.fromScale(4.6, 2.1), Vector3.new(0, 7.1, 0), true, 0
		for k, linha in { { if info.novo then "NOVO!" else `x{info.quantidade}`, if info.novo then Color3.fromRGB(255, 215, 60) else BRANCO }, { craque.nome, BRANCO }, { r.nome, r.cor } } do
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency, t.TextScaled, t.FontFace = 1, true, Interface.FONTE
			t.Position, t.Size = UDim2.fromScale(0, (k - 1) / 3), UDim2.fromScale(1, 0.32)
			t.Text, t.TextColor3 = linha[1], linha[2]
			local traco = Instance.new("UIStroke")
			traco.Thickness, traco.Color = 2.5, Color3.fromRGB(12, 12, 30)
			traco.Parent = t
			t.Parent = g
		end
		g.Adornee, g.Parent = m.PrimaryPart, efeitos -- fora do modelo: o ScaleTo aumentaria o texto junto
		m.Parent = efeitos
		table.insert(cores, r.cor)
		modelos[i] = { m = m, g = g, x = (if #trio==2 then (if i==1 then -2.7 else 2.7) else ({ 0, -5.4, 5.4 })[i] or 0), atraso = (i - 1) * 0.18, festa = AnimaCraque.festa(craque.id), cor = r.cor, pousou = false }
	end
	table.insert(cores, BRANCO)
	ui.cinema(true)
	clarao(BRANCO, if ui.calmo then 0.08 else 0.45)
	ui.confete(cores, 30)
	tocar("torcida", 1.1)
	local toque = UserInputService.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.E or i.KeyCode == Enum.KeyCode.ButtonX then
			sair = true
		end
	end)
	local tela = cam().ViewportSize
	local longe = math.max(1, 1.45 / (tela.X / math.max(tela.Y, 1))) -- celular em pe: afasta para caber os tres
	local t = 0
	while t < 3.4 and not (sair and t > 1) do
		local dt = RunService.RenderStepped:Wait()
		t += dt
		tremor = math.max(tremor - dt * 2, 0)
		for _, x in modelos do
			local k = math.clamp((t - x.atraso) / 0.45, 0, 1)
			x.m:ScaleTo(0.2 + 0.85 * TweenService:GetValue(k, Enum.EasingStyle.Back, Enum.EasingDirection.Out))
			AnimaCraque.comemorar(x.m, CFrame.new(centro + Vector3.new(x.x, -5.2 + 5 * k * (1 - k), 0)) * CFrame.Angles(0, math.pi * (3 - 2 * k), 0), x.festa, math.max(t - x.atraso - 0.45, 0))
			if k == 1 and not x.pousou then
				x.pousou = true
				tremor = math.max(tremor, 0.3)
				tocar("racha", 0.8 + x.atraso)
				onda(centro + Vector3.new(x.x, -5, 0), Vector3.yAxis, x.cor, 12)
			end
		end
		posicionar(centro + Vector3.new(0, 1.5, (17 - t * 0.35) * longe), centro + Vector3.new(0, -0.9, 0), 52)
	end
	toque:Disconnect()
	for _, x in modelos do
		x.g:Destroy()
		x.m:Destroy()
	end
	ui.cinema(false)
end

-- O ovo treme e racha: a luz cresce com a raridade, mas nada na tela conta qual e. Depois abre numa silhueta preta
-- numa roleta com as raridades, para na dele, sobe o "1 em X" e so entao mostra o craque. placar (opcional) e o PlacarSorte da subida ao espaco.
-- pulado = true: vai direto para o craque (quem pulou a cena completa)
local function revelar(r, placar, pulado)
	estado = "revelacao"
	local BRANCO = Color3.new(1, 1, 1)
	local craque = Config.craque(r.craque)
	local raridade = Config.Raridades[craque.raridade]
	local ordem = raridade.ordem
	local centro = localChute() + Vector3.new(0, ZonasVoo.AlturaRetorno, -136)
	local camPos = centro + Vector3.new(0, 1.5, 15)
	local total = Config.tempoOvo(ordem)
	local batidas = math.clamp(ordem, 3, 5)
	local intervalo = total / (batidas + 0.7)
	-- craque repetido: um toque (ou o ajuste "pular repetidos") vai direto para ele
	local pular = pulado == true or (not r.novo and ui.pularRepetidos == true)
	if not r.novo and not pular then
		local desdeQuando = os.clock()
		ui.dicaPular(true)
		ouvindoPular = UserInputService.InputBegan:Connect(function(i)
			local vale = i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.E or i.KeyCode == Enum.KeyCode.ButtonX
			if vale and os.clock() - desdeQuando > 0.3 then
				pular = true
				pararDePular()
			end
		end)
	end
	placar = placar or PlacarSorte.nova(ui)
	if (r.furo or 0) > 0 then
		placar:reduzir(r.mult)
	else
		placar:esconder()
	end
	ui.cinema(true)
	AberturaOvo.suspense(true)
	local cena = RoletaCraque.nova(craque, ui, placar, efeitos)
	if not pular then
		cena:preparar() -- monta as silhuetas enquanto o ovo racha
		if ordem == 6 then
			EntradaSecreto.preparar(campo)
		end
	end
	local ovo = Modelos.bola(2.6, false, campo)
	ovo.Parent = efeitos
	local luz = Instance.new("PointLight")
	luz.Range, luz.Brightness = 22, 0
	luz.Parent = ovo.PrimaryPart
	local t, batida = 0, 0
	local mola, molaV, caiu = 0.12, 0, false -- estica e achata o ovo
	local doEspaco = (r.furo or 0) > 0 -- ja caiu do ceu: so cresce ate o tamanho do ovo
	if doEspaco then
		mola, molaV, caiu = 0, -5, true
	end
	local pe = Vector3.new(0, 3.25, 0) -- balanca apoiado na ponta de baixo
	while t < total and not pular do
		local dt = RunService.RenderStepped:Wait()
		t += dt
		tremor = math.max(tremor - dt * 2.5, 0)
		local n = math.min(math.floor(t / intervalo), batidas)
		if n > batida then
			batida = n
			-- a energia vai do branco ao dourado em todo ovo; a cor da raridade so aparece no "1 em X"
			local cor = BRANCO:Lerp(Color3.fromRGB(255, 205, 60), n / batidas)
			local energia = 1 + (ordem - 1) * 0.14 * n / batidas
			AberturaOvo.rachar(ovo, 2.6, math.floor((2 + n) * energia), cor)
			AberturaOvo.pintarRachaduras(ovo, cor)
			tremor = (0.2 + n * 0.12) * energia
			molaV = 5 + n
			luz.Color, luz.Brightness = cor, n * 1.5 * energia
			particulas(centro, cor, math.floor(14 * n * energia), 0.6 + n * 0.2, 25)
			onda(centro, Vector3.zAxis, cor, (8 + n * 4) * energia)
			tocar("casca", 0.8 + n * 0.12)
			tocar("racha", 0.7 + n * 0.2)
		end
		local desde = t - batida * intervalo
		local final = math.clamp((t - total + 0.42) / 0.42, 0, 1) -- quase abrindo
		-- cai do alto e quica
		local alto = if doEspaco then 0 else 9 * math.max(1 - (t / 0.2) ^ 2, 0)
		if not caiu and t >= 0.2 then
			caiu = true
			molaV, tremor = -7, 0.3
			tocar("racha", 1.3)
			onda(centro - pe, Vector3.yAxis, BRANCO, 14)
		end
		-- encolhe um pouco antes de cada batida e muito antes de abrir
		local falta = (batida + 1) * intervalo - t
		local alvo = if t > total - 0.09 then -0.34 elseif final > 0 then 0.1 * final elseif batida < batidas and falta < 0.14 and caiu then -0.2 else 0
		local passo = math.min(dt, 1 / 30)
		molaV += ((alvo - mola) * 520 - molaV * 17) * passo
		mola = math.clamp(mola + molaV * passo, -0.32, 0.32)
		local calma = if ui.calmo then 0.35 else 1
		local balanco = math.sin(t * 60) * 0.03 * t / total
		if batida > 0 then
			balanco += math.sin(desde * 36) * 0.36 * math.exp(-desde * 6.5) * (if batida % 2 == 0 then -1 else 1)
			local k = math.min(desde / 0.26, 1)
			alto += 4 * k * (1 - k) * 0.9
		end
		balanco = (balanco + math.sin(t * 82) * 0.15 * final) * calma
		luz.Brightness = math.max(luz.Brightness, final * 12)
		local chegou = if doEspaco then 1 - 0.385 * (1 - math.min(t / 0.22, 1)) ^ 2 else 1 -- do tamanho da bola ao do ovo
		alto += pe.Y * (1 - chegou)
		local cresce = (1 + 0.12 * final) * chegou
		AberturaOvo.posar(ovo, CFrame.new(centro - pe + Vector3.new(0, alto, 0)) * CFrame.Angles(0, balanco * 0.6, balanco) * CFrame.new(pe * (1 + mola) * cresce), Vector3.new(1 - mola * 0.6, 1 + mola, 1 - mola * 0.6) * cresce)
		local soco = if batida > 0 then 5 * math.exp(-desde * 9) * calma else 0
		posicionar(camPos - Vector3.new(0, 0, t / total * 4.4), centro, 62 - t / total * 11 - soco)
	end
	ovo:Destroy()
	ui.suspense(nil)
	AberturaOvo.suspense(false)

	-- o ovo abre numa roleta de silhuetas, carimba a raridade quando para na do craque e so entao o mostra
	tocar("explode", 1.25)
	clarao(BRANCO, if ui.calmo then 0.08 else 0.5)
	cena:abrir(centro)
	particulas(centro - Vector3.new(0, 0, 3), Color3.fromRGB(255, 225, 130), 30, 0.9, 50)
	onda(centro, Vector3.zAxis, BRANCO, 26)
	for i = 1, 12 do
		local caco = Instance.new("Part")
		caco.Size = Vector3.new(1.3, 1.6, 0.25)
		caco.Material = Enum.Material.SmoothPlastic
		caco.Color = if i % 3 == 0 then Color3.fromRGB(28, 30, 48) else Color3.fromRGB(250, 250, 255)
		caco.CanCollide, caco.CanQuery, caco.CanTouch = false, false, false
		caco.CFrame = CFrame.new(centro) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		caco.Parent = efeitos
		caco.AssemblyLinearVelocity = Vector3.new(math.random(-32, 32), math.random(12, 42), math.random(-24, 8))
		caco.AssemblyAngularVelocity = Vector3.new(math.random(-15, 15), math.random(-15, 15), 0)
		task.delay(1.6, caco.Destroy, caco)
	end
	if ordem == 6 then
		EntradaSecreto.exibir({
			r = r, craque = craque, raridade = raridade, campo = campo,
			centro = centro, camPos = camPos, localChute = localChute(),
			ui = ui, placar = placar, cena = cena, efeitos = efeitos,
			tocar = tocar, clarao = clarao, posicionar = posicionar,
			tremer = function(v) tremor = math.max(tremor, v) end,
			decairTremor = function(dt, taxa) tremor = math.max(tremor - dt * (taxa or 2), 0) end,
			pular = function() return pular end,
			pararDePular = pararDePular,
		})
		if r.trio then
			mostrarTrio(r.trio, centro)
		end
		if jogador.Character then
			Poses.tocar(jogador.Character, "comemorar")
		end
		festaPet[jogador] = os.clock()
		return
	end
	local tempoSilhueta = Config.tempoSilhueta(ordem)
	local fundo, roda = AberturaOvo.raios(centro + Vector3.new(0, -1.5, -5), BRANCO, 22 + ordem * 2, efeitos)
	local function pintarRaios(cor)
		for i, raio in roda:GetChildren() do
			raio.BackgroundColor3 = if i % 2 == 1 then cor else cor:Lerp(BRANCO, 0.6)
		end
	end
	placar:escuro(true)
	-- a roleta sai do mesmo tempo da silhueta: o servidor usa o Config.tempoSilhueta para soltar o premio
	local gasto = cena:girar({
		base = CFrame.new(centro + Vector3.new(0, -5.2, 0)) * CFrame.Angles(0, math.pi, 0),
		duracao = tempoSilhueta - RoletaCraque.Parada[ordem],
		ordem = ordem,
		pular = function()
			return pular
		end,
		aoTrocar = function(cor, k)
			pintarRaios(cor)
			tremor = math.max(tremor, 0.08 + 0.16 * k)
			tocar("clique", 0.85 + 0.3 * k)
		end,
		quadro = function(k, dt, soco)
			tremor = math.max(tremor - dt * 2.2, 0)
			roda.Rotation += dt * (150 - 110 * k)
			posicionar(camPos + Vector3.new(0, 0, 0.6), centro - Vector3.new(0, 0.4, 0), 55 - 3 * soco)
		end,
	})
	tempoSilhueta = math.max(tempoSilhueta - gasto, 1) -- se o aparelho travar na roleta, a parada ainda da para ler
	local sombra = cena:sombra()
	local pulso = 0.1 + ordem * 0.02
	if not pular then -- parou nele
		cena:parar(tempoSilhueta, function(k, cor, virou, fim) -- o "1 em X" subindo
			tocar("anel", 0.75 + 0.95 * k)
			if virou or fim then
				pulso = 0.09 + 0.05 * k
				tremor = math.max(tremor, 0.15 + 0.1 * ordem * k)
				tocar("bate", 0.65 + 0.4 * k)
				onda(centro - Vector3.new(0, 0, 3), Vector3.zAxis, cor, 14 + 3 * ordem * k)
			end
		end)
		pintarRaios(raridade.cor)
		tocar("abre", 0.9)
		tocar("bate", 0.6 + ordem * 0.07)
		clarao(raridade.cor:Lerp(BRANCO, 0.35), if ui.calmo then 0.05 else 0.25 + ordem * 0.03)
		onda(centro - Vector3.new(0, 0, 3), Vector3.zAxis, raridade.cor, 20 + ordem * 3)
		tremor = math.max(tremor, 0.3 + ordem * 0.08)
	end
	t = 0
	while t < tempoSilhueta and not pular do
		local dt = RunService.RenderStepped:Wait()
		t += dt
		tremor = math.max(tremor - dt * 2.2, 0)
		pulso *= math.exp(-9 * dt)
		roda.Rotation += dt * 60
		local k = math.min(t / 0.22, 1)
		sombra:ScaleTo((0.3 + 0.95 * TweenService:GetValue(k, Enum.EasingStyle.Back, Enum.EasingDirection.Out)) * (1 + (if ui.calmo then 0 else pulso)))
		AnimaCraque.parado(sombra, CFrame.new(centro + Vector3.new(0, -5.2, 0)) * CFrame.Angles(0, math.pi + math.sin(t * 2.2) * 0.35, 0), t, dt, 15)
		-- corpo inteiro acima da tarja, com o texto livre em cima
		posicionar(camPos + Vector3.new(0, 0, 0.6 - 1.6 * t / tempoSilhueta), centro - Vector3.new(0, 0.4, 0), 55 - (if ui.calmo then 0 else 4 * t / tempoSilhueta + 18 * pulso))
	end
	sombra:Destroy()
	placar:escuro(false)

	-- clarao e o craque de verdade
	tocar("explode", if ordem >= 4 then 0.75 else 1.15)
	tocar("torcida", if ordem >= 4 then 0.95 else 1.1)
	clarao(BRANCO:Lerp(raridade.cor, 0.3), if ui.calmo then 0.1 else math.min(0.75 + ordem * 0.05, 1))
	-- o brilho nasce atras do craque e dura pouco, para nao tapar o rosto dele
	Efeitos.estrela(centro - Vector3.new(0, 1, 9), raridade.cor, 9 + ordem, 0.14)
	particulas(centro - Vector3.new(0, 0, 3), raridade.cor, 26 + ordem * 10, 0.9, 60)
	onda(centro, Vector3.zAxis, raridade.cor, 24 + ordem * 5)
	onda(centro - Vector3.new(0, 4, 0), Vector3.yAxis, raridade.cor, 34)
	ui.confete({ raridade.cor, raridade.cor:Lerp(BRANCO, 0.6), Color3.fromRGB(255, 220, 80), BRANCO }, 18 + ordem * 12)
	tremor = 0.4 + ordem * 0.1
	ui.mostrarTitulo("", nil, BRANCO, 0) -- tira da tela o titulo do gol, se ainda estiver la
	cena:cartao(r, pular)
	local modelo = Modelos.craque(craque.id, 0.2)
	modelo.Parent = efeitos
	t = 0
	local pagou, pousou = false, false
	local festa = AnimaCraque.festa(craque.id)
	local POUSO = 0.65
	while t < (if pular then 1.1 else 3.4) do
		local dt = RunService.RenderStepped:Wait()
		t += dt
		tremor = math.max(tremor - dt * 2, 0)
		roda.Rotation += dt * 40
		-- salta girando, cai de frente para a camera (camera em +Z) e comemora
		local k = math.min(t / POUSO, 1)
		if not pousou then
			modelo:ScaleTo(0.2 + 1.05 * TweenService:GetValue(k, Enum.EasingStyle.Back, Enum.EasingDirection.Out))
		end
		local cf = CFrame.new(centro + Vector3.new(0, -5.2 + 4 * k * (1 - k) * 1.5 + 1.2 * (1 - k), 0)) * CFrame.Angles(0, math.pi + (1 - k) * (1 - k) * math.pi * 4, 0)
		AnimaCraque.comemorar(modelo, cf, festa, t - POUSO)
		if k == 1 and not pousou then
			pousou = true
			tremor = math.max(tremor, 0.45)
			tocar("racha", 0.75)
			onda(centro - Vector3.new(0, 5, 0), Vector3.yAxis, raridade.cor, 20)
			particulas(centro - Vector3.new(0, 4.8, 0), BRANCO, 16, 0.7, 20)
		end
		local solta = 1 - (1 - math.min(t / 0.5, 1)) ^ 3
		posicionar(camPos - Vector3.new(0, 0, 0.8 + math.max(t - 0.5, 0) * 0.35), centro + Vector3.new(0, 1.3, 0), 46 + 14 * solta) -- corpo inteiro em baixo, titulo em cima
		if t > (if pular then 0.35 else 1.35) and not pagou then
			pagou = true
			placar:esconder() -- o placar de moedas volta para o mesmo lugar
			ui.cinema(false)
			ui.voarMoedas(5 + ordem * 2)
		end
	end
	pararDePular()
	placar:esconder()
	cena:limpar()
	modelo:Destroy()
	fundo:Destroy()
	if r.trio then
		mostrarTrio(r.trio, centro)
	end
	if jogador.Character then
		Poses.tocar(jogador.Character, "comemorar")
	end
	festaPet[jogador] = os.clock()
end

-- CENA COMPLETA do craque Secreto (modulo CenaGol): o personagem do jogador refaz o chute, a bola vai ao espaco e o craque joga
-- num campo proprio. O premio ja esta guardado no servidor. Devolve "fim", "pulou" ou nil (nil = usar a entrada de sempre).
local function cenaDoSecreto(r)
	if not Config.CenaCompleta[r.craque] or r.craque ~= CenaGol.CRAQUE or ui.calmo or (not r.novo and ui.pularRepetidos) then
		return nil
	end
	estado = "revelacao"
	tremor = 0
	local acabou = false
	local ok, tocou, motivo = pcall(CenaGol.tocar, true, function() acabou = true end, {
		r = r, sorte = r.mult, podePular = not r.novo, leve = jogador:GetAttribute("GraficosLeves") == true,
	})
	if not ok or not tocou then
		CenaGol.parar()
		if motivo == "pulou" then
			return "pulou"
		end
		warn("[ChuteDeAura] cena do Secreto: " .. tostring(if ok then motivo else tocou))
		return nil
	end
	while CenaGol.rodando() do
		RunService.RenderStepped:Wait()
	end
	cam().CameraType = Enum.CameraType.Scriptable -- ate o liberar() devolver a camera
	return if acabou then "fim" elseif r.novo then nil else "pulou"
end
local function fecharCenaSecreto(r)
	ui.cinema(false)
	ui.voarMoedas(17)
	if r.trio then
		mostrarTrio(r.trio, localChute() + Vector3.new(0, ZonasVoo.AlturaRetorno, -136))
	end
	if jogador.Character then
		Poses.tocar(jogador.Character, "comemorar")
	end
	festaPet[jogador] = os.clock()
end

-- a rede com fisica do campo em que estou; troca quando mudo de campo
local rede, redeCampo
local function prepararRede()
	local lugar = if campo == 1 then mapa else mapaAreas:FindFirstChild("Campo" .. campo)
	local gol = lugar and lugar:FindFirstChild("Gol")
	if rede and redeCampo == campo then
		rede:consertar() -- fecha o buraco do gol anterior
	end
	if redeCampo ~= campo or not gol then
		if rede then
			rede:destruir()
			rede = nil
		end
		redeCampo = campo
		if gol then
			rede = RedeViva.nova(gol, (localChute() - Vector3.new(0, 0, Config.Comprimento)) * Vector3.new(1, 0, 1), efeitos)
		end
	end
	return gol
end

local function voar(dados)
	estado = "voo"
	campo, alcance = dados.area, dados.alcance
	resultado = nil
	local gol = prepararRede()
	ui.barra.Visible = false
	ctxVoo.Enabled = not dados.super
	travar(true)
	local bola = Modelos.bola(1.6, dados.dourada, dados.area)
	bola.Parent = efeitos
	local cor = if dados.arcoIris then Color3.fromRGB(255, 110, 225) elseif dados.dourada then Color3.fromRGB(255, 200, 50) elseif dados.perfeito then Color3.fromRGB(80, 255, 150) else Auras.cor(jogador)
	local aneis = {}
	for i, p in Config.PosicaoAneis do
		if not dados.super and p < Config.fimVoo(dados.forca) then
			aneis[i] = anel(posicaoBola(p, dados.aneis[i], dados.forca), Color3.fromRGB(80, 225, 255))
		end
	end

	-- preparo: camera baixa atras da bola
	local raizJogador = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
	local deOnde = raizJogador and raizJogador.CFrame
	local inicioBola = posicaoBola(0, 0, dados.forca)
	bola:PivotTo(CFrame.new(inicioBola))
	local t, desdeJa = 0, 0
	local camDe, fovDe = cam().CFrame, cam().FieldOfView
	local tipo = dados.tipo or "normal"
	local preparo = Config.preparo(tipo)
	local corpo = jogador.Character and (jogador.Character:FindFirstChild("UpperTorso") or raizJogador)
	local sequencia = ShowChute.sortearCamera(ui.calmo)
	local vooCamera = ShowChute.sortearVoo(ui.calmo)
	local energia = ShowChute.roteiro(tipo).energia
	if jogador.Character then
		ShowChute.tocar(jogador.Character, tipo, cor, dados.inicio, inicioBola, true, ui.calmo, tocar)
	end
	while workspace:GetServerTimeNow() < dados.inicio do
		local dt = RunService.RenderStepped:Wait()
		desdeJa += dt
		t = math.clamp(preparo - (dados.inicio - workspace:GetServerTimeNow()), 0, preparo)
		local k = t / preparo
		correrParaBola(deOnde, k, tipo)
		if energia then -- o chao treme enquanto junta energia
			tremor = if k < energia then 0.12 + k * 0.7 else math.max(tremor - dt * 1.5, 0)
		end
		posicionar(ShowChute.camera(sequencia, tipo, k, inicioBola, if corpo and corpo.Parent then corpo.Position else inicioBola))
		if not sequencia[1].corta then
			misturar(camDe, fovDe, desdeJa / 0.28)
		end
	end
	ui.setas.Visible = not dados.super -- so depois da corrida, para a cena ficar limpa
	tocar("chute", if dados.perfeito then 0.94 else 1)
	tremor = if dados.perfeito then 0.9 else 0.4
	if dados.perfeito then
		-- primeiro se ve o ovo amassado no pe; a explosao vem quando ele sai
		task.delay(0.1, Efeitos.impacto, inicioBola, cor, dados.forca, true)
	else
		Efeitos.impacto(inicioBola, cor, dados.forca, false)
	end
	if dados.super then
		tremor = 1.3
		clarao(cor, if ui.calmo then 0.08 else 0.22)
		ui.mostrarTitulo("SUPERCHUTE!", "Ninguém segura essa bola!", Color3.fromRGB(255, 120, 60), 0.9)
	elseif dados.arcoIris then
		tremor = 1.1
		clarao(cor, if ui.calmo then 0.08 else 0.2)
		local ouro = if dados.dourada then "  •  Moedas x3" else ""
		ui.mostrarTitulo("PERFECT KICK!", (if dados.defesa.certeiro then "Mais sorte, mas esse goleiro é mais forte!" else "Gol quase certo e mais sorte") .. ouro, nil, 1.2)
	elseif dados.perfeito then
		clarao(Color3.fromRGB(120, 255, 170), if ui.calmo then 0.06 else 0.14)
		ui.mostrarTitulo("GREAT KICK!", if dados.dourada then "BOLA DOURADA! Moedas x3" else "Mais sorte e moedas em dobro", Color3.fromRGB(80, 255, 140), 1)
	else
		local bom = dados.forca >= Config.GreatMin
		local dica = if dados.dourada then "BOLA DOURADA! Moedas x3" elseif bom then "Solte no verde para chutar melhor" else "Solte mais perto do verde"
		ui.mostrarTitulo(if bom then "GOOD KICK!" else "BAD KICK!", dica, if bom then Color3.fromRGB(255, 215, 50) else Color3.fromRGB(255, 75, 85), 1)
	end
	local n=jogador:GetAttribute("Renascimentos") or 0
	local faixa=Clube.faixa(n)
 local especial=if faixa then faixa.cor else cor
	local apagarRastro = Efeitos.rastro(bola, especial, dados.perfeito, dados.dourada)
	local proximoVento = 0.15

	-- chute perfeito: a imagem congela no contato e depois alcanca o relogio do servidor.
	-- So muda o desenho; a conta do jogo (p, x, comandos) segue o tempo real.
	local CONGELA, ALCANCA = 0.1, 0.42
	if dados.super then
		CONGELA, ALCANCA = 0.05, 0.2
	end
	local function tempoVisto(s)
		if not dados.perfeito or s >= ALCANCA then
			return s
		elseif s < CONGELA then
			return s * 0.15
		end
		local k = (s - CONGELA) / (ALCANCA - CONGELA)
		return CONGELA * 0.15 + (s - CONGELA * 0.15) * k * k * (3 - 2 * k)
	end
	local solta = if dados.perfeito then CONGELA else 0.03 -- a camera so larga o jogador depois do contato
	-- >>> AJUSTE AQUI <<< segundos em que a camera fica em quem chutou, para a pose aparecer, antes de seguir a bola.
	-- O superchute chega na rede em Config.DuracaoSuper, entao segura menos.
	local SEGURA, SEGUE = 0.4, 0.38
	if dados.super then
		SEGURA, SEGUE = 0.18, 0.2
	end
	local segurando, larga = corpo ~= nil, solta
	camDe, fovDe = cam().CFrame, cam().FieldOfView
	local inclina = 0
	local x, p, enviado = 0, 0, 0
	local mudancas = {}
	local duracao, fim = dados.duracao or Config.duracaoVoo(dados.forca), Config.fimVoo(dados.forca)
	-- Somente a imagem desacelera. A direção e o placar continuam no relógio do servidor.
	local function toquePossivel(lateral, gx)
		if ui.calmo or dados.super or fim ~= 1 or not rede then return nil end
		if Areas.julgar(dados.forca,lateral,gx,alcance) ~= "GOL" then return nil end
		local poder = Passes.poderDoChute(jogador, Config.ForcaInicial)
		if not Goleiro.raspao(dados,math.abs(lateral-gx),poder,Areas.Areas[campo].goleiro,Areas.AlcanceNormal) then return nil end
		local lado = if lateral >= gx then 1 else -1
		local alvo = posicaoBola(1,lateral,dados.forca)
		local raio = if bola.PrimaryPart then bola.PrimaryPart.Size.X/2 else 1.6
		return {lado=lado,ponto=alvo + Vector3.new(-lado*(raio-0.075),0.25,1.55)}
	end
	local toque, ultimaPos
	local function mostrarToque(info, origem, destino, gx)
		local cameraInicial, zoom = cam().CFrame, cam().FieldOfView
		local lado = info.lado
		local contato = destino + Vector3.new(0,0.25,1.55)
		local quadro = cam().ViewportSize
		local recuo = 5.7 / math.clamp(quadro.X/math.max(1,quadro.Y),0.55,1)
		local angulo = Vector3.new(-0.32*lado,0.56,0.76).Unit
		local tempo, anterior, bateu = 0, -0.16, false
		local function suavizar(t)
			t = math.clamp(t,0,1)
			return t*t*(3-2*t)
		end
		goleiro.salto = nil
		goleiro:mirar(0.16,destino,gx,false,info)
		while tempo < 1.06 and bola.Parent do
			local dt = RunService.RenderStepped:Wait()
			if resultado and not resultado.gol then return end
			tempo = math.min(1.06,tempo+dt)
			if not bateu and tempo >= 0.62 then
				if not resultado and os.clock()-dados.inicio-duracao < 1.25 then
					tempo = 0.61
				elseif not resultado then
					return
				else
					tempo, bateu = 0.62,true
				end
			end
			local a = math.min(tempo/0.62,1)
			local b = math.max(0,(tempo-0.62)/0.44)
			local progresso = 1-(1-a)^2
			local relogio = -0.16*(1-progresso) + 0.095*b
			goleiro.salto.t = anterior
			goleiro:atualizar(math.max(0,relogio-anterior),gx,false)
			anterior = relogio
			local pos = origem:Lerp(contato,progresso):Lerp(destino,b*b)
			pos += Vector3.new(lado*0.12,0.09,0)*math.sin(math.pi*b)
			bola:PivotTo(CFrame.new(pos)*CFrame.Angles(-30+(pos.Z-destino.Z)*30/Config.Comprimento,0,0))
			local abrir = suavizar((b-0.28)/0.72)
			local mira = info.ponto:Lerp(pos,0.18+abrir*0.56)
			local olho = mira + angulo*(recuo+abrir*4.5+0.8*(1-a))
			posicionar(olho,mira,35+abrir*16)
			misturar(cameraInicial,zoom,tempo/0.54)
			if tempo == 0.62 then tocar("bate",1.28) end
		end
	end
	vooGoleiro = if dados.super then nil else { mudancas = mudancas, t = 0, inicio = dados.inicio, duracao = duracao, defesa = dados.defesa }
	t = 0
	while p < fim do
		local dt = RunService.RenderStepped:Wait()
		local tAntes = t
		t = math.max(workspace:GetServerTimeNow() - dados.inicio, t)
		local direcao = if dados.super then 0 elseif toqueDirecao ~= 0 then toqueDirecao else acaoCurva:GetState().X
		if math.abs(direcao) < 0.15 then
			direcao = 0
		end
		if math.abs(direcao - enviado) > 0.1 or (direcao == 0 and enviado ~= 0) then
			enviado = direcao
			table.insert(mudancas, { t = tAntes, direcao = direcao })
			remotos.Direcao:FireServer(direcao, tAntes)
		end
		local antes = p
		p = math.min(t / duracao, fim)
		x = Config.simularX(mudancas, p * duracao)
		if vooGoleiro then
			vooGoleiro.t = p * duracao
		end
		local visto = tempoVisto(t)
		local pv = math.min(visto / duracao, fim)
		if vooGoleiro and p > 0.90 then
			toque = toquePossivel(x,goleiroEm(duracao))
			if toque then
				local k = (p-0.9)*10
				pv -= (7/Config.Comprimento)*k*k
			end
		end
		local pos = if dados.super then inicioBola:Lerp(posicaoBola(1, 0, dados.forca), pv) else posicaoBola(pv, if visto < t then Config.simularX(mudancas, visto) else x, dados.forca)
		ultimaPos = pos
		for i, m in aneis do
			m:PivotTo(m:GetPivot() * CFrame.Angles(0, 0, dt * 1.6))
			if antes < Config.PosicaoAneis[i] and p >= Config.PosicaoAneis[i] then
				if math.abs(Config.simularX(mudancas, Config.PosicaoAneis[i] * duracao) - dados.aneis[i]) <= Config.RaioAnel then
					tocar("anel", 1 + i * 0.2)
					onda(pos, Vector3.zAxis, Color3.fromRGB(80, 225, 255), 20)
					particulas(pos, Color3.fromRGB(80, 225, 255), 25, 0.8, 30)
					tremor = 0.4
				end
				m:Destroy()
			end
		end
		if dados.perfeito and t > proximoVento then
			proximoVento = t + 0.2
			onda(pos + Vector3.new(0, 0, 2), Vector3.zAxis, cor:Lerp(Color3.new(1, 1, 1), 0.3), 11, 0.35, 0.5)
		end
		-- o goleiro arma e pula para o lado em que a bola vai chegar
		local falta = (1 - p) * duracao
		local xGoleiro = if vooGoleiro then goleiroEm(duracao) else Areas.goleiroX(dados.inicio + duracao, campo)
		if fim == 1 and falta > 0 and falta < 0.6 and math.abs(x - xGoleiro) < 18 then
			local previsao = toquePossivel(x,xGoleiro)
			local resto = if previsao then falta + 0.16*math.max(0,1-falta/0.48) else falta
			goleiro:mirar(resto, posicaoBola(1, x, dados.forca), xGoleiro, not dados.super and Areas.julgar(dados.forca, x, xGoleiro, alcance) == "DEFENDEU",previsao)
		end
		tremor = math.max(tremor - dt * 1.8, 0)
		-- amassa no contato, estica na saida e volta ao normal
		local achata = if t < solta then -0.34 else 0.4 * math.exp(-(t - solta) * 9)
		inclina += (enviado - inclina) * (1 - math.exp(-7 * dt))
		AberturaOvo.posar(bola, CFrame.new(pos) * CFrame.Angles(-pv * 30, 0, inclina * -0.4), Vector3.new(1 - achata * 0.4, 1 - achata * 0.4, 1 + achata))
		-- cada chute segue a bola de um jeito; perto do gol todas voltam para a mesma camera
		local volta = math.clamp((pv - 0.62) / 0.28, 0, 1)
		volta = volta * volta * (3 - 2 * volta)
		if segurando and t < SEGURA and corpo and corpo.Parent then
			local k = math.clamp(t / 0.3, 0, 1)
			local para = corpo.Position - camDe.Position
			local mira = camDe.LookVector:Lerp(para.Unit, 0.8 * k * k * (3 - 2 * k))
			posicionar(camDe.Position, camDe.Position + mira * para.Magnitude, fovDe)
			continue
		elseif segurando then -- larga daqui, de onde a camera estiver
			segurando = false
			larga = math.max(solta, t)
			camDe = cam().CFrame
		end
		posicionar(pos + Vector3.new(-x * 0.12, vooCamera[1] + (4.5 - vooCamera[1]) * volta, vooCamera[2] + (17 - vooCamera[2]) * volta), pos + Vector3.new(0, 0, -20), 72 + math.min(t * 8, 14) + vooCamera[3] * (1 - volta))
		if not ui.calmo then
			cam().CFrame *= CFrame.Angles(0, 0, inclina * -0.045) -- a camera deita na curva
		end
		misturar(camDe, fovDe, math.max(t - larga, 0) / SEGUE)
	end
	for _, m in aneis do
		m:Destroy()
	end
	ui.setas.Visible = false
	ctxVoo.Enabled = false
	-- mostra na hora o que aconteceu; o servidor confirma com a mesma conta
	local desfecho = if dados.super then "GOL" else Areas.julgar(dados.forca, x, goleiroEm(duracao), alcance)
	local final = posicaoBola(fim, x, dados.forca)
	if desfecho == "DEFENDEU" then
		goleiroPreso = goleiroEm(duracao)
		apagarRastro()
		Efeitos.estrela(final, Color3.fromRGB(255, 170, 60), 9, 0.18)
		onda(final, Vector3.zAxis, Color3.fromRGB(255, 200, 90), 14)
		tremor = 0.4
		tocar("racha", 0.8)
		particulas(final, Color3.fromRGB(255, 170, 60), 18, 0.8, 22)
	end
	local function limparRastro()
		if apagarRastro then
			apagarRastro()
			apagarRastro = nil
		end
	end
	local cena -- a festa comeca na hora; o servidor confirma logo depois
	local function comecarFesta()
		limparRastro()
		cena = FestaGol.nova({
			rede = rede, bola = bola, gol = gol, cor = cor, x = x, perfeito = dados.perfeito, dourada = dados.dourada, ui = ui, pasta = efeitos,
			furo = dados.furo, quase = dados.quase, super = dados.super,
			base = (localChute() - Vector3.new(0, 0, Config.Comprimento)) * Vector3.new(1, 0, 1),
			velocidade = Vector3.new(enviado * 9, 4, -(36 + 50 * math.min(dados.forcaEfetiva / dados.resistencia / Config.LimiteTensao, 1))), -- chute fraco mal estica a rede
			tocar = tocar, posicionar = posicionar, tremer = function(v) tremor = math.max(tremor, v) end,
		})
	end
	if desfecho == "GOL" and rede then
		if toque and ultimaPos then
			limparRastro()
			emRaspao = true
			tremor = 0
			local ok, erro = xpcall(mostrarToque,debug.traceback,toque,ultimaPos,final,goleiroEm(duracao))
			emRaspao = false
			if not ok then warn("Raspão na luva",erro) end
		end
		if not resultado or resultado.gol then comecarFesta() end
	end
	local espera = os.clock()
	while (not resultado and os.clock() - espera < 2) or os.clock() - espera < 0.25 do
		local dt = RunService.RenderStepped:Wait()
		tremor = math.max(tremor - dt * 2, 0)
		if cena then
			cena:quadro(dt)
			continue
		end
		local s = os.clock() - espera
		local pos = final
		if desfecho == "DEFENDEU" then
			-- agarra: a bola gruda nas luvas e cai junto com o goleiro
			local k = math.min(s / 0.12, 1)
			pos = final:Lerp(goleiro.maos + Vector3.new(0, 0, 0.7), k)
		elseif desfecho == "GOL" then
			pos = final - Vector3.new(0, math.min(s * 6, 3), math.min(s * 40, 6.5)) -- para na rede
		elseif desfecho == "FORA" then
			pos = final - Vector3.new(0, 0, s * 50)
		end
		bola:PivotTo(CFrame.new(pos))
		posicionar(final + Vector3.new(-x * 0.12, 4.5, 17), final + Vector3.new(0, 0, -20), 86)
	end
	vooGoleiro = nil
	local r = resultado
	if cena and not (r and r.gol) then -- o servidor nao confirmou
		cena:acabar()
		cena = nil
		ui.cinema(false)
	end
	if r and r.motivo == "DEFENDEU" and goleiroPreso then
		-- o goleiro segura a bola para todo mundo ver
		local con
		con = RunService.PreRender:Connect(function()
			if bola.Parent and goleiroPreso then
				bola:PivotTo(CFrame.new(goleiro.maos + Vector3.new(0, 0, 0.7)))
			else
				con:Disconnect()
				bola:Destroy()
			end
		end)
	elseif not (r and r.gol) then
		bola:Destroy()
	end
	if not r then
		return
	end
	if r.gol then
		if not cena and rede then
			comecarFesta()
		end
		local arq = if campo == 1 then mapa:FindFirstChild("Arquibancada") else mapaAreas:FindFirstChild("Campo" .. campo)
		if arq and arq:FindFirstChild("Torcida") then
			Efeitos.torcidaPula(arq.Torcida, final, 3.2)
		end
		if cena then
			cena:confirmar(r)
			local acabou = false
			while not acabou do
				local dt = RunService.RenderStepped:Wait()
				tremor = math.max(tremor - dt * 1.6, 0)
				acabou = cena:quadro(dt)
			end
			cena:acabar()
		end
		-- a rede furou: a bola sobe, a distancia decide a sorte e ela despenca na frente do gol
		local placar
		local visto = if r.craque then cenaDoSecreto(r) else nil
		if not visto and (r.furo or 0) > 0 then
			local destino = localChute() + Vector3.new(0, ZonasVoo.AlturaRetorno, -136)
			local cancelado
			tremor = 0
			if VooEspacial.exibir and r.plano then
				Ofertas.espaco(campo)
				placar,cancelado = VooEspacial.exibir({
					plano=r.plano,bola=bola,furo=r.furo,mult=r.mult,fatorSorte=r.fatorSorte,recorde=r.recorde,
					cor=cor,ui=ui,pasta=efeitos,destino=destino,
					camFinal=destino+Vector3.new(0,1.5,15),tocar=tocar,
				})
				Ofertas.esconder("Sorte")
			else
				warn("[ChuteDeAura] Plano ou controlador de voo indisponível")
			end
			if cancelado then
				bola:Destroy()
				if rede then rede:consertar() end
				return
			end
		end
		bola:Destroy()
		if r.craque then
			if visto == "fim" then
				fecharCenaSecreto(r)
			else
				revelar(r, placar, visto == "pulou")
			end
			Ofertas.gol(r.moedas)
			if r.cheia then ui.mostrarFaixa("Mochila cheia! Venda repetidos em Time > Vender.") end
		else
			if placar then placar:esconder() end
			ui.mostrarTitulo("GOL!",`+{r.moedas} moedas  •  +{r.cristais} cristais\nMochila cheia! Venda repetidos em Time > Vender.`,Color3.fromRGB(255,207,77),3)
			task.wait(0.9)
		end
		-- a rede furada se costura sozinha (ou antes, se vier outro chute)
		if rede and rede.furou then
			local furada = rede
			task.delay(Config.ResetRede, function()
				if furada == rede and (estado == "livre" or estado == "carregando") then
					furada:consertar()
				end
			end)
		end
	else
		tremor = 0
		local titulo, motivo = "QUASE!", MOTIVOS[r.motivo]
		if r.motivo == "DEFENDEU" and dados.defesa and dados.defesa.certeiro then
			local a = Areas.Areas[campo]
			titulo = "GOLEIRO MAIS FORTE!"
			motivo = `{a.craque} tem força {Areas.curto(a.goleiro)} e você tem {Areas.curto(Passes.poderDoChute(jogador, Config.ForcaInicial))}. Treine mais!`
		end
		ui.mostrarTitulo(titulo, motivo .. `\n+{r.moedas} moedas`, Color3.fromRGB(255, 130, 100), if titulo == "QUASE!" then 1.6 else 2.4)
		task.wait(0.9)
	end
end

local function atualizar()
	local moedas = jogador:GetAttribute("Moedas") or 0
	local sorte, seq = jogador:GetAttribute("Sorte") or 0, jogador:GetAttribute("Sequencia") or 0
	ui.atualizarPlacar(moedas, jogador:GetAttribute("Cristais") or 0, seq, Auras.equipada(jogador))
	local maxima = sorte >= Config.SorteMaxima
	ui.sorte.Text = if maxima then "🍀 SORTE MÁXIMA" else `🍀 SORTE Nv {sorte}\n💵 {TelaExtra.curto(Config.custoSorte(sorte))}`
	ui.podeMelhorar(not maxima and moedas >= Config.custoSorte(sorte))
	local tem, total, equipado = 0, 0, jogador:GetAttribute("Craque")
	for _, c in Config.Craques do
		local q = jogador:GetAttribute("Tem_" .. c.id) or 0
		ui.cartas[c.id].mostrar(q, equipado == c.id)
		total += if c.exclusivo or c.aposentado then 0 else 1
		tem += if q > 0 and not c.exclusivo and not c.aposentado then 1 else 0
	end
	ui.painelTitulo.Text = `ÁLBUM DE CRAQUES  {tem}/{total}`
	ui.mostrarChances(campo or 1, jogador:GetAttribute("MultSorte") or 1, { jogador:GetAttribute("SemEpico") or 0, jogador:GetAttribute("SemLendario") or 0, jogador:GetAttribute("SemMitico") or 0 })
end
-- varios atributos mudam juntos (a colecao inteira ao entrar): redesenha uma vez so
local vaiAtualizar = false
jogador.AttributeChanged:Connect(function()
	if not vaiAtualizar then
		vaiAtualizar = true
		task.defer(function()
			vaiAtualizar = false
			atualizar()
		end)
	end
end)
atualizar()

ui.sorte.Activated:Connect(function() remotos.Melhorar:FireServer() end)
ui.album.Activated:Connect(function() ui.abrirPainel(not ui.painel.Visible) end)
ui.fechar.Activated:Connect(function() ui.abrirPainel(false) end)
function ui.aoEquipar(id)
	remotos.Equipar:FireServer(id) -- poe este craque para te seguir
	-- O clique ja confirma a escolha.
end
remotos.Evento.OnClientEvent:Connect(function(tipo, dados)
	if tipo == "Chute" then
		if estado ~= "esperando" then
			return
		end
		ui.painel.Visible = false
		local ok, erro = xpcall(voar, debug.traceback, dados)
		if not ok then
			warn("[ChuteDeAura] " .. tostring(erro))
		end
		liberar()
	elseif tipo == "Resultado" then
		resultado = dados
	elseif tipo == "Cancelado" then
		if estado == "esperando" then
			liberar()
			ui.mostrarFaixa("Segure o botão, espere a barra e solte na zona verde!")
		end
	elseif tipo == "Aviso" or tipo == "Faixa" then
		ui.mostrarFaixa(dados)
	elseif tipo == "Anuncio" then
		local c = Config.craque(dados.craque)
		local r = Config.Raridades[c.raridade]
		local segredo = c.misterio and (jogador:GetAttribute("Tem_" .. c.id) or 0) <= 0
		ui.mostrarFaixa(`{dados.nome} tirou {if segredo then "???" else c.nome} ({r.nome})!`, r.cor)
	elseif tipo == "GiganteBatida" then
		particulas(Config.GiganteLocal, Color3.fromRGB(255, 200, 60), 18, 1.4, 45)
		tocar("racha", 1.6 - dados * 0.7)
	elseif tipo == "GiganteQuebrou" then
		particulas(Config.GiganteLocal, Color3.fromRGB(255, 200, 60), 120, 2.5, 90)
		onda(Config.GiganteLocal, Vector3.yAxis, Color3.fromRGB(255, 200, 60), 70)
		tocar("explode", 0.6)
	end
end)

jogador.CharacterAdded:Connect(function()
	passoSalvo = nil
	if estado == "carregando" then
		liberar()
	elseif estado == "voo" or estado == "revelacao" then
		jogador.Character:WaitForChild("Humanoid", 5)
		if estado == "voo" or estado == "revelacao" then
			travar(true)
		end
	end
end)

-- a bola do servidor so aparece para os outros jogadores
local function esconderMinha(m)
	if m:GetAttribute("Dono") ~= jogador.UserId then
		return
	end
	local function esconder(d)
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		end
	end
	m.DescendantAdded:Connect(esconder)
	for _, d in m:GetDescendants() do
		esconder(d)
	end
end
local bolas = mapa:WaitForChild("Bolas")
bolas.ChildAdded:Connect(esconderMinha)

-- a cada quadro: barra, botao, goleiro e craques que seguem ---------
local posicoesPets = {
	CFrame.new(4.5,-2.9,1.9), CFrame.new(-4.5,-2.9,1.9), CFrame.new(-0.4,-2.9,-4.4),
	CFrame.new(7.6,-2.9,5.7), CFrame.new(-7.6,-2.9,5.7),
	CFrame.new(2.5,-2.9,6.6), CFrame.new(-2.5,-2.9,6.6),
}
local pets = {}
for i=1,Clube.TimeMax do pets[i]={} end
local function removerPet(p,slot)
	for i,grupo in pets do
		if (not slot or i==slot) and grupo[p] then
			grupo[p].modelo:Destroy()
			grupo[p]=nil
		end
	end
end
Players.PlayerRemoving:Connect(function(p) removerPet(p) end)
-- um goleiro por campo, do mais fraco ao melhor (modelos prontos em Ativos.Goleiros)
local goleiros = {}
do
	local modelos = pasta:WaitForChild("Ativos"):WaitForChild("Goleiros")
	for i in Areas.Areas do
		local centro = Areas.localChute(i)
		local g = Goleiro.novo(modelos:WaitForChild("Goleiro" .. i), efeitos, 0.42, centro.Z - Config.Comprimento - 0.8, centro.X)
		if i > 1 then
			g.modelo.Name = "GoleiroLocal" .. i
		end
		g.aoCair = function(onde) -- grama voando quando ele bate no chao
			particulas(onde, i == 1 and Color3.fromRGB(110, 205, 90) or Areas.Areas[i].cor:Lerp(Color3.new(1, 1, 1), 0.4), 14, 0.55, 13)
			tocar("bate", 0.55)
			tremor = math.max(tremor, 0.15)
		end
		g:atualizar(0.016, 0, false)
		goleiros[i] = g
	end
end
goleiro = goleiros[1]

-- a bola-ovo espera no meio do circulo e treme enquanto voce carrega
local bolaParada, paradaDe
local function trocarParada() -- cada area tem o seu ovo
	if bolaParada then
		bolaParada:Destroy()
	end
	paradaDe = campo
	bolaParada = Modelos.bola(1.6, false, campo)
	bolaParada.Parent = efeitos
end
trocarParada()

-- nome e raridade em cima do craque
local function etiqueta(modelo, id,grau)
	local c = Config.craque(id)
	local r = Config.Raridades[c.raridade]
	local especial=grau>1
	local cor=Clube.Cores[grau]
	if especial then
		local aura=Instance.new("Highlight")
		aura.Name="Edicao"
		aura.FillColor,aura.OutlineColor=cor,cor
		aura.FillTransparency,aura.OutlineTransparency=0.84,0.18
		aura.DepthMode=Enum.HighlightDepthMode.Occluded
		aura.Parent=modelo
	end
	local g = Instance.new("BillboardGui")
	g.Size, g.StudsOffsetWorldSpace = UDim2.fromScale(3.45, 0.93), Vector3.new(0, 4.25, 0)
	g.MaxDistance, g.LightInfluence = 70, 0
	for i, info in { { c.nome, Color3.new(1, 1, 1), 0.58 }, { if especial then Clube.Edicoes[grau] else r.nome, if especial then cor else r.cor, 0.42 } } do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.TextScaled = 1, true
		t.Position, t.Size = UDim2.fromScale(0, if i == 1 then 0 else 0.58), UDim2.fromScale(1, info[3])
		t.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		t.Text, t.TextColor3 = info[1], info[2]
		local traco = Instance.new("UIStroke")
		traco.Thickness, traco.Color = 2, Color3.fromRGB(20, 16, 44)
		traco.Parent = t
		t.Parent = g
	end
	g.Parent = modelo.PrimaryPart
end

RunService.RenderStepped:Connect(function(dt)
	if estado == "livre" or estado == "carregando" then
		local agora = os.clock()
		local carga = if estado == "carregando" then Config.forca(agora - inicioCarga) else 0
		local treme = math.sin(agora * 55) * 0.1 * carga
		local estica = if estado == "carregando" then -0.16 * carga + math.sin(agora * 38) * 0.03 * carga else math.sin(agora * 4.4) * 0.025
		if estado == "carregando" and not ui.calmo then
			cam().FieldOfView = 70 - 9 * carga -- aperta a camera junto com a barra
		end
		if paradaDe ~= campo then
			trocarParada()
		end
		AberturaOvo.posar(bolaParada, CFrame.new(localChute() + Vector3.new(0, 2 + math.sin(agora * 2.2) * 0.18, 0)) * CFrame.Angles(treme, agora * 0.7, treme), Vector3.new(1 - estica * 0.6, 1 + estica, 1 - estica * 0.6))
	else
		bolaParada:PivotTo(CFrame.new(0, -200, 0))
	end
	if estado == "livre" then
		local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
		local aqui = if raiz then Areas.areaEm(raiz.Position) else campo
		if aqui ~= campo then
			campo = aqui
			goleiro = goleiros[campo]
		end
	end
	if not emRaspao then goleiro:atualizar(dt, goleiroAgora(dt), goleiroPreso ~= nil) end

	if estado == "carregando" then
		ui.ponteiro.Position = UDim2.fromScale(Config.forca(os.clock() - inicioCarga), 0.5)
		if soltarEm and os.clock() - inicioCarga >= soltarEm * Config.SubidaBarra then
			soltar()
		end
	end
	soltarCameraPresa()
	seguirPersonagem()
	chutarSozinho()
	local perto = noCirculo()
	Ofertas.naBarra(perto and (estado == "livre" or estado == "carregando") and not ui.gui:GetAttribute("JanelaAberta") and not ui.gui:GetAttribute("ListaAreas"), estado == "carregando")
	ui.chutar.Visible = estado == "livre" or estado == "carregando"
	ui.chutar.BackgroundColor3 = if perto then Color3.fromRGB(30, 165, 235) else Color3.fromRGB(95, 100, 125)
	if estado == "carregando" then
		ui.chutar.Text = if soltarEm then "DEIXA COMIGO!" else "SOLTE NO VERDE!"
	elseif perto then
		local modo = UserInputService.PreferredInput
		local poder = Passes.poderDoChute(jogador, Config.ForcaInicial)
		local super = if Config.superChute(poder, campo) then "SUPERCHUTE\n" elseif Areas.goleiroMaisForte(campo, poder) then `PRECISA DE FORÇA {Areas.curto(Areas.Areas[campo].goleiro)}\n` else ""
		ui.chutar.Text = super .. if (modo == Enum.PreferredInput.Touch or (modo ~= Enum.PreferredInput.Gamepad and UserInputService.TouchEnabled and workspace.CurrentCamera.ViewportSize.Y < 560)) then "SEGURE PARA CHUTAR" elseif modo == Enum.PreferredInput.Gamepad then "SEGURE [X]" else "SEGURE [E]"
	else
		ui.chutar.Text = "VÁ ATÉ O CÍRCULO"
	end

	-- auras de todos; a deste jogador cresce enquanto ele carrega o chute
	local carga = if estado == "carregando" then Config.forca(os.clock() - inicioCarga) else nil
	Auras.quadro(dt, carga, carga ~= nil and carga >= Config.PerfeitoMin and carga <= Config.PerfeitoMax, ui.calmo)
	for _, p in Players:GetPlayers() do
		if ui.ocultarEstrelas and p ~= jogador then
			removerPet(p)
			continue
		end
		local raiz = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		for slot,grupo in pets do
		local id=p:GetAttribute(if slot==1 then "Craque" else "Reserva"..(slot-1))
		local grau=math.max(p:GetAttribute("Grau"..slot) or 1,1)
		if p~=jogador and raiz and (raiz.Position-cam().CFrame.Position).Magnitude>115 then id=nil end
		local pet = grupo[p]
		if pet and (pet.semVFX ~= ui.semVFX or pet.id ~= id or pet.grau~=grau or not raiz) then
			removerPet(p,slot)
			pet = nil
		end
		if id and raiz then
			local _, giroDono = raiz.CFrame:ToEulerAnglesYXZ()
			local alvo = CFrame.new(raiz.Position) * CFrame.Angles(0, giroDono, 0) * posicoesPets[slot]
			local noChute = p == jogador and (estado == "carregando" or estado == "esperando" or estado == "voo")
			if noChute then -- abrem espaco e assistem da esquerda: a camera do chute passa pela direita
				alvo = CFrame.new(localChute() * Vector3.new(1, 0, 1) + Vector3.new(-10.5 - slot, alvo.Position.Y, slot * 4 - 5))
			end
			if not pet then
				local m = Modelos.craque(id, 0.75)
				if m then
					Modelos.edicao(m, grau)
					etiqueta(m,id,grau)
					m.Parent = efeitos
					pet = { semVFX=ui.semVFX, grau=grau,id = id, modelo = m, cf = alvo, t = 0, giro = giroDono, andando = false, quieto = 0, proxima = math.random(8, 15), festa = AnimaCraque.festa(id) }
					grupo[p] = pet
				end
			end
			if pet then
				local antes = pet.cf.Position
				local pos = if (alvo.Position - antes).Magnitude > 60 then alvo.Position else antes:Lerp(alvo.Position, 1 - math.exp(-8 * dt))
				local desloca = (pos - antes) * Vector3.new(1, 0, 1)
				local vel = desloca.Magnitude / math.max(dt, 0.001)
				pet.andando = vel > (if pet.andando then 1.2 else 2.5)
				-- corre olhando para onde vai; parado, olha para o mesmo lado que o dono
				local rumo = if pet.andando and vel > 4 then math.atan2(-desloca.X, -desloca.Z) elseif noChute then math.atan2(pos.X - localChute().X, pos.Z - localChute().Z) else giroDono
				local dif = (rumo - pet.giro + math.pi) % (math.pi * 2) - math.pi
				pet.giro += dif * (1 - math.exp(-10 * dt))
				pet.cf = CFrame.new(pos) * CFrame.Angles(0, pet.giro, 0)
				pet.t += dt
				if grau==4 and pet.modelo:FindFirstChild("Edicao") then pet.modelo.Edicao.OutlineColor=Color3.fromHSV(pet.t%3/3,0.85,1) end
				local ate = pos - cam().CFrame.Position
				local distancia = if ate:Dot(cam().CFrame.LookVector) < -6 then 999 else ate.Magnitude -- atras da camera conta como longe
				if pet.andando then
					pet.quieto = 0
					AnimaCraque.andar(pet.modelo, pet.cf, pet.t, dt, distancia)
				else
					-- comemora junto com o gol do dono e, de vez em quando, sozinho
					pet.quieto += dt
					if pet.quieto > pet.proxima then
						pet.quieto, pet.proxima = 0, math.random(9, 18)
						festaPet[p] = os.clock()
					end
					local desde = os.clock() - (festaPet[p] or -99)
					if desde < AnimaCraque.Duracao then
						AnimaCraque.comemorar(pet.modelo, pet.cf, pet.festa, desde, distancia)
					else
						AnimaCraque.parado(pet.modelo, pet.cf, pet.t, dt, distancia)
					end
				end
			end
		end
		end
	end
end)
