--!strict
-- Cadeira extensora: quem senta, o ritmo das repeticoes e o poder ganho sao decididos aqui.
-- Quem esta sentado treina sozinho; o toque no verde (PERFEITO) so dobra a repeticao.
-- Cada cadeira conta tudo por atributos (Carga fixa, Dono, Rep) para todos verem a perna e o peso.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local pasta = ReplicatedStorage:WaitForChild("ChuteDeAuraAreas")
local Areas = require(pasta.ConfigAreas)
local C = require(pasta.ConfigCadeiras)
local remoto = pasta.Remotos:WaitForChild("Cadeira") :: RemoteEvent
local ponte = script.Parent:WaitForChild("PontePoder") :: BindableFunction

type Cadeira = { modelo: Model, assento: Seat, numero: number, carga: C.Carga, dono: Player?, inicio: number, perfeito: boolean, prompt: ProximityPrompt? }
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

local function poderDe(player: Player): number
	return player:GetAttribute("Poder") or 1
end

local function podeUsar(player: Player, c: Cadeira): boolean
	return C.liberada(c.carga, poderDe(player), player:GetAttribute("AreaMax") or 1)
end

local function sentar(player: Player, c: Cadeira)
	local hum, char = humanoide(player)
	if not hum or not char or hum.SeatPart or c.assento.Occupant then
		return
	end
	if not podeUsar(player, c) then
		remoto:FireClient(player, "Pesado", c.numero)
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
	if hum and novo and not podeUsar(novo, c) then -- sentou sem passar por sentar()
		novo = nil
		task.delay(0.2, function() -- no mesmo instante o assento ainda ignora o pedido
			if c.assento.Occupant == hum then
				hum.Sit = false
			end
		end)
	end
	c.dono = novo
	if novo then
		sentado[novo] = c
		c.inicio, c.perfeito = os.clock(), true
		novo:SetAttribute("NaCadeira", true)
	end
	c.modelo:SetAttribute("Dono", if novo then novo.UserId else 0)
	if c.prompt then
		c.prompt.Enabled = hum == nil
	end
end

local function repetir(player: Player, c: Cadeira)
	local antes = poderDe(player)
	local ganho = if podeUsar(player, c) then ponte:Invoke(player, c.carga.vezes, c.carga.campo) else nil
	if not ganho then
		local hum = c.assento.Occupant
		if hum then
			hum.Sit = false
		end
		return
	end
	c.modelo:SetAttribute("Rep", (c.modelo:GetAttribute("Rep") or 0) + 1)
	remoto:FireClient(player, "Rep", ganho)
	local melhor = C.melhorCarga(c.carga.campo, poderDe(player))
	if melhor > C.melhorCarga(c.carga.campo, antes) then
		remoto:FireClient(player, "NovaCarga", melhor)
	end
end

-- a cadeira livre mais pesada que o jogador ja aguenta neste campo; empate: a mais perto
local function melhorLivre(player: Player, aqui: Vector3): Cadeira?
	local campo = Areas.areaEm(aqui)
	local melhor: Cadeira?, distancia = nil, math.huge
	for _, c in cadeiras do
		if c.carga.campo == campo and not c.assento.Occupant and podeUsar(player, c) then
			local d = (c.assento.Position - aqui).Magnitude
			if not melhor or c.numero > melhor.numero or (c.numero == melhor.numero and d < distancia) then
				melhor, distancia = c, d
			end
		end
	end
	return melhor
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
		if Areas.areaEm(aqui) > (player:GetAttribute("AreaMax") or 1) then
			return
		end
		local livre = melhorLivre(player, aqui)
		if livre then
			sentar(player, livre)
		else
			remoto:FireClient(player, "Cheio")
		end
	elseif acao == "Perfeito" then
		-- uma vez por repeticao e so perto da hora certa (com folga para a internet)
		local t = if c then agora - c.inicio else 0
		local atraso = math.clamp(player:GetNetworkPing(), 0, 0.4)
		if c and not c.perfeito and t >= C.PerfeitoDe - 0.2 and t <= C.PerfeitoAte + 0.25 + atraso then
			c.perfeito = true
			local ganho = if podeUsar(player, c) then ponte:Invoke(player, c.carga.vezes, c.carga.campo) else nil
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
	local numero = m:GetAttribute("Carga")
	if not assento or not assento:IsA("Seat") or not C.Cargas[numero] then
		warn("[Cadeiras] sem Assento ou sem Carga: " .. m:GetFullName())
		return
	end
	local prompt = assento:FindFirstChildWhichIsA("ProximityPrompt", true)
	local c: Cadeira = { modelo = m, assento = assento, numero = numero, carga = C.Cargas[numero], dono = nil, inicio = 0, perfeito = true, prompt = prompt }
	cadeiras[m] = c
	assento:GetPropertyChangedSignal("Occupant"):Connect(function() aoTrocarOcupante(c) end)
	if prompt then
		prompt.ObjectText = `{C.numero(c.carga.kg)} kg  •  x{C.numero(c.carga.vezes)}`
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

-- treino automatico
while true do
	task.wait(0.05)
	local agora = os.clock()
	for player, c in table.clone(sentado) do
		if agora - c.inicio >= C.Ritmo then
			-- desconta o atraso do laco para manter o ritmo, sem acumular se o servidor travar
			c.inicio = math.max(c.inicio + C.Ritmo, agora - 0.1)
			c.perfeito = false
			repetir(player, c)
		end
	end
end
