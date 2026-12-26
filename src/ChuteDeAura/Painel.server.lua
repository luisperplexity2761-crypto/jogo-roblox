--!strict
-- Painel do dono: so quem criou o jogo e as contas em Donos.PAINEL mudam os proprios valores, para conferir tudo antes de lancar.
-- A partir da primeira mudanca o jogador fica em MODO TESTE: o progresso de verdade fica guardado no Salvar
-- e e ele que vai para o DataStore, ate o dono escolher "Voltar" ou "Guardar".
-- O PainelCliente (filho deste script) so e entregue ao dono.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local pasta = ReplicatedStorage:WaitForChild("ChuteDeAura")
local Config = require(pasta.Config)
local Areas = require(ReplicatedStorage:WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))
local V = require(pasta.ConfigVelocidade)
local Salvar = require(script.Parent.Salvar)
local Donos = require(script.Parent.Donos)
local ponteChute = script.Parent:WaitForChild("PontePainel") :: BindableFunction
local ponteAreas = ServerScriptService:WaitForChild("ChuteDeAuraAreas"):WaitForChild("PontePainel") :: BindableFunction
local ponteVelocidade = script.Parent:WaitForChild("PonteVelocidade") :: BindableFunction

local remoto = Instance.new("RemoteEvent")
remoto.Name = "Painel"
remoto.Parent = pasta.Remotos

