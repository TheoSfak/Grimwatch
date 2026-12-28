-- Bag.client.luau: Grimwatch medieval survival inventory & belt panel
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))
local actionRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action")

local C = {
	panel = Color3.fromRGB(16, 14, 18),
	alt = Color3.fromRGB(26, 22, 28),
	empty = Color3.fromRGB(12, 10, 14),
	border = Color3.fromRGB(92, 74, 50),
	gold = Color3.fromRGB(245, 204, 92),
	text = Color3.fromRGB(232, 220, 196),
	dim = Color3.fromRGB(148, 138, 122),
	ember = Color3.fromRGB(240, 142, 52),
	danger = Color3.fromRGB(200, 52, 44),
	good = Color3.fromRGB(92, 174, 102),
}

local FONT_HEAD = Enum.Font.Fondamento
local FONT_BODY = Enum.Font.GothamMedium
local AXE_TIERS = { "Axe4", "Axe3", "Axe2" }
local SWORD_TIERS = { "Sword3", "Sword2", "Sword" }
local RANGED_LIST = { "Crossbow", "Handgonne", "Blunderbuss", "Musket" }

local isOpen = false
local isSmallScreen = false
local isTouch = UserInputService.TouchEnabled
local selectedSlot: number? = nil
local selectedArmour: string? = nil
local lastClickSlot: number? = nil
local lastClickTime = 0
local refreshQueued = false
local refresh: () -> ()
local hasInitialized = false

local prevCounts: { [string]: number } = {}
local currentItems: { string? } = {}
local slotRecords: { { btn: TextButton, stroke: UIStroke, scale: UIScale, vp: ViewportFrame?, itemId: string? } } = {}
local beltCards: { [string]: { btn: GuiButton, stroke: UIStroke, kind: string, id: string } } = {}
local ammoLabels: { [string]: TextLabel } = {}

local function numAttr(name: string, fallback: number): number
	local v = player:GetAttribute(name)
	return if type(v) == "number" then v else fallback
end

local function boolAttr(name: string): boolean
	return player:GetAttribute(name) == true
end

local function strAttr(name: string, fallback: string): string
	local v = player:GetAttribute(name)
	return if type(v) == "string" then v else fallback
end

local function canOpen(): boolean
	return strAttr("Status", "Alive") == "Alive" and not boolAttr("Building")
end

local function getItemMeta(id: string): (string, string)
	local items = Config.Items
	if type(items) == "table" and items[id] then
		local entry = items[id]
		return tostring(entry.Name or id), tostring(entry.Info or "")
	end
	for _, relic in Config.Relics do
		if relic.Id == id then
			return relic.Name, relic.Info
		end
	end
	local recipes = Config.Recipes
	if type(recipes) == "table" then
		for _, rec in recipes do
			if type(rec) == "table" and rec.Id == id then
				return tostring(rec.Name or id), tostring(rec.Info or "")
			end
		end
	end
	return id, ""
end

local function addCorner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: GuiObject, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local makeViewport = ItemLook.picture

-- ScreenGui and animated CanvasGroup container
local gui = Instance.new("ScreenGui")
gui.Name = "GrimwatchBag"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local canvas = Instance.new("CanvasGroup")
canvas.Name = "BagCanvas"
canvas.AnchorPoint = Vector2.new(1, 0.5)
canvas.Position = UDim2.new(1, 8, 0.5, 0)
canvas.Size = UDim2.fromOffset(350, 480)
canvas.BackgroundTransparency = 1
canvas.GroupTransparency = 1
canvas.Visible = false
canvas.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromScale(1, 1)
panel.BackgroundColor3 = C.panel
panel.BackgroundTransparency = 0.01
panel.Parent = canvas
addCorner(panel, 10)
addStroke(panel, C.border, 1.5)

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 10)
pad.PaddingBottom = UDim.new(0, 10)
pad.PaddingLeft = UDim.new(0, 12)
pad.PaddingRight = UDim.new(0, 12)
pad.Parent = panel

local panelLayout = Instance.new("UIListLayout")
panelLayout.FillDirection = Enum.FillDirection.Vertical
panelLayout.SortOrder = Enum.SortOrder.LayoutOrder
panelLayout.Padding = UDim.new(0, 8)
panelLayout.Parent = panel

