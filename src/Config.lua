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

Config.WallOrder = { "brick", "concrete", "gold", "diamond", "meme" }
Config.Walls = {
	brick = { name = "Кирпич", mult = 1, income = 1, color = Color3.fromRGB(196, 88, 64), material = Enum.Material.Brick },
	concrete = { name = "Бетон", mult = 2, income = 3, color = Color3.fromRGB(150, 156, 165), material = Enum.Material.Concrete },
	gold = { name = "Золото", mult = 3, income = 10, needs = "gold", shine = 0.15, color = Color3.fromRGB(240, 180, 44), material = Enum.Material.Metal },
	diamond = { name = "Алмаз", mult = 5, income = 50, needs = "diamond", shine = 0.25, color = Color3.fromRGB(96, 200, 236), material = Enum.Material.Glass },
	meme = { name = "Мем", mult = 0.8, income = 0, color = Color3.fromRGB(214, 84, 170), material = Enum.Material.SmoothPlastic },
}
Config.Memes = { "КИРПИЧ ВНУТРИ", "Я НЕ ДОМ, Я СТЕНА", "ТУТ БЫЛ РЕМОНТ", "КЛАДУ КАК ХОЧУ", "СТЕНА УСТАЛА", "НЕ ПРИСЛОНЯТЬСЯ" }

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

-- Money per second: every wall in a complete (roofed) floor pays
function Config.income(data)
	local total = 0
	for i = 1, Config.floors(data) * Config.WallsPerFloor do
		total += Config.Walls[data.walls[i]].income
	end
	return total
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
