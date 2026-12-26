-- A cena do gol: camera lenta na rede, letras pulando, traves acesas, chamas e fogos.
-- Muda de camera e de frase a cada gol. Quem manda na bola e a RedeViva.
-- Com d.furo 1 ou 2 a cena e outra: a rede estica, o mundo congela, ela ARREBENTA e a bola sai para cima.
-- Ai quadro() devolve true em FestaGol.CORTE_FURO, com a bola ainda viva, para quem for filmar o voo.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Config = require(script.Parent.Config)
local Efeitos = require(script.Parent.Efeitos)

local FestaGol = {}
FestaGol.__index = FestaGol

local V = Vector3.new
local CORTE = 1.3 -- segundos ate a camera sair da rede
FestaGol.CORTE_FURO = require(script.Parent.ZonasVoo).CorteRede -- rede furada: segundos ate entregar a cena para o voo
FestaGol.CORTE_SUPER = require(script.Parent.ZonasVoo).CorteSuper
local FRASE_QUASE = "QUASE FUROU!"
local FRASES_FURO = { "FUROU A REDE!", "RASGOU TUDO! RUMO AO ESPAÇO!" }
local BRANCO, OURO, ESCURO = Color3.new(1, 1, 1), Color3.fromRGB(255, 215, 60), Color3.fromRGB(20, 16, 44)
local CORES = { Color3.fromRGB(255, 80, 95), Color3.fromRGB(70, 175, 255), Color3.fromRGB(255, 215, 70), Color3.fromRGB(120, 235, 140), Color3.fromRGB(200, 110, 255) }
local FRASES = { "TÁ LÁ DENTRO!", "É CAIXA!", "BALANÇOU A REDE!", "QUE PANCADA!", "NÃO DEU PRO GOLEIRO!", "PODE GRITAR!", "AURA +1000!" }
local ultimaCamera, ultimaFrase = 0, 0
local rng = Random.new()

local function sortearOutro(n, ultimo)
	local k = rng:NextInteger(1, n - 1)
	return if k >= ultimo and ultimo > 0 then k + 1 else k
end

local function suave(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- d: rede, bola, velocidade, cor, base (meio da linha do gol, no chao), x, gol (modelo), perfeito, dourada, furo (0, 1 ou 2), quase (a rede segura no limite), ui, pasta, tocar, posicionar, tremer
function FestaGol.nova(d)
	local self = setmetatable(d, FestaGol)
	self.t, self.confirmado, self.soltos = 0, false, {}
	self.lado = if d.x >= 0 then 1 else -1
	ultimaCamera = sortearOutro(3, ultimaCamera)
	self.camera = ultimaCamera
	self.mira = d.base + V(d.x, 6, -2)
	d.ui.cinema(true)
	self.furo = d.furo or 0
	self.duracao = if self.super then FestaGol.CORTE_SUPER elseif self.furo > 0 then FestaGol.CORTE_FURO else Config.FestaGol
	d.rede.ritmo = if self.super then 1 elseif self.furo > 0 then 0.4 elseif d.perfeito then 0.2 else 0.28
	d.rede:receber(d.bola, d.base + V(d.x, 6, 0), d.velocidade, d.cor, self.furo, d.quase)
	-- traves acendem na cor do chute
	self.traves = {}
	for _, p in d.gol:GetChildren() do
		if (p.Name == "Trave" or p.Name == "Travessao") and p:IsA("BasePart") then
			table.insert(self.traves, { p = p, cor = p.Color, material = p.Material })
		end
	end
	self.entrada = UserInputService.InputBegan:Connect(function(i)
		-- depois da camera lenta, um toque adianta a cena
		if self.t > 0.9 and self.confirmado and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.E or i.KeyCode == Enum.KeyCode.ButtonX) then
			self.pular = true
		end
	end)
	return self
end

function FestaGol:peca(nome, pos)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = nome, true, false, false, false, false
	p.Transparency, p.Size, p.Position = 1, Vector3.one, pos
	p.Parent = self.pasta
	table.insert(self.soltos, p)
	return p
end

