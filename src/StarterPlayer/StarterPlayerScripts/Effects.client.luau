-- Everything the player sees that is not HUD: time of day, creature
-- movement, particles and screen effects. No gameplay here. Sound is in Audio.

local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local run = ReplicatedStorage:WaitForChild("RunState")
local fx = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Load every model early, so creatures do not appear white
task.spawn(function()
	ContentProvider:PreloadAsync({ ReplicatedStorage:WaitForChild("Models") })
end)

-- Lighting ------------------------------------------------------------------

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Parent = Lighting
local tones = Lighting:FindFirstChildOfClass("ColorGradingEffect")
if tones then
	tones.TonemapperPreset = Enum.TonemapperPreset.Default -- Retro made the days grey
end
-- No BloomEffect here: with these lights it turned the whole night view white
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "GrimwatchGrade"
grade.Parent = Lighting

local DAY = {
	Ambient = Color3.fromRGB(124, 120, 116),
	Outdoor = Color3.fromRGB(132, 128, 120),
	Brightness = 2.9,
	Exposure = 0.45,
	Density = 0.25,
	Fog = Color3.fromRGB(204, 206, 200),
}
local NIGHT = {
	Ambient = Color3.fromRGB(50, 60, 92),
	Outdoor = Color3.fromRGB(70, 86, 130),
	Brightness = 1.1,
	Exposure = 0.75,
	Density = 0.36,
	Fog = Color3.fromRGB(16, 22, 38),
	Tint = Color3.new(1, 1, 1),
}

-- The colours of the special nights
local SPECIAL = {
	Blood = {
		Ambient = Color3.fromRGB(98, 40, 44),
		Outdoor = Color3.fromRGB(158, 58, 52),
		Brightness = 1.3,
		Exposure = 0.75,
		Density = 0.36,
		Fog = Color3.fromRGB(56, 12, 14),
		Tint = Color3.fromRGB(255, 186, 176),
	},
	King = {
		Ambient = Color3.fromRGB(40, 68, 84),
		Outdoor = Color3.fromRGB(56, 108, 126),
		Brightness = 1.1,
		Exposure = 0.72,
		Density = 0.38,
		Fog = Color3.fromRGB(8, 30, 38),
		Tint = Color3.fromRGB(196, 240, 250),
	},
	Long = {
		Ambient = Color3.fromRGB(50, 60, 80),
		Outdoor = Color3.fromRGB(74, 94, 120),
		Brightness = 0.8,
		Exposure = 0.68,
		Density = 0.46,
		Fog = Color3.fromRGB(40, 50, 64),
		Tint = Color3.fromRGB(214, 230, 255),
	},
}
-- After the false dawn: hardly any light but the fire
local ASHEN = {
	Ambient = Color3.fromRGB(34, 34, 46),
	Outdoor = Color3.fromRGB(48, 46, 66),
	Brightness = 0.7,
	Exposure = 0.6,
	Density = 0.42,
	Fog = Color3.fromRGB(16, 12, 20),
	Tint = Color3.fromRGB(226, 214, 255),
}
local dark = table.clone(NIGHT) -- the night that is shown now
local function mixNight(dt, below)
	local ashen = run:GetAttribute("FalseDawn") == "Dark"
	local wanted = not below and (ashen and ASHEN or SPECIAL[run:GetAttribute("Special")]) or NIGHT
	local share = math.min(dt * (ashen and 4 or 0.8), 1)
	for name, value in wanted do
		dark[name] = type(value) == "number" and dark[name] + (value - dark[name]) * share or dark[name]:Lerp(value, share)
	end
end

local nightAmount = 0
local golden = 0

