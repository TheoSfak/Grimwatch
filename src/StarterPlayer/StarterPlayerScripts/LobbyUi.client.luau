local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Screen = require(ReplicatedStorage:WaitForChild("Screen"))

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local lobbyFolder = workspace:WaitForChild("Lobby")
local wagonsFolder = lobbyFolder:WaitForChild("Wagons")
local remotesFolder = ReplicatedStorage:WaitForChild("LobbyRemotes")
local actionRemote = remotesFolder:WaitForChild("Action") :: RemoteEvent
local noticeRemote = remotesFolder:WaitForChild("Notice") :: RemoteEvent

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local CrownLook = require(ReplicatedStorage:WaitForChild("CrownLook"))

local COLORS = {
	panel = Color3.fromRGB(16, 14, 18),
	alt = Color3.fromRGB(26, 22, 28),
	border = Color3.fromRGB(92, 74, 50),
	gold = Color3.fromRGB(245, 204, 92),
	text = Color3.fromRGB(232, 220, 196),
	dim = Color3.fromRGB(148, 138, 122),
	ember = Color3.fromRGB(240, 142, 52),
	danger = Color3.fromRGB(200, 52, 44),
	good = Color3.fromRGB(92, 174, 102),
}

local SIZE_WORDS = { "Alone", "Two", "Three", "Four", "Five" }
local NOTICE_COLORS = {
	info = COLORS.border,
	good = COLORS.good,
	danger = COLORS.danger,
}

local selectedSize = 1
local friendsOnly = false
local isChanging = false
local choiceOpen = false
local wasChoosing = false
local leavingToken = 0

local wagonModels: { [Model]: boolean } = {}
local wagonBillboards: { [Model]: { gui: BillboardGui, title: TextLabel, state: TextLabel, pips: { Frame }, leaves: TextLabel, friends: TextLabel } } = {}
local playerConns: { [Player]: RBXScriptConnection } = {}
local thumbnailCache: { [number]: string } = {}
local loadingThumbs: { [number]: boolean } = {}
local activeToasts: { Frame } = {}
local buttonTweens: { [GuiButton]: Tween } = {}
local fadeTweens: { Tween } = {}
local rideSlots: { { frame: Frame, stroke: UIStroke, avatar: ImageLabel, dot: Frame } } = {}

local function getNum(inst: Instance, name: string, fallback: number): number
	local val = inst:GetAttribute(name)
	return if typeof(val) == "number" then val else fallback
end

local function getStr(inst: Instance, name: string, fallback: string): string
	local val = inst:GetAttribute(name)
	return if typeof(val) == "string" then val else fallback
end

local function getBool(inst: Instance, name: string, fallback: boolean): boolean
	local val = inst:GetAttribute(name)
	return if typeof(val) == "boolean" then val else fallback
end

local function addCorner(parent: GuiObject, radius: UDim?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius or UDim.new(0, 8)
	corner.Parent = parent
	return corner
end

local function addStroke(parent: GuiObject, color: Color3, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = color
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function addGradient(parent: GuiObject, rotation: number?)
	local grad = Instance.new("UIGradient")
	grad.Rotation = rotation or 90
	grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(210, 205, 200))
	grad.Parent = parent
	return grad
end

local function addPadding(parent: GuiObject, v: number, h: number)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, v)
	pad.PaddingBottom = UDim.new(0, v)
	pad.PaddingLeft = UDim.new(0, h)
	pad.PaddingRight = UDim.new(0, h)
	pad.Parent = parent
end

local function makeLabel(parent: Instance, text: string, size: number, font: Enum.Font, color: Color3): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Font = font
	lbl.Text = text
	lbl.TextSize = size
	lbl.TextColor3 = color
	lbl.Parent = parent
	return lbl
end

local function stylePanel(frame: Frame, bg: Color3?)
	frame.BackgroundColor3 = bg or COLORS.panel
	frame.BorderSizePixel = 0
	addCorner(frame)
	addStroke(frame, COLORS.border)
	addGradient(frame)
end

local function shiftColor(color: Color3, delta: number): Color3
	return Color3.new(
		math.clamp(color.R + delta, 0, 1),
		math.clamp(color.G + delta, 0, 1),
		math.clamp(color.B + delta, 0, 1)
	)
end

local function attachButtonTween(btn: GuiButton, getBase: () -> Color3, isDisabled: (() -> boolean)?)
	local hovered = false
	local pressed = false

	local function play(delta: number)
		if buttonTweens[btn] then
			buttonTweens[btn]:Cancel()
		end
		local target = shiftColor(getBase(), delta)
		local tween = TweenService:Create(btn, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = target,
		})
		buttonTweens[btn] = tween
		tween:Play()
	end

	btn.MouseEnter:Connect(function()
		hovered = true
		if isDisabled and isDisabled() then
			return
		end
		play(0.05)
	end)
	btn.MouseLeave:Connect(function()
		hovered = false
		pressed = false
		play(0)
	end)
	btn.MouseButton1Down:Connect(function()
		pressed = true
		if isDisabled and isDisabled() then
			return
		end
		play(-0.06)
	end)
	btn.MouseButton1Up:Connect(function()
		if not pressed then
			return
		end
		pressed = false
		if isDisabled and isDisabled() then
			play(0)
		else
			play(if hovered then 0.05 else 0)
		end
	end)
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "LobbyUi"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false
screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
screenGui.DisplayOrder = 5
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local uiScale = Instance.new("UIScale")
uiScale.Parent = screenGui

local function updateScale()
	local size = screenGui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	uiScale.Scale = math.clamp(math.min(size.X / 1100, size.Y / 640), 0.62, 1.15)
	if Screen.phone(screenGui) then
		uiScale.Scale = math.clamp(math.min(size.X / 760, size.Y / 345), 0.7, 1.15) -- words a person can read
	end
end

screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
updateScale()

-- Top centre stack for hint and toast notices
local topStack = Instance.new("Frame")
topStack.Name = "TopStack"
topStack.AnchorPoint = Vector2.new(0.5, 0)
topStack.Position = UDim2.new(0.5, 0, 0, 10)
topStack.Size = UDim2.fromOffset(620, 0)
topStack.AutomaticSize = Enum.AutomaticSize.Y
topStack.BackgroundTransparency = 1
topStack.Parent = screenGui

local topLayout = Instance.new("UIListLayout")
topLayout.SortOrder = Enum.SortOrder.LayoutOrder
topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
topLayout.Padding = UDim.new(0, 8)
topLayout.Parent = topStack

local hintFrame = Instance.new("Frame")
hintFrame.Name = "Hint"
hintFrame.LayoutOrder = 1
hintFrame.Size = UDim2.fromOffset(410, 0)
hintFrame.AutomaticSize = Enum.AutomaticSize.Y
hintFrame.BackgroundTransparency = 0.3
stylePanel(hintFrame, COLORS.panel)
addPadding(hintFrame, 8, 16)
hintFrame.Parent = topStack

local hintLayout = Instance.new("UIListLayout")
hintLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
hintLayout.Padding = UDim.new(0, 2)
hintLayout.Parent = hintFrame

local hintMain = makeLabel(hintFrame, "Press Play, or step into a ring behind a wagon", 16, Enum.Font.GothamMedium, COLORS.text)
hintMain.Size = UDim2.new(1, 0, 0, 20)

