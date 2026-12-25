--!strict
-- Chute de Aura: o servidor decide forca, gol, sorteio, moedas e aura.
-- Nesta versao o progresso NAO e salvo quando o jogador sai.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local pasta = ReplicatedStorage:WaitForChild("ChuteDeAura")
local Config = require(pasta.Config)
local Modelos = require(pasta.Modelos)
local remotos = pasta.Remotos
local mapa = workspace:WaitForChild("ChuteDeAura")
local rng = Random.new()

type Chute = {
	forca: number, perfeito: boolean, dourada: boolean, inicio: number, duracao: number,
	aneis: { number }, mudancas: { Config.Mudanca }, folga: number, bola: Model,
}
type Dados = {
	moedas: number, aura: number, gols: number, sequencia: number, sorte: number, semEpico: number,
	colecao: { [string]: number }, equipado: string?, carregando: number?, ocupadoAte: number, chute: Chute?, ultimoGigante: number,
}
local jogadores: { [Player]: Dados } = {}

local function raizDe(player: Player): BasePart?
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hum.Health > 0 and raiz and raiz:IsA("BasePart") then
		return raiz
	end
	return nil
end

local function publicar(player: Player)
	local d = jogadores[player]
	if not d then
		return
	end
	player:SetAttribute("Moedas", d.moedas)
	player:SetAttribute("Aura", d.aura)
	player:SetAttribute("Gols", d.gols)
	player:SetAttribute("Sequencia", d.sequencia)
	player:SetAttribute("Sorte", d.sorte)
	player:SetAttribute("SemEpico", d.semEpico)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		for nome, valor in { Gols = d.gols, Aura = d.aura } do
			local v = ls:FindFirstChild(nome)
			if v and v:IsA("IntValue") then
				v.Value = valor
			end
		end
	end
end

local function entrar(player: Player)
	if jogadores[player] then
		return
	end
	jogadores[player] = {
		moedas = 0, aura = 0, gols = 0, sequencia = 0, sorte = 0, semEpico = 0,
		colecao = {}, ocupadoAte = 0, ultimoGigante = 0,
	}
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, nome in { "Gols", "Aura" } do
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
	publicar(player)
end

local function sairDoJogo(player: Player)
	local d = jogadores[player]
	if d and d.chute then
		d.chute.bola:Destroy()
	end
	jogadores[player] = nil
end

local function numeroValido(v: unknown): boolean
	return typeof(v) == "number" and v == v and math.abs(v :: number) < 1e6
end

remotos.Carregar.OnServerEvent:Connect(function(player)
	local d = jogadores[player]
	local raiz = raizDe(player)
	if not d or not raiz or d.chute or os.clock() < d.ocupadoAte then
		return
	end
	local dif = (raiz.Position - Config.LocalChute) * Vector3.new(1, 0, 1)
	if dif.Magnitude > Config.DistanciaMaxima + 3 then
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
	local longe = not raiz or ((raiz.Position - Config.LocalChute) * Vector3.new(1, 0, 1)).Magnitude > Config.DistanciaMaxima + 3
	if tempo < 0.15 or longe then
		remotos.Evento:FireClient(player, "Cancelado")
		return
	end
	local forca = Config.forca(tempo)
	local aneis = {}
	for i in Config.PosicaoAneis do
		aneis[i] = rng:NextNumber(-1, 1) * (6 + i * 3)
	end
	local dourada = rng:NextNumber() < Config.ChanceDourada
	local bola = Modelos.bola(1.6, dourada)
	bola:SetAttribute("Dono", player.UserId)
	bola:PivotTo(CFrame.new(Config.posicaoBola(0, 0, forca)))
	bola.Parent = mapa.Bolas
	local perfeito = forca >= Config.PerfeitoMin and forca <= Config.PerfeitoMax
	d.chute = {
		forca = forca, perfeito = perfeito, dourada = dourada,
		inicio = workspace:GetServerTimeNow() + Config.Preparo + math.clamp(player:GetNetworkPing(), 0, 0.4),
		duracao = Config.duracaoVoo(forca), aneis = aneis, mudancas = {}, bola = bola,
		folga = 0.15 + math.clamp(player:GetNetworkPing() * 1.5, 0, 0.5), -- espera os ultimos comandos chegarem
	}
	remotos.Evento:FireClient(player, "Chute", { forca = forca, perfeito = perfeito, dourada = dourada, aneis = aneis, inicio = (d.chute :: Chute).inicio })
end)

