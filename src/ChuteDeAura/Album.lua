-- Album de craques: filtros por raridade, grade que so cria as cartas visiveis e ficha do craque escolhido.
-- Quem chama e a Interface, que empresta as pecas de desenho dela (tabela P).
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Config = require(script.Parent.Config)
local Modelos = require(script.Parent.Modelos)

local Album = {}

-- medidas no desenho; a escala da janela multiplica tudo
local VAO = 10
local FILTROS = 206 -- largura da coluna de filtros
local RODAPE = 44 -- faixa com as chances
local ALTURA_CARTA = 164
local TOPO = 76
local MODELOS_GUARDADOS = 30 -- modelos fora da tela que ficam prontos para voltar
local MODELOS_POR_QUADRO = 2
local VER = { "VER: TODOS", "VER: TENHO", "VER: FALTAM" }
local BRANCO, PRETO = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local VERDE, CINZA = Color3.fromRGB(40, 185, 75), Color3.fromRGB(95, 100, 125)
local MEIO = Vector3.new(0, 2.25, 0) -- meio do craque, que tem 4,4 de altura

-- a camera da a volta no craque: muito mais barato que girar as pecas
local function mirar(foto, camera, angulo, distancia, meio)
	meio = meio or MEIO
	local giro = CFrame.Angles(0, angulo, 0)
	camera.CFrame = CFrame.lookAt(meio + giro * Vector3.new(0.28, 0.12, -1).Unit * distancia, meio)
	foto.LightDirection = giro * Vector3.new(0.5, -1, 1)
end

-- corpo = fundo da janela, topo = barra do titulo, aoNovo(tem) = liga o selo NOVO do botao
-- nas cartas os bonecos aparecem do peito para cima: o rosto e a graca da parodia
local function enquadrar(item)
	if item and item.c.visual then
		return 6.6, Vector3.new(0, 3.85 * (item.c.visual.t or 1), 0)
	end
	return 9.4, MEIO
end