-- foguete sobe riscando o ceu e estoura
function FestaGol:foguete(espera)
	task.delay(espera, function()
		if self.fim then
			return
		end
		local cor = CORES[rng:NextInteger(1, #CORES)]
		local de = self.base + V(rng:NextNumber(-34, 34), 1, rng:NextNumber(-34, -18))
		local ate = de + V(rng:NextNumber(-6, 6), rng:NextNumber(26, 42), 0)
		local p = self:peca("Foguete", de)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = V(0.3, 0, 0), V(-0.3, 0, 0)
		a.Parent, b.Parent = p, p
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.Lifetime, t.FaceCamera = a, b, 0.35, true
		t.Color, t.LightEmission, t.LightInfluence, t.Brightness = ColorSequence.new(BRANCO, cor), 0.7, 0, 3
		t.Transparency, t.WidthScale = NumberSequence.new(0, 1), NumberSequence.new(1, 0)
		t.Parent = p
		TweenService:Create(p, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = ate }):Play()
		task.wait(0.38)
		if self.fim then
			return
		end
		Efeitos.particulas(ate, cor, 60, 2.6, 34)
		Efeitos.estrela(ate, cor, 13, 0.2)
		Efeitos.onda(ate, Vector3.zAxis, cor, 26, 0.5)
		self.tocar("fogos", rng:NextNumber(1.3, 1.9))
	end)
end

-- colunas de fogo ao lado do gol
function FestaGol:chamas()
	for _, x in { -27, -22, 22, 27 } do
		local p = self:peca("Chama", self.base + V(x, 0.6, 2))
		for i, c in { Color3.fromRGB(255, 120, 30), Color3.fromRGB(255, 225, 120) } do
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Color = "rbxasset://textures/particles/fire_main.dds", ColorSequence.new(c, c:Lerp(self.cor, 0.5))
			e.LightEmission, e.LightInfluence, e.Brightness = 0.7, 0, 3
			e.Rate, e.Lifetime, e.Speed = if i == 1 then 120 else 70, NumberRange.new(0.45, 0.8), NumberRange.new(22, 34)
			e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(7, 7)
			e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-120, 120)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3.6 / i), NumberSequenceKeypoint.new(0.4, 6 / i), NumberSequenceKeypoint.new(1, 0.4) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.35), NumberSequenceKeypoint.new(1, 1) })
			e.Parent = p
			task.delay(1.5, function() e.Enabled = false end)
		end
	end
end

