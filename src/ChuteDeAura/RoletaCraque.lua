-- Roleta da revelacao: antes de parar no craque, silhuetas de outros craques do mesmo campo trocam cada vez mais devagar,
-- cada uma com a raridade e o "1 em X" dela. Depois carimba a raridade do craque, com o "1 em X" dele subindo embaixo, e cuida do cartao final.
--   local cena = RoletaCraque.nova(craque, ui, placar, efeitos)   no comeco do ovo: monta as silhuetas aos poucos
--   cena:abrir(centro)                       miolo de luz quando a casca estoura
--   local gasto = cena:girar(ctx)            roda a roleta e devolve os segundos usados (0 se nao houver silhueta pronta)
--   cena:sombra()                            silhueta do craque de verdade (quem chama anima e destroi)
--   cena:parar(tempo, aoSubir)               carimba a raridade do craque e sobe o "1 em X" dele sozinho (os dois sao opcionais).
--                                            tempo = segundos ate o clarao; aoSubir(k, cor, virou, fim) a cada passo da subida
--   cena:cartao(r, curto)                    nome, raridade, "1 em X", selo e ganhos, um de cada vez
--   cena:limpar()                            apaga tudo; pode chamar mais de uma vez
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local Config = require(script.Parent.Config)
local Interface = require(script.Parent.Interface)
local Modelos = require(script.Parent.Modelos)
local AnimaCraque = require(script.Parent.AnimaCraque)
local PlacarSorte = require(script.Parent.PlacarSorte)
local TelaExtra = require(script.Parent.TelaExtra)

local RoletaCraque = {}
RoletaCraque.__index = RoletaCraque

-- >>> AJUSTE AQUI <<<
RoletaCraque.Parada = { 1.6, 1.9, 2.2, 2.5, 2.9, 1.5 } -- segundos parado no craque antes de mostrar; o resto do Config.tempoSilhueta e da roleta
RoletaCraque.Subida = { 0.85, 1.15, 1.45, 1.7, 2.1, 0.5 } -- segundos do "1 em X" subindo, dentro da Parada (o Secreto so tem 1 s nessa parte da cena dele)
RoletaCraque.EsperaSubida = 0.22 -- a raridade bate primeiro, depois o numero comeca a subir
RoletaCraque.LerNumero = 0.28 -- minimo de segundos com o numero final parado na tela
RoletaCraque.ChanceRoleta = 0.6 -- tamanho do "1 em X" enquanto a roleta gira (1 = o da subida)
RoletaCraque.Trocas = { 8, 10, 11, 12, 15, 17 } -- quantas silhuetas passam, por raridade (comum a secreto)
RoletaCraque.Freio = 1.2 -- cada silhueta fica este tanto a mais que a anterior
RoletaCraque.Escala = 1.25 -- tamanho das silhuetas
-- de que lugares da lista do campo saem as silhuetas (1 = mais facil, 20 = mais raro). A primeira e a ultima a passar.
RoletaCraque.Grupos = { { 17, 20 }, { 12, 16 }, { 7, 11 }, { 1, 6 }, { 1, 20 } }

local BRANCO, CONTORNO = Color3.new(1, 1, 1), Color3.fromRGB(12, 12, 30)
local OURO = Color3.fromRGB(255, 215, 60)
local POP = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local BATE = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
-- instante da comemoracao em que o contorno fica mais facil de reconhecer
local POSE = {
	salto = 0.95, dedos_ceu = 0.6, bracos_cruzados = 0.6, samba = 0.3, deslize = 0.95, robo = 0.75, meditar = 0.9, aviao = 0.3,
	coracao = 0.5, soco = 1.5, mortal = 1.1, silencio = 0.5, embala = 0.4, dancinha = 0.3, reverencia = 1.4,
}
local TAM_NOME = 54
local rng = Random.new()

