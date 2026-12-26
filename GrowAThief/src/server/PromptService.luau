--!strict
-- Creates ProximityPrompts. Texts are translated and hidden on the client by these attributes.
local CollectionService = game:GetService("CollectionService")
local PromptService = {}

export type Options = { text: string, object: string, owner: number?, notOwner: number?, hold: number?, arg: string?, distance: number?, id: string?, name: string? }
function PromptService.add(parent: Instance, o: Options, fn: ((Player) -> ())?): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.HoldDuration = o.hold or 0
	p.MaxActivationDistance = o.distance or 9
	p.RequiresLineOfSight = false
	p:SetAttribute("Text", o.text)
	p:SetAttribute("Object", o.object)
	p:SetAttribute("Arg", o.arg)
	p:SetAttribute("Id", o.id)
	p:SetAttribute("Name", o.name)
	p:SetAttribute("OnlyFor", o.owner)
	p:SetAttribute("NotFor", o.notOwner)
	CollectionService:AddTag(p, "Prompt")
	if fn then
		p.Triggered:Connect(function(player)
			if (o.owner and player.UserId ~= o.owner) or (o.notOwner and player.UserId == o.notOwner) then return end
			fn(player)
		end)
	end
	p.Parent = parent
	return p
end
-- Invisible point in the world that holds a prompt
function PromptService.point(position: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = "Point"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = position
	part.Parent = parent
	return part
end
return PromptService
