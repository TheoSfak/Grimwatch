local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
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

local ROMAN_LEVELS = { "I", "II", "III" }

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

local function formatMMSS(seconds)
	local s = math.max(0, math.floor(seconds))
	local m = math.floor(s / 60)
	local rem = s % 60
	return string.format("%02d:%02d", m, rem)
end

-- ScreenGui & Responsive UIScale Root
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "GrimwatchHud"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local rootFrame = Instance.new("Frame")
rootFrame.Name = "HudRoot"
rootFrame.BackgroundTransparency = 1
rootFrame.BorderSizePixel = 0
rootFrame.AnchorPoint = Vector2.new(0.5, 0.5)
rootFrame.Position = UDim2.fromScale(0.5, 0.5)
rootFrame.Size = UDim2.fromScale(1, 1)
rootFrame.Parent = screenGui

local uiScale = Instance.new("UIScale")
uiScale.Scale = 1
uiScale.Parent = rootFrame

local currentScale = 1

-- 1, 8, 9: Top centre-left stack (TopBlock + BellVote + Notifications)
local topLeftStack = Instance.new("Frame")
topLeftStack.BackgroundTransparency = 1
topLeftStack.AnchorPoint = Vector2.new(0.5, 0)
topLeftStack.Position = UDim2.new(0.5, 0, 0, 8)
topLeftStack.Size = UDim2.fromOffset(276, 0)
topLeftStack.AutomaticSize = Enum.AutomaticSize.Y
topLeftStack.ZIndex = 2
topLeftStack.Parent = rootFrame

local topLeftLayout = Instance.new("UIListLayout")
topLeftLayout.FillDirection = Enum.FillDirection.Vertical
topLeftLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
topLeftLayout.SortOrder = Enum.SortOrder.LayoutOrder
topLeftLayout.Padding = UDim.new(0, 6)
topLeftLayout.Parent = topLeftStack

local topBlock, topBlockStroke = makePanel(topLeftStack, {
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	LayoutOrder = 1,
})
addPadding(topBlock, 8, 10, 8, 10)
addGradient(topBlock, Color3.fromRGB(26, 22, 28), Color3.fromRGB(16, 14, 18), 90)

local topBlockLayout = Instance.new("UIListLayout")
topBlockLayout.FillDirection = Enum.FillDirection.Vertical
topBlockLayout.SortOrder = Enum.SortOrder.LayoutOrder
topBlockLayout.Padding = UDim.new(0, 5)
topBlockLayout.Parent = topBlock

local headerRow = Instance.new("Frame")
headerRow.BackgroundTransparency = 1
headerRow.Size = UDim2.new(1, 0, 0, 20)
headerRow.LayoutOrder = 1
headerRow.Parent = topBlock

local nightLabel = makeLabel(headerRow, {
	Font = FONT_HEAD,
	Text = "Night 0 / 7",
	TextSize = 16,
	Size = UDim2.new(0.5, 0, 1, 0),
})

local phaseLabel = makeLabel(headerRow, {
	Font = FONT_BODY,
	Text = "Waiting 00:00",
	TextSize = 13,
	XAlign = Enum.TextXAlignment.Right,
	Size = UDim2.new(0.5, 0, 1, 0),
	Position = UDim2.fromScale(0.5, 0),
})

local beaconLabelRow = Instance.new("Frame")
beaconLabelRow.BackgroundTransparency = 1
beaconLabelRow.Size = UDim2.new(1, 0, 0, 16)
beaconLabelRow.LayoutOrder = 2
beaconLabelRow.Parent = topBlock

local beaconLevelLabel = makeLabel(beaconLabelRow, {
	Font = FONT_HEAD,
	Text = "Beacon I",
	TextSize = 14,
	TextColor = C_EMBER,
	Size = UDim2.new(0.65, 0, 1, 0),
})

local beaconPctLabel = makeLabel(beaconLabelRow, {
	Font = FONT_BODY,
	Text = "0%",
	TextSize = 13,
	XAlign = Enum.TextXAlignment.Right,
	Size = UDim2.new(0.35, 0, 1, 0),
	Position = UDim2.fromScale(0.65, 0),
})

local beaconBarTrack, beaconBarFill = makeBar(topBlock, {
	Size = UDim2.new(1, 0, 0, 11),
	FillColor = C_EMBER,
	InitialScale = 0,
	LayoutOrder = 3,
})

local nextLevelTrack, nextLevelFill = makeBar(topBlock, {
	Size = UDim2.new(1, 0, 0, 5),
	FillColor = C_CYAN,
	InitialScale = 0,
	LayoutOrder = 4,
	Visible = false,
})

local statusFlagsRow = Instance.new("Frame")
statusFlagsRow.BackgroundTransparency = 1
statusFlagsRow.Size = UDim2.new(1, 0, 0, 16)
statusFlagsRow.LayoutOrder = 5
statusFlagsRow.Visible = false
statusFlagsRow.Parent = topBlock

local raidLabel = makeLabel(statusFlagsRow, {
	Font = FONT_HEAD,
	Text = "RAID INCOMING",
	TextSize = 12,
	TextColor = C_DANGER_BRIGHT,
	Size = UDim2.new(0.55, 0, 1, 0),
	Visible = false,
})

local huntedLabel = makeLabel(statusFlagsRow, {
	Font = FONT_HEAD,
	Text = "HUNTED",
	TextSize = 12,
	TextColor = C_CYAN,
	XAlign = Enum.TextXAlignment.Right,
	Size = UDim2.new(0.45, 0, 1, 0),
	Position = UDim2.fromScale(0.55, 0),
	Visible = false,
})

-- 8: Bell vote line
local bellPanel = makePanel(topLeftStack, {
	Size = UDim2.new(1, 0, 0, 24),
	LayoutOrder = 2,
	Visible = false,
})
local bellLabel = makeLabel(bellPanel, {
	Font = FONT_BODY,
	Text = "Bell: 0/1",
	TextSize = 13,
	TextColor = C_EMBER,
	XAlign = Enum.TextXAlignment.Center,
	Size = UDim2.fromScale(1, 1),
})

-- 9: Notifications stack
local toastContainer = Instance.new("Frame")
toastContainer.BackgroundTransparency = 1
toastContainer.Size = UDim2.new(1, 0, 0, 0)
toastContainer.AutomaticSize = Enum.AutomaticSize.Y
toastContainer.LayoutOrder = 3
toastContainer.ZIndex = 30
toastContainer.Parent = topLeftStack

local toastLayout = Instance.new("UIListLayout")
toastLayout.FillDirection = Enum.FillDirection.Vertical
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
toastLayout.Padding = UDim.new(0, 4)
toastLayout.Parent = toastContainer

-- 2: Top right (Squire + Teammates)
local topRightPanel = makePanel(rootFrame, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 8),
	Size = UDim2.fromOffset(204, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	ZIndex = 2,
})
addPadding(topRightPanel, 7, 9, 7, 9)

