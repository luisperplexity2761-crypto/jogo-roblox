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

-- caixas usadas para achar o ponto mais baixo do corpo (medidas com o modelo na escala 1.75)
local V = Vector3.new
local APOIOS = {
	LeftFoot = { V(1.1, 1.6, 2.1), V(0, 0, 0) }, RightFoot = { V(1.1, 1.6, 2.1), V(0, 0, 0) },
	LeftHand = { V(1, 1.4, 0.9), V(0, -0.2, 0) }, RightHand = { V(1, 1.4, 0.9), V(0, -0.2, 0) },
	UpperTorso = { V(2.9, 2.8, 1.8), V(0, 0.35, 0) }, LowerTorso = { V(2.5, 1.2, 1.7), V(0, 0, 0) }, Head = { V(1.7, 1.7, 1.7), V(0, 0, 0) },
}
-- tempos do pulo, em segundos; 0 e a hora em que a bola chega no gol
local ARMAR, SALTAR, GRAVIDADE, LEVANTAR = 0.6, 0.36, 70, 0.65

-- Luvas articuladas. Os eixos locais acompanham a mão R15, inclusive durante a queda.
local function equipar(self)
	self.dedos = {}
	local escala = self.escala
	for _, lado in {"Left", "Right"} do
		local mao = self.modelo[lado.."Hand"]
		local cor, detalhe = mao.Color, Color3.fromRGB(255,191,68)
		local sinal = if lado == "Right" then 1 else -1
		for _, extra in self.extras do
			if extra.membro == mao and extra.p.Name == "LuvaPalma" then detalhe = extra.p.Color end
		end
		local function peca(nome, tamanho, tinta, redondo)
			local p = Instance.new("Part")
			p.Name, p.Size, p.Color = nome, tamanho * escala, tinta
			p.Anchored, p.Massless, p.CastShadow = true, true, false
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			p.Material = Enum.Material.SmoothPlastic
			if redondo then p.Shape = Enum.PartType.Ball end
			p.Parent = self.modelo
			return p
		end
		for i, nome in {"Indicador","Medio","Anelar","Minimo","Polegar"} do
			local comp = ({0.88, 1.04, 0.9, 0.69, 0.76})[i]
			local ang = ({-0.19, -0.035, 0.09, 0.25, -0.94})[i] * sinal
			local x = ({-0.415, -0.135, 0.145, 0.415, -0.49})[i] * sinal
			local base = CFrame.new(V(x, if i==5 then -0.3 else -0.78, if i==5 then -0.15 else 0)*escala)
				* CFrame.Angles(0,0,ang)
			local largura = if i==5 then 0.34 else 0.26
			local osso = peca(lado..nome, V(largura, comp*0.63, 0.36), cor)
			table.insert(self.extras, {p=osso, membro=mao, offset=base*CFrame.new(0,-comp*0.28*escala,0)})
			local d = {
				mao=mao, i=i, base=base*CFrame.new(0,-comp*0.54*escala,0),
				ponta=peca("Ponta"..nome, V(1,1,1)*(comp*0.37), detalhe, true),
				falange=peca("Dobra"..nome,V(largura,comp*0.49,0.35),cor),
				comp=comp*escala,
			}
			table.insert(self.dedos,d)
			if i==2 then self[lado.."Dedo"]=d end
		end
	end
end

local function pontaDoDedo(d, dobra)
	return d.base * CFrame.Angles(dobra,0,0) * CFrame.new(0,-d.comp*0.63,0)
end

-- A distância é medida em relação ao alcance que valeu para este chute.
function Goleiro.raspao(dados, distancia, poder, nivel, normal)
	if dados.super or dados.defesa.certeiro then return false end
	local alcance = dados.alcance
	if distancia < alcance then return false end
	if alcance > 0 and distancia <= alcance + 0.85 then return true end
	if not dados.arcoIris then return false end
	return distancia <= 3 or math.abs(distancia-normal) <= 0.85
		or (poder <= 1.25*nivel and distancia <= 8)
end

function Goleiro.novo(modelo, pai, chao, z, centroX)
	local self = setmetatable({}, Goleiro)
	self.modelo = modelo:Clone()
	self.modelo.Name = "GoleiroLocal"
	self.escala = self.modelo:GetScale() / 1.75
	self.chao, self.z, self.centroX = chao, z, centroX
	self.juntas, self.extras, self.partes, self.cfs = {}, {}, {}, {}
	self.fase, self.salto, self.xAntes = 0, nil, nil
	self.aoCair = nil -- chamado com a posicao quando o corpo bate no gramado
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
	equipar(self)
	self.modelo.Parent = pai
	return self
end

