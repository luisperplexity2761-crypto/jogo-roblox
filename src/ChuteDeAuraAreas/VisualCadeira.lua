-- Desenha a parte que se mexe na cadeira extensora: placas, cabo, braco e rolos, pose de quem treina, luzes e visor.
-- Roda em cada cliente para todas as cadeiras por perto; nao decide nada do jogo.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local C = require(script.Parent.ConfigCadeiras)
local Areas = require(script.Parent.ConfigAreas)

local Visual = {}
Visual.__index = Visual
local LONGE = 160
local PERTO = 70 -- ate onde o enfeite gira
local FOLGA = 0.06 -- o cabo estica primeiro; so depois as placas sobem
local ELOS = 8
local ROLO = 0.3 -- raio da espuma que empurra a canela
local JOELHO, PONTA = Vector3.new(0, 0.5, -1.25), Vector3.new(0, -0.95, -1.95) -- braco em repouso, com a cadeira vazia
local Q = C.Maquina
local BRANCO, PRETO, ACO, VERDE = Color3.new(1, 1, 1), Color3.fromRGB(26, 27, 38), Color3.fromRGB(150, 158, 178), Color3.fromRGB(70, 255, 130)
local LETRA = Font.fromEnum(Enum.Font.LuckiestGuy)

local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end

local function peca(pai, tamanho, cor, material, forma)
	return novo("Part", {
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = tamanho, Color = cor, Material = material or Enum.Material.SmoothPlastic,
		Shape = forma or Enum.PartType.Block, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth,
	}, pai)
end

-- estica uma peca comprida (em Z) de a ate b
local function ligarPontos(p, a, b)
	local d = b - a
	if d.Magnitude > 0.02 then
		p.Size = Vector3.new(p.Size.X, p.Size.Y, d.Magnitude)
		p.CFrame = CFrame.lookAt((a + b) / 2, b, if math.abs(d.Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis)
	end
end

function Visual.nova(modelo, pai, aoBater)
	local self = setmetatable({}, Visual)
	self.modelo, self.assento = modelo, modelo:WaitForChild("Assento")
	self.enfeite, self.tela, self.leds = modelo:WaitForChild("Enfeite"), modelo:WaitForChild("Tela"), {}
	for _, p in modelo:WaitForChild("Leds"):GetChildren() do
		local n = tonumber(p.Name:sub(4))
		self.leds[n] = self.leds[n] or {}
		table.insert(self.leds[n], p)
	end
	self.pasta = novo("Folder", { Name = "Visual" .. modelo.Name }, pai)
	self.aoBater = aoBater
	self.inicio, self.noAr, self.brilho, self.reps = -10, false, -10, 0
	self:montar()
	self:porVisor()
	self:porPlaca()
	-- gotas de suor: saem da cabeca enquanto a perna sobe
	self.testa = novo("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(1.2, 0.3, 1), Position = self.assento.Position }, self.pasta)
	self.suor = novo("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(150, 220, 255)), LightInfluence = 0, Rate = 5 + self.dados.discos * 3, Enabled = false,
		Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(3, 5), SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -16, 0), Size = NumberSequence.new(0.28, 0.1),
	}, self.testa)
	-- bufada de ar quando solta o peso
	self.sopro = novo("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(BRANCO), LightInfluence = 0, Enabled = false, EmissionDirection = Enum.NormalId.Front,
		Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(4, 6), Drag = 5, SpreadAngle = Vector2.new(14, 14), Size = NumberSequence.new(0.3, 1.1), Transparency = NumberSequence.new(0.45, 1),
	}, self.testa)
	self:trocarDono(nil)
	return self
end

