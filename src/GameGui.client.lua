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
local RGB = Color3.fromRGB
local DARK, GREEN, GREY = RGB(38, 42, 56), RGB(72, 160, 84), RGB(92, 97, 112)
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

local function make(class, parent, size, pos, color, text)
	local o = Instance.new(class)
	o.Size = size
	o.Position = pos or UDim2.new()
	o.BackgroundColor3 = color or DARK
	o.BorderSizePixel = 0
	if text then
		o.Text = text
		o.TextColor3 = Color3.new(1, 1, 1)
		o.Font = Enum.Font.GothamBold
		o.TextSize = 15
	end
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = o
	o.Parent = parent
	return o
end

-- Hint
local hint = make("TextLabel", gui, UDim2.fromOffset(430, 34), UDim2.new(0.5, 0, 0, 6), DARK, "Загрузка...")
hint.AnchorPoint = Vector2.new(0.5, 0)
hint.BackgroundTransparency = 0.15

-- Wallet and shop on the left
local left = make("Frame", gui, UDim2.fromOffset(215, 0), UDim2.new(0, 8, 0.5, 0))
left.AnchorPoint = Vector2.new(0, 0.5)
left.AutomaticSize = Enum.AutomaticSize.Y
left.BackgroundTransparency = 1
local function list(parent)
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 4)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = parent
end
list(left)
local wallet = make("TextLabel", left, UDim2.new(1, 0, 0, 64), nil, DARK, "")
wallet.BackgroundTransparency = 0.15
wallet.LayoutOrder = 1
local toggle = make("TextButton", left, UDim2.new(1, 0, 0, 30), nil, RGB(66, 118, 190), "🔨 Стройка")
toggle.LayoutOrder = 2
local shop = make("Frame", left, UDim2.new(1, 0, 0, 0))
shop.AutomaticSize = Enum.AutomaticSize.Y
shop.BackgroundTransparency = 1
shop.LayoutOrder = 3
shop.Visible = not UserInputService.TouchEnabled
list(shop)
toggle.Activated:Connect(function() shop.Visible = not shop.Visible end)

local order = 0
local function shopButton(action, arg)
	order += 1
	local b = make("TextButton", shop, UDim2.new(1, 0, 0, 32), nil, GREY, "")
	b.LayoutOrder = order
	b.TextSize = 14
	b.Activated:Connect(function() ActionEvent:FireServer(action, arg) end)
	return b
end
local wallButtons = {}
for _, id in Config.WallOrder do
	wallButtons[id] = shopButton("wall", id)
end
local toolButton = shopButton("tool")

-- Reset with confirmation
local resetButton = make("TextButton", shop, UDim2.new(0, 80, 0, 24), nil, RGB(150, 62, 62), "Сброс")
resetButton.LayoutOrder = 100
resetButton.TextSize = 13
local confirm = make("Frame", gui, UDim2.fromOffset(300, 110), UDim2.fromScale(0.5, 0.45))
confirm.AnchorPoint = Vector2.new(0.5, 0.5)
confirm.Visible = false
local question = make("TextLabel", confirm, UDim2.new(1, 0, 0, 60), nil, DARK, "Удалить весь прогресс?\nВернуть будет нельзя")
question.BackgroundTransparency = 1
local yes = make("TextButton", confirm, UDim2.fromOffset(130, 34), UDim2.fromOffset(14, 64), RGB(180, 62, 62), "Удалить")
local no = make("TextButton", confirm, UDim2.fromOffset(130, 34), UDim2.fromOffset(156, 64), GREY, "Отмена")
resetButton.Activated:Connect(function() confirm.Visible = true end)
no.Activated:Connect(function() confirm.Visible = false end)
yes.Activated:Connect(function()
	confirm.Visible = false
	ActionEvent:FireServer("reset")
end)

