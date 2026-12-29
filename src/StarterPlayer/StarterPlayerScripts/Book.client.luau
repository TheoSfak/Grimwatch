-- Small cards the first time you meet something, and the "?" book that keeps them. Made by Antigravity.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local Tips = require(ReplicatedStorage:WaitForChild("Tips"))
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))
local Mode = require(ReplicatedStorage:WaitForChild("Mode"))

local isLobby = Mode.isLobby()
local runState = nil
local profileRemote = ReplicatedStorage:WaitForChild("Profile")
if not isLobby then
	runState = ReplicatedStorage:WaitForChild("RunState")
end

local COLOR_IRON = Color3.fromRGB(16, 14, 18)
local COLOR_BORDER = Color3.fromRGB(92, 74, 50)
local COLOR_GOLD = Color3.fromRGB(245, 204, 92)
local COLOR_TEXT = Color3.fromRGB(232, 220, 196)
local COLOR_DIM = Color3.fromRGB(148, 138, 122)
local COLOR_EMBER = Color3.fromRGB(240, 142, 52)
local COLOR_ROW = Color3.fromRGB(24, 21, 28)
local COLOR_ROW_BORDER = Color3.fromRGB(58, 48, 36)
local COLOR_DISC_OFF = Color3.fromRGB(56, 54, 60)

local CARD_WIDTH = 236
local CARD_TOP_Y = 54
local CARD_HIDDEN_X = -246
local CARD_SHOWN_X = 10
local CARD_TWEEN_TIME = 0.25

local ENEMY_TIP_BY_NAME = {
	Wolf = "Wolf",
	AlphaWolf = "Wolf",
	Bear = "Bear",
	Boar = "Boar",
	Spider = "Spider",
	Rook = "Rook",
	Gargoyle = "Gargoyle",
	Goblin = "Goblin",
	Orc = "Orc",
	Oathbroken = "Raider",
}

local INVENTORY_IDS = {
	"RawMeat",
	"Berries",
	"Pelt",
	"Silk",
	"AshQuill",
	"StoneShard",
	"Iron",
	"Coal",
	"Copper",
	"Gold",
	"Powder",
	"Sigil",
}

local deedsList = (Config and Config.Deeds) or {}
local tipById = {}
for _, tip in ipairs(Tips) do
	if tip and tip.Id then
		tipById[tip.Id] = tip
	end
end

local localMet = {}
local metSet = {}
local deedSet = {}
local initialMetLoaded = false
local initialDeedsLoaded = false
local hasNewEntry = false

local tipQueue = {}
local queuedIds = {}
local activeTipId = nil
local currentCardDismiss = nil
local cooldownUntil = 0

local activePage = "Met"
local bookOpenedOnce = false
local pictureBuildRunning = false
local metRows = {}
local deedRows = {}

-- Helpers

local function parseCsv(value)
	local set = {}
	if type(value) ~= "string" then
		return set
	end
	for token in string.gmatch(value, "[^,]+") do
		local trimmed = string.match(token, "^%s*(.-)%s*$")
		if trimmed and trimmed ~= "" then
			set[trimmed] = true
		end
	end
	return set
end

local function getRunState(name)
	if not runState then
		return nil
	end
	local attr = runState:GetAttribute(name)
	if attr ~= nil then
		return attr
	end
	local child = runState:FindFirstChild(name)
	if child and child:IsA("ValueBase") then
		return child.Value
	end
	return nil
end

local function flatDist(a, b)
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function getModelPosition(obj)
	if not obj then
		return nil
	end
	if obj:IsA("BasePart") then
		return obj.Position
	end
	if obj:IsA("Model") then
		local part = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart
		if part and part:IsA("BasePart") then
			return part.Position
		end
		if #obj:GetChildren() > 0 then
			return obj:GetPivot().Position
		end
	end
	return nil
end

local function addCorner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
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

local function addPadding(parent, top, right, bottom, left)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, top)
	pad.PaddingRight = UDim.new(0, right)
	pad.PaddingBottom = UDim.new(0, bottom)
	pad.PaddingLeft = UDim.new(0, left)
	pad.Parent = parent
	return pad
end

