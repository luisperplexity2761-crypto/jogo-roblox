-- Ofertas de boost no momento certo do jogo. O Cliente avisa o momento; aqui decidimos se mostra.
--   Ofertas.naBarra(perto, carregando)   a cada quadro: cartao do Chute ao lado da barra
--   Ofertas.espaco(campo)                a bola entrou no espaco: pop-up da Sorte
--   Ofertas.gol(moedas)                  o gol pagou: pop-up do Dinheiro
--   Ofertas.esconder(id)                 acabou o momento
-- Quem minimiza, recusa ou deixa passar ve so uma caixinha no alto; tocar nela abre o pop-up de novo.
local GuiService = game:GetService("GuiService")
local Marketplace = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Boosts = require(script.Parent.Boosts)
local BoostsUI = require(script.Parent.BoostsUI)
local Config = require(script.Parent.Config)
local Interface = require(script.Parent.Interface)
local Kit = require(script.Parent.Kit)

-- >>> AJUSTE AQUI <<<
local TAMANHO = 0.78 -- dos pop-ups da Sorte e do Dinheiro; 1 = gigante
local DESCANSO = 180 -- segundos ate o pop-up do mesmo tipo abrir sozinho outra vez
local RECUSOU = 600 -- o mesmo, para quem tocou no X
local DURA = { Sorte = 8, Moedas = 7 } -- segundos aberto; depois vira caixinha