local function updateLight(dt)
	local phase = run:GetAttribute("Phase")
	local left = math.max((run:GetAttribute("PhaseEndsAt") or 0) - workspace:GetServerTimeNow(), 0)
	local clock = 8
	local target = 0
	if phase == "Day" then
		local progress = 1 - math.clamp(left / Config.DaySeconds, 0, 1)
		-- The last part of the day is a real dusk: the sun goes down and the dark comes slowly
		local dusk = 1 - math.clamp(left / Config.DuskSeconds, 0, 1)
		clock = 7 + progress * 9.9 + dusk * 1.5
		target = dusk ^ 1.3 * 0.85
	elseif phase == "Night" then
		local progress = 1 - math.clamp(left / math.max(run:GetAttribute("PhaseFor") or 0, Config.NightSeconds), 0, 1)
		clock = (18.6 + progress * 11) % 24
		target = progress > 0.93 and 0.6 or 1
	end
	local lie = phase == "Night" and run:GetAttribute("FalseDawn") or ""
	if lie == "Glow" then -- the sky of a morning, a little too red
		clock, target = 6.7, 0.12
	elseif lie == "Dark" then
		clock, target = 1, left < 4 and 0.6 or 1
	end
	local watchedId = player:GetAttribute("Spectating") -- an admin sees the light of whoever is watched
	local seen = watchedId and Players:GetPlayerByUserId(watchedId) or player
	local below = seen:GetAttribute("Below") == true
	if below then -- the catacombs know no day
		clock, target = 0, 0.8
	end
	Lighting.ClockTime = clock
	mixNight(dt, below)
	nightAmount += (target - nightAmount) * math.min(dt * (lie == "Dark" and 5 or 1.2), 1)

	Lighting.Ambient = below and Color3.fromRGB(66, 76, 92) or DAY.Ambient:Lerp(dark.Ambient, nightAmount)
	Lighting.OutdoorAmbient = DAY.Outdoor:Lerp(dark.Outdoor, nightAmount)
	Lighting.Brightness = DAY.Brightness + (dark.Brightness - DAY.Brightness) * nightAmount
	Lighting.ExposureCompensation = DAY.Exposure + (dark.Exposure - DAY.Exposure) * nightAmount
	-- Golden light in the first and last hours of the day
	golden = lie == "Glow" and 1.5 or phase == "Day" and math.clamp(math.abs(clock - 12.4) - 3.2, 0, 2) / 2 or 0
	local fog = DAY.Fog:Lerp(dark.Fog, nightAmount)
	atmosphere.Color = fog
	atmosphere.Decay = fog
	atmosphere.Density = math.min(DAY.Density + (dark.Density - DAY.Density) * nightAmount, 0.9)
	atmosphere.Haze = 1.5
end

-- The light of the Beacon: how far it reaches is how far you are safe -------------------

local EMBER = Color3.fromRGB(255, 150, 66)
local RING_PIECES = 60
local FILL_LIGHTS = 9 -- one in the middle, the rest in a ring
local lightFolder = Instance.new("Folder")
lightFolder.Name = "BeaconLight"
lightFolder.Parent = workspace
local lightRadius = Instance.new("NumberValue")
local ringPoints, ringBeams, fills = {}, {}, {}
local lightParams = RaycastParams.new()
lightParams.FilterType = Enum.RaycastFilterType.Include
lightParams.FilterDescendantsInstances = { workspace.Terrain }

local anchor = Instance.new("Part")
anchor.Name = "Ring"
anchor.Size = Vector3.one
anchor.Transparency = 1
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.CFrame = CFrame.identity
anchor.Parent = lightFolder
for i = 1, RING_PIECES do
	local point = Instance.new("Attachment")
	point.Parent = anchor
	ringPoints[i] = point
end
for i = 1, RING_PIECES do
	local beam = Instance.new("Beam")
	beam.Attachment0 = ringPoints[i]
	beam.Attachment1 = ringPoints[i % RING_PIECES + 1]
	beam.Color = ColorSequence.new(EMBER)
	beam.LightEmission = 0.8
	beam.LightInfluence = 0
	beam.Width0 = 0.9
	beam.Width1 = 0.9
	beam.Segments = 1
	beam.FaceCamera = true
	beam.Enabled = false
	beam.Parent = anchor
	ringBeams[i] = beam
