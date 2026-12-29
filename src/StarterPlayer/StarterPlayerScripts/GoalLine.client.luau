-- The goal line and the arrow for newcomers. Guide.luau on the server decides. Made by Antigravity.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local RunState = ReplicatedStorage:WaitForChild("RunState")

local PANEL_COLOR = Color3.fromRGB(16, 14, 18)
local GOLD_COLOR = Color3.fromRGB(245, 204, 92)
local TEXT_COLOR = Color3.fromRGB(232, 220, 196)
local WARN_COLOR = Color3.fromRGB(255, 176, 166)
local DONE_COLOR = Color3.fromRGB(92, 174, 102)
local FONT = Enum.Font.GothamMedium

local FIRE_POS = Vector3.new(0, 9, 0)
local MAP_NEED = 3
local GROUND_RANGE = 40
local HYSTERESIS_STUDS = 12
local HIDE_DISTANCE = 9
local DIST_LABEL_THRESHOLD = 20
local TARGET_EVAL_INTERVAL = 0.25

local HEIGHT_BY_KIND = {
	Tree = 7,
	Bush = 7,
	GroundLog = 3,
	GroundBerries = 3,
	Table = 6,
	Fire = 14,
}

local topStack = playerGui
	:WaitForChild("GrimwatchHud")
	:WaitForChild("HudRoot")
	:WaitForChild("TopStack")

local pill = Instance.new("Frame")
pill.Name = "GuidePill"
pill.BackgroundColor3 = PANEL_COLOR
pill.BackgroundTransparency = 0.35
pill.BorderSizePixel = 0
pill.Size = UDim2.fromOffset(0, 26)
pill.AutomaticSize = Enum.AutomaticSize.X
pill.LayoutOrder = -1
pill.Visible = false
pill.Parent = topStack

local pillCorner = Instance.new("UICorner")
pillCorner.CornerRadius = UDim.new(0, 13)
pillCorner.Parent = pill

local pillPadding = Instance.new("UIPadding")
pillPadding.PaddingLeft = UDim.new(0, 14)
pillPadding.PaddingRight = UDim.new(0, 14)
pillPadding.Parent = pill

local pillLabel = Instance.new("TextLabel")
pillLabel.Name = "Label"
pillLabel.BackgroundTransparency = 1
pillLabel.Size = UDim2.new(0, 0, 1, 0)
pillLabel.AutomaticSize = Enum.AutomaticSize.X
pillLabel.Font = FONT
pillLabel.TextSize = 15
pillLabel.TextColor3 = GOLD_COLOR
pillLabel.TextWrapped = false
pillLabel.TextXAlignment = Enum.TextXAlignment.Center
pillLabel.TextYAlignment = Enum.TextYAlignment.Center
pillLabel.Text = ""
pillLabel.Parent = pill

local arrowGui = Instance.new("ScreenGui")
arrowGui.Name = "GuideArrow"
arrowGui.IgnoreGuiInset = true
arrowGui.ResetOnSpawn = false
arrowGui.DisplayOrder = 0
arrowGui.Parent = playerGui

local arrowRoot = Instance.new("Frame")
arrowRoot.Name = "Arrow"
arrowRoot.AnchorPoint = Vector2.new(0.5, 0.5)
arrowRoot.Size = UDim2.fromOffset(32, 32)
arrowRoot.BackgroundTransparency = 1
arrowRoot.Visible = false
arrowRoot.Parent = arrowGui

local chevronHolder = Instance.new("Frame")
chevronHolder.Name = "Chevron"
chevronHolder.AnchorPoint = Vector2.new(0.5, 0.5)
chevronHolder.Position = UDim2.fromScale(0.5, 0.5)
chevronHolder.Size = UDim2.fromOffset(28, 24)
chevronHolder.BackgroundTransparency = 1
chevronHolder.Parent = arrowRoot

local function createChevronBar(offsetX: number, rotation: number): Frame
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.new(0.5, offsetX, 0.5, 0)
	bar.Size = UDim2.fromOffset(16, 5)
	bar.Rotation = rotation
	bar.BackgroundColor3 = GOLD_COLOR
	bar.BorderSizePixel = 0
	bar.Parent = chevronHolder

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = bar

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = PANEL_COLOR
	stroke.Parent = bar

	return bar
end

createChevronBar(-4, 45)
createChevronBar(4, -45)

