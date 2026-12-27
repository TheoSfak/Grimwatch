-- What the keep does on the screen: walls that slide out with the light, archers and ballistas that
-- turn to what they shoot at, and the way in and out of the house.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Building = require(ReplicatedStorage:WaitForChild("Building"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))

local player = Players.LocalPlayer
local run = ReplicatedStorage:WaitForChild("RunState")
local fx = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx")
local built = workspace:WaitForChild("Built")
local keep = workspace:WaitForChild("World"):WaitForChild("Keep")

-- Walls that slide ---------------------------------------------------------------------
-- The server has already put them in their new place. Here they start where they were and take as
-- long as the light does (Effects.client.luau)

local SLIDE = 3
local DUST_NEAR = 160
local slides = {} -- { Parts, From, To, Solid }
local slideAt = nil

local function dustAt(position)
	local spot = Instance.new("Attachment")
	spot.WorldPosition = position
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Color = ColorSequence.new(Color3.fromRGB(178, 158, 128))
	puff.Size = NumberSequence.new(1.5, 5)
	puff.Transparency = NumberSequence.new(0.5, 1)
	puff.Lifetime = NumberRange.new(0.8, 1.6)
	puff.Speed = NumberRange.new(2, 6)
	puff.SpreadAngle = Vector2.new(180, 30)
	puff.Rate = 0
	puff.Parent = spot
	spot.Parent = workspace.Terrain
	puff:Emit(7)
	task.delay(1.8, spot.Destroy, spot)
end

local function finishSlide()
	for _, slide in slides do
		for i, part in slide.Parts do
			if part.Parent then
				part.CFrame = slide.To[i]
				part.CanCollide = slide.Solid[i]
			end
		end
	end
	table.clear(slides)
	slideAt = nil
end

local function startSlide()
	finishSlide()
	local number = run:GetAttribute("RingMoved")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	for _, folder in { built, keep } do
		for _, object in folder:GetChildren() do
			if object:GetAttribute("SlideNo") ~= number then
				continue
			end
			local by, away = object:GetAttribute("SlideBy"), object:GetAttribute("Slide")
			local slide = { Object = object, Parts = {}, From = {}, To = {}, Solid = {} }
			local list = object:IsA("BasePart") and { object } or object:GetDescendants()
			for _, part in list do
				if part:IsA("BasePart") then
					local to = part.CFrame
					local from = by and to.Rotation + Vector3.new(to.X * by, to.Y, to.Z * by) or to + (away or Vector3.zero)
					table.insert(slide.Parts, part)
					table.insert(slide.To, to)
					table.insert(slide.From, from)
					table.insert(slide.Solid, part.CanCollide)
					part.CanCollide = false -- nobody is pushed around
				end
			end
			if #slide.Parts > 0 then
				table.insert(slides, slide)
			end
		end
	end
	if #slides == 0 then
		return
	end
	slideAt = os.clock()
	-- Dust where they leave and where they arrive, for the ones close by
	for _, when in { 0.05, SLIDE * 0.55, SLIDE - 0.1 } do
		task.delay(when, function()
			for _, slide in slides do
				local at = slide.Parts[1] and slide.Parts[1].Position
				if at and root and (at - root.Position).Magnitude < DUST_NEAR then
					dustAt(Vector3.new(at.X, Building.groundY(at), at.Z))
				end
			end
		end)
	end
end

