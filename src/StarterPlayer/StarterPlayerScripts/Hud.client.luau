local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))
local RunState = ReplicatedStorage:WaitForChild("RunState")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local ActionRemote = Remotes:WaitForChild("Action")
local NotifyRemote = Remotes:WaitForChild("Notify")
local RunEndedRemote = Remotes:WaitForChild("RunEnded")

local C_PANEL = Color3.fromRGB(16, 14, 18)
local C_PANEL_ALT = Color3.fromRGB(26, 22, 28)
local C_BORDER = Color3.fromRGB(92, 74, 50)
local C_TEXT = Color3.fromRGB(232, 220, 196)
local C_TEXT_DIM = Color3.fromRGB(148, 138, 122)
local C_EMBER = Color3.fromRGB(240, 142, 52)
local C_DANGER = Color3.fromRGB(200, 52, 44)
local C_DANGER_BRIGHT = Color3.fromRGB(255, 92, 80)
local C_CYAN = Color3.fromRGB(120, 220, 235)
local C_GOOD = Color3.fromRGB(92, 174, 102)
local C_HUNGER = Color3.fromRGB(216, 158, 62)
local C_TRACK = Color3.fromRGB(34, 30, 36)

local FONT_HEAD = Enum.Font.Fondamento
local FONT_BODY = Enum.Font.GothamMedium

local ROMAN_LEVELS = { "I", "II", "III", "IV", "V", "VI" }

local function getNumberAttr(instance, name, defaultValue)
	local val = instance:GetAttribute(name)
	if type(val) == "number" then
		return val
	end
	return defaultValue
end

local function getBoolAttr(instance, name, defaultValue)
	local val = instance:GetAttribute(name)
	if type(val) == "boolean" then
		return val
	end
	return defaultValue
end

local function getStringAttr(instance, name, defaultValue)
	local val = instance:GetAttribute(name)
	if type(val) == "string" then
		return val
	end
	return defaultValue
end

local function addCorner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 6)
	corner.Parent = parent
	return corner
end

local function addStroke(parent, color, thickness, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or C_BORDER
	stroke.Thickness = thickness or 1
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function addPadding(parent, top, right, bottom, left)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, top or 0)
	pad.PaddingRight = UDim.new(0, right or top or 0)
	pad.PaddingBottom = UDim.new(0, bottom or top or 0)
	pad.PaddingLeft = UDim.new(0, left or right or top or 0)
	pad.Parent = parent
	return pad
end

local function addGradient(parent, topColor, bottomColor, rotation)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(topColor, bottomColor)
	grad.Rotation = rotation or 90
	grad.Parent = parent
	return grad
end

local function makePanel(parent, props)
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = props.Color or C_PANEL
	frame.BackgroundTransparency = props.Transparency ~= nil and props.Transparency or 0.14
	frame.BorderSizePixel = 0
	frame.Size = props.Size or UDim2.new(1, 0, 0, 32)
	frame.Position = props.Position or UDim2.new(0, 0, 0, 0)
	frame.AnchorPoint = props.AnchorPoint or Vector2.new(0, 0)
	if props.AutomaticSize then
		frame.AutomaticSize = props.AutomaticSize
	end
	if props.LayoutOrder then
		frame.LayoutOrder = props.LayoutOrder
	end
	if props.ZIndex then
		frame.ZIndex = props.ZIndex
	end
	if props.Visible ~= nil then
		frame.Visible = props.Visible
	end
	addCorner(frame, props.Radius or 6)
	local stroke = addStroke(frame, props.StrokeColor or C_BORDER, props.StrokeThickness or 1, props.StrokeTransparency or 0)
	frame.Parent = parent
	return frame, stroke
end

local function makeLabel(parent, props)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Font = props.Font or FONT_BODY
	label.Text = props.Text or ""
	label.TextColor3 = props.TextColor or C_TEXT
	label.TextSize = props.TextSize or 14
	label.TextXAlignment = props.XAlign or Enum.TextXAlignment.Left
	label.TextYAlignment = props.YAlign or Enum.TextYAlignment.Center
	label.TextWrapped = props.Wrapped or false
	label.TextTruncate = props.Truncate or Enum.TextTruncate.None
	label.Size = props.Size or UDim2.new(1, 0, 0, 18)
	label.Position = props.Position or UDim2.new(0, 0, 0, 0)
	label.AnchorPoint = props.AnchorPoint or Vector2.new(0, 0)
	if props.AutomaticSize then
		label.AutomaticSize = props.AutomaticSize
	end
	if props.LayoutOrder then
		label.LayoutOrder = props.LayoutOrder
	end
	if props.ZIndex then
		label.ZIndex = props.ZIndex
	end
	if props.Visible ~= nil then
		label.Visible = props.Visible
	end
	label.Parent = parent
	return label
end

local function makeButton(parent, props)
	local btn = Instance.new("TextButton")
	btn.Name = props.Name or btn.Name -- before it joins the gui: Input.client.luau looks at new buttons
	btn.BackgroundColor3 = props.Color or C_PANEL_ALT
	btn.BackgroundTransparency = props.Transparency ~= nil and props.Transparency or 0.1
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = props.AutoColor ~= false
	btn.Font = props.Font or FONT_BODY
	btn.Text = props.Text or ""
	btn.TextColor3 = props.TextColor or C_TEXT
	btn.TextSize = props.TextSize or 13
	btn.TextWrapped = props.Wrapped or false
	btn.Size = props.Size or UDim2.new(0, 72, 0, 36)
	btn.Position = props.Position or UDim2.new(0, 0, 0, 0)
	btn.AnchorPoint = props.AnchorPoint or Vector2.new(0, 0)
	if props.LayoutOrder then
		btn.LayoutOrder = props.LayoutOrder
	end
	if props.ZIndex then
		btn.ZIndex = props.ZIndex
	end
	if props.Visible ~= nil then
		btn.Visible = props.Visible
	end
	addCorner(btn, props.Radius or 6)
	local stroke = addStroke(btn, props.StrokeColor or C_BORDER, props.StrokeThickness or 1, 0)
	btn.Parent = parent
	return btn, stroke
