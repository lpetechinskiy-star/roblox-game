-- ModuleScript: ServerScriptService/World
-- Everything visual: island, plots, houses, crane, crates.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local World = {}
local RGB, V, CF, ANG = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local BLACK, WHITE = Color3.new(), RGB(244, 240, 230)
local WOOD, STEEL, YELLOW = RGB(140, 96, 62), RGB(78, 84, 100), RGB(240, 172, 38)

local function part(parent, size, cf, color, material, shape)
	local p = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	if shape and shape ~= "Wedge" then p.Shape = Enum.PartType[shape] end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function text(parent, value, color)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.92, 0.88)
	t.Position = UDim2.fromScale(0.04, 0.06)
	t.Text = value
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.Parent = parent
	return t
end

local function surfaceText(target, value, color)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.Parent = target
	return text(g, value, color)
end

local map = Instance.new("Folder")
map.Name = "Map"
map.Parent = workspace
World.map = map

---------------------------------------------------------------- light and sky
for _, name in { "Baseplate", "SpawnLocation" } do
	local old = workspace:FindFirstChild(name)
	if old then old:Destroy() end
end
for _, fx in Lighting:GetChildren() do
	if fx:IsA("PostEffect") or fx:IsA("Atmosphere") then fx:Destroy() end
end
Lighting.ClockTime = 15.2
Lighting.GeographicLatitude = 28
Lighting.Brightness = 2.2
Lighting.ExposureCompensation = 0
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.7
Lighting.Ambient = RGB(92, 92, 112)
Lighting.OutdoorAmbient = RGB(118, 120, 140)
Lighting.ShadowSoftness = 0.15
local air = Instance.new("Atmosphere")
air.Density = 0.24
air.Haze = 1
air.Glare = 0
air.Color = RGB(200, 220, 240)
air.Decay = RGB(120, 150, 190)
air.Parent = Lighting
local grade = Instance.new("ColorCorrectionEffect")
grade.Saturation = 0.14
grade.Contrast = 0.06
grade.Parent = Lighting

---------------------------------------------------------------- island
local function disc(r, top, thick, color, material, x, z)
	return part(map, V(thick, r * 2, r * 2), CF(x or 0, top - thick / 2, z or 0) * ANG(0, 0, math.pi / 2), color, material, "Cylinder")
end
disc(140, 0, 4, RGB(104, 176, 78), M.Grass)
disc(137, -4, 8, RGB(134, 96, 66), M.Ground)
for i, r in { 126, 104, 76, 44, 18 } do
	disc(r, -12 - (i - 1) * 14, 14, RGB(128, 122, 130):Lerp(BLACK, i * 0.05), M.Slate)
end
disc(50, 0.15, 0.6, RGB(74, 78, 90), M.Asphalt)
disc(41, 0.4, 0.8, RGB(232, 226, 212), M.Concrete)
disc(39.5, 0.5, 0.8, RGB(206, 188, 160), M.Pavement)
disc(15, 0.65, 0.8, RGB(196, 96, 70), M.Brick)
for i = 1, 32 do -- road dashes
	part(map, V(3.6, 0.1, 0.5), ANG(0, math.rad(i * 11.25 + 5.6), 0) * CF(0, 0.16, -45.6), WHITE)
end
for i = 1, 24 do -- invisible border
	part(map, V(38, 90, 1), ANG(0, math.rad(i * 15), 0) * CF(0, 40, -138), WHITE).Transparency = 1
end

local function ball(parent, d, cf, color, material)
	local b = part(parent, V(d, d, d), cf, color, material, "Ball")
	return b
end

local LEAVES = { RGB(86, 158, 66), RGB(112, 178, 72), RGB(66, 138, 74) }
local function tree(cf, s, i)
	part(map, V(1.5, 8, 1.5) * s, cf * CF(0, 4 * s, 0), WOOD, M.Wood)
	ball(map, 9 * s, cf * CF(0, 10 * s, 0), LEAVES[i % 3 + 1], M.LeafyGrass)
	ball(map, 6.5 * s, cf * CF(3 * s, 8 * s, 1.5 * s), LEAVES[(i + 1) % 3 + 1], M.LeafyGrass)
	ball(map, 6 * s, cf * CF(-2.8 * s, 8.4 * s, -1.5 * s), LEAVES[(i + 2) % 3 + 1], M.LeafyGrass)
