-- O chute zera e devolve a velocidade do personagem; se um boost foi comprado no meio, vale o novo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local V = require(ReplicatedStorage:WaitForChild("ChuteDeAura"):WaitForChild("ConfigVelocidade"))
local jogador = game:GetService("Players").LocalPlayer
local camera = workspace.CurrentCamera

camera:GetPropertyChangedSignal("CameraType"):Connect(function()
	local nivel = jogador:GetAttribute("Velocidade")
	local hum = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
	if nivel and hum and camera.CameraType == Enum.CameraType.Custom then
		hum.WalkSpeed = V.final(jogador, nivel)
	end
end)