-- Header: Title, Capacity Count, Close Button
local header = Instance.new("Frame")
header.LayoutOrder = 1
header.Size = UDim2.new(1, 0, 0, if isTouch then 44 else 32)
header.BackgroundTransparency = 1
header.Parent = panel

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0, 40, 1, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = FONT_HEAD
titleLabel.Text = "Bag"
titleLabel.TextColor3 = C.text
titleLabel.TextSize = 18
titleLabel.TextScaled = false
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local countLabel = Instance.new("TextLabel")
countLabel.AnchorPoint = Vector2.new(1, 0.5)
countLabel.Position = UDim2.new(1, if isTouch then -50 else -38, 0.5, 0)
countLabel.Size = UDim2.new(0, 58, 1, 0)
countLabel.BackgroundTransparency = 1
countLabel.Font = FONT_BODY
countLabel.Text = "0 / 8"
countLabel.TextColor3 = C.dim
countLabel.TextSize = 15
countLabel.TextScaled = false
countLabel.TextXAlignment = Enum.TextXAlignment.Right
countLabel.Parent = header

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, 0, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(if isTouch then 44 else 30, if isTouch then 44 else 30)
closeBtn.BackgroundColor3 = C.alt
closeBtn.Font = FONT_BODY
closeBtn.Text = "X"
closeBtn.TextColor3 = C.text
closeBtn.TextSize = 15
closeBtn.TextScaled = false
closeBtn.AutoButtonColor = true
closeBtn.Parent = header
addCorner(closeBtn, 6)
addStroke(closeBtn, C.border, 1)

-- What you wear, from head to feet
local armourRow = Instance.new("Frame")
armourRow.Name = "Armour"
armourRow.Position = UDim2.fromOffset(44, 0)
armourRow.Size = UDim2.new(1, if isTouch then -154 else -142, 1, 0)
armourRow.BackgroundTransparency = 1
armourRow.Parent = header
local armourLayout = Instance.new("UIListLayout")
armourLayout.FillDirection = Enum.FillDirection.Horizontal
armourLayout.SortOrder = Enum.SortOrder.LayoutOrder
armourLayout.VerticalAlignment = Enum.VerticalAlignment.Center
armourLayout.Padding = UDim.new(0, 4)
armourLayout.Parent = armourRow
local armourCards: { [string]: { btn: TextButton, stroke: UIStroke, kind: number, vp: ViewportFrame? } } = {}

-- Belt row: weapons + ammo
local beltFrame = Instance.new("Frame")
beltFrame.LayoutOrder = 2
beltFrame.Size = UDim2.new(1, 0, 0, 0)
beltFrame.AutomaticSize = Enum.AutomaticSize.Y
beltFrame.BackgroundColor3 = C.alt
beltFrame.Parent = panel
addCorner(beltFrame, 8)
addStroke(beltFrame, C.border, 1)

local beltPad = Instance.new("UIPadding")
beltPad.PaddingTop = UDim.new(0, 6)
beltPad.PaddingBottom = UDim.new(0, 6)
beltPad.PaddingLeft = UDim.new(0, 6)
beltPad.PaddingRight = UDim.new(0, 6)
beltPad.Parent = beltFrame

local beltLayout = Instance.new("UIListLayout")
beltLayout.FillDirection = Enum.FillDirection.Horizontal
beltLayout.Wraps = true
beltLayout.VerticalAlignment = Enum.VerticalAlignment.Center
beltLayout.SortOrder = Enum.SortOrder.LayoutOrder
beltLayout.Padding = UDim.new(0, 6)
beltLayout.Parent = beltFrame

-- Scrolling slot grid
local gridScroll = Instance.new("ScrollingFrame")
gridScroll.LayoutOrder = 3
gridScroll.Size = UDim2.new(1, 0, 0, 220)
gridScroll.BackgroundTransparency = 1
gridScroll.BorderSizePixel = 0
gridScroll.ScrollBarThickness = 4
gridScroll.ScrollBarImageColor3 = C.border
gridScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
gridScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
gridScroll.Parent = panel

