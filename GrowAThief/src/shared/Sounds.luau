--!strict
-- Put ids from the Roblox licensed library here (Studio: Toolbox > Audio, creator Roblox).
-- id = 0 plays the small sound that ships with Roblox; without one the action is silent.
local builtin = "rbxasset://sounds/"
return {
	press = { id = 0, file = builtin .. "clickfast.wav", group = "UI", volume = 0.25 },
	coin = { id = 0, file = builtin .. "electronicpingshort.wav", group = "UI", volume = 0.12 },
	deny = { id = 0, file = builtin .. "switch.wav", group = "UI", volume = 0.2 },
	open = { id = 0, file = builtin .. "snap.mp3", group = "UI", volume = 0.2 },
	plant = { id = 0, file = builtin .. "action_footsteps_plastic.mp3", group = "World", volume = 0.5, length = 0.5 },
	hatch = { id = 0, file = builtin .. "action_jump.mp3", group = "World", volume = 0.6 },
	step = { id = 0, file = "", group = "World", volume = 0.2 },
	slap = { id = 0, file = builtin .. "swordslash.wav", group = "World", volume = 0.6 },
	drop = { id = 0, file = builtin .. "collide.wav", group = "World", volume = 0.6 },
	whistle = { id = 0, file = "", group = "World", volume = 0.5 },
	birds = { id = 0, file = "", group = "World", volume = 0.25, loop = true },
	crickets = { id = 0, file = "", group = "World", volume = 0.25, loop = true },
	music = { id = 0, file = "", group = "Music", volume = 0.18, loop = true },
} :: { [string]: { id: number, file: string, group: string, volume: number, loop: boolean?, length: number? } }
