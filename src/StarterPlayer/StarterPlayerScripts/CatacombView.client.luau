-- CatacombView.client.luau
-- Draws catacomb UI cards, boss bar, collapse effects, and combat telegraphs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Land = require(ReplicatedStorage:WaitForChild("Land"))
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local localPlayer = Players.LocalPlayer

local playerGui = localPlayer:WaitForChild("PlayerGui", 15)
if not playerGui then
	return
end

-- Style palette and typography
local COLOR_PANEL = Color3.fromRGB(16, 14, 18)
local COLOR_RED_CARD = Color3.fromRGB(68, 18, 18)
local COLOR_STROKE = Color3.fromRGB(92, 74, 50)
local COLOR_TEXT = Color3.fromRGB(232, 220, 196)
local COLOR_DIM = Color3.fromRGB(148, 138, 122)
local COLOR_BOSS_RED = Color3.fromRGB(200, 52, 44)
local COLOR_WARD_BRONZE = Color3.fromRGB(196, 140, 70)
local COLOR_EMBER = Color3.fromRGB(240, 142, 52)
local COLOR_TRACK = Color3.fromRGB(28, 24, 30)

local FONT_HEADING = Font.fromEnum(Enum.Font.Fondamento)
local FONT_BODY = Font.fromEnum(Enum.Font.Montserrat)

local FLOOR_LIFT = 0.12
local RING_SEGMENTS = 24
local ROOM_FADE_DELAY = 4
local ROOM_FADE_TIME = 0.5
local COLLAPSE_QUAKE_INTERVAL = 3

-- State tracked from attributes and bosses
local runState = ReplicatedStorage:FindFirstChild("RunState")
local enemiesFolder = Workspace:FindFirstChild("Enemies")
local currentBoss: Model? = nil
local bossConnections: { RBXScriptConnection } = {}

local lastRoomKey = ""
local lastRoomChange = os.clock()
local roomFadeAlpha = 0

local displayedLife = 1
local wasCollapsing = false
local nextCollapseQuake = 0

-- Active visual effects updated in PreRender
local activeEffects: { { update: (number, number) -> boolean, cleanup: () -> () } } = {}
local activeQuakes: { { strength: number, duration: number, elapsed: number, seed: number } } = {}
local wasShaking = false
local lastShakeHumanoid: Humanoid? = nil

-- Folder for temporary 3D effect parts
local fxFolder: Folder? = nil

local function getFxFolder(): Folder
	if fxFolder and fxFolder.Parent == Workspace then
		return fxFolder
	end
	local existing = Workspace:FindFirstChild("CryptView")
	if existing and existing:IsA("Folder") then
		fxFolder = existing
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "CryptView"
	folder.Parent = Workspace
	fxFolder = folder
	return folder
end

local function makeFxPart(className: string, material: Enum.Material?): BasePart
	local part = Instance.new(className) :: BasePart
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if material then
		part.Material = material
	end
	return part
end

-- Build ScreenGui and top-middle cards (fits 666x374 without touching middle/lower half)
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CatacombView"
screenGui.ResetOnSpawn = false
screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
screenGui.DisplayOrder = 6
screenGui.IgnoreGuiInset = false
screenGui.Parent = playerGui

local function createCard(name: string, bgColor: Color3, strokeColor: Color3): (Frame, UIStroke)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, 40)
	frame.BackgroundColor3 = bgColor
	frame.BackgroundTransparency = 0.2
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = strokeColor
	stroke.Thickness = 1
	stroke.Transparency = 0
	stroke.Parent = frame

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.Parent = frame

	return frame, stroke
end

