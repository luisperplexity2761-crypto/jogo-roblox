-- Comeco da cena do SECRETO, dentro do palco escuro: um holofote acende em cima do personagem do jogador, interrogacoes 3D
-- pulam em volta dele, sobem girando e viram uma gigante, que voa em cima da camera. Quem manda no relogio e o EntradaSecreto.
local I = {}

-- >>> AJUSTE AQUI <<< segundos contados do comeco deste trecho
I.Tempos = {
	holofote = 0.18,
	pops = { 0.5, 0.82, 1.08, 1.22, 1.34, 1.45, 1.54, 1.62 },
	afasta = 1.0, -- a camera abre
	sobe = 2.05, -- as interrogacoes sobem girando
	gigante = 2.7,
	voa = 3.02,
	fim = 3.35,
}
-- lugar de cada uma em volta da cabeca (x, altura acima da cabeca, z) e o tamanho
I.Lugares = {
	{ 2.1, 0.0, -0.6, 1.5 }, { -2.1, 0.25, -0.5, 1.6 }, { 3.6, -0.7, 0.3, 1.9 }, { -3.7, -0.5, 0.4, 1.9 },
	{ 0.9, 2.1, 0.5, 1.4 }, { -1.2, 2.4, 0.8, 1.7 }, { 5.0, 1.8, 1.8, 2.5 }, { -5.1, 1.9, 1.8, 2.4 },
}

local V = Vector3.new
local BRANCO, PRETO = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local sin, cos, rad, pi, clamp = math.sin, math.cos, math.rad, math.pi, math.clamp

local function suave(k)
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function estala(k)
	local q = clamp(k, 0, 1) - 1
	return 1 + 2.9 * q * q * q + 1.9 * q * q
end

local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end

local function peca(pai, nome, tam, cf, cor, transp)
	return novo("Part", {
		Name = nome, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, Size = tam, CFrame = cf, Color = cor, Transparency = transp or 0,
	}, pai)
end

-- Desenho da interrogacao com 1 stud de altura: barras em curva, a haste e o ponto.
local TRACOS = {}
do
	local pontos = {}
	for a = 185, -50, -26 do
		table.insert(pontos, V(-cos(rad(a)) * 0.25, 0.7 + sin(rad(a)) * 0.25, 0))
	end
	table.insert(pontos, V(-0.02, 0.42, 0))
	table.insert(pontos, V(0, 0.24, 0))
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		local d = b - a
		table.insert(TRACOS, { tam = V(d.Magnitude, 0.15, 0.15), cf = CFrame.new((a + b) / 2) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X)) })
	end
	for _, p in pontos do -- bolinhas nas emendas deixam o traco redondo
		table.insert(TRACOS, { tam = V(0.15, 0.15, 0.15), cf = CFrame.new(p), bola = true })
	end
	table.insert(TRACOS, { bola = true, tam = V(0.19, 0.19, 0.19), cf = CFrame.new(0, 0.05, 0) })
end

local function criar(pai, cor)
	local q = { partes = {}, escala = -1 }
	for i, t in TRACOS do
		q.partes[i] = peca(pai, "Interrogacao", t.tam, CFrame.new(0, -400, 0), cor, 1)
		if t.bola then
			q.partes[i].Shape = Enum.PartType.Ball
		end
	end
	-- cf aponta para a camera; o desenho gira em volta do proprio meio
	function q.por(cf, escala)
		local some = escala <= 0.02
		local mudou = math.abs(escala - q.escala) > 0.004
		q.escala = escala
		for i, t in TRACOS do
			local p = q.partes[i]
			p.Transparency = if some then 1 else 0
			if not some then
				if mudou then
					p.Size = t.tam * escala
				end
				p.CFrame = cf * CFrame.new(V(t.cf.X, t.cf.Y - 0.5, 0) * escala) * t.cf.Rotation
			end
		end
	end
	return q
end