local function clearChildren(frame)
	for _, child in ipairs(frame:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function buildPicture(frame, picture)
	if not picture then
		return
	end
	if picture.Item ~= nil then
		ItemLook.picture(frame, picture.Item)
	elseif picture.Model ~= nil then
		local models = ReplicatedStorage:FindFirstChild("Models")
		local template = models and models:FindFirstChild(picture.Model)
		if template then
			ItemLook.picture(frame, template:Clone())
		end
	elseif picture.Sign ~= nil then
		local label = Instance.new("TextLabel")
		label.Name = "Sign"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = tostring(picture.Sign)
		label.TextSize = 30
		label.TextColor3 = COLOR_TEXT
		label.Font = Enum.Font.GothamMedium
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextYAlignment = Enum.TextYAlignment.Center
		label.Parent = frame
	end
end

-- Root ScreenGui

local gui = Instance.new("ScreenGui")
gui.Name = "Book"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 6
gui.Parent = playerGui

local root = Instance.new("Frame")
root.Name = "Root"
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
root.BackgroundTransparency = 1
root.Parent = gui

local uiScale, scaleChanged = Screen.fit(gui, root)

-- The tip cards lie behind every window, the book in front
local cardGui = gui:Clone()
cardGui.Name = "TipCards"
cardGui.DisplayOrder = 2
cardGui:ClearAllChildren()
local cardRoot = Instance.new("Frame")
cardRoot.Name = "Root"
cardRoot.AnchorPoint = root.AnchorPoint
cardRoot.Position = root.Position
cardRoot.BackgroundTransparency = 1
cardRoot.Parent = cardGui
cardGui.Parent = gui.Parent
Screen.fit(cardGui, cardRoot)

local function getRootSize()
	local size = root.Size
	if size.X.Offset > 0 and size.Y.Offset > 0 then
		return size.X.Offset, size.Y.Offset
	end
	local scale = (uiScale and uiScale.Scale) or 1
	if scale <= 0 then
		scale = 1
	end
	return root.AbsoluteSize.X / scale, root.AbsoluteSize.Y / scale
end

-- "?" Button

local bookButton = Instance.new("TextButton")
bookButton.Name = "BookButton"
-- At the right end of the strip of Roblox's own buttons: the chat window never lies over that
local helpStrip = Instance.new("ScreenGui")
helpStrip.Name = "HelpButton"
helpStrip.ResetOnSpawn = false
helpStrip.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
helpStrip.DisplayOrder = 6
helpStrip.Parent = playerGui
bookButton.AnchorPoint = Vector2.new(1, 0.5)
bookButton.Position = UDim2.new(1, -8, 0.5, 0)
bookButton.Size = UDim2.fromOffset(40, 40)
bookButton.BackgroundColor3 = COLOR_IRON
bookButton.BackgroundTransparency = 0.25
bookButton.AutoButtonColor = false
bookButton.Font = Enum.Font.Fondamento
bookButton.Text = "?"
bookButton.TextSize = 22
bookButton.TextColor3 = COLOR_GOLD
bookButton.Visible = false
bookButton.Parent = helpStrip
addCorner(bookButton, UDim.new(0.5, 0))
addStroke(bookButton, COLOR_BORDER, 1)

local emberDot = Instance.new("Frame")
emberDot.Name = "EmberDot"
emberDot.AnchorPoint = Vector2.new(1, 0)
emberDot.Position = UDim2.new(1, -1, 0, 1)
emberDot.Size = UDim2.fromOffset(9, 9)
emberDot.BackgroundColor3 = COLOR_EMBER
emberDot.BorderSizePixel = 0
emberDot.Visible = false
emberDot.Parent = bookButton
addCorner(emberDot, UDim.new(0.5, 0))

-- Tip Card

local card = Instance.new("Frame")
card.Name = "TipCard"
card.Position = UDim2.fromOffset(CARD_HIDDEN_X, CARD_TOP_Y)
card.Size = UDim2.fromOffset(CARD_WIDTH, 0)
card.AutomaticSize = Enum.AutomaticSize.Y
card.BackgroundColor3 = COLOR_IRON
card.BackgroundTransparency = 0.12
card.ClipsDescendants = true
card.Visible = false
card.Parent = cardRoot
addCorner(card, UDim.new(0, 8))
addStroke(card, COLOR_BORDER, 1)

local cardSizeConstraint = Instance.new("UISizeConstraint")
cardSizeConstraint.MinSize = Vector2.new(CARD_WIDTH, 0)
cardSizeConstraint.MaxSize = Vector2.new(CARD_WIDTH, 115)
cardSizeConstraint.Parent = card

local cardStrip = Instance.new("Frame")
cardStrip.Name = "GoldStrip"
cardStrip.Position = UDim2.fromOffset(0, 0)
cardStrip.Size = UDim2.new(0, 3, 1, 0)
cardStrip.BackgroundColor3 = COLOR_GOLD
cardStrip.BorderSizePixel = 0
cardStrip.ZIndex = 2
cardStrip.Parent = card

local cardContent = Instance.new("Frame")
cardContent.Name = "Content"
cardContent.Size = UDim2.new(1, 0, 0, 0)
cardContent.AutomaticSize = Enum.AutomaticSize.Y
cardContent.BackgroundTransparency = 1
cardContent.Parent = card
addPadding(cardContent, 8, 10, 8, 11)

local cardPicBox = Instance.new("Frame")
cardPicBox.Name = "Picture"
cardPicBox.Position = UDim2.fromOffset(0, 0)
cardPicBox.Size = UDim2.fromOffset(46, 46)
cardPicBox.BackgroundColor3 = COLOR_ROW
cardPicBox.BackgroundTransparency = 0.3
cardPicBox.Parent = cardContent
addCorner(cardPicBox, UDim.new(0, 6))

local cardTextBox = Instance.new("Frame")
cardTextBox.Name = "TextBox"
cardTextBox.Position = UDim2.fromOffset(54, 0)
cardTextBox.Size = UDim2.new(1, -54, 0, 0)
cardTextBox.AutomaticSize = Enum.AutomaticSize.Y
cardTextBox.BackgroundTransparency = 1
cardTextBox.Parent = cardContent

local cardTextLayout = Instance.new("UIListLayout")
cardTextLayout.SortOrder = Enum.SortOrder.LayoutOrder
cardTextLayout.Padding = UDim.new(0, 2)
cardTextLayout.Parent = cardTextBox

local cardTitle = Instance.new("TextLabel")
cardTitle.Name = "Title"
cardTitle.LayoutOrder = 1
cardTitle.Size = UDim2.new(1, 0, 0, 0)
cardTitle.AutomaticSize = Enum.AutomaticSize.Y
cardTitle.BackgroundTransparency = 1
cardTitle.Font = Enum.Font.Fondamento
cardTitle.TextSize = 18
cardTitle.TextColor3 = COLOR_GOLD
cardTitle.TextXAlignment = Enum.TextXAlignment.Left
cardTitle.TextWrapped = true
cardTitle.Text = ""
cardTitle.Parent = cardTextBox

local cardBody = Instance.new("TextLabel")
cardBody.Name = "Body"
cardBody.LayoutOrder = 2
cardBody.Size = UDim2.new(1, 0, 0, 0)
cardBody.AutomaticSize = Enum.AutomaticSize.Y
cardBody.BackgroundTransparency = 1
cardBody.Font = Enum.Font.GothamMedium
cardBody.TextSize = 14
cardBody.TextColor3 = COLOR_TEXT
cardBody.TextXAlignment = Enum.TextXAlignment.Left
cardBody.TextWrapped = true
cardBody.Text = ""
cardBody.Parent = cardTextBox

local cardTapButton = Instance.new("TextButton")
cardTapButton.Name = "TapArea"
cardTapButton.Size = UDim2.fromScale(1, 1)
cardTapButton.BackgroundTransparency = 1
cardTapButton.AutoButtonColor = false
cardTapButton.Text = ""
cardTapButton.ZIndex = 10
cardTapButton.Parent = card

-- Watcher's Book Panel

local bookPanel = Instance.new("Frame")
bookPanel.Name = "BookPanel"
bookPanel.AnchorPoint = Vector2.new(0.5, 0.5)
bookPanel.Position = UDim2.fromScale(0.5, 0.5)
bookPanel.Size = UDim2.fromOffset(454, 254)
bookPanel.BackgroundColor3 = COLOR_IRON
bookPanel.BackgroundTransparency = 0 -- it may lie over the craft table
bookPanel.Visible = false
bookPanel.Parent = root
addCorner(bookPanel, UDim.new(0, 10))
addStroke(bookPanel, COLOR_BORDER, 1)
addPadding(bookPanel, 10, 12, 10, 12)

local titleRow = Instance.new("Frame")
titleRow.Name = "TitleRow"
titleRow.Size = UDim2.new(1, 0, 0, 34)
titleRow.BackgroundTransparency = 1
titleRow.Parent = bookPanel

local bookTitle = Instance.new("TextLabel")
bookTitle.Name = "Title"
bookTitle.Size = UDim2.new(1, -152, 1, 0)
bookTitle.BackgroundTransparency = 1
bookTitle.Font = Enum.Font.Fondamento
bookTitle.TextSize = 22
bookTitle.TextColor3 = COLOR_GOLD
bookTitle.TextXAlignment = Enum.TextXAlignment.Left
bookTitle.Text = "Watcher's Book"
bookTitle.Parent = titleRow

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.fromScale(1, 0)
closeButton.Size = UDim2.fromOffset(40, 34)
closeButton.BackgroundColor3 = COLOR_ROW
closeButton.BackgroundTransparency = 0.15
closeButton.AutoButtonColor = false
closeButton.Font = Enum.Font.Fondamento
closeButton.Text = "X"
closeButton.TextSize = 18
closeButton.TextColor3 = COLOR_TEXT
closeButton.Parent = titleRow
addCorner(closeButton, UDim.new(0, 6))
addStroke(closeButton, COLOR_BORDER, 1)

-- The other language, in its own words (Language.client.luau)
local languageButton = closeButton:Clone()
languageButton.Name = "Language"
languageButton.AutoLocalize = false
languageButton.Font = Enum.Font.SourceSansSemibold
languageButton.TextSize = 14
languageButton.Position = UDim2.new(1, -48, 0, 0)
languageButton.Size = UDim2.fromOffset(94, 34)
languageButton.Parent = titleRow
local function showLanguage()
	languageButton.Text = if ReplicatedStorage:GetAttribute("Language") == "el" then "English" else "Ελληνικά"
end
ReplicatedStorage:GetAttributeChangedSignal("Language"):Connect(showLanguage)
showLanguage()
languageButton.Activated:Connect(function()
	profileRemote:FireServer("Lang", if ReplicatedStorage:GetAttribute("Language") == "el" then "en" else "el")
end)

local tabRow = Instance.new("Frame")
tabRow.Name = "TabRow"
tabRow.Position = UDim2.fromOffset(0, 40)
tabRow.Size = UDim2.new(1, 0, 0, 32)
tabRow.BackgroundTransparency = 1
tabRow.Parent = bookPanel

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Padding = UDim.new(0, 8)
tabLayout.Parent = tabRow

local function makeTabButton(name, order)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.LayoutOrder = order
	btn.Size = UDim2.new(0.5, -4, 0, 32)
	btn.BackgroundColor3 = COLOR_ROW
	btn.AutoButtonColor = false
	btn.Font = Enum.Font.Fondamento
	btn.TextSize = 16
	btn.TextColor3 = COLOR_TEXT
	btn.Parent = tabRow
	addCorner(btn, UDim.new(0, 6))
	local stroke = addStroke(btn, COLOR_BORDER, 1)
	return btn, stroke
end

local metTabButton, metTabStroke = makeTabButton("MetTab", 1)
local deedsTabButton, deedsTabStroke = makeTabButton("DeedsTab", 2)

local pagesHolder = Instance.new("Frame")
pagesHolder.Name = "Pages"
pagesHolder.Position = UDim2.fromOffset(0, 80)
pagesHolder.Size = UDim2.new(1, 0, 1, -80)
pagesHolder.BackgroundTransparency = 1
pagesHolder.Parent = bookPanel

local metScroll = Instance.new("ScrollingFrame")
metScroll.Name = "MetPage"
metScroll.Size = UDim2.fromScale(1, 1)
metScroll.BackgroundTransparency = 1
metScroll.BorderSizePixel = 0
metScroll.ScrollBarThickness = 4
metScroll.ScrollBarImageColor3 = COLOR_BORDER
metScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
metScroll.CanvasSize = UDim2.fromOffset(0, 0)
metScroll.ScrollingDirection = Enum.ScrollingDirection.Y
metScroll.Parent = pagesHolder
addPadding(metScroll, 2, 8, 2, 0)

local metGrid = Instance.new("UIGridLayout")
metGrid.SortOrder = Enum.SortOrder.LayoutOrder
metGrid.CellPadding = UDim2.fromOffset(8, 8)
metGrid.CellSize = UDim2.fromOffset(200, 92)
metGrid.Parent = metScroll

local deedsScroll = Instance.new("ScrollingFrame")
deedsScroll.Name = "DeedsPage"
deedsScroll.Size = UDim2.fromScale(1, 1)
deedsScroll.BackgroundTransparency = 1
deedsScroll.BorderSizePixel = 0
deedsScroll.ScrollBarThickness = 4
deedsScroll.ScrollBarImageColor3 = COLOR_BORDER
deedsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
deedsScroll.CanvasSize = UDim2.fromOffset(0, 0)
deedsScroll.ScrollingDirection = Enum.ScrollingDirection.Y
deedsScroll.Visible = false
deedsScroll.Parent = pagesHolder
addPadding(deedsScroll, 2, 8, 2, 0)

local deedsLayout = Instance.new("UIListLayout")
deedsLayout.SortOrder = Enum.SortOrder.LayoutOrder
deedsLayout.Padding = UDim.new(0, 6)
deedsLayout.Parent = deedsScroll

-- Build static rows for Met and Deeds (pictures built lazily on first open)

local emptyLabel = Instance.new("TextLabel")
emptyLabel.Name = "Nothing"
emptyLabel.Size = UDim2.new(1, 0, 0, 60)
emptyLabel.BackgroundTransparency = 1
emptyLabel.Font = Enum.Font.GothamMedium
emptyLabel.TextSize = 14
emptyLabel.TextColor3 = COLOR_DIM
emptyLabel.TextWrapped = true
emptyLabel.Text = "What you meet on the way is kept here"
emptyLabel.Parent = metScroll.Parent

local function createMetRow(index, tip)
	local row = Instance.new("Frame")
	row.Name = "Tip_" .. tostring(tip.Id or index)
	row.LayoutOrder = 10000 + index
	row.BackgroundColor3 = COLOR_ROW
	row.BackgroundTransparency = 0.25
	row.Parent = metScroll
	addCorner(row, UDim.new(0, 6))
	addStroke(row, COLOR_ROW_BORDER, 1)
	addPadding(row, 8, 8, 8, 8)

	local picBox = Instance.new("Frame")
	picBox.Name = "PicBox"
	picBox.Size = UDim2.fromOffset(40, 40)
	picBox.BackgroundColor3 = COLOR_IRON
	picBox.BackgroundTransparency = 0.2
	picBox.Parent = row
	addCorner(picBox, UDim.new(0, 6))

	local qLabel = Instance.new("TextLabel")
	qLabel.Name = "Unknown"
	qLabel.Size = UDim2.fromScale(1, 1)
	qLabel.BackgroundTransparency = 1
	qLabel.Font = Enum.Font.Fondamento
	qLabel.Text = "?"
	qLabel.TextSize = 20
	qLabel.TextColor3 = COLOR_DIM
	qLabel.Parent = picBox

	local picHolder = Instance.new("Frame")
	picHolder.Name = "Picture"
	picHolder.Size = UDim2.fromScale(1, 1)
	picHolder.BackgroundTransparency = 1
	picHolder.Visible = false
	picHolder.Parent = picBox

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Position = UDim2.fromOffset(48, 0)
	title.Size = UDim2.new(1, -48, 0, 18)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Fondamento
	title.TextSize = 16
	title.TextColor3 = COLOR_GOLD
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Text = tostring(tip.Title or tip.Id or "")
	title.Visible = false
	title.Parent = row

	local body = Instance.new("TextLabel")
	body.Name = "Body"
	body.Position = UDim2.fromOffset(48, 20)
	body.Size = UDim2.new(1, -48, 1, -20)
	body.BackgroundTransparency = 1
	body.Font = Enum.Font.GothamMedium
	body.TextSize = 13
	body.TextColor3 = COLOR_TEXT
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.TextWrapped = true
	body.Text = tostring(tip.Text or "")
	body.Visible = false
	body.Parent = row


	return {
		index = index,
		tip = tip,
		frame = row,
		qLabel = qLabel,
		picHolder = picHolder,
		title = title,
		body = body,
		pictureBuilt = false,
	}
end

local function createDeedRow(index, deed)
	local row = Instance.new("Frame")
	row.Name = "Deed_" .. tostring(deed.Id or index)
	row.LayoutOrder = index
	row.Size = UDim2.new(1, 0, 0, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.BackgroundColor3 = COLOR_ROW
	row.BackgroundTransparency = 0.25
	row.Parent = deedsScroll
	addCorner(row, UDim.new(0, 6))
	addStroke(row, COLOR_ROW_BORDER, 1)
	addPadding(row, 8, 10, 8, 10)

	local rowConstraint = Instance.new("UISizeConstraint")
	rowConstraint.MinSize = Vector2.new(0, 50)
	rowConstraint.Parent = row

	local disc = Instance.new("Frame")
	disc.Name = "Disc"
	disc.Size = UDim2.fromOffset(34, 34)
	disc.BackgroundColor3 = COLOR_DISC_OFF
	disc.BorderSizePixel = 0
	disc.Parent = row
	addCorner(disc, UDim.new(0.5, 0))

	local check = Instance.new("TextLabel")
	check.Name = "Check"
	check.Size = UDim2.fromScale(1, 1)
	check.BackgroundTransparency = 1
	check.Font = Enum.Font.GothamBold
	check.Text = "\u{2713}"
	check.TextSize = 18
	check.TextColor3 = COLOR_IRON
	check.Visible = false
	check.Parent = disc

	local textCol = Instance.new("Frame")
	textCol.Name = "TextCol"
	textCol.Position = UDim2.fromOffset(44, 0)
	textCol.Size = UDim2.new(1, -44, 0, 0)
	textCol.AutomaticSize = Enum.AutomaticSize.Y
	textCol.BackgroundTransparency = 1
	textCol.Parent = row

	local colLayout = Instance.new("UIListLayout")
	colLayout.SortOrder = Enum.SortOrder.LayoutOrder
	colLayout.Padding = UDim.new(0, 2)
	colLayout.Parent = textCol

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "Name"
	nameLabel.LayoutOrder = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 0)
	nameLabel.AutomaticSize = Enum.AutomaticSize.Y
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.Fondamento
	nameLabel.TextSize = 17
	nameLabel.TextColor3 = COLOR_DIM
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.TextWrapped = true
	nameLabel.Text = tostring(deed.Name or deed.Id or "")
	nameLabel.Parent = textCol

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Name = "Info"
	infoLabel.LayoutOrder = 2
	infoLabel.Size = UDim2.new(1, 0, 0, 0)
	infoLabel.AutomaticSize = Enum.AutomaticSize.Y
	infoLabel.BackgroundTransparency = 1
	infoLabel.Font = Enum.Font.GothamMedium
	infoLabel.TextSize = 13
	infoLabel.TextColor3 = COLOR_DIM
	infoLabel.TextXAlignment = Enum.TextXAlignment.Left
	infoLabel.TextWrapped = true
	infoLabel.Text = tostring(deed.Info or "")
	infoLabel.Parent = textCol

	local charmLabel = Instance.new("TextLabel")
	charmLabel.Name = "Charm"
	charmLabel.LayoutOrder = 3
	charmLabel.Size = UDim2.new(1, 0, 0, 0)
	charmLabel.AutomaticSize = Enum.AutomaticSize.Y
	charmLabel.BackgroundTransparency = 1
	charmLabel.Font = Enum.Font.GothamMedium
	charmLabel.TextSize = 13
	charmLabel.TextColor3 = COLOR_GOLD
	charmLabel.TextXAlignment = Enum.TextXAlignment.Left
	charmLabel.TextWrapped = true
	charmLabel.Text = "On your lantern: " .. tostring(deed.Charm or "")
	charmLabel.Visible = false
	charmLabel.Parent = textCol

	return {
		deed = deed,
		disc = disc,
		check = check,
		nameLabel = nameLabel,
		infoLabel = infoLabel,
		charmLabel = charmLabel,
	}
end

for i, tip in ipairs(Tips) do
	table.insert(metRows, createMetRow(i, tip))
end

for i, deed in ipairs(deedsList) do
	table.insert(deedRows, createDeedRow(i, deed))
end

-- Book UI state and updates

local function updateLayoutSizes()
	local rootW, rootH = getRootSize()
	local maxCardH = math.max(70, math.floor(rootH * 0.62) - CARD_TOP_Y)
	cardSizeConstraint.MaxSize = Vector2.new(CARD_WIDTH, maxCardH)

	local bookW = math.max(200, math.min(520, math.floor(rootW - 20)))
	local bookH = math.max(180, math.min(330, math.floor(rootH - 16)))
	bookPanel.Size = UDim2.fromOffset(bookW, bookH)

	local innerW = math.max(120, bookW - 32)
	if bookW >= 440 then
		local colW = math.floor((innerW - 8) / 2)
		metGrid.CellSize = UDim2.fromOffset(colW, 92)
	else
		metGrid.CellSize = UDim2.fromOffset(innerW, 80)
	end
end

local function updateEmberDot()
	emberDot.Visible = hasNewEntry
end

local function updateButtonVisibility()
	local loaded = localPlayer:GetAttribute("Met") ~= nil
	local atCard = localPlayer:GetAttribute("AtCard") == true
	local ended = (not isLobby) and (getRunState("Phase") == "Ended")
	bookButton.Visible = loaded and (not atCard) and (not ended)
end

local function applyTabStyle(btn, stroke, selected)
	if selected then
		btn.BackgroundColor3 = COLOR_EMBER
		btn.TextColor3 = COLOR_IRON
		stroke.Color = COLOR_EMBER
	else
		btn.BackgroundColor3 = COLOR_ROW
		btn.TextColor3 = COLOR_TEXT
		stroke.Color = COLOR_BORDER
	end
end

local function setPage(page)
	activePage = page
	local onMet = (page == "Met")
	metScroll.Visible = onMet
	emptyLabel.TextTransparency = if onMet then 0 else 1
	deedsScroll.Visible = not onMet
	applyTabStyle(metTabButton, metTabStroke, onMet)
	applyTabStyle(deedsTabButton, deedsTabStroke, not onMet)
end

local function buildPendingBookPictures()
	if pictureBuildRunning then
		return
	end
	pictureBuildRunning = true
	task.spawn(function()
		while true do
			local builtThisPass = 0
			local batchCount = 0
			for _, row in ipairs(metRows) do
				local id = row.tip and row.tip.Id
				if id and metSet[id] and not row.pictureBuilt then
					row.pictureBuilt = true
					buildPicture(row.picHolder, row.tip.Picture)
					builtThisPass += 1
					batchCount += 1
					if batchCount >= 3 then
						batchCount = 0
						task.wait()
					end
				end
			end
			if builtThisPass == 0 then
				break
			end
		end
		pictureBuildRunning = false
	end)
end

local function refreshMetPage()
	local count = 0
	for _, row in ipairs(metRows) do
		local id = row.tip and row.tip.Id
		local isMet = (id ~= nil) and (metSet[id] == true)
		if isMet then
			count += 1
		end
		row.frame.LayoutOrder = if isMet then row.index else (10000 + row.index)
		row.qLabel.Visible = not isMet
		row.picHolder.Visible = isMet
		row.title.Visible = isMet
		row.body.Visible = isMet
		row.frame.Visible = isMet
	end
	emptyLabel.Visible = count == 0
	metTabButton.Text = string.format("Met  %d / %d", count, #metRows)
	if bookOpenedOnce and bookPanel.Visible then
		buildPendingBookPictures()
	end
end

local function refreshDeedsPage()
	local doneCount = 0
	for _, row in ipairs(deedRows) do
		local deed = row.deed
		local isDone = deed and deed.Id and (deedSet[deed.Id] == true)
		if isDone then
			doneCount += 1
		end
		local doneColor = (deed and deed.Color) or COLOR_GOLD
		row.disc.BackgroundColor3 = if isDone then doneColor else COLOR_DISC_OFF
		row.check.Visible = isDone
		if isDone then
			local lum = 0.299 * doneColor.R + 0.587 * doneColor.G + 0.114 * doneColor.B
			row.check.TextColor3 = if lum > 0.55 then COLOR_IRON else COLOR_TEXT
		end
		row.nameLabel.TextColor3 = if isDone then COLOR_GOLD else COLOR_DIM
		row.infoLabel.TextColor3 = if isDone then COLOR_TEXT else COLOR_DIM
		row.charmLabel.Visible = isDone and (deed.Charm ~= nil) and (deed.Charm ~= "")
	end
	deedsTabButton.Text = string.format("Deeds  %d / %d", doneCount, #deedRows)
end

local function openBook()
	if localPlayer:GetAttribute("Met") == nil then
		return
	end
	bookOpenedOnce = true
	hasNewEntry = false
	updateEmberDot()
	updateLayoutSizes()
	refreshMetPage()
	refreshDeedsPage()
	setPage(activePage)
	bookPanel.Visible = true
	buildPendingBookPictures()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = closeButton
	end
end

local function closeBook()
	if not bookPanel.Visible then
		return
	end
	bookPanel.Visible = false
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(bookPanel) then
		GuiService.SelectedObject = nil
	end
end

local function toggleBook()
	if bookPanel.Visible then
		closeBook()
	elseif bookButton.Visible then
		openBook()
	end
end

-- Sync attributes (never writes attributes)

local function syncMetAttribute()
	local attr = localPlayer:GetAttribute("Met")
	if attr == nil then
		metSet = {}
		localMet = {}
		initialMetLoaded = false
		updateButtonVisibility()
		return
	end
	local parsed = parseCsv(attr)
	local gainedNew = false
	for id in pairs(parsed) do
		if initialMetLoaded and not metSet[id] then
			gainedNew = true
		end
		metSet[id] = true
	end
	for id in pairs(localMet) do
		metSet[id] = true
	end
	initialMetLoaded = true
	if gainedNew and not bookPanel.Visible then
		hasNewEntry = true
		updateEmberDot()
	end
	updateButtonVisibility()
	refreshMetPage()
end

local function syncDeedsAttribute()
	local attr = localPlayer:GetAttribute("Deeds")
	if attr == nil then
		deedSet = {}
		initialDeedsLoaded = false
		refreshDeedsPage()
		return
	end
	local parsed = parseCsv(attr)
	local gainedNew = false
	for id in pairs(parsed) do
		if initialDeedsLoaded and not deedSet[id] then
			gainedNew = true
		end
	end
	deedSet = parsed
	initialDeedsLoaded = true
	if gainedNew and not bookPanel.Visible then
		hasNewEntry = true
		updateEmberDot()
	end
	refreshDeedsPage()
end

local function markMet(id)
	if metSet[id] then
		return
	end
	localMet[id] = true
	metSet[id] = true
	if profileRemote then
		profileRemote:FireServer("Met", id)
	end
	if not bookPanel.Visible then
		hasNewEntry = true
		updateEmberDot()
	end
	refreshMetPage()
end

-- Match detection and card queue

local function isWindowOpen()
	if bookPanel.Visible then
		return true
	end
	local craftGui = playerGui:FindFirstChild("CraftTableGui")
	local panel = craftGui and craftGui:FindFirstChild("Panel")
	if panel and panel:IsA("GuiObject") and panel.Visible then
		return true
	end
	return false
end

local function getOwnPos()
	local character = localPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp.Position
	end
	return nil
end

local function isTipConditionMet(id)
	if id == "Lantern" then
		return getRunState("Phase") == "Night" and localPlayer:GetAttribute("LanternOn") ~= true
	elseif id == "Cold" then
		return (localPlayer:GetAttribute("Cold") or 0) >= 35
	elseif id == "Rain" then
		return getRunState("Raining") == true
	elseif id == "King" then
		local pos = getOwnPos()
		local king = workspace:FindFirstChild("HollowKing") or workspace.Enemies:FindFirstChild("HollowKing")
		local kPos = getModelPosition(king)
		return pos ~= nil and kPos ~= nil and (pos - kPos).Magnitude < 90
	elseif id == "Bell" then
		local pos = getOwnPos()
		-- Not on the first day: a newcomer should not call the night
		if pos == nil or getRunState("BellOpen") ~= true or (getRunState("Night") or 0) < 1 then
			return false
		end
		local dx = pos.X - (-19)
		local dz = pos.Z - 14
		return math.sqrt(dx * dx + dz * dz) < 30
	elseif id == "Friend" then
		local pos = getOwnPos()
		if not pos then
			return false
		end
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= localPlayer and other:GetAttribute("Status") == "Downed" then
				local oPos = getModelPosition(other.Character)
				if oPos and (pos - oPos).Magnitude < 150 then
					return true
				end
			end
		end
		return false
	elseif id == "House" then
		local pos = getOwnPos()
		local houses = workspace:FindFirstChild("Houses")
		if pos and houses then
			for _, house in ipairs(houses:GetChildren()) do
				if house:IsA("Model") and flatDist(pos, house:GetPivot().Position) < 34 then
					return true
				end
			end
		end
		return false
	elseif id == "Child" then
		local pos = getOwnPos()
		local childrenFolder = workspace:FindFirstChild("Children")
		if pos and childrenFolder then
			for _, child in ipairs(childrenFolder:GetChildren()) do
				if child:IsA("Model") and child.Name == "Cave" and flatDist(pos, child:GetPivot().Position) < 90 then
					return true
				end
			end
		end
		return false
	elseif id == "Stone" then
		local pos = getOwnPos()
		local world = workspace:FindFirstChild("World")
		local stones = world and world:FindFirstChild("Oathstones")
		if pos and stones then
			for _, stone in ipairs(stones:GetChildren()) do
				if stone:IsA("Model") and flatDist(pos, stone:GetPivot().Position) < 32 then
					return true
				end
			end
		end
		return false
	elseif id == "Wolf" or id == "Bear" or id == "Boar" or id == "Spider" or id == "Rook" or id == "Gargoyle" or id == "Goblin" or id == "Orc" or id == "Raider" then
		local pos = getOwnPos()
		local enemies = workspace:FindFirstChild("Enemies")
		if pos and enemies then
			for _, enemy in ipairs(enemies:GetChildren()) do
				if enemy:IsA("Model") and ENEMY_TIP_BY_NAME[enemy.Name] == id and enemy:GetAttribute("Dead") ~= true then
					local ePos = getModelPosition(enemy)
					if ePos and (pos - ePos).Magnitude < 45 then
						return true
					end
				end
			end
		end
		return false
	end

	local invValue = localPlayer:GetAttribute("Inv_" .. id)
	return type(invValue) == "number" and invValue > 0
end

local function isTracked(id)
	return metSet[id] == true or queuedIds[id] == true or activeTipId == id
end

local function enqueueTip(id)
	local tip = tipById[id]
	if not tip or isTracked(id) then
		return
	end
	queuedIds[id] = true
	if tip.Urgent then
		local insertIndex = #tipQueue + 1
		for i, queued in ipairs(tipQueue) do
			if not queued.Urgent then
				insertIndex = i
				break
			end
		end
		table.insert(tipQueue, insertIndex, tip)
	else
		table.insert(tipQueue, tip)
	end
end

local function scanConditions()
	if localPlayer:GetAttribute("Met") == nil then
		return
	end
	if localPlayer:GetAttribute("Status") ~= "Alive" then
		return
	end

	if not isTracked("Lantern") and isTipConditionMet("Lantern") then
		enqueueTip("Lantern")
	end

	for _, invId in ipairs(INVENTORY_IDS) do
		if not isTracked(invId) and (localPlayer:GetAttribute("Inv_" .. invId) or 0) > 0 then
			enqueueTip(invId)
		end
	end

	if not isTracked("Cold") and (localPlayer:GetAttribute("Cold") or 0) >= 35 then
		enqueueTip("Cold")
	end

	if not isTracked("Rain") and getRunState("Raining") == true then
		enqueueTip("Rain")
	end

	local pos = getOwnPos()
	if not pos then
		return
	end

	if not isTracked("Bell") and isTipConditionMet("Bell") then
		enqueueTip("Bell")
	end

	if not isTracked("King") and isTipConditionMet("King") then
		enqueueTip("King")
	end

	if not isTracked("Friend") and isTipConditionMet("Friend") then
		enqueueTip("Friend")
	end

	if not isTracked("House") then
		local houses = workspace:FindFirstChild("Houses")
		if houses then
			for _, house in ipairs(houses:GetChildren()) do
				if house:IsA("Model") and flatDist(pos, house:GetPivot().Position) < 34 then
					enqueueTip("House")
					break
				end
			end
		end
	end

	if not isTracked("Child") then
		local childrenFolder = workspace:FindFirstChild("Children")
		if childrenFolder then
			for _, child in ipairs(childrenFolder:GetChildren()) do
				if child:IsA("Model") and child.Name == "Cave" and flatDist(pos, child:GetPivot().Position) < 90 then
					enqueueTip("Child")
					break
				end
			end
		end
	end

	if not isTracked("Stone") then
		local world = workspace:FindFirstChild("World")
		local stones = world and world:FindFirstChild("Oathstones")
		if stones then
			for _, stone in ipairs(stones:GetChildren()) do
				if stone:IsA("Model") and flatDist(pos, stone:GetPivot().Position) < 32 then
					enqueueTip("Stone")
					break
				end
			end
		end
	end

	local needEnemies = (not isTracked("Wolf"))
		or (not isTracked("Bear"))
		or (not isTracked("Boar"))
		or (not isTracked("Spider"))
		or (not isTracked("Rook"))
		or (not isTracked("Gargoyle"))
		or (not isTracked("Goblin"))
		or (not isTracked("Orc"))
		or (not isTracked("Raider"))
	if needEnemies then
		local enemies = workspace:FindFirstChild("Enemies")
		if enemies then
			for _, enemy in ipairs(enemies:GetChildren()) do
				local enemyTipId = enemy:IsA("Model") and ENEMY_TIP_BY_NAME[enemy.Name]
				if enemyTipId and not isTracked(enemyTipId) and enemy:GetAttribute("Dead") ~= true then
					local ePos = getModelPosition(enemy)
					if ePos and (pos - ePos).Magnitude < 45 then
						enqueueTip(enemyTipId)
					end
				end
			end
		end
	end
end

local function showCard(tip)
	activeTipId = tip.Id
	clearChildren(cardPicBox)
	buildPicture(cardPicBox, tip.Picture)
	cardTitle.Text = tostring(tip.Title or tip.Id or "")
	cardBody.Text = tostring(tip.Text or "")

	updateLayoutSizes()
	card.Position = UDim2.fromOffset(CARD_HIDDEN_X, CARD_TOP_Y)
	card.Visible = true

	local slideIn = TweenService:Create(
		card,
		TweenInfo.new(CARD_TWEEN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = UDim2.fromOffset(CARD_SHOWN_X, CARD_TOP_Y) }
	)
	slideIn:Play()

	local dismissed = false
	currentCardDismiss = function()
		dismissed = true
	end

	local textLen = #(tip.Text or "")
	local duration = if textLen > 60 then 9 else 7
	local startTime = os.clock()
	local marked = false

	while not dismissed do
		task.wait(0.05)
		if localPlayer:GetAttribute("Status") ~= "Alive" then
			dismissed = true
			break
		end
		local elapsed = os.clock() - startTime
		if not marked and elapsed >= 1.5 then
			marked = true
			markMet(tip.Id)
		end
		if elapsed >= duration then
			dismissed = true
		end
	end

	currentCardDismiss = nil
	slideIn:Cancel()

	local slideOut = TweenService:Create(
		card,
		TweenInfo.new(CARD_TWEEN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = UDim2.fromOffset(CARD_HIDDEN_X, CARD_TOP_Y) }
	)
	slideOut:Play()
	slideOut.Completed:Wait()

	card.Visible = false
	activeTipId = nil
	cooldownUntil = os.clock() + 5
end

local function processCardQueue()
	if activeTipId ~= nil or #tipQueue == 0 then
		return
	end
	if os.clock() < cooldownUntil then
		return
	end
	if isWindowOpen() or localPlayer:GetAttribute("Status") ~= "Alive" then
		return
	end

	while #tipQueue > 0 do
		local nextTip = table.remove(tipQueue, 1)
		queuedIds[nextTip.Id] = nil
		if metSet[nextTip.Id] then
			continue
		end
		if (nextTip.Urgent or nextTip.Id == "Rain") and not isTipConditionMet(nextTip.Id) then
			continue
		end
		showCard(nextTip)
		break
	end
end

-- Connections

if scaleChanged and scaleChanged.Connect then
	scaleChanged:Connect(updateLayoutSizes)
end
root:GetPropertyChangedSignal("Size"):Connect(updateLayoutSizes)

bookButton.Activated:Connect(toggleBook)
closeButton.Activated:Connect(closeBook)
metTabButton.Activated:Connect(function()
	setPage("Met")
end)
deedsTabButton.Activated:Connect(function()
	setPage("Deeds")
end)

cardTapButton.Activated:Connect(function()
	if currentCardDismiss then
		currentCardDismiss()
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if input.KeyCode == Enum.KeyCode.ButtonB then
		if bookPanel.Visible and not UserInputService:GetFocusedTextBox() then
			closeBook()
		end
		return
	end
	if gameProcessed or UserInputService:GetFocusedTextBox() then
		return
	end
	if not Screen.touch() and input.KeyCode == Enum.KeyCode.N then
		toggleBook()
	end
end)

localPlayer:GetAttributeChangedSignal("Met"):Connect(syncMetAttribute)
localPlayer:GetAttributeChangedSignal("Deeds"):Connect(syncDeedsAttribute)
localPlayer:GetAttributeChangedSignal("AtCard"):Connect(updateButtonVisibility)

if not isLobby and runState then
	runState:GetAttributeChangedSignal("Phase"):Connect(updateButtonVisibility)
	local phaseValue = runState:FindFirstChild("Phase")
	if phaseValue and phaseValue:IsA("ValueBase") then
		phaseValue:GetPropertyChangedSignal("Value"):Connect(updateButtonVisibility)
	end
	runState.ChildAdded:Connect(function(child)
		if child.Name == "Phase" and child:IsA("ValueBase") then
			child:GetPropertyChangedSignal("Value"):Connect(updateButtonVisibility)
			updateButtonVisibility()
		end
	end)

	localPlayer:GetAttributeChangedSignal("Status"):Connect(function()
		if localPlayer:GetAttribute("Status") ~= "Alive" then
			closeBook()
			if currentCardDismiss then
				currentCardDismiss()
			end
		end
	end)
end

updateLayoutSizes()
setPage("Met")
syncMetAttribute()
syncDeedsAttribute()
updateButtonVisibility()

if not isLobby then
	task.spawn(function()
		while true do
			scanConditions()
			task.wait(1 / 3)
		end
	end)

	task.spawn(function()
		while true do
			processCardQueue()
			task.wait(0.1)
		end
	end)
end