local noticeStack = Instance.new("Frame")
noticeStack.Name = "Notices"
noticeStack.LayoutOrder = 2
noticeStack.Size = UDim2.fromOffset(460, 0)
noticeStack.AutomaticSize = Enum.AutomaticSize.Y
noticeStack.BackgroundTransparency = 1
noticeStack.Parent = topStack

local noticeLayout = Instance.new("UIListLayout")
noticeLayout.SortOrder = Enum.SortOrder.LayoutOrder
noticeLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
noticeLayout.Padding = UDim.new(0, 6)
noticeLayout.Parent = noticeStack

local noticeOrder = 0
local function showNotice(text: string, kind: string)
	while #activeToasts >= 3 do
		local oldest = table.remove(activeToasts, 1)
		if oldest then
			oldest:Destroy()
		end
	end

	noticeOrder += 1
	local toast = Instance.new("Frame")
	toast.LayoutOrder = noticeOrder
	toast.Size = UDim2.new(1, 0, 0, 36)
	toast.BackgroundColor3 = COLORS.panel
	toast.BackgroundTransparency = 1
	toast.BorderSizePixel = 0
	addCorner(toast)
	local accent = NOTICE_COLORS[kind] or COLORS.border
	local stroke = addStroke(toast, accent, 1)
	addGradient(toast)
	addPadding(toast, 6, 14)

	local label = makeLabel(toast, text, 14, Enum.Font.GothamMedium, COLORS.text)
	label.Size = UDim2.fromScale(1, 1)
	label.TextTransparency = 1
	label.TextTruncate = Enum.TextTruncate.AtEnd

	toast.Parent = noticeStack
	table.insert(activeToasts, toast)

	local inInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(toast, inInfo, { BackgroundTransparency = 0.08 }):Play()
	TweenService:Create(stroke, inInfo, { Transparency = 0 }):Play()
	TweenService:Create(label, inInfo, { TextTransparency = 0 }):Play()

	task.delay(4, function()
		if not toast.Parent then
			return
		end
		local outInfo = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local fade = TweenService:Create(toast, outInfo, { BackgroundTransparency = 1 })
		TweenService:Create(stroke, outInfo, { Transparency = 1 }):Play()
		TweenService:Create(label, outInfo, { TextTransparency = 1 }):Play()
		fade.Completed:Connect(function()
			local idx = table.find(activeToasts, toast)
			if idx then
				table.remove(activeToasts, idx)
			end
			toast:Destroy()
		end)
		fade:Play()
	end)
end

-- Choice panel (centred)
local choicePanel = Instance.new("Frame")
choicePanel.Name = "ChoicePanel"
choicePanel.AnchorPoint = Vector2.new(0.5, 0.5)
choicePanel.Position = UDim2.fromScale(0.5, 0.5)
choicePanel.Size = UDim2.fromOffset(600, 0)
choicePanel.AutomaticSize = Enum.AutomaticSize.Y
choicePanel.Visible = false
stylePanel(choicePanel, COLORS.panel)
addPadding(choicePanel, 16, 20)
local choicePadding = choicePanel:FindFirstChildOfClass("UIPadding")
choicePanel.Parent = screenGui

local choiceLayout = Instance.new("UIListLayout")
choiceLayout.SortOrder = Enum.SortOrder.LayoutOrder
choiceLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
choiceLayout.Padding = UDim.new(0, 10)
choiceLayout.Parent = choicePanel

local choiceHeader = Instance.new("Frame")
choiceHeader.LayoutOrder = 1
choiceHeader.Size = UDim2.new(1, 0, 0, 56)
choiceHeader.BackgroundTransparency = 1
choiceHeader.Parent = choicePanel

local choiceTitle = makeLabel(choiceHeader, "Who rides, and for what?", 30, Enum.Font.Fondamento, COLORS.text)
choiceTitle.Size = UDim2.new(1, 0, 0, 34)

local choiceSub = makeLabel(choiceHeader, "Only this many can board. The wagon takes you to your own keep.", 15, Enum.Font.GothamMedium, COLORS.dim)
choiceSub.Position = UDim2.fromOffset(0, 36)
choiceSub.Size = UDim2.new(1, 0, 0, 20)

local numRow = Instance.new("Frame")
numRow.LayoutOrder = 2
numRow.Size = UDim2.new(1, 0, 0, 112)
numRow.BackgroundTransparency = 1
numRow.Parent = choicePanel

local numLayout = Instance.new("UIListLayout")
numLayout.FillDirection = Enum.FillDirection.Horizontal
numLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
numLayout.Padding = UDim.new(0, 10)
numLayout.Parent = numRow

local sizeButtons: { { btn: TextButton, stroke: UIStroke, numLabel: TextLabel, wordLabel: TextLabel, iconsRow: Frame, parts: { Frame } } } = {}
local aim = ""
local aimPickedByHost = false
local aimLockUntil = 0
local lockNoticeSeq = 0
local refresh: () -> ()

local function parseShards(str: string?): { [string]: boolean }
	local owned: { [string]: boolean } = {}
	if type(str) == "string" and str ~= "" then
		for part in string.gmatch(str, "[^,]+") do
			local id = string.match(part, "^%s*(.-)%s*$")
			if id and id ~= "" then
				owned[id] = true
			end
		end
	end
	return owned
end

local function hasAllShards(owned: { [string]: boolean }): boolean
	for _, item in Config.Crown.List do
		if item.Id ~= "King" and not owned[item.Id] then
			return false
		end
	end
	return true
end

local function defaultAim(): string
	local owned = parseShards(getStr(localPlayer, "Shards", ""))
	for _, item in Config.Crown.List do
		if item.Id ~= "King" and not owned[item.Id] then
			return item.Id
		end
	end
	return "King"
end

local function findAimInfo(id: string): { Name: string, Task: string, Color: Color3 }
	for _, item in Config.Crown.List do
		if item.Id == id then
			return {
				Name = item.Name,
				Task = item.Task,
				Color = CrownLook.Colors[id] or COLORS.text,
			}
		end
	end
	return {
		Name = Config.Crown.Endless.Name,
		Task = Config.Crown.Endless.Task,
		Color = COLORS.text,
	}
end

local function currentWagonModel(): Model?
	local num = getNum(localPlayer, "Wagon", 0)
	if num <= 0 then
		return nil
	end
	for wagon in wagonModels do
		if getNum(wagon, "Number", 0) == num then
			return wagon
		end
	end
	return nil
end

local function minAllowedSize(): number
	local wagon = currentWagonModel()
	if not wagon then
		return 1
	end
	return math.clamp(getNum(wagon, "Count", 1), 1, 5)
end

local function confirmChoice()
	if not choiceOpen then
		return
	end
	local sendFriends = if selectedSize > 1 then friendsOnly else false
	actionRemote:FireServer("Open", selectedSize, sendFriends, aim)
	isChanging = false
	refresh()
end