local function createLabel(parent: Instance, font: Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = parent
	return label
end

-- 1. Room card
local roomCard, roomStroke = createCard("RoomCard", COLOR_PANEL, COLOR_STROKE)
roomCard.Size = UDim2.fromOffset(260, 56)

local roomTitle = createLabel(roomCard, FONT_HEADING, 20, COLOR_TEXT)
roomTitle.Size = UDim2.new(1, 0, 0, 24)
roomTitle.Position = UDim2.fromOffset(0, 0)

local roomSubtitle = createLabel(roomCard, FONT_BODY, 13, COLOR_DIM)
roomSubtitle.Size = UDim2.new(1, 0, 0, 18)
roomSubtitle.Position = UDim2.fromOffset(0, 22)

-- 2. Boss bar card
local bossCard = createCard("BossCard", COLOR_PANEL, COLOR_STROKE)
bossCard.Size = UDim2.fromOffset(344, 72)

local bossTitle = createLabel(bossCard, FONT_HEADING, 20, COLOR_TEXT)
bossTitle.Size = UDim2.new(1, 0, 0, 24)
bossTitle.Position = UDim2.fromOffset(0, 0)

local barTrack = Instance.new("Frame")
barTrack.Name = "BarTrack"
barTrack.AnchorPoint = Vector2.new(0.5, 0)
barTrack.Position = UDim2.new(0.5, 0, 0, 27)
barTrack.Size = UDim2.fromOffset(320, 12)
barTrack.BackgroundColor3 = COLOR_TRACK
barTrack.BorderSizePixel = 0
barTrack.Parent = bossCard

local barTrackCorner = Instance.new("UICorner")
barTrackCorner.CornerRadius = UDim.new(0, 6)
barTrackCorner.Parent = barTrack

local barStroke = Instance.new("UIStroke")
barStroke.Color = COLOR_STROKE
barStroke.Thickness = 1.5
barStroke.Parent = barTrack

local barFill = Instance.new("Frame")
barFill.Name = "BarFill"
barFill.Size = UDim2.fromScale(1, 1)
barFill.BackgroundColor3 = COLOR_BOSS_RED
barFill.BorderSizePixel = 0
barFill.Parent = barTrack

local barFillCorner = Instance.new("UICorner")
barFillCorner.CornerRadius = UDim.new(0, 6)
barFillCorner.Parent = barFill

local bossSubtitle = createLabel(bossCard, FONT_BODY, 13, COLOR_DIM)
bossSubtitle.Size = UDim2.new(1, 0, 0, 18)
bossSubtitle.Position = UDim2.fromOffset(0, 41)

-- 3. Collapse card
local collapseCard = createCard("CollapseCard", COLOR_RED_CARD, COLOR_BOSS_RED)
collapseCard.Size = UDim2.fromOffset(300, 56)

local collapseTitle = createLabel(collapseCard, FONT_HEADING, 20, COLOR_TEXT)
collapseTitle.Size = UDim2.new(1, 0, 0, 24)
collapseTitle.Position = UDim2.fromOffset(0, 0)

local collapseSubtitle = createLabel(collapseCard, FONT_BODY, 13, COLOR_TEXT)
collapseSubtitle.Size = UDim2.new(1, 0, 0, 18)
collapseSubtitle.Position = UDim2.fromOffset(0, 22)
collapseSubtitle.Text = "Run back to the stairs"

-- Keep bars within 70% of screen width on narrow screens
local function updateCardSizes()
	local screenWidth = screenGui.AbsoluteSize.X
	if screenWidth <= 0 then
		return
	end
	local maxWidth = math.floor(screenWidth * 0.7)
	local barWidth = math.min(320, math.max(160, maxWidth - 24))
	barTrack.Size = UDim2.fromOffset(barWidth, 12)
	bossCard.Size = UDim2.fromOffset(math.min(barWidth + 24, maxWidth), 72)
	roomCard.Size = UDim2.fromOffset(math.min(260, maxWidth), 56)
	collapseCard.Size = UDim2.fromOffset(math.min(300, maxWidth), 56)
end

screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateCardSizes)
updateCardSizes()

-- Camera dust emitter for collapse state
local cameraDustPart: Part? = nil
local cameraDustEmitter: ParticleEmitter? = nil

local function setCameraDustActive(active: boolean, camPos: Vector3?)
	if not active then
		if cameraDustEmitter then
			cameraDustEmitter.Enabled = false
		end
		return
	end

	if not cameraDustPart or cameraDustPart.Parent ~= getFxFolder() then
		local part = makeFxPart("Part", nil) :: Part
		part.Name = "CollapseDust"
		part.Transparency = 1
		part.Size = Vector3.new(26, 2, 26)
		part.Parent = getFxFolder()

		local emitter = Instance.new("ParticleEmitter")
		emitter.Rate = 8
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.Speed = NumberRange.new(3, 6)
		emitter.Acceleration = Vector3.new(0, -4, 0)
		emitter.Lifetime = NumberRange.new(2.2, 3.2)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.08),
			NumberSequenceKeypoint.new(0.5, 0.18),
			NumberSequenceKeypoint.new(1, 0.05),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Color = ColorSequence.new(Color3.fromRGB(168, 156, 140))
		emitter.Parent = part

		cameraDustPart = part
		cameraDustEmitter = emitter
	end

	if cameraDustPart and camPos then
		cameraDustPart.CFrame = CFrame.new(camPos + Vector3.new(0, 8, 0))
	end
	if cameraDustEmitter then
		cameraDustEmitter.Enabled = true
	end
end

-- Boss discovery and attribute watching
local function clearBossWatch()
	for _, conn in bossConnections do
		conn:Disconnect()
	end
	table.clear(bossConnections)
	currentBoss = nil
end

