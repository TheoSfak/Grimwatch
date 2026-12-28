-- The card at the end of a run: what ended it, a tip, and Play again. Made by Antigravity.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local CrownLook = require(ReplicatedStorage:WaitForChild("CrownLook"))
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local RunEndedRemote = Remotes:WaitForChild("RunEnded") :: RemoteEvent
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent
local RunState = ReplicatedStorage:WaitForChild("RunState")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local COLORS = {
	COVER = Color3.fromRGB(10, 8, 12),
	PANEL = Color3.fromRGB(16, 14, 18),
	PANEL_LIGHT = Color3.fromRGB(26, 22, 28),
	BORDER = Color3.fromRGB(92, 74, 50),
	TEXT = Color3.fromRGB(232, 220, 196),
	DIM = Color3.fromRGB(148, 138, 122),
	EMBER = Color3.fromRGB(240, 142, 52),
	DANGER = Color3.fromRGB(255, 92, 80),
	GOLD = Color3.fromRGB(245, 204, 92),
	CROWN_WON = Color3.fromRGB(255, 214, 120),
}

local SHARD_ORDER = { "Child", "Raid", "Forge", "Bell", "Blood" }

local ACTION_TIMEOUT_SECONDS = 12
local OPEN_TWEEN_INFO = TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SLIDE_OFFSET_Y = 24

local ROMAN_NUMERALS = {
	{ 1000, "M" },
	{ 900, "CM" },
	{ 500, "D" },
	{ 400, "CD" },
	{ 100, "C" },
	{ 90, "XC" },
	{ 50, "L" },
	{ 40, "XL" },
	{ 10, "X" },
	{ 9, "IX" },
	{ 5, "V" },
	{ 4, "IV" },
	{ 1, "I" },
}

local function toRoman(value: number?): string
	if type(value) ~= "number" or value < 1 then
		return "-"
	end
	local remaining = math.floor(value)
	local parts = {}
	for _, entry in ROMAN_NUMERALS do
		local numeralValue, symbol = entry[1], entry[2]
		while remaining >= numeralValue do
			table.insert(parts, symbol)
			remaining -= numeralValue
		end
	end
	return table.concat(parts)
end

local function addCorner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: GuiObject, color: Color3, thickness: number, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.Parent = parent
	return stroke
end

-- Build UI
local gui = Instance.new("ScreenGui")
gui.Name = "EndCard"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = playerGui

local cover = Instance.new("Frame")
cover.Name = "Cover"
cover.Size = UDim2.fromScale(1, 1)
cover.BackgroundColor3 = COLORS.COVER
cover.BackgroundTransparency = 0.3
cover.BorderSizePixel = 0
cover.Active = true
cover.ZIndex = 1
cover.Parent = gui

local rootFrame = Instance.new("Frame")
rootFrame.Name = "Root"
rootFrame.AnchorPoint = Vector2.new(0.5, 0.5)
rootFrame.Position = UDim2.fromScale(0.5, 0.5)
rootFrame.Size = UDim2.fromScale(1, 1)
rootFrame.BackgroundTransparency = 1
rootFrame.ZIndex = 2
rootFrame.Parent = gui

Screen.fit(gui, rootFrame)

local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(420, 0)
card.AutomaticSize = Enum.AutomaticSize.Y
card.BackgroundColor3 = COLORS.PANEL
card.BorderSizePixel = 0
card.Parent = rootFrame
addCorner(card, 8)
local cardStroke = addStroke(card, COLORS.BORDER, 1.5, 0)

local cardPadding = Instance.new("UIPadding")
cardPadding.PaddingTop = UDim.new(0, 12)
cardPadding.PaddingBottom = UDim.new(0, 14)
cardPadding.PaddingLeft = UDim.new(0, 20)
cardPadding.PaddingRight = UDim.new(0, 20)
cardPadding.Parent = card

local cardLayout = Instance.new("UIListLayout")
cardLayout.FillDirection = Enum.FillDirection.Vertical
cardLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
cardLayout.Padding = UDim.new(0, 6)
cardLayout.Parent = card

