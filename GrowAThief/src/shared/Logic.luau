--!strict
-- Pure rules of the game. No Roblox services here, so everything can be tested outside Studio.
local Config = require(script.Parent.Config)
local Tuning = require(script.Parent.Tuning)

local Logic = {}
export type Leg = { t: number, d: number, a: number, b: number }
export type Item = { uid: string, id: string, mut: string, slot: number }
export type Thief = { uid: string, id: string, mut: string, at: number }

local function index(list: { any }): { [string]: any }
	local out = {}
	for i, v in list do
		out[v.id] = v
		v.index = i
	end
	return out
end
Logic.Thieves = index(Config.Thieves :: any)
Logic.Guards = index(Config.Guards :: any)
Logic.Loot = index(Config.Loot :: any)
Logic.Mutations = index(Config.Mutations :: any)
Logic.Buildings = index(Config.Buildings :: any)

function Logic.isNumber(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end
-- Whole number inside [min, max], otherwise nil. For values that come from clients.
function Logic.int(v: any, min: number, max: number): number?
	if Logic.isNumber(v) and v % 1 == 0 and v >= min and v <= max then return v end
	return nil
end

---------------------------------------------------------------- rolls; r is a random number 0..1
function Logic.mutation(r: number): string
	for _, m in Config.Mutations do
		r -= m.chance
		if r < 0 then return m.id end
	end
	return Config.Mutations[1].id
end

function Logic.building(tier: number): any
	local best: any = Config.Buildings[1]
	for _, b in Config.Buildings do
		if b.tier <= tier and b.tier > best.tier then best = b end
	end
	return best
end

function Logic.rollLoot(tier: number, r: number): string
	local total = 0
	for _, l in Config.Loot do
		if l.tier == tier then total += l.weight end
	end
	r *= total
	local last = Config.Loot[1].id
	for _, l in Config.Loot do
		if l.tier == tier then
			last = l.id
			r -= l.weight
			if r < 0 then return last end
		end
	end
	return last
end

---------------------------------------------------------------- items and income
function Logic.itemIncome(item: any): number
	return Logic.Loot[item.id].income * Logic.Mutations[item.mut].income
end
function Logic.sellPrice(item: any): number
	return Logic.itemIncome(item) * Config.SellSeconds
end
function Logic.baseIncome(items: { any }, taken: { [string]: boolean }?): number
	local sum = 0
	for _, item in items do
		if not (taken and taken[item.uid]) then sum += Logic.itemIncome(item) end
	end
	return sum
end

-- Decides where a new item goes: "place" slot, "replace" index in items, or "sell"
function Logic.fit(items: { any }, shelfCount: number, new: any, taken: { [string]: boolean }?): (string, number)
	local used: { [number]: boolean } = {}
	for _, item in items do used[item.slot] = true end
	for slot = 1, shelfCount do
		if not used[slot] then return "place", slot end
	end
	local worst, value = 0, math.huge
	for i, item in items do
		local v = Logic.itemIncome(item)
		if v < value and not (taken and taken[item.uid]) then worst, value = i, v end
	end
	if worst > 0 and Logic.itemIncome(new) > value then return "replace", worst end
	return "sell", 0
end

-- Cheapest item that nobody carries yet
function Logic.cheapest(items: { any }, taken: { [string]: boolean }): any
	local best: any, value = nil, math.huge
	for _, item in items do
		local v = Logic.itemIncome(item)
		if v < value and not taken[item.uid] then best, value = item, v end
	end
	return best
end

function Logic.bonus(pages: number, friends: number, double: boolean): number
	return (1 + pages * Tuning.albumBonus) * (1 + math.min(friends * Tuning.friendBonus, Tuning.friendMax)) * (if double then 2 else 1)
end

function Logic.offline(income: number, seconds: number): number
	return math.floor(income * math.clamp(seconds, 0, Config.Offline.maxHours * 3600) * Config.Offline.rate)
end

function Logic.shelfPrice(n: number): number?
	if n > Config.Max.shelves or n <= Config.Start.shelves then return nil end
	return math.floor(Config.ShelfPrice.base * Config.ShelfPrice.growth ^ (n - Config.Start.shelves - 1))
end
function Logic.bedPrice(n: number): number?
	return if n <= Config.Max.beds then (Config.BedPrice :: any)[n] else nil
end

---------------------------------------------------------------- album: one page per rarity
function Logic.pages(album: { [string]: any }): (number, { [string]: { have: number, all: number } })
	local pages: { [string]: { have: number, all: number } } = {}
	for _, list in { Config.Thieves :: any, Config.Guards :: any } do
		for _, c in list do
			local p = pages[c.rarity] or { have = 0, all = 0 }
			pages[c.rarity] = p
			p.all += 1
			if album[c.id] then p.have += 1 end
		end
	end
	local done = 0
	for _, p in pages do
		if p.have == p.all then done += 1 end
	end
	return done, pages
end

---------------------------------------------------------------- thieves and trips
function Logic.age(hatchedAt: number, now: number): any
	local hours = (now - hatchedAt) / 3600
	local best: any = Config.Ages[1]
	for _, a in Config.Ages do
		if hours >= a.hours then best = a end
	end
	return best
end

function Logic.thiefValue(t: any): number
	return Logic.Thieves[t.id].price * Logic.Mutations[t.mut].income
end
function Logic.thiefSell(t: any): number
	return math.floor(Logic.thiefValue(t) * Tuning.sellShare)
end

-- Strongest first; ties are broken by uid so the order never flickers
function Logic.ranked(thieves: { any }): { any }
	local list = table.clone(thieves)
	table.sort(list, function(a: any, b: any)
		local x, y = Logic.thiefValue(a), Logic.thiefValue(b)
		if x ~= y then return x > y end
		return a.uid < b.uid
	end)
	return list
end

function Logic.tripLegs(start: number, distance: number, speed: number, inside: number): { Leg }
	local go = distance / speed
	return { { t = start, d = go, a = 0, b = 1 }, { t = start + go, d = inside, a = 1, b = 1 }, { t = start + go + inside, d = go, a = 1, b = 0 } }
end
function Logic.legsEnd(legs: { Leg }): number
	local last = legs[#legs]
	return last.t + last.d
end
-- Returns place on the path 0..1, direction -1 / 0 / 1, finished
function Logic.legsAt(legs: { Leg }, now: number): (number, number, boolean)
	for _, leg in legs do
		if now < leg.t + leg.d then
			local k = math.clamp((now - leg.t) / math.max(leg.d, 1e-6), 0, 1)
			return leg.a + (leg.b - leg.a) * k, math.sign(leg.b - leg.a), false
		end
	end
	return legs[#legs].b, 0, true
end
-- Stops where it is for `hold` seconds, then runs home
function Logic.caughtLegs(legs: { Leg }, now: number, hold: number, homeTime: number): { Leg }
	local f = Logic.legsAt(legs, now)
	return { { t = now, d = hold, a = f, b = f }, { t = now + hold, d = math.max(homeTime * f, 0.1), a = f, b = 0 } }
end

-- Ping-pong walk for patrols: value between a and b, direction
function Logic.patrol(a: number, b: number, speed: number, now: number): (number, number)
	local len = math.abs(b - a)
	if len < 0.01 or speed <= 0 then return a, 0 end
	local x = (now * speed) % (len * 2)
	local s = if b > a then 1 else -1
	if x < len then return a + s * x, s end
	return b - s * (x - len), -s
end

function Logic.canDetect(guard: any, thief: any, now: number, invisibleUntil: number): boolean
	if thief.ignoresGuards and table.find(thief.ignoresGuards, guard.id) then return false end
	return now >= invisibleUntil or guard.seesInvisible == true
end

---------------------------------------------------------------- calendar
function Logic.day(now: number): number
	return now // Tuning.dailyCycle
end
-- Next daily reward or nil. A missed day keeps the streak.
function Logic.daily(daily: any, now: number): (number?, number)
	if Logic.day(now) <= daily.last then return nil, daily.day end
	local n = daily.day % #Config.Daily + 1
	return Config.Daily[n], n
end

-- Events follow server time: started (or nil), next start
function Logic.eventById(id: string): any
	for _, e in Config.Events do
		if e.id == id then return e end
	end
	return nil
end
function Logic.event(e: any, now: number): (number?, number)
	local start = now // e.every * e.every
	if now - start < e.lasts then return start, start + e.every end
	return nil, start + e.every
end
function Logic.saleThief(start: number, every: number): string
	local list: { any } = {}
	for _, t in Config.Thieves :: any do
		if not t.inShop then table.insert(list, t) end
	end
	-- Cheaper ones come more often: 2 of 3 deliveries bring the first
	local n = start // every
	return (if n % 3 == 0 then list[#list] else list[1]).id
end

---------------------------------------------------------------- purchases
-- True only once for every receipt id. Mutates the list that is saved in the profile.
function Logic.newReceipt(receipts: { string }, id: string): boolean
	if table.find(receipts, id) then return false end
	table.insert(receipts, id)
	while #receipts > Tuning.receiptsKept do table.remove(receipts, 1) end
	return true
end

---------------------------------------------------------------- goal line: kind, id, price
function Logic.goal(coins: number, thieves: { any }, beds: number, shelves: number): (string?, string?, number)
	local best = 0
	for _, t in thieves do best = math.max(best, Logic.Thieves[t.id].price) end
	local kind: string?, id: string?, price = nil, nil, math.huge
	for _, t in Config.Thieves do
		if t.inShop and t.price > best then
			kind, id, price = "thief", t.id, t.price
			break
		end
	end
	local bed, shelf = Logic.bedPrice(beds + 1), Logic.shelfPrice(shelves + 1)
	if #thieves > 0 and bed and bed < price then kind, id, price = "bed", nil, bed end
	if #thieves > 0 and shelf and shelf < price then kind, id, price = "shelf", nil, shelf end
	return kind, id, price
end

function Logic.fmt(n: number): string
	for _, s in { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e4, "K" } } do
		local size = s[1] :: number
		if n >= size then
			local unit = if size == 1e4 then 1e3 else size
			local v = n / unit
			return (if v >= 100 then string.format("%d", math.floor(v)) else string.format("%.1f", math.floor(v * 10) / 10)) .. (s[2] :: string)
		end
	end
	return tostring(math.floor(n))
end
function Logic.clock(s: number): string
	s = math.max(0, math.ceil(s))
	if s >= 3600 then return string.format("%d:%02d:%02d", s // 3600, s % 3600 // 60, s % 60) end
	return string.format("%d:%02d", s // 60, s % 60)
end

return Logic