-- An admin who watches a friend sees what the friend sees
local function seesBelow(): boolean
	local id = localPlayer:GetAttribute("Spectating")
	local seen = id and Players:GetPlayerByUserId(id) or localPlayer
	return seen:GetAttribute("Below") == true
end

-- The King's Hall counts as below too, but it does not fall in with the catacombs
local function inHall(): boolean
	local id = localPlayer:GetAttribute("Spectating")
	local seen = id and Players:GetPlayerByUserId(id) or localPlayer
	local root = seen.Character and seen.Character.PrimaryPart
	return root ~= nil and ((root.Position - Land.HallAt) * Vector3.new(1, 0, 1)).Magnitude < 150
end

local function refreshUiVisibility()
	local isBelow = seesBelow()
	if not isBelow then
		roomCard.Visible = false
		bossCard.Visible = false
		collapseCard.Visible = false
		return
	end

	local cryptState = runState and runState:GetAttribute("CryptState")
	local hall = inHall()
	local isCollapse = cryptState == "Collapse" and not hall
	local hasBoss = currentBoss ~= nil and currentBoss.Parent ~= nil

	collapseCard.Visible = isCollapse
	bossCard.Visible = (not isCollapse) and hasBoss

	if isCollapse or hasBoss or hall then
		roomCard.Visible = false
		return
	end

	local roomName = runState and runState:GetAttribute("CryptRoom")
	if typeof(roomName) == "string" and roomName ~= "" then
		local rawLeft = runState and runState:GetAttribute("CryptLeft")
		local leftCount = if typeof(rawLeft) == "number" then math.max(0, math.floor(rawLeft)) else 0
		local stateStr = if typeof(cryptState) == "string" then cryptState else ""
		local key = roomName .. "|" .. tostring(leftCount) .. "|" .. stateStr

		if key ~= lastRoomKey then
			lastRoomKey = key
			lastRoomChange = os.clock()
			roomFadeAlpha = 0
		end

		roomTitle.Text = roomName
		if leftCount > 0 then
			local noun = if leftCount == 1 then "creature" else "creatures"
			roomSubtitle.Text = string.format("%d %s left", leftCount, noun)
		else
			roomSubtitle.Text = "The way is open"
		end
		roomCard.Visible = true
	else
		roomCard.Visible = false
	end
end

local function updateBossContent()
	if not currentBoss then
		return
	end
	local bossName = currentBoss:GetAttribute("BossName")
	bossTitle.Text = if typeof(bossName) == "string" and bossName ~= "" then bossName else currentBoss.Name

	local ward = currentBoss:GetAttribute("Ward") == true
	local line = currentBoss:GetAttribute("BossLine") -- the King in his hall
	if line then
		barFill.BackgroundColor3 = COLOR_BOSS_RED
		bossSubtitle.Text = line
		bossSubtitle.TextColor3 = COLOR_EMBER
	elseif ward then
		barFill.BackgroundColor3 = COLOR_WARD_BRONZE
		bossSubtitle.Text = "Light the braziers to break his ward"
		bossSubtitle.TextColor3 = COLOR_DIM
	else
		barFill.BackgroundColor3 = COLOR_BOSS_RED
		bossSubtitle.Text = "The ward is broken. Strike!"
		bossSubtitle.TextColor3 = COLOR_EMBER
	end
end

local scanForBoss: () -> ()

local function bindBoss(model: Model)
	if currentBoss == model then
		return
	end
	clearBossWatch()
	currentBoss = model

	local lifeAttr = model:GetAttribute("Life")
	displayedLife = if typeof(lifeAttr) == "number" then math.clamp(lifeAttr, 0, 1) else 1
	barFill.Size = UDim2.fromScale(displayedLife, 1)

	table.insert(bossConnections, model.AttributeChanged:Connect(function(attrName: string)
		if attrName == "Boss" and model:GetAttribute("Boss") ~= true then
			clearBossWatch()
			scanForBoss()
			refreshUiVisibility()
			return
		end
		updateBossContent()
	end))

	table.insert(bossConnections, model.AncestryChanged:Connect(function()
		if not enemiesFolder or not model:IsDescendantOf(enemiesFolder) then
			clearBossWatch()
			scanForBoss()
			refreshUiVisibility()
		end
	end))

	updateBossContent()
	refreshUiVisibility()
end

scanForBoss = function()
	if not enemiesFolder then
		return
	end
	for _, desc in enemiesFolder:GetDescendants() do
		if desc:IsA("Model") and desc:GetAttribute("Boss") == true then
			bindBoss(desc)
			return
		end
	end
end

