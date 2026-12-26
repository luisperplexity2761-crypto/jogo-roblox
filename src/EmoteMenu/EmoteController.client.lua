-- Emote Menu: small panel on the right edge. Free emotes for everyone, VIP emotes need the subscription.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local gui = script.Parent
local config = require(gui:WaitForChild("EmoteConfig"))
local remote = ReplicatedStorage:WaitForChild("EmoteMenuRemote")
local root = gui:WaitForChild("Root")
local menu = root.Menu
local openButton = root.EmoteButton
local grid = menu.Grid
local tip = menu.Tip

local rgb = Color3.fromRGB
local function cs(a, b) return ColorSequence.new(a, b) end
local SLATE = {Base = rgb(24, 24, 36), Fill = cs(rgb(82, 82, 112), rgb(54, 54, 78)), Ring = cs(rgb(120, 120, 165), rgb(190, 190, 230))}
local CYAN = {Base = rgb(0, 110, 160), Fill = cs(rgb(120, 235, 255), rgb(20, 170, 235)), Ring = cs(rgb(60, 220, 255), Color3.new(1, 1, 1))}

local function sound(id, volume)
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxassetid://" .. id
	snd.Volume = volume
	snd.SoundGroup = SoundService:FindFirstChild("SFX")
	snd.Parent = script
	return snd
end
local SFX = {Hover = sound(88442833509532, 0.5), Press = sound(106984966606682, 0.5), Open = sound(80984744279155, 0.45), Close = sound(138409154614452, 0.5), Locked = sound(91501650514390, 0.35)}
-- segue o volume escolhido em Ajustes, no mesmo nivel dos outros cliques do jogo
-- (o kit roda isolado e nao pode carregar modulos do jogo; por isso le o volume direto do canal)
local function ganho()
	local efeitos = SoundService:FindFirstChild("EfeitosChuteDeAura")
	local canal = efeitos and efeitos:FindFirstChild("Efeitos")
	return if canal then canal.Volume else 1.4
end
local volumeKit = {}
for name, snd in SFX do volumeKit[name] = snd.Volume end
local function play(name)
	SFX[name].Volume = volumeKit[name] * ganho() * 0.3
	SoundService:PlayLocalSound(SFX[name])
end

-- so da para usar com o jogador livre: a tela do jogo esconde o Menu no chute, no voo, na revelacao,
-- na cadeira e quando ha outra janela aberta
local telaJogo = player:WaitForChild("PlayerGui"):WaitForChild("ChuteDeAura")
local menuJogo = telaJogo:WaitForChild("Menu")
local janelaDono -- janela do Painel do dono; so existe para as contas liberadas
local function podeUsar()
	return menuJogo.Visible and not player:GetAttribute("NaCadeira") and not (janelaDono and janelaDono.Visible)
end

local function setTheme(rootFrame, theme)
	rootFrame.BackgroundColor3 = theme.Base
	local face = rootFrame:FindFirstChild("ButtonBackground")
	if face then
		face.BackgroundGradient.Color = theme.Fill
		face.InnerStroke.InnerStrokeGradient.Color = theme.Ring
	end
end

-- hover / press / lean
local TWEEN = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local spinning = {}
local function wire(button, onClick)
	local hit, scale, icon = button:FindFirstChild("HitTarget"), button:FindFirstChild("ButtonScale"), button:FindFirstChild("Icon")
	local face = button:FindFirstChild("ButtonBackground")
	local g = face and face.InnerStroke:FindFirstChild("InnerStrokeGradient")
	if g then table.insert(spinning, g) end
	if not (hit and scale) then return end
	local hovering, pressing = false, false
	-- wide buttons grow less so they stay inside the menu
	local hoverScale = button.Size.X.Scale > 0 and 1.025 or 1.06
	local function refresh()
		TweenService:Create(scale, TWEEN, {Scale = pressing and 0.95 or hovering and hoverScale or 1}):Play()
		if icon then TweenService:Create(icon, TWEEN, {Rotation = hovering and -8 or 0}):Play() end
	end
	hit.MouseEnter:Connect(function()
		if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then return end
		hovering = true
		play("Hover")
		refresh()
	end)
	hit.MouseLeave:Connect(function() hovering = false pressing = false refresh() end)
	hit.MouseButton1Down:Connect(function() pressing = true refresh() end)
	hit.MouseButton1Up:Connect(function() pressing = false refresh() end)
	local lastPress = 0
	hit.Activated:Connect(function()
		if os.clock() - lastPress < 0.25 then return end
		lastPress = os.clock()
		play("Press")
		onClick()
	end)
