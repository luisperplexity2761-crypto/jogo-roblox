-- Mostra a aura equipada de todo mundo que esta perto (cada cliente desenha as suas). O script Cliente chama Auras.quadro a cada quadro.
-- O servidor so publica o atributo AuraEquipada de cada jogador. A aura sai sozinha ao trocar, morrer, resetar ou sair do jogo.
local Players = game:GetService("Players")
local Catalogo = require(script.Parent.CatalogoAuras)
local Visual = require(script.Parent.VisualAuras)
local jogador = Players.LocalPlayer

local Auras = {}
local LONGE = 180 -- mais longe que isso nao desenha
local VERDE = Color3.fromRGB(70, 255, 130) -- carga perfeita
local PADRAO = Color3.fromRGB(200, 205, 220) -- rastro da bola de quem nao tem aura
local ativas = {} -- player -> { id, char, obj }
local previa, previaAte = nil, 0
local pasta

local function tirar(p, agora)
	local a = ativas[p]
	if a then
		a.obj:remover(agora)
		ativas[p] = nil
	end
end
Players.PlayerRemoving:Connect(function(p) tirar(p, true) end)

function Auras.equipada(p)
	return Catalogo.aura(p:GetAttribute("AuraEquipada"))
end
-- cor do rastro da bola
function Auras.cor(p)
	local aura = Auras.equipada(p)
	return if aura then aura.cores[1] else PADRAO
end
-- "ver em mim": so este jogador enxerga, por alguns segundos
function Auras.verPrevia(id, segundos)
	previa, previaAte = Catalogo.aura(id), os.clock() + segundos
end
function Auras.fimDaPrevia()
	previa = nil
end

-- carga = forca da barra de 0 a 1 enquanto o jogador segura o chute (nil = nao esta carregando)
function Auras.quadro(dt, carga, perfeito, calmo)
	Visual.calmo = calmo == true
	if not pasta then
		pasta = Instance.new("Folder")
		pasta.Name = "AurasLocais"
		pasta.Parent = workspace
	end
	if previa and os.clock() > previaAte then
		previa = nil
	end
	local camera = workspace.CurrentCamera.CFrame.Position
	for _, p in Players:GetPlayers() do
		local eu = p == jogador
		local aura = if eu and previa then previa else Auras.equipada(p)
		if eu and carga and not aura then
			aura = Catalogo.Carga
		end
		local char = p.Character
		local raiz, hum = char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
		local longe = if raiz then (raiz.Position - camera).Magnitude else math.huge
		if not hum or hum.Health <= 0 or (longe > LONGE and not eu) then
			aura = nil
		end
		local a = ativas[p]
		if a and (not aura or a.id ~= aura.id or a.char ~= char or not a.char.Parent) then
			tirar(p, a.char ~= char)
			a = nil
		end
		if aura and not a then
			local obj = Visual.criar(char, aura, pasta)
			if obj then
				a = { id = aura.id, char = char, obj = obj }
				ativas[p] = a
			end
		end
		if a then
			local forca = if eu and carga then 1 + math.floor(carga * 6) / 6 * 1.3 else 1
			a.obj:atualizar(dt, forca, if eu and carga and perfeito then VERDE else nil, if longe < 60 or eu then 1 elseif longe < 115 then 0.5 else 0.25)
		end
	end
end

return Auras