local function watchEnemies(folder: Instance)
	enemiesFolder = folder
	folder.DescendantAdded:Connect(function(desc: Instance)
		if desc:IsA("Model") then
			if desc:GetAttribute("Boss") == true then
				bindBoss(desc)
			else
				desc:GetAttributeChangedSignal("Boss"):Connect(function()
					if desc:GetAttribute("Boss") == true and desc:IsDescendantOf(folder) then
						bindBoss(desc)
					end
				end)
			end
		end
	end)
	scanForBoss()
end

if enemiesFolder then
	watchEnemies(enemiesFolder)
else
	Workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == "Enemies" and not enemiesFolder then
			watchEnemies(child)
		end
	end)
end

local function watchRunState(obj: Instance)
	runState = obj
	obj.AttributeChanged:Connect(function()
		refreshUiVisibility()
	end)
	refreshUiVisibility()
end

if runState then
	watchRunState(runState)
else
	ReplicatedStorage.ChildAdded:Connect(function(child: Instance)
		if child.Name == "RunState" and not runState then
			watchRunState(child)
		end
	end)
end

localPlayer:GetAttributeChangedSignal("Below"):Connect(function()
	lastRoomChange = os.clock()
	roomFadeAlpha = 0
	refreshUiVisibility()
end)
localPlayer:GetAttributeChangedSignal("Spectating"):Connect(function()
	lastRoomChange = os.clock()
	roomFadeAlpha = 0
	refreshUiVisibility()
end)

refreshUiVisibility()

-- Shared helpers for 3D effects
local function addEffect(updateFn: (number, number) -> boolean, cleanupFn: () -> ())
	table.insert(activeEffects, {
		update = updateFn,
		cleanup = cleanupFn,
	})
end

local function spawnDustBurst(at: Vector3, count: number)
	local emitterPart = makeFxPart("Part", nil) :: Part
	emitterPart.Transparency = 1
	emitterPart.Size = Vector3.new(1, 0.2, 1)
	emitterPart.CFrame = CFrame.new(at + Vector3.new(0, 0.3, 0))
	emitterPart.Parent = getFxFolder()

	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Rate = 0
	emitter.Speed = NumberRange.new(8, 18)
	emitter.SpreadAngle = Vector2.new(75, 75)
	emitter.Lifetime = NumberRange.new(0.45, 0.85)
	emitter.Drag = 4
	emitter.Acceleration = Vector3.new(0, -12, 0)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1.4),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new(Color3.fromRGB(165, 155, 142))
	emitter.Parent = emitterPart
	emitter:Emit(count)

	local age = 0
	addEffect(function(dt: number): boolean
		age += dt
		return age < 1.1
	end, function()
		emitterPart:Destroy()
	end)
end

type PartRecord = { part: BasePart, baseTrans: number }

local function prepareModelParts(instance: Instance, tintColor: Color3?): { PartRecord }
	local records: { PartRecord } = {}
	local function handlePart(part: BasePart)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		if tintColor then
			part.Color = tintColor
		end
		table.insert(records, {
			part = part,
			baseTrans = part.Transparency,
		})
	end

	if instance:IsA("BasePart") then
		handlePart(instance)
	end
	for _, desc in instance:GetDescendants() do
		if desc:IsA("BasePart") then
			handlePart(desc)
		end
	end
	return records
end

local function computeFloorPlacement(instance: Instance, spot: Vector3): (CFrame, boolean)
	if instance:IsA("Model") then
		local pivot = instance:GetPivot()
		local boxCf, boxSize = instance:GetBoundingBox()
		local bottomCenter = Vector3.new(boxCf.Position.X, boxCf.Position.Y - boxSize.Y * 0.5, boxCf.Position.Z)
		local offset = pivot.Position - bottomCenter
		return CFrame.new(spot + offset) * pivot.Rotation, true
	elseif instance:IsA("BasePart") then
		local offset = Vector3.new(0, instance.Size.Y * 0.5, 0)
		return CFrame.new(spot + offset) * instance.CFrame.Rotation, false
	end
	return CFrame.new(spot), false
end

local function startQuake(strength: number, seconds: number)
	if strength <= 0 or seconds <= 0 then
		return
	end
	table.insert(activeQuakes, {
		strength = strength,
		duration = seconds,
		elapsed = 0,
		seed = math.random() * 100,
	})
end

