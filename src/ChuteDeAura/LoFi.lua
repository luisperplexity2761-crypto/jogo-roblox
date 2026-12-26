-- Fim de Treino • versão instrumental da faixa original. 16 compassos, 80 BPM.
-- O timbre tonal local tem fundamental próxima de 392 Hz. Sem envio de áudio.
local RunService=game:GetService("RunService")
local compassos={
	{38,57,61,62,66}, {35,57,61,62,66},
	{40,55,59,62,66}, {33,55,59,61,66},
}
local respostas={{69,66,64},{66,62,59},{67,66,64},{62,61,59}}
local function fio(a,b)
	local w=Instance.new("Wire")
	w.SourceInstance,w.TargetInstance,w.Parent=a,b,a
end
return function(bus)
	local pasta=Instance.new("Folder")
	pasta.Name="FimDeTreino"
	pasta.Parent=bus
	local eq=Instance.new("AudioEqualizer",pasta)
	eq.HighGain,eq.MidGain=-11,-2
	fio(eq,bus)
	local canais={}
	for i=1,11 do
		local a=Instance.new("AudioPlayer")
		a.Name=if i==1 then "Baixo" elseif i==9 then "Caixa" elseif i==10 then "Textura" elseif i==11 then "Bumbo" else "Tecla"..i
		a.Asset="rbxasset://sounds/"..(if i==9 then "action_jump_land.mp3" elseif i==10 then "action_get_up.mp3" else "volume_slider.ogg")
		a.Volume=0 a.Parent=pasta
		fio(a,eq)
		canais[i]=a
	end
	local tempo=.75
	local function nota(i,midi,volume,duracao,ataque)
		local a=canais[i]
		if not a.IsReady or bus.Volume<=0 then return end
		a.Volume=0
		a.PlaybackSpeed=if i==9 then 1.26 elseif i==10 then 2.4 else 2^((midi-67)/12)
		a.TimePosition=0
		a:Play()
		local tween=game:GetService("TweenService")
		tween:Create(a,TweenInfo.new(ataque,Enum.EasingStyle.Sine),{Volume=volume}):Play()
		task.delay(ataque+.018,function()
			if not a.Parent then return end
			tween:Create(a,TweenInfo.new(duracao,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Volume=0}):Play()
		end)
	end
	local inicio=os.clock()+.65
	local anterior=-1
	local conexao
	conexao=RunService.Heartbeat:Connect(function()
		if not pasta.Parent then conexao:Disconnect() return end
		local passo=math.floor((os.clock()-inicio)/(tempo/4))
		if passo<0 or passo==anterior then return end
		anterior=passo
		if bus.Volume<=0 then return end
		local bar=math.floor(passo/16)%16
		local beat=passo%16
		local idx=bar%4+1
		local base=compassos[idx]
		if beat==0 then
			nota(1,base[1],.19,2.25,.075)
			for i=2,5 do nota(i,base[i],if i==5 then .056 else .072,.92,.07) end
		elseif beat==8 then
			nota(1,base[1]+12,.077,.76,.047)
			nota(6,base[3],.044,.48,.047)
		end
		if beat==0 or beat==10 then nota(11,36,.108,.18,.012) end
		if beat==4 or beat==12 then nota(9,0,.078,.105,.014) end
		if beat%4==2 and bar%4~=3 then nota(10,0,.032,.085,.025) end
		if bar>=4 and (bar<12 or bar%2==0) then
			if beat==3 then nota(7,respostas[idx][1],.064,.39,.036) end
			if beat==7 then nota(8,respostas[idx][2],.051,.38,.046) end
			if beat==11 and bar>=8 then nota(7,respostas[idx][3],.052,.43,.034) end
		end
	end)
end
