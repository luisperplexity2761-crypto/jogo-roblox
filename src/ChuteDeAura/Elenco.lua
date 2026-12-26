-- Os 120 craques em formato de boneco. Sao parodias: apelidos inventados, sem nome real, escudo ou foto.
-- visual: p pele (1 clara a 7 escura), c cabelo, cc cor do cabelo, b barba, bc cor da barba, r rosto, s sobrancelha,
--   u uniforme { camisa, detalhe, calcao, meia, e = estampa }, a acessorios, t altura, l largura. Ver o modulo Boneco.
local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local BR, PR = C(250, 250, 255), C(28, 28, 38)
local U = {
	BRA = { C(255, 220, 45), C(20, 155, 85), C(35, 85, 205), C(250, 250, 255), e = "gola" },
	ARG = { C(125, 195, 250), BR, C(30, 35, 60), BR, e = "listras" },
	POR = { C(205, 25, 45), C(20, 135, 75) },
	FRA = { C(35, 60, 160), BR, BR, C(215, 40, 55), e = "peito" },
	ALE = { BR, PR, PR, BR, e = "gola" },
	ESP = { C(210, 25, 40), C(255, 205, 60), C(30, 50, 120), C(30, 50, 120) },
	ITA = { C(40, 105, 215), BR, BR, C(40, 105, 215) },
	HOL = { C(255, 125, 30), PR, BR, C(255, 125, 30) },
	ING = { BR, C(210, 30, 50), C(30, 45, 105), BR, e = "meio" },
	URU = { C(95, 180, 240), PR, PR, PR },
	BEL = { C(200, 30, 45), C(255, 205, 50), PR, C(200, 30, 45), e = "diagonal" },
	CRO = { BR, C(220, 35, 50), BR, C(45, 90, 200), e = "xadrez", n = C(30, 50, 130) },
	NOR = { C(210, 35, 50), BR, C(30, 45, 105), C(30, 45, 105), e = "peito" },
	SUE = { C(255, 215, 50), C(35, 95, 190), C(35, 95, 190), C(255, 215, 50) },
	POL = { BR, C(215, 35, 60), C(215, 35, 60), BR },
	EGI = { C(205, 30, 45), PR, BR, PR },
	COL = { C(255, 210, 45), C(35, 70, 170), C(35, 70, 170), C(205, 40, 50) },
	CMF = { C(30, 145, 85), C(255, 210, 50), C(205, 40, 50), C(255, 210, 50) },
	CMA = { C(255, 140, 40), C(30, 145, 85), BR, C(30, 145, 85) },
	SEN = { BR, C(30, 145, 85), BR, BR },
	NIG = { C(30, 165, 95), BR, BR, C(30, 165, 95), e = "faixas" },
	MAR = { C(190, 30, 45), C(20, 125, 70), C(190, 30, 45), C(190, 30, 45) },
	AGL = { BR, C(30, 150, 85), BR, BR, e = "metade", n = PR },
	COR = { C(230, 50, 65), PR, PR, C(230, 50, 65) },
	GAL = { C(200, 30, 45), C(30, 140, 75), C(200, 30, 45), C(200, 30, 45) },
	GEO = { BR, C(210, 35, 50), BR, BR },
	RUB = { C(205, 25, 40), PR, BR, PR, e = "faixas", n = BR },
	ALV = { BR, PR, PR, BR, e = "listras", n = C(210, 40, 50) },
	VER = { C(30, 130, 75), BR, BR, C(30, 130, 75) },
	TRI = { BR, C(210, 35, 50), BR, BR, e = "peito", n = PR },
	GOL = { C(70, 220, 130), PR, PR, C(70, 220, 130) },
	GRO = { C(255, 120, 190), PR, PR, C(255, 120, 190) },
	GAZ = { C(60, 190, 235), PR, PR, C(60, 190, 235) },
	GAM = { C(255, 205, 50), PR, PR, C(255, 205, 50), e = "diagonal" },
	GCI = { C(95, 100, 115), C(255, 140, 40), C(95, 100, 115), C(95, 100, 115) },
	GRX = { C(140, 80, 220), BR, C(60, 35, 110), C(140, 80, 220) },
	HUN = { C(205, 30, 45), BR, BR, C(30, 130, 75), e = "gola" },
	RUS = { C(225, 240, 255), C(60, 150, 235), C(60, 150, 235), BR, e = "faixas" },
	VUL = { C(45, 25, 30), C(255, 95, 30), C(45, 25, 30), C(255, 95, 30), e = "diagonal" },
	GLX = { C(60, 35, 130), C(190, 130, 255), C(35, 20, 80), C(190, 130, 255), e = "metade", n = BR },
	IGU = { C(60, 200, 90), C(255, 80, 160), C(255, 210, 50), C(60, 200, 90), e = "xadrez" },
}
local GL = { "luvas", "mangalonga" }

local lista = {}
local function J(raridade, id, nome, posicao, numero, selo, bordao, visual)
	local n = C(255, 255, 255)
	table.insert(lista, {
		id = id, nome = nome, raridade = raridade, posicao = posicao, numero = numero, selo = selo, bordao = bordao, visual = visual, festa = visual.festa,
		camisa = visual.u[1], detalhe = visual.u[2] or n,
	})
end