end
RunService.RenderStepped:Connect(function(dt)
	for _, g in spinning do
		if g.Parent then g.Rotation = (g.Rotation + dt * 60) % 360 end
	end
end)

-- scale for any screen (designed at 1920x1200)
local function refit()
	local y = workspace.CurrentCamera.ViewportSize.Y
	root.FitScale.Scale = math.clamp(y / 1200, math.min(0.55, (y - 20) / 800), 1.4) -- em tela baixa o menu inteiro precisa caber
end
refit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)

local tipNumber = 0 -- the Tradutor changes tip.Text, so the text can't tell which tip is showing
local function showTip(text)
	tipNumber += 1
	local number = tipNumber
	tip.Text = text
	tip.Visible = true
	task.delay(2.5, function() if tipNumber == number then tip.Visible = false end end)
end

local vendeVip = (tonumber(config.VipGamePassId) or 0) > 0 or (type(config.SubscriptionId) == "string" and config.SubscriptionId ~= "")
local function isVip() return not vendeVip or player:GetAttribute("EmoteVip") == true end

-- playing emotes
local showCard, hideCard
local emoteSpeed = 1
local currentTrack, currentCard
local looping = config.LoopByDefault == true
local lastIndex, lastCell
local activeCard
local isOpen = false
-- avisa a tela das areas (botao TREINAR) que o lado direito esta ocupado
local function avisarOcupado()
	gui:SetAttribute("Ocupado", isOpen or activeCard ~= nil)
end
local animations = {}
local function stopEmote()
	if currentTrack then
		currentTrack:Stop(0.2)
		currentTrack = nil
	end
	if currentCard then
		currentCard.Card.ButtonBackground.PlayingStroke.Enabled = false
		currentCard = nil
	end
	if hideCard then hideCard() end
end
local function playEmote(index, cell, keepCard)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator or humanoid.Health <= 0 or not podeUsar() then return end
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		showTip("Seu avatar precisa ser R15")
		return
	end
	local id = animations[index]
	if not id then
		local ok, result, err = pcall(remote.InvokeServer, remote, "Animation", index)
		if not ok or not result then
			showTip(err == "VIP" and "Este emote é VIP" or "Não deu para tocar. Tente de novo!")
			return
		end
		id = result
		animations[index] = id
		if not podeUsar() then return end -- pode ter comecado a chutar enquanto o servidor respondia
	end
	if keepCard then
		if currentTrack then currentTrack:Stop(0.2) currentTrack = nil end
	else
		stopEmote()
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local ok, track = pcall(animator.LoadAnimation, animator, animation)
	if not ok then return end
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = looping
	track:Play(0.2)
	track:AdjustSpeed(emoteSpeed)
	currentTrack = track
	lastIndex, lastCell = index, cell
	if showCard and not keepCard then showCard(config.Emotes[index].Name) end
	currentCard = cell
	cell.Card.ButtonBackground.PlayingStroke.Enabled = true
	track.Stopped:Once(function()
		if currentTrack == track then
			currentTrack = nil
			if currentCard == cell then cell.Card.ButtonBackground.PlayingStroke.Enabled = false currentCard = nil end
		end
	end)
end
-- walking or jumping ends the emote
RunService.Heartbeat:Connect(function()
	if not currentTrack and not activeCard then return end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.MoveDirection.Magnitude > 0.1 or humanoid.Jump then stopEmote() end
end)
player.CharacterAdded:Connect(function() currentTrack = nil stopEmote() end)

