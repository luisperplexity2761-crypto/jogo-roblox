-- Boosts de Robux da tela de treino: 5 tipos, de x2 a x5, para sempre. Servidor e cliente usam este mesmo modulo.
-- PARA VENDER: crie um game pass para cada nivel no Creator Hub, copie o numero dele para "id" e publique o jogo.
-- Com id = 0 o nivel nao aparece para os jogadores; no Studio ele aparece com o botao TESTAR, de graca e so naquele teste.
-- >>> AJUSTE AQUI <<<
--   vezes = o multiplicador do nivel      preco = sugestao; a tela mostra sempre o preco real que vem do Roblox
--   sorte = mexe na chance de craque raro (chute mais forte vai mais alto). Some onde a lei nao permite (PolicyService)
--   direto = passe a parte que pula para o x5 com desconto; so aparece se sair mais barato que os niveis que faltam
-- Crie todos como NAO LISTADOS (Unlisted): senao da para comprar so o ultimo nivel pela pagina do jogo.
-- Desconto: 25% em tudo. "Tudo" = 3/4 dos quatro avulsos do mesmo nivel (12 -> 9); direto = 3/4 da soma dos niveis (24 -> 18).
-- Regras: o nivel maior substitui o menor (x3 nao soma com x2); entre o tipo e o "Tudo" vale o maior;
-- e o resultado multiplica os passes da loja (x3 com o dobro da loja da x6).
-- Sorte: multiplica exatamente a chance de cada gol (x5 = 5 vezes). Nao entra na sorte da altura, senao x5 viraria ate x50.
local Boosts = {}

Boosts.Tipos = {
	{ id = "Tudo", icone = "estrela", cor = "dourado", sorte = true, nome = "TUDO", texto = "Chute, treino, dinheiro e sorte de uma vez!",
		niveis = { { vezes = 2, preco = 9, id = 0 }, { vezes = 3, preco = 15, id = 0 }, { vezes = 4, preco = 21, id = 0 }, { vezes = 5, preco = 27, id = 0 } }, direto = { vezes = 5, preco = 54, id = 0 } },
	{ id = "Chute", icone = "fogo", cor = "vermelho", sorte = true, nome = "CHUTE", texto = "Chute mais forte, bola mais longe.",
		niveis = { { vezes = 2, preco = 3, id = 0 }, { vezes = 3, preco = 5, id = 0 }, { vezes = 4, preco = 7, id = 0 }, { vezes = 5, preco = 9, id = 0 } }, direto = { vezes = 5, preco = 18, id = 0 } },
	{ id = "Treino", icone = "espada", cor = "laranja", nome = "TREINO", texto = "Mais poder em cada repetição.",
		niveis = { { vezes = 2, preco = 3, id = 0 }, { vezes = 3, preco = 5, id = 0 }, { vezes = 4, preco = 7, id = 0 }, { vezes = 5, preco = 9, id = 0 } }, direto = { vezes = 5, preco = 18, id = 0 } },
	{ id = "Moedas", icone = "ouro", cor = "verde", nome = "DINHEIRO", texto = "Mais moedas em cada gol.",
		niveis = { { vezes = 2, preco = 3, id = 0 }, { vezes = 3, preco = 5, id = 0 }, { vezes = 4, preco = 7, id = 0 }, { vezes = 5, preco = 9, id = 0 } }, direto = { vezes = 5, preco = 18, id = 0 } },
	{ id = "Sorte", icone = "trevo", cor = "limao", sorte = true, nome = "SORTE", texto = "Mais chance de craque raro em cada gol.",
		niveis = { { vezes = 2, preco = 3, id = 0 }, { vezes = 3, preco = 5, id = 0 }, { vezes = 4, preco = 7, id = 0 }, { vezes = 5, preco = 9, id = 0 } }, direto = { vezes = 5, preco = 18, id = 0 } },
}

-- atributos do jogador (BoostTudo, BoostChute...) com o maior nivel comprado; so o servidor escreve
Boosts.Atributos = {}
for _, tipo in Boosts.Tipos do
	tipo.atributo = "Boost" .. tipo.id
	table.insert(Boosts.Atributos, tipo.atributo)
end
local EFEITOS = { "Chute", "Treino", "Moedas", "Sorte" } -- o que o "Tudo" multiplica

function Boosts.achar(id)
	for _, tipo in Boosts.Tipos do
		if tipo.id == id then
			return tipo
		end
	end
	return nil
end

local function comprado(p, id)
	return p:GetAttribute("Boost" .. id) or 1
end

-- quanto multiplica agora: "Chute", "Treino", "Moedas" ou "Sorte". Para "Tudo", o que ja vale em todos
function Boosts.vezes(p, id)
	if id == "Tudo" then
		local menor = math.huge
		for _, efeito in EFEITOS do
			menor = math.min(menor, comprado(p, efeito))
		end
		return math.max(comprado(p, "Tudo"), menor)
	end
	return math.max(comprado(p, id), comprado(p, "Tudo"))
end

-- o proximo nivel que ainda melhora alguma coisa (nil = ja esta no maximo)
function Boosts.proximo(p, tipo)
	local agora = Boosts.vezes(p, tipo.id)
	for _, nivel in tipo.niveis do
		if nivel.vezes > agora then
			return nivel
		end
	end
	return nil
end

-- x5 de uma vez: devolve o passe e quanto custariam os niveis que faltam; nil se nao sair mais barato.
-- precoDe(passe) = preco real em Robux, ou nil se nao da para comprar ou ainda nao chegou
function Boosts.oferta(p, tipo, precoDe)
	local agora, soma, faltam = Boosts.vezes(p, tipo.id), 0, 0
	for _, nivel in tipo.niveis do
		if nivel.vezes > agora then
			local preco = precoDe(nivel)
			if not preco then
				return nil
			end
			soma += preco
			faltam += 1
		end
	end
	local preco = precoDe(tipo.direto)
	if faltam < 2 or not preco or preco >= soma then
		return nil
	end
	return tipo.direto, soma
end

-- todos os passes de um tipo, do que da mais para o que da menos
function Boosts.passesDe(tipo)
	local lista = { tipo.direto }
	for i = #tipo.niveis, 1, -1 do
		table.insert(lista, tipo.niveis[i])
	end
	return lista
end

return Boosts
