-- Script: ServerScriptService/GameServer
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local World = require(game:GetService("ServerScriptService"):WaitForChild("World"))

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
local plots = World.plots

---------------------------------------------------------------- house
local function slotOf(d)
	return table.find(d.walls, "") or #d.walls + 1
end

local function drawBuild(plot, d)
	local b = d.build
	if b then World.growWall(plot, slotOf(d), b.id, b.laid / b.cost) end
end

local function drawRoof(plot, d)
	local floors = Config.floors(d)
	World.drawRoof(plot, floors, d.build or #d.walls > floors * Config.WallsPerFloor)
end

local function drawAll(s)
	s.plot.house:ClearAllChildren()
	for i, id in s.data.walls do
		if id ~= "" then World.finishWall(s.plot, i, id) end
	end
	drawBuild(s.plot, s.data)
	drawRoof(s.plot, s.data)
end

---------------------------------------------------------------- state
-- kind: nil = message, "big" = important message, "pop" = number over the button
local function notify(player, text, kind)
	NotifyEvent:FireClient(player, text, kind)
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
	s.plot.sign.Text = "Этажей: " .. floors .. "\n+" .. Config.fmt(income) .. " 💰/с"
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
	local lucky = math.random() < Config.LuckyChance
	local gain = Config.Click * Config.toolMult(d.tool) * (lucky and Config.LuckyMult or 1)
	d.bricks += gain
	notify(player, (lucky and "УДАЧА! +" or "+") .. Config.fmt(gain), lucky and "lucky" or "pop")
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
		World.removeWall(s.plot, slotOf(d))
		d.build = false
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
	local slot = slotOf(d)
	d.walls[slot] = b.id
	d.build = false
	World.finishWall(s.plot, slot, b.id)
	drawRoof(s.plot, d)
	local floors = Config.floors(d)
	if floors > before then
		notify(player, "Этаж " .. floors .. " готов! Доход: +" .. Config.fmt(Config.income(d)) .. " 💰/с", "big")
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
	plot.board.Text = player.DisplayName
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
			plot.sign.Text = ""
			plot.board.Text = "СВОБОДНО"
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

-- Crane drops: whoever touches the crate first takes it
local function openCrate(player, kind)
	local s = sessions[player]
	local gain = Config.CrateBricks * Config.toolMult(s.data.tool)
	s.data.bricks += gain
	local text = "Ящик твой: +" .. Config.fmt(gain) .. " 🧱"
	if kind ~= "common" then
		s.data[kind] += 1
		text ..= kind == "gold" and " и золотой кирпич 🟨" or " и алмаз 💎"
	end
	notify(player, text, "big")
	push(player)
end

local function dropCrate()
	local roll = math.random()
	local kind = roll < Config.CrateDiamond and "diamond" or roll < Config.CrateDiamond + Config.CrateGold and "gold" or "common"
	World.dropCrate(kind, math.random() * math.pi * 2, function(root, model)
		local taken = false
		workspace:SetAttribute("Crates", (workspace:GetAttribute("Crates") or 0) + 1)
		local function remove()
			if taken then return end
			taken = true
			workspace:SetAttribute("Crates", workspace:GetAttribute("Crates") - 1)
			model:Destroy()
		end
		root.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if taken or not player or not sessions[player] then return end
			remove()
			openCrate(player, kind)
		end)
		task.delay(Config.CrateLife, remove)
	end)
end
task.spawn(function()
	while true do
		task.wait(Config.CrateInterval)
		for _ = 1, math.ceil(#Players:GetPlayers() / 3) do dropCrate() end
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
