-- Parte do Lamine na cena do gol v3: visual refeito so na cena (cachos escuros com pontas loiras, faixa clara, pele mais escura, sobrancelha grossa),
-- queda em P, 3 marcadores (Boneco) com 3 dribles distintos (corte seco, caneta, giro 360), gol de canhota na rede inteira,
-- corrida de bracos abertos ate a beirada B, gesto 3-0-4 legivel no peito e pose final viva apontando para a torcida.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent:WaitForChild("Config"))
local Modelos = require(script.Parent:WaitForChild("Modelos"))
local Boneco = require(script.Parent:WaitForChild("Boneco")) :: any
local CenaGolVFX = require(script.Parent:WaitForChild("CenaGolVFX")) :: any

local Jogada = {}

local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local ZERO = Vector3.zero
local rad, sin, cos, pi, exp, clamp, abs = math.rad, math.sin, math.cos, math.pi, math.exp, math.clamp, math.abs
local LONGE = CF(0, -4000, 0)
local COR_CRAQUE, COR_OURO = Color3.fromRGB(45, 255, 200), Color3.fromRGB(255, 207, 64)

-- Texturas nativas do Boneco.lua (sem nenhum upload novo)
local ROSTOS = {
	serio = "rbxassetid://93801589601576",
	canto = "rbxassetid://113551526877448",
	dentes = "rbxassetid://77199561962576",
	feliz = "rbxassetid://106116550499289",
}
local SOBR_GROSSA = "rbxassetid://132284325518920"
local SOBR_BRAVA = "rbxassetid://108388878647870"

-- Visual do Lamine baseado nas fotos (parodia cartoon em blocos; so nesta cena)
local PELE_LAMINE = Color3.fromRGB(148, 96, 60)
local PELE_MAO_304 = Color3.fromRGB(194, 144, 100) -- levemente mais clara nas maos 3-0-4 para leitura imediata em miniatura
local CONTORNO_304 = Color3.fromRGB(20, 12, 10)
local CABELO_ESCURO = Color3.fromRGB(28, 20, 16)
local CABELO_MEDIO = Color3.fromRGB(48, 34, 22)
local PONTA_LOIRA = Color3.fromRGB(244, 208, 114)
local PONTA_MEL = Color3.fromRGB(224, 178, 82)
local FAIXA_CLARA = Color3.fromRGB(238, 230, 206)
local COR_SOBR = Color3.fromRGB(22, 16, 14)

local function suave(T: number, a: number, b: number): number
	local k = clamp((T - a) / math.max(b - a, 1e-5), 0, 1)
	return k * k * k * (k * (k * 6 - 15) + 10)
end

local function curva(ch: { any }, t: number): any
	local n = #ch
	if t <= ch[1][1] then
		return ch[1][2]
	elseif t >= ch[n][1] then
		return ch[n][2]
	end
	local i = 1
	while ch[i + 1][1] <= t do
		i += 1
	end
	local a, b = ch[i], ch[i + 1]
	local h = b[1] - a[1]
	local k = (t - a[1]) / h
	local function m(j)
		if j == 1 or j == n or ch[j][3] then
			return a[2] * 0
		end
		return (ch[j + 1][2] - ch[j - 1][2]) * (1 / (ch[j + 1][1] - ch[j - 1][1]))
	end
	local k2, k3 = k * k, k * k * k
	return a[2] * (2 * k3 - 3 * k2 + 1) + m(i) * ((k3 - 2 * k2 + k) * h) + b[2] * (-2 * k3 + 3 * k2) + m(i + 1) * ((k3 - k2) * h)
end