-- 1. Title
local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.LayoutOrder = 1
titleLabel.Size = UDim2.new(1, 0, 0, 28)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.Fondamento
titleLabel.TextSize = 26
titleLabel.TextColor3 = COLORS.DANGER
titleLabel.Text = "The watch has fallen"
titleLabel.TextXAlignment = Enum.TextXAlignment.Center
titleLabel.Parent = card

-- 2. Cause
local causeLabel = Instance.new("TextLabel")
causeLabel.Name = "Cause"
causeLabel.LayoutOrder = 2
causeLabel.Size = UDim2.new(1, 0, 0, 0)
causeLabel.AutomaticSize = Enum.AutomaticSize.Y
causeLabel.BackgroundTransparency = 1
causeLabel.Font = Enum.Font.GothamMedium
causeLabel.TextSize = 16
causeLabel.TextColor3 = COLORS.TEXT
causeLabel.TextWrapped = true
causeLabel.Text = ""
causeLabel.TextXAlignment = Enum.TextXAlignment.Center
causeLabel.Visible = false
causeLabel.Parent = card

-- 3. Tip box
local tipBox = Instance.new("Frame")
tipBox.Name = "TipBox"
tipBox.LayoutOrder = 3
tipBox.Size = UDim2.new(1, 0, 0, 0)
tipBox.AutomaticSize = Enum.AutomaticSize.Y
tipBox.BackgroundColor3 = COLORS.PANEL_LIGHT
tipBox.BorderSizePixel = 0
tipBox.Visible = false
tipBox.Parent = card
addCorner(tipBox, 6)

local tipPadding = Instance.new("UIPadding")
tipPadding.PaddingTop = UDim.new(0, 6)
tipPadding.PaddingBottom = UDim.new(0, 7)
tipPadding.PaddingLeft = UDim.new(0, 12)
tipPadding.PaddingRight = UDim.new(0, 12)
tipPadding.Parent = tipBox

local tipLayout = Instance.new("UIListLayout")
tipLayout.FillDirection = Enum.FillDirection.Vertical
tipLayout.SortOrder = Enum.SortOrder.LayoutOrder
tipLayout.Padding = UDim.new(0, 2)
tipLayout.Parent = tipBox

local tipHeader = Instance.new("TextLabel")
tipHeader.Name = "TipHeader"
tipHeader.LayoutOrder = 1
tipHeader.Size = UDim2.new(1, 0, 0, 14)
tipHeader.BackgroundTransparency = 1
tipHeader.Font = Enum.Font.GothamMedium
tipHeader.TextSize = 13
tipHeader.TextColor3 = COLORS.GOLD
tipHeader.Text = "Tip"
tipHeader.TextXAlignment = Enum.TextXAlignment.Left
tipHeader.Parent = tipBox

local tipBody = Instance.new("TextLabel")
tipBody.Name = "TipBody"
tipBody.LayoutOrder = 2
tipBody.Size = UDim2.new(1, 0, 0, 0)
tipBody.AutomaticSize = Enum.AutomaticSize.Y
tipBody.BackgroundTransparency = 1
tipBody.Font = Enum.Font.GothamMedium
tipBody.TextSize = 15
tipBody.TextColor3 = COLORS.TEXT
tipBody.TextWrapped = true
tipBody.TextTruncate = Enum.TextTruncate.AtEnd
tipBody.Text = ""
tipBody.TextXAlignment = Enum.TextXAlignment.Left
tipBody.TextYAlignment = Enum.TextYAlignment.Top
tipBody.Parent = tipBox

local tipBodyConstraint = Instance.new("UISizeConstraint")
tipBodyConstraint.MaxSize = Vector2.new(10000, 36)
tipBodyConstraint.Parent = tipBody

-- 4. Crown box
local crownBox = Instance.new("Frame")
crownBox.Name = "CrownBox"
crownBox.LayoutOrder = 4
crownBox.Size = UDim2.new(1, 0, 0, 0)
crownBox.AutomaticSize = Enum.AutomaticSize.Y
crownBox.BackgroundColor3 = COLORS.PANEL_LIGHT
crownBox.BorderSizePixel = 0
crownBox.Visible = false
crownBox.Parent = card
addCorner(crownBox, 6)

