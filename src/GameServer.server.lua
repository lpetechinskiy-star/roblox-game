-- Script: ServerScriptService/GameServer
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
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

local sessions = {} -- [player] = { data, plot, loaded, lastMine }
local plots = {}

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

local function label(parent, text, size, pos, color)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos or UDim2.new()
	t.Text = text
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.Parent = parent
	return t
end

local function billboard(adornee, size, offset, distance)
	local b = Instance.new("BillboardGui")
	b.Size = size
	b.StudsOffsetWorldSpace = offset
	b.MaxDistance = distance
	b.Parent = adornee
	return b
end

---------------------------------------------------------------- map
local RGB = Color3.fromRGB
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

local BELT_HALF = 95
part(map, Vector3.new(300, 4, 300), CFrame.new(0, -2, 0), RGB(98, 172, 82), Enum.Material.Grass)
part(map, Vector3.new(40, 0.2, 220), CFrame.new(0, 0.1, 0), RGB(214, 190, 142))
part(map, Vector3.new(10, 1, BELT_HALF * 2 + 6), CFrame.new(0, 0.5, 0), RGB(62, 66, 78))
for _, x in { -5.5, 5.5 } do
	part(map, Vector3.new(1, 1.6, BELT_HALF * 2 + 6), CFrame.new(x, 0.8, 0), RGB(240, 190, 50))
end
for _, z in { -BELT_HALF - 3, BELT_HALF + 3 } do -- portals hide spawn/despawn
	part(map, Vector3.new(14, 11, 6), CFrame.new(0, 5.5, z), RGB(178, 78, 60), Enum.Material.Brick)
end
for _, w in { { 300, 1, 0, 150 }, { 300, 1, 0, -150 }, { 1, 300, 150, 0 }, { 1, 300, -150, 0 } } do
	local wall = part(map, Vector3.new(w[1], 60, w[2]), CFrame.new(w[3], 30, w[4]), RGB(255, 255, 255))
	wall.Transparency = 1
end
for i = -6, 6 do
	for _, x in { -115, 115 } do
		local h = 8 + (i % 3) * 2
		part(map, Vector3.new(2, h, 2), CFrame.new(x, h / 2, i * 20), RGB(120, 82, 54), Enum.Material.Wood)
		part(map, Vector3.new(9, 8, 9), CFrame.new(x, h + 3, i * 20), RGB(70, 146, 70), Enum.Material.Grass)
	end
end

-- Top-10 board
local boardPart = part(map, Vector3.new(26, 24, 1), CFrame.new(-28, 14, -118) * CFrame.Angles(0, math.pi, 0), RGB(44, 48, 62))
local boardGui = Instance.new("SurfaceGui")
boardGui.Face = Enum.NormalId.Front
boardGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
boardGui.PixelsPerStud = 25
boardGui.Parent = boardPart
label(boardGui, "🏆 САМЫЕ ВЫСОКИЕ ДОМА", UDim2.fromScale(0.94, 0.11), UDim2.fromScale(0.03, 0.01), RGB(255, 210, 80))
local boardRows = {}
for i = 1, 10 do
	boardRows[i] = label(boardGui, i .. ". —", UDim2.fromScale(0.9, 0.075), UDim2.fromScale(0.05, 0.05 + i * 0.085))
	boardRows[i].TextXAlignment = Enum.TextXAlignment.Left
end

---------------------------------------------------------------- plots
local FLOOR_H, HOUSE_W, HOUSE_Z = 5, 18, 8

