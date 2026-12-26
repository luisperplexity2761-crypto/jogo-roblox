-- LocalScript em StarterPlayerScripts. O módulo compartilhado no cliente
-- preserva as referências à interface e à bola sem replicar objetos extras.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local pasta = game:GetService("ReplicatedStorage"):WaitForChild("ChuteDeAura")
local Voo = require(pasta:WaitForChild("VooEspacial"))
local Placar = require(pasta:WaitForChild("PlacarSorte"))
local Z = require(pasta:WaitForChild("ZonasVoo"))
local jogador = Players.LocalPlayer

function Voo.exibir(d)
	local personagem = jogador.Character
	local camera = workspace.CurrentCamera
	local foco, fov = camera.Focus,camera.FieldOfView
	local anterior, tipo = camera.CFrame,camera.CameraType
	local cena
	local tremor = 0
	local cancelado = false
	d.placar = Placar.nova(d.ui)
	d.tremer = function(valor) tremor = math.max(tremor,valor) end
	d.posicionar = function(origem,alvo,angulo)
		local instante = os.clock()*19
		local abalo = Vector3.new(math.noise(instante,1),math.noise(instante,5),math.noise(instante,9))
			* (if d.ui.calmo then 0 else tremor)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(origem+abalo,alvo+abalo*0.35)
		camera.Focus = CFrame.new(alvo)
		camera.FieldOfView = angulo
	end
	local function finalizar(concluido)
		if cena then cena:acabar() end
		camera.Focus = foco
		-- No fim normal a abertura do ovo continua exatamente deste enquadramento.
		if not concluido then
			camera.FieldOfView, camera.CameraType, camera.CFrame = fov,tipo,anterior
		end
	end
	local con = script.Destroying:Connect(function()
		cancelado = true
		finalizar()
		d.placar:esconder()
	end)
	local ok,erro = xpcall(function()
		cena = Voo.nova(d)
		while not cancelado do
			local dt = RunService.PreRender:Wait()
			if jogador.Character ~= personagem or not d.bola.Parent or workspace.CurrentCamera ~= camera then
				cancelado = true
				break
			end
			tremor = math.max(tremor-1.9*dt,0)
			if cena:quadro(dt) then break end
		end
	end,debug.traceback)
	con:Disconnect()
	finalizar(ok and not cancelado)
	if not ok then warn("[VooCliente] "..tostring(erro)) end
	if cancelado or not ok then
		d.placar:esconder()
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Custom,Z.FovMin
	end
	return d.placar,cancelado
end