local function entre(a, b, k)
	return a + (b - a) * k
end

-- 0 a 1 com comeco e fim macios
local function suave(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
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

-- Prepara ou corrige o pulo. falta: segundos ate a bola chegar; alvo: onde ela vai chegar;
-- xChegada: posicao lateral do goleiro nessa hora (a partir do meio do gol); pega: se ele defende.
function Goleiro:mirar(falta, alvo, xChegada, pega, toque)
	local s = self.salto
	if not s or s.t >= 0 then
		s = { d = 0 }
		self.salto = s
	end
	s.toque = toque
	s.t, s.alvo, s.xc, s.pega = -math.max(falta, 0.001), alvo, self.centroX + xChegada, pega
end

-- Monta o corpo com a raiz na origem. mira(base, sx) pode trocar a direcao dos bracos.
function Goleiro:montar(raiz, ang, mira, forcaMira)
	local cf = { [self.modelo.HumanoidRootPart] = raiz }
	for _, j in self.juntas do
		local base = cf[j.base] * j.a0
		local rot = ang[j.filho.Name]
		if mira and string.find(j.filho.Name, "UpperArm") then
			local direcao = mira(base, if string.find(j.filho.Name, "Left") then -1 else 1)
			if direcao.Magnitude > 0.05 then
				rot = rot:Lerp(apontar(base:VectorToObjectSpace(direcao.Unit)), forcaMira)
			end
		end
		cf[j.filho] = base * rot * j.a1
	end
	return cf
end

function Goleiro:maisBaixo(cf)
	local menor = math.huge
	for nome, q in APOIOS do
		local c = cf[self.modelo[nome]]
		local t = q[1] * self.escala / 2
		local altura = math.abs(c.RightVector.Y) * t.X + math.abs(c.UpVector.Y) * t.Y + math.abs(c.LookVector.Y) * t.Z
		menor = math.min(menor, (c * (q[2] * self.escala)).Y - altura)
	end
	return menor
end

function Goleiro:meioDasMaos(cf)
	return (cf[self.modelo.LeftHand].Position + cf[self.modelo.RightHand].Position) / 2
end

-- x: posicao lateral que ele quer (a partir do meio do gol); segurando: a bola esta nas maos dele
function Goleiro:atualizar(dt, x, segurando)
	x += self.centroX
	local s = self.salto
	local t = -math.huge
	if s then
		s.t += dt
		if s.t >= 0 and not s.contato then
			s.t = 0 -- nunca pula o quadro do contato
		end
		t = s.t
	end

	-- quanto de cada fase esta valendo agora ---------------------------
	local lado, deita, armar, ar, estica, levanta, segura, volta, theta = 1, 0, 0, 0, 0, 0, 0, 0, 0
	local alvo
	if s then
		-- quando nao pega, a mao passa perto e fica curta
		local d = s.alvo.X - s.xc
		if not s.pega and not s.toque then
			d = math.sign(d) * math.clamp(math.abs(d) - 2.4, 0.6, 8.5)
		end
		if t <= 0 then
			s.d = if t == 0 then d else entre(s.d, d, 1 - math.exp(-18 * dt))
		end
		lado = if s.d >= 0 then 1 else -1
		deita = suave((math.abs(s.d) - 1.3) / 2.4)
		alvo = V(s.xc + s.d, s.alvo.Y + (if s.pega then 0 else 0.5), s.alvo.Z)
		if s.toque then
			deita, lado = 1, s.toque.lado
		end
		local caido = deita > 0.3
		local noChao = if caido then (if s.pega then 0.9 else 1.05) else 0.4
		armar = suave((t + ARMAR) / 0.2) * (1 - suave((t + SALTAR) / 0.14))
		ar = suave((t + SALTAR) / 0.2)
		levanta = suave((t - noChao) / (if caido then LEVANTAR else 0.3))
		estica = ar * (1 - suave((t - (if s.pega then 0.12 else 0.6)) / 0.4))
		theta = deita * (0.35 * suave((t + ARMAR) / 0.24) + 0.98 * suave((t + SALTAR) / 0.3))
		theta = entre(theta, if caido then 1.5 else 0, suave(t / 0.3)) * (1 - levanta)
		if s.pega then
			s.segurou = s.segurou or segurando
			if t > 0 and ((s.segurou and not segurando) or (not s.segurou and t > 3)) then
				s.solto = (s.solto or 0) + dt
			end
			segura = suave((t - 0.1) / 0.32) * (1 - suave((s.solto or 0) / 0.3))
		end
		if levanta >= 1 and (not s.pega or s.solto) then
			s.voltando = (s.voltando or 0) + dt
		end
		volta = suave((s.voltando or 0) / 0.8)
	end

	-- parado ou andando de lado ----------------------------------------
	local v = if self.xAntes then (self.xAntes - (self.xAntes2 or self.xAntes)) / math.max(self.dtAntes or dt, 0.001) else 0
	self.fase += dt * (5 + math.abs(v) * 0.55)
	local solto = if s then math.max(1 - suave((t + ARMAR) / 0.15), levanta) else 1 -- peso da pose normal
	local andar = math.clamp(math.abs(v) / 15, 0, 1) * solto
	local passada = math.sin(self.fase)
	local respiro = math.sin(os.clock() * 3) * 0.04
	local agacha = 0.62 + respiro
	local meio = if s and t > 0 then math.sin(math.pi * levanta) else 0 -- joelhos dobrados ao levantar
	local dobra = math.max(armar, meio)
	local noAr = ar * (1 - levanta)
	local chao = suave(t / 0.35) * noAr

	local ang = {
		LowerTorso = CFrame.Angles(-0.2 * solto - 0.25 * dobra, 0, 0),
		UpperTorso = CFrame.Angles(-0.28 * solto - 0.3 * dobra + 0.12 * noAr, passada * 0.06 * andar, lado * deita * (0.2 * noAr - 0.42 * chao)),
		Head = CFrame.Angles(0.42 * solto + 0.4 * dobra, 0, -lado * deita * 0.4 * noAr),
	}
	for nome, sx in { Left = -1, Right = 1 } do
		local passo = math.max(passada * sx * andar, 0)
		local debaixo = (sx == -1) == (lado == 1) -- perna do lado para onde ele cai
		-- no ar: a perna de baixo empurra e estica, a de cima sobe dobrada
		local quadril = entre(0.4, if debaixo then 0.05 + 0.3 * chao else 0.85 - 0.2 * chao, deita)
		local joelho = entre(-0.8, if debaixo then -0.2 - 0.4 * chao else -1.35 + 0.4 * chao, deita)
		local abre = entre(0.14, if debaixo then 0.02 else 0.3, deita)
		ang[nome .. "UpperLeg"] = CFrame.Angles((agacha + 0.2 + passo * 0.45) * solto * (1 - dobra) + 1.15 * dobra + quadril * noAr * (1 - meio), 0, sx * ((0.24 + passada * 0.16 * andar) * solto + 0.3 * armar + abre * noAr))
		ang[nome .. "LowerLeg"] = CFrame.Angles((-agacha * 1.7 - passo * 0.7) * solto * (1 - dobra) - 1.75 * dobra + joelho * noAr * (1 - meio), 0, 0)
		ang[nome .. "Foot"] = CFrame.Angles(agacha * 0.8 * solto * (1 - dobra) + 0.6 * dobra - 0.55 * noAr * (1 - meio), 0, -sx * 0.18 * solto)
		-- bracos: vao para tras ao armar, esticam no voo e abracam a bola depois
		local braco = CFrame.Angles(0.55 + respiro * 2, 0, sx * (0.75 + passada * sx * 0.12 * andar))
		braco = braco:Lerp(CFrame.Angles(-0.5, 0, sx * 0.55), armar)
		braco = braco:Lerp(CFrame.Angles(0.9, 0, sx * 0.35), noAr * (1 - estica))
		braco = braco:Lerp(CFrame.Angles(1.45 + 1.4 * deita, 0, 0), estica)
		ang[nome .. "UpperArm"] = braco:Lerp(CFrame.Angles(0.55, 0, -sx * 0.04), segura)
		ang[nome .. "LowerArm"] = CFrame.Angles(entre(entre(0.95, 0.1, estica), 1.15, segura), 0, 0)
		ang[nome .. "Hand"] = CFrame.Angles(0.35 * (1 - estica), 0, 0)
	end

	-- olha para +Z (para quem chuta); inclina para o lado da bola
	local giro = CFrame.Angles(0, 0, -lado * theta - v * 0.006 * solto) * CFrame.Angles(0, math.pi, 0)
	local guinada = 0
	if s and s.toque then
		guinada = -lado * math.acos(math.clamp((math.abs(s.alvo.X-s.xc)-0.55)/6.1,0.02,1)) * suave((t+0.48)/0.44) * (1-levanta)
		giro = CFrame.Angles(0,guinada,0)*giro
	end
	local cf = self:montar(giro, ang)
	local piso = self.chao - self:maisBaixo(cf) -- altura da raiz com o corpo encostado no gramado
	local pos = V(x, piso, self.z)
	if s then
		if t <= 0 then
			-- raiz que poe as maos no alvo com o corpo nesta pose
			local pc = alvo - self:meioDasMaos(cf)
			pc = V(pc.X, math.max(pc.Y, piso), math.clamp(pc.Z, self.z - 1.6, self.z + 1.6))
			local u = math.clamp((t + SALTAR) / SALTAR, 0, 1)
			local de = V(x + lado * math.sin(math.min(theta, 0.4)) * 3 * self.escala, piso, self.z)
			pos = V(entre(de.X, pc.X, u ^ 1.1), math.max(piso, entre(piso, pc.Y, 1 - (1 - u) ^ 1.7)), entre(de.Z, pc.Z, u))
			if t == 0 then
				s.contato = pos
			end
		else
			-- cai, quica de leve, escorrega e levanta
			local y = s.contato.Y - 0.5 * GRAVIDADE * t * t
			if y <= piso and not s.caiu then
				s.caiu = t
				if deita > 0.3 and self.aoCair then
					task.spawn(self.aoCair, V(s.contato.X + lado * 1.5, self.chao, self.z))
				end
			end
			local quique = if s.caiu and t - s.caiu < 0.2 then 0.45 * deita * math.sin(math.pi * (t - s.caiu) / 0.2) else 0
			local onde = math.clamp(s.contato.X + lado * deita * 1.8 * (1 - math.exp(-4 * t)), self.centroX - 15, self.centroX + 15)
			pos = V(entre(onde, x, volta), if s.caiu then piso + quique else y, entre(s.contato.Z, self.z, volta))
			if volta >= 1 then
				self.salto = nil
			end
		end
		if s.toque and t < 0.55 then
			local nome = if s.toque.lado == 1 then "Right" else "Left"
			local dedo = self[nome.."Dedo"]
			local k = suave((t+0.35)/0.32) * (1-suave(t/0.48))
			local dir = CFrame.Angles(0,guinada,0):VectorToWorldSpace(V(s.toque.lado,0.42,0.23).Unit)
			local function mira(base, sx)
				if sx == s.toque.lado then return dir end
				return CFrame.Angles(0,guinada,0):VectorToWorldSpace(V(s.toque.lado*0.55,-0.12,0.55))
			end
			cf = self:montar(giro,ang,mira,k)
			-- A luva segue o pulso; o impulso do corpo alinha o dedo com a casca.
			local mao = dedo.mao
			local pulso = mao[nome.."WristRigAttachment"].CFrame
			local eixo = (-dir):Cross(CFrame.Angles(0,guinada,0).ZVector).Unit
			local orientacao = CFrame.fromMatrix((cf[mao]*pulso).Position,eixo,-dir)
			cf[mao] = cf[mao]:Lerp(orientacao*pulso:Inverse(),k)
			if t <= 0 then
				local encosta = s.toque.ponto - (cf[mao]*pontaDoDedo(dedo,0)).Position
				pos = pos:Lerp(encosta,suave((t+0.34)/0.34))
				pos = V(pos.X,math.max(pos.Y,self.chao-self:maisBaixo(cf)),pos.Z)
				if t == 0 then s.contato = pos end
			end
		elseif estica > 0.01 and t < 0.6 then
			local function mira(base, sx)
				return alvo + base.RightVector * sx * 0.75 * self.escala - (base.Position + pos)
			end
			cf = self:montar(giro, ang, mira, estica * ar * (1 - suave(t / 0.3)))
		end
	end
	self.xAntes2, self.xAntes, self.dtAntes = self.xAntes, pos.X, dt

	table.clear(self.partes)
	table.clear(self.cfs)
	for p, c in cf do
		cf[p] = c + pos
		table.insert(self.partes, p)
		table.insert(self.cfs, cf[p])
	end
	for _, e in self.extras do
		table.insert(self.partes, e.p)
		table.insert(self.cfs, cf[e.membro] * e.offset)
	end
	for _,d in self.dedos do
		local dobra = 0.12
		if s and s.toque and t < 0.55 then
			local flex = if d.i==2 then 0.85 elseif d.i<=3 then 0.38 else 0.12
			dobra = 0.12*(1-suave((t+0.2)/0.2)) + flex*suave(t/0.035)*(1-suave((t-0.045)/0.18))
		end
		local junta = cf[d.mao]*d.base*CFrame.Angles(dobra,0,0)
		table.insert(self.partes,d.falange)
		table.insert(self.cfs,junta*CFrame.new(0,-0.205*d.comp,0))
		table.insert(self.partes,d.ponta)
		table.insert(self.cfs,junta*CFrame.new(0,-0.445*d.comp,0))
	end
	workspace:BulkMoveTo(self.partes, self.cfs, Enum.BulkMoveMode.FireCFrameChanged)
	self.maos = self:meioDasMaos(cf)
end

return Goleiro
