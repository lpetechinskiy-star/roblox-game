--!strict
-- Client entry: starts the controllers in order.
if not game:IsLoaded() then game.Loaded:Wait() end
game:GetService("ReplicatedStorage"):WaitForChild("Assets")
for _, name in { "SoundController", "UIController", "SeedsController", "AlbumController", "ShopController", "HudController", "InfoController", "ThiefController", "GuardController", "LabelController", "RevealController", "ArrowController", "PromptController", "LightController", "LifeController", "StateController" } do
	local controller = (require :: any)(script:WaitForChild(name))
	controller.start()
end