local function updateSlide()
	if not slideAt then
		return
	end
	local share = (os.clock() - slideAt) / SLIDE
	if share >= 1 then
		finishSlide()
		return
	end
	local alpha = TweenService:GetValue(share, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local parts, places = {}, {}
	for _, slide in slides do
		for i, part in slide.Parts do
			table.insert(parts, part)
			table.insert(places, slide.From[i]:Lerp(slide.To[i], alpha))
		end
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

run:GetAttributeChangedSignal("RingMoved"):Connect(startSlide)

-- Archers and ballistas ----------------------------------------------------------------

local turrets = {} -- model -> { Tops = { { Model, Rel, Yaw, Pitch } }, Kick }

local function addTurret(model)
	local id = model:GetAttribute("Piece")
	if id ~= "ArcherTower" and id ~= "Ballista" then
		return
	end
	local turret = { Tops = {}, Kick = 0, Heavy = id == "Ballista" }
	for _, child in model:GetChildren() do
		if child.Name == "Top" then
			table.insert(turret.Tops, { Model = child, Rel = model:GetPivot():ToObjectSpace(child:GetPivot()), Yaw = 0, Pitch = 0, Phase = math.random() * 6 })
		end
	end
	turret.Shot = model:GetAttributeChangedSignal("Shots"):Connect(function()
		turret.Kick = 1
		turret.Until = os.clock() + 4
	end)
	turrets[model] = turret
end

built.ChildAdded:Connect(function(model)
	task.defer(addTurret, model)
end)
built.ChildRemoved:Connect(function(model)
	local turret = turrets[model]
	if turret then
		turret.Shot:Disconnect()
		turrets[model] = nil
	end
end)
for _, model in built:GetChildren() do
	addTurret(model)
end

-- The one I stand at follows my own aim
local function mine(model)
	local root = player:GetAttribute("Mount") and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and (root.Position - model:GetPivot().Position).Magnitude < 9
end

local function myAim(from)
	local camera = workspace.CurrentCamera
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
		return ray.Origin + ray.Direction * 90 - from
	end
	return camera.CFrame.LookVector
end

local function updateTurrets(dt)
	for model, turret in turrets do
		if slideAt and model:GetAttribute("SlideNo") == run:GetAttribute("RingMoved") then
			continue
		end
		turret.Kick *= math.exp(-dt * 7)
		local base = model:GetPivot()
		for _, top in turret.Tops do
			local rest = base * top.Rel
			local way
			if turret.Heavy and mine(model) then
				way = myAim(rest.Position)
			elseif os.clock() < (turret.Until or 0) then
				way = (model:GetAttribute("Aim") or rest.Position + rest.LookVector) - rest.Position
			end
			local yaw, pitch
			if way and way.Magnitude > 0.1 then
				local seen = rest:VectorToObjectSpace(way.Unit)
				yaw = math.atan2(-seen.X, -seen.Z)
				pitch = turret.Heavy and math.clamp(math.asin(seen.Y), -0.35, 0.35) or 0
			else -- looks around slowly
				yaw = math.sin(os.clock() * 0.35 + top.Phase) * (turret.Heavy and 0.25 or 0.9)
				pitch = 0
			end
			local held = turret.Heavy and mine(model)
			local blend = 1 - math.exp(-dt * (way and 12 or 2.5))
			local left = (yaw - top.Yaw + math.pi) % (2 * math.pi) - math.pi
			top.Yaw += left * blend
			top.Pitch += (pitch - top.Pitch) * blend
			top.Model:PivotTo(rest * CFrame.Angles(0, top.Yaw, 0) * CFrame.Angles(top.Pitch, 0, 0) * CFrame.new(0, 0, turret.Kick * (turret.Heavy and 0.9 or 0.25)))
			if held then -- walk around it with the aim
				local root = player.Character.HumanoidRootPart
				local stand = rest * CFrame.Angles(0, top.Yaw, 0) * CFrame.new(0, 0, 4.6)
				root.CFrame = stand.Rotation + Vector3.new(stand.X, root.Position.Y, stand.Z)
			end
		end
	end
end

player:GetAttributeChangedSignal("Mount"):Connect(function()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then -- see over your own head
		humanoid.CameraOffset = player:GetAttribute("Mount") and Vector3.new(0, 2.6, 0) or Vector3.zero
	end
	local root = player:GetAttribute("Mount") and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then -- look over it, away from the fire
		task.wait(0.1)
		local way = (root.Position * Vector3.new(1, 0, 1)).Unit
		workspace.CurrentCamera.CFrame = CFrame.lookAt(root.Position - way * 11 + Vector3.new(0, 6, 0), root.Position + way * 25)
	end
end)

-- Jumping leaves the ballista, or the bed
local action = ReplicatedStorage.Remotes:WaitForChild("Action")
UserInputService.JumpRequest:Connect(function()
	if player:GetAttribute("Mount") or player:GetAttribute("Sleeping") then
		action:FireServer("Leave")
	end
end)

-- The prompt of a ballista says something else to the one who stands at it
local function labelBallista()
	for model, turret in turrets do
		if turret.Heavy then
			local prompt = model:FindFirstChild("BallistaPrompt", true)
			if prompt then
				if mine(model) then
					turret.Mine = true
					prompt.ActionText = "Step away"
				elseif turret.Mine then
					turret.Mine = nil
					prompt.ActionText = "Man it"
				end
			end
		end
	end
end

-- Into the house -------------------------------------------------------------------------

local screen = Instance.new("ScreenGui")
screen.Name = "Doorway"
screen.IgnoreGuiInset = true
screen.ScreenInsets = Enum.ScreenInsets.None
screen.ResetOnSpawn = false
screen.DisplayOrder = 60
screen.Enabled = false
local dark = Instance.new("Frame")
dark.Size = UDim2.fromScale(1, 1)
dark.BackgroundColor3 = Color3.fromRGB(12, 9, 8)
dark.BackgroundTransparency = 1
dark.BorderSizePixel = 0
dark.Active = true
dark.Parent = screen
local card = Instance.new("CanvasGroup")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(260, 230)
card.BackgroundTransparency = 1
card.GroupTransparency = 1
card.Parent = dark
local picture = Instance.new("Frame")
picture.Size = UDim2.fromOffset(150, 150)
picture.AnchorPoint = Vector2.new(0.5, 0)
picture.Position = UDim2.fromScale(0.5, 0)
picture.BackgroundTransparency = 1
picture.Parent = card
local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(0, 152)
title.Size = UDim2.new(1, 0, 0, 34)
title.BackgroundTransparency = 1
title.Font = Enum.Font.Fondamento
title.TextSize = 28
title.TextColor3 = Color3.fromRGB(232, 220, 196)
title.Parent = card
local track = Instance.new("Frame")
track.AnchorPoint = Vector2.new(0.5, 0)
track.Position = UDim2.new(0.5, 0, 0, 200)
track.Size = UDim2.fromOffset(170, 6)
track.BackgroundColor3 = Color3.fromRGB(48, 38, 32)
track.BorderSizePixel = 0
track.Parent = card
local bar = Instance.new("Frame")
bar.Size = UDim2.fromScale(0, 1)
bar.BackgroundColor3 = Color3.fromRGB(240, 142, 52)
bar.BorderSizePixel = 0
bar.Parent = track
for _, frame in { track, bar } do
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame
end
screen.Parent = player:WaitForChild("PlayerGui")

local shownLevel = nil
local passes = 0

local function showCard()
	local level = math.clamp(run:GetAttribute("HomeLevel") or 1, 1, #Config.Home)
	if level ~= shownLevel then
		shownLevel = level
		picture:ClearAllChildren()
		ItemLook.picture(picture, Building.make("Home", nil, level))
	end
	title.Text = player:GetAttribute("PassTo") or player:GetAttribute("Inside") and "Back to the keep" or Config.Home[level].Name
end

local function fade(seconds, transparency)
	TweenService:Create(dark, TweenInfo.new(seconds), { BackgroundTransparency = transparency }):Play()
	TweenService:Create(card, TweenInfo.new(seconds), { GroupTransparency = transparency }):Play()
end

player:GetAttributeChangedSignal("Passing"):Connect(function()
	passes += 1
	local pass = passes
	if player:GetAttribute("Passing") then
		showCard()
		screen.Enabled = true
		bar.Size = UDim2.fromScale(0, 1)
		TweenService:Create(bar, TweenInfo.new(1.1, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()
		fade(0.35, 0)
		task.delay(5, function() -- never stay in the dark
			if pass == passes then
				fade(0.4, 1)
			end
		end)
	else
		task.wait(0.5)
		if pass == passes then
			fade(0.45, 1)
			task.wait(0.5)
			if pass == passes then
				screen.Enabled = false
			end
		end
	end
end)

-- Inside the camera stays close
local farthest = player.CameraMaxZoomDistance
local function indoors()
	local inside = player:GetAttribute("Inside") == true
	player.CameraMaxZoomDistance = inside and 13 or farthest
	local camera = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if camera and root then -- look into the room, or away from the door
		task.wait()
		camera.CFrame = CFrame.lookAt(root.Position - root.CFrame.LookVector * (inside and 7 or 11) + Vector3.new(0, 4, 0), root.Position + Vector3.new(0, 1, 0))
	end
end
player:GetAttributeChangedSignal("Inside"):Connect(indoors)

-- Windows: day or night outside
local function shadeWindows()
	local night = run:GetAttribute("Phase") == "Night"
	local rooms = workspace:FindFirstChild("Indoors")
	for _, pane in rooms and rooms:GetDescendants() or {} do
		if pane.Name == "Pane" then
			pane.Color = night and Color3.fromRGB(30, 42, 78) or Color3.fromRGB(118, 142, 158)
		end
	end
end

-- Sleeping: letters rise from the bed
task.spawn(function()
	while true do
		task.wait(1.1)
		labelBallista()
		shadeWindows()
		for _, other in Players:GetPlayers() do
			local head = other:GetAttribute("Sleeping") and other.Character and other.Character:FindFirstChild("Head")
			if head then
				local gui = Instance.new("BillboardGui")
				gui.Size = UDim2.fromScale(1, 1)
				gui.StudsOffsetWorldSpace = Vector3.new(0, 1.2, 0)
				gui.Adornee = head
				local letter = Instance.new("TextLabel")
				letter.Size = UDim2.fromScale(1, 1)
				letter.BackgroundTransparency = 1
				letter.Font = Enum.Font.Fondamento
				letter.TextScaled = true
				letter.Text = "z"
				letter.TextColor3 = Color3.fromRGB(226, 220, 255)
				letter.Parent = gui
				gui.Parent = head
				local info = TweenInfo.new(2, Enum.EasingStyle.Sine)
				TweenService:Create(gui, info, { StudsOffsetWorldSpace = Vector3.new(math.random() - 0.5, 4, 0) }):Play()
				TweenService:Create(letter, info, { TextTransparency = 1 }):Play()
				task.delay(2.1, gui.Destroy, gui)
			end
		end
	end
end)

-- Shots of the ballista ---------------------------------------------------------------------

fx.OnClientEvent:Connect(function(name, position, extra)
	if name ~= "lance" then
		return
	end
	local way = extra - position
	if way.Magnitude < 1 then
		return
	end
	local bolt = Instance.new("Part")
	bolt.Size = Vector3.new(0.35, 0.35, 5)
	bolt.Color = Color3.fromRGB(150, 110, 70)
	bolt.Material = Enum.Material.Wood
	bolt.Anchored = true
	bolt.CanCollide, bolt.CanQuery, bolt.CanTouch, bolt.CastShadow = false, false, false, false
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, 0.3, 2.4), Vector3.new(0, -0.3, 2.4)
	a.Parent, b.Parent = bolt, bolt
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Lifetime = 0.25
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 232, 190))
	trail.Transparency = NumberSequence.new(0.4, 1)
	trail.Parent = bolt
	local turned = CFrame.lookAt(Vector3.zero, way)
	bolt.CFrame = turned + position
	bolt.Parent = workspace
	local move = TweenService:Create(bolt, TweenInfo.new(way.Magnitude / 200, Enum.EasingStyle.Linear), { CFrame = turned + extra })
	move:Play()
	move.Completed:Wait()
	task.wait(2)
	bolt:Destroy()
end)

RunService.PreRender:Connect(function(dt)
	updateSlide()
	updateTurrets(dt)
end)
