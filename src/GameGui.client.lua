-- LocalScript: StarterPlayer/StarterPlayerScripts/GameGui
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ActionEvent = ReplicatedStorage:WaitForChild("Action")
local StateEvent = ReplicatedStorage:WaitForChild("State")
local NotifyEvent = ReplicatedStorage:WaitForChild("Notify")

local player = Players.LocalPlayer
local RGB, OFF = Color3.fromRGB, UDim2.fromOffset
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local INK, PANEL, CARD, MUTED = RGB(18, 21, 31), RGB(28, 32, 46), RGB(43, 49, 69), RGB(150, 158, 182)
local ORANGE, GREEN, GOLD, BLUE, RED = RGB(232, 128, 58), RGB(94, 196, 122), RGB(238, 194, 104), RGB(92, 160, 226), RGB(210, 80, 80)
local state

local gui = Instance.new("ScreenGui")
gui.Name = "GameGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

-- Shrink the whole UI on small screens
local scale = Instance.new("UIScale")
scale.Parent = gui
local camera = workspace.CurrentCamera
local function rescale()
	scale.Scale = math.clamp(camera.ViewportSize.Y / 720, 0.6, 1.2)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

---------------------------------------------------------------- builders
local function make(class, parent, size, pos, color, radius)
	local o = Instance.new(class)
	o.Size = size
	o.Position = pos or OFF(0, 0)
	o.BackgroundColor3 = color or PANEL
	o.BackgroundTransparency = color and 0 or 1
	o.BorderSizePixel = 0
	if class == "TextButton" then
		o.AutoButtonColor = false
		o.Text = ""
	end
	if radius then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius)
		c.Parent = o
	end
	o.Parent = parent
	return o
end

local function label(parent, value, size, pos, textSize, color, align)
	local t = make("TextLabel", parent, size, pos)
	t.Text = value
	t.TextColor3 = color or WHITE
	t.TextSize = textSize
	t.Font = Enum.Font.GothamBlack
	t.TextXAlignment = Enum.TextXAlignment[align or "Left"]
	return t
end

local function stroke(o, color, width)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = color
	s.Thickness = width
	s.Parent = o
	return s
end

-- Light on top, darker at the bottom
local function shade(o)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(WHITE, RGB(205, 205, 220))
	g.Rotation = 90
	g.Parent = o
end

local function list(parent, gap, horizontal)
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, gap)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.FillDirection = Enum.FillDirection[horizontal and "Horizontal" or "Vertical"]
	l.Parent = parent
end

-- Small wall drawn from frames, used as an icon
local function brickIcon(parent, size, pos, color)
	local box = make("Frame", parent, OFF(size, size), pos, color:Lerp(WHITE, 0.6), 6)
	local u = (size - 4) / 6
	for row = 0, 2 do
		local spans = row == 1 and { { 0, 1.5 }, { 1.5, 4.5 }, { 4.5, 6 } } or { { 0, 3 }, { 3, 6 } }
		for k, s in spans do
			make("Frame", box, OFF((s[2] - s[1]) * u - 1.5, u * 2 - 1.5), OFF(2.5 + s[1] * u, 2.5 + row * u * 2),
				color:Lerp(BLACK, (row + k) % 2 * 0.12), 2)
		end
	end
	return box
end

-- Icons are drawn from frames, so no uploaded images are needed
local function icon(parent, kind, size, pos)
	if kind == "brick" then return brickIcon(parent, size, pos, Config.Walls.brick.color) end
	local box = make("Frame", parent, OFF(size, size), pos)
	if kind == "coin" then
		local c = make("Frame", box, UDim2.fromScale(1, 1), nil, GOLD, 50)
		stroke(c, RGB(168, 116, 40), 1.5)
		shade(c)
		stroke(make("Frame", c, UDim2.fromScale(0.56, 0.56), UDim2.fromScale(0.22, 0.22), RGB(250, 218, 138), 50), RGB(196, 144, 60), 1)
	elseif kind == "gold" then
		local g = make("Frame", box, UDim2.fromScale(1, 0.62), UDim2.fromScale(0, 0.19), RGB(244, 188, 60), 4)
		stroke(g, RGB(160, 110, 34), 1.5)
		shade(g)
		make("Frame", g, UDim2.fromScale(0.7, 0.2), UDim2.fromScale(0.12, 0.18), RGB(255, 232, 160), 3)
	elseif kind == "diamond" then
		local g = make("Frame", box, UDim2.fromScale(0.68, 0.68), UDim2.fromScale(0.16, 0.16), RGB(104, 204, 238), 3)
		g.Rotation = 45
		stroke(g, RGB(44, 112, 150), 1.5)
		make("Frame", g, UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.12, 0.12), RGB(206, 242, 255), 2)
	else -- boost, box
		local c = make("Frame", box, UDim2.fromScale(1, 1), nil, kind == "box" and RGB(150, 108, 70) or RGB(116, 96, 200), 7)
		shade(c)
		label(c, kind == "box" and "?" or "x2", UDim2.fromScale(1, 1), nil, math.floor(size * 0.46), WHITE, "Center")
	end
	return box
