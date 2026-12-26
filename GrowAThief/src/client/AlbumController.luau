--!strict
-- Album: one page per rarity, silhouettes for those not met yet, four mutation dots.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Logic = require(Shared.Logic)
local Theme = require(Shared.Theme)
local State = require(script.Parent.StateController)
local UI = require(script.Parent.UIController)

local Album = {}
local U = Theme.UI
local ORDER = { "Common", "Rare", "Epic", "Legend", "Secret" }
local DOTS = { normal = U.paper, gold = U.coin, ghost = Color3.fromHex("9FB4C4"), rainbow = Color3.fromHex("A77F9E") }
local panel: any
local list: ScrollingFrame
local tabs: { [string]: TextButton } = {}
local page = "Common"
local drawn = ""

local function fill()
	if not panel.isOpen then return end
	local album = State.data.album
	local _, pages = Logic.pages(album)
	local p = pages[page]
	panel.title.Text = State.text("album") .. "  " .. State.text("page", tostring(p.have), tostring(p.all)) .. "  " .. State.text("pageBonus")
	-- Rebuild only when something new was found
	local key = page
	for id, row in album do key ..= id .. #row end
	if key == drawn then return end
	drawn = key
	UI.clear(list)
	for name, b in tabs do UI.select(b, name == page) end
	local order = 0
	for _, group in { Config.Thieves :: any, Config.Guards :: any } do
		for _, cfg in group do
			if cfg.rarity ~= page then continue end
			order += 1
			local row = album[cfg.id]
			local f = UI.make("Frame", { BackgroundColor3 = U.paper, BackgroundTransparency = if row then 0.93 else 0.97, LayoutOrder = order, Parent = list })
			UI.round(f)
			UI.picture({ Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -72), Parent = f }, "character", cfg.model, nil, not row)
			local name = UI.text({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -32), Size = UDim2.new(1, -16, 0, 26), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center,
				Text = if row then State.name(cfg) else State.text("unknown"), TextColor3 = if row then U.paper else U.mute, Parent = f })
			UI.fit(name, 11)
			if cfg.power then continue end
			for i, m in Config.Mutations do
				local got = row ~= nil and table.find(row, m.id) ~= nil
				local dot = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, (i - 2.5) * 20, 1, -12), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = DOTS[m.id], BackgroundTransparency = if got then 0 else 0.85, Parent = f })
				UI.round(dot, 5)
			end
		end
	end
end

function Album.toggle()
	if panel.isOpen then
		panel.close()
		return
	end
	if not State.ready then return end
	drawn = ""
	panel.open()
	fill()
end
function Album.start()
	panel = UI.panel(940, 720, "center")
	local row = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50), Parent = panel.body })
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	for i, name in ORDER do
		local b = UI.button({ LayoutOrder = i, Size = UDim2.new(0.2, -8, 1, 0), TextSize = 17, Text = State.name((Config.Rarity :: any)[name]) }, true, function()
			page = name
			fill()
		end)
		UI.fit(b, 11)
		b.Parent = row
		tabs[name] = b
	end
	local holder = UI.make("Frame", { BackgroundTransparency = 1, Parent = panel.body })
	list = UI.scroll(holder, UDim2.new(0.25, -9, 0, 224))
	panel.resize = function()
		local h = math.min(UI.touch(), 78)
		row.Size = UDim2.new(1, 0, 0, h)
		holder.Position = UDim2.fromOffset(0, h + U.gap)
		holder.Size = UDim2.new(1, 0, 1, -h - U.gap)
	end
	State.changed(fill)
end
return Album
