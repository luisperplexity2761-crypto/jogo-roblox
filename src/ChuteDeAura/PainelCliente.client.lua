-- Tela do painel do dono. O script Painel entrega isto so para quem criou o jogo e confere todo pedido no servidor.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local pasta = ReplicatedStorage:WaitForChild("ChuteDeAura")
local Config = require(pasta:WaitForChild("Config"))
local V = require(pasta:WaitForChild("ConfigVelocidade"))
local Interface = require(pasta:WaitForChild("Interface"))
local Areas = require(ReplicatedStorage:WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))
local remoto = pasta:WaitForChild("Remotos"):WaitForChild("Painel")
local jogador = Players.LocalPlayer
local gui = script.Parent

local LARGURA, ALTURA = 860, 600
local BRANCO, CONTORNO = Color3.new(1, 1, 1), Color3.fromRGB(12, 12, 30)
local FUNDO, CARTAO, CAMPO = Color3.fromRGB(30, 33, 52), Color3.fromRGB(48, 52, 76), Color3.fromRGB(18, 20, 34)
local VERDE, CINZA, AZUL = Color3.fromRGB(40, 185, 75), Color3.fromRGB(95, 100, 125), Color3.fromRGB(30, 140, 235)
local VERMELHO, LARANJA, ROXO = Color3.fromRGB(230, 45, 70), Color3.fromRGB(245, 145, 30), Color3.fromRGB(135, 70, 225)

-- vezes = os botoes multiplicam e dividem por 10; sem isso, somam e tiram 1
local VALORES = {
	{ atributo = "Moedas", nome = "Moedas", vezes = true, maximo = 1e15 },
	{ atributo = "Poder", nome = "Poder do chute", vezes = true, minimo = 1, maximo = 1e15 },
	{ atributo = "Cristais", nome = "Cristais", vezes = true, maximo = 1e9 },
	{ atributo = "Gols", nome = "Gols", vezes = true, maximo = 1e9 },
	{ atributo = "Sequencia", nome = "Gols seguidos", maximo = 1e6 },
	{ atributo = "Sorte", nome = "Nível da sorte", maximo = Config.SorteMaxima },
	{ atributo = "SemEpico", nome = "Gols sem Épico", maximo = Config.GarantiaEpico - 1 },
	{ atributo = "Recorde", nome = "Recorde em metros", vezes = true, maximo = 1e15 },
	{ atributo = "Velocidade", nome = "Nível da velocidade", maximo = #V.Niveis },
	{ atributo = "AreaMax", nome = "Áreas abertas", minimo = 1, maximo = #Areas.Areas },
}

-- pecas ------------------------------------------------------------
local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end
local function canto(pai, raio)
	novo("UICorner", { CornerRadius = UDim.new(0, raio) }, pai)
end
local function texto(pai, props)
	local t = novo("TextLabel", { BackgroundTransparency = 1, FontFace = Interface.FONTE, TextColor3 = BRANCO, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left }, pai)
	for k, v in props do
		t[k] = v
	end
	return t
end
-- botao leve, para as listas compridas
local function chapa(pai, rotulo, x, largura, cor, aoTocar)
	local b = novo("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.fromOffset(largura, 42), BackgroundColor3 = cor,
		Text = rotulo, FontFace = Interface.FONTE, TextSize = 17, TextColor3 = BRANCO, BorderSizePixel = 0,
	}, pai)
	canto(b, 9)
	b.Activated:Connect(aoTocar)
	return b
end

-- numeros ----------------------------------------------------------
local SUFIXOS = { k = 1e3, m = 1e6, b = 1e9, t = 1e12 }
-- aceita 1500, 1.500, 2,5m, 10k... Devolve nil se nao entender.
local function ler(t)
	t = t:lower():gsub("%s", "")
	local vezes = SUFIXOS[t:sub(-1)]
	if vezes then
		t = t:sub(1, -2)
	end
	if not t:find("^%d[%d%.,]*$") then
		return nil
	end
	if t:find("^%d%d?%d?%.%d%d%d$") or t:find("%..*%.") or t:find(",") then
		t = t:gsub("%.", "") -- ponto separando os milhares
	end
	local n = tonumber((t:gsub(",", ".")))
	return n and n * (vezes or 1)
end
local function escrever(n)
	local inteiro = string.format("%.0f", math.floor(n))
	local com = inteiro:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
	local resto = math.round((n - math.floor(n)) * 100)
	return if resto > 0 and resto < 100 then com .. (string.format(",%02d", resto):gsub("0$", "")) else com
end

-- janela -----------------------------------------------------------
local abrir = Interface.botao(gui, { Name = "Abrir", Text = "PAINEL", Size = UDim2.fromOffset(130, 52) }, ROXO, 20)
local escalaAbrir = novo("UIScale", {}, abrir)
local janela = novo("Frame", { Name = "Janela", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = FUNDO, Active = true, Visible = false }, gui)
local escala = novo("UIScale", {}, janela)
canto(janela, 16)
novo("UIStroke", { Color = CONTORNO, Thickness = 5 }, janela)
texto(janela, { Position = UDim2.fromOffset(20, 8), Size = UDim2.fromOffset(250, 48), Text = "PAINEL DO DONO", TextSize = 25 })
local fechar = Interface.botao(janela, { Name = "Fechar", Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(60, 50) }, VERMELHO, 24)

local aviso = novo("TextLabel", {
	Name = "Aviso", Position = UDim2.fromOffset(16, 66), Size = UDim2.new(1, -32, 0, 34), FontFace = Interface.FONTE, TextSize = 17, TextColor3 = BRANCO, BorderSizePixel = 0,
}, janela)
canto(aviso, 9)

local paginas, abas = {}, {}
local function pagina(id, rotulo, x)
	local p = novo("Frame", { Name = id, Position = UDim2.fromOffset(16, 108), Size = UDim2.new(1, -32, 1, -184), BackgroundTransparency = 1, Visible = false }, janela)
	paginas[id] = p
	abas[id] = Interface.botao(janela, { Name = "Aba" .. id, Text = rotulo, Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(220, 50) }, CINZA, 20)
	return p
end
local function lista(pai, props)
	local l = novo("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8, Selectable = false,
	}, pai)
	for k, v in props do
		l[k] = v
	end
	novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, l)
	return l
