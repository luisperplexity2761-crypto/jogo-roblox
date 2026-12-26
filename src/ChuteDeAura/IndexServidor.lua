-- INDEX no servidor: guarda as descobertas, entrega os premios e as badges. O cliente so pede.
local BadgeService = game:GetService("BadgeService")
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local pasta = game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura")
local I = require(pasta.Index)
local Clube = require(pasta.Clube)
local Premios = require(pasta.Premios)
local Cristais = require(script.Parent.Parent:WaitForChild("SistemaAuras"):WaitForChild("Cristais"))
local S = {}
local ultimo = {} -- player -> hora do ultimo pedido
local comBadge = {} -- player -> { [chave] = true }, ja pedidas nesta sessao

-- badge de tudo o que esta completo. Quem ja tem nao recebe outra: o Roblox ignora.
local function badges(p, d)
	if p:GetAttribute("ModoTeste") then
		return
	end
	local feitas = comBadge[p]
	if not feitas then
		feitas = {}
		comBadge[p] = feitas
	end
	for chave, id in I.Badges do
		if id > 0 and not feitas[chave] and I.completo(d.extras.index, chave) then
			feitas[chave] = true
			task.spawn(function()
				local ok, erro = pcall(BadgeService.AwardBadgeAsync, BadgeService, p.UserId, id)
				if not ok then
					warn("[Index] badge " .. chave .. ": " .. tostring(erro))
					task.wait(30)
					if p.Parent == Players then
						feitas[chave] = nil -- tenta de novo na proxima atualizacao
					end
				end
			end)
		end
	end
end

function S.publicar(p, d)
	local index = d.extras.index or I.novo()
	d.extras.index = index
	local texto = Http:JSONEncode(index)
	if p:GetAttribute("Index") ~= texto then
		p:SetAttribute("Index", texto)
	end
	badges(p, d)
end

-- primeira vez com o index: vale tudo o que o jogador tem agora
function S.entrar(p, d)
	if not d.extras.index then
		local index = I.novo()
		for id in d.colecao do
			I.marcar(index, id, Clube.melhor(d, id))
		end
		d.extras.index = index
	end
	S.publicar(p, d)
end

-- so chame para carta de gol ou de fusao, nunca de troca
function S.marcar(d, id, k)
	d.extras.index = d.extras.index or I.novo()
	return I.marcar(d.extras.index, id, k)
end

function S.iniciar(jogadores, aoMudar)
	local remoto = Instance.new("RemoteEvent")
	remoto.Name = "Index"
	remoto.Parent = pasta.Remotos
	remoto.OnServerEvent:Connect(function(p, chave)
		local d = jogadores[p]
		local agora = os.clock()
		if not d or typeof(chave) ~= "string" or not I.Chaves[chave] or agora - (ultimo[p] or -10) < 0.4 then
			return
		end
		ultimo[p] = agora
		local function avisar(msg)
			pasta.Remotos.Evento:FireClient(p, "Aviso", msg)
		end
		if p:GetAttribute("ModoTeste") then
			avisar("Saia do modo de teste para pegar prêmios.")
			return
		elseif d.negociando then
			avisar("Conclua ou cancele a troca primeiro.")
			return
		end
		local index = d.extras.index
		if not index or I.pegou(index, chave) or not I.completo(index, chave) then
			return
		end
		index.p[chave] = true
		local moedas, cristais, craque, k = I.premio(chave)
		moedas = Premios.moedas(moedas, p:GetAttribute("AreaMax") or 1)
		d.moedas += moedas
		cristais = Cristais.somar(d, cristais)
		if craque then
			Clube.mudar(d, craque, k, 1)
			p:SetAttribute("Tem_" .. craque, d.colecao[craque])
		end
		aoMudar(p, d)
		remoto:FireClient(p, { chave = chave, moedas = moedas, cristais = cristais, craque = craque, k = k })
		if craque then
			pasta.Remotos.Evento:FireAllClients("Anuncio", { nome = p.DisplayName, craque = craque })
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		ultimo[p], comBadge[p] = nil, nil
	end)
end

return S
