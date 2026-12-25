-- ModuleScript: ReplicatedStorage/Config
-- All balance numbers live here.
local Config = {}

Config.Drip = 1 -- bricks per second
Config.Click = 1 -- bricks per click
Config.ClickCooldown = 0.5
Config.GoldChance = 0.01 -- per click
Config.DiamondChance = 0.001 -- per click
Config.LuckyChance = 0.06 -- lucky click
Config.LuckyMult = 10
Config.CrateInterval = 25 -- seconds between crane drops
Config.CrateLife = 40
Config.CrateBricks = 40 -- multiplied by the tool
Config.CrateGold = 0.25
Config.CrateDiamond = 0.05
Config.OfflineCap = 4 * 60 * 60

Config.WallsPerFloor = 4
Config.WallPrice = 30
Config.PriceGrowth = 1.15 -- per wall already built
Config.BuildTime = 5 -- fastest time to lay one wall, seconds

-- The best owned tool defines the brick multiplier. Paid with bricks.
Config.Tools = {
	{ name = "Лопата", mult = 2, price = 100 },
	{ name = "Экскаватор", mult = 10, price = 1200 },
	{ name = "Завод", mult = 100, price = 50000 },
}

Config.WallOrder = { "brick", "concrete", "marble", "gold", "diamond" }
Config.Walls = {
	brick = { name = "Кирпич", mult = 1, income = 1, color = Color3.fromRGB(196, 88, 64), material = Enum.Material.Brick },
	concrete = { name = "Бетон", mult = 2, income = 3, color = Color3.fromRGB(150, 156, 165), material = Enum.Material.Concrete },
	marble = { name = "Мрамор", mult = 2.5, income = 5, color = Color3.fromRGB(236, 230, 222), material = Enum.Material.Marble },
	gold = { name = "Золото", mult = 3, income = 10, needs = "gold", shine = 0.15, color = Color3.fromRGB(240, 180, 44), material = Enum.Material.Metal },
	diamond = { name = "Алмаз", mult = 5, income = 50, needs = "diamond", shine = 0.25, color = Color3.fromRGB(96, 200, 236), material = Enum.Material.Glass },
}

---------------------------------------------------------------- ranks, by best number of floors
-- Every rank above the first adds RankBonus to income forever
Config.RankBonus = 0.1
Config.Ranks = {
	{ 0, "Ученик" }, { 1, "Каменщик" }, { 3, "Мастер" }, { 6, "Прораб" }, { 10, "Архитектор" },
	{ 15, "Застройщик" }, { 25, "Магнат" }, { 40, "Легенда" },
}
function Config.rank(best)
	local r = 1
	for i, rank in Config.Ranks do
		if best >= rank[1] then r = i end
	end
	return r
end

---------------------------------------------------------------- rewards
-- kind: money, bricks (times tool), gold, diamond, boost
Config.Boosts = {
	bricks = "x2 кирпичи", money = "x2 деньги", build = "x2 скорость стройки",
}
Config.Daily = {
	{ kind = "money", amount = 150 }, { kind = "gold", amount = 1 }, { kind = "money", amount = 500 },
	{ kind = "boost", boost = "bricks", amount = 600 }, { kind = "gold", amount = 3 },
	{ kind = "money", amount = 2500 }, { kind = "diamond", amount = 2 },
}
function Config.rewardText(r)
	if r.kind == "money" then return "+" .. Config.fmt(r.amount) .. " монет" end
	if r.kind == "bricks" then return "+" .. Config.fmt(r.amount) .. " кирпичей" end
	if r.kind == "gold" then return "Золото x" .. r.amount end
	if r.kind == "diamond" then return "Алмаз x" .. r.amount end
	return Config.Boosts[r.boost] .. ", " .. r.amount // 60 .. " мин"
end

---------------------------------------------------------------- orders (quests)
Config.Quests = {
	wall = { text = "Построй стен", goal = 3 },
	click = { text = "Добудь кирпич вручную", goal = 50 },
	crate = { text = "Забери ящиков с крана", goal = 2 },
	trade = { text = "Заключи сделок с барыгами", goal = 2 },
	lucky = { text = "Поймай удачных ударов", goal = 4 },
}
Config.QuestOrder = { "wall", "click", "crate", "trade", "lucky" }

