-- Aba Time: escalação, bônus, times salvos, cartas e propostas de troca. Os dados são projeções do servidor.
-- Nenhum clique aqui altera a posse ou quantidade de cartas localmente.
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Config = require(script.Parent.Config)
local Clube = require(script.Parent.Clube)
local Modelos = require(script.Parent.Modelos)
local Kit = require(script.Parent.Kit)
local Venda = require(script.Parent.Venda)
local Index = require(script.Parent.Index)
local curto = require(script.Parent.TelaExtra).curto
local TimeUI = {}
local rgb = Color3.fromRGB
local AZUL,VERDE,ROXO,CINZA,VERMELHO = rgb(33,138,227),rgb(23,168,99),rgb(131,77,222),rgb(74,85,113),rgb(206,55,79)
local MARINHO,GELO,OURO = rgb(22,31,55),rgb(235,245,255),rgb(255,214,93)
local POR_PAGINA = 3
local ORDENS={{"moedas","MOEDAS"},{"raridade","RARIDADE"},{"edicao","EDIÇÃO"},{"copias","REPETIDAS"},{"nome","NOME"}}

-- 0.15 vira "+0,15"; porcentagem sem casas
local function mais(n) return "+"..(string.format("%.2f",n):gsub("%.",",")) end
local function pct(n) return "+"..math.floor(n*100+0.5).."%" end
-- para a busca achar "cassiao" em "Cassião"
local SEM={["á"]="a",["à"]="a",["ã"]="a",["â"]="a",["é"]="e",["ê"]="e",["í"]="i",["ó"]="o",["õ"]="o",["ô"]="o",["ú"]="u",["ü"]="u",["ç"]="c",
	["Á"]="a",["À"]="a",["Ã"]="a",["Â"]="a",["É"]="e",["Ê"]="e",["Í"]="i",["Ó"]="o",["Õ"]="o",["Ô"]="o",["Ú"]="u",["Ç"]="c"}
local function simples(t)
	return string.lower((t:gsub("[\194-\244][\128-\191]*",SEM)))
end

local function criar(classe,pai,t)
	local o = Instance.new(classe)
	for k,v in t do o[k]=v end
	o.Parent=pai
	return o
end

local function moldura(f,cor) -- cartao do HUD Kit, puxado para a cor da edicao
	local carta = Kit.CORES.carta
	Kit.vestir(f,{carta[1]:Lerp(cor,0.4),carta[2]:Lerp(cor,0.12)})
end

