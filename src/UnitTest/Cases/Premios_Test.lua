local pasta=game.ReplicatedStorage.ChuteDeAura
local P=require(pasta.Premios)
local C=require(pasta.Config)
local Areas=require(game.ReplicatedStorage.ChuteDeAuraAreas.ConfigAreas)
return function(t)
	local e=t.expect
	t.test("O dia vira a meia-noite de Brasilia",function()
		local meiaNoite=20000*86400+3*3600
		e.equal(P.dia(meiaNoite),20000)
		e.equal(P.dia(meiaNoite-1),19999)
	end)
	t.test("Sequencia do premio diario",function()
		e.equal(P.proximaSerie(0,0,100),1)
		e.equal(P.proximaSerie(99,1,100),2)
		e.equal(P.proximaSerie(100,2,100),nil)
		e.equal(P.proximaSerie(98,5,100),1) -- pulou um dia
		e.equal(P.proximaSerie(99,7,100),1) -- semana completa recomeca
		e.equal(P.proximaSerie(101,3,100),nil) -- relogio voltou
	end)
	t.test("Tres missoes diferentes, iguais para todos",function()
		for dia=20000,20060 do
			local a,b=P.missoesDoDia(dia),P.missoesDoDia(dia)
			e.equal(#a,P.PorDia)
			e.deepEqual(a,b)
			e.truthy(a[1]~=a[2] and a[2]~=a[3] and a[1]~=a[3])
			for _,id in a do e.truthy(P.Missoes[id]) end
		end
	end)
	t.test("Dados ruins viram dados seguros",function()
		local r=P.limpar({diario={dia=-3,serie=99},missoes={dia=5,p={gols=1e9,nada=4},pegas={gols="sim"}},codigos={A=true,[1]=true,B=2},ajustes={Geral=0/0,Musica=500,calmo=1,semConvites=true},chuteira=1e9,guia="x"})
		e.deepEqual(r,{diario={dia=0,serie=7},missoes={dia=5,p={gols=10},pegas={}},codigos={A=true},ajustes={Musica=100,semConvites=true},chuteira=C.ChuteiraMaxima,guia=false})
		e.equal(P.limpar(nil).chuteira,0)
		e.deepEqual(P.limpar(r),r)
	end)
	t.test("Chuteira e precos sempre sobem",function()
		for n=0,C.ChuteiraMaxima-1 do
			e.truthy(C.custoChuteira(n+1)>C.custoChuteira(n))
			e.truthy(C.treinoChuteira(n+1)>C.treinoChuteira(n))
		end
		for i=2,#Areas.Areas do e.truthy(Areas.Areas[i].preco>Areas.Areas[i-1].preco) end
	end)
end