function Album.criar(P, corpo, topo, ui, aoNovo)
	local novo, texto, canto, borda, placa, botao = P.novo, P.texto, P.canto, P.borda, P.placa, P.botao
	local function ajustarLetra(t, maximo, minimo) -- encolhe a letra so quando o nome e comprido
		t.TextScaled, t.TextWrapped = true, true
		novo("UITextSizeConstraint", { MaxTextSize = maximo, MinTextSize = minimo or 10 }, t)
		return t
	end
	local function fotoEm(pai, props)
		local v = novo("ViewportFrame", { Name = "Foto", BackgroundTransparency = 1, Ambient = Color3.fromRGB(175, 175, 190), LightColor = BRANCO }, pai)
		for k, valor in props do
			v[k] = valor
		end
		local camera = novo("Camera", { FieldOfView = 30 }, v)
		v.CurrentCamera = camera
		return v, camera
	end

	-- dados: um item por craque, do mais comum ao mais raro ------------------
	local itens, porId = {}, {}
	for i, c in Config.Craques do
		local item = { c = c, r = Config.Raridades[c.raridade], lugar = i, q = 0, equipado = false, novo = false }
		table.insert(itens, item)
		porId[c.id] = item
	end
	table.sort(itens, function(a, b)
		if a.r.ordem ~= b.r.ordem then
			return a.r.ordem < b.r.ordem
		end
		return a.lugar < b.lugar
	end)

	local aberto, curto, estreito = false, false, false
	local filtro, posse = nil, 1 -- raridade escolhida e item de VER
	local lista = itens -- craques que passam no filtro
	local escolhido = nil
	local colunas, largura, alturaGrade = 1, ALTURA_CARTA, 100
	local tamanho = Vector2.new(1000, 500)
	local arrumar, desenhar, filtrar, escolher

	-- barra da colecao no titulo ---------------------------------------------
	local trilho = novo("Frame", { Name = "Progresso", Position = UDim2.fromOffset(100, 42), Size = UDim2.new(1, -190, 0, 14), BackgroundColor3 = P.contorno }, topo)
	canto(trilho, 7)
	borda(trilho, 2)
	local cheio = novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(255, 215, 70), BorderSizePixel = 0 }, trilho)
	canto(cheio, 7)
	local parteTexto = texto(trilho, { Position = UDim2.fromOffset(0, -2), Size = UDim2.new(1, 0, 1, 4), TextSize = 14 })

	local area = novo("Frame", { Name = "Album", Position = UDim2.fromOffset(14, TOPO), Size = UDim2.new(1, -28, 1, -TOPO - 10), BackgroundTransparency = 1 }, corpo)

	-- filtros ----------------------------------------------------------------
	local coluna = novo("Frame", { Name = "Filtros", BackgroundTransparency = 1 }, area)
	local gradeFiltros = novo("UIGridLayout", { CellPadding = UDim2.fromOffset(6, 5), SortOrder = Enum.SortOrder.LayoutOrder }, coluna)
	local abas = {}
	local function aba(ordem, nome, cor)
		local b, rotulo, face = botao(coluna, { Name = "Filtro" .. ordem, LayoutOrder = ordem }, cor, 17)
		rotulo.Visible = false
		local a = { b = b, cor = cor }
		a.nome = ajustarLetra(texto(face, { Name = "Nome", Text = nome, TextSize = 17 }), 17)
		a.conta = texto(face, { Name = "Conta", TextSize = 16 })
		return a
	end
	for i, id in { "Todos", table.unpack(Config.OrdemRaridades) } do
		local r = Config.Raridades[id]
		local a = aba(i, if r then r.nome else "TODOS", if r then r.cor:Lerp(PRETO, 0.2) else Color3.fromRGB(120, 60, 215))
		a.id = if r then id else nil
		a.b.Activated:Connect(function()
			filtro = a.id
			filtrar(true)
		end)
		table.insert(abas, a)
	end
	local botaoVer = botao(coluna, { Name = "Ver", LayoutOrder = 9, Text = VER[1] }, Color3.fromRGB(30, 140, 225), 17)
	botaoVer.Activated:Connect(function()
		posse = posse % #VER + 1
		botaoVer.Text = VER[posse]
		filtrar(true)
	end)

	-- chances: sempre na tela ------------------------------------------------
	ui.chances = ajustarLetra(texto(area, { Name = "Chances", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), TextSize = 17, RichText = true }), 17, 9)

	-- grade ------------------------------------------------------------------
	local grade = novo("ScrollingFrame", {
		Name = "Grade", BackgroundTransparency = 1, BorderSizePixel = 0, Selectable = false, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8, ScrollBarImageColor3 = BRANCO, CanvasSize = UDim2.new(),
	}, area)
	local vazio = texto(area, { Name = "Vazio", TextSize = 22, TextWrapped = true, Visible = false })

	-- modelos prontos esperam aqui; o mais antigo sai quando enche
	local guardados, fila = {}, {}
	local function guardar(id, modelo)
		modelo.Parent = nil
		guardados[id] = modelo
		table.insert(fila, id)
		if #fila > MODELOS_GUARDADOS then
			local velho = table.remove(fila, 1)
			guardados[velho]:Destroy()
			guardados[velho] = nil
		end
	end
	local function pegarModelo(id)
		local modelo = guardados[id]
		if modelo then
			guardados[id] = nil
			table.remove(fila, table.find(fila, id))
			return modelo
		end
		return Modelos.craque(id, 1)
	end

	local usadas, livres = {}, {} -- cartas em uso, pela posicao na lista, e cartas sobrando
	local emFoco = nil -- carta com o mouse ou o controle em cima: so ela gira
	local function criarCarta()
		local p = { giro = 0 }
		local b, fundo = placa(grade, { BRANCO, BRANCO }, { Name = "Carta", AutoButtonColor = false }, 0.75, "ImageButton")
		p.b, p.fundo = b, fundo
		canto(b, 12)
		p.traco = borda(b, 4)
		p.foto, p.camera = fotoEm(b, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 1, -62) })
		mirar(p.foto, p.camera, 0, enquadrar(p.item))
		p.quantos = texto(b, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(54, 26), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right })
		p.selo = novo("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(84, 24), Visible = false, ZIndex = 2 }, b)
		canto(p.selo, 8)
		borda(p.selo, 2)
		p.seloTexto = texto(p.selo, { TextSize = 14 })
		p.nome = ajustarLetra(texto(b, { Position = UDim2.new(0, 5, 1, -56), Size = UDim2.new(1, -10, 0, 28), TextSize = 18 }), 18)
		p.raridade = texto(b, { Position = UDim2.new(0, 4, 1, -29), Size = UDim2.new(1, -8, 0, 22), TextSize = 15 })
		P.animar(b)
		b.Activated:Connect(function() escolher(p.item) end)
		local function focar() emFoco = p end
		local function largar()
			if emFoco == p then
				emFoco = nil
			end
		end
		b.MouseEnter:Connect(focar)
		b.SelectionGained:Connect(focar)
		b.MouseLeave:Connect(largar)
		b.SelectionLost:Connect(largar)
		return p
	end

	local function pintar(p)
		local item = p.item
		local cor, tem = item.r.cor, item.q > 0
		if p ~= emFoco then
			mirar(p.foto, p.camera, 0, enquadrar(item))
		end
		p.nome.Text = if tem then item.c.nome else "???"
		p.raridade.Text, p.raridade.TextColor3 = item.r.nome, cor:Lerp(BRANCO, 0.25)
		p.quantos.Text = if item.q > 1 then `x{item.q}` else ""
		p.selo.Visible = item.equipado or item.novo
		p.seloTexto.Text = if item.equipado then "EM CAMPO" else "NOVO!"
		p.selo.BackgroundColor3 = if item.equipado then VERDE else Color3.fromRGB(255, 60, 75)
		p.traco.Color = if item == escolhido then BRANCO elseif item.equipado then Color3.fromRGB(60, 225, 110) else P.contorno
		p.foto.ImageColor3 = if tem then BRANCO else PRETO
		-- quem falta fica cinza, com um toque da cor da raridade
		p.fundo.Color = if tem then ColorSequence.new(cor:Lerp(BRANCO, 0.2), cor:Lerp(PRETO, 0.55)) else ColorSequence.new(P.cinza[1]:Lerp(cor, 0.25), P.cinza[2])
	end
	local function soltar(indice)
		local p = usadas[indice]
		usadas[indice] = nil
		if p.modelo then
			guardar(p.item.c.id, p.modelo)
			p.modelo = nil
		end
		p.b.Visible = false
		p.giro = 0
		mirar(p.foto, p.camera, 0, enquadrar(p.item))
		table.insert(livres, p)
	end

	-- cria so as linhas visiveis, mais uma de sobra em cada ponta (o controle precisa dela para andar)
	local primeiraVista, ultimaVista = -1, -1
	function desenhar(tudo)
		local escala = ui.escalaJanela or 1
		local passo = ALTURA_CARTA + VAO
		local y = grade.CanvasPosition.Y / escala
		local primeira, ultima = math.max((y - 6) // passo, 0), (y + alturaGrade) // passo
		if not tudo and primeira == primeiraVista and ultima == ultimaVista then
			return
		end
		primeiraVista, ultimaVista = primeira, ultima
		local de, ate = math.max((primeira - 1) * colunas + 1, 1), math.min((ultima + 2) * colunas, #lista)
		for indice, p in table.clone(usadas) do
			if indice < de or indice > ate or p.item ~= lista[indice] then
				soltar(indice)
			end
		end
		for i = de, ate do
			local p = usadas[i]
			local nova = p == nil
			if nova then
				p = table.remove(livres) or criarCarta()
				p.item = lista[i]
				usadas[i] = p
			end
			local linha = (i - 1) // colunas
			p.naTela = linha >= primeira and linha <= ultima
			if nova or tudo then
				p.b.Position = UDim2.fromOffset(6 + (i - 1) % colunas * (largura + VAO), 6 + linha * passo)
				p.b.Size = UDim2.fromOffset(largura, ALTURA_CARTA)
				p.b.Visible = true
				pintar(p)
			end
		end
	end
	grade:GetPropertyChangedSignal("CanvasPosition"):Connect(function() desenhar(false) end)

	-- ficha do craque ----------------------------------------------------------
	local ficha, fichaFundo = placa(area, { BRANCO, BRANCO }, { Name = "Ficha", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Active = true, Visible = false, ZIndex = 3 }, 0.8)
	canto(ficha, 14)
	borda(ficha, 4)
	local fotoGrande, cameraGrande = fotoEm(ficha, {})
	local fichaNome = ajustarLetra(texto(ficha, { TextSize = 26 }), 26, 12)
	local fichaInfo = ajustarLetra(texto(ficha, { TextSize = 16, RichText = true }), 16, 9)
	local fichaFrase = ajustarLetra(texto(ficha, { TextSize = 17, TextColor3 = Color3.fromRGB(255, 240, 190) }), 17, 10)
	local fichaDados = ajustarLetra(texto(ficha, { TextSize = 17, RichText = true }), 17, 10)
	local usar = botao(ficha, { Name = "Usar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -20, 0, 60), Text = "" }, VERDE, 19)
	local fecharFicha, _, faceX = botao(ficha, { Name = "FecharFicha", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(58, 58), Text = "" }, Color3.fromRGB(230, 45, 70), 18)
	P.icone(faceX, "fechar", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26, 26) })
	local modeloGrande, idGrande, giroGrande = nil, nil, 0
	local function pintarFicha()
		local item = escolhido
		if not item or not ficha.Visible then
			return
		end
		if idGrande ~= item.c.id then
			if modeloGrande then
				modeloGrande:Destroy()
			end
			modeloGrande, idGrande, giroGrande = Modelos.craque(item.c.id, 1), item.c.id, 0
			if modeloGrande then
				modeloGrande.Parent = fotoGrande
			end
			mirar(fotoGrande, cameraGrande, 0, 11, Vector3.new(0, 2.55, 0))
		end
		local cor, tem = item.r.cor, item.q > 0
		fichaFundo.Color = if tem then ColorSequence.new(cor:Lerp(PRETO, 0.15), cor:Lerp(PRETO, 0.75)) else ColorSequence.new(P.cinza[1], P.cinza[2])
		fotoGrande.ImageColor3 = if tem then BRANCO else PRETO
		fichaNome.Text = if tem then item.c.nome else "???"
		local partes = { `<font color="#{cor:Lerp(BRANCO, 0.35):ToHex()}">{item.r.nome}</font>` }
		for _, campo in { "posicao", "selo" } do
			local valor = item.c[campo]
			if valor and valor ~= "" and (tem or campo == "posicao") then
				table.insert(partes, string.upper(valor))
			end
		end
		fichaInfo.Text = table.concat(partes, "  •  ")
		fichaFrase.Text = if tem then `"{item.c.bordao}"` else "Faça gols para descobrir quem é!"
		fichaDados.Text = `Você tem: <b>{item.q}</b>\n<font color="#ffd746">+{math.floor(Config.bonusCraque(item.c) * 100 + 0.5)}% de moedas em campo</font>`
		usar.Text = if item.equipado then "EM CAMPO" elseif tem then "COLOCAR EM CAMPO" else "AINDA NÃO TEM"
		usar.BackgroundColor3 = if tem and not item.equipado then VERDE else CINZA
	end
	usar.Activated:Connect(function()
		if escolhido and escolhido.q > 0 and not escolhido.equipado and ui.aoEquipar then
			ui.aoEquipar(escolhido.c.id)
		end
	end)

	local function noControle()
		return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	end
	-- rola so o necessario para a carta aparecer inteira
	local function mostrarCarta(item)
		local i = table.find(lista, item)
		if not i then
			return
		end
		local escala, passo = ui.escalaJanela or 1, ALTURA_CARTA + VAO
		local cima = (i - 1) // colunas * passo
		local y = grade.CanvasPosition.Y / escala
		if cima < y then
			y = cima
		elseif cima + ALTURA_CARTA + 12 > y + alturaGrade then
			y = cima + ALTURA_CARTA + 12 - alturaGrade
		end
		grade.CanvasPosition = Vector2.new(0, y * escala)
	end
	function escolher(item)
		local mudou = item ~= escolhido
		escolhido = item
		if item then
			item.novo = false
		end
		arrumar()
		if item then
			mostrarCarta(item)
			if mudou and not ui.calmo then
				local e = fotoGrande:FindFirstChildOfClass("UIScale") or novo("UIScale", {}, fotoGrande)
				e.Scale = 0.75
				TweenService:Create(e, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
			if noControle() then
				GuiService.SelectedObject = usar
			end
		end
	end
	fecharFicha.Activated:Connect(function()
		local item = escolhido
		escolher(nil)
		if noControle() then
			for _, p in usadas do
				if p.item == item then
					GuiService.SelectedObject = p.b
				end
			end
		end
	end)

	-- lugar de cada parte ------------------------------------------------------
	-- curto = celular deitado; estreito = celular em pe
	function arrumar()
		local w, h = tamanho.X - 28, tamanho.Y - TOPO - 10
		estreito, curto = w < 640, h < 500
		local fixa = not curto and not estreito -- com espaco, a ficha fica sempre aberta
		if fixa and not escolhido then
			for _, item in itens do
				if item.equipado or (item.q > 0 and not escolhido) then
					escolhido = item
				end
			end
			escolhido = escolhido or itens[1]
		end
		ficha.Visible = escolhido ~= nil
		fecharFicha.Visible = not fixa
		local larguraFicha = if not ficha.Visible or estreito then 0 elseif curto then 350 else 290
		local sobra = w - (if larguraFicha > 0 then larguraFicha + VAO else 0)
		local alturaUtil = h - RODAPE - 6
		ui.chances.Size = UDim2.fromOffset(sobra, RODAPE)

		local linhas = if estreito then 2 elseif curto then 4 else 8
		local colunasFiltro = 8 // linhas
		local larguraFiltros = if estreito then w else FILTROS
		local alturaFiltros = if estreito then 2 * 60 + 5 else alturaUtil
		coluna.Size = UDim2.fromOffset(larguraFiltros, alturaFiltros)
		gradeFiltros.CellSize = UDim2.fromOffset((larguraFiltros - 6 * (colunasFiltro - 1)) // colunasFiltro, math.min((alturaFiltros - 5 * (linhas - 1)) // linhas, 66))
		for _, a in abas do
			local lado = colunasFiltro == 1
			a.nome.Position, a.nome.Size = UDim2.fromOffset(if lado then 14 else 4, if lado then 0 else 5), if lado then UDim2.new(1, -86, 1, 0) else UDim2.new(1, -8, 0.5, -4)
			a.nome.TextXAlignment = if lado then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
			a.conta.Position, a.conta.Size = UDim2.fromScale(0, if lado then 0 else 0.5), if lado then UDim2.new(1, -12, 1, 0) else UDim2.new(1, 0, 0.5, -3)
			a.conta.TextXAlignment = if lado then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center
		end

		local gx, gy = if estreito then 0 else FILTROS + VAO, if estreito then alturaFiltros + VAO else 0
		local gw = sobra - gx
		alturaGrade = alturaUtil - gy
		grade.Position, grade.Size = UDim2.fromOffset(gx, gy), UDim2.fromOffset(gw, alturaGrade)
		vazio.Position, vazio.Size = grade.Position, grade.Size
		local util = gw - 24 -- barra de rolagem e contorno
		colunas = math.max((util + VAO) // ((if curto or estreito then 122 else 150) + VAO), 1)
		largura = (util - VAO * (colunas - 1)) // colunas
		grade.CanvasSize = UDim2.fromOffset(0, math.ceil(#lista / colunas) * (ALTURA_CARTA + VAO) + 6)

		if ficha.Visible then
			ficha.Size = if estreito then UDim2.fromOffset(w, h) else UDim2.fromOffset(larguraFicha, h)
			local fw, fh = if estreito then w else larguraFicha, h
			local sobraX = if fixa then 20 else 80 -- lugar do X
			fichaNome.Position, fichaNome.Size = UDim2.fromOffset(10, 8), UDim2.fromOffset(fw - sobraX, 32)
			fichaInfo.Position, fichaInfo.Size = UDim2.fromOffset(10, 42), UDim2.fromOffset(fw - sobraX, 22)
			if curto and not estreito then
				-- modelo a esquerda, texto a direita
				fotoGrande.Position, fotoGrande.Size = UDim2.fromOffset(4, 64), UDim2.fromOffset(156, fh - 64 - 72)
				fichaFrase.Position, fichaFrase.Size = UDim2.fromOffset(164, 70), UDim2.fromOffset(fw - 174, 70)
				fichaDados.Position, fichaDados.Size = UDim2.fromOffset(164, 144), UDim2.fromOffset(fw - 174, fh - 144 - 76)
			else
				fotoGrande.Position, fotoGrande.Size = UDim2.fromOffset(4, 66), UDim2.fromOffset(fw - 8, fh - 66 - 180)
				fichaFrase.Position, fichaFrase.Size = UDim2.new(0, 10, 1, -178), UDim2.fromOffset(fw - 20, 46)
				fichaDados.Position, fichaDados.Size = UDim2.new(0, 10, 1, -128), UDim2.fromOffset(fw - 20, 48)
			end
			pintarFicha()
		end
		desenhar(true)
	end

	function filtrar(voltarAoTopo)
		if filtro == nil and posse == 1 then
			lista = itens
		else
			lista = {}
			for _, item in itens do
				if (filtro == nil or item.c.raridade == filtro) and (posse == 1 or (item.q > 0) == (posse == 2)) then
					table.insert(lista, item)
				end
			end
		end
		vazio.Visible = #lista == 0
		vazio.Text = if posse == 3 then "Você já tem todos daqui!" else "Nenhum craque por aqui ainda.\nFaça gols para descobrir!"
		for _, a in abas do
			local ativa = a.id == filtro
			a.b.BackgroundColor3 = if ativa then a.cor else a.cor:Lerp(Color3.fromRGB(40, 42, 58), 0.65)
			a.b.Corpo:FindFirstChildOfClass("UIStroke").Color = if ativa then BRANCO else P.contorno
		end
		if voltarAoTopo then
			grade.CanvasPosition = Vector2.zero
		end
		arrumar()
	end

	-- numeros dos filtros, barra e selos; junta varios avisos do mesmo quadro em um so
	local pendente, comecou = false, false
	local ganhos = {}
	local temNovo = false
	local function atualizar()
		pendente = false
		-- colecao carregada de uma vez nao e novidade; so o que saiu do ovo agora
		if comecou and #ganhos > 0 and #ganhos <= 3 then
			for _, item in ganhos do
				item.novo = true
			end
			temNovo = not aberto
			aoNovo(temNovo)
		end
		comecou = true
		table.clear(ganhos)
		local tem, total = { todos = 0 }, { todos = #itens }
		for _, item in itens do
			local id = item.c.raridade
			total[id] = (total[id] or 0) + 1
			if item.q > 0 then
				tem[id] = (tem[id] or 0) + 1
				tem.todos += 1
			end
		end
		for _, a in abas do
			local id = a.id or "todos"
			a.conta.Text = `{tem[id] or 0}/{total[id] or 0}`
		end
		local parte = tem.todos / math.max(total.todos, 1)
		cheio.Size = UDim2.fromScale(parte, 1)
		cheio.Visible = tem.todos > 0
		parteTexto.Text = `{math.floor(parte * 100)}% da coleção`
		if aberto then
			filtrar(false)
		end
	end
	local function marcar()
		if not pendente then
			pendente = true
			task.defer(atualizar)
		end
	end

	-- o Cliente avisa todos os craques a cada mudanca: so o que mudou custa alguma coisa
	ui.cartas = {}
	for id, item in porId do
		ui.cartas[id] = {
			mostrar = function(q, equipado)
				if item.q == q and item.equipado == equipado then
					return
				end
				if item.q == 0 and q > 0 then
					table.insert(ganhos, item)
				end
				item.q, item.equipado = q, equipado
				marcar()
			end,
		}
	end
	marcar()

	-- com o album aberto: monta poucos modelos por quadro e gira o escolhido
	local conexao = nil
	local function quadro(dt)
		local montados = 0
		for _, p in usadas do
			if p.naTela and not p.modelo and montados < MODELOS_POR_QUADRO then
				montados += 1
				p.modelo = pegarModelo(p.item.c.id)
				if p.modelo then
					p.modelo.Parent = p.foto
				end
			end
			if p == emFoco and not ui.calmo then
				p.giro += dt * 1.6
				mirar(p.foto, p.camera, p.giro, enquadrar(p.item))
			elseif p.giro ~= 0 then
				p.giro = 0
				mirar(p.foto, p.camera, 0, enquadrar(p.item))
			end
		end
		if ficha.Visible and not ui.calmo then
			giroGrande += dt * 0.9
			mirar(fotoGrande, cameraGrande, giroGrande, 11, Vector3.new(0, 2.55, 0))
		end
	end

	local album = {}
	function album.abrir(sim)
		if sim == aberto then
			return
		end
		aberto = sim
		if sim then
			temNovo = false
			aoNovo(false)
			conexao = RunService.RenderStepped:Connect(quadro)
			filtrar(false)
			return
		end
		conexao:Disconnect()
		emFoco = nil
		if fecharFicha.Visible then
			escolhido = nil
		end
		for _, item in itens do
			item.novo = false -- ja viu
		end
	end
	function album.redimensionar(w, h)
		tamanho = Vector2.new(w, h)
		if aberto then
			arrumar()
		end
	end
	return album
end

return Album
