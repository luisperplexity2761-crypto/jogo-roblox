-- Controle de equipe, renascimento e trocas. O cliente só envia intenções.
local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local pasta=game.ReplicatedStorage.ChuteDeAura
local M=require(pasta.Clube)
local C=require(pasta.Config)
local Salvar=require(script.Parent.Salvar)
local IndexServidor=require(script.Parent.IndexServidor)
local Venda=require(pasta.Venda)
local Liga={}
local porPessoa,ultimo,convites={},{},{}
local recusas={} -- quem recusou -> { [quem convidou] = ate quando nao pode insistir }
local ESPERA_RECUSA=120
local remoto
local function avisar(p,msg)
	if p.Parent and msg then pasta.Remotos.Evento:FireClient(p,"Aviso",msg) end
end
local function livre(p,d)
	return d and not d.negociando and not d.chute and not d.carregando and (d.revelando or 0)==0 and p.Parent==Players
end
local function tem(d,x)
	return x and M.valido(x.id,x.k) and M.qtd(d,x.id,x.k)>0
end
local function pode(p,d)
	return livre(p,d) and not Salvar.foto(p) and not p:GetAttribute("ModoTeste")
end
function Liga.atualizar(p,d)
	d.maxTime=if p:GetAttribute("PasseTime7")==true then M.TimeMax else M.TimeBase
	d.mochilaPasse=p:GetAttribute("PasseMochila750")==true
	-- A consulta ao Roblox pode ainda estar em andamento ao carregar o time.
	M.organizar(d,true)
	p:SetAttribute("MaxTime",d.maxTime)
	p:SetAttribute("MochilaMax",M.capacidade(d))
	p:SetAttribute("MochilaUsada",M.usados(d.colecao))
	p:SetAttribute("Renascimentos",d.renascimentos)
	p:SetAttribute("Edicoes",Http:JSONEncode(d.edicoes))
	IndexServidor.publicar(p,d)
	p:SetAttribute("AutoVenda",Http:JSONEncode(d.extras and d.extras.venda or {r={}}))
	p:SetAttribute("Craque",d.equipado)
	p:SetAttribute("TimesSalvos",Http:JSONEncode(d.extras and d.extras.times or {}))
	local ativos=M.lista(d)
	for i=1,M.TimeMax do
		local id=ativos[i]
		if i>1 then p:SetAttribute("Reserva"..(i-1),id) end
		p:SetAttribute("Grau"..i,if id then M.melhor(d,id) else 0)
	end
end
local function informar(t)
	for _,p in {t.a,t.b} do
		local outro=if p==t.a then t.b else t.a
		remoto:FireClient(p,"Troca",{token=t.token,outro=outro.Name,da=t[p],recebe=t[outro],
			confirmado=t.sim[p]==true,aceitouOutro=t.sim[outro]==true})
	end
end
local function encerrar(t,mensagem)
	for _,p in {t.a,t.b} do
		if porPessoa[p]==t then
			porPessoa[p]=nil
			if p.Parent==Players then remoto:FireClient(p,"Troca",nil) avisar(p,mensagem) end
		end
	end
end
-- t.b foi convidado e ainda nao ofereceu nada: sair da troca conta como recusa
local function recusar(t)
	if not t[t.b] then
		recusas[t.b]=recusas[t.b] or {}
		recusas[t.b][t.a]=os.clock()+ESPERA_RECUSA
	end
end
local function etapa(t)
	t.token=Http:GenerateGUID(false)
	t.sim={}
	local token=t.token
	informar(t)
	task.delay(60,function()
		if porPessoa[t.a]==t and not t.fechando and token==t.token then encerrar(t,"Tempo da troca esgotado.") end
	end)
end
-- vende sozinho o que sobra nas raridades marcadas. Quem chama publica depois.
function Liga.autoVender(p,d)
	if d.negociando or porPessoa[p] then return 0,0 end
	local vendidas,n,moedas=Venda.auto(d,p:GetAttribute("AreaMax") or 1)
	for id in vendidas do p:SetAttribute("Tem_"..id,d.colecao[id]) end
	return n,moedas
