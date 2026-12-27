-- Placing what you built: the build bar, the see-through preview and picking up. Made by Antigravity.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Building = require(ReplicatedStorage:WaitForChild("Building"))

local action = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action")
local runState = ReplicatedStorage:WaitForChild("RunState")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local COLOR_PANEL = Color3.fromRGB(16, 14, 18)
local COLOR_CARD = Color3.fromRGB(26, 22, 28)
local COLOR_BORDER = Color3.fromRGB(92, 74, 50)
local COLOR_TEXT = Color3.fromRGB(232, 220, 196)
local COLOR_DIM = Color3.fromRGB(148, 138, 122)
local COLOR_EMBER = Color3.fromRGB(240, 142, 52)
local COLOR_BAD = Color3.fromRGB(255, 92, 80)
local COLOR_GOOD = Color3.fromRGB(110, 220, 120)
local COLOR_GHOST_BAD = Color3.fromRGB(255, 80, 70)

local FONT_BODY = Enum.Font.GothamMedium
local TURN_STEP = math.rad(45)
local PLACE_COOLDOWN = 0.25
local TAKEDOWN_RANGE = 9
local TAKEDOWN_RATE = 0.2
local RAY_RANGE = 300
local FALLBACK_DIST = 8
local LERP_TIME = 0.025

local placeRecipes = {}
local recipeById = {}
for _, recipe in Config.Recipes do
	recipeById[recipe.Id] = recipe
	if recipe.Kind == "Place" then
		table.insert(placeRecipes, recipe)
	end
end

local ghostFolder = workspace:FindFirstChild("BuilderGhost")
if not ghostFolder then
	ghostFolder = Instance.new("Folder")
	ghostFolder.Name = "BuilderGhost"
	ghostFolder.Parent = workspace
end

local activeId: string? = nil
local turn: number? = nil
local lastPlaceTime = 0
local lastAimPos: Vector3? = nil
local lastOk = false
local lastReason: string? = nil

local ghostId: string? = nil
local ghostModel: Model? = nil
local ghostParts: { BasePart } = {}
local ghostRing: Part? = nil
local ghostCurrentCFrame: CFrame? = nil
local renderConn: RBXScriptConnection? = nil

local takeDownTarget: Model? = nil
local chipButtons: { TextButton } = {}

local function getRootPart(): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function canBuild(): boolean
	if player:GetAttribute("Status") ~= "Alive" then
		return false
	end
	local phase = runState:GetAttribute("Phase")
	return phase == "Day" or phase == "Night"
end

local function getKitCount(id: string): number
	local value = player:GetAttribute("Kit_" .. id)
	if typeof(value) == "number" then
		return math.max(0, math.floor(value))
	end
	return 0
end

local function getOwnedIds(): { string }
	local owned = {}
	for _, recipe in placeRecipes do
		if getKitCount(recipe.Id) > 0 then
			table.insert(owned, recipe.Id)
		end
	end
	return owned
end

local function mouseOverButton(): boolean
	if UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then
		return false
	end
	local position = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
	for _, object in playerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
		if object:IsA("GuiButton") or object:IsA("ScrollingFrame") then
			return true
		end
	end
	return false
end

local function getFlatCameraLook(): Vector3
	local camera = workspace.CurrentCamera
	if camera then
		local look = camera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 1e-4 then
			return flat.Unit
		end
	end
	local root = getRootPart()
	if root then
		local look = root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 1e-4 then
			return flat.Unit
		end
	end
	return Vector3.new(0, 0, -1)
end

local function startingTurn(): number
	local look = getFlatCameraLook()
	local yaw = math.atan2(-look.X, -look.Z)
	return math.round(yaw / TURN_STEP) * TURN_STEP
end

-- Build UI
local function addCornerAndStroke(parent: GuiObject, strokeColor: Color3): UIStroke
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = parent

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = strokeColor
	stroke.Parent = parent
	return stroke
end