end

local function press(b)
	local s = Instance.new("UIScale")
	s.Parent = b
	b.Activated:Connect(function()
		s.Scale = 0.93
		TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
end

---------------------------------------------------------------- sounds
local muted = false
local sounds = {}
for name, info in Config.Sounds do
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = info.id ~= "" and info.id or info.builtin
	s.Volume = info.volume
	s.Parent = gui
	sounds[name] = s
end
local function sfx(name)
	local s = sounds[name]
	if muted or not s then return end
	s.PlaybackSpeed = 0.94 + math.random() * 0.12 -- small variation, so repeats do not tire
	s.TimePosition = 0
	s:Play()
end

---------------------------------------------------------------- top hint
local hint = make("Frame", gui, OFF(450, 38), UDim2.new(0.5, 0, 0, 6), INK, 19)
hint.AnchorPoint = Vector2.new(0.5, 0)
hint.BackgroundTransparency = 0.12
local hintStroke = stroke(hint, ORANGE, 2)
local mark = make("Frame", hint, OFF(26, 26), OFF(6, 6), ORANGE, 13)
label(mark, "!", UDim2.fromScale(1, 1), nil, 17, INK, "Center")
local hintText = label(hint, "Загрузка...", UDim2.new(1, -48, 1, 0), OFF(38, 0), 14)

---------------------------------------------------------------- left column
local left = make("Frame", gui, OFF(224, 0), UDim2.new(0, 10, 0.5, -10))
left.AnchorPoint = Vector2.new(0, 0.5)
left.AutomaticSize = Enum.AutomaticSize.Y
list(left, 6)

local function pill(order, kind, color)
	local p = make("Frame", left, UDim2.new(1, 0, 0, 38), nil, INK, 12)
	p.BackgroundTransparency = 0.12
	p.LayoutOrder = order
	stroke(p, color, 1.5).Transparency = 0.35
	icon(p, kind, 24, OFF(10, 7))
	local amount = label(p, "0", OFF(105, 38), OFF(43, 0), 19)
	local rate = label(p, "", OFF(80, 38), UDim2.new(1, -90, 0, 0), 12, color, "Right")
	return amount, rate
end
local bricksText, bricksRate = pill(1, "brick", ORANGE)
local moneyText, moneyRate = pill(2, "coin", GREEN)

local panel = make("Frame", left, UDim2.new(1, 0, 0, 0), nil, PANEL, 14)
panel.LayoutOrder = 3
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundTransparency = 0.08
stroke(panel, INK, 2)
local pad = Instance.new("UIPadding")
pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 7), UDim.new(0, 7)
pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 7), UDim.new(0, 7)
pad.Parent = panel
list(panel, 5)

local header = make("TextButton", panel, UDim2.new(1, 0, 0, 24))
header.LayoutOrder = 0
label(header, "СТРОЙКА", OFF(90, 24), OFF(4, 0), 14, GOLD)
icon(header, "gold", 16, OFF(100, 4))
local goldText = label(header, "0", OFF(24, 24), OFF(120, 0), 12)
icon(header, "diamond", 17, OFF(146, 4))
local diamondText = label(header, "0", OFF(24, 24), OFF(166, 0), 12)
local arrow = label(header, "▼", OFF(20, 24), UDim2.new(1, -22, 0, 0), 11, MUTED, "Center")
local shop = make("Frame", panel, UDim2.new(1, 0, 0, 0))
shop.LayoutOrder = 1
shop.AutomaticSize = Enum.AutomaticSize.Y
list(shop, 5)
local function setOpen(open)
	shop.Visible = open
	arrow.Text = open and "▼" or "▶"