-- Effect: Ring
local function playRing(data: { [string]: any })
	local at = data.At
	if typeof(at) ~= "Vector3" then
		return
	end
	local warnTime = math.max(0, tonumber(data.Warn) or 0)
	local speed = math.max(0.1, tonumber(data.Speed) or 20)
	local reach = math.max(3.1, tonumber(data.Reach) or 24)

	local folder = getFxFolder()
	local glowDisc = makeFxPart("Part", Enum.Material.Neon) :: Part
	glowDisc.Shape = Enum.PartType.Cylinder
	glowDisc.Color = Color3.fromRGB(255, 138, 36)
	glowDisc.Transparency = 0.35
	glowDisc.Size = Vector3.new(0.06, 0.4, 0.4)
	glowDisc.CFrame = CFrame.new(at.X, at.Y + FLOOR_LIFT, at.Z) * CFrame.Angles(0, 0, math.pi * 0.5)
	glowDisc.Parent = folder

	local segments: { Part } = {}
	local expandDuration = (reach - 3) / speed
	local fadeDuration = 0.15
	local elapsed = 0
	local spawnedRing = false

	local function spawnRingSegments()
		spawnedRing = true
		for i = 1, RING_SEGMENTS do
			local seg = makeFxPart("Part", Enum.Material.Neon) :: Part
			seg.Color = Color3.fromRGB(255, 128, 28)
			seg.Transparency = 0.15
			seg.Parent = folder
			segments[i] = seg
		end
	end

	local function positionRing(radius: number, trans: number)
		local dTheta = (math.pi * 2) / RING_SEGMENTS
		local segLen = 2 * (radius + 1) * math.tan(dTheta * 0.5)
		local yPos = at.Y + FLOOR_LIFT + 0.8
		for i = 1, RING_SEGMENTS do
			local seg = segments[i]
			if seg then
				local theta = (i - 1) * dTheta
				local pos = Vector3.new(at.X + math.cos(theta) * radius, yPos, at.Z + math.sin(theta) * radius)
				seg.Size = Vector3.new(segLen, 1.6, 2)
				seg.CFrame = CFrame.lookAt(pos, Vector3.new(at.X, yPos, at.Z))
				seg.Transparency = trans
			end
		end
	end

	addEffect(function(dt: number): boolean
		elapsed += dt
		if elapsed < warnTime then
			local alpha = if warnTime > 0 then elapsed / warnTime else 1
			local diam = 0.4 + (6 - 0.4) * alpha
			glowDisc.Size = Vector3.new(0.06, diam, diam)
			glowDisc.Transparency = 0.55 - 0.35 * alpha
			return true
		end

		if glowDisc.Parent then
			glowDisc:Destroy()
		end
		if not spawnedRing then
			spawnRingSegments()
		end

		local expandElapsed = elapsed - warnTime
		if expandElapsed < expandDuration then
			local radius = 3 + speed * expandElapsed
			positionRing(radius, 0.12)
			return true
		end

		local fadeElapsed = expandElapsed - expandDuration
		if fadeElapsed < fadeDuration then
			local trans = 0.12 + 0.88 * (fadeElapsed / fadeDuration)
			positionRing(reach, trans)
			return true
		end

		return false
	end, function()
		if glowDisc.Parent then
			glowDisc:Destroy()
		end
		for _, seg in segments do
			seg:Destroy()
		end
	end)
end

-- Effect: Arc (sector made of up to 10 right-triangle WedgeParts)
local function playArc(data: { [string]: any })
	local cf = data.CFrame
	if typeof(cf) ~= "CFrame" then
		return
	end
	local radius = tonumber(data.Radius) or 0
	local angleDeg = tonumber(data.Angle) or 0
	local warnTime = math.max(0, tonumber(data.Warn) or 0.6)
	if radius <= 0 or angleDeg <= 0 then
		return
	end
	angleDeg = math.clamp(angleDeg, 1, 360)

	local origin = Vector3.new(cf.Position.X, cf.Position.Y + FLOOR_LIFT, cf.Position.Z)
	local look = cf.LookVector
	local flatDir = Vector3.new(look.X, 0, look.Z)
	if flatDir.Magnitude < 1e-4 then
		flatDir = Vector3.new(0, 0, -1)
	else
		flatDir = flatDir.Unit
	end
	local baseCf = CFrame.lookAt(origin, origin + flatDir)

	local slices = math.clamp(math.ceil(angleDeg / 20), 1, 5)
	local totalRad = math.rad(angleDeg)
	local sliceRad = totalRad / slices
	local halfSlice = sliceRad * 0.5
	local segLen = radius * math.cos(halfSlice)
	local halfWidth = radius * math.sin(halfSlice)

	local folder = getFxFolder()
	local wedges: { WedgePart } = {}

	local rotRight = CFrame.fromMatrix(Vector3.new(halfWidth * 0.5, 0, -segLen * 0.5), Vector3.new(0, 1, 0), Vector3.new(1, 0, 0), Vector3.new(0, 0, -1))
	local rotLeft = CFrame.fromMatrix(Vector3.new(-halfWidth * 0.5, 0, -segLen * 0.5), Vector3.new(0, -1, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1))

	for i = 1, slices do
		local midAngle = -totalRad * 0.5 + (i - 0.5) * sliceRad
		local sliceCf = baseCf * CFrame.Angles(0, midAngle, 0)
		for _, localTransform in { rotRight, rotLeft } do
			local wedge = makeFxPart("WedgePart", Enum.Material.Neon) :: WedgePart
			wedge.Size = Vector3.new(0.06, halfWidth, segLen)
			wedge.CFrame = sliceCf * localTransform
			wedge.Color = Color3.fromRGB(220, 48, 42)
			wedge.Transparency = 0.72
			wedge.Parent = folder
			table.insert(wedges, wedge)
		end
	end

	local flashDuration = 0.16
	local elapsed = 0
	local colorStart = Color3.fromRGB(210, 44, 40)
	local colorEnd = Color3.fromRGB(255, 90, 74)
	local colorWhite = Color3.fromRGB(255, 255, 255)

	addEffect(function(dt: number): boolean
		elapsed += dt
		if elapsed < warnTime then
			local alpha = if warnTime > 0 then elapsed / warnTime else 1
			local color = colorStart:Lerp(colorEnd, alpha)
			local trans = 0.72 - 0.47 * alpha
			for _, wedge in wedges do
				wedge.Color = color
				wedge.Transparency = trans
			end
			return true
		end

		local flashElapsed = elapsed - warnTime
		if flashElapsed < flashDuration then
			local trans = 0.05 + 0.95 * (flashElapsed / flashDuration)
			for _, wedge in wedges do
				wedge.Color = colorWhite
				wedge.Transparency = trans
			end
			return true
		end
		return false
	end, function()
		for _, wedge in wedges do
			wedge:Destroy()
		end
	end)
