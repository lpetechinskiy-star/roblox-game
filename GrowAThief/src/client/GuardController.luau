--!strict
-- Moves guard models: patrol by server time, chase towards the drawn target.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Logic = require(Shared.Logic)
local Net = require(Shared.Net)
local Theme = require(Shared.Theme)
local Tuning = require(Shared.Tuning)
local Sound = require(script.Parent.SoundController)
local Thieves = require(script.Parent.ThiefController)

local Guards = {}
type Guard = { model: Model, cfg: any, home: CFrame, at: Vector3, yaw: number, chase: any, still: number }
local guards: { [string]: Guard } = {}
local waiting: { [string]: any } = {}

local function add(m: Instance)
	if not m:IsA("Model") then return end
	local key, id = m:GetAttribute("GuardKey") :: string, m:GetAttribute("Label") :: string
	if not key or not id then return end
	local home = m:GetPivot()
	local _, yaw = home:ToOrientation()
	guards[key] = { model = m, cfg = Logic.Guards[id], home = home, at = home.Position, yaw = yaw, chase = waiting[key], still = 0 }
	waiting[key] = nil
end
local function targetOf(c: any): Vector3?
	if c.trip then return Thieves.position(c.trip) end
	local p = if c.player then Players:GetPlayerByUserId(c.player) else nil
	return if p and p.Character then p.Character:GetPivot().Position else nil
end

local function draw(g: Guard, now: number, dt: number)
	local goal: Vector3
	local speed = math.max(g.cfg.speed, 8)
	local homeYaw: number?
	local patrol = (Tuning.patrol :: any)[g.cfg.id]
	local target = if g.chase then targetOf(g.chase) else nil
	if now < g.still then
		goal = g.at
	elseif target then
		goal = target
	elseif patrol then
		local x, d = Logic.patrol(patrol[1], patrol[2], g.cfg.speed * 0.35, now)
		goal = Vector3.new(x, 0.2, patrol[3])
		if d == 0 then homeYaw = 0 end
	else
		goal = g.home.Position
		local _, y = g.home:ToOrientation()
		homeYaw = y
	end
	local flat = (goal - g.at) * Vector3.new(1, 0, 1)
	local moving = flat.Magnitude > 0.06
	if moving then
		local step = math.min(flat.Magnitude, speed * dt)
		-- Stop in front of the target, not inside it
		if target and flat.Magnitude < 2.4 then step = 0 end
		g.at += flat.Unit * step
	end
	local want = if moving then math.atan2(flat.X, flat.Z) else (homeYaw or g.yaw)
	g.yaw += ((want - g.yaw + math.pi) % (math.pi * 2) - math.pi) * math.min(1, dt * 8)
	local M = Theme.Motion
	local wave = math.sin(now * (if moving then M.runRate * 0.8 else M.idleRate) + g.home.Position.X)
	local up = math.abs(wave) * (if moving then M.runBob * 0.7 else M.idleBob)
	local shake = if now < g.still then math.sin(now * 30) * 0.05 else 0
	g.model:PivotTo(CFrame.new(g.at.X, g.home.Position.Y + up, g.at.Z) * CFrame.Angles(0, g.yaw + shake, if moving then wave * M.runSway * 0.6 else 0))
end

function Guards.start()
	CollectionService:GetInstanceAddedSignal("Guard"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Guard"):Connect(function(m)
		for key, g in guards do
			if g.model == m then guards[key] = nil end
		end
	end)
	for _, m in CollectionService:GetTagged("Guard") do add(m) end
	Net.listen("Guard", function(e)
		local g = guards[e.key]
		if not g then
			if e.state == "chase" then waiting[e.key] = e end
			return
		end
		if e.state == "chase" then
			g.chase = e
			g.at = e.from
			if e.id == "svistullio" then Sound.play("whistle", e.from) end
		elseif e.state == "alarm" then
			g.still = workspace:GetServerTimeNow() + 1
			Sound.play("whistle", g.at)
		else
			g.chase = nil
			if e.state == "catch" then
				g.still = workspace:GetServerTimeNow() + 0.6
				Sound.play("drop", g.at)
			elseif e.state == "stun" then
				g.still = e.till
			elseif e.state == "tired" then
				g.still = workspace:GetServerTimeNow() + 2
			end
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local now = workspace:GetServerTimeNow()
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, g in guards do
			if g.chase or (g.at - eye).Magnitude < Tuning.nearAnim * 1.5 then draw(g, now, dt) end
		end
	end)
end
return Guards
