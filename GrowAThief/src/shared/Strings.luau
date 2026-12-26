--!strict
-- All texts. Character and item names come from Config.
local T: { [string]: { string } } = { -- { en, ru }
	seeds = { "Seeds", "Семена" }, album = { "Album", "Альбом" }, shop = { "Shop", "Магазин" },
	thieves = { "Thieves", "Воры" }, guards = { "Guards", "Охрана" },
	buy = { "Buy", "Купить" }, sell = { "Sell for %s", "Продать за %s" }, missing = { "%s short", "Не хватает %s" },
	grow = { "Grows in %s", "Растёт %s" }, perSec = { "%s/s", "%s/с" }, close = { "Close", "Закрыть" },
	goalThief = { "%s to %s", "%s до: %s" }, goalReady = { "Enough for %s", "Хватает на: %s" },
	goalBed = { "a new bed", "новая грядка" }, goalShelf = { "a new shelf", "новая полка" }, goalDone = { "The street is yours", "Улица твоя" },
	goalPlant = { "Plant your first seed in the bed", "Посади первое семечко на грядку" },
	goalGrow = { "Something is moving in the soil: %s", "В земле кто-то шевелится: %s" }, goalWait = { "Your thief is out for loot", "Вор ушёл за добычей" },
	pPlant = { "Plant", "Посадить" }, pBuySeeds = { "Look at seeds", "Смотреть семена" }, pSteal = { "Steal", "Украсть" }, pTake = { "Take back", "Забрать" },
	pBag = { "Open", "Открыть" }, pLock = { "Lock the yard", "Закрыть двор" }, pDaily = { "Take the mail", "Забрать почту" }, pSpot = { "Build for %s", "Построить за %s" },
	oBed = { "Garden bed", "Грядка" }, oShelf = { "Shelf", "Полка" }, oShop = { "Seed Shop", "Лавка семян" }, oBag = { "Earned while away", "Накопилось без тебя" }, oGate = { "Gate", "Калитка" }, oMail = { "Mailbox", "Почтовый ящик" }, oDrop = { "Dropped loot", "Упавшая добыча" },
	noCoins = { "Not enough coins", "Не хватает монет" }, noBed = { "All beds are busy", "Все грядки заняты" }, tooMany = { "No room for more thieves. Sell one", "Больше воров не поместится. Продай одного" },
	guardFull = { "Both guard posts are taken. Sell a guard first", "Оба поста заняты. Сначала продай охранника" }, notNow = { "Not on sale now", "Сейчас не продаётся" },
	planted = { "%s is planted", "%s: посажено" }, hatched = { "%s: “%s”", "%s: «%s»" }, sold = { "Sold for %s", "Продано за %s" }, spotBought = { "Built", "Построено" },
	guardNew = { "%s now guards the yard", "%s теперь охраняет двор" }, grew = { "%s has grown up", "%s подрос" }, pageDone = { "Album page finished: +5% income", "Страница альбома собрана: +5% к доходу" },
	robbed = { "%s is robbing your yard", "%s обкрадывает твой двор" }, returned = { "%s is back on the shelf", "%s снова на полке" }, stole = { "%s is yours now", "%s теперь у тебя" }, lost = { "%s was taken away", "%s унесли" },
	carry = { "Bring it to your yard", "Неси на свой двор" }, shielded = { "This yard is still under protection", "Этот двор пока под защитой" }, locked = { "The yard is locked for %s", "Двор закрыт ещё %s" },
	lockOn = { "The yard is locked for %s", "Двор закрыт на %s" }, lockWait = { "The lock will be ready in %s", "Замок будет готов через %s" }, handsFull = { "Your hands are full", "Руки заняты" },
	caught = { "%s was caught: %s", "%s: поймали. %s" }, raidGo = { "%s is on the way to the neighbour", "%s: пошёл к соседу" }, raidWait = { "Needs a rest: %s", "Отдыхает ещё %s" }, raidEmpty = { "Nothing to take there", "Там нечего брать" }, raidBusy = { "Goes after this trip", "Пойдёт после этой ходки" },
	bag = { "While you were away: %s", "Пока тебя не было: %s" }, dailyGot = { "Mail, day %s: %s", "Почта, день %s: %s" },
	eSoon = { "%s in 30 seconds", "%s через 30 секунд" }, eNow = { "%s has begun", "%s: началось" }, eSale = { "On the counter: %s, %s left", "На прилавке: %s, ещё %s" }, onSale = { "Rare delivery", "Редкий завоз" },
	speed = { "Speed %s", "Скорость %s" }, carries = { "Carries %s", "Уносит %s" }, robs = { "Robs: %s", "Грабит: %s" }, power = { "Holds %s s, range %s", "Держит %s с, радиус %s" }, stands = { "Grabs on the spot", "Хватает на месте" }, chases = { "Chases", "Догоняет" }, patrols = { "Works in the city", "Работает в городе" },
	tIgnore = { "City guards respect it", "Городская охрана не трогает" }, tStun = { "Makes a guard cry", "Доводит охранника до слёз" }, tInvisible = { "Unseen after the robbery", "После кражи невидим" }, tCarry = { "Takes %s things at once", "Берёт %s вещи сразу" }, tFast = { "Very fast", "Очень быстрый" }, tPlain = { "Small, honest, almost", "Маленький и почти честный" }, tSees = { "Sees the invisible", "Видит невидимых" },
	baby = { "Baby", "Малыш" }, adult = { "Adult", "Взрослый" }, giant = { "Giant", "Великан" }, sendTo = { "Send to a neighbour", "Отправить к соседу" }, nobody = { "No neighbours to visit", "Соседей пока нет" },
	unknown = { "Not met yet", "Ещё не встречен" }, page = { "%s of %s", "%s из %s" }, pageBonus = { "+5% income", "+5% к доходу" }, empty = { "Empty", "Пусто" }, growing = { "Hatches in %s", "Вылезет через %s" },
	board = { "Richest yards", "Самые богатые дворы" }, boardRare = { "Rarest thieves", "Самые редкие воры" }, free = { "Free yard", "Свободный двор" }, skip = { "Tap to continue", "Нажми, чтобы продолжить" },
	doubleCoins = { "Shelves earn twice as much", "Полки приносят вдвое больше" }, extraBeds = { "Two more garden beds, five at most", "Ещё две грядки, всего до пяти" }, growNow = { "Everything planted hatches at once", "Всё посаженное вылезает сразу" }, lockYard = { "Nobody can steal for 10 minutes", "10 минут никто не украдёт" }, owned = { "Owned", "Куплено" }, shopSoon = { "The shop opens soon", "Магазин скоро откроется" }, thanks = { "Thank you. It works already", "Спасибо. Уже работает" },
	loadFail = { "We could not load your yard, and did not want to risk it. Please join again in a minute.", "Не получилось загрузить твой двор, и мы не стали рисковать. Зайди ещё раз через минуту." },
	otherServer = { "Your yard was opened on another server.", "Твой двор открылся на другом сервере." }, full = { "All yards are taken on this server.", "На этом сервере все дворы заняты." },
}

local Strings = {}
function Strings.lang(locale: string?): string
	return if locale and string.sub(string.lower(locale), 1, 2) == "ru" then "ru" else "en"
end
function Strings.get(lang: string, key: string, ...: any): string
	local row = T[key]
	if not row then return key end
	local text = if lang == "ru" then row[2] else row[1]
	return if select("#", ...) > 0 then string.format(text, ...) else text
end
function Strings.name(lang: string, thing: any): string
	return if lang == "ru" then thing.ru else thing.en
end
return Strings
