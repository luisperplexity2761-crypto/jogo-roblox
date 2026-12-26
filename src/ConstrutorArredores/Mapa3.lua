--!nocheck
-- Neve: vale com rio congelado, aldeia de cabanas, pista de esqui, lagos e mata de pinheiros.
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local X = { semente = 33 }
local BR, MAD, NEVE = rgb(255, 255, 255), rgb(132, 92, 66), rgb(246, 251, 255)

local function moldes(E)
	E.molde("Pinheiro", nil, function(D)
		D.disco(1, 5, C(0, 2.5, 0), rgb(98, 70, 54))
		for k = 0, 3 do
			local raio = 6.6 - k * 1.45
			local g = C(0, 3.6 + k * 3.8, 0) * A(0, k * 0.6, 0)
			D.piramide(raio, 5.6, g, if k % 2 == 0 then rgb(38, 116, 100) else rgb(50, 134, 112))
			D.piramide(raio * 0.62, 3.5, g * C(0, 2.35, 0), NEVE)
		end
	end)
	for i, cor in { rgb(214, 86, 74), rgb(70, 120, 196), rgb(74, 150, 112) } do
		E.molde("Cabana" .. i, nil, function(D)
			for k = 0, 4 do D.P(V(20, 2.2, 16), C(0, 1.1 + k * 2.2, 0), if k % 2 == 0 then rgb(150, 104, 72) else rgb(168, 118, 82)) end
			D.telhado(24, 9, 21, C(0, 11, 0), cor)
			D.telhado(24.6, 7.4, 15, C(0, 13.8, 0), NEVE)
			D.P(V(3, 9, 3), C(-6, 18, -3), rgb(150, 140, 146)) D.P(V(3.8, 1.4, 3.8), C(-6, 22.8, -3), NEVE)
			D.P(V(4, 7, 0.8), C(0, 3.5, 8), cor)
			for s = -1, 1, 2 do D.P(V(4.6, 4.6, 0.6), C(s * 6.2, 6, 8), BR) D.P(V(3.4, 3.4, 1), C(s * 6.2, 6, 8), rgb(255, 214, 120)) D.P(V(0.6, 4.6, 4.6), C(s * 10, 6, 0), BR) D.P(V(1, 3.4, 3.4), C(s * 10, 6, 0), rgb(255, 214, 120)) end
			D.P(V(9, 1, 5), C(0, 0.5, 10), rgb(186, 136, 96))
		end)
	end
	E.molde("BonecoNeve", nil, function(D)
		D.bola(8, C(0, 3.4, 0), NEVE) D.bola(6, C(0, 8.6, 0), NEVE) D.bola(4.4, C(0, 12.8, 0), NEVE)
		D.disco(2.9, 1, C(0, 10.9, 0), rgb(226, 70, 80)) D.P(V(1.2, 4, 0.8), C(1.2, 9, 2.8), rgb(226, 70, 80))
		D.disco(2.6, 0.5, C(0, 14.7, 0), rgb(40, 44, 70)) D.disco(1.7, 3, C(0, 16.3, 0), rgb(40, 44, 70))
		D.P(V(0.6, 0.6, 2.4), C(0, 12.8, 3), rgb(255, 146, 50))
		for s = -1, 1, 2 do D.bola(0.7, C(s * 0.8, 13.6, 2), rgb(30, 30, 46)) D.vara(V(s * 2.6, 9, 0), V(s * 7, 12, 0), 0.5, MAD) end
		for k = 0, 2 do D.bola(0.7, C(0, 7 + k * 1.3, 2.9 - k * 0.1), rgb(30, 30, 46)) end
	end)
	E.molde("Iglu", nil, function(D)
		D.bola(20, C(0, 0, 0), rgb(226, 242, 254)) D.disco(9.6, 0.8, C(0, 3, 0), rgb(170, 214, 242)) D.disco(8, 0.8, C(0, 6.4, 0), rgb(170, 214, 242))
		D.P(V(7, 5, 6), C(0, 2.5, 10), rgb(226, 242, 254)) D.disco(3.5, 6, C(0, 5, 10) * A(math.pi / 2, 0, 0), rgb(226, 242, 254)) D.P(V(4, 5, 0.6), C(0, 2.6, 13), rgb(40, 58, 104))
	end)
	E.molde("CristalGelo", M.Ice, function(D)
		for k = 0, 5 do
			local h = if k == 0 then 22 else 8 + k % 3 * 4
			local g = if k == 0 then C(0, 0, 0) else A(0, k * 1.257, 0) * C(4, 0, 0) * A(0, 0, -0.34)
			D.P(V(4, h, 4), g * C(0, h / 2 - 2, 0) * A(0, k, 0), if k % 2 == 0 then rgb(126, 214, 252) else rgb(176, 236, 255))
			D.piramide(2, 4, g * C(0, h - 2, 0) * A(0, k, 0), rgb(214, 246, 255))
		end
	end)
	E.molde("Pinguim", nil, function(D)
		D.disco(1.9, 4, C(0, 2.6, 0), rgb(44, 50, 80)) D.bola(3.8, C(0, 5, 0), rgb(44, 50, 80)) D.disco(1.5, 3.4, C(0, 2.5, 0.7), BR) D.bola(2.4, C(0, 4.9, 0.9), BR)
		D.P(V(0.8, 0.5, 1.4), C(0, 4.9, 2.3), rgb(255, 170, 60))
		for s = -1, 1, 2 do D.P(V(0.5, 3, 1.4), C(s * 2.1, 2.9, 0) * A(0, 0, s * 0.3), rgb(44, 50, 80)) D.P(V(1.2, 0.5, 2), C(s * 0.9, 0.3, 0.8), rgb(255, 170, 60)) D.bola(0.6, C(s * 0.7, 5.6, 1.7), rgb(20, 20, 34)) end
	end)
	E.molde("Bondinho", nil, function(D)
		D.P(V(8, 8, 12), C(0, 4, 0), rgb(236, 74, 80)) D.P(V(8.4, 3.4, 10), C(0, 5, 0), rgb(130, 214, 250)) D.P(V(7, 3.4, 12.4), C(0, 5, 0), rgb(130, 214, 250)) D.P(V(9, 1, 13), C(0, 8.4, 0), BR) D.vara(V(0, 8, 0), V(0, 15, 0), 0.7, rgb(80, 88, 116))
	end)
	E.molde("TorreBondinho", nil, function(D)
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do D.vara(V(sx * 6, 0, sz * 6), V(sx * 2, 56, sz * 2), 1.2, rgb(110, 120, 150)) end end
		for k = 1, 3 do D.P(V(12 - k * 2.4, 0.9, 12 - k * 2.4), C(0, k * 14, 0), rgb(110, 120, 150)) end
		D.P(V(20, 2, 4), C(0, 57, 0), rgb(236, 74, 80)) D.P(V(21, 1, 5), C(0, 58.4, 0), NEVE)
	end)
	E.molde("ArvoreNatal", nil, function(D)
		D.disco(3, 8, C(0, 4, 0), MAD)
		for k = 0, 5 do
			local raio = 17 - k * 2.6
			D.piramide(raio, 13, C(0, 7 + k * 8, 0) * A(0, k * 0.5, 0), if k % 2 == 0 then rgb(34, 124, 92) else rgb(46, 144, 104))
			for j = 0, 5 do local a = j * 1.047 + k D.bola(2.6, C(math.cos(a) * raio * 0.78, 9 + k * 8, math.sin(a) * raio * 0.78), ({ rgb(255, 80, 90), rgb(255, 210, 70), rgb(90, 180, 255) })[(j + k) % 3 + 1]) end
		end
		for k = 0, 4 do D.P(V(2.4, 8, 1.6), C(0, 64, 0) * A(0, 0, k * 1.257) * C(0, 3, 0), rgb(255, 220, 90)) end
	end)