local crownPadding = Instance.new("UIPadding")
crownPadding.PaddingTop = UDim.new(0, 7)
crownPadding.PaddingBottom = UDim.new(0, 7)
crownPadding.PaddingLeft = UDim.new(0, 12)
crownPadding.PaddingRight = UDim.new(0, 12)
crownPadding.Parent = crownBox

local crownLayout = Instance.new("UIListLayout")
crownLayout.FillDirection = Enum.FillDirection.Vertical
crownLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
crownLayout.SortOrder = Enum.SortOrder.LayoutOrder
crownLayout.Padding = UDim.new(0, 3)
crownLayout.Parent = crownBox

local diamondsRow = Instance.new("Frame")
diamondsRow.Name = "Diamonds"
diamondsRow.LayoutOrder = 1
diamondsRow.Size = UDim2.fromOffset(5 * 16 + 4 * 15, 26)
diamondsRow.BackgroundTransparency = 1
diamondsRow.Parent = crownBox

local diamondEntries = {}
local diamondById = {}
for index, id in SHARD_ORDER do
	local diamond = Instance.new("Frame")
	diamond.Name = id
	diamond.AnchorPoint = Vector2.new(0.5, 0.5)
	diamond.Position = UDim2.fromOffset((index - 1) * (16 + 15) + 8, 13)
	diamond.Size = UDim2.fromOffset(16, 16)
	diamond.Rotation = 45
	diamond.BackgroundColor3 = CrownLook.Colors[id] or COLORS.GOLD
	diamond.BackgroundTransparency = 1
	diamond.BorderSizePixel = 0
	diamond.Parent = diamondsRow

	local stroke = addStroke(diamond, COLORS.BORDER, 1.5, 0)
	local entry = {
		id = id,
		frame = diamond,
		stroke = stroke,
		bgFade = { instance = diamond, property = "BackgroundTransparency", targetValue = 1 },
		strokeFade = { instance = stroke, property = "Transparency", targetValue = 0 },
	}
	table.insert(diamondEntries, entry)
	diamondById[id] = entry
end

local crownMissingHeader = Instance.new("TextLabel")
crownMissingHeader.Name = "MissingHeader"
crownMissingHeader.LayoutOrder = 2
crownMissingHeader.Size = UDim2.new(1, 0, 0, 14)
crownMissingHeader.BackgroundTransparency = 1
crownMissingHeader.Font = Enum.Font.GothamMedium
crownMissingHeader.TextSize = 13
crownMissingHeader.TextColor3 = COLORS.DIM
crownMissingHeader.Text = "It was still to do"
crownMissingHeader.TextXAlignment = Enum.TextXAlignment.Center
crownMissingHeader.Visible = false
crownMissingHeader.Parent = crownBox

local crownLine = Instance.new("TextLabel")
crownLine.Name = "CrownLine"
crownLine.LayoutOrder = 3
crownLine.Size = UDim2.new(1, 0, 0, 0)
crownLine.AutomaticSize = Enum.AutomaticSize.Y
crownLine.BackgroundTransparency = 1
crownLine.Font = Enum.Font.GothamMedium
crownLine.TextSize = 15
crownLine.TextColor3 = COLORS.TEXT
crownLine.TextWrapped = true
crownLine.Text = ""
crownLine.TextXAlignment = Enum.TextXAlignment.Center
crownLine.Visible = false
crownLine.Parent = crownBox

-- 5. Facts row (three equal columns)
local factsRow = Instance.new("Frame")
factsRow.Name = "FactsRow"
factsRow.LayoutOrder = 5
factsRow.Size = UDim2.new(1, 0, 0, 0)
factsRow.AutomaticSize = Enum.AutomaticSize.Y
factsRow.BackgroundTransparency = 1
factsRow.Parent = card

local factsPadding = Instance.new("UIPadding")
factsPadding.PaddingTop = UDim.new(0, 2)
factsPadding.PaddingBottom = UDim.new(0, 2)
factsPadding.Parent = factsRow

