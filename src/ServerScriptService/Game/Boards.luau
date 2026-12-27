-- The three boards in the lobby: most nights, most gold bars, most enemies beaten. The best player of
-- each stands next to it. LobbyView.client.luau adds the line with your own number.

local Players = game:GetService("Players")
local UserService = game:GetService("UserService")

local Records = require(script.Parent.Records)

local Boards = {}

local EVERY = 90 -- seconds between two looks at the numbers
local ROWS = 8
local WOOD, DARK = Color3.fromRGB(112, 92, 74), Color3.fromRGB(70, 58, 50)
local INK = Color3.fromRGB(44, 28, 20)
local PAPER = Color3.fromRGB(150, 128, 94) -- the evening light makes it paler
local M = Enum.Material

local INFO = {
	Nights = { Title = "Most Nights", Unit = "nights", Color = Color3.fromRGB(70, 92, 150), Empty = "Who will last the longest?" },
	Gold = { Title = "Most Gold", Unit = "bars", Color = Color3.fromRGB(206, 150, 40), Empty = "Who will cast the first gold bar?" },
	Kills = { Title = "Most Kills", Unit = "kills", Color = Color3.fromRGB(160, 48, 44), Empty = "Who will fight the hardest?" },
}
local MEDALS = { Color3.fromRGB(236, 184, 62), Color3.fromRGB(176, 182, 194), Color3.fromRGB(196, 124, 72) }

local boards = {} -- kind -> { Rows, Stand, Shown }
local names = {}

local function part(parent, name, size, cframe, color, material, solid)
	local made = Instance.new("Part")
	made.Name = name
	made.Size = size
	made.CFrame = cframe
	made.Color = color
	made.Material = material
	made.Anchored = true
	made.CanCollide = solid == true
	made.CanTouch = false
	made.Parent = parent
	return made
end

local function text(parent, size, color, font, align)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = align
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = ""
	label.Parent = parent
	return label
end

