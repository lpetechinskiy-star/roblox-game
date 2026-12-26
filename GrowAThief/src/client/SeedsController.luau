--!strict
-- Seeds and guards for sale.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Logic = require(Shared.Logic)
local Net = require(Shared.Net)
local Theme = require(Shared.Theme)
local State = require(script.Parent.StateController)
local UI = require(script.Parent.UIController)

local Seeds = {}
local U = Theme.UI
local panel: any
local list: ScrollingFrame
local tab = "thieves"
local cards: { { price: number, button: TextButton, frame: Frame } } = {}
local shownSale: string?
local tabs: { [string]: TextButton } = {}

function Seeds.trait(cfg: any): string
	if cfg.power then
		if cfg.seesInvisible then return State.text("tSees") end
		return State.text(if cfg.where == "city" then "patrols" elseif cfg.speed > 0 then "chases" else "stands")
	end
	if cfg.ignoresGuards then return State.text("tIgnore") end
	if cfg.stunsGuards then return State.text("tStun") end
	if cfg.invisible then return State.text("tInvisible") end
	if cfg.speed >= 28 then return State.text("tFast") end
	if cfg.carry > 1 then return State.text("tCarry", tostring(cfg.carry)) end
	return State.text("robs", State.name(Logic.building(cfg.tier)))
end

local function sale(): (string?, number)
	local e = Logic.eventById("sale")
	local now = State.now()
	local start = Logic.event(e, now)
	if start then return Logic.saleThief(start, e.every), start + e.lasts - now end
	return nil, 0
end

local function refresh()
	if not panel.isOpen then return end
	for _, c in cards do
		local short = c.price - State.data.coins
		UI.enable(c.button, short <= 0)
		c.button.Text = if short <= 0 then Logic.fmt(c.price) else State.text("missing", Logic.fmt(short))
		c.frame.BackgroundTransparency = if short <= 0 then 0.93 else 0.97
	end
end

local function card(cfg: any, order: number)
	local f: Frame = UI.make("Frame", { BackgroundColor3 = U.paper, BackgroundTransparency = 0.93, LayoutOrder = order, Parent = list })
	UI.round(f)
	UI.picture({ Position = UDim2.fromOffset(6, 6), Size = UDim2.new(0, 112, 1, -12), Parent = f }, "character", cfg.model)
	local name = UI.text({ Position = UDim2.fromOffset(124, 10), Size = UDim2.new(1, -134, 0, 26), TextSize = 21, Text = State.name(cfg), Parent = f })
	UI.fit(name, 13)
	local rarity = (Config.Rarity :: any)[cfg.rarity]
	local small = State.name(rarity)
	UI.text({ Position = UDim2.fromOffset(124, 37), Size = UDim2.new(0.4, 0, 0, 20), TextSize = 16, Text = small, TextColor3 = rarity.color, Parent = f })
	local fact = if cfg.grow then State.text("grow", Logic.clock(cfg.grow)) else State.text("power", tostring(cfg.power), tostring(cfg.range))
	local facts = UI.text({ Position = UDim2.fromOffset(124, 58), Size = UDim2.new(1, -134, 0, 18), TextSize = 16, TextColor3 = U.mute, Text = fact, Parent = f })
	UI.fit(facts, 11)
	local trait = UI.text({ Position = UDim2.fromOffset(124, 77), Size = UDim2.new(1, -134, 0, 18), TextSize = 16, TextColor3 = U.mute, Text = Seeds.trait(cfg), Parent = f })
	UI.fit(trait, 11)
	local b = UI.button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.new(1, -132, 0, math.min(UI.touch(), 78)), TextSize = 19 }, true, function()
		if State.data.coins < cfg.price then return UI.note(State.text("noCoins"), "bad") end
		Net.ask(if cfg.power then "BuyGuard" else "BuySeed", cfg.id)
		-- The first seed is planted: let the player watch it
		if not cfg.power and #State.data.thieves == 0 then panel.close() end
	end)
	b.Parent = f
	table.insert(cards, { price = cfg.price, button = b, frame = f })
end

local function fill()
	UI.clear(list)
	cards = {}
	local rare, left = sale()
	shownSale = rare
	panel.title.Text = if rare and tab == "thieves" then State.text("onSale") .. "  " .. Logic.clock(left) else State.text("seeds")
	if rare and tab == "thieves" then card(Logic.Thieves[rare], 0) end
	for i, cfg in (if tab == "thieves" then Config.Thieves else Config.Guards) :: any do
		if cfg.inShop then card(cfg, i) end
	end
	for name, b in tabs do UI.select(b, name == tab) end
	list.CanvasPosition = Vector2.zero
	refresh()
end

function Seeds.open(which: string?)
	if not State.ready then return end
	tab = which or tab
	panel.open()
	fill()
end
function Seeds.toggle()
	if panel.isOpen then panel.close() else Seeds.open() end
end

function Seeds.start()
	panel = UI.panel(900, 760, "center")
	local row = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), Parent = panel.body })
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, U.gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	for i, name in { "thieves", "guards" } do
		local b = UI.button({ Size = UDim2.fromOffset(170, 50), LayoutOrder = i, Text = State.text(name) }, true, function()
			tab = name
			fill()
		end)
		b.Parent = row
		tabs[name] = b
	end
	local holder = UI.make("Frame", { BackgroundTransparency = 1, Parent = panel.body })
	list = UI.scroll(holder, UDim2.new(0.5, -6, 0, 184))
	panel.resize = function()
		local h = math.min(UI.touch(), 78)
		for _, b in tabs do b.Size = UDim2.fromOffset(170, h) end
		row.Size = UDim2.new(1, 0, 0, h)
		holder.Position = UDim2.fromOffset(0, h + U.gap)
		holder.Size = UDim2.new(1, 0, 1, -h - U.gap)
		local grid = list:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout
		grid.CellSize = UDim2.new(0.5, -6, 0, 104 + h + 8)
	end
	State.changed(refresh)
	task.spawn(function()
		while true do
			task.wait(1)
			if not panel.isOpen then continue end
			local rare, left = sale()
			if rare ~= shownSale then
				fill()
			elseif rare and tab == "thieves" then
				panel.title.Text = State.text("onSale") .. "  " .. Logic.clock(left)
			end
		end
	end)
end
return Seeds
