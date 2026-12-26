-- Maquina de fusao (workspace.ChuteDeAura.MaquinaFusao): a janela com os repetidos e a cena de quem sai da maquina.
-- Quem confere e gasta as copias e o servidor (Liga, acao "Fundir"); aqui so pedimos e mostramos.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Http = game:GetService("HttpService")
local pasta = script.Parent
local Config = require(pasta.Config)
local Clube = require(pasta.Clube)
local Kit = require(pasta.Kit)
local Modelos = require(pasta.Modelos)
local AnimaCraque = require(pasta.AnimaCraque)

local FusaoUI = {}
-- >>> AJUSTE AQUI <<<
local MAXIMO = 24 -- cartas na tela de uma vez; os mais perto de fundir vem primeiro
local FALA = { [2] = "OURO!", [3] = "DIAMANTE!" }
local BOTAO = { "VIRAR OURO", "VIRAR DIAMANTE" }
local COR = { [2] = Color3.fromRGB(255, 205, 45), [3] = Color3.fromRGB(70, 200, 255) }
local VERDE, CINZA, BRANCO = Color3.fromRGB(40, 185, 75), Color3.fromRGB(95, 100, 125), Color3.new(1, 1, 1)
local jogador = Players.LocalPlayer

local function colecao()
	local ok, ed = pcall(Http.JSONDecode, Http, jogador:GetAttribute("Edicoes") or "{}")
	local d = { edicoes = if ok and type(ed) == "table" then ed else {}, colecao = {} }
	for _, c in Config.Craques do
		local q = jogador:GetAttribute("Tem_" .. c.id)
		if q and q > 0 then
			d.colecao[c.id] = q
		end
	end
	return d
end

-- cartas normais e douradas, as prontas primeiro
local function listar()
	local d, lista = colecao(), {}
	for _, c in Config.Craques do
		if d.colecao[c.id] then
			for k = 1, 2 do
				local n = Clube.qtd(d, c.id, k)
				if n > 0 then
					table.insert(lista, { c = c, k = k, n = n, custo = Clube.custo(k), v = math.min(n / Clube.custo(k), 1), ordem = Config.Raridades[c.raridade].ordem })
				end
			end
		end
	end
	table.sort(lista, function(a, b)
		if a.v ~= b.v then return a.v > b.v end
		if a.k ~= b.k then return a.k > b.k end
		if a.ordem ~= b.ordem then return a.ordem > b.ordem end
		return a.c.id < b.c.id
	end)
	return lista
end

