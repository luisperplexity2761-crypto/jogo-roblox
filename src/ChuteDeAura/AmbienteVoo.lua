-- Efeitos exclusivos do jogador. Uma sessão possui seus próprios recursos e
-- restaura todas as propriedades alteradas, inclusive em caso de interrupção.
local Sons = require(script.Parent:WaitForChild("SomEstadio"))
local Lighting = game:GetService("Lighting")
local Z = require(script.Parent.ZonasVoo)
local Ambiente = {}
Ambiente.__index = Ambiente

local function ligar(a, b)
	local fio = Instance.new("Wire")
	fio.SourceInstance, fio.TargetInstance, fio.Parent = a, b, a
end

function Ambiente.novo()
	return setmetatable({originais={}, criados={}, atmosferas={}}, Ambiente)
end

function Ambiente:guardar(obj, chaves)
	local valores = {}
	for _,nome in chaves do valores[nome] = obj[nome] end
	self.originais[obj] = valores
end

function Ambiente:criar(tipo, pai)
	local item = Instance.new(tipo)
	table.insert(self.criados, item)
	item.Name = "Voo_"..tipo
	item.Parent = pai
	return item
end

function Ambiente:iniciar(voo)
	self:guardar(Lighting, {"Ambient","OutdoorAmbient"})
	for _,obj in Lighting:GetChildren() do
		if obj:IsA("Atmosphere") then
			self:guardar(obj, {"Color","Decay","Density","Haze","Glare"})
			table.insert(self.atmosferas, obj)
		elseif obj:IsA("SunRaysEffect") or obj:IsA("DepthOfFieldEffect") then
			self:guardar(obj, {"Enabled"})
			obj.Enabled = false
		end
	end
	if #self.atmosferas == 0 then
		table.insert(self.atmosferas, self:criar("Atmosphere", Lighting))
	end
	self.cc = self:criar("ColorCorrectionEffect", Lighting)
	self.vento = self:criar("AudioPlayer", voo.pastaVoo)
	self.vento.Asset = "rbxasset://sounds/action_falling.ogg"
	self.vento.Looping, self.vento.Volume = true, 0
	self.eq = self:criar("AudioEqualizer", voo.pastaVoo)
	ligar(self.vento, self.eq)
	ligar(self.eq, self:criar("AudioDeviceOutput", voo.pastaVoo))
	self.vento:Play()

	local p = voo.rastro.p
	self.luz = self:criar("PointLight",p)
	self.luz.Range, self.luz.Brightness = 13, 0
	self.aura = self:criar("Highlight",voo.pastaVoo)
	self.aura.Adornee, self.aura.DepthMode = voo.bola, Enum.HighlightDepthMode.Occluded
	self.aura.FillTransparency, self.aura.OutlineTransparency = 0.97, 0.38
	self.fogo = self:criar("ParticleEmitter",p)
	local f = self.fogo
	f.Enabled = false
	f.Texture = "rbxasset://textures/particles/fire_main.dds"
	f.Rate, f.Lifetime, f.Speed = 54, NumberRange.new(0.18,0.37), NumberRange.new(14,28)
	f.EmissionDirection, f.SpreadAngle = Enum.NormalId.Bottom, Vector2.new(13,13)
	f.LightEmission, f.LightInfluence, f.LockedToPart = 0.8, 0, true
	f.Size = NumberSequence.new(3.6,0.1)
	f.Transparency = NumberSequence.new(0.44,1)
	f.RotSpeed = NumberRange.new(-90,90)
end

local function lerp(a,b,k) return a+(b-a)*k end
function Ambiente:atualizar(voo, dt, vel, queda)
	local i = voo.zona
	local z = Z.Zonas[i]
	local fase = math.clamp((voo.u-i+1)/0.36,0,1)
	local k = fase*fase*(3-2*fase)
	local a = Z.Zonas[math.max(i-1,1)]
	local ceu = a.cor:Lerp(z.cor,k)
	local alto = a.topo:Lerp(z.topo,k)
	local cor = a.ambiente:Lerp(z.ambiente,k)
	local ar = lerp(a.vento,z.vento,k)
	local entrada = math.min(voo.t/0.38,1)
	local base = self.originais[Lighting]
	Lighting.Ambient = base.Ambient:Lerp(cor,entrada)
	Lighting.OutdoorAmbient = base.OutdoorAmbient:Lerp(cor:Lerp(ceu,0.3),entrada)
	self.cc.TintColor = Color3.new(1,1,1):Lerp(a.luz:Lerp(z.luz,k),entrada)
	self.cc.Contrast = lerp(a.contraste,z.contraste,k)*entrada
	self.cc.Saturation = lerp(a.saturacao,z.saturacao,k)*entrada
	for _,atm in self.atmosferas do
		atm.Color, atm.Decay = ceu, alto
		atm.Density, atm.Haze, atm.Glare = lerp(a.densidade,z.densidade,k), lerp(a.nevoa,z.nevoa,k), 0
	end
	self.vento.Volume = if Sons.ativo() then math.clamp(ar*vel*entrada*0.34,0,0.16)*Sons.ganho() else 0
	self.vento.PlaybackSpeed = 0.62+0.54*vel
	self.eq.HighGain, self.eq.MidGain = -30*(1-math.min(ar*1.55,1)), -10*(1-ar)
	local fogo = queda -- pega fogo desde o comeco da queda
	local energia = voo.altura >= Z.Reentrada
	local ativa = energia or fogo
	local tinta = if fogo then Z.Fogo else z.rastro
	if self.tinta ~= tinta then
		self.tinta = tinta
		self.luz.Color, self.aura.FillColor, self.aura.OutlineColor = tinta, tinta, tinta
		local nucleo = if fogo then Z.Faisca else tinta:Lerp(Color3.new(1,1,1),0.65)
		self.fogo.Color = ColorSequence.new(nucleo,tinta)
		self.fogo.Transparency = NumberSequence.new(if fogo then 0.22 else 0.54,1)
		voo.rastro.e.Color = ColorSequence.new(nucleo,tinta)
		for j,q in voo.rastro.f do
			q.f.Color = ColorSequence.new(tinta:Lerp(nucleo,j/#voo.rastro.f),tinta)
		end
		for _,q in voo.feixesTela do q.f.BackgroundColor3 = nucleo end
	end
	self.luz.Brightness = if ativa then 0.25+0.32*vel else 0
	self.aura.Enabled = ativa
	self.fogo.Enabled = (fogo or z.arte=="orbita" or z.arte=="nebulosa") and vel>0.22
	voo.rastro.e.Rate = if fogo then 92 elseif energia then 58 else 24
	voo.fundoBaixo.BackgroundColor3, voo.fundoCima.BackgroundColor3 = ceu, alto
	if voo.estrelas then
		voo.estrelas.Visible = voo.u >= 1.45
		voo.estrelas.Position = UDim2.fromScale(0.5,(voo.u*0.23)%1)
	end
	if voo.raios then
		voo.raios.Visible = z.arte=="vazio" and k>0.5
		voo.raios.Rotation = voo.tv*(if voo.ui.calmo then 2 else 14)
	end
end

function Ambiente:fechar()
	if self.fechado then return end
	self.fechado = true
	for obj,valores in self.originais do
		for nome,valor in valores do
			if obj == Lighting or obj.Parent then obj[nome] = valor end
		end
	end
	for _,item in self.criados do item:Destroy() end
end
return Ambiente
