--!strict
-- Every number, name and price of the game lives here. Balance was simulated: read values from here, never retype them.
local Config = {}

Config.Start = { coins = 60, beds = 2, shelves = 8 }
Config.Max = { beds = 5, shelves = 16, playersPerServer = 6, activeThieves = 3 }
Config.BedPrice = { [3] = 1500, [4] = 40000, [5] = 900000 }
Config.ShelfPrice = { base = 400, growth = 2.6 } -- price of shelf n (9..16) = base * growth^(n - 9)

Config.Rarity = {
	Common = { order = 1, color = Color3.fromHex("FFC83D"), en = "Common", ru = "Обычный" },
	Rare = { order = 2, color = Color3.fromHex("38B6FF"), en = "Rare", ru = "Редкий" },
	Epic = { order = 3, color = Color3.fromHex("C86BFF"), en = "Epic", ru = "Эпический" },
	Legend = { order = 4, color = Color3.fromHex("FF8A2B"), en = "Legendary", ru = "Легенда" },
	Secret = { order = 5, color = Color3.fromHex("FF4D6D"), en = "Secret", ru = "Секретный" },
}

-- model = asset name in ReplicatedStorage.Assets.Thieves / Guards. grow = seconds. tier = strongest building the thief can rob.
-- inShop = always on sale. The others appear only in the "sale" event or in later updates.
Config.Thieves = {
	{ id = "radissino", model = "Radissino_Sneakino", ru = "Редиссино Воришкино", en = "Radissino Sneakino", rarity = "Common", price = 50, grow = 20, speed = 20, tier = 1, carry = 1, inShop = true, say = { ru = "Крадо-крадо, убегадо!", en = "Steal-o steal-o, run-o!" } },
	{ id = "babuletta", model = "Nonnetta_Walletta", ru = "Бабулетта Кошелетта", en = "Nonnetta Walletta", rarity = "Common", price = 300, grow = 40, speed = 15, tier = 1, carry = 2, inShop = true, ignoresGuards = { "svistullio", "sosisina" }, say = { ru = "Это моё, внучелло!", en = "That's mine, sonny-o!" } },
	{ id = "ogurchello", model = "Picklello_Runnello", ru = "Огурчелло Удирелло", en = "Picklello Runnello", rarity = "Common", price = 900, grow = 60, speed = 30, tier = 1, carry = 2, inShop = true, say = { ru = "Не догонялло!", en = "Can't catch-o!" } },
	{ id = "broccoloni", model = "Broccoloni_Musceloni", ru = "Брокколони Качкони", en = "Broccoloni Musceloni", rarity = "Rare", price = 2500, grow = 90, speed = 15, tier = 2, carry = 1, inShop = true, say = { ru = "Лёгкий весо!", en = "Light-o weight-o!" } },
	{ id = "cipollino", model = "Cipollino_Cryolino", ru = "Луккарино Плаккарино", en = "Cipollino Cryolino", rarity = "Rare", price = 9000, grow = 150, speed = 18, tier = 2, carry = 1, inShop = true, stunsGuards = 3, say = { ru = "Я не хотелло… но взялло!", en = "I didn't want-o… but took-o!" } },
	{ id = "treCottini", model = "Tre_Cattini_Coattini", ru = "Тре Коттини Пальтини", en = "Tre Cattini Coattini", rarity = "Epic", price = 25000, grow = 240, speed = 18, tier = 2, carry = 3, inShop = true, say = { ru = "Мы один человекко!", en = "We are one man-o!" } },
	{ id = "baklajuccio", model = "Eggplantuccio_Ninjuccio", ru = "Баклажуччо Ниндзюччо", en = "Eggplantuccio Ninjuccio", rarity = "Epic", price = 90000, grow = 360, speed = 26, tier = 3, carry = 1, inShop = true, invisible = 5, say = { ru = "Меня тут не былло.", en = "I was never here-o." } },
	{ id = "potatone", model = "Barone_Potatone", ru = "Бароне Картофоне", en = "Barone Potatone", rarity = "Legend", price = 400000, grow = 600, speed = 15, tier = 3, carry = 2, inShop = true, say = { ru = "Домо мио! Теперь мио!", en = "Home-o mio! Now mio!" } },
	{ id = "tykvallo", model = "Pumpkallo_Carstolallo", ru = "Тыквалло Угоналло", en = "Pumpkallo Carstolallo", rarity = "Legend", price = 3500000, grow = 1500, speed = 38, tier = 4, carry = 1, inShop = false, say = { ru = "Бип-бип, прощалло!", en = "Beep-beep, bye-o!" } },
	{ id = "kradducco", model = "Stealucco_Everythucco", ru = "Краддукко Всёподрядукко", en = "Stealucco Everythucco", rarity = "Secret", price = 25000000, grow = 3600, speed = 20, tier = 4, carry = 4, inShop = false, say = { ru = "Ам-ням, всё моё!", en = "Nom-nom, all mine-o!" } },
}

