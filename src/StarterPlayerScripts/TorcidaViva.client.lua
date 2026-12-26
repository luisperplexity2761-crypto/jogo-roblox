--!strict
-- Vida da torcida, so no cliente e so no estadio em que a camera esta: ola, bracos balancando e pulo no gol.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Areas = require(ReplicatedStorage:WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))
local estadio1 = workspace:WaitForChild("ChuteDeAura")
local campos = workspace:WaitForChild("ChuteDeAuraAreas")
local PASSO = 1 / 24

type Fa = { corpo: BasePart, bracos: BasePart?, cc: CFrame, cb: CFrame, fase: number, onda: number, mexendo: boolean }
type Pano = { p: BasePart, base: CFrame, tipo: string, lado: number, fase: number }

-- posicao original de cada peca, para nunca somar movimento em cima de movimento
local bases: { [BasePart]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local function baseDe(p: BasePart): CFrame
	local b = bases[p] or p.CFrame
	bases[p] = b
	return b
end

local campo = 0
local torcida: Instance? = nil
local fas: { Fa } = {}
local panos: { Pano } = {}
local sujo = true
local conexoes: { RBXScriptConnection } = {}

local function listar()
	sujo = false
	table.clear(fas)
	table.clear(panos)
	local t = torcida
	if not t then
		return
	end
	for _, m in t:GetChildren() do
		local corpo = m:FindFirstChild("Corpo")
		if corpo and corpo:IsA("BasePart") then
			local bracos = m:FindFirstChild("Bracos") :: BasePart?
			local cc = baseDe(corpo)
			-- a ola da a volta no estadio
			local dx, dz = cc.X - Areas.localChute(campo).X, cc.Z + 125
			table.insert(fas, {
				corpo = corpo, bracos = bracos, cc = cc, cb = if bracos then baseDe(bracos) else cc,
				fase = (cc.X * 12.9898 + cc.Z * 78.233) % 6.28, onda = math.atan2(dz, dx), mexendo = true,
			})
		end
	end
	local e = t.Parent and t.Parent:FindFirstChild("Estadio")
	if e then -- no estadio 1 quem balanca as bandeiras e o ArenaVida
		for _, p in e:GetDescendants() do
			if p:IsA("BasePart") and (p.Name == "Pano1" or p.Name == "Pano2" or p.Name == "Bandeirinha") then
				local b = baseDe(p)
				table.insert(panos, { p = p, base = b, tipo = p.Name, lado = if b.X > Areas.localChute(campo).X then 1 else -1, fase = b.X * 0.08 + b.Z * 0.05 })
			end
		end
	end
end

local function acharTorcida(n: number): Instance?
	local pai = if n == 1 then estadio1:FindFirstChild("Arquibancada") else campos:FindFirstChild("Campo" .. n)
	return pai and pai:FindFirstChild("Torcida")
end

local function trocar(n: number, t: Instance?)
	campo, torcida, sujo = n, t, true
	for _, c in conexoes do
		c:Disconnect()
	end
	table.clear(conexoes)
	if t then
		table.insert(conexoes, t.DescendantAdded:Connect(function() sujo = true end))
		table.insert(conexoes, t.DescendantRemoving:Connect(function() sujo = true end))
	end
end

local partes: { BasePart }, cfs: { CFrame } = {}, {}
local acumulado, tempo = 0, 0
RunService.Heartbeat:Connect(function(dt: number)
	acumulado += dt
	if acumulado < PASSO then
		return
	end
	tempo += math.min(acumulado, 0.2)
	acumulado = 0
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local n = Areas.areaEm(cam.CFrame.Position)
	local t = acharTorcida(n)
	if n ~= campo or t ~= torcida then
		trocar(n, t)
	end
	if not t then
		return
	end
	if sujo then
		listar()
	end
	local resta = ((t:GetAttribute("FestaAte") :: number?) or 0) - os.clock()
	local festa = math.clamp(resta * 1.5, 0, 1)
	local calmo = GuiService.ReducedMotionEnabled or Players.LocalPlayer:GetAttribute("GraficosLeves") == true
	if calmo then
		festa = 0
	end
	table.clear(partes)
	table.clear(cfs)
	local volta = tempo * 0.7
	for _, f in fas do
		local y, giro, braco = 0, 0, 0
		if not calmo then
			-- ola: sobe quem esta na crista da onda
			local crista = math.max(math.cos(f.onda - volta), 0) ^ 24
			y = crista * 1.1
			if f.bracos then
				braco = math.sin(tempo * 3 + f.fase) * 0.16
				giro = math.sin(tempo * 1.5 + f.fase) * 0.05
			end
			if festa > 0 then
				y += math.abs(math.sin(tempo * 8 + f.fase)) * 1.5 * festa
				giro += math.sin(tempo * 7 + f.fase) * 0.12 * festa
				braco += math.sin(tempo * 11 + f.fase) * 0.22 * festa
			end
		end
		local mexe = y > 0.01 or f.bracos ~= nil and not calmo
		if mexe or f.mexendo then
			f.mexendo = mexe
			local sobe = Vector3.new(0, y, 0)
			local g = CFrame.Angles(0, 0, giro)
			local corpo = f.cc * g + sobe
			table.insert(partes, f.corpo)
			table.insert(cfs, corpo)
			if f.bracos then
				table.insert(partes, f.bracos)
				-- os bracos giram na altura dos ombros e acompanham o corpo
				table.insert(cfs, corpo * f.cc:ToObjectSpace(f.cb) * CFrame.new(0, -1.3, 0) * CFrame.Angles(0, 0, braco) * CFrame.new(0, 1.3, 0))
			end
		end
	end
	if not calmo then
		for _, m in panos do
			local b, l = m.base, m.lado
			table.insert(partes, m.p)
			if m.tipo == "Bandeirinha" then
				table.insert(cfs, CFrame.new(b.Position + Vector3.new(0, 1.7, 0)) * CFrame.Angles(math.sin(tempo * 2.6 + m.fase * 3) * 0.35, 0, 0) * CFrame.new(0, -1.7, 0) * b.Rotation)
			else
				local a = math.sin(tempo * 2.2 + m.fase) * 0.3
				local raio = if m.tipo == "Pano1" then 2 * l else 5.9 * l
				table.insert(cfs, b * CFrame.new(-raio, 0, 0) * CFrame.Angles(0, a, 0) * CFrame.new(raio, 0, 0))
			end
		end
	end
	if #partes > 0 then
		workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
