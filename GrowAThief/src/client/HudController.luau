--!strict
-- Coins, three buttons and the nearest goal. Nothing else.
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Logic = require(Shared.Logic)
local Net = require(Shared.Net)
local Theme = require(Shared.Theme)
local Album = require(script.Parent.AlbumController)
local Seeds = require(script.Parent.SeedsController)
local Shop = require(script.Parent.ShopController)
local Sound = require(script.Parent.SoundController)
local State = require(script.Parent.StateController)
local UI = require(script.Parent.UIController)

local Hud = {}
local U = Theme.UI
local root: Frame

-- Coins fly from a place in the world to the purse
local function fly(from: Vector3, purse: GuiObject)
	local camera = workspace.CurrentCamera
	local p, seen = camera:WorldToScreenPoint(from)
	local k = UI.gui.AbsoluteSize.Y / UI.screen().Y
	local start = if seen then Vector2.new(p.X, p.Y) - UI.gui.AbsolutePosition else UI.gui.AbsoluteSize / 2
	local finish = purse.AbsolutePosition - UI.gui.AbsolutePosition + purse.AbsoluteSize / 2
	for i = 1, 8 do
		local coin = UI.make("Frame", { Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = U.coin, ZIndex = 9,
			Position = UDim2.fromOffset(start.X / k + math.random(-50, 50), start.Y / k + math.random(-36, 36)), Parent = UI.gui })
		UI.round(coin, 8)
		local t = TweenService:Create(coin, TweenInfo.new(0.45 + i * 0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(finish.X / k, finish.Y / k) })
		t.Completed:Once(function() coin:Destroy() end)
		t:Play()
	end
	Sound.coins()
end

function Hud.visible(on: boolean)
	root.Visible = on
end

function Hud.start()
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
	root = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = UI.gui })

	local purse = UI.glass({ Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(196, 66), Parent = root })
	local dot = UI.make("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = U.coin, Parent = purse })
	UI.round(dot, 10)
	local coins = UI.text({ Position = UDim2.fromOffset(44, 7), Size = UDim2.new(1, -52, 0, 32), FontFace = U.title, TextSize = 28, Parent = purse })
	local income = UI.text({ Position = UDim2.fromOffset(44, 39), Size = UDim2.new(1, -52, 0, 18), TextSize = 16, TextColor3 = U.mute, Parent = purse })
	local roll = UI.counter(coins)

	local goal = UI.glass({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(430, 54), Parent = root })
	UI.make("UISizeConstraint", { MaxSize = Vector2.new(430, 54), Parent = goal })
	local goalText = UI.text({ Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 26), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Center, Parent = goal })
	UI.fit(goalText, 13)
	local track = UI.make("Frame", { Position = UDim2.new(0, 14, 1, -14), Size = UDim2.new(1, -28, 0, 4), BackgroundColor3 = U.paper, BackgroundTransparency = 0.85, Parent = goal })
	UI.round(track, 2)
	local fill = UI.make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = U.coin, Parent = track })
	UI.round(fill, 2)

	local bar = UI.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 64), Parent = root })
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, U.gap), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder, Parent = bar })
	local buttons = {}
	for i, item in { { "seeds", function() Seeds.toggle() end }, { "album", function() Album.toggle() end }, { "shop", function() Shop.toggle() end } } :: { { any } } do
		if item[1] == "shop" and not Shop.available() then continue end
		-- One accent on the screen: seeds
		local b = UI.button({ LayoutOrder = i, Text = State.text(item[1]), TextSize = 21, Size = UDim2.fromOffset(148, 56) }, i == 1, item[2])
		if i > 1 then
			b.BackgroundColor3 = U.ink
			b.BackgroundTransparency = U.panelTransparency
		end
		b.Parent = bar
		table.insert(buttons, b)
	end
	local function sizes()
		for _, b in buttons do b.Size = UDim2.fromOffset(148, UI.touch()) end
		-- Leave room for the purse on narrow screens
		local free = UI.screen().X - 440
		goal.Size = UDim2.fromOffset(math.clamp(free, 240, 430), 54)
	end
	UI.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() task.defer(sizes) end)
	sizes()

	-- An open window hides everything but the purse
	UI.onBusy = function(busy)
		goal.Visible = not busy
		bar.Visible = not busy
	end

	local function goalLine(): (string, number)
		local d = State.data
		if #d.thieves == 0 then
			for _, bed in d.beds do
				if bed.id ~= "" then
					local left = bed.done - State.now()
					return State.text("goalGrow", Logic.clock(left)), 0
				end
			end
			return State.text("goalPlant"), 0
		end
		if #d.items == 0 then return State.text("goalWait"), 0 end
		local kind, id, price = Logic.goal(d.coins, d.thieves, #d.beds, d.shelves)
		if not kind then return State.text("goalDone"), 1 end
		local name = if kind == "thief" then State.name(Logic.Thieves[id :: string]) elseif kind == "bed" then State.text("goalBed") else State.text("goalShelf")
		if d.coins >= price then return State.text("goalReady", name), 1 end
		return State.text("goalThief", Logic.fmt(price - d.coins), name), d.coins / price
	end
	local function update()
		if not State.ready then return end
		roll(State.data.coins)
		income.Text = State.text("perSec", Logic.fmt(State.data.income))
		local text, part = goalLine()
		goalText.Text = text
		TweenService:Create(fill, Theme.Motion.pop, { Size = UDim2.fromScale(math.clamp(part, 0, 1), 1) }):Play()
	end
	State.changed(update)
	task.spawn(function()
		while true do
			task.wait(1)
			update()
		end
	end)

	Net.listen("Note", function(key, args, kind)
		local list = {}
		for i, a in args or {} do list[i] = State.arg(a) end
		if key == "eSoon" and args[1].event == "sale" then list[1] = State.text("onSale") end
		UI.note(State.text(key, table.unpack(list)), kind)
		if kind == "bad" then Sound.play("deny") end
	end)
	Net.listen("Fx", function(name, position, who)
		Hud.fx(name, position, who)
		if name == "coins" then fly(position, purse) end
	end)
	-- Announce the blackout when it really starts
	local was = false
	task.spawn(function()
		while true do
			task.wait(1)
			local e = Logic.eventById("blackout")
			local on = Logic.event(e, State.now()) ~= nil
			if on and not was then UI.note(State.text("eNow", State.name(e)), "event") end
			was = on
		end
	end)
end
-- Replaced by LifeController
function Hud.fx(_name: string, _position: Vector3, _who: number?) end
return Hud
