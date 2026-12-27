-- The Craft Table menu: table upgrades and recipes by level. Made by Antigravity.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local runState = ReplicatedStorage:WaitForChild("RunState")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local actionRemote = remotes:WaitForChild("Action")
local configModule = ReplicatedStorage:WaitForChild("Config")
local Config = require(configModule)
local Building = require(ReplicatedStorage:WaitForChild("Building"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))

local PANEL_WIDTH = 460
local PANEL_HEIGHT = 340
local MAX_DISTANCE = 20
local MAX_TABLE_LEVEL = 5
local ICON = 48

local COLOR_PANEL = Color3.fromRGB(16, 14, 18)
local COLOR_CARD = Color3.fromRGB(26, 22, 28)
local COLOR_BORDER = Color3.fromRGB(92, 74, 50)
local COLOR_TEXT = Color3.fromRGB(232, 220, 196)
local COLOR_DIM = Color3.fromRGB(148, 138, 122)
local COLOR_EMBER = Color3.fromRGB(240, 142, 52)
local COLOR_SHORT = Color3.fromRGB(255, 92, 80)
local COLOR_GOOD = Color3.fromRGB(92, 174, 102)

local CORNER_RADIUS = UDim.new(0, 6)
local ROMAN_NUMERALS = { "I", "II", "III", "IV", "V" }

local function toRoman(level: number): string
	return ROMAN_NUMERALS[level] or tostring(level)
end

local function getNumberAttr(instance: Instance, attrName: string, defaultValue: number): number
	local value = instance:GetAttribute(attrName)
	if typeof(value) == "number" then
		return value
	end
	return defaultValue
end

local function getItemName(itemId: string): string
	local items = Config.Items
	if items and items[itemId] and items[itemId].Name then
		return items[itemId].Name
	end
	return itemId
end

local function getOrderedCostKeys(cost: { [string]: number }): { string }
	local keys = {}
	local seen = {}

	if Config.ItemOrder then
		for _, itemId in Config.ItemOrder do
			if cost[itemId] ~= nil then
				table.insert(keys, itemId)
				seen[itemId] = true
			end
		end
	end

	local extra = {}
	for itemId in cost do
		if not seen[itemId] then
			table.insert(extra, itemId)
		end
	end
	table.sort(extra)
	for _, itemId in extra do
		table.insert(keys, itemId)
	end

	return keys
end

-- The own bag counts as well as the stockpile, just as on the server (State.pay)
local function owned(itemId: string): number
	return getNumberAttr(runState, "Stock_" .. itemId, 0) + getNumberAttr(localPlayer, "Inv_" .. itemId, 0)
end

local function canAfford(cost: { [string]: number }): boolean
	for itemId, need in cost do
		local have = owned(itemId)
		if have < need then
			return false
		end
	end
	return true
end

local function getPromptPosition(prompt: ProximityPrompt): Vector3?
	local parent = prompt.Parent
	if not parent then
		return nil
	end
	if parent:IsA("Attachment") then
		return parent.WorldPosition
	elseif parent:IsA("BasePart") then
		return parent.Position
	elseif parent:IsA("Model") then
		return parent:GetPivot().Position
	end
	local ancestorPart = prompt:FindFirstAncestorWhichIsA("BasePart")
	if ancestorPart then
		return ancestorPart.Position
	end
	return nil
end

local function addCorner(parent: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = CORNER_RADIUS
	corner.Parent = parent
end

local function addStroke(parent: GuiObject, color: Color3): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = color
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function addPadding(parent: Instance, left: number, right: number, top: number, bottom: number)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, left)
	padding.PaddingRight = UDim.new(0, right)
	padding.PaddingTop = UDim.new(0, top)
	padding.PaddingBottom = UDim.new(0, bottom)
	padding.Parent = parent
end

-- Build ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CraftTableGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 5
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT)
panel.BackgroundColor3 = COLOR_PANEL
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = screenGui
addCorner(panel)
addStroke(panel, COLOR_BORDER)
addPadding(panel, 12, 12, 10, 10)

local uiScale = Instance.new("UIScale")
uiScale.Name = "UIScale"
uiScale.Parent = panel

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 56)
header.BackgroundTransparency = 1
header.Parent = panel

