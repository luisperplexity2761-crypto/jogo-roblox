-- Casos determinísticos. Execute com o UnitTestRunner no servidor de teste.
local pasta = game.ReplicatedStorage.ChuteDeAura
local Z = require(pasta.ZonasVoo)
local C = require(pasta.Config)
return function(t)
	local e = t.expect
	t.test("As seis faixas incluem o limite inferior",function()
		for i,h in {0,200,1000,5000,25000,125000} do
			e.equal(Z.zonaEm(h),i)
			if h>0 then e.equal(Z.zonaEm(h-0.01),i-1) end
		end
	end)
	t.test("Gol sem ruptura e economia continuam independentes",function()
		e.equal(C.metros(499,1,3,1.1),0)
		e.equal(C.tempoGol(0,nil),C.FestaGol)
		e.equal(C.sorteBola(0,10000),1)
		e.equal(C.sorteBola(1,100),1.8)
		e.equal(C.sorteBola(2,500),2.2)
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
	t.test("Distância proporcional: 500 de força chega no máximo a 100 m",function()
		local function melhor(poder,area) return C.metros(poder*C.BarraPerfeita,area,3,1.1) end
		e.near(melhor(500,1),100,0.001)
		e.near(melhor(1000,1),200,0.001)
		e.near(melhor(5000,1),1000,0.001)
		e.near(melhor(2500,1),melhor(2500,2),0.001) -- a força decide, não o campo
		for area=1,6 do
			local r = C.resistencia(area)
			e.equal(Z.zonaEm(melhor(r,area)),area)
			e.truthy(C.metros(r,area,0,0.9)>0)
		end
	end)
	t.test("Superchute proporcional até um quadrilhão, sem ultrapassar o teto",function()
		for area=1,6 do
			for _,bonus in {1,1.45} do
				for _,barra in {0,0.45,0.85,1} do
					local anterior = 0
					for _,poder in {5e7-1,5e7,5e7+1,1e8,5e8,1e9-1,1e9,1e9+1,1e12,7e13,5e14,1e15-1,1e15,2e15} do
						local f = C.forcaEfetiva(poder*bonus,barra,barra==0.85,area,1,0)
						local m = C.metros(f,area,3,0.9,poder)
						e.truthy(m >= anterior and m <= Z.Teto)
						if poder >= 1e9 then e.equal(m,math.min(poder,Z.Teto)) end
						if poder < 1e15 then e.truthy(m < Z.Teto) end
						anterior = m
					end
				end
			end
		end
		local fraco = C.metros(5e14,6,3,0.9,1e15)
		local plano = Z.planejar(fraco,true)
		e.equal(Z.amostrar(plano,plano.subida),Z.Teto)
		e.equal(Z.amostrar(plano,plano.total),0)
	end)
	t.test("Treino aumenta altitude e duração",function()
		local anterior = 0
		for _,f in {500,5000,50000,500000,5000000} do
			local p = Z.planejar(C.metros(f,1,0,1))
			e.truthy(p.total >= anterior)
			anterior = p.total
		end
	end)
	for _,altura in {40,100,1000,9000,25000,125000,1e6,1e15} do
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
