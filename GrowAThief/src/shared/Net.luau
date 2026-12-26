--!strict
-- Every remote of the game. Clients only ask; the server checks type, rate, distance and ownership.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

-- Client to server: { limit per second, argument types }
local ASK: { [string]: { any } } = {
	Ready = { 1 },
	BuySeed = { 5, "string" }, -- thief id
	BuyGuard = { 5, "string" }, -- guard id
	BuySpot = { 5, "string" }, -- "bed" | "shelf"
	SellItem = { 6, "string" }, -- item uid
	SellThief = { 4, "string" }, -- thief uid
	SellGuard = { 4, "number" }, -- slot
	Raid = { 3, "string", "number" }, -- thief uid, target UserId
}
local TELL = {
	"State", -- full table first, then changed keys
	"Note", -- key, args, kind
	"Trip", -- one running thief
	"TripEnd",
	"Guard", -- guard state
	"Reveal", -- a thief has hatched
	"Fx", -- short effect at a place
	"Arrow", -- point at something
}

local Net = {}
local folder: Instance
if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = "Net"
	for name in ASK do
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	for _, name in TELL do
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Net")
end
local function remote(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

local spent: { [Player]: { [string]: { number } } } = {}
if RunService:IsServer() then
	Players.PlayerRemoving:Connect(function(player) spent[player] = nil end)
end

function Net.on(name: string, fn: (Player, ...any) -> ())
	local rule = ASK[name]
	remote(name).OnServerEvent:Connect(function(player: Player, ...: any)
		local args = { ... }
		if #args > #rule - 1 then return end
		for i = 2, #rule do
			local v = args[i - 1]
			if type(v) ~= rule[i] or (type(v) == "string" and #v > 60) or v ~= v then return end
		end
		-- Token bucket for every player and remote
		local mine = spent[player] or {}
		spent[player] = mine
		local bucket = mine[name] or { rule[1], os.clock() }
		mine[name] = bucket
		local now = os.clock()
		bucket[1] = math.min(rule[1], bucket[1] + (now - bucket[2]) * rule[1])
		bucket[2] = now
		if bucket[1] < 1 then return end
		bucket[1] -= 1
		fn(player, ...)
	end)
end
function Net.tell(player: Player, name: string, ...: any)
	remote(name):FireClient(player, ...)
end
function Net.all(name: string, ...: any)
	remote(name):FireAllClients(...)
end
function Net.ask(name: string, ...: any)
	remote(name):FireServer(...)
end
function Net.listen(name: string, fn: (...any) -> ())
	remote(name).OnClientEvent:Connect(fn)
end

return Net
