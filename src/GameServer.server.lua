-- Script: ServerScriptService/GameServer
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = ReplicatedStorage
	return r
end
local ActionEvent = remote("Action")
local StateEvent = remote("State")
local NotifyEvent = remote("Notify")

local sessions = {} -- [player] = { data, plot, loaded, lastClick }
local plots = {}
local RGB = Color3.fromRGB

---------------------------------------------------------------- helpers
local function part(parent, size, cf, color, material, class)
	local p = Instance.new(class or "Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function label(parent, text, color)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.94, 0.94)
	t.Position = UDim2.fromScale(0.03, 0.03)
	t.Text = text
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.Parent = parent
	return t
end

---------------------------------------------------------------- map
local map = Instance.new("Folder")
map.Name = "Map"
map.Parent = workspace

local oldBase = workspace:FindFirstChild("Baseplate")
if oldBase then oldBase:Destroy() end
local oldSpawn = workspace:FindFirstChildOfClass("SpawnLocation")
if oldSpawn then oldSpawn:Destroy() end

-- Bright but not overexposed
Lighting.ClockTime = 14
Lighting.Brightness = 2
Lighting.ExposureCompensation = 0
Lighting.Ambient = RGB(110, 110, 120)
Lighting.OutdoorAmbient = RGB(125, 125, 135)
for _, fx in Lighting:GetChildren() do
	if fx:IsA("BloomEffect") or fx:IsA("SunRaysEffect") or fx:IsA("DepthOfFieldEffect") then
		fx.Enabled = false
	end
end

local function disc(radius, y, color, material)
	local p = part(map, Vector3.new(0.4, radius * 2, radius * 2), CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2), color, material)
	p.Shape = Enum.PartType.Cylinder
end
part(map, Vector3.new(320, 4, 320), CFrame.new(0, -2, 0), RGB(98, 172, 82), Enum.Material.Grass)
disc(50, -0.05, RGB(214, 190, 142))
disc(28, 0.05, RGB(196, 202, 212))
for _, w in { { 320, 1, 0, 160 }, { 320, 1, 0, -160 }, { 1, 320, 160, 0 }, { 1, 320, -160, 0 } } do
	local wall = part(map, Vector3.new(w[1], 80, w[2]), CFrame.new(w[3], 40, w[4]), RGB(255, 255, 255))
	wall.Transparency = 1
end
for i = 1, 24 do
	local spot = CFrame.Angles(0, math.rad(i * 15), 0) * CFrame.new(0, 0, -125)
	local h = 8 + (i % 3) * 2
	part(map, Vector3.new(2, h, 2), spot * CFrame.new(0, h / 2, 0), RGB(120, 82, 54), Enum.Material.Wood)
	part(map, Vector3.new(9, 8, 9), spot * CFrame.new(0, h + 3, 0), RGB(70, 146, 70), Enum.Material.Grass)
end
-- Giant brick with a face in the center
part(map, Vector3.new(14, 2, 10), CFrame.new(0, 1, 0), RGB(120, 126, 140), Enum.Material.Concrete)
part(map, Vector3.new(11, 7, 6), CFrame.new(0, 5.5, 0), RGB(200, 88, 64), Enum.Material.Brick)
for _, z in { -3.1, 3.1 } do
	for _, x in { -2.2, 2.2 } do
		part(map, Vector3.new(2.4, 2.4, 0.3), CFrame.new(x, 6.6, z), RGB(245, 245, 245))
		part(map, Vector3.new(1, 1, 0.5), CFrame.new(x, 6.4, z), RGB(25, 25, 30))
	end
	part(map, Vector3.new(4, 0.6, 0.3), CFrame.new(0, 3.9, z), RGB(25, 25, 30))
end

---------------------------------------------------------------- plots
local FLOOR_H, SLAB_H, HOUSE_W = 6, 0.4, 16
local WALL_H, WALL_W = FLOOR_H - SLAB_H, HOUSE_W - 1
local ROWS, COLS = 6, 4 -- bricks shown while a wall is growing