local factsLayout = Instance.new("UIListLayout")
factsLayout.FillDirection = Enum.FillDirection.Horizontal
factsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
factsLayout.VerticalAlignment = Enum.VerticalAlignment.Top
factsLayout.SortOrder = Enum.SortOrder.LayoutOrder
factsLayout.Parent = factsRow

local function createFactColumn(order: number, heading: string): (TextLabel, TextLabel)
	local column = Instance.new("Frame")
	column.Name = heading
	column.LayoutOrder = order
	column.Size = UDim2.new(1 / 3, 0, 0, 0)
	column.AutomaticSize = Enum.AutomaticSize.Y
	column.BackgroundTransparency = 1
	column.Parent = factsRow

	local colLayout = Instance.new("UIListLayout")
	colLayout.FillDirection = Enum.FillDirection.Vertical
	colLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	colLayout.SortOrder = Enum.SortOrder.LayoutOrder
	colLayout.Padding = UDim.new(0, 1)
	colLayout.Parent = column

	local header = Instance.new("TextLabel")
	header.Name = "Header"
	header.LayoutOrder = 1
	header.Size = UDim2.new(1, 0, 0, 14)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.GothamMedium
	header.TextSize = 13
	header.TextColor3 = COLORS.DIM
	header.Text = heading
	header.TextXAlignment = Enum.TextXAlignment.Center
	header.Parent = column

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Name = "Value"
	valueLabel.LayoutOrder = 2
	valueLabel.Size = UDim2.new(1, 0, 0, 22)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Font = Enum.Font.GothamMedium
	valueLabel.TextSize = 20
	valueLabel.TextColor3 = COLORS.TEXT
	valueLabel.Text = "0"
	valueLabel.TextXAlignment = Enum.TextXAlignment.Center
	valueLabel.Parent = column

	local subLabel = Instance.new("TextLabel")
	subLabel.Name = "Sub"
	subLabel.LayoutOrder = 3
	subLabel.Size = UDim2.new(1, 0, 0, 13)
	subLabel.BackgroundTransparency = 1
	subLabel.Font = Enum.Font.GothamMedium
	subLabel.TextSize = 13
	subLabel.TextColor3 = COLORS.DIM
	subLabel.Text = ""
	subLabel.TextXAlignment = Enum.TextXAlignment.Center
	subLabel.Visible = false
	subLabel.Parent = column

	return valueLabel, subLabel
end

local nightsValueLabel, nightsSubLabel = createFactColumn(1, "Nights")
nightsSubLabel:Destroy()
local fireValueLabel, fireSubLabel = createFactColumn(2, "Fire")
local bestValueLabel, bestSubLabel = createFactColumn(3, "Your best")
bestSubLabel.TextColor3 = COLORS.GOLD
bestSubLabel.Text = "New record!"

-- 6. Buttons
local buttonsBox = Instance.new("Frame")
buttonsBox.Name = "Buttons"
buttonsBox.LayoutOrder = 6
buttonsBox.Size = UDim2.new(1, 0, 0, 0)
buttonsBox.AutomaticSize = Enum.AutomaticSize.Y
buttonsBox.BackgroundTransparency = 1
buttonsBox.Parent = card

local buttonsLayout = Instance.new("UIListLayout")
buttonsLayout.FillDirection = Enum.FillDirection.Vertical
buttonsLayout.SortOrder = Enum.SortOrder.LayoutOrder
buttonsLayout.Padding = UDim.new(0, 10)
buttonsLayout.Parent = buttonsBox

local playAgainButton = Instance.new("TextButton")
playAgainButton.Name = "PlayAgain"
playAgainButton.LayoutOrder = 1
playAgainButton.Size = UDim2.new(1, 0, 0, 54)
playAgainButton.BackgroundColor3 = COLORS.EMBER
playAgainButton.BorderSizePixel = 0
playAgainButton.Font = Enum.Font.Fondamento
playAgainButton.TextSize = 24
playAgainButton.TextColor3 = COLORS.PANEL
playAgainButton.Text = "Play again"
playAgainButton.AutoButtonColor = true
playAgainButton.Selectable = true
playAgainButton.Parent = buttonsBox
addCorner(playAgainButton, 8)
local playAgainStroke = addStroke(playAgainButton, COLORS.BORDER, 1, 1)