end
local FLOWERS = { RGB(240, 96, 110), RGB(250, 200, 70), RGB(170, 120, 230) }
local function bush(cf, i)
	ball(map, 4, cf * CF(0, 1, 0), LEAVES[i % 3 + 1], M.LeafyGrass)
	ball(map, 3, cf * CF(2, 0.7, 0.6), LEAVES[(i + 1) % 3 + 1], M.LeafyGrass)
	for k = -1, 1 do
		ball(map, 0.7, cf * CF(k * 1.1, 2.5 - math.abs(k) * 0.5, -1.1), FLOWERS[(i + k) % 3 + 1])
	end
end
for i = 1, 30 do
	local wobble = math.sin(i * 7.3)
	tree(ANG(0, math.rad(i * 12 + wobble * 3), 0) * CF(0, 0, -116 - wobble * 11), 1 + math.cos(i * 3.1) * 0.28, i)
end
for i = 1, 8 do -- gaps between plots
	local gap = ANG(0, math.rad(i * 45 + 22.5), 0)
	bush(gap * CF(0, 0, -57), i)
	tree(gap * CF(0, 0, -88), 1.15, i)
	local rock = part(map, V(6, 4, 5), gap * CF(7, 0.8, -100) * ANG(0.3, i, 0.2), RGB(140, 138, 146), M.Slate)
	rock.Name = "Rock"
	-- street lamp
	part(map, V(0.6, 11, 0.6), gap * CF(0, 5.8, -39), STEEL, M.Metal)
	part(map, V(2.2, 0.5, 2.2), gap * CF(0, 12.6, -39), STEEL, M.Metal)
	ball(map, 1.7, gap * CF(0, 11.8, -39), RGB(255, 226, 160), M.Glass)
end
-- clouds and small floating islands
for i = 1, 16 do
	local c = ANG(0, math.rad(i * 22.5), 0) * CF(0, -26 + math.sin(i * 5) * 12, -185 - math.cos(i * 4) * 22)
	for k = -1, 1 do
		local b = ball(map, 30 - math.abs(k) * 9, c * CF(k * 17, -math.abs(k) * 3, 0), RGB(250, 252, 255))
		b.Transparency = 0.12
		b.CastShadow = false
		b.CanCollide = false
	end
end
for i = 1, 4 do
	local c = ANG(0, math.rad(i * 90 + 40), 0) * CF(0, 6 + i * 7, -225)
	disc(16, c.Y, 3, RGB(104, 176, 78), M.Grass, c.X, c.Z)
	disc(14, c.Y - 3, 8, RGB(134, 96, 66), M.Ground, c.X, c.Z)
	disc(8, c.Y - 11, 8, RGB(118, 112, 120), M.Slate, c.X, c.Z)
	tree(CF(c.X, c.Y, c.Z), 1.5, i)
end

-- Smiling brick in a hard hat
local function mascot(cf, s, color, hat)
	local function add(size, offset, col, mat, shape, turn)
		return part(map, size * s, cf * CF(offset * s) * (turn or CF()), col, mat, shape)
	end
	add(V(9, 6, 5), V(0, 4.6, 0), color, M.Brick)
	for _, x in { -1.9, 1.9 } do
		add(V(2.6, 2.6, 2.6), V(x, 5.5, -1.9), WHITE, nil, "Ball")
		add(V(1.3, 1.3, 1.3), V(x * 0.85, 5.4, -2.75), RGB(26, 26, 34), nil, "Ball")
		add(V(1.6, 1.8, 2.6), V(x, 0.9, -0.4), RGB(60, 64, 82))
	end
	add(V(3.4, 0.6, 0.3), V(0, 3.2, -2.55), RGB(70, 26, 26))
	add(V(1, 0.5, 0.35), V(0.5, 3.35, -2.6), WHITE)
	add(V(6.4, 6.4, 6.4), V(0, 7.7, 0.9), hat, nil, "Ball")
	add(V(0.5, 8, 8), V(0, 7.9, 0.2), hat, nil, "Cylinder", ANG(0, 0, math.pi / 2))
