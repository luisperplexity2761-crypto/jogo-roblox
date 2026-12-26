local pasta=game.ReplicatedStorage.ChuteDeAura
local B=require(pasta.Boosts)
local Passes=require(pasta.Passes)
local function pessoa(a)
	local f=Instance.new("Folder")
	for k,v in a do f:SetAttribute(k,v) end
	return f
end
return function(t)
	local e=t.expect
	t.test("Sem boost nada muda",function()
		local p=pessoa({})
		for _,tipo in B.Tipos do
			e.equal(B.vezes(p,tipo.id),1)
			e.equal(B.proximo(p,tipo).vezes,2)
		end
		e.equal(Passes.forca(p),1)
	end)
	t.test("Nivel maior substitui o menor e o Tudo vale para todos",function()
		e.equal(B.vezes(pessoa({BoostChute=3}),"Chute"),3)
		e.equal(B.vezes(pessoa({BoostChute=3}),"Treino"),1)
		local p=pessoa({BoostChute=2,BoostTudo=4})
		for _,id in {"Chute","Treino","Moedas","Sorte","Tudo"} do e.equal(B.vezes(p,id),4) end
		e.equal(B.vezes(pessoa({BoostChute=5,BoostTudo=2}),"Chute"),5)
	end)
	t.test("Multiplica com a loja",function()
		e.equal(Passes.forca(pessoa({BoostChute=3,PasseForca=true})),6)
		e.equal(Passes.poderDoChute(pessoa({Poder=100,BoostTudo=5,PasseForca=true})),1000)
	end)
	t.test("Nunca vende um nivel que nao melhora nada",function()
		e.equal(B.proximo(pessoa({BoostTudo=3}),B.achar("Chute")).vezes,4)
		e.equal(B.proximo(pessoa({BoostTudo=5}),B.achar("Moedas")),nil)
		e.equal(B.proximo(pessoa({BoostChute=3,BoostTreino=3,BoostMoedas=4,BoostSorte=3}),B.achar("Tudo")).vezes,4)
		e.equal(B.proximo(pessoa({BoostChute=3,BoostTreino=3,BoostMoedas=4}),B.achar("Tudo")).vezes,2) -- falta a sorte
	end)
	t.test("Sorte x5 da exatamente 5 vezes a chance do Secreto",function()
		local C=require(pasta.Config)
		local id=C.Campos[1][20]
		e.truthy(math.abs(C.chancesCampo(1,5)[id]/C.chancesCampo(1,1)[id]-5)<1e-6)
	end)
	t.test("x5 direto so aparece quando sai mais barato",function()
		local function preco(passe) return passe.preco end
		for _,tipo in B.Tipos do
			local d,soma=B.oferta(pessoa({}),tipo,preco)
			e.equal(d,tipo.direto)
			e.equal(soma,if tipo.id=="Tudo" then 72 else 24)
			e.equal(#B.passesDe(tipo),5)
			e.equal(tipo.direto.vezes,tipo.niveis[#tipo.niveis].vezes)
		end
		local chute=B.achar("Chute")
		local _,soma=B.oferta(pessoa({BoostChute=2}),chute,preco)
		e.equal(soma,21)
		e.equal(B.oferta(pessoa({BoostChute=3}),chute,preco),nil) -- 16 separados contra 18
		e.equal(B.oferta(pessoa({BoostChute=5}),chute,preco),nil)
		e.equal(B.oferta(pessoa({}),chute,function() return nil end),nil) -- preco ainda nao chegou
	end)
	t.test("Desconto de 25% em tudo",function()
		local tudo=B.achar("Tudo")
		for i,n in tudo.niveis do
			local soma=0
			for _,tipo in B.Tipos do if tipo~=tudo then soma+=tipo.niveis[i].preco end end
			e.equal(n.preco,soma*0.75)
		end
		for _,tipo in B.Tipos do
			local soma=0
			for _,n in tipo.niveis do soma+=n.preco end
			e.equal(tipo.direto.preco,soma*0.75)
		end
	end)
	t.test("Recibo repetido nao muda nada e nivel menor nao rebaixa",function()
		local Compras=require(game.ServerScriptService.ChuteDeAura.Compras)
		local r=Compras.somar(nil,"Chute",3,{id="a"})
		e.equal(r.niveis.Chute,3) e.equal(#r.recibos,1)
		r=Compras.somar(r,"Chute",3,{id="a"})
		e.equal(#r.recibos,1)
		r=Compras.somar(r,"Chute",2,{id="b"})
		e.equal(r.niveis.Chute,3) e.equal(#r.recibos,2)
		r=Compras.somar(r,"Sorte",5,{id="c"})
		e.equal(r.niveis.Sorte,5) e.equal(r.niveis.Chute,3)
		for i=1,150 do r=Compras.somar(r,"Chute",2,{id="x"..i}) end
		e.equal(#r.recibos,100) e.equal(r.niveis.Chute,3)
	end)
	t.test("Dados ruins de compra viram dados seguros",function()
		local Compras=require(game.ServerScriptService.ChuteDeAura.Compras)
		local r=Compras.limpar({niveis={Chute="5",Sorte=0/0,Treino=4,[1]=3},recibos={"x",{id="ok"}}})
		e.equal(r.niveis.Chute,nil) e.equal(r.niveis.Sorte,nil) e.equal(r.niveis.Treino,4) e.equal(#r.recibos,1)
		e.equal(next(Compras.limpar("lixo").niveis),nil)
	end)
	t.test("Niveis e precos sempre sobem e nenhum passe se repete",function()
		local vistos={}
		for _,tipo in B.Tipos do
			for i,n in tipo.niveis do
				if i>1 then e.truthy(n.vezes>tipo.niveis[i-1].vezes and n.preco>tipo.niveis[i-1].preco) end
				if n.id>0 then e.falsy(vistos[n.id]) vistos[n.id]=true end
			end
			local d=tipo.direto
			if d.id>0 then e.falsy(vistos[d.id]) vistos[d.id]=true end
		end
	end)
end