for i = 1, 8 do
	local side = i <= 4 and -1 or 1
	local z = ((i - 1) % 4 - 1.5) * 48
	local pos = Vector3.new(side * 50, 0, z)
	local folder = Instance.new("Folder")
	folder.Name = "Plot" .. i
	folder.Parent = map
	-- Local -Z looks at the belt
	local cf = CFrame.lookAt(pos, Vector3.new(0, 0, z))
	part(folder, Vector3.new(40, 0.6, 48), cf * CFrame.new(0, 0.3, 0), RGB(178, 182, 190), Enum.Material.Concrete)
	local spawnPad = part(folder, Vector3.new(6, 0.4, 6), cf * CFrame.new(0, 0.7, -17), RGB(80, 160, 230), nil, "SpawnLocation")
	spawnPad.Neutral = true -- RespawnLocation picks the right pad for each player
	spawnPad.Duration = 0
	local post = part(folder, Vector3.new(1, 7, 1), cf * CFrame.new(-7, 4, -21), RGB(120, 82, 54), Enum.Material.Wood)
	local sign = label(billboard(post, UDim2.fromScale(16, 4), Vector3.new(0, 6, 0), 220), "Свободно", UDim2.fromScale(1, 1))
	local house = Instance.new("Folder")
	house.Name = "House"
	house.Parent = folder
	local units = Instance.new("Folder")
	units.Name = "Units"
	units.Parent = folder
	plots[i] = { cf = cf, spawn = spawnPad, sign = sign, house = house, units = units, owner = nil }
end

