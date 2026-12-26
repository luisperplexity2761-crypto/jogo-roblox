-- Ofertas de boost no momento certo do jogo. O Cliente avisa o momento; aqui decidimos se mostra.
--   Ofertas.naBarra(perto, carregando)   a cada quadro: cartao do Chute ao lado da barra
--   Ofertas.espaco(campo)                a bola entrou no espaco: pop-up grande da Sorte
--   Ofertas.gol(moedas)                  o gol pagou: pop-up grande do Dinheiro
--   Ofertas.esconder(id)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Boosts = require(script.Parent.Boosts)
local BoostsUI = require(script.Parent.BoostsUI)
local Config = require(script.Parent.Config)
local Interface = require(script.Parent.Interface)
local Kit = require(script.Parent.Kit)

-- >>> AJUSTE AQUI <<< segundos
local DESCANSO = 45 -- entre um pop-up grande e o proximo do mesmo tipo
local FECHOU = 180 -- quem tocou no X fica esse tempo sem ver aquele tipo
local DURA = { Sorte = 14, Moedas = 7 } -- some sozinho (a Sorte some antes, quando a bola volta do espaco)

local Ofertas = {}
local jogador = Players.LocalPlayer
local VERDE, LARANJA, VERMELHO = Color3.fromRGB(40, 185, 75), Color3.fromRGB(240, 130, 20), Color3.fromRGB(225, 25, 60)
local gui = Kit.novo("ScreenGui", { Name = "Ofertas", ResetOnSpawn = false, DisplayOrder = 8, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, jogador:WaitForChild("PlayerGui"))
local cartoes, livreEm = {}, {} -- id -> pecas; id -> quando pode aparecer de novo

local function ajustar()
	local tela = gui.AbsoluteSize
	if tela.Y < 1 then
		return
	end
	local toque = Interface.modoToque(tela.Y)
	local base = math.min(tela.X / 1280, tela.Y / 720)
	for id, c in cartoes do
		if c.grande then
			c.escala.Scale = math.max(base, 0.5)
			c.f.Position = UDim2.fromScale(0.5, 0.53)
		else
			local s = if toque then math.max(base, 0.6) else math.max(base * Interface.fator(tela.Y), 0.5)
			c.escala.Scale = s
			-- ao lado da barra; no celular fica acima do botao de pulo
			c.f.Position = UDim2.new(0.5, 236 * s, 1, if toque then -190 * s else -14)
		end
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ajustar)

local function pintar(id)
	local c = cartoes[id]
	local tipo = Boosts.achar(id)
	local nivel = Boosts.proximo(jogador, tipo)
	if not nivel or not BoostsUI.pode(tipo, nivel) then -- comprou tudo ou nao pode comprar aqui
		c.f.Visible = false
		return false
	end
	local direto, soma = BoostsUI.oferta(tipo)
	local preco = BoostsUI.preco(nivel)
	c.titulo.Text = `{tipo.nome} x{(direto or nivel).vezes}!`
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

local function criar(id, grande)
	local tipo = Boosts.achar(id)
	local tamanho = if grande then Vector2.new(780, 400) else Vector2.new(286, 236)
	local f = Kit.novo("Frame", { Name = id, AnchorPoint = if grande then Vector2.new(0.5, 0.5) else Vector2.new(0, 1), Size = UDim2.fromOffset(tamanho.X, tamanho.Y), BackgroundTransparency = 1, Visible = false }, gui)
	local escala = Kit.novo("UIScale", {}, f)
	local p = Kit.placa(f, Kit.CORES[tipo.cor], { Name = "Corpo", Active = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, { studs = 0.55, borda = if grande then 6 else 4, anel = if grande then 5 else 3, raio = 14 })
	local pulo = Kit.novo("UIScale", { Name = "Pulo" }, p)
	local c = { f = f, escala = escala, pulo = pulo, grande = grande, versao = 0 }
	if grande then
		Kit.raios(p, 380, UDim2.fromOffset(152, 196))
		Kit.flutuar(Kit.icone(p, tipo.icone, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(152, 196), Size = UDim2.fromOffset(236, 236) }))
		c.titulo = Kit.texto(p, { Name = "Titulo", Position = UDim2.fromOffset(300, 20), Size = UDim2.fromOffset(376, 74), TextSize = 58, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left })
		c.frase = Kit.texto(p, { Name = "Frase", Position = UDim2.fromOffset(300, 104), Size = UDim2.fromOffset(456, 144), TextSize = 24, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
		c.nivel = Kit.botao(p, { Name = "Nivel", Position = UDim2.fromOffset(300, 284), Size = UDim2.fromOffset(164, 96) }, VERDE, 25)
		c.direto = Kit.botao(p, { Name = "Direto", Position = UDim2.fromOffset(478, 284), Size = UDim2.fromOffset(278, 96) }, LARANJA, 25)
		c.teste = Kit.texto(p, { Name = "Teste", Position = UDim2.fromOffset(300, 254), Size = UDim2.fromOffset(456, 24), TextSize = 16, Text = "Studio: a compra aqui é um teste grátis" })
	else
		Kit.flutuar(Kit.icone(p, tipo.icone, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(50, 48), Size = UDim2.fromOffset(78, 78) }))
		c.titulo = Kit.texto(p, { Name = "Titulo", Position = UDim2.fromOffset(92, 12), Size = UDim2.fromOffset(150, 34), TextSize = 26, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left })
		c.frase = Kit.texto(p, { Name = "Frase", Position = UDim2.fromOffset(92, 46), Size = UDim2.fromOffset(184, 40), TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = tipo.texto })
		c.direto = Kit.botao(p, { Name = "Direto", Position = UDim2.fromOffset(12, 94), Size = UDim2.new(1, -24, 0, 66) }, LARANJA, 19)
		c.nivel = Kit.botao(p, { Name = "Nivel", Position = UDim2.fromOffset(12, 168), Size = UDim2.new(1, -24, 0, 56) }, VERDE, 18)
		c.teste = Kit.texto(p, { Name = "Teste", Position = UDim2.fromOffset(0, -24), Size = UDim2.new(1, 0, 0, 20), TextSize = 14, Text = "Studio: teste grátis" })
	end
	local x, rotulo, face = Kit.botao(p, { Name = "Fechar", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if grande then -12 else 10, 0, if grande then 12 else -10), Size = if grande then UDim2.fromOffset(60, 56) else UDim2.fromOffset(42, 40), ZIndex = 4 }, VERMELHO, 24)
	rotulo.Visible = false
	Kit.icone(face, "fechar", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6) })
	x.Activated:Connect(function()
		livreEm[id] = os.clock() + FECHOU
		Ofertas.esconder(id)
	end)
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
	cartoes[id] = c
