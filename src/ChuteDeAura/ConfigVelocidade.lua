--!strict
-- Boost de velocidade de correr, comprado com moedas na Loja. Servidor e cliente usam os mesmos numeros.
local V = {}

V.Base = 16 -- velocidade de quem ainda nao comprou nada
V.Limite = 100

export type Nivel = { velocidade: number, preco: number }
V.Niveis = {
	{ velocidade = 22, preco = 100 },
	{ velocidade = 28, preco = 300 },
	{ velocidade = 35, preco = 1000 },
	{ velocidade = 43, preco = 3000 },
	{ velocidade = 51, preco = 8000 },
	{ velocidade = 60, preco = 25000 },
	{ velocidade = 70, preco = 70000 },
	{ velocidade = 80, preco = 200000 },
	{ velocidade = 90, preco = 500000 },
	{ velocidade = 100, preco = 1500000 },
} :: { Nivel }

function V.velocidade(nivel: number): number
	local n = V.Niveis[math.min(nivel, #V.Niveis)]
	return math.min(if n then n.velocidade else V.Base, V.Limite)
end

return V
