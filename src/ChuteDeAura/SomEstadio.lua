-- Efeitos locais. Uma unica instancia compartilhada por todos os clientes Luau deste jogador.
local S = {}
local Players = game:GetService("Players")
local Tween = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local ligado = true
local movimento,fx,musica
local volumes={Geral=90,Musica=48,Efeitos=85}
function S.volume(id) return volumes[id] end
function S.ganho()
	return volumes.Geral*volumes.Efeitos/10000*1.85
end
function S.ajustar(id,n)
	if not volumes[id] or type(n)~="number" or n~=n then return end
	volumes[id]=math.clamp(math.round(n),0,100)
	ligado=S.ganho()>0
	if fx then fx.Volume=S.ganho() end
	if movimento then movimento.Volume=.38*S.ganho() end
	if musica then musica.Volume=volumes.Geral*volumes.Musica/10000*1.65 end
end
local fontes = {
	bola = {"9119327493", "action_jump_land.mp3", -4, -17},
	toque = {"88442833509532", "volume_slider.ogg", -3, -7},
	bolha = {"106984966606682", "action_jump.mp3", -3, -10},
	brilho = {"volume_slider.ogg", nil, -1, -5},
	ar = {"80984744279155", "action_get_up.mp3", -4, -14},
	publico = {"9120974507", nil, -5, -12},
	tecido = {"action_get_up.mp3", nil, -3, -12},
	passo = {"action_jump_land.mp3", nil, -5, -16},
	ferro = {"9116673771", "action_jump_land.mp3", -3, -11},
}
-- Fonte, volume, velocidade, intervalo minimo, duracao e prioridade.
local efeitos = {
	chute    = {"bola", .31, .87, .22, .38, 5},
	bate     = {"passo", .11, .89, .21, .20, 1},
	anel     = {"brilho", .082, 1.14, .14, .17, 2},
	racha    = {"bolha", .095, .76, .18, .14, 1},
	casca    = {"bolha", .11, 1.07, .19, .14, 2},
	explode  = {"ar", .13, 1.14, .50, .49, 2},
	torcida  = {"publico", .115, 1, 3.5, 2.2, 2},
	rede     = {"tecido", .16, .94, .28, .36, 2},
	fogos    = {"bolha", .065, 1.22, .48, .12, 1},
	abre     = {"brilho", .13, 1.01, .38, .31, 3},
	quebra   = {"ar", .14, 1.24, .46, .42, 2},
	peso     = {"passo", .13, .8, .45, .24, 1},
	ferro    = {"ferro", .10, 1.05, .45, .34, 1}, -- placas da cadeira extensora batendo
	perfeito = {"brilho", .115, 1.22, .32, .26, 3},
	carga    = {"tecido", .105, 1.24, .27, .23, 1},
	clique   = {"toque", .135, .96, .065, .065, 4},
	dinheiro = {"brilho", .18, 1.32, .32, .41, 5},
}
local canais,ultimos = {},{}
local function ligar(a,b)
	local w=Instance.new("Wire")
	w.SourceInstance,w.TargetInstance,w.Parent=a,b,a
end
local function uri(id)
	return (if tonumber(id) then "rbxassetid://" else "rbxasset://sounds/")..id
end
local function parar(c)
	c.versao+=1
	if c.fade then c.fade:Cancel() end
	if c.curva then c.curva:Cancel() end
	c.a.Volume=0
	c.a:Stop()
	c.fim=0
end
local function fade(c,vol,duracao)
	if c.fade then c.fade:Cancel() end
	c.fade=Tween:Create(c.a,TweenInfo.new(duracao,Enum.EasingStyle.Sine),{Volume=vol})
	c.fade:Play()