local function retrato(pai, id, k)
	local modelo = Modelos.edicao(Modelos.craque(id, 1), k)
	if not modelo then
		return
	end
	local alvo = Vector3.new(0, 2.5, 0)
	local v = Kit.novo("ViewportFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(41, 6), Size = UDim2.fromOffset(150, 124), Ambient = Color3.fromRGB(195, 195, 205), LightColor = BRANCO, LightDirection = Vector3.new(0.5, -1, 1) }, pai)
	v.CurrentCamera = Kit.novo("Camera", { FieldOfView = 34, CFrame = CFrame.lookAt(alvo + Vector3.new(0.28, 0.12, -1).Unit * 9.6, alvo) }, v)
	modelo.Parent = v
end

-- cena ------------------------------------------------------------------
local emCena = false
local function cena(maq, ui, id, k)
	local Efeitos, tocar = require(pasta.Efeitos), require(pasta.SomEstadio).tocar
	local meio = maq:GetAttribute("Lugar")
	local craque, cor = Config.craque(id), COR[k]
	local nucleo, palco = meio + Vector3.new(0, 7.3, -1.4), meio + Vector3.new(0, 2.35, 4.6)
	local cam, fov = workspace.CurrentCamera, workspace.CurrentCamera.FieldOfView
	local tela = cam.ViewportSize
	local longe = math.max(1, 1.3 / (tela.X / math.max(tela.Y, 1)))
	local lixo = Instance.new("Folder")
	lixo.Name = "CenaFusao"
	lixo.Parent = workspace
	local pular, tremor = false, 0
	local toque = UserInputService.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.E or i.KeyCode == Enum.KeyCode.ButtonX then
			pular = true
		end
	end)
	-- camera na frente da maquina; o meu personagem some para nao tapar
	local function quadro(perto, alvoY)
		local dt = RunService.RenderStepped:Wait()
		tremor = math.max(tremor - dt * 1.6, 0)
		local f, a = if ui.calmo then 0 else tremor, os.clock() * 18
		local abalo = Vector3.new(math.noise(a, 0.5), math.noise(a, 7.5), 0) * f
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(meio + Vector3.new(0, 9.5, 6 + (22 - perto) * longe) + abalo, meio + Vector3.new(0, alvoY, 2) + abalo * 0.5)
		cam.FieldOfView = 50
		for _, p in if jogador.Character then jogador.Character:GetDescendants() else {} do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 1
			end
		end
		return dt
	end
	local ok, erro = xpcall(function()
		ui.cinema(true)
		-- 1. as copias voam para dentro da camara
		local copias = {}
		local custo = Clube.custo(k - 1)
		for i = 1, custo do
			local m = Modelos.edicao(Modelos.craque(id, 0.6), k - 1)
			m.Parent = lixo
			local x = (i - (custo + 1) / 2) * 3
			copias[i] = { m = m, de = meio + Vector3.new(x, 2.4, 7.4 - math.abs(x) * 0.25), sai = 0.55 + i * 0.2, foi = false }
		end
		tocar("abre", 1.1)
		local t, fim = 0, 0.55 + custo * 0.2 + 0.6
		while t < fim and not pular do
			local dt = quadro(t * 0.6, 7)
			t += dt
			for i, c in copias do
				local q = math.clamp((t - c.sai) / 0.5, 0, 1)
				local pos = c.de:Lerp(nucleo, q * q) + Vector3.new(0, math.sin(q * math.pi) * 3, 0)
				if q < 1 then
					c.m:ScaleTo(0.6 * (math.min(t / 0.25, 1) * 0.9 + 0.1) * (1 - 0.8 * q))
					AnimaCraque.parado(c.m, CFrame.new(pos) * CFrame.Angles(0, math.pi + q * 9, 0), t + i, dt, 15)
				elseif not c.foi then
					c.foi = true
					c.m.Parent = nil
					tremor = 0.35
					tocar("casca", 0.8 + i * 0.12)
					Efeitos.particulas(nucleo, cor, 12, 0.7, 16)
				end
			end
		end
		for _, c in copias do
			c.m:Destroy()
		end
		-- 2. a camara treme e enche de luz
		local bola = Instance.new("Part")
		bola.Shape, bola.Material, bola.Color, bola.Anchored, bola.CanCollide, bola.CanQuery, bola.CanTouch, bola.CastShadow = Enum.PartType.Ball, Enum.Material.Neon, cor, true, false, false, false, false
		bola.Size, bola.Position, bola.Parent = Vector3.one, nucleo, lixo
		t = 0
		local batida = 0
		while t < 1.3 and not pular do
			t += quadro(1.5 + t * 2, 7)
			local k2 = t / 1.3
			bola.Size = Vector3.one * (2 + 4 * k2 + math.sin(t * 40) * 0.3 * k2)
			tremor = math.max(tremor, 0.15 + k2 * 0.5)
			if math.floor(t / 0.22) > batida then
				batida = math.floor(t / 0.22)
				tocar("racha", 0.7 + batida * 0.14)
			end
		end
		bola:Destroy()
		-- 3. sai no palco
		tocar("explode", 1.1)
		tocar("torcida", 1.05)
		tremor = 0.6
		ui.confete({ cor, cor:Lerp(BRANCO, 0.6), BRANCO }, 34)
		Efeitos.particulas(palco + Vector3.new(0, 3, 0), cor, 46, 0.9, 40)
		Efeitos.onda(palco, Vector3.yAxis, cor, 24)
		local m = Modelos.edicao(Modelos.craque(id, 0.2), k)
		local g = Instance.new("BillboardGui")
		g.Size, g.StudsOffsetWorldSpace, g.AlwaysOnTop, g.LightInfluence = UDim2.fromScale(9, 2.7), Vector3.new(0, 7.6, 0), true, 0
		for i, linha in { { FALA[k], cor }, { craque.nome, BRANCO } } do
			local r = Kit.texto(g, { Position = UDim2.fromScale(0, if i == 1 then 0 else 0.58), Size = UDim2.fromScale(1, if i == 1 then 0.56 else 0.4), TextScaled = true, TextColor3 = linha[2], Text = linha[1] })
			r.UIStroke.Thickness = 3
		end
		g.Adornee, g.Parent = m.PrimaryPart, lixo -- fora do modelo: o ScaleTo aumentaria o texto junto
		m.Parent = lixo
		pular = false
		t = 0
		local festa, pousou = AnimaCraque.festa(id), false
		while t < 3.2 and not (pular and t > 0.7) do
			t += quadro(5 + t * 0.4, 6.2)
			local q = math.min(t / 0.5, 1)
			m:ScaleTo(0.2 + 0.95 * TweenService:GetValue(q, Enum.EasingStyle.Back, Enum.EasingDirection.Out))
			AnimaCraque.comemorar(m, CFrame.new(palco + Vector3.new(0, 6 * q * (1 - q), 0)) * CFrame.Angles(0, math.pi + (1 - q) ^ 2 * math.pi * 4, 0), festa, math.max(t - 0.5, 0))
			if q == 1 and not pousou then
				pousou, tremor = true, 0.4
				tocar("bate", 0.8)
				Efeitos.onda(palco, Vector3.yAxis, BRANCO, 14)
			end
		end
	end, debug.traceback)
	if not ok then
		warn("[Fusao] " .. tostring(erro))
	end
	-- devolve tudo, mesmo se algo der errado
	toque:Disconnect()
	lixo:Destroy()
	ui.cinema(false)
	for _, p in if jogador.Character then jogador.Character:GetDescendants() else {} do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = 0
		end
	end
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, fov
end

