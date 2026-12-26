--!strict
-- One arrow on the ground: to the first bed, home with loot, or to a robber.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local MapData = require(Shared.MapData)
local Net = require(Shared.Net)
local Path = require(Shared.Path)
local Theme = require(Shared.Theme)
local State = require(script.Parent.StateController)
local Thieves = require(script.Parent.ThiefController)

local Arrow = {}
local me = Players.LocalPlayer
local target: any
local till = 0

local function place(): Vector3?
	if target and os.clock() < till then
		if target.trip then
			local p = Thieves.position(target.trip)
			if p then return p end
		elseif target.player then
			local p = Players:GetPlayerByUserId(target.player)
			if p and p.Character and p:GetAttribute("Carrying") then return p.Character:GetPivot().Position end
		elseif target.yard and me:GetAttribute("Carrying") then
			return Path.spot(target.yard, MapData.Spots.gate)
		end
	end
	target = nil
	-- Beginner: the way to the first bed
	local d = State.data
	if State.ready and #d.thieves == 0 and d.yard > 0 and next(d.album) == nil then
		for _, bed in d.beds do
			if bed.id ~= "" then return nil end
		end
		return Path.spot(d.yard, MapData.Spots.beds[1])
	end
	return nil
end

function Arrow.start()
	local model = Instance.new("Model")
	model.Name = "Arrow"
	for _, side in { -1, 1 } do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Theme.UI.action
		p.Size = Vector3.new(0.45, 0.08, 1.9)
		p.CFrame = CFrame.Angles(0, side * 0.7, 0) * CFrame.new(0, 0, -0.95)
		p.Parent = model
	end
	model.WorldPivot = CFrame.new()
	Net.listen("Arrow", function(t)
		target, till = t, os.clock() + (if t.carry then 90 else 25)
	end)
	RunService.RenderStepped:Connect(function()
		local character = me.Character
		local goal = if character then place() else nil
		if not goal or not character then
			model.Parent = nil
			return
		end
		local from = character:GetPivot().Position
		local flat = (goal - from) * Vector3.new(1, 0, 1)
		if flat.Magnitude < 5 then
			model.Parent = nil
			return
		end
		local ahead = from + flat.Unit * (4 + math.sin(os.clock() * 4) * 0.35)
		-- The parts open towards +Z, so the tip looks along the way with -Z behind it
		model:PivotTo(CFrame.lookAlong(Vector3.new(ahead.X, 0.42, ahead.Z), -flat.Unit))
		model.Parent = workspace
	end)
end
return Arrow