for i = 1, 8 do
	local folder = Instance.new("Folder")
	folder.Name = "Plot" .. i
	folder.Parent = map
	-- Plots stand in a circle; local -Z looks at the center
	local cf = CFrame.Angles(0, math.rad(i * 45), 0) * CFrame.new(0, 0, 75)
	part(folder, Vector3.new(38, 0.6, 44), cf * CFrame.new(0, 0.3, 0), RGB(178, 182, 190), Enum.Material.Concrete)
	local spawnPad = part(folder, Vector3.new(6, 0.4, 6), cf * CFrame.new(0, 0.7, -17) * CFrame.Angles(0, math.pi, 0), RGB(80, 160, 230), nil, "SpawnLocation")
	spawnPad.Neutral = true -- RespawnLocation picks the right pad for each player
	spawnPad.Duration = 0
	local post = part(folder, Vector3.new(1, 8, 1), cf * CFrame.new(-14, 4.6, -19), RGB(120, 82, 54), Enum.Material.Wood)
	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromScale(16, 6)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 7.5, 0)
	tag.MaxDistance = 260
	tag.Parent = post
	local sign = label(tag, "Свободно")
	sign.TextStrokeTransparency = 0.3
	local house = Instance.new("Folder")
	house.Name = "House"
	house.Parent = folder
	plots[i] = { house = house, houseCf = cf * CFrame.new(0, 0.6, 6), spawn = spawnPad, sign = sign, owner = nil }
end

---------------------------------------------------------------- house
local function floorOf(i)
	return (i - 1) // Config.WallsPerFloor + 1
end

-- Center of wall i. Four walls form a pinwheel, so corners never overlap.
local function wallCf(plot, i)
	local side = (i - 1) % Config.WallsPerFloor
	return plot.houseCf
		* CFrame.new(0, (floorOf(i) - 1) * FLOOR_H + SLAB_H + WALL_H / 2, 0)
		* CFrame.Angles(0, side * math.pi / 2, 0)
		* CFrame.new(-0.5, 0, -(HOUSE_W - 1) / 2)
end

local function drawSlab(plot, floor)
	local name = "Slab" .. floor
	if plot.house:FindFirstChild(name) then return end
	local slab = part(plot.house, Vector3.new(HOUSE_W + 0.8, SLAB_H, HOUSE_W + 0.8),
		plot.houseCf * CFrame.new(0, (floor - 1) * FLOOR_H + SLAB_H / 2, 0), RGB(222, 214, 198))
	slab.Name = name
end