end
function Liga.iniciar(jogadores,publicar)
	local R=require(script.Parent.Renascer)
	R.iniciar()
	remoto=Instance.new("RemoteEvent")
	remoto.Name="Clube"
	remoto.Parent=pasta.Remotos
	local function atualizar(p,d,id)
		if id then p:SetAttribute("Tem_"..id,d.colecao[id]) end
		Liga.atualizar(p,d)
		publicar(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		local t=porPessoa[p]
		if t and not t.fechando then encerrar(t,"Troca cancelada. Jogador saiu.") end
		ultimo[p],convites[p],recusas[p]=nil,nil,nil
		for _,lista in recusas do lista[p]=nil end
	end)
	remoto.OnServerEvent:Connect(function(p,acao,x,y,z)
		local d=jogadores[p]
		local agora=os.clock()
		if not d or type(acao)~="string" or agora-(ultimo[p] or -1)<0.18 then return end
		ultimo[p]=agora
		local t=porPessoa[p]
		if t and t.fechando then return end
		if acao=="Cancelar" and t and x==t.token then
			if t.b==p then recusar(t) end
			encerrar(t,"Troca cancelada.")
			return
		end
		if not livre(p,d) then avisar(p,"Aguarde o fim do chute ou da operação.") return end
		if acao=="Convidar" then
			if not pode(p,d) then avisar(p,"Saia do modo de teste para trocar.") return end
			if t or type(x)~="number" or x%1~=0 or math.abs(x)>9e15 or not M.valido(y,z) then return end
			if C.craque(y).exclusivo then avisar(p,"Craques exclusivos não podem ser trocados.") return end
			local outro=Players:GetPlayerByUserId(x)
			local item={id=y,k=z}
			if outro and outro:GetAttribute("SemConvites") then avisar(p,"Esse jogador não está aceitando trocas.") return end
			if outro and recusas[outro] and (recusas[outro][p] or 0)>agora then avisar(p,"Esse jogador recusou. Tente de novo mais tarde.") return end
			if not outro or outro==p or not tem(d,item) or porPessoa[outro] or not pode(outro,jogadores[outro]) then
				avisar(p,"Jogador ou carta indisponível.") return
			end
			if agora-(convites[p] or -10)<8 then avisar(p,"Espere alguns segundos para convidar.") return end
			convites[p]=agora
			t={a=p,b=outro,[p]=item}
			porPessoa[p],porPessoa[outro]=t,t
			etapa(t)
			avisar(outro,"@"..p.Name.." quer trocar. Abra Time para responder.")
			return
		end
		if acao=="Oferecer" or acao=="Confirmar" then
			if not t or t.token~=x then return end
			local a,b=t.a,t.b
			local da,db=jogadores[a],jogadores[b]
			if not pode(a,da) or not pode(b,db) or not tem(da,t[a]) then encerrar(t,"Oferta indisponível.") return end
			if acao=="Oferecer" then
				if p~=b or t[b] or not M.valido(y,z) then return end
				if C.craque(y).exclusivo then avisar(p,"Craques exclusivos não podem ser trocados.") return end
				if y==t[a].id and z==t[a].k then avisar(p,"Escolha uma carta diferente.") return end
				t[b]={id=y,k=z}
				if not tem(db,t[b]) then encerrar(t,"Carta indisponível.") return end
				etapa(t)
				return
			end
			if not tem(db,t[b]) then return end
			t.sim[p]=true
			if not (t.sim[a] and t.sim[b]) then informar(t) return end
			t.fechando,da.negociando,db.negociando=true,true,true
			local ok=Salvar.trocar(a,b,da,db,{token=x,da=t[a],recebe=t[b]},{token=x,da=t[b],recebe=t[a]})
			da.negociando,db.negociando=nil,nil
			if ok then
				for _,j in {a,b} do
					if jogadores[j] then
						local v=jogadores[j]
						j:SetAttribute("Tem_"..t[a].id,v.colecao[t[a].id])
						atualizar(j,v,t[b].id)
					end
				end
			end
			encerrar(t,if ok then "Troca concluída!" else "Troca não concluída. Confira a coleção.")
			return
		end
		if t then
			-- um convite sem resposta nao prende ninguem: seguir jogando recusa
			if t.b==p and not t[p] then
				recusar(t)
				encerrar(t,"Convite de troca recusado.")
			else
				avisar(p,"Conclua ou cancele a troca primeiro.") return
			end
		end
		if acao=="Mochila" then
			local ok,msg=M.ampliar(d,x)
			if ok then atualizar(p,d) end
			avisar(p,msg)
		elseif acao=="Vender" then
			local pago=if M.valido(x,y) then Venda.vender(d,x,y,z,p:GetAttribute("AreaMax") or 1) else 0
			if pago<=0 then avisar(p,"Essa carta não pode ser vendida.") return end
			atualizar(p,d,x)
			avisar(p,`Vendido: +{pago} moedas!`)
		elseif acao=="VenderSobras" then
			local ajuste=d.extras.venda
			local vendidas,n,moedas=Venda.venderSobras(d,ajuste and ajuste.gastar,nil,p:GetAttribute("AreaMax") or 1)
			if n==0 then avisar(p,"Nenhum repetido sobrando.") return end
			for id in vendidas do p:SetAttribute("Tem_"..id,d.colecao[id]) end
			atualizar(p,d)
			avisar(p,`{n} repetidos vendidos: +{moedas} moedas!`)
		elseif acao=="AutoVenda" and type(x)=="string" and (x=="gastar" or table.find(Venda.Raridades,x)) then
			local ajuste=d.extras.venda or {r={}}
			d.extras.venda=ajuste
			if x=="gastar" then ajuste.gastar=if ajuste.gastar then nil else true
			else ajuste.r[x]=if ajuste.r[x] then nil else true end
			atualizar(p,d)
		elseif acao=="Fundir" then
			local raiz=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local maquina=workspace.ChuteDeAura:FindFirstChild("MaquinaFusao")
			local toque=maquina and maquina:FindFirstChild("Toque")
			local prompt=toque and toque:FindFirstChildOfClass("ProximityPrompt")
			if z~="maquina" or not raiz or not prompt or (raiz.Position-toque.Position).Magnitude>prompt.MaxActivationDistance+4 then
				avisar(p,"Aproxime-se da máquina de fusão.")
				return
			end
			if not M.fundir(d,x,y) then avisar(p,if M.valido(x,y) then "Junte "..M.custo(y).." cópias da mesma edição." else nil) return end
			IndexServidor.marcar(d,x,y+1)
			atualizar(p,d,x)
			remoto:FireClient(p,"Fundiu",{id=x,k=y+1})
		elseif acao=="Time" and type(x)=="string" and d.colecao[x] and C.craque(x) then
			local i=table.find(d.banco,x)
			if d.equipado==x then d.equipado=nil
			elseif i then table.remove(d.banco,i)
			elseif not d.equipado then d.equipado=x
			elseif #d.banco<M.limiteTime(d)-1 then table.insert(d.banco,x)
			else avisar(p,"Time cheio. Escolha quem sai.") return end
			atualizar(p,d)
		elseif acao=="Capitao" and type(x)=="string" and d.equipado then
			if M.substituir(d,d.equipado,x) then
				atualizar(p,d)
				avisar(p,C.craque(x).nome.." é o novo capitão!")
			end
		elseif acao=="Substituir" and type(x)=="string" and type(y)=="string" then
			if M.substituir(d,x,y) then atualizar(p,d) else avisar(p,"Craque indisponível.") end
		elseif acao=="MelhorTime" and type(x)=="string" then
			local ids=M.melhorTime(d,x)
			if not ids then avisar(p,"Marque um gol para ganhar seu primeiro craque!") return end
			local antes=table.concat(M.lista(d),",")
			M.escalar(d,ids)
			if table.concat(M.lista(d),",")==antes then avisar(p,"Seu time já é o melhor para isso!") return end
			atualizar(p,d)
			avisar(p,"Melhor time escalado!")
		elseif acao=="SalvarTime" and type(x)=="number" and x%1==0 and x>=1 and x<=M.Vagas then
			local time=M.lista(d)
			if #time==0 then avisar(p,"Escale alguém antes de salvar.") return end
			d.extras.times=d.extras.times or {}
			d.extras.times[tostring(x)]=time
			atualizar(p,d)
			avisar(p,"Time "..x.." salvo!")
		elseif acao=="UsarTime" and type(x)=="number" and x%1==0 and x>=1 and x<=M.Vagas then
			local time=d.extras.times and d.extras.times[tostring(x)]
			if not time then return end
			local ok,quantos=M.escalar(d,time)
			if not ok then avisar(p,"Você não tem mais os craques desse time.") return end
			atualizar(p,d)
			avisar(p,if quantos<#time then "Time "..x.." em campo, mas faltou quem você não tem mais." else "Time "..x.." em campo!")
		elseif acao=="Renascer" and type(x)=="number" then
			d.negociando=true
			local ok,msg=pcall(R.renascer,p,d,x)
			d.negociando=nil
			atualizar(p,d)
			if ok then avisar(p,msg) else warn(msg) end
		elseif acao=="Mundo" and type(x)=="number" and x%1==0 and x>=0 and x<=#M.Mundos then
			avisar(p,R.viajar(p,d,x))
		elseif acao=="Evento" and not p:GetAttribute("NaCadeira") then
			local id=pasta:GetAttribute("EventoId")
			if not id or id==0 or not p.Character then return end
			if p:GetAttribute("MundoTreino") then R.viajar(p,d,0) end
			local onde=if id==1 or id==7 then Vector3.new(400,4,38) elseif id==3 then Vector3.new(472,4,10) else C.LocalChute+Vector3.new(0,4,5)
			p.Character:PivotTo(CFrame.new(onde))
		end
	end)
end
return Liga
