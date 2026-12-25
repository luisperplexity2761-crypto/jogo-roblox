-- Monta um craque no formato do boneco classico do Roblox a partir da receita `visual` do Elenco.
-- O pivo ("Raiz") fica nos pes, olhando para -Z. Os membros giram com Boneco.mexer + Boneco.posar.
local Boneco = {}

local function img(n)
	return "rbxassetid://" .. n
end
local ROSTOS = {
	sorriso = img("97276286775183"), leve = img("97313869910436"), serio = img("93801589601576"), canto = img("113551526877448"),
	bravo = img("75017485708343"), grito = img("126763809816547"), dentes = img("77199561962576"), feliz = img("106116550499289"),
}
local SOBRANCELHAS = { fina = img("119510370156886"), normal = img("84415104100338"), grossa = img("132284325518920"), brava = img("108388878647870") }
local BARBAS = {
	cheia = img("70417678637046"), rala = img("91355107839994"), bigode = img("124854006333142"), fino = img("105231585376728"),
	cavanhaque = img("125290728081970"), queixo = img("119890373452609"), contorno = img("117845776710737"),
}
local ESTAMPAS = {
	listras = img("112505160568393"), faixas = img("89714408692261"), diagonal = img("98925111673643"), metade = img("105583870065031"),
	meio = img("105907070629654"), peito = img("83662042064019"), xadrez = img("88554726211529"), gola = img("103129328204818"),
}
local PELES = {
	Color3.fromRGB(255, 219, 188), Color3.fromRGB(243, 196, 158), Color3.fromRGB(222, 170, 126), Color3.fromRGB(190, 134, 92),
	Color3.fromRGB(150, 98, 64), Color3.fromRGB(112, 70, 46), Color3.fromRGB(80, 50, 36),
}
local CABELOS = {
	preto = Color3.fromRGB(28, 24, 28), castanho = Color3.fromRGB(78, 48, 30), claro = Color3.fromRGB(140, 94, 52), loiro = Color3.fromRGB(235, 190, 95),
	platinado = Color3.fromRGB(250, 238, 200), ruivo = Color3.fromRGB(205, 92, 38), grisalho = Color3.fromRGB(150, 150, 158), branco = Color3.fromRGB(235, 235, 240),
	rosa = Color3.fromRGB(255, 120, 190), verde = Color3.fromRGB(70, 220, 110), vermelho = Color3.fromRGB(230, 45, 55), azul = Color3.fromRGB(60, 130, 255),
}

-- escala do desenho (5,2 studs de altura) para os 4,4 studs combinados com o resto do jogo
local BASE = 4.4 / 5.2
local JUNTAS = {
	tronco = Vector3.new(0, 2, 0), cabeca = Vector3.new(0, 4, 0), bracoE = Vector3.new(-1.5, 3.7, 0), bracoD = Vector3.new(1.5, 3.7, 0),
	pernaE = Vector3.new(-0.5, 2, 0), pernaD = Vector3.new(0.5, 2, 0),
}
local CABECA_Y = 4.52
local CABECAO = 1.24 -- cabeca maior, para o rosto aparecer de longe
local dados = {} -- modelo -> pecas e pose; limpo quando o modelo e destruido

local function v3(x, y, z)
	return Vector3.new(x, y, z)
end

