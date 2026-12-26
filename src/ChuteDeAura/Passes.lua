-- Game passes: a lista e o que cada um faz. Servidor e cliente usam este mesmo modulo.
-- PARA VENDER: crie o passe no Creator Hub com o preco sugerido, copie o numero dele para "id" e publique o jogo.
-- Com id = 0 o passe nao aparece para os jogadores; no Studio ele aparece com o botao TESTAR, de graca e so naquele teste.
--   atributo   = nome no jogador; so o servidor liga (Extras confere a compra no Roblox)
--   preco      = sugestao. A loja mostra sempre o preco real que vem do Roblox
--   alternar   = o dono pode ligar e desligar      pacote = da todos os outros, menos os marcados com foraDoPacote
--   sorte      = mexe na chance de sair craque raro. Some para quem a lei do pais nao permite (PolicyService); o texto precisa dizer o numero
local Catalogo = require(game:GetService("ReplicatedStorage"):WaitForChild("SistemaAuras"):WaitForChild("CatalogoAuras"))
local Boosts = require(script.Parent:WaitForChild("Boosts")) -- niveis comprados na tela de treino
local Passes = {}

Passes.Lista = {
	{ atributo = "PasseTime7", id = 2133814670, preco = 49, icone = "coroa", cor = "dourado", nome = "+3 Equip", texto = "Equipe mais 3 craques, até 7 com o capitão." },
	{ atributo = "PasseMochila750", id = 2133496127, preco = 39, icone = "mochila", cor = "laranja", nome = "More Stars Space", texto = "Libere 750 vagas para craques, incluindo as cópias." },
	{ atributo = "PasseAura", id = 2133960422, preco = 49, icone = "coroa", cor = "rosa", sorte = true, foraDoPacote = true, nome = "AURA SUPREMA", texto = "A melhor aura! Sorte +100%, força x1,5, moedas e cristais x1,5." },
	{ atributo = "PassePacote", id = 2133698729, preco = 85, icone = "presente", cor = "dourado", sorte = true, foraDoPacote = true, pacote = true, nome = "PACOTE COMPLETO", texto = "Todos os passes desta tela de uma vez, menos a Aura Suprema." },
	{ atributo = "PasseSorte", id = 2134058306, preco = 19, icone = "trevo", cor = "limao", sorte = true, nome = "SORTE EM DOBRO", texto = "Sua sorte vale x2 em todo gol. Veja as chances no botão acima." },
	{ atributo = "PasseTriplo", id = 2133814877, preco = 59, icone = "ovoLendario", bonecos = { "neymaravilha", "peleco", "mexe" }, cor = "rosa", sorte = true, nome = "CRAQUES EM TRIPLO", texto = "Até 3 craques por gol, conforme as vagas na mochila." },
	{ atributo = "PasseForca", id = 2134074474, preco = 19, icone = "fogo", cor = "vermelho", sorte = true, nome = "FORÇA EM DOBRO", texto = "Todo chute sai com x2 de força: vai mais longe e passa do goleiro." },
	{ atributo = "PassePerfeito", id = 2133900442, preco = 25, icone = "estrela", cor = "roxo", sorte = true, alternar = true, nome = "CHUTE PERFEITO", texto = "Um toque e o chute sai PERFEITO. Sorte +0,5 e x1,3, igual ao manual." },
	{ atributo = "PasseTreinoPerfeito", id = 2133420180, preco = 19, icone = "pocaoVerde", cor = "verde", alternar = true, nome = "TREINO PERFEITO", texto = "Toda repetição na cadeira vale PERFEITO (x2), sem tocar em nada." },
	{ atributo = "PasseAutoChute", id = 2133646925, preco = 15, icone = "ima", cor = "azul", alternar = true, nome = "CHUTE AUTOMÁTICO", texto = "Fique parado no círculo e o jogo chuta sozinho, sem parar." },
	{ atributo = "PasseMoedas", id = 2133576730, preco = 9, icone = "ouro", cor = "dourado", nome = "MOEDAS EM DOBRO", texto = "Todo gol rende o dobro de moedas, para sempre." },
	{ atributo = "PasseTreino", id = 2133176050, preco = 15, icone = "espada", cor = "laranja", nome = "TREINO EM DOBRO", texto = "Cada repetição dá o dobro de poder, para sempre." },
	{ atributo = "PasseCristais", id = 2133758729, preco = 9, icone = "cristal", cor = "roxo", nome = "CRISTAIS EM DOBRO", texto = "Todo cristal que você ganhar vem em dobro. Compre auras mais rápido!" },
	{ atributo = "PasseVelocidade", id = 2133878587, preco = 5, icone = "pocaoLaranja", cor = "laranja", alternar = true, nome = "VELOCIDADE EM DOBRO", texto = "Corra com o dobro da sua velocidade (até 150)." },
	{ atributo = "PassePremios", id = 2133304215, preco = 9, icone = "calendario", cor = "verde", nome = "PRÊMIOS EM DOBRO", texto = "Prêmio diário, missões e códigos pagam o dobro." },
	{ atributo = "PasseSequencia", id = 2133956461, preco = 5, icone = "trofeu", cor = "rosa", nome = "SEQUÊNCIA PROTEGIDA", texto = "Errou o chute? Perde só 25% da sequência de gols, em vez de tudo." },
}

function Passes.achar(atributo)
	for _, passe in Passes.Lista do
		if passe.atributo == atributo then
			return passe
		end
	end
	return nil
end
function Passes.tem(p, atributo)
	return p:GetAttribute(atributo) == true
end
-- tem o passe e nao desligou
function Passes.ativo(p, atributo)
	return p:GetAttribute(atributo) == true and not p:GetAttribute(atributo .. "Off")
end

local function daAura(p, campo)
	local aura = Catalogo.aura(p:GetAttribute("AuraEquipada"))
	return if aura and aura[campo] then aura[campo] else 1
end
-- vezes na forca do chute
function Passes.forca(p)
	return (if Passes.tem(p, "PasseForca") then 2 else 1) * daAura(p, "forca") * Boosts.vezes(p, "Chute")
end
-- forca que vale contra o goleiro e a rede. O treino e o Renascer usam o atributo Poder, sem passe
function Passes.poderDoChute(p, inicial)
	return (p:GetAttribute("Poder") or inicial or 1) * Passes.forca(p)
end
-- gols seguidos que sobram depois de errar: com o passe, perde 25% (sempre pelo menos 1)
Passes.PerdaSequencia = 0.25
function Passes.aposErro(p, sequencia)
	return if Passes.tem(p, "PasseSequencia") then math.floor(sequencia * (1 - Passes.PerdaSequencia)) else 0
end
-- vezes nas moedas e nos cristais (aura em uso)
function Passes.ganho(p)
	return daAura(p, "ganho")
end

return Passes
