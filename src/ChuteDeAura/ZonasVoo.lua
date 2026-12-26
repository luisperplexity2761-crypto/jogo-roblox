--!strict
-- Única tabela de altitudes. Cada limite é inclusivo e o próximo é exclusivo.
-- 1 stud de altitude virtual vale 1 m no placar do jogo, preservando os recordes.
-- Para expandir: adicione uma linha em ordem crescente. Reutilize um cenário
-- pelo campo "arte". A última zona sempre continua até a altura máxima do chute.
local Z = {}
local rgb = Color3.fromRGB
Z.Zonas = {
	{ metros=0, nome="ILHAS FLUTUANTES", arte="ilhas", icone="☁️", gravidade=1,
		cor=rgb(98,204,255), topo=rgb(33,112,229), luz=rgb(255,253,250), ambiente=rgb(157,185,222),
		densidade=0.22, nevoa=1.1, contraste=0.03, saturacao=0.06, vento=0.65, rastro=rgb(140,240,255) },
	{ metros=200, nome="ESTRATOSFERA", arte="estratosfera", icone="🚀", gravidade=0.65,
		cor=rgb(49,93,181), topo=rgb(8,16,59), luz=rgb(221,234,255), ambiente=rgb(125,147,202),
		densidade=0.10, nevoa=0.4, contraste=0.06, saturacao=-0.06, vento=0.17, rastro=rgb(155,190,255) },
	{ metros=1000, nome="ÓRBITA BAIXA", arte="orbita", icone="🌎", gravidade=0.17,
		cor=rgb(11,16,40), topo=rgb(1,2,9), luz=rgb(222,240,255), ambiente=rgb(94,120,181),
		densidade=0.02, nevoa=0, contraste=0.07, saturacao=0.08, vento=0.012, rastro=rgb(66,216,255) },
	{ metros=5000, nome="CINTURÃO DE ASTEROIDES", arte="rochas", icone="☄️", gravidade=0.27,
		cor=rgb(68,31,63), topo=rgb(7,8,24), luz=rgb(255,228,205), ambiente=rgb(180,137,131),
		densidade=0.035, nevoa=0.1, contraste=0.08, saturacao=0.1, vento=0.055, rastro=rgb(255,158,71) },
	{ metros=25000, nome="NEBULOSA PROFUNDA", arte="nebulosa", icone="🌌", gravidade=0.14,
		cor=rgb(180,41,155), topo=rgb(31,12,94), luz=rgb(246,195,255), ambiente=rgb(150,95,239),
		densidade=0.17, nevoa=1.6, contraste=0.11, saturacao=0.24, vento=0.035, rastro=rgb(49,255,249) },
	{ metros=125000, nome="VAZIO CÓSMICO", arte="vazio", icone="🌀", gravidade=0.085,
		cor=rgb(29,12,77), topo=rgb(2,1,13), luz=rgb(214,244,255), ambiente=rgb(111,83,221),
		densidade=0.045, nevoa=0.1, contraste=0.11, saturacao=0.19, vento=0.025, rastro=rgb(174,118,255) },
}
Z.FovMin, Z.FovMax = 70, 98
Z.Pausa, Z.Pouso, Z.CorteRede = 0.85, 1.85, 1.5
Z.CorteSuper, Z.SubidaSuper = 0.8, 0.7 -- superchute: cena da rede mais curta e subida com 70% do tempo
Z.Reentrada = Z.Zonas[3].metros -- abaixo desta altitude, só na descida
Z.Fogo, Z.Faisca = rgb(255,86,15), rgb(255,222,73)
-- >>> AJUSTE AQUI A DISTÂNCIA <<<
-- Metros do melhor chute possível (verde, todos os anéis e sorte no acaso) com a força que fura a rede do campo 1 (500).
-- Daí em diante é proporcional à força: o dobro de força, o dobro de metros. A conta está em Config.metros.
-- As zonas acima seguem esta escala: quem fura a rede do campo N chega na zona N.
Z.MetrosNaRede = 100
Z.Teto = 1e15
-- sorte da bola em cada altura; entre uma linha e outra ela cresce sem parar
-- o maximo so pela altura e 10; a Sorte do jogador multiplica o resto (Config.sorteBola)
Z.PatamaresSorte = { {0,1}, {40,1.5}, {100,1.8}, {500,2.2}, {2500,2.7}, {12000,3.3}, {60000,4}, {300000,5}, {1.5e6,6.5}, {1e7,10} }
Z.EscalaFinal = 0.33 -- largura de cada unidade de logaritmo natural em unidades de cenário
Z.Centro = Vector3.new(0,20000,0) -- estúdio local, sem mover o personagem nem perder precisão
Z.BolaY = 1.7
Z.AlturaRetorno = 6.5

