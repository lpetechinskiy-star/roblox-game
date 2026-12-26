--!strict
-- Gives out yards and keeps everything that stands in them in step with the data.
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Logic = require(Shared.Logic)
local Look = require(Shared.Look)
local MapData = require(Shared.MapData)
local Path = require(Shared.Path)
local Spawner = require(Shared.Spawner)
local Theme = require(Shared.Theme)
local Tuning = require(Shared.Tuning)
local Data = require(script.Parent.DataService)
local Prompts = require(script.Parent.PromptService)

local YardService = {}
-- Set by other services, so that this one does not depend on them
YardService.onSteal = nil :: ((Player, any, string) -> ())?
YardService.onBuySpot = nil :: ((any, string) -> ())?
YardService.onBag = nil :: ((any) -> ())?
YardService.onLock = nil :: ((any) -> ())?
YardService.onDaily = nil :: ((any) -> ())?

type Yard = { folder: Folder, sign: TextLabel, spawn: SpawnLocation, owner: any, things: { [string]: { sig: string, model: Instance } } }
local yards: { Yard } = {}
local SHELF_TOP, BED_TOP = 1.28, 0.85

local function at(yard: number, spot: Vector3, up: number): CFrame
	return MapData.Yards[yard] * CFrame.new(spot + Vector3.yAxis * up)
end

function YardService.build()
	local root = Instance.new("Folder")
	root.Name = "Yards"
	root.Parent = workspace
	for i = 1, #MapData.Yards do
		local folder = Instance.new("Folder")
		folder.Name = "Yard" .. i
		folder.Parent = root
		local spawn = Instance.new("SpawnLocation")
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.CanQuery = false
		spawn.Transparency = 1
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Size = Vector3.new(4, 0.2, 4)
		-- Look into the yard, at the beds
		spawn.CFrame = at(i, MapData.Spots.spawn, 0.3) * CFrame.Angles(0, -0.35, 0)
		spawn.Parent = folder
		local board = Instance.new("Part")
		board.Name = "Sign"
		board.Anchored = true
		board.CanCollide = false
		board.Material = Enum.Material.WoodPlanks
		board.Color = Theme.Yards[i]
		board.Size = Vector3.new(7.5, 1.5, 0.25)
		board.CFrame = at(i, Vector3.new(-9, 0, -6.1), 7.6)
		board.Parent = folder
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back -- +Z, the street side
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 1
		gui.Parent = board
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(0.92, 0.7)
		text.Position = UDim2.fromScale(0.04, 0.15)
		text.FontFace = Theme.UI.title
		text.TextColor3 = Theme.UI.paper
		text.TextScaled = true
		text.Text = ""
		text.Parent = gui
		yards[i] = { folder = folder, sign = text, spawn = spawn, owner = nil, things = {} }
	end
end

function YardService.assign(s: any): boolean
	for i, yard in yards do
		if not yard.owner then
			yard.owner = s
			s.yard = i
			yard.sign.Text = s.player.DisplayName
			s.player.RespawnLocation = yard.spawn
			return true
		end
	end
	return false
end

function YardService.release(s: any)
	local yard = yards[s.yard]
	if not yard or yard.owner ~= s then return end
	yard.owner = nil
	yard.sign.Text = ""
	for _, thing in yard.things do thing.model:Destroy() end
	yard.things = {}
end

-- Yard and session at a world position
function YardService.ownerAt(position: Vector3): any
	for i, yard in yards do
		if yard.owner and Path.inYard(i, position, Tuning.yardHalf) then return yard.owner end
	end
	return nil
end
function YardService.isHome(s: any, position: Vector3): boolean
	return s.yard > 0 and Path.inYard(s.yard, position, Tuning.yardHalf)
end
function YardService.position(s: any, spot: Vector3): Vector3
	return Path.spot(s.yard, spot)
end

local function mailbox(yard: number): Vector3
	local gate = Path.spot(yard, MapData.Spots.gate)
	local best, distance = Path.spot(yard, MapData.Spots.gate + Vector3.new(4, 0, 0)), 12
	local map = workspace:FindFirstChild("Map")
	for _, m in if map then map:GetChildren() else {} do
		if m.Name == "Mailbox" and m:IsA("Model") then
			local p = m:GetPivot().Position
			if (p - gate).Magnitude < distance then best, distance = p, (p - gate).Magnitude end
		end
	end
	return best
end