-- speed card (right side, above the kick button) while an emote plays
local cardHolder = gui:WaitForChild("EmoteCard")
local chuteJogo = telaJogo:WaitForChild("Chute")
local function lugarCartao(animado)
	local x = if isOpen then -(24 + 468 + 16) * root.FitScale.Scale else -16
	local y = chuteJogo.AbsolutePosition.Y - gui.AbsolutePosition.Y - 10
	local alvo = UDim2.new(1, x, 0, y)
	cardHolder.AnchorPoint = Vector2.new(1, 1)
	if animado then
		TweenService:Create(cardHolder, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = alvo}):Play()
	else
		cardHolder.Position = alvo
	end
end
local cardTemplates = cardHolder.Templates
local RED = {Base = rgb(150, 10, 40), Fill = cs(rgb(255, 90, 120), rgb(225, 25, 60)), Ring = cs(rgb(255, 60, 90), Color3.new(1, 1, 1))}
local SPEED_MIN, SPEED_MAX, SPEED_STEP = 0.5, 2, 0.05
local cardConnections = {}
local function refitCard()
	cardHolder.FitScale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 1200, 0.55, 1.4)
end
refitCard()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refitCard)

hideCard = function()
	for _, conn in cardConnections do conn:Disconnect() end
	table.clear(cardConnections)
	local cell = activeCard
	activeCard = nil
	avisarOcupado()
	if not cell then return end
	local t = TweenService:Create(cell.Card.PopScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0})
	t:Play()
	t.Completed:Once(function() cell:Destroy() end)
end

