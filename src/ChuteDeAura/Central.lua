-- Renascimento, Time e Eventos no desenho do HUD Kit. Escala e controles vem da Interface.
local Players = game:GetService("Players")
local p = Players.LocalPlayer
local pasta = script.Parent
local C = require(pasta.Config)
local Kit = require(pasta.Kit)
local M = require(pasta.Clube)
local TimeUI = require(pasta.TimeUI)
local rgb = Color3.fromRGB
local OURO, AZUL, VERDE, CINZA, LARANJA = rgb(255, 215, 90), rgb(30, 140, 235), rgb(40, 185, 75), rgb(95, 100, 125), rgb(234, 117, 37)
local BRANCO, PRETO, MEIO = Color3.new(1, 1, 1), Color3.new(), Vector2.new(0.5, 0.5)
local ICONE_EVENTO = { "fogo", "trevo", "ovo", "cristal", "trofeu", "bandeira", "moeda" }
local ICONE_MUNDO = { "vulcao", "estrela" }
local Central = {}

function Central.iniciar(janela, ui, botao, fonte, cores, botoes)
	local texto, esquerda = Kit.texto, Enum.TextXAlignment.Left
	local r, lista = janela("renascer", "RENASCIMENTO", "renascer", cores.rosa)
	local t, time = janela("time", "MEU TIME", "mochila", cores.laranja)
	local e, eventos = janela("eventos", "EVENTOS DO SERVIDOR", "presente", cores.roxo)
	local remoto
	local confirmar, render
	local function nivel()
		return p:GetAttribute("Renascimentos") or 0
	end

	-- renascer: de quanto para quanto ------------------------------------------
	local topo = Kit.novo("Frame", { Name = "Comparacao", LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.new(1, -10, 0, 166) }, lista)
	local de = texto(topo, { TextSize = 21, Size = UDim2.fromOffset(330, 30) })
	local para = texto(topo, { TextSize = 21, Position = UDim2.new(1, -330, 0, 0), Size = UDim2.fromOffset(330, 30), TextColor3 = OURO })
	local linhas = {}
	for i, nome in { "fogo", "trevo" } do
		local y = 36 + (i - 1) * 64
		local function lado(corDela, x)
			local f = Kit.placa(topo, corDela, { Position = x + UDim2.fromOffset(0, y), Size = UDim2.fromOffset(294, 54) }, { studs = 0.6, anel = 2.5 })
			Kit.icone(f, nome, { Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(44, 44) })
			return texto(f, { TextSize = 21, Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -66, 1, 0) })
		end
		linhas[i] = { lado(cores.verde, UDim2.fromOffset(18, 0)), lado(cores.azul, UDim2.new(1, -312, 0, 0)) }
		Kit.icone(topo, "subir", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y + 3), Size = UDim2.fromOffset(48, 48), Rotation = 90 })
	end
	local caixa = Kit.placa(lista, cores.carta, { Name = "Meta", LayoutOrder = 2, Size = UDim2.new(1, -10, 0, 186) }, { studs = 0.85, raio = 10 })
	local dica = texto(caixa, { TextSize = 18, TextWrapped = true, Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 48) })
	local cheio, conta = Kit.barra(caixa, { Position = UDim2.fromOffset(24, 60), Size = UDim2.new(1, -48, 0, 32) }, cores.azul)
	conta.TextSize = 18
	local b = botao(caixa, { Name = "Renascer", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.fromOffset(300, 54), Text = "RENASCER" }, VERDE, 25)
	local especial = texto(caixa, { TextSize = 15, TextColor3 = rgb(150, 235, 255), Position = UDim2.new(0, 0, 1, -28), Size = UDim2.new(1, 0, 0, 22) })
	b.Activated:Connect(function()
		if not remoto or (p:GetAttribute("Poder") or 0) < M.meta(nivel()) then
			return
		end
		if confirmar == nivel() then
			remoto:FireServer("Renascer", confirmar)
			confirmar = nil
			r.Visible = false
		else
			confirmar = nivel()
			render()
		end
	end)

	Kit.secao(lista, 3, "ILHAS DE TREINO")
	local mundos = {}
	for i, m in M.Mundos do
		local f = Kit.placa(lista, { m.cor:Lerp(BRANCO, 0.35), m.cor:Lerp(PRETO, 0.35) }, { Name = "Mundo" .. i, LayoutOrder = i + 3, Size = UDim2.new(1, -10, 0, 118), ClipsDescendants = true }, { studs = 0.55, borda = 4, anel = 3, raio = 10 })
		Kit.icone(f, ICONE_MUNDO[i] or "estrela", { Position = UDim2.new(1, -330, 0, -6), Size = UDim2.fromOffset(130, 130), ImageTransparency = 0.5, Rotation = 10 })
		texto(f, { Text = m.nome, TextSize = 25, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -240, 0, 32), TextXAlignment = esquerda })
		texto(f, { Text = "Treino ×" .. m.bonus .. " no círculo central", TextSize = 17, Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -240, 0, 26), TextXAlignment = esquerda })
		local cadeado = Kit.icone(f, "cadeado", { AnchorPoint = MEIO, Position = UDim2.new(0.5, 40, 0.5, 0), Size = UDim2.fromOffset(74, 74) })
		local ir = botao(f, { Name = "Ir", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.fromOffset(196, 52) }, AZUL, 19)
		ir.Activated:Connect(function()
			if remoto and nivel() >= m.nivel then
				r.Visible = false
				remoto:FireServer("Mundo", if p:GetAttribute("MundoTreino") == i then 0 else i)
			end
		end)
		mundos[i] = { ir, cadeado }
	end
	render = function()
		local n = nivel()
		local q, meta = p:GetAttribute("Poder") or 0, M.meta(n)
		de.Text, para.Text = `R{n}  •  {M.titulo(n)}`, `R{n + 1}  •  {M.titulo(n + 1)}`
		linhas[1][1].Text, linhas[1][2].Text = string.format("TREINO ×%g", M.treino(n)), string.format("TREINO ×%g", M.treino(n + 1))
		linhas[2][1].Text, linhas[2][2].Text = string.format("SORTE +%.2f", n * 0.15), string.format("SORTE +%.2f", (n + 1) * 0.15)
		conta.Text = `Poder {math.floor(q)} / {meta}`
		cheio.Size = UDim2.fromScale(math.clamp(q / meta, 0, 1), 1)
		b.Text = if confirmar == n then "CONFIRMAR R" .. (n + 1) elseif q >= meta then "RENASCER" else "TREINE MAIS"
		b.BackgroundColor3 = if confirmar == n then LARANJA elseif q >= meta then VERDE else CINZA
		dica.Text = if confirmar == n then `Confirmar reduz seu poder para {C.ForcaInicial}. Feche a janela para cancelar.` else `Só o poder volta a {C.ForcaInicial}. Você mantém moedas, coleção, recorde, áreas e melhorias.`
		especial.Text = `Próximo nível  •  {M.golpe(n + 1)}  •  +{15 * math.min(3, n + 1)}% de impacto`
		for i, m in M.Mundos do
			local ir, cadeado = mundos[i][1], mundos[i][2]
			ir.Text = if n < m.nivel then "LIBERA EM R" .. m.nivel elseif p:GetAttribute("MundoTreino") == i then "VOLTAR" else "VIAJAR"
			ir.BackgroundColor3 = if n < m.nivel then CINZA else VERDE
			cadeado.Visible = n < m.nivel
		end
	end
	for _, k in { "Renascimentos", "Poder", "MundoTreino" } do
		p:GetAttributeChangedSignal(k):Connect(render)
	end
	r:GetPropertyChangedSignal("Visible"):Connect(function()
		confirmar = nil
		render()
	end)
	render()

	-- eventos -------------------------------------------------------------------
	local principal = Kit.placa(eventos, { rgb(255, 120, 200), rgb(110, 90, 255) }, { Name = "Agora", LayoutOrder = 1, Size = UDim2.new(1, -10, 0, 158) }, { studs = 0.6, borda = 4, anel = 3, raio = 10 })
	Kit.raios(principal, 170, UDim2.fromOffset(78, 79))
	local grande = Kit.flutuar(Kit.icone(principal, "presente", { Position = UDim2.fromOffset(20, 21), Size = UDim2.fromOffset(116, 116) }))
	local nome = texto(principal, { TextSize = 25, Position = UDim2.fromOffset(154, 8), Size = UDim2.new(1, -166, 0, 34), TextXAlignment = esquerda, TextColor3 = rgb(255, 245, 130) })
	local regra = texto(principal, { TextSize = 17, TextWrapped = true, Position = UDim2.fromOffset(154, 44), Size = UDim2.new(1, -170, 0, 46), TextXAlignment = esquerda })
	local lider = texto(principal, { TextSize = 16, TextWrapped = true, Position = UDim2.fromOffset(154, 96), Size = UDim2.new(1, -400, 0, 50), TextXAlignment = esquerda, TextColor3 = rgb(190, 240, 255) })
	local ir = botao(principal, { Name = "Participar", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.fromOffset(204, 54) }, VERDE, 21)
	ir.Activated:Connect(function()
		if remoto and (pasta:GetAttribute("EventoId") or 0) > 0 then
			remoto:FireServer("Evento")
			e.Visible = false
		end
	end)
	Kit.secao(eventos, 2, "TODOS OS EVENTOS")
	local fichas = {}
	for i, d in M.Eventos do
		local f = Kit.placa(eventos, cores.carta, { Name = "Evento" .. i, LayoutOrder = i + 2, Size = UDim2.new(1, -10, 0, 80) }, { studs = 0.85, raio = 10 })
		Kit.icone(f, ICONE_EVENTO[i] or "presente", { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(60, 60) })
		texto(f, { Text = d[1], TextSize = 20, TextColor3 = OURO, Position = UDim2.fromOffset(84, 6), Size = UDim2.new(1, -96, 0, 26), TextXAlignment = esquerda })
		texto(f, { Text = d[2], TextSize = 15, TextWrapped = true, Position = UDim2.fromOffset(84, 32), Size = UDim2.new(1, -96, 0, 42), TextXAlignment = esquerda })
		fichas[i] = f:FindFirstChildOfClass("UIStroke")
	end
	local visto = nil
	local function relogio()
		local id = pasta:GetAttribute("EventoId") or 0
		local tempo = math.max(0, math.ceil((pasta:GetAttribute("EventoFim") or 0) - workspace:GetServerTimeNow()))
		local hora = string.format("%02d:%02d", math.floor(tempo / 60), tempo % 60)
		local d = M.Eventos[id]
		local l = pasta:GetAttribute("LiderEvento") or ""
		nome.Text = (if d then d[1] else "Próximo evento") .. "  •  " .. hora
		regra.Text = if d then d[2] else "Um sorteio a cada 10 minutos. Os sete eventos passam antes de repetir."
		lider.Text = if l ~= "" then "Na liderança: " .. l elseif d then "Ativo para todo o servidor" else "Confira as regras abaixo"
		ir.Text = if d then "PARTICIPAR" else "EM BREVE"
		ir.BackgroundColor3 = if d then VERDE else CINZA
		if visto ~= id then
			visto = id
			local n = Kit.ICONES[ICONE_EVENTO[id] or "presente"]
			grande.ImageRectOffset = Vector2.new(n % 8 * 128, n // 8 * 128)
			for i, s in fichas do
				s.Color = if i == id then OURO else Kit.CONTORNO
			end
		end
		botoes.eventos.Corpo.Nome.Text = if d then hora else "Eventos"
		botoes.eventos.Corpo.Nome.TextColor3 = if d then OURO else BRANCO
	end
	task.spawn(function()
		while e.Parent do
			relogio()
			task.wait(0.45)
		end
	end)
	task.spawn(function()
		remoto = pasta.Remotos:WaitForChild("Clube")
		TimeUI.iniciar(t, time, ui, botao, fonte, remoto)
		remoto.OnClientEvent:Connect(function(tipo, info)
			if tipo == "Troca" then
				botoes.time.Corpo.Nome.Text = if info then "TROCA!" else "Time"
				botoes.time.Corpo.Nome.TextColor3 = if info then OURO else BRANCO
			end
		end)
	end)
end

return Central
