--!strict
-- Server entry: builds the street and starts every service.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Strings = require(Shared.Strings)
local Boards = require(script.BoardService)
local Data = require(script.DataService)
local Events = require(script.EventService)
local Guards = require(script.GuardService)
local Light = require(script.LightService)
local MapBuilder = require(script.MapBuilder)
local Rewards = require(script.RewardService)
local Seeds = require(script.SeedService)
local Shop = require(script.ShopService)
local Steal = require(script.StealService)
local Thieves = require(script.ThiefService)
local Track = require(script.TrackService)
local Yards = require(script.YardService)

Players.CharacterAutoLoads = false
Light.apply()
if not workspace:FindFirstChild("Map") then MapBuilder.build() end
Yards.build()
Steal.start()
Rewards.start()
Seeds.start()
Guards.start()
Events.start()
Shop.start()
Boards.start()
Thieves.start()

local function characters(player: Player)
	player.CharacterAdded:Connect(function(character)
		Steal.onCharacter(player, character)
		local h = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if h then
			h.Died:Once(function()
				task.wait(Players.RespawnTime)
				if player.Parent == Players then player:LoadCharacterAsync() end
			end)
		end
	end)
	player:LoadCharacterAsync()
end

Data.start(function(s)
	Shop.join(s)
	Rewards.join(s)
	if Data.get(s.player) ~= s then return end
	if not Yards.assign(s) then
		s.player:Kick(Strings.get(s.lang, "full"))
		return
	end
	Yards.render(s)
	characters(s.player)
	Track.step(s, 1)
	Thieves.sendAll(s.player)
	Guards.sendAll(s.player)
end, function(s)
	Steal.leave(s)
	Thieves.leave(s)
	Boards.save(s)
	Yards.release(s)
end)