-- Brings the yard in line with the data: builds what is new, removes what is gone
function YardService.render(s: any)
	local yard = yards[s.yard]
	if not yard or yard.owner ~= s then return end
	local d, id, n = s.d, s.player.UserId, s.yard
	local want: { [string]: { sig: string, make: () -> Instance } } = {}
	local spots = MapData.Spots

	for i, bed in d.beds do
		want["bed" .. i] = { sig = "bed" .. bed.id, make = function()
			local m = Spawner.prop("Garden_Bed", at(n, spots.beds[i], 0), 1, yard.folder)
			Look.hit(m, "bed", id, tostring(i))
			if bed.id == "" then
				Prompts.add(m:FindFirstChild("Hit") :: Instance, { text = "pPlant", object = "oBed", owner = id })
			end
			return m
		end }
		if bed.id ~= "" then
			want["sprout" .. i] = { sig = bed.id .. bed.done, make = function()
				local m = Spawner.prop("Sprout", at(n, spots.beds[i], BED_TOP), 1, yard.folder)
				CollectionService:AddTag(m, "Sprout")
				return m
			end }
		end
	end
	for i = 1, d.shelves do
		want["shelf" .. i] = { sig = "shelf", make = function()
			local m = Spawner.prop("Shelf", at(n, spots.shelves[i], 0), 1, yard.folder)
			Look.hit(m, "shelf", id, tostring(i))
			return m
		end }
	end
	for _, item in d.items do
		if s.taken[item.uid] then continue end
		want["item" .. item.uid] = { sig = tostring(item.slot), make = function()
			local m = Spawner.prop(item.id, at(n, spots.shelves[item.slot], SHELF_TOP), 1, yard.folder)
			Look.mutate(m, item.mut)
			Look.hit(m, "item", id, item.uid)
			m:SetAttribute("Label", item.id)
			m:SetAttribute("Income", Logic.itemIncome(item))
			CollectionService:AddTag(m, "Label")
			Prompts.add(m:FindFirstChild("Hit") :: Instance, { text = "pSteal", object = "", name = item.id, notOwner = id, hold = Config.Steal.holdToSteal }, function(player)
				if YardService.onSteal then YardService.onSteal(player, s, item.uid) end
			end)
			return m
		end }
	end
	for _, g in d.guards do
		local cfg = Logic.Guards[g.id]
		want["guard" .. g.slot] = { sig = g.id, make = function()
			local m = Spawner.character(cfg.model, at(n, spots.guards[g.slot], 0), 1, yard.folder)
			Look.hit(m, "guard", id, tostring(g.slot))
			m:SetAttribute("GuardKey", n .. ":" .. g.slot)
			m:SetAttribute("Label", g.id)
			m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
			CollectionService:AddTag(m, "Guard")
			CollectionService:AddTag(m, "Label")
			return m
		end }
	end
	-- Thieves that do not run stand behind the beds
	local now = Data.now()
	for i, t in Logic.ranked(d.thieves) do
		local place = i - Config.Max.activeThieves
		if place < 1 or place > #spots.beds then continue end
		local age = Logic.age(t.at, now)
		want["idle" .. t.uid] = { sig = place .. age.id, make = function()
			local m = Spawner.character(Logic.Thieves[t.id].model, at(n, spots.beds[place] + Vector3.new(0, 0, -3.6), 0), age.scale, yard.folder)
			Look.mutate(m, t.mut)
			Look.hit(m, "thief", id, t.uid)
			m:SetAttribute("Label", t.id)
			CollectionService:AddTag(m, "Label")
			CollectionService:AddTag(m, "Idle")
			return m
		end }
	end
	-- Places that can be bought next
	local function offer(kind: string, spot: Vector3?, price: number?, object: string)
		if not spot or not price then return end
		want["offer" .. kind] = { sig = tostring(price), make = function()
			local p = Prompts.point(at(n, spot, 1.5).Position, yard.folder)
			Prompts.add(p, { text = "pSpot", object = object, owner = id, arg = Logic.fmt(price), hold = 0.4, distance = 6 }, function()
				if YardService.onBuySpot then YardService.onBuySpot(s, kind) end
			end)
			return p
		end }
	end
	offer("bed", spots.beds[#d.beds + 1], Logic.bedPrice(#d.beds + 1), "oBed")
	offer("shelf", spots.shelves[d.shelves + 1], Logic.shelfPrice(d.shelves + 1), "oShelf")
	want.gate = { sig = "gate", make = function()
		local p = Prompts.point(at(n, spots.gate, 3).Position, yard.folder)
		Prompts.add(p, { text = "pLock", object = "oGate", owner = id, hold = 0.4, distance = 7 }, function()
			if YardService.onLock then YardService.onLock(s) end
		end)
		return p
	end }
	if Logic.daily(d.daily, now) then
		want.mail = { sig = "mail", make = function()
			local p = Prompts.point(mailbox(n) + Vector3.yAxis * 2.5, yard.folder)
			Prompts.add(p, { text = "pDaily", object = "oMail", owner = id, distance = 7 }, function()
				if YardService.onDaily then YardService.onDaily(s) end
			end)
			return p
		end }
	end
	if d.bag > 0 then
		want.bag = { sig = "bag", make = function()
			local m = Instance.new("Model")
			local cf = at(n, spots.bag, 0)
			local function lump(size: Vector3, y: number)
				local p = Instance.new("Part")
				p.Shape = Enum.PartType.Ball
				p.Anchored = true
				p.CanCollide = false
				p.Material = Enum.Material.Fabric
				p.Color = Color3.fromHex("8A6B45")
				p.Size = size
				p.CFrame = cf * CFrame.new(0, y, 0)
				p.Parent = m
			end
			lump(Vector3.one * 2.8, 1.2)
			lump(Vector3.one * 1.3, 2.7)
			m.Name = "Bag"
			m.Parent = yard.folder
			Look.hit(m, "bag", id, "")
			Prompts.add(m:FindFirstChild("Hit") :: Instance, { text = "pBag", object = "oBag", owner = id }, function()
				if YardService.onBag then YardService.onBag(s) end
			end)
			return m
		end }
	end

	for key, thing in yard.things do
		if not want[key] or want[key].sig ~= thing.sig then
			thing.model:Destroy()
			yard.things[key] = nil
		end
	end
	for key, w in want do
		if not yard.things[key] then yard.things[key] = { sig = w.sig, model = w.make() } end
	end
end
return YardService
