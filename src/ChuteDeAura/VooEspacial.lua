-- O voo usa a trajetória calculada pelo servidor. A bola de cena e o cenário
-- se movem em torno da câmera para não perder precisão em grandes altitudes.
local Z = require(script.Parent.ZonasVoo)
local Ambiente = require(script.Parent.AmbienteVoo)
local Meteoro = require(script.Parent.MeteoroVoo)
local Players = game:GetService("Players")
local Config = require(script.Parent.Config)
local Efeitos = require(script.Parent.Efeitos)
local AberturaOvo = require(script.Parent.AberturaOvo)

local VooEspacial = {}
VooEspacial.__index = VooEspacial

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local BRANCO, PRETO, ROXO = Color3.new(1, 1, 1), Color3.new(), rgb(165, 80, 255)
local CENTRO, ALTO_BOLA = Z.Centro, Z.BolaY
local DIST, FOV = 18, Z.FovMin
local FUNDO_Z = -170
local CONGELA, BATE = Z.Pausa*0.68, 0.14
local MEIA = math.tan(math.rad((Z.FovMin+Z.FovMax)/4))
local rng = Random.new()

local function suave(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- metade da altura da tela na profundidade z
local function meiaAltura(z)
	return (DIST - z) * MEIA
end

local function peca(nome, tamanho, cor, material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = nome, tamanho, cor, material or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end

local function quadroGui(pai, pos, tamanho, cor, transp)
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), pos, tamanho
	f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = cor, transp or 0, 0
	f.Parent = pai
	return f
end

local function degrade(pai, rot, transp)
	local g = Instance.new("UIGradient")
	g.Rotation, g.Transparency = rot, transp
	g.Parent = pai
	return g
end

local function telaNaPeca(p, face, largura, altura)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.CanvasSize = face, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(largura, altura)
	g.LightInfluence, g.Brightness, g.ClipsDescendants = 0, 1, true
	g.Parent = p
	return g
end

-- ENFEITES -----------------------------------------------------------
-- arte pronta da pasta ArteEspaco, no tamanho pedido
local function arte(nome, escala, cor)
	local pasta = script.Parent:FindFirstChild("ArteEspaco")
	local original = pasta and pasta:FindFirstChild(nome)
	if not original then
		return peca(nome, V(6, 6, 6) * escala, cor or BRANCO)
	end
	local p = original:Clone()
	p.Size *= escala
	if cor then
		p.UsePartColor, p.Color = true, cor
	end
	return p
end

local function anelNeon(raio, grossura, cor, transp)
	local p = arte("Anel", 1, cor)
	p.Size = V(raio * 2, grossura, raio * 2)
	p.Material, p.Transparency = Enum.Material.Neon, transp
	return p
end

local function galaxia(tamanho, cor1, cor2)
	local p = peca("Galaxia", V(tamanho, tamanho, 0.2), PRETO)
	p.Transparency = 1
	local g = telaNaPeca(p, Enum.NormalId.Back, 600, 600)
	local function ponto(x, y, s, cor, transp, redondo)
		local f = quadroGui(g, UDim2.fromScale(x, y), UDim2.fromScale(s, s), cor, transp)
		if redondo then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = f
		else
			f.Rotation = rng:NextInteger(0, 90)
		end
	end
	for i, s in { 0.62, 0.46, 0.32 } do
		ponto(0.5, 0.5, s, cor1, 0.93 - i * 0.03, true)
	end
	for braco = 0, 1 do
		for i = 1, 26 do
			local k = i / 26
			local a = braco * math.pi + k * 5.2
			local r = 0.05 + 0.38 * k
			local x, y = 0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r
			if i % 2 == 0 then
				ponto(x, y, 0.17 - 0.07 * k, cor1:Lerp(cor2, k), 0.72 + 0.1 * k, true)
			end
			ponto(x + rng:NextNumber(-0.03, 0.03), y + rng:NextNumber(-0.03, 0.03), rng:NextNumber(0.012, 0.03), cor2:Lerp(BRANCO, rng:NextNumber(0.2, 0.9)), 0.05)
		end
	end
	ponto(0.5, 0.5, 0.2, cor1:Lerp(BRANCO, 0.45), 0.45, true)
	ponto(0.5, 0.5, 0.11, rgb(255, 240, 215), 0.05, true)
	return p
end

-- x: -1 a 1 (borda a borda); z: profundidade; lugar: em que parte da zona cruza o meio da tela
function VooEspacial:enfeite(zona, lugar, x, z, partes, o)
	o = o or {}
	local e = {
		p = partes, o = o.encaixes, x = x * meiaAltura(z) * self.aspecto, z = z, u0 = zona - 1 + lugar, roda = o.roda,
		base = o.base or CFrame.identity, gira = o.gira or 0, balanca = o.balanca or 0, afasta = o.afasta or 0, fase = o.fase or rng:NextNumber(0, 6), raio = 0, dentro = false,
	}
	for _, p in partes do
		e.raio = math.max(e.raio, p.Size.Magnitude * 0.4)
	end
	-- w: quantas zonas leva do meio ate a borda da tela
	e.w = if o.heroi then 0.54 else math.clamp(0.24*(DIST-z)/55,0.11,0.46)
	table.insert(self.enfeites, e)
	return e
end

-- Cada cenário escolhe peças da biblioteca do jogo. Os detalhes visíveis são
-- movidos em lote, com deslocamento maior para o que passa perto da câmera.
local function ilha(s,i,lugar,x,z,tam)
	local partes, encaixes = {}, {}
	local function bloco(nome, dim, pos, cor, forma, mat, rot)
		local p = peca(nome, dim*tam, cor, mat)
		p.Shape = forma or Enum.PartType.Block
		table.insert(partes,p)
		table.insert(encaixes, CF(pos*tam)*(rot or CFrame.identity))
	end
	local redondo = Enum.PartType.Ball
	bloco("Rocha",V(23,10,16),V(0,-3,0),rgb(123,83,70),redondo,Enum.Material.Slate)
	bloco("Ponta",V(13,10,10),V(-1,-7,0),rgb(92,73,88),redondo,Enum.Material.Slate)
	bloco("Relva",V(25,4,18),V(0,0,0),rgb(101,216,94),redondo,Enum.Material.Grass)
	bloco("Cascata",V(2.1,11,0.55),V(2,-4.9,8.1),rgb(81,217,255),nil,Enum.Material.Neon,A(-0.14,0,0))
	for j=-1,1,2 do
		local h = if j<0 then 6 else 4
		bloco("Tronco",V(1,h,1),V(j*5,h/2,1),rgb(118,66,48))
		bloco("Copa",V(h+1,h+3,h+1),V(j*5,h+1,1),if j<0 then rgb(41,167,92) else rgb(127,211,53),redondo)
	end
	s:enfeite(i,lugar,x,z,partes,{encaixes=encaixes, heroi=true, base=A(0.19,-0.18,0),balanca=0.035})
end

local MONTAR = {}
function MONTAR.ilhas(s,i)
	ilha(s,i,0.25,-0.58,-37,1.34)
	ilha(s,i,0.78,0.65,-67,2.15)
	s:enfeite(i,0.52,0.47,-21,{arte("Balao",1.1)},{balanca=0.1})
	s:enfeite(i,0.91,-0.7,-20,{arte("Nuvem",1.8)})
	return {"Nuvem","Nuvem","Passaro"}, {0.9,1.7}
end
function MONTAR.estratosfera(s,i)
	s:enfeite(i,0.24,0.56,-58,{arte("Aviao",2.3)},{heroi=true, base=A(0.23,-0.4,0.12)})
	s:enfeite(i,0.67,-0.56,-38,{arte("Foguete",1.6)},{heroi=true, gira=1,base=A(0,0,-0.22)})
	s:enfeite(i,0.1,-0.64,-84,{arte("Nuvem",4)})
	return {"Nuvem"}, {0.65,1.23}
end
function MONTAR.orbita(s,i)
	s:enfeite(i,0.28,-0.55,-85,{arte("Terra",4.1)},{heroi=true,gira=0.3,base=A(0.3,0,0.35),afasta=46})
	s:enfeite(i,0.55,0.61,-40,{arte("Satelite",1.65)},{heroi=true,balanca=0.15,base=A(0.25,0.55,0.42)})
	s:enfeite(i,0.85,-0.44,-26,{arte("Astronauta",1.1)},{balanca=0.55,base=A(0.2,-0.5,-0.33)})
	return {"Asteroide","Satelite"}, {0.32,0.57}
end
function MONTAR.rochas(s,i)
	s:enfeite(i,0.15,0.65,-65,{arte("Lua",2.4)},{heroi=true,gira=0.28})
	for j=1,9 do
		local lado = if j%2==0 then 1 else -1
		local escala = rng:NextNumber(0.35,0.95)
		local rocha = arte("Asteroide",escala,rgb(154,104,85))
		local cauda = peca("Meteoro",V(0.55,12,0.54)*escala,rgb(255,146,68),Enum.Material.Neon)
		cauda.Shape, cauda.Transparency = Enum.PartType.Ball,0.2
		s:enfeite(i,(j-1)/9,lado*rng:NextNumber(0.36,0.92),rng:NextNumber(-21,1),
			{rocha,cauda},{encaixes={CFrame.identity,CF(0,6*escala,0)},base=A(0,0,lado*0.24)})
	end
	return {"Asteroide"}, {0.6,1.7}, rgb(183,127,104)
end
function MONTAR.nebulosa(s,i)
	s:enfeite(i,0.38,-0.46,-137,{galaxia(164,rgb(233,77,248),rgb(41,242,255))},{heroi=true,roda=true,base=A(-0.45,0.26,0),gira=0.55})
	s:enfeite(i,0.62,0.6,-82,{arte("Saturno",2.3,rgb(68,227,240)),arte("Anel",3.9,rgb(254,127,222)),arte("AnelPedras",4.5)},{heroi=true,gira=0.4,base=A(0.55,0,0.42)})
	return {"Asteroide"}, {0.35,0.76},rgb(218,91,248)
end
function MONTAR.vazio(s,i)
	-- As órbitas de luz ficam sempre no fundo e são recicladas a cada passagem.
	s.espirais = {}
	for j=1,9 do
		local p = anelNeon(14+j*7,0.65,if j%2==0 then rgb(130,81,255) else rgb(66,240,255),0.35)
		table.insert(s.espirais,p)
	end
	for j=0,math.floor(math.min(s.uFim-i+1,if Z.Zonas[i+1] then 0 else math.huge)) do
		local lado = if j%2==0 then 1 else -1
		local disco = A(0.48,0,-0.36*lado)
		local miolo = peca("Horizonte",Vector3.one*36,PRETO,Enum.Material.Neon)
		miolo.Shape = Enum.PartType.Ball
		s:enfeite(i,j+0.36,0.58*lado,-95,{miolo,anelNeon(21,1,rgb(250,189,255),0),anelNeon(32,1.8,rgb(248,82,207),0.1),anelNeon(42,0.8,rgb(73,226,254),0.15)},
			{heroi=true,encaixes={CFrame.identity,A(math.pi/2,0,0),disco,disco}}).giraDentro=1
		s:enfeite(i,j+0.72,-0.65*lado,-57,{arte(if j%2==0 then "Castelo" else "Marte",1.6)},{heroi=true,gira=0.38})
	end
	return {"Asteroide"}, {0.23,0.57},rgb(129,84,254)
end

function VooEspacial:montarZona(i)
	local nomes, escalas, cor = (MONTAR[Z.Zonas[i].arte] or MONTAR.orbita)(self,i)
	local n = math.clamp(math.ceil(7 / self.ritmo), 2, 7)
	for k = 1, n do
		local nome = nomes[(k - 1) % #nomes + 1]
		local z = rng:NextNumber(-95, -18)
		local lado = if (k + i) % 2 == 0 then 1 else -1
		local tinta = if nome == "Coroa" then nil elseif nome == "Saturno" then Color3.fromHSV(rng:NextNumber(), 0.55, 1) else cor
		self:enfeite(i, (k - rng:NextNumber(0.1, 0.9)) / n, lado * rng:NextNumber(0.25, 1), z, { arte(nome, rng:NextNumber(escalas[1], escalas[2]) * (0.6 + (DIST - z) / 90), tinta) }, {
			gira = if nome == "Nuvem" or nome == "Passaro" then 0 else rng:NextNumber(-1.6, 1.6), balanca = 0.12,
			base = if nome == "Passaro" then A(0, rng:NextNumber(0.6, 1.2) * -lado, 0) elseif nome == "Nuvem" then A(0, rng:NextNumber(-0.4, 0.4), 0) else A(rng:NextNumber(-0.4, 0.6), 0, rng:NextNumber(-0.5, 0.5)),
		})
	end
end

function VooEspacial:moverEnfeites(u, tv)
	local ps, cs = self.listaP, self.listaC
	table.clear(ps)
	table.clear(cs)
	for _, e in self.enfeites do
		local yn = (e.u0 - u) / e.w
		local z = e.z - e.afasta * math.clamp((1 - yn) / 2, 0, 1)
		local meia = meiaAltura(z)
		local dentro = math.abs(yn) * meia < meia * 1.55 + e.raio
		if dentro ~= e.dentro then
			e.dentro = dentro
			for _, p in e.p do
				p.Parent = if dentro then self.tunel else nil
			end
		end
		if dentro then
			local s = e.balanca * math.sin(tv * 2.2 + e.fase)
			local cf = CF(CENTRO + V(e.x, yn * meia, z)) * e.base
			cf *= if e.roda then A(0, 0, tv * e.gira) else A(s * 0.6, e.gira * tv + e.fase * (if e.gira ~= 0 then 1 else 0), s)
			for i, p in e.p do
				table.insert(ps, p)
				local c = if e.o then cf * e.o[i] else cf
				table.insert(cs, if e.giraDentro and i > 2 then c * A(0, tv * e.giraDentro, 0) else c)
			end
		end
	end
	-- riscos verticais que passam correndo
	if self.espirais then
		local warp = self.warp
		local fade = suave((u-self.zona+1)/0.34)
		for j,p in self.espirais do
			if warp ~= (p.Parent~=nil) then p.Parent = if warp then self.tunel else nil end
			if warp then
				local a = j*0.64+tv*0.86
				local fase = (u*1.65+j/9)%1
				table.insert(ps,p)
				table.insert(cs, CF(CENTRO+V(9*math.sin(a),7*math.cos(a),-158+fase*147))*A(0,0,a)*A(1.22,0,0))
				p.Transparency = 1-0.38*fade*math.sin(fase*math.pi)
			end
		end
	end
	local passou = u * 178
	for _, r in self.riscos do
		table.insert(ps, r.p)
		table.insert(cs, CF(CENTRO + V(r.x, (r.y - passou) % r.h - r.h / 2, r.z)) * r.rot)
	end
	workspace:BulkMoveTo(ps, cs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- FUNDO E TELA --------------------------------------------------------
function VooEspacial:criarFundo()
	local p = peca("Fundo", V(1536, 580, 1), PRETO, Enum.Material.Neon)
	p.Position = CENTRO + V(0, 0, FUNDO_Z)
	local g = telaNaPeca(p, Enum.NormalId.Back, 1960, 840)
	self.fundoBaixo = quadroGui(g, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), BRANCO)
	self.fundoCima = quadroGui(g, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), BRANCO)
	self.fundoCima.ZIndex = 2
	degrade(self.fundoCima, 90, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(1, 1) }))
	if self.zonaFinal >= 2 then -- estrelas em dois azulejos iguais, para rolar sem fim
		local ceu = quadroGui(g, UDim2.fromScale(0.5, 0), UDim2.fromScale(1, 2), BRANCO, 1)
		ceu.ZIndex, ceu.Visible = 3, false
		for i = 1, 136 do
			local x, y, s = rng:NextNumber(0.18, 0.82), rng:NextNumber(0, 0.5), if i % 9 == 0 then 5 else rng:NextInteger(2, 3)
			local cor = if i % 5 == 0 then rgb(255, 225, 170) elseif i % 7 == 0 then rgb(170, 210, 255) else BRANCO
			for k = 0, 1 do
				quadroGui(ceu, UDim2.fromScale(x, y + k * 0.5), UDim2.fromOffset(s, s), cor, 0.15).ZIndex = 3
			end
		end
		self.estrelas = ceu
	end
	local temVazio = false
	for i=1,self.zonaFinal do
		if Z.Zonas[i].arte=="vazio" then temVazio = true end
	end
	if temVazio then -- feixes no vazio
		local r = quadroGui(g, UDim2.fromScale(0.5, 0.3), UDim2.fromScale(0, 0), BRANCO, 1)
		r.Visible, r.ZIndex = false, 4
		for i = 0, 6 do
			local f = quadroGui(r, UDim2.fromScale(0, 0), UDim2.fromOffset(1900, if i % 2 == 0 then 95 else 45), rgb(159, 106, 255))
			f.Rotation, f.ZIndex = i * 180 / 7, 4
			degrade(f, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.83), NumberSequenceKeypoint.new(1, 1) }))
		end
		self.raios = r
	end
	p.Parent = self.tunel
