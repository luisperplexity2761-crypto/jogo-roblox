-- Placar da sorte: o que aparece na tela enquanto a bola sobe ao espaco e quando o ovo abre.
--   local placar = PlacarSorte.nova(ui)      sempre o mesmo placar, zerado (nada e criado durante o voo)
--   placar:subir(metros, zona, fator)        todo quadro da subida (fator = Config.fatorSorte do jogador): sorte crescendo, linha com a distancia e painel do lugar
--   placar:travar(mult, recorde)             a sorte para no valor de verdade
--   placar:cair(metros)                      a distancia desce e o painel sai
--   placar:reduzir(mult)                     fica so a sorte pequena no topo (mult e opcional: mostra sem festa)
--   placar:esconder()                        tira tudo; pode chamar a qualquer hora
-- Usado pela revelacao: PlacarSorte.corUmEm, PlacarSorte.silhueta e placar:escuro.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Config = require(script.Parent.Config)
local Interface = require(script.Parent.Interface)

local PlacarSorte = {}
PlacarSorte.__index = PlacarSorte

local BRANCO, PRETO, CONTORNO = Color3.new(1, 1, 1), Color3.new(), Color3.fromRGB(12, 12, 30)
local VERMELHO, OURO = Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 220, 70)
local FOLHA, STUDS = "rbxassetid://80802791043649", "rbxassetid://6927295847" -- as mesmas artes da Interface
local TREVO = Vector2.new(20 % 8 * 128, 20 // 8 * 128)
local ZonasVoo = require(script.Parent.ZonasVoo)
local ALTURA_LINHA = 0.347 -- a bola fica no meio da tela, logo abaixo
local TREVOS, RAIOS = 22, 10
local FRASES = { "", "SORTE GRANDE!", "SORTE ABSURDA!", "SORTE CÓSMICA!" }
local ENTRA = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SAI = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local rng = Random.new()

-- numeros no jeito brasileiro ----------------------------------------
local function pontos(n)
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (s:gsub("^%.", ""))
end
local NOMES = { { 1e18, "quinti" }, { 1e15, "quatri" }, { 1e12, "tri" }, { 1e9, "bi" }, { 1e6, "mi" } }
-- 4469 -> "4.469 m", 2.86e6 -> "2,86 mi m", 1.2e12 -> "1,2 tri m"
function PlacarSorte.metros(n)
	n = math.max(n, 0)
	for _, q in NOMES do
		if n >= q[1] then
			local v = n / q[1]
			if v >= 100 then
				return `{pontos(v)} {q[2]} m`
			end
			local casas = if v < 10 then 100 else 10
			local s = string.format(if v < 10 then "%.2f" else "%.1f", math.floor(v * casas + 1e-6) / casas)
			return `{(s:gsub("0+$", ""):gsub("%.$", ""):gsub("%.", ","))} {q[2]} m`
		end
	end
	return pontos(n) .. " m"
end
-- 1.32 -> "1,32X", 16.4 -> "16,4X", 1339 -> "1.339X"
function PlacarSorte.vezes(n)
	if n >= 100 then
		return pontos(n + 0.5) .. "X"
	end
	return (string.format(if n < 10 then "%.2fX" else "%.1fX", n):gsub("%.", ","))
end

-- degraus do "1 em X" ate a chance do craque. Nunca passa do valor de verdade.
-- Ate 100 sobe contando (de 1 em 1, 3 em 3, 5 em 5 ou 10 em 10); depois vai por esta lista.
local ESCALA = { 250, 500, 1000, 2500, 5000, 10000, 25000, 50000 }
function PlacarSorte.corUmEm(n)
	local id = "Comum"
	for i, v in Config.Escada do
		if v <= n then
			for _, f in Config.Faixas do
				if i <= f.ate then
					id = f.raridade
					break
				end
			end
		end
	end
	return Config.Raridades[id].cor
end
function PlacarSorte.passos(umEm, ordem, tempo)
	local lista = { { n = 1, cor = PlacarSorte.corUmEm(1) } }
	local passo = if umEm <= 8 then 1 elseif umEm <= 15 then 3 elseif umEm <= 50 then 5 else 10
	for v = if passo == 1 then 2 else passo, math.min(umEm - 1, 100), passo do
		table.insert(lista, { n = v, cor = PlacarSorte.corUmEm(v) })
	end
	for _, v in ESCALA do
		if v < umEm then
			table.insert(lista, { n = v, cor = PlacarSorte.corUmEm(v) })
		end
	end
	table.insert(lista, { n = umEm, cor = PlacarSorte.corUmEm(umEm) })
	-- o ultimo numero precisa de tempo para ser lido
	local de, ate = 0.2, tempo - math.min(0.27 * tempo, 0.9)
	for i, p in lista do
		p.t = if #lista == 1 then de else de + (ate - de) * ((i - 1) / (#lista - 1)) ^ 1.15
	end
	return lista
end

-- deixa um modelo todo preto, sem desenhos nem brilhos, com um contorno claro fino
function PlacarSorte.silhueta(modelo)
	for _, d in modelo:GetDescendants() do
		if d:IsA("BasePart") then
			d.Color, d.Material, d.Reflectance, d.CastShadow = PRETO, Enum.Material.SmoothPlastic, 0, false
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
		elseif d:IsA("Decal") then
			d.Transparency = 1
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("LayerCollector") then
			d.Enabled = false
		elseif d:IsA("SurfaceAppearance") then
			d:Destroy()
		end
	end
	local h = Instance.new("Highlight")
	h.FillColor, h.FillTransparency = PRETO, 0
	h.OutlineColor, h.OutlineTransparency = Color3.fromRGB(225, 235, 255), 0.15
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = modelo
end

-- desenho -------------------------------------------------------------
local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end
local function texto(pai, props, traco)
	local t = novo("TextLabel", { BackgroundTransparency = 1, FontFace = Interface.FONTE, TextColor3 = BRANCO, Size = UDim2.fromScale(1, 1) }, pai)
	for k, v in props do
		t[k] = v
	end
	novo("UIStroke", { Color = CONTORNO, Thickness = traco or 3, LineJoinMode = Enum.LineJoinMode.Round }, t)
	return t
end
local function moldura(f, raio, grossura)
	novo("UICorner", { CornerRadius = UDim.new(0, raio) }, f)
	novo("UIStroke", { Color = CONTORNO, Thickness = grossura, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
end
local function studs(pai, props)
	local p = novo("ImageLabel", { Image = STUDS, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(40, 40), ImageTransparency = 0.75, BackgroundColor3 = BRANCO, BorderSizePixel = 0 }, pai)
	for k, v in props do
		p[k] = v
	end
	return p, novo("UIGradient", { Rotation = 90 }, p)
end
local function trevo(pai, props)
	local i = novo("ImageLabel", { BackgroundTransparency = 1, Image = FOLHA, ImageRectOffset = TREVO, ImageRectSize = Vector2.new(128, 128), ScaleType = Enum.ScaleType.Fit }, pai)
	for k, v in props do
		i[k] = v
	end
	return i
end

local function criar(ui)
	local self = setmetatable({ ui = ui, s = 1, sl = 1, fator = 1, margem = 14, vivos = {}, versao = 0, versaoEscuro = 0 }, PlacarSorte)
	local telaGui = novo("ScreenGui", { Name = "PlacarSorte", ResetOnSpawn = false, DisplayOrder = 6, ScreenInsets = Enum.ScreenInsets.None, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local gui = novo("Frame", { Name = "Tela", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, telaGui)
	self.gui, self.tela = telaGui, gui
	self.brilho = novo("Frame", { Name = "Brilho", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)
	-- cantos escuros da silhueta
	self.cantos = novo("Frame", { Name = "Cantos", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, gui)
	for i = 0, 1 do
		local c = novo("Frame", { AnchorPoint = Vector2.new(i, 0), Position = UDim2.fromScale(i, 0), Size = UDim2.fromScale(0.32, 1), BackgroundColor3 = PRETO, BorderSizePixel = 0 }, self.cantos)
		novo("UIGradient", { Rotation = i * 180, Transparency = NumberSequence.new(0.25, 1) }, c)
	end

	-- linha vermelha com a distancia
	self.linha = novo("Frame", { Name = "Linha", AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.new(1, 0, 0, 2), BackgroundTransparency = 0.32, BackgroundColor3 = VERMELHO, BorderSizePixel = 0, ZIndex = 2 }, gui)
	novo("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0), NumberSequenceKeypoint.new(1, 0) }) }, self.linha)
	self.distancia = texto(self.linha, { Name = "Distancia", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(500, 44), TextSize = 34, TextColor3 = VERMELHO }, 3)
	self.distanciaEscala = novo("UIScale", {}, self.distancia)

	-- painel do lugar
	local painel = novo("Frame", { Name = "Lugar", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(300, 140), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, gui)
	self.painel, self.painelEscala = painel, novo("UIScale", {}, painel)
	local cabeca, corCabeca = studs(painel, { Name = "Nome", Size = UDim2.new(1, 0, 0, 50) })
	moldura(cabeca, 12, 4)
	self.corCabeca = corCabeca
	self.iconeZona = texto(cabeca, { Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0, 46, 1, 0), TextSize = 32 }, 0)
	self.nomeZona = texto(cabeca, { Position = UDim2.fromOffset(52, 5), Size = UDim2.new(1, -60, 1, -10), TextScaled = true }, 3)
	novo("UITextSizeConstraint", { MaxTextSize = 27 }, self.nomeZona)
	local trilho = novo("Frame", { Name = "Trilho", Position = UDim2.fromOffset(6, 60), Size = UDim2.new(1, -12, 0, 26), BackgroundColor3 = Color3.fromRGB(34, 36, 58), BorderSizePixel = 0 }, painel)
	moldura(trilho, 9, 3)
	self.cheio = novo("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, trilho)
	novo("UICorner", { CornerRadius = UDim.new(0, 9) }, self.cheio)
	self.parte = texto(trilho, { TextSize = 17 }, 2.5)
	local proximo, corProximo = studs(painel, { Name = "Proximo", Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 0, 0, 40) })
	moldura(proximo, 10, 4)
	corProximo.Color = ColorSequence.new(Color3.fromRGB(104, 218, 255), Color3.fromRGB(20, 110, 220))
	self.proximoFundo = proximo
	self.proximoTexto = texto(proximo, { Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 1, -8), TextScaled = true, RichText = true }, 2.5)
	novo("UITextSizeConstraint", { MaxTextSize = 20 }, self.proximoTexto)

	-- sorte no topo
	local sorte = novo("Frame", { Name = "Sorte", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(600, 64), BackgroundTransparency = 1, Visible = false, ZIndex = 5 }, gui)
	self.sorte, self.sorteEscala = sorte, novo("UIScale", {}, sorte)
	self.raios = novo("Frame", { Name = "Raios", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 620), BackgroundTransparency = 1 }, sorte)
	self.raiosEscala = novo("UIScale", { Scale = 0 }, self.raios)
	for i = 0, RAIOS - 1 do
		local r = novo("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, if i % 2 == 0 then 26 else 12), Rotation = i * 180 / RAIOS, BorderSizePixel = 0 }, self.raios)
		novo("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) }) }, r)
	end
	local fila = novo("Frame", { Name = "Fila", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, sorte)
	novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, fila)
	trevo(fila, { Name = "Trevo", LayoutOrder = 1, Size = UDim2.fromOffset(56, 56) })
	self.numeroTexto = texto(fila, { Name = "Numero", LayoutOrder = 2, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 52 }, 4)
	self.numeroEscala = novo("UIScale", {}, self.numeroTexto)
	local palavra = texto(fila, { Name = "Palavra", LayoutOrder = 3, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 28, Text = "SORTE" }, 3)
	novo("UIPadding", { PaddingTop = UDim.new(0, 14) }, palavra)
	self.palavra = palavra

	-- frase da sorte grande e do recorde
	local function aviso(nome, tamanho, cor)
		local t = texto(gui, { Name = nome, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(800, tamanho + 10), TextSize = tamanho, TextColor3 = cor, Visible = false, ZIndex = 5 }, 3.5)
		return t, novo("UIScale", {}, t)
	end
	self.frase, self.fraseEscala = aviso("Frase", 34, BRANCO)
	self.recorde, self.recordeEscala = aviso("Recorde", 30, OURO)
	self.recorde.Text = "🏆 NOVO RECORDE!"
	-- "1 em X"
	self.chanceTexto = texto(gui, { Name = "Chance", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.215), Size = UDim2.fromOffset(900, 90), TextSize = 60, RichText = true, Visible = false, ZIndex = 6 }, 4.5)
	self.chanceEscala = novo("UIScale", {}, self.chanceTexto)

	self.trevos = {}
	for i = 1, TREVOS do
		self.trevos[i] = trevo(gui, { Name = "TrevoSolto", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 4 })
	end

	-- Uma única faixa reutilizada nas duas direções e no resumo de pouso.
	local faixa = novo("Frame", {Name="Altitude", AnchorPoint=Vector2.new(0.5,0.5),
		Position=UDim2.fromScale(0.5,0.813), Size=UDim2.fromScale(0.81,0.134),
		BackgroundColor3=Color3.fromRGB(13,16,39), BackgroundTransparency=0.09,
		Visible=false, ZIndex=7},gui)
	novo("UISizeConstraint",{MaxSize=Vector2.new(454,90)},faixa)
	novo("UICorner",{CornerRadius=UDim.new(0.21,0)},faixa)
	self.borda = novo("UIStroke",{Thickness=2,Transparency=0.12},faixa)
	self.faixa,self.zoom = faixa,novo("UIScale",{},faixa)
	self.tituloVoo = texto(faixa,{Name="Etapa",Position=UDim2.fromScale(0.05,0.09),
		Size=UDim2.fromScale(0.9,0.29),TextScaled=true},1)
	self.legendaVoo = texto(faixa,{Name="Zona",Position=UDim2.fromScale(0.04,0.445),
		Size=UDim2.fromScale(0.92,0.43),TextScaled=true},2)
	novo("UITextSizeConstraint",{MaxTextSize=19},self.tituloVoo)
	novo("UITextSizeConstraint",{MaxTextSize=31},self.legendaVoo)

	local function arrumar()
		local tela = gui.AbsoluteSize
		if tela.X < 1 or tela.Y < 1 then
			return
		end
		local base = math.min(tela.X / 1280, tela.Y / 720)
		local tarja = tela.Y * 0.09
		self.s = math.clamp(if tela.Y < 500 then math.max(base, 0.72) else base * 0.95, 0.45, 1.8)
		self.sl = math.min(self.s, tarja * 0.95 / 52) -- a sorte cabe na tarja do cinema
		-- a tela da Interface desvia do entalhe do celular; o painel acompanha a margem dela
		local segura = ui.gui
		self.margem = math.max(gui.AbsolutePosition.X + tela.X - segura.AbsolutePosition.X - segura.AbsoluteSize.X, 0) + 12
		self.topo = tarja + 10
		self.sorte.Position = UDim2.new(0.5, 0, 0, (tarja - 64 * self.sl) / 2)
		self.sorteEscala.Scale = self.sl * self.fator
		self.distanciaEscala.Scale = self.s
		self.painelEscala.Scale = self.s
		self.painel.Position = UDim2.new(1, if self.dentro then -self.margem else 340 * self.s, 0, self.topo)
		self.frase.Position = UDim2.new(0.5, 0, 0, tarja * 1.35 + 6)
		self.recorde.Position = UDim2.new(0.5, 0, 0, tarja * 1.35 + 6 + 44 * self.s)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrumar)
	ui.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrumar)
	arrumar()
	return self
end

local feitos = setmetatable({}, { __mode = "k" })
function PlacarSorte.nova(ui)
	local self = feitos[ui]
	if not self then
		self = criar(ui)
		feitos[ui] = self
	end
	self:esconder()
	return self
end

function PlacarSorte:animar(obj, info, alvo)
	local t = TweenService:Create(obj, info, alvo)
	self.vivos[obj] = t -- o tween novo toma o lugar do antigo
	t:Play()
end

function PlacarSorte:numero(n, corPalavra)
	local cor = Config.corSorte(n)
	self.numeroTexto.Text, self.numeroTexto.TextColor3 = PlacarSorte.vezes(n), cor
	self.palavra.TextColor3 = corPalavra or BRANCO
end

function PlacarSorte:mostrarPainel(sim)
	if self.dentro == sim then
		return
	end
	self.dentro = sim
	if sim then
		self.painel.Visible = true
		self.painel.Position = UDim2.new(1, 340 * self.s, 0, self.topo)
	end
	self:animar(self.painel, if sim then ENTRA else SAI, { Position = UDim2.new(1, if sim then -self.margem else 340 * self.s, 0, self.topo) })
end

function PlacarSorte:avisar(etapa,i,fixa)
	local zona = ZonasVoo.Zonas[i]
	local cor = zona.rastro:Lerp(BRANCO,0.24)
	self.borda.Color, self.tituloVoo.TextColor3 = cor,cor
	self.tituloVoo.Text,self.legendaVoo.Text = etapa,zona.nome
	self.faixa.Visible = true
	self.zoom.Scale = if self.ui.calmo then 1 else 0.7
	self:animar(self.zoom,ENTRA,{Scale=1})
	self.avisoId = (self.avisoId or 0)+1
	local id = self.avisoId
	if not fixa then
		task.delay(1.1,function()
			if self.avisoId == id then self:animar(self.zoom,SAI,{Scale=0}) end
		end)
	end
end

function PlacarSorte:resumo(pico,zona,recorde)
	local titulo = if recorde then "NOVO RECORDE" else "ALTURA MÁXIMA"
	self:avisar(titulo.."  •  "..PlacarSorte.metros(pico),zona,true)
end

function PlacarSorte:mostrarZona(i)
	self:avisar("VOCÊ ALCANÇOU",i,false)
	self.zona = i
	local z = Config.Zonas[i]
	local viva = z.cor:Lerp(BRANCO, 0.25)
	self.nomeZona.Text, self.iconeZona.Text = z.nome, z.icone
	self.corCabeca.Color = ColorSequence.new(z.cor:Lerp(BRANCO, 0.45), viva)
	self.cheio.BackgroundColor3 = z.cor:Lerp(BRANCO, 0.4)
	local prox = Config.Zonas[i + 1]
	self.proximoFundo.Visible = prox ~= nil
	if prox then
		self.proximoTexto.Text = `<font color="#ffe14f">{prox.nome}</font>  •  {PlacarSorte.metros(prox.metros)}`
	end
	if not self.ui.calmo then
		self.painelEscala.Scale = self.s * 1.18
		self:animar(self.painelEscala, ENTRA, { Scale = self.s })
	end
end

function PlacarSorte:subir(metros, zona, fator)
	local agora = os.clock()
	if self.fase ~= "subindo" then
		self:esconder()
		self.fase, self.gui.Enabled = "subindo", true
		self.antes, self.sorteVista, self.pulo = agora, nil, 0
		self.sorte.Visible, self.linha.Visible = true, true
		self.linha.BackgroundColor3, self.distancia.TextColor3 = BRANCO, BRANCO
		self.linha.Position = UDim2.fromScale(0, 0.55)
		self:animar(self.linha, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0, ALTURA_LINHA) })
		self:mostrarPainel(true)
	end
	local dt = math.clamp(agora - self.antes, 1 / 240, 0.1)
	self.antes = agora
	-- a sorte cresce junto com a altura ate o valor de verdade, com um pulinho a cada numero inteiro
	local n = Config.sorteBola(1, metros, fator)
	if n ~= self.sorteVista then
		if math.floor(n) > math.floor(self.sorteVista or n) and not self.ui.calmo then
			self.pulo = 0.16
		end
		self.sorteVista = n
		self:numero(n)
	end
	self.pulo *= math.exp(-10 * dt)
	self.numeroEscala.Scale = 1 + self.pulo
	self.distancia.Text = PlacarSorte.metros(metros)

	zona = math.clamp(zona or Config.zonaEm(metros), 1, #Config.Zonas)
	if zona ~= self.zona then
		self:mostrarZona(zona)
	end
	local prox = Config.Zonas[zona + 1]
	if prox then
		local de = Config.Zonas[zona].metros
		self.cheio.Size = UDim2.fromScale(math.clamp((metros-de)/(prox.metros-de),0,1),1)
		self.parte.Text = `{PlacarSorte.metros(metros)} / {PlacarSorte.metros(prox.metros)}`
	else
		self.cheio.Size = UDim2.fromScale(1, 1)
		self.parte.Text = PlacarSorte.metros(metros)
	end
end

function PlacarSorte:surgir(rotulo, escala, demora)
	local v = self.versao
	task.delay(demora, function()
		if v == self.versao then
			rotulo.Visible = true
			escala.Scale = self.s * (if self.ui.calmo then 1 else 2)
			self:animar(escala, ENTRA, { Scale = self.s })
		end
	end)
end

function PlacarSorte:travar(mult, recorde)
	self.fase, self.travado, self.gui.Enabled, self.sorte.Visible = "travado", true, true, true
	self.versao += 1
	local v = self.versao
	local nivel = if mult >= 50 then 4 elseif mult >= 20 then 3 elseif mult >= 10 then 2 else 1
	local cor, calmo = Config.corSorte(mult), self.ui.calmo
	self:numero(mult, cor)
	-- soco: o numero enche a tela e volta um pouco maior que antes
	self.numeroEscala.Scale = 1
	self.fator = 1.1 + nivel * 0.12
	self.sorteEscala.Scale = self.sl * self.fator * (if calmo then 1 else 1.35 + nivel * 0.3)
	self:animar(self.sorteEscala, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = self.sl * self.fator })
	self.brilho.BackgroundColor3, self.brilho.BackgroundTransparency = cor, 1 - (if calmo then 0.08 else 0.1 + nivel * 0.09)
	self:animar(self.brilho, TweenInfo.new(0.5), { BackgroundTransparency = 1 })
	if nivel >= 2 then
		self.frase.Text, self.frase.TextColor3 = FRASES[nivel], cor
		self:surgir(self.frase, self.fraseEscala, 0.12)
		if not calmo then
			for _, r in self.raios:GetChildren() do
				if r:IsA("Frame") then
					r.BackgroundColor3 = cor:Lerp(BRANCO, 0.25)
				end
			end
			self.raios.Rotation, self.raiosEscala.Scale = 0, 0.2
			self:animar(self.raios, TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rotation = 80 })
			self:animar(self.raiosEscala, ENTRA, { Scale = 0.6 + nivel * 0.2 })
			task.delay(0.6 + nivel * 0.2, function()
				if v == self.versao then
					self:animar(self.raiosEscala, SAI, { Scale = 0 })
				end
			end)
		end
	end
	if recorde then
		self:surgir(self.recorde, self.recordeEscala, 0.3)
	end
	if not calmo then
		local tela = self.tela.AbsoluteSize
		local de = UDim2.fromOffset(tela.X / 2, tela.Y * 0.07)
		local info = TweenInfo.new(0.95, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for i = 1, math.min(4 + nivel * 5, TREVOS) do
			local t = self.trevos[i]
			local lado, angulo = rng:NextNumber(26, 48) * self.s, rng:NextNumber(0.05, 0.95) * math.pi
			local longe = rng:NextNumber(0.16, 0.24 + nivel * 0.05) * tela.Y
			t.Visible, t.Position, t.ImageTransparency, t.Rotation = true, de, 0, rng:NextInteger(0, 360)
			t.Size = UDim2.fromOffset(lado, lado)
			self:animar(t, info, { Position = de + UDim2.fromOffset(math.cos(angulo) * longe * 1.7, math.sin(angulo) * longe), Rotation = rng:NextInteger(-300, 300), ImageTransparency = 1 })
		end
	end
end

function PlacarSorte:cair(metros,zona)
	if self.fase ~= "caindo" then
		self.fase, self.gui.Enabled, self.linha.Visible = "caindo", true, true
		self.linha.BackgroundColor3, self.distancia.TextColor3 = BRANCO, BRANCO
		self:mostrarPainel(false)
		self.zona = nil
		self.frase.Visible, self.recorde.Visible = false,false
	end
	zona = zona or ZonasVoo.zonaEm(metros)
	if self.zona ~= zona then
		self.zona = zona
		self:avisar(if metros < ZonasVoo.Reentrada then "REENTRADA" else "EM QUEDA",zona,true)
	end
	self.distancia.Text = PlacarSorte.metros(metros)
end

function PlacarSorte:reduzir(mult)
	self.faixa.Visible = false
	if mult then
		self:numero(mult, Config.corSorte(mult))
		self.travado = true
	end
	self.versao += 1
	self.fase, self.gui.Enabled = "pequeno", true
	self:mostrarPainel(false)
	self.linha.Visible, self.frase.Visible, self.recorde.Visible = false, false, false
	self.sorte.Visible = self.travado == true
	self.fator, self.numeroEscala.Scale = 0.85, 1
	self:animar(self.sorteEscala, TweenInfo.new(0.3), { Scale = self.sl * self.fator })
	self:animar(self.raiosEscala, TweenInfo.new(0.2), { Scale = 0 })
end

-- "1 em X" grande no alto. tamanho de 0 (comum) a 1 (secreto)
function PlacarSorte:chance(n, cor, tamanho)
	self.gui.Enabled, self.chanceTexto.Visible = true, true
	self.chanceTexto.Text = `1 em <font color="#{cor:ToHex()}">{(Config.textoUmEm(n):gsub("^1 em ", ""))}</font>`
	tamanho = math.clamp(tamanho, 0, 1)
	local e = self.s * (0.95 + 0.75 * tamanho)
	self.chanceEscala.Scale = e * (if self.ui.calmo then 1.06 else 1.45 + 0.25 * tamanho)
	self:animar(self.chanceEscala, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = e })
end
function PlacarSorte:fimChance()
	self.chanceTexto.Visible = false
end

-- escurece o mundo atras da silhueta
local filtro
function PlacarSorte:escuro(sim)
	self.versaoEscuro += 1
	self.cantos.Visible = sim
	if not filtro then
		if not sim then
			return
		end
		filtro = novo("ColorCorrectionEffect", { Name = "SilhuetaChute", Enabled = false }, Lighting)
	end
	if not sim then
		filtro.Enabled = false
		return
	end
	self.gui.Enabled, filtro.Enabled, filtro.TintColor = true, true, BRANCO
	self:animar(filtro, TweenInfo.new(0.2), { TintColor = Color3.fromRGB(105, 108, 135) })
	-- se algo der errado na revelacao, a tela nao fica escura para sempre
	local v = self.versaoEscuro
	task.delay(12, function()
		if v == self.versaoEscuro then
			self:escuro(false)
			self:fimChance()
		end
	end)
end

function PlacarSorte:esconder()
	self.avisoId = (self.avisoId or 0)+1
	self.faixa.Visible = false
	self.versao += 1
	for _, t in self.vivos do
		t:Cancel()
	end
	table.clear(self.vivos)
	self:escuro(false)
	self.fase, self.travado, self.zona, self.dentro, self.fator = nil, false, nil, false, 1
	for _, o in { self.sorte, self.linha, self.painel, self.frase, self.recorde, self.chanceTexto } do
		o.Visible = false
	end
	for _, t in self.trevos do
		t.Visible = false
	end
	self.sorteEscala.Scale, self.painelEscala.Scale, self.numeroEscala.Scale, self.raiosEscala.Scale = self.sl, self.s, 1, 0
	self.brilho.BackgroundTransparency = 1
	self.gui.Enabled = false
end

return PlacarSorte
