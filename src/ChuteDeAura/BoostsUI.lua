-- Janela BOOSTS, aberta pelo botao da cadeira de treino. Cada cartao vende so o proximo nivel.
-- Aqui so pedimos a compra: quem confere no Roblox e liga o boost e o servidor (Extras).
local Players = game:GetService("Players")
local Marketplace = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local Boosts = require(script.Parent.Boosts)
local Passes = require(script.Parent.Passes)
local Kit = require(script.Parent.Kit)

local BoostsUI = {}
local VERDE, CINZA, ROXO = Color3.fromRGB(40, 185, 75), Color3.fromRGB(95, 100, 125), Color3.fromRGB(150, 70, 235)
local OURO = Color3.fromRGB(255, 225, 90)
local DA_LOJA = { Chute = "PasseForca", Treino = "PasseTreino", Moedas = "PasseMoedas", Sorte = "PasseSorte" }

-- fora do Studio so aparece o tipo que ja tem algum passe criado
local function aVenda(tipo)
	if RunService:IsStudio() then
		return true
	end
	for _, nivel in tipo.niveis do
		if nivel.id > 0 then
			return true
		end
	end
	return false
end
function BoostsUI.temAlgum()
	for _, tipo in Boosts.Tipos do
		if aVenda(tipo) then
			return true
		end
	end
	return false
end

local precos = {} -- id do passe -> preco real
local function buscarPreco(id, pronto)
	if precos[id] ~= nil then
		return
	end
	precos[id] = false -- ja esta perguntando
	task.spawn(function()
		local ok, info = pcall(function()
			return Marketplace:GetProductInfoAsync(id, Enum.InfoType.GamePass)
		end)
		if ok and info and info.PriceInRobux then
			precos[id] = info.PriceInRobux
			pronto()
		else
			precos[id] = nil
		end
	end)
end

-- pecas da Interface: janela(id, titulo, icone, cores), gradeDeProdutos(pai, ordem, nome) e produto(pai, ordem, icone, texto, cores)
function BoostsUI.iniciar(janela, gradeDeProdutos, produto, CORES, verChances)
	local jogador = Players.LocalPlayer
	local area, conteudo = janela("boosts", "BOOSTS", "fogo", CORES.laranja)
	-- chute e sorte mudam a chance dos craques: as porcentagens precisam estar a um toque da compra
	local chances = Kit.botao(area.Fundo.Topo, { Name = "VerChances", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -78, 0.5, 0), Size = UDim2.fromOffset(196, 50), Text = "VER CHANCES" }, Color3.fromRGB(30, 125, 235), 19)
	chances.Activated:Connect(verChances)

	-- liga o cartao de um tipo; selo e o "x3" grande
	local function ligar(tipo, b, t, selo)
		local function pintar()
			local agora, nivel = Boosts.vezes(jogador, tipo.id), Boosts.proximo(jogador, tipo)
			selo.Text = "x" .. (if nivel then nivel.vezes else agora)
			local linhas = { tipo.nome, tipo.texto }
			if nivel and agora > 1 then
				linhas[2] = `Agora x{agora} → x{nivel.vezes}`
			elseif not nivel then
				linhas[2] = `Você já tem x{agora}!`
			end
			local passe = DA_LOJA[tipo.id]
			if passe and Passes.tem(jogador, passe) then
				table.insert(linhas, `Com a loja: x{(if nivel then nivel.vezes else agora) * 2}`)
			end
			t.Text = table.concat(linhas, "\n")
			if not nivel then
				b.Text, b.BackgroundColor3 = "NÍVEL MÁXIMO", CINZA
			elseif nivel.id == 0 then
				b.Text, b.BackgroundColor3 = if RunService:IsStudio() then `TESTAR\n({nivel.preco} Robux)` else "EM BREVE", if RunService:IsStudio() then ROXO else CINZA
			elseif tipo.sorte and jogador:GetAttribute("SorteLiberada") ~= true then
				b.Text, b.BackgroundColor3 = "INDISPONÍVEL\nNA SUA REGIÃO", CINZA
			else
				b.Text, b.BackgroundColor3 = if precos[nivel.id] then `COMPRAR\n{precos[nivel.id]} Robux` else "COMPRAR", VERDE
				buscarPreco(nivel.id, function() pintar() end)
			end
		end
		for _, nome in Boosts.Atributos do
			jogador:GetAttributeChangedSignal(nome):Connect(pintar)
		end
		for _, nome in { "SorteLiberada", DA_LOJA[tipo.id] or "SorteLiberada" } do
			jogador:GetAttributeChangedSignal(nome):Connect(pintar)
		end
		pintar()
		b.Activated:Connect(function()
			local nivel = Boosts.proximo(jogador, tipo)
			if not nivel then
				return
			elseif nivel.id == 0 then
				if RunService:IsStudio() then
					script.Parent.Remotos:WaitForChild("Extras"):FireServer("Boost", tipo.id)
				end
			elseif not tipo.sorte or jogador:GetAttribute("SorteLiberada") == true then
				Marketplace:PromptGamePassPurchase(jogador, nivel.id)
			end
		end)
	end

	-- "Tudo" em destaque, na largura toda
	local tudo = Boosts.achar("Tudo")
	if aVenda(tudo) then
		local cartao = Kit.placa(conteudo, CORES[tudo.cor], { Name = tudo.atributo, LayoutOrder = 1, Size = UDim2.new(1, -10, 0, 118) }, { studs = 0.55, borda = 4, anel = 3, raio = 10 })
		Kit.raios(cartao, 140, UDim2.fromOffset(70, 59))
		Kit.flutuar(Kit.icone(cartao, tudo.icone, { Position = UDim2.fromOffset(22, 11), Size = UDim2.fromOffset(96, 96) }))
		local selo = Kit.texto(cartao, { Name = "Vezes", Position = UDim2.fromOffset(122, 0), Size = UDim2.new(0, 100, 1, 0), TextSize = 54 })
		local t = Kit.texto(cartao, { Position = UDim2.fromOffset(228, 8), Size = UDim2.new(1, -444, 1, -16), TextSize = 19, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
		local b = Kit.botao(cartao, { Name = "Comprar", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(194, 74) }, VERDE, 21)
		ligar(tudo, b, t, selo)
	end
	local grade = gradeDeProdutos(conteudo, 2, "PARA SEMPRE - MULTIPLICA COM A LOJA")
	grade.UIGridLayout.CellSize, grade.UIGridLayout.CellPadding = UDim2.fromOffset(172, 260), UDim2.fromOffset(10, 10) -- quatro cartoes numa fileira
	for i, tipo in Boosts.Tipos do
		if tipo.id ~= "Tudo" and aVenda(tipo) then
			local b, t, cartao = produto(grade, i, tipo.icone, "", CORES[tipo.cor])
			cartao.Name, b.Name = tipo.atributo, "Comprar"
			b.Corpo.Face.Rotulo.TextSize = 16
			local selo = Kit.texto(cartao, { Name = "Vezes", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(74, 46), TextSize = 38, TextColor3 = OURO, ZIndex = 3 })
			ligar(tipo, b, t, selo)
		end
	end
end

return BoostsUI
