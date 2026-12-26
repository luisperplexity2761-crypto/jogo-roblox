-- Loja de auras no servidor. O cliente so manda o pedido ("Comprar", "Equipar" ou "Tirar") e o id: preco, saldo e inventario saem daqui.
-- d.auras = { [id] = true }   d.auraEquipada = id ou nil   (d e a tabela de progresso do script Servidor)
local Players = game:GetService("Players")
local SistemaAuras = game:GetService("ReplicatedStorage"):WaitForChild("SistemaAuras")
local Catalogo = require(SistemaAuras:WaitForChild("CatalogoAuras"))
local Cristais = require(script.Parent.Cristais)
local Passes = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura"):WaitForChild("Passes"))

local Loja = {}
local INTERVALO = 0.2 -- segundos entre pedidos do mesmo jogador
local ultimo = {}

-- comprou com cristais, ou tem o passe da aura de Robux (o passe nunca vira compra salva: devolveu, perdeu)
function Loja.tem(d, aura)
	if aura.passe then
		return d.jogador ~= nil and Passes.tem(d.jogador, aura.passe)
	end
	return d.auras[aura.id] == true
end
function Loja.emUso(d)
	local aura = Catalogo.aura(d.auraEquipada)
	return if aura and Loja.tem(d, aura) then aura else nil
end

-- quanto a aura em uso soma na Sorte
function Loja.sorte(d)
	local aura = Loja.emUso(d)
	return if aura then aura.sorte else 0
end

-- atributos que as telas e os outros jogadores leem
function Loja.publicar(player, d)
	for _, aura in Catalogo.Lista do
		player:SetAttribute("TemAura_" .. aura.id, if Loja.tem(d, aura) then true else nil)
	end
	local aura = Loja.emUso(d)
	player:SetAttribute("AuraEquipada", if aura then aura.id else nil)
end

local acoes = {}
function acoes.Comprar(d, aura)
	if Loja.tem(d, aura) then
		return false, "Você já tem essa aura."
	elseif aura.passe then
		return false, "Essa aura só sai com Robux."
	end
	-- daqui ate o fim nada espera: nao da para comprar duas vezes com o mesmo saldo
	if not Cristais.gastar(d, aura.preco) then
		return false, `Faltam {aura.preco - d.cristais} cristais para {aura.nome}.`
	end
	d.auras[aura.id] = true
	d.auraEquipada = aura.id -- comprou, ja usa
	return true, `{aura.nome} é sua!`
end
function acoes.Equipar(d, aura)
	if not Loja.tem(d, aura) then
		return false, "Você ainda não tem essa aura."
	end
	d.auraEquipada = aura.id
	return true, `{aura.nome} equipada!`
end
function acoes.Tirar(d, aura)
	if d.auraEquipada ~= aura.id then
		return false, "Essa aura não está em uso."
	end
	d.auraEquipada = nil
	return true, "Aura guardada."
end

-- salvarLogo(player) adianta o proximo salvamento depois de uma compra
function Loja.iniciar(jogadores, publicar, salvarLogo)
	SistemaAuras:WaitForChild("LojaAuras").OnServerInvoke = function(player, acao, id)
		local d = jogadores[player]
		if not d then
			return false, "Seu progresso ainda está carregando."
		end
		local agora = os.clock()
		if agora - (ultimo[player] or -1) < INTERVALO then
			return false, "Calma! Tente de novo."
		end
		ultimo[player] = agora
		local fazer = if typeof(acao) == "string" then acoes[acao] else nil
		local aura = Catalogo.aura(id)
		if not fazer or not aura then
			return false, "Pedido inválido."
		end
		if d.negociando then
			return false, "Termine a troca primeiro."
		end
		local ok, msg = fazer(d, aura)
		if ok then
			Loja.publicar(player, d)
			publicar(player)
			if acao == "Comprar" then
				salvarLogo(player)
			end
		end
		return ok, msg
	end
	Players.PlayerRemoving:Connect(function(player) ultimo[player] = nil end)
end

return Loja
