-- The map: a small round one and a large one (M). Shown once the Map is built. Made by Antigravity.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Land = require(ReplicatedStorage:WaitForChild("Land"))
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local runState = ReplicatedStorage:WaitForChild("RunState")

local LAND_COLOR = Color3.fromRGB(104, 92, 66)
local GLOOM_COLOR = Color3.fromRGB(16, 14, 18)
local EMBER_COLOR = Color3.fromRGB(240, 142, 52)
local BORDER_COLOR = Color3.fromRGB(92, 74, 50)
local TEXT_COLOR = Color3.fromRGB(232, 220, 196)
local DANGER_COLOR = Color3.fromRGB(200, 52, 44)
local OWN_MARKER_COLOR = Color3.fromRGB(232, 220, 196)

local STONE_COLOR = Color3.fromRGB(110, 224, 236)
local DIM_COLOR = Color3.fromRGB(110, 112, 118)

local SMALL_MAP_SIZE = 132
local SMALL_MAP_RADIUS_PX = SMALL_MAP_SIZE * 0.5
local SMALL_RANGE_STUDS = 110
local SMALL_PX_PER_STUD = SMALL_MAP_RADIUS_PX / SMALL_RANGE_STUDS
local SMALL_EDGE_CLAMP_PX = SMALL_MAP_RADIUS_PX - 6

local LARGE_MAP_SIZE = 420
local LARGE_MAP_RADIUS_PX = LARGE_MAP_SIZE * 0.5
local LARGE_MAX_RADIUS_STUDS = Land.WALL + 8
local LARGE_PX_PER_STUD = LARGE_MAP_RADIUS_PX / LARGE_MAX_RADIUS_STUDS

local UPDATE_INTERVAL = 1 / 15

local CHILD_STATUS_TEXT: { [string]: string } = {
	Lost = "locked",
	Key = "key found",
	Free = "waiting",
}

local GOAL_COLOR = Color3.fromRGB(255, 214, 120)

local LANDMARKS = {}
for _, mark in Land.Landmarks do
	table.insert(LANDMARKS, { name = mark.Name, x = mark.At.X, z = mark.At.Z })
end
for region, at in Land.Stones do
	table.insert(LANDMARKS, { name = "Oathstone", x = at.X, z = at.Z, stone = "Stone" .. region })
end

for _, landmark in LANDMARKS do
	landmark.distFromOrigin = math.sqrt(landmark.x * landmark.x + landmark.z * landmark.z)
end

