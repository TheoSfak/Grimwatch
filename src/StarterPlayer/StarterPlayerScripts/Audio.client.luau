-- Everything the player hears. Volumes and clips are in ReplicatedStorage.Sounds.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sounds = require(ReplicatedStorage:WaitForChild("Sounds"))
local run = ReplicatedStorage:WaitForChild("RunState")
local fx = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx")
local player = Players.LocalPlayer

local FULL = 14 -- the camera is this far behind the player, so nothing fades before it
local FADE = 0.35
local SPATIAL = 2.3 -- sounds with a place in the world arrive at under half their level
local rng = Random.new()

local output = Instance.new("AudioDeviceOutput")
output.Name = "GrimwatchOutput"
output.Parent = SoundService

-- Building blocks -----------------------------------------------------------

local function wire(source, target)
	local link = Instance.new("Wire")
	link.SourceInstance = source
	link.TargetInstance = target
	link.Parent = target
	return link
end

local function emitterIn(parent, reach)
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({ [FULL] = 1, [FULL + (reach - FULL) * 0.45] = 0.35, [reach] = 0 })
	emitter.Parent = parent
	return emitter
end

-- Returns the player and the last node of its chain. A player stops at volume 3,
-- so very quiet recordings get a fader behind it.
local function source(info, parent, placed)
	local clip = info.Clips[rng:NextInteger(1, #info.Clips)]
	local volume = info.Loud / clip.Level * (placed and SPATIAL or 1)
	local audio = Instance.new("AudioPlayer")
	audio.Asset = clip.Asset
	audio.Volume = math.min(volume, 3)
	audio.PlaybackSpeed = info.Speed or 1
	audio.TimePosition = clip.Start
	audio.Parent = parent
	if volume <= 3 then
		return audio, audio
	end
	local fader = Instance.new("AudioFader")
	fader.Volume = math.min(volume / 3, 3)
	fader.Parent = parent
	wire(audio, fader)
	return audio, fader
end

-- where: a position, a part to follow, or nil
local function play(name, where)
	local info = Sounds[name]
	if not info or not info.Clips then
		return
	end
	if info.Also then
		play(info.Also, where)
	end
	local far = false
	if not info.Everywhere then
		if not where then
			return
		end
		local at = typeof(where) == "Vector3" and where or where.Position
		far = (at - workspace.CurrentCamera.CFrame.Position).Magnitude > (info.Reach or 110)
	end
	if far then
		return
	end

	local holder = Instance.new("Attachment")
	holder.Name = "Sound_" .. name
	if typeof(where) == "Instance" and not info.Everywhere then
		holder.Parent = where
	else
		holder.Parent = workspace.Terrain
		holder.WorldPosition = typeof(where) == "Vector3" and where or Vector3.zero
	end
	local audio, last = source(info, holder, not info.Everywhere)
	audio.PlaybackSpeed *= rng:NextNumber(0.94, 1.06)
	wire(last, info.Everywhere and output or emitterIn(holder, info.Reach or 110)).Parent = holder
	audio:Play()
	local length = info.Length or 4
	task.delay(math.max(length - FADE, 0), function()
		TweenService:Create(audio, TweenInfo.new(FADE), { Volume = 0 }):Play()
	end)
	task.delay(length + 0.1, holder.Destroy, holder)
end

fx.OnClientEvent:Connect(function(name, position)
	play(name, position)
	local again = Sounds[name] and Sounds[name].Again
	if again then
		task.delay(again, play, name, position)
	end
end)

-- Load every clip once and keep it. Otherwise it is loaded again on each use, and
-- the sound comes a third of a second late.
local cache = Instance.new("Folder")
cache.Name = "LoadedClips"
for _, info in Sounds do
	for _, clip in info.Clips or {} do
		if not cache:FindFirstChild(clip.Asset) then
			local audio = Instance.new("AudioPlayer")
			audio.Name = clip.Asset
			audio.Asset = clip.Asset
			audio.Parent = cache
		end
	end
end
cache.Parent = SoundService

-- Loops ---------------------------------------------------------------------

local loops = {}
local function loop(name, placed)
	local audio, last = source(Sounds[name], SoundService, placed)
	audio.Name = name
	audio.Looping = true
	loops[name] = { Audio = audio, Full = audio.Volume }
	audio.Volume = 0
	audio:Play()
	return last
end
for _, name in { "DayLoop", "NightLoop", "RainLoop", "HuntLoop" } do
	wire(loop(name), output)
end

-- One fire recording feeds every flame in the world
local fireEnd = loop("FireLoop", true)
local smallFire = Instance.new("AudioFader")
smallFire.Name = "SmallFire"
smallFire.Volume = Sounds.SmallFire.Share
smallFire.Parent = SoundService
wire(fireEnd, smallFire)

local burning = setmetatable({}, { __mode = "k" }) -- a fire that goes out of sight and comes back is the same one
local function addFire(fire)
	if not fire:IsA("Fire") or not fire.Parent:IsA("BasePart") or burning[fire] then
		return
	end
	burning[fire] = true
	local beacon = fire.Parent.Parent and fire.Parent.Parent.Name == "Beacon"
	local from = beacon and fireEnd or smallFire
	local link = wire(from, emitterIn(fire.Parent, beacon and Sounds.FireLoop.Reach or Sounds.SmallFire.Reach))
	local function update()
		link.SourceInstance = fire.Enabled and from or nil
	end
	fire:GetPropertyChangedSignal("Enabled"):Connect(update)
	update()
end
workspace.DescendantAdded:Connect(addFire)
for _, object in workspace:GetDescendants() do
	addFire(object)
end

local function updateLoops(dt)
	local below = player:GetAttribute("Below") == true
	local night = run:GetAttribute("Phase") == "Night" or run:GetAttribute("Phase") == "Lobby"
	local lie = run:GetAttribute("FalseDawn") -- birds for a few seconds, and then not even an owl
	night = night and lie ~= "Glow"
	local goals = {
		DayLoop = (night or below) and 0 or lie == "Glow" and 1.6 or 1,
		NightLoop = below and 0.12 or lie == "Dark" and 0 or night and 1 or 0.25,
		HuntLoop = (player:GetAttribute("Hunted") or below and (run:GetAttribute("CryptState") == "Boss" or run:GetAttribute("CryptState") == "Collapse" or run:GetAttribute("HallState") == "Fight")) and 1 or 0,
		FireLoop = 1,
		RainLoop = run:GetAttribute("Raining") and not below and 1 or 0,
	}
	for name, entry in loops do
		local goal = goals[name] * entry.Full
		entry.Audio.Volume += (goal - entry.Audio.Volume) * math.min(dt * 1.5, 1)
	end
end

-- The Gloom: a bell and a voice, so that nobody loses health there without knowing why -----------

local lines = {}
-- Made early, so that it speaks at once. One after the other: Roblox takes only a few a second
local function say(name, words, after)
	task.delay(after, function()
		local voice = Instance.new("AudioTextToSpeech")
		voice.Name = name
		voice.VoiceId = "1"
		voice.Pitch = -3
		voice.Volume = 1.2
		voice.Text = words
		wire(voice, output)
		voice.Parent = SoundService
		lines[name] = voice
		pcall(voice.LoadAsync, voice)
	end)
end
if not require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	say("GloomIn", "Turn back! The deadly fog is draining your life.", 3)
	say("GloomNear", "Careful. Deadly fog is near.", 6)

	local spoken = {}
	local function speak(name, pause)
		if not lines[name] or os.clock() - (spoken[name] or -1000) < pause then
			return
		end
		spoken[name] = os.clock()
		for other, voice in lines do
			if other ~= name then
				voice:Pause()
			end
		end
		lines[name].TimePosition = 0
		lines[name]:Play()
	end
	local before, bell = 0, 0
	player:GetAttributeChangedSignal("Gloom"):Connect(function()
		local zone = player:GetAttribute("Gloom")
		if zone == 1 and before == 0 and os.clock() - (spoken.GloomNear or -1000) >= 25 then
			play("gloomNear")
			speak("GloomNear", 25)
		elseif zone == 2 then
			speak("GloomIn", 4)
		end
		before = zone
	end)
	local hungry = 0
	player:GetAttributeChangedSignal("Hungry"):Connect(function()
		local stage = player:GetAttribute("Hungry") or 0
		if stage > hungry then
			play("stomach")
		end
		hungry = stage
	end)
	RunService.Heartbeat:Connect(function()
		if player:GetAttribute("Gloom") == 2 and os.clock() - bell > 2 then
			bell = os.clock()
			play("gloomHurt")
			speak("GloomIn", 9)
		end
	end)
end

-- Creatures -------------------------------------------------------------------

local KINDS = { HollowKing = "King", Oathbroken = "Raider", Wolf = "Wolf", AlphaWolf = "Wolf", RedAlpha = "Wolf", Bear = "Wolf", Boar = "Boar", Spider = "Spider", Rook = "Rook", Gargoyle = "Gargoyle", Goblin = "Goblin", Orc = "Orc" }
local STRIKES = { King = "kingSwing", Raider = "swing", Wolf = "wolfSnarl", Goblin = "goblinSnarl", Orc = "orcSwing", Boar = "boarGrunt", Spider = "spiderHiss", Rook = "rookCaw", Gargoyle = "stoneGrowl" }
local CALLS = { Wolf = "wolfGrowl", Goblin = "goblinChatter", Orc = "orcGrunt", Boar = "boarGrunt", Spider = "spiderHiss", Rook = "rookCaw", Gargoyle = "stoneGrowl" }
local STEPS = { Gargoyle = { "orcStep", 5.5 }, Raider = { "raiderStep", 8 }, Orc = { "orcStep", 6.5 } } -- sound, studs
local voices = {}

-- The body can reach this client after the model, or leave and come back when it is
-- far away. So PrimaryPart is looked up each time.
local function addVoice(model)
	local kind = KINDS[model.Name]
	if not kind then
		return
	end
	local voice = { Kind = kind, Next = 0, Stride = 0, Links = {} }
	voices[model] = voice
	local function on(attribute, callback)
		table.insert(voice.Links, model:GetAttributeChangedSignal(attribute):Connect(callback))
	end
	on("Attack", function()
		play(STRIKES[kind], model.PrimaryPart)
	end)
	on("Hunting", function()
		if model:GetAttribute("Hunting") then
			voice.Next = os.clock() + rng:NextNumber(3, 6)
			play(CALLS[kind] or "wolfGrowl", model.PrimaryPart)
		end
	end)
end

local function breathe(voice, root)
	if voice.Breath and voice.Breath:IsDescendantOf(workspace) then
		return
	end
	local audio, last = source(Sounds.KingLoop, root, true)
	audio.Name = "KingBreath"
	audio.Looping = true
	wire(last, emitterIn(root, Sounds.KingLoop.Reach))
	audio:Play()
	voice.Breath = audio
end

CollectionService:GetInstanceAddedSignal("Rig"):Connect(addVoice)
CollectionService:GetInstanceRemovedSignal("Rig"):Connect(function(model)
	local voice = voices[model]
	if voice then
		for _, link in voice.Links do
			link:Disconnect()
		end
		voices[model] = nil
	end
end)
for _, model in CollectionService:GetTagged("Rig") do
	addVoice(model)
end

local function updateVoice(model, voice, root, dt)
	local now = os.clock()
	local steps = STEPS[voice.Kind]
	if steps then
		local velocity = root.AssemblyLinearVelocity
		voice.Stride += Vector2.new(velocity.X, velocity.Z).Magnitude * dt
		if voice.Stride > steps[2] then
			voice.Stride = rng:NextNumber(0, 1.5)
			play(steps[1], root)
		end
		if voice.Kind == "Raider" then
			return
		end
	end
	if voice.Kind == "King" then
		breathe(voice, root)
	end
	if now < voice.Next then
		return
	end
	if voice.Kind == "King" then
		voice.Next = now + rng:NextNumber(2, 4)
		play("kingMail", root)
	elseif model:GetAttribute("Hunting") then
		voice.Next = now + rng:NextNumber(3.5, 7)
		play(CALLS[voice.Kind] or "wolfGrowl", root)
	end
end

local function updateVoices(dt)
	for model, voice in voices do
		if model.PrimaryPart then
			updateVoice(model, voice, model.PrimaryPart, dt)
		end
	end
end

-- Something calls out in the dark, now and then
task.spawn(function()
	while true do
		task.wait(rng:NextNumber(14, 32))
		if run:GetAttribute("Phase") == "Night" and (run:GetAttribute("FalseDawn") or "") == "" then
			local angle = rng:NextNumber(0, math.pi * 2)
			local offset = Vector3.new(math.cos(angle) * 70, 12, math.sin(angle) * 70)
			play(rng:NextNumber() < 0.65 and "owl" or "howl", workspace.CurrentCamera.CFrame.Position + offset)
		end
	end
end)

RunService.PreRender:Connect(function(dt)
	updateLoops(dt)
	updateVoices(dt)
end)
