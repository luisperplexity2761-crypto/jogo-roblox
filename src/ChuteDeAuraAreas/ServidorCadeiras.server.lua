--!strict
-- Cadeira extensora: quem senta, o ritmo das repeticoes e o poder ganho sao decididos aqui.
-- Quem esta sentado treina sozinho; o toque no verde (PERFEITO) so dobra a repeticao.
-- Varias pessoas usam a mesma cadeira ao mesmo tempo: cada uma tem o seu treino, preso no mesmo lugar.
-- Tudo aparece em atributos do jogador (Cadeira = numero da carga, CadeiraRep, NaCadeira); o VisualCadeira desenha.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local pasta = ReplicatedStorage:WaitForChild("ChuteDeAuraAreas")
local Areas = require(pasta.ConfigAreas)
local C = require(pasta.ConfigCadeiras)
local Passes = require(ReplicatedStorage:WaitForChild("ChuteDeAura"):WaitForChild("Passes"))
local remoto = pasta.Remotos:WaitForChild("Cadeira") :: RemoteEvent
local ponte = script.Parent:WaitForChild("PontePoder") :: BindableFunction

type Cadeira = { modelo: Model, assento: BasePart, numero: number, carga: C.Carga }
type Treino = { cadeira: Cadeira, char: Model, raiz: BasePart, hum: Humanoid, inicio: number, perfeito: boolean }
local cadeiras: { [Model]: Cadeira } = {}
local treinos: { [Player]: Treino } = {}
local ultimoPedido: { [Player]: number } = {}