local function makeRoundCorner(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = parent
	return corner
end

local function makeStroke(parent: Instance, color: Color3, thickness: number, transparency: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function createArrowMarker(parent: Instance, zIndex: number): Frame
	local container = Instance.new("Frame")
	container.Name = "PlayerArrow"
	container.Size = UDim2.fromOffset(16, 16)
	container.AnchorPoint = Vector2.new(0.5, 0.5)
	container.Position = UDim2.fromScale(0.5, 0.5)
	container.BackgroundTransparency = 1
	container.ZIndex = zIndex
	container.Parent = parent

	local function addBar(x: number, y: number, w: number, h: number, rot: number, color: Color3, barZ: number)
		local bar = Instance.new("Frame")
		bar.Size = UDim2.fromOffset(w, h)
		bar.Position = UDim2.fromOffset(x, y)
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Rotation = rot
		bar.BackgroundColor3 = color
		bar.BorderSizePixel = 0
		bar.ZIndex = barZ
		makeRoundCorner(bar)
		bar.Parent = container
	end

	-- Dark outline bars behind the marker for contrast against the light circle
	addBar(5, 8, 5, 12, 30, GLOOM_COLOR, zIndex)
	addBar(11, 8, 5, 12, -30, GLOOM_COLOR, zIndex)
	addBar(8, 8, 5, 11, 0, GLOOM_COLOR, zIndex)

	addBar(5, 8, 3, 10, 30, OWN_MARKER_COLOR, zIndex + 1)
	addBar(11, 8, 3, 10, -30, OWN_MARKER_COLOR, zIndex + 1)
	addBar(8, 8, 3, 9, 0, OWN_MARKER_COLOR, zIndex + 1)

	return container
end

local function createDot(parent: Instance, name: string, sizePx: number, color: Color3, zIndex: number): Frame
	local dot = Instance.new("Frame")
	dot.Name = name
	dot.Size = UDim2.fromOffset(sizePx, sizePx)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.BackgroundColor3 = color
	dot.BorderSizePixel = 0
	dot.ZIndex = zIndex
	makeRoundCorner(dot)
	makeStroke(dot, GLOOM_COLOR, 1)
	dot.Parent = parent
	return dot
end

local function createChildDot(parent: Instance, name: string, sizePx: number, color: Color3, zIndex: number): (Frame, UIStroke)
	local dot = Instance.new("Frame")
	dot.Name = name
	dot.Size = UDim2.fromOffset(sizePx, sizePx)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.BackgroundColor3 = color
	dot.BorderSizePixel = 0
	dot.ZIndex = zIndex
	dot.Visible = false
	makeRoundCorner(dot)
	local stroke = makeStroke(dot, Color3.new(1, 1, 1), 1.5)
	dot.Parent = parent
	return dot, stroke
end

local function createLabel(parent: Instance, text: string, font: Enum.Font, textSize: number, color: Color3, zIndex: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, 0)
	label.Font = font
	label.TextSize = textSize
	label.TextColor3 = color
	label.TextStrokeColor3 = GLOOM_COLOR
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.ZIndex = zIndex
	label.Parent = parent
	return label
end

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MapGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 3
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- else the land hides behind the large map
screenGui.Enabled = false
screenGui.Parent = playerGui

-- Small Map
local smallMapFrame = Instance.new("Frame")
smallMapFrame.Name = "SmallMap"
smallMapFrame.Size = UDim2.fromOffset(SMALL_MAP_SIZE, SMALL_MAP_SIZE)
smallMapFrame.Position = UDim2.new(0, 14, 0.45, 0)
smallMapFrame.AnchorPoint = Vector2.new(0, 0.5)
smallMapFrame.BackgroundColor3 = GLOOM_COLOR
smallMapFrame.BorderSizePixel = 0
makeRoundCorner(smallMapFrame).CornerRadius = UDim.new(0, 6)
makeStroke(smallMapFrame, BORDER_COLOR, 2)
smallMapFrame.Parent = screenGui

local smallUIScale = Instance.new("UIScale")
smallUIScale.Parent = smallMapFrame

-- A plain frame: it clips on every device, a CanvasGroup did not
local smallCanvas = Instance.new("Frame")
smallCanvas.ClipsDescendants = true
smallCanvas.Name = "MapCanvas"
smallCanvas.Size = UDim2.fromScale(1, 1)
smallCanvas.BackgroundColor3 = GLOOM_COLOR
smallCanvas.BorderSizePixel = 0
makeRoundCorner(smallCanvas).CornerRadius = UDim.new(0, 6)
smallCanvas.Parent = smallMapFrame

local smallLandCircle = Instance.new("Frame")
smallLandCircle.Name = "OpenLand"
smallLandCircle.AnchorPoint = Vector2.new(0.5, 0.5)
smallLandCircle.BackgroundColor3 = LAND_COLOR
smallLandCircle.BorderSizePixel = 0
smallLandCircle.ZIndex = 1
makeRoundCorner(smallLandCircle)
makeStroke(smallLandCircle, BORDER_COLOR, 1.5)
smallLandCircle.Parent = smallCanvas

local smallLightCircle = Instance.new("Frame")
smallLightCircle.Name = "LightCircle"
smallLightCircle.AnchorPoint = Vector2.new(0.5, 0.5)
smallLightCircle.BackgroundColor3 = EMBER_COLOR
smallLightCircle.BackgroundTransparency = 0.75
smallLightCircle.BorderSizePixel = 0
smallLightCircle.ZIndex = 2
makeRoundCorner(smallLightCircle)
makeStroke(smallLightCircle, EMBER_COLOR, 1)
smallLightCircle.Parent = smallCanvas

local smallBeaconDot = createDot(smallCanvas, "Beacon", 9, EMBER_COLOR, 4)
local smallPlayerArrow = createArrowMarker(smallCanvas, 6)

local smallTapButton = Instance.new("TextButton")
smallTapButton.Name = "OpenLargeMapButton"
smallTapButton.Size = UDim2.fromScale(1, 1)
smallTapButton.BackgroundTransparency = 1
smallTapButton.Text = ""
smallTapButton.AutoButtonColor = false
smallTapButton.ZIndex = 10
smallTapButton.Parent = smallMapFrame

-- Large Map
local largeMapFrame = Instance.new("Frame")
largeMapFrame.Name = "LargeMap"
largeMapFrame.Size = UDim2.fromOffset(LARGE_MAP_SIZE, LARGE_MAP_SIZE)
largeMapFrame.Position = UDim2.fromScale(0.5, 0.5)
largeMapFrame.AnchorPoint = Vector2.new(0.5, 0.5)
largeMapFrame.BackgroundTransparency = 1
largeMapFrame.Visible = false
largeMapFrame.Parent = screenGui

local largeUIScale = Instance.new("UIScale")
largeUIScale.Parent = largeMapFrame

local largeBorderFrame = Instance.new("Frame")
largeBorderFrame.Name = "MapRing"
largeBorderFrame.Size = UDim2.fromScale(1, 1)
largeBorderFrame.BackgroundColor3 = GLOOM_COLOR
largeBorderFrame.BorderSizePixel = 0
largeBorderFrame.ZIndex = 1
makeRoundCorner(largeBorderFrame)
makeStroke(largeBorderFrame, BORDER_COLOR, 3)
largeBorderFrame.Parent = largeMapFrame

local largeCanvas = Instance.new("CanvasGroup")
largeCanvas.Name = "MapCanvas"
largeCanvas.Size = UDim2.fromScale(1, 1)
largeCanvas.BackgroundColor3 = GLOOM_COLOR
largeCanvas.BorderSizePixel = 0
largeCanvas.ZIndex = 2
makeRoundCorner(largeCanvas)
largeCanvas.Parent = largeMapFrame

local largeLandCircle = Instance.new("Frame")
largeLandCircle.Name = "OpenLand"
largeLandCircle.AnchorPoint = Vector2.new(0.5, 0.5)
largeLandCircle.Position = UDim2.fromScale(0.5, 0.5)
largeLandCircle.BackgroundColor3 = LAND_COLOR
largeLandCircle.BorderSizePixel = 0
largeLandCircle.ZIndex = 1
makeRoundCorner(largeLandCircle)
makeStroke(largeLandCircle, BORDER_COLOR, 1.5)
largeLandCircle.Parent = largeCanvas

local largeLightCircle = Instance.new("Frame")
largeLightCircle.Name = "LightCircle"
largeLightCircle.AnchorPoint = Vector2.new(0.5, 0.5)
largeLightCircle.Position = UDim2.fromScale(0.5, 0.5)
largeLightCircle.BackgroundColor3 = EMBER_COLOR
largeLightCircle.BackgroundTransparency = 0.75
largeLightCircle.BorderSizePixel = 0
largeLightCircle.ZIndex = 2
makeRoundCorner(largeLightCircle)
makeStroke(largeLightCircle, EMBER_COLOR, 1)
largeLightCircle.Parent = largeCanvas

local largeBeaconDot = createDot(largeCanvas, "Beacon", 10, EMBER_COLOR, 4)
largeBeaconDot.Position = UDim2.fromScale(0.5, 0.5)

local largeTitleBanner = Instance.new("Frame")
largeTitleBanner.Name = "TitleBanner"
largeTitleBanner.Size = UDim2.fromOffset(92, 26)
largeTitleBanner.Position = UDim2.new(0.5, 0, 0, 2)
largeTitleBanner.AnchorPoint = Vector2.new(0.5, 0.5)
largeTitleBanner.BackgroundColor3 = GLOOM_COLOR
largeTitleBanner.BorderSizePixel = 0
largeTitleBanner.ZIndex = 8
makeRoundCorner(largeTitleBanner)
makeStroke(largeTitleBanner, BORDER_COLOR, 2)
largeTitleBanner.Parent = largeMapFrame

local largeTitleLabel = createLabel(largeTitleBanner, "MAP", Enum.Font.Fondamento, 18, TEXT_COLOR, 9)
largeTitleLabel.AnchorPoint = Vector2.new(0.5, 0.5)
largeTitleLabel.Position = UDim2.fromScale(0.5, 0.5)

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Size = UDim2.fromOffset(32, 32)
closeButton.Position = UDim2.new(1, -12, 0, 12)
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.BackgroundColor3 = GLOOM_COLOR
closeButton.BorderSizePixel = 0
closeButton.Font = Enum.Font.Fondamento
closeButton.TextSize = 18
closeButton.TextColor3 = TEXT_COLOR
closeButton.Text = "X"
closeButton.ZIndex = 10
makeRoundCorner(closeButton)
makeStroke(closeButton, BORDER_COLOR, 2)
closeButton.Parent = largeMapFrame

-- The regions in their colours: rows of squares, and equal neighbours are one bar
local CELL_PX = 12
for row = 0, math.ceil(LARGE_MAP_SIZE / CELL_PX) - 1 do
	local from, id = 0, nil
	for column = 0, math.ceil(LARGE_MAP_SIZE / CELL_PX) do
		local x = ((column + 0.5) * CELL_PX - LARGE_MAP_RADIUS_PX) / LARGE_PX_PER_STUD
		local z = ((row + 0.5) * CELL_PX - LARGE_MAP_RADIUS_PX) / LARGE_PX_PER_STUD
		local here = if column * CELL_PX < LARGE_MAP_SIZE then Land.regionAt(x, z) else nil
		if here ~= id then
			if id then
				local bar = Instance.new("Frame")
				bar.Name = "Region"
				bar.Position = UDim2.fromOffset(from * CELL_PX, row * CELL_PX)
				bar.Size = UDim2.fromOffset((column - from) * CELL_PX, CELL_PX)
				bar.BackgroundColor3 = Land.Regions[id].Color
				bar.BackgroundTransparency = 0.62
				bar.BorderSizePixel = 0
				bar.ZIndex = 1
				bar.Parent = largeCanvas
			end
			from, id = column, here
		end
	end
end
for _, region in Land.Regions do
	if region.Label then
		local label = createLabel(largeCanvas, region.Name, Enum.Font.Fondamento, 18, region.Color:Lerp(Color3.new(1, 1, 1), 0.55), 3)
		label.TextStrokeColor3 = GLOOM_COLOR
		label.TextStrokeTransparency = 0.3
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.new(0.5, region.Label.X * LARGE_PX_PER_STUD, 0.5, region.Label.Y * LARGE_PX_PER_STUD)
	end
end

-- Static landmark marker pools (created once)
type LandmarkMarker = {
	data: { name: string, x: number, z: number, distFromOrigin: number },
	smallDot: Frame,
	largeDot: Frame,
	largeName: TextLabel,
}

local landmarkMarkers: { LandmarkMarker } = {}
for _, landmark in LANDMARKS do
	local smallDot = createDot(smallCanvas, "Landmark_" .. landmark.name, 6, TEXT_COLOR, 3)

	local largeDot = createDot(largeCanvas, "Landmark_" .. landmark.name, 8, TEXT_COLOR, 3)
	local px = landmark.x * LARGE_PX_PER_STUD
	local pz = landmark.z * LARGE_PX_PER_STUD
	largeDot.Position = UDim2.new(0.5, px, 0.5, pz)

	-- An oathstone needs no name: it is a small dot that turns blue once it is awake
	local largeName = createLabel(largeDot, landmark.stone and "" or landmark.name, Enum.Font.GothamMedium, 11, TEXT_COLOR, 4)
	largeName.AnchorPoint = Vector2.new(0.5, 0)
	largeName.Position = UDim2.new(0.5, 0, 1, 2)

	table.insert(landmarkMarkers, {
		data = landmark,
		smallDot = smallDot,
		largeDot = largeDot,
		largeName = largeName,
	})
end

-- Child marker pool (created once, below teammates and own arrow)
type ChildMarker = {
	statusAttr: string,
	xAttr: string,
	zAttr: string,
	smallDot: Frame,
	smallStroke: UIStroke,
	largeDot: Frame,
	largeName: TextLabel,
	largeStatus: TextLabel,
}

-- What this run looks for next (Crown.luau)
local goalSmall, goalSmallStroke = createChildDot(smallCanvas, "Goal", 8, GOAL_COLOR, 5)
local goalLarge = createChildDot(largeCanvas, "Goal", 10, GOAL_COLOR, 5)
goalSmall.Rotation, goalLarge.Rotation = 45, 45
goalSmall:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 0)
goalLarge:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 0)

