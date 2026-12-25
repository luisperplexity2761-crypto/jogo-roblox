--!strict
-- Cadeira extensora: quem senta, o ritmo das repeticoes e o poder ganho sao decididos aqui.
-- Cada cadeira conta tudo por atributos (Dono, Carga, Rep) para todos verem a perna e o peso.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local pasta = ReplicatedStorage:WaitForChild("ChuteDeAuraAreas")
local Areas = require(pasta.ConfigAreas)
local C = require(pasta.ConfigCadeiras)
local remoto = pasta.Remotos:WaitForChild("Cadeira") :: RemoteEvent
local ponte = script.Parent:WaitForChild("PontePoder") :: BindableFunction

type Cadeira = { modelo: Model, assento: Seat, campo: number, dono: Player?, inicio: number, perfeito: boolean, prompt: ProximityPrompt? }
local cadeiras: { [Model]: Cadeira } = {}
local sentado: { [Player]: Cadeira } = {}
local ultimoPedido: { [Player]: number } = {}

local function humanoide(player: Player): (Humanoid?, Model?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		return hum, char
	end
	return nil, nil
end

local function cargaAtual(player: Player, c: Cadeira): number
	return C.cargaDe(player:GetAttribute("Poder") or 1, Areas.Areas[c.campo].ganho)
end

local function sentar(player: Player, c: Cadeira)
	local hum, char = humanoide(player)
	if not hum or not char or hum.SeatPart or c.assento.Occupant or c.campo > (player:GetAttribute("AreaMax") or 1) then
		return
	end
	char:PivotTo(c.assento.CFrame * CFrame.new(0, 3, 0))
	c.assento:Sit(hum)
end

local function aoTrocarOcupante(c: Cadeira)
	local hum = c.assento.Occupant
	local novo = if hum then Players:GetPlayerFromCharacter(hum.Parent) else nil
	local antigo = c.dono
	if antigo and antigo ~= novo then
		sentado[antigo] = nil
		antigo:SetAttribute("NaCadeira", nil)
	end
	c.dono = novo
	if novo then
		sentado[novo] = c
		c.inicio, c.perfeito = os.clock(), true
		c.modelo:SetAttribute("Carga", cargaAtual(novo, c))
		novo:SetAttribute("NaCadeira", true)
	end
	c.modelo:SetAttribute("Dono", if novo then novo.UserId else 0)
	if c.prompt then
		c.prompt.Enabled = hum == nil
	end
end

local function repetir(player: Player, c: Cadeira)
	local carga = cargaAtual(player, c)
	local ganho = ponte:Invoke(player, C.Cargas[carga].vezes, c.campo)
	if not ganho then
		return
	end
	c.inicio, c.perfeito = os.clock(), false
	c.modelo:SetAttribute("Rep", (c.modelo:GetAttribute("Rep") or 0) + 1)
	remoto:FireClient(player, "Rep", ganho)
	local nova = cargaAtual(player, c)
	if nova ~= carga then
		remoto:FireClient(player, "NovaCarga", nova)
	end
	if c.modelo:GetAttribute("Carga") ~= nova then
		c.modelo:SetAttribute("Carga", nova)
	end
end

remoto.OnServerEvent:Connect(function(player, acao: unknown)
	local agora = os.clock()
	local c = sentado[player]
	if acao == "Ir" then
		if c or agora - (ultimoPedido[player] or 0) < 1 then
			return
		end
		ultimoPedido[player] = agora
		local _, char = humanoide(player)
		if not char then
			return
		end
		local aqui = char:GetPivot().Position
		local campo = Areas.areaEm(aqui)
		local melhor: Cadeira?, menor = nil, math.huge
		for _, outra in cadeiras do
			local d = (outra.assento.Position - aqui).Magnitude
			if outra.campo == campo and not outra.assento.Occupant and d < menor then
				melhor, menor = outra, d
			end
		end
		if melhor then
			sentar(player, melhor)
		else
			remoto:FireClient(player, "Cheio")
		end
	elseif acao == "Rep" then
		if c and agora - c.inicio >= C.Duracao * 0.9 then
			repetir(player, c)
		end
	elseif acao == "Perfeito" then
		-- uma vez por repeticao e so perto da hora certa (com folga para a internet)
		local t = if c then agora - c.inicio else 0
		if c and not c.perfeito and t >= C.PerfeitoDe - 0.2 and t <= C.PerfeitoAte + 0.3 then
			c.perfeito = true
			local ganho = ponte:Invoke(player, C.Cargas[cargaAtual(player, c)].vezes, c.campo)
			if ganho then
				remoto:FireClient(player, "Perfeito", ganho)
			end
		end
	end
end)

local function registrar(m: Instance)
	if not m:IsA("Model") or cadeiras[m] or not m:IsDescendantOf(workspace) then
		return
	end
	local assento = m:FindFirstChild("Assento")
	if not assento or not assento:IsA("Seat") then
		warn("[Cadeiras] sem Assento: " .. m:GetFullName())
		return
	end
	local prompt = assento:FindFirstChildWhichIsA("ProximityPrompt", true)
	local c: Cadeira = { modelo = m, assento = assento, campo = m:GetAttribute("Campo") or 1, dono = nil, inicio = 0, perfeito = true, prompt = prompt }
	cadeiras[m] = c
	assento:GetPropertyChangedSignal("Occupant"):Connect(function() aoTrocarOcupante(c) end)
	if prompt then
		prompt.Triggered:Connect(function(player) sentar(player, c) end)
	end
end
CollectionService:GetInstanceAddedSignal(C.Etiqueta):Connect(registrar)
CollectionService:GetInstanceRemovedSignal(C.Etiqueta):Connect(function(m) cadeiras[m] = nil end)
for _, m in CollectionService:GetTagged(C.Etiqueta) do
	registrar(m)
end
Players.PlayerRemoving:Connect(function(player)
	sentado[player], ultimoPedido[player] = nil, nil
end)

-- quem so fica sentado treina devagar
while true do
	task.wait(0.2)
	for player, c in sentado do
		if os.clock() - c.inicio >= C.Sozinho then
			repetir(player, c)
		end
	end
end
