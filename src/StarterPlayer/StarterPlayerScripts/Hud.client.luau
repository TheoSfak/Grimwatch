local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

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

-- Shown once a Sun Dial stands
local raidCountLabel = makeLabel(topBlock, {
	Font = FONT_BODY,
	Text = "",
	TextSize = 12,
	TextColor = C_TEXT_DIM,
	Size = UDim2.new(1, 0, 0, 14),
	LayoutOrder = 7,
	Visible = false,
})

local function updateRaidCount()
	local every = Config.RaidEvery
	local left = every - getNumberAttr(RunState, "Night", 0) % every
	raidCountLabel.Visible = RunState:GetAttribute("Sundial") == true
	raidCountLabel.Text = left == 1 and "Raid in the next night" or "Raid in " .. left .. " nights"
end
RunState:GetAttributeChangedSignal("Sundial"):Connect(updateRaidCount)
RunState:GetAttributeChangedSignal("Night"):Connect(updateRaidCount)
updateRaidCount()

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

-- What feeding the fire is for: "Light 32 > 46"
local lightRow = Instance.new("Frame")
lightRow.BackgroundTransparency = 1
lightRow.Size = UDim2.new(1, 0, 0, 14)
lightRow.LayoutOrder = 5
lightRow.Parent = topBlock
local lightLabel = makeLabel(lightRow, {
	Font = FONT_BODY,
	Text = "",
	TextSize = 11,
	TextColor = C_TEXT_DIM,
	Size = UDim2.fromScale(0.5, 1),
})
local feedLabel = makeLabel(lightRow, {
	Font = FONT_BODY,
	Text = "",
	TextSize = 11,
	TextColor = C_CYAN,
	XAlign = Enum.TextXAlignment.Right,
	Size = UDim2.fromScale(0.5, 1),
	Position = UDim2.fromScale(0.5, 0),
})

local statusFlagsRow = Instance.new("Frame")
statusFlagsRow.BackgroundTransparency = 1
statusFlagsRow.Size = UDim2.new(1, 0, 0, 16)
statusFlagsRow.LayoutOrder = 6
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

-- 2: Top right (teammates, under the panel of the lost children)
local topRightPanel = makePanel(rootFrame, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 74),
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

local teammatesContainer = Instance.new("Frame")
teammatesContainer.BackgroundTransparency = 1
teammatesContainer.Size = UDim2.new(1, 0, 0, 0)
teammatesContainer.AutomaticSize = Enum.AutomaticSize.Y
teammatesContainer.LayoutOrder = 2
teammatesContainer.Parent = topRightPanel
topRightPanel.Visible = false

local teammatesLayout = Instance.new("UIListLayout")
teammatesLayout.FillDirection = Enum.FillDirection.Vertical
teammatesLayout.SortOrder = Enum.SortOrder.LayoutOrder
teammatesLayout.Padding = UDim.new(0, 4)
teammatesLayout.Parent = teammatesContainer

-- 3 & 5: Bottom centre container (noise + bottom bar). The open bag is in Bag.client.luau
local bottomCenterStack = Instance.new("Frame")
bottomCenterStack.BackgroundTransparency = 1
bottomCenterStack.AnchorPoint = Vector2.new(0.5, 1)
bottomCenterStack.Position = UDim2.new(0.5, 0, 1, -8)
bottomCenterStack.Size = UDim2.fromOffset(384, 0)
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

-- How much noise hangs in the air here. Only shown when it matters
local noisePanel, noiseStroke = makePanel(bottomCenterStack, {
	Size = UDim2.fromOffset(190, 24),
	LayoutOrder = 2,
	Visible = false,
})
local noiseTrack, noiseFill = makeBar(noisePanel, {
	Size = UDim2.new(1, -12, 0, 5),
	Position = UDim2.new(0, 6, 1, -8),
	FillColor = C_EMBER,
	InitialScale = 0,
})
local noiseLbl = makeLabel(noisePanel, {
	Text = "Noise",
	TextSize = 11,
	XAlign = Enum.TextXAlignment.Center,
	Size = UDim2.new(1, 0, 0, 15),
})