local childMarkers: { ChildMarker } = {}
for index, childInfo in Config.Children do
	local smallDot, smallStroke = createChildDot(smallCanvas, "Child_" .. index, 8, childInfo.Color, 4)
	local largeDot = createChildDot(largeCanvas, "Child_" .. index, 9, childInfo.Color, 4)

	local largeName = createLabel(largeDot, childInfo.Name, Enum.Font.GothamMedium, 11, TEXT_COLOR, 4)
	largeName.AnchorPoint = Vector2.new(0.5, 0)
	largeName.Position = UDim2.new(0.5, 0, 1, 2)

	local largeStatus = createLabel(largeDot, "", Enum.Font.GothamMedium, 10, TEXT_COLOR, 4)
	largeStatus.AnchorPoint = Vector2.new(0.5, 0)
	largeStatus.Position = UDim2.new(0.5, 0, 1, 14)

	table.insert(childMarkers, {
		statusAttr = "Child" .. index,
		xAttr = "Child" .. index .. "X",
		zAttr = "Child" .. index .. "Z",
		smallDot = smallDot,
		smallStroke = smallStroke,
		largeDot = largeDot,
		largeName = largeName,
		largeStatus = largeStatus,
	})
end

-- Player marker pool (created on PlayerAdded, removed on PlayerRemoving)
type PlayerMarker = {
	smallDot: Frame?,
	smallLabel: TextLabel?,
	largeDot: Frame?,
	largeArrow: Frame?,
	largeLabel: TextLabel,
}

