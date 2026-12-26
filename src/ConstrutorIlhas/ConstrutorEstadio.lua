-- Ferramenta de montagem (nao roda no jogo): faz a parte de cima, a parede, a fachada, a cobertura e a torcida de cada estadio.
local B = {}
local rgb, M = Color3.fromRGB, Enum.Material
local BR, ESC = Color3.new(1, 1, 1), rgb(20, 16, 44)
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local SS = game:GetService("ServerStorage")
local up = CFrame.Angles(0, 0, math.pi / 2)

-- a, b = cores das torcidas; parede, detalhe, teto
B.Temas = {
	{ nome = "CHUTE DE AURA", a = rgb(47, 125, 255), b = rgb(255, 70, 90), parede = rgb(232, 238, 250), mp = M.SmoothPlastic, base = rgb(74, 84, 144), detalhe = rgb(255, 214, 70), vidro = rgb(70, 130, 215), mt = M.SmoothPlastic, degrau = rgb(166, 176, 208) },
	{ nome = "PRAIA DO GOL", a = rgb(30, 185, 200), b = rgb(255, 150, 50), parede = rgb(255, 238, 200), mp = M.SmoothPlastic, base = rgb(176, 128, 82), detalhe = rgb(255, 205, 90), vidro = rgb(60, 190, 215), teto = rgb(214, 164, 100), mt = M.WoodPlanks, degrau = rgb(224, 200, 160) },
	{ nome = "NEVE GELADA", a = rgb(45, 110, 220), b = rgb(120, 215, 250), parede = rgb(214, 236, 252), mp = M.SmoothPlastic, base = rgb(110, 165, 215), detalhe = rgb(130, 235, 255), vidro = rgb(90, 160, 225), teto = rgb(246, 251, 255), mt = M.Snow, degrau = rgb(178, 206, 232) },
	{ nome = "VULCÃO FURIOSO", a = rgb(255, 110, 30), b = rgb(200, 35, 35), parede = rgb(92, 68, 70), mp = M.Slate, base = rgb(52, 38, 44), detalhe = rgb(255, 120, 35), vidro = rgb(255, 92, 24), teto = rgb(64, 46, 52), mt = M.Basalt, degrau = rgb(120, 96, 98), aceso = true },
	{ nome = "GALÁXIA DA BOLA", a = rgb(150, 80, 255), b = rgb(40, 215, 245), parede = rgb(82, 60, 158), mp = M.SmoothPlastic, base = rgb(42, 30, 86), detalhe = rgb(255, 110, 220), vidro = rgb(110, 225, 255), teto = rgb(58, 42, 120), mt = M.SmoothPlastic, degrau = rgb(116, 98, 188), aceso = true },
	{ nome = "REINO DA AURA", a = rgb(250, 195, 50), b = rgb(130, 60, 200), parede = rgb(252, 246, 230), mp = M.Marble, base = rgb(214, 190, 140), detalhe = rgb(255, 205, 60), vidro = rgb(120, 80, 200), mt = M.SmoothPlastic, degrau = rgb(232, 222, 200) },
	{ nome = "TERRA DOS DOCES", a = rgb(255, 96, 164), b = rgb(74, 206, 190), parede = rgb(255, 240, 246), mp = M.SmoothPlastic, base = rgb(146, 88, 66), detalhe = rgb(255, 210, 92), vidro = rgb(255, 160, 206), mt = M.SmoothPlastic, degrau = rgb(250, 216, 230) },
	{ nome = "VALE DOS DINOSSAUROS", a = rgb(78, 168, 76), b = rgb(244, 134, 50), parede = rgb(214, 194, 154), mp = M.Slate, base = rgb(112, 86, 64), detalhe = rgb(255, 198, 74), vidro = rgb(120, 214, 176), teto = rgb(108, 158, 74), mt = M.Grass, degrau = rgb(190, 168, 130) },
}

function B.novo(X, tema, pasta)
	local t = B.Temas[tema]
	local pai = pasta
	local K = { t = t }
	function K.P(nome, tam, cf, cor, mat, props)
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Material, p.Anchored = nome, tam, cor, mat or M.SmoothPlastic, true
		p.TopSurface, p.BottomSurface = 0, 0
		for k, v in props or {} do p[k] = v end
		p.CFrame = CFrame.new(X, 0, 0) * (if typeof(cf) == "Vector3" then CFrame.new(cf) else cf)
		p.Parent = pai
		return p
	end
	function K.leve(e)
		local r = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
		for k, v in e or {} do r[k] = v end
		return r
	end
	function K.letra(p, face, txt, cor, pps, fundo)
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.Brightness = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, pps or 20, 0.15, 1.1
		local l = Instance.new("TextLabel")
		l.Size, l.BackgroundTransparency, l.Text, l.TextColor3, l.TextScaled = UDim2.fromScale(0.78, 0.56), 1, txt, cor, true
		l.AnchorPoint, l.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5) -- sobra espaco em volta
		l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		local s = Instance.new("UIStroke")
		s.Color, s.Thickness, s.Parent = ESC, 3, l
		l.Parent = g
		g.Parent = p
	end
	return K
end