local titleGroup = Instance.new("Frame")
titleGroup.Name = "TitleGroup"
titleGroup.Size = UDim2.new(1, -80, 0, 34)
titleGroup.BackgroundTransparency = 1
titleGroup.Parent = header

local titleLayout = Instance.new("UIListLayout")
titleLayout.FillDirection = Enum.FillDirection.Horizontal
titleLayout.VerticalAlignment = Enum.VerticalAlignment.Center
titleLayout.SortOrder = Enum.SortOrder.LayoutOrder
titleLayout.Padding = UDim.new(0, 10)
titleLayout.Parent = titleGroup

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.LayoutOrder = 1
titleLabel.AutomaticSize = Enum.AutomaticSize.X
titleLabel.Size = UDim2.fromOffset(0, 32)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.Fondamento
titleLabel.Text = "Craft Table"
titleLabel.TextSize = 24
titleLabel.TextColor3 = COLOR_TEXT
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleGroup

local levelLabel = Instance.new("TextLabel")
levelLabel.Name = "TableLevel"
levelLabel.LayoutOrder = 2
levelLabel.AutomaticSize = Enum.AutomaticSize.X
levelLabel.Size = UDim2.fromOffset(0, 28)
levelLabel.BackgroundTransparency = 1
levelLabel.Font = Enum.Font.Fondamento
levelLabel.Text = "Level I"
levelLabel.TextSize = 18
levelLabel.TextColor3 = COLOR_EMBER
levelLabel.TextXAlignment = Enum.TextXAlignment.Left
levelLabel.Parent = titleGroup

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.fromScale(1, 0)
closeButton.Size = UDim2.fromOffset(72, 34)
closeButton.BackgroundColor3 = COLOR_CARD
closeButton.BorderSizePixel = 0
closeButton.Font = Enum.Font.GothamMedium
closeButton.Text = "X"
closeButton.TextSize = 14
closeButton.TextColor3 = COLOR_TEXT
closeButton.AutoButtonColor = true
closeButton.Parent = header
addCorner(closeButton)
addStroke(closeButton, COLOR_BORDER)

local stockpileLabel = Instance.new("TextLabel")
stockpileLabel.Name = "Stockpile"
stockpileLabel.Position = UDim2.fromOffset(0, 36)
stockpileLabel.Size = UDim2.new(1, 0, 0, 18)
stockpileLabel.BackgroundTransparency = 1
stockpileLabel.Font = Enum.Font.GothamMedium
stockpileLabel.Text = ""
stockpileLabel.TextSize = 12
stockpileLabel.TextColor3 = COLOR_DIM
stockpileLabel.TextXAlignment = Enum.TextXAlignment.Left
stockpileLabel.TextTruncate = Enum.TextTruncate.AtEnd
stockpileLabel.Parent = header

local divider = Instance.new("Frame")
divider.Name = "Divider"
divider.Position = UDim2.fromOffset(0, 58)
divider.Size = UDim2.new(1, 0, 0, 1)
divider.BackgroundColor3 = COLOR_BORDER
divider.BorderSizePixel = 0
divider.Parent = panel

local contentScroll = Instance.new("ScrollingFrame")
contentScroll.Name = "ContentScroll"
contentScroll.Position = UDim2.fromOffset(0, 64)
contentScroll.Size = UDim2.new(1, 0, 1, -64)
contentScroll.BackgroundTransparency = 1
contentScroll.BorderSizePixel = 0
contentScroll.ScrollBarThickness = 6
contentScroll.ScrollBarImageColor3 = COLOR_BORDER
contentScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
contentScroll.CanvasSize = UDim2.fromScale(0, 0)
contentScroll.ScrollingDirection = Enum.ScrollingDirection.Y
contentScroll.Parent = panel

local contentLayout = Instance.new("UIListLayout")
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Padding = UDim.new(0, 8)
contentLayout.Parent = contentScroll
addPadding(contentScroll, 0, 10, 2, 4)

-- Responsive scaling (667x375 up to 1920x1080, max 1.4)
local viewportConn: RBXScriptConnection? = nil

