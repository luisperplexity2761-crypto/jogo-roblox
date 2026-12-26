--!strict
-- Graficos leves, so no aparelho do jogador. Liga e desliga pelo atributo GraficosLeves do jogador:
-- quem escreve e a TelaCarregamento (botao MOBILE) e a janela Ajustes. ArenaVida, TorcidaViva e MundosCliente leem o mesmo atributo.
-- Tudo aqui volta ao normal quando o atributo e desligado. Nada muda no servidor nem na jogabilidade.
-- Medido em 26/12/2026 no Campinho: a torcida e uns 80% dos triangulos da tela. O cenario de fora quase nao pesa.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

-- >>> AJUSTE AQUI <<<
local TORCIDA_SOME = 0.65 -- parte dos torcedores que some
local PARTICULAS = 0.35 -- parte das particulas do mapa que continua
local PASTAS = { "ChuteDeAura", "ChuteDeAuraAreas", "ChuteDeAuraArena", "ArredoresMundos" } -- o mapa
local LOTE = 1500 -- objetos por quadro, para nao travar na hora de trocar

local jogador = Players.LocalPlayer
local ligado = false
local sombras = Lighting.GlobalShadows

-- o valor normal fica guardado num atributo do proprio objeto (so neste aparelho)
local function trocar(o: any, prop: string, leve: any)
	local guardado = o:GetAttribute("Leve_" .. prop)
	if ligado then
		if guardado == nil then
			o:SetAttribute("Leve_" .. prop, o[prop])
			o[prop] = leve
		end
	elseif guardado ~= nil then
		o[prop] = guardado
		o:SetAttribute("Leve_" .. prop, nil)
	end
end

-- so os efeitos do mapa: os do voo e da entrada do Secreto se cuidam sozinhos
local function efeito(o: Instance)
	if (o:IsA("BloomEffect") or o:IsA("SunRaysEffect") or o:IsA("DepthOfFieldEffect"))
		and not o.Name:find("^Voo_") and not o.Name:find("^EntradaSecreto") then
		trocar(o, "Enabled", false)
	end
end

local function objeto(o: Instance)
	if o:IsA("ParticleEmitter") then
		trocar(o, "Rate", ((o:GetAttribute("Leve_Rate") :: number?) or o.Rate) * PARTICULAS)
	elseif o:IsA("BasePart") then
		local m = o.Parent
		if m and m.Name == "Torcedor" then
			-- o sorteio vale para o torcedor inteiro: corpo e bracos somem juntos
			local some = m:GetAttribute("Leve_Some")
			if some == nil and ligado then
				some = math.random() < TORCIDA_SOME
				m:SetAttribute("Leve_Some", some)
			end
			if some then
				o.LocalTransparencyModifier = if ligado then 1 else 0
			end
		end
	end
end

local vez = 0
local function aplicar()
	ligado = jogador:GetAttribute("GraficosLeves") == true
	vez += 1
	local minha = vez
	Lighting.GlobalShadows = sombras and not ligado
	task.spawn(function()
		-- o voo e a entrada do Secreto guardam e devolvem estes efeitos: mexer no meio embaralha os dois
		while Lighting:FindFirstChild("Voo_ColorCorrectionEffect") or Lighting:FindFirstChild("EntradaSecretoCC") do
			task.wait(0.2)
		end
		if minha == vez then
			for _, o in Lighting:GetChildren() do
				efeito(o)
			end
		end
	end)
	local n = 0
	for _, nome in PASTAS do
		local pasta = workspace:FindFirstChild(nome)
		for _, o in if pasta then pasta:GetDescendants() else {} do
			objeto(o)
			n += 1
			if n % LOTE == 0 then
				task.wait()
				if minha ~= vez then
					return -- trocou de novo no meio: a chamada nova cuida de tudo
				end
			end
		end
	end
end

Lighting.ChildAdded:Connect(function(o)
	if ligado then
		efeito(o)
	end
end)
-- o mapa chega aos poucos (streaming): o que chega ou volta depois tambem entra no modo atual
for _, nome in PASTAS do
	task.spawn(function()
		local pasta = workspace:WaitForChild(nome, 120)
		if pasta then
			pasta.DescendantAdded:Connect(objeto)
			if ligado then
				aplicar()
			end
		end
	end)
end

jogador:GetAttributeChangedSignal("GraficosLeves"):Connect(aplicar)
if jogador:GetAttribute("GraficosLeves") then
	aplicar()
end