local gridPad = Instance.new("UIPadding")
gridPad.PaddingTop = UDim.new(0, 2)
gridPad.PaddingBottom = UDim.new(0, 2)
gridPad.PaddingLeft = UDim.new(0, 2)
gridPad.PaddingRight = UDim.new(0, 4)
gridPad.Parent = gridScroll

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.fromOffset(58, 58)
gridLayout.CellPadding = UDim2.fromOffset(6, 6)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = gridScroll

-- Detail panel below grid
local detailFrame = Instance.new("Frame")
detailFrame.LayoutOrder = 4
detailFrame.Size = UDim2.new(1, 0, 0, if isTouch then 116 else 104)
detailFrame.BackgroundColor3 = C.alt
detailFrame.Parent = panel
addCorner(detailFrame, 8)
addStroke(detailFrame, C.border, 1)

local detailPad = Instance.new("UIPadding")
detailPad.PaddingTop = UDim.new(0, 8)
detailPad.PaddingBottom = UDim.new(0, 8)
detailPad.PaddingLeft = UDim.new(0, 10)
detailPad.PaddingRight = UDim.new(0, 10)
detailPad.Parent = detailFrame

local emptyDetail = Instance.new("TextLabel")
emptyDetail.Size = UDim2.fromScale(1, 1)
emptyDetail.BackgroundTransparency = 1
emptyDetail.Font = FONT_BODY
emptyDetail.Text = "Choose an item to eat, use or drop it."
emptyDetail.TextColor3 = C.dim
emptyDetail.TextSize = 14
emptyDetail.TextScaled = false
emptyDetail.TextWrapped = true
emptyDetail.Parent = detailFrame

local detailContent = Instance.new("Frame")
detailContent.Size = UDim2.fromScale(1, 1)
detailContent.BackgroundTransparency = 1
detailContent.Visible = false
detailContent.Parent = detailFrame

local detailName = Instance.new("TextLabel")
detailName.Size = UDim2.new(1, 0, 0, 22)
detailName.BackgroundTransparency = 1
detailName.Font = FONT_HEAD
detailName.Text = ""
detailName.TextColor3 = C.text
detailName.TextSize = 18
detailName.TextScaled = false
detailName.TextXAlignment = Enum.TextXAlignment.Left
detailName.TextTruncate = Enum.TextTruncate.AtEnd
detailName.Parent = detailContent

local detailInfo = Instance.new("TextLabel")
detailInfo.Position = UDim2.fromOffset(0, 22)
detailInfo.Size = UDim2.new(1, 0, 0, 32)
detailInfo.BackgroundTransparency = 1
detailInfo.Font = FONT_BODY
detailInfo.Text = ""
detailInfo.TextColor3 = C.dim
detailInfo.TextSize = 13
detailInfo.TextScaled = false
detailInfo.TextWrapped = true
detailInfo.TextXAlignment = Enum.TextXAlignment.Left
detailInfo.TextYAlignment = Enum.TextYAlignment.Top
detailInfo.Parent = detailContent

local btnRow = Instance.new("Frame")
btnRow.AnchorPoint = Vector2.new(0, 1)
btnRow.Position = UDim2.fromScale(0, 1)
btnRow.Size = UDim2.new(1, 0, 0, if isTouch then 44 else 32)
btnRow.BackgroundTransparency = 1
btnRow.Parent = detailContent

local btnRowLayout = Instance.new("UIListLayout")
btnRowLayout.FillDirection = Enum.FillDirection.Horizontal
btnRowLayout.SortOrder = Enum.SortOrder.LayoutOrder
btnRowLayout.Padding = UDim.new(0, 8)
btnRowLayout.Parent = btnRow

local function makeActionBtn(label: string, order: number, borderCol: Color3): TextButton
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = order
	btn.Size = UDim2.new(0, 76, 1, 0)
	btn.BackgroundColor3 = C.panel
	btn.Font = FONT_BODY
	btn.Text = label
	btn.TextColor3 = C.text
	btn.TextSize = 14
	btn.TextScaled = false
	btn.Parent = btnRow
	addCorner(btn, 6)
	addStroke(btn, borderCol, 1.2)
	return btn
end

local eatBtn = makeActionBtn("Eat", 1, C.good)
local useBtn = makeActionBtn("Use", 2, C.good)
local dropBtn = makeActionBtn("Drop", 3, C.border)