local playerMarkers: { [Player]: PlayerMarker } = {}

local function addPlayerMarker(player: Player)
	if playerMarkers[player] then
		return
	end

	local isSelf = (player == localPlayer)
	local smallDot: Frame? = nil
	local smallLabel: TextLabel? = nil
	if not isSelf then
		local sDot = createDot(smallCanvas, "Player_" .. player.Name, 8, TEXT_COLOR, 5)
		local sLabel = createLabel(sDot, player.Name, Enum.Font.GothamMedium, 10, TEXT_COLOR, 6)
		sDot.Visible = false
		smallDot = sDot
		smallLabel = sLabel
	end

	local largeDot: Frame? = nil
	local largeArrow: Frame? = nil
	local largeLabel: TextLabel
	if isSelf then
		local arrow = createArrowMarker(largeCanvas, 6)
		arrow.Visible = false
		largeArrow = arrow
		largeLabel = createLabel(arrow, "", Enum.Font.GothamMedium, 11, OWN_MARKER_COLOR, 7)
	else
		local lDot = createDot(largeCanvas, "Player_" .. player.Name, 8, TEXT_COLOR, 5)
		lDot.Visible = false
		largeDot = lDot
		largeLabel = createLabel(lDot, player.Name, Enum.Font.GothamMedium, 11, TEXT_COLOR, 6)
	end
	largeLabel.AnchorPoint = Vector2.new(0.5, 1)
	largeLabel.Position = UDim2.new(0.5, 0, 0, -2)

	playerMarkers[player] = {
		smallDot = smallDot,
		smallLabel = smallLabel,
		largeDot = largeDot,
		largeArrow = largeArrow,
		largeLabel = largeLabel,
	}
