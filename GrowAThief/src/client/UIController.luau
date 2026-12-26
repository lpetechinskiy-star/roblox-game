--!strict
-- Components: text, Button, Panel, Card, Counter, model pictures. Sizes and colours only from Theme.UI.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Look = require(Shared.Look)
local Logic = require(Shared.Logic)
local Spawner = require(Shared.Spawner)
local Theme = require(Shared.Theme)
local Sound = require(script.Parent.SoundController)

local UI = {}
local U, M = Theme.UI, Theme.Motion
local PURSE = 220 -- place of the coins in the corner
local MIN_SCALE = 0.75 -- on phones the interface may not follow the height further down

local gui = Instance.new("ScreenGui")
gui.Name = "Game"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
UI.gui = gui
local scale = Instance.new("UIScale")
scale.Parent = gui

-- Screen size in interface units
function UI.screen(): Vector2
	return gui.AbsoluteSize / scale.Scale
end
-- Height of a comfortable button in interface units
function UI.touch(): number
	return math.ceil(math.max(U.minTouch / scale.Scale, U.minTouch + 8))
end

function UI.make(class: string, props: { [string]: any }, children: { Instance }?): any
	local o: any = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	for key, value in props do o[key] = value end
	for _, child in children or {} do child.Parent = o end
	o.Parent = parent
	return o
end
function UI.round(o: Instance, radius: number?)
	UI.make("UICorner", { CornerRadius = UDim.new(0, radius or U.radius), Parent = o })
end
function UI.stroke(o: Instance, color: Color3?, transparency: number?): UIStroke
	return UI.make("UIStroke", { Color = color or U.paper, Transparency = transparency or 0.82, Thickness = U.stroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = o })
end
function UI.text(props: { [string]: any }): TextLabel
	local base: { [string]: any } = { BackgroundTransparency = 1, FontFace = U.body, TextColor3 = U.paper, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" }
	for key, value in props do base[key] = value end
	return UI.make("TextLabel", base)
end
-- Long texts get smaller instead of leaving their place
function UI.fit(label: TextLabel | TextButton, min: number)
	label.TextScaled = true
	UI.make("UITextSizeConstraint", { MaxTextSize = label.TextSize, MinTextSize = min, Parent = label })
end
function UI.glass(props: { [string]: any }): Frame
	local base: { [string]: any } = { BackgroundColor3 = U.ink, BackgroundTransparency = U.panelTransparency }
	for key, value in props do base[key] = value end
	local f = UI.make("Frame", base)
	UI.round(f)
	UI.stroke(f)
	return f
end

function UI.button(props: { [string]: any }, accent: boolean, onTap: () -> ()): TextButton
	local base: { [string]: any } = {
		AutoButtonColor = false, FontFace = U.body, TextSize = 20, TextColor3 = U.paper, BackgroundColor3 = if accent then U.action else U.paper,
		BackgroundTransparency = if accent then 0 else 0.9, Text = "",
	}
	for key, value in props do base[key] = value end
	local b: TextButton = UI.make("TextButton", base)
	UI.round(b)
	if not accent then UI.stroke(b) end
	local s = UI.make("UIScale", { Parent = b })
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			TweenService:Create(s, M.press, { Scale = U.pressScale }):Play()
		end
	end)
	b.InputEnded:Connect(function() TweenService:Create(s, M.press, { Scale = 1 }):Play() end)
	b.Activated:Connect(function()
		Sound.play("press")
		onTap()
	end)
	return b
end
-- Accent when possible, quiet when not
function UI.enable(b: TextButton, on: boolean)
	b.BackgroundColor3 = if on then U.action else U.paper
	b.BackgroundTransparency = if on then 0 else 0.92
	b.TextColor3 = if on then U.paper else U.mute
end

-- Chosen tab: brighter glass, no accent colour
function UI.select(b: TextButton, on: boolean)
	b.BackgroundColor3 = U.paper
	b.BackgroundTransparency = if on then 0.78 else 0.95
	b.TextColor3 = if on then U.paper else U.mute
end

---------------------------------------------------------------- rolling number
function UI.counter(label: TextLabel, suffix: string?): (number) -> ()
	local shown, goal = 0, 0
	local running = false
	return function(value: number)
		goal = value
		if running then return end
		running = true
		task.spawn(function()
			while math.abs(goal - shown) >= 1 do
				shown += (goal - shown) * math.min(1, RunService.RenderStepped:Wait() * 9)
				label.Text = Logic.fmt(shown + 0.5) .. (suffix or "")
			end
			shown = goal
			label.Text = Logic.fmt(shown) .. (suffix or "")
			running = false
		end)
	end
end

---------------------------------------------------------------- pictures of real models
type Picture = { frame: ViewportFrame, model: Model, speed: number }
local pictures: { [Picture]: boolean } = {}
function UI.picture(props: { [string]: any }, kind: "character" | "prop", name: string, mut: string?, shadow: boolean?): ViewportFrame
	local base: { [string]: any } = { BackgroundTransparency = 1, Ambient = Color3.fromHex("A9A7A2"), LightColor = Color3.fromHex("FFF1DA"), LightDirection = Vector3.new(-1, -1.2, -0.8) }
	for key, value in props do base[key] = value end
	local frame: ViewportFrame = UI.make("ViewportFrame", base)
	local world = UI.make("WorldModel", { Parent = frame })
	local model = if kind == "character" then Spawner.character(name, CFrame.new(), 1, world) else Spawner.prop(name, CFrame.new(), 1, world)
	if mut then Look.mutate(model, mut) end
	if shadow then
		for _, p in model:GetDescendants() do
			if p:IsA("MeshPart") then p.TextureID = "" end
			if p:IsA("BasePart") then
				p.Color = Color3.new()
				p.Material = Enum.Material.SmoothPlastic
				p.Reflectance = 0
			end
		end
		frame.Ambient = Color3.new()
		frame.LightColor = Color3.new()
	end
	local cf, size = model:GetBoundingBox()
	local camera = UI.make("Camera", { FieldOfView = 30, Parent = frame })
	local distance = math.max(size.Y, size.X, size.Z) * 0.62 / math.tan(math.rad(15))
	camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, size.Y * 0.18, distance), cf.Position)
	frame.CurrentCamera = camera
	model:PivotTo(CFrame.Angles(0, 0.45, 0))
	if not shadow then
		local p = { frame = frame, model = model, speed = 0.5 }
		pictures[p] = true
		frame.Destroying:Connect(function() pictures[p] = nil end)
	end
	return frame
