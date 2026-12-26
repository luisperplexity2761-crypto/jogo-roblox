--!strict
-- Areas: o servidor decide o poder (treino) e a compra dos campos. O chute fica no Servidor do chute.
-- As moedas continuam no Servidor do chute; aqui so usamos a "PonteMoedas" dele.
-- Poder e areas sao guardados pelo modulo Salvar, que fica com o Servidor do chute.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local pasta = ReplicatedStorage:WaitForChild("ChuteDeAuraAreas")
local C = require(pasta.ConfigAreas)
local Clube = require(ReplicatedStorage.ChuteDeAura.Clube)
local Config = require(ReplicatedStorage.ChuteDeAura.Config)
local Boosts = require(ReplicatedStorage.ChuteDeAura.Boosts)
local Cadeiras = require(pasta.ConfigCadeiras)
local Renascer = require(ServerScriptService.ChuteDeAura.Renascer)
local Salvar = require(ServerScriptService:WaitForChild("ChuteDeAura"):WaitForChild("Salvar"))
local remotos = pasta.Remotos
local mapa = workspace:WaitForChild("ChuteDeAuraAreas")

type Dados = { poder: number, area: number, viajou: number }
local jogadores: { [Player]: Dados } = {}
local entrou: { [Player]: boolean } = {}

local ponte: BindableFunction? = nil
task.spawn(function()
	local p = ServerScriptService:WaitForChild("ChuteDeAura"):WaitForChild("PonteMoedas", 20)
	if p and p:IsA("BindableFunction") then
		ponte = p
	else
		warn("[Areas] PonteMoedas nao encontrada: os portoes nao abrem")
	end
end)

-- Soma (ou gasta, se negativo) moedas. Devolve false se nao der.
local function mudarMoedas(player: Player, quanto: number): boolean
	local p = ponte
	return p ~= nil and p:Invoke(player, quanto) == true
end

local function raizDe(player: Player): BasePart?
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hum.Health > 0 and raiz and raiz:IsA("BasePart") then
		return raiz
	end
	return nil
end

local function publicar(player: Player, d: Dados)
	player:SetAttribute("Poder", d.poder)
	player:SetAttribute("AreaMax", d.area)
	local ls = player:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Power")
	if v and v:IsA("StringValue") then
		v.Value = C.curto(d.poder)
	end
end