local topRightLayout = Instance.new("UIListLayout")
topRightLayout.FillDirection = Enum.FillDirection.Vertical
topRightLayout.SortOrder = Enum.SortOrder.LayoutOrder
topRightLayout.Padding = UDim.new(0, 5)
topRightLayout.Parent = topRightPanel

local squireRow = Instance.new("Frame")
squireRow.BackgroundTransparency = 1
squireRow.Size = UDim2.new(1, 0, 0, 18)
squireRow.LayoutOrder = 1
squireRow.Parent = topRightPanel

makeLabel(squireRow, {
	Font = FONT_HEAD,
	Text = "Squire",
	TextSize = 14,
	Size = UDim2.new(0.45, 0, 1, 0),
})

local squireStatusLabel = makeLabel(squireRow, {
	Font = FONT_BODY,
	Text = "Lost",
	TextSize = 13,
	TextColor = C_DANGER,
	XAlign = Enum.TextXAlignment.Right,
	Size = UDim2.new(0.55, 0, 1, 0),
	Position = UDim2.fromScale(0.45, 0),
})

local teammatesContainer = Instance.new("Frame")
teammatesContainer.BackgroundTransparency = 1
teammatesContainer.Size = UDim2.new(1, 0, 0, 0)
teammatesContainer.AutomaticSize = Enum.AutomaticSize.Y
teammatesContainer.LayoutOrder = 2
teammatesContainer.Visible = false
teammatesContainer.Parent = topRightPanel

local teammatesLayout = Instance.new("UIListLayout")
teammatesLayout.FillDirection = Enum.FillDirection.Vertical
teammatesLayout.SortOrder = Enum.SortOrder.LayoutOrder
teammatesLayout.Padding = UDim.new(0, 4)
teammatesLayout.Parent = teammatesContainer

-- 3 & 5: Bottom centre container (Satchel popup + Place buttons + Bottom bar)
local bottomCenterStack = Instance.new("Frame")
bottomCenterStack.BackgroundTransparency = 1
bottomCenterStack.AnchorPoint = Vector2.new(0.5, 1)
bottomCenterStack.Position = UDim2.new(0.5, 0, 1, -8)
bottomCenterStack.Size = UDim2.fromOffset(316, 0)
bottomCenterStack.AutomaticSize = Enum.AutomaticSize.Y
bottomCenterStack.ZIndex = 10
bottomCenterStack.Parent = rootFrame

local bottomStackLayout = Instance.new("UIListLayout")
bottomStackLayout.FillDirection = Enum.FillDirection.Vertical
bottomStackLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
bottomStackLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
bottomStackLayout.SortOrder = Enum.SortOrder.LayoutOrder
bottomStackLayout.Padding = UDim.new(0, 6)
bottomStackLayout.Parent = bottomCenterStack

-- Satchel item list popup
local satchelPopup = makePanel(bottomCenterStack, {
	Size = UDim2.fromOffset(224, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	LayoutOrder = 1,
	Visible = false,
	ZIndex = 12,
})
addPadding(satchelPopup, 8, 10, 8, 10)

local satchelPopupLayout = Instance.new("UIListLayout")
satchelPopupLayout.FillDirection = Enum.FillDirection.Vertical
satchelPopupLayout.SortOrder = Enum.SortOrder.LayoutOrder
satchelPopupLayout.Padding = UDim.new(0, 4)
satchelPopupLayout.Parent = satchelPopup

makeLabel(satchelPopup, {
	Font = FONT_HEAD,
	Text = "Satchel",
	TextSize = 14,
	TextColor = C_EMBER,
	Size = UDim2.new(1, 0, 0, 18),
	LayoutOrder = 0,
})

local satchelEmptyLabel = makeLabel(satchelPopup, {
	Font = FONT_BODY,
	Text = "Empty",
	TextSize = 12,
	TextColor = C_TEXT_DIM,
	Size = UDim2.new(1, 0, 0, 16),
	LayoutOrder = 99,
})

local satchelItemRows = {}
for idx, itemId in ipairs(Config.ItemOrder) do
	local itemInfo = Config.Items[itemId]
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 18)
	row.LayoutOrder = idx
	row.Visible = false
	row.Parent = satchelPopup

	local swatch = Instance.new("Frame")
	swatch.BackgroundColor3 = (itemInfo and itemInfo.Color) or C_BORDER
	swatch.BorderSizePixel = 0
	swatch.AnchorPoint = Vector2.new(0, 0.5)
	swatch.Position = UDim2.new(0, 0, 0.5, 0)
	swatch.Size = UDim2.fromOffset(10, 10)
	addCorner(swatch, 3)
	swatch.Parent = row

	makeLabel(row, {
		Font = FONT_BODY,
		Text = (itemInfo and itemInfo.Name) or itemId,
		TextSize = 12,
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -56, 1, 0),
	})

	local countLbl = makeLabel(row, {
		Font = FONT_BODY,
		Text = "x0",
		TextSize = 12,
		XAlign = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -40, 0, 0),
		Size = UDim2.fromOffset(40, 18),
	})

	satchelItemRows[itemId] = { Row = row, Count = countLbl }
end

-- 5: Place buttons row
local placeRow = Instance.new("Frame")
placeRow.BackgroundTransparency = 1
placeRow.Size = UDim2.new(1, 0, 0, 32)
placeRow.LayoutOrder = 2
placeRow.Visible = false
placeRow.Parent = bottomCenterStack

local placeRowLayout = Instance.new("UIListLayout")
placeRowLayout.FillDirection = Enum.FillDirection.Horizontal
placeRowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
placeRowLayout.SortOrder = Enum.SortOrder.LayoutOrder
placeRowLayout.Padding = UDim.new(0, 8)
placeRowLayout.Parent = placeRow

local palisadeBtn = makeButton(placeRow, {
	Text = "Palisade x0",
	Size = UDim2.fromOffset(118, 32),
	TextSize = 12,
	StrokeColor = C_EMBER,
	LayoutOrder = 1,
	Visible = false,
})

local torchBtn = makeButton(placeRow, {
	Text = "Torch x0",
	Size = UDim2.fromOffset(104, 32),
	TextSize = 12,
	StrokeColor = C_EMBER,
	LayoutOrder = 2,
	Visible = false,
})

-- Bottom centre main bar
local bottomBar = makePanel(bottomCenterStack, {
	Size = UDim2.new(1, 0, 0, 88),
	LayoutOrder = 3,
})
addPadding(bottomBar, 7, 8, 7, 8)
addGradient(bottomBar, Color3.fromRGB(24, 20, 26), Color3.fromRGB(16, 14, 18), 90)