local lobbyButton = Instance.new("TextButton")
lobbyButton.Name = "ToLobby"
lobbyButton.LayoutOrder = 2
lobbyButton.Size = UDim2.new(1, 0, 0, 40)
lobbyButton.BackgroundColor3 = COLORS.PANEL_LIGHT
lobbyButton.BorderSizePixel = 0
lobbyButton.Font = Enum.Font.GothamMedium
lobbyButton.TextSize = 15
lobbyButton.TextColor3 = COLORS.DIM
lobbyButton.Text = "Back to the wagons"
lobbyButton.AutoButtonColor = true
lobbyButton.Selectable = true
lobbyButton.Parent = buttonsBox
addCorner(lobbyButton, 6)

-- Fade targets for open animation
type FadeTarget = {
	instance: Instance,
	property: string,
	targetValue: number,
}

local fadeTargets: { FadeTarget } = {
	{ instance = cover, property = "BackgroundTransparency", targetValue = 0.3 },
	{ instance = card, property = "BackgroundTransparency", targetValue = 0 },
	{ instance = cardStroke, property = "Transparency", targetValue = 0 },
	{ instance = titleLabel, property = "TextTransparency", targetValue = 0 },
	{ instance = causeLabel, property = "TextTransparency", targetValue = 0 },
	{ instance = tipBox, property = "BackgroundTransparency", targetValue = 0 },
	{ instance = tipHeader, property = "TextTransparency", targetValue = 0 },
	{ instance = tipBody, property = "TextTransparency", targetValue = 0 },
	{ instance = crownBox, property = "BackgroundTransparency", targetValue = 0 },
	{ instance = crownMissingHeader, property = "TextTransparency", targetValue = 0 },
	{ instance = crownLine, property = "TextTransparency", targetValue = 0 },
	{ instance = playAgainButton, property = "BackgroundTransparency", targetValue = 0 },
	{ instance = playAgainButton, property = "TextTransparency", targetValue = 0 },
	{ instance = lobbyButton, property = "BackgroundTransparency", targetValue = 0 },
	{ instance = lobbyButton, property = "TextTransparency", targetValue = 0 },
}

for _, column in factsRow:GetChildren() do
	if column:IsA("Frame") then
		for _, child in column:GetChildren() do
			if child:IsA("TextLabel") then
				table.insert(fadeTargets, {
					instance = child,
					property = "TextTransparency",
					targetValue = 0,
				})
			end
		end
	end
end

for _, entry in diamondEntries do
	table.insert(fadeTargets, entry.bgFade)
	table.insert(fadeTargets, entry.strokeFade)
end

-- State
local isCardOpen = false
local lastInfo: { [string]: any }? = nil
local pressedAgain = false
local againTimeoutToken = 0
local pressedLobby = false
local lobbyTimeoutToken = 0
local activeTweens: { Tween } = {}
local countdownConnection: RBXScriptConnection? = nil
local lastRenderedSecond: number? = nil
local isWonRun = false
local kingFell = false -- also for who only came along to help
local pulseToken = 0

local function cancelActiveTweens()
	for _, tween in activeTweens do
		tween:Cancel()
	end
	table.clear(activeTweens)
end

local function stopCountdownLoop()
	if countdownConnection then
		countdownConnection:Disconnect()
		countdownConnection = nil
	end
	lastRenderedSecond = nil
end

local function getRemainingSeconds(againAt: number): number
	return math.max(0, math.ceil(againAt - workspace:GetServerTimeNow()))
end

