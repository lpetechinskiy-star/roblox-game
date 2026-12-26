--!strict
-- Draws running thieves. Position is a function of server time; nothing is sent per frame.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Logic = require(Shared.Logic)
local Look = require(Shared.Look)
local Net = require(Shared.Net)
local Path = require(Shared.Path)
local Spawner = require(Shared.Spawner)
local Theme = require(Shared.Theme)
local Tuning = require(Shared.Tuning)
local Sound = require(script.Parent.SoundController)

local Thieves = {}
local M = Theme.Motion
type Runner = {
	trip: any, path: any, model: Model, body: BasePart, size: Vector3, pivot: CFrame, height: number, yaw: number, phase: number, loot: { Model }, shown: boolean,
	dust: ParticleEmitter, pop: number, faded: boolean, stepAt: number, position: Vector3,
}
local runners: { [string]: Runner } = {}
local folder = Instance.new("Folder")
folder.Name = "Thieves"

function Thieves.all(): { [string]: Runner }
	return runners
end
function Thieves.position(uid: string): Vector3?
	local r = runners[uid]
	return if r then r.position else nil
end

local function dropLoot(r: Runner)
	for _, m in r.loot do m:Destroy() end
	r.loot = {}
end
local function remove(uid: string)
	local r = runners[uid]
	if not r then return end
	runners[uid] = nil
	dropLoot(r)
	r.model:Destroy()
end

local function add(trip: any)
	local old = runners[trip.uid]
	local path = Path.new(trip.points)
	if old and old.trip.id == trip.id and old.trip.scale == trip.scale then
		old.trip, old.path = trip, path
		if not trip.loot then dropLoot(old) end
		return
	end
	remove(trip.uid)
	local model = Spawner.character(Logic.Thieves[trip.id].model, CFrame.new(trip.points[1]), trip.scale, folder)
	Look.mutate(model, trip.mut)
	local _, size = model:GetBoundingBox()
	Look.hit(model, "thief", trip.owner, trip.uid)
	local hit = model:FindFirstChild("Hit") :: Instance
	hit:SetAttribute("Mut", trip.mut)
	model:SetAttribute("Label", trip.id)
	local body = model.PrimaryPart :: BasePart
	local foot = Instance.new("Attachment")
	foot.Position = Vector3.new(0, -body.Size.Y / 2, 0)
	foot.Parent = body
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromHex("A3988A"))
	dust.Transparency = NumberSequence.new(0.75, 1)
	dust.Size = NumberSequence.new(0.4, 1.3)
	dust.Lifetime = NumberRange.new(0.4, 0.8)
	dust.Speed = NumberRange.new(0.5, 1.5)
	dust.Rate = 7
	dust.Enabled = false
	dust.Parent = foot
	runners[trip.uid] = {
		trip = trip, path = path, model = model, body = body, size = body.Size, pivot = body.PivotOffset, height = size.Y, yaw = 0, phase = math.random() * 6, loot = {}, shown = true,
		dust = dust, pop = 0, faded = false, stepAt = 0, position = trip.points[1],
	}
end

local function carry(r: Runner)
	local trip = r.trip
	for i, id in trip.loot do
		local m = Spawner.prop(id, r.model:GetPivot(), 0.55, folder)
		Look.mutate(m, trip.lootMut or "normal")
		r.loot[i] = m
	end
end
local function fade(r: Runner, on: boolean)
	if r.faded == on then return end
	r.faded = on
	r.body.LocalTransparencyModifier = if on then 0.8 else 0
	for _, m in r.loot do
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then p.LocalTransparencyModifier = if on then 0.8 else 0 end
		end
	end
end

local function draw(r: Runner, now: number, dt: number, eye: Vector3)
	local trip = r.trip
	local f, dir, done = Logic.legsAt(trip.legs, now)
	-- Inside a building nobody is visible
	local inside = not trip.target and f >= 1 and dir == 0
	if inside or done then
		if r.shown then
			r.model.Parent = nil
			for _, m in r.loot do m.Parent = nil end
			r.shown, r.pop = false, 0
		end
		return
	end
	if not r.shown then
		r.model.Parent = folder
		for _, m in r.loot do m.Parent = folder end
		r.shown = true
	end
	if trip.loot and #r.loot == 0 and now >= trip.lootAt then carry(r) end
	fade(r, now < trip.ghostTill and now >= trip.lootAt)

	local p, along = Path.at(r.path, f)
	r.position = p
	if dir ~= 0 then
		local d = along * dir
		local want = math.atan2(d.X, d.Z)
		local diff = (want - r.yaw + math.pi) % (math.pi * 2) - math.pi
		r.yaw += diff * math.min(1, dt * 8)
	end
	local near = (p - eye).Magnitude < Tuning.nearAnim
	r.dust.Enabled = near and dir ~= 0
	local up, sway, squash = 0, 0, 0
	r.pop = math.min(1, r.pop + dt / M.pop.Time)
	if near then
		local rate = if dir == 0 then M.idleRate else M.runRate
		local wave = math.sin(now * rate + r.phase)
		up = math.abs(wave) * (if dir == 0 then M.idleBob else M.runBob)
		sway = if dir == 0 then 0 else math.sin(now * rate + r.phase) * M.runSway
		squash = (math.abs(wave) - 0.5) * (if dir == 0 then 0.02 else 0.07)
		if dir ~= 0 and now - r.stepAt > math.pi / rate then
			r.stepAt = now
			Sound.play("step", p)
		end
	end
	local base = CFrame.new(p) * CFrame.Angles(0, r.yaw, 0)
	local k = 0.6 + 0.4 * r.pop
	local stretch = Vector3.new(1 - squash / 2, 1 + squash, 1 - squash / 2) * k
	r.body.Size = r.size * stretch
	r.body.PivotOffset = CFrame.new(r.pivot.Position * stretch) * r.pivot.Rotation -- feet stay on the ground
	r.model:PivotTo(base * CFrame.new(0, up, 0) * CFrame.Angles(0, 0, sway))
	for i, m in r.loot do
		m:PivotTo(base * CFrame.new(0, r.height + 0.1 + up * 1.2 + (i - 1) * 1.7, 0) * CFrame.Angles(0, 0, -sway * 0.6))
	end
end

function Thieves.start()
	folder.Parent = workspace
	Net.listen("Trip", add)
	Net.listen("TripEnd", remove)
	RunService.RenderStepped:Connect(function(dt)
		local now = workspace:GetServerTimeNow()
		local character = Players.LocalPlayer.Character
		local eye = if character then character:GetPivot().Position else workspace.CurrentCamera.CFrame.Position
		local n = 0
		for _, r in runners do
			n += 1
			if n > Tuning.drawMax then break end
			draw(r, now, dt, eye)
		end
	end)
end
return Thieves
