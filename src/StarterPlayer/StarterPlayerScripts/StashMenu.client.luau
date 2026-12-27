-- The window of a chest, a store or a bag: what is inside on the left, your own bag on the right.
-- The server opens it (Stashes.luau), and decides about everything that is taken or put in.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local Config = require(ReplicatedStorage:WaitForChild("Config")) :: any
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook")) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StashRemote = Remotes:WaitForChild("Stash") :: RemoteEvent
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent
local RunState = ReplicatedStorage:WaitForChild("RunState")

local PANEL_WIDTH_DUAL = 560
local PANEL_WIDTH_SINGLE = 330
local PANEL_HEIGHT = 292
local SLOT_SIZE = 56
local SLOT_PAD = 6
local MIN_SLOTS = 12
local HOLD_DELAY = 0.35
local REPEAT_INTERVAL = 0.09
local TOUCH_SCROLL_PX = 12
local MAX_DISTANCE_SQ = 15 * 15
local POP_TWEEN_INFO = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PANEL_TWEEN_INFO = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local COLORS = {
	Panel = Color3.fromRGB(16, 14, 18),
	SlotItem = Color3.fromRGB(26, 22, 28),
	SlotEmpty = Color3.fromRGB(12, 10, 14),
	Border = Color3.fromRGB(92, 74, 50),
	Text = Color3.fromRGB(232, 220, 196),
	Dim = Color3.fromRGB(148, 138, 122),
	Ember = Color3.fromRGB(240, 142, 52),
	Red = Color3.fromRGB(255, 92, 80),
	Gold = Color3.fromRGB(245, 204, 92),
	BtnDisabled = Color3.fromRGB(32, 28, 36),
	StrokeDark = Color3.fromRGB(10, 8, 12),
}

type Side = "left" | "right"

type ItemEntry = {
	id: string,
	count: number,
}

type ItemMeta = {
	name: string,
	info: string,
	isGold: boolean,
	order: number,
}

type SharedEntry = {
	id: string,
	attr: string,
}

type SlotView = {
	button: TextButton,
	stroke: UIStroke,
	iconHolder: Frame,
	iconScale: UIScale,
	countLabel: TextLabel,
	pictureFrame: ViewportFrame?,
	popTween: Tween?,
	currentId: string?,
	count: number,
	canPut: boolean,
	isGold: boolean,
	hovered: boolean,
	side: Side,
}

type ActivePress = {
	token: number,
	slot: SlotView,
	itemId: string,
	input: InputObject,
	startPos: Vector3,
	repeated: boolean,
	cancelled: boolean,
}

local itemOrderMap: { [string]: number } = {}
if type(Config.ItemOrder) == "table" then
	for i, id in ipairs(Config.ItemOrder) do
		itemOrderMap[id] = i
	end
end

local metaCache: { [string]: ItemMeta } = {}

