--!strict
-- Boost de velocidade: o servidor cobra as moedas, guarda o nivel e aplica no personagem.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local pasta = ReplicatedStorage:WaitForChild("ChuteDeAura")
local V = require(pasta.ConfigVelocidade)
local Salvar = require(script.Parent.Salvar)
local remotos = pasta.Remotos
local ponteMoedas = script.Parent:WaitForChild("PonteMoedas") :: BindableFunction

local niveis: { [Player]: number } = {} -- so entra aqui depois que o progresso carregou
local entrou: { [Player]: boolean } = {}
local ultimaCompra: { [Player]: number } = {}

local remoto = Instance.new("RemoteEvent")
remoto.Name = "ComprarVelocidade"
remoto.Parent = remotos

local function aplicar(player: Player)
	local nivel = niveis[player]
	if not nivel then
		return
	end
	player:SetAttribute("Velocidade", nivel)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = V.final(player, nivel)
	end
end

local function entrar(player: Player)
	if entrou[player] then
		return
	end
	entrou[player] = true
	for _, nome in { "PasseVelocidade" } do
		player:GetAttributeChangedSignal(nome):Connect(function() aplicar(player) end)
		player:GetAttributeChangedSignal(nome .. "Off"):Connect(function() aplicar(player) end)
	end
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("Humanoid", 10)
		aplicar(player)
	end)
	local salvo = Salvar.carregar(player)
	if not salvo then
		return
	end
	niveis[player] = math.min(salvo.velocidade, #V.Niveis)
	Salvar.registrar(player, function()
		return { velocidade = niveis[player] }
	end)
	aplicar(player)
end

remoto.OnServerEvent:Connect(function(player)
	local nivel = niveis[player]
	local proximo = nivel and V.Niveis[nivel + 1]
	if not nivel or not proximo or os.clock() - (ultimaCompra[player] or 0) < 0.3 then
		return
	end
	ultimaCompra[player] = os.clock()
	if ponteMoedas:Invoke(player, -proximo.preco) ~= true then
		remotos.Evento:FireClient(player, "Aviso", `Faltam {math.max(proximo.preco - (player:GetAttribute("Moedas") or 0), 1)} moedas para correr mais rápido`)
		return
	end
	niveis[player] = nivel + 1
	aplicar(player)
	remotos.Evento:FireClient(player, "Aviso", `Velocidade nível {nivel + 1}: {proximo.velocidade}!`)
end)

-- Ponte do Painel do dono, que ja conferiu quem pediu e os limites.
local pontePainel = Instance.new("BindableFunction")
pontePainel.Name = "PonteVelocidade"
pontePainel.OnInvoke = function(player: Player, v: { [string]: any }): boolean
	if not niveis[player] then
		return false
	end
	niveis[player] = v.velocidade or niveis[player]
	aplicar(player)
	return true
end
pontePainel.Parent = script.Parent

Players.PlayerAdded:Connect(entrar)
Players.PlayerRemoving:Connect(function(player)
	entrou[player], ultimaCompra[player] = nil, nil
	-- o nivel sai da memoria so depois do ultimo salvamento
	task.delay(60, function()
		if player.Parent == nil then
			niveis[player] = nil
		end
	end)
end)
for _, player in Players:GetPlayers() do
	task.spawn(entrar, player)
end
