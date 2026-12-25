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
local INK, PANEL, CARD, MUTED = RGB(22, 25, 40), RGB(34, 39, 60), RGB(50, 57, 84), RGB(160, 168, 196)
local ORANGE, GREEN, GOLD, BLUE, RED = RGB(255, 140, 50), RGB(84, 196, 104), RGB(255, 204, 84), RGB(84, 164, 240), RGB(222, 82, 82)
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

local function press(b)
	local s = Instance.new("UIScale")
	s.Parent = b
	b.Activated:Connect(function()
		s.Scale = 0.93
		TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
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

local function pill(order, icon, color)
	local p = make("Frame", left, UDim2.new(1, 0, 0, 38), nil, INK, 12)
	p.BackgroundTransparency = 0.12
	p.LayoutOrder = order
	stroke(p, color, 1.5).Transparency = 0.35
	if icon then
		label(p, icon, OFF(28, 38), OFF(8, 0), 20, WHITE, "Center")
	else
		brickIcon(p, 26, OFF(8, 6), Config.Walls.brick.color)
	end
	local amount = label(p, "0", OFF(105, 38), OFF(43, 0), 19)
	local rate = label(p, "", OFF(80, 38), UDim2.new(1, -90, 0, 0), 12, color, "Right")
	return amount, rate
end
local bricksText, bricksRate = pill(1, nil, ORANGE)
local moneyText, moneyRate = pill(2, "💰", GREEN)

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
local rareText = label(header, "", UDim2.new(1, -30, 1, 0), nil, 13, WHITE, "Right")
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
	b.Activated:Connect(function() ActionEvent:FireServer(action, arg) end)
	local icon = brickIcon(b, 28, OFF(6, 6), color)
	local c = {
		button = b, icon = icon, stroke = stroke(b, CARD, 1.5),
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
label(reset, "Начать заново", UDim2.fromScale(1, 1), nil, 11, MUTED, "Center")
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
	if kind == "pop" or kind == "lucky" then return pop(value, kind == "lucky") end
	toastId += 1
	local id = toastId
	toastText.Text = value
	toastStroke.Color = kind == "big" and GOLD or BLUE
	toast.Visible = true
	toast.Position = UDim2.new(0.5, 0, 0, 30)
	TweenService:Create(toast, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 52) }):Play()
	task.delay(3.5, function()
		if toastId == id then toast.Visible = false end
	end)
end)

---------------------------------------------------------------- state
local function hintFor(s)
	local tool = Config.Tools[s.tool + 1]
	if s.walls == 0 and not s.build then return "Нажми «Кирпич» в меню слева: начнётся стена" end
	if (workspace:GetAttribute("Crates") or 0) > 0 then return "Кран сбросил ящик! Беги в центр, пока не забрали", true end
	if tool and s.bricks >= tool.price and s.floors > 0 then return "Хватает кирпичей: купи «" .. tool.name .. "»" end
	if s.build then return "Стена растёт сама. Жми КИРПИЧ, чтобы быстрее" end
	if s.floors == 0 then return "Ещё стен до крыши: " .. (4 - s.walls) .. ". Без крыши денег нет" end
	return "Стен до этажа " .. (s.floors + 1) .. ": " .. (4 - s.walls % 4) .. ". Будь выше соседей"
end

StateEvent.OnClientEvent:Connect(function(s)
	state = s
	local value, urgent = hintFor(s)
	hintText.Text = value
	hintStroke.Color = urgent and GOLD or ORANGE
	bricksText.Text = Config.fmt(s.bricks)
	bricksRate.Text = "+" .. Config.fmt(Config.Drip * Config.toolMult(s.tool)) .. "/с"
	moneyText.Text = Config.fmt(s.money)
	moneyRate.Text = "+" .. Config.fmt(s.income) .. "/с"
	rareText.Text = "🟨 " .. s.gold .. "  💎 " .. s.diamond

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
		local extra = info.needs == "gold" and " + 🟨" or info.needs == "diamond" and " + 💎" or ""
		c.price.Text = active and "Нажми: отменить" or Config.fmt(Config.wallPrice(id, s.walls)) .. " 🧱" .. extra
		c.badge.Text = "+" .. info.income .. " 💰"
		c.button.BackgroundColor3 = active and RGB(120, 76, 40) or CARD
		c.stroke.Color = active and ORANGE or ready and GREEN or CARD
		c.name.TextColor3 = (active or ready) and WHITE or MUTED
	end
	local tool = Config.Tools[s.tool + 1]
	toolCard.button.Visible = tool ~= nil
	if tool then
		toolCard.name.Text = tool.name
		toolCard.price.Text = Config.fmt(tool.price) .. " 🧱"
		toolCard.badge.Text = "x" .. tool.mult
		toolCard.stroke.Color = s.bricks >= tool.price and GOLD or CARD
	end
end)

---------------------------------------------------------------- bricks fall into place
-- Only for bricks that appear after the house has loaded
local ready = false
task.delay(4, function() ready = true end)
workspace.DescendantAdded:Connect(function(o)
	if not ready or o.Name ~= "Brick" or not o:IsA("BasePart") then return end
	local target = o.CFrame
	o.CFrame = target + Vector3.new(0, 5, 0)
	TweenService:Create(o, TweenInfo.new(0.35, Enum.EasingStyle.Bounce), { CFrame = target }):Play()
end)