end
setOpen(not UserInputService.TouchEnabled)
header.Activated:Connect(function() setOpen(not shop.Visible) end)

local order = 0
local function card(color, action, arg)
	order += 1
	local b = make("TextButton", shop, UDim2.new(1, 0, 0, 40), nil, CARD, 10)
	b.LayoutOrder = order
	shade(b)
	press(b)
	b.Activated:Connect(function()
		sfx("open")
		ActionEvent:FireServer(action, arg)
	end)
	brickIcon(b, 28, OFF(6, 6), color)
	local c = {
		button = b, stroke = stroke(b, CARD, 1.5),
		name = label(b, "", OFF(110, 18), OFF(41, 3), 13),
		price = label(b, "", OFF(110, 16), OFF(41, 20), 12, MUTED),
		badge = label(make("Frame", b, OFF(50, 22), UDim2.new(1, -56, 0, 9), INK, 8), "", UDim2.fromScale(1, 1), nil, 12, GREEN, "Center"),
	}
	return c
end
local cards = {}
for _, id in Config.WallOrder do
	cards[id] = card(Config.Walls[id].color, "wall", id)
	cards[id].name.Text = Config.Walls[id].name
end
local toolCard = card(BLUE, "tool")
toolCard.badge.TextColor3 = ORANGE

---------------------------------------------------------------- brick button and wall progress
local bottom = make("Frame", gui, OFF(220, 92), UDim2.new(0.5, 0, 1, -76))
bottom.AnchorPoint = Vector2.new(0.5, 1)
local bar = make("Frame", bottom, OFF(220, 22), nil, INK, 11)
stroke(bar, INK, 2)
local fill = make("Frame", bar, UDim2.fromScale(0, 1), nil, ORANGE, 11)
shade(fill)
local barText = label(bar, "", UDim2.fromScale(1, 1), nil, 12, WHITE, "Center")
-- Darker layer below gives the button a 3D edge
make("Frame", bottom, OFF(180, 54), OFF(20, 36), RGB(172, 78, 22), 16)
local brickButton = make("TextButton", bottom, OFF(180, 54), OFF(20, 30), ORANGE, 16)
shade(brickButton)
stroke(brickButton, RGB(255, 196, 130), 2)
brickIcon(brickButton, 32, OFF(14, 11), Config.Walls.brick.color)
label(brickButton, "КИРПИЧ", OFF(90, 54), OFF(55, 0), 18)
if UserInputService.KeyboardEnabled then
	local key = make("Frame", brickButton, OFF(22, 22), UDim2.new(1, -30, 0.5, -11), WHITE, 6)
	label(key, "Q", UDim2.fromScale(1, 1), nil, 13, INK, "Center")
end

local lastClick = 0
local function addBrick()
	if not state or os.clock() - lastClick < Config.ClickCooldown then return end
	lastClick = os.clock()
	ActionEvent:FireServer("brick")
	sfx("click")
	brickButton.Position = OFF(20, 36)
	TweenService:Create(brickButton, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Position = OFF(20, 30) }):Play()
end
brickButton.Activated:Connect(addBrick)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.Q then addBrick() end
end)

---------------------------------------------------------------- reset with confirmation
local reset = make("TextButton", shop, UDim2.new(1, 0, 0, 20))
reset.LayoutOrder = 100
label(reset, "Начать заново", OFF(100, 20), OFF(4, 0), 11, MUTED)
local mute = make("TextButton", reset, OFF(90, 20), UDim2.new(1, -94, 0, 0))
local muteText = label(mute, "Звук: вкл", UDim2.fromScale(1, 1), nil, 11, MUTED, "Right")
mute.Activated:Connect(function()
	muted = not muted
	muteText.Text = muted and "Звук: выкл" or "Звук: вкл"
end)
local confirm = make("Frame", gui, OFF(310, 130), UDim2.fromScale(0.5, 0.45), PANEL, 16)
confirm.AnchorPoint = Vector2.new(0.5, 0.5)
confirm.Visible = false
stroke(confirm, RED, 2)
label(confirm, "Удалить весь прогресс?", UDim2.new(1, 0, 0, 28), OFF(0, 14), 17, WHITE, "Center")
label(confirm, "Вернуть его будет нельзя", UDim2.new(1, 0, 0, 20), OFF(0, 42), 13, MUTED, "Center")
local function choice(value, x, color, callback)
	local b = make("TextButton", confirm, OFF(136, 38), OFF(x, 78), color, 10)
	label(b, value, UDim2.fromScale(1, 1), nil, 14, WHITE, "Center")
	b.Activated:Connect(function()
		confirm.Visible = false
		if callback then callback() end
	end)
