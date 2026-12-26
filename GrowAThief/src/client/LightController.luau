--!strict
-- Night of Thieves: light changes on the client, by server time.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Logic = require(Shared.Logic)
local Theme = require(Shared.Theme)
local Sound = require(script.Parent.SoundController)

local Light = {}
local night = false
local glass: { [BasePart]: { any } } = {}

local function lamp(l: Instance)
	if not l:IsA("Light") then return end
	if not night then
		l.Enabled = false
		return
	end
	-- Old lamps do not switch on at once
	task.spawn(function()
		task.wait(1.5 + math.random() * 2)
		for _ = 1, 3 do
			l.Enabled = night
			task.wait(0.05 + math.random() * 0.12)
			l.Enabled = false
			task.wait(0.05 + math.random() * 0.1)
		end
		l.Enabled = night
	end)
end
local function windows()
	if not night then
		for p, was in glass do p.Color, p.Material = was[1], was[2] end
		glass = {}
		return
	end
	local map = workspace:FindFirstChild("Map")
	for i, p in if map then map:GetDescendants() else {} do
		if p:IsA("BasePart") and p.Material == Enum.Material.Glass then
			glass[p] = { p.Color, p.Material }
			p.Color = Color3.fromHex("D9A55B")
			p.Material = Enum.Material.Neon
		end
		if i % 400 == 0 then task.wait() end
	end
end

local function set(on: boolean, instant: boolean)
	night = on
	local goal = {}
	for key in Theme.Night :: any do goal[key] = if on then (Theme.Night :: any)[key] else (Theme.Light.Lighting :: any)[key] end
	TweenService:Create(Lighting, TweenInfo.new(if instant then 0.1 else 4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goal):Play()
	for _, l in CollectionService:GetTagged("NightLight") do lamp(l) end
	task.spawn(windows)
	Sound.night(on)
end
function Light.start()
	CollectionService:GetInstanceAddedSignal("NightLight"):Connect(lamp)
	task.spawn(function()
		local first = true
		while true do
			local on = Logic.event(Logic.eventById("blackout"), workspace:GetServerTimeNow()) ~= nil
			if on ~= night then set(on, first) end
			first = false
			task.wait(1)
		end
	end)
end
return Light
