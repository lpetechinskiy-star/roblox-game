--!strict
-- Shared look of mutations and invisible tap areas.
local CollectionService = game:GetService("CollectionService")
local Look = {}

function Look.mutate(model: Model, mutation: string)
	for _, p in model:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		if mutation == "gold" then
			if p:IsA("MeshPart") then p.TextureID = "" end
			p.Material = Enum.Material.Metal
			p.Color = Color3.fromHex("C9982F")
			p.Reflectance = 0.18
		elseif mutation == "ghost" then
			p.Transparency = math.max(p.Transparency, 0.45)
			p.CastShadow = false
		elseif mutation == "rainbow" then
			CollectionService:AddTag(p, "Rainbow")
		end
	end
	if mutation == "ghost" and model.PrimaryPart then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex("BFD4E6")
		light.Range = 9
		light.Brightness = 0.7
		light.Shadows = false
		light.Parent = model.PrimaryPart
	end
end

-- Spawner parts ignore raycasts, so everything that can be tapped gets a box
function Look.hit(model: Model, kind: string, owner: number, id: string)
	local cf, size = model:GetBoundingBox()
	local box = Instance.new("Part")
	box.Name = "Hit"
	box.Anchored = true
	box.CanCollide = false
	box.CanTouch = false
	box.Transparency = 1
	box.CastShadow = false
	box.Size = size
	box.CFrame = cf
	box:SetAttribute("Kind", kind)
	box:SetAttribute("Owner", owner)
	box:SetAttribute("Id", id)
	box.Parent = model
	CollectionService:AddTag(box, "Hit")
end
return Look