end
choice("Удалить", 14, RED, function() ActionEvent:FireServer("reset") end)
choice("Отмена", 160, CARD)
reset.Activated:Connect(function() confirm.Visible = true end)

---------------------------------------------------------------- messages
local toast = make("Frame", gui, OFF(400, 34), UDim2.new(0.5, 0, 0, 52), INK, 12)
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Visible = false
local toastStroke = stroke(toast, BLUE, 2)
local toastText = label(toast, "", UDim2.fromScale(1, 1), nil, 14, WHITE, "Center")
local toastId = 0

local function pop(value, lucky)
	local t = label(gui, value, OFF(200, 30), UDim2.new(0.5, math.random(-80, 80), 1, -185), lucky and 28 or 19, lucky and GOLD or WHITE, "Center")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.TextStrokeTransparency = 0.4
	local tween = TweenService:Create(t, TweenInfo.new(lucky and 1.1 or 0.6), {
		Position = t.Position - OFF(0, lucky and 90 or 55), TextTransparency = 1, TextStrokeTransparency = 1,
	})
	tween.Completed:Connect(function() t:Destroy() end)
	tween:Play()
end

NotifyEvent.OnClientEvent:Connect(function(value, kind)
	if kind == "pop" or kind == "lucky" then
		if kind == "lucky" then sfx("lucky") end
		return pop(value, kind == "lucky")
	end
	toastId += 1
	local id = toastId
	toastText.Text = value
	toastStroke.Color = kind == "error" and RED or (kind == "reward" or kind == "floor" or kind == "coins") and GOLD or BLUE
	sfx(kind or "open")
	toast.Visible = true
	toast.Position = UDim2.new(0.5, 0, 0, 30)
	TweenService:Create(toast, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 52) }):Play()
	task.delay(3.5, function()
		if toastId == id then toast.Visible = false end
	end)
end)

---------------------------------------------------------------- right column: rank, boosts, orders
local right = make("Frame", gui, OFF(214, 0), UDim2.new(1, -10, 0.5, 10))
right.AnchorPoint = Vector2.new(1, 0.5)
right.AutomaticSize = Enum.AutomaticSize.Y
list(right, 6)

local rankCard = make("Frame", right, UDim2.new(1, 0, 0, 62), nil, PANEL, 14)
rankCard.BackgroundTransparency = 0.08
rankCard.LayoutOrder = 1
stroke(rankCard, GOLD, 1.5).Transparency = 0.35
local rankName = label(rankCard, "", OFF(130, 20), OFF(12, 7), 15, GOLD)
local rankBonus = label(rankCard, "", OFF(70, 20), UDim2.new(1, -82, 0, 7), 12, GREEN, "Right")
local rankNext = label(rankCard, "", OFF(190, 14), OFF(12, 27), 11, MUTED)
local rankBar = make("Frame", rankCard, UDim2.new(1, -24, 0, 7), OFF(12, 46), INK, 4)
local rankFill = make("Frame", rankBar, UDim2.fromScale(0, 1), nil, GOLD, 4)

local boostCards = {}
for i, id in { "bricks", "money", "build" } do
	local b = make("Frame", right, UDim2.new(1, 0, 0, 28), nil, RGB(72, 60, 128), 9)
	b.LayoutOrder = 1 + i
	b.Visible = false
	label(b, Config.Boosts[id], OFF(150, 28), OFF(12, 0), 12)
	boostCards[id] = { frame = b, time = label(b, "", OFF(50, 28), UDim2.new(1, -60, 0, 0), 12, GOLD, "Right") }
end

