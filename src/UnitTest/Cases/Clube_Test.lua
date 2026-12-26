local pasta=game.ReplicatedStorage.ChuteDeAura
local M=require(pasta.Clube)
local A=require(game.ServerScriptService.ChuteDeAura.Acordo)
return function(t)
	local e=t.expect
	local a,b,c,d=table.unpack(require(pasta.Config).Campos[1])
	local function perfil()
		return {edicoes={},colecao={[a]=5,[b]=1,[c]=1,[d]=1},banco={b,c},equipado=a}
	end
	t.test("Conversão de cinco, sem reenvio",function()
		local p=perfil()
		e.truthy(M.fundir(p,a,1))
		e.equal(M.qtd(p,a,1),0)
		e.equal(M.qtd(p,a,2),1)
		e.equal(p.colecao[a],1)
		e.falsy(M.fundir(p,a,1))
		e.falsy(M.fundir(p,a,2))
	end)
	t.test("Cada edição exige cinco iguais",function()
		local p=perfil()
		for k=1,6 do
			e.truthy(M.fundir(p,a,k))
			e.equal(M.melhor(p,a),k+1)
			M.mudar(p,a,k+1,4)
		end
		e.falsy(M.fundir(p,a,7))
		e.falsy(M.fundir(p,a,1.5))
		e.falsy(M.fundir(p,"inexistente",1))
	end)
	t.test("Reservas únicas e máximo de quatro sem passe",function()
		local p=perfil()
		p.banco={a,b,b,c,d}
		M.organizar(p)
		e.equal(#p.banco,3)
		e.equal(p.banco[1],b)
		e.equal(p.banco[2],c)
		local x,y=M.bonus(p)
		e.truthy(x>0 and y>0)
	end)
	t.test("Troca de edições e promoção do reserva",function()
		local p,q=perfil(),perfil()
		M.fundir(p,a,1)
		local x,y={id=a,k=2},{id=b,k=1}
		A.recuperar(p,{da=x,recebe=y},"ok")
		A.recuperar(q,{da=y,recebe=x},"ok")
		e.equal(M.qtd(q,a,2),1)
		e.equal(M.qtd(p,a,2),0)
		e.equal(M.qtd(p,b,1),2)
		e.equal(p.equipado,b)
		e.equal(#q.banco,1)
	end)
	t.test("A decisão de troca não muda após falha ou repetição",function()
		local loja={}
		function loja:UpdateAsync(k,fn) self[k]=fn(self[k]) return self[k] end
		e.equal(A.decidir(loja,"um",false),"cancelada")
		e.equal(A.decidir(loja,"um",true),"cancelada")
		e.equal(A.decidir(loja,"dois",true),"ok")
		e.equal(A.decidir(loja,"dois",false),"ok")
		local p=perfil()
		A.recuperar(p,nil,"cancelada")
		e.equal(p.colecao[a],5)
	end)
	t.test("Substituir, promover e recusar quem não existe",function()
		local p=perfil()
		e.truthy(M.substituir(p,a,b)) -- os dois jogam: trocam de lugar
		e.deepEqual(M.lista(p),{b,a,c})
		e.truthy(M.substituir(p,a,d))
		e.deepEqual(M.lista(p),{b,d,c})
		e.falsy(M.substituir(p,a,c))
		e.falsy(M.substituir(p,b,"inexistente"))
		e.falsy(M.substituir(p,b,b))
		e.falsy(M.escalar(p,{"inexistente",5}))
		e.deepEqual(M.lista(p),{b,d,c})
	end)
	t.test("Entrosamento só com três iguais",function()
		local p=perfil()
		local s,m=M.bonus(p)
		e.equal(M.combinam(p).campo,3)
		p.banco={b}
		local s2,m2=M.bonus(p)
		e.equal(M.combinam(p).campo,2)
		e.truthy(s>=s2+0.1 and m>=m2+0.2)
	end)
	t.test("Melhor time nunca perde para outro time possível",function()
		local C=require(pasta.Config)
		local rng=Random.new(3)
		local function valor(p,foco)
			local s,m=M.bonus(p)
			local cap=C.craque(p.equipado)
			return if foco=="sorte" then s+C.multSorte(0,0,cap) elseif foco=="treino" then C.treinoCraque(cap) else m
		end
		for _=1,12 do
			local p={edicoes={},colecao={},banco={}}
			local ids={}
			for _=1,9 do
				local campo=C.Campos[rng:NextInteger(1,6)]
				local id=campo[rng:NextInteger(1,20)]
				if not p.colecao[id] then table.insert(ids,id) end
				M.mudar(p,id,rng:NextInteger(1,3),1)
			end
			for _,foco in M.Focos do
				local q={edicoes=p.edicoes,colecao=p.colecao,banco={}}
				e.truthy(M.escalar(q,M.melhorTime(p,foco)))
				local melhor=valor(q,foco)
				for _,x in ids do for _,y in ids do for _,z in ids do
					if x~=y and y~=z and x~=z then
						e.truthy(valor({edicoes=p.edicoes,colecao=p.colecao,equipado=x,banco={y,z}},foco)<=melhor+1e-9)
					end
				end end end
			end
		end
		e.equal(M.melhorTime(perfil(),"nada"),nil)
		e.equal(M.melhorTime({edicoes={},colecao={},banco={}},"sorte"),nil)
	end)
	t.test("Evoluir tudo sobe em cadeia e não cria cartas",function()
		local p={edicoes={},colecao={[a]=27,[b]=4},banco={}}
		local n,mudou=M.fundirTudo(p)
		e.equal(n,6) -- 27 normais = 5 douradas + 2; 5 douradas = 1 diamante + 2 (3 cada)
		e.equal(M.qtd(p,a,1),2)
		e.equal(M.qtd(p,a,2),2)
		e.equal(M.qtd(p,a,3),1)
		e.equal(p.colecao[b],4)
		e.truthy(mudou[a] and not mudou[b])
		e.equal(M.fundirTudo(p),0)
	end)
	t.test("Times salvos ruins viram seguros",function()
		e.equal(M.limparTimes("x"),nil)
		e.deepEqual(M.limparTimes({["1"]={a,a,5,"nada",b,c,d},["2"]={},["9"]={a}}),{["1"]={a,b,c,d}})
	end)
	t.test("Time com passe guarda sete e limita o bônus sem passe",function()
		local p=perfil()
		local ids=require(pasta.Config).Campos[1]
		for i=1,8 do p.colecao[ids[i]]=1 end
		M.escalar(p,ids)
		e.equal(#M.lista(p),4)
		p.maxTime=7
		M.escalar(p,ids)
		e.equal(#M.lista(p),7)
		e.equal(#M.limparTimes({["1"]=ids})["1"],7)
		e.truthy(M.substituir(p,ids[7],ids[8]))
		e.equal(M.lista(p)[7],ids[8])
		for _,foco in M.Focos do e.equal(#M.melhorTime(p,foco),7) end
		local sorte=M.bonus(p)
		p.maxTime=4
		e.truthy(M.bonus(p)<sorte)
		e.equal(#M.lista(p),4)
	end)
	t.test("Mochila não cobra duas vezes nem ultrapassa o limite",function()
		local p=perfil()
		p.moedas=99
		e.equal(M.capacidade(p),10)
		e.equal(M.sorteios(p,true),2)
		e.falsy(M.ampliar(p,25))
		e.equal(p.moedas,99)
		p.moedas=50000
		e.falsy(M.ampliar(p,250))
		for _,v in {25,50,100,150,200,250} do
			e.truthy(M.ampliar(p,v))
			local saldo=p.moedas
			e.falsy(M.ampliar(p,v))
			e.equal(p.moedas,saldo)
			e.equal(M.mochilaSalva(p.mochila,p.colecao),v)
		end
		e.falsy(M.ampliar(p,750))
		p.colecao={[a]=250}
		e.equal(M.sorteios(p,true),0)
		e.truthy(M.fundir(p,a,1))
		e.equal(M.sorteios(p,true),3)
		p.mochilaPasse=true
		e.equal(M.capacidade(p),750)
		p.colecao={[a]=749}
		e.equal(M.sorteios(p,true),1)
		e.equal(M.mochilaSalva(nil,p.colecao),250)
		e.equal(M.usados(p.colecao),749)
		e.equal(M.mochilaSalva(nil,{[a]=11}),25)
		e.equal(M.mochilaSalva(750,p.colecao),10)
	end)
	t.test("Primeira meta, treino e mundos",function()
		e.equal(M.meta(0),500)
		e.truthy(M.meta(1)>500)
		e.equal(M.treino(1),1.5)
		e.equal(M.Mundos[2].nivel,3)
	end)
end
