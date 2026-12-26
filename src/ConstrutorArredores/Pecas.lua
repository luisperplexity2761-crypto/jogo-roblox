--!nocheck
-- Pecas e ajudantes do cenario de fora. Coordenadas: x a partir do meio do campo, z do mundo.
local SS = game:GetService("ServerStorage")
local V, C, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local DE_PE = A(0, 0, math.pi / 2)
local K = {}

local function leve(p)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
end

function K.novo(pasta, cx, semente, refazerMoldes)
	local E = { r = Random.new(semente), camada0 = 0.06 }
	local r = E.r
	local base = C(cx, 0, 0)
	local pai = pasta
	local feitas = 0
	local function conta()
		feitas += 1
		if feitas % 150 == 0 then task.wait() end
	end

	-- cada regiao e um Model: o streaming carrega e solta por partes
	function E.regiao(nome)
		pai = Instance.new("Model")
		pai.Name = nome
		pai.Parent = pasta
		return pai
	end
	local function acaba(p, nome, tam, cf, cor, mat, extra)
		conta()
		leve(p)
		p.Name, p.Size, p.CFrame, p.Color, p.Material = nome, tam, base * cf, cor, mat or M.SmoothPlastic
		for k, v in extra or {} do p[k] = v end
		p.Parent = pai
		return p
	end
	function E.P(nome, tam, cf, cor, mat, extra)
		local p = Instance.new("Part")
		p.TopSurface, p.BottomSurface = 0, 0
		return acaba(p, nome, tam, cf, cor, mat, extra)
	end
	function E.cunha(nome, tam, cf, cor, mat, extra) return acaba(Instance.new("WedgePart"), nome, tam, cf, cor, mat, extra) end
	function E.disco(nome, raio, alt, cf, cor, mat, extra)
		local p = Instance.new("Part")
		p.Shape, p.TopSurface, p.BottomSurface = Enum.PartType.Cylinder, 0, 0
		return acaba(p, nome, V(alt, raio * 2, raio * 2), cf * DE_PE, cor, mat, extra)
	end
	function E.bola(nome, d, cf, cor, mat, extra)
		local p = Instance.new("Part")
		p.Shape, p.TopSurface, p.BottomSurface = Enum.PartType.Ball, 0, 0
		return acaba(p, nome, V(d, d, d), cf, cor, mat, extra)
	end
	function E.vara(nome, a, b, esp, cor, mat, extra)
		local d = b - a
		local cf = CFrame.lookAt((a + b) / 2, b, if math.abs(d.Unit.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0)) * A(0, math.pi / 2, 0)
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		return acaba(p, nome, V(d.Magnitude, esp, esp), cf, cor, mat, extra)
	end
	function E.elip(nome, tam, cf, cor, mat, extra)
		local p = E.P(nome, tam, cf, cor, mat, extra)
		local m = Instance.new("SpecialMesh")
		m.MeshType, m.Parent = Enum.MeshType.Sphere, p
		return p
	end
	-- folhagem da cidade: 1 malha leve repetida
	local MC = SS.MoldesCidade
	function E.copa(nome, tam, cf, cor, variante, mat)
		local p = MC.ArbustoLeve:Clone()
		p.MaterialVariant = variante or "Cidade_FolhasMiudas"
		return acaba(p, nome, tam, cf, cor, mat or M.Grass)
	end
	function E.arvore(x, z, s, y)
		local m = MC.ArvoreLeve
		local p = m:Clone()
		conta()
		leve(p)
		p.Size = m.Size * s
		p.CFrame = base * C(x, (y or 0) + m.Size.Y * s / 2 - 0.3, z) * A(0, r:NextNumber(0, 6.28), 0)
		p.Parent = pai
		return p
	end
	function E.flores(x, z, s, y)
		local m = MC.Florzinhas
		local p = m:Clone()
		conta()
		leve(p)
		p.Size = m.Size * s
		p.Color = ({ rgb(255, 255, 255), rgb(196, 130, 255), rgb(255, 214, 84), rgb(255, 120, 170) })[r:NextInteger(1, 4)]
		p.CFrame = base * C(x, (y or 0) + m.Size.Y * s / 2, z) * A(0, r:NextNumber(0, 6.28), 0)
		p.Parent = pai
		return p
	end

	-- chao: cada camada fica 0,22 acima da outra, para nao piscar de longe
	function E.topo(camada) return E.camada0 + 0.22 * camada end
	function E.placa(nome, x, z, larg, prof, giro, camada, cor, mat, extra)
		return E.P(nome, V(larg, 1, prof), C(x, E.topo(camada) - 0.5, z) * A(0, giro or 0, 0), cor, mat, extra)
	end
	function E.mancha(nome, x, z, raio, camada, cor, mat, extra) -- contorno organico: discos juntos
		E.disco(nome, raio, 1, C(x, E.topo(camada) - 0.5, z), cor, mat, extra)
		local n = 4
		local a0 = r:NextNumber(0, 6)
		for k = 1, n do
			local a, d = a0 + k * 6.283 / n + r:NextNumber(-0.4, 0.4), raio * r:NextNumber(0.55, 0.8)
			E.disco(nome, raio * r:NextNumber(0.42, 0.66), 1, C(x + math.cos(a) * d, E.topo(camada) - 0.5 - k * 0.012, z + math.sin(a) * d), cor, mat, extra)
		end
	end
	-- curva suave pelos pontos {x, z}
	function E.curva(pontos, passos)
		local s = {}
		local function pt(i) return pontos[math.clamp(i, 1, #pontos)] end
		for i = 1, #pontos - 1 do
			local a, b, c, d = pt(i - 1), pt(i), pt(i + 1), pt(i + 2)
			for k = 0, passos - 1 do
				local t = k / passos
				local function f(q)
					return 0.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t * t + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t * t * t)
				end
				table.insert(s, { f(1), f(2) })
			end
		end
		table.insert(s, pontos[#pontos])
		return s
	end
	function E.faixa(nome, pts, larg, camada, cor, mat, extra) -- rio, trilha, espuma
		for i = 1, #pts - 1 do
			local a, b = V(pts[i][1], 0, pts[i][2]), V(pts[i + 1][1], 0, pts[i + 1][2])
			local y = E.topo(camada) - 0.5 - (i % 2) * 0.02
			E.P(nome, V(larg, 1, (b - a).Magnitude + larg * 0.12), CFrame.lookAt((a + b) / 2, b) + V(0, y, 0), cor, mat, extra)
			if i > 1 then E.disco(nome, larg / 2, 1, C(a.X, y - 0.01, a.Z), cor, mat, extra) end
		end
	end

	-- lugares ocupados ------------------------------------------------
	local rets, circs = {}, {}
	function E.reservaRet(x0, x1, z0, z1) table.insert(rets, { x0, x1, z0, z1 }) end
	function E.reserva(x, z, raio) table.insert(circs, { x, z, raio }) end
	function E.reservaFaixa(pts, raio) for _, q in pts do E.reserva(q[1], q[2], raio) end end
	function E.livre(x, z, raio)
		for _, q in rets do
			if x > q[1] - raio and x < q[2] + raio and z > q[3] - raio and z < q[4] + raio then return false end
		end
		for _, q in circs do
			local dx, dz, d = x - q[1], z - q[2], raio + q[3]
			if dx * dx + dz * dz < d * d then return false end
		end
		return true
	end
	-- montanhas de 4 lados que ja existem no mapa: nada nasce dentro delas
	function E.reservaPicos(paisagem, nome)
		for _, p in paisagem:GetChildren() do
			if p.Name == nome then
				local c = (p.CFrame * C(p.Size.X / 2, -p.Size.Y / 2, -p.Size.Z / 2)).Position
				E.reserva(c.X - cx, c.Z, p.Size.X * 0.8)
			end
		end
	end
	-- reserva tudo que ja esta no chao da paisagem pronta
	function E.reservaPaisagem(paisagem)
		for _, p in paisagem:GetDescendants() do
			if p:IsA("BasePart") then
				local maior = math.max(p.Size.X, p.Size.Y, p.Size.Z)
				if maior > 5 and maior < 500 and p.Position.Y < maior * 0.6 + 4 then E.reserva(p.Position.X - cx, p.Position.Z, math.min(math.max(p.Size.X, p.Size.Z), math.max(p.Size.Y, p.Size.Z)) * 0.5) end
			end
		end
	end
	-- n tentativas dentro do retangulo; f(x, z, k) so onde estiver livre
	function E.espalha(n, x0, x1, z0, z1, raio, f, junto)
		local k, tent = 0, 0
		while k < n and tent < n * 8 do
			tent += 1
			local x, z = r:NextNumber(x0, x1), r:NextNumber(z0, z1)
			if E.livre(x, z, raio) then
				k += 1
				f(x, z, k)
				if not junto then E.reserva(x, z, raio) end
			end
		end
		return k
	end
	-- bosque: grupo oval de arvores, mais altas no meio
	function E.bosque(x, z, rx, rz, n, f)
		for _ = 1, n * 4 do
			if n <= 0 then break end
			local a, d = r:NextNumber(0, 6.283), math.sqrt(r:NextNumber())
			local px, pz = x + math.cos(a) * d * rx, z + math.sin(a) * d * rz
			if E.livre(px, pz, 5) then
				E.reserva(px, pz, 5)
				f(px, pz, 1.25 - d * 0.4 + r:NextNumber(-0.12, 0.2))
				n -= 1
			end
		end
	end

	-- moldes: varias pecas viram uma so, guardada em ServerStorage.MoldesArredores ---------------
	local MA = SS:FindFirstChild("MoldesArredores")
	if not MA then
		MA = Instance.new("Folder")
		MA.Name = "MoldesArredores"
		MA.Parent = SS
	end
	-- f(D) desenha perto da origem, com o chao em y = 0 e a frente em +Z
	function E.molde(nome, mat, f)
		local ja = MA:FindFirstChild(nome)
		if ja and not refazerMoldes then return end
		if ja then ja:Destroy() end
		local lista, D = {}, {}
		local function poe(p, tam, cf, cor)
			p.Size, p.CFrame, p.Color, p.Material, p.Anchored = tam, cf, cor, mat or M.SmoothPlastic, true
			p.TopSurface, p.BottomSurface = 0, 0
			p.Parent = MA
			table.insert(lista, p)
			return p
		end
		function D.P(tam, cf, cor) return poe(Instance.new("Part"), tam, cf, cor) end
		function D.cunha(tam, cf, cor) return poe(Instance.new("WedgePart"), tam, cf, cor) end
		function D.quina(tam, cf, cor) return poe(Instance.new("CornerWedgePart"), tam, cf, cor) end
		-- peca pequena vira bloco: de longe parece igual e pesa dez vezes menos no celular
		function D.disco(raio, alt, cf, cor) if raio < 1.35 then return D.P(V(raio * 1.8, alt, raio * 1.8), cf, cor) end local p = Instance.new("Part") p.Shape = Enum.PartType.Cylinder return poe(p, V(alt, raio * 2, raio * 2), cf * DE_PE, cor) end
		function D.bola(d, cf, cor) if d < 2.7 then return D.P(V(d, d, d) * 0.84, cf * A(0.5, 0.6, 0.3), cor) end local p = Instance.new("Part") p.Shape = Enum.PartType.Ball return poe(p, V(d, d, d), cf, cor) end
		function D.vara(a, b, esp, cor)
			local d = b - a
			local cf = CFrame.lookAt((a + b) / 2, b, if math.abs(d.Unit.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0)) * A(0, math.pi / 2, 0)
			if esp < 2.7 then return D.P(V(d.Magnitude, esp * 0.9, esp * 0.9), cf, cor) end
			local p = Instance.new("Part") p.Shape = Enum.PartType.Cylinder
			return poe(p, V(d.Magnitude, esp, esp), cf, cor)
		end
		function D.telhado(larg, alt, prof, cf, cor) -- duas aguas, cumeeira em X, base em cf
			for k = 0, 1 do D.cunha(V(larg, alt, prof / 2), cf * A(0, k * math.pi, 0) * C(0, alt / 2, -prof / 4), cor) end
		end
		function D.piramide(raio, alt, cf, cor) -- 4 lados
			for k = 0, 3 do D.quina(V(raio, alt, raio), cf * A(0, k * math.pi / 2, 0) * C(-raio / 2, alt / 2, raio / 2), cor) end
		end
		f(D)
		local primeira = table.remove(lista, 1)
		local ok, u = pcall(function() return primeira:UnionAsync(lista, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic) end)
		if ok then
			u.Name, u.UsePartColor, u.Material = nome, false, mat or M.SmoothPlastic
			u:SetAttribute("Desvio", u.CFrame)
			leve(u)
			u.Parent = MA
		end
		primeira:Destroy()
		for _, p in lista do p:Destroy() end
		if not ok then error("molde " .. nome .. ": " .. tostring(u)) end
	end
	-- metade de baixo de uma bola: raiz das ilhas que flutuam. cf = meio do lado plano
	function E.meia(nome, raio, fundo, cf, cor, mat)
		if not MA:FindFirstChild("MeiaBola") then
			local b, c = Instance.new("Part"), Instance.new("Part")
			b.Shape, b.Size, b.CFrame, b.Anchored, b.Parent = Enum.PartType.Ball, V(20, 20, 20), C(0, 0, 0), true, MA
			c.Size, c.CFrame, c.Anchored, c.Parent = V(24, 12, 24), C(0, 6, 0), true, MA
			local u = b:SubtractAsync({ c }, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
			u.Name, u.UsePartColor = "MeiaBola", true
			leve(u)
			u.Parent = MA
			b:Destroy()
			c:Destroy()
		end
		return acaba(MA.MeiaBola:Clone(), nome, V(raio * 2, fundo, raio * 2), cf * C(0, -fundo / 2, 0), cor, mat)
	end
	function E.poe(nome, cf, s, extra)
		conta()
		local m = MA[nome]
		local p = m:Clone()
		local d = m:GetAttribute("Desvio")
		s = s or 1
		p:SetAttribute("Desvio", nil)
		p.Size = m.Size * s
		p.CFrame = base * cf * C(d.Position * s) * d.Rotation
		for k, v in extra or {} do p[k] = v end
		p.Parent = pai
		return p
	end
	function E.em(nome, x, z, giro, s, y, extra) return E.poe(nome, C(x, y or E.topo(0), z) * A(0, giro or 0, 0), s, extra) end

	-- morro redondo com arvores no alto, igual aos que ja existem
	function E.morro(x, z, raio, cor, arvores)
		local y = -raio * 0.38
		E.bola("Morro", raio * 2, C(x, y, z), cor, M.Grass, { MaterialVariant = "Cidade_Colina" })
		for _ = 1, arvores or 3 do
			local a, inc = r:NextNumber(0, 6.283), r:NextNumber(0.1, 0.75)
			local px, pz = math.cos(a) * math.sin(inc) * raio, math.sin(a) * math.sin(inc) * raio
			E.arvore(x + px, z + pz, r:NextNumber(1.6, 2.4), y + math.cos(inc) * raio - 1)
		end
	end
	return E
end

return K