local function peca(pai: Instance, tam: Vector3, cor: Color3, forma: Enum.PartType?, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = mat or Enum.Material.SmoothPlastic
	if forma then
		p.Shape = forma
	end
	p.Size, p.Color, p.CFrame = tam, cor, LONGE
	p.Parent = pai
	return p
end

-- Monta o Lamine articulado com visual fiel as fotos (so na copia da cena; uniforme vermelho/azul 19 mantido)
local function criarLamine(pai: Instance, id: string, esc: number): any
	local dados = Config.craque(id)
	local base = Modelos.craque(id, 1)
	assert(dados and base, "craque nao existe: " .. id)
	base:PivotTo(CF())
	local pasta = Instance.new("Model")
	pasta.Name = "CraqueDaCena"
	local cabecaBase: BasePart? = nil
	local orelhas: { BasePart } = {}
	local camisa, calcao, meia, bota = nil, nil, nil, nil
	local ehLamine = id == "lamineanimal"
	local cabecaOrig: { BasePart } = {}
	local peleOrig = Color3.fromRGB(190, 134, 92)
	for _, q in base:GetDescendants() do
		if q:IsA("BasePart") and q ~= base.PrimaryPart then
			local p = q.Position
			if q.Name == "Tronco" then
				camisa = q.Color
			elseif q.Name == "Cabeca" then
				cabecaBase = q
				peleOrig = q.Color
			end
			if p.Y > 3.42 and q.Name ~= "Tronco" and q.Transparency < 1 then
				table.insert(cabecaOrig, q)
				if q ~= cabecaBase and abs(p.X) > 0.55 and p.Y < 4.15 then
					table.insert(orelhas, q)
				end
			elseif abs(abs(p.X) - 0.39) < 0.06 then
				if p.Y > 1 then
					calcao = q.Color
				elseif p.Y < 0.2 then
					bota = q.Color
				elseif p.Y < 0.55 then
					meia = q.Color
				end
			end
		end
	end
	local pele = if ehLamine then PELE_LAMINE else peleOrig
	camisa = camisa or dados.camisa
	calcao, meia, bota = calcao or dados.detalhe, meia or camisa, bota or Color3.fromRGB(28, 28, 38)
	local detalhe: Color3 = dados.detalhe
	local e: any = { m = pasta, lista = {}, esc = esc, pele = pele, decalRosto = nil, decalSobrancelha = nil }
	local function prende(osso: string, tam: Vector3, cf: CFrame, cor: Color3, forma: Enum.PartType?, mat: Enum.Material?): Part
		local p = peca(pasta, tam * esc, cor, forma, mat)
		table.insert(e.lista, { p, osso, CF(cf.Position * esc) * cf.Rotation })
		return p
	end
	local BOLA = Enum.PartType.Ball
	prende("Quadril", V(1.57, 0.44, 0.8), CF(0, 0.1, 0), calcao)
	prende("Tronco", V(1.56, 1.46, 0.78), CF(0, 0.67, 0), camisa)
	prende("Tronco", V(0.72, 0.1, 0.81), CF(0, 1.39, 0), detalhe)
	for _, z in { -1, 1 } do
		local placa = prende("Tronco", V(1.2, 0.95, 0.02), CF(0, 0.68, z * 0.4) * (if z > 0 then ANG(0, pi, 0) else CF()), camisa)
		placa.Transparency = 1
		local g = Instance.new("SurfaceGui")
		g.Face, g.LightInfluence, g.CanvasSize = Enum.NormalId.Front, 1, Vector2.new(300, 240)
		g.Parent = placa
		local n = Instance.new("TextLabel")
		n.Size, n.BackgroundTransparency, n.TextScaled = UDim2.fromScale(1, 1), 1, true
		n.Text, n.Font, n.TextColor3 = tostring(dados.numero), Enum.Font.GothamBlack, detalhe
		n.Parent = g
	end
	for _, l in { "Left", "Right" } do
		local s = if l == "Left" then -1 else 1
		prende(l .. "Braco", V(0.78, 0.74, 0.78), CF(0, -0.18, 0), camisa)
		prende(l .. "Braco", V(0.81, 0.1, 0.81), CF(0, -0.53, 0), detalhe)
		prende(l .. "Braco", V(0.72, 0.72, 0.72), CF(0, -0.6, 0), pele, BOLA)
		prende(l .. "Antebraco", V(0.68, 0.6, 0.68), CF(0, -0.32, 0), pele)
		prende(l .. "Mao", V(0.72, 0.4, 0.72), CF(0, -0.16, 0), pele)
		prende(l .. "Mao", V(0.24, 0.3, 0.26), CF(-s * 0.36, -0.08, -0.24) * ANG(0, 0, s * 0.35), pele)
		prende(l .. "Coxa", V(0.79, 0.78, 0.81), CF(0, -0.32, 0), calcao)
		prende(l .. "Coxa", V(0.06, 0.74, 0.24), CF(s * 0.38, -0.32, 0), detalhe)
		prende(l .. "Coxa", V(0.74, 0.74, 0.74), CF(0, -0.72, 0), pele, BOLA)
		prende(l .. "Perna", V(0.72, 0.34, 0.72), CF(0, -0.12, 0), pele)
		prende(l .. "Perna", V(0.76, 0.46, 0.76), CF(0, -0.46, 0), meia)
		prende(l .. "Perna", V(0.78, 0.08, 0.78), CF(0, -0.28, 0), detalhe)
		prende(l .. "Pe", V(0.79, 0.25, 1.06), CF(0, -0.1, -0.13), bota)
		prende(l .. "Pe", V(0.82, 0.07, 1.1), CF(0, -0.225, -0.13), detalhe)
	end

	-- Cabeca: se for Lamine, troca pele, sobrancelha marcada, faixa clara na testa e cachos escuros com pontas loiras!
	local clonarCab = if ehLamine and cabecaBase then { cabecaBase } else cabecaOrig
	if ehLamine then
		for _, o in orelhas do
			table.insert(clonarCab, o)
		end
	end
	local cabCentroRel = V(0, 0.55, 0)
	for _, q in clonarCab do
		local c = q:Clone()
		for _, d in c:GetDescendants() do
			if d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("ParticleEmitter") or d:IsA("Light") then
				d:Destroy()
			end
		end
		if ehLamine then
			c.Color = pele
		end
		if q.Name == "Cabeca" then
			cabCentroRel = q.Position - V(0, 3.4, 0)
			for _, d in c:GetChildren() do
				if d:IsA("Decal") then
					if d.ZIndex == 2 then
						e.decalRosto = d
					elseif d.ZIndex == 3 then
						e.decalSobrancelha = d
						if ehLamine then
							d.Texture = SOBR_GROSSA
							d.Color3 = COR_SOBR
						end
					end
				end
			end
		end
		local cf = q.CFrame
		c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, true
		c.Size *= esc
		local malha = c:FindFirstChildOfClass("SpecialMesh")
		if malha and malha.MeshType == Enum.MeshType.FileMesh then
			malha.Scale *= esc
		end
		c.Parent = pasta
		table.insert(e.lista, { c, "Cabeca", CF((cf.Position - V(0, 3.4, 0)) * esc) * cf.Rotation })
	end

	if ehLamine then
		local hc = cabCentroRel
		local function naCab(tam: Vector3, rel: CFrame, cor: Color3, forma: Enum.PartType?): Part
			return prende("Cabeca", tam, CF(hc) * rel, cor, forma)
		end
		-- Faixa clara fina na testa (como nas fotos 1, 2 e 4), levemente inclinada acompanhando a linha do cabelo
		local faixa = naCab(V(2.0, 0.14 / 1.25, 1.0), CF(0, 0.34, 0.02) * ANG(rad(-7), 0, 0), FAIXA_CLARA)
		local fm = Instance.new("SpecialMesh")
		fm.MeshType, fm.Scale = Enum.MeshType.Head, V(1.36, 1.25, 1.36)
		fm.Parent = faixa
		-- Base escura curta na nuca e lados (sem parecer capacete)
		local baseC = naCab(V(2.0, 0.42 / 1.25, 1.0), CF(0, 0.50, 0.08), CABELO_ESCURO)
		local bm = Instance.new("SpecialMesh")
		bm.MeshType, bm.Scale = Enum.MeshType.Head, V(1.32, 1.25, 1.32)
		bm.Parent = baseC
		-- Cachos escuros com volume em cima (camada principal)
		local cachosEscuros = {
			{ -0.46, 0.62, -0.34, 0.44 }, { -0.16, 0.72, -0.42, 0.46 }, { 0.16, 0.70, -0.42, 0.46 }, { 0.46, 0.62, -0.34, 0.44 },
			{ -0.58, 0.56, 0.04, 0.44 }, { -0.26, 0.80, -0.04, 0.50 }, { 0.04, 0.84, 0.02, 0.52 }, { 0.32, 0.78, -0.02, 0.48 }, { 0.58, 0.56, 0.04, 0.44 },
			{ -0.46, 0.58, 0.40, 0.46 }, { -0.14, 0.72, 0.42, 0.48 }, { 0.18, 0.70, 0.42, 0.48 }, { 0.46, 0.58, 0.40, 0.46 },
			{ -0.56, 0.36, 0.28, 0.36 }, { 0.56, 0.36, 0.28, 0.36 }, { 0, 0.44, 0.54, 0.44 },
		}
		for i, q in cachosEscuros do
			local cor = if i % 3 == 0 then CABELO_MEDIO else CABELO_ESCURO
			naCab(V(q[4], q[4] * 0.92, q[4]), CF(q[1], q[2], q[3]), cor, BOLA)
		end
		-- Pontas loiras bem visiveis DE FRENTE e no topo (como na foto 2: cachos claros cobrindo a testa sobre a faixa e toda a coroa)
		local mechasLoiras = {
			-- Fileira frontal bem visivel de frente (logo acima e caindo sobre a faixa!)
			{ -0.52, 0.56, -0.54, 0.25 }, { -0.34, 0.50, -0.63, 0.24 }, { -0.14, 0.48, -0.66, 0.26 }, { 0.08, 0.46, -0.67, 0.26 },
			{ 0.30, 0.50, -0.63, 0.24 }, { 0.50, 0.56, -0.54, 0.25 },
			-- Segunda fileira frontal alta (destaca forte de frente em close e plano medio)
			{ -0.46, 0.76, -0.46, 0.30 }, { -0.22, 0.84, -0.50, 0.32 }, { 0.02, 0.86, -0.50, 0.33 }, { 0.26, 0.82, -0.48, 0.31 }, { 0.48, 0.74, -0.42, 0.28 },
			-- Topo / coroa loira volumosa
			{ -0.58, 0.68, -0.18, 0.28 }, { -0.36, 0.94, -0.24, 0.32 }, { -0.10, 0.98, -0.20, 0.34 }, { 0.16, 0.98, -0.18, 0.34 },
			{ 0.40, 0.92, -0.20, 0.30 }, { 0.58, 0.68, -0.14, 0.28 },
			{ -0.44, 0.88, 0.12, 0.30 }, { -0.16, 0.98, 0.10, 0.33 }, { 0.14, 0.98, 0.12, 0.33 }, { 0.42, 0.88, 0.14, 0.30 },
			-- Lados e tras
			{ -0.56, 0.66, 0.24, 0.26 }, { -0.28, 0.84, 0.38, 0.28 }, { 0.02, 0.88, 0.40, 0.30 }, { 0.32, 0.82, 0.38, 0.28 }, { 0.56, 0.66, 0.24, 0.26 },
		}
		for i, q in mechasLoiras do
			local cor = if i % 3 == 0 then PONTA_MEL else PONTA_LOIRA
			naCab(V(q[4], q[4] * 0.86, q[4] * 0.96), CF(q[1], q[2], q[3]), cor, BOLA)
		end
	end
	base:Destroy()

	e.ossos = {
		{ "Quadril", nil, V(0, 1.72, 0), "Root" },
		{ "Tronco", "Quadril", V(0, 0.26, 0), "Waist" },
		{ "Cabeca", "Tronco", V(0, 1.42, 0), "Neck" },
	}
	for _, l in { "Left", "Right" } do
		local s = if l == "Left" then -1 else 1
		table.insert(e.ossos, { l .. "Braco", "Tronco", V(s * 1.17, 1.16, 0), l .. "Shoulder" })
		table.insert(e.ossos, { l .. "Antebraco", l .. "Braco", V(0, -0.6, 0), l .. "Elbow" })
		table.insert(e.ossos, { l .. "Mao", l .. "Antebraco", V(0, -0.6, 0), l .. "Wrist" })
		table.insert(e.ossos, { l .. "Coxa", "Quadril", V(s * 0.39, 0, 0), l .. "Hip" })
		table.insert(e.ossos, { l .. "Perna", l .. "Coxa", V(0, -0.72, 0), l .. "Knee" })
		table.insert(e.ossos, { l .. "Pe", l .. "Perna", V(0, -0.74, 0), l .. "Ankle" })
	end
	pasta.Parent = pai
	return e
end

local function posarLamine(e: any, base: CFrame, po: any, chao: number, livre: boolean?)
	local r: any, esc = {}, e.esc
	for _, o in e.ossos do
		local a = po[o[4]] or ZERO
		r[o[1]] = (if o[2] then r[o[2]] else CF()) * CF(o[3] * esc) * ANG(rad(a.X), rad(a.Y), rad(a.Z))
	end
	local c0 = base
	if not livre then
		local baixo = math.huge
		for _, n in { "LeftPe", "RightPe" } do
			local w = base * r[n]
			for x = -1, 1, 2 do
				for _, z in { -0.68, 0.42 } do
					baixo = math.min(baixo, (w * (V(0.4 * x, -0.26, z) * esc)).Y)
				end
			end
		end
		c0 = base + V(0, chao - baixo + (if po.pula then po.pula.Y else 0), 0)
	end
	local ps, cs = table.create(#e.lista), table.create(#e.lista)
	for i, x in e.lista do
		ps[i], cs[i] = x[1], c0 * r[x[2]] * x[3]
	end
	workspace:BulkMoveTo(ps, cs, Enum.BulkMoveMode.FireCFrameChanged)
	e.c0 = c0
	e.cabeca = c0 * r.Cabeca * CF(0, 0.55 * esc, 0)
	e.peito = c0 * r.Tronco * CF(0, 0.72 * esc, 0)
	e.maoD = c0 * r.RightMao
	e.maoE = c0 * r.LeftMao
	e.peE = c0 * r.LeftPe
	e.peD = c0 * r.RightPe
end

local function setExpressao(e: any, rosto: string, brava: boolean?)
	if e.decalRosto and ROSTOS[rosto] and e.rostoAtual ~= rosto then
		e.decalRosto.Texture = ROSTOS[rosto]
		e.rostoAtual = rosto
	end
	if e.decalSobrancelha then
		local tex = if brava then SOBR_BRAVA else SOBR_GROSSA
		if e.sobrAtual ~= tex then
			e.decalSobrancelha.Texture = tex
			e.decalSobrancelha.Color3 = COR_SOBR
			e.sobrAtual = tex
		end
	end
end

-- Corrida natural do Lamine (inclinacao 21 graus do corpo todo, fase no ar real, bracos atrasados 0,04s, assimetria L/R!)
local function poseCorrer(fase: number, bracosAbertos: number, inclinaZ: number): any
	local s, c = sin(fase), cos(fase)
	local sa = sin(fase - 0.42) -- bracos defasados das pernas (zero stick-frames!)
	local function perna(a: number, b: number, assim: number): (number, number)
		return 12 + 46 * a * assim, -(16 + 104 * math.max(0, cos(math.atan2(a, b) + 0.35)) ^ 1.35)
	end
	local hd, jd = perna(s, c, 1.06)
	local he, je = perna(-s, -c, 0.96)
	local ar = math.max(0, sin(2 * fase - 0.55)) ^ 1.25 -- 0 no apoio/absorcao, pico +0.34 no voo!
	local ab = clamp(bracosAbertos, 0, 1)
	local rSh = V(16 - 62 * sa, 0, 12):Lerp(V(18, 0, 86), ab)
	local lSh = V(16 + 56 * sa, 0, -12):Lerp(V(18, 0, -86), ab)
	local rEl = V(92 - 16 * sa, 0, 0):Lerp(V(16, 0, 0), ab)
	local lEl = V(88 + 16 * sa, 0, 0):Lerp(V(16, 0, 0), ab)
	local giroP = 10 * s * (if s >= 0 then 0.90 else 1.0)
	return {
		Root = V(-17 * (1 - ab * 0.35), giroP, inclinaZ + 3 * c),
		Waist = V(-4 + 18 * ab, -16 * s * (1 - ab * 0.55), inclinaZ * 0.4),
		Neck = V(15 - 6 * ab, 7 * s, -inclinaZ * 0.3),
		RightHip = V(hd, 0, 3), RightKnee = V(jd, 0, 0),
		LeftHip = V(he, 0, -3), LeftKnee = V(je, 0, 0),
		RightShoulder = rSh, LeftShoulder = lSh, RightElbow = rEl, LeftElbow = lEl,
		pula = V(0, 0.34 * ar, 0),
	}
end

local function misturarPose(a: any, b: any, w: number): any
	local o: any = {}
	for k, v in a do
		local vb = b[k] or ZERO
		o[k] = if typeof(v) == "Vector3" then v:Lerp(vb, w) else v
	end
	for k, v in b do
		if o[k] == nil and typeof(v) == "Vector3" then
			o[k] = ZERO:Lerp(v, w)
		end
	end
	return o
end

-- Cria elenco de partida real no CampoSecreto: 3 marcadores (branco/azul-marinho) + goleiro #1 (verde-limao, escala real 24.4x8.1) + 4 jogadores ao fundo (2 colegas vermelho/azul, 2 adversarios)
local function criarElencoCampo(pai: Instance, esc: number): (any, any, { any })
	local KIT_ADV = { Color3.fromRGB(238, 242, 248), Color3.fromRGB(26, 42, 82), Color3.fromRGB(26, 42, 82), Color3.fromRGB(238, 242, 248) }
	local KIT_COL = { Color3.fromRGB(184, 30, 46), Color3.fromRGB(240, 198, 62), Color3.fromRGB(22, 46, 128), Color3.fromRGB(22, 46, 128) }
	local KIT_GOL = { Color3.fromRGB(122, 232, 64), Color3.fromRGB(22, 24, 30), Color3.fromRGB(22, 24, 30), Color3.fromRGB(122, 232, 64) }
	local specsMarc = {
		{ id = "Marcador1", numero = "4", visual = { p = 2, c = "maquina", cc = "castanho", r = "serio", s = "normal", u = KIT_ADV } },
		{ id = "Marcador2", numero = "5", visual = { p = 4, c = "curto", cc = "preto", r = "serio", s = "grossa", u = KIT_ADV } },
		{ id = "Marcador3", numero = "2", visual = { p = 1, c = "maquina", cc = "claro", r = "leve", s = "normal", u = KIT_ADV } },
	}
	local marcadores = {}
	for i, sp in specsMarc do
		local m = Boneco.criar(sp, esc)
		m.Name = sp.id
		m.Parent = pai
		Boneco.posar(m, LONGE, 1, 1)
		marcadores[i] = { m = m }
	end
	-- Goleiro na escala real do gol 24.4 x 8.1!
	local golM = Boneco.criar({ id = "GoleiroCampo2", numero = "1", visual = { p = 3, c = "curto", cc = "castanho", r = "serio", s = "grossa", u = KIT_GOL } }, esc)
	golM.Name = "GoleiroCampo2"
	golM.Parent = pai
	Boneco.posar(golM, LONGE, 1, 1)
	-- Colegas e adversarios ao fundo reagindo a jogada e ao gol
	local specsFundo = {
		{ id = "Colega9", numero = "9", colega = true, visual = { p = 2, c = "curto", cc = "preto", r = "leve", s = "normal", u = KIT_COL } },
		{ id = "Colega8", numero = "8", colega = true, visual = { p = 1, c = "maquina", cc = "castanho", r = "leve", s = "normal", u = KIT_COL } },
		{ id = "Adv6", numero = "6", colega = false, visual = { p = 3, c = "maquina", cc = "preto", r = "serio", s = "normal", u = KIT_ADV } },
		{ id = "Adv3", numero = "3", colega = false, visual = { p = 4, c = "curto", cc = "castanho", r = "serio", s = "grossa", u = KIT_ADV } },
	}
	local fundo = {}
	for i, sp in specsFundo do
		local m = Boneco.criar(sp, esc)
		m.Name = sp.id
		m.Parent = pai
		Boneco.posar(m, LONGE, 1, 1)
		fundo[i] = { m = m, colega = sp.colega }
	end
	return marcadores, { m = golM }, fundo
end

-- Cria pecas GRANDES (2x maiores que v3) e contornadas individualmente do gesto 3-0-4 para leitura imediata em 16:9 e 9:16 (ate em 300px!)
local function criarMaos304(pai: Instance, pele: Color3, esc: number): any
	local modelo = Instance.new("Model")
	modelo.Name = "Gesto304"
	local function parContorno(nome: string, tam: Vector3, cor: Color3): { f: Part, b: Part }
		local f = peca(modelo, tam, cor)
		f.Name = nome
		f.Transparency = 1
		local b = peca(modelo, tam + V(0.06, 0.06, -0.04), CONTORNO_304)
		b.Name = nome .. "_Borda"
		b.Transparency = 1
		return { f = f, b = b }
	end

	local dedos3, anel0, dedos4 = {}, {}, {}
	for i = 1, 3 do
		dedos3[i] = parContorno("Dedo3_" .. i, V(0.18, 0.78, 0.16), PELE_MAO_304)
	end
	for i = 1, 10 do
		anel0[i] = parContorno("Zero_" .. i, V(0.13, 0.21, 0.15), PELE_MAO_304)
	end
	for i = 1, 4 do
		dedos4[i] = parContorno("Dedo4_" .. i, V(0.17, 0.78, 0.16), PELE_MAO_304)
	end
	local palma3 = parContorno("Palma3", V(0.84, 0.36, 0.18), PELE_MAO_304)
	local palma4 = parContorno("Palma4", V(1.06, 0.36, 0.18), PELE_MAO_304)
	local polegar4 = parContorno("Polegar4", V(0.16, 0.38, 0.16), PELE_MAO_304)
	local dedoAponta = peca(modelo, V(0.20, 0.72, 0.20) * esc, pele)
	dedoAponta.Name = "DedoAponta"
	dedoAponta.Transparency = 1

	modelo.Parent = pai
	return { modelo = modelo, dedos3 = dedos3, anel0 = anel0, dedos4 = dedos4, palma3 = palma3, palma4 = palma4, polegar4 = polegar4, aponta = dedoAponta }
end

-- Poses fixas da apresentacao (pouso, silhueta, chute de esquerda, 304 no peito, aponta pra torcida como foto 3)
local POSE_POUSO = {
	Root = V(-22, 0, 0), Waist = V(-36, 0, 0), Neck = V(-10, 0, 0),
	RightShoulder = V(76, 0, 6), RightElbow = V(22, 0, 0), LeftShoulder = V(-34, 0, -56), LeftElbow = V(28, 0, 0),
	LeftHip = V(96, 0, -18), LeftKnee = V(-118, 0, 0), RightHip = V(68, 0, 18), RightKnee = V(-116, 0, 0),
}
local POSE_ERGUE = {
	Root = V(-4, 0, 0), Waist = V(-10, 0, 0), Neck = V(-18, 0, 0),
	RightShoulder = V(12, 0, 20), RightElbow = V(32, 0, 0), LeftShoulder = V(8, 0, -20), LeftElbow = V(32, 0, 0),
	LeftHip = V(18, 0, -12), LeftKnee = V(-26, 0, 0), RightHip = V(14, 0, 12), RightKnee = V(-24, 0, 0),
}
local POSE_PRONTO = {
	Root = V(-8, -10, 0), Waist = V(-12, 10, 0), Neck = V(8, 0, 0),
	RightShoulder = V(18, 0, 26), RightElbow = V(46, 0, 0), LeftShoulder = V(-14, 0, -28), LeftElbow = V(44, 0, 0),
	LeftHip = V(26, 0, -12), LeftKnee = V(-34, 0, 0), RightHip = V(14, 0, 12), RightKnee = V(-26, 0, 0),
}
local POSE_CHUTE_ARMA = {
	Root = V(6, 22, -8), Waist = V(8, -28, -4), Neck = V(-6, 12, 0),
	RightShoulder = V(54, 0, 76), RightElbow = V(22, 0, 0), LeftShoulder = V(-46, 0, -44), LeftElbow = V(26, 0, 0),
	RightHip = V(18, 0, 8), RightKnee = V(-28, 0, 0), LeftHip = V(-66, 0, -14), LeftKnee = V(-114, 0, 0),
}
local POSE_CHUTE_BATE = {
	Root = V(8, -18, -10), Waist = V(-16, 24, -6), Neck = V(4, -10, 0),
	RightShoulder = V(-36, 0, 68), RightElbow = V(22, 0, 0), LeftShoulder = V(26, 0, -64), LeftElbow = V(22, 0, 0),
	RightHip = V(-8, 0, 8), RightKnee = V(-16, 0, 0), LeftHip = V(82, 0, 10), LeftKnee = V(-14, 0, 0),
}
-- Gesto 304: maos afastadas para frente do peito (Y ~ 3.05, dedos terminam em 3.80 < queixo 3.97: rosto e boca 100% livres!)
local POSE_304 = {
	Root = V(0, 0, 0), Waist = V(4, 0, 0), Neck = V(8, 0, 0),
	RightShoulder = V(32, 18, -10), RightElbow = V(62, 0, 0),
	LeftShoulder = V(32, -18, 10), LeftElbow = V(62, 0, 0),
	LeftHip = V(4, 0, -12), LeftKnee = V(-8, 0, 0), RightHip = V(4, 0, 12), RightKnee = V(-8, 0, 0),
}
-- Pose final viva (foto 3): sorrindo, braco esquerdo estendido apontando para a torcida/alto (cabe inteiro em 16:9 e 9:16!)
local POSE_APONTA = {
	Root = V(2, 20, 0), Waist = V(6, 10, 0), Neck = V(8, -16, 0),
	LeftShoulder = V(118, -4, -5), LeftElbow = V(10, 0, 0),
	RightShoulder = V(-8, 0, 14), RightElbow = V(18, 0, 0),
	LeftHip = V(4, 0, -12), LeftKnee = V(-8, 0, 0), RightHip = V(-4, 0, 12), RightKnee = V(-8, 0, 0),
}

function Jogada.novo(opts: {
	pasta: Instance, id: string, esc: number, area: number,
	O: Vector3, GOL: Vector3, P: Vector3, B: Vector3, Y0: number,
	marcos: any, campo: any,
	som: (string, number, number?, number?) -> (), cala: (string, number) -> (),
	treme: (number, number) -> (), faisca: ParticleEmitter, poeira: ParticleEmitter, festa: { ParticleEmitter },
})
	local self: any = setmetatable({}, { __index = Jogada })
	self.O, self.GOL, self.P, self.B, self.Y0 = opts.O, opts.GOL, opts.P, opts.B, opts.Y0
	self.m = opts.marcos
	self.campo = opts.campo
	self.som, self.cala, self.treme = opts.som, opts.cala, opts.treme
	self.faisca, self.poeira, self.festa = opts.faisca, opts.poeira, opts.festa
	self.feitos = {}

	-- Lamine articulado + contorno da silhueta
	self.craque = criarLamine(opts.pasta, opts.id, opts.esc)
	posarLamine(self.craque, LONGE, POSE_POUSO, opts.Y0, true)
	local contorno = Instance.new("Highlight")
	contorno.FillColor, contorno.OutlineColor = Color3.new(), COR_CRAQUE
	contorno.FillTransparency, contorno.OutlineTransparency = 0, 1
	contorno.DepthMode, contorno.Adornee, contorno.Enabled = Enum.HighlightDepthMode.Occluded, self.craque.m, false
	contorno.Parent = opts.pasta
	self.contorno = contorno

	-- Bola da jogada (rastro fino ciano/ouro nos dribles e no chute colocado rapido)
	local bola = Modelos.bola(0.46, false, opts.area)
	bola.Name = "BolaJogadaCena"
	bola.Parent = opts.pasta
	self.meia = bola:GetExtentsSize().Y / 2
	bola:PivotTo(LONGE)
	self.bola = bola
	if bola.PrimaryPart then
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = V(0, 0.24, 0), V(0, -0.24, 0)
		a0.Parent, a1.Parent = bola.PrimaryPart, bola.PrimaryPart
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1, tr.Lifetime, tr.FaceCamera, tr.Enabled = a0, a1, 0.20, true, false
		tr.Color = ColorSequence.new(COR_CRAQUE, COR_OURO)
		tr.Transparency = NumberSequence.new(0.28, 1)
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(0.3, 0.25), NumberSequenceKeypoint.new(1, 0) })
		tr.LightEmission, tr.LightInfluence, tr.Brightness = 1, 0, 1.8
		tr.Parent = bola.PrimaryPart
		self.fita = tr
	end

	-- 3 marcadores + goleiro real (gol 24.4x8.1) + 4 jogadores ao fundo + maos 3-0-4 grandes + VFX
	self.marcadores, self.goleiro2, self.fundo = criarElencoCampo(opts.pasta, opts.esc)
	self.maos = criarMaos304(opts.pasta, self.craque.pele, opts.esc)
	self.vfx = CenaGolVFX.newController(opts.pasta)

	-- Posicoes relativas a G2 (gol real 24.4 x 8.1, P2 = G2 + (0,0,75), B2 = G2 + (104,0,14))
	local G = opts.GOL
	local Y = opts.Y0
	self.posD1 = V(G.X + 2.0, Y, G.Z + 58)
	self.posD2 = V(G.X - 4.4, Y, G.Z + 42)
	self.posD3 = V(G.X + 3.8, Y, G.Z + 28)
	self.alvoGol2 = V(G.X - 9.2, Y + 6.4, G.Z - 0.3) -- angulo esquerdo do gol real 24.4 x 8.1!
	self.posChute2 = V(G.X + 3.8, Y, G.Z + 18)

	local P, B = opts.P, opts.B
	local m = self.m
	local tLuz, tGol2, tBeira = m.luz, m.gol2, m.beirada
	-- Chute mais rapido (0,50 s de voo: 18.70 -> 19.20), seguido de tomada limpa do gol entrando (18.82..19.75),
	-- e corrida ate B2 (104 studs) dividida em 2 tomadas com corte no meio da passada (tCorteCorrida = 20.55) em velocidade real (~25..30 studs/s)!
	self.tChute2 = tGol2 - 0.50
	self.tGolMostraFim = tGol2 + 0.55 -- 19.75 s (mostra bola no angulo + rede balancando + goleiro batido!)
	self.tCorteCorrida = self.tGolMostraFim + 0.80 -- 20.55 s (corte no meio da corrida para chegar a B2 sem velocidade impossivel!)
	self.trilhaAtaque = {
		{ tLuz, P, true },
		{ tLuz + 0.55, V(G.X + 2.8, Y, G.Z + 66) }, -- acelera abrindo na direita (finta D1)
		{ tLuz + 1.18, V(G.X - 2.4, Y, G.Z + 56) }, -- drible 1: corte seco pra dentro passando D1!
		{ tLuz + 1.85, V(G.X - 4.2, Y, G.Z + 46.5) }, -- encara D2 de frente
		{ tLuz + 2.50, V(G.X - 1.0, Y, G.Z + 42) }, -- drible 2 (caneta): contorna D2 por fora (3.4 studs livre!)
		{ tLuz + 3.18, V(G.X - 3.6, Y, G.Z + 35.5) }, -- recolhe a bola apos a caneta
		{ tLuz + 3.82, V(G.X + 0.2, Y, G.Z + 30.5) }, -- puxa contra D3
		{ tLuz + 4.48, V(G.X - 1.4, Y, G.Z + 24.5) }, -- drible 3: giro 360 passando o carrinho horizontal do D3!
		{ tLuz + 5.12, V(G.X + 2.2, Y, G.Z + 20.2) }, -- prepara canhota
		{ self.tChute2, self.posChute2, true }, -- chute colocado de esquerda!
		{ self.tGolMostraFim, V(G.X + 14.0, Y, G.Z + 22.0) }, -- embalo iniciando comemoracao
	}
	self.sprint1A = V(G.X + 14.0, Y, G.Z + 22.0)
	self.sprint1B = V(G.X + 36.0, Y, G.Z + 20.0) -- 27.5 studs/s constantes!
	self.sprint2A = V(G.X + 80.0, Y, G.Z + 16.0) -- corte no meio da passada (velocidade real ~26 studs/s + freada suave em B2!)
	self.distAcum, self.posAntes, self.giroAtual = 0, P, 0
	self.bolaAtiva, self.gol2Recebido, self.cortouSprint = false, false, false
	return self