-- Só instancia os retratos na página em exibição.
local function retrato(f,id,x,y,l,k)
	local modelo = Modelos.craque(id,1)
	if not modelo then return end
	Modelos.edicao(modelo,k)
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
	local aba, ordenar, busca = "time",1,""
	local sai -- craque que vai dar lugar a outro, escolhido no botão MUDAR da escalação
	local salvos={}
	local proposta, item
	local desenhar
	local geracao=0
	local elementos={}
	local ordem=0
	local dados,cartas,time,ajuste
	local filtros={"Todas","Escalados"}
	local Passes=require(script.Parent.Passes)
	local function disponivel(nome)
		return Passes.achar(nome).id>0 or game:GetService("RunService"):IsStudio()
	end
	local function passe(nome)
		local id=Passes.achar(nome).id
		if id>0 then
			game:GetService("MarketplaceService"):PromptGamePassPurchase(p,id)
		elseif game:GetService("RunService"):IsStudio() then
			script.Parent.Remotos:WaitForChild("Extras"):FireServer("Passe",nome)
		end
	end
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
		local b=botao(f,{Name=msg,Text=msg,Position=UDim2.fromOffset(x,y or 8),Size=UDim2.fromOffset(w,h or 54)},if executar then cor else CINZA,if w<90 and #msg>2 then 13 else 17)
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
		item,sai=nil,nil
		ir("lista")
	end
	local function abrir(nova)
		aba,pagina=nova,1
		voltar()
	end
	local function ler()
		local ok,ed=pcall(Http.JSONDecode,Http,p:GetAttribute("Edicoes") or "{}")
		local ok2,ts=pcall(Http.JSONDecode,Http,p:GetAttribute("TimesSalvos") or "{}")
		salvos=if ok2 and type(ts)=="table" then ts else {}
		dados={edicoes=if ok and type(ed)=="table" then ed else {},colecao={}}
		dados.maxTime=p:GetAttribute("MaxTime") or Clube.TimeBase
		local ok3,ix=pcall(Http.JSONDecode,Http,p:GetAttribute("Index") or "")
		local ok4,av=pcall(Http.JSONDecode,Http,p:GetAttribute("AutoVenda") or "")
		ajuste=Venda.limpar(if ok4 then av else nil) or {r={}}
		dados.extras={index=if ok3 then Index.limpar(ix) else nil}
		dados.equipado=p:GetAttribute("Craque")
		dados.banco={}
		for i=1,dados.maxTime-1 do dados.banco[i]=p:GetAttribute("Reserva"..i) end
		time=Clube.lista(dados)
		cartas={}
		local procura=simples(busca)
		for _,c in Config.Craques do
			local q=p:GetAttribute("Tem_"..c.id)
			if q and q>0 then
				dados.colecao[c.id]=q
				if procura~="" and not simples(c.nome):find(procura,1,true) then continue end
				for k=#Clube.Edicoes,1,-1 do
					local n=Clube.qtd(dados,c.id,k)
					if n>0 and (filtro==1 or table.find(time,c.id)) then
						table.insert(cartas,{id=c.id,k=k,n=n,c=c,v=Config.bonusCraque(c)*(1+(k-1)*0.4)})
					end
				end
			end
		end
		local por=ORDENS[ordenar][1]
		table.sort(cartas,function(a,b)
			local x,y=a.v,b.v
			if por=="raridade" then x,y=Config.Raridades[a.c.raridade].ordem,Config.Raridades[b.c.raridade].ordem
			elseif por=="edicao" then x,y=a.k,b.k
			elseif por=="copias" then x,y=a.n,b.n
			elseif por=="nome" then x,y=simples(b.c.nome),simples(a.c.nome) end
			if x~=y then return x>y end
			if a.v~=b.v then return a.v>b.v end
			if a.id~=b.id then return a.id<b.id end
			return a.k>b.k
		end)
	end
	local function abas()
		local f=linha("Abas",46)
		acao(f,"MEU TIME",2,235,if aba=="time" then ROXO else CINZA,function() abrir("time") end,46,0)
		acao(f,"CARTAS",244,235,if aba=="cartas" then ROXO else CINZA,function() abrir("cartas") end,46,0)
		acao(f,"VENDER",486,236,if aba=="vender" then ROXO else CINZA,function() abrir("vender") end,46,0)
	end

	-- aba MEU TIME ------------------------------------------------------
	local function escalacao()
		local f
		for i=1,dados.maxTime do
			if (i-1)%3==0 then f=linha("Escalação"..i,164) end
			local id=time[i]
			local c=id and Config.craque(id)
			local cor=if c then Clube.Cores[Clube.melhor(dados,id)] or GELO else rgb(102,137,156)
			local slot=criar("Frame",f,{Position=UDim2.fromOffset(((i-1)%3)*241+(if i==7 then 241 else 0),0),Size=UDim2.fromOffset(232,164),
				BackgroundColor3=if c then MARINHO:Lerp(cor,0.15) else MARINHO})
			moldura(slot,if i==1 and c then OURO else cor)
			if c then retrato(slot,id,2,4,88,Clube.melhor(dados,id)) else texto(slot,"+",12,14,66,66,46,cor,true) end
			texto(slot,if i==1 then "★ CAPITÃO" else "RESERVA "..(i-1),90,8,134,18,14,if i==1 then OURO else cor)
			texto(slot,if c then c.nome else "Vaga livre",90,27,134,25,20)
			if c then
				local r=Config.Raridades[c.raridade]
				texto(slot,r.nome,90,53,134,17,13,r.cor)
				texto(slot,Clube.Edicoes[Clube.melhor(dados,id)] or "Normal",90,71,134,17,13,cor)
				local s,m=Clube.rende(dados,id,i==1)
				if i==1 then s+=Config.multSorte(0,0,c)-1 end
				texto(slot,pct(m).." moedas  •  "..mais(s).." sorte",8,93,216,18,14,GELO,true)
				if i==1 then
					acao(slot,"MUDAR",6,107,AZUL,function() sai=id aba,pagina="cartas",1 filtro=1 ir("lista") end,42,116)
					acao(slot,"TIRAR",119,107,CINZA,function() remoto:FireServer("Time",id) end,42,116)
				else
					acao(slot,"CAPITÃO",6,84,rgb(214,142,24),function() remoto:FireServer("Capitao",id) end,42,116)
					acao(slot,"MUDAR",93,70,AZUL,function() sai=id aba,pagina="cartas",1 filtro=1 ir("lista") end,42,116)
					acao(slot,"TIRAR",166,60,CINZA,function() remoto:FireServer("Time",id) end,42,116)
				end
			else
				texto(slot,"Mais um craque, mais bônus",8,93,216,18,14,cor,true)
				acao(slot,"ESCALAR",6,220,VERDE,if next(dados.colecao) then function() abrir("cartas") end else nil,42,116)
			end
		end
		if dados.maxTime<Clube.TimeMax and disponivel("PasseTime7") then
			local extra=criar("Frame",f,{Name="MaisVagas",Position=UDim2.fromOffset(241,0),Size=UDim2.fromOffset(473,164),BackgroundColor3=MARINHO})
			moldura(extra,ROXO)
			texto(extra,"EM CAMPO  "..#time.."/"..dados.maxTime,8,10,457,30,20,OURO,true)
			texto(extra,"Equipe mais 3 craques, até 7 com o capitão.",8,44,457,29,17,GELO,true)
			acao(extra,"+3 Equip",16,441,ROXO,function() passe("PasseTime7") end,60,88)
		end
	end
	local function bonus()
		local s,m=Clube.bonus(dados)
		local cap=time[1] and Config.craque(time[1])
		if cap then s+=Config.multSorte(0,0,cap)-1 end
		local f=linha("Bônus",54,OURO)
		for i,v in {{"MOEDAS POR GOL",pct(m),rgb(120,240,140)},{"SORTE",mais(s),rgb(121,237,252)},{"TREINO DE FORÇA","x"..string.format("%g",Config.treinoCraque(cap)):gsub("%.",","),OURO}} do
			texto(f,v[1],(i-1)*241+6,5,226,17,13,GELO,true)
			texto(f,v[2],(i-1)*241+6,22,226,28,24,v[3],true)
		end
	end
	local function entrosamento()
		local f=linha("Entrosamento",58)
		local combinam=Clube.combinam(dados)
		for i,e in Clube.Entrosamentos do
			local n=math.min(combinam[e.id],3)
			local ativo=n>=3
			local cor=if ativo then rgb(90,240,130) else rgb(102,117,150)
			local q=criar("Frame",f,{Position=UDim2.fromOffset((i-1)*241,0),Size=UDim2.fromOffset(232,58),BackgroundColor3=if ativo then rgb(18,74,52) else MARINHO})
			moldura(q,cor)
			texto(q,e.nome.."  "..n.."/3",6,6,220,22,16,if ativo then GELO else rgb(178,190,215),true)
			texto(q,(if ativo then "ATIVO: " else "")..pct(e.moedas).." moedas, "..mais(e.sorte).." sorte",6,31,220,19,14,cor,true)
		end
	end
	local function melhorTime()
		local f=linha("MelhorTime",50)
		texto(f,"MELHOR TIME PARA",4,4,170,42,17,OURO)
		local tem=next(dados.colecao)~=nil
		for i,v in {{"moedas","MOEDAS",VERDE},{"sorte","SORTE",AZUL},{"treino","TREINO",rgb(214,142,24)}} do
			acao(f,v[2],180+(i-1)*181,174,v[3],if tem then function() remoto:FireServer("MelhorTime",v[1]) end else nil,50,0)
		end
	end
	local function timesSalvos()
		local f=linha("TimesSalvos",104)
		for n=1,Clube.Vagas do
			local ids=salvos[tostring(n)]
			local q=criar("Frame",f,{Position=UDim2.fromOffset((n-1)*241,0),Size=UDim2.fromOffset(232,104),BackgroundColor3=MARINHO})
			local emCampo=ids~=nil and table.concat(ids,",")==table.concat(Clube.lista(dados),",")
			moldura(q,if emCampo then rgb(90,240,130) elseif ids then ROXO else rgb(74,85,113))
			texto(q,"TIME "..n..(if emCampo then "  •  EM CAMPO" else ""),8,5,216,18,14,if emCampo then rgb(120,250,150) else OURO)
			local nomes={}
			for _,id in ids or {} do
				local c=Config.craque(id)
				if c then table.insert(nomes,c.nome:match("%S+$") or c.nome) end -- só o último nome, para caber
			end
			if #nomes>3 then nomes={nomes[1],nomes[2],"+"..(#nomes-2)} end
			texto(q,if ids then table.concat(nomes,", ") else "Vazio",8,25,216,22,14)
			acao(q,"USAR",6,107,VERDE,if ids and not emCampo then function() remoto:FireServer("UsarTime",n) end else nil,44,54)
			acao(q,"SALVAR",119,107,AZUL,if time[1] and not emCampo then function()
				if ids then item=n ir("regravar") else remoto:FireServer("SalvarTime",n) end
			end else nil,44,54)
		end
	end

	-- aba VENDER --------------------------------------------------------
	local function areaMax() return p:GetAttribute("AreaMax") or 1 end
	local function vender()
		local usado=p:GetAttribute("MochilaUsada") or Clube.usados(dados.colecao)
		local max=p:GetAttribute("MochilaMax") or Clube.MochilaBase
		local _,n,moedas=Venda.juntar(dados,ajuste.gastar,nil,areaMax())
		local f=linha("Sobras",90,if usado>=max then VERMELHO else OURO)
		texto(f,"MOCHILA "..usado.."/"..max,14,6,400,24,19,if usado>=max then rgb(255,150,150) else GELO)
		texto(f,if n==0 then "Nenhum repetido sobrando." elseif n==1 then "1 repetido sobrando" else n.." repetidos sobrando",14,31,400,27,22,OURO)
		texto(f,if n>0 then "Valem "..curto(moedas).." moedas" elseif usado>=max then "Funda 5 iguais, amplie a mochila ou venda em Cartas." else "Para vender um craque só, vá em Cartas.",14,60,410,22,17,rgb(120,240,140))
		acao(f,"VENDER SOBRAS",432,276,VERDE,if n>0 then function() item=n ir("sobras") end else nil,62,14)
		local a=linha("AutoVenda",106,ROXO)
		texto(a,"AUTO-VENDA",14,6,220,26,21,OURO)
		texto(a,"Marque as raridades. O que sobrar é vendido depois de cada gol.",236,8,474,24,16)
		for i,id in Venda.Raridades do
			local r=Config.Raridades[id]
			local sim=ajuste.r[id]==true
			acao(a,(if sim then "✓ " else "")..r.nome,12+(i-1)*139,135,if sim then VERDE else CINZA,function() remoto:FireServer("AutoVenda",id) end,56,39).Name="Auto"..id
		end
		local g=linha("Guardar",76,if ajuste.gastar then VERMELHO else VERDE)
		texto(g,"GUARDAR PARA GOLD E DIAMOND",14,8,470,28,20,OURO)
		texto(g,if ajuste.gastar then "Desligado: fica 1 cópia. Não dá para fazer Gold." else "Ligado: guarda até 15 cópias de quem falta em Diamond.",14,40,480,24,17)
		acao(g,if ajuste.gastar then "NÃO" else "SIM",520,188,if ajuste.gastar then VERMELHO else VERDE,function() remoto:FireServer("AutoVenda","gastar") end,56,9).Name="Guardar"
		local h=linha("Notas",54)
		texto(h,"Vender não apaga o que você já descobriu no Index.",4,2,706,22,17,rgb(121,237,252),true)
		texto(h,"Gold, Diamond, Secretos e Exclusivos nunca são vendidos sozinhos.",4,27,706,22,17,GELO,true)
	end
	local function venderCarta(a)
		local r=Config.Raridades[a.c.raridade]
		local cor=Clube.Cores[a.k]
		local pode=Venda.podeVender(dados,a.id,a.k)
		local um=Venda.valor(a.id,a.k,areaMax())
		local f=linha("Carta",94,cor)
		retrato(f,a.id,14,2,90,a.k)
		texto(f,a.c.nome,119,8,571,32,25)
		texto(f,Clube.Edicoes[a.k].."   ×"..a.n.."   •   "..r.nome,119,44,571,22,18,cor)
		texto(f,"Cada uma vale "..curto(um).." moedas",119,68,571,20,16,rgb(120,240,140))
		if pode<1 then
			texto(linha("Aviso",54),if a.c.exclusivo then "Craque exclusivo não pode ser vendido." else "Está em campo. Tire do time para vender a última cópia.",4,8,706,38,20,OURO,true)
		elseif (dados.colecao[a.id] or 0)==1 then
			texto(linha("Aviso",54),"É a sua última cópia! O Index continua marcado.",4,8,706,38,20,OURO,true)
		end
		local function vende(n) return function() remoto:FireServer("Vender",a.id,a.k,n) voltar() end end
		local b=linha("Botoes",70)
		acao(b,"VOLTAR",3,180,CINZA,voltar,60,4)
		acao(b,"VENDER 1  •  +"..curto(um),190,258,VERDE,if pode>=1 then vende(1) else nil,60,4)
		-- em lote sempre fica uma; a última só sai sozinha, depois do aviso
		local lote=if dados.colecao[a.id]==a.n then math.min(pode,a.n-1) else pode
		acao(b,"VENDER "..math.max(lote,1).."  •  +"..curto(um*math.max(lote,1)),455,258,rgb(214,142,24),if lote>=2 then vende(lote) else nil,60,4)
	end

	-- aba CARTAS --------------------------------------------------------
	local function barra()
		local f=linha("Páginas",42)
		local max=math.max(1,math.ceil(#cartas/POR_PAGINA))
		pagina=math.clamp(pagina,1,max)
		local fundo=criar("Frame",f,{Name="FundoBusca",Position=UDim2.fromOffset(2,0),Size=UDim2.fromOffset(262,42),BackgroundColor3=rgb(12,18,36)})
		moldura(fundo,AZUL)
		local caixa=criar("TextBox",fundo,{Name="Busca",Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-20,1,0),BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,
			FontFace=fonte,Text=busca,PlaceholderText="Buscar craque...",TextColor3=GELO,PlaceholderColor3=rgb(165,180,210),TextSize=18,ClearTextOnFocus=false,TextTruncate=Enum.TextTruncate.AtEnd})
		caixa.FocusLost:Connect(function()
			local novo=caixa.Text:sub(1,30)
			if novo~=busca then busca,pagina=novo,1 desenhar() end
		end)
		acao(f,"LIMPAR",272,96,VERMELHO,if busca~="" then function() busca,pagina="",1 desenhar() end else nil,42,0)
		acao(f,"<",497,56,AZUL,if pagina>1 then function() pagina-=1 desenhar() end else nil,42,0)
		texto(f,pagina.." / "..max,555,0,99,41,18,nil,true)
		acao(f,">",656,56,AZUL,if pagina<max then function() pagina+=1 desenhar() end else nil,42,0)
		texto(f,#cartas..(if #cartas==1 then " carta" else " cartas"),374,0,118,41,16,GELO,true)
	end
	local function ferramentas()
		if proposta or sai then
			local f=linha("Escolha",42,OURO)
			local c=sai and Config.craque(sai)
			texto(f,if proposta then "Escolha uma carta para oferecer" else "Quem entra no lugar de "..(if c then c.nome else "?").."?",14,3,540,36,20,OURO)
			if not proposta then acao(f,"CANCELAR",570,150,VERMELHO,function() abrir("time") end,36,3) end
			return
		end
		local f=linha("Ferramentas",42)
		acao(f,"VER: "..filtros[filtro]:upper(),2,206,AZUL,function() filtro=filtro%#filtros+1 pagina=1 desenhar() end,42,0)
		acao(f,"ORDEM: "..ORDENS[ordenar][2],216,236,AZUL,function() ordenar=ordenar%#ORDENS+1 pagina=1 desenhar() end,42,0)
		local usado=p:GetAttribute("MochilaUsada") or Clube.usados(dados.colecao)
		local max=p:GetAttribute("MochilaMax") or Clube.MochilaBase
		local oferta=Clube.Expansoes[max]
		local comprar
		if oferta then
			comprar=function() item=oferta.vagas ir("mochila") end
		elseif max<Clube.MochilaPasse and disponivel("PasseMochila750") then
			comprar=function() passe("PasseMochila750") end
		end
		local rotulo="MOCHILA "..usado.."/"..max
		if comprar then rotulo..=if oferta then "  +" else "  → 750" end
		acao(f,rotulo,460,252,if usado>=max then VERMELHO else ROXO,comprar,42,0).Name="Mochila"
	end
	local function carta(a)
		local cor=Clube.Cores[a.k]
		local f=linha("Carta_"..a.id.."_"..a.k,76,cor)
		local r=Config.Raridades[a.c.raridade]
		retrato(f,a.id,2,2,72,a.k)
		texto(f,a.c.nome,80,5,202,26,21)
		texto(f,Clube.Edicoes[a.k].."   ×"..a.n,80,31,200,20,16,cor)
		texto(f,r.nome.."  •  "..pct(a.v).." moedas",80,52,200,18,14,r.cor)
		if proposta then
			acao(f,"OFERECER 1",501,200,AZUL,function()
				remoto:FireServer("Oferecer",proposta.token,a.id,a.k)
			end,54,11)
			return
		end
		if sai then
			local jaJoga=table.find(time,a.id)~=nil
			acao(f,if a.id==sai then "É ELE QUE SAI" elseif jaJoga then "TROCAR DE LUGAR" else "ENTRAR",480,232,VERDE,if a.id==sai then nil else function()
				remoto:FireServer("Substituir",sai,a.id)
				abrir("time")
			end,54,11)
			return
		end
		local escalado=table.find(time,a.id)
		local cheio=#time>=dados.maxTime and not escalado
		acao(f,if escalado then "RETIRAR" else "ESCALAR",290,140,if escalado then CINZA else VERDE,
			if cheio then function() item=a ir("quemsai") end else function() remoto:FireServer("Time",a.id) end,54,11)
		local fixo=a.c.exclusivo
		acao(f,"TROCAR",436,134,AZUL,if fixo then nil else function() item=a ir("parceiro") end,54,11)
		acao(f,"VENDER",576,136,rgb(214,142,24),if fixo then nil else function() item=a ir("vender") end,54,11)
	end
	-- pergunta antes de algo que não dá para desfazer
	local function perguntar(titulo,detalhe,botaoSim,cor,sim)
		local f=linha("Pergunta",150,cor)
		texto(f,titulo,14,22,694,48,28,nil,true)
		texto(f,detalhe,14,84,694,40,18,OURO,true)
		local b=linha("Confirmar",78)
		acao(b,"VOLTAR",3,205,CINZA,voltar,64)
		acao(b,botaoSim,226,484,VERDE,function() sim() voltar() end,64)
	end
	local function quemSai()
		local a=item
		texto(linha("Título",44,OURO),"Time cheio! Quem sai para "..a.c.nome.." entrar?",10,4,700,36,22,OURO,true)
		local f
		for i=1,#time do
			if (i-1)%3==0 then f=linha("Saída"..i,196) end
			local id=time[i]
			local c=id and Config.craque(id)
			if c then
				local cor=Clube.Cores[Clube.melhor(dados,id)] or GELO
				local q=criar("Frame",f,{Position=UDim2.fromOffset(((i-1)%3)*241+(if i==7 then 241 else 0),0),Size=UDim2.fromOffset(232,196),BackgroundColor3=MARINHO:Lerp(cor,0.15)})
				moldura(q,cor)
				retrato(q,id,68,2,96)
				texto(q,(if i==1 then "★ " else "")..c.nome,8,100,216,26,20,nil,true)
				acao(q,"TIRAR ESTE",16,200,VERMELHO,function() remoto:FireServer("Substituir",id,a.id) voltar() end,52,134)
			end
		end
		acao(linha("Voltar",56),"VOLTAR",258,205,CINZA,voltar,52,2)
	end
	local function resumo(oferta,titulo)
		local c=Config.craque(oferta.id)
		local cor=Clube.Cores[oferta.k]
		local f=linha("Proposta",94,cor)
		retrato(f,c.id,14,2,90,oferta.k)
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
		if modo=="regravar" then
			perguntar("Salvar por cima do Time "..a.."?","O time guardado nessa vaga será trocado pelo atual.","SALVAR",AZUL,function() remoto:FireServer("SalvarTime",a) end)
			return
		elseif modo=="mochila" then
			local max=p:GetAttribute("MochilaMax") or Clube.MochilaBase
			local oferta=Clube.Expansoes[max]
			if not oferta or oferta.vagas~=a then voltar() return end
			perguntar("Ampliar de "..max.." para "..a.." vagas?","Cada cópia ocupa uma vaga. Saldo de "..(p:GetAttribute("Moedas") or 0).." moedas.","COMPRAR • "..oferta.preco.." MOEDAS",ROXO,function()
				remoto:FireServer("Mochila",a)
			end)
			return
		elseif modo=="sobras" then
			local _,n,moedas=Venda.juntar(dados,ajuste.gastar,nil,areaMax())
			if n==0 then voltar() return end
			perguntar("Vender "..n.." repetidos por "..curto(moedas).." moedas?",if ajuste.gastar then "Fica 1 cópia de cada. Você perde as que virariam Gold." else "As cópias que servem para Gold e Diamond ficam.","VENDER SOBRAS",OURO,function() remoto:FireServer("VenderSobras") end)
			return
		elseif modo=="vender" then
			venderCarta(a)
			return
		elseif modo=="quemsai" then
			quemSai()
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
		elseif modo~="lista" and item and (type(item)=="number" or Clube.qtd(dados,item.id,item.k)>0) then
			selecionado()
			return
		else
			abas()
			if aba=="time" then
				escalacao()
				bonus()
				entrosamento()
				melhorTime()
				timesSalvos()
				return
			elseif aba=="vender" then
				vender()
				return
			end
		end
		ferramentas()
		barra()
		if #cartas==0 then
			local f=linha("Ajuda",149,AZUL)
			local msg = if busca~="" then "Nenhum craque com esse nome." elseif filtro==1 then "Marque um gol para ganhar seu primeiro craque!" else "Você ainda não escalou ninguém."
			texto(f,msg,10,21,692,46,22,OURO,true)
			texto(f,if busca~="" then "Toque em LIMPAR para ver todas as cartas." elseif filtro==1 then "Escale os melhores craques do seu time." else "Toque no filtro acima para mudar a lista.",10,80,692,39,19,nil,true)
		end
		for i=(pagina-1)*POR_PAGINA+1,math.min(pagina*POR_PAGINA,#cartas) do carta(cartas[i]) end
	end

	-- A confirmação nasce somente quando o servidor enviar os dois lados.
	-- Uma nova proposta invalida os cliques pendentes da versão anterior.
	remoto.OnClientEvent:Connect(function(tipo,info)
		if tipo~="Troca" then return end
		proposta=info or nil
		filtro,pagina,busca=1,1,""
		voltar()
	end)
	local pendente=false
	local function atualizar()
		if not janela.Visible or pendente then return end
		pendente=true
		task.defer(function() pendente=false desenhar() end)
	end
	p.AttributeChanged:Connect(function(nome)
		if nome=="Edicoes" or nome=="TimesSalvos" or nome=="Craque" or nome:sub(1,7)=="Reserva" or nome=="MaxTime" or nome=="MochilaMax" or nome=="MochilaUsada" or nome=="AutoVenda" or nome=="Index" or nome=="AreaMax" or (modo=="mochila" and nome=="Moedas") or nome:sub(1,4)=="Tem_" then atualizar() end
	end)
	Players.PlayerAdded:Connect(function() if modo=="parceiro" then atualizar() end end)
	Players.PlayerRemoving:Connect(function() if modo=="parceiro" then atualizar() end end)
	janela:GetPropertyChangedSignal("Visible"):Connect(function()
		if janela.Visible then
			aba,filtro,pagina,busca="time",1,1,""
			voltar()
		else
			limpar()
		end
	end)
	if janela.Visible then desenhar() end
end

return TimeUI