end

local function makeBar(parent, props)
	local track = Instance.new("Frame")
	track.BackgroundColor3 = props.TrackColor or C_TRACK
	track.BackgroundTransparency = props.TrackTransparency or 0.1
	track.BorderSizePixel = 0
	track.Size = props.Size or UDim2.new(1, 0, 0, 10)
	track.Position = props.Position or UDim2.new(0, 0, 0, 0)
	track.AnchorPoint = props.AnchorPoint or Vector2.new(0, 0)
	track.ClipsDescendants = true
	if props.LayoutOrder then
		track.LayoutOrder = props.LayoutOrder
	end
	if props.Visible ~= nil then
		track.Visible = props.Visible
	end
	addCorner(track, props.Radius or 6)
	addStroke(track, C_BORDER, 1, 0.35)

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = props.FillColor or C_EMBER
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(props.InitialScale or 1, 1)
	fill.Parent = track
	addCorner(fill, props.Radius or 6)
	addGradient(fill, Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190), 90)

	track.Parent = parent
	return track, fill
end

-- Only what matters right now is on the screen: the day at the top, health and food above a few
-- buttons at the bottom. Everything else shows up when it is needed and leaves again.
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "GrimwatchHud"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false
screenGui.ClipToDeviceSafeArea = false
screenGui.DisplayOrder = 1 -- above the touch stick, so that a tap on a button is not a step
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local rootFrame = Instance.new("Frame")
rootFrame.Name = "HudRoot"
rootFrame.BackgroundTransparency = 1
rootFrame.AnchorPoint = Vector2.new(0.5, 0.5)
rootFrame.Position = UDim2.fromScale(0.5, 0.5)
rootFrame.Parent = screenGui
local uiScale, scaleChanged = Screen.fit(screenGui, rootFrame)

local function makeList(parent, props)
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = props.Size or UDim2.fromOffset(0, 0)
	frame.AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.XY
	frame.AnchorPoint = props.AnchorPoint or Vector2.zero
	frame.Position = props.Position or UDim2.new()
	frame.LayoutOrder = props.LayoutOrder or 0
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = props.Direction or Enum.FillDirection.Vertical
	layout.HorizontalAlignment = props.XAlign or Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = props.YAlign or Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, props.Gap or 5)
	layout.Parent = frame
	frame.Parent = parent
	return frame
end

-- Words straight on the world need an edge to stay readable
local function outlined(label)
	label.TextStrokeColor3 = Color3.fromRGB(12, 10, 14)
	label.TextStrokeTransparency = 0.35
	return label
end

-- Top: the day and the time left, in the strip next to Roblox's own buttons
local dayPill = makePanel(rootFrame, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	AutomaticSize = Enum.AutomaticSize.X,
	Size = UDim2.fromOffset(0, 30),
	Transparency = 0.35,
	StrokeTransparency = 1,
	Radius = 15,
})
addPadding(dayPill, 0, 14, 0, 14)
local dayLayout = Instance.new("UIListLayout")
dayLayout.FillDirection = Enum.FillDirection.Horizontal
dayLayout.VerticalAlignment = Enum.VerticalAlignment.Center
dayLayout.SortOrder = Enum.SortOrder.LayoutOrder
dayLayout.Padding = UDim.new(0, 8)
dayLayout.Parent = dayPill
local dayLabel = makeLabel(dayPill, {
	Font = FONT_HEAD, TextSize = 20, LayoutOrder = 1,
	AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30),
})
local timeLabel = makeLabel(dayPill, {
	TextSize = 14, TextColor = C_TEXT_DIM, LayoutOrder = 2,
	AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30),
})

-- Under it: a warning, the fire while you stand at it, and one message at a time
local topStack = makeList(rootFrame, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 4),
	YAlign = Enum.VerticalAlignment.Top,
})
local warnLabel = outlined(makeLabel(topStack, {
	Font = FONT_HEAD, TextSize = 18, LayoutOrder = 1, XAlign = Enum.TextXAlignment.Center,
	AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), Visible = false,
}))

-- Close to the Gloom, and in it: what takes the health, how far back, and how to push it away
local gloomCard, gloomStroke = makePanel(topStack, {
	Size = UDim2.fromOffset(300, 46), LayoutOrder = 0, Transparency = 0.15, StrokeColor = C_DANGER_BRIGHT, StrokeThickness = 2, Visible = false,
})
addPadding(gloomCard, 4, 10, 4, 10)
local gloomTitle = makeLabel(gloomCard, {
	Font = FONT_HEAD, TextSize = 18, XAlign = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 20),
})
local gloomHint = makeLabel(gloomCard, {
	TextSize = 13, XAlign = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 21), Size = UDim2.new(1, 0, 0, 16),
})
local function updateGloom()
	local zone = getNumberAttr(localPlayer, "Gloom", 0)
	gloomCard.Visible = zone > 0
	if zone == 2 then
		gloomTitle.Text = "The Gloom drains your health!"
		gloomTitle.TextColor3 = C_DANGER_BRIGHT
		gloomStroke.Color = C_DANGER_BRIGHT
		gloomHint.Text = string.format("Turn back to the fire: %d steps", getNumberAttr(localPlayer, "GloomDepth", 0) + 1)
	elseif zone == 1 then
		gloomTitle.Text = "The Gloom is near"
		gloomTitle.TextColor3 = C_EMBER
		gloomStroke.Color = C_EMBER
		gloomHint.Text = "It takes your health. Feed the fire to push it back"
	end
end

