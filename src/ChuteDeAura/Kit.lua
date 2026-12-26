-- Pecas do HUD Kit da UIverse (icones de @gvesster), adaptadas ao jogo. Todas as telas desenham com isto.
-- Uso livre em jogos; nao revender nem extrair os icones. Um laco so move tudo o que gira, cai ou flutua.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Kit = {}
local rgb = Color3.fromRGB
local BRANCO, PRETO, MEIO = Color3.new(1, 1, 1), Color3.new(), Vector2.new(0.5, 0.5)
local CONTORNO = rgb(12, 12, 30)
local STUDS, FOLHA = "rbxassetid://6927295847", "rbxassetid://80802791043649" -- folha de 8 x 8 icones de 128 px
local RAIOS, LISTRAS, CORPO = "rbxassetid://131090264316783", "rbxassetid://107162305967952", "rbxassetid://112234904981076"
Kit.FONTE = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
Kit.CONTORNO = CONTORNO
Kit.calmo = GuiService.ReducedMotionEnabled -- a Interface atualiza pelo ajuste "Confete e claroes"

Kit.CORES = {
	vermelho = { rgb(255, 110, 110), rgb(200, 20, 30) }, verde = { rgb(150, 255, 110), rgb(30, 175, 60) }, limao = { rgb(220, 255, 90), rgb(90, 200, 40) },
	azul = { rgb(104, 218, 255), rgb(20, 90, 210) }, roxo = { rgb(200, 150, 255), rgb(110, 40, 200) }, dourado = { rgb(255, 240, 150), rgb(255, 160, 0) },
	laranja = { rgb(255, 190, 120), rgb(225, 95, 35) }, rosa = { rgb(255, 140, 230), rgb(200, 30, 150) }, cinza = { rgb(200, 205, 215), rgb(110, 115, 130) },
	aco = { rgb(150, 175, 230), rgb(60, 80, 150) }, escuro = { rgb(56, 58, 70), rgb(30, 31, 38) }, carta = { rgb(70, 73, 88), rgb(40, 42, 52) },
}
-- posicao na folha, contando a partir de 0
Kit.ICONES = {
	presente = 0, renascer = 1, livro = 2, mochila = 3, roleta = 4, calendario = 5, engrenagem = 6, mapa = 7, pocaoRoxa = 8, pocaoVerde = 9, pocaoLaranja = 10,
	estrela = 11, coroa = 12, ima = 13, moeda = 14, ouro = 15, espada = 16, gema = 17, cadeado = 18, interrogacao = 19, trevo = 20, cristal = 21, bomba = 22, fogo = 23,
	arcoiris = 24, vulcao = 25, caixa = 26, troca = 28, subir = 29, sacola = 30, casa = 31, bandeira = 32, trofeu = 33, rosto = 34, chave = 35, certo = 36, errado = 37,
	mais = 38, lupa = 39, ovo = 40, ovoGelo = 43, ovoDragao = 46, ovoLendario = 50, ovoSecreto = 53, fechar = 56,
}

local girando, raiando, caindo, flutuando, passadas = {}, {}, {}, {}, {}

-- basico -------------------------------------------------------------
local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end
local function canto(pai, raio)
	return novo("UICorner", { CornerRadius = UDim.new(0, raio) }, pai)
