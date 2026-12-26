-- Renascimento e ilhas de treino. O poder pertence ao ServidorAreas.
-- Uma função direta, sem espera, altera poder e nível no mesmo ciclo do servidor.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local M = require(RS.ChuteDeAura.Clube)
local Config = require(RS.ChuteDeAura.Config)
local Cadeiras = require(RS.ChuteDeAuraAreas.ConfigCadeiras)
local R = {}
local visitas, viagens = {}, {}
local ajustar, iniciado

function R.ligarAreas(callback)
	ajustar = callback
end

local function personagem(p)
	local char = p.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and not hum.Sit and not p:GetAttribute("NaCadeira") then
		return char:FindFirstChild("HumanoidRootPart")
	end
end

local function livre(p,d)
	return d and not d.chute and not d.carregando and (d.revelando or 0)==0
		and os.clock() >= (d.ocupadoAte or 0) and personagem(p)
end

function R.renascer(p,d,n)
	if not ajustar or not livre(p,d) then return "Saia da cadeira e termine o chute antes de renascer." end
	if type(n)~="number" or n~=d.renascimentos or n<0 or n%1~=0 then return "Confira a meta atual." end
	local meta = M.meta(n)
	if not ajustar(p,meta,nil) then return `Você precisa de {meta} de poder para renascer.` end
	d.renascimentos = n+1
	p:SetAttribute("Renascimentos",n+1)
	return `Renascimento {n+1}! {M.titulo(n+1)} • treino x{M.treino(n+1)}`
end

local function sair(p)
	visitas[p] = nil
	p:SetAttribute("MundoTreino",nil)
	p:SetAttribute("GanhoIlha",nil)
end

local function ir(p,i)
	local raiz = personagem(p)
	local mundo = M.Mundos[i]
	if not raiz then return "Levante para viajar." end
	local alvo = if mundo then mundo.pos + Vector3.new(0,5,15) else Config.LocalChute + Vector3.new(0,4,7)
	sair(p)
	raiz.AssemblyLinearVelocity,raiz.AssemblyAngularVelocity = Vector3.zero,Vector3.zero
	p.Character:PivotTo(CFrame.new(alvo))
	if mundo then
		visitas[p] = {indice=i, raiz=raiz}
		p:SetAttribute("MundoTreino",i)
		return "Entre no círculo luminoso para treinar."
	end
	return "De volta ao campo!"
end

function R.viajar(p,d,i)
	if type(i)~="number" or i%1~=0 or i<0 or i>#M.Mundos then return "Destino inválido." end
	if not livre(p,d) then return "Termine o chute ou levante da cadeira para viajar." end
	if i>0 and (d.renascimentos or 0)<M.Mundos[i].nivel then return "Mundo ainda bloqueado." end
	local agora = os.clock()
	if agora-(viagens[p] or -10)<1 then return "Aguarde um instante." end
	viagens[p]=agora
	return ir(p,i)
end

-- O núcleo rende uma repetição por ciclo completo. A visita só nasce da
-- viagem autorizada acima. Não há remoto do cliente para entregar poder.
local function ciclo(p,v,agora)
	local m=M.Mundos[v.indice]
	local r=personagem(p)
	if not r or r~=v.raiz or (p:GetAttribute("Renascimentos") or 0)<m.nivel then sair(p) return end
	local dif=r.Position-m.pos
	if dif.Y < -9 and dif.Y > -65 and math.abs(dif.X)<100 and math.abs(dif.Z)<100 then
		ir(p,0)
		return
	end
	if dif.Magnitude>110 then sair(p) return end
	if math.abs(dif.Y)>6 or Vector2.new(dif.X,dif.Z).Magnitude>9 then
		v.proxima=nil
		p:SetAttribute("GanhoIlha",nil)
		return
	end
	v.proxima = v.proxima or agora + Cadeiras.Ritmo
	if ajustar and agora>=v.proxima then
		v.proxima=agora+Cadeiras.Ritmo
		local ganho=ajustar(p,nil,m.bonus)
		if ganho then p:SetAttribute("GanhoIlha",ganho) end
	end
end

