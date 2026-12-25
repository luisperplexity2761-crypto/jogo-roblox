--!strict
-- Animacoes de corpo inteiro (chute e comemoracao) feitas por codigo.
-- Funciona em R15 (juntas novas ou Motor6D) e, de forma simples, em R6.
local RunService = game:GetService("RunService")
local Config = require(script.Parent.Config)
local Poses = {}

type Pose = { [string]: Vector3 } -- graus em X, Y e Z
type Quadro = { t: number, pose: Pose, r: string? } -- r: ritmo ate chegar neste quadro

local V = Vector3.new
local bater = Config.Preparo -- o pe acerta a bola exatamente quando ela sai

local LISTA: { [string]: { Quadro } } = {
	-- segurando a barra: corpo baixo e bracos prontos (as pernas ficam livres para andar)
	carregar = {
		{ t = 0, pose = {} },
		{ t = 0.22, r = "estala", pose = { Waist = V(-20, -14, 0), Neck = V(14, 12, 0), RightShoulder = V(-50, 0, 26), RightElbow = V(70, 0, 0), LeftShoulder = V(38, 0, -24), LeftElbow = V(80, 0, 0) } },
		{ t = 1.1, pose = { Waist = V(-27, -20, 0), Neck = V(20, 16, 0), RightShoulder = V(-68, 0, 32), RightElbow = V(80, 0, 0), LeftShoulder = V(48, 0, -30), LeftElbow = V(90, 0, 0) } },
		{ t = 60, pose = { Waist = V(-27, -20, 0), Neck = V(20, 16, 0), RightShoulder = V(-68, 0, 32), RightElbow = V(80, 0, 0), LeftShoulder = V(48, 0, -30), LeftElbow = V(90, 0, 0) } },
	},
	chute = {
		{ t = 0, pose = {} },
		-- primeira passada
		{ t = bater * 0.24, r = "sai", pose = {
			RootPos = V(0, 0.15, 0), Waist = V(-20, 14, 0), Neck = V(12, -8, 0), LeftHip = V(62, 0, 0), LeftKnee = V(-70, 0, 0), RightHip = V(-38, 0, 0), RightKnee = V(-30, 0, 0),
			RightShoulder = V(65, 0, 10), RightElbow = V(80, 0, 0), LeftShoulder = V(-55, 0, -10), LeftElbow = V(70, 0, 0),
		} },
		-- segunda passada
		{ t = bater * 0.5, pose = {
			RootPos = V(0, 0.25, 0), Waist = V(-18, -14, 0), Neck = V(12, 8, 0), RightHip = V(62, 0, 0), RightKnee = V(-70, 0, 0), LeftHip = V(-38, 0, 0), LeftKnee = V(-30, 0, 0),
			RightShoulder = V(-55, 0, 12), RightElbow = V(70, 0, 0), LeftShoulder = V(65, 0, -12), LeftElbow = V(80, 0, 0),
		} },
		-- perna armada, bracos abertos
		{ t = bater * 0.82, r = "sai", pose = {
			RootPos = V(0, -0.1, 0), Root = V(6, 0, 8), Waist = V(20, 34, 0), Neck = V(-14, -26, 0), RightHip = V(-70, 0, 12), RightKnee = V(-112, 0, 0), LeftHip = V(20, 0, -8), LeftKnee = V(-28, 0, 0),
			RightShoulder = V(-60, 0, 40), RightElbow = V(20, 0, 0), LeftShoulder = V(70, 0, -80), LeftElbow = V(15, 0, 0),
		} },
		-- impacto
		{ t = bater, r = "entra", pose = {
			Root = V(4, 0, 6), Waist = V(-22, -20, 0), Neck = V(-10, 12, 0), RightHip = V(52, 0, 0), RightKnee = V(-6, 0, 0), RightAnkle = V(-25, 0, 0), LeftHip = V(-8, 0, -6), LeftKnee = V(-14, 0, 0),
			RightShoulder = V(35, 0, 50), LeftShoulder = V(-50, 0, -65),
		} },
		-- segura um instante no contato: da peso para a batida
		{ t = bater + 0.07, pose = {
			Root = V(4, 0, 6), Waist = V(-20, -22, 0), Neck = V(-10, 12, 0), RightHip = V(60, 0, 0), RightKnee = V(-4, 0, 0), RightAnkle = V(-25, 0, 0), LeftHip = V(-8, 0, -6), LeftKnee = V(-16, 0, 0),
			RightShoulder = V(32, 0, 55), LeftShoulder = V(-54, 0, -60),
		} },
		-- a perna continua subindo e o corpo sai do chao
		{ t = bater + 0.2, r = "sai", pose = {
			RootPos = V(0, 0.7, 0), Root = V(14, 0, 4), Waist = V(14, -40, 0), Neck = V(-4, 26, 0), RightHip = V(122, 0, -10), RightKnee = V(-4, 0, 0), LeftHip = V(-20, 0, -6), LeftKnee = V(-18, 0, 0),
			RightShoulder = V(10, 0, 88), LeftShoulder = V(-70, 0, -50),
		} },
		-- cai no pe de apoio e amortece
		{ t = bater + 0.42, r = "entra", pose = {
			RootPos = V(0, -0.35, 0), Waist = V(-24, -8, 0), Neck = V(18, 6, 0), RightHip = V(48, 0, 0), RightKnee = V(-62, 0, 0), LeftHip = V(38, 0, 0), LeftKnee = V(-62, 0, 0), RightAnkle = V(14, 0, 0), LeftAnkle = V(22, 0, 0),
			RightShoulder = V(-20, 0, 40), RightElbow = V(30, 0, 0), LeftShoulder = V(20, 0, -40), LeftElbow = V(30, 0, 0),
		} },
		{ t = bater + 0.75, pose = {} },
	},
	comemorar = {
		{ t = 0, pose = {} },
		{ t = 0.16, r = "sai", pose = { RootPos = V(0, -0.65, 0), Waist = V(-24, 0, 0), Neck = V(10, 0, 0), RightHip = V(56, 0, 0), RightKnee = V(-92, 0, 0), LeftHip = V(56, 0, 0), LeftKnee = V(-92, 0, 0), RightAnkle = V(30, 0, 0), LeftAnkle = V(30, 0, 0), RightShoulder = V(-55, 0, 12), LeftShoulder = V(-55, 0, -12) } },
		{ t = 0.4, r = "sai", pose = { RootPos = V(0, 1.9, 0), Waist = V(16, 0, 0), Neck = V(16, 0, 0), RightHip = V(-28, 0, 14), RightKnee = V(-70, 0, 0), LeftHip = V(34, 0, -14), LeftKnee = V(-70, 0, 0), RightShoulder = V(178, 0, 22), LeftShoulder = V(60, 0, -60), LeftElbow = V(50, 0, 0) } },
		{ t = 0.62, r = "entra", pose = { Waist = V(4, 0, 0), RightHip = V(0, 0, 14), LeftHip = V(0, 0, -14), RightShoulder = V(160, 0, 30), LeftShoulder = V(100, 0, -60) } },
		{ t = 0.71, r = "sai", pose = { RootPos = V(0, -0.5, 0), Waist = V(-18, 0, 0), RightHip = V(44, 0, 10), RightKnee = V(-76, 0, 0), LeftHip = V(44, 0, -10), LeftKnee = V(-76, 0, 0), RightAnkle = V(28, 0, 0), LeftAnkle = V(28, 0, 0), RightShoulder = V(20, 0, 60), LeftShoulder = V(20, 0, -60) } },
		{ t = 0.95, r = "estala", pose = { Waist = V(12, 16, 0), Neck = V(14, 0, 0), RightShoulder = V(168, 0, 34), LeftShoulder = V(168, 0, -34), RightHip = V(0, 0, 10), LeftHip = V(0, 0, -10) } },
		{ t = 1.2, pose = { Waist = V(8, -18, 0), Neck = V(12, 0, 0), RightShoulder = V(145, 0, 12), LeftShoulder = V(172, 0, -40), LeftHip = V(28, 0, 0), LeftKnee = V(-50, 0, 0) } },
		{ t = 1.45, pose = { Waist = V(12, 14, 0), Neck = V(14, 0, 0), RightShoulder = V(174, 0, 34), LeftShoulder = V(174, 0, -34), RightHip = V(28, 0, 0), RightKnee = V(-50, 0, 0) } },
		{ t = 1.9, pose = {} },
	},
}