local fireCard = makePanel(topStack, {
	Size = UDim2.fromOffset(230, 40), LayoutOrder = 2, Transparency = 0.35, StrokeTransparency = 1, Visible = false,
})
addPadding(fireCard, 4, 10, 4, 10)
local fireLabel = makeLabel(fireCard, {
	Font = FONT_HEAD, TextSize = 16, TextColor = C_EMBER, Size = UDim2.fromOffset(54, 16),
})
local _, fireFill = makeBar(fireCard, {
	Position = UDim2.fromOffset(56, 4), Size = UDim2.new(1, -116, 0, 9), FillColor = C_EMBER, InitialScale = 0,
})
local fireCount = makeLabel(fireCard, {
	TextSize = 12, XAlign = Enum.TextXAlignment.Right, Position = UDim2.new(1, -58, 0, 0), Size = UDim2.fromOffset(58, 16),
})
local fireNext = makeLabel(fireCard, {
	TextSize = 11, TextColor = C_TEXT_DIM, XAlign = Enum.TextXAlignment.Center,
	Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 14),
})

local toasts = makeList(topStack, { LayoutOrder = 3, Gap = 4, YAlign = Enum.VerticalAlignment.Top })

-- Top right: friends. On a phone only the ones who are hurt
local friendList = makeList(rootFrame, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 4),
	XAlign = Enum.HorizontalAlignment.Right,
	YAlign = Enum.VerticalAlignment.Top,
	Gap = 3,
})

-- Bottom centre: noise, the bars, the buttons
local bottomStack = makeList(rootFrame, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -8),
	YAlign = Enum.VerticalAlignment.Bottom,
	Gap = 7,
})
local noiseLabel = outlined(makeLabel(bottomStack, {
	TextSize = 13, LayoutOrder = 1, XAlign = Enum.TextXAlignment.Center,
	AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 16), Visible = false,
}))

local bars = makeList(bottomStack, { LayoutOrder = 2, Direction = Enum.FillDirection.Horizontal, Gap = 12 })
-- A small picture and a bar, no words
local function makeVital(order, color)
	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromOffset(112, 18)
	box.LayoutOrder = order
	local _, fill = makeBar(box, { Position = UDim2.fromOffset(20, 4), Size = UDim2.new(1, -20, 0, 10), FillColor = color })
	box.Parent = bars
	return box, fill
end
local function makeSign(box, text, color)
	outlined(makeLabel(box, {
		Text = text, TextColor = color, TextSize = 18, XAlign = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(18, 18),
	}))
end
local healthBox, healthFill = makeVital(1, C_DANGER)
makeSign(healthBox, "♥", C_DANGER_BRIGHT)
local foodBox, foodFill = makeVital(2, C_HUNGER)
makeSign(foodBox, "🍖", C_TEXT)
local warmBox, warmFill = makeVital(3, C_CYAN)
makeSign(warmBox, "❄", C_CYAN)

local breathTrack, breathFill = makeBar(bottomStack, {
	LayoutOrder = 3, Size = UDim2.fromOffset(150, 4), FillColor = Color3.fromRGB(196, 206, 120), Visible = false,
})
local hotbar = makeList(bottomStack, { LayoutOrder = 4, Direction = Enum.FillDirection.Horizontal, Gap = 6 })

-- Bottom right on touch: Swing next to Roblox's jump button, and a row above it
local touchCluster = Instance.new("Frame")
touchCluster.Name = "TouchCluster"
touchCluster.BackgroundTransparency = 1
touchCluster.Size = UDim2.fromScale(1, 1)
touchCluster.Visible = false
touchCluster.Parent = rootFrame
local touchRow = makeList(touchCluster, {
	AnchorPoint = Vector2.new(1, 1),
	Direction = Enum.FillDirection.Horizontal,
	XAlign = Enum.HorizontalAlignment.Right,
	Gap = 8,
})

-- A button with a picture. keys = { keyboard, gamepad }
local slots = {}
local function makeSlot(name, picture, order, keys, onPress)
	local button, stroke = makeButton(hotbar, {
		Name = name,
		Size = UDim2.fromOffset(46, 46), LayoutOrder = order, Transparency = 0.3, Radius = 8, Visible = false,
	})
	local slot = { Button = button, Stroke = stroke, Keys = keys }
	slot.Key = outlined(makeLabel(button, {
		TextSize = 11, TextColor = C_TEXT_DIM, Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(20, 12), ZIndex = 3,
	}))
	slot.Count = outlined(makeLabel(button, {
		TextSize = 12, XAlign = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -2), Size = UDim2.fromOffset(40, 13), ZIndex = 3,
	}))
	function slot.show(id)
		if slot.Picture ~= id then
			slot.Picture = id
			if slot.View then
				slot.View:Destroy()
			end
			slot.View = ItemLook.picture(button, id)
		end
	end
	function slot.lit(on, color)
		stroke.Color = on and (color or C_EMBER) or C_BORDER
		stroke.Thickness = on and 2 or 1
	end
	if picture then
		slot.show(picture)
	end
	if onPress then
		button.Activated:Connect(onPress)
	end
	slots[name] = slot
	return slot
end
local function send(...)
	local message = { ... }
	return function()
		ActionRemote:FireServer(table.unpack(message))
	end
end
local function toggle(name) -- the bag, the map and the builder listen to these
	return function()
		localPlayer:SetAttribute(name, getNumberAttr(localPlayer, name, 0) + 1)
	end
end

local axeSlot = makeSlot("Axe", nil, 1, { "1", "" }, send("Equip", "Axe"))
local swordSlot = makeSlot("Sword", nil, 2, { "2", "" }, send("Equip", "Sword"))
local gunSlot = makeSlot("Gun", nil, 3, { "3", "" }, send("Equip", "Gun"))
local lanternSlot = makeSlot("Lantern", "Lantern", 4, { "F", "L1" }, send("Lantern"))
local bagSlot = makeSlot("Bag", "Bag", 5, { "Tab", "Sel" }, toggle("BagToggle"))
local buildSlot = makeSlot("Build", "Hammer", 6, { "G", "R1" }, toggle("BuildToggle"))
local mapSlot = makeSlot("Map", "Map", 7, { "M", "" }, toggle("MapToggle"))
local eatSlot = makeSlot("Eat", nil, 8, { "Q", "▲" }, send("Eat"))
local healSlot = makeSlot("Heal", nil, 9, { "B", "▼" }, send("Heal"))
lanternSlot.Button.Visible = true
bagSlot.Button.Visible = true