-- placas que sobem, cabo, braco da perna e rolos
function Visual:montar()
	local c = C.Cargas[self.modelo:GetAttribute("Carga") or 1]
	local e = c.estilo
	self.dados = c
	self.numero = self.modelo:GetAttribute("Carga") or 1
	local pai, CIL = self.pasta, Enum.PartType.Cylinder
	self.placas = {}
	for i = 1, c.placas do
		local forte = i % 2 == 1
		self.placas[i] = peca(pai, Q.placa, if forte then c.peso else c.peso:Lerp(PRETO, 0.35), if e.brilha and forte then Enum.Material.Neon else nil)
	end
	self.pino = peca(pai, Vector3.new(0.42, 0.13, 0.13), Color3.fromRGB(255, 214, 60), nil, CIL)
	self.cabecaPino = peca(pai, Vector3.one * 0.26, Color3.fromRGB(255, 214, 60), nil, Enum.PartType.Ball)
	self.trava = peca(pai, Vector3.new(0.34, 0.26, 0.34), ACO, Enum.Material.Metal)
	self.poeira = novo("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(235, 238, 250)), LightInfluence = 0.4, Enabled = false,
		Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(3, 6), Drag = 6, SpreadAngle = Vector2.new(180, 20), Size = NumberSequence.new(0.35, 1.2), Transparency = NumberSequence.new(0.5, 1),
	}, self.placas[1])
	self.faisca = novo("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(BRANCO, c.peso), LightInfluence = 0, LightEmission = 0.7, Enabled = false,
		Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(5, 11), Drag = 4, SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.4, 0),
	}, self.placas[1])
	-- da trava ate a cabeca da torre: cabo liso ou elos
	self.elos = {}
	if e.corrente then
		for i = 1, ELOS do
			self.elos[i] = peca(pai, Vector3.new(0.24, 0.34, 0.09), if e.brilha then e.neon else ACO, if e.brilha then Enum.Material.Neon else Enum.Material.Metal)
		end
	else
		self.cabo = peca(pai, Vector3.new(0.1, 0.1, 1), PRETO)
	end
	self.caboBaixo = peca(pai, Vector3.new(0.1, 0.1, 1), if e.brilha then e.neon else PRETO, if e.brilha then Enum.Material.Neon else nil)
	self.lados = {}
	for i, l in { -1, 1 } do
		local raio = if l < 0 then 0.5 else 0.36
		self.lados[i] = {
			x = l * Q.apoio.X, raio = raio,
			ponte = peca(pai, Vector3.new(0.2, 0.34, 1), e.quadro),
			disco = peca(pai, Vector3.new(0.2, raio * 2, raio * 2), e.detalhe, nil, CIL),
			miolo = peca(pai, Vector3.new(0.3, 0.3, 0.3), e.neon, Enum.Material.Neon, CIL),
			braco = peca(pai, Vector3.new(0.17, 0.3, 1), e.quadro),
			rolo = peca(pai, Vector3.new(0.86, ROLO * 2, ROLO * 2), PRETO, nil, CIL),
			anel = peca(pai, Vector3.new(0.14, ROLO * 2 + 0.07, ROLO * 2 + 0.07), c.peso, nil, CIL),
		}
	end
	self.eixo = peca(pai, Vector3.new(Q.apoio.X * 2 + 0.3, 0.2, 0.2), ACO, Enum.Material.Metal, CIL)
end

-- visor na cabeca da torre: o peso com a cadeira vazia, a contagem com alguem treinando
function Visual:porVisor()
	local g = novo("SurfaceGui", { Name = "Visor", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 100, LightInfluence = 0, Brightness = 1.4, MaxDistance = 90 }, self.tela)
	local function linha(y, h, cor)
		return novo("TextLabel", { Position = UDim2.fromScale(0.04, y), Size = UDim2.fromScale(0.92, h), BackgroundTransparency = 1, TextScaled = true, TextColor3 = cor, FontFace = LETRA, Text = "" }, g)
	end
	self.visor = g
	self.visorGrande = linha(0.05, 0.62, BRANCO)
	self.visorPequeno = linha(0.68, 0.27, self.dados.peso:Lerp(BRANCO, 0.35))
end

function Visual:atualizarVisor()
	local c = self.dados
	self.visorGrande.Text = if self.jogador then tostring(self.reps) else C.numero(c.kg) .. " KG"
	self.visorPequeno.Text = if self.jogador then `REPETIÇÕES  •  {C.numero(c.kg)} KG` else "NÍVEL " .. string.rep("★", c.nivel) .. string.rep("☆", 4 - c.nivel)