end
local function linha(pai, ordem)
	local f = novo("Frame", { LayoutOrder = ordem, Size = UDim2.new(1, -14, 0, 52), BackgroundColor3 = CARTAO, BorderSizePixel = 0 }, pai)
	canto(f, 10)
	return f
end

-- aviso: a resposta do servidor aparece por um instante; depois volta a situacao do teste
local versaoAviso = 0
local function situacao()
	local teste = jogador:GetAttribute("ModoTeste")
	aviso.Text = if teste then "MODO TESTE: nada disto é salvo até você tocar em GUARDAR" else "Progresso de verdade. Ao mudar algo, ele fica guardado e o modo teste começa."
	aviso.BackgroundColor3 = if teste then LARANJA else CAMPO
end
local function avisar(mensagem, cor)
	versaoAviso += 1
	local v = versaoAviso
	aviso.Text, aviso.BackgroundColor3 = mensagem, cor
	task.delay(3, function()
		if v == versaoAviso then
			situacao()
		end
	end)
end

-- campo de numero que acompanha um atributo do jogador
local function campoNumero(pai, atributo, x, largura, enviar)
	local c = novo("TextBox", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.fromOffset(largura, 42), BackgroundColor3 = CAMPO, BorderSizePixel = 0,
		FontFace = Interface.FONTE, TextSize = 19, TextColor3 = BRANCO, ClearTextOnFocus = true, Text = "", -- ao tocar limpa; sair sem escrever nada nao muda
	}, pai)
	canto(c, 9)
	local function mostrar()
		c.PlaceholderText = escrever(jogador:GetAttribute(atributo) or 0)
		if not c:IsFocused() then
			c.Text = c.PlaceholderText
		end
	end
	c.FocusLost:Connect(function()
		local n = ler(c.Text)
		if c.Text == "" then
			mostrar()
			return
		elseif not n then
			avisar("Não entendi esse número. Exemplos: 1500, 10k ou 2,5m", VERMELHO)
		else
			enviar(n)
		end
		mostrar()
	end)
	jogador:GetAttributeChangedSignal(atributo):Connect(mostrar)
	mostrar()
end

-- pagina dos valores -------------------------------------------------
local listaValores = lista(pagina("Valores", "VALORES", 290), { Size = UDim2.fromScale(1, 1) })
for i, v in VALORES do
	local f = linha(listaValores, i)
	local minimo = v.minimo or 0
	texto(f, { Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(230, 52), Text = v.nome })
	local function enviar(n)
		remoto:FireServer("Valor", v.atributo, n)
	end
	local function atual()
		return jogador:GetAttribute(v.atributo) or minimo
	end
	chapa(f, "MÁX", -10, 70, AZUL, function() enviar(v.maximo) end)
	chapa(f, if v.vezes then "x10" else "+1", -88, 64, VERDE, function() enviar(if v.vezes then math.max(atual() * 10, 10) else atual() + 1) end)
	campoNumero(f, v.atributo, -160, 240, enviar)
	chapa(f, if v.vezes then "÷10" else "-1", -408, 64, CINZA, function() enviar(if v.vezes then math.floor(atual() / 10) else atual() - 1) end)
	chapa(f, "MÍN", -480, 70, CINZA, function() enviar(minimo) end)
