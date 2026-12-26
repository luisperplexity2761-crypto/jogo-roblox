--!strict
-- Catalogo da loja de auras. Servidor e cliente usam esta mesma lista.
-- >>> PARA CRIAR UMA AURA NOVA <<< copie uma linha de C.Lista, troque o id (nunca repita nem mude um id ja vendido) e os numeros.
--   preco  = em Cristais          sorte = quanto soma na Sorte de quem usa (0.1 = +10%)
--   visual = qual efeito usar: faisca, chama, gelo, trovao, sombra, inferno, galaxia ou divina (modulo VisualAuras)
--   cores  = { principal, clara, escura }: o mesmo efeito com outras cores vira outra aura
--   icone  = nome de um icone do Kit
--   passe  = aura que so sai com Robux: atributo do passe na lista de ChuteDeAura.Passes (preco fica 0)
--   forca e ganho = vezes na forca do chute e nas moedas/cristais
local rgb = Color3.fromRGB
local C = {}

export type Aura = {
	id: string, nome: string, raridade: string, preco: number, sorte: number,
	descricao: string, icone: string, visual: string, cores: { Color3 },
	passe: string?, forca: number?, ganho: number?,
}

C.Lista = {
	{ id = "faisca", nome = "Faísca", raridade = "Comum", preco = 80, sorte = 0.05, visual = "faisca", icone = "estrela",
		descricao = "Centelhas douradas giram em volta de você.", cores = { rgb(255, 190, 50), rgb(255, 244, 190), rgb(200, 100, 20) } },
	{ id = "chama_azul", nome = "Chama Azul", raridade = "Raro", preco = 250, sorte = 0.1, visual = "chama", icone = "fogo",
		descricao = "Fogo azul sobe do chão e solta brasas.", cores = { rgb(50, 140, 255), rgb(190, 235, 255), rgb(20, 50, 170) } },
	{ id = "nevasca", nome = "Nevasca", raridade = "Raro", preco = 600, sorte = 0.15, visual = "gelo", icone = "cristal",
		descricao = "Cristais de gelo orbitam numa névoa fria.", cores = { rgb(120, 220, 255), rgb(240, 252, 255), rgb(60, 120, 210) } },
	{ id = "trovao", nome = "Trovão", raridade = "Epico", preco = 1400, sorte = 0.2, visual = "trovao", icone = "pocaoLaranja",
		descricao = "Raios estalam pelo corpo a cada passo.", cores = { rgb(255, 224, 60), rgb(255, 255, 225), rgb(110, 80, 255) } },
	{ id = "abissal", nome = "Abissal", raridade = "Epico", preco = 3000, sorte = 0.25, visual = "sombra", icone = "pocaoRoxa",
		descricao = "Fumaça das trevas com energia roxa subindo.", cores = { rgb(150, 50, 255), rgb(225, 170, 255), rgb(26, 10, 44) } },
	{ id = "inferno", nome = "Inferno", raridade = "Lendario", preco = 6000, sorte = 0.3, visual = "inferno", icone = "vulcao",
		descricao = "Chamas enormes, brasas e bolas de fogo.", cores = { rgb(255, 90, 20), rgb(255, 225, 120), rgb(120, 14, 10) } },
	{ id = "galaxia", nome = "Galáxia", raridade = "Mitico", preco = 12000, sorte = 0.4, visual = "galaxia", icone = "gema",
		descricao = "Planetas, anéis de estrelas e poeira cósmica.", cores = { rgb(120, 80, 255), rgb(110, 240, 255), rgb(255, 90, 210) } },
	{ id = "divina", nome = "Divina", raridade = "Secreto", preco = 25000, sorte = 0.5, visual = "divina", icone = "coroa",
		descricao = "Auréola, luz sagrada e plumas douradas.", cores = { rgb(255, 208, 90), rgb(255, 252, 235), rgb(90, 255, 215) } },
	{ id = "suprema", nome = "Suprema", raridade = "Exclusiva", preco = 0, passe = "PasseAura", sorte = 1, forca = 1.5, ganho = 1.5, visual = "suprema", icone = "coroa",
		descricao = "Asas de luz, coroa e energia arco-íris. Força, moedas e cristais x1,5.", cores = { rgb(255, 60, 200), rgb(255, 226, 150), rgb(90, 60, 255) } },
} :: { Aura }

-- quem nao tem aura ganha esta so enquanto carrega o chute. Nao aparece na loja.
C.Carga = { id = "carga", nome = "Carga", raridade = "Comum", preco = 0, sorte = 0, visual = "chama", icone = "fogo", descricao = "", cores = { rgb(255, 205, 70), rgb(255, 246, 200), rgb(210, 110, 20) } } :: Aura

local porId: { [string]: Aura } = {}
for _, aura in C.Lista do
	assert(porId[aura.id] == nil, "id de aura repetido: " .. aura.id)
	porId[aura.id] = aura
end

function C.aura(id: any): Aura?
	return if typeof(id) == "string" then porId[id] else nil
end

return C