local gui = Instance.new("ScreenGui")
gui.Name = "BuilderGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 1
gui.Parent = playerGui

local root = Instance.new("Frame")
root.Name = "Bar"
root.AnchorPoint = Vector2.new(0.5, 1)
root.Position = UDim2.new(0.5, 0, 1, -134)
root.Size = UDim2.fromOffset(620, 0)
root.AutomaticSize = Enum.AutomaticSize.Y
root.BackgroundTransparency = 1
root.Parent = gui

local uiScale = Instance.new("UIScale")
uiScale.Parent = root

local rootLayout = Instance.new("UIListLayout")
rootLayout.FillDirection = Enum.FillDirection.Vertical
rootLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
rootLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
rootLayout.SortOrder = Enum.SortOrder.LayoutOrder
rootLayout.Padding = UDim.new(0, 6)
rootLayout.Parent = root

local takeDownBtn = Instance.new("TextButton")
takeDownBtn.Name = "TakeDown"
takeDownBtn.LayoutOrder = 1
takeDownBtn.Size = UDim2.fromOffset(0, 20)
takeDownBtn.AutomaticSize = Enum.AutomaticSize.XY
takeDownBtn.BackgroundColor3 = COLOR_CARD
takeDownBtn.BackgroundTransparency = 1
takeDownBtn.Font = FONT_BODY
takeDownBtn.TextSize = 14
takeDownBtn.TextColor3 = COLOR_EMBER
takeDownBtn.TextStrokeTransparency = 0.45
takeDownBtn.TextStrokeColor3 = COLOR_PANEL
takeDownBtn.AutoButtonColor = false
takeDownBtn.Visible = false
takeDownBtn.Parent = root

local takeDownPad = Instance.new("UIPadding")
takeDownPad.PaddingLeft = UDim.new(0, 10)
takeDownPad.PaddingRight = UDim.new(0, 10)
takeDownPad.Parent = takeDownBtn

local takeDownStroke = addCornerAndStroke(takeDownBtn, COLOR_EMBER)
takeDownStroke.Enabled = false

-- The hammer also mends a damaged piece, or turns a wall into a better one
local improveBtn = takeDownBtn:Clone()
improveBtn.Name = "Improve"
improveBtn.LayoutOrder = 0
improveBtn.Parent = root
local improveStroke = improveBtn:FindFirstChildOfClass("UIStroke") :: UIStroke

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "Status"
statusLabel.LayoutOrder = 2
statusLabel.Size = UDim2.fromOffset(0, 20)
statusLabel.AutomaticSize = Enum.AutomaticSize.XY
statusLabel.BackgroundTransparency = 1
statusLabel.Font = FONT_BODY
statusLabel.TextSize = 14
statusLabel.TextColor3 = COLOR_DIM
statusLabel.TextStrokeTransparency = 0.45
statusLabel.TextStrokeColor3 = COLOR_PANEL
statusLabel.Visible = false
statusLabel.Parent = root

local touchRow = Instance.new("Frame")
touchRow.Name = "TouchControls"
touchRow.LayoutOrder = 3
touchRow.Size = UDim2.fromOffset(0, 48)
touchRow.AutomaticSize = Enum.AutomaticSize.X
touchRow.BackgroundTransparency = 1
touchRow.Visible = false
touchRow.Parent = root

local touchLayout = Instance.new("UIListLayout")
touchLayout.FillDirection = Enum.FillDirection.Horizontal
touchLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
touchLayout.Padding = UDim.new(0, 8)
touchLayout.SortOrder = Enum.SortOrder.LayoutOrder
touchLayout.Parent = touchRow