local lanternTrack, lanternFill = makeBar(lanternSlot.Button, {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -12, 0, 4), FillColor = C_CYAN,
})
local reloadTrack, reloadFill = makeBar(gunSlot.Button, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.6, 0, 0, 4), FillColor = C_GOOD,
})

-- Input.client.luau listens to the button with this name
local swingSlot = makeSlot("Swing", nil, 0, { "", "" })
swingSlot.Button.Size = UDim2.fromOffset(74, 74)
swingSlot.Button.AnchorPoint = Vector2.new(1, 1)
swingSlot.Button.Parent = touchCluster
swingSlot.lit(true)
swingSlot.Count.Position = UDim2.new(0.5, 20, 1, -8)
local runButton, runStroke = makeButton(touchRow, {
	Text = "Run", TextSize = 14, Size = UDim2.fromOffset(50, 50), LayoutOrder = 10, Transparency = 0.3,
})
runButton.Activated:Connect(function()
	ActionRemote:FireServer("Sprint", not getBoolAttr(localPlayer, "Sprinting", false))
end)
for _, button in { swingSlot.Button, runButton } do
	button.UICorner.CornerRadius = UDim.new(0.5, 0)
end

-- Bottom right on a computer: one word, and the list only when asked for
local keysPanel = makePanel(rootFrame, {
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -30), Size = UDim2.fromOffset(150, 0),
	AutomaticSize = Enum.AutomaticSize.Y, Transparency = 0.25, StrokeTransparency = 1, Visible = false,
})
addPadding(keysPanel, 8, 10, 8, 10)
do
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = keysPanel
	for i, line in { "Click", "Swing", "Shift", "Run", "E", "Use, pick up", "Tab", "Bag", "F", "Lantern", "Q", "Eat", "B", "Heal", "G", "Build", "H", "Take down", "M", "Map" } do
		if i % 2 == 1 then
			local row = makeLabel(keysPanel, { Text = line, TextSize = 12, TextColor = C_EMBER, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = i })
			row.Name = "Row" .. i
		else
			makeLabel(keysPanel["Row" .. i - 1], { Text = line, TextSize = 12, Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -44, 1, 0) })
		end
	end
end
local keysButton = outlined(makeButton(rootFrame, {
	Text = "K  Controls", TextSize = 12, TextColor = C_TEXT_DIM, Transparency = 1,
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -8), Size = UDim2.fromOffset(74, 18),
}))
keysButton.UIStroke:Destroy()
local function toggleKeys()
	keysPanel.Visible = keysButton.Visible and not keysPanel.Visible
end
keysButton.Activated:Connect(toggleKeys)
do
	local context = Instance.new("InputContext")
	context.Name = "GrimwatchKeys"
	local action = Instance.new("InputAction")
	action.Name = "ShowKeys"
	action.Type = Enum.InputActionType.Bool
	local binding = Instance.new("InputBinding")
	binding.KeyCode = Enum.KeyCode.K
	binding.Parent = action
	action.Pressed:Connect(toggleKeys)
	action.Parent = context
	context.Parent = ReplicatedStorage
end

-- 7: Vow panel
local vowPanel = makePanel(rootFrame, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromOffset(420, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	StrokeColor = C_CYAN,
	ZIndex = 25,
	Visible = false,
})
addPadding(vowPanel, 12, 12, 12, 12)
addGradient(vowPanel, Color3.fromRGB(22, 24, 30), Color3.fromRGB(16, 14, 18), 90)

local vowLayout = Instance.new("UIListLayout")
vowLayout.FillDirection = Enum.FillDirection.Vertical
vowLayout.SortOrder = Enum.SortOrder.LayoutOrder
vowLayout.Padding = UDim.new(0, 8)
vowLayout.Parent = vowPanel

local vowHeader = Instance.new("Frame")
vowHeader.BackgroundTransparency = 1
vowHeader.Size = UDim2.new(1, 0, 0, 22)
vowHeader.LayoutOrder = 1
vowHeader.Parent = vowPanel

makeLabel(vowHeader, {
	Font = FONT_HEAD,
	Text = "Choose a Vow",
	TextSize = 19,
	TextColor = C_CYAN,
	Size = UDim2.new(0.7, 0, 1, 0),
})

local vowCountdownLbl = makeLabel(vowHeader, {
	Font = FONT_BODY,
	Text = "20s",
	TextSize = 14,
	TextColor = C_EMBER,
	XAlign = Enum.TextXAlignment.Right,
	Size = UDim2.new(0.3, 0, 1, 0),
	Position = UDim2.fromScale(0.7, 0),
})

local vowChoicesRow = Instance.new("Frame")
vowChoicesRow.BackgroundTransparency = 1
vowChoicesRow.Size = UDim2.new(1, 0, 0, 108)
vowChoicesRow.LayoutOrder = 2
vowChoicesRow.Parent = vowPanel

local vowChoiceCards = {}
for i = 1, 2 do
	local cardBtn = makeButton(vowChoicesRow, {
		Text = "",
		Color = C_PANEL_ALT,
		Size = UDim2.new(0.485, 0, 1, 0),
		Position = UDim2.fromScale(i == 1 and 0 or 0.515, 0),
		StrokeColor = C_CYAN,
	})
	addPadding(cardBtn, 10, 10, 10, 10)

	local nameLbl = makeLabel(cardBtn, {
		Font = FONT_HEAD,
		Text = "Vow",
		TextSize = 16,
		TextColor = C_TEXT,
		XAlign = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 22),
	})

	local infoLbl = makeLabel(cardBtn, {
		Font = FONT_BODY,
		Text = "",
		TextSize = 12,
		TextColor = C_TEXT_DIM,
		XAlign = Enum.TextXAlignment.Center,
		YAlign = Enum.TextYAlignment.Top,
		Wrapped = true,
		Position = UDim2.fromOffset(0, 28),
		Size = UDim2.new(1, 0, 1, -28),
	})

	vowChoiceCards[i] = { Button = cardBtn, Name = nameLbl, Info = infoLbl }
