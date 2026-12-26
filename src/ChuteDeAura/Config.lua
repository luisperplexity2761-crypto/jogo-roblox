--!strict
-- Chute de Aura: todos os numeros do jogo ficam aqui.
local Config = {}

Config.LocalChute = Vector3.new(400, 0.5, -60) -- mude junto com a pasta ChuteDeAura do mapa
Config.DistanciaMaxima = 12 -- ate onde o jogador pode estar do circulo
Config.Comprimento = 160 -- do circulo ate o gol
Config.MeiaLarguraGol = 17.5
Config.LimiteLateral = 27
Config.VelocidadeLateral = 26
Config.LarguraGoleiro = 4.2
Config.RaioAnel = 5
Config.PosicaoAneis = { 0.3, 0.55, 0.78 }
Config.Preparo = 0.6 -- corrida e perna armada antes da bola sair

Config.SubidaBarra = 1.1 -- segundos para a barra encher
Config.PerfeitoMin = 0.8
Config.PerfeitoMax = 0.95
Config.ForcaMinima = 0.35 -- abaixo disso a bola nao chega

Config.ChanceDourada = 0.1
Config.GarantiaEpico = 20 -- gols seguidos sem Epico ou melhor
Config.SorteMaxima = 20
Config.TempoRevelacao = 4.2

Config.GiganteLocal = Vector3.new(472, 9.5, 0)
Config.GigantePrimeira = 60
Config.GiganteIntervalo = 240
Config.GiganteDuracao = 45

export type Raridade = { nome: string, peso: number, cor: Color3, bonus: number, ordem: number }
Config.Raridades = {
	Comum = { nome = "COMUM", peso = 60, cor = Color3.fromRGB(205, 215, 230), bonus = 0.05, ordem = 1 },
	Raro = { nome = "RARO", peso = 25, cor = Color3.fromRGB(70, 165, 255), bonus = 0.15, ordem = 2 },
	Epico = { nome = "ÉPICO", peso = 10, cor = Color3.fromRGB(185, 85, 255), bonus = 0.3, ordem = 3 },
	Lendario = { nome = "LENDÁRIO", peso = 4, cor = Color3.fromRGB(255, 190, 40), bonus = 0.6, ordem = 4 },
	Mitico = { nome = "MÍTICO", peso = 0.9, cor = Color3.fromRGB(255, 65, 95), bonus = 1.2, ordem = 5 },
	Secreto = { nome = "SECRETO", peso = 0.1, cor = Color3.fromRGB(60, 255, 200), bonus = 3, ordem = 6 },
} :: { [string]: Raridade }
Config.OrdemRaridades = { "Comum", "Raro", "Epico", "Lendario", "Mitico", "Secreto" }

-- Parodias: apelidos e bichos inventados. Nao use nome real, escudo ou foto de jogador.
export type Craque = { id: string, nome: string, raridade: string, camisa: Color3, detalhe: Color3, numero: string, bordao: string, posicao: string?, selo: string?, festa: string?, visual: any?, campo: number, umEm: number }
Config.Craques = require(script.Parent.Elenco) :: { Craque } -- os 120 craques ficam no Elenco