function Z.zonaEm(h: number): number
	for i = #Z.Zonas, 2, -1 do
		if h >= Z.Zonas[i].metros then return i end
	end
	return 1
end

-- Cada camada ocupa uma unidade de cenário. Na última, a câmera comprime a
-- distância em escala logarítmica para que até bilhões de studs caibam na viagem.
function Z.coordenada(h: number): number
	local i = Z.zonaEm(h)
	local base, prox = Z.Zonas[i].metros, Z.Zonas[i+1]
	if prox then return i-1 + (h-base)/(prox.metros-base) end
	local largura = base - Z.Zonas[i-1].metros
	return i-1 + Z.EscalaFinal * math.log(1+(h-base)/(largura*Z.EscalaFinal))
end

function Z.altitude(u: number): number
	local i = math.clamp(math.floor(u)+1, 1, #Z.Zonas)
	local base, prox = Z.Zonas[i].metros, Z.Zonas[i+1]
	local parte = math.max(0, u-i+1)
	if prox then return base + parte*(prox.metros-base) end
	local largura = base - Z.Zonas[i-1].metros
	return base + largura*Z.EscalaFinal*(math.exp(parte/Z.EscalaFinal)-1)
end

-- O servidor integra os trechos a partir do repouso no ápice.
-- A velocidade é contínua nas fronteiras. Usamos uma velocidade terminal
-- suave no espaço visual: v/(v+arrasto). O relógio ajusta a duração sem
-- depender da taxa de quadros. A subida tem curva propria (subidaEm).
local arrasto = 0.30
export type Trecho = { topo:number, inicio:number, fim:number, g:number, v:number }
function Z.planejar(altura: number, super: boolean?)
	local pico = math.clamp(altura, 0, Z.Teto)
	local fim = Z.coordenada(pico)
	local trechos: {Trecho} = {}
	local v, tempo, topo = 0, 0, fim
	for i = Z.zonaEm(pico), 1, -1 do
		local g = Z.Zonas[i].gravidade
		local ds = topo - (i-1)
		if ds > 0 then
			local final = math.sqrt(v*v+2*g*ds)
			local dt = ds + arrasto*2*ds/(final+v)
			table.insert(trechos,{topo=topo, inicio=tempo, fim=tempo+dt, g=g, v=v})
			v, tempo = final, tempo+dt
		end
		topo = i-1
	end
	-- >>> AJUSTE AQUI a velocidade: menos segundos = mais rapido <<<
	local subida = math.max(2.6, 1.2+0.48*fim)
	if super then subida *= Z.SubidaSuper end
	local queda = math.max(1.1, 0.5+0.2*fim) -- cai como um meteoro
	return { pico=pico, uFim=fim, trechos=trechos, tempo=tempo, vmax=v/(v+arrasto),
		subida=subida, inicioQueda=subida+Z.Pausa, chao=subida+Z.Pausa+queda,
		total=subida+Z.Pausa+queda+Z.Pouso }
end
export type Plano = typeof(Z.planejar(Z.MetrosNaRede))

-- Subida: velocidade maxima desde o chute e freio so perto do topo.
Z.Freio = 0.75 -- parte do tempo da subida em que a bola comeca a frear (0 a 1)
-- s = tempo da subida, de 0 a 1. Devolve quanto do caminho ja subiu e a velocidade, de 1 a 0.
local function subidaEm(s: number): (number, number)
	local a = Z.Freio
	local q = math.max(0, (s-a)/(1-a))
	local andou = if q > 0 then a+(1-a)*(q-q^3+q^4/2) else s
	return andou/((1+a)/2), 1-q*q*(3-2*q)
end

-- Altitude real do placar, posição de cenário e velocidade normalizada.
function Z.amostrar(p: Plano, t: number): (number, number, number)
	if t <= 0 then return 0, 0, 1 end
	if t >= p.chao then return 0, 0, 0 end
	if t >= p.subida and t <= p.inicioQueda then return p.pico, p.uFim, 0 end
	if t < p.subida then
		local parte, v = subidaEm(t/p.subida)
		local u = p.uFim*math.min(parte,1)
		return math.min(p.pico,Z.altitude(u)), u, v
	end
	local k = (t-p.inicioQueda)/(p.chao-p.inicioQueda)
	local instante = k*p.tempo
	for _,s in p.trechos do
		if instante <= s.fim then
			local dt, b = instante-s.inicio, s.v+arrasto
			local tau = 2*dt/(b+math.sqrt(b*b+2*s.g*dt))
			local v = s.v+s.g*tau
			local u = math.max(0, s.topo-tau*(s.v+v)/2)
			return math.min(p.pico,Z.altitude(u)), u, math.clamp(v/(v+arrasto)/p.vmax,0,1)
		end
	end
	return 0,0,0
end
return Z
