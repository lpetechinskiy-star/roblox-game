--!strict
-- Trips of thieves. A trip is a path and a list of time legs; nobody walks physically.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Logic = require(Shared.Logic)
local Net = require(Shared.Net)
local Path = require(Shared.Path)
local Tuning = require(Shared.Tuning)
local Data = require(script.Parent.DataService)
local Items = require(script.Parent.ItemService)
local Yards = require(script.Parent.YardService)
local Track = require(script.Parent.TrackService)

local ThiefService = {}
export type Trip = any
local trips: { [string]: Trip } = {}
ThiefService.protected = nil :: ((any) -> (string?, any))?
ThiefService.onDrop = nil :: ((Trip, Vector3) -> ())?

local function public(trip: Trip): any
	return {
		uid = trip.uid, owner = trip.owner.player.UserId, id = trip.id, mut = trip.mut, scale = trip.scale, points = trip.points, legs = trip.legs,
		loot = trip.loot, lootMut = trip.lootMut, lootAt = trip.lootAt, ghostTill = trip.unseenTill, target = trip.target and trip.target.player.UserId,
	}
end
local function send(trip: Trip)
	Net.all("Trip", public(trip))
end
function ThiefService.sendAll(player: Player)
	for _, trip in trips do Net.tell(player, "Trip", public(trip)) end
end
function ThiefService.trips(): { [string]: Trip }
	return trips
end
function ThiefService.position(trip: Trip, now: number): Vector3
	return (Path.at(trip.path, (Logic.legsAt(trip.legs, now))))
end
function ThiefService.hasLoot(trip: Trip, now: number): boolean
	return trip.loot ~= nil and now >= trip.lootAt
end

local function start(s: any, t: any, now: number)
	local cfg = Logic.Thieves[t.id]
	local age = Logic.age(t.at, now)
	local speed = cfg.speed * age.speed
	local trip: Trip = { uid = t.uid, owner = s, id = t.id, cfg = cfg, mut = t.mut, scale = age.scale, unseenTill = 0 }
	local target = s.raid[t.uid]
	s.raid[t.uid] = nil
	if target and Data.get(target.player) == target then
		-- Goes for the shelf with the cheapest item
		local item = Logic.cheapest(target.d.items, target.taken)
		trip.points = Path.toYard(s.yard, target.yard, if item then item.slot else 1)
		trip.path = Path.new(trip.points)
		trip.legs = Logic.tripLegs(now, trip.path.length, speed, Tuning.raidInside)
		trip.homeTime = trip.path.length / speed
		trip.target = target
		trip.lootAt = trip.legs[2].t + trip.legs[2].d / 2
	else
		local b = Logic.building(cfg.tier)
		trip.points = Path.toBuilding(s.yard, b.id)
		trip.path = Path.new(trip.points)
		trip.legs = Logic.tripLegs(now, b.distance, speed, b.inside)
		trip.homeTime = b.distance / speed
		trip.building = b
		trip.lootAt = trip.legs[3].t
		trip.lootMut = t.mut
		trip.loot = {}
		for _ = 1, cfg.carry do table.insert(trip.loot, Logic.rollLoot(b.tier, math.random())) end
	end
	if cfg.invisible then trip.unseenTill = trip.legs[3].t + cfg.invisible end
	trips[t.uid] = trip
	send(trip)
end

local function finish(trip: Trip, now: number)
	trips[trip.uid] = nil
	Net.all("TripEnd", trip.uid)
	local s = trip.owner
	s.rest[trip.uid] = now + Tuning.rest
	if trip.stolen then
		local item = Items.find(trip.target, trip.stolen)
		if Items.deliver(trip.target, trip.stolen, s) then
			Net.tell(s.player, "Note", "stole", { { loot = item.id } }, "good")
			Net.tell(trip.target.player, "Note", "lost", { { loot = item.id } }, "bad")
			Track.step(s, 6)
		else
			Items.giveBack(trip.target, trip.stolen)
		end
	elseif trip.loot then
		for _, id in trip.loot do Items.add(s, id, trip.lootMut) end
		Track.step(s, 4)
		Net.tell(s.player, "Fx", "loot", Path.spot(s.yard, Vector3.new(0, 0, 9)))
	end
end

-- Thief arrives at the neighbour's shelf
local function rob(trip: Trip)
	trip.robbed = true
	local target = trip.target
	local problem = if Data.get(target.player) ~= target then "raidEmpty" elseif ThiefService.protected then (ThiefService.protected(target)) else nil
	local item = if problem then nil else Logic.cheapest(target.d.items, target.taken)
	if item and Items.take(target, item.uid) then
		trip.stolen = item.uid
		trip.loot, trip.lootMut = { item.id }, item.mut
		send(trip)
		Net.tell(target.player, "Note", "robbed", { { thief = trip.id } }, "bad")
		Net.tell(target.player, "Arrow", { trip = trip.uid })
	else
		Net.tell(trip.owner.player, "Note", "raidEmpty", {}, "bad")
	end
