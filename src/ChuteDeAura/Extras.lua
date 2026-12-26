-- Premio diario, missoes, codigos, chuteira, ajustes salvos e game passes.
-- O cliente so pede. Tudo e conferido aqui e guardado em d.extras, que o Salvar grava junto com o resto.
local Http = game:GetService("HttpService")
local Marketplace = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RunService = game:GetService("RunService")
local pasta = game:GetService("ReplicatedStorage").ChuteDeAura
local Config = require(pasta.Config)
local P = require(pasta.Premios)
local Passes = require(pasta.Passes)
local Boosts = require(pasta.Boosts)
local Compras = require(script.Parent.Compras)
local Codigos = require(script.Parent.Codigos)
local Cristais = require(script.Parent.Parent:WaitForChild("SistemaAuras"):WaitForChild("Cristais"))

local Extras = {}
local jogadores, publicar, salvarLogo
local ultimo = {} -- player -> { [acao] = hora }
local REPETICOES_GUIA = 3

local function avisar(p, msg)
	pasta.Remotos.Evento:FireClient(p, "Aviso", msg)
end

local function hoje()
	return P.dia(os.time())
end

-- missoes novas quando vira o dia
local function renovar(d)
	local dia = hoje()
	if d.extras.missoes.dia ~= dia then
		d.extras.missoes = { dia = dia, p = {}, pegas = {} }
	end
end

function Extras.publicar(p, d)
	local e = d.extras
	renovar(d)
	p:SetAttribute("PremioDia", e.diario.dia)
	p:SetAttribute("PremioSerie", e.diario.serie)
	p:SetAttribute("Missoes", Http:JSONEncode(e.missoes))
	p:SetAttribute("Chuteira", e.chuteira)
	p:SetAttribute("SemConvites", e.ajustes.semConvites == true)
	p:SetAttribute("GuiaFeito", e.guia)
	for _, passe in Passes.Lista do
		if passe.alternar then
			p:SetAttribute(passe.atributo .. "Off", if e.desligados and e.desligados[passe.atributo] then true else nil)
		end
	end
end

-- soma no que o jogador fez hoje; so conta o que esta na lista do dia
function Extras.contar(p, d, id, quanto)
	if quanto <= 0 or p:GetAttribute("ModoTeste") then
		return
	end
	renovar(d)
	local m, missao = d.extras.missoes, P.Missoes[id]
	local antes = m.p[id] or 0
	if antes >= missao.alvo or not table.find(P.missoesDoDia(m.dia), id) then
		return
	end
	local depois = math.min(if missao.maior then math.max(antes, quanto) else antes + quanto, missao.alvo)
	if depois == antes then
		return
	end
	m.p[id] = depois
	p:SetAttribute("Missoes", Http:JSONEncode(m))
	if depois >= missao.alvo then
		avisar(p, "Missão completa! Pegue o prêmio em Prêmios.")
	end
end

-- o guia do comeco acaba com o primeiro gol e algumas repeticoes na cadeira
local function conferirGuia(p, d)
	if not d.extras.guia and d.gols >= 1 and (p:GetAttribute("CadeiraRep") or 0) >= REPETICOES_GUIA then
		d.extras.guia = true
		p:SetAttribute("GuiaFeito", true)
	end
end

function Extras.gol(p, d, info)
	Extras.contar(p, d, "gols", 1)
	Extras.contar(p, d, "perfeitos", if info.perfeito then 1 else 0)
	Extras.contar(p, d, "aneis", info.aneis)
	Extras.contar(p, d, "raros", if info.ordem >= 2 then 1 else 0)
	Extras.contar(p, d, "sequencia", d.sequencia)
	conferirGuia(p, d)
end

-- GAME PASSES --------------------------------------------------------
-- pergunta ao Roblox; devolve nil se ele nao respondeu
local function possui(p, id)
	local ok, r = pcall(Marketplace.GetPassOwnershipAsync, Marketplace, p, id)
	if ok then
		return r.Active == true
	end
	return nil
end

local function entregar(p, passe)
	p:SetAttribute(passe.atributo, true)
	if passe.pacote then
		for _, outro in Passes.Lista do
			if not outro.foraDoPacote then
				p:SetAttribute(outro.atributo, true)
			end
		end
	end
	publicar(p)
end

local function conferirPasses(p)
	for _, passe in Passes.Lista do
		if passe.id > 0 then
			task.spawn(function()
				for tentativa = 1, 4 do
					local tem = possui(p, passe.id)
					if p.Parent ~= Players then
						return
					elseif tem then
						entregar(p, passe)
					end
					if tem ~= nil then
						return
					end
					task.wait(tentativa * 2)
				end
			end)
		end
	end
end