---------------------------------------------------------------- traders
Config.RestockTime = 300
-- Odds are shown to the player before buying
Config.Box = {
	{ chance = 60, kind = "bricks", amount = 300 },
	{ chance = 30, kind = "gold", amount = 2 },
	{ chance = 10, kind = "diamond", amount = 1 },
}
-- price in money; perIncome adds seconds of income; sell = trader pays for your item
Config.Traders = {
	valera = { name = "Валера", role = "СТРОЙМАТЕРИАЛЫ", line = "Товар честный, сам грузил. Бери, пока не увезли.",
		color = Color3.fromRGB(226, 128, 52), deals = {
			{ title = "Поддон кирпичей", desc = "200 кирпичей x твой инструмент", price = 100, perIncome = 20, stock = 3, give = { kind = "bricks", amount = 200 } },
			{ title = "Золотой кирпич", desc = "Нужен для золотой стены", price = 400, stock = 3, give = { kind = "gold", amount = 1 } },
			{ title = "Алмаз", desc = "Нужен для алмазной стены", price = 4000, stock = 1, give = { kind = "diamond", amount = 1 } },
		} },
	arkady = { name = "Жаб Аркадий", role = "УСКОРИТЕЛИ", line = "Время — деньги. Время у меня есть, деньги у тебя.",
		color = Color3.fromRGB(78, 168, 92), deals = {
			{ title = "Двойная добыча", desc = "x2 кирпичи на 5 минут", price = 150, perIncome = 60, stock = 2, give = { kind = "boost", boost = "bricks", amount = 300 } },
			{ title = "Двойной доход", desc = "x2 деньги на 5 минут", price = 100, perIncome = 120, stock = 2, give = { kind = "boost", boost = "money", amount = 300 } },
			{ title = "Бригада", desc = "Стройка в 2 раза быстрее, 5 минут", price = 120, perIncome = 40, stock = 2, give = { kind = "boost", boost = "build", amount = 300 } },
		} },
	bars = { name = "Кот Барс", role = "СКУПКА И РЕДКОСТИ", line = "Вопросов не задаю. И ты меня здесь не видел.",
		color = Color3.fromRGB(128, 104, 200), deals = {
			{ title = "Продать золото", desc = "Отдаёшь 1 золотой кирпич", price = 250, stock = 5, sell = "gold" },
			{ title = "Продать алмаз", desc = "Отдаёшь 1 алмаз", price = 2500, stock = 2, sell = "diamond" },
			{ title = "Ящик без накладной", desc = "60% кирпичи, 30% золото x2, 10% алмаз", price = 800, stock = 3, box = true },
		} },
}
Config.TraderOrder = { "valera", "arkady", "bars" }

function Config.epoch(now)
	return now // Config.RestockTime
end

-- Price moves by 20% both ways with every restock
function Config.dealPrice(trader, index, now, income)
	local deal = Config.Traders[trader].deals[index]
	local seed = Config.epoch(now) * 7919 + index * 104729 + #trader * 1299709
	return math.floor((deal.price + income * (deal.perIncome or 0)) * (0.8 + seed % 41 / 100))
end

---------------------------------------------------------------- sounds
-- Paste ids of uploaded files from the sounds folder: "rbxassetid://123".
-- While empty, the built-in Roblox sound is used.
Config.Sounds = {
	click = { id = "", builtin = "rbxasset://sounds/clickfast.wav", volume = 0.5 },
	brick = { id = "", builtin = "rbxasset://sounds/snap.mp3", volume = 0.25 },
	lucky = { id = "", builtin = "rbxasset://sounds/electronicpingshort.wav", volume = 0.6 },
	wall = { id = "", builtin = "rbxasset://sounds/switch.wav", volume = 0.6 },
	floor = { id = "", builtin = "rbxasset://sounds/victory.wav", volume = 0.6 },
	coins = { id = "", builtin = "rbxasset://sounds/electronicpingshort.wav", volume = 0.5 },
	error = { id = "", builtin = "rbxasset://sounds/bass.wav", volume = 0.4 },
	crate = { id = "", builtin = "rbxasset://sounds/collide.wav", volume = 0.7 },
	open = { id = "", builtin = "rbxasset://sounds/button.wav", volume = 0.4 },
	reward = { id = "", builtin = "rbxasset://sounds/victory.wav", volume = 0.6 },
}

-- data.walls is a flat list, 4 per floor. "" marks a missing wall.
function Config.wallCount(data)
	local n = 0
	for _, id in data.walls do
		if id ~= "" then n += 1 end
	end
	return n
end

function Config.wallPrice(id, count)
	return math.floor(Config.WallPrice * Config.Walls[id].mult * Config.PriceGrowth ^ count)
end

-- Complete floors counted from the ground up
function Config.floors(data)
	local n = 0
	for i = 1, #data.walls do
		if data.walls[i] == "" then break end
		n = i
	end
	return n // Config.WallsPerFloor
end

-- Money per second without boosts: every wall in a complete (roofed) floor pays
function Config.income(data)
	local total = 0
	for i = 1, Config.floors(data) * Config.WallsPerFloor do
		total += Config.Walls[data.walls[i]].income
	end
	return total * (1 + (Config.rank(data.best) - 1) * Config.RankBonus)
end

function Config.boostMult(data, name, now)
	return (data.boosts[name] or 0) > now and 2 or 1
end

function Config.toolMult(level)
	local tool = Config.Tools[level]
	return tool and tool.mult or 1
end

function Config.fmt(n)
	for _, s in { { 1e12, " трлн" }, { 1e9, " млрд" }, { 1e6, " млн" }, { 1e3, "к" } } do
		if n >= s[1] then
			return string.format("%.1f", math.floor(n / s[1] * 10) / 10) .. s[2]
		end
	end
	return tostring(math.floor(n))
end

return Config
