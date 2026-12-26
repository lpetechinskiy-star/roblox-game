--!strict
-- The look of the game in one place. Scripts read colours, light and UI sizes from here and never invent their own.
local hex = Color3.fromHex
local Theme = {}

-- World: a real street on a late sunny afternoon. Natural, slightly dusty colours; only characters and loot are saturated.
-- Building, tree and road materials come from Assets.luau and MapBuilder, do not repaint them.
Theme.World = { grass = hex("5C7040") }
-- Natural roof shingle colours, one per yard, so that players find home at a glance.
Theme.Yards = { hex("96453A"), hex("B07F38"), hex("55703F"), hex("3F7180"), hex("5D5480"), hex("8F5468") }

-- LightingStyle = Realistic and PrioritizeLightingQuality = on are set by hand in Studio.
Theme.Light = {
	Lighting = {
		ClockTime = 16.2, GeographicLatitude = 35, Brightness = 2.8, ExposureCompensation = 0.15,
		Ambient = hex("5E6470"), OutdoorAmbient = hex("8A8F9C"), ColorShift_Top = hex("FFE9C8"),
		EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1, ShadowSoftness = 0.25, GlobalShadows = true,
	},
	Atmosphere = { Density = 0.27, Offset = 0.1, Color = hex("D3DCE6"), Decay = hex("C9A987"), Glare = 0.2, Haze = 1.2 },
	ColorCorrectionEffect = { Brightness = 0, Contrast = 0.08, Saturation = -0.04, TintColor = hex("FFFBF5") },
	BloomEffect = { Intensity = 0.25, Size = 20, Threshold = 1.9 },
	Clouds = { Cover = 0.55, Density = 0.6, Color = hex("FFFFFF") }, -- parent: workspace.Terrain
	SunRaysEffect = { Intensity = 0.04, Spread = 0.6 },
}
-- Targets for the "Night of Thieves" event, tween 4 s.
Theme.Night = { ClockTime = 21.2, Brightness = 1.1, Ambient = hex("3B3A6B"), OutdoorAmbient = hex("4A4C86"), ExposureCompensation = 0.3 }

Theme.UI = {
	ink = hex("15171C"), paper = hex("F4F1EA"), coin = hex("E8B23A"), good = hex("3FA45B"), bad = hex("D14B43"), action = hex("E0762B"), mute = hex("8B8D94"),
	-- Check Russian text on screen first; if letters fall back to another font, pick a Roblox family that has Cyrillic.
	title = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy),
	body = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold),
	radius = 10, stroke = 1.5, gap = 10, pad = 14, minTouch = 48,
	panelTransparency = 0.12, -- dark glass panels: ink colour, thin light stroke, no thick outlines
	pressScale = 0.95,
}
Theme.Motion = {
	press = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	pop = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	open = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	close = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	-- Models have no skeleton: running is bob + sway + squash on the client.
	runBob = 0.35, runSway = math.rad(7), runRate = 11, idleRate = 3, idleBob = 0.08,
}

return Theme
