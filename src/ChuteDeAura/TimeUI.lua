-- Painel do time e propostas de troca. Os dados são projeções do servidor.
-- Nenhum clique aqui altera a posse ou quantidade de cartas localmente.
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Config = require(script.Parent.Config)
local Clube = require(script.Parent.Clube)
local Modelos = require(script.Parent.Modelos)
local TimeUI = {}
local rgb = Color3.fromRGB
local AZUL,VERDE,ROXO,CINZA,VERMELHO = rgb(33,138,227),rgb(23,168,99),rgb(131,77,222),rgb(74,85,113),rgb(206,55,79)
local MARINHO,GELO,OURO = rgb(22,31,55),rgb(235,245,255),rgb(255,214,93)
local POR_PAGINA = 3

local function criar(classe,pai,t)
	local o = Instance.new(classe)
	for k,v in t do o[k]=v end
	o.Parent=pai
	return o
end

local function moldura(f,cor)
	criar("UICorner",f,{CornerRadius=UDim.new(0,12)})
	criar("UIStroke",f,{Color=cor,Thickness=2,Transparency=0.18})
	criar("UIGradient",f,{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),rgb(193,205,233))})
end

-- Só instancia os retratos na página em exibição.
local function retrato(f,id,x,y,l)
	local modelo = Modelos.craque(id,1)
	if not modelo then return end
	local alvo = Vector3.new(0,2.28,0)
	local v = criar("ViewportFrame",f,{BackgroundTransparency=1,Position=UDim2.fromOffset(x,y),
		Size=UDim2.fromOffset(l,l),Ambient=rgb(190,190,203),LightColor=GELO,
		LightDirection=Vector3.new(0.5,-1,1)})
	v.CurrentCamera = criar("Camera",v,{FieldOfView=30,CFrame=CFrame.lookAt(alvo+Vector3.new(0.28,0.12,-1).Unit*9,alvo)})
	modelo.Parent=v
end

