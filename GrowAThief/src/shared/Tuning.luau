--!strict
-- Technical numbers that Config does not define. Balance itself stays in Config.
return {
	firstGrow = 10, -- the very first seed is quick, so the first thief hatches within 25 s of joining
	maxThieves = 8, -- owned at once; Config.Max.activeThieves of them run
	rest = 2, -- pause between trips
	raidInside = 3,
	raidCooldown = 120,
	sellShare = 0.25, -- thieves and guards are sold for this part of the price
	yardHalf = 19, -- half size of a yard in studs
	reach = 14, -- max distance for actions in the own yard
	stealReach = 13,
	carrySpeed = 11,
	walkSpeed = 17,
	playerHold = 3, -- a player caught by a guard is held at most this long
	dropLife = 20, -- dropped loot goes back to its owner by itself after this
	catchRange = 3.2,
	guardCooldown = 10,
	cityCooldown = 25,
	leash = 2, -- a yard guard gives up at range * leash from its place
	dailyCycle = 86400,
	announce = 30,
	albumBonus = 0.05,
	friendBonus = 0.1,
	friendMax = 0.3,
	paidLock = 600,
	receiptsKept = 60,
	boardEvery = 120,
	labelDistance = 35,
	labelMax = 8,
	drawMax = 30,
	nearAnim = 90, -- farther models move without bob
	swayTrees = 25,
	-- Patrols: x from, x to, z
	patrol = { svistullio = { 108, 168, 3.4 }, sosisina = { 118, 146, -3.4 }, kamerino = { 168, 168, -8 } },
}
