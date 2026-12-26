--!strict
-- Players steal by hand, slippers knock loot out of hands, locks and shields protect yards.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Logic = require(Shared.Logic)
local Look = require(Shared.Look)
local Net = require(Shared.Net)
local Spawner = require(Shared.Spawner)
local Tuning = require(Shared.Tuning)
local Data = require(script.Parent.DataService)
local Items = require(script.Parent.ItemService)
local Prompts = require(script.Parent.PromptService)
local Thieves = require(script.Parent.ThiefService)
local Yards = require(script.Parent.YardService)
local Track = require(script.Parent.TrackService)

local StealService = {}
type Carry = { from: any, uid: string, id: string, mut: string, model: Model }
local carries: { [Player]: Carry } = {}
local held: { [Player]: number } = {}
local slapAt: { [Player]: number } = {}
type Drop = { owner: any, model: Model, done: () -> () }
local drops: { [Drop]: number } = {}

local function rootOf(player: Player): (BasePart?, Humanoid?)
	local c = player.Character
	if not c then return nil, nil end
	local h = c:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then return nil, nil end
	return c:FindFirstChild("HumanoidRootPart") :: BasePart?, h
end
StealService.rootOf = rootOf

-- Text key and argument when the yard cannot be robbed
function StealService.protected(s: any): (string?, any)
	local now = Data.now()
	if s.d.created + Config.Steal.newbieShield > now then return "shielded", nil end
	if s.lockUntil > now then return "locked", Logic.clock(s.lockUntil - now) end
	return nil, nil
end

local function speed(player: Player)
	local _, h = rootOf(player)
	if not h then return end
	if (held[player] or 0) > os.clock() then
		h.WalkSpeed = 0
	else
		h.WalkSpeed = if carries[player] then Tuning.carrySpeed else Tuning.walkSpeed
	end
end
function StealService.hold(player: Player, seconds: number)
	held[player] = os.clock() + seconds
	speed(player)
	task.delay(seconds + 0.05, speed, player)
end

-- Loot on the ground. The owner takes it back by hand, or it returns by itself.
local function drop(owner: any, id: string, mut: string, position: Vector3, done: () -> ())
	local model = Spawner.prop(id, CFrame.new(position.X, 0.3, position.Z), 1, workspace)
	Look.mutate(model, mut)
	Look.hit(model, "drop", owner.player.UserId, "")
	local d: Drop = { owner = owner, model = model, done = done }
	drops[d] = os.clock() + Tuning.dropLife
	Prompts.add(model:FindFirstChild("Hit") :: Instance, { text = "pTake", object = "oDrop", owner = owner.player.UserId, distance = 11 }, function()
		if not drops[d] then return end
		drops[d] = nil
		model:Destroy()
		done()
	end)
	Net.all("Fx", "drop", position)
end

local function release(player: Player): Carry?
	local c = carries[player]
	if not c then return nil end
	carries[player] = nil
	c.model:Destroy()
	player:SetAttribute("Carrying", nil)
	speed(player)
	return c
end
local function returned(c: Carry)
	Items.giveBack(c.from, c.uid)
	if Data.get(c.from.player) == c.from then
		Net.tell(c.from.player, "Note", "returned", { { loot = c.id } }, "good")
	end
end
-- Caught, died or left: straight back to the shelf
function StealService.giveBack(player: Player)
	local c = release(player)
	if c then returned(c) end
end
function StealService.carry(player: Player): Carry?
	return carries[player]
end

local function steal(player: Player, from: any, uid: string)
	local s = Data.get(player)
	local root = rootOf(player)
	if not s or not s.ready or s == from or not root then return end
	if carries[player] then return Net.tell(player, "Note", "handsFull", {}, "bad") end
	local item = Items.find(from, uid)
	if not item or from.taken[uid] or Data.get(from.player) ~= from then return end
	if not Yards.isHome(from, root.Position) then return end
	local problem, arg = StealService.protected(from)
	if problem then return Net.tell(player, "Note", problem, { arg }, "bad") end
	if not Items.take(from, uid) then return end

	local model = Spawner.prop(item.id, root.CFrame * CFrame.new(0, 3.2, 0), 0.8, nil)
	Look.mutate(model, item.mut)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, p
			weld.Parent = p
			p.Anchored = false
		end
	end
	model.Name = "Carried"
	model.Parent = player.Character
	carries[player] = { from = from, uid = uid, id = item.id, mut = item.mut, model = model }
	player:SetAttribute("Carrying", true)
	speed(player)
	Net.tell(player, "Note", "carry", {}, "good")
	Net.tell(player, "Arrow", { yard = s.yard, carry = true })
	Net.tell(from.player, "Note", "robbed", { player.DisplayName }, "bad")
	Net.tell(from.player, "Arrow", { player = player.UserId })
end

