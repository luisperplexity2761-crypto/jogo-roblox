--!nocheck
-- Doces: vila de pao de mel, bosque de algodao-doce, trenzinho, rosquinhas gigantes, lagos de gelatina e pontes de wafer.
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local X = { semente = 77 }
local BR, CHOCO, BISC, CREME = rgb(255, 255, 255), rgb(126, 74, 54), rgb(222, 160, 98), rgb(255, 240, 246)
local DOCE = { rgb(255, 120, 178), rgb(120, 214, 236), rgb(255, 214, 104), rgb(178, 140, 240), rgb(130, 226, 176) }

local function moldes(E)
	for i = 1, 3 do
		local cor = DOCE[i]
		E.molde("CasaDoce" .. i, nil, function(D)
			D.P(V(20, 13, 16), C(0, 6.5, 0), BISC) D.telhado(24, 10, 20.6, C(0, 13, 0), cor) D.telhado(24.6, 2.6, 21.6, C(0, 12.4, 0), BR)
			D.P(V(5, 8, 0.8), C(0, 4, 8), CHOCO) D.bola(0.9, C(1.6, 4, 8.6), rgb(255, 214, 90))
			for s = -1, 1, 2 do
				D.P(V(4.6, 4.6, 0.7), C(s * 6.4, 7, 8), BR) D.P(V(3.4, 3.4, 1), C(s * 6.4, 7, 8), rgb(255, 232, 150))
				D.disco(0.9, 13, C(s * 10, 6.5, 8), BR) for k = 0, 3 do D.disco(0.95, 1.4, C(s * 10, 1.4 + k * 3.4, 8), rgb(236, 62, 92)) end
				for k = -2, 2 do D.bola(2, C(k * 4.6, 18, s * 5.8), DOCE[(k + 5 + i) % 5 + 1]) end
			end
			D.P(V(3, 9, 3), C(6, 21, -3), CHOCO) D.bola(4.4, C(6, 26, -3), BR)
		end)
		E.molde("AlgodaoDoce" .. i, nil, function(D)
			D.vara(V(0, -1, 0), V(0, 11, 0), 1.8, BR)
			for k = 0, 2 do local a = k * 2.094 D.bola(9 - k * 0.6, C(math.cos(a) * 3.8, 13.4 + k * 0.9, math.sin(a) * 3.8), if k % 2 == 0 then cor:Lerp(BR, 0.25) else cor:Lerp(BR, 0.5)) end
			D.bola(8, C(0, 18, 0), cor:Lerp(BR, 0.35))
		end)
		E.molde("Rosquinha" .. i, nil, function(D)
			for k = 0, 13 do
				local a = k * math.pi / 7
				D.bola(13, C(math.cos(a) * 16, 16 + math.sin(a) * 16, 0), BISC) D.bola(12.2, C(math.cos(a) * 16, 16 + math.sin(a) * 16, 1.6), cor)
				D.P(V(3, 1, 1), C(math.cos(a) * (14 + k % 3 * 2), 16 + math.sin(a) * (14 + k % 3 * 2), 7.6) * A(0, 0, k), DOCE[(k + i) % 5 + 1])
			end
		end)
		E.molde("Bolinho" .. i, nil, function(D)
			for k = 0, 2 do D.disco(6 + k * 0.9, 2.6, C(0, 1.3 + k * 2.6, 0), if k % 2 == 0 then CHOCO else rgb(158, 98, 74)) end
			for k = 0, 3 do D.disco(8.4 - k * 2, 2.8, C(0, 9 + k * 2.5, 0), if k % 2 == 0 then cor else cor:Lerp(BR, 0.4)) end
			D.bola(4, C(0, 19.4, 0), rgb(232, 44, 84))
			for k = 0, 7 do D.P(V(1.8, 0.7, 0.7), C(math.cos(k) * 6.4, 11 + k % 3 * 1.4, math.sin(k) * 6.4) * A(0, k, 0.4), DOCE[k % 5 + 1]) end
		end)
		E.molde("Ursinho" .. i, nil, function(D)
			D.bola(9, C(0, 6, 0), cor) D.bola(7.4, C(0, 13, 0), cor) D.bola(5, C(0, 5.6, 2.6), cor:Lerp(BR, 0.35)) D.bola(3.4, C(0, 12, 3), cor:Lerp(BR, 0.35))
			for s = -1, 1, 2 do D.bola(3.4, C(s * 2.9, 16.4, 0), cor) D.bola(4.2, C(s * 3, 1.9, 2.4), cor) D.bola(3.4, C(s * 4.6, 7.6, 1.8), cor) D.bola(1, C(s * 1.5, 14, 3.2), rgb(60, 36, 50)) end
		end)
	end
	E.molde("Vagao", nil, function(D)
		D.P(V(9, 6, 13), C(0, 5, 0), rgb(255, 120, 178)) D.P(V(10, 1, 14), C(0, 8.2, 0), BR)
		for s = -1, 1, 2 do for q = -1, 1, 2 do D.disco(2, 1.2, C(s * 4.4, 2, q * 4) * A(0, 0, math.pi / 2), CHOCO) end end
		for k = 0, 5 do D.bola(4, C(k % 2 * 4 - 2, 9.6, k * 2 - 5), DOCE[k % 5 + 1]) end
	end)
	E.molde("Locomotiva", nil, function(D)
		D.disco(4, 12, C(0, 7, 4) * A(math.pi / 2, 0, 0), rgb(120, 214, 236)) D.disco(4.4, 1.6, C(0, 7, 10) * A(math.pi / 2, 0, 0), BR) D.P(V(9, 11, 8), C(0, 8, -5), rgb(255, 120, 178)) D.P(V(10.4, 1.4, 9.4), C(0, 14, -5), BR)
		D.disco(1.4, 6, C(0, 12.6, 6.6), CHOCO) D.disco(2.4, 1.6, C(0, 16, 6.6), rgb(236, 62, 92)) D.P(V(9, 1.6, 20), C(0, 2.8, 1), CHOCO)
		for s = -1, 1, 2 do for q = 0, 2 do D.disco(2.2, 1.2, C(s * 4.4, 2.2, -5 + q * 5.4) * A(0, 0, math.pi / 2), rgb(255, 214, 104)) end D.P(V(0.6, 4.4, 4), C(s * 4.4, 10, -5), rgb(255, 232, 150)) end
	end)
	E.molde("PonteWafer", nil, function(D)
		for k = -4, 4 do D.P(V(9, 2.4, 15), C(k * 8.4, 8 - k * k * 0.4, 0) * A(0, 0, -k * 0.095), if k % 2 == 0 then BISC else rgb(240, 190, 126)) for s = -1, 1, 2 do D.disco(0.9, 7, C(k * 8.4, 11.6 - k * k * 0.4, s * 7), if k % 2 == 0 then BR else rgb(236, 62, 92)) end end
	end)
	E.molde("CercaBengala", nil, function(D)
		for k = -1, 1 do for j = 0, 3 do D.disco(0.7, 1.8, C(k * 6, 0.9 + j * 1.8, 0), if j % 2 == 0 then BR else rgb(236, 62, 92)) end D.bola(1.9, C(k * 6, 7.6, 0), rgb(236, 62, 92)) end
		for j = 0, 1 do D.P(V(13, 0.8, 0.6), C(0, 2.6 + j * 2.6, 0), BR) end
	end)
