-- ModuleScript: ReplicatedStorage/Config
-- All balance numbers live here.
local Config = {}

Config.MaxUnits = 8
Config.PriceGrowth = 1.15 -- per floor already built
Config.BaseDrip = 1 -- bricks per second
Config.BaseMine = 1 -- bricks per click
Config.MineCooldown = 0.12
Config.GoldChance = 0.02 -- per click
Config.DiamondChance = 0.004 -- per click
Config.OfflineCap = 4 * 60 * 60
Config.RoofFloors = 10
Config.RoofPrice = 200
Config.RoofBonus = 1.5
Config.SellRate = 0.5

-- The best owned tool defines the brick multiplier
Config.Tools = {
	{ name = "Лопата", mult = 2, price = 100 },
	{ name = "Экскаватор", mult = 10, price = 3000 },
	{ name = "Завод", mult = 100, price = 60000 },
}

Config.FloorOrder = { "brick", "concrete", "gold", "diamond", "meme" }
Config.Floors = {
	brick = { name = "Кирпич", price = 10, income = 1, color = Color3.fromRGB(190, 84, 62), material = Enum.Material.Brick },
	concrete = { name = "Бетон", price = 40, income = 4, color = Color3.fromRGB(150, 156, 165), material = Enum.Material.Concrete },
	gold = { name = "Золото", price = 80, income = 15, needs = "gold", color = Color3.fromRGB(230, 176, 40), material = Enum.Material.SmoothPlastic },
	diamond = { name = "Алмаз", price = 150, income = 50, needs = "diamond", color = Color3.fromRGB(88, 190, 225), material = Enum.Material.SmoothPlastic },
	meme = { name = "Мем", price = 1000, income = 100, color = Color3.fromRGB(214, 84, 170), material = Enum.Material.SmoothPlastic },
}
Config.Memes = { "КИРПИЧ ВНУТРИ", "ВАЛЕРА ОДОБРЯЕТ", "Я НЕ ДОМ, Я СТЕНА", "ТУТ БЫЛ РЕМОНТ", "КЛАДУ КАК ХОЧУ", "ЭТАЖ НЕ ПРОДАМ" }

Config.UnitOrder = { "valera", "kachok", "babka", "tsar" }
Config.Units = {
	valera = { name = "Валера", price = 60, income = 1, weight = 60, scale = 1, color = Color3.fromRGB(196, 92, 66) },
	kachok = { name = "Качок", price = 500, income = 6, weight = 25, scale = 1.15, color = Color3.fromRGB(214, 128, 58) },
	babka = { name = "Бабка", price = 4000, income = 35, weight = 12, scale = 0.95, color = Color3.fromRGB(168, 110, 150) },
	tsar = { name = "Царь Валера", price = 50000, income = 250, weight = 3, scale = 1.35, color = Color3.fromRGB(150, 50, 50) },
}
Config.BeltInterval = 3
Config.BeltSpeed = 7

function Config.floorPrice(id, count)
	return math.floor(Config.Floors[id].price * Config.PriceGrowth ^ count)
end

function Config.toolMult(level)
	local tool = Config.Tools[level]
	return tool and tool.mult or 1
end

-- Coins per second. Floors pay only under a roof; the roof boosts everything.
function Config.coinRate(data)
	local total = 0
	for _, id in data.units do
		total += Config.Units[id].income
	end
	if data.roof then
		for _, id in data.floors do
			total += Config.Floors[id].income
		end
		total *= Config.RoofBonus
	end
	return total
end

function Config.fmt(n)
	for _, s in { { 1e12, "трлн" }, { 1e9, "млрд" }, { 1e6, "млн" }, { 1e3, "к" } } do
		if n >= s[1] then
			return string.format("%.1f", math.floor(n / s[1] * 10) / 10) .. s[2]
		end
	end
	return tostring(math.floor(n))
end

return Config