end
for i = 1, FILL_LIGHTS do
	local part = anchor:Clone()
	part:ClearAllChildren()
	part.Name = "Fill"
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 184, 122)
	light.Shadows = false
	light.Enabled = false
	light.Parent = part
	part.Parent = lightFolder
	fills[i] = { Part = part, Light = light }
end

local function groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), lightParams)
	return hit and hit.Position.Y or 1.8
end

local function placeLight()
	local radius = lightRadius.Value
	for i, point in ringPoints do
		local angle = i / RING_PIECES * math.pi * 2
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		point.Position = Vector3.new(x, groundAt(x, z) + 0.5, z)
	end
	for i, fill in fills do
		local middle = i == 1
		local angle = i / (FILL_LIGHTS - 1) * math.pi * 2
		local out = middle and 0 or radius * 0.62
		fill.Part.Position = Vector3.new(math.cos(angle) * out, 16, math.sin(angle) * out)
		fill.Light.Range = math.min(middle and radius * 1.1 or radius * 0.62, 120)
	end
end
lightRadius.Changed:Connect(placeLight)
lightRadius.Value = run:GetAttribute("SafeRadius") or 32
placeLight()
run:GetAttributeChangedSignal("SafeRadius"):Connect(function()
	TweenService:Create(lightRadius, TweenInfo.new(3, Enum.EasingStyle.Quad), {
		Value = run:GetAttribute("SafeRadius"),
	}):Play()
end)

local shownLight = -1
local function shineBeacon()
	local strength = nightAmount
	strength *= 1 + math.sin(os.clock() * 7) * 0.03
	if math.abs(strength - shownLight) < 0.004 then
		return
	end
	shownLight = strength
	local on = strength > 0.05
	for _, beam in ringBeams do
		beam.Enabled = on
		beam.Transparency = NumberSequence.new(1 - 0.6 * math.min(strength, 1))
	end
	for i, fill in fills do
		fill.Light.Enabled = on
		fill.Light.Brightness = strength * (i == 1 and 0.45 or 0.55)
	end
end

-- Screen edges ----------------------------------------------------------------

local screen = Instance.new("ScreenGui")
screen.Name = "ScreenEffects"
screen.IgnoreGuiInset = true
screen.ScreenInsets = Enum.ScreenInsets.None -- to the very edge of a phone
screen.ResetOnSpawn = false
screen.DisplayOrder = -5
local edges = {}
for _, info in
	{
		{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0, 0), 0 },
		{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0.78, 0), 180 },
		{ UDim2.fromScale(1, 0.26), UDim2.fromScale(0, 0), 90 },
		{ UDim2.fromScale(1, 0.26), UDim2.fromScale(0, 0.74), 270 },
	}
do
	local frame = Instance.new("Frame")
	frame.Size = info[1]
	frame.Position = info[2]
	frame.BorderSizePixel = 0
	frame.BackgroundTransparency = 1
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = info[3]
	gradient.Transparency = NumberSequence.new(0, 1)
	gradient.Parent = frame
	frame.Parent = screen
	table.insert(edges, frame)
end
screen.Parent = player:WaitForChild("PlayerGui")

local hurtFlash, whiteFlash, shake = 0, 0, 0

