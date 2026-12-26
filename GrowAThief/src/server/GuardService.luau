--!strict
-- Yard guards and city guards. The server moves numbers, clients move models.
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Logic = require(Shared.Logic)
local Look = require(Shared.Look)
local MapData = require(Shared.MapData)
local Net = require(Shared.Net)
local Path = require(Shared.Path)
local Spawner = require(Shared.Spawner)
local Tuning = require(Shared.Tuning)
local Data = require(script.Parent.DataService)
local Seeds = require(script.Parent.SeedService)
local Steal = require(script.Parent.StealService)
local Thieves = require(script.Parent.ThiefService)

local GuardService = {}
type Target = { trip: any, player: Player? }
type Guard = { key: string, cfg: any, yard: any, home: Vector3, at: Vector3, target: Target?, since: number, wait: number, back: boolean }
local guards: { [string]: Guard } = {}
local STEP = 0.15

local function tell(g: Guard, state: string, to: Player?)
	local t = g.target
	local data = {
		key = g.key, id = g.cfg.id, state = state, from = g.at, speed = g.cfg.speed, till = g.wait,
		trip = t and t.trip and t.trip.uid, player = t and t.player and t.player.UserId,
	}
	if to then Net.tell(to, "Guard", data) else Net.all("Guard", data) end
end

local function homeOf(g: Guard, now: number): Vector3
	local p = (Tuning.patrol :: any)[g.cfg.id]
	if not p then return g.home end
	return Vector3.new(Logic.patrol(p[1], p[2], g.cfg.speed * 0.35, now), 0.2, p[3])
end

-- Where the target is now, or nil when it is gone
local function follow(t: Target, now: number): Vector3?
	if t.trip then
		if Thieves.trips()[t.trip.uid] ~= t.trip or t.trip.caught then return nil end
		return Thieves.position(t.trip, now)
	end
	if t.player and Steal.carry(t.player) then
		local root = Steal.rootOf(t.player)
		return if root then root.Position else nil
	end
	return nil
end

local function flat(a: Vector3, b: Vector3): number
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end

local function search(g: Guard, now: number): Target?
	local range, home = g.cfg.range, homeOf(g, now)
	if g.cfg.where == "city" and Logic.event(Logic.eventById("blackout"), now) then range /= 2 end
	local best: Target?, distance = nil, range
	for _, trip in Thieves.trips() do
		if trip.caught or not Logic.canDetect(g.cfg, trip.cfg, now, trip.unseenTill) then continue end
		local wanted
		if g.yard then
			wanted = trip.target == g.yard
		else
			wanted = Thieves.hasLoot(trip, now) and not (Steal.protected(trip.owner) == "shielded")
		end
		if wanted then
			local p = Thieves.position(trip, now)
			if flat(p, home) < distance then best, distance = { trip = trip, player = nil } :: Target, flat(p, home) end
		end
	end
	if g.yard then
		for player in Data.all() do
			local c = Steal.carry(player)
			local root = if c and c.from == g.yard then Steal.rootOf(player) else nil
			if root and flat(root.Position, home) < distance then
				best, distance = { trip = nil, player = player } :: Target, flat(root.Position, home)
			end
		end
	end
	return best
end

local function catch(g: Guard, t: Target, now: number)
	local cfg = g.cfg
	if t.trip and t.trip.cfg.stunsGuards and not t.trip.usedTears then
		-- Cries so hard that the guard cries too
		t.trip.usedTears = true
		g.wait = now + t.trip.cfg.stunsGuards
		tell(g, "stun")
		g.target = nil
		return
	end
	tell(g, "catch")
	if t.trip then
		Thieves.stop(t.trip, cfg.power, now, true)
		local owner = t.trip.owner
		if cfg.where == "city" then Seeds.seen(owner, cfg.id, "normal") end
		Net.tell(owner.player, "Note", "caught", { { thief = t.trip.id }, { say = cfg.id } }, "bad")
	elseif t.player then
		Steal.giveBack(t.player)
		Steal.hold(t.player, math.min(cfg.power, Tuning.playerHold))
	end
	g.target = nil
	g.wait = now + (if g.yard then Tuning.guardCooldown else Tuning.cityCooldown)
	g.back = true