local function makeTouchButton(label: string, order: number, strokeColor: Color3): (TextButton, UIStroke)
	local btn = Instance.new("TextButton")
	btn.Name = label
	btn.LayoutOrder = order
	btn.Size = UDim2.fromOffset(82, 50)
	btn.BackgroundColor3 = COLOR_CARD
	btn.BackgroundTransparency = 0.1
	btn.Font = FONT_BODY
	btn.Text = label
	btn.TextSize = 15
	btn.TextColor3 = COLOR_TEXT
	btn.Parent = touchRow
	return btn, addCornerAndStroke(btn, strokeColor)
end

local turnBtn = makeTouchButton("Turn", 1, COLOR_BORDER)
local placeBtn, placeStroke = makeTouchButton("Place", 2, COLOR_EMBER)
local nextBtn = makeTouchButton("Next", 3, COLOR_BORDER)
local stopBtn = makeTouchButton("Stop", 4, COLOR_BORDER)

local chipsFrame = Instance.new("Frame")
chipsFrame.Name = "Chips"
chipsFrame.LayoutOrder = 4
chipsFrame.Size = UDim2.fromOffset(620, 0)
chipsFrame.AutomaticSize = Enum.AutomaticSize.Y
chipsFrame.BackgroundTransparency = 1
chipsFrame.Visible = false
chipsFrame.Parent = root

local chipsLayout = Instance.new("UIListLayout")
chipsLayout.FillDirection = Enum.FillDirection.Horizontal
chipsLayout.Wraps = true
chipsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
chipsLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
chipsLayout.SortOrder = Enum.SortOrder.LayoutOrder
chipsLayout.Padding = UDim.new(0, 6)
chipsLayout.Parent = chipsFrame

local takeDownBox = Instance.new("SelectionBox")
takeDownBox.Name = "TakeDownBox"
takeDownBox.Color3 = COLOR_EMBER
takeDownBox.LineThickness = 0.06
takeDownBox.Parent = ghostFolder

local viewportConn: RBXScriptConnection? = nil
local function isPhone(): boolean
	return gui.AbsoluteSize.Y < 500 and UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function updateScale()
	local camera = workspace.CurrentCamera
	local height = camera and camera.ViewportSize.Y or 720
	uiScale.Scale = math.clamp(height / 720, 0.75, 1.15)
	local phone = isPhone()
	root.Size = UDim2.fromOffset(phone and 360 or 620, 0)
	chipsFrame.Size = UDim2.fromOffset(phone and 360 or 620, 0)
	if phone then
		uiScale.Scale = 0.9
	end
end

local function bindCameraScale()
	if viewportConn then
		viewportConn:Disconnect()
		viewportConn = nil
	end
	local camera = workspace.CurrentCamera
	if camera then
		viewportConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
	updateScale()
end

bindCameraScale()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCameraScale)

local function costText(cost: { [string]: number }): string
	local list = {}
	for _, id in Config.StockItems do
		if cost[id] then
			table.insert(list, cost[id] .. " " .. Config.Items[id].Name)
		end
	end
	return table.concat(list, ", ")
end

local function refreshImprove()
	local text: string? = nil
	if takeDownTarget and takeDownBtn.Visible then
		local id = takeDownTarget:GetAttribute("Piece") :: string
		local health = takeDownTarget:GetAttribute("Health") :: number?
		local full = takeDownTarget:GetAttribute("Full") :: number?
		local better = Config.Improve[id]
		if health and full and health < full and Config.Repair[id] then
			local price = player:GetAttribute("Own_Hammer2") and "free, all around" or costText(Config.Repair[id])
			text = `Repair {math.floor(health / full * 100)}% ({price})`
		elseif better then
			text = `Make it a {recipeById[better.To].Name} ({costText(better.Cost)})`
		end
	end
	improveBtn.Visible = text ~= nil
	if text then
		local device = UserInputService.PreferredInput
		local isTouch = device == Enum.PreferredInput.Touch
		improveBtn.Text = isTouch and text or (device == Enum.PreferredInput.Gamepad and "B  " or "J  ") .. text
		improveBtn.Size = UDim2.fromOffset(0, isTouch and 34 or 20)
		improveBtn.BackgroundTransparency = isTouch and 0.1 or 1
		improveBtn.Active = isTouch
		improveStroke.Enabled = isTouch
	end