local distLabel = Instance.new("TextLabel")
distLabel.Name = "Distance"
distLabel.AnchorPoint = Vector2.new(0.5, 0)
distLabel.Position = UDim2.new(0.5, 0, 0.5, 14)
distLabel.Size = UDim2.fromOffset(60, 16)
distLabel.BackgroundTransparency = 1
distLabel.Font = FONT
distLabel.TextSize = 13
distLabel.TextColor3 = TEXT_COLOR
distLabel.TextStrokeColor3 = PANEL_COLOR
distLabel.TextStrokeTransparency = 0
distLabel.Text = ""
distLabel.Visible = false
distLabel.Parent = arrowRoot

local renderConn: RBXScriptConnection? = nil
local lastGoal: string? = nil
local lastGoalText = ""
local inTransition = false
local transitionToken = 0
local fadeTween: Tween? = nil

local lastTargetEval = 0
local currentTargetKind: string? = nil
local currentTargetInst: Instance? = nil
local currentTargetPos: Vector3? = nil

local function getNumberAttr(inst: Instance?, name: string): number
	if not inst then
		return 0
	end
	local val = inst:GetAttribute(name)
	if typeof(val) == "number" then
		return val
	end
	return 0
end

local function flatDistance(a: Vector3, b: Vector3): number
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function getRootPart(): BasePart?
	local char = localPlayer.Character
	if not char then
		return nil
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	return nil
end

local function getModelPos(model: Model): Vector3?
	if model.PrimaryPart == nil and model:FindFirstChildWhichIsA("BasePart", true) == nil then
		return nil
	end
	return model:GetPivot().Position
end

local function isValidGroundItem(inst: Instance?, groundFolder: Instance?, itemId: string, hrpPos: Vector3): Vector3?
	if not inst or not groundFolder or inst.Parent ~= groundFolder then
		return nil
	end
	if inst:GetAttribute("ItemId") ~= itemId then
		return nil
	end
	local pos: Vector3? = nil
	if inst:IsA("BasePart") then
		pos = inst.Position
	elseif inst:IsA("Model") then
		pos = getModelPos(inst)
	end
	if pos and flatDistance(hrpPos, pos) <= GROUND_RANGE then
		return pos
	end
	return nil
end

local function isValidTree(inst: Instance?, resourcesFolder: Instance?): Vector3?
	if not inst or not resourcesFolder or inst.Parent ~= resourcesFolder then
		return nil
	end
	if inst.Name ~= "Tree" or not inst:IsA("Model") then
		return nil
	end
	if inst:GetAttribute("Felled") == true then
		return nil
	end
	return getModelPos(inst)
end

local function isValidBush(inst: Instance?, resourcesFolder: Instance?): Vector3?
	if not inst or not resourcesFolder or inst.Parent ~= resourcesFolder then
		return nil
	end
	if inst.Name ~= "Bush" or not inst:IsA("Model") then
		return nil
	end
	local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not prompt or not prompt.Enabled then
		return nil
	end
	return getModelPos(inst)
end

local function findNearestGroundItem(groundFolder: Instance?, itemId: string, hrpPos: Vector3): (Instance?, Vector3?, number)
	if not groundFolder then
		return nil, nil, math.huge
	end
	local bestInst: Instance? = nil
	local bestPos: Vector3? = nil
	local bestDist = math.huge
	for _, child in groundFolder:GetChildren() do
		local pos = isValidGroundItem(child, groundFolder, itemId, hrpPos)
		if pos then
			local d = flatDistance(hrpPos, pos)
			if d < bestDist then
				bestDist = d
				bestInst = child
				bestPos = pos
			end
		end
	end
	return bestInst, bestPos, bestDist
end

local function findNearestTree(resourcesFolder: Instance?, hrpPos: Vector3): (Instance?, Vector3?, number)
	if not resourcesFolder then
		return nil, nil, math.huge
	end
	local bestInst: Instance? = nil
	local bestPos: Vector3? = nil
	local bestDist = math.huge
	for _, child in resourcesFolder:GetChildren() do
		local pos = isValidTree(child, resourcesFolder)
		if pos then
			local d = flatDistance(hrpPos, pos)
			if d < bestDist then
				bestDist = d
				bestInst = child
				bestPos = pos
			end
		end
	end
	return bestInst, bestPos, bestDist
end

local function findNearestBush(resourcesFolder: Instance?, hrpPos: Vector3): (Instance?, Vector3?, number)
	if not resourcesFolder then
		return nil, nil, math.huge
	end
	local bestInst: Instance? = nil
	local bestPos: Vector3? = nil
	local bestDist = math.huge
	for _, child in resourcesFolder:GetChildren() do
		local pos = isValidBush(child, resourcesFolder)
		if pos then
			local d = flatDistance(hrpPos, pos)
			if d < bestDist then
				bestDist = d
				bestInst = child
				bestPos = pos
			end
		end
	end
	return bestInst, bestPos, bestDist
