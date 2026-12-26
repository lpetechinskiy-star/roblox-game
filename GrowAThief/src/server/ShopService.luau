--!strict
-- Game passes and products. No random items are sold for Robux.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Logic = require(Shared.Logic)
local Net = require(Shared.Net)
local Tuning = require(Shared.Tuning)
local Data = require(script.Parent.DataService)
local Seeds = require(script.Parent.SeedService)
local Steal = require(script.Parent.StealService)
local Yards = require(script.Parent.YardService)

local ShopService = {}

local function applyPass(s: any, key: string)
	if key == "doubleCoins" then
		s.double = true
	elseif key == "extraBeds" and not s.d.passBeds then
		s.d.passBeds = true
		for _ = 1, 2 do
			if #s.d.beds < Config.Max.beds then table.insert(s.d.beds, { id = "", done = 0 }) end
		end
	end
	Data.touch(s, "passes", "income", "beds")
	if s.yard > 0 then Yards.render(s) end
end
function ShopService.join(s: any)
	for _, pass in Config.Passes do
		if pass.id > 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, s.player.UserId, pass.id)
			if ok and owns then applyPass(s, pass.key) end
		end
	end
end

local GRANT: { [string]: (any) -> () } = {
	growNow = function(s)
		-- Nothing is growing: the next seed hatches at once
		if not Seeds.growNow(s) then s.d.credits.growNow += 1 end
	end,
	lockYard = function(s) Steal.lock(s, Tuning.paidLock) end,
}

function ShopService.start()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
		local s = Data.get(player)
		if not s or not bought then return end
		for _, pass in Config.Passes do
			if pass.id == id and id > 0 then
				applyPass(s, pass.key)
				Net.tell(player, "Note", "thanks", {}, "good")
			end
		end
	end)
	MarketplaceService.ProcessReceipt = function(info)
		local player = Players:GetPlayerByUserId(info.PlayerId)
		local s = if player then Data.get(player) else nil
		if not s or not s.ready then return Enum.ProductPurchaseDecision.NotProcessedYet end
		for _, product in Config.Products do
			if product.id > 0 and product.id == info.ProductId then
				-- The receipt id is saved together with the effect, so a repeated call changes nothing
				if Logic.newReceipt(s.d.receipts, info.PurchaseId) then
					GRANT[product.key](s)
					Net.tell(s.player, "Note", "thanks", {}, "good")
				end
				s.profile:Save()
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end
return ShopService
