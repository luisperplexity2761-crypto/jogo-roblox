-- Cena para gravar videos (v3.1): corrida com fase no ar, camera lenta no chute com contato visivel + hit-stop + disparo explosivo (0,7s),
-- rede estoura, bola segue em -Z sem rastro gigante ate o espaco (placar de sorte aprovado), e jogada completa do Lamine no CampoSecreto (G2/P2/B2).
-- So aparece na tela de quem ligou, nao da premio e nao mexe em nada salvo. Quem liga: StarterPlayerScripts.CenaGravacao.
--   0,0 a 1,6: corrida acelerando (fase no ar)      1,6 a 2,6: camera lenta do lado da perna direita, contato visivel + hit-stop 0,08s
--   2,6 a 3,3: disparo explosivo (0,7s), goleiro atrasado, gol no angulo     3,3 a 6,0: rede estoura, bola sai em -Z limpa ate o espaco
--   6,0 a 10,7: espaco com placar de sorte (4,7 s)                           10,7 a 12,9: CampoSecreto (G2) escuro, queda em P2, revelacao no clarao
--   12,9 a 19,2: 3 dribles (corte, caneta, giro/carrinho) e 2o gol 24.4x8.1  19,2 a 26,1: corrida em 2 tomadas ate B2, 3-0-4 legivel e pose viva
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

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
-- Marcos do roteiro v3 (tudo e calculado a partir daqui; total 26,1 s <= 28 s). O Codex/Claude usa `Cena.marcos`, `G2`, `P2`, `B2`.
local MARCOS = {
	inicio = 0.0,
	lento = 1.6,
	chute = 2.6,
	gol = 3.3,
	rasga = 3.4,
	sobe = 4.2,
	espaco = 6.0,
	escuro = 10.7,
	bate = 11.45,
	luz = 12.9,
	gol2 = 19.2,
	beirada = 21.6,
	fim = 26.1,
}
Cena.marcos = MARCOS
Cena.TOTAL = MARCOS.fim -- 26,1 s (<= 28 s)
Cena.SORTE_FINAL = 100 -- sorte maxima da bola no espaco (na cena de gravar; no jogo vale a sorte real do gol)
Cena.TEMPO_CARTA = 2.0 -- segundos a mais no fim, para ler a carta do craque (so no jogo)
Cena.ESPERA_JOGO = 5 -- segundos que o jogador espera a cena montar; se passar, entra a entrada antiga
Cena.SORTE_TRAVA = MARCOS.espaco + 2.5 -- 8,5 s (sobe 1.00X -> 100X em 2,5 s; depois entra xMult e o total; espaco mantem 4,7 s)
Cena.P_REL = Vector3.new(0, 0, -85)
Cena.B_REL = Vector3.new(42, 0, 24)
Cena.G2_REL = Vector3.new(0, 2600, 0) -- G2 = GOL + (0, 2600, 0) (CampoSecreto, longe do mapa do jogo)
Cena.P2_REL = Vector3.new(0, 0, 75) -- P2 = G2 + (0, 0, 75)
Cena.B2_REL = Vector3.new(104, 0, 14) -- B2 = G2 + (104, 0, 14), junto da bandeirinha +X
function Cena.pontos(O: Vector3, GOL: Vector3): (Vector3, Vector3)
	return O + Cena.P_REL, Vector3.new(GOL.X + Cena.B_REL.X, O.Y, GOL.Z + Cena.B_REL.Z)
end
function Cena.pontosCampo(GOL: Vector3): (Vector3, Vector3, Vector3)
	local G2 = GOL + Cena.G2_REL
	return G2, G2 + Cena.P2_REL, G2 + Cena.B2_REL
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

-- POSES DO COMECO (corrida com inclinacao de 21 graus do corpo todo, fase no ar real, assimetria L/R e bracos atrasados sem stick-frames)
local function correr(f: number, forca: number?): any
	local s, c = sin(f), cos(f)
	local sa = sin(f - 0.42) -- bracos atrasados ~0,04s em relacao as pernas (nunca cruzam juntos!)
	local k = forca or 1
	local function perna(a: number, b: number, assim: number): (number, number)
		local flex = math.max(0, cos(math.atan2(a, b) + 0.35)) ^ 1.35
		return (12 + 46 * a * assim) * k, -(16 + 104 * flex * k)
	end
	local hd, jd = perna(s, c, 1.06)
	local he, je = perna(-s, -c, 0.96)
	-- Fase no ar real (~40% do passo): chao=0 na pisada/absorcao, pula=+0.34 no auge do voo!
	local ar = math.max(0, sin(2 * f - 0.55)) ^ 1.25
	local giroP = 11 * s * k * (if s >= 0 then 0.90 else 1.0)
	return {
		Root = V(-18 * k, giroP, 3.5 * c * k), Waist = V(-4 * k, -16 * s * k, -1.5 * c * k), Neck = V(16 * k, 7 * s * k, 0),
		RightHip = V(hd, 0, 3), RightKnee = V(jd, 0, 0), RightAnkle = V(-12 * s - 6, 0, 0),
		LeftHip = V(he, 0, -3), LeftKnee = V(je, 0, 0), LeftAnkle = V(12 * s - 6, 0, 0),
		RightShoulder = V((18 - 64 * sa) * k, 0, 12), LeftShoulder = V((18 + 58 * sa) * k, 0, -12),
		RightElbow = V(94 - 16 * sa, 0, 0), LeftElbow = V(90 + 16 * sa, 0, 0),
		pula = V(0, 0.34 * ar * k, 0),
	}
