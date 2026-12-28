-- The throne in the lobby: the shards of the crown that are yours. Made by Antigravity.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

if not require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local CrownLook = require(ReplicatedStorage:WaitForChild("CrownLook"))

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local lobby = workspace:WaitForChild("Lobby")
local throne = lobby:WaitForChild("Throne")
local crownPoint = throne:FindFirstChild("CrownPoint", true)
if not crownPoint then
	local deadline = os.clock() + 10
	while not crownPoint and os.clock() < deadline do
		task.wait(0.1)
		crownPoint = throne:FindFirstChild("CrownPoint", true)
	end
end

local CROWN_SCALE = 0.95
local PROXIMITY_STUDS = 14
local GOLD_CROWN = Color3.fromRGB(255, 214, 120)
local GHOST_COLOR = Color3.fromRGB(130, 145, 165)

local COLORS = {
	panel = Color3.fromRGB(16, 14, 18),
	border = Color3.fromRGB(92, 74, 50),
	gold = Color3.fromRGB(245, 204, 92),
	text = Color3.fromRGB(232, 220, 196),
	dim = Color3.fromRGB(148, 138, 122),
}

local function parseShards(str)
	local owned = {}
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

local function getCrowns(player)
	local val = player:GetAttribute("Crowns")
	return if type(val) == "number" then val else 0
end

local function addCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or UDim.new(0, 8)
	c.Parent = parent
	return c
end

local function addStroke(parent, color)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function makeLabel(parent, text, size, font, color)
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Font = font
	lbl.TextSize = size
	lbl.TextColor3 = color
	lbl.Text = text
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = parent
	return lbl
end

local function setStaticDisplay(model)
	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			desc.CanCollide = false
			desc.CanQuery = false
			desc.CanTouch = false
		end
	end
end

-- Build the throne's personal crown and optional winner halo
local displayModel = nil
local haloModel = nil
local builtShards = nil
local builtCrowns = nil

local function buildHalo(origin)
	local model = Instance.new("Model")
	model.Name = "ThroneCrownHalo"

	local pivot = Instance.new("Part")
	pivot.Anchored = true
	pivot.CanCollide = false
	pivot.CanQuery = false
	pivot.CanTouch = false
	pivot.Transparency = 1
	pivot.Size = Vector3.new(0.2, 0.2, 0.2)
	pivot.CFrame = origin
	pivot.Parent = model
	model.PrimaryPart = pivot

	local segments = 16
	local radius = 1.4
	local segLen = (2 * math.pi * radius) / segments + 0.04
	for i = 1, segments do
		local angle = ((i - 1) / segments) * math.pi * 2
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Material = Enum.Material.Neon
		part.Color = GOLD_CROWN
		part.Size = Vector3.new(segLen, 0.06, 0.06)
		part.CFrame = origin * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, radius)
		part.Parent = model
	end

	local light = Instance.new("PointLight")
	light.Color = GOLD_CROWN
	light.Range = 7
	light.Brightness = 0.9
	light.Parent = pivot

	model.Parent = throne
	return model
end

