-- Cena de cinema da revelacao de craque SECRETO (13 segundos depois que o ovo abre).
-- Substitui a roleta longa e a silhueta parada:
--   0,0 a 2,0: roleta de silhuetas gira e freia
--   2,0 a 3,0: silhueta preta generica (igual para os 6) + carimbo SECRETO
--   3,0 a 4,0: personagem do proprio jogador confuso no circulo + interrogacoes pequenas
--   4,0 a 4,6: interrogacoes viram uma so, que cresce ate tomar a tela inteira
--   4,6 a 5,5: entrada do estadio do campo atual vista de baixo + luzes se apagam
--   5,5 a 6,1: breu total, o craque ja vem andando (so passos)
--   6,1 a 7,6: 4 lampadas acendem uma a uma (1a chuteiras, 2a pernas, 3a corpo e numero, 4a quase o rosto)
--   7,6 a 8,0: pausa curta no silencio; aos 8,0 s todos os refletores acendem e ele aparece por completo
--   8,0 a 13,0: animacao propria de 5 segundos (uma diferente para cada secreto) + cartao logo no comeco
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local pasta = script.Parent
local Config = require(pasta:WaitForChild("Config"))
local Boneco = require(pasta:WaitForChild("Boneco"))
local Modelos = require(pasta:WaitForChild("Modelos"))
local AnimaCraque = require(pasta:WaitForChild("AnimaCraque"))
local AberturaOvo = require(pasta:WaitForChild("AberturaOvo"))
local PlacarSorte = require(pasta:WaitForChild("PlacarSorte"))
local Efeitos = require(pasta:WaitForChild("Efeitos"))
local Interface = require(pasta:WaitForChild("Interface"))
local SomEstadio = require(pasta:WaitForChild("SomEstadio"))
local Areas = require(ReplicatedStorage:WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))

local EntradaSecreto = {}

-- >>> AJUSTE AQUI <<<
-- Atencao: `revelacao` (8.0) precisa bater com `Config.tempoSilhueta(6)` para o anuncio do servidor nao sair antes.
EntradaSecreto.Tempos = {
	roleta = 2.0,
	silhueta = 3.0,
	personagem = 4.0,
	interrogacao = 4.6,
	estadio = 5.5,
	breu = 6.1,
	lampadas = { 6.10, 6.48, 6.86, 7.24 },
	pausa = 7.6,
	revelacao = 8.0,
	total = 13.0,
	moedas = 11.2,
	curto = 1.4, -- quando o jogador pula um secreto repetido
	-- quando o personagem nao existe na hora: vai direto para a interrogacao gigante mantendo 8,0 e 13,0 s
	interrogacaoSemChar = 3.9,
}

EntradaSecreto.Cena = {
	portaoZ = -15, -- entrada do estadio (localChute.Z + 45)
	chaoCampoY = 0.4,
	chaoCirculoY = 0.66,
	caminhadaDeZ = -6.5, -- dentro do portao
	caminhadaAteZ = -21.0, -- na frente do portao, ja dentro do gramado
	escalaCraque = 1.25,
}

local V, ZERO = Vector3.new, Vector3.zero
local BRANCO, PRETO = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local CONTORNO = Color3.fromRGB(12, 12, 30)
local COR_SECRETO = Config.Raridades.Secreto.cor
local OURO = Color3.fromRGB(255, 220, 75)
local T_PART = "rbxasset://textures/particles/"
local sin, cos, abs, rad, pi, clamp = math.sin, math.cos, math.abs, math.rad, math.pi, math.clamp
local jogador = Players.LocalPlayer

-- Silhueta 100% generica (careca, altura 1, largura 1, sem acessorios): igual para todos os 6 secretos.
local RECEITA_GENERICA = {
	id = "secreto_generico",
	nome = "???",
	raridade = "Secreto",
	numero = "",
	bordao = "",
	camisa = PRETO,
	detalhe = PRETO,
	campo = 1,
	umEm = 100000,
	visual = {
		p = 3,
		c = "careca",
		r = "leve",
		s = "normal",
		u = { PRETO, PRETO, PRETO, PRETO },
		t = 1,
		l = 1,
	},
}

-- Paleta do portao reserva de cada campo (caso o Streaming ainda nao tenha trazido o estadio).
local PALETA_PORTAO = {
	{ parede = Color3.fromRGB(232, 238, 250), esq = Color3.fromRGB(47, 125, 255), dir = Color3.fromRGB(255, 70, 90), cornija = Color3.fromRGB(255, 214, 70) },
	{ parede = Color3.fromRGB(255, 238, 200), esq = Color3.fromRGB(30, 185, 200), dir = Color3.fromRGB(255, 150, 50), cornija = Color3.fromRGB(255, 205, 90) },
	{ parede = Color3.fromRGB(214, 236, 252), esq = Color3.fromRGB(45, 110, 220), dir = Color3.fromRGB(120, 215, 250), cornija = Color3.fromRGB(130, 235, 255) },
	{ parede = Color3.fromRGB(92, 68, 70), esq = Color3.fromRGB(255, 110, 30), dir = Color3.fromRGB(200, 35, 35), cornija = Color3.fromRGB(255, 120, 35) },
	{ parede = Color3.fromRGB(82, 60, 158), esq = Color3.fromRGB(150, 80, 255), dir = Color3.fromRGB(40, 215, 245), cornija = Color3.fromRGB(255, 110, 220) },
	{ parede = Color3.fromRGB(252, 246, 230), esq = Color3.fromRGB(250, 195, 50), dir = Color3.fromRGB(130, 60, 200), cornija = Color3.fromRGB(255, 205, 60) },
}

-- ritmo -----------------------------------------------------------------
local function suave(k)
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function entra(k)
	k = clamp(k, 0, 1)
	return k * k
end
local function sai(k)
	k = clamp(k, 0, 1)
	return 1 - (1 - k) * (1 - k)
end
local function estala(k)
	k = clamp(k, 0, 1)
	local q = k - 1
	return 1 + 2.70158 * q * q * q + 1.70158 * q * q
end

local RITMOS = {
	linear = function(k) return clamp(k, 0, 1) end,
	suave = suave,
	entra = entra,
	sai = sai,
	estala = estala,
}

local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	if pai then
		o.Parent = pai
	end
	return o
end

local function pecaLocal(pai, nome, tam, cf, cor, mat, transp)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	if transp then
		p.Transparency = transp
	end
	p.Parent = pai
	return p
end

-- sons proprios da cena (AudioPlayer -> AudioEqualizer -> Efeitos/Saida) ----------
local bancoSons
local SONS_DEF = {
	ha = { asset = "rbxasset://sounds/uuhhh.mp3", mid = 2, high = 0 },
	pop = { asset = "rbxassetid://106984966606682", fallback = "rbxasset://sounds/action_jump.mp3", mid = -1, high = -4 },
	subida = { asset = "rbxasset://sounds/action_falling.ogg", low = 10, mid = -4, high = -26, loop = true },
	grave = { asset = "rbxasset://sounds/bass.wav", low = 8, mid = -2, high = -12 },
	batida = { asset = "rbxassetid://9119327493", fallback = "rbxasset://sounds/action_jump_land.mp3", low = 6, mid = -3, high = -14 },
	disjuntor = { asset = "rbxassetid://9116673771", fallback = "rbxasset://sounds/switch.wav", low = 3, mid = 0, high = -6 },
	chave = { asset = "rbxasset://sounds/switch.wav", mid = 2, high = 0 },
	passo = { asset = "rbxasset://sounds/action_jump_land.mp3", low = 4, mid = -3, high = -13 },
	torcida = { asset = "rbxassetid://9120974507", mid = -3, high = -10 },
	explosao = { asset = "rbxassetid://80984744279155", fallback = "rbxasset://sounds/action_get_up.mp3", low = 6, mid = -2, high = -10 },
	sopro = { asset = "rbxasset://sounds/action_get_up.mp3", low = -8, mid = -2, high = -6 },
	gol = { asset = "rbxasset://sounds/electronicpingshort.wav", mid = 1, high = -4 },
}

local function ligarFio(a, b)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance, w.Parent = a, b, a
end

local function garantirSons()
	if bancoSons and bancoSons.pasta.Parent then
		return bancoSons
	end
	local pastaAudio = Instance.new("Folder")
	pastaAudio.Name = "SonsEntradaSecreto"
	pastaAudio.Parent = SoundService
	local destino = SoundService:FindFirstChild("EfeitosChuteDeAura")
	local fader = destino and destino:FindFirstChild("Efeitos")
	local saidaPropria
	if not fader then
		saidaPropria = Instance.new("AudioDeviceOutput")
		saidaPropria.Parent = pastaAudio
	end
	local itens = {}
	for nome, d in SONS_DEF do
		local a = Instance.new("AudioPlayer")
		a.Name = nome
		a.Asset = d.asset
		a.Looping = d.loop == true
		a.Volume = 0
		a.Parent = pastaAudio
		local eq = Instance.new("AudioEqualizer")
		eq.Name = nome .. "EQ"
		eq.LowGain = d.low or 0
		eq.MidGain = d.mid or 0
		eq.HighGain = d.high or 0
		eq.Parent = pastaAudio
		ligarFio(a, eq)
		ligarFio(eq, fader or saidaPropria)
		itens[nome] = { a = a, fallback = d.fallback, usandoPropria = fader == nil, tweens = {} }
		if d.fallback then
			task.delay(2.5, function()
				if a.Parent and not a.IsReady then
					a.Asset = d.fallback
				end
			end)
		end
	end
	bancoSons = { pasta = pastaAudio, itens = itens }
	return bancoSons
end

local function ganhoAudio(item)
	if not SomEstadio.ativo() then
		return 0
	end
	return if item.usandoPropria then SomEstadio.ganho() else 1
end

local function pararSom(nome, fadeOut)
	if not bancoSons then
		return
	end
	local item = bancoSons.itens[nome]
	if not item then
		return
	end
	for _, tw in item.tweens do
		tw:Cancel()
	end
	table.clear(item.tweens)
	if fadeOut and fadeOut > 0 and item.a.IsPlaying then
		local tw = TweenService:Create(item.a, TweenInfo.new(fadeOut, Enum.EasingStyle.Sine), { Volume = 0 })
		table.insert(item.tweens, tw)
		tw:Play()
		task.delay(fadeOut + 0.02, function()
			if item.a.Volume <= 0.005 then
				item.a:Stop()
			end
		end)
	else
		item.a.Volume = 0
		item.a:Stop()
	end
end

local function pararTodosSons()
	if not bancoSons then
		return
	end
	for nome in bancoSons.itens do
		pararSom(nome)
	end
end

