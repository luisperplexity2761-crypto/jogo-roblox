-- Eventos globais do servidor. A programação, os nomes e as durações
-- ficam em Clube. Os efeitos de cada chute são aplicados pelo Servidor.
local Cristais=require(script.Parent.Parent:WaitForChild("SistemaAuras"):WaitForChild("Cristais"))
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local pasta=game.ReplicatedStorage:WaitForChild("ChuteDeAura")
local C=require(pasta.Clube)
local Config=require(pasta.Config)
local Areas=require(game.ReplicatedStorage.ChuteDeAuraAreas.ConfigAreas)
local avisos=pasta.Remotos.Evento
local Donos=require(script.Parent.Donos)
local Festival={}
local rng=Random.new()
local rgb,V=Color3.fromRGB,Vector3.new
local cores={rgb(255,103,44),rgb(37,255,133),rgb(255,213,54),rgb(187,95,255),rgb(79,213,255),rgb(255,79,104),rgb(255,201,31)}
local function agora() return workspace:GetServerTimeNow() end
local execucao,ativa,prova
local function placa(p,texto,cor)
	local g=Instance.new("BillboardGui")
	g.Size=UDim2.fromScale(25,3.4)
	g.StudsOffsetWorldSpace=V(0,4,0)
	g.MaxDistance=140
	g.LightInfluence=0
	g.Parent=p
	local t=Instance.new("TextLabel")
	t.Size=UDim2.fromScale(1,1)
	t.TextScaled,t.BackgroundTransparency=true,1
	t.TextColor3,t.Text,t.Font=cor,texto,Enum.Font.FredokaOne
	t.Parent=g
	local b=Instance.new("UIStroke")
	b.Color,b.Thickness=rgb(18,16,41),2.8
	b.Parent=t
end
local function peca(pai,nome,forma,pos,tam,cor)
	local p=Instance.new("Part")
	p.Name,p.Shape,p.Size=nome,forma,tam
	p.Anchored,p.CanTouch,p.CanCollide,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.CFrame,p.Material,p.Color=pos,Enum.Material.Neon,cor
	p.Parent=pai
	return p
end
local function faiscas(p,cor,quantos)
	local f=Instance.new("ParticleEmitter")
	f.Texture="rbxasset://textures/particles/sparkles_main.dds"
	f.Size=NumberSequence.new(1.1,0)
	f.Color=ColorSequence.new(cor,rgb(255,250,220))
	f.Rate,f.LightEmission,f.Lifetime=quantos,0.75,NumberRange.new(0.5,1.3)
	f.Speed=NumberRange.new(3,9)
	f.SpreadAngle=Vector2.new(31,31)
	f.Parent=p
	return f
end
local function cenario(s)
	local id,cor=s.id,cores[s.id]
	local nome=C.Eventos[id][1]
	for i in Areas.Areas do
		local localGol=Areas.localChute(i)-V(0,0,Config.Comprimento)
		for lado=-1,1,2 do
			local base=peca(s.pasta,"Chama",Enum.PartType.Cylinder,CFrame.new(localGol+V(lado*22,12,-1))*CFrame.Angles(0,0,math.pi/2),V(0.55,2.8,2.8),cor)
			faiscas(base,cor,14)
		end
		local marco=peca(s.pasta,"Festival",Enum.PartType.Ball,CFrame.new(localGol+V(0,18,-1)),V(1,1,1),cor)
		marco.Transparency=1
		placa(marco,nome,cor)
		if id==4 then
			local centro=CFrame.new(localGol+V(0,49,-56))*CFrame.Angles(0,math.pi/2,0)
			peca(s.pasta,"Coroa",Enum.PartType.Cylinder,centro,V(1,37,37),cor)
			peca(s.pasta,"Eclipse",Enum.PartType.Cylinder,centro,V(2,34,34),rgb(17,8,31))
		end
	end
end