end
mascot(ANG(0, math.rad(22.5), 0) * CF(0, 0.5, -26), 1, RGB(206, 92, 66), YELLOW)
mascot(ANG(0, math.rad(202.5), 0) * CF(0, 0.5, -26), 1, RGB(190, 120, 84), RGB(70, 150, 220))

---------------------------------------------------------------- crane
local MAST = 58
part(map, V(12, 2, 12), CF(0, 1.4, 0), RGB(170, 172, 180), M.Concrete)
for _, x in { -2.6, 2.6 } do
	for _, z in { -2.6, 2.6 } do
		part(map, V(0.8, MAST, 0.8), CF(x, 2.4 + MAST / 2, z), YELLOW, M.Metal)
	end
end
for level = 0, 7 do
	local y = 2.4 + level * 7.25
	for side = 0, 3 do
		local cf = CF(0, y, 0) * ANG(0, side * math.pi / 2, 0)
		part(map, V(5.2, 0.45, 0.45), cf * CF(0, 0.4, -2.6), YELLOW, M.Metal)
		part(map, V(0.4, 8.7, 0.4), cf * CF(0, 3.7, -2.6) * ANG(0, 0, level % 2 == 0 and 0.62 or -0.62), YELLOW, M.Metal)
	end
end
for side = 0, 3 do
	local board = part(map, V(11, 4, 0.4), ANG(0, side * math.pi / 2 + math.pi / 8, 0) * CF(0, 13, -5), RGB(40, 46, 70))
	surfaceText(board, "КЛАДИ КИРПИЧ", RGB(255, 196, 70))
end

local crane = Instance.new("Model")
crane.Name = "Crane"
local CRANE_CF = CF(0, 2.4 + MAST + 1, 0)
local craneRoot = part(crane, V(7, 2, 7), CRANE_CF, STEEL, M.Metal)
craneRoot.Name = "Root"
crane.PrimaryPart = craneRoot
local BOOM = 36 -- drop distance from the mast
do
	-- Welded to the root, so tweening the root turns the whole crane
	local function add(size, cf, color, material)
		local p = part(crane, size, CRANE_CF * cf, color, material or M.Metal)
		p.CanCollide = false
		p.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = craneRoot, p, p
		p.Anchored = false
	end
	add(V(4, 5, 5), CF(4.4, 2, -2), RGB(236, 240, 246), M.SmoothPlastic)
	add(V(3, 2.6, 0.2), CF(4.4, 2.6, -4.55), RGB(90, 160, 210), M.Glass)
	for _, x in { -1.5, 1.5 } do
		add(V(0.6, 0.6, 58), CF(x, 1.6, -11), YELLOW)
	end
	add(V(0.6, 0.6, 38), CF(0, 5, -20), YELLOW)
	for i = 0, 9 do
		local z = -3 - i * 3.9
		add(V(3.4, 0.35, 0.35), CF(0, 1.6, z), YELLOW)
		for _, x in { -0.8, 0.8 } do
			add(V(0.35, 3.8, 0.35), CF(x, 3.3, z) * ANG(0, 0, x > 0 and 0.42 or -0.42), YELLOW)
		end
	end
	add(V(1, 9, 1), CF(0, 5, 1), YELLOW)
	add(V(0.25, 0.25, 21), CF(0, 7.4, -9.6) * ANG(-0.2, 0, 0), STEEL)
	add(V(5, 5, 5), CF(0, -1, 15), RGB(150, 152, 160), M.Concrete)
	add(V(2.6, 0.8, 2.6), CF(0, 1, -BOOM), STEEL)
	add(V(0.25, 14, 0.25), CF(0, -6, -BOOM), STEEL)
	add(V(1.4, 1.2, 1.4), CF(0, -13, -BOOM), RGB(214, 70, 60))
end
crane.Parent = map