-- Parte de cima, parede, cobertura e fachada. x e relativo ao meio do campo; z e o do mundo.
function B.casca(X, tema, pasta)
	local K = B.novo(X, tema, pasta)
	local P, leve, t = K.P, K.leve, K.t
	local V = Vector3.new
	local Z0, Z1 = -18, -225 -- comeco e fim das laterais
	local LZ, MZ = Z0 - Z1, (Z0 + Z1) / 2
	for _, s in { -1, 1 } do
		local cor = if s < 0 then t.a else t.b
		local clara = cor:Lerp(BR, 0.25)
		-- arquibancada de baixo continua ate a fachada
		P("FrenteTunel", V(0.6, 10.9, 18), V(s * 63.7, 5.45, -28), t.base, nil, { CastShadow = false })
		P("GuardaTunel", V(0.25, 0.25, 18), V(s * 63.7, 12, -28), BR, nil, leve())
		for f = 3, 5 do
			local h, x = 2.4 + f * 2.1, s * (54 + f * 4)
			P("Degrau", V(4, h, 18), V(x, h / 2, -28), if f % 2 == 0 then t.degrau else t.degrau:Lerp(ESC, 0.12))
			P("Assento", V(1.5, 0.3, 15), V(x + s * 0.3, h + 0.95, -28), if f % 2 == 0 then cor else clara, nil, leve())
			P("Encosto", V(0.3, 1.5, 15), V(x + s * 1.1, h + 1.8, -28), cor:Lerp(ESC, 0.15), nil, leve())
		end
		P("ParedeFundo", V(0.8, 18.9, 18), V(s * 76.4, 9.45, -28), t.base)
		-- painel de luz entre os dois andares
		P("Mureta", V(1.6, 5.4, LZ), V(s * 77.4, 19.4, MZ), t.base:Lerp(ESC, 0.35), nil, { CastShadow = false })
		P("FaixaLuz", V(0.3, 0.4, LZ), V(s * 75.9, 22.2, MZ), t.detalhe, M.Neon, leve())
		P("FaixaLuz", V(0.3, 0.4, LZ), V(s * 75.8, 17.4, MZ), cor, M.Neon, leve())
		for k = 0, 4 do
			local l = P("PainelTexto", V(0.2, 3.6, 38), V(s * 75.8, 19.8, Z0 - 20 - k * 41.2), rgb(18, 16, 44), nil, leve())
			K.letra(l, if s < 0 then Enum.NormalId.Right else Enum.NormalId.Left, ({ t.nome, "GOOOL!", "AURA +1000", "GOLAÇO!", t.nome })[k + 1], if k % 2 == 0 then t.detalhe else BR, 14)
		end
		-- segundo andar
		for f = 0, 4 do
			local topo, x = 20.4 + f * 2.5, s * (79.8 + f * 3.1)
			P("DegrauAlto", V(3.1, topo - 16.8, LZ), V(x, (topo + 16.8) / 2, MZ), if f % 2 == 0 then t.degrau else t.degrau:Lerp(ESC, 0.12), nil, { CastShadow = false })
			for k = 0, 4 do
				P("Assento", V(1.4, 0.3, 36.5), V(x + s * 0.3, topo + 0.95, Z0 - 20.6 - k * 41.2), if (f + k) % 2 == 0 then cor else clara, nil, leve())
				P("Encosto", V(0.3, 1.4, 36.5), V(x + s * 1, topo + 1.7, Z0 - 20.6 - k * 41.2), cor:Lerp(ESC, 0.15), nil, leve())
			end
		end
		for k = 1, 4 do -- escadas do segundo andar
			for f = 0, 4 do
				P("Escada", V(3.1, 0.5, 3.4), V(s * (79.8 + f * 3.1), 20.65 + f * 2.5, Z0 - k * 41.2), t.parede, nil, leve())
			end
		end
		P("Guarda", V(0.25, 0.25, LZ), V(s * 78.2, 24.4, MZ), BR, nil, leve())
		-- parede de fora
		P("Parede", V(2, 45, LZ + 4), V(s * 96, 22.5, MZ), t.parede, t.mp)
		P("Rodape", V(3, 5, LZ + 4), V(s * 96, 2.5, MZ), t.base, t.mp, { CastShadow = false })
		P("Cornija", V(3.4, 1.8, LZ + 6), V(s * 96, 45.6, MZ), t.detalhe, nil, { CastShadow = false })
		P("FaixaParede", V(2.3, 3, LZ + 4), V(s * 96, 34, MZ), cor, nil, leve())
		for k = 0, 5 do
			local z = Z0 - 3 - k * 40
			P("Pilastra", V(3.6, 45, 3), V(s * 95.6, 22.5, z), t.parede:Lerp(ESC, 0.08), t.mp, { CastShadow = false })
			-- viga da cobertura
			P("VigaTeto", V(46, 1.4, 1.2), CFrame.new(s * 73, 45.6, z) * CFrame.Angles(0, 0, -s * 0.075), t.base:Lerp(BR, 0.35), nil, leve())
			if k < 5 then
				for q = 0, 1 do
					P("Janela", V(2.5, 11, 9), V(s * 96, 20, z - 13 - q * 14), t.vidro, if t.aceso then M.Neon else M.Glass, leve({ Transparency = if t.aceso then 0.25 else 0.05 }))
					P("Moldura", V(2.8, 1, 11), V(s * 96, 26, z - 13 - q * 14), t.detalhe, nil, leve())
					P("Caixilho", V(2.7, 11, 0.5), V(s * 96, 20, z - 13 - q * 14), t.parede, nil, leve())
				end
				-- bandeirao pendurado na parede de dentro
				local bx = P("Bandeirao", V(0.2, 7, 14), V(s * 94.8, 38.4, z - 20), if k % 2 == 0 then cor else BR, nil, leve())
				P("BandeiraoFaixa", V(0.5, 2, 14), bx.CFrame.Position - V(X, 0, 0), if k % 2 == 0 then BR else cor, nil, leve())
			end
		end
		-- cobertura inclinada com barra de refletores
		local teto = CFrame.new(s * 73, 46.6, MZ) * CFrame.Angles(0, 0, -s * 0.075)
		P("Cobertura", V(49, 1, LZ + 8), teto, t.teto or cor, t.mt)
		for k = 0, 4 do
			P("FaixaTeto", V(49.2, 0.3, 6), teto * CFrame.new(0, 0.6, LZ / 2 - 20.6 - k * 41.2), t.detalhe:Lerp(BR, 0.35), nil, leve())
		end
		P("BordaTeto", V(1.4, 2.2, LZ + 8.6), teto * CFrame.new(-s * 24.6, 0, 0), t.detalhe, nil, { CastShadow = false })
		P("LuzCobertura", V(0.4, 0.5, LZ + 6), teto * CFrame.new(-s * 25.4, -0.6, 0), BR:Lerp(t.detalhe, 0.4), M.Neon, leve())
		for k = 0, 9 do
			local c = teto * CFrame.new(-s * 22.5, -2, LZ / 2 - 11 - k * 20.6)
			P("Refletor", V(1.4, 1.8, 6), c * CFrame.Angles(0, 0, s * 0.6), rgb(52, 56, 84), nil, leve())
			P("Lampada", V(0.3, 1.3, 5.4), c * CFrame.Angles(0, 0, s * 0.6) * CFrame.new(-s * 0.75, 0, 0), rgb(255, 246, 214), M.Neon, leve())
		end
		-- curva do fundo: a parede desce ate o gol para a festa atras aparecer
		local de, ate = Vector2.new(96, -227), Vector2.new(63, -267)
		for k = 0, 4 do
			local p, q = de:Lerp(ate, k / 5), de:Lerp(ate, (k + 1) / 5)
			local h = 42 - k * 3.4
			local a, b2 = V(s * p.X, h / 2, p.Y), V(s * q.X, h / 2, q.Y)
			local cf = CFrame.lookAt((a + b2) / 2, b2)
			P("Parede", V(2, h, (a - b2).Magnitude + 1.2), cf, t.parede, t.mp)
			P("Cornija", V(3.2, 1.4, (a - b2).Magnitude + 1.6), cf * CFrame.new(0, h / 2 + 0.5, 0), t.detalhe, nil, { CastShadow = false })
			P("FaixaParede", V(2.3, 3, (a - b2).Magnitude + 1), cf * CFrame.new(0, h / 2 - 6, 0), cor, nil, leve())
		end
		-- fecha o vao entre a curva e a lateral, por dentro
		P("Tampa", V(17.4, 17, 0.9), V(s * 86.3, 27.9, Z1 - 0.5), t.parede, t.mp)
	end
	-- parede atras do gol
	P("Parede", V(128, 25, 2), V(0, 12.5, -267.5), t.parede, t.mp)
	P("Cornija", V(130, 1.4, 3.2), V(0, 25.6, -267.5), t.detalhe, nil, { CastShadow = false })
	for k = -2, 2 do
		if k ~= 0 then
			local cor = if k < 0 then t.a else t.b
			P("Bandeirao", V(16, 5, 0.2), V(k * 22, 21.4, -266.3), cor, nil, leve())
			P("BandeiraoFaixa", V(16, 1.4, 0.5), V(k * 22, 21.4, -266.3), BR, nil, leve())
		end
	end
	-- fachada: portao no meio, os tuneis ficam por dentro, saindo de baixo da arquibancada
	local zf = -15
	for _, s in { -1, 1 } do
		local cor = if s < 0 then t.a else t.b
		P("Parede", V(50, 45, 4), V(s * 72, 22.5, zf), t.parede, t.mp)
		P("Parede", V(17.5, 28, 4), V(s * 22.75, 14, zf), t.parede, t.mp)
		P("Parede", V(15.5, 28, 4), V(s * 39.25, 14, zf), t.parede, t.mp)
		P("Cornija", V(51, 1.8, 5.4), V(s * 72, 45.6, zf), t.detalhe, nil, { CastShadow = false })
		P("Rodape", V(50.4, 5, 5), V(s * 72, 2.5, zf), t.base, t.mp, { CastShadow = false })
		P("FaixaParede", V(50.4, 3, 4.4), V(s * 72, 38, zf), cor, nil, leve())
		for k = 0, 3 do
			P("Pilastra", V(2.6, 45, 5.2), V(s * (48.6 + k * 15.6), 22.5, zf), t.parede:Lerp(ESC, 0.08), t.mp, { CastShadow = false })
			if k < 3 then
				local x = s * (56.4 + k * 15.6)
				P("Janela", V(9, 15, 4.5), V(x, 22, zf), t.vidro, if t.aceso then M.Neon else M.Glass, leve({ Transparency = if t.aceso then 0.25 else 0.05 }))
				P("JanelaArco", V(4.5, 9, 9), CFrame.new(x, 29.5, zf) * CFrame.Angles(0, math.pi / 2, 0), t.vidro, if t.aceso then M.Neon else M.Glass, leve({ Shape = CYL, Transparency = if t.aceso then 0.25 else 0.05 }))
				P("Moldura", V(11, 1, 5), V(x, 14.2, zf), t.detalhe, nil, leve())
				P("Caixilho", V(0.5, 19.2, 4.8), V(x, 24.3, zf), t.parede, nil, leve())
				for q = 0, 1 do P("Caixilho", V(9, 0.5, 4.75), V(x, 19.5 + q * 5, zf), t.parede, nil, leve()) end
				P("Moldura", V(1, 15.4, 4.9), V(x - 5, 22.4, zf), t.parede:Lerp(BR, 0.4), nil, leve())
				P("Moldura", V(1, 15.4, 4.9), V(x + 5, 22.4, zf), t.parede:Lerp(BR, 0.4), nil, leve())
			end
		end
		-- pilares do portao
		P("PilarPortao", V(5, 28, 7), V(s * 15.5, 14, zf), cor, nil, {})
		P("BolaPilar", V(5, 5, 5), V(s * 29.4, 32, zf), BR, nil, leve({ Shape = BALL }))
		P("Estandarte", V(5, 15, 0.3), V(s * 21.2, 17, zf + 2.3), cor, nil, leve())
		P("EstandarteFaixa", V(5.2, 3, 0.6), V(s * 21.2, 17, zf + 2.3), t.detalhe, nil, leve())
	end
	P("Verga", V(26, 10, 4), V(0, 23, zf), t.parede:Lerp(t.base, 0.3), t.mp)
	P("CornijaPortao", V(64, 1.6, 5.2), V(0, 28.8, zf), t.detalhe, nil, { CastShadow = false })
	local nome = P("Letreiro", V(46, 9, 1.4), V(0, 35, zf + 1.2), rgb(24, 18, 58), nil, { CastShadow = false })
	P("LetreiroLuz", V(47.6, 10.6, 0.8), V(0, 35, zf + 1.2), t.detalhe, M.Neon, leve())
	K.letra(nome, Enum.NormalId.Front, "PRA CIMA!", t.detalhe, 20)
	for _, s in { -1, 1 } do P("PosteLetreiro", V(1.2, 6, 1.2), V(s * 9, 30.5, zf + 0.6), t.base, nil, leve()) end
	K.letra(nome, Enum.NormalId.Back, if tema == 1 then "ESTÁDIO DA AURA" else t.nome, BR, 20)
	local dentro = P("LetreiroDentro", V(25, 6, 0.4), V(0, 23, zf - 2.3), rgb(24, 18, 58), nil, leve())
	K.letra(dentro, Enum.NormalId.Front, "BORA!", t.detalhe, 16)
end

-- Enche de torcedores todos os assentos (e bancos das curvas) que houver em "onde".
function B.encher(X, tema, onde, torcida, rng, chance)
	local n = 0
	for _, raiz in onde do
		for _, a in raiz:GetDescendants() do
			if a:IsA("BasePart") and (a.Name == "Assento" or a.Name == "Banco") and a.Position.Y > 2.5 then
				local meu = a.Size.Z > a.Size.X
				local comprido = math.max(a.Size.X, a.Size.Z)
				local olhar = if meu then Vector3.new(if a.Position.X > X then -1 else 1, 0, 0) else a.CFrame.LookVector * Vector3.new(1, 0, 1)
				local eixo = if meu then Vector3.zAxis else a.CFrame.RightVector
				local topo = a.Position + Vector3.new(0, a.Size.Y / 2, 0)
				local alto = a.Position.Y > 18
				local d, meia = -comprido / 2 + 0.3, 0
				while true do
					local vao = if rng:NextNumber() < (if alto then 0.36 else 0.5) then rng:NextNumber(0.15, 0.5) else rng:NextNumber(2, if alto then 8 else 5.5)
					local quem = rng:NextInteger(0, 5)
					local lado = (topo + eixo * d).X - X
					if math.abs(lado) < 30 then lado = rng:NextNumber(-1, 1) end -- atras do gol as torcidas se misturam
					local n0 = quem * 2 + (if lado < 0 then 1 else 2)
					local minha = if n0 == 9 or n0 == 12 then 2.6 elseif n0 > 7 then 1.75 else 1.2 -- em pe, de bracos abertos, ocupa mais
					d += meia + vao + minha
					meia = minha
					if d + minha > comprido / 2 then break end
					B.torcedor(tema, lado, rng, CFrame.lookAlong(topo + eixo * d, olhar) * CFrame.Angles(0, rng:NextNumber(-0.12, 0.12), 0), torcida, n0)
					n += 1
					if n % 150 == 0 then task.wait() end
				end
			end
		end
	end
	return n