for i = 1, 5 do
	local btn = Instance.new("TextButton")
	btn.Name = "Size" .. i
	btn.Size = UDim2.fromOffset(104, 112)
	btn.AutoButtonColor = false
	btn.Text = ""
	btn.BackgroundColor3 = COLORS.alt
	btn.BorderSizePixel = 0
	addCorner(btn)
	local stroke = addStroke(btn, COLORS.border)
	addGradient(btn)
	btn.Parent = numRow

	local numLbl = makeLabel(btn, tostring(i), 30, Enum.Font.Fondamento, COLORS.text)
	numLbl.Position = UDim2.fromOffset(0, 10)
	numLbl.Size = UDim2.new(1, 0, 0, 32)

	local wordLbl = makeLabel(btn, SIZE_WORDS[i], 14, Enum.Font.GothamMedium, COLORS.dim)
	wordLbl.Position = UDim2.fromOffset(0, 44)
	wordLbl.Size = UDim2.new(1, 0, 0, 18)

	local iconsRow = Instance.new("Frame")
	iconsRow.Position = UDim2.new(0, 0, 0, 72)
	iconsRow.Size = UDim2.new(1, 0, 0, 22)
	iconsRow.BackgroundTransparency = 1
	iconsRow.Parent = btn

	local iconsLayout = Instance.new("UIListLayout")
	iconsLayout.FillDirection = Enum.FillDirection.Horizontal
	iconsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	iconsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	iconsLayout.Padding = UDim.new(0, 4)
	iconsLayout.Parent = iconsRow

	local parts: { Frame } = {}
	for _ = 1, i do
		local person = Instance.new("Frame")
		person.Size = UDim2.fromOffset(10, 18)
		person.BackgroundTransparency = 1
		person.Parent = iconsRow

		local head = Instance.new("Frame")
		head.AnchorPoint = Vector2.new(0.5, 0)
		head.Position = UDim2.fromScale(0.5, 0)
		head.Size = UDim2.fromOffset(6, 6)
		head.BorderSizePixel = 0
		head.BackgroundColor3 = COLORS.dim
		addCorner(head, UDim.new(1, 0))
		head.Parent = person

		local body = Instance.new("Frame")
		body.AnchorPoint = Vector2.new(0.5, 1)
		body.Position = UDim2.fromScale(0.5, 1)
		body.Size = UDim2.fromOffset(10, 10)
		body.BorderSizePixel = 0
		body.BackgroundColor3 = COLORS.dim
		addCorner(body, UDim.new(0, 4))
		body.Parent = person

		table.insert(parts, head)
		table.insert(parts, body)
	end

	attachButtonTween(btn, function()
		return if selectedSize == i then Color3.fromRGB(46, 38, 24) else COLORS.alt
	end, function()
		return i < minAllowedSize()
	end)

	btn.Activated:Connect(function()
		if i < minAllowedSize() then
			return
		end
		selectedSize = i
		refresh()
	end)

	sizeButtons[i] = {
		btn = btn,
		stroke = stroke,
		numLabel = numLbl,
		wordLabel = wordLbl,
		iconsRow = iconsRow,
		parts = parts,
	}
end

local aimSection = Instance.new("Frame")
aimSection.Name = "AimSection"
aimSection.LayoutOrder = 3
aimSection.Size = UDim2.new(1, 0, 0, 86)
aimSection.BackgroundTransparency = 1
aimSection.Parent = choicePanel

local aimRow = Instance.new("Frame")
aimRow.Size = UDim2.new(1, 0, 0, 62)
aimRow.BackgroundTransparency = 1
aimRow.Parent = aimSection

local aimLayout = Instance.new("UIListLayout")
aimLayout.FillDirection = Enum.FillDirection.Horizontal
aimLayout.SortOrder = Enum.SortOrder.LayoutOrder
aimLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
aimLayout.Padding = UDim.new(0, 10)
aimLayout.Parent = aimRow

local aimTaskLbl = makeLabel(aimSection, "", 15, Enum.Font.GothamMedium, COLORS.text)
aimTaskLbl.Position = UDim2.fromOffset(0, 66)
aimTaskLbl.Size = UDim2.new(1, 0, 0, 20)
aimTaskLbl.TextTruncate = Enum.TextTruncate.AtEnd

local aimButtons: { {
	id: string,
	btn: TextButton,
	stroke: UIStroke,
	gem: Frame?,
	gemStroke: UIStroke?,
	check: TextLabel?,
	crownParts: { Frame }?,
	lockFrames: { Frame }?,
	endlessLbl: TextLabel?,
} } = {}

local aimIds: { string } = {}
for _, item in Config.Crown.List do
	table.insert(aimIds, item.Id)
end
table.insert(aimIds, "")

for order, aimId in aimIds do
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = order
	btn.Name = if aimId == "" then "AimEndless" else "Aim" .. aimId
	btn.Size = UDim2.fromOffset(62, 62)
	btn.AutoButtonColor = false
	btn.Text = ""
	btn.BackgroundColor3 = COLORS.alt
	btn.BorderSizePixel = 0
	addCorner(btn)
	local stroke = addStroke(btn, COLORS.border)
	addGradient(btn)
	btn.Parent = aimRow

	local entry = {
		id = aimId,
		btn = btn,
		stroke = stroke,
	}

	if aimId == "" then
		local lbl = makeLabel(btn, "∞", 28, Enum.Font.Fondamento, COLORS.text)
		lbl.Size = UDim2.fromScale(1, 1)
		entry.endlessLbl = lbl
	elseif aimId == "King" then
		local crownBox = Instance.new("Frame")
		crownBox.AnchorPoint = Vector2.new(0.5, 0.5)
		crownBox.Position = UDim2.fromScale(0.5, 0.5)
		crownBox.Size = UDim2.fromOffset(24, 18)
		crownBox.BackgroundTransparency = 1
		crownBox.Parent = btn

		local crownColor = CrownLook.Colors["King"] or COLORS.gold
		local bars: { Frame } = {}
		local specs = {
			{ x = 0, w = 6, h = 12 },
			{ x = 9, w = 6, h = 18 },
			{ x = 18, w = 6, h = 12 },
		}
		for _, s in specs do
			local bar = Instance.new("Frame")
			bar.AnchorPoint = Vector2.new(0, 1)
			bar.Position = UDim2.new(0, s.x, 1, 0)
			bar.Size = UDim2.fromOffset(s.w, s.h)
			bar.BackgroundColor3 = crownColor
			bar.BorderSizePixel = 0
			addCorner(bar, UDim.new(0, 2))
			bar.Parent = crownBox
			table.insert(bars, bar)
		end
		entry.crownParts = bars

		local lockBox = Instance.new("Frame")
		lockBox.AnchorPoint = Vector2.new(1, 1)
		lockBox.Position = UDim2.new(1, -4, 1, -4)
		lockBox.Size = UDim2.fromOffset(12, 12)
		lockBox.BackgroundTransparency = 1
		lockBox.ZIndex = 2
		lockBox.Parent = btn

		local shackle = Instance.new("Frame")
		shackle.Position = UDim2.fromOffset(2, 0)
		shackle.Size = UDim2.fromOffset(8, 7)
		shackle.BackgroundTransparency = 1
		shackle.ZIndex = 2
		addCorner(shackle, UDim.new(1, 0))
		addStroke(shackle, COLORS.dim)
		shackle.Parent = lockBox

		local body = Instance.new("Frame")
		body.Position = UDim2.fromOffset(1, 5)
		body.Size = UDim2.fromOffset(10, 7)
		body.BackgroundColor3 = COLORS.dim
		body.BorderSizePixel = 0
		body.ZIndex = 2
		addCorner(body, UDim.new(0, 2))
		body.Parent = lockBox

		entry.lockFrames = { shackle, body }
	else
		local color = CrownLook.Colors[aimId] or COLORS.gold
		local gem = Instance.new("Frame")
		gem.AnchorPoint = Vector2.new(0.5, 0.5)
		gem.Position = UDim2.fromScale(0.5, 0.5)
		gem.Size = UDim2.fromOffset(22, 22)
		gem.Rotation = 45
		gem.BackgroundColor3 = color
		gem.BorderSizePixel = 0
		local gemStroke = addStroke(gem, color)
		gem.Parent = btn

		local check = makeLabel(btn, "✓", 12, Enum.Font.GothamBold, COLORS.good)
		check.AnchorPoint = Vector2.new(1, 0)
		check.Position = UDim2.new(1, -4, 0, 2)
		check.Size = UDim2.fromOffset(14, 14)
		check.ZIndex = 2
		check.Visible = false

		entry.gem = gem
		entry.gemStroke = gemStroke
		entry.check = check
	end

	attachButtonTween(btn, function()
		return if aim == aimId then Color3.fromRGB(46, 38, 24) else COLORS.alt
	end, function()
		return aimId == "King" and not hasAllShards(parseShards(getStr(localPlayer, "Shards", "")))
	end)

	btn.Activated:Connect(function()
		if aimId == "King" and not hasAllShards(parseShards(getStr(localPlayer, "Shards", ""))) then
			lockNoticeSeq += 1
			local seq = lockNoticeSeq
			aimLockUntil = os.clock() + 2.5
			refresh()
			task.delay(2.5, function()
				if lockNoticeSeq == seq then
					aimLockUntil = 0
					refresh()
				end
			end)
			return
		end
		aim = aimId
		aimPickedByHost = true
		aimLockUntil = 0
		refresh()
	end)

	table.insert(aimButtons, entry)