-- SECRETO
J("Secreto", "puskanhao", "Ferenc Puskannon", "Atacante", "10", "HUN", "Canhota de canhão. Bum!", { p = 2, c = "lado", cc = "preto", r = "canto", s = "grossa", u = U.HUN, a = { "capitao" }, t = 0.93, l = 1.12, festa = "soco" })

-- EXCLUSIVOS: premios do Index, fora do sorteio. Forca de cada um em Config.Exclusivos
J("Exclusivo", "tostaozinho", "Tostacoin", "Atacante", "9", "BRA", "Valho cada centavo!", { p = 3, c = "raspado", cc = "preto", r = "sorriso", u = U.BRA, t = 0.92, festa = "dedos_ceu" })
J("Exclusivo", "bebetorrao", "Babybeto", "Atacante", "7", "BRA", "Balancei o bebê e a rede!", { p = 3, c = "surfista", cc = "castanho", r = "feliz", u = U.BRA, a = { "oculos" }, t = 0.95, l = 0.95, festa = "coracao" })
J("Exclusivo", "arshavinverno", "Andrey Arshawinter", "Meia", "23", "RUS", "Gelei o goleiro.", { p = 1, c = "franja", cc = "claro", r = "canto", u = U.RUS, a = { "luvas" }, t = 0.9, festa = "bracos_cruzados" })
J("Exclusivo", "adrivulcao", "Adrivolcano", "Atacante", "10", "BRA", "Cuidado: entrei em erupção!", { p = 5, c = "maquina", r = "grito", s = "brava", u = U.VUL, a = { "tatuagens" }, t = 1.06, l = 1.18, festa = "soco" })
J("Exclusivo", "platinave", "Michel Platinorbit", "Meia", "10", "FRA", "Falta batida em órbita.", { p = 2, c = "cachos", cc = "castanho", r = "leve", u = U.GLX, a = { "capitao" }, festa = "aviao" })
J("Exclusivo", "bequenbauer", "Kaiser Beckenpower", "Zagueiro", "5", "ALE", "Cabeça erguida, coroa também.", { p = 1, c = "charme", cc = "castanho", r = "serio", u = U.ALE, a = { "coroa", "capitao" }, t = 1.05, festa = "bracos_cruzados" })
J("Exclusivo", "riquelento", "Román Riqueslow", "Meia", "10", "ARG", "Sem pressa. Já foi gol.", { p = 3, c = "maquina", r = "serio", u = U.ARG, t = 1.02, festa = "meditar" })
J("Exclusivo", "batistouro", "Gabriel Bullstuta", "Atacante", "9", "ARG", "Touro solto na área!", { p = 2, c = "medio", cc = "loiro", b = "rala", bc = "claro", r = "bravo", u = U.ARG, t = 1.05, l = 1.08, festa = "soco" })
J("Exclusivo", "cantonante", "Eric Cantornado", "Atacante", "7", "FRA", "Gola em pé, gol de pé.", { p = 2, c = "raspado", cc = "castanho", b = "rala", r = "canto", s = "brava", u = U.VER, t = 1.05, l = 1.05, festa = "bracos_cruzados" })
J("Exclusivo", "vanbastao", "Marco Van Blasten", "Atacante", "9", "HOL", "Sem ângulo? Perfeito.", { p = 1, c = "charme", cc = "castanho", r = "sorriso", u = U.HOL, t = 1.08, l = 0.95, festa = "aviao" })
J("Exclusivo", "estefoguete", "Di Stefrocket", "Atacante", "9", "ARG", "3, 2, 1... decolei!", { p = 2, c = "coroinha", cc = "loiro", r = "grito", u = { BR, C(255, 205, 60), BR, BR, e = "gola" }, festa = "aviao" })
J("Exclusivo", "peleco", "King Pelegend", "Atacante", "10", "BRA", "Entende? Mais um!", { p = 6, c = "fade", r = "dentes", u = U.BRA, a = { "coroa" }, t = 0.97, festa = "soco" })
J("Exclusivo", "neymar2011", "Neymarvelous 2011", "Atacante", "11", "BRA", "Moicano em pé, zagueiro no chão!", { p = 4, c = "moicano", cc = "preto", r = "dentes", u = { BR, PR, BR, BR, e = "gola" }, ch = C(255, 110, 30), t = 0.95, l = 0.86, festa = "samba" })
J("Exclusivo", "eusebicudo", "Euseboom", "Atacante", "13", "POR", "De bicudo, do meio da rua!", { p = 6, c = "maquina", r = "canto", s = "grossa", u = { C(190, 20, 45), C(20, 135, 75), BR, C(20, 135, 75), e = "gola" }, ch = C(255, 205, 60), t = 1.03, l = 1.06, festa = "aviao" })
-- premio do bau do grupo LJN Studio (modulo Grupo)
J("Raro", "eljay", "Eljay Ennes", "Atacante", "12", "LJN", "Entrei pela torcida!", { p = 4, c = "fade", r = "feliz", u = { C(120, 60, 230), C(255, 205, 60), PR, C(255, 205, 60), e = "diagonal" }, a = { "faixa" }, festa = "coracao" })
J("Secreto", "maradonut", "Dieguito Maradonut", "Meia", "10", "ARG", "Foi a mão... do cozinheiro!", { p = 3, c = "cachinhos", r = "grito", s = "grossa", u = U.ARG, a = { "capitao" }, t = 0.9, l = 1.1, festa = "deslize" })
J("Secreto", "mexe", "Lionel Messy", "Atacante", "10", "ARG", "Anda pra lá, bobão!", { p = 2, c = "franja", cc = "castanho", b = "cheia", bc = "claro", r = "leve", u = U.ARG, a = { "capitao", "tatuagem" }, t = 0.92, festa = "dedos_ceu" })
J("Secreto", "reinaldo", "Cristiano Superaldo", "Atacante", "7", "POR", "SIIIIIU... per!", { p = 3, c = "lado", r = "canto", s = "brava", u = U.POR, a = { "capitao" }, t = 1.04, festa = "salto" })

