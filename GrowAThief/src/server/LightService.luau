--!strict
-- Applies Theme.Light. The night of the event is tweened on clients.
local Lighting = game:GetService("Lighting")
local Theme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Theme)
local LightService = {}
function LightService.apply()
	for class, props in Theme.Light :: any do
		local target: any = Lighting
		if class ~= "Lighting" then
			local parent: Instance = if class == "Clouds" then workspace.Terrain else Lighting
			target = parent:FindFirstChildOfClass(class)
			if not target then
				target = Instance.new(class)
				target.Parent = parent
			end
		end
		for key, value in props do target[key] = value end
	end
end
return LightService
