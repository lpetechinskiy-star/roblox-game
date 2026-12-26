--!strict
local SoundService = game:GetService("SoundService")
local Sounds = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Sounds)

local SoundController = {}
local groups: { [string]: SoundGroup } = {}
local loops: { [string]: Sound } = {}

local function new(name: string, parent: Instance): Sound?
	local info = Sounds[name]
	if not info then return nil end
	local file = if info.id > 0 then "rbxassetid://" .. info.id else info.file
	if file == "" then return nil end
	local s = Instance.new("Sound")
	s.SoundId = file
	s.Volume = info.volume
	s.Looped = info.loop == true
	s.SoundGroup = groups[info.group]
	s.RollOffMaxDistance = 90
	s.Parent = parent
	return s
end

-- position = nil plays in the interface
function SoundController.play(name: string, position: Vector3?, pitch: number?)
	local holder: Instance = SoundService
	local at: Attachment?
	if position then
		at = Instance.new("Attachment")
		at.WorldPosition = position
		at.Parent = workspace.Terrain
		holder = at
	end
	local s = new(name, holder)
	if not s then
		if at then at:Destroy() end
		return
	end
	s.PlaybackSpeed = (pitch or 1) * (0.96 + math.random() * 0.08)
	s:Play()
	task.delay(Sounds[name].length or 3, function()
		s:Destroy()
		if at then at:Destroy() end
	end)
end
-- Coins falling into the purse: rising notes
function SoundController.coins()
	for i = 0, 5 do
		task.delay(i * 0.07, SoundController.play, "coin", nil, 0.9 + i * 0.09)
	end
end
function SoundController.night(on: boolean)
	for name, wanted in { birds = not on, crickets = on } :: { [string]: boolean } do
		local s = loops[name]
		if s then s.Playing = wanted end
	end
end
function SoundController.start()
	for _, name in { "Music", "World", "UI" } do
		local g = Instance.new("SoundGroup")
		g.Name = name
		g.Parent = SoundService
		groups[name] = g
	end
	for _, name in { "music", "birds", "crickets" } do
		local s = new(name, SoundService)
		if s then loops[name] = s end
	end
	if loops.music then loops.music:Play() end
	SoundController.night(false)
end
return SoundController