end
local function borda(pai, grossura, cor)
	return novo("UIStroke", { Color = cor or CONTORNO, Thickness = grossura, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pai)
end
local function degrade(pai, a, b)
	return novo("UIGradient", { Rotation = 90, Color = ColorSequence.new(a, b) }, pai)
end
local function ir(o, tempo, alvo, estilo, direcao)
	local t = TweenService:Create(o, TweenInfo.new(tempo, estilo or Enum.EasingStyle.Quad, direcao or Enum.EasingDirection.Out), alvo)
	t:Play()
	return t
end
Kit.novo, Kit.canto, Kit.borda, Kit.ir = novo, canto, borda, ir

function Kit.texto(pai, props)
	local t = novo("TextLabel", { BackgroundTransparency = 1, FontFace = Kit.FONTE, TextColor3 = BRANCO, TextSize = 22, Size = UDim2.fromScale(1, 1), Text = "" }, pai)
	for k, v in props do
		t[k] = v
	end
	novo("UIStroke", { Color = CONTORNO, Thickness = if t.TextSize >= 28 then 3.5 elseif t.TextSize >= 16 then 2.5 else 1.8, LineJoinMode = Enum.LineJoinMode.Round }, t)
	return t
end
local texto = Kit.texto

function Kit.icone(pai, nome, props)
	local i = Kit.ICONES[nome] or Kit.ICONES.interrogacao
	local im = novo("ImageLabel", {
		Name = "Icone", BackgroundTransparency = 1, Image = FOLHA, ScaleType = Enum.ScaleType.Fit,
		ImageRectOffset = Vector2.new(i % 8 * 128, i // 8 * 128), ImageRectSize = Vector2.new(128, 128),
	}, pai)
	for k, v in props do
		im[k] = v
	end
	return im
end

-- movimento ------------------------------------------------------------
-- anel claro por dentro do contorno, com a cor girando
function Kit.anel(pai, cor, grossura)
	local r = novo("Frame", { Name = "Anel", BackgroundTransparency = 1, AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -grossura * 2, 1, -grossura * 2) }, pai)
	local c = pai:FindFirstChildOfClass("UICorner")
	canto(r, math.max((if c then c.CornerRadius.Offset else 8) - grossura, 0))
	local g = novo("UIGradient", { Rotation = math.random(0, 359), Color = ColorSequence.new(cor:Lerp(BRANCO, 0.55), BRANCO) }, borda(r, grossura, BRANCO))
	girando[g] = { peca = pai }
	return g
end
-- raios de luz girando devagar atras de um icone
function Kit.raios(pai, tamanho, pos, cor)
	local r = novo("ImageLabel", {
		Name = "Raios", BackgroundTransparency = 1, Image = RAIOS, ImageTransparency = 0.45, ImageColor3 = cor or BRANCO, Size = UDim2.fromOffset(tamanho, tamanho),
		AnchorPoint = MEIO, Position = pos, Rotation = math.random(0, 359),
	}, pai)
	raiando[r] = { peca = r }
	return r
end
function Kit.flutuar(im)
	flutuando[im] = { peca = im, base = im.Position, fase = math.random() * math.pi * 2 }
	return im
end
-- faixa de luz atravessando uma peca (sem CanvasGroup, que pesa no celular)
local function luz(pai, forca)
	local f = novo("Frame", { Name = "Luz", BackgroundColor3 = BRANCO, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, pai)
	local c = pai:FindFirstChildOfClass("UICorner")
	if c then
		canto(f, c.CornerRadius.Offset)
	end
	return novo("UIGradient", {
		Rotation = 20, Offset = Vector2.new(-1, 0),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, forca), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }),
	}, f)
end
local function passar(g, tempo)
	if not Kit.calmo then
		g.Offset = Vector2.new(-1, 0)
		ir(g, tempo, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Linear)
	end
end

-- um clique solta copias do icone para todos os lados. Kit.camada e um Frame da tela principal
function Kit.estourar(de, nome, quantos)
	local camada = Kit.camada
	if Kit.calmo or not camada then
		return
	end
	local c = de.AbsolutePosition + de.AbsoluteSize / 2 - camada.AbsolutePosition
	for i = 1, quantos do
		local a, longe, t = math.pi * 2 * i / quantos + math.random() * 0.4, math.random(55, 100), math.random(18, 26)
		local vida = math.random(55, 80) / 100
		local im = Kit.icone(camada, nome, { AnchorPoint = MEIO, Position = UDim2.fromOffset(c.X, c.Y), Size = UDim2.fromOffset(t, t) })
		ir(im, vida, { Position = UDim2.fromOffset(c.X + math.cos(a) * longe, c.Y + math.sin(a) * longe), Rotation = math.random(-200, 200), Size = UDim2.fromOffset(t * 0.45, t * 0.45), ImageTransparency = 1 })
		task.delay(vida, im.Destroy, im)
	end
end

-- cresce com o mouse ou a selecao do controle, inclina o icone e afunda no clique
function Kit.animar(b, alvo, im, brilho)
	local e = novo("UIScale", {}, alvo or b)
	local giro = if im then im.Rotation else 0
	local function foco(sim, escala)
		ir(e, 0.18, { Scale = if sim then escala else 1 })
		if im then
			ir(im, 0.18, { Rotation = if sim then giro - 10 else giro })
		end
		if sim and brilho then
			passar(brilho, 0.45)
		end
	end
	b.MouseEnter:Connect(function() foco(true, 1.07) end)
	b.MouseLeave:Connect(function() foco(false) end)
	b.SelectionGained:Connect(function() foco(true, 1.1) end)
	b.SelectionLost:Connect(function() foco(false) end)
	b.MouseButton1Down:Connect(function() ir(e, 0.08, { Scale = 0.92 }) end)
	b.MouseButton1Up:Connect(function() ir(e, 0.12, { Scale = 1 }) end)