local function applyInfo(info: { [string]: any }?)
	local data = info or {}

	if type(data.Cause) == "string" and data.Cause ~= "" then
		causeLabel.Text = data.Cause
		causeLabel.Visible = true
	else
		causeLabel.Text = ""
		causeLabel.Visible = false
	end

	pulseToken += 1
	local crown = if type(data.Crown) == "table" then data.Crown else nil
	local showCrown = crown ~= nil
	isWonRun = showCrown and crown.Won == true
	kingFell = showCrown and crown.KingFell == true
	cardStroke.Color = if isWonRun then COLORS.GOLD else COLORS.BORDER

	if type(data.Tip) == "string" and data.Tip ~= "" and not (showCrown and Screen.phone(gui)) then
		tipBody.Text = data.Tip
		tipBox.Visible = true
	else
		tipBody.Text = ""
		tipBox.Visible = false
	end

	local owned = {}
	if crown and type(crown.Shards) == "table" then
		for _, id in crown.Shards do
			owned[id] = true
		end
	end

	for _, entry in diamondEntries do
		local id = entry.id
		local filled = isWonRun or owned[id] == true or (crown ~= nil and crown.Got == id)
		if isWonRun then
			entry.frame.BackgroundColor3 = COLORS.CROWN_WON
		elseif filled then
			entry.frame.BackgroundColor3 = CrownLook.Colors[id] or COLORS.GOLD
		end
		entry.bgFade.targetValue = if filled then 0 else 1
		entry.strokeFade.targetValue = if filled then 1 else 0
		if isCardOpen then -- the news can come while the card still fades in: the later tween wins
			for _, target in { entry.bgFade, entry.strokeFade } do
				TweenService:Create(target.instance, OPEN_TWEEN_INFO, { [target.property] = target.targetValue }):Play()
			end
		else
			entry.frame.BackgroundTransparency = entry.bgFade.targetValue
			entry.stroke.Transparency = entry.strokeFade.targetValue
		end
		entry.frame.Size = UDim2.fromOffset(16, 16)
	end

	if isWonRun then
		crownMissingHeader.Visible = false
		crownLine.Text = "It breaks again, and he comes back stronger"
		crownLine.TextColor3 = COLORS.TEXT
		crownLine.Visible = true
	elseif crown and type(crown.Got) == "string" and crown.Got ~= "" then
		crownMissingHeader.Visible = false
		crownLine.Text = "You carry a new shard home"
		crownLine.TextColor3 = COLORS.GOLD
		crownLine.Visible = true
	elseif crown and type(crown.Missing) == "string" and crown.Missing ~= "" then
		crownMissingHeader.Visible = true
		crownLine.Text = crown.Missing
		crownLine.TextColor3 = COLORS.TEXT
		crownLine.Visible = true
	else
		crownMissingHeader.Visible = false
		crownLine.Text = ""
		crownLine.TextColor3 = COLORS.TEXT
		crownLine.Visible = false
	end

	crownBox.Visible = showCrown

	local nights = tonumber(data.Nights)
	nightsValueLabel.Text = if nights ~= nil then tostring(math.floor(nights)) else "-"

	fireValueLabel.Text = toRoman(tonumber(data.Level))
	local nextFed = tonumber(data.NextFed)
	if nextFed ~= nil and nextFed > 0 then
		local fed = tonumber(data.Fed) or 0
		fireSubLabel.Text = string.format("%d / %d", math.floor(fed), math.floor(nextFed))
		fireSubLabel.Visible = true
	else
		fireSubLabel.Text = ""
		fireSubLabel.Visible = false
	end

	local best = tonumber(data.Best)
	bestValueLabel.Text = if best ~= nil then tostring(math.floor(best)) else "-"
	if data.Record == true then
		bestValueLabel.TextColor3 = COLORS.GOLD
		bestSubLabel.Visible = true
	else
		bestValueLabel.TextColor3 = COLORS.TEXT
		bestSubLabel.Visible = false
	end
end

local function updateGamepadSelection()
	if not isCardOpen then
		return
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		if GuiService.SelectedObject == nil or not GuiService.SelectedObject:IsDescendantOf(gui) then
			GuiService.SelectedObject = playAgainButton
		end
	end
end

