--!strict
-- Chute de Aura: todos os numeros do jogo ficam aqui.
local Config = {}

Config.LocalChute = Vector3.new(400, 0.5, -60) -- mude junto com a pasta ChuteDeAura do mapa
Config.DistanciaMaxima = 12 -- ate onde o jogador pode estar do circulo
Config.Comprimento = 160 -- do circulo ate o gol
Config.MeiaLarguraGol = 17.5
Config.LimiteLateral = 27
Config.VelocidadeLateral = 32
Config.LarguraGoleiro = 4.2
Config.RaioAnel = 5
Config.PosicaoAneis = { 0.3, 0.55, 0.78 }
-- CHUTES: cada qualidade tem a sua animacao (Poses), a sua camera e o seu show (ShowChute).
-- >>> AJUSTE AQUI <<< segundos entre soltar o botao e a bola sair
Config.Preparos = {
	normal = 0.75, trivela = 0.8, catavento = 0.95, -- BAD e GOOD
	giro = 0.95, estrela = 1.1, tesoura = 0.95, -- GREAT
	mortal = 1.2, parafuso = 1.25, capoeira = 1.35, -- PERFECT
	meteoro = 1.45, furacao = 1.5, relampago = 1.45, -- SUPERCHUTE
}
-- quais animacoes podem sair em cada qualidade; o servidor sorteia e todo mundo ve a mesma
Config.Chutes = {
	normal = { "normal", "trivela", "catavento" },
	great = { "giro", "estrela", "tesoura" },
	perfect = { "mortal", "parafuso", "capoeira" },
	super = { "meteoro", "furacao", "relampago" },
}
-- nunca repete a ultima
function Config.sortearChute(perfeito: boolean, arcoIris: boolean, super: boolean, rng: Random, ultimo: string?): string
	local lista = Config.Chutes[if super then "super" elseif arcoIris then "perfect" elseif perfeito then "great" else "normal"]
	local n = rng:NextInteger(1, #lista)
	return if lista[n] == ultimo then lista[n % #lista + 1] else lista[n]
end
function Config.preparo(tipo: string?): number
	return Config.Preparos[tipo or "normal"] or Config.Preparos.normal
end

Config.SubidaBarra = 1.1 -- segundos para a barra encher
-- barra de chute: vermelho (BAD) ate GreatMin, amarelo (GOOD) ate o verde (GREAT), com o risco colorido (PERFECT) no meio
Config.GreatMin = 0.5
Config.PerfeitoMin = 0.74 -- faixa verde
Config.PerfeitoMax = 0.96
-- risquinho arco-iris no meio do verde
Config.ArcoIrisMin = 0.835
Config.ArcoIrisMax = 0.865
Config.ArcoIrisGol = 0.9 -- chance de o goleiro nao alcancar a bola, mesmo perto dele (ela ainda precisa ir no gol)
Config.ArcoIrisSorte = 1.3 -- vezes na sorte de ganhar craque raro
Config.ForcaMinima = 0.35 -- abaixo disso a bola nao chega

Config.ChanceDourada = 0 -- ovo dourado (moedas x3) desligado; 0.1 = 10% dos chutes
-- PITY: quantos craques seguidos sem aquela raridade (ou melhor) ate vir um garantido. O contador vale para todos os mundos e fica salvo.
-- O sorteio normal acontece sempre; o pity so troca o resultado se ele sair pior. Por isso a chance do Secreto nunca muda.
-- >>> AJUSTE AQUI <<< gols; da menor raridade para a maior
Config.Pity = {
	{ raridade = "Epico", campo = "semEpico", gols = 25 },
	{ raridade = "Lendario", campo = "semLendario", gols = 250 },
	{ raridade = "Mitico", campo = "semMitico", gols = 1500 },
}
-- a maior raridade garantida no proximo craque (nil = nenhuma). d = tabela com os contadores
function Config.pityDevido(d: any): string?
	for i = #Config.Pity, 1, -1 do
		local p = Config.Pity[i]
		if (d[p.campo] or 0) + 1 >= p.gols then
			return p.raridade
		end
	end
	return nil
end
-- saiu um craque desta ordem: zera o pity dele e os menores, e soma 1 nos maiores
function Config.contarPity(d: any, ordem: number)
	for _, p in Config.Pity do
		d[p.campo] = if ordem >= Config.Raridades[p.raridade].ordem then 0 else (d[p.campo] or 0) + 1
	end
end
-- um craque desta raridade no campo, com a mesma proporcao entre eles que o sorteio normal
function Config.sortearRaridade(campo: number, raridade: string, rng: Random): Craque
	local opcoes, total = {}, 0
	for _, id in Config.Campos[campo] do
		local c = Config.craque(id) :: Craque
		if c.raridade == raridade then
			table.insert(opcoes, c)
			total += 1 / c.umEm
		end
	end
	local n = rng:NextNumber() * total
	for _, c in opcoes do
		n -= 1 / c.umEm
		if n < 0 then
			return c
		end
	end
	return opcoes[#opcoes]
end
Config.ChanceEclipse = 1000 -- no Eclipse, cada gol tem 1 chance em tantas de revelar o Secreto do campo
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
	Exclusivo = { nome = "EXCLUSIVO", peso = 0, cor = Color3.fromRGB(255, 80, 190), bonus = 3, ordem = 6 }, -- so se ganha completando um index
} :: { [string]: Raridade }
Config.OrdemRaridades = { "Comum", "Raro", "Epico", "Lendario", "Mitico", "Secreto" }

-- Parodias: apelidos e bichos inventados. Nao use nome real, escudo ou foto de jogador.
export type Craque = { id: string, nome: string, raridade: string, camisa: Color3, detalhe: Color3, numero: string, bordao: string, posicao: string?, selo: string?, festa: string?, visual: any?, campo: number, umEm: number, exclusivo: boolean?, bonus: number?, aposentado: boolean?, misterio: boolean? }
Config.Craques = require(script.Parent.Elenco) :: { Craque } -- o Elenco tem tambem os aposentados; os 140 do jogo sao os de Config.Campos

-- Cada area tem 20 craques, do mais facil ao mais raro, e cada area pega craques melhores que a anterior.
-- O lugar na lista decide a chance (Escada) e a raridade (Faixas). A raridade do Elenco nao vale mais.
Config.Campos = {
	{ "militudo", "martinelio", "guimarra", "pickchuta", "grandlish", "genius", "marquinhas", "paquetaco", "palmafria", "donnaruma", "pombarlison", "joaofeliz", "gaveta", "morada", "dejogo", "gakpoco", "nicouilhas", "isaqueca", "guioqueres", "teioso" },
	{ "firmao", "selva", "odegarden", "rubennoites", "pepeleza", "selfie", "rodraio", "fernandao", "mahreis", "kvaraque", "checado", "raphiraio", "pedrinha", "leopardo", "osimascara", "dibrou", "raquimi", "dimariola", "manezao", "dimbale" },
	{ "rachaforte", "davicachos", "estrelim", "giru", "musical", "dibala", "virtuoso", "folego", "arrozdeclan", "rulqui", "casemuro", "sacarrolha", "martelotaro", "molar", "pogbacana", "sonhoheung", "kantodo", "grizemao", "marcelocura", "endricaco" },
	{ "lampada", "gerador", "terryterritorio", "croassante", "biscoitobusi", "ronca", "davisao", "iguanita", "valderrajuba", "alibloqueia", "curtoalto", "rodriro", "harryquem", "vandique", "casinhas", "socratico", "baile", "dragao", "etooutro", "zicoria" },
	{ "pirulito", "badjo", "gulitao", "robem", "moldurini", "enricado", "taffarelo", "naoer", "ramalho", "belingue", "debrunch", "mordidita", "levandobola", "bufao", "salao", "cafune", "bequem", "ibraincrivel", "martarela", "lamineanimal" },
	{ "xavisa", "modritico", "iniestante", "robertocarros", "rivalto", "kakau", "romarmota", "garrancha", "vinisapeca", "raaalando", "embape", "neymaravilha", "cruyfao", "zizouca", "baiucho", "fenomenaldo", "maradonut", "mexe", "reinaldo", "puskanhao" },
	-- 7 Doces. E o ultimo: sao 7 mundos x 20 = 140 craques. Mundos 8+ ficam fechados (ConfigAreas.UltimaAberta) e sem craques.
	{ "savinjato", "estevau", "enzoinfinito", "magalima", "riofortaleza", "fabuwinho", "torresaltas", "willianganha", "cescfabuloso", "villavilao", "persievoador", "ederlonge", "puyolrugido", "curvinho", "lucimotiva", "didadefesa", "benzemagico", "figol", "kunagolero", "jairfuracao" },
}
-- "1 em N" com sorte 1x. A soma da 100%, entao o numero que aparece na tela e a chance de verdade.
Config.Escada = { 4, 5, 6, 8, 12, 15, 30, 40, 50, 75, 100, 250, 500, 1000, 2000, 5000, 10000, 25000, 50000, 100000 }
-- DIFICULDADE DE CADA MUNDO: de Epico para cima, o "1 em N" e multiplicado por este numero. Os cristais do index do mundo tambem.
-- >>> AJUSTE AQUI <<< mundo 1 a 7; maior = mais gols para completar o index
Config.Dificuldade = { 1, 1.2, 1.6, 2, 3, 4, 5 }
Config.DificuldadeDe = 12 -- lugar na Escada em que ela comeca (12 = primeiro Epico)
function Config.umEm(campo: number, lugar: number): number
	local vezes = if lugar >= Config.DificuldadeDe then Config.Dificuldade[campo] or 1 else 1
	return math.floor(Config.Escada[lugar] * vezes + 0.5)
end
Config.Faixas = { { ate = 6, raridade = "Comum" }, { ate = 11, raridade = "Raro" }, { ate = 15, raridade = "Epico" }, { ate = 17, raridade = "Lendario" }, { ate = 19, raridade = "Mitico" }, { ate = 20, raridade = "Secreto" } }
local porId: { [string]: Craque } = {}
for _, c in Config.Craques do
	porId[c.id] = c
end
for campo, ids in Config.Campos do
	for i, id in ids do
		local c = porId[id]
		c.campo, c.umEm = campo, Config.umEm(campo, i)
		for _, f in Config.Faixas do
			if i <= f.ate then
				c.raridade = f.raridade
				break
			end
		end
	end
end

-- EXCLUSIVOS: nunca saem em gol nem podem ser trocados; cada um e o premio de um index (modulo Index).
-- >>> AJUSTE AQUI <<< campo = ilha dele; treino = vezes na forca do treino. O bonus de moedas sai desse numero.
Config.Exclusivos = {
	-- um por mundo: sempre uns 25% a 30% acima do Secreto daquele mundo
	tostaozinho = { campo = 1, treino = 3.4 }, bebetorrao = { campo = 2, treino = 4 }, arshavinverno = { campo = 3, treino = 4.8 },
	adrivulcao = { campo = 4, treino = 5.8 }, platinave = { campo = 5, treino = 7 }, bequenbauer = { campo = 6, treino = 8.5 },
	riberyfruta = { campo = 7, treino = 10.5 },
	-- colecoes que pedem os 7 mundos, da mais facil a mais dificil
	riquelento = { campo = 6, treino = 9 }, batistouro = { campo = 6, treino = 9.5 }, cantonante = { campo = 6, treino = 11 },
	vanbastao = { campo = 6, treino = 12 }, estefoguete = { campo = 6, treino = 13 },
	neymar2011 = { campo = 6, treino = 15, misterio = true }, -- misterio = nome e rosto viram ??? para quem ainda nao tem
	eusebicudo = { campo = 6, treino = 17 }, -- os 7 secretos
	peleco = { campo = 6, treino = 20, misterio = true }, -- o mais forte: so sai no Impossivel
} :: { [string]: { campo: number, treino: number, misterio: boolean? } }
for id, e in Config.Exclusivos do
	local c = porId[id]
	c.campo, c.umEm, c.raridade, c.exclusivo = e.campo, math.huge, "Exclusivo", true
	c.misterio = e.misterio
	c.bonus = (e.treino - 1) ^ 2 -- o inverso de Config.treinoCraque com bonus 1 e curva 0.5
end

-- CRAQUE DO GRUPO: sai so no bau do grupo (modulo Grupo). Vale o mesmo que um Raro da ilha 3 e, como exclusivo, nao pode ser trocado nem vendido.
Config.CraqueGrupo = "eljay"
do
	local c = porId[Config.CraqueGrupo]
	c.campo, c.umEm, c.raridade, c.exclusivo = 3, math.huge, "Raro", true
end

-- APOSENTADOS: quem esta no Elenco e nao esta em Config.Campos. Nao sai em gol, nao conta no index nem no album,
-- mas quem ja tinha a carta continua com ela. Aqui fica o lugar antigo { campo, posicao } de quem ja foi do sorteio.
Config.LugarAntigo = {
	ueverton = { 1, 4 }, pedrocas = { 1, 5 }, arrascaeita = { 1, 9 }, cassiao = { 1, 10 }, gabigolaco = { 3, 9 }, seniorceni = { 4, 3 }, gaviaoreal = { 4, 5 },
	luizligeiro = { 7, 3 }, danilock = { 7, 5 }, fredbroca = { 7, 7 }, oscarpremio = { 7, 9 }, gansopasse = { 7, 10 }, diegofitas = { 7, 11 },
	patofeliz = { 7, 13 }, dungamorra = { 7, 17 }, faltinho = { 7, 18 }, carecanhao = { 7, 19 },
} :: { [string]: { number } }
for _, c in Config.Craques do
	if not c.campo then
		local lugar = Config.LugarAntigo[c.id]
		c.aposentado = true
		c.campo = if lugar then lugar[1] else #Config.Campos
		for _, f in Config.Faixas do
			if (lugar and lugar[2] <= f.ate) or (not lugar and f.raridade == c.raridade) then
				c.raridade, c.umEm = f.raridade, Config.umEm(c.campo, if lugar then lugar[2] else f.ate)
				break
			end
		end
	end
end

-- Base do bonus de treino (treinoCraque). As moedas NAO usam este numero: veja moedasCraque.
function Config.bonusCraque(c: Craque): number
	return c.bonus or Config.Raridades[c.raridade].bonus * 1.6 ^ (c.campo - 1)
end

-- MOEDAS do craque em campo: separadas do treino. O premio do gol ja cresce por mundo, entao aqui o mundo pesa pouco.
-- >>> AJUSTE AQUI <<< 1 = +100%. mundo = vezes a cada mundo; exclusivo = quanto do treino acima de x1 vira moeda (x20 = +950%)
Config.MoedasCraque = { Comum = 0.04, Raro = 0.1, Epico = 0.2, Lendario = 0.35, Mitico = 0.6, Secreto = 1, mundo = 1.15, exclusivo = 0.5 }
function Config.moedasCraque(c: Craque): number
	local m = Config.MoedasCraque
	if c.id == Config.CraqueGrupo then
		return m.Raro * m.mundo ^ 2 -- vale um Raro da ilha 3
	elseif c.exclusivo then
		return (Config.treinoCraque(c) - 1) * m.exclusivo
	end
	return m[c.raridade] * m.mundo ^ (c.campo - 1)
end

-- Quanto o craque em campo (o capitao) multiplica a forca ganha no treino. Quem da mais moedas tambem treina melhor.
-- >>> AJUSTE AQUI <<< bonus = tamanho geral (0.5 = metade do bonus); curva menor = raros e areas de cima se afastam menos
Config.TreinoCraque = { bonus = 1, curva = 0.5 }
function Config.treinoCraque(c: Craque?): number
	if not c then
		return 1
	end
	return math.floor((1 + Config.TreinoCraque.bonus * Config.bonusCraque(c) ^ Config.TreinoCraque.curva) * 10 + 0.5) / 10
end

-- CHUTE AO ESPACO ----------------------------------------------------
-- FORCA x REDE -------------------------------------------------------
-- A rede so fura quando a FORCA EFETIVA do chute alcanca a RESISTENCIA da rede.
--   forca efetiva = forca do jogador (atributo Poder, treinada na cadeira extensora) x barra de chute x bonus de sorte
-- >>> AJUSTE AQUI O BALANCEAMENTO <<<
Config.ForcaInicial = 10 -- forca de quem acabou de entrar no jogo
-- resistencia da rede de cada area (1 a 12). Maior = precisa treinar mais para furar.
Config.ResistenciaRede = { 500, 2500, 12000, 60000, 300000, 1500000, 8e6, 4.2e7, 2.2e8, 1.2e9, 6.5e9, 3.5e10 }
-- o GANHO POR REPETICAO na cadeira extensora fica em ChuteDeAuraAreas.ConfigCadeiras, na tabela PESOS (campo "vezes")

-- quanto da resistencia o chute precisa alcancar (1 = 100%)
Config.LimiteTensao = 0.6 -- abaixo disto: a rede so estica um pouco. Daqui ate 100%: tensao maxima, quase fura
Config.LimiteRuptura = 1 -- a rede rasga
Config.LimiteEspaco = 1.25 -- arrebenta de vez: cena completa do espaco

-- barra de chute: multiplica a forca do jogador
Config.BarraMinima = 0.5 -- barra vazia
Config.BarraCheia = 1 -- barra cheia, fora do verde
Config.BarraPerfeita = 1.25 -- soltou no verde

-- ajuda da sorte para furar a rede: DESLIGADA (teto 0). So a forca fura; a sorte vale so para o craque.
-- Para religar: teto 0.25 = ate +25% de forca para quem ja esta perto de furar
Config.SorteRedeDe = 0.85 -- a partir de quantos % da rede ela pode ajudar
Config.SorteRedeBonus = 0.10 -- bonus maximo com sorte 1.0
Config.SorteRedeTeto = 0 -- bonus maximo de quem tem muita sorte

-- SUPERCHUTE: quem tem tantas vezes a resistencia da rede do campo nem passa pelos aneis;
-- a bola vai reta, fura a rede e segue para o espaco (o goleiro nao pega)
Config.SuperVezes = 10
Config.DuracaoSuper = 0.45 -- segundos do pe ate a rede
function Config.superChute(poder: number, area: number): boolean
	return poder >= Config.SuperVezes * (Config.ResistenciaRede[area] or math.huge)
end

Config.ResetRede = 5 -- segundos para a rede furada se consertar sozinha

-- Sorte do jogador (atributo MultSorte): comeca em 1.0 e sobe com o upgrade, a aura e o craque em campo.
function Config.multSorte(nivelSorte: number, bonusAura: number, craque: Craque?): number
	local pet = if craque then 0.04 * Config.Raridades[craque.raridade].ordem + 0.08 * (craque.campo - 1) else 0
	return math.floor((1 + nivelSorte * 0.1 + bonusAura + pet) * 100 + 0.5) / 100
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

-- As zonas visuais e a trajetória ficam no módulo ZonasVoo.
local Voo = require(script.Parent.ZonasVoo)
Config.Zonas = Voo.Zonas
Config.zonaEm = Voo.zonaEm

-- Sorte de cada altura, de 1 a 10, sem sorteio: quanto mais alto, maior.
local patamares = Voo.PatamaresSorte
function Config.sorteAltura(metros: number): number
	local s = patamares[#patamares][2]
	for i = 1, #patamares - 1 do
		local a, b = patamares[i], patamares[i + 1]
		if metros < b[1] then
			local de = math.log(math.max(a[1], 10))
			local k = math.clamp((math.log(math.max(metros, 10)) - de) / (math.log(b[1]) - de), 0, 1)
			s = a[2] * (b[2] / a[2]) ^ k
			break
		end
	end
	return s
end

-- Quanto a Sorte do jogador (MultSorte: loja, aura, craques e renascimentos) aumenta a sorte da bola: de 1 a 10 vezes.
-- >>> AJUSTE AQUI <<<
Config.SorteCheia = 5 -- MultSorte que ja da as 10 vezes
Config.CurvaSorte = 1.5 -- maior que 1 = as primeiras melhorias ajudam menos que as ultimas
function Config.fatorSorte(multSorte: number): number
	return 1 + 9 * math.clamp((multSorte - 1) / (Config.SorteCheia - 1), 0, 1) ^ Config.CurvaSorte
end

-- Nos campos, a barra, os anéis e a sorte determinam os metros por ponto.
-- No fim do jogo, a distância converge para um metro por ponto de poder treinado.
Config.BonusAnel = 0.25
local melhorChute = Config.ResistenciaRede[1] * Config.BarraPerfeita * (1 + #Config.PosicaoAneis * Config.BonusAnel) * 1.1
local inicioEscala = 5e7 -- 50 milhões: o melhor chute sem renascimento alcança o último patamar de sorte
local escalaDireta = 1e9 -- a partir de um bilhão, 1 de poder = 1 metro
local faixa = math.log(escalaDireta / inicioEscala)
function Config.metros(forcaEfetiva: number, area: number, aneis: number, acaso: number, poderNoChute: number?): number
	if forcaEfetiva / Config.resistencia(area) < Config.LimiteRuptura then
		return 0
	end
	local poder = poderNoChute or forcaEfetiva
	if poder >= escalaDireta then
		return math.min(poder, Voo.Teto)
	end
	local base = Voo.MetrosNaRede * forcaEfetiva * (1 + aneis * Config.BonusAnel) * acaso / melhorChute
	if poder <= inicioEscala then return math.min(base, Voo.Teto) end
	-- Interpolação suave entre as escalas, sem salto na distância.
	local t = math.log(poder / inicioEscala) / faixa
	local peso = t * t * (3 - 2 * t)
	return math.min(base + (poder - base) * peso, Voo.Teto)
end

-- sorte da bola: a altura da ate 10X; o fator do jogador pesa cada vez mais conforme ela sobe.
-- So quem chega ao topo com a Sorte cheia ve 100X. E a mesma conta que a tela mostra subindo.
function Config.sorteBola(furo: number, metros: number, fator: number?): number
	if furo == 0 then
		return 1
	end
	local altura = Config.sorteAltura(metros)
	local s = altura * (1 + ((fator or 1) - 1) * (altura - 1) / 9)
	local casas = if s < 10 then 100 else 10
	return math.floor(s * casas + 0.5) / casas
end
function Config.corSorte(s: number): Color3
	return if s >= 50 then Color3.fromRGB(255, 65, 85) elseif s >= 20 then Color3.fromRGB(255, 195, 45) elseif s >= 10 then Color3.fromRGB(185, 95, 255) elseif s >= 5 then Color3.fromRGB(80, 170, 255) elseif s >= 2 then Color3.fromRGB(95, 230, 110) else Color3.new(1, 1, 1)
end

-- "1 em 100.000"
function Config.textoUmEm(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local r = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return "1 em " .. (r:gsub("^%.", ""))
end

-- Chance final (0 a 1) de cada craque da area. Do mais raro ao mais facil, cada um leva sorte/N
-- e os faceis dividem o que sobrar: com 10x de sorte, "1 em 100.000" vira 1 em 10.000.
-- Ninguem some: com muita sorte, quem nao e Secreto fica com pelo menos PisoChance. Sem isso o index seria impossivel.
-- >>> AJUSTE AQUI <<< mundo 1 a 7: menor = mais dificil completar o index com sorte alta
Config.PisoChance = { 0.01, 0.009, 0.008, 0.007, 0.006, 0.005, 0.004 }
function Config.chancesCampo(campo: number, sorte: number, soEpico: boolean?): { [string]: number }
	local r, piso, sobra, total = {}, {}, 1, 0
	for i in Config.Escada do
		piso[i] = if i < #Config.Escada then math.min(Config.PisoChance[campo], sorte / Config.umEm(campo, i)) else 0
		sobra -= piso[i]
	end
	for i = #Config.Escada, 1, -1 do
		local c = porId[Config.Campos[campo][i]]
		local p = if i == 1 then sobra else math.min(math.max(sorte / Config.umEm(campo, i) - piso[i], 0), sobra)
		sobra -= p
		p += piso[i]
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

-- Quanto tempo o ovo treme antes de abrir. Cliente e servidor usam o mesmo numero.
function Config.tempoOvo(ordem: number): number
	return ({ 1.6, 1.7, 2.2, 2.7, 3.2, 3.8 })[ordem] or 1.7
end

Config.FestaGol = 2.6 -- segundos da cena do gol quando a rede segura
-- do gol ate a bola-ovo parar na frente da camera para rachar
function Config.tempoGol(furo: number, plano: Voo.Plano?, super: boolean?): number
	return if furo > 0 and plano then (if super then Voo.CorteSuper else Voo.CorteRede) + plano.total else Config.FestaGol
end
-- depois que o ovo abre: roleta de silhuetas e o "1 em X" subindo, antes de mostrar o craque (a parte da subida fica em RoletaCraque.Parada)
-- O do Secreto (11.2) precisa bater com EntradaSecreto.Tempos.revelacao
-- >>> AJUSTE AQUI <<< segundos, do Comum ao Secreto: maior = mais lento
function Config.tempoSilhueta(ordem: number): number
	return ({ 2.7, 3.8, 4.6, 5.4, 7.2, 11.2 })[ordem] or 2.7
end

-- craques com cena propria e completa (modulo CenaGol): segundos, contados do gol, ate o premio aparecer nas telas.
-- >>> AJUSTE AQUI <<< precisa ser maior que a cena inteira (28,1 s) mais a festa do gol e a montagem
Config.CenaCompleta = { lamineanimal = 38 }

function Config.craque(id: string): Craque?
	return porId[id]
end

function Config.custoSorte(nivel: number): number
	return math.floor(50 * 1.6 ^ nivel)
end

-- CHUTEIRA: melhoria que quase nao acaba, para as moedas sempre terem uso. Cada nivel aumenta o poder ganho no treino.
-- >>> AJUSTE AQUI <<<
Config.ChuteiraMaxima = 100
Config.ChuteiraBonus = 0.1 -- +10% de poder no treino por nivel
function Config.custoChuteira(nivel: number): number
	return math.floor(200 * 1.32 ^ nivel)
end
function Config.treinoChuteira(nivel: number): number
	return 1 + Config.ChuteiraBonus * nivel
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