end
-- Coreografia do chute: c = 1.60 (pe de apoio) -> 2.18 (perna direita bem armada) -> 2.42 (quadril gira antes da perna!) -> 2.60 (contato seco peito do pe na bola!) -> 2.86 (passa do ponto 10 graus)
local CHUTE = trilhas({
	{ t = 1.55, Root = V(-16, -4, 0), Waist = V(-5, 12, 0), Neck = V(14, -8, 0), LeftHip = V(50, 0, -4), LeftKnee = V(-28, 0, 0), LeftAnkle = V(8, 0, 0), RightHip = V(-34, 0, 6), RightKnee = V(-68, 0, 0), RightAnkle = V(-18, 0, 0), RightShoulder = V(36, 0, 20), RightElbow = V(64, 0, 0), LeftShoulder = V(-26, 0, -34), LeftElbow = V(52, 0, 0), pula = V(0, 0.10, 0) },
	{ t = 1.88, Root = V(4, -26, 6), Waist = V(6, 32, 2), Neck = V(-10, -12, 0), LeftHip = V(28, 0, -8), LeftKnee = V(-30, 0, 0), LeftAnkle = V(4, 0, 0), RightHip = V(-62, 0, 10), RightKnee = V(-108, 0, 0), RightAnkle = V(-28, 0, 0), RightShoulder = V(-42, 0, 44), RightElbow = V(32, 0, 0), LeftShoulder = V(58, 0, -78), LeftElbow = V(20, 0, 0), pula = V() },
	{ t = 2.18, Root = V(8, -36, 10), Waist = V(12, 42, 4), Neck = V(-14, -10, 0), LeftHip = V(18, 0, -10), LeftKnee = V(-36, 0, 0), LeftAnkle = V(10, 0, 0), RightHip = V(-74, 0, 12), RightKnee = V(-124, 0, 0), RightAnkle = V(-38, 0, 0), RightShoulder = V(-58, 0, 52), RightElbow = V(24, 0, 0), LeftShoulder = V(70, 0, -94), LeftElbow = V(14, 0, 0), pula = V() },
	-- Quadril ja abriu para frente enquanto a canela direita ainda chicoteia atras
	{ t = 2.42, Root = V(6, 6, 8), Waist = V(-4, 16, 2), Neck = V(-10, 4, 0), LeftHip = V(8, 0, -8), LeftKnee = V(-28, 0, 0), LeftAnkle = V(12, 0, 0), RightHip = V(-12, 0, 6), RightKnee = V(-94, 0, 0), RightAnkle = V(-42, 0, 0), RightShoulder = V(-12, 0, 58), RightElbow = V(22, 0, 0), LeftShoulder = V(24, 0, -84), LeftElbow = V(16, 0, 0), pula = V() },
	-- Contato seco do peito do pe direito colado na bola (c = 2.60)
	{ t = 2.60, Root = V(6, 18, 6), Waist = V(-18, -18, 0), Neck = V(-4, 10, 0), LeftHip = V(-6, 0, -6), LeftKnee = V(-20, 0, 0), LeftAnkle = V(10, 0, 0), RightHip = V(42, 0, -4), RightKnee = V(-10, 0, 0), RightAnkle = V(-38, 0, 0), RightShoulder = V(26, 0, 66), RightElbow = V(20, 0, 0), LeftShoulder = V(-34, 0, -74), LeftElbow = V(18, 0, 0), pula = V() },
	-- Follow-through explosivo (tronco passa 10 graus alem do contato)
	{ t = 2.86, Root = V(12, 30, 4), Waist = V(-4, -40, 0), Neck = V(-6, 20, 0), LeftHip = V(-16, 0, -5), LeftKnee = V(-14, 0, 0), LeftAnkle = V(-14, 0, 0), RightHip = V(88, 0, -6), RightKnee = V(-12, 0, 0), RightAnkle = V(-24, 0, 0), RightShoulder = V(-14, 0, 86), RightElbow = V(26, 0, 0), LeftShoulder = V(-64, 0, -48), LeftElbow = V(28, 0, 0), pula = V(0, 0.34, 0) },
	{ t = 3.22, Root = V(0, 10, 0), Waist = V(-14, -10, 0), Neck = V(6, 6, 0), LeftHip = V(22, 0, -6), LeftKnee = V(-42, 0, 0), LeftAnkle = V(18, 0, 0), RightHip = V(38, 0, 6), RightKnee = V(-56, 0, 0), RightAnkle = V(12, 0, 0), RightShoulder = V(12, 0, 42), RightElbow = V(38, 0, 0), LeftShoulder = V(6, 0, -44), LeftElbow = V(38, 0, 0), pula = V() },
	{ t = 3.65, Root = V(), Waist = V(-3, 0, 0), Neck = V(-4, 0, 0), LeftHip = V(4, 0, -5), LeftKnee = V(-8, 0, 0), LeftAnkle = V(4, 0, 0), RightHip = V(2, 0, 6), RightKnee = V(-8, 0, 0), RightAnkle = V(4, 0, 0), RightShoulder = V(4, 0, 12), RightElbow = V(16, 0, 0), LeftShoulder = V(4, 0, -12), LeftElbow = V(16, 0, 0), pula = V() },
})
-- Tempo real -> tempo da coreografia do chute: camera lenta em 1.6..2.6, HIT-STOP de 0,08s no contato (2.60..2.68), depois retorno seco 100%!
local T_HITSTOP = 0.08
local RITMO_CHUTE = {
	{ 0.00, 0.00 }, { 0.85, 0.72 }, { T_LENTO, 1.62 }, { 2.05, 1.98 }, { 2.35, 2.28 }, { 2.50, 2.45 },
	{ T_CHUTE, 2.60 }, { T_CHUTE + T_HITSTOP, 2.605 }, { T_CHUTE + 0.30, 2.94 }, { 3.65, 3.65 },
}
local function escalaTempoChute(T: number): number
	if T < T_LENTO - 0.14 then
		return 1
	elseif T < T_LENTO + 0.06 then
		return 1 - 0.80 * suave(T, T_LENTO - 0.14, T_LENTO + 0.06)
	elseif T < T_CHUTE then
		return 0.20
	elseif T < T_CHUTE + T_HITSTOP then
		return 0.04 -- parada curtissima no impacto (hit-stop)!
	elseif T < T_CHUTE + T_HITSTOP + 0.06 then
		return 0.04 + 0.96 * suave(T, T_CHUTE + T_HITSTOP, T_CHUTE + T_HITSTOP + 0.06)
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
-- Campo provisorio simples em G2 (so usado se CampoSecreto do Codex ainda nao existir; segue o mesmo contrato!)
local function criarCampoProvisorio(pai: Instance, G2: Vector3): any
	local m = Instance.new("Model")
	m.Name = "CampoSecretoProvisorio"
	local function p(tam: Vector3, pos: Vector3, cor: Color3, mat: Enum.Material?, tr: number?): Part
		local q = peca(m, tam, cor, nil, mat or Enum.Material.SmoothPlastic)
		q.CFrame = CF(pos)
		if tr then q.Transparency = tr end
		return q
	end
	-- Gramado noturno com faixas (236x195, topo exato em G2.Y), lateral X +-113, linha do meio Z +175
	p(V(240, 2, 200), G2 + V(0, -1, 90), Color3.fromRGB(28, 92, 42), Enum.Material.Grass)
	for i = 0, 9 do
		if i % 2 == 0 then
			p(V(226, 0.08, 17.5), G2 + V(0, 0.02, 8.75 + i * 17.5), Color3.fromRGB(36, 108, 50), Enum.Material.Grass)
		end
	end
	-- Linhas oficiais (grande area 134x55, pequena area 61x18, penalti 36.7, laterais +-113, meio +175)
	local LCOR = Color3.fromRGB(238, 244, 248)
	local function linha(tam: Vector3, pos: Vector3) p(tam, G2 + pos + V(0, 0.07, 0), LCOR, Enum.Material.SmoothPlastic) end
	linha(V(226, 0.06, 0.45), V(0, 0, 0))
	linha(V(226, 0.06, 0.45), V(0, 0, 175))
	linha(V(0.45, 0.06, 175), V(-113, 0, 87.5))
	linha(V(0.45, 0.06, 175), V(113, 0, 87.5))
	linha(V(134, 0.06, 0.45), V(0, 0, 55))
	linha(V(0.45, 0.06, 55), V(-67, 0, 27.5))
	linha(V(0.45, 0.06, 55), V(67, 0, 27.5))
	linha(V(61, 0.06, 0.45), V(0, 0, 18))
	linha(V(0.45, 0.06, 18), V(-30.5, 0, 9))
	linha(V(0.45, 0.06, 18), V(30.5, 0, 9))
	linha(V(1.1, 0.06, 1.1), V(0, 0, 36.7))
	-- Bandeirinha de escanteio +X perto de B2 e fundo noturno escuro atras da linha lateral (+X)
	p(V(0.22, 4.6, 0.22), G2 + V(113, 2.3, 0), Color3.fromRGB(240, 240, 240))
	p(V(1.4, 0.9, 0.1), G2 + V(112.3, 4.1, 0), Color3.fromRGB(255, 195, 40))
	p(V(2, 16, 190), G2 + V(119, 8, 90), Color3.fromRGB(16, 22, 36))
	p(V(240, 16, 2), G2 + V(0, 8, -14), Color3.fromRGB(16, 22, 36))
	-- Gol real: 24.4 de largura (X +-12.2) por 8.1 de altura, fundo 6.0, com rede que balanca em campo:rede()!
	local gol = Instance.new("Model")
	gol.Name = "Gol"
	gol.Parent = m
	local BR = Color3.fromRGB(245, 248, 252)
	local function trave(tam: Vector3, pos: Vector3) local q = peca(gol, tam, BR); q.CFrame = CF(G2 + pos) end
	trave(V(0.45, 8.3, 0.45), V(-12.2, 4.15, 0))
	trave(V(0.45, 8.3, 0.45), V(12.2, 4.15, 0))
	trave(V(24.85, 0.45, 0.45), V(0, 8.1, 0))
	trave(V(0.32, 0.32, 6.0), V(-12.2, 8.1, -3.0))
	trave(V(0.32, 0.32, 6.0), V(12.2, 8.1, -3.0))
	trave(V(24.4, 0.32, 0.32), V(0, 8.1, -6.0))
	local fiosRede = {}
	local function addFio(tam: Vector3, pos: Vector3)
		local q = peca(gol, tam, BR, nil, Enum.Material.SmoothPlastic)
		q.Name = "Rede"
		q.Transparency = 0.22
		q.CFrame = CF(G2 + pos)
		table.insert(fiosRede, { p = q, base = G2 + pos })
	end
	for i = -11, 11 do addFio(V(0.10, 8.1, 0.10), V(i * 1.1, 4.05, -6.0)) end
	for j = 1, 7 do addFio(V(24.4, 0.10, 0.10), V(0, j * 1.1, -6.0)) end
	for _, sX in { -12.2, 12.2 } do
		for j = 1, 7 do addFio(V(0.10, 0.10, 6.0), V(sX, j * 1.1, -3.0)) end
		for k = 1, 5 do addFio(V(0.10, 8.1, 0.10), V(sX, 4.05, -k * 1.1)) end
	end
	for k = 1, 5 do addFio(V(24.4, 0.10, 0.10), V(0, 8.1, -k * 1.1)) end
	-- Refletores noturnos altos iluminando P2, G2 e B2
	for _, posL in { V(0, 34, 75), V(-20, 34, 24), V(100, 28, 16), V(20, 34, 38) } do
		local lp = p(V(1, 1, 1), G2 + posL, BR, nil, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromRGB(238, 244, 255), 115, 2.2
		l.Parent = lp
	end
	m.Parent = pai
	local onda = { t = -10, p = G2, f = 0 }
	return {
		gol = gol, pronto = true, provisorio = true,
		rede = function(_, ponto: Vector3, forca: number?)
			onda.t, onda.p, onda.f = os.clock(), ponto, forca or 1
		end,
		atualizar = function(_, _T: number, _marcos: any)
			local dtO = os.clock() - onda.t
			if dtO < 2.2 then
				local amp = onda.f * 2.4 * exp(-dtO * 2.4) * sin(dtO * 19)
				for _, f in fiosRede do
					local d = (f.base - onda.p).Magnitude
					local k = exp(-d / 7.5)
					f.p.CFrame = CF(f.base + V(0, 0, -amp * k))
				end
			end
		end,
		destruir = function() m:Destroy() end,
	}
end

-- Voo explosivo do 1o gol (0,62 s efetivos apos hit-stop de 0,08 s -> velocidade maxima desde o 1o quadro!)
local VOO = T_GOL - (T_CHUTE + T_HITSTOP)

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
	-- o voo, a rede e o campo secreto devolvem luz e pecas do jeito deles: primeiro eles, depois os valores guardados
	if s.voo then
		pcall(s.voo.acabar, s.voo)
	end
	if s.rede then
		pcall(s.rede.destruir, s.rede)
	end
	if s.jogada then
		pcall(s.jogada.destruir, s.jogada)
	end
	if s.campo then
		pcall(s.campo.destruir, s.campo)
	end
	if s.avenida then
		pcall(s.avenida.destruir, s.avenida)
	end
	if s.carta then
		pcall(s.carta.destruir)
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
-- opts (so quando um jogador ganha o craque de verdade, ver Cliente.cenaDoSecreto):
--   r = resultado do servidor     sorte = sorte real da bola     podePular = craque repetido     leve = graficos leves
-- Com opts a cena termina com a carta do craque. aoFim so e chamado quando ela vai ate o fim.
function Cena.tocar(comCamera: boolean, aoFim: (() -> ())?, opts: any?): (boolean, string?)
	if ativa then
		return false, "ja esta rodando"
	end
	local marcosCena = table.clone(MARCOS)
	if opts then
		marcosCena.fim += Cena.TEMPO_CARTA
	end
	local ch = jogador.Character
	local raiz = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not ch or not raiz then
		return false, "sem personagem"
	end
	local humanoide = ch:FindFirstChildOfClass("Humanoid")
	if opts and (not humanoide or humanoide.RigType ~= Enum.HumanoidRigType.R15 or humanoide.Health <= 0) then
		return false, "avatar sem R15"
	end
	local leve = opts ~= nil and opts.leve == true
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
	local GOL = V(L.X, 0, L.Z - Config.Comprimento) -- meio da linha do gol do estadio do jogo
	local P, B = Cena.pontos(O, GOL)
	local G2, P2, B2 = Cena.pontosCampo(GOL) -- CampoSecreto real em GOL + (0, 2600, 0)

	local pasta = Instance.new("Folder")
	pasta.Name = "CenaGol"
	pasta.Parent = workspace
	local s: any = {
		pasta = pasta, conexoes = {}, guardado = {}, comCamera = comCamera, textos = true,
		fov = workspace.CurrentCamera.FieldOfView, marcos = table.clone(MARCOS),
		O = O, GOL = GOL, P = P, B = B, G2 = G2, P2 = P2, B2 = B2,
	}
	local function guarda(obj: any, props: { string })
		s.guardado[obj] = s.guardado[obj] or {}
		for _, k in props do
			if s.guardado[obj][k] == nil then
				s.guardado[obj][k] = obj[k]
			end
		end
	end

	-- CampoSecreto (Codex): liga com seguranca; se ainda nao existir, monta campo provisorio simples em G2
	local campoSecreto: any = nil
	local usandoCampoSecreto = false
	local modCampo = script.Parent:FindFirstChild("CampoSecreto")
	if modCampo and modCampo:IsA("ModuleScript") then
		local okM, mod = pcall(require, modCampo)
		if okM and type(mod) == "table" and type(mod.nova) == "function" then
			local okN, inst = pcall(mod.nova, { pasta = pasta, G = G2, calmo = false, leve = leve })
			if okN and inst then
				campoSecreto = inst
				usandoCampoSecreto = true
			end
		end
	end
	if not campoSecreto then
		campoSecreto = criarCampoProvisorio(pasta, G2)
	end
	s.campo = campoSecreto

	-- avenida que a bola atravessa ao sair do estadio (rasga ate espaco)
	local avenida: any = nil
	local modAvenida = script.Parent:FindFirstChild("CenarioCenaGol")
	if modAvenida and comCamera and not leve then
		local okA, inst = pcall(function()
			return (require(modAvenida) :: any).nova({ pasta = pasta, GOL = GOL, calmo = false })
		end)
		if okA then
			avenida = inst
		else
			warn("[CenaGol] avenida: " .. tostring(inst))
		end
	end
	s.avenida = avenida

	-- elenco do comeco (estadio do jogo: O e GOL)
	local ator = criarAtor(pasta)
	local goleiro = Goleiro.novo(modeloGoleiro, pasta, 0.42, GOL.Z - 0.8, GOL.X)

	-- bola: uma do tamanho do pe do jogador e outra para o voo explosivo
	local bola = Modelos.bola(0.95, false, area)
	bola.Parent = pasta
	local meia = bola:GetExtentsSize().Y / 2
	local bolaVoo = Modelos.bola(1.45, false, area)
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

	-- raios atras da silhueta em P2 (somem logo apos o clarao de luz)
	local raioPeca, raioRoda = AberturaOvo.raios(P2 + V(0, 3.4, -7), COR_CRAQUE, 34, pasta)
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
	local grama = emissor(pasta, O + V(0, 0.35, 0), { Texture = FUMACA, Color = CS(Color3.fromRGB(95, 165, 80), Color3.fromRGB(165, 195, 130)), Size = NS(0.45, 1.8), Transparency = NS(0.42, 1), Lifetime = NR(0.35, 0.8), Speed = NR(8, 22), SpreadAngle = Vector2.new(65, 65), Drag = 3, LightEmission = 0.05 })
	local faisca = emissor(pasta, O + V(0, meia, 0), { Texture = BRILHO, Color = CS(BRANCO, Color3.fromRGB(110, 220, 255)), Size = NS(0.45, 0), Lifetime = NR(0.35, 0.8), Speed = NR(14, 34), SpreadAngle = Vector2.new(180, 180), Drag = 3, LightEmission = 1, Brightness = 2.6 })
	local fiapos = emissor(pasta, GOL, { Texture = BRILHO, Color = CS(BRANCO, COR_OURO), Size = NS(1.0, 0), Lifetime = NR(0.6, 1.4), Speed = NR(22, 54), SpreadAngle = Vector2.new(180, 180), Drag = 2, LightEmission = 1, Brightness = 2.8 })
	local poeira = emissor(pasta, P2 + V(0, 0.3, 0), { Texture = FUMACA, Color = CS(Color3.fromRGB(115, 145, 120)), Size = NS(0.55, 1.6), Transparency = NS(0.62, 1), Lifetime = NR(0.45, 0.95), Speed = NR(4, 11), SpreadAngle = Vector2.new(70, 70), Drag = 4, LightEmission = 0.05 })
	local brasa = emissor(pasta, P2 + V(0, 0.4, 0), { Texture = BRILHO, Color = CS(COR_CRAQUE), Size = NS(0.30, 0), Lifetime = NR(1.0, 2.2), Speed = NR(5, 13), SpreadAngle = Vector2.new(60, 60), Drag = 1, LightEmission = 1, Brightness = 2.8 })
	local festa = {}
	for _, zOff in { -5, 5 } do
		table.insert(festa, emissor(pasta, B2 + V(6, 0.8, zOff), { Texture = BRILHO, Color = CS(COR_OURO, COR_CRAQUE), Size = NS(0.30, 0.06), Lifetime = NR(1.6, 3.0), Speed = NR(16, 32), SpreadAngle = Vector2.new(28, 28), Acceleration = V(0, -13, 0), Drag = 0.8, LightEmission = 0.55, Brightness = 1.1 }))
	end

	-- cometa: a bola voltando do espaco sobre P2
	local cometa = peca(pasta, V(1.6, 1.6, 1.6), Color3.fromRGB(255, 240, 210), Enum.PartType.Ball, Enum.Material.Neon)
	cometa.CastShadow = false
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V(0.75, 0, 0), V(-0.75, 0, 0)
	a0.Parent, a1.Parent = cometa, cometa
	local rastro = Instance.new("Trail")
	rastro.Attachment0, rastro.Attachment1, rastro.Lifetime, rastro.FaceCamera, rastro.Enabled = a0, a1, 0.32, true, false
	rastro.Color, rastro.Transparency, rastro.WidthScale = CS(Color3.fromRGB(255, 235, 170), Color3.fromRGB(255, 90, 40)), NS(0.1, 1), NS(0.9, 0)
	rastro.LightEmission, rastro.LightInfluence, rastro.Brightness = 1, 0, 3
	rastro.Parent = cometa
	local cometaLuz = Instance.new("PointLight")
	cometaLuz.Color, cometaLuz.Range, cometaLuz.Brightness = Color3.fromRGB(255, 170, 90), 55, 0
	cometaLuz.Parent = cometa

	-- rastro FINO da bola no disparo e na saida (nunca vira triangulo gigante na tela!)
	local casca = bolaVoo.PrimaryPart :: BasePart
	local b0, b1 = Instance.new("Attachment"), Instance.new("Attachment")
	b0.Position, b1.Position = V(0.42, 0, 0), V(-0.42, 0, 0)
	b0.Parent, b1.Parent = casca, casca
	local fita = Instance.new("Trail")
	fita.Attachment0, fita.Attachment1, fita.Lifetime, fita.FaceCamera, fita.Enabled = b0, b1, 0.16, true, false
	fita.Color, fita.Transparency = CS(Color3.fromRGB(255, 245, 200), Color3.fromRGB(110, 215, 255)), NS(0.32, 1)
	fita.WidthScale = NS({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.28, 0.28), NumberSequenceKeypoint.new(1, 0) })
	fita.LightEmission, fita.LightInfluence, fita.Brightness = 0.75, 0, 1.1
	fita.Parent = casca

	-- luzes de cinema (em P2/B2 para silhueta e rosto; nunca acendem o estadio do jogo depois de escuro!)
	local function lampada(cor: Color3, alcance: number): (Part, PointLight)
		local p = peca(pasta, V(0.2, 0.2, 0.2), cor)
		p.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range = cor, 0, alcance
		l.Parent = p
		return p, l
	end
	local frente, frenteLuz = lampada(Color3.fromRGB(255, 242, 228), 26)
	local lado1, lado1Luz = lampada(COR_CRAQUE, 20)
	local lado2, lado2Luz = lampada(Color3.fromRGB(255, 90, 210), 20)
	frente.CFrame, lado1.CFrame, lado2.CFrame = CF(B2 + V(-7, 6.2, 1.5)), CF(P2 + V(-5, 5, -4)), CF(P2 + V(5, 4, -4.5))
	frenteLuz.Shadows = false

	-- luz do mundo (guarda tambem ClockTime para devolver igual; quando CampoSecreto existir, ele manda na luz apos T_ESCURO!)
	guarda(Lighting, { "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation", "ClockTime" })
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
	-- Esconde placares com nomes de jogadores reais (World Top / Teloes) na cena inteira, devolvendo no fim (sem mexer na Placa do nome do jogo)
	local teloes = enfeites and enfeites:FindFirstChild("Teloes")
	if teloes then
		table.insert(escondidos, teloes)
	end
	for _, d in workspace:GetDescendants() do
		if d:IsA("SurfaceGui") and not d:IsDescendantOf(pasta) and d.Enabled then
			local ehWorldTop = false
			for _, tl in d:GetDescendants() do
				if tl:IsA("TextLabel") then
					local up = tl.Text:upper()
					if up:find("WORLD TOP") or up:find("TOP MUNDO") then
						ehWorldTop = true
						break
					end
				end
			end
			if ehWorldTop then
				guarda(d, { "Enabled" })
				d.Enabled = false
				if d.Parent and d.Parent:IsA("BasePart") then
					guarda(d.Parent, { "LocalTransparencyModifier" })
					d.Parent.LocalTransparencyModifier = 1
				end
			end
		end
	end
	-- OvoGigante, Trofeu, LuzTrofeu, Arco (ilha 1) e Monumento (ilha 5): escondidos SO durante a saida da bola e devolvidos depois!
	local saidaEsconder: { Instance } = {}
	if enfeites then
		for _, nome in { "OvoGigante", "Trofeu", "LuzTrofeu", "Arco", "Monumento" } do
			local obj = enfeites:FindFirstChild(nome)
			if obj then
				table.insert(saidaEsconder, obj)
			end
		end
	end
	local saidaOculta = false
	local function setSaidaVisivel(esconder: boolean)
		if saidaOculta == esconder then return end
		saidaOculta = esconder
		local function aplica(inst: Instance)
			if inst:IsA("BasePart") or inst:IsA("Decal") then
				guarda(inst, { "LocalTransparencyModifier" })
				inst.LocalTransparencyModifier = if esconder then 1 else (s.guardado[inst] and s.guardado[inst].LocalTransparencyModifier or 0)
			elseif inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("Trail") or inst:IsA("Light") or inst:IsA("SurfaceGui") then
				guarda(inst, { "Enabled" })
				inst.Enabled = if esconder then false else (s.guardado[inst] and s.guardado[inst].Enabled or true)
			end
		end
		for _, raizObj in saidaEsconder do
			aplica(raizObj)
			for _, d in raizObj:GetDescendants() do
				aplica(d)
			end
		end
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
			if g:IsA("ScreenGui") and g ~= gui and g.Name ~= "Freecam" and g.Name ~= "VooEspacial" and g.Name ~= "CartaSecreto" and g.Enabled then
				guarda(g, { "Enabled" })
				g.Enabled = false
			end
		end
	end
	if opts then
		-- os outros jogadores nao aparecem no meio da cena; a carta fica pronta desde ja
		for _, outro in Players:GetPlayers() do
			if outro ~= jogador and outro.Character then
				table.insert(escondidos, outro.Character)
			end
		end
		s.carta = (require(script.Parent:WaitForChild("PalcoSecreto")) :: any).carta(opts.r, Config.craque(Cena.CRAQUE), COR_CRAQUE)
	end
	some()

	-- eventos com hora marcada (soma simultanea <= 0,95; som seco no quadro exato do contato 2,60)
	local tremor = { t = -10, f = 0 }
	local function treme(T: number, f: number)
		tremor.t, tremor.f = T, f
	end
	local tRompe: number? = nil -- quando a rede arrebentou
	local furo = ZERO -- onde ela arrebentou
	local avisos: { any } = {
		{ 0, function() som("plateia", 0.34, 4) end },
		{ T_CHUTE, function() som("chute", 0.64) local gp = grama.Parent :: BasePart; gp.CFrame = CF(O + V(0, 0.3, 0)); grama:Emit(24) faisca:Emit(30) treme(T_CHUTE, 0.32) end },
		{ T_CHUTE + 0.16, function() som("bolaPassa", 0.56, 0, 1.18) end },
		{ T_GOL - 0.18, function() cala("plateia", 0.20) end },
		{ T_GOL + 0.08, function() som("torcidaGol", 0.28) end },
		{ T_ESPACO - 0.18, function() cala("fogo", 0.16) cala("torcidaGol", 0.16) cala("estouro", 0.16) end },
		{ T_ESPACO, function() if comCamera then som("espaco", 0.56) som("arranque", 0.34, 0.5) end end },
		{ T_ESCURO - 0.25, function() cala("espaco", 0.22) end },
		{ T_BATE - 0.68, function() som("meteoro", 0.58) end },
		{ T_BATE, function() som("impacto", 0.58) poeira:Emit(22) brasa:Emit(42) treme(T_BATE, 0.65) end },
		{ T_LUZ - 1.30, function() som("crescente", 0.42, 6.9) end },
		{ T_LUZ - 0.18, function() cala("crescente", 0.16) cala("impacto", 0.16) end },
		{ T_LUZ, function() som("revela", 0.42) som("torcida1", 0.32) treme(T_LUZ, 0.32) end },
	}
	table.sort(avisos, function(a, b) return a[1] < b[1] end)
	local proximo = 1

	-- Parte do Lamine no CampoSecreto (passa G2, P2, B2 e o modulo campo no lugar de GOL, P, B!)
	local jogada = CenaGolJogada.novo({
		pasta = pasta, id = Cena.CRAQUE, esc = Cena.ESCALA, area = area,
		O = O, GOL = G2, P = P2, B = B2, Y0 = G2.Y, marcos = marcosCena, campo = campoSecreto,
		som = som, cala = cala, treme = treme, faisca = faisca, poeira = poeira, festa = festa,
	})
	s.jogada = jogada

	-- a bola do 1o chute ate o angulo: linha explosiva com leve curva alta (chega em 0,62 s!)
	local saiu, entrou = O + V(0, meia, 0), GOL + Cena.CANTO
	local function caminho(k: number): Vector3
		return saiu:Lerp(entrou, k) + V(-6.5 * math.sign(Cena.CANTO.X) * k * (1 - k) * 2, 6.2 * k * (1 - k), 0)
	end
	local LADO = math.sign(Cena.CANTO.X)
	local X_GOLEIRO = -3.8 * LADO -- reage atrasado: mal sai do chao quando a rede ja estourou!

	-- Curva unica e lisa apos estourar a rede (u = T - tRompe, 0..2.6 s): sai na MESMA velocidade alta (~175 studs/s!),
	-- passa abaixo da Placa (Y=20.5 em Z=-20), acima da parede do fundo (Y=26 em Z=-48) e curva suave pro espaco!
	local curvaSaida: { any }? = nil
	local function montarSaida(origem: Vector3)
		local ox = origem.X - GOL.X
		local oy = origem.Y - GOL.Y
		local oz = origem.Z - GOL.Z
		curvaSaida = {
			{ -0.10, GOL + V(ox - 0.8 * LADO, oy - 0.5, oz + 17.5) }, -- guia de entrada: sai sem perder velocidade (~175 studs/s)!
			{ 0.00, GOL + V(ox, oy, oz) },
			{ 0.08, GOL + V(ox + 0.6 * LADO, math.min(oy + 1.8, 15.6), -21.0) }, -- passa limpo abaixo da Placa (20.5..31.5)!
			{ 0.24, GOL + V(ox + 1.6 * LADO, 34.5, -48.0) }, -- 8,5 studs acima da parede/cornija (Y=26 em Z=-48) para bola E camera!
			{ T_SOBE - T_RASGA, GOL + V(ox + 3.0 * LADO, 64.0, -124.0) }, -- passada a arquibancada, curva suave pra cima!
			{ 1.55, GOL + V(ox + 4.4 * LADO, 158.0, -206.0) },
			{ T_ESPACO - T_RASGA + 0.1, GOL + V(ox + 5.6 * LADO, 362.0, -264.0) },
			{ T_ESPACO - T_RASGA + 0.45, GOL + V(ox + 6.4 * LADO, 458.0, -282.0) },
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
	local T_CARTA, cartaEntrou = T_BEIRADA + 2.6, false -- logo depois do 3-0-4
	local function quadro()
		local T = os.clock() - inicio
		if comCamera and T > marcosCena.fim then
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

		-- JOGADOR: corrida com fase no ar (passo ~0,29 s) + camera lenta unificada + hit-stop 0,08 s no contato!
		local escT = if T < T_ESPACO then escalaTempoChute(T) else 1
		grama.TimeScale, faisca.TimeScale = escT, escT
		local zAtor = 1.15
		local noChute = T < T_ESPACO
		if ator then
			if noChute then
				local c = reta(RITMO_CHUTE, T)
				local uCorr = clamp(c / 1.62, 0, 1)
				-- aceleracao natural: sai de z=16.5 e chega em z=1.9 com passo de ~0,29 s casado com o chao!
				zAtor = if c <= 1.62 then 16.5 - 14.6 * (0.42 * uCorr + 0.58 * uCorr * uCorr) else math.max(1.9 - (c - 1.62) * 1.15, 0.70)
				local distPerc = 16.5 - zAtor
				local fase = distPerc / 2.85 * pi
				if T < T_LENTO and math.floor(fase / pi) > ultimoPasso then
					ultimoPasso = math.floor(fase / pi)
					local gp = grama.Parent :: BasePart
					gp.CFrame = CF(O + V(-0.35, 0.22, zAtor))
					grama:Emit(5)
				end
				local r, k, p = correr(fase, 0.70 + 0.30 * uCorr), poseEm(CHUTE, math.max(c, 1.55)), {}
				local w = suave(c, 1.48, 1.72)
				for n, v in k do
					p[n] = (r[n] or ZERO):Lerp(v, w)
				end
				local base = CF(O + V(-0.35, 0, zAtor))
				posarAtor(ator, base, p, Y0)
				if ator.r15 then -- crava o pe de apoio firme ao lado da bola (sem escorregar) para o pe direito bater EXATO na casca!
					local pe = (ator.c0 * ator.r[ator.m.LeftFoot]).Position
					posarAtor(ator, base + (O + V(-1.02, 0, 0.36) - pe) * V(1, 0, 1) * suave(c, 1.64, 1.90), p, Y0)
				end
			else
				ator.m:Destroy()
				ator = nil
			end
		end

		-- BOLA EXPLOSIVA (0,7 s total: hit-stop 0,08 s amassada + disparo imediato em velocidade maxima esticada no eixo do voo!)
		local tDisparo = T_CHUTE + T_HITSTOP
		local falta = T_GOL - T
		local pb, tangSaida = saiu, V(0, 0, -1)
		if T < T_CHUTE then
			AberturaOvo.posar(bola, CF(saiu), V(1, 1, 1))
		elseif T < tDisparo then
			-- Hit-stop curtissimo (0,08 s): bola amassada contra a chuteira antes da explosao!
			local uAm = clamp((T - T_CHUTE) / T_HITSTOP, 0, 1)
			local am = 0.55 + 0.45 * sin(uAm * pi)
			pb = saiu + V(0, 0.08 * uAm, -0.22 * uAm)
			AberturaOvo.posar(bola, CF(pb), V(1 + 0.38 * am, 1 + 0.24 * am, 1 - 0.44 * am))
		elseif T < T_GOL then
			-- Velocidade maxima desde o 1o quadro (sem acelerar devagar!), esticada na direcao do voo!
			local k = clamp((T - tDisparo) / VOO, 0, 1)
			pb = caminho(k)
			local pb2 = caminho(math.min(k + 0.02, 1))
			local dirVoo = (pb2 - pb)
			dirVoo = if dirVoo.Magnitude > 1e-4 then dirVoo.Unit else V(0, 0, -1)
			bola:PivotTo(LONGE)
			AberturaOvo.posar(bolaVoo, CFrame.lookAt(pb, pb + dirVoo), V(0.76, 0.76, 1.85))
			fita.Enabled = true
		elseif not recebeu then
			recebeu = true
			fita.Enabled = false
			bola:PivotTo(LONGE)
			AberturaOvo.posar(bolaVoo, CF(entrou), V(1, 1, 1))
			rede:receber(bolaVoo, entrou, V(12 * LADO, 5, -185), COR_OURO, 2)
		end
		rede.ritmo = 1
		if recebeu and not foi then
			if tRompe and curvaSaida then
				-- Esconde OvoGigante/Trofeu/Arco/Monumento SO durante a saida e devolve no espaco!
				setSaidaVisivel(true)
				local u = T - tRompe
				pb, tangSaida = posSaida(u)
				AberturaOvo.posar(bolaVoo, CFrame.lookAt(pb, pb + tangSaida), V(0.84, 0.84, 1.48))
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
				treme(T, 0.78)
				local p = fiapos.Parent :: BasePart
				p.CFrame = CF(pb)
				fiapos:Emit(48)
				-- Rastro fino de fogo que afina rapido para tras (zero triangulo gigante!)
				fita:Clear()
				fita.Color = CS(Color3.fromRGB(255, 220, 110), Color3.fromRGB(255, 80, 25))
				fita.Transparency = NS(0.22, 1)
				fita.WidthScale = NS({ NumberSequenceKeypoint.new(0, 0.80), NumberSequenceKeypoint.new(0.25, 0.26), NumberSequenceKeypoint.new(1, 0) })
				fita.Brightness, fita.Lifetime, fita.Enabled = 1.15, 0.18, true
			end
		end
		-- Goleiro do 1o gol reage ATRASADO: mal sai do chao quando a rede ja estourou!
		if T < T_ESPACO then
			local anda = 1.1 * sin(T * 2.4) * (1 - suave(T, T_CHUTE + 0.15, T_CHUTE + 0.45))
			if T > T_GOL - 0.26 and falta > 0.02 then
				goleiro:mirar(falta + 0.26, entrou, X_GOLEIRO, false)
			end
			goleiro:atualizar(dt, X_GOLEIRO + anda, false)
			if tRompe and not caiu and T > tRompe + 0.55 then
				caiu = true
				som("queda", 0.48)
			end
		end
		if tRompe and not comemorou then
			comemorou = true
			local torcida = campo:FindFirstChild("Torcida", true)
			if torcida and Efeitos.torcidaPula then
				Efeitos.torcidaPula(torcida, entrou, 3)
			end
		end

		-- ESPACO (devolve OvoGigante/Trofeu/Arco/Monumento ao entrar no espaco!)
		if T >= T_ESPACO and not foi then
			foi = true
			setSaidaVisivel(false)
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

		if avenida then
			avenida:atualizar(T, marcosCena)
		end
		-- CAMPO SECRETO + LUZ NOTURNA (quando CampoSecreto real existe, ele cuida do Lighting apos T_ESCURO!)
		if campoSecreto and T >= T_ESCURO and campoSecreto.atualizar then
			campoSecreto:atualizar(T, marcosCena)
		end
		local aceso = if T >= T_LUZ then 1 else 0
		local escuro = if T >= T_ESCURO and T < T_LUZ then 1 else 0
		if not s.voo then
			if T < T_ESCURO then
				Lighting.Brightness = luz0.Brightness
				Lighting.Ambient = luz0.Ambient
				Lighting.OutdoorAmbient = luz0.OutdoorAmbient
				Lighting.ExposureCompensation = luz0.ExposureCompensation
			elseif not usandoCampoSecreto then
				-- Fallback noturno proprio (nao acende luz de dia do estadio do jogo!)
				Lighting.ClockTime = 21.5
				Lighting.Brightness = if escuro > 0 then 0.08 else 0.95
				Lighting.Ambient = if escuro > 0 then Color3.fromRGB(14, 12, 26) else Color3.fromRGB(36, 44, 66)
				Lighting.OutdoorAmbient = if escuro > 0 then Color3.fromRGB(16, 14, 30) else Color3.fromRGB(48, 60, 86)
				Lighting.ExposureCompensation = (if escuro > 0 then -1.4 else 0.15) + 0.22 * aceso * exp(-math.max(T - T_LUZ, 0) * 5)
			end
		end
		local palco = if T >= T_BATE and T < T_LUZ then 1 else 0
		frenteLuz.Brightness = if T >= T_BEIRADA - 0.2 then 0.4 else 0
		lado1Luz.Brightness, lado2Luz.Brightness = palco * 4.2, palco * 2.8

		-- COMETA (cai em P2 no CampoSecreto)
		local q = clamp((T - T_ESCURO) / (T_BATE - T_ESCURO), 0, 1)
		local caindo = T >= T_ESCURO and T < T_BATE
		local pc = (P2 + V(22, 130, -52)):Lerp(P2 + V(0, 1, 0), q)
		if caindo then
			cometa.CFrame = CF(pc)
			rastro.Enabled = true
			cometaLuz.Brightness = 2 + 8 * q
		elseif cometa.Position.Y > -3000 then
			cometa.CFrame = CF(P2 + V(0, 1, 0))
			cometa.Transparency = 1
			rastro.Enabled = false
			cometaLuz.Brightness = 10 * exp(-math.max(T - T_BATE, 0) * 4)
		end

		-- JOGADA DO LAMINE EM G2/P2/B2 (roda tambem na tecla L!)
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
		brasa.Rate = if tc > 0.2 and T < T_LUZ then 22 else 0

		-- ANEIS (chute em O, estouro da rede em GOL, pouso/revelacao em P2)
		onda(anelChute, CF(O + V(0, 0.22, 0)), (T - T_CHUTE) / 0.42, 10, 0.28)
		if tRompe then
			onda(anelGol, CF(entrou + V(LADO, 0, -11)) * ANG(pi / 2, 0, 0), (T - tRompe) / 0.65, 22, 1.4)
		end
		onda(anelBate, CF(P2 + V(0, 0.3, 0)), tc / 0.7, 26, 0.5)
		onda(anelBate2, CF(P2 + V(0, 0.3, 0)), (tc - 0.1) / 1.1, 38, 0.9)
		onda(anelLuz, CF(P2 + V(0, 0.3, 0)), (T - T_LUZ) / 0.75, 34, 0.95)

		-- TELA (so placar de sorte no espaco; nenhum texto depois)
		local mostraPlacar = comCamera and s.textos and T >= T_ESPACO and T < T_ESCURO
		placar.Visible = mostraPlacar
		if mostraPlacar then
			local tTrava = clamp(Cena.SORTE_TRAVA, T_ESPACO + 0.5, T_ESCURO - 0.5)
			local sorteFinal = math.max(if opts then opts.sorte or 1 else Cena.SORTE_FINAL, 1)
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

		-- CAMERA (FOV de cinema 23..46, lado +X constante no comeco, contato pe/bola 100% visivel, bola ultrapassa a camera!)
		if not comCamera then
			return
		end
		local pos, mira, fov
		if T < T_LENTO then
			-- T1 (0..1.6s, R): corrida de corpo inteiro, lado +X (lado da perna direita que chuta!), FOV 36 -> 34
			local k = suave(T, 0, T_LENTO)
			pos = O + V(13.8 - 0.2 * k, 2.55 - 0.05 * k, zAtor - 7.4 + 7.3 * k)
			mira = O + V(-0.2, 2.75, zAtor - 0.5)
			fov = 36 - 2 * k
		elseif T < T_CHUTE + 0.26 then
			-- T2 (1.6..2.86s, L): camera lenta do lado DIREITO (+X): pe direito, cabeca e bola 100% visiveis no contato + hit-stop (16:9 e 9:16!);
			-- depois do disparo (2.68..2.86) a camera fica para tras enquanto a bola dispara na frente dela (sem tomada das costas!)
			local k = suave(T, T_LENTO, T_CHUTE)
			local kSai = suave(T, tDisparo, T_CHUTE + 0.26)
			pos = O + V(13.6 - 1.2 * k, 2.50 - 0.45 * k, 1.8 + 2.6 * k)
			local miraChute = O + V(-0.15, 2.72 - 0.12 * k, 0.55 * (1 - k))
			mira = miraChute:Lerp(pb:Lerp(entrou, 0.20), kSai)
			fov = 34 - 2 * k + 5 * kSai
		elseif not tRompe then
			-- T3 (2.86..3.40s, R): lado +X junto do gol, FOV 36; acompanha a bola esticada entrando no angulo, goleiro atrasado e rede estourando!
			local k = suave(T, T_CHUTE + 0.26, T_RASGA)
			pos = GOL + V((17.5 + 2.5 * k) * LADO, 4.4 + 0.8 * k, 26 - 6 * k)
			local miraBola = pb:Lerp(entrou, 0.35 + 0.65 * k)
			mira, fov = miraBola, 36 + 2 * k
		elseif T < T_ESPACO then
			-- T4 (3.40..6.00s, R): mesmo lado +X deslocado para fora do rastro (zero triangulo branco!), acompanha a curva lisa pro espaco!
			local u = T - tRompe
			local kAtras = suave(u, 0, 0.35)
			local pAnt = GOL + V(20.0 * LADO, 5.2, 20)
			local pSeg = pb - tangSaida * (18.0 + 4.0 * clamp(u / 2.2, 0, 1)) + V(7.5 * LADO, 4.2, 0)
			pos = pAnt:Lerp(pSeg, kAtras)
			mira = pb + tangSaida * (10 * kAtras)
			fov = 38 + 8 * suave(u, 0.2, 2.4)
		elseif T < T_ESCURO and filmado then -- T5 (6.0..10.7s, L): espaco (placar aprovado)
			local x = T - T_ESPACO
			pos = filmado[1] + V(1.2 * sin(x * 0.9), -0.6, -3)
			mira, fov = filmado[2] + V(0, 0.4, 0), filmado[3] - 4
		elseif T < T_BATE then -- T6 (10.7..11.45s, R): CampoSecreto escuro em G2, meteoro caindo em P2 (mesmo lado -X da entrada!)
			pos, fov = P2 + V(-6.5, 2.2, 16.5), 42
			mira = (P2 + V(0, 8, -6)):Lerp(pc, if caindo then 0.68 else 0):Lerp(P2 + V(0, 2.5, 0), suave(q, 0.45, 1))
		else -- T7..T16: jogada completa do Lamine em G2/P2/B2
			pos, mira, fov = jogada:camera(T)
		end
		local f = tremor.f * exp(-math.max(T - tremor.t, 0) * 4) + 0.015
		local function r(i: number): number
			return math.noise(T * 12, i * 7.3) * f
		end
		if s.carta and T >= T_CARTA then
			if not cartaEntrou then
				cartaEntrou = true
				s.carta.entrar(false)
			end
			s.carta.atualizar(T - T_CARTA)
			-- abre espaco para a carta: ele vai para a direita (tela deitada) ou para baixo (em pe)
			local lado = suave(T, T_CARTA - 0.05, T_CARTA + 0.5)
			local alto = 2 * (mira - pos).Magnitude * math.tan(rad(fov / 2))
			local tela = cam.ViewportSize
			local desvio = if s.carta.deitado
				then CFrame.lookAt(pos, mira).RightVector * (-0.19 * alto * tela.X / math.max(tela.Y, 1) * lado)
				else V(0, 0.24 * alto * lado, 0)
			pos, mira = pos + desvio, mira + desvio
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
	local limite = os.clock() + (if opts then Cena.ESPERA_JOGO else 10) -- inclui a montagem do campo e da avenida
	local cortina: Frame? = nil
	if opts then -- tela preta enquanto monta, e o aviso de pular para quem ja tem o craque
		local c = Instance.new("Frame")
		c.Size, c.BackgroundColor3, c.BorderSizePixel, c.ZIndex = UDim2.fromScale(1, 1), Color3.new(), 0, 30
		c.Parent = gui
		cortina = c
		if opts.podePular then
			local dica = Instance.new("TextLabel")
			dica.AnchorPoint, dica.Position, dica.Size = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.97), UDim2.fromScale(0.5, 0.04)
			dica.BackgroundTransparency, dica.TextScaled, dica.FontFace, dica.TextColor3 = 1, true, FONTE, BRANCO
			dica.Text, dica.TextTransparency, dica.ZIndex = "TAP TO SKIP", 0.25, 31
			dica.Parent = gui
			local desde = os.clock()
			table.insert(s.conexoes, UserInputService.InputBegan:Connect(function(i)
				local vale = i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.E or i.KeyCode == Enum.KeyCode.ButtonX
				if vale and ativa == s and os.clock() - desde > 0.4 then
					Cena.parar()
				end
			end))
		end
	end
	local pronta = false
	while os.clock() < limite do
		local pronto = (not campoSecreto or campoSecreto.pronto ~= false) and (not avenida or avenida.pronto ~= false)
		for _, a in tocadores do
			pronto = pronto and a.IsReady
		end
		if pronto then
			pronta = true
			break
		end
		task.wait()
		if ativa ~= s then
			break
		end
	end
	if ativa ~= s then
		return false, if opts and opts.podePular then "pulou" else "parada antes de comecar"
	end
	if opts and not pronta and campoSecreto and campoSecreto.pronto == false then
		Cena.parar()
		return false, "a montagem demorou"
	end
	if cortina then
		game:GetService("TweenService"):Create(cortina, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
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