-- janela ------------------------------------------------------------------
function FusaoUI.iniciar(janela, ui, CORES)
	local area, conteudo = janela("fusao", "MÁQUINA DE FUSÃO", "gema", CORES.dourado)
	local aviso = Kit.placa(conteudo, CORES.carta, { Name = "Regra", LayoutOrder = 1, Size = UDim2.new(1, -10, 0, 58) }, { studs = 0.85, raio = 10 })
	Kit.texto(aviso, { Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 1, -8), TextSize = 19, TextWrapped = true, Text = "5 iguais viram 1 de ouro. 3 de ouro viram 1 de diamante!" })
	local grade = Kit.novo("Frame", { Name = "Cartas", LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, conteudo)
	Kit.novo("UIGridLayout", { CellSize = UDim2.fromOffset(232, 252), CellPadding = UDim2.fromOffset(11, 11), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, grade)
	local vazio = Kit.texto(conteudo, { Name = "Vazio", LayoutOrder = 3, Size = UDim2.new(1, -10, 0, 90), TextSize = 24, TextWrapped = true, Text = "Marque um gol para ganhar seu primeiro craque!", Visible = false })
	local remoto, maq
	local vez, pedido, marcado = 0, 0, false

	local function desenhar()
		vez += 1
		local minha = vez
		for _, f in grade:GetChildren() do
			if f:IsA("GuiObject") then
				f:Destroy()
			end
		end
		local lista = listar()
		vazio.Visible = #lista == 0
		for i = 1, math.min(#lista, MAXIMO) do
			local a = lista[i]
			local pronto = a.n >= a.custo
			local f = Kit.placa(grade, if a.k == 2 then CORES.dourado elseif pronto then CORES.azul else CORES.carta, { Name = a.c.id .. "_" .. a.k, LayoutOrder = i }, { studs = 0.6, borda = 4, anel = if pronto then 3 else nil, raio = 10 })
			retrato(f, a.c.id, a.k)
			Kit.texto(f, { Position = UDim2.fromOffset(8, 130), Size = UDim2.new(1, -16, 0, 26), TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd, Text = a.c.nome })
			Kit.texto(f, { Position = UDim2.fromOffset(8, 156), Size = UDim2.new(1, -16, 0, 26), TextSize = 22, TextColor3 = if pronto then Color3.fromRGB(150, 255, 120) else BRANCO, Text = `{a.n}/{a.custo}` })
			local falta = a.custo - a.n
			local b = Kit.botao(f, { Name = "Fundir", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 54), Text = if pronto then BOTAO[a.k] elseif falta == 1 then "FALTA 1" else `FALTAM {falta}` }, if pronto then VERDE else CINZA, 18)
			b.Selectable = pronto
			if pronto then
				b.Activated:Connect(function()
					if minha == vez and remoto and not emCena and os.clock() - pedido > 1.5 then
						pedido = os.clock()
						remoto:FireServer("Fundir", a.c.id, a.k, "maquina")
					end
				end)
			end
			if i % 4 == 0 then -- monta aos poucos, para nao travar
				RunService.Heartbeat:Wait()
				if minha ~= vez or not area.Visible then
					return
				end
			end
		end
	end
	area:GetPropertyChangedSignal("Visible"):Connect(function()
		if area.Visible then
			task.spawn(desenhar)
		else
			vez += 1
			for _, f in grade:GetChildren() do
				if f:IsA("GuiObject") then
					f:Destroy()
				end
			end
		end
	end)
	jogador.AttributeChanged:Connect(function(nome)
		if area.Visible and not marcado and (nome == "Edicoes" or nome:sub(1, 4) == "Tem_") then
			marcado = true
			task.delay(0.15, function()
				marcado = false
				if area.Visible then
					desenhar()
				end
			end)
		end
	end)

	task.spawn(function()
		remoto = pasta:WaitForChild("Remotos"):WaitForChild("Clube")
		remoto.OnClientEvent:Connect(function(tipo, info)
			if tipo ~= "Fundiu" or emCena or not maq or type(info) ~= "table" or not COR[info.k] then
				return
			end
			emCena = true
			area.Visible = false
			maq.Toque.ProximityPrompt.Enabled = false
			cena(maq, ui, info.id, info.k)
			emCena = false
			maq.Toque.ProximityPrompt.Enabled = true
			local proximo = listar()[1]
			if proximo and proximo.v >= 1 then -- ainda da para fundir: volta para a lista
				area.Visible = true
			end
		end)
	end)

	task.spawn(function()
		maq = workspace:WaitForChild("ChuteDeAura"):WaitForChild("MaquinaFusao")
		maq:WaitForChild("Toque"):WaitForChild("ProximityPrompt").Triggered:Connect(function()
			if not emCena and workspace.CurrentCamera.CameraType == Enum.CameraType.Custom then
				area.Visible = true
			end
		end)
		-- aneis e gema giram so para quem esta perto
		local aneis, gema = maq:WaitForChild("Aneis"), maq:WaitForChild("Gema")
		local onde = maq:GetAttribute("Lugar")
		local a0, g0 = CFrame.new(onde + Vector3.new(0, 7.3, -1.4)), CFrame.new(onde + Vector3.new(0, 17.2, -1.4))
		local da, dg = {}, {}
		for _, p in aneis:GetChildren() do da[p] = a0:ToObjectSpace(p.CFrame) end
		for _, p in gema:GetChildren() do dg[p] = g0:ToObjectSpace(p.CFrame) end
		RunService.Heartbeat:Connect(function()
			if (workspace.CurrentCamera.CFrame.Position - onde).Magnitude > 160 then
				return
			end
			local t = os.clock()
			local ra = a0 * CFrame.Angles(math.sin(t * 0.9) * 0.35, t * (if emCena then 7 else 1.4), math.cos(t * 0.7) * 0.35)
			local rg = g0 * CFrame.new(0, math.sin(t * 1.6) * 0.25, 0) * CFrame.Angles(0, t, 0)
			for p, d in da do p.CFrame = ra * d end
			for p, d in dg do p.CFrame = rg * d end
		end)
	end)
end

return FusaoUI