end

function B.torcedor(tema, lado, rng, cf, pai, qual)
	-- impares usam a cor a, pares a cor b
	local n = qual or rng:NextInteger(0, 5) * 2 + (if lado < 0 then 1 else 2)
	local c = SS.ModelosTorcida["Tema" .. tema]:GetChildren()[n]:Clone()
	for _, p in c:GetChildren() do
		p.CFrame = cf * p:GetAttribute("Desvio")
		p:SetAttribute("Desvio", nil)
	end
	c.Parent = pai
	return c
end

-- O que so existe naquele tema: enfeites no alto da parede e o monumento atras do gol.
function B.enfeites(X, tema, pasta)
	local K = B.novo(X, tema, pasta)
	local P, leve, t = K.P, K.leve, K.t
	local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
	local rng = Random.new(tema * 11)
	local function bola(nome, d, x, y, z, cor, mat, e) return P(nome, V(d, d, d), V(x, y, z), cor, mat, leve(e and table.clone(e) or {})) end
	local function esfera(nome, d, x, y, z, cor, mat) return bola(nome, d, x, y, z, cor, mat, { Shape = BALL }) end
	local function disco(nome, d, alt, cf, cor, mat, e) local q = leve(e) q.Shape = CYL return P(nome, V(alt, d, d), cf * up, cor, mat, q) end
	local function em(x, y, z) return C(x, y, z) end
	-- no alto da parede
	local pontos = {}
	for _, s in { -1, 1 } do
		for k = 0, 5 do table.insert(pontos, { s * 96, 46.5, -21 - k * 40, s }) end
		for k = 1, 3 do table.insert(pontos, { s * (48.6 + k * 15.6), 46.5, -15, s }) end
	end
	for i, p in pontos do
		local x, y, z, s = p[1], p[2], p[3], p[4]
		local cor = if s < 0 then t.a else t.b
		if tema == 2 then
			P("Mastro", V(0.6, 11, 0.6), V(x, y + 5.5, z), rgb(150, 105, 66), M.Wood, leve())
			for q = 0, 5 do P("Folha", V(6, 0.3, 1.7), C(x, y + 11, z) * A(0, q * 1.047, 0) * C(2.8, -0.7, 0) * A(0, 0, -0.4), if q % 2 == 0 then rgb(60, 185, 85) else rgb(95, 210, 100), nil, leve()) end
		elseif tema == 3 then
			for q = -1, 1 do P("Cristal", V(1.6, 7 - math.abs(q) * 2.4, 1.6), C(x, y + 2.6, z + q * 1.6) * A(q * 0.35, 0.6, 0), rgb(160, 235, 255), M.Glass, leve({ Transparency = 0.15 })) end
		elseif tema == 4 then
			P("Tocha", V(2, 5, 2), V(x, y + 2.5, z), rgb(48, 36, 40), M.Basalt, leve())
			esfera("Fogo", 3.2, x, y + 6, z, rgb(255, 80, 15), M.Neon)
			esfera("Fogo", 1.8, x, y + 8, z, rgb(255, 205, 80), M.Neon)
		elseif tema == 5 then
			P("Haste", V(0.5, 7, 0.5), V(x, y + 3.5, z), rgb(190, 180, 240), nil, leve())
			esfera("Orbe", 3, x, y + 8.4, z, if i % 2 == 0 then t.detalhe else rgb(110, 235, 255), M.Neon)
			disco("Anel", 6, 0.25, em(x, y + 8.4, z) * A(0.4, 0, 0.3), rgb(230, 220, 255), nil)
		elseif tema == 6 then
			disco("Torre", 6, 6, em(x, y + 3, z), t.parede, M.Marble)
			for q = 0, 4 do disco("Cone", 7 - q * 1.5, 1.6, em(x, y + 6.6 + q * 1.5, z), cor) end
			esfera("Ponta", 1.4, x, y + 14.4, z, t.detalhe)
		elseif tema == 7 then
			if i % 2 == 0 then -- pirulito
				local vira = if math.abs(z + 15) < 1 then 0 else math.pi / 2
				P("Haste", V(0.8, 9, 0.8), V(x, y + 4.5, z), BR, nil, leve())
				for q = 0, 3 do disco("Pirulito", 8 - q * 2, 1 + q * 0.25, em(x, y + 11.4, z) * A(0, vira, 0) * A(math.pi / 2, 0, 0), if q % 2 == 0 then cor else BR) end
			else -- bolinho
				disco("Forminha", 5, 3.4, em(x, y + 1.7, z), rgb(146, 88, 66))
				for q = 0, 2 do disco("Creme", 6.4 - q * 1.8, 1.8, em(x, y + 4.2 + q * 1.7, z), if q % 2 == 0 then cor:Lerp(BR, 0.45) else BR) end
				esfera("Cereja", 2.2, x, y + 9.8, z, rgb(232, 44, 84))
			end
		elseif tema == 8 then
			if i % 2 == 0 then -- ovo de dinossauro no ninho
				disco("Ninho", 6.4, 1.6, em(x, y + 0.8, z), rgb(128, 94, 58), M.Grass)
				esfera("OvoDino", 5.4, x, y + 3.6, z, rgb(250, 238, 206)) esfera("OvoDino", 4.2, x, y + 5.7, z, rgb(250, 238, 206))
				for q = 0, 3 do esfera("Pinta", 1.4, x + math.cos(q * 1.57 + 0.6) * 2.1, y + 3.4 + q % 2 * 1.6, z + math.sin(q * 1.57 + 0.6) * 2.1, cor) end
			else -- garra de osso
				for q = 0, 2 do disco("Garra", 2.8 - q * 0.8, 3.4, em(x, y + 1.7 + q * 3.2, z) * A(0, 0, -s * q * 0.14), rgb(244, 234, 208)) end
			end
		end
	end
	for _, s in { -1, 1 } do
		if tema == 3 then -- pingentes de gelo na beira do teto
			for k = 0, 33 do local h = rng:NextNumber(1.6, 4.6) P("Pingente", V(0.8, h, 0.8), C(s * 48.4, 47 - h / 2, -22 - k * 6.1) * A(0, 0.8, 0), rgb(190, 240, 255), M.Glass, leve({ Transparency = 0.1 })) end
			P("NeveBeira", V(3, 1.6, 211), V(s * 49.4, 49.4, -121.5), BR, M.Snow, leve())
		elseif tema == 4 then -- lava escorrendo pela parede
			for k = 0, 13 do if (3 + k * 14.6 + 5) % 40 < 13 or (3 + k * 14.6 + 5) % 40 > 31 then continue end local h = rng:NextNumber(10, 32) P("Lava", V(0.5, h, rng:NextNumber(1.4, 3)), V(s * 94.7, 45 - h / 2, -26 - k * 14.6), rgb(255, 72, 12), M.Neon, leve()) end
			for k = 0, 5 do local h = rng:NextNumber(12, 34) P("Lava", V(rng:NextNumber(1.2, 2.6), h, 0.5), V(s * (51 + k * 8), 45 - h / 2, -12.7), rgb(255, 72, 12), M.Neon, leve()) end
		elseif tema == 5 then -- estrelas nas paredes
			for k = 0, 23 do local q = rng:NextNumber(0.8, 1.7) P("Estrela", V(0.3, q, q), C(s * 94.6, rng:NextNumber(34, 44), -24 - k * 8.6) * A(0.785, 0, 0), if k % 3 == 0 then t.detalhe else rgb(200, 245, 255), M.Neon, leve()) end
			for k = 0, 11 do local q = rng:NextNumber(0.9, 1.9) P("Estrela", V(q, q, 0.3), C(s * rng:NextNumber(50, 93), rng:NextNumber(6, 43), -12.8) * A(0, 0, 0.785), if k % 3 == 0 then t.detalhe else rgb(200, 245, 255), M.Neon, leve()) end
		end
	end
	for _, s in { -1, 1 } do
		if tema == 7 then -- cobertura escorrendo no alto da parede e granulado no teto
			for k = 0, 23 do
				local h = rng:NextNumber(3, 9)
				P("Cobertura", V(0.7, h, 6), V(s * 97.3, 44.6 - h / 2, -22 - k * 8.8), rgb(146, 88, 66), nil, leve())
				disco("Pingo", 6, 0.7, em(s * 97.3, 44.6 - h, -22 - k * 8.8) * A(0, 0, math.pi / 2), rgb(146, 88, 66))
			end
			for k = 0, 5 do
				local h = rng:NextNumber(3, 8)
				P("Cobertura", V(6.4, h, 0.6), V(s * (51 + k * 8), 44.6 - h / 2, -12.6), rgb(146, 88, 66), nil, leve())
				disco("Pingo", 6.4, 0.6, em(s * (51 + k * 8), 44.6 - h, -12.6) * A(math.pi / 2, 0, 0), rgb(146, 88, 66))
			end
			for k = 0, 25 do
				P("Granulado", V(3.4, 0.5, 0.9), C(s * 73, 46.6, -121) * A(0, 0, -s * 0.075) * C(rng:NextNumber(-20, 20), 0.8, rng:NextNumber(-100, 100)) * A(0, rng:NextNumber(0, 3), 0), ({ BR, t.detalhe, rgb(255, 90, 90), rgb(110, 170, 255) })[k % 4 + 1], nil, leve())
			end
		elseif tema == 8 then -- cipos na parede e placas de estegossauro no teto
			for k = 0, 23 do
				local h = rng:NextNumber(8, 30)
				P("Cipo", V(0.6, h, rng:NextNumber(1.2, 2.6)), V(s * 97.2, 45 - h / 2, -22 - k * 8.8), if k % 2 == 0 then rgb(74, 140, 62) else rgb(104, 170, 74), M.Grass, leve())
			end
			for k = 0, 5 do
				local h = rng:NextNumber(8, 26)
				P("Cipo", V(rng:NextNumber(1.2, 2.6), h, 0.6), V(s * (51 + k * 8), 45 - h / 2, -12.6), if k % 2 == 0 then rgb(74, 140, 62) else rgb(104, 170, 74), M.Grass, leve())
			end
			for k = 0, 12 do
				local g = 6 + 5 * math.sin((k + 0.5) / 13 * math.pi)
				P("PlacaDino", V(1.2, g, g), C(s * 76, 47.2 + g * 0.72, -26 - k * 15.8) * A(math.pi / 4, 0, 0), if k % 2 == 0 then t.b else t.detalhe, nil, leve())
			end
		end
	end
	-- monumento atras do gol
	local Z = -322
	if tema == 2 then
		local s0 = em(0, 66, Z) * A(math.pi / 2, 0, 0)
		for q = 0, 15 do P("Raio", V(7, if q % 2 == 0 then 24 else 16, 3), em(0, 66, Z - 2) * A(0, 0, q * math.pi / 8) * C(0, 42, 0), if q % 2 == 0 then rgb(255, 170, 50) else rgb(255, 215, 90), nil, leve()) end
		disco("Sol", 66, 5, s0, rgb(255, 205, 70), nil)
		disco("SolDentro", 56, 5.6, s0, rgb(255, 224, 110), nil)
		for _, s in { -1, 1 } do
			P("Oculos", V(19, 13, 2), V(s * 11.5, 72, Z + 4), rgb(24, 22, 40), nil, leve())
			P("Reflexo", V(3, 14, 0.4), C(s * 11.5 - 4, 72, Z + 5.1) * A(0, 0, -0.5) * CFrame.new(0, 0, 0), rgb(110, 210, 255), nil, leve({ Size = V(2.4, 11, 0.4) }))
			esfera("Bochecha", 9, s * 21, 58, Z + 1, rgb(255, 150, 90))
			for k = 0, 8 do disco("Tronco", 7 - k * 0.4, 9, em(s * (62 + k * k * 0.16), 4 + k * 8.4, Z + 14), if k % 2 == 0 then rgb(170, 122, 76) else rgb(150, 104, 62), M.Wood) end
			for q = 0, 7 do
				local f = em(s * 72.5, 78, Z + 14) * A(0, q * math.pi / 4, 0)
				P("Folha", V(17, 1, 6), f * C(8, 1, 0) * A(0, 0, 0.12), rgb(70, 195, 90), nil, leve())
				P("Folha", V(15, 1, 5), f * C(22, -2.6, 0) * A(0, 0, -0.5), rgb(56, 170, 80), nil, leve())
			end
			for q = 0, 2 do esfera("Coco", 5, s * 72.5 + q * 4 - 4, 73, Z + 18, rgb(110, 72, 44)) end
		end
		P("Ponte", V(6, 2, 2), V(0, 74, Z + 4), rgb(24, 22, 40), nil, leve())
		for q = -4, 4 do P("Sorriso", V(4, 2.4, 2), C(q * 3.4, 52 + q * q * 0.42, Z + 3.6) * A(0, 0, q * 0.2), rgb(200, 80, 50), nil, leve()) end
	elseif tema == 3 then
		esfera("Neve", 66, 0, 22, Z, BR, M.Snow)
		esfera("Neve", 46, 0, 64, Z, BR, M.Snow)
		esfera("Cabeca", 34, 0, 96, Z, BR, M.Snow)
		disco("Cachecol", 33, 6, em(0, 81, Z), t.a)
		disco("Cachecol", 33.6, 1.6, em(0, 81, Z), BR)
		P("CachecolPonta", V(7, 20, 3), C(9, 70, Z + 21) * A(0.12, 0, 0.12), t.a, nil, leve())
		disco("Aba", 36, 2, em(0, 109, Z), rgb(34, 40, 78)) disco("Cartola", 24, 18, em(0, 118, Z), rgb(34, 40, 78)) disco("Fita", 24.6, 4, em(0, 112.5, Z), t.detalhe)
		for _, s in { -1, 1 } do
			esfera("Olho", 5, s * 6.4, 100, Z + 14.6, ESC)
			P("Braco", V(30, 2.6, 2.6), C(s * 34, 70, Z) * A(0, 0, s * 0.5), rgb(120, 84, 60), M.Wood, leve())
			P("Dedo", V(9, 1.8, 1.8), C(s * 48, 80, Z) * A(0, 0, s * 1.3), rgb(120, 84, 60), M.Wood, leve())
			for q = 0, 5 do local h = rng:NextNumber(34, 78) P("Gelo", V(10, h, 10), C(s * (42 + q * 7.4), h / 2 - 4, Z + rng:NextNumber(-16, 12)) * A(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, 3), -s * rng:NextNumber(0.05, 0.25)), if q % 2 == 0 then rgb(130, 215, 250) else rgb(180, 238, 255), M.Glass, leve({ Transparency = 0.1 })) end
		end
		for q = 0, 5 do disco("Cenoura", 5 - q * 0.8, 3, em(0, 95, Z + 17.5 + q * 2.6) * A(math.pi / 2, 0, 0), rgb(255, 140, 50)) end
		for q = -3, 3 do esfera("Boca", 2.2, q * 2.6, 88 + q * q * 0.36, Z + 15, ESC) end
		for q = 0, 2 do esfera("Botao", 4.4, 0, 54 + q * 9, Z + 21.4 + (if q == 1 then 1.4 else 0), ESC) end
	elseif tema == 4 then
		Z -= 16
		for q = 0, 10 do disco("Vulcao", 136 - q * 10.2, 9, em(0, 3 + q * 8, Z - 14) * A(0, q, 0), if q % 2 == 0 then rgb(74, 54, 58) else rgb(90, 66, 66), M.Basalt) end
		disco("Cratera", 30, 2, em(0, 88, Z - 14), rgb(255, 90, 20), M.Neon)
		for q, cfg in { { 0.5, 5 }, { 1.2, 9 }, { 1.95, 7 }, { 2.7, 9 } } do
			for k = 0, cfg[2] do
				local raio, larg, topo = 17.2 + k * 5.1, 6 + k * 0.9, 87.5 - k * 8
				local a = cfg[1] + math.sin(k * 0.9 + q) * 0.08
				local d = V(math.cos(a), 0, math.sin(a))
				local cor = if k % 2 == 0 then rgb(255, 72, 12) else rgb(255, 88, 18)
				P("Lava", V(larg, 8.8, 1.6), CFrame.lookAlong(V(0, topo - 4.2, Z - 14) + d * raio, d), cor, M.Neon, leve())
				P("Lava", V(larg, 1, 6.5), CFrame.lookAlong(V(0, topo - 8, Z - 14) + d * (raio + 2.6), d), cor, M.Neon, leve())
			end
		end
		local boca = P("Boca", V(22, 1, 22), V(0, 90, Z - 14), rgb(255, 150, 40), M.Neon, leve({ Transparency = 1 }))
		local f = Instance.new("ParticleEmitter")
		f.Texture, f.Rate, f.Lifetime, f.Speed, f.SpreadAngle = "rbxasset://textures/particles/smoke_main.dds", 7, NumberRange.new(6, 9), NumberRange.new(9, 15), Vector2.new(14, 14)
		f.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 14), NumberSequenceKeypoint.new(1, 46) })
		f.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.45), NumberSequenceKeypoint.new(1, 1) })
		f.Color, f.LightInfluence, f.RotSpeed, f.Rotation = ColorSequence.new(rgb(120, 82, 84), rgb(66, 56, 70)), 0.4, NumberRange.new(-12, 12), NumberRange.new(0, 360)
		f.Parent = boca
		local b = Instance.new("ParticleEmitter")
		b.Name, b.Texture, b.Rate, b.Lifetime, b.Speed, b.SpreadAngle = "Brasas", "rbxasset://textures/particles/sparkles_main.dds", 22, NumberRange.new(2, 4), NumberRange.new(26, 46), Vector2.new(24, 24)
		b.Acceleration, b.Size, b.Color, b.LightEmission = V(0, -14, 0), NumberSequence.new(2.6, 0.4), ColorSequence.new(rgb(255, 215, 110), rgb(255, 90, 30)), 0.8
		b.Parent = boca
		for _, s in { -1, 1 } do for q = 0, 3 do local h = rng:NextNumber(30, 56) P("Pedra", V(13, h, 13), C(s * (62 + q * 6), h / 2 - 5, Z + 6 + rng:NextNumber(-4, 14)) * A(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 3), -s * 0.15), rgb(60, 45, 50), M.Basalt, leve()) end end
	elseif tema == 5 then
		esfera("Planeta", 62, 0, 74, Z, rgb(160, 90, 240))
		for q = -2, 2 do disco("Faixa", math.sqrt(31.3 ^ 2 - (q * 9) ^ 2) * 2, 4, em(0, 74, Z) * A(0.3, 0, 0.3) * C(0, q * 9, 0), if q % 2 == 0 then rgb(255, 120, 215) else rgb(110, 60, 200)) end
		disco("AnelPlaneta", 112, 1, em(0, 74, Z) * A(0.34, 0, 0.3), rgb(110, 235, 255), M.Neon, { Transparency = 0.35 })
		disco("AnelPlaneta", 96, 1.4, em(0, 74, Z) * A(0.34, 0, 0.3), rgb(255, 200, 250), nil, { Transparency = 0.2 })
		for q, l in { { -58, 100, 20, rgb(255, 205, 110) }, { 62, 112, 15, rgb(110, 220, 255) }, { -74, 58, 12, rgb(255, 120, 190) } } do esfera("Lua", l[3], l[1], l[2], Z + 6, l[4]) esfera("CrateraLua", l[3] * 0.4, l[1] + l[3] * 0.18, l[2] + l[3] * 0.12, Z + 6 + l[3] * 0.36, l[4]:Lerp(ESC, 0.25)) end
		local fg = em(60, 62, Z + 16) * A(0, 0, -0.45)
		disco("Foguete", 13, 26, fg, BR) for q = 0, 4 do disco("Bico", 13 - q * 2.6, 3, fg * C(0, 14.5 + q * 2.8, 0), rgb(255, 90, 120)) end
		disco("Janela", 7, 1, fg * C(0, 5, 6.4) * A(math.pi / 2, 0, 0), rgb(80, 210, 255), M.Neon)
		for q = 0, 2 do P("Aleta", V(9, 11, 1.4), fg * A(0, q * 2.094, 0) * C(8, -10, 0), rgb(255, 90, 120), nil, leve()) disco("Chama", 9 - q * 2.6, 6, fg * C(0, -15 - q * 5, 0), if q == 0 then rgb(255, 150, 50) else rgb(255, 220, 110), M.Neon) end
		for q = 1, 44 do local d = rng:NextNumber(1.2, 3.4) P("Estrela", V(d, d, 0.6), C(rng:NextNumber(-150, 150), rng:NextNumber(56, 165), Z - rng:NextNumber(10, 44)) * A(0, 0, 0.785), if q % 4 == 0 then t.detalhe else rgb(225, 245, 255), M.Neon, leve()) end
	elseif tema == 6 then
		P("Castelo", V(74, 52, 30), V(0, 26, Z), t.parede, M.Marble, leve())
		for q = -4, 4 do P("Ameia", V(5, 5, 30), V(q * 8.6, 54, Z), t.parede, M.Marble, leve()) end
		for q, l in { { -42, 74, 20 }, { 42, 74, 20 }, { -64, 56, 16 }, { 64, 56, 16 }, { 0, 82, 30 } } do
			disco("Torre", l[3], l[2], em(l[1], l[2] / 2, Z + 4), t.parede:Lerp(t.base, 0.15), M.Marble)
			disco("Anel", l[3] + 3, 3, em(l[1], l[2], Z + 4), t.detalhe)
			if q < 5 then
				for k = 0, 6 do disco("Telhado", (l[3] + 3) * (1 - k / 7), 4.2, em(l[1], l[2] + 3 + k * 3.8, Z + 4), if q % 2 == 1 then t.b else t.b:Lerp(BR, 0.2)) end
				P("Bandeira", V(9, 5, 0.4), V(l[1] + 4.6, l[2] + 32, Z + 4), t.detalhe, nil, leve()) P("Haste", V(0.7, 9, 0.7), V(l[1], l[2] + 30, Z + 4), BR, nil, leve())
			end
			for k = 0, 2 do P("Vitral", V(4, 9, 1), V(l[1], l[2] - 12 - k * 15, Z + 4 + l[3] / 2), rgb(150, 100, 240), M.Neon, leve()) end
		end
		disco("Coroa", 40, 10, em(0, 90, Z + 4), t.detalhe) disco("CoroaDentro", 34, 10.6, em(0, 90, Z + 4), t.b:Lerp(ESC, 0.3))
		for q = 0, 9 do local cf = em(0, 100, Z + 4) * A(0, q * math.pi / 5, 0) * C(0, 0, 18) P("Ponta", V(7, 13, 3), cf, t.detalhe, nil, leve()) P("Joia", V(4, 4, 1), cf * C(0, -9, 2) * A(0, 0, 0.785), if q % 2 == 0 then rgb(255, 70, 120) else rgb(90, 220, 255), M.Neon, leve()) P("Bola", V(5, 5, 5), cf * C(0, 8.5, 0), rgb(255, 232, 150), nil, leve({ Shape = BALL })) end
	end