local function refreshRunStateUI()
	local phase = RunState:GetAttribute("Phase")
	local againAt = tonumber(RunState:GetAttribute("AgainAt")) or 0

	if phase == "Day" or phase == "Night" then
		titleLabel.Text = "Your friends ride on"
		titleLabel.TextColor3 = COLORS.TEXT
	elseif isWonRun then
		titleLabel.Text = "The crown is yours"
		titleLabel.TextColor3 = COLORS.GOLD
	elseif kingFell then
		titleLabel.Text = "The crown is whole"
		titleLabel.TextColor3 = COLORS.GOLD
	else
		titleLabel.Text = "The watch has fallen"
		titleLabel.TextColor3 = COLORS.DANGER
	end

	if pressedAgain then
		playAgainButton.Active = false
		playAgainButton.AutoButtonColor = false
		playAgainButton.BackgroundColor3 = COLORS.PANEL_LIGHT
		playAgainButton.TextColor3 = COLORS.TEXT
		playAgainStroke.Transparency = 0

		if againAt > 0 then
			local secs = getRemainingSeconds(againAt)
			lastRenderedSecond = secs
			playAgainButton.Text = string.format("Starts in %d", secs)
		else
			lastRenderedSecond = nil
			playAgainButton.Text = "\u{2713} Ready"
		end
	else
		playAgainButton.Active = true
		playAgainButton.AutoButtonColor = true
		playAgainButton.BackgroundColor3 = COLORS.EMBER
		playAgainButton.TextColor3 = COLORS.PANEL
		playAgainStroke.Transparency = 1

		if phase == "Day" or phase == "Night" then
			playAgainButton.Text = "Join them"
			lastRenderedSecond = nil
		elseif againAt > 0 then
			local secs = getRemainingSeconds(againAt)
			lastRenderedSecond = secs
			playAgainButton.Text = if isWonRun
				then string.format("Ride again (%d)", secs)
				else string.format("Play again (%d)", secs)
		else
			lastRenderedSecond = nil
			playAgainButton.Text = if isWonRun then "Ride again" else "Play again"
		end
	end

	if isCardOpen and againAt > 0 and (pressedAgain or (phase ~= "Day" and phase ~= "Night")) then
		if not countdownConnection then
			countdownConnection = RunService.Heartbeat:Connect(function()
				if not isCardOpen then
					stopCountdownLoop()
					return
				end
				local currentAgainAt = tonumber(RunState:GetAttribute("AgainAt")) or 0
				if currentAgainAt <= 0 then
					stopCountdownLoop()
					refreshRunStateUI()
					return
				end
				local secs = getRemainingSeconds(currentAgainAt)
				if secs ~= lastRenderedSecond then
					refreshRunStateUI()
				end
			end)
		end
	else
		stopCountdownLoop()
	end
end

local function refreshLobbyButtonUI()
	if pressedLobby then
		lobbyButton.Active = false
		lobbyButton.AutoButtonColor = false
		lobbyButton.Text = "On the way..."
	else
		lobbyButton.Active = true
		lobbyButton.AutoButtonColor = true
		lobbyButton.Text = "Back to the wagons"
	end
end

local function playOpenAnimation()
	cancelActiveTweens()
	card.Position = UDim2.new(0.5, 0, 0.5, SLIDE_OFFSET_Y)

	for _, target in fadeTargets do
		(target.instance :: any)[target.property] = 1
		local tween = TweenService:Create(target.instance, OPEN_TWEEN_INFO, {
			[target.property] = target.targetValue,
		})
		table.insert(activeTweens, tween)
		tween:Play()
	end

	local slideTween = TweenService:Create(card, OPEN_TWEEN_INFO, {
		Position = UDim2.fromScale(0.5, 0.5),
	})
	table.insert(activeTweens, slideTween)
	slideTween:Play()
end

local function resetTransparencies()
	for _, target in fadeTargets do
		(target.instance :: any)[target.property] = target.targetValue
	end
	card.Position = UDim2.fromScale(0.5, 0.5)
end