-- Hover tooltip
local tooltip = Instance.new("TextLabel")
tooltip.AutomaticSize = Enum.AutomaticSize.XY
tooltip.BackgroundColor3 = C.panel
tooltip.Font = FONT_BODY
tooltip.Text = ""
tooltip.TextColor3 = C.text
tooltip.TextSize = 13
tooltip.TextScaled = false
tooltip.Visible = false
tooltip.ZIndex = 30
tooltip.Parent = gui
addCorner(tooltip, 5)
addStroke(tooltip, C.border, 1)
local tipPad = Instance.new("UIPadding")
tipPad.PaddingTop = UDim.new(0, 4)
tipPad.PaddingBottom = UDim.new(0, 4)
tipPad.PaddingLeft = UDim.new(0, 8)
tipPad.PaddingRight = UDim.new(0, 8)
tipPad.Parent = tooltip

local function attachHover(target: GuiObject, getTitle: () -> string?)
	target.MouseEnter:Connect(function()
		local name = getTitle()
		if name and name ~= "" then
			tooltip.Text = name
			local pos = target.AbsolutePosition
			tooltip.Position = UDim2.fromOffset(math.max(8, pos.X - 8), math.max(8, pos.Y - 28))
			tooltip.Visible = true
		end
	end)
	target.MouseLeave:Connect(function()
		tooltip.Visible = false
	end)
end

local NO_ARMOUR = { Head = "No helmet", Chest = "No armour", Legs = "No leg armour", Hands = "No gloves", Feet = "No boots" }

local function updateDetail()
	local id = if selectedSlot then currentItems[selectedSlot] else nil
	detailContent.Size = UDim2.fromScale(1, 1)
	if selectedArmour then
		local slot = selectedArmour
		local kind = Config.armourKind(player, slot)
		local name, info = getItemMeta(slot .. kind)
		detailName.Text = if kind > 0 then name else NO_ARMOUR[slot] .. " yet"
		detailInfo.Size = UDim2.new(1, 0, 1, -22)
		detailInfo.Text = if kind > 0 then info else "Make some at the craft table, or look in chests"
		local all = math.floor(Config.armourOf(player) * 100 + 0.5)
		if Screen.phone(gui) then
			detailName.Text ..= string.format("   (all you wear: %d%% less)", all)
		else
			detailInfo.Text ..= string.format("\nAll you wear: blows hurt %d%% less", all)
		end
		eatBtn.Visible, useBtn.Visible, dropBtn.Visible = false, false, false
		emptyDetail.Visible = false
		detailContent.Visible = true
		return
	end
	detailInfo.Size = UDim2.new(1, 0, 0, 32)
	if not id then
		selectedSlot = nil
		emptyDetail.Visible = true
		detailContent.Visible = false
		return
	end
	local name, info = getItemMeta(id)
	detailName.Text = name
	detailInfo.Text = info
	eatBtn.Visible = type(Config.Food) == "table" and Config.Food[id] ~= nil
	useBtn.Visible = id == "Candle" or type(Config.Heal) == "table" and Config.Heal[id] ~= nil
	dropBtn.Visible = true
	emptyDetail.Visible = false
	detailContent.Visible = true
end