-- origem: chao do palco. altCabeca: altura da cabeca do personagem. tocar(nome, i) e tremer(v) vem de fora.
function I.montar(pai, origem, altCabeca, cor, tocar, tremer)
	local T = I.Tempos
	local m = novo("Model", { Name = "InterrogacoesSecreto" }, pai)
	local OURO = Color3.fromRGB(255, 220, 75)
	local cores = { OURO, cor, BRANCO, cor, OURO, cor, BRANCO, cor }

	-- holofote: cone de luz de cima e a poca de luz no gramado
	local alto = peca(m, "Holofote", V(0.4, 0.4, 0.4), CFrame.new(origem + V(0, 24, 1.8)), PRETO, 1)
	local cone = novo("Beam", {
		Attachment0 = novo("Attachment", {}, alto), Attachment1 = novo("Attachment", { Position = V(0, -24, -1.2) }, alto),
		FaceCamera = true, Segments = 1, Width0 = 1.6, Width1 = 9.5, LightEmission = 1, LightInfluence = 0, Brightness = 1,
		Color = ColorSequence.new(Color3.fromRGB(225, 240, 255)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.75, 0.68), NumberSequenceKeypoint.new(1, 0.85) }), Enabled = false,
	}, alto)
	local poca = peca(m, "Poca", V(0.05, 9.2, 9.2), CFrame.new(origem + V(0, 0.03, 0)) * CFrame.Angles(0, 0, pi / 2), Color3.fromRGB(150, 190, 175), 1)
	poca.Shape = Enum.PartType.Cylinder
	poca.Material = Enum.Material.SmoothPlastic

	local pequenas, gigante = {}, criar(m, cor)
	for i in I.Lugares do
		pequenas[i] = criar(m, cores[i])
	end

	local feito = {}
	local function em(nome, quando, t, f)
		if t >= quando and not feito[nome] then
			feito[nome] = true
			f()
		end
	end
	local topo = origem + V(0, altCabeca + 4.6, 0)
	local Q = { modelo = m }

	-- Devolve { cima = 0..1 (olhar para cima), luz = 0..1, cobre = 0..1 (tela coberta), de, alvo, fov }
	function Q.quadro(t, calmo)
		-- luz: liga, falha duas vezes e firma
		local luz = if t < T.holofote then 0 elseif calmo then 1 elseif t < T.holofote + 0.06 then 1 elseif t < T.holofote + 0.13 then 0.1 elseif t < T.holofote + 0.18 then 0.8 elseif t < T.holofote + 0.23 then 0.2 else 1
		em("luz", T.holofote, t, function()
			tocar("holofote", 1)
			tremer(0.16)
		end)
		local voo = clamp((t - T.voa) / (T.fim - T.voa), 0, 1)
		cone.Enabled = luz > 0.5
		poca.Transparency = 1 - 0.32 * luz

		-- camera: perto do rosto, abre girando, e por fim cai para olhar a gigante de baixo
		local a, b = suave((t - T.afasta) / 0.75), suave((t - T.sobe) / 0.6)
		local H = altCabeca
		local de = V(0.9 - 0.5 * t, H * 0.98, -6.1 + 0.25 * math.min(t, 1)):Lerp(V(3.4, H * 0.62, -11.5), a):Lerp(V(-0.8, 1.3, -10.5), b)
		local alvo = V(0, H * 0.86, 0):Lerp(V(0, H * 0.98, 0), a):Lerp(V(0, H + 2.6, 0), b)
		local fov = 40 + 10 * a + 10 * b
		local camPos = origem + de

		for i, q in pequenas do
			local L, nasce = I.Lugares[i], T.pops[i]
			em(i, nasce, t, function()
				tocar("pop", i)
			end)
			local idade = t - nasce
			local k = clamp((t - T.sobe - 0.035 * i) / 0.55, 0, 1)
			k = k * k
			if idade < 0 or k >= 1 then
				q.por(CFrame.identity, 0)
			else
				-- salta do chao ate o lugar dela, balanca, e no fim sobe em espiral
				local sobe = estala(idade / 0.28)
				local lugar = V(L[1], H + L[2] - 2.2 * (1 - sobe) + 0.16 * sin(t * 6 + i * 1.7), L[3])
				local ang = k * 7
				local plano = V(lugar.X * cos(ang) - lugar.Z * sin(ang), 0, lugar.X * sin(ang) + lugar.Z * cos(ang)) * (1 - k)
				local pos = origem + V(plano.X, lugar.Y + (topo.Y - origem.Y - lugar.Y) * k, plano.Z)
				local tomba = rad(12 * sin(t * 5 + i * 2.1)) + k * 5
				q.por(CFrame.lookAt(pos, camPos) * CFrame.Angles(0, 0, tomba), L[4] * sobe * (1 - 0.55 * k))
			end
		end

		em("sobe", T.sobe, t, function()
			tocar("sobe", 1)
		end)
		em("gigante", T.gigante, t, function()
			tocar("gigante", 1)
			tremer(0.5)
		end)
		em("voa", T.voa, t, function()
			tocar("voa", 1)
		end)
		if t >= T.gigante then
			local nasce = estala((t - T.gigante) / 0.24)
			local v = voo * voo
			local treme = if calmo then 0 else 0.1 * (1 - voo)
			local pos = topo:Lerp(camPos + (origem + alvo - camPos).Unit * 2.2, v) + V(sin(t * 70), cos(t * 83), 0) * treme
			gigante.por(CFrame.lookAt(pos, camPos) * CFrame.Angles(0, 0, rad(-10 + 10 * nasce + 24 * v)), 5.2 * nasce * (1 + 0.5 * v))
		else
			gigante.por(CFrame.identity, 0)
		end
		return { cima = suave((t - T.sobe) / 0.35), luz = luz, cobre = clamp((voo - 0.72) / 0.22, 0, 1), de = camPos, alvo = origem + alvo, fov = fov }
	end

	function Q.destruir()
		m:Destroy()
	end
	return Q
end

return I
