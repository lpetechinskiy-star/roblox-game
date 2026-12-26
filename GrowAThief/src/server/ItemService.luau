--!strict
-- The only place where loot appears, moves between players or disappears.
-- A carried item stays in the owner's data (marked as taken) until it is delivered, so it can be neither lost nor doubled.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Logic = require(Shared.Logic)
local Data = require(script.Parent.DataService)
local Yards = require(script.Parent.YardService)
local Track = require(script.Parent.TrackService)

local ItemService = {}

local function changed(s: any)
	Data.touch(s, "items", "income")
	Yards.render(s)
end
function ItemService.find(s: any, uid: string): (any, number)
	for i, item in s.d.items do
		if item.uid == uid then return item, i end
	end
	return nil, 0
end

-- Puts loot on a shelf, replaces the weakest one, or sells it. Returns what happened and the coins.
function ItemService.add(s: any, id: string, mut: string): (string, number)
	local item: any = { uid = Data.uid(s), id = id, mut = mut, slot = 0 }
	local action, n = Logic.fit(s.d.items, s.d.shelves, item, s.taken)
	local coins = 0
	if action == "place" then
		item.slot = n
		table.insert(s.d.items, item)
	elseif action == "replace" then
		local old = s.d.items[n]
		coins = Logic.sellPrice(old)
		item.slot = old.slot
		s.d.items[n] = item
	else
		coins = Logic.sellPrice(item)
	end
	if coins > 0 then
		Data.addCoins(s, coins)
		Track.coins(s, coins, "sell")
	end
	changed(s)
	return action, coins
end

function ItemService.sell(s: any, uid: string): number
	local item, i = ItemService.find(s, uid)
	if not item or s.taken[uid] then return 0 end
	table.remove(s.d.items, i)
	local coins = Logic.sellPrice(item)
	Data.addCoins(s, coins)
	Track.coins(s, coins, "sell")
	changed(s)
	return coins
end

function ItemService.take(s: any, uid: string): boolean
	if s.taken[uid] or not ItemService.find(s, uid) then return false end
	s.taken[uid] = true
	changed(s)
	return true
end
function ItemService.giveBack(s: any, uid: string)
	if not s.taken[uid] then return end
	s.taken[uid] = nil
	if Data.get(s.player) == s then changed(s) end
end
-- Moves a taken item to another player
function ItemService.deliver(from: any, uid: string, to: any): boolean
	local item, i = ItemService.find(from, uid)
	if not item or not from.taken[uid] or Data.get(from.player) ~= from or Data.get(to.player) ~= to then return false end
	table.remove(from.d.items, i)
	from.taken[uid] = nil
	changed(from)
	ItemService.add(to, item.id, item.mut)
	return true
end
return ItemService
