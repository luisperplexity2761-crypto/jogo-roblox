-- Chute de Aura: tela, camera, efeitos e revelacao. O resultado vem sempre do servidor.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local pasta = script.Parent
local Config = require(pasta:WaitForChild("Config"))
local Modelos = require(pasta:WaitForChild("Modelos"))
local Interface = require(pasta:WaitForChild("Interface"))
local Efeitos = require(pasta:WaitForChild("Efeitos"))
local Goleiro = require(pasta:WaitForChild("Goleiro"))
local remotos = pasta:WaitForChild("Remotos")
local ctxChute = pasta:WaitForChild("ContextoChute")
local ctxVoo = pasta:WaitForChild("ContextoVoo")
local acaoChute = ctxChute:WaitForChild("Chute")
local acaoCurva = ctxVoo:WaitForChild("Curva")
local jogador = Players.LocalPlayer
local mapa = workspace:WaitForChild("ChuteDeAura")
local ui = Interface.criar()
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
local goleiroAlvo = nil -- bola que o goleiro tenta alcancar
local goleiro -- criado mais abaixo
local goleiroPreso = nil -- posicao do goleiro enquanto ele segura a bola

-- sons -------------------------------------------------------------
local saida = Instance.new("AudioDeviceOutput")
saida.Parent = efeitos
local sons = {}
local function som(nome, arquivo, volume)
	local a = Instance.new("AudioPlayer")
	a.Name = nome
	a.Asset = "rbxasset://sounds/" .. arquivo
	a.Volume = volume
	a.Parent = efeitos
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = a, saida
	w.Parent = a
	sons[nome] = a
end
som("chute", "impact_explosion_03.mp3", 0.5)
som("anel", "action_jump.mp3", 0.7)
som("racha", "action_jump_land.mp3", 1)
som("explode", "impact_explosion_03.mp3", 0.7)
local function tocar(nome, tom)
	local a = sons[nome]
	a.PlaybackSpeed = tom or 1
	a.TimePosition = 0
	a:Play()
end

-- efeitos ----------------------------------------------------------
local function clarao(cor, forca)
	ui.clarao.BackgroundColor3 = cor
	ui.clarao.BackgroundTransparency = 1 - forca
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

local function animarPerna()
	local char = jogador.Character
	if not char then
		return
	end
	local r6 = char:FindFirstChild("Right Hip", true)
	local quadril, joelho = r6 or char:FindFirstChild("RightHip", true), char:FindFirstChild("RightKnee", true)
	if not quadril or not pcall(function() return quadril.Transform end) then
		return
	end
	local t = 0
	local con
	con = RunService.PreSimulation:Connect(function(dt)
		t += dt
		if t > 0.75 or not quadril.Parent then
			con:Disconnect()
			return
		end
		-- recua devagar e chuta rapido
		local ang = if t < 0.4 then -1 * math.sin(t / 0.4 * math.pi / 2) elseif t < 0.5 then -1 + 2.5 * (t - 0.4) / 0.1 else 1.5 * (1 - (t - 0.5) / 0.25)
		quadril.Transform = if r6 then CFrame.Angles(0, 0, ang) else CFrame.Angles(ang, 0, 0)
		if joelho then
			joelho.Transform = CFrame.Angles(math.min(ang, 0) * 1.2, 0, 0)
		end
	end)
end

-- camera -----------------------------------------------------------
local function cam()
	return workspace.CurrentCamera
end
local function posicionar(origem, alvo, fov)
	local c = cam()
	c.CameraType = Enum.CameraType.Scriptable
	local abalo = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * tremor
	c.CFrame = CFrame.lookAt(origem + abalo, alvo + abalo * 0.5)
	c.FieldOfView = fov
end
local function devolverCamera()
	local c = cam()
	c.CameraType = Enum.CameraType.Custom
	c.FieldOfView = 70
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

