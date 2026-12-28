-- The feel of the game: the opening, rain, shots, shaking trees, the crosshair, the view that
-- widens when you run, and the words at dusk and dawn.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local run = ReplicatedStorage:WaitForChild("RunState")
local fx = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local DARK = Color3.fromRGB(10, 9, 13)
local PARCHMENT = Color3.fromRGB(236, 226, 204)
local EMBER = Color3.fromRGB(240, 142, 52)

-- Tab opens the bag, so it must not open the list of players
task.spawn(function()
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false)
end)

local function label(parent, props)
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.BackgroundTransparency = 1
	text.TextColor3 = PARCHMENT
	text.Font = Enum.Font.GothamMedium
	text.TextWrapped = true
	for name, value in props do
		text[name] = value
	end
	text.Parent = parent
	return text
end

-- The opening --------------------------------------------------------------------------
-- Hides the empty world while it loads, then lifts like a curtain

local TIPS = {
	"Feed the fire. The further its light reaches, the more of the land is yours.",
	"Nights are cold. A burning lantern keeps most of the cold away.",
	"Look at the floor before you enter an old house. Somebody left traps.",
	"Loud work draws wolves. Guns draw them faster.",
	"Nobody gets up alone. Always keep a bandage for a friend.",
	"The Hollow King fears light. Hold your lantern up to his face.",
	"Berries grow on bushes near the keep. Roast your meat over the fire.",
	"Wet powder does not burn. In the rain, shoot from under a roof.",
	"Goblins steal from the stockpile at night. Catch the thief and everything falls out of its hands.",
	"An orc lifts its axe high before it strikes. Step back, then hit it.",
	"There is no last night. Every 50 nights the hunters grow stronger, and so must you.",
}