showCard = function(name)
	hideCard()
	local cell = cardTemplates.CardTemplate:Clone()
	cell.Name = "EmoteCard"
	local card = cell.Card
	card.Header.Title.Text = name
	card.Body.Text = "Ande ou pule para parar"
	card.Body.Size = UDim2.new(1, -32, 0, 24)
	local content = card.Content

	-- speed slider
	local row = cardTemplates.SliderTemplate:Clone()
	row.Visible = true
	row.Position = UDim2.fromOffset(0, 0)
	row.Caption.Text = "VELOCIDADE"
	row.Parent = content
	local track = row.Track
	local dragging = false
	local function draw()
		local t = (emoteSpeed - SPEED_MIN) / (SPEED_MAX - SPEED_MIN)
		track.Fill.Size = UDim2.fromScale(t, 1)
		track.Knob.Position = UDim2.new(t, 0, 0.5, 0)
		row.Value.Text = string.format("%.2fx", emoteSpeed)
	end
	draw()
	local function setFromX(x)
		local t = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local value = SPEED_MIN + (SPEED_MAX - SPEED_MIN) * t
		value = math.floor(value / SPEED_STEP + 0.5) * SPEED_STEP
		if math.abs(value - emoteSpeed) > 0.001 then
			emoteSpeed = value
			draw()
			if currentTrack then currentTrack:AdjustSpeed(emoteSpeed) end
		end
	end
	track.HitTarget.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			TweenService:Create(track.Knob.KnobScale, TWEEN, {Scale = 1.2}):Play()
			setFromX(input.Position.X)
		end
	end)
	table.insert(cardConnections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end))
	table.insert(cardConnections, UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			TweenService:Create(track.Knob.KnobScale, TWEEN, {Scale = 1}):Play()
		end
	end))

	-- loop switch
	local loopRow = cardTemplates.ToggleTemplate:Clone()
	loopRow.Visible = true
	loopRow.Position = UDim2.fromOffset(0, 66)
	loopRow.Caption.Text = "REPETIR"
	loopRow.Parent = content
	local ON = {Base = rgb(20, 120, 30), Fill = cs(rgb(150, 255, 90), rgb(50, 205, 40)), Ring = cs(rgb(90, 255, 100), Color3.new(1, 1, 1))}
	local OFF = {Base = rgb(40, 40, 45), Fill = cs(rgb(150, 150, 155), rgb(90, 90, 95)), Ring = cs(rgb(130, 130, 135), rgb(200, 200, 200))}
	local function drawLoop()
		loopRow.Switch.Label.Text = looping and "SIM" or "NÃO"
		setTheme(loopRow.Switch, looping and ON or OFF)
	end
	drawLoop()
	wire(loopRow.Switch, function()
		looping = not looping
		drawLoop()
		if currentTrack then
			currentTrack.Looped = looping
		elseif looping and lastIndex and lastCell and lastCell.Parent then
			playEmote(lastIndex, lastCell, true)
		end
	end)

	-- stop button
	local stop = cardTemplates.ButtonTemplate:Clone()
	stop.Visible = true
	stop.Size = UDim2.fromOffset(360, 52)
	stop.Position = UDim2.fromOffset(180, 154)
	stop.Label.Text = "PARAR"
	setTheme(stop, RED)
	stop.Parent = content
	wire(stop, stopEmote)
	wire(card.Header.CloseButton, stopEmote)

	content.Position = UDim2.fromOffset(16, 92)
	content.Size = UDim2.new(1, -32, 0, 186)
	cell.Size = UDim2.fromOffset(400, 92 + 186 + 22)
	cell.Visible = true
	cell.Parent = cardHolder
	activeCard = cell
	lugarCartao(false)
	avisarOcupado()
	card.PopScale.Scale = 0.4
	TweenService:Create(card.PopScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	local ring = card.ButtonBackground.InnerStroke.InnerStrokeGradient
	local headRing = card.Header.ButtonBackground.InnerStroke.InnerStrokeGradient
	table.insert(spinning, ring)
	table.insert(spinning, headRing)
end

-- VIP shop pop-up
local shop = gui:WaitForChild("VipShop")
local shopFit = shop.FitScale
local Lighting = game:GetService("Lighting")
local blur = Lighting:FindFirstChild("EmoteShopBlur") or Instance.new("BlurEffect")
blur.Name = "EmoteShopBlur"
blur.Size = 0
blur.Parent = Lighting
local GREEN = {Base = rgb(20, 120, 30), Fill = cs(rgb(150, 255, 90), rgb(50, 205, 40)), Ring = cs(rgb(90, 255, 100), Color3.new(1, 1, 1))}
local GRAY = {Base = rgb(40, 40, 45), Fill = cs(rgb(150, 150, 155), rgb(90, 90, 95)), Ring = cs(rgb(130, 130, 135), rgb(200, 200, 200))}
local hasSubscription = type(config.SubscriptionId) == "string" and config.SubscriptionId ~= ""

local vipEmotes = {}
for _, e in config.Emotes do if e.Vip then table.insert(vipEmotes, e) end end
shop.Hero.Headline.Text = "LIBERE TODOS OS " .. #vipEmotes
shop.Perk1.Text = #vipEmotes .. " emotes VIP exclusivos"
if (tonumber(config.VipGamePassId) or 0) > 0 then shop.Perk3.Text = "Pague uma vez, é seu para sempre" end
for i = 1, 5 do
	local e = vipEmotes[i]
	local slot = shop.Preview["Slot" .. i]
	slot.Visible = e ~= nil
	if e then slot.Icon.Image = (e.Icon and ("rbxassetid://" .. e.Icon) or (e.EmoteId and ("rbxthumb://type=Asset&id=" .. e.EmoteId .. "&w=150&h=150")) or "rbxassetid://127793150014144") end
end
local more = #vipEmotes - 5
shop.Preview.Slot6.Visible = more > 0
shop.Preview.Slot6.More.Text = "+" .. math.max(more, 0)

local function fitShop()
	return math.clamp(workspace.CurrentCamera.ViewportSize.Y / 1200, 0.55, 1.4)
end
local function drawShop()
	local button = shop.SubscribeButton
	if isVip() then
		button.Label.Text = "VOCÊ É VIP!"
		button.Price.Text = "Todos os emotes liberados"
		setTheme(button, GRAY)
	else
		button.Label.Text = (tonumber(config.VipGamePassId) or 0) > 0 and "COMPRAR VIP" or "ASSINAR"
		setTheme(button, GREEN)
	end
end
local ROBUX = utf8.char(0xE002)
local function loadPrice()
	shop.SubscribeButton.Price.Text = ROBUX .. " " .. tostring(config.Price or 99)
end

local shopOpen = false
local function setShop(open)
	if open == shopOpen then return end
	shopOpen = open
	play(open and "Open" or "Close")
	if open then
		drawShop()
		task.spawn(loadPrice)
		shop.Visible = true
		shopFit.Scale = fitShop() * 0.6
		TweenService:Create(shopFit, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = fitShop()}):Play()
		TweenService:Create(blur, TweenInfo.new(0.3), {Size = 12}):Play()
	else
		local t = TweenService:Create(shopFit, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = fitShop() * 0.6})
		t:Play()
		TweenService:Create(blur, TweenInfo.new(0.2), {Size = 0}):Play()
		t.Completed:Once(function() if not shopOpen then shop.Visible = false end end)
	end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	if shopOpen then shopFit.Scale = fitShop() end