local function updateScale()
	local camera = Workspace.CurrentCamera
	local viewportSize = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local fitX = (viewportSize.X - 24) / PANEL_WIDTH
	local fitY = (viewportSize.Y - 24) / PANEL_HEIGHT
	local fitScale = math.min(fitX, fitY)
	local desired = math.clamp(viewportSize.Y / 680, 0.9, 1.4)
	local scale = math.clamp(math.min(fitScale, desired), 0.5, 1.4)
	local width = PANEL_WIDTH
	if viewportSize.Y < 500 then
		-- A phone: readable text in a wider, lower panel. The list scrolls
		scale = 0.95
		width = math.min(560, (viewportSize.X - 24) / scale)
	end
	uiScale.Scale = scale
	panel.Size = UDim2.fromOffset(width, math.min(PANEL_HEIGHT, (screenGui.AbsoluteSize.Y - 12) / scale))
end

local function bindCamera()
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

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
bindCamera()

-- State
local isOpen = false
local activePrompt: ProximityPrompt? = nil
local refreshScheduled = false
local refreshGeneration = 0

local function canStayOpen(): boolean
	if localPlayer:GetAttribute("Status") ~= "Alive" then
		return false
	end

	local phase = runState:GetAttribute("Phase")
	if phase ~= "Day" and phase ~= "Night" then
		return false
	end

	local prompt = activePrompt
	if not prompt or not prompt.Parent then
		return false
	end

	local promptPos = getPromptPosition(prompt)
	if not promptPos then
		return false
	end

	local character = localPlayer.Character
	if not character then
		return false
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		root = character.PrimaryPart
	end
	if not root then
		return false
	end

	local dx = root.Position.X - promptPos.X
	local dz = root.Position.Z - promptPos.Z
	if (dx * dx + dz * dz) > (MAX_DISTANCE * MAX_DISTANCE) then
		return false
	end

	return true
end

local function closeMenu()
	if not isOpen then
		return
	end
	isOpen = false
	activePrompt = nil
	panel.Visible = false
end

-- A small picture of everything on the list. Each is made once, a few in every frame, and kept,
-- because the list is built anew whenever the stockpile changes
local icons: { [string]: Frame } = {}
local waiting: { string } = {}

local function drawIcons()
	while #waiting > 0 do
		for _ = 1, 3 do
			local id = table.remove(waiting, 1)
			if id then
				ItemLook.picture(icons[id], if Building.isPiece(id) then Building.make(id) else id)
			end
		end
		RunService.Heartbeat:Wait()
	end
end

local function placeIcon(card: Frame, id: string, dimmed: boolean)
	local icon = icons[id]
	if not icon then
		icon = Instance.new("Frame")
		icon.Name = "Icon"
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromScale(0, 0.5)
		icon.Size = UDim2.fromOffset(ICON, ICON)
		icon.BackgroundColor3 = COLOR_PANEL
		icon.BorderSizePixel = 0
		addCorner(icon)
		icons[id] = icon
		table.insert(waiting, id)
		if #waiting == 1 then
			task.defer(drawIcons)
		end
	end
	icon.Parent = card
	local picture = icon:FindFirstChildOfClass("ViewportFrame")
	if picture then
		picture.ImageTransparency = if dimmed then 0.6 else 0
	else
		icon.ChildAdded:Once(function(child)
			if child:IsA("ViewportFrame") then
				child.ImageTransparency = if dimmed then 0.6 else 0
			end
		end)
	end
end

local function createCardFrame(layoutOrder: number, highlighted: boolean): (Frame, Frame)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, 0, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = COLOR_CARD
	card.BorderSizePixel = 0
	card.LayoutOrder = layoutOrder
	card.Parent = contentScroll
	addCorner(card)
	addStroke(card, if highlighted then COLOR_EMBER else COLOR_BORDER)
	addPadding(card, 10, 10, 8, 8)

	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MinSize = Vector2.new(0, ICON + 16)
	sizeConstraint.Parent = card

	local infoCol = Instance.new("Frame")
	infoCol.Name = "InfoCol"
	infoCol.Position = UDim2.fromOffset(ICON + 10, 0)
	infoCol.Size = UDim2.new(1, -94 - ICON - 10, 0, 0)
	infoCol.AutomaticSize = Enum.AutomaticSize.Y
	infoCol.BackgroundTransparency = 1
	infoCol.Parent = card

	local infoLayout = Instance.new("UIListLayout")
	infoLayout.SortOrder = Enum.SortOrder.LayoutOrder
	infoLayout.Padding = UDim.new(0, 3)
	infoLayout.Parent = infoCol

	return card, infoCol