end

function Jogada:posEm(T: number): Vector3
	local m = self.m
	if T < m.luz then
		return self.P
	elseif T < self.tGolMostraFim then
		return curva(self.trilhaAtaque, T)
	elseif T < self.tCorteCorrida then
		local u = clamp((T - self.tGolMostraFim) / (self.tCorteCorrida - self.tGolMostraFim), 0, 1)
		return self.sprint1A:Lerp(self.sprint1B, u)
	elseif T < m.beirada then
		-- Velocidade constante ~26 studs/s + desaceleracao suave nos ultimos 0,32s ao chegar em B2
		local dur = m.beirada - self.tCorteCorrida
		local u = clamp((T - self.tCorteCorrida) / dur, 0, 1)
		local p = 1 - (1 - u) ^ 1.35
		return self.sprint2A:Lerp(self.B, p)
	else
		return self.B
	end
end

function Jogada:umaVez(chave: string): boolean
	if self.feitos[chave] then
		return false
	end
	self.feitos[chave] = true
	return true
end

function Jogada:atualizar(T: number, dt: number, cam: Camera)
	local m = self.m
	local tBate, tLuz, tGol2, tBeira, tChute2 = m.bate, m.luz, m.gol2, m.beirada, self.tChute2

	if T < tBate then
		self.contorno.Enabled = false
		self.vfx:update(T, dt)
		return
	end

	-- 1. SILHUETA -> COR UMA VEZ SO (escondida no clarao de tLuz; zero pisca!)
	self.contorno.Enabled = T < tLuz
	self.contorno.FillTransparency = 0
	self.contorno.OutlineTransparency = 1 - suave(T, tBate + 0.12, tBate + 0.55)

	-- 2. POSICAO, DIRECAO E POSE DO LAMINE
	local posL = self:posEm(T)
	if T >= self.tCorteCorrida and not self.cortouSprint then
		self.cortouSprint = true
		self.posAntes = posL -- evita salto na fase da passada no corte de corrida!
	end
	local passoDist = (posL - self.posAntes) * V(1, 0, 1)
	local velMag = passoDist.Magnitude / math.max(dt, 1 / 240)
	if velMag > 0.4 and velMag < 90 then
		self.distAcum += passoDist.Magnitude
	end
	self.posAntes = posL

	-- Orientacao suave: ataca -Z ate o chute, corre +X ate B2, vira para -X (camera no campo, bandeirinha/arquibancada atras) em B2!
	local giroAlvo = self.giroAtual
	if T < tLuz then
		giroAlvo = rad(-20) * (1 - suave(T, tBate + 0.8, tLuz))
	elseif T >= tLuz + 3.85 and T < tLuz + 4.48 then
		local uG = suave(T, tLuz + 3.85, tLuz + 4.48)
		giroAlvo = uG * 2 * pi
	elseif T >= tBeira - 0.35 then
		local kVira = suave(T, tBeira - 0.35, tBeira + 0.12)
		local de = math.atan2(-1, 0.10) -- correndo em +X
		local para = pi / 2 -- olhando -X (local -Z -> world -X!)
		giroAlvo = de + (para - de) * kVira
	elseif velMag > 1.2 and velMag < 90 then
		local dir = passoDist.Unit
		giroAlvo = math.atan2(-dir.X, -dir.Z)
	end
	if T >= tLuz + 3.85 and T < tLuz + 4.48 then
		self.giroAtual = giroAlvo
	else
		local diff = ((giroAlvo - self.giroAtual + pi) % (2 * pi)) - pi
		self.giroAtual += diff * (1 - exp(-14 * dt))
	end
	local baseCF = CF(posL) * ANG(0, self.giroAtual, 0)

	-- Escolhe pose pela fase (com atraso de chegada entre tronco, cabeca e bracos!)
	local po: any
	local t304Ini, t304Fim = tBeira + 0.18, tBeira + 2.50 -- 2,32 s de 3-0-4 bem legivel!
	if T < tLuz then
		local kErgue = suave(T, tBate + 0.55, tLuz - 0.25)
		local kPronto = suave(T, tLuz - 0.28, tLuz)
		po = misturarPose(misturarPose(POSE_POUSO, POSE_ERGUE, kErgue), POSE_PRONTO, kPronto)
		setExpressao(self.craque, "serio", true)
	elseif T < tChute2 - 0.26 then
		local inclina = 0
		if T > tLuz + 0.65 and T < tLuz + 1.38 then
			inclina = 16 * sin((T - (tLuz + 0.65)) / 0.73 * pi)
		elseif T > tLuz + 2.00 and T < tLuz + 2.82 then
			inclina = -14 * sin((T - (tLuz + 2.00)) / 0.82 * pi)
		elseif T > tLuz + 3.85 and T < tLuz + 4.48 then
			inclina = 18 * sin((T - (tLuz + 3.85)) / 0.63 * pi)
		end
		po = poseCorrer(self.distAcum / 2.75 * pi, 0, inclina)
		setExpressao(self.craque, "serio", true)
	elseif T < tChute2 + 0.36 then
		local kArma = suave(T, tChute2 - 0.26, tChute2 - 0.04)
		local kBate = suave(T, tChute2 - 0.04, tChute2 + 0.08)
		local kSai = suave(T, tChute2 + 0.14, tChute2 + 0.36)
		local pCorr = poseCorrer(self.distAcum / 2.75 * pi, 0, 0)
		local pChute = misturarPose(POSE_CHUTE_ARMA, POSE_CHUTE_BATE, kBate)
		po = misturarPose(misturarPose(pCorr, pChute, kArma), poseCorrer(self.distAcum / 2.75 * pi, 0.75, 0), kSai)
		setExpressao(self.craque, "serio", true)
	elseif T < tBeira then
		local ab = suave(T, tChute2 + 0.22, tGol2 + 0.15)
		local freia = suave(T, tBeira - 0.35, tBeira)
		po = misturarPose(poseCorrer(self.distAcum / 2.75 * pi, ab, 0), POSE_304, freia * 0.55)
		setExpressao(self.craque, "feliz", false)
	elseif T < t304Fim then
		local kTronco = suave(T, tBeira, t304Ini)
		local kBracos = suave(T, tBeira + 0.05, t304Ini + 0.08) -- bracos assentam 3 quadros depois do tronco!
		po = misturarPose(poseCorrer(self.distAcum / 2.75 * pi, 0.3, 0), POSE_304, kTronco)
		for _, j in { "LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow" } do
			po[j] = (po[j] or ZERO):Lerp(POSE_304[j], kBracos)
		end
		local resp = sin((T - tBeira) * 2.6)
		po.Waist += V(1.2 * resp, 0, 0)
		po.Neck += V(-0.6 * resp, 2 * sin((T - tBeira) * 1.4), 0)
		setExpressao(self.craque, if T < t304Ini + 0.55 then "canto" else "dentes", false)
	else
		local kTronco = suave(T, t304Fim, t304Fim + 0.30)
		local kBraco = suave(T, t304Fim + 0.06, t304Fim + 0.38) -- braco apontando chega depois do giro do tronco!
		po = misturarPose(POSE_304, POSE_APONTA, kTronco)
		po.LeftShoulder = POSE_304.LeftShoulder:Lerp(POSE_APONTA.LeftShoulder, kBraco)
		po.LeftElbow = POSE_304.LeftElbow:Lerp(POSE_APONTA.LeftElbow, kBraco)
		local tf = T - t304Fim
		local resp = sin(tf * 2.6)
		local vivo = suave(T, t304Fim + 0.15, t304Fim + 0.55)
		po.Waist += V(1.8 * resp, 1.4 * sin(tf * 1.3), 0) * vivo
		po.LeftShoulder += V(1.6 * resp, 0, -1.5 * resp) * vivo
		po.RightShoulder += V(0, 0, 1.4 * resp) * vivo
		local dirCam = baseCF:VectorToObjectSpace(cam.CFrame.Position - self.craque.cabeca.Position)
		local yawC = clamp(math.deg(math.atan2(-dirCam.X, math.max(-dirCam.Z, 0.5))), -16, 16)
		local pitC = clamp(math.deg(math.atan2(dirCam.Y, math.max(-dirCam.Z, 0.5))), -8, 10)
		po.Neck += V(-0.8 * resp + pitC * 0.4, yawC * 0.45 + 1.6 * sin(tf * 1.1), 1.8 * sin(tf * 1.8)) * vivo
		setExpressao(self.craque, "dentes", false)
	end

	for _, l in { "Left", "Right" } do
		local a, j, r = po[l .. "Hip"] or ZERO, po[l .. "Knee"] or ZERO, po.Root or ZERO
		po[l .. "Ankle"] = V(-(a.X + j.X + r.X), 0, -(a.Z + r.Z))
	end
	posarLamine(self.craque, baseCF, po, self.Y0)

	-- 3. MARCADORES, GOLEIRO REAL E JOGADORES AO FUNDO
	self:atualizarElenco(T, posL)

	-- 4. BOLA DA JOGADA (no pe esquerdo nos dribles, caneta no D2, curva colocada rapida no angulo 24.4x8.1!)
	self:atualizarBola(T, dt, baseCF, posL)

	-- 5. GESTO 3-0-4 GRANDE E CONTORNADO + DEDO APONTANDO
	self:atualizarMaos(T, baseCF, t304Ini, t304Fim)

	-- 6. EVENTOS / EFEITOS / SONS
	self:atualizarEventos(T, posL)
	self.vfx:update(T, dt)