end

-- 10: Downed / Dead overlay
local downOverlay = Instance.new("Frame")
downOverlay.BackgroundColor3 = Color3.fromRGB(10, 8, 12)
downOverlay.BackgroundTransparency = 0.45
downOverlay.BorderSizePixel = 0
downOverlay.Size = UDim2.new(1, 240, 1, 240) -- to the very edge of the screen
downOverlay.Position = UDim2.fromOffset(-120, -120)
downOverlay.ZIndex = 40
downOverlay.Visible = false
downOverlay.Parent = rootFrame

local downCard = makePanel(downOverlay, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.46),
	Size = UDim2.fromOffset(300, 96),
	StrokeColor = C_DANGER,
	StrokeThickness = 1.5,
})
addPadding(downCard, 12, 14, 12, 14)

local downTitleLbl = makeLabel(downCard, {
	Font = FONT_HEAD,
	Text = "",
	TextSize = 22,
	TextColor = C_DANGER_BRIGHT,
	XAlign = Enum.TextXAlignment.Center,
	Size = UDim2.new(1, 0, 0, 32),
})

local downSubLbl = makeLabel(downCard, {
	Font = FONT_BODY,
	Text = "30s",
	TextSize = 15,
	TextColor = C_TEXT,
	XAlign = Enum.TextXAlignment.Center,
	Position = UDim2.fromOffset(0, 38),
	Size = UDim2.new(1, 0, 0, 24),
})

-- 11: End screen
local endScreen = Instance.new("Frame")
endScreen.BackgroundColor3 = Color3.fromRGB(10, 8, 12)
endScreen.BackgroundTransparency = 0.25
endScreen.BorderSizePixel = 0
endScreen.Size = UDim2.new(1, 240, 1, 240) -- to the very edge of the screen
endScreen.Position = UDim2.fromOffset(-120, -120)
endScreen.ZIndex = 50
endScreen.Visible = false
endScreen.Parent = rootFrame

local endCard, endCardStroke = makePanel(endScreen, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(380, 222),
	StrokeColor = C_EMBER,
	StrokeThickness = 1.5,
})
addPadding(endCard, 18, 18, 18, 18)

local endTitleLbl = makeLabel(endCard, {
	Font = FONT_HEAD,
	Text = "Dawn breaks. Grimwatch stands.",
	TextSize = 22,
	TextColor = C_EMBER,
	XAlign = Enum.TextXAlignment.Center,
	Wrapped = true,
	Size = UDim2.new(1, 0, 0, 48),
})

local endNightsLbl = makeLabel(endCard, {
	Font = FONT_BODY,
	Text = "Nights survived: 0",
	TextSize = 15,
	TextColor = C_TEXT,
	XAlign = Enum.TextXAlignment.Center,
	Position = UDim2.fromOffset(0, 56),
	Size = UDim2.new(1, 0, 0, 24),
})

local endCountdownLbl = makeLabel(endCard, {
	Font = FONT_BODY,
	Text = "Next run in 15s",
	TextSize = 14,
	TextColor = C_TEXT_DIM,
	XAlign = Enum.TextXAlignment.Center,
	Position = UDim2.fromOffset(0, 90),
	Size = UDim2.new(1, 0, 0, 22),
})

local endLobbyBtn = Instance.new("TextButton")
endLobbyBtn.Name = "ToLobby"
endLobbyBtn.Position = UDim2.fromOffset(0, 126)
endLobbyBtn.Size = UDim2.new(1, 0, 0, 52)
endLobbyBtn.BackgroundColor3 = C_PANEL_ALT
endLobbyBtn.Font = FONT_BODY
endLobbyBtn.Text = "Back to the wagons"
endLobbyBtn.TextSize = 16
endLobbyBtn.TextColor3 = C_TEXT
endLobbyBtn.ZIndex = 52
addCorner(endLobbyBtn, 8)
addStroke(endLobbyBtn, C_EMBER, 1)
endLobbyBtn.Parent = endCard
endLobbyBtn.Activated:Connect(function()
	endLobbyBtn.Active = false
	endLobbyBtn.Text = "On the way..."
	Remotes:WaitForChild("Action"):FireServer("ToLobby")
	task.delay(12, function()
		endLobbyBtn.Active = true
		endLobbyBtn.Text = "Back to the wagons"
	end)
end)

-- State
local lastVowOffer = 0
local votedForVow = false
local endRestartAt = 0
local friendRows = {}
local fireShownUntil = 0
local AT_FIRE = 16

local function secondsLeft(at)
	return at > 0 and math.max(0, math.ceil(at - workspace:GetServerTimeNow())) or 0
end

local function carries(id)
	return getNumberAttr(localPlayer, "Inv_" .. id, 0)
end

local function atFire()
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (root.Position * Vector3.new(1, 0, 1)).Magnitude < AT_FIRE
end

