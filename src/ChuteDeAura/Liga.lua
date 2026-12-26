-- Controle de equipe, renascimento e trocas. O cliente só envia intenções.
local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local pasta=game.ReplicatedStorage.ChuteDeAura
local M=require(pasta.Clube)
local C=require(pasta.Config)
local Salvar=require(script.Parent.Salvar)
local Liga={}
local porPessoa,ultimo,convites={},{},{}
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
	M.organizar(d)
	p:SetAttribute("Renascimentos",d.renascimentos)
	p:SetAttribute("Edicoes",Http:JSONEncode(d.edicoes))
	p:SetAttribute("Craque",d.equipado)
	p:SetAttribute("Reserva1",d.banco[1])
	p:SetAttribute("Reserva2",d.banco[2])
	for i,id in {d.equipado or false,d.banco[1] or false,d.banco[2] or false} do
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
local function etapa(t)
	t.token=Http:GenerateGUID(false)
	t.sim={}
	local token=t.token
	informar(t)
	task.delay(60,function()
		if porPessoa[t.a]==t and not t.fechando and token==t.token then encerrar(t,"Tempo da troca esgotado.") end
	end)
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
		ultimo[p],convites[p]=nil,nil
	end)
	remoto.OnServerEvent:Connect(function(p,acao,x,y,z)
		local d=jogadores[p]
		local agora=os.clock()
		if not d or type(acao)~="string" or agora-(ultimo[p] or -1)<0.18 then return end
		ultimo[p]=agora
		local t=porPessoa[p]
		if t and t.fechando then return end
		if acao=="Cancelar" and t and x==t.token then encerrar(t,"Troca cancelada.") return end
		if not livre(p,d) then avisar(p,"Aguarde o fim do chute ou da operação.") return end
		if acao=="Convidar" then
			if not pode(p,d) then avisar(p,"Saia do modo de teste para trocar.") return end
			if t or type(x)~="number" or x%1~=0 or math.abs(x)>9e15 or not M.valido(y,z) then return end
			local outro=Players:GetPlayerByUserId(x)
			local item={id=y,k=z}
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
		if t then avisar(p,"Conclua ou cancele a troca primeiro.") return end
		if acao=="Fundir" then
			if not M.fundir(d,x,y) then avisar(p,"Junte cinco cópias da mesma edição.") return end
			atualizar(p,d,x)
			avisar(p,C.craque(x).nome.." • "..M.Edicoes[y+1].."!")
		elseif acao=="Time" and type(x)=="string" and d.colecao[x] and C.craque(x) then
			local i=table.find(d.banco,x)
			if d.equipado==x then d.equipado=nil
			elseif i then table.remove(d.banco,i)
			elseif not d.equipado then d.equipado=x
			elseif #d.banco<2 then table.insert(d.banco,x)
			else avisar(p,"Time cheio. Retire um craque antes.") return end
			atualizar(p,d)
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
