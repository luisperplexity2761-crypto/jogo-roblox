-- Janela de premios no desenho do HUD Kit: sete dias, missoes do dia e codigos. So mostra e pede; quem confere e o servidor (Extras).
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local pasta = script.Parent
local Kit = require(pasta.Kit)
local P = require(pasta.Premios)
local TelaExtra = require(pasta.TelaExtra)
local rgb = Color3.fromRGB
local VERDE, CINZA, AZUL, VERMELHO = rgb(40, 185, 75), rgb(95, 100, 125), rgb(30, 140, 235), rgb(214, 40, 58)
local CLARO, BRANCO = rgb(190, 255, 170), Color3.new(1, 1, 1)
local ICONE_MISSAO = { gols = "trofeu", perfeitos = "estrela", aneis = "arcoiris", treinos = "fogo", raros = "livro", sequencia = "coroa" }
local U = {}

function U.iniciar(janela, botao, _, cores, alerta)
	local jogador = Players.LocalPlayer
	local area, lista = janela("premios", "PRÊMIOS", "calendario", cores.rosa)
	local novo, texto = Kit.novo, Kit.texto
	local esquerda = Enum.TextXAlignment.Left
	local remoto
	local function pedir(...)
		if remoto then
			remoto:FireServer(...)
		end
	end

	-- premio diario: seis dias pequenos e o setimo grande
	local titulo = Kit.secao(lista, 1, "PRÊMIO DO DIA")
	local semana = novo("Frame", { Name = "Semana", LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.new(1, -10, 0, 296) }, lista)
	local dias = {}
	for i, premio in P.Dias do
		local grande = i == #P.Dias
		local c = Kit.placa(semana, if grande then { rgb(255, 120, 200), rgb(110, 90, 255) } else cores.limao, {
			Name = "Dia" .. i, Position = if grande then UDim2.fromOffset(528, 4) else UDim2.fromOffset((i - 1) % 3 * 175, (i - 1) // 3 * 148 + 4), Size = if grande then UDim2.fromOffset(190, 286) else UDim2.fromOffset(165, 138),
		}, { studs = 0.6, borda = 4, anel = 2.5, raio = 10 })
		if grande then
			Kit.raios(c, 220, UDim2.fromScale(0.5, 0.42))
		end
		texto(c, { Text = "DIA " .. i, TextSize = if grande then 30 else 20, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, if grande then 38 else 24) })
		Kit.flutuar(Kit.icone(c, if grande then "ovoLendario" elseif i % 2 == 0 then "ouro" else "moeda", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if grande then 0.38 else 0.36), Size = UDim2.fromOffset(if grande then 116 else 50, if grande then 116 else 50),
		}))
		local valor = texto(c, { TextSize = if grande then 16 else 15, TextWrapped = true, Position = if grande then UDim2.new(0, 4, 1, -112) else UDim2.new(0, 2, 1, -66), Size = UDim2.new(1, -8, 0, if grande then 60 else 20) })
		local b = botao(c, { Name = "Pegar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), Size = UDim2.new(1, -20, 0, if grande then 44 else 37), Selectable = false }, CINZA, if grande then 19 else 16)
		b.Activated:Connect(function() pedir("Diario") end)
		if grande then
			Kit.etiqueta(c, "TOP!", { Position = UDim2.new(1, -42, 0, -9), Size = UDim2.fromOffset(52, 24), Rotation = 10, ZIndex = 4 })
		end
		dias[i] = { botao = b, valor = valor, premio = premio, grande = grande }
	end

	-- missoes
	Kit.secao(lista, 3, "MISSÕES DE HOJE")
	local missoes = {}
	for i = 1, P.PorDia do
		local f = Kit.placa(lista, cores.carta, { Name = "Missao" .. i, LayoutOrder = 3 + i, Size = UDim2.new(1, -10, 0, 92) }, { studs = 0.85, raio = 10 })
		local im = Kit.icone(f, "trofeu", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(68, 68) })
		local t = texto(f, { Position = UDim2.fromOffset(92, 6), Size = UDim2.new(1, -300, 0, 28), TextSize = 19, TextXAlignment = esquerda })
		local ganho = texto(f, { Position = UDim2.fromOffset(92, 33), Size = UDim2.new(1, -300, 0, 22), TextSize = 16, TextColor3 = CLARO, TextXAlignment = esquerda })
		local cheio, conta = Kit.barra(f, { Position = UDim2.fromOffset(92, 59), Size = UDim2.new(1, -308, 0, 22) }, cores.limao)
		local m = { icone = im, texto = t, ganho = ganho, cheio = cheio, conta = conta }
		m.botao = botao(f, { Name = "PegarMissao", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(180, 58) }, CINZA, 20)
		m.botao.Activated:Connect(function()
			if m.id then
				pedir("Missao", m.id)
			end
		end)
		missoes[i] = m
	end
	local relogio = texto(lista, { Name = "Relogio", LayoutOrder = 20, Size = UDim2.new(1, 0, 0, 24), TextSize = 16, TextColor3 = rgb(150, 235, 255) })

	-- codigos
	Kit.secao(lista, 21, "CÓDIGOS")
	local codigos = Kit.placa(lista, cores.roxo, { Name = "Codigos", LayoutOrder = 22, Size = UDim2.new(1, -10, 0, 168), ClipsDescendants = true }, { studs = 0.6, borda = 4, anel = 3, raio = 10 })
	Kit.icone(codigos, "presente", { Position = UDim2.fromOffset(-12, 44), Size = UDim2.fromOffset(124, 124), ImageTransparency = 0.55, Rotation = -12 })
	Kit.icone(codigos, "presente", { Position = UDim2.new(1, -112, 0, 44), Size = UDim2.fromOffset(124, 124), ImageTransparency = 0.55, Rotation = 12 })
	texto(codigos, { Text = "Tem um código? Digite aqui!", TextSize = 24, TextColor3 = rgb(225, 255, 130), Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 34) })
	local fundoCaixa = Kit.placa(codigos, cores.carta, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48), Size = UDim2.fromOffset(400, 48) }, { studs = 0.9 })
	local caixa = novo("TextBox", {
		Name = "Codigo", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), FontFace = Kit.FONTE, TextSize = 20, TextColor3 = BRANCO, PlaceholderText = "Escreva o código...",
		PlaceholderColor3 = rgb(170, 170, 185), Text = "", ClearTextOnFocus = false,
	}, fundoCaixa)
	local usar = botao(codigos, { Name = "Usar", Text = "RESGATAR", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 106), Size = UDim2.fromOffset(210, 50) }, VERDE, 22)
	usar.Activated:Connect(function()
		if caixa.Text ~= "" then
			pedir("Codigo", string.sub(caixa.Text, 1, 40))
			caixa.Text = ""
		end
	end)

	local function desenhar()
		local campo = jogador:GetAttribute("AreaMax") or 1
		local hoje = P.dia(workspace:GetServerTimeNow())
		local ultimo, serie = jogador:GetAttribute("PremioDia"), jogador:GetAttribute("PremioSerie") or 0
		local pode = if ultimo then P.proximaSerie(ultimo, serie, hoje) else nil
		local pegos = if pode then pode - 1 else serie -- quantos dias da semana ja foram pegos
		titulo.Text = if pode then `- PRÊMIO DO DIA {pode}: PODE PEGAR! -` else "- VOLTE AMANHÃ PARA O PRÓXIMO -"
		for i, d in dias do
			d.valor.Text = `💵 {TelaExtra.curto(P.moedas(d.premio.moedas, campo))}{if d.grande then "\n" else "  "}💎 {d.premio.cristais}{if d.premio.garantia then "\nSECRETO GARANTIDO" else ""}`
			local b = d.botao
			if i <= pegos then
				b.Text, b.BackgroundColor3 = "PEGO ✓", CINZA
			elseif i == pode then
				b.Text, b.BackgroundColor3 = "PEGAR", VERDE
			elseif not pode and i == pegos + 1 then
				b.Text, b.BackgroundColor3 = "AMANHÃ", AZUL
			else
				b.Text, b.BackgroundColor3 = "FECHADO", VERMELHO
			end
			b.Selectable = i == pode
		end

		local ok, m = pcall(function() return Http:JSONDecode(jogador:GetAttribute("Missoes") or "") end)
		m = if ok and typeof(m) == "table" and m.dia == hoje then m else { p = {}, pegas = {} }
		local temPremio = pode ~= nil
		for i, id in P.missoesDoDia(hoje) do
			local missao, linha = P.Missoes[id], missoes[i]
			local feito, pega = m.p[id] or 0, m.pegas[id] == true
			local pronta = feito >= missao.alvo and not pega
			temPremio = temPremio or pronta
			if linha.id ~= id then
				linha.id = id
				local n = Kit.ICONES[ICONE_MISSAO[id] or "trofeu"]
				linha.icone.ImageRectOffset = Vector2.new(n % 8 * 128, n // 8 * 128)
			end
			linha.texto.Text = missao.texto
			linha.ganho.Text = `💵 {TelaExtra.curto(P.moedas(missao.moedas, campo))}   ⚡ 10`
			linha.cheio.Size = UDim2.fromScale(math.clamp(feito / missao.alvo, 0, 1), 1)
			linha.conta.Text = `{feito}/{missao.alvo}`
			linha.botao.Text = if pega then "FEITA ✓" elseif pronta then "PEGAR" else "EM ANDAMENTO"
			linha.botao.BackgroundColor3 = if pronta then VERDE else CINZA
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
