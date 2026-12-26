--!strict
-- Shop for Robux. Opens only by its button; cards without an id are hidden.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Theme = require(Shared.Theme)
local State = require(script.Parent.StateController)
local UI = require(script.Parent.UIController)

local Shop = {}
local U = Theme.UI
local panel: any
local buttons: { [string]: TextButton } = {}

function Shop.available(): boolean
	for _, list in { Config.Passes :: any, Config.Products :: any } do
		for _, item in list do
			if item.id > 0 then return true end
		end
	end
	return false
end
local function refresh()
	if not State.ready then return end
	for key, b in buttons do
		if State.data.passes[key] then
			b.Text = State.text("owned")
			UI.enable(b, false)
		end
	end
end
function Shop.toggle()
	if panel.isOpen then panel.close() else
		panel.open()
		refresh()
	end
end
function Shop.start()
	panel = UI.panel(760, 480, "center")
	panel.title.Text = State.text("shop")
	local list = UI.scroll(panel.body, UDim2.new(0.5, -6, 0, 178))
	for kind, items in { Pass = Config.Passes :: any, Product = Config.Products :: any } :: { [string]: any } do
		for i, item in items do
			if item.id <= 0 then continue end
			local isPass = kind == "Pass"
			local f = UI.make("Frame", { BackgroundColor3 = U.paper, BackgroundTransparency = 0.93, LayoutOrder = i + (if isPass then 0 else 10), Parent = list })
			UI.round(f)
			UI.text({ Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 28), FontFace = U.title, TextSize = 23, Text = State.name(item), Parent = f })
			UI.text({ Position = UDim2.fromOffset(14, 42), Size = UDim2.new(1, -28, 0, 44), TextSize = 16, TextColor3 = U.mute, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Text = State.text(item.key), Parent = f })
			local b = UI.button({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, math.min(UI.touch(), 78)), Text = "…" }, true, function()
				if State.data.passes and State.data.passes[item.key] then return end
				if isPass then
					MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.id)
				else
					MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.id)
				end
			end)
			b.Parent = f
			buttons[item.key] = b
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(item.id, if isPass then Enum.InfoType.GamePass else Enum.InfoType.Product)
				end)
				b.Text = (if ok and info.PriceInRobux then tostring(info.PriceInRobux) else tostring(item.robux)) .. " Robux"
				refresh()
			end)
		end
	end
	State.changed(refresh)
end
return Shop