end

local function createCostRow(parent: Frame, cost: { [string]: number }, isDimmed: boolean, layoutOrder: number)
	local costRow = Instance.new("Frame")
	costRow.Name = "Costs"
	costRow.LayoutOrder = layoutOrder
	costRow.Size = UDim2.new(1, 0, 0, 0)
	costRow.AutomaticSize = Enum.AutomaticSize.Y
	costRow.BackgroundTransparency = 1
	costRow.Parent = parent

	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.Wraps = true
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Padding = UDim.new(0, 10)
	rowLayout.Parent = costRow

	for index, itemId in getOrderedCostKeys(cost) do
		local need = cost[itemId]
		local have = owned(itemId)
		local costLabel = Instance.new("TextLabel")
		costLabel.Name = itemId
		costLabel.LayoutOrder = index
		costLabel.AutomaticSize = Enum.AutomaticSize.XY
		costLabel.Size = UDim2.fromOffset(0, 0)
		costLabel.BackgroundTransparency = 1
		costLabel.Font = Enum.Font.GothamMedium
		costLabel.TextSize = 12
		costLabel.Text = string.format("%s %d/%d", getItemName(itemId), have, need)
		if have < need then
			costLabel.TextColor3 = COLOR_SHORT
		elseif isDimmed then
			costLabel.TextColor3 = COLOR_DIM
		else
			costLabel.TextColor3 = COLOR_GOOD
		end
		costLabel.Parent = costRow
	end
end

local function createActionButton(card: Frame, text: string, enabled: boolean, onActivate: () -> ())
	local button = Instance.new("TextButton")
	button.Name = "ActionButton"
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, 0, 0.5, 0)
	button.Size = UDim2.fromOffset(84, 34)
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 13
	button.Text = text
	button.Active = enabled
	button.AutoButtonColor = enabled

	if enabled then
		button.BackgroundColor3 = COLOR_EMBER
		button.TextColor3 = COLOR_PANEL
		addStroke(button, COLOR_EMBER)
	else
		button.BackgroundColor3 = COLOR_PANEL
		button.TextColor3 = COLOR_DIM
		addStroke(button, COLOR_BORDER)
	end

	addCorner(button)
	button.Parent = card

	button.Activated:Connect(function()
		if enabled and isOpen then
			onActivate()
		end
	end)
end

local function createStatusBadge(card: Frame, text: string, color: Color3)
	local label = Instance.new("TextLabel")
	label.Name = "StatusBadge"
	label.AnchorPoint = Vector2.new(1, 0.5)
	label.Position = UDim2.new(1, 0, 0.5, 0)
	label.Size = UDim2.fromOffset(84, 34)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 13
	label.Text = text
	label.TextColor3 = color
	label.Parent = card
end

