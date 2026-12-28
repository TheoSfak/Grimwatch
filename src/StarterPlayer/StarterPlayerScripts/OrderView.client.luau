-- The window where a player chooses an order (Config.Orders), the message when one opens, and the line on the
-- end card about the nearest one. The server decides (Profile.luau). Made by Antigravity.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))
local OrderLook = require(ReplicatedStorage:WaitForChild("OrderLook"))
local RunState = ReplicatedStorage:WaitForChild("RunState")
local OrderRemote = ReplicatedStorage:WaitForChild("Order")

local COL_PANEL = Color3.fromRGB(16, 14, 18)
local COL_CARD = Color3.fromRGB(28, 24, 30)
local COL_BORDER = Color3.fromRGB(92, 74, 52)
local COL_TEXT = Color3.fromRGB(232, 220, 196)
local COL_DIM = Color3.fromRGB(150, 140, 124)
local COL_EMBER = Color3.fromRGB(240, 146, 52)
local COL_GOLD = Color3.fromRGB(245, 204, 92)
local COL_GOOD = Color3.fromRGB(126, 200, 120)
local COL_PRICE = Color3.fromRGB(236, 128, 104)

local FONT_TITLE = Enum.Font.Fondamento
local FONT_BODY = Enum.Font.GothamMedium

local ORDERS = Config.Orders
local ORDER_BY_ID = {}
for _, order in ipairs(ORDERS) do
	ORDER_BY_ID[order.Id] = order
end

local unseenOpened = {}
local knownOpenSet = {}
local hasLoadedOrders = false
local runOpenedId = nil

local openedQueue = {}
local showingOpened = false

local windowOpen = false
local windowToken = 0
local windowConns = {}
local selectedId = nil
local waitingTake = false
local takeTimeoutThread = nil
local takeAttrConn = nil
local activeTweens = {}

local buttonConns = {}
local nearConns = {}

-- Helpers

local function disconnectList(list)
	for i = #list, 1, -1 do
		list[i]:Disconnect()
		list[i] = nil
	end
end

local function cancelTweens()
	for i = #activeTweens, 1, -1 do
		activeTweens[i]:Cancel()
		activeTweens[i] = nil
	end
end

local function addCorner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius or UDim.new(0, 8)
	corner.Parent = parent
	return corner
end