end)
wire(shop.Header.CloseButton, function() setShop(false) end)
local welcomeUntil = 0
wire(shop.SubscribeButton, function()
	if os.clock() < welcomeUntil then return end
	if isVip() then setShop(false) return end
	local passId = tonumber(config.VipGamePassId) or 0
	if passId > 0 then
		pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, player, passId)
	elseif hasSubscription then
		pcall(MarketplaceService.PromptSubscriptionPurchase, MarketplaceService, player, config.SubscriptionId)
	elseif RunService:IsStudio() and config.TestVipInStudio ~= false then
		pcall(remote.InvokeServer, remote, "TestVip")
	else
		play("Locked")
		showTip("O VIP ainda não está à venda")
	end
end)
-- spin the hero shine
task.spawn(function()
	local shine = shop.Hero:FindFirstChild("Shine")
	while shine do
		if shopOpen then shine.Rotation = (shine.Rotation + 1.2) % 360 end
		task.wait(0.03)
	end
end)
player:GetAttributeChangedSignal("EmoteVip"):Connect(function()
	drawShop()
	if isVip() and shopOpen then
		welcomeUntil = os.clock() + 2.2
		shop.Hero.Headline.Text = "BEM-VINDO AO"
		shop.Hero.Headline2.Text = "VIP!"
		shop.Hero.Sub.Text = "Todos os emotes liberados"
		play("Open")
		showTip("Você é VIP! Todos os emotes liberados")
		task.delay(2, setShop, false)
	end
end)

local function promptVip()
	setShop(true)
end

-- cards
local cells = {}
local template = menu.CardTemplate
for i, e in config.Emotes do
	local cell = template:Clone()
	cell.Name = e.Name
	cell.LayoutOrder = i
	cell.Visible = true
	local card = cell.Card
	card.Icon.Image = (e.Icon and ("rbxassetid://" .. e.Icon) or (e.EmoteId and ("rbxthumb://type=Asset&id=" .. e.EmoteId .. "&w=150&h=150")) or "rbxassetid://127793150014144")
	card.EmoteName.Text = e.Name
	card.VipBadge.Visible = vendeVip and e.Vip == true
	cell.Parent = grid
	cells[i] = cell
	wire(card, function()
		if e.Vip and not isVip() then
			play("Locked")
			showTip(e.Name .. " é um emote VIP")
			promptVip()
			return
		end
		if currentCard == cell then stopEmote() return end
		playEmote(i, cell)
	end)
end

-- sem VIP a venda, os filtros nao tem o que filtrar: a grade sobe para o lugar deles
if not vendeVip then
	menu.Chips.Visible = false
	grid.Position = UDim2.new(grid.Position.X.Scale, grid.Position.X.Offset, 0, 126)
end
local function drawLocks()
	local vip = isVip()
	for i, e in config.Emotes do
		cells[i].Card.Locked.Visible = e.Vip == true and not vip
	end
	menu.UnlockButton.Visible = not vip
	local bottom = vip and 681 or 614
	grid.Size = UDim2.new(1, -12, 0, bottom - grid.Position.Y.Offset)
	tip.Position = UDim2.new(0.5, 0, 0, bottom - 2)
end
drawLocks()
player:GetAttributeChangedSignal("EmoteVip"):Connect(drawLocks)

-- filters
local chip = "ALL"
-- "danca" encontra "Dança"
local ACENTOS = {["á"]="a", ["à"]="a", ["â"]="a", ["ã"]="a", ["é"]="e", ["ê"]="e", ["í"]="i", ["ó"]="o", ["ô"]="o", ["õ"]="o", ["ú"]="u", ["ç"]="c",
	["Á"]="a", ["À"]="a", ["Â"]="a", ["Ã"]="a", ["É"]="e", ["Ê"]="e", ["Í"]="i", ["Ó"]="o", ["Ô"]="o", ["Õ"]="o", ["Ú"]="u", ["Ç"]="c"}
