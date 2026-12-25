-- Rede do gol com fisica, so no cliente. Cada pano e uma malha de nos presos por molas:
-- a bola empurra o pano, o pano estica, a onda corre pelos fios e a forca volta para a bola.
--   local rede = RedeViva.nova(modeloDoGol, chaoDoGol, pasta)   chaoDoGol = meio da linha, no chao
--   rede:receber(bola, posicao, velocidade, cor)                a bola passa a ser da rede
--   rede.ritmo = 0.3                                            camera lenta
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
		local a, b = s.casa[f.a] + s.d[f.a], s.casa[f.b] + s.d[f.b]
		local comp = (a - b).Magnitude
		if math.abs(comp - f.comp) > 0.12 then
			f.comp = comp
			f.p.Size = V(FIO, FIO, comp + 0.06)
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
function RedeViva:receber(modelo, pos, vel, cor)
	self.bola = { m = modelo, p = pos - self.base, v = vel, cf = modelo:GetPivot().Rotation, giro = V(-vel.Magnitude / RAIO * 0.5, 0, 0), fundura = 0 }
	self.cor, self.onda, self.bateu = cor, nil, false
	for _, s in self.panos do
		s.acordado = true
	end
end

function RedeViva:largar()
	self.bola = nil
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
		if fundura > 0 then
			for k = 1, #d do
				if not preso[k] then
					local q = casa[k] + d[k]
					local dif = q - b.p
					local lado = (dif - n * dif:Dot(n)).Magnitude
					local limite = frente + 0.35 - lado * PONTA -- por fora da casca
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
			b.v -= n * (fundura * FORCA * (if volta then 0.12 else 1) + vn * (if volta then 6 else ATRITO)) * dt
			b.v -= (b.v - n * b.v:Dot(n)) * 3.2 * dt -- os fios seguram para os lados
			b.fundura = math.max(b.fundura, fundura)
			b.tocou = true
		end
	end
	return energia
end

function RedeViva:quadro(dt)
	local ativo = self.bola ~= nil or self.onda ~= nil
	for _, s in self.panos do
		ativo = ativo or s.acordado
	end
	if not ativo then
		return
	end
	self.sobra = math.min(self.sobra + math.min(dt, 0.05) * self.ritmo, 0.05)
	local b = self.bola
	while self.sobra >= PASSO do
		self.sobra -= PASSO
		if b then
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
				local e = passoPano(s, b)
				if e < 0.02 and not b then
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
	end
	if b then
		b.m:PivotTo(CFrame.new(self.base + b.p) * b.cf)
	end
	-- a cor do chute corre pelos fios a partir da batida
	if self.onda then
		self.onda += dt * math.max(self.ritmo, 0.45) * 46
	end
	for _, s in self.panos do
		desenhar(self, s)
		if self.onda then
			for _, f in s.fios do
				local dist = (s.casa[f.a] - self.batida).Magnitude
				local atras = self.onda - dist
				local tinta = if atras < 0 then 0 else math.floor(math.clamp(1.15 - atras / 26, 0, 1) * 5 + 0.5)
				if tinta ~= f.tinta then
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
	for _, c in self.conexoes do
		c:Disconnect()
	end
	for _, p in self.escondidas do
		p.LocalTransparencyModifier = 0
	end
	self.modelo:Destroy()
end

return RedeViva
