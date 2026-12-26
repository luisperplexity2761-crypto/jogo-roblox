-- Novas janelas seguem a escala e os controles da interface original.
local Players=game:GetService("Players")
local p=Players.LocalPlayer
local pasta=script.Parent
local C=require(pasta.Config)
local M=require(pasta.Clube)
local TimeUI=require(pasta.TimeUI)
local rgb=Color3.fromRGB
local ouro,azul,verde,cinza=rgb(255,204,77),rgb(50,153,238),rgb(28,184,104),rgb(81,92,118)
local Central={}
function Central.iniciar(janela,ui,botao,fonte,cores,botoes)
	local r,lista=janela("renascer","RENASCIMENTO","coroa",cores.dourado)
	local t,time=janela("time","MEU TIME","estrela",cores.roxo)
	local e,eventos=janela("eventos","EVENTOS DO SERVIDOR","presente",cores.azul)
	local function linha(pai,n,h,cor)
		local f=Instance.new("Frame")
		f.Name="Linha"..n
		f.LayoutOrder=n
		f.Size=UDim2.new(1,-10,0,h)
		f.BackgroundColor3=rgb(21,31,54)
		Instance.new("UICorner",f).CornerRadius=UDim.new(0,14)
		local tr=Instance.new("UIStroke",f)
		tr.Color,tr.Thickness=cor or rgb(74,98,125),2
		f.Parent=pai
		return f
	end
	local function texto(pai,msg,x,y,w,h,tam,cor)
		local f=Instance.new("TextLabel")
		f.Size,f.Position=UDim2.fromOffset(w,h),UDim2.fromOffset(x,y)
		f.Text,f.FontFace,f.TextSize=msg,fonte,tam
		f.BackgroundTransparency,f.TextWrapped=1,true
		f.TextXAlignment,f.TextColor3=Enum.TextXAlignment.Left,cor or Color3.new(1,1,1)
		f.Parent=pai
		return f
	end
	local function acao(f,nome,titulo,cor,fn)
		local b=botao(f,{Name=nome,Text=titulo,Size=UDim2.fromOffset(204,61),Position=UDim2.new(1,-222,0.5,-30)},cor,19)
		b.Activated:Connect(fn)
		return b
	end
	local remoto
	local topo=linha(lista,1,145,ouro)
	local titulo=texto(topo,"",18,6,475,35,24,ouro)
	local poder=texto(topo,"",18,42,468,25,18)
	local trilho=Instance.new("Frame",topo)
	trilho.Position,trilho.Size=UDim2.fromOffset(18,76),UDim2.fromOffset(444,12)
	trilho.BackgroundColor3=cinza
	Instance.new("UICorner",trilho)
	local cheio=Instance.new("Frame",trilho)
	cheio.BackgroundColor3=ouro
	Instance.new("UICorner",cheio)
	local dica=texto(topo,"",18,92,680,46,16)
	local confirmar
	local function nivel() return p:GetAttribute("Renascimentos") or 0 end
	local render
	local b=acao(topo,"Renascer","RENASCER",verde,function()
		if not remoto or (p:GetAttribute("Poder") or 0)<M.meta(nivel()) then return end
		if confirmar==nivel() then
			remoto:FireServer("Renascer",confirmar)
			confirmar=nil
			r.Visible=false
		else
			confirmar=nivel()
			render()
		end
	end)
	local info=linha(lista,2,88)
	local bonus=texto(info,"",18,4,678,38,20,rgb(121,237,252))
	local especial=texto(info,"",18,44,679,36,18)
	local mundos={}
	for i,m in M.Mundos do
		local f=linha(lista,i+2,85,m.cor)
		texto(f,m.nome,18,7,455,32,21,m.cor)
		texto(f,"Treino ×"..m.bonus.." no círculo central",18,39,462,36,17)
		mundos[i]=acao(f,"Mundo"..i,"",azul,function()
			if remoto and nivel()>=m.nivel then
				remoto:FireServer("Mundo",if p:GetAttribute("MundoTreino")==i then 0 else i)
				r.Visible=false
			end
		end)
	end
	render=function()
		local n=nivel()
		local q,meta=p:GetAttribute("Poder") or 0,M.meta(n)
		titulo.Text="R"..n.."   •   "..M.titulo(n).."   →   "..M.titulo(n+1)
		poder.Text="Poder   "..q.." / "..meta
		cheio.Size=UDim2.fromScale(math.min(q/meta,1),1)
		b.Text=if confirmar==n then "CONFIRMAR R"..(n+1) elseif q>=meta then "RENASCER" else "TREINE MAIS"
		b.BackgroundColor3=if confirmar==n then rgb(234,117,37) elseif q>=meta then verde else cinza
		dica.Text=if confirmar==n then "Confirmar reduz seu poder para "..C.ForcaInicial..". Feche a janela para cancelar." else "Só o poder volta a "..C.ForcaInicial..". Você mantém moedas, coleção, recorde, áreas e melhorias."
		bonus.Text=string.format("Treino ×%g  →  ×%g     •     Sorte permanente +%.2f  →  +%.2f",M.treino(n),M.treino(n+1),n*0.15,(n+1)*0.15)
		especial.Text="Próximo nível   •   "..M.golpe(n+1).."   •   +"..15*math.min(3,n+1).."% de impacto"
		for i,m in M.Mundos do
			mundos[i].Text=if n<m.nivel then "LIBERA EM R"..m.nivel elseif p:GetAttribute("MundoTreino")==i then "VOLTAR" else "VIAJAR"
			mundos[i].BackgroundColor3=if n<m.nivel then cinza else azul
		end
	end
	for _,k in {"Renascimentos","Poder","MundoTreino"} do p:GetAttributeChangedSignal(k):Connect(render) end
	r:GetPropertyChangedSignal("Visible"):Connect(function() confirmar=nil render() end)
	render()
	local principal=linha(eventos,1,137,rgb(76,227,203))
	local nome=texto(principal,"",18,8,467,42,23,ouro)
	local regra=texto(principal,"",18,48,464,53,17)
	local lider=texto(principal,"",18,99,675,33,17,rgb(89,233,252))
	local ir=acao(principal,"Participar","PARTICIPAR",verde,function()
		if remoto and (pasta:GetAttribute("EventoId") or 0)>0 then
			remoto:FireServer("Evento") e.Visible=false
		end
	end)
	for i,d in M.Eventos do
		local f=linha(eventos,i+1,74)
		texto(f,d[1],17,2,262,69,19,ouro)
		texto(f,d[2],273,2,414,69,16)
	end
	local function relogio()
		local id=pasta:GetAttribute("EventoId") or 0
		local tempo=math.max(0,math.ceil((pasta:GetAttribute("EventoFim") or 0)-workspace:GetServerTimeNow()))
		local hora=string.format("%02d:%02d",math.floor(tempo/60),tempo%60)
		local d=M.Eventos[id]
		local l=pasta:GetAttribute("LiderEvento") or ""
		nome.Text=(if d then d[1] else "Próximo evento").."   •   "..hora
		regra.Text=if d then d[2] else "Um sorteio a cada 10 minutos. Os sete eventos passam antes de repetir."
		lider.Text=if l~="" then "Na liderança   •   "..l elseif d then "Ativo para todo o servidor" else "Confira as regras abaixo"
		ir.Text=if d then "PARTICIPAR" else "EM BREVE"
		ir.BackgroundColor3=if d then verde else cinza
		botoes.eventos.Corpo.Nome.Text=if d then hora else "Eventos"
		botoes.eventos.Corpo.Nome.TextColor3=if d then ouro else Color3.new(1,1,1)
	end
	task.spawn(function()
		while e.Parent do relogio() task.wait(0.45) end
	end)
	task.spawn(function()
		remoto=pasta.Remotos:WaitForChild("Clube")
		TimeUI.iniciar(t,time,ui,botao,fonte,remoto)
		remoto.OnClientEvent:Connect(function(tipo,info)
			if tipo=="Troca" then
				botoes.time.Corpo.Nome.Text=if info then "TROCA!" else "Time"
				botoes.time.Corpo.Nome.TextColor3=if info then ouro else Color3.new(1,1,1)
			end
		end)
	end)
end
return Central