local function getItemMeta(id: string): ItemMeta
	local cached = metaCache[id]
	if cached then
		return cached
	end

	local name = id
	local info = ""
	local isGold = false
	local order = itemOrderMap[id] or 10000

	local itemDef = if type(Config.Items) == "table" then Config.Items[id] else nil
	if itemDef then
		name = itemDef.Name or id
		info = itemDef.Info or ""
		isGold = itemDef.Rare == true
	elseif type(Config.Recipes) == "table" then
		local all = table.clone(Config.Recipes)
		table.move(Config.Relics, 1, #Config.Relics, #all + 1, all)
		for i, recipe in ipairs(all) do
			if recipe.Id == id then
				name = recipe.Name or id
				info = recipe.Info or ""
				isGold = recipe.Kind == "Gear"
				order = if isGold then i - 1000 else 5000 + i
				break
			end
		end
	end

	local meta: ItemMeta = {
		name = name,
		info = info,
		isGold = isGold,
		order = order,
	}
	metaCache[id] = meta
	return meta
end

local function addCorner(parent: GuiObject, radius: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

local function addStroke(parent: GuiObject, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
	return stroke
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "StashGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 21
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Enabled = false
screenGui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(PANEL_WIDTH_DUAL, PANEL_HEIGHT)
panel.BackgroundColor3 = COLORS.Panel
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = screenGui
addCorner(panel, 10)
addStroke(panel, COLORS.Border, 1.5)

local panelScale = Instance.new("UIScale")
panelScale.Scale = 1
panelScale.Parent = panel

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -8, 0, 6)
closeButton.Size = UDim2.fromOffset(40, 36)
closeButton.BackgroundColor3 = COLORS.SlotItem
closeButton.BorderSizePixel = 0
closeButton.Font = Enum.Font.GothamBold
closeButton.Text = "X"
closeButton.TextSize = 16
closeButton.TextColor3 = COLORS.Text
closeButton.ZIndex = 4
closeButton.Parent = panel
addCorner(closeButton, 6)
addStroke(closeButton, COLORS.Border, 1)

local divider = Instance.new("Frame")
divider.Name = "Divider"
divider.AnchorPoint = Vector2.new(0.5, 0)
divider.Position = UDim2.fromOffset(280, 12)
divider.Size = UDim2.fromOffset(1, 206)
divider.BackgroundColor3 = COLORS.Border
divider.BorderSizePixel = 0
divider.Parent = panel

local function createGridSection(name: string, xOffset: number, defaultTitle: string, font: Enum.Font, textSize: number)
	local container = Instance.new("Frame")
	container.Name = name
	container.Position = UDim2.fromOffset(xOffset, 8)
	container.Size = UDim2.fromOffset(254, 212)
	container.BackgroundTransparency = 1
	container.Parent = panel

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Position = UDim2.fromOffset(0, 0)
	title.Size = UDim2.new(1, 0, 0, 28)
	title.BackgroundTransparency = 1
	title.Font = font
	title.Text = defaultTitle
	title.TextSize = textSize
	title.TextColor3 = COLORS.Text
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Parent = container

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "GridScroll"
	scroll.AnchorPoint = Vector2.new(0.5, 0)
	scroll.Position = UDim2.new(0.5, 0, 0, 30)
	scroll.Size = UDim2.fromOffset(254, 182)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = COLORS.Border
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = container

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 1)
	padding.PaddingBottom = UDim.new(0, 1)
	padding.PaddingLeft = UDim.new(0, 2)
	padding.PaddingRight = UDim.new(0, 2)
	padding.Parent = scroll

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(SLOT_SIZE, SLOT_SIZE)
	grid.CellPadding = UDim2.fromOffset(SLOT_PAD, SLOT_PAD)
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = 4
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll

	return container, title, scroll
end

local leftHalf, leftTitle, leftScroll = createGridSection("LeftHalf", 14, "Stash", Enum.Font.Fondamento, 22)
local rightHalf, rightTitle, rightScroll = createGridSection("RightHalf", 292, "Your bag  0 / 0", Enum.Font.GothamMedium, 16)
rightTitle.Size = UDim2.new(1, -46, 0, 28)

local infoLabel = Instance.new("TextLabel")
infoLabel.Name = "InfoLine"
infoLabel.Position = UDim2.fromOffset(14, 224)
infoLabel.Size = UDim2.fromOffset(532, 18)
infoLabel.BackgroundTransparency = 1
infoLabel.Font = Enum.Font.GothamMedium
infoLabel.Text = ""
infoLabel.TextSize = 13
infoLabel.TextColor3 = COLORS.Text
infoLabel.TextXAlignment = Enum.TextXAlignment.Left
infoLabel.TextTruncate = Enum.TextTruncate.AtEnd
infoLabel.Parent = panel

local function createBottomButton(name: string, xOffset: number, labelText: string): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = UDim2.fromOffset(xOffset, 246)
	button.Size = UDim2.fromOffset(254, 38)
	button.BackgroundColor3 = COLORS.Ember
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.Text = labelText
	button.TextSize = 15
	button.TextColor3 = COLORS.Panel
	button.Parent = panel
	addCorner(button, 8)
	addStroke(button, COLORS.Border, 1)
	return button
end

local takeAllButton = createBottomButton("TakeAllButton", 14, "Take all")
local storeAllButton = createBottomButton("StoreAllButton", 292, "Store all")

local closeContext = Instance.new("InputContext")
closeContext.Name = "StashCloseContext"
closeContext.Enabled = false
closeContext.Priority = 3000
closeContext.Sink = true -- Tab closes this window and does not open the bag
closeContext.Parent = screenGui

local closeAction = Instance.new("InputAction")
closeAction.Name = "CloseStash"
closeAction.Type = Enum.InputActionType.Bool
closeAction.Parent = closeContext

local tabBinding = Instance.new("InputBinding")
tabBinding.Name = "TabBinding"
tabBinding.KeyCode = Enum.KeyCode.Tab
tabBinding.Parent = closeAction

local gamepadBBinding = Instance.new("InputBinding")
gamepadBBinding.Name = "ButtonBBinding"
gamepadBBinding.KeyCode = Enum.KeyCode.ButtonB
gamepadBBinding.Parent = closeAction

local isOpen = false
local currentStash: Instance? = nil
local currentWhole = false
local currentStashEmpty = true
local currentCanTakeAll = false
local currentCanStoreAll = false
local panelWidth = PANEL_WIDTH_DUAL
local targetScale = 1
local panelTween: Tween? = nil
local closeToken = 0
local rebuildQueued = false
local stashConnections: { RBXScriptConnection } = {}
local watchedRunAttrs: { [string]: boolean } = {}

local leftSlots: { SlotView } = {}
local rightSlots: { SlotView } = {}

local hoveredId: string? = nil
local tappedId: string? = nil
local tappedSide: Side? = nil
local activePress: ActivePress? = nil
local pressToken = 0

local function computeScale(width: number): number
	local size = screenGui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		local camera = workspace.CurrentCamera
		if camera then
			size = camera.ViewportSize
		end
	end
	local screenWidth = math.max(size.X, 1)
	local screenHeight = math.max(size.Y, 1)
	local best = if screenHeight < 500 then 0.95 else math.clamp(screenHeight / 680, 0.9, 1.35)
	return math.max(math.min(best, (screenWidth - 24) / width, (screenHeight - 12) / PANEL_HEIGHT), 0.5)
end

local function updateScale(applyImmediately: boolean)
	targetScale = computeScale(panelWidth)
	if applyImmediately then
		panelScale.Scale = targetScale
	end
end

local function updateInfoLine()
	local id = hoveredId or tappedId
	if id then
		local meta = getItemMeta(id)
		infoLabel.TextColor3 = COLORS.Text
		infoLabel.Text = if meta.info ~= "" then string.format("%s — %s", meta.name, meta.info) else meta.name
	elseif currentStashEmpty then
		infoLabel.TextColor3 = COLORS.Dim
		infoLabel.Text = "Empty"
	else
		infoLabel.Text = ""
	end
end

local function applySlotStroke(slot: SlotView)
	if not slot.currentId then
		slot.stroke.Color = COLORS.Border
		slot.stroke.Thickness = 1
		slot.stroke.Transparency = 0.45
	elseif slot.hovered then
		slot.stroke.Color = if slot.isGold then COLORS.Gold else COLORS.Ember
		slot.stroke.Thickness = 2
		slot.stroke.Transparency = 0
	elseif slot.isGold then
		slot.stroke.Color = COLORS.Gold
		slot.stroke.Thickness = 1.5
		slot.stroke.Transparency = 0
	else
		slot.stroke.Color = COLORS.Border
		slot.stroke.Thickness = 1
		slot.stroke.Transparency = if slot.side == "right" and not slot.canPut then 0.55 else 0
	end
end

local function setButtonEnabled(button: TextButton, enabled: boolean)
	button.Active = enabled
	button.Selectable = enabled
	button.AutoButtonColor = enabled
	button.BackgroundColor3 = if enabled then COLORS.Ember else COLORS.BtnDisabled
	button.TextColor3 = if enabled then COLORS.Panel else COLORS.Dim
end

local function fireSlotAction(side: Side, itemId: string, count: number)
	if not currentStash or count <= 0 then
		return
	end
	if side == "left" then
		ActionRemote:FireServer("StashTake", { Stash = currentStash, Id = itemId, Count = count })
	else
		ActionRemote:FireServer("StashPut", { Stash = currentStash, Id = itemId, Count = count })
	end
end

local function cancelActivePress()
	if activePress then
		activePress.cancelled = true
		activePress = nil
	end
end

local function startSlotPress(slot: SlotView, input: InputObject)
	local itemId = slot.currentId
	if not itemId then
		return
	end

	tappedId = itemId
	tappedSide = slot.side
	updateInfoLine()

	if slot.side == "right" and not slot.canPut then
		return
	end

	cancelActivePress()
	pressToken += 1
	local myToken = pressToken
	local press: ActivePress = {
		token = myToken,
		slot = slot,
		itemId = itemId,
		input = input,
		startPos = input.Position,
		repeated = false,
		cancelled = false,
	}
	activePress = press

	task.spawn(function()
		task.wait(HOLD_DELAY)
		while isOpen and activePress == press and not press.cancelled do
			if slot.currentId ~= press.itemId or slot.count <= 0 then
				press.cancelled = true
				activePress = nil
				break
			end
			press.repeated = true
			fireSlotAction(slot.side, press.itemId, 1)
			task.wait(REPEAT_INTERVAL)
		end
	end)
end

local function createSlot(side: Side, parent: ScrollingFrame, index: number): SlotView
	local button = Instance.new("TextButton")
	button.Name = "Slot" .. tostring(index)
	button.LayoutOrder = index
	button.BackgroundColor3 = COLORS.SlotEmpty
	button.BorderSizePixel = 0
	button.Text = ""
	button.AutoButtonColor = false
	button.Selectable = true
	button.Parent = parent
	addCorner(button, 8)
	local stroke = addStroke(button, COLORS.Border, 1)

	local iconHolder = Instance.new("Frame")
	iconHolder.Name = "IconHolder"
	iconHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	iconHolder.Position = UDim2.fromScale(0.5, 0.5)
	iconHolder.Size = UDim2.fromScale(1, 1)
	iconHolder.BackgroundTransparency = 1
	iconHolder.Parent = button

	local iconScale = Instance.new("UIScale")
	iconScale.Scale = 1
	iconScale.Parent = iconHolder

	local countLabel = Instance.new("TextLabel")
	countLabel.Name = "Count"
	countLabel.AnchorPoint = Vector2.new(1, 1)
	countLabel.Position = UDim2.new(1, -3, 1, -2)
	countLabel.Size = UDim2.fromOffset(48, 16)
	countLabel.BackgroundTransparency = 1
	countLabel.Font = Enum.Font.GothamBold
	countLabel.Text = ""
	countLabel.TextSize = 13
	countLabel.TextColor3 = COLORS.Text
	countLabel.TextStrokeColor3 = COLORS.StrokeDark
	countLabel.TextStrokeTransparency = 0
	countLabel.TextXAlignment = Enum.TextXAlignment.Right
	countLabel.TextYAlignment = Enum.TextYAlignment.Bottom
	countLabel.Visible = false
	countLabel.ZIndex = 3
	countLabel.Parent = button

	local slot: SlotView = {
		button = button,
		stroke = stroke,
		iconHolder = iconHolder,
		iconScale = iconScale,
		countLabel = countLabel,
		pictureFrame = nil,
		popTween = nil,
		currentId = nil,
		count = 0,
		canPut = true,
		isGold = false,
		hovered = false,
		side = side,
	}

	button.MouseEnter:Connect(function()
		slot.hovered = true
		applySlotStroke(slot)
		if slot.currentId then
			hoveredId = slot.currentId
			updateInfoLine()
		end
	end)

	button.MouseLeave:Connect(function()
		slot.hovered = false
		applySlotStroke(slot)
		if hoveredId and hoveredId == slot.currentId then
			hoveredId = nil
			updateInfoLine()
		end
		if activePress and activePress.slot == slot and activePress.input.UserInputType == Enum.UserInputType.MouseButton1 then
			cancelActivePress()
		end
	end)

	button.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			startSlotPress(slot, input)
		end
	end)

	button.Activated:Connect(function(inputObject: InputObject)
		if inputObject and (inputObject.UserInputType == Enum.UserInputType.Gamepad1 or inputObject.KeyCode == Enum.KeyCode.ButtonA) then
			local itemId = slot.currentId
			if not itemId then
				return
			end
			tappedId = itemId
			tappedSide = slot.side
			updateInfoLine()
			if slot.side == "right" and not slot.canPut then
				return
			end
			local count = if slot.side == "left" and currentWhole then slot.count else 1
			fireSlotAction(slot.side, itemId, count)
		end
	end)

	return slot