end

-- Effect: Drop (filling circle + falling stone bell + dust burst)
local function playDrop(data: { [string]: any })
	local at = data.At
	if typeof(at) ~= "Vector3" then
		return
	end
	local radius = math.max(0.5, tonumber(data.Radius) or 4)
	local warnTime = math.max(0, tonumber(data.Warn) or 1)
	local folder = getFxFolder()

	local outerDisc = makeFxPart("Part", Enum.Material.Neon) :: Part
	outerDisc.Shape = Enum.PartType.Cylinder
	outerDisc.Color = Color3.fromRGB(200, 44, 38)
	outerDisc.Transparency = 0.65
	outerDisc.Size = Vector3.new(0.06, radius * 2, radius * 2)
	outerDisc.CFrame = CFrame.new(at.X, at.Y + FLOOR_LIFT, at.Z) * CFrame.Angles(0, 0, math.pi * 0.5)
	outerDisc.Parent = folder

	local innerDisc = makeFxPart("Part", Enum.Material.Neon) :: Part
	innerDisc.Shape = Enum.PartType.Cylinder
	innerDisc.Color = Color3.fromRGB(255, 68, 56)
	innerDisc.Transparency = 0.35
	innerDisc.Size = Vector3.new(0.06, 0.2, 0.2)
	innerDisc.CFrame = CFrame.new(at.X, at.Y + FLOOR_LIFT + 0.02, at.Z) * CFrame.Angles(0, 0, math.pi * 0.5)
	innerDisc.Parent = folder

	local modelsFolder = ReplicatedStorage:FindFirstChild("Models")
	local bellTemplate = modelsFolder and modelsFolder:FindFirstChild(if data.Rock then "Rock" else "Bell") -- when the roof comes down it is a stone
	local bellInstance: Instance? = nil
	local bellParts: { PartRecord } = {}
	local bellLandCf = CFrame.new(at)
	local bellIsModel = false

	if bellTemplate then
		local bell = bellTemplate:Clone()
		if bell:IsA("Model") then
			bell:ScaleTo(bell:GetScale() * 1.8)
		elseif bell:IsA("BasePart") then
			bell.Size = bell.Size * (if data.Rock then 1.2 else 1.8)
		end
		bellParts = prepareModelParts(bell, Color3.fromRGB(134, 132, 130))
		bellLandCf, bellIsModel = computeFloorPlacement(bell, at)
		bellInstance = bell
	end

	local fallDuration = math.min(0.45, warnTime)
	local fallStart = warnTime - fallDuration
	local fadeDuration = 0.6
	local elapsed = 0
	local impacted = false

	local function setBellHeight(heightOffset: number)
		if not bellInstance then
			return
		end
		local cf = bellLandCf + Vector3.new(0, heightOffset, 0)
		if bellIsModel then
			(bellInstance :: Model):PivotTo(cf)
		elseif bellInstance:IsA("BasePart") then
			bellInstance.CFrame = cf
		end
	end

	addEffect(function(dt: number): boolean
		elapsed += dt
		if elapsed < warnTime then
			local fillAlpha = if warnTime > 0 then elapsed / warnTime else 1
			local diam = 0.2 + (radius * 2 - 0.2) * fillAlpha
			innerDisc.Size = Vector3.new(0.06, diam, diam)

			if bellInstance and elapsed >= fallStart then
				if not bellInstance.Parent then
					bellInstance.Parent = folder
				end
				local fallAlpha = if fallDuration > 0 then (elapsed - fallStart) / fallDuration else 1
				local height = 22 * (1 - fallAlpha * fallAlpha)
				setBellHeight(height)
			end
			return true
		end

		if not impacted then
			impacted = true
			if outerDisc.Parent then
				outerDisc:Destroy()
			end
			if innerDisc.Parent then
				innerDisc:Destroy()
			end
			if bellInstance then
				if not bellInstance.Parent then
					bellInstance.Parent = folder
				end
				setBellHeight(0)
			end
			spawnDustBurst(at, 14)
		end

		local fadeElapsed = elapsed - warnTime
		if fadeElapsed < fadeDuration and bellInstance then
			local fadeAlpha = fadeElapsed / fadeDuration
			for _, rec in bellParts do
				rec.part.Transparency = rec.baseTrans + (1 - rec.baseTrans) * fadeAlpha
			end
			return true
		end
		return false
	end, function()
		if outerDisc.Parent then
			outerDisc:Destroy()
		end
		if innerDisc.Parent then
			innerDisc:Destroy()
		end
		if bellInstance then
			bellInstance:Destroy()
		end
	end)
