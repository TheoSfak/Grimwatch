# Task for Antigravity: choosing the shard on the wagon, and the throne in the lobby

Use no tools and run no commands. Everything you need is in this message. Reply with: (A) edits for the existing file LobbyUi.client.luau as a list of numbered pairs, each with a ```luau block "FIND" (an exact, unique piece of the file below, as short as possible) and a ```luau block "REPLACE"; then (B) one ```luau block with the complete new file `ThroneView.client.luau`. No other text.

The game: Grimwatch, a medieval co-op survival game on Roblox for 1 to 5 players, phone first, low-poly, dark but never gory. New: the crown of the Hollow King broke into five shards. Every ride looks for ONE shard (about 8 to 12 nights). Shards stay with a player for good. With all five a player can open the King's Gate, beat him in his hall and win. Then the crown breaks again and he comes back harder.
Rules for the code: tabs, short comments, no type annotations unless the file already has them, no deprecated APIs, no images, no meshes other than the ones named here, no third-party assets, no emojis on the screen.

The six aims (`Config.Crown.List` in ReplicatedStorage.Config, each with Id, Name, Task):
Child "Shard of Mercy" - "Bring lost Wren home"; Raid "Shard of War" - "Strike down the raid's captain"; Forge "Shard of Embers" - "Light the old forge and hold it"; Bell "Shard of Silence" - "Beat the Bellwarden"; Blood "Shard of the Moon" - "Call the Blood Moon and live"; King "The Hollow Crown" - "Take the crown from the King". `Config.Crown.Endless` has Name "Endless watch" and Task "Hold out for as many nights as you can" (its id is the empty string).

Shared module `ReplicatedStorage.CrownLook` (works on server and client, written in another task):
- `CrownLook.Colors[id]` Color3: Child 255,226,150; Raid 235,84,70; Forge 255,150,60; Bell 90,200,170; Blood 190,120,255; King 120,235,245.
- `CrownLook.shard(id, scale)` returns a Model of a jagged glowing splinter, about 2 tall at scale 1, centred on its PrimaryPart, anchored, no collisions, no queries.
- `CrownLook.places(scale)` returns { [id] = CFrame } for the five shards: where each stands relative to the middle of the whole crown.
- `CrownLook.ring(scale)` returns a Model: the broken dark iron band of the crown, PrimaryPart in its middle.
Texts are in English in the code; another script translates every TextLabel and TextButton by its Text, so set whole sentences.

Player attributes (all players, visible to everyone, can be nil at first): `Shards` string: ids of the shards of the crown they are collecting now, with commas; `Crowns` number: how many crowns they have won.
Wagon attribute `Aim` string: the id the host picked, "" = endless.

## A. LobbyUi: the host picks what the ride looks for
In the choice panel between the size buttons (LayoutOrder 2) and "Friends only" (3): a row with seven square buttons, the five shards, the crown (King) and the endless watch, in the order of Config.Crown.List, endless last. Each 62 high, equally wide, same style as the size buttons (COLORS, addCorner, addStroke, addGradient, attachButtonTween). In each a gem made of Frames: a 22 x 22 square turned 45 degrees in CrownLook.Colors[id]; owned shards (in the local player's Shards) filled and with a small check mark "✓" in the corner, missing ones only outlined and half transparent inside; the King: a small crown of three triangles or bars, locked (dim, a small padlock made of two Frames) until all five shards are owned, pressing it then changes nothing; endless: the sign "∞" (Fondamento 28). The picked one has the gold stroke and the lighter background like a picked size button. Under the buttons one line, 20 high, GothamMedium 15: the Task of the picked aim in COLORS.text (for the locked King, when pressed: "Find all five shards first" for 2.5 s). A small caption above the row is not needed; change the title of the panel from "How many ride with you?" to "Who rides, and for what?".
State: `local aim = ""`. When the panel opens for choosing (where selectedSize is set to its default) aim becomes the first missing shard in the order of the list, or "King" when all five are owned; when the host presses Change it becomes the wagon's Aim. `actionRemote:FireServer("Open", selectedSize, sendFriends, aim)`. When Shards arrives late and the host has not pressed any of these buttons yet, pick the default again. Gamepad: DPadUp / DPadDown step through the aims that can be picked. Keyboard: Q and E do the same.
Everybody on the wagon sees the aim: in the ride panel, under the row with the avatars and above the buttons, one line 20 high with a small gem and the Task (ride panel grows by itself). On the wagon's billboard, under the pips, a line 11 high with the Name of the aim in its colour, only while State is "Open".
Size: on a phone (`Screen.phone(screenGui)`) the panel has only 745 x 330 of its own units. There, with all rows visible (also Friends only), it must fit: make the size buttons lower (hide the little people and the words, 52 high), the shard buttons 48 high, the friends row 44, the action buttons 52, paddings 6. Do it inside `refresh` so that turning the phone works. On a computer nothing gets smaller. Touch targets stay at least 44 of the panel's units high.

The file (the parts that matter):
```luau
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