---------------------------------------------------------------- crates
local CRATES = {
	common = { RGB(186, 128, 76), "ЯЩИК" },
	gold = { RGB(240, 184, 48), "ЗОЛОТОЙ ЯЩИК" },
	diamond = { RGB(96, 200, 236), "АЛМАЗНЫЙ ЯЩИК" },
}
-- Turns the crane, drops a crate from the hook. onLand(crateRoot) runs when it hits the ground.
function World.dropCrate(kind, angle, onLand)
	TweenService:Create(craneRoot, TweenInfo.new(4, Enum.EasingStyle.Sine), { CFrame = CRANE_CF * ANG(0, angle, 0) }):Play()
	task.wait(4.2)
	local color, title = CRATES[kind][1], CRATES[kind][2]
	local start = ANG(0, angle, 0) * CF(0, 44, -BOOM)
	local m = Instance.new("Model")
	m.Name = "Crate"
	local root = part(m, V(4.4, 4.4, 4.4), start, color, kind == "common" and M.WoodPlanks or M.Metal)
	m.PrimaryPart = root
	local trim = color:Lerp(BLACK, 0.4)
	for _, a in { -2.1, 2.1 } do
		for _, b in { -2.1, 2.1 } do
			for axis, size in { V(0.7, 4.9, 0.7), V(4.9, 0.7, 0.7), V(0.7, 0.7, 4.9) } do
				local offset = axis == 1 and V(a, 0, b) or axis == 2 and V(0, a, b) or V(a, b, 0)
				local p = part(m, size, start * CF(offset), trim, M.Wood)
				p.CanCollide = false
				p.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1, weld.Parent = root, p, p
				p.Anchored = false
			end
		end
	end
	local glow = Instance.new("Highlight")
	glow.FillTransparency = 1
	glow.OutlineColor = color
	glow.Parent = m
	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromOffset(150, 26)
	tag.StudsOffsetWorldSpace = V(0, 5, 0)
	tag.AlwaysOnTop = true
	tag.Parent = root
	text(tag, title, color:Lerp(Color3.new(1, 1, 1), 0.35)).TextStrokeTransparency = 0.2
	m.Parent = map
	TweenService:Create(root, TweenInfo.new(1.6, Enum.EasingStyle.Bounce), { CFrame = ANG(0, angle, 0) * CF(0, 2.9, -BOOM) }):Play()
	onLand(root, m)
end