local orders = make("Frame", right, UDim2.new(1, 0, 0, 162), nil, PANEL, 14)
orders.BackgroundTransparency = 0.08
orders.LayoutOrder = 10
stroke(orders, INK, 2)
label(orders, "ЗАКАЗЫ", OFF(100, 24), OFF(12, 5), 14, GOLD)
local orderRows = {}
for i = 1, 3 do
	local row = make("Frame", orders, UDim2.new(1, -14, 0, 38), OFF(7, 30 + (i - 1) * 43), CARD, 9)
	local track = make("Frame", row, UDim2.new(1, -20, 0, 5), OFF(10, 27), INK, 3)
	orderRows[i] = {
		text = label(row, "", OFF(150, 20), OFF(10, 4), 11),
		count = label(row, "", OFF(50, 20), UDim2.new(1, -60, 0, 4), 11, GOLD, "Right"),
		fill = make("Frame", track, UDim2.fromScale(0, 1), nil, GREEN, 3),
	}
end

---------------------------------------------------------------- windows
local function clock(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function window(w, h, color)
	local f = make("Frame", gui, OFF(w, h), UDim2.fromScale(0.5, 0.46), PANEL, 18)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Visible = false
	f.Active = true
	local s = stroke(f, color, 2)
	return f, s
end
local function show(f)
	f.Visible = true
	f.Position = UDim2.fromScale(0.5, 0.5)
	TweenService:Create(f, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.46) }):Play()
	sfx("open")
end

-- Trader window
local trade, tradeStroke = window(470, 318, GOLD)
trade.Name = "Trade"
local tradeHead = make("Frame", trade, UDim2.new(1, 0, 0, 74), nil, GOLD, 18)
shade(tradeHead)
local tradeName = label(tradeHead, "", OFF(280, 24), OFF(20, 10), 20)
local tradeLine = label(tradeHead, "", OFF(420, 18), OFF(20, 36), 12, RGB(250, 244, 230))
local tradeTimer = label(trade, "", OFF(300, 20), OFF(20, 288), 12, MUTED)
local tradeMoney = label(trade, "", OFF(140, 20), UDim2.new(1, -160, 0, 288), 13, GOLD, "Right")
local function closeButton(f, callback)
	local x = make("TextButton", f, OFF(30, 30), UDim2.new(1, -42, 0, 12), INK, 10)
	label(x, "X", UDim2.fromScale(1, 1), nil, 14, WHITE, "Center")
	x.Activated:Connect(callback)
end
local trader
local function closeTrade()
	trader = nil
	trade.Visible = false
end
closeButton(trade, closeTrade)
local dealRows = {}
for i = 1, 3 do
	local row = make("Frame", trade, UDim2.new(1, -28, 0, 60), OFF(14, 84 + (i - 1) * 67), CARD, 12)
	shade(row)
	local buy = make("TextButton", row, OFF(104, 38), UDim2.new(1, -114, 0.5, -19), GREEN, 10)
	shade(buy)
	press(buy)
	icon(buy, "coin", 18, OFF(10, 10))
	buy.Activated:Connect(function()
		if trader then ActionEvent:FireServer("deal", trader, i) end
	end)
	dealRows[i] = {
		row = row, buy = buy, price = label(buy, "", OFF(68, 38), OFF(33, 0), 14),
		title = label(row, "", OFF(200, 20), OFF(60, 8), 14),
		desc = label(row, "", OFF(250, 16), OFF(60, 27), 11, MUTED),
		stock = label(row, "", OFF(200, 14), OFF(60, 42), 10, BLUE),
	}
end

local function updateTrade()
	local s = state
	if not trader or not s then return end
	tradeTimer.Text = "Новый завоз через " .. clock(Config.RestockTime - s.now % Config.RestockTime)
	tradeMoney.Text = Config.fmt(s.money) .. " монет"
	for i, r in dealRows do
		local deal = Config.Traders[trader].deals[i]
		local price = Config.dealPrice(trader, i, s.now, s.base)
		local stock = deal.stock - (s.used[trader .. i] or 0)
		local ok = stock > 0 and (deal.sell and s[deal.sell] > 0 or not deal.sell and s.money >= price)
		r.price.Text = (deal.sell and "+" or "") .. Config.fmt(price)
		r.stock.Text = stock > 0 and "Осталось: " .. stock or "Закончилось"
		r.buy.BackgroundColor3 = ok and RGB(58, 146, 86) or RGB(78, 84, 104)
	end
end