end

-- acende a torre de baixo para cima; fica verde na hora do PERFEITO
function Visual:acender(k, t)
	local certo = self.jogador ~= nil and t >= C.PerfeitoDe and t <= C.PerfeitoAte
	local festa = os.clock() - self.brilho < 0.35
	local n = if festa then Q.luzes elseif self.jogador then math.floor(k * Q.luzes + 0.5) else 0
	local estado = n + (if festa then 200 elseif certo then 100 else 0)
	if estado == self.luzAntes then
		return
	end
	self.luzAntes = estado
	local cor = if festa then BRANCO elseif certo then VERDE else self.dados.peso
	for i, lista in self.leds do
		for _, p in lista do
			p.Color = if i <= n then cor else self.dados.estilo.escuro
			p.Material = if i <= n then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end

-- acerto no verde: faiscas nas placas, mais fortes a cada acerto seguido
function Visual:festejar(seguidos)
	self.brilho = os.clock()
	self.faisca:Emit(math.min(8 + seguidos * 3, 30))
end

-- placa em cima do encosto: quanto a cadeira multiplica e se este jogador ja aguenta o peso
function Visual:porPlaca()
	local p = novo("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2, CFrame = self.assento.CFrame * CFrame.new(0, 6, 1.9) }, self.pasta)
	self.placa = novo("BillboardGui", { Size = UDim2.fromScale(5, 2.9), LightInfluence = 0, MaxDistance = 75 }, p)
	local function linha(y, h, cor)
		local t = novo("TextLabel", { Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, h), BackgroundTransparency = 1, TextScaled = true, TextColor3 = cor, FontFace = LETRA }, self.placa)
		novo("UIStroke", { Color = Color3.fromRGB(12, 12, 30), Thickness = 2.5 }, t)
		return t
	end
	self.vezes = linha(0.27, 0.44, self.dados.peso:Lerp(Color3.new(1, 1, 1), 0.2))
	self.vezes.Text = "x" .. C.numero(self.dados.vezes)
	self.exige = linha(0.72, 0.28, Color3.new(1, 1, 1))
	self.quantos = linha(0, 0.26, Color3.new(1, 1, 1))
	self.quantos.Text = ""
	self:rotular()
end

function Visual:rotular()
	local eu = Players.LocalPlayer
	self.placa.Enabled = not eu:GetAttribute("NaCadeira") -- de perto as placas tapam a vista de quem treina
	local poder = eu:GetAttribute("Poder") or 1
	local livre = C.liberada(self.dados, poder, eu:GetAttribute("AreaMax") or 1)
	if self.livre == livre then
		return
	end
	self.livre = livre
	self.exige.Text = if livre then "LIBERADA" elseif poder >= self.dados.poder then "🔒 ABRA O CAMPO" else `🔒 {Areas.curto(self.dados.poder)} DE PODER`
	self.exige.TextColor3 = if livre then Color3.fromRGB(110, 255, 150) else Color3.fromRGB(255, 200, 90)
end

-- Varias pessoas podem estar aqui. Cada tela mostra uma so: a propria pessoa ou quem chegou primeiro.
function Visual:contar()
	local n, eu = 0, Players.LocalPlayer
	local fica, primeiro = false, nil
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Cadeira") == self.numero then
			n += 1
			fica = fica or p == self.jogador
			if p == eu or not primeiro then
				primeiro = p
			end
		end
	end
	local novoDono = if primeiro == eu or not fica then primeiro else self.jogador
	if novoDono ~= self.jogador then
		self:trocarDono(novoDono)
	end
	self.quantos.Text = if n > 0 then `👥 {n} TREINANDO` else ""
end

function Visual:trocarDono(jogador)
	self.jogador = jogador
	self.minha = jogador == Players.LocalPlayer
	self.juntas, self.char = nil, nil
	self.inicio = -10
	self.quieta = false
	self.reps, self.joelho, self.ponta = 0, nil, nil
	self:atualizarVisor()
end

