-- VENDA de craques por moedas e auto-venda. Servidor e cliente usam as mesmas contas; quem vende e o servidor (Liga).
-- Vender nunca apaga o Index: o que foi descoberto fica salvo para sempre.
-- Ajustes do jogador em d.extras.venda = { gastar = true (nao guarda para Gold e Diamond), r = { [raridade] = true } }
local Config = require(script.Parent.Config)
local Clube = require(script.Parent.Clube)
local Index = require(script.Parent.Index)
local Areas = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))
local V = {}

-- >>> AJUSTE AQUI <<< moedas de um craque Normal no Campinho. Multiplica pelo premio da ilha dele (1 a 3125).
V.Preco = { Comum = 3, Raro = 8, Epico = 25, Lendario = 100, Mitico = 400, Secreto = 3000 }
V.Copias = { 1, 5, 15, 75, 375, 1875, 9375 } -- cartas gastas em cada edicao: Gold vale 5 Normais, Diamond vale 15
V.Raridades = { "Comum", "Raro", "Epico", "Lendario", "Mitico" } -- as que podem ser vendidas em massa. Secreto, so um por um

-- A ilha conta ate a melhor do jogador: carta cara recebida em troca nao vira fortuna para quem esta comecando.
function V.valor(id: string, k: number, areaMax: number): number
	local c = Config.craque(id)
	local preco = c and not c.exclusivo and V.Preco[c.raridade]
	if not preco then
		return 0
	end
	local ilha = math.clamp(math.min(c.campo, areaMax), 1, #Areas.Areas)
	return preco * Areas.Areas[ilha].premio * V.Copias[k]
end

-- quantas copias desta edicao o jogador pode vender a mao. Exclusivo nunca; quem esta em campo fica com pelo menos uma.
function V.podeVender(d, id: string, k: number): number
	if not Clube.valido(id, k) or Config.craque(id).exclusivo then
		return 0
	end
	local n, total = Clube.qtd(d, id, k), d.colecao[id] or 0
	if n == total and table.find(Clube.lista(d), id) then
		n -= 1
	end
	return math.max(n, 0)
end

-- copias Normais que nao servem para mais nada. Gold e Diamond nunca contam como sobra.
-- Guardando: ate somar 15 copias, o que o Diamond gasta. Depois do Diamond, ou sem guardar, basta uma carta.
function V.sobras(d, id: string, gastar: boolean?): number
	local c = Config.craque(id)
	if not c or c.exclusivo or not d.colecao[id] then
		return 0
	end
	local normais = Clube.qtd(d, id, 1)
	local temEspecial = d.colecao[id] > normais
	local ficam = if temEspecial then 0 else 1
	if not gastar and c.raridade ~= "Secreto" and not Index.tem(d.extras and d.extras.index, id, 3) then
		ficam = math.max(ficam, Index.Copias[3] - Index.Copias[2] * Clube.qtd(d, id, 2))
	end
	return math.max(normais - ficam, 0)
end

-- tudo o que sobra nas raridades pedidas: { [id] = quantas }, total de cartas e de moedas
function V.juntar(d, gastar: boolean?, raridades: { [string]: boolean }?, areaMax: number)
	local lista, cartas, moedas = {}, 0, 0
	for id in d.colecao do
		local c = Config.craque(id)
		if c and table.find(V.Raridades, c.raridade) and (raridades == nil or raridades[c.raridade]) then
			local n = V.sobras(d, id, gastar)
			if n > 0 then
				lista[id] = n
				cartas += n
				moedas += n * V.valor(id, 1, areaMax)
			end
		end
	end
	return lista, cartas, moedas
end

-- tira as cartas e paga. So o servidor chama.
function V.vender(d, id: string, k: number, n: number, areaMax: number): number
	if type(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > V.podeVender(d, id, k) then
		return 0
	end
	local moedas = n * V.valor(id, k, areaMax)
	Clube.mudar(d, id, k, -n)
	d.moedas += moedas
	return moedas
end
function V.venderSobras(d, gastar: boolean?, raridades: { [string]: boolean }?, areaMax: number)
	local lista = V.juntar(d, gastar, raridades, areaMax)
	local cartas, moedas = 0, 0
	for id, n in lista do
		local pago = V.vender(d, id, 1, n, areaMax)
		if pago > 0 then
			cartas += n
			moedas += pago
		else
			lista[id] = nil
		end
	end
	return lista, cartas, moedas
end

-- auto-venda: so as raridades marcadas
function V.ligada(venda): boolean
	return venda ~= nil and next(venda.r) ~= nil
end
function V.auto(d, areaMax: number)
	local venda = d.extras and d.extras.venda
	if not V.ligada(venda) then
		return {}, 0, 0
	end
	return V.venderSobras(d, venda.gastar, venda.r, areaMax)
end

function V.limpar(bruto)
	if type(bruto) ~= "table" then
		return nil
	end
	local r = {}
	for _, raridade in V.Raridades do
		if type(bruto.r) == "table" and bruto.r[raridade] == true then
			r[raridade] = true
		end
	end
	return { gastar = if bruto.gastar == true then true else nil, r = r }
end

return V