local vitalsRow = Instance.new("Frame")
vitalsRow.BackgroundTransparency = 1
vitalsRow.Size = UDim2.new(1, 0, 0, 22)
vitalsRow.Parent = bottomBar

-- Health bar
local healthBox = Instance.new("Frame")
healthBox.BackgroundTransparency = 1
healthBox.Size = UDim2.new(0.49, 0, 1, 0)
healthBox.Parent = vitalsRow

local healthTrack, healthFill = makeBar(healthBox, {
	Size = UDim2.fromScale(1, 1),
	FillColor = C_DANGER,
	InitialScale = 1,
})
local healthText = makeLabel(healthTrack, {
	Font = FONT_BODY,
	Text = "HP 100",
	TextSize = 12,
	XAlign = Enum.TextXAlignment.Center,
	Size = UDim2.fromScale(1, 1),
	ZIndex = 3,
})

-- Hunger bar
local hungerBox = Instance.new("Frame")
hungerBox.BackgroundTransparency = 1
hungerBox.Size = UDim2.new(0.49, 0, 1, 0)
hungerBox.Position = UDim2.fromScale(0.51, 0)
hungerBox.Parent = vitalsRow

local hungerTrack, hungerFill = makeBar(hungerBox, {
	Size = UDim2.fromScale(1, 1),
	FillColor = C_HUNGER,
	InitialScale = 1,
})
local hungerText = makeLabel(hungerTrack, {
	Font = FONT_BODY,
	Text = "Food 100",
	TextSize = 12,
	XAlign = Enum.TextXAlignment.Center,
	Size = UDim2.fromScale(1, 1),
	ZIndex = 3,
})

-- Loadout row: Axe, Sword, Lantern, Satchel
local loadoutRow = Instance.new("Frame")
loadoutRow.BackgroundTransparency = 1
loadoutRow.Position = UDim2.fromOffset(0, 28)
loadoutRow.Size = UDim2.new(1, 0, 0, 46)
loadoutRow.Parent = bottomBar

local loadoutLayout = Instance.new("UIListLayout")
loadoutLayout.FillDirection = Enum.FillDirection.Horizontal
loadoutLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
loadoutLayout.SortOrder = Enum.SortOrder.LayoutOrder
loadoutLayout.Padding = UDim.new(0, 6)
loadoutLayout.Parent = loadoutRow

local axeBtn, axeStroke = makeButton(loadoutRow, {
	Text = "Axe",
	Size = UDim2.fromOffset(64, 46),
	Font = FONT_HEAD,
	TextSize = 14,
	LayoutOrder = 1,
})

local swordBtn, swordStroke = makeButton(loadoutRow, {
	Text = "Sword",
	Size = UDim2.fromOffset(68, 46),
	Font = FONT_HEAD,
	TextSize = 14,
	LayoutOrder = 2,
})

local lanternBtn, lanternStroke = makeButton(loadoutRow, {
	Text = "",
	Size = UDim2.fromOffset(82, 46),
	LayoutOrder = 3,
})
addPadding(lanternBtn, 4, 6, 5, 6)
local lanternBtnTitle = makeLabel(lanternBtn, {
	Font = FONT_HEAD,
	Text = "Lantern",
	TextSize = 13,
	XAlign = Enum.TextXAlignment.Center,
	Size = UDim2.new(1, 0, 0, 16),
})
local lanternStateLbl = makeLabel(lanternBtn, {
	Font = FONT_BODY,
	Text = "OFF",
	TextSize = 10,
	TextColor = C_TEXT_DIM,
	XAlign = Enum.TextXAlignment.Center,
	Position = UDim2.fromOffset(0, 16),
	Size = UDim2.new(1, 0, 0, 12),
})
local _, lanternChargeFill = makeBar(lanternBtn, {
	Size = UDim2.new(1, 0, 0, 6),
	Position = UDim2.new(0, 0, 1, -6),
	FillColor = C_EMBER,
	InitialScale = 1,
})

local satchelBtn, satchelStroke = makeButton(loadoutRow, {
	Text = "",
	Size = UDim2.fromOffset(68, 46),
	LayoutOrder = 4,
})
makeLabel(satchelBtn, {
	Font = FONT_HEAD,
	Text = "Satchel",
	TextSize = 13,
	XAlign = Enum.TextXAlignment.Center,
	Position = UDim2.fromOffset(0, 4),
	Size = UDim2.new(1, 0, 0, 16),
})
local satchelCountLbl = makeLabel(satchelBtn, {
	Font = FONT_BODY,
	Text = "0/5",
	TextSize = 13,
	TextColor = C_EMBER,
	XAlign = Enum.TextXAlignment.Center,
	Position = UDim2.fromOffset(0, 22),
	Size = UDim2.new(1, 0, 0, 18),
})

-- 4: Touch cluster (touch only) & Key hints (desktop)
local touchCluster = Instance.new("Frame")
touchCluster.Name = "TouchCluster"
touchCluster.BackgroundTransparency = 1
touchCluster.Size = UDim2.fromScale(1, 1)
touchCluster.ZIndex = 5
touchCluster.Visible = false
touchCluster.Parent = rootFrame

local swingTouchBtn = makeButton(touchCluster, {
	Text = "Swing",
	Font = FONT_HEAD,
	TextSize = 18,
	Size = UDim2.fromOffset(78, 78),
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -148, 1, -12),
	StrokeColor = C_EMBER,
	StrokeThickness = 2,
	Radius = 10,
})

local touchAuxRow = Instance.new("Frame")
touchAuxRow.BackgroundTransparency = 1
touchAuxRow.AnchorPoint = Vector2.new(1, 1)
touchAuxRow.Position = UDim2.new(1, -10, 1, -140)
touchAuxRow.Size = UDim2.fromOffset(186, 44)
touchAuxRow.Parent = touchCluster

local touchAuxLayout = Instance.new("UIListLayout")
touchAuxLayout.FillDirection = Enum.FillDirection.Horizontal
touchAuxLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
touchAuxLayout.SortOrder = Enum.SortOrder.LayoutOrder
touchAuxLayout.Padding = UDim.new(0, 6)
touchAuxLayout.Parent = touchAuxRow

local lanternTouchBtn = makeButton(touchAuxRow, {
	Text = "Lantern",
	TextSize = 11,
	Size = UDim2.fromOffset(58, 44),
	LayoutOrder = 1,
})

local eatTouchBtn = makeButton(touchAuxRow, {
	Text = "Eat",
	TextSize = 12,
	Size = UDim2.fromOffset(56, 44),
	LayoutOrder = 2,
})

local bandageTouchBtn = makeButton(touchAuxRow, {
	Text = "Bandage\n0",
	TextSize = 11,
	Size = UDim2.fromOffset(60, 44),
	LayoutOrder = 3,
})