---------------------------------------------------------------- plots
World.plots = {}
local ACCENTS = {
	RGB(214, 72, 64), RGB(236, 132, 44), RGB(66, 152, 220), RGB(92, 176, 84),
	RGB(150, 100, 214), RGB(224, 96, 156), RGB(44, 172, 166), RGB(92, 104, 200),
}
for i, accent in ACCENTS do
	local f = Instance.new("Folder")
	f.Name = "Plot" .. i
	f.Parent = map
	-- Plots stand in a circle; local -Z looks at the center
	local cf = ANG(0, math.rad(i * 45), 0) * CF(0, 0, 75)
	part(f, V(38, 0.8, 44), cf * CF(0, 0.2, 0), RGB(222, 216, 204), M.Concrete)
	part(f, V(36, 0.8, 42), cf * CF(0, 0.3, 0), RGB(122, 190, 86), M.Grass)
	part(f, V(20, 0.8, 20), cf * CF(0, 0.4, 7), RGB(186, 184, 190), M.Cobblestone)
	for k = 0, 5 do -- path to the door
		part(f, V(5.4, 0.8, 3), cf * CF(0, 0.42, -4.8 - k * 3.4), RGB(214, 190, 156), M.Limestone)
	end
	-- fence: accent posts with caps, white rails
	local function rail(len, at)
		for _, y in { 1.7, 2.9 } do
			part(f, V(len, 0.45, 0.3), at * CF(0, y, 0), WHITE, M.Wood)
		end
	end
	local function posts(count, from, step)
		for k = 0, count - 1 do
			local at = cf * CF(from + step * k)
			part(f, V(0.9, 3.4, 0.9), at * CF(0, 2.2, 0), accent, M.Wood)
			part(f, V(1.2, 0.4, 1.2), at * CF(0, 4.1, 0), WHITE)
		end
	end
	for _, x in { -18, 18 } do
		rail(42, cf * CF(x, 0, 0) * ANG(0, math.pi / 2, 0))
		posts(6, V(x, 0, -21), V(0, 0, 8.4))
		rail(12, cf * CF(x * 2 / 3, 0, -21))
	end
	rail(36, cf * CF(0, 0, 21))
	posts(3, V(-9, 0, 21), V(9, 0, 0))
	-- gate with a name board
	for _, x in { -6, 6 } do
		part(f, V(1.8, 10, 1.8), cf * CF(x, 5.4, -21), RGB(196, 92, 68), M.Brick)
		part(f, V(2.4, 0.6, 2.4), cf * CF(x, 10.6, -21), WHITE, M.Concrete)
		ball(f, 1.6, cf * CF(x, 11.6, -21), accent)
	end
	local board = part(f, V(13, 3.4, 0.7), cf * CF(0, 9, -21), accent, M.Wood)
	local boardText = surfaceText(board, "СВОБОДНО")
	-- brick pallet and cement mixer
	part(f, V(5, 0.5, 4), cf * CF(13, 1, -13), WOOD, M.WoodPlanks)
	for layer = 0, 2 do
		for k = -1, 1 do
			part(f, V(1.45, 0.9, 3.4 - layer * 0.4), cf * CF(13 + k * 1.55, 1.75 + layer * 0.95, -13), RGB(198, 88, 64):Lerp(BLACK, (k + layer) % 2 * 0.12), M.Brick)
		end
	end
	local mixer = cf * CF(-13, 0.7, -13)
	part(f, V(0.6, 3.4, 3), mixer * CF(1.6, 1.7, 0), STEEL, M.Metal)
	part(f, V(0.6, 3.4, 3), mixer * CF(-1.6, 1.7, 0), STEEL, M.Metal)
	part(f, V(3.6, 3, 3), mixer * CF(0, 3.6, 0) * ANG(0, 0.4, 0.5), YELLOW, M.Metal, "Cylinder")
	part(f, V(0.5, 2, 2), mixer * CF(0, 3.6, 0) * ANG(0, 0.4, 0.5) * CF(1.7, 0, 0), RGB(90, 92, 102), M.Concrete, "Cylinder")

	local pad = Instance.new("SpawnLocation")
	pad.Anchored = true
	pad.Size = V(5, 0.3, 5)
	pad.CFrame = cf * CF(0, 0.9, -15) * ANG(0, math.pi, 0)
	pad.Color = accent
	pad.Material = M.SmoothPlastic
	pad.TopSurface = Enum.SurfaceType.Smooth
	pad.Neutral = true -- RespawnLocation picks the right pad for each player
	pad.Duration = 0
	pad.Parent = f

	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromScale(17, 5)
	tag.StudsOffsetWorldSpace = V(0, 6.6, 0)
	tag.MaxDistance = 300
	tag.Parent = board
	local sign = text(tag, "")
	sign.TextStrokeTransparency = 0.25
	local house = Instance.new("Folder")
	house.Name = "House"
	house.Parent = f
	World.plots[i] = { house = house, houseCf = cf * CF(0, 0.8, 7), spawn = pad, sign = sign, board = boardText, accent = accent }
end

---------------------------------------------------------------- house
local FLOOR_H, SLAB_H, HOUSE_W = 6.2, 0.6, 16
local WALL_H, WALL_W = FLOOR_H - SLAB_H, HOUSE_W - 1
local ROWS = 6
local ROW_H = WALL_H / ROWS
local DOOR = 2 -- half width; door is 5 rows high

-- Running bond: odd rows are shifted by half a brick
local function layout(hasDoor)
	local out, w = {}, WALL_W / 4
	for row = 0, ROWS - 1 do
		local x = row % 2 == 0 and -WALL_W / 2 or -WALL_W / 2 - w / 2
		while x < WALL_W / 2 - 0.01 do
			local a, b = math.max(x, -WALL_W / 2), math.min(x + w, WALL_W / 2)
			if hasDoor and row < 5 then
				if a < -DOOR then b = math.min(b, -DOOR) elseif b > DOOR then a = math.max(a, DOOR) else b = a end
			end
			if b - a > 0.2 then table.insert(out, { a, b, row }) end
			x += w
		end
	end
	return out
