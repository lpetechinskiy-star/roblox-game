--!strict
-- One wooden board at the plaza: richest yards and rarest thieves.
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Logic = require(Shared.Logic)
local MapData = require(Shared.MapData)
local Theme = require(Shared.Theme)
local Tuning = require(Shared.Tuning)
local Data = require(script.Parent.DataService)

local BoardService = {}
local ROWS = 8
local stores: { OrderedDataStore } = {}
local names: { [number]: string } = {}

local function rarest(s: any): number
	local best = 0
	for _, t in s.d.thieves do
		best = math.max(best, Logic.Thieves[t.id].index * 10 + Logic.Mutations[t.mut].index)
	end
	return best
end
function BoardService.save(s: any)
	if #stores < 2 then return end
	local values = { math.floor(math.min(Data.income(s), 2 ^ 52)), rarest(s) }
	for i, store in stores do
		local value = values[i]
		if value <= 0 then continue end
		task.spawn(pcall, function() store:SetAsync(tostring(s.player.UserId), value) end)
	end
end

local function nameOf(id: number): string
	if not names[id] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, id)
		if not ok then return "…" end
		names[id] = name
	end
	return names[id]
end

function BoardService.start()
	pcall(function()
		stores = { DataStoreService:GetOrderedDataStore("Income_1"), DataStoreService:GetOrderedDataStore("Rarest_1") }
	end)
	local base = CFrame.new(MapData.Doors.seedShop + Vector3.new(-13.5, 0, -2)) * CFrame.Angles(0, math.rad(20), 0)
	local model = Instance.new("Model")
	model.Name = "Board"
	local function plank(size: Vector3, offset: Vector3, color: string): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.Material = Enum.Material.WoodPlanks
		p.Color = Color3.fromHex(color)
		p.Size = size
		p.CFrame = base * CFrame.new(offset)
		p.Parent = model
		return p
	end
	local face = plank(Vector3.new(9, 5.4, 0.35), Vector3.new(0, 4.4, 0), "6B4A30")
	plank(Vector3.new(0.5, 7.4, 0.5), Vector3.new(-4.6, 3.7, -0.1), "4A3322")
	plank(Vector3.new(0.5, 7.4, 0.5), Vector3.new(4.6, 3.7, -0.1), "4A3322")
	plank(Vector3.new(10.4, 0.35, 1.4), Vector3.new(0, 7.4, 0), "4A3322")
	model.Parent = workspace
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 1
	gui.Parent = face
	local function text(x: number, y: number, w: number, size: number, right: boolean?): TextLabel
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(x, y)
		t.Size = UDim2.fromScale(w, 0.09)
		t.FontFace = Theme.UI.body
		t.TextColor3 = Theme.UI.paper
		t.TextSize = size
		t.TextTruncate = Enum.TextTruncate.AtEnd
		t.TextXAlignment = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		t.Text = ""
		t.Parent = gui
		return t
	end
	local columns = {}
	for c, key in { "board", "boardRare" } do
		local x = 0.04 + (c - 1) * 0.48
		local title = text(x, 0.05, 0.44, 22)
		title.TextColor3 = Theme.UI.coin
		title:SetAttribute("Text", key)
		CollectionService:AddTag(title, "Text")
		local rows = {}
		for i = 1, ROWS do
			rows[i] = { text(x, 0.08 + i * 0.1, 0.24, 18), text(x + 0.24, 0.08 + i * 0.1, 0.2, if c == 1 then 18 else 13, true) }
		end
		columns[c] = rows
	end
	task.spawn(function()
		while true do
			for _, s in Data.all() do
				if s.ready then BoardService.save(s) end
			end
			for c, store in stores do
				local ok, page = pcall(function() return store:GetSortedAsync(false, ROWS):GetCurrentPage() end)
				if not ok then continue end
				for i = 1, ROWS do
					local entry, row = page[i], columns[c][i]
					row[1].Text = if entry then nameOf(tonumber(entry.key) or 0) else ""
					if c == 1 then
						row[2].Text = if entry then Logic.fmt(entry.value) else ""
					else
						local t = if entry then (Config.Thieves :: any)[entry.value // 10] else nil
						row[2]:SetAttribute("Name", if t then t.id else nil)
						CollectionService:AddTag(row[2], "Text")
					end
				end
			end
			task.wait(Tuning.boardEvery)
		end
	end)
end
return BoardService
