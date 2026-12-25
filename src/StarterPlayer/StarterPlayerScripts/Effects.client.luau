-- Everything the player sees and hears that is not HUD: time of day, the Gloom,
-- creature movement, particles, screen effects and sound. No gameplay here.

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Sounds = require(ReplicatedStorage:WaitForChild("Sounds"))
local run = ReplicatedStorage:WaitForChild("RunState")
local fx = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Load every model early, so creatures do not appear white
task.spawn(function()
	ContentProvider:PreloadAsync({ ReplicatedStorage:WaitForChild("Models") })
end)

-- Sound -------------------------------------------------------------------

local output = Instance.new("AudioDeviceOutput")
output.Name = "GrimwatchOutput"
output.Parent = SoundService

local function wire(source, target)
	local link = Instance.new("Wire")
	link.SourceInstance = source
	link.TargetInstance = target
	link.Parent = source
end

local function newPlayer(info)
	local audio = Instance.new("AudioPlayer")
	audio.Asset = info.Asset
	audio.Volume = info.Volume or 0.5
	audio.PlaybackSpeed = (info.Speed or 1) * (0.94 + math.random() * 0.12)
	return audio
end

local function playSound(name, position)
	local info = Sounds[name]
	if not info then
		return
	end
	local audio = newPlayer(info)
	if position and not info.Everywhere then
		local spot = Instance.new("Attachment")
		spot.WorldPosition = position
		spot.Parent = workspace.Terrain
		local emitter = Instance.new("AudioEmitter")
		emitter.Parent = spot
		audio.Parent = spot
		wire(audio, emitter)
		task.delay(info.Length or 4, spot.Destroy, spot)
	else
		audio.Parent = SoundService
		wire(audio, output)
		task.delay(info.Length or 8, audio.Destroy, audio)
	end
	audio:Play()
end

local loops = {}
local function loop(name)
	local info = Sounds[name]
	if not info then
		return
	end
	local audio = newPlayer(info)
	audio.PlaybackSpeed = info.Speed or 1
	audio.Looping = true
	audio.Volume = 0
	audio.Parent = SoundService
	wire(audio, output)
	audio:Play()
	loops[name] = audio
end
for _, name in { "DayLoop", "NightLoop", "HuntLoop", "FireLoop" } do
	loop(name)
end

-- Lighting ------------------------------------------------------------------

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Parent = Lighting
-- No BloomEffect here: with these lights it turned the whole night view white
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "GrimwatchGrade"
grade.Parent = Lighting

local DAY = {
	Ambient = Color3.fromRGB(96, 92, 88),
	Outdoor = Color3.fromRGB(132, 128, 120),
	Brightness = 2.4,
	Density = 0.27,
	Fog = Color3.fromRGB(196, 190, 176),
}
local NIGHT = {
	Ambient = Color3.fromRGB(44, 50, 74),
	Outdoor = Color3.fromRGB(64, 76, 112),
	Brightness = 1.1,
	Density = 0.36,
	Fog = Color3.fromRGB(30, 40, 64),
}

local nightAmount = 0
local gloomAmount = 0

local function updateLight(dt)
	local phase = run:GetAttribute("Phase")
	local left = math.max((run:GetAttribute("PhaseEndsAt") or 0) - workspace:GetServerTimeNow(), 0)
	local clock = 8
	local target = 0
	if phase == "Day" then
		local progress = 1 - math.clamp(left / Config.DaySeconds, 0, 1)
		clock = 7 + progress * 10.9
		target = math.clamp((progress - 0.86) / 0.14, 0, 1) * 0.55
	elseif phase == "Night" then
		local progress = 1 - math.clamp(left / Config.NightSeconds, 0, 1)
		clock = (18.6 + progress * 11) % 24
		target = progress > 0.93 and 0.6 or 1
	end
	Lighting.ClockTime = clock
	nightAmount += (target - nightAmount) * math.min(dt * 1.2, 1)

	-- The air thickens near the edge of the explored land
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local gloom = 0
	if root then
		local edge = run:GetAttribute("WorldRadius") or 140
		local distance = Vector2.new(root.Position.X, root.Position.Z).Magnitude
		gloom = math.clamp((distance - edge + 28) / 40, 0, 1)
	end
	gloomAmount += (gloom - gloomAmount) * math.min(dt * 3, 1)

	Lighting.Ambient = DAY.Ambient:Lerp(NIGHT.Ambient, nightAmount)
	Lighting.OutdoorAmbient = DAY.Outdoor:Lerp(NIGHT.Outdoor, nightAmount)
	Lighting.Brightness = DAY.Brightness + (NIGHT.Brightness - DAY.Brightness) * nightAmount
	local fog = DAY.Fog:Lerp(NIGHT.Fog, nightAmount):Lerp(Color3.fromRGB(10, 10, 16), gloomAmount)
	atmosphere.Color = fog
	atmosphere.Decay = fog
	atmosphere.Density = math.min(DAY.Density + (NIGHT.Density - DAY.Density) * nightAmount + gloomAmount * 0.42, 0.9)
	atmosphere.Haze = 1.5 + gloomAmount * 6