-- Cada area tem 20 craques, do mais facil ao mais raro, e cada area pega craques melhores que a anterior.
-- O lugar na lista decide a chance (Escada) e a raridade (Faixas). A raridade do Elenco nao vale mais.
Config.Campos = {
	{ "militudo", "martinelio", "guimarra", "ueverton", "pedrocas", "genius", "marquinhas", "paquetaco", "arrascaeita", "cassiao", "pombarlison", "joaofeliz", "gaveta", "morada", "dejogo", "gakpoco", "nicouilhas", "isaqueca", "guioqueres", "teioso" },
	{ "firmao", "selva", "odegarden", "rubennoites", "pepeleza", "selfie", "rodraio", "fernandao", "mahreis", "kvaraque", "checado", "raphiraio", "pedrinha", "leopardo", "osimascara", "dibrou", "raquimi", "dimariola", "manezao", "dimbale" },
	{ "rachaforte", "davicachos", "estrelim", "giru", "musical", "dibala", "virtuoso", "folego", "gabigolaco", "rulqui", "casemuro", "sacarrolha", "martelotaro", "molar", "pogbacana", "sonhoheung", "kantodo", "grizemao", "marcelocura", "endricaco" },
	{ "lampada", "gerador", "seniorceni", "croassante", "gaviaoreal", "ronca", "davisao", "iguanita", "valderrajuba", "alibloqueia", "curtoalto", "rodriro", "harryquem", "vandique", "casinhas", "socratico", "baile", "dragao", "etooutro", "zicoria" },
	{ "pirulito", "badjo", "gulitao", "robem", "moldurini", "enricado", "taffarelo", "naoer", "ramalho", "belingue", "debrunch", "mordidita", "levandobola", "bufao", "salao", "cafune", "bequem", "ibraincrivel", "martarela", "lamineanimal" },
	{ "xavisa", "modritico", "iniestante", "robertocarros", "rivalto", "kakau", "romarmota", "garrancha", "vinisapeca", "raaalando", "embape", "neymaravilha", "cruyfao", "zizouca", "baiucho", "fenomenaldo", "maradonut", "mexe", "reinaldo", "peleco" },
}
-- "1 em N" com sorte 1x. A soma da 100%, entao o numero que aparece na tela e a chance de verdade.
Config.Escada = { 4, 5, 6, 8, 12, 15, 30, 40, 50, 75, 100, 250, 500, 1000, 2000, 5000, 10000, 25000, 50000, 100000 }
Config.Faixas = { { ate = 6, raridade = "Comum" }, { ate = 11, raridade = "Raro" }, { ate = 15, raridade = "Epico" }, { ate = 17, raridade = "Lendario" }, { ate = 19, raridade = "Mitico" }, { ate = 20, raridade = "Secreto" } }
local porId: { [string]: Craque } = {}
for _, c in Config.Craques do
	porId[c.id] = c
end
for campo, ids in Config.Campos do
	for i, id in ids do
		local c = porId[id]
		c.campo, c.umEm = campo, Config.Escada[i]
		for _, f in Config.Faixas do
			if i <= f.ate then
				c.raridade = f.raridade
				break
			end
		end
	end
end

-- Quanto o craque em campo aumenta as moedas: 1 = +100%. Craques das areas de cima valem mais.
function Config.bonusCraque(c: Craque): number
	return Config.Raridades[c.raridade].bonus * 1.6 ^ (c.campo - 1)
end

-- CHUTE AO ESPACO ----------------------------------------------------
-- FORCA x REDE -------------------------------------------------------
-- A rede so fura quando a FORCA EFETIVA do chute alcanca a RESISTENCIA da rede.
--   forca efetiva = forca do jogador (atributo Poder, treinada na cadeira extensora) x barra de chute x bonus de sorte
-- >>> AJUSTE AQUI O BALANCEAMENTO <<<
Config.ForcaInicial = 10 -- forca de quem acabou de entrar no jogo
-- resistencia da rede de cada area (1 a 6). Maior = precisa treinar mais para furar.
Config.ResistenciaRede = { 500, 2500, 12000, 60000, 300000, 1500000 }
-- o GANHO POR REPETICAO na cadeira extensora fica em ChuteDeAuraAreas.ConfigCadeiras, na tabela PESOS (campo "vezes")

-- quanto da resistencia o chute precisa alcancar (1 = 100%)
Config.LimiteTensao = 0.6 -- abaixo disto: a rede so estica um pouco. Daqui ate 100%: tensao maxima, quase fura
Config.LimiteRuptura = 1 -- a rede rasga
Config.LimiteEspaco = 1.25 -- arrebenta de vez: cena completa do espaco