local function addStroke(parent, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness or 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function clearChildren(parent)
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA("GuiObject") then -- the scale of the screen stays
			child:Destroy()
		end
	end
end

local function getChosenId()
	local val = LocalPlayer:GetAttribute("Order")
	if type(val) == "string" then
		return val
	end
	return ""
end

local function getOpenSet()
	local set = {}
	local raw = LocalPlayer:GetAttribute("Orders")
	if type(raw) == "string" and raw ~= "" then
		for part in string.gmatch(raw, "[^,]+") do
			local id = string.match(part, "^%s*(.-)%s*$")
			if id ~= "" then
				set[id] = true
			end
		end
	end
	return set
end

local function getCounts()
	local counts = {}
	local raw = LocalPlayer:GetAttribute("OrderCounts")
	if type(raw) == "string" and raw ~= "" then
		for key, num in string.gmatch(raw, "([^,=]+)=([^,]+)") do
			local trimmed = string.match(key, "^%s*(.-)%s*$")
			counts[trimmed] = tonumber(num) or 0
		end
	end
	return counts
end

local function hasUnseenOpen(openSet)
	for id, isUnseen in pairs(unseenOpened) do
		if isUnseen and openSet[id] then
			return true
		end
	end
	return false
end

local function makeCrestHolder(parent, id, size, transparency)
	local holder = Instance.new("CanvasGroup")
	holder.Name = "CrestHolder"
	holder.Size = UDim2.fromOffset(size, size)
	holder.BackgroundTransparency = 1
	holder.GroupTransparency = transparency or 0
	holder.Parent = parent

	local crest = OrderLook.crest(holder, id, size)
	if crest then
		crest.AnchorPoint = Vector2.new(0.5, 0.5)
		crest.Position = UDim2.fromScale(0.5, 0.5)
	end
	return holder
end

local function isGamepadLastInput()
	local last = UserInputService:GetLastInputType()
	return last == Enum.UserInputType.Gamepad1
		or last == Enum.UserInputType.Gamepad2
		or last == Enum.UserInputType.Gamepad3
		or last == Enum.UserInputType.Gamepad4
end

-- ScreenGuis

local buttonGui = Instance.new("ScreenGui")
buttonGui.Name = "OrderButton"
buttonGui.IgnoreGuiInset = true
buttonGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
buttonGui.ResetOnSpawn = false
buttonGui.Enabled = false
buttonGui.Parent = PlayerGui

local buttonRoot = Instance.new("Frame")
buttonRoot.Name = "Root"
buttonRoot.Size = UDim2.fromScale(1, 1)
buttonRoot.BackgroundTransparency = 1
buttonRoot.Parent = buttonGui
Screen.fit(buttonGui, buttonRoot)

local ordersGui = Instance.new("ScreenGui")
ordersGui.Name = "Orders"
ordersGui.IgnoreGuiInset = true
ordersGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ordersGui.DisplayOrder = 20
ordersGui.ResetOnSpawn = false
ordersGui.Enabled = false
ordersGui.Parent = PlayerGui

local ordersRoot = Instance.new("Frame")
ordersRoot.Name = "Root"
ordersRoot.Size = UDim2.fromScale(1, 1)
ordersRoot.BackgroundTransparency = 1
ordersRoot.Parent = ordersGui
Screen.fit(ordersGui, ordersRoot)

local openedGui = Instance.new("ScreenGui")
openedGui.Name = "OrderOpened"
openedGui.IgnoreGuiInset = true
openedGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
openedGui.DisplayOrder = 6
openedGui.ResetOnSpawn = false
openedGui.Enabled = false
openedGui.Parent = PlayerGui

local openedRoot = Instance.new("Frame")
openedRoot.Name = "Root"
openedRoot.Size = UDim2.fromScale(1, 1)
openedRoot.BackgroundTransparency = 1
openedRoot.Parent = openedGui
Screen.fit(openedGui, openedRoot)

local nearGui = Instance.new("ScreenGui")
nearGui.Name = "OrderNear"
nearGui.IgnoreGuiInset = true
nearGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
nearGui.DisplayOrder = 60
nearGui.ResetOnSpawn = false
nearGui.Enabled = false
nearGui.Parent = PlayerGui

local nearRoot = Instance.new("Frame")
nearRoot.Name = "Root"
nearRoot.Size = UDim2.fromScale(1, 1)
nearRoot.BackgroundTransparency = 1
nearRoot.Parent = nearGui
Screen.fit(nearGui, nearRoot)

-- Forward declarations

local openWindow
local closeWindow
local refreshWindow

-- 1. Lobby button

local lobbyButton = nil
local lobbyDot = nil

local function updateLobbyButtonVisuals()
	if not lobbyButton then
		return
	end
	local isPhone = Screen.phone(buttonGui)
	lobbyButton.Position = UDim2.fromOffset(12, isPhone and 108 or 134)

	local oldCrest = lobbyButton:FindFirstChild("Crest")
	if oldCrest then
		oldCrest:Destroy()
	end
	local crest = OrderLook.crest(lobbyButton, getChosenId(), 30)
	if crest then
		crest.AnchorPoint = Vector2.new(0.5, 0.5)
		crest.Position = UDim2.fromScale(0.5, 0.5)
	end

	if lobbyDot then
		lobbyDot.Visible = hasUnseenOpen(getOpenSet())
	end
end

local function updateLobbyButtonVisibility()
	local inLobby = RunState:GetAttribute("Phase") == "Lobby"
	if not inLobby then
		disconnectList(buttonConns)
		clearChildren(buttonRoot)
		lobbyButton = nil
		lobbyDot = nil
		buttonGui.Enabled = false
		return
	end

	if not lobbyButton then
		local isPhone = Screen.phone(buttonGui)
		local btn = Instance.new("TextButton")
		btn.Name = "Button"
		btn.Size = UDim2.fromOffset(44, 44)
		btn.Position = UDim2.fromOffset(12, isPhone and 108 or 134)
		btn.BackgroundColor3 = COL_PANEL
		btn.BackgroundTransparency = 0.35
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.Parent = buttonRoot
		addCorner(btn, UDim.new(1, 0))
		addStroke(btn, COL_BORDER, 1)

		local dot = Instance.new("Frame")
		dot.Name = "Dot"
		dot.Size = UDim2.fromOffset(10, 10)
		dot.AnchorPoint = Vector2.new(1, 0)
		dot.Position = UDim2.new(1, 1, 0, -1)
		dot.BackgroundColor3 = COL_GOLD
		dot.ZIndex = 3
		dot.Visible = false
		dot.Parent = btn
		addCorner(dot, UDim.new(1, 0))

		lobbyButton = btn
		lobbyDot = dot

		table.insert(buttonConns, btn.Activated:Connect(function()
			openWindow()
		end))
		table.insert(buttonConns, buttonGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			updateLobbyButtonVisuals()
		end))
	end

	buttonGui.Enabled = true
	updateLobbyButtonVisuals()
end

-- 2. The orders window

local windowRefs = nil

local function pickInitialSelection(openSet, chosenId)
	if chosenId ~= "" and ORDER_BY_ID[chosenId] then
		return chosenId
	end
	for _, order in ipairs(ORDERS) do
		if openSet[order.Id] then
			return order.Id
		end
	end
	return ORDERS[1] and ORDERS[1].Id or ""
end

local function clearTakeWait()
	waitingTake = false
	if takeTimeoutThread then
		task.cancel(takeTimeoutThread)
		takeTimeoutThread = nil
	end
	if takeAttrConn then
		takeAttrConn:Disconnect()
		takeAttrConn = nil
	end
end

local function beginTake(targetId)
	if waitingTake then
		return
	end
	waitingTake = true
	clearTakeWait()
	waitingTake = true

	local startOrder = getChosenId()
	if targetId == startOrder then
		waitingTake = false
		return
	end

	if windowRefs and windowRefs.actionBtn then
		windowRefs.actionBtn.Active = false
	end

	takeAttrConn = LocalPlayer:GetAttributeChangedSignal("Order"):Connect(function()
		clearTakeWait()
		if windowOpen then
			refreshWindow()
		end
	end)

	takeTimeoutThread = task.delay(3, function()
		takeTimeoutThread = nil
		clearTakeWait()
		if windowOpen then
			refreshWindow()
		end
	end)

	OrderRemote:FireServer("Take", targetId)
end