local keyHintsPanel = makePanel(rootFrame, {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -10, 1, -8),
	Size = UDim2.fromOffset(214, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	ZIndex = 4,
	Visible = false,
})
addPadding(keyHintsPanel, 6, 8, 6, 8)

local keyHintsGrid = Instance.new("UIGridLayout")
keyHintsGrid.CellSize = UDim2.fromOffset(96, 18)
keyHintsGrid.CellPadding = UDim2.fromOffset(6, 3)
keyHintsGrid.SortOrder = Enum.SortOrder.LayoutOrder
keyHintsGrid.Parent = keyHintsPanel

local KEY_HINTS = {
	"LMB Swing",
	"1 Axe",
	"2 Sword",
	"F Lantern",
	"Q Eat",
	"B Bandage",
	"Z Palisade",
	"X Torch",
}
for i, hintText in ipairs(KEY_HINTS) do
	makeLabel(keyHintsPanel, {
		Font = FONT_BODY,
		Text = hintText,
		TextSize = 11,
		TextColor = C_TEXT_DIM,
		LayoutOrder = i,
	})
end

-- 6: Forge panel
local forgePanel = makePanel(rootFrame, {
	Transparency = 0.03,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(440, 324),
	ZIndex = 20,
	Visible = false,
})
addPadding(forgePanel, 10, 12, 10, 12)
addGradient(forgePanel, Color3.fromRGB(26, 22, 28), Color3.fromRGB(16, 14, 18), 90)

local forgeHeader = Instance.new("Frame")
forgeHeader.BackgroundTransparency = 1
forgeHeader.Size = UDim2.new(1, 0, 0, 28)
forgeHeader.Parent = forgePanel

makeLabel(forgeHeader, {
	Font = FONT_HEAD,
	Text = "The Forge",
	TextSize = 20,
	TextColor = C_EMBER,
	Size = UDim2.new(1, -36, 1, 0),
})

local forgeCloseBtn = makeButton(forgeHeader, {
	Text = "X",
	TextSize = 14,
	Size = UDim2.fromOffset(28, 28),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	StrokeColor = C_BORDER,
})

local forgeStockLabel = makeLabel(forgePanel, {
	Font = FONT_BODY,
	Text = "Stockpile: Log 0  Coal 0  Iron 0  Pelt 0",
	TextSize = 12,
	TextColor = C_TEXT_DIM,
	Position = UDim2.fromOffset(0, 30),
	Size = UDim2.new(1, 0, 0, 18),
})

local forgeScroll = Instance.new("ScrollingFrame")
forgeScroll.BackgroundTransparency = 1
forgeScroll.BorderSizePixel = 0
forgeScroll.Position = UDim2.fromOffset(0, 52)
forgeScroll.Size = UDim2.new(1, 0, 1, -52)
forgeScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
forgeScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
forgeScroll.ScrollingDirection = Enum.ScrollingDirection.Y
forgeScroll.ScrollBarThickness = 5
forgeScroll.ScrollBarImageColor3 = C_BORDER
forgeScroll.Parent = forgePanel

local forgeScrollLayout = Instance.new("UIListLayout")
forgeScrollLayout.FillDirection = Enum.FillDirection.Vertical
forgeScrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
forgeScrollLayout.Padding = UDim.new(0, 6)
forgeScrollLayout.Parent = forgeScroll
addPadding(forgeScroll, 2, 6, 4, 2)

local forgeRows = {}
for idx, recipe in ipairs(Config.Recipes) do
	local rowPanel = makePanel(forgeScroll, {
		Color = C_PANEL_ALT,
		Transparency = 0.08,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = idx,
	})
	addPadding(rowPanel, 7, 9, 7, 9)

	local textCol = Instance.new("Frame")
	textCol.BackgroundTransparency = 1
	textCol.Size = UDim2.new(1, -82, 0, 0)
	textCol.AutomaticSize = Enum.AutomaticSize.Y
	textCol.Parent = rowPanel

	local textColLayout = Instance.new("UIListLayout")
	textColLayout.FillDirection = Enum.FillDirection.Vertical
	textColLayout.SortOrder = Enum.SortOrder.LayoutOrder
	textColLayout.Padding = UDim.new(0, 2)
	textColLayout.Parent = textCol

	makeLabel(textCol, {
		Font = FONT_HEAD,
		Text = recipe.Name,
		TextSize = 15,
		Size = UDim2.new(1, 0, 0, 18),
		LayoutOrder = 1,
	})

	makeLabel(textCol, {
		Font = FONT_BODY,
		Text = recipe.Info,
		TextSize = 12,
		TextColor = C_TEXT_DIM,
		Wrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 16),
		LayoutOrder = 2,
	})

	local costRow = Instance.new("Frame")
	costRow.BackgroundTransparency = 1
	costRow.Size = UDim2.new(1, 0, 0, 18)
	costRow.LayoutOrder = 3
	costRow.Parent = textCol

	local costLayout = Instance.new("UIListLayout")
	costLayout.FillDirection = Enum.FillDirection.Horizontal
	costLayout.SortOrder = Enum.SortOrder.LayoutOrder
	costLayout.Padding = UDim.new(0, 10)
	costLayout.Parent = costRow

	local ingredientEntries = {}
	local seenCost = {}
	local orderIndex = 0

	for _, stockId in ipairs(Config.StockItems) do
		local need = recipe.Cost[stockId]
		if need then
			seenCost[stockId] = true
			orderIndex += 1
			local itemMeta = Config.Items[stockId]
			local displayName = (itemMeta and itemMeta.Name) or stockId
			local ingLabel = makeLabel(costRow, {
				Font = FONT_BODY,
				Text = string.format("%s 0/%d", displayName, need),
				TextSize = 12,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 18),
				LayoutOrder = orderIndex,
			})
			table.insert(ingredientEntries, {
				ItemId = stockId,
				DisplayName = displayName,
				Need = need,
				Label = ingLabel,
			})
		end
	end

	for stockId, need in pairs(recipe.Cost) do
		if not seenCost[stockId] then
			orderIndex += 1
			local itemMeta = Config.Items[stockId]
			local displayName = (itemMeta and itemMeta.Name) or stockId
			local ingLabel = makeLabel(costRow, {
				Font = FONT_BODY,
				Text = string.format("%s 0/%d", displayName, need),
				TextSize = 12,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 18),
				LayoutOrder = orderIndex,
			})
			table.insert(ingredientEntries, {
				ItemId = stockId,
				DisplayName = displayName,
				Need = need,
				Label = ingLabel,
			})
		end
	end

	local craftBtn, craftStroke = makeButton(rowPanel, {
		Text = "Craft",
		Font = FONT_HEAD,
		TextSize = 14,
		Size = UDim2.fromOffset(72, 34),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		StrokeColor = C_EMBER,
	})

	local recipeEntry = {
		Recipe = recipe,
		Row = rowPanel,
		Ingredients = ingredientEntries,
		CraftButton = craftBtn,
		CraftStroke = craftStroke,
		CanAfford = false,
	}

	craftBtn.Activated:Connect(function()
		if recipeEntry.CanAfford then
			ActionRemote:FireServer("Craft", recipe.Id)
		end
	end)

	table.insert(forgeRows, recipeEntry)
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
downOverlay.Size = UDim2.new(1, 0, 1, 240) -- also covers the strip behind the Roblox top bar
downOverlay.Position = UDim2.fromOffset(0, -120)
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
	Text = "You are down",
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
endScreen.Size = UDim2.new(1, 0, 1, 240) -- also covers the strip behind the Roblox top bar
endScreen.Position = UDim2.fromOffset(0, -120)
endScreen.ZIndex = 50
endScreen.Visible = false
endScreen.Parent = rootFrame