end

local function selectWithHysteresis(
	kind: string,
	hrpPos: Vector3,
	nearestInst: Instance?,
	nearestPos: Vector3?,
	nearestDist: number,
	validateOld: (Instance) -> Vector3?
): (Instance?, Vector3?)
	if currentTargetKind == kind and currentTargetInst then
		local oldPos = validateOld(currentTargetInst)
		if oldPos then
			local oldDist = flatDistance(hrpPos, oldPos)
			if nearestInst == nil or oldDist <= nearestDist + HYSTERESIS_STUDS then
				return currentTargetInst, oldPos
			end
		end
	end
	return nearestInst, nearestPos
end

local function resolveWoodTarget(hrpPos: Vector3?): (string, string?, Instance?, Vector3?)
	if not hrpPos then
		return "Chop a tree", nil, nil, nil
	end
	local groundItems = workspace:FindFirstChild("GroundItems")
	local nearLog, logPos, logDist = findNearestGroundItem(groundItems, "Log", hrpPos)
	if nearLog then
		local chosenInst, chosenPos = selectWithHysteresis("GroundLog", hrpPos, nearLog, logPos, logDist, function(inst)
			return isValidGroundItem(inst, groundItems, "Log", hrpPos)
		end)
		return "Pick up the logs", "GroundLog", chosenInst, chosenPos
	end

	local resources = workspace:FindFirstChild("Resources")
	local nearTree, treePos, treeDist = findNearestTree(resources, hrpPos)
	if nearTree then
		local chosenInst, chosenPos = selectWithHysteresis("Tree", hrpPos, nearTree, treePos, treeDist, function(inst)
			return isValidTree(inst, resources)
		end)
		return "Chop a tree", "Tree", chosenInst, chosenPos
	end

	return "Chop a tree", nil, nil, nil
end

local function evaluateGoalState(): (string, Color3, string?, Instance?, Vector3?)
	local goal = localPlayer:GetAttribute("Goal")
	if typeof(goal) ~= "string" or goal == "" then
		return "", GOLD_COLOR, nil, nil, nil
	end

	local hrp = getRootPart()
	local hrpPos = if hrp then hrp.Position else nil

	if goal == "Wood" then
		local text, kind, inst, pos = resolveWoodTarget(hrpPos)
		return text, GOLD_COLOR, kind, inst, pos
	elseif goal == "Fire" then
		local fed = math.round(getNumberAttr(RunState, "BeaconFed"))
		local nextFed = math.round(getNumberAttr(RunState, "BeaconNextFed"))
		local invLog = getNumberAttr(localPlayer, "Inv_Log")
		local invCoal = getNumberAttr(localPlayer, "Inv_Coal")
		if invLog > 0 or invCoal > 0 then
			return string.format("Feed the fire  %d / %d", fed, nextFed), GOLD_COLOR, "Fire", nil, FIRE_POS
		else
			local _, kind, inst, pos = resolveWoodTarget(hrpPos)
			return string.format("Bring more logs to the fire  %d / %d", fed, nextFed), GOLD_COLOR, kind, inst, pos
		end
	elseif goal == "Food" then
		if hrpPos then
			local groundItems = workspace:FindFirstChild("GroundItems")
			local nearBerries, berriesPos, berriesDist = findNearestGroundItem(groundItems, "Berries", hrpPos)
			if nearBerries then
				local chosenInst, chosenPos = selectWithHysteresis("GroundBerries", hrpPos, nearBerries, berriesPos, berriesDist, function(inst)
					return isValidGroundItem(inst, groundItems, "Berries", hrpPos)
				end)
				return "Pick up the berries", GOLD_COLOR, "GroundBerries", chosenInst, chosenPos
			end

			local resources = workspace:FindFirstChild("Resources")
			local nearBush, bushPos, bushDist = findNearestBush(resources, hrpPos)
			if nearBush then
				local chosenInst, chosenPos = selectWithHysteresis("Bush", hrpPos, nearBush, bushPos, bushDist, function(inst)
					return isValidBush(inst, resources)
				end)
				return "Pick berries", GOLD_COLOR, "Bush", chosenInst, chosenPos
			end
		end
		return "Pick berries", GOLD_COLOR, nil, nil, nil
	elseif goal == "Map" then
		local have = math.round(getNumberAttr(localPlayer, "Inv_Log") + getNumberAttr(RunState, "Stock_Log"))
		if have >= MAP_NEED then
			local world = workspace:FindFirstChild("World")
			local craftTable = world and world:FindFirstChild("CraftTable")
			if craftTable and craftTable:IsA("Model") then
				local pos = getModelPos(craftTable)
				if pos then
					return "Craft the map at the table", GOLD_COLOR, "Table", craftTable, pos
				end
			end
			return "Craft the map at the table", GOLD_COLOR, nil, nil, nil
		else
			local _, kind, inst, pos = resolveWoodTarget(hrpPos)
			return string.format("Get logs for the map  %d / %d", have, MAP_NEED), GOLD_COLOR, kind, inst, pos
		end
	elseif goal == "Light" then
		local safeRadius = getNumberAttr(RunState, "SafeRadius")
		local dist = if hrpPos then flatDistance(hrpPos, FIRE_POS) else math.huge
		if dist > safeRadius - 4 then
			return "Night is near. Go back to the fire", GOLD_COLOR, "Fire", nil, FIRE_POS
		else
			return "Night is near. Stay in the light", GOLD_COLOR, nil, nil, nil
		end
	elseif goal == "Stay" then
		local safeRadius = getNumberAttr(RunState, "SafeRadius")
		local dist = if hrpPos then flatDistance(hrpPos, FIRE_POS) else math.huge
		if dist > safeRadius then
			return "Get back into the light!", WARN_COLOR, "Fire", nil, FIRE_POS
		else
			return "Stay in the light until dawn", GOLD_COLOR, nil, nil, nil
		end
	end

	return "", GOLD_COLOR, nil, nil, nil
