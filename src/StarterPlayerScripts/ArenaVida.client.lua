--!strict
-- Vida da arena, so no cliente: bandeiras, baloes, dirigivel, feixes, ola nos cantos e teloes com placar real.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local arena = workspace:WaitForChild("ChuteDeAuraArena", 60)
if not arena then
	return
end

local CENTRO = Vector3.new(400, 20, -140)
local LONGE = 420 -- acima disso nada se mexe
local PASSO = 1 / 20

-- MOVIMENTO --------------------------------------------------------
type Movel = { p: BasePart, base: CFrame, tipo: string, fase: number }
local bases: { [BasePart]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local moveis: { Movel } = {}
local feixes: { { a: Attachment, base: Vector3, fase: number } } = {}
local basesFeixe: { [Attachment]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any
local mudou = true

local function tipoDe(p: BasePart): string?
	local pai = p.Parent
	if p.Name == "Pano1" or p.Name == "Pano2" or p.Name == "Bandeirinha" or p.Name == "Dirigivel" then
		return p.Name
	elseif p.Name == "Mascote1" or p.Name == "Mascote2" then
		return "Mascote"
	elseif pai and pai.Name == "Gente" then
		return "Gente"
	elseif pai and pai.Parent and pai.Parent.Name == "Baloes" then
		return "Balao"
	end
	return nil
end

-- Refaz as listas quando o streaming traz ou leva pecas.
local function listar()
	mudou = false
	table.clear(moveis)
	table.clear(feixes)
	for _, d in arena:GetDescendants() do
		if d:IsA("BasePart") then
			local tipo = tipoDe(d)
			if tipo then
				local base = bases[d] or d.CFrame
				bases[d] = base
				local fase = base.X * 0.08 + base.Z * 0.05
				if tipo == "Balao" then
					fase = if d.Parent then #d.Parent.Name + (string.byte(d.Parent.Name, -1) or 0) * 2 else 0
				end
				table.insert(moveis, { p = d, base = base, tipo = tipo, fase = fase })
			end
		elseif d:IsA("Attachment") and d.Name == "Ponta" then
			basesFeixe[d] = basesFeixe[d] or d.Position
			table.insert(feixes, { a = d, base = basesFeixe[d], fase = #feixes * 1.3 })
		end
	end
end
arena.DescendantAdded:Connect(function()
	mudou = true
end)
arena.DescendantRemoving:Connect(function()
	mudou = true
end)

local function posicao(m: Movel, t: number): CFrame
	local b, f = m.base, m.fase
	if m.tipo == "Pano1" or m.tipo == "Pano2" then
		-- gira em volta do mastro; a ponta atrasa um pouco
		local lado = if b.X > CENTRO.X then 1 else -1
		local a1 = math.sin(t * 2.2 + f) * 0.28
		local junta = b * CFrame.new(if m.tipo == "Pano1" then -2 * lado else -5.9 * lado, 0, 0)
		if m.tipo == "Pano1" then
			return junta * CFrame.Angles(0, a1, 0) * CFrame.new(2 * lado, 0, 0)
		end
		local a2 = a1 + math.sin(t * 2.2 + f - 1) * 0.35
		return junta * CFrame.Angles(0, a1, 0) * CFrame.new(3.95 * lado, 0, 0) * CFrame.Angles(0, a2 - a1, 0) * CFrame.new(1.95 * lado, 0, 0)
	elseif m.tipo == "Bandeirinha" then
		return CFrame.new(b.Position + Vector3.new(0, 1.7, 0)) * CFrame.Angles(math.sin(t * 2.6 + f * 3) * 0.35, 0, 0) * CFrame.new(0, -1.7, 0) * b.Rotation
	elseif m.tipo == "Mascote" then
		return b * CFrame.new(0, math.sin(t * 0.9 + f) * 2, 0) * CFrame.Angles(0, math.sin(t * 0.5 + f) * 0.12, math.sin(t * 0.8 + f) * 0.06)
	elseif m.tipo == "Balao" then
		return b + Vector3.new(math.sin(t * 0.17 + f) * 9, math.sin(t * 0.4 + f) * 4, 0)
	elseif m.tipo == "Gente" then
		-- ola lenta que passa pelos cantos
		local onda = math.max(math.sin(t * 1.6 - b.X * 0.045), 0) ^ 6
		return b + Vector3.new(0, onda * 1.3, 0)
	end
	-- dirigivel: volta larga atras do arco
	local a = t * 0.05
	local p = Vector3.new(400 - math.sin(a) * 190, 140 + math.sin(t * 0.3) * 3, -430 + math.cos(a) * 40)
	return CFrame.lookAlong(p, Vector3.new(-math.cos(a) * 190, 0, -math.sin(a) * 40))
end

local partes: { BasePart }, cfs: { CFrame } = {}, {}
local acumulado, tempo, parado = 0, 0, false
RunService.Heartbeat:Connect(function(dt)
	acumulado += dt
	if acumulado < PASSO then
		return
	end
	local passou = math.min(acumulado, 0.2)
	acumulado = 0
	local cam = workspace.CurrentCamera
	local reduzido = GuiService.ReducedMotionEnabled or Players.LocalPlayer:GetAttribute("GraficosLeves") == true
	if not cam or reduzido or (cam.CFrame.Position - CENTRO).Magnitude > LONGE then
		if reduzido and not parado then
			-- volta tudo ao lugar uma vez
			table.clear(partes)
			table.clear(cfs)
			for i, m in moveis do
				partes[i], cfs[i] = m.p, m.base
			end
			workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		parado = true
		return
	end
	parado = false
	if mudou then
		listar()
	end
	tempo += passou
	table.clear(partes)
	table.clear(cfs)
	for i, m in moveis do
		partes[i], cfs[i] = m.p, posicao(m, tempo)
	end
	workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	for _, f in feixes do
		f.a.Position = f.base + Vector3.new(math.sin(tempo * 0.45 + f.fase) * 70, 0, 0)
	end
end)

-- TELOES -----------------------------------------------------------
-- Rankings do mundo todo: a lista vem pronta do script Ranking (atributos RankForca e RankDinheiro).
local Areas = require(game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))
local sujo = true
local festa: string? = nil
local festaAte = 0
local golsAntes: { [Player]: number } = {}

local function valorDe(player: Player, campo: string): number
	local v = player:GetAttribute(campo)
	if typeof(v) == "number" then
		return v
	end
	local ls = player:FindFirstChild("leaderstats")
	local n = ls and ls:FindFirstChild(campo)
	return if n and n:IsA("IntValue") then n.Value else 0
end

local function texto(pai: Instance?, nome: string, valor: string)
	local t = pai and pai:FindFirstChild(nome)
	if t and t:IsA("TextLabel") and t.Text ~= valor then
		t.Text = valor
	end
end

local pastaJogo = game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura")
local TITULOS: { [string]: string } = { Forca = "FORÇA", Dinheiro = "DINHEIRO" }
for campo in TITULOS do
	pastaJogo:GetAttributeChangedSignal("Rank" .. campo):Connect(function()
		sujo = true
	end)
end

local function ranking(campo: string): (boolean, { any })
	local bruto = pastaJogo:GetAttribute("Rank" .. campo)
	if typeof(bruto) ~= "string" then
		return false, {}
	end
	local ok, r = pcall(function()
		return game:GetService("HttpService"):JSONDecode(bruto)
	end)
	if not ok or typeof(r) ~= "table" or typeof(r.lista) ~= "table" then
		return false, {}
	end
	return r.mundo == true, r.lista
end

local function pintar()
	local teloes = arena:FindFirstChild("Teloes")
	if not teloes then
		return
	end
	for campo, nome in TITULOS do
		local mundo, lista = ranking(campo)
		for _, m in teloes:GetChildren() do
			local tela = m:FindFirstChild("Tela")
			local gui = tela and tela:FindFirstChild("Placar")
			if gui and m:GetAttribute("Campo") == campo then
				-- o grito de gol aparece so no telao grande; as placas ficam sempre no ranking
				local grito = festa and m.Name == "TelaoGols"
				texto(gui:FindFirstChild("Topo"), "Titulo", if grito then "GOOOL! " .. tostring(festa) elseif mundo then "TOP MUNDO: " .. nome else "TOP " .. nome)
				for i = 1, (m:GetAttribute("Linhas") :: number?) or 3 do
					local linha, dado = gui:FindFirstChild("L" .. i), lista[i]
					texto(linha, "Nome", if dado then tostring(dado.n) else "---")
					texto(linha, "Valor", if dado then Areas.curto(tonumber(dado.v) or 0) else "")
				end
			end
		end
	end
end

local function ouvir(player: Player)
	golsAntes[player] = valorDe(player, "Gols")
	sujo = true
	player:GetAttributeChangedSignal("Gols"):Connect(function()
		local agora = valorDe(player, "Gols")
		if agora > (golsAntes[player] or 0) then
			festa, festaAte = player.DisplayName, os.clock() + 4
		end
		golsAntes[player] = agora
		sujo = true
	end)
end
Players.PlayerAdded:Connect(ouvir)
Players.PlayerRemoving:Connect(function(player)
	golsAntes[player] = nil
	sujo = true
end)
for _, p in Players:GetPlayers() do
	ouvir(p)
end
arena.DescendantAdded:Connect(function(d)
	if d.Name == "Placar" or d.Name == "Valor" then
		sujo = true
	end
end)

while true do
	if festa and os.clock() > festaAte then
		festa = nil
		sujo = true
	end
	if sujo then
		sujo = false
		pintar()
	end
	task.wait(0.4)
end
