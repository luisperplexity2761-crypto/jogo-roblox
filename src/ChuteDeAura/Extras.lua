-- Premio diario, missoes, codigos, chuteira, ajustes salvos e game passes.
-- O cliente so pede. Tudo e conferido aqui e guardado em d.extras, que o Salvar grava junto com o resto.
local Http = game:GetService("HttpService")
local Marketplace = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local pasta = game:GetService("ReplicatedStorage").ChuteDeAura
local Config = require(pasta.Config)
local P = require(pasta.Premios)
local Passes = require(pasta.Passes)
local Codigos = require(script.Parent.Codigos)

local Extras = {}
local jogadores, publicar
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

local function conferirPasses(p)
	for _, passe in Passes do
		if passe.id > 0 then
			for tentativa = 1, 3 do
				local ok, tem = pcall(Marketplace.UserOwnsGamePassAsync, Marketplace, p.UserId, passe.id)
				if ok then
					if tem then
						p:SetAttribute(passe.atributo, true)
					end
					break
				end
				task.wait(tentativa * 2)
			end
		end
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
end

local function pagar(p, d, base, aura)
	local moedas = P.moedas(base, p:GetAttribute("AreaMax") or 1)
	d.moedas += moedas
	d.aura += aura
	return moedas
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
	local moedas = pagar(p, d, premio.moedas, premio.aura)
	if premio.garantia then
		d.semEpico = Config.GarantiaEpico - 1
	end
	return `Dia {serie}: +{moedas} moedas e +{premio.aura} de aura!` .. (if premio.garantia then " Próximo gol: Épico ou melhor!" else "")
end

function acoes.Missao(p, d, id)
	renovar(d)
	local m = d.extras.missoes
	local missao = if typeof(id) == "string" then P.Missoes[id] else nil
	if not missao or m.pegas[id] or (m.p[id] or 0) < missao.alvo or not table.find(P.missoesDoDia(m.dia), id) then
		return nil
	end
	m.pegas[id] = true
	return `Missão completa: +{pagar(p, d, missao.moedas, 10)} moedas e +10 de aura!`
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
	return `Código aceito: +{pagar(p, d, premio.moedas, premio.aura)} moedas e +{premio.aura} de aura!`
end

local INTERVALO = { Diario = 0.5, Missao = 0.3, Codigo = 1.5, Chuteira = 0.15, Ajustes = 0.8 }

function Extras.iniciar(lista, aoMudar)
	jogadores, publicar = lista, aoMudar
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
	Marketplace.PromptGamePassPurchaseFinished:Connect(function(p, id, comprou)
		for _, passe in Passes do
			if comprou and passe.id > 0 and passe.id == id then
				p:SetAttribute(passe.atributo, true)
				avisar(p, passe.nome .. " ativado. Obrigado!")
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