local endCard, endCardStroke = makePanel(endScreen, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(380, 160),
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

-- State tracking
local beaconPercent = 0
local lastVowOffer = 0
local votedForVow = false
local endRestartAt = 0
local activeToasts = {}
local toastCounter = 0
local teammateEntries = {}

-- Sync functions
local function updateTopBlock()
	local night = getNumberAttr(RunState, "Night", 0)
	local target = getNumberAttr(RunState, "TargetNight", Config.TargetNight or 7)
	-- "Night" counts nights survived, so the one being played is the next
	local current = math.min(night + 1, target)
	local ended = getStringAttr(RunState, "Phase", "Waiting") == "Ended"
	nightLabel.Text = string.format("%s %d / %d", ended and "Survived" or "Night", ended and night or current, target)

	local phase = getStringAttr(RunState, "Phase", "Waiting")
	local phaseEndsAt = getNumberAttr(RunState, "PhaseEndsAt", 0)
	local rem = phaseEndsAt > 0 and math.max(0, math.ceil(phaseEndsAt - workspace:GetServerTimeNow())) or 0
	phaseLabel.Text = string.format("%s  %s", phase, formatMMSS(rem))
	if phase == "Night" then
		phaseLabel.TextColor3 = C_EMBER
	elseif phase == "Ended" then
		phaseLabel.TextColor3 = C_DANGER
	else
		phaseLabel.TextColor3 = C_TEXT
	end

	local fuel = getNumberAttr(RunState, "BeaconFuel", 0)
	local maxFuel = getNumberAttr(RunState, "BeaconMaxFuel", (Config.Beacon and Config.Beacon.MaxFuel) or 100)
	beaconPercent = maxFuel > 0 and math.clamp(fuel / maxFuel, 0, 1) or 0

	local level = math.floor(getNumberAttr(RunState, "BeaconLevel", 1))
	local roman = ROMAN_LEVELS[level] or tostring(level)
	beaconLevelLabel.Text = "Beacon " .. roman
	beaconPctLabel.Text = string.format("%d%%", math.floor(beaconPercent * 100 + 0.5))
	beaconBarFill.Size = UDim2.fromScale(beaconPercent, 1)

	if beaconPercent >= 0.25 then
		beaconBarFill.BackgroundColor3 = C_EMBER
		beaconPctLabel.TextColor3 = C_TEXT
		topBlockStroke.Color = getBoolAttr(localPlayer, "Hunted", false) and C_CYAN or C_BORDER
	end

	local fed = getNumberAttr(RunState, "BeaconFed", 0)
	local nextFed = getNumberAttr(RunState, "BeaconNextFed", 0)
	if nextFed <= 0 then
		nextLevelTrack.Visible = false
	else
		nextLevelTrack.Visible = true
		local prevFed = 0
		local levels = Config.Beacon and Config.Beacon.Levels
		if levels and levels[level] and levels[level + 1] and nextFed == levels[level + 1].Fed then
			prevFed = levels[level].Fed
		end
		local span = math.max(1, nextFed - prevFed)
		local prog = math.clamp((fed - prevFed) / span, 0, 1)
		nextLevelFill.Size = UDim2.fromScale(prog, 1)
	end

	local raidWarn = getBoolAttr(RunState, "RaidWarning", false)
	local hunted = getBoolAttr(localPlayer, "Hunted", false)
	raidLabel.Visible = raidWarn
	huntedLabel.Visible = hunted
	statusFlagsRow.Visible = raidWarn or hunted
	if hunted then
		topBlockStroke.Color = C_CYAN
	elseif beaconPercent >= 0.25 then
		topBlockStroke.Color = C_BORDER
	end
end

local function updateBell()
	local open = getBoolAttr(RunState, "BellOpen", false)
	local votes = getNumberAttr(RunState, "BellVotes", 0)
	local needed = math.max(1, getNumberAttr(RunState, "BellNeeded", 1))
	if open and votes > 0 then
		bellLabel.Text = string.format("Bell: %d/%d", votes, needed)
		bellPanel.Visible = true
	else
		bellPanel.Visible = false
	end
end

local function updateSquire()
	local squire = getStringAttr(RunState, "Squire", "Lost")
	squireStatusLabel.Text = squire
	if squire == "Safe" then
		squireStatusLabel.TextColor3 = C_GOOD
	elseif squire == "Following" then
		squireStatusLabel.TextColor3 = C_EMBER
	else
		squireStatusLabel.TextColor3 = C_DANGER
	end
end

local function updateTeammatesVisibility()
	local hasAny = false
	for _ in pairs(teammateEntries) do
		hasAny = true
		break
	end
	teammatesContainer.Visible = hasAny
end

local function updateTeammateRow(otherPlayer)
	local entry = teammateEntries[otherPlayer]
	if not entry then
		return
	end
	local maxHp = (Config.Player and Config.Player.MaxHealth) or 100
	local hp = getNumberAttr(otherPlayer, "Health", maxHp)
	local status = getStringAttr(otherPlayer, "Status", "Alive")
	local pct = maxHp > 0 and math.clamp(hp / maxHp, 0, 1) or 0

	if status == "Dead" then
		entry.Fill.Size = UDim2.fromScale(0, 1)
		entry.State.Text = "DEAD"
		entry.State.TextColor3 = C_TEXT_DIM
		entry.State.Visible = true
	elseif status == "Downed" then
		entry.Fill.Size = UDim2.fromScale(pct, 1)
		entry.Fill.BackgroundColor3 = C_DANGER
		entry.State.Text = "DOWN"
		entry.State.TextColor3 = C_DANGER_BRIGHT
		entry.State.Visible = true
	else
		entry.Fill.Size = UDim2.fromScale(pct, 1)
		entry.Fill.BackgroundColor3 = C_GOOD
		entry.State.Visible = false
	end
end

local function addTeammate(otherPlayer)
	if otherPlayer == localPlayer or teammateEntries[otherPlayer] then
		return
	end

	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 22)
	row.Parent = teammatesContainer

	makeLabel(row, {
		Font = FONT_BODY,
		Text = otherPlayer.DisplayName,
		TextSize = 12,
		Truncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(0.46, 0, 1, 0),
	})

	local _, fill = makeBar(row, {
		Position = UDim2.new(0.48, 0, 0.5, -4),
		Size = UDim2.new(0.3, 0, 0, 8),
		FillColor = C_GOOD,
		InitialScale = 1,
	})

	local stateLbl = makeLabel(row, {
		Font = FONT_HEAD,
		Text = "",
		TextSize = 11,
		XAlign = Enum.TextXAlignment.Right,
		Position = UDim2.fromScale(0.79, 0),
		Size = UDim2.new(0.21, 0, 1, 0),
		Visible = false,
	})

	local connHp = otherPlayer:GetAttributeChangedSignal("Health"):Connect(function()
		updateTeammateRow(otherPlayer)
	end)
	local connStatus = otherPlayer:GetAttributeChangedSignal("Status"):Connect(function()
		updateTeammateRow(otherPlayer)
	end)

	teammateEntries[otherPlayer] = {
		Row = row,
		Fill = fill,
		State = stateLbl,
		Conns = { connHp, connStatus },
	}
	updateTeammateRow(otherPlayer)
	updateTeammatesVisibility()