end

function X.montar(E)
	local r = E.r
	E.camada0 = -0.1
	moldes(E)
	E.reservaRet(-314, 314, -292, 68)
	E.reservaRet(-90, 90, -400, -280) -- boneco gigante
	-- pinheiros que ja existem
	for _, x in workspace.ChuteDeAuraAreas.Campo3.Mundo.Paisagem:GetChildren() do
		if x.Name == "Tronco" then E.reserva(x.Position.X - 10400, x.Position.Z, 9) end
	end

	E.reservaPicos(workspace.ChuteDeAuraAreas.Campo3.Mundo.Paisagem, "Pico")

	E.regiao("Rio")
	local rio = E.curva({ { -640, -420 }, { -500, -300 }, { -440, -150 }, { -470, 20 }, { -400, 160 }, { -220, 210 }, { -20, 170 }, { 180, 210 }, { 350, 170 }, { 440, 40 }, { 480, -120 }, { 450, -290 }, { 560, -420 } }, 4)
	E.faixa("Beira", rio, 56, 0.7, rgb(208, 230, 246), M.Snow)
	E.faixa("RioGelo", rio, 40, 1.5, rgb(128, 208, 246), M.Ice, { Reflectance = 0.1 })
	E.faixa("RioClaro", rio, 14, 2.3, rgb(196, 238, 255), M.Ice)
	E.reservaFaixa(rio, 30)
	for k = 3, #rio - 3, 3 do -- placas de gelo soltas
		local q = rio[k]
		E.disco("Placa", 5 + k % 3 * 2, 1, C(q[1] + k % 5 * 3 - 6, E.topo(3.4) - 0.5, q[2]), NEVE, M.Snow)
	end
	for _, q in { { -455, -60, 0 }, { 80, 190, math.pi / 2 }, { 470, -60, 0 } } do -- pontes
		local g = C(q[1], 0, q[2]) * A(0, q[3], 0)
		E.P("Ponte", V(64, 1.6, 12), g * C(0, 2.4, 0), rgb(176, 128, 88), M.WoodPlanks)
		for s = -1, 1, 2 do E.P("Corrimao", V(64, 1, 1), g * C(0, 6, s * 6), MAD, M.Wood) for k = -3, 3 do E.P("Poste", V(1.2, 5, 1.2), g * C(k * 10, 4, s * 6), MAD, M.Wood) end end
	end

	E.regiao("Tons")
	for k, q in { { -380, -330, 50 }, { 380, -340, 44 }, { -560, -100, 60 }, { 560, 60, 56 }, { -250, 320, 60 }, { 260, 330, 64 }, { 0, 330, 46 }, { -360, 60, 34 }, { 360, -60, 34 }, { 180, -430, 50 }, { -200, -440, 56 }, { -60, 110, 34 }, { 250, 120, 30 } } do
		E.mancha("NeveFofa", q[1], q[2], q[3], 0.45, if k % 2 == 0 then rgb(214, 232, 248) else rgb(255, 255, 255), M.Snow)
	end

	local function aldeia(nome, lista)
		E.regiao(nome)
		for k, q in lista do
			E.em("Cabana" .. (k % 3 + 1), q[1], q[2], q[3], 1.4)
			E.reserva(q[1], q[2], 21)
			local g = C(q[1], 0, q[2]) * A(0, q[3], 0)
			E.bola("LuzJanela", 3, g * C(11, 9, 14), rgb(255, 214, 120), M.Neon)
			E.P("PosteLuz", V(0.8, 9, 0.8), g * C(11, 4.5, 14), rgb(80, 88, 116))
			if k % 2 == 0 then E.poe("BonecoNeve", g * C(-14, 0, 18), 0.8) end
		end
	end
	local v1 = E.curva({ { -352, -300 }, { -350, -190 }, { -376, -80 }, { -350, 30 }, { -270, 110 }, { -120, 104 }, { 60, 108 }, { 240, 112 }, { 350, 40 }, { 372, -80 }, { 350, -190 }, { 352, -300 } }, 3)
	E.faixa("Trilha", v1, 9, 1, rgb(190, 214, 236), M.Snow)
	E.reservaFaixa(v1, 7)
	aldeia("AldeiaEsquerda", { { -392, -230, 1.4 }, { -398, -130, 1.5 }, { -396, -30, 1.7 }, { -388, 46, 1.9 }, { -560, -200, 0.4 }, { -580, -20, 1.2 } })
	aldeia("AldeiaDireita", { { 396, -240, -1.5 }, { 414, -150, -1.4 }, { 408, -30, -1.6 }, { 396, 60, -1.8 }, { 580, -170, -0.6 }, { 590, -20, -1.4 } })
	aldeia("AldeiaFrente", { { -180, 140, math.pi }, { -60, 136, math.pi }, { 170, 144, math.pi }, { 300, 130, math.pi * 1.2 }, { -120, 290, 2.8 }, { 130, 290, 3.4 } })
	E.regiao("Praca")
	E.em("ArvoreNatal", 0, 280, 0, 1.3) E.bola("Estrela", 7, C(0, 90, 280), rgb(255, 226, 110), M.Neon) E.reserva(0, 280, 34)
	E.disco("PracaNatal", 36, 1, C(0, E.topo(1.1) - 0.5, 280), rgb(190, 214, 236), M.Ice)

	E.regiao("Lagos")
	for k, q in { { -520, 190, 54 }, { 520, 220, 50 }, { -330, -470, 52 }, { 330, -480, 46 } } do
		E.mancha("Beira", q[1], q[2], q[3] + 8, 0.8, rgb(208, 230, 246), M.Snow)
		E.disco("LagoGelo", q[3], 1, C(q[1], E.topo(1.8) - 0.5, q[2]), rgb(128, 208, 246), M.Ice, { Reflectance = 0.12 })
		for j = 1, 3 do E.P("Risco", V(q[3] * 1.2, 0.3, 0.9), C(q[1], E.topo(2), q[2]) * A(0, j * 1.05 + k, 0) * C(0, 0, 9), rgb(214, 244, 255)) end
		E.reserva(q[1], q[2], q[3] + 14)
		for j = 1, 5 do local a = j * 1.2 + k E.em("Pinguim", q[1] + math.cos(a) * q[3] * 0.7, q[2] + math.sin(a) * q[3] * 0.7, a, r:NextNumber(1.3, 1.9), 0.3) end
		E.em("Iglu", q[1] + q[3] + 12, q[2] - 20, k, 1.3)
		E.reserva(q[1] + q[3] + 12, q[2] - 20, 16)
	end

	E.regiao("Bondinho") -- passa por cima do vale, atras e na frente
	for _, z in { -420, 380 } do
		local xs = { -420, -140, 140, 420 }
		for k, x in xs do
			E.em("TorreBondinho", x, z, math.pi / 2, 1.2) E.reserva(x, z, 12)
			if k < 4 then
				E.vara("Cabo", V(x, 69, z), V(xs[k + 1], 69, z), 0.8, rgb(70, 78, 106))
				E.em("Bondinho", x + 100 + k * 24, z, math.pi / 2, 1.3, 50)
			end
		end
	end

	E.regiao("PistaEsqui")
	for s = -1, 1, 2 do -- rampas com bandeirinhas
		local g = C(s * 560, 0, -330) * A(0, s * 0.9, 0)
		E.cunha("Rampa", V(60, 46, 150), g * C(0, 22, 0), rgb(255, 255, 255), M.Snow)
		for k = 0, 9 do
			local z = -66 + k * 14
			E.P("Bandeira", V(0.7, 9, 0.7), g * C((if k % 2 == 0 then -1 else 1) * 16, 1 + (z + 75) / 150 * 46 + 3, z), if k % 2 == 0 then rgb(236, 74, 80) else rgb(70, 130, 240))
			E.P("Pano", V(5, 3, 0.4), g * C((if k % 2 == 0 then -1 else 1) * 16 + 2.6, 1 + (z + 75) / 150 * 46 + 6, z), if k % 2 == 0 then rgb(236, 74, 80) else rgb(70, 130, 240))
		end
		E.reserva(s * 560, -330, 82)
	end

	E.regiao("Cristais")
	E.espalha(22, -600, 600, -520, 420, 13, function(x, z) E.em("CristalGelo", x, z, r:NextNumber(0, 6), r:NextNumber(0.8, 1.9), -0.4) end)
	E.espalha(12, -520, 520, -480, 320, 8, function(x, z) E.em("BonecoNeve", x, z, r:NextNumber(0, 6), r:NextNumber(0.9, 1.5)) end)
	E.regiao("MataEsquerda")
	E.espalha(105, -680, -318, -560, 420, 8, function(x, z) E.em("Pinheiro", x, z, r:NextNumber(0, 6), r:NextNumber(1, 1.9)) end)
	E.regiao("MataDireita")
	E.espalha(105, 318, 680, -560, 420, 8, function(x, z) E.em("Pinheiro", x, z, r:NextNumber(0, 6), r:NextNumber(1, 1.9)) end)
	E.regiao("MataFrente")
	E.espalha(80, -330, 330, 72, 500, 8, function(x, z) E.em("Pinheiro", x, z, r:NextNumber(0, 6), r:NextNumber(1, 1.9)) end)
	E.regiao("MataFundo")
	E.espalha(60, -330, 330, -600, -300, 8, function(x, z) E.em("Pinheiro", x, z, r:NextNumber(0, 6), r:NextNumber(1, 1.9)) end)
	E.regiao("Montes")
	E.espalha(34, -640, 640, -560, 460, 12, function(x, z, k) E.copa("Monte", V(26, 9, 22) * r:NextNumber(0.7, 1.5), C(x, 0.6, z) * A(0, k, 0), if k % 3 == 0 then rgb(222, 238, 250) else NEVE, "", M.Snow) end)
end

return X