-- Bottom centre main bar
local bottomBar = makePanel(bottomCenterStack, {
	Size = UDim2.new(1, 0, 0, 96),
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
healthBox.Size = UDim2.new(0.36, 0, 1, 0)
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
hungerBox.Size = UDim2.new(0.3, 0, 1, 0)
hungerBox.Position = UDim2.fromScale(0.38, 0)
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

-- Warmth bar: full is warm, empty is frozen
local warmBox = Instance.new("Frame")
warmBox.BackgroundTransparency = 1
warmBox.Size = UDim2.new(0.3, 0, 1, 0)
warmBox.Position = UDim2.fromScale(0.7, 0)
warmBox.Parent = vitalsRow
local warmTrack, warmFill = makeBar(warmBox, {
	Size = UDim2.fromScale(1, 1),
	FillColor = C_EMBER,
	InitialScale = 1,
})
local warmText = makeLabel(warmTrack, {
	Font = FONT_BODY,
	Text = "Warm",
	TextSize = 12,
	XAlign = Enum.TextXAlignment.Center,
	Size = UDim2.fromScale(1, 1),
	ZIndex = 3,
})

-- Stamina: a thin line under the bars
local _, staminaFill = makeBar(bottomBar, {
	Position = UDim2.fromOffset(0, 26),
	Size = UDim2.new(1, 0, 0, 5),
	FillColor = Color3.fromRGB(196, 206, 120),
	InitialScale = 1,
})

-- Loadout row: Axe, Sword, Gun, Lantern, Bag
local loadoutRow = Instance.new("Frame")
loadoutRow.BackgroundTransparency = 1
loadoutRow.Position = UDim2.fromOffset(0, 36)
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
	Size = UDim2.fromOffset(64, 46),
	Font = FONT_HEAD,
	TextSize = 14,
	LayoutOrder = 2,
})

local gunBtn, gunStroke = makeButton(loadoutRow, {
	Text = "",
	Size = UDim2.fromOffset(84, 46),
	LayoutOrder = 3,
	Visible = false,
})
local gunNameLbl = makeLabel(gunBtn, {
	Font = FONT_HEAD,
	Text = "Gun",
	TextSize = 13,
	XAlign = Enum.TextXAlignment.Center,
	Position = UDim2.fromOffset(0, 4),
	Size = UDim2.new(1, 0, 0, 16),
	Truncate = Enum.TextTruncate.AtEnd,
})
local gunAmmoLbl = makeLabel(gunBtn, {
	Text = "0",
	TextSize = 12,
	TextColor = C_EMBER,
	XAlign = Enum.TextXAlignment.Center,
	Position = UDim2.fromOffset(0, 20),
	Size = UDim2.new(1, 0, 0, 14),
})
local _, gunLoadFill = makeBar(gunBtn, {
	Size = UDim2.new(1, -12, 0, 5),
	Position = UDim2.new(0, 6, 1, -8),
	FillColor = C_GOOD,
	InitialScale = 1,
})

