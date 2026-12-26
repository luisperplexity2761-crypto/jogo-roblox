-- RANKING DO MUNDO TODO: forca e dinheiro. Junta os jogadores de todos os servidores.
-- Cada ranking e um OrderedDataStore (chave = UserId, valor = nota inteira):
--   RankForca    = a MAIOR forca que a pessoa ja teve (renascer zera a forca, mas nao tira do ranking)
--   RankDinheiro = as moedas que ela tem AGORA (gastou, desce)
-- Este script grava as notas, le os primeiros do mundo e escreve a lista no atributo "Rank<campo>" da pasta ChuteDeAura.
-- Quem desenha as tabelas e o ArenaVida. Quem esta neste servidor aparece com o numero na hora, sem esperar a leitura.
-- No Studio: le o ranking de verdade, mas NUNCA grava nele.
-- Aba "Global" da lista de jogadores: registrar RankForca em Creator Hub > Leaderboards.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local pasta = game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura")
local Donos = require(script.Parent:WaitForChild("Donos")) -- a equipe muda os proprios numeros: fica fora de tudo aqui
local ESTUDIO = RunService:IsStudio()
-- >>> AJUSTE AQUI <<<
local LINHAS = 10 -- quantos vao para as tabelas (elas mostram 3 e 5)
local LIDOS = 25 -- quantos se le do mundo: sobra gente para quando alguem do topo gasta e desce
local GRAVAR, LER, MOSTRAR = 60, 60, 3 -- segundos
local MAXIMO = 9e15 -- maior inteiro que se guarda sem perder conta

local RANKINGS = {
	{ campo = "Forca", atributo = "Poder", recorde = true },
	{ campo = "Dinheiro", atributo = "Moedas", recorde = false },
}

for _, r in RANKINGS do
	r.mundo = {} -- [UserId] = nota, dos primeiros do mundo
	r.gravadas = {} -- [player] = ultima nota que foi para o DataStore
	r.leu = false -- ja conseguiu falar com o DataStore?
	local ok, loja = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, "Rank" .. r.campo)
	if ok then
		r.loja = loja
	else
		warn(`[Ranking] sem DataStore para {r.campo}: {loja}`)
	end
end

-- nota do jogador agora; nil = e da equipe, progresso ainda nao carregou, ou modo teste do painel (numeros de mentira)
local function notaDe(p, r)
	local v = p:GetAttribute(r.atributo)
	if Donos.foraDoTop(p.UserId) or typeof(v) ~= "number" or v ~= v or p:GetAttribute("ModoTeste") then
		return nil
	end
	return math.floor(math.clamp(v, 0, MAXIMO))
end

-- GRAVAR -------------------------------------------------------------
local function gravarNota(r, id, nota)
	if r.recorde then
		return r.loja:UpdateAsync(tostring(id), function(antiga)
			return math.max(tonumber(antiga) or 0, nota)
		end)
	end
	r.loja:SetAsync(tostring(id), nota)
	return nota
end

local function gravar(p, tentativas)
	for _, r in RANKINGS do
		local nota = notaDe(p, r)
		local antes = r.gravadas[p]
		if not nota or not r.loja or ESTUDIO or nota == antes or (r.recorde and antes and nota < antes) then
			continue
		end
		for i = 1, tentativas do
			local ok, valeu = pcall(gravarNota, r, p.UserId, nota)
			if ok then
				if p.Parent == Players then
					r.gravadas[p] = valeu
				end
				r.mundo[p.UserId] = valeu
				break
			elseif i == tentativas then
				warn(`[Ranking] nao gravou {r.campo} de {p.Name}: {valeu}`)
			else
				task.wait(i)
			end
		end
	end
end

-- LER ----------------------------------------------------------------
local function ler(r)
	if not r.loja then
		return
	end
	local ok, pagina = pcall(function()
		return r.loja:GetSortedAsync(false, LIDOS):GetCurrentPage()
	end)
	if not ok then
		warn(`[Ranking] nao leu {r.campo}: {pagina}`)
		return -- fica a ultima lista boa
	end
	local mundo = {}
	for _, item in pagina do
		local id = tonumber(item.key)
		if id and not Donos.foraDoTop(id) then -- notas antigas da equipe continuam guardadas, mas nao aparecem
			mundo[id] = item.value
		end
	end
	r.mundo, r.leu = mundo, true
end

-- MOSTRAR ------------------------------------------------------------
local nomes, tentouNome = {}, {}
local function buscarNomes(ids)
	local faltam = {}
	for _, id in ids do
		if not nomes[id] and os.clock() - (tentouNome[id] or -60) >= 60 then
			tentouNome[id] = os.clock()
			table.insert(faltam, id)
		end
	end
	if #faltam == 0 then
		return
	end
	local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, faltam)
	for _, info in if ok then infos else {} do
		nomes[info.Id] = info.DisplayName
	end
end

local function mostrar(r)
	local notas = table.clone(r.mundo)
	for _, p in Players:GetPlayers() do
		local nota = notaDe(p, r)
		if nota then
			notas[p.UserId] = if r.recorde then math.max(notas[p.UserId] or 0, nota) else nota
			nomes[p.UserId] = p.DisplayName
		end
	end
	local lista = {}
	for id, nota in notas do
		if nota > 0 then
			table.insert(lista, { id = id, v = nota })
		end
	end
	table.sort(lista, function(a, b)
		return if a.v == b.v then a.id < b.id else a.v > b.v
	end)
	local ids = {}
	for i = 1, math.min(LINHAS, #lista) do
		ids[i] = lista[i].id
	end
	buscarNomes(ids)
	local saida = {}
	for i, id in ids do
		saida[i] = { n = nomes[id] or "Jogador", v = lista[i].v }
	end
	-- mundo = false: o DataStore ainda nao respondeu, so tem gente deste servidor
	pasta:SetAttribute("Rank" .. r.campo, HttpService:JSONEncode({ mundo = r.leu, lista = saida }))
end

-- LIGAR --------------------------------------------------------------
local saindo = 0
Players.PlayerRemoving:Connect(function(p)
	saindo += 1
	gravar(p, 3)
	for _, r in RANKINGS do
		r.gravadas[p] = nil
	end
	saindo -= 1
end)
game:BindToClose(function()
	local limite = os.clock() + 25
	task.wait(1)
	while saindo > 0 and os.clock() < limite do
		task.wait(0.1)
	end
end)

task.spawn(function() -- grava quem acabou de carregar logo, e os outros de minuto em minuto
	local proxima = {}
	while true do
		task.wait(2)
		for p in proxima do
			if p.Parent ~= Players then
				proxima[p] = nil
			end
		end
		for _, p in Players:GetPlayers() do
			if os.clock() >= (proxima[p] or 0) and notaDe(p, RANKINGS[1]) and notaDe(p, RANKINGS[2]) then
				proxima[p] = os.clock() + GRAVAR
				gravar(p, 1)
			end
		end
	end
end)
task.spawn(function()
	while true do
		for _, r in RANKINGS do
			ler(r)
		end
		task.wait(LER)
	end
end)
while true do
	for _, r in RANKINGS do
		local ok, erro = pcall(mostrar, r)
		if not ok then
			warn("[Ranking] " .. tostring(erro))
		end
	end
	task.wait(MOSTRAR)
end
