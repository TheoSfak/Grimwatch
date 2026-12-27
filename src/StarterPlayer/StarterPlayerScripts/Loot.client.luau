-- Items on the ground: they jump out of where they were dropped, then float, turn and shine
-- above the grass, with their name when you come close. Picked up items fly to you.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))
local folder = workspace:WaitForChild("GroundItems")
local fx = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx")
local player = Players.LocalPlayer

local JUMP = 0.55 -- seconds in the air
local SEEN = 110 -- further away they stand still
local GOLD = Color3.fromRGB(255, 214, 120)

local shown = {} -- part -> look
local clock = 0

local function label(part, info)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(140, 34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.7, 0)
	gui.MaxDistance = 26
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.Fondamento
	text.TextSize = 19
	text.Text = info.Name
	text.TextColor3 = info.Rare and GOLD or Color3.fromRGB(240, 230, 208)
	text.TextStrokeColor3 = Color3.fromRGB(12, 10, 14)
	text.TextStrokeTransparency = 0.25
	text.Parent = gui
	gui.Parent = part
	return gui
end

-- A soft dot of light behind the item, seen from far away
local function halo(part, info)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Halo"
	gui.Size = UDim2.fromScale(3.4, 3.4)
	gui.MaxDistance = 90
	gui.LightInfluence = 0
	gui.StudsOffset = Vector3.new(0, 0, -1.2) -- behind it
	for i, size in { 1, 0.66, 0.36 } do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.Size = UDim2.fromScale(size, size)
		dot.BackgroundColor3 = info.Rare and GOLD or info.Color:Lerp(Color3.fromRGB(255, 232, 180), 0.55)
		dot.BackgroundTransparency = 0.965 - i * 0.025
		dot.BorderSizePixel = 0
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = dot
		dot.Parent = gui
	end
	gui.Parent = part
end

local function add(part)
	local id = part:GetAttribute("ItemId")
	local info = id and Config.Items[id]
	if not info or shown[part] then
		return
	end
	local from = part:GetAttribute("From")
	-- Something that lay there already, and only now comes into sight, does not jump
	local fresh = from and (from - part.Position).Magnitude < 30 and workspace:GetServerTimeNow() - (part:GetAttribute("When") or 0) < 3
	shown[part] = {
		Id = id,
		Home = part.CFrame,
		From = fresh and from or part.Position,
		Born = os.clock(),
		Jump = fresh and JUMP * (0.8 + math.random() * 0.4) or 0,
		Phase = math.random() * 6,
	}
	label(part, info)
	halo(part, info)
	if info.Rare then
		local shine = Instance.new("PointLight")
		shine.Color = GOLD
		shine.Range = 9
		shine.Brightness = 1.4
		shine.Parent = part
	end
end

-- The item flies into the bag of whoever stands next to it
local function fly(look, from)
	local best, bestDistance = nil, 16
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		local distance = root and (root.Position - from).Magnitude or math.huge
		if distance < bestDistance then
			best, bestDistance = root, distance
		end
	end
	if not best then
		return
	end
	local ghost = ItemLook.make(look.Id)
	ghost:PivotTo(CFrame.new(from))
	ghost.Parent = workspace
	local start = os.clock()
	local size = 1
	while true do
		local t = (os.clock() - start) / 0.28
		if t >= 1 or not best.Parent then
			break
		end
		local goal = best.Position + Vector3.new(0, 0.4, 0)
		local at = from:Lerp(goal, t * t) + Vector3.new(0, math.sin(t * math.pi) * 1.6, 0)
		ghost:PivotTo(CFrame.new(at) * CFrame.Angles(t * 5, t * 7, 0))
		size = 1 - t * 0.6
		ghost.LocalTransparencyModifier = 1 - size
		RunService.PreRender:Wait()
	end
	ghost:Destroy()
end