local function updateTop()
	local phase = getStringAttr(RunState, "Phase", "Waiting")
	local night = getNumberAttr(RunState, "Night", 0) -- nights survived, so the one being played is the next
	local left = secondsLeft(getNumberAttr(RunState, "PhaseEndsAt", 0))
	dayPill.Visible = phase == "Day" or phase == "Night"
	dayLabel.Text = phase .. " " .. night + 1
	dayLabel.TextColor3 = phase == "Night" and C_EMBER or C_TEXT
	timeLabel.Text = string.format("%d:%02d", left // 60, left % 60)
	timeLabel.TextColor3 = phase == "Day" and left <= 20 and C_EMBER or C_TEXT_DIM

	local near = atFire()
	local warnings = {}
	local color = C_TEXT_DIM
	if getBoolAttr(RunState, "BellOpen", false) and getNumberAttr(RunState, "BellVotes", 0) > 0 then
		table.insert(warnings, string.format("Bell %d/%d", RunState:GetAttribute("BellVotes"), math.max(1, getNumberAttr(RunState, "BellNeeded", 1))))
		color = C_EMBER
	end
	if getBoolAttr(RunState, "Sundial", false) then
		local nights = Config.RaidEvery - night % Config.RaidEvery
		if near or nights <= 2 then
			table.insert(warnings, nights == 1 and "Raid in the next night" or "Raid in " .. nights .. " nights")
		end
	end
	if getBoolAttr(localPlayer, "Hunted", false) then
		table.insert(warnings, "You are hunted")
		color = C_CYAN
	end
	if getNumberAttr(localPlayer, "Hunger", 100) <= 0 and getStringAttr(localPlayer, "Status", "Alive") == "Alive" then
		table.insert(warnings, 1, "You are starving! Eat something")
		color = C_DANGER_BRIGHT
	end
	if getBoolAttr(RunState, "RaidWarning", false) then
		table.insert(warnings, 1, "Raid!")
		color = C_DANGER_BRIGHT
	end
	warnLabel.Visible = #warnings > 0
	warnLabel.Text = table.concat(warnings, "   ")
	warnLabel.TextColor3 = color

	fireCard.Visible = dayPill.Visible and getStringAttr(localPlayer, "Status", "Alive") == "Alive" and (near or os.clock() < fireShownUntil)
		and not (Screen.phone(screenGui) and toasts:FindFirstChildOfClass("TextLabel"))
	if not fireCard.Visible then
		return
	end
	local level = math.floor(getNumberAttr(RunState, "BeaconLevel", 1))
	local fed = getNumberAttr(RunState, "BeaconFed", 0)
	local goal = getNumberAttr(RunState, "BeaconNextFed", 0)
	local after = Config.Beacon.Levels[level + 1]
	local before = Config.Beacon.Levels[level] and Config.Beacon.Levels[level].Fed or 0
	fireLabel.Text = "Fire " .. (ROMAN_LEVELS[level] or level)
	fireCount.Text = after and fed .. " / " .. goal or ""
	fireFill.Size = UDim2.fromScale(after and math.clamp((fed - before) / math.max(1, goal - before), 0, 1) or 1, 1)
	local gift = "Next: a wider light"
	for _, child in Config.Children do
		if child.Level == level + 1 then
			gift = "Next: wider light, a lost child"
		end
	end
	fireNext.Text = after and gift or "The brightest it can be"
end

local function updateFriend(friend)
	local row = friendRows[friend]
	if not row then
		return
	end
	local share = math.clamp(getNumberAttr(friend, "Health", 100) / Config.Player.MaxHealth, 0, 1)
	local status = getStringAttr(friend, "Status", "Alive")
	local down = status == "Downed"
	row.Fill.Size = UDim2.fromScale(status == "Dead" and 0 or share, 1)
	row.Fill.BackgroundColor3 = (down or share < 0.35) and C_DANGER or C_GOOD
	row.Name.Text = down and friend.DisplayName .. " has fallen" or friend.DisplayName
	row.Name.TextColor3 = down and C_DANGER_BRIGHT or C_TEXT
	row.Frame.Visible = down or not Screen.phone(screenGui) or (status == "Alive" and share < 0.6)
end

local function addFriend(friend)
	if friend == localPlayer or friendRows[friend] then
		return
	end
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(180, 22)
	local name = outlined(makeLabel(frame, {
		TextSize = 13, XAlign = Enum.TextXAlignment.Right, Truncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, 0, 0, 15),
	}))
	local _, fill = makeBar(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 16), Size = UDim2.fromOffset(70, 5), FillColor = C_GOOD })
	frame.Parent = friendList
	friendRows[friend] = {
		Frame = frame, Name = name, Fill = fill,
		Watch = friend.AttributeChanged:Connect(function()
			updateFriend(friend)
		end),
	}
	updateFriend(friend)
end

local function removeFriend(friend)
	local row = friendRows[friend]
	if row then
		row.Watch:Disconnect()
		row.Frame:Destroy()
		friendRows[friend] = nil
	end
end

-- The best axe or sword that you own
local function bestOf(base)
	for tier = 4, 2, -1 do
		if getBoolAttr(localPlayer, "Own_" .. base .. tier, false) then
			return base .. tier
		end
	end
	return base
end

local function firstCarried(order)
	for _, id in order do
		if carries(id) > 0 then
			return id
		end
	end
	return nil
end