end

-- Planta ou enfeite pequeno do tema, com no maximo ~7 de largura.
function B.planta(K, tema, x, z, e, rng)
	local P, leve, t = K.P, K.leve, K.t
	local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
	local function bola(nome, d, bx, by, bz, cor, mat) P(nome, V(d, d, d), V(bx, by, bz), cor, mat, leve({ Shape = BALL })) end
	local function disco(nome, d, alt, bx, by, bz, cor, mat) P(nome, V(alt, d, d), C(bx, by, bz) * up, cor, mat, leve({ Shape = CYL })) end
	if tema == 1 then
		disco("Tronco", 1.4 * e, 6 * e, x, 3 * e, z, rgb(122, 82, 52), M.Wood)
		bola("Copa", 6 * e, x, 7.4 * e, z, rgb(74, 180, 78), M.Grass) bola("Copa", 4.2 * e, x + 1.4 * e, 9.6 * e, z + 0.6, rgb(104, 208, 96), M.Grass)
	elseif tema == 2 then
		local cf = C(x, 0, z) * A(0, rng:NextNumber(0, 6), 0)
		for k = 0, 4 do P("Tronco", V(1.3 - k * 0.1, 2.7 * e, 1.3 - k * 0.1), cf * C(k * k * 0.12, 1.3 * e + k * 2.4 * e, 0) * A(0, 0, -k * 0.06), rgb(170, 124, 78), M.Wood, leve()) end
		for k = 0, 5 do P("Folha", V(5 * e, 0.3, 1.6), cf * C(2, 12.6 * e, 0) * A(0, k * 1.047, 0) * C(2.4 * e, -0.5, 0) * A(0, 0, -0.35), if k % 2 == 0 then rgb(60, 185, 85) else rgb(90, 210, 100), nil, leve()) end
	elseif tema == 3 then
		disco("Tronco", 1.3 * e, 3 * e, x, 1.5 * e, z, rgb(102, 74, 56), M.Wood)
		for k = 0, 3 do disco("Pinheiro", (7 - k * 1.7) * e, 1.5 * e, x, (3 + k * 2.1) * e, z, rgb(58, 138, 112)) disco("PinheiroNeve", (6.2 - k * 1.7) * e, 0.5 * e, x, (3.98 + k * 2.1) * e, z, BR, M.Snow) end
	elseif tema == 4 then
		P("Tronco", V(1.4 * e, 7 * e, 1.4 * e), C(x, 3.5 * e, z) * A(0.05, 0.4, 0.06), rgb(44, 34, 38), M.Slate, leve())
		for k = 0, 3 do P("Galho", V(0.7 * e, 4.4 * e, 0.7 * e), C(x, (5 + k * 0.8) * e, z) * A(0, k * 1.6, 0) * C(1.4 * e, 1.2 * e, 0) * A(0, 0, -0.8), rgb(44, 34, 38), M.Slate, leve()) bola("Brasa", 1.1 * e, x + math.cos(k * 1.6) * 3 * e, (7.8 + k * 0.8) * e, z - math.sin(k * 1.6) * 3 * e, rgb(255, 80, 15), M.Neon) end
	elseif tema == 5 then
		disco("Base", 5 * e, 0.6, x, 0.4, z, rgb(58, 44, 118))
		for k = 0, 4 do local h = (8 - k * 1.3) * e P("Cristal", V(1.4 * e, h, 1.4 * e), C(x, h * 0.42, z) * A(0, k * 1.257, 0) * C(if k == 0 then 0 else 1.3 * e, 0, 0) * A(0, 0.78, if k == 0 then 0 else -0.28), if k % 2 == 0 then rgb(120, 230, 255) else rgb(255, 130, 225), M.Neon, leve()) end
	elseif tema == 7 then
		disco("Tronco", 0.8 * e, 7 * e, x, 3.5 * e, z, BR)
		for k = 0, 3 do P("Pirulito", V(1 + k * 0.2, (6.4 - k * 1.6) * e, (6.4 - k * 1.6) * e), C(x, 9 * e, z) * A(0, math.pi / 2, 0), if k % 2 == 0 then t.a else BR, nil, leve({ Shape = CYL })) end
		bola("Bala", 2.4 * e, x + 1.8 * e, 1.2 * e, z + 1 * e, t.b) bola("Bala", 1.8 * e, x - 1.6 * e, 0.9 * e, z + 1.2 * e, t.detalhe)
	elseif tema == 8 then
		disco("Tronco", 1.8 * e, 6 * e, x, 3 * e, z, rgb(122, 92, 62), M.Wood)
		for k = 0, 6 do P("Folha", V(1.9, 0.4, 6 * e), C(x, 6 * e, z) * A(0, k * 0.898, 0) * A(-0.25, 0, 0) * C(0, 0, 3 * e), if k % 2 == 0 then rgb(74, 156, 66) else rgb(112, 184, 78), nil, leve()) end
		bola("Pinha", 2.2 * e, x, 6.8 * e, z, rgb(240, 150, 60))
	else
		P("Vaso", V(3, 2.2, 3), V(x, 1.4, z), t.parede, M.Marble, {}) P("VasoBorda", V(3.4, 0.5, 3.4), V(x, 2.6, z), t.detalhe, nil, leve())
		for k = 0, 2 do bola("Copa", (3.6 - k * 0.8) * e, x, 4.2 * e + k * 2.7 * e, z, if k % 2 == 0 then rgb(74, 170, 90) else rgb(100, 196, 108), M.Grass) end
		bola("Ponta", 1 * e, x, 11.4 * e, z, t.detalhe)
	end
