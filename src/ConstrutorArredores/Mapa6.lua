--!nocheck
-- Reino: varandas de marmore na borda, jardins flutuantes com cachoeiras, pontes douradas, baloes e tapete de nuvens.
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local X = { semente = 66 }
local OURO, MARM, ROXO, BR = rgb(255, 208, 84), rgb(250, 244, 230), rgb(140, 84, 216), rgb(255, 255, 255)
local FLOR = { rgb(255, 150, 190), rgb(255, 186, 210), rgb(214, 160, 250) }

local function moldes(E)
	for i, cor in FLOR do
		E.molde("Cerejeira" .. i, nil, function(D)
			D.vara(V(0, -1, 0), V(1, 9, 0), 2.2, rgb(136, 92, 84)) D.vara(V(1, 8, 0), V(5, 14, 1), 1.4, rgb(136, 92, 84)) D.vara(V(1, 8, 0), V(-4, 14, -1), 1.4, rgb(136, 92, 84))
			for k = 0, 2 do local a = k * 2.094 D.bola(9.4 - k * 0.7, C(math.cos(a) * 4.4, 14.4 + k * 0.8, math.sin(a) * 4.4), if k % 2 == 0 then cor else cor:Lerp(BR, 0.35)) end
			D.bola(9, C(0, 18.6, 0), cor:Lerp(BR, 0.2))
		end)
	end
	E.molde("Estatua", nil, function(D)
		D.P(V(9, 2, 9), C(0, 1, 0), MARM) D.P(V(7, 7, 7), C(0, 5.4, 0), BR) D.P(V(8, 1.2, 8), C(0, 9.4, 0), OURO)
		D.P(V(3.6, 5, 2.4), C(0, 15.4, 0), OURO) D.bola(3.8, C(0, 19.8, 0), OURO)
		for s = -1, 1, 2 do D.P(V(1.5, 5, 1.8), C(s * 1.1, 11.6, 0), OURO) end
		D.vara(V(-2, 17, 0), V(-5, 14, 1), 1.3, OURO) D.vara(V(2, 17, 0), V(4.4, 22.4, 0), 1.3, OURO) D.bola(3.8, C(4.8, 25, 0), BR)
	end)
	E.molde("Balaustrada", nil, function(D)
		D.P(V(20, 0.9, 2), C(0, 0.5, 0), MARM) D.P(V(20, 0.9, 2.2), C(0, 5, 0), MARM)
		for k = -4, 4 do D.disco(0.6, 4, C(k * 2.2, 2.8, 0), BR) end
		for s = -1, 1, 2 do D.P(V(2.4, 6.4, 2.6), C(s * 10, 3.2, 0), MARM) D.bola(2.6, C(s * 10, 7.4, 0), OURO) end
	end)
	E.molde("Fonte", nil, function(D)
		D.disco(11, 3, C(0, 1.5, 0), MARM) D.disco(9.8, 0.6, C(0, 3, 0), rgb(100, 204, 255)) D.disco(1.8, 9, C(0, 6, 0), BR) D.disco(5.6, 1.4, C(0, 8.4, 0), MARM) D.disco(4.8, 0.6, C(0, 9, 0), rgb(100, 204, 255)) D.disco(1.1, 5, C(0, 11, 0), BR) D.bola(3.4, C(0, 14.4, 0), OURO)
		for k = 0, 7 do local a = k * 0.785 D.vara(V(math.cos(a) * 5, 9, math.sin(a) * 5), V(math.cos(a) * 8, 3, math.sin(a) * 8), 0.6, rgb(190, 234, 255)) end
	end)
	E.molde("Templo", nil, function(D)
		for k = 0, 2 do D.disco(19 - k * 1.8, 1.4, C(0, 0.7 + k * 1.4, 0), if k == 1 then OURO else MARM) end
		for k = 0, 7 do local a = k * 0.785 D.disco(1.5, 20, C(math.cos(a) * 12.6, 14, math.sin(a) * 12.6), BR) D.disco(2.2, 1.4, C(math.cos(a) * 12.6, 23.4, math.sin(a) * 12.6), OURO) end
		D.disco(15.6, 3, C(0, 25.4, 0), MARM) D.bola(25, C(0, 26, 0), ROXO) D.disco(12.9, 1.2, C(0, 27.4, 0), OURO) D.disco(1, 6, C(0, 40, 0), OURO) D.bola(3, C(0, 43.6, 0), OURO)
	end)
	E.molde("TorreReal", nil, function(D)
		D.disco(8, 40, C(0, 20, 0), MARM) D.disco(9.6, 3, C(0, 40, 0), OURO) D.piramide(11, 20, C(0, 41, 0), ROXO) D.bola(3, C(0, 61, 0), OURO) D.P(V(5, 8, 1), C(0, 4, 7.8), rgb(130, 86, 60))
		for k = 0, 2 do D.P(V(3, 6, 1), C(0, 16 + k * 9, 7.8), rgb(120, 200, 255)) end
		D.P(V(22, 18, 16), C(14, 9, 0), BR) D.telhado(25, 9, 20, C(14, 18, 0), ROXO)
	end)
	for i, cor in { ROXO, rgb(255, 110, 140), rgb(80, 170, 255) } do
		E.molde("BalaoReal" .. i, nil, function(D)
			D.bola(36, C(0, 40, 0), cor)
			for k = 0, 3 do D.disco(18.3, 3, C(0, 40, 0) * A(0, k * 0.785, 0) * A(math.pi / 2, 0, 0), OURO) end
			D.disco(9, 6, C(0, 23.6, 0), OURO) D.P(V(9, 6, 9), C(0, 3, 0), rgb(190, 134, 84)) D.P(V(10, 1.2, 10), C(0, 6.4, 0), OURO)
			for sx = -1, 1, 2 do for sz = -1, 1, 2 do D.vara(V(sx * 4, 6, sz * 4), V(sx * 6, 23, sz * 6), 0.5, MARM) end end
		end)
	end
	E.molde("Roseiral", nil, function(D)
		for k = 0, 2 do local a = k * 2.1 D.bola(5, C(math.cos(a) * 2.2, 1.4, math.sin(a) * 2.2), rgb(84, 176, 98)) end
		for k = 0, 6 do local a = k * 0.9 D.bola(1.6, C(math.cos(a) * 2.8, 3.4 + k % 2 * 0.5, math.sin(a) * 2.8), if k % 2 == 0 then rgb(255, 90, 130) else BR) end
	end)
