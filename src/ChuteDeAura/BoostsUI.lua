-- Onde os boosts de Robux sao vendidos: a janela da cadeira (so forca) e uma secao na aba PASSES (os outros).
-- Os pop-ups do chute, do espaco e do gol ficam em OfertasUI e usam preco, pode e comprar daqui.
-- Aqui so pedimos a compra: quem confere no Roblox e liga o boost e o servidor (Extras).
local Players = game:GetService("Players")
local Marketplace = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local Boosts = require(script.Parent.Boosts)
local Passes = require(script.Parent.Passes)
local Kit = require(script.Parent.Kit)

local BoostsUI = {}
local NA_CADEIRA, NA_LOJA = { "Treino", "Chute" }, { "Tudo", "Moedas", "Sorte" } -- >>> AJUSTE AQUI <<< onde cada um aparece
local VERDE, CINZA, ROXO, LARANJA = Color3.fromRGB(40, 185, 75), Color3.fromRGB(95, 100, 125), Color3.fromRGB(150, 70, 235), Color3.fromRGB(240, 130, 20)
local DA_LOJA = { Chute = "PasseForca", Treino = "PasseTreino", Moedas = "PasseMoedas", Sorte = "PasseSorte" }
local jogador, estudio = Players.LocalPlayer, RunService:IsStudio()

-- fora do Studio so aparece o tipo que ja tem algum passe criado
local function aVenda(tipo)
	if estudio then
		return true
	end
	for _, passe in Boosts.passesDe(tipo) do
		if passe.id > 0 then
			return true
		end
	end
	return false
end
function BoostsUI.temAlgum()
	for _, id in NA_CADEIRA do
		if aVenda(Boosts.achar(id)) then
			return true
		end
	end
	return false
end

-- preco real, que vem do Roblox; nil enquanto nao chega. No Studio, passe sem numero usa o preco sugerido
local precos, ouvintes = {}, {}
function BoostsUI.aoMudarPreco(f)
	table.insert(ouvintes, f)
end
function BoostsUI.preco(passe)
	if passe.id == 0 then
		return if estudio then passe.preco else nil
	elseif precos[passe.id] == nil then
		precos[passe.id] = false -- ja esta perguntando
		task.spawn(function()
			local ok, info = pcall(function()
				return Marketplace:GetProductInfoAsync(passe.id, Enum.InfoType.Product)
			end)
			if ok and info and info.IsForSale and info.PriceInRobux then
				precos[passe.id] = info.PriceInRobux
				for _, f in ouvintes do
					f()
				end
			else -- fora de venda ou o Roblox nao respondeu: pergunta de novo daqui a um minuto
				task.delay(60, function()
					precos[passe.id] = nil
				end)
			end
		end)
	end
	return precos[passe.id] or nil
end

function BoostsUI.pode(tipo, passe)
	if passe.id == 0 then
		return estudio
	end
	-- BoostsProntos: o servidor ja leu o que esta pessoa comprou. Sem isso ela poderia pagar o mesmo nivel duas vezes
	return jogador:GetAttribute("BoostsProntos") == true and BoostsUI.preco(passe) ~= nil and (not tipo.sorte or jogador:GetAttribute("SorteLiberada") == true)
end
function BoostsUI.comprar(tipo, passe)
	if not BoostsUI.pode(tipo, passe) then
		return
	elseif passe.id == 0 then
		script.Parent.Remotos:WaitForChild("Extras"):FireServer(if passe == tipo.direto then "BoostDireto" else "Boost", tipo.id)
	else
		Marketplace:PromptProductPurchase(jogador, passe.id)
	end
end
-- a oferta do x5 direto, se ela puder ser comprada
function BoostsUI.oferta(tipo)
	local direto, soma = Boosts.oferta(jogador, tipo, BoostsUI.preco)
	if direto and BoostsUI.pode(tipo, direto) then
		return direto, soma
	end
	return nil
end