end

-- Ovo-bola gigante num pedestal com degraus, colunas douradas e placa (usa o ovo da area).
function B.monumento(X, tema, pasta, x, z)
	local K = B.novo(X, tema, pasta)
	local P, leve, t = K.P, K.leve, K.t
	local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
	local OURO, BRANCO, AZUL = Color3.fromRGB(255, 204, 60), Color3.fromRGB(250, 250, 255), Color3.fromRGB(24, 22, 78)
	local function disco(nome, d, alt, y, cor, mat, solido)
		local q = if solido then {} else leve()
		q.Shape = Enum.PartType.Cylinder
		return P(nome, V(alt, d, d), C(x, y, z) * A(0, 0, math.pi / 2), cor, mat, q)
	end
	disco("Pedestal", 6, 0.6, 1.8, BRANCO, nil, true)
	disco("PedestalFriso", 6.14, 0.16, 2.02, OURO)
	disco("Pedestal", 5, 0.5, 2.35, t.base, nil, true)
	disco("Pedestal", 3.4, 2, 3.6, BRANCO, nil, true)
	for q = 0, 7 do
		local a = q * math.pi / 4 + math.pi / 8
		P("PedestalColuna", V(0.42, 1.9, 0.42), C(x + math.cos(a) * 1.72, 3.55, z + math.sin(a) * 1.72) * A(0, -a, 0), OURO, nil, leve())
	end
	disco("PedestalAro", 4.1, 0.4, 4.7, OURO)
	disco("PedestalAro", 4.8, 0.36, 5.06, t.base)
	disco("PedestalAro", 4.95, 0.14, 5.26, OURO)
	-- placa virada para a avenida
	P("PlacaMoldura", V(3.5, 1.35, 0.3), C(x, 3.55, z + 1.95), OURO, nil, leve())
	local placa = P("PlacaMonumento", V(3.2, 1.05, 0.3), C(x, 3.55, z + 2.02), AZUL, nil, leve())
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.CanvasSize, g.LightInfluence, g.MaxDistance = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(320, 105), 0.4, 140
	local n = Instance.new("TextLabel")
	n.BackgroundTransparency, n.Size, n.Position, n.TextScaled = 1, UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), true
	n.Text, n.TextColor3, n.FontFace = "BOLA-OVO", OURO, Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	n.Parent = g
	g.Parent = placa
	-- luzinhas em volta, apontando para o ovo
	for q = 0, 3 do
		local a = q * math.pi / 2 + math.pi / 4
		local px, pz = x + math.cos(a) * 3.5, z + math.sin(a) * 3.5
		P("Holofote", V(0.7, 0.4, 0.7), C(px, 1.72, pz) * A(0, -a, 0), AZUL, nil, leve())
		P("HolofoteLuz", V(0.5, 0.12, 0.5), C(px, 1.96, pz) * A(0, -a, 0), Color3.fromRGB(255, 240, 180), Enum.Material.Neon, leve())
	end
	local ovo = game:GetService("ReplicatedStorage").ChuteDeAura.Arte.Ovos["Ovo" .. tema]:Clone()
	ovo.Name = "OvoMonumento"
	ovo:ScaleTo(7 / ovo.PrimaryPart.Size.X)
	ovo:PivotTo(C(X + x, 5.3 + ovo.PrimaryPart.Size.Y / 2 - 0.42, z))
	ovo.Parent = pasta
