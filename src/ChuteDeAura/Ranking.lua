-- Ranking do mundo todo: uma nota por jogador em dois OrderedDataStore (chave = UserId).
-- As placas perto do circulo mostram o resultado; os teloes continuam com quem esta no servidor.
-- A loja RankGols tambem pode ser ligada na lista de jogadores: Creator Hub > Leaderboards.
local DataStoreService = game:GetService("DataStoreService")
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local pasta = game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura")
local SUFIXO = if RunService:IsStudio() then "_Teste" else "" -- teste no Studio nao suja o ranking de verdade
local CAMPOS = { "Gols", "Aura" }
local LINHAS = 5
local GRAVAR, LER = 120, 90 -- segundos

local lojas = {}
for _, campo in CAMPOS do
	local ok, loja = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, "Rank" .. campo .. SUFIXO)
	if not ok then
		warn("[Ranking] sem DataStore: " .. tostring(loja))
		return
	end
	lojas[campo] = loja
end

local gravado = {} -- player -> { [campo] = ultima nota gravada }
local pendentes = 0

local function gravar(p)
	-- sem o atributo o progresso nem carregou; no modo teste do painel os numeros nao sao de verdade
	if p:GetAttribute("Gols") == nil or p:GetAttribute("ModoTeste") then
		return
	end
	local notas = gravado[p] or {}
	gravado[p] = notas
	for _, campo in CAMPOS do
		local nota = math.floor(math.clamp(p:GetAttribute(campo) or 0, 0, 2 ^ 53))
		if notas[campo] ~= nota then
			local ok = pcall(function()
				lojas[campo]:SetAsync(tostring(p.UserId), nota) -- OrderedDataStore nao aceita a lista de UserIds
			end)
			if ok then
				notas[campo] = nota
			end
		end
	end
end

local nomes = {}
local function ler(campo)
	local ok, pagina = pcall(function()
		return lojas[campo]:GetSortedAsync(false, LINHAS):GetCurrentPage()
	end)
	if not ok then
		return false
	end
	local faltam, lista = {}, {}
	for _, item in pagina do
		local id = tonumber(item.key)
		if id and not nomes[id] then
			table.insert(faltam, id)
		end
	end
	if #faltam > 0 then
		local certo, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, faltam)
		for _, info in if certo then infos else {} do
			nomes[info.Id] = info.DisplayName
		end
	end
	for _, item in pagina do
		table.insert(lista, { n = nomes[tonumber(item.key)] or "Jogador", v = item.value })
	end
	pasta:SetAttribute("Rank" .. campo, Http:JSONEncode(lista))
	return true
end

Players.PlayerRemoving:Connect(function(p)
	pendentes += 1
	gravar(p)
	gravado[p] = nil
	pendentes -= 1
end)
game:BindToClose(function()
	local limite = os.clock() + 20
	task.wait()
	while pendentes > 0 and os.clock() < limite do
		task.wait()
	end
end)

task.spawn(function()
	while true do
		task.wait(GRAVAR)
		for _, p in Players:GetPlayers() do
			gravar(p)
			task.wait(0.2)
		end
	end
end)
while true do
	for _, campo in CAMPOS do
		if not ler(campo) and RunService:IsStudio() then
			return -- acesso ao DataStore desligado no Studio
		end
	end
	task.wait(LER)
end