-- acabou de comprar (ou, no Studio, de testar): a aura de Robux ja entra em uso
local function estrear(p, passe)
	entregar(p, passe)
	local d = jogadores[p]
	if d and passe.atributo == "PasseAura" then
		d.auraEquipada = "suprema"
		publicar(p)
		salvarLogo(p)
	end
	avisar(p, passe.nome .. " ativado. Obrigado!")
end

-- O aviso de compra passa pelo aparelho do jogador e pode ser falso: so vale o que o Roblox confirmar.
local function comprou(p, passe)
	for tentativa = 1, 6 do
		if possui(p, passe.id) then
			estrear(p, passe)
			return
		end
		task.wait(tentativa)
		if p.Parent ~= Players then
			return
		end
	end
end

-- quem ja tem liga e desliga; no Studio, passe ainda sem numero entra de graca para testar
local function mexerNoPasse(p, d, atributo)
	local passe = if typeof(atributo) == "string" then Passes.achar(atributo) else nil
	if not passe then
		return
	elseif not Passes.tem(p, passe.atributo) then
		if passe.id == 0 and RunService:IsStudio() then
			estrear(p, passe)
		end
	elseif passe.alternar then
		local desligados = d.extras.desligados or {}
		desligados[passe.atributo] = if desligados[passe.atributo] then nil else true
		d.extras.desligados = desligados
	end
end

-- BOOSTS da tela de treino: fica valendo o maior nivel comprado
local function entregarBoost(p, tipo, nivel)
	if nivel.vezes > (p:GetAttribute(tipo.atributo) or 1) then
		p:SetAttribute(tipo.atributo, nivel.vezes)
		publicar(p)
	end
end
local function estrearBoost(p, tipo, nivel)
	entregarBoost(p, tipo, nivel)
	avisar(p, `Boost {tipo.nome} x{nivel.vezes} ativado. Obrigado!`)
end
-- passes antigos dos boosts, vendidos por pouco tempo: do maior nivel para o menor. As compras de agora ficam no modulo Compras
local function conferirBoosts(p)
	if game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId then
		return -- o Roblox da ao dono do jogo todos os passes que ele cria: sem isto ele nunca conseguiria testar a compra
	end
	for _, tipo in Boosts.Tipos do
		task.spawn(function()
			for _, nivel in Boosts.passesDe(tipo) do
				if nivel.passe then
					local tem = nil
					for tentativa = 1, 4 do
						tem = possui(p, nivel.passe)
						if p.Parent ~= Players then
							return
						elseif tem ~= nil then
							break
						end
						task.wait(tentativa * 2)
					end
					if tem then
						entregarBoost(p, tipo, nivel)
						return
					end
				end
			end
		end)
	end
end
-- so no Studio: nivel ainda sem numero entra de graca, na ordem, para testar
local function testarBoost(p, id, direto)
	local tipo = if typeof(id) == "string" then Boosts.achar(id) else nil
	local nivel = tipo and Boosts.proximo(p, tipo)
	if nivel and direto then
		nivel = tipo.direto
	end
	if nivel and nivel.id == 0 and RunService:IsStudio() then
		estrearBoost(p, tipo, nivel)
	end
end

-- alguns paises proibem vender sorte: na duvida, trata como proibido
local function conferirRegras(p)
	for tentativa = 1, 3 do
		local ok, regras = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, p)
		if ok then
			p:SetAttribute("SorteLiberada", regras.ArePaidRandomItemsRestricted == false)
			return
		end
		task.wait(tentativa * 2)
	end
end

function Extras.entrar(p, d)
	if d.gols >= 3 then
		d.extras.guia = true -- quem ja joga nao precisa do guia
	end
	Extras.publicar(p, d)
	p:SetAttribute("Ajustes", Http:JSONEncode(d.extras.ajustes))
	p:GetAttributeChangedSignal("CadeiraRep"):Connect(function()
		if jogadores[p] == d then
			Extras.contar(p, d, "treinos", 1)
			conferirGuia(p, d)
		end
	end)
	task.spawn(conferirPasses, p)
	conferirBoosts(p)
	task.spawn(function()
		if Compras.carregar(p) and jogadores[p] == d then
			publicar(p)
		end
	end)
	task.spawn(conferirRegras, p)
end

local function pagar(p, d, base, cristais)
	local vezes = if Passes.tem(p, "PassePremios") then 2 else 1
	local moedas = P.moedas(base, p:GetAttribute("AreaMax") or 1) * vezes
	d.moedas += moedas
	return moedas, Cristais.somar(d, cristais * vezes)
end

