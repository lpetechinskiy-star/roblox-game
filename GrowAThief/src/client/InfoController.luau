--!strict
-- Tap on a thief, a shelf item, a bed or a guard: a small panel with facts and Sell / Upgrade.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Logic = require(Shared.Logic)
local Net = require(Shared.Net)
local Theme = require(Shared.Theme)
local Tuning = require(Shared.Tuning)
local Seeds = require(script.Parent.SeedsController)
local State = require(script.Parent.StateController)
local UI = require(script.Parent.UIController)

local Info = {}
local U = Theme.UI
local me = Players.LocalPlayer
local panel: any
local body: Frame
local live: { (() -> ()) } = {}

local function open(title: string)
	UI.clear(body)
	live = {}
	panel.open()
	panel.title.Text = title
	panel.title.TextSize = 22
end
local function picture(kind: any, model: string, mut: string?)
	local f = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 150), LayoutOrder = 1, Parent = body })
	UI.picture({ Size = UDim2.fromScale(1, 1), Parent = f }, kind, model, mut)
end
local function line(value: string | (() -> string), color: Color3?)
	local t = UI.text({ Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 2 + #body:GetChildren(), TextSize = 18, TextColor3 = color or U.paper, Parent = body })
	UI.fit(t, 12)
	if type(value) == "string" then
		t.Text = value
	else
		t.Text = value()
		table.insert(live, function() t.Text = value() end)
	end
end
local function button(text: string, accent: boolean, fn: () -> ())
	UI.button({ Size = UDim2.new(1, 0, 0, UI.touch()), LayoutOrder = 2 + #body:GetChildren(), Text = text, TextSize = 18 }, accent, fn).Parent = body
end
local function rarity(cfg: any)
	local r = (Config.Rarity :: any)[cfg.rarity]
	line(State.name(r), r.color)
end
local function speech(cfg: any)
	line("“" .. State.name(cfg.say) .. "”", U.mute)
end

local function thief(id: string, mut: string, owner: number, uid: string)
	local cfg = Logic.Thieves[id]
	open(State.name(cfg))
	picture("character", cfg.model, mut)
	rarity(cfg)
	if mut ~= "normal" then
		local m = Logic.Mutations[mut]
		line(State.name(m) .. " ×" .. m.income, U.coin)
	end
	speech(cfg)
	line(Seeds.trait(cfg))
	local mine: any
	for _, t in State.data.thieves do
		if t.uid == uid then mine = t end
	end
	if owner ~= me.UserId or not mine then return end
	line(function() return State.text(Logic.age(mine.at, State.now()).id) end)
	local neighbours = {}
	for _, p in Players:GetPlayers() do
		if p ~= me then table.insert(neighbours, p) end
	end
	line(State.text(if #neighbours > 0 then "sendTo" else "nobody"), U.mute)
	for _, p in neighbours do
		button(p.DisplayName, false, function()
			Net.ask("Raid", uid, p.UserId)
			panel.close()
		end)
	end
	button(State.text("sell", Logic.fmt(Logic.thiefSell(mine))), false, function()
		Net.ask("SellThief", uid)
		panel.close()
	end)
end
Info.thief = thief

local function item(owner: number, uid: string, model: Model)
	local id = model:GetAttribute("Label") :: string
	local cfg = Logic.Loot[id]
	if not cfg then return end
	local mine: any
	for _, i in State.data.items do
		if i.uid == uid then mine = i end
	end
	open(State.name(cfg))
	picture("prop", id, if mine then mine.mut else nil)
	line(State.text("perSec", Logic.fmt((model:GetAttribute("Income") :: number?) or cfg.income)), U.coin)
	if owner == me.UserId and mine then
		button(State.text("sell", Logic.fmt(Logic.sellPrice(mine))), false, function()
			Net.ask("SellItem", uid)
			panel.close()
		end)
	end
end

local function upgrade(kind: string, price: number?)
	if not price then return end
	button(State.text(if kind == "bed" then "goalBed" else "goalShelf") .. "  " .. Logic.fmt(price), State.data.coins >= price, function()
		Net.ask("BuySpot", kind)
		panel.close()
	end)
end

local function show(hit: Instance)
	local kind, owner, id = hit:GetAttribute("Kind"), hit:GetAttribute("Owner") :: number, hit:GetAttribute("Id") :: string
	local model = hit.Parent :: Model
	local mine = owner == me.UserId
	if kind == "item" then
		item(owner, id, model)
	elseif kind == "thief" then
		local mut = "normal"
		for _, t in State.data.thieves do
			if t.uid == id then mut = t.mut end
		end
		thief(model:GetAttribute("Label") :: string, (hit:GetAttribute("Mut") :: string?) or mut, owner, id)
	elseif kind == "guard" then
		local cfg = Logic.Guards[model:GetAttribute("Label") :: string]
		open(State.name(cfg))
		picture("character", cfg.model)
		rarity(cfg)
		speech(cfg)
		line(Seeds.trait(cfg))
		if cfg.power > 0 then line(State.text("power", tostring(cfg.power), tostring(cfg.range))) end
		if mine then
			button(State.text("sell", Logic.fmt(math.floor(cfg.price * Tuning.sellShare))), false, function()
				Net.ask("SellGuard", tonumber(id))
				panel.close()
			end)
		end
	elseif kind == "bed" and mine then
		local bed = State.data.beds[tonumber(id) :: number]
		if not bed then return end
		open(State.text("oBed"))
		if bed.id ~= "" then
			picture("prop", "Sprout")
			line(State.name(Logic.Thieves[bed.id]))
			line(function() return State.text("growing", Logic.clock(bed.done - State.now())) end, U.coin)
			upgrade("bed", Logic.bedPrice(#State.data.beds + 1))
		else
			line(State.text("empty"), U.mute)
			button(State.text("pPlant"), true, function() Seeds.open("thieves") end)
			upgrade("bed", Logic.bedPrice(#State.data.beds + 1))
		end
	elseif kind == "shelf" and mine then
		local price = Logic.shelfPrice(State.data.shelves + 1)
		if not price then return end
		open(State.text("oShelf"))
		line(State.text("empty"), U.mute)
		upgrade("shelf", price)
	end
end

local function tap(at: Vector2)
	if not State.ready then return end
	local camera = workspace.CurrentCamera
	local ray = camera:ViewportPointToRay(at.X, at.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = CollectionService:GetTagged("Hit")
	local result = workspace:Raycast(ray.Origin, ray.Direction * 140, params)
	if result then show(result.Instance) elseif panel.isOpen then panel.close() end
end

function Info.start()
	panel = UI.panel(370, 640, "right")
	body = UI.make("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = U.mute, Parent = panel.body })
	UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
	UserInputService.TouchTapInWorld:Connect(function(position, processed)
		if not processed then tap(position) end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then tap(UserInputService:GetMouseLocation()) end
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			if panel.isOpen then
				for _, fn in live do fn() end
			end
		end
	end)
end
return Info
