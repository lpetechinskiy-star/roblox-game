--!strict
-- Small life: trees, leaves, idle characters, soil, dust, rainbow, camera.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require(Shared.Theme)
local Tuning = require(Shared.Tuning)
local Hud = require(script.Parent.HudController)
local Sound = require(script.Parent.SoundController)

local Life = {}
local me = Players.LocalPlayer
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function burst(position: Vector3, color: string, count: number, speed: number)
	local at = Instance.new("Attachment")
	at.WorldPosition = position
	at.Parent = workspace.Terrain
	local p = Instance.new("ParticleEmitter")
	p.Texture = SMOKE
	p.Color = ColorSequence.new(Color3.fromHex(color))
	p.Size = NumberSequence.new(0.5, 1.4)
	p.Transparency = NumberSequence.new(0.45, 1)
	p.Lifetime = NumberRange.new(0.5, 0.9)
	p.Speed = NumberRange.new(speed * 0.5, speed)
	p.SpreadAngle = Vector2.new(50, 50)
	p.Acceleration = Vector3.new(0, -14, 0)
	p.Enabled = false
	p.Parent = at
	p:Emit(math.min(count, 20))
	task.delay(1.5, function() at:Destroy() end)
end
local shake = 0
function Life.fx(name: string, position: Vector3, who: number?)
	if name == "plant" then
		burst(position + Vector3.yAxis, "5A4029", 12, 7)
		Sound.play("plant", position)
	elseif name == "hatch" then
		burst(position + Vector3.yAxis, "5A4029", 20, 12)
	elseif name == "slap" then
		burst(position + Vector3.yAxis * 3, "D8CDB8", 8, 6)
		Sound.play("slap", position)
		if who == me.UserId then shake = 0.25 end
	elseif name == "swing" then
		Sound.play("slap", position, 1.4)
	elseif name == "drop" then
		burst(position, "A3988A", 10, 5)
		Sound.play("drop", position)
	elseif name == "loot" then
		Sound.play("coin", position, 1.2)
	end
end

type Swaying = { model: Model, base: CFrame }
local trees: { Swaying } = {}
local leaves: { ParticleEmitter } = {}
local function chooseTrees()
	local map = workspace:FindFirstChild("Map")
	if not map then return end
	local eye = workspace.CurrentCamera.CFrame.Position
	local list: { { any } } = {}
	for _, m in map:GetChildren() do
		if m:IsA("Model") and string.sub(m.Name, 1, 5) == "Tree_" then
			local base = (m:GetAttribute("Base") :: CFrame?) or m:GetPivot()
			table.insert(list, { m, (base.Position - eye).Magnitude, base })
		end
	end
	table.sort(list, function(a: any, b: any) return a[2] < b[2] end)
	local keep: { [Model]: boolean } = {}
	local new: { Swaying } = {}
	for i = 1, math.min(#list, Tuning.swayTrees) do
		local m = list[i][1] :: Model
		m:SetAttribute("Base", list[i][3])
		keep[m] = true
		table.insert(new, { model = m, base = list[i][3] })
	end
	for _, t in trees do
		if not keep[t.model] and t.model.Parent then t.model:PivotTo(t.base) end
	end
	trees = new
	-- Leaves fall from the three nearest round trees
	for _, p in leaves do p:Destroy() end
	leaves = {}
	for _, t in trees do
		local part = t.model:FindFirstChildWhichIsA("BasePart")
		if #leaves < 3 and t.model.Name ~= "Tree_Tall" and part then
			local p = Instance.new("ParticleEmitter")
			p.Texture = SMOKE
			p.Color = ColorSequence.new(Color3.fromHex(if t.model.Name == "Tree_Blossom" then "C79AA2" else "76803F"))
			p.Size = NumberSequence.new(0.14)
			p.Transparency = NumberSequence.new(0.1)
			p.Lifetime = NumberRange.new(4, 6)
			p.Rate = 0.7
			p.Speed = NumberRange.new(0.2, 0.6)
			p.Acceleration = Vector3.new(0.3, -1.1, 0.1)
			p.RotSpeed = NumberRange.new(-60, 60)
			p.Parent = part
			table.insert(leaves, p)
		end
	end
end

function Life.start()
	Hud.fx = Life.fx
	-- Warm dust in the sun around the camera
	local air = Instance.new("Part")
	air.Anchored = true
	air.CanCollide = false
	air.CanQuery = false
	air.CanTouch = false
	air.Transparency = 1
	air.Size = Vector3.new(40, 12, 40)
	air.Parent = workspace
	local motes = Instance.new("ParticleEmitter")
	motes.Texture = SMOKE
	motes.Color = ColorSequence.new(Color3.fromHex("FFE9C8"))
	motes.Size = NumberSequence.new(0.06)
	motes.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 1) })
	motes.Lifetime = NumberRange.new(4, 6)
	motes.Rate = 3
	motes.Speed = NumberRange.new(0.1, 0.4)
	motes.Parent = air

	task.spawn(function()
		while true do
			chooseTrees()
			task.wait(2)
		end
	end)
	-- Idle characters and sprouts keep their first pivot
	local idle: { [Model]: CFrame } = {}
	for _, tag in { "Idle", "Sprout" } do
		local function add(m: Instance)
			if m:IsA("Model") then idle[m] = m:GetPivot() end
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(add)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(m) idle[m :: Model] = nil end)
		for _, m in CollectionService:GetTagged(tag) do add(m) end
	end
	-- Slightly wider view while carrying loot
	me:GetAttributeChangedSignal("Carrying"):Connect(function()
		TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.5, Enum.EasingStyle.Sine), { FieldOfView = if me:GetAttribute("Carrying") then 76 else 70 }):Play()
	end)

	local frame = 0
	RunService.RenderStepped:Connect(function(dt)
		frame += 1
		local t = os.clock()
		local camera = workspace.CurrentCamera
		local eye = camera.CFrame.Position
		air.Position = eye + camera.CFrame.LookVector * 18
		-- Half of the trees in each frame
		for i, tree in trees do
			if (i + frame) % 2 == 0 and tree.model.Parent then
				local k = tree.base.Position.X * 0.13 + tree.base.Position.Z * 0.07
				tree.model:PivotTo(tree.base * CFrame.Angles(math.sin(t * 0.9 + k) * 0.012, 0, math.sin(t * 0.7 + k * 2) * 0.014))
			end
		end
		for m, base in idle do
			if (base.Position - eye).Magnitude < Tuning.nearAnim then
				local w = math.sin(t * Theme.Motion.idleRate + base.Position.X)
				m:PivotTo(base * CFrame.new(0, math.abs(w) * Theme.Motion.idleBob, 0) * CFrame.Angles(0, 0, w * 0.03))
			end
		end
		if frame % 4 == 0 then
			local color = Color3.fromHSV(t * 0.04 % 1, 0.38, 0.92)
			for _, p in CollectionService:GetTagged("Rainbow") do
				if p:IsA("BasePart") then p.Color = color end
			end
		end
		if shake > 0 then
			shake = math.max(0, shake - dt)
			camera.CFrame *= CFrame.Angles((math.random() - 0.5) * 0.03 * shake / 0.25, (math.random() - 0.5) * 0.03 * shake / 0.25, 0)
		end
	end)
end
return Life
