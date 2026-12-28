-- Cena para gravar videos (v3): corrida e chute em camera lenta real, goleiro com impulso/voo/queda, bola rasgando a rede em -Z sobre a arquibancada ate o espaco,
-- placar de sorte com multiplicador do jogador, e jogada completa do Lamine (queda em P, 3 marcadores, gol de canhota na rede inteira, comemoracao 304 na beirada B).
-- So aparece na tela de quem ligou, nao da premio e nao mexe em nada salvo. Quem liga: StarterPlayerScripts.CenaGravacao.
--   0,0 a 1,6: corrida acelerando         1,6 a 2,6: camera lenta real ate o contato na bola
--   2,6 a 4,7: voo curvo, goleiro voa e cai, gol no angulo     4,7 a 7,4: rede rasga, bola segue em -Z sobre a arquibancada e curva suave pro espaco
--   7,4 a 12,1: espaco com placar de sorte (4,7 s)             12,1 a 14,3: campo escuro, meteoro em P, silhueta que revela uma vez so no clarao
--   14,3 a 20,6: 3 dribles em 3 marcadores e gol de esquerda   20,6 a 27,5: corrida ate B, gesto 3-0-4 no peito e pose final viva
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
local CenaGolJogada = require(script.Parent:WaitForChild("CenaGolJogada")) :: any
local Areas = require(ReplicatedStorage:WaitForChild("ChuteDeAuraAreas"):WaitForChild("ConfigAreas"))

local Cena = {}

-- >>> AJUSTE AQUI <<<
Cena.CRAQUE = "lamineanimal" -- id do craque que entra (qualquer um do Elenco)
Cena.ESCALA = 1.15 -- tamanho do craque (1 = do tamanho de um jogador)
Cena.CANTO = Vector3.new(13.4, 11.8, 0) -- onde a bola entra no 1o gol: lado e altura (gol: 18 para cada lado, 15 de altura)
-- Marcos do roteiro v3 (tudo e calculado a partir daqui; total <= 28 s). O Codex/Claude usa `Cena.marcos`, `P` e `B`.
local MARCOS = {
	inicio = 0.0,
	lento = 1.6,
	chute = 2.6,
	gol = 4.7,
	rasga = 4.9,
	sobe = 5.7,
	espaco = 7.4,
	escuro = 12.1,
	bate = 12.85,
	luz = 14.3,
	gol2 = 20.6,
	beirada = 23.0,
	fim = 27.5,
}
Cena.marcos = MARCOS
Cena.TOTAL = MARCOS.fim -- 27,5 s (<= 28 s)
Cena.SORTE_FINAL = 100 -- sorte maxima da bola no espaco
Cena.SORTE_TRAVA = MARCOS.espaco + 2.5 -- 9,9 s (sobe 1.00X -> 100X em 2,5 s; depois entra xMult e o total)
Cena.P_REL = Vector3.new(0, 0, -85) -- P = O + P_REL (75 do gol)
Cena.B_REL = Vector3.new(42, 0, 24) -- B = GOL + B_REL (beirada +X junto da arquibancada)
function Cena.pontos(O: Vector3, GOL: Vector3): (Vector3, Vector3)
	return O + Cena.P_REL, Vector3.new(GOL.X + Cena.B_REL.X, O.Y, GOL.Z + Cena.B_REL.Z)
end

local T_LENTO, T_CHUTE, T_GOL, T_RASGA, T_SOBE, T_ESPACO, T_ESCURO, T_BATE, T_LUZ, T_GOL2, T_BEIRADA =
	MARCOS.lento, MARCOS.chute, MARCOS.gol, MARCOS.rasga, MARCOS.sobe, MARCOS.espaco, MARCOS.escuro, MARCOS.bate, MARCOS.luz, MARCOS.gol2, MARCOS.beirada
local COR_CRAQUE, COR_OURO = Color3.fromRGB(45, 255, 200), Color3.fromRGB(255, 207, 64)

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