local function updatePlayer()
	local touch = Screen.touch()
	local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	local alive = getStringAttr(localPlayer, "Status", "Alive") == "Alive"
	local building = getBoolAttr(localPlayer, "Building", false)
	for _, slot in slots do
		slot.Key.Text = touch and "" or slot.Keys[pad and 2 or 1]
	end

	-- On a phone the builder's buttons take the place of ours
	bottomStack.Visible = alive and not (building and Screen.phone(screenGui))
	touchCluster.Visible = touch and alive
	swingSlot.Button.Visible = not building
	keysButton.Visible = not touch and not pad and alive
	keysPanel.Visible = keysPanel.Visible and keysButton.Visible

	local health = getNumberAttr(localPlayer, "Health", Config.Player.MaxHealth)
	local hunger = getNumberAttr(localPlayer, "Hunger", Config.Player.MaxHunger)
	local cold = getNumberAttr(localPlayer, "Cold", 0)
	local breath = getNumberAttr(localPlayer, "Stamina", 100)
	healthFill.Size = UDim2.fromScale(math.clamp(health / Config.Player.MaxHealth, 0, 1), 1)
	foodFill.Size = UDim2.fromScale(math.clamp(hunger / Config.Player.MaxHunger, 0, 1), 1)
	foodFill.BackgroundColor3 = hunger < 25 and C_DANGER or C_HUNGER
	warmBox.Visible = cold >= 5
	warmFill.Size = UDim2.fromScale(math.clamp(1 - cold / 100, 0, 1), 1)
	breathTrack.Visible = breath < 99
	breathFill.Size = UDim2.fromScale(math.clamp(breath / 100, 0, 1), 1)

	local noise = getNumberAttr(localPlayer, "Noise", 0)
	noiseLabel.Visible = noise >= 45
	noiseLabel.Text = noise >= 70 and "The wolves hear you!" or "You are loud"
	noiseLabel.TextColor3 = noise >= 70 and C_DANGER_BRIGHT or C_TEXT_DIM

	-- With touch the Swing button shows what is in your hand, so one more button is enough: the next
	-- weapon. With one weapon there is nothing to choose
	local hand = getStringAttr(localPlayer, "Equipped", "Axe")
	local sword = getBoolAttr(localPlayer, "HasSword", false)
	local gunId = getStringAttr(localPlayer, "Gun", "")
	local gun = Config.Guns[gunId]
	local ammo = gun and getNumberAttr(localPlayer, "Kit_" .. gun.Ammo, 0) or 0
	local following = {
		Axe = sword and "Sword" or gun and "Gun",
		Sword = gun and "Gun" or "Axe",
		Gun = "Axe",
	}
	local mounted = getBoolAttr(localPlayer, "Mount", false) -- at the ballista there is nothing to choose
	local function offered(kind)
		return not mounted and (not touch or following[hand] == kind)
	end
	axeSlot.Button.Visible = offered("Axe")
	axeSlot.show(bestOf("Axe"))
	axeSlot.lit(hand == "Axe")
	swordSlot.Button.Visible = sword and offered("Sword")
	if sword then
		swordSlot.show(bestOf("Sword"))
		swordSlot.lit(hand == "Sword")
	end
	gunSlot.Button.Visible = gun ~= nil and offered("Gun")
	if gun then
		gunSlot.show(gunId)
		gunSlot.lit(hand == "Gun")
		gunSlot.Count.Text = tostring(ammo)
		gunSlot.Count.TextColor3 = ammo > 0 and C_TEXT or C_DANGER_BRIGHT
	end
	if touch then
		swingSlot.show(hand == "Gun" and gun and gunId or hand == "Sword" and bestOf("Sword") or bestOf("Axe"))
		swingSlot.Count.Text = hand == "Gun" and not mounted and tostring(ammo) or ""
		swingSlot.Count.TextColor3 = gunSlot.Count.TextColor3
	end

	local on = getBoolAttr(localPlayer, "LanternOn", false)
	local charge = getNumberAttr(localPlayer, "Lantern", 100) / Config.Player.LanternMax
	lanternSlot.lit(on, C_CYAN)
	lanternTrack.Visible = on or charge < 0.99
	lanternFill.Size = UDim2.fromScale(math.clamp(charge, 0, 1), 1)
	lanternFill.BackgroundColor3 = charge < 0.2 and C_DANGER or C_CYAN

	local used, room = getNumberAttr(localPlayer, "SatchelUsed", 0), getNumberAttr(localPlayer, "SatchelCap", 0)
	bagSlot.Count.Text = used .. "/" .. room
	bagSlot.Count.TextColor3 = used >= room and C_DANGER_BRIGHT or C_TEXT

	local pieces = 0
	for _, recipe in Config.Recipes do
		if recipe.Kind == "Place" then
			pieces += getNumberAttr(localPlayer, "Kit_" .. recipe.Id, 0)
		end
	end
	buildSlot.Button.Visible = pieces > 0
	buildSlot.Count.Text = tostring(pieces)
	buildSlot.lit(building)
	mapSlot.Button.Visible = Screen.phone(screenGui) and getNumberAttr(RunState, "Built_Map", 0) >= 1

	-- Food and bandages offer themselves when you need them
	local food, healer = firstCarried(Config.EatOrder), firstCarried({ "Bandage", "Medkit" })
	eatSlot.Button.Visible = food ~= nil and hunger < 75
	if food then
		eatSlot.show(food)
		eatSlot.Count.Text = tostring(carries(food))
		eatSlot.lit(hunger < 25, C_DANGER_BRIGHT)
	end
	healSlot.Button.Visible = healer ~= nil and health < 85
	if healer then
		healSlot.show(healer)
		healSlot.Count.Text = tostring(carries("Bandage") + carries("Medkit"))
		healSlot.lit(health < 35, C_DANGER_BRIGHT)
	end
	runStroke.Color = getBoolAttr(localPlayer, "Sprinting", false) and C_EMBER or C_BORDER
	runStroke.Thickness = getBoolAttr(localPlayer, "Sprinting", false) and 2 or 1
end

local function updateLayout()
	local scale = uiScale.Scale
	local touch = Screen.touch()
	dayPill.Position = UDim2.new(0.5, 0, 0, -math.floor(Screen.topbar() / 2 / scale))
	-- Roblox's jump button: 70 px on a phone, 120 on a tablet
	local tablet = math.min(screenGui.AbsoluteSize.X, screenGui.AbsoluteSize.Y) > 500
	swingSlot.Button.Position = UDim2.new(1, -(tablet and 180 or 105) / scale, 1, -14)
	touchRow.Position = UDim2.new(1, -14, 1, -(tablet and 222 or 104) / scale)
	for _, slot in { eatSlot, healSlot } do
		slot.Button.Parent = touch and touchRow or hotbar
		slot.Button.Size = touch and UDim2.fromOffset(50, 50) or UDim2.fromOffset(46, 46)
	end
	updatePlayer()
	for friend in friendRows do
		updateFriend(friend)
	end
end

local function updateVow()
	local offer = math.floor(getNumberAttr(RunState, "VowOffer", 0))
	if offer <= 0 then
		lastVowOffer = 0
		votedForVow = false
		vowPanel.Visible = false
		return
	end

	if offer ~= lastVowOffer then
		lastVowOffer = offer
		votedForVow = false
	end

	local choices = Config.Vows and Config.Vows[offer]
	if votedForVow or type(choices) ~= "table" or not choices[1] or not choices[2] then
		vowPanel.Visible = false
		return
	end

	for i = 1, 2 do
		vowChoiceCards[i].Name.Text = choices[i].Name or ("Choice " .. i)
		vowChoiceCards[i].Info.Text = choices[i].Info or ""
	end

	local vowEndsAt = getNumberAttr(RunState, "VowEndsAt", 0)
	local rem = vowEndsAt > 0 and math.max(0, math.ceil(vowEndsAt - workspace:GetServerTimeNow())) or 0
	vowCountdownLbl.Text = string.format("%ds", rem)
	vowPanel.Visible = true