-- MITICO
J("Mitico", "embape", "Kylian Mbeepbeep", "Atacante", "10", "FRA", "Bip bip! Passei.", { p = 5, c = "maquina", r = "canto", u = U.FRA, festa = "bracos_cruzados" })
J("Mitico", "neymaravilha", "Neymarvelous Jr", "Atacante", "10", "BRA", "Ousadia, alegria e rolamento!", { p = 4, c = "moicano", cc = "loiro", b = "fino", bc = "preto", r = "feliz", u = U.BRA, a = { "tatuagens" }, l = 0.95, festa = "samba" })
J("Mitico", "baiucho", "Ronaldinho Grinho", "Meia", "10", "BRA", "Sorria, você foi driblado!", { p = 5, c = "dreadlongo", b = "queixo", r = "dentes", u = U.BRA, a = { "faixa" }, festa = "samba" })
J("Mitico", "fenomenaldo", "Phenomenaldo", "Atacante", "9", "BRA", "Corte de cabelo? Estratégia!", { p = 4, c = "fenomeno", r = "dentes", u = U.BRA, l = 1.08, festa = "aviao" })
J("Mitico", "zizouca", "Zizou Baldane", "Meia", "10", "FRA", "Calma... cabeça fria!", { p = 3, c = "coroinha", b = "rala", r = "serio", u = U.FRA, t = 1.03, festa = "bracos_cruzados" })
J("Mitico", "raaalando", "Erling Roarland", "Atacante", "9", "NOR", "Zen... e gol.", { p = 1, c = "samurai", cc = "loiro", r = "serio", u = U.NOR, t = 1.1, l = 1.05, festa = "meditar" })
J("Mitico", "cruyfao", "Johan Cruiser", "Atacante", "14", "HOL", "Simples é difícil. Giro!", { p = 2, c = "medio", cc = "castanho", r = "canto", u = U.HOL, l = 0.95, festa = "dedos_ceu" })
J("Mitico", "vinisapeca", "Vini Dance Jr", "Atacante", "7", "BRA", "Baila comigo!", { p = 6, c = "fade", r = "dentes", u = U.BRA, festa = "samba" })

-- LENDARIO
J("Lendario", "garrancha", "Mané Garunna", "Atacante", "7", "BRA", "Vou pra direita. De novo!", { p = 4, c = "liso", r = "sorriso", u = U.BRA, t = 0.95, festa = "samba" })
J("Lendario", "bequem", "David Bendham", "Meia", "7", "ING", "Curva até no cabelo.", { p = 2, c = "moicano", cc = "loiro", b = "rala", bc = "claro", r = "canto", u = U.ING, a = { "tatuagens" }, festa = "aviao" })
J("Lendario", "kakau", "Kacocoa", "Meia", "8", "BRA", "Obrigado, lá de cima!", { p = 2, c = "charme", cc = "castanho", r = "sorriso", u = U.BRA, t = 1.03, festa = "dedos_ceu" })
J("Lendario", "rivalto", "Rivaulto", "Meia", "11", "BRA", "Bicicleta sem rodinha!", { p = 4, c = "maquina", b = "fino", r = "serio", u = U.BRA, t = 1.03, l = 0.95, festa = "aviao" })
J("Lendario", "romarmota", "Romarmot", "Atacante", "11", "BRA", "Treinar? Eu já sou bom.", { p = 4, c = "maquina", r = "canto", s = "grossa", u = U.BRA, t = 0.88, festa = "bracos_cruzados" })
J("Lendario", "robertocarros", "Roberto Cars", "Lateral", "6", "BRA", "Vruuum! Fez curva.", { p = 5, c = "careca", r = "grito", s = "grossa", u = U.BRA, t = 0.9, l = 1.15, festa = "soco" })
J("Lendario", "cafune", "Cafuddle", "Lateral", "2", "BRA", "Sobe, desce e abraça!", { p = 5, c = "cachinhos", r = "feliz", u = U.BRA, a = { "capitao" }, festa = "coracao" })
J("Lendario", "taffarelo", "Taffarsave", "Goleiro", "1", "BRA", "Vai que é sua!", { p = 2, c = "comum", cc = "loiro", r = "grito", u = U.GOL, a = GL, festa = "soco" })
J("Lendario", "bufao", "Gigi Bufforever", "Goleiro", "1", "ITA", "Mais 20 aninhos e eu paro.", { p = 2, c = "charme", cc = "castanho", b = "rala", r = "grito", s = "grossa", u = U.GRO, a = GL, t = 1.05, festa = "soco" })
J("Lendario", "iniestante", "Andrés Iniestant", "Meia", "6", "ESP", "Num instante eu resolvo.", { p = 1, c = "coroinha", cc = "castanho", r = "leve", u = U.ESP, t = 0.92, l = 0.93, festa = "dedos_ceu" })
J("Lendario", "xavisa", "Passavi", "Meia", "8", "ESP", "Avisa que eu toquei.", { p = 2, c = "liso", r = "leve", u = U.ESP, t = 0.92, festa = "coracao" })
J("Lendario", "modritico", "Luka Modcritic", "Meia", "10", "CRO", "Estado crítico: golaço.", { p = 1, c = "medio", cc = "loiro", b = "rala", bc = "claro", r = "leve", u = U.CRO, a = { "faixa" }, t = 0.93, l = 0.92, festa = "coracao" })
J("Lendario", "mordidita", "Luis Chomparez", "Atacante", "9", "URU", "Nhac! Gol.", { p = 3, c = "comum", cc = "preto", b = "rala", r = "dentes", u = U.URU, festa = "coracao" })
J("Lendario", "levandobola", "Robert Levangoalski", "Atacante", "9", "POL", "Levei a bola e mais cinco.", { p = 2, c = "lado", cc = "castanho", r = "canto", u = U.POL, t = 1.03, festa = "bracos_cruzados" })
J("Lendario", "salao", "Mohamed Salon", "Atacante", "11", "EGI", "Cabelo e gol: com hora marcada.", { p = 4, c = "cachinhos", b = "cheia", r = "feliz", u = U.EGI, festa = "meditar" })
J("Lendario", "debrunch", "Kevin De Brunch", "Meia", "7", "BEL", "Sirvo passe com café.", { p = 1, c = "charme", cc = "ruivo", r = "serio", u = U.BEL, festa = "deslize" })