refreshWindow = function()
	if not windowOpen or not windowRefs then
		return
	end

	local openSet = getOpenSet()
	local chosenId = getChosenId()
	local counts = getCounts()
	local isPhone = windowRefs.isPhone

	if not selectedId or not ORDER_BY_ID[selectedId] then
		selectedId = pickInitialSelection(openSet, chosenId)
	end

	for _, order in ipairs(ORDERS) do
		local card = windowRefs.cards[order.Id]
		if card then
			local isOpen = openSet[order.Id] == true
			local isChosen = order.Id == chosenId
			local isSelected = order.Id == selectedId

			if isSelected then
				card.stroke.Color = COL_EMBER
				card.stroke.Thickness = 2
			elseif isChosen then
				card.stroke.Color = COL_GOLD
				card.stroke.Thickness = 1.5
			else
				card.stroke.Color = COL_BORDER
				card.stroke.Thickness = 1
			end

			card.crestHolder.GroupTransparency = isOpen and 0 or 0.45
			card.nameLabel.TextTransparency = isOpen and 0 or 0.45

			card.chosenLabel.Visible = isChosen
			card.closedWrap.Visible = not isOpen

			if not isOpen then
				local cur = counts[order.Open.Kind] or 0
				local req = order.Open.Count
				local clamped = math.clamp(cur, 0, req)
				local ratio = if req > 0 then clamped / req else 0
				card.barFill.Size = UDim2.fromScale(ratio, 1)
				card.countLabel.Text = string.format("%d / %d", clamped, req)
			end
		end
	end

	local selOrder = ORDER_BY_ID[selectedId]
	if isPhone and windowRefs.detailAbility and windowRefs.detailPrice and selOrder then
		windowRefs.detailAbility.Text = selOrder.Ability
		windowRefs.detailPrice.Text = selOrder.Price
	end

	local btn = windowRefs.actionBtn
	local btnStroke = windowRefs.actionStroke
	local selOpen = selOrder and openSet[selOrder.Id] == true
	local selChosen = selOrder and selOrder.Id == chosenId

	if selOpen and selChosen then
		btn.Text = "Ride without an order"
		btn.BackgroundTransparency = 1
		btn.TextColor3 = COL_TEXT
		btnStroke.Color = COL_TEXT
		btnStroke.Thickness = 1.5
		btn.Active = not waitingTake
	elseif selOpen then
		btn.Text = "Take this order"
		btn.BackgroundTransparency = 0
		btn.BackgroundColor3 = COL_EMBER
		btn.TextColor3 = COL_PANEL
		btnStroke.Color = COL_EMBER
		btnStroke.Thickness = 1
		btn.Active = not waitingTake
	else
		btn.Text = "Still closed"
		btn.BackgroundTransparency = 0
		btn.BackgroundColor3 = COL_CARD
		btn.TextColor3 = COL_DIM
		btnStroke.Color = COL_BORDER
		btnStroke.Thickness = 1
		btn.Active = false
	end
end

closeWindow = function()
	if not windowOpen then
		return
	end
	windowOpen = false
	windowToken = windowToken + 1
	local myToken = windowToken

	disconnectList(windowConns)
	clearTakeWait()
	cancelTweens()

	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(ordersRoot) then
		GuiService.SelectedObject = nil
	end

	if not windowRefs then
		clearChildren(ordersRoot)
		ordersGui.Enabled = false
		return
	end

	local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local tCover = TweenService:Create(windowRefs.cover, info, { BackgroundTransparency = 1 })
	local tScale = TweenService:Create(windowRefs.panelScale, info, { Scale = 0.92 })
	table.insert(activeTweens, tCover)
	table.insert(activeTweens, tScale)

	tCover.Completed:Connect(function()
		if myToken ~= windowToken then
			return
		end
		windowRefs = nil
		clearChildren(ordersRoot)
		ordersGui.Enabled = false
	end)

	tCover:Play()
	tScale:Play()
end

