-- Ceu, luz e particulas de cada mundo. So no aparelho do jogador: cada um ve o ceu do mundo em que esta.
local Lighting = game:GetService("Lighting")
local rgb = Color3.fromRGB
local M = {}
-- ceu = "dia" usa o ceu do jogo; "noite" usa o ceu escuro do Roblox com estrelas
-- pintado = nome de um Sky dentro de ChuteDeAuraAreas (quadro pintado); sem ele, vale o "ceu"
-- ceu pintado precisa de ClockTime de dia: de noite o Roblox apaga a pintura. Mundo escuro = Brightness e Ambient baixos
M.Mundos = {
	{ ceu = "dia", pintado = "CeuCampinho" }, -- 1: a luz original do lugar
	{ ceu = "dia", pintado = "CeuPraia", ClockTime = 16.6, Brightness = 2.8, Ambient = rgb(185, 160, 150), OutdoorAmbient = rgb(225, 190, 165), ar = { rgb(235, 246, 255), rgb(200, 228, 250), 0.14, 0 }, tinta = rgb(255, 240, 222), saturacao = 0.12 },
	{ ceu = "dia", pintado = "CeuNeve", ClockTime = 10, Brightness = 2, Ambient = rgb(140, 156, 185), OutdoorAmbient = rgb(170, 188, 215), ar = { rgb(214, 232, 250), rgb(170, 200, 235), 0.26, 0.6 }, tinta = rgb(232, 243, 255), saturacao = 0,
		cai = { textura = "rbxasset://textures/particles/sparkles_main.dds", cor = rgb(255, 255, 255), taxa = 170, tamanho = 0.55, vida = 7, vel = 9, brilho = 0 } },
	{ ceu = "noite", pintado = "CeuVulcao", ClockTime = 12, Brightness = 1.3, Ambient = rgb(165, 110, 105), OutdoorAmbient = rgb(180, 120, 110), ar = { rgb(255, 150, 95), rgb(190, 70, 50), 0.14, 0 }, tinta = rgb(255, 226, 210), saturacao = 0.1,
		cai = { textura = "rbxasset://textures/particles/sparkles_main.dds", cor = rgb(255, 120, 40), taxa = 70, tamanho = 0.5, vida = 6, vel = -7, brilho = 1 } },
	{ ceu = "noite", pintado = "CeuGalaxia", ClockTime = 13, Brightness = 1.1, Ambient = rgb(120, 105, 175), OutdoorAmbient = rgb(125, 112, 185), ar = { rgb(110, 80, 190), rgb(60, 40, 130), 0.05, 0 }, tinta = rgb(240, 234, 255), saturacao = 0.12, estrelas = 5000,
		cai = { textura = "rbxasset://textures/particles/sparkles_main.dds", cor = rgb(190, 160, 255), taxa = 26, tamanho = 0.7, vida = 8, vel = 1.5, brilho = 1 } },
	{ ceu = "dia", pintado = "CeuReino", ClockTime = 8, Brightness = 2.7, Ambient = rgb(160, 145, 165), OutdoorAmbient = rgb(200, 180, 190), ar = { rgb(255, 236, 240), rgb(255, 220, 200), 0.12, 0 }, tinta = rgb(255, 246, 232), saturacao = 0.08,
		cai = { textura = "rbxasset://textures/particles/sparkles_main.dds", cor = rgb(255, 220, 110), taxa = 26, tamanho = 0.7, vida = 8, vel = 2, brilho = 1 } },
}

local LUZ = { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient" }
local original, ceuDia, ceuNoite, cc
local ares = {} -- Atmosphere -> valores originais
local pintados = {} -- nome -> Sky pintado

local function preparar()
	if original then
		return
	end
	original = {}
	for _, k in LUZ do
		original[k] = Lighting[k]
	end
	ceuDia = Lighting:FindFirstChildOfClass("Sky")
	for _, a in Lighting:GetChildren() do
		if a:IsA("Atmosphere") then
			ares[a] = { a.Color, a.Decay, a.Density, a.Haze }
		end
	end
	ceuNoite = Instance.new("Sky") -- o ceu padrao do Roblox: a noite mostra estrelas de verdade
	ceuNoite.Name, ceuNoite.SunAngularSize, ceuNoite.MoonAngularSize = "CeuNoite", 0, 9
	for _, m in M.Mundos do
		local s = m.pintado and script.Parent:FindFirstChild(m.pintado)
		if s and not pintados[m.pintado] then
			pintados[m.pintado] = s:Clone()
		end
	end
	cc = Instance.new("ColorCorrectionEffect")
	cc.Name, cc.Parent = "CorDoMundo", Lighting
end

function M.aplicar(i)
	preparar()
	local m = M.Mundos[i]
	for _, k in LUZ do
		Lighting[k] = m[k] or original[k]
	end
	local noite = m.ceu == "noite"
	ceuNoite.StarCount = m.estrelas or 1200
	-- so um ceu por vez dentro de Lighting
	local ceu = pintados[m.pintado or ""] or (if noite then ceuNoite else ceuDia)
	for _, s in Lighting:GetChildren() do
		if s:IsA("Sky") and s ~= ceu then
			s.Parent = nil
		end
	end
	if ceu then
		ceu.Parent = Lighting
	end
	for a, v in ares do
		local w = m.ar or v
		a.Color, a.Decay, a.Density, a.Haze = w[1], w[2], w[3], w[4]
	end
	cc.TintColor, cc.Saturation = m.tinta or Color3.new(1, 1, 1), m.saturacao or 0
end

-- volta tudo ao que era (usado so para testar no modo Edit)
function M.desfazer()
	if not original then
		return
	end
	M.aplicar(1)
	cc:Destroy()
	ceuNoite:Destroy()
	for _, s in pintados do
		s:Destroy()
	end
	table.clear(pintados)
	if ceuDia then
		ceuDia.Parent = Lighting
	end
	original = nil
	table.clear(ares)
end
return M