local function createTitleRow(infoCol: Frame, titleText: string, titleColor: Color3, suffixText: string?)
	local titleRow = Instance.new("Frame")
	titleRow.Name = "TitleRow"
	titleRow.LayoutOrder = 1
	titleRow.Size = UDim2.new(1, 0, 0, 0)
	titleRow.AutomaticSize = Enum.AutomaticSize.Y
	titleRow.BackgroundTransparency = 1
	titleRow.Parent = infoCol

	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rowLayout.Wraps = true
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Padding = UDim.new(0, 8)
	rowLayout.Parent = titleRow

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "Name"
	nameLabel.LayoutOrder = 1
	nameLabel.AutomaticSize = Enum.AutomaticSize.XY
	nameLabel.Size = UDim2.fromOffset(0, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.Fondamento
	nameLabel.TextSize = 17
	nameLabel.Text = titleText
	nameLabel.TextColor3 = titleColor
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = titleRow

	if suffixText and suffixText ~= "" then
		local suffixLabel = Instance.new("TextLabel")
		suffixLabel.Name = "Suffix"
		suffixLabel.LayoutOrder = 2
		suffixLabel.AutomaticSize = Enum.AutomaticSize.XY
		suffixLabel.Size = UDim2.fromOffset(0, 0)
		suffixLabel.BackgroundTransparency = 1
		suffixLabel.Font = Enum.Font.GothamMedium
		suffixLabel.TextSize = 12
		suffixLabel.Text = suffixText
		suffixLabel.TextColor3 = COLOR_DIM
		suffixLabel.TextXAlignment = Enum.TextXAlignment.Left
		suffixLabel.Parent = titleRow
	end
end

local function createDescLabel(infoCol: Frame, text: string)
	local descLabel = Instance.new("TextLabel")
	descLabel.Name = "Info"
	descLabel.LayoutOrder = 2
	descLabel.Size = UDim2.new(1, 0, 0, 0)
	descLabel.AutomaticSize = Enum.AutomaticSize.Y
	descLabel.BackgroundTransparency = 1
	descLabel.Font = Enum.Font.GothamMedium
	descLabel.TextSize = 12
	descLabel.Text = text
	descLabel.TextColor3 = COLOR_DIM
	descLabel.TextWrapped = true
	descLabel.TextXAlignment = Enum.TextXAlignment.Left
	descLabel.Parent = infoCol
end

local function isRecipeVisible(recipe: { [string]: any }): boolean
	if recipe.Kind == "Gear" then
		if localPlayer:GetAttribute("Own_" .. recipe.Id) == true then
			return false
		end
		if recipe.After ~= nil and localPlayer:GetAttribute("Own_" .. recipe.After) ~= true then
			return false
		end
	end
	return true
end

local function refreshUI()
	if not isOpen then
		return
	end
	if not canStayOpen() then
		closeMenu()
		return
	end

	refreshGeneration += 1
	local currentGen = refreshGeneration
	local savedCanvasPos = contentScroll.CanvasPosition

	local tableLevel = math.clamp(math.floor(getNumberAttr(runState, "TableLevel", 1)), 1, MAX_TABLE_LEVEL)
	levelLabel.Text = "Level " .. toRoman(tableLevel)

	local stockParts = {}
	if Config.StockItems then
		for _, itemId in Config.StockItems do
			local count = owned(itemId)
			if count > 0 then
				table.insert(stockParts, string.format("%s %d", getItemName(itemId), count))
			end
		end
	end
	stockpileLabel.Text = if #stockParts > 0 then "Bag and stockpile:  " .. table.concat(stockParts, "  ·  ") else "Nothing in your bag or the stockpile yet"

	for _, icon in icons do
		icon.Parent = nil
	end
	for _, child in contentScroll:GetChildren() do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	-- Upgrade card (hidden at level 5)
	local nextLevel = tableLevel + 1
	local upgradeCost = if Config.TableUpgrades then Config.TableUpgrades[nextLevel] else nil
	if tableLevel < MAX_TABLE_LEVEL and upgradeCost then
		local unlockNames = {}
		if Config.Recipes then
			for _, recipe in Config.Recipes do
				if recipe.Level == nextLevel then
					table.insert(unlockNames, recipe.Name)
				end
			end
		end

		local card, infoCol = createCardFrame(nextOrder(), true)
		placeIcon(card, "Table", false)
		createTitleRow(infoCol, "Upgrade to level " .. toRoman(nextLevel), COLOR_EMBER, nil)
		local unlockText = if #unlockNames > 0
			then string.format("Unlocks %s, %s and %d more", unlockNames[1], unlockNames[2] or "", math.max(#unlockNames - 2, 0))
			else "Unlocks higher tier recipes"
		createDescLabel(infoCol, unlockText)
		createCostRow(infoCol, upgradeCost, false, 3)

		local affordable = canAfford(upgradeCost)
		createActionButton(card, "Upgrade", affordable, function()
			if canAfford(upgradeCost) then
				actionRemote:FireServer("UpgradeTable")
			end
		end)
	end

	-- Group visible recipes by level in Config order
	local levelOrder = {}
	local recipesByLevel = {}
	if Config.Recipes then
		for _, recipe in Config.Recipes do
			if isRecipeVisible(recipe) then
				local lvl = recipe.Level or 1
				if not recipesByLevel[lvl] then
					recipesByLevel[lvl] = {}
					table.insert(levelOrder, lvl)
				end
				table.insert(recipesByLevel[lvl], recipe)
			end
		end
	end

	for _, lvl in levelOrder do
		local heading = Instance.new("TextLabel")
		heading.Name = "HeadingLevel" .. tostring(lvl)
		heading.LayoutOrder = nextOrder()
		heading.Size = UDim2.new(1, 0, 0, 22)
		heading.BackgroundTransparency = 1
		heading.Font = Enum.Font.Fondamento
		heading.TextSize = 15
		heading.Text = "Level " .. toRoman(lvl)
		heading.TextColor3 = if lvl > tableLevel then COLOR_DIM else COLOR_TEXT
		heading.TextXAlignment = Enum.TextXAlignment.Left
		heading.Parent = contentScroll
		addPadding(heading, 2, 0, 4, 0)

		for _, recipe in recipesByLevel[lvl] do
			local isLocked = lvl > tableLevel
			local card, infoCol = createCardFrame(nextOrder(), false)
			placeIcon(card, recipe.Id, isLocked)

			local suffixText: string? = nil
			local isBuiltMax = false
			if recipe.Max then
				local builtCount = getNumberAttr(runState, "Built_" .. recipe.Id, 0)
				local maxCount = recipe.Max or 1
				if maxCount > 1 then
					suffixText = string.format("%d/%d", builtCount, maxCount)
				end
				if builtCount >= maxCount then
					isBuiltMax = true
				end
			end
			if recipe.Kind == "Kit" or recipe.Kind == "Place" then
				local kitCount = getNumberAttr(localPlayer, (Config.Items[recipe.Id] and "Inv_" or "Kit_") .. recipe.Id, 0)
				if kitCount > 0 then
					suffixText = (suffixText and suffixText .. "  ·  " or "") .. string.format("You have %d", kitCount)
				end
			end

			createTitleRow(infoCol, recipe.Name, if isLocked then COLOR_DIM else COLOR_TEXT, suffixText)
			createDescLabel(infoCol, recipe.Info or "")
			createCostRow(infoCol, recipe.Cost or {}, isLocked, 3)

			if isLocked then
				createStatusBadge(card, "Locked", COLOR_DIM)
			elseif isBuiltMax then
				createStatusBadge(card, "Built", COLOR_GOOD)
			else
				local recipeCost = recipe.Cost or {}
				local affordable = canAfford(recipeCost)
				createActionButton(card, "Craft", affordable, function()
					local currentLevel = math.clamp(math.floor(getNumberAttr(runState, "TableLevel", 1)), 1, MAX_TABLE_LEVEL)
					if lvl <= currentLevel and canAfford(recipeCost) then
						actionRemote:FireServer("Craft", recipe.Id)
					end
				end)
			end
		end
	end

	task.defer(function()
		if isOpen and refreshGeneration == currentGen then
			contentScroll.CanvasPosition = savedCanvasPos
		end
	end)
end

local function scheduleRefresh()
	if not isOpen or refreshScheduled then
		return
	end
	refreshScheduled = true
	task.defer(function()
		refreshScheduled = false
		if isOpen then
			refreshUI()
		end
	end)
end

local function openMenu(prompt: ProximityPrompt)
	activePrompt = prompt
	if not canStayOpen() then
		activePrompt = nil
		return
	end
	isOpen = true
	contentScroll.CanvasPosition = Vector2.zero
	panel.Visible = true
	refreshUI()
end

-- Interactions & Signals
closeButton.Activated:Connect(closeMenu)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, playerWhoTriggered: Player)
	if playerWhoTriggered ~= localPlayer then
		return
	end
	if prompt.Name ~= "CraftPrompt" then
		return
	end
	if isOpen then
		closeMenu()
	else
		openMenu(prompt)
	end
end)

runState.AttributeChanged:Connect(function(attrName: string)
	if not isOpen then
		return
	end
	if attrName == "Phase" then
		if not canStayOpen() then
			closeMenu()
		end
		return
	end
	if attrName == "TableLevel" or string.sub(attrName, 1, 6) == "Stock_" or string.sub(attrName, 1, 6) == "Built_" then
		scheduleRefresh()
	end
end)

localPlayer.AttributeChanged:Connect(function(attrName: string)
	if not isOpen then
		return
	end
	if attrName == "Status" then
		if not canStayOpen() then
			closeMenu()
		end
		return
	end
	if string.sub(attrName, 1, 4) == "Own_" or string.sub(attrName, 1, 4) == "Kit_" or string.sub(attrName, 1, 4) == "Inv_" then
		scheduleRefresh()
	end
end)

RunService.Heartbeat:Connect(function()
	if isOpen and not canStayOpen() then
		closeMenu()
	end
end)