-- momentos de cada troca, em segundos: comeca rapido e freia. A ultima posicao e a parada no craque.
function RoletaCraque.tempos(trocas, duracao)
	local soma = 0
	for i = 1, trocas do
		soma += RoletaCraque.Freio ^ (i - 1)
	end
	local lista, t = {}, 0
	for i = 1, trocas do
		lista[i] = t
		t += duracao * RoletaCraque.Freio ^ (i - 1) / soma
	end
	lista[trocas + 1] = duracao
	return lista
end

-- craques do mesmo campo, sem o sorteado e com poses diferentes entre si. O primeiro e sempre um dos mais raros.
function RoletaCraque.sosias(craque)
	local ids = Config.Campos[craque.campo or 1]
	local lista, usados, poses = {}, { [craque.id] = true }, {}
	for _, faixa in RoletaCraque.Grupos do
		local livres, diferentes = {}, {}
		for i = faixa[1], math.min(faixa[2], #ids) do
			if not usados[ids[i]] then
				table.insert(livres, ids[i])
				if not poses[AnimaCraque.festa(ids[i])] then
					table.insert(diferentes, ids[i])
				end
			end
		end
		local de = if #diferentes > 0 then diferentes else livres
		if #de > 0 then
			local id = de[rng:NextInteger(1, #de)]
			usados[id], poses[AnimaCraque.festa(id)] = true, true
			table.insert(lista, id)
		end
	end
	return lista
end

-- textos --------------------------------------------------------------
local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end
local function texto(pai, props, traco)
	local t = novo("TextLabel", { BackgroundTransparency = 1, FontFace = Interface.FONTE, TextColor3 = BRANCO, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false }, pai)
	for k, v in props do
		t[k] = v
	end
	novo("UIStroke", { Color = CONTORNO, Thickness = traco, LineJoinMode = Enum.LineJoinMode.Round }, t)
	return t, novo("UIScale", {}, t)
end
-- so a parte do numero leva a cor da raridade
local function textoChance(n, cor)
	return `1 em <font color="#{cor:ToHex()}">{(Config.textoUmEm(n):gsub("^1 em ", ""))}</font>`
end
-- numero da subida com 2 algarismos valendo (1.234 vira 1.200): poucos textos diferentes, para nao encher a memoria do Tradutor
local function redondo(n)
	local casa = 10 ^ math.max(math.floor(math.log10(n)) - 1, 0)
	return math.floor(n / casa) * casa
end
local function degrade(cor)
	return ColorSequence.new(cor:Lerp(BRANCO, 0.45), cor)
end

-- string.upper nao mexe em letra com acento
local ACENTOS = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ö"] = "Ö", ["ú"] = "Ú", ["ü"] = "Ü", ["ç"] = "Ç", ["ñ"] = "Ñ" }
local function maiusculas(nome)
	return (string.upper(nome):gsub(utf8.charpattern, ACENTOS))
end

-- o cartao final fica abaixo do placar e da faixa de evento, que voltam no meio dele
local tela -- uma so para o jogo todo
local function pegarTela()
	if tela and tela.gui.Parent then
		return tela
	end
	local gui = novo("ScreenGui", { Name = "RoletaCraque", ResetOnSpawn = false, DisplayOrder = 7, ScreenInsets = Enum.ScreenInsets.None, Enabled = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	tela = { gui = gui }
	tela.raridade, tela.raridadeEscala = texto(gui, { Name = "Raridade", Position = UDim2.fromScale(0.5, 0.155), Size = UDim2.fromOffset(800, 84), TextSize = 72 }, 5)
	tela.raridadeCor = novo("UIGradient", { Rotation = 90 }, tela.raridade)
	tela.chance, tela.chanceEscala = texto(gui, { Name = "Chance", Position = UDim2.fromScale(0.5, 0.235), Size = UDim2.fromOffset(900, 66), TextSize = 58, RichText = true }, 5)
	tela.nome, tela.nomeEscala = texto(gui, { Name = "Nome", Position = UDim2.fromScale(0.5, 0.25), Size = UDim2.fromOffset(1100, 66), TextSize = TAM_NOME }, 5)
	tela.grande, tela.grandeEscala = texto(gui, { Name = "RaridadeFinal", Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromOffset(900, 76), TextSize = 64 }, 6)
	tela.grandeCor = novo("UIGradient", { Rotation = 90 }, tela.grande)
	tela.ganhos, tela.ganhosEscala = texto(gui, { Name = "Ganhos", Position = UDim2.fromScale(0.5, 0.462), Size = UDim2.fromOffset(1000, 64), TextSize = 25 }, 3)
	-- o selo fica no canto do nome; cartao() mede o nome para encostar nele
	local selo = novo("Frame", { Name = "Selo", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.5, 0.12), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = OURO, Rotation = 9, BorderSizePixel = 0, Visible = false }, gui)
	novo("UICorner", { CornerRadius = UDim.new(0, 9) }, selo)
	novo("UIStroke", { Color = CONTORNO, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, selo)
	novo("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, selo)
	tela.selo, tela.seloEscala = selo, novo("UIScale", {}, selo)
	tela.seloTexto = novo("TextLabel", { BackgroundTransparency = 1, FontFace = Interface.FONTE, TextColor3 = CONTORNO, TextSize = 24, Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X }, selo)
	return tela
end

-- mostra pulando de um tamanho para o normal (final muda o tamanho normal)
function RoletaCraque:pular(rotulo, escala, de, info, final)
	local alvo = self.placar.s * (final or 1)
	rotulo.Visible, self.tela.gui.Enabled = true, true
	escala.Scale = alvo * (if self.ui.calmo then 1 else de)
	TweenService:Create(escala, info or POP, { Scale = alvo }):Play()
end
function RoletaCraque:mostrarChance(n, cor, y, de, info, final)
	local t = self.tela
	t.chance.Text, t.chance.Position = textoChance(n, cor), UDim2.fromScale(0.5, y)
	self:pular(t.chance, t.chanceEscala, de, info, final)
end

local function apagarTextos(t)
	for _, o in { t.raridade, t.chance, t.nome, t.grande, t.ganhos, t.selo } do
		o.Visible = false
	end
	t.gui.Enabled = false
end

-- montagem --------------------------------------------------------------
function RoletaCraque.nova(craque, ui, placar, efeitos)
	local self = setmetatable({ craque = craque, ui = ui, placar = placar, efeitos = efeitos, tela = pegarTela(), prontos = {}, vivo = true, subida = 0 }, RoletaCraque)
	apagarTextos(self.tela)
	return self
end

-- uma silhueta por quadro, para nao travar no meio do ovo
function RoletaCraque:preparar()
	task.spawn(function()
		for _, id in RoletaCraque.sosias(self.craque) do
			RunService.Heartbeat:Wait()
			if not self.vivo then
				return
			end
			local m = Modelos.craque(id, 1)
			if m then
				PlacarSorte.silhueta(m)
				local c = Config.craque(id)
				local festa = AnimaCraque.festa(id)
				AnimaCraque.comemorar(m, CFrame.identity, festa, POSE[festa] or 0.6) -- ja chega na roleta fazendo a pose
				table.insert(self.prontos, { modelo = m, craque = c, raridade = Config.Raridades[c.raridade], festa = festa })
			end
		end
		RunService.Heartbeat:Wait()
		if self.vivo then
			self:montarSombra()
		end
	end)
end

function RoletaCraque:montarSombra()
	if not self.minha then
		self.minha = Modelos.craque(self.craque.id, 0.3)
		PlacarSorte.silhueta(self.minha)
	end
	return self.minha
end
function RoletaCraque:sombra()
	local m = self:montarSombra()
	m.Parent = self.efeitos
	return m
end

function RoletaCraque:abrir(centro)
	if self.ui.calmo then
		return
	end
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Miolo", true, false, false, false, false
	p.Material, p.Color, p.Transparency = Enum.Material.Neon, Color3.fromRGB(255, 244, 200), 0.05
	p.Size, p.Position = Vector3.new(4.4, 5.6, 4.4), centro
	novo("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, p)
	p.Parent = self.efeitos
	TweenService:Create(p, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(9, 10.5, 9), Transparency = 1 }):Play()
	task.delay(0.3, p.Destroy, p)
end

-- roleta ------------------------------------------------------------------
-- ctx = { base = CFrame dos pes, duracao, ordem, pular = function() -> bool,
--         aoTrocar = function(cor, k) , quadro = function(k, dt, soco) }   k vai de 0 a 1
function RoletaCraque:girar(ctx)
	local lista = self.prontos
	if #lista < 3 or ctx.pular() then
		return 0
	end
	local calmo, t0 = self.ui.calmo, self.tela
	local trocas = RoletaCraque.Trocas[ctx.ordem] or 6
	if calmo then
		trocas = math.ceil(trocas / 2)
	end
	local tempos = RoletaCraque.tempos(trocas, ctx.duracao)
	local t, i, soco = 0, 0, 0
	local atual, anterior, indice, inicio
	while t < ctx.duracao and not ctx.pular() do
		if i < trocas and t >= tempos[i + 1] then
			i += 1
			-- nunca repete a que esta na tela; a ultima e sempre a mais rara, para dar esperanca
			local sorteio
			if i == trocas then
				sorteio = 1
			else
				repeat
					sorteio = rng:NextInteger(1, #lista)
				until sorteio ~= indice and not (i == trocas - 1 and sorteio == 1)
			end
			if anterior then
				anterior.modelo.Parent = nil
			end
			anterior, atual, indice, inicio = atual, lista[sorteio], sorteio, t
			atual.modelo:ScaleTo(0.2)
			AnimaCraque.comemorar(atual.modelo, ctx.base, atual.festa, POSE[atual.festa] or 0.6)
			atual.modelo.Parent = self.efeitos
			local cor = atual.raridade.cor
			t0.raridade.Text, t0.raridadeCor.Color = atual.raridade.nome, degrade(cor)
			self:pular(t0.raridade, t0.raridadeEscala, 0.45)
			self:mostrarChance(atual.craque.umEm, cor, 0.225, 0.45 * RoletaCraque.ChanceRoleta, POP, RoletaCraque.ChanceRoleta)
			soco = 1
			ctx.aoTrocar(cor, i / trocas)
		end
		-- a nova cresce dos pes na frente da antiga, que so sai quando ja esta coberta
		local cresce = math.min(0.12, (tempos[i + 1] - tempos[i]) * 0.75)
		local k = math.clamp((t - inicio) / cresce, 0, 1)
		atual.modelo:ScaleTo(RoletaCraque.Escala * (0.16 + 0.84 * TweenService:GetValue(k, Enum.EasingStyle.Back, Enum.EasingDirection.Out)))
		AnimaCraque.comemorar(atual.modelo, ctx.base, atual.festa, (POSE[atual.festa] or 0.6) + t - inicio)
		if anterior and k >= 0.75 then
			if anterior ~= atual then
				anterior.modelo.Parent = nil
			end
			anterior = nil
		end
		local dt = RunService.RenderStepped:Wait()
		t += dt
		soco *= math.exp(-11 * dt)
		ctx.quadro(math.min(t / ctx.duracao, 1), dt, if calmo then 0 else soco)
	end
	for _, s in lista do
		s.modelo.Parent = nil
	end
	t0.raridade.Visible, t0.chance.Visible = false, false
	return t
end

-- parada e cartao -----------------------------------------------------------
function RoletaCraque:parar(tempo, aoSubir)
	local t, raridade = self.tela, Config.Raridades[self.craque.raridade]
	t.raridade.Text, t.raridadeCor.Color = raridade.nome, degrade(raridade.cor)
	self:pular(t.raridade, t.raridadeEscala, 2.1, BATE)
	if self.craque.umEm < math.huge then -- premio de index e do grupo nao tem chance de sair em gol
		self:subir(self.craque.umEm, raridade.ordem, tempo, aoSubir)
	end
end

-- o "1 em X" sobe de 1 ate a chance do craque. Cada raridade que ele passa troca a cor e da um tranco.
function RoletaCraque:subir(alvo, ordem, tempo, aoSubir)
	self.subida += 1
	local vez, t = self.subida, self.tela
	local espera, duracao = RoletaCraque.EsperaSubida, RoletaCraque.Subida[ordem] or 1
	if tempo then -- aparelho travou na roleta: sobe mais depressa em vez de cortar no meio
		duracao = math.clamp(tempo - espera - RoletaCraque.LerNumero, 0.2, duracao)
	end
	local cor = PlacarSorte.corUmEm(1)
	self:mostrarChance(1, cor, 0.235, 0.3)
	task.spawn(function()
		local passou, n, ultimo = -espera, 1, 0
		while n < alvo do
			passou += RunService.RenderStepped:Wait()
			-- quem corta a cena apaga a raridade: o numero nao pode voltar sozinho para a tela
			if not self.vivo or self.subida ~= vez or not t.raridade.Visible or not t.gui.Enabled then
				return
			end
			local k = math.clamp(passou / duracao, 0, 1)
			-- multiplica em vez de somar: passa um tempo parecido em cada raridade e freia no fim
			local novoN = if k >= 1 then alvo else math.max(math.min(redondo(alvo ^ (1 - (1 - k) ^ 1.6)), alvo - 1), 1)
			if novoN > n then
				n = novoN
				local corN = PlacarSorte.corUmEm(n)
				local virou, fim = corN ~= cor, n >= alvo
				cor = corN
				if virou or fim then
					self:mostrarChance(n, cor, 0.235, if fim then 1.5 else 1.25, if fim then BATE else POP)
				else
					t.chance.Text = textoChance(n, cor)
				end
				if aoSubir and (virou or fim or passou - ultimo >= 0.06) then
					ultimo = passou
					aoSubir(k, cor, virou, fim)
				end
			end
		end
	end)
end

function RoletaCraque:cartao(r, curto)
	local t, craque = self.tela, self.craque
	local raridade = Config.Raridades[craque.raridade]
	self.subida += 1 -- para a contagem, se ainda estiver subindo
	apagarTextos(t)
	t.nome.Text = maiusculas(craque.nome)
	t.grande.Text, t.grandeCor.Color = raridade.nome, degrade(raridade.cor)
	t.ganhos.Text = `+{TelaExtra.curto(r.moedas)} 💵  +{r.cristais} 💎\n"{craque.bordao}"`
	t.seloTexto.Text = if r.novo then "NOVO!" else `x{r.quantidade}`
	t.selo.BackgroundColor3 = if r.novo then OURO else Color3.fromRGB(205, 215, 230)
	local function em(segundos, f)
		task.delay(if curto then 0 else segundos, function()
			if self.vivo then
				f()
			end
		end)
	end
	em(0.12, function() self:pular(t.nome, t.nomeEscala, 0.4, BATE) end)
	em(0.42, function() self:pular(t.grande, t.grandeEscala, 1.9, BATE) end)
	if craque.umEm < math.huge then
		em(0.58, function() self:mostrarChance(craque.umEm, raridade.cor, 0.402, 1.6, BATE, 0.72) end)
	end
	em(0.72, function()
		local medida = Instance.new("GetTextBoundsParams")
		medida.Text, medida.Font, medida.Size, medida.Width = t.nome.Text, Interface.FONTE, TAM_NOME, 1100
		local ok, tamanho = pcall(TextService.GetTextBoundsAsync, TextService, medida)
		if self.vivo then
			t.selo.Position = UDim2.new(0.5, ((if ok then tamanho.X else 500) / 2 + 14) * self.placar.s, 0.23, 0)
			self:pular(t.selo, t.seloEscala, 2.2, BATE)
		end
	end)
	em(0.9, function() self:pular(t.ganhos, t.ganhosEscala, 0.6, BATE) end)
end

function RoletaCraque:limpar()
	if not self.vivo then
		return
	end
	self.vivo = false
	apagarTextos(self.tela)
	for _, s in self.prontos do
		s.modelo:Destroy()
	end
	table.clear(self.prontos)
	if self.minha then
		self.minha:Destroy()
		self.minha = nil
	end
end

return RoletaCraque