end
local PLAIN, WITH_DOOR = layout(false), layout(true)
local MEME_COLORS = { RGB(232, 88, 150), RGB(90, 180, 230), RGB(250, 200, 70), RGB(130, 200, 100) }

local function floorOf(i)
	return (i - 1) // Config.WallsPerFloor + 1
end

-- Center of wall i. Four walls form a pinwheel, so corners never overlap.
local function wallCf(plot, i)
	return plot.houseCf
		* CF(0, (floorOf(i) - 1) * FLOOR_H + SLAB_H + WALL_H / 2, 0)
		* ANG(0, (i - 1) % Config.WallsPerFloor * math.pi / 2, 0)
		* CF(-0.5, 0, -(HOUSE_W - 1) / 2)
end

local function drawSlab(plot, floor)
	local name = "Slab" .. floor
	if plot.house:FindFirstChild(name) then return end
	local m = Instance.new("Model")
	m.Name = name
	local cf = plot.houseCf * CF(0, (floor - 1) * FLOOR_H + SLAB_H / 2, 0)
	part(m, V(HOUSE_W + 1.2, SLAB_H, HOUSE_W + 1.2), cf, floor == 1 and RGB(150, 150, 160) or WHITE, floor == 1 and M.Cobblestone or M.Concrete)
	if floor > 1 then
		part(m, V(HOUSE_W + 0.7, 0.3, HOUSE_W + 0.7), cf * CF(0, -0.42, 0), plot.accent)
	end
	m.Parent = plot.house
end

-- Shows the first `fraction` of the bricks; call again to add more
function World.growWall(plot, i, id, fraction)
	local name = "Wall" .. i
	local m = plot.house:FindFirstChild(name)
	if not m then
		drawSlab(plot, floorOf(i))
		m = Instance.new("Model")
		m.Name = name
		m.Parent = plot.house
	end
	local info = Config.Walls[id]
	local cf = wallCf(plot, i)
	local bricks = i == 1 and WITH_DOOR or PLAIN
	for n = #m:GetChildren() + 1, math.floor(#bricks * fraction + 0.001) do
		local b = bricks[n]
		local color = id == "meme" and MEME_COLORS[(n * 7 + i) % 4 + 1] or info.color:Lerp(n % 3 == 0 and BLACK or WHITE, (n * 5 % 4) * 0.05)
		local p = part(m, V(b[2] - b[1] - 0.12, ROW_H - 0.12, 1.2),
			cf * CF((b[1] + b[2]) / 2, (b[3] + 0.5) * ROW_H - WALL_H / 2, 0), color, info.material)
		p.Name = "Brick"
		p.CanCollide = false
		p.CastShadow = false
		p.Reflectance = info.shine or 0
	end
	return m
end