end

function Jogada:atualizarElenco(T: number, _posL: Vector3)
	local m = self.m
	local tLuz, tChute2, tGol2 = m.luz, self.tChute2, m.gol2
	if T < tLuz - 0.05 then
		for _, d in self.marcadores do Boneco.posar(d.m, LONGE, 1, 1) end
		Boneco.posar(self.goleiro2.m, LONGE, 1, 1)
		for _, f in self.fundo do Boneco.posar(f.m, LONGE, 1, 1) end
		return
	end
	local Y, G = self.Y0, self.GOL

	-- Marcador 1 (#4): postura de marcacao -> bote -> escorrega, cai e rola de lado olhando pra tras!
	do
		local tCorte = tLuz + 1.05
		local kBote = suave(T, tLuz + 0.25, tCorte)
		local kCai = suave(T, tCorte, tCorte + 0.55)
		local x1 = self.posD1.X + 0.8 * kBote + 3.0 * kCai
		local z1 = self.posD1.Z + 1.8 * kBote + 2.0 * kCai
		local cf1 = CF(x1, Y + 1.15 * kCai, z1) * ANG(0, pi - rad(22 * kBote - 38 * kCai), 0) * ANG(rad(72 * kCai), 0, rad(34 * kCai))
		Boneco.mexer(self.marcadores[1].m, {
			tronco = ANG(rad(-18 * kBote - 12 * kCai), rad(-24 * kCai), 0),
			cabeca = ANG(rad(-18 * kCai), rad(-48 * kCai), 0),
			bracoE = ANG(rad(48 * kBote + 25 * kCai), 0, rad(-65 * kCai)),
			bracoD = ANG(rad(30 * kBote - 40 * kCai), 0, rad(55 * kCai)),
			pernaE = ANG(rad(38 * kBote - 12 * kCai), 0, rad(-14 * kCai)),
			pernaD = ANG(rad(-34 * kBote - 45 * kCai), 0, rad(24 * kCai)),
		})
		Boneco.posar(self.marcadores[1].m, cf1, 1, 1)
	end

	-- Marcador 2 (#5): pernas abertas marcando -> leva CANETA -> olha entre os pes e gira cambaleando!
	do
		local tCaneta = tLuz + 2.28
		local kJock = suave(T, tLuz + 1.2, tCaneta)
		local kGira = suave(T, tCaneta + 0.08, tCaneta + 0.72)
		local p2 = self.posD2 + V(-0.6 * kGira, 0, 1.2 * kGira)
		local cf2 = CF(p2) * ANG(0, pi + rad(155 * kGira), 0) * ANG(rad(-14 * sin(kGira * pi)), 0, rad(-12 * sin(kGira * pi)))
		Boneco.mexer(self.marcadores[2].m, {
			tronco = ANG(rad(-16 * kJock + 10 * kGira), rad(24 * kGira), 0),
			cabeca = ANG(rad(-36 * sin(kGira * pi)), rad(32 * kGira), 0),
			bracoE = ANG(rad(24 * kJock), 0, rad(-48 - 22 * kGira)),
			bracoD = ANG(rad(24 * kJock), 0, rad(48 + 22 * kGira)),
			pernaE = ANG(rad(10 * kJock), 0, rad(-28 * (1 - 0.3 * kGira))),
			pernaD = ANG(rad(10 * kJock), 0, rad(28 * (1 - 0.3 * kGira))),
		})
		Boneco.posar(self.marcadores[2].m, cf2, 1, 1)
	end

	-- Marcador 3 (#2): CARRINHO HORIZONTAL REAL (corpo deitado ao longo do gramado, perna esticada a frente, braco apoiando — NUNCA poste em pe!)
	do
		local tGiro = tLuz + 3.85
		local kAvanca = suave(T, tLuz + 2.8, tGiro)
		local kCarr = suave(T, tGiro, tGiro + 0.48)
		local x3 = self.posD3.X - 0.5 * kAvanca - 1.2 * kCarr
		local z3 = self.posD3.Z + 1.5 * kAvanca + 5.8 * kCarr
		-- Pitch POSITIVO (+76 deg) deita o corpo de costas/lado com os PES deslizando a frente, acima do gramado (zero afundar!)
		local cf3 = CF(x3, Y + 1.40 * kCarr, z3) * ANG(0, pi + rad(28 + 16 * kCarr), 0) * ANG(rad(76 * kCarr), 0, rad(-18 * kCarr))
		Boneco.mexer(self.marcadores[3].m, {
			tronco = ANG(rad(-14 * kAvanca - 22 * kCarr), rad(22 * kCarr), 0), -- peito erguido olhando Lamine girar!
			cabeca = ANG(rad(-24 * kCarr), rad(34 * kCarr), 0),
			bracoE = ANG(rad(42 * kCarr), 0, rad(-58 * kCarr)), -- braco de cima equilibrando
			bracoD = ANG(rad(-48 * kCarr), 0, rad(34 * kCarr)), -- braco de baixo apoiando no gramado!
			pernaE = ANG(rad(-8 * kCarr), 0, rad(-10 * kCarr)), -- perna do carrinho bem ESTICADA rente ao gramado!
			pernaD = ANG(rad(-68 * kCarr), 0, rad(26 * kCarr)), -- perna de baixo dobrada/recolhida
		})
		Boneco.posar(self.marcadores[3].m, cf3, 1, 1)
	end

	-- Goleiro #1 no gol real 24.4 x 8.1: espera vivo -> salta esticado para -X -> cai e rola batido!
	do
		local xBase = G.X + 2.4
		local zGol = G.Z + 1.2
		if T < tChute2 + 0.05 then
			local sw = 1.1 * sin(T * 2.8)
			Boneco.mexer(self.goleiro2.m, {
				tronco = ANG(rad(-16), 0, 0),
				cabeca = ANG(rad(14), 0, 0),
				bracoE = ANG(rad(28), 0, rad(-34)),
				bracoD = ANG(rad(28), 0, rad(34)),
				pernaE = ANG(rad(18), 0, rad(-12)),
				pernaD = ANG(rad(18), 0, rad(12)),
			})
			Boneco.posar(self.goleiro2.m, CF(xBase + sw, Y, zGol) * ANG(0, pi, 0), 1, 1)
		else
			local td = T - (tChute2 + 0.05)
			local uVoo = clamp(td / 0.45, 0, 1)
			local uCai = clamp((td - 0.45) / 0.42, 0, 1)
			local xG = xBase - 6.8 * (1 - (1 - uVoo) ^ 2) - 1.6 * uCai -- estica ate X=-6.0, bola entra no angulo X=-9.2!
			local yG = if td < 0.45 then Y + 3.0 * sin(uVoo * pi * 0.85) else Y + 0.55 + math.max(0, 1.35 * (1 - uCai ^ 2))
			local rollG = rad(84 * clamp(td / 0.30, 0, 1))
			Boneco.mexer(self.goleiro2.m, {
				tronco = ANG(rad(8), 0, rad(-10 * uVoo)),
				cabeca = ANG(rad(-12), rad(18), 0),
				bracoE = ANG(rad(158 * clamp(td / 0.28, 0, 1)), 0, rad(-12)),
				bracoD = ANG(rad(158 * clamp(td / 0.28, 0, 1)), 0, rad(12)),
				pernaE = ANG(rad(-14 * uVoo), 0, rad(-12)),
				pernaD = ANG(rad(20 * uVoo), 0, rad(16)),
			})
			Boneco.posar(self.goleiro2.m, CF(xG, yG, zGol) * ANG(0, pi, 0) * ANG(0, 0, rollG), 1, 1)
		end
	end

	-- 4 jogadores ao fundo (colegas #9/#8 correndo e comemorando; adversarios #6/#3 reagindo derrotados)
	local posF = {
		V(G.X + 24, Y, G.Z + 44 - 14 * suave(T, tLuz, tGol2)), -- #9 colega na direita
		V(G.X - 24, Y, G.Z + 38 - 10 * suave(T, tLuz, tGol2)), -- #8 colega na esquerda
		V(G.X - 18, Y, G.Z + 52 - 12 * suave(T, tLuz, tGol2)), -- #6 adversario acompanhando
		V(G.X + 20, Y, G.Z + 34 - 8 * suave(T, tLuz, tGol2)), -- #3 adversario na cobertura
	}
	local kCom = suave(T, tGol2, tGol2 + 0.35)
	for i, f in self.fundo do
		local fase = T * 9 + i * 1.7
		local s = sin(fase) * (1 - kCom * 0.6)
		if f.colega then
			Boneco.mexer(f.m, {
				tronco = ANG(rad(-14 * (1 - kCom) + 6 * kCom), 0, 0),
				bracoE = ANG(rad(42 * s * (1 - kCom) + 150 * kCom), 0, rad(-22 * kCom)),
				bracoD = ANG(rad(-42 * s * (1 - kCom) + 150 * kCom), 0, rad(22 * kCom)),
				pernaE = ANG(rad(34 * s), 0, 0),
				pernaD = ANG(rad(-34 * s), 0, 0),
			})
			Boneco.posar(f.m, CF(posF[i] + V(0, 0.35 * kCom * math.abs(sin(T * 7 + i)), 0)), 1, 1)
		else
			Boneco.mexer(f.m, {
				tronco = ANG(rad(-14 - 18 * kCom), 0, 0),
				cabeca = ANG(rad(-22 * kCom), 0, 0),
				bracoE = ANG(rad(35 * s * (1 - kCom) + 25 * kCom), 0, rad(-18)),
				bracoD = ANG(rad(-35 * s * (1 - kCom) + 25 * kCom), 0, rad(18)),
				pernaE = ANG(rad(30 * s), 0, 0),
				pernaD = ANG(rad(-30 * s), 0, 0),
			})
			Boneco.posar(f.m, CF(posF[i]) * ANG(0, pi, 0), 1, 1)
		end
	end
end

function Jogada:atualizarBola(T: number, _dt: number, baseCF: CFrame, _posL: Vector3)
	local m = self.m
	local tLuz, tChute2, tGol2 = m.luz, self.tChute2, m.gol2
	if T < tLuz then
		self.bola:PivotTo(LONGE)
		if self.fita then self.fita.Enabled = false end
		return
	end
	local Yb = self.Y0 + self.meia
	if T < tChute2 then
		local pPeE = (baseCF * CF(-0.42 * self.craque.esc, 0, -1.05 * self.craque.esc)).Position
		local pBola = V(pPeE.X, Yb, pPeE.Z)
		if T > tLuz + 2.05 and T < tLuz + 3.05 then
			local uCan = clamp((T - (tLuz + 2.05)) / 1.0, 0, 1)
			local wCan = sin(uCan * pi)
			local pCan = V(self.posD2.X, Yb, self.posD2.Z + 4.8 - 10.2 * uCan)
			pBola = pBola:Lerp(pCan, clamp(wCan * 1.45, 0, 1))
		end
		local rel = pBola - self.P
		self.bola:PivotTo(CF(pBola) * ANG(rel.Z / self.meia, 0, -rel.X / self.meia))
		if not self.bolaAtiva then
			self.bolaAtiva = true
			if self.fita then self.fita:Clear() end
		end
		if self.fita then self.fita.Enabled = T > tLuz + 0.08 end
	elseif T < tGol2 then
		-- Chute colocado rapido de canhota (0,50 s): curva limpa para o angulo esquerdo do gol real 24.4 x 8.1!
		local u = clamp((T - tChute2) / (tGol2 - tChute2), 0, 1)
		local p0 = V(self.posChute2.X - 0.5, Yb, self.posChute2.Z - 0.8)
		local p1 = V(self.GOL.X + 2.5, self.Y0 + 5.6, self.GOL.Z + 8.5)
		local p2 = self.alvoGol2
		local um = 1 - u
		local pBola = p0 * (um * um) + p1 * (2 * um * u) + p2 * (u * u)
		self.bola:PivotTo(CF(pBola) * ANG(-u * 30, -u * 16, u * 6))
		if self.fita then self.fita.Enabled = true end
	else
		-- Gol! Aciona campo:rede(...) para balancar a rede do gol 24.4 x 8.1 e deixa a bola cair no fundo da rede!
		if not self.gol2Recebido then
			self.gol2Recebido = true
			if self.fita then self.fita.Enabled = false end
			if self.campo and self.campo.rede then
				pcall(self.campo.rede, self.campo, self.alvoGol2, 1.0)
			end
		end
		local tg = T - tGol2
		local yCai = math.max(self.Y0 + self.meia, self.alvoGol2.Y - 22 * tg * tg)
		local zFundo = math.max(self.GOL.Z - 4.8, self.alvoGol2.Z - 14 * math.min(tg, 0.35))
		self.bola:PivotTo(CF(self.alvoGol2.X - 0.8 * math.min(tg, 0.4), yCai, zFundo) * ANG(-tg * 10, 0, 0))
	end
end

function Jogada:atualizarMaos(T: number, baseCF: CFrame, t304Ini: number, t304Fim: number)
	local maos, esc = self.maos, self.craque.esc
	local em304 = T >= t304Ini - 0.08 and T < t304Fim
	local function porPar(par: { f: Part, b: Part }, cf: CFrame, vis: boolean)
		if vis then
			par.f.Transparency, par.b.Transparency = 0, 0
			par.f.CFrame = cf
			par.b.CFrame = cf * CF(0, 0, 0.05)
		else
			par.f.Transparency, par.b.Transparency = 1, 1
			par.f.CFrame, par.b.CFrame = LONGE, LONGE
		end
	end
	if em304 then
		local k = CenaGolVFX.outBack(clamp((T - (t304Ini - 0.08)) / 0.22, 0, 1))
		local rotPeito = baseCF.Rotation
		local pDir = self.craque.maoD.Position
		local pEsq = self.craque.maoE.Position
		local centro = (pDir + pEsq) * 0.5
		local frente = baseCF.LookVector -- -Z local = frente do Lamine (em direcao a camera!)
		-- Maos afastadas para frente do peito, dedos grandes e contornados abaixo do queixo (cabem 100% em 16:9 e 9:16!)
		local baseH = CF(centro + frente * 0.42 + V(0, 0.02, 0)) * rotPeito

		-- "3" na mao direita do Lamine (ESQUERDA de quem assiste: +X local)
		porPar(maos.palma3, baseH * CF(0.92, -0.18, 0.02), true)
		for i = 1, 3 do
			local offX = 0.62 + (i - 1) * 0.30
			local ang = rad((i - 2) * 10)
			porPar(maos.dedos3[i], baseH * CF(offX, 0.34 * k, 0) * ANG(0, 0, -ang), true)
		end
		-- "0" grande e bem vazado no centro (anel aberto com borda escura!)
		local r0 = 0.28 * k
		for i = 1, 10 do
			local a = (i - 1) / 10 * 2 * pi
			porPar(maos.anel0[i], baseH * CF(0.04 + cos(a) * r0, 0.28 + sin(a) * r0, -0.02) * ANG(0, 0, a), true)
		end
		-- "4" na mao esquerda do Lamine (DIREITA de quem assiste: -X local)
		porPar(maos.palma4, baseH * CF(-0.88, -0.18, 0.02), true)
		for i = 1, 4 do
			local offX = -0.46 - (i - 1) * 0.28
			local ang = rad((i - 2.5) * 8)
			porPar(maos.dedos4[i], baseH * CF(offX, 0.34 * k, 0) * ANG(0, 0, -ang), true)
		end
		porPar(maos.polegar4, baseH * CF(-0.58, -0.14, -0.06) * ANG(0, 0, rad(78)), true)
		maos.aponta.Transparency = 1
		maos.aponta.CFrame = LONGE
	elseif T >= t304Fim + 0.12 then
		for _, par in maos.dedos3 do porPar(par, LONGE, false) end
		for _, par in maos.anel0 do porPar(par, LONGE, false) end
		for _, par in maos.dedos4 do porPar(par, LONGE, false) end
		porPar(maos.palma3, LONGE, false)
		porPar(maos.palma4, LONGE, false)
		porPar(maos.polegar4, LONGE, false)
		maos.aponta.Transparency = 0
		maos.aponta.CFrame = self.craque.maoE * CF(0, -0.48 * esc, 0)
	else
		for _, par in maos.dedos3 do porPar(par, LONGE, false) end
		for _, par in maos.anel0 do porPar(par, LONGE, false) end
		for _, par in maos.dedos4 do porPar(par, LONGE, false) end
		porPar(maos.palma3, LONGE, false)
		porPar(maos.palma4, LONGE, false)
		porPar(maos.polegar4, LONGE, false)
		maos.aponta.Transparency = 1
		maos.aponta.CFrame = LONGE
	end
end

function Jogada:atualizarEventos(T: number, posL: Vector3)
	local m = self.m
	local tLuz, tChute2, tGol2, tBeira = m.luz, self.tChute2, m.gol2, m.beirada
	if T >= tLuz and self:umaVez("luzVfx") then
		self.vfx:spawnRing({ at = tLuz, dur = 0.45, pos = self.P + V(0, 0.2, 0), palette = "cyan", r0 = 0.8, r1 = 8, w0 = 0.45, w1 = 0.04, plane = "floor" })
	end
	if T >= tLuz + 1.05 and self:umaVez("d1") then
		self.som("bolaPassa", 0.24) self.som("chute", 0.22, 0, 1.16)
		local p = self.faisca.Parent :: BasePart; p.CFrame = CF(posL + V(0, 0.5, 0)); self.faisca:Emit(16)
	end
	if T >= tLuz + 2.25 and self:umaVez("d2") then
		self.som("bolaPassa", 0.26, 0, 1.1) self.som("glint", 0.26, 0, 1.08)
		local p = self.faisca.Parent :: BasePart; p.CFrame = CF(self.posD2 + V(0, 0.5, 0)); self.faisca:Emit(18)
	end
	if T >= tLuz + 3.88 and self:umaVez("d3") then
		self.som("bolaPassa", 0.25, 0, 1.2) self.som("chute", 0.22, 0, 1.25)
		self.vfx:spawnRing({ at = T, dur = 0.35, pos = posL + V(0, 0.18, 0), palette = "gold", r0 = 0.5, r1 = 3.8, w0 = 0.26, w1 = 0.04, plane = "floor", twin = false })
	end
	if T >= tChute2 and self:umaVez("chute2") then
		self.som("chute", 0.54, 0, 1.06) self.treme(T, 0.22)
		local p = self.faisca.Parent :: BasePart; p.CFrame = CF(posL + V(0, 0.6, 0)); self.faisca:Emit(22)
	end
	if T >= tGol2 and self:umaVez("gol2") then
		self.cala("torcida1", 0.20)
		self.som("torcida2", 0.54)
		self.treme(T, 0.30)
		for _, f in self.festa do
			local fp = f.Parent :: BasePart
			fp.CFrame = CF(self.B + V(5, 0.9, 0)) -- atras da linha lateral, nunca na frente do rosto!
			f:Emit(24)
		end
	end
	if T >= tBeira - 0.12 and self:umaVez("freiaB") then
		-- So um tufinho baixo atras da chuteira (nunca nevoa clara na frente do rosto!)
		local p = self.poeira.Parent :: BasePart
		p.CFrame = CF(self.B + V(2.0, 0.2, 0.8))
		self.poeira:Emit(5)
	end
	if T >= tBeira + 2.55 and self:umaVez("aponta") then
		self.som("glint", 0.24, 0, 1.2)
		for _, f in self.festa do f:Emit(18) end
	end
end

-- Cameras de cinema em G2/P2/B2: FOV 24..36, lado -X constante no ataque (sem quebrar 180!), tomada dedicada do 2o gol, corte no meio da corrida e 3-0-4 em close 50mm!
function Jogada:camera(T: number): (Vector3, Vector3, number)
	local m = self.m
	local tBate, tLuz, tChute2, tGol2, tBeira = m.bate, m.luz, self.tChute2, m.gol2, m.beirada
	local posL = self:posEm(T)
	local Y = self.Y0

	if T < tLuz then
		-- T7 (11.45..12.90s, L): pouso de heroi e silhueta em P2 (mesmo lado -X do meteoro, FOV 36 -> 33)
		local k = suave(T, tBate, tLuz)
		local pos = self.P + V(-5.5 + 1.8 * k, 2.1 + 0.5 * k, 13.8 - 1.6 * k)
		local mira = self.P + V(0, 2.5 + 0.45 * k, 0)
		return pos, mira, 36 - 3 * k
	elseif T < tLuz + 1.95 then
		-- T8 (12.90..14.85s, R): drible 1 (corte seco no #4), lado -X baixo atras, FOV 36
		local k = suave(T, tLuz, tLuz + 1.95)
		local pos = posL + V(-5.2 + 1.0 * k, 2.35, 13.8 - 0.8 * k)
		local mira = posL + V(0.4 * (1 - k), 2.75, -2.0)
		return pos, mira, 36
	elseif T < tLuz + 3.75 then
		-- T9 (14.85..16.65s, R): drible 2 (CANETA no #5), MESMO LADO -X (sem quebrar 180! acompanha na diagonal para o gol G2!), FOV 34
		local k = suave(T, tLuz + 1.95, tLuz + 3.75)
		local pos = posL + V(-9.6 + 2.2 * k, 2.25, 10.6 - 1.8 * k)
		local mira = posL:Lerp(self.posD2, 0.25 * (1 - k)) + V(0, 2.65, -1.0)
		return pos, mira, 34
	elseif T < tChute2 - 0.55 then
		-- T10 (16.65..18.15s, R): drible 3 (giro 360 + carrinho horizontal do #2), MESMO LADO -X, FOV 34
		local k = suave(T, tLuz + 3.75, tChute2 - 0.55)
		local pos = posL + V(-11.2 + 1.6 * k, 2.35, 9.2 - 1.2 * k)
		local mira = posL + V(0.8 * (1 - k), 2.70, -1.0)
		return pos, mira, 34
	elseif T < tChute2 + 0.12 then
		-- T11 (18.15..18.82s, L): chute colocado de canhota do lado -X (perna esquerda e bola 100% visiveis, fecha o olhar na bola para corte liso!)
		local k = suave(T, tChute2 - 0.55, tChute2 + 0.12)
		local kBola = suave(T, tChute2, tChute2 + 0.12)
		local pos = self.posChute2 + V(-9.8 + 1.2 * k, 2.35, 10.2 - 1.0 * k)
		local pBola = self.bola:GetPivot().Position
		local mira = (self.posChute2 + V(-0.6, 2.65, -1.0)):Lerp(pBola, kBola * 0.95)
		return pos, mira, 32
	elseif T < self.tGolMostraFim then
		-- T12 (18.82..19.75s, L): TOMADA LIMPA DO 2o GOL! Abre exatamente na bola (<6% salto, centro no 9:16!), mostra ela no angulo + rede balancando + chicote direito no fim!
		local k = suave(T, tChute2 + 0.12, self.tGolMostraFim)
		local pos = self.GOL + V(-12.5 + 2.0 * k, 3.0 + 0.3 * k, 27.0 - 2.0 * k)
		local pBola = self.bola:GetPivot().Position
		local alvo = if T < tGol2
			then pBola:Lerp(self.alvoGol2, suave(T, tChute2 + 0.12, tGol2) * 0.40)
			else self.alvoGol2 + V(1.5, -1.0, 0)
		local chicote = suave(T, self.tGolMostraFim - 0.11, self.tGolMostraFim)
		return pos, alvo + V(14 * chicote, 0, 0), 32 - 4 * k
	elseif T < self.tCorteCorrida then
		-- T13 (19.75..20.55s, R): entra do chicote direito na corrida comemorando (27,5 studs/s reais), lado +Z!
		local k = suave(T, self.tGolMostraFim, self.tCorteCorrida)
		local chicoteIn = 1 - suave(T, self.tGolMostraFim, self.tGolMostraFim + 0.11)
		local pos = posL + V(-4.0 + 2.0 * k, 2.55, 13.8 - 0.6 * k)
		local mira = posL + V(0.5 - 8 * chicoteIn, 2.75, 0)
		return pos, mira, 34
	elseif T < tBeira then
		-- T14 (20.55..21.60s, R): corte no meio da corrida (MESMO lado +Z, ~26 studs/s + freada em B2, cabeca e pes 100% no quadro!), FOV 34 -> 30
		local k = suave(T, self.tCorteCorrida, tBeira)
		local kVira = suave(T, tBeira - 0.35, tBeira)
		local pCorr = posL + V(-2.5, 2.55, 13.8 - 1.0 * k)
		local pChega = self.B + V(-14.2, 3.15, 3.2)
		local pos = pCorr:Lerp(pChega, kVira)
		local mira = posL + V(0, 2.80 + 0.35 * kVira, 0)
		return pos, mira, 34 - 4 * kVira
	elseif T < tBeira + 2.50 then
		-- T15 (21.60..24.10s, L): CLOSE DE CINEMA 50mm (FOV 24->23!) no gesto 3-0-4: cabe 100% em 16:9 e 9:16, dedos grandes e contornados abaixo do queixo!
		local k = suave(T, tBeira, tBeira + 2.40)
		local dist = 13.8 - 0.5 * k
		local pos = self.B + V(-dist, 3.45 + 0.08 * k, 0.25 - 0.45 * k)
		local mira = self.B + V(0, 3.48 + 0.06 * k, 0)
		return pos, mira, 24 - 1 * k
	else
		-- T16 (24.10..26.10s, L): pose final viva (foto 3), lente 50mm (FOV 25->24), rosto sorrindo e dedo apontando dentro do 16:9 e 9:16!
		local k = suave(T, tBeira + 2.50, m.fim)
		local dist = 13.8 - 0.5 * k
		local pos = self.B + V(-dist * cos(rad(8 * k)), 3.65 + 0.14 * k, -0.2 + dist * sin(rad(8 * k)))
		local mira = self.B + V(0, 3.65 + 0.10 * k, 0.85 * k)
		return pos, mira, 25 - 1 * k
	end
end

function Jogada:destruir()
	if self.vfx then
		pcall(self.vfx.destroy, self.vfx)
	end
end

return Jogada
