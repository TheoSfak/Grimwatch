-- Names over the buildings of the keep, and over what lies on the ground. Made by Antigravity.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Greek = require(ReplicatedStorage:WaitForChild("Greek"))

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local terrain = workspace.Terrain
local worldFolder = workspace:WaitForChild("World")
local builtFolder = workspace:WaitForChild("Built")
local groundItemsFolder = workspace:WaitForChild("GroundItems")

local COLOR_NAME = Color3.fromRGB(240, 230, 208)
local COLOR_SUBTITLE = Color3.fromRGB(200, 186, 160)
local COLOR_RARE = Color3.fromRGB(255, 214, 120)
local COLOR_STROKE = Color3.fromRGB(12, 10, 14)
local BASE_STROKE_ALPHA = 0.75 -- transparency 0.25

local GROUND_Y = 2
local BUILDING_FADE_IN_START = 46
local BUILDING_FADE_IN_END = 38
local BUILDING_FADE_OUT_START = 15
local BUILDING_FADE_OUT_END = 11
local BUILDING_SUBTITLE_DIST = 30
local MAX_VISIBLE_BUILDINGS = 3

local GROUND_TICK = 0.25
local GROUND_RANGE_SQ = 26 * 26
local GROUND_MAX_PARTS = 40
local GROUND_GROUP_DIST_SQ = 5 * 5
local GROUND_HEIGHT_OFFSET = 1.7
local GROUND_MAX_LABELS = 8
local LABEL_CHAR_WIDTH = 9
local LABEL_HEIGHT = 22
local LABEL_NUDGE_Y = 20
local LABEL_MAX_NUDGES = 4
local SMOOTH_SPEED = 14

-- Greek names are often longer
local function shownLength(text)
	if ReplicatedStorage:GetAttribute("Language") ~= "el" then
		return #text
	end
	local name, rest = string.match(text, "^(.-)( x%d+)$")
	return utf8.len(Greek.Texts[name or text] or text) + #(rest or "")
end

local WORLD_BUILDINGS = {
	Beacon = { Name = "The Fire", Subtitle = "Feed it to widen the light", Height = 17 },
	CraftTable = { Name = "Craft Table", Subtitle = "Make tools and build the keep", Height = 9 },
	Forge = { Name = "Smithy", Subtitle = "Melts ore into bars", Height = 15 },
	Stockpile = { Name = "Stockpile", Subtitle = "Shared by everyone", Height = 9 },
	Bell = { Name = "Keep Bell", Subtitle = "Calls the night early", Height = 11 },
}

local EXCLUDED_BUILT = {
	TorchStake = true,
	Palisade = true,
	StrongWall = true,
	Rampart = true,
	Gate = true,
	IronGate = true,
	Spikes = true,
	Trap = true,
	WebSnare = true,
	Snare = true,
	Brazier = true,
	EmberTrench = true,
	Home = true,
}

local guiContainer = Instance.new("Folder")
guiContainer.Name = "WorldNames"
guiContainer.Parent = playerGui

local function buildRecipeLookup(): { [string]: string }
	local lookup = {}
	local recipes = Config.Recipes
	if type(recipes) ~= "table" then
		return lookup
	end
	for key, recipe in recipes do
		if type(recipe) == "table" and recipe.Kind == "Place" then
			local id = recipe.Id or (if type(key) == "string" then key else nil)
			if type(id) == "string" and not EXCLUDED_BUILT[id] then
				lookup[id] = recipe.Name or id
			end
		end
	end
	return lookup
end

local builtRecipes = buildRecipeLookup()

local function isAlive(character: Model?): boolean
	local status = localPlayer:GetAttribute("Status")
	if status == nil and character then
		status = character:GetAttribute("Status")
	end
	return status == "Alive"
end