-- atributo que o painel mostra -> campo salvo, limites e se aceita numero quebrado
type Limite = { campo: string, minimo: number, maximo: number, quebrado: boolean? }
local LIMITES: { [string]: Limite } = {
	Moedas = { campo = "moedas", minimo = 0, maximo = 1e15 },
	Poder = { campo = "poder", minimo = 1, maximo = 1e15, quebrado = true },
	Cristais = { campo = "cristais", minimo = 0, maximo = 1e9 },
	Gols = { campo = "gols", minimo = 0, maximo = 1e9 },
	Sequencia = { campo = "sequencia", minimo = 0, maximo = 1e6 },
	Sorte = { campo = "sorte", minimo = 0, maximo = Config.SorteMaxima },
	SemEpico = { campo = "semEpico", minimo = 0, maximo = Config.GarantiaEpico - 1 },
	Recorde = { campo = "recorde", minimo = 0, maximo = 1e15, quebrado = true },
	Velocidade = { campo = "velocidade", minimo = 0, maximo = #V.Niveis },
	AreaMax = { campo = "area", minimo = 1, maximo = #Areas.Areas },
}
local QUANTIDADE_MAXIMA = 9999 -- copias de um mesmo craque

-- as contas liberadas ficam no modulo Donos (cada uma so muda os proprios valores)

local function ehDono(player: Player): boolean
	return Donos.temPainel(player.UserId)
end

local function finito(v: unknown): boolean
	return typeof(v) == "number" and v == v and math.abs(v :: number) ~= math.huge
end

-- Entrega os valores aos tres servidores. Falha se o jogador ainda carrega ou se a bola esta no ar.
local function aplicar(player: Player, valores: { [string]: any }): boolean
	return ponteChute:Invoke(player, valores) == true and ponteAreas:Invoke(player, valores) == true and ponteVelocidade:Invoke(player, valores) == true
end

-- Mudanca de teste: guarda o progresso de verdade antes de mexer.
local function testar(player: Player, valores: { [string]: any }): (boolean, string?)
	local jaTestava = Salvar.foto(player) ~= nil
	if not Salvar.guardarFoto(player) then
		return false, "Seu progresso ainda está carregando."
	end
	if not aplicar(player, valores) then
		if not jaTestava then
			Salvar.soltarFoto(player)
		end
		return false, "Espere o chute e a revelação terminarem."
	end
	player:SetAttribute("ModoTeste", true)
	return true, nil
end

local function nadaDeCraques(): { [string]: number }
	local r = {}
	for _, c in Config.Craques do
		r[c.id] = 0
	end
	return r
end

local acoes: { [string]: (Player, unknown, unknown) -> (boolean, string?) } = {}

function acoes.Valor(player, nome, valor)
	local limite = if typeof(nome) == "string" then LIMITES[nome] else nil
	if not limite or not finito(valor) then
		return false, "Valor inválido."
	end
	local n = math.clamp(valor :: number, limite.minimo, limite.maximo)
	return testar(player, { [limite.campo] = if limite.quebrado then n else math.floor(n) })
end

function acoes.Craque(player, id, quantos)
	if typeof(id) ~= "string" or not Config.craque(id) or not finito(quantos) then
		return false, "Craque inválido."
	end
	return testar(player, { craques = { [id] = math.clamp(math.floor(quantos :: number), 0, QUANTIDADE_MAXIMA) } })
end

-- todos os craques de uma vez, ou so os de uma raridade
function acoes.Craques(player, raridade, quantos)
	if (raridade ~= nil and (typeof(raridade) ~= "string" or not Config.Raridades[raridade])) or not finito(quantos) then
		return false, "Pedido inválido."
	end
	local n = math.clamp(math.floor(quantos :: number), 0, QUANTIDADE_MAXIMA)
	local mudar = {}
	for _, c in Config.Craques do
		if raridade == nil or c.raridade == raridade then
			mudar[c.id] = n
		end
	end
	return testar(player, { craques = mudar })
end

-- o que sai em todo gol: id de um craque, uma raridade ou false para o sorteio normal
function acoes.Proximo(player, qual)
	if qual ~= false and (typeof(qual) ~= "string" or not (Config.craque(qual) or Config.Raridades[qual])) then
		return false, "Craque inválido."
	end
	local ok, erro = testar(player, { proximo = qual })
	if ok then
		player:SetAttribute("PainelProximo", if qual then qual else nil)
	end
	return ok, erro
end

function acoes.Zerar(player)
	return testar(player, {
		extras={},renascimentos=0,mochila=10,banco={},edicoes={},moedas = 0, poder = Config.ForcaInicial, cristais = 0, cristaisTotal = 0, auras = {}, auraEquipada = false, gols = 0, sequencia = 0, sorte = 0, semEpico = 0, recorde = 0, area = 1, velocidade = 0, craques = nadaDeCraques(),
	})
end

local function sairDoTeste(player: Player)
	Salvar.soltarFoto(player)
	player:SetAttribute("PainelProximo", nil)
	player:SetAttribute("ModoTeste", nil)
end

function acoes.Voltar(player)
	local foto = Salvar.foto(player)
	if not foto then
		return false, "Você já está no progresso de verdade."
	end
	local craques = nadaDeCraques()
	for id, q in foto.colecao do
		craques[id] = q
	end
	local ok = aplicar(player, {
		extras=foto.extras,mochila=foto.mochila,renascimentos=foto.renascimentos,banco=foto.banco,edicoes=foto.edicoes,moedas = foto.moedas, poder = foto.poder, cristais = foto.cristais, cristaisTotal = foto.cristaisTotal, auras = foto.auras, auraEquipada = foto.auraEquipada or false, gols = foto.gols, sequencia = 0, sorte = foto.sorte,
		semEpico = foto.semEpico, recorde = foto.recorde, area = foto.area, velocidade = foto.velocidade, craques = craques, equipado = foto.equipado or false, proximo = false,
	})
	if not ok then
		return false, "Espere o chute e a revelação terminarem."
	end
	sairDoTeste(player)
	return true, "Seu progresso de verdade voltou!"
end

function acoes.Guardar(player)
	if not Salvar.foto(player) then
		return false, "Não há nada de teste para guardar."
	end
	if not aplicar(player, { proximo = false }) then
		return false, "Espere o chute e a revelação terminarem."
	end
	sairDoTeste(player)
	return true, "Pronto: estes valores agora são o seu progresso."
end

remoto.OnServerEvent:Connect(function(player, acao: unknown, a: unknown, b: unknown)
	if not ehDono(player) then
		return
	end
	local fazer = if typeof(acao) == "string" then acoes[acao] else nil
	if fazer then
		remoto:FireClient(player, fazer(player, a, b))
	end
end)

local function entrar(player: Player)
	if not ehDono(player) then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "PainelDono"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 8
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local cliente = script.PainelCliente:Clone()
	cliente.Enabled = true
	cliente.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
end
Players.PlayerAdded:Connect(entrar)
for _, player in Players:GetPlayers() do
	task.spawn(entrar, player)
end
