-- Cena para gravar videos: chute, goleiro que nao alcanca, gol no angulo que estoura a rede, bola no espaco com multiplicador e apresentacao do craque.
-- So aparece na tela de quem ligou, nao da premio e nao mexe em nada salvo. Quem liga: StarterPlayerScripts.CenaGravacao.
--   0,0 a 2,5: corrida e chute          2,5 a 5,0: a bola voa, o goleiro pula e nao chega
--   5,0 a 7,2: gol no angulo, a rede estoura e a bola sobe     7,2 a 11,9: espaco (1.00X -> 100X -> xMult -> total)
--   11,9 a 15,1: estadio escuro, meteoro e silhueta     15,1 a 20,6: estadio acende e apresentacao estilo eFootball (dribles, 3 dedos, bracos cruzados)
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(script.Parent:WaitForChild("Config"))
local Modelos = require(script.Parent:WaitForChild("Modelos"))
local AberturaOvo = require(script.Parent:WaitForChild("AberturaOvo"))
local Goleiro = require(script.Parent:WaitForChild("Goleiro"))
local RedeViva = require(script.Parent:WaitForChild("RedeViva"))
local VooEspacial = require(script.Parent:WaitForChild("VooEspacial")) :: any
local ZonasVoo = require(script.Parent:WaitForChild("ZonasVoo")) :: any
local Efeitos = require(script.Parent:WaitForChild("Efeitos")) :: any
local CenaGolVFX = require(script.Parent:WaitForChild("CenaGolVFX")) :: any
local Areas = require(ReplicatedStorage:WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))

local Cena = {}

-- >>> AJUSTE AQUI <<<
Cena.CRAQUE = "lamineanimal" -- id do craque que entra (qualquer um do Elenco)
Cena.ESCALA = 1.15 -- tamanho do craque (1 = do tamanho de um jogador)
Cena.CANTO = Vector3.new(13.4, 11.8, 0) -- onde a bola entra: lado e altura (gol: 18 para cada lado, 15 de altura)
Cena.TOTAL = 20.6 -- segundos da cena com camera (<= 23 s)
Cena.SORTE_FINAL = 100 -- sorte maxima da bola no espaco
Cena.SORTE_TRAVA = 9.7 -- segundo em que a bola chega em 100X (sobe em 2,5 s; depois entra xMult e o total)
local T_CHUTE, T_GOL, T_ESPACO, T_ESCURO, T_BATE, T_LUZ = 2.5, 4.956, 7.2, 11.9, 12.65, 15.1
local COR_CRAQUE, COR_OURO = Color3.fromRGB(45, 255, 200), Color3.fromRGB(255, 207, 64)
local ROSTOS = { serio = "rbxassetid://93801589601576", canto = "rbxassetid://113551526877448", dentes = "rbxassetid://77199561962576" }
local SOBRANCELHAS = { normal = "rbxassetid://84415104100338", brava = "rbxassetid://108388878647870" }

local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local ZERO = Vector3.zero
local rad, sin, cos, pi, exp, clamp = math.rad, math.sin, math.cos, math.pi, math.exp, math.clamp
local LONGE = CF(0, -4000, 0)
local jogador = Players.LocalPlayer