end

function VooEspacial:criarTela()
	local g = Instance.new("ScreenGui")
	g.Name, g.DisplayOrder, g.ResetOnSpawn = "VooEspacial", -1, false
	g.ScreenInsets, g.ZIndexBehavior = Enum.ScreenInsets.None, Enum.ZIndexBehavior.Sibling
	self.gui = g
	local vinheta = quadroGui(g, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), BRANCO, 1)
	for i, q in { { 0.5, 0.11, 1, 0.22, 90 }, { 0.5, 0.89, 1, 0.22, 270 }, { 0.08, 0.5, 0.16, 1, 0 }, { 0.92, 0.5, 0.16, 1, 180 } } do
		degrade(quadroGui(vinheta, UDim2.fromScale(q[1], q[2]), UDim2.fromScale(q[3], q[4]), PRETO), q[5], NumberSequence.new(if i <= 2 then 0.82 else 0.76, 1))
	end
	self.vinheta = vinheta
	-- riscos que saem do meio para as bordas
	self.linhas = quadroGui(g, UDim2.fromScale(0.5, 0.44), UDim2.fromScale(0, 0), BRANCO, 1)
	self.feixesTela = {}
	local n = if self.ui.calmo then 10 else 30
	for i = 1, n do
		local a = (i + rng:NextNumber(-0.35, 0.35)) / n * math.pi * 2
		local f = quadroGui(self.linhas, UDim2.fromScale(0, 0), UDim2.fromScale(0, 0), BRANCO)
		f.Rotation = math.deg(a)
		degrade(f, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.7, 0.6), NumberSequenceKeypoint.new(1, 0.3) }))
		self.feixesTela[i] = { f = f, c = math.cos(a), s = math.sin(a), fase = rng:NextNumber(), g = rng:NextNumber(0.5, 1.5), v = rng:NextNumber(2.2, 3.6) }
	end
	self.flash = quadroGui(g, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), BRANCO, 1)
	self.flash.ZIndex = 5
	local jogador = Players.LocalPlayer
	g.Parent = self.paiGui or (jogador and jogador:FindFirstChildOfClass("PlayerGui"))
