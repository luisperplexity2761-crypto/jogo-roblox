--!nonstrict
-- Mundos: troca o ceu conforme o mundo em que a camera esta, faz cair neve/brasas e mostra a passagem do portal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")

local pasta = ReplicatedStorage:WaitForChild("ChuteDeAuraAreas")
local C = require(pasta:WaitForChild("ConfigAreas"))
local Ceu = require(pasta:WaitForChild("MundosCeu"))
local jogador = Players.LocalPlayer
local mapa = workspace:WaitForChild("ChuteDeAuraAreas")

-- clima ------------------------------------------------------------
local caixa = Instance.new("Part")
caixa.Name, caixa.Size, caixa.Transparency = "ClimaDoMundo", Vector3.new(120, 1, 120), 1
caixa.Anchored, caixa.CanCollide, caixa.CanQuery, caixa.CanTouch = true, false, false, false
local clima = Instance.new("ParticleEmitter")
clima.Enabled, clima.EmissionDirection, clima.SpreadAngle = false, Enum.NormalId.Bottom, Vector2.new(18, 18)
clima.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) })
clima.Parent = caixa
caixa.Parent = workspace

-- movimento reduzido no Roblox ou graficos leves (GraficosLeves): sem neve/brasas e portal parado
local function parado()
	return GuiService.ReducedMotionEnabled or jogador:GetAttribute("GraficosLeves") == true
end

local mundo = 0
local function trocarCeu(i)
	mundo = i
	Ceu.aplicar(i)
	local q = Ceu.Mundos[i].cai
	clima.Enabled = q ~= nil and not parado()
	clima:Clear()
	if q then
		clima.Texture, clima.Color, clima.LightEmission = q.textura, ColorSequence.new(q.cor), q.brilho
		clima.Rate, clima.Size, clima.Lifetime = q.taxa, NumberSequence.new(q.tamanho), NumberRange.new(q.vida * 0.7, q.vida)
		clima.Speed = NumberRange.new(math.abs(q.vel) * 0.7, math.abs(q.vel) * 1.2)
		clima.EmissionDirection = if q.vel < 0 then Enum.NormalId.Top else Enum.NormalId.Bottom
	end
end

jogador:GetAttributeChangedSignal("GraficosLeves"):Connect(function()
	local m = Ceu.Mundos[mundo]
	clima.Enabled = m ~= nil and m.cai ~= nil and not parado()
end)

-- o voo espacial da bola guarda e devolve a luz sozinho: nao trocar nada no meio dele
local function voando(pos)
	return pos.Y > 2000 or Lighting:FindFirstChild("Voo_ColorCorrectionEffect") ~= nil
end
local vooAntes = false
RunService.PreRender:Connect(function()
	local pos = workspace.CurrentCamera.CFrame.Position
	if voando(pos) then
		vooAntes = true
		return
	end
	local i = C.areaEm(pos)
	if i ~= mundo or vooAntes then
		vooAntes = false
		trocarCeu(i)
	end
	local q = Ceu.Mundos[mundo].cai
	if q then
		caixa.Position = Vector3.new(pos.X, if q.vel < 0 then math.max(pos.Y - 14, 1) else pos.Y + 28, pos.Z)
	end
end)

-- portais pulsando ---------------------------------------------------
task.spawn(function()
	while true do
		task.wait(1 / 24)
		local campo = mapa:FindFirstChild("Campo" .. math.max(mundo, 1))
		local m = campo and campo:FindFirstChild("Mundo")
		if m and not parado() then
			local t = os.clock()
			for _, nome in { "PortalIda", "PortalVolta" } do
				local p = m:FindFirstChild(nome)
				local meio, centro = p and p:FindFirstChild("VorticeMeio"), p and p:FindFirstChild("VorticeCentro")
				if meio and centro then
					local a, b = 13.6 + math.sin(t * 2.4) * 2.6, 6.8 + math.sin(t * 2.4 + 1.4) * 2.2
					meio.Size, centro.Size = Vector3.new(0.7, a, a), Vector3.new(0.9, b, b)
				end
			end
		end
	end
end)

-- passagem -------------------------------------------------------------
local numero = 0
local function texto(pai, y, alto, t, cor)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.TextScaled, l.Text, l.TextColor3 = 1, true, t, cor
	l.AnchorPoint, l.Position, l.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, y), UDim2.fromScale(0.8, alto)
	l.FontFace = Font.fromEnum(Enum.Font.LuckiestGuy)
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color, s.Parent = 4, Color3.fromRGB(20, 16, 44), l
	l.Parent = pai
	return l
end
local function passar(para)
	local a = C.Areas[para]
	if not a then
		return
	end
	numero += 1
	local meu = numero
	local tela = Instance.new("ScreenGui")
	tela.Name, tela.IgnoreGuiInset, tela.DisplayOrder, tela.ResetOnSpawn = "PassagemPortal", true, 60, false
	local grupo = Instance.new("CanvasGroup")
	grupo.Size, grupo.BorderSizePixel, grupo.BackgroundColor3, grupo.GroupTransparency = UDim2.fromScale(1, 1), 0, a.cor:Lerp(Color3.fromRGB(20, 16, 44), 0.45), 1
	grupo.Parent = tela
	texto(grupo, 0.4, 0.08, `MUNDO {para}`, a.cor:Lerp(Color3.new(1, 1, 1), 0.5))
	texto(grupo, 0.52, 0.14, `{a.icone} {a.nome}`, Color3.new(1, 1, 1))
	tela.Parent = jogador:WaitForChild("PlayerGui")
	TweenService:Create(grupo, TweenInfo.new(0.25), { GroupTransparency = 0 }):Play()
	local inicio = os.clock()
	while os.clock() - inicio < 5 and meu == numero do
		task.wait()
		local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
		if os.clock() - inicio > 0.8 and raiz and C.areaEm(raiz.Position) == para then
			break
		end
	end
	local some = TweenService:Create(grupo, TweenInfo.new(0.45), { GroupTransparency = 1 })
	some.Completed:Once(function() tela:Destroy() end)
	some:Play()
end
pasta:WaitForChild("Remotos"):WaitForChild("Evento").OnClientEvent:Connect(function(tipo, d)
	if tipo == "Portal" then
		passar(d)
	end
end)