end

local function clearSlotPicture(slot: SlotView)
	if slot.popTween then
		slot.popTween:Cancel()
		slot.popTween = nil
	end
	slot.iconScale.Scale = 1
	if slot.pictureFrame then
		slot.pictureFrame:Destroy()
		slot.pictureFrame = nil
	end
	slot.currentId = nil
end

local function playPop(slot: SlotView)
	if slot.popTween then
		slot.popTween:Cancel()
	end
	slot.iconScale.Scale = 0.7
	local tween = TweenService:Create(slot.iconScale, POP_TWEEN_INFO, { Scale = 1 })
	slot.popTween = tween
	tween:Play()
end

local function updateSlot(slot: SlotView, entry: ItemEntry?, takesSet: { [string]: boolean })
	if not entry then
		if slot.currentId ~= nil then
			clearSlotPicture(slot)
		end
		slot.count = 0
		slot.canPut = false
		slot.isGold = false
		slot.button.BackgroundColor3 = COLORS.SlotEmpty
		slot.countLabel.Visible = false
		applySlotStroke(slot)
		return
	end

	local meta = getItemMeta(entry.id)
	local canPut = slot.side == "left" or takesSet[entry.id] == true
	slot.count = entry.count
	slot.canPut = canPut
	slot.isGold = meta.isGold

	if slot.currentId ~= entry.id then
		clearSlotPicture(slot)
		slot.currentId = entry.id
		local pic = ItemLook.picture(slot.iconHolder, entry.id)
		if pic then
			slot.pictureFrame = pic
		end
		playPop(slot)
	end

	if slot.pictureFrame then
		slot.pictureFrame.ImageTransparency = if canPut then 0 else 0.6
	end

	slot.button.BackgroundColor3 = COLORS.SlotItem
	if entry.count > 1 then
		slot.countLabel.Text = "x" .. tostring(entry.count)
		slot.countLabel.TextTransparency = if canPut then 0 else 0.6
		slot.countLabel.TextStrokeTransparency = if canPut then 0 else 0.6
		slot.countLabel.Visible = true
	else
		slot.countLabel.Visible = false
	end

	applySlotStroke(slot)