local daily -- window, created below
local function openTrade(id)
	trader = id
	daily.Visible = false
	local info = Config.Traders[id]
	tradeHead.BackgroundColor3 = info.color
	tradeStroke.Color = info.color
	tradeName.Text = info.name
	tradeLine.Text = info.line
	for i, r in dealRows do
		local deal = info.deals[i]
		if r.icon then r.icon:Destroy() end
		local kind = deal.box and "box" or deal.sell or deal.give.kind
		r.icon = icon(r.row, kind == "bricks" and "brick" or kind, 36, OFF(12, 12))
		r.title.Text = deal.title
		r.desc.Text = deal.desc
	end
	updateTrade()
	show(trade)
end
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
	local id = prompt:GetAttribute("Trader")
	if id then openTrade(id) end
end)
-- Close when the player walks away
task.spawn(function()
	while true do
		task.wait(0.5)
		if trader then
			for _, o in workspace.Map:GetDescendants() do
				if o:IsA("ProximityPrompt") and o:GetAttribute("Trader") == trader then
					if player:DistanceFromCharacter(o.Parent.Position) > 24 then closeTrade() end
					break
				end
			end
		end
	end
end)

-- Daily reward
daily = window(560, 214, GOLD)
daily.Name = "Daily"
label(daily, "ЕЖЕДНЕВНАЯ НАГРАДА", OFF(400, 26), OFF(20, 12), 19, GOLD)
label(daily, "Заходи каждый день: на седьмой ждут алмазы", OFF(440, 18), OFF(20, 38), 12, MUTED)
local dayCards = {}
for i, reward in Config.Daily do
	local c = make("Frame", daily, OFF(70, 88), OFF(17 + (i - 1) * 76, 66), CARD, 11)
	label(c, "День " .. i, UDim2.new(1, 0, 0, 20), OFF(0, 3), 11, MUTED, "Center")
	icon(c, reward.kind == "money" and "coin" or reward.kind, 28, OFF(21, 25))
	label(c, reward.kind == "boost" and reward.amount // 60 .. " мин" or "x" .. reward.amount, UDim2.new(1, 0, 0, 20), OFF(0, 60), 12, WHITE, "Center")
	dayCards[i] = { frame = c, stroke = stroke(c, CARD, 2) }
end
local claim = make("TextButton", daily, OFF(200, 38), UDim2.new(0.5, -100, 0, 165), RGB(58, 146, 86), 12)
shade(claim)
press(claim)
label(claim, "ЗАБРАТЬ", UDim2.fromScale(1, 1), nil, 15, WHITE, "Center")
local dailyShown = false
claim.Activated:Connect(function()
	daily.Visible = false
	ActionEvent:FireServer("daily")
end)
closeButton(daily, function() daily.Visible = false end)

---------------------------------------------------------------- state
local function hintFor(s)
	local tool = Config.Tools[s.tool + 1]
	if s.walls == 0 and not s.build then return "Выбери «Кирпич» в меню слева: начнётся первая стена" end
	if (workspace:GetAttribute("Crates") or 0) > 0 then return "Кран сбросил ящик на площади. Успей забрать первым", true end
	if tool and s.bricks >= tool.price and s.floors > 0 then return "Хватает кирпичей: купи «" .. tool.name .. "»" end
	if s.build then return "Стена растёт сама. Добывай кирпич, чтобы ускорить" end
	if s.floors == 0 then return "Ещё стен до крыши: " .. (4 - s.walls) .. ". Без крыши денег нет" end
	if s.money >= 400 and s.now % 20 < 10 then return "Есть монеты: загляни к барыгам на площади" end
	return "Стен до этажа " .. (s.floors + 1) .. ": " .. (4 - s.walls % 4) .. ""
end

StateEvent.OnClientEvent:Connect(function(s)
	state = s
	local value, urgent = hintFor(s)
	hintText.Text = value
	hintStroke.Color = urgent and GOLD or ORANGE
	bricksText.Text = Config.fmt(s.bricks)
	bricksRate.Text = "+" .. Config.fmt(Config.Drip * s.brickMult) .. "/с"
	moneyText.Text = Config.fmt(s.money)
	moneyRate.Text = "+" .. Config.fmt(s.income) .. "/с"
	goldText.Text = tostring(s.gold)
	diamondText.Text = tostring(s.diamond)

	local rank = Config.rank(s.best)
	local current, following = Config.Ranks[rank], Config.Ranks[rank + 1]
	rankName.Text = current[2]
	rankBonus.Text = "+" .. math.floor((rank - 1) * Config.RankBonus * 100 + 0.5) .. "%"
	rankNext.Text = following and following[2] .. ": " .. s.best .. " из " .. following[1] .. " этажей" or "Высший ранг"
	rankFill.Size = UDim2.fromScale(following and (s.best - current[1]) / (following[1] - current[1]) or 1, 1)
	for id, b in boostCards do
		local time = (s.boosts[id] or 0) - s.now
		b.frame.Visible = time > 0
		b.time.Text = clock(time)
	end
	for i, row in orderRows do
		local q = s.quests[i]
		if q then
			row.text.Text = Config.Quests[q.id].text
			row.count.Text = q.have .. "/" .. q.goal
			row.fill.Size = UDim2.fromScale(q.have / q.goal, 1)
		end
	end
	updateTrade()
	if s.daily and not dailyShown then
		dailyShown = true
		for i, c in dayCards do
			c.stroke.Color = i == s.streak and GOLD or i < s.streak and GREEN or CARD
			c.frame.BackgroundTransparency = i < s.streak and 0.5 or 0
		end
		closeTrade()
		show(daily)
	elseif not s.daily then
		dailyShown = false
		daily.Visible = false
	end

	local build = s.build
	bar.Visible = build and true or false
	if build then
		fill.Size = UDim2.fromScale(build.laid / build.cost, 1)
		barText.Text = "Стена " .. Config.fmt(build.laid) .. " / " .. Config.fmt(build.cost)
	end
	for id, c in cards do
		local info = Config.Walls[id]
		local active = build and build.id == id
		local ready = not build and (not info.needs or s[info.needs] > 0)
		local extra = info.needs == "gold" and " + золото" or info.needs == "diamond" and " + алмаз" or ""
		c.price.Text = active and "Нажми: отменить" or Config.fmt(Config.wallPrice(id, s.walls)) .. extra
		c.badge.Text = "+" .. info.income .. "/с"
		c.button.BackgroundColor3 = active and RGB(104, 70, 44) or CARD
		c.stroke.Color = active and ORANGE or ready and GREEN or CARD
		c.name.TextColor3 = (active or ready) and WHITE or MUTED
	end
	local tool = Config.Tools[s.tool + 1]
	toolCard.button.Visible = tool ~= nil
	if tool then
		toolCard.name.Text = tool.name
		toolCard.price.Text = Config.fmt(tool.price) .. " кирпичей"
		toolCard.badge.Text = "x" .. tool.mult
		toolCard.stroke.Color = s.bricks >= tool.price and GOLD or CARD
	end
end)

---------------------------------------------------------------- bricks fall into place
-- Only for bricks that appear after the house has loaded
local ready = false
task.delay(4, function() ready = true end)
local lastBrickSound = 0
workspace.DescendantAdded:Connect(function(o)
	if o.Name == "Crate" then
		task.delay(0.6, sfx, "crate")
	end
	if not ready or o.Name ~= "Brick" or not o:IsA("BasePart") then return end
	if os.clock() - lastBrickSound > 0.12 and player:DistanceFromCharacter(o.Position) < 60 then
		lastBrickSound = os.clock()
		task.delay(0.12, sfx, "brick")
	end
	local target = o.CFrame
	o.CFrame = target + Vector3.new(0, 5, 0)
	TweenService:Create(o, TweenInfo.new(0.35, Enum.EasingStyle.Bounce), { CFrame = target }):Play()
end)

---------------------------------------------------------------- traders breathe a little
local npcs = {}
task.spawn(function()
	local map = workspace:WaitForChild("Map")
	task.wait(3) -- let the map replicate
	for _, o in map:GetChildren() do
		if o.Name == "Trader" then table.insert(npcs, { model = o, base = o:GetPivot() }) end
	end
	while true do
		task.wait()
		for i, n in npcs do
			local t = os.clock() * 1.6 + i * 2
			n.model:PivotTo(n.base * CFrame.new(0, math.sin(t) * 0.09, 0) * CFrame.Angles(0, math.sin(t * 0.45) * 0.14, 0))
		end
	end
end)