local function tocarCena(nome, vol, vel, duracao, velFinal)
	local b = garantirSons()
	local item = b.itens[nome]
	if not item then
		return
	end
	local g = ganhoAudio(item)
	if g <= 0 then
		return
	end
	for _, tw in item.tweens do
		tw:Cancel()
	end
	table.clear(item.tweens)
	local a = item.a
	if not a.IsReady and item.fallback and a.Asset ~= item.fallback then
		a.Asset = item.fallback
	end
	a:Stop()
	a.TimePosition = 0
	a.PlaybackSpeed = vel or 1
	a.Volume = (vol or 0.25) * g
	a:Play()
	if velFinal then
		local tw = TweenService:Create(a, TweenInfo.new(duracao or 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { PlaybackSpeed = velFinal })
		table.insert(item.tweens, tw)
		tw:Play()
	end
	if duracao and duracao > 0 then
		local queda = math.min(0.18, duracao * 0.4)
		task.delay(math.max(duracao - queda, 0), function()
			if a.IsPlaying then
				local tw = TweenService:Create(a, TweenInfo.new(queda, Enum.EasingStyle.Sine), { Volume = 0 })
				table.insert(item.tweens, tw)
				tw:Play()
			end
		end)
		task.delay(duracao + 0.03, function()
			if a.Volume <= 0.01 then
				a:Stop()
			end
		end)
	end
end

-- Pede ao Streaming a regiao do portao do estadio enquanto o ovo ainda esta rachando.
function EntradaSecreto.preparar(area)
	garantirSons()
	local lc = Areas.localChute(area or 1)
	local portao = V(lc.X, 10, EntradaSecreto.Cena.portaoZ)
	task.spawn(function()
		pcall(jogador.RequestStreamAroundAsync, jogador, portao, 4)
	end)
end

-- Verifica se o portao real do estadio ja chegou pelo Streaming.
local function portaoCarregado(area, xCampo)
	local est
	if area == 1 then
		local arq = workspace:FindFirstChild("ChuteDeAura") and workspace.ChuteDeAura:FindFirstChild("Arquibancada")
		est = arq and arq:FindFirstChild("Casca")
	else
		local ca = workspace:FindFirstChild("ChuteDeAuraAreas")
		local c = ca and ca:FindFirstChild("Campo" .. area)
		est = c and c:FindFirstChild("Estadio")
	end
	if not est then
		return false
	end
	for _, d in est:GetChildren() do
		if d.Name == "PilarPortao" and d:IsA("BasePart") and abs(d.Position.X - xCampo) < 30 then
			return true
		end
	end
	return false
end

-- Plano B se o Streaming nao entregar o portao a tempo: monta a fachada do portao localmente nas cores do campo.
local function montarPortaoReserva(pai, area, xCampo, zPortao)
	local pal = PALETA_PORTAO[area] or PALETA_PORTAO[1]
	local m = novo("Model", { Name = "PortaoReserva" }, pai)
	pecaLocal(m, "PilarEsq", V(5, 28, 7), CFrame.new(xCampo - 15.5, 14, zPortao), pal.esq)
	pecaLocal(m, "PilarDir", V(5, 28, 7), CFrame.new(xCampo + 15.5, 14, zPortao), pal.dir)
	pecaLocal(m, "ParedeEsq", V(22, 28, 4), CFrame.new(xCampo - 29, 14, zPortao), pal.parede)
	pecaLocal(m, "ParedeDir", V(22, 28, 4), CFrame.new(xCampo + 29, 14, zPortao), pal.parede)
	pecaLocal(m, "Verga", V(26, 10, 4), CFrame.new(xCampo, 23, zPortao), pal.parede:Lerp(CONTORNO, 0.14))
	pecaLocal(m, "CornijaPortao", V(64, 1.6, 5.2), CFrame.new(xCampo, 28.8, zPortao), pal.cornija)
	pecaLocal(m, "Letreiro", V(46, 9, 1.4), CFrame.new(xCampo, 35, zPortao + 1.2), Color3.fromRGB(24, 18, 58))
	local luzLetreiro = pecaLocal(m, "LetreiroLuz", V(47.6, 10.6, 0.8), CFrame.new(xCampo, 35, zPortao + 1.2), pal.cornija, Enum.Material.Neon)
	pecaLocal(m, "PosteEsq", V(1.2, 6, 1.2), CFrame.new(xCampo - 9, 30.5, zPortao + 0.6), pal.esq:Lerp(CONTORNO, 0.35))
	pecaLocal(m, "PosteDir", V(1.2, 6, 1.2), CFrame.new(xCampo + 9, 30.5, zPortao + 0.6), pal.dir:Lerp(CONTORNO, 0.35))
	return m, luzLetreiro
end

-- Corredor escuro da entrada + 4 lampadas que se acendem uma a uma.
-- Durante 4,6..5,5 s o invólucro da frente fica transparente para mostrar o portao real do estadio;
-- no breu (5,5..8,0 s) ele fecha por completo para nenhuma luz do dia, ceu ou outro jogador vazar.
local function montarCorredor(pai, xCampo, yChao, zPortao)
	local m = novo("Model", { Name = "CorredorSecreto" }, pai)
	local paredeCor = Color3.fromRGB(10, 12, 20)
	local chaoCor = Color3.fromRGB(74, 82, 108) -- claro o bastante para a luz desenhar o contorno das chuteiras
	-- Tunel interno (atras do vao do portao: bloqueia as casinhas de fora na tomada 4,6..5,5 s)
	pecaLocal(m, "FundoTunel", V(30, 22, 1.5), CFrame.new(xCampo, yChao + 10.5, zPortao + 16), PRETO)
	pecaLocal(m, "TetoTunel", V(28, 1.5, 22), CFrame.new(xCampo, yChao + 17.8, zPortao + 5.5), paredeCor)
	pecaLocal(m, "ParedeTunelE", V(1.5, 19, 22), CFrame.new(xCampo - 13.2, yChao + 9, zPortao + 5.5), paredeCor)
	pecaLocal(m, "ParedeTunelD", V(1.5, 19, 22), CFrame.new(xCampo + 13.2, yChao + 9, zPortao + 5.5), paredeCor)
	local piso = pecaLocal(m, "PisoTunel", V(25.5, 0.08, 30), CFrame.new(xCampo, yChao - 0.02, zPortao - 3.5), chaoCor) -- rente ao gramado: mais alto que isso esconde as chuteiras

	-- Casulo que fecha o campo inteiro em volta da camera quando o disjuntor cai aos 5,5 s
	local casulo = {}
	table.insert(casulo, pecaLocal(m, "CasuloTeto", V(34, 1.5, 34), CFrame.new(xCampo, yChao + 17.8, zPortao - 21), PRETO, Enum.Material.SmoothPlastic, 1))
	table.insert(casulo, pecaLocal(m, "CasuloEsq", V(1.5, 20, 34), CFrame.new(xCampo - 15.5, yChao + 9.5, zPortao - 21), PRETO, Enum.Material.SmoothPlastic, 1))
	table.insert(casulo, pecaLocal(m, "CasuloDir", V(1.5, 20, 34), CFrame.new(xCampo + 15.5, yChao + 9.5, zPortao - 21), PRETO, Enum.Material.SmoothPlastic, 1))
	table.insert(casulo, pecaLocal(m, "CasuloTrasCam", V(34, 20, 1.5), CFrame.new(xCampo, yChao + 9.5, zPortao - 37), PRETO, Enum.Material.SmoothPlastic, 1))

	-- 4 luminarias no teto do corredor + feixes suaves de luz
	local lampadas = {}
	local zLampadas = { zPortao + 4.0, zPortao - 0.2, zPortao - 4.2, zPortao - 8.2 }
	for i = 1, 4 do
		local zl = zLampadas[i]
		local suporte = pecaLocal(m, "SuporteLamp" .. i, V(4.6, 0.35, 1.1), CFrame.new(xCampo, yChao + 11.4, zl), Color3.fromRGB(22, 25, 38), Enum.Material.SmoothPlastic, 1)
		local bulbo = pecaLocal(m, "BulboLamp" .. i, V(3.8, 0.18, 0.65), CFrame.new(xCampo, yChao + 11.2, zl), Color3.fromRGB(215, 245, 255), Enum.Material.Neon, 1)
		local spot = novo("SpotLight", {
			Face = Enum.NormalId.Bottom,
			Angle = 52 + i * 4,
			Brightness = 0,
			Range = 20,
			Color = Color3.fromRGB(215, 242, 255):Lerp(COR_SECRETO, 0.18),
			Shadows = false,
			Enabled = false,
		}, bulbo)
		-- Cone de nevoa de luz bem sutil para dar volume de cinema no escuro
		local a0 = novo("Attachment", { Position = V(0, 0, 0) }, bulbo)
		local chaoAlvo = pecaLocal(m, "AlvoLamp" .. i, V(0.5, 0.1, 0.5), CFrame.new(xCampo, yChao + 0.28, zl), PRETO, Enum.Material.SmoothPlastic, 1)
		local a1 = novo("Attachment", { Position = V(0, 0, 0) }, chaoAlvo)
		local feixe = novo("Beam", {
			Attachment0 = a0,
			Attachment1 = a1,
			FaceCamera = true,
			Width0 = 2.2,
			Width1 = 7.4 + i * 0.6,
			LightEmission = 1,
			LightInfluence = 0,
			Brightness = 0.8,
			Color = ColorSequence.new(Color3.fromRGB(210, 245, 255), COR_SECRETO),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.84),
				NumberSequenceKeypoint.new(0.65, 0.94),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Enabled = false,
		}, bulbo)
		lampadas[i] = { suporte = suporte, bulbo = bulbo, spot = spot, feixe = feixe }
	end

	local function fecharCasulo(sim)
		local tr = if sim then 0 else 1
		for _, p in casulo do
			p.Transparency = tr
		end
		piso.Transparency = if sim then 0 else 0.15
		for _, l in lampadas do
			l.suporte.Transparency = tr
		end
	end

	local function acenderLampada(i)
		local l = lampadas[i]
		if not l or l.acesa then
			return
		end
		l.acesa = true
		l.bulbo.Transparency = 0.08
		l.spot.Enabled = true
		l.spot.Brightness = 1.6 + i * 0.45
		l.feixe.Enabled = true
	end

	-- Luz que anda na frente do craque: sem ela ele some no vao entre duas lampadas
	local guia = pecaLocal(m, "LuzGuia", V(0.2, 0.2, 0.2), CFrame.new(xCampo, yChao + 1, zPortao), PRETO, Enum.Material.SmoothPlastic, 1)
	local luzGuia = novo("PointLight", { Brightness = 0, Range = 11, Color = Color3.fromRGB(215, 242, 255), Shadows = false, Enabled = false }, guia)
	local ALTURA_GUIA = { 1.1, 1.8, 2.8, 3.1 }
	local FORCA_GUIA = { 1.5, 1.5, 1.6, 1.8 }
	local function seguir(z, nivel)
		luzGuia.Enabled = nivel > 0
		if nivel > 0 then
			guia.CFrame = CFrame.new(xCampo, yChao + ALTURA_GUIA[nivel], z - 4)
			luzGuia.Brightness = FORCA_GUIA[nivel]
		end
	end

	return {
		modelo = m,
		seguir = seguir,
		fecharCasulo = fecharCasulo,
		acenderLampada = acenderLampada,
	}
end

-- Guarda e devolve o estado completo de Lighting (compativel com MundosCeu e AmbienteVoo).
local PROPS_LUZ = {
	"Brightness", "Ambient", "OutdoorAmbient",
	"EnvironmentDiffuseScale", "EnvironmentSpecularScale",
	"ExposureCompensation", "FogColor", "FogEnd", "FogStart",
}

local function guardarLuz()
	local salvo = { props = {}, atms = {}, efeitos = {} }
	for _, k in PROPS_LUZ do
		salvo.props[k] = Lighting[k]
	end
	for _, c in Lighting:GetChildren() do
		if c:IsA("Atmosphere") then
			salvo.atms[c] = { Color = c.Color, Decay = c.Decay, Density = c.Density, Haze = c.Haze, Glare = c.Glare }
		elseif c:IsA("ColorCorrectionEffect") or c:IsA("BloomEffect") or c:IsA("SunRaysEffect") then
			salvo.efeitos[c] = c.Enabled
		end
	end
	local cc = novo("ColorCorrectionEffect", { Name = "EntradaSecretoCC", Brightness = 0, Contrast = 0, Saturation = 0, TintColor = BRANCO }, Lighting)
	salvo.cc = cc

	function salvo.escurecer(fator, breuTotal)
		-- fator: 1 = luz normal do mundo; 0 = tudo apagado
		fator = clamp(fator, 0, 1)
		Lighting.Brightness = salvo.props.Brightness * fator
		Lighting.Ambient = PRETO:Lerp(salvo.props.Ambient, fator)
		Lighting.OutdoorAmbient = PRETO:Lerp(salvo.props.OutdoorAmbient, fator)
		Lighting.EnvironmentDiffuseScale = salvo.props.EnvironmentDiffuseScale * fator
		Lighting.EnvironmentSpecularScale = salvo.props.EnvironmentSpecularScale * fator
		for atm, v in salvo.atms do
			if atm.Parent then
				atm.Color = PRETO:Lerp(v.Color, fator)
				atm.Decay = PRETO:Lerp(v.Decay, fator)
			end
		end
		if cc.Parent then
			cc.Brightness = if breuTotal then -1 else -0.03 * (1 - fator)
			cc.Contrast = 0.16 * (1 - fator)
			cc.TintColor = Color3.fromRGB(190, 210, 240):Lerp(BRANCO, fator)
		end
	end

	function salvo.restaurar()
		if salvo.restaurado then
			return
		end
		salvo.restaurado = true
		for k, v in salvo.props do
			Lighting[k] = v
		end
		for atm, v in salvo.atms do
			if atm.Parent then
				for k, val in v do
					atm[k] = val
				end
			end
		end
		for ef, en in salvo.efeitos do
			if ef.Parent then
				ef.Enabled = en
			end
		end
		if cc and cc.Parent then
			cc:Destroy()
		end
	end

	return salvo
end

