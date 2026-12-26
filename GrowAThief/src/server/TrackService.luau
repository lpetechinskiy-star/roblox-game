--!strict
-- Analytics: onboarding funnel and economy
local AnalyticsService = game:GetService("AnalyticsService")
local TrackService = {}
local STEPS = { "join", "planted", "hatched", "first loot", "second seed", "first steal", "10 minutes" }

function TrackService.step(s: any, step: number)
	-- Each step is logged once in the life of a player, saved as bits
	local bit = bit32.lshift(1, step)
	if bit32.band(s.d.funnel, bit) ~= 0 then return end
	s.d.funnel = bit32.bor(s.d.funnel, bit)
	task.spawn(pcall, function()
		AnalyticsService:LogOnboardingFunnelStepEvent(s.player, step, STEPS[step])
	end)
end
function TrackService.coins(s: any, amount: number, why: string)
	if amount == 0 then return end
	task.spawn(pcall, function()
		AnalyticsService:LogEconomyEvent(s.player, if amount > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			"Coins", math.abs(amount), math.floor(s.d.coins), Enum.AnalyticsEconomyTransactionType.Gameplay.Name, why)
	end)
end
return TrackService