local function rebuildThroneDisplay()
	if not crownPoint or not crownPoint:IsA("Attachment") then
		return
	end
	local shardsRaw = localPlayer:GetAttribute("Shards") or ""
	local crowns = getCrowns(localPlayer)
	if shardsRaw == builtShards and crowns == builtCrowns then
		return
	end
	builtShards = shardsRaw
	builtCrowns = crowns

	if displayModel then
		displayModel:Destroy()
		displayModel = nil
	end
	if haloModel then
		haloModel:Destroy()
		haloModel = nil
	end

	local origin = crownPoint.WorldCFrame
	local owned = parseShards(shardsRaw)

	local container = Instance.new("Model")
	container.Name = "ThroneCrownDisplay"

	local pivot = Instance.new("Part")
	pivot.Anchored = true
	pivot.CanCollide = false
	pivot.CanQuery = false
	pivot.CanTouch = false
	pivot.Transparency = 1
	pivot.Size = Vector3.new(0.2, 0.2, 0.2)
	pivot.CFrame = origin
	pivot.Parent = container
	container.PrimaryPart = pivot

	local ring = CrownLook.ring(CROWN_SCALE)
	setStaticDisplay(ring)
	ring:PivotTo(origin)
	ring.Parent = container

	for id, offset in CrownLook.places(CROWN_SCALE) do
		local shard = CrownLook.shard(id, CROWN_SCALE)
		if not owned[id] then
			for _, desc in shard:GetDescendants() do
				if desc:IsA("BasePart") then
					desc.Transparency = 0.85
					desc.Color = GHOST_COLOR
					desc.Material = Enum.Material.SmoothPlastic
				elseif desc:IsA("Light") then
					desc.Enabled = false
				end
			end
		end
		setStaticDisplay(shard)
		shard:PivotTo(origin * offset)
		shard.Parent = container
	end

	container.Parent = throne
	displayModel = container

	if crowns >= 1 then
		haloModel = buildHalo(origin * CFrame.new(0, -1.1, 0))
	end
end

rebuildThroneDisplay()

RunService.RenderStepped:Connect(function()
	if not crownPoint or not crownPoint:IsA("Attachment") then
		return
	end
	local t = os.clock()
	local origin = crownPoint.WorldCFrame
	local bob = math.sin(t * 1.4) * 0.14
	local sway = math.sin(t * 0.85) * math.rad(8)
	if displayModel then
		displayModel:PivotTo(origin * CFrame.new(0, bob, 0) * CFrame.Angles(0, sway, 0))
	end
	if haloModel then
		haloModel:PivotTo(origin * CFrame.new(0, -1.1 + bob * 0.3, 0) * CFrame.Angles(0, t * 0.9, 0))
	end
end)

-- Proximity UI panel on the right side
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ThroneViewGui"
screenGui.DisplayOrder = 3
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local uiScale = Instance.new("UIScale")
uiScale.Parent = screenGui

local SHOWN_POS = UDim2.new(1, -16, 0.5, 0)
local HIDDEN_POS = UDim2.new(1, 320, 0.5, 0)