local function updateScreen(dt)
	hurtFlash = math.max(hurtFlash - dt * 1.6, 0)
	whiteFlash = math.max(whiteFlash - dt * 2.5, 0)
	shake = math.max(shake - dt * 2, 0)
	local hunted = player:GetAttribute("Hunted") == true
	local health = player:GetAttribute("Health") or 100
	local color, strength = Color3.fromRGB(120, 220, 235), 0
	if hunted then
		strength = 0.38 + math.sin(os.clock() * 5) * 0.1
	end
	local weak = health < 30 and player:GetAttribute("Status") == "Alive"
	local cold = player:GetAttribute("Status") == "Alive" and math.clamp(((player:GetAttribute("Cold") or 0) - 45) / 55, 0, 1) or 0
	local pain = math.max(hurtFlash, weak and 0.35 + math.sin(os.clock() * 4) * 0.1 or 0)
	if cold * 0.75 > strength then
		color, strength = Color3.fromRGB(196, 228, 255), cold * 0.75 -- frost creeps in from the edges
	end
	if pain > strength then
		color, strength = Color3.fromRGB(150, 14, 14), pain
	end
	for _, frame in edges do
		frame.BackgroundColor3 = color
		frame.BackgroundTransparency = 1 - math.clamp(strength, 0, 0.8)
	end
	grade.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 226, 188), golden * (1 - nightAmount)):Lerp(dark.Tint, nightAmount)
	grade.Brightness = whiteFlash * 0.5
	grade.Saturation = 0.08 * (1 - nightAmount) - 0.12 * nightAmount - cold * 0.3 - (hunted and 0.35 or 0)
	grade.Contrast = 0.06 + 0.06 * nightAmount
	if shake > 0 then
		camera.CFrame *= CFrame.Angles(
			(math.random() - 0.5) * 0.03 * shake,
			(math.random() - 0.5) * 0.03 * shake,
			(math.random() - 0.5) * 0.02 * shake
		)
	end
end

-- Inside a cave the camera is often behind the rock, so the rock fades
local function updateCaves()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local caves = workspace:FindFirstChild("Children")
	if not root or not caves then
		return
	end
	for _, model in caves:GetChildren() do
		local rock = model.Name == "Cave" and model:FindFirstChild("Cave")
		if rock then
			local inside = (rock.Position - root.Position).Magnitude < 17
			local at = rock.CFrame:PointToObjectSpace(camera.CFrame.Position)
			-- Clear view from inside the room or through the mouth
			local side = math.abs(at.X)
			local clear = at.Y < 6 and at.Z < 7 and (side < 5.5 or (side < 8 and at.Z > -9))
			local behind = inside and not clear
			rock.LocalTransparencyModifier += ((behind and 0.75 or 0) - rock.LocalTransparencyModifier) * 0.2
		end
	end
end

-- Particles -----------------------------------------------------------------------

local bursts = {
	chop = { Color3.fromRGB(150, 108, 68), 8 },
	mine = { Color3.fromRGB(170, 176, 186), 8 },
	fell = { Color3.fromRGB(64, 96, 60), 22 },
	hit = { Color3.fromRGB(214, 200, 172), 10 }, -- dust, never red: Roblox counts red bits as blood
	hurt = { Color3.fromRGB(214, 200, 172), 8 },
	hitMetal = { Color3.fromRGB(255, 214, 140), 10 },
	wolfDown = { Color3.fromRGB(90, 84, 90), 24 },
	raiderDown = { Color3.fromRGB(90, 84, 90), 24 },
	wallBreak = { Color3.fromRGB(150, 108, 68), 22 },
	feed = { Color3.fromRGB(255, 160, 70), 26 },
	levelUp = { Color3.fromRGB(255, 190, 100), 70 },
	forge = { Color3.fromRGB(255, 170, 70), 24 },
	pump = { Color3.fromRGB(226, 220, 210), 6 },
	cast = { Color3.fromRGB(255, 150, 60), 22 },
	strike = { Color3.fromRGB(255, 200, 90), 34 },
	levelBar = { Color3.fromRGB(255, 224, 120), 60 },
	zap = { Color3.fromRGB(160, 226, 255), 14 },
	warHorn = { Color3.fromRGB(255, 220, 150), 26 },
	toast = { Color3.fromRGB(255, 214, 110), 40 },
	stagger = { Color3.fromRGB(180, 245, 255), 50 },
	kingArrive = { Color3.fromRGB(120, 235, 245), 40 },
	kingLeave = { Color3.fromRGB(120, 235, 245), 40 },
	chest = { Color3.fromRGB(230, 190, 90), 16 },
	place = { Color3.fromRGB(120, 96, 70), 12 },
	pickup = { Color3.fromRGB(230, 214, 170), 5 },
	cook = { Color3.fromRGB(220, 220, 220), 12 },
	search = { Color3.fromRGB(190, 170, 130), 8 },
	click = { Color3.fromRGB(255, 236, 180), 6 },
	eat = { Color3.fromRGB(226, 180, 120), 6 },
	bandage = { Color3.fromRGB(150, 226, 150), 16 },
	revive = { Color3.fromRGB(255, 224, 140), 60 },
	bellFall = { Color3.fromRGB(196, 170, 120), 40 },
	goblinDown = { Color3.fromRGB(90, 84, 90), 16 },
	orcDown = { Color3.fromRGB(90, 84, 90), 34 },
	slam = { Color3.fromRGB(150, 128, 96), 34 },
	alarm = { Color3.fromRGB(255, 214, 120), 18 },
	blast = { Color3.fromRGB(255, 170, 70), 90 },
	banner = { Color3.fromRGB(255, 190, 80), 60 },
	milestone = { Color3.fromRGB(255, 200, 110), 100 },
	echoRest = { Color3.fromRGB(255, 214, 130), 60 },
	wraithBlink = { Color3.fromRGB(120, 116, 124), 26 },
	wraithDown = { Color3.fromRGB(120, 116, 124), 34 },
	bossFall = { Color3.fromRGB(196, 170, 120), 90 },
}