-- EPICO
J("Epico", "belingue", "Jude Bellinghey", "Meia", "10", "ING", "Ei, Jude... abre os braços!", { p = 5, c = "fade", b = "fino", r = "canto", u = U.ING, t = 1.03, festa = "aviao" })
J("Epico", "lamineanimal", "Lamine Animal", "Atacante", "19", "ESP", "Dever de casa: 3 gols.", { p = 4, c = "cachinhos", cc = "platinado", bc = "preto", r = "dentes", u = U.ESP, l = 0.92, festa = "bracos_cruzados" })
J("Epico", "rodriro", "Rodrihub", "Meia", "16", "ESP", "Tudo passa por mim.", { p = 2, c = "comum", cc = "castanho", b = "rala", r = "serio", u = U.ESP, t = 1.03, festa = "dedos_ceu" })
J("Epico", "harryquem", "Harry Who?", "Atacante", "9", "ING", "Quem? Eu! Gol!", { p = 1, c = "liso", cc = "claro", b = "rala", r = "sorriso", u = U.ING, t = 1.03, festa = "deslize" })
J("Epico", "naoer", "Manuel Noper", "Goleiro", "1", "ALE", "Entrou? Nãoer.", { p = 1, c = "comum", cc = "loiro", r = "canto", u = U.GAZ, a = GL, t = 1.06, festa = "soco" })
J("Epico", "alibloqueia", "Alisson Blocker", "Goleiro", "1", "BRA", "Bloqueado. Tente outro.", { p = 2, c = "charme", cc = "castanho", b = "longa", r = "leve", u = U.GAM, a = GL, t = 1.05, festa = "dedos_ceu" })
J("Epico", "curtoalto", "Thibaut Shorttois", "Goleiro", "1", "BEL", "Sou curto só no nome.", { p = 1, c = "liso", cc = "castanho", b = "rala", r = "serio", u = U.GRX, a = GL, t = 1.14, l = 0.95, festa = "bracos_cruzados" })
J("Epico", "casinhas", "Iker Cozyllas", "Goleiro", "1", "ESP", "Aqui é minha casinha.", { p = 2, c = "comum", cc = "preto", b = "rala", r = "sorriso", u = U.GAZ, a = { "luvas", "mangalonga", "capitao" }, festa = "coracao" })
J("Epico", "ramalho", "Sergio Ramclutch", "Zagueiro", "4", "ESP", "Aos 92 e 48 eu apareço!", { p = 3, c = "liso", cc = "castanho", b = "cheia", r = "bravo", u = U.ESP, a = { "tatuagens", "capitao" }, festa = "aviao" })
J("Epico", "pirulito", "Andrea Pirlolly", "Meia", "21", "ITA", "Toque doce, bem docinho.", { p = 2, c = "surfista", cc = "castanho", b = "cheia", r = "serio", u = U.ITA, festa = "bracos_cruzados" })
J("Epico", "enricado", "Thierry Henrich", "Atacante", "14", "FRA", "Na poste, com estilo.", { p = 5, c = "careca", b = "queixo", bc = "preto", r = "canto", u = U.FRA, t = 1.03, festa = "deslize" })
J("Epico", "dragao", "Didier Dragon", "Atacante", "11", "CMA", "Soltei fogo na final!", { p = 6, c = "dreadlongo", b = "queixo", r = "grito", u = U.CMA, t = 1.05, l = 1.08, festa = "deslize" })
J("Epico", "etooutro", "Samuel E-Two", "Atacante", "9", "CMF", "Fiz um. E outro. E outro!", { p = 6, c = "maquina", r = "dentes", u = U.CMF, festa = "soco" })
J("Epico", "ibraincrivel", "Zlatan Ibraincredible", "Atacante", "10", "SUE", "Eu não faço gol. Gol me faz.", { p = 3, c = "samurai", b = "cavanhaque", r = "canto", s = "brava", u = U.SUE, a = { "tatuagens" }, t = 1.1, l = 1.05, festa = "aviao" })
J("Epico", "vandique", "Virgil Van Dam", "Zagueiro", "4", "HOL", "Segurei a enchente.", { p = 4, c = "samurai", b = "cheia", r = "serio", u = U.HOL, a = { "capitao" }, t = 1.1, l = 1.08, festa = "bracos_cruzados" })
J("Epico", "moldurini", "Paolo Framedini", "Zagueiro", "3", "ITA", "Defesa de emoldurar.", { p = 2, c = "medio", cc = "castanho", r = "leve", u = U.ITA, a = { "capitao" }, festa = "dedos_ceu" })
J("Epico", "baile", "Gareth Ballroom", "Atacante", "11", "GAL", "Corre, toca o baile!", { p = 1, c = "samurai", cc = "castanho", r = "sorriso", u = U.GAL, festa = "coracao" })
J("Epico", "robem", "Arjen Robbin'", "Atacante", "10", "HOL", "Vou cortar pra esquerda. Juro.", { p = 1, c = "careca", r = "grito", sc = "claro", bc = "claro", u = U.HOL, festa = "deslize" })
J("Epico", "badjo", "Roberto Ponytaggio", "Atacante", "10", "ITA", "O rabinho dá sorte!", { p = 2, c = "rabinho", cc = "castanho", b = "queixo", r = "leve", u = U.ITA, festa = "meditar" })
J("Epico", "valderrajuba", "Carlos Valdermane", "Meia", "10", "COL", "Leão? Não, é cabelo mesmo.", { p = 4, c = "afrao", cc = "loiro", b = "bigode", bc = "castanho", r = "leve", u = U.COL, festa = "samba" })
J("Epico", "iguanita", "René Higuana", "Goleiro", "1", "COL", "Defendo de escorpião!", { p = 4, c = "cachinhos", b = "bigode", r = "dentes", u = U.IGU, a = GL, festa = "aviao" })
J("Epico", "gulitao", "Ruud Braidlit", "Meia", "10", "HOL", "Trança, bigode e gol.", { p = 5, c = "dreadlongo", b = "bigode", r = "sorriso", u = U.HOL, t = 1.06, festa = "soco" })
J("Epico", "davisao", "Edgar Da Vision", "Meia", "26", "HOL", "Vi tudo em laranja.", { p = 5, c = "dreadlongo", r = "canto", u = U.HOL, a = { "oculos" }, t = 0.94, festa = "robo" })
J("Epico", "martarela", "Marthammer", "Atacante", "10", "BRA", "Rainha com martelo no pé!", { p = 3, c = "rabo", cc = "castanho", r = "sorriso", s = "fina", u = U.BRA, a = { "capitao" }, t = 0.93, l = 0.92, festa = "coracao" })