local panel = Instance.new("Frame")
panel.Name = "ThronePanel"
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = HIDDEN_POS
panel.Size = UDim2.fromOffset(300, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = COLORS.panel
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Visible = false
addCorner(panel, UDim.new(0, 8))
addStroke(panel, COLORS.border)
panel.Parent = screenGui

local panelPadding = Instance.new("UIPadding")
panelPadding.PaddingTop = UDim.new(0, 12)
panelPadding.PaddingBottom = UDim.new(0, 12)
panelPadding.PaddingLeft = UDim.new(0, 14)
panelPadding.PaddingRight = UDim.new(0, 14)
panelPadding.Parent = panel

local panelLayout = Instance.new("UIListLayout")
panelLayout.SortOrder = Enum.SortOrder.LayoutOrder
panelLayout.Padding = UDim.new(0, 6)
panelLayout.Parent = panel

local titleLbl = makeLabel(panel, "The broken crown", 24, Enum.Font.Fondamento, COLORS.text)
titleLbl.LayoutOrder = 1
titleLbl.Size = UDim2.new(1, 0, 0, 28)

local crownsLbl = makeLabel(panel, "", 14, Enum.Font.GothamMedium, COLORS.gold)
crownsLbl.LayoutOrder = 2
crownsLbl.Size = UDim2.new(1, 0, 0, 18)
crownsLbl.Visible = false

local shardRows = {}
for idx, item in Config.Crown.List do
	if item.Id ~= "King" then
		local row = Instance.new("Frame")
		row.LayoutOrder = 2 + idx
		row.Size = UDim2.new(1, 0, 0, 44)
		row.BackgroundTransparency = 1
		row.Parent = panel

		local gem = Instance.new("Frame")
		gem.AnchorPoint = Vector2.new(0, 0.5)
		gem.Position = UDim2.new(0, 4, 0.5, 0)
		gem.Size = UDim2.fromOffset(14, 14)
		gem.Rotation = 45
		gem.BackgroundColor3 = CrownLook.Colors[item.Id] or COLORS.gold
		gem.BorderSizePixel = 0
		local gemStroke = addStroke(gem, CrownLook.Colors[item.Id] or COLORS.gold)
		gem.Parent = row

		local nameLbl = makeLabel(row, item.Name, 15, Enum.Font.GothamMedium, COLORS.text)
		nameLbl.Position = UDim2.fromOffset(28, 0)
		nameLbl.Size = UDim2.new(1, -28, 0, 20)
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd

		local subLbl = makeLabel(row, item.Task, 13, Enum.Font.GothamMedium, COLORS.dim)
		subLbl.Position = UDim2.fromOffset(28, 20)
		subLbl.Size = UDim2.new(1, -28, 0, 18)
		subLbl.TextTruncate = Enum.TextTruncate.AtEnd

		table.insert(shardRows, {
			id = item.Id,
			task = item.Task,
			row = row,
			gem = gem,
			gemStroke = gemStroke,
			subLbl = subLbl,
		})
	end
end

local footerLbl = makeLabel(panel, "Bring all five to face the King", 13, Enum.Font.GothamMedium, COLORS.text)
footerLbl.LayoutOrder = 20
footerLbl.Size = UDim2.new(1, 0, 0, 20)
footerLbl.TextTruncate = Enum.TextTruncate.AtEnd

local function applyResponsiveLayout()
	local cam = workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local isPhone = UserInputService.TouchEnabled and math.min(vp.X, vp.Y) < 600
	if isPhone then
		uiScale.Scale = math.clamp(vp.Y / 400, 0.7, 1.15)
	else
		uiScale.Scale = math.max(0.5, vp.Y / 620)
	end

	panelPadding.PaddingTop = UDim.new(0, if isPhone then 8 else 12)
	panelPadding.PaddingBottom = UDim.new(0, if isPhone then 8 else 12)
	panelLayout.Padding = UDim.new(0, if isPhone then 4 else 6)

	titleLbl.TextSize = if isPhone then 20 else 24
	titleLbl.Size = UDim2.new(1, 0, 0, if isPhone then 20 else 28)
	crownsLbl.Size = UDim2.new(1, 0, 0, if isPhone then 16 else 18)
	footerLbl.Size = UDim2.new(1, 0, 0, if isPhone then 18 else 20)

	-- On a phone only the names, between the hint at the top and the jump button
	panel.Size = UDim2.fromOffset(if isPhone then 212 else 300, 0)
	local rowH = if isPhone then 20 else 44
	for _, entry in shardRows do
		entry.subLbl.Visible = not isPhone
		entry.row.Size = UDim2.new(1, 0, 0, rowH)
	end
end

local function refreshPanelText()
	local owned = parseShards(localPlayer:GetAttribute("Shards"))
	local crowns = getCrowns(localPlayer)
	if crowns >= 1 then
		crownsLbl.Text = "Crowns won: " .. crowns
		crownsLbl.Visible = true
	else
		crownsLbl.Visible = false
	end

	local ownedCount = 0
	for _, entry in shardRows do
		if owned[entry.id] then
			ownedCount += 1
			entry.gem.BackgroundTransparency = 0
			entry.gemStroke.Transparency = 1
			entry.subLbl.Text = "Yours"
			entry.subLbl.TextColor3 = COLORS.gold
		else
			entry.gem.BackgroundTransparency = 0.5
			entry.gemStroke.Transparency = 0
			entry.subLbl.Text = entry.task
			entry.subLbl.TextColor3 = COLORS.dim
		end
	end

	if ownedCount >= #shardRows then
		footerLbl.Text = "The King's Gate waits for you"
		footerLbl.TextColor3 = COLORS.gold
	else
		footerLbl.Text = "Bring all five to face the King"
		footerLbl.TextColor3 = COLORS.text
	end
end

applyResponsiveLayout()
refreshPanelText()

local camConn = nil
local function bindCamera()
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	local cam = workspace.CurrentCamera
	if cam then
		camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(applyResponsiveLayout)
	end
	applyResponsiveLayout()
end

bindCamera()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)