end

local function cancelFade()
	if fadeTween then
		fadeTween:Cancel()
		fadeTween = nil
	end
end

local function applyText(text: string, color: Color3)
	lastGoalText = text
	if text == "" then
		pill.Visible = false
		return
	end
	pillLabel.Text = text
	pillLabel.TextColor3 = color
	pill.Visible = true
end

local function refreshEvaluation(forceTarget: boolean)
	local text, color, kind, inst, pos = evaluateGoalState()
	currentTargetKind = kind
	currentTargetInst = inst
	currentTargetPos = pos
	if forceTarget then
		lastTargetEval = os.clock()
	end

	if not inTransition then
		applyText(text, color)
	end
end

local function updateArrow()
	local targetPos = currentTargetPos
	local targetKind = currentTargetKind
	if not targetPos or not targetKind then
		arrowRoot.Visible = false
		return
	end

	local hrp = getRootPart()
	if not hrp then
		arrowRoot.Visible = false
		return
	end

	-- Far from home at night, the mark of the fire (Effects) shows the way: not two arrows
	local home = targetKind == "Fire" and playerGui:FindFirstChild("HomeMark")
	if home and home.TextLabel.Visible then
		arrowRoot.Visible = false
		return
	end

	local dist = flatDistance(hrp.Position, targetPos)
	if dist <= HIDE_DISTANCE then
		arrowRoot.Visible = false
		return
	end

	local camera = workspace.CurrentCamera
	if not camera then
		arrowRoot.Visible = false
		return
	end

	local viewportSize = camera.ViewportSize
	if viewportSize.X <= 0 or viewportSize.Y <= 0 then
		arrowRoot.Visible = false
		return
	end

	local height = HEIGHT_BY_KIND[targetKind] or 0
	local worldPoint = targetPos + Vector3.new(0, height, 0)
	local vp, onScreen = camera:WorldToViewportPoint(worldPoint)
	local bob = math.sin(os.clock() * math.pi * 2) * 4

	-- Never over the line and the messages at the top, nor over the bars and buttons at the bottom
	local bottom = viewportSize.Y * 0.68
	local top = topStack.AbsolutePosition.Y + topStack.AbsoluteSize.Y - arrowGui.AbsolutePosition.Y + 24
	if onScreen then
		arrowRoot.Position = UDim2.fromOffset(vp.X, math.max(math.min(vp.Y - 20, bottom), top) + bob)
		chevronHolder.Rotation = 0
	else
		local centerX = viewportSize.X * 0.5
		local centerY = viewportSize.Y * 0.5
		local dx = vp.X - centerX
		local dy = vp.Y - centerY

		if vp.Z <= 0 then
			if math.abs(vp.Z) < 1e-3 then
				local rel = camera.CFrame:PointToObjectSpace(worldPoint)
				dx = rel.X
				dy = -rel.Y
			else
				dx = -dx
				dy = -dy
			end
		end

		if dx == 0 and dy == 0 then
			dy = 1
		end

		local rx = viewportSize.X * 0.38
		local ry = viewportSize.Y * 0.30
		local t = 1 / math.sqrt((dx / rx) ^ 2 + (dy / ry) ^ 2)

		arrowRoot.Position = UDim2.fromOffset(centerX + dx * t, math.max(math.min(centerY + dy * t, bottom), top) + bob)
		chevronHolder.Rotation = math.deg(math.atan2(dy, dx)) - 90
	end

	if dist > DIST_LABEL_THRESHOLD then
		distLabel.Text = tostring(math.round(dist))
		distLabel.Visible = true
	else
		distLabel.Visible = false
	end

	arrowRoot.Visible = true
