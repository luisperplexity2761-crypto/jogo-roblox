-- Boosts de Robux da tela de treino: 5 tipos, de x2 a x5, para sempre. Servidor e cliente usam este mesmo modulo.
-- PARA VENDER: ponha os 20 passes a venda no Creator Hub, mude Boosts.AVenda para true e publique o jogo.
-- Com AVenda = false (ou id = 0) nada aparece para os jogadores; no Studio aparece o botao TESTAR, de graca e so naquele teste.
-- >>> AJUSTE AQUI <<<
--   vezes = o multiplicador do nivel      preco = sugestao; a tela mostra sempre o preco real que vem do Roblox
--   sorte = mexe na chance de craque raro (chute mais forte vai mais alto). Some onde a lei nao permite (PolicyService)
-- O Roblox nao deixa esconder passes: qualquer nivel pode ser comprado direto pela pagina do jogo.
-- Por isso cada passe custa o que ele entrega, sem depender dos anteriores.
-- Desconto: "Tudo" custa 3/4 dos quatro avulsos do mesmo nivel (12 -> 9).
-- Os 5 passes "MAX" (2133936292, 2133728640, 2133204192, 2133794529 e 2133758511) nao sao usados: deixe fora de venda.
-- Regras: o nivel maior substitui o menor (x3 nao soma com x2); entre o tipo e o "Tudo" vale o maior;
-- e o resultado multiplica os passes da loja (x3 com o dobro da loja da x6).
-- Sorte: multiplica exatamente a chance de cada gol (x5 = 5 vezes). Nao entra na sorte da altura, senao x5 viraria ate x50.
local Boosts = {}
Boosts.AVenda = true -- chave geral da venda

Boosts.Tipos = {
	{ id = "Tudo", icone = "estrela", cor = "dourado", sorte = true, nome = "TUDO", texto = "Chute, treino, dinheiro e sorte de uma vez!",
		niveis = { { vezes = 2, preco = 9, id = 2132908185 }, { vezes = 3, preco = 24, id = 2133238103 }, { vezes = 4, preco = 39, id = 2133118242 }, { vezes = 5, preco = 54, id = 2133070148 } } },
	{ id = "Chute", icone = "fogo", cor = "vermelho", sorte = true, nome = "CHUTE", texto = "Chute mais forte, bola mais longe.",
		niveis = { { vezes = 2, preco = 3, id = 2133525340 }, { vezes = 3, preco = 8, id = 2133545624 }, { vezes = 4, preco = 13, id = 2133582795 }, { vezes = 5, preco = 18, id = 2133788454 } } },
	{ id = "Treino", icone = "espada", cor = "laranja", nome = "TREINO", texto = "Mais poder em cada repetição.",
		niveis = { { vezes = 2, preco = 3, id = 2133876451 }, { vezes = 3, preco = 8, id = 2133140245 }, { vezes = 4, preco = 13, id = 2133246010 }, { vezes = 5, preco = 18, id = 2133152213 } } },
	{ id = "Moedas", icone = "ouro", cor = "verde", nome = "DINHEIRO", texto = "Mais moedas em cada gol.",
		niveis = { { vezes = 2, preco = 3, id = 2133924262 }, { vezes = 3, preco = 8, id = 2133724443 }, { vezes = 4, preco = 13, id = 2133232190 }, { vezes = 5, preco = 18, id = 2133234184 } } },
	{ id = "Sorte", icone = "trevo", cor = "limao", sorte = true, nome = "SORTE", texto = "Mais chance de craque raro em cada gol.",
		niveis = { { vezes = 2, preco = 3, id = 2133236199 }, { vezes = 3, preco = 8, id = 2133904566 }, { vezes = 4, preco = 13, id = 2133234185 }, { vezes = 5, preco = 18, id = 2133610632 } } },
}

if not Boosts.AVenda then
	for _, tipo in Boosts.Tipos do
		for _, nivel in tipo.niveis do
			nivel.id = 0
		end
	end
end

-- atributos do jogador (BoostTudo, BoostChute...) com o maior nivel comprado; so o servidor escreve
Boosts.Atributos = {}
for _, tipo in Boosts.Tipos do
	tipo.atributo = "Boost" .. tipo.id
	tipo.direto = tipo.niveis[#tipo.niveis] -- o maior nivel, oferecido ao lado do proximo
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

-- o x5 direto, para mostrar ao lado do proximo nivel; nil se o proximo ja e ele ou se o preco nao chegou.
-- precoDe(passe) = preco real em Robux, ou nil se nao da para comprar
function Boosts.oferta(p, tipo, precoDe)
	local nivel = Boosts.proximo(p, tipo)
	if not nivel or nivel == tipo.direto or not precoDe(tipo.direto) then
		return nil
	end
	return tipo.direto
end

-- todos os passes de um tipo, do que da mais para o que da menos
function Boosts.passesDe(tipo)
	local lista = {}
	for i = #tipo.niveis, 1, -1 do
		table.insert(lista, tipo.niveis[i])
	end
	return lista
end

return Boosts