remotos.Direcao.OnServerEvent:Connect(function(player, direcao: unknown, quando: unknown)
	local d = jogadores[player]
	local c = d and d.chute
	if not c or not numeroValido(direcao) or not numeroValido(quando) or #c.mudancas >= 300 then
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

local function sortear(d: Dados, sorte: number): Config.Craque
	local chances = Config.chances(sorte)
	local garantido = d.semEpico + 1 >= Config.GarantiaEpico
	local total = 0
	for id, chance in chances do
		if garantido and Config.Raridades[id].ordem < 3 then
			chances[id] = 0
		else
			total += chance
		end
	end
	local n = rng:NextNumber() * total
	local escolhida = if garantido then "Epico" else "Comum"
	for _, id in Config.OrdemRaridades do
		n -= chances[id]
		if n < 0 then
			escolhida = id
			break
		end
	end
	local opcoes = {}
	for _, c in Config.Craques do
		if c.raridade == escolhida then
			table.insert(opcoes, c)
		end
	end
	d.semEpico = if Config.Raridades[escolhida].ordem >= 3 then 0 else d.semEpico + 1
	return opcoes[rng:NextInteger(1, #opcoes)]
end

local function terminar(player: Player, d: Dados, c: Chute)
	d.chute = nil
	c.bola:Destroy()
	local aneis = 0
	for i, pos in Config.PosicaoAneis do
		if math.abs(Config.simularX(c.mudancas, pos * c.duracao) - c.aneis[i]) <= Config.RaioAnel then
			aneis += 1
		end
	end
	local motivo = Config.julgar(c.forca, Config.simularX(c.mudancas, c.duracao), c.inicio + c.duracao)
	if motivo ~= "GOL" then
		d.sequencia = 0
		d.moedas += 3
		d.ocupadoAte = os.clock() + 0.6
		publicar(player)
		remotos.Evento:FireClient(player, "Resultado", { gol = false, motivo = motivo, moedas = 3 })
		return
	end
	d.gols += 1
	d.sequencia += 1
	local nivel = Config.nivelAura(d.aura)
	local sorte = 1 + (if c.perfeito then 0.5 else 0) + aneis * 0.25 + d.sorte * 0.1 + (nivel - 1) * 0.1
	local craque = sortear(d, sorte)
	local bonus = 1 + math.min(d.sequencia - 1, 10) * 0.1 + aneis * 0.25
	if d.equipado then
		local atual = Config.craque(d.equipado)
		if atual then
			bonus += Config.Raridades[atual.raridade].bonus
		end
	end
	local moedas = math.floor(15 * bonus * (if c.perfeito then 2 else 1) * (if c.dourada then 3 else 1))
	local aura = 3 + (if c.perfeito then 5 else 0) + aneis * 2 + math.min(d.sequencia - 1, 5)
	d.moedas += moedas
	d.aura += aura
	local novo = d.colecao[craque.id] == nil
	d.colecao[craque.id] = (d.colecao[craque.id] or 0) + 1
	d.ocupadoAte = os.clock() + Config.TempoRevelacao - 0.4
	remotos.Evento:FireClient(player, "Resultado", {
		gol = true, moedas = moedas, aura = aura, craque = craque.id, novo = novo,
		quantidade = d.colecao[craque.id], sequencia = d.sequencia, aneis = aneis,
		subiuAura = Config.nivelAura(d.aura) > nivel,
	})
	-- so mostra o premio depois da revelacao, para nao estragar a surpresa
	task.delay(2.1, function()
		if jogadores[player] ~= d then
			return
		end
		local atual = d.equipado and Config.craque(d.equipado)
		if not atual or Config.Raridades[craque.raridade].ordem > Config.Raridades[atual.raridade].ordem then
			d.equipado = craque.id
			player:SetAttribute("Craque", craque.id)
		end
		player:SetAttribute("Tem_" .. craque.id, d.colecao[craque.id])
		publicar(player)
		if Config.Raridades[craque.raridade].ordem >= 4 then
			remotos.Evento:FireAllClients("Anuncio", { nome = player.DisplayName, craque = craque.id })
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
			c.bola:PivotTo(CFrame.new(Config.posicaoBola(p, Config.simularX(c.mudancas, p * c.duracao), c.forca)) * CFrame.Angles(-p * 30, 0, 0))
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
				d.moedas += 100
				d.aura += 20
				publicar(player)
				remotos.Evento:FireClient(player, "Faixa", "BOLA GIGANTE QUEBRADA! +100 moedas e +20 aura")
			end
		end
	else
		remotos.Evento:FireAllClients("Faixa", "A Bola Gigante foi embora. Ela volta logo!")
	end
	bola:Destroy()
end

Players.PlayerAdded:Connect(entrar)
Players.PlayerRemoving:Connect(sairDoJogo)
for _, player in Players:GetPlayers() do
	task.spawn(entrar, player)
end

task.wait(Config.GigantePrimeira)
while true do
	rodadaGigante()
	task.wait(Config.GiganteIntervalo)
end