openWindow = function()
	if windowOpen then
		return
	end
	windowOpen = true
	windowToken = windowToken + 1
	local myToken = windowToken

	disconnectList(windowConns)
	clearTakeWait()
	cancelTweens()
	clearChildren(ordersRoot)

	-- Mark all currently open orders as looked at in this session
	local openSet = getOpenSet()
	for id in pairs(openSet) do
		unseenOpened[id] = nil
	end
	updateLobbyButtonVisuals()

	local chosenId = getChosenId()
	selectedId = pickInitialSelection(openSet, chosenId)

	-- Also a low window on a PC: the cards have no room for the long texts there
	-- (measured on the gui of the button: this one has no size while it is off)
	local isPhone = Screen.phone(buttonGui) or buttonGui.AbsoluteSize.Y / Screen.scale(buttonGui) < 440
	ordersGui.Enabled = true

	local cover = Instance.new("TextButton")
	cover.Name = "Cover"
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = Color3.new(0, 0, 0)
	cover.BackgroundTransparency = 1
	cover.Text = ""
	cover.AutoButtonColor = false
	cover.Selectable = false
	cover.ZIndex = 1
	cover.Parent = ordersRoot

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.94, 0.94)
	panel.BackgroundColor3 = COL_PANEL
	panel.Active = true
	panel.ZIndex = 2
	panel.Parent = ordersRoot
	addCorner(panel, UDim.new(0, 8))
	addStroke(panel, COL_BORDER, 1.5)

	local sizeCap = Instance.new("UISizeConstraint")
	sizeCap.MaxSize = Vector2.new(720, 420)
	sizeCap.Parent = panel

	local panelScale = Instance.new("UIScale")
	panelScale.Scale = 0.92
	panelScale.Parent = panel

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, isPhone and 10 or 14)
	pad.PaddingRight = UDim.new(0, isPhone and 10 or 14)
	pad.PaddingTop = UDim.new(0, isPhone and 8 or 10)
	pad.PaddingBottom = UDim.new(0, isPhone and 8 or 10)
	pad.Parent = panel

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "Close"
	closeBtn.Size = UDim2.fromOffset(44, 44)
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, 4, 0, -4)
	closeBtn.BackgroundTransparency = 1
	closeBtn.Text = "X"
	closeBtn.Font = FONT_BODY
	closeBtn.TextSize = 18
	closeBtn.TextColor3 = COL_DIM
	closeBtn.Selectable = false
	closeBtn.ZIndex = 5
	closeBtn.Parent = panel

	local headerH = isPhone and 38 or 42
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, -46, 0, headerH)
	header.BackgroundTransparency = 1
	header.Parent = panel

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, 0, 0, isPhone and 20 or 24)
	title.BackgroundTransparency = 1
	title.Text = "Choose your order"
	title.Font = FONT_TITLE
	title.TextSize = isPhone and 20 or 24
	title.TextColor3 = COL_TEXT
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = header

	local subtitle = Instance.new("TextLabel")
	subtitle.Name = "Subtitle"
	subtitle.Position = UDim2.fromOffset(0, isPhone and 20 or 24)
	subtitle.Size = UDim2.new(1, 0, 0, 16)
	subtitle.BackgroundTransparency = 1
	subtitle.Text = "One gift, one price. Only what you live through opens them"
	subtitle.Font = FONT_BODY
	subtitle.TextSize = 13
	subtitle.TextColor3 = COL_DIM
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.TextWrapped = true
	subtitle.Parent = header

	local gridTop = headerH + 4
	local bottomH = 48
	local gridHolder = Instance.new("Frame")
	gridHolder.Name = "Grid"
	gridHolder.Position = UDim2.fromOffset(0, gridTop)
	gridHolder.Size = UDim2.new(1, 0, 1, -(gridTop + bottomH + 6))
	gridHolder.BackgroundTransparency = 1
	gridHolder.Parent = panel

	local gapX = 8
	local gapY = isPhone and 6 or 8
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.FillDirection = Enum.FillDirection.Horizontal
	gridLayout.FillDirectionMaxCells = 3
	gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gridLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.CellPadding = UDim2.fromOffset(gapX, gapY)
	gridLayout.Parent = gridHolder

	gridLayout.CellSize = UDim2.new(1 / 3, -gapX * 2 / 3 - 1, 0.5, -gapY / 2 - 1)

	local bottomBar = Instance.new("Frame")
	bottomBar.Name = "Bottom"
	bottomBar.AnchorPoint = Vector2.new(0, 1)
	bottomBar.Position = UDim2.fromScale(0, 1)
	bottomBar.Size = UDim2.new(1, 0, 0, bottomH)
	bottomBar.BackgroundTransparency = 1
	bottomBar.Parent = panel

	local detailAbility = nil
	local detailPrice = nil
	if isPhone then
		local detailBox = Instance.new("Frame")
		detailBox.Name = "Details"
		detailBox.Size = UDim2.new(1, -228, 1, 0)
		detailBox.BackgroundTransparency = 1
		detailBox.Parent = bottomBar

		local detailLayout = Instance.new("UIListLayout")
		detailLayout.FillDirection = Enum.FillDirection.Vertical
		detailLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		detailLayout.Padding = UDim.new(0, 2)
		detailLayout.Parent = detailBox

		detailAbility = Instance.new("TextLabel")
		detailAbility.Name = "Ability"
		detailAbility.Size = UDim2.fromScale(1, 0)
		detailAbility.AutomaticSize = Enum.AutomaticSize.Y
		detailAbility.BackgroundTransparency = 1
		detailAbility.Text = ""
		detailAbility.Font = FONT_BODY
		detailAbility.TextSize = 13
		detailAbility.TextColor3 = COL_GOOD
		detailAbility.TextXAlignment = Enum.TextXAlignment.Left
		detailAbility.TextWrapped = true
		detailAbility.Parent = detailBox

		detailPrice = Instance.new("TextLabel")
		detailPrice.Name = "Price"
		detailPrice.Size = UDim2.fromScale(1, 0)
		detailPrice.AutomaticSize = Enum.AutomaticSize.Y
		detailPrice.BackgroundTransparency = 1
		detailPrice.Text = ""
		detailPrice.Font = FONT_BODY
		detailPrice.TextSize = 13
		detailPrice.TextColor3 = COL_PRICE
		detailPrice.TextXAlignment = Enum.TextXAlignment.Left
		detailPrice.TextWrapped = true
		detailPrice.Parent = detailBox
	end

	local actionBtn = Instance.new("TextButton")
	actionBtn.Name = "Action"
	actionBtn.Size = UDim2.fromOffset(220, 48)
	actionBtn.AnchorPoint = Vector2.new(1, 0.5)
	actionBtn.Position = UDim2.new(1, 0, 0.5, 0)
	actionBtn.BackgroundColor3 = COL_EMBER
	actionBtn.Text = ""
	actionBtn.Font = FONT_BODY
	actionBtn.TextSize = 15
	actionBtn.TextColor3 = COL_PANEL
	actionBtn.AutoButtonColor = false
	actionBtn.Selectable = true
	actionBtn.Parent = bottomBar
	addCorner(actionBtn, UDim.new(0, 8))
	local actionStroke = addStroke(actionBtn, COL_EMBER, 1)

	local cards = {}
	local cardButtons = {}
	local crestSize = isPhone and 30 or 40

	for idx, order in ipairs(ORDERS) do
		local btn = Instance.new("TextButton")
		btn.Name = order.Id
		btn.LayoutOrder = idx
		btn.BackgroundColor3 = COL_CARD
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.Selectable = true
		btn.Parent = gridHolder
		addCorner(btn, UDim.new(0, 8))
		local cardStroke = addStroke(btn, COL_BORDER, 1)

		local cardPad = Instance.new("UIPadding")
		cardPad.PaddingLeft = UDim.new(0, 8)
		cardPad.PaddingRight = UDim.new(0, 8)
		cardPad.PaddingTop = UDim.new(0, isPhone and 6 or 5)
		cardPad.PaddingBottom = UDim.new(0, isPhone and 6 or 5)
		cardPad.Parent = btn

		local topRow = Instance.new("Frame")
		topRow.Name = "Top"
		topRow.Size = UDim2.new(1, 0, 0, isPhone and 32 or 38)
		topRow.BackgroundTransparency = 1
		topRow.Parent = btn

		local crestHolder = makeCrestHolder(topRow, order.Id, crestSize, 0)
		crestHolder.AnchorPoint = Vector2.new(0, 0.5)
		crestHolder.Position = UDim2.fromScale(0, 0.5)

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Name = "Name"
		nameLabel.Position = UDim2.fromOffset(crestSize + 8, 0)
		nameLabel.Size = UDim2.new(1, -(crestSize + 8), 1, 0)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = order.Name
		nameLabel.Font = FONT_TITLE
		nameLabel.TextSize = 20
		nameLabel.TextColor3 = COL_TEXT
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.TextWrapped = true
		nameLabel.Parent = topRow

		if not isPhone then
			local infoWrap = Instance.new("Frame")
			infoWrap.Name = "Info"
			infoWrap.Position = UDim2.fromOffset(0, 40)
			infoWrap.Size = UDim2.new(1, 0, 1, -60)
			infoWrap.BackgroundTransparency = 1
			infoWrap.Parent = btn

			local infoLayout = Instance.new("UIListLayout")
			infoLayout.FillDirection = Enum.FillDirection.Vertical
			infoLayout.Padding = UDim.new(0, 2)
			infoLayout.Parent = infoWrap

			local abilityLabel = Instance.new("TextLabel")
			abilityLabel.Name = "Ability"
			abilityLabel.Size = UDim2.fromScale(1, 0)
			abilityLabel.AutomaticSize = Enum.AutomaticSize.Y
			abilityLabel.BackgroundTransparency = 1
			abilityLabel.Text = order.Ability
			abilityLabel.Font = FONT_BODY
			abilityLabel.TextSize = 13
			abilityLabel.TextColor3 = COL_GOOD
			abilityLabel.TextXAlignment = Enum.TextXAlignment.Left
			abilityLabel.TextWrapped = true
			abilityLabel.Parent = infoWrap

			local priceLabel = Instance.new("TextLabel")
			priceLabel.Name = "Price"
			priceLabel.Size = UDim2.fromScale(1, 0)
			priceLabel.AutomaticSize = Enum.AutomaticSize.Y
			priceLabel.BackgroundTransparency = 1
			priceLabel.Text = order.Price
			priceLabel.Font = FONT_BODY
			priceLabel.TextSize = 13
			priceLabel.TextColor3 = COL_PRICE
			priceLabel.TextXAlignment = Enum.TextXAlignment.Left
			priceLabel.TextWrapped = true
			priceLabel.Parent = infoWrap
		end

		local stateArea = Instance.new("Frame")
		stateArea.Name = "State"
		stateArea.AnchorPoint = Vector2.new(0, 1)
		stateArea.Position = UDim2.fromScale(0, 1)
		stateArea.Size = UDim2.fromScale(1, 0)
		stateArea.AutomaticSize = Enum.AutomaticSize.Y
		stateArea.BackgroundTransparency = 1
		stateArea.Parent = btn

		local chosenLabel = Instance.new("TextLabel")
		chosenLabel.Name = "Chosen"
		chosenLabel.Size = UDim2.new(1, 0, 0, 16)
		chosenLabel.BackgroundTransparency = 1
		chosenLabel.Text = "Chosen"
		chosenLabel.Font = FONT_BODY
		chosenLabel.TextSize = 13
		chosenLabel.TextColor3 = COL_GOLD
		chosenLabel.TextXAlignment = Enum.TextXAlignment.Left
		chosenLabel.Visible = false
		chosenLabel.Parent = stateArea

		local closedWrap = Instance.new("Frame")
		closedWrap.Name = "Closed"
		closedWrap.Size = UDim2.fromScale(1, 0)
		closedWrap.AutomaticSize = Enum.AutomaticSize.Y
		closedWrap.BackgroundTransparency = 1
		closedWrap.Visible = false
		closedWrap.Parent = stateArea

		local closedLayout = Instance.new("UIListLayout")
		closedLayout.FillDirection = Enum.FillDirection.Vertical
		closedLayout.Padding = UDim.new(0, 3)
		closedLayout.SortOrder = Enum.SortOrder.LayoutOrder -- first the text, then the bar
		closedLayout.Parent = closedWrap

		local openText = Instance.new("TextLabel")
		openText.Name = "OpenText"
		openText.Size = UDim2.fromScale(1, 0)
		openText.AutomaticSize = Enum.AutomaticSize.Y
		openText.BackgroundTransparency = 1
		openText.Text = order.Open.Text
		openText.Font = FONT_BODY
		openText.TextSize = 13
		openText.TextColor3 = COL_DIM
		openText.TextXAlignment = Enum.TextXAlignment.Left
		openText.TextWrapped = true
		openText.Parent = closedWrap

		local barRow = Instance.new("Frame")
		barRow.Name = "BarRow"
		barRow.Size = UDim2.new(1, 0, 0, 14)
		barRow.BackgroundTransparency = 1
		barRow.Parent = closedWrap

		local barTrack = Instance.new("Frame")
		barTrack.Name = "Track"
		barTrack.AnchorPoint = Vector2.new(0, 0.5)
		barTrack.Position = UDim2.fromScale(0, 0.5)
		barTrack.Size = UDim2.new(1, -48, 0, 5)
		barTrack.BackgroundColor3 = COL_PANEL
		barTrack.Parent = barRow
		addCorner(barTrack, UDim.new(0, 8))

		local barFill = Instance.new("Frame")
		barFill.Name = "Fill"
		barFill.Size = UDim2.fromScale(0, 1)
		barFill.BackgroundColor3 = COL_EMBER
		barFill.Parent = barTrack
		addCorner(barFill, UDim.new(0, 8))

		local countLabel = Instance.new("TextLabel")
		countLabel.Name = "Count"
		countLabel.AnchorPoint = Vector2.new(1, 0.5)
		countLabel.Position = UDim2.fromScale(1, 0.5)
		countLabel.Size = UDim2.fromOffset(44, 14)
		countLabel.BackgroundTransparency = 1
		countLabel.Text = ""
		countLabel.Font = FONT_BODY
		countLabel.TextSize = 13
		countLabel.TextColor3 = COL_DIM
		countLabel.TextXAlignment = Enum.TextXAlignment.Right
		countLabel.Parent = barRow

		cards[order.Id] = {
			button = btn,
			stroke = cardStroke,
			crestHolder = crestHolder,
			nameLabel = nameLabel,
			chosenLabel = chosenLabel,
			closedWrap = closedWrap,
			barFill = barFill,
			countLabel = countLabel,
		}
		cardButtons[idx] = btn

		table.insert(windowConns, btn.Activated:Connect(function()
			selectedId = order.Id
			refreshWindow()
		end))
		table.insert(windowConns, btn.SelectionGained:Connect(function()
			selectedId = order.Id
			refreshWindow()
		end))
	end

	-- Connect bottom row cards and action button for gamepad navigation
	for i = 4, 6 do
		if cardButtons[i] then
			cardButtons[i].NextSelectionDown = actionBtn
		end
	end
	if cardButtons[6] then
		actionBtn.NextSelectionUp = cardButtons[6]
	end

	windowRefs = {
		isPhone = isPhone,
		cover = cover,
		panel = panel,
		panelScale = panelScale,
		cards = cards,
		actionBtn = actionBtn,
		actionStroke = actionStroke,
		detailAbility = detailAbility,
		detailPrice = detailPrice,
	}

	refreshWindow()

	table.insert(windowConns, cover.Activated:Connect(closeWindow))
	table.insert(windowConns, closeBtn.Activated:Connect(closeWindow))
	table.insert(windowConns, actionBtn.Activated:Connect(function()
		local curOpen = getOpenSet()
		local curChosen = getChosenId()
		local sel = ORDER_BY_ID[selectedId]
		if not sel or not curOpen[sel.Id] then
			return
		end
		if sel.Id == curChosen then
			beginTake("")
		else
			beginTake(sel.Id)
		end
	end))

	table.insert(windowConns, UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape then
			closeWindow()
		end
	end))

	local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tCover = TweenService:Create(cover, info, { BackgroundTransparency = 0.5 })
	local tScale = TweenService:Create(panelScale, info, { Scale = 1 })
	table.insert(activeTweens, tCover)
	table.insert(activeTweens, tScale)
	tCover:Play()
	tScale:Play()

	if isGamepadLastInput() and cards[selectedId] then
		task.defer(function()
			if windowOpen and myToken == windowToken and cards[selectedId] then
				GuiService.SelectedObject = cards[selectedId].button
			end
		end)
	end
