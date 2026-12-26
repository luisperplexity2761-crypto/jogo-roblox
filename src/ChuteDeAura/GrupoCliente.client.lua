-- Bau do grupo (workspace.ChuteDeAura.BauGrupo): convite do Roblox, tampa que abre e o craque exclusivo na vitrine.
local GroupService = game:GetService("GroupService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local pasta = game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura")
local Grupo = require(pasta:WaitForChild("Grupo"))
local Modelos = require(pasta:WaitForChild("Modelos"))
local AnimaCraque = require(pasta:WaitForChild("AnimaCraque"))
local remoto = pasta:WaitForChild("Remotos"):WaitForChild("Grupo")
local jogador = game:GetService("Players").LocalPlayer
local bau = workspace:WaitForChild("ChuteDeAura"):WaitForChild("BauGrupo")
local prompt = bau:WaitForChild("Toque"):WaitForChild("ProximityPrompt")
local tampa, vitrine = bau:WaitForChild("Tampa"), bau:WaitForChild("Vitrine")
local brilho = bau:WaitForChild("Brilho"):WaitForChild("ParticleEmitter")
local ocupado = false

local fechada = tampa:GetPivot()
local angulo = Instance.new("NumberValue")
angulo.Changed:Connect(function(v)
	tampa:PivotTo(fechada * CFrame.Angles(math.rad(-v), 0, 0))
end)

local function mostrar()
	local membro, pegou = jogador:GetAttribute("NoGrupo") == true, jogador:GetAttribute("BauGrupo") == true
	prompt.Enabled = not ocupado and jogador:GetAttribute("BauGrupo") ~= nil and not (membro and pegou)
	prompt.ActionText = if membro then "ABRIR BAÚ" else "ENTRAR NO GRUPO"
	brilho.Enabled = not pegou
	TweenService:Create(angulo, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = if pegou then 105 else 0 }):Play()
end
for _, nome in { "NoGrupo", "BauGrupo" } do
	jogador:GetAttributeChangedSignal(nome):Connect(mostrar)
end
mostrar()

prompt.Triggered:Connect(function()
	if ocupado then
		return
	end
	ocupado = true
	mostrar()
	local pedir = jogador:GetAttribute("NoGrupo") == true
	if not pedir then
		local ok, r = pcall(GroupService.PromptJoinAsync, GroupService, Grupo.ID)
		if not ok then
			warn("[Grupo] " .. tostring(r))
		end
		pedir = ok and (r == Enum.GroupMembershipStatus.Joined or r == Enum.GroupMembershipStatus.AlreadyMember)
	end
	if pedir then
		remoto:FireServer() -- o servidor confere de novo
		task.wait(1.5)
	end
	ocupado = false
	mostrar()
end)
remoto.OnClientEvent:Connect(function()
	brilho:Emit(60)
end)

-- o craque do premio, vivo em cima da vitrine
local craque = Modelos.craque(Grupo.Bau.craque, 0.85)
if craque then
	local onde = vitrine.CFrame * CFrame.new(0, vitrine.Size.Y / 2, 0) * CFrame.Angles(0, math.pi, 0)
	craque:PivotTo(onde)
	craque.Parent = bau
	RunService.Heartbeat:Connect(function(dt)
		local longe = (workspace.CurrentCamera.CFrame.Position - onde.Position).Magnitude
		if longe < 120 then
			AnimaCraque.parado(craque, onde, os.clock(), dt, longe)
		end
	end)
end
