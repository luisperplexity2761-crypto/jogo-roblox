-- Guia de quem acabou de chegar: treina ate passar o goleiro, vai ao circulo e chuta. Depois some para sempre.
-- Quem decide que acabou e o servidor (Extras, atributo GuiaFeito).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local jogador = Players.LocalPlayer
while jogador:GetAttribute("GuiaFeito") == nil do -- espera o progresso carregar
	task.wait(0.2)
end
if jogador:GetAttribute("GuiaFeito") then
	return
end

local jogo = ReplicatedStorage:WaitForChild("ChuteDeAura")
local Config = require(jogo:WaitForChild("Config"))
local Areas = require(ReplicatedStorage:WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))
local OURO = Color3.fromRGB(255, 215, 70)

local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end
local gui = novo("ScreenGui", { Name = "GuiaInicial", ResetOnSpawn = false, DisplayOrder = 4, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = false }, jogador:WaitForChild("PlayerGui"))
local fala = novo("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.24), AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(),
	BackgroundColor3 = Color3.fromRGB(12, 12, 30), BackgroundTransparency = 0.1, TextColor3 = OURO, TextSize = 26, TextWrapped = true, Text = "",
	FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy),
}, gui)
local limite = novo("UISizeConstraint", {}, fala)
novo("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, fala)
novo("UICorner", { CornerRadius = UDim.new(0, 14) }, fala)
novo("UIStroke", { Color = OURO, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, fala)

-- faixa no chao ate o circulo e uma seta em cima dele
local alvo = novo("Part", { Name = "GuiaAlvo", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, Position = Config.LocalChute + Vector3.new(0, 0.6, 0) }, workspace)
local fim = novo("Attachment", {}, alvo)
local inicio = Instance.new("Attachment")
inicio.Name, inicio.Position = "GuiaInicio", Vector3.new(0, -2.2, 0)
local faixa = novo("Beam", {
	Attachment0 = inicio, Attachment1 = fim, Width0 = 1.2, Width1 = 1.2, FaceCamera = true, Segments = 1,
	Color = ColorSequence.new(OURO), LightEmission = 0.6, LightInfluence = 0, Transparency = NumberSequence.new(0.25),
}, alvo)
local placa = novo("BillboardGui", { Size = UDim2.fromScale(5, 5), StudsOffsetWorldSpace = Vector3.new(0, 9, 0), AlwaysOnTop = true, LightInfluence = 0 }, alvo)
novo("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextScaled = true, Text = "▼", TextColor3 = OURO, Font = Enum.Font.GothamBlack }, placa)

local function passo(raiz): (string, boolean)
	local poder, goleiro = jogador:GetAttribute("Poder") or 0, Areas.Areas[1].goleiro
	local sentado = jogador:GetAttribute("NaCadeira")
	if (jogador:GetAttribute("Gols") or 0) == 0 and poder < goleiro then
		-- com menos forca que o goleiro ele sempre defende: treinar vem antes do primeiro chute
		if sentado then
			return `Toque quando a barra passar no verde: vale o dobro! Poder {math.floor(poder)}/{goleiro}`, false
		end
		return `O goleiro tem força {goleiro} e você tem {math.floor(poder)}. Toque em TREINAR!`, false
	elseif (jogador:GetAttribute("Gols") or 0) == 0 then
		if sentado then
			return "Você já está mais forte que o goleiro! Toque em SAIR e vá chutar.", false
		end
		if ((raiz.Position - Config.LocalChute) * Vector3.new(1, 0, 1)).Magnitude > Config.DistanciaMaxima then
			return "Siga a seta até o círculo!", true
		end
		local modo = UserInputService.PreferredInput
		local tecla = if modo == Enum.PreferredInput.Touch then "o botão azul" elseif modo == Enum.PreferredInput.Gamepad then "[X]" else "[E]"
		return `Segure {tecla} e solte quando a barra chegar no VERDE!`, false
	end
	return if sentado then "Continue treinando: cada repetição aumenta seu poder!" else "Golaço! Toque em TREINAR para seu chute ficar mais forte.", false
end
local function medir()
	fala.TextSize = math.clamp(math.floor(gui.AbsoluteSize.Y / 32), 15, 30)
	limite.MaxSize = Vector2.new(gui.AbsoluteSize.X * 0.52, math.huge)
end

while not jogador:GetAttribute("GuiaFeito") do
	local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
	local tela = gui.Parent and gui.Parent:FindFirstChild("ChuteDeAura")
	local livre = raiz ~= nil and workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable
	local mostrarSeta = false
	if raiz then
		inicio.Parent = raiz
		fala.Text, mostrarSeta = passo(raiz)
	end
	medir()
	gui.Enabled = livre and not (tela and tela:GetAttribute("JanelaAberta"))
	faixa.Enabled, placa.Enabled = mostrarSeta and livre, mostrarSeta and livre
	task.wait(0.15)
end

alvo:Destroy()
inicio:Destroy()
medir()
gui.Enabled = true
local proxima = Areas.Areas[2]
fala.Text = `Pronto! Junte {proxima.preco} moedas para abrir {proxima.nome}. E pegue seu prêmio do dia em Prêmios!`
task.wait(8)
gui:Destroy()
