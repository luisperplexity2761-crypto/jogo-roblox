--!nonstrict
-- Cadeado 3D tematico e correntes 3D de cada portal fechado (areas 2 a 6).
-- Tudo roda apenas no cliente dentro de workspace.ChuteDeAuraAreasLocal, sem mexer na colisao do servidor.
local TweenService = game:GetService("TweenService")
local C = require(script.Parent:WaitForChild("ConfigAreas"))

local CadeadoPortal = {}

local V, CF, ANG, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local BRANCO = Color3.new(1, 1, 1)

-- Visual 3D adaptado ao tema de cada mapa (2 = Praia, 3 = Neve, 4 = Vulcao, 5 = Galaxia, 6 = Reino)
local TEMAS = {
	[2] = {
		corpo = rgb(255, 192, 42), matCorpo = M.Metal,
		borda = rgb(45, 188, 228), matBorda = M.SmoothPlastic,
		arco = rgb(224, 232, 246), matArco = M.Metal,
		tipo = "praia",
	},
	[3] = {
		corpo = rgb(135, 212, 252), matCorpo = M.Ice,
		borda = rgb(232, 246, 255), matBorda = M.SmoothPlastic,
		arco = rgb(205, 228, 250), matArco = M.Metal,
		tipo = "neve",
	},
	[4] = {
		corpo = rgb(52, 40, 46), matCorpo = M.Basalt,
		borda = rgb(118, 58, 48), matBorda = M.Slate,
		arco = rgb(96, 86, 92), matArco = M.Metal,
		tipo = "vulcao",
	},
	[5] = {
		corpo = rgb(72, 46, 148), matCorpo = M.Metal,
		borda = rgb(110, 222, 255), matBorda = M.SmoothPlastic,
		arco = rgb(188, 178, 246), matArco = M.Metal,
		tipo = "galaxia",
	},
	[6] = {
		corpo = rgb(248, 243, 230), matCorpo = M.Marble,
		borda = rgb(255, 204, 58), matBorda = M.Metal,
		arco = rgb(255, 218, 92), matArco = M.Metal,
		tipo = "reino",
	},
}

local portais = {} -- id (2..6) -> dados do cadeado e correntes 3D
local pastaLocal: Folder? = nil
local emAnimacao: number? = nil