function Boneco.criar(c, escala)
	local v = c.visual
	local tam = BASE * (v.t or 1)
	local larg = v.l or 1
	local pele = PELES[v.p or 3]
	local cabelo = CABELOS[v.cc or "preto"] or v.cc
	local corBarba = if v.bc then CABELOS[v.bc] else cabelo
	local camisa, detalhe, calcao, meia = v.u[1], v.u[2], v.u[3] or v.u[2], v.u[4] or v.u[1]
	local m = Instance.new("Model")
	m.Name = c.id
	m:SetAttribute("Boneco", true)
	local pecas = {}

	local function por(grupo, p, tamanho, cf, cor)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		if cor then
			p.Color = cor
		end
		-- larguras diferentes engordam so o corpo, nunca a cabeca
		if grupo ~= "cabeca" and larg ~= 1 then
			tamanho = tamanho * v3(larg, 1, larg)
			cf = CFrame.new(cf.X * larg, cf.Y, cf.Z * larg) * cf.Rotation
		end
		if grupo == "cabeca" then
			local base = v3(0, 3.93, 0)
			tamanho *= CABECAO
			cf = CFrame.new(base + (cf.Position - base) * CABECAO) * cf.Rotation
		end
		p.Size = tamanho * tam
		p.CFrame = CFrame.new(cf.Position * tam) * cf.Rotation
		p.Parent = m
		table.insert(pecas, { p = p, grupo = grupo, tamanho = p.Size, cf = cf, rot = cf.Rotation })
		return p
	end
	local function bloco(grupo, tamanho, cf, cor, forma)
		local p = Instance.new("Part")
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if forma then
			p.Shape = forma
		end
		p.CastShadow = tamanho.X * tamanho.Y > 0.8
		return por(grupo, p, tamanho, cf, cor)
	end
	-- pecas da cabeca usam medidas a partir do centro dela
	local function naCabeca(tamanho, cf, cor, forma)
		return bloco("cabeca", tamanho, CFrame.new(0, CABECA_Y, 0) * cf, cor, forma)
	end
	-- pedaco com a forma arredondada da cabeca classica
	local function redondo(altura, largura, cf, cor)
		local p = naCabeca(v3(2, altura / 1.25, 1), cf, cor)
		local malha = Instance.new("SpecialMesh")
		malha.MeshType = Enum.MeshType.Head
		malha.Scale = v3(largura, 1.25, largura)
		malha.Parent = p
		return p
	end
	local function decalque(p, textura, face, cor, z)
		local d = Instance.new("Decal")
		d.Texture, d.Face, d.ZIndex = textura, face, z or 1
		if cor then
			d.Color3 = cor
		end
		d.Parent = p
	end

	local raiz = Instance.new("Part")
	raiz.Name, raiz.Size, raiz.Transparency = "Raiz", v3(0.2, 0.2, 0.2), 1
	raiz.Anchored, raiz.CanCollide, raiz.CanQuery, raiz.CanTouch = true, false, false, false
	raiz.CFrame = CFrame.new()
	raiz.Parent = m
	m.PrimaryPart = raiz

	-- corpo ------------------------------------------------------------
	local tronco = bloco("tronco", v3(2, 2, 1), CFrame.new(0, 3, 0), camisa)
	tronco.Name = "Tronco"
	if v.u.e then
		for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
			decalque(tronco, ESTAMPAS[v.u.e], f, detalhe)
		end
	end
	if v.u.e ~= "gola" then
		bloco("tronco", v3(0.9, 0.12, 1.04), CFrame.new(0, 3.95, 0), detalhe)
	end
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 1
	g.MaxDistance = 60
	local n = Instance.new("TextLabel")
	n.BackgroundTransparency, n.TextScaled, n.Text = 1, true, c.numero
	n.Position, n.Size = UDim2.fromScale(0.1, 0.16), UDim2.fromScale(0.8, 0.68)
	n.FontFace, n.TextColor3 = Font.fromEnum(Enum.Font.LuckiestGuy), v.u.n or (if v.u.e and v.u.e ~= "gola" then Color3.new(1, 1, 1) else detalhe)
	local traco = Instance.new("UIStroke")
	traco.Thickness, traco.Color = 2, camisa:Lerp(Color3.new(), 0.6)
	traco.Parent = n
	n.Parent = g
	g.Parent = tronco

	local acess = {}
	for _, a in v.a or {} do
		acess[a] = true
	end
	for lado, s in { E = -1, D = 1 } do
		local braco, perna = "braco" .. lado, "perna" .. lado
		local manga = if acess.mangalonga then 1.75 else 0.95
		bloco(braco, v3(1, manga, 1), CFrame.new(s * 1.5, 4 - manga / 2, 0), v.u.m or camisa)
		bloco(braco, v3(0.96, 2 - manga, 0.96), CFrame.new(s * 1.5, 2 + (2 - manga) / 2, 0), pele)
		bloco(braco, v3(1.03, 0.12, 1.03), CFrame.new(s * 1.5, 4 - manga, 0), detalhe)
		if acess.luvas then
			bloco(braco, v3(1.14, 0.62, 1.14), CFrame.new(s * 1.5, 2.28, 0), v.luva or Color3.fromRGB(245, 245, 250))
			bloco(braco, v3(1.18, 0.12, 1.18), CFrame.new(s * 1.5, 2.6, 0), detalhe)
		end
		if acess.tatuagem and s == 1 or acess.tatuagens then
			bloco(braco, v3(0.99, 0.2, 0.99), CFrame.new(s * 1.5, 2.75, 0), pele:Lerp(Color3.fromRGB(30, 50, 70), 0.55))
			bloco(braco, v3(0.99, 0.1, 0.99), CFrame.new(s * 1.5, 2.45, 0), pele:Lerp(Color3.fromRGB(30, 50, 70), 0.55))
		end
		bloco(perna, v3(1.02, 0.95, 1.04), CFrame.new(s * 0.5, 1.53, 0), calcao)
		bloco(perna, v3(0.94, 0.4, 0.94), CFrame.new(s * 0.5, 0.9, 0), pele)
		bloco(perna, v3(0.98, 0.5, 0.98), CFrame.new(s * 0.5, 0.52, 0), meia)
		bloco(perna, v3(1.02, 0.3, 1.24), CFrame.new(s * 0.5, 0.15, -0.1), v.ch or Color3.fromRGB(28, 28, 38))
	end
	if acess.capitao then
		bloco("bracoE", v3(1.08, 0.3, 1.08), CFrame.new(-1.5, 3.4, 0), Color3.fromRGB(255, 225, 60))
	end

	-- cabeca -------------------------------------------------------------
	local cabeca = redondo(1.25, 1.25, CFrame.new(), pele)
	cabeca.Name = "Cabeca"
	local frente = Enum.NormalId.Front
	if v.b and v.b ~= "longa" then
		decalque(cabeca, BARBAS[v.b], frente, corBarba, 1)
	elseif v.b == "longa" then
		decalque(cabeca, BARBAS.cheia, frente, corBarba, 1)
		naCabeca(v3(0.72, 0.42, 0.34), CFrame.new(0, -0.68, -0.42), corBarba)
		naCabeca(v3(0.42, 0.24, 0.26), CFrame.new(0, -0.95, -0.42), corBarba)
	end
	decalque(cabeca, ROSTOS[v.r or "leve"], frente, nil, 2)
	decalque(cabeca, SOBRANCELHAS[v.s or "normal"], frente, if v.c == "careca" and not v.b then CABELOS.castanho else (if v.sc then CABELOS[v.sc] else corBarba), 3)
	for _, s in { -1, 1 } do
		naCabeca(v3(0.12, 0.26, 0.2), CFrame.new(s * 0.63, 0.05, 0.05), pele)
	end

	local function capa(altura, folga)
		redondo(altura, 1.25 + folga, CFrame.new(0, 0.625 + folga * 0.45 - altura / 2, 0.03), cabelo)
	end
	local bola = Enum.PartType.Ball
	local estilo = v.c or "careca"
	local pronto = script.Parent.Cabelos:FindFirstChild(({ samurai = "liso", rabinho = "liso", topete = "charme" })[estilo] or estilo)
	if pronto then
		local h = pronto:Clone()
		h.Name = "Cabelo"
		por("cabeca", h, pronto.Size, CFrame.new(0, CABECA_Y, 0) * pronto:GetAttribute("Encaixe"), cabelo)
		if estilo ~= "rabo" and estilo ~= "coque" then
			redondo(0.4, 1.22, CFrame.new(0, 0.475, 0.11), cabelo) -- por baixo, para a careca nao aparecer
		end
		if estilo == "samurai" then
			naCabeca(v3(0.5, 0.5, 0.5), CFrame.new(0, 0.62, 0.52), cabelo, bola)
			naCabeca(v3(0.3, 0.1, 0.3), CFrame.new(0, 0.5, 0.42), detalhe)
		elseif estilo == "rabinho" then
			naCabeca(v3(0.3, 0.75, 0.22), CFrame.new(0, -0.35, 0.75) * CFrame.Angles(0.15, 0, 0), cabelo)
			naCabeca(v3(0.34, 0.12, 0.26), CFrame.new(0, 0.02, 0.72), detalhe)
		end
	elseif estilo == "maquina" then
		capa(0.42, 0.05)
	elseif estilo == "moicano" then
		capa(0.4, 0.03)
		for i = 0, 5 do
			local a = i / 5
			naCabeca(v3(0.3, 0.42 - math.abs(a - 0.35) * 0.25, 0.3), CFrame.new(0, 0.78 - a * a * 0.5, -0.5 + a * 1.12) * CFrame.Angles(a * 1.1 - 0.35, 0, 0), cabelo)
		end
	elseif estilo == "afrao" then
		naCabeca(v3(1.75, 1.75, 1.75), CFrame.new(0, 0.62, 0.28), cabelo, bola)
		naCabeca(v3(1.2, 1.2, 1.2), CFrame.new(0, 0.05, 0.42), cabelo, bola)
		for _, s in { -1, 1 } do
			naCabeca(v3(1.05, 1.05, 1.05), CFrame.new(s * 0.58, 0.35, 0.16), cabelo, bola)
		end
	elseif estilo == "cachinhos" then
		capa(0.42, 0.05)
		for i, q in { { -0.42, 0.62, -0.34 }, { 0, 0.72, -0.42 }, { 0.42, 0.62, -0.34 }, { -0.5, 0.6, 0.1 }, { 0, 0.82, 0.02 }, { 0.5, 0.6, 0.1 }, { -0.36, 0.6, 0.46 }, { 0.36, 0.6, 0.46 }, { 0, 0.62, 0.5 } } do
			local d = 0.5 + (i % 3) * 0.06
			naCabeca(v3(d, d, d), CFrame.new(q[1], q[2], q[3]), cabelo, bola)
		end
	elseif estilo == "dreadlongo" then
		capa(0.5, 0.08)
		for i = 0, 10 do
			local a = math.rad(-20 + i * 22)
			naCabeca(v3(0.19, 1.15 - (i % 2) * 0.18, 0.19), CFrame.new(math.cos(a) * 0.66, -0.12, math.sin(a) * 0.62 + 0.08) * CFrame.Angles(math.sin(a) * 0.12, 0, math.cos(a) * 0.14), cabelo)
		end
	elseif estilo == "trancinhas" then
		capa(0.42, 0.03)
		for i = -2, 2 do
			naCabeca(v3(0.12, 0.1, 1.05), CFrame.new(i * 0.21, 0.66 - math.abs(i) * 0.04, 0.05), cabelo)
			naCabeca(v3(0.13, 0.5, 0.13), CFrame.new(i * 0.21, 0.12, 0.66) * CFrame.Angles(0.12, 0, 0), cabelo)
		end
	elseif estilo == "coroinha" then -- careca em cima, cabelo dos lados
		for _, s in { -1, 1 } do
			naCabeca(v3(0.12, 0.42, 0.75), CFrame.new(s * 0.62, 0.12, 0.2), cabelo)
		end
		naCabeca(v3(0.95, 0.42, 0.14), CFrame.new(0, 0.12, 0.6), cabelo)
	elseif estilo == "fenomeno" then -- so o tufo na testa
		naCabeca(v3(0.62, 0.16, 0.42), CFrame.new(0, 0.56, -0.32) * CFrame.Angles(-0.2, 0, 0), cabelo)
		naCabeca(v3(0.4, 0.14, 0.2), CFrame.new(0, 0.47, -0.52) * CFrame.Angles(-0.8, 0, 0), cabelo)
	end

	if acess.faixa then
		redondo(0.2, 1.33, CFrame.new(0, 0.34, 0), v.faixa or detalhe)
	end
	if acess.oculos then
		for _, s in { -1, 1 } do
			naCabeca(v3(0.42, 0.3, 0.1), CFrame.new(s * 0.26, 0.13, -0.62), Color3.fromRGB(25, 25, 32))
			naCabeca(v3(0.32, 0.2, 0.1), CFrame.new(s * 0.26, 0.13, -0.64), v.lente or Color3.fromRGB(255, 150, 40))
		end
		redondo(0.1, 1.31, CFrame.new(0, 0.13, 0.05), Color3.fromRGB(25, 25, 32))
	end
	if acess.mascara then
		naCabeca(v3(1.06, 0.36, 0.12), CFrame.new(0, 0.2, -0.6), Color3.fromRGB(26, 26, 32))
		for _, s in { -1, 1 } do
			naCabeca(v3(0.24, 0.15, 0.1), CFrame.new(s * 0.24, 0.15, -0.63), Color3.new(1, 1, 1))
			naCabeca(v3(0.09, 0.13, 0.1), CFrame.new(s * 0.24, 0.15, -0.645), Color3.fromRGB(20, 20, 26))
			naCabeca(v3(0.12, 0.3, 0.7), CFrame.new(s * 0.62, 0.2, -0.28), Color3.fromRGB(26, 26, 32))
		end
	end
	if acess.capacete then
		redondo(0.62, 1.4, CFrame.new(0, 0.46, 0.04), Color3.fromRGB(30, 30, 40))
		for _, s in { -1, 1 } do
			naCabeca(v3(0.14, 0.62, 0.36), CFrame.new(s * 0.68, -0.05, 0.05), Color3.fromRGB(30, 30, 40))
		end
	end
	if acess.coroa then
		local ouro = Color3.fromRGB(255, 205, 60)
		redondo(0.24, 1.2, CFrame.new(0, 0.86, 0.03), ouro)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			naCabeca(v3(0.17, 0.3, 0.17), CFrame.new(math.sin(a) * 0.48, 1.06, math.cos(a) * 0.48 + 0.03) * CFrame.Angles(0, a, 0), ouro)
		end
	end

	-- cada peca guarda a posicao em relacao a sua junta, ja em studs
	for _, q in pecas do
		local j = JUNTAS[q.grupo]
		if q.grupo ~= "cabeca" then
			j *= v3(larg, 1, larg)
		end
		q.rel = (q.cf.Position - j) * tam
		q.cf = nil
	end
	local juntas = {}
	for nome, j in JUNTAS do
		juntas[nome] = j * v3(larg, 1, larg) * tam
	end
	dados[m] = { pecas = pecas, juntas = juntas, pose = {}, partes = {}, cfs = {} }
	for i, q in pecas do
		dados[m].partes[i] = q.p
	end
	m.Destroying:Connect(function()
		dados[m] = nil
	end)
	if escala ~= 1 then
		m:ScaleTo(escala)
	end
	return m