end

-- pagina dos craques -------------------------------------------------
local pagCraques = pagina("Craques", "CRAQUES", 520)
local filtro = nil -- raridade escolhida; nil = todos
local filtros, linhas, listaCraques = {}, {}, nil
local barraFiltros = novo("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1 }, pagCraques)
novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, barraFiltros)
local barraTodos = novo("Frame", { Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1 }, pagCraques)
local function nomeFiltro()
	return if filtro then Config.Raridades[filtro].nome else "TODOS"
end
local liberar = chapa(barraTodos, "", -560, 266, VERDE, function() remoto:FireServer("Craques", filtro, 1) end)
local esvaziar = chapa(barraTodos, "", -286, 268, CINZA, function() remoto:FireServer("Craques", filtro, 0) end)
local sempre = chapa(barraTodos, "", 0, 280, ROXO, function() remoto:FireServer("Proximo", filtro or false) end)

local function pintarProximo()
	local qual = jogador:GetAttribute("PainelProximo")
	for id, l in linhas do
		l.sai.BackgroundColor3 = if id == qual then ROXO else CINZA
		l.sai.Text = if id == qual then "SAINDO" else "SAIR NO GOL"
	end
	liberar.Text, esvaziar.Text = `LIBERAR {nomeFiltro()}`, `ESVAZIAR {nomeFiltro()}`
	sempre.Text = if filtro == nil then "GOL: SORTEIO NORMAL" else `GOL: SÓ {nomeFiltro()}`
	sempre.BackgroundColor3 = if qual == filtro then ROXO else CINZA
end
local function filtrar(raridade)
	filtro = raridade
	for id, b in filtros do
		b.BackgroundTransparency = if id == (raridade or "") then 0 else 0.6
	end
	for _, l in linhas do
		l.linha.Visible = raridade == nil or l.raridade == raridade
	end
	if listaCraques then
		listaCraques.CanvasPosition = Vector2.zero
	end
	pintarProximo()
end
local function botaoFiltro(id, rotulo, cor, ordem)
	local b = novo("TextButton", { LayoutOrder = ordem, Size = UDim2.new(1 / 7, -6, 1, 0), BackgroundColor3 = cor, BorderSizePixel = 0, Text = rotulo, FontFace = Interface.FONTE, TextSize = 16, TextColor3 = BRANCO }, barraFiltros)
	novo("UIStroke", { Color = CONTORNO, Thickness = 2 }, b)
	canto(b, 9)
	filtros[id] = b
	b.Activated:Connect(function() filtrar(if id == "" then nil else id) end)
end
botaoFiltro("", "TODOS", CINZA, 0)
for i, id in Config.OrdemRaridades do
	botaoFiltro(id, Config.Raridades[id].nome, Config.Raridades[id].cor:Lerp(CONTORNO, 0.25), i)
end

-- sao mais de 100 linhas: so monta quando o dono abre esta pagina
local function montarCraques()
	if listaCraques then
		return
	end
	listaCraques = lista(pagCraques, { Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 0, 1, -96) })
	for i, c in Config.Craques do
		local r = Config.Raridades[c.raridade]
		local f = linha(listaCraques, r.ordem * 1000 + i)
		texto(f, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -440, 1, 0), Text = c.nome, TextColor3 = r.cor, TextTruncate = Enum.TextTruncate.AtEnd })
		local atributo = "Tem_" .. c.id
		local function enviar(n)
			remoto:FireServer("Craque", c.id, n)
		end
		local sai = chapa(f, "", -10, 150, CINZA, function()
			remoto:FireServer("Proximo", if jogador:GetAttribute("PainelProximo") == c.id then false else c.id)
		end)
		chapa(f, "+1", -170, 54, VERDE, function() enviar((jogador:GetAttribute(atributo) or 0) + 1) end)
		campoNumero(f, atributo, -230, 110, enviar)
		chapa(f, "-1", -346, 54, CINZA, function() enviar((jogador:GetAttribute(atributo) or 0) - 1) end)
		linhas[c.id] = { linha = f, sai = sai, raridade = c.raridade }
	end
	filtrar(filtro)
end

