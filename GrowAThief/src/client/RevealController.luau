--!strict
-- A thief hatches. Rare and better: the camera looks at the bed for a moment. Tap to skip.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Logic = require(Shared.Logic)
local Look = require(Shared.Look)
local MapData = require(Shared.MapData)
local Net = require(Shared.Net)
local Spawner = require(Shared.Spawner)
local Theme = require(Shared.Theme)
local Hud = require(script.Parent.HudController)
local Sound = require(script.Parent.SoundController)
local State = require(script.Parent.StateController)
local UI = require(script.Parent.UIController)

local Reveal = {}
local HOLD, MOVE = 2.5, 0.6
local busy = false

local function show(e: any)
	local cfg = Logic.Thieves[e.id]
	local rarity = (Config.Rarity :: any)[cfg.rarity]
	Hud.fx("hatch", e.position)
	Sound.play("hatch", e.position)
	if (rarity.order < 2 and e.mut == "normal") or busy or UI.busy() or Players.LocalPlayer:GetAttribute("Carrying") then
		UI.note(State.text("hatched", State.name(cfg), State.name(cfg.say)), "good")
		return
	end
	busy = true
	Hud.visible(false)
	local camera = workspace.CurrentCamera
	local before = camera.CFrame
	local front = MapData.Yards[e.yard].LookVector * -1
	local side = MapData.Yards[e.yard].RightVector
	local base = CFrame.lookAlong(e.position + Vector3.yAxis * 0.8, -front)
	local model = Spawner.character(cfg.model, base * CFrame.new(0, -5, 0), 0.8, workspace)
	Look.mutate(model, e.mut)
	local light = UI.make("PointLight", { Color = Color3.fromHex("FFDFA8"), Range = 16, Brightness = 0, Shadows = false, Parent = model.PrimaryPart })

	local skipped = false
	local tap = UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then skipped = true end
	end)
	local card = UI.glass({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(520, 118), Parent = UI.gui })
	local center = Enum.TextXAlignment.Center
	local mut = if e.mut == "normal" then "" else State.name(Logic.Mutations[e.mut]) .. ", "
	UI.fit(UI.text({ Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 34), FontFace = Theme.UI.title, TextSize = 28, TextXAlignment = center, Text = State.name(cfg), Parent = card }), 16)
	UI.text({ Position = UDim2.fromOffset(16, 47), Size = UDim2.new(1, -32, 0, 22), TextSize = 17, TextXAlignment = center, TextColor3 = rarity.color, Text = mut .. State.name(rarity), Parent = card })
	UI.fit(UI.text({ Position = UDim2.fromOffset(16, 74), Size = UDim2.new(1, -32, 0, 26), TextSize = 19, TextXAlignment = center, TextColor3 = Theme.UI.mute, Text = "“" .. State.name(cfg.say) .. "”", Parent = card }), 12)

	camera.CameraType = Enum.CameraType.Scriptable
	local view = CFrame.lookAt(e.position + front * 11 + side * 2.5 + Vector3.yAxis * 5, e.position + Vector3.yAxis * 2.8)
	TweenService:Create(camera, TweenInfo.new(MOVE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = view }):Play()
	TweenService:Create(light, TweenInfo.new(MOVE), { Brightness = 1.4 }):Play()
	local start = os.clock()
	while os.clock() - start < HOLD + MOVE and not skipped do
		RunService.RenderStepped:Wait()
		local k = math.clamp((os.clock() - start - MOVE * 0.7) / 0.8, 0, 1)
		local rise = TweenService:GetValue(k, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		model:PivotTo(base * CFrame.new(0, -5 * (1 - rise), 0) * CFrame.Angles(0, math.sin((os.clock() - start) * 1.6) * 0.25, 0))
	end
	tap:Disconnect()
	card:Destroy()
	local back = TweenService:Create(camera, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { CFrame = before })
	back:Play()
	back.Completed:Wait()
	camera.CameraType = Enum.CameraType.Custom
	model:Destroy()
	Hud.visible(true)
	busy = false
end
function Reveal.start()
	Net.listen("Reveal", show)
end
return Reveal
