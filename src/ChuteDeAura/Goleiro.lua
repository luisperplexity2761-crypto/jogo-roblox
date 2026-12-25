-- Anima o goleiro peca por peca no cliente. Tudo ancorado: ele nunca cai, desmonta ou some.
local Goleiro = {}
Goleiro.__index = Goleiro

-- filho, pai, ponto de articulacao (ordem do tronco para as pontas)
local JUNTAS = {
	{ "LowerTorso", "HumanoidRootPart", "RootRigAttachment" },
	{ "UpperTorso", "LowerTorso", "WaistRigAttachment" },
	{ "Head", "UpperTorso", "NeckRigAttachment" },
}
for _, l in { "Left", "Right" } do
	table.insert(JUNTAS, { l .. "UpperArm", "UpperTorso", l .. "ShoulderRigAttachment" })
	table.insert(JUNTAS, { l .. "LowerArm", l .. "UpperArm", l .. "ElbowRigAttachment" })
	table.insert(JUNTAS, { l .. "Hand", l .. "LowerArm", l .. "WristRigAttachment" })
	table.insert(JUNTAS, { l .. "UpperLeg", "LowerTorso", l .. "HipRigAttachment" })
	table.insert(JUNTAS, { l .. "LowerLeg", l .. "UpperLeg", l .. "KneeRigAttachment" })
	table.insert(JUNTAS, { l .. "Foot", l .. "LowerLeg", l .. "AnkleRigAttachment" })
end

function Goleiro.novo(modelo, pai, chao, z, centroX)
	local self = setmetatable({}, Goleiro)
	self.modelo = modelo:Clone()
	self.modelo.Name = "GoleiroLocal"
	self.chao, self.z, self.centroX = chao, z, centroX
	self.juntas, self.extras, self.partes, self.cfs = {}, {}, {}, {}
	self.fase, self.peso, self.alvo = 0, 0, nil
	for _, j in JUNTAS do
		local filho, base = self.modelo[j[1]], self.modelo[j[2]]
		table.insert(self.juntas, { filho = filho, base = base, a0 = base[j[3]].CFrame, a1 = filho[j[3]].CFrame:Inverse() })
	end
	for _, p in self.modelo:GetChildren() do
		local preso = p:GetAttribute("Preso")
		if preso then
			table.insert(self.extras, { p = p, membro = self.modelo[preso], offset = p:GetAttribute("Offset") })
		end
	end
	self.modelo.HumanoidRootPart.Transparency = 1
	self.modelo.Parent = pai
	return self
end

local function entre(a, b, k)
	return a + (b - a) * k
end

-- gira o braco, que aponta para baixo, ate apontar para a direcao pedida
local function apontar(direcao)
	local baixo = -Vector3.yAxis
	local eixo = baixo:Cross(direcao)
	if eixo.Magnitude < 0.001 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(eixo.Unit, math.acos(math.clamp(baixo:Dot(direcao), -1, 1)))
end

-- x: posicao lateral; v: velocidade lateral; alvo: posicao da bola (ou nil)
function Goleiro:atualizar(dt, x, v, alvo)
	self.fase += dt * (5 + math.abs(v) * 0.55)
	self.alvo = alvo or self.alvo
	self.peso = entre(self.peso, if alvo then 1 else 0, 1 - math.exp(-(if alvo then 16 else 6) * dt))
	local k = self.peso
	local andar = math.clamp(math.abs(v) / 15, 0, 1) * (1 - k)
	local s = math.sin(self.fase)
	local respiro = math.sin(os.clock() * 3) * 0.04
	local agacha = entre(0.62 + respiro, 0.2, k)
	local dx = if self.alvo then math.clamp(self.alvo.X - (self.centroX + x), -6, 6) else 0

	-- olha para +Z (para quem chuta); inclina para o lado da bola
	local raiz = CFrame.new(self.centroX + x, 0, self.z) * CFrame.Angles(0, 0, -dx * 0.1 * k - v * 0.006 * (1 - k)) * CFrame.Angles(0, math.pi, 0)
	local ang = {
		LowerTorso = CFrame.Angles(-0.2 * (1 - k), 0, 0),
		UpperTorso = CFrame.Angles(-0.28 * (1 - k), s * 0.06 * andar, 0),
		Head = CFrame.Angles(0.42 * (1 - k), 0, 0),
	}
	for lado, sx in { Left = -1, Right = 1 } do
		local passo = s * sx * andar
		ang[lado .. "UpperLeg"] = CFrame.Angles(agacha + 0.2 + math.max(passo, 0) * 0.45, 0, sx * (0.24 + s * 0.16 * andar + 0.12 * k))
		ang[lado .. "LowerLeg"] = CFrame.Angles(-agacha * 1.7 - math.max(passo, 0) * 0.7, 0, 0)
		ang[lado .. "Foot"] = CFrame.Angles(agacha * 0.8, 0, -sx * 0.18)
		ang[lado .. "UpperArm"] = CFrame.Angles(0.55 + respiro * 2, 0, sx * (0.75 + s * sx * 0.12 * andar))
		ang[lado .. "LowerArm"] = CFrame.Angles(0.95 * (1 - k) + 0.12 * k, 0, 0)
		ang[lado .. "Hand"] = CFrame.Angles(0.35, 0, 0)
	end

	local cf = { [self.modelo.HumanoidRootPart] = raiz }
	local menor = math.huge
	for _, j in self.juntas do
		local base = cf[j.base] * j.a0
		local rot = ang[j.filho.Name]
		if k > 0.01 and self.alvo and string.find(j.filho.Name, "UpperArm") then
			-- mira na bola; a altura do tronco ainda sera corrigida pelo chao
			local ombro = base.Position + Vector3.new(0, self.altura or 5, 0)
			local lado = if string.find(j.filho.Name, "Left") then 1 else -1
			local mira = self.alvo + Vector3.new(lado * 1, 0, 0) - ombro
			rot = rot:Lerp(apontar(base:VectorToObjectSpace(mira.Unit)), k)
		end
		cf[j.filho] = base * rot * j.a1
		if string.find(j.filho.Name, "Foot") then
			menor = math.min(menor, cf[j.filho].Position.Y - j.filho.Size.Y * 0.42)
		end
	end
	-- o pe mais baixo sempre encosta no gramado
	self.altura = self.chao - menor
	local sobe = CFrame.new(0, self.altura, 0)
	table.clear(self.partes)
	table.clear(self.cfs)
	for p, c in cf do
		cf[p] = sobe * c
		table.insert(self.partes, p)
		table.insert(self.cfs, cf[p])
	end
	for _, e in self.extras do
		table.insert(self.partes, e.p)
		table.insert(self.cfs, cf[e.membro] * e.offset)
	end
	workspace:BulkMoveTo(self.partes, self.cfs, Enum.BulkMoveMode.FireCFrameChanged)
	self.maos = (cf[self.modelo.LeftHand].Position + cf[self.modelo.RightHand].Position) / 2
end

function Goleiro:soltar()
	self.alvo = nil
end

return Goleiro