local function milhar(n: number): string
	local s = tostring(math.floor(n + 0.5)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end
local function formatarSorte(n: number): string
	if n >= 100 then
		return milhar(n) .. "X"
	elseif n >= 10 then
		return string.format("%.1fX", math.floor(n * 10 + 1e-6) / 10)
	end
	return string.format("%.2fX", math.floor(n * 100 + 1e-6) / 100)
end
local function formatarMult(m: number): string
	local r = math.floor(m * 100 + 0.5) / 100
	local int = math.floor(r)
	local frac = string.format("%.2f", r - int):sub(2):gsub("0+$", ""):gsub("%.$", "")
	return "x" .. milhar(int) .. frac
end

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
	pasta.Name = "CraqueDaCena"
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
	local e: any = { m = pasta, lista = {}, esc = esc, pele = pele, decalRosto = nil, decalSobrancelha = nil }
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
		if q.Name == "Cabeca" then
			for _, d in c:GetChildren() do
				if d:IsA("Decal") then
					if d.ZIndex == 2 then
						e.decalRosto = d
					elseif d.ZIndex == 3 then
						e.decalSobrancelha = d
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
	e.peito = c0 * r.Tronco * CF(0, 0.72 * esc, 0)
	e.maoD = c0 * r.RightMao
	e.peE = c0 * r.LeftPe
	e.peD = c0 * r.RightPe
end
local function setExpressao(e: any, rosto: string, sobr: string)
	if e.decalRosto and ROSTOS[rosto] and e.rostoAtual ~= rosto then
		e.decalRosto.Texture = ROSTOS[rosto]
		e.rostoAtual = rosto
	end
	if e.decalSobrancelha and SOBRANCELHAS[sobr] and e.sobrAtual ~= sobr then
		e.decalSobrancelha.Texture = SOBRANCELHAS[sobr]
		e.sobrAtual = sobr
	end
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
	e.c0, e.r = c0, r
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
-- corrida: f = fase da passada
local function correr(f: number): any
	local s, c = sin(f), cos(f)
	local function perna(a, b)
		return 12 + 44 * a, -(16 + 78 * math.max(0, cos(math.atan2(a, b) + 0.35)) ^ 1.4)
	end
	local hd, jd = perna(s, c)
	local he, je = perna(-s, -c)
	return {
		Root = V(-6, 9 * s, 2 * c), Waist = V(-10, -17 * s, 0), Neck = V(12, 8 * s, 0),
		RightHip = V(hd, 0, 0), RightKnee = V(jd, 0, 0), RightAnkle = V(-8 * s - 4, 0, 0),
		LeftHip = V(he, 0, 0), LeftKnee = V(je, 0, 0), LeftAnkle = V(8 * s - 4, 0, 0),
		RightShoulder = V(-46 * s, 0, 10), LeftShoulder = V(46 * s, 0, -10), RightElbow = V(78 - 14 * s, 0, 0), LeftElbow = V(78 + 14 * s, 0, 0),
		pula = V(0, 0.34 * s * s, 0),
	}
end
local CHUTE = trilhas({
	{ t = 1.72, Root = V(-4, -4, 0), Waist = V(-8, 12, 0), Neck = V(6, -8, 0), LeftHip = V(50, 0, 0), LeftKnee = V(-26, 0, 0), LeftAnkle = V(8, 0, 0), RightHip = V(-26, 0, 4), RightKnee = V(-52, 0, 0), RightAnkle = V(-14, 0, 0), RightShoulder = V(34, 0, 18), RightElbow = V(60, 0, 0), LeftShoulder = V(-20, 0, -30), LeftElbow = V(50, 0, 0), pula = V(0, 0.16, 0) },
	{ t = 2.0, Root = V(4, -20, 4), Waist = V(6, 28, 0), Neck = V(-12, -12, 0), LeftHip = V(27, 0, -6), LeftKnee = V(-24, 0, 0), LeftAnkle = V(), RightHip = V(-46, 0, 10), RightKnee = V(-88, 0, 0), RightAnkle = V(-24, 0, 0), RightShoulder = V(-34, 0, 38), RightElbow = V(34, 0, 0), LeftShoulder = V(52, 0, -72), LeftElbow = V(22, 0, 0), pula = V() },
	{ t = 2.28, Root = V(8, -27, 7), Waist = V(13, 34, 2), Neck = V(-20, -10, 0), LeftHip = V(14, 0, -8), LeftKnee = V(-32, 0, 0), LeftAnkle = V(8, 0, 0), RightHip = V(-58, 0, 12), RightKnee = V(-112, 0, 0), RightAnkle = V(-34, 0, 0), RightShoulder = V(-56, 0, 46), RightElbow = V(24, 0, 0), LeftShoulder = V(66, 0, -92), LeftElbow = V(14, 0, 0), pula = V() },
	{ t = 2.53, Root = V(6, 6, 5), Waist = V(-20, -12, 0), Neck = V(-8, 8, 0), LeftHip = V(-2, 0, -6), LeftKnee = V(-20, 0, 0), LeftAnkle = V(10, 0, 0), RightHip = V(28, 0, 2), RightKnee = V(-20, 0, 0), RightAnkle = V(-34, 0, 0), RightShoulder = V(20, 0, 62), RightElbow = V(20, 0, 0), LeftShoulder = V(-28, 0, -70), LeftElbow = V(16, 0, 0), pula = V() },
	{ t = 2.78, Root = V(12, 20, 3), Waist = V(-2, -34, 0), Neck = V(-8, 20, 0), LeftHip = V(-14, 0, -5), LeftKnee = V(-12, 0, 0), LeftAnkle = V(-14, 0, 0), RightHip = V(76, 0, -6), RightKnee = V(-14, 0, 0), RightAnkle = V(-26, 0, 0), RightShoulder = V(-14, 0, 84), RightElbow = V(26, 0, 0), LeftShoulder = V(-64, 0, -46), LeftElbow = V(28, 0, 0), pula = V(0, 0.34, 0) },
	{ t = 3.1, Root = V(0, 8, 0), Waist = V(-16, -10, 0), Neck = V(6, 6, 0), LeftHip = V(24, 0, -6), LeftKnee = V(-46, 0, 0), LeftAnkle = V(20, 0, 0), RightHip = V(40, 0, 6), RightKnee = V(-60, 0, 0), RightAnkle = V(12, 0, 0), RightShoulder = V(12, 0, 44), RightElbow = V(40, 0, 0), LeftShoulder = V(6, 0, -46), LeftElbow = V(40, 0, 0), pula = V() },
	{ t = 3.55, Root = V(), Waist = V(-3, 0, 0), Neck = V(-4, 0, 0), LeftHip = V(4, 0, -5), LeftKnee = V(-8, 0, 0), LeftAnkle = V(4, 0, 0), RightHip = V(2, 0, 6), RightKnee = V(-8, 0, 0), RightAnkle = V(4, 0, 0), RightShoulder = V(4, 0, 12), RightElbow = V(16, 0, 0), LeftShoulder = V(4, 0, -12), LeftElbow = V(16, 0, 0), pula = V() },
})
-- tempo da cena -> tempo da coreografia (camera lenta com a perna armada)
local RITMO_CHUTE = { { 0, 0.42 }, { 1.4, 2.0 }, { 1.95, 2.26 }, { T_CHUTE, 2.53 }, { 2.62, 2.57 }, { 3.1, 3.05 }, { 3.7, 3.55 } }
-- tempo do craque contado a partir da batida no chao (T_BATE); luz acende em tc = 2.45 (T_LUZ)
local ENTRADA = trilhas({
	-- agachado, punho no chao (silhueta no escuro)
	{ t = 0, Root = V(-20, 0, 0), Waist = V(-38, 0, 0), Neck = V(-10, 0, 0), RightShoulder = V(76, 0, 4), RightElbow = V(20, 0, 0), LeftShoulder = V(-36, 0, -58), LeftElbow = V(26, 0, 0), LeftHip = V(98, 0, -18), LeftKnee = V(-120, 0, 0), RightHip = V(70, 0, 18), RightKnee = V(-118, 0, 0) },
	{ t = 1.0, Root = V(-20, 0, 0), Waist = V(-34, 0, 0), Neck = V(-8, 0, 0), RightShoulder = V(78, 0, 5), RightElbow = V(20, 0, 0), LeftShoulder = V(-30, 0, -50), LeftElbow = V(32, 0, 0), LeftHip = V(96, 0, -18), LeftKnee = V(-116, 0, 0), RightHip = V(68, 0, 18), RightKnee = V(-114, 0, 0) },
	-- levanta devagar, de cabeca baixa
	{ t = 1.75, Root = V(-8, 0, 0), Waist = V(-14, 0, 0), Neck = V(-18, 0, 0), RightShoulder = V(16, 0, 26), RightElbow = V(40, 0, 0), LeftShoulder = V(4, 0, -30), LeftElbow = V(40, 0, 0), LeftHip = V(36, 0, -13), LeftKnee = V(-46, 0, 0), RightHip = V(28, 0, 13), RightKnee = V(-44, 0, 0) },
	{ t = 2.2, Root = V(), Waist = V(-4, 0, 0), Neck = V(-24, 0, 0), RightShoulder = V(0, 0, 20), RightElbow = V(26, 0, 0), LeftShoulder = V(0, 0, -20), LeftElbow = V(26, 0, 0), LeftHip = V(2, 0, -11), LeftKnee = V(-8, 0, 0), RightHip = V(2, 0, 11), RightKnee = V(-8, 0, 0) },
	-- T_LUZ (tc = 2.45): acende e abaixa o centro de gravidade com finta de ombro antes do primeiro drible
	{ t = 2.45, Root = V(-8, -8, 4), Waist = V(-14, 12, 4), Neck = V(-10, -8, 0), RightShoulder = V(22, 0, 32), RightElbow = V(54, 0, 0), LeftShoulder = V(-12, 0, -28), LeftElbow = V(46, 0, 0), LeftHip = V(30, 0, -14), LeftKnee = V(-42, 0, 0), RightHip = V(24, 0, 14), RightKnee = V(-40, 0, 0) },
	{ t = 2.66, Root = V(-12, -12, 6), Waist = V(-18, 16, 5), Neck = V(-6, -12, 0), RightShoulder = V(30, 0, 40), RightElbow = V(58, 0, 0), LeftShoulder = V(-20, 0, -34), LeftElbow = V(48, 0, 0), LeftHip = V(38, 0, -16), LeftKnee = V(-52, 0, 0), RightHip = V(32, 0, 16), RightKnee = V(-48, 0, 0) },
	-- drible 1 (para esquerda dele / direita da camera): corpo inclinado, perna esquerda conduzindo
	{ t = 3.03, Root = V(-11, 24, -12), Waist = V(-16, -18, -6), Neck = V(8, -14, 4), RightShoulder = V(-24, 0, 42), RightElbow = V(44, 0, 0), LeftShoulder = V(40, 0, -52), LeftElbow = V(38, 0, 0), LeftHip = V(56, 0, -18), LeftKnee = V(-52, 0, 0), RightHip = V(-26, 0, 14), RightKnee = V(-44, 0, 0) },
	-- crava o pe e segura o peso (antecipacao do elastico)
	{ t = 3.23, Root = V(-14, 18, -9), Waist = V(-20, -24, -4), Neck = V(4, -10, 2), RightShoulder = V(16, 0, 46), RightElbow = V(56, 0, 0), LeftShoulder = V(24, 0, -48), LeftElbow = V(52, 0, 0), LeftHip = V(44, 0, -18), LeftKnee = V(-60, 0, 0), RightHip = V(12, 0, 16), RightKnee = V(-42, 0, 0) },
	-- drible 2 (elastico forte para direita dele / esquerda da camera)
	{ t = 3.71, Root = V(-12, -26, 13), Waist = V(-16, 20, 6), Neck = V(8, 16, -4), RightShoulder = V(44, 0, 56), RightElbow = V(36, 0, 0), LeftShoulder = V(-28, 0, -44), LeftElbow = V(44, 0, 0), LeftHip = V(-28, 0, -14), LeftKnee = V(-46, 0, 0), RightHip = V(60, 0, 18), RightKnee = V(-52, 0, 0) },
	-- planta forte e vira o quadril para cortar de volta ao meio
	{ t = 3.91, Root = V(-13, -18, 9), Waist = V(-18, 22, 4), Neck = V(6, 12, -2), RightShoulder = V(22, 0, 48), RightElbow = V(54, 0, 0), LeftShoulder = V(18, 0, -42), LeftElbow = V(48, 0, 0), LeftHip = V(14, 0, -16), LeftKnee = V(-44, 0, 0), RightHip = V(44, 0, 18), RightKnee = V(-58, 0, 0) },
	-- drible 3: corte seco de volta pro centro, ja erguendo o tronco
	{ t = 4.25, Root = V(-7, 20, -7), Waist = V(-10, -16, -3), Neck = V(8, -10, 0), RightShoulder = V(24, 0, 36), RightElbow = V(42, 0, 0), LeftShoulder = V(30, 0, -38), LeftElbow = V(40, 0, 0), LeftHip = V(46, 0, -14), LeftKnee = V(-46, 0, 0), RightHip = V(-16, 0, 14), RightKnee = V(-26, 0, 0) },
	-- pisa na bola com o pe esquerdo e ergue a mao direita (1, 2, 3 dedos!)
	{ t = 4.50, Root = V(2, -10, 0), Waist = V(8, -8, 0), Neck = V(7, 8, -4), RightShoulder = V(76, 12, 6), RightElbow = V(74, 0, 0), LeftShoulder = V(-10, 0, -22), LeftElbow = V(28, 0, 0), LeftHip = V(104, 0, -10), LeftKnee = V(-98, 0, 0), RightHip = V(-4, 0, 12), RightKnee = V(-6, 0, 0) },
	{ t = 4.70, Root = V(2, -10, 0), Waist = V(8, -8, 0), Neck = V(9, 8, -5), RightShoulder = V(80, 12, 6), RightElbow = V(70, 0, 0), LeftShoulder = V(-10, 0, -22), LeftElbow = V(28, 0, 0), LeftHip = V(104, 0, -10), LeftKnee = V(-98, 0, 0), RightHip = V(-4, 0, 12), RightKnee = V(-6, 0, 0) },
	{ t = 5.00, Root = V(2, -9, 0), Waist = V(9, -7, 0), Neck = V(10, 6, -3), RightShoulder = V(84, 12, 8), RightElbow = V(68, 0, 0), LeftShoulder = V(-12, 0, -24), LeftElbow = V(30, 0, 0), LeftHip = V(104, 0, -10), LeftKnee = V(-98, 0, 0), RightHip = V(-4, 0, 12), RightKnee = V(-6, 0, 0) },
	{ t = 5.30, Root = V(3, -8, 0), Waist = V(10, -6, 0), Neck = V(10, 5, 3), RightShoulder = V(88, 12, 10), RightElbow = V(64, 0, 0), LeftShoulder = V(-14, 0, -26), LeftElbow = V(32, 0, 0), LeftHip = V(104, 0, -10), LeftKnee = V(-98, 0, 0), RightHip = V(-4, 0, 12), RightKnee = V(-6, 0, 0) },
	{ t = 5.82, Root = V(2, -8, 0), Waist = V(9, -6, 0), Neck = V(8, 5, 2), RightShoulder = V(86, 12, 8), RightElbow = V(66, 0, 0), LeftShoulder = V(-12, 0, -24), LeftElbow = V(30, 0, 0), LeftHip = V(104, 0, -10), LeftKnee = V(-98, 0, 0), RightHip = V(-4, 0, 12), RightKnee = V(-6, 0, 0) },
	-- preparacao larga para cruzar os bracos com estalo
	{ t = 6.04, Root = V(-2, 0, 0), Waist = V(2, 0, 0), Neck = V(4, 0, 0), RightShoulder = V(42, 0, 68), RightElbow = V(34, 0, 0), LeftShoulder = V(42, 0, -68), LeftElbow = V(34, 0, 0), LeftHip = V(104, 0, -10), LeftKnee = V(-98, 0, 0), RightHip = V(4, 0, 14), RightKnee = V(-16, 0, 0) },
	-- pose final: pe na bola, bracos cruzados no peito, vivo (respiracao e olhar na camera somados em tempo real)
	{ t = 6.23, Root = V(2, -6, 0), Waist = V(8, 6, 0), Neck = V(6, -2, 0), RightShoulder = V(64, 0, -48), RightElbow = V(78, 0, 0), LeftShoulder = V(54, 0, 48), LeftElbow = V(74, 0, 0), LeftHip = V(104, 0, -10), LeftKnee = V(-98, 0, 0), RightHip = V(-4, 0, 13), RightKnee = V(-6, 0, 0) },
	{ t = 6.55, Root = V(2, -6, 0), Waist = V(7, 6, 0), Neck = V(5, -2, 0), RightShoulder = V(64, 0, -48), RightElbow = V(78, 0, 0), LeftShoulder = V(54, 0, 48), LeftElbow = V(74, 0, 0), LeftHip = V(104, 0, -10), LeftKnee = V(-98, 0, 0), RightHip = V(-4, 0, 13), RightKnee = V(-6, 0, 0) },
	{ t = 8.40, Root = V(2, -6, 0), Waist = V(7, 6, 0), Neck = V(5, -2, 0), RightShoulder = V(64, 0, -48), RightElbow = V(78, 0, 0), LeftShoulder = V(54, 0, 48), LeftElbow = V(74, 0, 0), LeftHip = V(104, 0, -10), LeftKnee = V(-98, 0, 0), RightHip = V(-4, 0, 13), RightKnee = V(-6, 0, 0) },
})
-- deslocamento relativo ao centro O do campo durante a apresentacao (ta = T - T_LUZ)
local DESL_LAMINE = {
	{ 0.00, V(0, 0, 0), true }, { 0.21, V(-0.22, 0, 0.05) }, { 0.58, V(1.55, 0, 0.22) }, { 0.78, V(1.68, 0, 0.26), true },
	{ 1.26, V(-1.62, 0, 0.36) }, { 1.46, V(-1.52, 0, 0.36), true }, { 1.80, V(0.42, 0, 0.24) }, { 2.05, V(0, 0, 0.14), true }, { 6.00, V(0, 0, 0.14), true },
}
local DESL_BOLA = {
	{ 0.00, V(0.12, 0, 0.92), true }, { 0.21, V(-0.08, 0, 1.00) }, { 0.58, V(1.90, 0, 1.15) }, { 0.78, V(1.94, 0, 1.18), true },
	{ 1.26, V(-1.96, 0, 1.26) }, { 1.46, V(-1.76, 0, 1.24), true }, { 1.80, V(0.68, 0, 1.10) }, { 2.05, V(0.46, 0, 1.02), true }, { 6.00, V(0.46, 0, 1.02), true },
}

-- CENA ----------------------------------------------------------------
local ativa: any = nil

-- Gravacoes reais da loja do Roblox (Pro Sound Effects e APM Music). Sem "uf" nem "boing".
local SONS = {
	plateia = "rbxassetid://9112766176", chute = "rbxassetid://9119330018", bolaPassa = "rbxassetid://9125442175", queda = "rbxassetid://9118734819",
	rasgo = "rbxassetid://9113716572", estouro = "rbxassetid://1843024924", torcidaGol = "rbxassetid://9120974700", fogo = "rbxassetid://9114554766",
	espaco = "rbxassetid://9119386548", arranque = "rbxassetid://9113202345", meteoro = "rbxassetid://9114377264", impacto = "rbxassetid://1843023670",
	crescente = "rbxassetid://9048831414", revela = "rbxassetid://1845713922", torcida1 = "rbxassetid://9120975307", torcida2 = "rbxassetid://9120974507",
	glint = "rbxassetid://9116418035", raio = "rbxassetid://9116274992",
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

-- segue os pontos em linha reta: { { entrada, saida }, ... }
local function reta(ch: { any }, t: number): number
	for i = 2, #ch do
		if t < ch[i][1] then
			local a, b = ch[i - 1], ch[i]
			return a[2] + (b[2] - a[2]) * (t - a[1]) / (b[1] - a[1])
		end
	end
	return ch[#ch][2]
end
-- tempo do voo da bola ate o gol: normal e depois em camera lenta, para ver o goleiro
local VOO = 1.5
local RITMO_VOO = { { 0, 0 }, { 0.9, 0.9 }, { 1.067, 1.0 }, { T_GOL - T_CHUTE, VOO } }

function Cena.rodando(): boolean
	return ativa ~= nil
end

function Cena.parar()
	local s = ativa
	if not s then
		return
	end
	ativa = nil
	RunService:UnbindFromRenderStep("CenaGol")
	for _, c in s.conexoes do
		c:Disconnect()
	end
	-- o voo e a rede devolvem luz e transparencia do jeito deles: primeiro eles, depois os valores guardados
	if s.voo then
		pcall(s.voo.acabar, s.voo)
	end
	if s.rede then
		pcall(s.rede.destruir, s.rede)
	end
	if s.vfx then
		pcall(s.vfx.destroy, s.vfx)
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

-- comCamera = true: camera de cinema. false: so a animacao no estadio, para filmar com a sua camera (sem a parte do espaco);
-- o craque fica na pose final ate parar.
function Cena.tocar(comCamera: boolean, aoFim: (() -> ())?): (boolean, string?)
	if ativa then
		return false, "ja esta rodando"
	end
	local ch = jogador.Character
	local raiz = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not ch or not raiz then
		return false, "sem personagem"
	end
	local area = Areas.areaEm(raiz.Position)
	local L = Areas.localChute(area)
	if ((raiz.Position - L) * V(1, 0, 1)).Magnitude > 320 then
		return false, "longe do estadio"
	end
	local campos = workspace:FindFirstChild("ChuteDeAuraAreas")
	local campo: any = if area == 1 then workspace:FindFirstChild("ChuteDeAura") else campos and campos:FindFirstChild("Campo" .. area)
	local gol = campo and campo:FindFirstChild("Gol")
	local goleiros = script.Parent:WaitForChild("Ativos"):WaitForChild("Goleiros")
	local modeloGoleiro = goleiros:FindFirstChild("Goleiro" .. area)
	if not gol or not modeloGoleiro then
		return false, "o gol ainda nao carregou"
	end
	local filtro = RaycastParams.new()
	filtro.FilterDescendantsInstances = { ch }
	local toque = workspace:Raycast(L + V(4, 12, 3), V(0, -40, 0), filtro)
	local Y0 = if toque then toque.Position.Y else L.Y
	local O = V(L.X, Y0, L.Z)
	local GOL = V(L.X, 0, L.Z - Config.Comprimento) -- meio da linha do gol, no chao

	local pasta = Instance.new("Folder")
	pasta.Name = "CenaGol"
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

	-- elenco
	local ator = criarAtor(pasta)
	local craque = criarCraque(pasta, Cena.CRAQUE, Cena.ESCALA)
	local PARADO_LONGE = trilhas({ { t = 0, Root = V() } })
	posarCraque(craque, LONGE, poseEm(PARADO_LONGE, 0), 0, true)
	local contorno = Instance.new("Highlight")
	contorno.FillColor, contorno.OutlineTransparency, contorno.FillTransparency = Color3.new(), 1, 1
	contorno.DepthMode, contorno.Adornee = Enum.HighlightDepthMode.Occluded, craque.m
	contorno.Parent = pasta
	local goleiro = Goleiro.novo(modeloGoleiro, pasta, 0.42, GOL.Z - 0.8, GOL.X)

	-- bola: uma do tamanho do pe do jogador e outra maior para o voo
	local bola = Modelos.bola(0.95, false, area)
	bola.Parent = pasta
	local meia = bola:GetExtentsSize().Y / 2
	local bolaVoo = Modelos.bola(1.6, false, area)
	bolaVoo.Parent = pasta
	bolaVoo:PivotTo(LONGE)
	local bolaEspaco: Model? = nil
	-- bola e 3 dedos para a apresentacao do Lamine (todos em pasta: destruidos ao parar)
	local bolaShow = Modelos.bola(0.46, false, area)
	bolaShow.Name = "BolaShowCena"
	bolaShow.Parent = pasta
	local meiaShow = bolaShow:GetExtentsSize().Y / 2
	bolaShow:PivotTo(LONGE)
	local showFita: Trail? = nil
	if bolaShow.PrimaryPart then
		local sa0, sa1 = Instance.new("Attachment"), Instance.new("Attachment")
		sa0.Position, sa1.Position = V(0, 0.42, 0), V(0, -0.42, 0)
		sa0.Parent, sa1.Parent = bolaShow.PrimaryPart, bolaShow.PrimaryPart
		local tf = Instance.new("Trail")
		tf.Attachment0, tf.Attachment1, tf.Lifetime, tf.FaceCamera, tf.Enabled = sa0, sa1, 0.26, true, false
		tf.Color = ColorSequence.new(COR_CRAQUE, COR_OURO)
		tf.Transparency = NumberSequence.new(0.2, 1)
		tf.WidthScale = NumberSequence.new(0.75, 0)
		tf.LightEmission, tf.LightInfluence, tf.Brightness = 1, 0, 2.2
		tf.Parent = bolaShow.PrimaryPart
		showFita = tf
	end
	local dedos: { Part } = {}
	for i = 1, 3 do
		local d = peca(pasta, V(0.15, 0.54, 0.15) * craque.esc, craque.pele)
		d.Name = "DedoShow" .. i
		d.Transparency = 1
		dedos[i] = d
	end
	local vfx = CenaGolVFX.newController(pasta)
	s.vfx = vfx

	-- a rede parada do mapa e escondida pela rede viva: guarda antes para devolver igual
	for _, p in gol:GetChildren() do
		if p.Name == "Rede" and p:IsA("BasePart") then
			guarda(p, { "LocalTransparencyModifier" })
		end
	end
	local rede = RedeViva.nova(gol, GOL, pasta)
	s.rede = rede

	-- raios atras do craque
	local raioPeca, raioRoda = AberturaOvo.raios(O + V(0, 3.4, -7), COR_CRAQUE, 34, pasta)
	local raioGui = raioRoda.Parent :: BillboardGui
	raioGui.Enabled = false
	local raios: { Frame } = {}
	for _, r in raioRoda:GetChildren() do
		if r:IsA("Frame") then
			table.insert(raios, r)
		end
	end

	-- aneis de choque
	local function novoAnel(cor: Color3): any
		local a = {}
		for i = 1, 48 do
			local p = peca(pasta, V(1, 1, 1), cor, nil, Enum.Material.Neon)
			p.CastShadow = false
			a[i] = p
		end
		return a
	end
	local function onda(a: any, cf: CFrame, k: number, raio: number, grossura: number)
		local cs = table.create(48)
		local viva = k > 0 and k < 1
		if not viva and not a.viva then
			return
		end
		a.viva = viva
		local r, g = raio * (1 - (1 - k) ^ 3), grossura * (1 - k) ^ 1.3 + 0.02
		for i = 1, 48 do
			if viva then
				local p = a[i]
				cs[i] = cf * ANG(0, i / 48 * 2 * pi, 0) * CF(r, 0, 0)
				p.Size, p.Transparency = V(g, g * 0.5, 2 * pi * r / 48 * 1.05), k * k * 0.85
			else
				cs[i] = LONGE
			end
		end
		workspace:BulkMoveTo(table.move(a, 1, 48, 1, {}), cs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local BRANCO = Color3.new(1, 1, 1)
	local anelChute, anelGol, anelBate, anelBate2, anelLuz = novoAnel(BRANCO), novoAnel(COR_OURO), novoAnel(BRANCO), novoAnel(COR_CRAQUE), novoAnel(COR_OURO)

	local NS, NR, CS = NumberSequence.new, NumberRange.new, ColorSequence.new
	local FUMACA, BRILHO = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"
	local grama = emissor(pasta, O + V(0, 0.4, 0), { Texture = FUMACA, Color = CS(Color3.fromRGB(205, 200, 235)), Size = NS(0.6, 2.6), Transparency = NS(0.5, 1), Lifetime = NR(0.4, 0.9), Speed = NR(4, 11), SpreadAngle = Vector2.new(75, 75), Drag = 3, LightEmission = 0.2 })
	local faisca = emissor(pasta, O + V(0, meia, 0), { Texture = BRILHO, Color = CS(BRANCO, Color3.fromRGB(110, 220, 255)), Size = NS(0.5, 0), Lifetime = NR(0.4, 0.9), Speed = NR(12, 30), SpreadAngle = Vector2.new(180, 180), Drag = 3, LightEmission = 1, Brightness = 3 })
	local fiapos = emissor(pasta, GOL, { Texture = BRILHO, Color = CS(BRANCO, COR_OURO), Size = NS(1.1, 0), Lifetime = NR(0.7, 1.6), Speed = NR(20, 52), SpreadAngle = Vector2.new(180, 180), Drag = 2, LightEmission = 1, Brightness = 3 })
	local poeira = emissor(pasta, O + V(0, 0.4, 0), { Texture = FUMACA, Color = CS(Color3.fromRGB(150, 140, 200)), Size = NS(2, 7), Transparency = NS(0.35, 1), Lifetime = NR(0.9, 2.1), Speed = NR(10, 28), SpreadAngle = Vector2.new(86, 86), Drag = 3, LightEmission = 0.15 })
	local brasa = emissor(pasta, O + V(0, 0.4, 0), { Texture = BRILHO, Color = CS(COR_CRAQUE), Size = NS(0.32, 0), Lifetime = NR(1.2, 2.6), Speed = NR(5, 13), SpreadAngle = Vector2.new(60, 60), Drag = 1, LightEmission = 1, Brightness = 3 })
	local festa = {}
	for _, x in { -7, 7 } do
		table.insert(festa, emissor(pasta, O + V(x, 0.5, -5), { Texture = BRILHO, Color = CS(COR_OURO, COR_CRAQUE), Size = NS(0.34, 0.06), Lifetime = NR(1.8, 3.4), Speed = NR(16, 34), SpreadAngle = Vector2.new(34, 34), Acceleration = V(0, -13, 0), Drag = 0.8, LightEmission = 0.6, Brightness = 1.2 }))
	end

	-- cometa: a bola voltando do espaco
	local cometa = peca(pasta, V(1.8, 1.8, 1.8), Color3.fromRGB(255, 240, 210), Enum.PartType.Ball, Enum.Material.Neon)
	cometa.CastShadow = false
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V(1.1, 0, 0), V(-1.1, 0, 0)
	a0.Parent, a1.Parent = cometa, cometa
	local rastro = Instance.new("Trail")
	rastro.Attachment0, rastro.Attachment1, rastro.Lifetime, rastro.FaceCamera, rastro.Enabled = a0, a1, 0.45, true, false
	rastro.Color, rastro.Transparency, rastro.WidthScale = CS(Color3.fromRGB(255, 235, 170), Color3.fromRGB(255, 90, 40)), NS(0, 1), NS(1.2, 0)
	rastro.LightEmission, rastro.LightInfluence, rastro.Brightness = 1, 0, 4
	rastro.Parent = cometa
	local cometaLuz = Instance.new("PointLight")
	cometaLuz.Color, cometaLuz.Range, cometaLuz.Brightness = Color3.fromRGB(255, 170, 90), 60, 0
	cometaLuz.Parent = cometa

	-- rastro da bola no chute
	local casca = bolaVoo.PrimaryPart :: BasePart
	local b0, b1 = Instance.new("Attachment"), Instance.new("Attachment")
	b0.Position, b1.Position = V(1.3, 0, 0), V(-1.3, 0, 0)
	b0.Parent, b1.Parent = casca, casca
	local fita = Instance.new("Trail")
	fita.Attachment0, fita.Attachment1, fita.Lifetime, fita.FaceCamera, fita.Enabled = b0, b1, 0.35, true, false
	fita.Color, fita.Transparency, fita.WidthScale = CS(BRANCO, Color3.fromRGB(120, 220, 255)), NS(0.55, 1), NS(0.5, 0)
	fita.LightEmission, fita.LightInfluence, fita.Brightness = 0.7, 0, 1
	fita.Parent = casca

	-- luzes de cinema
	local function lampada(cor: Color3, alcance: number): (Part, PointLight)
		local p = peca(pasta, V(0.2, 0.2, 0.2), cor)
		p.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range = cor, 0, alcance
		l.Parent = p
		return p, l
	end
	local frente, frenteLuz = lampada(Color3.fromRGB(255, 238, 222), 20)
	local lado1, lado1Luz = lampada(COR_CRAQUE, 18)
	local lado2, lado2Luz = lampada(Color3.fromRGB(255, 90, 210), 18)
	frente.CFrame, lado1.CFrame, lado2.CFrame = CF(O + V(3.5, 6.5, 8)), CF(O + V(-5, 5, -4)), CF(O + V(5, 4, -4.5))
	frenteLuz.Shadows = false

	-- luz do mundo
	guarda(Lighting, { "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation" })
	local luz0 = table.clone(s.guardado[Lighting])
	for _, d in Lighting:GetChildren() do
		if d:IsA("DepthOfFieldEffect") or d:IsA("BlurEffect") then
			guarda(d, { "Enabled" })
			d.Enabled = false
		end
	end
	s.cor = Instance.new("ColorCorrectionEffect")
	s.cor.Name = "CorDaCena"
	s.cor.Contrast, s.cor.Saturation = 0.1, 0.12
	s.cor.Parent = Lighting

	-- tela
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn, gui.AutoLocalize = "TelaCenaGol", true, 900, false, false
	s.gui = gui
	local clarao = Instance.new("Frame")
	clarao.Size, clarao.BackgroundColor3, clarao.BackgroundTransparency, clarao.BorderSizePixel = UDim2.fromScale(1, 1), BRANCO, 1, 0
	clarao.Parent = gui
	local FONTE = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	local CONTORNO_PLACAR = Color3.fromRGB(12, 12, 30)
	local MULT_TAMANHO, LARGURA_PLACAR, PICO_SOCO = 1.4, 380, 1.38
	local attrSorte = jogador:GetAttribute("MultSorte")
	local multJogador = if type(attrSorte) == "number" and attrSorte > 1 then math.floor(attrSorte * 100 + 0.5) / 100 else 1
	local temMult = multJogador > 1
	local multTexto = if temMult then formatarMult(multJogador) else ""
	local placar = Instance.new("Frame")
	placar.Name, placar.AnchorPoint, placar.Size = "PlacarSorte", Vector2.new(0.5, 0), UDim2.fromOffset(900, 64)
	placar.BackgroundTransparency, placar.Visible, placar.ZIndex = 1, false, 2
	local placarEsc = Instance.new("UIScale")
	placarEsc.Parent = placar
	local placarLayout = Instance.new("UIListLayout")
	placarLayout.FillDirection, placarLayout.HorizontalAlignment, placarLayout.VerticalAlignment = Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center
	placarLayout.Padding, placarLayout.SortOrder = UDim.new(0, 10), Enum.SortOrder.LayoutOrder
	placarLayout.Parent = placar
	local trevo = Instance.new("ImageLabel")
	trevo.Name, trevo.LayoutOrder, trevo.Size, trevo.BackgroundTransparency, trevo.ZIndex = "Trevo", 1, UDim2.fromOffset(56, 56), 1, 2
	trevo.Image, trevo.ImageRectOffset, trevo.ImageRectSize, trevo.ScaleType = "rbxassetid://80802791043649", Vector2.new(512, 256), Vector2.new(128, 128), Enum.ScaleType.Fit
	trevo.Parent = placar
	local numPlacar = Instance.new("TextLabel")
	numPlacar.Name, numPlacar.LayoutOrder, numPlacar.Size, numPlacar.AutomaticSize = "Numero", 2, UDim2.new(0, 0, 1, 0), Enum.AutomaticSize.X
	numPlacar.BackgroundTransparency, numPlacar.FontFace, numPlacar.TextSize, numPlacar.TextColor3, numPlacar.Text, numPlacar.ZIndex = 1, FONTE, 52, BRANCO, "1.00X", 2
	local numBorda = Instance.new("UIStroke")
	numBorda.Color, numBorda.Thickness, numBorda.LineJoinMode = CONTORNO_PLACAR, 4, Enum.LineJoinMode.Round
	numBorda.Parent = numPlacar
	local numEsc = Instance.new("UIScale")
	numEsc.Parent = numPlacar
	numPlacar.Parent = placar
	local multPlacar = Instance.new("TextLabel")
	multPlacar.Name, multPlacar.LayoutOrder, multPlacar.Size, multPlacar.AutomaticSize = "Multiplicador", 3, UDim2.new(0, 0, 1, 0), Enum.AutomaticSize.X
	multPlacar.BackgroundTransparency, multPlacar.FontFace, multPlacar.TextSize, multPlacar.TextColor3, multPlacar.Text, multPlacar.Visible, multPlacar.ZIndex = 1, FONTE, 44, COR_OURO, multTexto, false, 2
	local multBorda = Instance.new("UIStroke")
	multBorda.Color, multBorda.Thickness, multBorda.LineJoinMode = CONTORNO_PLACAR, 4, Enum.LineJoinMode.Round
	multBorda.Parent = multPlacar
	local multEsc = Instance.new("UIScale")
	multEsc.Parent = multPlacar
	multPlacar.Parent = placar
	local palavraPlacar = Instance.new("TextLabel")
	palavraPlacar.Name, palavraPlacar.LayoutOrder, palavraPlacar.Size, palavraPlacar.AutomaticSize = "Palavra", 4, UDim2.new(0, 0, 1, 0), Enum.AutomaticSize.X
	palavraPlacar.BackgroundTransparency, palavraPlacar.FontFace, palavraPlacar.TextSize, palavraPlacar.TextColor3, palavraPlacar.Text, palavraPlacar.ZIndex = 1, FONTE, 28, BRANCO, "LUCK", 2
	local palavraBorda = Instance.new("UIStroke")
	palavraBorda.Color, palavraBorda.Thickness, palavraBorda.LineJoinMode = CONTORNO_PLACAR, 3, Enum.LineJoinMode.Round
	palavraBorda.Parent = palavraPlacar
	local palavraPad = Instance.new("UIPadding")
	palavraPad.PaddingTop = UDim.new(0, 14)
	palavraPad.Parent = palavraPlacar
	palavraPlacar.Parent = placar
	placar.Parent = gui
	gui.Parent = jogador:WaitForChild("PlayerGui")
	local placarBaseEsc, telaLargura = 1, 1280
	local function arrumarPlacar()
		local tela = if gui.AbsoluteSize.X >= 1 and gui.AbsoluteSize.Y >= 1 then gui.AbsoluteSize else workspace.CurrentCamera.ViewportSize
		if tela.X < 1 or tela.Y < 1 then
			return
		end
		telaLargura = tela.X
		local base = math.min(tela.X / 1280, tela.Y / 720)
		local tarja = tela.Y * 0.09
		local s = clamp((if tela.Y < 500 then math.max(base, 0.72) else base * 0.95) * MULT_TAMANHO, 0.55, 2.5)
		local sl = if tela.Y > tela.X
			then math.min(clamp(tela.X / 500, 0.45, 2.5), tarja * 1.45 / 52)
			else math.min(s, tarja * 1.38 / 52)
		local slLargura = (tela.X * 0.90) / (LARGURA_PLACAR * PICO_SOCO)
		placarBaseEsc = math.min(sl, slLargura)
		placar.Position = UDim2.new(0.5, 0, 0, math.max(tarja * 0.25, 10))
	end
	table.insert(s.conexoes, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrumarPlacar))
	arrumarPlacar()

	-- sons, pelo mesmo volume de Efeitos do jogo
	s.sons = Instance.new("Folder")
	s.sons.Name = "SonsCenaGol"
	s.sons.Parent = SoundService
	local central = SoundService:FindFirstChild("EfeitosChuteDeAura")
	local saida: Instance? = central and central:FindFirstChild("Efeitos")
	if not saida then
		saida = Instance.new("AudioDeviceOutput")
		saida.Parent = s.sons
	end
	local tocadores: any = {}
	for n, id in SONS do
		local a = Instance.new("AudioPlayer")
		a.Name, a.Asset, a.Volume = n, id, 0
		if n == "espaco" then
			a.Looping = true
		end
		a.Parent = s.sons
		local w = Instance.new("Wire")
		w.SourceInstance, w.TargetInstance = a, saida :: Instance
		w.Parent = a
		tocadores[n] = a
	end
	-- pula: comeca o som ja neste segundo, para o pico cair em cima da imagem
	local function som(n: string, vol: number, pula: number?, vel: number?)
		local a: AudioPlayer = tocadores[n]
		a.Volume, a.TimePosition, a.PlaybackSpeed = vol, pula or 0, vel or 1
		a:Play()
	end
	local function cala(n: string, dura: number)
		local a: AudioPlayer = tocadores[n]
		local v = a.Volume
		task.spawn(function()
			for k = 1, 12 do
				a.Volume = v * (1 - k / 12)
				task.wait(dura / 12)
			end
			a:Stop()
		end)
	end

	-- esconde o personagem de verdade, os pets, a bola, a rede e os goleiros do jogo, e as telas
	guarda(raiz, { "Anchored" })
	raiz.Anchored = true
	local escondidos: { any } = { ch, workspace:FindFirstChild("ChuteDeAuraLocal") }
	-- placas com texto flutuando pelo mapa (nome do goleiro, treino, loja)
	for _, d in workspace:GetDescendants() do
		if d:IsA("BillboardGui") and d.Enabled and not d:IsDescendantOf(pasta) and d:FindFirstChildWhichIsA("TextLabel", true) then
			guarda(d, { "Enabled" })
			d.Enabled = false
		end
	end
	local enfeites: any = if area == 1 then workspace:FindFirstChild("ChuteDeAuraArena") else campo -- na ilha 1 os enfeites ficam em outra pasta
	local varais = enfeites and enfeites:FindFirstChild("Varais", true)
	if varais then
		table.insert(escondidos, varais)
	end
	local pg = jogador:FindFirstChildOfClass("PlayerGui") :: PlayerGui
	local function some(soAuras: boolean?)
		for _, grupo in (if soAuras then { workspace:FindFirstChild("AurasLocais") } else escondidos) :: { any } do
			for _, d in grupo:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") or (soAuras and (d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail"))) then
					guarda(d, { "LocalTransparencyModifier" })
					d.LocalTransparencyModifier = 1
				elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") or d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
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
			if g:IsA("ScreenGui") and g ~= gui and g.Name ~= "Freecam" and g.Name ~= "VooEspacial" and g.Enabled then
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
	local tRompe: number? = nil -- quando a rede arrebentou
	local furo = ZERO -- onde ela arrebentou
	local avisos: { any } = {
		{ 0, function() som("plateia", 0.5, 4) end },
		{ T_CHUTE, function() som("chute", 0.9) grama:Emit(16) faisca:Emit(26) treme(T_CHUTE, 0.22) end },
		{ T_CHUTE + 1.35, function() som("bolaPassa", 0.9) end },
		{ T_GOL + 0.25, function() som("torcidaGol", 0.55) cala("plateia", 1.2) end },
		{ T_ESPACO, function() som("espaco", 2.4) som("arranque", 0.55, 0.5) end },
		{ T_ESPACO + 0.1, function() cala("fogo", 0.6) cala("torcidaGol", 0.5) cala("estouro", 1) end },
		{ T_ESCURO - 0.25, function() cala("espaco", 0.4) end },
		{ T_BATE - 1.6, function() som("meteoro", 1) end },
		{ T_BATE, function() som("impacto", 0.75) poeira:Emit(46) brasa:Emit(60) treme(T_BATE, 0.9) end },
		{ T_LUZ - 2.1, function() som("crescente", 0.7, 6.15) end },
		{ T_LUZ, function()
			som("revela", 0.48) som("torcida1", 0.36) cala("crescente", 0.15) cala("impacto", 0.3)
			poeira:Emit(20) treme(T_LUZ, 0.45) for _, f in festa do f:Emit(35) end
			vfx:spawnRing({ at = T_LUZ, dur = 0.55, pos = O + V(0, 0.2, 0), palette = "cyan", r0 = 0.8, r1 = 8.5, w0 = 0.5, w1 = 0.05, plane = "floor" })
			vfx:spawnSpikes({ at = T_LUZ, dur = 0.65, pos = function() return craque.peito.Position end, palette = "gold", arms = 6, len = 4.6, w = 0.35, spin = 24, depth = -1.4 })
		end },
		{ T_LUZ + 0.40, function()
			som("bolaPassa", 0.22) som("chute", 0.20, 0, 1.15)
			local p = faisca.Parent :: BasePart; p.CFrame = CF(craque.peE.Position); faisca:Emit(16)
			vfx:spawnSpikes({ at = T_LUZ + 0.40, dur = 0.35, pos = craque.peE.Position + V(0, 0.2, 0), palette = "cyan", arms = 4, len = 2.0, w = 0.22, spin = 45 })
		end },
		{ T_LUZ + 1.08, function()
			som("bolaPassa", 0.24, 0, 1.08) som("chute", 0.22, 0, 1.22)
			local p = faisca.Parent :: BasePart; p.CFrame = CF(craque.peD.Position); faisca:Emit(20)
			vfx:spawnRing({ at = T_LUZ + 1.08, dur = 0.36, pos = V(craque.peD.Position.X, Y0 + 0.18, craque.peD.Position.Z), palette = "gold", r0 = 0.5, r1 = 3.8, w0 = 0.28, w1 = 0.04, plane = "floor", twin = false })
			vfx:spawnLightning({ at = T_LUZ + 1.08, life = 0.14, restrike = false, a = O + V(1.6, 0.6, 0.8), b = O + V(-1.8, 0.7, 1.0), palette = "cyan", w = 0.14, branches = 1, seed = 17 })
		end },
		{ T_LUZ + 1.66, function()
			som("chute", 0.22, 0, 1.26)
			local p = faisca.Parent :: BasePart; p.CFrame = CF(craque.peE.Position); faisca:Emit(16)
			vfx:spawnSpikes({ at = T_LUZ + 1.66, dur = 0.32, pos = craque.peE.Position + V(0, 0.2, 0), palette = "cyan", arms = 4, len = 2.2, w = 0.22, spin = -55 })
		end },
		{ T_LUZ + 2.05, function()
			som("chute", 0.26, 0, 0.92) treme(T_LUZ + 2.05, 0.20)
			local bp = V(craque.peE.Position.X, Y0 + 0.2, craque.peE.Position.Z)
			local p = faisca.Parent :: BasePart; p.CFrame = CF(bp); faisca:Emit(22)
			vfx:spawnRing({ at = T_LUZ + 2.05, dur = 0.42, pos = bp, palette = "gold", r0 = 0.6, r1 = 4.6, w0 = 0.36, w1 = 0.04, plane = "floor" })
		end },
		{ T_LUZ + 2.24, function()
			som("glint", 0.30, 0, 1.00)
			vfx:spawnSpikes({ at = T_LUZ + 2.24, dur = 0.35, pos = function() return (craque.maoD * CF(0, -0.55 * craque.esc, 0)).Position end, palette = "gold", arms = 4, len = 1.6, w = 0.20, spin = 30 })
		end },
		{ T_LUZ + 2.54, function()
			som("glint", 0.32, 0, 1.14)
			vfx:spawnSpikes({ at = T_LUZ + 2.54, dur = 0.38, pos = function() return (craque.maoD * CF(0, -0.55 * craque.esc, 0)).Position end, palette = "cyan", arms = 6, len = 2.0, w = 0.22, spin = -36 })
		end },
		{ T_LUZ + 2.84, function()
			som("glint", 0.34, 0, 1.28) treme(T_LUZ + 2.84, 0.16)
			vfx:spawnSpikes({ at = T_LUZ + 2.84, dur = 0.45, pos = function() return (craque.maoD * CF(0, -0.55 * craque.esc, 0)).Position end, palette = "gold", arms = 6, len = 2.5, w = 0.24, spin = 42 })
			vfx:spawnCrown({ at = T_LUZ + 2.84, dur = 0.85, pos = function() return craque.peito.Position end, palette = "cyan", count = 6, scale = 1.0, seed = 53 })
		end },
		{ T_LUZ + 3.74, function()
			cala("torcida1", 0.2) som("raio", 0.35) som("torcida2", 0.50)
			treme(T_LUZ + 3.74, 0.42) for _, f in festa do f:Emit(45) end
			vfx:spawnRevealStar({ at = T_LUZ + 3.74, dur = 1.65, pos = function() return craque.peito.Position end, palette = "gold", scale = 0.88 })
			vfx:spawnCrown({ at = T_LUZ + 3.74, dur = 1.65, pos = function() return craque.peito.Position end, palette = "gold", count = 12, scale = 1.15, seed = 77 })
			vfx:spawnOrbitRibbon({ at = T_LUZ + 3.74, dur = 1.7, pos = function() return O + V(0, 0.2, 0) end, palette = "cyan", r0 = 4.6, r1 = 2.9, y0 = 0.7, y1 = 4.2, turns = 1.1, phase = 0 })
			vfx:spawnOrbitRibbon({ at = T_LUZ + 3.74, dur = 1.7, pos = function() return O + V(0, 0.2, 0) end, palette = "gold", r0 = 4.6, r1 = 2.9, y0 = 1.1, y1 = 4.6, turns = 1.1, phase = pi })
			vfx:spawnLightning({ at = T_LUZ + 3.74, life = 0.16, a = O + V(-3.8, 0.3, -1.2), b = O + V(-1.2, 5.2, -1.0), palette = "cyan", w = 0.18, branches = 2, seed = 81 })
			vfx:spawnLightning({ at = T_LUZ + 3.78, life = 0.16, a = O + V(3.8, 0.3, -1.2), b = O + V(1.2, 5.2, -1.0), palette = "gold", w = 0.18, branches = 2, seed = 95 })
		end },
	}
	table.sort(avisos, function(a, b) return a[1] < b[1] end)
	local proximo = 1

	-- a bola do chute ate o angulo, com efeito: k de 0 a 1
	local saiu, entrou = O + V(0, meia, 0), GOL + Cena.CANTO
	local function caminho(k: number): Vector3
		return saiu:Lerp(entrou, k) + V(-9 * math.sign(Cena.CANTO.X) * k * (1 - k) * 2, 9 * k * (1 - k), 0)
	end
	local LADO = math.sign(Cena.CANTO.X)
	local X_GOLEIRO = -5 * LADO -- comeca do lado errado: mesmo esticado nao chega perto

	local cam = workspace.CurrentCamera
	local filmado: any = nil -- camera pedida pelo voo espacial
	local function irAoEspaco()
		bolaVoo:PivotTo(LONGE)
		rede:largar()
		local b = Modelos.bola(1.6, false, area)
		b.Parent = pasta
		bolaEspaco = b
		local plano = ZonasVoo.planejar(2e10)
		s.plano = plano
		s.voo = VooEspacial.nova({
			plano = plano, bola = b, furo = 2, mult = 100, fatorSorte = 1, cor = Color3.fromRGB(255, 200, 110), ui = { calmo = false }, pasta = pasta,
			destino = O + V(0, 300, 0), camFinal = O + V(0, 300, 15), tocar = function() end, tremer = function() end,
			posicionar = function(de, para, fov) filmado = { de, para, fov } end,
		})
	end
	local function voltarDoEspaco()
		if s.voo then
			s.voo:acabar()
			s.voo = nil
		end
		if bolaEspaco then
			bolaEspaco:Destroy()
			bolaEspaco = nil
		end
	end

	local inicio, ultimoSome, antes = os.clock(), 0, 0
	local maiorSorte, ultimoInteiro, tPulo = 1, 1, -10
	local recebeu, foi, voltou, caiu, comemorou, bolaShowAtiva = false, false, false, false, false, false
	local function quadro()
		local T = os.clock() - inicio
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
		local dt = math.min(T - antes, 0.1)
		antes = T
		while avisos[proximo] and T >= avisos[proximo][1] do
			if T - avisos[proximo][1] < 0.4 then
				avisos[proximo][2]()
			end
			proximo += 1
		end
		if os.clock() - ultimoSome > 0.25 then -- pega pets e pecas que aparecerem no meio
			ultimoSome = os.clock()
			some()
		end
		semTelas()
		some(true)

		-- JOGADOR: corrida e chute
		local noChute = T < T_ESPACO
		if ator then
			if noChute then
				local c = curva(RITMO_CHUTE, T)
				local z = 1.9 + (1.95 - c) * 7.2
				local r, k, p = correr((z - 1.9) / 4.3 * -pi + pi * 0.5), poseEm(CHUTE, math.max(c, 1.72)), {}
				local w = suave(c, 1.5, 1.8)
				for n, v in k do
					p[n] = (r[n] or ZERO):Lerp(v, w)
				end
				local base = CF(O + V(-0.35, 0, math.max(z, 1.2)))
				posarAtor(ator, base, p, Y0)
				if ator.r15 then -- crava o pe de apoio ao lado da bola
					local pe = (ator.c0 * ator.r[ator.m.LeftFoot]).Position
					posarAtor(ator, base + (O + V(-1.12, 0, 1.75) - pe) * V(1, 0, 1) * suave(c, 1.82, 2.02), p, Y0)
				end
			else
				ator.m:Destroy()
				ator = nil
			end
		end

		-- BOLA, GOLEIRO E REDE
		local W = reta(RITMO_VOO, T - T_CHUTE) -- tempo do voo, ja com a camera lenta
		local falta = VOO - W
		local ritmo = if T < T_CHUTE + 0.9 then 1 elseif T < T_GOL then 0.36 elseif not tRompe then 0.36 else 0.26 + 0.74 * suave(T, tRompe + 0.65, tRompe + 1.15)
		local pb = saiu
		if T < T_CHUTE then
			AberturaOvo.posar(bola, CF(saiu), V(1, 1, 1))
		elseif T < T_GOL then
			local k = W / VOO
			pb = caminho(k)
			local bt = T - T_CHUTE
			if bt < 0.12 then
				local a = -0.3 * exp(-bt * 14)
				AberturaOvo.posar(bola, CF(pb), V(1 - a * 0.5, 1 + a, 1 - a * 0.5))
			else
				bola:PivotTo(LONGE)
				bolaVoo:PivotTo(CF(pb) * ANG(-W * 17, W * 5, 0))
				fita.Enabled = true
			end
		elseif not recebeu then
			recebeu = true
			fita.Enabled = false
			bola:PivotTo(LONGE)
			rede:receber(bolaVoo, entrou, V(7 * LADO, 3, -76), COR_OURO, 2)
		end
		rede.ritmo = ritmo
		if recebeu and not foi then
			if tRompe then -- sobe reta para o ceu; no caminho da rede ela sumiria dentro da arquibancada
				local x = T - tRompe
				pb = furo + V(0, 9 * x + 44 * x * x, -2.5 * math.min(x * 3, 1))
				bolaVoo:PivotTo(CF(pb) * ANG(-x * 22, x * 6, 0))
			else
				pb = bolaVoo:GetPivot().Position
			end
			if not rede.furou and T > T_GOL + 1 then
				rede:romper()
			end
			if rede.furou and not tRompe then
				tRompe, furo = T, pb
				rede:largar()
				som("rasgo", 0.5, 0.08)
				som("estouro", 0.55)
				som("fogo", 0.25)
				treme(T, 1)
				local p = fiapos.Parent :: BasePart
				p.CFrame = CF(pb)
				fiapos:Emit(45)
				-- a bola sai em chamas
				fita:Clear()
				fita.Color, fita.Transparency, fita.WidthScale = CS(Color3.fromRGB(255, 205, 90), Color3.fromRGB(255, 70, 20)), NS(0.1, 1), NS(1.2, 0.1)
				fita.Brightness, fita.Lifetime, fita.Enabled = 1.3, 1.1, true
			end
		end
		if T < T_ESPACO or not comCamera then
			local anda = 1.4 * sin(T * 2.2) * (1 - suave(T, T_CHUTE + 0.3, T_CHUTE + 0.85))
			if T > T_CHUTE and falta > 0 and falta < 0.62 then
				goleiro:mirar(falta, entrou, X_GOLEIRO, false)
			end
			goleiro:atualizar(dt * (if T < T_CHUTE then 1 else ritmo), X_GOLEIRO + anda, false)
			if tRompe and not caiu and T > tRompe + 0.35 then
				caiu = true
				som("queda", 0.7)
			end
		end
		if tRompe and not comemorou then
			comemorou = true
			local torcida = campo:FindFirstChild("Torcida", true)
			if torcida and Efeitos.torcidaPula then
				Efeitos.torcidaPula(torcida, entrou, 3)
			end
		end

		-- ESPACO
		if T >= T_ESPACO and not foi then
			foi = true
			if comCamera then
				irAoEspaco()
			else
				rede:largar()
				bolaVoo:PivotTo(LONGE)
			end
		end
		if s.voo and T < T_ESCURO then
			local alvo = s.plano.subida * math.min((T - T_ESPACO) / (T_ESCURO - T_ESPACO), 0.995)
			if alvo > s.voo.t then
				s.voo:quadro(alvo - s.voo.t)
			end
		end
		if T >= T_ESCURO and not voltou then
			voltou = true
			voltarDoEspaco()
		end

		-- LUZ
		local aceso = clamp((T - T_LUZ) / 0.08, 0, 1)
		local pisca = if T > T_LUZ - 0.3 and T < T_LUZ and sin(T * 80) > 0.1 then 0.4 else 0
		local escuro = (if T >= T_ESCURO then 1 else 0) * (1 - aceso) * (1 - pisca)
		if not s.voo then
			Lighting.Brightness = luz0.Brightness * (1 - escuro)
			Lighting.Ambient = (luz0.Ambient :: Color3):Lerp(Color3.fromRGB(16, 12, 32), escuro)
			Lighting.OutdoorAmbient = (luz0.OutdoorAmbient :: Color3):Lerp(Color3.fromRGB(16, 12, 32), escuro)
			Lighting.ExposureCompensation = luz0.ExposureCompensation - 1.9 * escuro + 0.25 * aceso * exp(-(T - T_LUZ) * 5)
		end
		local palco = if T < T_ESPACO then 0.8 elseif T >= T_BATE then 1 else 0
		frenteLuz.Brightness = if T < T_ESPACO then 1.2 else 0.3 * aceso
		lado1Luz.Brightness, lado2Luz.Brightness = palco * (0.8 + 3.8 * escuro), palco * (0.8 + 2.3 * escuro)

		-- COMETA
		local q = clamp((T - (T_BATE - 0.7)) / 0.7, 0, 1)
		local caindo = T >= T_BATE - 0.7 and T < T_BATE
		local pc = (O + V(26, 150, -70)):Lerp(O + V(0, 1, 0), q)
		if caindo then
			cometa.CFrame = CF(pc)
			rastro.Enabled = true
			cometaLuz.Brightness = 2 + 8 * q
		elseif cometa.Position.Y > -3000 then
			cometa.CFrame = CF(O + V(0, 1, 0))
			cometa.Transparency = 1
			rastro.Enabled = T < T_BATE
			cometaLuz.Brightness = 10 * exp(-math.max(T - T_BATE, 0) * 4)
		end

		-- CRAQUE
		local tc = T - T_BATE
		local ta = T - T_LUZ
		local deslCraque = if ta >= 0 then curva(DESL_LAMINE, ta) else ZERO
		if tc >= 0 then
			local po = poseEm(ENTRADA, tc)
			if ta < 2.02 then
				setExpressao(craque, "serio", "brava")
			elseif ta < 3.68 then
				setExpressao(craque, "canto", "normal")
			else
				setExpressao(craque, "dentes", "normal")
			end
			local baseCraque = CF(O + deslCraque) * ANG(0, pi, 0)
			local vivo = suave(ta, 3.82, 4.18)
			if vivo > 0.001 then
				local resp = sin(ta * 2.7)
				local aceno = sin(ta * 1.4)
				po.Waist += V(1.8 * resp, 1.2 * aceno, 0) * vivo
				po.RightShoulder += V(0, 0, -1.6 * resp) * vivo
				po.LeftShoulder += V(0, 0, 1.6 * resp) * vivo
				local dirCam = baseCraque:VectorToObjectSpace(cam.CFrame.Position - craque.cabeca.Position)
				local yawCam = clamp(math.deg(math.atan2(-dirCam.X, math.max(-dirCam.Z, 0.5))), -16, 16)
				local pitchCam = clamp(math.deg(math.atan2(dirCam.Y, math.max(-dirCam.Z, 0.5))), -10, 10)
				po.Neck += V(-0.9 * resp + pitchCam * 0.45, yawCam * 0.55 + 1.5 * aceno, 2.2 * sin(ta * 1.9)) * vivo
			end
			for _, l in { "Left", "Right" } do -- sola sempre plana no chao (e em cima da bola)
				local a, j, r = po[l .. "Hip"], po[l .. "Knee"], po.Root
				po[l .. "Ankle"] = V(-(a.X + j.X + r.X), 0, -(a.Z + r.Z))
			end
			local passo = 0
			if ta > 0.22 and ta < 1.95 then
				passo = 0.14 * math.max(sin((ta - 0.22) / 0.52 * pi), 0) * (if ta < 0.74 then 1 else 0)
					+ 0.16 * math.max(sin((ta - 0.80) / 0.52 * pi), 0) * (if ta > 0.80 and ta < 1.32 then 1 else 0)
					+ 0.13 * math.max(sin((ta - 1.48) / 0.40 * pi), 0) * (if ta > 1.48 and ta < 1.88 then 1 else 0)
			end
			po.pula = V(0, passo, 0)
			posarCraque(craque, baseCraque, po, Y0)

			-- bola da apresentacao (colada nos pes nos dribles, depois travada sob a sola esquerda)
			if ta >= 0 then
				local pBola = O + curva(DESL_BOLA, ta) + V(0, meiaShow, 0)
				local travaPe = suave(ta, 1.92, 2.05)
				if travaPe > 0 then
					local solaE = (craque.peE * CF(0, -0.1 * craque.esc, -0.13 * craque.esc)).Position
					pBola = pBola:Lerp(V(solaE.X, Y0 + meiaShow, solaE.Z), travaPe)
				end
				local relB = pBola - O
				bolaShow:PivotTo(CF(pBola) * ANG(relB.Z / meiaShow, 0, -relB.X / meiaShow))
				if not bolaShowAtiva then
					bolaShowAtiva = true
					if showFita then
						showFita:Clear()
					end
				end
				if showFita then
					showFita.Enabled = ta > 0.05 and ta < 2.02
				end
			else
				bolaShow:PivotTo(LONGE)
				if showFita then
					showFita.Enabled = false
				end
			end

			-- 1, 2, 3 dedos saindo da mao direita erguida
			local mostraDedos = ta >= 2.24 and ta < 3.45
			for i = 1, 3 do
				local d = dedos[i]
				local tDedo = 2.24 + (i - 1) * 0.30
				if mostraDedos and ta >= tDedo then
					local k = CenaGolVFX.outBack(clamp((ta - tDedo) / 0.16, 0, 1))
					local ang = rad((i - 2) * 18)
					d.Transparency = 0
					d.CFrame = craque.maoD
						* CF((i - 2) * 0.16 * craque.esc, -0.28 * craque.esc, -0.04 * craque.esc)
						* ANG(0, 0, ang)
						* CF(0, -0.25 * craque.esc * k, 0)
				else
					d.Transparency = 1
					d.CFrame = LONGE
				end
			end
		end
		vfx:update(T, dt)
		contorno.Enabled = tc >= 0 and aceso < 1
		contorno.FillTransparency = pisca
		contorno.OutlineColor = COR_CRAQUE
		contorno.OutlineTransparency = 1 - suave(tc, 0.15, 0.7)
		local forca = suave(tc, 0.5, 1.8) * (1 - 0.55 * aceso)
		raioGui.Enabled = forca > 0.01
		raioGui.Brightness = 2 + 5 * escuro
		raioRoda.Rotation = T * 22
		for i, r in raios do
			local c = COR_CRAQUE:Lerp(COR_OURO, aceso)
			r.BackgroundColor3 = if i % 2 == 1 then c else c:Lerp(Color3.new(), 0.4)
			r.BackgroundTransparency = 1 - forca * 0.75
		end
		brasa.Rate = if tc > 0.2 and T < T_LUZ then 26 else 0

		-- ANEIS
		onda(anelChute, CF(O + V(0, 0.25, 0)), (T - T_CHUTE) / 0.5, 8, 0.2)
		if tRompe then
			onda(anelGol, CF(entrou + V(LADO, 0, -11)) * ANG(pi / 2, 0, 0), (T - tRompe) / 0.8, 24, 1.6)
		end
		onda(anelBate, CF(O + V(0, 0.3, 0)), tc / 0.7, 30, 0.5)
		onda(anelBate2, CF(O + V(0, 0.3, 0)), (tc - 0.1) / 1.1, 44, 1)
		onda(anelLuz, CF(O + V(0, 0.3, 0)), (T - T_LUZ) / 0.9, 40, 1.2)

		-- TELA (so placar de sorte no espaco; nenhum texto depois)
		local mostraPlacar = comCamera and s.textos and T >= T_ESPACO and T < T_ESCURO
		placar.Visible = mostraPlacar
		if mostraPlacar then
			local tTrava = clamp(Cena.SORTE_TRAVA, T_ESPACO + 0.5, T_ESCURO - 0.5)
			local sorteFinal = math.max(Cena.SORTE_FINAL, 1)
			local sorteTotal = if temMult then math.floor(sorteFinal * multJogador + 0.5) else sorteFinal
			local tMultEntra = tTrava + 0.15
			local tJunta = tMultEntra + 0.55
			local tCorreFim = tJunta + 0.50
			local n, soco = 1, 1
			local corExtra: Color3? = nil
			if T < tTrava then
				local p = clamp((T - T_ESPACO) / (tTrava - T_ESPACO), 0, 1)
				n = clamp(math.max(sorteFinal ^ p, maiorSorte), 1, sorteFinal)
				maiorSorte = n
				local inteiro = math.floor(n)
				if inteiro > ultimoInteiro then
					if inteiro <= 10 then
						tPulo = T
					end
					ultimoInteiro = inteiro
				end
				numEsc.Scale = 1 + 0.14 * exp(-(T - tPulo) * 14)
				multPlacar.Visible = false
			elseif not temMult then
				n = sorteFinal
				maiorSorte = n
				numEsc.Scale = 1
				multPlacar.Visible = false
				local x = T - tTrava
				soco = 1 + 0.34 * exp(-x * 11) - 0.05 * exp(-x * 9) * sin(x * 20)
			elseif T < tMultEntra then
				n = sorteFinal
				maiorSorte = n
				numEsc.Scale = 1
				multPlacar.Visible = false
				local x = T - tTrava
				soco = 1 + 0.24 * exp(-x * 12) - 0.04 * exp(-x * 10) * sin(x * 20)
			elseif T < tJunta then
				n = sorteFinal
				maiorSorte = n
				numEsc.Scale = 1
				multPlacar.Visible = true
				local xm = T - tMultEntra
				multEsc.Scale = 1 + 0.85 * exp(-xm * 15) - 0.10 * exp(-xm * 10) * sin(xm * 24)
				soco = 1 + 0.10 * exp(-xm * 14)
			elseif T < tCorreFim then
				local uM = clamp((T - tJunta) / 0.15, 0, 1)
				multPlacar.Visible = uM < 1
				multEsc.Scale = math.max((1 - uM) ^ 2, 0.01)
				local uC = clamp((T - (tJunta + 0.05)) / (tCorreFim - (tJunta + 0.05)), 0, 1)
				local alvoN = sorteFinal + (sorteTotal - sorteFinal) * (uC ^ 1.8)
				n = clamp(math.max(alvoN, maiorSorte), sorteFinal, sorteTotal)
				maiorSorte = n
				numEsc.Scale = 1 + 0.08 * sin(uC * pi)
				soco = 1 + 0.06 * uC
			else
				n = sorteTotal
				maiorSorte = n
				numEsc.Scale = 1
				multPlacar.Visible = false
				local xf = T - tCorreFim
				soco = 1 + 0.42 * exp(-xf * 9.5) - 0.07 * exp(-xf * 7.5) * sin(xf * 22)
				corExtra = Config.corSorte(n):Lerp(Color3.fromRGB(255, 245, 190), exp(-xf * 12) * 0.72)
			end
			numPlacar.Text = formatarSorte(n)
			numPlacar.TextColor3 = corExtra or Config.corSorte(n)
			local largAtual = placarLayout.AbsoluteContentSize.X / math.max(placarEsc.Scale, 0.01)
			local tetoLarg = (telaLargura * 0.92) / math.max(largAtual, 340)
			placarEsc.Scale = math.min(placarBaseEsc * soco, tetoLarg)
		end
		local luzTela = 0
		if comCamera then
			luzTela = math.max(
				0.9 * exp(-math.abs(T - T_ESPACO) * 9), 0.95 * exp(-math.abs(T - T_ESCURO) * 12), if T >= T_BATE then 0.5 * exp(-(T - T_BATE) * 12) else 0,
				if T >= T_LUZ then 0.6 * exp(-(T - T_LUZ) * 11) else 0, if tRompe then 0.45 * exp(-(T - tRompe) * 9) else 0)
		end
		clarao.BackgroundColor3 = if T > T_ESCURO - 0.35 and T < T_ESCURO + 0.4 then Color3.new() else BRANCO
		clarao.BackgroundTransparency = 1 - luzTela

		-- CAMERA
		if not comCamera then
			return
		end
		local pos, mira, fov
		if T < 1.3 then -- de frente, a corrida vem para cima da bola
			local k = suave(T, -0.8, 1.7)
			pos, mira, fov = O + V(3.1 - 1.2 * k, 1.5 + 0.2 * k, -5.6 + 0.9 * k), O + V(-0.55, 2.2, 3), 58 - 6 * k
		elseif T < 2.2 then -- de lado, arma a perna
			local k = (T - 1.3) / 0.9
			pos, mira, fov = O + V(9.6 - 1.2 * k, 2.3 - 0.8 * k, 0.6), O + V(-0.3, 2.5 - 0.3 * k, 1.6), 46 - 4 * k
		elseif T < T_CHUTE + 0.3 then -- o pe na bola
			local k = suave(T, 2.1, T_CHUTE + 0.4)
			pos, mira, fov = O + V(5.6 - 1.4 * k, 1.1 + 0.3 * k, -3.8 - 0.8 * k), O + V(-0.2, 1.7, 0.5), 54 + 8 * exp(-math.max(T - T_CHUTE, 0) * 6) * (if T > T_CHUTE then 1 else 0)
		elseif W < 0.93 then -- atras da bola
			local k = W / VOO
			pos, mira, fov = pb + V(-1.5 * LADO, 2.6, 11), pb:Lerp(GOL + V(3 * LADO, 7, 0), 0.55), 70 + 8 * k
		elseif T < T_ESPACO then -- o goleiro voa, a bola passa por cima e a rede estoura
			local k = suave(T, T_CHUTE + 0.95, T_GOL + 0.9)
			pos = GOL + V((3 + 5 * k) * LADO, 4.2 + 1.2 * k, 30 - 10 * k)
			mira, fov = GOL + V((6 + 4 * k) * LADO, 7.4 + 1.6 * k, 0), 56
			if tRompe then
				mira = mira:Lerp(pb, suave(T, tRompe, tRompe + 0.45))
				fov += 12 * suave(T, tRompe + 0.2, tRompe + 0.9)
			end
		elseif T < T_ESCURO and filmado then -- espaco
			local x = T - T_ESPACO
			pos = filmado[1] + V(1.2 * sin(x * 0.9), -0.6, -3)
			mira, fov = filmado[2] + V(0, 0.4, 0), filmado[3] - 4
		elseif T < T_BATE then -- olha o meteoro cair
			pos, fov = O + V(-2.5, 1.3, 15), 66
			mira = (O + V(0, 9, -10)):Lerp(pc, if caindo then 0.75 else 0):Lerp(O + V(0, 2.4, 0), suave(q, 0.45, 1))
		elseif T < T_LUZ then -- a silhueta levanta
			local k = suave(tc, 0.1, 2.9)
			pos, mira, fov = O + V(-2.5 + 2.7 * k, 1.3 - 0.4 * k, 12 - 4.4 * k), O + V(0, 2.2 + 1.0 * k, 0), 56 - 2 * k
		elseif ta < 2.02 then -- apresentacao 1: camera baixa perto das chuteiras e da bola nos dribles
			local k = ta / 2.02
			local varre = -1.4 + 2.8 * suave(ta, 0.1, 1.9)
			pos = O + V(deslCraque.X * 0.72 + varre * 0.4, 1.15 + 0.35 * k, 6.1 + 0.5 * sin(k * pi))
			mira = O + V(deslCraque.X * 0.92, 1.45 + 0.55 * k, 0.85)
			fov = 54 + 6 * exp(-ta * 7) - 3 * exp(-math.abs(ta - 1.08) * 9)
		elseif ta < 3.68 then -- apresentacao 2: arco rapido para o corpo inteiro/superior nos 1, 2, 3 dedos
			local k = suave(ta, 2.02, 3.62)
			local angC = rad(-20 + 30 * k)
			local distC = 7.2 - 0.6 * k
			pos = O + V(distC * sin(angC), 1.75 + 1.35 * k, distC * cos(angC) + 0.2)
			mira = O + V(-0.42 * (1 - k * 0.35), 2.75 + 0.70 * k, 0.25)
			local socoD = 2.6 * (exp(-math.abs(ta - 2.24) * 14) + exp(-math.abs(ta - 2.54) * 14) + exp(-math.abs(ta - 2.84) * 14))
			fov = 52 - 3 * k - socoD
		else -- apresentacao 3: soco nos bracos cruzados + aproximacao suave no rosto vivo
			local x = ta - 3.68
			local k = suave(ta, 3.74, 5.35)
			local angC = rad(10 * (1 - k) - 3 * sin(x * 0.9))
			local distC = 6.6 - 1.6 * k
			local yRosto = craque.cabeca.Position.Y
			local alvo = craque.peito.Position:Lerp(craque.cabeca.Position - V(0, 0.22, 0), 0.35 + 0.50 * k)
			pos = O + V(distC * sin(angC), 2.75 + (yRosto - 0.18 - O.Y - 2.75) * k, distC * cos(angC) + 0.15)
			mira = alvo
			fov = 48 - 4 * k + 8 * exp(-x * 9)
		end
		local f = tremor.f * exp(-math.max(T - tremor.t, 0) * 4) + 0.015
		local function r(i: number): number
			return math.noise(T * 12, i * 7.3) * f
		end
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(pos + V(r(1), r(2), r(3)), mira + V(r(4), r(5), 0)) * ANG(0, 0, rad(r(6) * 2))
		cam.FieldOfView = clamp(fov, 20, 100)
		cam.Focus = CF(mira)
	end
	ativa = s
	table.insert(s.conexoes, jogador.CharacterRemoving:Connect(function()
		Cena.parar()
	end))
	-- espera os sons carregarem para nada entrar atrasado
	local limite = os.clock() + 4
	while os.clock() < limite do
		local pronto = true
		for _, a in tocadores do
			pronto = pronto and a.IsReady
		end
		if pronto then
			break
		end
		task.wait()
	end
	if ativa ~= s then
		return false, "parada antes de comecar"
	end
	inicio = os.clock()
	RunService:BindToRenderStep("CenaGol", Enum.RenderPriority.Last.Value, function()
		local ok, erro = xpcall(quadro, debug.traceback)
		if not ok then -- nunca deixa a camera presa
			warn("[CenaGol] " .. tostring(erro))
			Cena.parar()
		end
	end)
	return true
end

return Cena