end

-- pecas prontas ----------------------------------------------------------
-- placa de studs com degrade, contorno e (opcional) anel. op = { studs, ladrilho, borda, raio, anel, classe }
function Kit.placa(pai, cores, props, op)
	op = op or {}
	local p = novo(op.classe or "ImageLabel", {
		Image = STUDS, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(op.ladrilho or 36, op.ladrilho or 36), ImageTransparency = op.studs or 0.62,
		BackgroundColor3 = BRANCO, BorderSizePixel = 0,
	}, pai)
	for k, v in props do
		p[k] = v
	end
	local g = degrade(p, cores[1], cores[2])
	canto(p, op.raio or 8)
	borda(p, op.borda or 3.5)
	if op.anel then
		Kit.anel(p, cores[2], op.anel)
	end
	return p, g
end

-- Botao 3D. Quem usa muda Text e BackgroundColor3 direto no botao; como ele e invisivel, copiamos os dois para a face.
function Kit.botao(pai, props, cor, tamanhoTexto)
	tamanhoTexto = tamanhoTexto or props.TextSize or 22
	local b = novo("TextButton", { AutoButtonColor = false, BackgroundTransparency = 1, TextTransparency = 1, BackgroundColor3 = cor }, pai)
	for k, v in props do
		b[k] = v
	end
	local corpo = novo("Frame", { Name = "Corpo", AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, b)
	canto(corpo, 9)
	borda(corpo, 3.5)
	local face = novo("ImageLabel", {
		Name = "Face", Image = STUDS, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(32, 32), ImageTransparency = 0.5, BackgroundColor3 = BRANCO, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, -5),
	}, corpo)
	canto(face, 9)
	local fundo = degrade(face, cor, cor)
	local anel, brilho = Kit.anel(face, cor, 2), luz(face, 0.35)
	local rotulo = texto(face, { Name = "Rotulo", TextSize = tamanhoTexto, TextWrapped = true })
	local function copiar()
		local c = b.BackgroundColor3
		corpo.BackgroundColor3 = c:Lerp(PRETO, 0.5)
		fundo.Color = ColorSequence.new(c:Lerp(BRANCO, 0.45), c)
		anel.Color = ColorSequence.new(c:Lerp(BRANCO, 0.55), BRANCO)
		rotulo.Text = b.Text
	end
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(copiar)
	b:GetPropertyChangedSignal("Text"):Connect(copiar)
	copiar()
	Kit.animar(b, corpo, nil, brilho)
	return b, rotulo, face
end

-- botao com icone a esquerda do texto (abas do topo)
function Kit.botaoIcone(pai, props, cor, letra, nomeIcone)
	local b, rotulo, face = Kit.botao(pai, props, cor, letra)
	local lado = b.Size.Y.Offset * 0.72
	Kit.icone(face, nomeIcone, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(lado, lado) })
	rotulo.Position, rotulo.Size = UDim2.fromOffset(lado + 8, 0), UDim2.new(1, -lado - 14, 1, 0)
	b.Activated:Connect(function() Kit.estourar(b, nomeIcone, 8) end)
	return b
end

