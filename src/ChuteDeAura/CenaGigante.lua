-- Cena para gravar videos: o craque surge GIGANTE atras do jogador, no estadio em que ele estiver.
-- So aparece na tela de quem ligou, nao da premio e nao mexe em nada salvo. Quem liga: StarterPlayerScripts.CenaGravacao.
--   0,0 a 1,1: as luzes caem e o jogador olha em volta
--   1,1 a 5,6: a silhueta preta sobe do gramado, com o "1 in X" subindo junto; os olhos acendem no fim
--   5,6 a 8,3: tudo acende, ele abre os bracos e a camera corre pelos pes dele
--   8,3 a 11,0: ele se abaixa para olhar o jogador
--   11,0 a 13,0: rosto de perto
--   13,0 a 17,0: a camera voa para tras e mostra o tamanho dele no estadio
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(script.Parent:WaitForChild("Config"))
local Modelos = require(script.Parent:WaitForChild("Modelos"))
local AberturaOvo = require(script.Parent:WaitForChild("AberturaOvo"))
local Areas = require(ReplicatedStorage:WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))

local Cena = {}

-- >>> AJUSTE AQUI <<<
Cena.CRAQUE = "lamineanimal" -- id do craque que aparece (qualquer um do Elenco)
Cena.ESCALA = 17 -- tamanho do gigante (17 = uns 85 studs de altura)
Cena.FUNDO = 66 -- distancia do gigante ate o jogador
Cena.TOTAL = 17 -- segundos da cena com camera
local T_APAGA, T_SOBE, T_CONTA, T_OLHOS, T_LUZ = 0.55, 1.1, 1.4, 4.45, 5.6
local T_ABAIXA, T_ROSTO, T_VOO = 8.3, 11, 13
local CORES = {
	{ 0, Color3.fromRGB(165, 80, 255) },
	{ 1.0, Color3.fromRGB(255, 175, 35) },
	{ 2.0, Color3.fromRGB(255, 45, 85) },
	{ 3.0, Color3.fromRGB(45, 255, 200) },
}

local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local ZERO = Vector3.zero
local rad, sin, cos, pi, exp, clamp = math.rad, math.sin, math.cos, math.pi, math.exp, math.clamp
local LONGE = CF(0, -4000, 0)
local jogador = Players.LocalPlayer

-- CURVAS --------------------------------------------------------------
-- Passa por todas as chaves sem parar em cada uma. Chave: { tempo, valor, parada? }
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
local function suave(T: number, a: number, b: number): number
	local k = clamp((T - a) / (b - a), 0, 1)
	return k * k * k * (k * (k * 6 - 15) + 10)
end
-- lista de poses { t =, Junta = Vector3 em graus } vira uma curva por junta
local function trilhas(poses: { any }): any
	local tr: any = {}
	for _, q in poses do
		for n, v in q do
			if n ~= "t" then
				tr[n] = tr[n] or {}
				table.insert(tr[n], { q.t, v })
			end
		end
	end
	return tr
end
-- as pontas do corpo chegam um pouco depois do tronco
local ATRASO = { Neck = 0.06, LeftShoulder = 0.06, RightShoulder = 0.06, LeftElbow = 0.12, RightElbow = 0.12, LeftWrist = 0.16, RightWrist = 0.16, Waist = 0.03 }
local function poseEm(tr: any, T: number): any
	local o = {}
	for n, ch in tr do
		o[n] = curva(ch, T - (ATRASO[n] or 0))
	end
	return o
end

-- CORPO ---------------------------------------------------------------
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

-- Corpo com joelhos e cotovelos, montado com as cores, o cabelo e o rosto do craque do jogo.
local function criarCraque(pai: Instance, id: string, esc: number): any
	local dados = Config.craque(id)
	local base = Modelos.craque(id, 1)
	assert(dados and base, "craque nao existe: " .. id)
	base:PivotTo(CF())
	local pasta = Instance.new("Model")
	pasta.Name = "CraqueGigante"
	local cabeca: { BasePart } = {}
	local pele, calcao, meia, bota, camisa = Color3.fromRGB(190, 134, 92), nil, nil, nil, nil
	for _, q in base:GetDescendants() do
		if q:IsA("BasePart") and q ~= base.PrimaryPart then
			local p = q.Position
			if q.Name == "Tronco" then
				camisa = q.Color
			elseif q.Name == "Cabeca" then
				pele = q.Color
			end
			if p.Y > 3.42 and q.Name ~= "Tronco" and q.Transparency < 1 then
				table.insert(cabeca, q)
			elseif math.abs(math.abs(p.X) - 0.39) < 0.06 then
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
	camisa = camisa or dados.camisa
	calcao, meia, bota = calcao or dados.detalhe, meia or camisa, bota or Color3.fromRGB(28, 28, 38)
	local detalhe: Color3 = dados.detalhe
	local e: any = { m = pasta, lista = {}, esc = esc }
	local function prende(osso: string, tam: Vector3, cf: CFrame, cor: Color3, forma: Enum.PartType?, mat: Enum.Material?): Part
		local p = peca(pasta, tam * esc, cor, forma, mat)
		table.insert(e.lista, { p, osso, CF(cf.Position * esc) * cf.Rotation })
		return p
	end
	local BOLA = Enum.PartType.Ball
	-- quadril e tronco (cada osso tem a origem na junta de cima)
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
	for _, q in cabeca do
		local c = q:Clone()
		for _, d in c:GetDescendants() do
			if d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("ParticleEmitter") or d:IsA("Light") then
				d:Destroy()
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
	-- olhos acesos da silhueta
	e.olhos = {}
	for _, x in { -0.215, 0.215 } do
		local p = peca(pai, V(0.17, 0.3, 0.06) * esc, Color3.new(1, 1, 1), nil, Enum.Material.Neon) -- fora do modelo, senao a silhueta cobre
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		p.CastShadow, p.Transparency = false, 1
		table.insert(e.lista, { p, "Cabeca", CF(V(x, 0.6, -0.6) * esc) })
		table.insert(e.olhos, p)
	end
	base:Destroy()
	-- ossos: { nome, pai, posicao da junta no pai, nome da junta na pose }
	e.ossos = { { "Quadril", nil, V(0, 1.72, 0), "Root" }, { "Tronco", "Quadril", V(0, 0.26, 0), "Waist" }, { "Cabeca", "Tronco", V(0, 1.42, 0), "Neck" } }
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