end

local function syncSlotPool(
	pool: { SlotView },
	side: Side,
	scroll: ScrollingFrame,
	items: { ItemEntry },
	takesSet: { [string]: boolean }
)
	local needed = math.max(MIN_SLOTS, #items)
	for i = #pool + 1, needed do
		table.insert(pool, createSlot(side, scroll, i))
	end
	for i = 1, #pool do
		local slot = pool[i]
		if i <= needed then
			slot.button.Visible = true
			updateSlot(slot, items[i], takesSet)
		else
			slot.button.Visible = false
			if slot.currentId ~= nil then
				clearSlotPicture(slot)
			end
		end
	end
end

local function parseTakes(value: unknown): ({ [string]: boolean }, boolean)
	local set: { [string]: boolean } = {}
	local hasAny = false
	if typeof(value) == "string" and value ~= "" then
		for token in string.gmatch(value, "[^,]+") do
			local id = string.match(token, "^%s*(.-)%s*$")
			if id and id ~= "" then
				set[id] = true
				hasAny = true
			end
		end
	end
	return set, hasAny
end

local function parseShared(value: unknown): { SharedEntry }?
	if typeof(value) ~= "string" or value == "" then
		return nil
	end
	local list: { SharedEntry } = {}
	for token in string.gmatch(value, "[^,]+") do
		local id, attr = string.match(token, "^%s*([^=]-)%s*=%s*(.-)%s*$")
		if id and id ~= "" and attr and attr ~= "" then
			table.insert(list, { id = id, attr = attr })
		end
	end
	return list
end

local function collectStashItems(stash: Instance): { ItemEntry }
	local items: { ItemEntry } = {}
	table.clear(watchedRunAttrs)

	local sharedList = parseShared(stash:GetAttribute("Shared"))
	if sharedList then
		for _, pair in ipairs(sharedList) do
			watchedRunAttrs[pair.attr] = true
			local val = RunState:GetAttribute(pair.attr)
			if typeof(val) == "number" and val > 0 then
				table.insert(items, { id = pair.id, count = math.floor(val) })
			end
		end
		return items
	end

	for key, val in pairs(stash:GetAttributes()) do
		if string.sub(key, 1, 3) == "In_" and typeof(val) == "number" and val > 0 then
			table.insert(items, { id = string.sub(key, 4), count = math.floor(val) })
		end
	end

	table.sort(items, function(a: ItemEntry, b: ItemEntry): boolean
		local ma = getItemMeta(a.id)
		local mb = getItemMeta(b.id)
		if ma.order ~= mb.order then
			return ma.order < mb.order
		end
		return a.id < b.id
	end)

	return items
end

local function collectBagItems(takesSet: { [string]: boolean }): ({ ItemEntry }, boolean)
	local items: { ItemEntry } = {}
	local canStoreAny = false
	if type(Config.ItemOrder) == "table" then
		for _, id in ipairs(Config.ItemOrder) do
			local val = player:GetAttribute("Inv_" .. id)
			if typeof(val) == "number" and val > 0 then
				local count = math.floor(val)
				table.insert(items, { id = id, count = count })
				if takesSet[id] then
					canStoreAny = true
				end
			end
		end
	end
	return items, canStoreAny
end

local function rebuild()
	if not isOpen or not currentStash then
		return
	end

	local stash = currentStash
	local titleAttr = stash:GetAttribute("Title")
	leftTitle.Text = if typeof(titleAttr) == "string" and titleAttr ~= "" then titleAttr else "Stash"
	currentWhole = stash:GetAttribute("Whole") == true

	local takesSet, hasTakes = parseTakes(stash:GetAttribute("Takes"))
	local nextWidth = if hasTakes then PANEL_WIDTH_DUAL else PANEL_WIDTH_SINGLE
	if nextWidth ~= panelWidth then
		panelWidth = nextWidth
		panel.Size = UDim2.fromOffset(panelWidth, PANEL_HEIGHT)
		if not panelTween or panelTween.PlaybackState ~= Enum.PlaybackState.Playing then
			updateScale(true)
		else
			updateScale(false)
		end
	end

	rightHalf.Visible = hasTakes
	divider.Visible = hasTakes
	storeAllButton.Visible = hasTakes

	if hasTakes then
		leftHalf.Size = UDim2.fromOffset(254, 212)
		leftTitle.Size = UDim2.new(1, 0, 0, 28)
		takeAllButton.Size = UDim2.fromOffset(254, 38)
		infoLabel.Size = UDim2.fromOffset(532, 18)
	else
		leftHalf.Size = UDim2.fromOffset(302, 212)
		leftTitle.Size = UDim2.new(1, -46, 0, 28)
		takeAllButton.Size = UDim2.fromOffset(302, 38)
		infoLabel.Size = UDim2.fromOffset(302, 18)
	end

	local stashItems = collectStashItems(stash)
	currentStashEmpty = #stashItems == 0
	currentCanTakeAll = #stashItems > 0
	setButtonEnabled(takeAllButton, currentCanTakeAll)
	syncSlotPool(leftSlots, "left", leftScroll, stashItems, takesSet)

	if hasTakes then
		local bagItems, canStoreAny = collectBagItems(takesSet)
		local used = player:GetAttribute("SatchelUsed")
		local cap = player:GetAttribute("SatchelCap")
		local usedNum = if typeof(used) == "number" then math.floor(used) else 0
		local capNum = if typeof(cap) == "number" then math.floor(cap) else 0
		rightTitle.Text = string.format("Your bag  %d / %d", usedNum, capNum)
		rightTitle.TextColor3 = if capNum > 0 and usedNum >= capNum then COLORS.Red else COLORS.Text

		currentCanStoreAll = canStoreAny
		setButtonEnabled(storeAllButton, canStoreAny)
		syncSlotPool(rightSlots, "right", rightScroll, bagItems, takesSet)
	else
		currentCanStoreAll = false
		setButtonEnabled(storeAllButton, false)
	end

	if currentStashEmpty and tappedSide == "left" then
		tappedId = nil
		tappedSide = nil
	end
	updateInfoLine()
end

local function scheduleRebuild()
	if not isOpen or rebuildQueued then
		return
	end
	rebuildQueued = true
	task.defer(function()
		rebuildQueued = false
		if isOpen and currentStash then
			rebuild()
		end
	end)
end

local function disconnectStash()
	for _, conn in ipairs(stashConnections) do
		conn:Disconnect()
	end
	table.clear(stashConnections)
	table.clear(watchedRunAttrs)
end

local function closeStash()
	if not isOpen then
		return
	end
	isOpen = false
	currentStash = nil
	rebuildQueued = false
	hoveredId = nil
	tappedId = nil
	tappedSide = nil
	cancelActivePress()
	disconnectStash()

	closeContext.Enabled = false
	player:SetAttribute("StashOpen", false)

	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(screenGui) then
		GuiService.SelectedObject = nil
	end

	closeToken += 1
	local myToken = closeToken
	if panelTween then
		panelTween:Cancel()
	end
	local tween = TweenService:Create(panelScale, PANEL_TWEEN_INFO, { Scale = targetScale * 0.9 })
	panelTween = tween
	tween.Completed:Connect(function()
		if closeToken == myToken and not isOpen then
			screenGui.Enabled = false
		end
	end)
	tween:Play()
end

local function checkDistance()
	if not currentStash then
		return
	end
	local at = currentStash:GetAttribute("At")
	if typeof(at) ~= "Vector3" then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	local root = (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart) :: BasePart?
	if not root then
		return
	end
	local pos = root.Position
	local dx = pos.X - at.X
	local dz = pos.Z - at.Z
	if dx * dx + dz * dz > MAX_DISTANCE_SQ then
		closeStash()
	end
end

local function openStash(stash: Instance)
	if player:GetAttribute("Status") ~= "Alive" then
		return
	end

	local wasOpen = isOpen
	disconnectStash()
	cancelActivePress()
	hoveredId = nil
	tappedId = nil
	tappedSide = nil
	rebuildQueued = false

	isOpen = true
	currentStash = stash
	closeToken += 1
	closeContext.Enabled = true
	player:SetAttribute("StashOpen", true)

	table.insert(stashConnections, stash.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			closeStash()
		end
	end))

	table.insert(stashConnections, stash.AttributeChanged:Connect(function()
		scheduleRebuild()
	end))

	table.insert(stashConnections, RunState.AttributeChanged:Connect(function(attrName: string)
		if watchedRunAttrs[attrName] then
			scheduleRebuild()
		end
	end))

	table.insert(stashConnections, player.AttributeChanged:Connect(function(attrName: string)
		if attrName == "BagToggle" then
			closeStash()
		elseif attrName == "Status" then
			if player:GetAttribute("Status") ~= "Alive" then
				closeStash()
			end
		elseif attrName == "SatchelUsed" or attrName == "SatchelCap" or string.sub(attrName, 1, 4) == "Inv_" then
			scheduleRebuild()
		end
	end))

	table.insert(stashConnections, RunService.Heartbeat:Connect(checkDistance))

	screenGui.Enabled = true
	rebuild()
	updateScale(false)

	if not wasOpen then
		if panelTween then
			panelTween:Cancel()
		end
		panelScale.Scale = targetScale * 0.9
		local tween = TweenService:Create(panelScale, PANEL_TWEEN_INFO, { Scale = targetScale })
		panelTween = tween
		tween:Play()
	else
		panelScale.Scale = targetScale
	end

	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and leftSlots[1] then
		GuiService.SelectedObject = leftSlots[1].button
	end
