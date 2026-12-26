--!nocheck
-- Praia: faixa de areia movimentada em volta do muro e mar com recifes, barcos, ilhas e bichos.
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local X = { semente = 22 }
local BR, MAD, AREIA = rgb(255, 255, 255), rgb(166, 118, 74), rgb(246, 220, 160)
local CORES = { rgb(255, 90, 110), rgb(60, 170, 255), rgb(255, 200, 60), rgb(80, 210, 160) }
local MAR = -1.6 -- altura da agua funda

local function moldes(E)
	E.molde("Coqueiro", nil, function(D)
		local cf = C(0, 0, 0)
		for k = 1, 5 do
			cf = cf * A(0, 0, 0.07)
			D.disco(1.1 - k * 0.1, 4.2, cf * C(0, 2, 0), if k % 2 == 0 then rgb(150, 104, 64) else rgb(176, 126, 80))
			cf = cf * C(0, 3.8, 0)
		end
		for k = 0, 6 do
			local g = cf * A(0, k * math.pi * 2 / 7, 0)
			local cor = if k % 2 == 0 then rgb(58, 178, 88) else rgb(96, 208, 96)
			D.P(V(2.8, 0.5, 6), g * A(-0.12, 0, 0) * C(0, 0.2, 2.6), cor)
			D.cunha(V(2.8, 0.5, 5), g * C(0, -0.6, 7) * A(0.5, 0, 0) * A(0, math.pi, 0), cor)
		end
		for k = 0, 2 do D.bola(1.7, cf * A(0, k * 2.1, 0) * C(1.1, -0.9, 0), rgb(112, 74, 46)) end
	end)
	for i, cor in CORES do
		E.molde("GuardaSol" .. i, nil, function(D)
			D.disco(0.25, 9, C(0, 4.5, 0), BR)
			for k = 0, 7 do
				local g = C(0, 9, 0) * A(0, k * math.pi / 4, 0)
				D.cunha(V(4.2, 2, 5.2), g * C(0, -0.3, 2.6) * A(0, math.pi, 0), if k % 2 == 0 then cor else BR)
			end
			for s = -1, 1, 2 do -- cadeiras
				D.P(V(2.6, 0.4, 5), C(s * 4.4, 1.1, 1.4), if s < 0 then cor else BR)
				D.P(V(2.6, 0.4, 3.4), C(s * 4.4, 2.2, -1.9) * A(0.8, 0, 0), if s < 0 then cor else BR)
				D.P(V(2.2, 1, 0.4), C(s * 4.4, 0.5, 3), MAD) D.P(V(2.2, 1, 0.4), C(s * 4.4, 0.5, -0.6), MAD)
			end
		end)
	end
	E.molde("TorreSalvaVidas", nil, function(D)
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do D.vara(V(sx * 5.4, 0, sz * 5.4), V(sx * 4, 9, sz * 4), 0.8, MAD) end end
		D.P(V(11, 0.8, 11), C(0, 9.4, 0), MAD)
		D.P(V(8, 6, 8), C(0, 12.8, -0.6), rgb(255, 90, 80))
		D.P(V(6, 3, 0.6), C(0, 13.6, 3.4), rgb(120, 210, 250))
		D.telhado(11, 3.4, 11, C(0, 15.8, 0), BR)
		D.vara(V(0, 0, 11), V(0, 9.4, 5.2), 0.7, BR)
		D.P(V(0.3, 7, 0.3), C(4.6, 19, 0), BR) D.P(V(3.4, 2.2, 0.3), C(6.4, 21.2, 0), rgb(255, 206, 60))
	end)
	E.molde("Quiosque", nil, function(D)
		D.P(V(16, 4, 10), C(0, 2, 0), rgb(212, 158, 98)) D.P(V(17.4, 0.7, 11.4), C(0, 4.3, 0), BR)
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do D.disco(0.45, 11, C(sx * 7.4, 5.5, sz * 4.6), MAD) end end
		D.piramide(12, 6, C(0, 10.6, 0), rgb(226, 180, 104)) D.piramide(8, 5, C(0, 14, 0), rgb(240, 200, 124))
		for k = -1, 1 do D.disco(0.8, 1.6, C(k * 4, 5.4, 3), CORES[k + 2]) end
		for k = -1, 1, 2 do D.disco(1.3, 2.6, C(k * 5, 1.3, 8.6), MAD) end
	end)
	for i, cor in { BR, rgb(255, 120, 110), rgb(255, 214, 90) } do
		E.molde("Veleiro" .. i, nil, function(D)
			D.P(V(9, 4, 22), C(0, 1.4, 0), if i == 1 then rgb(60, 120, 220) else BR)
			D.cunha(V(9, 4, 9), C(0, 1.4, 15.4) * A(math.pi, 0, 0) * A(0, 0, 0), if i == 1 then rgb(60, 120, 220) else BR)
			D.P(V(9.4, 0.7, 22.4), C(0, 3.4, 0), rgb(222, 170, 110))
			D.P(V(5, 3, 7), C(0, 5, -4), rgb(250, 240, 224))
			D.disco(0.5, 36, C(0, 20, 3), rgb(140, 96, 62))
			D.cunha(V(0.4, 28, 14), C(0, 20, -4.6), cor)
			D.cunha(V(0.4, 22, 9), C(0, 17, 8.2) * A(0, math.pi, 0), cor)
			D.P(V(0.4, 2, 4), C(0, 37, 1), CORES[i])
		end)
	end
	E.molde("Lancha", nil, function(D)
		D.P(V(8, 3, 16), C(0, 1.4, 0), BR) D.cunha(V(8, 3, 9), C(0, 1.4, 12.4) * A(math.pi, 0, 0), BR)
		D.P(V(8.3, 0.9, 16.2), C(0, 1.8, 0), rgb(255, 90, 90)) D.P(V(6.4, 2.4, 6), C(0, 4, 0), rgb(250, 250, 255))
		D.P(V(6.6, 1.8, 0.6), C(0, 4.8, 3.2) * A(-0.4, 0, 0), rgb(80, 180, 240)) D.P(V(2, 2.4, 2), C(0, 2.6, -9), rgb(50, 56, 80))
	end)
	E.molde("Farol", nil, function(D)
		for k = 0, 5 do D.disco(11 - k * 1.1, 12, C(0, 6 + k * 12, 0), if k % 2 == 0 then BR else rgb(236, 70, 74)) end
		D.disco(8.6, 2, C(0, 73, 0), rgb(60, 70, 110)) D.disco(4.6, 9, C(0, 78, 0), rgb(255, 236, 150))
		D.piramide(7, 7, C(0, 82.4, 0), rgb(236, 70, 74)) D.P(V(5, 8, 1), C(0, 4, 10.8), MAD)
		D.P(V(18, 10, 14), C(18, 5, 0), BR) D.telhado(21, 6, 17, C(18, 10, 0), rgb(236, 70, 74))
	end)
	E.molde("NavioCruzeiro", nil, function(D)
		D.P(V(34, 18, 130), C(0, 5, 0), BR) D.cunha(V(34, 18, 40), C(0, 5, 85) * A(math.pi, 0, 0), BR)
		D.P(V(34.6, 5, 130.4), C(0, 0, 0), rgb(40, 80, 170))
		for k = 0, 3 do
			D.P(V(30 - k * 3, 7, 104 - k * 14), C(0, 17.6 + k * 7, -8 - k * 2), if k % 2 == 0 then rgb(250, 250, 255) else rgb(232, 240, 252))
			for s = -1, 1, 2 do D.P(V(0.6, 3, 92 - k * 14), C(s * (15 - k * 1.5), 18 + k * 7, -8 - k * 2), rgb(70, 160, 230)) end
		end
		for k = 0, 1 do D.disco(5, 16, C(0, 50, -20 - k * 18) * A(-0.15, 0, 0), if k == 0 then rgb(255, 90, 90) else rgb(255, 200, 60)) end
		D.P(V(16, 0.6, 24), C(0, 14.6, 52), rgb(90, 200, 250))
	end)
	E.molde("CasteloAreia", nil, function(D)
		D.P(V(9, 4, 9), C(0, 2, 0), rgb(236, 200, 128))
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do D.disco(2.2, 7, C(sx * 4.4, 3.5, sz * 4.4), rgb(244, 212, 144)) D.piramide(2.4, 3, C(sx * 4.4, 7, sz * 4.4), rgb(226, 186, 112)) end end
		D.disco(2.6, 9, C(0, 4.5, 0), rgb(250, 220, 156)) D.P(V(0.2, 4, 0.2), C(0, 11, 0), MAD) D.P(V(2.4, 1.4, 0.2), C(1.3, 12.2, 0), rgb(255, 90, 110))
	end)
	E.molde("Pranchas", nil, function(D)
		for k = -2, 2 do D.disco(1.5, 0.4, C(k * 3.4, 4.6, 0) * A(1.4, 0, 0), CORES[k % 4 + 1]) D.P(V(3, 7, 0.4), C(k * 3.4, 4, 0) * A(-0.17, 0, 0), CORES[k % 4 + 1]) D.P(V(0.5, 8, 0.5), C(k * 3.4, 4, 0.05) * A(-0.17, 0, 0), BR) end
		D.P(V(18, 0.6, 0.6), C(0, 3, -1), MAD)
	end)
	E.molde("RedeVolei", nil, function(D)
		for s = -1, 1, 2 do D.disco(0.4, 9, C(s * 13, 4.5, 0), rgb(60, 110, 220)) end
		D.P(V(26, 0.5, 0.3), C(0, 8.4, 0), BR) D.P(V(26, 0.4, 0.3), C(0, 5, 0), BR)
		for k = -6, 6 do D.P(V(0.2, 3.4, 0.2), C(k * 2, 6.7, 0), BR) end
		D.P(V(26, 0.2, 0.2), C(0, 6.7, 0), BR)
	end)
	for i, cor in { rgb(255, 120, 150), rgb(255, 170, 80), rgb(190, 120, 240) } do
		E.molde("Coral" .. i, nil, function(D)
			for k = 0, 6 do
				local a, h = k * 0.9, 5 + k % 3 * 2.4
				local b = V(math.cos(a) * 1.6, 0, math.sin(a) * 1.6)
				local t = V(math.cos(a) * 5, h, math.sin(a) * 5)
				D.vara(b, t, 1.6, cor) D.bola(2.4, C(t), cor:Lerp(BR, 0.3))
			end
			D.bola(5, C(0, 0.6, 0), cor:Lerp(rgb(80, 40, 90), 0.2))
		end)
	end
	E.molde("Boia", nil, function(D)
		D.disco(2.4, 2, C(0, 0.6, 0), rgb(255, 90, 80)) D.disco(1.3, 5, C(0, 4, 0), BR) D.bola(2, C(0, 7.2, 0), rgb(255, 206, 60))
	end)
	E.molde("Naufragio", nil, function(D)
		local c1, c2, c3 = rgb(122, 82, 56), rgb(154, 106, 72), rgb(96, 64, 46)
		D.P(V(18, 12, 44), C(0, 6, 0), c1) D.cunha(V(18, 12, 18), C(0, 6, 31) * A(math.pi, 0, 0), c1)
		D.P(V(19, 1.4, 45), C(0, 12.4, 0), c2) D.P(V(18, 9, 14), C(0, 17, -15), c1) D.P(V(19.4, 1.4, 15.4), C(0, 22, -15), c2)
		for s = -1, 1, 2 do
			D.P(V(1, 3, 62), C(s * 9, 14, 8), c3)
			for k = 0, 2 do D.disco(1.8, 1, C(s * 9.2, 7, -12 + k * 12) * A(0, 0, math.pi / 2), rgb(60, 40, 34)) end
		end
		D.vara(V(0, 12, 4), V(0, 52, 4), 2, c3) D.vara(V(-13, 42, 4), V(13, 42, 4), 1.4, c3) D.vara(V(-10, 26, 4), V(10, 26, 4), 1.4, c3)
		D.P(V(20, 14, 0.7), C(0, 34, 5), rgb(236, 228, 210)) D.P(V(6, 6, 1), C(0, 35, 5.2), rgb(210, 70, 70)) D.vara(V(0, 12, 38), V(0, 22, 54), 1.4, c3)
	end)