-- Prepara as faixas de revelacao por altura no proprio craque (garante breu real e revelacao exata em qualquer qualidade grafica):
--   nivel 0 = breu (invisivel / 100% preto)
--   nivel 1 = chuteiras
--   nivel 2 = pernas (meias, canelas e calcao)
--   nivel 3 = corpo, bracos e numero na frente/costas
--   nivel 4 = quase o rosto (gola e contorno do queixo; rosto e cabelo continuam no escuro)
--   nivel 5 = revelado por completo (cores, rosto, brilhos e luz originais)
local function prepararRevelacaoCraque(modelo, craque)
	Boneco.mexer(modelo, {})
	Boneco.posar(modelo, CFrame.identity, 1, 1)
	local tam = (4.4 / 5.2) * ((craque.visual and craque.visual.t) or 1) * modelo:GetScale()
	local pecas, decalques, brilhos, textos = {}, {}, {}, {}

	-- Numero temporario no peito para a 3a lampada ("3a corpo e numero") aparecer enquanto ele anda de frente para a camera
	local tronco = modelo:FindFirstChild("Tronco")
	local guiPeito
	if tronco and tronco:IsA("BasePart") and craque.numero and craque.numero ~= "" then
		local costasGui = tronco:FindFirstChildOfClass("SurfaceGui")
		local costasTxt = costasGui and costasGui:FindFirstChildOfClass("TextLabel")
		local corNum = if costasTxt then costasTxt.TextColor3 else BRANCO
		guiPeito = novo("SurfaceGui", {
			Name = "NumeroPeitoSecreto",
			Face = Enum.NormalId.Front,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 42,
			LightInfluence = 0,
			MaxDistance = 60,
		}, tronco)
		local lbl = novo("TextLabel", {
			BackgroundTransparency = 1,
			TextScaled = true,
			Text = craque.numero,
			Position = UDim2.fromScale(0.24, 0.22),
			Size = UDim2.fromScale(0.52, 0.52),
			FontFace = Font.fromEnum(Enum.Font.LuckiestGuy),
			TextColor3 = corNum,
		}, guiPeito)
		novo("UIStroke", { Thickness = 2, Color = CONTORNO }, lbl)
	end

	for _, d in modelo:GetDescendants() do
		if d:IsA("BasePart") and d ~= modelo.PrimaryPart then
			local yDesign = d.Position.Y / math.max(tam, 0.01)
			local ehCabeca = d.Name == "Cabeca"
			local faixa
			if yDesign < 0.36 then
				faixa = 1 -- chuteiras
			elseif yDesign < 1.92 then
				faixa = 2 -- pernas e calcao
			elseif yDesign < 3.86 and not ehCabeca then
				faixa = 3 -- tronco e bracos
			elseif yDesign < 4.05 and not ehCabeca then
				faixa = 4 -- gola / ombro alto ("quase o rosto")
			else
				faixa = 5 -- cabeca, cabelo e acessorios do rosto
			end
			table.insert(pecas, { p = d, cor = d.Color, transp = d.Transparency, faixa = faixa, ehCabeca = ehCabeca })
		elseif d:IsA("Decal") then
			local noTronco = d.Parent and d.Parent.Name == "Tronco"
			table.insert(decalques, { d = d, cor = d.Color3, transp = d.Transparency, faixa = if noTronco then 3 else 5 })
		elseif d:IsA("SurfaceGui") then
			local lbl = d:FindFirstChildOfClass("TextLabel")
			local stroke = lbl and lbl:FindFirstChildOfClass("UIStroke")
			table.insert(textos, {
				gui = d,
				lbl = lbl,
				stroke = stroke,
				cor = lbl and lbl.TextColor3 or BRANCO,
				corStroke = stroke and stroke.Color or CONTORNO,
				lightInf = d.LightInfluence,
			})
		elseif d:IsA("PointLight") or d:IsA("ParticleEmitter") then
			table.insert(brilhos, { obj = d, ativo = d.Enabled })
		end
	end

	local nivelAtual = -1
	local function aplicarNivel(nivel)
		if nivel == nivelAtual then
			return
		end
		nivelAtual = nivel
		if nivel >= 5 then
			if guiPeito and guiPeito.Parent then
				guiPeito:Destroy()
			end
			for _, q in pecas do
				q.p.Color = q.cor
				q.p.Transparency = q.transp
			end
			for _, q in decalques do
				q.d.Color3 = q.cor
				q.d.Transparency = q.transp
			end
			for _, q in textos do
				if q.gui.Parent then
					q.gui.Enabled = true
					q.gui.LightInfluence = q.lightInf
					if q.lbl then q.lbl.TextColor3 = q.cor end
					if q.stroke then q.stroke.Color = q.corStroke end
				end
			end
			for _, q in brilhos do
				q.obj.Enabled = q.ativo
			end
			return
		end

		for _, q in brilhos do
			q.obj.Enabled = false
		end
		for _, q in pecas do
			if nivel <= 0 then
				q.p.Transparency = 1
			elseif q.faixa <= nivel then
				q.p.Transparency = q.transp
				local luz = if nivel == 4 then 1.0 elseif q.faixa == nivel then 0.94 else 0.80
				q.p.Color = PRETO:Lerp(q.cor, luz)
			elseif nivel == 4 and q.ehCabeca then
				-- 4a lampada ("quase o rosto"): o queixo aparece na penumbra, sem tracos nem cabelo
				q.p.Transparency = 0.18
				q.p.Color = PRETO:Lerp(q.cor, 0.30)
			else
				q.p.Transparency = 1
			end
		end
		for _, q in decalques do
			if nivel <= 0 or q.faixa > nivel then
				q.d.Transparency = 1
			else
				q.d.Transparency = q.transp
				q.d.Color3 = PRETO:Lerp(q.cor, 0.85)
			end
		end
		for _, q in textos do
			if q.gui.Parent then
				local visivel = nivel >= 3
				q.gui.Enabled = visivel
				if visivel then
					q.gui.LightInfluence = 0
					if q.lbl then q.lbl.TextColor3 = PRETO:Lerp(q.cor, 0.9) end
					if q.stroke then q.stroke.Color = PRETO:Lerp(q.corStroke, 0.9) end
				end
			end
		end
	end

	return aplicarNivel
end

-- Clona o avatar do jogador localmente no circulo de chute (R6 ou R15, qualquer tamanho) sem replicar nada para os outros.
local function criarCloneJogador(pai, posCirculo, yChao)
	local char = jogador.Character
	if not char then
		return nil
	end
	local humReal = char:FindFirstChildOfClass("Humanoid")
	local raizReal = char:FindFirstChild("HumanoidRootPart")
	local cabecaReal = char:FindFirstChild("Head")
	if not (humReal and humReal.Health > 0 and raizReal and raizReal:IsA("BasePart") and cabecaReal and cabecaReal:IsA("BasePart")) then
		return nil
	end

	-- Mede a distancia real dos pes ate o HumanoidRootPart para apoiar qualquer avatar no chao
	local minY = raizReal.Position.Y - (humReal.HipHeight + raizReal.Size.Y * 0.5)
	for _, d in char:GetChildren() do
		if d:IsA("BasePart") and d ~= raizReal then
			minY = math.min(minY, d.Position.Y - d.Size.Y * 0.5)
		end
	end
	local alturaRaiz = clamp(raizReal.Position.Y - minY, 1.4, 7.5)

	local eraArq = char.Archivable
	char.Archivable = true
	local ok, copia = pcall(char.Clone, char)
	char.Archivable = eraArq
	if not ok or not copia then
		return nil
	end
	copia.Name = "AvatarSecretoLocal"

	for _, d in copia:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("ForceField") or d:IsA("Sound") or d:IsA("AudioPlayer")
			or d:IsA("BillboardGui") or d:IsA("ProximityPrompt") or d:IsA("Highlight") then
			d:Destroy()
		elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") then
			d.Enabled = false
		elseif d:IsA("Humanoid") then
			d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			d.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			local anim = d:FindFirstChildOfClass("Animator")
			if anim then
				anim:Destroy()
			end
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			d.AssemblyLinearVelocity, d.AssemblyAngularVelocity = ZERO, ZERO
		end
	end

	local raiz = copia:FindFirstChild("HumanoidRootPart") :: BasePart
	local cabeca = copia:FindFirstChild("Head") :: BasePart
	if not (raiz and cabeca) then
		copia:Destroy()
		return nil
	end
	raiz.Anchored = true
	for _, d in copia:GetDescendants() do
		if d:IsA("BasePart") and d ~= raiz then
			d.Anchored = false
		end
	end

	-- Olha para -Z (camera fica na frente, em -Z olhando para +Z, com a arquibancada ao fundo)
	local cfBase = CFrame.new(posCirculo.X, yChao + alturaRaiz, posCirculo.Z)
	copia:PivotTo(cfBase)
	copia.Parent = pai

	local ehR6 = copia:FindFirstChild("Torso") ~= nil
	local motores, constraints = {}, {}
	local mapaNomes = if ehR6
		then { ["Neck"] = "Neck", ["Right Shoulder"] = "RightShoulder", ["Left Shoulder"] = "LeftShoulder", ["RootJoint"] = "Root" }
		else { Neck = "Neck", Waist = "Waist", RightShoulder = "RightShoulder", RightElbow = "RightElbow", LeftShoulder = "LeftShoulder", LeftElbow = "LeftElbow", Root = "Root" }

	for _, d in copia:GetDescendants() do
		local chave = mapaNomes[d.Name]
		if chave then
			if d:IsA("Motor6D") and not motores[chave] then
				motores[chave] = { m = d, c0 = d.C0 }
			elseif d:IsA("AnimationConstraint") and not constraints[chave] then
				constraints[chave] = d
			end
		end
	end

	-- Esconde temporariamente o personagem real localmente para nao sobrepor na tomada do circulo
	local ocultos = {}
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			ocultos[d] = d.LocalTransparencyModifier
			d.LocalTransparencyModifier = 1
		end
	end

	local poseAtual = {}
	local conPre
	if next(constraints) ~= nil then
		conPre = RunService.PreSimulation:Connect(function()
			for k, c in constraints do
				if poseAtual[k] then
					c.Transform = poseAtual[k]
				end
			end
		end)
	end

	local function posarConfuso(u)
		-- u de 0 a 1 (3,0 a 4,0 s): susto curto, olha para a esquerda, olha para a direita e coca a cabeca
		local levanta = suave(clamp(u / 0.24, 0, 1))
		local coca = sin(math.max(u - 0.22, 0) * 26) * levanta
		local olhaYaw
		if u < 0.36 then
			olhaYaw = 26 * suave(u / 0.36)
		elseif u < 0.72 then
			olhaYaw = 26 - 54 * suave((u - 0.36) / 0.36)
		else
			olhaYaw = -28 + 24 * suave((u - 0.72) / 0.28)
		end
		local inclinaCab = 10 * sin(u * pi * 2.2) + 8 * suave(clamp((u - 0.65) / 0.35, 0, 1))

		if ehR6 then
			-- Em R6, C0 do Neck tem eixos rodados e Right Shoulder gira o braco em Z
			local rotNeck = CFrame.Angles(rad(-6 * levanta), rad(inclinaCab * 0.6), rad(-olhaYaw))
			local rotDir = CFrame.Angles(rad(-18 * levanta), rad(12 * levanta), rad((148 + coca * 14) * levanta))
			local rotEsq = CFrame.Angles(rad(10 * levanta), 0, rad((-34 - 6 * sin(u * 9)) * levanta))
			if motores.Neck then motores.Neck.m.C0 = motores.Neck.c0 * rotNeck end
			if motores.RightShoulder then motores.RightShoulder.m.C0 = motores.RightShoulder.c0 * rotDir end
			if motores.LeftShoulder then motores.LeftShoulder.m.C0 = motores.LeftShoulder.c0 * rotEsq end
		else
			local rotWaist = CFrame.Angles(rad(4 * levanta), rad(olhaYaw * 0.22), rad(-4 * levanta))
			local rotNeck = CFrame.Angles(rad(4 * levanta + coca * 3), rad(olhaYaw), rad(inclinaCab))
			local rotOmbroD = CFrame.Angles(rad(84 * levanta + coca * 4), rad(45 * levanta), rad(50 * levanta)) -- mao na lateral da cabeca
			local rotCotovD = CFrame.Angles(rad(100 * levanta - coca * 12), 0, 0)
			local rotOmbroE = CFrame.Angles(rad(8 * levanta), 0, rad(-10 * levanta - 3 * sin(u * 10)))
			local rotCotovE = CFrame.Angles(rad(22 * levanta), 0, 0)
			poseAtual.Waist = rotWaist
			poseAtual.Neck = rotNeck
			poseAtual.RightShoulder = rotOmbroD
			poseAtual.RightElbow = rotCotovD
			poseAtual.LeftShoulder = rotOmbroE
			poseAtual.LeftElbow = rotCotovE
			for nome, cfRot in poseAtual do
				if motores[nome] then
					motores[nome].m.C0 = motores[nome].c0 * cfRot
				end
			end
		end
	end

	local limpo = false
	local function limpar()
		if limpo then
			return
		end
		limpo = true
		if conPre then
			conPre:Disconnect()
		end
		for obj, ant in ocultos do
			if obj and obj.Parent then
				obj.LocalTransparencyModifier = ant
			end
		end
		table.clear(ocultos)
		if copia and copia.Parent then
			copia:Destroy()
		end
	end

	local alturaTorso = clamp(cabeca.Position.Y - raiz.Position.Y, 1.0, 4.5)
	local tamCabeca = clamp(math.max(cabeca.Size.Y, cabeca.Size.X * 0.65), 0.9, 3.2)
	return {
		modelo = copia,
		cabeca = cabeca,
		raiz = raiz,
		alturaTorso = alturaTorso,
		tamCabeca = tamCabeca,
		posar = posarConfuso,
		limpar = limpar,
	}
end

-- Esconde os pets/etiquetas da pasta local de efeitos para nenhum nome aparecer antes da revelacao.
local function esconderPetsLocais(pastaEfeitos, meuModelo)
	local guardados = { partes = {}, guis = {}, luzes = {} }
	for _, d in pastaEfeitos:GetDescendants() do
		if meuModelo and d:IsDescendantOf(meuModelo) then
			continue
		end
		if d:IsA("BasePart") then
			guardados.partes[d] = d.LocalTransparencyModifier
			d.LocalTransparencyModifier = 1
		elseif d:IsA("BillboardGui") or d:IsA("Highlight") then
			guardados.guis[d] = d.Enabled
			d.Enabled = false
		elseif d:IsA("Light") or d:IsA("ParticleEmitter") then
			guardados.luzes[d] = d.Enabled
			d.Enabled = false
		end
	end
	return function()
		for p, v in guardados.partes do
			if p.Parent then p.LocalTransparencyModifier = v end
		end
		for g, v in guardados.guis do
			if g.Parent then g.Enabled = v end
		end
		for l, v in guardados.luzes do
			if l.Parent then l.Enabled = v end
		end
	end
end