end

---------------------------------------------------------------- panels: only one is open
type Panel = { frame: Frame, body: Frame, title: TextLabel, open: () -> (), close: () -> (), isOpen: boolean, resize: (() -> ())? }
local current: Panel?
UI.onBusy = nil :: ((boolean) -> ())?
function UI.panel(width: number, height: number, side: "center" | "right"): Panel
	local frame = UI.glass({ Visible = false, Active = true, AnchorPoint = if side == "center" then Vector2.new(0.5, 0.5) else Vector2.new(1, 0.5), Parent = gui, ZIndex = 5 })
	local s = UI.make("UIScale", { Parent = frame })
	local title = UI.text({ Position = UDim2.fromOffset(U.pad + 4, U.pad), Size = UDim2.new(1, -110, 0, 34), FontFace = U.title, TextSize = 26, Parent = frame })
	local body = UI.make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(U.pad, 62), Size = UDim2.new(1, -U.pad * 2, 1, -62 - U.pad), Parent = frame })
	local panel: Panel
	local x = UI.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), TextSize = 22, Text = "×", BackgroundTransparency = 1 }, false, function() panel.close() end)
	x.Parent = frame
	local p: Panel = {
		frame = frame, body = body, title = title, isOpen = false,
		open = function()
			if current and current ~= panel then current.close() end
			current = panel
			if UI.onBusy then UI.onBusy(true) end
			local screen = UI.screen()
			local w = math.min(width, screen.X - PURSE - 12)
			frame.Size = UDim2.fromOffset(w, math.min(height, screen.Y - 24))
			-- On narrow screens the window moves aside, the coins stay visible
			frame.Position = if side == "center" then UDim2.new(0, math.max(screen.X / 2, PURSE + w / 2), 0.5, 0) else UDim2.new(1, -16, 0.5, 0)
			x.Size = UDim2.fromOffset(UI.touch(), math.min(UI.touch(), 60))
			if panel.resize then panel.resize() end
			if not panel.isOpen then
				Sound.play("open")
				s.Scale = 0.94
				TweenService:Create(s, M.open, { Scale = 1 }):Play()
			end
			panel.isOpen = true
			frame.Visible = true
		end,
		close = function()
			if not panel.isOpen then return end
			panel.isOpen = false
			if current == panel then
				current = nil
				if UI.onBusy then UI.onBusy(false) end
			end
			local t = TweenService:Create(s, M.close, { Scale = 0.94 })
			t.Completed:Once(function()
				if not panel.isOpen then frame.Visible = false end
			end)
			t:Play()
		end,
	}
	panel = p
	return panel
end
function UI.busy(): boolean
	return current ~= nil
end
function UI.closeAll()
	if current then current.close() end
end
function UI.scroll(parent: Instance, cell: UDim2): ScrollingFrame
	local f = UI.make("ScrollingFrame", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4, ScrollBarImageColor3 = U.mute, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = parent,
	})
	UI.make("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), Parent = f })
	UI.make("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(U.gap, U.gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = f })
	return f
end
function UI.clear(parent: Instance)
	for _, c in parent:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
end

---------------------------------------------------------------- one quiet line of news
local lines: { { text: string, kind: string } } = {}
local showing = false
function UI.note(text: string, kind: string?)
	if #lines > 3 then table.remove(lines, 1) end
	table.insert(lines, { text = text, kind = kind or "good" })
	if showing then return end
	showing = true
	task.spawn(function()
		while #lines > 0 do
			local line = table.remove(lines, 1) :: any
			local f = UI.glass({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), Size = UDim2.fromOffset(0, 44), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 8, Parent = gui })
			UI.make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), Parent = f })
			UI.make("UISizeConstraint", { MaxSize = Vector2.new(UI.screen().X - 40, 60), Parent = f })
			local color = if line.kind == "bad" then U.bad elseif line.kind == "event" then U.coin else U.paper
			UI.text({ Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, TextTruncate = Enum.TextTruncate.None, TextSize = 19, Text = line.text, TextColor3 = color, Parent = f })
			local s = UI.make("UIScale", { Scale = 0.9, Parent = f })
			TweenService:Create(s, M.open, { Scale = 1 }):Play()
			task.wait(if #lines > 0 then 1.5 else 2.8)
			TweenService:Create(s, M.close, { Scale = 0.9 }):Play()
			task.wait(M.close.Time)
			f:Destroy()
		end
		showing = false
	end)
end

function UI.start()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local function resize()
		local height = gui.AbsoluteSize.Y
		if height > 0 then scale.Scale = math.clamp(height / 1080, MIN_SCALE, 1.6) end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	RunService.RenderStepped:Connect(function(dt)
		if not current then return end
		for p in pictures do
			if p.frame.Visible then p.model:PivotTo(p.model:GetPivot() * CFrame.Angles(0, dt * p.speed, 0)) end
		end
	end)
end
return UI