local acoes = {}
function acoes.Diario(p, d)
	local e = d.extras.diario
	local serie = P.proximaSerie(e.dia, e.serie, hoje())
	if not serie then
		return "Você já pegou o prêmio de hoje. Volte amanhã!"
	end
	local premio = P.Dias[serie]
	e.dia, e.serie = hoje(), serie
	local moedas, cristais = pagar(p, d, premio.moedas, premio.cristais)
	if premio.garantia then
		e.secreto = true -- fica salvo; o Servidor gasta no proximo gol
	end
	return `Dia {serie}: +{moedas} moedas e +{cristais} cristais!` .. (if premio.garantia then " Próximo gol: Secreto garantido!" else "")
end

function acoes.Missao(p, d, id)
	renovar(d)
	local m = d.extras.missoes
	local missao = if typeof(id) == "string" then P.Missoes[id] else nil
	if not missao or m.pegas[id] or (m.p[id] or 0) < missao.alvo or not table.find(P.missoesDoDia(m.dia), id) then
		return nil
	end
	m.pegas[id] = true
	local moedas, cristais = pagar(p, d, missao.moedas, Cristais.Missao)
	return `Missão completa: +{moedas} moedas e +{cristais} cristais!`
end

function acoes.Codigo(p, d, texto)
	if typeof(texto) ~= "string" or #texto > 60 then
		return nil
	end
	local codigo = string.upper((string.gsub(texto, "%s", "")))
	local premio = Codigos[codigo]
	if not premio then
		return "Código inválido."
	elseif d.extras.codigos[codigo] then
		return "Você já usou esse código."
	end
	d.extras.codigos[codigo] = true
	local moedas, cristais = pagar(p, d, premio.moedas, premio.cristais)
	return `Código aceito: +{moedas} moedas e +{cristais} cristais!`
end

local INTERVALO = { Diario = 0.5, Missao = 0.3, Codigo = 1.5, Chuteira = 0.15, Ajustes = 0.8, Passe = 0.3, Boost = 0.3, BoostDireto = 0.3 }

function Extras.iniciar(lista, aoMudar, adiantarSalvar)
	jogadores, publicar, salvarLogo = lista, aoMudar, adiantarSalvar
	local remoto = Instance.new("RemoteEvent")
	remoto.Name = "Extras"
	remoto.Parent = pasta.Remotos
	remoto.OnServerEvent:Connect(function(p, acao, valor)
		local d = jogadores[p]
		local intervalo = if typeof(acao) == "string" then INTERVALO[acao] else nil
		if not d or not intervalo then
			return
		end
		local horas = ultimo[p] or {}
		ultimo[p] = horas
		if os.clock() - (horas[acao] or -10) < intervalo then
			return
		end
		horas[acao] = os.clock()
		if acao == "Ajustes" then
			d.extras.ajustes = P.limparAjustes(valor)
			p:SetAttribute("SemConvites", d.extras.ajustes.semConvites == true)
			return
		elseif acao == "Passe" then
			mexerNoPasse(p, d, valor)
		elseif acao == "Boost" or acao == "BoostDireto" then
			testarBoost(p, valor, acao == "BoostDireto")
		elseif acao == "Chuteira" then
			local nivel = d.extras.chuteira
			local custo = Config.custoChuteira(nivel)
			if nivel >= Config.ChuteiraMaxima then
				return
			elseif d.moedas < custo then
				avisar(p, `Faltam {custo - d.moedas} moedas para melhorar a chuteira`)
				return
			end
			d.moedas -= custo
			d.extras.chuteira = nivel + 1
			avisar(p, `Chuteira nível {nivel + 1}: treino x{string.format("%.1f", Config.treinoChuteira(nivel + 1))}!`)
		else
			-- no modo teste do painel o premio cairia no progresso errado
			if p:GetAttribute("ModoTeste") then
				avisar(p, "Saia do modo de teste para pegar prêmios.")
				return
			end
			local msg = acoes[acao](p, d, valor)
			if msg then
				avisar(p, msg)
			end
		end
		Extras.publicar(p, d)
		publicar(p)
	end)
	Compras.aoEntregar = estrearBoost
	local conferindo = {}
	Marketplace.PromptGamePassPurchaseFinished:Connect(function(p, id, disseQueComprou)
		for _, passe in Passes.Lista do
			local chave = `{p.UserId}/{passe.atributo}`
			if disseQueComprou and passe.id > 0 and passe.id == id and not Passes.tem(p, passe.atributo) and not conferindo[chave] then
				conferindo[chave] = true
				comprou(p, passe)
				conferindo[chave] = nil
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		ultimo[p] = nil
	end)
	task.spawn(function() -- virou o dia com gente jogando
		local dia = hoje()
		while true do
			task.wait(20)
			if hoje() ~= dia then
				dia = hoje()
				for p, d in jogadores do
					Extras.publicar(p, d)
				end
			end
		end
	end)
end

return Extras