function Visual:tempo()
	return os.clock() - self.inicio
end

local PARTES = { "Root", "Waist", "Neck", "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle", "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow" }
function Visual:acharJuntas()
	local char = self.jogador and self.jogador.Character
	if not char then
		return nil
	end
	if self.char ~= char or not self.juntas then
		self.char, self.juntas = char, {}
		self.r6 = char:FindFirstChild("Torso") ~= nil
		for _, d in char:GetDescendants() do
			if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
				if table.find(PARTES, d.Name) or d.Name == "Right Hip" or d.Name == "Left Hip" then
					self.juntas[d.Name] = d
				end
			end
		end
	end
	return self.juntas
end

local function graus(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- chamado antes da fisica, por cima da animacao de sentar
function Visual:posar()
	if not self.jogador then
		return
	end
	local j = self:acharJuntas()
	if not j then
		return
	end
	local t = self:tempo()
	local k, f, tronco, grito = C.esticada(t), C.esforco(t), C.tronco(t), C.grito(t)
	-- quanto mais pesada a cadeira dentro do campo, mais o corpo treme; o tremor cresce junto com a forca
	local peso, agora = 0.7 + self.dados.discos * 0.2, os.clock()
	local treme = (math.sin(agora * 61) + math.noise(agora * 19, 3) * 1.4) * 1.5 * f * f * peso
	local balanca = math.noise(agora * 7, 11) * 7 * f * f * peso
	if self.r6 then
		for nome, lado in { ["Right Hip"] = 1, ["Left Hip"] = -1 } do
			if j[nome] then
				j[nome].Transform = graus(0, 0, lado * (35 + 55 * k + treme))
			end
		end
		return
	end
	-- 1) respira e vai para a frente  2) agarra o apoio e puxa, com o queixo no peito  3) arranca jogando a cabeca para tras
	-- 4) segura tremendo  5) solta e o corpo murcha antes de recomecar
	local pose = {
		Root = CFrame.new(0, 0.1 * f, 0),
		Waist = graus(4 + 17 * tronco + treme * 0.5, balanca, balanca * 0.5), Neck = graus(-4 - 20 * f + 38 * grito + treme * 0.6, -balanca * 1.4),
		RightHip = graus(88 + 5 * k + treme * 0.3, 0, 1), RightKnee = graus(-88 + 84 * k + treme), RightAnkle = graus(24 * k),
		LeftHip = graus(88 + 5 * k + treme * 0.3, 0, -1), LeftKnee = graus(-88 + 84 * k + treme), LeftAnkle = graus(24 * k), -- as duas pernas empurram juntas
		RightShoulder = graus(-14 - 8 * f - 6 * tronco, 0, 16 + 3 * f), RightElbow = graus(32 - 4 * f + treme * 0.5), -- as maos ficam no apoio
		LeftShoulder = graus(-14 - 8 * f - 6 * tronco, 0, -16 - 3 * f), LeftElbow = graus(32 - 4 * f - treme * 0.5),
	}
	for nome, cf in pose do
		if j[nome] then
			j[nome].Transform = cf
		end
	end
end

-- onde estao o joelho e a canela de quem treina, vistos do assento; serve para qualquer tamanho de avatar
function Visual:medirPernas(s)
	local char = self.jogador and self.char
	local d = char and (char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("Right Leg"))
	local e = char and (char:FindFirstChild("LeftLowerLeg") or char:FindFirstChild("Left Leg"))
	if not d or not e or (d.Position - s.Position).Magnitude > 5 then
		return JOELHO, PONTA, 0.5
	end
	local function de(p, y, z)
		return s:PointToObjectSpace((p.CFrame * CFrame.new(0, p.Size.Y * y, z)).Position)
	end
	local joelho = (de(d, 0.42, 0) + de(e, 0.42, 0)) / 2
	local frente = -d.Size.Z / 2 - ROLO * 0.85
	local pd, pe = de(d, -0.3, frente), de(e, -0.3, frente)
	return joelho, (pd + pe) / 2, math.clamp((pd.X - pe.X) / 2, 0.45, 0.8)