---------------------------------------------------------------- slipper
local function slap(player: Player)
	local s = Data.get(player)
	local root = rootOf(player)
	if not s or not root or carries[player] or (held[player] or 0) > os.clock() then return end
	if os.clock() - (slapAt[player] or 0) < Config.Steal.slipperCooldown then return end
	slapAt[player] = os.clock()
	local now = Data.now()
	local range = Config.Steal.slipperRange
	local best: (() -> ())?, distance = nil, range
	local place = root.Position
	local function consider(position: Vector3, hit: () -> ())
		local flat = (position - root.Position) * Vector3.new(1, 0, 1)
		-- In front of the player, or very close
		if flat.Magnitude < distance and (flat.Magnitude < 4 or flat.Unit:Dot(root.CFrame.LookVector) > 0.2) then
			best, distance, place = hit, flat.Magnitude, position
		end
	end
	for other, c in carries do
		local r = rootOf(other)
		if other ~= player and r then
			consider(r.Position, function()
				release(other)
				StealService.hold(other, Config.Steal.slipperStun)
				drop(c.from, c.id, c.mut, r.Position, function() returned(c) end)
			end)
		end
	end
	for _, trip in Thieves.trips() do
		-- Beginners are left alone, unless their thief robs this very yard
		local shielded = trip.owner.d.created + Config.Steal.newbieShield > now and trip.target ~= s
		if trip.owner ~= s and not trip.caught and not shielded and Thieves.hasLoot(trip, now) and now >= trip.unseenTill then
			consider(Thieves.position(trip, now), function() Thieves.stop(trip, Config.Steal.slipperStun, now, false) end)
		end
	end
	Net.all("Fx", if best then "slap" else "swing", place, player.UserId)
	if best then best() end
end

local function giveSlipper(player: Player, character: Model)
	local tool = Instance.new("Tool")
	tool.Name = "Slipper"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.5, 0.35, 1.3)
	handle.Color = Color3.fromHex("7A4A3A")
	handle.Material = Enum.Material.Leather
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	local strap = Instance.new("Part")
	strap.Size = Vector3.new(0.56, 0.3, 0.5)
	strap.Color = Color3.fromHex("5C7088")
	strap.Material = Enum.Material.Fabric
	strap.CanCollide = false
	strap.Massless = true
	strap.CFrame = handle.CFrame * CFrame.new(0, 0.2, -0.3)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1, weld.Parent = handle, strap, strap
	strap.Parent = tool
	tool.Activated:Connect(function() slap(player) end)
	tool.Parent = character
end

---------------------------------------------------------------- start
function StealService.leave(s: any)
	StealService.giveBack(s.player)
	for player, c in carries do
		if c.from == s then release(player) end
	end
	for d in drops do
		if d.owner == s then
			d.model:Destroy()
			drops[d] = nil
		end
	end
	held[s.player], slapAt[s.player] = nil, nil
end

function StealService.onCharacter(player: Player, character: Model)
	local h = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not h then return end
	h.WalkSpeed = Tuning.walkSpeed
	h.Died:Connect(function() StealService.giveBack(player) end)
	giveSlipper(player, character)
end

function StealService.start()
	Yards.onSteal = steal
	Thieves.protected = StealService.protected
	Thieves.onDrop = function(trip, position)
		local loot, mut, stolen, target, owner = trip.loot, trip.lootMut, trip.stolen, trip.target, trip.owner
		if stolen then
			drop(target, loot[1], mut, position, function() returned({ from = target, uid = stolen, id = loot[1], mut = mut, model = nil :: any }) end)
		else
			drop(owner, loot[1], mut, position, function()
				for _, id in loot do Items.add(owner, id, mut) end
			end)
		end
	end
	Yards.onLock = function(s)
		local now = Data.now()
		if s.lockReady > now then
			return Net.tell(s.player, "Note", "lockWait", { Logic.clock(s.lockReady - now) }, "bad")
		end
		StealService.lock(s, Config.Steal.lockTime)
		s.lockReady = now + Config.Steal.lockTime + Config.Steal.lockCooldown
	end
	task.spawn(function()
		while true do
			task.wait(0.2)
			for player, c in table.clone(carries) do
				local s, root = Data.get(player), rootOf(player)
				if not s or not root then
					StealService.giveBack(player)
				elseif Yards.isHome(s, root.Position) then
					release(player)
					if Items.deliver(c.from, c.uid, s) then
						Net.tell(player, "Note", "stole", { { loot = c.id } }, "good")
						Net.tell(c.from.player, "Note", "lost", { { loot = c.id } }, "bad")
						Track.step(s, 6)
					else
						Items.giveBack(c.from, c.uid)
					end
				end
			end
			for d, till in drops do
				if os.clock() > till then
					drops[d] = nil
					d.model:Destroy()
					d.done()
				end
			end
		end
	end)
end
function StealService.lock(s: any, seconds: number)
	s.lockUntil = math.max(s.lockUntil, Data.now()) + seconds
	Data.touch(s, "lock")
	Net.tell(s.player, "Note", "lockOn", { Logic.clock(s.lockUntil - Data.now()) }, "good")
end
return StealService