-- power = how many seconds a caught thief is held; range in studs. where: "yard" grows in a guard pot, "city" patrols the street.
Config.Guards = {
	{ id = "gusaccio", model = "Goosaccio_Bitaccio", ru = "Гусаччо Кусаччо", en = "Goosaccio Bitaccio", rarity = "Common", price = 400, where = "yard", power = 4, range = 14, speed = 20, inShop = true, say = { ru = "Га-га-гадо! Отдавадо!", en = "Honk-o! Give it back-o!" } },
	{ id = "kaktussino", model = "Cactussino_Huggino", ru = "Кактуссино Обнимуссино", en = "Cactussino Huggino", rarity = "Common", price = 1200, where = "yard", power = 5, range = 8, speed = 0, inShop = true, say = { ru = "Обнимашкини!", en = "Hug-o time-o!" } },
	{ id = "chesnokkio", model = "Garliccio_Stinkiccio", ru = "Чесноккио Вонюккио", en = "Garliccio Stinkiccio", rarity = "Common", price = 3000, where = "yard", power = 3, range = 20, speed = 0, inShop = true, say = { ru = "Понюхай меня, амико!", en = "Smell me, amico!" } },
	{ id = "venikita", model = "Broomita_Babushkita", ru = "Веникита Бабушкита", en = "Broomita Babushkita", rarity = "Rare", price = 12000, where = "yard", power = 7, range = 20, speed = 24, inShop = true, say = { ru = "Кудато пошелло?!", en = "Where you go-o?!" } },
	{ id = "arbuzello", model = "Melonello_Rollello", ru = "Арбузелло Катателло", en = "Melonello Rollello", rarity = "Rare", price = 45000, where = "yard", power = 8, range = 26, speed = 32, inShop = true, say = { ru = "Страйко!", en = "Strike-o!" } },
	{ id = "perchillo", model = "Pepperillo_Fireillo", ru = "Перчилло Огнилло", en = "Pepperillo Fireillo", rarity = "Epic", price = 160000, where = "yard", power = 9, range = 28, speed = 22, inShop = true, seesInvisible = true, say = { ru = "Горячо, да-а?", en = "Hot-o, yes-o?" } },
	{ id = "muholovka", model = "Flytrappa_Chomppa", ru = "Мухоловка Чавкаловка", en = "Flytrappa Chomppa", rarity = "Epic", price = 400000, where = "yard", power = 12, range = 12, speed = 0, inShop = true, say = { ru = "Чавк!", en = "Chomp!" } },
	{ id = "donRepone", model = "Don_Turnipone_Fistone", ru = "Дон Репоне Кулаконе", en = "Don Turnipone Fistone", rarity = "Legend", price = 1500000, where = "yard", power = 15, range = 24, speed = 22, inShop = false, say = { ru = "Прощай, воришконе.", en = "Goodbye, thief-one." } },
	{ id = "mammaTapkarella", model = "Mamma_Slipperella", ru = "Мамма Тапкарелла", en = "Mamma Slipperella", rarity = "Secret", price = 20000000, where = "yard", power = 20, range = 120, speed = 0, inShop = false, say = { ru = "ТАПКО ВКЛЮЧАТО!", en = "SLIPPER ON-O!" } },
	{ id = "svistullio", model = "Whistlullio_Chasullio", ru = "Свистуллио Догонуллио", en = "Whistlullio Chasullio", rarity = "Common", price = 0, where = "city", power = 5, range = 22, speed = 19, inShop = false, tiresAfter = 5, say = { ru = "Стоялло!.. Фух…", en = "Stop-o!.. Phew…" } },
	{ id = "kamerino", model = "Camerino_Seeallino", ru = "Камерино Всёвидино", en = "Camerino Seeallino", rarity = "Rare", price = 0, where = "city", power = 0, range = 34, speed = 0, inShop = false, say = { ru = "Вижу-вижу-вижу!", en = "I see-o you-o!" } },
	{ id = "sosisina", model = "Doggina_Sausagina", ru = "Псина Сосисина", en = "Doggina Sausagina", rarity = "Rare", price = 0, where = "city", power = 6, range = 18, speed = 26, inShop = false, say = { ru = "Гавино! Дай сосисино!", en = "Woof-ino! Sausage-ino!" } },
}

