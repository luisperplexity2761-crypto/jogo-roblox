-- Completa a tela com o que o Cliente usa (cinema, confete, contagem...).
-- So cria o que a Interface nao trouxe, entao funciona com Interface e com InterfaceNova.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Config = require(script.Parent.Config)

local TelaExtra = {}
local BRANCO, PRETO, ESCURO = Color3.new(1, 1, 1), Color3.new(), Color3.fromRGB(20, 16, 44)

local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = pai
	return o
end

-- Desenho em escala para o placar e as duas animacoes de recompensa.
function TelaExtra.cedula(pai, props)
	local raiz = novo("Frame", { Name = "Icone", BackgroundTransparency = 1 }, pai)
	for k, v in props do raiz[k] = v end
	local tinta = Color3.fromRGB(10, 49, 37)
	local claro = Color3.fromRGB(199, 255, 151)
	local function parte(p, x, w, h, cor, raio)
		local f = novo("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.5),
			Size = UDim2.fromScale(w, h), BackgroundColor3 = cor, BorderSizePixel = 0, ZIndex = raiz.ZIndex,
		}, p)
		novo("UICorner", { CornerRadius = UDim.new(raio, 0) }, f)
		return f
	end
	local borda = parte(raiz, 0.5, 0.96, 0.63, tinta, 0.18)
	borda.Rotation = -12
	local papel = parte(borda, 0.5, 0.88, 0.82, claro, 0.13)
	local fundo = parte(papel, 0.5, 0.91, 0.84, Color3.fromRGB(34, 199, 94), 0.12)
	for _, x in { 0.14, 0.86 } do parte(fundo, x, 0.105, 0.18, claro, 0.5) end
	local selo = parte(fundo, 0.5, 0.49, 0.95, claro, 0.5)
	novo("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = raiz.ZIndex,
		Text = "$", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = tinta,
	}, selo)
	return raiz
end

local function animar(obj, info, alvo)
	TweenService:Create(obj, info, alvo):Play()
end

function TelaExtra.curto(n)
	if n >= 1e6 then
		return (string.format("%.1fM", n / 1e6):gsub("%.0M", "M"))
	elseif n >= 1e4 then
		return (string.format("%.1fK", n / 1e3):gsub("%.0K", "K"))
	end
	return tostring(math.floor(n))
end

function TelaExtra.completar(ui)
	local calmo = GuiService.ReducedMotionEnabled
	ui.calmo = calmo
	local cheia = novo("ScreenGui", { Name = "ChuteDeAuraExtra", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, ui.gui.Parent)

	if not ui.cinema then
		local tarjas = {}
		for i = 0, 1 do
			tarjas[i + 1] = novo("Frame", { AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0), BackgroundColor3 = PRETO, BorderSizePixel = 0 }, cheia)
		end
		function ui.cinema(ligado)
			for _, t in tarjas do
				animar(t, TweenInfo.new(0.35), { Size = UDim2.fromScale(1, if ligado then 0.07 else 0) })
			end
		end
	end
	if not ui.confete then
		function ui.confete(cores, quantos)
			if calmo then
				return
			end
			for i = 1, quantos do
				local lado = i % 2
				local f = novo("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(lado, 0.75), Size = UDim2.fromOffset(math.random(9, 16), math.random(14, 24)),
					BackgroundColor3 = cores[math.random(#cores)], BorderSizePixel = 0,
				}, cheia)
				local x = if lado == 0 then math.random(3, 55) / 100 else math.random(45, 97) / 100
				local sobe, cai = math.random(55, 90) / 100, math.random(140, 240) / 100
				animar(f, TweenInfo.new(sobe, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(x, math.random(2, 45) / 100), Rotation = math.random(-400, 400) })
				task.delay(sobe, function()
					animar(f, TweenInfo.new(cai, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(x, 1.08), Rotation = math.random(-900, 900) })
					task.wait(cai)
					f:Destroy()
				end)
			end
		end
	end
	if not ui.voarMoedas then
		function ui.voarMoedas(quantas)
			for i = 1, math.min(quantas, 14) do
				task.delay(i * 0.045, function()
					local moeda = TelaExtra.cedula(cheia, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(44, 44) })
					animar(moeda, TweenInfo.new(0.28), { Position = UDim2.new(0.5, math.random(-170, 170), 0.5, math.random(-110, 110)) })
					task.wait(0.3)
					local alvo = ui.moedas.AbsolutePosition - cheia.AbsolutePosition + Vector2.new(0, ui.moedas.AbsoluteSize.Y / 2)
					animar(moeda, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(alvo.X, alvo.Y), Size = UDim2.fromOffset(22, 22) })
					task.wait(0.46)
					moeda:Destroy()
				end)
			end
		end
	end
	if not ui.suspense then
		local t = novo("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromScale(0.8, 0.1), BackgroundTransparency = 1, TextScaled = true, FontFace = Font.fromEnum(Enum.Font.LuckiestGuy), Visible = false }, cheia)
		novo("UIStroke", { Color = ESCURO, Thickness = 5 }, t)
		local escala = novo("UIScale", {}, t)
		function ui.suspense(frase, cor)
			t.Visible = frase ~= nil
			if frase then
				t.Text, t.TextColor3, escala.Scale = frase, cor, 1.5
				animar(escala, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			end
		end
	end
	if not ui.atualizarPlacar then
		local moedasValor
		function ui.atualizarPlacar(moedas, nivel, sequencia)
			if not moedasValor then
				moedasValor = novo("NumberValue", { Value = moedas }, ui.gui)
				moedasValor.Changed:Connect(function(v) ui.moedas.Text = TelaExtra.curto(v) end)
				ui.moedas.Text = TelaExtra.curto(moedas)
			end
			animar(moedasValor, TweenInfo.new(0.7), { Value = moedas })
			ui.sequencia.Text = `{sequencia}x`
			local a = Config.Auras[nivel]
			ui.aura.Text, ui.aura.TextColor3, ui.auraBarra.BackgroundColor3 = a.nome, a.cor, a.cor
		end
	end
	if not ui.podeMelhorar then
		function ui.podeMelhorar(sim)
			ui.sorte.BackgroundColor3 = if sim then Color3.fromRGB(40, 185, 75) else Color3.fromRGB(85, 120, 105)
		end
	end
	if not ui.abrirPainel then
		function ui.abrirPainel(sim)
			ui.painel.Visible = sim
		end
	end
	for _, c in Config.Craques do
		local peca = ui.cartas[c.id]
		if peca and not peca.mostrar then
			local traco = peca.carta:FindFirstChildWhichIsA("UIStroke")
			peca.mostrar = function(q, equipado)
				peca.numero.Text = if q > 0 then `x{q}` else "?"
				peca.nome.Text = if q > 0 then c.nome else "???"
				if traco then
					traco.Color = if equipado then Color3.fromRGB(60, 225, 110) else ESCURO
				end
			end
			if not peca.carta:IsA("GuiButton") then
				peca.carta = novo("TextButton", { Name = "Escolher", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, peca.carta)
			end
		end
	end
	return ui
end

return TelaExtra