end

-- Tudo que da vida: praca, avenida, barracas, bilheteria, saidas, cameras, corrimaos.
function B.detalhes(X, tema, pasta)
	local K = B.novo(X, tema, pasta)
	local P, leve, letra, t = K.P, K.leve, K.letra, K.t
	local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
	local rng = Random.new(tema * 31)
	local primeiro = tema == 1
	local escuro = t.base:Lerp(ESC, 0.4)
	local folha = ({ rgb(84, 190, 86), rgb(96, 205, 96), rgb(226, 242, 252), rgb(92, 62, 62), rgb(120, 90, 215), rgb(96, 188, 104), rgb(255, 176, 210), rgb(92, 164, 72) })[tema]
	local flores = { t.a, t.b, t.detalhe }
	local function bola(nome, d, x, y, z, cor, mat) return P(nome, V(d, d, d), V(x, y, z), cor, mat, leve({ Shape = BALL })) end
	local function disco(nome, d, alt, cf, cor, mat, e) local q = leve(e) q.Shape = CYL return P(nome, V(alt, d, d), cf * up, cor, mat, q) end

	-- PRACA ---------------------------------------------------------
	if not primeiro then
		P("Calcada", V(27, 0.12, 41.4), V(0, 0.24, 8.7), t.base:Lerp(BR, 0.35), if tema == 4 then M.Slate else M.SmoothPlastic, { CanTouch = false, CastShadow = false })
		for _, s in { -1, 1 } do
			for k = 0, 5 do P("Ladrilho", V(4.6, 0.1, 4.6), C(s * 10.2, 0.27, -8 + k * 6.6) * A(0, 0.785, 0), if k % 2 == 0 then t.a:Lerp(BR, 0.25) else t.b:Lerp(BR, 0.25), nil, leve()) end
			P("MeioFio", V(0.7, 0.5, 41.4), V(s * 13.8, 0.4, 8.7), t.detalhe, nil, { CastShadow = false })
		end
		P("Calcada", V(22.4, 0.12, 6), V(-25.4, 0.23, 8), t.base:Lerp(BR, 0.35), if tema == 4 then M.Slate else M.SmoothPlastic, { CanTouch = false, CastShadow = false })
	else
		for _, s in { -1, 1 } do P("MeioFio", V(0.6, 0.5, 31), V(s * 7.5, 0.4, 14), t.detalhe, nil, { CastShadow = false }) end
	end
	-- canteiros junto da parede
	for _, s in { -1, 1 } do
		for k = 0, 2 do
			if primeiro and s == 1 and k > 0 then continue end -- lugar da Bola Gigante
			local x = s * (56.4 + k * 15.6)
			P("Canteiro", V(11, 1.7, 2.6), V(x, 0.95, -10.6), t.parede:Lerp(ESC, 0.12), t.mp, { CastShadow = false })
			P("Terra", V(10.2, 0.3, 1.9), V(x, 1.75, -10.6), rgb(96, 66, 48), M.Ground, leve())
			for q = -2, 2 do
				bola("Arbusto", 2.1, x + q * 2, 2.3, -10.6, folha:Lerp(ESC, if q % 2 == 0 then 0 else 0.1), if tema == 3 then M.Snow else M.Grass)
				bola("Flor", 0.6, x + q * 2 + 0.4, 3.2, -10.1, flores[(q + k) % 3 + 1], if t.aceso then M.Neon else nil)
			end
		end
	end
	-- postes de luz dos dois lados da avenida
	for _, z in { 28.7, 47.4 } do
		for _, x in { -88, -46, 46, 88 } do
			local d = if z < 38 then 1 else -1
			disco("PosteBase", 1.8, 0.9, C(x, 0.6, z), escuro)
			disco("PosteLuz", 0.55, 12, C(x, 6.5, z), t.base)
			P("Braco", V(0.35, 0.35, 2.4), V(x, 12.2, z + d * 1), t.base, nil, leve())
			P("Lanterna", V(1.3, 0.5, 1.3), V(x, 12.3, z + d * 2.2), t.detalhe, nil, leve())
			bola("Luz", 1.5, x, 11.4, z + d * 2.2, rgb(255, 240, 200), M.Neon)
		end
	end
	-- bancos, lixeiras
	for _, x in { -30, -16, 16, 30 } do
		P("BancoAssento", V(6, 0.35, 1.7), V(x, 1.7, 48.6), rgb(196, 138, 84), M.Wood)
		P("BancoCosta", V(6, 1.3, 0.3), C(x, 2.9, 49.5) * A(-0.15, 0, 0), rgb(196, 138, 84), M.Wood, leve())
		for _, q in { -2.2, 2.2 } do P("BancoPe", V(0.4, 1.4, 1.5), V(x + q, 0.85, 48.6), escuro, nil, leve()) end
	end
	for _, x in { -23, 23 } do
		disco("Lixeira", 1.7, 2.5, C(x, 1.5, 48.8), t.a) disco("LixeiraTampa", 1.95, 0.4, C(x, 2.9, 48.8), escuro)
	end
	-- barraquinhas
	local menu = ({ { "PIPOCA", "HOT DOG" }, { "SORVETE", "COCO" }, { "CHOCOLATE", "SOPA" }, { "CHURRASCO", "PIMENTA" }, { "SUCO", "ROSQUINHA" }, { "BOLO REAL", "SUCO DE UVA" }, { "ALGODÃO DOCE", "BRIGADEIRO" }, { "OVO FRITO", "ESPETINHO" } })[tema]
	for n, x in { -66, 66 } do
		local cor = if n == 1 then t.a else t.b
		local z = 49
		P("Balcao", V(12, 3.4, 2), V(x, 1.9, z - 1.6), cor)
		P("BalcaoTampo", V(12.6, 0.4, 2.6), V(x, 3.8, z - 1.6), BR, nil, { CastShadow = false })
		for q = -2, 2 do P("BalcaoFaixa", V(1.2, 3, 0.2), V(x + q * 2.4, 1.9, z - 2.65), BR, nil, leve()) end
		P("Fundo", V(12, 9.4, 0.5), V(x, 4.9, z + 1.7), cor:Lerp(ESC, 0.35), nil, { CastShadow = false })
		for _, s in { -1, 1 } do P("BarracaPoste", V(0.5, 9.4, 0.5), V(x + s * 5.9, 4.9, z - 2.4), BR, nil, leve()) end
		for q = 0, 6 do P("Toldo", V(1.9, 0.4, 6.4), C(x - 5.7 + q * 1.9, 9.7, z - 1) * A(-0.22, 0, 0), if q % 2 == 0 then cor else BR, nil, leve({ CastShadow = true })) end
		local pl = P("PlacaBarraca", V(12, 2.6, 0.4), V(x, 12, z + 0.6), rgb(24, 18, 58), nil, leve())
		letra(pl, Enum.NormalId.Front, menu[n], t.detalhe, 24)
		P("PlacaBorda", V(12.6, 3.2, 0.3), V(x, 12, z + 0.85), t.detalhe, nil, leve())
		for q = -1, 1 do -- comida no balcao
			disco("Copo", 1, 1.5, C(x + q * 3.4, 4.75, z - 1.6), if q == 0 then t.detalhe else BR)
			bola("Recheio", 1.2, x + q * 3.4, 5.8, z - 1.6, if q == 0 then BR else cor)
		end
	end
	-- bilheteria (no estadio 1 ficam ali os placares da equipe)
	if not primeiro then
		for _, s in { -1, 1 } do
			local x, cor = s * 37.5, if s < 0 then t.a else t.b
			P("Guiche", V(16, 11, 1), V(x, 5.7, -12.6), t.base, nil, leve())
			local topo = P("GuichePlaca", V(16, 2.6, 0.5), V(x, 12.7, -12.2), rgb(24, 18, 58), nil, leve())
			letra(topo, Enum.NormalId.Back, "BILHETERIA", t.detalhe, 22)
			for q = -1, 1, 2 do
				P("GuicheVidro", V(5.4, 4.6, 0.4), V(x + q * 3.8, 6.6, -11.95), rgb(255, 232, 170), M.Neon, leve({ Transparency = 0.35 }))
				P("GuicheBalcao", V(6, 0.5, 1.6), V(x + q * 3.8, 3.9, -11.4), BR, nil, leve())
				for k = -2, 2 do P("Toldo", V(1.2, 0.3, 2.6), C(x + q * 3.8 + k * 1.2, 9.9, -11.2) * A(0.35, 0, 0), if k % 2 == 0 then cor else BR, nil, leve()) end
			end
			local cz = P("Cartaz", V(14, 9, 0.4), V(x, 20.5, -12.7), cor, nil, leve())
			letra(cz, Enum.NormalId.Back, if s < 0 then "GOLAÇO!" else "TREINE!", BR, 20)
			P("CartazBorda", V(15, 10, 0.3), V(x, 20.5, -12.85), t.detalhe, nil, leve())
			-- mastros
			disco("MastroBase", 2, 0.8, C(s * 24.9, 0.6, -8), escuro)
			disco("Mastro", 0.5, 24, C(s * 24.9, 12.5, -8), BR)
			P("Pano1", V(4, 3.6, 0.2), V(s * 27.1, 22, -8), cor, nil, leve())
			bola("MastroPonta", 1, s * 24.9, 24.8, -8, t.detalhe)
		end
		for _, p in { { -89, 21 }, { -70, 22 }, { -24, 23 }, { 24, 23 }, { 89, 2 }, { 88, 22 } } do B.planta(K, tema, p[1], p[2], 0.85, rng) end
	else
		for _, p in { { -91, 20 }, { -72, 24 }, { 91, 24 }, { 50, 22 } } do B.planta(K, 1, p[1], p[2], 0.95, rng) end
	end
	if primeiro then -- canteiro redondo com a bola de folhas
		disco("CanteiroRedondo", 13, 1.4, C(46, 0.75, 9), t.parede)
		disco("Terra", 12, 0.3, C(46, 1.4, 9), rgb(96, 66, 48), M.Ground)
		for q = 0, 11 do local a = q * math.pi / 6 bola("Arbusto", 2, 46 + math.cos(a) * 4.9, 1.9, 9 + math.sin(a) * 4.9, folha, M.Grass) bola("Flor", 0.7, 46 + math.cos(a) * 5.2, 2.9, 9 + math.sin(a) * 5.2, flores[q % 3 + 1]) end
		B.monumento(X, tema, pasta, 46, 9)
	end
	-- atracao da praca
	local ax, az = 57, 8
	if tema == 2 then
		for q, c in { { 0, 0, 7, 6 }, { -5, 3, 4.4, 4 }, { 5, 3, 4.4, 4 }, { -4, -4, 4, 3.4 }, { 5, -4, 4, 3.4 } } do
			disco("Areia", c[3], c[4], C(ax + c[1], c[4] / 2 + 0.2, az + c[2]), rgb(236, 200, 128), M.Sand)
			for k = 0, 2 do disco("AreiaCone", c[3] * (0.95 - k * 0.3), 1.2, C(ax + c[1], c[4] + 0.8 + k * 1.2, az + c[2]), rgb(246, 216, 150), M.Sand) end
			P("Bandeira", V(1.6, 1, 0.15), V(ax + c[1] + 0.8, c[4] + 5.2, az + c[2]), flores[q % 3 + 1], nil, leve()) P("Haste", V(0.15, 2, 0.15), V(ax + c[1], c[4] + 4.7, az + c[2]), BR, nil, leve())
		end
		for q, x in { 74, 80 } do
			disco("GuardaSolHaste", 0.4, 9, C(x, 4.7, 10), BR)
			for k = 0, 3 do disco("GuardaSol", 9 - k * 2.4, 0.6, C(x, 8.6 + k * 0.6, 10 + (q - 1) * 0), if (k + q) % 2 == 0 then t.a else BR) end
		end
		bola("BolaPraia", 4.4, 38, 2.4, 14, BR) for q = 0, 2 do disco("BolaFaixa", 4.5, 0.7, C(38, 2.4, 14) * A(0, 0.3, 0) * A(math.pi / 2, 0, 0) * A(0, 0, math.pi / 2 + q * math.pi / 3), flores[q + 1]) end
	elseif tema == 3 then
		bola("Iglu", 19, ax, 0.6, az, rgb(232, 246, 255), M.Snow)
		for k = 0, 2 do local y = 1.6 + k * 2.6 disco("IgluLinha", math.sqrt(math.max(9.62 ^ 2 - (y - 0.6) ^ 2, 1)) * 2, 0.35, C(ax, y, az), rgb(160, 210, 240)) end
		P("IgluPorta", V(7, 8, 8), CFrame.new(ax, 1.4, az + 8.6) * A(0, math.pi / 2, 0) * A(0, 0, 0), rgb(214, 238, 252), M.Snow, leve({ Shape = CYL, Size = V(6, 8, 8) }))
		P("IgluDentro", V(0.4, 5.6, 5.6), CFrame.new(ax, 1.2, az + 11.7) * A(0, math.pi / 2, 0), rgb(36, 48, 90), nil, leve({ Shape = CYL }))
		bola("Neve", 5, 78, 2.4, 14, BR, M.Snow) bola("Neve", 3.6, 78, 5.8, 14, BR, M.Snow) bola("Neve", 2.6, 78, 8.4, 14, BR, M.Snow)
		disco("Chapeu", 2.8, 0.3, C(78, 9.6, 14), ESC) disco("Chapeu", 1.8, 1.6, C(78, 10.4, 14), ESC)
		P("Nariz", V(0.4, 0.4, 1.6), V(78, 8.4, 15.8), rgb(255, 140, 50), nil, leve()) for _, s in { -1, 1 } do bola("Olho", 0.4, 78 + s * 0.5, 8.9, 15.1, ESC) end
	elseif tema == 4 then
		disco("Lava", 17, 0.3, C(ax, 0.45, az), rgb(255, 72, 12), M.Neon)
		disco("Lava", 9, 0.3, C(ax, 0.55, az), rgb(255, 130, 40), M.Neon)
		for q = 0, 11 do local a = q * math.pi / 6 local d = rng:NextNumber(3, 4.6) P("Rocha", V(d, d * 0.9, d), C(ax + math.cos(a) * 9.6, 0.9, az + math.sin(a) * 9.6) * A(rng:NextNumber(0, 1), a, rng:NextNumber(0, 1)), if q % 2 == 0 then rgb(62, 46, 52) else rgb(80, 60, 62), M.Basalt, leve()) end
		for q = 0, 2 do disco("Ilha", 5 - q * 1.2, 1, C(ax, 0.9 + q, az), rgb(62, 46, 52), M.Basalt) end
		bola("OvoDragao", 4, ax, 5, az, rgb(210, 50, 40)) for q = 0, 5 do bola("Escama", 0.9, ax + math.cos(q * 1.05) * 1.75, 5 + (q % 3 - 1) * 0.9, az + math.sin(q * 1.05) * 1.75, rgb(255, 170, 60), M.Neon) end
	elseif tema == 5 then
		disco("Pouso", 18, 0.3, C(ax, 0.4, az), rgb(38, 28, 80)) disco("PousoAnel", 16, 0.3, C(ax, 0.47, az), t.detalhe, M.Neon) disco("PousoDentro", 14.6, 0.3, C(ax, 0.54, az), rgb(38, 28, 80))
		disco("Raio", 7, 10, C(ax, 5.6, az), rgb(130, 240, 255), M.Neon, { Transparency = 0.8 })
		disco("Disco", 15, 1.6, C(ax, 12, az), rgb(196, 200, 226), M.Metal) disco("Disco", 10, 1.4, C(ax, 13.4, az), rgb(160, 164, 200), M.Metal) disco("Disco", 9, 1.2, C(ax, 10.7, az), rgb(120, 124, 170), M.Metal)
		bola("Cupula", 7, ax, 14.4, az, rgb(120, 240, 255), M.Glass) for q = 0, 7 do bola("LuzDisco", 1.2, ax + math.cos(q * 0.785) * 7.3, 12, az + math.sin(q * 0.785) * 7.3, if q % 2 == 0 then t.detalhe else rgb(120, 255, 190), M.Neon) end
	elseif tema == 6 then
		disco("Fonte", 18, 1.6, C(ax, 1, az), t.parede, M.Marble) disco("Agua", 16, 0.3, C(ax, 1.75, az), rgb(90, 190, 255), M.Glass)
		disco("Coluna", 3, 5, C(ax, 4, az), t.parede, M.Marble) disco("Bacia", 9, 1, C(ax, 6.6, az), t.detalhe) disco("Agua", 8, 0.3, C(ax, 7.05, az), rgb(90, 190, 255), M.Glass)
		disco("Coluna", 1.8, 3.4, C(ax, 8.6, az), t.parede, M.Marble) bola("BolaOuro", 4, ax, 12, az, t.detalhe)
		for q = 0, 7 do P("Jato", V(0.5, 5.4, 0.5), C(ax, 4.2, az) * A(0, q * 0.785, 0) * C(5.4, 0, 0) * A(0, 0, 0.18), rgb(180, 230, 255), M.Glass, leve({ Transparency = 0.35 })) end
	elseif tema == 7 then -- fonte de chocolate com docinhos
		disco("Prato", 18, 1.4, C(ax, 0.9, az), t.parede) disco("Friso", 18.6, 0.5, C(ax, 1.5, az), t.a) disco("Chocolate", 15, 0.4, C(ax, 1.8, az), t.base)
		for q = 0, 2 do
			disco("Coluna", 3 - q * 0.6, 4, C(ax, 3.4 + q * 3.8, az), t.base)
			disco("Bacia", 11 - q * 3, 0.9, C(ax, 5.2 + q * 3.8, az), t.base:Lerp(BR, 0.15))
			disco("Cortina", 10.4 - q * 3, 3, C(ax, 3.7 + q * 3.8, az), t.base, nil, { Transparency = 0.2 })
		end
		bola("Cereja", 3, ax, 14.6, az, rgb(232, 44, 84))
		for q = 0, 7 do bola("Doce", 1.8, ax + math.cos(q * 0.785) * 8, 2.2, az + math.sin(q * 0.785) * 8, ({ t.a, t.b, t.detalhe, BR })[q % 4 + 1]) end
	elseif tema == 8 then -- filhote de dinossauro numa pocinha
		disco("Margem", 18, 0.5, C(ax, 0.35, az), rgb(142, 108, 72), M.Ground) disco("Poca", 15, 0.5, C(ax, 0.45, az), rgb(72, 176, 190))
		local v, claro = t.a, rgb(196, 230, 150)
		bola("Corpo", 7.4, ax, 4.4, az, v) bola("Barriga", 6.2, ax, 4.1, az + 0.9, claro) bola("Cabeca", 5.4, ax, 9.4, az + 0.8, v) bola("Focinho", 3.6, ax, 8.7, az + 2.8, claro)
		for _, q in { -1, 1 } do
			bola("Pe", 2.8, ax + q * 2.2, 1.3, az + 1, v) bola("Mao", 1.6, ax + q * 3.3, 5, az + 1.9, v)
			bola("Olho", 1.5, ax + q * 1.4, 10.8, az + 2.6, BR) bola("Pupila", 0.9, ax + q * 1.45, 10.9, az + 3.1, ESC)
		end
		for q = 0, 3 do bola("Rabo", 3.4 - q * 0.7, ax, 2.8 - q * 0.3, az - 3.6 - q * 1.8, v) end
		for q = 0, 4 do P("Crista", V(0.7, 1.9, 1.9), C(ax, 12 - q * 1.9, az + 0.4 - math.sin(q * 0.8) * 3.4) * A(math.pi / 4, 0, 0), t.b, nil, leve()) end
	end

	-- POR DENTRO ----------------------------------------------------
	for _, s in { -1, 1 } do
		local cor = if s < 0 then t.a else t.b
		-- atras de quem chuta
		local pu = P("Publicidade", V(21, 3, 0.5), V(s * 31, 1.9, -19), escuro, nil, leve())
		letra(pu, Enum.NormalId.Front, if s < 0 then "CHUTA!" else "NO CANTO!", if s < 0 then t.detalhe else BR, 14)
		local mu = P("Mural", V(24, 9, 0.4), V(s * 32, 15, -17.3), cor, nil, leve())
		letra(mu, Enum.NormalId.Front, if s < 0 then "TREINE" else "VENÇA", BR, 14)
		P("MuralBorda", V(25, 10, 0.3), V(s * 32, 15, -17.15), t.detalhe, nil, leve())
		-- saidas entre os setores
		for k = 0, 3 do
			local z = -73 - k * 38
			P("SaidaParede", V(0.9, 18.9, 4.2), V(s * 76.45, 9.45, z), t.base:Lerp(ESC, 0.15), nil, { CastShadow = false })
			P("SaidaPorta", V(0.3, 4, 2.8), V(s * 75.9, 14.6, z), rgb(18, 16, 34), nil, leve())
			local sp = P("SaidaPlaca", V(0.4, 1, 3.2), V(s * 75.85, 17.2, z), rgb(30, 160, 90), nil, leve())
			letra(sp, if s < 0 then Enum.NormalId.Right else Enum.NormalId.Left, "SAÍDA", BR, 30)
		end
		-- vidro e postes da guarda do segundo andar
		for k = 0, 4 do P("Vidro", V(0.12, 3, 38), V(s * 78.2, 22.4, -38.6 - k * 41.2), t.vidro, M.Glass, leve({ Transparency = 0.72 })) end
		for k = 0, 15 do P("GuardaPoste", V(0.22, 3.8, 0.22), V(s * 78.2, 22.4, -20 - k * 13.6), BR, nil, leve()) end
		-- escoras da cobertura e caixas de som
		for k = 0, 4 do
			local z0 = -21 - k * 40
			for q = -1, 1, 2 do
				local a, b = V(s * 52, 46.2, z0 - 20 + q * 18.6), V(s * 72, 44.8, z0 - 20)
				P("Escora", V(0.5, 0.5, (a - b).Magnitude), CFrame.lookAt((a + b) / 2, b), t.base:Lerp(BR, 0.35), nil, leve())
			end
			P("CaboSom", V(0.2, 3, 0.2), V(s * 56, 44.6, z0 - 20), escuro, nil, leve())
			P("CaixaSom", V(2.4, 4.4, 3), C(s * 56, 41, z0 - 20) * A(0, 0, -s * 0.2), escuro, nil, leve())
			for q = -1, 1, 2 do disco("AltoFalante", 1.6, 0.2, C(s * 56, 41, z0 - 20) * A(0, 0, -s * 0.2) * C(-s * 1.25, q * 1.05, 0) * A(0, 0, math.pi / 2), rgb(120, 124, 150)) end
		end
		-- cameras de TV na beira do campo
		for _, z in { -72, -192 } do
			local c = C(s * 47, 0, z) * A(0, if s < 0 then -math.pi / 2 else math.pi / 2, 0)
			for q = 0, 2 do P("Tripe", V(0.25, 3.6, 0.25), c * C(0, 2, 0) * A(0, q * 2.094, 0) * C(0, 0, 0.7) * A(0.35, 0, 0), escuro, nil, leve()) end
			P("Camera", V(1.1, 1.3, 2.2), c * C(0, 4.4, 0), rgb(48, 50, 66), nil, leve())
			disco("Lente", 0.9, 0.8, c * C(0, 4.4, -1.4) * A(math.pi / 2, 0, 0), rgb(90, 190, 255), M.Glass)
			P("CameraLuz", V(0.3, 0.3, 0.3), c * C(0.3, 5.2, 0.6), rgb(255, 50, 50), M.Neon, leve())
		end
		-- fotografos e canhao de papel atras do gol
		for k = 0, 1 do
			local x = s * (25.5 + k * 5)
			P("Banquinho", V(1.8, 0.7, 1.8), V(x, 0.8, -231.6), escuro, nil, leve())
			local f = B.torcedor(tema, s, rng, C(X + x, 1.2, -231.6) * A(0, math.pi, 0), pasta, 2 + k * 3)
			f.Name = "Fotografo"
			P("Maquina", V(1.1, 0.8, 0.8), V(x, 3.1, -229.9), rgb(36, 36, 48), nil, leve())
			disco("Lente", 0.7, 0.9, C(x, 3.1, -229.2) * A(math.pi / 2, 0, 0), rgb(80, 84, 110))
		end
		P("CanhaoBase", V(2, 0.8, 2), V(s * 21.4, 0.85, -226), escuro, nil, leve())
		disco("Canhao", 1.4, 3.6, C(s * 21.4, 2.6, -226) * A(0.4, 0, s * 0.3), cor) disco("CanhaoBoca", 1.7, 0.5, C(s * 21.4, 2.6, -226) * A(0.4, 0, s * 0.3) * C(0, 1.8, 0), t.detalhe)
		if not primeiro then -- faixa entre o campo e a arquibancada
			P("Pista", V(5, 0.1, 196), V(s * 47.7, 0.24, -138), t.base:Lerp(BR, 0.3), nil, leve())
		end
	end