end

local function removeTeammate(otherPlayer)
	local entry = teammateEntries[otherPlayer]
	if not entry then
		return
	end
	for _, conn in ipairs(entry.Conns) do
		conn:Disconnect()
	end
	entry.Row:Destroy()
	teammateEntries[otherPlayer] = nil
	updateTeammatesVisibility()
end

local function updateVitalsAndLoadout()
	local maxHp = (Config.Player and Config.Player.MaxHealth) or 100
	local maxHunger = (Config.Player and Config.Player.MaxHunger) or 100
	local maxLantern = (Config.Player and Config.Player.LanternMax) or 100

	local hp = getNumberAttr(localPlayer, "Health", maxHp)
	local hunger = getNumberAttr(localPlayer, "Hunger", maxHunger)
	local lantern = getNumberAttr(localPlayer, "Lantern", maxLantern)
	local lanternOn = getBoolAttr(localPlayer, "LanternOn", false)
	local equipped = getStringAttr(localPlayer, "Equipped", "Axe")
	local hasSword = getBoolAttr(localPlayer, "HasSword", false)
	local satchelUsed = getNumberAttr(localPlayer, "SatchelUsed", 0)
	local defaultCap = (Config.SatchelTiers and Config.SatchelTiers[1]) or 5
	local satchelCap = getNumberAttr(localPlayer, "SatchelCap", defaultCap)

	healthFill.Size = UDim2.fromScale(maxHp > 0 and math.clamp(hp / maxHp, 0, 1) or 0, 1)
	healthText.Text = string.format("HP %d", math.floor(hp + 0.5))

	hungerFill.Size = UDim2.fromScale(maxHunger > 0 and math.clamp(hunger / maxHunger, 0, 1) or 0, 1)
	hungerText.Text = string.format("Food %d", math.floor(hunger + 0.5))

	lanternChargeFill.Size = UDim2.fromScale(maxLantern > 0 and math.clamp(lantern / maxLantern, 0, 1) or 0, 1)
	lanternChargeFill.BackgroundColor3 = lanternOn and C_CYAN or C_EMBER
	lanternStateLbl.Text = lanternOn and "ON" or "OFF"
	lanternStateLbl.TextColor3 = lanternOn and C_CYAN or C_TEXT_DIM
	lanternStroke.Color = lanternOn and C_CYAN or C_BORDER
	lanternStroke.Thickness = lanternOn and 1.5 or 1

	if equipped == "Axe" then
		axeStroke.Color = C_EMBER
		axeStroke.Thickness = 2
	else
		axeStroke.Color = C_BORDER
		axeStroke.Thickness = 1
	end

	if hasSword then
		swordBtn.AutoButtonColor = true
		swordBtn.BackgroundTransparency = 0.1
		swordBtn.TextColor3 = C_TEXT
		if equipped == "Sword" then
			swordStroke.Color = C_EMBER
			swordStroke.Thickness = 2
		else
			swordStroke.Color = C_BORDER
			swordStroke.Thickness = 1
		end
	else
		swordBtn.AutoButtonColor = false
		swordBtn.BackgroundTransparency = 0.55
		swordBtn.TextColor3 = C_TEXT_DIM
		swordStroke.Color = C_BORDER
		swordStroke.Thickness = 1
	end

	satchelCountLbl.Text = string.format("%d/%d", satchelUsed, satchelCap)
	satchelStroke.Color = satchelPopup.Visible and C_EMBER or C_BORDER
end

local function updateSatchelContents()
	local anyItems = false
	for _, itemId in ipairs(Config.ItemOrder) do
		local count = getNumberAttr(localPlayer, "Inv_" .. itemId, 0)
		local entry = satchelItemRows[itemId]
		if entry then
			if count > 0 then
				anyItems = true
				entry.Row.Visible = true
				entry.Count.Text = "x" .. tostring(count)
			else
				entry.Row.Visible = false
			end
		end
	end
	satchelEmptyLabel.Visible = not anyItems
end

local function updateKits()
	local bandageCount = getNumberAttr(localPlayer, "Kit_Bandage", 0)
	local palisadeCount = getNumberAttr(localPlayer, "Kit_Palisade", 0)
	local torchCount = getNumberAttr(localPlayer, "Kit_TorchStake", 0)

	bandageTouchBtn.Text = string.format("Bandage\n%d", bandageCount)
	bandageTouchBtn.TextColor3 = bandageCount > 0 and C_TEXT or C_TEXT_DIM

	palisadeBtn.Text = string.format("Palisade x%d", palisadeCount)
	palisadeBtn.Visible = palisadeCount > 0

	torchBtn.Text = string.format("Torch x%d", torchCount)
	torchBtn.Visible = torchCount > 0

	placeRow.Visible = palisadeCount > 0 or torchCount > 0
end