end

function VooEspacial:piscar(cor, forca, dura)
	self.flash.BackgroundColor3 = cor
	self.pisca, self.piscaForca, self.piscaDura = 0, if self.ui.calmo then forca * 0.35 else forca, dura
end

function VooEspacial:atualizarTela(dt, vel, tv)
	if self.pisca then
		self.pisca += dt
		local k = math.min(self.pisca / self.piscaDura, 1)
		self.flash.BackgroundTransparency = 1 - self.piscaForca * (1 - k) ^ 2
		if k >= 1 then
			self.pisca = nil
		end
	end
	local corre = vel > 0.12
	if self.linhas.Visible ~= corre then
		self.linhas.Visible = corre
	end
	if corre then
		local tela = workspace.CurrentCamera.ViewportSize
		local r = tela.Magnitude / 2
		local grosso = tela.Y / 75 * math.min(vel, 1.5)
		for _, q in self.feixesTela do
			local k = (tv * q.v * (if self.warp then 1.6 else 0.8) + q.fase) % 1
			local d = r * ((if self.warp then 0.44 else 0.72) + 0.48 * k)
			q.f.Position = UDim2.fromOffset(q.c * d, q.s * d)
			q.f.Size = UDim2.fromOffset(r * 0.55, grosso * q.g * math.sin(k * math.pi))
		end
	end