local function liberar()
	estado = "livre"
	goleiroPreso, goleiroAlvo = nil, nil
	ctxVoo.Enabled = false
	ui.setas.Visible = false
	ui.barra.Visible = false
	tremor = 0
	travar(false)
	devolverCamera()
end

local function noCirculo()
	local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
	return raiz ~= nil and ((raiz.Position - Config.LocalChute) * Vector3.new(1, 0, 1)).Magnitude <= Config.DistanciaMaxima
end

-- chute ------------------------------------------------------------
acaoChute.Pressed:Connect(function()
	if estado ~= "livre" or not noCirculo() then
		return
	end
	estado = "carregando"
	inicioCarga = os.clock()
	ui.barra.Visible = true
	remotos.Carregar:FireServer()
end)

acaoChute.Released:Connect(function()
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
end)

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
	DEFENDEU = "O goleiro pegou! Mire no canto livre.",
}

local function revelar(r, inicio)
	estado = "revelacao"
	local craque = Config.craque(r.craque)
	local raridade = Config.Raridades[craque.raridade]
	local centro = Config.LocalChute + Vector3.new(0, 6.5, -136)
	local ovo = Modelos.bola(2.6, false)
	ovo.Parent = efeitos
	local luz = Instance.new("PointLight")
	luz.Range, luz.Brightness = 22, 0
	luz.Parent = ovo.PrimaryPart
	local camPos = centro + Vector3.new(0, 1.5, 15)
	-- as cores dao pista da raridade
	local pistas = { Color3.new(1, 1, 1), if raridade.ordem >= 2 then Color3.fromRGB(70, 165, 255) else Color3.new(1, 1, 1), raridade.cor }
	local t, batida = 0, 0
	while t < 1.75 do
		local dt = RunService.RenderStepped:Wait()
		t += dt
		tremor = math.max(tremor - dt * 2.5, 0)
		local n = math.min(math.floor(t / 0.55), 3)
		if n > batida then
			batida = n
			tremor = 0.25 + n * 0.15
			luz.Color, luz.Brightness = pistas[n], n * 2
			particulas(centro, pistas[n], 14 * n, 0.6 + n * 0.2, 25)
			onda(centro, Vector3.zAxis, pistas[n], 8 + n * 4)
			tocar("racha", 0.8 + n * 0.25)
		end
		local desde = t % 0.55
		local balanco = if batida > 0 then math.sin(t * 45) * 0.28 * math.max(1 - desde * 2.2, 0) else 0
		ovo:PivotTo(CFrame.new(centro + Vector3.new(0, math.sin(t * 4) * 0.2, 0)) * CFrame.Angles(0, t * 1.5, balanco))
		posicionar(camPos - Vector3.new(0, 0, t * 2.4), centro, 62 - t * 6)
	end
	ovo:Destroy()
	tocar("explode", if raridade.ordem >= 4 then 0.75 else 1.15)
	clarao(raridade.cor, 0.35)
	Efeitos.estrela(centro, raridade.cor, 16 + raridade.ordem * 2, 0.22)
	particulas(centro, raridade.cor, 50 + raridade.ordem * 20, 1.2, 60)
	onda(centro, Vector3.zAxis, raridade.cor, 24 + raridade.ordem * 5)
	onda(centro - Vector3.new(0, 4, 0), Vector3.yAxis, raridade.cor, 34)
	for i = 1, 10 do
		local caco = Instance.new("Part")
		caco.Size = Vector3.new(1.3, 1.6, 0.25)
		caco.Color = if i % 3 == 0 then Color3.fromRGB(28, 30, 48) else Color3.fromRGB(250, 250, 255)
		caco.CanCollide, caco.CanQuery, caco.CanTouch = false, false, false
		caco.CFrame = CFrame.new(centro) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		caco.Parent = efeitos
		caco.AssemblyLinearVelocity = Vector3.new(math.random(-32, 32), math.random(12, 42), math.random(-24, 8))
		caco.AssemblyAngularVelocity = Vector3.new(math.random(-15, 15), math.random(-15, 15), 0)
		task.delay(1.6, caco.Destroy, caco)
	end
	tremor = 0.5 + raridade.ordem * 0.12
	local sub = `{raridade.nome}  •  {if r.novo then "NOVO CRAQUE!" else `Repetido x{r.quantidade}`}\n+{r.moedas} moedas   +{r.aura} aura`
	ui.mostrarTitulo(string.upper(craque.nome), sub, raridade.cor, 2.3)
	local modelo = Modelos.craque(craque.id, 0.2)
	modelo.Parent = efeitos
	t = 0
	while t < 2.2 do
		local dt = RunService.RenderStepped:Wait()
		t += dt
		tremor = math.max(tremor - dt * 2, 0)
		modelo:ScaleTo(0.2 + 1.3 * TweenService:GetValue(math.min(t / 0.45, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out))
		local pulo = math.abs(math.sin(t * 6)) * 0.7
		-- gira e termina de frente para a camera (camera em +Z)
		local giro = math.pi + (1 - TweenService:GetValue(math.min(t / 1, 1), Enum.EasingStyle.Quad, Enum.EasingDirection.Out)) * math.pi * 4
		modelo:PivotTo(CFrame.new(centro + Vector3.new(0, -4.6 + pulo, 0)) * CFrame.Angles(0, giro, 0))
		posicionar(camPos - Vector3.new(0, 0, 3), centro - Vector3.new(0, 1, 0), 58)
	end
	modelo:Destroy()
	if r.subiuAura then
		ui.mostrarFaixa("SUA AURA EVOLUIU!", Color3.fromRGB(110, 235, 255))
	end
end

local function voar(dados)
	estado = "voo"
	resultado = nil
	ui.barra.Visible = false
	ui.setas.Visible = true
	ctxVoo.Enabled = true
	travar(true)
	local bola = Modelos.bola(1.6, dados.dourada)
	bola.Parent = efeitos
	local cor = if dados.dourada then Color3.fromRGB(255, 200, 50) elseif dados.perfeito then Color3.fromRGB(80, 255, 150) else Config.Auras[math.max(Config.nivelAura(jogador:GetAttribute("Aura") or 0), 1)].cor
	local aneis = {}
	for i, p in Config.PosicaoAneis do
		if p < Config.fimVoo(dados.forca) then
			aneis[i] = anel(Config.posicaoBola(p, dados.aneis[i], dados.forca), Color3.fromRGB(80, 225, 255))
		end
	end

	-- preparo: camera baixa atras da bola
	animarPerna()
	local inicioBola = Config.posicaoBola(0, 0, dados.forca)
	bola:PivotTo(CFrame.new(inicioBola))
	local t = 0
	while workspace:GetServerTimeNow() < dados.inicio do
		RunService.RenderStepped:Wait()
		t = math.clamp(Config.Preparo - (dados.inicio - workspace:GetServerTimeNow()), 0, Config.Preparo)
		posicionar(inicioBola + Vector3.new(5 - t * 4, 1.2, 11 - t * 5), inicioBola + Vector3.new(0, 1, -4), 60 - t * 14)
	end
	tocar("chute", if dados.perfeito then 0.9 else 1.5)
	tremor = if dados.perfeito then 0.9 else 0.4
	Efeitos.impacto(inicioBola, cor, dados.forca, dados.perfeito)
	if dados.perfeito then
		clarao(Color3.fromRGB(120, 255, 170), 0.3)
		ui.mostrarTitulo("PERFEITO!", if dados.dourada then "BOLA DOURADA! Moedas x3" else "Mais sorte e moedas em dobro", Color3.fromRGB(80, 255, 140), 1)
	elseif dados.dourada then
		ui.mostrarTitulo("BOLA DOURADA!", "Moedas x3 se fizer o gol", Color3.fromRGB(255, 205, 60), 1)
	end
	local apagarRastro = Efeitos.rastro(bola, cor, dados.perfeito, dados.dourada)
	local proximoVento = 0.15

	local x, p, enviado = 0, 0, 0
	local mudancas = {}
	local duracao, fim = Config.duracaoVoo(dados.forca), Config.fimVoo(dados.forca)
	t = 0
	while p < fim do
		local dt = RunService.RenderStepped:Wait()
		local tAntes = t
		t = math.max(workspace:GetServerTimeNow() - dados.inicio, t)
		local direcao = if toqueDirecao ~= 0 then toqueDirecao else acaoCurva:GetState().X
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
		local pos = Config.posicaoBola(p, x, dados.forca)
		for i, m in aneis do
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
		-- o goleiro estica os bracos quando a bola chega perto
		local falta = (1 - p) * duracao
		if fim == 1 and falta < 0.4 and math.abs(x - Config.goleiroX(dados.inicio + duracao)) < 9 then
			goleiroAlvo = Config.posicaoBola(1, x, dados.forca)
		end
		tremor = math.max(tremor - dt * 1.8, 0)
		bola:PivotTo(CFrame.new(pos) * CFrame.Angles(-p * 30, 0, enviado * -0.4))
		posicionar(pos + Vector3.new(-x * 0.12, 4.5, 17), pos + Vector3.new(0, 0, -20), 72 + math.min(t * 8, 14))
	end
	for _, m in aneis do
		m:Destroy()
	end
	ui.setas.Visible = false
	ctxVoo.Enabled = false
	-- mostra na hora o que aconteceu; o servidor confirma com a mesma conta
	local chegada = dados.inicio + duracao
	local desfecho = Config.julgar(dados.forca, x, chegada)
	local final = Config.posicaoBola(fim, x, dados.forca)
	if desfecho == "DEFENDEU" then
		goleiroPreso = Config.goleiroX(chegada)
		apagarRastro()
		Efeitos.estrela(final, Color3.fromRGB(255, 170, 60), 9, 0.18)
		onda(final, Vector3.zAxis, Color3.fromRGB(255, 200, 90), 14)
		tremor = 0.4
		tocar("racha", 0.8)
		particulas(final, Color3.fromRGB(255, 170, 60), 18, 0.8, 22)
	end
	local espera = os.clock()
	while (not resultado and os.clock() - espera < 2) or os.clock() - espera < 0.25 do
		local dt = RunService.RenderStepped:Wait()
		tremor = math.max(tremor - dt * 2, 0)
		local s = os.clock() - espera
		local pos = final
		if desfecho == "DEFENDEU" then
			-- agarra: a bola vai para as luvas e o goleiro puxa para o peito
			local k = math.min(s / 0.12, 1)
			goleiroAlvo = final:Lerp(Config.LocalChute + Vector3.new(goleiroPreso, 5.6, 3 - Config.Comprimento), math.clamp((s - 0.1) * 4, 0, 1))
			pos = final:Lerp(goleiro.maos + Vector3.new(0, 0, 0.7), k)
		elseif desfecho == "GOL" then
			pos = final - Vector3.new(0, math.min(s * 6, 3), math.min(s * 40, 6.5)) -- para na rede
		elseif desfecho == "FORA" then
			pos = final - Vector3.new(0, 0, s * 50)
		end
		bola:PivotTo(CFrame.new(pos))
		posicionar(final + Vector3.new(-x * 0.12, 4.5, 17), final + Vector3.new(0, 0, -20), 86)
	end
	local r = resultado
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
	else
		bola:Destroy()
	end
	if not r then
		return
	end
	if r.gol then
		tremor = 0.8
		tocar("explode", 1.3)
		goleiroAlvo = nil
		Efeitos.gol(Config.posicaoBola(1, x, dados.forca), cor)
		local arq = mapa:FindFirstChild("Arquibancada")
		if arq and arq:FindFirstChild("Torcida") then
			Efeitos.torcidaPula(arq.Torcida, final, 3.2)
		end
		task.wait(0.35)
		ui.mostrarTitulo("GOOOL!", if r.sequencia > 1 then `{r.sequencia} gols seguidos!` else nil, Color3.fromRGB(255, 225, 70), 1.2)
		revelar(r)
	else
		tremor = 0
		ui.mostrarTitulo("QUASE!", MOTIVOS[r.motivo] .. `\n+{r.moedas} moedas`, Color3.fromRGB(255, 130, 100), 1.6)
		task.wait(0.9)
	end
end

local function atualizar()
	local moedas, aura = jogador:GetAttribute("Moedas") or 0, jogador:GetAttribute("Aura") or 0
	local sorte, seq = jogador:GetAttribute("Sorte") or 0, jogador:GetAttribute("Sequencia") or 0
	ui.moedas.Text = `{moedas} moedas`
	local n = Config.nivelAura(aura)
	local atual, proxima = Config.Auras[n], Config.Auras[n + 1]
	ui.aura.Text = `{atual.nome}`
	ui.aura.TextColor3 = atual.cor
	ui.sequencia.Text = `Sequência {seq}`
	local parte = if proxima then (aura - atual.minimo) / (proxima.minimo - atual.minimo) else 1
	TweenService:Create(ui.auraBarra, TweenInfo.new(0.4), { Size = UDim2.fromScale(parte, 1) }):Play()
	ui.auraMeta.Text = if proxima then `Faltam {proxima.minimo - aura} de aura para {proxima.nome}` else `{aura} de aura • nível máximo!`
	ui.sorte.Text = if sorte >= Config.SorteMaxima then "SORTE MÁXIMA" else `SORTE nível {sorte}\n+1: {Config.custoSorte(sorte)} moedas`
	local tem = 0
	for _, c in Config.Craques do
		local q = jogador:GetAttribute("Tem_" .. c.id) or 0
		local carta = ui.cartas[c.id]
		carta.numero.Text = if q > 0 then c.numero else "?"
		carta.nome.Text = if q > 0 then `{c.nome} x{q}` else "???"
		carta.carta.BackgroundTransparency = if q > 0 then 0 else 0.5
		tem += if q > 0 then 1 else 0
	end
	ui.painelTitulo.Text = `ÁLBUM DE CRAQUES  {tem}/{#Config.Craques}`
	local chances = Config.chances(1 + sorte * 0.1 + (n - 1) * 0.1)
	local partes = {}
	for _, id in Config.OrdemRaridades do
		local r = Config.Raridades[id]
		table.insert(partes, `<font color="#{r.cor:ToHex()}">{r.nome} {string.format("%.2f", chances[id] * 100)}%</font>`)
	end
	ui.chances.Text = "Suas chances em cada gol:\n" .. table.concat(partes, "  ") .. `\nÉpico ou melhor garantido em até {Config.GarantiaEpico - (jogador:GetAttribute("SemEpico") or 0)} gols`
end
jogador.AttributeChanged:Connect(atualizar)
atualizar()

ui.sorte.Activated:Connect(function() remotos.Melhorar:FireServer() end)
ui.album.Activated:Connect(function() ui.painel.Visible = not ui.painel.Visible end)
ui.fechar.Activated:Connect(function() ui.painel.Visible = false end)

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
		ui.mostrarFaixa(`{dados.nome} tirou {c.nome} ({r.nome})!`, r.cor)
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
local pets = {}
local function removerPet(p)
	if pets[p] then
		pets[p].modelo:Destroy()
		pets[p] = nil
	end
end
Players.PlayerRemoving:Connect(removerPet)
goleiro = Goleiro.novo(pasta:WaitForChild("Ativos"):WaitForChild("Goleiro"), efeitos, 0.42, Config.LocalChute.Z - Config.Comprimento - 0.8, Config.LocalChute.X)
local goleiroXAntes = 0

-- aura de cada jogador (todos veem); cresce enquanto voce carrega o chute
local auras = {}
local function removerAura(p)
	if auras[p] then
		auras[p].obj:destruir()
		auras[p] = nil
	end
end
Players.PlayerRemoving:Connect(removerAura)
local VERDE = Color3.fromRGB(70, 255, 130)
local function atualizarAura(p, dt)
	local char = p.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	local nivel = Config.nivelAura(p:GetAttribute("Aura") or 0)
	local carga = p == jogador and estado == "carregando"
	if carga then
		nivel = math.max(nivel, 2)
	end
	local a = auras[p]
	if a and (a.char ~= char or a.nivel ~= nivel or not raiz) then
		removerAura(p)
		a = nil
	end
	if not a and raiz and nivel >= 2 then
		local obj = Efeitos.aura(char, nivel)
		if obj then
			a = { char = char, nivel = nivel, obj = obj }
			auras[p] = a
		end
	end
	if a then
		local cor = Config.Auras[nivel].cor
		if carga then
			local forca = Config.forca(os.clock() - inicioCarga)
			a.obj.forca = 1 + math.floor(forca * 6) / 6 * 1.3
			if forca >= Config.PerfeitoMin and forca <= Config.PerfeitoMax then
				cor = VERDE
			end
		else
			a.obj.forca = 1
		end
		a.obj:mudarCor(cor)
		a.obj:atualizar(dt)
	end
end

RunService.RenderStepped:Connect(function(dt)
	local x = goleiroPreso or Config.goleiroX(workspace:GetServerTimeNow())
	goleiro:atualizar(dt, x, (x - goleiroXAntes) / math.max(dt, 0.001), goleiroAlvo)
	goleiroXAntes = x

	if estado == "carregando" then
		ui.ponteiro.Position = UDim2.fromScale(Config.forca(os.clock() - inicioCarga), 0.5)
	end
	local perto = noCirculo()
	ui.chutar.Visible = estado == "livre" or estado == "carregando"
	ui.chutar.BackgroundColor3 = if perto then Color3.fromRGB(30, 165, 235) else Color3.fromRGB(95, 100, 125)
	if estado == "carregando" then
		ui.chutar.Text = "SOLTE NO VERDE!"
	elseif perto then
		local modo = UserInputService.PreferredInput
		ui.chutar.Text = if modo == Enum.PreferredInput.Touch then "SEGURE PARA CHUTAR" elseif modo == Enum.PreferredInput.Gamepad then "SEGURE [X]" else "SEGURE [E]"
	else
		ui.chutar.Text = "VÁ ATÉ O CÍRCULO"
	end

	for _, p in Players:GetPlayers() do
		atualizarAura(p, dt)
		local id = p:GetAttribute("Craque")
		local raiz = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local pet = pets[p]
		if pet and (pet.id ~= id or not raiz) then
			removerPet(p)
			pet = nil
		end
		if id and raiz then
			local alvo = raiz.CFrame * CFrame.new(3.2, -2.9, 3)
			if not pet then
				local m = Modelos.craque(id, 0.75)
				if m then
					m.Parent = efeitos
					pet = { id = id, modelo = m, cf = alvo, t = 0 }
					pets[p] = pet
				end
			end
			if pet then
				local antes = pet.cf.Position
				pet.cf = pet.cf:Lerp(alvo, 1 - math.exp(-8 * dt))
				local andando = (pet.cf.Position - antes).Magnitude / math.max(dt, 0.001) > 2
				pet.t += dt * (if andando then 14 else 3)
				pet.modelo:PivotTo(pet.cf * CFrame.new(0, math.abs(math.sin(pet.t)) * (if andando then 0.7 else 0.12), 0))
			end
		end
	end
end)