-- barra de chute: multiplica a forca do jogador
Config.BarraMinima = 0.5 -- barra vazia
Config.BarraCheia = 1 -- barra cheia, fora do verde
Config.BarraPerfeita = 1.25 -- soltou no verde

-- a sorte so da uma maozinha para quem ja esta muito perto de furar
Config.SorteRedeDe = 0.85 -- a partir de quantos % da rede ela pode ajudar
Config.SorteRedeBonus = 0.10 -- bonus maximo com sorte 1.0
Config.SorteRedeTeto = 0.25 -- bonus maximo de quem tem muita sorte

Config.ResetRede = 5 -- segundos para a rede furada se consertar sozinha

-- Sorte do jogador (atributo MultSorte): comeca em 1.0 e sobe com o upgrade, a aura e o craque em campo.
function Config.multSorte(nivelSorte: number, nivelAura: number, craque: Craque?): number
	local pet = if craque then 0.04 * Config.Raridades[craque.raridade].ordem + 0.08 * (craque.campo - 1) else 0
	return math.floor((1 + nivelSorte * 0.1 + (nivelAura - 1) * 0.1 + pet) * 100 + 0.5) / 100
end

function Config.resistencia(area: number): number
	return Config.ResistenciaRede[area] or Config.ResistenciaRede[#Config.ResistenciaRede]
end

function Config.barraChute(barra: number, perfeito: boolean): number
	return if perfeito then Config.BarraPerfeita else Config.BarraMinima + (Config.BarraCheia - Config.BarraMinima) * math.clamp(barra, 0, 1)
end

-- Conta da forca efetiva. poder = forca do jogador; dado = 0 a 1, jogado so no servidor.
-- Quem esta longe do limite nunca recebe o bonus: um iniciante nao fura a rede por sorte.
function Config.forcaEfetiva(poder: number, barra: number, perfeito: boolean, area: number, multSorte: number, dado: number): number
	local forca = poder * Config.barraChute(barra, perfeito)
	local parte = forca / Config.resistencia(area)
	if parte >= Config.SorteRedeDe and parte < Config.LimiteRuptura then
		local maximo = math.clamp(Config.SorteRedeBonus + 0.05 * (multSorte - 1), 0, Config.SorteRedeTeto)
		forca *= 1 + maximo * math.clamp(dado, 0, 1)
	end
	return forca
end

-- O que a rede faz com esse chute: furo (0 segura, 1 rasga, 2 arrebenta) e se foi por pouco.
function Config.resultadoRede(forcaEfetiva: number, area: number): (number, boolean)
	local parte = forcaEfetiva / Config.resistencia(area)
	if parte >= Config.LimiteEspaco then
		return 2, false
	elseif parte >= Config.LimiteRuptura then
		return 1, false
	end
	return 0, parte >= Config.LimiteTensao
end

-- 0 = a rede segura; 1 = a rede rasga e a bola sobe pelo ceu; 2 = chute perfeito: fura e vai ao espaco

-- lugares por onde a bola passa; quanto mais longe, maior a sorte
export type Zona = { nome: string, metros: number, sorte: number, cor: Color3 }
Config.Zonas = {
	{ nome = "CÉU DO ESTÁDIO", metros = 0, sorte = 1, cor = Color3.fromRGB(110, 200, 255) },
	{ nome = "NUVENS", metros = 500, sorte = 1.2, cor = Color3.fromRGB(60, 150, 255) },
	{ nome = "ESTRATOSFERA", metros = 8e3, sorte = 1.5, cor = Color3.fromRGB(45, 60, 190) },
	{ nome = "ESPAÇO", metros = 3e4, sorte = 2, cor = Color3.fromRGB(18, 16, 60) },
	{ nome = "LUA", metros = 1e6, sorte = 3, cor = Color3.fromRGB(14, 14, 24) },
	{ nome = "MARTE", metros = 2.5e7, sorte = 4, cor = Color3.fromRGB(90, 30, 18) },
	{ nome = "SATURNO", metros = 5e8, sorte = 6, cor = Color3.fromRGB(85, 60, 25) },
	{ nome = "GALÁXIA", metros = 3e9, sorte = 9, cor = Color3.fromRGB(60, 15, 110) },
	{ nome = "BURACO NEGRO", metros = 5e10, sorte = 14, cor = Color3.fromRGB(35, 0, 40) },
	{ nome = "REINO DA AURA", metros = 1e12, sorte = 25, cor = Color3.fromRGB(150, 100, 15) },
} :: { Zona }
function Config.zonaEm(metros: number): number
	local z = 1
	for i, q in Config.Zonas do
		if metros >= q.metros then
			z = i
		end
	end
	return z
end

-- Distancia depois de furar: cada pouco de forca acima da rede leva MUITO mais longe, entao treinar sempre compensa.
-- >>> AJUSTE AQUI a viagem <<<
Config.MetrosNaRuptura = 10000 -- com 100% da rede: chega na estratosfera
Config.CurvaDistancia = 5 -- 2x a rede = 2^5 = 32 vezes mais longe
Config.DistanciaArea = 3 -- cada area seguinte vai 3x mais longe com a mesma sobra
-- acaso: 0.9 a 1.1, sorteado no servidor
function Config.metros(forcaEfetiva: number, area: number, aneis: number, acaso: number): number
	local parte = forcaEfetiva / Config.resistencia(area)
	if parte < Config.LimiteRuptura then
		return 0
	end
	return math.min(Config.MetrosNaRuptura * parte ^ Config.CurvaDistancia * Config.DistanciaArea ^ (area - 1) * (1 + aneis * 0.25) * acaso, 1e15)
end

-- sorte da bola: a zona da o piso e o dado (0 a 1) pode multiplicar muito. So o servidor joga o dado.
Config.SorteBolaMaxima = 10000
function Config.sorteBola(furo: number, metros: number, dado: number): number
	if furo == 0 then
		return 1
	end
	local s = math.min(Config.Zonas[Config.zonaEm(metros)].sorte * math.max(dado, 1e-6) ^ -0.6, Config.SorteBolaMaxima)
	local casas = if s < 10 then 100 elseif s < 100 then 10 else 1
	return math.floor(s * casas + 0.5) / casas
end
function Config.corSorte(s: number): Color3
	return if s >= 1000 then Color3.fromRGB(255, 65, 85) elseif s >= 200 then Color3.fromRGB(255, 195, 45) elseif s >= 30 then Color3.fromRGB(185, 95, 255) elseif s >= 8 then Color3.fromRGB(80, 170, 255) elseif s >= 2 then Color3.fromRGB(95, 230, 110) else Color3.new(1, 1, 1)
end

-- "1 em 100.000"
function Config.textoUmEm(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local r = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return "1 em " .. (r:gsub("^%.", ""))
end

-- Chance final (0 a 1) de cada craque da area. Do mais raro ao mais facil, cada um leva sorte/N
-- e os faceis dividem o que sobrar: com 10x de sorte, "1 em 100.000" vira 1 em 10.000.
function Config.chancesCampo(campo: number, sorte: number, soEpico: boolean?): { [string]: number }
	local r, sobra, total = {}, 1, 0
	for i = #Config.Escada, 1, -1 do
		local c = porId[Config.Campos[campo][i]]
		local p = if i == 1 then sobra else math.min(sorte / Config.Escada[i], sobra)
		sobra -= p
		if soEpico and Config.Raridades[c.raridade].ordem < 3 then
			p = 0
		end
		r[c.id] = p
		total += p
	end
	for id, p in r do
		r[id] = p / total
	end
	return r
end

Config.Auras = {
	{ nome = "Sem aura", minimo = 0, cor = Color3.fromRGB(200, 205, 220) },
	{ nome = "Faísca", minimo = 30, cor = Color3.fromRGB(255, 205, 70) },
	{ nome = "Chama Azul", minimo = 150, cor = Color3.fromRGB(60, 150, 255) },
	{ nome = "Aura Suprema", minimo = 500, cor = Color3.fromRGB(200, 80, 255) },
	{ nome = "Aura Cósmica", minimo = 1500, cor = Color3.fromRGB(255, 70, 150) },
	{ nome = "Aura Divina", minimo = 5000, cor = Color3.fromRGB(255, 225, 120), arco = true },
} :: { { nome: string, minimo: number, cor: Color3, arco: boolean? } }

-- Quanto tempo o ovo treme antes de abrir. Cliente e servidor usam o mesmo numero.
function Config.tempoOvo(ordem: number): number
	return ({ 1.6, 1.7, 2.2, 2.7, 3.2, 3.8 })[ordem] or 1.7
end

Config.FestaGol = 2.6 -- segundos da cena do gol quando a rede segura
-- do gol ate a bola-ovo parar na frente da camera para rachar
function Config.tempoGol(furo: number): number
	return if furo == 2 then 7.6 elseif furo == 1 then 5.2 else Config.FestaGol
end
-- depois que o ovo abre: silhueta preta com o "1 em X" subindo, antes de mostrar o craque
function Config.tempoSilhueta(ordem: number): number
	return 0.8 + 0.28 * ordem
end

function Config.craque(id: string): Craque?
	return porId[id]
end

function Config.nivelAura(aura: number): number
	local nivel = 1
	for i, a in Config.Auras do
		if aura >= a.minimo then
			nivel = i
		end
	end
	return nivel
end

function Config.custoSorte(nivel: number): number
	return math.floor(50 * 1.6 ^ nivel)
end

-- A barra sobe e desce enquanto o jogador segura.
function Config.forca(segurou: number): number
	local fase = (segurou / Config.SubidaBarra) % 2
	return if fase <= 1 then fase else 2 - fase
end

function Config.duracaoVoo(forca: number): number
	return 3.3 - 0.8 * forca
end

function Config.fimVoo(forca: number): number
	return if forca < Config.ForcaMinima then 0.3 + 0.5 * forca / Config.ForcaMinima else 1
end

function Config.posicaoBola(p: number, x: number, forca: number): Vector3
	local fim = Config.fimVoo(forca)
	local altura = 7 + 10 * forca
	local q = math.clamp(p / fim, 0, 1)
	local y = 2 + 4 * altura * q * (1 - q) + (if fim == 1 then 4 * q else 0)
	return Vector3.new(Config.LocalChute.X + x, y, Config.LocalChute.Z - Config.Comprimento * p)
end

function Config.goleiroX(tempo: number): number
	return 11.5 * math.sin(tempo * 1.3)
end

-- Posicao lateral da bola no instante t do voo, a partir das mudancas de direcao.
-- Cliente e servidor usam esta mesma conta, por isso sempre concordam.
export type Mudanca = { t: number, direcao: number }
function Config.simularX(mudancas: { Mudanca }, t: number): number
	local x = 0
	for i, m in mudancas do
		if m.t >= t then
			break
		end
		local prox = mudancas[i + 1]
		local ate = if prox then math.min(prox.t, t) else t
		x = math.clamp(x + m.direcao * Config.VelocidadeLateral * (ate - m.t), -Config.LimiteLateral, Config.LimiteLateral)
	end
	return x
end

-- "GOL", "FRACO", "FORA" ou "DEFENDEU". chegada = hora do servidor em que a bola chega.
function Config.julgar(forca: number, x: number, chegada: number): string
	if forca < Config.ForcaMinima then
		return "FRACO"
	elseif math.abs(x) > Config.MeiaLarguraGol then
		return "FORA"
	elseif math.abs(x - Config.goleiroX(chegada)) < Config.LarguraGoleiro then
		return "DEFENDEU"
	end
	return "GOL"
end

return Config
