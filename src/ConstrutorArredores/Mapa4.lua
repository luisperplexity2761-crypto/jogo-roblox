--!nocheck
-- Vulcao: rios de lava ligando os lagos, rachaduras, castelo de obsidiana, mina e ossada de dragao.
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local X = { semente = 44 }
local LAVA, QUENTE, CROSTA = rgb(255, 92, 22), rgb(255, 176, 60), rgb(28, 20, 26)
local PEDRA = { rgb(62, 48, 56), rgb(78, 58, 64), rgb(52, 40, 50) }
local OSSO = rgb(238, 226, 200)

local function moldes(E)
	E.molde("Basalto", M.Basalt, function(D)
		local k = 0
		for ix = -2, 2 do for iz = -1, 1 do
			k += 1
			local h = 26 - math.abs(ix) * 6 - math.abs(iz) * 4 + k * 7 % 9
			D.disco(3, h, C(ix * 5 + iz % 2 * 2.5, h / 2 - 1, iz * 4.6), PEDRA[k % 3 + 1])
			if k % 3 == 0 then D.disco(3.05, 1.4, C(ix * 5 + iz % 2 * 2.5, h - 1, iz * 4.6), rgb(255, 120, 50)) end
		end end
	end)
	E.molde("ArvoreSeca", nil, function(D)
		local c = rgb(48, 36, 42)
		D.vara(V(0, -1, 0), V(1, 12, 0), 2.6, c) D.vara(V(1, 11, 0), V(-1, 20, 1), 1.8, c)
		for k = 0, 4 do local a = k * 1.3 local y = 9 + k * 2.4 local t = V(math.cos(a) * 8, y + 6, math.sin(a) * 8) D.vara(V(0.5, y, 0), t, 1, c) D.vara(t, t + V(math.cos(a + 1) * 3, 4, math.sin(a + 1) * 3), 0.6, c) D.bola(1.8, C(t), rgb(255, 120, 40)) end
	end)
	E.molde("CasteloObsidiana", nil, function(D)
		local a, b, l = rgb(52, 40, 66), rgb(72, 54, 86), rgb(255, 130, 50)
		D.P(V(90, 34, 60), C(0, 17, 0), a)
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do D.disco(12, 62, C(sx * 46, 31, sz * 30), b) D.disco(14, 4, C(sx * 46, 62, sz * 30), a) D.piramide(14, 30, C(sx * 46, 64, sz * 30), l) end end
		D.disco(17, 96, C(0, 48, -8), b) D.disco(20, 5, C(0, 96, -8), a) D.piramide(20, 44, C(0, 98, -8), l)
		for k = -4, 4 do D.P(V(6, 7, 5), C(k * 9, 37, 29), b) end
		D.P(V(20, 24, 3), C(0, 12, 30), rgb(26, 18, 34)) D.disco(10, 3, C(0, 24, 30) * A(math.pi / 2, 0, 0), rgb(26, 18, 34))
		for s = -1, 1, 2 do for k = 0, 1 do D.P(V(5, 12, 2), C(s * (20 + k * 12), 18, 30), l) end D.P(V(4, 9, 2), C(s * 5, 74, 8.6), l) D.P(V(4, 9, 2), C(s * 46, 44, 42), l) end
	end)
	E.molde("OssadaDragao", nil, function(D)
		for k = 0, 9 do
			local z, h = -30 + k * 8, 16 - math.abs(k - 4) * 2
			D.bola(5.4, C(0, 5, z), OSSO)
			for s = -1, 1, 2 do D.vara(V(0, 5, z), V(s * h * 0.8, h * 0.9, z + 2), 2.2, OSSO) D.vara(V(s * h * 0.8, h * 0.9, z + 2), V(s * h * 0.5, h * 1.6, z + 4), 1.7, OSSO) end
		end
		for k = 0, 6 do D.bola(5 - k * 0.55, C(k * 1.8, 4 - k * 0.4, -36 - k * 4.4), OSSO) end
		D.P(V(16, 11, 18), C(0, 10, 54), OSSO) D.P(V(11, 6, 15), C(0, 7, 69), OSSO)
		for s = -1, 1, 2 do D.vara(V(s * 6, 15, 48), V(s * 14, 28, 38), 3, OSSO) D.bola(4.6, C(s * 6.4, 12, 60), rgb(255, 110, 40)) for j = 0, 3 do D.P(V(1.4, 4, 1.4), C(s * 4.6, 3, 64 + j * 3.6), rgb(255, 250, 236)) end end
	end)
	E.molde("Mina", nil, function(D)
		D.P(V(44, 30, 24), C(0, 14, -10) * A(0, 0, 0.04), PEDRA[1]) D.P(V(32, 22, 20), C(-4, 32, -12) * A(0, 0.3, 0.08), PEDRA[2])
		D.P(V(16, 17, 3), C(0, 8.5, 2), rgb(20, 14, 20))
		for s = -1, 1, 2 do D.P(V(2.6, 19, 3), C(s * 9, 9.5, 3.4), rgb(140, 96, 62)) end
		D.P(V(23, 3, 3.4), C(0, 19.6, 3.4), rgb(160, 110, 70))
		for s = -1, 1, 2 do D.P(V(0.8, 0.8, 46), C(s * 3, 0.8, 26), rgb(150, 156, 176)) end
		for k = 0, 10 do D.P(V(9, 0.6, 1.6), C(0, 0.4, 5 + k * 4.2), rgb(120, 82, 54)) end
	end)
	E.molde("Vagonete", nil, function(D)
		D.P(V(8, 5, 11), C(0, 4.6, 0), rgb(120, 126, 150)) D.P(V(8.8, 1, 11.8), C(0, 7.2, 0), rgb(90, 94, 116))
		for s = -1, 1, 2 do for q = -1, 1, 2 do D.disco(1.5, 1, C(s * 3, 1.6, q * 3.4) * A(0, 0, math.pi / 2), rgb(60, 62, 80)) end end
		for k = 0, 4 do D.P(V(3.4, 3.4, 3.4), C(k % 2 * 3 - 1.6, 8, k * 2 - 4) * A(k, k, 0.6), if k % 2 == 0 then rgb(255, 70, 90) else rgb(255, 170, 60)) end
	end)
	E.molde("CristalFogo", nil, function(D)
		for k = 0, 4 do
			local h = if k == 0 then 18 else 9 + k % 2 * 4
			local g = if k == 0 then C(0, 0, 0) else A(0, k * 1.57, 0) * C(3.4, 0, 0) * A(0, 0, -0.4)
			D.P(V(3.6, h, 3.6), g * C(0, h / 2 - 1.5, 0), if k % 2 == 0 then rgb(255, 84, 70) else rgb(255, 146, 60)) D.piramide(1.8, 4, g * C(0, h - 1.5, 0), rgb(255, 214, 120))
		end
	end)
	E.molde("PonteObsidiana", nil, function(D)
		for k = -4, 4 do D.P(V(8.4, 3, 14), C(k * 8, 9 - k * k * 0.42, 0) * A(0, 0, -k * 0.1), PEDRA[math.abs(k) % 3 + 1]) for s = -1, 1, 2 do D.P(V(2.4, 5, 2.4), C(k * 8, 12 - k * k * 0.42, s * 6.4), rgb(72, 54, 86)) end end
		for s = -1, 1, 2 do D.P(V(8, 14, 16), C(s * 38, 1, 0), PEDRA[1]) end
	end)
	E.molde("NinhoDragao", nil, function(D)
		for k = 0, 13 do local a = k * 0.449 D.vara(V(math.cos(a) * 13, 1 + k % 3, math.sin(a) * 13), V(math.cos(a + 0.9) * 13, 3 + k % 2 * 2, math.sin(a + 0.9) * 13), 2.6, if k % 2 == 0 then rgb(92, 66, 54) else rgb(66, 48, 46)) end
		D.disco(12, 2, C(0, 1, 0), rgb(58, 42, 46))
		for k = 0, 2 do local a = k * 2.1 D.bola(9, C(math.cos(a) * 5, 5.4, math.sin(a) * 5), ({ rgb(214, 60, 60), rgb(250, 150, 50), rgb(130, 80, 200) })[k + 1]) D.bola(6.6, C(math.cos(a) * 5, 9.2, math.sin(a) * 5), ({ rgb(236, 90, 80), rgb(255, 180, 80), rgb(160, 110, 230) })[k + 1]) end
	end)
