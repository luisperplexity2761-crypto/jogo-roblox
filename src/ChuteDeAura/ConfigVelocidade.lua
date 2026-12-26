--!strict
-- Boost de velocidade de correr, comprado com moedas na Loja. Servidor e cliente usam os mesmos numeros.
local Passes = require(script.Parent:WaitForChild("Passes"))
local V = {}

V.Base = 28.5 -- velocidade de quem ainda nao comprou nada
V.Limite = 100
V.LimiteDobro = 150 -- com o passe de velocidade em dobro

export type Nivel = { velocidade: number, preco: number }
V.Niveis = {
	{ velocidade = 34, preco = 100 },
	{ velocidade = 40, preco = 300 },
	{ velocidade = 47, preco = 1000 },
	{ velocidade = 54, preco = 3000 },
	{ velocidade = 62, preco = 8000 },
	{ velocidade = 70, preco = 25000 },
	{ velocidade = 78, preco = 70000 },
	{ velocidade = 86, preco = 200000 },
	{ velocidade = 93, preco = 500000 },
	{ velocidade = 100, preco = 1500000 },
} :: { Nivel }

function V.velocidade(nivel: number): number
	local n = V.Niveis[math.min(nivel, #V.Niveis)]
	return math.min(if n then n.velocidade else V.Base, V.Limite)
end

-- velocidade de verdade: nivel comprado com moedas mais os passes
function V.final(player: Player, nivel: number): number
	if Passes.ativo(player, "PasseVelocidade") then
		return math.min(V.velocidade(nivel) * 2, V.LimiteDobro)
	end
	return V.velocidade(nivel)
end

return V