end

-- Falling has its own scene in Fallen.client.luau. This is only for people who joined at night
local function updateStatusOverlay()
	local friend = getStringAttr(localPlayer, "Watching", "")
	downOverlay.Visible = getStringAttr(localPlayer, "Status", "Alive") == "Dead" and getStringAttr(RunState, "Phase", "Waiting") == "Night"
	downOverlay.BackgroundTransparency = 0.85
	downCard.Position = UDim2.fromScale(0.5, 0.72)
	downTitleLbl.Text = "You arrive with the dawn"
	downTitleLbl.TextColor3 = C_TEXT
	downSubLbl.Text = "Watching " .. friend
	downSubLbl.Visible = friend ~= ""
end

-- Messages wait for each other: one at a time on a phone, two on a larger screen
local waitingToasts, shownToasts = {}, {}
local TOAST_COLORS = { good = Color3.fromRGB(196, 236, 202), danger = Color3.fromRGB(255, 176, 166), info = C_TEXT }
local function nextToast()
	if #waitingToasts == 0 or #shownToasts >= (Screen.phone(screenGui) and 1 or 2) then
		return
	end
	local message = table.remove(waitingToasts, 1)
	local room = TextService:GetTextSize(message.Text, 14, FONT_BODY, Vector2.new(306, 1000))
	local label = makeLabel(toasts, {
		Text = message.Text, TextSize = 14, TextColor = TOAST_COLORS[message.Kind] or C_TEXT, Wrapped = true,
		XAlign = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(room.X + 28, room.Y + 9),
	})
	label.BackgroundColor3 = C_PANEL
	label.BackgroundTransparency = 0.35
	addCorner(label, 8)
	addPadding(label, 4, 12, 4, 12)
	table.insert(shownToasts, message)
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < (#waitingToasts > 0 and 2 or 3.6) do
			task.wait(0.1)
		end
		local fade = TweenInfo.new(0.25)
		TweenService:Create(label, fade, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		task.wait(0.25)
		label:Destroy()
		table.remove(shownToasts, table.find(shownToasts, message))
		nextToast()
	end)
	nextToast()
end

local function pushToast(text, kind)
	text = tostring(text or "")
	for _, list in { waitingToasts, shownToasts } do
		for _, message in list do
			if message.Text == text then
				return
			end
		end
	end
	-- When it gets crowded the oldest one that is no warning goes
	if #waitingToasts >= 4 then
		local oldest = 1
		for i, message in waitingToasts do
			if message.Kind ~= "danger" then
				oldest = i
				break
			end
		end
		table.remove(waitingToasts, oldest)
	end
	table.insert(waitingToasts, { Text = text, Kind = kind })
	nextToast()
end

for i = 1, 2 do
	vowChoiceCards[i].Button.Activated:Connect(function()
		votedForVow = true
		vowPanel.Visible = false
		ActionRemote:FireServer("Vow", i)
	end)
end

NotifyRemote.OnClientEvent:Connect(pushToast)

RunEndedRemote.OnClientEvent:Connect(function(nights, restartAt)
	endTitleLbl.Text = "The watch has fallen."
	endTitleLbl.TextColor3 = C_DANGER_BRIGHT
	endCardStroke.Color = C_DANGER
	endNightsLbl.Text = string.format("Nights survived: %d", nights or 0)
	endRestartAt = restartAt or 0
	endCountdownLbl.Text = string.format("Stay for the next run: %ds", secondsLeft(endRestartAt))
	endScreen.Visible = true
end)

-- Many attributes change in the same frame: draw once
local function once(callback)
	local queued = false
	return function()
		if not queued then
			queued = true
			task.defer(function()
				queued = false
				callback()
			end)
		end
	end
end
local drawPlayer = once(updatePlayer)
local drawRun = once(function()
	local phase = getStringAttr(RunState, "Phase", "Waiting")
	if phase == "Day" or phase == "Waiting" then
		endScreen.Visible = false
	end
	updateTop()
	updateVow()
	updateStatusOverlay()
	updatePlayer()
end)

RunState:GetAttributeChangedSignal("BeaconFed"):Connect(function()
	fireShownUntil = os.clock() + 4
end)
RunState.AttributeChanged:Connect(drawRun)
localPlayer.AttributeChanged:Connect(drawPlayer)
for _, name in { "Gloom", "GloomDepth" } do
	localPlayer:GetAttributeChangedSignal(name):Connect(updateGloom)
end
for _, name in { "Status", "Watching" } do
	localPlayer:GetAttributeChangedSignal(name):Connect(updateStatusOverlay)
end
Players.PlayerAdded:Connect(addFriend)
Players.PlayerRemoving:Connect(removeFriend)
for _, friend in Players:GetPlayers() do
	addFriend(friend)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateLayout)
scaleChanged:Connect(updateLayout)

updateLayout()
drawRun()

task.spawn(function()
	while screenGui.Parent do
		updateTop()
		if vowPanel.Visible then
			vowCountdownLbl.Text = secondsLeft(getNumberAttr(RunState, "VowEndsAt", 0)) .. "s"
		end
		if getStringAttr(localPlayer, "Gun", "") ~= "" then
			local left = getNumberAttr(localPlayer, "ReloadEnds", 0) - workspace:GetServerTimeNow()
			reloadTrack.Parent = Screen.touch() and swingSlot.Button or gunSlot.Button
			reloadTrack.Visible = left > 0
			reloadFill.Size = UDim2.fromScale(1 - math.clamp(left / math.max(getNumberAttr(localPlayer, "ReloadFor", 1), 0.1), 0, 1), 1)
		end
		if endScreen.Visible then
			endCountdownLbl.Text = string.format("Stay for the next run: %ds", secondsLeft(endRestartAt))
		end
		task.wait(0.2)
	end
end)
