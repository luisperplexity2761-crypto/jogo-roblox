-- Rede do gol com fisica, so no cliente. Cada pano e uma malha de nos presos por molas:
-- a bola empurra o pano, o pano estica, a onda corre pelos fios e a forca volta para a bola.
--   local rede = RedeViva.nova(modeloDoGol, chaoDoGol, pasta)   chaoDoGol = meio da linha, no chao
--   rede:receber(bola, posicao, velocidade, cor, furo)          a bola passa a ser da rede
--   rede.ritmo = 0.3                                            camera lenta
-- furo 0 = a rede segura; 1 = abre um rasgo e a bola sobe; 2 = rombo queimado e a bola dispara.
-- Com furo: rede.bateu -> rede.noLimite (esticada ao maximo, congela um instante) -> rede.furou.
-- quase = true (com furo 0): estica ate o limite, treme e segura no ultimo fio (rede.segurou).
-- O buraco fica ate rede:consertar() (ou ate o proximo receber).
local RunService = game:GetService("RunService")

local RedeViva = {}
RedeViva.__index = RedeViva

local V = Vector3.new
local LARGURA, ALTURA, FUNDO = 37, 15.3, 9
local RAIO = 1.7
local PASSO = 1 / 120
local MOLA, VOLTA, FREIO = 950, 26, 3 -- entre nos, de volta ao lugar, perda de energia
local FORCA, ATRITO = 125, 3.5 -- quanto o pano empurra e segura a bola
local PONTA = 0.55 -- inclinacao da "barraca" que a bola faz no pano
local GRAVIDADE = 70
local BRANCO = Color3.new(1, 1, 1)
local FIO = 0.13
local CIMA = V(0, 1, 0)
local rng = Random.new()
-- por tamanho do furo: quanto estica antes de romper, meia altura ou raio, quanto a beira abre,
-- pedacos que voam, e a saida da bola (graus, velocidade, aceleracao)
local RASGO = {
	{ limite = 4.4, forca = 62, atrito = 1.6, tamanho = 5, abre = 1.2, pedacos = 5, graus = 42, sai = 62, acel = 210 },
	{ limite = 6.2, forca = 40, atrito = 1.2, tamanho = 4.3, abre = 0.9, pedacos = 9, graus = 50, sai = 85, acel = 330 },
}
local PAUSA = 0.08 -- segundos congelada antes de romper
local QUASE = { limite = 6, forca = 50, atrito = 1.2, pausa = 0.16, cor = Color3.fromRGB(255, 85, 45) }
local RESERVA = 16 -- fios guardados para virar pontas soltas
local QUENTE = { -- do carvao ao branco de tao quente
	Color3.fromRGB(48, 40, 40), Color3.fromRGB(100, 32, 20), Color3.fromRGB(175, 48, 16), Color3.fromRGB(238, 92, 20),
	Color3.fromRGB(255, 145, 40), Color3.fromRGB(255, 205, 95), Color3.fromRGB(255, 245, 215),
}

local function fio(pai)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Transparency = Enum.Material.SmoothPlastic, BRANCO, 0.12
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = pai
	return p
end

-- pano retangular: canto + u * i + v * j; normal aponta para fora do gol
local function pano(rede, canto, u, v, ni, nj, normal, soltaEmbaixo)
	local s = { ni = ni, nj = nj, normal = normal, plano = canto:Dot(normal), casa = {}, d = {}, vel = {}, preso = {}, fios = {}, partes = {}, cfs = {}, acordado = false }
	s.eu, s.ev, s.celula = u.Unit, v.Unit, u.Magnitude / ni
	local w = ni + 1
	for j = 0, nj do
		for i = 0, ni do
			local k = j * w + i + 1
			s.casa[k] = canto + u * (i / ni) + v * (j / nj)
			s.d[k], s.vel[k] = Vector3.zero, Vector3.zero
			s.preso[k] = i == 0 or i == ni or j == 0 or (j == nj and not soltaEmbaixo)
		end
	end
	local function ligar(a, b)
		local p = fio(rede.modelo)
		local comp = (s.casa[a] - s.casa[b]).Magnitude
		p.Size = V(FIO, FIO, comp + 0.06)
		table.insert(s.fios, { a = a, b = b, comp = comp, p = p, tinta = 0 })
		table.insert(s.partes, p)
	end
	for j = 0, nj do
		for i = 0, ni do
			local k = j * w + i + 1
			if i < ni then
				ligar(k, k + 1)
			end
			if j < nj then
				ligar(k, k + w)
			end
		end
	end
	return s