end
criar("Chute", false)
criar("Sorte", true)
criar("Moedas", true)
ajustar()

function Ofertas.esconder(id)
	local c = cartoes[id]
	c.versao += 1
	c.f.Visible = false
end
local function grandeAberto()
	return cartoes.Sorte.f.Visible or cartoes.Moedas.f.Visible
end
local function mostrar(id)
	local c = cartoes[id]
	if not pintar(id) then
		return false
	end
	c.versao += 1
	c.f.Visible = true
	if not Kit.calmo then
		c.pulo.Scale = 0.5
		TweenService:Create(c.pulo, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	return true
end
local function mostrarGrande(id, frase)
	if os.clock() < (livreEm[id] or 0) then
		return
	end
	cartoes[id].frase.Text = frase
	Ofertas.esconder("Chute")
	if mostrar(id) then
		livreEm[id] = os.clock() + DESCANSO
		local c = cartoes[id]
		local v = c.versao
		task.delay(DURA[id], function()
			if c.versao == v then
				Ofertas.esconder(id)
			end
		end)
	end
end

-- comprou: o pop-up grande sai da frente; o cartao do chute passa para o proximo nivel
for _, nome in Boosts.Atributos do
	jogador:GetAttributeChangedSignal(nome):Connect(function()
		for id, c in cartoes do
			if c.f.Visible and c.grande and (nome == "Boost" .. id or nome == "BoostTudo") then
				Ofertas.esconder(id)
			elseif c.f.Visible then
				pintar(id)
			end
		end
	end)
end
BoostsUI.aoMudarPreco(function()
	for id, c in cartoes do
		if c.f.Visible then
			pintar(id)
		end
	end
end)

function Ofertas.naBarra(perto, carregando)
	if carregando and grandeAberto() then -- comecou outro chute: a tela fica livre
		Ofertas.esconder("Sorte")
		Ofertas.esconder("Moedas")
	end
	local c = cartoes.Chute
	local quer = perto and not grandeAberto() and os.clock() >= (livreEm.Chute or 0)
	if quer and not c.f.Visible then
		if not mostrar("Chute") then
			livreEm.Chute = os.clock() + 3 -- nada para vender agora: confere de novo daqui a pouco
		end
	elseif not quer and c.f.Visible then
		Ofertas.esconder("Chute")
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
	local tipo = Boosts.achar("Sorte")
	local agora, nivel = Boosts.vezes(jogador, "Sorte"), Boosts.proximo(jogador, tipo)
	if not nivel then
		return
	end
	local sorte = jogador:GetAttribute("MultSorte") or 1
	local partes = { `hoje {epicoOuMelhor(campo, sorte)}`, `x{nivel.vezes}: {epicoOuMelhor(campo, sorte * nivel.vezes / agora)}` }
	if tipo.direto.vezes > nivel.vezes then
		table.insert(partes, `x{tipo.direto.vezes}: {epicoOuMelhor(campo, sorte * tipo.direto.vezes / agora)}`)
	end
	mostrarGrande("Sorte", `Chance de Épico ou melhor no gol, sem contar a altura:\n{table.concat(partes, "  •  ")}\nVale a partir do próximo chute. Lista completa em CRAQUES.`)
end
function Ofertas.gol(moedas)
	local tipo = Boosts.achar("Moedas")
	local agora, nivel = Boosts.vezes(jogador, "Moedas"), Boosts.proximo(jogador, tipo)
	if not nivel or moedas <= 0 then
		return
	end
	local function com(vezes)
		return Interface.curto(moedas * vezes / agora)
	end
	local frase = `Este gol rendeu {Interface.curto(moedas)} moedas.\nCom x{nivel.vezes} renderia {com(nivel.vezes)}`
	mostrarGrande("Moedas", frase .. (if tipo.direto.vezes > nivel.vezes then ` e com x{tipo.direto.vezes}, {com(tipo.direto.vezes)}!` else "!"))
end

return Ofertas