local Ofertas = {}
local jogador = Players.LocalPlayer
local telaGui = jogador:WaitForChild("PlayerGui")
local VERDE, LARANJA, VERMELHO, AZUL = Color3.fromRGB(40, 185, 75), Color3.fromRGB(240, 130, 20), Color3.fromRGB(225, 25, 60), Color3.fromRGB(30, 125, 235)
local MEIO = Vector2.new(0.5, 0.5)
local gui = Kit.novo("ScreenGui", { Name = "Ofertas", ResetOnSpawn = false, DisplayOrder = 8, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, telaGui)
local cartoes, livreEm = {}, {} -- id -> pecas; id -> quando pode abrir sozinho de novo
local naMao = {} -- id -> aberto por um toque na caixinha: nao some sozinho
local frases = {} -- id -> funcao que monta o texto

local caixinhas = Kit.novo("Frame", { Name = "Caixinhas", BackgroundTransparency = 1, Size = UDim2.fromOffset(500, 60) }, gui)
local listaCaixinhas = Kit.novo("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, caixinhas)
local escalaCaixinhas = Kit.novo("UIScale", {}, caixinhas)

local function compacto()
	return Interface.modoToque(gui.AbsoluteSize.Y) or gui.AbsoluteSize.X<850
end
local contextoVoltar = Kit.novo("InputContext",{Priority=2300,Enabled=false,Sink=true},gui)
local voltar = Kit.novo("InputAction",{Type=Enum.InputActionType.Bool},contextoVoltar)
Kit.novo("InputBinding",{KeyCode=Enum.KeyCode.ButtonB},voltar)
local function sincronizar()
	gui.Enabled = not telaGui:GetAttribute("HUDOculto")
	local aberto
	for _,c in cartoes do
		if c.f.Visible and gui.Enabled and (c.grande or compacto()) then aberto=c break end
	end
	telaGui:SetAttribute("OfertaAberta",aberto~=nil)
	contextoVoltar.Enabled=aberto~=nil
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		if aberto then
			GuiService.SelectedObject=aberto.f.Corpo.Minimizar
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
			GuiService.SelectedObject=nil
		end
	end
end
telaGui:GetAttributeChangedSignal("HUDOculto"):Connect(sincronizar)
local function ajustar()
	local tela = gui.AbsoluteSize
	if tela.Y < 1 then
		return
	end
	local toque = Interface.modoToque(tela.Y)
	local base = math.min(tela.X / 1280, tela.Y / 720)
	local tv=GuiService:IsTenFootInterface() or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	local s=math.clamp(base*(if tv then 0.82 else 0.72),0.50,1.6)
	for _,c in cartoes do
		if c.grande or compacto() then
			local w,h=if c.grande then 780 else 286,if c.grande then 400 else 262
			c.escala.Scale=math.min((tela.X-30)/w,(tela.Y-32)/h,if c.grande then math.max(0.56,base*TAMANHO) else 1)
			c.f.AnchorPoint=MEIO
			c.f.Position=UDim2.fromScale(0.5,0.5)
		else
			c.f.AnchorPoint=Vector2.new(0,1)
			c.escala.Scale=math.clamp((tela.X*(if tv then 0.46 else 0.5)-528*s-22)/296,0.42,s)
			c.f.Position=UDim2.new(0.5,212*s,1,if tv then -tela.Y*0.04 else -14)
		end
	end
	local estreito=compacto() or tv
	escalaCaixinhas.Scale = if estreito then math.min(tela.X/780,math.clamp(base,0.52,1)) else s
	listaCaixinhas.FillDirection = Enum.FillDirection.Horizontal
	listaCaixinhas.HorizontalAlignment = if estreito then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left
	if estreito then
		local chute=if toque then math.min(math.clamp(base,0.60,1.14),tela.X/(if tela.X<tela.Y then 660 else 610)) else s
		caixinhas.AnchorPoint=Vector2.new(0.5,1)
		caixinhas.Position=UDim2.new(0.5,0,1,-math.ceil(80*chute+13+(if tv then tela.Y*0.04 else 8)))
	else
		caixinhas.AnchorPoint=Vector2.zero
		caixinhas.Position=UDim2.fromOffset(14,2+76*s)
	end
	sincronizar()
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ajustar)

-- com uma janela, a lista de campos ou a cadeira na tela, as caixinhas saem
task.spawn(function()
	local tela = telaGui:WaitForChild("ChuteDeAura")
	local function conferir()
		caixinhas.Visible = not tela:GetAttribute("JanelaAberta") and not tela:GetAttribute("ListaAreas") and not telaGui:GetAttribute("OfertaAberta") and not tela:GetAttribute("EmChute")
	end
	telaGui:GetAttributeChangedSignal("OfertaAberta"):Connect(conferir)
	for _, nome in { "JanelaAberta", "ListaAreas", "EmChute" } do
		tela:GetAttributeChangedSignal(nome):Connect(conferir)
	end
	conferir()
end)

local function aVenda(id) -- o proximo nivel, se der para comprar aqui
	local tipo = Boosts.achar(id)
	local nivel = Boosts.proximo(jogador, tipo)
	return if nivel and BoostsUI.pode(tipo, nivel) then nivel else nil
end

local function pintar(id)
	local c, tipo, nivel = cartoes[id], Boosts.achar(id), aVenda(id)
	if not nivel then -- comprou tudo ou nao pode comprar aqui
		c.f.Visible, c.caixinha.Visible = false, false
		return false
	end
	local direto, soma = BoostsUI.oferta(tipo)
	local preco = BoostsUI.preco(nivel)
	c.titulo.Text = `{tipo.nome} x{(direto or nivel).vezes}!`
	c.resumo.Text = `{tipo.nome} x{nivel.vezes}\n` .. (if preco then `{preco} Robux` else "VER")
	c.nivel.Text = `x{nivel.vezes}\n` .. (if preco then `{preco} Robux` else "COMPRAR")
	c.direto.Visible = direto ~= nil
	if direto then
		c.direto.Text = `x{direto.vezes} DIRETO\nde {soma} por {BoostsUI.preco(direto)} Robux`
	end
	if c.grande then
		c.nivel.Size = UDim2.fromOffset(if direto then 164 else 452, 96)
	end
	c.teste.Visible = nivel.id == 0
	return true
end

local function fechar(id)
	local c = cartoes[id]
	c.versao += 1
	c.f.Visible = false
	naMao[id] = nil
end
local function minimizar(id, recusou)
	fechar(id)
	livreEm[id] = os.clock() + (if recusou then RECUSOU else DESCANSO)
	cartoes[id].caixinha.Visible = pintar(id)
end
voltar.Pressed:Connect(function()
	for id,c in cartoes do if c.f.Visible then minimizar(id) end end
end)
local function mostrar(id)
	local c = cartoes[id]
	if not pintar(id) then
		return false
	end
	c.versao += 1
	c.caixinha.Visible = false
	if c.grande or compacto() then
		for outro, d in cartoes do -- um de cada vez
			if outro ~= id and d.f.Visible then
				if d.grande or naMao[outro] then
					minimizar(outro)
				else
					fechar(outro)
				end
			end
		end
	end
	if frases[id] then
		c.frase.Text = frases[id]()
	end
	c.f.Visible = true
	if not Kit.calmo then
		c.pulo.Scale = 0.7
		TweenService:Create(c.pulo, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	return true
end

local function criar(ordem, id, grande)
	local tipo = Boosts.achar(id)
	local tamanho = if grande then Vector2.new(780, 400) else Vector2.new(286, 236)
	local f = Kit.novo("Frame", { Name = id, AnchorPoint = if grande then Vector2.new(0.5, 0) else Vector2.new(0, 1), Size = UDim2.fromOffset(tamanho.X, tamanho.Y), BackgroundTransparency = 1, Visible = false }, gui)
	local escala = Kit.novo("UIScale", {}, f)
	local p = Kit.placa(f, Kit.CORES[tipo.cor], { Name = "Corpo", Active = true, AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, { studs = 0.55, borda = if grande then 6 else 4, anel = if grande then 5 else 3, raio = 14 })
	local pulo = Kit.novo("UIScale", { Name = "Pulo" }, p)
	local c = { f = f, escala = escala, pulo = pulo, grande = grande, versao = 0 }
	if grande then
		Kit.raios(p, 380, UDim2.fromOffset(152, 196))
		Kit.flutuar(Kit.icone(p, tipo.icone, { AnchorPoint = MEIO, Position = UDim2.fromOffset(152, 196), Size = UDim2.fromOffset(236, 236) }))
		c.titulo = Kit.texto(p, { Name = "Titulo", Position = UDim2.fromOffset(300, 20), Size = UDim2.fromOffset(322, 74), TextSize = 58, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left })
		c.frase = Kit.texto(p, { Name = "Frase", Position = UDim2.fromOffset(300, 104), Size = UDim2.fromOffset(456, 144), TextSize = 25, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
		c.nivel = Kit.botao(p, { Name = "Nivel", Position = UDim2.fromOffset(300, 284), Size = UDim2.fromOffset(164, 96) }, VERDE, 26)
		c.direto = Kit.botao(p, { Name = "Direto", Position = UDim2.fromOffset(478, 284), Size = UDim2.fromOffset(278, 96) }, LARANJA, 26)
		c.teste = Kit.texto(p, { Name = "Teste", Position = UDim2.fromOffset(300, 254), Size = UDim2.fromOffset(456, 24), TextSize = 16, Text = "Studio: a compra aqui é um teste grátis" })
	else
		Kit.flutuar(Kit.icone(p, tipo.icone, { AnchorPoint = MEIO, Position = UDim2.fromOffset(50, 48), Size = UDim2.fromOffset(78, 78) }))
		c.titulo = Kit.texto(p, { Name = "Titulo", Position = UDim2.fromOffset(92, 14), Size = UDim2.fromOffset(106, 30), TextSize = 26, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left })
		c.frase = Kit.texto(p, { Name = "Frase", Position = UDim2.fromOffset(92, 46), Size = UDim2.fromOffset(184, 40), TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = tipo.texto })
		c.direto = Kit.botao(p, { Name = "Direto", Position = UDim2.fromOffset(12, 94), Size = UDim2.new(1, -24, 0, 66) }, LARANJA, 19)
		c.nivel = Kit.botao(p, { Name = "Nivel", Position = UDim2.fromOffset(12, 168), Size = UDim2.new(1, -24, 0, 56) }, VERDE, 18)
		c.teste = Kit.texto(p, { Name = "Teste", Position = UDim2.fromOffset(0, -30), Size = UDim2.new(1, -90, 0, 20), TextSize = 14, Text = "Studio: teste grátis" })
	end
	-- X recusa, traco minimiza: os dois deixam a caixinha no alto
	local lado = if grande then Vector2.new(60, 56) else Vector2.new(42, 40)
	local x, rotulo, face = Kit.botao(p, { Name = "Fechar", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if grande then -12 else 10, 0, if grande then 12 else -10), Size = UDim2.fromOffset(lado.X, lado.Y), ZIndex = 4 }, VERMELHO, 24)
	rotulo.Visible = false
	Kit.icone(face, "fechar", { AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6) })
	local menos, _, faceMenos = Kit.botao(p, { Name = "Minimizar", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if grande then -80 else -38, 0, if grande then 12 else -10), Size = UDim2.fromOffset(lado.X, lado.Y), ZIndex = 4, Text = "" }, AZUL, 24)
	local traco = Kit.novo("Frame", { Name = "Traco", AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(0.46, 0.16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, faceMenos)
	Kit.canto(traco, 3)
	Kit.borda(traco, 2.5)
	x.Activated:Connect(function() minimizar(id, true) end)
	menos.Activated:Connect(function() minimizar(id) end)
	c.nivel.Activated:Connect(function()
		local nivel = Boosts.proximo(jogador, tipo)
		if nivel then
			BoostsUI.comprar(tipo, nivel)
		end
	end)
	c.direto.Activated:Connect(function()
		local direto = BoostsUI.oferta(tipo)
		if direto then
			BoostsUI.comprar(tipo, direto)
		end
	end)

	-- caixinha do alto
	local caixa = Kit.novo("TextButton", { Name = id, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, LayoutOrder = ordem, Size = UDim2.fromOffset(160, 60), Visible = false }, caixinhas)
	local corpo = Kit.placa(caixa, Kit.CORES[tipo.cor], { Name = "Corpo", AnchorPoint = MEIO, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, { studs = 0.6, borda = 3, raio = 9 })
	Kit.icone(corpo, tipo.icone, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(46, 46) })
	c.resumo = Kit.texto(corpo, { Name = "Resumo", Position = UDim2.fromOffset(52, 5), Size = UDim2.new(1, -58, 1, -10), TextSize = 22, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left })
	Kit.animar(caixa, corpo)
	caixa.Activated:Connect(function()
		if mostrar(id) then
			naMao[id] = true
		end
	end)
	c.caixinha = caixa
	cartoes[id] = c
	c.f:GetPropertyChangedSignal("Visible"):Connect(sincronizar)
end
criar(1, "Chute", false)
criar(2, "Sorte", true)
criar(3, "Moedas", true)
ajustar()

function Ofertas.esconder(id)
	if cartoes[id].f.Visible and not naMao[id] then
		minimizar(id)
	end
end
local function grandeAberto()
	return cartoes.Sorte.f.Visible or cartoes.Moedas.f.Visible
end
-- o momento chegou: abre sozinho so de vez em quando
local function oferecer(id, frase)
	frases[id] = frase
	if os.clock() < (livreEm[id] or 0) or cartoes[id].f.Visible or not mostrar(id) then
		return
	end
	local c = cartoes[id]
	local v = c.versao
	task.delay(DURA[id], function()
		if c.versao == v then
			minimizar(id)
		end
	end)
end

-- comprou: o pop-up sai da frente; o cartao do chute e as caixinhas passam para o proximo nivel
local function repintar()
	for id, c in cartoes do
		if c.f.Visible or c.caixinha.Visible then
			pintar(id)
		end
	end
end
for _, nome in Boosts.Atributos do
	jogador:GetAttributeChangedSignal(nome):Connect(function()
		for id, c in cartoes do
			if c.f.Visible and c.grande and (nome == "Boost" .. id or nome == "BoostTudo") then
				fechar(id)
				livreEm[id] = os.clock() + DESCANSO
			end
		end
		repintar()
	end)
end
BoostsUI.aoMudarPreco(repintar)
-- abriu a compra do Roblox e desistiu: guarda na caixinha
Marketplace.PromptProductPurchaseFinished:Connect(function(_, passeId, comprou)
	if comprou then
		return
	end
	for id, c in cartoes do
		for _, passe in Boosts.passesDe(Boosts.achar(id)) do
			if passe.id > 0 and passe.id == passeId and c.f.Visible then
				minimizar(id)
			end
		end
	end
end)

function Ofertas.naBarra(perto, carregando)
	if carregando then -- comecou outro chute: a tela fica livre
		for id, c in cartoes do
			if c.grande and c.f.Visible then
				minimizar(id)
			end
		end
	end
	local c = cartoes.Chute
	if compacto() and perto and not carregando and not naMao.Chute and not c.f.Visible and not c.caixinha.Visible then
		c.caixinha.Visible=pintar("Chute")
	end
	local quer = naMao.Chute or (not compacto() and perto and not grandeAberto() and os.clock() >= (livreEm.Chute or 0))
	if quer and not c.f.Visible then
		if not mostrar("Chute") then
			livreEm.Chute = os.clock() + 3 -- nada para vender agora: confere de novo daqui a pouco
		end
	elseif not quer and c.f.Visible then
		fechar("Chute")
	end
end

local function virgula(n)
	return (string.format(if n < 10 then "%.1f" else "%.0f", n):gsub("%.", ","))
end
-- a mesma conta que o servidor usa no sorteio
local function epicoOuMelhor(campo, sorte)
	local total = 0
	for id, chance in Config.chancesCampo(campo, sorte) do
		if Config.Raridades[Config.craque(id).raridade].ordem >= 3 then
			total += chance
		end
	end
	return virgula(total * 100) .. "%"
end
function Ofertas.espaco(campo)
	if not aVenda("Sorte") then
		return
	end
	oferecer("Sorte", function()
		local tipo = Boosts.achar("Sorte")
		local agora, nivel = Boosts.vezes(jogador, "Sorte"), Boosts.proximo(jogador, tipo)
		local sorte = jogador:GetAttribute("MultSorte") or 1
		local partes = { `hoje {epicoOuMelhor(campo, sorte)}`, `x{nivel.vezes}: {epicoOuMelhor(campo, sorte * nivel.vezes / agora)}` }
		if tipo.direto.vezes > nivel.vezes then
			table.insert(partes, `x{tipo.direto.vezes}: {epicoOuMelhor(campo, sorte * tipo.direto.vezes / agora)}`)
		end
		return `Chance de Épico ou melhor no gol, sem contar a altura:\n{table.concat(partes, "  •  ")}\nVale a partir do próximo chute. Lista completa em CRAQUES.`
	end)
end
function Ofertas.gol(moedas)
	if moedas <= 0 or not aVenda("Moedas") then
		return
	end
	local naHora = Boosts.vezes(jogador, "Moedas") -- o boost que valia neste gol
	oferecer("Moedas", function()
		local tipo = Boosts.achar("Moedas")
		local nivel = Boosts.proximo(jogador, tipo)
		local function com(vezes)
			return Interface.curto(moedas * vezes / naHora)
		end
		local frase = `Seu último gol rendeu {Interface.curto(moedas)} moedas.\nCom x{nivel.vezes} renderia {com(nivel.vezes)}`
		return frase .. (if tipo.direto.vezes > nivel.vezes then ` e com x{tipo.direto.vezes}, {com(tipo.direto.vezes)}!` else "!")
	end)
end

return Ofertas
