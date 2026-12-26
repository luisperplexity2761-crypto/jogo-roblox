local RS=game:GetService("ReplicatedStorage").ChuteDeAura
local C,G,I,P,V=require(RS.Config),require(RS.Grupo),require(RS.Index),require(RS.Premios),require(RS.Venda)
local S=require(game:GetService("ServerScriptService").ChuteDeAura.GrupoServidor)
local id=G.Bau.craque
return function(t)
	local e=t.expect
	t.test("O craque do grupo rende igual a um Raro da ilha 3",function()
		local c,raro=C.craque(id),C.craque(C.Campos[3][7])
		e.equal(raro.raridade,"Raro") e.truthy(c.exclusivo)
		e.near(C.bonusCraque(c),C.bonusCraque(raro)) e.equal(C.treinoCraque(c),C.treinoCraque(raro))
		e.equal(C.multSorte(0,0,c),C.multSorte(0,0,raro))
	end)
	t.test("Ele nao sai em gol e nao conta no Index",function()
		for campo=1,6 do e.equal(C.chancesCampo(campo,50)[id],nil) end
		e.falsy(I.marcar(I.novo(),id,1))
		for _,lista in I.Cartas do e.falsy(table.find(lista,id)) end
	end)
	t.test("O bau sai uma vez so e continua salvo",function()
		local p=Instance.new("Folder")
		p:SetAttribute("AreaMax",2)
		local d={moedas=0,cristais=0,cristaisTotal=0,colecao={},edicoes={},extras=P.limpar({})}
		local m,k=S.entregar(p,d)
		e.equal(m,P.moedas(G.Bau.moedas,2)) e.equal(k,G.Bau.cristais)
		e.equal(d.moedas,m) e.equal(d.cristais,k) e.equal(d.colecao[id],1)
		d.extras=P.limpar(d.extras)
		e.equal(S.entregar(p,d),nil)
		e.equal(d.moedas,m) e.equal(d.colecao[id],1)
		e.equal(P.limpar({grupo="sim"}).grupo,nil)
	end)
	t.test("So quem esta no grupo ganha o bonus",function()
		local p=Instance.new("Folder")
		e.equal(G.vezes(p),1)
		p:SetAttribute("NoGrupo",true)
		e.near(G.vezes(p),1+G.BonusMoedas/100)
	end)
end