-- Tela 2D das interrogacoes pequenas + interrogacao gigante que toma a tela inteira.
local function criarTelaInterrogacoes()
	local pg = jogador:WaitForChild("PlayerGui")
	local gui = novo("ScreenGui", {
		Name = "EntradaSecretoGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 8,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, pg)

	local cortina = novo("Frame", {
		Name = "Cortina",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, 0),
		BackgroundColor3 = Color3.fromRGB(6, 8, 16),
		BorderSizePixel = 0,
		Active = false,
		Visible = false,
		ZIndex = 2,
	}, gui)
	local cantoCortina = novo("UICorner", { CornerRadius = UDim.new(1, 0) }, cortina)

	local pequenas = {}
	local coresPeq = { OURO, COR_SECRETO, BRANCO, COR_SECRETO }
	for i = 1, 4 do
		local t = novo("TextLabel", {
			Name = "Interrogacao" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(74, 74),
			BackgroundTransparency = 1,
			FontFace = Font.fromEnum(Enum.Font.LuckiestGuy),
			Text = "?",
			TextSize = 64,
			TextColor3 = coresPeq[i],
			AutoLocalize = false,
			Active = false,
			Visible = false,
			ZIndex = 4,
		}, gui)
		novo("UIStroke", { Color = CONTORNO, Thickness = 4.5 }, t)
		pequenas[i] = { rotulo = t, escala = novo("UIScale", { Scale = 0.01 }, t) }
	end

	local gigante = novo("TextLabel", {
		Name = "InterrogacaoGigante",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(170, 170),
		BackgroundTransparency = 1,
		FontFace = Font.fromEnum(Enum.Font.LuckiestGuy),
		Text = "?",
		TextSize = 100,
		TextColor3 = COR_SECRETO,
		AutoLocalize = false,
		Active = false,
		Visible = false,
		ZIndex = 5,
	}, gui)
	local tracoGigante = novo("UIStroke", { Color = CONTORNO, Thickness = 7 }, gigante)
	local escalaGigante = novo("UIScale", { Scale = 0.01 }, gigante)

	return {
		gui = gui,
		cortina = cortina,
		cantoCortina = cantoCortina,
		pequenas = pequenas,
		gigante = gigante,
		tracoGigante = tracoGigante,
		escalaGigante = escalaGigante,
		destruir = function()
			if gui and gui.Parent then
				gui:Destroy()
			end
		end,
	}
end

-- =====================================================================
-- AS 6 ANIMACOES PROPRIAS DE 5 SEGUNDOS (8,0 a 13,0 s)
-- Cada uma tem comeco, golpe principal com objeto/efeito e pose final parada.
-- =====================================================================
local MEMBROS = { "bracoE", "bracoD", "pernaE", "pernaD", "cabeca", "tronco" }
local VETORES = { "bracoE", "bracoD", "pernaE", "pernaD", "cabeca", "tronco", "corpo", "pos" }
local NUMEROS = { "amassa", "senta" }
local PERNA_ALT = 1.69

local function novaPose()
	local p = {}
	for _, k in VETORES do p[k] = ZERO end
	for _, k in NUMEROS do p[k] = 0 end
	return p
end

local function interpolarQuadros(lista, t, p)
	local n = #lista
	local i = 1
	while i < n and lista[i + 1].t <= t do
		i += 1
	end
	local a, b = lista[i], lista[math.min(i + 1, n)]
	local r = RITMOS[b.r or "suave"] or suave
	local k = if b == a then 1 else r((t - a.t) / math.max(b.t - a.t, 0.001))
	for _, c in VETORES do
		local va, vb = a[c] or ZERO, b[c] or ZERO
		p[c] = if va == vb then va else va + (vb - va) * k
	end
	for _, c in NUMEROS do
		local na, nb = a[c] or 0, b[c] or 0
		p[c] = na + (nb - na) * k
	end
end

local function aplicarPoseBoneco(modelo, baseCF, p)
	local juntas = {}
	for _, c in MEMBROS do
		local a = p[c]
		if a ~= ZERO then
			juntas[c] = CFrame.Angles(rad(a.X), rad(a.Y), rad(a.Z))
		end
	end
	Modelos.mexer(modelo, juntas)
	local escala = modelo:GetScale()
	local pos = p.pos
	if p.senta ~= 0 then
		pos -= V(0, p.senta * (PERNA_ALT - 0.42), 0)
	end
	local c = p.corpo
	local cf = baseCF * CFrame.new(pos * escala) * CFrame.fromEulerAnglesYXZ(rad(c.X), rad(c.Y), rad(c.Z))
	local s = clamp(p.amassa, -0.32, 0.32)
	Modelos.posar(modelo, cf, 1 - s * 0.6, 1 + s)
	return cf
end

-- Posicao aproximada da mao ou do pe no mundo para prender bola, teia, dedos e fumaca.
local function pontoMao(cfCorpo, escala, p, ladoD)
	local s = if ladoD then 1 else -1
	local ombro = V(s * 1.26, 3.12, 0) * escala
	local ang = if ladoD then p.bracoD else p.bracoE
	local rotT = CFrame.Angles(rad(p.tronco.X), rad(p.tronco.Y), rad(p.tronco.Z))
	local rotB = CFrame.Angles(rad(ang.X), rad(ang.Y), rad(ang.Z))
	local ponta = (rotT * (CFrame.new(ombro) * rotB * CFrame.new(0, -1.55 * escala, -0.15 * escala))).Position
	return (cfCorpo * CFrame.new(ponta)).Position
end

local function pontoPe(cfCorpo, escala, p, ladoD)
	local s = if ladoD then 1 else -1
	local quadril = V(s * 0.42, 1.68, 0) * escala
	local ang = if ladoD then p.pernaD else p.pernaE
	local rotP = CFrame.Angles(rad(ang.X), rad(ang.Y), rad(ang.Z))
	local ponta = (CFrame.new(quadril) * rotP * CFrame.new(0, -1.55 * escala, -0.35 * escala)).Position
	return (cfCorpo * CFrame.new(ponta)).Position
end

-- 1. Campinho: TEIOSO ("Peguei a bola na teia.")
-- Agacha, lanca uma teia com a mao, puxa a bola e a segura.
local Q_TEIOSO = {
	{ t = 0.00, pos = V(0, 0.5, 0), amassa = 0.08, bracoE = V(30, 0, -35), bracoD = V(30, 0, 35) },
	{ t = 0.55, r = "sai", senta = 0.62, amassa = -0.12, tronco = V(-22, -16, 0), cabeca = V(16, 18, 0), bracoD = V(-35, 0, 28), bracoE = V(-28, 0, -52), pernaE = V(18, 0, -22), pernaD = V(-14, 0, 22) },
	{ t = 0.92, r = "estala", senta = 0.52, tronco = V(-14, 18, 0), cabeca = V(10, -12, 0), bracoD = V(96, -20, 14), bracoE = V(-36, 0, -48), pernaE = V(16, 0, -20), pernaD = V(-12, 0, 20) },
	{ t = 1.42, senta = 0.50, tronco = V(-12, 18, 0), cabeca = V(10, -12, 0), bracoD = V(96, -20, 14), bracoE = V(-36, 0, -48), pernaE = V(16, 0, -20), pernaD = V(-12, 0, 20) },
	{ t = 1.88, r = "entra", senta = 0.20, amassa = 0.08, tronco = V(16, -24, 0), cabeca = V(6, 10, 0), bracoD = V(-42, 0, 44), bracoE = V(52, 0, -30), pernaE = V(-14, 0, -14), pernaD = V(24, 0, 14) },
	{ t = 2.42, r = "sai", pos = V(0, 1.05, 0), corpo = V(0, -180, 0), amassa = 0.12, bracoD = V(74, 0, -24), bracoE = V(74, 0, 24), pernaE = V(28, 0, -12), pernaD = V(-22, 0, 12) },
	{ t = 2.86, r = "estala", corpo = V(0, -360, 0), senta = 0.18, amassa = -0.14, tronco = V(-6, -10, 0), bracoD = V(64, 0, -26), bracoE = V(64, 0, 26), pernaE = V(0, 0, -16), pernaD = V(0, 0, 16) },
	{ t = 3.35, r = "estala", corpo = V(0, -360, 0), tronco = V(8, -12, 4), cabeca = V(8, 12, -4), bracoD = V(56, 0, -22), bracoE = V(92, 0, -20), pernaE = V(8, 0, -14), pernaD = V(-6, 0, 14) },
	{ t = 5.00, corpo = V(0, -360, 0), tronco = V(8, -12, 4), cabeca = V(8, 12, -4), bracoD = V(56, 0, -22), bracoE = V(92, 0, -20), pernaE = V(8, 0, -14), pernaD = V(-6, 0, 14) },
}

-- 2. Praia: DIMBALE ("Perna boa? As duas.")
-- Embaixadinha trocando de perna, para a bola e aponta para as duas.
local Q_DIMBALE = {
	{ t = 0.00 },
	{ t = 0.42, r = "sai", pos = V(0.18, 0.12, 0), corpo = V(0, -8, 4), tronco = V(-8, 10, 0), cabeca = V(-16, 0, 0), pernaE = V(68, 0, -6), pernaD = V(-8, 0, 6), bracoE = V(-24, 0, -32), bracoD = V(36, 0, 28) },
	{ t = 0.68, r = "entra", cabeca = V(-10, 0, 0), pernaE = V(0, 0, -8), pernaD = V(0, 0, 8), bracoE = V(16, 0, -22), bracoD = V(16, 0, 22) },
	{ t = 0.94, r = "sai", pos = V(-0.18, 0.14, 0), corpo = V(0, 8, -4), tronco = V(-8, -10, 0), cabeca = V(-16, 0, 0), pernaD = V(72, 0, 6), pernaE = V(-8, 0, -6), bracoD = V(-24, 0, 32), bracoE = V(36, 0, -28) },
	{ t = 1.20, r = "entra", cabeca = V(-8, 0, 0), pernaE = V(0, 0, -8), pernaD = V(0, 0, 8), bracoE = V(18, 0, -24), bracoD = V(18, 0, 24) },
	{ t = 1.46, r = "sai", pos = V(0.2, 0.18, 0), corpo = V(0, -10, 5), tronco = V(-10, 12, 0), cabeca = V(-14, 0, 0), pernaE = V(82, 0, -4), pernaD = V(-10, 0, 6), bracoE = V(-30, 0, -38), bracoD = V(46, 0, 32) },
	{ t = 1.72, r = "entra", cabeca = V(10, 0, 0), pernaE = V(0, 0, -8), pernaD = V(0, 0, 8), bracoE = V(22, 0, -28), bracoD = V(22, 0, 28) },
	{ t = 1.98, r = "sai", pos = V(-0.16, 0.35, 0), corpo = V(0, 12, -5), amassa = 0.08, tronco = V(-6, -14, 0), cabeca = V(18, 0, 0), pernaD = V(92, 0, 8), pernaE = V(-16, 0, -6), bracoD = V(-35, 0, 44), bracoE = V(58, 0, -36) },
	{ t = 2.45, r = "entra", cabeca = V(22, 0, 0), pernaE = V(0, 0, -12), pernaD = V(0, 0, 12), bracoE = V(35, 0, -42), bracoD = V(35, 0, 42) },
	-- Domina e trava a bola no chao
	{ t = 2.74, r = "estala", senta = 0.18, amassa = -0.14, tronco = V(-14, 0, 0), cabeca = V(-18, 0, 0), pernaD = V(34, 0, 10), pernaE = V(-8, 0, -14), bracoE = V(20, 0, -48), bracoD = V(20, 0, 48) },
	-- Aponta com as duas maos para as duas pernas!
	{ t = 3.22, r = "estala", senta = 0.20, tronco = V(-18, 0, 0), cabeca = V(18, -8, 6), pernaE = V(10, 0, -22), pernaD = V(10, 0, 22), bracoE = V(38, 0, -18), bracoD = V(38, 0, 18) },
	{ t = 5.00, senta = 0.20, tronco = V(-18, 0, 0), cabeca = V(18, 6, -5), pernaE = V(10, 0, -22), pernaD = V(10, 0, 22), bracoE = V(38, 0, -18), bracoD = V(38, 0, 18) },
}

-- 3. Neve: ENDRICACO ("Pequeno só no RG.")
-- Bate no peito, flexiona os bracos e pisa forte, com onda no chao.
local Q_ENDRICACO = {
	{ t = 0.00 },
	{ t = 0.28, r = "sai", bracoD = V(40, 0, 56), bracoE = V(20, 0, -30), pernaE = V(0, 0, -14), pernaD = V(0, 0, 14) },
	{ t = 0.46, r = "estala", amassa = -0.09, tronco = V(8, -8, 0), cabeca = V(8, 0, 0), bracoD = V(72, 0, -38), bracoE = V(22, 0, -32), pernaE = V(0, 0, -15), pernaD = V(0, 0, 15) },
	{ t = 0.66, r = "sai", bracoD = V(48, 0, 52), bracoE = V(48, 0, -52), pernaE = V(0, 0, -16), pernaD = V(0, 0, 16) },
	{ t = 0.86, r = "estala", amassa = -0.12, tronco = V(12, 0, 0), cabeca = V(12, 0, 0), bracoD = V(74, 0, -36), bracoE = V(74, 0, 36), pernaE = V(0, 0, -16), pernaD = V(0, 0, 16) },
	-- Flexiona os dois bracos como gigante
	{ t = 1.45, r = "estala", amassa = 0.10, senta = 0.14, tronco = V(16, 0, 0), cabeca = V(18, 0, 0), bracoE = V(96, 0, -82), bracoD = V(96, 0, 82), pernaE = V(0, 0, -20), pernaD = V(0, 0, 20) },
	{ t = 2.02, amassa = 0.08, senta = 0.14, tronco = V(14, 0, 0), cabeca = V(14, 0, 0), bracoE = V(96, 0, -82), bracoD = V(96, 0, 82), pernaE = V(0, 0, -20), pernaD = V(0, 0, 20) },
	-- Ergue a perna direita bem alto para o pisao
	{ t = 2.44, r = "sai", pos = V(-0.1, 0.42, 0), amassa = 0.12, tronco = V(18, -10, -8), cabeca = V(10, 0, 0), pernaD = V(88, 0, 18), pernaE = V(-10, 0, -12), bracoE = V(128, 0, -58), bracoD = V(128, 0, 58) },
	-- PISAO NO CHAO!
	{ t = 2.66, r = "entra", senta = 0.34, amassa = -0.24, tronco = V(-18, 6, 4), cabeca = V(-8, 0, 0), pernaD = V(22, 0, 24), pernaE = V(-14, 0, -20), bracoE = V(52, 0, -76), bracoD = V(52, 0, 76) },
	-- Pose final: peito estufado e bracos flexionados
	{ t = 3.20, r = "estala", senta = 0.14, amassa = 0.06, tronco = V(12, 0, 0), cabeca = V(10, 0, 0), pernaD = V(10, 0, 22), pernaE = V(-6, 0, -20), bracoE = V(88, 0, -76), bracoD = V(88, 0, 76) },
	{ t = 5.00, senta = 0.14, amassa = 0.05, tronco = V(12, 0, 0), cabeca = V(10, 0, 0), pernaD = V(10, 0, 22), pernaE = V(-6, 0, -20), bracoE = V(88, 0, -76), bracoD = V(88, 0, 76) },
}

-- 4. Vulcao: ZICORIA ("Falta? Já é gol.")
-- Ajeita a bola, dois passos para tras, cobra a falta perto da camera e abre os bracos.
local Q_ZICORIA = {
	{ t = 0.00, pos = V(0, 0, -0.3) },
	-- Agacha e ajeita a bola com as duas maos
	{ t = 0.45, r = "sai", senta = 0.68, pos = V(0, 0, -0.2), tronco = V(-34, 0, 0), cabeca = V(-16, 0, 0), bracoE = V(74, 0, 18), bracoD = V(74, 0, -18), pernaE = V(16, 0, -14), pernaD = V(16, 0, 14) },
	{ t = 0.92, senta = 0.66, pos = V(0, 0, -0.2), tronco = V(-32, 8, 0), cabeca = V(-14, -8, 0), bracoE = V(70, 0, 24), bracoD = V(78, 0, -14), pernaE = V(16, 0, -14), pernaD = V(16, 0, 14) },
	-- Dois passos medidos para tras na diagonal
	{ t = 1.32, r = "suave", pos = V(-0.65, 0.12, 1.35), corpo = V(0, -14, 0), tronco = V(-6, 0, 0), cabeca = V(-8, 8, 0), pernaE = V(-28, 0, -6), pernaD = V(24, 0, 6), bracoE = V(-12, 0, -18), bracoD = V(18, 0, 18) },
	{ t = 1.74, r = "suave", pos = V(-1.25, 0, 2.75), corpo = V(0, -18, 0), tronco = V(6, 0, 0), cabeca = V(4, 12, 0), pernaE = V(8, 0, -12), pernaD = V(-8, 0, 12), bracoE = V(8, 0, -24), bracoD = V(8, 0, 24) },
	-- Corrida de 2 passos e perna direita armada
	{ t = 2.12, r = "entra", pos = V(-0.65, 0.18, 1.45), corpo = V(0, -12, 0), tronco = V(-14, 16, 0), pernaE = V(48, 0, -8), pernaD = V(-42, 0, 8), bracoE = V(-36, 0, -32), bracoD = V(52, 0, 24) },
	{ t = 2.40, r = "sai", pos = V(-0.15, -0.05, 0.35), corpo = V(0, -6, 6), tronco = V(16, 30, 0), cabeca = V(-12, -16, 0), pernaD = V(-78, 0, 14), pernaE = V(22, 0, -10), bracoE = V(76, 0, -78), bracoD = V(-54, 0, 38) },
	-- Batida colocada na bola!
	{ t = 2.56, r = "entra", pos = V(0, 0.08, 0), corpo = V(0, 8, -8), amassa = 0.09, tronco = V(-18, -26, 0), cabeca = V(10, 14, 0), pernaD = V(96, 0, -14), pernaE = V(-16, 0, -8), bracoE = V(-48, 0, -58), bracoD = V(38, 0, 62) },
	-- Abre os bracos comemorando o gol certo!
	{ t = 3.22, r = "estala", pos = V(0.15, 0, -0.55), corpo = V(0, 0, 0), tronco = V(14, 0, 0), cabeca = V(16, 0, 0), bracoE = V(96, 0, -86), bracoD = V(96, 0, 86), pernaE = V(8, 0, -16), pernaD = V(-6, 0, 16) },
	{ t = 5.00, pos = V(0.15, 0, -0.55), tronco = V(14, 0, 0), cabeca = V(16, 0, 0), bracoE = V(96, 0, -86), bracoD = V(96, 0, 86), pernaE = V(8, 0, -16), pernaD = V(-6, 0, 16) },
}

-- 5. Galaxia: LAMINEANIMAL ("Dever de casa: 3 gols.")
-- Dribla para os lados, mostra 3 dedos e cruza os bracos.
local Q_LAMINE = {
	{ t = 0.00 },
	{ t = 0.45, r = "sai", pos = V(-1.25, 0.14, -0.15), corpo = V(0, 24, 10), senta = 0.18, tronco = V(-14, -14, 0), cabeca = V(8, -14, 0), pernaE = V(46, 0, -18), pernaD = V(-28, 0, 14), bracoE = V(36, 0, -48), bracoD = V(-26, 0, 38) },
	{ t = 0.98, r = "sai", pos = V(1.30, 0.16, -0.30), corpo = V(0, -26, -10), senta = 0.18, tronco = V(-14, 16, 0), cabeca = V(8, 16, 0), pernaD = V(50, 0, 18), pernaE = V(-30, 0, -14), bracoD = V(38, 0, 48), bracoE = V(-28, 0, -38) },
	{ t = 1.48, r = "sai", pos = V(-0.85, 0.12, -0.35), corpo = V(0, 18, 7), senta = 0.14, tronco = V(-10, -12, 0), pernaE = V(38, 0, -14), pernaD = V(-22, 0, 12), bracoE = V(30, 0, -40), bracoD = V(20, 0, 32) },
	-- Volta pro meio pisando na bola e ergue a mao direita mostrando 3 dedos
	{ t = 2.02, r = "estala", pos = V(0, 0, -0.2), corpo = V(0, -8, 0), tronco = V(8, -10, 0), cabeca = V(8, 8, -5), pernaE = V(26, 0, -10), pernaD = V(-4, 0, 12), bracoD = V(106, 0, 18), bracoE = V(-12, 0, -20) },
	{ t = 3.25, pos = V(0, 0, -0.2), corpo = V(0, -8, 0), tronco = V(8, -10, 0), cabeca = V(8, 8, -5), pernaE = V(26, 0, -10), pernaD = V(-4, 0, 12), bracoD = V(108, 0, 18), bracoE = V(-12, 0, -20) },
	-- Cruza os bracos na pose final!
	{ t = 3.65, r = "estala", pos = V(0, 0, -0.2), amassa = -0.05, tronco = V(8, 0, 0), cabeca = V(8, 0, 0), pernaE = V(24, 0, -10), pernaD = V(-4, 0, 12), bracoE = V(56, 0, 52), bracoD = V(70, 0, -52) },
	{ t = 5.00, pos = V(0, 0, -0.2), tronco = V(8, 0, 0), cabeca = V(8, 0, 0), pernaE = V(24, 0, -10), pernaD = V(-4, 0, 12), bracoE = V(56, 0, 52), bracoD = V(70, 0, -52) },
}

-- 6. Reino: PUSKANHAO ("Canhota de canhão. Bum!")
-- Carrega a perna esquerda, chuta com recuo de canhao e sopra a chuteira.
local Q_PUSKANHAO = {
	{ t = 0.00 },
	-- Carrega a canhota (pernaE) bem la atras acumulando energia
	{ t = 0.55, r = "sai", senta = 0.16, corpo = V(0, 18, -5), tronco = V(12, -24, 0), cabeca = V(-8, 18, 0), pernaE = V(-62, 0, -14), pernaD = V(18, 0, 10), bracoD = V(64, 0, 66), bracoE = V(-42, 0, -34) },
	{ t = 1.48, r = "entra", senta = 0.24, amassa = -0.12, corpo = V(0, 26, -8), tronco = V(20, -34, 0), cabeca = V(-10, 24, 0), pernaE = V(-92, 0, -18), pernaD = V(26, 0, 12), bracoD = V(78, 0, 78), bracoE = V(-58, 0, -42) },
	-- TIRO DE CANHAO COM A CANHOTA!
	{ t = 1.66, r = "entra", pos = V(0, 0.18, 0), amassa = 0.14, corpo = V(0, -14, 10), tronco = V(-20, 28, 0), cabeca = V(8, -14, 0), pernaE = V(112, 0, 10), pernaD = V(-18, 0, 10), bracoD = V(-52, 0, 56), bracoE = V(42, 0, -58) },
	-- Recuo pesado do canhao arrastando para tras!
	{ t = 2.08, r = "sai", pos = V(0, 0, 1.35), senta = 0.22, amassa = -0.14, corpo = V(0, -6, 0), tronco = V(14, 10, 0), cabeca = V(6, 0, 0), pernaE = V(32, 0, -12), pernaD = V(-20, 0, 14), bracoD = V(-24, 0, 48), bracoE = V(-24, 0, -48) },
	-- Ergue a chuteira esquerda fumegante e inclina a cabeca para soprar a fumaca
	{ t = 2.62, r = "estala", pos = V(0, 0, 1.15), tronco = V(-26, -12, 6), cabeca = V(-24, 14, 0), pernaE = V(84, 0, 18), pernaD = V(-6, 0, 10), bracoE = V(62, 0, 16), bracoD = V(18, 0, 34) },
	{ t = 3.46, pos = V(0, 0, 1.15), tronco = V(-24, -12, 6), cabeca = V(-20, 10, 0), pernaE = V(84, 0, 18), pernaD = V(-6, 0, 10), bracoE = V(62, 0, 16), bracoD = V(18, 0, 34) },
	-- Pose final de artilheiro: punho erguido e peito aberto
	{ t = 3.88, r = "estala", pos = V(0, 0, 0.9), tronco = V(12, -10, 0), cabeca = V(10, 8, 0), pernaE = V(8, 0, -16), pernaD = V(-6, 0, 16), bracoE = V(126, 0, -18), bracoD = V(18, 0, 32) },
	{ t = 5.00, pos = V(0, 0, 0.9), tronco = V(12, -10, 0), cabeca = V(10, 8, 0), pernaE = V(8, 0, -16), pernaD = V(-6, 0, 16), bracoE = V(126, 0, -18), bracoD = V(18, 0, 32) },
}

local function prepararAnimacaoSecreto(id, modelo, craque, area, baseCF, pastaCena, ctx)
	local escala = modelo:GetScale()
	local chaoY = baseCF.Position.Y
	local pose = novaPose()
	local marcos = {}
	local function umaVez(chave)
		if marcos[chave] then
			return false
		end
		marcos[chave] = true
		return true
	end

	-- Bola usada por teioso, dimbale, zicoria, lamineanimal e puskanhao
	local bola
	if id ~= "endricaco" then
		bola = Modelos.bola(0.78, id == "zicoria" or id == "puskanhao", area)
		bola.Parent = pastaCena
	end

	-- Objetos especificos
	local teiaPonta0, teiaPonta1, teiaFeixe, teiaAncora
	if id == "teioso" and bola then
		local pMao = pecaLocal(pastaCena, "TeiaMao", V(0.15, 0.15, 0.15), baseCF, BRANCO, Enum.Material.SmoothPlastic, 1)
		teiaAncora = pMao
		teiaPonta0 = novo("Attachment", {}, pMao)
		teiaPonta1 = novo("Attachment", {}, bola.PrimaryPart)
		teiaFeixe = novo("Beam", {
			Attachment0 = teiaPonta0,
			Attachment1 = teiaPonta1,
			FaceCamera = true,
			Width0 = 0.16,
			Width1 = 0.28,
			Color = ColorSequence.new(BRANCO),
			LightEmission = 0.7,
			LightInfluence = 0,
			Brightness = 3,
			Enabled = false,
		}, pMao)
	end

	local dedos = {}
	if id == "lamineanimal" then
		local cab = modelo:FindFirstChild("Cabeca") :: BasePart?
		local corPele = if cab then cab.Color else Color3.fromRGB(222, 170, 126)
		for i = 1, 3 do
			dedos[i] = pecaLocal(pastaCena, "Dedo" .. i, V(0.18, 0.52, 0.18) * escala, baseCF, corPele, Enum.Material.SmoothPlastic, 1)
		end
	end

	local placasChao = {}
	local fumacaBota, botaAncora
	if id == "puskanhao" then
		botaAncora = pecaLocal(pastaCena, "FumacaBota", V(0.2, 0.2, 0.2), baseCF, BRANCO, Enum.Material.SmoothPlastic, 1)
		fumacaBota = novo("ParticleEmitter", {
			Texture = T_PART .. "smoke_main.dds",
			Rate = 0,
			Color = ColorSequence.new(Color3.fromRGB(240, 244, 255), Color3.fromRGB(165, 175, 195)),
			LightInfluence = 0.25,
			Lifetime = NumberRange.new(0.45, 0.85),
			Speed = NumberRange.new(2.5, 5.5),
			SpreadAngle = Vector2.new(22, 22),
			EmissionDirection = Enum.NormalId.Right,
			Acceleration = V(0, 4, 0),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1.35) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }),
		}, botaAncora)
	end

	return function(t)
		if id == "teioso" then
			interpolarQuadros(Q_TEIOSO, t, pose)
			if t > 3.35 then
				pose.amassa = sin((t - 3.35) * 3.5) * 0.02
			end
			local cfCorpo = aplicarPoseBoneco(modelo, baseCF, pose)
			local maoD = pontoMao(cfCorpo, escala, pose, true)
			local posInicialBola = baseCF.Position + V(3.7, 0.78, -3.4)
			if teiaAncora then
				teiaAncora.CFrame = CFrame.new(maoD)
			end
			if t < 0.90 then
				bola:PivotTo(CFrame.new(posInicialBola) * CFrame.Angles(0, t * 1.4, 0))
			elseif t < 1.42 then
				if umaVez("teia") then
					SomEstadio.tocar("rede", 1.18)
					SomEstadio.tocar("anel", 1.15)
				end
				if teiaFeixe then teiaFeixe.Enabled = true end
				local k = clamp((t - 0.90) / 0.16, 0, 1)
				if teiaPonta1 and bola.PrimaryPart then
					teiaPonta1.WorldPosition = maoD:Lerp(posInicialBola, k)
				end
				if k >= 1 and umaVez("prendeu") then
					Efeitos.onda(posInicialBola, V(0, 0, -1), BRANCO, 5.5, 0.28)
					Efeitos.particulas(posInicialBola, BRANCO, 12, 0.5, 16)
				end
				bola:PivotTo(CFrame.new(posInicialBola))
			elseif t < 2.45 then
				if umaVez("puxa") then
					SomEstadio.tocar("carga", 1.1)
				end
				local k = entra((t - 1.42) / 1.03)
				local arco = posInicialBola:Lerp(maoD + V(-0.35, 0.1, -0.45), k) + V(0, sin(k * pi) * 1.8, 0)
				bola:PivotTo(CFrame.new(arco) * CFrame.Angles(-t * 9, 0, 0))
				if teiaPonta1 then teiaPonta1.WorldPosition = arco end
			else
				if teiaFeixe and teiaFeixe.Enabled then
					teiaFeixe.Enabled = false
					if umaVez("pegou") then
						SomEstadio.tocar("bate", 1.15)
						Efeitos.particulas(maoD, BRANCO, 16, 0.55, 18)
						ctx.tremer(0.24)
					end
				end
				local encaixe = (cfCorpo * CFrame.new(0.85 * escala, 2.35 * escala, -1.05 * escala)).Position
				bola:PivotTo(CFrame.new(encaixe) * CFrame.Angles(0, t * 1.2, 0))
			end

		elseif id == "dimbale" then
			interpolarQuadros(Q_DIMBALE, t, pose)
			if t > 3.25 then
				local p = sin((t - 3.25) * 6)
				pose.bracoE += V(p * 8, 0, 0)
				pose.bracoD -= V(p * 8, 0, 0)
				pose.amassa = p * 0.02
			end
			local cfCorpo = aplicarPoseBoneco(modelo, baseCF, pose)
			local frente = baseCF.Position + V(0, 0.78, -1.35)
			local toques = {
				{ de = 0.00, ate = 0.44, x0 = 0.0, x1 = -0.55, h = 1.6, esq = true },
				{ de = 0.44, ate = 0.94, x0 = -0.55, x1 = 0.55, h = 2.1, esq = false },
				{ de = 0.94, ate = 1.46, x0 = 0.55, x1 = -0.55, h = 2.3, esq = true },
				{ de = 1.46, ate = 1.98, x0 = -0.55, x1 = 0.48, h = 2.7, esq = false },
				{ de = 1.98, ate = 2.74, x0 = 0.48, x1 = 0.0, h = 3.6, esq = true },
			}
			if t < 2.74 then
				for idx, q in toques do
					if t >= q.de and t <= q.ate then
						local u = (t - q.de) / (q.ate - q.de)
						local bx = q.x0 + (q.x1 - q.x0) * u
						local by = 0.85 + 4 * q.h * u * (1 - u)
						local posB = frente + V(bx, by, 0)
						bola:PivotTo(CFrame.new(posB) * CFrame.Angles(t * 7, t * 4, 0))
						if u > 0.92 and umaVez("embaixada" .. idx) then
							SomEstadio.tocar("clique", 0.92 + idx * 0.07)
							Efeitos.onda(posB - V(0, 0.35, 0), V(0, 1, 0), if q.esq then Color3.fromRGB(70, 180, 255) else OURO, 3.6, 0.25)
						end
						break
					end
				end
			else
				if umaVez("travou") then
					SomEstadio.tocar("bate", 1.1)
					Efeitos.onda(V(frente.X, chaoY + 0.08, frente.Z), V(0, 1, 0), COR_SECRETO, 9, 0.38)
					ctx.tremer(0.22)
				end
				if t > 3.25 and umaVez("apontou") then
					SomEstadio.tocar("perfeito", 1.12)
					for _, sx in { -0.62, 0.62 } do
						Efeitos.onda(baseCF.Position + V(sx, 0.08, -0.2), V(0, 1, 0), OURO, 4.5, 0.45)
					end
				end
				bola:PivotTo(CFrame.new(frente.X, chaoY + 0.78, frente.Z))
			end

		elseif id == "endricaco" then
			interpolarQuadros(Q_ENDRICACO, t, pose)
			if t > 3.20 then
				pose.amassa = 0.05 + sin((t - 3.20) * 5) * 0.025
			end
			local cfCorpo = aplicarPoseBoneco(modelo, baseCF, pose)
			if t >= 0.45 and umaVez("peito1") then
				SomEstadio.tocar("peso", 0.95)
				ctx.tremer(0.18)
			end
			if t >= 0.85 and umaVez("peito2") then
				SomEstadio.tocar("peso", 0.85)
				ctx.tremer(0.24)
			end
			if t >= 1.42 and umaVez("flex") then
				SomEstadio.tocar("carga", 0.95)
				Efeitos.particulas(cfCorpo.Position + V(0, 2.8, 0), COR_SECRETO, 18, 0.6, 20)
			end
			if t >= 2.65 and umaVez("pisao") then
				tocarCena("batida", 0.48, 0.72, 0.55)
				tocarCena("grave", 0.44, 0.82, 0.7)
				SomEstadio.tocar("quebra", 0.85)
				ctx.tremer(0.85)
				local pChao = V(baseCF.Position.X, chaoY + 0.08, baseCF.Position.Z - 0.3)
				Efeitos.onda(pChao, V(0, 1, 0), COR_SECRETO, 24, 0.55)
				Efeitos.onda(pChao, V(0, 1, 0), Color3.fromRGB(150, 235, 255), 15, 0.38)
				Efeitos.particulas(pChao + V(0, 0.4, 0), Color3.fromRGB(170, 240, 255), 32, 0.85, 34)
				for i = 1, 10 do
					local ang = (i / 10) * pi * 2
					local r = 3.8 + (i % 2) * 1.1
					local pl = pecaLocal(
						pastaCena,
						"PlacaImpacto",
						V(1.6, 0.42, 1.3),
						CFrame.new(pChao + V(cos(ang) * r, -0.1, sin(ang) * r)) * CFrame.Angles(0, -ang, rad(24)),
						if i % 2 == 0 then Color3.fromRGB(165, 220, 250) else Color3.fromRGB(95, 145, 195),
						Enum.Material.Slate
					)
					table.insert(placasChao, { p = pl, cf = pl.CFrame })
				end
			end
			if #placasChao > 0 and t > 3.9 then
				local afunda = clamp((t - 3.9) / 0.9, 0, 1)
				for _, q in placasChao do
					if q.p.Parent then
						q.p.CFrame = q.cf - V(0, afunda * 0.55, 0)
						q.p.Transparency = afunda
					end
				end
			end

		elseif id == "zicoria" then
			interpolarQuadros(Q_ZICORIA, t, pose)
			if t > 3.25 then
				pose.amassa = sin((t - 3.25) * 4) * 0.02
			end
			aplicarPoseBoneco(modelo, baseCF, pose)
			local marcaFalta = V(baseCF.Position.X + 0.15, chaoY + 0.78, baseCF.Position.Z - 1.35)
			if t < 0.95 then
				if t > 0.42 and umaVez("ajeita") then
					SomEstadio.tocar("rede", 1.05)
				end
				bola:PivotTo(CFrame.new(marcaFalta) * CFrame.Angles(0, sin(t * 7) * 0.6, 0))
			elseif t < 2.54 then
				if t > 1.25 and umaVez("passoFalta1") then SomEstadio.tocar("bate", 0.9) end
				if t > 1.68 and umaVez("passoFalta2") then SomEstadio.tocar("bate", 0.95) end
				bola:PivotTo(CFrame.new(marcaFalta))
			else
				if umaVez("cobranca") then
					SomEstadio.tocar("chute", 0.96)
					SomEstadio.tocar("perfeito", 1.05)
					ctx.tremer(0.55)
					Efeitos.onda(marcaFalta, V(0, 0, -1), Color3.fromRGB(255, 115, 45), 14, 0.38)
					Efeitos.particulas(marcaFalta, OURO, 26, 0.75, 36)
				end
				local u = clamp((t - 2.54) / 0.95, 0, 1)
				if u < 1 then
					-- Curva de folha-seca passando bem perto da lateral da camera!
					local p0 = marcaFalta
					local p1 = marcaFalta + V(4.6, 4.8, -7.5)
					local p2 = marcaFalta + V(2.4, 3.6, -18.5)
					local um = 1 - u
					local posB = p0 * (um * um) + p1 * (2 * um * u) + p2 * (u * u)
					bola:PivotTo(CFrame.new(posB) * CFrame.Angles(-t * 16, t * 10, 0))
				elseif bola.Parent then
					bola:PivotTo(CFrame.new(0, -300, 0))
				end
			end

		elseif id == "lamineanimal" then
			interpolarQuadros(Q_LAMINE, t, pose)
			if t > 3.68 then
				pose.cabeca += V(-abs(sin((t - 3.68) * 3.5)) * 8, sin((t - 3.68) * 2) * 8, 0)
			end
			local cfCorpo = aplicarPoseBoneco(modelo, baseCF, pose)
			local posPe = cfCorpo.Position
			if t < 1.98 then
				if t > 0.38 and umaVez("drible1") then
					SomEstadio.tocar("clique", 1.02)
					Efeitos.particulas(posPe + V(0, 0.6, 0), Color3.fromRGB(185, 110, 255), 10, 0.5, 16)
				end
				if t > 0.92 and umaVez("drible2") then
					SomEstadio.tocar("clique", 1.14)
					Efeitos.particulas(posPe + V(0, 0.6, 0), COR_SECRETO, 10, 0.5, 16)
				end
				if t > 1.44 and umaVez("drible3") then
					SomEstadio.tocar("clique", 1.24)
				end
				local lado = posPe.X - baseCF.Position.X -- relativo ao campo: o X do mundo passa de 20 mil na Galaxia
				bola:PivotTo(CFrame.new(baseCF.Position.X + lado * 1.12, chaoY + 0.78, baseCF.Position.Z - 1.25) * CFrame.Angles(0, 0, -lado * 1.8))
			else
				bola:PivotTo(CFrame.new(baseCF.Position.X - 0.52 * escala, chaoY + 0.66, baseCF.Position.Z - 1.05))
			end

			-- Mostra 1, 2, 3 dedos na mao direita erguida!
			local mostrar = t >= 2.04 and t < 3.45
			local maoD = pontoMao(cfCorpo, escala, pose, true)
			for i = 1, 3 do
				local d = dedos[i]
				local tDedo = 2.06 + (i - 1) * 0.20
				if mostrar and t >= tDedo then
					if umaVez("dedo" .. i) then
						SomEstadio.tocar("anel", 0.95 + i * 0.11)
						Efeitos.estrela(maoD + V((i - 2) * 0.42, 0.65, -0.2), OURO, 2.2, 0.14)
					end
					local k = estala(clamp((t - tDedo) / 0.16, 0, 1))
					local ang = rad((i - 2) * 20)
					d.Transparency = 0
					d.CFrame = CFrame.new(maoD + V(0, 0.18 * escala, -0.1 * escala))
						* CFrame.Angles(0, 0, -ang)
						* CFrame.new(0, 0.26 * escala * k, 0)
				else
					d.Transparency = 1
				end
			end

		else -- puskanhao ("Canhota de canhão. Bum!")
			interpolarQuadros(Q_PUSKANHAO, t, pose)
			if t > 3.90 then
				pose.amassa = sin((t - 3.90) * 4) * 0.02
			end
			local cfCorpo = aplicarPoseBoneco(modelo, baseCF, pose)
			local peE = pontoPe(cfCorpo, escala, pose, false)
			local marcaBola = V(baseCF.Position.X - 0.35, chaoY + 0.78, baseCF.Position.Z - 1.25)

			if t < 1.62 then
				if umaVez("carregaCanhao") then
					SomEstadio.tocar("carga", 0.86)
				end
				if t > 0.85 and umaVez("pulsoCanhao") then
					Efeitos.onda(peE, V(0, 1, 0), OURO, 6, 0.35)
				end
				local vibra = sin(t * 42) * 0.05 * clamp(t / 1.5, 0, 1)
				bola:PivotTo(CFrame.new(marcaBola + V(vibra, 0, 0)))
			else
				if umaVez("tiroCanhao") then
					SomEstadio.tocar("chute", 0.84)
					tocarCena("explosao", 0.46, 0.82, 0.65)
					tocarCena("batida", 0.50, 0.68, 0.55)
					ctx.tremer(0.95)
					Efeitos.estrela(marcaBola, OURO, 11, 0.14)
					Efeitos.onda(marcaBola, V(0, 0, -1), Color3.fromRGB(255, 90, 50), 22, 0.42)
					Efeitos.onda(marcaBola - V(0, 0, 4), V(0, 0, -1), OURO, 16, 0.36)
					Efeitos.particulas(marcaBola, OURO, 36, 0.9, 52)
				end
				local u = clamp((t - 1.62) / 0.38, 0, 1)
				if u < 1 then
					local posB = marcaBola:Lerp(marcaBola + V(-2.6, 3.2, -24), u)
					bola:PivotTo(CFrame.new(posB) * CFrame.Angles(-t * 24, 0, 0))
				else
					bola:PivotTo(CFrame.new(0, -300, 0))
				end
			end

			-- Fumaca saindo da chuteira esquerda quando ele sopra (2,65 a 3,50 s)
			if botaAncora and fumacaBota then
				botaAncora.CFrame = CFrame.new(peE)
				if t >= 2.68 and t < 3.48 then
					if umaVez("sopra") then
						tocarCena("sopro", 0.28, 1.28, 0.55)
					end
					fumacaBota.Rate = 22
					fumacaBota.Enabled = true
				else
					fumacaBota.Enabled = false
				end
			end
		end
	end