local function drawWall(plot, i, id)
	drawSlab(plot, floorOf(i))
	local info = Config.Walls[id]
	local cf = wallCf(plot, i)
	local m = Instance.new("Model")
	m.Name = "Wall" .. i
	if i == 1 then -- real doorway, so nobody gets locked inside
		for _, x in { -4.75, 4.75 } do
			part(m, Vector3.new(5.5, WALL_H, 1), cf * CFrame.new(x, 0, 0), info.color, info.material)
		end
		part(m, Vector3.new(4, 0.8, 1), cf * CFrame.new(0, WALL_H / 2 - 0.4, 0), info.color, info.material)
	else
		part(m, Vector3.new(WALL_W, WALL_H, 1), cf, info.color, info.material)
	end
	if id == "meme" and i ~= 1 then
		local face = part(m, Vector3.new(13, 3, 0.3), cf * CFrame.new(0, 0, -0.55), RGB(255, 226, 90))
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 25
		gui.Parent = face
		label(gui, Config.Memes[(i - 1) % #Config.Memes + 1], RGB(50, 30, 60))
	else
		for _, x in { -4.75, 4.75 } do
			part(m, Vector3.new(3, 2.6, 0.3), cf * CFrame.new(x, 0.3, -0.45), RGB(150, 205, 235))
		end
	end
	m.Parent = plot.house
end

-- The wall under construction grows brick by brick
local function drawBuild(plot, data)
	local m = plot.house:FindFirstChild("Build")
	local b = data.build
	if not b then
		if m then m:Destroy() end
		return
	end
	local slot = table.find(data.walls, "") or #data.walls + 1
	if not m then
		drawSlab(plot, floorOf(slot))
		m = Instance.new("Model")
		m.Name = "Build"
		m.Parent = plot.house
	end
	local info = Config.Walls[b.id]
	local cf = wallCf(plot, slot)
	local w, h = WALL_W / COLS, WALL_H / ROWS
	for n = #m:GetChildren(), math.floor(b.laid / b.cost * ROWS * COLS) - 1 do
		local row, col = n // COLS, n % COLS
		local shade = (row + col) % 2 == 0 and 0 or 0.14
		local p = part(m, Vector3.new(w - 0.12, h - 0.12, 1),
			cf * CFrame.new((col + 0.5) * w - WALL_W / 2, (row + 0.5) * h - WALL_H / 2, 0),
			info.color:Lerp(Color3.new(), shade))
		p.CanCollide = false
	end
end

-- The roof sits on complete floors and rises on posts while the next floor is in progress
local function drawRoof(plot, data)
	local old = plot.house:FindFirstChild("Roof")
	if old then old:Destroy() end
	local floors = Config.floors(data)
	if floors < 1 then return end
	local m = Instance.new("Model")
	m.Name = "Roof"
	local top = floors * FLOOR_H
	if data.build or #data.walls > floors * Config.WallsPerFloor then
		for _, x in { -6.4, 6.4 } do
			for _, z in { -6.4, 6.4 } do
				part(m, Vector3.new(0.8, FLOOR_H, 0.8), plot.houseCf * CFrame.new(x, top + FLOOR_H / 2, z), RGB(120, 82, 54), Enum.Material.Wood)
			end
		end
		top += FLOOR_H
	end
	local w, h = HOUSE_W + 3, 7
	local cf = plot.houseCf * CFrame.new(0, top + h / 2, 0)
	local size, color = Vector3.new(w, h, w / 2), RGB(196, 62, 58)
	part(m, size, cf * CFrame.new(0, 0, -w / 4), color, nil, "WedgePart")
	part(m, size, cf * CFrame.new(0, 0, w / 4) * CFrame.Angles(0, math.pi, 0), color, nil, "WedgePart")
	part(m, Vector3.new(2, 6, 2), cf * CFrame.new(5, 2, 4), RGB(150, 70, 55), Enum.Material.Brick)
	m.Parent = plot.house
end

local function drawAll(s)
	s.plot.house:ClearAllChildren()
	for i, id in s.data.walls do
		if id ~= "" then drawWall(s.plot, i, id) end
	end
	drawBuild(s.plot, s.data)
	drawRoof(s.plot, s.data)
end

---------------------------------------------------------------- state
local function notify(player, text)
	NotifyEvent:FireClient(player, text)
end

local function push(player)
	local s = sessions[player]
	if not s then return end
	local d = s.data
	local floors, income = Config.floors(d), Config.income(d)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats["Этажи"].Value = floors
		stats["Кирпичи"].Value = math.floor(d.bricks)
		stats["Деньги"].Value = math.floor(d.money)
	end
	s.plot.sign.Text = player.DisplayName .. "\nЭтажей: " .. floors .. "\n+" .. Config.fmt(income) .. " 💰/с"
	StateEvent:FireClient(player, {
		bricks = d.bricks, money = d.money, gold = d.gold, diamond = d.diamond, tool = d.tool,
		walls = Config.wallCount(d), floors = floors, income = income, build = d.build,
	})
end

---------------------------------------------------------------- saving
local store
local storeOk, storeErr = pcall(function()
	store = DataStoreService:GetDataStore("LayBricks_v2")
end)
if not storeOk then warn("DataStore is unavailable:", storeErr) end

local function newData()
	-- build = { id, cost, laid } while a wall is growing
	return { bricks = 0, money = 0, gold = 0, diamond = 0, tool = 0, walls = {}, build = false }
end

local function retry(fn)
	local ok, result
	for i = 1, 3 do
		ok, result = pcall(fn)
		if ok then break end
		if i < 3 then task.wait(i) end
	end
	if not ok then warn("DataStore error:", result) end
	return ok, result
end

local saving = 0
local function save(player, s)
	if not s.loaded then return end -- never overwrite data that failed to load
	saving += 1
	retry(function()
		store:UpdateAsync(tostring(player.UserId), function()
			s.data.lastSeen = os.time()
			return s.data
		end)
	end)
	saving -= 1
end

---------------------------------------------------------------- actions
local actions = {}

function actions.brick(player, s)
	local now = os.clock()
	if now - s.lastClick < Config.ClickCooldown * 0.9 then return end -- small lag tolerance
	s.lastClick = now
	local d = s.data
	d.bricks += Config.Click * Config.toolMult(d.tool)
	if math.random() < Config.DiamondChance then
		d.diamond += 1
		notify(player, "Нашёл алмаз! 💎")
	elseif math.random() < Config.GoldChance then
		d.gold += 1
		notify(player, "Нашёл золотой кирпич! 🟨")
	end
end

-- Start a wall. Pressing the same material again cancels it with a full refund.
function actions.wall(player, s, id)
	local info = type(id) == "string" and Config.Walls[id]
	if not info then return end
	local d = s.data
	local old = d.build
	if (not old or old.id ~= id) and info.needs and d[info.needs] < 1 then
		return notify(player, info.needs == "gold" and "Нужен золотой кирпич 🟨: выпадает с кнопки" or "Нужен алмаз 💎: выпадает с кнопки")
	end
	if old then
		d.bricks += old.laid
		local needs = Config.Walls[old.id].needs
		if needs then d[needs] += 1 end
		d.build = false
		drawBuild(s.plot, d)
	end
	if not old or old.id ~= id then
		if info.needs then d[info.needs] -= 1 end
		d.build = { id = id, cost = Config.wallPrice(id, Config.wallCount(d)), laid = 0 }
		drawBuild(s.plot, d)
	end
	drawRoof(s.plot, d)
end

function actions.tool(player, s)
	local d = s.data
	local tool = Config.Tools[d.tool + 1]
	if not tool then return end
	if d.bricks < tool.price then return notify(player, "Не хватает кирпичей 🧱") end
	d.bricks -= tool.price
	d.tool += 1
	notify(player, tool.name .. ": кирпичи x" .. tool.mult)
end

function actions.reset(player, s)
	s.data = newData()
	drawAll(s)
	notify(player, "Начинаем с нуля")
end

ActionEvent.OnServerEvent:Connect(function(player, name, arg)
	local s = sessions[player]
	local fn = type(name) == "string" and actions[name]
	if not s or not fn then return end
	fn(player, s, arg)
	push(player)
end)

-- Move bricks from the stock into the growing wall
local function lay(player, s, dt)
	local d = s.data
	local b = d.build
	if not b then return end
	local amount = math.min(d.bricks, b.cost / Config.BuildTime * dt, b.cost - b.laid)
	d.bricks -= amount
	b.laid += amount
	if b.cost - b.laid > 1e-6 then return drawBuild(s.plot, d) end

	local before = Config.floors(d)
	local slot = table.find(d.walls, "") or #d.walls + 1
	d.walls[slot] = b.id
	d.build = false
	drawBuild(s.plot, d)
	drawWall(s.plot, slot, b.id)
	drawRoof(s.plot, d)
	local floors = Config.floors(d)
	if floors > before then
		notify(player, "Этаж " .. floors .. " готов! Доход: +" .. Config.fmt(Config.income(d)) .. " 💰/с")
	else
		notify(player, "Стена готова!")
	end
end

---------------------------------------------------------------- players
local function onJoin(player)
	local plot
	for _, p in plots do
		if not p.owner then
			plot = p
			break
		end
	end
	if not plot then
		player:Kick("Все участки заняты, зайди на другой сервер")
		return
	end
	plot.owner = player
	plot.sign.Text = "Загрузка..."
	player.RespawnLocation = plot.spawn
	if player.Character then
		player.Character:PivotTo(plot.spawn.CFrame + Vector3.new(0, 4, 0))
	end

	local ok, saved = false, nil
	if store then
		ok, saved = retry(function() return store:GetAsync(tostring(player.UserId)) end)
	end
	if player.Parent ~= Players then return end -- left while loading

	local data = newData()
	if ok and saved then
		for k in data do
			if saved[k] ~= nil then data[k] = saved[k] end
		end
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Этажи", "Кирпичи", "Деньги" } do
		local v = Instance.new("IntValue")
		v.Name = name
		v.Parent = stats
	end
	stats.Parent = player

	local s = { data = data, plot = plot, loaded = ok, lastClick = 0 }
	sessions[player] = s
	drawAll(s)
	if not ok then
		notify(player, "Сохранение недоступно: прогресс не запишется")
	elseif saved and saved.lastSeen then
		local away = math.clamp(os.time() - saved.lastSeen, 0, Config.OfflineCap)
		local gain = away * Config.Drip * Config.toolMult(data.tool)
		data.bricks += gain
		if away >= 60 then notify(player, "Пока тебя не было: +" .. Config.fmt(gain) .. " 🧱") end
	end
	push(player)
end

local function onLeave(player)
	local s = sessions[player]
	sessions[player] = nil
	for _, plot in plots do
		if plot.owner == player then
			plot.house:ClearAllChildren()
			plot.sign.Text = "Свободно"
			plot.owner = nil
		end
	end
	if s then save(player, s) end
end

Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(onLeave)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

game:BindToClose(function()
	for player, s in table.clone(sessions) do
		sessions[player] = nil
		task.spawn(save, player, s)
	end
	while saving > 0 do task.wait(0.1) end
end)

---------------------------------------------------------------- loops
task.spawn(function()
	while true do
		task.wait(60)
		for player, s in table.clone(sessions) do
			if sessions[player] == s then task.spawn(save, player, s) end
		end
	end
end)

while true do
	local dt = task.wait(0.25)
	for player, s in table.clone(sessions) do
		local d = s.data
		d.bricks += Config.Drip * Config.toolMult(d.tool) * dt
		d.money += Config.income(d) * dt
		lay(player, s, dt)
		push(player)
	end
end
