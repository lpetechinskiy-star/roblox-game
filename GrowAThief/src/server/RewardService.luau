--!strict
-- Bag with offline coins, mail with the daily reward, bonus for friends.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Logic = require(Shared.Logic)
local MapData = require(Shared.MapData)
local Net = require(Shared.Net)
local Data = require(script.Parent.DataService)
local Yards = require(script.Parent.YardService)
local Track = require(script.Parent.TrackService)

local RewardService = {}

function RewardService.friends()
	for player, s in Data.all() do
		local n = 0
		for _, other in Players:GetPlayers() do
			if other ~= player then
				local ok, yes = pcall(player.IsFriendsWithAsync, player, other.UserId)
				if ok and yes then n += 1 end
			end
		end
		if s.friends ~= n then
			s.friends = n
			Data.touch(s, "income")
		end
	end
end

function RewardService.join(s: any)
	local now = Data.now()
	if s.d.lastSeen > 0 then
		s.d.bag += Logic.offline(Data.income(s), now - s.d.lastSeen)
	end
	s.d.lastSeen = now
	task.spawn(RewardService.friends)
end

function RewardService.start()
	Yards.onBag = function(s)
		local coins = s.d.bag
		if coins <= 0 then return end
		s.d.bag = 0
		Data.addCoins(s, coins)
		Data.touch(s, "bag")
		Yards.render(s)
		Track.coins(s, coins, "offline")
		Net.tell(s.player, "Note", "bag", { Logic.fmt(coins) }, "good")
		Net.tell(s.player, "Fx", "coins", Yards.position(s, MapData.Spots.bag))
	end
	Yards.onDaily = function(s)
		local now = Data.now()
		local reward, day = Logic.daily(s.d.daily, now)
		if not reward then return end
		s.d.daily.day, s.d.daily.last = day, Logic.day(now)
		Data.addCoins(s, reward)
		Data.touch(s, "daily")
		Yards.render(s)
		Track.coins(s, reward, "daily")
		Net.tell(s.player, "Note", "dailyGot", { tostring(day), Logic.fmt(reward) }, "good")
		Net.tell(s.player, "Fx", "coins", Yards.position(s, MapData.Spots.gate))
	end
	Players.PlayerRemoving:Connect(function() task.defer(RewardService.friends) end)
end
return RewardService