function TimeUI.iniciar(janela,conteudo,ui,botao,fonte,remoto)
	local p=Players.LocalPlayer
	local pagina, filtro, modo = 1,1,"lista"
	local proposta, item
	local desenhar
	local geracao=0
	local elementos={}
	local ordem=0
	local dados,cartas,time
	local filtros={"Todas","Evoluir","Escalados"}
	local function texto(pai,msg,x,y,w,h,tam,cor,centro)
		local t=criar("TextLabel",pai,{BackgroundTransparency=1,FontFace=fonte,Text=msg,
			TextColor3=cor or GELO,TextScaled=true,TextWrapped=false,
			TextXAlignment=if centro then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
			Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h)})
		criar("UITextSizeConstraint",t,{MaxTextSize=tam})
		criar("UIStroke",t,{Color=rgb(12,13,28),Thickness=1.65})
		return t
	end
	local function linha(nome,h,borda)
		ordem+=1
		local f=criar("Frame",conteudo,{Name=nome,Size=UDim2.new(1,-8,0,h),LayoutOrder=ordem,
			BorderSizePixel=0,BackgroundColor3=MARINHO,BackgroundTransparency=if borda then 0 else 1})
		if borda then moldura(f,borda) end
		table.insert(elementos,f)
		return f
	end
	local function acao(f,msg,x,w,cor,executar,h,y)
		local b=botao(f,{Name=msg,Text=msg,Position=UDim2.fromOffset(x,y or 8),Size=UDim2.fromOffset(w,h or 54)},if executar then cor else CINZA,17)
		b.Selectable=executar~=nil
		local v=geracao
		if executar then
			b.Activated:Connect(function()
				if janela.Visible and v==geracao then executar() end
			end)
		end
		return b
	end
	local function ir(prox)
		modo=prox
		conteudo.CanvasPosition=Vector2.zero
		desenhar()
	end
	local function voltar()
		item=nil
		ir("lista")
	end
	local function ler()
		local ok,ed=pcall(Http.JSONDecode,Http,p:GetAttribute("Edicoes") or "{}")
		dados={edicoes=if ok and type(ed)=="table" then ed else {},colecao={}}
		time={p:GetAttribute("Craque"),p:GetAttribute("Reserva1"),p:GetAttribute("Reserva2")}
		cartas={}
		for _,c in Config.Craques do
			local q=p:GetAttribute("Tem_"..c.id)
			if q and q>0 then
				dados.colecao[c.id]=q
				for k=#Clube.Edicoes,1,-1 do
					local n=Clube.qtd(dados,c.id,k)
					if n>0 and (filtro==1 or filtro==2 and k<#Clube.Edicoes and n>=Clube.Copias or filtro==3 and table.find(time,c.id)) then
						table.insert(cartas,{id=c.id,k=k,n=n,c=c})
					end
				end
			end
		end
	end
	local function cabecalho()
		local f=linha("Escalação",76)
		for i=1,3 do
			local id=time[i]
			local c=id and Config.craque(id)
			local cor=if c then Clube.Cores[Clube.melhor(dados,id)] or GELO else rgb(102,137,156)
			local slot=criar("Frame",f,{Position=UDim2.fromOffset((i-1)*241,0),Size=UDim2.fromOffset(232,76),
				BackgroundColor3=if c then MARINHO:Lerp(cor,0.15) else MARINHO})
			moldura(slot,cor)
			if c then retrato(slot,id,2,2,72) else texto(slot,"+",4,6,59,60,42,cor,true) end
			texto(slot,if i==1 then "CAPITÃO" else "RESERVA "..(i-1),70,6,152,18,14,cor)
			texto(slot,if c then c.nome else "Vaga livre",70,26,152,25,20)
			local edicao=if c then Clube.Edicoes[Clube.melhor(dados,id)] or "Normal" else "Escale abaixo"
			-- só o capitão multiplica o treino
			if c and i==1 then edicao..="  •  Treino x"..string.format("%g",Config.treinoCraque(c)):gsub("%.",",") end
			texto(slot,edicao,70,52,152,18,14,cor)
		end
	end
	local function barra()
		local f=linha("Páginas",42)
		local max=math.max(1,math.ceil(#cartas/POR_PAGINA))
		pagina=math.clamp(pagina,1,max)
		acao(f,filtros[filtro].."  ("..#cartas..")",2,155,AZUL,function()
			filtro=filtro%#filtros+1
			pagina=1
			ir("lista")
		end,42,0)
		texto(f,if proposta then "Escolha uma carta para oferecer" else "A melhor edição joga pelo time",167,2,319,36,16,GELO,true)
		acao(f,"<",497,56,AZUL,if pagina>1 then function() pagina-=1 ir("lista") end else nil,42,0)
		texto(f,pagina.." / "..max,555,0,99,41,18,nil,true)
		acao(f,">",656,56,AZUL,if pagina<max then function() pagina+=1 ir("lista") end else nil,42,0)
	end
	local function carta(a)
		local cor=Clube.Cores[a.k]
		local f=linha("Carta_"..a.id.."_"..a.k,76,cor)
		retrato(f,a.id,2,2,72)
		texto(f,a.c.nome,80,9,202,28,21)
		texto(f,Clube.Edicoes[a.k].."   ×"..a.n,80,40,200,26,18,cor)
		if proposta then
			acao(f,"OFERECER 1",501,200,AZUL,function()
				remoto:FireServer("Oferecer",proposta.token,a.id,a.k)
			end,54,11)
			return
		end
		local escalado=table.find(time,a.id)
		local cheio=time[3]~=nil and not escalado
		acao(f,if escalado then "RETIRAR" elseif cheio then "LOTADO" else "ESCALAR",288,120,if escalado then CINZA else VERDE,
			if cheio then nil else function() remoto:FireServer("Time",a.id) end,54,11)
		local max=a.k==#Clube.Edicoes
		local pronto=not max and a.n>=Clube.Copias
		acao(f,if max then "MÁXIMO" elseif pronto then "EVOLUIR" else "FUSÃO "..a.n.."/"..Clube.Copias,422,144,ROXO,
			if pronto then function() item=a ir("fusao") end else nil,54,11)
		acao(f,"TROCAR",580,121,AZUL,function() item=a ir("parceiro") end,54,11)
	end
	local function resumo(oferta,titulo)
		local c=Config.craque(oferta.id)
		local cor=Clube.Cores[oferta.k]
		local f=linha("Proposta",94,cor)
		retrato(f,c.id,14,2,90)
		texto(f,titulo,119,9,563,30,18,cor)
		texto(f,"1× "..c.nome.."   •   "..Clube.Edicoes[oferta.k],119,42,571,39,25)
	end
	local function revisar()
		local t=proposta
		local f=linha("Participantes",52,AZUL)
		texto(f,"Troca com "..t.outro,14,4,490,43,23)
		acao(f,"CANCELAR",544,158,VERMELHO,function() remoto:FireServer("Cancelar",t.token) end,40,6)
		if t.recebe then resumo(t.recebe,"VOCÊ RECEBE") end
		if t.da then resumo(t.da,"VOCÊ ENTREGA") end
		if t.da and t.recebe then
			local b=linha("Revisão",82)
			texto(b,if t.aceitouOutro then "A outra pessoa confirmou." else "A outra pessoa ainda não confirmou.",0,3,438,34,19,GELO)
			texto(b,"Confira as edições. A troca é definitiva.",0,39,438,33,18,OURO)
			acao(b,if t.confirmado then "CONFIRMADO" else "CONFIRMAR TROCA",453,258,VERDE,
				if t.confirmado then nil else function() remoto:FireServer("Confirmar",t.token) end,64,8)
			return true
		elseif t.da then
			texto(linha("Espera",60),"Aguardando a outra pessoa escolher o craque…",0,8,710,42,20,OURO,true)
			return true
		end
		return false
	end
	local function selecionado()
		local a=item
		if modo=="fusao" then
			local f=linha("Evolução",198,Clube.Cores[a.k+1])
			retrato(f,a.id,8,8,181)
			texto(f,a.c.nome,203,18,488,51,33)
			texto(f,Clube.Copias.."× "..Clube.Edicoes[a.k].."  →  1× "..Clube.Edicoes[a.k+1],203,76,488,46,27,Clube.Cores[a.k+1])
			texto(f,"A fusão consome as cópias e não pode ser desfeita.",203,132,497,41,17)
			local b=linha("ConfirmarFusão",78)
			acao(b,"VOLTAR",3,205,CINZA,voltar,64)
			acao(b,"CONFIRMAR EVOLUÇÃO",226,484,VERDE,function()
				remoto:FireServer("Fundir",a.id,a.k)
				filtro=1
				voltar()
			end,64)
			return
		end
		resumo(a,"OFERECER EM TROCA")
		local b=linha("Parceiros",58)
		acao(b,"VOLTAR",4,155,CINZA,voltar,45,5)
		texto(b,"Escolha alguém neste servidor",186,6,497,45,21)
		local n=0
		for _,outro in Players:GetPlayers() do
			if outro~=p then
				n+=1
				local row=linha("Jogador_"..outro.UserId,68,AZUL)
				texto(row,outro.DisplayName.."  @"..outro.Name,15,8,472,50,19)
				local fechado=outro:GetAttribute("SemConvites")==true
				acao(row,if fechado then "NÃO ACEITA" else "CONVIDAR",513,188,AZUL,if fechado then nil else function()
					remoto:FireServer("Convidar",outro.UserId,a.id,a.k)
				end,49,9)
			end
		end
		if n==0 then
			texto(linha("Sozinho",74,MARINHO),"Aguarde outro jogador entrar no servidor.",2,8,705,54,21,OURO,true)
		end
	end
	local function limpar()
		geracao+=1
		for _,el in elementos do el:Destroy() end
		table.clear(elementos)
		ordem=0
	end
	desenhar=function()
		limpar()
		if not janela.Visible then return end
		ler()
		if proposta then
			if revisar() then return end
		elseif modo~="lista" and item and Clube.qtd(dados,item.id,item.k)>0 then
			selecionado()
			return
		else
			cabecalho()
		end
		barra()
		if #cartas==0 then
			local f=linha("Ajuda",149,AZUL)
			local msg = if filtro==1 then "Marque um gol para ganhar seu primeiro craque!" elseif filtro==2 then "Junte "..Clube.Copias.." cópias da mesma edição para evoluir." else "Você ainda não escalou ninguém."
			texto(f,msg,10,21,692,46,22,OURO,true)
			texto(f,if filtro==1 then "Escale até três craques e evolua os repetidos." else "Toque no filtro acima para mudar a lista.",10,80,692,39,19,nil,true)
		end
		for i=(pagina-1)*POR_PAGINA+1,math.min(pagina*POR_PAGINA,#cartas) do carta(cartas[i]) end
	end

	-- A confirmação nasce somente quando o servidor enviar os dois lados.
	-- Uma nova proposta invalida os cliques pendentes da versão anterior.
	remoto.OnClientEvent:Connect(function(tipo,info)
		if tipo~="Troca" then return end
		proposta=info or nil
		filtro,pagina=1,1
		voltar()
	end)
	local pendente=false
	local function atualizar()
		if not janela.Visible or pendente then return end
		pendente=true
		task.defer(function() pendente=false desenhar() end)
	end
	p.AttributeChanged:Connect(function(nome)
		if nome=="Edicoes" or nome=="Craque" or nome=="Reserva1" or nome=="Reserva2" or nome:sub(1,4)=="Tem_" then atualizar() end
	end)
	Players.PlayerAdded:Connect(function() if modo=="parceiro" then atualizar() end end)
	Players.PlayerRemoving:Connect(function() if modo=="parceiro" then atualizar() end end)
	janela:GetPropertyChangedSignal("Visible"):Connect(function()
		if janela.Visible then
			filtro,pagina=1,1
			voltar()
		else
			limpar()
		end
	end)
	if janela.Visible then desenhar() end
end

return TimeUI
