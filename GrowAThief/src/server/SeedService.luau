--!strict
-- Seeds, growing, hatching, album, guards and extra places.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Logic = require(Shared.Logic)
local MapData = require(Shared.MapData)
local Net = require(Shared.Net)
local Tuning = require(Shared.Tuning)
local Data = require(script.Parent.DataService)
local Items = require(script.Parent.ItemService)
local Thieves = require(script.Parent.ThiefService)
local Yards = require(script.Parent.YardService)
local Track = require(script.Parent.TrackService)

local SeedService = {}

local function onSale(id: string, now: number): boolean
	local e = Logic.eventById("sale")
	local start = Logic.event(e, now)
	return start ~= nil and Logic.saleThief(start, e.every) == id
end

function SeedService.seen(s: any, id: string, mut: string)
	local before = Logic.pages(s.d.album)
	local row = s.d.album[id] or {}
	if table.find(row, mut) then return end
	table.insert(row, mut)
	s.d.album[id] = row
	Data.touch(s, "album", "income")
	if Logic.pages(s.d.album) > before then Net.tell(s.player, "Note", "pageDone", {}, "good") end
end

local function hatch(s: any, i: number, now: number)
	local bed = s.d.beds[i]
	local id = bed.id
	bed.id, bed.done = "", 0
	local mut = Logic.mutation(math.random())
	table.insert(s.d.thieves, { uid = Data.uid(s), id = id, mut = mut, at = now, grown = "baby" })
	SeedService.seen(s, id, mut)
	Data.touch(s, "beds", "thieves")
	Yards.render(s)
	Track.step(s, 3)
	Net.tell(s.player, "Reveal", { id = id, mut = mut, position = Yards.position(s, MapData.Spots.beds[i]), yard = s.yard })
end

-- Everything planted hatches now. Returns false when nothing was growing.
function SeedService.growNow(s: any): boolean
	local any = false
	for _, bed in s.d.beds do
		if bed.id ~= "" and bed.done > 0 then
			bed.done = 1
			any = true
		end
	end
	return any
end

local function planned(s: any): number
	local n = #s.d.thieves
	for _, bed in s.d.beds do
		if bed.id ~= "" then n += 1 end
	end
	return n
end

local function buySeed(player: Player, id: string)
	local s = Data.get(player)
	local cfg = Logic.Thieves[id]
	if not s or not s.ready or not cfg then return end
	local now = Data.now()
	local function no(key: string) Net.tell(player, "Note", key, {}, "bad") end
	if not cfg.inShop and not onSale(id, now) then return no("notNow") end
	local free: number?
	for i, bed in s.d.beds do
		if bed.id == "" then
			free = i
			break
		end
	end
	if not free then return no("noBed") end
	if planned(s) >= Tuning.maxThieves then return no("tooMany") end
	if not Data.pay(s, cfg.price) then return end
	local first = #s.d.thieves == 0 and planned(s) == 0 and next(s.d.album) == nil
	local bed = s.d.beds[free]
	bed.id = id
	bed.done = now + (if first then Tuning.firstGrow else cfg.grow)
	if s.d.credits.growNow > 0 then
		s.d.credits.growNow -= 1
		bed.done = 1
	end
	Data.touch(s, "beds")
	Yards.render(s)
	Track.step(s, if first then 2 else 5)
	Track.coins(s, -cfg.price, "seed " .. id)
	Net.tell(player, "Note", "planted", { { thief = id } }, "good")
	Net.tell(player, "Fx", "plant", Yards.position(s, MapData.Spots.beds[free]))
end

local function buyGuard(player: Player, id: string)
	local s = Data.get(player)
	local cfg = Logic.Guards[id]
	if not s or not s.ready or not cfg or not cfg.inShop or cfg.where ~= "yard" then return end
	local slot: number?
	for i = 1, #MapData.Spots.guards do
		local busy = false
		for _, g in s.d.guards do busy = busy or g.slot == i end
		if not busy then
			slot = i
			break
		end
	end
	if not slot then return Net.tell(player, "Note", "guardFull", {}, "bad") end
	if not Data.pay(s, cfg.price) then return end
	table.insert(s.d.guards, { id = id, slot = slot })
	SeedService.seen(s, id, "normal")
	Data.touch(s, "guards")
	Yards.render(s)
	Track.coins(s, -cfg.price, "guard " .. id)
	Net.tell(player, "Note", "guardNew", { { guard = id } }, "good")
end

local function buySpot(s: any, kind: string)
	local price = if kind == "bed" then Logic.bedPrice(#s.d.beds + 1) elseif kind == "shelf" then Logic.shelfPrice(s.d.shelves + 1) else nil
	if not price or not Data.pay(s, price) then return end
	if kind == "bed" then table.insert(s.d.beds, { id = "", done = 0 }) else s.d.shelves += 1 end
	Data.touch(s, "beds", "shelves")
	Yards.render(s)
	Track.coins(s, -price, kind)
	Net.tell(s.player, "Note", "spotBought", {}, "good")
end

function SeedService.start()
	Net.on("BuySeed", buySeed)
	Net.on("BuyGuard", buyGuard)
	Net.on("BuySpot", function(player, kind)
		local s = Data.get(player)
		if s and s.ready then buySpot(s, kind) end
	end)
	Yards.onBuySpot = buySpot
	local function sold(player: Player, coins: number)
		if coins > 0 then Net.tell(player, "Note", "sold", { Logic.fmt(coins) }, "good") end
	end
	Net.on("SellItem", function(player, uid)
		local s = Data.get(player)
		if s and s.ready then sold(player, Items.sell(s, uid)) end
	end)
	Net.on("SellThief", function(player, uid)
		local s = Data.get(player)
		if s and s.ready then sold(player, Thieves.sell(s, uid)) end
	end)
	Net.on("SellGuard", function(player, slot)
		local s = Data.get(player)
		if not s or not s.ready or not Logic.int(slot, 1, #MapData.Spots.guards) then return end
		for i, g in s.d.guards do
			if g.slot == slot then
				table.remove(s.d.guards, i)
				local coins = math.floor(Logic.Guards[g.id].price * Tuning.sellShare)
				Data.addCoins(s, coins)
				Data.touch(s, "guards")
				Yards.render(s)
				return sold(player, coins)
			end
		end
	end)
	Net.on("Raid", function(player, uid, target)
		local s = Data.get(player)
		if s and s.ready then Thieves.raid(s, uid, target) end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local now = Data.now()
			for _, s in Data.all() do
				if not s.ready then continue end
				for i, bed in s.d.beds do
					if bed.id ~= "" and now >= bed.done then
						hatch(s, i, now)
						break -- one at a time, each gets its moment
					end
				end
			end
		end
	end)
end
return SeedService