local RITMO: { [string]: (number) -> number } = {
	suave = function(k) return k * k * (3 - 2 * k) end,
	entra = function(k) return k * k end,
	sai = function(k) return 1 - (1 - k) * (1 - k) end,
	estala = function(k) -- passa do ponto e volta
		local q = k - 1
		return 1 + 2.70158 * q * q * q + 1.70158 * q * q
	end,
}

local R6 = { RightHip = "Right Hip", LeftHip = "Left Hip", RightShoulder = "Right Shoulder", LeftShoulder = "Left Shoulder" }
local JUNTAS = { "Root", "Waist", "Neck", "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle", "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow" }
local ativas: { [Model]: { nome: string, con: RBXScriptConnection, pose: Pose } } = {}

-- Para a animacao do personagem. Com nome, so para se for aquela.
function Poses.parar(char: Model, nome: string?)
	local a = ativas[char]
	if a and (nome == nil or a.nome == nome) then
		a.con:Disconnect()
		ativas[char] = nil
	end
end

function Poses.tocar(char: Model, nome: string, atraso: number?)
	local quadros = LISTA[nome]
	if not quadros then
		return
	end
	-- se ja havia uma pose, a nova comeca de onde ela estava (sem estalo)
	local antes = ativas[char] and ativas[char].pose
	Poses.parar(char)
	local ehR6 = char:FindFirstChild("Torso") ~= nil
	local procura: { [string]: string } = {}
	for _, j in JUNTAS do
		local alvo = if ehR6 then R6[j] else j
		if alvo then
			procura[alvo] = j
		end
	end
	local juntas: { [string]: any } = {}
	for _, d in char:GetDescendants() do
		local j = procura[d.Name]
		if j and not juntas[j] and (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) then
			juntas[j] = d
		end
	end
	local raiz = char:FindFirstChild("HumanoidRootPart")
	local tamanho = if raiz and raiz:IsA("BasePart") then raiz.Size.Y / 2 else 1
	local t = -(atraso or 0)
	local fim = quadros[#quadros].t
	local estado = { nome = nome, pose = antes or {} }
	estado.con = RunService.PreSimulation:Connect(function(dt)
		t += dt
		if t >= fim or not char.Parent then
			if ativas[char] == estado then
				Poses.parar(char)
			end
			return
		end
		if t < 0 and not antes then
			return
		end
		local agora = math.max(t, 0)
		local i = 1
		while quadros[i + 1].t <= agora do
			i += 1
		end
		local a, b = quadros[i], quadros[i + 1]
		local poseA = if i == 1 and antes then antes else a.pose
		local k = RITMO[b.r or "suave"]((agora - a.t) / (b.t - a.t))
		-- entra e sai suave por cima da animacao normal do personagem
		local peso = (if antes then 1 else math.min(agora / 0.1, 1)) * math.min((fim - agora) / 0.25, 1)
		local vista: Pose = {}
		local sobe = (poseA.RootPos or Vector3.zero):Lerp(b.pose.RootPos or Vector3.zero, k)
		vista.RootPos = sobe
		for nomeJunta, junta in juntas do
			local de, para = poseA[nomeJunta] or Vector3.zero, b.pose[nomeJunta] or Vector3.zero
			local g = de + (para - de) * k
			vista[nomeJunta] = g
			local alvo
			if ehR6 then
				alvo = CFrame.Angles(0, 0, math.rad(if string.sub(nomeJunta, 1, 1) == "R" then g.X else -g.X))
			else
				alvo = CFrame.Angles(math.rad(g.X), math.rad(g.Y), math.rad(g.Z))
				if nomeJunta == "Root" then
					alvo += sobe * tamanho
				end
			end
			junta.Transform = junta.Transform:Lerp(alvo, peso)
		end
		estado.pose = vista
	end)
	ativas[char] = estado
end

return Poses