end

-- Loses the loot. toOwner = straight back to the shelf, otherwise it falls on the ground.
local function loseLoot(trip: Trip, now: number, toOwner: boolean)
	if not trip.loot then return end
	local had = ThiefService.hasLoot(trip, now)
	if trip.stolen and toOwner then
		Items.giveBack(trip.target, trip.stolen)
	elseif not toOwner and had and ThiefService.onDrop then
		ThiefService.onDrop(trip, ThiefService.position(trip, now))
	end
	trip.loot, trip.stolen = nil, nil
end
function ThiefService.stop(trip: Trip, hold: number, now: number, toOwner: boolean)
	loseLoot(trip, now, toOwner)
	trip.legs = Logic.caughtLegs(trip.legs, now, hold, trip.homeTime)
	trip.robbed = true
	trip.caught = true
	send(trip)
end

function ThiefService.sell(s: any, uid: string): number
	for i, t in s.d.thieves do
		if t.uid == uid then
			if trips[uid] then
				loseLoot(trips[uid], Data.now(), true)
				trips[uid] = nil
				Net.all("TripEnd", uid)
			end
			table.remove(s.d.thieves, i)
			s.raid[uid], s.raidReady[uid], s.rest[uid] = nil, nil, nil
			local coins = Logic.thiefSell(t)
			Data.addCoins(s, coins)
			Track.coins(s, coins, "sell thief")
			Data.touch(s, "thieves")
			Yards.render(s)
			return coins
		end
	end
	return 0
end

function ThiefService.leave(s: any)
	for uid, trip in trips do
		if trip.owner == s then
			loseLoot(trip, Data.now(), true)
			trips[uid] = nil
			Net.all("TripEnd", uid)
		elseif trip.target == s then
			-- The yard owner left: nothing is carried away
			trip.loot, trip.stolen = nil, nil
			send(trip)
		end
	end
	s.taken = {}
end

function ThiefService.raid(s: any, uid: string, targetId: number)
	local target = Data.byId(targetId)
	local thief: any
	for i, t in Logic.ranked(s.d.thieves) do
		if t.uid == uid and i <= Config.Max.activeThieves then thief = t end
	end
	if not target or target == s or not target.ready or not thief then return end
	local now = Data.now()
	if (s.raidReady[uid] or 0) > now then
		return Net.tell(s.player, "Note", "raidWait", { Logic.clock(s.raidReady[uid] - now) }, "bad")
	end
	local problem, arg = nil :: string?, nil :: any
	if ThiefService.protected then problem, arg = ThiefService.protected(target) end
	if problem then return Net.tell(s.player, "Note", problem, { arg }, "bad") end
	s.raid[uid] = target
	s.raidReady[uid] = now + Tuning.raidCooldown
	Data.touch(s, "raids")
	Net.tell(s.player, "Note", if trips[uid] then "raidBusy" else "raidGo", { { thief = thief.id } }, "good")
end

function ThiefService.start()
	task.spawn(function()
		while true do
			task.wait(0.2)
			local now = Data.now()
			for _, trip in table.clone(trips) do
				if trip.target and not trip.robbed and now >= trip.lootAt then rob(trip) end
				if now >= Logic.legsEnd(trip.legs) then finish(trip, now) end
			end
			for _, s in Data.all() do
				if not s.ready then continue end
				for i, t in Logic.ranked(s.d.thieves) do
					if i > Config.Max.activeThieves then break end
					if not trips[t.uid] and now >= (s.rest[t.uid] or 0) then start(s, t, now) end
				end
			end
		end
	end)
	-- Income once a second, ages once a minute
	task.spawn(function()
		local tick = 0
		while true do
			local dt = task.wait(1)
			tick += 1
			for _, s in Data.all() do
				if not s.ready then continue end
				local income = Data.income(s)
				if income > 0 then Data.addCoins(s, income * dt) end
				if tick % 30 == 0 then
					local now = Data.now()
					s.d.lastSeen = now
					for _, t in s.d.thieves do
						local age = Logic.age(t.at, now).id
						if t.grown ~= age then
							t.grown = age
							Net.tell(s.player, "Note", "grew", { { thief = t.id } }, "good")
						end
					end
					Yards.render(s)
				end
				if os.clock() - s.joined > 600 then Track.step(s, 7) end
			end
		end
	end)
end
return ThiefService
