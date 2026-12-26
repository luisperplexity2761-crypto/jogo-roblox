-- Aba INDEX da janela dos craques: versoes em cima, um cartao por index e a ficha do escolhido. So mostra e pede;
-- quem confere e entrega e o servidor (IndexServidor). As regras e os premios ficam no modulo Index.
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local pasta = script.Parent
local Config = require(pasta.Config)
local Clube = require(pasta.Clube)
local Index = require(pasta.Index)
local Kit = require(pasta.Kit)
local Modelos = require(pasta.Modelos)
local Premios = require(pasta.Premios)
local TelaExtra = require(pasta.TelaExtra)
local novo, texto, botao = Kit.novo, Kit.texto, Kit.botao
local rgb = Color3.fromRGB
local BRANCO, PRETO = Color3.new(1, 1, 1), Color3.new()
local VERDE, CINZA, AZUL, OURO = rgb(40, 185, 75), rgb(95, 100, 125), rgb(30, 140, 225), rgb(255, 214, 93)
local ESQUERDA = Enum.TextXAlignment.Left
local TOPO, VAO, FAIXA, FICHA, LINHA = 76, 10, 54, 330, 96
local COR = { rgb(60, 150, 235), rgb(235, 165, 20), rgb(40, 190, 235), rgb(30, 175, 135) } -- Normal, Gold, Diamond e Secret
local ICONE = { completo = "trofeu", impossivel = "coroa" }
local U = {}

local function ajustar(t, maximo) -- encolhe a letra so quando nao cabe
	t.TextScaled, t.TextWrapped = true, true
	novo("UITextSizeConstraint", { MaxTextSize = maximo, MinTextSize = 8 }, t)
	return t
end