end

-- aneis de luz (dois Beams em semicirculo), sempre os mesmos tres
function VooEspacial:criarAneis()
	self.aneis = {}
	for i = 1, 3 do
		local p = peca("AnelLuz", Vector3.one, BRANCO)
		p.Transparency = 1
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Axis, b.Axis = Vector3.yAxis, -Vector3.yAxis
		a.Parent, b.Parent = p, p
		local q = { p = p, a = a, b = b, f = {}, t = 1, dura = 1, d = 1 }
		for k = 1, 2 do
			local f = Instance.new("Beam")
			f.Attachment0, f.Attachment1 = if k == 1 then a else b, if k == 1 then b else a
			f.FaceCamera, f.Segments, f.Enabled = true, 24, false
			f.LightEmission, f.LightInfluence, f.Brightness = 0.5, 0, 2.5
			f.Transparency = NumberSequence.new(0.15)
			f.Parent = p
			q.f[k] = f
		end
		p.Parent = self.pastaVoo
		self.aneis[i] = q
	end
	self.proxAnel = 0
end

function VooEspacial:onda(pos, normal, cor, diametro, dura)
	self.proxAnel = self.proxAnel % 3 + 1
	local q = self.aneis[self.proxAnel]
	q.p.CFrame = CFrame.lookAlong(pos, normal)
	q.t, q.dura, q.d = 0, dura, diametro
	for _, f in q.f do
		f.Color, f.Enabled = ColorSequence.new(cor), true
	end
end

function VooEspacial:atualizarAneis(dt)
	for _, q in self.aneis do
		if q.t < q.dura then
			q.t = math.min(q.t + dt, q.dura)
			local k = q.t / q.dura
			local r = q.d / 2 * (1 - (1 - k) ^ 3) + 0.1
			local largura = math.clamp(q.d * 0.05, 0.4, 2.4) * (1 - k)
			q.a.Position, q.b.Position = V(-r, 0, 0), V(r, 0, 0)
			for _, f in q.f do
				f.CurveSize0, f.CurveSize1, f.Width0, f.Width1 = r * 4 / 3, r * 4 / 3, largura, largura
				f.Enabled = k < 1
			end
		end
	end
end