end

local function removePlayerMarker(player: Player)
	local marker = playerMarkers[player]
	if not marker then
		return
	end
	if marker.smallDot then
		marker.smallDot:Destroy()
	end
	if marker.largeDot then
		marker.largeDot:Destroy()
	end
	if marker.largeArrow then
		marker.largeArrow:Destroy()
	end
	playerMarkers[player] = nil
end

for _, player in Players:GetPlayers() do
	addPlayerMarker(player)
end
Players.PlayerAdded:Connect(addPlayerMarker)
Players.PlayerRemoving:Connect(removePlayerMarker)

-- InputContext (M key) under the script
local inputContext = Instance.new("InputContext")
inputContext.Name = "MapInputContext"
inputContext.Enabled = false
inputContext.Parent = script

local toggleAction = Instance.new("InputAction")
toggleAction.Name = "ToggleMap"
toggleAction.Type = Enum.InputActionType.Bool
toggleAction.Parent = inputContext

local toggleBinding = Instance.new("InputBinding")
toggleBinding.Name = "ToggleMapKey"
toggleBinding.KeyCode = Enum.KeyCode.M
toggleBinding.Parent = toggleAction

-- Helpers
local function getNumberAttribute(instance: Instance, name: string, fallback: number): number
	local value = instance:GetAttribute(name)
	if typeof(value) == "number" then
		return value
	end
	return fallback
end

local function getCharacterRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	if character.PrimaryPart then
		return character.PrimaryPart
	end
	return nil
end

local function getLookAngleDegrees(root: BasePart, previousAngle: number): number
	local look = root.CFrame.LookVector
	if look.X * look.X + look.Z * look.Z > 1e-6 then
		return math.deg(math.atan2(look.X, -look.Z))
	end
	return previousAngle
end

