-- Compras de boosts (developer products). Confere o recibo do Roblox, guarda a compra e entrega.
-- A compra fica num DataStore proprio, separado do progresso: troca, modo teste do painel e "comecar do zero" nao mexem nela.
-- Regra de ouro: so responde "entregue" ao Roblox depois de a compra estar guardada. Se falhar, o Roblox manda o recibo de novo.
local DataStoreService = game:GetService("DataStoreService")
local Marketplace = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Boosts = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura"):WaitForChild("Boosts"))

local LOJA = if RunService:IsStudio() then "ChuteDeAura_Compras_Teste" else "ChuteDeAura_Compras"
local RECIBOS = 100 -- quantos recibos guardar por jogador

local Compras = {}
Compras.aoEntregar = nil -- function(player, tipo, nivel): a Extras liga o boost e agradece

local function chave(userId)
	return "User_" .. userId
end
local loja
local function pegarLoja()
	loja = loja or DataStoreService:GetDataStore(LOJA)
	return loja
end

-- formato seguro: { niveis = { Chute = 3, ... }, recibos = { { id, produto, robux, quando }, ... } }
function Compras.limpar(bruto)
	bruto = if typeof(bruto) == "table" then bruto else {}
	local niveis, recibos = {}, {}
	for id, vezes in if typeof(bruto.niveis) == "table" then bruto.niveis else {} do
		if typeof(id) == "string" and typeof(vezes) == "number" and vezes == vezes and vezes > 1 and vezes < 1000 then
			niveis[id] = vezes
		end
	end
	for _, r in if typeof(bruto.recibos) == "table" then bruto.recibos else {} do
		if typeof(r) == "table" and typeof(r.id) == "string" then
			table.insert(recibos, r)
		end
	end
	return { niveis = niveis, recibos = recibos }
end

-- junta uma compra ao que ja existe. O mesmo recibo duas vezes nao muda nada, e um nivel menor nunca rebaixa
function Compras.somar(bruto, tipoId, vezes, recibo)
	local r = Compras.limpar(bruto)
	for _, antigo in r.recibos do
		if antigo.id == recibo.id then
			return r
		end
	end
	r.niveis[tipoId] = math.max(r.niveis[tipoId] or 1, vezes)
	table.insert(r.recibos, recibo)
	while #r.recibos > RECIBOS do
		table.remove(r.recibos, 1)
	end
	return r
end

-- liga no jogador o que esta guardado; nunca rebaixa
local function ligar(player, niveis)
	for _, tipo in Boosts.Tipos do
		local vezes = niveis[tipo.id]
		if vezes and vezes > (player:GetAttribute(tipo.atributo) or 1) then
			player:SetAttribute(tipo.atributo, vezes)
		end
	end
end

-- ao entrar: insiste ate conseguir ler. Enquanto BoostsProntos nao chega, a tela nao vende, para ninguem pagar duas vezes
function Compras.carregar(player)
	local espera = 2
	while player.Parent == Players do
		local ok, bruto = pcall(function()
			return pegarLoja():GetAsync(chave(player.UserId))
		end)
		if ok then
			ligar(player, Compras.limpar(bruto).niveis)
			player:SetAttribute("BoostsProntos", true)
			return true
		end
		warn(`[Compras] nao leu {player.Name}: {bruto}`)
		task.wait(espera)
		espera = math.min(espera * 2, 60)
	end
	return false
end

local porProduto = {}
for _, tipo in Boosts.Tipos do
	for _, nivel in Boosts.passesDe(tipo) do
		if nivel.produto > 0 then
			porProduto[nivel.produto] = { tipo = tipo, nivel = nivel }
		end
	end
end

function Compras.processar(info)
	local compra = porProduto[info.ProductId]
	if not compra then
		warn(`[Compras] produto desconhecido: {info.ProductId}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local tipo, nivel = compra.tipo, compra.nivel
	local recibo = { id = tostring(info.PurchaseId), produto = info.ProductId, robux = info.CurrencySpent, quando = os.time() }
	local guardou, erro = false, nil
	for tentativa = 1, 4 do
		guardou, erro = pcall(function()
			pegarLoja():UpdateAsync(chave(info.PlayerId), function(antigo)
				return Compras.somar(antigo, tipo.id, nivel.vezes, recibo), { info.PlayerId }
			end)
		end)
		if guardou then
			break
		end
		task.wait(tentativa)
	end
	if not guardou then
		warn(`[Compras] nao guardou a compra {recibo.id}: {erro}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if player and Compras.aoEntregar then -- se saiu, recebe ao voltar: a compra ja esta guardada
		task.spawn(Compras.aoEntregar, player, tipo, nivel)
	elseif player then
		ligar(player, { [tipo.id] = nivel.vezes })
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- Um so script pode definir isto no jogo inteiro. Produto novo de outra coisa entra aqui tambem.
if RunService:IsServer() and RunService:IsRunning() then
	Marketplace.ProcessReceipt = Compras.processar
end

return Compras