local V,CF,A,rgb = Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local neon,liso = Enum.Material.Neon,Enum.Material.SmoothPlastic
local function construir(pasta,m,i)
	local mundo=Instance.new("Model")
	mundo.Name=m.nome
	mundo.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
	local solar = i==1
	local luz = m.cor
	local tom = if solar then rgb(255,227,131) else rgb(97,240,255)
	local relva = if solar then rgb(71,198,143) else rgb(58,56,123)
	local rocha = if solar then rgb(117,75,66) else rgb(43,31,76)
	local function parte(nome,tamanho,cf,cor,material,forma,colide)
		local p=Instance.new("Part")
		p.Name,p.Size,p.CFrame,p.Color,p.Material=nome,tamanho,CF(m.pos)*cf,cor,material or liso
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,colide==true,false,colide==true
		p.CastShadow=false
		if forma then p.Shape=forma end
		p.Parent=mundo
		return p
	end
	local function disco(cf,raio,h,cor,mat,colide)
		return parte("Disco",V(h,raio*2,raio*2),cf*A(0,0,math.pi/2),cor,mat,Enum.PartType.Cylinder,colide)
	end
	local function orb(cf,d,cor,mat)
		return parte("Orbe",d,cf,cor,mat,Enum.PartType.Ball)
	end
	local function placa(base,texto,y,cor)
		local gui=Instance.new("BillboardGui")
		gui.Size,gui.StudsOffsetWorldSpace,gui.MaxDistance=UDim2.fromScale(19,2.3),V(0,y,0),65
		gui.AlwaysOnTop,gui.Adornee=true,base
		local t=Instance.new("TextLabel")
		t.Size,t.Text,t.BackgroundTransparency=UDim2.fromScale(1,1),texto,1
		t.Font,t.TextColor3,t.TextScaled=Enum.Font.FredokaOne,cor,true
		local stroke=Instance.new("UIStroke")
		stroke.Color,stroke.Thickness,stroke.Parent=rgb(25,19,49),2,t
		t.Parent,gui.Parent=gui,base
	end
	-- Ilha central com platô, três anéis concêntricos e meia dúzia de ilhotas.
	orb(CF(0,-8,0),V(57,15,57),rocha)
	disco(CF(0,-2,0),30,3.9,relva,Enum.Material.Grass,true)
	disco(CF(0,-1.7,0),30.1,0.4,luz,neon)
	disco(CF(0,0,0),11,0.16,tom,neon)
	disco(CF(0,0.08,0),10.7,0.16,rocha)
	disco(CF(0,0.16,0),9.5,0.16,luz,neon)
	local centro=disco(CF(0,0.22,0),9,0.16,rocha,liso,true)
	placa(centro,`TREINO  ×{m.bonus}`,9,tom)
	local foco=orb(CF(0,12,-23),V(9,9,9),luz,neon)
	placa(foco,m.nome,6.5,Color3.new(1,1,1))
	for j=1,16 do
		local cf=A(0,j*math.pi/8,0)*CF(0,0,25)
		if j~=16 and j~=8 then
			if solar then
				parte("Palmeira",V(1,7,1),cf*CF(0,3.3,0)*A(0,0,0.12),rocha)
				for k=1,5 do
					local ramo=cf*CF(-0.9,7,0)*A(0,k*math.pi*0.4,0)
					orb(ramo*CF(0,0,2)*A(0.32,0,0),V(2.1,1,5.8),if k%2==0 then rgb(38,147,104) else rgb(128,218,80))
				end
				orb(cf*CF(-0.5,6,0),V(1.4,1.4,1.4),luz)
			else
				for k=-1,1 do
					local h=if k==0 then 7+j%4 else 3+j%4
					parte("Cristal",V(1.4,h,1.4),cf*CF(k*1.5,h/2,0)*A(0,0.5,-k*0.48),if k==0 then luz else tom,if k==0 then Enum.Material.Glass else Enum.Material.Ice)
				end
				orb(cf*CF(0,12+j%5,0),V(0.65,0.65,0.65),tom,neon)
			end
		end
		if j%2==1 then
			local ilha=cf*CF(0,(j%5-2)*6,24+j%4)
			orb(ilha,V(17,11,17),rocha)
			disco(ilha*CF(0,4,0),8,1.5,relva)
			orb(ilha*CF(0,8,0),V(4,5,4),luz,neon)
		end
		local arco=CF(0,12,-23)*A(0,0,j*math.pi/8)*CF(0,6.8,0)
		parte("Coroa",V(1,if solar then 3 else 1,1),arco,tom,neon)
	end
	local volta=disco(CF(0,0,24),3,0.2,tom,neon)
	placa(volta,"VOLTAR AO CAMPO",4,Color3.new(1,1,1))
	local prompt=Instance.new("ProximityPrompt")
	prompt.ActionText,prompt.MaxActivationDistance,prompt.RequiresLineOfSight="Voltar ao campo",7,false
	prompt.KeyboardKeyCode=Enum.KeyCode.F
	prompt.Parent=volta
	prompt.Triggered:Connect(function(p)
		local v=visitas[p]
		if v and v.indice==i and personagem(p)==v.raiz and (v.raiz.Position-volta.Position).Magnitude<=10 then ir(p,0) end
	end)
	mundo.Parent=pasta
end

function R.iniciar()
	if iniciado then return end
	iniciado=true
	local pasta=Instance.new("Folder")
	pasta.Name="IlhasRenascimento"
	for i,m in M.Mundos do construir(pasta,m,i) end
	pasta.Parent=workspace
	Players.PlayerRemoving:Connect(function(p) visitas[p],viagens[p]=nil,nil end)
	task.spawn(function()
		while pasta.Parent do
			task.wait(0.1)
			local agora=os.clock()
			for p,v in visitas do ciclo(p,v,agora) end
		end
	end)
end
return R