local function posarCraque(e: any, base: CFrame, po: any, chao: number, livre: boolean?)
	local r: any, esc = {}, e.esc
	for _, o in e.ossos do
		local a = po[o[4]] or ZERO
		r[o[1]] = (if o[2] then r[o[2]] else CF()) * CF(o[3] * esc) * ANG(rad(a.X), rad(a.Y), rad(a.Z))
	end
	local c0 = base
	if not livre then -- o pe mais baixo fica sempre no chao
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
	e.cabeca = c0 * r.Cabeca * CF(0, 0.55 * esc, 0)
end

-- Copia do personagem do jogador que obedece as mesmas poses. Avatar R6 fica parado em pe.
local JUNTAS = { { "Root", "HumanoidRootPart", "LowerTorso" }, { "Waist", "LowerTorso", "UpperTorso" }, { "Neck", "UpperTorso", "Head" } }
for _, l in { "Left", "Right" } do
	for _, j in {
		{ "Shoulder", "UpperTorso", "UpperArm" }, { "Elbow", l .. "UpperArm", "LowerArm" }, { "Wrist", l .. "LowerArm", "Hand" },
		{ "Hip", "LowerTorso", "UpperLeg" }, { "Knee", l .. "UpperLeg", "LowerLeg" }, { "Ankle", l .. "LowerLeg", "Foot" },
	} do
		table.insert(JUNTAS, { l .. j[1], j[2], l .. j[3] })
	end
end
local function criarAtor(pai: Instance): any?
	local ch = jogador.Character
	local raiz = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not ch or not raiz then
		return nil
	end
	local antes = ch.Archivable
	ch.Archivable = true
	local c = ch:Clone()
	ch.Archivable = antes
	c.Name = "AtorDaCena"
	local e: any = { m = c, juntas = {}, extras = {} }
	for _, d in c:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("Highlight") or d:IsA("ParticleEmitter") or d:IsA("Trail")
			or d:IsA("Beam") or d:IsA("Light") or d:IsA("Animator") or d:IsA("ForceField") or d:IsA("Tool") then
			d:Destroy()
		end
	end
	local h = c:FindFirstChildOfClass("Humanoid")
	if h then
		h.EvaluateStateMachine, h.RequiresNeck, h.BreakJointsOnDeath = false, false, false
		h.DisplayDistanceType, h.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	local r15 = true
	for _, j in JUNTAS do
		local a, b = c:FindFirstChild(j[2]), c:FindFirstChild(j[3])
		local aa, ab = a and a:FindFirstChild(j[1] .. "RigAttachment"), b and b:FindFirstChild(j[1] .. "RigAttachment")
		if not aa or not ab then
			r15 = false
			break
		end
		table.insert(e.juntas, { j[1], a, b, (aa :: Attachment).CFrame, (ab :: Attachment).CFrame:Inverse() })
	end
	-- acessorios e o que mais estiver preso: guarda a posicao em relacao a parte do corpo em que esta
	local corpo: any = { [c:FindFirstChild("HumanoidRootPart") :: any] = true }
	for _, j in e.juntas do
		corpo[j[3]] = true
	end
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") and not corpo[d] then
			local dono: BasePart = c:FindFirstChild("HumanoidRootPart") :: BasePart
			if r15 then
				local acess = d:FindFirstAncestorOfClass("Accessory")
				local att = d:FindFirstChildOfClass("Attachment")
				local solda = d:FindFirstChildWhichIsA("Weld", true)
				dono = c:FindFirstChild("Head") :: BasePart
				if acess and solda and solda.Part1 and corpo[solda.Part1] then
					dono = solda.Part1
				elseif acess and att then
					for q in corpo do
						if q:FindFirstChild(att.Name) then
							dono = q
						end
					end
				end
			end
			table.insert(e.extras, { d, dono, dono.CFrame:ToObjectSpace(d.CFrame) })
		end
	end
	for _, d in c:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("NoCollisionConstraint") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.LocalTransparencyModifier = true, false, false, false, 0
		end
	end
	e.raiz = c:FindFirstChild("HumanoidRootPart")
	e.raiz.Transparency = 1
	e.r15 = r15
	e.altura = (h and h.HipHeight or 2) + e.raiz.Size.Y / 2
	c.Parent = pai
	return e
