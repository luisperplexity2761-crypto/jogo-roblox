-- Desenha a cadeira extensora em uso: pose sentada, perna esticando, faixa e peso saindo do chao.
-- Roda em cada cliente para todas as cadeiras por perto; nao decide nada do jogo.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local C = require(script.Parent.ConfigCadeiras)
local Areas = require(script.Parent.ConfigAreas)

local Visual = {}
Visual.__index = Visual
local LONGE = 160
local ELOS = 7
local FOLGA = 0.3 -- a faixa estica primeiro; so depois o peso sai do chao
local SUBIDA = 1.5 -- altura maxima do peso, em studs
local DISCO = 0.23 -- grossura de cada disco
local LETRA = Font.fromEnum(Enum.Font.LuckiestGuy)
local ALCANCE = 1.75 -- ate onde o topo dos pesos pode chegar, para a faixa continuar aparecendo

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

function Visual.nova(modelo, pai, aoBater)
	local self = setmetatable({}, Visual)
	self.modelo, self.assento = modelo, modelo:WaitForChild("Assento")
	self.basePeso = modelo:WaitForChild("BasePeso")
	self.pasta = novo("Folder", { Name = "Visual" .. modelo.Name }, pai)
	self.aoBater = aoBater
	self.inicio, self.noAr = -10, false
	self.almofada = peca(self.pasta, Vector3.new(1.2, 0.5, 0.5), Color3.fromRGB(30, 30, 42), Enum.Material.Rubber, Enum.PartType.Cylinder)
	self:montar()
	self:porPlaca()
	self.cons = {
		modelo:GetAttributeChangedSignal("Dono"):Connect(function() self:trocarDono() end),
		modelo:GetAttributeChangedSignal("Rep"):Connect(function()
			self.inicio = os.clock()
		end),
	}
	self:trocarDono()
	return self
end