end

-- The Gloom: a dark wall around the explored land -----------------------------

local gloomFolder = Instance.new("Folder")
gloomFolder.Name = "Gloom"
gloomFolder.Parent = workspace
local SEGMENTS = 40
local gloomParts = {}
for layer = 1, 2 do
	for i = 1, SEGMENTS do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = Color3.fromRGB(12, 11, 18)
		part.Transparency = layer == 1 and 0.45 or 0.2
		part.Parent = gloomFolder
		table.insert(gloomParts, { Part = part, Layer = layer, Angle = i / SEGMENTS * math.pi * 2 })
	end
end
local gloomRadius = Instance.new("NumberValue")
local function placeGloom()
	for _, entry in gloomParts do
		local radius = gloomRadius.Value + (entry.Layer - 1) * 14 + 4
		local width = 2 * radius * math.tan(math.pi / SEGMENTS) -- edges meet, no overlap stripes
		entry.Part.Size = Vector3.new(width, 90, 0.05) -- thin, so neighbours do not overlap at the seams
		entry.Part.CFrame = CFrame.Angles(0, entry.Angle, 0) * CFrame.new(0, 34, radius)
	end
end
gloomRadius.Changed:Connect(placeGloom)

-- Thinner by day, so the forest is not in dusk all the time
local shownGloom = -1
local function shadeGloom()
	if math.abs(nightAmount - shownGloom) < 0.01 then
		return
	end
	shownGloom = nightAmount
	for _, entry in gloomParts do
		entry.Part.Transparency = entry.Layer == 1 and 0.82 - 0.32 * nightAmount or 0.6 - 0.3 * nightAmount
	end
end
gloomRadius.Value = run:GetAttribute("WorldRadius") or 140
run:GetAttributeChangedSignal("WorldRadius"):Connect(function()
	TweenService:Create(gloomRadius, TweenInfo.new(4, Enum.EasingStyle.Sine), {
		Value = run:GetAttribute("WorldRadius"),
	}):Play()
end)

-- Screen edges ----------------------------------------------------------------

local screen = Instance.new("ScreenGui")
screen.Name = "ScreenEffects"
screen.IgnoreGuiInset = true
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
	local pain = math.max(hurtFlash, health < 30 and 0.35 + math.sin(os.clock() * 4) * 0.1 or 0)
	if pain > strength then
		color, strength = Color3.fromRGB(150, 14, 14), pain
	end
	for _, frame in edges do
		frame.BackgroundColor3 = color
		frame.BackgroundTransparency = 1 - math.clamp(strength, 0, 0.8)
	end
	grade.Brightness = whiteFlash * 0.5
	grade.Saturation = -0.12 * nightAmount - (hunted and 0.35 or 0) - gloomAmount * 0.4
	grade.Contrast = 0.06 + 0.06 * nightAmount
	if shake > 0 then
		camera.CFrame *= CFrame.Angles(
			(math.random() - 0.5) * 0.03 * shake,
			(math.random() - 0.5) * 0.03 * shake,
			(math.random() - 0.5) * 0.02 * shake
		)
	end
end

-- Creature movement -------------------------------------------------------------

local rigs = {}

local function addRig(model)
	local joints = {}
	local function check(object)
		if object:IsA("Weld") and object:GetAttribute("Swing") then
			joints[object] = { Base = object.C0, Swing = object:GetAttribute("Swing") }
		end
	end
	for _, object in model:GetDescendants() do
		check(object)
	end
	local rig = { Joints = joints, Time = math.random() * 6, Attack = 0 }
	rig.Added = model.DescendantAdded:Connect(check)
	rig.Hit = model:GetAttributeChangedSignal("Attack"):Connect(function()
		rig.Attack = 1
	end)
	rigs[model] = rig