-- rastro de luz embaixo da bola (na queda ele fica em cima)
function VooEspacial:criarRastro()
	local p = peca("Rastro", Vector3.one, BRANCO)
	p.Transparency = 1
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	local perfeito = self.furo == 2
	a.Position, b.Position = V(0, -0.6, 0), V(0, if perfeito then -44 else -14, 0)
	a.Parent, b.Parent = p, p
	local cor = if perfeito then ROXO else self.cor
	local camadas = if perfeito
		then { { 5, cor, 0.92, 1 }, { 4.3, cor, 0.88, 1 }, { 3.6, cor, 0.84, 1 }, { 3, cor, 0.78, 1 }, { 2.4, cor, 0.7, 1 }, { 1.8, cor:Lerp(BRANCO, 0.25), 0.6, 1 }, { 1.3, cor:Lerp(BRANCO, 0.55), 0.45, 1 }, { 0.7, cor:Lerp(BRANCO, 0.9), 0.3, 1 } }
		else { { 2.8, cor, 0.86, 0 }, { 2.2, cor, 0.76, 0 }, { 1.6, cor:Lerp(BRANCO, 0.2), 0.6, 0 }, { 1.1, cor:Lerp(BRANCO, 0.5), 0.45, 0 }, { 0.6, cor:Lerp(BRANCO, 0.9), 0.1, 0 } }
	self.rastro = { p = p, f = {} }
	for i, c in camadas do
		local f = Instance.new("Beam")
		f.Attachment0, f.Attachment1, f.FaceCamera, f.Segments = a, b, true, 1
		f.Color, f.LightEmission, f.LightInfluence, f.Brightness = ColorSequence.new(c[2]), 0.32, 0, 0.95
		f.Transparency, f.ZOffset = NumberSequence.new(c[3], if perfeito then c[3] + (1 - c[3]) * 0.4 else 1), -1.5 + i * 0.05
		f.Parent = p
		self.rastro.f[i] = { f = f, l = c[1], fim = c[4] }
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(cor:Lerp(BRANCO, 0.6), cor)
	e.LightEmission, e.LightInfluence, e.Brightness = 0.62, 0, 1.4
	e.Rate, e.Lifetime, e.Speed = if perfeito then 55 else 30, NumberRange.new(0.25, 0.5), NumberRange.new(22, 40)
	e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Bottom, Vector2.new(12, 12)
	e.Size, e.RotSpeed, e.LockedToPart = NumberSequence.new(0.9, 0), NumberRange.new(-200, 200), true
	e.Parent = p
	self.rastro.e = e
	p.Parent = self.pastaVoo
end

function VooEspacial:porRastro(pos, forca, invertido, tv)
	local r = self.rastro
	r.p.CFrame = if invertido then CF(pos) * A(0, 0, math.pi) else CF(pos)
	local pulso = forca * (1 + 0.08 * math.sin(tv * 40))
	for _, q in r.f do
		q.f.Enabled = pulso > 0.02
		q.f.Width0, q.f.Width1 = math.min(q.l, 2.4) * pulso, q.l * pulso * q.fim -- a ponta larga se esconde atras da bola
	end
	r.e.Enabled = pulso > 0.3
end

-- TREVOS E TERRA -------------------------------------------------------
function VooEspacial:criarTrevos()
	self.trevos = {}
	local n = math.clamp(math.floor(10 + 5 * math.log10(math.max(self.mult, 1))), 10, 26)
	local cor, verde = Config.corSorte(self.mult), rgb(75, 215, 85)
	local forca = 1 + 0.15 * math.log10(math.max(self.mult, 1))
	for i = 1, n do
		local p = arte("Trevo", rng:NextNumber(0.16, 0.3) * forca, if self.mult < 2 or i % 2 == 0 then verde:Lerp(BRANCO, rng:NextNumber(0, 0.2)) else cor)
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		self.trevos[i] = {
			p = p, tamanho = p.Size, v = V(math.cos(a), math.sin(a) + 0.35, rng:NextNumber(0, 0.4)) * rng:NextNumber(13, 30) * forca,
			rot = A(rng:NextNumber(-0.5, 0.3), rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6)), g = rng:NextNumber(-4, 4),
		}
	end
end

function VooEspacial:moverTrevos(s, caindo)
	for _, q in self.trevos do
		local d = q.v * (1 - math.exp(-4 * s)) / 2.6
		q.p.CFrame = CF(CENTRO + V(0, ALTO_BOLA + 0.4, 1.5) + d + V(0, 45 * caindo * caindo - 2 * s * s, 0)) * q.rot * A(0, 0.5 * math.sin(s * q.g * 2), s * q.g)
		local k = math.min(s / 0.12, 1)
		if k < 1 or not q.cheio then
			q.cheio = k >= 1
			q.p.Size = q.tamanho * math.max(k * (1 + 0.5 * math.sin(k * math.pi)), 0.02)
		end
	end
end