end

-- 3. Opened announcement queue

local function showSingleOpened(order)
	clearChildren(openedRoot)
	openedGui.Enabled = true

	local box = Instance.new("Frame")
	box.Name = "Toast"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.3)
	box.Size = UDim2.fromOffset(0, 0)
	box.AutomaticSize = Enum.AutomaticSize.XY
	box.BackgroundTransparency = 1
	box.Parent = openedRoot

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = box

	local crestSlot = Instance.new("Frame")
	crestSlot.Name = "CrestSlot"
	crestSlot.LayoutOrder = 1
	crestSlot.Size = UDim2.fromOffset(64, 64)
	crestSlot.BackgroundTransparency = 1
	crestSlot.Parent = box

	local crestHolder = makeCrestHolder(crestSlot, order.Id, 64, 1)
	crestHolder.Position = UDim2.fromOffset(0, -24)

	local crestScale = Instance.new("UIScale")
	crestScale.Scale = 1.25
	crestScale.Parent = crestHolder

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "OrderName"
	nameLabel.LayoutOrder = 2
	nameLabel.Size = UDim2.fromOffset(0, 0)
	nameLabel.AutomaticSize = Enum.AutomaticSize.XY
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = order.Name
	nameLabel.Font = FONT_TITLE
	nameLabel.TextSize = 30
	nameLabel.TextColor3 = order.Color
	nameLabel.TextTransparency = 1
	nameLabel.TextStrokeColor3 = COL_PANEL
	nameLabel.TextStrokeTransparency = 1
	nameLabel.Parent = box

	local line1 = Instance.new("TextLabel")
	line1.Name = "Line1"
	line1.LayoutOrder = 3
	line1.Size = UDim2.fromOffset(0, 0)
	line1.AutomaticSize = Enum.AutomaticSize.XY
	line1.BackgroundTransparency = 1
	line1.Text = "This order is open to you now"
	line1.Font = FONT_BODY
	line1.TextSize = 15
	line1.TextColor3 = COL_TEXT
	line1.TextTransparency = 1
	line1.TextStrokeColor3 = COL_PANEL
	line1.TextStrokeTransparency = 1
	line1.Parent = box

	local line2 = Instance.new("TextLabel")
	line2.Name = "Line2"
	line2.LayoutOrder = 4
	line2.Size = UDim2.fromOffset(0, 0)
	line2.AutomaticSize = Enum.AutomaticSize.XY
	line2.BackgroundTransparency = 1
	line2.Text = "Choose it in the camp, before the next ride"
	line2.Font = FONT_BODY
	line2.TextSize = 13
	line2.TextColor3 = COL_DIM
	line2.TextTransparency = 1
	line2.TextStrokeColor3 = COL_PANEL
	line2.TextStrokeTransparency = 1
	line2.Parent = box

	-- Land with bounce and fade in
	TweenService:Create(crestHolder, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
	}):Play()
	TweenService:Create(crestHolder, TweenInfo.new(0.45, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(0, 0),
	}):Play()
	TweenService:Create(crestScale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()

	local textIn = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(nameLabel, textIn, { TextTransparency = 0, TextStrokeTransparency = 0.35 }):Play()
	TweenService:Create(line1, textIn, { TextTransparency = 0, TextStrokeTransparency = 0.35 }):Play()
	TweenService:Create(line2, textIn, { TextTransparency = 0, TextStrokeTransparency = 0.45 }):Play()

	task.wait(4.9)

	-- Fade out over remaining 0.6 s
	local fadeInfo = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local lastTween = TweenService:Create(crestHolder, fadeInfo, { GroupTransparency = 1 })
	lastTween:Play()
	TweenService:Create(nameLabel, fadeInfo, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	TweenService:Create(line1, fadeInfo, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	TweenService:Create(line2, fadeInfo, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()

	lastTween.Completed:Wait()
	clearChildren(openedRoot)
end

local function processOpenedQueue()
	if showingOpened then
		return
	end
	showingOpened = true
	while #openedQueue > 0 do
		local nextOrder = table.remove(openedQueue, 1)
		showSingleOpened(nextOrder)
	end
	openedGui.Enabled = false
	showingOpened = false
end

-- 4. Near it, on the end card

local nearBar = nil

local function rectsOverlap(posA, sizeA, posB, sizeB)
	if sizeA.X <= 0 or sizeA.Y <= 0 or sizeB.X <= 0 or sizeB.Y <= 0 then
		return false
	end
	return posA.X < posB.X + sizeB.X
		and posA.X + sizeA.X > posB.X
		and posA.Y < posB.Y + sizeB.Y
		and posA.Y + sizeA.Y > posB.Y
end

local function findEndCardFrame()
	local endCard = PlayerGui:FindFirstChild("EndCard")
	if not endCard then
		return nil, nil
	end
	local card = endCard:FindFirstChild("Card", true)
	if card and card:IsA("GuiObject") then
		return endCard, card
	end
	return endCard, nil
end

local function updateNearOverlap()
	if not nearBar then
		return
	end
	local free = true -- never over a button of the card
	local _, card = findEndCardFrame()
	for _, button in card and card:GetDescendants() or {} do
		if button:IsA("GuiButton") and button.Visible and rectsOverlap(nearBar.AbsolutePosition, nearBar.AbsoluteSize, button.AbsolutePosition, button.AbsoluteSize) then
			free = false
		end
	end
	nearBar.Visible = free
end

local function pickNearestClosedOrder(openSet, counts)
	local bestOrder = nil
	local bestRatio = -1
	for _, order in ipairs(ORDERS) do
		if not openSet[order.Id] then
			local cur = counts[order.Open.Kind] or 0
			local ratio = if order.Open.Count > 0 then cur / order.Open.Count else 0
			if ratio > bestRatio then
				bestRatio = ratio
				bestOrder = order
			end
		end
	end
	return bestOrder
end

local function updateNearBar()
	disconnectList(nearConns)
	clearChildren(nearRoot)
	nearBar = nil

	if LocalPlayer:GetAttribute("AtCard") ~= true then
		nearGui.Enabled = false
		return
	end

	local openSet = getOpenSet()
	local counts = getCounts()
	local openedOrder = runOpenedId and ORDER_BY_ID[runOpenedId] or nil
	local targetOrder = openedOrder or pickNearestClosedOrder(openSet, counts)

	if not targetOrder then
		nearGui.Enabled = false
		return
	end

	nearGui.Enabled = true

	local bar = Instance.new("Frame")
	bar.Name = "NearLine"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -12)
	bar.Size = UDim2.new(0.94, 0, 0, 34)
	bar.BackgroundColor3 = COL_PANEL
	bar.BackgroundTransparency = 0.15
	bar.Parent = nearRoot
	addCorner(bar, UDim.new(0, 8))
	addStroke(bar, COL_BORDER, 1)

	local barCap = Instance.new("UISizeConstraint")
	barCap.MaxSize = Vector2.new(420, 34)
	barCap.Parent = bar

	local barPad = Instance.new("UIPadding")
	barPad.PaddingLeft = UDim.new(0, 10)
	barPad.PaddingRight = UDim.new(0, 10)
	barPad.Parent = bar

	local crest = OrderLook.crest(bar, targetOrder.Id, 22)
	if crest then
		crest.AnchorPoint = Vector2.new(0, 0.5)
		crest.Position = UDim2.fromScale(0, 0.5)
	end

	if openedOrder then
		local msg = Instance.new("TextLabel")
		msg.Name = "Message"
		msg.Position = UDim2.fromOffset(30, 0)
		msg.Size = UDim2.new(1, -30, 1, 0)
		msg.BackgroundTransparency = 1
		msg.Text = "This order is open to you now"
		msg.Font = FONT_BODY
		msg.TextSize = 13
		msg.TextColor3 = COL_GOLD
		msg.TextXAlignment = Enum.TextXAlignment.Left
		msg.TextWrapped = true
		msg.Parent = bar
	else
		local cur = counts[targetOrder.Open.Kind] or 0
		local req = targetOrder.Open.Count
		local clamped = math.clamp(cur, 0, req)
		local ratio = if req > 0 then clamped / req else 0

		local label = Instance.new("TextLabel")
		label.Name = "OpenText"
		label.Position = UDim2.fromOffset(30, 0)
		label.Size = UDim2.new(1, -172, 1, 0)
		label.BackgroundTransparency = 1
		label.Text = targetOrder.Open.Text
		label.Font = FONT_BODY
		label.TextSize = 13
		label.TextColor3 = COL_TEXT
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextWrapped = true
		label.Parent = bar

		local track = Instance.new("Frame")
		track.Name = "Track"
		track.AnchorPoint = Vector2.new(1, 0.5)
		track.Position = UDim2.new(1, -44, 0.5, 0)
		track.Size = UDim2.fromOffset(90, 6)
		track.BackgroundColor3 = COL_CARD
		track.Parent = bar
		addCorner(track, UDim.new(0, 8))

		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.Size = UDim2.fromScale(ratio, 1)
		fill.BackgroundColor3 = COL_EMBER
		fill.Parent = track
		addCorner(fill, UDim.new(0, 8))

		local countLabel = Instance.new("TextLabel")
		countLabel.Name = "Count"
		countLabel.AnchorPoint = Vector2.new(1, 0.5)
		countLabel.Position = UDim2.fromScale(1, 0.5)
		countLabel.Size = UDim2.fromOffset(40, 20)
		countLabel.BackgroundTransparency = 1
		countLabel.Text = string.format("%d / %d", clamped, req)
		countLabel.Font = FONT_BODY
		countLabel.TextSize = 13
		countLabel.TextColor3 = COL_DIM
		countLabel.TextXAlignment = Enum.TextXAlignment.Right
		countLabel.Parent = bar
	end

	nearBar = bar

	local watchedCard = nil
	local function hookCard()
		local endCard, card = findEndCardFrame()
		if card and card ~= watchedCard then
			watchedCard = card
			table.insert(nearConns, card:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateNearOverlap))
			table.insert(nearConns, card:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateNearOverlap))
		elseif endCard and not card then
			table.insert(nearConns, endCard.DescendantAdded:Connect(function(desc)
				if desc.Name == "Card" and desc:IsA("GuiObject") then
					hookCard()
					updateNearOverlap()
				end
			end))
		end
	end

	hookCard()
	table.insert(nearConns, PlayerGui.ChildAdded:Connect(function(child)
		if child.Name == "EndCard" then
			hookCard()
			updateNearOverlap()
		end
	end))
	table.insert(nearConns, nearGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateNearOverlap))
	table.insert(nearConns, bar:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateNearOverlap))
	table.insert(nearConns, bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateNearOverlap))

	updateNearOverlap()