local choiceTitle = makeLabel(choiceHeader, "How many ride with you?", 30, Enum.Font.Fondamento, COLORS.text)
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

local sizeButtons: { { btn: TextButton, stroke: UIStroke, numLabel: TextLabel, wordLabel: TextLabel, parts: { Frame } } } = {}
local refresh: () -> ()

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
	actionRemote:FireServer("Open", selectedSize, sendFriends)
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
		parts = parts,
	}
end

local friendsRow = Instance.new("TextButton")
friendsRow.Name = "FriendsOnlyRow"
friendsRow.LayoutOrder = 3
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
choiceActions.LayoutOrder = 4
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

local rideInfo = Instance.new("Frame")
rideInfo.Size = UDim2.new(0, 114, 1, 0)
-- ... slots, countdown, buttons of the ride panel: rideBottom has LayoutOrder 2 ...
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

	local leaves = makeLabel(card, "", 11, Enum.Font.GothamMedium, COLORS.ember)
	leaves.LayoutOrder = 4
	leaves.Size = UDim2.new(1, 0, 0, 12)

	local friends = makeLabel(card, "", 11, Enum.Font.GothamMedium, COLORS.gold)
	friends.LayoutOrder = 5
	friends.Size = UDim2.new(1, 0, 0, 12)
	friends.TextTruncate = Enum.TextTruncate.AtEnd

	gui.Parent = playerGui
	wagonBillboards[wagon] = {
		gui = gui,
		title = title,
		state = state,
		pips = pips,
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
	hintFrame.Visible = (myWagonNum <= 0)
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Touch then
		choiceSub.Text = "Only this many can board. The wagon takes you to your own keep."
	elseif preferred == Enum.PreferredInput.Gamepad then
		choiceSub.Text = "The wagon takes you to your own keep.  D-pad: choose   A: ready   B: get off"
	else
		choiceSub.Text = "The wagon takes you to your own keep.  Keys 1 to 5: choose   Enter: ready"
	end

	choiceSub.Visible = not Screen.phone(screenGui) -- no room for it
	choiceHeader.Size = UDim2.new(1, 0, 0, if choiceSub.Visible then 56 else 34)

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
```
`changeBtn.Activated` sets `selectedSize`, `friendsOnly = getBool(wagon, "FriendsOnly", false)`, `isChanging = true`, `refresh()`. The keyboard handler contains `elseif code == Enum.KeyCode.DPadRight then`. Helpers: getNum, getBool, getStr(instance, name, default). Config is not required yet in the file; `Screen` is.

## B. ThroneView.client.luau (LocalScript, only in the lobby: `if not require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end`)
`workspace.Lobby.Throne` (WaitForChild) is a Model with an Attachment named "CrownPoint" somewhere inside: the middle of the crown, facing the front.
- Every player sees their OWN shards there: `CrownLook.ring(1.3)` and, in `CrownLook.places(1.3)`, a `CrownLook.shard` for every owned id; for missing ones a faint ghost of the same shard (Transparency 0.85, grey-blue, no light). It floats up and down slowly and turns a few degrees left and right. When Crowns is 1 or more, a thin golden ring of light turns under it. Rebuild only when Shards or Crowns change.
- Near it (within 16 studs of CrownPoint, checked 4 times a second) a panel slides in at the right side of the screen, 300 wide (dark 16,14,18 at 0.08, border 92,74,50, corner 8, ScreenGui DisplayOrder 3, UIScale the same way as the lobby: height / 620, on phones `math.clamp(height / 345, 0.7, 1.15)`): title "The broken crown" (Fondamento 24), then five lines: gem, Name of the shard (15), Task under it (13, dim) or "Yours" in gold; then a last line: with less than five "Bring all five to face the King", with five "The King's Gate waits for you". When Crowns is 1 or more, a line under the title: "Crowns won: N" (set as "Crowns won: " .. number). It must fit into 330 units of height on phones: then lines 40 high, title 20. Hidden while the player's attribute `Wagon` is more than 0.
- Whoever has won (attribute Crowns >= 1), any player in the lobby, wears the crown: `CrownLook.crown(0.34)` in gold (255,214,120, the lights off except one with Range 7) welded over the head (HRP is not enough: weld to Head, 0.35 above its top, Massless, not anchored, no collisions), added when the character arrives, again after a respawn, removed with it. Only on this client.