end

local function refreshStatusUi()
	local device = UserInputService.PreferredInput
	local isTouch = device == Enum.PreferredInput.Touch
	local owned = getOwnedIds()

	-- The pieces wait behind the HUD's Build button
	touchRow.Visible = isTouch and activeId ~= nil
	-- On a phone the HUD's bottom bar makes room while building
	root.Position = UDim2.new(0.5, 0, 1, not isPhone() and -134 or activeId and -8 or -96)
	chipsFrame.Visible = not isTouch and activeId ~= nil
	nextBtn.Visible = #owned > 1
	placeBtn.TextColor3 = lastOk and COLOR_TEXT or COLOR_DIM
	placeStroke.Color = lastOk and COLOR_EMBER or COLOR_BORDER

	if activeId then
		if not lastOk and lastReason then
			statusLabel.Text = lastReason
			statusLabel.TextColor3 = COLOR_BAD
			statusLabel.Visible = true
		elseif isTouch then
			local recipe = recipeById[activeId]
			statusLabel.Text = (recipe and recipe.Name or activeId) .. " x" .. getKitCount(activeId)
			statusLabel.TextColor3 = COLOR_TEXT
			statusLabel.Visible = true
		elseif device == Enum.PreferredInput.Gamepad then
			statusLabel.Text = "R2 place   L2 turn   R1 next   B stop"
			statusLabel.TextColor3 = COLOR_TEXT
			statusLabel.Visible = true
		else
			statusLabel.Text = "Click  place    R  turn    G  next    X  stop"
			statusLabel.TextColor3 = COLOR_TEXT
			statusLabel.Visible = true
		end
	else
		statusLabel.Visible = false
	end

	if canBuild() and not activeId and player:GetAttribute("Own_Hammer") == true and takeDownTarget then
		local id = takeDownTarget:GetAttribute("Piece") :: string
		local recipe = recipeById[id]
		local pieceName = recipe and recipe.Name or id
		if isTouch then
			takeDownBtn.Text = "Pick up " .. pieceName
			takeDownBtn.Size = UDim2.fromOffset(0, 34)
			takeDownBtn.BackgroundTransparency = 0.1
			takeDownBtn.Active = true
			takeDownStroke.Enabled = true
		else
			local key = device == Enum.PreferredInput.Gamepad and "R3" or "H"
			takeDownBtn.Text = key .. "  Pick up " .. pieceName
			takeDownBtn.Size = UDim2.fromOffset(0, 20)
			takeDownBtn.BackgroundTransparency = 1
			takeDownBtn.Active = false
			takeDownStroke.Enabled = false
		end
		takeDownBtn.Visible = true
	else
		takeDownBtn.Visible = false
	end
	refreshImprove()
end

local startBuilding: (id: string) -> ()
local stopBuilding: () -> ()

local function refreshChips()
	for _, btn in chipButtons do
		btn:Destroy()
	end
	table.clear(chipButtons)

	local owned = getOwnedIds()
	for index, id in owned do
		local recipe = recipeById[id]
		local count = getKitCount(id)
		local isActive = activeId == id

		local chip = Instance.new("TextButton")
		chip.Name = id
		chip.LayoutOrder = index
		chip.Size = UDim2.fromOffset(0, 30)
		chip.AutomaticSize = Enum.AutomaticSize.X
		chip.BackgroundColor3 = COLOR_CARD
		chip.BackgroundTransparency = 0.1
		chip.Font = FONT_BODY
		chip.Text = (recipe and recipe.Name or id) .. " x" .. count
		chip.TextSize = 14
		chip.TextColor3 = isActive and COLOR_EMBER or COLOR_TEXT
		chip.AutoButtonColor = false
		chip.Parent = chipsFrame

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.Parent = chip

		addCornerAndStroke(chip, isActive and COLOR_EMBER or COLOR_BORDER)

		chip.Activated:Connect(function()
			if activeId == id then
				stopBuilding()
			else
				startBuilding(id)
			end
		end)
		table.insert(chipButtons, chip)
	end