task.spawn(function()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Opening"
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None -- to the very edge of a phone
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	local back = Instance.new("CanvasGroup")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = DARK
	back.BorderSizePixel = 0
	back.Parent = gui
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 190, 130))
	shade.Parent = back
	label(back, { Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.9, 0.2), Font = Enum.Font.Fondamento, TextSize = 78, Text = "Grimwatch" })
	label(back, { Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromScale(0.8, 0.08), TextSize = 17, TextColor3 = Color3.fromRGB(190, 176, 150), Text = "Keep the fire. Find the children. How many nights can you last?" })
	local tip = label(back, { Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromScale(0.8, 0.1), TextSize = 15, TextColor3 = Color3.fromRGB(160, 148, 130), Text = TIPS[math.random(#TIPS)] })
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 0.5)
	track.Position = UDim2.fromScale(0.5, 0.63)
	track.Size = UDim2.new(0.24, 0, 0, 3)
	track.BackgroundColor3 = Color3.fromRGB(60, 50, 44)
	track.BorderSizePixel = 0
	track.Parent = back
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = EMBER
	fill.BorderSizePixel = 0
	fill.Parent = track
	-- Embers rise behind the title
	local embers = {}
	for _ = 1, 26 do
		local ember = Instance.new("Frame")
		local size = math.random(2, 5)
		ember.Size = UDim2.fromOffset(size, size)
		ember.BackgroundColor3 = EMBER
		ember.BorderSizePixel = 0
		ember.Parent = back
		table.insert(embers, { Frame = ember, X = math.random(), Y = math.random(), Speed = 0.05 + math.random() * 0.12, Sway = math.random() * 6 })
	end
	gui.Parent = playerGui

	local began = os.clock()
	local readyAt = nil
	local nextTip = began + 4
	while true do
		local now = os.clock()
		local alive = (player:GetAttribute("Status") == "Alive" or ReplicatedStorage:GetAttribute("Mode") == "Lobby") and player.Character ~= nil
		local waitsForDawn = player:GetAttribute("Status") == "Dead" and run:GetAttribute("Phase") == "Night" and now - began > 5
		if not readyAt and (alive or waitsForDawn) and now - began > 2.6 then
			readyAt = now
		end
		local progress = readyAt and 1 or 0.9 * (1 - math.exp(-(now - began) / 4))
		fill.Size = UDim2.fromScale(progress, 1)
		if now > nextTip then
			nextTip = now + 4
			tip.Text = TIPS[math.random(#TIPS)]
		end
		for _, ember in embers do
			local y = (ember.Y - (now - began) * ember.Speed) % 1
			ember.Frame.Position = UDim2.fromScale(ember.X + math.sin(now + ember.Sway) * 0.012, y)
			ember.Frame.BackgroundTransparency = 0.25 + 0.7 * (1 - y)
		end
		if readyAt and now - readyAt > 0.7 or now - began > 45 then
			break
		end
		RunService.PreRender:Wait()
	end
	local lift = TweenService:Create(back, TweenInfo.new(1.3, Enum.EasingStyle.Sine), { GroupTransparency = 1 })
	lift:Play()
	lift.Completed:Wait()
	gui:Destroy()
end)

-- The rest belongs to a run
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

-- Big words at dusk and dawn ---------------------------------------------------------------

local Screen = require(game:GetService("ReplicatedStorage"):WaitForChild("Screen"))
local words = Instance.new("ScreenGui")
words.Name = "BigWords"
words.IgnoreGuiInset = true
words.ResetOnSpawn = false
words.DisplayOrder = 6
words.Parent = playerGui

local shownWords = nil
local function say(big, small, color)
	if shownWords then
		shownWords:Destroy()
	end
	-- On a phone the words are smaller and higher, clear of the player and the bars
	local phone = Screen.phone(words)
	local group = Instance.new("CanvasGroup")
	group.Size = UDim2.new(1, 0, 0, if phone then 96 else 170)
	group.Position = UDim2.fromScale(0, if phone then 0.24 else 0.46)
	group.BackgroundTransparency = 1
	group.GroupTransparency = 1
	group.Parent = words
	shownWords = group
	local title = label(group, { Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(1, 0.5), Font = Enum.Font.Fondamento, TextSize = if phone then 40 else 58, Text = big, TextColor3 = color, TextStrokeTransparency = 0.6, TextStrokeColor3 = DARK })
	label(group, { Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromScale(0.9, 0.2), TextSize = 17, Text = small, TextStrokeTransparency = 0.6, TextStrokeColor3 = DARK })
	local grow = Instance.new("UIScale")
	grow.Scale = 0.92
	grow.Parent = title
	TweenService:Create(grow, TweenInfo.new(3.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.06 }):Play()
	TweenService:Create(group, TweenInfo.new(0.7), { GroupTransparency = 0 }):Play()
	task.delay(2.6, function()
		if group.Parent then
			TweenService:Create(group, TweenInfo.new(0.9), { GroupTransparency = 1 }):Play()
			task.wait(1)
			group:Destroy()
		end
	end)
end

local rays = Lighting:FindFirstChild("DawnRays") or Instance.new("SunRaysEffect")
rays.Name = "DawnRays"
rays.Intensity = 0.05
rays.Spread = 0.7
rays.Parent = Lighting

local NIGHT_LINES = {
	"Stay in the light.",
	"Something walks between the trees.",
	"The cold comes first. Then the wolves.",
	"Keep the fire high.",
}

fx.OnClientEvent:Connect(function(name)
	if name == "nightfall" then
		local night = (run:GetAttribute("Night") or 0) + 1
		if night % Config.Special.Every == 0 then
			return -- SpecialView shows its own title
		end
		say("Night " .. night, NIGHT_LINES[(night - 1) % #NIGHT_LINES + 1], Color3.fromRGB(190, 208, 240))
	elseif name == "dawn" then
		local night = run:GetAttribute("Night") or 0
		say("Dawn", night == 1 and "You survived the first night." or "You survived " .. night .. " nights.", Color3.fromRGB(255, 206, 130))
		rays.Intensity = 0.3
		TweenService:Create(rays, TweenInfo.new(9), { Intensity = 0.05 }):Play()
	end
end)

-- Rain ------------------------------------------------------------------------------------

local cloud = Instance.new("Part")
cloud.Name = "Rain"
cloud.Size = Vector3.new(76, 1, 76)
cloud.Transparency = 1
cloud.Anchored = true
cloud.CanCollide = false
cloud.CanQuery = false
cloud.CanTouch = false
local drops = Instance.new("ParticleEmitter")
drops.EmissionDirection = Enum.NormalId.Bottom
drops.Orientation = Enum.ParticleOrientation.VelocityParallel
drops.Color = ColorSequence.new(Color3.fromRGB(205, 222, 240))
drops.LightInfluence = 0.3
drops.Transparency = NumberSequence.new(0.3)
drops.Size = NumberSequence.new(1.1)
drops.Squash = NumberSequence.new(-2.6)
drops.Lifetime = NumberRange.new(0.55)
drops.Speed = NumberRange.new(75, 90)
drops.SpreadAngle = Vector2.new(4, 4)
drops.Rate = 0
drops.Parent = cloud
cloud.Parent = workspace

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "RainGrade"
grade.Parent = Lighting
local wet = 0

local roofParams = RaycastParams.new()
roofParams.FilterType = Enum.RaycastFilterType.Include
roofParams.RespectCanCollide = true

local function updateRain(dt, camera, root)
	local below = player:GetAttribute("Below") == true -- no sky down there
	local raining = run:GetAttribute("Raining") == true and not below
	local dark = raining and 1 or run:GetAttribute("RainComing") and not below and 0.5 or 0
	wet += (dark - wet) * math.min(dt * 0.8, 1)
	grade.Brightness = -0.08 * wet
	grade.Saturation = -0.35 * wet
	grade.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(214, 226, 246), wet)
	if not raining then
		drops.Rate = 0
		return
	end
	-- Under a roof it stays dry
	local covered = false
	local from = root and root.Position
	if player:GetAttribute("Filming") then -- the cameras of admins are somewhere else
		from = camera.CFrame.Position
	elseif player:GetAttribute("Spectating") then
		from = camera.Focus.Position
	end
	if from then
		roofParams.FilterDescendantsInstances = { workspace:FindFirstChild("Houses"), workspace:FindFirstChild("Children"), workspace:FindFirstChild("Indoors"), workspace:FindFirstChild("Catacombs") }
		covered = workspace:Raycast(from, Vector3.new(0, 34, 0), roofParams) ~= nil
	end
	drops.Rate = covered and 0 or 1500
	cloud.CFrame = CFrame.new(camera.CFrame.Position + camera.CFrame.LookVector * Vector3.new(24, 0, 24) + Vector3.new(0, 24, 0))
end

-- Shots -------------------------------------------------------------------------------------

local kick = 0

local function loose(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = workspace
	return part
end

local function smoke(position, way)
	local spot = loose(Instance.new("Part"))
	spot.Size = Vector3.new(0.2, 0.2, 0.2)
	spot.Transparency = 1
	spot.CFrame = CFrame.lookAt(position, position + way)
	local puff = Instance.new("ParticleEmitter")
	puff.EmissionDirection = Enum.NormalId.Front
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Color = ColorSequence.new(Color3.fromRGB(226, 220, 208), Color3.fromRGB(150, 146, 140))
	puff.Size = NumberSequence.new(0.8, 4.5)
	puff.Transparency = NumberSequence.new(0.25, 1)
	puff.Lifetime = NumberRange.new(0.9, 1.9)
	puff.Speed = NumberRange.new(5, 17)
	puff.Drag = 4
	puff.SpreadAngle = Vector2.new(14, 14)
	puff.Rate = 0
	puff.Parent = spot
	local sparks = Instance.new("ParticleEmitter")
	sparks.EmissionDirection = Enum.NormalId.Front
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 220, 130), EMBER)
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.35, 0)
	sparks.Lifetime = NumberRange.new(0.1, 0.35)
	sparks.Speed = NumberRange.new(20, 50)
	sparks.SpreadAngle = Vector2.new(22, 22)
	sparks.Rate = 0
	sparks.Parent = spot
	local flash = Instance.new("PointLight")
	flash.Color = Color3.fromRGB(255, 200, 110)
	flash.Range = 30
	flash.Brightness = 7
	flash.Parent = spot
	puff:Emit(18)
	sparks:Emit(22)
	TweenService:Create(flash, TweenInfo.new(0.14), { Brightness = 0 }):Play()
	task.delay(2.2, spot.Destroy, spot)
end

-- A line of light, or a bolt that flies and sticks for a while
local function fly(from, to, bolt, burning)
	local way = to - from
	if way.Magnitude < 1 then
		return
	end
	local part = loose(Instance.new("Part"))
	part.Material = bolt and Enum.Material.Wood or Enum.Material.Neon
	part.Color = bolt and Color3.fromRGB(150, 110, 70) or Color3.fromRGB(255, 226, 160)
	if burning then
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromRGB(255, 128, 34)
	end
	part.Size = bolt and Vector3.new(0.16, 0.16, 2) or Vector3.new(0.12, 0.12, math.min(way.Magnitude, 7))
	local turned = CFrame.lookAt(Vector3.zero, way)
	local seconds = way.Magnitude / (bolt and 260 or 520)
	part.CFrame = turned + from
	local move = TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { CFrame = turned + to })
	move:Play()
	move.Completed:Wait()
	if bolt then
		task.wait(3)
	end
	part:Destroy()
end

-- Work: a tree shakes when the axe bites into it ------------------------------------------------

local shaking = {}
local function shakeTree(position)
	local resources = workspace:FindFirstChild("Resources")
	local best, bestDistance = nil, 7
	for _, model in resources and resources:GetChildren() or {} do
		local trunk = model.Name == "Tree" and model.PrimaryPart
		if trunk then
			local distance = ((trunk.Position - position) * Vector3.new(1, 0, 1)).Magnitude
			if distance < bestDistance then
				best, bestDistance = model, distance
			end
		end
	end
	if not best or (best:GetAttribute("Hits") or 0) <= 0 then
		return
	end
	local crown = best:FindFirstChild("Spruce") or best:FindFirstChild("DeadTree")
	if crown then
		shaking[crown] = shaking[crown] or { Home = crown.CFrame, Height = crown.Size.Y }
		shaking[crown].At = os.clock()
		shaking[crown].Way = math.random() * 6
	end
end

local function updateTrees()
	for crown, shake in shaking do
		local time = os.clock() - shake.At
		if not crown.Parent or (crown.Parent:GetAttribute("Hits") or 0) <= 0 then
			shaking[crown] = nil
		elseif time > 0.6 then
			crown.CFrame = shake.Home
			shaking[crown] = nil
		else
			local bend = math.sin(time * 34) * math.exp(-time * 7) * 0.045
			local foot = CFrame.new(0, -shake.Height / 2, 0)
			crown.CFrame = shake.Home * foot * CFrame.Angles(math.cos(shake.Way) * bend, 0, math.sin(shake.Way) * bend) * foot:Inverse()
		end
	end
end

-- seconds: how long it lasts. light and dark: its colours. size: 1 for a small cloud
local function cloudOfDust(position, seconds, light, dark, size)
	local spot = loose(Instance.new("Part"))
	spot.Size = Vector3.new(3, 1, 3)
	spot.Transparency = 1
	spot.Position = position
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Color = ColorSequence.new(light, dark)
	puff.Size = NumberSequence.new(2 * size, 8 * size)
	puff.Transparency = NumberSequence.new(0.45, 1)
	puff.Lifetime = NumberRange.new(1.6, 2.8)
	puff.Speed = NumberRange.new(2 * size, 7 * size)
	puff.SpreadAngle = Vector2.new(180, 180)
	puff.Rate = 34
	puff.Parent = spot
	task.delay(seconds - 0.6, function()
		puff.Enabled = false
		task.wait(3)
		spot:Destroy()
	end)
end

fx.OnClientEvent:Connect(function(name, position, extra)
	if name == "gunshot" then
		smoke(position, extra)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude < 5 then
			kick = 1
		end
	elseif name == "bowshot" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude < 5 then
			kick = 0.3
		end
	elseif name == "tracer" then
		fly(position, extra, false)
	elseif name == "bolt" then
		fly(position, extra, true)
	elseif name == "fireBolt" then
		fly(position, extra, true, true)
	elseif name == "chop" then
		shakeTree(position)
	elseif name == "dust" then
		cloudOfDust(position, Config.Traps.Dust.Seconds, Color3.fromRGB(140, 214, 100), Color3.fromRGB(80, 130, 66), 1)
	elseif name == "smokePot" then
		cloudOfDust(position, Config.SmokePot.Seconds, Color3.fromRGB(214, 214, 220), Color3.fromRGB(120, 120, 130), 1.9)
	elseif name == "blast" then
		smoke(position, Vector3.new(0.4, 1, 0))
		smoke(position, Vector3.new(-0.4, 1, 0.3))
		cloudOfDust(position, 1.1, Color3.fromRGB(196, 170, 140), Color3.fromRGB(80, 74, 72), 1.4)
	elseif name == "slam" then
		cloudOfDust(position, 0.75, Color3.fromRGB(170, 146, 112), Color3.fromRGB(110, 96, 78), 0.7)
	elseif name == "thunder" then
		grade.Contrast = 0.4
		TweenService:Create(grade, TweenInfo.new(0.7), { Contrast = 0 }):Play()
	end
end)

-- Crosshair, only with a gun in hand --------------------------------------------------------------

local aimGui = Instance.new("ScreenGui")
aimGui.Name = "Crosshair"
aimGui.IgnoreGuiInset = true
aimGui.ResetOnSpawn = false
aimGui.DisplayOrder = 3
aimGui.Enabled = false
local ring = Instance.new("Frame")
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Size = UDim2.fromOffset(26, 26)
ring.BackgroundTransparency = 1
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0.5, 0)
round.Parent = ring
local edge = Instance.new("UIStroke")
edge.Color = PARCHMENT
edge.Thickness = 1.5
edge.Transparency = 0.25
edge.Parent = ring
local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(4, 4)
dot.BackgroundColor3 = PARCHMENT
dot.BorderSizePixel = 0
dot.Parent = ring
ring.Parent = aimGui
aimGui.Parent = playerGui

local function updateCrosshair(camera)
	local on = player:GetAttribute("Equipped") == "Gun" and player:GetAttribute("Status") == "Alive" and not player:GetAttribute("Building")
	aimGui.Enabled = on
	if not on then
		return
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		ring.Position = UDim2.fromOffset(mouse.X, mouse.Y)
	else
		ring.Position = UDim2.fromScale(0.5, 0.45)
	end
	local left = (player:GetAttribute("ReloadEnds") or 0) - workspace:GetServerTimeNow()
	local whole = math.max(player:GetAttribute("ReloadFor") or 1, 0.1)
	local loading = math.clamp(left / whole, 0, 1)
	local size = 18 + loading * 26
	ring.Size = UDim2.fromOffset(size, size)
	edge.Color = loading > 0 and EMBER or PARCHMENT
	dot.Visible = loading == 0
end

-- View ---------------------------------------------------------------------------------------------

local view = 70
RunService:BindToRenderStep("GrimwatchView", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	updateRain(dt, camera, root)
	updateTrees()
	updateCrosshair(camera)
	kick *= math.exp(-dt * 9)
	if camera.CameraType == Enum.CameraType.Scriptable then
		view = camera.FieldOfView
		return
	end
	local speed = root and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude or 0
	local fast = player:GetAttribute("Sprinting") and math.clamp((speed - 13) / 6, 0, 1) or 0
	local cold = math.clamp(((player:GetAttribute("Cold") or 0) - 60) / 40, 0, 1)
	view += (70 + fast * 9 - cold * 6 - view) * math.min(dt * 5, 1)
	camera.FieldOfView = view + kick * 5
	if kick > 0.02 then
		camera.CFrame *= CFrame.Angles(kick * 0.035, 0, 0)
	end
end)