local function peca(pai: Instance, nome: string, tam: Vector3, cor: Color3, mat: Enum.Material?, forma: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.Color = cor
	p.Material = mat or M.SmoothPlastic
	if forma then
		p.Shape = forma
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = pai
	return p
end

local function esfera(pai: Instance, nome: string, tam: Vector3, cor: Color3, mat: Enum.Material?): Part
	local p = peca(pai, nome, tam, cor, mat)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function construirPortal(id: number)
	local area = C.Areas[id]
	local tema = TEMAS[id] or TEMAS[2]
	local basePortal = if C.portal then C.portal(id - 1, 1) else V(C.localChute(id - 1).X + (C.PortalX or C.Espaco / 2), 0, C.RuaZ)
	local centroPortal = basePortal + V(0, 11.5, 0)
	local raizBase = CF(centroPortal.X - 2.35, centroPortal.Y - 0.35, centroPortal.Z)
	local pivoArcoOffset = CF(0, 2.15, 1.45)

	local raizModelo = Instance.new("Folder")
	raizModelo.Name = "CadeadoPortal_" .. id

	-- Listas de pecas com offsets locais para BulkMoveTo ultra rapido
	local corpoPecas = {} -- { part, localCF, baseSize }
	local arcoPecas = {}  -- { part, localCF, baseSize }
	local rachaduras = {} -- { part, localCF, alvoSize }
	local elos = {}       -- { pecas = { {part, localCF} }, baseCF, y, z, diag, vx, vy, vz, vrot }

	local function addCorpo(p: Part, cf: CFrame)
		table.insert(corpoPecas, { p = p, cf = cf, tam = p.Size })
		return p
	end
	local function addArco(p: Part, cf: CFrame)
		table.insert(arcoPecas, { p = p, cf = cf, tam = p.Size })
		return p
	end

	-- 1. CORPO 3D VOLUMETRICO DO CADEADO (frente virada para -X)
	addCorpo(peca(raizModelo, "CorpoBase", V(1.9, 4.5, 5.0), tema.corpo, tema.matCorpo), CF())
	addCorpo(peca(raizModelo, "Moldura", V(2.24, 3.92, 4.42), tema.borda, tema.matBorda), CF())
	addCorpo(peca(raizModelo, "Face", V(2.36, 3.36, 3.86), tema.corpo, tema.matCorpo), CF(-0.06, 0, 0))

	-- 4 Rebites cilindricos nos cantos da face frontal (Cylinder no Roblox ja tem eixo em X!)
	for _, sy in { -1.36, 1.36 } do
		for _, sz in { -1.62, 1.62 } do
			addCorpo(peca(raizModelo, "Rebite", V(0.26, 0.42, 0.42), tema.arco, tema.matArco, Enum.PartType.Cylinder), CF(-1.16, sy, sz))
		end
	end

	-- Furo escuro onde a trava esquerda do arco entra no topo do corpo
	addCorpo(peca(raizModelo, "FuroTrava", V(0.18, 0.82, 0.82), rgb(14, 12, 28), M.SmoothPlastic, Enum.PartType.Cylinder), CF(0, 2.2, -1.45) * ANG(0, 0, math.pi / 2))

	-- Fechadura 3D em relevo + nucleo que acende com PointLight
	addCorpo(peca(raizModelo, "EscudoFechadura", V(0.24, 1.52, 1.52), rgb(24, 20, 46), M.Metal, Enum.PartType.Cylinder), CF(-1.16, 0.1, 0))
	local mioloTopo = addCorpo(peca(raizModelo, "FechaduraTopo", V(0.28, 0.82, 0.82), rgb(14, 12, 28), M.SmoothPlastic, Enum.PartType.Cylinder), CF(-1.21, 0.34, 0))
	local mioloBase = addCorpo(peca(raizModelo, "FechaduraBase", V(0.28, 1.06, 0.46), rgb(14, 12, 28), M.SmoothPlastic), CF(-1.21, -0.34, 0))
	local luz = Instance.new("PointLight")
	luz.Color = area.cor
	luz.Range = 18
	luz.Brightness = 0
	luz.Shadows = false
	luz.Parent = mioloTopo

	-- Rachaduras 3D Neon escondidas ate a hora da tensao
	local corRacha = area.cor:Lerp(BRANCO, 0.42)
	for _, r in {
		{ CF(-1.26, 0.68, -0.82) * ANG(0.55, 0, 0), V(0.12, 0.14, 1.65) },
		{ CF(-1.26, -0.48, 0.92) * ANG(-0.48, 0, 0), V(0.12, 0.14, 1.75) },
		{ CF(-1.26, 1.12, 0.45) * ANG(1.08, 0, 0), V(0.12, 0.14, 1.32) },
	} do
		local pr = peca(raizModelo, "Rachadura", V(0.05, 0.05, 0.05), corRacha, M.Neon)
		pr.Transparency = 1
		table.insert(rachaduras, { p = pr, cf = r[1], alvo = r[2] })
	end

	-- Aderecos 3D exclusivos de cada mapa no corpo do cadeado
	local anelGalaxia: { p: Part, ang: number, r: number }? = nil
	if tema.tipo == "neve" then
		for _, cr in {
			{ CF(-0.45, 1.75, -2.35) * ANG(-0.45, 0.2, 0.28), V(0.85, 1.95, 0.85) },
			{ CF(-0.35, -1.65, 2.35) * ANG(0.55, -0.15, -0.25), V(0.75, 1.65, 0.75) },
			{ CF(-0.5, 1.35, 2.25) * ANG(0.38, 0.25, 0.2), V(0.65, 1.35, 0.65) },
		} do
			local w = Instance.new("WedgePart")
			w.Name, w.Size, w.Color, w.Material = "CristalGelo", cr[2], rgb(200, 242, 255), M.Ice
			w.Transparency = 0.12
			w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = true, false, false, false, false
			w.Parent = raizModelo
			table.insert(corpoPecas, { p = w :: any, cf = cr[1], tam = w.Size })
		end
	elseif tema.tipo == "vulcao" then
		addCorpo(peca(raizModelo, "VeioLava1", V(2.3, 0.22, 4.5), rgb(255, 98, 22), M.Neon), CF(0, 1.22, 0))
		addCorpo(peca(raizModelo, "VeioLava2", V(2.3, 0.22, 4.5), rgb(255, 98, 22), M.Neon), CF(0, -1.22, 0))
	elseif tema.tipo == "galaxia" then
		anelGalaxia = {} :: any
		for k = 1, 16 do
			local a0 = (k / 16) * math.pi * 2
			local seg = peca(raizModelo, "AnelOrbital", V(0.22, 0.22, 1.55), rgb(125, 232, 255), M.Neon)
			local cfAnel = ANG(0.42, 0, 0.32) * ANG(0, a0, 0) * CF(3.65, 0, 0)
			addCorpo(seg, cfAnel)
		end
	elseif tema.tipo == "reino" then
		addCorpo(esfera(raizModelo, "GemaReal", V(0.45, 0.72, 0.72), rgb(195, 95, 255), M.Neon), CF(-1.24, 0.34, 0))
		-- Coroa Real 3D dourada no topo esquerdo do corpo
		local baseCoroa = CF(-0.55, 2.52, -1.35) * ANG(-0.22, 0, 0.15)
		addCorpo(peca(raizModelo, "CoroaBase", V(0.48, 1.35, 1.35), rgb(255, 208, 60), M.Metal, Enum.PartType.Cylinder), baseCoroa * ANG(0, 0, math.pi / 2))
		for k = 0, 3 do
			local ca = k * math.pi / 2
			local ponta = Instance.new("WedgePart")
			ponta.Name, ponta.Size, ponta.Color, ponta.Material = "CoroaPonta", V(0.34, 0.65, 0.38), rgb(255, 220, 80), M.Metal
			ponta.Anchored, ponta.CanCollide, ponta.CanQuery, ponta.CanTouch, ponta.CastShadow = true, false, false, false, false
			ponta.Parent = raizModelo
			table.insert(corpoPecas, { p = ponta :: any, cf = baseCoroa * ANG(0, ca, 0) * CF(0, 0.52, 0.45), tam = ponta.Size })
		end
	end

	-- 2. ARCO 3D EM U VAZADO (pivo na haste direita em (0, 2.15, +1.45))
	-- Haste direita longa (presa dentro do corpo no pivo local z = 0)
	addArco(peca(raizModelo, "ArcoHasteDir", V(3.35, 0.72, 0.72), tema.arco, tema.matArco, Enum.PartType.Cylinder), CF(0, -0.32, 0) * ANG(0, 0, math.pi / 2))
	-- Haste esquerda curta (em z = -2.90 local: sai do furo ao subir!) + entalhe escuro da trava
	addArco(peca(raizModelo, "ArcoHasteEsq", V(1.85, 0.72, 0.72), tema.arco, tema.matArco, Enum.PartType.Cylinder), CF(0, 0.44, -2.90) * ANG(0, 0, math.pi / 2))
	addArco(peca(raizModelo, "ArcoDenteTrava", V(0.36, 0.52, 0.52), rgb(38, 42, 62), M.Metal, Enum.PartType.Cylinder), CF(0, -0.14, -2.90) * ANG(0, 0, math.pi / 2))

	-- Curva superior semicircular de 10 segmentos + juntas esfericas lisas (raio 1.45 em torno de (0, 1.35, -1.45))
	local N_SEG = 10
	local R_ARCO = 1.45
	for k = 0, N_SEG - 1 do
		local a0 = (k / N_SEG) * math.pi
		local a1 = ((k + 1) / N_SEG) * math.pi
		local p0 = V(0, 1.35 + math.sin(a0) * R_ARCO, -1.45 + math.cos(a0) * R_ARCO)
		local p1 = V(0, 1.35 + math.sin(a1) * R_ARCO, -1.45 + math.cos(a1) * R_ARCO)
		local meio = (p0 + p1) / 2
		local comp = (p1 - p0).Magnitude + 0.06
		-- Cylinder tem comprimento no eixo X local: alinhamos X local ao vetor (p1 - p0)
		local dir = (p1 - p0).Unit
		local cima = V(1, 0, 0)
		local cfSeg = CFrame.fromMatrix(meio, dir, cima, dir:Cross(cima))
		addArco(peca(raizModelo, "ArcoCurva", V(comp, 0.72, 0.72), tema.arco, tema.matArco, Enum.PartType.Cylinder), cfSeg)
		addArco(esfera(raizModelo, "ArcoJunta", V(0.72, 0.72, 0.72), tema.arco, tema.matArco), CF(p0))
		if k == N_SEG - 1 then
			addArco(esfera(raizModelo, "ArcoJunta", V(0.72, 0.72, 0.72), tema.arco, tema.matArco), CF(p1))
		end
	end

	-- 3. CORRENTES 3D CRUZADAS NA FRENTE DO PORTAL (X = centroPortal.X - 1.35)
	local corCorrente = if tema.tipo == "vulcao" then rgb(82, 74, 80) elseif tema.tipo == "reino" then rgb(245, 204, 88) else rgb(148, 158, 184)
	for _, diag in { -1, 1 } do
		for s = -4, 4 do
			if s ~= 0 then
				local y = s * 1.65
				local z = diag * s * 1.92
				local torcao = if s % 2 == 0 then 0.15 else 1.15
				local baseElo = CF(centroPortal.X - 1.35, centroPortal.Y + y, centroPortal.Z + z) * ANG(diag * 0.72, 0, 0) * ANG(0, 0, torcao)
				local subPecas = {}
				-- 2 hastes laterais + 2 fechos formando um elo 3D vazado real!
				local l1 = peca(raizModelo, "Elo", V(0.32, 1.55, 0.32), corCorrente, M.Metal)
				local l2 = peca(raizModelo, "Elo", V(0.32, 1.55, 0.32), corCorrente, M.Metal)
				local t1 = peca(raizModelo, "Elo", V(0.32, 0.34, 0.96), corCorrente, M.Metal)
				local t2 = peca(raizModelo, "Elo", V(0.32, 0.34, 0.96), corCorrente, M.Metal)
				table.insert(subPecas, { p = l1, cf = CF(0, 0, -0.34) })
				table.insert(subPecas, { p = l2, cf = CF(0, 0, 0.34) })
				table.insert(subPecas, { p = t1, cf = CF(0, 0.68, 0) })
				table.insert(subPecas, { p = t2, cf = CF(0, -0.68, 0) })
				table.insert(elos, {
					pecas = subPecas,
					baseCF = baseElo,
					vx = -15 - math.abs(s) * 2.4,
					vy = (if s > 0 then 1 else -0.25) * 14 + 9,
					vz = diag * (if s > 0 then 1 else -1) * 18,
					vr = diag * (5 + math.abs(s) * 1.3),
				})
			end
		end
	end

	local registro = {
		id = id,
		cor = area.cor,
		centroPortal = centroPortal,
		raizBase = raizBase,
		pivoArcoOffset = pivoArcoOffset,
		pasta = raizModelo,
		corpoPecas = corpoPecas,
		arcoPecas = arcoPecas,
		rachaduras = rachaduras,
		elos = elos,
		mioloTopo = mioloTopo,
		mioloBase = mioloBase,
		luz = luz,
	}

	portais[id] = registro
	CadeadoPortal.resetarPose(id)
	return registro
end

-- Posiciona o cadeado 3D (com escala squash/stretch, elevacao e giro 3D do arco) e as correntes usando BulkMoveTo
function CadeadoPortal.posar(
	id: number,
	desvioCorpo: CFrame,
	escalaCorpo: Vector3,
	subidaArco: number,
	giroArcoRad: number,
	brilhoFechadura: number,
	progressoRachadura: number,
	vibracaoCorrente: number,
	tempoExplosao: number?
)
	local d = portais[id]
	if not d then
		return
	end
	local partes, cfs = {}, {}
	local cfCorpo = d.raizBase * desvioCorpo

	for _, item in d.corpoPecas do
		local tam = item.tam * escalaCorpo
		if (item.p.Size - tam).Magnitude > 0.005 then
			item.p.Size = tam
		end
		table.insert(partes, item.p)
		table.insert(cfs, cfCorpo * (item.cf.Rotation + item.cf.Position * escalaCorpo))
	end

	-- Arco 3D gira no pivo da haste direita e sobe
	local pivoMundo = cfCorpo * (CF(d.pivoArcoOffset.Position * escalaCorpo + V(0, subidaArco, 0)) * ANG(0, giroArcoRad, 0))
	for _, item in d.arcoPecas do
		if (item.p.Size - item.tam).Magnitude > 0.005 then
			item.p.Size = item.tam
		end
		table.insert(partes, item.p)
		table.insert(cfs, pivoMundo * item.cf)
	end

	-- Rachaduras 3D Neon
	local mostrarRacha = progressoRachadura > 0.02 and (tempoExplosao == nil)
	for idx, r in d.rachaduras do
		local limiar = (idx - 1) * 0.3
		local k = math.clamp((progressoRachadura - limiar) / 0.45, 0, 1)
		if mostrarRacha and k > 0.02 then
			r.p.Transparency = 0
			r.p.Size = V(r.alvo.X, r.alvo.Y, math.max(0.08, r.alvo.Z * k))
			table.insert(partes, r.p)
			table.insert(cfs, cfCorpo * (r.cf.Rotation + r.cf.Position * escalaCorpo))
		else
			r.p.Transparency = 1
		end
	end

	-- Fechadura e PointLight
	local g = math.clamp(brilhoFechadura, 0, 1)
	local corMiolo = rgb(14, 12, 28):Lerp(d.cor:Lerp(BRANCO, 0.65), g)
	d.mioloTopo.Color = corMiolo
	d.mioloBase.Color = corMiolo
	d.mioloTopo.Material = if g > 0.35 then M.Neon else M.SmoothPlastic
	d.mioloBase.Material = if g > 0.35 then M.Neon else M.SmoothPlastic
	d.luz.Brightness = g * 5.5

	-- Correntes 3D (presas vibrando ou voando com gravidade apos o estouro!)
	for idx, elo in d.elos do
		local cfElo: CFrame
		if tempoExplosao and tempoExplosao > 0 then
			local dt = tempoExplosao
			local pos = elo.baseCF.Position + V(elo.vx * dt, elo.vy * dt - 0.5 * 44 * dt * dt, elo.vz * dt)
			cfElo = CF(pos) * elo.baseCF.Rotation * ANG(dt * elo.vr, dt * 4.5, 0)
		elseif vibracaoCorrente ~= 0 then
			local s = if idx % 2 == 0 then 1 else -1
			cfElo = elo.baseCF + V(vibracaoCorrente * 0.35, vibracaoCorrente * s, 0)
		else
			cfElo = elo.baseCF
		end
		for _, sub in elo.pecas do
			table.insert(partes, sub.p)
			table.insert(cfs, cfElo * sub.cf)
		end
	end

	workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

function CadeadoPortal.resetarPose(id: number)
	local d = portais[id]
	if not d then
		return
	end
	for _, item in d.corpoPecas do
		item.p.Transparency = if item.p.Name == "CristalGelo" then 0.12 else 0
	end
	for _, item in d.arcoPecas do
		item.p.Transparency = 0
	end
	for _, elo in d.elos do
		for _, sub in elo.pecas do
			sub.p.Transparency = 0
		end
	end
	CadeadoPortal.posar(id, CF(), V(1, 1, 1), 0, 0, 0, 0, 0, nil)
end

function CadeadoPortal.iniciar(pasta: Folder)
	pastaLocal = pasta
	for id = 2, #C.Areas do
		if not portais[id] then
			construirPortal(id)
		end
	end
end

function CadeadoPortal.sincronizar(areaMax: number, campoEmCena: number?, revelada: number?)
	if not pastaLocal then
		return
	end
	for id = 2, #C.Areas do
		if emAnimacao == id then
			continue
		end
		local d = portais[id]
		if not d then
			continue
		end
		local trancado = (id > areaMax) or (campoEmCena == id and revelada ~= id)
		if trancado then
			if d.pasta.Parent ~= pastaLocal then
				CadeadoPortal.resetarPose(id)
				d.pasta.Parent = pastaLocal
			end
		else
			d.pasta.Parent = nil
		end
	end
end

function CadeadoPortal.iniciarCena(id: number)
	emAnimacao = id
	local d = portais[id] or construirPortal(id)
	CadeadoPortal.resetarPose(id)
	d.pasta.Parent = pastaLocal
	return d
end

function CadeadoPortal.encerrarCena(id: number, areaMax: number, campoEmCena: number?, revelada: number?)
	if emAnimacao == id then
		emAnimacao = nil
	end
	local d = portais[id]
	if d then
		d.luz.Brightness = 0
	end
	CadeadoPortal.sincronizar(areaMax, campoEmCena, revelada)
end

-- Curva elastica Back.Out usada na destrava do arco 3D
function CadeadoPortal.backOut(k: number, s: number?): number
	k = math.clamp(k, 0, 1)
	local o = s or 2.2
	local c3 = o + 1
	return 1 + c3 * (k - 1) ^ 3 + o * (k - 1) ^ 2
end

return CadeadoPortal
