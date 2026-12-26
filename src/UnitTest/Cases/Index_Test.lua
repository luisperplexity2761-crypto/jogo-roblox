-- Index: o que conta, o que nunca some, premios e a chance minima.
local pasta=game.ReplicatedStorage.ChuteDeAura
local C=require(pasta.Config)
local I=require(pasta.Index)
local P=require(pasta.Premios)
return function(t)
	local e=t.expect
	local a,b=C.Campos[1][1],C.Campos[1][2]
	local secreto=C.Campos[1][20]
	local function cheio(ate,grupo)
		local index=I.novo()
		for _,id in I.Cartas[grupo or "completo"] do I.marcar(index,id,ate) end
		return index
	end
	t.test("Tamanhos: 19 por ilha, 114 no total e 6 secretos à parte",function()
		e.equal(#I.Grupos,11)
		for i=1,6 do e.equal(#I.Cartas["campo"..i],19) end
		e.equal(#I.Cartas.completo,114)
		e.equal(#I.Cartas.Secreto,6)
		e.equal(#I.Cartas.Comum+#I.Cartas.Raro+#I.Cartas.Epico+#I.Cartas.Lendario+#I.Cartas.Mitico,114)
	end)
	t.test("Secreto e exclusivo não contam nos indexes comuns",function()
		for _,id in I.Cartas.completo do
			local c=C.craque(id)
			e.truthy(c.raridade~="Secreto" and not c.exclusivo)
		end
		e.falsy(table.find(I.Cartas.Secreto,"peleco"))
		e.truthy(table.find(I.Cartas.Secreto,"puskanhao"))
	end)
	t.test("Diamond conta Gold e Normal; Normal não conta Gold",function()
		local x=I.novo()
		I.marcar(x,a,3) I.marcar(x,b,1)
		e.truthy(I.tem(x,a,1) and I.tem(x,a,2) and I.tem(x,a,3))
		e.truthy(I.tem(x,b,1)) e.falsy(I.tem(x,b,2))
		I.marcar(x,a,1)
		e.truthy(I.tem(x,a,3)) -- nunca diminui
		e.falsy(I.marcar(x,"peleco",1)) e.falsy(I.marcar(x,"inexistente",1))
	end)
	t.test("Cada versão completa só com a versão certa",function()
		local x=cheio(1)
		e.truthy(I.completo(x,"campo1_1") and I.completo(x,"Mitico_1") and I.completo(x,"completo_1"))
		e.falsy(I.completo(x,"campo1_2")) e.falsy(I.completo(x,"Secreto_1")) e.falsy(I.completo(x,"impossivel"))
		e.falsy(I.completo(x,"nada"))
	end)
	t.test("Impossível pede as três versões e dispensa os secretos",function()
		e.falsy(I.completo(cheio(2),"impossivel"))
		e.truthy(I.completo(cheio(3),"impossivel"))
	end)
	t.test("Os seis secretos dão o Eusebicudo",function()
		local x=cheio(1,"Secreto")
		e.truthy(I.completo(x,"Secreto_1"))
		local _,_,quem,k=I.premio("Secreto_1")
		e.equal(quem,"eusebicudo") e.equal(k,1)
	end)
	t.test("All Stars dá o Neymar 2011 em cada edição e o Impossível dá o Peleco",function()
		for v=1,3 do
			local _,_,quem,k=I.premio("completo_"..v)
			e.equal(quem,"neymar2011") e.equal(k,v)
		end
		local _,_,quem,k=I.premio("impossivel")
		e.equal(quem,"peleco") e.equal(k,1)
	end)
	t.test("Todo index dá um craque exclusivo, e nenhum se repete entre indexes",function()
		local dono={}
		for chave,g in I.Chaves do
			local _,_,quem=I.premio(chave)
			e.truthy(quem and C.craque(quem) and C.craque(quem).exclusivo)
			e.truthy(dono[quem]==nil or dono[quem]==g.grupo)
			dono[quem]=g.grupo
		end
		for id in C.Exclusivos do e.truthy(dono[id]) end
	end)
	t.test("Gold e Diamond dão o mesmo exclusivo nessa edição",function()
		for _,g in I.Grupos do
			local _,_,um=I.premio(g.."_1")
			local _,_,tres,k=I.premio(g.."_3")
			e.truthy(um) e.equal(um,tres) e.equal(k,3)
			e.truthy(C.craque(um).exclusivo)
		end
	end)
	t.test("Todo exclusivo existe, tem a força pedida e não sai em gol",function()
		for id,x in C.Exclusivos do
			e.near(C.treinoCraque(C.craque(id)),x.treino,0.051)
			for campo=1,6 do e.equal(C.chancesCampo(campo,50)[id],nil) end
		end
	end)
	t.test("Dados salvos ruins viram seguros e os bons voltam iguais",function()
		e.equal(I.limpar("x"),nil)
		local r=I.limpar({v={[a]=9,[b]=3,x=1,peleco=1,[secreto]=0/0},p={campo1_1=true,nada=true,Raro_2="sim"}})
		e.deepEqual(r,{v={[b]=3},p={campo1_1=true}})
		e.deepEqual(P.limpar({index=r}).index,r)
		e.equal(P.limpar({}).index,nil)
	end)
	t.test("Com qualquer sorte ninguém some e a soma dá 100%",function()
		for _,sorte in {1,2,10,100,500,5000,200000} do
			for campo=1,6 do
				local soma,chances=0,C.chancesCampo(campo,sorte)
				for i,id in C.Campos[campo] do
					local p=chances[id]
					soma+=p
					if i<20 then e.truthy(p>=math.min(C.PisoChance,sorte/C.Escada[i])-1e-12) end
				end
				e.near(soma,1,1e-9)
			end
		end
	end)
	t.test("Com sorte 1 as chances continuam as da escada",function()
		local chances=C.chancesCampo(1,1)
		for i,id in C.Campos[1] do
			if i>1 then e.near(chances[id],1/C.Escada[i],1e-12) end
		end
	end)
end