end

local function removeRig(model)
	local rig = rigs[model]
	if rig then
		rig.Added:Disconnect()
		rig.Hit:Disconnect()
		rigs[model] = nil
	end
end

CollectionService:GetInstanceAddedSignal("Rig"):Connect(addRig)
CollectionService:GetInstanceRemovedSignal("Rig"):Connect(removeRig)
for _, model in CollectionService:GetTagged("Rig") do
	addRig(model)
end

local function updateRigs(dt)
	for model, rig in rigs do
		local root = model.PrimaryPart
		if root and (root.Position - camera.CFrame.Position).Magnitude < 180 then
			local velocity = root.AssemblyLinearVelocity
			local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
			local king = model.Name == "HollowKing"
			rig.Time += dt * (king and 2.4 or math.clamp(speed * 0.75, 0, 13))
			rig.Attack = math.max(rig.Attack - dt * 2.6, 0)
			local amount = king and 0.35 or math.clamp(speed / 12, 0, 1) * 0.75
			local lunge = math.sin(rig.Attack * math.pi) * 1.7
			for joint, info in rig.Joints do
				local angle = math.sin(rig.Time) * info.Swing * amount
				if joint.Part1 and joint.Part1.Name ~= "Leg" and joint.Part1.Name ~= "Rag" and joint.Part1.Name ~= "Cape" then
					angle += lunge
				end
				joint.C0 = info.Base * CFrame.Angles(angle, 0, 0)
			end
		end
	end
end

-- Particles -----------------------------------------------------------------------

local bursts = {
	chop = { Color3.fromRGB(150, 108, 68), 8 },
	mine = { Color3.fromRGB(170, 176, 186), 8 },
	fell = { Color3.fromRGB(64, 96, 60), 22 },
	hit = { Color3.fromRGB(190, 40, 34), 10 },
	hurt = { Color3.fromRGB(190, 40, 34), 8 },
	enemyDown = { Color3.fromRGB(90, 84, 90), 24 },
	feed = { Color3.fromRGB(255, 160, 70), 26 },
	levelUp = { Color3.fromRGB(255, 190, 100), 70 },
	forge = { Color3.fromRGB(255, 170, 70), 24 },
	beaconHit = { Color3.fromRGB(255, 120, 50), 18 },
	stagger = { Color3.fromRGB(180, 245, 255), 50 },
	kingArrive = { Color3.fromRGB(120, 235, 245), 40 },
	kingLeave = { Color3.fromRGB(120, 235, 245), 40 },
	chest = { Color3.fromRGB(230, 190, 90), 16 },
	place = { Color3.fromRGB(120, 96, 70), 12 },
	pickup = { Color3.fromRGB(230, 214, 170), 5 },
	cook = { Color3.fromRGB(220, 220, 220), 12 },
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
	playSound(name, position)
	local distance = position and (camera.CFrame.Position - position).Magnitude or math.huge
	if name == "hurt" and distance < 26 then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude < 5 then
			hurtFlash, shake = 0.7, 1
		end
	elseif name == "stagger" and distance < 60 then
		whiteFlash, shake = 0.8, 0.6
	elseif name == "kingArrive" then
		shake = 1
	elseif name == "fell" and distance < 40 then
		shake = 0.4
	end
end)

-- Loop -------------------------------------------------------------------------------

local function updateLoops(dt)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local fireDistance = root and Vector2.new(root.Position.X, root.Position.Z).Magnitude or 200
	local lit = (run:GetAttribute("BeaconFuel") or 0) > 0
	local goals = {
		DayLoop = 1 - nightAmount,
		NightLoop = nightAmount,
		HuntLoop = player:GetAttribute("Hunted") and 1 or 0,
		FireLoop = lit and math.clamp(1 - fireDistance / 55, 0, 1) or 0,
	}
	for name, audio in loops do
		local goal = goals[name] * (Sounds[name].Volume or 0.5)
		audio.Volume += (goal - audio.Volume) * math.min(dt * 2, 1)
	end
end

RunService.PreRender:Connect(function(dt)
	camera = workspace.CurrentCamera
	updateLight(dt)
	shadeGloom()
	updateScreen(dt)
	updateRigs(dt)
	updateLoops(dt)
end)
