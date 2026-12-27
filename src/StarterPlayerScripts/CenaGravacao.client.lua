-- Teclas para gravar a cena do gol no angulo com a entrada do craque (ChuteDeAura.CenaGol). So funciona para quem tem o Painel do dono, ou no Studio.
--   K: cena com a camera de cinema      L: so a animacao no estadio, para filmar com a sua camera (sem o espaco)
--   J: mostra ou esconde os textos      K ou L de novo: para a cena
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local pg = Players.LocalPlayer:WaitForChild("PlayerGui")

local function podeUsar(): boolean
	return RunService:IsStudio() or pg:FindFirstChild("PainelDono") ~= nil
end

UserInputService.InputBegan:Connect(function(tecla, usada)
	local k = tecla.KeyCode
	if usada or (k ~= Enum.KeyCode.K and k ~= Enum.KeyCode.L and k ~= Enum.KeyCode.J) or not podeUsar() then
		return
	end
	local Cena = require(ReplicatedStorage:WaitForChild("ChuteDeAura"):WaitForChild("CenaGol")) :: any
	if k == Enum.KeyCode.J then
		Cena.textos()
	elseif Cena.rodando() then
		Cena.parar()
	else
		local ok, motivo = Cena.tocar(k == Enum.KeyCode.K)
		if not ok then
			warn("[CenaGravacao] a cena nao abriu: " .. tostring(motivo))
		end
	end
end)