end

local function desenhar(rede, s)
	local base = rede.base
	for n, f in s.fios do
		if f.corte then
			continue -- quem mexe neste e o rasgo
		end
		local a, b = s.casa[f.a] + s.d[f.a], s.casa[f.b] + s.d[f.b]
		local comp = (a - b).Magnitude
		if math.abs(comp - f.comp) > 0.12 then
			f.comp = comp
			local larg = if f.quente then FIO * 1.6 else FIO
			f.p.Size = V(larg, larg, comp + 0.06)
		end
		s.cfs[n] = CFrame.lookAt(base + (a + b) / 2, base + b)
	end
	workspace:BulkMoveTo(s.partes, s.cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

function RedeViva.nova(gol, chao, pai)
	local self = setmetatable({}, RedeViva)
	self.base, self.ritmo, self.sobra = chao, 1, 0
	self.modelo = Instance.new("Model")
	self.modelo.Name = "RedeViva"
	local h, m = 0.3, LARGURA / 2
	self.panos = {
		pano(self, V(-m, h + ALTURA, -FUNDO), V(LARGURA, 0, 0), V(0, -ALTURA, 0), 18, 7, V(0, 0, -1), true),
		pano(self, V(-m, h + ALTURA, -0.5), V(0, 0, 0.5 - FUNDO), V(0, -ALTURA, 0), 4, 7, V(-1, 0, 0), true),
		pano(self, V(m, h + ALTURA, -0.5), V(0, 0, 0.5 - FUNDO), V(0, -ALTURA, 0), 4, 7, V(1, 0, 0), true),
		pano(self, V(-m, h + ALTURA, -0.5), V(LARGURA, 0, 0), V(0, 0, 0.5 - FUNDO), 18, 4, V(0, 1, 0), false),
	}
	for _, s in self.panos do
		desenhar(self, s)
	end
	self.modelo.Parent = pai
	-- a rede parada do mapa some so para este jogador
	self.escondidas = {}
	local function esconder(p)
		if p.Name == "Rede" and p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
			table.insert(self.escondidas, p)
		end
	end
	for _, p in gol:GetChildren() do
		esconder(p)
	end
	self.conexoes = {
		gol.ChildAdded:Connect(esconder),
		RunService.PreRender:Connect(function(dt) self:quadro(dt) end),
	}
	return self
end

-- a bola entra: posicao e velocidade no mundo
function RedeViva:receber(modelo, pos, vel, cor, furo, quase)
	if self.furou then
		self:consertar()
	end
	self:apagarTrilha()
	furo = furo or 0
	self.bola = { m = modelo, p = pos - self.base, v = vel, cf = modelo:GetPivot().Rotation, giro = V(-vel.Magnitude / RAIO * 0.5, 0, 0), fundura = 0, forca = FORCA, atrito = ATRITO }
	self.cor, self.onda, self.bateu = cor, nil, false
	self.furo, self.furou, self.noLimite, self.pausa, self.velOnda = furo, false, false, nil, 46
	self.quase, self.segurou = quase == true and furo == 0, false
	if self.quase then
		self.bola.forca, self.bola.atrito, self.bola.contato = QUASE.forca, QUASE.atrito, 0
	end
	if furo > 0 then
		self.bola.forca, self.bola.atrito, self.bola.lado, self.bola.contato = RASGO[furo].forca, RASGO[furo].atrito, vel.X, 0
		self:preparar()
	end
	for _, s in self.panos do
		s.acordado = true
	end
end

function RedeViva:largar()
	self:apagarTrilha()
	self.bola = nil
end

function RedeViva:apagarTrilha()
	for _, p in self.trilha or {} do
		p:Destroy()
	end
	self.trilha = nil
end

-- cria antes da batida o que o rasgo usa, para nao engasgar na hora de romper
function RedeViva:preparar()
	if not self.reserva then
		self.reserva, self.cfsReserva = {}, {}
		for i = 1, RESERVA do
			local p = fio(self.modelo)
			p.Transparency, p.Position = 1, self.base
			self.reserva[i], self.cfsReserva[i] = p, p.CFrame
		end
	end
	if self.furo == 2 and not self.brasas then
		local p = fio(self.modelo)
		p.Transparency, p.Size, p.Position = 1, Vector3.one, self.base
		self.brasas = { p = p, e = {} }
		for i = 1, 6 do
			local a = Instance.new("Attachment")
			a.Parent = p
			for j = 1, 2 do
				local e = Instance.new("ParticleEmitter")
				e.Enabled, e.LightInfluence, e.LightEmission = false, 0, 0.8
				if j == 1 then -- fogo miudo na beira
					e.Texture, e.Brightness, e.Rate = "rbxasset://textures/particles/fire_main.dds", 3, 16
					e.Color = ColorSequence.new(QUENTE[6], QUENTE[4])
					e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.25, 0.5), NumberRange.new(1.5, 4), Vector2.new(25, 25)
					e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.4, 1.3), NumberSequenceKeypoint.new(1, 0.1) })
					e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-90, 90)
				else -- brasas que caem
					e.Texture, e.Brightness, e.Rate = "rbxasset://textures/particles/sparkles_main.dds", 5, 7
					e.Color = ColorSequence.new(QUENTE[6], QUENTE[3])
					e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.7, 1.6), NumberRange.new(2, 9), Vector2.new(80, 80)
					e.Acceleration, e.Drag = V(0, -9, 0), 1.5
					e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.34), NumberSequenceKeypoint.new(1, 0) })
				end
				e.EmissionDirection = Enum.NormalId.Top
				e.Parent = a
				table.insert(self.brasas.e, e)
			end
		end
		local luz = Instance.new("PointLight")
		luz.Color, luz.Range, luz.Brightness, luz.Shadows, luz.Enabled = QUENTE[5], 18, 0, false, false
		luz.Parent = p
		self.brasas.luz = luz
	end
	local bola = self.bola and self.bola.m
	local casca = bola and (bola.PrimaryPart or bola:FindFirstChildWhichIsA("BasePart", true))
	if casca and not self.trilha then
		self.trilha = {}
		for i, q in { { 1.5, 0.42, self.cor, 2.5, 0.3 }, { 0.6, 0.26, BRANCO, 4, 0.05 } } do
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Position, b.Position = V(q[1], 0, 0), V(-q[1], 0, 0)
			a.Parent, b.Parent = casca, casca
			local t = Instance.new("Trail")
			t.Attachment0, t.Attachment1, t.Lifetime, t.FaceCamera, t.Enabled = a, b, q[2], true, false
			t.Color = ColorSequence.new(q[3], if self.furo == 2 then QUENTE[4] else self.cor)
			t.LightEmission, t.LightInfluence, t.Brightness = 0.6, 0, q[4]
			t.Transparency, t.WidthScale = NumberSequence.new(q[5], 1), NumberSequence.new(1, 0)
			t.Parent = casca
			table.insert(self.trilha, a)
			table.insert(self.trilha, b)
			table.insert(self.trilha, t)
		end
	end
