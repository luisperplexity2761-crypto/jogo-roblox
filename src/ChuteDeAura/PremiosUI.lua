-- Janela de premios: premio diario, missoes do dia e codigos. So mostra e pede; quem confere e o servidor (Extras).
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local pasta = script.Parent
local P = require(pasta.Premios)
local TelaExtra = require(pasta.TelaExtra)
local rgb = Color3.fromRGB
local OURO, VERDE, CINZA, AZUL, FUNDO = rgb(255, 204, 77), rgb(28, 184, 104), rgb(81, 92, 118), rgb(50, 153, 238), rgb(21, 31, 54)
local U = {}

function U.iniciar(janela, botao, fonte, cores, alerta)
	local jogador = Players.LocalPlayer
	local area, lista = janela("premios", "PRÊMIOS", "trofeu", cores.verde)
	local remoto
	local function pedir(...)
		if remoto then
			remoto:FireServer(...)
		end
	end
	local function novo(classe, props, pai)
		local o = Instance.new(classe)
		for k, v in props do
			o[k] = v
		end
		o.Parent = pai
		return o
	end
	local function linha(ordem, altura, cor)
		local f = novo("Frame", { Name = "Linha" .. ordem, LayoutOrder = ordem, Size = UDim2.new(1, -10, 0, altura), BackgroundColor3 = FUNDO }, lista)
		novo("UICorner", { CornerRadius = UDim.new(0, 14) }, f)
		novo("UIStroke", { Color = cor or rgb(74, 98, 125), Thickness = 2 }, f)
		return f
	end
	local function texto(pai, x, y, w, h, tamanho, cor, meio)
		return novo("TextLabel", {
			BackgroundTransparency = 1, FontFace = fonte, TextSize = tamanho, TextColor3 = cor or Color3.new(1, 1, 1), TextWrapped = true, Text = "",
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), TextXAlignment = if meio then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
		}, pai)
	end
	local function acao(pai, nome, fazer)
		local b = botao(pai, { Name = nome, Text = "", Size = UDim2.fromOffset(190, 58), Position = UDim2.new(1, -204, 0.5, -29) }, CINZA, 19)
		b.Activated:Connect(fazer)
		return b
	end

	-- premio diario
	local diario = linha(1, 148, OURO)
	local titulo = texto(diario, 16, 6, 480, 32, 21, OURO)
	local dias = {}
	for i, premio in P.Dias do
		local c = novo("Frame", { Position = UDim2.fromOffset(14 + (i - 1) * 70, 44), Size = UDim2.fromOffset(65, 90), BackgroundColor3 = CINZA }, diario)
		novo("UICorner", { CornerRadius = UDim.new(0, 10) }, c)
		local borda = novo("UIStroke", { Thickness = 2, Color = OURO, Enabled = false }, c)
		texto(c, 0, 3, 65, 22, 15, nil, true).Text = "DIA " .. i
		dias[i] = { fundo = c, borda = borda, valor = texto(c, 1, 27, 63, 58, 15, rgb(170, 255, 160), true), premio = premio }
	end
	local pegarDia = acao(diario, "PegarDia", function() pedir("Diario") end)

	-- missoes
	local missoes = {}
	for i = 1, P.PorDia do
		local f = linha(1 + i, 82)
		local t = texto(f, 16, 5, 490, 28, 19)
		local ganho = texto(f, 16, 32, 490, 20, 16, rgb(170, 255, 160))
		local trilho = novo("Frame", { Position = UDim2.fromOffset(16, 59), Size = UDim2.fromOffset(480, 12), BackgroundColor3 = CINZA, BorderSizePixel = 0 }, f)
		novo("UICorner", {}, trilho)
		local cheio = novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = OURO, BorderSizePixel = 0 }, trilho)
		novo("UICorner", {}, cheio)
		local m = { texto = t, ganho = ganho, cheio = cheio }
		m.botao = acao(f, "Missao" .. i, function()
			if m.id then
				pedir("Missao", m.id)
			end
		end)
		missoes[i] = m
	end
	local relogio = texto(linha(2 + P.PorDia, 36), 16, 0, 690, 36, 16, rgb(121, 237, 252))

	-- codigos
	local codigos = linha(3 + P.PorDia, 82, AZUL)
	texto(codigos, 16, 0, 130, 82, 20, AZUL).Text = "CÓDIGO"
	local caixa = novo("TextBox", {
		Name = "Codigo", Position = UDim2.fromOffset(140, 16), Size = UDim2.fromOffset(356, 50), BackgroundColor3 = rgb(10, 16, 32), FontFace = fonte, TextSize = 20,
		TextColor3 = Color3.new(1, 1, 1), PlaceholderText = "Digite aqui", PlaceholderColor3 = rgb(130, 145, 170), Text = "", ClearTextOnFocus = false,
	}, codigos)
	novo("UICorner", { CornerRadius = UDim.new(0, 10) }, caixa)
	local usar = acao(codigos, "Usar", function()
		if caixa.Text ~= "" then
			pedir("Codigo", string.sub(caixa.Text, 1, 40))
			caixa.Text = ""
		end
	end)
	usar.Text, usar.BackgroundColor3 = "USAR", AZUL

	local function desenhar()
		local campo = jogador:GetAttribute("AreaMax") or 1
		local hoje = P.dia(workspace:GetServerTimeNow())
		local ultimo, serie = jogador:GetAttribute("PremioDia"), jogador:GetAttribute("PremioSerie") or 0
		local pode = if ultimo then P.proximaSerie(ultimo, serie, hoje) else nil
		local pegos = if pode then pode - 1 else serie -- quantos dias da semana ja foram pegos
		titulo.Text = if pode then "Prêmio de hoje: dia " .. pode else "Volte amanhã para o próximo prêmio!"
		for i, d in dias do
			d.valor.Text = if i <= pegos then "PEGO" else "💵 " .. TelaExtra.curto(P.moedas(d.premio.moedas, campo)) .. (if d.premio.garantia then "\n+ÉPICO" else "\n⚡ " .. d.premio.aura)
			d.fundo.BackgroundColor3 = if i <= pegos then rgb(35, 95, 70) elseif i == pode then rgb(120, 85, 20) else rgb(45, 55, 82)
			d.borda.Enabled = i == pode
		end
		pegarDia.Text, pegarDia.BackgroundColor3 = if pode then "PEGAR" else "AMANHÃ", if pode then VERDE else CINZA

		local ok, m = pcall(function() return Http:JSONDecode(jogador:GetAttribute("Missoes") or "") end)
		m = if ok and typeof(m) == "table" and m.dia == hoje then m else { p = {}, pegas = {} }
		local temPremio = pode ~= nil
		for i, id in P.missoesDoDia(hoje) do
			local missao, linhaDela = P.Missoes[id], missoes[i]
			local feito, pega = m.p[id] or 0, m.pegas[id] == true
			local pronta = feito >= missao.alvo and not pega
			temPremio = temPremio or pronta
			linhaDela.id = id
			linhaDela.texto.Text = missao.texto
			linhaDela.ganho.Text = `💵 {TelaExtra.curto(P.moedas(missao.moedas, campo))}   ⚡ 10`
			linhaDela.cheio.Size = UDim2.fromScale(math.clamp(feito / missao.alvo, 0, 1), 1)
			linhaDela.botao.Text = if pega then "FEITA" elseif pronta then "PEGAR" else `{feito}/{missao.alvo}`
			linhaDela.botao.BackgroundColor3 = if pronta then VERDE else CINZA
		end
		alerta.Visible = temPremio
	end
	local vai = false
	local function atualizar()
		if not vai then
			vai = true
			task.defer(function()
				vai = false
				desenhar()
			end)
		end
	end
	for _, nome in { "PremioDia", "PremioSerie", "Missoes", "AreaMax" } do
		jogador:GetAttributeChangedSignal(nome):Connect(atualizar)
	end
	area:GetPropertyChangedSignal("Visible"):Connect(atualizar)
	desenhar()
	task.spawn(function()
		remoto = pasta.Remotos:WaitForChild("Extras")
	end)
	task.spawn(function()
		while area.Parent do
			local agora = workspace:GetServerTimeNow()
			local falta = math.max(0, math.ceil((P.dia(agora) + 1) * 86400 + 3 * 3600 - agora))
			relogio.Text = string.format("Novas missões em %02d:%02d:%02d", falta // 3600, falta // 60 % 60, falta % 60)
			task.wait(1)
		end
	end)
end

return U