local function simples(t) return (t:gsub(utf8.charpattern, ACENTOS):lower()) end
local function filter()
	local q = simples(menu.SearchBox.Input.Text)
	for i, e in config.Emotes do
		local okChip = chip == "ALL" or (chip == "VIP") == (e.Vip == true)
		cells[i].Visible = okChip and (q == "" or simples(e.Name):find(q, 1, true) ~= nil)
	end
	grid.CanvasPosition = Vector2.zero
end
menu.SearchBox.Input:GetPropertyChangedSignal("Text"):Connect(filter)
local function pickChip(name)
	chip = name
	for _, c in menu.Chips:GetChildren() do
		if c:GetAttribute("Chip") then setTheme(c, c.Name == name and CYAN or SLATE) end
	end
	filter()
end
for _, c in menu.Chips:GetChildren() do
	if c:GetAttribute("Chip") then wire(c, function() pickChip(c.Name) end) end
end
pickChip("ALL")

wire(menu.UnlockButton, promptVip)
wire(menu.StopButton, stopEmote)

-- open / close (slides in from the right edge)
local OPEN_POS = menu.Position
local CLOSED_POS = UDim2.new(OPEN_POS.X.Scale, OPEN_POS.X.Offset + 660, OPEN_POS.Y.Scale, OPEN_POS.Y.Offset)
local function setOpen(open)
	if open == isOpen or (open and not podeUsar()) then return end
	isOpen = open
	avisarOcupado()
	lugarCartao(true)
	gui:SetAttribute("MenuOpen", open)
	play(open and "Open" or "Close")
	if open then
		menu.Position = CLOSED_POS
		menu.Visible = true
		TweenService:Create(menu, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = OPEN_POS}):Play()
		task.spawn(function() pcall(remote.InvokeServer, remote, "Refresh") end)
	else
		local t = TweenService:Create(menu, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = CLOSED_POS})
		t:Play()
		t.Completed:Once(function() if not isOpen then menu.Visible = false end end)
	end
end
wire(openButton, function() setOpen(not isOpen) end)
wire(menu.Header.CloseButton, function() setOpen(false) end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	local key = config.Keybind
	if type(key) == "string" and key ~= "" and input.KeyCode.Name == key then setOpen(not isOpen) end
end)

-- other scripts can open it: EmoteMenu.Open:Fire()
local openEvent = gui:FindFirstChild("Open") or Instance.new("BindableEvent")
openEvent.Name = "Open"
openEvent.Parent = gui
openEvent.Event:Connect(function() setOpen(true) end)

-- the top-bar button toggles it: EmoteMenu.Toggle:Fire()
local toggleEvent = gui:FindFirstChild("Toggle") or Instance.new("BindableEvent")
toggleEvent.Name = "Toggle"
toggleEvent.Parent = gui
toggleEvent.Event:Connect(function() setOpen(not isOpen) end)

-- comecou a chutar, sentou na cadeira ou abriu outra janela: fecha tudo e solta o personagem
local function conferirLivre()
	local livre = podeUsar()
	gui:SetAttribute("Livre", livre)
	if not livre then
		setOpen(false)
		stopEmote()
	end
end
menuJogo:GetPropertyChangedSignal("Visible"):Connect(conferirLivre)
local function acharDono(g)
	if not g.Name:find("Painel") then return end
	janelaDono = g:WaitForChild("Janela", 10)
	if janelaDono then
		janelaDono:GetPropertyChangedSignal("Visible"):Connect(conferirLivre)
		conferirLivre()
	end
end
telaJogo.Parent.ChildAdded:Connect(acharDono)
for _, g in telaJogo.Parent:GetChildren() do task.spawn(acharDono, g) end
player:GetAttributeChangedSignal("NaCadeira"):Connect(conferirLivre)
chuteJogo:GetPropertyChangedSignal("AbsolutePosition"):Connect(function() lugarCartao(false) end)
conferirLivre()