local function updateForge()
	local stockLog = getNumberAttr(RunState, "Stock_Log", 0)
	local stockCoal = getNumberAttr(RunState, "Stock_Coal", 0)
	local stockIron = getNumberAttr(RunState, "Stock_Iron", 0)
	local stockPelt = getNumberAttr(RunState, "Stock_Pelt", 0)
	forgeStockLabel.Text = string.format("Stockpile: Log %d  Coal %d  Iron %d  Pelt %d", stockLog, stockCoal, stockIron, stockPelt)

	local hasSword = getBoolAttr(localPlayer, "HasSword", false)
	local defaultCap = (Config.SatchelTiers and Config.SatchelTiers[1]) or 5
	local satchelCap = getNumberAttr(localPlayer, "SatchelCap", defaultCap)

	for _, entry in ipairs(forgeRows) do
		local id = entry.Recipe.Id
		local visible = true
		if id == "Sword" then
			visible = not hasSword
		elseif id == "Satchel2" then
			visible = satchelCap < Config.SatchelTiers[2]
		elseif id == "Satchel3" then
			visible = satchelCap >= Config.SatchelTiers[2] and satchelCap < Config.SatchelTiers[3]
		end
		entry.Row.Visible = visible

		local affordable = true
		for _, ing in ipairs(entry.Ingredients) do
			local have = getNumberAttr(RunState, "Stock_" .. ing.ItemId, 0)
			ing.Label.Text = string.format("%s %d/%d", ing.DisplayName, have, ing.Need)
			if have < ing.Need then
				affordable = false
				ing.Label.TextColor3 = C_DANGER_BRIGHT
			else
				ing.Label.TextColor3 = C_TEXT
			end
		end

		entry.CanAfford = affordable
		if affordable then
			entry.CraftButton.Active = true
			entry.CraftButton.AutoButtonColor = true
			entry.CraftButton.BackgroundTransparency = 0.05
			entry.CraftButton.TextColor3 = C_TEXT
			entry.CraftStroke.Color = C_EMBER
		else
			entry.CraftButton.Active = false
			entry.CraftButton.AutoButtonColor = false
			entry.CraftButton.BackgroundTransparency = 0.55
			entry.CraftButton.TextColor3 = C_TEXT_DIM
			entry.CraftStroke.Color = C_BORDER
		end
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

local function updateStatusOverlay()
	local status = getStringAttr(localPlayer, "Status", "Alive")
	-- A fallen player watches a friend, so keep the view and the messages clear
	downOverlay.BackgroundTransparency = status == "Dead" and 0.85 or 0.45
	downCard.Position = UDim2.fromScale(0.5, status == "Dead" and 0.72 or 0.46)
	if status == "Downed" then
		downTitleLbl.Text = "You are down"
		downTitleLbl.TextColor3 = C_DANGER_BRIGHT
		local endsAt = getNumberAttr(localPlayer, "DownedEndsAt", 0)
		local rem = endsAt > 0 and math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow())) or 0
		downSubLbl.Text = string.format("%ds remaining", rem)
		downSubLbl.Visible = true
		downOverlay.Visible = true
	elseif status == "Dead" then
		downTitleLbl.Text = "You will return at dawn"
		downTitleLbl.TextColor3 = C_TEXT
		local friend = getStringAttr(localPlayer, "Watching", "")
		downSubLbl.Text = "Watching " .. friend
		downSubLbl.Visible = friend ~= ""
		downOverlay.Visible = true
		forgePanel.Visible = false
	else
		downOverlay.Visible = false
	end
end

local function updateLayoutMode()
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	touchCluster.Visible = isTouch
	keyHintsPanel.Visible = not isTouch
end

local function updateScale()
	local size = screenGui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	local s = math.clamp(math.min(size.X / 880, size.Y / 480), 0.65, 1.35)
	currentScale = s
	uiScale.Scale = s
	rootFrame.Size = UDim2.fromScale(1 / s, 1 / s)

	local jumpReserve = math.ceil(132 / s)
	swingTouchBtn.Position = UDim2.new(1, -(jumpReserve + 8), 1, -12)
	touchAuxRow.Position = UDim2.new(1, -10, 1, -(jumpReserve + 8))
end

local function pushToast(text, kind)
	while #activeToasts >= 4 do
		local oldest = table.remove(activeToasts, 1)
		if oldest and oldest.Panel and oldest.Panel.Parent then
			oldest.Panel:Destroy()
		end
	end

	toastCounter += 1
	local borderCol = C_BORDER
	local textCol = C_TEXT
	if kind == "good" then
		borderCol = C_GOOD
		textCol = Color3.fromRGB(208, 240, 212)
	elseif kind == "danger" then
		borderCol = C_DANGER
		textCol = Color3.fromRGB(255, 198, 192)
	elseif kind == "info" then
		borderCol = C_CYAN
		textCol = C_TEXT
	end

	local toastPanel, toastStroke = makePanel(toastContainer, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		StrokeColor = borderCol,
		StrokeThickness = 1.25,
		LayoutOrder = toastCounter,
	})
	addPadding(toastPanel, 5, 10, 5, 10)

	local toastLbl = makeLabel(toastPanel, {
		Font = FONT_BODY,
		Text = tostring(text or ""),
		TextSize = 13,
		TextColor = textCol,
		XAlign = Enum.TextXAlignment.Center,
		Wrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 16),
	})

	local entry = { Panel = toastPanel }
	table.insert(activeToasts, entry)

	task.delay(4, function()
		if not toastPanel.Parent then
			return
		end
		local info = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local fadeTween = TweenService:Create(toastPanel, info, { BackgroundTransparency = 1 })
		TweenService:Create(toastLbl, info, { TextTransparency = 1 }):Play()
		TweenService:Create(toastStroke, info, { Transparency = 1 }):Play()
		fadeTween.Completed:Connect(function()
			for i, item in ipairs(activeToasts) do
				if item == entry then
					table.remove(activeToasts, i)
					break
				end
			end
			if toastPanel.Parent then
				toastPanel:Destroy()
			end
		end)
		fadeTween:Play()
	end)
end

-- Button interactions
axeBtn.Activated:Connect(function()
	ActionRemote:FireServer("Equip", "Axe")
end)

swordBtn.Activated:Connect(function()
	if getBoolAttr(localPlayer, "HasSword", false) then
		ActionRemote:FireServer("Equip", "Sword")
	end
end)

lanternBtn.Activated:Connect(function()
	ActionRemote:FireServer("Lantern")
end)

satchelBtn.Activated:Connect(function()
	satchelPopup.Visible = not satchelPopup.Visible
	satchelStroke.Color = satchelPopup.Visible and C_EMBER or C_BORDER
end)

palisadeBtn.Activated:Connect(function()
	ActionRemote:FireServer("Place", "Palisade")
end)

torchBtn.Activated:Connect(function()
	ActionRemote:FireServer("Place", "TorchStake")
end)

swingTouchBtn.Activated:Connect(function()
	ActionRemote:FireServer("Swing")
end)

lanternTouchBtn.Activated:Connect(function()
	ActionRemote:FireServer("Lantern")
end)

eatTouchBtn.Activated:Connect(function()
	ActionRemote:FireServer("Eat")
end)

bandageTouchBtn.Activated:Connect(function()
	ActionRemote:FireServer("Bandage")
end)

forgeCloseBtn.Activated:Connect(function()
	forgePanel.Visible = false
end)

for i = 1, 2 do
	vowChoiceCards[i].Button.Activated:Connect(function()
		votedForVow = true
		vowPanel.Visible = false
		ActionRemote:FireServer("Vow", i)
	end)
