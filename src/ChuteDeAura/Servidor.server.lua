--!strict
-- Chute de Aura: o servidor decide forca, gol, sorteio, moedas e cristais.
-- O progresso e guardado pelo modulo Salvar (junto com o poder e as areas do ServidorAreas).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local pasta = ReplicatedStorage:WaitForChild("ChuteDeAura")
local Config = require(pasta.Config)
local ZonasVoo = require(pasta.ZonasVoo)
local Modelos = require(pasta.Modelos)
local Salvar = require(script.Parent.Salvar)
local Donos = require(script.Parent.Donos)
local Clube = require(pasta.Clube)
local Festival = require(script.Parent.Festival)
local Liga = require(script.Parent.Liga)
local IndexServidor = require(script.Parent.IndexServidor)
local Grupo = require(pasta.Grupo) -- +10% de moedas para quem esta no grupo do Roblox
local GrupoServidor = require(script.Parent.GrupoServidor)
local Extras = require(script.Parent.Extras)
local EstilosServidor = require(script.Parent.EstilosServidor) -- animacao e bonus do chute
local Cristais = require(script.Parent.Parent:WaitForChild("SistemaAuras"):WaitForChild("Cristais"))
local LojaAuras = require(script.Parent.Parent.SistemaAuras:WaitForChild("LojaServidor"))
local Premios = require(pasta.Premios)
local Venda = require(pasta.Venda)
local Passes = require(pasta.Passes)
local Boosts = require(pasta.Boosts)
local Amigos = require(pasta.Amigos) -- +10% de sorte por amigo no servidor
local AmigosServidor = require(script.Parent.AmigosServidor)
local Areas = require(ReplicatedStorage:WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas")) -- um campo por area
local remotos = pasta.Remotos
local mapa = workspace:WaitForChild("ChuteDeAura")
local rng = Random.new()

type Chute = {
	evento: number,
	forca: number, perfeito: boolean, arcoIris: boolean, dourada: boolean, inicio: number, duracao: number,
	aneis: { number }, mudancas: { Config.Mudanca }, folga: number, bola: Model,
	poderNoChute: number, furo: number, quase: boolean, forcaEfetiva: number, -- o que o chute faz com a rede, se entrar
	area: number, alcance: number, super: boolean, defesa: Areas.Defesa,
}
type Dados = {
	jogador: Player, -- dono destes dados: os passes ficam em atributos dele
	edicoes:{[string]:number}, banco:{string}, renascimentos:number, negociando:boolean?,
	mochila:number, maxTime:number?, mochilaPasse:boolean?,
	cristais: number, cristaisTotal: number, auras: { [string]: boolean }, auraEquipada: string?, -- loja de auras (SistemaAuras)
	moedas: number, gols: number, sequencia: number, sorte: number, semEpico: number, semLendario: number, semMitico: number, recorde: number,
	colecao: { [string]: number }, equipado: string?, carregando: number?, ocupadoAte: number, chute: Chute?, ultimoGigante: number,
	revelando: number?, -- quantos gols ainda nao mostraram o premio (da para chutar antes de um acabar)
	ultimoTrio: { string }?, -- quem veio no ultimo gol com o passe de 3, para nao repetir
	ladosGol: { number }?, -- onde entraram os ultimos gols: o goleiro lembra
	extras: any, -- premio diario, missoes, codigos, chuteira e ajustes (modulo Extras)
	proximo: string?, -- painel do dono: craque ou raridade que sai em todo gol
}
local jogadores: { [Player]: Dados } = {} -- so entra aqui depois que o progresso carregou
local entrou: { [Player]: boolean } = {}

local function raizDe(player: Player): BasePart?
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hum.Health > 0 and raiz and raiz:IsA("BasePart") then
		return raiz
	end
	return nil
end

-- sorte do jogador: 1.0 + upgrade + aura equipada + craque em campo
local function multSorte(d: Dados): number
	local extra = Clube.bonus(d)
	local base=Config.multSorte(d.sorte, LojaAuras.sorte(d), if d.equipado then Config.craque(d.equipado) else nil)
	return (base+extra+Clube.sorteR(d.renascimentos))*(if Passes.tem(d.jogador,"PasseSorte") then 2 else 1)
end

local function publicar(player: Player)
	local d = jogadores[player]
	if not d then
		return
	end
	LojaAuras.publicar(player, d)
	player:SetAttribute("Moedas", d.moedas)
	player:SetAttribute("Cristais", d.cristais)
	player:SetAttribute("CristaisTotal", d.cristaisTotal)
	player:SetAttribute("Gols", d.gols)
	player:SetAttribute("Sequencia", d.sequencia)
	player:SetAttribute("Sorte", d.sorte)
	player:SetAttribute("SemEpico", d.semEpico)
	player:SetAttribute("SemLendario", d.semLendario)
	player:SetAttribute("SemMitico", d.semMitico)
	player:SetAttribute("Recorde", d.recorde)
	player:SetAttribute("BauGrupo", d.extras.grupo == true)
	player:SetAttribute("MultSorte", multSorte(d)*(if pasta:GetAttribute("EventoId")==2 then 2 else 1)*Boosts.vezes(player,"Sorte")*Amigos.vezes(player))
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		for nome, valor in { Goals = d.gols, Crystals = d.cristais } do
			local v = ls:FindFirstChild(nome)
			if v and v:IsA("IntValue") then
				v.Value = valor
			end
		end
	end
end

local function entrar(player: Player)
	if entrou[player] then
		return
	end
	entrou[player] = true
	local ls = Instance.new("Folder")
	-- com outro nome a lista de jogadores do Roblox nao mostra os numeros: a equipe nao fica no topo dela
	ls.Name = if Donos.foraDoTop(player.UserId) then "NumerosDaEquipe" else "leaderstats"
	for _, nome in { "Goals", "Crystals" } do -- em ingles: a lista de jogadores do Roblox nao passa pelo Tradutor
		local v = Instance.new("IntValue")
		v.Name = nome
		v.Parent = ls
	end
	ls.Parent = player
	player.CharacterAdded:Connect(function(char)
		local d = jogadores[player]
		if d then
			d.carregando = nil
		end
		char:WaitForChild("HumanoidRootPart", 10)
		publicar(player)
	end)

	local salvo = Salvar.carregar(player)
	if not salvo then
		return
	end
	local d: Dados = {
		jogador = player,
		cristais = salvo.cristais, cristaisTotal = salvo.cristaisTotal, auras = table.clone(salvo.auras), auraEquipada = salvo.auraEquipada,
		moedas = salvo.moedas, gols = salvo.gols, sequencia = 0, sorte = math.min(salvo.sorte, Config.SorteMaxima), semEpico = salvo.semEpico, semLendario = salvo.semLendario, semMitico = salvo.semMitico, recorde = salvo.recorde,
		mochila=salvo.mochila, banco=table.clone(salvo.banco), edicoes=table.clone(salvo.edicoes), renascimentos=salvo.renascimentos,
		colecao = table.clone(salvo.colecao), equipado = salvo.equipado, ocupadoAte = 0, ultimoGigante = 0, extras = Premios.limpar(salvo.extras),
	}
	jogadores[player] = d
	Salvar.registrar(player, function()
		return {
			cristais = d.cristais, cristaisTotal = d.cristaisTotal, auras = d.auras, auraEquipada = d.auraEquipada or false,
			moedas = d.moedas, gols = d.gols, sorte = d.sorte, semEpico = d.semEpico, semLendario = d.semLendario, semMitico = d.semMitico, recorde = d.recorde,
			colecao = d.colecao, equipado = d.equipado or false, edicoes=d.edicoes, mochila=d.mochila, banco=d.banco,renascimentos=d.renascimentos, extras = d.extras,
		}
	end)
	for id, quantos in d.colecao do
		if Config.craque(id) then
			player:SetAttribute("Tem_" .. id, quantos)
		end
	end
	if d.equipado and Config.craque(d.equipado) and d.colecao[d.equipado] then
		player:SetAttribute("Craque", d.equipado)
	else
		d.equipado = nil
	end
	for _,nome in {"PasseTime7","PasseMochila750"} do
		player:GetAttributeChangedSignal(nome):Connect(function()
			if jogadores[player]~=d then return end
			Liga.atualizar(player,d)
			publicar(player)
		end)
	end
	IndexServidor.entrar(player, d) -- antes da Liga: quem ja jogava comeca com o que tem
	Liga.atualizar(player,d)
	publicar(player)
	Extras.entrar(player, d)
	GrupoServidor.entrar(player)
end

local function sairDoJogo(player: Player)
	local d = jogadores[player]
	if d and d.chute then
		d.chute.bola:Destroy()
	end
	jogadores[player], entrou[player] = nil, nil
end

local function numeroValido(v: unknown): boolean
	return typeof(v) == "number" and v == v and math.abs(v :: number) < 1e6
end

-- Campo aberto cujo circulo esta perto do jogador (nil se nenhum).
local function campoPerto(player: Player, raiz: BasePart): number?
	local area = Areas.areaEm(raiz.Position)
	local longe = ((raiz.Position - Areas.localChute(area)) * Vector3.new(1, 0, 1)).Magnitude > Config.DistanciaMaxima + 3
	if longe or area > (player:GetAttribute("AreaMax") or 1) then
		return nil
	end
	return area
end

remotos.Carregar.OnServerEvent:Connect(function(player)
	local d = jogadores[player]
	local raiz = raizDe(player)
	if not d or d.negociando or not raiz or d.chute or os.clock() < d.ocupadoAte then
		return
	end
	if not campoPerto(player, raiz) then
		return
	end
	d.carregando = os.clock()
end)

remotos.Chutar.OnServerEvent:Connect(function(player, segurou: unknown)
	local d = jogadores[player]
	if not d or not d.carregando then
		remotos.Evento:FireClient(player, "Cancelado")
		return
	end
	local real = os.clock() - d.carregando
	d.carregando = nil
	-- aceita o tempo do jogador so se bater com o relogio do servidor
	local tempo = if numeroValido(segurou) and math.abs((segurou :: number) - real) <= 0.35 then segurou :: number else real
	local raiz = raizDe(player)
	local area = raiz and campoPerto(player, raiz)
	if tempo < 0.15 or not area then
		remotos.Evento:FireClient(player, "Cancelado")
		return
	end
	local forca = Config.forca(tempo)
	if Passes.ativo(player, "PassePerfeito") then -- passe: sempre no meio do risco colorido
		forca = (Config.ArcoIrisMin + Config.ArcoIrisMax) / 2
	end
	local aneis = {}
	for i in Config.PosicaoAneis do
		aneis[i] = rng:NextNumber(-1, 1) * (6 + i * 3)
	end
	local dourada = rng:NextNumber() < Config.ChanceDourada
	local bola = Modelos.bola(1.6, dourada, area)
	bola:SetAttribute("Dono", player.UserId)
	bola:PivotTo(CFrame.new(Areas.posicaoBola(0, 0, forca, area)))
	bola.Parent = mapa.Bolas
	local perfeito = forca >= Config.PerfeitoMin and forca <= Config.PerfeitoMax
	local arcoIris = forca >= Config.ArcoIrisMin and forca <= Config.ArcoIrisMax
	-- a forca vem do atributo que so o servidor escreve (treino na cadeira); o cliente nunca manda esse numero
	local poder = Passes.poderDoChute(player, Config.ForcaInicial)
	local evento = pasta:GetAttribute("EventoId") or 0
	local forcaEfetiva = Config.forcaEfetiva(poder*(1+Clube.impacto(d.renascimentos)/100), forca, perfeito, area, multSorte(d)*(if evento==2 then 2 else 1), rng:NextNumber())
	local furo, quase = Config.resultadoRede(forcaEfetiva, area)
	local super = Config.superChute(poder, area)
	if super then
		furo, quase, forca = 2, false, 1 -- a barra ja contou na forca efetiva; daqui em diante so muda o caminho da bola
		table.clear(aneis)
	end
	local alcance = Areas.alcance(area, poder) -- com menos poder que o goleiro, ele pega 100%
	if evento==6 then alcance += 1.5 end
	if d.gols == 0 then alcance *= 0.5 end -- o primeiro gol da vida e mais facil
	local defesa = Areas.pensar(area, d.ladosGol or {}, rng, poder)
	if arcoIris and not defesa.certeiro and rng:NextNumber() < Config.ArcoIrisGol then alcance = 0 end -- goleiro mais forte continua pegando tudo
	local tipo = EstilosServidor.chute(player, d) -- um dos estilos equipados
	if RunService:IsStudio() and Config.Preparos[pasta:GetAttribute("TesteChute") or ""] then tipo = pasta:GetAttribute("TesteChute") end -- so no Studio: escolhe a animacao
	d.chute = {
		poderNoChute = poder, evento=evento, area = area, alcance = alcance, super = super, defesa = defesa,
		forca = forca, perfeito = perfeito, arcoIris = arcoIris, dourada = dourada, furo = furo, quase = quase, forcaEfetiva = forcaEfetiva,
		inicio = workspace:GetServerTimeNow() + Config.preparo(tipo) + math.clamp(player:GetNetworkPing(), 0, 0.4),
		duracao = if super then Config.DuracaoSuper else Config.duracaoVoo(forca), aneis = aneis, mudancas = {}, bola = bola,
		folga = if super then 0 else 0.15 + math.clamp(player:GetNetworkPing() * 1.5, 0, 0.5), -- espera os ultimos comandos chegarem
	}
	player:SetAttribute("TipoChute", tipo) -- antes do Chutando: quem escuta ja le o tipo certo
	player:SetAttribute("Chutando", (d.chute :: Chute).inicio) -- todos os clientes animam o chute
	remotos.Evento:FireClient(player, "Chute", { tipo = tipo, forca = forca, perfeito = perfeito, arcoIris = arcoIris, dourada = dourada, furo = furo, quase = quase, forcaEfetiva = forcaEfetiva, resistencia = Config.resistencia(area), aneis = aneis, inicio = (d.chute :: Chute).inicio, area = area, alcance = alcance, defesa = defesa, super = super, duracao = (d.chute :: Chute).duracao })
end)

remotos.Direcao.OnServerEvent:Connect(function(player, direcao: unknown, quando: unknown)
	local d = jogadores[player]
	local c = d and d.chute
	if not c or c.super or not numeroValido(direcao) or not numeroValido(quando) or #c.mudancas >= 300 then
		return
	end
	-- o horario do comando precisa bater com o relogio do servidor e nunca voltar atras
	local t, agora = quando :: number, workspace:GetServerTimeNow() - c.inicio
	local ultimo = c.mudancas[#c.mudancas]
	if t < 0 or t > agora + 0.15 or t < agora - 0.8 or (ultimo and t < ultimo.t) then
		return
	end
	table.insert(c.mudancas, { t = t, direcao = math.clamp(direcao :: number, -1, 1) })
end)

-- Ponte para o sistema de areas (ChuteDeAuraAreas): soma ou gasta moedas. So o servidor alcanca.
local ponte = Instance.new("BindableFunction")
ponte.Name = "PonteMoedas"
ponte.OnInvoke = function(player: Player, quanto: number): boolean
	local d = jogadores[player]
	if not d or d.moedas + quanto < 0 then
		return false
	end
	d.moedas += quanto
	publicar(player)
	return true
end
ponte.Parent = script.Parent

-- Ponte do Painel do dono, que ja conferiu quem pediu e os limites. Devolve false se nao der para mudar agora.
local pontePainel = Instance.new("BindableFunction")
pontePainel.Name = "PontePainel"
pontePainel.OnInvoke = function(player: Player, v: { [string]: any }): boolean
	local d = jogadores[player]
	if not d or d.negociando or d.chute or (d.revelando or 0) > 0 then -- com a bola no ar o premio cairia no progresso errado
		return false
	end
	d.moedas, d.cristais, d.gols = v.moedas or d.moedas, v.cristais or d.cristais, v.gols or d.gols
	d.cristaisTotal = v.cristaisTotal or d.cristaisTotal
	if v.auras then d.auras = table.clone(v.auras) end
	if v.auraEquipada ~= nil then d.auraEquipada = v.auraEquipada or nil end
	d.sequencia, d.sorte, d.semEpico = v.sequencia or d.sequencia, v.sorte or d.sorte, v.semEpico or d.semEpico
	d.semLendario, d.semMitico = v.semLendario or d.semLendario, v.semMitico or d.semMitico
	d.recorde = v.recorde or d.recorde
	if v.proximo ~= nil then
		d.proximo = v.proximo or nil
	end
	if v.equipado ~= nil then
		d.equipado = v.equipado or nil
	end
	if v.renascimentos then d.renascimentos=v.renascimentos end
	if v.edicoes then d.edicoes=table.clone(v.edicoes) end
	if v.banco then d.banco=table.clone(v.banco) end
	if v.mochila then d.mochila=Clube.mochilaSalva(v.mochila,d.colecao) end
	if v.extras then
		d.extras = Premios.limpar(v.extras)
		Extras.publicar(player, d)
	end
	for id, quantos in v.craques or {} do
		if not v.edicoes then
			for k=2,#Clube.Edicoes do d.edicoes[Clube.chave(id,k)]=nil end
		end
		d.colecao[id] = if quantos > 0 then quantos else nil
		if quantos > 0 and not v.extras then IndexServidor.marcar(d, id, 1) end -- teste do painel tambem preenche o index
		if Config.craque(id) then
			player:SetAttribute("Tem_" .. id, d.colecao[id])
		end
	end
	if d.equipado and not d.colecao[d.equipado] then
		d.equipado = nil
	end
	Liga.atualizar(player,d)
	publicar(player)
	return true
end
pontePainel.Parent = script.Parent

remotos.Melhorar.OnServerEvent:Connect(function(player)
	local d = jogadores[player]
	if not d or d.sorte >= Config.SorteMaxima then
		return
	end
	local custo = Config.custoSorte(d.sorte)
	if d.moedas < custo then
		remotos.Evento:FireClient(player, "Aviso", `Faltam {custo - d.moedas} moedas`)
		return
	end
	d.moedas -= custo
	d.sorte += 1
	publicar(player)
	remotos.Evento:FireClient(player, "Aviso", `Sorte nível {d.sorte}!`)
end)

-- O jogador escolhe no album qual craque o segue (so vale se ele tiver).
remotos.Equipar.OnServerEvent:Connect(function(player, id: unknown)
	local d = jogadores[player]
	if not d or d.negociando or typeof(id) ~= "string" or not Config.craque(id) then
		return
	end
	if player:GetAttribute("Tem_" .. id) and (d.colecao[id] or 0) > 0 then
		local pos=table.find(d.banco,id)
		if pos and d.equipado then d.banco[pos]=d.equipado end
		d.equipado = id
		Liga.atualizar(player,d)
		publicar(player)
	end
end)

-- Sorteia um craque da area. A conta das chances e a mesma que o album mostra.
local function sortear(d: Dados, area: number, sorte: number): Config.Craque
	local lista = Config.Campos[area] or Config.Campos[1]
	local escolhido: Config.Craque? = nil
	if d.proximo then -- painel do dono
		escolhido = Config.craque(d.proximo)
		if not escolhido then -- pediu uma raridade: qualquer um dela, com a mesma chance
			local opcoes = {}
			for _, id in lista do
				local c = Config.craque(id) :: Config.Craque
				if c.raridade == d.proximo then
					table.insert(opcoes, c)
				end
			end
			if #opcoes > 0 then
				escolhido = opcoes[rng:NextInteger(1, #opcoes)]
			end
		end
	end
	if not escolhido and d.extras.diario.secreto then -- premio do dia 7: o Secreto deste campo, uma vez so
		d.extras.diario.secreto = nil
		escolhido = Config.craque(lista[#lista])
	end
	local normal = not escolhido
	if normal then
		local n = rng:NextNumber()
		for id, chance in Config.chancesCampo(area, sorte) do
			n -= chance
			if chance > 0 then
				escolhido = Config.craque(id)
				if n < 0 then
					break
				end
			end
		end
	end
	local craque = escolhido :: Config.Craque
	local devido = if normal then Config.pityDevido(d) else nil
	if devido and Config.Raridades[craque.raridade].ordem < Config.Raridades[devido].ordem then
		craque = Config.sortearRaridade(area, devido, rng)
	end
	Config.contarPity(d, Config.Raridades[craque.raridade].ordem)
	return craque
end

local function terminar(player: Player, d: Dados, c: Chute)
	d.chute = nil
	c.bola:Destroy()
	local aneis = if c.super then #Config.PosicaoAneis else 0 -- o superchute vale como se tivesse passado por todos
	for i, pos in if c.super then {} else Config.PosicaoAneis do
		if math.abs(Config.simularX(c.mudancas, pos * c.duracao) - c.aneis[i]) <= Config.RaioAnel then
			aneis += 1
		end
	end
	local xBola = Config.simularX(c.mudancas, c.duracao)
	local motivo = if c.super then "GOL" else Areas.julgar(c.forca, xBola, Areas.goleiroNoVoo(c.mudancas, c.duracao, c.inicio, c.duracao, c.area, c.defesa), c.alcance)
	if motivo ~= "GOL" then
		d.sequencia = Passes.aposErro(player, d.sequencia)
		d.moedas += Areas.PremioErro
		d.ocupadoAte = os.clock() + 0.6
		publicar(player)
		remotos.Evento:FireClient(player, "Resultado", { gol = false, motivo = motivo, moedas = Areas.PremioErro })
		return
	end
	if not c.super then
		local lados = d.ladosGol or {}
		table.insert(lados, xBola)
		if #lados > Areas.GolsLembrados then
			table.remove(lados, 1)
		end
		d.ladosGol = lados
	end
	d.revelando = (d.revelando or 0) + 1
	d.gols += 1
	d.sequencia += 1
	local sorte = (multSorte(d) + (if c.perfeito then 0.5 else 0) + aneis * 0.25)*(if c.evento==2 then 2 else 1)*(if c.arcoIris then Config.ArcoIrisSorte else 1)*Boosts.vezes(player,"Sorte")*Amigos.vezes(player)
	if c.evento==5 then Festival.gol(player,c.forcaEfetiva) end
	-- a distancia e a sorte da bola saem daqui, nunca do cliente
	local furo = c.furo
	local metros = Config.metros(c.forcaEfetiva, c.area, aneis, rng:NextNumber(0.9, 1.1), c.poderNoChute)
	-- O servidor fixa ápice, gravidade, tempos e fim da viagem numa única mensagem.
	local plano = if furo > 0 then ZonasVoo.planejar(metros, c.super) else nil
	local duracaoGol = Config.tempoGol(furo, plano, c.super)
	local fatorSorte = Config.fatorSorte(multSorte(d))
	local mult = Config.sorteBola(furo, metros, fatorSorte)
	local recorde = metros > d.recorde
	d.recorde = math.max(d.recorde, metros)
	-- Decide quantas cartas cabem antes do sorteio, sem gastar a garantia com a mochila cheia.
	local autoCartas, autoMoedas = Liga.autoVender(player,d) -- abre espaco antes do sorteio
	local vagas=Clube.sorteios(d,Passes.tem(player,"PasseTriplo"))
	local eclipse=vagas>0 and c.evento==4 and not d.proximo and rng:NextInteger(1,Config.ChanceEclipse)==1
	local craques: {Config.Craque} = {}
	if vagas>0 then
		craques[1]=if eclipse then Config.craque(Config.Campos[c.area][20]) :: Config.Craque else sortear(d,c.area,sorte*mult)
	end
	if vagas>1 then
		-- ninguem repete dentro do gol nem do gol anterior (Clube.variar troca por outro da mesma raridade)
		local passado, ids = d.ultimoTrio or {}, {}
		for i = 1, vagas do
			local x = craques[i] or sortear(d, c.area, sorte * mult)
			if i > 1 or not (eclipse or d.proximo) then -- o craque pedido no painel sai como foi pedido
				x = Clube.variar(x, sorte * mult, ids, passado, rng)
			end
			craques[i], ids[i] = x, x.id
		end
		d.ultimoTrio = ids
		table.sort(craques, function(a, b)
			local x, y = Config.Raridades[a.raridade].ordem, Config.Raridades[b.raridade].ordem
			return if x == y then (a.umEm or 0) > (b.umEm or 0) else x > y
		end)
	end
	local craque = craques[1]
	if eclipse then Config.contarPity(d,6) end
	local bonus = 1 + math.min(d.sequencia - 1, 10) * 0.1 + aneis * 0.25
	local _,bonusTime=Clube.bonus(d)
	bonus+=bonusTime
	local moedas = Areas.premioGol(c.area, player:GetAttribute("Poder") or 1, bonus, c.perfeito, c.dourada)
	if c.evento==6 then moedas+=150 end
	if Passes.tem(player, "PasseMoedas") then moedas *= 2 end
	moedas = math.floor(moedas * Passes.ganho(player) * Boosts.vezes(player, "Moedas") * Grupo.vezes(player) * (player:GetAttribute("EstiloMoedas") or 1))
	local cristais = Cristais.somar(d, Cristais.premioGol(c.perfeito, aneis, d.sequencia))
	d.moedas += moedas
	local trio = {}
	for i, x in craques do
		local primeiro = d.colecao[x.id] == nil
		d.colecao[x.id] = (d.colecao[x.id] or 0) + 1
		IndexServidor.marcar(d, x.id, 1) -- a tela so fica sabendo depois da revelacao (Liga.atualizar)
		trio[i] = { craque = x.id, novo = primeiro, quantidade = d.colecao[x.id] }
	end
	local novo = if craque then trio[1].novo else false
	local ordem = if craque then Config.Raridades[craque.raridade].ordem else 0
	local tempoOvo = if craque then Config.tempoOvo(ordem) else 0
	-- craque repetido pode ter a revelacao pulada: nao segura o proximo chute
	d.ocupadoAte = os.clock() + duracaoGol + (if novo then tempoOvo else 0.2)
	Extras.gol(player, d, { perfeito = c.perfeito, aneis = aneis, ordem = ordem })
	local ajusteVenda = d.extras.venda
	local _, sobraAuto = Venda.juntar(d, ajusteVenda and ajusteVenda.gastar, if ajusteVenda then ajusteVenda.r else {}, 1) -- vai sair sozinha: nao avisa mochila cheia
	remotos.Evento:FireClient(player, "Resultado", {
		gol = true, moedas = moedas, cristais = cristais, craque = if craque then craque.id else nil, novo = novo,
		cheia = Clube.usados(d.colecao)-sobraAuto>=Clube.capacidade(d),
		trio = if #trio > 1 then trio else nil,
		quantidade = if craque then trio[1].quantidade else 0, sequencia = d.sequencia, aneis = aneis,
		furo = furo, quase = c.quase, forcaEfetiva = c.forcaEfetiva, resistencia = Config.resistencia(c.area), metros = metros, plano = plano, mult = mult, fatorSorte = fatorSorte, super = c.super, recorde = recorde, umEm = if craque then craque.umEm else nil,
	})
	-- so mostra o premio depois da revelacao, para nao estragar a surpresa
	local revelacao=if craque then tempoOvo + Config.tempoSilhueta(ordem) + 1.1 + (if #craques > 1 then 2.4 else 0) else 0
	-- com cena propria, o anuncio e a colecao so mudam na tela depois dela (o craque ja esta salvo em d.colecao)
	local espera = math.max(duracaoGol + revelacao, if craque then Config.CenaCompleta[craque.id] or 0 else 0)
	task.delay(espera, function()
		if jogadores[player] ~= d then
			return
		end
		d.revelando = (d.revelando or 1) - 1
		local atual = d.equipado and Config.craque(d.equipado)
		if craque and not atual then
			d.equipado = craque.id
			player:SetAttribute("Craque", craque.id)
		end
		for _, x in craques do
			player:SetAttribute("Tem_" .. x.id, d.colecao[x.id])
		end
		local vendidas, ganho = Liga.autoVender(player, d)
		Liga.atualizar(player,d)
		publicar(player)
		if #craques == 3 then -- os tres ja estao em d.colecao desde o gol; aqui a mochila da tela acabou de receber
			remotos.Evento:FireClient(player, "Aviso", "+3 craques na mochila!")
		end
		vendidas, ganho = vendidas + autoCartas, ganho + autoMoedas
		if vendidas > 0 then
			remotos.Evento:FireClient(player, "Aviso", `Auto-venda: {vendidas} repetidos, +{ganho} moedas`)
		end
		for _, x in craques do
			if Config.Raridades[x.raridade].ordem >= 4 then
				remotos.Evento:FireAllClients("Anuncio", { nome = player.DisplayName, craque = x.id })
			end
		end
	end)
end

RunService.Heartbeat:Connect(function()
	local agora = workspace:GetServerTimeNow()
	for player, d in jogadores do
		local c = d.chute
		if c and agora >= c.inicio then
			local fim = Config.fimVoo(c.forca)
			local t = agora - c.inicio
			local p = math.min(t / c.duracao, fim)
			c.bola:PivotTo(CFrame.new(Areas.posicaoBola(p, Config.simularX(c.mudancas, p * c.duracao), c.forca, c.area)) * CFrame.Angles(-p * 30, 0, 0))
			if t >= fim * c.duracao + c.folga then
				terminar(player, d, c)
			end
		end
	end
end)

-- Bola Gigante: o servidor inteiro chuta junto.
local function rodadaGigante()
	local vidaMax = 12 + 8 * math.max(#Players:GetPlayers() - 1, 0)
	local vida = vidaMax
	local ajudou: { [Player]: number } = {}
	local bola = Modelos.bola(6.5, true)
	bola.Name = "BolaGigante"
	bola:PivotTo(CFrame.new(Config.GiganteLocal))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "CHUTAR!"
	prompt.ObjectText = `Bola Gigante {vida}/{vidaMax}`
	prompt.MaxActivationDistance = 18
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.Parent = bola.PrimaryPart
	bola.Parent = mapa
	prompt.Triggered:Connect(function(player)
		local d = jogadores[player]
		local raiz = raizDe(player)
		local agora = os.clock()
		if vida <= 0 or not d or not raiz or agora - d.ultimoGigante < 0.25 then
			return
		end
		if (raiz.Position - Config.GiganteLocal).Magnitude > 26 then
			return
		end
		d.ultimoGigante = agora
		vida -= 1
		ajudou[player] = (ajudou[player] or 0) + 1
		prompt.ObjectText = `Bola Gigante {vida}/{vidaMax}`
		remotos.Evento:FireAllClients("GiganteBatida", vida / vidaMax)
	end)
	remotos.Evento:FireAllClients("Faixa", "A BOLA GIGANTE APARECEU! Corra e chute!")
	local limite = os.clock() + Config.GiganteDuracao
	while vida > 0 and os.clock() < limite do
		task.wait(0.1)
	end
	if vida <= 0 then
		remotos.Evento:FireAllClients("GiganteQuebrou")
		for player in ajudou do
			local d = jogadores[player]
			if d then
				d.moedas += Areas.PremioGigante
				Cristais.somar(d, Cristais.BolaGigante)
				publicar(player)
				remotos.Evento:FireClient(player, "Faixa", `BOLA GIGANTE QUEBRADA! +{Areas.PremioGigante} moedas e +{Cristais.BolaGigante} cristais`)
			end
		end
	else
		remotos.Evento:FireAllClients("Faixa", "A Bola Gigante foi embora. Ela volta logo!")
	end
	bola:Destroy()
end

Extras.iniciar(jogadores, publicar, Salvar.logo)
EstilosServidor.iniciar(jogadores, publicar, Salvar.logo)
Cristais.iniciar(jogadores, publicar)
LojaAuras.iniciar(jogadores, publicar, Salvar.logo)
AmigosServidor.iniciar(jogadores, publicar, function(player, msg)
	remotos.Evento:FireClient(player, "Aviso", msg)
end)
Players.PlayerAdded:Connect(entrar)
Players.PlayerRemoving:Connect(sairDoJogo)
for _, player in Players:GetPlayers() do
	task.spawn(entrar, player)
end

pasta:GetAttributeChangedSignal("EventoId"):Connect(function()
	for player in jogadores do publicar(player) end
end)
-- Eventos ao vivo desligados. Para voltar: Festival.iniciar(jogadores,publicar,rodadaGigante) e a tela do ServerStorage.Backup_Eventos_ao_Vivo
Liga.iniciar(jogadores,publicar)
local function premiou(player, d)
	Liga.atualizar(player, d)
	publicar(player)
	Salvar.logo(player)
end
IndexServidor.iniciar(jogadores, premiou)
GrupoServidor.iniciar(jogadores, premiou)
