-- Guarda o progresso de cada jogador no DataStore. Os outros scripts usam so isto:
--   Salvar.carregar(player)            espera e devolve o progresso salvo (nil = saiu ou foi desconectado)
--   Salvar.registrar(player, funcao)   funcao devolve a parte que aquele script quer salvar
--   Salvar.guardarFoto, foto e soltarFoto(player)   modo teste do Painel: congela o que sera salvo
-- Uma chave por jogador, com trava: so uma sessao mexe no progresso de cada vez, para nada duplicar nem sumir.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura"):WaitForChild("Config"))

local VERSAO = 1
local INTERVALO = 120 -- segundos entre salvamentos automaticos
local TRAVA_VELHA = 300 -- trava parada ha tanto tempo e de um servidor que caiu
local TENTATIVAS = 4 -- quando o DataStore falha
local ESPERAS = 7 -- quando outro servidor ainda esta salvando (5 s cada)
local NO_STUDIO = RunService:IsStudio()
-- o Studio usa outra loja, para testes nao mexerem no progresso de verdade
local LOJA = if NO_STUDIO then "ChuteDeAura_Teste" else "ChuteDeAura"

local Salvar = {}
local sessoes = {} -- player -> { id, dados, fontes, pronto, semSalvar, ocupado, fim, proximo }
local abertas = 0 -- sessoes que ainda faltam gravar; o servidor so fecha quando chegar a zero

local loja
local function pegarLoja()
	if not loja then
		loja = DataStoreService:GetDataStore(LOJA)
	end
	return loja
end

local function chave(player)
	return "User_" .. player.UserId
end

-- numero que veio do DataStore ou do jogo: nunca negativo, infinito ou NaN
local function numero(v, padrao)
	if typeof(v) == "number" and v == v and v >= 0 and v < 1e300 then
		return v
	end
	return padrao
end

-- deixa o progresso num formato seguro, venha ele do DataStore ou do jogo
local function limpar(bruto)
	bruto = if typeof(bruto) == "table" then bruto else {}
	local colecao = {}
	if typeof(bruto.colecao) == "table" then
		for id, q in bruto.colecao do
			if typeof(id) == "string" and numero(q, 0) >= 1 then
				colecao[id] = math.floor(q)
			end
		end
	end
	return {
		versao = VERSAO,
		moedas = math.floor(numero(bruto.moedas, 0)),
		aura = math.floor(numero(bruto.aura, 0)),
		gols = math.floor(numero(bruto.gols, 0)),
		recorde = numero(bruto.recorde, 0), -- maior distancia, em metros
		sorte = math.floor(numero(bruto.sorte, 0)),
		semEpico = math.floor(numero(bruto.semEpico, 0)),
		colecao = colecao,
		equipado = if typeof(bruto.equipado) == "string" then bruto.equipado else nil,
		poder = math.max(numero(bruto.poder, Config.ForcaInicial), Config.ForcaInicial),
		area = math.max(math.floor(numero(bruto.area, 1)), 1),
		velocidade = math.floor(numero(bruto.velocidade, 0)), -- nivel do boost de correr
	}
end

-- mudar = funcao(antigo) -> novo ou nil para desistir. Devolve deuCerto, erro.
local function gravar(player, mudar)
	local espera, erro = 1, nil
	for i = 1, TENTATIVAS do
		local ok, e = pcall(function()
			pegarLoja():UpdateAsync(chave(player), function(antigo)
				local novo = mudar(antigo)
				if novo == nil then
					return nil
				end
				return novo, { player.UserId }
			end)
		end)
		if ok then
			return true, nil
		end
		erro = e
		if string.find(tostring(e), "not allowed") then
			break -- acesso desligado no Studio: insistir nao adianta
		end
		if i < TENTATIVAS then
			task.wait(espera)
			espera *= 2
		end
	end
	return false, erro
end

local function travadoPorOutro(antigo, id)
	local t = typeof(antigo) == "table" and antigo.trava
	return typeof(t) == "table" and t.sessao ~= id and os.time() - numero(t.quando, 0) < TRAVA_VELHA
end

local function abrir(player, id)
	for _ = 1, ESPERAS do
		local lido, ocupado = nil, false
		local ok, erro = gravar(player, function(antigo)
			lido, ocupado = nil, travadoPorOutro(antigo, id)
			if ocupado then
				return nil
			end
			lido = limpar(antigo)
			local novo = table.clone(lido)
			novo.trava = { sessao = id, quando = os.time() }
			return novo
		end)
		if not ok then
			return nil, erro
		end
		if not ocupado then
			return lido, nil
		end
		if player.Parent == nil then
			return nil, "saiu"
		end
		task.wait(5)
	end
	return nil, "ocupado"