end

-- Event connections
local forgePart = nil
ProximityPromptService.PromptTriggered:Connect(function(prompt, playerWhoTriggered)
	if playerWhoTriggered == localPlayer and prompt and prompt.Name == "ForgePrompt" then
		updateForge()
		forgePanel.Visible = true
		forgePart = prompt.Parent
	end
end)

NotifyRemote.OnClientEvent:Connect(function(text, kind)
	pushToast(text, kind)
end)

RunEndedRemote.OnClientEvent:Connect(function(won, nights, restartAt)
	if won then
		endTitleLbl.Text = "Dawn breaks. Grimwatch stands."
		endTitleLbl.TextColor3 = C_EMBER
		endCardStroke.Color = C_EMBER
	else
		endTitleLbl.Text = "The watch has fallen."
		endTitleLbl.TextColor3 = C_DANGER_BRIGHT
		endCardStroke.Color = C_DANGER
	end
	endNightsLbl.Text = string.format("Nights survived: %d", nights or 0)
	endRestartAt = restartAt or 0
	local rem = endRestartAt > 0 and math.max(0, math.ceil(endRestartAt - workspace:GetServerTimeNow())) or 0
	endCountdownLbl.Text = string.format("Next run in %ds", rem)
	forgePanel.Visible = false
	endScreen.Visible = true
end)

-- RunState attribute listeners
local runStateTopAttrs = {
	"Phase",
	"Night",
	"TargetNight",
	"PhaseEndsAt",
	"BeaconFuel",
	"BeaconMaxFuel",
	"BeaconLevel",
	"BeaconFed",
	"BeaconNextFed",
	"RaidWarning",
}
for _, attrName in ipairs(runStateTopAttrs) do
	RunState:GetAttributeChangedSignal(attrName):Connect(updateTopBlock)
end

RunState:GetAttributeChangedSignal("Phase"):Connect(function()
	local phase = getStringAttr(RunState, "Phase", "Waiting")
	if phase == "Day" or phase == "Waiting" then
		endScreen.Visible = false
	end
end)

for _, attrName in ipairs({ "BellOpen", "BellVotes", "BellNeeded" }) do
	RunState:GetAttributeChangedSignal(attrName):Connect(updateBell)
end

RunState:GetAttributeChangedSignal("Squire"):Connect(updateSquire)

for _, attrName in ipairs({ "VowOffer", "VowEndsAt" }) do
	RunState:GetAttributeChangedSignal(attrName):Connect(updateVow)
end

for _, stockId in ipairs(Config.StockItems) do
	RunState:GetAttributeChangedSignal("Stock_" .. stockId):Connect(updateForge)
end

-- LocalPlayer attribute listeners
local playerLoadoutAttrs = {
	"Health",
	"Hunger",
	"Lantern",
	"LanternOn",
	"Equipped",
	"HasSword",
	"SatchelCap",
	"SatchelUsed",
}
for _, attrName in ipairs(playerLoadoutAttrs) do
	localPlayer:GetAttributeChangedSignal(attrName):Connect(updateVitalsAndLoadout)
end

localPlayer:GetAttributeChangedSignal("HasSword"):Connect(updateForge)
localPlayer:GetAttributeChangedSignal("SatchelCap"):Connect(updateForge)
localPlayer:GetAttributeChangedSignal("Hunted"):Connect(updateTopBlock)

for _, itemId in ipairs(Config.ItemOrder) do
	localPlayer:GetAttributeChangedSignal("Inv_" .. itemId):Connect(updateSatchelContents)
end

for _, kitAttr in ipairs({ "Kit_Bandage", "Kit_Palisade", "Kit_TorchStake" }) do
	localPlayer:GetAttributeChangedSignal(kitAttr):Connect(updateKits)
end

for _, statusAttr in ipairs({ "Status", "DownedEndsAt", "Watching" }) do
	localPlayer:GetAttributeChangedSignal(statusAttr):Connect(updateStatusOverlay)
end

-- Teammate listeners
Players.PlayerAdded:Connect(addTeammate)
Players.PlayerRemoving:Connect(removeTeammate)
for _, p in ipairs(Players:GetPlayers()) do
	addTeammate(p)
end

-- Responsive scale & input mode listeners
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateLayoutMode)
screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)

-- Initial sync
updateScale()
updateLayoutMode()
updateTopBlock()
updateBell()
updateSquire()
updateVitalsAndLoadout()
updateSatchelContents()
updateKits()
updateForge()
updateVow()
updateStatusOverlay()

-- 5 Hz countdown & low-fuel pulse loop
task.spawn(function()
	while screenGui.Parent do
		local now = workspace:GetServerTimeNow()

		local phase = getStringAttr(RunState, "Phase", "Waiting")
		local phaseEndsAt = getNumberAttr(RunState, "PhaseEndsAt", 0)
		local phaseRem = phaseEndsAt > 0 and math.max(0, math.ceil(phaseEndsAt - now)) or 0
		phaseLabel.Text = string.format("%s  %s", phase, formatMMSS(phaseRem))

		if beaconPercent < 0.25 then
			local pulse = 0.5 + 0.5 * math.sin(os.clock() * 6.5)
			local pulseColor = C_DANGER:Lerp(C_DANGER_BRIGHT, pulse)
			beaconBarFill.BackgroundColor3 = pulseColor
			beaconPctLabel.TextColor3 = pulseColor
			if not getBoolAttr(localPlayer, "Hunted", false) then
				topBlockStroke.Color = pulseColor
			end
		end

		-- Close the Forge when the player walks away or can no longer craft
		if forgePanel.Visible then
			local character = localPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local near = root and forgePart and (root.Position - forgePart.Position).Magnitude < 22
			if not near or getStringAttr(localPlayer, "Status", "Alive") ~= "Alive" then
				forgePanel.Visible = false
			end
		end

		if vowPanel.Visible then
			local vowEndsAt = getNumberAttr(RunState, "VowEndsAt", 0)
			local vowRem = vowEndsAt > 0 and math.max(0, math.ceil(vowEndsAt - now)) or 0
			vowCountdownLbl.Text = string.format("%ds", vowRem)
		end

		if downOverlay.Visible and getStringAttr(localPlayer, "Status", "Alive") == "Downed" then
			local downEndsAt = getNumberAttr(localPlayer, "DownedEndsAt", 0)
			local downRem = downEndsAt > 0 and math.max(0, math.ceil(downEndsAt - now)) or 0
			downSubLbl.Text = string.format("%ds remaining", downRem)
		end

		if endScreen.Visible then
			local endRem = endRestartAt > 0 and math.max(0, math.ceil(endRestartAt - now)) or 0
			endCountdownLbl.Text = string.format("Next run in %ds", endRem)
		end

		task.wait(0.2)
	end
end)