-- rodape: o que fazer com o teste --------------------------------------
-- os botoes que apagam algo pedem um segundo toque
local function confirmar(rotulo, x, largura, cor, acao)
	local b = Interface.botao(janela, { Name = acao, Text = rotulo, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x, 1, -12), Size = UDim2.fromOffset(largura, 56) }, cor, 18)
	local pedido = 0
	b.Activated:Connect(function()
		if os.clock() - pedido < 3 then
			pedido = 0
			b.Text = rotulo
			remoto:FireServer(acao)
			return
		end
		local agora = os.clock()
		pedido = agora
		b.Text = "TOQUE DE NOVO"
		task.delay(3, function()
			if pedido == agora then
				pedido = 0
				b.Text = rotulo
			end
		end)
	end)
	return b
end
confirmar("COMEÇAR DO ZERO", 16, 250, LARANJA, "Zerar")
local voltar = confirmar("VOLTAR AO MEU PROGRESSO", 276, 310, AZUL, "Voltar")
local guardar = confirmar("GUARDAR", 596, 248, VERMELHO, "Guardar")

local function atualizarTeste()
	versaoAviso += 1
	situacao()
	local teste = jogador:GetAttribute("ModoTeste") == true
	voltar.BackgroundColor3 = if teste then AZUL else CINZA
	guardar.BackgroundColor3 = if teste then VERMELHO else CINZA
	abrir.Text = if teste then "TESTE" else "PAINEL"
	abrir.BackgroundColor3 = if teste then LARANJA else ROXO
end
jogador:GetAttributeChangedSignal("ModoTeste"):Connect(atualizarTeste)
jogador:GetAttributeChangedSignal("PainelProximo"):Connect(pintarProximo)
remoto.OnClientEvent:Connect(function(ok, mensagem)
	if mensagem then
		avisar(mensagem, if ok then VERDE else VERMELHO)
	end
end)

-- abrir, fechar e tamanho ------------------------------------------------
local function trocarAba(id)
	if id == "Craques" then
		montarCraques()
	end
	for outro, p in paginas do
		p.Visible = outro == id
		abas[outro].BackgroundColor3 = if outro == id then AZUL else CINZA
	end
end
for id, b in abas do
	b.Activated:Connect(function() trocarAba(id) end)
end
local contexto = novo("InputContext", { Name = "ContextoPainel", Priority = 3000, Sink = true, Enabled = false }, gui)
local acaoFechar = novo("InputAction", { Name = "Fechar", Type = Enum.InputActionType.Bool }, contexto)
novo("InputBinding", { KeyCode = Enum.KeyCode.ButtonB }, acaoFechar)
local function mostrarJanela(sim)
	janela.Visible, contexto.Enabled = sim, sim
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = if sim then fechar else nil
	end
end
abrir.Activated:Connect(function() mostrarJanela(not janela.Visible) end)
fechar.Activated:Connect(function() mostrarJanela(false) end)
acaoFechar.Pressed:Connect(function() mostrarJanela(false) end)
jogador:GetAttributeChangedSignal("Chutando"):Connect(function() mostrarJanela(false) end)

local function mostrarAbrir()
	abrir.Visible = not jogador.PlayerGui:GetAttribute("HUDOculto") and not jogador.PlayerGui:GetAttribute("OfertaAberta")
end
jogador.PlayerGui:GetAttributeChangedSignal("HUDOculto"):Connect(mostrarAbrir)
jogador.PlayerGui:GetAttributeChangedSignal("OfertaAberta"):Connect(mostrarAbrir)
mostrarAbrir()
local function ajustar()
	local tela = gui.AbsoluteSize
	if tela.X < 1 or tela.Y < 1 then
		return
	end
	local base = math.min(tela.X / 1280, tela.Y / 720)
	-- no celular vai para a direita, onde o placar nao chega; no PC ali fica a lista de jogadores
	local toque = Interface.modoToque(tela.Y)
	local tv = GuiService:IsTenFootInterface() or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	escalaAbrir.Scale = if toque then math.clamp(base,0.52,0.75) else math.clamp(base*Interface.fator(tela.Y),0.6,1.2)
	abrir.AnchorPoint = Vector2.new(if toque then 1 else 0, 0)
	abrir.Position = if toque then UDim2.new(1,-6,0,if tela.X<tela.Y then 44 else 6) elseif tv then UDim2.fromScale(0.04,0.04) else UDim2.fromOffset(14,4)
	local s = math.min(math.max(base * 0.95, 0.7), (tela.X - 16) / LARGURA)
	escala.Scale = s
	janela.Size = UDim2.fromOffset(LARGURA, math.min(ALTURA, (tela.Y - 16) / s))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ajustar)
ajustar()
trocarAba("Valores")
pintarProximo()
atualizarTeste()