end

-- Giro de cada membro em volta da junta; o que faltar volta ao repouso.
function Boneco.mexer(m, pose)
	local d = dados[m]
	if d then
		d.pose = pose or {}
	end
end

-- Coloca os pes em cf, esticando ou achatando. Devolve false se o modelo nao for um boneco.
function Boneco.posar(m, cf, largura, altura)
	local d = dados[m]
	if not d then
		return false
	end
	local e = m:GetScale()
	local s = v3(e * largura, e * altura, e * largura)
	local mudou = d.s ~= s
	d.s = s
	local jt, pose, juntas = d.juntas.tronco, d.pose, d.juntas
	local tronco = cf * CFrame.new(jt * s) * (pose.tronco or CFrame.identity)
	local grupos = { tronco = tronco }
	for _, nome in { "cabeca", "bracoE", "bracoD" } do
		grupos[nome] = tronco * CFrame.new((juntas[nome] - jt) * s) * (pose[nome] or CFrame.identity)
	end
	for _, nome in { "pernaE", "pernaD" } do
		grupos[nome] = cf * CFrame.new(juntas[nome] * s) * (pose[nome] or CFrame.identity)
	end
	local cfs = d.cfs
	for i, q in d.pecas do
		cfs[i] = grupos[q.grupo] * CFrame.new(q.rel * s) * q.rot
		if mudou then
			q.p.Size = q.tamanho * s
		end
	end
	m.PrimaryPart.CFrame = cf
	if m:IsDescendantOf(workspace) then
		workspace:BulkMoveTo(d.partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	else
		for i, p in d.partes do
			p.CFrame = cfs[i]
		end
	end
	return true
end

return Boneco
