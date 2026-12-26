-- Regras do premio diario, das missoes, dos ajustes salvos e da chuteira. Servidor e cliente usam os mesmos numeros.
-- >>> AJUSTE AQUI <<< moedas sao multiplicadas pelo premio da melhor area do jogador, para valerem a pena sempre.
local Areas = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))
local Config = require(script.Parent.Config)
local Clube = require(script.Parent.Clube)
local Index = require(script.Parent.Index)
local Venda = require(script.Parent.Venda)
local P = {}

-- um premio por dia seguido; o setimo garante o Secreto do campo no proximo gol e a semana recomeca
P.Dias = {
	{ moedas = 100, cristais = 10 }, { moedas = 150, cristais = 15 }, { moedas = 200, cristais = 20 }, { moedas = 300, cristais = 30 },
	{ moedas = 400, cristais = 40 }, { moedas = 500, cristais = 50 }, { moedas = 1000, cristais = 100, garantia = true },
}
P.PorDia = 3 -- quantas missoes por dia, iguais para todo mundo
P.Ordem = { "gols", "perfeitos", "aneis", "treinos", "raros", "sequencia" }
P.Missoes = {
	gols = { texto = "Marque 10 gols", alvo = 10, moedas = 80 },
	perfeitos = { texto = "Marque 4 gols com chute perfeito", alvo = 4, moedas = 100 },
	aneis = { texto = "Passe por 8 anéis em chutes que viram gol", alvo = 8, moedas = 90 },
	treinos = { texto = "Faça 60 repetições na cadeira", alvo = 60, moedas = 70 },
	raros = { texto = "Revele 2 craques raros ou melhores", alvo = 2, moedas = 110 },
	sequencia = { texto = "Marque 3 gols seguidos", alvo = 3, moedas = 100, maior = true }, -- vale a maior, nao a soma
}

-- numero do dia; vira a meia-noite de Brasilia
function P.dia(agora: number): number
	return math.floor((agora - 3 * 3600) / 86400)
end

function P.missoesDoDia(dia: number): { string }
	local lista, rng = table.clone(P.Ordem), Random.new(dia)
	for i = #lista, 2, -1 do
		local j = rng:NextInteger(1, i)
		lista[i], lista[j] = lista[j], lista[i]
	end
	return table.move(lista, 1, P.PorDia, 1, {})
end

-- qual dia da semana de premios sai se pegar hoje (nil = ja pegou)
function P.proximaSerie(ultimo: number, serie: number, hoje: number): number?
	if ultimo >= hoje then
		return nil
	end
	return if ultimo == hoje - 1 then serie % #P.Dias + 1 else 1
end

function P.moedas(base: number, area: number): number
	return base * Areas.Areas[math.clamp(area, 1, #Areas.Areas)].premio
end

local function inteiro(v, maximo)
	return if typeof(v) == "number" and v == v and v >= 0 then math.min(math.floor(v), maximo) else 0
end

-- so passa o que existe e no formato certo, venha do jogador ou do DataStore
function P.limparAjustes(bruto)
	bruto = if typeof(bruto) == "table" then bruto else {}
	local r = {}
	for _, nome in { "Geral", "Musica", "Efeitos" } do
		if typeof(bruto[nome]) == "number" and bruto[nome] == bruto[nome] then
			r[nome] = math.clamp(math.round(bruto[nome]), 0, 100)
		end
	end
	for _, nome in { "calmo", "pularRepetidos", "semConvites" } do
		if typeof(bruto[nome]) == "boolean" then
			r[nome] = bruto[nome]
		end
	end
	local idioma = if bruto.idioma == "pt" then "pt-br" else bruto.idioma -- "pt" é de antes de separar Brasil e Portugal
	if table.find({ "en", "pt-br", "pt-pt", "es", "fr" }, idioma) then
		r.idioma = idioma
	end
	return r
end

function P.limpar(bruto)
	bruto = if typeof(bruto) == "table" then bruto else {}
	local diario = if typeof(bruto.diario) == "table" then bruto.diario else {}
	local missoes = if typeof(bruto.missoes) == "table" then bruto.missoes else {}
	local p, pegas, codigos, n = {}, {}, {}, 0
	for id, m in P.Missoes do
		local feito = if typeof(missoes.p) == "table" then inteiro(missoes.p[id], m.alvo) else 0
		if feito > 0 then
			p[id] = feito
		end
		if typeof(missoes.pegas) == "table" and missoes.pegas[id] == true then
			pegas[id] = true
		end
	end
	for codigo, usado in if typeof(bruto.codigos) == "table" then bruto.codigos else {} do
		if typeof(codigo) == "string" and #codigo <= 20 and usado == true and n < 300 then
			codigos[codigo] = true
			n += 1
		end
	end
	local desligados = nil
	for atributo, sim in if typeof(bruto.desligados) == "table" then bruto.desligados else {} do
		if typeof(atributo) == "string" and #atributo <= 40 and sim == true then
			desligados = desligados or {}
			desligados[atributo] = true
		end
	end
	return {
		diario = { dia = inteiro(diario.dia, 1e6), serie = inteiro(diario.serie, #P.Dias), secreto = if diario.secreto == true then true else nil }, -- secreto: garantido do dia 7, ate marcar o gol
		missoes = { dia = inteiro(missoes.dia, 1e6), p = p, pegas = pegas },
		codigos = codigos,
		ajustes = P.limparAjustes(bruto.ajustes),
		chuteira = inteiro(bruto.chuteira, Config.ChuteiraMaxima),
		guia = bruto.guia == true,
		grupo = if bruto.grupo == true then true else nil, -- ja pegou o bau do grupo
		desligados = desligados, -- passes que o dono desligou por enquanto
		times = Clube.limparTimes(bruto.times), -- times salvos da aba Time
		index = Index.limpar(bruto.index), -- descobertas e premios do Index
		venda = Venda.limpar(bruto.venda), -- raridades marcadas na auto-venda
	}
end

return P
