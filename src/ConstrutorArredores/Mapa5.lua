--!nocheck
-- Galaxia: borda da pedra viva (cristais, cupulas, antenas), ilhotas ligadas por pontes de luz e uma espiral de estrelas embaixo.
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local X = { semente = 55 }
local ROCHA, ROCHA2 = rgb(64, 48, 118), rgb(86, 66, 150)
local NEON = { rgb(120, 235, 255), rgb(235, 120, 255), rgb(150, 130, 255), rgb(255, 214, 110) }
local BR = rgb(236, 238, 255)

local function moldes(E)
	for i, cor in { rgb(120, 235, 255), rgb(235, 120, 255), rgb(160, 140, 255) } do
		E.molde("CristalEstelar" .. i, M.Neon, function(D)
			for k = 0, 4 do
				local h = if k == 0 then 20 else 8 + k % 3 * 3
				local g = if k == 0 then C(0, 0, 0) else A(0, k * 1.57, 0) * C(3.6, 0, 0) * A(0, 0, -0.42)
				local c = if k % 2 == 0 then cor else cor:Lerp(rgb(60, 40, 140), 0.35)
				D.P(V(3.6, h, 3.6), g * C(0, h / 2 - 1.5, 0), c) D.piramide(1.8, 4, g * C(0, h - 1.5, 0), cor:Lerp(rgb(255, 255, 255), 0.5))
			end
		end)
	end
	E.molde("Cupula", nil, function(D)
		D.bola(24, C(0, 1, 0), rgb(130, 220, 255)) D.disco(13, 3, C(0, 1.5, 0), BR) D.disco(12.4, 1, C(0, 5, 0), rgb(150, 150, 210))
		for k = 0, 3 do D.P(V(1, 25, 1), C(0, 1, 0) * A(0, k * 0.785, 0) * A(math.pi / 2, 0, 0), BR) end
		D.P(V(8, 8, 12), C(0, 4, 13), BR) D.P(V(5, 6, 1), C(0, 3, 19.2), rgb(60, 50, 120)) D.disco(0.4, 9, C(0, 17, 0), BR) D.bola(2, C(0, 22, 0), rgb(255, 110, 150))
	end)
	E.molde("Antena", nil, function(D)
		D.disco(5, 3, C(0, 1.5, 0), rgb(110, 100, 170)) D.disco(1.4, 14, C(0, 9, 0), BR)
		local g = C(0, 19, 2) * A(0.9, 0, 0)
		for k = 0, 3 do D.disco(5 + k * 2.4, 1.2, g * C(0, k * 1.1, 0), if k % 2 == 0 then BR else rgb(200, 204, 240)) end
		D.disco(0.5, 10, g * C(0, 6, 0), rgb(110, 100, 170)) D.bola(2, g * C(0, 11, 0), rgb(255, 110, 150))
	end)
	E.molde("Satelite", nil, function(D)
		D.P(V(10, 10, 18), C(0, 0, 0), rgb(255, 208, 100)) D.disco(5, 6, C(0, 0, 12) * A(math.pi / 2, 0, 0), BR) D.disco(7, 1.4, C(0, 0, 16) * A(math.pi / 2, 0, 0), rgb(200, 204, 240))
		for s = -1, 1, 2 do D.P(V(6, 1.2, 1.2), C(s * 8, 0, 0), BR) for k = 0, 2 do D.P(V(11, 0.8, 14), C(s * (16.4 + k * 12), 0, 0), rgb(60, 110, 230)) D.P(V(11.6, 0.6, 1), C(s * (16.4 + k * 12), 0.3, 0), BR) end end
	end)
	E.molde("Estacao", nil, function(D)
		for k = 0, 19 do
			local a = k * math.pi / 10
			local g = A(0, a, 0) * C(0, 0, 60)
			D.P(V(20, 12, 14), g, if k % 2 == 0 then BR else rgb(206, 210, 242)) D.P(V(12, 4, 14.6), g * C(0, 1, 0), if k % 5 == 0 then rgb(255, 120, 200) else rgb(90, 200, 255))
		end
		for k = 0, 3 do D.vara(V(0, 0, 0), (A(0, k * math.pi / 2, 0) * C(0, 0, 56)).Position, 5, rgb(170, 172, 220)) end
		D.disco(17, 26, C(0, 0, 0), BR) D.disco(17.6, 5, C(0, 5, 0), rgb(90, 200, 255)) D.disco(12, 14, C(0, 18, 0), rgb(206, 210, 242)) D.bola(20, C(0, 26, 0), rgb(130, 220, 255))
		D.disco(1.4, 40, C(0, 50, 0), rgb(170, 172, 220)) D.bola(5, C(0, 71, 0), rgb(255, 110, 150)) D.piramide(14, 20, C(0, -13, 0) * A(math.pi, 0, 0), rgb(170, 172, 220))
	end)
	E.molde("Ovni", nil, function(D)
		D.disco(14, 3, C(0, 0, 0), rgb(196, 200, 236)) D.disco(10, 3, C(0, 2.4, 0), rgb(160, 164, 214)) D.disco(9, 3, C(0, -2.4, 0), rgb(130, 134, 190)) D.bola(12, C(0, 4, 0), rgb(130, 255, 200))
		for k = 0, 9 do local a = k * 0.628 D.bola(2.2, C(math.cos(a) * 13.4, 0, math.sin(a) * 13.4), if k % 2 == 0 then rgb(255, 214, 90) else rgb(255, 110, 200)) end
	end)
	E.molde("Foguete", nil, function(D)
		D.disco(7, 34, C(0, 24, 0), BR) D.disco(7.4, 4, C(0, 34, 0), rgb(255, 90, 130)) D.disco(5.6, 5, C(0, 43.4, 0), rgb(255, 90, 130)) D.disco(3.6, 5, C(0, 48, 0), rgb(255, 90, 130)) D.bola(5, C(0, 51, 0), rgb(255, 90, 130))
		D.disco(3, 1, C(0, 28, 6.8) * A(math.pi / 2, 0, 0), rgb(90, 200, 255)) D.disco(5, 4, C(0, 5.4, 0), rgb(90, 90, 140))
		for k = 0, 3 do D.cunha(V(1.6, 16, 9), A(0, k * math.pi / 2 + 0.785, 0) * C(0, 11, 10.6) * A(0, math.pi, 0), rgb(255, 90, 130)) end
	end)
	E.molde("ArvoreAlien", nil, function(D)
		D.vara(V(0, -1, 0), V(1, 12, 0), 2, rgb(110, 80, 170)) D.vara(V(1, 11, 0), V(-1, 20, 1), 1.5, rgb(110, 80, 170))
		for k = 0, 4 do local a = k * 1.257 D.bola(6 - k % 2 * 1.4, C(math.cos(a) * 5, 17 + k % 3 * 3, math.sin(a) * 5), if k % 2 == 0 then rgb(90, 240, 210) else rgb(150, 130, 255)) end
		D.bola(7.4, C(0, 24, 0), rgb(120, 250, 220))
	end)
	E.molde("Astronauta", nil, function(D)
		D.bola(4.4, C(0, 8.6, 0), BR) D.P(V(3.2, 2.2, 1), C(0, 8.8, 1.9), rgb(255, 190, 70)) D.P(V(4, 4.4, 2.6), C(0, 4.8, 0), BR) D.P(V(3, 3.6, 1.6), C(0, 5, -2), rgb(180, 184, 224))
		for s = -1, 1, 2 do D.P(V(1.5, 4, 1.7), C(s * 2.7, 5, 0) * A(0, 0, s * 0.4), BR) D.P(V(1.7, 3.2, 2), C(s * 1.1, 1.6, 0), BR) end
		D.P(V(0.3, 13, 0.3), C(4.4, 6.5, 0), rgb(200, 204, 240)) D.P(V(5.4, 3.6, 0.3), C(7.2, 11, 0), rgb(255, 110, 200))
	end)
