--!strict
-- Events follow server time, so they are the same for everybody and survive rejoining.
-- Clients read the same clock; the server only announces and shows the rare thief on the counter.
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Logic = require(Shared.Logic)
local MapData = require(Shared.MapData)
local Net = require(Shared.Net)
local Spawner = require(Shared.Spawner)
local Tuning = require(Shared.Tuning)
local Data = require(script.Parent.DataService)
local Prompts = require(script.Parent.PromptService)

local EventService = {}
function EventService.start()
	local shop = Prompts.point(MapData.Doors.seedShop + Vector3.new(0, 2.5, -2), workspace)
	Prompts.add(shop, { text = "pBuySeeds", object = "oShop", distance = 11 })

	task.spawn(function()
		local said: { [string]: number } = {}
		local rare: Model?
		while true do
			task.wait(1)
			local now = Data.now()
			for _, e in Config.Events do
				local start, following = Logic.event(e, now)
				if following - now <= Tuning.announce and said[e.id] ~= following then
					said[e.id] = following
					Net.all("Note", "eSoon", { { event = e.id } }, "event")
				end
				if e.id ~= "sale" then continue end
				if start and not rare then
					local id = Logic.saleThief(start, e.every)
					local m = Spawner.character(Logic.Thieves[id].model, CFrame.new(MapData.Doors.seedShop + Vector3.new(0, 3.4, -4.2)), 0.6, workspace)
					m:SetAttribute("Label", id)
					CollectionService:AddTag(m, "Label")
					CollectionService:AddTag(m, "Idle")
					rare = m
					Net.all("Note", "eSale", { { thief = id }, Logic.clock(start + e.lasts - now) }, "event")
				elseif not start and rare then
					rare:Destroy()
					rare = nil
				end
			end
		end
	end)
end
return EventService