end

local function stepAim(dir: number)
	local owned = parseShards(getStr(localPlayer, "Shards", ""))
	local allFive = hasAllShards(owned)
	local pickable: { string } = {}
	for _, entry in aimButtons do
		if entry.id ~= "King" or allFive then
			table.insert(pickable, entry.id)
		end
	end
	if #pickable == 0 then
		return
	end
	local idx = table.find(pickable, aim) or 1
	local nextIdx = ((idx - 1 + dir) % #pickable) + 1
	aim = pickable[nextIdx]
	aimPickedByHost = true
	aimLockUntil = 0
	refresh()
end

localPlayer:GetAttributeChangedSignal("Shards"):Connect(function()
	if choiceOpen and not isChanging and not aimPickedByHost then
		aim = defaultAim()
	end
	refresh()
end)

local friendsRow = Instance.new("TextButton")
friendsRow.Name = "FriendsOnlyRow"
friendsRow.LayoutOrder = 4
friendsRow.Size = UDim2.new(1, 0, 0, 72)
friendsRow.AutoButtonColor = false
friendsRow.Text = ""
friendsRow.BackgroundColor3 = COLORS.alt
friendsRow.BorderSizePixel = 0
addCorner(friendsRow)
addStroke(friendsRow, COLORS.border)
addGradient(friendsRow)
addPadding(friendsRow, 0, 16)
friendsRow.Parent = choicePanel

local friendsTitle = makeLabel(friendsRow, "Friends only", 18, Enum.Font.GothamMedium, COLORS.text)
friendsTitle.Size = UDim2.new(1, -72, 1, 0)
friendsTitle.TextXAlignment = Enum.TextXAlignment.Left

local switchTrack = Instance.new("Frame")
switchTrack.AnchorPoint = Vector2.new(1, 0.5)
switchTrack.Position = UDim2.fromScale(1, 0.5)
switchTrack.Size = UDim2.fromOffset(54, 30)
switchTrack.BackgroundColor3 = COLORS.panel
switchTrack.BorderSizePixel = 0
addCorner(switchTrack, UDim.new(1, 0))
local switchStroke = addStroke(switchTrack, COLORS.border)
switchTrack.Parent = friendsRow

local switchKnob = Instance.new("Frame")
switchKnob.AnchorPoint = Vector2.new(0, 0.5)
switchKnob.Position = UDim2.new(0, 4, 0.5, 0)
switchKnob.Size = UDim2.fromOffset(22, 22)
switchKnob.BackgroundColor3 = COLORS.dim
switchKnob.BorderSizePixel = 0
addCorner(switchKnob, UDim.new(1, 0))
switchKnob.Parent = switchTrack

attachButtonTween(friendsRow, function()
	return COLORS.alt
end)

friendsRow.Activated:Connect(function()
	friendsOnly = not friendsOnly
	refresh()
end)

local choiceActions = Instance.new("Frame")
choiceActions.LayoutOrder = 5
choiceActions.Size = UDim2.new(1, 0, 0, 74)
choiceActions.BackgroundTransparency = 1
choiceActions.Parent = choicePanel

local confirmBtn = Instance.new("TextButton")
confirmBtn.Name = "Confirm"
confirmBtn.Size = UDim2.new(0.68, -5, 1, 0)
confirmBtn.AutoButtonColor = false
confirmBtn.Font = Enum.Font.Fondamento
confirmBtn.TextSize = 24
confirmBtn.TextColor3 = COLORS.panel
confirmBtn.Text = "Open the wagon"
confirmBtn.BackgroundColor3 = COLORS.ember
confirmBtn.BorderSizePixel = 0
addCorner(confirmBtn)
addStroke(confirmBtn, COLORS.gold)
addGradient(confirmBtn)
confirmBtn.Parent = choiceActions

attachButtonTween(confirmBtn, function()
	return COLORS.ember
end)
confirmBtn.Activated:Connect(confirmChoice)

local choiceLeaveBtn = Instance.new("TextButton")
choiceLeaveBtn.Name = "GetOff"
choiceLeaveBtn.Position = UDim2.new(0.68, 5, 0, 0)
choiceLeaveBtn.Size = UDim2.new(0.32, -5, 1, 0)
choiceLeaveBtn.AutoButtonColor = false
choiceLeaveBtn.Font = Enum.Font.GothamMedium
choiceLeaveBtn.TextSize = 16
choiceLeaveBtn.TextColor3 = COLORS.dim
choiceLeaveBtn.Text = "Get off"
choiceLeaveBtn.BackgroundColor3 = COLORS.alt
choiceLeaveBtn.BorderSizePixel = 0
addCorner(choiceLeaveBtn)
addStroke(choiceLeaveBtn, COLORS.border)
addGradient(choiceLeaveBtn)
choiceLeaveBtn.Parent = choiceActions

attachButtonTween(choiceLeaveBtn, function()
	return COLORS.alt
end)
choiceLeaveBtn.Activated:Connect(function()
	actionRemote:FireServer("Leave")
end)

-- Ride panel (bottom centre)
local ridePanel = Instance.new("Frame")
ridePanel.Name = "RidePanel"
ridePanel.AnchorPoint = Vector2.new(0.5, 1)
ridePanel.Position = UDim2.new(0.5, 0, 1, -12)
ridePanel.Size = UDim2.fromOffset(580, 0)
ridePanel.AutomaticSize = Enum.AutomaticSize.Y
ridePanel.Visible = false
stylePanel(ridePanel, COLORS.panel)
addPadding(ridePanel, 12, 16)
ridePanel.Parent = screenGui

local rideLayout = Instance.new("UIListLayout")
rideLayout.SortOrder = Enum.SortOrder.LayoutOrder
rideLayout.Padding = UDim.new(0, 10)
rideLayout.Parent = ridePanel

local rideTop = Instance.new("Frame")
rideTop.LayoutOrder = 1
rideTop.Size = UDim2.new(1, 0, 0, 62)
rideTop.BackgroundTransparency = 1
rideTop.Parent = ridePanel

local rideAimRow = Instance.new("Frame")
rideAimRow.Name = "Z_AimRow"
rideAimRow.LayoutOrder = 1
rideAimRow.Size = UDim2.new(1, 0, 0, 20)
rideAimRow.BackgroundTransparency = 1
rideAimRow.Parent = ridePanel

local rideAimGem = Instance.new("Frame")
rideAimGem.AnchorPoint = Vector2.new(0, 0.5)
rideAimGem.Position = UDim2.new(0, 4, 0.5, 0)
rideAimGem.Size = UDim2.fromOffset(10, 10)
rideAimGem.Rotation = 45
rideAimGem.BorderSizePixel = 0
rideAimGem.Parent = rideAimRow

local rideAimLbl = makeLabel(rideAimRow, "", 15, Enum.Font.GothamMedium, COLORS.text)
rideAimLbl.Position = UDim2.fromOffset(22, 0)
rideAimLbl.Size = UDim2.new(1, -22, 1, 0)
rideAimLbl.TextXAlignment = Enum.TextXAlignment.Left
rideAimLbl.TextTruncate = Enum.TextTruncate.AtEnd

local rideInfo = Instance.new("Frame")
rideInfo.Size = UDim2.new(0, 114, 1, 0)
rideInfo.BackgroundTransparency = 1
rideInfo.Parent = rideTop

local rideWagonLbl = makeLabel(rideInfo, "Wagon 1", 22, Enum.Font.Fondamento, COLORS.text)
rideWagonLbl.Size = UDim2.new(1, 0, 0, 28)
rideWagonLbl.Position = UDim2.fromOffset(0, 4)
rideWagonLbl.TextXAlignment = Enum.TextXAlignment.Left

local rideCountLbl = makeLabel(rideInfo, "1 / 1", 16, Enum.Font.GothamMedium, COLORS.dim)
rideCountLbl.Size = UDim2.new(1, 0, 0, 22)
rideCountLbl.Position = UDim2.fromOffset(0, 34)
rideCountLbl.TextXAlignment = Enum.TextXAlignment.Left

local slotsFrame = Instance.new("Frame")
slotsFrame.AnchorPoint = Vector2.new(0.5, 0.5)
slotsFrame.Position = UDim2.fromScale(0.5, 0.5)
slotsFrame.Size = UDim2.fromOffset(302, 54)
slotsFrame.BackgroundTransparency = 1
slotsFrame.Parent = rideTop

local slotsLayout = Instance.new("UIListLayout")
slotsLayout.FillDirection = Enum.FillDirection.Horizontal
slotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
slotsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
slotsLayout.Padding = UDim.new(0, 8)
slotsLayout.Parent = slotsFrame

for i = 1, 5 do
	local slot = Instance.new("Frame")
	slot.Name = "Slot" .. i
	slot.Size = UDim2.fromOffset(54, 54)
	slot.BackgroundColor3 = COLORS.alt
	slot.BorderSizePixel = 0
	addCorner(slot, UDim.new(1, 0))
	local stroke = addStroke(slot, COLORS.border)
	slot.Parent = slotsFrame

	local avatar = Instance.new("ImageLabel")
	avatar.Size = UDim2.fromScale(1, 1)
	avatar.BackgroundTransparency = 1
	avatar.Visible = false
	addCorner(avatar, UDim.new(1, 0))
	avatar.Parent = slot

	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(10, 10)
	dot.BackgroundColor3 = COLORS.dim
	dot.BackgroundTransparency = 0.55
	dot.BorderSizePixel = 0
	addCorner(dot, UDim.new(1, 0))
	dot.Parent = slot

	rideSlots[i] = { frame = slot, stroke = stroke, avatar = avatar, dot = dot }
end

local countdownBox = Instance.new("Frame")
countdownBox.AnchorPoint = Vector2.new(1, 0.5)
countdownBox.Position = UDim2.fromScale(1, 0.5)
countdownBox.Size = UDim2.fromOffset(90, 56)
countdownBox.BackgroundTransparency = 1
countdownBox.Parent = rideTop

local countdownNumLbl = makeLabel(countdownBox, "0", 30, Enum.Font.Fondamento, COLORS.gold)
countdownNumLbl.Size = UDim2.new(1, 0, 0, 34)
countdownNumLbl.TextXAlignment = Enum.TextXAlignment.Right

local countdownSubLbl = makeLabel(countdownBox, "leaves in", 12, Enum.Font.GothamMedium, COLORS.dim)
countdownSubLbl.Position = UDim2.fromOffset(0, 36)
countdownSubLbl.Size = UDim2.new(1, 0, 0, 16)
countdownSubLbl.TextXAlignment = Enum.TextXAlignment.Right

local rideBottom = Instance.new("Frame")
rideBottom.LayoutOrder = 2
rideBottom.Size = UDim2.new(1, 0, 0, 72)
rideBottom.BackgroundTransparency = 1
rideBottom.Parent = ridePanel

local rideBtns = Instance.new("Frame")
rideBtns.Size = UDim2.fromScale(1, 1)
rideBtns.BackgroundTransparency = 1
rideBtns.Parent = rideBottom

local rideBtnsLayout = Instance.new("UIListLayout")
rideBtnsLayout.FillDirection = Enum.FillDirection.Horizontal
rideBtnsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
rideBtnsLayout.Padding = UDim.new(0, 10)
rideBtnsLayout.Parent = rideBtns

local function makeRideBtn(name: string, text: string, bg: Color3, fg: Color3, strokeCol: Color3): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.fromOffset(172, 72)
	btn.AutoButtonColor = false
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 18
	btn.Text = text
	btn.TextColor3 = fg
	btn.BackgroundColor3 = bg
	btn.BorderSizePixel = 0
	addCorner(btn)
	addStroke(btn, strokeCol)
	addGradient(btn)
	btn.Parent = rideBtns
	attachButtonTween(btn, function()
		return bg
	end)
	return btn
end

local goNowBtn = makeRideBtn("GoNow", "Go now", COLORS.ember, COLORS.panel, COLORS.gold)
goNowBtn.Font = Enum.Font.Fondamento
goNowBtn.TextSize = 22
goNowBtn.Activated:Connect(function()
	actionRemote:FireServer("Go")
end)

local changeBtn = makeRideBtn("Change", "Change", COLORS.alt, COLORS.text, COLORS.border)
changeBtn.Activated:Connect(function()
	local wagon = currentWagonModel()
	if not wagon then
		return
	end
	local count = math.clamp(getNum(wagon, "Count", 1), 1, 5)
	selectedSize = math.clamp(math.max(getNum(wagon, "Size", 1), count), 1, 5)
	friendsOnly = getBool(wagon, "FriendsOnly", false)
	aim = getStr(wagon, "Aim", "")
	aimPickedByHost = true
	aimLockUntil = 0
	isChanging = true
	refresh()
end)

local rideLeaveBtn = makeRideBtn("GetOff", "Get off", COLORS.alt, COLORS.dim, COLORS.border)
rideLeaveBtn.Activated:Connect(function()
	actionRemote:FireServer("Leave")
end)

local holdOnLabel = makeLabel(rideBottom, "Hold on...", 24, Enum.Font.Fondamento, COLORS.gold)
holdOnLabel.Size = UDim2.fromScale(1, 1)
holdOnLabel.Visible = false

-- Leaving fade ScreenGui and matching static TeleportGui
local function createFadeGui(name: string, startOpaque: boolean): (ScreenGui, Frame, TextLabel, TextLabel)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 50
	gui.Enabled = startOpaque

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = COLORS.panel
	bg.BackgroundTransparency = if startOpaque then 0 else 1
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local title = makeLabel(bg, "The wagon rolls to Grimwatch", 46, Enum.Font.Fondamento, COLORS.text)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.new(0.5, 0, 0.5, -24)
	title.Size = UDim2.new(0.88, 0, 0, 110)
	title.TextWrapped = true
	title.TextTransparency = if startOpaque then 0 else 1

	local sub = makeLabel(bg, "Hold on to your lantern.", 18, Enum.Font.GothamMedium, COLORS.dim)
	sub.AnchorPoint = Vector2.new(0.5, 0.5)
	sub.Position = UDim2.new(0.5, 0, 0.5, 42)
	sub.Size = UDim2.new(0.88, 0, 0, 28)
	sub.TextTransparency = if startOpaque then 0 else 1

	return gui, bg, title, sub
end

local fadeGui, fadeBg, fadeTitle, fadeSub = createFadeGui("LobbyFadeUi", false)
fadeGui.Parent = playerGui

local teleportGui = createFadeGui("GrimwatchTeleportGui", true)
pcall(function()
	TeleportService:SetTeleportGui(teleportGui)
end)

local function cancelFadeTweens()
	for _, t in fadeTweens do
		t:Cancel()
	end
	table.clear(fadeTweens)
end

local isFadeActive = false
local function setLeavingFade(shouldFade: boolean)
	if shouldFade == isFadeActive then
		return
	end
	isFadeActive = shouldFade
	leavingToken += 1
	local token = leavingToken
	cancelFadeTweens()

	if shouldFade then
		task.delay(1.6, function()
			if token ~= leavingToken then
				return
			end
			fadeGui.Enabled = true
			local info = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			local tBg = TweenService:Create(fadeBg, info, { BackgroundTransparency = 0 })
			local tTitle = TweenService:Create(fadeTitle, info, { TextTransparency = 0 })
			local tSub = TweenService:Create(fadeSub, info, { TextTransparency = 0 })
			fadeTweens = { tBg, tTitle, tSub }
			tBg:Play()
			tTitle:Play()
			tSub:Play()
		end)
	else
		local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local tBg = TweenService:Create(fadeBg, info, { BackgroundTransparency = 1 })
		local tTitle = TweenService:Create(fadeTitle, info, { TextTransparency = 1 })
		local tSub = TweenService:Create(fadeSub, info, { TextTransparency = 1 })
		fadeTweens = { tBg, tTitle, tSub }
		tBg.Completed:Connect(function()
			if token == leavingToken then
				fadeGui.Enabled = false
			end
		end)
		tBg:Play()
		tTitle:Play()
		tSub:Play()
	end
end

local function assignHeadshot(userId: number, targetImage: ImageLabel)
	targetImage:SetAttribute("TargetUserId", userId)
	local cached = thumbnailCache[userId]
	if cached then
		targetImage.Image = cached
		return
	end
	targetImage.Image = ""
	if loadingThumbs[userId] then
		return
	end
	loadingThumbs[userId] = true
	task.spawn(function()
		local ok, content, isReady = pcall(
			Players.GetUserThumbnailAsync,
			Players,
			userId,
			Enum.ThumbnailType.HeadShot,
			Enum.ThumbnailSize.Size100x100
		)
		loadingThumbs[userId] = nil
		if ok and isReady and typeof(content) == "string" and content ~= "" then
			thumbnailCache[userId] = content
			for _, slot in rideSlots do
				if slot.avatar:GetAttribute("TargetUserId") == userId then
					slot.avatar.Image = content
				end
			end
		end
	end)
end

local function createBillboard(wagon: Model)
	if wagonBillboards[wagon] then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "WagonBillboard_" .. wagon.Name
	gui.Size = UDim2.new(8.5, 34, 3.85, 15) -- smaller far away, so that ten of them fit side by side
	gui.MaxDistance = 130
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false

	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0, 1)
	card.Position = UDim2.fromScale(0, 1)
	card.Size = UDim2.fromOffset(190, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundTransparency = 0.08
	local fit = Instance.new("UIScale")
	fit.Parent = card
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fit.Scale = math.max(gui.AbsoluteSize.X / 190, 0.1)
	end)
	stylePanel(card, COLORS.panel)
	addPadding(card, 5, 8)
	card.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 2)
	layout.Parent = card

	local title = makeLabel(card, "Wagon", 12, Enum.Font.GothamMedium, COLORS.dim)
	title.LayoutOrder = 1
	title.Size = UDim2.new(1, 0, 0, 13)

	local state = makeLabel(card, "", 18, Enum.Font.Fondamento, COLORS.text)
	state.LayoutOrder = 2
	state.Size = UDim2.new(1, 0, 0, 20)
	state.TextTruncate = Enum.TextTruncate.AtEnd

	local pipsRow = Instance.new("Frame")
	pipsRow.LayoutOrder = 3
	pipsRow.Size = UDim2.new(1, 0, 0, 10)
	pipsRow.BackgroundTransparency = 1
	pipsRow.Parent = card

	local pipsLayout = Instance.new("UIListLayout")
	pipsLayout.FillDirection = Enum.FillDirection.Horizontal
	pipsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pipsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	pipsLayout.Padding = UDim.new(0, 5)
	pipsLayout.Parent = pipsRow

	local pips: { Frame } = {}
	for i = 1, 5 do
		local pip = Instance.new("Frame")
		pip.Size = UDim2.fromOffset(8, 8)
		pip.BackgroundColor3 = COLORS.alt
		pip.BorderSizePixel = 0
		pip.Visible = false
		addCorner(pip, UDim.new(1, 0))
		addStroke(pip, COLORS.border)
		pip.Parent = pipsRow
		pips[i] = pip
	end

	local aimLbl = makeLabel(card, "", 11, Enum.Font.GothamMedium, COLORS.text)
	aimLbl.LayoutOrder = 4
	aimLbl.Size = UDim2.new(1, 0, 0, 11)
	aimLbl.TextTruncate = Enum.TextTruncate.AtEnd

	local leaves = makeLabel(card, "", 11, Enum.Font.GothamMedium, COLORS.ember)
	leaves.LayoutOrder = 5
	leaves.Size = UDim2.new(1, 0, 0, 12)

	local friends = makeLabel(card, "", 11, Enum.Font.GothamMedium, COLORS.gold)
	friends.LayoutOrder = 6
	friends.Size = UDim2.new(1, 0, 0, 12)
	friends.TextTruncate = Enum.TextTruncate.AtEnd

	gui.Parent = playerGui
	wagonBillboards[wagon] = {
		gui = gui,
		title = title,
		state = state,
		pips = pips,
		aim = aimLbl,
		leaves = leaves,
		friends = friends,
	}