-- faixas (ou correntes) e discos do peso desta cadeira
function Visual:montar()
	local c = C.Cargas[self.modelo:GetAttribute("Carga") or 1]
	self.dados = c
	self.carga = novo("Folder", { Name = "Carga" }, self.pasta)
	local material = if c.brilha then Enum.Material.Neon elseif c.corrente then Enum.Material.Metal else Enum.Material.SmoothPlastic
	self.fios = {}
	for i = 1, c.faixas do
		local fio = {}
		for j = 1, if c.corrente then ELOS else 1 do
			fio[j] = peca(self.carga, if c.corrente then Vector3.new(c.grossura * 1.5, c.grossura * 0.6, 1) else Vector3.new(c.grossura * 1.8, c.grossura * 0.5, 1), c.faixa, material)
		end
		self.fios[i] = fio
	end
	self.discos = {}
	for i = 1, c.discos do
		local d = peca(self.carga, Vector3.new(DISCO, c.raio * 2, c.raio * 2), if i % 2 == 0 then c.peso:Lerp(Color3.new(), 0.35) else c.peso, if c.brilha and i % 2 == 1 then Enum.Material.Neon else Enum.Material.Metal, Enum.PartType.Cylinder)
		self.discos[i] = d
	end
	self.gancho = peca(self.carga, Vector3.new(0.3, 0.35, 0.3), Color3.fromRGB(215, 220, 235), Enum.Material.Metal)
	local g = novo("BillboardGui", { Size = UDim2.fromScale(2.4, 0.8), StudsOffset = Vector3.new(0, 0, c.raio + 0.3), LightInfluence = 0, MaxDistance = 45 }, self.discos[1])
	local t = novo("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextScaled = true, Text = C.numero(c.kg) .. " KG", TextColor3 = Color3.new(1, 1, 1), FontFace = LETRA }, g)
	novo("UIStroke", { Color = Color3.fromRGB(12, 12, 30), Thickness = 2.5 }, t)
end

-- placa em cima do encosto: quanto a cadeira multiplica e se este jogador ja aguenta o peso
function Visual:porPlaca()
	local p = novo("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2, CFrame = self.assento.CFrame * CFrame.new(0, 5.4, 1.9) }, self.pasta)
	self.placa = novo("BillboardGui", { Size = UDim2.fromScale(5, 2.1), LightInfluence = 0, MaxDistance = 75 }, p)
	local function linha(y, h, cor)
		local t = novo("TextLabel", { Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, h), BackgroundTransparency = 1, TextScaled = true, TextColor3 = cor, FontFace = LETRA }, self.placa)
		novo("UIStroke", { Color = Color3.fromRGB(12, 12, 30), Thickness = 2.5 }, t)
		return t
	end
	self.vezes = linha(0, 0.6, self.dados.peso:Lerp(Color3.new(1, 1, 1), 0.2))
	self.vezes.Text = "x" .. C.numero(self.dados.vezes)
	self.exige = linha(0.62, 0.38, Color3.new(1, 1, 1))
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

function Visual:trocarDono()
	local id = self.modelo:GetAttribute("Dono") or 0
	self.jogador = if id ~= 0 then Players:GetPlayerByUserId(id) else nil
	self.minha = self.jogador == Players.LocalPlayer
	self.juntas, self.char = nil, nil
	self.inicio = -10
	self.quieta = false
end

function Visual:tempo()
	return os.clock() - self.inicio
end

local PARTES = { "Waist", "Neck", "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow" }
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
				if table.find(PARTES, d.Name) or d.Name == "Right Hip" then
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
	local k = C.esticada(self:tempo())
	if self.r6 then
		if j["Right Hip"] then
			j["Right Hip"].Transform = graus(0, 0, 35 + 55 * k)
		end
		return
	end
	-- faz forca: tronco vai para tras, bracos seguram no apoio e a perna treme no alto
	local treme = if k > 0.9 then math.sin(os.clock() * 55) * 1.2 else 0
	local pose = {
		Waist = graus(4 + 7 * k), Neck = graus(-2 - 8 * k),
		RightHip = graus(88 + 4 * k), RightKnee = graus(-88 + 84 * k + treme), RightAnkle = graus(18 * k),
		LeftHip = graus(88, 0, -4), LeftKnee = graus(-88),
		RightShoulder = graus(-14 - 8 * k, 0, 16), RightElbow = graus(32), LeftShoulder = graus(-14 - 8 * k, 0, -16), LeftElbow = graus(32),
	}
	for nome, cf in pose do
		if j[nome] then
			j[nome].Transform = cf
		end
	end
end

-- chamado a cada quadro desenhado
function Visual:desenhar(olho)
	local s = self.assento.CFrame
	if (s.Position - olho).Magnitude > LONGE then
		return
	end
	if self.quieta then
		return -- vazia e ja desenhada em repouso
	end
	self.quieta = self.jogador == nil
	local k = C.esticada(self:tempo())
	local tornozelo
	local canela = self.jogador and self.char and (self.char:FindFirstChild("RightLowerLeg") or self.char:FindFirstChild("Right Leg"))
	if canela and self.char:FindFirstChildOfClass("Humanoid") and self.char:FindFirstChildOfClass("Humanoid").SeatPart == self.assento then
		local ponta = canela.CFrame * CFrame.new(0, -canela.Size.Y * 0.32, -canela.Size.Z * 0.45)
		tornozelo = ponta.Position
		self.almofada.CFrame = ponta
	else
		tornozelo = (s * CFrame.new(0.5, -0.95, -1.75)).Position
		self.almofada.CFrame = s.Rotation + tornozelo
	end

	local c = self.dados
	local maximo = math.clamp(ALCANCE - c.discos * DISCO, 0.4, SUBIDA)
	local sobe = math.max((k - FOLGA) / (1 - FOLGA), 0) * maximo
	local chao = self.basePeso.Position + Vector3.new(0, 0.06, 0)
	local centro = chao + s.LookVector * sobe * 0.35 + Vector3.new(0, sobe, 0)
	local deitado = s.Rotation * CFrame.Angles(0, 0, math.pi / 2)
	local gira = if sobe > 0.05 then CFrame.Angles(math.sin(os.clock() * 9) * 0.05, 0, 0) else CFrame.identity
	for i, d in self.discos do
		d.CFrame = CFrame.new(centro + Vector3.new(0, DISCO / 2 + (i - 1) * (DISCO + 0.01), 0)) * gira * deitado
	end
	local preso = centro + Vector3.new(0, c.discos * (DISCO + 0.01) + 0.15, 0)
	self.gancho.CFrame = s.Rotation + preso
	for i, fio in self.fios do
		local lado = s.RightVector * (if #self.fios > 1 then (i - 1.5) * 0.42 else 0)
		local a, b = preso + lado, tornozelo + lado
		local tamanho = (b - a).Magnitude
		if tamanho > 0.05 then
			local reta = CFrame.lookAt(a, b, s.LookVector)
			local passo = tamanho / #fio
			for j, p in fio do
				p.Size = Vector3.new(p.Size.X, p.Size.Y, passo * (if #fio > 1 then 1.18 else 1))
				p.CFrame = reta * CFrame.new(0, 0, -(j - 0.5) * passo) * CFrame.Angles(0, 0, if j % 2 == 0 then math.pi / 2 else 0)
			end
		end
	end

	-- o peso bate no chao no fim da descida
	if sobe > 0.3 then
		self.noAr = true
	elseif self.noAr and sobe <= 0.02 then
		self.noAr = false
		self.aoBater(self, chao)
	end
end

function Visual:destruir()
	for _, con in self.cons do
		con:Disconnect()
	end
	self.pasta:Destroy()
end

-- liga todas as cadeiras, inclusive as que chegarem depois
function Visual.ligar(pai, aoBater)
	local CollectionService = game:GetService("CollectionService")
	local todas = {}
	local function por(m)
		if not todas[m] and m:IsDescendantOf(workspace) then
			todas[m] = Visual.nova(m, pai, aoBater)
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