local function updateScale()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	if viewport.X <= 0 or viewport.Y <= 0 then
		return
	end
	local scale = math.clamp(math.min(viewport.X / 880, viewport.Y / 520), 0.5, 1)
	smallUIScale.Scale = scale
	largeUIScale.Scale = scale
	largeMapFrame.Position = UDim2.fromScale(0.5, 0.5)
	if viewport.Y < 500 then
		-- A phone: as large as the screen allows, also behind the Roblox top bar, and a close button for a finger
		largeMapFrame.Position = UDim2.new(0.5, 0, 0.5, 5 - (viewport.Y - screenGui.AbsoluteSize.Y) / 2)
		largeUIScale.Scale = (viewport.Y - 24) / LARGE_MAP_SIZE
	end
	-- On a phone the HUD has a button for the large one, and in the house there is nothing to see
	smallMapFrame.Visible = not Screen.phone(screenGui) and not localPlayer:GetAttribute("Inside") and not localPlayer:GetAttribute("Below")
	local closeSize = viewport.Y < 500 and 46 / largeUIScale.Scale or 32
	closeButton.Size = UDim2.fromOffset(closeSize, closeSize)
end

local viewportConn: RBXScriptConnection? = nil
local function hookCamera()
	if viewportConn then
		viewportConn:Disconnect()
		viewportConn = nil
	end
	local camera = Workspace.CurrentCamera
	if camera then
		viewportConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
	updateScale()
end

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCamera)
screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
hookCamera()

-- State & update loop
local isBuilt = false
local largeOpen = false
local lastCenterX = 0
local lastCenterZ = 0
local lastPlayerAngle = 0
local elapsed = 0

local function positionSmallTeammateLabel(label: TextLabel, px: number, py: number)
	local anchorX = 0.5
	if px > 28 then
		anchorX = 1
	elseif px < -28 then
		anchorX = 0
	end
	if py < -34 then
		label.AnchorPoint = Vector2.new(anchorX, 0)
		label.Position = UDim2.new(0.5, 0, 1, 2)
	else
		label.AnchorPoint = Vector2.new(anchorX, 1)
		label.Position = UDim2.new(0.5, 0, 0, -2)
	end
end