function VooEspacial:criarCratera()
	self.cratera, self.torroes = {}, {}
	local grama, terra, escuro = rgb(72, 175, 62), rgb(125, 84, 50), rgb(62, 42, 30)
	local base = CF(self.destino - V(0,Z.AlturaRetorno,0))
	local function por(p, cf)
		table.insert(self.cratera, { p = p, cf = base * cf })
	end
	local fundo = peca("Cratera", V(0.16, 8, 8), escuro)
	fundo.Shape = Enum.PartType.Cylinder
	por(fundo, CF(0, 0.05, 0) * A(0, 0, math.pi / 2))
	for i = 1, 6 do -- rachaduras no chao
		local c = rng:NextNumber(4, 6.5)
		por(peca("Fenda", V(rng:NextNumber(0.25, 0.5), 0.1, c), escuro), A(0, i * math.pi / 3 + rng:NextNumber(-0.3, 0.3), 0) * CF(0, 0.05, 3 + c / 2))
	end
	for i = 1, 13 do -- borda levantada
		local g = rng:NextNumber(0.8, 1.35)
		local a = i / 13 * math.pi * 2
		local frente = math.max(math.cos(a), 0) -- na frente da camera a borda e mais baixa
		por(peca("Borda", V(2.3, 1.5 * g, 1.2), if i % 3 == 0 then terra else grama), A(0, a + rng:NextNumber(-0.1, 0.1), 0) * CF(0, 0.45 * g - 0.5 * frente, 4 * rng:NextNumber(0.94, 1.1)) * A(0.65, rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.25, 0.25)))
	end
	for i = 1, 26 do -- torroes voando
		local s = rng:NextNumber(0.45, 1.5)
		local a = rng:NextNumber(0, math.pi * 2)
		local fora = rng:NextNumber(7, 24)
		local p = peca("Torrao", V(s, s * rng:NextNumber(0.5, 0.9), s * rng:NextNumber(0.7, 1.1)), if i % 5 < 3 then grama:Lerp(rgb(130, 225, 80), rng:NextNumber(0, 0.6)) else terra)
		self.torroes[i] = {
			p = p, tamanho = p.Size, de = base.Position + V(math.cos(a) * 1.8, 0.4, math.sin(a) * 1.8),
			v = V(math.cos(a) * fora, rng:NextNumber(18, 40), math.sin(a) * fora * 0.8), g = V(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), 0),
		}
	end
end