-- POSES DO COMECO (corrida com aceleracao real e chute em camera lenta com quadril girando antes da perna)
local function correr(f: number, forca: number?): any
	local s, c = sin(f), cos(f)
	local k = forca or 1
	local function perna(a, b)
		return 14 + 48 * a * k, -(18 + 80 * math.max(0, cos(math.atan2(a, b) + 0.35)) ^ 1.4 * k)
	end
	local hd, jd = perna(s, c)
	local he, je = perna(-s, -c)
	return {
		Root = V(-8 * k, 10 * s * k, 3 * c * k), Waist = V(-15 * k, -18 * s * k, 0), Neck = V(13 * k, 8 * s * k, 0),
		RightHip = V(hd, 0, 3), RightKnee = V(jd, 0, 0), RightAnkle = V(-10 * s - 4, 0, 0),
		LeftHip = V(he, 0, -3), LeftKnee = V(je, 0, 0), LeftAnkle = V(10 * s - 4, 0, 0),
		RightShoulder = V(-52 * s * k, 0, 12), LeftShoulder = V(52 * s * k, 0, -12),
		RightElbow = V(82 - 14 * s, 0, 0), LeftElbow = V(82 + 14 * s, 0, 0),
		pula = V(0, 0.36 * s * s * k, 0),
	}
end
-- Coreografia do chute: c = 1.60 (pe de apoio plantando) -> 2.15 (perna armada) -> 2.40 (quadril gira antes da perna!) -> 2.60 (contato na bola!) -> 3.45 (embalo)
local CHUTE = trilhas({
	{ t = 1.55, Root = V(-8, -4, 0), Waist = V(-14, 12, 0), Neck = V(10, -8, 0), LeftHip = V(52, 0, -4), LeftKnee = V(-26, 0, 0), LeftAnkle = V(8, 0, 0), RightHip = V(-32, 0, 6), RightKnee = V(-58, 0, 0), RightAnkle = V(-16, 0, 0), RightShoulder = V(36, 0, 20), RightElbow = V(62, 0, 0), LeftShoulder = V(-26, 0, -34), LeftElbow = V(52, 0, 0), pula = V(0, 0.14, 0) },
	{ t = 1.88, Root = V(4, -24, 6), Waist = V(6, 30, 2), Neck = V(-10, -12, 0), LeftHip = V(28, 0, -8), LeftKnee = V(-28, 0, 0), LeftAnkle = V(4, 0, 0), RightHip = V(-56, 0, 10), RightKnee = V(-98, 0, 0), RightAnkle = V(-28, 0, 0), RightShoulder = V(-42, 0, 42), RightElbow = V(32, 0, 0), LeftShoulder = V(56, 0, -78), LeftElbow = V(20, 0, 0), pula = V() },
	{ t = 2.18, Root = V(8, -32, 10), Waist = V(12, 38, 4), Neck = V(-16, -10, 0), LeftHip = V(18, 0, -10), LeftKnee = V(-34, 0, 0), LeftAnkle = V(10, 0, 0), RightHip = V(-68, 0, 12), RightKnee = V(-118, 0, 0), RightAnkle = V(-38, 0, 0), RightShoulder = V(-58, 0, 50), RightElbow = V(24, 0, 0), LeftShoulder = V(68, 0, -94), LeftElbow = V(14, 0, 0), pula = V() },
	-- Quadril ja abriu para frente enquanto a canela direita ainda vem chicoteando atras!
	{ t = 2.42, Root = V(6, 4, 8), Waist = V(-4, 14, 2), Neck = V(-10, 4, 0), LeftHip = V(8, 0, -8), LeftKnee = V(-26, 0, 0), LeftAnkle = V(12, 0, 0), RightHip = V(-14, 0, 6), RightKnee = V(-92, 0, 0), RightAnkle = V(-42, 0, 0), RightShoulder = V(-12, 0, 58), RightElbow = V(22, 0, 0), LeftShoulder = V(24, 0, -84), LeftElbow = V(16, 0, 0), pula = V() },
	-- Contato seco do peito do pe na bola (c = 2.60)
	{ t = 2.60, Root = V(6, 14, 6), Waist = V(-20, -16, 0), Neck = V(-6, 10, 0), LeftHip = V(-4, 0, -6), LeftKnee = V(-18, 0, 0), LeftAnkle = V(10, 0, 0), RightHip = V(36, 0, 0), RightKnee = V(-12, 0, 0), RightAnkle = V(-38, 0, 0), RightShoulder = V(26, 0, 64), RightElbow = V(20, 0, 0), LeftShoulder = V(-34, 0, -72), LeftElbow = V(18, 0, 0), pula = V() },
	-- Follow-through explosivo com pequeno salto do pe de apoio
	{ t = 2.86, Root = V(12, 24, 4), Waist = V(-4, -34, 0), Neck = V(-6, 18, 0), LeftHip = V(-16, 0, -5), LeftKnee = V(-14, 0, 0), LeftAnkle = V(-14, 0, 0), RightHip = V(82, 0, -6), RightKnee = V(-14, 0, 0), RightAnkle = V(-24, 0, 0), RightShoulder = V(-14, 0, 84), RightElbow = V(26, 0, 0), LeftShoulder = V(-64, 0, -48), LeftElbow = V(28, 0, 0), pula = V(0, 0.32, 0) },
	{ t = 3.22, Root = V(0, 8, 0), Waist = V(-14, -10, 0), Neck = V(6, 6, 0), LeftHip = V(22, 0, -6), LeftKnee = V(-42, 0, 0), LeftAnkle = V(18, 0, 0), RightHip = V(38, 0, 6), RightKnee = V(-56, 0, 0), RightAnkle = V(12, 0, 0), RightShoulder = V(12, 0, 42), RightElbow = V(38, 0, 0), LeftShoulder = V(6, 0, -44), LeftElbow = V(38, 0, 0), pula = V() },
	{ t = 3.65, Root = V(), Waist = V(-3, 0, 0), Neck = V(-4, 0, 0), LeftHip = V(4, 0, -5), LeftKnee = V(-8, 0, 0), LeftAnkle = V(4, 0, 0), RightHip = V(2, 0, 6), RightKnee = V(-8, 0, 0), RightAnkle = V(4, 0, 0), RightShoulder = V(4, 0, 12), RightElbow = V(16, 0, 0), LeftShoulder = V(4, 0, -12), LeftElbow = V(16, 0, 0), pula = V() },
})
-- Tempo real -> tempo da coreografia do chute (camera lenta real entre lento=1.6 e chute=2.6, retorno seco logo apos 2.74!)
local RITMO_CHUTE = {
	{ 0.00, 0.00 }, { 0.85, 0.72 }, { T_LENTO, 1.62 }, { 2.05, 1.98 }, { 2.35, 2.28 }, { 2.50, 2.45 }, { T_CHUTE, 2.60 }, { 2.74, 2.67 }, { 3.10, 3.08 }, { 3.65, 3.65 },
}
local function escalaTempoChute(T: number): number
	if T < T_LENTO - 0.14 then
		return 1
	elseif T < T_LENTO + 0.06 then
		return 1 - 0.78 * suave(T, T_LENTO - 0.14, T_LENTO + 0.06)
	elseif T < T_CHUTE + 0.12 then
		return 0.22
	elseif T < T_CHUTE + 0.22 then
		return 0.22 + 0.78 * suave(T, T_CHUTE + 0.12, T_CHUTE + 0.22)
	end
	return 1