local function entrar(player: Player)
	if entrou[player] then
		return
	end
	entrou[player] = true
	local salvo = Salvar.carregar(player)
	if not salvo then
		return
	end
	local d: Dados = { poder = salvo.poder, area = math.min(salvo.area, #C.Areas), viajou = 0 }
	jogadores[player] = d
	Salvar.registrar(player, function()
		return { poder = d.poder, area = d.area }
	end)
	publicar(player, d)
	local ls = player:WaitForChild("leaderstats", 15)
	if ls and jogadores[player] then
		local v = Instance.new("StringValue")
		v.Name = "Power"
		v.Parent = ls
		publicar(player, d)
	end
end

local function levar(player: Player, destino: Vector3, olhar: Vector3)
	local char = player.Character
	if char and raizDe(player) then
		local raiz = raizDe(player) :: BasePart
		raiz.AssemblyLinearVelocity = Vector3.zero
		char:PivotTo(CFrame.lookAlong(destino + Vector3.new(0, 4, 0), olhar))
	end
end

-- Cada area e um mundo bem longe dos outros: o aparelho carrega o destino antes de o jogador aparecer la.
-- O piso de cada mundo (Mundo.Piso) nunca descarrega, entao ninguem cai no vazio.
local passando: { [Player]: boolean } = {}
local function mudarDeMundo(player: Player, d: Dados, para: number, destino: Vector3, olhar: Vector3)
	local char, raiz = player.Character, raizDe(player)
	if passando[player] or player:GetAttribute("CampoEmCena") or player:GetAttribute("NaCadeira") or not char or not raiz or raiz.Anchored then
		return
	end
	passando[player] = true
	raiz.Anchored = true
	remotos.Evento:FireClient(player, "Portal", para)
	local pronto = false
	task.spawn(function()
		pcall(function() player:RequestStreamAroundAsync(destino, 2.5) end)
		pronto = true
	end)
	local inicio = os.clock()
	repeat
		task.wait(0.05)
	until os.clock() - inicio >= 0.45 and (pronto or os.clock() - inicio >= 2.5)
	if jogadores[player] == d and player.Character == char and raizDe(player) == raiz and para <= d.area then
		levar(player, destino, olhar)
	end
	if raiz.Parent then
		raiz.Anchored = false
	end
	d.viajou = os.clock()
	passando[player] = nil
end

-- treino -----------------------------------------------------------
-- O multiplicador permanente e o do craque em campo valem para a cadeira e as duas ilhas.
-- "Craque" e escrito so pelo servidor do chute; o cliente nao consegue mudar o proprio ganho.
local function treinar(player: Player,d: Dados,base: number): number
	local craque = player:GetAttribute("Craque")
	local doCraque = Config.treinoCraque(if craque then Config.craque(craque) else nil)
	local extra = Config.treinoChuteira(player:GetAttribute("Chuteira") or 0) * (if player:GetAttribute("PasseTreino") then 2 else 1) * Boosts.vezes(player, "Treino")
	local ganho = math.round(base * Clube.treino(player:GetAttribute("Renascimentos") or 0)*doCraque*extra*100)/100
	d.poder = math.round((d.poder + ganho)*100)/100
	publicar(player,d)
	return ganho
end

-- A conferência da meta usa o poder verdadeiro. Nada aqui cede o controle
-- entre a conferência e a atualização permanente do nível em Renascer.
Renascer.ligarAreas(function(player: Player,meta: number?,bonus: number?): number?
	local d = jogadores[player]
	if not d then return nil end
	if meta and d.poder >= meta then
		d.poder = Config.ForcaInicial
		publicar(player,d)
		return d.poder
	elseif bonus and not meta then
		local carga = Cadeiras.Cargas[Cadeiras.melhorCarga(d.area,d.poder)]
		return treinar(player,d,carga.vezes*bonus)
	end
	return nil
end)
-- A cadeira extensora (ServidorCadeiras) soma poder por aqui. Devolve quanto ganhou.
local pontePoder = Instance.new("BindableFunction")
pontePoder.Name = "PontePoder"
pontePoder.OnInvoke = function(player: Player, vezes: number, area: number): number?
	local d = jogadores[player]
	if not d or area > d.area then
		return nil
	end
	return treinar(player,d,vezes)
end
pontePoder.Parent = script.Parent

-- Ponte do Painel do dono (ServerScriptService.ChuteDeAura.Painel), que ja conferiu quem pediu e os limites.
local pontePainel = Instance.new("BindableFunction")
pontePainel.Name = "PontePainel"
pontePainel.OnInvoke = function(player: Player, v: { [string]: any }): boolean
	local d = jogadores[player]
	if not d then
		return false
	end
	d.poder, d.area = v.poder or d.poder, v.area or d.area
	publicar(player, d)
	return true
end
pontePainel.Parent = script.Parent

-- comprar e viajar -------------------------------------------------
-- Mantém o destino em streaming só para quem está assistindo à abertura.
local function prepararEstadio(player: Player, id: number): {[string]: number}
	local campo = mapa:FindFirstChild("Campo"..id)
	local esperado: {[string]: number} = {}
	if not campo then return esperado end
	local mundo = campo:FindFirstChild("Mundo")
	local piso = mundo and mundo:FindFirstChild("Piso")
	local base = piso and piso:FindFirstChild("Base")
	if workspace.StreamingEnabled and base and base:IsA("BasePart") then
		local ok = pcall(function() player:AddReplicationFocus(base) end)
		if ok then
			task.delay(6.6, function()
				if player.Parent then
					pcall(function() player:RemoveReplicationFocus(base) end)
				end
			end)
		end
	end
	-- Gramado, linhas e acesso ficam diretamente na pasta do campo.
	esperado.Pista = 0
	for _, p in campo:GetChildren() do
		if p:IsA("BasePart") then esperado.Pista += 1 end
	end
	for _, nome in {"Estadio", "Torcida", "Mundo", "Monumento", "Academia", "Gol"} do
		local grupo = campo:FindFirstChild(nome)
		if grupo then
			local total = 0
			for _, p in grupo:GetDescendants() do
				if p:IsA("BasePart") then total += 1 end
			end
			esperado[nome] = total
		end
	end
	return esperado
end

local function comprar(player: Player)
	if player:GetAttribute("CampoEmCena") then return end
	local d = jogadores[player]
	local prox = d and C.Areas[d.area + 1]
	if not d or not prox then
		return
	end
	if not mudarMoedas(player, -prox.preco) then
		local falta = prox.preco - (player:GetAttribute("Moedas") or 0)
		remotos.Evento:FireClient(player, "Aviso", `Faltam {C.curto(math.max(falta, 1))} moedas para {prox.nome}`)
		return
	end
	d.area += 1
	local id, char = d.area, player.Character
	player:SetAttribute("CampoEmCena",id)
	task.spawn(function() -- carrega o mundo novo enquanto a cena da compra passa
		pcall(function() player:RequestStreamAroundAsync(C.localChute(id), 4.5) end)
	end)
	task.delay(4.95,function()
		if jogadores[player] == d and d.area == id and player.Character == char then
			levar(player,C.localChute(id)+Vector3.new(0,0,78),-Vector3.zAxis)
		end
	end)
	task.delay(6.6,function()
		if player.Parent then player:SetAttribute("CampoEmCena",nil) end
	end)
	publicar(player, d)
	remotos.Evento:FireClient(player, "AreaAberta", { area = d.area, estadio = prepararEstadio(player, id) })
end
remotos.Comprar.OnServerEvent:Connect(comprar)
for _, p in mapa:GetDescendants() do
	if p:IsA("ProximityPrompt") and p.Name == "Comprar" then
		local vende = C.Areas[(p.Parent :: Instance):GetAttribute("Abre")]
		if vende then
			p.ObjectText = `{vende.nome} - {C.curto(vende.preco)} moedas`
		end
		p.Triggered:Connect(function(player)
			local d = jogadores[player]
			local abre = (p.Parent :: Instance):GetAttribute("Abre")
			if d and abre == d.area + 1 then
				comprar(player)
			elseif d and typeof(abre) == "number" and abre > d.area then
				remotos.Evento:FireClient(player, "Aviso", "Abra a área anterior primeiro!")
			end
		end)
	end
end

-- as placas dos porticos mostram sempre o preco que esta em ConfigAreas
for i = 2, #C.Areas do
	local portico = mapa:FindFirstChild("Campo" .. (i - 1)) and mapa["Campo" .. (i - 1)]:FindFirstChild("Portico")
	for _, t in if portico then portico:GetDescendants() else {} do
		if t:IsA("TextLabel") and string.find(t.Text, "MOEDAS") then
			t.Text = `{C.curto(C.Areas[i].preco)} MOEDAS`
		end
	end
end

-- 0 = circulo de chute do campo em que o jogador esta
remotos.Viajar.OnServerEvent:Connect(function(player, area: unknown)
	if player:GetAttribute("CampoEmCena") then return end
	local d, raiz = jogadores[player], raizDe(player)
	if not d or not raiz or typeof(area) ~= "number" or area % 1 ~= 0 or area < 0 or area > d.area or os.clock() - d.viajou < 1 then
		return
	end
	d.viajou = os.clock()
	local destino = if area == 0 then math.min(C.areaEm(raiz.Position), d.area) else area
	local ponto = C.localChute(destino) + Vector3.new(0, 0, if area == 0 then 8 else 78)
	if destino == C.areaEm(raiz.Position) and not player:GetAttribute("MundoTreino") then
		levar(player, ponto, -Vector3.zAxis)
	else
		mudarDeMundo(player, d, destino, ponto, -Vector3.zAxis)
	end
end)

-- portais: conta quem cruza o plano do portal, mesmo correndo muito -----
local antes: { [Player]: { area: number, x: number } } = {}
local avisou: { [Player]: number } = {}
RunService.Heartbeat:Connect(function()
	for player, d in jogadores do
		local raiz = raizDe(player)
		if not raiz or raiz.Anchored or passando[player] then
			antes[player] = nil
			continue
		end
		local p = raiz.Position
		local area = C.areaEm(p)
		local x = p.X - C.localChute(area).X
		local a = antes[player]
		antes[player] = { area = area, x = x }
		if not a or a.area ~= area or math.abs(p.Z - C.PortalZ) > 10 or p.Y < -5 or p.Y > 26 or math.abs(x - a.x) > 30 then
			continue
		end
		for _, lado in { 1, -1 } do
			local plano, para = lado * C.PortalX, area + lado
			if C.Areas[para] and (a.x - plano) * (x - plano) <= 0 and a.x ~= x then
				if para <= d.area then
					if os.clock() - d.viajou > 1 then
						local destino, olhar = C.chegada(para, -lado)
						task.spawn(mudarDeMundo, player, d, para, destino, olhar)
					end
				elseif os.clock() - (avisou[player] or 0) > 3 then
					avisou[player] = os.clock()
					remotos.Evento:FireClient(player, "Aviso", `Compre {C.Areas[para].nome} para usar este portal!`)
				end
			end
		end
	end
end)

-- inicio -----------------------------------------------------------
Players.PlayerAdded:Connect(entrar)
Players.PlayerRemoving:Connect(function(player)
	jogadores[player], entrou[player] = nil, nil
	passando[player], antes[player], avisou[player] = nil, nil, nil
end)
for _, player in Players:GetPlayers() do
	task.spawn(entrar, player)
end

while true do
	task.wait(0.5)
	for player, d in jogadores do
		local raiz = raizDe(player)
		if raiz then
			if C.areaEm(raiz.Position) > d.area then
				-- apareceu num mundo fechado: volta para o ultimo mundo dele
				levar(player, C.localChute(d.area) + Vector3.new(0, 0, 78), -Vector3.zAxis)
				remotos.Evento:FireClient(player, "Aviso", "Essa área ainda está fechada!")
			end
		end
	end
end