end

-- chamado a cada quadro desenhado
function Visual:desenhar(olho)
	local s = self.assento.CFrame
	local longe = (s.Position - olho).Magnitude
	if longe > LONGE then
		return
	end
	local agora = os.clock()
	if longe < PERTO then
		self.enfeite:PivotTo(s * CFrame.new(Q.enfeite + Vector3.new(0, math.sin(agora * 1.6 + self.numero) * 0.07, 0)) * CFrame.Angles(0, agora * (if self.jogador then 2.4 else 0.7), 0))
	end
	if self.quieta then
		return -- vazia e ja desenhada em repouso
	end
	self.quieta = self.jogador == nil
	local t = self:tempo()
	local k = C.esticada(t)
	self:acender(k, t)
	local cabeca = self.char and self.char:FindFirstChild("Head")
	self.suor.Enabled = cabeca ~= nil and C.esforco(t) > 0.75
	local soltou = t > C.Duracao - C.Desce and t < C.Duracao
	if soltou and not self.soltou and cabeca then
		self.sopro:Emit(5)
	end
	self.soltou = soltou
	if cabeca then
		self.testa.CFrame = cabeca.CFrame * CFrame.new(0, cabeca.Size.Y * 0.4, 0)
	end

	-- braco: gira no joelho e empurra os rolos com a canela
	local joelho, ponta, abre = self:medirPernas(s)
	self.joelho = if self.joelho then self.joelho:Lerp(joelho, 0.35) else joelho -- segura o tremor
	joelho = self.joelho
	self.eixo.CFrame = s * CFrame.new(0, ponta.Y, ponta.Z)
	for i, l in self.lados do
		local em = Vector3.new(l.x, joelho.Y, joelho.Z)
		local fim = Vector3.new(l.x, ponta.Y, ponta.Z)
		local gira = CFrame.lookAt(s * em, s * fim, s.RightVector)
		ligarPontos(l.ponte, s * Vector3.new(l.x, Q.apoio.Y, Q.apoio.Z), s * em)
		ligarPontos(l.braco, s * em, s * fim)
		l.disco.CFrame = CFrame.fromMatrix(gira.Position, s.RightVector, gira.LookVector)
		l.miolo.CFrame = l.disco.CFrame
		local lado = if i == 1 then -1 else 1
		l.rolo.CFrame = s * CFrame.new(lado * abre, ponta.Y, ponta.Z)
		l.anel.CFrame = s * CFrame.new(lado * (abre + 0.41), ponta.Y, ponta.Z)
	end
	-- o cabo sai de tras do disco esquerdo e desce ate a polia
	local came = self.lados[1]
	ligarPontos(self.caboBaixo, s * Vector3.new(Q.polia.X, joelho.Y, joelho.Z + came.raio), s * (Q.polia + Vector3.new(0, 0, 0.3)))

	-- placas
	local c = self.dados
	local sobe = math.max((k - FOLGA) / (1 - FOLGA), 0) * Q.subida
	local treme = if sobe > 0.05 then math.sin(agora * 47) * 0.012 * C.esforco(t) else 0
	local base = Q.torre + Vector3.new(treme, (Q.placas - c.placas) * Q.passo + sobe, 0)
	for i, p in self.placas do
		p.CFrame = s * CFrame.new(base + Vector3.new(0, (i - 0.5) * Q.passo, 0))
	end
	local frente = base + Vector3.new(0, Q.passo / 2, -Q.placa.Z / 2)
	self.pino.CFrame = s * CFrame.new(frente + Vector3.new(0, 0, -0.1)) * CFrame.Angles(0, math.pi / 2, 0)
	self.cabecaPino.CFrame = s * CFrame.new(frente + Vector3.new(0, 0, -0.34))
	local topo = base + Vector3.new(0, c.placas * Q.passo + 0.1, 0)
	self.trava.CFrame = s * CFrame.new(topo)
	if self.cabo then
		ligarPontos(self.cabo, s * topo, s * Vector3.new(topo.X, Q.teto + 0.1, topo.Z))
	end
	for i, p in self.elos do
		local y = topo.Y + 0.1 + (i - 0.5) * 0.3
		p.CFrame = s * CFrame.new(topo.X, y, topo.Z) * CFrame.Angles(0, if i % 2 == 0 then math.pi / 2 else 0, 0)
		p.Transparency = if y > Q.teto + 0.2 then 1 else 0 -- ja entrou na cabeca da torre
	end

	-- as placas batem no fim da descida
	if sobe > 0.3 then
		self.noAr = true
	elseif self.noAr and sobe <= 0.02 then
		self.noAr = false
		self.poeira:Emit(4 + c.discos * 2)
		self.aoBater(self, s * Vector3.new(Q.torre.X, Q.chao + 0.3, Q.torre.Z))
	end