-- O prêmio só existe depois da aterrissagem. Cada posição tem um único
-- coletável e o servidor confere dono do personagem, distância e prazo.
local function soltar(s,lugar,jogadores,publicar)
	if s.vagas[lugar] then return end
	local moeda=s.id==7
	local cor=cores[s.id]
	local alvo=CFrame.new(400+(lugar-6)*12,2.35,if lugar%2==1 then 34 else 43)
	local inicio=alvo+V(if moeda then 0 else 14,54,0)
	local p=peca(s.pasta,if moeda then "Moeda" else "Meteoro",if moeda then Enum.PartType.Cylinder else Enum.PartType.Block,inicio,
		if moeda then V(0.56,3.8,3.8) else V(2.65,2.65,2.65),cor)
	s.vagas[lugar]=p
	local giro=if moeda then CFrame.Angles(0,math.rad(68),0) else CFrame.Angles(0.7,0.82,0.7)
	local f=faiscas(p,cor,21)
	f.Lifetime=NumberRange.new(0.26,0.55)
	local t=TweenService:Create(p,TweenInfo.new(1.2,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{CFrame=alvo*giro})
	t.Completed:Once(function(estado)
		if ativa~=s or not p.Parent or estado~=Enum.PlaybackState.Completed then return end
		f.Rate=5
		f:Emit(10)
		if moeda then
			p.Material=Enum.Material.Metal
			peca(p,"Face",Enum.PartType.Cylinder,p.CFrame,V(0.60,3,3),rgb(255,222,69))
		else
			peca(p,"Crosta",Enum.PartType.Block,p.CFrame*CFrame.Angles(0,0.5,0),V(3.05,2.35,3.05),rgb(100,40,30)).Material=Enum.Material.Slate
		end
		local prompt=Instance.new("ProximityPrompt")
		prompt.ObjectText=if moeda then "+75 moedas" else "+"..Cristais.Meteoro.." cristais"
		prompt.ActionText="Coletar"
		prompt.KeyboardKeyCode=Enum.KeyCode.F
		prompt.MaxActivationDistance=9
		prompt.RequiresLineOfSight=false
		prompt.Parent=p
		prompt.Triggered:Connect(function(player)
			local d=jogadores[player]
			local char=player.Character
			local hum=char and char:FindFirstChildOfClass("Humanoid")
			local root=char and char:FindFirstChild("HumanoidRootPart")
			local agoraS=agora()
			if ativa~=s or agoraS>=s.fim or s.vagas[lugar]~=p or not d then return end
			if not root or not hum or hum.Health<=0 or (root.Position-p.Position).Magnitude>10 then return end
			if agoraS-(s.ultimo[player] or 0)<0.42 then return end
			s.ultimo[player]=agoraS
			s.vagas[lugar]=nil
			local premio=prompt.ObjectText
			p:Destroy()
			if moeda then d.moedas+=75 else Cristais.somar(d,Cristais.Meteoro) end
			publicar(player)
			avisos:FireClient(player,"Aviso",premio)
		end)
	end)
	t:Play()
end

local function anunciarLider(s)
	local melhor,valor=nil,-1
	for player,pontos in s.placar do
		if player.Parent==Players and pontos>valor then melhor,valor=player,pontos end
	end
	if melhor then
		pasta:SetAttribute("LiderEvento",melhor.Name.." • "..Areas.curto(valor))
	else
		pasta:SetAttribute("LiderEvento","")
	end
	return melhor
end

function Festival.gol(player,impacto)
	local s=ativa
	if not s or s.id~=5 or agora()>=s.fim or player:GetAttribute("ModoTeste") or Donos.foraDoTop(player.UserId) then return end
	if impacto>(s.placar[player] or -1) then
		s.placar[player]=impacto
		anunciarLider(s)
	end
end

function Festival.iniciar(jogadores,publicar,rodadaGigante)
	if execucao then return end
	execucao=true
	local proximo=agora()+C.Primeiro
	local function inativo()
		pasta:SetAttribute("LiderEvento","")
		pasta:SetAttribute("EventoFim",proximo)
		pasta:SetAttribute("EventoId",0)
	end
	inativo()
	Players.PlayerRemoving:Connect(function(player)
		local s=ativa
		if s and s.placar[player] then
			s.placar[player]=nil
			anunciarLider(s)
		end
	end)
	-- Somente o servidor do Studio pode solicitar uma rodada manual.
	if Run:IsStudio() then
		local teste=Instance.new("BindableEvent")
		teste.Name="Testar"
		teste.Event:Connect(function(id,duracao)
			if id==0 or C.Eventos[id] then
				prova={id=id,duracao=math.clamp(tonumber(duracao) or 15,2,600)}
			end
		end)
		teste.Parent=script
	end
	local function rodar(s)
		cenario(s)
		if s.id==3 then rodadaGigante() return end
		local chuva=s.id==1 or s.id==7
		local nova=0
		avisos:FireAllClients("Faixa",C.Eventos[s.id][1].." • "..C.Eventos[s.id][2])
		while agora()<s.fim and not prova do
			if chuva and agora()>=nova then
				local livres={}
				for i=1,11 do if not s.vagas[i] then table.insert(livres,i) end end
				if #livres>0 then soltar(s,livres[rng:NextInteger(1,#livres)],jogadores,publicar) end
				nova=agora()+0.85
			end
			task.wait(0.15)
		end
		if not prova and s.id==5 then
			local vencedor=anunciarLider(s)
			local d=vencedor and jogadores[vencedor]
			if d then
				d.moedas+=1000
				Cristais.somar(d,Cristais.Copa)
				publicar(vencedor)
				avisos:FireAllClients("Faixa",vencedor.Name.." venceu a Copa! +1.000 moedas e +"..Cristais.Copa.." cristais")
				return
			end
		end
		avisos:FireAllClients("Faixa",C.Eventos[s.id][1].." terminou!")
	end
	task.spawn(function()
		local fila,anterior={},0
		while true do
			while not prova and agora()<proximo do task.wait(0.25) end
			local id,duracao
			if prova then
				id,duracao=prova.id,prova.duracao
				prova=nil
			else
				-- Sorteio sem reposição. Todos os ligados aparecem antes de repetir.
				if #fila==0 then
					for i,e in C.Eventos do if not e.desligado then table.insert(fila,i) end end
				end
				local pos=rng:NextInteger(1,#fila)
				if #fila>1 and fila[pos]==anterior then pos=pos%#fila+1 end
				id,duracao=table.remove(fila,pos),C.Duracao
				anterior=id
			end
			proximo=agora()+C.Intervalo
			if id~=0 then
				local s={id=id,fim=agora()+(if id==3 then Config.GiganteDuracao else duracao),vagas={},ultimo={},placar={},pasta=Instance.new("Folder")}
				s.pasta.Name="Festival"
				s.pasta.Parent=workspace
				ativa=s
				pasta:SetAttribute("EventoFim",s.fim)
				pasta:SetAttribute("EventoId",s.id)
				local ok,erro=xpcall(rodar,debug.traceback,s)
				ativa=nil
				s.pasta:Destroy()
				if not ok then warn("[Festival] "..tostring(erro)) end
			end
			inativo()
		end
	end)
end
return Festival