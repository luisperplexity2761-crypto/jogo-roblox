-- INDEX: regras das colecoes que dao premio. Servidor e cliente usam as mesmas.
-- O que o jogador ja descobriu fica em d.extras.index e nunca diminui: fundir ou trocar um craque nao apaga nada.
--   v = { [id do craque] = marcas }, somando 1 (Normal), 2 (Gold) e 4 (Diamond)
--   p = { [chave do premio] = true }, os premios ja pegos
-- Carta recebida em troca nao conta: senao um Diamond emprestado completaria o index de todo mundo.
-- Secreto fica fora dos indexes comuns e tem o dele.
local Config = require(script.Parent.Config)
local I = {}

I.Versoes = { "NORMAL", "GOLD", "DIAMOND" }
I.Copias = { 1, 5, 15 } -- quantas cartas iguais cada versao gasta (5 viram 1 Gold, 3 Gold viram 1 Diamond)
local MARCA = { 1, 2, 4 }

-- >>> AJUSTE AQUI <<< premios. moedas sao multiplicadas pelo premio da melhor area do jogador.
I.Premios = {
	campo = { { moedas = 1500, cristais = 300 }, { moedas = 4000, cristais = 800 }, { moedas = 10000, cristais = 2000 } },
	raridade = { { moedas = 2500, cristais = 500 }, { moedas = 6000, cristais = 1200 }, { moedas = 15000, cristais = 3000 } },
	completo = { { moedas = 5000, cristais = 2000 }, { moedas = 15000, cristais = 6000 }, { moedas = 40000, cristais = 15000 } },
	secreto = { moedas = 20000, cristais = 5000 },
	impossivel = { moedas = 100000, cristais = 25000 },
}
-- quem o jogador ganha em cada index. Gold e Diamond dao o mesmo craque nessa edicao.
I.Exclusivos = {
	campo1 = "tostaozinho", campo2 = "bebetorrao", campo3 = "arshavinverno", campo4 = "adrivulcao", campo5 = "platinave", campo6 = "bequenbauer",
	Comum = "riquelento", Raro = "batistouro", Epico = "cantonante", Lendario = "vanbastao", Mitico = "estefoguete",
	completo = "neymar2011", Secreto = "eusebicudo", impossivel = "peleco",
}
-- BADGES do Roblox. id 0 = ainda nao criada: o jogo segue sem ela.
I.Badges = {
	campo1_1 = 0, campo2_1 = 0, campo3_1 = 0, campo4_1 = 0, campo5_1 = 0, campo6_1 = 0,
	Comum_1 = 0, Raro_1 = 0, Epico_1 = 0, Lendario_1 = 0, Mitico_1 = 0,
	Secreto_1 = 0, completo_2 = 0, completo_3 = 0, impossivel = 0,
}

-- quais craques cada index pede -------------------------------------------
I.Grupos = {} -- na ordem da tela: seis ilhas e cinco raridades
I.Cartas = { completo = {}, Secreto = {} } :: { [string]: { string } }
for campo, ids in Config.Campos do
	local g = "campo" .. campo
	table.insert(I.Grupos, g)
	I.Cartas[g] = {}
	for _, id in ids do
		local r = Config.craque(id).raridade
		if r == "Secreto" then
			table.insert(I.Cartas.Secreto, id)
		else
			I.Cartas[r] = I.Cartas[r] or {}
			table.insert(I.Cartas[g], id)
			table.insert(I.Cartas[r], id)
			table.insert(I.Cartas.completo, id)
		end
	end
end
for _, r in Config.OrdemRaridades do
	if r ~= "Secreto" then
		table.insert(I.Grupos, r)
	end
end

function I.chave(grupo: string, k: number): string
	return if grupo == "impossivel" then grupo else grupo .. "_" .. k
end
I.Chaves = {} -- chave -> { grupo, k }
for _, g in I.Grupos do
	for k = 1, 3 do
		I.Chaves[I.chave(g, k)] = { grupo = g, k = k }
	end
end
for k = 1, 3 do
	I.Chaves[I.chave("completo", k)] = { grupo = "completo", k = k }
end
I.Chaves.Secreto_1 = { grupo = "Secreto", k = 1 }
I.Chaves.impossivel = { grupo = "impossivel", k = 1 }

-- o que o jogador ja descobriu ----------------------------------------------
function I.tem(index, id: string, k: number): boolean
	return index ~= nil and bit32.band(index.v[id] or 0, MARCA[k]) ~= 0
end
-- Ter Gold ou Diamond conta as versoes de baixo: so se chega la passando por elas.
function I.marcar(index, id: string, k: number): boolean
	local c = Config.craque(id)
	if not c or c.exclusivo or k < 1 then
		return false
	end
	local antes = index.v[id] or 0
	local depois = bit32.bor(antes, 2 ^ math.min(k, 3) - 1)
	index.v[id] = depois
	return depois ~= antes
end
function I.contar(index, grupo: string, k: number): (number, number)
	if grupo == "impossivel" then -- tres versoes completas
		local n = 0
		for j = 1, 3 do
			local a, b = I.contar(index, "completo", j)
			n += if a >= b then 1 else 0
		end
		return n, 3
	end
	local n = 0
	for _, id in I.Cartas[grupo] do
		if I.tem(index, id, k) then
			n += 1
		end
	end
	return n, #I.Cartas[grupo]
end
function I.completo(index, chave: string): boolean
	local g = I.Chaves[chave]
	if not g then
		return false
	end
	local n, total = I.contar(index, g.grupo, g.k)
	return n >= total
end
function I.pegou(index, chave: string): boolean
	return index.p[chave] == true
end
-- tem premio esperando?
function I.podePegar(index): boolean
	for chave in I.Chaves do
		if not I.pegou(index, chave) and I.completo(index, chave) then
			return true
		end
	end
	return false
end

-- moedas, cristais, id do craque (nil se nao der) e edicao dele
function I.premio(chave: string): (number, number, string?, number)
	local g = I.Chaves[chave]
	local tabela = if g.grupo == "completo" then I.Premios.completo[g.k]
		elseif g.grupo == "impossivel" then I.Premios.impossivel
		elseif g.grupo == "Secreto" then I.Premios.secreto
		elseif g.grupo:sub(1, 5) == "campo" then I.Premios.campo[g.k]
		else I.Premios.raridade[g.k]
	return tabela.moedas, tabela.cristais, I.Exclusivos[g.grupo], g.k
end

-- dados salvos -----------------------------------------------------------------
function I.novo()
	return { v = {}, p = {} }
end
-- so passa o que existe, no formato certo. nil = jogador de antes do index (o servidor preenche com o que ele tem)
function I.limpar(bruto)
	if typeof(bruto) ~= "table" then
		return nil
	end
	local r = I.novo()
	for id, m in if typeof(bruto.v) == "table" then bruto.v else {} do
		if typeof(id) == "string" and typeof(m) == "number" and m == m and m >= 1 and m <= 7 then
			local c = Config.craque(id)
			if c and not c.exclusivo then
				r.v[id] = math.floor(m)
			end
		end
	end
	for chave, sim in if typeof(bruto.p) == "table" then bruto.p else {} do
		if sim == true and I.Chaves[chave] then
			r.p[chave] = true
		end
	end
	return r
end

return I