end

UserInputService.InputChanged:Connect(function(input: InputObject)
	if not activePress or input ~= activePress.input then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch then
		if (input.Position - activePress.startPos).Magnitude > TOUCH_SCROLL_PX then
			cancelActivePress()
		end
	end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
	local press = activePress
	if not press or input ~= press.input then
		return
	end
	activePress = nil
	if press.cancelled or press.repeated or not isOpen then
		return
	end

	local slot = press.slot
	if slot.currentId ~= press.itemId or slot.count <= 0 then
		return
	end

	local shiftHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
	local count = if shiftHeld or (slot.side == "left" and currentWhole) then slot.count else 1
	fireSlotAction(slot.side, press.itemId, count)
end)

closeButton.Activated:Connect(closeStash)
closeAction.Pressed:Connect(closeStash)

takeAllButton.Activated:Connect(function()
	if isOpen and currentStash and currentCanTakeAll then
		ActionRemote:FireServer("StashTakeAll", currentStash)
	end
end)

storeAllButton.Activated:Connect(function()
	if isOpen and currentStash and currentCanStoreAll then
		ActionRemote:FireServer("StashPutAll", currentStash)
	end
end)

screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	updateScale(false)
	if isOpen and (not panelTween or panelTween.PlaybackState ~= Enum.PlaybackState.Playing) then
		panelScale.Scale = targetScale
	end
end)

player:SetAttribute("StashOpen", false)

StashRemote.OnClientEvent:Connect(function(stash: unknown)
	if typeof(stash) ~= "Instance" or stash.Parent == nil then
		closeStash()
		return
	end
	if isOpen and currentStash == stash then
		closeStash()
		return
	end
	openStash(stash)
end)
