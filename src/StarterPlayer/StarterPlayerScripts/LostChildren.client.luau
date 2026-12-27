--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local runState = ReplicatedStorage:WaitForChild("RunState")
local configModule = ReplicatedStorage:WaitForChild("Config") :: ModuleScript
local Config = require(configModule)
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))

local CHILD_COUNT = 4
local UPDATE_INTERVAL = 1 / 15
local GROUND_Y = 1.8
local MARKER_HEIGHT_OFFSET = 14
local MARKER_Y = GROUND_Y + MARKER_HEIGHT_OFFSET
local MARKER_MIN_DIST = 12
local MARKER_MAX_DIST = 160

local PANEL_BG = Color3.fromRGB(16, 14, 18)
local PANEL_TRANSPARENCY = 0.15
local MEDALLION_DARK = Color3.fromRGB(22, 20, 25)
local BORDER_COLOR = Color3.fromRGB(92, 74, 50)
local TEXT_COLOR = Color3.fromRGB(232, 220, 196)
local DIM_COLOR = Color3.fromRGB(148, 138, 122)
local EMBER_COLOR = Color3.fromRGB(240, 142, 52)
local SAFE_GREEN = Color3.fromRGB(92, 174, 102)
local CORNER_RADIUS = UDim.new(0, 6)

local FONT_HEADING = Enum.Font.Fondamento
local FONT_BODY = Enum.Font.GothamMedium

type ChildInfo = {
	Name: string,
	Color: Color3,
	Level: number,
	Gift: string,
}

type PointerArrow = {
	Container: Frame,
	SetColor: (color: Color3) -> (),
}

type ChipWidgets = {
	Frame: Frame,
	Medallion: Frame,
	Stroke: UIStroke,
	Letter: TextLabel,
	Face: Frame,
	KeyIcon: Frame,
	Pointer: PointerArrow,
	SubLabel: TextLabel,
}

type MarkerWidgets = {
	Holder: Instance,
	SetWorldPosition: (x: number, y: number, z: number) -> (),
	Billboard: BillboardGui,
	StateLabel: TextLabel,
}

local function toRoman(num: number): string
	local n = math.floor(num)
	if n <= 0 then
		return tostring(n)
	end
	local numerals = {
		{ 10, "X" },
		{ 9, "IX" },
		{ 5, "V" },
		{ 4, "IV" },
		{ 1, "I" },
	}
	local parts = {}
	for _, entry in numerals do
		local value = entry[1] :: number
		local symbol = entry[2] :: string
		while n >= value do
			table.insert(parts, symbol)
			n -= value
		end
	end
	return table.concat(parts)
end