-- cartao com o proximo nivel e, embaixo, o x5 direto
local function cartaoDe(grade, ordem, tipo, produto, CORES)
	local b, t, cartao = produto(grade, ordem, tipo.icone, "", CORES[tipo.cor])
	cartao.Name, b.Name = tipo.atributo, "Comprar"
	local selo = Kit.texto(cartao, { Name = "Vezes", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(90, 52), TextSize = 44, TextColor3 = Color3.fromRGB(255, 225, 90), ZIndex = 3 })
	local d = Kit.botao(cartao, { Name = "Direto", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 64) }, LARANJA, 17)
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
			b.Text, b.BackgroundColor3 = if estudio then `TESTAR x{nivel.vezes}\n({nivel.preco} Robux)` else "EM BREVE", if estudio then ROXO else CINZA
		elseif not BoostsUI.pode(tipo, nivel) then
			b.Text, b.BackgroundColor3 = if BoostsUI.preco(nivel) and jogador:GetAttribute("BoostsProntos") then "INDISPONÍVEL\nNA SUA REGIÃO" else "EM BREVE", CINZA
		else
			local preco = BoostsUI.preco(nivel)
			b.Text, b.BackgroundColor3 = if preco then `x{nivel.vezes}\n{preco} Robux` else "COMPRAR", VERDE
		end
		local direto, soma = BoostsUI.oferta(tipo)
		d.Visible = direto ~= nil
		b.Position = UDim2.new(0.5, 0, 1, if direto then -82 else -44)
		if direto then
			d.Text = `x{direto.vezes} DIRETO\nde {soma} por {BoostsUI.preco(direto)} Robux`
		end
	end
	for _, nome in Boosts.Atributos do
		jogador:GetAttributeChangedSignal(nome):Connect(pintar)
	end
	for _, nome in { "SorteLiberada", "BoostsProntos", DA_LOJA[tipo.id] or "PassePacote" } do
		jogador:GetAttributeChangedSignal(nome):Connect(pintar)
	end
	BoostsUI.aoMudarPreco(pintar)
	pintar()
	b.Activated:Connect(function()
		local nivel = Boosts.proximo(jogador, tipo)
		if nivel then
			BoostsUI.comprar(tipo, nivel)
		end
	end)
	d.Activated:Connect(function()
		local direto = BoostsUI.oferta(tipo)
		if direto then
			BoostsUI.comprar(tipo, direto)
		end
	end)
end
local function fileira(pai, ordem, nome, ids, gradeDeProdutos, produto, CORES)
	local tipos = {}
	for _, id in ids do
		local tipo = Boosts.achar(id)
		if aVenda(tipo) then
			table.insert(tipos, tipo)
		end
	end
	if #tipos == 0 then
		return
	end
	local grade = gradeDeProdutos(pai, ordem, nome)
	grade.UIGridLayout.CellSize = UDim2.fromOffset(if #ids == 2 then 330 else 232, 336)
	for i, tipo in tipos do
		cartaoDe(grade, i, tipo, produto, CORES)
	end
end

-- pecas da Interface: janela(id, titulo, icone, cores), gradeDeProdutos(pai, ordem, nome) e produto(pai, ordem, icone, texto, cores)
function BoostsUI.iniciar(janela, gradeDeProdutos, produto, CORES, verChances)
	local area, conteudo = janela("boosts", "BOOSTS DE FORÇA", "fogo", CORES.laranja)
	-- chute mais forte muda a chance dos craques: as porcentagens precisam estar a um toque da compra
	local chances = Kit.botao(area.Fundo.Topo, { Name = "VerChances", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -78, 0.5, 0), Size = UDim2.fromOffset(196, 50), Text = "VER CHANCES" }, Color3.fromRGB(30, 125, 235), 19)
	chances.Activated:Connect(verChances)
	fileira(conteudo, 1, "PARA SEMPRE - MULTIPLICA COM A LOJA", NA_CADEIRA, gradeDeProdutos, produto, CORES)
end
-- secao no alto da aba PASSES (que ja tem o botao VER CHANCES)
function BoostsUI.naLoja(conteudo, ordem, gradeDeProdutos, produto, CORES)
	fileira(conteudo, ordem, "BOOSTS ATÉ x5", NA_LOJA, gradeDeProdutos, produto, CORES)
end

return BoostsUI
