--!nocheck
-- Constroi os mundos (chao, limites, parques laterais, enfeites e portais) na pasta CampoN.Mundo de cada campo.
-- Rodar no modo Edit: require(clone).mundo(N). Pode rodar de novo: apaga e refaz so a pasta "Mundo" do campo N.
-- Mundos 1 a 6: tabelas logo abaixo. Mundos 7 a 12: blocos "TEMA 7" a "TEMA 12", cada um com planta, miudo, atracao e paisagem.
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local Areas = require(game.ServerStorage.Novos.ConfigAreas)
local mapa = workspace.Novos_EmConstrucao
local B = {}
B.LADO, B.FUNDO, B.FRENTE = 300, -276, 54 -- metade da largura e os dois limites em Z

-- chao = piso jogavel; volta = o que se ve ao redor; muro = cerca; caminho = trilhas
local T = {
	{ chao = rgb(116, 204, 112), mat = M.Grass, caminho = rgb(222, 196, 150), cmat = M.Ground, muro = { rgb(74, 150, 72), rgb(92, 160, 90) }, mmat = M.Grass, quadra = rgb(84, 176, 80) },
	{ chao = rgb(246, 220, 160), mat = M.Sand, caminho = rgb(200, 160, 110), cmat = M.WoodPlanks, muro = { rgb(70, 190, 225), rgb(88, 196, 228) }, mmat = M.SmoothPlastic, quadra = rgb(232, 196, 124) },
	{ chao = rgb(238, 248, 255), mat = M.Snow, caminho = rgb(150, 205, 235), cmat = M.Ice, muro = { rgb(180, 225, 250), rgb(200, 235, 252) }, mmat = M.Ice, quadra = rgb(190, 222, 242) },
	{ chao = rgb(74, 56, 60), mat = M.Basalt, caminho = rgb(120, 70, 60), cmat = M.Slate, muro = { rgb(50, 36, 42), rgb(66, 44, 48) }, mmat = M.Basalt, quadra = rgb(98, 56, 52) },
	{ chao = rgb(48, 34, 92), mat = M.SmoothPlastic, caminho = rgb(110, 80, 190), cmat = M.SmoothPlastic, muro = { rgb(70, 45, 140), rgb(92, 60, 175) }, mmat = M.SmoothPlastic, quadra = rgb(46, 34, 96) },
	{ chao = rgb(250, 244, 228), mat = M.Marble, caminho = rgb(255, 214, 100), cmat = M.SmoothPlastic, muro = { rgb(255, 225, 140), rgb(255, 228, 151) }, mmat = M.SmoothPlastic, quadra = rgb(190, 228, 176) },
	{ chao = rgb(255, 214, 232), mat = M.SmoothPlastic, caminho = rgb(196, 132, 92), cmat = M.SmoothPlastic, muro = { rgb(255, 120, 176), rgb(255, 226, 240) }, mmat = M.SmoothPlastic, quadra = rgb(255, 176, 208) },
	{ chao = rgb(112, 152, 72), mat = M.Grass, caminho = rgb(150, 112, 74), cmat = M.Ground, muro = { rgb(112, 92, 72), rgb(138, 116, 90) }, mmat = M.SmoothPlastic, quadra = rgb(92, 134, 62) },
	{ chao = rgb(214, 200, 150), mat = M.Sand, caminho = rgb(110, 190, 196), cmat = M.Slate, muro = { rgb(236, 92, 132), rgb(255, 120, 110) }, mmat = M.SmoothPlastic, quadra = rgb(120, 190, 186) },
	{ chao = rgb(236, 196, 130), mat = M.Sand, caminho = rgb(196, 150, 96), cmat = M.Sandstone, muro = { rgb(188, 138, 82), rgb(206, 156, 96) }, mmat = M.SmoothPlastic, quadra = rgb(214, 164, 100) },
	{ chao = rgb(60, 56, 74), mat = M.Ground, caminho = rgb(92, 84, 108), cmat = M.Cobblestone, muro = { rgb(52, 46, 66), rgb(68, 58, 86) }, mmat = M.SmoothPlastic, quadra = rgb(58, 84, 62) },
	{ chao = rgb(24, 26, 44), mat = M.Concrete, caminho = rgb(38, 42, 66), cmat = M.Asphalt, muro = { rgb(34, 38, 66), rgb(48, 40, 88) }, mmat = M.SmoothPlastic, quadra = rgb(30, 40, 78) },
}

local feitas = 0 -- descansa a cada 200 pecas, para nao congelar o Studio
local function parte(pai, nome, tam, cf, cor, mat, extra)
	feitas += 1
	if feitas % 200 == 0 then task.wait() end
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Material = nome, tam, cf, cor, mat or M.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in extra or {} do p[k] = v end
	p.Parent = pai
	return p
end
local function elip(pai, nome, tam, cf, cor, mat, extra) -- elipsoide de qualquer proporcao
	local p = parte(pai, nome, tam, cf, cor, mat, extra)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end
local DE_PE = A(0, 0, math.pi / 2)
local function disco(pai, nome, raio, alt, cf, cor, mat, extra)
	local p = parte(pai, nome, V(alt, raio * 2, raio * 2), cf * DE_PE, cor, mat, extra)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local SOLIDO = { CanCollide = true, CastShadow = true }
local BRANCO = rgb(255, 255, 255)
-- pecas usadas nos mundos 7 a 12
local function bola(pai, nome, d, cf, cor, mat, extra) -- bola perfeita: uma peca so
	local p = parte(pai, nome, V(d, d, d), cf, cor, mat, extra)
	p.Shape = Enum.PartType.Ball
	return p
end
local function cunha(pai, nome, tam, cf, cor, mat, extra)
	local w = Instance.new("WedgePart")
	w.Name, w.Size, w.CFrame, w.Color, w.Material = nome, tam, cf, cor, mat or M.SmoothPlastic
	w.Anchored, w.CanCollide, w.CanTouch, w.CastShadow = true, false, false, false
	for k, v in extra or {} do w[k] = v end
	w.Parent = pai
	return w
end
local function vara(pai, nome, c, a, b, esp, cor, mat, extra) -- cilindro do ponto a ao ponto b, medidos a partir de c
	local pa, pb = c * a, c * b
	local d = pb - pa
	local cf = CFrame.lookAt((pa + pb) / 2, pb, if math.abs(d.Unit.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0)) * A(0, math.pi / 2, 0)
	local p = parte(pai, nome, V(d.Magnitude, esp, esp), cf, cor, mat, extra)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function corda(pai, nome, c, pontos, e1, e2, cor, mat, extra, juntas) -- varas em sequencia que vao afinando
	local n = #pontos - 1
	for k = 1, n do
		local e = e1 + (e2 - e1) * (k - 1) / math.max(n - 1, 1)
		vara(pai, nome, c, pontos[k], pontos[k + 1], e, cor, mat, extra)
		if juntas and k < n then bola(pai, nome, e, c * C(pontos[k + 1]), cor, mat, extra) end
	end
end
local function telhado(pai, nome, larg, alt, prof, cf, cor, mat, extra) -- duas aguas, cumeeira ao longo de X, base em cf
	for k = 0, 1 do cunha(pai, nome, V(larg, alt, prof / 2), cf * A(0, k * math.pi, 0) * C(0, alt / 2, -prof / 4), cor, mat, extra) end
end
-- copa fofa e leve (molde da cidade): uma peca no lugar de duas
local Moldes = game.ServerStorage:FindFirstChild("MoldesCidade")
local molde = Moldes and Moldes:FindFirstChild("ArbustoLeve")
local function copa(pai, nome, tam, cf, cor, mat, variante, extra)
	if not molde then return elip(pai, nome, tam, cf, cor, mat, extra) end
	feitas += 1
	local p = molde:Clone()
	p.Name, p.Size, p.CFrame, p.Color, p.Material, p.MaterialVariant = nome, tam, cf, cor, mat or M.Grass, variante or ""
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, false, false, false
	for k, v in extra or {} do p[k] = v end
	p.Parent = pai
	return p
end
local function emissor(pai, nome, tam, cf, props) -- peca invisivel que solta particulas
	local e = Instance.new("ParticleEmitter")
	for k, v in props do e[k] = v end
	e.Parent = parte(pai, nome, tam, cf, rgb(0, 0, 0), nil, { Transparency = 1 })
	return e
