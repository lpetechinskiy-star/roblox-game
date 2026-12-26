--!strict
-- Builds the whole map from MapData. Run once in edit mode and save the place, or call from the server at start.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapData = require(Shared.MapData)
local Spawner = require(Shared.Spawner)
local Theme = require(Shared.Theme)

local LOOK: { [string]: { any } } = {
	Road = { Enum.Material.Asphalt, "4A4B4F" }, Curb = { Enum.Material.Concrete, "B0ACA2" }, Walk = { Enum.Material.Pavement, "A3988A" },
	Dash = { Enum.Material.SmoothPlastic, "DCD6CA" }, Zebra = { Enum.Material.SmoothPlastic, "DCD6CA" },
	Path = { Enum.Material.Cobblestone, "9A8D79" }, Plaza = { Enum.Material.Pavement, "ADA595" }, Bedground = { Enum.Material.Ground, "45301F" },
}
-- Collision boxes in studs {x, y, z}; everything else is walk-through decoration.
local SOLID: { [string]: Vector3 } = {
	Yard_House = Vector3.new(10.6, 9, 8.2), Kiosk = Vector3.new(8, 7, 6), Town_House = Vector3.new(12, 14, 9.6), Town_House_Mint = Vector3.new(12, 14, 9.6),
	Bank = Vector3.new(15.5, 13, 11), Villa = Vector3.new(17, 12, 11.5), Seed_Shop = Vector3.new(9.4, 7, 3), Fence = Vector3.new(4.5, 6, 0.5),
}

local MapBuilder = {}

function MapBuilder.build(): Folder
	local old = workspace:FindFirstChild("Map")
	if old then old:Destroy() end
	local map = Instance.new("Folder")
	map.Name = "Map"

	local terrain = workspace.Terrain
	terrain:Clear()
	terrain:SetMaterialColor(Enum.Material.Grass, Theme.World.grass)
	terrain:FillBlock(CFrame.new(87, -6, 0), Vector3.new(420, 12, 210), Enum.Material.Grass)

	for _, g in MapData.Ground do
		local look = LOOK[g[1]]
		local part = Instance.new("Part")
		part.Name = g[1]
		part.Anchored = true
		part.Size = Vector3.new(g[4], g[7], g[5])
		part.Position = Vector3.new(g[2], g[6] - g[7] / 2, g[3])
		part.Material = look[1]
		part.Color = Color3.fromHex(look[2])
		part.TopSurface = Enum.SurfaceType.Smooth
		part.CastShadow = false
		part.Parent = map
		if g[1] ~= "Dash" and g[1] ~= "Zebra" and g[1] ~= "Curb" then
			-- no grass blades under paving
			terrain:FillBlock(CFrame.new(g[2], -2, g[3]), Vector3.new(g[4], 4, g[5]), Enum.Material.Ground)
		end
	end

	for _, p in MapData.Props do
		local origin = CFrame.new(p[2], p[3], p[4]) * CFrame.Angles(0, math.rad(p[5]), 0)
		local model = Spawner.prop(p[1], origin, p[6], map)
		if p[1] == "Yard_Roof" then
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then
					part.Color = Theme.Yards[p[7]]
					part.Material = Enum.Material.RoofShingles
				end
			end
		elseif p[1] == "Street_Lamp" then
			local holder = Instance.new("Attachment")
			holder.Parent = model:FindFirstChildWhichIsA("BasePart")
			holder.WorldPosition = (origin * CFrame.new(0, 6.2 * p[6], 1.5 * p[6])).Position
			local light = Instance.new("PointLight")
			light.Color = Color3.fromHex("FFD08A")
			light.Range = 26
			light.Brightness = 1.6
			light.Enabled = false
			light.Parent = holder
			CollectionService:AddTag(light, "NightLight")
		end
		local box = SOLID[p[1]]
		if box then
			local wall = Instance.new("Part")
			wall.Name = "Collider"
			wall.Anchored = true
			wall.Transparency = 1
			wall.CastShadow = false
			wall.Size = box * p[6]
			wall.CFrame = origin * CFrame.new(0, box.Y * p[6] / 2, 0)
			wall.Parent = model
		end
	end
	map.Parent = workspace
	return map
end

return MapBuilder