local function createCorner(parent: Instance, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = parent
end

local function createStroke(parent: Instance, thickness: number, color: Color3): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness
	stroke.Color = color
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function createPointerArrow(parent: Instance, initialColor: Color3, zIndex: number): PointerArrow
	local container = Instance.new("Frame")
	container.Name = "Pointer"
	container.Size = UDim2.fromOffset(8, 8)
	container.AnchorPoint = Vector2.new(0.5, 0.5)
	container.Position = UDim2.fromScale(0.5, 0.5)
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Visible = false
	container.ZIndex = zIndex
	container.Parent = parent

	local leftWing = Instance.new("Frame")
	leftWing.Name = "LeftWing"
	leftWing.Size = UDim2.fromOffset(2, 6)
	leftWing.AnchorPoint = Vector2.new(0.5, 0.5)
	leftWing.Position = UDim2.fromOffset(2, 4)
	leftWing.Rotation = 35
	leftWing.BackgroundColor3 = initialColor
	leftWing.BorderSizePixel = 0
	leftWing.ZIndex = zIndex
	leftWing.Parent = container

	local rightWing = Instance.new("Frame")
	rightWing.Name = "RightWing"
	rightWing.Size = UDim2.fromOffset(2, 6)
	rightWing.AnchorPoint = Vector2.new(0.5, 0.5)
	rightWing.Position = UDim2.fromOffset(6, 4)
	rightWing.Rotation = -35
	rightWing.BackgroundColor3 = initialColor
	rightWing.BorderSizePixel = 0
	rightWing.ZIndex = zIndex
	rightWing.Parent = container

	local tip = Instance.new("Frame")
	tip.Name = "Tip"
	tip.Size = UDim2.fromOffset(2, 3)
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	tip.Position = UDim2.fromOffset(4, 2)
	tip.BackgroundColor3 = initialColor
	tip.BorderSizePixel = 0
	tip.ZIndex = zIndex
	tip.Parent = container

	return {
		Container = container,
		SetColor = function(color: Color3)
			leftWing.BackgroundColor3 = color
			rightWing.BackgroundColor3 = color
			tip.BackgroundColor3 = color
		end,
	}
end

local childrenData: { ChildInfo } = {}
local rawChildren = if type(Config) == "table" and type(Config.Children) == "table" then Config.Children else {}
for i = 1, CHILD_COUNT do
	local entry = rawChildren[i]
	local name = if type(entry) == "table" and type(entry.Name) == "string" and #entry.Name > 0
		then entry.Name
		else "Child " .. tostring(i)
	local color = if type(entry) == "table" and typeof(entry.Color) == "Color3"
		then entry.Color
		else EMBER_COLOR
	local level = if type(entry) == "table" and type(entry.Level) == "number"
		then entry.Level
		else i
	local gift = if type(entry) == "table" and type(entry.Gift) == "string"
		then entry.Gift
		else ""

	childrenData[i] = {
		Name = name,
		Color = color,
		Level = level,
		Gift = gift,
	}
end

-- ScreenGui and UIScale root
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "LostChildrenGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 2
screenGui.IgnoreGuiInset = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local root = Instance.new("Frame")
root.Name = "Root"
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
root.BackgroundTransparency = 1
root.BorderSizePixel = 0
root.Parent = screenGui

local uiScale, scaleChanged = Screen.fit(screenGui, root)

-- Top right, next to Roblox's own buttons: only the children you can bring home right now
local hudPanel = Instance.new("Frame")
hudPanel.Name = "ChildrenPanel"
hudPanel.AnchorPoint = Vector2.new(1, 0)
hudPanel.AutomaticSize = Enum.AutomaticSize.X
hudPanel.Size = UDim2.fromOffset(0, 58)
hudPanel.BackgroundTransparency = 1
hudPanel.Parent = root
do
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = hudPanel
	local function place()
		hudPanel.Position = UDim2.new(1, -10, 0, -Screen.topbar() / uiScale.Scale)
	end
	scaleChanged:Connect(place)
	place()
end

local chips: { ChipWidgets } = {}
for i = 1, CHILD_COUNT do
	local info = childrenData[i]

	local chip = Instance.new("Frame")
	chip.Name = "ChildChip" .. tostring(i)
	chip.Size = UDim2.fromOffset(48, 60)
	chip.LayoutOrder = i
	chip.Visible = false
	chip.BackgroundTransparency = 1
	chip.BorderSizePixel = 0
	chip.Parent = hudPanel

	local medallionHolder = Instance.new("Frame")
	medallionHolder.Name = "MedallionHolder"
	medallionHolder.Size = UDim2.fromOffset(48, 42)
	medallionHolder.Position = UDim2.fromOffset(0, 0)
	medallionHolder.BackgroundTransparency = 1
	medallionHolder.BorderSizePixel = 0
	medallionHolder.Parent = chip

	local medallion = Instance.new("Frame")
	medallion.Name = "Medallion"
	medallion.Size = UDim2.fromOffset(30, 30)
	medallion.AnchorPoint = Vector2.new(0.5, 0.5)
	medallion.Position = UDim2.fromOffset(24, 21)
	medallion.BackgroundColor3 = MEDALLION_DARK
	medallion.BackgroundTransparency = 0
	medallion.BorderSizePixel = 0
	medallion.ZIndex = 2
	medallion.Parent = medallionHolder
	createCorner(medallion, UDim.new(1, 0))
	local medallionStroke = createStroke(medallion, 2, DIM_COLOR)

	local letter = Instance.new("TextLabel")
	letter.Name = "Letter"
	letter.Size = UDim2.fromScale(1, 1)
	letter.BackgroundTransparency = 1
	letter.BorderSizePixel = 0
	letter.Font = FONT_HEADING
	letter.TextSize = 16
	letter.TextColor3 = DIM_COLOR
	letter.Text = "?"
	letter.ZIndex = 3
	letter.Parent = medallion

	-- A small sad face in a hood of the child's colour: nobody can guess what a letter means
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundTransparency = 1
	face.Visible = false
	face.ZIndex = 3
	face.Parent = medallion
	local function dot(x: number, y: number, w: number, h: number, color: Color3, z: number)
		local part = Instance.new("Frame")
		part.AnchorPoint = Vector2.new(0.5, 0.5)
		part.Position = UDim2.fromOffset(x, y)
		part.Size = UDim2.fromOffset(w, h)
		part.BackgroundColor3 = color
		part.BorderSizePixel = 0
		part.ZIndex = z
		part.Parent = face
		createCorner(part, UDim.new(1, 0))
	end
	dot(15, 15, 26, 26, info.Color, 3)
	dot(15, 17, 19, 18, Color3.fromRGB(242, 208, 176), 4)
	dot(11, 16, 3, 4, Color3.fromRGB(40, 28, 24), 5)
	dot(19, 16, 3, 4, Color3.fromRGB(40, 28, 24), 5)
	dot(15, 22, 5, 2, Color3.fromRGB(150, 80, 70), 5)
	dot(20, 20, 2, 4, Color3.fromRGB(110, 190, 235), 5)

	-- Key icon built from 3 frames in the corner of the medallion
	local keyIcon = Instance.new("Frame")
	keyIcon.Name = "KeyIcon"
	keyIcon.Size = UDim2.fromOffset(12, 10)
	keyIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	keyIcon.Position = UDim2.fromOffset(36, 31)
	keyIcon.Rotation = -25
	keyIcon.BackgroundTransparency = 1
	keyIcon.BorderSizePixel = 0
	keyIcon.Visible = false
	keyIcon.ZIndex = 4
	keyIcon.Parent = medallionHolder

	local keyBow = Instance.new("Frame")
	keyBow.Name = "Bow"
	keyBow.Size = UDim2.fromOffset(5, 5)
	keyBow.Position = UDim2.fromOffset(0, 2)
	keyBow.BackgroundTransparency = 1
	keyBow.BorderSizePixel = 0
	keyBow.ZIndex = 4
	keyBow.Parent = keyIcon
	createCorner(keyBow, UDim.new(1, 0))
	createStroke(keyBow, 1.5, EMBER_COLOR)

	local keyShaft = Instance.new("Frame")
	keyShaft.Name = "Shaft"
	keyShaft.Size = UDim2.fromOffset(7, 2)
	keyShaft.Position = UDim2.fromOffset(4, 3)
	keyShaft.BackgroundColor3 = EMBER_COLOR
	keyShaft.BorderSizePixel = 0
	keyShaft.ZIndex = 4
	keyShaft.Parent = keyIcon

	local keyTooth = Instance.new("Frame")
	keyTooth.Name = "Tooth"
	keyTooth.Size = UDim2.fromOffset(2, 3)
	keyTooth.Position = UDim2.fromOffset(9, 4)
	keyTooth.BackgroundColor3 = EMBER_COLOR
	keyTooth.BorderSizePixel = 0
	keyTooth.ZIndex = 4
	keyTooth.Parent = keyIcon

	local pointer = createPointerArrow(medallionHolder, info.Color, 5)

	local subLabel = Instance.new("TextLabel")
	subLabel.Name = "SubLabel"
	subLabel.Size = UDim2.new(1, 0, 0, 14)
	subLabel.Position = UDim2.fromOffset(0, 42)
	subLabel.BackgroundTransparency = 1
	subLabel.BorderSizePixel = 0
	subLabel.Font = FONT_BODY
	subLabel.TextSize = 13
	subLabel.TextColor3 = DIM_COLOR
	subLabel.TextStrokeColor3 = PANEL_BG
	subLabel.TextStrokeTransparency = 0.35
	subLabel.Text = "Fire " .. toRoman(info.Level)
	subLabel.Parent = chip

	chips[i] = {
		Frame = chip,
		Medallion = medallion,
		Stroke = medallionStroke,
		Letter = letter,
		Face = face,
		KeyIcon = keyIcon,
		Pointer = pointer,
		SubLabel = subLabel,
	}
end

-- Carry banner (centre x, y = 0.66)
local carryBanner = Instance.new("Frame")
carryBanner.Name = "CarryBanner"
carryBanner.AnchorPoint = Vector2.new(0.5, 0)
carryBanner.Position = UDim2.fromScale(0.5, 0.66)
carryBanner.Size = UDim2.fromOffset(320, 44)
carryBanner.BackgroundColor3 = PANEL_BG
carryBanner.BackgroundTransparency = PANEL_TRANSPARENCY
carryBanner.BorderSizePixel = 0
carryBanner.Visible = false
carryBanner.Parent = root
createCorner(carryBanner, CORNER_RADIUS)
createStroke(carryBanner, 1, BORDER_COLOR)

local carryLabel = Instance.new("TextLabel")
carryLabel.Name = "CarryLabel"
carryLabel.Position = UDim2.fromOffset(12, 0)
carryLabel.Size = UDim2.new(1, -96, 1, 0)
carryLabel.BackgroundTransparency = 1
carryLabel.BorderSizePixel = 0
carryLabel.Font = FONT_HEADING
carryLabel.TextSize = 16
carryLabel.TextColor3 = TEXT_COLOR
carryLabel.TextXAlignment = Enum.TextXAlignment.Left
carryLabel.TextTruncate = Enum.TextTruncate.AtEnd
carryLabel.Text = ""
carryLabel.Parent = carryBanner

local beaconDistLabel = Instance.new("TextLabel")
beaconDistLabel.Name = "BeaconDistance"
beaconDistLabel.Position = UDim2.new(1, -84, 0, 0)
beaconDistLabel.Size = UDim2.fromOffset(38, 44)
beaconDistLabel.BackgroundTransparency = 1
beaconDistLabel.BorderSizePixel = 0
beaconDistLabel.Font = FONT_BODY
beaconDistLabel.TextSize = 13
beaconDistLabel.TextColor3 = EMBER_COLOR
beaconDistLabel.TextXAlignment = Enum.TextXAlignment.Right
beaconDistLabel.Text = "--"
beaconDistLabel.Parent = carryBanner

local beaconCompass = Instance.new("Frame")
beaconCompass.Name = "BeaconCompass"
beaconCompass.AnchorPoint = Vector2.new(0.5, 0.5)
beaconCompass.Position = UDim2.new(1, -24, 0.5, 0)
beaconCompass.Size = UDim2.fromOffset(36, 36)
beaconCompass.BackgroundTransparency = 1
beaconCompass.BorderSizePixel = 0
beaconCompass.Parent = carryBanner

local beaconRing = Instance.new("Frame")
beaconRing.Name = "BeaconRing"
beaconRing.AnchorPoint = Vector2.new(0.5, 0.5)
beaconRing.Position = UDim2.fromScale(0.5, 0.5)
beaconRing.Size = UDim2.fromOffset(16, 16)
beaconRing.BackgroundColor3 = MEDALLION_DARK
beaconRing.BorderSizePixel = 0
beaconRing.Parent = beaconCompass
createCorner(beaconRing, UDim.new(1, 0))
createStroke(beaconRing, 1.5, EMBER_COLOR)

local beaconCore = Instance.new("Frame")
beaconCore.Name = "BeaconCore"
beaconCore.AnchorPoint = Vector2.new(0.5, 0.5)
beaconCore.Position = UDim2.fromScale(0.5, 0.5)
beaconCore.Size = UDim2.fromOffset(6, 6)
beaconCore.BackgroundColor3 = EMBER_COLOR
beaconCore.BorderSizePixel = 0
beaconCore.Parent = beaconCompass
createCorner(beaconCore, UDim.new(1, 0))

local beaconPointer = createPointerArrow(beaconCompass, EMBER_COLOR, 5)

-- Big moment card (centred at y = 0.3)
local momentCard = Instance.new("Frame")
momentCard.Name = "SafeMomentCard"
momentCard.AnchorPoint = Vector2.new(0.5, 0.5)
momentCard.Position = UDim2.fromScale(0.5, 0.42)
momentCard.Size = UDim2.fromOffset(360, 0)
momentCard.AutomaticSize = Enum.AutomaticSize.Y
momentCard.BackgroundColor3 = PANEL_BG
momentCard.BackgroundTransparency = 1
momentCard.BorderSizePixel = 0
momentCard.Visible = false
momentCard.ZIndex = 10
momentCard.Parent = root
createCorner(momentCard, CORNER_RADIUS)
local momentStroke = createStroke(momentCard, 1, BORDER_COLOR)
momentStroke.Transparency = 1

local momentPadding = Instance.new("UIPadding")
momentPadding.PaddingTop = UDim.new(0, 14)
momentPadding.PaddingBottom = UDim.new(0, 14)
momentPadding.PaddingLeft = UDim.new(0, 18)
momentPadding.PaddingRight = UDim.new(0, 18)
momentPadding.Parent = momentCard

local momentLayout = Instance.new("UIListLayout")
momentLayout.FillDirection = Enum.FillDirection.Vertical
momentLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
momentLayout.SortOrder = Enum.SortOrder.LayoutOrder
momentLayout.Padding = UDim.new(0, 4)
momentLayout.Parent = momentCard

local momentTitle = Instance.new("TextLabel")
momentTitle.Name = "Title"
momentTitle.LayoutOrder = 1
momentTitle.Size = UDim2.new(1, 0, 0, 0)
momentTitle.AutomaticSize = Enum.AutomaticSize.Y
momentTitle.BackgroundTransparency = 1
momentTitle.BorderSizePixel = 0
momentTitle.Font = FONT_HEADING
momentTitle.TextSize = 24
momentTitle.TextColor3 = TEXT_COLOR
momentTitle.TextTransparency = 1
momentTitle.TextWrapped = true
momentTitle.ZIndex = 11
momentTitle.Parent = momentCard

local momentGift = Instance.new("TextLabel")
momentGift.Name = "Gift"
momentGift.LayoutOrder = 2
momentGift.Size = UDim2.new(1, 0, 0, 0)
momentGift.AutomaticSize = Enum.AutomaticSize.Y
momentGift.BackgroundTransparency = 1
momentGift.BorderSizePixel = 0
momentGift.Font = FONT_BODY
momentGift.TextSize = 14
momentGift.TextColor3 = TEXT_COLOR
momentGift.TextTransparency = 1
momentGift.TextWrapped = true
momentGift.ZIndex = 11
momentGift.Parent = momentCard

local momentBonus = Instance.new("TextLabel")
momentBonus.Name = "Bonus"
momentBonus.LayoutOrder = 3
momentBonus.Size = UDim2.new(1, 0, 0, 0)
momentBonus.AutomaticSize = Enum.AutomaticSize.Y
momentBonus.BackgroundTransparency = 1
momentBonus.BorderSizePixel = 0
momentBonus.Font = FONT_BODY
momentBonus.TextSize = 13
momentBonus.TextColor3 = EMBER_COLOR
momentBonus.TextTransparency = 1
momentBonus.Text = "+1 night at every dawn"
momentBonus.TextWrapped = true
momentBonus.ZIndex = 11
momentBonus.Parent = momentCard

-- World markers (created once and reused)
local markers: { MarkerWidgets } = {}
local terrain = Workspace:FindFirstChildOfClass("Terrain")

for i = 1, CHILD_COUNT do
	local info = childrenData[i]

	local holder: Instance
	local setWorldPosition: (x: number, y: number, z: number) -> ()

	if terrain then
		local attachment = Instance.new("Attachment")
		attachment.Name = "ChildMarkerAnchor" .. tostring(i)
		attachment.WorldPosition = Vector3.new(0, MARKER_Y, 0)
		attachment.Parent = terrain
		holder = attachment
		setWorldPosition = function(x: number, y: number, z: number)
			attachment.WorldPosition = Vector3.new(x, y, z)
		end
	else
		local part = Instance.new("Part")
		part.Name = "ChildMarkerAnchor" .. tostring(i)
		part.Size = Vector3.new(0.2, 0.2, 0.2)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.CFrame = CFrame.new(0, MARKER_Y, 0)
		part.Parent = Workspace
		holder = part
		setWorldPosition = function(x: number, y: number, z: number)
			part.CFrame = CFrame.new(x, y, z)
		end
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ChildWorldMarker" .. tostring(i)
	billboard.Adornee = holder
	billboard.AlwaysOnTop = true
	billboard.Enabled = false
	billboard.ResetOnSpawn = false
	billboard.Size = UDim2.fromOffset(200, 48)
	billboard.Parent = playerGui

	local card = Instance.new("Frame")
	card.Name = "MarkerCard"
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = PANEL_BG
	card.BackgroundTransparency = PANEL_TRANSPARENCY
	card.BorderSizePixel = 0
	card.Parent = billboard
	createCorner(card, CORNER_RADIUS)
	createStroke(card, 1, BORDER_COLOR)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = card

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "ChildName"
	nameLabel.Size = UDim2.new(1, 0, 0, 20)
	nameLabel.Position = UDim2.fromOffset(0, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.BorderSizePixel = 0
	nameLabel.Font = FONT_HEADING
	nameLabel.TextSize = 16
	nameLabel.TextColor3 = info.Color
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.Text = info.Name
	nameLabel.Parent = card

	local stateLabel = Instance.new("TextLabel")
	stateLabel.Name = "ChildState"
	stateLabel.Size = UDim2.new(1, 0, 0, 16)
	stateLabel.Position = UDim2.fromOffset(0, 22)
	stateLabel.BackgroundTransparency = 1
	stateLabel.BorderSizePixel = 0
	stateLabel.Font = FONT_BODY
	stateLabel.TextSize = 13
	stateLabel.TextColor3 = info.Color
	stateLabel.TextTruncate = Enum.TextTruncate.AtEnd
	stateLabel.Text = ""
	stateLabel.Parent = card

	markers[i] = {
		Holder = holder,
		SetWorldPosition = setWorldPosition,
		Billboard = billboard,
		StateLabel = stateLabel,
	}
end

-- State helpers
local function getChildState(index: number): string
	local raw = runState:GetAttribute("Child" .. tostring(index))
	if type(raw) == "string" then
		return raw
	end
	return "Hidden"
end

local function getChildXZ(index: number): (number?, number?)
	local x = runState:GetAttribute("Child" .. tostring(index) .. "X")
	local z = runState:GetAttribute("Child" .. tostring(index) .. "Z")
	if type(x) == "number" and type(z) == "number" then
		return x, z
	end
	return nil, nil
end

local function getPlayerXZ(): (number?, number?)
	local character = localPlayer.Character
	if not character then
		return nil, nil
	end
	local rootPart = character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
	if rootPart and rootPart:IsA("BasePart") then
		local pos = rootPart.Position
		return pos.X, pos.Z
	end
	return nil, nil
end

local function getCameraBasisXZ(): (Vector3?, Vector3?)
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil, nil
	end
	local look = camera.CFrame.LookVector
	local flatForward = Vector3.new(look.X, 0, look.Z)
	if flatForward.Magnitude < 1e-3 then
		local up = camera.CFrame.UpVector
		flatForward = Vector3.new(up.X, 0, up.Z)
	end
	if flatForward.Magnitude < 1e-4 then
		return Vector3.new(0, 0, -1), Vector3.new(1, 0, 0)
	end
	flatForward = flatForward.Unit
	local flatRight = Vector3.new(-flatForward.Z, 0, flatForward.X)
	return flatForward, flatRight
end

local function updatePointer(
	pointer: PointerArrow,
	centerX: number,
	centerY: number,
	orbitRadius: number,
	px: number,
	pz: number,
	tx: number,
	tz: number,
	flatForward: Vector3?,
	flatRight: Vector3?
)
	if not flatForward or not flatRight then
		pointer.Container.Visible = false
		return
	end
	local dx = tx - px
	local dz = tz - pz
	if dx * dx + dz * dz < 1e-4 then
		pointer.Container.Visible = false
		return
	end
	local forwardDot = dx * flatForward.X + dz * flatForward.Z
	local rightDot = dx * flatRight.X + dz * flatRight.Z
	local angleRad = math.atan2(rightDot, forwardDot)

	pointer.Container.Position = UDim2.fromOffset(
		centerX + math.sin(angleRad) * orbitRadius,
		centerY - math.cos(angleRad) * orbitRadius
	)
	pointer.Container.Rotation = math.deg(angleRad)
	pointer.Container.Visible = true
end

-- Big moment queue
local momentQueue: { number } = {}
local isShowingMoment = false

local tweenInInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local tweenOutInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local function processMomentQueue()
	if isShowingMoment then
		return
	end
	isShowingMoment = true

	while #momentQueue > 0 do
		local index = table.remove(momentQueue, 1) :: number
		local info = childrenData[index]
		if info then
			momentTitle.Text = info.Name .. " is home"
			momentTitle.TextColor3 = info.Color
			momentGift.Text = if #info.Gift > 0 then (info.Name .. " " .. info.Gift) else info.Name

			momentCard.Position = UDim2.new(0.5, 0, 0.42, 14)
			momentCard.BackgroundTransparency = 1
			momentStroke.Transparency = 1
			momentTitle.TextTransparency = 1
			momentGift.TextTransparency = 1
			momentBonus.TextTransparency = 1
			momentCard.Visible = true

			local tCardIn = TweenService:Create(momentCard, tweenInInfo, {
				Position = UDim2.fromScale(0.5, 0.42),
				BackgroundTransparency = PANEL_TRANSPARENCY,
			})
			local tStrokeIn = TweenService:Create(momentStroke, tweenInInfo, { Transparency = 0 })
			local tTitleIn = TweenService:Create(momentTitle, tweenInInfo, { TextTransparency = 0 })
			local tGiftIn = TweenService:Create(momentGift, tweenInInfo, { TextTransparency = 0 })
			local tBonusIn = TweenService:Create(momentBonus, tweenInInfo, { TextTransparency = 0 })

			tCardIn:Play()
			tStrokeIn:Play()
			tTitleIn:Play()
			tGiftIn:Play()
			tBonusIn:Play()
			tCardIn.Completed:Wait()

			task.wait(5)

			local tCardOut = TweenService:Create(momentCard, tweenOutInfo, {
				Position = UDim2.new(0.5, 0, 0.42, -14),
				BackgroundTransparency = 1,
			})
			local tStrokeOut = TweenService:Create(momentStroke, tweenOutInfo, { Transparency = 1 })
			local tTitleOut = TweenService:Create(momentTitle, tweenOutInfo, { TextTransparency = 1 })
			local tGiftOut = TweenService:Create(momentGift, tweenOutInfo, { TextTransparency = 1 })
			local tBonusOut = TweenService:Create(momentBonus, tweenOutInfo, { TextTransparency = 1 })

			tCardOut:Play()
			tStrokeOut:Play()
			tTitleOut:Play()
			tGiftOut:Play()
			tBonusOut:Play()
			tCardOut.Completed:Wait()

			momentCard.Visible = false
		end
	end

	isShowingMoment = false
end

local function enqueueMoment(index: number)
	table.insert(momentQueue, index)
	if not isShowingMoment then
		task.spawn(processMomentQueue)
	end
end

-- Chip visual state updater
local function applyChipStaticVisuals(index: number, state: string, now: number)
	local chip = chips[index]
	local info = childrenData[index]
	local initial = string.sub(info.Name, 1, 1)
	chip.Frame.Visible = runState:GetAttribute("Phase") ~= "Ended" and (state == "Lost" or state == "Key" or state == "Free")

	if state == "Hidden" then
		chip.Medallion.BackgroundColor3 = MEDALLION_DARK
		chip.Medallion.BackgroundTransparency = 0
		chip.Stroke.Color = DIM_COLOR
		chip.Letter.Text = "?"
		chip.Letter.TextColor3 = DIM_COLOR
		chip.KeyIcon.Visible = false
		chip.Pointer.Container.Visible = false
		chip.SubLabel.Text = "Fire " .. toRoman(info.Level)
		chip.SubLabel.TextColor3 = DIM_COLOR
	elseif state == "Lost" then
		chip.Medallion.BackgroundColor3 = MEDALLION_DARK
		chip.Medallion.BackgroundTransparency = 0
		chip.Stroke.Color = info.Color
		chip.Letter.Text = initial
		chip.Letter.TextColor3 = info.Color
		chip.KeyIcon.Visible = false
		chip.SubLabel.TextColor3 = TEXT_COLOR
	elseif state == "Key" then
		chip.Medallion.BackgroundColor3 = MEDALLION_DARK
		chip.Medallion.BackgroundTransparency = 0
		chip.Stroke.Color = info.Color
		chip.Letter.Text = initial
		chip.Letter.TextColor3 = info.Color
		chip.KeyIcon.Visible = true
		chip.SubLabel.TextColor3 = TEXT_COLOR
	elseif state == "Free" or state == "Carried" then
		local pulse = 0.5 + 0.14 * math.sin(now * 3.2 + index)
		chip.Medallion.BackgroundColor3 = MEDALLION_DARK:Lerp(info.Color, pulse)
		chip.Medallion.BackgroundTransparency = 0
		chip.Stroke.Color = info.Color
		chip.Letter.Text = initial
		chip.Letter.TextColor3 = TEXT_COLOR
		chip.KeyIcon.Visible = false
		if state == "Carried" then
			chip.Pointer.Container.Visible = false
			chip.SubLabel.Text = "Carried"
		end
		chip.SubLabel.TextColor3 = TEXT_COLOR
	elseif state == "Safe" then
		chip.Medallion.BackgroundColor3 = info.Color
		chip.Medallion.BackgroundTransparency = 0
		chip.Stroke.Color = info.Color
		chip.Letter.Text = initial
		chip.Letter.TextColor3 = TEXT_COLOR
		chip.KeyIcon.Visible = false
		chip.Pointer.Container.Visible = false
		chip.SubLabel.Text = "Home"
		chip.SubLabel.TextColor3 = SAFE_GREEN
	else
		chip.Medallion.BackgroundColor3 = MEDALLION_DARK
		chip.Medallion.BackgroundTransparency = 0
		chip.Stroke.Color = DIM_COLOR
		chip.Letter.Text = "?"
		chip.Letter.TextColor3 = DIM_COLOR
		chip.KeyIcon.Visible = false
		chip.Pointer.Container.Visible = false
		chip.SubLabel.Text = "Fire " .. toRoman(info.Level)
		chip.SubLabel.TextColor3 = DIM_COLOR
	end
	local known = chip.Letter.Text ~= "?"
	chip.Face.Visible = known
	chip.Letter.Visible = not known
end

local function updateCarryBannerState()
	local carrying = localPlayer:GetAttribute("Carrying")
	if type(carrying) == "number" then
		local index = math.floor(carrying)
		if index >= 1 and index <= CHILD_COUNT and childrenData[index] then
			carryLabel.Text = "Carry " .. childrenData[index].Name .. " back to the light"
			carryBanner.Visible = true
			return
		end
	end
	carryBanner.Visible = false
	beaconPointer.Container.Visible = false
end

-- Track initial states so first read never triggers the Safe big moment
local lastStates: { string } = {}
local nowInit = os.clock()
for i = 1, CHILD_COUNT do
	local initialState = getChildState(i)
	lastStates[i] = initialState
	applyChipStaticVisuals(i, initialState, nowInit)

	runState:GetAttributeChangedSignal("Child" .. tostring(i)):Connect(function()
		local newState = getChildState(i)
		local prevState = lastStates[i]
		lastStates[i] = newState
		applyChipStaticVisuals(i, newState, os.clock())
		if newState == "Safe" and prevState ~= "Safe" then
			enqueueMoment(i)
		end
	end)
end

updateCarryBannerState()
localPlayer:GetAttributeChangedSignal("Carrying"):Connect(updateCarryBannerState)

-- Throttled update loop (<= 15 Hz, no instance creation)
local lastUpdate = 0
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if now - lastUpdate < UPDATE_INTERVAL then
		return
	end
	lastUpdate = now

	local px, pz = getPlayerXZ()
	local flatForward, flatRight = getCameraBasisXZ()

	for i = 1, CHILD_COUNT do
		local state = getChildState(i)
		local chip = chips[i]
		local marker = markers[i]
		local info = childrenData[i]

		applyChipStaticVisuals(i, state, now)

		local isTrackingState = (state == "Lost" or state == "Key" or state == "Free")
		if isTrackingState then
			local tx, tz = getChildXZ(i)
			if px and pz and tx and tz then
				local dx = tx - px
				local dz = tz - pz
				local dist = math.sqrt(dx * dx + dz * dz)

				chip.SubLabel.Text = tostring(math.floor(dist + 0.5))
				updatePointer(chip.Pointer, 24, 21, 18, px, pz, tx, tz, flatForward, flatRight)

				if dist >= MARKER_MIN_DIST and dist <= MARKER_MAX_DIST then
					marker.SetWorldPosition(tx, MARKER_Y, tz)
					if state == "Lost" then
						marker.StateLabel.Text = "Locked: defeat the keepers"
					elseif state == "Key" then
						marker.StateLabel.Text = "Unlock the cage"
					else
						marker.StateLabel.Text = "Pick up " .. info.Name
					end
					marker.Billboard.Enabled = true
				else
					marker.Billboard.Enabled = false
				end
			else
				chip.SubLabel.Text = "--"
				chip.Pointer.Container.Visible = false
				marker.Billboard.Enabled = false
			end
		else
			marker.Billboard.Enabled = false
		end
	end

	-- Update Carry banner distance & pointer to Beacon at (0, 0)
	local carrying = localPlayer:GetAttribute("Carrying")
	if type(carrying) == "number" and carrying >= 1 and carrying <= CHILD_COUNT then
		if px and pz then
			local distToBeacon = math.sqrt(px * px + pz * pz)
			beaconDistLabel.Text = tostring(math.floor(distToBeacon + 0.5))
			updatePointer(beaconPointer, 18, 18, 13, px, pz, 0, 0, flatForward, flatRight)
		else
			beaconDistLabel.Text = "--"
			beaconPointer.Container.Visible = false
		end
	end
end)