end

function X.montar(E)
	local r = E.r
	E.camada0 = -0.1
	moldes(E)
	E.reservaRet(-316, 316, -292, 68)
	E.reservaRet(-90, 90, -410, -280)
	local pais = workspace.Novos_EmConstrucao.Campo7.Mundo.Paisagem
	E.reservaPaisagem(pais)

	E.regiao("Tons")
	for k, q in { { -200, 160, 66 }, { 60, 190, 60 }, { 260, 170, 54 }, { -90, 290, 40 }, { -350, -120, 34 }, { 350, -40, 34 }, { -500, 180, 60 }, { 520, 190, 60 }, { -540, -180, 60 }, { 540, -220, 60 }, { -120, 440, 70 }, { 200, 470, 70 }, { -330, -430, 60 }, { 330, -450, 60 }, { 0, 580, 60 } } do
		E.mancha("Glace", q[1], q[2], q[3], 0.6 + k * 0.012, ({ rgb(255, 206, 228), rgb(206, 240, 246), rgb(255, 238, 196), rgb(230, 214, 250) })[k % 4 + 1])
	end
	E.regiao("Trilhas")
	local trilha = E.curva({ { -300, 100 }, { -160, 122 }, { 0, 104 }, { 160, 122 }, { 300, 100 }, { 346, 0 }, { 338, -130 }, { 346, -280 } }, 4)
	E.faixa("Biscoito", trilha, 13, 2, BISC) E.faixa("Migalha", trilha, 5, 2.6, rgb(240, 190, 126)) E.reservaFaixa(trilha, 9)
	local trilha2 = E.curva({ { -300, 100 }, { -346, 0 }, { -338, -130 }, { -346, -280 } }, 4)
	E.faixa("Biscoito", trilha2, 13, 2, BISC) E.faixa("Migalha", trilha2, 5, 2.6, rgb(240, 190, 126)) E.reservaFaixa(trilha2, 9)

	E.regiao("TremDoce") -- trilhos em volta, do lado de fora do rio
	local trilho = {}
	for k = 0, 40 do local a = k / 40 * math.pi * 2 table.insert(trilho, { math.cos(a) * 560, -110 + math.sin(a) * 500 }) end
	for s = -1, 1, 2 do
		local t = {}
		for k = 0, 40 do local a = k / 40 * math.pi * 2 table.insert(t, { math.cos(a) * (560 + s * 4), -110 + math.sin(a) * (500 + s * 4) }) end
		for i = 1, 40 do local a, b = V(t[i][1], 1.6, t[i][2]), V(t[i + 1][1], 1.6, t[i + 1][2]) E.P("Trilho", V(1.2, 1.2, (b - a).Magnitude + 1), CFrame.lookAt((a + b) / 2, b), CHOCO) end
	end
	for i = 1, 40 do for j = 0, 1 do local a, b = trilho[i], trilho[i + 1] local x, z = a[1] + (b[1] - a[1]) * j / 2, a[2] + (b[2] - a[2]) * j / 2 E.P("Dormente", V(15, 0.8, 4), CFrame.lookAt(V(x, 0.8, z), V(x + b[1] - a[1], 0.8, z + b[2] - a[2])), BISC) end end
	E.reservaFaixa(trilho, 26)
	for k = 0, 5 do
		local a = 1.05 + k * 0.034
		local x, z = math.cos(a) * 560, -110 + math.sin(a) * 500
		local x2, z2 = math.cos(a - 0.02) * 560, -110 + math.sin(a - 0.02) * 500
		E.poe(if k == 0 then "Locomotiva" else "Vagao", CFrame.lookAt(V(x, 1.8, z), V(x2, 1.8, z2)) * A(0, math.pi, 0), 1)
	end

	E.regiao("Vila")
	local casas = { { -250, 146, 3.1 }, { -190, 160, 3.3 }, { -110, 150, 3.0 }, { 110, 150, 3.2 }, { 190, 158, 3.0 }, { 256, 142, 3.3 }, { 366, -60, -1.6 }, { 364, -200, -1.5 }, { -366, -60, 1.6 }, { -364, -200, 1.5 }, { -60, 230, 3.0 }, { 70, 236, 3.3 } }
	for k, q in casas do
		E.em("CasaDoce" .. (k % 3 + 1), q[1], q[2], q[3], 1.15) E.reserva(q[1], q[2], 17)
		local g = C(q[1], 0, q[2]) * A(0, q[3], 0)
		for s = -1, 1, 2 do E.poe("CercaBengala", g * C(s * 9.6, 0, 16), 0.7) end
	end
	E.regiao("Lagos")
	for k, q in { { -480, 60, 34 }, { 490, 60, 34 }, { -470, -260, 32 }, { 480, -280, 32 }, { -200, 330, 36 }, { 230, 340, 36 } } do
		if E.livre(q[1], q[2], 20) then
			local cor = DOCE[k % 5 + 1]
			E.mancha("Borda", q[1], q[2], q[3] + 6, 1.4, BR) E.disco("Gelatina", q[3], 3, C(q[1], 0, q[2]), cor, nil, { Transparency = 0.1, Reflectance = 0.08 }) E.disco("Gelatina", q[3] * 0.6, 3.4, C(q[1], 0, q[2]), cor:Lerp(BR, 0.3))
			for j = 1, 5 do local a = j * 1.257 E.bola("Marshmallow", 5, C(q[1] + math.cos(a) * q[3] * 0.7, 2, q[2] + math.sin(a) * q[3] * 0.7), if j % 2 == 0 then BR else rgb(255, 206, 228)) end
			E.reserva(q[1], q[2], q[3] + 10)
		end
	end
	E.regiao("Pontes")
	for _, a in { 0.5, 1.57, 2.64, 3.9, 5.5 } do
		local d = 408 + math.sin(math.pi / 2 - a) * 0
		E.poe("PonteWafer", C(math.cos(a) * d, 0, -110 + math.sin(a) * d) * A(0, -a, 0), 1)
	end
	E.regiao("Gigantes")
	E.espalha(9, -520, 520, -480, 480, 24, function(x, z, k) E.em("Rosquinha" .. (k % 3 + 1), x, z, math.atan2(-x, -(z + 110)), r:NextNumber(0.8, 1.2), -3) end)
	E.espalha(16, -640, 640, -560, 600, 14, function(x, z, k) E.em("Bolinho" .. (k % 3 + 1), x, z, k, r:NextNumber(0.9, 1.7)) end)
	E.espalha(18, -620, 620, -540, 560, 10, function(x, z, k) E.em("Ursinho" .. (k % 3 + 1), x, z, math.atan2(-x, -(z + 110)), r:NextNumber(0.8, 1.5)) end)
	E.regiao("BosqueEsquerda") E.espalha(56, -660, -318, -560, 480, 8, function(x, z, k) E.em("AlgodaoDoce" .. (k % 3 + 1), x, z, k, r:NextNumber(0.9, 1.7)) end)
	E.regiao("BosqueDireita") E.espalha(56, 318, 660, -560, 480, 8, function(x, z, k) E.em("AlgodaoDoce" .. (k % 3 + 1), x, z, k, r:NextNumber(0.9, 1.7)) end)
	E.regiao("BosqueFrente") E.espalha(60, -330, 330, 72, 620, 8, function(x, z, k) E.em("AlgodaoDoce" .. (k % 3 + 1), x, z, k, r:NextNumber(0.9, 1.7)) end)
	E.regiao("BosqueFundo") E.espalha(28, -330, 330, -600, -300, 8, function(x, z, k) E.em("AlgodaoDoce" .. (k % 3 + 1), x, z, k, r:NextNumber(0.9, 1.7)) end)
	E.regiao("Balas") E.espalha(110, -560, 560, -480, 480, 4, function(x, z, k) local d = r:NextNumber(3, 7) E.bola("Bala", d, C(x, d * 0.3, z), DOCE[k % 5 + 1]) end)
end

return X
