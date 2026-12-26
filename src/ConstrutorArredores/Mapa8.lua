--!nocheck
-- Dinossauros: selva fechada, rio com pontes de corda, acampamento de exploradores, manada e poco de piche.
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local X = { semente = 88 }
local BR, MAD, OSSO = rgb(255, 255, 255), rgb(124, 90, 60), rgb(244, 234, 208)
local VERDE = { rgb(86, 160, 66), rgb(120, 184, 76), rgb(66, 134, 74), rgb(142, 196, 84) }

local function moldes(E)
	E.molde("PalmeiraJurassica", nil, function(D)
		local cf = C(0, 0, 0)
		for k = 1, 4 do cf = cf * A(0, 0, 0.05) D.disco(1.5 - k * 0.12, 5.6, cf * C(0, 2.7, 0), if k % 2 == 0 then MAD else rgb(146, 108, 72)) cf = cf * C(0, 5.2, 0) end
		for k = 0, 7 do
			local g = cf * A(0, k * math.pi / 4, 0)
			local cor = VERDE[k % 2 + 1]
			D.P(V(3, 0.5, 7), g * A(-0.35, 0, 0) * C(0, 0.2, 3.2), cor) D.P(V(2.2, 0.5, 6), g * C(0, 1.2, 8.6) * A(0.45, 0, 0), cor)
		end
		D.bola(3, cf, rgb(240, 150, 60))
	end)
	E.molde("Samambaia", nil, function(D)
		for k = 0, 5 do local g = A(0, k * 1.047, 0) local cor = VERDE[k % 3 + 1] D.P(V(1.8, 0.4, 5), g * A(-0.7, 0, 0) * C(0, 0.6, 2.4), cor) D.P(V(1.3, 0.4, 4), g * C(0, 3.6, 5.2) * A(0.1, 0, 0), cor) end
	end)
	for i, q in { { rgb(236, 150, 74), rgb(250, 206, 130) }, { rgb(110, 150, 210), rgb(186, 210, 240) } } do
		E.molde("Triceratops" .. i, nil, function(D)
			D.bola(14, C(0, 9, -2), q[1]) D.bola(12.6, C(0, 8.4, -8), q[1]) D.bola(11, C(0, 7.4, 0.6), q[2]) for k = 0, 3 do D.bola(6 - k * 1.3, C(0, 7.4 - k * 0.8, -14 - k * 3.2), q[1]) end
			D.bola(8.4, C(0, 11, 8.4), q[1]) D.P(V(4, 3.4, 5), C(0, 9.4, 12.6), q[2])
			D.disco(8, 1.6, C(0, 14.6, 5) * A(math.pi / 2 - 0.35, 0, 0), q[2]) D.disco(6.4, 2, C(0, 14.6, 5.2) * A(math.pi / 2 - 0.35, 0, 0), q[1])
			for s = -1, 1, 2 do D.vara(V(s * 2.4, 13.6, 10), V(s * 3.4, 18, 17), 1.3, OSSO) D.bola(1.7, C(s * 3.6, 12, 11), rgb(30, 30, 40)) for z = -1, 1, 2 do D.disco(2, 7, C(s * 4.2, 3.4, z * 4.4 - 4), q[1]) D.disco(2.2, 1, C(s * 4.2, 0.5, z * 4.4 - 4), OSSO) end end
			D.vara(V(0, 10.6, 14), V(0, 13.6, 16), 1.1, OSSO)
		end)
		E.molde("Estegossauro" .. i, nil, function(D)
			local a, b = if i == 1 then rgb(104, 176, 92) else rgb(186, 120, 200), if i == 1 then rgb(250, 160, 60) else rgb(255, 214, 104)
			for k = 0, 4 do D.bola(9 + math.sin(k * 0.78) * 7, C(0, 10, 9 - k * 5), a) end
			for k = 0, 3 do D.bola(6.4 - k * 1.3, C(0, 8.4 - k * 0.6, -14 - k * 4), a) end
			D.bola(6, C(0, 8, 16), a) D.bola(4.4, C(0, 7, 19), a:Lerp(BR, 0.3))
			for k = 0, 6 do local g = 4.4 + 3 * math.sin((k + 0.5) / 7 * math.pi) D.P(V(1, g, g), C(if k % 2 == 0 then 1 else -1, 17.4 + g * 0.35 - math.abs(k - 3) * 0.9, 11 - k * 4.4) * A(math.pi / 4, 0, 0), b) end
			for s = -1, 1, 2 do D.bola(1.3, C(s * 2.4, 9, 18), rgb(30, 30, 40)) D.vara(V(0, 6.6, -25), V(s * 4, 10, -28), 0.9, OSSO) for z = -1, 1, 2 do D.disco(1.9, 7, C(s * 3.8, 3.4, z * 6), a) end end
		end)
	end
	E.molde("Barraca", nil, function(D)
		for s = -1, 1, 2 do D.cunha(V(18, 11, 8), A(0, if s > 0 then 0 else math.pi, 0) * C(0, 5.5, -4), rgb(238, 200, 120)) end
		D.P(V(0.4, 7, 4), C(9.1, 3.5, 0), rgb(90, 70, 60)) D.disco(0.4, 13, C(9, 6.5, 0), MAD) D.disco(0.4, 13, C(-9, 6.5, 0), MAD) D.P(V(20, 0.5, 18), C(0, 0.2, 0), rgb(190, 150, 100))
	end)
	E.molde("TorreMadeira", nil, function(D)
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do D.vara(V(sx * 7, 0, sz * 7), V(sx * 5, 30, sz * 5), 1.4, MAD) end end
		for k = 0, 1 do for s = -1, 1, 2 do D.vara(V(-6.4, 6 + k * 11, s * 6.2), V(6.4, 14 + k * 11, s * 6), 0.8, MAD) end end
		D.P(V(16, 1.2, 16), C(0, 30, 0), rgb(168, 124, 82)) for s = -1, 1, 2 do D.P(V(16, 3, 0.8), C(0, 32.4, s * 7.6), MAD) D.P(V(0.8, 3, 16), C(s * 7.6, 32.4, 0), MAD) end
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do D.P(V(1, 9, 1), C(sx * 7, 35, sz * 7), MAD) end end
		D.piramide(11, 8, C(0, 39, 0), rgb(120, 170, 74)) D.P(V(5, 3, 0.4), C(3, 49, 0), rgb(244, 134, 50)) D.P(V(0.5, 6, 0.5), C(0, 48, 0), MAD)
	end)
	E.molde("Jipe", nil, function(D)
		D.P(V(8, 3.4, 15), C(0, 3.6, 0), rgb(244, 134, 50)) D.P(V(7.4, 3, 7), C(0, 6.4, -2), rgb(90, 80, 70)) D.P(V(8.2, 0.7, 8), C(0, 10, -2), rgb(78, 168, 76)) D.P(V(7.4, 3, 0.5), C(0, 6.8, 2.6) * A(-0.3, 0, 0), rgb(130, 214, 240))
		for s = -1, 1, 2 do for q = -1, 1, 2 do D.P(V(0.6, 4, 0.6), C(s * 3.7, 8, -2 + q * 3.6), rgb(60, 56, 56)) D.disco(2.1, 1.6, C(s * 4, 2.1, q * 4.8) * A(0, 0, math.pi / 2), rgb(44, 42, 48)) end D.bola(1.4, C(s * 2.6, 4, 7.4), rgb(255, 240, 180)) for k = 0, 2 do D.P(V(0.2, 2.4, 1), C(s * 4.1, 3.8, -4 + k * 4) * A(0.4, 0, 0), rgb(60, 56, 56)) end end
	end)
	E.molde("PonteCorda", nil, function(D)
		for k = -6, 6 do D.P(V(4.4, 0.8, 9), C(k * 5, 4 + k * k * 0.1, 0) * A(0, 0, k * 0.04), if k % 2 == 0 then MAD else rgb(154, 114, 76)) end
		for s = -1, 1, 2 do for k = -6, 5 do D.vara(V(k * 5, 8 + k * k * 0.12, s * 4.6), V(k * 5 + 5, 8 + (k + 1) ^ 2 * 0.12, s * 4.6), 0.5, rgb(206, 176, 126)) end for q = -1, 1, 2 do D.disco(1, 16, C(q * 32, 7, s * 4.8), MAD) end end
	end)
	E.molde("NinhoGrande", nil, function(D)
		D.disco(10, 2, C(0, 1, 0), rgb(98, 72, 48)) for k = 0, 13 do local a = k * 0.449 D.vara(V(math.cos(a) * 10, 1 + k % 3, math.sin(a) * 10), V(math.cos(a + 0.9) * 10, 2.4 + k % 2 * 1.6, math.sin(a + 0.9) * 10), 1.8, if k % 2 == 0 then rgb(150, 112, 68) else rgb(116, 82, 52)) end
		for k = 0, 2 do local a = k * 2.1 local c = ({ OSSO, rgb(170, 220, 196), rgb(250, 196, 150) })[k + 1] D.bola(6, C(math.cos(a) * 4, 4.6, math.sin(a) * 4), c) D.bola(4.6, C(math.cos(a) * 4, 7, math.sin(a) * 4), c) end
	end)