end
local function sorteia(r, lista) return lista[r:NextInteger(1, #lista)] end

-- montanha de 4 lados, com ponta de outra cor
local function pico(pai, nome, c, raio, h, cor, mat, ponta, pmat, parteDaPonta)
	local function piramide(n, y, r2, h2, co, ma)
		for k = 0, 3 do
			local w = Instance.new("CornerWedgePart")
			w.Name, w.Size, w.CFrame = n, V(r2, h2, r2), c * C(0, y, 0) * A(0, k * math.pi / 2, 0) * C(-r2 / 2, h2 / 2, r2 / 2)
			w.Color, w.Material, w.Anchored, w.CanCollide, w.CanTouch, w.CastShadow = co, ma, true, false, false, false
			w.Parent = pai
		end
	end
	piramide(nome, 0, raio, h, cor, mat)
	if parteDaPonta then piramide(nome .. "Ponta", h * (1 - parteDaPonta) + 2, raio * parteDaPonta * 1.06, h * parteDaPonta * 1.02, ponta, pmat) end
end

-- plantas de cada mundo ---------------------------------------------
local planta = {
	function(p, c, r) -- arvore
		local h = r:NextNumber(8, 12)
		parte(p, "Tronco", V(1.6, h, 1.6), c * C(0, h / 2, 0), rgb(122, 82, 52), M.Wood, SOLIDO)
		local v = rgb(52, 138, 62):Lerp(rgb(110, 190, 80), r:NextNumber())
		elip(p, "Copa", V(10, 8, 10), c * C(0, h + 2, 0), v, M.Grass, { CastShadow = true })
		elip(p, "Copa", V(7, 6, 7), c * C(2.4, h + 5, 1), v:Lerp(rgb(170, 220, 110), 0.25), M.Grass)
	end,
	function(p, c, r) -- coqueiro
		local h, cf = r:NextNumber(11, 16), c
		for k = 1, 4 do
			cf = cf * A(0, 0, 0.07)
			parte(p, "Tronco", V(1.5 - k * 0.12, h / 4 + 0.3, 1.5 - k * 0.12), cf * C(0, h / 8, 0), rgb(166, 118, 74), M.Wood, SOLIDO)
			cf = cf * C(0, h / 4, 0)
		end
		for k = 1, 7 do
			elip(p, "Folha", V(2.4, 0.6, 8.5), cf * A(0, k * math.pi * 2 / 7, 0) * A(0.35, 0, 0) * C(0, 0, 3.8), if k % 2 == 0 then rgb(48, 160, 84) else rgb(86, 192, 90))
		end
		elip(p, "Coco", V(1.4, 1.4, 1.4), cf * C(0.8, -0.8, 0), rgb(110, 72, 44))
		elip(p, "Coco", V(1.4, 1.4, 1.4), cf * C(-0.6, -0.8, 0.7), rgb(110, 72, 44))
	end,
	function(p, c, r) -- pinheiro com neve
		local s = r:NextNumber(0.85, 1.35)
		parte(p, "Tronco", V(1.5, 4, 1.5) * s, c * C(0, 2 * s, 0), rgb(98, 70, 54), M.Wood, SOLIDO)
		for k = 0, 3 do
			local a = (9.5 - k * 2.2) * s
			local y = (4 + k * 2.7) * s
			disco(p, "Galho", a / 2, 1.9 * s, c * C(0, y, 0), rgb(42, 112, 98), M.Grass, { CastShadow = k == 0 })
			disco(p, "Neve", a / 2 * 0.86, 0.8 * s, c * C(0, y + 1.2 * s, 0), rgb(246, 251, 255), M.Snow)
		end
	end,
	function(p, c, r) -- pedra queimada com brasa
		local h = r:NextNumber(7, 17)
		for k = -1, 1 do
			local a = h * (if k == 0 then 1 else r:NextNumber(0.45, 0.7))
			parte(p, "Rocha", V(3.4, a, 3.4), c * A(0, k * 1.1, k * -0.22) * C(k * 2.4, a / 2 - 0.6, 0), rgb(44, 34, 38), M.Basalt, SOLIDO)
			parte(p, "Brasa", V(0.5, a * 0.72, 3.6), c * A(0, k * 1.1, k * -0.22) * C(k * 2.4, a * 0.42, 0), rgb(255, 104, 30), M.Neon)
		end
	end,
	function(p, c, r) -- cristais
		local cor = ({ rgb(120, 235, 255), rgb(225, 110, 255), rgb(140, 120, 255) })[r:NextInteger(1, 3)]
		local h = r:NextNumber(7, 14)
		for k = -1, 1 do
			local a = h * (if k == 0 then 1 else 0.6)
			parte(p, "Cristal", V(2, a, 2), c * A(0, 0.6 + k, k * -0.35) * C(k * 1.6, a / 2 - 0.4, 0), cor, if k == 0 then M.Neon else M.Glass, { CanCollide = true, Transparency = if k == 0 then 0.1 else 0.25 })
		end
	end,
	function(p, c, r) -- arbusto real em vaso dourado
		disco(p, "Vaso", 2.2, 2.4, c * C(0, 1.2, 0), rgb(255, 208, 84), M.SmoothPlastic, SOLIDO)
		local v = rgb(74, 160, 100):Lerp(rgb(120, 200, 130), r:NextNumber())
		for k = 0, 2 do
			elip(p, "Copa", V(1, 1, 1) * (5.6 - k * 1.4), c * C(0, 4.4 + k * 3.2, 0), v, M.Grass, { CastShadow = k == 0 })
		end
		elip(p, "Ponta", V(1.2, 1.2, 1.2), c * C(0, 13, 0), rgb(255, 222, 110), M.Neon)
	end,
}
local miudo = {
	function(p, c, r) -- flores
		for k = 1, 3 do
			local f = c * C(r:NextNumber(-1.5, 1.5), 0, r:NextNumber(-1.5, 1.5))
			parte(p, "Caule", V(0.2, 1.4, 0.2), f * C(0, 0.7, 0), rgb(60, 150, 70))
			elip(p, "Flor", V(1, 0.7, 1), f * C(0, 1.5, 0), ({ rgb(255, 120, 150), rgb(255, 220, 90), rgb(250, 250, 255) })[k])
		end
	end,
	function(p, c, r) -- concha e estrela
		elip(p, "Concha", V(1.8, 0.9, 1.4), c * C(0, 0.3, 0), rgb(255, 190, 180))
		elip(p, "Pedra", V(2.6, 1.2, 2), c * C(2.2, 0.3, 1), rgb(226, 196, 150), M.Sand)
	end,
	function(p, c, r) elip(p, "Monte", V(6, 2.2, 5) * r:NextNumber(0.7, 1.4), c * C(0, 0.2, 0), rgb(250, 253, 255), M.Snow) end,
	function(p, c, r)
		disco(p, "Poca", r:NextNumber(1.6, 3.4), 0.3, c * C(0, 0.12, 0), rgb(255, 112, 32), M.Neon)
		elip(p, "Pedra", V(2.4, 1.6, 2), c * C(3, 0.4, 1), rgb(48, 38, 42), M.Basalt)
	end,
	function(p, c, r) -- cratera
		local a = r:NextNumber(2.5, 5)
		disco(p, "Borda", a, 0.5, c * C(0, 0.2, 0), rgb(96, 74, 160), M.Slate)
		disco(p, "Cratera", a * 0.72, 0.56, c * C(0, 0.2, 0), rgb(34, 24, 70), M.Slate)
	end,
	function(p, c, r)
		elip(p, "Nuvem", V(7, 3, 5) * r:NextNumber(0.7, 1.3), c * C(0, 0.6, 0), rgb(255, 252, 255), M.SmoothPlastic, { Transparency = 0.12 })
	end,
}

-- atracao do parque da esquerda --------------------------------------
local atracao = {
	function(p, c) -- lago com deque e patos
		disco(p, "Margem", 40, 0.5, c * C(0, 0.1, 0), rgb(226, 204, 150), M.Sand)
		disco(p, "Lago", 36, 0.56, c * C(0, 0.12, 0), rgb(70, 170, 235), M.SmoothPlastic, { Reflectance = 0.12 })
		parte(p, "Deque", V(26, 0.8, 7), c * C(26, 0.7, 0), rgb(170, 118, 74), M.WoodPlanks, SOLIDO)
		for k = 1, 4 do
			local d = c * A(0, k * 1.6, 0) * C(12 + k * 3, 0.9, 0)
			elip(p, "Pato", V(3, 2, 2), d, rgb(255, 222, 80))
			elip(p, "Pato", V(1.5, 1.5, 1.5), d * C(1.3, 1.4, 0), rgb(255, 222, 80))
			parte(p, "Bico", V(0.8, 0.3, 0.6), d * C(2.3, 1.3, 0), rgb(255, 140, 40))
		end
	end,
	function(p, c) -- lagoa com barco e guarda-sois
		disco(p, "Raso", 42, 0.5, c * C(0, 0.1, 0), rgb(140, 232, 236))
		disco(p, "Lagoa", 35, 0.56, c * C(0, 0.12, 0), rgb(40, 180, 225), M.SmoothPlastic, { Reflectance = 0.15 })
		elip(p, "Casco", V(22, 7, 9), c * C(0, 1.4, 0), rgb(240, 80, 80), M.SmoothPlastic, { CanCollide = true })
		parte(p, "Mastro", V(0.8, 20, 0.8), c * C(0, 12, 0), rgb(150, 104, 66), M.Wood)
		local vela = Instance.new("WedgePart")
		vela.Name, vela.Size, vela.CFrame, vela.Color = "Vela", V(0.4, 15, 9), c * C(5, 13, 0) * A(0, math.pi / 2, 0), rgb(255, 255, 255)
		vela.Anchored, vela.CanCollide = true, false
		vela.Parent = p
		for k = 1, 6 do
			local g = c * A(0, k * math.pi / 3 + 0.3, 0) * C(50, 0, 0)
			parte(p, "Haste", V(0.6, 9, 0.6), g * C(0, 4.5, 0), rgb(245, 245, 245))
			elip(p, "GuardaSol", V(12, 4, 12), g * C(0, 9, 0), if k % 2 == 0 then rgb(255, 90, 90) else rgb(255, 205, 70), nil, { CastShadow = true })
			parte(p, "Canga", V(4, 0.2, 8), g * C(4, 0.2, 0), if k % 2 == 0 then rgb(80, 200, 220) else rgb(255, 130, 170))
		end
	end,
	function(p, c) -- lago congelado, iglu e bonecos de neve
		disco(p, "Beira", 42, 0.5, c * C(0, 0.1, 0), rgb(214, 236, 250), M.Snow)
		disco(p, "Gelo", 37, 0.56, c * C(0, 0.12, 0), rgb(150, 218, 250), M.Ice, { Reflectance = 0.2 })
		local g = c * C(0, 0, -58)
		elip(p, "Iglu", V(26, 24, 26), g, rgb(236, 246, 255), M.Snow, { CanCollide = true, CastShadow = true })
		elip(p, "Entrada", V(9, 13, 12), g * C(0, 0, 11), rgb(214, 234, 250), M.Snow)
		elip(p, "Porta", V(6, 9.5, 3), g * C(0, 0, 16.4), rgb(40, 70, 110))
		for k = -1, 1, 2 do
			local b = c * C(k * 50, 0, 12) * A(0, -k * 0.8, 0)
			elip(p, "Boneco", V(8, 7, 8), b * C(0, 2.8, 0), rgb(250, 253, 255), M.Snow, { CanCollide = true })
			elip(p, "Boneco", V(6, 5.5, 6), b * C(0, 7.6, 0), rgb(250, 253, 255), M.Snow)
			elip(p, "Boneco", V(4.4, 4.2, 4.4), b * C(0, 11.4, 0), rgb(250, 253, 255), M.Snow)
			parte(p, "Nariz", V(0.6, 0.6, 2.4), b * C(0, 11.4, 2.8), rgb(255, 140, 50))
			disco(p, "Chapeu", 1.7, 2.6, b * C(0, 14.4, 0), rgb(40, 44, 70))
		end
	end,
	function(p, c) -- mini vulcao e lago de lava
		disco(p, "Crosta", 42, 0.5, c * C(0, 0.1, 0), rgb(40, 30, 34), M.CrackedLava)
		disco(p, "Lava", 35, 0.56, c * C(0, 0.12, 0), rgb(255, 104, 26), M.Neon)
		for k = 0, 6 do
			disco(p, "Vulcao", 17 - k * 1.9, 3.6, c * C(0, 1.6 + k * 3.3, 0), rgb(54, 40, 44):Lerp(rgb(92, 50, 44), k / 6), M.Basalt, SOLIDO)
		end
		disco(p, "Boca", 4.6, 1, c * C(0, 23.6, 0), rgb(255, 170, 40), M.Neon)
		for k = 1, 3 do
			parte(p, "Escorre", V(2, 21, 1), c * A(0, k * 2.1, 0) * C(0, 12, 11.4) * A(-0.53, 0, 0), rgb(255, 120, 30), M.Neon)
		end
		local f = Instance.new("ParticleEmitter")
		f.Texture, f.Rate, f.Lifetime, f.Speed = "rbxasset://textures/particles/smoke_main.dds", 6, NumberRange.new(4, 6), NumberRange.new(7, 11)
		f.Color, f.Size = ColorSequence.new(rgb(255, 120, 60), rgb(60, 46, 50)), NumberSequence.new(5, 15)
		f.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		f.Parent = parte(p, "Fumaca", V(4, 1, 4), c * C(0, 24, 0), rgb(0, 0, 0), nil, { Transparency = 1 })
	end,
	function(p, c) -- foguete na base
		disco(p, "Base", 30, 1, c * C(0, 0.4, 0), rgb(120, 110, 170), M.DiamondPlate, { CanCollide = true })
		disco(p, "Luz", 26, 1.1, c * C(0, 0.4, 0), rgb(120, 235, 255), M.Neon)
		disco(p, "Base", 24.5, 1.2, c * C(0, 0.4, 0), rgb(78, 66, 130), M.DiamondPlate)
		disco(p, "Foguete", 6, 26, c * C(0, 20, 0), rgb(244, 244, 255), nil, SOLIDO)
		disco(p, "Faixa", 6.2, 3, c * C(0, 28, 0), rgb(255, 80, 110))
		elip(p, "Bico", V(12, 20, 12), c * C(0, 33, 0), rgb(255, 80, 110), nil, { CastShadow = true })
		elip(p, "Janela", V(5, 5, 2), c * C(0, 23, 5.6), rgb(110, 220, 255), M.Neon)
		for k = 1, 4 do
			parte(p, "Asa", V(1, 12, 7), c * A(0, k * math.pi / 2, 0) * C(0, 7, 8) * A(0.35, 0, 0), rgb(150, 90, 255), nil, { CastShadow = true })
		end
		disco(p, "Fogo", 4, 3, c * C(0, 5.6, 0), rgb(255, 180, 60), M.Neon)
	end,
	function(p, c) -- grande fonte com roda de colunas
		disco(p, "Piso", 46, 0.5, c * C(0, 0.1, 0), rgb(255, 222, 130))
		disco(p, "Bacia", 20, 2.4, c * C(0, 1.2, 0), rgb(250, 246, 236), M.Marble, SOLIDO)
		disco(p, "Agua", 18.4, 2.5, c * C(0, 1.3, 0), rgb(130, 215, 250), nil, { Reflectance = 0.15 })
		disco(p, "Pe", 3, 10, c * C(0, 5, 0), rgb(250, 246, 236), M.Marble)
		disco(p, "Prato", 9, 1.4, c * C(0, 10, 0), rgb(255, 210, 90))
		disco(p, "Pe", 1.8, 6, c * C(0, 13, 0), rgb(250, 246, 236), M.Marble)
		elip(p, "Aura", V(6, 6, 6), c * C(0, 18, 0), rgb(255, 230, 130), M.Neon)
		for k = 1, 8 do
			local g = c * A(0, k * math.pi / 4, 0) * C(38, 0, 0)
			disco(p, "Coluna", 1.8, 18, g * C(0, 9, 0), rgb(252, 248, 240), M.Marble, SOLIDO)
			disco(p, "Capitel", 2.8, 1.4, g * C(0, 18.4, 0), rgb(255, 208, 84))
			elip(p, "Globo", V(3.4, 3.4, 3.4), g * C(0, 20.8, 0), rgb(200, 150, 255), M.Neon)
		end
	end,
}

-- quadrinha do parque da direita, igual em todos os mundos, com as cores do lugar
local function quadra(p, c, t, cor)
	parte(p, "Quadra", V(56, 0.4, 88), c * C(0, 0.16, 0), t.quadra, t.mat)
	local br = rgb(255, 255, 255)
	for _, s in { -1, 1 } do
		parte(p, "Linha", V(0.7, 0.46, 88), c * C(s * 28, 0.16, 0), br)
		parte(p, "Linha", V(56, 0.46, 0.7), c * C(0, 0.16, s * 44), br)
		for _, k in { -1, 1 } do
			parte(p, "Trave", V(0.8, 9, 0.8), c * C(k * 8, 4.5, s * 44), br, nil, SOLIDO)
			parte(p, "Tela", V(0.3, 9, 5), c * C(k * 8, 4.5, s * 46.5), br, M.ForceField, { Transparency = 0.4 })
		end
		parte(p, "Trave", V(16.8, 0.8, 0.8), c * C(0, 9, s * 44), br, nil, SOLIDO)
		parte(p, "Tela", V(16, 9, 0.3), c * C(0, 4.5, s * 49), cor, M.ForceField, { Transparency = 0.2 })
	end
	parte(p, "Linha", V(56, 0.46, 0.7), c * C(0, 0.16, 0), br)
	disco(p, "Linha", 8.7, 0.45, c * C(0, 0.16, 0), br)
	disco(p, "Quadra", 8, 0.47, c * C(0, 0.16, 0), t.quadra, t.mat)
end

-- paisagem alem da cerca ----------------------------------------------
local function modelo(pai, nome, modo)
	local m = Instance.new("Model")
	m.Name = nome
	if modo then m.ModelStreamingMode = modo end
	m.Parent = pai
	return m
end
local paisagem = {} -- mundos 7 a 12, preenchida em cada TEMA
local ANEXO = { [3] = 22 } -- raio da construcao no fundo do parque da esquerda, onde nao nasce planta
local function redor(i, pai, cx, r)
	local p = modelo(pai, "Paisagem")
	local centro = C(cx, 0, -110)
	local function volta(n, de, ate, f)
		for k = 1, n do
			f(centro * A(0, (k + r:NextNumber(-0.3, 0.3)) * math.pi * 2 / n, 0) * C(0, 0, r:NextNumber(de, ate)), k)
		end
	end
	if paisagem[i] then
		paisagem[i](p, cx, r, volta, centro)
	elseif i == 2 then
		parte(p, "Areia", V(820, 6, 560), C(cx, -3.1, -110), T[2].chao, M.Sand, { CanCollide = true })
		parte(p, "Espuma", V(850, 5, 590), C(cx, -3.3, -110), rgb(240, 252, 255))
		parte(p, "Raso", V(980, 4, 720), C(cx, -3.2, -110), rgb(110, 224, 232))
		parte(p, "Mar", V(2040, 4, 2040), C(cx, -3.6, -110), rgb(36, 150, 214), nil, { Reflectance = 0.1 })
		volta(9, 620, 860, function(c)
			elip(p, "Ilha", V(150, 34, 120), c * C(0, -6, 0), rgb(240, 212, 150), M.Sand)
			elip(p, "Mato", V(96, 50, 80), c * C(0, 2, 0), rgb(76, 172, 92), M.Grass)
			for k = 1, 3 do planta[2](p, c * C(k * 22 - 44, 12, 34), r) end
		end)
	elseif i == 5 then
		parte(p, "Rocha", V(700, 14, 430), C(cx, -7.2, -110), rgb(50, 36, 92), M.Slate, { CanCollide = true })
		parte(p, "Brilho", V(706, 1.4, 436), C(cx, -4, -110), rgb(170, 95, 255), M.Neon)
		elip(p, "Rocha", V(640, 260, 380), C(cx, -132, -110), rgb(42, 30, 80), M.Slate)
		local cores = { rgb(255, 140, 90), rgb(110, 200, 255), rgb(230, 120, 220), rgb(120, 230, 170), rgb(255, 214, 110), rgb(150, 130, 255), rgb(255, 110, 130) }
		volta(7, 560, 820, function(c, k)
			local d = r:NextNumber(70, 170)
			local g = c * C(0, r:NextNumber(60, 300), 0)
			elip(p, "Planeta", V(d, d, d), g, cores[k], M.SmoothPlastic)
			elip(p, "Mancha", V(d * 1.004, d * 0.24, d * 1.004), g * A(0.3, 0, 0.35), cores[k]:Lerp(rgb(255, 255, 255), 0.35))
			if k % 2 == 1 then
				local a = g * A(0.35, 0, 0.4)
				for j = 1, 36 do parte(p, "Anel", V(d * 0.16, 1.6, d * 0.15), a * A(0, j * math.pi / 18, 0) * C(d * 0.86, 0, 0), cores[k]:Lerp(rgb(255, 240, 200), 0.55), M.Neon, { Transparency = 0.25 }) end
			end
		end)
		volta(22, 430, 640, function(c) elip(p, "Asteroide", V(26, 18, 22) * r:NextNumber(0.5, 1.5), c * C(0, r:NextNumber(-40, 150), 0) * A(r:NextNumber(0, 6), 0, r:NextNumber(0, 6)), rgb(92, 78, 128), M.Slate) end)
	elseif i == 6 then
		parte(p, "Plataforma", V(700, 14, 430), C(cx, -7.2, -110), rgb(244, 232, 200), M.Marble, { CanCollide = true })
		parte(p, "Friso", V(708, 3, 438), C(cx, -4, -110), rgb(255, 208, 84))
		volta(64, 410, 860, function(c) elip(p, "Nuvem", V(190, 70, 130) * r:NextNumber(0.6, 1.4), c * C(0, r:NextNumber(-46, -20), 0), rgb(255, 250, 255):Lerp(rgb(255, 214, 236), r:NextNumber(0, 0.6)), nil, { Transparency = 0.06 }) end)
		volta(6, 560, 760, function(c) -- castelos ao longe
			for k = -1, 1 do
				local h = if k == 0 then 150 else 105
				disco(p, "Torre", 17, h, c * C(k * 38, h / 2 - 10, 0), rgb(252, 248, 242), M.Marble)
				disco(p, "Aba", 21, 6, c * C(k * 38, h - 8, 0), rgb(255, 208, 84))
				for j = 0, 4 do disco(p, "Telhado", 18 - j * 3.6, 9, c * C(k * 38, h + j * 8, 0), rgb(132, 70, 214)) end
			end
			parte(p, "Muralha", V(76, 60, 18), c * C(0, 20, 0), rgb(246, 238, 226), M.Marble)
		end)
	elseif i == 3 then
		parte(p, "Neve", V(2040, 6, 2040), C(cx, -3.1, -110), T[3].chao, M.Snow, { CanCollide = true })
		volta(26, 680, 900, function(c)
			local h = r:NextNumber(150, 330)
			pico(p, "Pico", c * C(0, -3, 0) * A(0, r:NextNumber(0, 1.5), 0), h * 0.72, h, rgb(126, 160, 200), M.Slate, rgb(250, 253, 255), M.Snow, 0.42)
			pico(p, "Pico", c * C(h * 0.5, -3, 20) * A(0, r:NextNumber(0, 1.5), 0), h * 0.46, h * 0.6, rgb(146, 178, 212), M.Slate, rgb(250, 253, 255), M.Snow, 0.36)
		end)
		volta(54, 380, 600, function(c) planta[3](p, c * C(0, 0, 0), r) end)
	elseif i == 4 then
		parte(p, "Cinza", V(2040, 6, 2040), C(cx, -3.1, -110), rgb(52, 40, 44), M.Basalt, { CanCollide = true })
		volta(22, 680, 900, function(c, n)
			local h = r:NextNumber(140, 300)
			local quente = n % 3 == 0
			pico(p, "Vulcao", c * C(0, -3, 0) * A(0, r:NextNumber(0, 1.5), 0), h * 0.75, h, rgb(58, 42, 48), M.Basalt, if quente then rgb(255, 104, 30) else rgb(96, 54, 50), if quente then M.Neon else M.Basalt, if quente then 0.16 else 0.3)
			pico(p, "Vulcao", c * C(h * 0.5, -3, 20) * A(0, r:NextNumber(0, 1.5), 0), h * 0.42, h * 0.52, rgb(50, 36, 42), M.Basalt)
		end)
		volta(16, 380, 620, function(c) disco(p, "LagoLava", r:NextNumber(14, 34), 0.6, c * C(0, 0.1, 0), rgb(255, 100, 26), M.Neon) end)
		volta(34, 370, 620, function(c) planta[4](p, c, r) end)
	else
		volta(40, 370, 560, function(c)
			if c.Position.Z < 40 and math.abs(c.Position.X - cx) > 320 then planta[1](p, c, r) end -- frente = rua; fundo = arco
		end)
	end
end

-- portal ----------------------------------------------------------------
local function letreiro(portico, i, face, linhas)
	for _, g in portico:GetChildren() do if g:IsA("SurfaceGui") then g:Destroy() end end
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0
	g.Parent = portico
	for k, l in linhas do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.TextScaled, t.Text, t.TextColor3 = 1, true, l[1], l[2]
		t.Position, t.Size = UDim2.fromScale(0.12, (k - 1) / #linhas + 0.1), UDim2.fromScale(0.76, 1 / #linhas - 0.18)
		t.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		local u = Instance.new("UIStroke")
		u.Thickness, u.Color, u.Parent = 6, rgb(20, 16, 44), t
		t.Parent = g
	end
end
-- TEMA 7: Terra dos Doces ------------------------------------------------
local DOCE = { rgb(255, 140, 194), rgb(140, 200, 255), rgb(196, 156, 255), rgb(255, 226, 130), rgb(150, 232, 200) }
local CHOCO, GLACE, BISCOITO, CEREJA = rgb(104, 58, 38), rgb(255, 246, 250), rgb(190, 122, 74), rgb(226, 44, 76)
local function pirulito(p, c, h, raio, cor) -- palito e disco com voltas de cor
	vara(p, "Palito", c, V(0, 0, 0), V(0, h, 0), raio * 0.2, GLACE, nil, SOLIDO)
	for k = 0, 3 do
		local d = raio * 2 * (1 - k * 0.24)
		local l = parte(p, "Pirulito", V(raio * (0.3 + k * 0.05), d, d), c * C(0, h + raio * 0.8, 0), if k % 2 == 0 then cor else GLACE, nil, { CastShadow = k == 0 })
		l.Shape = Enum.PartType.Cylinder
	end
end
local function bengala(p, c, s, cor) -- bengala doce listrada
	local pts = {}
	for k = 0, 3 do table.insert(pts, V(0, k * 2.4, 0) * s) end
	for k = 1, 5 do
		local a = k * math.pi / 5
		table.insert(pts, V(2.2 - math.cos(a) * 2.2, 7.2 + math.sin(a) * 2.4, 0) * s)
	end
	for k = 1, #pts - 1 do vara(p, "Bengala", c, pts[k], pts[k + 1] + (pts[k + 1] - pts[k]) * 0.1, 1.2 * s, if k % 2 == 0 then GLACE else cor, nil, if k < 4 then SOLIDO else nil) end
end
local function sorvete(p, c, s, r) -- casquinha gigante fincada de ponta no glace
	pico(p, "Casquinha", c * C(0, 10 * s, 0) * A(math.pi, 0, 0), 3.4 * s, 10.6 * s, rgb(226, 166, 96), M.Sand)
	disco(p, "Aro", 3.7 * s, 1.1 * s, c * C(0, 10 * s, 0), rgb(206, 142, 78))
	elip(p, "Glace", V(6.4, 3.4, 6.4) * s, c * C(0, 0.1, 0), GLACE, nil, { CastShadow = true })
	local k0 = r:NextInteger(1, 5)
	for k = 0, 2 do bola(p, "Bola", (7 - k * 1.3) * s, c * C(0, (12.4 + k * 3.8) * s, 0), DOCE[(k0 + k) % 5 + 1], nil, { CastShadow = k == 0 }) end
	bola(p, "Cereja", 1.8 * s, c * C(0, 22.6 * s, 0), CEREJA, nil, { Reflectance = 0.1 })
end
planta[7] = function(p, c, r)
	local q = r:NextNumber()
	if q < 0.5 then -- algodao-doce no palito listrado
		local h, cor = r:NextNumber(6.5, 10), sorteia(r, DOCE)
		disco(p, "Palito", 0.8, h, c * C(0, h / 2, 0), GLACE, nil, SOLIDO)
		for k = 1, 3 do disco(p, "Listra", 0.87, h * 0.13, c * C(0, h * (k * 0.27 - 0.12), 0), CEREJA) end
		copa(p, "Algodao", V(10.5, 8.5, 10.5), c * C(0, h + 2, 0), cor, M.SmoothPlastic, nil, { CastShadow = true })
		copa(p, "Algodao", V(7.6, 6.4, 7.6), c * C(1.8, h + 5.8, 0.8) * A(0, 1, 0), cor:Lerp(BRANCO, 0.35), M.SmoothPlastic)
	elseif q < 0.78 then
		pirulito(p, c, r:NextNumber(6, 10), r:NextNumber(3.4, 4.6), sorteia(r, DOCE))
	else
		bengala(p, c, r:NextNumber(1, 1.5), if r:NextNumber() < 0.6 then CEREJA else rgb(70, 190, 120))
	end
end
miudo[7] = function(p, c, r)
	local q = r:NextInteger(1, 5)
	if q >= 4 then -- calda derramada com granulado
		local a = r:NextNumber(2.6, 4.6)
		disco(p, "Calda", a, 0.3, c * C(0, 0.12, 0), sorteia(r, DOCE))
		for k = 1, 5 do parte(p, "Granulado", V(1.1, 0.35, 0.35), c * A(0, k * 1.3, 0) * C(a * 0.55, 0.36, 0) * A(0, k * 2, 0), DOCE[k]:Lerp(rgb(255, 60, 120), 0.3)) end
	elseif q == 1 then -- jujubas
		for k = 0, 2 do elip(p, "Jujuba", V(2.4, 3.6, 2.4) * (1 - k * 0.16), c * A(0, k * 2.1, 0) * C(1.7, 0.4, 0), sorteia(r, DOCE), M.Glass, { Transparency = 0.1 }) end
	elseif q == 2 then -- bala embrulhada
		local cor = sorteia(r, DOCE)
		bola(p, "Bala", 2.2, c * C(0, 1, 0), cor)
		disco(p, "Listra", 1.13, 0.5, c * C(0, 1, 0) * A(0, 0, math.pi / 2), GLACE)
		for s = -1, 1, 2 do cunha(p, "Papel", V(0.4, 1.9, 1.3), c * C(s * 1.7, 1, 0) * A(0, s * math.pi / 2, 0) * A(-math.pi / 2, 0, 0), cor:Lerp(BRANCO, 0.4)) end
	else -- marshmallow
		disco(p, "Marshmallow", 1.4, 1.9, c * C(0, 0.9, 0), GLACE)
		disco(p, "Marshmallow", 1.2, 1.7, c * C(2.7, 0.8, 0.6), rgb(255, 184, 212))
		disco(p, "Marshmallow", 1.1, 1.5, c * C(0.6, 2.4, 0.2) * A(0.2, 0, 0.12), rgb(170, 218, 255))
	end
end
ANEXO[7] = 24
atracao[7] = function(p, c) -- fonte de chocolate, ponte de waffle e casa de biscoito
	local r = Random.new(7)
	disco(p, "Glace", 43, 0.5, c * C(0, 0.1, 0), GLACE)
	disco(p, "Lago", 37, 0.56, c * C(0, 0.12, 0), CHOCO, nil, { Reflectance = 0.02 })
	for k = 1, 22 do -- chantilly na beira
		if k ~= 22 and k ~= 1 then bola(p, "Chantilly", 4.4 + k % 3 * 0.8, c * A(0, k * math.pi / 11 + 0.14, 0) * C(39.6, 0.3, 0), if k % 2 == 0 then GLACE else rgb(255, 222, 236)) end
	end
	for k = 0, 2 do -- tres andares com o chocolate caindo
		local raio, y = 13 - k * 4, 1 + k * 6.4
		disco(p, "Bacia", raio, 1.8, c * C(0, y + 0.6, 0), rgb(255, 214, 150), nil, SOLIDO)
		disco(p, "Borda", raio + 0.35, 0.6, c * C(0, y + 1.2, 0), rgb(255, 238, 206))
		disco(p, "Chocolate", raio - 0.8, 1.9, c * C(0, y + 0.8, 0), CHOCO, nil, { Reflectance = 0.1 })
		if k < 2 then
			disco(p, "Cascata", raio - 4.4, 6, c * C(0, y + 4, 0), rgb(122, 70, 44))
			for j = 1, 9 do vara(p, "Fio", c * A(0, j * math.pi * 2 / 9, 0), V(raio - 3.4, y + 7.6, 0), V(raio - 3.2, y + 1.4, 0), 1.2, if j % 2 == 0 then rgb(140, 84, 54) else CHOCO) end
		end
	end
	disco(p, "Cascata", 2, 4, c * C(0, 17, 0), rgb(122, 70, 44))
	bola(p, "Morango", 6, c * C(0, 20.4, 0), rgb(240, 62, 84), nil, { CastShadow = true })
	for k = 1, 5 do cunha(p, "Folha", V(1.2, 0.5, 2.6), c * C(0, 23.2, 0) * A(0, k * math.pi * 0.4, 0) * A(-0.35, 0, 0) * C(0, 0, 1.2), rgb(86, 190, 92)) end
	parte(p, "Waffle", V(26, 0.9, 8), c * C(26.5, 0.9, 0), rgb(232, 176, 104), nil, SOLIDO)
	for k = 0, 6 do parte(p, "Risco", V(0.6, 0.3, 8), c * C(15 + k * 3.8, 1.4, 0), rgb(196, 132, 70)) end
	for k = -1, 1 do parte(p, "Risco", V(26, 0.24, 0.6), c * C(26.5, 1.4, k * 2.6), rgb(196, 132, 70)) end
	for k = 1, 3 do -- rosquinhas boiando
		local g = c * A(0, k * 1.55 + 0.1, 0) * C(25, 0.9, 0) * A(0.06, 0, 0.05)
		for j = 1, 10 do
			local b = g * A(0, j * math.pi / 5, 0) * C(3, 0, 0)
			bola(p, "Rosquinha", 3, b, rgb(226, 160, 92))
			bola(p, "Cobertura", 2.8, b * C(0, 0.45, 0), DOCE[k])
		end
	end
	local g = c * C(0, 0, -58) -- casa de biscoito
	parte(p, "Casa", V(24, 13, 17), g * C(0, 6.5, 0), BISCOITO, M.SmoothPlastic, SOLIDO)
	for s = -1, 1, 2 do
		cunha(p, "Casa", V(1, 11, 8.5), g * C(s * 11.5, 18.5, -4.25), BISCOITO)
		cunha(p, "Casa", V(1, 11, 8.5), g * C(s * 11.5, 18.5, 4.25) * A(0, math.pi, 0), BISCOITO)
		for _, z in { -8.6, 8.6 } do disco(p, "Canto", 0.8, 13, g * C(s * 12.1, 6.5, z), GLACE) end
		parte(p, "Janela", V(4.4, 4.4, 0.6), g * C(s * 7.2, 7, 8.6), rgb(255, 224, 120), M.Neon)
		parte(p, "Grade", V(0.5, 4.6, 0.8), g * C(s * 7.2, 7, 8.6), GLACE)
		parte(p, "Grade", V(4.6, 0.5, 0.8), g * C(s * 7.2, 7, 8.6), GLACE)
		parte(p, "Parapeito", V(5.6, 0.8, 1.2), g * C(s * 7.2, 4.4, 8.8), CEREJA)
		bengala(p, g * C(s * 4, 0, 11.5) * A(0, if s == 1 then 0 else math.pi, 0), 1, CEREJA)
		for j = 0, 7 do bola(p, "Glace", 1.9 + j % 2 * 0.5, g * C(-12.3 + j * 3.5, 12.3 - j % 2 * 0.5, s * 10.3), GLACE) end -- pingos do beiral
	end
	telhado(p, "Telhado", 27, 13, 22.4, g * C(0, 11.8, 0), rgb(255, 150, 196), nil, { CastShadow = true })
	for j = 0, 5 do -- gomas no telhado
		for s = -1, 1, 2 do bola(p, "Goma", 1.9, g * C(-11 + j * 4.4, 18.2 + j % 2 * 2.4, s * (5.7 - j % 2 * 2.1)), DOCE[(j + s + 1) % 5 + 1]) end
		bola(p, "Goma", 2.4, g * C(-11 + j * 4.4, 25, 0), if j % 2 == 0 then CEREJA else GLACE)
	end
	parte(p, "Porta", V(4.6, 6.6, 0.7), g * C(0, 3.3, 8.7), CHOCO)
	disco(p, "Porta", 2.3, 0.7, g * C(0, 6.6, 8.7) * A(math.pi / 2, 0, 0), CHOCO)
	bola(p, "Macaneta", 0.8, g * C(1.5, 3.3, 9.2), rgb(255, 214, 90))
	disco(p, "Chamine", 1.6, 9, g * C(7, 23, -4), CEREJA)
	for j = 0, 2 do disco(p, "Chamine", 1.66, 1.4, g * C(7, 21 + j * 2.8, -4), GLACE) end
	local f = emissor(p, "Fumacinha", V(1, 1, 1), g * C(7, 28, -4), { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 3, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(3, 5), Color = ColorSequence.new(rgb(255, 206, 232)) })
	f.Size, f.Transparency = NumberSequence.new(2, 7), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	for _, a in { -0.62, -1.25, -1.9, -2.55, 2.9, 0.62 } do sorvete(p, c * A(0, a, 0) * C(51, 0, 0), 0.95, r) end
end
local function bolo(p, c, s, k) -- bolo de festa gigante
	local cor = DOCE[k % 5 + 1]
	for j = 0, 2 do
		disco(p, "Bolo", (30 - j * 8) * s, 17 * s, c * C(0, (8 + j * 17) * s, 0), if j % 2 == 0 then cor:Lerp(BRANCO, 0.25) else rgb(255, 238, 214))
		disco(p, "Creme", (31.4 - j * 8) * s, 4 * s, c * C(0, (15.4 + j * 17) * s, 0), GLACE)
	end
	for j = 1, 5 do
		local v = c * A(0, j * math.pi * 0.4, 0) * C(9 * s, 0, 0)
		disco(p, "Vela", 1.3 * s, 13 * s, v * C(0, 57 * s, 0), DOCE[j])
		elip(p, "Chama", V(3, 6, 3) * s, v * C(0, 66 * s, 0), rgb(255, 206, 90), M.Neon)
	end
end
paisagem[7] = function(p, cx, r, volta, centro)
	parte(p, "Glace", V(2040, 6, 2040), C(cx, -3.1, -110), T[7].chao, nil, { CanCollide = true })
	volta(12, 420, 640, function(c, k) disco(p, "Creme", r:NextNumber(26, 60), 0.4 + k * 0.03, c, if k % 2 == 0 then GLACE else rgb(255, 192, 220)) end)
	local function rio(k) -- rio de chocolate que da a volta no mundo
		local a = k * math.pi / 26
		return (centro * A(0, a, 0) * C(0, 0, 408 + math.sin(a * 5) * 26)).Position + V(0, 0.55, 0)
	end
	for k = 1, 52 do
		local a, b = rio(k), rio(k + 1)
		local cf = CFrame.lookAt((a + b) / 2, b)
		parte(p, "Beira", V(38, 0.9, (b - a).Magnitude + 9), cf * C(0, -0.1, 0), rgb(255, 236, 244))
		parte(p, "RioChocolate", V(29, 1.1, (b - a).Magnitude + 7), cf, CHOCO)
	end
	local caldas = { CHOCO, rgb(232, 60, 104), rgb(255, 186, 70), rgb(150, 92, 220) }
	volta(17, 700, 880, function(c, k) -- montanhas de sorvete com calda, a frente e -Z
		local raio = r:NextNumber(105, 168)
		local cor, calda = DOCE[k % 5 + 1]:Lerp(BRANCO, 0.22), caldas[k % 4 + 1]
		elip(p, "Sorvete", V(2 * raio, 1.9 * raio, 2 * raio), c * C(0, raio * 0.22, 0), cor)
		elip(p, "Sorvete", V(1.15 * raio, raio, 1.15 * raio), c * C(raio * (if k % 2 == 0 then 0.95 else -0.95), raio * 0.1, -raio * 0.25), DOCE[(k + 2) % 5 + 1]:Lerp(BRANCO, 0.3))
		elip(p, "Calda", V(1.6 * raio, 1.36 * raio, 1.6 * raio), c * C(0, raio * 0.52, 0), calda, nil, { Reflectance = 0.04 })
		for j = -1.5, 1.5 do -- calda escorrendo
			local d = r:NextNumber(0.55, 0.95)
			elip(p, "Pingo", V(0.27, d, 0.2) * raio, c * A(0, j * 0.52, 0) * C(0, raio * 0.62, -raio * 0.86) * A(0.42, 0, 0), calda)
		end
		if k % 3 == 0 then
			bola(p, "Cereja", raio * 0.36, c * C(0, raio * 1.32, 0), CEREJA)
		elseif k % 3 == 1 then
			pico(p, "Casquinha", c * C(raio * 0.1, raio * 1.02, 0) * A(0, 0.5, 0) * A(0.12, 0, -0.16), raio * 0.36, raio * 0.95, rgb(226, 166, 96), M.Sand)
		else
			for j = 0, 1 do vara(p, "Canudo", c, V(raio * (0.2 + j * 0.2), raio * 0.9, 0), V(raio * (0.42 + j * 0.3), raio * 1.75, 0), raio * 0.11, if j == 0 then BISCOITO else GLACE) end
		end
	end)
	volta(5, 540, 600, function(c, k) bolo(p, c, r:NextNumber(0.9, 1.35), k) end)
	volta(13, 460, 620, function(c) pirulito(p, c * A(0, math.pi / 2 + r:NextNumber(-0.5, 0.5), 0), r:NextNumber(30, 55), r:NextNumber(12, 19), sorteia(r, DOCE)) end)
	volta(24, 445, 600, function(c) planta[7](p, c * C(0, -0.1, 0), r) end)
end

-- TEMA 8: Vale dos Dinossauros --------------------------------------------
local OSSO, CASCA, PRETO = rgb(240, 230, 204), rgb(112, 82, 56), rgb(26, 24, 32)
local VERDES = { rgb(58, 128, 58), rgb(86, 158, 62), rgb(44, 108, 66), rgb(120, 176, 70) }
-- pescocudo olhando para +X; s = tamanho; longe = versao simples para o horizonte
local function pescocudo(p, c, s, cor, longe)
	local function P(x, y, z) return V(x, y, z) * s end
	local claro, pinta = cor:Lerp(rgb(250, 240, 200), 0.5), cor:Lerp(rgb(30, 40, 60), 0.35)
	elip(p, "Corpo", P(25, 13.5, 14), c * C(P(0, 9.6, 0)), cor, nil, { CastShadow = true, CanCollide = not longe })
	elip(p, "Barriga", P(20, 10, 12.4), c * C(P(0.4, 7.4, 0)), claro)
	for k = 0, 3 do
		local x, z = if k < 2 then 6.6 else -6.6, if k % 2 == 0 then 4.4 else -4.4
		disco(p, "Pata", 2.3 * s, 8 * s, c * C(P(x, 3.6, z)), cor)
		if not longe then for j = -1, 1 do bola(p, "Unha", 1.1 * s, c * C(P(x + 2.1, 0.5, z + j * 1.2)), claro) end end
	end
	corda(p, "Pescoco", c, { P(8, 11, 0), P(12.6, 16, 0), P(15, 22.4, 0), P(16.4, 29, 0), P(19, 34.6, 0) }, 7.6 * s, 4 * s, cor, nil, nil, true)
	corda(p, "Rabo", c, { P(-9.5, 10, 0), P(-15, 8.4, 1), P(-20, 5.4, 3), P(-25, 2.6, 6.4), P(-30, 1.6, 11) }, 7 * s, 1.6 * s, cor, nil, nil, true)
	elip(p, "Cabeca", P(8, 5.6, 5.6), c * C(P(20.6, 36, 0)), cor)
	elip(p, "Focinho", P(5.6, 3.8, 4.8), c * C(P(24, 35, 0)), claro)
	for z = -1, 1, 2 do
		bola(p, "Olho", 1.9 * s, c * C(P(21.4, 37.6, z * 2.2)), BRANCO)
		bola(p, "Olho", 1.1 * s, c * C(P(22, 37.8, z * 2.7)), PRETO)
		if not longe then bola(p, "Narina", 0.5 * s, c * C(P(26.3, 35.8, z * 1)), pinta) end
	end
	if longe then return end
	for k = 0, 6 do -- pintas nas costas
		local x = -8 + k * 2.7
		elip(p, "Pinta", P(2.8, 0.8, 2.4), c * C(P(x, 16.4 - x * x * 0.045, if k % 2 == 0 then 1.6 else -1.8)) * A((if k % 2 == 0 then 0.3 else -0.3), 0, -x * 0.07), pinta)
	end
end
local function ovoDino(p, c, s, cor, k)
	elip(p, "OvoDino", V(3.4, 4.6, 3.4) * s, c * C(0, 1.9 * s, 0) * A(0.12, k, 0.14), cor, nil, { CastShadow = true })
	for j = 0, 3 do elip(p, "Pinta", V(0.95, 1.05, 0.4) * s, c * C(0, 1.9 * s, 0) * A(0.12, k, 0.14) * A(0, j * 1.65, 0) * A((j % 2) * 0.5 - 0.2, 0, 0) * C(0, 0, 1.6 * s), cor:Lerp(rgb(60, 50, 90), 0.45)) end
end
local function ossada(p, c, s) -- costelas gigantes no chao, comprida em X
	corda(p, "Osso", c, { V(-15, 1, 0) * s, V(-9, 6, 0) * s, V(0, 8, 0) * s, V(9, 6.4, 0) * s, V(14, 4, 0) * s }, 1.5 * s, 1.3 * s, OSSO, nil, { CastShadow = true }, true)
	for k = 0, 5 do
		local x, h = -8 + k * 3.2, 6.6 + math.sin((k + 0.6) * 0.6) * 1.3
		for z = -1, 1, 2 do corda(p, "Costela", c, { V(x, h, 0) * s, V(x + 0.2, h - 0.8, z * 3.8) * s, V(x + 0.8, h * 0.45, z * 5.2) * s, V(x + 1.2, -0.3, z * 4) * s }, 0.85 * s, 0.55 * s, OSSO) end
	end
	local g = c * C(V(18, 3, 0) * s)
	elip(p, "Cranio", V(9, 6.4, 6.4) * s, g, OSSO, nil, { CastShadow = true })
	parte(p, "Focinho", V(7, 2.4, 4.4) * s, g * C(V(5.4, -0.4, 0) * s), OSSO)
	parte(p, "Mandibula", V(8.6, 1.1, 4) * s, g * C(V(4.4, -2.6, 0) * s) * A(0, 0, -0.14), OSSO)
	for z = -1, 1, 2 do
		bola(p, "Buraco", 2 * s, g * C(V(1.6, 0.9, z * 2.5) * s), PRETO)
		for j = 0, 2 do cunha(p, "Dente", V(0.7, 1.4, 0.8) * s, g * C(V(3.4 + j * 2, -2, z * 1.9) * s) * A(math.pi, 0, 0), BRANCO) end
	end
end
planta[8] = function(p, c, r)
	local q, v = r:NextNumber(), sorteia(r, VERDES)
	if q < 0.34 then -- samambaia-arvore
		local h = r:NextNumber(8, 14)
		corda(p, "Tronco", c, { V(0, -0.5, 0), V(0.5, h * 0.5, 0.2), V(0.2, h, 0.6) }, 2, 1.5, CASCA, M.Wood, SOLIDO)
		disco(p, "Anel", 1.15, 0.5, c * C(0.5, h * 0.5, 0.2), CASCA:Lerp(PRETO, 0.3), M.Wood)
		for k = 1, 7 do elip(p, "Folha", V(3, 0.6, 9.5), c * C(0.2, h, 0.6) * A(0, k * math.pi * 2 / 7, 0) * A(if k % 2 == 0 then 0.32 else 0.02, 0, 0) * C(0, 0, 4.2), if k % 2 == 0 then v else v:Lerp(rgb(170, 220, 90), 0.35)) end
		copa(p, "Broto", V(3.4, 2.6, 3.4), c * C(0.2, h + 0.4, 0.6), v:Lerp(rgb(170, 220, 90), 0.5), M.Grass, "Cidade_FolhasMiudas")
	elseif q < 0.58 then -- palmeira cica
		elip(p, "Tronco", V(5, 7, 5), c * C(0, 2, 0), CASCA, M.Wood, SOLIDO)
		for k = 0, 1 do disco(p, "Escama", 2.6 - k * 0.3, 0.6, c * C(0, 1.4 + k * 1.8, 0), CASCA:Lerp(rgb(190, 150, 90), 0.4), M.Wood) end
		for k = 1, 8 do cunha(p, "Folha", V(1.7, 0.7, 7.5), c * C(0, 5, 0) * A(0, k * math.pi / 4, 0) * A(-0.62, 0, 0) * C(0, 0, 3.7) * A(0, math.pi, 0), if k % 2 == 0 then v else v:Lerp(rgb(40, 90, 50), 0.3)) end
		elip(p, "Pinha", V(2, 3.6, 2), c * C(0, 6.4, 0), rgb(232, 150, 60))
	elseif q < 0.8 then -- moita larga com flores
		copa(p, "Moita", V(8, 5.4, 8), c * C(0, 2, 0), v, M.Grass, "Cidade_FolhasMiudas", { CastShadow = true })
		copa(p, "Moita", V(5.2, 4, 5.2), c * C(4, 1.4, 1.6), v:Lerp(rgb(150, 210, 90), 0.4), M.Grass, "Cidade_FolhasMiudas")
		for k = 1, 3 do bola(p, "Flor", 1.3, c * A(0, k * 2.1, 0) * C(2.8, 3.6, 0), if k == 2 then rgb(255, 214, 90) else rgb(240, 90, 110)) end
	else -- araucaria antiga
		local h = r:NextNumber(14, 19)
		vara(p, "Tronco", c, V(0, -0.5, 0), V(0, h, 0), 1.8, CASCA, M.Wood, SOLIDO)
		for k = 0, 2 do copa(p, "Copa", V(12 - k * 3, 3.4, 12 - k * 3), c * C(0, h * 0.6 + k * 3.2, 0) * A(0, k, 0), v:Lerp(rgb(120, 180, 90), k * 0.2), M.Grass, "Cidade_FolhasMiudas", { CastShadow = k == 0 }) end
	end
end
miudo[8] = function(p, c, r)
	local q = r:NextInteger(1, 4)
	if q == 1 then -- ninho com ovos
		disco(p, "Ninho", 3.2, 1, c * C(0, 0.4, 0), rgb(150, 112, 68), M.Grass)
		disco(p, "Ninho", 2.4, 1.1, c * C(0, 0.4, 0), rgb(92, 66, 44), M.Ground)
		for k = 0, 2 do elip(p, "OvoDino", V(1.7, 2.3, 1.7), c * A(0, k * 2.1, 0) * C(1.1, 1.5, 0) * A(0, 0, -0.2), ({ rgb(250, 238, 206), rgb(170, 220, 190), rgb(250, 196, 150) })[k + 1]) end
	elseif q == 2 then -- osso
		vara(p, "Osso", c, V(-2, 0.6, 0), V(2, 0.9, 0), 0.8, OSSO)
		for k = 0, 3 do bola(p, "Osso", 1.2, c * C(if k < 2 then -2.2 else 2.2, if k < 2 then 0.6 else 0.9, if k % 2 == 0 then 0.5 else -0.5), OSSO) end
	elseif q == 3 then -- pegada de tres dedos
		local cor = rgb(92, 112, 60)
		elip(p, "Pegada", V(4, 0.5, 4), c * C(0, 0.1, 0), cor, M.Ground)
		for k = -1, 1 do elip(p, "Pegada", V(1.4, 0.5, 3.4), c * A(0, k * 0.55, 0) * C(0, 0.1, 3), cor, M.Ground) end
	else -- pedra com musgo
		elip(p, "Pedra", V(4.4, 3.2, 3.6), c * C(0, 0.6, 0), rgb(130, 126, 118), M.Slate)
		copa(p, "Musgo", V(3.6, 1.6, 3), c * C(0, 1.9, 0), rgb(116, 170, 70), M.Grass, "Cidade_FolhasMiudas")
	end
end
ANEXO[8] = 24
atracao[8] = function(p, c) -- lagoa do pescocudo, ninhao de ovos e ossada
	disco(p, "Margem", 43, 0.5, c * C(0, 0.1, 0), rgb(142, 108, 72), M.Ground)
	disco(p, "Lagoa", 36, 0.56, c * C(0, 0.12, 0), rgb(62, 158, 170), nil, { Reflectance = 0.1 })
	disco(p, "Fundo", 27, 0.6, c * C(0, 0.12, 0), rgb(44, 132, 156), nil, { Reflectance = 0.1 })
	pescocudo(p, c * C(-4, -1.6, -3) * A(0, -0.35, 0), 1.05, rgb(96, 176, 132))
	pescocudo(p, c * C(12, -0.4, 15) * A(0, 0.5, 0), 0.42, rgb(134, 200, 128))
	for k = 1, 7 do -- vitorias-regias
		local g = c * A(0, k * 0.93 + 0.5, 0) * C(24 + k % 3 * 4, 0.45, 0)
		disco(p, "Vitoria", 2.4 + k % 3 * 0.7, 0.3, g, if k % 2 == 0 then rgb(90, 176, 84) else rgb(120, 196, 88))
		if k % 2 == 0 then elip(p, "Flor", V(2, 1.5, 2), g * C(0, 0.7, 0), rgb(255, 160, 200)) end
	end
	for k = 1, 9 do -- juncos e pedras na beira
		local g = c * A(0, k * 0.66 + 0.25, 0) * C(38.5, 0, 0)
		if k % 3 == 0 then
			elip(p, "Pedra", V(6, 4.4, 5), g * C(0, 0.6, 0), rgb(132, 128, 118), M.Slate, { CanCollide = true })
		else
			for j = -1, 1 do
				vara(p, "Junco", g, V(j * 1.2, 0, j % 2), V(j * 1.7, 6 + j % 2 * 1.6, j % 2), 0.4, rgb(96, 150, 66))
				elip(p, "Espiga", V(0.9, 2.4, 0.9), g * C(j * 1.7, 6.6 + j % 2 * 1.6, j % 2), rgb(122, 80, 48))
			end
		end
	end
	local g = c * C(0, 0, -58) -- ninhao
	disco(p, "Ninho", 15, 2, g * C(0, 0.8, 0), rgb(128, 94, 58), M.Grass, SOLIDO)
	for k = 1, 16 do vara(p, "Galho", g * A(0, k * math.pi / 8, 0), V(12.4 + k % 2, 1.6 + k % 3, -5), V(13.6 - k % 2, 2.8 - k % 2, 5), 1.7, if k % 2 == 0 then rgb(150, 112, 68) else rgb(116, 82, 52), M.Wood) end
	ovoDino(p, g * C(-4.6, 1, 2.4), 2, rgb(252, 240, 210), 0)
	ovoDino(p, g * C(4.8, 1, 2.6), 1.8, rgb(166, 220, 196), 1)
	ovoDino(p, g * C(0.4, 1, -4.6), 2.2, rgb(252, 194, 150), 2)
	local b = g * C(0.2, 2.2, 5.6) -- filhote saindo da casca
	elip(p, "Casca", V(5.6, 5, 5.6), b, rgb(250, 238, 206))
	elip(p, "Filhote", V(3.8, 3.8, 3.8), b * C(0, 3.6, 0), rgb(120, 200, 110))
	elip(p, "Focinho", V(2.6, 1.7, 2), b * C(0, 3.2, 1.8), rgb(196, 230, 150))
	for s = -1, 1, 2 do
		bola(p, "Olho", 1.1, b * C(s * 1.1, 4.5, 1.3), BRANCO)
		bola(p, "Olho", 0.65, b * C(s * 1.15, 4.6, 1.75), PRETO)
	end
	cunha(p, "Casca", V(3, 1.6, 3), b * C(0, 5.9, -0.2) * A(0.2, 0.5, 0), rgb(250, 238, 206))
	ossada(p, c * C(-4, 0, 52) * A(0, 0.08, 0), 1)
end
paisagem[8] = function(p, cx, r, volta, centro)
	parte(p, "Grama", V(2040, 6, 2040), C(cx, -3.1, -110), T[8].chao, M.Grass, { CanCollide = true })
	local colina = { rgb(70, 132, 62), rgb(92, 154, 70), rgb(56, 116, 70), rgb(110, 168, 78) }
	volta(17, 700, 890, function(c, k) -- morros de selva com paredoes de pedra
		local h, cor = r:NextNumber(120, 250), colina[k % 4 + 1]
		copa(p, "Morro", V(h * 1.7, h * 1.5, h * 1.5), c * C(0, h * 0.12, 0), cor, M.Grass, "Cidade_Colina")
		copa(p, "Morro", V(h * 1.2, h * 0.8, h), c * C(h * 0.9, 0, -30) * A(0, 1, 0), colina[(k + 1) % 4 + 1], M.Grass, "Cidade_Colina")
		if k % 2 == 0 then
			for j = 0, 1 do
				local a = h * (0.95 - j * 0.3)
				disco(p, "Paredao", a * 0.24, a, c * C(-h * (0.75 + j * 0.42), a / 2 - 4, -h * 0.35), rgb(150, 136, 118), M.Slate)
				copa(p, "Topo", V(a * 0.66, a * 0.34, a * 0.66), c * C(-h * (0.75 + j * 0.42), a - 4, -h * 0.35), colina[(k + j) % 4 + 1], M.Grass, "Cidade_Colina")
			end
		end
	end)
	local vul = C(cx - 300, 0, -930) -- vulcao no fundo
	pico(p, "Vulcao", vul * C(0, -3, 0) * A(0, 0.5, 0), 330, 350, rgb(104, 86, 84), M.Slate, rgb(74, 58, 62), M.Slate, 0.42)
	pico(p, "Boca", vul * C(0, 312, 0) * A(0, 0.5, 0), 37, 38, rgb(255, 110, 36), M.Neon)
	for face = 0, 1 do -- rios de lava colados nas duas faces viradas para o estadio
		local g = vul * A(0, 0.5 + face * math.pi / 2, 0)
		local function ponto(q)
			local y = 312 - q * 34
			return g * V(math.sin(q * 1.1 + face) * (4 + q * 5), y, 330 * 1.03 * (1 - y / 350) + 3)
		end
		for q = 0, 7 do
			local a, b = ponto(q), ponto(q + 1)
			local cf = CFrame.lookAt((a + b) / 2, b, g:VectorToWorldSpace(V(0, 330, 350).Unit))
			parte(p, "Lava", V(15 + q * 4, 5, (b - a).Magnitude + 6), cf, rgb(255, 104, 32), M.Neon)
			parte(p, "LavaQuente", V(5 + q * 1.4, 6, (b - a).Magnitude + 6), cf, rgb(255, 190, 70), M.Neon)
		end
	end
	local f = emissor(p, "Fumaca", V(30, 1, 30), vul * C(0, 345, 0), { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 4, Lifetime = NumberRange.new(9, 13), Speed = NumberRange.new(14, 22), Color = ColorSequence.new(rgb(150, 130, 130), rgb(210, 205, 205)) })
	f.Size, f.Transparency = NumberSequence.new(10, 10), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	pescocudo(p, centro * A(0, -0.62, 0) * C(0, 0, -480) * A(0, 0.4, 0), 2.6, rgb(120, 150, 196), true)
	pescocudo(p, centro * A(0, 0.72, 0) * C(0, 0, -500) * A(0, 2.6, 0), 3, rgb(206, 140, 96), true)
	pescocudo(p, centro * A(0, 2.1, 0) * C(0, 0, -460) * A(0, 1.2, 0), 2.2, rgb(150, 170, 90), true)
	ossada(p, centro * A(0, -1.45, 0) * C(0, 0, -430) * A(0, 1.1, 0), 2.4)
	for k = 1, 5 do -- pterossauros parados no ceu
		local s = r:NextNumber(1.3, 2.2)
		local g = centro * A(0, k * 1.26, 0) * C(0, r:NextNumber(130, 210), -r:NextNumber(330, 500)) * A(0, r:NextNumber(0, 6), 0.15)
		local cor = if k % 2 == 0 then rgb(200, 120, 84) else rgb(140, 116, 170)
		elip(p, "Ptero", V(5, 5, 13) * s, g, cor)
		for z = -1, 1, 2 do cunha(p, "Asa", V(0.8, 8, 20) * s, g * C(V(z * 11, 1.6, 1) * s) * A(0, -z * math.pi / 2, 0) * A(0, 0, math.pi / 2 + z * 0) * A(0.12, 0, 0), cor:Lerp(BRANCO, 0.2)) end
		cunha(p, "Bico", V(2, 2.6, 8) * s, g * C(V(0, 1.6, -9.4) * s), rgb(250, 206, 110))
		cunha(p, "Crista", V(1.2, 2.6, 6) * s, g * C(V(0, 3.4, -3.6) * s) * A(0.3, math.pi, 0), rgb(240, 90, 80))
	end
	volta(7, 420, 560, function(c, k) -- lagoinhas
		local a = r:NextNumber(20, 42)
		disco(p, "Beira", a + 5, 0.4 + k * 0.02, c, rgb(142, 108, 72), M.Ground)
		disco(p, "Lagoinha", a, 0.7 + k * 0.02, c, rgb(62, 158, 170), nil, { Reflectance = 0.1 })
	end)
	volta(26, 400, 640, function(c, k) -- mata grande
		local s, cor = r:NextNumber(22, 44), sorteia(r, VERDES)
		vara(p, "Tronco", c, V(0, -1, 0), V(0, s, 0), s * 0.13, CASCA, M.Wood)
		copa(p, "Copa", V(s * 0.95, s * 0.55, s * 0.95), c * C(0, s, 0), cor, M.Grass, "Cidade_Folhas")
		copa(p, "Copa", V(s * 0.6, s * 0.4, s * 0.6), c * C(s * 0.16, s * 1.3, 0), cor:Lerp(rgb(160, 210, 90), 0.3), M.Grass, "Cidade_Folhas")
	end)
	volta(16, 370, 480, function(c) planta[8](p, c * C(0, -0.1, 0), r) end)
end

-- fim dos temas novos

-- de = mundo onde fica; para = mundo aonde leva
function B.portal(pai, de, para)
	local s = if para > de then 1 else -1
	local cor = Areas.Areas[para].cor
	local c = C(Areas.portal(de, s) + V(0, 11.5, 0))
	local m = modelo(pai, if s == 1 then "PortalIda" else "PortalVolta", Enum.ModelStreamingMode.Atomic)
	for k = 1, 28 do
		local g = c * A(k * math.pi / 14, 0, 0) * C(0, 11.2, 0)
		if k % 2 == 0 then
			parte(m, "Aro", V(3.2, 2.6, 2.8), g, cor, M.Neon)
		else
			parte(m, "Aro", V(4, 3.2, 2.8), g, T[para].muro[1]:Lerp(rgb(30, 24, 60), 0.35), M.SmoothPlastic, { CastShadow = true })
		end
	end
	local function lente(nome, raio, esp, x, cor2, mat, tr)
		local p = parte(m, nome, V(esp, raio * 2, raio * 2), c * C(x, 0, 0), cor2, mat, { Transparency = tr })
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local disco1 = lente("Vortice", 10, 0.5, 0, cor, M.Neon, 0.25)
	lente("VorticeMeio", 6.8, 0.7, 0, cor:Lerp(rgb(255, 255, 255), 0.45), M.Neon, 0.3)
	lente("VorticeCentro", 3.4, 0.9, 0, rgb(255, 255, 255), M.Neon, 0.15)
	local luz = Instance.new("PointLight")
	luz.Color, luz.Range, luz.Brightness, luz.Parent = cor, 34, 2, disco1
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Lifetime = "rbxasset://textures/particles/sparkles_main.dds", 26, NumberRange.new(1.2, 2.2)
	e.Color, e.Size, e.LightEmission = ColorSequence.new(rgb(255, 255, 255), cor), NumberSequence.new(1.3, 0), 0.8
	e.Speed, e.SpreadAngle, e.EmissionDirection = NumberRange.new(2, 7), Vector2.new(40, 40), if s == 1 then Enum.NormalId.Left else Enum.NormalId.Right
	e.Parent = parte(m, "Brilhos", V(0.4, 16, 16), c, cor, nil, { Transparency = 1 })
	for _, z in { -1, 1 } do
		parte(m, "Pilar", V(3.4, 34, 3.4), c * C(0, 5.5, z * 15), T[para].muro[2], T[para].mmat, SOLIDO)
		elip(m, "Globo", V(4.6, 4.6, 4.6), c * C(0, 24.4, z * 15), cor, M.Neon)
	end
	disco(m, "Tapete", 17, 0.44, C(c.X, 0.18, c.Z), cor:Lerp(rgb(255, 255, 255), 0.25))
	disco(m, "Tapete", 15, 0.5, C(c.X, 0.18, c.Z), T[para].caminho, T[para].cmat)
	return m, c, cor, s
end

function B.mundo(i)
	local campo = mapa["Campo" .. i]
	local velho = campo:FindFirstChild("Mundo")
	if velho then velho:Destroy() end
	local pasta = Instance.new("Folder")
	pasta.Name = "Mundo"
	local t, r = T[i], Random.new(700 + i)
	local cx = Areas.localChute(i).X
	local cz, fundo = (B.FUNDO + B.FRENTE) / 2, B.FRENTE - B.FUNDO

	-- o que nunca pode faltar no aparelho do jogador: piso e paredes invisiveis
	local piso = modelo(pasta, "Piso", Enum.ModelStreamingMode.Persistent)
	parte(piso, "Base", V(B.LADO * 2 + 10, 4, fundo + 10), C(cx, -1.96, cz), t.chao, t.mat, { CanCollide = true })
	for _, w in { { V(B.LADO * 2, 90, 2), C(cx, 45, B.FRENTE - 1) }, { V(B.LADO * 2, 90, 2), C(cx, 45, B.FUNDO) }, { V(2, 90, fundo), C(cx - B.LADO - 1, 45, cz) }, { V(2, 90, fundo), C(cx + B.LADO + 1, 45, cz) } } do
		parte(piso, "ParedeInvisivel", w[1], w[2], rgb(255, 255, 255), nil, { CanCollide = true, Transparency = 1, CanQuery = false })
	end

	local cerca = modelo(pasta, "Cerca")
	local function muro(tam, cf, k)
		local h = r:NextNumber(6.2, 10)
		parte(cerca, "Muro", V(tam.X, h, tam.Z), cf * C(0, h / 2, 0), t.muro[k % 2 + 1], t.mmat, SOLIDO)
	end
	for _, s in { -1, 1 } do
		for k = 0, 9 do muro(V(20, 0, 4.5), C(cx + s * (110 + k * 20), 0, 54.5), k) end
		for k = 0, 16 do muro(V(4.5 + k % 2 * 0.5, 0, 19.8), C(cx + s * (B.LADO + 2), 0, 45 - k * 19.5), k) end
		for k = 0, 9 do muro(V(20, 0, 4.5), C(cx + s * (110 + k * 20), 0, B.FUNDO - 2), k) end
	end

	-- parques: avenida ate os portais, trilha, atracao, quadra e plantas
	local parque = modelo(pasta, "Parques")
	for _, s in { -1, 1 } do
		local temPortal = if s == 1 then i < #Areas.Areas else i > 1
		local ate = if temPortal then Areas.PortalX else 140
		local desvio = if temPortal then Areas.RuaZ - Areas.PortalZ else 0 -- o caminho vai em diagonal ate o portal
		parte(parque, "Caminho", V(ate - 98, 0.3, 15), C(cx + s * (100 + ate) / 2, 0.1, Areas.RuaZ - desvio / 2) * A(0, s * math.atan2(desvio, ate - 100), 0), t.caminho, t.cmat)
		parte(parque, "Caminho", V(12, 0.28, 270), C(cx + s * 126, 0.1, -104), t.caminho, t.cmat)
		parte(parque, "Caminho", V(40, 0.26, 12), C(cx + s * 146, 0.1, -110), t.caminho, t.cmat)
	end
	local lago, campinho = C(cx - 212, 0, -110), C(cx + 212, 0, -110)
	atracao[i](parque, lago)
	quadra(parque, campinho, t, Areas.Areas[i].cor)
	local postos = {}
	local function livre(x, z, folga)
		local dx = math.abs(x)
		if dx < 104 + folga or dx > B.LADO - 5 or z < B.FUNDO + 8 or z > 44 then return false end
		if math.abs(dx - 126) < 6 + folga or dx < 170 and math.abs(z + 110) < 6 + folga then return false end
		if z > 4 and dx < Areas.PortalX + 24 then return false end
		if x < 0 and (V(x + 212, 0, z + 110)).Magnitude < 60 + folga then return false end
		if ANEXO[i] and x < 0 and (V(x + 212, 0, z + 168)).Magnitude < ANEXO[i] + folga then return false end
		if x > 0 and math.abs(x - 212) < 32 + folga and math.abs(z + 110) < 54 + folga then return false end
		for _, q in postos do if (q.p - V(x, 0, z)).Magnitude < q.f + folga then return false end end
		return true
	end
	local function espalhar(n, folga, f)
		for _, s in { -1, 1 } do
			local feitos, tentativas = 0, 0
			while feitos < n and tentativas < 900 do
				tentativas += 1
				local x, z = s * r:NextNumber(108, B.LADO - 6), r:NextNumber(B.FUNDO + 9, 44)
				if livre(x, z, folga) then
					feitos += 1
					table.insert(postos, { p = V(x, 0, z), f = folga })
					f(parque, C(cx + x, 0, z) * A(0, r:NextNumber(0, 6.28), 0), r)
				end
			end
		end
	end
	espalhar(26, 6.5, planta[i])
	espalhar(22, 3, miudo[i])
	-- postes ao longo da trilha
	for _, s in { -1, 1 } do
		for k = 0, 4 do
			local g = C(cx + s * 135, 0, 8 - k * 62)
			parte(parque, "Poste", V(0.8, 12, 0.8), g * C(0, 6, 0), t.muro[1]:Lerp(rgb(20, 16, 44), 0.45), nil, SOLIDO)
			local b = elip(parque, "Lampada", V(2.8, 2.8, 2.8), g * C(0, 12.8, 0), Areas.Areas[i].cor:Lerp(rgb(255, 250, 225), 0.6), M.Neon)
			if i >= 4 then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Parent = b.Color, 38, 1.3, b
			end
		end
	end
	redor(i, pasta, cx, r)
	if i > 1 then
		local m, c = B.portal(pasta, i, i - 1)
		local ant = Areas.Areas[i - 1]
		local placa = parte(m, "Letreiro", V(3, 9, 28), c * C(0, 17, 0), rgb(26, 40, 84), nil, { CastShadow = true })
		letreiro(placa, i, Enum.NormalId.Right, { { "VOLTAR", rgb(255, 255, 255) }, { ant.icone .. " " .. string.upper(ant.nome), ant.cor } })
	end
	-- mesma cor e textura das pecas que ja existiam no campo
	local iguais = { Muro = campo:FindFirstChild("Muro"), Base = campo:FindFirstChild("Chao"), Caminho = campo:FindFirstChild("Avenida") }
	for _, p in pasta:GetDescendants() do
		local q = p:IsA("BasePart") and iguais[p.Name]
		if q then
			p.Material, p.MaterialVariant = q.Material, q.MaterialVariant
			if p.Name ~= "Muro" then p.Color = q.Color end
		end
	end
	if i < #Areas.Areas then -- portal de ida: usa a placa, o cadeado e o ponto de compra que ja existiam
		local _, c = B.portal(pasta, i, i + 1)
		local prox = Areas.Areas[i + 1]
		campo.Portico.CFrame, campo.Portico.Size, campo.Portico.CanCollide = c * C(0, 17, 0), V(3, 9, 28), false
		campo.Cadeado.CFrame = C(c.X - 2, 11, c.Z)
		campo.CadeadoArco.CFrame = C(c.X - 1.8, 13, c.Z) * campo.CadeadoArco.CFrame.Rotation
		campo.PontoCompra.CFrame = C(c.X - 7, 4, c.Z)
		local bar = campo.Barreira
		bar.Shape, bar.Size, bar.CFrame = Enum.PartType.Cylinder, V(0.8, 20.4, 20.4), c * C(-0.7, 0, 0)
		bar.Color, bar.Material, bar.Transparency, bar.CanCollide = rgb(26, 20, 58), M.SmoothPlastic, 0.25, true
		letreiro(campo.Portico, i, Enum.NormalId.Left, { { prox.icone .. " " .. string.upper(prox.nome), rgb(255, 255, 255) }, { Areas.curto(prox.preco) .. " MOEDAS", rgb(255, 214, 80) } })
	end
	pasta.Parent = campo
	return #pasta:GetDescendants()
end
function B.tudo()
	for i = 1, #Areas.Areas do
		B.mundo(i)
		task.wait()
	end
end
B.letreiro, B.modelo, B.parte = letreiro, modelo, parte
return B