end

local function refreshUi()
	root.Visible = canBuild()
	refreshChips()
	refreshStatusUi()
end

-- Ghost management
local function clearGhost()
	if ghostModel then
		ghostModel:Destroy()
		ghostModel = nil
	end
	if ghostRing then
		ghostRing:Destroy()
		ghostRing = nil
	end
	table.clear(ghostParts)
	ghostId = nil
	ghostCurrentCFrame = nil
	lastAimPos = nil
	lastOk = false
	lastReason = nil
end

local function rebuildGhost(id: string)
	clearGhost()
	ghostId = id

	local model = Building.make(id)
	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.CanCollide = false
			desc.CanQuery = false
			desc.CanTouch = false
			desc.CastShadow = false
			if desc.Transparency < 1 then
				desc.Transparency = 0.4
				table.insert(ghostParts, desc)
			end
			-- Without its texture the whole piece takes the green or red colour
			if desc:IsA("MeshPart") then
				desc.TextureID = ""
			end
			desc.Material = Enum.Material.SmoothPlastic
		elseif desc:IsA("Light") or desc:IsA("Fire") then
			desc.Enabled = false
		elseif desc:IsA("ProximityPrompt") or desc:IsA("SurfaceAppearance") then
			desc:Destroy()
		end
	end

	ghostModel = model

	local radius = Building.Lights[id]
	if radius then
		local ring = Instance.new("Part")
		ring.Name = "LightRing"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.1, radius * 2, radius * 2)
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.Material = Enum.Material.Neon
		ring.Color = COLOR_EMBER
		ring.Transparency = 0.85
		ghostRing = ring
	end
end

-- Aiming
local function getRaycastFilter(): { Instance }
	local filter: { Instance } = { ghostFolder }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(filter, other.Character)
		end
	end
	for _, folderName in { "Built", "Enemies", "GroundItems" } do
		local folder = workspace:FindFirstChild(folderName)
		if folder then
			table.insert(filter, folder)
		end
	end
	return filter
end

local function aimPosition(rootPart: BasePart): Vector3
	local charPos = rootPart.Position
	local device = UserInputService.PreferredInput
	local camera = workspace.CurrentCamera

	if device == Enum.PreferredInput.KeyboardAndMouse and camera then
		local mouseLoc = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.RespectCanCollide = true
		params.FilterDescendantsInstances = getRaycastFilter()

		local result = workspace:Raycast(ray.Origin, ray.Direction * RAY_RANGE, params)
		if result then
			local hitPos = result.Position
			local flatOffset = Vector3.new(hitPos.X - charPos.X, 0, hitPos.Z - charPos.Z)
			local maxReach = Building.Reach - 1
			if flatOffset.Magnitude > maxReach then
				flatOffset = flatOffset.Unit * maxReach
				hitPos = Vector3.new(charPos.X + flatOffset.X, hitPos.Y, charPos.Z + flatOffset.Z)
			end
			return hitPos
		end
	end

	return charPos + getFlatCameraLook() * FALLBACK_DIST
end

