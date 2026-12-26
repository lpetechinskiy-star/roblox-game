--!strict
-- Name and income above the nearest things: 35 studs, eight at most.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Logic = require(Shared.Logic)
local Theme = require(Shared.Theme)
local Tuning = require(Shared.Tuning)
local State = require(script.Parent.StateController)
local Thieves = require(script.Parent.ThiefController)
local UI = require(script.Parent.UIController)

local Labels = {}
local shown: { [Model]: BillboardGui } = {}

local function show(model: Model)
	local id = model:GetAttribute("Label") :: string
	local cfg = Logic.Thieves[id] or Logic.Guards[id] or Logic.Loot[id]
	local anchor = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not cfg or not anchor then return end
	local _, size = model:GetBoundingBox()
	local income = model:GetAttribute("Income") :: number?
	local gui: BillboardGui = UI.make("BillboardGui", { Size = UDim2.fromOffset(170, 40), StudsOffsetWorldSpace = Vector3.new(0, size.Y / 2 + 1.1, 0), LightInfluence = 0, MaxDistance = Tuning.labelDistance + 5, Adornee = anchor, Parent = UI.gui.Parent })
	gui.ResetOnSpawn = false
	local name = UI.text({ Size = UDim2.new(1, 0, 0, 20), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, Text = State.name(cfg), TextTransparency = 1, TextStrokeTransparency = 1, Parent = gui })
	TweenService:Create(name, Theme.Motion.pop, { TextTransparency = 0, TextStrokeTransparency = 0.75 }):Play()
	if income then
		local t = UI.text({ Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 18), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Theme.UI.coin, Text = State.text("perSec", Logic.fmt(income)), Parent = gui })
		t.TextStrokeTransparency = 0.75
	end
	shown[model] = gui
end

function Labels.start()
	task.spawn(function()
		while true do
			task.wait(0.3)
			local character = Players.LocalPlayer.Character
			local near: { { any } } = {}
			if character and not UI.busy() then
				local eye = character:GetPivot().Position
				local function consider(m: Instance)
					if not m:IsA("Model") or not m:IsDescendantOf(workspace) then return end
					local d = (m:GetPivot().Position - eye).Magnitude
					if d <= Tuning.labelDistance then table.insert(near, { m, d }) end
				end
				for _, m in CollectionService:GetTagged("Label") do consider(m) end
				for _, r in Thieves.all() do consider(r.model) end
				table.sort(near, function(a: any, b: any) return a[2] < b[2] end)
			end
			local keep: { [Model]: boolean } = {}
			for i = 1, math.min(#near, Tuning.labelMax) do keep[near[i][1]] = true end
			for m, gui in shown do
				if not keep[m] then
					gui:Destroy()
					shown[m] = nil
				end
			end
			for m in keep do
				if not shown[m] then show(m) end
			end
		end
	end)
end
return Labels