end

function X.montar(E)
	local r = E.r
	E.camada0 = -0.1
	moldes(E)
	E.reservaRet(-316, 316, -292, 68)
	E.reservaRet(-100, 100, -410, -280)
	E.reservaPaisagem(workspace.Novos_EmConstrucao.Campo8.Mundo.Paisagem)

	E.regiao("Rio")
	local rio = E.curva({ { -760, 200 }, { -600, 130 }, { -440, 210 }, { -260, 190 }, { -80, 260 }, { 110, 200 }, { 290, 230 }, { 440, 150 }, { 620, 210 }, { 780, 120 } }, 4)
	E.faixa("Barro", rio, 50, 1, rgb(160, 122, 82), M.Ground)
	E.faixa("Rio", rio, 36, 2.6, rgb(70, 176, 186), nil, { Reflectance = 0.08 })
	E.faixa("RioClaro", rio, 13, 3.3, rgb(130, 212, 214))
	E.reservaFaixa(rio, 29)
	for _, q in { { -170, 218, 1.2 }, { 200, 208, 1.7 }, { -520, 162, 1.2 }, { 530, 176, 1.2 } } do E.em("PonteCorda", q[1], q[2], q[3], 1) end
	E.regiao("Trilhas")
	for s = -1, 1, 2 do
		local t = E.curva({ { 0, 104 }, { s * 180, 110 }, { s * 320, 92 }, { s * 350, -20 }, { s * 342, -160 }, { s * 370, -300 }, { s * 300, -420 } }, 4)
		E.faixa("Terra", t, 12, 1.6, rgb(176, 134, 90), M.Ground) E.reservaFaixa(t, 8)
		for k = 2, #t - 1, 2 do -- pegadas gigantes
			local x, z = t[k][1] + (if k % 4 == 0 then 3 else -3), t[k][2]
			E.disco("Pegada", 2.4, 1, C(x, E.topo(2.2) - 0.5, z), rgb(126, 92, 60), M.Ground)
			for j = -1, 1 do E.P("Pegada", V(1.2, 1, 3), C(x, E.topo(2.2) - 0.5, z) * A(0, j * 0.5, 0) * C(0, 0, 3), rgb(126, 92, 60), M.Ground) end
		end
	end
	E.regiao("Tons")
	for k, q in { { -220, 130, 50 }, { 90, 130, 44 }, { -480, 20, 60 }, { 500, 30, 60 }, { -470, -260, 60 }, { 480, -260, 60 }, { -150, 380, 80 }, { 200, 400, 80 }, { -420, 360, 70 }, { 460, 360, 70 }, { -260, -480, 60 }, { 260, -480, 60 }, { 0, 520, 70 } } do
		E.mancha("Relva", q[1], q[2], q[3], 0.5 + k * 0.012, ({ rgb(92, 146, 64), rgb(134, 176, 84), rgb(104, 158, 92) })[k % 3 + 1], M.Grass)
	end

	E.regiao("Acampamento")
	for k, q in { { 130, 108, 3.4 }, { 180, 140, 2.8 }, { 90, 146, 0.4 } } do E.em("Barraca", q[1], q[2], q[3], 1.1) E.reserva(q[1], q[2], 14) end
	E.disco("Fogueira", 5, 1.4, C(132, 0.6, 140), rgb(96, 90, 92), M.Slate) E.bola("Fogo", 5, C(132, 2.6, 140), rgb(255, 130, 40), M.Neon) E.bola("Fogo", 3, C(132, 5.4, 140), rgb(255, 210, 90), M.Neon) E.reserva(132, 140, 9)
	E.em("Jipe", 232, 130, 0.7, 1.1) E.em("Jipe", -352, -70, 0.2, 1.1) E.reserva(232, 130, 12) E.reserva(-352, -70, 12)
	for _, q in { { 270, 100 }, { -270, 96 }, { 344, -230 }, { -346, -230 } } do if E.livre(q[1], q[2], 2) or true then E.em("TorreMadeira", q[1], q[2], 0, 1.1) E.reserva(q[1], q[2], 12) end end
	E.regiao("Piche")
	E.mancha("Barro", -120, 128, 24, 2, rgb(126, 96, 66), M.Ground) E.disco("Piche", 20, 1, C(-120, E.topo(3) - 0.5, 128), rgb(34, 30, 38), nil, { Reflectance = 0.15 }) E.reserva(-120, 128, 32)
	for k = 1, 5 do E.bola("Bolha", 2 + k % 3, C(-120 + math.cos(k * 2) * 11, 0.6, 128 + math.sin(k * 2) * 11), rgb(52, 46, 58)) end

	E.regiao("Manada")
	for k, q in { { -390, 40 }, { 400, 60 }, { -200, 330 }, { 60, 330 }, { 320, 330 }, { -520, 280 }, { 560, -80 }, { -560, -60 }, { -360, -430 }, { 380, -420 }, { 420, -170 }, { -420, -170 } } do
		if E.livre(q[1], q[2], 12) then
			E.em((if k % 2 == 0 then "Triceratops" else "Estegossauro") .. (k % 4 // 2 + 1), q[1], q[2], r:NextNumber(0, 6), r:NextNumber(1.1, 1.7)) E.reserva(q[1], q[2], 26)
		end
	end
	E.espalha(9, -560, 560, -460, 460, 15, function(x, z) E.em("NinhoGrande", x, z, r:NextNumber(0, 6), r:NextNumber(0.9, 1.4)) end)
	E.regiao("Pedras") E.espalha(40, -640, 640, -560, 560, 9, function(x, z, k) E.copa("Pedra", V(17, 12, 14) * r:NextNumber(0.6, 1.6), C(x, 2.4, z) * A(0, k, 0), ({ rgb(140, 134, 124), rgb(160, 150, 134), rgb(118, 114, 110) })[k % 3 + 1], "", M.Slate) end)
	local function selva(nome, n, x0, x1, z0, z1)
		E.regiao(nome)
		E.espalha(n, x0, x1, z0, z1, 9, function(x, z, k)
			if k % 3 == 0 then E.arvore(x, z, r:NextNumber(2, 3.2)) else E.em("PalmeiraJurassica", x, z, r:NextNumber(0, 6), r:NextNumber(0.9, 1.6)) end
		end)
		E.espalha(n, x0, x1, z0, z1, 5, function(x, z, k) if k % 2 == 0 then E.em("Samambaia", x, z, k, r:NextNumber(0.9, 1.7)) else E.copa("Moita", V(10, 8, 9) * r:NextNumber(0.8, 1.5), C(x, 2.4, z) * A(0, k, 0), VERDE[k % 4 + 1]) end end)
	end
	selva("SelvaEsquerda", 66, -680, -320, -560, 480) selva("SelvaDireita", 66, 320, 680, -560, 480)
	selva("SelvaFrente", 64, -330, 330, 74, 600) selva("SelvaFundo", 34, -330, 330, -600, -300)
end

return X