-- corpo e topo = fundo e barra do titulo da janela; alerta = bolinha do botao do menu
function U.criar(corpo, topo, ui, alerta)
	local jogador = Players.LocalPlayer
	local pastaAreas = ReplicatedStorage:WaitForChild("ChuteDeAuraAreas", 5)
	local moduloAreas = pastaAreas and pastaAreas:WaitForChild("ConfigAreas", 5)
	local Areas = if moduloAreas then require(moduloAreas).Areas else {}
	local aberto, modo, versao, escolhido = false, "craques", 1, nil -- versao 4 = Secret
	local index, dono = Index.novo(), { colecao = {}, edicoes = {} }
	local largura, altura = 1000, 500
	local remoto
	task.spawn(function()
		remoto = pasta.Remotos:WaitForChild("Index")
	end)
	local function pedir(chave)
		if remoto then
			remoto:FireServer(chave)
		end
	end

	local function nomeDe(grupo)
		local campo = tonumber(grupo:match("^campo(%d)$"))
		if campo then
			return if Areas[campo] then Areas[campo].nome else `Área {campo}`, if Areas[campo] then Areas[campo].cor else AZUL
		elseif grupo == "completo" then
			return "Todos os craques", OURO
		elseif grupo == "impossivel" then
			return "IMPOSSÍVEL", rgb(255, 60, 110)
		end
		return Config.Raridades[grupo].nome, Config.Raridades[grupo].cor
	end
	local function lerDados()
		local ok, bruto = pcall(Http.JSONDecode, Http, jogador:GetAttribute("Index") or "")
		index = if ok then Index.limpar(bruto) or Index.novo() else Index.novo()
		local certo, ed = pcall(Http.JSONDecode, Http, jogador:GetAttribute("Edicoes") or "{}")
		dono = { edicoes = if certo and type(ed) == "table" then ed else {}, colecao = {} }
		for _, id in Index.Cartas.completo do
			dono.colecao[id] = jogador:GetAttribute("Tem_" .. id)
		end
	end
	local function premioTexto(chave)
		local moedas, cristais, craque = Index.premio(chave)
		local t = `💵 {TelaExtra.curto(Premios.moedas(moedas, jogador:GetAttribute("AreaMax") or 1))}  💎 {TelaExtra.curto(cristais)}`
		return if craque then `{t}  +  {Config.craque(craque).nome}` else t
	end

	-- abas da janela: a colecao e o index --------------------------------------
	local abaCraques = botao(topo, { Name = "AbaCraques", AnchorPoint = Vector2.new(1, 0.5), Text = "CRAQUES" }, AZUL, 18)
	local abaIndex = botao(topo, { Name = "AbaIndex", AnchorPoint = Vector2.new(1, 0.5), Text = "INDEX" }, CINZA, 18)
	local ponto = novo("Frame", { Name = "Alerta", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = rgb(255, 60, 75), Visible = false, ZIndex = 5 }, abaIndex)
	Kit.canto(ponto, 12)
	Kit.borda(ponto, 2.5)
	texto(ponto, { Text = "!", TextSize = 17, ZIndex = 5 })

	local area = novo("Frame", { Name = "Index", Position = UDim2.fromOffset(14, TOPO), Size = UDim2.new(1, -28, 1, -TOPO - 10), BackgroundTransparency = 1, Visible = false }, corpo)
	local faixa = novo("Frame", { Name = "Versoes", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, FAIXA) }, area)
	novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, faixa)
	local versoes = {}
	local desenhar, pintarFicha

	local lista = novo("ScrollingFrame", {
		Name = "Lista", Position = UDim2.fromOffset(0, FAIXA + VAO), BackgroundTransparency = 1, BorderSizePixel = 0, Selectable = false, ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 8, ScrollBarImageColor3 = BRANCO,
	}, area)
	novo("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, lista)
	novo("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 16) }, lista)

	for i, nome in { "NORMAL", "GOLD", "DIAMOND", "SECRET" } do
		local b = botao(faixa, { Name = nome, LayoutOrder = i, Size = UDim2.new(0.25, -6, 1, 0), Text = "" }, COR[i], 20)
		ajustar(texto(b.Corpo.Face, { Name = "Nome", Text = nome, Position = UDim2.fromOffset(6, 2), Size = UDim2.new(1, -12, 0.56, 0), TextSize = 20 }), 20)
		local conta = texto(b.Corpo.Face, { Name = "Conta", Position = UDim2.fromScale(0, 0.56), Size = UDim2.fromScale(1, 0.4), TextSize = 14 })
		local aviso = novo("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = rgb(255, 60, 75), Visible = false, ZIndex = 4 }, b)
		Kit.canto(aviso, 8)
		Kit.borda(aviso, 2)
		versoes[i] = { b = b, conta = conta, aviso = aviso }
		b.Activated:Connect(function()
			versao, escolhido = i, nil
			lista.CanvasPosition = Vector2.zero
			desenhar()
		end)
	end

	-- retrato do craque que se ganha; montado aos poucos para nao travar ao abrir
	local fila = {}
	local function retratar(v, id, k, perto)
		local quem = `{id}/{k}`
		if v:GetAttribute("Quem") == quem then
			return
		end
		v:SetAttribute("Quem", quem)
		fila[v] = { id = id, k = k, perto = perto }
	end
	local function montar(v, f)
		local antigo = v:FindFirstChildOfClass("Model")
		if antigo then
			antigo:Destroy()
		end
		local modelo = Modelos.edicao(Modelos.craque(f.id, 1), f.k)
		if modelo then
			modelo.Parent = v
			local t = Config.craque(f.id).visual.t or 1
			local alvo = Vector3.new(0, if f.perto then 3.85 * t else 2.55, 0)
			v.CurrentCamera.CFrame = CFrame.lookAt(alvo + Vector3.new(0.28, 0.12, -1).Unit * (if f.perto then 6.6 else 11), alvo)
		end
	end
	local function foto(pai, props)
		local v = novo("ViewportFrame", { Name = "Foto", BackgroundTransparency = 1, Ambient = rgb(185, 185, 200), LightColor = BRANCO, LightDirection = Vector3.new(0.5, -1, 1) }, pai)
		for p, valor in props do
			v[p] = valor
		end
		v.CurrentCamera = novo("Camera", { FieldOfView = 30 }, v)
		return v
	end

	-- cartoes ------------------------------------------------------------------
	local linhas = {}
	local function linha(i)
		local l = linhas[i]
		if l then
			return l
		end
		l = {}
		l.b, l.fundo = Kit.placa(lista, Kit.CORES.carta, { Name = "Index" .. i, LayoutOrder = i, Size = UDim2.new(1, 0, 0, LINHA), AutoButtonColor = false }, { studs = 0.72, raio = 10, classe = "ImageButton" })
		l.traco = l.b:FindFirstChildOfClass("UIStroke")
		l.foto = foto(l.b, { Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(86, 86) })
		l.icone = Kit.icone(l.b, "trofeu", { Position = UDim2.fromOffset(16, 15), Size = UDim2.fromOffset(66, 66) })
		l.nome = ajustar(texto(l.b, { Position = UDim2.fromOffset(100, 6), Size = UDim2.new(1, -240, 0, 28), TextSize = 21, TextXAlignment = ESQUERDA }), 21)
		l.premio = ajustar(texto(l.b, { Position = UDim2.fromOffset(100, 35), Size = UDim2.new(1, -240, 0, 22), TextSize = 16, TextXAlignment = ESQUERDA, TextColor3 = rgb(255, 240, 190) }), 16)
		l.cheio, l.conta = Kit.barra(l.b, { Position = UDim2.fromOffset(102, 64), Size = UDim2.new(1, -244, 0, 20) }, Kit.CORES.limao)
		l.pegar = botao(l.b, { Name = "Pegar", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(116, 56) }, CINZA, 17)
		l.b.Activated:Connect(function()
			escolhido = l.chave
			desenhar()
		end)
		l.pegar.Activated:Connect(function()
			if l.pode then
				pedir(l.chave)
			else
				escolhido = l.chave
				desenhar()
			end
		end)
		linhas[i] = l
		return l
	end

	-- ficha: quem se ganha e o que falta ---------------------------------------
	local ficha, fichaFundo = Kit.placa(area, Kit.CORES.carta, { Name = "Ficha", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, FAIXA + VAO), Active = true, Visible = false, ZIndex = 3 }, { studs = 0.8, raio = 14, borda = 4 })
	local fTitulo = ajustar(texto(ficha, { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 30), TextSize = 23 }), 23)
	local fFoto = foto(ficha, { Position = UDim2.fromOffset(6, 38), Size = UDim2.fromOffset(130, 150) })
	local fIcone = Kit.icone(ficha, "trofeu", { Position = UDim2.fromOffset(16, 58), Size = UDim2.fromOffset(108, 108) })
	local fNome = ajustar(texto(ficha, { Position = UDim2.fromOffset(140, 44), Size = UDim2.new(1, -152, 0, 46), TextSize = 21, TextXAlignment = ESQUERDA, TextColor3 = OURO }), 21)
	local fDados = ajustar(texto(ficha, { Position = UDim2.fromOffset(140, 94), Size = UDim2.new(1, -152, 0, 88), TextSize = 16, TextXAlignment = ESQUERDA, TextYAlignment = Enum.TextYAlignment.Top }), 16)
	local fSecao = ajustar(texto(ficha, { Position = UDim2.fromOffset(10, 190), Size = UDim2.new(1, -20, 0, 24), TextSize = 16, TextColor3 = rgb(190, 235, 255) }), 16)
	local fLista = novo("ScrollingFrame", {
		Name = "Faltam", Position = UDim2.fromOffset(8, 218), Size = UDim2.new(1, -14, 1, -228), BackgroundTransparency = 1, BorderSizePixel = 0, Selectable = false,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = BRANCO,
	}, ficha)
	novo("UIGridLayout", { CellSize = UDim2.new(0.5, -9, 0, 36), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, fLista)
	novo("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingBottom = UDim.new(0, 4) }, fLista)
	local fFechar = botao(ficha, { Name = "FecharFicha", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(46, 42), Text = "X" }, rgb(230, 45, 70), 20)
	fFechar.Activated:Connect(function()
		escolhido = nil
		desenhar()
	end)
	local etiquetas = {}
	local function etiqueta(i, msg, cor, feito)
		local e = etiquetas[i]
		if not e then
			local f = novo("Frame", { LayoutOrder = i, BorderSizePixel = 0 }, fLista)
			Kit.canto(f, 7)
			e = { f = f, traco = Kit.borda(f, 2), t = ajustar(texto(f, { Position = UDim2.fromOffset(5, 1), Size = UDim2.new(1, -10, 1, -2), TextSize = 14 }), 14) }
			etiquetas[i] = e
		end
		e.f.Visible = true
		e.f.BackgroundColor3 = if feito then cor:Lerp(PRETO, 0.35) else rgb(38, 40, 52)
		e.traco.Color = if feito then cor:Lerp(BRANCO, 0.35) else Kit.CONTORNO
		e.t.Text, e.t.TextColor3 = msg, if feito then BRANCO else rgb(165, 170, 190)
	end

	-- com pouco espaco a ficha cobre a lista e ganha um X
	local function ladoALado()
		return largura - 28 >= 860 and altura >= 440
	end
	local function chavesDaVersao()
		if versao == 4 then
			return { Index.chave("Secreto", 1) }
		end
		local r = {}
		for _, g in Index.Grupos do
			table.insert(r, Index.chave(g, versao))
		end
		table.insert(r, Index.chave("completo", versao))
		table.insert(r, "impossivel")
		return r
	end

	function pintarFicha()
		local chave = escolhido
		ficha.Visible = chave ~= nil
		if not chave then
			return
		end
		local g = Index.Chaves[chave]
		local nome, cor = nomeDe(g.grupo)
		local n, total = Index.contar(index, g.grupo, g.k)
		local moedas, cristais, craque, k = Index.premio(chave)
		moedas = Premios.moedas(moedas, jogador:GetAttribute("AreaMax") or 1)
		fichaFundo.Color = ColorSequence.new(cor:Lerp(PRETO, 0.35), cor:Lerp(PRETO, 0.8))
		fTitulo.Text = nome
		fTitulo.Size = UDim2.new(1, if ladoALado() then -24 else -80, 0, 30)
		fFechar.Visible = not ladoALado()
		fFoto.Visible, fIcone.Visible = craque ~= nil, craque == nil
		local premios = `💵 {TelaExtra.curto(moedas)}\n💎 {TelaExtra.curto(cristais)}`
		if craque then
			local c = Config.craque(craque)
			retratar(fFoto, craque, k, false)
			fNome.Text = c.nome
			fDados.Text = `Treino x{(string.format("%g", Config.treinoCraque(c)):gsub("%.", ","))}\n+{math.floor(Config.bonusCraque(c) * 100 + 0.5)}% moedas\n{premios}`
		else
			local i = Kit.ICONES[ICONE[g.grupo]]
			fIcone.ImageRectOffset = Vector2.new(i % 8 * 128, i // 8 * 128)
			fNome.Text = if Index.Badges[chave] then "BADGE RARA" else "PRÊMIO ESPECIAL"
			fDados.Text = premios
		end
		local usadas = 0
		local function por(...)
			usadas += 1
			etiqueta(usadas, ...)
		end
		if g.grupo == "impossivel" then
			fSecao.Text = "Complete as três versões"
			for j, versaoNome in Index.Versoes do
				local a, b = Index.contar(index, "completo", j)
				por(`{versaoNome}  {a}/{b}`, COR[j], a >= b)
			end
		elseif g.grupo == "completo" then
			fSecao.Text = "Complete as seis ilhas"
			for i = 1, #Config.Campos do
				local a, b = Index.contar(index, "campo" .. i, g.k)
				local nomeArea, corArea = nomeDe("campo" .. i)
				por(`{nomeArea}  {a}/{b}`, corArea, a >= b)
			end
		else
			fSecao.Text = if n >= total then "INDEX COMPLETO!" elseif g.k == 1 then `Faltam {total - n} craques` else `Faltam {total - n}  •  {Index.Copias[g.k]} iguais fazem 1`
			for _, id in Index.Cartas[g.grupo] do
				local c = Config.craque(id)
				local feito = Index.tem(index, id, g.k)
				local msg = if Index.tem(index, id, 1) then c.nome else "???"
				if not feito and g.k > 1 then
					local copias = math.max(Clube.qtd(dono, id, 1), 0) + 5 * Clube.qtd(dono, id, 2)
					msg = `{msg}  {math.min(copias, Index.Copias[g.k])}/{Index.Copias[g.k]}`
				end
				por(msg, Config.Raridades[c.raridade].cor, feito)
			end
		end
		for i = usadas + 1, #etiquetas do
			etiquetas[i].f.Visible = false
		end
	end

	function desenhar()
		if not area.Visible then
			return
		end
		local lado = ladoALado()
		local h = altura - TOPO - 10 - FAIXA - VAO
		lista.Size = UDim2.new(1, if lado then -FICHA - VAO else 0, 0, h)
		ficha.Size = if lado then UDim2.fromOffset(FICHA, h) else UDim2.new(1, 0, 0, h)
		for i, v in versoes do
			local n, total = Index.contar(index, if i == 4 then "Secreto" else "completo", if i == 4 then 1 else i)
			v.conta.Text = `{n}/{total}`
			v.b.BackgroundColor3 = if i == versao then COR[i] else COR[i]:Lerp(rgb(40, 42, 58), 0.65)
			v.b.Corpo:FindFirstChildOfClass("UIStroke").Color = if i == versao then BRANCO else Kit.CONTORNO
			v.aviso.Visible = false
		end
		for chave, g in Index.Chaves do
			if not Index.pegou(index, chave) and Index.completo(index, chave) then
				versoes[if g.grupo == "Secreto" then 4 else g.k].aviso.Visible = true
			end
		end
		local chaves = chavesDaVersao()
		if lado and not escolhido then
			escolhido = chaves[1]
		end
		lista.Visible = lado or escolhido == nil
		for i, chave in chaves do
			local l = linha(i)
			local g = Index.Chaves[chave]
			local nome, cor = nomeDe(g.grupo)
			local n, total = Index.contar(index, g.grupo, g.k)
			local _, _, craque, k = Index.premio(chave)
			local pego = Index.pegou(index, chave)
			l.chave, l.pode = chave, n >= total and not pego
			l.b.Visible = true
			l.nome.Text = nome
			l.premio.Text = premioTexto(chave)
			l.cheio.Size, l.cheio.Visible = UDim2.fromScale(n / total, 1), n > 0
			l.conta.Text = `{n}/{total}`
			l.fundo.Color = ColorSequence.new(cor:Lerp(PRETO, 0.25), cor:Lerp(PRETO, 0.72))
			l.traco.Color = if chave == escolhido then BRANCO elseif l.pode then rgb(60, 225, 110) else Kit.CONTORNO
			l.pegar.Text = if pego then "PEGO ✓" elseif l.pode then "PEGAR" else `{math.floor(n / total * 100)}%`
			l.pegar.BackgroundColor3 = if l.pode then VERDE else CINZA
			l.foto.Visible, l.icone.Visible = craque ~= nil, craque == nil
			if craque then
				retratar(l.foto, craque, k, true)
			else
				local ic = Kit.ICONES[ICONE[g.grupo]]
				l.icone.ImageRectOffset = Vector2.new(ic % 8 * 128, ic // 8 * 128)
			end
		end
		for i = #chaves + 1, #linhas do
			linhas[i].b.Visible = false
		end
		pintarFicha()
	end

	-- festa do premio ------------------------------------------------------------
	local festa = novo("Frame", { Name = "Festa", Active = true, BackgroundColor3 = rgb(12, 12, 30), BackgroundTransparency = 0.12, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 20 }, corpo)
	Kit.canto(festa, 11)
	Kit.raios(festa, 420, UDim2.fromScale(0.5, 0.46), OURO)
	texto(festa, { Text = "INDEX COMPLETO!", TextSize = 38, TextColor3 = OURO, Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 46) })
	local festaFoto = foto(festa, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.new(0, 300, 1, -230) })
	local festaIcone = Kit.icone(festa, "coroa", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(170, 170) })
	local festaNome = texto(festa, { TextSize = 30, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -128), Size = UDim2.new(1, 0, 0, 38) })
	local festaPremio = texto(festa, { TextSize = 22, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -92), Size = UDim2.new(1, 0, 0, 30), TextColor3 = rgb(200, 245, 255) })
	local festaOk = botao(festa, { Name = "Continuar", Text = "CONTINUAR", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(240, 60) }, VERDE, 22)
	festaOk.Activated:Connect(function() festa.Visible = false end)
	local function festejar(p)
		local c = if p.craque then Config.craque(p.craque) else nil
		festaFoto.Visible, festaIcone.Visible = c ~= nil, c == nil
		if c then
			retratar(festaFoto, p.craque, p.k, false)
		end
		festaNome.Text = if c then (if p.k > 1 then `{c.nome}  •  {Index.Versoes[p.k]}` else c.nome) else (nomeDe(Index.Chaves[p.chave].grupo))
		festaPremio.Text = `💵 {TelaExtra.curto(p.moedas)}  💎 {TelaExtra.curto(p.cristais)}`
		festa.Visible = true
		if ui.confete then
			ui.confete({ OURO, COR[1], COR[2], BRANCO }, 60)
		end
	end
	task.spawn(function()
		pasta.Remotos:WaitForChild("Index").OnClientEvent:Connect(festejar)
	end)

	-- trocar de aba, dados novos e tamanho ----------------------------------------
	local function trocar(para)
		modo = para
		local noIndex = modo == "index"
		area.Visible = aberto and noIndex
		corpo.Album.Visible = not noIndex
		abaCraques.BackgroundColor3 = if noIndex then CINZA else VERDE
		abaIndex.BackgroundColor3 = if noIndex then VERDE else CINZA
		desenhar()
	end
	abaCraques.Activated:Connect(function() trocar("craques") end)
	abaIndex.Activated:Connect(function() trocar("index") end)

	local pendente = false
	local function atualizar()
		pendente = false
		lerDados()
		local tem = Index.podePegar(index)
		alerta.Visible, ponto.Visible = tem, tem
		desenhar()
	end
	local function marcar()
		if not pendente then
			pendente = true
			task.defer(atualizar)
		end
	end
	jogador.AttributeChanged:Connect(function(nome)
		if nome == "Index" or area.Visible and (nome == "Edicoes" or nome == "AreaMax" or nome:sub(1, 4) == "Tem_") then
			marcar()
		end
	end)
	marcar()

	local conexao, giro = nil, 0
	local M = {}
	function M.abrir(sim)
		if sim == aberto then
			return
		end
		aberto = sim
		festa.Visible = false
		if conexao then
			conexao:Disconnect()
			conexao = nil
		end
		if sim then
			lerDados()
			conexao = RunService.RenderStepped:Connect(function(dt)
				local v, f = next(fila)
				if v then
					fila[v] = nil
					montar(v, f)
				end
				local grande = if festa.Visible and festaFoto.Visible then festaFoto elseif area.Visible and ficha.Visible and fFoto.Visible then fFoto else nil
				if grande and not ui.calmo then
					giro += dt * 0.9
					local alvo = Vector3.new(0, 2.55, 0)
					grande.CurrentCamera.CFrame = CFrame.lookAt(alvo + CFrame.Angles(0, giro, 0) * Vector3.new(0.28, 0.12, -1).Unit * 11, alvo)
				end
			end)
		end
		trocar(modo)
	end
	function M.redimensionar(w, h)
		largura, altura = w, h
		local estreito = w < 640
		local l = if estreito then 92 else 124
		abaIndex.Size, abaCraques.Size = UDim2.fromOffset(l, 48), UDim2.fromOffset(l, 48)
		abaIndex.Position, abaCraques.Position = UDim2.new(1, -74, 0.5, 0), UDim2.new(1, -80 - l, 0.5, 0)
		local sobra = 74 + 2 * l + 18
		ui.painelTitulo.Size = UDim2.new(1, -84 - sobra, 0, 42)
		ui.painelTitulo.TextSize = if estreito then 14 else 26
		topo.Progresso.Size = UDim2.new(1, -100 - sobra, 0, 14)
		desenhar()
	end
	return M
end

return U