-- cresce ao bater e some na terra no fim, para a proxima cena comecar com a grama inteira
function VooEspacial:moverCratera(s, some)
	local ps, cs = self.listaP, self.listaC
	table.clear(ps)
	table.clear(cs)
	local k = math.min(s / 0.07, 1)
	for _, q in self.cratera do
		table.insert(ps, q.p)
		table.insert(cs, q.cf + V(0, -1.6 * (1 - k) - 2.2 * some, 0))
	end
	for _, q in self.torroes do
		table.insert(ps, q.p)
		local pos = q.de + q.v * s - V(0, 46 * s * s, 0)
		if pos.Y < q.de.Y - 0.2 then
			pos = V(pos.X, q.de.Y - 0.2, pos.Z)
		end
		table.insert(cs, CF(pos) * A(q.g.X * s, q.g.Y * s, 0))
		if some > 0 then
			q.p.Size = q.tamanho * math.max(1 - some, 0.03)
		end
	end
	workspace:BulkMoveTo(ps, cs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- CENA ----------------------------------------------------------------
-- Construção em duas etapas para permitir limpeza mesmo se um recurso falhar.
function VooEspacial.nova(d)
	local self = setmetatable(table.clone(d), VooEspacial)
	self.ambiente = Ambiente.novo()
	self.trilhas = {}
	local ok, erro = xpcall(self.iniciar,debug.traceback,self)
	if not ok then
		self:acabar()
		error(erro,0)
	end
	return self
end

function VooEspacial:iniciar()
	local p = self.plano
	self.metros, self.uFim = p.pico, p.uFim
	self.total, self.tChao, self.tCai, self.tTopo = p.total,p.chao,p.inicioQueda,p.subida
	self.zonaFinal = Z.zonaEm(self.metros)
	self.ritmo = math.max(self.uFim/self.tTopo,0.01)
	self.t, self.tv, self.zona, self.montadas = 0, 0, 1, 0
	self.enfeites, self.riscos, self.listaP, self.listaC = {}, {}, {}, {}
	local tela = workspace.CurrentCamera.ViewportSize
	self.aspecto = math.clamp(tela.X / math.max(tela.Y, 1), 0.9, 2)

	self.pastaVoo = Instance.new("Folder")
	self.pastaVoo.Name = "VooEspacial"
	self.tunel = Instance.new("Folder")
	self.tunel.Name = "Tunel"
	self.tunel.Parent = self.pastaVoo
	self:criarFundo()
	for i = 1, 14 do
		local z = rng:NextNumber(-45, 4)
		local p = peca("Risco", V(0.1, rng:NextNumber(9, 20), 0.1) * (0.6 + (DIST - z) / 60), BRANCO, Enum.Material.Neon)
		p.Transparency = 0.55
		p.Parent = self.tunel
		self.riscos[i] = { p = p, x = (if i % 2 == 0 then 1 else -1) * rng:NextNumber(0.25, 1.05) * meiaAltura(z) * self.aspecto, y = rng:NextNumber(0, 200), z = z, h = meiaAltura(z) * 2.6 + p.Size.Y, rot = A(0, 0, rng:NextNumber(-0.05, 0.05)) }
	end
	self:criarAneis()
	self:criarRastro()
	self:criarTrevos()
	self:criarCratera()
	self:criarTela()
	self.pastaVoo.Parent = self.pasta
	self.ambiente:iniciar(self)
	self.meteoro = Meteoro.novo(self)
	for _ = 1, math.min(2, self.zonaFinal) do
		self.montadas += 1
		self:montarZona(self.montadas)
	end
	-- um rastro ligado na bola riscaria o mundo inteiro no salto ate o tunel
	self.trilhas = {}
	for _, q in self.bola:GetDescendants() do
		if q:IsA("Trail") then
			self.trilhas[q] = q.Enabled
			q.Enabled = false
			q:Clear()
		end
	end
	self:piscar(rgb(215, 240, 255), 0.6, 0.3)
	self:quadro(0)
end

function VooEspacial:chamar(nome, ...)
	local p = self.placar
	if p and p[nome] then
		p[nome](p, ...)
	end
end

-- O plano já veio pronto. A interpolação é local e não usa remotos por quadro.
function VooEspacial:percurso(dt)
	local h,u,vel = Z.amostrar(self.plano,self.t)
	local i = Z.zonaEm(h)
	local descendo = self.t >= self.tCai
	self.altura,self.u,self.vel = h,u,vel
	if i ~= self.zona then
		local cor = Z.Zonas[i].rastro:Lerp(BRANCO,0.32)
		if descendo then cor = Z.Fogo end
		self:onda(CENTRO+V(0,ALTO_BOLA,-1),Vector3.zAxis,cor,34,0.45)
		if not descendo then self:piscar(cor,0.15,0.26) end -- na queda rapida seriam piscadas demais
		self.tremer(if descendo then 0.29 else 0.21)
		self.tocar("anel",if descendo then 0.82 else 0.88+i*0.07)
	end
	self.zona = i
	self.warp = Z.Zonas[i].arte=="vazio"
	if self.montadas < self.zonaFinal and self.montadas < i+3 then
		self.montadas += 1
		self:montarZona(self.montadas)
	end
	self.ambiente:atualizar(self,dt,vel,descendo)
	self:moverEnfeites(u, self.tv)
end

function VooEspacial:porBola(pos, giro, tomba, estica)
	AberturaOvo.posar(self.bola, CF(pos) * A(tomba, 0, tomba * 0.6) * A(0, giro, 0), V(1 - estica * 0.45, 1 + estica, 1 - estica * 0.45))
end

function VooEspacial:filmarTunel(fov, vel)
	local calma = if self.ui.calmo then 0.25 else 1
	fov = FOV+(fov-FOV)*calma
	local x, y = math.sin(self.t * 1.7) * 0.9 * calma, math.sin(self.t * 2.3 + 1) * 0.4 * calma
	local vento = math.sin(self.t * 31) * 0.05 * vel * calma
	self.posicionar(CENTRO + V(x + vento, y, DIST), CENTRO + V(x * 0.25, y * 0.4, 0), fov)
end

function VooEspacial:travarSorte()
	if not self.travou then
		self.travou = true
		self:chamar("travar", self.mult, self.recorde)
	end
end

function VooEspacial:subir(dt)
	local vel = self.vel
	local entra = math.min(self.t/0.4,1)
	local pos = CENTRO+V(0,ALTO_BOLA-19*(1-entra)^3+math.sin(self.tv*5)*0.15,0)
	self:porBola(pos,self.tv*9,math.sin(self.tv*3.1)*0.14,0.14*vel)
	self:porRastro(pos,vel,false,self.tv)
	self:filmarTunel(FOV+(Z.FovMax-FOV)*vel,vel)
	self:atualizarTela(dt,vel,self.tv)
	self:chamar("subir",self.altura,self.zona,self.fatorSorte)
end

function VooEspacial:pararNoAlto(dt)
	local s = self.t - self.tTopo
	self.u = self.uFim
	if not self.travou then
		self:chamar("subir", self.metros, self.zonaFinal, self.fatorSorte)
		self:travarSorte()
		self.soltou = true
		for _, q in self.trevos do
			q.p.Parent = self.tunel
		end
		local cor = Config.corSorte(self.mult)
		local brilho = if self.mult < 2 then rgb(120, 235, 120) else cor
		local meio = CENTRO + V(0, ALTO_BOLA, -1)
		self:onda(meio, Vector3.zAxis, brilho, 30, 0.5)
		Efeitos.particulas(meio, brilho, math.floor(18 + 10 * math.log10(math.max(self.mult, 1))), 0.8, 24)
		if self.mult >= 10 then
			self:onda(meio, Vector3.zAxis, BRANCO:Lerp(brilho, 0.4), 52, 0.65)
			self.raioPeca, self.raioRoda = AberturaOvo.raios(CENTRO + V(0, ALTO_BOLA, -5), brilho, if self.mult >= 50 then 34 else 24, self.tunel)
		end
		self:piscar(brilho, 0.3, 0.3)
		self.tremer(if self.mult >= 20 then 0.7 else 0.4)
		self.tocar("fogos", 1.7)
		self.tocar("torcida", if self.mult >= 20 then 1.2 else 1.05)
	end
	-- congela, depois a bola pende para baixo e prepara o mergulho
	local q = suave((s - CONGELA) / (self.tCai - self.tTopo - CONGELA))
	local pos = CENTRO + V(0, ALTO_BOLA + 1.8 * q * (1 - q), 0)
	self:porBola(pos, self.tv * 9, 0.1 + 0.25 * q, 0.16 * math.exp(-s * 14) - 0.12 * q)
	self:porRastro(pos, 0.25 * math.max(1 - s / 0.15, 0), false, self.tv)
	self:moverTrevos(s, 0)
	self:filmarTunel(FOV, 0)
	self:atualizarTela(dt, 0, self.tv)
end

function VooEspacial:cair(dt)
	self:travarSorte()
	local k = (self.t - self.tCai) / (self.tChao - self.tCai)
	if not self.comecouQueda then
		self.comecouQueda = true
		self.tocar("chute", 0.6)
		self:onda(CENTRO + V(0, ALTO_BOLA, -1), Vector3.zAxis, Z.Fogo, 46, 0.35)
	end
	local vel = self.vel
	local pos = CENTRO + V(0, ALTO_BOLA * (1 - k), 0)
	self:porBola(pos, self.tv*14, 0.35*(1-k), 0.25*vel)
	self:porRastro(pos, vel*0.5, true, self.tv)
	self.meteoro:atualizar(pos, Vector3.yAxis, 0.45 + 0.55 * vel, self.tv)
	self.tremer(0.3 * vel)
	if self.soltou then
		if self.t-self.tCai < 0.85 then
			self:moverTrevos(self.t - self.tTopo, k)
		else
			self.soltou = false
			for _,q in self.trevos do q.p.Parent = nil end
		end
	end
	if self.raioPeca then
		self.raioPeca:Destroy()
		self.raioPeca = nil
	end
	self:filmarTunel(FOV+(Z.FovMax-FOV)*vel,vel)
	self:atualizarTela(dt,vel*1.18,self.tv)
	local claro = math.clamp(1-(self.tChao-self.t)/0.17,0,1)
	if claro > 0 then
		self.pisca = nil
		self.flash.BackgroundColor3 = Z.Faisca
		self.flash.BackgroundTransparency = 1-claro*(if self.ui.calmo then 0.24 else 0.76)
	end
	self:chamar("cair",self.altura,self.zona)
end

function VooEspacial:chegar(dt)
	local s = self.t - self.tChao
	local dura = self.total - self.tChao
	local chao = self.destino - V(0, 6.5, 0)
	local meia = 2 -- metade da altura da bola
	if not self.noChao then
		self:travarSorte()
		self.noChao, self.raioPeca = true, nil
		self.ambiente:fechar()
		self.tunel:Destroy()
		self.linhas.Visible, self.vinheta.Visible = false, false
		self:piscar(rgb(190, 230, 255), 0.85, 0.22)
	end
	if s < BATE then -- risca o ceu ate a grama
		local falta = 1 - (s / BATE) ^ 1.2 -- entra na diagonal, como um meteoro
		local pos = chao + V(26 * falta, meia + 75 * falta, -12 * falta)
		self:porBola(pos, self.tv * 14, 0, 0.3)
		self:porRastro(pos, 0, true, self.tv)
		self.meteoro:atualizar(pos, V(26, 75, -12).Unit, 1, self.tv)
		self.posicionar(self.camFinal + V(0, -0.6, 5), self.destino:Lerp(pos, 0.12) - V(0, 1, 0), 68)
		self:chamar("cair", 0, 1)
	else
		local b = s - BATE
		if not self.bateu then
			self.bateu = true
			for _, q in self.cratera do
				q.p.Parent = self.pastaVoo
			end
			for _, q in self.torroes do
				q.p.Parent = self.pastaVoo
			end
			self:chamar("cair", 0)
			self:chamar("reduzir")
			self:chamar("resumo", self.metros,self.zonaFinal,self.recorde)
			self:onda(chao + V(0, 0.5, 0), Vector3.yAxis, BRANCO:Lerp(self.cor, 0.6), 42, 0.5)
			self:onda(chao + V(0, 1.2, 0), Vector3.yAxis, rgb(235, 215, 170), 26, 0.4)
			Efeitos.particulas(chao + V(0, 1, 0), self.cor, 26, 1, 30)
			self:piscar(BRANCO:Lerp(self.cor, 0.3), 0.35, 0.22)
			self:onda(chao + V(0, 0.8, 0), Vector3.yAxis, Z.Fogo, 66, 0.6)
			self.meteoro:bater(chao)
			self.tremer(1.8)
			self.tocar("explode", 0.7)
			self.tocar("racha", 0.7)
		end
		local fimPulo = dura - BATE
		local p = math.clamp((b - 0.14) / (fimPulo - 0.14), 0, 1)
		local some = suave((b - (fimPulo - 0.26)) / 0.26)
		self:moverCratera(b, some)
		self.meteoro:esfriar(b, self.cratera)
		-- enterrada e achatada, depois pula ate o lugar onde vai rachar
		local sobe = 1 - (1 - p) ^ 2.4
		local pos = (chao + V(0, meia - 1, 0)):Lerp(self.destino, sobe) + V(0, 1.4 * math.sin(p * math.pi), 0)
		local estica = if p == 0 then -0.42 * math.exp(-b * 7) * math.cos(b * 14) else 0.3 * math.sin(p * math.pi * 2) * (1 - p)
		self:porBola(pos, (1 - sobe) * -math.pi * 2, 0.25 * (1 - p) * math.sin(p * 9), estica)
		self:porRastro(pos, math.max(1 - b / 0.12, 0), true, self.tv)
		local k = suave(b / fimPulo)
		self.posicionar((self.camFinal + V(0, -0.6, 5)):Lerp(self.camFinal, k), (self.destino - V(0, 1, 0)):Lerp(self.destino, k), 68 - 6 * k)
	end
	self:atualizarTela(dt, 0, self.tv)
end

-- um quadro da cena; devolve true quando acabou
function VooEspacial:quadro(dt)
	if self.fim then
		return true
	end
	self.t = math.min(self.t + dt, self.total)
	local t = self.t
	if not (t >= self.tTopo and t < self.tTopo + CONGELA) then
		self.tv += dt -- o tempo dos giros para junto com a bola no alto
	end
	if t < self.tChao then self:percurso(dt) end
	if t < self.tTopo then
		self:subir(dt)
	elseif t < self.tCai then
		self:pararNoAlto(dt)
	elseif t < self.tChao then
		self:cair(dt)
	else
		self:chegar(dt)
	end
	if self.raioPeca then
		self.raioRoda.Rotation += dt * 50
	end
	self:atualizarAneis(dt)
	return t >= self.total
end

-- Também é seguro cancelar no meio da subida ou durante um reset.
function VooEspacial:acabar()
	if self.fim then return end
	self.fim = true
	self.ambiente:fechar()
	if self.gui then self.gui:Destroy() end
	if self.pastaVoo then self.pastaVoo:Destroy() end
	for _,e in self.enfeites or {} do
		for _,p in e.p do p:Destroy() end
	end
	for _,lista in {self.trevos or {}, self.cratera or {}, self.torroes or {}} do
		for _,q in lista do q.p:Destroy() end
	end
	for _,p in self.espirais or {} do p:Destroy() end
	if self.bola and self.bola.Parent then
		self:porBola(self.destino,0,0,0)
		for q,ligado in self.trilhas do
			if q.Parent then q:Clear() q.Enabled = ligado end
		end
	end
end

return VooEspacial