end

-- =====================================================================
-- EXECUCAO PRINCIPAL DA CENA (13 SEGUNDOS)
-- =====================================================================
function EntradaSecreto.exibir(ctx)
	local T = EntradaSecreto.Tempos
	local C = EntradaSecreto.Cena
	local r, craque, raridade = ctx.r, ctx.craque, ctx.raridade
	local area = ctx.campo or 1
	local ui, placar, cena = ctx.ui, ctx.placar, ctx.cena
	local calmo = ui.calmo == true

	-- REGRA SAGRADA: primeira vez de cada secreto (`r.novo == true`) NUNCA pode pular!
	local podePular = not r.novo
	local function pulou()
		return podePular and ctx.pular() == true
	end

	local pastaCena = novo("Folder", { Name = "CenaEntradaSecreto" }, ctx.efeitos)
	local telaInt = criarTelaInterrogacoes()
	local luzSalva = nil
	local avatar = nil
	local devolverPets = nil
	local sombraGenerica, fundoRaios, rodaRaios = nil, nil, nil
	local corredor, portaoReserva = nil, nil
	local modeloCraque = nil
	local inicioCena = os.clock()

	local function limparTudo()
		pararTodosSons()
		if avatar then
			avatar.limpar()
			avatar = nil
		end
		if luzSalva then
			luzSalva.restaurar()
			luzSalva = nil
		end
		if devolverPets then
			devolverPets()
			devolverPets = nil
		end
		telaInt.destruir()
		if sombraGenerica and sombraGenerica.Parent then
			sombraGenerica:Destroy()
		end
		if fundoRaios and fundoRaios.Parent then
			fundoRaios:Destroy()
		end
		if pastaCena and pastaCena.Parent then
			pastaCena:Destroy()
		end
		ctx.pararDePular()
		placar:esconder()
		cena:limpar()
	end

	local ok, erro = xpcall(function()
		-- =================================================================
		-- BLOCO 1 (0,0 a 3,0 s): ROLETA (0..2) + SILHUETA PRETA GENERICA (2..3)
		-- =================================================================
		if not pulou() then
			fundoRaios, rodaRaios = AberturaOvo.raios(ctx.centro + V(0, -1.5, -5), BRANCO, 34, pastaCena)
			local function pintarRaios(cor)
				for i, raio in rodaRaios:GetChildren() do
					raio.BackgroundColor3 = if i % 2 == 1 then cor else cor:Lerp(BRANCO, 0.6)
				end
			end
			placar:escuro(true)

			cena:girar({
				base = CFrame.new(ctx.centro + V(0, -5.2, 0)) * CFrame.Angles(0, pi, 0),
				duracao = T.roleta,
				ordem = 6,
				pular = function()
					return pulou() or (os.clock() - inicioCena >= T.roleta)
				end,
				aoTrocar = function(cor, k)
					pintarRaios(cor)
					ctx.tremer(0.08 + 0.16 * k)
					ctx.tocar("clique", 0.85 + 0.3 * k)
				end,
				quadro = function(k, dt, soco)
					ctx.decairTremor(dt, 2.2)
					rodaRaios.Rotation += dt * (155 - 110 * k)
					ctx.posicionar(ctx.camPos + V(0, 0, 0.6), ctx.centro - V(0, 0.4, 0), 55 - 3 * soco)
				end,
			})

			-- Se a roleta nao tinha silhuetas prontas, aguarda ate 2,0 s no relogio
			while not pulou() and (os.clock() - inicioCena) < T.roleta do
				local dt = RunService.RenderStepped:Wait()
				ctx.decairTremor(dt, 2.2)
				rodaRaios.Rotation += dt * 110
				ctx.posicionar(ctx.camPos + V(0, 0, 0.6), ctx.centro - V(0, 0.4, 0), 55)
			end

			-- 2,0 a 3,0 s: para na silhueta preta GENERICA e carimba SECRETO
			if not pulou() and (os.clock() - inicioCena) < T.silhueta then
				sombraGenerica = Boneco.criar(RECEITA_GENERICA, 0.3)
				PlacarSorte.silhueta(sombraGenerica)
				sombraGenerica.Parent = pastaCena

				cena:parar()
				pintarRaios(COR_SECRETO)
				ctx.tocar("abre", 0.92)
				tocarCena("batida", 0.46, 0.72, 0.45)
				tocarCena("grave", 0.38, 0.9, 0.55)
				ctx.clarao(COR_SECRETO:Lerp(BRANCO, 0.35), if calmo then 0.05 else 0.32)
				Efeitos.onda(ctx.centro - V(0, 0, 3), V(0, 0, 1), COR_SECRETO, 34)
				ctx.tremer(0.65)

				local pulso = 0.2
				while not pulou() and (os.clock() - inicioCena) < T.silhueta do
					local dt = RunService.RenderStepped:Wait()
					local tSil = (os.clock() - inicioCena) - T.roleta
					ctx.decairTremor(dt, 2.2)
					pulso *= math.exp(-9 * dt)
					rodaRaios.Rotation += dt * 62
					local k = clamp(tSil / 0.22, 0, 1)
					sombraGenerica:ScaleTo((0.3 + 0.95 * TweenService:GetValue(k, Enum.EasingStyle.Back, Enum.EasingDirection.Out)) * (1 + (if calmo then 0 else pulso)))
					AnimaCraque.parado(sombraGenerica, CFrame.new(ctx.centro + V(0, -5.2, 0)) * CFrame.Angles(0, pi + sin(tSil * 2.0) * 0.18, 0), tSil, dt, 15)
					ctx.posicionar(ctx.camPos + V(0, 0, 0.6 - 1.5 * clamp(tSil, 0, 1)), ctx.centro - V(0, 0.4, 0), 55 - (if calmo then 0 else 4 * clamp(tSil, 0, 1) + 16 * pulso))
				end
			end

			if sombraGenerica then
				sombraGenerica:Destroy()
				sombraGenerica = nil
			end
			if fundoRaios then
				fundoRaios:Destroy()
				fundoRaios = nil
			end
			-- Tira o carimbo SECRETO e o filtro da silhueta antes de cortar para o jogador
			if cena.tela then
				cena.tela.raridade.Visible = false
				cena.tela.gui.Enabled = false
			end
			placar:escuro(false)
			placar:esconder()
		end

		-- =================================================================
		-- BLOCO 2A (3,0 a 4,6 s): AVATAR DO JOGADOR CONFUSO + INTERROGACOES
		-- =================================================================
		local xCampo = ctx.localChute.X
		local tFimInterrogacao = T.interrogacao
		if not pulou() and (os.clock() - inicioCena) < T.estadio then
			devolverPets = esconderPetsLocais(ctx.efeitos, nil)
			avatar = criarCloneJogador(pastaCena, ctx.localChute, C.chaoCirculoY)
			local temAvatar = avatar ~= nil
			local tInicioGigante = if temAvatar then T.personagem else T.silhueta
			tFimInterrogacao = if temAvatar then T.interrogacao else T.interrogacaoSemChar

			local pops = { false, false, false, false }
			local desviosPeq = { V(-92, -46, -16), V(96, -40, 18), V(-56, -110, -9), V(62, -106, 13) }
			local temposPop = { 3.10, 3.26, 3.42, 3.58 }
			local tocouHa, tocouSubida, tocouImpactoInt = false, false, false

			while not pulou() and (os.clock() - inicioCena) < tFimInterrogacao do
				local dt = RunService.RenderStepped:Wait()
				local agora = os.clock() - inicioCena
				ctx.decairTremor(dt, 3.0)

				local camAtual = workspace.CurrentCamera
				local vp = camAtual.ViewportSize
				local sUI = clamp(math.min(vp.X / 1280, vp.Y / 720), 0.55, 1.5)
				local centroCabTela = Vector2.new(vp.X * 0.5, vp.Y * 0.44)

				if temAvatar and avatar then
					local u = clamp((agora - T.silhueta) / (T.personagem - T.silhueta), 0, 1)
					avatar.posar(u)
					if not tocouHa and agora >= 3.03 then
						tocouHa = true
						tocarCena("ha", 0.34, 1.15, 0.30, 1.52)
					end
					-- Enquadramento da cintura para cima a partir da cabeca real (R6, R15 e qualquer escala)
					local posCab = avatar.cabeca.Position
					local altTorso = avatar.alturaTorso
					local tamCab = avatar.tamCabeca
					local alvo = V(posCab.X, posCab.Y - altTorso * 0.28, posCab.Z)
					local alturaQuadro = altTorso * 1.42 + tamCab * 1.75
					local fov = 40
					local aspecto = vp.X / math.max(vp.Y, 1)
					local folgaLado = math.max(1, 0.88 / aspecto)
					local dist = ((alturaQuadro * 0.5) / math.tan(rad(fov * 0.5))) * folgaLado
					local camDe = alvo + V(0, altTorso * 0.06, -dist + u * 0.35)
					ctx.posicionar(camDe, alvo, fov)

					local proj = camAtual:WorldToViewportPoint(posCab + V(0, tamCab * 0.35, 0))
					centroCabTela = Vector2.new(proj.X, proj.Y)
				end

				-- 3,0 a 4,0 s: 4 interrogacoes pequenas pulam em volta da cabeca
				if temAvatar and agora < tInicioGigante then
					for i = 1, 4 do
						if agora >= temposPop[i] then
							if not pops[i] then
								pops[i] = true
								telaInt.pequenas[i].rotulo.Visible = true
								tocarCena("pop", 0.22 + i * 0.02, 0.96 + i * 0.11, 0.18)
							end
							local idade = agora - temposPop[i]
							local kPop = estala(clamp(idade / 0.18, 0, 1))
							local pulo = sin(idade * 11 + i) * 7 * sUI
							local d = desviosPeq[i]
							telaInt.pequenas[i].rotulo.Position = UDim2.fromOffset(centroCabTela.X + d.X * sUI, centroCabTela.Y + d.Y * sUI + pulo)
							telaInt.pequenas[i].rotulo.Rotation = d.Z + sin(idade * 8 + i) * 6
							telaInt.pequenas[i].escala.Scale = sUI * math.max(kPop, 0.05)
						end
					end
				else
					-- 4,0 a 4,6 s (ou 3,0 a 3,9 s sem personagem): viram uma so, que cresce ate tomar a tela inteira!
					if not tocouSubida then
						tocouSubida = true
						tocarCena("subida", 0.34, 0.45, tFimInterrogacao - tInicioGigante + 0.05, 1.45)
					end
					local w = clamp((agora - tInicioGigante) / math.max(tFimInterrogacao - tInicioGigante, 0.1), 0, 1)
					local junta = clamp(w / 0.26, 0, 1)
					local meio = Vector2.new(vp.X * 0.5, vp.Y * 0.5)

					if temAvatar and junta < 1 then
						local kj = entra(junta)
						for i = 1, 4 do
							local d = desviosPeq[i]
							local origemP = Vector2.new(centroCabTela.X + d.X * sUI, centroCabTela.Y + d.Y * sUI)
							local pAtual = origemP:Lerp(meio, kj)
							telaInt.pequenas[i].rotulo.Visible = true
							telaInt.pequenas[i].rotulo.Position = UDim2.fromOffset(pAtual.X, pAtual.Y)
							telaInt.pequenas[i].escala.Scale = sUI * (1 - 0.35 * kj)
						end
					else
						for i = 1, 4 do
							telaInt.pequenas[i].rotulo.Visible = false
						end
					end

					if w >= (if temAvatar then 0.20 else 0) then
						local kg = clamp((w - (if temAvatar then 0.20 else 0)) / (if temAvatar then 0.80 else 1), 0, 1)
						telaInt.gigante.Visible = true
						local entrada = estala(clamp(kg / 0.22, 0, 1))
						local explosao = entra(clamp((kg - 0.18) / 0.82, 0, 1))
						local maiorLado = math.max(vp.X, vp.Y)
						local escalaAlvo = math.max(26, maiorLado / 42)
						telaInt.escalaGigante.Scale = sUI * (0.65 * entrada + escalaAlvo * (explosao ^ 1.85))
						telaInt.gigante.Rotation = (1 - suave(kg)) * -10
						-- A cortina escura nasce dentro do corpo da interrogacao para fechar 100% da tela na virada
						if kg > 0.38 then
							local kc = entra((kg - 0.38) / 0.62)
							local diam = maiorLado * 2.5 * kc
							telaInt.cortina.Visible = true
							telaInt.cortina.Size = UDim2.fromOffset(diam, diam)
							telaInt.cortina.BackgroundTransparency = 0
						end
						if not tocouImpactoInt and kg >= 0.88 then
							tocouImpactoInt = true
							pararSom("subida", 0.08)
							tocarCena("batida", 0.45, 0.76, 0.42)
							tocarCena("grave", 0.42, 0.82, 0.5)
							ctx.tremer(0.42)
						end
					end
				end
			end

			if avatar then
				avatar.limpar()
				avatar = nil
			end
			for i = 1, 4 do
				telaInt.pequenas[i].rotulo.Visible = false
			end
		end

		-- =================================================================
		-- BLOCO 2B (4,6 a 8,0 s): ENTRADA DO ESTADIO, BREU E 4 LAMPADAS
		-- =================================================================
		modeloCraque = Modelos.craque(craque.id, C.escalaCraque)
		local aplicarNivelLuz = prepararRevelacaoCraque(modeloCraque, craque)
		aplicarNivelLuz(0) -- comeca 100% invisivel/escuro no breu
		modeloCraque.Parent = pastaCena

		if not pulou() and (os.clock() - inicioCena) < T.revelacao then
			if not devolverPets then
				devolverPets = esconderPetsLocais(ctx.efeitos, modeloCraque)
			end
			if not portaoCarregado(area, xCampo) then
				portaoReserva = montarPortaoReserva(pastaCena, area, xCampo, C.portaoZ)
			end
			corredor = montarCorredor(pastaCena, xCampo, C.chaoCampoY, C.portaoZ)
			corredor.fecharCasulo(false)
			luzSalva = guardarLuz()

			-- A cortina da interrogacao gigante abre rapido revelando a entrada do estadio
			telaInt.gigante.Visible = false
			telaInt.cortina.Visible = true
			telaInt.cantoCortina.CornerRadius = UDim.new(0, 0)
			telaInt.cortina.Size = UDim2.fromScale(1.2, 1.2)

			tocarCena("torcida", 0.16, 0.96, 0.9)
			local disjuntor1, disjuntor2, entrouBreu = false, false, false
			local lampadaAcesa = { false, false, false, false }
			local proximoPasso = T.estadio + 0.06
			local passoPar = false

			while not pulou() and (os.clock() - inicioCena) < T.revelacao do
				local dt = RunService.RenderStepped:Wait()
				local agora = os.clock() - inicioCena
				ctx.decairTremor(dt, 2.8)

				-- Abre a passagem da interrogacao nos primeiros 0,16 s
				local kAbre = clamp((agora - tFimInterrogacao) / 0.16, 0, 1)
				telaInt.cortina.BackgroundTransparency = kAbre
				if kAbre >= 1 then
					telaInt.cortina.Visible = false
				end

				if agora < T.estadio then
					-- 4,6 a 5,5 s: Entrada do estadio vista de baixo, camera avancando para o portao; luzes se apagam!
					local u = clamp((agora - tFimInterrogacao) / math.max(T.estadio - tFimInterrogacao, 0.2), 0, 1)
					local ku = suave(u)
					local fatorLuz = 1
					if agora >= T.estadio - 0.36 then
						if not disjuntor1 then
							disjuntor1 = true
							pararSom("torcida", 0.18)
							tocarCena("disjuntor", 0.34, 0.92, 0.32)
							tocarCena("chave", 0.26, 0.82, 0.22)
							ctx.tremer(0.18)
						end
						fatorLuz = 0.32
					end
					if agora >= T.estadio - 0.12 then
						if not disjuntor2 then
							disjuntor2 = true
							tocarCena("disjuntor", 0.44, 0.76, 0.38)
							tocarCena("grave", 0.32, 0.72, 0.42)
							ctx.tremer(0.26)
						end
						fatorLuz = 0.04
					end
					luzSalva.escurecer(fatorLuz, false)
					local camDe = V(xCampo, C.chaoCampoY + 1.9 + 0.35 * ku, C.portaoZ - 23 + 7.5 * ku)
					local camAlvo = V(xCampo, C.chaoCampoY + 11.5 - 2.2 * ku, C.portaoZ + 1)
					ctx.posicionar(camDe, camAlvo, 62 - 6 * ku)
				else
					-- 5,5 a 8,0 s: Breu (5,5..6,1), 4 lampadas (6,1..7,6) e pausa no silencio (7,6..8,0)
					if not entrouBreu then
						entrouBreu = true
						corredor.fecharCasulo(true)
					end
					local emBreu = agora < T.breu
					luzSalva.escurecer(0, emBreu)

					-- Caminhada continua de 5,5 a 7,6 s (ja andando no breu!); para aos 7,6 s para a pausa
					local kAndar = clamp((agora - T.estadio) / (T.pausa - T.estadio), 0, 1)
					local zCraque = C.caminhadaDeZ + (C.caminhadaAteZ - C.caminhadaDeZ) * kAndar
					local cfCraque = CFrame.new(xCampo, C.chaoCampoY, zCraque)
					if agora < T.pausa then
						AnimaCraque.andar(modeloCraque, cfCraque, agora - T.estadio, dt, 10)
						if agora >= proximoPasso then
							passoPar = not passoPar
							proximoPasso = agora + 0.32
							local ganhoPasso = 0.17 + 0.16 * kAndar
							tocarCena("passo", ganhoPasso, if passoPar then 0.85 else 0.93, 0.24)
						end
					else
						AnimaCraque.parado(modeloCraque, cfCraque, agora - T.pausa, dt, 10)
					end

					-- Conta quantas das 4 lampadas ja acenderam (cada estalo mais forte que o anterior!)
					local nivel = 0
					for i = 1, 4 do
						if agora >= T.lampadas[i] then
							nivel = i
							if not lampadaAcesa[i] then
								lampadaAcesa[i] = true
								corredor.acenderLampada(i)
								tocarCena("chave", 0.18 + i * 0.08, 0.86 + i * 0.09, 0.22)
								tocarCena("disjuntor", 0.16 + i * 0.09, 0.88 + i * 0.08, 0.32)
								if i == 4 then
									tocarCena("grave", 0.26, 0.95, 0.35)
								end
								ctx.tremer(0.06 + i * 0.04)
							end
						end
					end
					aplicarNivelLuz(nivel)
					corredor.seguir(zCraque, nivel)

					-- Camera acompanha a revelacao de baixo para cima: chuteiras -> pernas -> corpo/numero -> quase o rosto
					local altCam, altOlhar, recuoCam, fovCam
					if nivel <= 1 then
						altCam, altOlhar, recuoCam, fovCam = 1.15, 0.85, 6.8, 41
					elseif nivel == 2 then
						local kl = suave(clamp((agora - T.lampadas[2]) / 0.22, 0, 1))
						altCam, altOlhar, recuoCam, fovCam = 1.15 + 0.75 * kl, 0.85 + 0.85 * kl, 6.8 + 0.7 * kl, 41 + 2 * kl
					elseif nivel == 3 then
						local kl = suave(clamp((agora - T.lampadas[3]) / 0.22, 0, 1))
						altCam, altOlhar, recuoCam, fovCam = 1.90 + 0.85 * kl, 1.70 + 1.10 * kl, 7.5 + 0.5 * kl, 43 + 1 * kl
					else
						local kl = suave(clamp((agora - T.lampadas[4]) / 0.24, 0, 1))
						local pausaZoom = if agora >= T.pausa then suave((agora - T.pausa) / 0.38) * 2.5 else 0
						altCam, altOlhar, recuoCam, fovCam = 2.75 + 0.60 * kl, 2.80 + 0.65 * kl, 8.0 - 0.5 * kl, 44 - 2 * kl - pausaZoom
					end
					ctx.posicionar(V(xCampo, C.chaoCampoY + altCam, zCraque - recuoCam), V(xCampo, C.chaoCampoY + altOlhar, zCraque), fovCam)
				end
			end
		end

		-- =================================================================
		-- BLOCO 3 (8,0 a 13,0 s): REFLETORES ACENDEM + CARTAO + ANIMACAO DE 5 S
		-- =================================================================
		telaInt.cortina.Visible = false
		telaInt.gigante.Visible = false
		if luzSalva then
			luzSalva.restaurar()
			luzSalva = nil
		end
		if corredor and corredor.modelo.Parent then
			corredor.modelo:Destroy()
			corredor = nil
		end
		aplicarNivelLuz(5)
		if not portaoReserva and not portaoCarregado(area, xCampo) then
			portaoReserva = montarPortaoReserva(pastaCena, area, xCampo, C.portaoZ)
		end

		local baseCraque = CFrame.new(xCampo, C.chaoCampoY, C.caminhadaAteZ)
		local posRevelacao = baseCraque.Position + V(0, 2.6, 0)
		local raiosFundo, raiosRoda = AberturaOvo.raios(baseCraque.Position + V(0, 3.0, 3.8), COR_SECRETO, 34, pastaCena)

		-- Explosao de refletores, som de gol e torcida!
		tocarCena("explosao", 0.44, 0.92, 0.65)
		tocarCena("batida", 0.46, 0.78, 0.50)
		tocarCena("torcida", 0.34, 1.0, 4.0)
		tocarCena("gol", 0.24, 1.05, 0.55)
		ctx.tocar("perfeito", 1.0)
		ctx.clarao(BRANCO:Lerp(COR_SECRETO, 0.25), if calmo then 0.10 else 0.72)

		Efeitos.estrela(baseCraque.Position + V(0, 3.2, 4.5), COR_SECRETO, 15, 0.16)
		Efeitos.particulas(posRevelacao, COR_SECRETO, 65, 1.0, 56)
		Efeitos.onda(posRevelacao, V(0, 0, -1), COR_SECRETO, 44)
		Efeitos.onda(baseCraque.Position + V(0, 0.12, 0), V(0, 1, 0), COR_SECRETO, 34)
		ui.confete({ COR_SECRETO, COR_SECRETO:Lerp(BRANCO, 0.55), OURO, BRANCO }, 78)
		ctx.tremer(0.85)

		ui.titulo.Visible, ui.sub.Visible = false, false -- mostrarTitulo("") piscava o titulo antigo do chute
		local inicioBloco3 = os.clock()
		local jaPulava = pulou()
		cena:cartao(r, jaPulava)

		local animarCraque = prepararAnimacaoSecreto(craque.id, modeloCraque, craque, area, baseCraque, pastaCena, ctx)
		local pagou = false
		local duracaoAnim = T.total - T.revelacao -- 5,0 segundos

		while true do
			local dt = RunService.RenderStepped:Wait()
			local tAnim = os.clock() - inicioBloco3
			local limite = if jaPulava then T.curto elseif pulou() then math.max(T.curto, 1.0) else duracaoAnim
			if tAnim >= limite then
				break
			end
			ctx.decairTremor(dt, 2.2)
			raiosRoda.Rotation += dt * 38

			-- Se pulou direto pro fim, mostra a pose final do craque (a partir de 3,2 s da animacao dele)
			local tempoPose = if jaPulava then 3.25 + tAnim * 0.5 else tAnim
			animarCraque(math.min(tempoPose, duracaoAnim))

			local vp = workspace.CurrentCamera.ViewportSize
			local aspecto = vp.X / math.max(vp.Y, 1)
			local longe = math.max(1, 1.22 / aspecto)
			local abre = 1 - (1 - clamp(tAnim / 0.45, 0, 1)) ^ 3
			-- Olha um pouco acima do craque para o corpo inteiro ficar na metade de baixo e o cartao livre em cima
			local camOrigem = baseCraque.Position + V(0, 4.75, -(14.5 + abre * 1.4 + math.max(tAnim - 0.5, 0) * 0.22) * longe)
			local camOlhar = baseCraque.Position + V(0, 6.1, 0)
			ctx.posicionar(camOrigem, camOlhar, 46 + 11 * abre)

			local horaMoedas = if jaPulava then 0.35 else (T.moedas - T.revelacao)
			if not pagou and (tAnim >= horaMoedas or pulou()) then
				pagou = true
				placar:esconder()
				ui.cinema(false)
				ui.voarMoedas(17)
			end
		end

		if not pagou then
			placar:esconder()
			ui.cinema(false)
			ui.voarMoedas(17)
		end
	end, debug.traceback)

	limparTudo()
	if not ok then
		warn("[EntradaSecreto] " .. tostring(erro))
	end
end

return EntradaSecreto