local panelShown = false
local slideTween = nil

local function setPanelShown(show)
	if show == panelShown then
		return
	end
	panelShown = show
	if slideTween then
		slideTween:Cancel()
	end
	if show then
		refreshPanelText()
		applyResponsiveLayout()
		panel.Visible = true
		slideTween = TweenService:Create(panel, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = SHOWN_POS,
		})
		slideTween:Play()
	else
		slideTween = TweenService:Create(panel, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = HIDDEN_POS,
		})
		slideTween.Completed:Connect(function()
			if not panelShown then
				panel.Visible = false
			end
		end)
		slideTween:Play()
	end
end

local function checkProximity()
	local wagon = localPlayer:GetAttribute("Wagon")
	if type(wagon) == "number" and wagon > 0 then
		setPanelShown(false)
		return
	end
	if not crownPoint or not crownPoint:IsA("Attachment") then
		setPanelShown(false)
		return
	end
	local char = localPlayer.Character
	local root = if char then (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart) else nil
	if not root or not root:IsA("BasePart") then
		setPanelShown(false)
		return
	end
	local dist = ((root.Position - crownPoint.WorldPosition) * Vector3.new(1, 0, 1)).Magnitude
	setPanelShown(dist <= PROXIMITY_STUDS)
end

localPlayer:GetAttributeChangedSignal("Shards"):Connect(function()
	rebuildThroneDisplay()
	refreshPanelText()
end)

localPlayer:GetAttributeChangedSignal("Crowns"):Connect(function()
	rebuildThroneDisplay()
	refreshPanelText()
end)

localPlayer:GetAttributeChangedSignal("Wagon"):Connect(checkProximity)

task.spawn(function()
	while true do
		checkProximity()
		task.wait(0.25)
	end
end)

-- Client-side gold crown worn above the head of players who have won
local playerCrowns = {}

local function removeWornCrown(player)
	local old = playerCrowns[player]
	if old then
		playerCrowns[player] = nil
		old:Destroy()
	end
end

local function attachWornCrown(player, character)
	removeWornCrown(player)
	if not character or getCrowns(player) < 1 then
		return
	end
	local head = character:WaitForChild("Head", 10)
	if not head or not head:IsA("BasePart") or not character.Parent or getCrowns(player) < 1 then
		return
	end

	local crown = CrownLook.crown(0.34)
	crown.Name = "LobbyWinnerCrown"
	crown:PivotTo(head.CFrame * CFrame.new(0, head.Size.Y * 0.5 + 0.35, 0))

	local keptLight = false
	local parts = {}
	for _, desc in crown:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.Color = GOLD_CROWN
			desc.CanCollide = false
			desc.CanQuery = false
			desc.CanTouch = false
			desc.Massless = true
			table.insert(parts, desc)
		elseif desc:IsA("Light") then
			if not keptLight then
				keptLight = true
				desc.Enabled = true
				desc.Range = 7
			else
				desc.Enabled = false
			end
		end
	end

	for _, part in parts do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = part
		weld.Parent = part
	end

	crown.Parent = character
	for _, part in parts do
		part.Anchored = false
	end
	playerCrowns[player] = crown
end

local function watchPlayer(player)
	local function onCharacter(character)
		task.spawn(attachWornCrown, player, character)
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function()
		removeWornCrown(player)
	end)
	player:GetAttributeChangedSignal("Crowns"):Connect(function()
		if getCrowns(player) >= 1 then
			if player.Character then
				task.spawn(attachWornCrown, player, player.Character)
			end
		else
			removeWornCrown(player)
		end
	end)
	if player.Character then
		onCharacter(player.Character)
	end
end

for _, player in Players:GetPlayers() do
	watchPlayer(player)
end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(removeWornCrown)