local function updateMap()
	if not isBuilt then
		return
	end

	local worldRadius = Config.Beacon.Levels[#Config.Beacon.Levels].WorldRadius -- all of the land, up to the wall
	local safeRadius = math.max(0, getNumberAttribute(runState, "SafeRadius", 0))
	local lightOn = safeRadius > 0

	local localRoot = getCharacterRoot(localPlayer)
	if localRoot then
		local pos = localRoot.Position
		lastCenterX = pos.X
		lastCenterZ = pos.Z
		lastPlayerAngle = getLookAngleDegrees(localRoot, lastPlayerAngle)
		smallPlayerArrow.Visible = true
		smallPlayerArrow.Rotation = lastPlayerAngle
	else
		smallPlayerArrow.Visible = false
	end

	-- Small map: Beacon, open land, light circle (origin = 0, 0)
	local beaconOffsetX = -lastCenterX
	local beaconOffsetZ = -lastCenterZ
	local beaconPxX = beaconOffsetX * SMALL_PX_PER_STUD
	local beaconPxZ = beaconOffsetZ * SMALL_PX_PER_STUD

	if worldRadius > 0 then
		local landDiameter = 2 * worldRadius * SMALL_PX_PER_STUD
		smallLandCircle.Size = UDim2.fromOffset(landDiameter, landDiameter)
		smallLandCircle.Position = UDim2.new(0.5, beaconPxX, 0.5, beaconPxZ)
		smallLandCircle.Visible = true
	else
		smallLandCircle.Visible = false
	end

	if lightOn then
		local lightDiameter = 2 * safeRadius * SMALL_PX_PER_STUD
		smallLightCircle.Size = UDim2.fromOffset(lightDiameter, lightDiameter)
		smallLightCircle.Position = UDim2.new(0.5, beaconPxX, 0.5, beaconPxZ)
		smallLightCircle.Visible = true
	else
		smallLightCircle.Visible = false
	end

	local beaconDist = math.sqrt(beaconOffsetX * beaconOffsetX + beaconOffsetZ * beaconOffsetZ)
	if beaconDist > SMALL_RANGE_STUDS and beaconDist > 0 then
		local scale = SMALL_EDGE_CLAMP_PX / beaconDist
		smallBeaconDot.Position = UDim2.new(0.5, beaconOffsetX * scale, 0.5, beaconOffsetZ * scale)
	else
		smallBeaconDot.Position = UDim2.new(0.5, beaconPxX, 0.5, beaconPxZ)
	end

	-- Landmarks (small + large when open)
	for _, entry in landmarkMarkers do
		local lm = entry.data
		if lm.stone then
			local color = runState:GetAttribute(lm.stone) and STONE_COLOR or DIM_COLOR
			entry.smallDot.BackgroundColor3 = color
			entry.largeDot.BackgroundColor3 = color
		end
		local insideWorld = lm.distFromOrigin < worldRadius
		if insideWorld then
			local dx = lm.x - lastCenterX
			local dz = lm.z - lastCenterZ
			local dist = math.sqrt(dx * dx + dz * dz)
			local inSmallRange = dist <= SMALL_RANGE_STUDS
			entry.smallDot.Visible = inSmallRange
			if inSmallRange then
				entry.smallDot.Position = UDim2.new(0.5, dx * SMALL_PX_PER_STUD, 0.5, dz * SMALL_PX_PER_STUD)
			end
		else
			entry.smallDot.Visible = false
		end

		if largeOpen then
			entry.largeDot.Visible = insideWorld
		end
	end

	-- What this run looks for. At the fire it needs no mark
	local goalX, goalZ = runState:GetAttribute("CrownX"), runState:GetAttribute("CrownZ")
	local hasGoal = typeof(goalX) == "number" and typeof(goalZ) == "number" and math.abs(goalX) + math.abs(goalZ) > 45
	goalSmall.Visible = hasGoal
	goalLarge.Visible = hasGoal
	if hasGoal then
		local dx, dz = goalX - lastCenterX, goalZ - lastCenterZ
		local dist = math.sqrt(dx * dx + dz * dz)
		local far = dist > SMALL_RANGE_STUDS
		local scale = if far then SMALL_EDGE_CLAMP_PX / dist else SMALL_PX_PER_STUD
		goalSmall.Position = UDim2.new(0.5, dx * scale, 0.5, dz * scale)
		goalSmall.Size = UDim2.fromOffset(if far then 6 else 8, if far then 6 else 8)
		goalSmallStroke.Transparency = if far then 0.4 else 0
		goalLarge.Position = UDim2.new(0.5, goalX * LARGE_PX_PER_STUD, 0.5, goalZ * LARGE_PX_PER_STUD)
	end

	-- Lost children (small + large when open)
	for _, marker in childMarkers do
		local status = runState:GetAttribute(marker.statusAttr)
		local statusText = if typeof(status) == "string" then CHILD_STATUS_TEXT[status] else nil
		local isCarried = (status == "Carried")
		local cx = runState:GetAttribute(marker.xAttr)
		local cz = runState:GetAttribute(marker.zAttr)

		if (statusText ~= nil or isCarried) and typeof(cx) == "number" and typeof(cz) == "number" then
			local dx = cx - lastCenterX
			local dz = cz - lastCenterZ
			local dist = math.sqrt(dx * dx + dz * dz)
			local outOfRange = dist > SMALL_RANGE_STUDS and dist > 0

			if outOfRange then
				local scale = SMALL_EDGE_CLAMP_PX / dist
				marker.smallDot.Position = UDim2.new(0.5, dx * scale, 0.5, dz * scale)
				marker.smallDot.Size = UDim2.fromOffset(5, 5)
				marker.smallDot.BackgroundTransparency = 0.5
				marker.smallStroke.Transparency = 0.5
			else
				marker.smallDot.Position = UDim2.new(0.5, dx * SMALL_PX_PER_STUD, 0.5, dz * SMALL_PX_PER_STUD)
				local dotSize = if isCarried then 5 else 8
				marker.smallDot.Size = UDim2.fromOffset(dotSize, dotSize)
				marker.smallDot.BackgroundTransparency = 0
				marker.smallStroke.Transparency = 0
			end
			marker.smallDot.Visible = true

			if largeOpen then
				marker.largeDot.Position = UDim2.new(0.5, cx * LARGE_PX_PER_STUD, 0.5, cz * LARGE_PX_PER_STUD)
				if isCarried then
					marker.largeDot.Size = UDim2.fromOffset(5, 5)
					marker.largeName.Visible = false
					marker.largeStatus.Visible = false
				else
					marker.largeDot.Size = UDim2.fromOffset(9, 9)
					marker.largeName.Visible = true
					marker.largeStatus.Text = statusText :: string
					marker.largeStatus.Visible = true
				end
				marker.largeDot.Visible = true
			end
		else
			marker.smallDot.Visible = false
			if largeOpen then
				marker.largeDot.Visible = false
			end
		end
	end

	-- Players (small teammates + large all players when open)
	for player, marker in playerMarkers do
		local root = getCharacterRoot(player)
		local status = player:GetAttribute("Status")
		local isDowned = (status == "Downed")
		local color = if isDowned then DANGER_COLOR else TEXT_COLOR

		if marker.smallDot and marker.smallLabel then
			local validSmallStatus = (status == "Alive" or status == "Downed")
			if root and validSmallStatus then
				local pos = root.Position
				local dx = pos.X - lastCenterX
				local dz = pos.Z - lastCenterZ
				local dist = math.sqrt(dx * dx + dz * dz)
				local px: number
				local pz: number
				if dist > SMALL_RANGE_STUDS and dist > 0 then
					local scale = SMALL_EDGE_CLAMP_PX / dist
					px = dx * scale
					pz = dz * scale
				else
					px = dx * SMALL_PX_PER_STUD
					pz = dz * SMALL_PX_PER_STUD
				end
				marker.smallDot.BackgroundColor3 = color
				marker.smallDot.Position = UDim2.new(0.5, px, 0.5, pz)
				positionSmallTeammateLabel(marker.smallLabel, px, pz)
				marker.smallDot.Visible = true
			else
				marker.smallDot.Visible = false
			end
		end

		if largeOpen then
			if root then
				local pos = root.Position
				local lpx = pos.X * LARGE_PX_PER_STUD
				local lpz = pos.Z * LARGE_PX_PER_STUD
				if marker.largeArrow then
					marker.largeArrow.Position = UDim2.new(0.5, lpx, 0.5, lpz)
					marker.largeArrow.Rotation = getLookAngleDegrees(root, marker.largeArrow.Rotation)
					marker.largeArrow.Visible = true
				elseif marker.largeDot then
					marker.largeDot.BackgroundColor3 = color
					marker.largeDot.Position = UDim2.new(0.5, lpx, 0.5, lpz)
					marker.largeDot.Visible = true
				end
			else
				if marker.largeArrow then
					marker.largeArrow.Visible = false
				elseif marker.largeDot then
					marker.largeDot.Visible = false
				end
			end
		end
	end

	-- Large map circles
	if largeOpen then
		if worldRadius > 0 then
			local largeLandDiameter = 2 * worldRadius * LARGE_PX_PER_STUD
			largeLandCircle.Size = UDim2.fromOffset(largeLandDiameter, largeLandDiameter)
			largeLandCircle.Visible = true
		else
			largeLandCircle.Visible = false
		end

		if lightOn then
			local largeLightDiameter = 2 * safeRadius * LARGE_PX_PER_STUD
			largeLightCircle.Size = UDim2.fromOffset(largeLightDiameter, largeLightDiameter)
			largeLightCircle.Visible = true
		else
			largeLightCircle.Visible = false
		end
	end
end

local function setLargeMapOpen(open: boolean)
	if not isBuilt then
		open = false
	end
	largeOpen = open
	largeMapFrame.Visible = open
	if open then
		elapsed = 0
		updateMap()
	end
end

local function refreshBuiltState()
	local builtAttr = runState:GetAttribute("Built_Map")
	local built = (typeof(builtAttr) == "number" and builtAttr >= 1)
	isBuilt = built
	screenGui.Enabled = built
	inputContext.Enabled = built
	if not built then
		largeOpen = false
		largeMapFrame.Visible = false
	else
		elapsed = 0
		updateMap()
	end
end

smallTapButton.Activated:Connect(function()
	setLargeMapOpen(not largeOpen)
end)

closeButton.Activated:Connect(function()
	setLargeMapOpen(false)
end)

localPlayer:GetAttributeChangedSignal("Inside"):Connect(updateScale)
localPlayer:GetAttributeChangedSignal("Below"):Connect(updateScale)
localPlayer:GetAttributeChangedSignal("MapToggle"):Connect(function()
	setLargeMapOpen(not largeOpen)
end)

toggleAction.Pressed:Connect(function()
	if isBuilt then
		setLargeMapOpen(not largeOpen)
	end
end)

runState:GetAttributeChangedSignal("Built_Map"):Connect(refreshBuiltState)
refreshBuiltState()

RunService.Heartbeat:Connect(function(dt: number)
	if not isBuilt then
		return
	end
	elapsed += dt
	if elapsed < UPDATE_INTERVAL then
		return
	end
	elapsed = 0
	updateMap()
end)