end

function X.montar(E)
	local r = E.r
	E.camada0 = -0.1
	moldes(E)
	E.reservaRet(-314, 314, -290, 66)
	E.reservaRet(-96, 96, -420, -280) -- vulcao do monumento
	local pais = workspace.ChuteDeAuraAreas.Campo4.Mundo.Paisagem
	E.reservaPicos(pais, "Vulcao")
	for _, x in pais:GetChildren() do if x.Name == "Rocha" then E.reserva(x.Position.X - 15400, x.Position.Z, 7) end end

	local function rio(pts, larg)
		local c = E.curva(pts, 4)
		E.faixa("Crosta", c, larg + 14, 0.7, CROSTA, M.Basalt)
		E.faixa("RioLava", c, larg, 1.6, LAVA, M.Neon)
		E.faixa("Miolo", c, larg * 0.34, 2.5, QUENTE, M.Neon)
		E.reservaFaixa(c, larg / 2 + 13)
		return c
	end
	E.regiao("RiosEsquerda") -- passam pelos lagos que ja existem
	rio({ { -511, -354 }, { -420, -260 }, { -380, -120 }, { -448, 104 }, { -370, 219 }, { -260, 330 }, { -158, 415 } }, 24)
	rio({ { -594, -89 }, { -500, -60 }, { -400, -40 } }, 15)
	E.regiao("RiosDireita")
	rio({ { 479, -334 }, { 430, -240 }, { 512, -132 }, { 420, -60 }, { 368, 18 }, { 400, 160 }, { 376, 339 } }, 24)
	E.regiao("RiosFundo")
	rio({ { -278, -453 }, { -140, -470 }, { -6, -497 }, { 110, -470 }, { 202, -519 }, { 300, -480 }, { 404, -548 } }, 20)
	E.regiao("RiosFrente")
	rio({ { -54, 474 }, { -30, 340 }, { 60, 230 }, { 180, 250 }, { 216, 345 } }, 18)

	E.regiao("Lagos") -- borda e miolo quente dos lagos
	for _, x in pais:GetChildren() do
		if x.Name == "LagoLava" then
			local a, b, raio = x.Position.X - 15400, x.Position.Z, x.Size.Z / 2
			E.disco("Crosta", raio + 7, 1, C(a, E.topo(1.2) - 0.5, b), CROSTA, M.Basalt)
			E.disco("Lava", raio, 1, C(a, E.topo(2.1) - 0.5, b), LAVA, M.Neon)
			E.disco("Miolo", raio * 0.6, 1, C(a + 2, E.topo(3) - 0.5, b), QUENTE, M.Neon)
			E.disco("Ilhota", raio * 0.2, 3, C(a - raio * 0.3, 0, b + raio * 0.2), PEDRA[1], M.Basalt)
			for k = 1, 7 do
				local g = k * 0.9 + a
				E.copa("Rocha", V(11, 8, 10) * r:NextNumber(0.7, 1.4), C(a + math.cos(g) * (raio + 6), 1.4, b + math.sin(g) * (raio + 6)) * A(0, g, 0), PEDRA[k % 3 + 1], "", M.Basalt)
			end
			E.reserva(a, b, raio + 14)
		end
	end

	E.regiao("Tons")
	for k, q in { { -380, -400, 60 }, { 400, -420, 56 }, { -520, 0, 60 }, { 560, -20, 60 }, { -250, 170, 66 }, { 260, 150, 60 }, { 0, 160, 56 }, { -350, 300, 50 }, { 480, 230, 56 }, { 100, 400, 60 }, { -120, -560, 50 }, { -540, 330, 60 }, { 330, -200, 24 } } do
		E.mancha("Cinza", q[1], q[2], q[3], 0.45, ({ rgb(78, 58, 66), rgb(96, 60, 54), rgb(64, 52, 72) })[k % 3 + 1], M.Basalt)
	end
	E.regiao("Rachaduras")
	E.espalha(30, -620, 620, -540, 480, 18, function(x, z)
		local a = r:NextNumber(0, 6.28)
		local p = V(x, 0, z)
		for k = 1, 4 do
			a += r:NextNumber(-0.7, 0.7)
			local q = p + V(math.cos(a), 0, math.sin(a)) * r:NextNumber(9, 16)
			E.P("Rachadura", V(2.6 - k * 0.45, 1, (q - p).Magnitude + 1.4), CFrame.lookAt((p + q) / 2, q) + V(0, E.topo(1.4) - 0.5, 0), if k % 2 == 0 then QUENTE else LAVA, M.Neon)
			p = q
		end
	end)

	E.regiao("Castelo")
	E.em("CasteloObsidiana", -100, 168, math.pi, 0.85) E.reserva(-100, 168, 60)
	E.regiao("Dragao")
	E.em("OssadaDragao", 246, -396, 1.57, 1) E.reserva(210, -396, 34) E.reserva(280, -396, 34)
	E.em("OssadaDragao", -520, -240, 2.2, 0.8) E.reserva(-520, -240, 46)
	for _, q in { { -360, -210 }, { 350, -330 }, { -200, 260 }, { 300, 120 } } do E.em("NinhoDragao", q[1], q[2], q[1], 1.3) E.reserva(q[1], q[2], 22) end
	E.regiao("Mina")
	E.em("Mina", -350, 130, math.pi / 2, 1.2) E.em("Vagonete", -312, 130, math.pi / 2, 1.1, 0.6) E.em("Vagonete", 330, 86, 0.4, 1.1) E.reserva(-336, 130, 40)
	E.em("Mina", 260, 230, math.pi, 1.3) E.em("Vagonete", 260, 186, 0, 1.2, 0.6) E.reserva(260, 210, 46)
	E.regiao("Pontes")
	for _, q in { { -384, -150, 0.1 }, { -404, 160, 0.3 }, { 456, -190, 0.2 }, { 382, 70, 0 }, { 40, -484, 1.57 }, { 116, 234, 1.4 } } do E.em("PonteObsidiana", q[1], q[2], q[3], 0.95) end

	E.regiao("Basaltos")
	E.espalha(40, -640, 640, -560, 500, 14, function(x, z) E.em("Basalto", x, z, r:NextNumber(0, 6), r:NextNumber(0.6, 1.5), -0.5) end)
	E.regiao("Cristais")
	E.espalha(38, -600, 600, -540, 480, 8, function(x, z) E.em("CristalFogo", x, z, r:NextNumber(0, 6), r:NextNumber(0.7, 1.4), -0.5) end)
	E.regiao("Arvores")
	E.espalha(62, -620, 620, -560, 480, 9, function(x, z) E.em("ArvoreSeca", x, z, r:NextNumber(0, 6), r:NextNumber(0.8, 1.6)) end)
	E.regiao("Rochas")
	E.espalha(74, -640, 640, -560, 500, 7, function(x, z, k) E.copa("Rocha", V(15, 11, 13) * r:NextNumber(0.6, 1.7), C(x, 2, z) * A(r:NextNumber(-0.3, 0.3), k, 0), PEDRA[k % 3 + 1], "", M.Basalt) end)
	E.regiao("Fumacas")
	E.espalha(6, -480, 480, -440, 360, 14, function(x, z)
		E.disco("Gêiser", 9, 5, C(x, 1.6, z), PEDRA[2], M.Basalt) E.disco("Boca", 6, 5.4, C(x, 1.6, z), LAVA, M.Neon)
		local p = E.P("Fumaca", V(8, 1, 8), C(x, 5, z), CROSTA, nil, { Transparency = 1 })
		local f = Instance.new("ParticleEmitter")
		f.Texture, f.Rate, f.Lifetime, f.Speed, f.SpreadAngle = "rbxasset://textures/particles/smoke_main.dds", 3, NumberRange.new(5, 8), NumberRange.new(8, 13), Vector2.new(9, 9)
		f.Size = NumberSequence.new(7, 24)
		f.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(1, 1) })
		f.Color, f.LightInfluence, f.Parent = ColorSequence.new(rgb(255, 160, 100), rgb(90, 74, 84)), 0.4, p
	end)
end

return X