local function popSlot(rec)
	rec.scale.Scale = 0.6
	TweenService:Create(rec.scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
	rec.stroke.Color = C.gold
	rec.stroke.Thickness = 2
	task.delay(0.26, function()
		if rec.btn.Parent then
			local idx = rec.btn.LayoutOrder
			local isSel = selectedSlot == idx and currentItems[idx] ~= nil
			TweenService:Create(rec.stroke, TweenInfo.new(0.2), {
				Color = if isSel then C.ember else C.border,
				Thickness = if isSel then 2 else 1.2,
			}):Play()
		end
	end)
end

local function getOrCreateSlot(index: number)
	local existing = slotRecords[index]
	if existing then
		return existing
	end
	local btn = Instance.new("TextButton")
	btn.Name = "Slot" .. tostring(index)
	btn.LayoutOrder = index
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.Selectable = true
	btn.BackgroundColor3 = C.empty
	btn.Parent = gridScroll
	addCorner(btn, 8)
	local stroke = addStroke(btn, C.border, 1.2)
	local scale = Instance.new("UIScale")
	scale.Parent = btn

	local rec = { btn = btn, stroke = stroke, scale = scale, vp = nil, itemId = nil }
	slotRecords[index] = rec

	attachHover(btn, function()
		local id = currentItems[index]
		if not id then
			return nil
		end
		local name = getItemMeta(id)
		return name
	end)

	btn.Activated:Connect(function()
		local id = currentItems[index]
		selectedArmour = nil
		if not id then
			selectedSlot = nil
			updateDetail()
			for i, r in slotRecords do
				r.stroke.Color = C.border
				r.stroke.Thickness = 1.2
				if i > #currentItems then
					break
				end
			end
			return
		end

		local now = os.clock()
		local isDouble = (lastClickSlot == index) and (now - lastClickTime <= 0.35)
		lastClickSlot = index
		lastClickTime = now

		if isDouble then
			lastClickTime = 0
			if type(Config.Food) == "table" and Config.Food[id] ~= nil then
				actionRemote:FireServer("Eat", id)
			elseif type(Config.Heal) == "table" and Config.Heal[id] ~= nil then
				actionRemote:FireServer("Heal", id)
			elseif id == "Candle" then
				actionRemote:FireServer("Light", id)
			end
		end

		selectedSlot = index
		for i, r in slotRecords do
			if r.btn.Visible then
				local sel = (i == index)
				r.stroke.Color = if sel then C.ember else C.border
				r.stroke.Thickness = if sel then 2 else 1.2
			end
		end
		updateDetail()
	end)

	return rec
end

local function syncArmour()
	for order, slot in Config.Armour.Slots do
		local card = armourCards[slot]
		if not card then
			local btn = Instance.new("TextButton")
			btn.Name = slot
			btn.LayoutOrder = order
			btn.Text = ""
			btn.AutoButtonColor = false
			btn.Parent = armourRow
			addCorner(btn, 6)
			card = { btn = btn, stroke = addStroke(btn, C.border, 1), kind = -1, vp = nil }
			armourCards[slot] = card
			attachHover(btn, function()
				local kind = Config.armourKind(player, slot)
				local name = getItemMeta(slot .. kind)
				return if kind > 0 then name else NO_ARMOUR[slot]
			end)
			btn.Activated:Connect(function()
				selectedArmour = if selectedArmour == slot then nil else slot
				selectedSlot = nil
				refresh()
			end)
		end
		local size = if isTouch then 34 else 30
		card.btn.Size = UDim2.fromOffset(size, size)
		local kind = Config.armourKind(player, slot)
		if card.kind ~= kind then
			card.kind = kind
			if card.vp then
				card.vp:Destroy()
			end
			card.vp = makeViewport(card.btn, slot .. math.max(kind, 1))
			card.vp.ImageTransparency = if kind > 0 then 0 else 0.82 -- a shadow of what could be there
			card.btn.BackgroundColor3 = if kind > 0 then C.alt else C.empty
		end
		card.stroke.Color = if selectedArmour == slot then C.ember elseif kind == 3 then C.gold else C.border
		card.stroke.Thickness = if selectedArmour == slot then 2 else 1
	end
end

local function syncBelt()
	local weapons: { { kind: string, id: string, order: number } } = {}
	local bestAxe = "Axe"
	for _, tier in AXE_TIERS do
		if boolAttr("Own_" .. tier) then
			bestAxe = tier
			break
		end
	end
	table.insert(weapons, { kind = "Axe", id = bestAxe, order = 1 })

	for _, tier in SWORD_TIERS do
		if boolAttr("Own_" .. tier) then
			table.insert(weapons, { kind = "Sword", id = tier, order = 2 })
			break
		end
	end

	for i, gunId in RANGED_LIST do
		if boolAttr("Own_" .. gunId) then
			table.insert(weapons, { kind = "Gun", id = gunId, order = 2 + i })
		end
	end

	local wanted: { [string]: boolean } = {}
	local equipType = strAttr("Equipped", "Axe")
	local equipGun = strAttr("Gun", "")
	local beltSize = if isTouch then 44 elseif isSmallScreen then 36 else 40

	for _, w in weapons do
		local key = w.kind .. ":" .. w.id
		wanted[key] = true
		local card = beltCards[key]
		if not card then
			local btn = Instance.new("TextButton")
			btn.Name = key
			btn.Text = ""
			btn.AutoButtonColor = false
			btn.BackgroundColor3 = C.panel
			btn.Parent = beltFrame
			addCorner(btn, 7)
			local stroke = addStroke(btn, C.border, 1.2)
			makeViewport(btn, w.id)
			attachHover(btn, function()
				local name = getItemMeta(w.id)
				return name
			end)
			btn.Activated:Connect(function()
				if w.kind == "Gun" then
					actionRemote:FireServer("PickGun", w.id)
					if strAttr("Equipped", "") ~= "Gun" then
						actionRemote:FireServer("Equip", "Gun")
					end
				else
					actionRemote:FireServer("Equip", w.kind)
				end
			end)
			card = { btn = btn, stroke = stroke, kind = w.kind, id = w.id }
			beltCards[key] = card
		end

		card.btn.LayoutOrder = w.order
		card.btn.Size = UDim2.fromOffset(beltSize, beltSize)
		local inHand = (w.kind == equipType) and (w.kind ~= "Gun" or w.id == equipGun)
		card.stroke.Color = if inHand then C.ember else C.border
		card.stroke.Thickness = if inHand then 2 else 1.2
	end

	for key, card in beltCards do
		if not wanted[key] then
			card.btn:Destroy()
			beltCards[key] = nil
		end
	end

	local ammoSpecs = {
		{ id = "Bolt", text = "Bolts x" .. tostring(numAttr("Kit_Bolt", 0)), order = 20 },
		{ id = "FireBolt", text = "Fire bolts x" .. tostring(numAttr("Kit_FireBolt", 0)), order = 21 },
		{ id = "Shot", text = "Shot x" .. tostring(numAttr("Kit_Shot", 0)), order = 21 },
	}
	for _, spec in ammoSpecs do
		local lbl = ammoLabels[spec.id]
		if not lbl then
			local chip = Instance.new("Frame")
			chip.Name = "Ammo_" .. spec.id
			chip.LayoutOrder = spec.order
			chip.AutomaticSize = Enum.AutomaticSize.X
			chip.Size = UDim2.fromOffset(0, if isTouch then 44 else 32)
			chip.BackgroundColor3 = C.panel
			chip.Parent = beltFrame
			addCorner(chip, 6)
			addStroke(chip, C.border, 1)

			local chipLayout = Instance.new("UIListLayout")
			chipLayout.FillDirection = Enum.FillDirection.Horizontal
			chipLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			chipLayout.Padding = UDim.new(0, 4)
			chipLayout.Parent = chip

			local cp = Instance.new("UIPadding")
			cp.PaddingLeft = UDim.new(0, 4)
			cp.PaddingRight = UDim.new(0, 7)
			cp.Parent = chip

			local iconBox = Instance.new("Frame")
			iconBox.Size = UDim2.fromOffset(24, 24)
			iconBox.BackgroundTransparency = 1
			iconBox.Parent = chip
			makeViewport(iconBox, spec.id)

			lbl = Instance.new("TextLabel")
			lbl.AutomaticSize = Enum.AutomaticSize.X
			lbl.Size = UDim2.fromOffset(0, 22)
			lbl.BackgroundTransparency = 1
			lbl.Font = FONT_BODY
			lbl.TextColor3 = C.text
			lbl.TextSize = 13
			lbl.TextScaled = false
			lbl.Parent = chip
			ammoLabels[spec.id] = lbl
		end
		lbl.Text = spec.text
		local chip = lbl.Parent :: Frame
		chip.Visible = numAttr("Kit_" .. spec.id, 0) > 0
	end
end

local function updateLayout()
	local screen = gui.AbsoluteSize
	if screen.X <= 0 or screen.Y <= 0 then
		return
	end
	isSmallScreen = screen.Y < 500
	local cols = if isSmallScreen then 7 else 5
	local padPx = 6

	-- A phone has no room for words: the slots, and one line with the chosen item and its buttons
	local phone = Screen.phone(gui)
	local guns = 0
	for _, card in beltCards do
		guns += if card.kind == "Gun" then 1 else 0
	end
	beltFrame.Visible = not phone or guns > 1
	panelLayout.Padding = UDim.new(0, if phone then 5 else 8)
	pad.PaddingTop = UDim.new(0, if phone then 5 else 10)
	pad.PaddingBottom = UDim.new(0, if phone then 6 else 10)
	header.Size = UDim2.new(1, 0, 0, if phone then 40 elseif isTouch then 44 else 32)
	detailFrame.Size = UDim2.new(1, 0, 0, if phone then 52 elseif isTouch then 116 else 104)
	detailPad.PaddingTop = UDim.new(0, if phone then 4 else 8)
	detailPad.PaddingBottom = UDim.new(0, if phone then 4 else 8)
	detailInfo.Visible = not phone or selectedArmour ~= nil
	detailName.Size = if phone and not selectedArmour then UDim2.new(1, -170, 1, 0) else UDim2.new(1, 0, 0, if phone then 16 else 22)
	detailInfo.Position = UDim2.fromOffset(0, if phone then 16 else 22)
	btnRowLayout.HorizontalAlignment = if phone then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left
	emptyDetail.Text = if phone then "Tap an item" else "Choose an item to eat, use or drop it."
	local maxW = math.max(220, screen.X - 20)
	local maxH = math.max(220, screen.Y - 16)

	local slotSize = if isSmallScreen then 44 else 58
	if isTouch then
		slotSize = math.max(slotSize, 44)
	end
	local maxSlotForW = math.floor((maxW - 32 - (cols - 1) * padPx) / cols)
	slotSize = math.clamp(slotSize, 32, math.max(32, maxSlotForW))

	gridLayout.CellSize = UDim2.fromOffset(slotSize, slotSize)
	gridLayout.CellPadding = UDim2.fromOffset(padPx, padPx)

	local panelW = math.min(maxW, cols * slotSize + (cols - 1) * padPx + 32)
	local cap = math.max(1, numAttr("SatchelCap", 8))
	local rows = math.ceil(cap / cols)
	local desiredGridH = rows * slotSize + math.max(0, rows - 1) * padPx + 6

	local beltH = if beltFrame.Visible then beltFrame.AbsoluteSize.Y else 0
	local fixedH = header.Size.Y.Offset + beltH + detailFrame.Size.Y.Offset + if phone then 28 else 48
	local availGridH = math.max(slotSize + 8, maxH - fixedH)
	local gridH = math.min(desiredGridH, availGridH)
	gridScroll.Size = UDim2.new(1, 0, 0, gridH)

	local totalH = math.min(maxH, fixedH + gridH)
	canvas.Size = UDim2.fromOffset(panelW, totalH)

	local rightOffset = if isSmallScreen then -8 else -16
	local targetX = if isOpen then rightOffset else (rightOffset + 24)
	canvas.Position = UDim2.new(1, targetX, 0.5, 0)
end

local function setOpen(openState: boolean)
	if openState and not canOpen() then
		openState = false
	end
	if isOpen == openState then
		return
	end
	isOpen = openState
	tooltip.Visible = false
	local rightOffset = if isSmallScreen then -8 else -16
	local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	if isOpen then
		updateLayout()
		canvas.Position = UDim2.new(1, rightOffset + 24, 0.5, 0)
		canvas.GroupTransparency = 1
		canvas.Visible = true
		TweenService:Create(canvas, info, {
			Position = UDim2.new(1, rightOffset, 0.5, 0),
			GroupTransparency = 0,
		}):Play()
	else
		local tw = TweenService:Create(canvas, info, {
			Position = UDim2.new(1, rightOffset + 24, 0.5, 0),
			GroupTransparency = 1,
		})
		tw.Completed:Connect(function()
			if not isOpen then
				canvas.Visible = false
			end
		end)
		tw:Play()
	end
end

function refresh()
	refreshQueued = false
	if not canOpen() and isOpen then
		setOpen(false)
	end

	local cap = math.max(0, numAttr("SatchelCap", 8))
	local newItems: { string? } = {}
	local newCounts: { [string]: number } = {}
	local itemOrder = if type(Config.ItemOrder) == "table" then Config.ItemOrder else {}

	for _, id in itemOrder do
		local count = math.max(0, math.floor(numAttr("Inv_" .. tostring(id), 0)))
		if count > 0 then
			newCounts[id] = count
			for _ = 1, count do
				if #newItems < cap then
					table.insert(newItems, id)
				end
			end
		end
	end

	-- Mark only newly gained instances per item id so shifting doesn't pop
	local newlyArrived: { [number]: boolean } = {}
	if hasInitialized then
		local gainedLeft: { [string]: number } = {}
		for id, cnt in newCounts do
			local delta = cnt - (prevCounts[id] or 0)
			if delta > 0 then
				gainedLeft[id] = delta
			end
		end
		for i = #newItems, 1, -1 do
			local id = newItems[i]
			if id and gainedLeft[id] and gainedLeft[id] > 0 then
				newlyArrived[i] = true
				gainedLeft[id] -= 1
			end
		end
	end

	currentItems = newItems
	prevCounts = newCounts
	hasInitialized = true

	local usedAttr = player:GetAttribute("SatchelUsed")
	local used = if type(usedAttr) == "number" then usedAttr else #newItems
	countLabel.Text = string.format("%d / %d", used, cap)
	countLabel.TextColor3 = if used >= cap and cap > 0 then C.danger else C.dim

	for i = 1, cap do
		local rec = getOrCreateSlot(i)
		local itemId = newItems[i]
		rec.btn.Visible = true
		rec.btn.BackgroundColor3 = if itemId then C.alt else C.empty
		local isSel = (selectedSlot == i) and (itemId ~= nil)
		rec.stroke.Color = if isSel then C.ember else C.border
		rec.stroke.Thickness = if isSel then 2 else 1.2

		if rec.itemId ~= itemId then
			if rec.vp then
				rec.vp:Destroy()
				rec.vp = nil
			end
			rec.itemId = itemId
			if itemId then
				rec.vp = makeViewport(rec.btn, itemId)
			end
		end
		if newlyArrived[i] then
			popSlot(rec)
		end
	end

	for i = cap + 1, #slotRecords do
		local rec = slotRecords[i]
		rec.btn.Visible = false
		if rec.vp then
			rec.vp:Destroy()
			rec.vp = nil
			rec.itemId = nil
		end
	end

	syncBelt()
	syncArmour()
	updateDetail()
	updateLayout()
end

local function scheduleRefresh()
	if refreshQueued then
		return
	end
	refreshQueued = true
	task.defer(refresh)
end

-- Detail action buttons
eatBtn.Activated:Connect(function()
	local id = if selectedSlot then currentItems[selectedSlot] else nil
	if id then
		actionRemote:FireServer("Eat", id)
	end
end)

useBtn.Activated:Connect(function()
	local id = if selectedSlot then currentItems[selectedSlot] else nil
	if id then
		actionRemote:FireServer(id == "Candle" and "Light" or "Heal", id)
	end
end)

dropBtn.Activated:Connect(function()
	local id = if selectedSlot then currentItems[selectedSlot] else nil
	if id then
		actionRemote:FireServer("Drop", id)
	end
end)

closeBtn.Activated:Connect(function()
	setOpen(false)
end)

-- InputContext / InputAction / InputBinding toggle setup
local context = Instance.new("InputContext")
context.Name = "GrimwatchBagInput"
local input = Instance.new("InputAction")
input.Name = "ToggleBag"
input.Type = Enum.InputActionType.Bool

for _, keyCode in { Enum.KeyCode.Tab, Enum.KeyCode.I, Enum.KeyCode.ButtonSelect } do
	local binding = Instance.new("InputBinding")
	binding.KeyCode = keyCode
	binding.Parent = input
end

input.Pressed:Connect(function()
	setOpen(not isOpen)
end)
input.Parent = context
context.Parent = ReplicatedStorage

script.Destroying:Connect(function()
	context:Destroy()
end)

player:GetAttributeChangedSignal("BagToggle"):Connect(function()
	setOpen(not isOpen)
end)

player.AttributeChanged:Connect(function(attrName: string)
	if attrName == "BagToggle" then
		return
	end
	if (attrName == "Status" or attrName == "Building") and not canOpen() or attrName == "StashOpen" and boolAttr("StashOpen") then
		setOpen(false) -- the window of a chest shows the bag too
	end
	scheduleRefresh()
end)

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateLayout)

refresh()