end

-- Attribute & remote listeners

local function syncOrdersAttribute()
	local raw = LocalPlayer:GetAttribute("Orders")
	if raw == nil then
		return
	end
	local openSet = getOpenSet()
	if not hasLoadedOrders then
		hasLoadedOrders = true
		knownOpenSet = openSet
		if getChosenId() == "" then -- something is open and nothing is chosen
			unseenOpened = table.clone(openSet)
		end
	else
		for id in pairs(openSet) do
			if not knownOpenSet[id] then
				knownOpenSet[id] = true
				unseenOpened[id] = true
			end
		end
	end
	updateLobbyButtonVisuals()
	if windowOpen then
		refreshWindow()
	end
	updateNearBar()
end

local lastPhase = RunState:GetAttribute("Phase")
RunState:GetAttributeChangedSignal("Phase"):Connect(function()
	local before = lastPhase
	lastPhase = RunState:GetAttribute("Phase")
	local phase = RunState:GetAttribute("Phase")
	if phase ~= "Lobby" and windowOpen then
		closeWindow()
	end
	if phase == "Lobby" or (phase == "Day" and before ~= "Night") then
		runOpenedId = nil
	end
	updateLobbyButtonVisibility()
end)

LocalPlayer:GetAttributeChangedSignal("Order"):Connect(function()
	updateLobbyButtonVisuals()
	if windowOpen then
		refreshWindow()
	end
end)

LocalPlayer:GetAttributeChangedSignal("Orders"):Connect(syncOrdersAttribute)

LocalPlayer:GetAttributeChangedSignal("OrderCounts"):Connect(function()
	if windowOpen then
		refreshWindow()
	end
	updateNearBar()
end)

LocalPlayer:GetAttributeChangedSignal("AtCard"):Connect(updateNearBar)

OrderRemote.OnClientEvent:Connect(function(kind, id)
	if kind == "Show" then
		openWindow()
	elseif kind == "Open" and type(id) == "string" then
		local order = ORDER_BY_ID[id]
		if not order then
			return
		end
		unseenOpened[id] = true
		knownOpenSet[id] = true
		runOpenedId = id
		updateLobbyButtonVisuals()
		updateNearBar()
		table.insert(openedQueue, order)
		if not showingOpened then
			task.spawn(processOpenedQueue)
		end
	end
end)

-- Initial state sync

syncOrdersAttribute()
updateLobbyButtonVisibility()
updateNearBar()
