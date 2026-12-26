--!strict
-- Loads and saves players with session locking, sends each player the state of the yard.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Logic = require(Shared.Logic)
local Net = require(Shared.Net)
local Strings = require(Shared.Strings)
local ProfileStore = require(script.Parent.ProfileStore) :: any

local DataService = {}
export type Session = any -- { player, d (saved data), yard, taken, ... }

local TEMPLATE = {
	coins = Config.Start.coins,
	beds = {}, -- { id = "" | thief id, done = time }
	shelves = Config.Start.shelves,
	items = {}, -- { uid, id, mut, slot }
	thieves = {}, -- { uid, id, mut, at, grown }
	guards = {}, -- { id, slot }
	album = {}, -- [id] = { "normal", ... }
	daily = { day = 0, last = 0 },
	bag = 0, lastSeen = 0, created = 0, nextUid = 1, lang = "en",
	receipts = {}, credits = { growNow = 0 }, passBeds = false, funnel = 0,
}

local store = ProfileStore.New("GrowAThief_1", TEMPLATE)
local sessions: { [Player]: Session } = {}
local asked: { [Player]: boolean } = {}

function DataService.now(): number
	return workspace:GetServerTimeNow()
end
function DataService.get(player: Player): Session?
	return sessions[player]
end
function DataService.all(): { [Player]: Session }
	return sessions
end
function DataService.byId(userId: number): Session?
	for player, s in sessions do
		if player.UserId == userId then return s end
	end
	return nil
end
function DataService.uid(s: Session): string
	s.d.nextUid += 1
	return s.player.UserId .. "_" .. s.d.nextUid
end

function DataService.bonus(s: Session): number
	return Logic.bonus((Logic.pages(s.d.album)), s.friends, s.double)
end
function DataService.income(s: Session): number
	return Logic.baseIncome(s.d.items, s.taken) * DataService.bonus(s)
end

---------------------------------------------------------------- state for the client
local VIEW: { [string]: (Session) -> any } = {
	coins = function(s) return math.floor(s.d.coins) end,
	income = function(s) return DataService.income(s) end,
	beds = function(s) return s.d.beds end,
	shelves = function(s) return s.d.shelves end,
	items = function(s)
		local out = {}
		for i, item in s.d.items do
			out[i] = { uid = item.uid, id = item.id, mut = item.mut, slot = item.slot, taken = s.taken[item.uid] == true }
		end
		return out
	end,
	thieves = function(s) return s.d.thieves end,
	guards = function(s) return s.d.guards end,
	album = function(s) return s.d.album end,
	bag = function(s) return s.d.bag end,
	daily = function(s) return s.d.daily end,
	lock = function(s) return { till = s.lockUntil, ready = s.lockReady } end,
	shield = function(s) return s.d.created + Config.Steal.newbieShield end,
	raids = function(s) return s.raidReady end,
	passes = function(s) return { doubleCoins = s.double, extraBeds = s.d.passBeds } end,
	yard = function(s) return s.yard end,
}

function DataService.touch(s: Session, ...: string)
	for _, key in { ... } do s.dirty[key] = true end
end
local function send(s: Session, all: boolean)
	local patch = {}
	for key, view in VIEW do
		if all or s.dirty[key] then patch[key] = view(s) end
	end
	s.dirty = {}
	Net.tell(s.player, "State", patch, all)
end

function DataService.addCoins(s: Session, amount: number)
	s.d.coins = math.max(0, s.d.coins + amount)
	DataService.touch(s, "coins")
end
-- Takes the price or tells the player that coins are missing
function DataService.pay(s: Session, price: number): boolean
	if s.d.coins < price then
		Net.tell(s.player, "Note", "noCoins", {}, "bad")
		return false
	end
	DataService.addCoins(s, -price)
	return true
end

---------------------------------------------------------------- load and leave
-- onReady(session) runs when the data is safe to use
function DataService.start(onReady: (Session) -> (), onLeave: (Session) -> ())
	local function join(player: Player)
		local lang = Strings.lang(player.LocaleId)
		local ok, profile = pcall(function()
			return store:StartSessionAsync(tostring(player.UserId), { Cancel = function() return player.Parent ~= Players end })
		end)
		if not ok or profile == nil then
			player:Kick(Strings.get(lang, "loadFail"))
			return
		end
		profile:AddUserId(player.UserId)
		profile:Reconcile()
		local s: Session = {
			player = player, d = profile.Data, profile = profile, yard = 0, lang = lang, taken = {}, dirty = {}, friends = 0,
			double = false, joined = os.clock(), lockUntil = 0, lockReady = 0, raid = {}, raidReady = {}, rest = {}, ready = false,
		}
		profile.OnSessionEnd:Connect(function()
			if sessions[player] == s then
				sessions[player] = nil
				onLeave(s)
			end
			player:Kick(Strings.get(lang, "otherServer"))
		end)
		if player.Parent ~= Players then
			profile:EndSession()
			return
		end
		s.d.lang = lang
		if s.d.created == 0 then s.d.created = DataService.now() end
		while #s.d.beds < Config.Start.beds do table.insert(s.d.beds, { id = "", done = 0 }) end
		sessions[player] = s
		onReady(s)
		if sessions[player] ~= s then return end
		s.ready = true
		if asked[player] then send(s, true) end
	end
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do task.spawn(join, player) end
	Players.PlayerRemoving:Connect(function(player)
		local s = sessions[player]
		asked[player] = nil
		if not s then return end
		sessions[player] = nil
		s.d.lastSeen = DataService.now()
		onLeave(s)
		s.profile:EndSession()
	end)

	Net.on("Ready", function(player)
		asked[player] = true
		local s = sessions[player]
		if s and s.ready then send(s, true) end
	end)
	task.spawn(function()
		while true do
			task.wait(0.15)
			for player, s in sessions do
				if s.ready and asked[player] and next(s.dirty) then send(s, false) end
			end
		end
	end)
end
return DataService