-- Bloco colorido do menu, com o icone caindo no fundo. Devolve botao, corpo (tem o rotulo "Nome"), face e icone.
function Kit.ladrilho(pai, cores, props, nomeIcone, rotulo, op)
	op = op or {}
	local b = novo("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1 }, pai)
	for k, v in props do
		b[k] = v
	end
	local corpo = novo("Frame", { Name = "Corpo", AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = cores[2]:Lerp(PRETO, 0.55), BorderSizePixel = 0 }, b)
	canto(corpo, 11)
	borda(corpo, 4)
	local face = novo("ImageLabel", {
		Name = "Face", Image = STUDS, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(50, 50), ImageTransparency = 0.46, BackgroundColor3 = BRANCO, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, -7),
	}, corpo)
	canto(face, 11)
	degrade(face, cores[1], cores[2])
	local queda = novo("Frame", { Name = "Queda", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ClipsDescendants = true }, face)
	for _ = 1, op.quantos or 5 do
		local t = math.random(12, 20)
		local im = Kit.icone(queda, nomeIcone, { AnchorPoint = MEIO, ImageTransparency = 0.65, Size = UDim2.fromOffset(t, t), Position = UDim2.fromScale(math.random(), math.random()) })
		caindo[im] = { peca = queda, x = math.random(), fase = math.random(), ritmo = math.random(20, 32) / 100 }
	end
	Kit.anel(face, cores[2], 3)
	local im = Kit.icone(face, nomeIcone, { AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, if rotulo then 0.42 else 0.5), Size = UDim2.fromScale(0.68, 0.68) })
	if op.imagem then
		im.Image, im.ImageRectSize, im.ImageRectOffset = op.imagem, Vector2.zero, Vector2.zero
	end
	texto(corpo, { Name = "Nome", Text = rotulo or "", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, op.descer or -9), Size = UDim2.new(1, 0, 0, 22), TextSize = op.letra or 17, ZIndex = 3 })
	Kit.animar(b, corpo, im, luz(face, 0.35))
	b.Activated:Connect(function() Kit.estourar(b, nomeIcone, 10) end)
	return b, corpo, face, im
end

-- etiqueta torta ("OP!", "NOVO") e bolinha de aviso
function Kit.etiqueta(pai, msg, props, cores)
	local t = Kit.placa(pai, cores or Kit.CORES.vermelho, props, { studs = 0.75, borda = 2.5, raio = 7 })
	texto(t, { Text = msg, TextSize = 14 })
	return t
end

-- "- TITULO -" entre os cartoes
function Kit.secao(pai, ordem, msg)
	return texto(pai, { Name = "Secao", LayoutOrder = ordem, Text = "- " .. msg .. " -", TextSize = 22, Size = UDim2.new(1, 0, 0, 30) })
end