local function burst(name, position)
	local info = bursts[name]
	if not info or not position then
		return
	end
	local spot = Instance.new("Attachment")
	spot.WorldPosition = position
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(info[1])
	emitter.LightEmission = 0.3
	emitter.Size = NumberSequence.new(0.55, 0)
	emitter.Lifetime = NumberRange.new(0.4, 0.9)
	emitter.Speed = NumberRange.new(6, 15)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -26, 0)
	emitter.Rate = 0
	emitter.Enabled = false
	emitter.Parent = spot
	spot.Parent = workspace.Terrain
	emitter:Emit(info[2])
	task.delay(1.2, spot.Destroy, spot)
end

fx.OnClientEvent:Connect(function(name, position)
	burst(name, position)
	local distance = position and (camera.CFrame.Position - position).Magnitude or math.huge
	if name == "hurt" and distance < 26 then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude < 5 then
			hurtFlash, shake = 0.7, 1
		end
	elseif (name == "hit" or name == "hitMetal") and distance < 26 then
		shake = math.max(shake, 0.18)
	elseif name == "stagger" and distance < 60 then
		whiteFlash, shake = 0.8, 0.6
	elseif name == "kingArrive" or name == "sunDies" then
		shake = 1
	elseif name == "blast" and distance < 90 then
		whiteFlash, shake = distance < 45 and 0.5 or 0.2, 1
	elseif (name == "slam" or name == "orcRage") and distance < 45 then
		shake = math.max(shake, 0.5)
	elseif name == "fell" and distance < 40 then
		shake = 0.4
	end
end)

-- Late players watch a living friend until dawn ------------------------------

local watched = nil

local function livingHumanoid(friend)
	if friend and friend ~= player and friend.Parent and friend:GetAttribute("Status") == "Alive" then
		return friend.Character and friend.Character:FindFirstChildOfClass("Humanoid")
	end
	return nil
end

local function updateWatch()
	if player:GetAttribute("Status") ~= "Dead" then
		if watched then
			watched = nil
			player:SetAttribute("Watching", nil)
			camera.CameraSubject = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		end
		return
	end
	local humanoid = livingHumanoid(watched)
	if not humanoid then
		for _, friend in Players:GetPlayers() do
			humanoid = livingHumanoid(friend)
			if humanoid then
				watched = friend
				player:SetAttribute("Watching", friend.DisplayName) -- the HUD shows the name
				break
			end
		end
	end
	if humanoid and camera.CameraSubject ~= humanoid then
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid
	end
end