-- at: on the ground, looking to where people stand
local function buildOne(parent, kind, at)
	local info = INFO[kind]
	local model = Instance.new("Model")
	model.Name = "Board" .. kind
	for _, x in { -5, 5 } do
		part(model, "Post", Vector3.new(0.7, 12.4, 0.7), at * CFrame.new(x, 6.2, 0), DARK, M.Wood, true)
		part(model, "Foot", Vector3.new(1.3, 0.8, 1.6), at * CFrame.new(x, 0.4, 0), Color3.fromRGB(110, 106, 104), M.Cobblestone, true)
	end
	part(model, "Back", Vector3.new(10.2, 8.8, 0.4), at * CFrame.new(0, 6.6, 0), WOOD, M.WoodPlanks, true)
	for _, side in { -1, 1 } do
		part(model, "Roof", Vector3.new(6.6, 0.4, 2.6), at * CFrame.new(side * 3, 12.4, 0) * CFrame.Angles(0, 0, side * -0.32), DARK, M.WoodPlanks)
	end
	part(model, "Banner", Vector3.new(10.2, 1.5, 0.2), at * CFrame.new(0, 10.6, -0.3), info.Color, M.Fabric)
	local paper = part(model, "Paper", Vector3.new(9.4, 9.2, 0.1), at * CFrame.new(0, 6.65, -0.44), PAPER, M.SmoothPlastic)
	paper.Transparency = 1
	local sheet = part(model, "Sheet", Vector3.new(9.4, 7.5, 0.1), at * CFrame.new(0, 5.95, -0.26), PAPER, M.SmoothPlastic)
	sheet.CastShadow = false

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Face"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.2
	gui.MaxDistance = 110
	gui.Parent = paper -- 470 x 460
	local title = text(gui, 58, Color3.fromRGB(250, 240, 214), Enum.Font.Fondamento, Enum.TextXAlignment.Center)
	title.Size = UDim2.fromOffset(470, 74)
	title.Text = info.Title
	local rows = {}
	for i = 1, ROWS do
		local row = Instance.new("Frame")
		row.Position = UDim2.fromOffset(14, 84 + (i - 1) * 39)
		row.Size = UDim2.fromOffset(442, 36)
		row.BackgroundColor3 = INK
		row.BackgroundTransparency = i % 2 == 1 and 0.92 or 1
		row.BorderSizePixel = 0
		row.Parent = gui
		local place = text(row, 26, MEDALS[i] or INK, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
		place.Size = UDim2.fromOffset(40, 36)
		place.Text = tostring(i)
		if MEDALS[i] then
			place.TextColor3 = Color3.new(1, 1, 1)
			place.BackgroundTransparency = 0
			place.BackgroundColor3 = MEDALS[i]
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = place
			place.Position = UDim2.fromOffset(3, 1)
			place.Size = UDim2.fromOffset(34, 34)
		end
		local face = Instance.new("ImageLabel")
		face.Position = UDim2.fromOffset(46, 2)
		face.Size = UDim2.fromOffset(32, 32)
		face.BackgroundTransparency = 1
		face.Parent = row
		local name = text(row, 25, INK, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		name.Position = UDim2.fromOffset(88, 0)
		name.Size = UDim2.fromOffset(240, 36)
		local amount = text(row, 27, INK, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
		amount.Position = UDim2.fromOffset(330, 0)
		amount.Size = UDim2.fromOffset(104, 36)
		row.Visible = false
		rows[i] = { Row = row, Face = face, Name = name, Amount = amount }
	end
	local nobody = text(gui, 40, INK, Enum.Font.Fondamento, Enum.TextXAlignment.Center)
	nobody.Name = "Nobody"
	nobody.Position = UDim2.fromOffset(20, 190)
	nobody.Size = UDim2.fromOffset(430, 110)
	nobody.TextWrapped = true
	nobody.Text = info.Empty
	local mine = text(gui, 30, INK, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
	mine.Name = "Mine"
	mine.Position = UDim2.fromOffset(14, 404)
	mine.Size = UDim2.fromOffset(442, 40)
	mine:SetAttribute("Kind", kind)
	mine:SetAttribute("Unit", info.Unit)

	-- Where the best one stands
	local stand = at * CFrame.new(8, 0, -1.4)
	local stone = part(model, "Stand", Vector3.new(1.4, 4, 4), stand * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(122, 118, 116), M.Cobblestone, true)
	stone.Shape = Enum.PartType.Cylinder
	local rim = part(model, "Rim", Vector3.new(0.24, 4.3, 4.3), stand * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.pi / 2), info.Color, M.Metal)
	rim.Shape = Enum.PartType.Cylinder
	local lamp = part(model, "Lamp", Vector3.new(0.6, 0.9, 0.6), at * CFrame.new(0, 11.7, -1.4), Color3.fromRGB(255, 196, 110), M.Neon)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 206, 140)
	light.Range = 14
	light.Brightness = 0.6
	light.Parent = lamp
	model.Parent = parent
	boards[kind] = { Rows = rows, Nobody = nobody, Stand = stand * CFrame.new(0, 1.42, 0), Model = model }
end

local function learnNames(list)
	local unknown = {}
	for _, entry in list do
		if not names[entry.UserId] then
			table.insert(unknown, entry.UserId)
		end
	end
	if #unknown > 0 then
		local ok, found = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, unknown)
		for _, info in ok and found or {} do
			names[info.Id] = info.DisplayName
		end
	end
end

-- The best one as a figure on the stone
local function showBest(board, best)
	if not best or board.Best == best.UserId then
		return
	end
	local ok, rig = pcall(Players.CreateHumanoidModelFromUserIdAsync, Players, best.UserId)
	if not ok then
		return
	end
	if board.Figure then
		board.Figure:Destroy()
	end
	board.Best = best.UserId
	board.Figure = rig
	rig.Name = "Best"
	local humanoid = rig.Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	for _, piece in rig:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.CanCollide, piece.CanQuery, piece.CanTouch = false, false, false
		elseif piece:IsA("LuaSourceContainer") then
			piece:Destroy()
		end
	end
	local root = rig.HumanoidRootPart
	root.Anchored = true
	rig:PivotTo(board.Stand * CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0))
	rig.Parent = board.Model
	-- It breathes, and is glad now and then
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local function track(id, looped)
		local animation = Instance.new("Animation")
		animation.AnimationId = "rbxassetid://" .. id
		local made = animator:LoadAnimation(animation)
		made.Looped = looped
		made.Priority = looped and Enum.AnimationPriority.Idle or Enum.AnimationPriority.Action
		return made
	end
	track(507766388, true):Play()
	local cheer = track(507770677, false)
	task.spawn(function()
		while rig.Parent do
			task.wait(9 + math.random() * 8)
			if rig.Parent then
				cheer:Play()
			end
		end
	end)
end

function Boards.refresh()
	for _, kind in Records.Kinds do
		local board = boards[kind]
		local list = Records.top(kind, ROWS)
		if not list then
			continue -- the old numbers stay
		end
		learnNames(list)
		board.Nobody.Visible = #list == 0
		for i, row in board.Rows do
			local entry = list[i]
			row.Row.Visible = entry ~= nil
			if entry then
				row.Name.Text = names[entry.UserId] or "A watcher"
				row.Amount.Text = tostring(entry.Amount)
				row.Face.Image = `rbxthumb://type=AvatarHeadShot&id={entry.UserId}&w=48&h=48`
			end
		end
		task.spawn(showBest, board, list[1])
	end
end

local function readOwn(player)
	for _, kind in Records.Kinds do
		local amount = Records.of(player.UserId, kind)
		if amount and player.Parent then
			player:SetAttribute("Record" .. kind, amount)
		end
	end
end

-- places: kind -> CFrame on the ground
function Boards.build(parent, places)
	for kind, at in places do
		buildOne(parent, kind, at)
	end
end

function Boards.run()
	Players.PlayerAdded:Connect(readOwn)
	for _, player in Players:GetPlayers() do
		task.spawn(readOwn, player)
	end
	task.spawn(function()
		while true do
			local ok, message = pcall(Boards.refresh)
			if not ok then
				warn("[Grimwatch] The boards stay as they are: " .. tostring(message))
			end
			task.wait(EVERY)
		end
	end)
end

return Boards