-- RARO
J("Raro", "socratico", "Doctor Socratic", "Meia", "8", "BRA", "Penso, logo toco de calcanhar.", { p = 3, c = "cachos", cc = "castanho", b = "cheia", r = "serio", u = U.BRA, a = { "faixa" }, t = 1.08, l = 0.93, festa = "soco" })
J("Raro", "zicoria", "Zigoal", "Meia", "10", "BRA", "Falta? Já é gol.", { p = 2, c = "medio", cc = "claro", r = "sorriso", u = U.RUB, festa = "soco" })
J("Raro", "gaviaoreal", "Royal Falcon", "Meia", "5", "BRA", "Vi do alto e chutei!", { p = 2, c = "cachinhos", cc = "loiro", r = "grito", u = U.BRA, festa = "aviao" })
J("Raro", "seniorceni", "Rogério Senior", "Goleiro", "01", "BRA", "Defendo e bato a falta.", { p = 2, c = "careca", r = "canto", sc = "castanho", bc = "castanho", u = U.GAM, a = { "luvas", "mangalonga", "capitao" }, festa = "soco" })
J("Raro", "selva", "Thiago Jungle", "Zagueiro", "3", "BRA", "A selva é minha.", { p = 4, c = "fade", r = "serio", u = U.BRA, a = { "capitao" }, festa = "dedos_ceu" })
J("Raro", "marcelocura", "Marcelocks", "Lateral", "12", "BRA", "Dominei com o cabelo.", { p = 4, c = "afrao", r = "dentes", u = U.BRA, a = { "tatuagens" }, t = 0.95, festa = "samba" })
J("Raro", "davicachos", "David Curls", "Zagueiro", "4", "BRA", "Geeezer! Molas no cabelo.", { p = 2, c = "afrao", cc = "castanho", r = "feliz", u = U.BRA, t = 1.05, festa = "deslize" })
J("Raro", "casemuro", "Casewall", "Meia", "5", "BRA", "Bateu, voltou.", { p = 4, c = "comum", cc = "preto", b = "cheia", r = "bravo", u = U.BRA, l = 1.06, festa = "bracos_cruzados" })
J("Raro", "raphiraio", "Raphibolt", "Atacante", "11", "BRA", "Raio cai duas vezes, sim.", { p = 3, c = "charme", cc = "castanho", b = "rala", r = "grito", u = U.BRA, l = 0.95, festa = "coracao" })
J("Raro", "rodraio", "Rodryflash", "Atacante", "10", "BRA", "Entro aos 90, resolvo aos 91.", { p = 5, c = "fade", r = "sorriso", u = U.BRA, l = 0.93, festa = "dedos_ceu" })
J("Raro", "endricaco", "Endkick", "Atacante", "9", "BRA", "Pequeno só no RG.", { p = 5, c = "cachos", r = "canto", s = "grossa", u = U.BRA, t = 0.93, l = 1.12, festa = "robo" })
J("Raro", "gabigolaco", "Gabigoalazo", "Atacante", "99", "BRA", "Hoje tem, sim!", { p = 3, c = "moicano", cc = "platinado", b = "cheia", bc = "preto", r = "bravo", u = U.RUB, a = { "tatuagens" }, festa = "soco" })
J("Raro", "rulqui", "Mister Smash", "Atacante", "7", "BRA", "ESMAGA... a bola!", { p = 3, c = "comum", cc = "preto", b = "cheia", r = "bravo", u = { C(90, 200, 90), C(110, 60, 170), C(110, 60, 170), C(90, 200, 90) }, l = 1.25, festa = "soco" })
J("Raro", "firmao", "Bobby Smilino", "Atacante", "20", "BRA", "Sorriso de comercial.", { p = 4, c = "rabinho", b = "cavanhaque", r = "dentes", u = U.BRA, a = { "tatuagens" }, festa = "robo" })
J("Raro", "grizemao", "Antoine Gamezmann", "Atacante", "7", "FRA", "Dancinha do controle!", { p = 1, c = "medio", cc = "loiro", b = "rala", bc = "claro", r = "sorriso", u = U.FRA, festa = "samba" })
J("Raro", "pogbacana", "Paul Dabba", "Meia", "6", "FRA", "Dab... e assistência.", { p = 6, c = "maquina", cc = "platinado", b = "cavanhaque", bc = "preto", r = "sorriso", u = U.FRA, t = 1.06, festa = "aviao" })
J("Raro", "kantodo", "N'Golo Everywhere", "Meia", "13", "FRA", "Oi! Tchau! Oi de novo!", { p = 6, c = "careca", r = "feliz", bc = "preto", sc = "preto", u = U.FRA, t = 0.87, festa = "coracao" })
J("Raro", "giru", "Olivier Beardoud", "Atacante", "9", "FRA", "Barba feita, gol feito.", { p = 1, c = "charme", cc = "castanho", b = "cheia", r = "canto", u = U.FRA, t = 1.06, festa = "dedos_ceu" })
J("Raro", "estrelim", "Raheem Starlight", "Atacante", "7", "ING", "Brilhei correndo assim.", { p = 5, c = "trancinhas", b = "fino", r = "sorriso", u = U.ING, t = 0.92, festa = "robo" })
J("Raro", "rachaforte", "Marcus Smashford", "Atacante", "10", "ING", "Racha e sai pro abraço.", { p = 5, c = "cachos", r = "serio", u = U.ING, t = 1.03, festa = "dedos_ceu" })
J("Raro", "sacarrolha", "Bukayo Popsaka", "Atacante", "7", "ING", "Estourei a defesa!", { p = 6, c = "fade", r = "feliz", u = U.ING, festa = "deslize" })
J("Raro", "folego", "Phil Stamina", "Meia", "47", "ING", "Não canso, só gol.", { p = 1, c = "maquina", cc = "platinado", bc = "claro", r = "sorriso", u = U.ING, t = 0.93, festa = "bracos_cruzados" })
J("Raro", "ronca", "Wayne Snorey", "Atacante", "10", "ING", "Zzz... BICICLETA!", { p = 1, c = "coroinha", cc = "claro", b = "rala", r = "grito", u = U.ING, l = 1.12, festa = "aviao" })
J("Raro", "gerador", "Steven Gerrawatt", "Meia", "8", "ING", "Chute de 220 volts!", { p = 1, c = "liso", cc = "claro", r = "bravo", u = U.ING, a = { "capitao" }, festa = "deslize" })
J("Raro", "lampada", "Frank Lightbulb", "Meia", "8", "ING", "Tive uma ideia: gol.", { p = 2, c = "comum", cc = "castanho", r = "canto", u = U.ING, festa = "dedos_ceu" })
J("Raro", "molar", "Thomas Molar", "Atacante", "13", "ALE", "Ninguém me acha na área.", { p = 1, c = "comum", cc = "castanho", r = "dentes", u = U.ALE, t = 1.03, l = 0.9, festa = "robo" })
J("Raro", "croassante", "Toni Croissant", "Meia", "8", "ALE", "Passe crocante, 99% de acerto.", { p = 1, c = "liso", cc = "loiro", r = "leve", u = U.ALE, festa = "coracao" })
J("Raro", "musical", "Jamal Musical", "Meia", "42", "ALE", "Driblei no ritmo.", { p = 4, c = "cachinhos", r = "sorriso", u = U.ALE, l = 0.9, festa = "samba" })
J("Raro", "virtuoso", "Florian Virtuoso", "Meia", "17", "ALE", "Toco e a torcida canta.", { p = 1, c = "franja", cc = "claro", r = "leve", u = U.ALE, l = 0.92, festa = "deslize" })
J("Raro", "dibala", "Paulo Di Candy", "Atacante", "21", "ARG", "Máscara de gladiador doce.", { p = 2, c = "lado", cc = "castanho", b = "rala", r = "canto", u = U.ARG, t = 0.95, festa = "bracos_cruzados" })
J("Raro", "martelotaro", "Lautaro Hammer", "Atacante", "22", "ARG", "Toc, toc. É gol!", { p = 2, c = "liso", b = "cheia", r = "bravo", s = "grossa", u = U.ARG, a = { "tatuagens" }, l = 1.05, festa = "soco" })
J("Raro", "sonhoheung", "Sonny Dream", "Atacante", "7", "COR", "Tirei foto do gol!", { p = 2, c = "charme", cc = "preto", r = "feliz", u = U.COR, festa = "coracao" })

