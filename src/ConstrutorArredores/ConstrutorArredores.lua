--!nocheck
-- Ferramenta de montagem (nao roda no jogo): detalha a parte de FORA do muro de cada mapa.
-- Rodar no modo Edit: require(clone).montar(N). Pode rodar de novo: apaga e refaz so workspace.ArredoresMundos.CampoN.
-- Fica fora de CampoN.Mundo de proposito: a abertura do mapa espera carregar todas as pecas daquela pasta.
-- Desfazer: apagar workspace.ArredoresMundos.
local B = {}
local Pecas = require(script.Pecas)

function B.montar(n, refazerMoldes)
	local raiz = workspace:FindFirstChild("ArredoresMundos")
	if not raiz then
		raiz = Instance.new("Folder")
		raiz.Name = "ArredoresMundos"
		raiz.Parent = workspace
	end
	local velho = raiz:FindFirstChild("Campo" .. n)
	if velho then velho:Destroy() end
	local pasta = Instance.new("Folder")
	pasta.Name = "Campo" .. n
	pasta.Parent = raiz
	local mapa = require(script["Mapa" .. n])
	local E = Pecas.novo(pasta, 400 + (n - 1) * 5000, mapa.semente or n * 77, refazerMoldes)
	mapa.montar(E)
	return #pasta:GetDescendants()
end

return B