local function getRootPart(): BasePart?
	local character = localPlayer.Character
	if not character or not isAlive(character) then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function createTextLabel(font: Enum.Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextStrokeColor3 = COLOR_STROKE
	label.TextStrokeTransparency = 1 - BASE_STROKE_ALPHA
	label.Text = ""
	return label
end

-- Buildings tracking
type BuildingEntry = {
	instance: Instance,
	name: string,
	subtitle: string?,
	worldHeight: number?,
	pos: Vector3?,
	gui: BillboardGui?,
	attachment: Attachment?,
	titleLabel: TextLabel?,
	subLabel: TextLabel?,
	descendantConn: RBXScriptConnection?,
}

local buildings: { BuildingEntry } = {}
local buildingByInstance: { [Instance]: BuildingEntry } = {}
local prevVisibleBuildings: { BuildingEntry } = {}

local function computeBuiltPosition(model: Model): Vector3?
	local boxCF, boxSize = model:GetBoundingBox()
	if boxSize.Magnitude < 0.01 then
		return nil
	end
	local _, _, _, _, _, _, r10, r11, r12 = boxCF:GetComponents()
	local halfHeight = 0.5 * (math.abs(r10) * boxSize.X + math.abs(r11) * boxSize.Y + math.abs(r12) * boxSize.Z)
	local topY = boxCF.Position.Y + halfHeight
	local pivot = model:GetPivot().Position
	return Vector3.new(pivot.X, topY + 1.5, pivot.Z)
end

local function createBuildingGui(entry: BuildingEntry)
	if entry.gui or not entry.pos then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = entry.pos
	attachment.Parent = terrain

	local gui = Instance.new("BillboardGui")
	gui.Adornee = attachment
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Size = UDim2.fromOffset(220, 44)
	gui.ResetOnSpawn = false
	gui.Enabled = false

	local titleLabel = createTextLabel(Enum.Font.Fondamento, 18, COLOR_NAME)
	titleLabel.Text = entry.name
	if entry.subtitle then
		titleLabel.Size = UDim2.new(1, 0, 0, 24)
		titleLabel.TextYAlignment = Enum.TextYAlignment.Bottom
	else
		titleLabel.Size = UDim2.fromScale(1, 1)
	end
	titleLabel.Parent = gui

	local subLabel: TextLabel? = nil
	if entry.subtitle then
		local sub = createTextLabel(Enum.Font.GothamMedium, 13, COLOR_SUBTITLE)
		sub.Size = UDim2.new(1, 0, 0, 20)
		sub.Position = UDim2.fromOffset(0, 24)
		sub.TextYAlignment = Enum.TextYAlignment.Top
		sub.Text = entry.subtitle
		sub.Visible = false
		sub.Parent = gui
		subLabel = sub
	end

	gui.Parent = guiContainer
	entry.attachment = attachment
	entry.gui = gui
	entry.titleLabel = titleLabel
	entry.subLabel = subLabel
end

local function removeBuilding(instance: Instance)
	local entry = buildingByInstance[instance]
	if not entry then
		return
	end
	buildingByInstance[instance] = nil
	if entry.descendantConn then
		entry.descendantConn:Disconnect()
		entry.descendantConn = nil
	end
	if entry.gui then
		entry.gui:Destroy()
		entry.gui = nil
	end
	if entry.attachment then
		entry.attachment:Destroy()
		entry.attachment = nil
	end
	local idx = table.find(buildings, entry)
	if idx then
		table.remove(buildings, idx)
	end
	local prevIdx = table.find(prevVisibleBuildings, entry)
	if prevIdx then
		table.remove(prevVisibleBuildings, prevIdx)
	end
end

local function registerWorldBuilding(child: Instance)
	local def = WORLD_BUILDINGS[child.Name]
	if not def or not child:IsA("PVInstance") or buildingByInstance[child] then
		return
	end
	local pivot = child:GetPivot().Position
	local entry: BuildingEntry = {
		instance = child,
		name = def.Name,
		subtitle = def.Subtitle,
		worldHeight = GROUND_Y + def.Height,
		pos = Vector3.new(pivot.X, GROUND_Y + def.Height, pivot.Z),
	}
	buildingByInstance[child] = entry
	table.insert(buildings, entry)
end

local function registerBuiltBuilding(child: Instance)
	local recipeName = builtRecipes[child.Name]
	if not recipeName or not child:IsA("Model") or buildingByInstance[child] then
		return
	end
	local entry: BuildingEntry = {
		instance = child,
		name = recipeName,
		pos = computeBuiltPosition(child),
	}
	-- Wait for streamed parts if bounding box is not ready yet
	if not entry.pos then
		entry.descendantConn = child.DescendantAdded:Connect(function()
			local pos = computeBuiltPosition(child)
			if pos then
				entry.pos = pos
				if entry.descendantConn then
					entry.descendantConn:Disconnect()
					entry.descendantConn = nil
				end
			end
		end)
	end
	buildingByInstance[child] = entry
	table.insert(buildings, entry)
end

for _, child in worldFolder:GetChildren() do
	registerWorldBuilding(child)
end
worldFolder.ChildAdded:Connect(registerWorldBuilding)
worldFolder.ChildRemoved:Connect(removeBuilding)

for _, child in builtFolder:GetChildren() do
	registerBuiltBuilding(child)
end
builtFolder.ChildAdded:Connect(registerBuiltBuilding)
builtFolder.ChildRemoved:Connect(removeBuilding)

local function getBuildingAlpha(dist: number): number
	if dist >= BUILDING_FADE_IN_START or dist <= BUILDING_FADE_OUT_END then
		return 0
	end
	if dist > BUILDING_FADE_IN_END then
		return (BUILDING_FADE_IN_START - dist) / (BUILDING_FADE_IN_START - BUILDING_FADE_IN_END)
	end
	if dist < BUILDING_FADE_OUT_START then
		return (dist - BUILDING_FADE_OUT_END) / (BUILDING_FADE_OUT_START - BUILDING_FADE_OUT_END)
	end
	return 1
end

local function applyBuildingVisual(entry: BuildingEntry, dist: number)
	if not entry.gui then
		createBuildingGui(entry)
	end
	local gui = entry.gui
	local titleLabel = entry.titleLabel
	if not gui or not titleLabel then
		return
	end
	local alpha = getBuildingAlpha(dist)
	local textTrans = 1 - alpha
	local strokeTrans = 1 - BASE_STROKE_ALPHA * alpha
	titleLabel.TextTransparency = textTrans
	titleLabel.TextStrokeTransparency = strokeTrans
	if entry.subLabel then
		local showSub = dist < BUILDING_SUBTITLE_DIST
		entry.subLabel.Visible = showSub
		if showSub then
			entry.subLabel.TextTransparency = textTrans
			entry.subLabel.TextStrokeTransparency = strokeTrans
		end
	end
	gui.Enabled = alpha > 0
end

local function hideAllBuildings()
	for _, entry in prevVisibleBuildings do
		if entry.gui then
			entry.gui.Enabled = false
		end
	end
	table.clear(prevVisibleBuildings)
end

local function updateBuildings(rootPos: Vector3)
	local minSq = BUILDING_FADE_OUT_END * BUILDING_FADE_OUT_END
	local maxSq = BUILDING_FADE_IN_START * BUILDING_FADE_IN_START

	local b1: BuildingEntry?, b2: BuildingEntry?, b3: BuildingEntry? = nil, nil, nil
	local d1 = math.huge
	local d2 = math.huge
	local d3 = math.huge

	for _, entry in buildings do
		local pos = entry.pos
		if pos then
			local dx = pos.X - rootPos.X
			local dz = pos.Z - rootPos.Z
			local distSq = dx * dx + dz * dz
			if distSq > minSq and distSq < maxSq then
				if distSq < d1 then
					b3, d3 = b2, d2
					b2, d2 = b1, d1
					b1, d1 = entry, distSq
				elseif distSq < d2 then
					b3, d3 = b2, d2
					b2, d2 = entry, distSq
				elseif distSq < d3 then
					b3, d3 = entry, distSq
				end
			end
		end
	end

	for _, prev in prevVisibleBuildings do
		if prev ~= b1 and prev ~= b2 and prev ~= b3 and prev.gui then
			prev.gui.Enabled = false
		end
	end
	table.clear(prevVisibleBuildings)

	if b1 then
		applyBuildingVisual(b1, math.sqrt(d1))
		table.insert(prevVisibleBuildings, b1)
	end
	if b2 then
		applyBuildingVisual(b2, math.sqrt(d2))
		table.insert(prevVisibleBuildings, b2)
	end
	if b3 then
		applyBuildingVisual(b3, math.sqrt(d3))
		table.insert(prevVisibleBuildings, b3)
	end
end

-- Ground items pool
type GroundSlot = {
	gui: BillboardGui,
	attachment: Attachment,
	label: TextLabel,
	key: string?,
	active: boolean,
	currentOffsetY: number,
	targetOffsetY: number,
}

type ScreenBox = {
	left: number,
	right: number,
	top: number,
	bottom: number,
}

local groundPool: { GroundSlot } = {}

for _ = 1, GROUND_MAX_LABELS do
	local attachment = Instance.new("Attachment")
	attachment.Parent = terrain

	local gui = Instance.new("BillboardGui")
	gui.Adornee = attachment
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.ClipsDescendants = false
	gui.Size = UDim2.fromOffset(280, 110)
	gui.ResetOnSpawn = false
	gui.Enabled = false

	local label = createTextLabel(Enum.Font.Fondamento, 19, COLOR_NAME)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.new(0.5, 0, 0.5, 0)
	label.Size = UDim2.new(1, 0, 0, LABEL_HEIGHT)
	label.Parent = gui

	gui.Parent = guiContainer

	table.insert(groundPool, {
		gui = gui,
		attachment = attachment,
		label = label,
		key = nil,
		active = false,
		currentOffsetY = 0,
		targetOffsetY = 0,
	})
end

local function hideAllGroundLabels()
	for _, slot in groundPool do
		if slot.active then
			slot.active = false
			slot.key = nil
			slot.gui.Enabled = false
		end
	end
end

local function roundTo4(value: number): number
	return math.round(value / 4) * 4
end

local function makeGroupKey(itemId: string, pos: Vector3): string
	return string.format("%s_%d_%d_%d", itemId, roundTo4(pos.X), roundTo4(pos.Y), roundTo4(pos.Z))
end

local function boxesOverlap(placedBoxes: { ScreenBox }, cx: number, cy: number, width: number): boolean
	local halfW = width * 0.5
	local halfH = LABEL_HEIGHT * 0.5
	local left = cx - halfW
	local right = cx + halfW
	local top = cy - halfH
	local bottom = cy + halfH

	for _, box in placedBoxes do
		if left < box.right and right > box.left and top < box.bottom and bottom > box.top then
			return true
		end
	end
	return false
end

local function updateGroundItems(rootPos: Vector3)
	local camera = workspace.CurrentCamera
	if not camera then
		hideAllGroundLabels()
		return
	end

	local itemsConfig = Config.Items
	if type(itemsConfig) ~= "table" then
		hideAllGroundLabels()
		return
	end

	-- Collect nearby parts once so bobbing/turning doesn't skew grouping
	local candidates = {}
	for _, child in groundItemsFolder:GetChildren() do
		if child:IsA("BasePart") then
			local itemId = child:GetAttribute("ItemId")
			if type(itemId) == "string" and itemsConfig[itemId] then
				local pos = child.Position
				local delta = pos - rootPos
				local distSq = delta:Dot(delta)
				if distSq < GROUND_RANGE_SQ then
					table.insert(candidates, {
						itemId = itemId,
						pos = pos,
						distSq = distSq,
					})
				end
			end
		end
	end

	table.sort(candidates, function(a, b)
		return a.distSq < b.distSq
	end)

	local groups = {}
	local limit = math.min(#candidates, GROUND_MAX_PARTS)
	for i = 1, limit do
		local cand = candidates[i]
		local matched = nil
		for _, group in groups do
			if group.itemId == cand.itemId then
				local diff = cand.pos - group.center
				if diff:Dot(diff) <= GROUND_GROUP_DIST_SQ then
					matched = group
					break
				end
			end
		end
		if matched then
			matched.count += 1
			matched.sumPos += cand.pos
			matched.center = matched.sumPos / matched.count
		else
			table.insert(groups, {
				itemId = cand.itemId,
				count = 1,
				sumPos = cand.pos,
				center = cand.pos,
			})
		end
	end

	local camPos = camera.CFrame.Position
	local screenGroups = {}
	for _, group in groups do
		local worldPos = group.center + Vector3.new(0, GROUND_HEIGHT_OFFSET, 0)
		local vp, onScreen = camera:WorldToViewportPoint(worldPos)
		if onScreen and vp.Z > 0 then
			local info = itemsConfig[group.itemId]
			local name = info.Name or group.itemId
			local text = if group.count > 1 then string.format("%s x%d", name, group.count) else name
			local camDelta = worldPos - camPos
			table.insert(screenGroups, {
				key = makeGroupKey(group.itemId, group.center),
				worldPos = worldPos,
				text = text,
				color = if info.Rare then COLOR_RARE else COLOR_NAME,
				vpX = vp.X,
				vpY = vp.Y,
				camDistSq = camDelta:Dot(camDelta),
			})
		end
	end

	table.sort(screenGroups, function(a, b)
		return a.camDistSq < b.camDistSq
	end)

	-- Resolve screen overlaps from near to far, keeping at most 8
	local placedBoxes: { ScreenBox } = {}
	local finalEntries = {}
	for _, entry in screenGroups do
		if #finalEntries >= GROUND_MAX_LABELS then
			break
		end
		local width = shownLength(entry.text) * LABEL_CHAR_WIDTH
		local chosenOffsetY: number? = nil
		for step = 0, LABEL_MAX_NUDGES do
			local testY = entry.vpY - step * LABEL_NUDGE_Y
			if not boxesOverlap(placedBoxes, entry.vpX, testY, width) then
				table.insert(placedBoxes, {
					left = entry.vpX - width * 0.5,
					right = entry.vpX + width * 0.5,
					top = testY - LABEL_HEIGHT * 0.5,
					bottom = testY + LABEL_HEIGHT * 0.5,
				})
				chosenOffsetY = -step * LABEL_NUDGE_Y
				break
			end
		end
		if chosenOffsetY then
			entry.targetOffsetY = chosenOffsetY
			table.insert(finalEntries, entry)
		end
	end

	-- Keep existing groups on their same pooled gui to avoid flicker
	local slotMatched: { [GroundSlot]: boolean } = {}
	local entryAssigned: { [number]: boolean } = {}

	for idx, entry in finalEntries do
		for _, slot in groundPool do
			if slot.active and slot.key == entry.key and not slotMatched[slot] then
				slotMatched[slot] = true
				entryAssigned[idx] = true
				slot.targetOffsetY = entry.targetOffsetY
				slot.attachment.WorldPosition = entry.worldPos
				slot.label.Text = entry.text
				slot.label.TextColor3 = entry.color
				slot.gui.Enabled = true
				break
			end
		end
	end

	for _, slot in groundPool do
		if slot.active and not slotMatched[slot] then
			slot.active = false
			slot.key = nil
			slot.gui.Enabled = false
		end
	end

	for idx, entry in finalEntries do
		if not entryAssigned[idx] then
			for _, slot in groundPool do
				if not slot.active then
					slot.active = true
					slot.key = entry.key
					slot.currentOffsetY = entry.targetOffsetY
					slot.targetOffsetY = entry.targetOffsetY
					slot.attachment.WorldPosition = entry.worldPos
					slot.label.Text = entry.text
					slot.label.TextColor3 = entry.color
					slot.label.Position = UDim2.new(0.5, 0, 0.5, entry.targetOffsetY)
					slot.gui.Enabled = true
					break
				end
			end
		end
	end
end

local function smoothGroundLabels(dt: number)
	local alpha = 1 - math.exp(-SMOOTH_SPEED * dt)
	for _, slot in groundPool do
		if slot.active and math.abs(slot.currentOffsetY - slot.targetOffsetY) > 0.25 then
			slot.currentOffsetY += (slot.targetOffsetY - slot.currentOffsetY) * alpha
			if math.abs(slot.currentOffsetY - slot.targetOffsetY) <= 0.25 then
				slot.currentOffsetY = slot.targetOffsetY
			end
			slot.label.Position = UDim2.new(0.5, 0, 0.5, math.round(slot.currentOffsetY))
		end
	end
end

local groundTimer = GROUND_TICK

RunService.RenderStepped:Connect(function(dt: number)
	local root = getRootPart()
	if not root then
		hideAllBuildings()
		hideAllGroundLabels()
		groundTimer = GROUND_TICK
		return
	end

	local rootPos = root.Position
	updateBuildings(rootPos)

	groundTimer += dt
	if groundTimer >= GROUND_TICK then
		groundTimer = 0
		updateGroundItems(rootPos)
	end

	smoothGroundLabels(dt)
end)
