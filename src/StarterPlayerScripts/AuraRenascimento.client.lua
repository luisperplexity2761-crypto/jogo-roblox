-- Título e aura replicados pelo nível. A arte é só local e acompanha respawns.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local M=require(RS:WaitForChild("ChuteDeAura"):WaitForChild("Clube"))
local function texto(base,nome,mensagem,cor,altura)
	local g=Instance.new("BillboardGui")
	g.Name,g.Size,g.StudsOffsetWorldSpace=nome,UDim2.fromScale(6.6,0.86),Vector3.new(0,altura,0)
	g.MaxDistance,g.AlwaysOnTop,g.Adornee=58,true,base
	g.Size=UDim2.fromOffset(152,23)
	local t=Instance.new("TextLabel")
	t.Name,t.BackgroundTransparency,t.Size="Rotulo",1,UDim2.fromScale(1,1)
	t.Text,t.Font,t.TextColor3,t.TextScaled=mensagem,Enum.Font.FredokaOne,cor,true
	local s=Instance.new("UIStroke")
	s.Thickness,s.Color,s.Parent=2,Color3.fromRGB(21,17,42),t
	t.Parent,g.Parent=g,base
end

local function atualizar(p)
	local char=p.Character
	local raiz=char and char:FindFirstChild("HumanoidRootPart")
	if not raiz then return end
	local n=p:GetAttribute("Renascimentos") or 0
	local antigo=raiz:FindFirstChild("Ascensao")
	if antigo and antigo:GetAttribute("Nivel")==n then return end
	if antigo then antigo:Destroy() end
	if n<1 then return end
	local cor=if n>=3 then Color3.fromRGB(173,136,255) else Color3.fromRGB(255,194,57)
	local a=Instance.new("Attachment")
	a.Name,a.Position="Ascensao",Vector3.new(0,-2.3,0)
	a:SetAttribute("Nivel",n)
	local brilho=Instance.new("ParticleEmitter")
	brilho.Name="Estrelas"
	brilho.Texture="rbxasset://textures/particles/sparkles_main.dds"
	brilho.Color=ColorSequence.new(cor,branco)
	brilho.LightEmission,brilho.LightInfluence=0.85,0
	brilho.Speed,brilho.Lifetime=NumberRange.new(2.1,4),NumberRange.new(0.55,1.25)
	brilho.SpreadAngle=Vector2.new(39,39)
	brilho.Size=NumberSequence.new(0.58,0)
	brilho.Rate=if n>=3 then 14 else 8
	brilho.Parent=a
	local pulso=brilho:Clone()
	pulso.Name,pulso.Rate="Chute",0
	pulso.Lifetime,pulso.Speed,pulso.SpreadAngle=NumberRange.new(0.28,0.49),NumberRange.new(9,17),Vector2.new(84,84)
	pulso.Size=NumberSequence.new(1.3,0)
	pulso.Parent=a
	texto(a,"Titulo",M.titulo(n).."  •  R"..n,cor,6.55)
	a.Parent=raiz
end
local function observar(p)
	p:GetAttributeChangedSignal("Renascimentos"):Connect(function() atualizar(p) end)
	p:GetAttributeChangedSignal("Chutando"):Connect(function()
		local t=p:GetAttribute("Chutando")
		if type(t)~="number" then return end
		local char=p.Character
		task.delay(math.clamp(t-workspace:GetServerTimeNow(),0,1),function()
			local a=char and char:FindFirstChild("Ascensao",true)
			if a and a:FindFirstChild("Chute") then a.Chute:Emit(25) end
		end)
	end)
end
Players.PlayerAdded:Connect(observar)
for _,p in Players:GetPlayers() do observar(p) end
-- Também atende personagens que saem e entram no raio de streaming.
while true do
	task.wait(0.65)
	for _,p in Players:GetPlayers() do atualizar(p) end
	end