-- Brick button and wall progress
local brickButton = make("TextButton", gui, UDim2.fromOffset(150, 46), UDim2.new(0.5, 0, 1, -100), RGB(212, 104, 52), "")
brickButton.AnchorPoint = Vector2.new(0.5, 0.5)
brickButton.TextSize = 18
local lastClick = 0
local bar = make("Frame", gui, UDim2.fromOffset(240, 20), UDim2.new(0.5, 0, 1, -140))
bar.AnchorPoint = Vector2.new(0.5, 0.5)
bar.Visible = false
local fill = make("Frame", bar, UDim2.fromScale(0, 1), nil, GREEN)
local barText = make("TextLabel", bar, UDim2.fromScale(1, 1), nil, DARK, "")
barText.BackgroundTransparency = 1
barText.TextSize = 13
local function addBrick()
	if not state or os.clock() - lastClick < Config.ClickCooldown then return end
	lastClick = os.clock()
	ActionEvent:FireServer("brick")
	brickButton.Size = UDim2.fromOffset(138, 42)
	TweenService:Create(brickButton, TweenInfo.new(0.1), { Size = UDim2.fromOffset(150, 46) }):Play()
	local pop = make("TextLabel", gui, UDim2.fromOffset(80, 24), UDim2.new(0.5, math.random(-70, 70), 1, -165), DARK,
		"+" .. Config.fmt(Config.Click * Config.toolMult(state.tool)) .. " 🧱")
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	pop.BackgroundTransparency = 1
	pop.TextStrokeTransparency = 0.3
	local tween = TweenService:Create(pop, TweenInfo.new(0.6), {
		Position = pop.Position - UDim2.fromOffset(0, 60), TextTransparency = 1, TextStrokeTransparency = 1,
	})
	tween.Completed:Connect(function() pop:Destroy() end)
	tween:Play()
end
brickButton.Activated:Connect(addBrick)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.Q then addBrick() end
end)

-- Notifications under the hint
local toast = make("TextLabel", gui, UDim2.fromOffset(380, 30), UDim2.new(0.5, 0, 0, 46), RGB(66, 118, 190), "")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Visible = false
local toastId = 0
NotifyEvent.OnClientEvent:Connect(function(text)
	toastId += 1
	local id = toastId
	toast.Text = text
	toast.Visible = true
	task.delay(3, function()
		if toastId == id then toast.Visible = false end
	end)
end)

local function hintText(s)
	local tool = Config.Tools[s.tool + 1]
	if s.build then
		if s.bricks < 1 then return "Жми «+Кирпич», чтобы стена росла быстрее" end
		return "Стена растёт сама из твоих кирпичей"
	end
	if s.walls == 0 then return "Нажми «Кирпич» слева: начнётся первая стена" end
	if s.floors == 0 then return "Ещё стен до крыши: " .. (4 - s.walls) .. ". Без крыши денег нет" end
	if tool and s.bricks >= tool.price then return "Хватает кирпичей: купи «" .. tool.name .. "»" end
	return "Стен до этажа " .. (s.floors + 1) .. ": " .. (4 - s.walls % 4) .. ". Строй выше соседей"
end

StateEvent.OnClientEvent:Connect(function(s)
	state = s
	local mult = Config.toolMult(s.tool)
	hint.Text = hintText(s)
	wallet.Text = string.format("🧱 %s  (+%s/с)\n💰 %s  (+%s/с)\n🟨 %d   💎 %d",
		Config.fmt(s.bricks), Config.fmt(Config.Drip * mult),
		Config.fmt(s.money), Config.fmt(s.income), s.gold, s.diamond)
	brickButton.Text = "+Кирпич" .. (UserInputService.KeyboardEnabled and " [Q]" or "")
	local build = s.build
	bar.Visible = build and true or false
	if build then
		fill.Size = UDim2.fromScale(build.laid / build.cost, 1)
		barText.Text = "Стена: " .. Config.fmt(build.laid) .. " / " .. Config.fmt(build.cost) .. " 🧱"
	end
	for id, b in wallButtons do
		local info = Config.Walls[id]
		if build and build.id == id then
			b.Text = info.name .. ": отменить"
			b.BackgroundColor3 = RGB(190, 120, 50)
		else
			local extra = info.needs == "gold" and " + 🟨" or info.needs == "diamond" and " + 💎" or ""
			b.Text = info.name .. ": " .. Config.fmt(Config.wallPrice(id, s.walls)) .. " 🧱" .. extra .. "  (+" .. info.income .. " 💰)"
			-- A wall can start without the full price, only rare items are required
			b.BackgroundColor3 = not build and (not info.needs or s[info.needs] > 0) and GREEN or GREY
		end
	end
	local tool = Config.Tools[s.tool + 1]
	toolButton.Visible = tool ~= nil
	if tool then
		toolButton.Text = tool.name .. " x" .. tool.mult .. ": " .. Config.fmt(tool.price) .. " 🧱"
		toolButton.BackgroundColor3 = s.bricks >= tool.price and GREEN or GREY
	end
end)