end

-- os fios em volta da bola arrebentam. A malha parte de verdade: fio cortado nao puxa mais
-- ninguem, o que sobrou vira ponta pendurada (corda de dois gomos) e pedaco voando.
function RedeViva:romper()
	local b, furo = self.bola, self.furo or 0
	if self.furou or not b or furo < 1 then
		return
	end
	local q = RASGO[furo]
	local s = b.pano or self.panos[1]
	local n, casa, d, vel, preso, eu, ev = s.normal, s.casa, s.d, s.vel, s.preso, s.eu, s.ev
	local centro = b.p - n * (b.p:Dot(n) - s.plano)
	local r = { cordas = {}, pedacos = {}, quentes = {}, mexidos = {}, fora = {}, va = {}, vb = {}, acel = table.create(#casa, Vector3.zero), tempo = 0, sim = 0 }
	local X, Y, sumiu, grau = {}, {}, {}, {}
	for k, c in casa do
		X[k], Y[k], grau[k] = (c - centro):Dot(eu), (c - centro):Dot(ev), 0
	end
	-- 1) quais fios arrebentam
	local meio, f1, f2 = 0, rng:NextNumber(0, 6), rng:NextNumber(0, 6)
	local function raio(k)
		local a = math.atan2(Y[k], X[k])
		return q.tamanho * (1 + 0.15 * math.sin(3 * a + f1) + 0.1 * math.sin(5 * a + f2))
	end
	if furo == 1 then -- rasgo em pe, na coluna onde a bola bateu
		meio = X[1] + (math.clamp(math.floor(-X[1] / s.celula), 1, s.ni - 2) + 0.5) * s.celula
		for _, f in s.fios do
			local xa, xb, y = X[f.a] - meio, X[f.b] - meio, math.abs(Y[f.a] + Y[f.b]) / 2
			if xa * xb < 0 then
				f.corte = y < q.tamanho * rng:NextNumber(0.85, 1.1)
			elseif math.abs(xa) < s.celula * 0.6 and math.abs(xa - xb) < 0.1 and y < 2.6 then
				f.corte = rng:NextNumber() < 0.3
			end
		end
	else -- rombo torto; fora dele alguns fios tambem racham
		for k in casa do
			if not preso[k] and V(X[k], Y[k], 0).Magnitude < raio(k) then
				sumiu[k] = true
			end
		end
		for _, f in s.fios do
			local perto = V(X[f.a], Y[f.a], 0).Magnitude < q.tamanho + 2.6
			f.corte = sumiu[f.a] or sumiu[f.b] or (perto and rng:NextNumber() < 0.16) or nil
		end
	end
	-- no que ficou preso por um fio so cai junto
	for _ = 1, 2 do
		for k in grau do
			grau[k] = 0
		end
		for _, f in s.fios do
			if not f.corte then
				grau[f.a] += 1
				grau[f.b] += 1
			end
		end
		for _, f in s.fios do
			for _, k in { f.a, f.b } do
				if not f.corte and not preso[k] and grau[k] <= 1 then
					sumiu[k], f.corte = true, true
				end
			end
		end
	end
	for k in casa do
		if grau[k] == 0 and not preso[k] then
			sumiu[k] = true
		end
	end
	-- 2) pontas e pecas livres
	local pontas, pecas = {}, {}
	for i, f in s.fios do
		if f.corte then
			table.insert(pecas, { p = f.p, i = i, f = f })
			for _, l in { { f.a, f.b }, { f.b, f.a } } do
				if not sumiu[l[1] ] then
					table.insert(pontas, { k = l[1], para = casa[l[2] ] + d[l[2] ], comp = (s.casa[f.a] - s.casa[f.b]).Magnitude })
				end
			end
		else
			f.corte = nil
			table.insert(r.va, f.a)
			table.insert(r.vb, f.b)
			if furo == 2 then
				local longe = math.min(V(X[f.a], Y[f.a], 0).Magnitude - raio(f.a), V(X[f.b], Y[f.b], 0).Magnitude - raio(f.b))
				if longe < 1.9 then
					f.quente, f.comp = true, 0
					table.insert(r.quentes, { p = f.p, h = rng:NextNumber(0.55, 1) * (1.15 - math.max(longe, 0) * 0.25), nivel = -1 })
				end
			end
		end
	end
	for i, p in self.reserva do
		table.insert(pecas, { p = p, r = i })
	end
	local function usar(comp)
		local e = table.remove(pecas)
		e.p.Size, e.p.Transparency = V(FIO * 1.35, FIO * 1.35, comp + 0.05), 0
		if furo == 2 then
			if e.f then
				e.f.quente = true
			end
			table.insert(r.quentes, { p = e.p, h = rng:NextNumber(0.7, 1.15), nivel = -1 })
		end
		return e
	end
	local function radial(k)
		local v = eu * X[k] + ev * Y[k]
		return v / math.max(v.Magnitude, 0.1)
	end
	for _ = 1, q.pedacos do
		if #pecas > 0 then
			local comp = rng:NextNumber(0.5, 1.4)
			table.insert(r.pedacos, {
				e = usar(comp), p = b.p + rng:NextUnitVector() * 1.8, rot = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0),
				v = n * rng:NextNumber(14, 58) + rng:NextUnitVector() * 26 + CIMA * rng:NextNumber(4, 28), giro = rng:NextUnitVector() * rng:NextNumber(8, 24),
			})
		end
	end
	for _, l in pontas do
		if #pecas > 0 then
			local a = casa[l.k] + d[l.k]
			local c1, c2 = l.comp * rng:NextNumber(0.35, 0.75), l.comp * rng:NextNumber(0.3, 0.8)
			local rumo = l.para - a
			rumo = if rumo.Magnitude > 0.05 then rumo.Unit else n
			local chicote = (radial(l.k) * rng:NextNumber(18, 46) + n * rng:NextNumber(10, 55) + rng:NextUnitVector() * 14) * PASSO
			local p1, p2 = a + rumo * c1, a + rumo * (c1 + c2)
			table.insert(r.cordas, { k = l.k, c1 = c1, c2 = c2, p1 = p1, p2 = p2, q1 = p1 - chicote, q2 = p2 - chicote * 1.8, e1 = usar(c1) })
		end
	end
	for _, c in r.cordas do
		if #pecas > 0 then
			c.e2 = usar(c.c2)
		end
	end
	for _, e in pecas do
		e.p.Transparency = 1
	end
	-- 3) sem os fios do meio, a beira do buraco abre: muda o lugar de descanso dos nos
	for k, c in casa do
		if sumiu[k] then
			table.insert(r.fora, k)
			preso[k], d[k], vel[k] = true, Vector3.zero, Vector3.zero
		elseif not preso[k] then
			local dist = V(X[k], Y[k], 0).Magnitude
			local desl
			if furo == 1 then
				local x = X[k] - meio
				local y = math.min(math.abs(Y[k]) / q.tamanho, 1)
				desl = eu * ((if x > 0 then q.abre else -q.abre) - meio) * math.sqrt(1 - y * y) * math.exp(-math.max(math.abs(x) - s.celula / 2, 0) / 2.6)
			else
				desl = radial(k) * q.abre * math.exp(-math.max(dist - raio(k), 0) / 2.4)
			end
			if desl.Magnitude > 0.02 then
				r.mexidos[k] = c
				casa[k] = c + desl
				d[k] -= desl
			end
			vel[k] += radial(k) * 26 * math.exp(-dist / 5)
		end
	end
	-- 4) a bola sai rasgando para cima
	local frente = if math.abs(n.Y) > 0.5 then V(0, 0, -1) else n
	frente = (frente + V(math.clamp((b.lado or 0) / 160, -0.3, 0.3), 0, 0)).Unit
	b.livre, b.dir = true, frente * math.cos(math.rad(q.graus)) + CIMA * math.sin(math.rad(q.graus))
	b.v, b.acel, b.giro = b.dir * q.sai, q.acel, V(-34, 9, 0)
	for _, t in self.trilha or {} do
		if t:IsA("Trail") then
			t.Enabled = true
		end
	end
	if furo == 2 then
		local z = self.brasas
		z.p.Position = self.base + centro + n * 1.5
		for i, e in z.e do
			local a = e.Parent
			if i % 2 == 1 and #pontas > 0 then
				local k = pontas[(i - 1) * #pontas // #z.e + 1].k
				a.Position = casa[k] - centro - n * 1.5
			end
			e.Enabled = true
			e:Emit(if i % 2 == 1 then 3 else 7)
		end
		z.luz.Enabled = true
	end
	self.rasgo, s.rasgado = r, r
	r.pano = s
	self.furou, self.pausa = true, nil
	self.onda, self.velOnda, self.batida = 0, 88, centro
end

-- costura tudo de volta para o proximo chute (nao cria nem destroi peca)
function RedeViva:consertar()
	local r = self.rasgo
	self.furou, self.noLimite, self.pausa = false, false, nil
	if not r then
		return
	end
	local s = r.pano
	self.rasgo, s.rasgado = nil, nil
	for k, c in r.mexidos do
		s.casa[k] = c
	end
	for _, k in r.fora do
		s.preso[k] = false
	end
	for k in s.d do
		s.d[k], s.vel[k] = Vector3.zero, Vector3.zero
	end
	for _, f in s.fios do
		if f.corte or f.quente then
			f.corte, f.quente, f.comp, f.tinta = nil, nil, 0, 0
			f.p.Transparency, f.p.Material, f.p.Color = 0.12, Enum.Material.SmoothPlastic, BRANCO
		end
	end
	for _, p in self.reserva do
		p.Transparency, p.Material, p.Color = 1, Enum.Material.SmoothPlastic, BRANCO
	end
	if self.brasas then
		for _, e in self.brasas.e do
			e.Enabled = false
			e:Clear()
		end
		self.brasas.luz.Enabled = false
	end
	desenhar(self, s)
end

-- pano rasgado: so os fios inteiros puxam
local function passoRasgado(s, r)
	local d, vel, preso, ac, vb = s.d, s.vel, s.preso, r.acel, r.vb
	local dt, energia = PASSO, 0
	for k = 1, #d do
		ac[k] = Vector3.zero
	end
	for i, a in r.va do
		local z = vb[i]
		local dif = d[z] - d[a]
		ac[a] += dif
		ac[z] -= dif
	end
	for k = 1, #d do
		if not preso[k] then
			local v = (vel[k] + (ac[k] * MOLA - d[k] * VOLTA) * dt) * (1 - (FREIO + 1.5) * dt)
			local p = d[k] + v * dt
			vel[k], d[k] = v, p
			energia = math.max(energia, v:Dot(v) + p:Dot(p) * 4)
		end
	end
	return energia
end

-- pontas soltas (corda de dois gomos) e pedacos que voaram
local function passoPontas(s, r)
	local casa, d = s.casa, s.d
	local cai = V(0, -GRAVIDADE * PASSO * PASSO, 0)
	for _, c in r.cordas do
		local a, p1, p2 = casa[c.k] + d[c.k], c.p1, c.p2
		local n1, n2 = p1 + (p1 - c.q1) * 0.983 + cai, p2 + (p2 - c.q2) * 0.983 + cai
		c.q1, c.q2 = p1, p2
		local dif = n2 - n1
		local comp = math.max(dif.Magnitude, 0.01)
		n1 += dif * ((comp - c.c2) / comp * 0.5)
		dif = n1 - a
		n1 = a + dif * (c.c1 / math.max(dif.Magnitude, 0.01))
		dif = n2 - n1
		c.p1, c.p2 = n1, n1 + dif * (c.c2 / math.max(dif.Magnitude, 0.01))
	end
	for _, z in r.pedacos do
		if not z.parou then
			z.v = z.v * (1 - 1.6 * PASSO) + V(0, -GRAVIDADE * 0.7 * PASSO, 0)
			z.p += z.v * PASSO
			if z.p.Y < 0.55 then
				z.p, z.parou = V(z.p.X, 0.55, z.p.Z), true
			end
		end
	end
end

local function desenharRasgo(rede, s, r, dt)
	local base, casa, d, reserva = rede.base, s.casa, s.d, rede.cfsReserva
	local function por(e, cf)
		if e.r then
			reserva[e.r] = cf
		else
			s.cfs[e.i] = cf
		end
	end
	for _, c in r.cordas do
		local a = casa[c.k] + d[c.k]
		por(c.e1, CFrame.lookAt(base + (a + c.p1) / 2, base + c.p1))
		if c.e2 then
			por(c.e2, CFrame.lookAt(base + (c.p1 + c.p2) / 2, base + c.p2))
		end
	end
	for _, z in r.pedacos do
		if not z.parou then
			local g = z.giro * dt
			z.rot *= CFrame.fromEulerAnglesXYZ(g.X, g.Y, g.Z)
		end
		por(z.e, z.rot + base + z.p)
	end
	workspace:BulkMoveTo(rede.reserva, reserva, Enum.BulkMoveMode.FireCFrameChanged)
end

-- a beira queimada esfria: branco, laranja, vermelho, carvao
local function esfriar(rede, r, dt)
	r.tempo += dt
	for _, z in r.quentes do
		local nivel = math.floor(math.clamp(z.h - r.tempo / 3.4, 0, 1) * 6 + 0.5)
		if nivel ~= z.nivel then
			z.nivel = nivel
			z.p.Color = QUENTE[nivel + 1]
			z.p.Material = if nivel >= 2 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
	if rede.brasas and rede.furo == 2 then
		rede.brasas.luz.Brightness = math.max(5 - r.tempo * 1.6, 0) + 0.4
		if r.tempo > 2.2 and not r.semFogo then
			r.semFogo = true
			for i, e in rede.brasas.e do
				e.Enabled = i % 2 == 0
			end
		end
		if r.tempo > 6 then
			for _, e in rede.brasas.e do
				e.Enabled = false
			end
		end
	end
end

local function passoPano(s, b)
	local w, d, vel, casa, preso = s.ni + 1, s.d, s.vel, s.casa, s.preso
	local dt, energia = PASSO, 0
	for j = 0, s.nj do
		for i = 0, s.ni do
			local k = j * w + i + 1
			if not preso[k] then
				local eu = d[k]
				local soma = d[k - 1] + d[k + 1] + d[k - w] - eu * 3
				if j < s.nj then
					soma += d[k + w] - eu
				end
				vel[k] = (vel[k] + (soma * MOLA - eu * VOLTA) * dt) * (1 - FREIO * dt)
			end
		end
	end
	for k = 1, #d do
		if not preso[k] then
			d[k] += vel[k] * dt
			energia = math.max(energia, vel[k]:Dot(vel[k]) + d[k]:Dot(d[k]) * 4)
		end
	end
	if b then
		local n = s.normal
		local frente = b.p:Dot(n) + RAIO
		local fundura = frente - s.plano
		local folga = if b.contato then 0.85 else 0.35 -- muito esticada, o fio precisa dar a volta na bola
		if fundura > 0 then
			for k = 1, #d do
				if not preso[k] then
					local q = casa[k] + d[k]
					local dif = q - b.p
					local lado = (dif - n * dif:Dot(n)).Magnitude
					local limite = frente + folga - lado * PONTA -- por fora da casca
					local falta = limite - q:Dot(n)
					if falta > 0 and limite > s.plano then
						d[k] += n * falta
						local vn = vel[k]:Dot(n)
						local vb = math.max(b.v:Dot(n), 0)
						if vn < vb then
							vel[k] += n * (vb - vn)
						end
					end
				end
			end
			local vn = b.v:Dot(n)
			-- na ida a rede freia; na volta ela esta frouxa e quase nao empurra
			local volta = vn < 0
			b.v -= n * (fundura * b.forca * (if volta then 0.12 else 1) + vn * (if volta then 6 else b.atrito)) * dt
			b.v -= (b.v - n * b.v:Dot(n)) * 3.2 * dt -- os fios seguram para os lados
			if fundura > b.fundura then
				b.fundura, b.pano = fundura, s
			end
			b.tocou = true
		end
	end
	return energia
end

function RedeViva:quadro(dt)
	local r = self.rasgo
	local ativo = self.bola ~= nil or self.onda ~= nil or (r ~= nil and (r.sim < 6 or r.tempo < 6.2))
	for _, s in self.panos do
		ativo = ativo or s.acordado
	end
	if not ativo then
		return
	end
	local b = self.bola
	if self.pausa and b then -- esticada no limite: o mundo prende a respiracao
		self.pausa -= if self.ritmo > 0 then dt else 0
		if self.pausa <= 0 and self.quase then -- segurou por um fio: a rede vence e devolve a bola
			self.pausa, self.segurou = nil, true
			b.contato, b.forca, b.atrito = nil, FORCA, ATRITO
			b.v = -b.pano.normal * 9
			self.cor, self.onda, self.velOnda, self.batida = QUASE.cor, 0, 88, b.p
		elseif self.pausa <= 0 then
			self:romper()
			r = self.rasgo
		end
	else
		self.sobra = math.min(self.sobra + math.min(dt, 0.05) * self.ritmo, 0.05)
	end
	while self.sobra >= PASSO and not self.pausa do
		self.sobra -= PASSO
		if b and b.livre then
			b.v += b.dir * (b.acel * PASSO)
			b.p += b.v * PASSO
			b.cf = CFrame.fromEulerAnglesXYZ(b.giro.X * PASSO, b.giro.Y * PASSO, 0) * b.cf
		elseif b then
			b.fundura, b.tocou = 0, false
			b.v -= V(0, GRAVIDADE * PASSO, 0)
			b.p += b.v * PASSO
			local piso = 0.45 + 1.75
			if b.p.Y < piso then
				b.p = V(b.p.X, piso, b.p.Z)
				if b.v.Y < -8 then
					self.quicou = -b.v.Y
				end
				b.v = V(b.v.X * 0.985, if b.v.Y < -5 then -b.v.Y * 0.5 else 0, b.v.Z * 0.985)
				b.giro = b.giro:Lerp(V(b.v.Z / RAIO, 0, -b.v.X / RAIO), 0.12)
			end
			b.cf = CFrame.fromEulerAnglesXYZ(b.giro.X * PASSO, b.giro.Y * PASSO, b.giro.Z * PASSO) * b.cf
		end
		for _, s in self.panos do
			if s.acordado then
				local preso = b and not b.livre
				local e = if s.rasgado then passoRasgado(s, s.rasgado) else passoPano(s, if preso then b else nil)
				if e < 0.02 and not preso then
					s.acordado = false
					for k = 1, #s.d do
						s.d[k], s.vel[k] = Vector3.zero, Vector3.zero
					end
				end
			end
		end
		if b and b.tocou and not self.bateu then
			self.bateu, self.onda, self.batida = true, 0, b.p
		end
		if b and b.contato and b.tocou and not self.furou then
			b.contato += PASSO
			local q = if self.quase then QUASE else RASGO[self.furo]
			if b.fundura >= q.limite or b.contato > 0.2 or b.v:Dot(b.pano.normal) < 8 then
				self.noLimite, self.pausa = true, q.pausa or PAUSA
			end
		end
		if r and r.sim < 6 then
			r.sim += PASSO
			passoPontas(r.pano, r)
		end
	end
	if b then
		local treme = if self.pausa then rng:NextUnitVector() * 0.09 else Vector3.zero
		b.m:PivotTo(CFrame.new(self.base + b.p + treme) * b.cf)
	end
	if r then
		if r.sim < 6 then
			desenharRasgo(self, r.pano, r, dt * self.ritmo)
		end
		esfriar(self, r, dt * math.max(self.ritmo, 0.3))
	end
	-- a cor do chute corre pelos fios a partir da batida
	if self.onda then
		self.onda += dt * math.max(self.ritmo, 0.45) * (self.velOnda or 46)
	end
	for _, s in self.panos do
		desenhar(self, s)
		if self.onda then
			for _, f in s.fios do
				local dist = (s.casa[f.a] - self.batida).Magnitude
				local atras = self.onda - dist
				local tinta = if atras < 0 then 0 else math.floor(math.clamp(1.15 - atras / 26, 0, 1) * 5 + 0.5)
				if tinta ~= f.tinta and not f.quente then
					f.tinta = tinta
					f.p.Color = BRANCO:Lerp(self.cor, tinta / 5)
				end
			end
		end
	end
	if self.onda and self.onda > 80 then
		self.onda = nil
	end
end

function RedeViva:destruir()
	self:apagarTrilha()
	for _, c in self.conexoes do
		c:Disconnect()
	end
	for _, p in self.escondidas do
		p.LocalTransparencyModifier = 0
	end
	self.modelo:Destroy()
end

return RedeViva
