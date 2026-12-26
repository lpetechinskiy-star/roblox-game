--!strict
-- Puts any imported model into the world with the right size, material and colour.
-- Meshes live in ReplicatedStorage.Assets.<Thieves|Guards|Loot|World> exactly as the importer named them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = require(script.Parent.Assets)

local Spawner = {}
-- If every model turns out to face backwards after import, set this to math.pi. Nothing else needs changing.
Spawner.IMPORT_YAW = 0

local cache: { [string]: BasePart } = {}
local warned = false
-- Returns a fresh copy of an imported mesh, or a plain block while the models are not imported yet.
local function copy(name: string): BasePart
	local found = cache[name]
	if not found then
		local item = ReplicatedStorage:WaitForChild("Assets"):FindFirstChild(name, true)
		if item and item:IsA("MeshPart") then
			found = item
			cache[name] = item
		else
			if not warned then
				warned = true
				warn("Models are not imported yet: import the 4 files from models/ into ReplicatedStorage.Assets. First missing: " .. name)
			end
			return Instance.new("Part")
		end
	end
	return found:Clone() :: BasePart
end

local function place(part: BasePart, origin: CFrame, k: number, sx: number, sy: number, sz: number, cx: number, cy: number, cz: number)
	part.Size = Vector3.new(sx, sy, sz) * k
	part.CFrame = origin * CFrame.new(cx * k, cy * k, cz * k) * CFrame.Angles(0, Spawner.IMPORT_YAW, 0)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
end

-- Pivot of every model is on the ground, in the middle, front = +Z of the origin.
local function finish(model: Model, origin: CFrame, parent: Instance?): Model
	model.WorldPivot = origin
	model.Parent = parent
	return model
end

function Spawner.character(name: string, origin: CFrame, scale: number?, parent: Instance?): Model
	local d = Assets.Characters[name]
	assert(d, "Unknown character " .. name)
	local model = Instance.new("Model")
	model.Name = name
	local part = copy(name)
	place(part, origin, Assets.UNIT * (scale or 1), d[1], d[2], d[3], d[4], d[5], d[6])
	part.Parent = model
	model.PrimaryPart = part
	part.PivotOffset = part.CFrame:ToObjectSpace(origin) -- WorldPivot is ignored when there is a PrimaryPart
	return finish(model, origin, parent)
end

function Spawner.prop(name: string, origin: CFrame, scale: number?, parent: Instance?): Model
	local list = Assets.Props[name]
	assert(list, "Unknown prop " .. name)
	local model = Instance.new("Model")
	model.Name = name
	for _, d in list do
		local part = copy(d[1])
		place(part, origin, Assets.UNIT * (scale or 1), d[2], d[3], d[4], d[5], d[6], d[7])
		if part:IsA("MeshPart") then part.TextureID = "" end
		part.Material = (Enum.Material :: any)[d[8]]
		part.Color = Color3.fromHex(d[9])
		part.Reflectance = d[10]
		part.Transparency = d[11]
		part.CastShadow = d[11] == 0 and d[8] ~= "Neon"
		part.Parent = model
	end
	return finish(model, origin, parent)
end

return Spawner