-- The way home: a column of light over the fire, and at dusk and night a mark that points to it ---

local showHome
do
	local HOME = Vector3.new(0, 14, 0) -- over the fire
	local MARK = Vector3.new(0, 48, 0) -- where the mark hangs: above the trees and one's own head
	local NEAR = 90 -- studs: closer than this, the fire itself is seen

	local foot = anchor:Clone()
	foot:ClearAllChildren()
	foot.Name = "HomeColumn"
	local low, high = Instance.new("Attachment"), Instance.new("Attachment")
	low.Position = HOME
	high.Position = Vector3.new(0, 420, 0)
	low.Parent, high.Parent = foot, foot
	local column = Instance.new("Beam")
	column.Attachment0, column.Attachment1 = low, high
	column.Color = ColorSequence.new(Color3.fromRGB(255, 176, 90))
	column.LightEmission = 1
	column.LightInfluence = 0
	column.Width0, column.Width1 = 6, 3
	column.FaceCamera = true
	column.Segments = 1
	column.Parent = foot
	foot.Parent = lightFolder

	local gui = Instance.new("ScreenGui")
	gui.Name = "HomeMark"
	gui.IgnoreGuiInset = true -- the same pixels as the camera
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
	local mark = Instance.new("TextLabel")
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Size = UDim2.fromOffset(58, 44)
	mark.BackgroundColor3 = Color3.fromRGB(24, 18, 16)
	mark.BackgroundTransparency = 0.35
	mark.Font = Enum.Font.GothamBold
	mark.TextSize = 14
	mark.TextColor3 = Color3.fromRGB(255, 206, 140)
	mark.Visible = false
	mark.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = mark
	local rim = Instance.new("UIStroke")
	rim.Color = EMBER
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = mark
	gui.Parent = player.PlayerGui

	local shownColumn = -1
	function showHome()
		local below = player:GetAttribute("Below") == true
		local strength = below and 0 or 0.3 + 0.5 * nightAmount -- faint by day
		if math.abs(strength - shownColumn) > 0.004 then
			shownColumn = strength
			column.Enabled = strength > 0
			column.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1 - strength),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local far = root and Vector2.new(root.Position.X, root.Position.Z).Magnitude or 0
		mark.Visible = not below and nightAmount > 0.25 and far > NEAR and not player:GetAttribute("Filming")
		if not mark.Visible then
			return
		end
		mark.Text = "\u{1F525}\n" .. math.floor(far)
		local view = camera.ViewportSize
		local at, onScreen = camera:WorldToViewportPoint(MARK)
		local left, right, top, bottom = 50, view.X - 50, 130, view.Y - 170
		if onScreen and at.X > left and at.X < right and at.Y > top and at.Y < bottom then
			mark.Position = UDim2.fromOffset(at.X, at.Y)
			return
		end
		-- Out of sight: at the edge of the screen, on the side where the fire is
		local way = camera.CFrame:PointToObjectSpace(MARK)
		local flat = Vector2.new(way.X, -way.Y)
		if way.Z > 0 and math.abs(flat.X) < 1 then
			flat = Vector2.new(0, 1) -- right behind
		elseif way.Z > 0 then
			flat = Vector2.new(flat.X, math.abs(flat.Y)) -- behind: the sides and the bottom
		end
		local middle = view / 2
		local reach = math.min(
			(flat.X > 0 and right - middle.X or middle.X - left) / math.max(math.abs(flat.X), 0.001),
			(flat.Y > 0 and bottom - middle.Y or middle.Y - top) / math.max(math.abs(flat.Y), 0.001)
		)
		mark.Position = UDim2.fromOffset(middle.X + flat.X * reach, middle.Y + flat.Y * reach)
	end
end

-- Loop -------------------------------------------------------------------------------

RunService.PreRender:Connect(function(dt)
	camera = workspace.CurrentCamera
	updateWatch()
	updateLight(dt)
	shineBeacon()
	updateScreen(dt)
	showHome()
	updateCaves()
end)