end

-- junta a parte de cada script; se uma falhar, nao grava nada pela metade
local function juntar(s)
	if s.foto then -- modo teste do painel do dono: o que vale e o progresso guardado
		return limpar(s.foto)
	end
	local tudo = table.clone(s.dados)
	for _, fonte in s.fontes do
		for k, v in fonte() do
			tudo[k] = v
		end
	end
	return limpar(tudo)
end

local function salvar(player, s, sair)
	if not s.pronto or s.semSalvar then
		return
	end
	while s.ocupado do
		task.wait()
	end
	s.ocupado = true
	local ok, dados = pcall(juntar, s)
	if not ok then
		warn(`[Salvar] {player.Name}: {dados}`)
		dados = s.dados -- grava o ultimo progresso bom e solta a trava
	end
	local perdeu = false
	local gravou, erro = gravar(player, function(antigo)
		local t = typeof(antigo) == "table" and antigo.trava
		perdeu = typeof(t) ~= "table" or t.sessao ~= s.id
		if perdeu then
			return nil -- outra sessao assumiu: o progresso de la e o que vale
		end
		local novo = table.clone(dados)
		novo.trava = if sair then nil else { sessao = s.id, quando = os.time() }
		return novo
	end)
	s.ocupado = false
	if gravou and not perdeu then
		s.dados = dados
	elseif perdeu then
		s.semSalvar = true
		if not sair then
			player:Kick("Seu progresso foi aberto em outro servidor. Entre de novo!")
		end
	else
		warn(`[Salvar] nao gravou {player.Name}: {erro}`)
	end
end

function Salvar.carregar(player)
	local s = sessoes[player]
	if s then -- outro script ja pediu: espera a mesma leitura
		while not s.pronto and not s.falhou do
			task.wait()
		end
		return if s.falhou then nil else s.dados
	end
	s = { id = HttpService:GenerateGUID(false), fontes = {}, proximo = os.clock() + INTERVALO * (0.5 + math.random() * 0.5) }
	sessoes[player] = s
	abertas += 1
	local dados, erro = abrir(player, s.id)
	if not dados then
		if NO_STUDIO and erro ~= "saiu" then
			warn(`[Salvar] sem DataStore no Studio, o progresso deste teste nao sera guardado. Ligue "Enable Studio Access to API Services". ({erro})`)
			dados, s.semSalvar = limpar(nil), true
		else
			-- nunca joga com progresso zerado por cima do verdadeiro
			s.falhou = true
			sessoes[player] = nil
			abertas -= 1
			if player.Parent ~= nil then
				player:Kick(if erro == "ocupado" then "Seu progresso ainda está sendo salvo. Entre de novo em alguns minutos!" else "Não deu para carregar seu progresso. Ele está seguro! Entre de novo daqui a pouco.")
			end
			return nil
		end
	end
	s.dados = dados
	s.pronto = true
	if player.Parent == nil then -- saiu enquanto carregava
		Salvar.fechar(player)
		return nil
	end
	return dados
end

function Salvar.registrar(player, fonte)
	local s = sessoes[player]
	if s then
		table.insert(s.fontes, fonte)
	end
end

-- Modo teste do painel do dono: enquanto existe uma foto do progresso, e ela que vai para o DataStore.
function Salvar.guardarFoto(player)
	local s = sessoes[player]
	if not s or not s.pronto or s.fim then
		return false
	end
	s.foto = s.foto or juntar(s)
	return true
end
function Salvar.foto(player)
	local s = sessoes[player]
	return s and s.foto
end
function Salvar.soltarFoto(player)
	local s = sessoes[player]
	if s then
		s.foto = nil
	end
end

-- ultimo salvamento: grava e solta a trava
function Salvar.fechar(player)
	local s = sessoes[player]
	if not s or not s.pronto or s.fim then
		return
	end
	s.fim = true
	salvar(player, s, true)
	sessoes[player] = nil
	abertas -= 1
end

Players.PlayerRemoving:Connect(Salvar.fechar)
game:BindToClose(function()
	for player in table.clone(sessoes) do
		task.spawn(Salvar.fechar, player)
	end
	local limite = os.clock() + 25
	while abertas > 0 and os.clock() < limite do
		task.wait()
	end
end)

task.spawn(function()
	while true do
		task.wait(5)
		for player, s in table.clone(sessoes) do
			if s.pronto and not s.fim and os.clock() >= s.proximo then
				s.proximo = os.clock() + INTERVALO
				task.spawn(salvar, player, s, false)
			end
		end
	end
end)

return Salvar