-- income = coins per second while the item stands on a shelf. weight = chance inside its tier.
Config.Loot = {
	{ id = "slippers", ru = "Тапки", en = "Slippers", tier = 1, income = 1, weight = 50 },
	{ id = "kettle", ru = "Чайник", en = "Kettle", tier = 1, income = 2, weight = 35 },
	{ id = "gnome", ru = "Садовый гном", en = "Garden Gnome", tier = 1, income = 5, weight = 15 },
	{ id = "tv", ru = "Телевизор", en = "TV", tier = 2, income = 14, weight = 50 },
	{ id = "fridge", ru = "Холодильник", en = "Fridge", tier = 2, income = 24, weight = 35 },
	{ id = "bathtub", ru = "Ванна с пеной", en = "Bubble Bath", tier = 2, income = 55, weight = 15 },
	{ id = "safe", ru = "Сейф", en = "Safe", tier = 3, income = 160, weight = 65 },
	{ id = "statue", ru = "Золотая статуя", en = "Golden Statue", tier = 3, income = 420, weight = 35 },
	{ id = "car", ru = "Спорткар", en = "Sports Car", tier = 4, income = 1600, weight = 75 },
	{ id = "house", ru = "Чужой дом", en = "Someone's House", tier = 4, income = 4500, weight = 25 },
}

Config.SellSeconds = 30 -- a sold or non-fitting item pays income * SellSeconds

-- Rolled when a thief hatches; multiplies the income of everything this thief brings home.
Config.Mutations = {
	{ id = "normal", ru = "", en = "", chance = 0.90, income = 1 },
	{ id = "gold", ru = "Золотой", en = "Golden", chance = 0.08, income = 2 },
	{ id = "ghost", ru = "Призрачный", en = "Ghost", chance = 0.019, income = 4 },
	{ id = "rainbow", ru = "Радужный", en = "Rainbow", chance = 0.001, income = 10 },
}
-- Real time after hatching, counts offline.
Config.Ages = {
	{ id = "baby", hours = 0, scale = 0.6, speed = 1 },
	{ id = "adult", hours = 2, scale = 1, speed = 1.15 },
	{ id = "giant", hours = 48, scale = 1.8, speed = 1.3 },
}

-- Distance in studs along the street from a yard gate to the building door; seconds spent inside.
Config.Buildings = {
	{ id = "kiosk", ru = "Ларёк", en = "Kiosk", tier = 1, distance = 90, inside = 3 },
	{ id = "house", ru = "Дом", en = "House", tier = 2, distance = 140, inside = 5 },
	{ id = "bank", ru = "Банк", en = "Bank", tier = 3, distance = 200, inside = 7 },
	{ id = "villa", ru = "Вилла", en = "Villa", tier = 4, distance = 260, inside = 9 },
}

Config.Steal = { newbieShield = 300, lockTime = 60, lockCooldown = 180, slipperStun = 2, slipperCooldown = 1.2, slipperRange = 12, holdToSteal = 1.5 }
Config.Offline = { rate = 0.25, maxHours = 8 } -- share of normal income, waits in a bag at the gate
Config.Daily = { 200, 500, 1500, 4000, 10000, 25000, 60000 } -- streak rewards; a missed day keeps the streak, never resets it
Config.Events = {
	{ id = "blackout", ru = "Ночь воров", en = "Night of Thieves", every = 900, lasts = 120 }, -- street lights go out, city guards see half as far
	{ id = "sale", ru = "Завоз редких семян", en = "Rare Seed Delivery", every = 1500, lasts = 180 }, -- one thief with inShop = false is sold until the event ends
}

-- Fill ids after creating them in Creator Hub. id = 0 must hide the button, never error.
Config.Passes = {
	{ key = "doubleCoins", id = 0, robux = 299, ru = "x2 монеты", en = "x2 Coins" },
	{ key = "extraBeds", id = 0, robux = 199, ru = "+2 грядки", en = "+2 Beds" },
}
Config.Products = {
	{ key = "growNow", id = 0, robux = 29, ru = "Вырастить сразу", en = "Grow Now" },
	{ key = "lockYard", id = 0, robux = 39, ru = "Замок на 10 минут", en = "10-Minute Lock" },
}

return Config