local function scheduleGotPulse()
	pulseToken += 1
	local token = pulseToken
	local crown = if lastInfo and type(lastInfo.Crown) == "table" then lastInfo.Crown else nil
	if not crown or crown.Won == true or type(crown.Got) ~= "string" then
		return
	end
	local entry = diamondById[crown.Got]
	if not entry then
		return
	end

	-- Pulse the newly won shard once after the card opens
	task.delay(0.5, function()
		if not isCardOpen or pulseToken ~= token then
			return
		end
		local growTween = TweenService:Create(
			entry.frame,
			TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(22, 22) }
		)
		table.insert(activeTweens, growTween)
		growTween.Completed:Once(function(state)
			if state ~= Enum.PlaybackState.Completed or not isCardOpen or pulseToken ~= token then
				return
			end
			local shrinkTween = TweenService:Create(
				entry.frame,
				TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = UDim2.fromOffset(16, 16) }
			)
			table.insert(activeTweens, shrinkTween)
			shrinkTween:Play()
		end)
		growTween:Play()
	end)
end

local function openCard()
	if isCardOpen then
		return
	end
	isCardOpen = true
	pressedAgain = false
	pressedLobby = false
	againTimeoutToken += 1
	lobbyTimeoutToken += 1

	applyInfo(lastInfo)
	refreshRunStateUI()
	refreshLobbyButtonUI()

	gui.Enabled = true
	playOpenAnimation()
	scheduleGotPulse()
	updateGamepadSelection()
end

local function closeCard()
	isCardOpen = false
	cancelActiveTweens()
	stopCountdownLoop()

	againTimeoutToken += 1
	lobbyTimeoutToken += 1
	pressedAgain = false
	pulseToken += 1
	pressedLobby = false
	lastInfo = nil

	gui.Enabled = false

	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end

	applyInfo(nil)
	resetTransparencies()
	refreshRunStateUI()
	refreshLobbyButtonUI()
end

local function syncCardVisibility()
	if localPlayer:GetAttribute("AtCard") == true then
		openCard()
	else
		closeCard()
	end
end

-- Interactions
playAgainButton.Activated:Connect(function()
	if not isCardOpen or pressedAgain then
		return
	end
	pressedAgain = true
	againTimeoutToken += 1
	local token = againTimeoutToken

	refreshRunStateUI()
	ActionRemote:FireServer("Again")

	task.delay(ACTION_TIMEOUT_SECONDS, function()
		if not isCardOpen or not pressedAgain or againTimeoutToken ~= token then
			return
		end
		local currentAgainAt = tonumber(RunState:GetAttribute("AgainAt")) or 0
		if currentAgainAt <= 0 then
			pressedAgain = false
			refreshRunStateUI()
		end
	end)
end)

lobbyButton.Activated:Connect(function()
	if not isCardOpen or pressedLobby then
		return
	end
	pressedLobby = true
	lobbyTimeoutToken += 1
	local token = lobbyTimeoutToken

	refreshLobbyButtonUI()
	ActionRemote:FireServer("ToLobby")

	task.delay(ACTION_TIMEOUT_SECONDS, function()
		if not isCardOpen or not pressedLobby or lobbyTimeoutToken ~= token then
			return
		end
		pressedLobby = false
		refreshLobbyButtonUI()
	end)
end)

-- Subscriptions
RunEndedRemote.OnClientEvent:Connect(function(info)
	if type(info) == "table" then
		lastInfo = info
	else
		lastInfo = nil
	end
	if isCardOpen then
		applyInfo(lastInfo)
		refreshRunStateUI()
		scheduleGotPulse()
	end
end)

localPlayer:GetAttributeChangedSignal("AtCard"):Connect(syncCardVisibility)

RunState:GetAttributeChangedSignal("Phase"):Connect(function()
	if isCardOpen then
		refreshRunStateUI()
	end
end)

RunState:GetAttributeChangedSignal("AgainAt"):Connect(function()
	if isCardOpen then
		refreshRunStateUI()
	end
end)

RunState:GetAttributeChangedSignal("AgainCount"):Connect(function()
	if isCardOpen then
		refreshRunStateUI()
	end
end)

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateGamepadSelection)

syncCardVisibility()
