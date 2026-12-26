--!nocheck
-- Ferramenta de montagem (nao roda no jogo): termina as ilhas 7 e 8 com estadio, torcida e academia.
-- Rodar no modo Edit: require(clone).montar(7). Refaz so Estadio, Torcida e Academia de workspace.Novos_EmConstrucao.CampoN.
-- As cadeiras ficam SEM a etiqueta "CadeiraExtensora" e com o "Sentar" desligado: o servidor do jogo so conhece as cargas 1 a 24.
-- Ao abrir a ilha no jogo: chamar B.ligarCadeiras(N) depois de trocar ConfigAreas e ConfigCadeiras.
local SS = game:GetService("ServerStorage")
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local B = {}
local PRETO, BR = rgb(28, 28, 40), rgb(255, 255, 255)

-- 12 torcedores por tema: impares com a cor a, pares com a cor b; 1 a 7 sentados, 8 a 12 em pe de bracos para cima
function B.torcedores(tema, t)
	local pasta = SS.ModelosTorcida:FindFirstChild("Tema" .. tema)
	if pasta then pasta:Destroy() end
	pasta = Instance.new("Folder")
	pasta.Name = "Tema" .. tema
	pasta.Parent = SS.ModelosTorcida
	local peles = { rgb(255, 224, 196), rgb(236, 182, 138), rgb(178, 118, 80), rgb(108, 72, 56) }
	local cabelos = { rgb(52, 38, 34), rgb(232, 190, 90), rgb(214, 98, 48), rgb(34, 30, 38) }
	local calcas = { rgb(48, 66, 128), rgb(240, 240, 248), rgb(74, 80, 104), rgb(128, 96, 74) }
	for n = 1, 12 do
		local cor = if n % 2 == 1 then t.a else t.b
		local escura = cor:Lerp(PRETO, 0.3)
		local pele, cabelo, calca = peles[(n * 7) % 4 + 1], cabelos[(n * 5 + n // 4) % 4 + 1], calcas[(n * 3) % 4 + 1]
		local modelo = Instance.new("Model")
		modelo.Name = "Torcedor"
		local lista
		local function P(tam, cf, c2, forma)
			local p = Instance.new("Part")
			if forma then p.Shape = forma end
			p.TopSurface, p.BottomSurface = 0, 0
			p.Size, p.CFrame, p.Color, p.Material, p.Anchored = tam, cf, c2, M.SmoothPlastic, true
			p.Parent = SS.ModelosTorcida
			table.insert(lista, p)
		end
		local function une(nome)
			local primeira = table.remove(lista, 1)
			local u = primeira:UnionAsync(lista, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
			u.Name, u.UsePartColor, u.Material = nome, false, M.SmoothPlastic
			u.Anchored, u.CanCollide, u.CanTouch, u.CanQuery, u.CastShadow = true, false, false, false, false
			u:SetAttribute("Desvio", u.CFrame)
			u.Parent = modelo
			primeira:Destroy()
			for _, p in lista do p:Destroy() end
		end
		local empe = n > 7
		local base = if empe then 0.75 else 0 -- altura do quadril
		lista = {}
		P(V(1.5, 1.4, 0.82), C(0, base + 0.7, 0), cor)
		if n % 3 == 0 then P(V(1.54, 0.3, 0.86), C(0, base + 0.8, 0), BR) elseif n % 3 == 1 then for q = -1, 1 do P(V(0.22, 1.42, 0.86), C(q * 0.44, base + 0.7, 0), BR) end else P(V(0.4, 1.42, 0.86), C(0, base + 0.7, 0), escura) end
		P(V(1.16, 1.08, 1.06), C(0, base + 1.98, 0), pele)
		P(V(1.24, 0.4, 1.14), C(0, base + 2.46, 0.02), cabelo)
		P(V(1.24, 0.9, 0.3), C(0, base + 2.1, 0.46), cabelo)
		for q = -1, 1, 2 do
			P(V(0.17, 0.3, 0.1), C(q * 0.28, base + 2.08, -0.53), PRETO)
			P(V(0.24, 0.12, 0.1), C(q * 0.4, base + 1.84, -0.53), cor)
			if empe then
				P(V(0.64, 1.7, 0.7), C(q * 0.38, base - 0.8, 0), calca) P(V(0.7, 0.28, 1), C(q * 0.38, base - 1.52, -0.12), if n % 2 == 0 then PRETO else BR)
			else
				P(V(0.64, 0.6, 1.5), C(q * 0.38, 0.06, -0.72), calca) P(V(0.64, 0.86, 0.62), C(q * 0.38, -0.4, -1.2), calca) P(V(0.7, 0.26, 0.94), C(q * 0.38, -0.78, -1.3), if n % 2 == 0 then PRETO else BR)
				P(V(0.42, 0.62, 0.62), C(q * 0.95, 1.05, 0), cor) P(V(0.4, 0.4, 1.1), C(q * 0.82, 0.72, -0.56) * A(0.25, q * 0.35, 0), pele)
			end
		end
		P(V(0.42, 0.18, 0.1), C(0, base + 1.66, -0.53), rgb(170, 52, 60))
		-- acessorio do tema
		local topo = base + 2.66
		if tema == 7 then
			if n % 4 == 1 then -- pirulito na cabeca
				P(V(0.12, 0.8, 0.12), C(0, topo + 0.3, 0), BR) P(V(0.24, 0.9, 0.9), C(0, topo + 1, 0) * A(0, math.pi / 2, 0), t.a, Enum.PartType.Cylinder) P(V(0.28, 0.5, 0.5), C(0, topo + 1, 0) * A(0, math.pi / 2, 0), BR, Enum.PartType.Cylinder)
			elseif n % 4 == 2 then -- chapeu de bolinho
				P(V(0.5, 1.3, 1.3), C(0, topo + 0.2, 0) * A(0, 0, math.pi / 2), t.base, Enum.PartType.Cylinder) P(V(1.2, 1.2, 1.2), C(0, topo + 0.55, 0), BR, Enum.PartType.Ball) P(V(0.4, 0.4, 0.4), C(0, topo + 1.2, 0), rgb(232, 44, 84), Enum.PartType.Ball)
			elseif n % 4 == 3 then P(V(1.34, 0.3, 1.24), C(0, topo - 0.1, 0), cor) P(V(1.2, 0.14, 0.6), C(0, topo - 0.2, -0.8), escura) end
		else
			if n % 4 == 1 or n % 4 == 2 then -- capuz de dinossauro
				P(V(1.36, 0.5, 1.26), C(0, topo, 0.02), cor) P(V(1.36, 1.1, 0.24), C(0, topo - 0.5, 0.62), cor)
				for q = 0, 2 do P(V(0.16, 0.42, 0.42), C(0, topo + 0.24 - q * 0.42, -0.2 + q * 0.5) * A(math.pi / 4, 0, 0), t.detalhe) end
				for q = -1, 1, 2 do P(V(0.3, 0.3, 0.3), C(q * 0.4, topo + 0.3, -0.42), BR, Enum.PartType.Ball) end
			elseif n % 4 == 3 then P(V(1.34, 0.3, 1.24), C(0, topo - 0.1, 0), cor) P(V(0.3, 1.3, 1.3), C(0, topo - 0.1, 0) * A(0, 0, math.pi / 2), t.detalhe, Enum.PartType.Cylinder) end
		end
		une("Corpo")
		if empe then
			lista = {}
			for q = -1, 1, 2 do
				P(V(0.42, 0.7, 0.46), C(q * 0.98, base + 1.5, -0.1) * A(0, 0, -q * 0.3), cor)
				P(V(0.4, 1.3, 0.42), C(q * 1.24, base + 2.34, -0.2) * A(0, 0, -q * 0.22), pele)
			end
			if n == 9 or n == 12 then -- bandeira
				P(V(0.1, 3, 0.1), C(1.36, base + 4, -0.3), BR)
				for q = -1, 1 do P(V(2.6, 0.52, 0.08), C(2.7, base + 4.9 + q * 0.52, -0.3), if q == 0 then BR else cor) end
			elseif n == 10 then P(V(0.6, 0.9, 0.4), C(1.4, base + 3.3, -0.24), t.detalhe) P(V(0.24, 0.7, 0.36), C(1.4, base + 4, -0.24), t.detalhe) end
			une("Bracos")
		end
		modelo.Parent = pasta
	end
end

function B.montar(N)
	local campo = workspace.Novos_EmConstrucao["Campo" .. N]
	local X = 400 + (N - 1) * 5000
	local molde = SS.Novos.ConstrutorEstadio:Clone()
	molde.Parent = SS
	local E = require(molde)
	molde:Destroy()
	local t = E.Temas[N]
	for _, n in { "Estadio", "Torcida", "Academia" } do local v = campo:FindFirstChild(n) if v then v:Destroy() end end
	B.torcedores(N, t)
	local fora = Instance.new("Folder") -- monta fora do mapa e entrega pronto, por partes

	local est = Instance.new("Folder")
	est.Name = "Estadio"
	-- pecas repetidas do estadio 1, com as cores do tema
	local arq = Instance.new("Folder")
	arq.Name = "Arquibancada"
	for _, p in workspace.ChuteDeAura.Arquibancada:GetChildren() do
		if p.Name ~= "Torcida" and p.Name ~= "Casca" then p:Clone().Parent = arq end
	end
	local arena = workspace.ChuteDeAuraArena
	E.copiar({ arq, arena.CantoAzul, arena.CantoVermelho, arena.Bancos, arena.Tuneis, arena.Bandeiras, arena.Varais }, X, N, est)
	arq:Destroy()
	task.wait()
	local esc = workspace.ChuteDeAuraAreas.Campo6.Estadio.Escanteio:Clone()
	for _, p in esc:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame += V(X - 25400, 0, 0)
			if p.Name == "PanoEscanteio" then p.Color = if p.Position.X < X then t.a else t.b end
		end
	end
	esc.Parent = est
	E.casca(X, N, est)
	task.wait()
	E.enfeites(X, N, est)
	task.wait()
	E.detalhes(X, N, est)
	est.Parent = campo
	task.wait()

	local tor = Instance.new("Folder")
	tor.Name = "Torcida"
	tor.Parent = campo
	local n = E.encher(X, N, { est }, tor, Random.new(N * 97), 1)

	-- academia: mesmo lugar do Reino, cadeiras do tema
	local aca = workspace.ChuteDeAuraAreas.Campo6.Academia:Clone()
	local cc = SS.Novos.ConfigCadeiras:Clone()
	cc.Parent = SS
	local conf = require(cc)
	cc:Destroy()
	local mc = SS.Novos.ConstrutorCadeiras:Clone()
	mc.Parent = SS
	local cad = require(mc)
	mc:Destroy()
	for _, m in aca:GetChildren() do
		if m:IsA("Model") then
			m:RemoveTag(conf.Etiqueta)
			m:SetAttribute("Carga", m:GetAttribute("Carga") + (N - 6) * 4)
			m:SetAttribute("LigarAoAbrir", true)
			for _, d in m:GetDescendants() do if d:IsA("ProximityPrompt") then d.Enabled = false end end
		elseif m.Name == "Borda" then
			m.Color = t.detalhe
		end
	end
	for _, p in aca:GetDescendants() do if p:IsA("BasePart") then p.CFrame += V((N - 6) * 5000, 0, 0) end end
	for _, m in aca:GetChildren() do if m:IsA("Model") then cad.montar(m, conf) end end
	aca.Parent = campo
	fora:Destroy()
	return #est:GetDescendants(), n, #aca:GetDescendants()
end

function B.ligarCadeiras(N)
	local campo = (workspace.Novos_EmConstrucao:FindFirstChild("Campo" .. N) or workspace.ChuteDeAuraAreas:FindFirstChild("Campo" .. N))
	for _, m in campo.Academia:GetChildren() do
		if m:GetAttribute("LigarAoAbrir") then
			m:SetAttribute("LigarAoAbrir", nil)
			for _, d in m:GetDescendants() do if d:IsA("ProximityPrompt") then d.Enabled = true end end
			m:AddTag("CadeiraExtensora")
		end
	end
end

return B
