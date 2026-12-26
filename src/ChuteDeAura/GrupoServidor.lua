-- Confere quem esta no grupo do Roblox e entrega o bau, uma vez por jogador. O cliente so pede: quem decide e o servidor.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local pasta = game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura")
local Grupo = require(pasta.Grupo)
local Clube = require(pasta.Clube)
local Premios = require(pasta.Premios)
local Cristais = require(script.Parent.Parent:WaitForChild("SistemaAuras"):WaitForChild("Cristais"))
local S = {}
local ocupado = {} -- player -> true enquanto um pedido dele e conferido
local ultimo = {} -- player -> hora do ultimo pedido

-- nil = o Roblox nao respondeu
local function noGrupo(p): boolean?
	local ok, r = pcall(p.IsInGroupAsync, p, Grupo.ID)
	return if ok then r == true else nil
end
-- A resposta de cima pode ficar ate 60 s guardada; esta lista vem sempre atualizada.
local function entrouAgora(p): boolean
	local ok, lista = pcall(GroupService.GetGroupsAsync, GroupService, p.UserId)
	for _, g in if ok then lista else {} do
		if g.Id == Grupo.ID then
			return true
		end
	end
	return false
end

-- entrega o bau. Devolve moedas e cristais, ou nil se ja tinha pegado
function S.entregar(p, d): (number?, number?)
	if d.extras.grupo then
		return nil
	end
	d.extras.grupo = true
	local moedas = Premios.moedas(Grupo.Bau.moedas, p:GetAttribute("AreaMax") or 1)
	d.moedas += moedas
	local cristais = Cristais.somar(d, Grupo.Bau.cristais)
	Clube.mudar(d, Grupo.Bau.craque, 1, 1)
	p:SetAttribute("Tem_" .. Grupo.Bau.craque, d.colecao[Grupo.Bau.craque])
	return moedas, cristais
end

-- chamado quando o progresso do jogador carregou
function S.entrar(p)
	task.spawn(function()
		for tentativa = 1, 4 do
			local sim = noGrupo(p)
			if p.Parent ~= Players then
				return
			elseif sim ~= nil then
				if sim then
					p:SetAttribute("NoGrupo", true)
				end
				return
			end
			task.wait(tentativa * 3)
		end
	end)
end

function S.iniciar(jogadores, aoMudar)
	local remoto = Instance.new("RemoteEvent")
	remoto.Name = "Grupo"
	remoto.Parent = pasta.Remotos
	local function perto(p): boolean
		local bau = workspace.ChuteDeAura:FindFirstChild("BauGrupo")
		local raiz = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		return bau ~= nil and raiz ~= nil and (raiz.Position - bau:GetPivot().Position).Magnitude <= Grupo.Distancia
	end
	local function atender(p)
		local function avisar(msg)
			pasta.Remotos.Evento:FireClient(p, "Aviso", msg)
		end
		if not p:GetAttribute("NoGrupo") then
			local sim = false
			for tentativa = 1, 5 do -- acabou de entrar: o Roblox pode demorar um pouco para contar
				sim = entrouAgora(p)
				if sim or p.Parent ~= Players then
					break
				end
				task.wait(tentativa * 2)
			end
			if p.Parent ~= Players then
				return
			elseif not sim then
				avisar("O Roblox ainda não confirmou sua entrada no grupo. Tente de novo em 1 minuto.")
				return
			end
			p:SetAttribute("NoGrupo", true)
		end
		local d = jogadores[p]
		if not d or d.extras.grupo then
			return
		elseif p:GetAttribute("ModoTeste") then
			avisar("Saia do modo de teste para pegar prêmios.")
			return
		elseif d.negociando then
			avisar("Conclua ou cancele a troca primeiro.")
			return
		end
		local moedas, cristais = S.entregar(p, d)
		aoMudar(p, d)
		remoto:FireClient(p)
		avisar(`Baú do grupo: +{moedas} moedas, +{cristais} cristais e um craque exclusivo!`)
	end
	remoto.OnServerEvent:Connect(function(p)
		local agora = os.clock()
		if ocupado[p] or not jogadores[p] or agora - (ultimo[p] or -10) < 1 or not perto(p) then
			return
		end
		ocupado[p], ultimo[p] = true, agora
		local ok, erro = pcall(atender, p)
		if not ok then
			warn("[Grupo] " .. tostring(erro))
		end
		ocupado[p] = nil
		if p.Parent ~= Players then
			ultimo[p] = nil
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		ultimo[p] = nil
	end)
end

return S
