-- Cristais: a moeda da loja de auras. Aparece no leaderstats e e salva pelo Salvar junto com o resto do progresso.
-- COMO DAR CRISTAIS (so no servidor), de qualquer script:
--   require(game.ServerScriptService.SistemaAuras.Cristais).dar(player, 50, "por vencer a partida")
--   game.ServerScriptService.SistemaAuras.DarCristais:Fire(player, 50, "por vencer a partida")   -- igual, sem require
-- O cliente nunca consegue pedir Cristais: nao existe remoto para isso.
local Players = game:GetService("Players")
local pasta = game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura")

local Passes = require(pasta:WaitForChild("Passes"))

local Cristais = {}
-- >>> AJUSTE AQUI <<<
Cristais.TempoJogado = { minutos = 5, premio = 15 } -- a cada tantos minutos no jogo
Cristais.Gol = { base = 3, perfeito = 5, porAnel = 2, sequenciaMaxima = 5 }
Cristais.Missao = 10
Cristais.BolaGigante = 20
Cristais.Meteoro = 25
Cristais.Copa = 100
-- premios diarios: ReplicatedStorage.ChuteDeAura.Premios      codigos: ServerScriptService.ChuteDeAura.Codigos
local MAXIMO = 1e12

local jogadores, publicar

local function inteiro(n)
	return if typeof(n) == "number" and n == n and math.abs(n) < MAXIMO then math.floor(n) else 0
end

-- soma direto nos dados do jogador, para quem ja vai publicar depois. Devolve quanto entrou.
function Cristais.somar(d, quanto)
	quanto = inteiro(quanto)
	if quanto <= 0 then
		return 0
	end
	if d.jogador then -- passe de cristais em dobro e aura em uso
		quanto = math.floor(quanto * (if Passes.tem(d.jogador, "PasseCristais") then 2 else 1) * Passes.ganho(d.jogador))
	end
	d.cristais = math.min(d.cristais + quanto, MAXIMO)
	d.cristaisTotal = math.min(d.cristaisTotal + quanto, MAXIMO) -- o ranking conta o que ja ganhou, mesmo gastando
	return quanto
end

function Cristais.premioGol(perfeito, aneis, sequencia)
	local g = Cristais.Gol
	return g.base + (if perfeito then g.perfeito else 0) + aneis * g.porAnel + math.min(sequencia - 1, g.sequenciaMaxima)
end

-- da Cristais e avisa na tela. Devolve false se o progresso do jogador ainda nao carregou.
function Cristais.dar(player, quanto, motivo)
	local d = jogadores and jogadores[player]
	if not d then
		return false
	end
	local ganhou = Cristais.somar(d, quanto)
	if ganhou == 0 then
		return false
	end
	publicar(player)
	pasta.Remotos.Evento:FireClient(player, "Aviso", `+{ganhou} cristais{if motivo then " " .. tostring(motivo) else ""}!`)
	return true
end

function Cristais.gastar(d, quanto)
	if inteiro(quanto) ~= quanto or quanto < 0 or d.cristais < quanto then
		return false
	end
	d.cristais -= quanto
	return true
end

function Cristais.iniciar(lista, aoMudar)
	jogadores, publicar = lista, aoMudar
	script.Parent.DarCristais.Event:Connect(Cristais.dar)
	task.spawn(function() -- premio por tempo jogado
		local minutos = {}
		Players.PlayerRemoving:Connect(function(p) minutos[p] = nil end)
		while true do
			task.wait(60)
			for p in table.clone(jogadores) do
				if p.Parent == Players and not p:GetAttribute("ModoTeste") then
					minutos[p] = (minutos[p] or 0) + 1
					if minutos[p] >= Cristais.TempoJogado.minutos then
						minutos[p] = 0
						Cristais.dar(p, Cristais.TempoJogado.premio, `por jogar {Cristais.TempoJogado.minutos} minutos`)
					end
				end
			end
		end
	end)
end

return Cristais