end

-- Effect: Stones (falling rocks with dust, 3 s linger, then fade)
local function playStones(data: { [string]: any })
	local spots = data.Spots
	if typeof(spots) ~= "table" then
		return
	end
	local modelsFolder = ReplicatedStorage:FindFirstChild("Models")
	local rockTemplate = modelsFolder and modelsFolder:FindFirstChild("Rock")
	if not rockTemplate then
		return
	end

	local folder = getFxFolder()
	local fallTime = 0.32
	local lingerTime = 3
	local fadeTime = 0.5

	for _, spot in spots do
		if typeof(spot) == "Vector3" then
			local rock = rockTemplate:Clone()
			local rockParts = prepareModelParts(rock, nil)
			local landCf, isModel = computeFloorPlacement(rock, spot)
			rock.Parent = folder

			local function setRockHeight(heightOffset: number)
				local cf = landCf + Vector3.new(0, heightOffset, 0)
				if isModel then
					(rock :: Model):PivotTo(cf)
				elseif rock:IsA("BasePart") then
					rock.CFrame = cf
				end
			end

			setRockHeight(18)
			local elapsed = 0
			local impacted = false

			addEffect(function(dt: number): boolean
				elapsed += dt
				if elapsed < fallTime then
					local alpha = elapsed / fallTime
					setRockHeight(18 * (1 - alpha * alpha))
					return true
				end
				if not impacted then
					impacted = true
					setRockHeight(0)
					spawnDustBurst(spot, 10)
				end

				local afterImpact = elapsed - fallTime
				if afterImpact < lingerTime then
					return true
				end

				local fadeElapsed = afterImpact - lingerTime
				if fadeElapsed < fadeTime then
					local fadeAlpha = fadeElapsed / fadeTime
					for _, rec in rockParts do
						rec.part.Transparency = rec.baseTrans + (1 - rec.baseTrans) * fadeAlpha
					end
					return true
				end
				return false
			end, function()
				rock:Destroy()
			end)
		end
	end
end

local function onCryptFx(name: string, data: any)
	if typeof(name) ~= "string" then
		return
	end
	local payload = if typeof(data) == "table" then data else {}

	if name == "Ring" then
		playRing(payload)
	elseif name == "Arc" then
		playArc(payload)
	elseif name == "Drop" then
		playDrop(payload)
	elseif name == "Quake" then
		startQuake(tonumber(payload.Strength) or 0.2, tonumber(payload.Seconds) or 0.4)
	elseif name == "Stones" then
		playStones(payload)
	end
end

task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 30)
	local cryptFx = remotes and remotes:WaitForChild("CryptFx", 30)
	if cryptFx and cryptFx:IsA("RemoteEvent") then
		cryptFx.OnClientEvent:Connect(onCryptFx)
	end
end)