end

function X.montar(E)
	local r = E.r
	E.camada0 = -0.1
	moldes(E)
	E.reservaRet(-312, 312, -290, 66)
	E.reservaRet(-84, 84, -390, -270) -- sol gigante

	-- praia com contorno curvo no lugar do retangulo ------------------------------
	E.regiao("Orla")
	local gomos = {}
	for k = -3, 3 do table.insert(gomos, { k * 118, -388, r:NextNumber(46, 78) }) table.insert(gomos, { k * 118, 168, r:NextNumber(46, 78) }) end
	for k = -2, 2 do for s = -1, 1, 2 do table.insert(gomos, { s * 408, -110 + k * 112, r:NextNumber(46, 80) }) end end
	for k, q in gomos do
		E.disco("Areia", q[3], 3, C(q[1], -0.12 - 1.5 - k * 0.004, q[2]), AREIA, M.Sand)
		E.disco("Espuma", q[3] + 11, 3, C(q[1], -0.62 - 1.5 - k * 0.004, q[2]), rgb(240, 252, 255))
		E.disco("Raso", q[3] + 58, 3, C(q[1], -1.08 - 1.5 - k * 0.003, q[2]), rgb(110, 224, 232))
	end

	E.regiao("AreiaMolhada")
	for k = 1, 16 do
		local lado = k % 4
		local x, z
		if lado == 0 then x, z = r:NextNumber(-380, 380), 130 elseif lado == 1 then x, z = 366, r:NextNumber(-330, 110) elseif lado == 2 then x, z = -366, r:NextNumber(-330, 110) else x, z = (if k > 8 then 1 else -1) * r:NextNumber(120, 380), -345 end
		E.mancha("Duna", x, z, r:NextNumber(16, 30), 0.5, if k % 2 == 0 then rgb(236, 204, 138) else rgb(255, 234, 182), M.Sand)
	end

	-- movimento na areia --------------------------------------------------------------
	E.regiao("Orla2")
	for _, q in { { 352, -60, -math.pi / 2 }, { -352, -160, math.pi / 2 }, { -150, 116, 0 }, { 190, 116, 0 }, { 250, -346, math.pi }, { -250, -346, math.pi } } do E.em("TorreSalvaVidas", q[1], q[2], q[3], 1.15) E.reserva(q[1], q[2], 14) end
	for _, q in { { 340, -200, -math.pi / 2 }, { -340, -20, math.pi / 2 }, { 20, 96, 0 }, { -170, -330, math.pi }, { 170, -330, math.pi } } do E.em("Quiosque", q[1], q[2], q[3], 1.3) E.reserva(q[1], q[2], 17) end
	for _, q in { { 356, 40, 0 }, { -356, -270, 0 }, { 100, 124, math.pi / 2 }, { -290, 112, math.pi / 2 } } do
		E.placa("Quadra", q[1], q[2], 26, 44, q[3], 0.9, rgb(255, 226, 160), M.Sand)
		for s = -1, 1, 2 do local g = C(q[1], 0, q[2]) * A(0, q[3], 0) E.P("Linha", V(26, 0.4, 0.8), g * C(0, 0.3, s * 21.6), rgb(60, 140, 240)) E.P("Linha", V(0.8, 0.4, 44), g * C(s * 12.6, 0.3, 0), rgb(60, 140, 240)) end
		E.em("RedeVolei", q[1], q[2], q[3], 1) E.reserva(q[1], q[2], 27)
	end
	local function naAreia(n, raio, f)
		E.espalha(n // 4, 318, 440, -380, 160, raio, f) E.espalha(n // 4, -440, -318, -380, 160, raio, f)
		E.espalha(n // 4, -400, 400, 70, 190, raio, f) E.espalha(n // 4, -400, 400, -420, -296, raio, f)
	end
	naAreia(48, 9, function(x, z, k) E.em("GuardaSol" .. (k % 4 + 1), x, z, r:NextNumber(0, 6), 1) E.placa("Toalha", x + 5, z + 7, 3.4, 7, r:NextNumber(0, 3), 1, CORES[(k + 1) % 4 + 1]) end)
	naAreia(12, 7, function(x, z, k) if k % 2 == 0 then E.em("CasteloAreia", x, z, k, 0.9) else E.em("Pranchas", x, z, k, 1) end end)
	E.regiao("Coqueiros")
	naAreia(88, 7, function(x, z) E.em("Coqueiro", x, z, r:NextNumber(0, 6.28), r:NextNumber(0.9, 1.5)) end)
	E.regiao("Orla3")
	naAreia(32, 3, function(x, z, k) E.bola("BolaPraia", 3, C(x, 1.4, z), CORES[k % 4 + 1]) end)

	-- pieres ------------------------------------------------------------------------------
	E.regiao("Pieres")
	for _, q in { { 420, -130, 0 }, { -420, 20, math.pi }, { 60, 200, -math.pi / 2 } } do
		local g = C(q[1], 0, q[2]) * A(0, q[3], 0)
		E.P("Pier", V(150, 1.2, 12), g * C(70, 3.2, 0), rgb(200, 150, 98), M.WoodPlanks)
		E.P("Pier", V(30, 1.2, 46), g * C(150, 3.2, 0), rgb(200, 150, 98), M.WoodPlanks)
		for k = 0, 6 do for s = -1, 1, 2 do E.disco("Estaca", 1.1, 11, g * C(8 + k * 22, 1, s * 6.4), MAD, M.Wood) end end
		E.poe("Lancha", g * C(96, MAR, 14) * A(0, math.pi / 2, 0), 1)
		E.poe("Veleiro" .. (if q[1] > 0 then 2 else 3), g * C(120, MAR, -20) * A(0, math.pi / 2, 0), 0.9)
		E.poe("Quiosque", g * C(150, 3.8, 0) * A(0, -math.pi / 2, 0), 1)
		E.reserva((g * C(90, 0, 0)).X, (g * C(90, 0, 0)).Z, 95)
	end

	-- mar ------------------------------------------------------------------------------------
	E.reservaRet(-500, 500, -480, 260)
	local ilhas = { { 579, -583 }, { 278, -798 }, { -243, -713 }, { -589, -455 }, { -676, -94 }, { -96, 511 }, { -509, 494 }, { 470, 417 }, { 789, -2 } }
	for _, q in ilhas do E.reserva(q[1], q[2], 92) end
	E.regiao("AguaTons")
	for k, q in ilhas do -- agua rasa em volta de cada ilha
		E.disco("Espuma", 80, 3, C(q[1], MAR + 0.35 - 1.5, q[2]), rgb(240, 252, 255))
		E.mancha("Raso", q[1], q[2], 112, (MAR + 0.2 + 0.1) / 0.22 + k * 0.01, rgb(110, 224, 232))
	end
	E.espalha(13, -960, 960, -1060, 840, 70, function(x, z, k)
		E.mancha("Fundo", x, z, r:NextNumber(50, 95), (MAR + 0.15 + 0.1) / 0.22 + k * 0.01, if k % 2 == 0 then rgb(24, 122, 200) else rgb(52, 190, 226))
	end, true)
	E.regiao("Farol")
	E.disco("Pedra", 42, 9, C(720, 0, -300), rgb(150, 146, 150), M.Slate) E.disco("Grama", 36, 2, C(720, 5, -300), rgb(98, 192, 96), M.Grass)
	E.em("Farol", 716, -300, -1.2, 1.25, 6) E.reserva(720, -300, 60)
	for k = 1, 9 do local a = k * 0.7 E.copa("Rochedo", V(20, 14, 18) * r:NextNumber(0.7, 1.2), C(720 + math.cos(a) * 44, 1, -300 + math.sin(a) * 44) * A(0, k, 0), rgb(140, 136, 144), "", M.Slate) end
	E.regiao("Barcos")
	E.em("NavioCruzeiro", -800, 260, 0.5, 1.5, MAR) E.reserva(-800, 260, 130)
	E.poe("Naufragio", C(640, MAR - 5, 170) * A(0, 0.8, 0) * A(-0.2, 0, 0.3), 1.25) E.reserva(640, 170, 46)
	do -- baleia
		local g, az, cl = C(-430, MAR, -880) * A(0, 0.9, 0), rgb(70, 116, 186), rgb(226, 238, 250)
		E.elip("Baleia", V(44, 34, 92), g * C(0, 4, 0), az)
		E.elip("Barriga", V(40, 26, 74), g * C(0, 0, 8), cl)
		E.vara("Cauda", V(0, 0, 0) + (g * C(0, 4, -38)).Position, (g * C(0, 14, -60)).Position, 9, az)
		for s = -1, 1, 2 do
			E.elip("Nadadeira", V(28, 3, 13), g * C(s * 12, 15, -64) * A(0, s * 0.5, s * 0.25), az)
			E.elip("Nadadeira", V(26, 3, 12), g * C(s * 26, 2, 12) * A(0, -s * 0.5, -s * 0.3), az)
			E.bola("Olho", 3, g * C(s * 18.6, 8, 28), rgb(20, 24, 44))
			for k = 0, 2 do E.elip("Jato", V(3, 14, 3), g * C(s * k * 3, 28 - k * 1.5, 18) * A(0, 0, -s * k * 0.25), rgb(214, 244, 255)) end
		end
		E.reserva(-430, -880, 60)
	end
	E.espalha(12, -930, 930, -1000, 800, 40, function(x, z, k) E.em("Veleiro" .. (k % 3 + 1), x, z, r:NextNumber(0, 6), r:NextNumber(1.2, 1.9), MAR) end)
	E.espalha(7, -900, 900, -900, 740, 34, function(x, z)
		local a = r:NextNumber(0, 6.28)
		E.em("Lancha", x, z, a, 1.5, MAR)
		for s = -1, 1, 2 do E.P("Rastro", V(2.4, 1, 60), C(x, MAR - 0.1, z) * A(0, a + s * 0.16, 0) * C(s * 3, 0, -40), rgb(240, 252, 255)) end
	end)
	for k = 1, 8 do -- golfinhos saltando, em pares
		local a = (k // 2) * 1.57 + 0.5
		local s = 1.5 + k % 2 * 0.4
		local g = C(math.cos(a) * 590 + k % 2 * 24, MAR + 3 + k % 2 * 4, -110 + math.sin(a) * 520 + k % 2 * 16) * A(0, a + 1.2, 0) * A(-0.45, 0, 0)
		local cor = rgb(92, 150, 210)
		E.elip("Golfinho", V(5, 5.4, 17) * s, g, cor)
		E.elip("Barriga", V(4.2, 4, 13) * s, g * C(0, -0.9 * s, 0.8 * s), rgb(222, 236, 248))
		E.elip("Bico", V(1.6, 1.3, 5) * s, g * C(0, -0.4 * s, 9 * s), cor)
		E.cunha("Barbatana", V(0.6, 3.2, 3.6) * s, g * C(0, 3.4 * s, -0.8 * s) * A(0, math.pi, 0), rgb(70, 124, 190))
		E.elip("Cauda", V(7.4, 0.8, 2.8) * s, g * C(0, 0, -9 * s), rgb(70, 124, 190))
		E.disco("Espirro", 6 * s, 1, C(g.X, MAR + 0.1, g.Z), rgb(236, 250, 255))
	end
	E.regiao("Recifes")
	E.espalha(11, -720, 720, -760, 520, 30, function(x, z, k)
		E.disco("Recife", 30, 3, C(x, MAR + 0.55 - 1.5, z), rgb(70, 200, 214))
		for j = 1, 4 do local a = j * 1.57 + k E.em("Coral" .. ((j + k) % 3 + 1), x + math.cos(a) * 15, z + math.sin(a) * 15, a, r:NextNumber(0.9, 1.5), MAR - 1.5) end
	end)
	for k = 0, 27 do -- boias marcando a area de banho
		local a = k * math.pi / 14
		E.em("Boia", math.cos(a) * 556, -110 + math.sin(a) * 420, 0, 1.1, MAR)
	end
	E.regiao("Ondas")
	for k = 1, 46 do -- cristas de espuma
		local a = r:NextNumber(0, 6.283)
		local d = r:NextNumber(1.02, 1.75)
		local x, z = math.cos(a) * 540 * d, -110 + math.sin(a) * 470 * d
		if not E.livre(x, z, 12) then continue end
		for j = -1, 1 do E.P("Onda", V(3, 1, 20), C(x, MAR + 0.1, z) * A(0, -a + j * 0.22, 0) * C(-math.abs(j) * 2.6, 0, j * 18), rgb(226, 248, 255)) end
	end

	-- mais vida nas ilhas que ja existem
	E.regiao("Ilhas")
	for k, q in ilhas do
		for j = 1, 6 do
			local a = j * 1.05 + k
			E.em("Coqueiro", q[1] + math.cos(a) * 56, q[2] + math.sin(a) * 42, a, r:NextNumber(1.5, 2.2), 3.4)
		end
		if k % 2 == 0 then E.em("Quiosque", q[1] + 50, q[2] + 20, r:NextNumber(0, 6), 1.5, 4) else E.em("GuardaSol" .. (k % 4 + 1), q[1] - 50, q[2] + 20, k, 1.6, 4) E.em("GuardaSol" .. ((k + 1) % 4 + 1), q[1] - 40, q[2] + 36, k, 1.6, 3) end
	end
end

return X
