--!strict
-- Translates prompts and board titles, hides prompts that are not for this player.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Logic = require(Shared.Logic)
local Seeds = require(script.Parent.SeedsController)
local State = require(script.Parent.StateController)

local Prompts = {}
local function prompt(p: Instance)
	if not p:IsA("ProximityPrompt") then return end
	local me = Players.LocalPlayer.UserId
	local only, never = p:GetAttribute("OnlyFor"), p:GetAttribute("NotFor")
	if (only and only ~= me) or (never and never == me) then
		p.Enabled = false
		return
	end
	local key, object, arg, name = p:GetAttribute("Text") :: string, p:GetAttribute("Object") :: string, p:GetAttribute("Arg"), p:GetAttribute("Name") :: string?
	p.ActionText = if arg then State.text(key, arg) else State.text(key)
	p.ObjectText = if name and Logic.Loot[name] then State.name(Logic.Loot[name]) elseif object ~= "" then State.text(object) else ""
end
local function text(t: Instance)
	if not t:IsA("TextLabel") then return end
	local function set()
		local key, name = t:GetAttribute("Text") :: string?, t:GetAttribute("Name") :: string?
		t.Text = if key then State.text(key) elseif name and Logic.Thieves[name] then State.name(Logic.Thieves[name]) else ""
	end
	t.AttributeChanged:Connect(set)
	set()
end
function Prompts.start()
	for tag, fn in { Prompt = prompt, Text = text } :: { [string]: (Instance) -> () } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
		for _, o in CollectionService:GetTagged(tag) do fn(o) end
	end
	ProximityPromptService.PromptTriggered:Connect(function(p)
		local key = p:GetAttribute("Text")
		if key == "pPlant" or key == "pBuySeeds" then Seeds.open("thieves") end
	end)
end
return Prompts