-- Single PreRender loop for all motion, shakes, fades, and timers
RunService.PreRender:Connect(function(dt: number)
	local now = os.clock()
	local isBelow = seesBelow()
	local cryptState = runState and runState:GetAttribute("CryptState")
	local isCollapsing = isBelow and cryptState == "Collapse" and not inHall()

	-- 1. Update Collapse countdown, local quake every 3 s, and camera dust
	if isCollapsing then
		local endsAtAttr = runState and runState:GetAttribute("CryptEndsAt")
		local endsAt = if typeof(endsAtAttr) == "number" then endsAtAttr else 0
		local remaining = 0
		if endsAt > 0 then
			remaining = math.max(0, math.floor(endsAt - Workspace:GetServerTimeNow()))
		end
		local mins = math.floor(remaining / 60)
		local secs = remaining % 60
		collapseTitle.Text = string.format("The roof comes down!  %d:%02d", mins, secs)

		if not wasCollapsing then
			wasCollapsing = true
			nextCollapseQuake = now
		end
		if now >= nextCollapseQuake then
			startQuake(0.15, 0.6)
			nextCollapseQuake = now + COLLAPSE_QUAKE_INTERVAL
		end

		local cam = Workspace.CurrentCamera
		setCameraDustActive(true, if cam then cam.CFrame.Position else nil)
	else
		if wasCollapsing then
			wasCollapsing = false
		end
		setCameraDustActive(false, nil)
	end

	-- 2. Room card fade to 40% opacity after 4 s without a change
	if roomCard.Visible then
		local idleTime = now - lastRoomChange
		local targetAlpha = if idleTime >= ROOM_FADE_DELAY then 1 else 0
		local step = math.min(1, dt / ROOM_FADE_TIME)
		if roomFadeAlpha < targetAlpha then
			roomFadeAlpha = math.min(targetAlpha, roomFadeAlpha + step)
		elseif roomFadeAlpha > targetAlpha then
			roomFadeAlpha = math.max(targetAlpha, roomFadeAlpha - step)
		end
		roomCard.BackgroundTransparency = 0.2 + 0.48 * roomFadeAlpha
		roomStroke.Transparency = 0.6 * roomFadeAlpha
		roomTitle.TextTransparency = 0.6 * roomFadeAlpha
		roomSubtitle.TextTransparency = 0.6 * roomFadeAlpha
	end

	-- 3. Smooth boss bar fill and Stage 2 frame pulse
	if bossCard.Visible and currentBoss then
		local rawLife = currentBoss:GetAttribute("Life")
		local targetLife = if typeof(rawLife) == "number" then math.clamp(rawLife, 0, 1) else 1
		local lerpAlpha = 1 - math.exp(-10 * dt)
		displayedLife = displayedLife + (targetLife - displayedLife) * lerpAlpha
		barFill.Size = UDim2.fromScale(displayedLife, 1)

		local stage = currentBoss:GetAttribute("Stage")
		if stage == 2 then
			local pulse = 0.5 + 0.5 * math.sin(now * 6)
			barStroke.Color = COLOR_STROKE:Lerp(COLOR_EMBER, pulse)
			barStroke.Thickness = 1.5 + pulse * 1.5
		else
			barStroke.Color = COLOR_STROKE
			barStroke.Thickness = 1.5
		end
	end

	-- 4. Update active 3D effects (iterate backwards for safe removal)
	for i = #activeEffects, 1, -1 do
		local fx = activeEffects[i]
		if not fx.update(dt, now) then
			fx.cleanup()
			table.remove(activeEffects, i)
		end
	end

	-- 5. Apply soft camera shake through Humanoid.CameraOffset
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if lastShakeHumanoid and lastShakeHumanoid ~= humanoid then
		if lastShakeHumanoid.Parent then
			lastShakeHumanoid.CameraOffset = Vector3.zero
		end
		lastShakeHumanoid = nil
		wasShaking = false
	end

	if #activeQuakes > 0 then
		local offsetX = 0
		local offsetY = 0
		for i = #activeQuakes, 1, -1 do
			local q = activeQuakes[i]
			q.elapsed += dt
			if q.elapsed >= q.duration then
				table.remove(activeQuakes, i)
			else
				local fade = 1 - (q.elapsed / q.duration)
				local phase = q.elapsed * 28 + q.seed
				offsetX += math.sin(phase) * q.strength * fade
				offsetY += math.cos(phase * 1.37) * q.strength * 0.7 * fade
			end
		end

		if humanoid then
			if #activeQuakes > 0 then
				humanoid.CameraOffset = Vector3.new(offsetX, offsetY, 0)
				lastShakeHumanoid = humanoid
				wasShaking = true
			elseif wasShaking then
				humanoid.CameraOffset = Vector3.zero
				wasShaking = false
			end
		end
	elseif wasShaking then
		if humanoid then
			humanoid.CameraOffset = Vector3.zero
		end
		wasShaking = false
	end
end)