local function drawFloor(plot, i, id)
	local info = Config.Floors[id]
	local m = Instance.new("Model")
	m.Name = "Floor" .. i
	local cf = plot.cf * CFrame.new(0, 0.6 + (i - 0.5) * FLOOR_H, HOUSE_Z)
	part(m, Vector3.new(HOUSE_W, FLOOR_H - 0.5, HOUSE_W), cf * CFrame.new(0, 0.25, 0), info.color, info.material)
	part(m, Vector3.new(HOUSE_W + 0.8, 0.5, HOUSE_W + 0.8), cf * CFrame.new(0, -FLOOR_H / 2 + 0.25, 0), info.color:Lerp(Color3.new(), 0.25))
	local front = -HOUSE_W / 2
	if id == "meme" then
		local face = part(m, Vector3.new(15, 3, 0.4), cf * CFrame.new(0, 0.2, front), RGB(255, 226, 90))
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 25
		gui.Parent = face
		local t = label(gui, Config.Memes[(i - 1) % #Config.Memes + 1], UDim2.fromScale(0.94, 0.9), UDim2.fromScale(0.03, 0.05), RGB(50, 30, 60))
		t.TextStrokeTransparency = 1
	else
		for _, x in { -5.5, 5.5 } do
			part(m, Vector3.new(3.4, 2.6, 0.4), cf * CFrame.new(x, 0.3, front), RGB(150, 205, 235))
		end
		if i == 1 then
			part(m, Vector3.new(3, 4, 0.5), cf * CFrame.new(0, -0.2, front), RGB(110, 70, 44), Enum.Material.Wood)
		end
	end
	m.Parent = plot.house
end

local function drawRoof(plot, data)
	local old = plot.house:FindFirstChild("Roof")
	if old then old:Destroy() end
	if not data.roof then return end
	local m = Instance.new("Model")
	m.Name = "Roof"
	local w, h = HOUSE_W + 3, 7
	local cf = plot.cf * CFrame.new(0, 0.6 + #data.floors * FLOOR_H + h / 2, HOUSE_Z)
	local size, color = Vector3.new(w, h, w / 2), RGB(196, 62, 58)
	part(m, size, cf * CFrame.new(0, 0, -w / 4), color, nil, "WedgePart")
	part(m, size, cf * CFrame.new(0, 0, w / 4) * CFrame.Angles(0, math.pi, 0), color, nil, "WedgePart")
	part(m, Vector3.new(2, 6, 2), cf * CFrame.new(5, 2, 4), RGB(150, 70, 55), Enum.Material.Brick)
	m.Parent = plot.house
end

---------------------------------------------------------------- brick freaks
-- Root is anchored, everything else is welded, so moving Root moves the model.
local function makeUnit(id, cf)
	local info = Config.Units[id]
	local s = info.scale
	local m = Instance.new("Model")
	m.Name = id
	local root = part(m, Vector3.new(3, 3.4, 2) * s, cf, info.color, Enum.Material.Brick)
	root.Name = "Root"
	root.CanCollide = false
	m.PrimaryPart = root
	local function add(size, offset, color, shape)
		local p = part(m, size * s, cf * CFrame.new(offset * s), color)
		if shape then p.Shape = shape end
		p.CanCollide = false
		p.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = root, p, p
		p.Anchored = false
	end
	local V, ball = Vector3.new, Enum.PartType.Ball
	local white, black, gold = RGB(245, 245, 245), RGB(25, 25, 30), RGB(235, 180, 45)
	for _, x in { -0.7, 0.7 } do
		add(V(1.1, 1.1, 1.1), V(x, 0.6, -0.9), white, ball)
		add(V(0.5, 0.5, 0.5), V(x * 0.85, 0.55, -1.35), black, ball)
		add(V(0.7, 1.3, 0.7), V(x, -2.3, 0), info.color)
		add(V(0.9, 0.4, 1.3), V(x, -2.8, -0.2), black)
	end
	add(V(1.3, 0.3, 0.2), V(0, -0.7, -1.02), black) -- mouth
	if id == "kachok" then
		for _, x in { -2.1, 2.1 } do
			add(V(1.4, 1.4, 1.4), V(x, 0.7, 0), info.color, ball)
			add(V(0.9, 1.6, 0.9), V(x, 1.8, 0), info.color)
			add(V(0.8, 1.8, 1.8), V(x * 1.25, 3, 0), black)
		end
		add(V(5.6, 0.35, 0.35), V(0, 3, 0), RGB(170, 175, 185))
	elseif id == "babka" then
		add(V(3.4, 0.9, 2.4), V(0, 1.7, 0.1), RGB(205, 50, 60))
		add(V(3.4, 2.4, 0.5), V(0, 0.4, 1.1), RGB(205, 50, 60))
		add(V(0.3, 3.6, 0.3), V(2.1, -1.2, -0.6), RGB(120, 82, 54))
	elseif id == "tsar" then
		add(V(2.8, 0.6, 2), V(0, 2, 0), gold)
		for _, x in { -1.1, 0, 1.1 } do
			add(V(0.5, 0.9, 0.5), V(x, 2.7, -0.6), gold)
		end
		add(V(3.4, 3.2, 0.3), V(0, -0.4, 1.2), RGB(120, 40, 140))
	else
		add(V(1.6, 0.35, 0.25), V(0, 1.4, -1.05), black) -- monobrow
	end
	return m, root
end

-- Distance from the ground to the unit center
local function unitHeight(id)
	return 3 * Config.Units[id].scale
end

local function unitTag(root, top, bottom)
	local gui = billboard(root, UDim2.fromScale(7, 2.4), Vector3.new(0, 4.6 * root.Size.Y / 3.4, 0), 90)
	label(gui, top, UDim2.fromScale(1, 0.5))
	label(gui, bottom, UDim2.fromScale(1, 0.5), UDim2.fromScale(0, 0.5), RGB(255, 220, 90))
end

local function unitPrompt(root, action, object, hold)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = hold
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	return p
end

---------------------------------------------------------------- state
local function notify(player, text)
	NotifyEvent:FireClient(player, text)
end

local function push(player)
	local s = sessions[player]
	if not s then return end
	local d = s.data
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats["Этажи"].Value = #d.floors
		stats["Кирпичи"].Value = math.floor(d.bricks)
		stats["Монеты"].Value = math.floor(d.coins)
	end
	StateEvent:FireClient(player, {
		bricks = d.bricks, coins = d.coins, gold = d.gold, diamond = d.diamond,
		floors = #d.floors, units = #d.units, tool = d.tool, roof = d.roof,
		coinRate = Config.coinRate(d),
	})
	s.plot.sign.Text = "🏠 " .. player.DisplayName .. "\nЭтажей: " .. #d.floors
end

local drawUnits
drawUnits = function(player)
	local s = sessions[player]
	s.plot.units:ClearAllChildren()
	for i, id in s.data.units do
		local info = Config.Units[id]
		local x = i % 2 == 1 and -15 or 15
		local z = -14 + (math.ceil(i / 2) - 1) * 9
		local m, root = makeUnit(id, s.plot.cf * CFrame.new(x, 0.6 + unitHeight(id), z))
		unitTag(root, info.name, "+" .. info.income .. " 💰/с")
		local refund = math.floor(info.price * Config.SellRate)
		local prompt = unitPrompt(root, "Продать за " .. Config.fmt(refund) .. " 🧱", info.name, 1)
		prompt:SetAttribute("OwnerId", player.UserId) -- client hides it from others
		prompt.Parent = root
		prompt.Triggered:Connect(function(who)
			-- m.Parent check: list is redrawn after every change, so i stays valid
			if who ~= player or sessions[player] ~= s or not m.Parent then return end
			table.remove(s.data.units, i)
			s.data.bricks += refund
			drawUnits(player)
			push(player)
		end)
		m.Parent = s.plot.units
	end
end

local function drawAll(player)
	local s = sessions[player]
	s.plot.house:ClearAllChildren()
	for i, id in s.data.floors do
		drawFloor(s.plot, i, id)
	end
	drawRoof(s.plot, s.data)
	drawUnits(player)
end

---------------------------------------------------------------- belt
local function pickUnit()
	local total = 0
	for _, id in Config.UnitOrder do total += Config.Units[id].weight end
	local roll = math.random() * total
	for _, id in Config.UnitOrder do
		roll -= Config.Units[id].weight
		if roll <= 0 then return id end
	end
	return Config.UnitOrder[1]
end

local function spawnBeltUnit()
	local id = pickUnit()
	local info = Config.Units[id]
	local y = 1 + unitHeight(id)
	local m, root = makeUnit(id, CFrame.new(0, y, -BELT_HALF) * CFrame.Angles(0, math.pi, 0))
	unitTag(root, info.name .. " +" .. info.income .. " 💰/с", Config.fmt(info.price) .. " 🧱")
	local prompt = unitPrompt(root, "Купить за " .. Config.fmt(info.price) .. " 🧱", info.name, 0.3)
	prompt.Parent = root
	local sold = false
	prompt.Triggered:Connect(function(player)
		local s = sessions[player]
		if not s or sold then return end
		if #s.data.units >= Config.MaxUnits then
			return notify(player, "Мест нет: максимум " .. Config.MaxUnits .. ". Продай кого-нибудь у дома")
		end
		if s.data.bricks < info.price then
			return notify(player, "Не хватает " .. Config.fmt(math.ceil(info.price - s.data.bricks)) .. " 🧱")
		end
		sold = true
		s.data.bricks -= info.price
		table.insert(s.data.units, id)
		m:Destroy()
		drawUnits(player)
		push(player)
		notify(player, info.name .. " теперь живёт у тебя!")
	end)
	m.Parent = map
	local time = BELT_HALF * 2 / Config.BeltSpeed
	TweenService:Create(root, TweenInfo.new(time, Enum.EasingStyle.Linear), {
		CFrame = root.CFrame + Vector3.new(0, 0, BELT_HALF * 2),
	}):Play()
	task.delay(time, function()
		sold = true
		m:Destroy()
	end)
end

---------------------------------------------------------------- saving
local store, topStore
local storeOk, storeErr = pcall(function()
	store = DataStoreService:GetDataStore("LayBricks_v1")
	topStore = DataStoreService:GetOrderedDataStore("LayBricksTop_v1")
end)
if not storeOk then warn("DataStore is unavailable:", storeErr) end

local function newData()
	return { bricks = 0, coins = 0, gold = 0, diamond = 0, tool = 0, roof = false, floors = {}, units = {} }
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
	local key = tostring(player.UserId)
	retry(function()
		store:UpdateAsync(key, function()
			s.data.lastSeen = os.time()
			return s.data
		end)
	end)
	retry(function() topStore:SetAsync(key, #s.data.floors) end)
	saving -= 1
end

local names = {}
local function refreshBoard()
	if not topStore then return end
	local ok, page = pcall(function()
		return topStore:GetSortedAsync(false, 10, 1):GetCurrentPage()
	end)
	if not ok then return end
	for i = 1, 10 do
		local row = page[i]
		if row then
			if not names[row.key] then
				local got, name = pcall(Players.GetNameFromUserIdAsync, Players, tonumber(row.key))
				names[row.key] = got and name or nil
			end
			boardRows[i].Text = i .. ". " .. (names[row.key] or "???") .. " — " .. row.value
		else
			boardRows[i].Text = i .. ". —"
		end
	end
end

---------------------------------------------------------------- actions
local actions = {}

function actions.mine(player, s)
	local now = os.clock()
	if now - s.lastMine < Config.MineCooldown then return end
	s.lastMine = now
	local d = s.data
	d.bricks += Config.BaseMine * Config.toolMult(d.tool)
	if math.random() < Config.DiamondChance then
		d.diamond += 1
		notify(player, "Нашёл алмаз! 💎")
	elseif math.random() < Config.GoldChance then
		d.gold += 1
		notify(player, "Нашёл золотой кирпич! 🟨")
	end
end

function actions.floor(player, s, id)
	local info = type(id) == "string" and Config.Floors[id]
	if not info then return end
	local d = s.data
	local price = Config.floorPrice(id, #d.floors)
	if d.bricks < price then return notify(player, "Не хватает кирпичей 🧱") end
	if info.needs and d[info.needs] < 1 then
		return notify(player, info.needs == "gold" and "Нужен золотой кирпич 🟨: копай" or "Нужен алмаз 💎: копай")
	end
	d.bricks -= price
	if info.needs then d[info.needs] -= 1 end
	table.insert(d.floors, id)
	drawFloor(s.plot, #d.floors, id)
	drawRoof(s.plot, d)
end

function actions.roof(player, s)
	local d = s.data
	if d.roof then return end
	if #d.floors < Config.RoofFloors then return notify(player, "Крыша ставится с " .. Config.RoofFloors .. " этажей") end
	if d.bricks < Config.RoofPrice then return notify(player, "Не хватает кирпичей 🧱") end
	d.bricks -= Config.RoofPrice
	d.roof = true
	drawRoof(s.plot, d)
	notify(player, "Крыша готова! Этажи приносят монеты 💰")
end

function actions.tool(player, s)
	local d = s.data
	local tool = Config.Tools[d.tool + 1]
	if not tool then return end
	if d.coins < tool.price then return notify(player, "Не хватает монет 💰") end
	d.coins -= tool.price
	d.tool += 1
	notify(player, tool.name .. ": кирпичи x" .. tool.mult)
end

function actions.reset(player, s)
	s.data = newData()
	drawAll(player)
	notify(player, "Начинаем с нуля")
end

ActionEvent.OnServerEvent:Connect(function(player, name, arg)
	local s = sessions[player]
	local fn = type(name) == "string" and actions[name]
	if not s or not fn then return end
	fn(player, s, arg)
	push(player)
end)

---------------------------------------------------------------- players
local function onJoin(player)
	local plot
	for _, p in plots do
		if not p.owner then plot = p break end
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
	for _, name in { "Этажи", "Кирпичи", "Монеты" } do
		local v = Instance.new("IntValue")
		v.Name = name
		v.Parent = stats
	end
	stats.Parent = player

	sessions[player] = { data = data, plot = plot, loaded = ok, lastMine = 0 }
	drawAll(player)
	if not ok then
		notify(player, "Сохранение недоступно: прогресс не запишется")
	elseif saved and saved.lastSeen then
		local away = math.clamp(os.time() - saved.lastSeen, 0, Config.OfflineCap)
		local gain = away * Config.BaseDrip * Config.toolMult(data.tool)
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
			plot.units:ClearAllChildren()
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
	for player, s in sessions do
		sessions[player] = nil
		task.spawn(save, player, s)
	end
	while saving > 0 do task.wait(0.1) end
end)

---------------------------------------------------------------- loops
task.spawn(function()
	while true do
		spawnBeltUnit()
		task.wait(Config.BeltInterval)
	end
end)

task.spawn(function()
	while true do
		refreshBoard()
		task.wait(60)
		for player, s in table.clone(sessions) do
			if sessions[player] == s then task.spawn(save, player, s) end
		end
		task.wait(5)
	end
end)

while true do
	local dt = task.wait(1)
	for player, s in sessions do
		s.data.bricks += Config.BaseDrip * Config.toolMult(s.data.tool) * dt
		s.data.coins += Config.coinRate(s.data) * dt
		push(player)
	end
end
