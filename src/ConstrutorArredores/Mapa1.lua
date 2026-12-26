--!nocheck
-- Campinho: interior em volta da cidade (rio, fazenda, vila, lago, parque) e morros fechando a borda.
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local X = { semente = 71 }
local BR, MAD, TER = rgb(255, 255, 255), rgb(140, 96, 62), rgb(214, 184, 132)
local VERDE = { rgb(96, 184, 118), rgb(142, 214, 112), rgb(124, 206, 110), rgb(108, 194, 112) }

local function moldes(E)
	for i, c in { { rgb(255, 244, 222), rgb(226, 92, 80) }, { rgb(176, 220, 246), rgb(70, 110, 190) }, { rgb(255, 214, 130), rgb(140, 90, 170) }, { rgb(248, 186, 196), rgb(92, 150, 110) } } do
		E.molde("Casa" .. i, nil, function(D)
			D.P(V(20, 11, 15), C(0, 5.5, 0), c[1])
			D.P(V(20.8, 1.4, 15.8), C(0, 0.7, 0), rgb(150, 144, 150))
			D.telhado(23, 8, 18.6, C(0, 11, 0), c[2])
			D.P(V(2.6, 8, 2.6), C(6, 16.4, -3), rgb(170, 96, 80))
			D.P(V(3.2, 1, 3.2), C(6, 20.6, -3), BR)
			D.P(V(3.8, 7, 0.6), C(0, 3.6, 7.5), MAD)
			D.P(V(6.4, 0.6, 4), C(0, 8, 8.8), c[2])
			for s = -1, 1, 2 do
				D.P(V(4.6, 4.6, 0.5), C(s * 6.4, 6, 7.5), BR)
				D.P(V(3.6, 3.6, 0.8), C(s * 6.4, 6, 7.5), rgb(96, 176, 236))
				D.P(V(4.6, 4.6, 0.5), C(s * 6, 6, -7.5), BR)
				D.P(V(3.6, 3.6, 0.8), C(s * 6, 6, -7.5), rgb(96, 176, 236))
				D.P(V(0.5, 4.6, 4.6), C(s * 10, 6, 0), BR)
				D.P(V(0.8, 3.6, 3.6), C(s * 10, 6, 0), rgb(96, 176, 236))
			end
		end)
	end
	E.molde("Celeiro", nil, function(D)
		D.P(V(34, 18, 26), C(0, 9, 0), rgb(204, 62, 56))
		D.telhado(37, 7, 32, C(0, 18, 0), rgb(92, 74, 88))
		D.telhado(37.4, 8, 18, C(0, 22, 0), rgb(110, 90, 104))
		D.P(V(12, 13, 0.6), C(0, 6.5, 13), BR)
		D.P(V(10.4, 11.4, 1), C(0, 6, 13), rgb(150, 44, 44))
		for s = -1, 1, 2 do
			D.P(V(1, 14.6, 1.3), C(0, 6, 13) * A(0, 0, s * 0.74), BR)
			D.P(V(1.2, 18, 1.2), C(s * 17, 9, 13), BR)
			D.P(V(5, 5, 0.8), C(s * 11, 10, 13), BR)
		end
		D.P(V(34, 1.2, 1), C(0, 17.4, 13), BR)
	end)
	E.molde("Silo", nil, function(D)
		D.disco(7, 34, C(0, 17, 0), rgb(214, 220, 230))
		for k = 0, 3 do D.disco(7.3, 0.9, C(0, 5 + k * 8.6, 0), rgb(160, 170, 188)) end
		D.bola(14, C(0, 34, 0), rgb(204, 62, 56))
	end)
	E.molde("Moinho", nil, function(D)
		for k = 0, 3 do D.disco(9 - k * 1.2, 9, C(0, 4.5 + k * 9, 0), if k % 2 == 0 then rgb(255, 246, 228) else rgb(242, 226, 200)) end
		D.bola(13, C(0, 37, 0), rgb(196, 86, 70))
		D.P(V(4, 7, 1), C(0, 3.5, 8.8), MAD)
		D.disco(1.6, 4, C(0, 36, 7) * A(math.pi / 2, 0, 0), MAD)
		for k = 0, 3 do
			local a = C(0, 36, 8.6) * A(0, 0, k * math.pi / 2 + 0.4)
			D.P(V(1, 22, 0.6), a * C(0, 11, 0), MAD)
			D.P(V(5, 16, 0.4), a * C(2.6, 13.4, 0), BR)
		end
	end)
	E.molde("Feno", nil, function(D)
		D.disco(3, 5, C(0, 3, 0) * A(0, 0, math.pi / 2), rgb(236, 200, 96))
		D.disco(2.2, 5.3, C(0, 3, 0) * A(0, 0, math.pi / 2), rgb(214, 172, 74))
	end)
	E.molde("Trator", nil, function(D)
		D.P(V(5, 4, 9), C(0, 4.4, 1), rgb(60, 160, 84))
		D.P(V(5.4, 4.4, 4.6), C(0, 8, -2), rgb(120, 200, 240))
		D.P(V(6.2, 0.7, 5.6), C(0, 10.4, -2), rgb(60, 160, 84))
		D.P(V(0.7, 4, 0.7), C(1.4, 8, 4), rgb(50, 50, 60))
		for s = -1, 1, 2 do
			for k, w in { { 3.4, -3 }, { 2, 4.4 } } do
				D.disco(w[1], 1.8, C(s * 3.6, w[1], w[2]) * A(0, 0, math.pi / 2), rgb(46, 44, 54))
				D.disco(w[1] * 0.5, 2, C(s * 3.6, w[1], w[2]) * A(0, 0, math.pi / 2), rgb(255, 214, 80))
			end
		end
	end)
	for i, cor in { rgb(236, 74, 82), rgb(64, 140, 236), rgb(255, 206, 70) } do
		E.molde("Carro" .. i, nil, function(D)
			D.P(V(5.6, 2.4, 12), C(0, 2.2, 0), cor)
			D.P(V(5, 2.2, 6.4), C(0, 4.4, -0.6), rgb(60, 76, 110))
			D.P(V(5.2, 0.5, 5.4), C(0, 5.6, -0.6), cor)
			for s = -1, 1, 2 do for q = -1, 1, 2 do D.disco(1.3, 1, C(s * 2.6, 1.3, q * 3.8) * A(0, 0, math.pi / 2), rgb(40, 40, 50)) end end
		end)
	end
	E.molde("Trave", nil, function(D)
		for s = -1, 1, 2 do
			D.P(V(0.7, 7, 0.7), C(s * 8, 3.5, 0), BR)
			D.P(V(0.4, 0.4, 5), C(s * 8, 0.4, -2.5), BR)
			D.vara(V(s * 8, 6.8, 0), V(s * 8, 0.4, -5), 0.4, BR)
		end
		D.P(V(16.7, 0.7, 0.7), C(0, 7, 0), BR)
		D.P(V(16.4, 0.4, 0.4), C(0, 0.4, -5), BR)
	end)
	E.molde("Refletor", nil, function(D)
		D.disco(0.7, 34, C(0, 17, 0), rgb(150, 160, 184))
		D.P(V(9, 5, 1), C(0, 35, 0.6) * A(0.35, 0, 0), rgb(70, 78, 110))
		for k = 0, 5 do D.P(V(2.2, 1.8, 0.6), C(-2.8 + k % 3 * 2.8, 36.1 - k // 3 * 2.3, 1.1 + k // 3 * 0.3) * A(0.35, 0, 0), rgb(255, 246, 200)) end
	end)
	E.molde("Cerquinha", nil, function(D)
		for s = -1, 1 do D.P(V(0.7, 4, 0.7), C(s * 7, 2, 0), BR) end
		for k = 0, 1 do D.P(V(15, 0.7, 0.4), C(0, 1.5 + k * 1.5, 0), BR) end
	end)
	E.molde("BarcoVela", nil, function(D)
		D.P(V(5, 2, 10), C(0, 1, 0), rgb(226, 92, 80))
		D.cunha(V(5, 2, 4), C(0, 1, 7) * A(0, math.pi, 0) * A(0, 0, 0), rgb(226, 92, 80))
		D.P(V(4.2, 0.4, 9), C(0, 2.1, 0), rgb(236, 206, 160))
		D.P(V(0.5, 14, 0.5), C(0, 8, 1), MAD)
		D.cunha(V(0.3, 11, 6), C(0, 9, -2.4), BR)
	end)
	E.molde("Piquenique", nil, function(D)
		D.P(V(8, 0.6, 3.6), C(0, 3.2, 0), rgb(196, 138, 84))
		for s = -1, 1, 2 do
			D.P(V(8, 0.5, 1.4), C(0, 1.8, s * 3.2), rgb(196, 138, 84))
			D.P(V(0.6, 3, 7), C(s * 2.8, 1.5, 0), MAD)
		end
	end)
	E.molde("RodaGigante", nil, function(D)
		local cores = { rgb(255, 90, 110), rgb(255, 206, 70), rgb(80, 200, 160), rgb(90, 150, 255) }
		for s = -1, 1, 2 do
			D.vara(V(-15, 0, s * 4), V(0, 40, s * 3), 1.6, BR)
			D.vara(V(15, 0, s * 4), V(0, 40, s * 3), 1.6, BR)
			for k = 0, 15 do
				local a, b = k * math.pi / 8, (k + 1) * math.pi / 8
				D.vara(V(math.cos(a) * 32, 40 + math.sin(a) * 32, s * 2.4), V(math.cos(b) * 32, 40 + math.sin(b) * 32, s * 2.4), 1.1, rgb(255, 90, 160))
			end
		end
		D.disco(3, 8, C(0, 40, 0) * A(math.pi / 2, 0, 0), rgb(255, 206, 70))
		for k = 0, 7 do
			local a = k * math.pi / 4
			D.vara(V(0, 40, 0), V(math.cos(a) * 32, 40 + math.sin(a) * 32, 0), 0.8, BR)
			D.P(V(6, 5, 6), C(math.cos(a) * 32, 36.5 + math.sin(a) * 32, 0), cores[k % 4 + 1])
			D.P(V(6.8, 0.8, 6.8), C(math.cos(a) * 32, 40 + math.sin(a) * 32, 0), BR)
		end
		D.P(V(40, 1.4, 16), C(0, 0.7, 0), rgb(120, 110, 170))
	end)
	E.molde("Torrinha", nil, function(D) -- igreja/relogio da vila
		D.P(V(16, 14, 26), C(0, 7, -8), rgb(255, 246, 228))
		D.telhado(26, 9, 20, C(0, 14, -8) * A(0, math.pi / 2, 0), rgb(200, 88, 76))
		D.P(V(10, 34, 10), C(0, 17, 8), rgb(255, 246, 228))
		D.P(V(11.4, 1.4, 11.4), C(0, 34, 8), rgb(226, 190, 120))
		D.piramide(6.4, 13, C(0, 34.6, 8), rgb(200, 88, 76))
		D.disco(3, 0.8, C(0, 27, 13) * A(math.pi / 2, 0, 0), BR)
		D.P(V(0.5, 2.6, 0.4), C(0, 28, 13.5), rgb(40, 40, 60))
		D.P(V(1.9, 0.5, 0.4), C(0.8, 27, 13.5), rgb(40, 40, 60))
		D.P(V(4.4, 8, 0.8), C(0, 4, 13), MAD)
	end)
end

function X.montar(E)
	local r = E.r
	moldes(E)
	-- o que ja existe
	E.reservaRet(-330, 330, -300, 60)
	E.reservaRet(-626, 626, 56, 124)
	E.reservaRet(-150, 150, -440, -290) -- arco, trofeu e morros da arena
	for _, q in { { -150, -470, 80 }, { -90, -480, 80 }, { -40, -520, 84 }, { 20, -510, 80 }, { 70, -515, 82 }, { 130, -480, 76 }, { 180, -460, 80 }, { 220, -370, 54 }, { -210, -380, 54 } } do E.reserva(q[1], q[2], q[3]) end
	E.reservaRet(-1020, 1020, 262, 480)
	E.reservaRet(-400, 1020, -960, -640)

	for _, q in { { -428, -256 }, { -460, -183 }, { -362, 22 }, { -555, -115 }, { -443, -59 }, { -421, -440 }, { -384, -324 }, { 374, -362 }, { 337, -285 }, { 403, -247 }, { 466, -120 }, { 472, -185 }, { 461, -33 } } do E.reserva(q[1], q[2], 7) end

	-- agua e caminhos ------------------------------------------------
	E.regiao("Rio")
	local rio = E.curva({ { -470, -960 }, { -440, -820 }, { -540, -690 }, { -505, -540 }, { -482, -400 }, { -505, -260 }, { -616, -140 }, { -712, -30 }, { -756, 100 }, { -850, 215 }, { -960, 320 } }, 4)
	E.faixa("Margem", rio, 54, 0.75, rgb(236, 214, 160), M.Sand)
	E.faixa("Rio", rio, 38, 1.8, rgb(74, 178, 236), nil, { Reflectance = 0.08 })
	E.faixa("RioClaro", rio, 16, 2.6, rgb(120, 208, 248))
	E.reservaFaixa(rio, 32)
	for k = 3, #rio - 3, 2 do -- pedras e moitas na beira
		local lado = if k % 4 == 1 then 1 else -1
		local a, b = rio[k], rio[k + 1]
		local d = V(b[1] - a[1], 0, b[2] - a[2]).Unit
		local x, z = a[1] - d.Z * lado * 25, a[2] + d.X * lado * 25
		E.copa("Moita", V(9, 6, 8), C(x, 1.6, z) * A(0, k, 0), VERDE[k % 4 + 1])
		E.copa("Pedra", V(7, 4, 6), C(x + 8, 0.8, z + 5) * A(0, k, 0), rgb(168, 172, 184), "", M.Slate)
	end

	E.regiao("Estradas")
	for s = -1, 1, 2 do -- a rua da cidade continua ate a borda
		E.placa("Rua", s * 822, 74, 404, 16, 0, 3, rgb(84, 88, 104))
		for q = -1, 1, 2 do E.placa("Passeio", s * 822, 74 + q * 9.4, 404, 3, 0, 3.6, rgb(236, 226, 214)) end
		for k = 0, 10 do E.placa("Faixa", s * (634 + k * 37), 74, 12, 1, 0, 3.8, BR) end
	end
	E.reservaRet(-1020, -620, 60, 88) E.reservaRet(620, 1020, 60, 88)
	for q = -1, 1, 2 do -- ponte
		E.P("Guarda", V(66, 3, 1.6), C(-748, 3, 74 + q * 11.6), rgb(250, 236, 214))
		for k = -2, 2 do E.P("Pilar", V(3, 6, 3), C(-748 + k * 15, 2.6, 74 + q * 11.6), rgb(226, 92, 80)) end
	end
	local vila = E.curva({ { 700, 66 }, { 696, -40 }, { 640, -170 }, { 690, -300 }, { 640, -420 }, { 520, -500 }, { 410, -600 } }, 4)
	E.faixa("Trilha", vila, 13, 1, TER, M.Ground)
	E.reservaFaixa(vila, 10)
	local fazenda = E.curva({ { -900, 66 }, { -880, -40 }, { -736, -140 }, { -736, -330 }, { -736, -600 } }, 3)
	E.faixa("Trilha", fazenda, 12, 4, TER, M.Ground)
	E.reservaFaixa(fazenda, 9)

	-- tons no gramado, para nao ficar uma cor so ------------------------
	E.regiao("Gramados")
	for k, q in { { -420, -120, 60 }, { -930, -60, 70 }, { -620, 10, 60 }, { 430, -330, 70 }, { 560, -60, 60 }, { 900, -120, 90 }, { 850, -560, 80 }, { 480, 20, 40 }, { -860, -760, 100 }, { -640, -820, 80 }, { -560, 200, 60 }, { 600, 200, 60 }, { 60, 205, 50 }, { 900, 190, 60 }, { -200, 205, 50 } } do
		E.mancha("Grama", q[1], q[2], q[3], 0.45, if k % 2 == 0 then rgb(118, 204, 96) else rgb(82, 170, 84), M.Grass)
	end

	-- fazenda ------------------------------------------------------------
	E.regiao("Fazenda")
	local culturas = {
		{ rgb(196, 152, 98), rgb(240, 206, 92), 3 }, -- trigo
		{ rgb(150, 106, 70), rgb(92, 190, 84), 2 }, -- alface
		{ rgb(150, 106, 70), rgb(255, 120, 150), 2.4 }, -- tulipa rosa
		{ rgb(150, 106, 70), rgb(255, 214, 70), 3.2 }, -- girassol
		{ rgb(164, 118, 78), rgb(178, 120, 230), 2.4 }, -- lavanda
		{ rgb(196, 152, 98), rgb(226, 188, 78), 3 },
		{ rgb(150, 106, 70), rgb(240, 96, 76), 2.2 }, -- tomate
		{ rgb(150, 106, 70), rgb(120, 206, 96), 2 },
	}
	local n = 0
	for ix, x in { -886, -789, -676 } do
		for iz, z in { -545, -400, -255 } do
			if ix == 2 and iz == 2 then continue end
			n += 1
			local q = culturas[n]
			local l, p = 86, 126
			E.placa("Terra", x, z, l, p, 0, 1, q[1], M.Ground)
			for k = 0, 6 do E.P("Plantio", V(l * 0.075, q[3], p - 10), C(x - l / 2 + 9 + k * (l - 18) / 6, q[3] / 2, z), if k % 2 == 0 then q[2] else q[2]:Lerp(BR, 0.14), M.Grass) end
			E.reservaRet(x - l / 2 - 3, x + l / 2 + 3, z - p / 2 - 3, z + p / 2 + 3)
		end
	end
	E.placa("Patio", -789, -400, 92, 132, 0, 1, rgb(226, 198, 146), M.Ground)
	E.reservaRet(-838, -740, -470, -330)
	E.em("Celeiro", -800, -430, 0.2, 1.15)
	E.em("Silo", -768, -442, 0, 1) E.em("Silo", -762, -424, 0, 0.8)
	E.em("Moinho", -806, -358, 0.6, 1.25)
	E.em("Trator", -770, -382, 0.9, 1)
	for k = 0, 5 do E.em("Feno", -776 + k % 3 * 8, -350 - k // 3 * 9, k * 0.4, 1) end
	for k = 0, 5 do E.em("Cerquinha", -740, -462 + k * 15, math.pi / 2, 1) end

	-- vila ----------------------------------------------------------------
	E.regiao("Vila")
	local casas = { { 668, -20, 1.6 }, { 728, -66, -1.6 }, { 638, -96, 1.8 }, { 700, -134, -1.3 }, { 606, -196, 1.4 }, { 706, -214, -1.4 }, { 640, -274, 1.8 }, { 728, -320, -1.8 }, { 640, -350, 1.5 }, { 700, -440, -2.4 }, { 590, -420, 0.9 }, { 560, -510, -2.4 } }
	for k, q in casas do
		E.em("Casa" .. (k % 4 + 1), q[1], q[2], q[3], 1.25)
		E.reserva(q[1], q[2], 19)
		local f = C(q[1], 0, q[2]) * A(0, q[3], 0)
		for s = -1, 1, 2 do
			local g = f * C(s * 10, 0, 17)
			E.poe("Cerquinha", g, 1)
			E.copa("Moita", V(5, 4, 5), f * C(s * 9, 1.2, 12.6), VERDE[(k + s) % 4 + 1])
		end
		local fl = (f * C(0, 0, -15)).Position
		E.flores(fl.X, fl.Z, 1.4)
	end
	E.em("Torrinha", 770, -190, -1.57, 1.35) E.reserva(766, -190, 34)
	for k, q in { { 690, 40, 0 }, { 712, -20, 0.1 }, { 660, -230, 0.6 } } do E.em("Carro" .. k, q[1], q[2], q[3], 1, 0.4) end
	for k = 1, 3 do E.em("Carro" .. k, 660 + k * 90, 70 + k % 2 * 8, math.pi / 2 * (if k % 2 == 0 then 1 else -1), 1, 0.8) end
	for k = 1, 3 do E.em("Carro" .. (4 - k), -640 - k * 100, 70 + k % 2 * 8, math.pi / 2 * (if k % 2 == 0 then 1 else -1), 1, 0.8) end
	for k, x in { -960, -910, -850, -800 } do E.em("Casa" .. k, x, 34, 0, 1.2) E.reserva(x, 34, 19) E.em("Cerquinha", x - 9, 52, 0, 1) E.em("Cerquinha", x + 9, 52, 0, 1) end
	for k, x in { -960, -900, 720, 790, 860, 930 } do E.em("Casa" .. (k % 4 + 1), x, 112, math.pi, 1.2) E.reserva(x, 112, 19) end

	-- centro de treino ------------------------------------------------------
	E.regiao("CentroDeTreino")
	for k, x in { 416, 526 } do
		local z = -120
		E.placa("Campinho", x, z, 78, 128, 0, 1, rgb(74, 168, 76), M.Grass)
		for j = 0, 3 do E.placa("Listra", x, z - 45 + j * 30, 70, 15, 0, 1.5, rgb(104, 196, 94), M.Grass) end
		for s = -1, 1, 2 do
			E.placa("Linha", x + s * 35, z, 1, 120, 0, 2, BR) E.placa("Linha", x, z + s * 60, 70, 1, 0, 2, BR)
			E.em("Trave", x, z + s * 60, if s > 0 then math.pi else 0, 1.3)
			E.em("Refletor", x + (if k == 1 then -43 else 43), z + s * 40, if k == 1 then math.pi / 2 else -math.pi / 2, 1)
		end
		E.placa("Linha", x, z, 70, 1, 0, 2, BR)
		E.disco("Circulo", 9, 1, C(x, E.topo(2) - 0.5, z), BR) E.disco("Circulo", 8, 1, C(x, E.topo(2.6) - 0.5, z), rgb(90, 184, 86), M.Grass)
	end
	E.reservaRet(368, 574, -192, -48)

	-- lago com barcos ----------------------------------------------------------
	E.regiao("Lago")
	E.mancha("Praia", 868, -420, 104, 0.8, rgb(240, 220, 168), M.Sand)
	E.disco("Agua", 92, 1, C(868, E.topo(2) - 0.5, -420), rgb(74, 178, 236), nil, { Reflectance = 0.08 })
	E.disco("AguaFunda", 62, 1, C(872, E.topo(3) - 0.5, -424), rgb(52, 150, 220), nil, { Reflectance = 0.08 })
	E.reserva(868, -420, 128)
	E.P("Pier", V(44, 1, 8), C(792, 2.4, -400), rgb(196, 146, 96), M.WoodPlanks)
	for k = 0, 3 do for s = -1, 1, 2 do E.P("Estaca", V(1.4, 5, 1.4), C(774 + k * 13, 1.6, -400 + s * 4), MAD, M.Wood) end end
	E.em("BarcoVela", 850, -450, 0.7, 1.7) E.em("BarcoVela", 900, -396, 2.4, 1.4) E.em("BarcoVela", 826, -384, 1.2, 1.1)
	for k = 1, 9 do local a = k * 0.7 E.disco("Vitoria", 2.6 + k % 3, 0.4, C(868 + math.cos(a) * 78, E.topo(3), -420 + math.sin(a) * 78), rgb(92, 190, 96)) end

	-- pomar em fileiras
	E.regiao("Pomar")
	for ix = 0, 4 do for iz = 0, 4 do
		local x, z = 812 + ix * 34, -230 + iz * 34
		if E.livre(x, z, 8) then E.arvore(x, z, 1.25) E.reserva(x, z, 12) end
	end end

	-- parque atras dos predios ---------------------------------------------------
	E.regiao("Parque")
	local passeio = {}
	for k = 0, 24 do table.insert(passeio, { -700 + k * 62, 186 + math.sin(k * 0.9) * 26 }) end
	E.faixa("Trilha", passeio, 9, 1, rgb(240, 222, 182), M.Ground)
	E.reservaFaixa(passeio, 8)
	E.em("RodaGigante", 330, 232, 0, 1.15) E.reservaRet(296, 364, 216, 250)
	for k, x in { -420, -60, 560 } do
		E.disco("Beira", 27, 1, C(x, E.topo(1.4) - 0.5, 150), rgb(240, 220, 168), M.Sand)
		E.disco("Laguinho", 22, 1, C(x, E.topo(2) - 0.5, 150), rgb(74, 178, 236), nil, { Reflectance = 0.08 })
		E.reserva(x, 150, 30)
	end
	E.espalha(12, -900, 900, 140, 245, 8, function(x, z) E.em("Piquenique", x, z, r:NextNumber(0, 3), 1) end)
	E.espalha(80, -980, 980, 132, 262, 9, function(x, z) E.arvore(x, z, r:NextNumber(1.1, 1.8)) end)
	E.espalha(24, -980, 980, 132, 262, 4, function(x, z, k) E.flores(x, z, r:NextNumber(1.2, 2)) end)

	-- bosques e campo aberto --------------------------------------------------
	E.regiao("BosqueEsquerda")
	E.bosque(-800, -790, 170, 120, 62, function(x, z, s) E.arvore(x, z, s * 1.9) end)
	E.bosque(-560, -380, 60, 130, 20, function(x, z, s) E.arvore(x, z, s * 1.6) end)
	E.regiao("BosqueDireita")
	E.bosque(440, -420, 90, 90, 30, function(x, z, s) E.arvore(x, z, s * 1.8) end)
	E.bosque(880, -590, 130, 50, 28, function(x, z, s) E.arvore(x, z, s * 1.8) end)
	E.regiao("AtrasDoArco")
	E.espalha(44, -420, 420, -645, -300, 9, function(x, z) E.arvore(x, z, r:NextNumber(1.4, 2.1)) end)
	E.espalha(16, -420, 420, -645, -300, 6, function(x, z, k) E.copa("Moita", V(11, 8, 10) * r:NextNumber(0.8, 1.5), C(x, 2, z) * A(0, k, 0), VERDE[k % 4 + 1]) end)
	E.regiao("CampoAberto")
	E.espalha(46, -1000, -334, -640, 50, 9, function(x, z) E.arvore(x, z, r:NextNumber(1.1, 1.7)) end)
	E.espalha(46, 334, 1000, -640, 50, 9, function(x, z) E.arvore(x, z, r:NextNumber(1.1, 1.7)) end)
	for s = -1, 1, 2 do -- miudos so perto do muro, onde o jogador ve
		E.espalha(22, if s < 0 then -480 else 336, if s < 0 then -336 else 480, -290, 50, 5, function(x, z, k)
			if k % 2 == 0 then E.flores(x, z, r:NextNumber(1.6, 2.6)) else E.copa("Moita", V(9, 7, 8) * r:NextNumber(0.8, 1.4), C(x, 2, z) * A(0, k, 0), VERDE[k % 4 + 1]) end
		end)
	end

	-- morros fechando as laterais e o canto de tras ---------------------------------
	E.regiao("MorrosEsquerda")
	for k = 0, 6 do E.morro(-1034 + k % 2 * 14, -700 + k * 142, r:NextNumber(84, 104), VERDE[k % 4 + 1], 3) end
	for k = 0, 4 do E.morro(-990 + k * 132 + (if k == 4 then 26 else 0), -930 + k % 2 * 24, r:NextNumber(88, 118), VERDE[(k + 2) % 4 + 1], 3) end
	E.regiao("MorrosDireita")
	for k = 0, 6 do E.morro(1034 - k % 2 * 14, -650 + k * 136, r:NextNumber(84, 104), VERDE[(k + 1) % 4 + 1], 3) end
end

return X