end

function X.montar(E)
	local r = E.r
	E.camada0 = -0.1
	moldes(E)
	local MEIO = -110
	-- borda: gomos de pedra tiram a cara de retangulo --------------------------
	E.regiao("Borda")
	local gomos = {}
	for k = -4, 4 do for s = -1, 1, 2 do table.insert(gomos, { k * 80, MEIO + s * 205, r:NextNumber(34, 62) }) end end
	for k = -2, 2 do for s = -1, 1, 2 do table.insert(gomos, { s * 342, MEIO + k * 84, r:NextNumber(34, 62) }) end end
	for k, q in gomos do
		E.disco("Pedra", q[3], 14, C(q[1], -7.22 - k * 0.006, q[2]), rgb(50, 36, 92), M.Slate)
		E.disco("Brilho", q[3] + 3, 1.4, C(q[1], -4 - k * 0.01, q[2]), rgb(170, 95, 255), M.Neon)
		E.meia("Raiz", q[3] * 0.94, 50 + k % 4 * 18, C(q[1], -14, q[2]), rgb(42, 30, 80), M.Slate)
	end
	E.reservaRet(-310, 310, -286, 64)
	E.reservaRet(-70, 70, -380, -280)
	local function naBorda(n, raio, f)
		E.espalha(n // 4, -390, -312, -330, 120, raio, f) E.espalha(n // 4, 312, 390, -330, 120, raio, f)
		E.espalha(n // 4, -370, 370, 66, 128, raio, f) E.espalha(n // 4, -370, 370, -350, -288, raio, f)
	end
	E.regiao("BordaPredios")
	for _, q in { { -350, -60 }, { 350, -170 }, { -200, 100 }, { 210, 100 }, { 180, -322 }, { -190, -322 } } do E.em("Cupula", q[1], q[2], math.atan2(-q[1], -(q[2] + 110)), 1.1) E.reserva(q[1], q[2], 20) end
	for _, q in { { 346, 10 }, { -350, -210 }, { 80, 104 }, { -300, -318 }, { 300, -318 } } do E.em("Antena", q[1], q[2], r:NextNumber(0, 6), 1.3) E.reserva(q[1], q[2], 14) end
	E.em("Foguete", -80, 104, 0, 1.1) E.reserva(-80, 104, 16)
	E.disco("Pouso", 15, 1, C(-80, E.topo(1) - 0.5, 104), rgb(120, 110, 190)) E.disco("PousoLuz", 16.4, 1, C(-80, E.topo(0.5) - 0.5, 104), NEON[4], M.Neon)
	E.regiao("BordaCristais")
	naBorda(52, 7, function(x, z, k) E.em("CristalEstelar" .. (k % 3 + 1), x, z, r:NextNumber(0, 6), r:NextNumber(0.6, 1.3), -0.6) end)
	naBorda(28, 7, function(x, z) E.em("ArvoreAlien", x, z, r:NextNumber(0, 6), r:NextNumber(0.8, 1.3)) end)
	naBorda(12, 6, function(x, z, k) E.em("Astronauta", x, z, r:NextNumber(0, 6), 1) end)
	naBorda(32, 5, function(x, z) local a = r:NextNumber(4, 8) E.disco("CrateraBorda", a, 1, C(x, E.topo(1.5) - 0.5, z), ROCHA2, M.Slate) E.disco("Cratera", a * 0.7, 1, C(x, E.topo(2) - 0.5, z), rgb(34, 24, 70), M.Slate) end)

	-- ilhotas flutuantes, ligadas por pontes de luz ------------------------------
	local ilhas = {
		{ -520, 30, -40, 66, "Cupula" }, { 530, -20, 20, 70, "Antena" }, { -500, -26, -300, 56, "ArvoreAlien" }, { 520, 34, -270, 58, "Foguete" },
		{ -180, 22, 300, 62, "Cupula" }, { 200, -20, 330, 68, "Antena" }, { 0, 48, 470, 52, "ArvoreAlien" }, { -230, 30, -520, 60, "Foguete" }, { 250, -24, -540, 64, "Cupula" },
		{ 0, 60, -640, 58, "ArvoreAlien" }, { -400, 60, 240, 44, "Antena" }, { 430, 66, 210, 46, "ArvoreAlien" }, { -690, 70, -190, 50, "Antena" }, { 700, 74, -130, 52, "Cupula" },
	}
	for k, q in ilhas do
		E.regiao("Ilhota" .. k)
		local x, y, z, raio = q[1], q[2], q[3], q[4]
		local t = y + raio * 0.5
		E.disco("Topo", raio, 9, C(x, t - 4.6, z), ROCHA, M.Slate)
		E.meia("Raiz", raio * 0.96, raio * (1 + k % 3 * 0.2), C(x, t - 9, z), rgb(42, 30, 80), M.Slate)
		E.meia("Raiz", raio * 0.5, raio * 1.7, C(x + raio * 0.2, t - 9, z), rgb(52, 38, 98), M.Slate)
		E.disco("Relva", raio * 0.94, 1.4, C(x, t, z), if k % 2 == 0 then rgb(70, 190, 180) else rgb(130, 100, 210), M.Grass)
		E.disco("Aro", raio + 1.4, 1.6, C(x, t - 5, z), NEON[k % 4 + 1], M.Neon)
		E.em(q[5], x, z, r:NextNumber(0, 6), 1.5, t + 0.6)
		for j = 1, 5 do
			local a = j * 1.257 + k
			local px, pz = x + math.cos(a) * raio * 0.66, z + math.sin(a) * raio * 0.66
			if j % 2 == 0 then E.em("ArvoreAlien", px, pz, a, r:NextNumber(0.9, 1.4), t) else E.em("CristalEstelar" .. (j % 3 + 1), px, pz, a, r:NextNumber(0.8, 1.4), t - 1) end
		end
		if k <= 9 then -- ponte de luz ate a pedra principal
			local alvo = V(math.clamp(x, -345, 345), -1, math.clamp(z, -315, 95))
			local d = V(x, 0, z) - V(alvo.X, 0, alvo.Z)
			local fim = V(x, t, z) - d.Unit * raio * 0.96
			local n = 9
			for j = 0, n - 1 do
				local p = alvo:Lerp(fim, (j + 0.5) / n) + V(0, math.sin((j + 0.5) / n * math.pi) * 12, 0)
				E.P("PonteLuz", V(12, 1, 9), CFrame.lookAt(p, V(fim.X, p.Y, fim.Z)), NEON[j % 2 + 1], M.Neon, { Transparency = 0.25 })
			end
		end
	end

	E.regiao("Naves")
	E.em("Estacao", -640, 330, 0.3, 1.5, 230) E.em("Estacao", 620, -620, 0.3, 1.1, 170)
	for k, q in { { 480, 190, 60 }, { -560, 210, -480 }, { 300, 250, 480 }, { -300, 150, 560 }, { 760, 160, 180 } } do E.poe("Satelite", C(q[1], q[2], q[3]) * A(0.4, k, 0.3), 1.6) end
	for k, q in { { -430, 120, 100 }, { 420, 130, -420 }, { 120, 150, 260 }, { -640, 140, 40 }, { 60, 170, -470 } } do E.poe("Ovni", C(q[1], q[2], q[3]) * A(0.15, k, 0.1), 1.6) end
	for k, q in { { 640, 260, 300 }, { -420, 300, -640 } } do
		E.poe("Foguete", C(q[1], q[2], q[3]) * A(0.9, k * 2, 0), 1.6)
	end
	E.regiao("Cometas")
	for k, q in { { -300, 330, 120, 0.4 }, { 400, 360, -260, 2 }, { 100, 300, -760, 3.4 }, { -720, 300, -420, 5 } } do
		local g = C(q[1], q[2], q[3]) * A(0, q[4], 0) * A(0.35, 0, 0)
		E.bola("Cometa", 22, g, rgb(226, 248, 255), M.Neon)
		for j = 1, 6 do E.elip("Cauda", V(20 - j * 2.4, 20 - j * 2.4, 46), g * C(0, 0, 16 + j * 26), NEON[j % 2 + 1], M.Neon, { Transparency = 0.3 + j * 0.09 }) end
	end
	E.regiao("Asteroides") -- cinturao em volta da pedra
	for k = 1, 78 do
		local a = k * 0.0806 + r:NextNumber(-0.05, 0.05)
		local d = r:NextNumber(760, 880)
		local t = r:NextNumber(9, 34)
		E.copa("Asteroide", V(t, t * 0.75, t * 0.85), C(math.cos(a) * d, -40 + math.sin(a * 2) * 60 + r:NextNumber(-14, 14), MEIO + math.sin(a) * d) * A(k, k * 2, 0), if k % 3 == 0 then ROCHA2 else rgb(104, 90, 146), "", M.Slate)
	end

	-- galaxia em espiral la embaixo: e o que se ve no vazio quando a bola sobe
	E.regiao("EspiralMeio")
	local FUNDO = -330
	E.elip("Nucleo", V(330, 40, 330), C(0, FUNDO, MEIO), rgb(255, 226, 170), M.Neon, { Transparency = 0.15 })
	for braco = 0, 3 do
		E.regiao("EspiralBraco" .. braco)
		local function pt(p)
			local a, d = braco * math.pi / 2 + p * 3.4, 110 + p * 780
			return V(math.cos(a) * d, FUNDO - 8 - braco * 2, MEIO + math.sin(a) * d)
		end
		for k = 1, 30 do
			local p = k / 30
			local c, prox = pt(p), pt(p + 0.02)
			local cor = NEON[3]:Lerp(if braco % 2 == 0 then rgb(235, 90, 220) else rgb(70, 190, 255), p)
			E.elip("Nevoa", V(120 - p * 60, 10, 190), CFrame.lookAt(c, prox), cor, M.Neon, { Transparency = 0.5 + p * 0.25 })
			for _ = 1, 2 do E.bola("Estrela", r:NextNumber(5, 14), C(c.X + r:NextNumber(-60, 60), FUNDO + r:NextNumber(4, 24), c.Z + r:NextNumber(-60, 60)), cor:Lerp(rgb(255, 255, 255), 0.6), M.Neon) end
		end
	end
end

return X