end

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
-- tempo do voo da bola ate o gol: velocidade real sem congelar o goleiro
local VOO = T_GOL - T_CHUTE
local RITMO_VOO = { { 0, 0 }, { 0.14, 0.04 }, { 0.24, 0.14 }, { VOO, VOO } }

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
	if s.jogada then
		pcall(s.jogada.destruir, s.jogada)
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
	local P, B = Cena.pontos(O, GOL)

	local pasta = Instance.new("Folder")
	pasta.Name = "CenaGol"
	pasta.Parent = workspace
	local s: any = {
		pasta = pasta, conexoes = {}, guardado = {}, comCamera = comCamera, textos = true,
		fov = workspace.CurrentCamera.FieldOfView, marcos = table.clone(MARCOS), O = O, GOL = GOL, P = P, B = B,
	}
	local function guarda(obj: any, props: { string })
		s.guardado[obj] = s.guardado[obj] or {}
		for _, k in props do
			if s.guardado[obj][k] == nil then
				s.guardado[obj][k] = obj[k]
			end
		end
	end

	-- elenco (Lamine, 3 marcadores, bola da jogada e 3-0-4 ficam no modulo CenaGolJogada)
	local ator = criarAtor(pasta)
	local goleiro = Goleiro.novo(modeloGoleiro, pasta, 0.42, GOL.Z - 0.8, GOL.X)

	-- bola: uma do tamanho do pe do jogador e outra maior para o voo
	local bola = Modelos.bola(0.95, false, area)
	bola.Parent = pasta
	local meia = bola:GetExtentsSize().Y / 2
	local bolaVoo = Modelos.bola(1.6, false, area)
	bolaVoo.Parent = pasta
	bolaVoo:PivotTo(LONGE)
	local bolaEspaco: Model? = nil

	-- a rede parada do mapa e escondida pela rede viva: guarda antes para devolver igual
	for _, p in gol:GetChildren() do
		if p.Name == "Rede" and p:IsA("BasePart") then
			guarda(p, { "LocalTransparencyModifier" })
		end
	end
	local rede = RedeViva.nova(gol, GOL, pasta)
	s.rede = rede

	-- raios atras da silhueta em P (somem logo apos o clarao de luz)
	local raioPeca, raioRoda = AberturaOvo.raios(P + V(0, 3.4, -7), COR_CRAQUE, 34, pasta)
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
	local poeira = emissor(pasta, P + V(0, 0.4, 0), { Texture = FUMACA, Color = CS(Color3.fromRGB(150, 140, 200)), Size = NS(2, 7), Transparency = NS(0.35, 1), Lifetime = NR(0.9, 2.1), Speed = NR(10, 28), SpreadAngle = Vector2.new(86, 86), Drag = 3, LightEmission = 0.15 })
	local brasa = emissor(pasta, P + V(0, 0.4, 0), { Texture = BRILHO, Color = CS(COR_CRAQUE), Size = NS(0.32, 0), Lifetime = NR(1.2, 2.6), Speed = NR(5, 13), SpreadAngle = Vector2.new(60, 60), Drag = 1, LightEmission = 1, Brightness = 3 })
	local festa = {}
	for _, x in { -7, 7 } do
		table.insert(festa, emissor(pasta, B + V(4, 0.6, x * 0.5), { Texture = BRILHO, Color = CS(COR_OURO, COR_CRAQUE), Size = NS(0.34, 0.06), Lifetime = NR(1.8, 3.4), Speed = NR(16, 34), SpreadAngle = Vector2.new(34, 34), Acceleration = V(0, -13, 0), Drag = 0.8, LightEmission = 0.6, Brightness = 1.2 }))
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
	local frente, frenteLuz = lampada(Color3.fromRGB(255, 238, 222), 24)
	local lado1, lado1Luz = lampada(COR_CRAQUE, 20)
	local lado2, lado2Luz = lampada(Color3.fromRGB(255, 90, 210), 20)
	frente.CFrame, lado1.CFrame, lado2.CFrame = CF(P + V(3.5, 6.5, 8)), CF(P + V(-5, 5, -4)), CF(P + V(5, 4, -4.5))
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
		{ 0, function() som("plateia", 0.35, 4) end },
		{ T_CHUTE, function() som("chute", 0.60) grama:Emit(14) faisca:Emit(24) treme(T_CHUTE, 0.22) end },
		{ T_CHUTE + 0.95, function() som("bolaPassa", 0.55) end },
		{ T_GOL - 0.15, function() cala("plateia", 0.30) end },
		{ T_GOL + 0.18, function() som("torcidaGol", 0.30) end },
		{ T_ESPACO - 0.18, function() cala("fogo", 0.16) cala("torcidaGol", 0.16) cala("estouro", 0.16) end },
		{ T_ESPACO, function() if comCamera then som("espaco", 0.56) som("arranque", 0.34, 0.5) end end },
		{ T_ESCURO - 0.25, function() cala("espaco", 0.22) end },
		{ T_BATE - 1.4, function() som("meteoro", 0.62) end },
		{ T_BATE, function() som("impacto", 0.62) poeira:Emit(42) brasa:Emit(48) treme(T_BATE, 0.75) end },
		{ T_LUZ - 1.35, function() som("crescente", 0.44, 6.9) end },
		{ T_LUZ - 0.18, function() cala("crescente", 0.16) cala("impacto", 0.16) end },
		{ T_LUZ, function() som("revela", 0.44) som("torcida1", 0.34) poeira:Emit(18) treme(T_LUZ, 0.38) end },
	}
	table.sort(avisos, function(a, b) return a[1] < b[1] end)
	local proximo = 1

	-- Parte do Lamine (visual, 3 marcadores, dribles, 2o gol, comemoracao 304 em B)
	local jogada = CenaGolJogada.novo({
		pasta = pasta, id = Cena.CRAQUE, esc = Cena.ESCALA, area = area,
		O = O, GOL = GOL, P = P, B = B, Y0 = Y0, marcos = MARCOS, goleiro = goleiro, rede = rede,
		som = som, cala = cala, treme = treme, faisca = faisca, poeira = poeira, festa = festa,
	})
	s.jogada = jogada

	-- a bola do chute ate o angulo, com efeito: k de 0 a 1
	local saiu, entrou = O + V(0, meia, 0), GOL + Cena.CANTO
	local function caminho(k: number): Vector3
		return saiu:Lerp(entrou, k) + V(-9 * math.sign(Cena.CANTO.X) * k * (1 - k) * 2, 9 * k * (1 - k), 0)
	end
	local LADO = math.sign(Cena.CANTO.X)
	local X_GOLEIRO = -3.2 * LADO -- parte perto do centro: antecipa, impulsiona, voa e cai de verdade!

	-- Curva unica e lisa apos rasgar a rede (u = T - tRompe, 0..2.5 s): segue em -Z passando abaixo da Placa (Y=20.5 em Z=-20),
	-- passa livre por cima da parede/arquibancada do fundo (Y=26 em Z=-48) e curva suave pro espaco sem quina!
	local curvaSaida: { any }? = nil
	local function montarSaida(origem: Vector3)
		local ox = origem.X - GOL.X
		local oy = origem.Y - GOL.Y
		local oz = origem.Z - GOL.Z
		curvaSaida = {
			{ -0.16, GOL + V(ox - 0.6 * LADO, oy - 0.4, oz + 12.2) }, -- guia de entrada pra velocidade continua na saida da rede!
			{ 0.00, GOL + V(ox, oy, oz) },
			{ 0.18, GOL + V(ox + 0.7 * LADO, math.min(oy + 2.4, 15.6), -24.0) }, -- passa limpo abaixo da Placa (20.5..31.5)
			{ 0.56, GOL + V(ox + 2.1 * LADO, 34.5, -48.0) }, -- 8.5 studs acima da parede/cornija (Y=26 em Z=-48)
			{ T_SOBE - T_RASGA, GOL + V(ox + 2.8 * LADO, 50.0, -64.0) }, -- passada a arquibancada, curva suave pra cima!
			{ 1.45, GOL + V(ox + 3.8 * LADO, 118.0, -96.0) },
			{ T_ESPACO - T_RASGA + 0.1, GOL + V(ox + 4.6 * LADO, 272.0, -118.0) },
			{ T_ESPACO - T_RASGA + 0.45, GOL + V(ox + 5.2 * LADO, 355.0, -124.0) }, -- guia de saida sem frear antes do espaco
		}
	end
	local function posSaida(u: number): (Vector3, Vector3)
		local ch = curvaSaida :: { any }
		local p = curva(ch, u)
		local p2 = curva(ch, u + 0.03)
		local d = p2 - p
		return p, if d.Magnitude > 1e-4 then d.Unit else V(0, 0.7, -0.7)
	end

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
	local maiorSorte, ultimoInteiro, tPulo, ultimoPasso = 1, 1, -10, 0
	local recebeu, foi, voltou, caiu, comemorou = false, false, false, false, false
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

		-- JOGADOR: corrida com aceleracao real + camera lenta unificada (corpo, grama, faiscas) em lento..chute
		local escT = if T < T_ESPACO then escalaTempoChute(T) else 1
		grama.TimeScale, faisca.TimeScale = escT, escT
		local zAtor = 1.2
		local noChute = T < T_ESPACO
		if ator then
			if noChute then
				local c = reta(RITMO_CHUTE, T)
				local uCorr = clamp(c / 1.62, 0, 1)
				-- aceleracao suave: sai de z=15.5 (lento) e chega em z=2.0 com velocidade real, passada casada com a distancia!
				zAtor = if c <= 1.62 then 15.5 - 13.5 * (0.45 * uCorr + 0.55 * uCorr * uCorr) else math.max(2.0 - (c - 1.62) * 1.15, 0.75)
				local distPerc = 15.5 - zAtor
				local fase = distPerc / 2.65 * pi
				if T < T_LENTO and math.floor(fase / pi) > ultimoPasso then
					ultimoPasso = math.floor(fase / pi)
					local gp = grama.Parent :: BasePart
					gp.CFrame = CF(O + V(-0.35, 0.25, zAtor))
					grama:Emit(4)
				end
				local r, k, p = correr(fase, 0.65 + 0.35 * uCorr), poseEm(CHUTE, math.max(c, 1.55)), {}
				local w = suave(c, 1.48, 1.72)
				for n, v in k do
					p[n] = (r[n] or ZERO):Lerp(v, w)
				end
				local base = CF(O + V(-0.35, 0, zAtor))
				posarAtor(ator, base, p, Y0)
				if ator.r15 then -- crava o pe de apoio firme ao lado da bola (sem deslizar)
					local pe = (ator.c0 * ator.r[ator.m.LeftFoot]).Position
					posarAtor(ator, base + (O + V(-1.12, 0, 0.55) - pe) * V(1, 0, 1) * suave(c, 1.66, 1.92), p, Y0)
				end
			else
				ator.m:Destroy()
				ator = nil
			end
		end

		-- BOLA, GOLEIRO E REDE (1o gol)
		local W = reta(RITMO_VOO, T - T_CHUTE)
		local falta = VOO - W
		local pb, tangSaida = saiu, V(0, 0, -1)
		if T < T_CHUTE then
			AberturaOvo.posar(bola, CF(saiu), V(1, 1, 1))
		elseif T < T_GOL then
			local bt = T - T_CHUTE
			if bt < 0.16 then
				-- contato em camera lenta: a bola amassa no eixo do chute e depois dispara seca na velocidade cheia!
				local uAm = bt / 0.16
				local amassa = sin(uAm * pi)
				pb = saiu + V(0, 0.18 * uAm, -0.45 * uAm)
				AberturaOvo.posar(bola, CF(pb), V(1 + 0.32 * amassa, 1 + 0.20 * amassa, 1 - 0.34 * amassa))
			else
				local k = W / VOO
				pb = caminho(k)
				bola:PivotTo(LONGE)
				bolaVoo:PivotTo(CF(pb) * ANG(-W * 17, W * 5, 0))
				fita.Enabled = true
			end
		elseif not recebeu then
			recebeu = true
			fita.Enabled = false
			bola:PivotTo(LONGE)
			rede:receber(bolaVoo, entrou, V(5 * LADO, 3, -78), COR_OURO, 2)
		end
		rede.ritmo = 1
		if recebeu and not foi then
			if tRompe and curvaSaida then
				-- curva unica e lisa: rasga em -Z, passa sob a Placa e sobre a arquibancada do fundo, curvando suave pro espaco!
				local u = T - tRompe
				pb, tangSaida = posSaida(u)
				bolaVoo:PivotTo(CF(pb) * ANG(-u * 26, u * 6, 0))
			else
				pb = bolaVoo:GetPivot().Position
			end
			if not rede.furou and T >= T_RASGA then
				rede:romper()
			end
			if rede.furou and not tRompe then
				tRompe, furo = T, pb
				montarSaida(pb)
				rede:largar()
				som("rasgo", 0.28, 0.08)
				som("estouro", 0.28)
				som("fogo", 0.12)
				treme(T, 0.85)
				local p = fiapos.Parent :: BasePart
				p.CFrame = CF(pb)
				fiapos:Emit(45)
				fita:Clear()
				fita.Color, fita.Transparency, fita.WidthScale = CS(Color3.fromRGB(255, 205, 90), Color3.fromRGB(255, 70, 20)), NS(0.1, 1), NS(1.2, 0.1)
				fita.Brightness, fita.Lifetime, fita.Enabled = 1.3, 1.1, true
			end
		end
		-- Goleiro do 1o gol em velocidade real (antecipa, impulsiona, voa e cai sob gravidade, sem boiar!)
		if T < T_ESPACO then
			local anda = 1.2 * sin(T * 2.4) * (1 - suave(T, T_CHUTE + 0.25, T_CHUTE + 0.75))
			if T > T_CHUTE + 0.15 and falta > 0.02 and falta < 0.62 then
				goleiro:mirar(falta, entrou, X_GOLEIRO, false)
			end
			goleiro:atualizar(dt, X_GOLEIRO + anda, false)
			if tRompe and not caiu and T > tRompe + 0.35 then
				caiu = true
				som("queda", 0.55)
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

		-- LUZ (transicao unica silhueta -> cor escondida pelo clarao em T_LUZ; zero pisca!)
		local aceso = if T >= T_LUZ then 1 else 0
		local escuro = if T >= T_ESCURO and T < T_LUZ then 1 else 0
		if not s.voo then
			Lighting.Brightness = luz0.Brightness * (1 - escuro)
			Lighting.Ambient = (luz0.Ambient :: Color3):Lerp(Color3.fromRGB(16, 12, 32), escuro)
			Lighting.OutdoorAmbient = (luz0.OutdoorAmbient :: Color3):Lerp(Color3.fromRGB(16, 12, 32), escuro)
			Lighting.ExposureCompensation = luz0.ExposureCompensation - 1.9 * escuro + 0.25 * aceso * exp(-math.max(T - T_LUZ, 0) * 5)
		end
		local palco = if T < T_ESPACO then 0.8 elseif T >= T_BATE and T < T_LUZ then 1 else 0
		frenteLuz.Brightness = if T < T_ESPACO then 1.2 elseif T >= T_LUZ then 0.2 else 0
		lado1Luz.Brightness, lado2Luz.Brightness = palco * (0.8 + 3.8 * escuro), palco * (0.8 + 2.3 * escuro)

		-- COMETA (cai em P = O + (0, 0, -85))
		local q = clamp((T - T_ESCURO) / (T_BATE - T_ESCURO), 0, 1)
		local caindo = T >= T_ESCURO and T < T_BATE
		local pc = (P + V(24, 145, -60)):Lerp(P + V(0, 1, 0), q)
		if caindo then
			cometa.CFrame = CF(pc)
			rastro.Enabled = true
			cometaLuz.Brightness = 2 + 8 * q
		elseif cometa.Position.Y > -3000 then
			cometa.CFrame = CF(P + V(0, 1, 0))
			cometa.Transparency = 1
			rastro.Enabled = false
			cometaLuz.Brightness = 10 * exp(-math.max(T - T_BATE, 0) * 4)
		end

		-- JOGADA DO LAMINE (queda em P, 3 marcadores, dribles, 2o gol, comemoracao 304 em B; roda tambem na tecla L!)
		local tc = T - T_BATE
		jogada:atualizar(T, dt, cam)
		local forca = suave(tc, 0.35, 1.1) * (1 - suave(T, T_LUZ, T_LUZ + 0.35))
		raioGui.Enabled = forca > 0.01
		raioGui.Brightness = 2 + 5 * escuro
		raioRoda.Rotation = T * 22
		for i, r in raios do
			local c = COR_CRAQUE:Lerp(COR_OURO, aceso)
			r.BackgroundColor3 = if i % 2 == 1 then c else c:Lerp(Color3.new(), 0.4)
			r.BackgroundTransparency = 1 - forca * 0.75
		end
		brasa.Rate = if tc > 0.2 and T < T_LUZ then 24 else 0

		-- ANEIS
		onda(anelChute, CF(O + V(0, 0.25, 0)), (T - T_CHUTE) / 0.5, 8, 0.2)
		if tRompe then
			onda(anelGol, CF(entrou + V(LADO, 0, -11)) * ANG(pi / 2, 0, 0), (T - tRompe) / 0.8, 24, 1.6)
		end
		onda(anelBate, CF(P + V(0, 0.3, 0)), tc / 0.7, 28, 0.5)
		onda(anelBate2, CF(P + V(0, 0.3, 0)), (tc - 0.1) / 1.1, 42, 1)
		onda(anelLuz, CF(P + V(0, 0.3, 0)), (T - T_LUZ) / 0.8, 38, 1.1)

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
			local claraoLuz = if T > T_LUZ - 0.12 then 0.94 * exp(-math.abs(T - T_LUZ) * (if T < T_LUZ then 26 else 11)) else 0
			luzTela = math.max(
				0.9 * exp(-math.abs(T - T_ESPACO) * 9), 0.95 * exp(-math.abs(T - T_ESCURO) * 12), if T >= T_BATE then 0.5 * exp(-(T - T_BATE) * 12) else 0,
				claraoLuz, if tRompe then 0.45 * exp(-(T - tRompe) * 9) else 0)
		end
		clarao.BackgroundColor3 = if T > T_ESCURO - 0.35 and T < T_ESCURO + 0.4 then Color3.new() else BRANCO
		clarao.BackgroundTransparency = 1 - luzTela

		-- CAMERA
		if not comCamera then
			return
		end
		local pos, mira, fov
		if T < T_LENTO - 0.05 then -- corrida acelerando: acompanha de frente/lado com corpo inteiro (nunca corta a cabeca!)
			local k = suave(T, 0, T_LENTO - 0.05)
			pos = O + V(6.6 - 1.0 * k, 2.45 + 0.15 * k, zAtor - 9.2 + 1.0 * k)
			mira = O + V(-0.25, 2.75, zAtor - 0.6)
			fov = 54 - 2 * k
		elseif T < T_CHUTE + 0.18 then -- camera lenta: orbita tensa fechando no chute com cabeca, pe e bola no quadro (16:9 e 9:16)
			local k = suave(T, T_LENTO - 0.05, T_CHUTE + 0.14)
			local angC = rad(52 - 30 * k)
			local distC = 10.4 - 1.0 * k
			pos = O + V(distC * sin(angC), 2.65 - 0.30 * k, -distC * cos(angC) + 1.2 + zAtor * (1 - k) * 0.5)
			mira = O + V(-0.25, 2.72 - 0.12 * k, zAtor * (1 - k) * 0.65 + 0.25 * k)
			fov = 52 - 3 * k + 9 * exp(-math.max(T - T_CHUTE - 0.12, 0) * 10) * (if T > T_CHUTE + 0.12 then 1 else 0)
		elseif T < T_GOL - 0.95 then -- atras da bola disparando pro angulo
			local k = clamp((T - (T_CHUTE + 0.18)) / (T_GOL - 0.95 - (T_CHUTE + 0.18)), 0, 1)
			pos, mira, fov = pb + V(-1.6 * LADO, 2.6, 11.5), pb:Lerp(GOL + V(3 * LADO, 7, 0), 0.55), 68 + 8 * k
		elseif not tRompe then -- goleiro voa e cai, bola explode no angulo
			local k = suave(T, T_GOL - 0.95, T_RASGA)
			pos = GOL + V((3.5 + 4.5 * k) * LADO, 4.6 + 0.8 * k, 30 - 9 * k)
			mira, fov = GOL + V((5 + 5 * k) * LADO, 7.6 + 2.0 * k, 0), 56
		elseif T < T_ESPACO then -- rasga a rede e segue atras da bola em -Z, por cima da arquibancada e curvando pro espaco!
			local u = T - tRompe
			local kAtras = suave(u, 0, 0.28)
			local pAnt = GOL + V(8 * LADO, 5.4, 21)
			local pSeg = pb - tangSaida * (13.5 + 2.5 * clamp(u / 2.2, 0, 1)) + V(-2.0 * LADO, 2.0 * (1 - clamp(u / 2, 0, 1)), 0)
			pos = pAnt:Lerp(pSeg, kAtras)
			mira = pb + tangSaida * (10 * kAtras)
			fov = 60 + 16 * suave(u, 0.15, 2.3)
		elseif T < T_ESCURO and filmado then -- espaco (placar aprovado)
			local x = T - T_ESPACO
			pos = filmado[1] + V(1.2 * sin(x * 0.9), -0.6, -3)
			mira, fov = filmado[2] + V(0, 0.4, 0), filmado[3] - 4
		elseif T < T_BATE then -- campo escuro: olha o meteoro cair em P
			pos, fov = P + V(-3.8, 2.1, 16), 62
			mira = (P + V(0, 9, -8)):Lerp(pc, if caindo then 0.72 else 0):Lerp(P + V(0, 2.5, 0), suave(q, 0.45, 1))
		else -- jogada completa do Lamine (silhueta em P, 3 marcadores, gol, beirada B, gesto 304 e pose final viva)
			pos, mira, fov = jogada:camera(T)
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