end

local function isActive(): (boolean, string?)
	local status = localPlayer:GetAttribute("Status")
	if status ~= "Alive" then
		return false, nil
	end
	local goal = localPlayer:GetAttribute("Goal")
	if typeof(goal) ~= "string" or goal == "" then
		return false, nil
	end
	if RunState:GetAttribute("Phase") == "Night" and (RunState:GetAttribute("Special") or "") ~= "" then
		return false, nil -- the special nights say themselves what to do
	end
	return true, goal
end

local function stopActiveLoop()
	if renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end
	transitionToken += 1
	inTransition = false
	cancelFade()
	pillLabel.TextTransparency = 0
	pill.Visible = false
	arrowRoot.Visible = false
	lastGoal = nil
	lastGoalText = ""
	currentTargetKind = nil
	currentTargetInst = nil
	currentTargetPos = nil
end

local function onRenderStep()
	local now = os.clock()
	if now - lastTargetEval >= TARGET_EVAL_INTERVAL then
		lastTargetEval = now
		refreshEvaluation(false)
	end
	updateArrow()
end

local function handleStateChange()
	local active, goal = isActive()
	if not active or not goal then
		stopActiveLoop()
		return
	end

	local prevGoal = lastGoal
	if goal ~= prevGoal then
		lastGoal = goal
		currentTargetKind = nil
		currentTargetInst = nil
		currentTargetPos = nil

		if prevGoal ~= nil and goal ~= "Light" and goal ~= "Stay" and lastGoalText ~= "" then
			transitionToken += 1
			local myToken = transitionToken
			cancelFade()
			inTransition = true
			pillLabel.Text = "✓ " .. lastGoalText
			pillLabel.TextColor3 = DONE_COLOR
			pillLabel.TextTransparency = 0
			pill.Visible = true

			refreshEvaluation(true)

			task.delay(0.9, function()
				if myToken ~= transitionToken then
					return
				end
				inTransition = false
				local text, color, kind, inst, pos = evaluateGoalState()
				currentTargetKind = kind
				currentTargetInst = inst
				currentTargetPos = pos
				lastTargetEval = os.clock()

				if text == "" then
					pill.Visible = false
					return
				end

				pillLabel.TextTransparency = 1
				applyText(text, color)
				cancelFade()
				fadeTween = TweenService:Create(
					pillLabel,
					TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ TextTransparency = 0 }
				)
				fadeTween:Play()
			end)
		else
			transitionToken += 1
			inTransition = false
			cancelFade()
			pillLabel.TextTransparency = 0
			refreshEvaluation(true)
		end
	else
		refreshEvaluation(false)
	end

	if not renderConn then
		renderConn = RunService.RenderStepped:Connect(onRenderStep)
	end
	updateArrow()
end

local function onDataAttrChanged()
	if not renderConn then
		return
	end
	if not inTransition then
		local text, color = evaluateGoalState()
		applyText(text, color)
	end
end

localPlayer:GetAttributeChangedSignal("Goal"):Connect(handleStateChange)
RunState:GetAttributeChangedSignal("Phase"):Connect(handleStateChange)
localPlayer:GetAttributeChangedSignal("Status"):Connect(handleStateChange)
localPlayer:GetAttributeChangedSignal("Inv_Log"):Connect(onDataAttrChanged)
localPlayer:GetAttributeChangedSignal("Inv_Coal"):Connect(onDataAttrChanged)

RunState:GetAttributeChangedSignal("BeaconFed"):Connect(onDataAttrChanged)
RunState:GetAttributeChangedSignal("BeaconNextFed"):Connect(onDataAttrChanged)
RunState:GetAttributeChangedSignal("SafeRadius"):Connect(onDataAttrChanged)
RunState:GetAttributeChangedSignal("Stock_Log"):Connect(onDataAttrChanged)

handleStateChange()
