-- Casos determinísticos. Execute com o UnitTestRunner no servidor de teste.
local pasta = game.ReplicatedStorage.ChuteDeAura
local Z = require(pasta.ZonasVoo)
local C = require(pasta.Config)
return function(t)
	local e = t.expect
	t.test("As seis faixas incluem o limite inferior",function()
		for i,h in {0,1500,4000,8000,15000,25000} do
			e.equal(Z.zonaEm(h),i)
			if h>0 then e.equal(Z.zonaEm(h-0.01),i-1) end
		end
	end)
	t.test("Gol sem ruptura e economia continuam independentes",function()
		e.equal(C.metros(499,1,3,1.1),0)
		e.equal(C.tempoGol(0,nil),C.FestaGol)
		e.equal(C.sorteBola(0,10000),1)
		e.equal(C.sorteBola(1,8000),1.8)
		e.equal(C.sorteBola(2,30000),2.2)
		e.equal(C.sorteBola(2,1e15),10) -- so pela altura
		e.equal(C.fatorSorte(1),1)
		e.equal(C.fatorSorte(99),10)
		e.equal(C.sorteBola(2,1e15,C.fatorSorte(C.SorteCheia)),100) -- altura e Sorte no maximo
		e.falsy(C.superChute(4999,1))
		e.truthy(C.superChute(5000,1) and not C.superChute(5000,2))
		local antes = 0
		for i=0,150 do
			local s = C.sorteAltura(10^(i/10))
			e.truthy(s>=antes)
			antes = s
		end
	end)
	t.test("Treino aumenta altitude e duração",function()
		local anterior = 0
		for _,f in {500,625,1000,2000} do
			local p = Z.planejar(C.metros(f,1,0,1))
			e.truthy(p.total > anterior)
			anterior = p.total
		end
	end)
	for _,altura in {9000,10000,15000,25000,50000,1e6,1e15} do
		t.test("Pausa, velocidade e retorno a partir de "..altura,function()
			local p = Z.planejar(altura)
			e.truthy(p.subida>=2.6 and p.chao-p.inicioQueda>=1.1 and p.chao-p.inicioQueda<p.subida/2)
			e.truthy(p.inicioQueda-p.subida>=0.5 and p.inicioQueda-p.subida<=1)
			e.equal(Z.amostrar(p,0),0)
			e.equal(Z.amostrar(p,p.subida+0.4),altura)
			e.equal(Z.amostrar(p,p.chao),0)
			e.equal(Z.amostrar(p,p.total),0)
			e.near(Z.altitude(p.uFim)/altura,1,0.000001)
			local h0,v0 = 0,1
			for j=1,240 do
				local h,_,v = Z.amostrar(p,p.subida*j/240)
				e.truthy(h>=h0 and v<=v0+1e-6)
				h0,v0=h,v
			end
			for j=1,239 do
				local h,_,v = Z.amostrar(p,p.inicioQueda+(p.chao-p.inicioQueda)*j/240)
				e.truthy(h<=h0 and v>=v0-1e-6)
				h0,v0=h,v
			end
		end)
	end
end