end

local function step(g: Guard, now: number)
	local cfg = g.cfg
	if now < g.wait and not g.back then return end
	local t = g.target
	if t then
		local p = follow(t, now)
		local tired = cfg.tiresAfter and now - g.since > cfg.tiresAfter
		if not p or tired or flat(p, homeOf(g, now)) > cfg.range * Tuning.leash then
			g.target = nil
			g.back = true
			if tired then g.wait = now + Tuning.cityCooldown end
			tell(g, if tired then "tired" else "back")
			return
		end
		local d = flat(p, g.at)
		if d <= Tuning.catchRange then return catch(g, t, now) end
		g.at += (p - g.at) * Vector3.new(1, 0, 1) / d * math.min(d, cfg.speed * STEP)
		return
	end
	if g.back then
		-- Walk home before looking around again
		local home = homeOf(g, now)
		local d = flat(home, g.at)
		if d > 0.5 then
			g.at += (home - g.at) * Vector3.new(1, 0, 1) / d * math.min(d, math.max(cfg.speed, 8) * STEP)
			return
		end
		g.back = false
	end
	if now < g.wait then return end
	g.at = homeOf(g, now)
	local found = search(g, now)
	if not found then return end
	if cfg.id == "kamerino" then
		-- The camera only calls the policeman
		g.wait = now + Tuning.guardCooldown
		tell(g, "alarm")
		local police = guards.svistullio
		if police and not police.target and now >= police.wait and not (found.trip and not Logic.canDetect(police.cfg, found.trip.cfg, now, 0)) then
			police.target, police.since, police.back = found, now, false
			tell(police, "chase")
		end
	elseif cfg.speed <= 0 then
		catch(g, found, now)
	else
		g.target, g.since, g.back = found, now, false
		tell(g, "chase")
	end
end

function GuardService.sendAll(player: Player)
	for _, g in guards do
		if g.target then tell(g, "chase", player) end
	end
end

function GuardService.start()
	local folder = Instance.new("Folder")
	folder.Name = "CityGuards"
	folder.Parent = workspace
	for id, cfg in Logic.Guards do
		if cfg.where ~= "city" then continue end
		local p = (Tuning.patrol :: any)[id]
		local home = Vector3.new(p[1], 0.2, p[3])
		local m = Spawner.character(cfg.model, CFrame.new(home), 1, folder)
		m:SetAttribute("GuardKey", id)
		m:SetAttribute("Label", id)
		m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		Look.hit(m, "guard", 0, id)
		CollectionService:AddTag(m, "Guard")
		CollectionService:AddTag(m, "Label")
		guards[id] = { key = id, cfg = cfg, yard = nil, home = home, at = home, target = nil, since = 0, wait = 0, back = false }
	end
	task.spawn(function()
		while true do
			task.wait(STEP)
			local now = Data.now()
			-- Yard guards follow the data of their owners
			local alive: { [string]: boolean } = {}
			for _, s in Data.all() do
				if not s.ready then continue end
				for _, g in s.d.guards do
					local key = s.yard .. ":" .. g.slot
					alive[key] = true
					local old = guards[key]
					if not old or old.yard ~= s or old.cfg.id ~= g.id then
						local home = Path.spot(s.yard, MapData.Spots.guards[g.slot])
						guards[key] = { key = key, cfg = Logic.Guards[g.id], yard = s, home = home, at = home, target = nil, since = 0, wait = 0, back = false }
					end
				end
			end
			for key, g in table.clone(guards) do
				if g.yard and not alive[key] then guards[key] = nil else step(g, now) end
			end
		end
	end)
end
return GuardService