function Kit.barra(pai, props, cores)
	local trilho = novo("Frame", { Name = "Barra", BackgroundColor3 = rgb(20, 20, 28), BorderSizePixel = 0 }, pai)
	for k, v in props do
		trilho[k] = v
	end
	canto(trilho, 7)
	borda(trilho, 2.5)
	local cheio = novo("Frame", { BackgroundColor3 = BRANCO, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, trilho)
	canto(cheio, 7)
	degrade(cheio, cores[1], cores[2])
	return cheio, texto(trilho, { TextSize = 16, ZIndex = 3 })
end

-- veste um Frame comum com a cara de cartao do kit
function Kit.vestir(f, cores, grossura)
	f.BackgroundColor3 = BRANCO
	f.BackgroundTransparency = 0
	f.BorderSizePixel = 0
	degrade(f, cores[1], cores[2])
	canto(f, 9)
	borda(f, grossura or 3)
	novo("ImageLabel", { Name = "Studs", BackgroundTransparency = 1, Image = STUDS, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(36, 36), ImageTransparency = 0.85, Size = UDim2.fromScale(1, 1), ZIndex = 0 }, f)
end

-- Janela: corpo escuro ladrilhado, faixa colorida com listras, titulo com sombra e X. Devolve corpo, topo, titulo, fechar.
function Kit.moldura(f, titulo, nomeIcone, cores)
	local corpo = novo("ImageLabel", {
		Name = "Fundo", Active = true, AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Image = CORPO, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(75, 75),
		ImageTransparency = 0.75, BackgroundColor3 = rgb(50, 50, 65), BorderSizePixel = 0,
	}, f)
	canto(corpo, 11)
	borda(corpo, 5)
	local dentro = novo("Frame", { Name = "Fio", BackgroundTransparency = 1, AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8) }, corpo)
	canto(dentro, 8)
	borda(dentro, 3, rgb(82, 82, 107))
	local topo = Kit.placa(corpo, cores, { Name = "Topo", Size = UDim2.new(1, 0, 0, 68) }, { studs = 0.5, ladrilho = 52, borda = 4.5, anel = 3.5, raio = 11 })
	novo("ImageLabel", { Name = "Listras", BackgroundTransparency = 1, Image = LISTRAS, AnchorPoint = MEIO, Position = UDim2.fromScale(0.6, 0.5), Size = UDim2.new(0.44, 0, 1, -8) }, topo)
	table.insert(passadas, { peca = topo, g = luz(topo, 0.7), tempo = 0.9 })
	Kit.icone(topo, nomeIcone, { AnchorPoint = MEIO, Position = UDim2.fromOffset(44, 33), Size = UDim2.fromOffset(60, 60), Rotation = -8 })
	local sombra = texto(topo, { Name = "Sombra", TextColor3 = PRETO, TextXAlignment = Enum.TextXAlignment.Left })
	local t = texto(topo, { Name = "Titulo", Position = UDim2.fromOffset(84, 0), Size = UDim2.new(1, -170, 1, 0), TextSize = 32, Text = titulo, TextXAlignment = Enum.TextXAlignment.Left })
	local function copiar()
		sombra.Text, sombra.TextSize, sombra.Size, sombra.Position = t.Text, t.TextSize, t.Size, t.Position + UDim2.fromOffset(0, 4)
	end
	for _, nome in { "Text", "TextSize", "Size", "Position" } do
		t:GetPropertyChangedSignal(nome):Connect(copiar)
	end
	copiar()
	local fechar, rotulo, face = Kit.botao(topo, { Name = "Fechar", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(56, 52) }, rgb(225, 25, 60), 24)
	rotulo.Visible = false
	Kit.icone(face, "fechar", { AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(32, 32) })
	local pulo = novo("UIScale", { Name = "Pulo" }, corpo)
	f:GetPropertyChangedSignal("Visible"):Connect(function()
		if f.Visible and not Kit.calmo then
			pulo.Scale = 0.6
			ir(pulo, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		else
			pulo.Scale = 1
		end
	end)
	return corpo, topo, t, fechar
end

-- os cartoes de uma lista entram um atras do outro quando a janela abre
function Kit.entrar(lista)
	if Kit.calmo then
		return
	end
	local n = 0
	for _, f in lista:GetChildren() do
		if f:IsA("GuiObject") and n < 14 then
			n += 1
			local e = f:FindFirstChild("Entrada") or novo("UIScale", { Name = "Entrada" }, f)
			e.Scale = 0.75
			task.delay(n * 0.03, function() ir(e, 0.25, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
	end
end

-- avisos: icone + texto grosso, sem fundo, empilhados no alto ---------------------
local pilha = nil
local PALAVRAS = {
	{ "troca", "troca" }, { "missão", "trofeu" }, { "missões", "trofeu" }, { "código", "presente" }, { "prêmio", "presente" }, { "sorte", "trevo" }, { "chuteira", "subir" },
	{ "correr", "subir" }, { "velocidade", "subir" }, { "abert", "chave" }, { "abra", "cadeado" }, { "cristais", "cristal" }, { "aura", "estrela" }, { "faltam", "moeda" }, { "moeda", "moeda" }, { "treine", "fogo" },
	{ "poder", "fogo" }, { "craque", "livro" }, { "tirou", "livro" },
}
function Kit.pilhaDeAvisos(area)
	pilha = area
	novo("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, area)
end
local ordemAviso = 0
function Kit.avisar(msg, cor, tempo)
	if not pilha or not msg or msg == "" then
		return
	end
	tempo = tempo or 3
	local vivos = {}
	for _, a in pilha:GetChildren() do
		if a:IsA("Frame") then
			if a:GetAttribute("Msg") == msg then -- a mesma frase so pula de novo
				a:SetAttribute("Ate", os.clock() + tempo)
				a.Pulo.Scale = 1.15
				ir(a.Pulo, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
				return
			end
			table.insert(vivos, a)
		end
	end
	table.sort(vivos, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
	if #vivos >= 3 then
		vivos[1]:Destroy()
	end
	ordemAviso += 1
	local minusculo, nome = string.lower(msg), "estrela"
	for _, p in PALAVRAS do
		if string.find(minusculo, p[1], 1, true) then
			nome = p[2]
			break
		end
	end
	local longo = utf8.len(msg) or #msg
	local a = novo("Frame", { Name = "Aviso", LayoutOrder = ordemAviso, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 46) }, pilha)
	novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, a)
	Kit.icone(a, nome, { Size = UDim2.fromOffset(46, 46), LayoutOrder = 1 })
	local t = texto(a, { Text = msg, TextSize = if longo > 40 then 22 else 28, TextColor3 = cor or rgb(255, 225, 90), LayoutOrder = 2, Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, TextXAlignment = Enum.TextXAlignment.Left })
	if longo > 48 then
		t.Size, t.AutomaticSize, t.TextWrapped = UDim2.fromOffset(620, 0), Enum.AutomaticSize.Y, true
	end
	local pulo = novo("UIScale", { Name = "Pulo", Scale = 0.4 }, a)
	ir(pulo, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	a:SetAttribute("Msg", msg)
	a:SetAttribute("Ate", os.clock() + tempo)
	task.spawn(function()
		while a.Parent and os.clock() < a:GetAttribute("Ate") do
			task.wait(0.1)
		end
		if a.Parent then
			a:SetAttribute("Msg", nil)
			ir(pulo, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			task.wait(0.2)
			a:Destroy()
		end
	end)
end

-- cortina de quadrados: cobre a tela, chama noMeio e abre de novo
local cobrindo = false
function Kit.cortina(noMeio)
	if cobrindo then
		return
	elseif Kit.calmo then
		noMeio()
		return
	end
	cobrindo = true
	local g = novo("ScreenGui", { Name = "Cortina", DisplayOrder = 50, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false }, Players.LocalPlayer.PlayerGui)
	local tela = g.AbsoluteSize
	local lado = math.max(tela.X / 14, 60)
	local colunas, linhas = math.ceil(tela.X / lado), math.ceil(tela.Y / lado)
	local quadros = {}
	for x = 0, colunas - 1 do
		for y = 0, linhas - 1 do
			local f = novo("Frame", { BackgroundColor3 = rgb(18, 18, 26), BorderSizePixel = 0, AnchorPoint = MEIO, Rotation = 45, Position = UDim2.fromOffset((x + 0.5) * lado, (y + 0.5) * lado), Size = UDim2.new() }, g)
			table.insert(quadros, { f, (x + y) * 0.018 })
		end
	end
	local function mover(tamanho, giro)
		for _, q in quadros do
			task.delay(q[2], ir, q[1], 0.2, { Size = tamanho, Rotation = giro })
		end
		task.wait((colunas + linhas) * 0.018 + 0.22)
	end
	mover(UDim2.fromOffset(lado * 1.45, lado * 1.45), 0)
	local ok, erro = pcall(noMeio)
	task.wait(0.25)
	mover(UDim2.new(), 45)
	g:Destroy()
	cobrindo = false
	if not ok then
		warn("[Kit] cortina: " .. tostring(erro))
	end
end

-- fundo desfocado enquanto alguma janela esta aberta; "quem" evita que uma tela apague o pedido da outra
local desfoque = novo("BlurEffect", { Name = "TelaDesfoque", Size = 0 }, game:GetService("Lighting"))
local pedidos = {}
function Kit.desfocar(quem, sim)
	sim = sim or nil
	if pedidos[quem] ~= sim then
		pedidos[quem] = sim
		ir(desfoque, 0.25, { Size = if next(pedidos) ~= nil then 14 else 0 })
	end
end

-- o que esta em janela fechada nao se mexe: a conferencia roda 4 vezes por segundo, nao a cada quadro
local function naTela(o)
	while o and o:IsA("GuiObject") do
		if not o.Visible then
			return false
		end
		o = o.Parent
	end
	return o ~= nil and (not o:IsA("LayerCollector") or o.Enabled)
end
local relogio = 1
RunService.RenderStepped:Connect(function(dt)
	relogio += dt
	if relogio > 0.25 then
		relogio = 0
		for _, grupo in { girando, raiando, caindo, flutuando } do
			for o, f in grupo do
				if o.Parent then
					f.ve = naTela(f.peca)
				else
					grupo[o] = nil
				end
			end
		end
	end
	for g, f in girando do
		if f.ve then
			g.Rotation = (g.Rotation + dt * 70) % 360
		end
	end
	for r, f in raiando do
		if f.ve then
			r.Rotation = (r.Rotation + dt * 25) % 360
		end
	end
	if Kit.calmo then
		return
	end
	local agora = os.clock()
	for im, f in flutuando do
		if f.ve then
			im.Position = f.base + UDim2.fromScale(0, math.sin(agora * 2 + f.fase) * 0.03)
		end
	end
	for im, f in caindo do
		if f.ve then
			f.fase = (f.fase + dt * f.ritmo) % 1
			im.Position = UDim2.fromScale(f.x, f.fase * 1.4 - 0.2)
		end
	end
end)
task.spawn(function()
	while true do
		task.wait(2.8)
		for i = #passadas, 1, -1 do
			local p = passadas[i]
			if p.peca.Parent then
				passar(p.g, p.tempo)
			else
				table.remove(passadas, i)
			end
		end
	end
end)

return Kit