end

function Visual:destruir()
	self.visor:Destroy()
	self.pasta:Destroy()
end

-- liga todas as cadeiras, inclusive as que chegarem depois
function Visual.ligar(pai, aoBater)
	local CollectionService = game:GetService("CollectionService")
	local todas, criando = {}, {}
	local function por(m)
		if not todas[m] and not criando[m] and m:IsDescendantOf(workspace) then
			criando[m] = true -- Visual.nova pode esperar as pecas chegarem
			todas[m] = Visual.nova(m, pai, aoBater)
			criando[m] = nil
			todas[m]:contar()
		end
	end
	CollectionService:GetInstanceAddedSignal(C.Etiqueta):Connect(por)
	CollectionService:GetInstanceRemovedSignal(C.Etiqueta):Connect(function(m)
		if todas[m] then
			todas[m]:destruir()
			todas[m] = nil
		end
	end)
	for _, m in CollectionService:GetTagged(C.Etiqueta) do
		task.spawn(por, m)
	end
	for _, nome in { "Poder", "AreaMax", "NaCadeira" } do
		Players.LocalPlayer:GetAttributeChangedSignal(nome):Connect(function()
			for _, v in todas do
				v:rotular()
			end
		end)
	end
	-- quem senta, levanta ou completa uma repeticao
	local function contar()
		for _, v in todas do
			v:contar()
		end
	end
	local function ouvir(p)
		p:GetAttributeChangedSignal("Cadeira"):Connect(contar)
		p:GetAttributeChangedSignal("CadeiraRep"):Connect(function()
			for _, v in todas do
				if v.jogador == p then
					v.inicio = os.clock()
					v.reps += 1
					v:atualizarVisor()
				end
			end
		end)
	end
	Players.PlayerAdded:Connect(ouvir)
	Players.PlayerRemoving:Connect(function() task.defer(contar) end)
	for _, p in Players:GetPlayers() do
		ouvir(p)
	end

	-- esconde nesta tela quem divide a cadeira com a pessoa mostrada, para os corpos nao se misturarem
	local escondidos = {} -- personagem -> true
	local function mostrar(char, sim)
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = if sim then 0 else 1
			elseif d:IsA("Humanoid") then
				d.DisplayDistanceType = if sim then Enum.HumanoidDisplayDistanceType.Viewer else Enum.HumanoidDisplayDistanceType.None
			end
		end
	end
	task.spawn(function()
		while true do
			local agora = {}
			for _, p in Players:GetPlayers() do
				local n = p:GetAttribute("Cadeira")
				if n and p.Character and p ~= Players.LocalPlayer then
					for _, v in todas do
						if v.numero == n and v.jogador and v.jogador ~= p then
							agora[p.Character] = true
						end
					end
				end
			end
			for char in escondidos do
				if not agora[char] then
					mostrar(char, true)
				end
			end
			for char in agora do
				mostrar(char, false)
			end
			escondidos = agora
			task.wait(0.15)
		end
	end)
	RunService.PreSimulation:Connect(function()
		for _, v in todas do
			v:posar()
		end
	end)
	RunService.PreRender:Connect(function()
		local olho = workspace.CurrentCamera.CFrame.Position
		for _, v in todas do
			v:desenhar(olho)
		end
	end)
	return todas
end

return Visual