folder.ChildAdded:Connect(add)
folder.ChildRemoved:Connect(function(part)
	local look = shown[part]
	shown[part] = nil
	if look and folder.Parent and (workspace.CurrentCamera.CFrame.Position - look.Home.Position).Magnitude < 60 then
		task.spawn(fly, look, look.Home.Position)
	end
end)
for _, part in folder:GetChildren() do
	add(part)
end

RunService.PreRender:Connect(function(dt)
	clock += dt
	local eye = workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	for part, look in shown do
		local age = now - look.Born
		if age < look.Jump then
			local t = age / look.Jump
			local at = look.From:Lerp(look.Home.Position, t) + Vector3.new(0, math.sin(t * math.pi) * 4.2, 0)
			part:PivotTo(CFrame.new(at) * CFrame.Angles(t * 6, t * 4, 0))
		elseif (look.Home.Position - eye).Magnitude < SEEN then
			local settle = math.exp(-(age - look.Jump) * 5) * math.cos((age - look.Jump) * 16) * 0.5
			local bob = math.sin(clock * 2 + look.Phase) * 0.18
			part:PivotTo(look.Home * CFrame.new(0, bob - settle, 0) * CFrame.Angles(0, clock * 1.1 + look.Phase, 0))
		end
	end
end)

-- The name of a picked up item rises on the screen
local screen = Instance.new("ScreenGui")
screen.Name = "PickupNotes"
screen.ResetOnSpawn = false
screen.DisplayOrder = 4
screen.Parent = player:WaitForChild("PlayerGui")
local waiting = {}

local function note(id, amount)
	local info = Config.Items[id]
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.6 - #waiting * 0.045)
	text.Size = UDim2.fromOffset(260, 26)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.Fondamento
	text.TextSize = Screen.phone(screen) and 17 or 22
	text.Text = "+" .. amount .. " " .. info.Name
	text.TextColor3 = info.Rare and GOLD or Color3.fromRGB(240, 230, 208)
	text.TextStrokeColor3 = Color3.fromRGB(12, 10, 14)
	text.TextStrokeTransparency = 0.3
	text.Parent = screen
	table.insert(waiting, text)
	local start = os.clock()
	local home = text.Position
	while os.clock() - start < 1.3 do
		local t = (os.clock() - start) / 1.3
		text.Position = home - UDim2.fromScale(0, t * 0.07)
		text.TextTransparency = math.max(t * 2 - 1, 0)
		text.TextStrokeTransparency = 0.3 + 0.7 * math.max(t * 2 - 1, 0)
		RunService.PreRender:Wait()
	end
	table.remove(waiting, table.find(waiting, text))
	text:Destroy()
end

local had = {}
for _, id in Config.ItemOrder do
	had[id] = player:GetAttribute("Inv_" .. id) or 0
	player:GetAttributeChangedSignal("Inv_" .. id):Connect(function()
		local before, now = had[id], player:GetAttribute("Inv_" .. id) or 0
		had[id] = now
		if now > before and player:GetAttribute("Status") == "Alive" then
			task.spawn(note, id, now - before)
		end
	end)
end

-- A spirit points at something: a pillar of light for a few seconds
fx.OnClientEvent:Connect(function(name, position)
	if name ~= "ping" then
		return
	end
	local pillar = Instance.new("Part")
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(60, 1.4, 1.4)
	pillar.CFrame = CFrame.new(position + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	pillar.Color = Color3.fromRGB(150, 214, 255)
	pillar.Material = Enum.Material.Neon
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.CanTouch = false
	pillar.CastShadow = false
	pillar.Parent = workspace
	local start = os.clock()
	while os.clock() - start < 6 do
		local t = (os.clock() - start) / 6
		pillar.Transparency = 0.45 + 0.55 * t
		pillar.Size = Vector3.new(60, 1.4 + math.sin(t * 40) * 0.2, 1.4 + math.sin(t * 40) * 0.2)
		RunService.PreRender:Wait()
	end
	pillar:Destroy()
end)