local function updateGhost(dt: number)
	if not activeId or not canBuild() then
		stopBuilding()
		return
	end
	local rootPart = getRootPart()
	if not rootPart then
		stopBuilding()
		return
	end
	if ghostId ~= activeId or not ghostModel then
		rebuildGhost(activeId)
	end
	if not ghostModel then
		return
	end

	local aimPos = aimPosition(rootPart)
	local targetCf, ok, reason = Building.find(activeId, aimPos, turn or 0)

	if not ghostCurrentCFrame then
		ghostCurrentCFrame = targetCf
	else
		local alpha = 1 - math.exp(-dt / LERP_TIME)
		ghostCurrentCFrame = ghostCurrentCFrame:Lerp(targetCf, alpha)
	end

	ghostModel:PivotTo(ghostCurrentCFrame)
	if ghostModel.Parent ~= ghostFolder then
		ghostModel.Parent = ghostFolder
	end

	if ghostRing then
		local pos = ghostCurrentCFrame.Position
		ghostRing.CFrame = CFrame.new(pos.X, pos.Y + 0.05, pos.Z) * CFrame.Angles(0, 0, math.pi / 2)
		if ghostRing.Parent ~= ghostFolder then
			ghostRing.Parent = ghostFolder
		end
	end

	local color = ok and COLOR_GOOD or COLOR_GHOST_BAD
	for _, part in ghostParts do
		part.Color = color
	end

	local statusChanged = ok ~= lastOk or reason ~= lastReason
	lastAimPos = aimPos
	lastOk = ok
	lastReason = reason
	if statusChanged then
		refreshStatusUi()
	end
end

-- Take down
local function setTakeDownTarget(model: Model?)
	if takeDownTarget == model then
		return
	end
	takeDownTarget = model
	takeDownBox.Adornee = model
	refreshStatusUi()
end

local function findTakeDownTarget(): Model?
	if activeId or not canBuild() or player:GetAttribute("Own_Hammer") ~= true or player:GetAttribute("Mount") or player:GetAttribute("Inside") then
		return nil
	end
	local built = workspace:FindFirstChild("Built")
	local rootPart = getRootPart()
	if not built or not rootPart then
		return nil
	end

	local charPos = rootPart.Position
	local forward = rootPart.CFrame.LookVector
	local flatForward = Vector3.new(forward.X, 0, forward.Z)
	if flatForward.Magnitude > 1e-4 then
		flatForward = flatForward.Unit
	end

	local bestModel: Model? = nil
	local bestDist = TAKEDOWN_RANGE
	for _, child in built:GetChildren() do
		if child:IsA("Model") and typeof(child:GetAttribute("Piece")) == "string" then
			local offset = child:GetPivot().Position - charPos
			local dist = offset.Magnitude
			if dist <= bestDist then
				local flatOffset = Vector3.new(offset.X, 0, offset.Z)
				local inFront = flatOffset.Magnitude <= 0.01 or flatOffset.Unit:Dot(flatForward) > 0
				if inFront then
					bestDist = dist
					bestModel = child
				end
			end
		end
	end
	return bestModel
end

local function performTakeDown()
	if activeId or not canBuild() or player:GetAttribute("Own_Hammer") ~= true or not takeDownTarget then
		return
	end
	if takeDownTarget and takeDownTarget.Parent then
		action:FireServer("TakeDown", takeDownTarget)
		setTakeDownTarget(nil)
	end
end

local function performImprove()
	if not activeId and canBuild() and improveBtn.Visible and takeDownTarget and takeDownTarget.Parent then
		action:FireServer("Improve", takeDownTarget)
	end
end

-- Build actions
local buildingContext: InputContext

stopBuilding = function()
	if not activeId then
		return
	end
	activeId = nil
	turn = nil
	player:SetAttribute("Building", nil)
	buildingContext.Enabled = false
	if renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end
	clearGhost()
	refreshUi()
end

startBuilding = function(id: string)
	if not canBuild() or getKitCount(id) <= 0 or not getRootPart() then
		return
	end
	if turn == nil then
		turn = startingTurn()
	end
	activeId = id
	player:SetAttribute("Building", true)
	buildingContext.Enabled = true
	setTakeDownTarget(nil)

	if ghostId ~= id then
		rebuildGhost(id)
	end
	if not renderConn then
		renderConn = RunService.RenderStepped:Connect(updateGhost)
	end
	refreshUi()
end