local function corpo(player: Player): (Humanoid?, Model?, BasePart?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hum.Health > 0 and raiz and raiz:IsA("BasePart") then
		return hum, char, raiz
	end
	return nil, nil, nil
end

local function poderDe(player: Player): number
	return player:GetAttribute("Poder") or 1
end

local function podeUsar(player: Player, c: Cadeira): boolean
	return C.liberada(c.carga, poderDe(player), player:GetAttribute("AreaMax") or 1)
end

local function sentar(player: Player, c: Cadeira)
	local hum, char, raiz = corpo(player)
	if not hum or not char or not raiz or treinos[player] or raiz.Anchored then
		return
	end
	if not podeUsar(player, c) then
		remoto:FireClient(player, "Pesado", c.numero)
		return
	end
	treinos[player] = { cadeira = c, char = char, raiz = raiz, hum = hum, inicio = os.clock(), perfeito = true }
	raiz.AssemblyLinearVelocity = Vector3.zero
	raiz.Anchored = true
	hum.Sit = true
	-- mesma altura que o assento do Roblox usa, para qualquer tamanho de avatar
	raiz.CFrame = c.assento.CFrame * CFrame.new(0, c.assento.Size.Y / 2 + 0.72 * raiz.Size.Y, 0)
	player:SetAttribute("Cadeira", c.numero)
	player:SetAttribute("NaCadeira", true)
end

local function levantar(player: Player)
	local t = treinos[player]
	if not t then
		return
	end
	treinos[player] = nil
	player:SetAttribute("NaCadeira", nil)
	player:SetAttribute("Cadeira", nil)
	if t.raiz:IsDescendantOf(workspace) then
		local assento = t.cadeira.assento
		if (t.raiz.Position - assento.Position).Magnitude < 5 then -- sai para a frente do peso
			t.raiz.CFrame = assento.CFrame * CFrame.new(0, 1.5, -5.6)
		end
		t.hum.Sit = false
		t.raiz.Anchored = false
	end
end

-- Confere o treino antes de conceder tanto a repeticao quanto o bonus.
local function valido(player: Player, t: Treino): boolean
	local hum, char, raiz = corpo(player)
	return hum == t.hum and char == t.char and raiz == t.raiz and t.raiz.Anchored and cadeiras[t.cadeira.modelo] == t.cadeira
		and (t.raiz.Position - t.cadeira.assento.Position).Magnitude < 5 and podeUsar(player, t.cadeira)
end

local function treinar(player: Player, t: Treino): number?
	return ponte:Invoke(player, t.cadeira.carga.vezes, t.cadeira.carga.campo)
end

local function repetir(player: Player, t: Treino)
	local antes = poderDe(player)
	local ganho = treinar(player, t)
	if not ganho then
		levantar(player)
		return
	end
	player:SetAttribute("CadeiraRep", (player:GetAttribute("CadeiraRep") or 0) + 1)
	remoto:FireClient(player, "Rep", ganho)
	local campo = t.cadeira.carga.campo
	local melhor = C.melhorCarga(campo, poderDe(player))
	if melhor > C.melhorCarga(campo, antes) then
		remoto:FireClient(player, "NovaCarga", melhor)
	end
end

-- a cadeira mais pesada que o jogador ja aguenta no campo em que ele esta
local function melhorCadeira(player: Player, aqui: Vector3): Cadeira?
	local campo = Areas.areaEm(aqui)
	local melhor: Cadeira? = nil
	for _, c in cadeiras do
		if c.carga.campo == campo and podeUsar(player, c) and (not melhor or c.numero > melhor.numero) then
			melhor = c
		end
	end
	return melhor
end

remoto.OnServerEvent:Connect(function(player, acao: unknown)
	local agora = os.clock()
	local t = treinos[player]
	if acao == "Ir" then
		if t or agora - (ultimoPedido[player] or 0) < 1 then
			return
		end
		ultimoPedido[player] = agora
		local _, _, raiz = corpo(player)
		local c = raiz and melhorCadeira(player, raiz.Position)
		if c then
			sentar(player, c)
		end
	elseif acao == "Sair" then
		levantar(player)
	elseif acao == "Perfeito" and t then
		-- uma vez por repeticao e so perto da hora certa (com folga para a internet)
		local passou = agora - t.inicio
		local atraso = math.clamp(player:GetNetworkPing(), 0, 0.4)
		if not t.perfeito and valido(player, t) and passou >= C.PerfeitoDe - 0.2 and passou <= C.PerfeitoAte + 0.25 + atraso then
			t.perfeito = true
			local ganho = treinar(player, t)
			if ganho then
				remoto:FireClient(player, "Perfeito", ganho)
			end
		elseif not t.perfeito then
			remoto:FireClient(player, "Atrasado") -- chegou fora da hora (internet lenta): so avisa, nao paga
		end
	end
end)

local function registrar(m: Instance)
	if not m:IsA("Model") or cadeiras[m] or not m:IsDescendantOf(workspace) then
		return
	end
	local assento = m:FindFirstChild("Assento")
	local numero = m:GetAttribute("Carga")
	if not assento or not assento:IsA("BasePart") or not C.Cargas[numero] then
		warn("[Cadeiras] sem Assento ou sem Carga: " .. m:GetFullName())
		return
	end
	local c: Cadeira = { modelo = m, assento = assento, numero = numero, carga = C.Cargas[numero] }
	cadeiras[m] = c
	local prompt = assento:FindFirstChildWhichIsA("ProximityPrompt", true)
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
	treinos[player], ultimoPedido[player] = nil, nil
end)

-- treino automatico
while true do
	task.wait(0.05)
	local agora = os.clock()
	for player, t in table.clone(treinos) do
		if not valido(player, t) then -- morreu, viajou para outro campo ou perdeu a liberacao
			levantar(player)
		elseif agora - t.inicio >= C.Ritmo then
			-- exige um intervalo completo desde a ultima repeticao
			t.inicio = agora
			t.perfeito = false
			repetir(player, t)
		elseif not t.perfeito and agora - t.inicio >= C.PerfeitoDe + 0.15 and Passes.ativo(player, "PasseTreinoPerfeito") then
			t.perfeito = true -- passe: acerta o verde sozinho
			local ganho = treinar(player, t)
			if ganho then
				remoto:FireClient(player, "Perfeito", ganho)
			end
		end
	end
end