-- letras gordas que caem uma por uma e ficam dancando
function FestaGol:letras(sequencia, resultado)
	local g = Instance.new("ScreenGui")
	g.Name, g.IgnoreGuiInset, g.DisplayOrder, g.ResetOnSpawn = "FestaGol", true, 7, false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	table.insert(self.soltos, g)
	local palavra = "G" .. string.rep("O", math.clamp(2 + sequencia, 3, 8)) .. "L!"
	local n = #palavra
	local furo = self.furo
	local passo = math.min(0.082, 0.9 / n)
	self.pecasTexto = {}
	local function rotulo(texto, x, y, w, h, cor)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.TextScaled, t.Text = 1, true, texto
		t.FontFace, t.TextColor3 = Font.fromEnum(Enum.Font.LuckiestGuy), BRANCO
		t.AnchorPoint, t.Position, t.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromScale(w, h)
		local grad = Instance.new("UIGradient")
		grad.Rotation, grad.Color = 90, ColorSequence.new(cor:Lerp(BRANCO, 0.65), cor)
		grad.Parent = t
		local traco = Instance.new("UIStroke")
		traco.Color, traco.Thickness, traco.LineJoinMode = ESCURO, if h > 0.1 then 8 else 4, Enum.LineJoinMode.Round
		traco.Parent = t
		local e = Instance.new("UIScale")
		e.Scale = 0
		e.Parent = t
		t.Parent = g
		return t, e
	end
	local corLetra = if self.dourada then OURO else self.cor:Lerp(OURO, 0.35)
	for i = 1, n do
		local x = 0.5 + (i - (n + 1) / 2) * passo
		local t, e = rotulo(string.sub(palavra, i, i), x, 0.2, passo * 1.4, 0.2, if i % 2 == 0 then corLetra else OURO)
		table.insert(self.pecasTexto, { t = t, e = e, x = x, y = 0.2, espera = (i - 1) * (if furo > 0 then 0.018 else 0.045), i = i, tamanho = if n <= 7 then 1.75 else 1.45 })
	end
	ultimaFrase = sortearOutro(#FRASES, ultimaFrase)
	local frase = if furo > 0 then FRASES_FURO[furo] elseif self.quase then FRASE_QUASE elseif self.dourada then "GOL DE OURO! MOEDAS x3" elseif sequencia >= 3 then `{sequencia} GOLS SEGUIDOS! 🔥` elseif math.abs(self.x) > 13 then "NO CANTINHO!" elseif self.perfeito then "GOLAÇO!" else FRASES[ultimaFrase]
	local t, e = rotulo(frase, 0.5, 0.345, 0.7, if furo > 0 then 0.09 else 0.075, if furo == 2 then OURO else BRANCO)
	-- no furo a frase so entra quando a rede arrebenta
	self.pecaFrase = { t = t, e = e, x = 0.5, y = 0.345, espera = if furo == 0 then 0.4 elseif self.tFuro then 0.06 else math.huge, i = 0 }
	table.insert(self.pecasTexto, self.pecaFrase)
	-- O servidor já calculou o impacto com a barra e a sorte deste chute.
	if furo == 0 and resultado and resultado.resistencia then
		local alvo = resultado.resistencia * Config.LimiteRuptura
		local impacto = resultado.forcaEfetiva
		local proporcao = math.clamp(impacto / alvo, 0, 1)
		local painel = Instance.new("Frame")
		painel.Name = "ImpactoRede"
		painel.AnchorPoint = Vector2.new(0.5, 0.5)
		painel.Position = UDim2.fromScale(0.5, 0.77)
		painel.Size = UDim2.fromScale(0.84, 0.17)
		painel.BackgroundColor3 = ESCURO
		painel.BackgroundTransparency = 0.08
		painel.Parent = g
		local limite = Instance.new("UISizeConstraint")
		limite.MaxSize = Vector2.new(440, 94)
		limite.Parent = painel
		Instance.new("UICorner", painel).CornerRadius = UDim.new(0.15, 0)
		local cor = if self.quase then OURO else Color3.fromRGB(77, 223, 255)
		local function linha(msg, y, h, tinta)
			local t, escala = rotulo(msg, 0.5, y, 0.92, h, tinta)
			t.Parent = painel
			t:FindFirstChildOfClass("UIStroke").Thickness = 1
			escala.Scale = 1
		end
		linha(`IMPACTO   {math.floor(impacto)} / {alvo}   •   {math.floor(proporcao * 100)}%`, 0.24, 0.30, cor)
		local trilho = Instance.new("Frame")
		trilho.BackgroundColor3 = Color3.fromRGB(63, 60, 93)
		trilho.Position = UDim2.fromScale(0.06, 0.45)
		trilho.Size = UDim2.fromScale(0.88, 0.11)
		trilho.Parent = painel
		Instance.new("UICorner", trilho).CornerRadius = UDim.new(0.5, 0)
		local barra = trilho:Clone()
		barra.BackgroundColor3 = cor
		barra.Position = UDim2.fromScale(0, 0)
		barra.Size = UDim2.fromScale(0, 1)
		barra.Parent = trilho
		TweenService:Create(barra, TweenInfo.new(0.38), {Size = UDim2.fromScale(proporcao, 1)}):Play()
		local poder = require(script.Parent.Passes).poderDoChute(Players.LocalPlayer, Config.ForcaInicial)
		linha(if poder * Config.BarraPerfeita >= alvo then "Solte no verde para furar a rede!" else "Treine na cadeira extensora!", 0.77, 0.26, BRANCO)
	end
	g.Parent = Players.LocalPlayer.PlayerGui
	self.tTexto = 0
end

-- o servidor confirmou o gol
function FestaGol:confirmar(r)
	self.confirmado = true
	self.sequencia = r.sequencia
	self:letras(r.sequencia, r)
end

function FestaGol:impacto()
	self.bateu = true
	local p = self.bola:GetPivot().Position
	self.tocar("rede", if self.perfeito then 0.8 else 1)
	self.tocar("explode", 1.25)
	self.tocar("torcida", 1)
	self.tremer(if self.perfeito then 1.1 else 0.7)
	Efeitos.gol(self.base + V(self.x, 6, 0), self.cor)
	Efeitos.onda(p, Vector3.zAxis, self.cor, 30, 0.7)
	Efeitos.quadroImpacto(self.cor, if self.ui.calmo then 0.2 else 0.6)
	self:chamas()
	local quantos = 4 + (if self.perfeito then 3 else 0) + (if self.dourada then 3 else 0)
	for i = 1, quantos do
		self:foguete(0.75 + i * 0.16)
	end
end

-- a bola encosta e a rede comeca a esticar
function FestaGol:encostou()
	self.encosto = true
	self.tocar("rede", 0.65)
	self.tremer(0.3)
	Efeitos.onda(self.bola:GetPivot().Position, Vector3.zAxis, self.cor, 14, 0.4)
end

-- os fios arrebentam: tudo de uma vez
function FestaGol:arrebentou()
	local forte = self.furo == 2
	self.bateu, self.tFuro = true, self.t
	if self.pecaFrase then
		self.pecaFrase.espera = self.tTexto
	end
	local p = self.bola:GetPivot().Position
	self.tocar("rede", 1.5)
	self.tocar("explode", if forte then 0.7 else 1.05)
	self.tocar("torcida", 1)
	self.tremer(if forte then 1.7 else 1.1)
	Efeitos.quadroImpacto(self.cor, if self.ui.calmo then 0.2 elseif forte then 1 else 0.7)
	if not self.ui.calmo and self.ui.clarao then
		self.ui.clarao.BackgroundColor3 = BRANCO:Lerp(self.cor, 0.3)
		self.ui.clarao.BackgroundTransparency = if forte then 0.45 else 0.65
		TweenService:Create(self.ui.clarao, TweenInfo.new(0.22), { BackgroundTransparency = 1 }):Play()
	end
	Efeitos.onda(p, Vector3.zAxis, BRANCO, if forte then 24 else 16, 0.35)
	Efeitos.onda(p, Vector3.zAxis, self.cor, if forte then 46 else 30, 0.6)
	Efeitos.particulas(p, self.cor, if forte then 46 else 26, 0.8, 34)
	if forte then
		Efeitos.particulas(p, Color3.fromRGB(255, 150, 50), 30, 1, 46)
	end
	self:chamas()
end

-- cameras do furo: as mesmas tres, mas a bola passa por elas e vai embora
function FestaGol:filmarFuro(dt)
	local b, k = self.base, suave(self.t / self.duracao)
	local bola = self.bola:GetPivot().Position
	local s = if self.tFuro then self.t - self.tFuro else 0
	local soco = if self.tFuro then 12 * math.exp(-s * 5) + 8 * suave((s - 0.2) / 0.5) else 0
	if self.camera == 1 then -- atras da rede: a barraca vem na cara e a bola passa por cima
		local alvo = V(bola.X, math.min(bola.Y, b.Y + 11), math.max(bola.Z, b.Z - 14))
		self.mira = self.mira:Lerp(alvo, 1 - math.exp(-14 * dt))
		self.posicionar(b + V(self.x * 0.8 - self.lado * 4, 2.8 + k, -20.6), self.mira, 70 - 8 * k + soco)
		return
	end
	if self.camera == 3 then -- nao larga o buraco: a bola some por cima dele
		bola = V(bola.X, math.min(bola.Y, b.Y + 14), math.max(bola.Z, b.Z - 24))
	end
	self.mira = self.mira:Lerp(bola, 1 - math.exp(-(if self.tFuro then 8 else 14) * dt))
	if self.camera == 2 then -- de lado
		self.posicionar(b + V(self.x - self.lado * (15 - 2 * k), 4.4, 1.5 - 4 * k), self.mira, 60 - 6 * k + soco)
	else -- rente a grama: ve a bola atravessar e subir pelo buraco
		self.posicionar(b + V(self.x * 0.8 - self.lado * 3, 1.7 + k, 10 - 5 * k), self.mira, 60 - 8 * k + soco)
	end
end

function FestaGol:filmar(dt)
	if self.furo > 0 then
		return self:filmarFuro(dt)
	end
	local b, t = self.base, self.t
	local bola = self.bola:GetPivot().Position
	self.mira = self.mira:Lerp(bola, 1 - math.exp(-14 * dt))
	if t < CORTE then
		local k = suave(t / CORTE)
		if self.camera == 1 then -- atras da rede: a bola vem na sua cara
			self.posicionar(b + V(self.x * 0.6, 3.4 + k, -19.6), self.mira:Lerp(b + V(self.x, 5.5, 0), 0.25), 66 - 12 * k)
		elseif self.camera == 2 then -- de lado: da para ver a rede esticar
			self.posicionar(b + V(self.x - self.lado * (15 - 2 * k), 4.4, 1.5 - 4 * k), self.mira, 62 - 10 * k)
		else -- rente a grama, seguindo a bola para dentro
			self.posicionar(b + V(self.x * 0.8 - self.lado * 3, 1.7 + k, 11 - 5 * k), self.mira, 64 - 14 * k)
		end
	else -- abre para o estadio em festa
		local k = suave((t - CORTE) / (Config.FestaGol - CORTE))
		self.posicionar(b + V(self.x * 0.2 - self.lado * 7 * (1 - k), 6 + 3 * k, 27 + 11 * k), b + V(0, 12 + 3 * k, -10), 64 + 8 * k)
	end
end

function FestaGol:animarLetras(dt)
	self.tTexto += dt
	local calma = if self.ui.calmo then 0.2 else 1
	-- no furo as letras ficam ate o corte da camera
	local sai = if self.furo > 0 then 0 else suave((self.t - (Config.FestaGol - 0.22)) / 0.22)
	local entrada = if self.furo > 0 then 0.2 else 0.34
	for _, q in self.pecasTexto do
		local s = self.tTexto - q.espera
		if s > 0 then
			local k = math.min(s / entrada, 1)
			local mola = TweenService:GetValue(k, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			q.e.Scale = math.max(mola * (1 + 0.6 * (1 - k)) * (1 - sai), 0) * (q.tamanho or 1)
			local danca = if q.i > 0 then math.sin(s * 9 - q.i * 0.7) * 0.012 * k * calma else 0
			q.t.Position = UDim2.fromScale(q.x, q.y - (1 - k) * 0.18 + danca - sai * 0.1)
			q.t.Rotation = if q.i > 0 then math.sin(s * 7 + q.i) * 5 * k * calma else 0
		end
	end
end

-- um quadro da cena; devolve true quando acabou
function FestaGol:quadro(dt)
	self.t += dt
	if self.pular then
		self.t = math.max(self.t, self.duracao - (if self.furo > 0 then 0 else 0.22))
		self.pular = false
	end
	if self.furo > 0 then
		local rede = self.rede
		if rede.bateu and not self.encosto then
			self:encostou()
		end
		if self.t > (if self.super then 0.12 else 0.85) and not rede.furou then
			rede:romper() -- garantia: a cena nunca chega ao corte com a rede inteira
		end
		if rede.furou and not self.tFuro then
			self:arrebentou()
		end
		rede.ritmo = if self.super then (if self.tFuro then 0.35 + 0.65 * suave((self.t - self.tFuro) / 0.25) else 1) elseif self.tFuro then 0.14 + 0.86 * suave((self.t - self.tFuro - 0.16) / 0.35) elseif rede.bateu then 0.3 else 0.4
	else
		local lento = if self.perfeito then 0.2 else 0.28
		self.rede.ritmo = lento + (1 - lento) * suave((self.t - 0.7) / 0.5)
		if self.rede.bateu and not self.bateu then
			self:impacto()
		end
		if self.quase and self.rede.noLimite and not self.tensao then -- tudo no limite
			self.tensao = true
			self.tocar("rede", 0.5)
			self.tremer(1.3)
			Efeitos.quadroImpacto(Color3.fromRGB(255, 90, 50), if self.ui.calmo then 0.2 else 0.8)
		elseif self.quase and self.rede.segurou and not self.aliviou then
			self.aliviou = true
			self.tocar("racha", 0.6)
			self.tremer(0.8)
		end
	end
	-- quique no chao
	local q = self.rede.quicou
	if q then
		self.rede.quicou = nil
		self.tocar("racha", 1.2)
		Efeitos.particulas(self.bola:GetPivot().Position - V(0, 1.4, 0), BRANCO, 6, 0.6, 10)
	end
	if self.bateu then
		local pulso = (math.sin(self.t * 22) * 0.5 + 0.5) * (1 - suave((self.t - 1.6) / 0.6))
		for _, v in self.traves do
			v.p.Material = if pulso > 0.02 then Enum.Material.Neon else v.material
			v.p.Color = v.cor:Lerp(self.cor, 0.35 + 0.65 * pulso)
		end
	end
	self:filmar(dt)
	if self.tTexto then
		self:animarLetras(dt)
	end
	return self.t >= self.duracao
end

function FestaGol:acabar()
	self.fim = true
	self.entrada:Disconnect()
	self.rede.ritmo = 1
	self.rede:largar()
	for _, v in self.traves do
		v.p.Material, v.p.Color = v.material, v.cor
	end
	for _, p in self.soltos do
		p:Destroy()
	end
end

return FestaGol