end

function X.montar(E)
	local r = E.r
	E.camada0 = -0.1
	moldes(E)
	local MEIO = -110
	E.reservaRet(-310, 310, -286, 64)
	E.reservaRet(-80, 80, -390, -280) -- castelo
	-- varandas redondas na borda
	E.regiao("Varandas")
	local varandas = { { -350, -190 }, { -350, -30 }, { 350, -190 }, { 350, -30 }, { -220, 105 }, { 0, 105 }, { 220, 105 }, { -220, -325 }, { 220, -325 } }
	for k, q in varandas do
		E.disco("Varanda", 48, 14, C(q[1], -7.24, q[2]), rgb(244, 232, 200), M.Marble)
		E.disco("Friso", 51, 3, C(q[1], -4.06, q[2]), OURO)
		E.disco("Base", 34, 26, C(q[1], -24, q[2]), rgb(232, 216, 184), M.Marble)
		E.disco("Base", 20, 24, C(q[1], -44, q[2]), OURO)
		E.disco("Piso", 38, 1, C(q[1], E.topo(0.7) - 0.5, q[2]), rgb(255, 236, 184), M.Marble) E.disco("Piso", 27, 1, C(q[1], E.topo(1.4) - 0.5, q[2]), MARM, M.Marble)
		local fora = if math.abs(q[1]) == 350 then (if q[1] > 0 then 0 else math.pi) else (if q[2] > 0 then math.pi / 2 else -math.pi / 2)
		for j = -2, 2 do
			local a = fora + j * 0.47
			E.poe("Balaustrada", C(q[1] + math.cos(a) * 45, 0, q[2] + math.sin(a) * 45) * A(0, -a + math.pi / 2, 0), 1)
		end
		local cx2, cz2 = q[1] + math.cos(fora) * 6, q[2] + math.sin(fora) * 6
		if k % 3 == 0 then E.em("Templo", cx2, cz2, 0, 1) elseif k % 3 == 1 then E.em("Fonte", cx2, cz2, 0, 1.4) else E.em("Estatua", cx2, cz2, -fora + math.pi / 2, 1.5) end
		E.reserva(q[1], q[2], 24)
	end
	local function naBorda(n, raio, f)
		E.espalha(n // 4, -344, -312, -318, 98, raio, f) E.espalha(n // 4, 312, 344, -318, 98, raio, f)
		E.espalha(n // 4, -340, 340, 67, 100, raio, f) E.espalha(n // 4, -340, 340, -320, -289, raio, f)
	end
	E.regiao("JardimBorda")
	for k = -3, 3 do if k % 2 ~= 0 then for _, z in { 84, -304 } do if math.abs(k) > 1 or z > 0 then E.em("Estatua", k * 108, z, if z > 0 then 0 else math.pi, 0.9) E.reserva(k * 108, z, 7) end end end end
	naBorda(56, 8, function(x, z, k) E.em("Cerejeira" .. (k % 3 + 1), x, z, r:NextNumber(0, 6), r:NextNumber(0.8, 1.25)) end)
	naBorda(56, 4, function(x, z) E.em("Roseiral", x, z, r:NextNumber(0, 6), r:NextNumber(0.8, 1.2)) end)

	-- jardins flutuantes --------------------------------------------------------
	local ilhas = {
		{ -540, 24, -120, 74, "TorreReal" }, { 540, 30, -100, 76, "Templo" }, { -190, 14, 300, 66, "Templo" }, { 210, 26, 310, 70, "TorreReal" }, { -300, 30, -520, 68, "Fonte" }, { 300, 16, -530, 70, "TorreReal" },
		{ 0, 60, 470, 56, "Fonte" }, { -450, 66, 200, 50, "Estatua" }, { 470, 74, 200, 52, "Fonte" }, { -560, 80, -380, 52, "Templo" }, { 580, 70, -380, 54, "Estatua" }, { 0, 54, -660, 62, "TorreReal" },
	}
	for k, q in ilhas do
		E.regiao("Jardim" .. k)
		local x, y, z, raio = q[1], q[2], q[3], q[4]
		E.meia("Rocha", raio * 0.97, raio * (0.9 + k % 3 * 0.18), C(x, y - 5.5, z), rgb(206, 186, 170), M.Slate)
		E.meia("Rocha", raio * 0.52, raio * 1.5, C(x - raio * 0.2, y - 5.5, z), rgb(188, 166, 152), M.Slate)
		E.disco("Beira", raio + 1.5, 6, C(x, y - 3, z), rgb(232, 216, 184), M.Marble)
		E.disco("Relva", raio, 5, C(x, y + 0.2, z), rgb(116, 204, 124), M.Grass)
		local t = y + 2.7
		E.disco("Patio", raio * 0.42, 1, C(x, t - 0.2, z), rgb(255, 236, 184), M.Marble)
		E.em(q[5], x, z, math.atan2(-x, -(z + 110)), 1.35, t + 0.2)
		for j = 1, 7 do
			local a = j * 0.9 + k
			local px, pz = x + math.cos(a) * raio * 0.76, z + math.sin(a) * raio * 0.76
			if j % 3 == 0 then E.em("Roseiral", px, pz, a, 1.6, t) else E.em("Cerejeira" .. (j % 3 + 1), px, pz, a, r:NextNumber(1.1, 1.7), t) end
		end
		-- cachoeira virada para fora
		local f = math.atan2(z + 110, x)
		local g = C(x + math.cos(f) * (raio + 1), 0, z + math.sin(f) * (raio + 1)) * A(0, -f, 0)
		E.P("Cachoeira", V(3, 110, 15), g * C(1, t - 55, 0), rgb(150, 222, 255), nil, { Transparency = 0.12 }) E.P("Espuma", V(3.6, 110, 5), g * C(1, t - 55.4, 0), rgb(226, 246, 255), nil, { Transparency = 0.12 })
		E.P("Riacho", V(raio * 0.56, 1, 13), g * C(-raio * 0.28, t, 0), rgb(110, 206, 255))
		if k <= 6 then -- ponte dourada em arco
			local alvo = V(math.clamp(x, -348, 348), 0, math.clamp(z, -322, 102))
			local d = (V(x, 0, z) - V(alvo.X, 0, alvo.Z)).Unit
			local fim = V(x, t, z) - d * raio * 0.97
			for j = 0, 11 do
				local function pt(u) return alvo:Lerp(fim, u) + V(0, math.sin(u * math.pi) * 20, 0) end
				local a, b = pt(j / 12), pt((j + 1) / 12)
				local h = CFrame.lookAt((a + b) / 2, b)
				local l = (b - a).Magnitude + 1
				E.P("Ponte", V(14, 1.6, l), h, MARM, M.Marble)
				for s = -1, 1, 2 do E.P("PonteOuro", V(1, 4, l), h * C(s * 7, 2, 0), OURO) end
			end
		end
	end

	E.regiao("Baloes")
	for k, q in { { -420, 120, 30 }, { 430, 150, 40 }, { -120, 170, 420 }, { 330, 190, -380 }, { -430, 170, -260 }, { 120, 140, -560 }, { 660, 200, 60 }, { -680, 190, 60 } } do E.em("BalaoReal" .. (k % 3 + 1), q[1], q[3], k, r:NextNumber(1.1, 1.6), q[2] - 40) end
	E.regiao("ArcoIris")
	for k, cor in { rgb(255, 120, 130), rgb(255, 180, 100), rgb(255, 232, 120), rgb(140, 226, 150), rgb(120, 190, 255), rgb(184, 140, 250) } do
		local raio = 470 - k * 12
		for j = 0, 21 do
			local a = j * math.pi / 22 + math.pi / 44
			E.P("Arco", V(12, raio * math.pi / 22 + 6, 7), C(math.cos(a) * raio, -30 + math.sin(a) * raio * 0.72, -790) * A(0, 0, math.atan2(math.cos(a) * 0.72, -math.sin(a)) - math.pi / 2), cor, nil, { Transparency = 0.25 })
		end
	end
	-- tapete de nuvens: fecha o vazio em volta e embaixo
	E.regiao("NuvensPerto")
	local function nuvem(x, y, z, t, k)
		E.elip("Nuvem", V(t * 1.5, t * 0.5, t), C(x, y, z) * A(0, k * 1.3, 0), ({ rgb(255, 250, 255), rgb(255, 238, 248), rgb(244, 240, 255) })[k % 3 + 1])
	end
	for k = 1, 54 do
		local a = k * 2.399
		local d = 330 + math.sqrt(k / 54) * 260
		nuvem(math.cos(a) * d, -62 - k % 4 * 12, MEIO + math.sin(a) * d * 0.92, r:NextNumber(120, 210), k)
	end
	E.regiao("NuvensLonge")
	for k = 1, 74 do
		local a = k * 2.399
		local d = 600 + math.sqrt(k / 74) * 400
		nuvem(math.cos(a) * d, -84 - k % 5 * 12, MEIO + math.sin(a) * d, r:NextNumber(170, 290), k)
	end
	E.regiao("NuvensAltas")
	for k = 1, 14 do
		local a, t, y = k * 0.449, r:NextNumber(50, 90), 150 + k % 4 * 40
		local x, z = math.cos(a) * 640, MEIO + math.sin(a) * 640
		nuvem(x, y, z, t, 0) nuvem(x + t * 0.6, y - 4, z + t * 0.2, t * 0.7, 0) nuvem(x - t * 0.2, y + t * 0.16, z, t * 0.66, 0)
	end
end

return X
