--!strict
-- Copy of the player's state that the server sends, plus language and server time.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Logic = require(Shared.Logic)
local Net = require(Shared.Net)
local Strings = require(Shared.Strings)

local State = {}
State.data = {} :: { [string]: any }
State.ready = false
State.lang = Strings.lang(Players.LocalPlayer.LocaleId)
local listeners: { (() -> ()) } = {}

function State.now(): number
	return workspace:GetServerTimeNow()
end
function State.changed(fn: () -> ())
	table.insert(listeners, fn)
	if State.ready then fn() end
end
function State.text(key: string, ...: any): string
	return Strings.get(State.lang, key, ...)
end
function State.name(thing: any): string
	return Strings.name(State.lang, thing)
end
-- Turns { thief = id } and the like into a name in the player's language
function State.arg(a: any): any
	if type(a) ~= "table" then return a end
	if a.thief then return State.name(Logic.Thieves[a.thief]) end
	if a.guard then return State.name(Logic.Guards[a.guard]) end
	if a.loot then return State.name(Logic.Loot[a.loot]) end
	if a.say then return State.name(Logic.Guards[a.say].say) end
	if a.event then return State.name(Logic.eventById(a.event)) end
	return ""
end
function State.start()
	Net.listen("State", function(patch, all)
		if all then State.data = {} end
		for key, value in patch do State.data[key] = value end
		State.ready = true
		for _, fn in listeners do fn() end
	end)
	Net.ask("Ready")
end
return State