end
function S.ativo() return ligado end
function S.ativar(valor) S.ajustar("Efeitos",if valor then 85 else 0) end
function S.tocar(nome,tom)
	local v=efeitos[nome]
	if not ligado or not v then return false end
	local c=canais[v[1]]
	local agora=os.clock()
	if not c or not c.a.IsReady or agora-(ultimos[nome] or -10)<v[4] then return false end
	if c.fim>agora and (c.prio>v[6] or agora-c.inicio<.085 and c.prio>=v[6]) then return false end
	local total,menor=0,nil
	for _,outro in canais do
		if outro~=c and outro.fim>agora then
			total+=1
			if not menor or outro.prio<menor.prio then menor=outro end
		end
	end
	if total>=3 then
		if menor.prio>=v[6] then return false end
		parar(menor)
	end
	parar(c)
	local versao=c.versao
	local a=c.a
	local vol=v[2]
	local dur=v[5]
	ultimos[nome]=agora
	c.inicio,c.fim,c.prio=agora,agora+dur,v[6]
	a.PlaybackSpeed=v[3]*math.clamp(tom or 1,.83,1.19)
	a.TimePosition=0
	a.Volume=if nome=="clique" then vol elseif nome=="chute" then vol*.58 else vol*.35
	a:Play()
	if nome~="clique" then fade(c,vol,if nome=="torcida" then .23 else .022) end
	if nome=="dinheiro" then
		-- Um unico brilho ascendente, independentemente de quantas cedulas aparecem.
		c.curva=Tween:Create(a,TweenInfo.new(.12,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{PlaybackSpeed=1.68})
		c.curva:Play()
	end
	local queda=if nome=="torcida" then .65 else math.min(.16,dur*.42)
	task.delay(dur-queda,function() if c.versao==versao then fade(c,0,queda) end end)
	task.delay(dur,function() if c.versao==versao then parar(c) end end)
	return true
end
if not RunService:IsClient() or not player then return S end
local pasta=Instance.new("Folder")
pasta.Name="EfeitosChuteDeAura"
pasta.Parent=game:GetService("SoundService")
local saida=Instance.new("AudioDeviceOutput",pasta)
fx=Instance.new("AudioFader",pasta)
fx.Name="Efeitos"
musica=Instance.new("AudioFader",pasta)
musica.Name="Musica"
ligar(fx,saida)
ligar(musica,saida)
S.ajustar("Geral",volumes.Geral)
task.spawn(function()
	local iniciar=require(script.Parent:WaitForChild("LoFi"))
	iniciar(musica)
end)
for nome,f in fontes do
	local a=Instance.new("AudioPlayer")
	a.Name,a.Volume,a.Asset=nome,0,uri(f[1])
	a.Parent=pasta
	local eq=Instance.new("AudioEqualizer",pasta)
	eq.Name,eq.MidGain,eq.HighGain=nome.."EQ",f[3],f[4]
	ligar(a,eq)
	ligar(eq,fx)
	canais[nome]={a=a,versao=0,fim=0,prio=0,inicio=0}
	if f[2] then task.delay(6,function()
		if a.Parent and not a.IsReady then a.Asset=uri(f[2]) end
	end) end
end
local anterior=player:GetAttribute("Moedas")
player:GetAttributeChangedSignal("Moedas"):Connect(function()
	local atual=player:GetAttribute("Moedas")
	if anterior and atual and atual>anterior then S.tocar("dinheiro") end
	anterior=atual
end)
-- Activated inclui toque, mouse e controle. Uma conexao por botao, mesmo apos reparentear.
local vistos=setmetatable({},{__mode="k"})
local function observar(b)
	if not b:IsA("GuiButton") or vistos[b] then return end
	vistos[b]=true
	b.Activated:Connect(function()
		if b:GetAttribute("SemClique") or b:FindFirstAncestor("EmoteMenu") then return end
		S.tocar("clique")
	end)
end
task.spawn(function()
	local pg=player:WaitForChild("PlayerGui")
	pg.DescendantAdded:Connect(observar)
	for _,b in pg:GetDescendants() do observar(b) end
end)
-- Atenua apenas os sons padrao de movimento, sem alterar musica, voz ou outros emissores.
local function personagem(char)
	local root=char:WaitForChild("HumanoidRootPart",10)
	if not root then return end
	local function ajustar(s)
		if not s:IsA("Sound") or not s.SoundId:match("^rbxasset://sounds/") or s.SoundGroup then return end
		if not movimento then
			movimento=Instance.new("SoundGroup")
			movimento.Name="MovimentoChuteDeAura"
			movimento.Volume=.38*S.ganho()
			movimento.Parent=game:GetService("SoundService")
		end
		s.SoundGroup=movimento
	end
	root.ChildAdded:Connect(function(s) task.defer(ajustar,s) end)
	for _,s in root:GetChildren() do ajustar(s) end
end
player.CharacterAdded:Connect(personagem)
if player.Character then task.spawn(personagem,player.Character) end
return S