local function cycleOrStart()
	if not canBuild() then
		return
	end
	local owned = getOwnedIds()
	if #owned == 0 then
		return
	end
	if not activeId then
		startBuilding(owned[1])
		return
	end
	local currentIndex = table.find(owned, activeId) or 0
	local nextId = owned[(currentIndex % #owned) + 1]
	if nextId ~= activeId then
		startBuilding(nextId)
	end
end

local function turnPiece()
	if activeId and turn ~= nil then
		turn += TURN_STEP
	end
end

local function placePiece()
	if not activeId or not lastOk or not lastAimPos or not canBuild() then
		return
	end
	if getKitCount(activeId) <= 0 then
		stopBuilding()
		return
	end
	local now = os.clock()
	if now - lastPlaceTime < PLACE_COOLDOWN then
		return
	end
	lastPlaceTime = now
	action:FireServer("Place", {
		Id = activeId,
		Position = lastAimPos,
		Turn = turn,
	})
end

-- Input Action System
local function bind(parent: InputContext, name: string, keys: { Enum.KeyCode }, callback: () -> ())
	local input = Instance.new("InputAction")
	input.Name = name
	input.Type = Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = input
	end
	input.Pressed:Connect(callback)
	input.Parent = parent
end

local K = Enum.KeyCode

local buildContext = Instance.new("InputContext")
buildContext.Name = "GrimwatchBuild"
bind(buildContext, "StartOrNext", { K.G, K.ButtonR1 }, cycleOrStart)
bind(buildContext, "TakeDown", { K.H, K.ButtonR3 }, performTakeDown)
bind(buildContext, "Improve", { K.J, K.ButtonB }, performImprove)
buildContext.Parent = ReplicatedStorage

buildingContext = Instance.new("InputContext")
buildingContext.Name = "GrimwatchBuilding"
buildingContext.Enabled = false
buildingContext.Priority = 2000
buildingContext.Sink = true
bind(buildingContext, "Place", { K.MouseLeftButton, K.ButtonR2 }, function()
	if not mouseOverButton() then
		placePiece()
	end
end)
bind(buildingContext, "Turn", { K.R, K.ButtonL2 }, turnPiece)
bind(buildingContext, "Stop", { K.X, K.ButtonB }, stopBuilding)
buildingContext.Parent = ReplicatedStorage

turnBtn.Activated:Connect(turnPiece)
placeBtn.Activated:Connect(placePiece)
stopBtn.Activated:Connect(stopBuilding)
nextBtn.Activated:Connect(cycleOrStart)
player:GetAttributeChangedSignal("BuildToggle"):Connect(cycleOrStart)
takeDownBtn.Activated:Connect(function()
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		performTakeDown()
	end
end)

improveBtn.Activated:Connect(function()
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		performImprove()
	end
end)

-- State listeners
player.AttributeChanged:Connect(function(attrName: string)
	if attrName == "Status" then
		if not canBuild() then
			stopBuilding()
		end
		refreshUi()
	elseif attrName == "Own_Hammer" then
		setTakeDownTarget(findTakeDownTarget())
		refreshStatusUi()
	elseif string.sub(attrName, 1, 4) == "Kit_" then
		if activeId and getKitCount(activeId) <= 0 then
			stopBuilding()
		else
			refreshUi()
		end
	end
end)

runState:GetAttributeChangedSignal("Phase"):Connect(function()
	if not canBuild() then
		stopBuilding()
	end
	refreshUi()
end)

player.CharacterRemoving:Connect(stopBuilding)

ProximityPromptService.PromptTriggered:Connect(function(prompt, triggeringPlayer)
	if triggeringPlayer == player and prompt.Name == "CraftPrompt" then
		stopBuilding()
	end
end)

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	updateScale()
	refreshStatusUi()
end)

refreshUi()

task.spawn(function()
	while true do
		task.wait(TAKEDOWN_RATE)
		setTakeDownTarget(findTakeDownTarget())
		refreshImprove() -- its health may have changed
	end
end)