local lanternBtn, lanternStroke = makeButton(loadoutRow, {
	Text = "",
	Size = UDim2.fromOffset(76, 46),
	LayoutOrder = 4,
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
	Size = UDim2.fromOffset(60, 46),
	LayoutOrder = 5,
})
makeLabel(satchelBtn, {
	Font = FONT_HEAD,
	Text = "Bag",
	TextSize = 14,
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
touchAuxRow.Size = UDim2.fromOffset(276, 54)
touchAuxRow.Parent = touchCluster

local touchAuxLayout = Instance.new("UIListLayout")
touchAuxLayout.FillDirection = Enum.FillDirection.Horizontal
touchAuxLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
touchAuxLayout.SortOrder = Enum.SortOrder.LayoutOrder
touchAuxLayout.Padding = UDim.new(0, 6)
touchAuxLayout.Parent = touchAuxRow

local runTouchBtn, runTouchStroke = makeButton(touchAuxRow, {
	Text = "Run",
	TextSize = 14,
	Size = UDim2.fromOffset(56, 54),
	LayoutOrder = 0,
})

local lanternTouchBtn = makeButton(touchAuxRow, {
	Text = "Lantern",
	TextSize = 13,
	Size = UDim2.fromOffset(66, 54),
	LayoutOrder = 1,
})

local eatTouchBtn = makeButton(touchAuxRow, {
	Text = "Eat",
	TextSize = 14,
	Size = UDim2.fromOffset(62, 54),
	LayoutOrder = 2,
})

local bandageTouchBtn = makeButton(touchAuxRow, {
	Text = "Bandage\n0",
	TextSize = 13,
	Size = UDim2.fromOffset(74, 54),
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
	"Shift Run",
	"1 Axe",
	"2 Sword",
	"3 Gun",
	"F Lantern",
	"Tab Bag",
	"Q Eat",
	"B Heal",
	"G Build",
	"H Pick up",
	"M Map",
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
endScreen.Size = UDim2.new(1, 0, 1, 240) -- also covers the strip behind the Roblox top bar
endScreen.Position = UDim2.fromOffset(0, -120)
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

-- State tracking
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

	local level = math.floor(getNumberAttr(RunState, "BeaconLevel", 1))
	local roman = ROMAN_LEVELS[level] or tostring(level)
	beaconLevelLabel.Text = "Beacon " .. roman
	local fed = getNumberAttr(RunState, "BeaconFed", 0)
	local nextFed = getNumberAttr(RunState, "BeaconNextFed", 0)
	local reach = getNumberAttr(RunState, "SafeRadius", 0)
	local after = Config.Beacon.Levels[level + 1]
	lightLabel.Text = after and string.format("Light %d → %d", reach, after.SafeRadius) or string.format("Light %d", reach)
	feedLabel.Text = after and "Feed logs or coal" or "Highest level"
	-- The bar fills up to the next level. It never goes down
	local before = Config.Beacon.Levels[level] and Config.Beacon.Levels[level].Fed or 0
	beaconPctLabel.Text = after and string.format("%d / %d", fed, nextFed) or ""
	beaconBarFill.Size = UDim2.fromScale(after and math.clamp((fed - before) / math.max(1, nextFed - before), 0, 1) or 1, 1)

	local raidWarn = getBoolAttr(RunState, "RaidWarning", false)
	local hunted = getBoolAttr(localPlayer, "Hunted", false)
	raidLabel.Visible = raidWarn
	huntedLabel.Visible = hunted
	statusFlagsRow.Visible = raidWarn or hunted
	if hunted then
		topBlockStroke.Color = C_CYAN
	else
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

local function updateTeammatesVisibility()
	local hasAny = false
	for _ in pairs(teammateEntries) do
		hasAny = true
		break
	end
	topRightPanel.Visible = hasAny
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
		entry.State.Text = "..."
		entry.State.TextColor3 = C_TEXT_DIM
		entry.State.Visible = true
	elseif status == "Downed" then
		entry.Fill.Size = UDim2.fromScale(pct, 1)
		entry.Fill.BackgroundColor3 = C_DANGER
		entry.State.Text = "FALLEN"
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
	hungerText.TextColor3 = hunger < 25 and C_DANGER_BRIGHT or C_TEXT

	local warmth = 100 - getNumberAttr(localPlayer, "Cold", 0)
	warmFill.Size = UDim2.fromScale(math.clamp(warmth / 100, 0, 1), 1)
	warmFill.BackgroundColor3 = Color3.fromRGB(110, 176, 230):Lerp(C_EMBER, math.clamp(warmth / 100, 0, 1))
	warmText.Text = warmth < 1 and "Freezing!" or warmth < 100 - Config.Cold.Slow and "Cold" or "Warm"
	warmText.TextColor3 = warmth < 100 - Config.Cold.Slow and Color3.fromRGB(190, 226, 255) or C_TEXT

	staminaFill.Size = UDim2.fromScale(math.clamp(getNumberAttr(localPlayer, "Stamina", 100) / 100, 0, 1), 1)
	runTouchStroke.Color = getBoolAttr(localPlayer, "Sprinting", false) and C_EMBER or C_BORDER

	local noise = getNumberAttr(localPlayer, "Noise", 0)
	noisePanel.Visible = noise >= 25
	noiseFill.Size = UDim2.fromScale(math.clamp(noise / 100, 0, 1), 1)
	noiseLbl.Text = noise >= 70 and "The wolves hear you!" or "You are loud"
	noiseLbl.TextColor3 = noise >= 70 and C_DANGER_BRIGHT or C_TEXT_DIM
	noiseStroke.Color = noise >= 70 and C_DANGER or C_BORDER

	local gun = Config.Guns[getStringAttr(localPlayer, "Gun", "")]
	gunBtn.Visible = gun ~= nil
	if gun then
		local ammo = getNumberAttr(localPlayer, "Kit_" .. gun.Ammo, 0)
		gunNameLbl.Text = gun.Name
		gunAmmoLbl.Text = ammo .. " " .. Config.AmmoNames[gun.Ammo]
		gunAmmoLbl.TextColor3 = ammo > 0 and C_EMBER or C_DANGER_BRIGHT
		gunStroke.Color = equipped == "Gun" and C_EMBER or C_BORDER
		gunStroke.Thickness = equipped == "Gun" and 2 or 1
	end
	swingTouchBtn.TextColor3 = C_TEXT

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
	satchelStroke.Color = satchelUsed >= satchelCap and C_DANGER or C_BORDER
end

local function updateKits()
	local bandageCount = getNumberAttr(localPlayer, "Inv_Bandage", 0) + getNumberAttr(localPlayer, "Inv_Medkit", 0)

	bandageTouchBtn.Text = string.format("Heal\n%d", bandageCount)
	bandageTouchBtn.TextColor3 = bandageCount > 0 and C_TEXT or C_TEXT_DIM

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
	local status = getStringAttr(localPlayer, "Status", "Alive")
	local phase = getStringAttr(RunState, "Phase", "Waiting")
	bottomBar.Visible = status == "Alive"
	keyHintsPanel.Visible = status == "Alive" and UserInputService.PreferredInput ~= Enum.PreferredInput.Touch
	downOverlay.Visible = status == "Dead" and phase == "Night"
	downOverlay.BackgroundTransparency = 0.85
	downCard.Position = UDim2.fromScale(0.5, 0.72)
	downTitleLbl.Text = "You arrive with the dawn"
	downTitleLbl.TextColor3 = C_TEXT
	local friend = getStringAttr(localPlayer, "Watching", "")
	downSubLbl.Text = "Watching " .. friend
	downSubLbl.Visible = friend ~= ""
end

local function updateScale()
	local size = screenGui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	local s = math.clamp(math.min(size.X / 880, size.Y / 480), 0.65, 1.35)
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		s = math.clamp(math.min(size.X / 790, size.Y / 390), 0.75, 1.35) -- fingers need bigger buttons
	end
	currentScale = s
	uiScale.Scale = s
	rootFrame.Size = UDim2.fromScale(1 / s, 1 / s)

	-- Roblox's jump button is larger on a tablet
	local tablet = math.min(size.X, size.Y) > 500
	local jumpLeft = math.ceil((tablet and 176 or 132) / s)
	local jumpTop = math.ceil((tablet and 216 or 132) / s)
	swingTouchBtn.Position = UDim2.new(1, -(jumpLeft + 8), 1, -12)
	touchAuxRow.Position = UDim2.new(1, -10, 1, -(jumpTop + 8))
end

local function updateLayoutMode()
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	touchCluster.Visible = isTouch
	keyHintsPanel.Visible = not isTouch and getStringAttr(localPlayer, "Status", "Alive") == "Alive"
	updateScale()
	-- On a phone the build buttons take the place of the bottom bar
	local building = isTouch and localPlayer:GetAttribute("Building") == true
	bottomCenterStack.Visible = not (building and screenGui.AbsoluteSize.Y < 500)
	swingTouchBtn.Visible = not building
end
localPlayer:GetAttributeChangedSignal("Building"):Connect(updateLayoutMode)

local function pushToast(text, kind)
	-- A phone has room for two messages above the character
	local most = screenGui.AbsoluteSize.Y < 500 and 2 or 4
	while #activeToasts >= most do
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
	localPlayer:SetAttribute("BagToggle", getNumberAttr(localPlayer, "BagToggle", 0) + 1)
end)

gunBtn.Activated:Connect(function()
	ActionRemote:FireServer("Equip", "Gun")
end)

runTouchBtn.Activated:Connect(function()
	ActionRemote:FireServer("Sprint", not getBoolAttr(localPlayer, "Sprinting", false))
end)

lanternTouchBtn.Activated:Connect(function()
	ActionRemote:FireServer("Lantern")
end)

eatTouchBtn.Activated:Connect(function()
	ActionRemote:FireServer("Eat")
end)

bandageTouchBtn.Activated:Connect(function()
	ActionRemote:FireServer("Heal")
end)

for i = 1, 2 do
	vowChoiceCards[i].Button.Activated:Connect(function()
		votedForVow = true
		vowPanel.Visible = false
		ActionRemote:FireServer("Vow", i)
	end)
end

-- Event connections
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
	endCountdownLbl.Text = string.format("Stay for the next run: %ds", rem)
	endScreen.Visible = true
end)

-- RunState attribute listeners
local runStateTopAttrs = {
	"Phase",
	"Night",
	"TargetNight",
	"PhaseEndsAt",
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
	updateStatusOverlay()
end)

for _, attrName in ipairs({ "BellOpen", "BellVotes", "BellNeeded" }) do
	RunState:GetAttributeChangedSignal(attrName):Connect(updateBell)
end


for _, attrName in ipairs({ "VowOffer", "VowEndsAt" }) do
	RunState:GetAttributeChangedSignal(attrName):Connect(updateVow)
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
	"Cold",
	"Stamina",
	"Sprinting",
	"Noise",
	"Gun",
	"Kit_Bolt",
	"Kit_Shot",
}
for _, attrName in ipairs(playerLoadoutAttrs) do
	localPlayer:GetAttributeChangedSignal(attrName):Connect(updateVitalsAndLoadout)
end

localPlayer:GetAttributeChangedSignal("Hunted"):Connect(updateTopBlock)

for _, kitAttr in ipairs({ "Inv_Bandage", "Inv_Medkit" }) do
	localPlayer:GetAttributeChangedSignal(kitAttr):Connect(updateKits)
end

for _, statusAttr in ipairs({ "Status", "Watching" }) do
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
updateVitalsAndLoadout()
updateKits()
updateVow()
updateStatusOverlay()

-- 5 Hz countdown loop
task.spawn(function()
	while screenGui.Parent do
		local now = workspace:GetServerTimeNow()

		local phase = getStringAttr(RunState, "Phase", "Waiting")
		local phaseEndsAt = getNumberAttr(RunState, "PhaseEndsAt", 0)
		local phaseRem = phaseEndsAt > 0 and math.max(0, math.ceil(phaseEndsAt - now)) or 0
		phaseLabel.Text = string.format("%s  %s", phase, formatMMSS(phaseRem))

		if vowPanel.Visible then
			local vowEndsAt = getNumberAttr(RunState, "VowEndsAt", 0)
			local vowRem = vowEndsAt > 0 and math.max(0, math.ceil(vowEndsAt - now)) or 0
			vowCountdownLbl.Text = string.format("%ds", vowRem)
		end

		if gunBtn.Visible then
			local left = getNumberAttr(localPlayer, "ReloadEnds", 0) - now
			local whole = math.max(getNumberAttr(localPlayer, "ReloadFor", 1), 0.1)
			gunLoadFill.Size = UDim2.fromScale(1 - math.clamp(left / whole, 0, 1), 1)
		end

		if endScreen.Visible then
			local endRem = endRestartAt > 0 and math.max(0, math.ceil(endRestartAt - now)) or 0
			endCountdownLbl.Text = string.format("Stay for the next run: %ds", endRem)
		end

		task.wait(0.2)
	end
end)