-- COMUM
J("Comum", "arrascaeita", "Arrasca-Whoa", "Meia", "14", "URU", "Eita! Que passe!", { p = 3, c = "samurai", b = "cheia", r = "leve", u = U.RUB, festa = "coracao" })
J("Comum", "pedrocas", "Pedrock", "Atacante", "9", "BRA", "Pisei na área, pedrada.", { p = 2, c = "liso", cc = "castanho", b = "cheia", r = "canto", u = U.RUB, t = 1.04, festa = "dedos_ceu" })
J("Comum", "cassiao", "Cassiglove", "Goleiro", "12", "BRA", "Defendi com a ponta do dedo.", { p = 2, c = "surfista", cc = "castanho", b = "longa", r = "bravo", u = U.GCI, a = GL, t = 1.12, festa = "soco" })
J("Comum", "ueverton", "Huhverton", "Goleiro", "21", "BRA", "Ué, cadê o gol?", { p = 3, c = "maquina", b = "rala", r = "serio", u = U.GAZ, a = GL, t = 1.04, festa = "dedos_ceu" })
J("Comum", "paquetaco", "Paquedance", "Meia", "8", "BRA", "Gol com passinho.", { p = 3, c = "cachos", cc = "loiro", b = "rala", bc = "castanho", r = "feliz", u = U.BRA, a = { "tatuagens" }, festa = "samba" })
J("Comum", "guimarra", "Bruno Guard", "Meia", "39", "BRA", "Ninguém passa sem crachá.", { p = 3, c = "fade", cc = "castanho", b = "rala", r = "canto", u = U.ALV, festa = "soco" })
J("Comum", "marquinhas", "Markinhos", "Zagueiro", "5", "BRA", "Risquei o atacante.", { p = 3, c = "charme", cc = "preto", r = "serio", u = U.BRA, festa = "dedos_ceu" })
J("Comum", "militudo", "Éder Militank", "Zagueiro", "3", "BRA", "Tiro tudo daqui!", { p = 5, c = "trancinhas", r = "bravo", u = U.BRA, festa = "bracos_cruzados" })
J("Comum", "pombarlison", "Pigeonlison", "Atacante", "9", "BRA", "Pru! Pru! Gol!", { p = 4, c = "maquina", cc = "platinado", bc = "preto", r = "feliz", u = U.BRA, a = { "tatuagens" }, festa = "aviao" })
J("Comum", "genius", "Gabriel Genius", "Atacante", "9", "BRA", "Alô, mãe? Fiz gol!", { p = 5, c = "fade", r = "sorriso", u = U.BRA, a = { "tatuagem" }, t = 0.96, festa = "dedos_ceu" })
J("Comum", "martinelio", "Martinfast", "Atacante", "11", "BRA", "Corri tanto que cheguei ontem.", { p = 3, c = "coque", r = "grito", u = U.BRA, l = 0.93, festa = "deslize" })
J("Comum", "fernandao", "Bruno Hopnandes", "Meia", "8", "POR", "Pulinho e pênalti.", { p = 2, c = "liso", b = "rala", r = "grito", u = U.POR, festa = "salto" })
J("Comum", "selfie", "Bernardo Selfie", "Meia", "10", "POR", "Driblou? Foto!", { p = 2, c = "charme", cc = "castanho", b = "cheia", r = "sorriso", u = U.POR, t = 0.9, l = 0.9, festa = "coracao" })
J("Comum", "leopardo", "Rafael Leopard", "Atacante", "17", "POR", "Passei surfando.", { p = 6, c = "trancinhas", cc = "platinado", b = "queixo", bc = "preto", r = "dentes", u = U.POR, t = 1.06, festa = "aviao" })
J("Comum", "joaofeliz", "João Happy", "Atacante", "11", "POR", "Tô feliz, tô leve!", { p = 1, c = "medio", cc = "castanho", r = "feliz", u = U.POR, l = 0.92, festa = "coracao" })
J("Comum", "pepeleza", "Pepegrump", "Zagueiro", "3", "POR", "Cara feia é defesa.", { p = 4, c = "careca", r = "bravo", b = "rala", bc = "preto", s = "brava", u = U.POR, a = { "tatuagem" }, t = 1.04, festa = "soco" })
J("Comum", "rubennoites", "Rúben Nights", "Zagueiro", "4", "POR", "Dia e noite na área.", { p = 2, c = "lado", cc = "castanho", b = "rala", r = "bravo", u = U.POR, t = 1.04, festa = "bracos_cruzados" })
J("Comum", "pedrinha", "Pebblito", "Meia", "8", "ESP", "Pequena, mas incomoda.", { p = 2, c = "franja", cc = "preto", r = "leve", u = U.ESP, l = 0.92, festa = "bracos_cruzados" })
J("Comum", "gaveta", "Pablo Topcorner", "Meia", "6", "ESP", "Só chuto na gaveta.", { p = 2, c = "dread", cc = "castanho", r = "bravo", u = U.ESP, t = 0.9, festa = "soco" })
J("Comum", "nicouilhas", "Nico Wheeeliams", "Atacante", "17", "ESP", "Fuiiii pela ponta!", { p = 6, c = "trancinhas", cc = "platinado", bc = "preto", r = "sorriso", u = U.ESP, festa = "samba" })
J("Comum", "morada", "Álvaro Offsida", "Atacante", "7", "ESP", "Impedido? Moro ali.", { p = 2, c = "charme", cc = "castanho", b = "rala", r = "leve", u = U.ESP, t = 1.05, festa = "coracao" })
J("Comum", "dimbale", "Ousmane Dembothé", "Atacante", "11", "FRA", "Perna boa? As duas.", { p = 6, c = "fade", r = "canto", u = U.FRA, l = 0.92, festa = "robo" })
J("Comum", "raquimi", "Achraf Nitrokimi", "Lateral", "2", "MAR", "Lateral com nitro.", { p = 4, c = "cachinhos", b = "rala", r = "sorriso", u = U.MAR, festa = "robo" })
J("Comum", "manezao", "Sadio Manezoom", "Atacante", "10", "SEN", "Saúde e velocidade!", { p = 7, c = "moicano", r = "feliz", u = U.SEN, festa = "aviao" })
J("Comum", "osimascara", "Victor Osimask", "Atacante", "9", "NIG", "Quem é? Não conto.", { p = 7, c = "cachinhos", cc = "platinado", bc = "preto", r = "grito", u = U.NIG, a = { "mascara" }, t = 1.05, l = 0.95, festa = "salto" })
J("Comum", "mahreis", "Riyad Mahvelvet", "Atacante", "7", "AGL", "Domínio de veludo.", { p = 4, c = "liso", b = "cheia", r = "leve", u = U.AGL, l = 0.9, festa = "dedos_ceu" })
J("Comum", "kvaraque", "Kvara-What?", "Atacante", "7", "GEO", "Soletra o drible aí.", { p = 2, c = "surfista", cc = "castanho", b = "cheia", r = "canto", u = U.GEO, a = { "faixa" }, festa = "samba" })
J("Comum", "guioqueres", "Viktor Gyoscares", "Atacante", "9", "SUE", "Mãos no rosto: bu!", { p = 1, c = "liso", cc = "loiro", b = "cheia", bc = "claro", r = "bravo", u = U.SUE, t = 1.05, l = 1.08, festa = "bracos_cruzados" })
J("Comum", "odegarden", "Martin Odegarden", "Meia", "8", "NOR", "Plantei e colhi o passe.", { p = 1, c = "lado", cc = "loiro", r = "sorriso", u = U.NOR, a = { "capitao" }, l = 0.93, festa = "dedos_ceu" })
J("Comum", "isaqueca", "Isakache", "Atacante", "14", "SUE", "Dor de cabeça pro zagueiro.", { p = 6, c = "cachos", r = "serio", u = U.SUE, t = 1.07, l = 0.9, festa = "bracos_cruzados" })
J("Comum", "dejogo", "Frenkie De Game", "Meia", "21", "HOL", "Já tô em modo jogo.", { p = 1, c = "charme", cc = "loiro", r = "leve", u = U.HOL, l = 0.95, festa = "robo" })
J("Comum", "gakpoco", "Cody Gakwell", "Atacante", "11", "HOL", "Fundo do poço? Só da rede.", { p = 5, c = "cachos", b = "fino", r = "canto", u = U.HOL, t = 1.05, festa = "meditar" })
J("Comum", "teioso", "Julián Webvarez", "Atacante", "9", "ARG", "Peguei a bola na teia.", { p = 2, c = "charme", cc = "castanho", r = "sorriso", u = U.ARG, t = 0.93, festa = "robo" })
J("Comum", "dimariola", "Di Finalia", "Atacante", "11", "ARG", "Final? Deixa comigo.", { p = 2, c = "raspado", cc = "preto", r = "feliz", u = U.ARG, a = { "tatuagens" }, l = 0.88, festa = "coracao" })
J("Comum", "dibrou", "Dibounce Martínez", "Goleiro", "23", "ARG", "Dancei e você errou.", { p = 2, c = "liso", b = "cheia", r = "dentes", u = U.GOL, a = { "luvas", "mangalonga", "tatuagem" }, t = 1.07, festa = "samba" })
J("Comum", "checado", "Petr Checkmate", "Goleiro", "1", "TCH", "Cabeça protegida, gol também.", { p = 1, c = "careca", bc = "claro", sc = "claro", r = "serio", u = U.GAZ, a = { "luvas", "mangalonga", "capacete" }, t = 1.08, festa = "soco" })

return lista