end

-- Copia as pecas do estadio 1 para outro campo, com as cores do tema.
function B.copiar(origens, X, tema, pasta)
	local t = B.Temas[tema]
	local ciclo = { t.a, t.b, t.detalhe, BR }
	local n = 0
	for _, o in origens do
		local c = o:Clone()
		for _, p in c:GetDescendants() do
			if p:IsA("BasePart") then
				local dx = p.Position.X - 400
				p.CFrame += Vector3.new(X - 400, 0, 0)
				local _, sat, val = p.Color:ToHSV()
				local lado = if math.abs(dx) < 42 and p.Position.Z < -236 then t.a:Lerp(t.b, math.clamp((dx + 42) / 84, 0, 1)) elseif dx < 0 then t.a else t.b
				if p.Name == "Pano1" or p.Name == "Pano2" or p.Name == "Bandeirinha" then
					n += if p.Name == "Pano2" then 0 else 1
					p.Color = ciclo[(math.floor(p.Position.Z / 20) + math.floor(math.abs(dx) / 5)) % 4 + 1]
					if p.Name == "Pano2" then p.Color = p.Color:Lerp(BR, 0.3) end
				elseif p.Name == "Degrau" or p.Name == "Escada" then
					p.Color = if p.Name == "Escada" then t.parede else t.degrau:Lerp(ESC, if val < 0.8 then 0.12 else 0)
					if p.Name == "Degrau" then p.Material = Enum.Material.SmoothPlastic end
				elseif p.Name == "ParedeFundo" or p.Name == "Parede" then
					p.Color = t.base
				elseif p.Name == "Publicidade" then
					p.Color = ({ t.a, t.b, t.base, ESC })[math.floor(math.abs(p.Position.Z) / 19) % 4 + 1]:Lerp(ESC, 0.25)
				elseif sat > 0.35 then
					p.Color = if val < 0.45 then lado:Lerp(ESC, 0.7) else lado:Lerp(if sat < 0.72 then BR else ESC, if sat < 0.72 then 0.22 else 0.06)
				end
			end
		end
		c.Parent = pasta
	end
end

return B