function World.finishWall(plot, i, id)
	local m = World.growWall(plot, i, id, 1)
	local cf = wallCf(plot, i)
	local mortar = Config.Walls[id].color:Lerp(WHITE, 0.55)
	local function window(x, y)
		part(m, V(3.4, 3.2, 0.4), cf * CF(x, y, -0.6), WHITE, M.Wood)
		part(m, V(2.7, 2.5, 0.3), cf * CF(x, y, -0.7), RGB(112, 176, 214), M.Glass).Reflectance = 0.15
		part(m, V(0.2, 2.5, 0.3), cf * CF(x, y, -0.78), WHITE, M.Wood)
		part(m, V(2.7, 0.2, 0.3), cf * CF(x, y + 0.2, -0.78), WHITE, M.Wood)
		part(m, V(3.8, 0.7, 1), cf * CF(x, y - 1.8, -1), WOOD, M.WoodPlanks)
		for k = -1, 1 do
			ball(m, 0.9, cf * CF(x + k * 1.1, y - 1.35, -1.05), k == 0 and FLOWERS[i % 3 + 1] or LEAVES[1], k ~= 0 and M.LeafyGrass or nil)
		end
	end
	if i == 1 then -- open doorway, so nobody gets locked inside
		for _, x in { -1, 1 } do
			local w = WALL_W / 2 - DOOR
			part(m, V(w, WALL_H, 0.9), cf * CF(x * (DOOR + w / 2), 0, 0), mortar, M.Concrete)
			part(m, V(0.5, ROW_H * 5, 1.6), cf * CF(x * (DOOR + 0.1), -ROW_H / 2, 0), WHITE, M.Wood)
			window(x * 4.8, 0.3)
		end
		part(m, V(DOOR * 2, ROW_H, 0.9), cf * CF(0, WALL_H / 2 - ROW_H / 2, 0), mortar, M.Concrete)
		part(m, V(5.4, 0.5, 2.6), cf * CF(0, WALL_H / 2 - ROW_H, -1.2) * ANG(-0.25, 0, 0), plot.accent, M.RoofShingles)
		return
	end
	part(m, V(WALL_W, WALL_H, 0.9), cf, mortar, M.Concrete)
	if id == "meme" then
		part(m, V(12.6, 3.6, 0.3), cf * CF(0, 0, -0.65), RGB(50, 34, 70))
		surfaceText(part(m, V(12, 3, 0.3), cf * CF(0, 0, -0.75), RGB(255, 222, 84)), Config.Memes[(i - 1) % #Config.Memes + 1], RGB(50, 34, 70))
	else
		window(-3.8, 0.2)
		window(3.8, 0.2)
	end
end

function World.removeWall(plot, i)
	local m = plot.house:FindFirstChild("Wall" .. i)
	if m then m:Destroy() end
end

-- The roof sits on complete floors; raised = lifted on posts over the floor in progress
function World.drawRoof(plot, floors, raised)
	local old = plot.house:FindFirstChild("Roof")
	if old then old:Destroy() end
	if floors < 1 then return end
	local m = Instance.new("Model")
	m.Name = "Roof"
	local top = floors * FLOOR_H
	if raised then
		for _, x in { -6.2, 6.2 } do
			for _, z in { -6.2, 6.2 } do
				part(m, V(0.9, FLOOR_H, 0.9), plot.houseCf * CF(x, top + FLOOR_H / 2, z), WOOD, M.Wood)
			end
		end
		top += FLOOR_H
	end
	local w, h = HOUSE_W + 1, 8
	part(m, V(w + 1.4, 0.6, w + 1.4), plot.houseCf * CF(0, top + 0.3, 0), WHITE, M.Concrete)
	local cf = plot.houseCf * CF(0, top + 0.6 + h / 2, 0)
	local slope, tilt = math.sqrt(h * h + w * w / 4), math.atan2(h, w / 2)
	for side = 0, 1 do
		local at = cf * ANG(0, side * math.pi, 0)
		part(m, V(w, h, w / 2), at * CF(0, 0, -w / 4), RGB(238, 222, 190), M.WoodPlanks, "Wedge")
		for k = 0, 5 do -- overlapping shingle rows
			local t = (k + 0.45) / 6
			part(m, V(w + 2.4, 0.5, slope / 6 + 0.7), at * CF(0, -h / 2 + t * h + 0.3, -w / 2 + t * w / 2) * ANG(-tilt + 0.07, 0, 0),
				plot.accent:Lerp(BLACK, k % 2 * 0.12), M.RoofShingles)
		end
		-- attic window on the gable
		local gable = cf * ANG(0, side * math.pi + math.pi / 2, 0) * CF(0, -1.2, -w / 2)
		part(m, V(0.4, 3, 3), gable * ANG(0, math.pi / 2, 0), WHITE, M.Wood, "Cylinder")
		part(m, V(0.5, 2.3, 2.3), gable * ANG(0, math.pi / 2, 0), RGB(112, 176, 214), M.Glass, "Cylinder")
	end
	part(m, V(w + 2.8, 0.7, 1), cf * CF(0, h / 2 + 0.45, 0), plot.accent:Lerp(BLACK, 0.3), M.Wood)
	part(m, V(2.4, 7, 2.4), cf * CF(4.5, 2.2, 4), RGB(186, 84, 62), M.Brick)
	part(m, V(3, 0.7, 3), cf * CF(4.5, 6, 4), WHITE, M.Concrete)
	m.Parent = plot.house
end

return World