end

local function updateCountdowns()
	local now = workspace:GetServerTimeNow()
	for wagon, bb in wagonBillboards do
		local leavesAt = getNum(wagon, "LeavesAt", 0)
		if leavesAt > 0 then
			local secs = math.max(0, math.ceil(leavesAt - now))
			bb.leaves.Text = "Leaves in " .. secs
			bb.leaves.Visible = true
		else
			bb.leaves.Visible = false
		end
	end

	if ridePanel.Visible then
		local wagon = currentWagonModel()
		local leavesAt = if wagon then getNum(wagon, "LeavesAt", 0) else 0
		if leavesAt > 0 then
			countdownNumLbl.Text = tostring(math.max(0, math.ceil(leavesAt - now)))
			countdownBox.Visible = true
		else
			countdownBox.Visible = false
		end
	end
end

refresh = function()
	local myWagonNum = getNum(localPlayer, "Wagon", 0)
	local myWagon = currentWagonModel()

	-- Hint
	hintFrame.Visible = (myWagonNum <= 0)
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Touch then
		choiceSub.Text = "Only this many can board. The wagon takes you to your own keep."
	elseif preferred == Enum.PreferredInput.Gamepad then
		choiceSub.Text = "The wagon takes you to your own keep.  D-pad: choose   A: ready   B: get off"
	else
		choiceSub.Text = "The wagon takes you to your own keep.  Keys 1 to 5: choose   Enter: ready"
	end

	local isPhone = Screen.phone(screenGui)
	choiceSub.Visible = not isPhone -- no room for it
	choiceHeader.Size = UDim2.new(1, 0, 0, if choiceSub.Visible then 56 else 34)
	choiceLayout.Padding = UDim.new(0, if isPhone then 6 else 10)
	if choicePadding then
		local pv = if isPhone then 6 else 16
		local ph = if isPhone then 16 else 20
		choicePadding.PaddingTop = UDim.new(0, pv)
		choicePadding.PaddingBottom = UDim.new(0, pv)
		choicePadding.PaddingLeft = UDim.new(0, ph)
		choicePadding.PaddingRight = UDim.new(0, ph)
	end
	numRow.Size = UDim2.new(1, 0, 0, if isPhone then 52 else 112)
	aimRow.Size = UDim2.new(1, 0, 0, if isPhone then 48 else 62)
	aimTaskLbl.Position = UDim2.fromOffset(0, if isPhone then 52 else 66)
	aimSection.Size = UDim2.new(1, 0, 0, if isPhone then 72 else 86)
	friendsRow.Size = UDim2.new(1, 0, 0, if isPhone then 44 else 72)
	choiceActions.Size = UDim2.new(1, 0, 0, if isPhone then 52 else 74)

	-- Billboards
	for wagon, bb in wagonBillboards do
		local num = getNum(wagon, "Number", 0)
		local state = getStr(wagon, "State", "Empty")
		local size = getNum(wagon, "Size", 0)
		local count = getNum(wagon, "Count", 0)
		local hostName = getStr(wagon, "HostName", "")
		local isFriends = getBool(wagon, "FriendsOnly", false)
		local signPoint = wagon:FindFirstChild("SignPoint")

		bb.gui.Adornee = if signPoint and signPoint:IsA("BasePart") then signPoint else nil
		bb.gui.Enabled = (bb.gui.Adornee ~= nil) and (num ~= myWagonNum or myWagonNum <= 0)
		bb.title.Text = "Wagon " .. (if num > 0 then tostring(num) else wagon.Name)

		-- An empty wagon only speaks to those who come close
		bb.gui.MaxDistance = if state == "Empty" then 34 else 130
		if state == "Empty" then
			bb.state.Text = "Empty - hop on"
			bb.state.TextColor3 = COLORS.text
		elseif state == "Choosing" then
			bb.state.Text = (if hostName ~= "" then hostName else "Someone") .. " is choosing..."
			bb.state.TextColor3 = COLORS.gold
		elseif state == "Open" then
			bb.state.Text = string.format("%d / %d", count, size)
			bb.state.TextColor3 = COLORS.text
		else
			bb.state.Text = "Leaving"
			bb.state.TextColor3 = COLORS.ember
		end

		bb.pips[1].Parent.Visible = size > 0
		for i, pip in bb.pips do
			pip.Visible = i <= size
			pip.BackgroundColor3 = if i <= count then COLORS.ember else COLORS.alt
		end

		local wagonAim = getStr(wagon, "Aim", "")
		local aimInfo = findAimInfo(wagonAim)
		bb.aim.Visible = (state == "Open")
		if bb.aim.Visible then
			bb.aim.Text = aimInfo.Name
			bb.aim.TextColor3 = aimInfo.Color
		end

		bb.friends.Visible = isFriends and hostName ~= ""
		if bb.friends.Visible then
			bb.friends.Text = "Friends of " .. hostName
		end
	end

	-- Choice and ride panel state
	local myState = if myWagon then getStr(myWagon, "State", "Empty") else "Empty"
	local myHostId = if myWagon then getNum(myWagon, "HostId", 0) else 0
	local isHost = (myWagon ~= nil) and (myHostId == localPlayer.UserId)

	if not myWagon or not isHost or myState == "Leaving" then
		isChanging = false
	end

	local isChoosingNow = (myWagon ~= nil) and isHost and (myState == "Choosing")
	if isChoosingNow and not wasChoosing then
		local count = math.clamp(getNum(myWagon :: Model, "Count", 1), 1, 5)
		local defaultSize = if #Players:GetPlayers() > 1 then 2 else 1
		selectedSize = math.clamp(math.max(defaultSize, count), 1, 5)
		friendsOnly = false
		aim = defaultAim()
		aimPickedByHost = false
		aimLockUntil = 0
	end
	wasChoosing = isChoosingNow

	choiceOpen = isChoosingNow or (isChanging and myWagon ~= nil and isHost and myState ~= "Leaving")
	choicePanel.Visible = choiceOpen

	if choiceOpen and myWagon then
		local minSize = minAllowedSize()
		if selectedSize < minSize then
			selectedSize = minSize
		end
		for i, entry in sizeButtons do
			local disabled = i < minSize
			local selected = (i == selectedSize) and not disabled
			entry.btn.Size = UDim2.fromOffset(104, if isPhone then 52 else 112)
			entry.wordLabel.Visible = not isPhone
			entry.iconsRow.Visible = not isPhone
			entry.btn.BackgroundColor3 = if selected then Color3.fromRGB(46, 38, 24) else COLORS.alt
			entry.btn.BackgroundTransparency = if disabled then 0.55 else 0
			entry.stroke.Color = if selected then COLORS.gold else COLORS.border
			entry.stroke.Transparency = if disabled then 0.6 else 0
			entry.numLabel.TextColor3 = if disabled then COLORS.dim elseif selected then COLORS.gold else COLORS.text
			entry.wordLabel.TextColor3 = if selected then COLORS.gold else COLORS.dim
			local iconColor = if disabled then COLORS.border elseif selected then COLORS.gold else COLORS.dim
			for _, part in entry.parts do
				part.BackgroundColor3 = iconColor
				part.BackgroundTransparency = if disabled then 0.5 else 0
			end
		end

		local owned = parseShards(getStr(localPlayer, "Shards", ""))
		local allFive = hasAllShards(owned)
		local aimSize = if isPhone then 48 else 62
		for _, entry in aimButtons do
			local locked = (entry.id == "King") and not allFive
			local selected = (entry.id == aim) and not locked
			entry.btn.Size = UDim2.fromOffset(aimSize, aimSize)
			entry.btn.BackgroundColor3 = if selected then Color3.fromRGB(46, 38, 24) else COLORS.alt
			entry.btn.BackgroundTransparency = if locked then 0.55 else 0
			entry.stroke.Color = if selected then COLORS.gold else COLORS.border
			entry.stroke.Transparency = if locked then 0.6 else 0

			if entry.endlessLbl then
				entry.endlessLbl.TextColor3 = if selected then COLORS.gold else COLORS.text
			elseif entry.crownParts and entry.lockFrames then
				local crownColor = if locked then COLORS.dim else (CrownLook.Colors["King"] or COLORS.gold)
				for _, part in entry.crownParts do
					part.BackgroundColor3 = crownColor
					part.BackgroundTransparency = if locked then 0.45 else 0
				end
				for _, f in entry.lockFrames do
					f.Visible = locked
				end
			elseif entry.gem and entry.gemStroke and entry.check then
				local isOwned = owned[entry.id] == true
				entry.gem.BackgroundTransparency = if isOwned then 0 else 0.5
				entry.gemStroke.Transparency = if isOwned then 1 else 0
				entry.check.Visible = isOwned
			end
		end

		if os.clock() < aimLockUntil then
			aimTaskLbl.Text = "Find all five shards first"
		else
			aimTaskLbl.Text = findAimInfo(aim).Task
		end

		friendsRow.Visible = selectedSize > 1
		switchTrack.BackgroundColor3 = if friendsOnly then COLORS.ember else COLORS.panel
		switchStroke.Color = if friendsOnly then COLORS.gold else COLORS.border
		switchKnob.Position = if friendsOnly then UDim2.new(0, 28, 0.5, 0) else UDim2.new(0, 4, 0.5, 0)
		switchKnob.BackgroundColor3 = if friendsOnly then COLORS.panel else COLORS.dim

		confirmBtn.Text = if selectedSize == 1 then "Ride alone" else "Open the wagon"
	end

	-- Ride panel
	local showRide = (myWagon ~= nil) and not choiceOpen
	ridePanel.Visible = showRide
	if showRide and myWagon then
		local size = getNum(myWagon, "Size", 0)
		local count = getNum(myWagon, "Count", 0)
		rideWagonLbl.Text = "Wagon " .. myWagonNum
		rideCountLbl.Text = if size > 0 then string.format("%d / %d", count, size) else tostring(count)

		local wagonAim = getStr(myWagon, "Aim", "")
		local aimInfo = findAimInfo(wagonAim)
		rideAimRow.Visible = (myState ~= "Choosing" and myState ~= "Empty")
		rideAimGem.BackgroundColor3 = aimInfo.Color
		rideAimLbl.Text = aimInfo.Task

		local seated: { Player } = {}
		for _, plr in Players:GetPlayers() do
			if getNum(plr, "Wagon", 0) == myWagonNum then
				table.insert(seated, plr)
			end
		end
		table.sort(seated, function(a, b)
			if a.UserId == myHostId and b.UserId ~= myHostId then
				return true
			elseif b.UserId == myHostId and a.UserId ~= myHostId then
				return false
			end
			return a.UserId < b.UserId
		end)

		local visibleSlots = math.clamp(math.max(size, #seated), 0, 5)
		for i, slot in rideSlots do
			slot.frame.Visible = i <= visibleSlots
			local occupant = seated[i]
			if occupant then
				slot.avatar.Visible = true
				slot.dot.Visible = false
				slot.frame.BackgroundColor3 = COLORS.alt
				slot.stroke.Color = if occupant.UserId == myHostId then COLORS.gold else COLORS.border
				slot.stroke.Transparency = 0
				assignHeadshot(occupant.UserId, slot.avatar)
			else
				slot.avatar:SetAttribute("TargetUserId", nil)
				slot.avatar.Visible = false
				slot.dot.Visible = true
				slot.frame.BackgroundColor3 = COLORS.panel
				slot.stroke.Color = COLORS.dim
				slot.stroke.Transparency = 0.55
			end
		end

		local leaving = (myState == "Leaving")
		rideBtns.Visible = not leaving
		holdOnLabel.Visible = leaving
		goNowBtn.Visible = isHost
		changeBtn.Visible = isHost
	end

	setLeavingFade(myWagon ~= nil and myState == "Leaving")
	updateCountdowns()
end

local function bindWagon(child: Instance)
	if not child:IsA("Model") or wagonModels[child] then
		return
	end
	wagonModels[child] = true
	createBillboard(child)
	child.AttributeChanged:Connect(refresh)
	child.ChildAdded:Connect(function(sub)
		if sub.Name == "SignPoint" then
			refresh()
		end
	end)
end

for _, child in wagonsFolder:GetChildren() do
	bindWagon(child)
end
wagonsFolder.ChildAdded:Connect(function(child)
	bindWagon(child)
	refresh()
end)

local function bindPlayer(plr: Player)
	if playerConns[plr] then
		return
	end
	playerConns[plr] = plr:GetAttributeChangedSignal("Wagon"):Connect(refresh)
end

for _, plr in Players:GetPlayers() do
	bindPlayer(plr)
end
Players.PlayerAdded:Connect(function(plr)
	bindPlayer(plr)
	refresh()
end)
Players.PlayerRemoving:Connect(function(plr)
	if playerConns[plr] then
		playerConns[plr]:Disconnect()
		playerConns[plr] = nil
	end
	thumbnailCache[plr.UserId] = nil
	refresh()
end)

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not choiceOpen then
		return
	end
	local code = input.KeyCode
	local minSize = minAllowedSize()
	local keyNum: { [Enum.KeyCode]: number } = {
		[Enum.KeyCode.One] = 1,
		[Enum.KeyCode.Two] = 2,
		[Enum.KeyCode.Three] = 3,
		[Enum.KeyCode.Four] = 4,
		[Enum.KeyCode.Five] = 5,
		[Enum.KeyCode.KeypadOne] = 1,
		[Enum.KeyCode.KeypadTwo] = 2,
		[Enum.KeyCode.KeypadThree] = 3,
		[Enum.KeyCode.KeypadFour] = 4,
		[Enum.KeyCode.KeypadFive] = 5,
	}

	local picked = keyNum[code]
	if picked then
		if picked >= minSize then
			selectedSize = picked
			refresh()
		end
	elseif code == Enum.KeyCode.DPadLeft then
		selectedSize = math.max(minSize, selectedSize - 1)
		refresh()
	elseif code == Enum.KeyCode.DPadUp or code == Enum.KeyCode.Q then
		stepAim(-1)
	elseif code == Enum.KeyCode.DPadDown or code == Enum.KeyCode.E then
		stepAim(1)
	elseif code == Enum.KeyCode.DPadRight then
		selectedSize = math.min(5, selectedSize + 1)
		refresh()
	elseif code == Enum.KeyCode.Return or code == Enum.KeyCode.KeypadEnter or code == Enum.KeyCode.ButtonA then
		confirmChoice()
	elseif code == Enum.KeyCode.ButtonB then
		actionRemote:FireServer("Leave")
	end
end)

noticeRemote.OnClientEvent:Connect(function(text: string, kind: string)
	if typeof(text) == "string" and text ~= "" then
		showNotice(text, if typeof(kind) == "string" then kind else "info")
	end
end)

refresh()

task.spawn(function()
	while true do
		task.wait(0.2)
		updateCountdowns()
	end
end)