end
local function posarAtor(e: any, base: CFrame, po: any, chao: number)
	local r: any = { [e.raiz] = CF() }
	local c0 = base + V(0, e.altura, 0)
	if e.r15 then
		for _, j in e.juntas do
			local a = po[j[1]] or ZERO
			r[j[3]] = r[j[2]] * j[4] * ANG(rad(a.X), rad(a.Y), rad(a.Z)) * j[5]
		end
		local baixo = math.huge
		for _, n in { "LeftFoot", "RightFoot" } do
			local f = e.m:FindFirstChild(n)
			local w, s = base * r[f], f.Size / 2
			for x = -1, 1, 2 do
				for z = -1, 1, 2 do
					baixo = math.min(baixo, (w * V(s.X * x, -s.Y, s.Z * z)).Y)
				end
			end
		end
		c0 = base + V(0, chao - baixo + (if po.pula then po.pula.Y else 0), 0)
	end
	local ps, cs = {}, {}
	for q, cf in r do
		table.insert(ps, q)
		table.insert(cs, c0 * cf)
	end
	for _, x in e.extras do
		table.insert(ps, x[1])
		table.insert(cs, c0 * (r[x[2]] or CF()) * x[3])
	end
	workspace:BulkMoveTo(ps, cs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- POSES ---------------------------------------------------------------
local GIGANTE = trilhas({
	-- subindo, punhos embaixo, queixo no peito
	{ t = 0, Root = V(), Waist = V(-14, 0, 0), Neck = V(-26, 0, 0), RightShoulder = V(4, 0, 12), RightElbow = V(16, 0, 0), LeftShoulder = V(4, 0, -12), LeftElbow = V(16, 0, 0), LeftHip = V(2, 0, -8), LeftKnee = V(-4, 0, 0), RightHip = V(2, 0, 8), RightKnee = V(-4, 0, 0) },
	{ t = 3.4, Root = V(), Waist = V(-9, 3, 0), Neck = V(-22, -5, 2), RightShoulder = V(8, 0, 16), RightElbow = V(26, 0, 0), LeftShoulder = V(2, 0, -16), LeftElbow = V(22, 0, 0), LeftHip = V(3, 0, -9), LeftKnee = V(-6, 0, 0), RightHip = V(3, 0, 9), RightKnee = V(-6, 0, 0) },
	-- levanta o rosto quando os olhos acendem e se encolhe antes de explodir
	{ t = 4.75, Root = V(), Waist = V(-6, 0, 0), Neck = V(-6, 0, 0), RightShoulder = V(-6, 0, 20), RightElbow = V(34, 0, 0), LeftShoulder = V(-6, 0, -20), LeftElbow = V(34, 0, 0), LeftHip = V(6, 0, -10), LeftKnee = V(-12, 0, 0), RightHip = V(6, 0, 10), RightKnee = V(-12, 0, 0) },
	{ t = 5.45, Root = V(-6, 0, 0), Waist = V(-22, 0, 0), Neck = V(-10, 0, 0), RightShoulder = V(40, 0, 10), RightElbow = V(80, 0, 0), LeftShoulder = V(40, 0, -10), LeftElbow = V(80, 0, 0), LeftHip = V(22, 0, -12), LeftKnee = V(-34, 0, 0), RightHip = V(22, 0, 12), RightKnee = V(-34, 0, 0) },
	-- explode: bracos abertos para o alto
	{ t = 5.95, Root = V(4, 0, 0), Waist = V(16, 0, 0), Neck = V(14, 0, 0), RightShoulder = V(24, 0, 128), RightElbow = V(18, 0, 0), LeftShoulder = V(24, 0, -128), LeftElbow = V(18, 0, 0), LeftHip = V(-4, 0, -16), LeftKnee = V(-4, 0, 0), RightHip = V(-4, 0, 16), RightKnee = V(-4, 0, 0) },
	{ t = 6.9, Root = V(2, 4, 0), Waist = V(12, 6, 0), Neck = V(8, 4, 3), RightShoulder = V(20, 0, 116), RightElbow = V(34, 0, 0), LeftShoulder = V(20, 0, -120), LeftElbow = V(28, 0, 0), LeftHip = V(-2, 0, -15), LeftKnee = V(-6, 0, 0), RightHip = V(-2, 0, 15), RightKnee = V(-6, 0, 0) },
	{ t = 8.2, Root = V(0, -4, 0), Waist = V(2, -5, 0), Neck = V(-8, -4, 0), RightShoulder = V(10, 0, 40), RightElbow = V(50, 0, 0), LeftShoulder = V(6, 0, -44), LeftElbow = V(46, 0, 0), LeftHip = V(4, 0, -14), LeftKnee = V(-10, 0, 0), RightHip = V(4, 0, 14), RightKnee = V(-10, 0, 0) },
	-- abaixa e apoia a mao no joelho para olhar o jogador
	{ t = 9.5, Root = V(-26, 0, 0), Waist = V(-34, 6, 3), Neck = V(30, -4, 5), RightShoulder = V(66, 0, 20), RightElbow = V(26, 0, 0), LeftShoulder = V(26, 0, -34), LeftElbow = V(62, 0, 0), LeftHip = V(84, 0, -20), LeftKnee = V(-84, 0, 0), RightHip = V(78, 0, 20), RightKnee = V(-82, 0, 0) },
	{ t = 10.7, Root = V(-27, 0, 0), Waist = V(-36, -4, -3), Neck = V(32, 6, -8), RightShoulder = V(68, 0, 20), RightElbow = V(24, 0, 0), LeftShoulder = V(30, 0, -34), LeftElbow = V(56, 0, 0), LeftHip = V(86, 0, -20), LeftKnee = V(-86, 0, 0), RightHip = V(80, 0, 20), RightKnee = V(-84, 0, 0) },
	-- levanta com pose de craque
	{ t = 11.7, Root = V(-6, 0, 0), Waist = V(-4, 10, 0), Neck = V(2, -10, 0), RightShoulder = V(24, 0, 34), RightElbow = V(60, 0, 0), LeftShoulder = V(20, 0, -34), LeftElbow = V(60, 0, 0), LeftHip = V(16, 0, -14), LeftKnee = V(-24, 0, 0), RightHip = V(16, 0, 14), RightKnee = V(-24, 0, 0) },
	{ t = 12.8, Root = V(0, 8, 0), Waist = V(6, 8, 2), Neck = V(0, -8, 6), RightShoulder = V(8, 0, 26), RightElbow = V(48, 0, 0), LeftShoulder = V(8, 0, -28), LeftElbow = V(48, 0, 0), LeftHip = V(0, 0, -13), LeftKnee = V(-6, 0, 0), RightHip = V(0, 0, 13), RightKnee = V(-6, 0, 0) },
	{ t = 13.5, Root = V(-6, 0, 0), Waist = V(-14, 0, 0), Neck = V(-6, 0, 0), RightShoulder = V(50, 0, 14), RightElbow = V(80, 0, 0), LeftShoulder = V(50, 0, -14), LeftElbow = V(80, 0, 0), LeftHip = V(18, 0, -14), LeftKnee = V(-30, 0, 0), RightHip = V(18, 0, 14), RightKnee = V(-30, 0, 0) },
	-- final: braco direito para o ceu e o esquerdo aberto
	{ t = 14.3, Root = V(2, -4, 0), Waist = V(10, -6, -3), Neck = V(10, 4, -4), RightShoulder = V(22, 0, 158), RightElbow = V(6, 0, 0), LeftShoulder = V(10, 0, -78), LeftElbow = V(26, 0, 0), LeftHip = V(-2, 0, -17), LeftKnee = V(-6, 0, 0), RightHip = V(-2, 0, 17), RightKnee = V(-6, 0, 0) },
	{ t = 17, Root = V(2, 4, 0), Waist = V(8, 5, 2), Neck = V(8, -4, 4), RightShoulder = V(20, 0, 152), RightElbow = V(12, 0, 0), LeftShoulder = V(14, 0, -84), LeftElbow = V(32, 0, 0), LeftHip = V(-1, 0, -17), LeftKnee = V(-8, 0, 0), RightHip = V(-1, 0, 17), RightKnee = V(-8, 0, 0) },
})
local PARADO = { LeftHip = V(3, 0, -5), LeftKnee = V(-7, 0, 0), LeftAnkle = V(4, 0, 0), RightHip = V(3, 0, 6), RightKnee = V(-7, 0, 0), RightAnkle = V(4, 0, 0) }
local function comPernas(q: any): any
	for n, v in PARADO do
		q[n] = q[n] or v
	end
	return q
end
local ATOR = trilhas({
	comPernas({ t = 0, Waist = V(0, 0, 0), Neck = V(0, 0, 0), RightShoulder = V(4, 0, 9), RightElbow = V(14, 0, 0), LeftShoulder = V(4, 0, -9), LeftElbow = V(14, 0, 0), pula = V() }),
	comPernas({ t = 0.75, Waist = V(2, 14, 0), Neck = V(6, 36, 0), RightShoulder = V(20, 0, 14), RightElbow = V(44, 0, 0), LeftShoulder = V(14, 0, -14), LeftElbow = V(40, 0, 0), pula = V() }),
	comPernas({ t = 1.5, Waist = V(2, -16, 0), Neck = V(6, -40, 0), RightShoulder = V(26, 0, 18), RightElbow = V(56, 0, 0), LeftShoulder = V(26, 0, -18), LeftElbow = V(56, 0, 0), pula = V() }),
	comPernas({ t = 2.6, Waist = V(-4, 0, 0), Neck = V(-10, 0, 0), RightShoulder = V(20, 0, 26), RightElbow = V(50, 0, 0), LeftShoulder = V(20, 0, -26), LeftElbow = V(50, 0, 0), pula = V() }),
	-- sente alguem atras e vira
	comPernas({ t = 4.3, Waist = V(4, 26, 0), Neck = V(20, 52, 0), RightShoulder = V(30, 0, 34), RightElbow = V(60, 0, 0), LeftShoulder = V(26, 0, -34), LeftElbow = V(60, 0, 0), pula = V() }),
	-- 5,6: susto com pulo para tras (aqui ele ja esta virado para o gigante)
	{ t = 5.55, Waist = V(-10, 0, 0), Neck = V(26, 0, 0), RightShoulder = V(40, 0, 30), RightElbow = V(70, 0, 0), LeftShoulder = V(40, 0, -30), LeftElbow = V(70, 0, 0), LeftHip = V(30, 0, -8), LeftKnee = V(-50, 0, 0), LeftAnkle = V(20, 0, 0), RightHip = V(30, 0, 8), RightKnee = V(-50, 0, 0), RightAnkle = V(20, 0, 0), pula = V() },
	{ t = 5.85, Waist = V(16, 0, 0), Neck = V(26, 0, 0), RightShoulder = V(130, 0, 70), RightElbow = V(20, 0, 0), LeftShoulder = V(130, 0, -70), LeftElbow = V(20, 0, 0), LeftHip = V(40, 0, -24), LeftKnee = V(-60, 0, 0), LeftAnkle = V(), RightHip = V(24, 0, 24), RightKnee = V(-70, 0, 0), RightAnkle = V(), pula = V(0, 2.2, 0) },
	{ t = 6.25, Waist = V(-20, 0, 0), Neck = V(40, 0, 0), RightShoulder = V(20, 0, 56), RightElbow = V(30, 0, 0), LeftShoulder = V(20, 0, -56), LeftElbow = V(30, 0, 0), LeftHip = V(50, 0, -14), LeftKnee = V(-80, 0, 0), LeftAnkle = V(30, 0, 0), RightHip = V(50, 0, 14), RightKnee = V(-80, 0, 0), RightAnkle = V(30, 0, 0), pula = V() },
	comPernas({ t = 7.2, Waist = V(12, 0, 0), Neck = V(38, 0, 0), RightShoulder = V(8, 0, 20), RightElbow = V(26, 0, 0), LeftShoulder = V(8, 0, -20), LeftElbow = V(26, 0, 0), pula = V() }),
	comPernas({ t = 9, Waist = V(16, 0, 0), Neck = V(34, 0, 0), RightShoulder = V(20, 0, 28), RightElbow = V(56, 0, 0), LeftShoulder = V(20, 0, -28), LeftElbow = V(56, 0, 0), pula = V() }),
	comPernas({ t = 10.8, Waist = V(14, 4, 0), Neck = V(36, 4, 4), RightShoulder = V(14, 0, 22), RightElbow = V(40, 0, 0), LeftShoulder = V(14, 0, -22), LeftElbow = V(40, 0, 0), pula = V() }),
})

-- CENA ----------------------------------------------------------------
local ativa: any = nil

local SONS = {
	coracao = "rbxassetid://6202853067", crescente = "rbxassetid://94077390731779", impacto = "rbxassetid://119977062667102", torcida = "rbxassetid://132079977802654",
	batida = "rbxassetid://9119327493", disjuntor = "rbxassetid://9116673771", vento = "rbxassetid://80984744279155",
	grave = "rbxasset://sounds/bass.wav", passo = "rbxasset://sounds/action_jump_land.mp3", clique = "rbxassetid://88442833509532",
}

local function emissor(pai: Instance, pos: Vector3, props: any): ParticleEmitter
	local p = peca(pai, V(1, 1, 1), Color3.new())
	p.Transparency, p.CFrame = 1, CF(pos)
	local e = Instance.new("ParticleEmitter")
	e.Rate, e.EmissionDirection = 0, Enum.NormalId.Top
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = p
	return e
end

local function comMilhar(n: number): string
	local s = tostring(math.floor(n + 0.5)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end

function Cena.rodando(): boolean
	return ativa ~= nil
end

function Cena.parar()
	local s = ativa
	if not s then
		return
	end
	ativa = nil
	RunService:UnbindFromRenderStep("CenaGigante")
	for _, c in s.conexoes do
		c:Disconnect()
	end
	for a, props in s.guardado do
		for k, v in props do
			pcall(function()
				a[k] = v
			end)
		end
	end
	s.pasta:Destroy()
	s.gui:Destroy()
	s.sons:Destroy()
	s.cor:Destroy()
	if s.comCamera then
		local cam = workspace.CurrentCamera
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, s.fov
	end
end

function Cena.textos(mostrar: boolean?)
	if ativa then
		ativa.textos = if mostrar == nil then not ativa.textos else mostrar
	end
end

-- comCamera = true: camera de cinema. false: so a animacao, para filmar com a sua propria camera; o craque fica na pose final ate parar.
function Cena.tocar(comCamera: boolean, aoFim: (() -> ())?): (boolean, string?)
	if ativa then
		return false, "ja esta rodando"
	end
	local ch = jogador.Character
	local raiz = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not ch or not raiz then
		return false, "sem personagem"
	end
	local dados = Config.craque(Cena.CRAQUE)
	local L = Areas.localChute(Areas.areaEm(raiz.Position))
	if ((raiz.Position - L) * V(1, 0, 1)).Magnitude > 320 then
		return false, "longe do estadio"
	end
	local filtro = RaycastParams.new()
	filtro.FilterDescendantsInstances = { ch }
	local toque = workspace:Raycast(L + V(4, 12, 3), V(0, -40, 0), filtro)
	local Y0 = if toque then toque.Position.Y else L.Y
	local O = V(L.X, Y0, L.Z)
	local G = O + V(0, 0, -Cena.FUNDO)
	local esc = Cena.ESCALA
	local ALT = 5.05 * esc -- altura dele

	local pasta = Instance.new("Folder")
	pasta.Name = "CenaGigante"
	pasta.Parent = workspace
	local s: any = { pasta = pasta, conexoes = {}, guardado = {}, comCamera = comCamera, textos = true, fov = workspace.CurrentCamera.FieldOfView }
	local function guarda(obj: any, props: { string })
		s.guardado[obj] = s.guardado[obj] or {}
		for _, k in props do
			if s.guardado[obj][k] == nil then
				s.guardado[obj][k] = obj[k]
			end
		end
	end

	local gig = criarCraque(pasta, Cena.CRAQUE, esc)
	local ator = criarAtor(pasta)
	local contorno = Instance.new("Highlight")
	contorno.FillColor, contorno.OutlineTransparency, contorno.FillTransparency = Color3.new(), 1, 0
	contorno.DepthMode, contorno.Adornee = Enum.HighlightDepthMode.Occluded, gig.m
	contorno.Parent = pasta

	-- raios girando atras dele
	local raioPeca, raioRoda = AberturaOvo.raios(G + V(0, ALT * 0.52, -34), CORES[1][2], ALT * 3.1, pasta)
	local raioGui = raioRoda.Parent :: BillboardGui
	raioGui.Brightness = 3
	local raios: { Frame } = {}
	for _, r in raioRoda:GetChildren() do
		if r:IsA("Frame") then
			table.insert(raios, r)
		end
	end

	-- aneis no chao: portal de onde ele sobe e ondas
	local function novoAnel(cor: Color3): any
		local a = {}
		for i = 1, 48 do
			local p = peca(pasta, V(1, 1, 1), cor, nil, Enum.Material.Neon)
			p.CastShadow = false
			a[i] = p
		end
		return a
	end
	local function anel(a: any, cf: CFrame, r: number, g: number, transp: number, cor: Color3?)
		local ps, cs = table.create(48), table.create(48)
		for i, p in a do
			ps[i] = p
			if transp >= 1 or r <= 0 then
				cs[i] = LONGE
			else
				cs[i] = cf * ANG(0, i / 48 * 2 * pi, 0) * CF(r, 0, 0)
				p.Size, p.Transparency = V(g, g * 0.5, 2 * pi * r / 48 * 1.05), transp
				if cor then
					p.Color = cor
				end
			end
		end
		workspace:BulkMoveTo(ps, cs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local portal, onda1, onda2, onda3 = novoAnel(CORES[1][2]), novoAnel(Color3.new(1, 1, 1)), novoAnel(CORES[4][2]), novoAnel(Color3.fromRGB(255, 225, 90))
	local poco = peca(pasta, V(1, 60, 60), Color3.new(), Enum.PartType.Cylinder, Enum.Material.Neon)
	poco.CastShadow = false

	local NS, NR, CS = NumberSequence.new, NumberRange.new, ColorSequence.new
	local poeira = emissor(pasta, G + V(0, 2, 0), { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = CS(Color3.fromRGB(150, 130, 220)), Size = NS(9, 28), Transparency = NS(0.4, 1), Lifetime = NR(1.1, 2.2), Speed = NR(24, 58), SpreadAngle = Vector2.new(86, 86), Drag = 2, LightEmission = 0.2 })
	local brasa = emissor(pasta, G + V(0, 1, 0), { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = CS(CORES[1][2]), Size = NS(1.6, 0), Lifetime = NR(1.4, 2.8), Speed = NR(26, 60), SpreadAngle = Vector2.new(50, 50), Drag = 1, LightEmission = 1, Brightness = 3 })
	local festa = {}
	for _, x in { -34, 34 } do
		table.insert(festa, emissor(pasta, O + V(x, 6, -44), { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = CS(Color3.fromRGB(255, 225, 90), CORES[4][2]), Size = NS(2.4, 0.3), Lifetime = NR(2.4, 4.4), Speed = NR(50, 100), SpreadAngle = Vector2.new(38, 38), Acceleration = V(0, -26, 0), Drag = 0.8, LightEmission = 1, Brightness = 2 }))
	end

	-- luzes de cinema no jogador
	local function lampada(cor: Color3, brilho: number, alcance: number): (Part, PointLight)
		local p = peca(pasta, V(0.2, 0.2, 0.2), cor)
		p.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range = cor, brilho, alcance
		l.Parent = p
		return p, l
	end
	local chave, chaveLuz = lampada(Color3.fromRGB(255, 236, 220), 0, 18)
	local contra, contraLuz = lampada(CORES[1][2], 0, 22)
	local rosto, rostoLuz = lampada(Color3.fromRGB(255, 240, 225), 0, 60) -- clareia o rosto do gigante
	rostoLuz.Shadows = false
	chave.CFrame, contra.CFrame = CF(O + V(4, 6, 7)), CF(O + V(-3, 5, -6))

	-- luz do mundo
	guarda(Lighting, { "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation" })
	local luz0 = table.clone(s.guardado[Lighting])
	local dof: DepthOfFieldEffect? = nil
	for _, d in Lighting:GetChildren() do
		if d:IsA("DepthOfFieldEffect") then
			dof = d
			guarda(d, { "Enabled" })
		elseif d:IsA("BlurEffect") then
			guarda(d, { "Enabled" })
			d.Enabled = false
		end
	end
	s.cor = Instance.new("ColorCorrectionEffect")
	s.cor.Name = "CorDaCena"
	s.cor.Parent = Lighting

	-- tela
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "TelaCenaGigante", true, 900, false
	s.gui = gui
	local function texto(y: number, alt: number, cor: Color3): (TextLabel, UIScale)
		local t = Instance.new("TextLabel")
		t.AnchorPoint, t.Position, t.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, y), UDim2.fromScale(0.92, alt)
		t.BackgroundTransparency, t.TextScaled, t.RichText, t.TextColor3 = 1, true, true, cor
		t.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		t.Text, t.Visible = "", false
		local st = Instance.new("UIStroke")
		st.Thickness, st.Color, st.LineJoinMode = 5, Color3.fromRGB(10, 6, 26), Enum.LineJoinMode.Round
		st.Parent = t
		local e = Instance.new("UIScale")
		e.Parent = t
		t.Parent = gui
		return t, e
	end
	local conta, contaEsc = texto(0.8, 0.075, Color3.new(1, 1, 1))
	local nome, nomeEsc = texto(0.79, 0.085, Color3.new(1, 1, 1))
	local linha = texto(0.86, 0.042, CORES[4][2])
	nome.Text = string.upper(dados.nome)
	linha.Text = "SECRET  •  1 in " .. comMilhar(dados.umEm):gsub(",", "<b>,</b>") -- o <b> impede o Tradutor de trocar a virgula por ponto
	local clarao = Instance.new("Frame")
	clarao.Size, clarao.BackgroundColor3, clarao.BackgroundTransparency, clarao.BorderSizePixel = UDim2.fromScale(1, 1), Color3.new(1, 1, 1), 1, 0
	clarao.Parent = gui
	gui.Parent = jogador:WaitForChild("PlayerGui")

	-- sons, pelo mesmo volume de Efeitos do jogo
	s.sons = Instance.new("Folder")
	s.sons.Name = "SonsCenaGigante"
	s.sons.Parent = SoundService
	local central = SoundService:FindFirstChild("EfeitosChuteDeAura")
	local saida: Instance? = central and central:FindFirstChild("Efeitos")
	if not saida then
		saida = Instance.new("AudioDeviceOutput")
		saida.Parent = s.sons
	end
	local tocadores: any = {}
	for n, id in SONS do
		tocadores[n] = { i = 0 }
		for k = 1, 3 do
			local a = Instance.new("AudioPlayer")
			a.Name, a.Asset, a.Volume = n, id, 0
			a.Parent = s.sons
			local w = Instance.new("Wire")
			w.SourceInstance, w.TargetInstance = a, saida :: Instance
			w.Parent = a
			tocadores[n][k] = a
		end
	end
	local function som(n: string, vol: number, vel: number?, dura: number?)
		local g = tocadores[n]
		g.i = g.i % 3 + 1
		local a: AudioPlayer = g[g.i]
		a.PlaybackSpeed, a.Volume, a.TimePosition = vel or 1, vol, 0
		a:Play()
		if dura then
			task.delay(dura, function()
				for k = 1, 10 do
					a.Volume = vol * (1 - k / 10)
					task.wait(0.03)
				end
				a:Stop()
			end)
		end
	end

	-- esconde o personagem de verdade, os pets, a bola do jogo e as telas
	guarda(raiz, { "Anchored" })
	raiz.Anchored = true
	local escondidos: { any } = { ch, workspace:FindFirstChild("ChuteDeAuraLocal") }
	-- varais de bandeirinhas: ficariam na frente do rosto dele
	local area = Areas.areaEm(raiz.Position)
	local campos = workspace:FindFirstChild("ChuteDeAuraAreas")
	local campo: any = if area == 1 then workspace:FindFirstChild("ChuteDeAuraArena") else campos and campos:FindFirstChild("Campo" .. area)
	local varais = campo and campo:FindFirstChild("Varais", true)
	if varais then
		table.insert(escondidos, varais)
	end
	local pg = jogador:FindFirstChildOfClass("PlayerGui") :: PlayerGui
	local function some(soAuras: boolean?)
		for _, grupo in (if soAuras then { workspace:FindFirstChild("AurasLocais") } else escondidos) :: { any } do
			for _, d in grupo:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					guarda(d, { "LocalTransparencyModifier" })
					d.LocalTransparencyModifier = 1
				elseif soAuras and (d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail")) then -- a aura se religa e solta particulas sozinha
					guarda(d, { "LocalTransparencyModifier" })
					d.LocalTransparencyModifier = 1
				elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") or d:IsA("Highlight") or d:IsA("BillboardGui") then
					if d.Enabled then
						guarda(d, { "Enabled" })
						d.Enabled = false
					end
				end
			end
		end
	end
	local function semTelas() -- algumas telas do jogo se religam sozinhas: precisa ser a cada quadro
		for _, g in pg:GetChildren() do
			if g:IsA("ScreenGui") and g ~= gui and g.Name ~= "Freecam" and g.Enabled then
				if not s.guardado[g] then
					table.insert(s.conexoes, g:GetPropertyChangedSignal("Enabled"):Connect(function()
						if ativa == s and g.Enabled then
							g.Enabled = false
						end
					end))
				end
				guarda(g, { "Enabled" })
				g.Enabled = false
			end
		end
	end
	some()

	-- eventos com hora marcada
	local tremor = { t = -10, f = 0 }
	local function treme(T: number, f: number)
		tremor.t, tremor.f = T, f
	end
	local avisos: { any } = {
		{ 0.02, function() som("coracao", 0.5, 0.9, 5) end },
		{ T_APAGA, function() som("disjuntor", 0.6, 0.8, 0.5) som("grave", 0.6, 0.6, 1) end },
		{ T_SOBE, function() som("crescente", 0.55, 0.78, 4.4) som("grave", 0.8, 0.5, 1.6) poeira:Emit(22) brasa:Emit(40) end },
		{ T_OLHOS, function() som("disjuntor", 0.7, 0.6, 0.6) som("batida", 0.5, 0.55, 0.6) end },
		{ T_LUZ, function() som("impacto", 0.62, 0.95, 3) som("torcida", 0.5, 1, 6) som("batida", 0.4, 0.6, 0.7) poeira:Emit(40) treme(T_LUZ, 1.6) end },
		{ 8.5, function() som("vento", 0.5, 0.55, 1.4) end },
		{ 9.45, function() som("grave", 0.7, 0.55, 1) som("passo", 0.7, 0.5, 0.6) treme(9.45, 0.4) end },
		{ T_ROSTO, function() som("vento", 0.45, 0.8, 0.8) end },
		{ T_VOO + 0.1, function() som("vento", 0.7, 0.6, 1.6) end },
		{ 13.95, function() som("impacto", 0.48, 1.1, 2.4) som("torcida", 0.55, 1.05, 6) for _, f in festa do f:Emit(90) end treme(13.95, 0.7) end },
		{ 15.2, function() for _, f in festa do f:Emit(50) end end },
	}
	for i, q in CORES do
		table.insert(avisos, { T_CONTA + q[1], function()
			som("batida", 0.5 + 0.08 * i, 0.6 + 0.07 * i, 0.6)
			som("grave", 0.55, 0.65 + 0.08 * i, 0.8)
			treme(T_CONTA + q[1], 0.12 + 0.05 * i)
			brasa.Color = CS(q[2])
			brasa:Emit(26)
		end })
	end
	do
		local t = 0
		while t < 4 do
			local tt = t
			table.insert(avisos, { T_CONTA + tt, function() som("clique", 0.16 + 0.03 * tt, 0.8 + 0.2 * tt, 0.06) end })
			t += 0.17 - 0.028 * t
		end
	end
	table.sort(avisos, function(a, b) return a[1] < b[1] end)
	local proximo = 1

	-- CAMERA: tomadas com caminho curvo; dentro de cada uma ela nunca para
	local TOMADAS: { any } = {
		{ -- rosto do jogador, recua e revela a silhueta atras
			ate = T_LUZ + 0.35,
			pos = { { 0, V(2.6, 3.0, 7.4) }, { 1.3, V(1.7, 2.2, 8.4) }, { 3.2, V(-1.4, 1.2, 11.5) }, { 5.5, V(0, 1.0, 17.5) }, { 6.2, V(0.6, 1.1, 19) } },
			mira = { { 0, V(0, 3.3, 0) }, { 1.3, V(0, 4.2, -4) }, { 3.2, V(0, 22, -46) }, { 5.5, V(0, 33, -56) }, { 6.2, V(0, 35, -56) } },
			fov = { { 0, 46 }, { 1.3, 50 }, { 3.2, 70 }, { 5.5, 79 }, { 6.2, 74 } },
		},
		{ -- corre rente ao chao pelos pes dele e sobe olhando para cima
			ate = T_ABAIXA,
			pos = { { 5.95, V(-37, 5, -16) }, { 7.1, V(-20, 9, -8) }, { 8.3, V(16, 15, -4) } },
			mira = { { 5.95, V(-4, 30, -66) }, { 7.1, V(0, 54, -66) }, { 8.3, V(0, 60, -66) } },
			fov = { { 5.95, 82 }, { 7.1, 76 }, { 8.3, 72 } },
		},
		{ -- por tras do jogador, o rosto enorme desce ate ele
			ate = T_ROSTO,
			pos = { { 8.3, V(5.2, 2.2, 11) }, { 9.6, V(3.2, 1.8, 9.4) }, { 11, V(-2.4, 2.0, 8.8) } },
			mistura = { { 8.3, 0.86 }, { 9.6, 0.8 }, { 11, 0.78 } }, alvo = V(0, 4, 0),
			fov = { { 8.3, 76 }, { 9.6, 70 }, { 11, 66 } },
		},
		{ -- rosto de perto, em arco: angulo, altura, distancia
			ate = T_VOO,
			orbita = { { 11, V(-38, -5, 50) }, { 12, V(-2, -2, 44) }, { 13, V(30, 1, 40) } },
			fov = { { 11, 52 }, { 13, 46 } },
		},
		{ -- voa para tras e mostra o estadio inteiro
			ate = math.huge,
			pos = { { 13, V(4, 66, -14) }, { 14, V(-20, 78, 26) }, { 15.4, V(-34, 100, 78) }, { 17, V(-40, 112, 104) } },
			mira = { { 13, V(0, 72, -66) }, { 14, V(0, 58, -66) }, { 15.4, V(0, 46, -66) }, { 17, V(0, 44, -66) } },
			fov = { { 13, 60 }, { 14, 74 }, { 15.4, 66 }, { 17, 60 } },
		},
	}

	local cam = workspace.CurrentCamera
	local inicio, ultimoSome = os.clock(), 0
	local function quadro()
		local T = Cena.CONGELA or (os.clock() - inicio) -- CONGELA: segundo parado, para conferir uma pose
		if comCamera and T > Cena.TOTAL then
			Cena.parar()
			if aoFim then
				aoFim()
			end
			return
		end
		if not ch.Parent or not raiz.Parent then
			Cena.parar()
			return
		end
		while avisos[proximo] and T >= avisos[proximo][1] do
			if T - avisos[proximo][1] < 0.4 then
				avisos[proximo][2]()
			end
			proximo += 1
		end
		if os.clock() - ultimoSome > 0.25 then -- pega pets e telas que aparecerem no meio
			ultimoSome = os.clock()
			some()
		end
		semTelas()
		some(true) -- a aura do jogador

		-- cor da vez e batida dela
		local n, cor, pul = T - T_CONTA, CORES[1][2], 0
		for _, q in CORES do
			if n >= q[1] then
				cor, pul = q[2], exp(-(n - q[1]) * 4)
			end
		end
		local aceso = clamp((T - T_LUZ) / 0.1, 0, 1)
		local pisca = if T > T_LUZ - 0.32 and T < T_LUZ and sin(T * 75) > 0.1 then 0.35 else 0
		local escuro = suave(T, T_APAGA - 0.08, T_APAGA + 0.1) * (1 - aceso) * (1 - pisca)

		-- luz do mundo
		Lighting.Brightness = luz0.Brightness * (1 - escuro)
		Lighting.Ambient = (luz0.Ambient :: Color3):Lerp(Color3.fromRGB(16, 12, 32), escuro)
		Lighting.OutdoorAmbient = (luz0.OutdoorAmbient :: Color3):Lerp(Color3.fromRGB(16, 12, 32), escuro)
		Lighting.ExposureCompensation = luz0.ExposureCompensation - 1.9 * escuro + 0.7 * aceso * exp(-(T - T_LUZ) * 5)
		s.cor.Contrast, s.cor.Saturation = 0.1 + 0.08 * escuro, 0.12
		chaveLuz.Brightness = 1.2 + 5 * escuro
		contraLuz.Color, contraLuz.Brightness = cor, escuro * (5 + 8 * pul)

		-- gigante
		local po = poseEm(GIGANTE, T)
		local final = suave(T, 14.6, 16)
		po.Waist += V(1.3 * sin(T * 1.7), 0, 0.6 * sin(T * 1.1))
		po.Neck += V(1.2 * sin(T * 1.7 + 0.8), 1.6 * sin(T * 0.8) * (1 + final), 0)
		po.LeftShoulder += V(0, 0, 2 * sin(T * 1.7 + 0.5))
		po.RightShoulder += V(0, 0, 2 * sin(T * 1.7) + final * 5 * sin(T * 2.3))
		-- sola sempre plana no chao
		for _, l in { "Left", "Right" } do
			local q, j, r = po[l .. "Hip"], po[l .. "Knee"], po.Root
			po[l .. "Ankle"] = V(-(q.X + j.X + r.X), 0, -q.Z)
		end
		local sobe = suave(T, T_SOBE - 0.35, 5.1)
		po.pula = V(0, -ALT * 1.06 * (1 - sobe) + 5 * math.max(0, sin(clamp((T - 5.5) / 0.55, 0, 1) * pi)), 0)
		posarCraque(gig, CF(G) * ANG(0, pi, 0), po, Y0)
		rosto.CFrame, rostoLuz.Brightness = gig.cabeca * CF(6, 3, -30), (if luz0.Brightness > 1.6 then 0.5 else 1.7) * aceso -- de dia precisa de menos
		contorno.Enabled = aceso < 1
		contorno.FillTransparency = pisca
		contorno.OutlineColor = cor
		contorno.OutlineTransparency = 1 - suave(T, T_SOBE, T_SOBE + 0.6) * (0.75 + 0.25 * pul)
		local olho = suave(T, T_OLHOS, T_OLHOS + 0.12) * (1 - aceso)
		for _, p in gig.olhos do
			p.Transparency, p.Color = 1 - olho, cor:Lerp(Color3.new(1, 1, 1), 0.35)
		end

		-- raios
		local forcaRaio = suave(T, T_SOBE, T_SOBE + 1) * (1 - 0.55 * aceso) * (1 - suave(T, 7.4, 8.2)) + 0.4 * suave(T, 13.9, 14.4)
		raioGui.Enabled = forcaRaio > 0.01
		raioGui.Brightness = 3 + 9 * escuro
		raioRoda.Rotation = T * 22 + 30 * pul
		for i, r in raios do
			local c = if aceso > 0 then CORES[4][2] else cor
			r.BackgroundColor3 = (if i % 2 == 1 then c else c:Lerp(Color3.new(), 0.4)):Lerp(Color3.new(1, 1, 1), 0.35 * pul * (1 - aceso))
			r.BackgroundTransparency = 1 - forcaRaio * (0.6 + 0.35 * pul)
		end

		-- chao: portal e ondas
		local sumiu = suave(T, 5.6, 6.6)
		local rp = 30 * suave(T, T_SOBE - 0.4, T_SOBE + 0.5)
		anel(portal, CF(G + V(0, 0.35, 0)) * ANG(0, T * 0.6, 0), rp + 1.5 * pul, 1.5 + 1.5 * pul, sumiu, cor)
		poco.Size = V(0.3, math.max(rp * 2, 0.1), math.max(rp * 2, 0.1))
		poco.Transparency = sumiu
		poco.CFrame = if rp > 0.1 and sumiu < 1 then CF(G + V(0, 0.1, 0)) * ANG(0, 0, pi / 2) else LONGE
		local function onda(a: any, t0: number, dura: number, raio: number, grossura: number)
			local k = (T - t0) / dura
			if k <= 0 or k >= 1 then
				anel(a, CF(), 0, 0, 1)
			else
				anel(a, CF(G + V(0, 1, 0)), raio * (1 - (1 - k) ^ 3), grossura * (1 - k) ^ 1.3 + 0.1, k * k * 0.85)
			end
		end
		onda(onda1, T_LUZ, 0.9, 74, 3) -- param antes da camera
		onda(onda2, T_LUZ + 0.12, 1.3, 80, 2)
		onda(onda3, 13.95, 1.5, 190, 5)

		-- jogador: de frente para a camera; vira para o gigante antes da explosao
		if ator then
			local pa = poseEm(ATOR, T)
			pa.Waist += V(1.2 * sin(T * 2.3), 0, 0)
			pa.Neck += V(-0.6 * sin(T * 2.3), 2 * sin(T * 1.1), 0)
			posarAtor(ator, CF(O + V(0, 0, suave(T, 5.6, 6.2) * 1.6)) * ANG(0, pi * (1 + suave(T, 4.5, 5.3)), 0), pa, Y0)
		end

		-- textos
		local v = clamp(n / 4, 0, 1)
		conta.Visible = s.textos and T > T_CONTA and T < T_LUZ + 1.7
		if conta.Visible then
			local valor = if v >= 1 then dados.umEm else math.max(1, dados.umEm ^ v)
			conta.Text = ('1 in <font color="#%s">%s</font>'):format(cor:ToHex(), comMilhar(valor))
			contaEsc.Scale = 1 + 0.22 * pul + (if v >= 1 then 0.3 * exp(-(n - 4) * 6) else 0) + (if aceso > 0 then 0.25 * exp(-(T - T_LUZ) * 6) else 0)
		end
		local mostraNome = (T > 9.6 and T < T_VOO - 0.05) or T > 14.1
		nome.Visible, linha.Visible = s.textos and mostraNome, s.textos and mostraNome
		if mostraNome then
			nomeEsc.Scale = 1 + 0.35 * exp(-(T - (if T > 14 then 14.1 else 9.6)) * 9)
		end
		clarao.BackgroundTransparency = if T >= T_LUZ then 1 - 0.55 * exp(-(T - T_LUZ) * 7) else 1

		-- camera
		if comCamera then
			local tomada = TOMADAS[#TOMADAS]
			for _, q in TOMADAS do
				if T < q.ate then
					tomada = q
					break
				end
			end
			local cab = gig.cabeca.Position
			local pos, mira
			if tomada.orbita then
				local o = curva(tomada.orbita, T)
				local a = rad(o.X)
				pos = cab + V(o.Z * sin(a), o.Y, o.Z * cos(a))
				mira = cab + V(0, 0.03 * ALT, 0)
			else
				pos = O + curva(tomada.pos, T)
				mira = if tomada.mistura then (O + tomada.alvo):Lerp(cab, curva(tomada.mistura, T)) else O + curva(tomada.mira, T)
			end
			local f = tremor.f * exp(-math.max(T - tremor.t, 0) * 3.2) + 0.03 + 0.4 * escuro * sobe * (1 - sobe)
			local function r(i: number): number
				return math.noise(T * 11, i * 7.3) * f
			end
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CFrame.lookAt(pos + V(r(1), r(2), r(3)), mira + V(r(4), r(5), 0) * 1.5) * ANG(0, 0, rad(r(6) * 1.6))
			cam.FieldOfView = clamp(curva(tomada.fov, T) - 2.5 * pul * (1 - aceso) + 9 * aceso * exp(-(T - T_LUZ) * 6), 20, 100)
			cam.Focus = CF(mira)
			if dof then
				dof.Enabled = false
			end
		end
	end
	ativa = s
	table.insert(s.conexoes, jogador.CharacterRemoving:Connect(function()
		Cena.parar()
	end))
	RunService:BindToRenderStep("CenaGigante", Enum.RenderPriority.Last.Value, quadro)
	return true
end

return Cena
