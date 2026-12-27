-- The villagers in the lobby: they dance, play, tell stories, court each other and talk to players.
-- Every client plays its own show. Villagers.luau builds them. Made by Antigravity.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local PI = math.pi
local TAU = PI * 2
local RAD = math.rad
local SIN = math.sin
local COS = math.cos
local ATAN2 = math.atan2
local ABS = math.abs
local MAX = math.max
local MIN = math.min
local CLAMP = math.clamp
local EXP = math.exp
local SQRT = math.sqrt
local CF_ID = CFrame.identity

local BEAT_BPS = 112 / 60
local BEAT_OMEGA = BEAT_BPS * TAU
local CULL_DIST_SQ = 90 * 90
local SPEECH_DIST_SQ = 60 * 60
local GREET_ENTER_SQ = 9 * 9
local GREET_EXIT_SQ = 10.5 * 10.5
local AMBIENT_COOLDOWN = 5.0
local PLAYER_COOLDOWN = 25.0

-- Animation specs: id, looped, priority
local ANIM_SPECS = {
	idle = { id = "rbxassetid://507766388", looped = true, priority = Enum.AnimationPriority.Idle },
	walk = { id = "rbxassetid://507777826", looped = true, priority = Enum.AnimationPriority.Movement },
	run = { id = "rbxassetid://507767714", looped = true, priority = Enum.AnimationPriority.Movement },
	sit = { id = "rbxassetid://2506281703", looped = true, priority = Enum.AnimationPriority.Core },
	wave = { id = "rbxassetid://507770239", looped = false, priority = Enum.AnimationPriority.Action },
	point = { id = "rbxassetid://507770453", looped = false, priority = Enum.AnimationPriority.Action },
	laugh = { id = "rbxassetid://507770818", looped = false, priority = Enum.AnimationPriority.Action },
	cheer = { id = "rbxassetid://507770677", looped = false, priority = Enum.AnimationPriority.Action },
	danceA = { id = "rbxassetid://507771019", looped = true, priority = Enum.AnimationPriority.Action },
	danceB = { id = "rbxassetid://507776043", looped = true, priority = Enum.AnimationPriority.Action },
	danceC = { id = "rbxassetid://507777268", looped = true, priority = Enum.AnimationPriority.Action },
}

local ANIM_OBJECTS = {}
for key, spec in ANIM_SPECS do
	local anim = Instance.new("Animation")
	anim.AnimationId = spec.id
	ANIM_OBJECTS[key] = anim
end

local JOINT_NAMES = {
	"RightShoulder",
	"LeftShoulder",
	"RightElbow",
	"LeftElbow",
	"Neck",
	"Waist",
	"Root",
	"RightAnkle",
}

local CAN_GREET = {
	Wooer = true,
	Maiden = true,
	Storyteller = true,
	Listener = true,
	Merchant = true,
	Cook = true,
	Guard = true,
	Stroller = true,
	Lamplighter = true,
}

local ROLE_FAMILY = {
	Dancer = "Dancer",
	Lute = "Music",
	Drum = "Music",
	Flute = "Music",
	Wooer = "Romance",
	Maiden = "Romance",
	Storyteller = "Story",
	Listener = "Story",
	Runner = "Runner",
}

-- True gameplay tips (exact facts only)
local TIPS = {
	"Feed the fire so light and walls grow!",
	"Every 15 nights, the Oathbroken raid.",
	"Goblins love gold and rob the stockpile!",
	"Smithy: 2 ore and 1 coal melt into 1 bar.",
	"Pump the bellows together to melt faster!",
	"Hit hot bars! Every 4th gives a free bar.",
	"Copper is in mid-woods, gold is far out.",
	"Enter the house and sleep to pass night.",
	"A friend can lift you with a bandage.",
	"The ballista is stronger with two!",
	"First on a wagon picks 1 to 5 riders.",
	"Remember this: the King hates light!",
}

-- What each of them says to a player who comes close. %s is the player's name
local HELLOS = {
	Wooer = { "Psst, %s! Say something nice about me!", "%s, do my hands shake? Be honest!", "Wish me luck, %s!" },
	Maiden = { "He picked that flower himself, %s!", "Shh, %s! He thinks I did not notice.", "Do you like my dress, %s?" },
	Merchant = { "Come closer, %s! Look at this shine!", "For you, %s? The best I have!", "%s! Good boots win long nights!" },
	Cook = { "Hungry, %s? The stew is warm!", "%s, taste this! Too much salt?", "Eat first, %s. Then be brave!" },
	Guard = { "Halt! Oh, it is you, %s. Go on!", "Welcome to the camp, %s!", "Stay close to the light, %s!" },
	Storyteller = { "Sit down, %s! The best part comes now!", "%s! You could be in my next story!" },
	Listener = { "Shh, %s! It gets exciting!", "%s, are you a real hero?" },
	Stroller = { "Good evening, %s!", "Lovely night for a walk, %s!", "%s! Have you danced yet?" },
	Lamplighter = { "Mind the lamp, %s!", "Light for you, %s!" },
}

local DANCER_LINES = {
	{
		{ slot = 1, text = "Watch my fancy footwork!" },
		{ slot = 2, text = "Hey, that was my toe!" },
		{ slot = 1, text = "Oops! Spin with me now!" },
		{ slot = 2, text = "Look at us go, round and round!" },
		{ slot = 1, text = "Do not get dizzy yet!" },
		{ slot = 2, text = "Too late, the floor is moving!" },
	},
	{
		{ slot = 1, text = "One, two, three, step!" },
		{ slot = 2, text = "You count fast! Slow down!" },
		{ slot = 1, text = "Ready for the big spin?" },
		{ slot = 2, text = "Only if you catch my hand!" },
		{ slot = 1, text = "Best dance of the whole week!" },
		{ slot = 2, text = "Wait till you see my bow!" },
	},
	{
		{ slot = 1, text = "I love this upbeat tune!" },
		{ slot = 2, text = "My boots were made to dance!" },
		{ slot = 1, text = "Here comes the big turn!" },
		{ slot = 2, text = "Whee! Almost lost my hat!" },
		{ slot = 1, text = "Clap along with the beat!" },
		{ slot = 2, text = "We make a great team!" },
	},
}

local MUSIC_LINES = {
	{ role = "Lute", text = "Keep the beat steady, friends!" },
	{ role = "Lute", text = "Any wishes? I know three songs!" },
	{ role = "Lute", text = "They can hear me from the woods!" },
	{ role = "Lute", text = "My strings are singing tonight!" },
	{ role = "Lute", text = "Wait, was that a wrong note?" },
	{ role = "Lute", text = "Louder, then nobody will notice!" },
}

local WOOER_OFFERS = {
	"I picked this flower. Wait, is it a weed?",
	"Your eyes shine like shiny... copper!",
	"I practiced this line all morning!",
	"Look! A flower almost as nice as you!",
	"Um, hello! I forgot what to say...",
	"Do you like flowers? I brought one!",
}

local MAIDEN_YES = {
	"Haha, you are funny! Thank you!",
	"Aww, a daisy! That is so sweet!",
	"You remembered! It suits my hair!",
	"Silly! Put it right here for me!",
}

local MAIDEN_NO = {
	"Haha, no thank you, maybe next time!",
	"You dropped half the petals already!",
	"Try again when you stop blushing!",
}

local WOOER_SIGHS = {
	"Oh dear... I will think of a better line!",
	"Sigh... at least she smiled at me!",
	"Okay, plan B! Just need a fresh flower.",
}

local STORY_LINES = {
	{ role = "Storyteller", text = "Then the giant goblin sneezed!" },
	{ role = "Listener", text = "Whoa! Did his hat fly off?" },
	{ role = "Storyteller", text = "Right into a pot of warm soup!" },
	{ role = "Listener", text = "Ew! Nobody ate that, right?" },
	{ role = "Storyteller", text = "Deep in the dark, a light blinked!" },
	{ role = "Listener", text = "Ooh! Was it a friendly owl?" },
	{ role = "Storyteller", text = "No, a fox carrying three loaves!" },
	{ role = "Listener", text = "Haha! What a sneaky little fox!" },
}

local MERCHANT_LINES = {
	"Fresh goods! Shiny pots and pans!",
	"Best boots in the whole village!",
	"Step right up! Look at this shine!",
	"Warm cloaks! No holes, I promise!",
	"Fine ropes and sturdy lanterns here!",
	"Only the finest wares for brave folk!",
}

local COOK_LINES = {
	"Mmm, needs just one more pinch!",
	"Hot stew! Come grab a warm bowl!",
	"Stir, stir, do not let it stick!",
	"Who stole my tasting spoon again?",
	"Smells so good, even I am hungry!",
	"Come eat before it gets cold!",
}

local GUARD_LINES = {
	"All quiet on the village gate.",
	"*Yawn* Standing tall is tiring work.",
	"Left is clear... right is clear...",
	"No goblins sneaking past my eyes!",
	"My boots are shiny, my watch is long.",
	"Keep safe out there, friend!",
}

local RUNNER_LINES = {
	{ slot = 1, text = "Haha! You cannot catch me!" },
	{ slot = 2, text = "Hey! Wait up, fast legs!" },
	{ slot = 1, text = "Now I am chasing you! Tag!" },
	{ slot = 2, text = "Run! Run! Do not look back!" },
	{ slot = 1, text = "Bet I can beat you round twice!" },
	{ slot = 2, text = "No fair, you started early!" },
}

local STROLLER_LINES = {
	{
		"What a lovely breeze today!",
		"Oh, hello there! Fine day, yes?",
		"My legs needed a good stretch.",
		"Everything looks so peaceful here.",
		"Did you see the clouds? Like sheep!",
		"Slow and steady sees the whole town.",
	},
	{
		"Just taking a gentle walk around.",
		"Ah, smell that stew from the cook!",
		"I could listen to that music all day.",
		"Nice weather for a quiet stroll.",
		"Always good to wave at neighbors!",
		"One step, two steps, enjoy the view.",
	},
}

local LAMPLIGHTER_LINES = {
	"Every lamp needs a careful touch.",
	"Bright and steady for the evening!",
	"Up goes the flame, warm and bright!",
	"Keep the dark away, one lamp at a time.",
	"Aha, this wick was leaning crooked!",
	"On to the next lamp down the lane!",
}

local Greek = require(ReplicatedStorage:WaitForChild("Greek"))
local function inLanguage(line)
	return ReplicatedStorage:GetAttribute("Language") == "el" and Greek.Lines[line] or line
end

local localPlayer = Players.LocalPlayer
local lobby = Workspace:WaitForChild("Lobby")
local villagersFolder = lobby:WaitForChild("Villagers")

local villagers = {}
local groups = {}
local groupOrder = {}
local dancerGroupCount = 0
local strollerGroupCount = 0
local lastAmbientSpeech = -10
local tipCursor = 1

local function wrapAngle(a)
	return (a + PI) % TAU - PI
end

local function lerpAngle(a, b, t)
	return a + wrapAngle(b - a) * t
end

local function smoothstep(t)
	local x = CLAMP(t, 0, 1)
	return x * x * (3 - 2 * x)
end

local function yawFromCFrame(cf)
	local lv = cf.LookVector
	return ATAN2(-lv.X, -lv.Z)
end

local function circlePoint(centre, radius, angle, y)
	return Vector3.new(centre.X + SIN(angle) * radius, y, centre.Z - COS(angle) * radius)
end

local function findJoint(model, name)
	local inst = model:FindFirstChild(name, true)
	if inst and (inst:IsA("Motor6D") or inst:IsA("AnimationConstraint")) then
		return inst
	end
	for _, desc in model:GetDescendants() do
		if desc.Name == name and (desc:IsA("Motor6D") or desc:IsA("AnimationConstraint")) then
			return desc
		end
	end
	return nil
end

local function setPartVisible(obj, visible)
	if not obj then
		return
	end
	local t = visible and 0 or 1
	if obj:IsA("BasePart") then
		obj.Transparency = t
	end
	for _, desc in obj:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.Transparency = t
		end
	end
end

local function getTrack(v, name)
	local cached = v.tracks[name]
	if cached ~= nil then
		return cached or nil
	end
	local animObj = ANIM_OBJECTS[name]
	local spec = ANIM_SPECS[name]
	if not animObj or not spec or not v.animator then
		v.tracks[name] = false
		return nil
	end
	local ok, track = pcall(v.animator.LoadAnimation, v.animator, animObj)
	if not ok or not track then
		v.tracks[name] = false
		return nil
	end
	track.Looped = spec.looped
	track.Priority = spec.priority
	v.tracks[name] = track
	return track
end

local function setBaseAnim(v, name, fade)
	if v.baseAnim == name then
		return
	end
	if v.baseTrack and v.baseTrack.IsPlaying then
		v.baseTrack:Stop(fade or 0.25)
	end
	v.baseAnim = name
	local track = getTrack(v, name)
	v.baseTrack = track
	if track then
		track:Play(fade or 0.25)
	end
end

local function playOneShot(v, name, fade)
	local track = getTrack(v, name)
	if track and not track.IsPlaying then
		track:Play(fade or 0.15)
	end
end

local function blendJoint(joint, targetCF, weight)
	if not joint or weight <= 0.001 then
		return
	end
	if weight >= 0.999 then
		joint.Transform = targetCF
	else
		joint.Transform = joint.Transform:Lerp(targetCF, weight)
	end
end

local function armPose(rx, ry, rz)
	return CFrame.fromEulerAnglesYXZ(rx, ry, rz)
end

local function getPlayerPos()
	local char = localPlayer and localPlayer.Character
	if char then
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			return root.Position
		end
	end
	return nil
end

local function canHearAt(pos, playerPos)
	if not playerPos then
		return false
	end
	local dx = pos.X - playerPos.X
	local dy = pos.Y - playerPos.Y
	local dz = pos.Z - playerPos.Z
	return (dx * dx + dy * dy + dz * dz) <= SPEECH_DIST_SQ
end

local function sayLine(v, text, now, playerPos, isForPlayer)
	if not v.head or not text then
		return false
	end
	if not canHearAt(v.pos, playerPos) then
		return false
	end
	if not isForPlayer then
		if (now - lastAmbientSpeech) < AMBIENT_COOLDOWN then
			return false
		end
		lastAmbientSpeech = now
	end
	pcall(TextChatService.DisplayBubble, TextChatService, v.head, inLanguage(text))
	return true
end

local function makeGreeting(v)
	local name = (localPlayer and localPlayer.DisplayName) or ""
	if name == "" then
		name = "friend"
	end
	-- Alternate between greetings with name and true game tips
	v.greetCount += 1
	if v.greetCount % 2 == 1 then
		local lines = HELLOS[v.role]
		local line = lines[((v.greetCount - 1) / 2 + v.slot) % #lines + 1]
		return (inLanguage(line):gsub("%%s", function()
			return name
		end))
	end
	local tip = TIPS[tipCursor]
	tipCursor = (tipCursor % #TIPS) + 1
	return tip
end

local function parseStops(str)
	local list = {}
	if type(str) == "string" then
		for token in string.gmatch(str, "[^,%s]+") do
			local num = tonumber(token)
			if num then
				table.insert(list, RAD(num))
			end
		end
	end
	return list
end

local function initDancerGroup(group)
	local m1 = group.members[1]
	local m2 = group.members[2]
	if not m1 then
		return
	end
	if not group.dancerIndex then
		dancerGroupCount += 1
		group.dancerIndex = dancerGroupCount
		group.danceCycleOffset = (dancerGroupCount - 1) * 6.8
	end
	local centre = m1.centre or (m2 and m2.centre) or m1.home.Position
	group.centre = centre
	if m2 then
		local p1 = m1.home.Position
		local p2 = m2.home.Position
		local midX = (p1.X + p2.X) * 0.5
		local midZ = (p1.Z + p2.Z) * 0.5
		local dx = midX - centre.X
		local dz = midZ - centre.Z
		group.orbitRadius = SQRT(dx * dx + dz * dz)
		group.orbitAngle0 = ATAN2(dx, -dz)
		local pdx = p2.X - p1.X
		local pdz = p2.Z - p1.Z
		group.pairRadius = CLAMP(SQRT(pdx * pdx + pdz * pdz) * 0.5, 1.5, 2.5)
		group.pairAngle0 = ATAN2(pdz, pdx)
	else
		local p1 = m1.home.Position
		local dx = p1.X - centre.X
		local dz = p1.Z - centre.Z
		group.orbitRadius = SQRT(dx * dx + dz * dz)
		group.orbitAngle0 = ATAN2(dx, -dz)
		group.pairRadius = 1.9
		group.pairAngle0 = 0
	end
	local bankIdx = ((group.dancerIndex - 1) % #DANCER_LINES) + 1
	group.lines = DANCER_LINES[bankIdx]
end

local function getOrCreateGroup(role, groupNum, fallbackId)
	local family = ROLE_FAMILY[role] or role
	local key = family .. ":" .. tostring(groupNum or fallbackId)
	local g = groups[key]
	if g then
		return g
	end
	g = {
		key = key,
		family = family,
		members = {},
		lineIndex = 1,
		nextSpeakTime = 2 + (#groupOrder % 5) * 1.4,
		-- Romance state
		romanceState = "Breathing",
		romanceTimer = 0,
		romanceYes = true,
		wooerOfferIdx = 1,
		maidenYesIdx = 1,
		maidenNoIdx = 1,
		wooerSighIdx = 1,
		-- Runner state
		runnerAngle1 = 0,
		runnerAngle2 = -0.45,
		runnerDir = 1,
		runnerSwitchTimer = 9,
		runnerTurnPause = 0,
		-- Story state
		storyTimer = 0,
	}
	if family == "Music" then
		g.lines = MUSIC_LINES
	elseif family == "Story" then
		g.lines = STORY_LINES
	elseif family == "Runner" then
		g.lines = RUNNER_LINES
	elseif role == "Merchant" then
		g.lines = MERCHANT_LINES
	elseif role == "Cook" then
		g.lines = COOK_LINES
	elseif role == "Guard" then
		g.lines = GUARD_LINES
	elseif role == "Stroller" then
		strollerGroupCount += 1
		g.lines = STROLLER_LINES[((strollerGroupCount - 1) % #STROLLER_LINES) + 1]
	elseif role == "Lamplighter" then
		g.lines = LAMPLIGHTER_LINES
	end
	groups[key] = g
	table.insert(groupOrder, g)
	return g
end

local function registerVillager(model)
	if not model:IsA("Model") then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 15)
	local humanoid = model:WaitForChild("Humanoid", 15)
	if not root or not humanoid or not model.Parent then
		return
	end
	local animator = humanoid:WaitForChild("Animator", 15)
	if not animator or not model.Parent then
		return
	end

	local role = model:GetAttribute("Role") or "Stroller"
	local groupNum = model:GetAttribute("Group")
	local slot = model:GetAttribute("Slot") or 1
	local home = model:GetAttribute("Home")
	if typeof(home) ~= "CFrame" then
		home = root.CFrame
	end
	local centre = model:GetAttribute("Centre")
	local radius = model:GetAttribute("Radius")

	local joints = {}
	for _, jName in JOINT_NAMES do
		joints[jName] = findJoint(model, jName)
	end

	local homeYaw = yawFromCFrame(home)
	local v = {
		model = model,
		root = root,
		head = model:FindFirstChild("Head"),
		animator = animator,
		joints = joints,
		tracks = {},
		baseAnim = nil,
		baseTrack = nil,
		role = role,
		slot = slot,
		home = home,
		homeY = home.Position.Y,
		homeYaw = homeYaw,
		pos = home.Position,
		yaw = homeYaw,
		centre = centre,
		radius = radius,
		-- Stroller arc
		fromRad = RAD(model:GetAttribute("From") or 0),
		toRad = RAD(model:GetAttribute("To") or 0),
		arcAngle = RAD(model:GetAttribute("From") or 0),
		arcDir = 1,
		pauseTimer = 0,
		nextPauseTimer = 5 + (slot % 3) * 1.5,
		-- Lamplighter stops
		stops = parseStops(model:GetAttribute("Stops")),
		stopIdx = 1,
		stopDir = 1,
		lampTimer = 0,
		-- Romance parts
		flower = (role == "Wooer") and model:FindFirstChild("Flower", true) or nil,
		hairFlower = (role == "Maiden") and model:FindFirstChild("HairFlower", true) or nil,
		-- Interaction & timers
		interacting = false,
		lastPlayerSpeech = -PLAYER_COOLDOWN,
		greetCount = 0,
		saluteStart = -10,
		headBlend = 0,
		headYaw = 0,
		headPitch = 0,
		timer = (slot - 1) * 1.7,
		alive = true,
	}

	-- Compute initial circle angle or Lamplighter radius when needed
	if centre and (not radius) and role == "Lamplighter" then
		local dx = home.Position.X - centre.X
		local dz = home.Position.Z - centre.Z
		v.radius = SQRT(dx * dx + dz * dz)
	end
	if role == "Stroller" and centre and radius then
		local dx = home.Position.X - centre.X
		local dz = home.Position.Z - centre.Z
		v.arcAngle = ATAN2(dx, -dz)
	end
	if role == "Wooer" then
		setPartVisible(v.flower, true)
	elseif role == "Maiden" then
		setPartVisible(v.hairFlower, false)
	end

	local group = getOrCreateGroup(role, groupNum, model)
	v.group = group
	table.insert(group.members, v)
	table.sort(group.members, function(a, b)
		return a.slot < b.slot
	end)

	if role == "Dancer" then
		initDancerGroup(group)
		setBaseAnim(v, "idle", 0.1)
	elseif role == "Runner" then
		if centre and radius and #group.members == 1 then
			local dx = home.Position.X - centre.X
			local dz = home.Position.Z - centre.Z
			local startA = ATAN2(dx, -dz)
			group.runnerAngle1 = startA
			group.runnerAngle2 = startA - 0.45
		end
		setBaseAnim(v, "run", 0.1)
	elseif role == "Storyteller" or role == "Listener" then
		setBaseAnim(v, "sit", 0.1)
	else
		setBaseAnim(v, "idle", 0.1)
	end

	table.insert(villagers, v)
end

local function removeVillager(model)
	for i = #villagers, 1, -1 do
		local v = villagers[i]
		if v.model == model then
			v.alive = false
			table.remove(villagers, i)
			local members = v.group and v.group.members
			if members then
				for j = #members, 1, -1 do
					if members[j] == v then
						table.remove(members, j)
					end
				end
			end
			break
		end
	end
end

for _, child in villagersFolder:GetChildren() do
	task.spawn(registerVillager, child)
end
villagersFolder.ChildAdded:Connect(function(child)
	task.spawn(registerVillager, child)
end)
villagersFolder.ChildRemoved:Connect(removeVillager)

-- Update group state machines once per frame
local function updateGroups(t, dt, now, playerPos)
	for _, g in groupOrder do
		if #g.members == 0 then
			continue
		end

		if g.family == "Dancer" and g.centre then
			-- 4 phases: 8s HoldHands, 3.2s SpinUnder, 6s ApartDance, 2.2s Bow
			local cycle = 19.4
			local localT = (t + (g.danceCycleOffset or 0)) % cycle
			local orbitA = (g.orbitAngle0 or 0) + t * 0.22
			local midPos = circlePoint(g.centre, g.orbitRadius or 0, orbitA, 0)
			local pairR = g.pairRadius or 1.9
			local basePairA = g.pairAngle0 or 0

			g.danceMidX = midPos.X
			g.danceMidZ = midPos.Z
			g.danceBeatBounce = ABS(SIN(t * BEAT_OMEGA * 0.5)) * 0.08

			if localT < 8.0 then
				g.dancePhase = "HoldHands"
				g.dancePhaseT = localT / 8.0
				g.danceSep = pairR * 0.85
				g.dancePairA = basePairA + localT * 0.55
				g.danceSpinExtra = 0
			elseif localT < 11.2 then
				local p = (localT - 8.0) / 3.2
				g.dancePhase = "SpinUnder"
				g.dancePhaseT = p
				g.danceSep = pairR * 0.9
				g.dancePairA = basePairA + 8.0 * 0.55 + p * 0.4
				g.danceSpinExtra = smoothstep(p) * TAU
			elseif localT < 17.2 then
				local p = (localT - 11.2) / 6.0
				g.dancePhase = "ApartDance"
				g.dancePhaseT = p
				local apartBlend = SIN(CLAMP(p, 0, 1) * PI)
				g.danceSep = pairR * (0.9 + 0.55 * apartBlend)
				g.dancePairA = basePairA + 8.0 * 0.55 + 0.4
				g.danceSpinExtra = 0
				-- Pick a dance animation per cycle
				local animIdx = (math.floor((t + (g.danceCycleOffset or 0)) / cycle) % 3) + 1
				g.danceAnimName = (animIdx == 1 and "danceA") or (animIdx == 2 and "danceB") or "danceC"
			else
				local p = (localT - 17.2) / 2.2
				g.dancePhase = "Bow"
				g.dancePhaseT = p
				g.danceSep = pairR * 0.95
				g.dancePairA = basePairA + 8.0 * 0.55 + 0.4
				g.danceSpinExtra = 0
			end

		elseif g.family == "Romance" then
			g.romanceTimer += dt
			local wooer = nil
			local maiden = nil
			for _, m in g.members do
				if m.role == "Wooer" then
					wooer = m
				elseif m.role == "Maiden" then
					maiden = m
				end
			end
			local st = g.romanceState
			if st == "Breathing" and g.romanceTimer >= 2.2 then
				g.romanceState = "Offering"
				g.romanceTimer = 0
				if wooer then
					setPartVisible(wooer.flower, true)
					if not wooer.interacting then
						local line = WOOER_OFFERS[g.wooerOfferIdx]
						g.wooerOfferIdx = (g.wooerOfferIdx % #WOOER_OFFERS) + 1
						sayLine(wooer, line, now, playerPos, false)
					end
				end
				if maiden then
					setPartVisible(maiden.hairFlower, false)
				end
			elseif st == "Offering" and g.romanceTimer >= 3.2 then
				g.romanceYes = (g.wooerOfferIdx % 3 ~= 0)
				if g.romanceYes then
					g.romanceState = "Accepting"
					if maiden then
						playOneShot(maiden, "laugh", 0.2)
						if not maiden.interacting then
							local line = MAIDEN_YES[g.maidenYesIdx]
							g.maidenYesIdx = (g.maidenYesIdx % #MAIDEN_YES) + 1
							sayLine(maiden, line, now, playerPos, false)
						end
					end
				else
					g.romanceState = "Refusing"
					if maiden and not maiden.interacting then
						local line = MAIDEN_NO[g.maidenNoIdx]
						g.maidenNoIdx = (g.maidenNoIdx % #MAIDEN_NO) + 1
						sayLine(maiden, line, now, playerPos, false)
					end
				end
				g.romanceTimer = 0
			elseif st == "Accepting" then
				if g.romanceTimer >= 1.2 and wooer and maiden then
					setPartVisible(wooer.flower, false)
					setPartVisible(maiden.hairFlower, true)
				end
				if g.romanceTimer >= 2.8 then
					g.romanceState = "Swaying"
					g.romanceTimer = 0
					if wooer then
						playOneShot(wooer, "cheer", 0.2)
					end
				end
			elseif st == "Swaying" and g.romanceTimer >= 5.0 then
				g.romanceState = "FindFlower"
				g.romanceTimer = 0
			elseif st == "FindFlower" and g.romanceTimer >= 2.4 then
				g.romanceState = "Breathing"
				g.romanceTimer = 0
				if wooer then
					setPartVisible(wooer.flower, true)
				end
				if maiden then
					setPartVisible(maiden.hairFlower, false)
				end
			elseif st == "Refusing" and g.romanceTimer >= 2.8 then
				g.romanceState = "Sighing"
				g.romanceTimer = 0
				if wooer and not wooer.interacting then
					local line = WOOER_SIGHS[g.wooerSighIdx]
					g.wooerSighIdx = (g.wooerSighIdx % #WOOER_SIGHS) + 1
					sayLine(wooer, line, now, playerPos, false)
				end
			elseif st == "Sighing" and g.romanceTimer >= 3.0 then
				g.romanceState = "Breathing"
				g.romanceTimer = 0
			end

		elseif g.family == "Runner" then
			local m1 = g.members[1]
			local r = (m1 and m1.radius) or 10
			local angSpeed = 13.5 / MAX(r, 2)
			g.runnerSwitchTimer -= dt
			if g.runnerSwitchTimer <= 0 then
				g.runnerDir = -g.runnerDir
				g.runnerSwitchTimer = 8.5
				g.runnerTurnPause = 0.45
			end
			if g.runnerTurnPause > 0 then
				g.runnerTurnPause = MAX(0, g.runnerTurnPause - dt)
			end
			local speedScale = 1 - (g.runnerTurnPause / 0.45) * 0.7
			local dA = g.runnerDir * angSpeed * speedScale * dt
			g.runnerAngle1 += dA
			g.runnerAngle2 += dA

		elseif g.family == "Story" then
			g.storyTimer = (g.storyTimer + dt) % 14.5
		end
	end
end

local function updateDancer(v, t, dt, alphaBody)
	local g = v.group
	if not g or not g.danceMidX then
		return
	end
	local pairA = g.dancePairA or 0
	local sep = g.danceSep or 1.8
	local side = (v.slot == 1) and -1 or 1
	local offX = COS(pairA) * sep * side
	local offZ = SIN(pairA) * sep * side
	local targetX = g.danceMidX + offX
	local targetZ = g.danceMidZ + offZ
	local facePartnerYaw = ATAN2(offX, offZ)
	local phase = g.dancePhase
	local j = v.joints

	if phase == "HoldHands" then
		setBaseAnim(v, "idle", 0.25)
		v.yaw = lerpAngle(v.yaw, facePartnerYaw, alphaBody)
		blendJoint(j.Root, CFrame.new(0, g.danceBeatBounce, 0), 0.7)
		blendJoint(j.RightShoulder, armPose(RAD(68), RAD(14), RAD(4)), 0.9)
		blendJoint(j.RightElbow, CFrame.Angles(RAD(26), 0, 0), 0.9)
		blendJoint(j.LeftShoulder, armPose(RAD(68), RAD(-14), RAD(-4)), 0.9)
		blendJoint(j.LeftElbow, CFrame.Angles(RAD(26), 0, 0), 0.9)
	elseif phase == "SpinUnder" then
		setBaseAnim(v, "idle", 0.2)
		if v.slot == 1 then
			v.yaw = lerpAngle(v.yaw, facePartnerYaw, alphaBody)
			blendJoint(j.RightShoulder, armPose(RAD(148), RAD(12), RAD(14)), 0.9)
			blendJoint(j.RightElbow, CFrame.Angles(RAD(22), 0, 0), 0.9)
		else
			v.yaw = lerpAngle(v.yaw, facePartnerYaw + (g.danceSpinExtra or 0), 0.35)
			blendJoint(j.LeftShoulder, armPose(RAD(150), RAD(-10), RAD(-10)), 0.9)
			blendJoint(j.LeftElbow, CFrame.Angles(RAD(20), 0, 0), 0.9)
		end
	elseif phase == "ApartDance" then
		setBaseAnim(v, g.danceAnimName or "danceA", 0.25)
		v.yaw = lerpAngle(v.yaw, facePartnerYaw, alphaBody)
		-- Periodic rhythmic claps on beats
		local beatFrac = (t * BEAT_BPS) % 4
		if beatFrac >= 2.0 then
			local clapOpen = ABS(SIN(t * BEAT_OMEGA)) * 18
			blendJoint(j.RightShoulder, armPose(RAD(65), RAD(35 - clapOpen), 0), 0.85)
			blendJoint(j.RightElbow, CFrame.Angles(RAD(60), 0, 0), 0.85)
			blendJoint(j.LeftShoulder, armPose(RAD(65), RAD(-35 + clapOpen), 0), 0.85)
			blendJoint(j.LeftElbow, CFrame.Angles(RAD(60), 0, 0), 0.85)
		end
	else
		-- Bow
		setBaseAnim(v, "idle", 0.2)
		v.yaw = lerpAngle(v.yaw, facePartnerYaw, alphaBody)
		local bowAmt = SIN(CLAMP(g.dancePhaseT or 0, 0, 1) * PI)
		blendJoint(j.Root, CFrame.Angles(RAD(-24 * bowAmt), 0, 0), 0.95)
		blendJoint(j.Waist, CFrame.Angles(RAD(-18 * bowAmt), 0, 0), 0.95)
		blendJoint(j.Neck, CFrame.Angles(RAD(-10 * bowAmt), 0, 0), 0.9)
		blendJoint(j.RightShoulder, armPose(RAD(42 * bowAmt), RAD(45 * bowAmt), 0), 0.9)
		blendJoint(j.RightElbow, CFrame.Angles(RAD(68 * bowAmt), 0, 0), 0.9)
		blendJoint(j.LeftShoulder, armPose(RAD(-12 * bowAmt), 0, RAD(-18 * bowAmt)), 0.9)
	end

	v.pos = Vector3.new(targetX, v.homeY, targetZ)
	v.model:PivotTo(CFrame.new(v.pos) * CFrame.Angles(0, v.yaw, 0))
end

local function updateMusician(v, t)
	local j = v.joints
	local beatWave = SIN(t * BEAT_OMEGA)
	local sway = SIN(t * BEAT_OMEGA * 0.5) * 0.08
	local tap = MAX(0, SIN(t * BEAT_OMEGA * 2)) * 0.25

	-- Subtle beat sway and foot tap
	blendJoint(j.Waist, CFrame.Angles(0, 0, sway), 0.75)
	blendJoint(j.RightAnkle, CFrame.Angles(tap, 0, 0), 0.85)

	-- Sometimes nod toward another bandmate
	local nodCycle = (t + v.slot * 2.1) % 7.5
	if nodCycle < 1.6 then
		local nodYaw = (v.slot == 1 and -0.35 or 0.35) * SIN((nodCycle / 1.6) * PI)
		local nodPitch = -0.14 * ABS(SIN(t * BEAT_OMEGA))
		blendJoint(j.Neck, CFrame.Angles(nodPitch, nodYaw, 0), 0.85)
	else
		blendJoint(j.Neck, CFrame.Angles(-0.08 * ABS(beatWave), 0, 0), 0.6)
	end

	if v.role == "Lute" then
		local strum = SIN(t * BEAT_OMEGA * 2)
		blendJoint(j.LeftShoulder, armPose(RAD(52), RAD(-32), RAD(-10)), 1)
		blendJoint(j.LeftElbow, CFrame.Angles(RAD(68), 0, 0), 1)
		blendJoint(j.RightShoulder, armPose(RAD(46 + strum * 8), RAD(35), 0), 1)
		blendJoint(j.RightElbow, CFrame.Angles(RAD(76 + strum * 20), 0, 0), 1)
	elseif v.role == "Drum" then
		local hitR = MAX(0, SIN(t * BEAT_OMEGA * 2))
		local hitL = MAX(0, -SIN(t * BEAT_OMEGA * 2))
		blendJoint(j.RightShoulder, armPose(RAD(45 + hitR * 16), RAD(20), RAD(12)), 1)
		blendJoint(j.RightElbow, CFrame.Angles(RAD(62 - hitR * 22), 0, 0), 1)
		blendJoint(j.LeftShoulder, armPose(RAD(45 + hitL * 16), RAD(-20), RAD(-12)), 1)
		blendJoint(j.LeftElbow, CFrame.Angles(RAD(62 - hitL * 22), 0, 0), 1)
	elseif v.role == "Flute" then
		local melody = SIN(t * BEAT_OMEGA)
		blendJoint(j.RightShoulder, armPose(RAD(92), RAD(38), RAD(22)), 1)
		blendJoint(j.RightElbow, CFrame.Angles(RAD(96 + melody * 5), 0, 0), 1)
		blendJoint(j.LeftShoulder, armPose(RAD(88), RAD(-12), RAD(-18)), 1)
		blendJoint(j.LeftElbow, CFrame.Angles(RAD(92 - melody * 5), 0, 0), 1)
	end
end

local function updateRomance(v, t)
	local g = v.group
	local j = v.joints
	if not g or v.interacting then
		return
	end
	local st = g.romanceState
	local rt = g.romanceTimer

	if v.role == "Wooer" then
		if st == "Breathing" then
			local breath = SIN(CLAMP(rt / 2.2, 0, 1) * PI)
			blendJoint(j.Waist, CFrame.Angles(RAD(6 * breath), 0, 0), 0.7)
			blendJoint(j.RightShoulder, armPose(RAD(12 * breath), 0, RAD(8 * breath)), 0.7)
		elseif st == "Offering" or st == "Accepting" then
			blendJoint(j.Waist, CFrame.Angles(RAD(-10), 0, 0), 0.85)
			blendJoint(j.RightShoulder, armPose(RAD(78), RAD(8), RAD(4)), 0.95)
			blendJoint(j.RightElbow, CFrame.Angles(RAD(18), 0, 0), 0.95)
		elseif st == "Swaying" then
			local sway = SIN(t * 2.6) * 0.1
			blendJoint(j.Waist, CFrame.Angles(0, 0, sway), 0.8)
		elseif st == "FindFlower" then
			local bend = SIN(CLAMP(rt / 2.4, 0, 1) * PI)
			blendJoint(j.Waist, CFrame.Angles(RAD(-20 * bend), RAD(22 * bend), 0), 0.85)
			blendJoint(j.Neck, CFrame.Angles(RAD(-18 * bend), 0, 0), 0.85)
			blendJoint(j.RightShoulder, armPose(RAD(42 * bend), 0, 0), 0.85)
		elseif st == "Sighing" then
			local sigh = SIN(CLAMP(rt / 3.0, 0, 1) * PI)
			blendJoint(j.Root, CFrame.Angles(RAD(-6 * sigh), 0, 0), 0.85)
			blendJoint(j.Waist, CFrame.Angles(RAD(-12 * sigh), 0, 0), 0.85)
			blendJoint(j.Neck, CFrame.Angles(RAD(-20 * sigh), 0, 0), 0.85)
			blendJoint(j.RightShoulder, armPose(RAD(8), 0, RAD(10 * sigh)), 0.8)
			blendJoint(j.LeftShoulder, armPose(RAD(8), 0, RAD(-10 * sigh)), 0.8)
		end
	elseif v.role == "Maiden" then
		if st == "Accepting" then
			local reach = SIN(CLAMP(rt / 2.0, 0, 1) * PI)
			blendJoint(j.RightShoulder, armPose(RAD(64 * reach), RAD(16 * reach), 0), 0.85)
			blendJoint(j.RightElbow, CFrame.Angles(RAD(28 * reach), 0, 0), 0.85)
		elseif st == "Swaying" then
			local sway = SIN(t * 2.6 + 0.6) * 0.1
			blendJoint(j.Waist, CFrame.Angles(0, 0, sway), 0.8)
			blendJoint(j.Neck, CFrame.Angles(0, 0, sway * 0.8), 0.7)
		elseif st == "Refusing" then
			local shake = SIN(rt * 7.5) * 0.32
			blendJoint(j.Neck, CFrame.Angles(0, shake, 0), 0.9)
			blendJoint(j.RightShoulder, armPose(RAD(52), RAD(18), RAD(10)), 0.85)
			blendJoint(j.RightElbow, CFrame.Angles(RAD(75 + SIN(rt * 8) * 15), 0, 0), 0.85)
		end
	end
end

local function updateStory(v, t)
	local g = v.group
	local j = v.joints
	if not g then
		return
	end
	local st = g.storyTimer

	if v.role == "Storyteller" then
		if st < 6.0 then
			local wave = SIN(t * 3.4)
			blendJoint(j.Waist, CFrame.Angles(RAD(-10), RAD(wave * 16), 0), 0.85)
			blendJoint(j.RightShoulder, armPose(RAD(68 + wave * 30), RAD(-12 + wave * 20), RAD(24)), 0.9)
			blendJoint(j.RightElbow, CFrame.Angles(RAD(38), 0, 0), 0.9)
			blendJoint(j.LeftShoulder, armPose(RAD(62 - wave * 26), RAD(12 - wave * 20), RAD(-24)), 0.9)
			blendJoint(j.LeftElbow, CFrame.Angles(RAD(40), 0, 0), 0.9)
		elseif st < 8.5 then
			local p = smoothstep((st - 6.0) / 1.0)
			blendJoint(j.Waist, CFrame.Angles(RAD(8 * p), 0, 0), 0.9)
			blendJoint(j.RightShoulder, armPose(RAD(125 * p), RAD(-25 * p), RAD(40 * p)), 0.95)
			blendJoint(j.LeftShoulder, armPose(RAD(125 * p), RAD(25 * p), RAD(-40 * p)), 0.95)
		elseif st < 13.5 then
			local bounce = SIN(t * 22) * 0.1
			blendJoint(j.Waist, CFrame.Angles(RAD(10) + bounce, 0, 0), 0.85)
			blendJoint(j.Neck, CFrame.Angles(RAD(14) + bounce, 0, 0), 0.85)
			blendJoint(j.RightShoulder, armPose(RAD(30), 0, RAD(12)), 0.7)
			blendJoint(j.LeftShoulder, armPose(RAD(30), 0, RAD(-12)), 0.7)
		end
	else
		-- Listener
		if st < 6.0 then
			blendJoint(j.Waist, CFrame.Angles(RAD(-18), 0, 0), 0.85)
		elseif st < 10.2 then
			-- Gasp together
			blendJoint(j.Waist, CFrame.Angles(RAD(8), 0, 0), 0.9)
			blendJoint(j.Neck, CFrame.Angles(RAD(10), 0, 0), 0.85)
			blendJoint(j.RightShoulder, armPose(RAD(78), RAD(34), 0), 0.95)
			blendJoint(j.RightElbow, CFrame.Angles(RAD(108), 0, 0), 0.95)
			blendJoint(j.LeftShoulder, armPose(RAD(78), RAD(-34), 0), 0.95)
			blendJoint(j.LeftElbow, CFrame.Angles(RAD(108), 0, 0), 0.95)
		elseif st < 13.5 then
			-- Laugh together
			local bounce = SIN(t * 23) * 0.11
			blendJoint(j.Waist, CFrame.Angles(RAD(8) + bounce, 0, 0), 0.85)
			blendJoint(j.Neck, CFrame.Angles(RAD(16) + bounce, 0, 0), 0.85)
		end
	end
end

local function updateMerchant(v, dt)
	v.timer = (v.timer + dt) % 12.0
	local m = v.timer
	local j = v.joints
	if v.interacting then
		return
	end
	if m < 3.5 then
		-- Call out
		local wave = SIN(m * 6) * 0.12
		blendJoint(j.Waist, CFrame.Angles(RAD(-8), 0, 0), 0.8)
		blendJoint(j.RightShoulder, armPose(RAD(96), RAD(32), RAD(10 + wave * 20)), 0.9)
		blendJoint(j.RightElbow, CFrame.Angles(RAD(112), 0, 0), 0.9)
	elseif m < 7.5 then
		-- Hold things up proudly
		blendJoint(j.RightShoulder, armPose(RAD(86), RAD(18), RAD(8)), 0.9)
		blendJoint(j.RightElbow, CFrame.Angles(RAD(28), 0, 0), 0.9)
		blendJoint(j.LeftShoulder, armPose(RAD(68), RAD(-18), RAD(-8)), 0.9)
		blendJoint(j.LeftElbow, CFrame.Angles(RAD(46), 0, 0), 0.9)
	else
		-- Point at goods
		if m < 8.0 then
			playOneShot(v, "point", 0.2)
		end
		blendJoint(j.Neck, CFrame.Angles(RAD(-12), RAD(-22), 0), 0.7)
	end
end

local function updateCook(v, dt)
	v.timer = (v.timer + dt) % 12.0
	local c = v.timer
	local j = v.joints
	if v.interacting then
		return
	end
	if c < 6.5 then
		-- Stir pot
		local sx = COS(c * 4.2)
		local sz = SIN(c * 4.2)
		blendJoint(j.Waist, CFrame.Angles(RAD(-10), RAD(sx * 6), 0), 0.8)
		blendJoint(j.RightShoulder, armPose(RAD(58 + sz * 8), RAD(22 + sx * 16), RAD(8)), 0.95)
		blendJoint(j.RightElbow, CFrame.Angles(RAD(58 + sz * 10), 0, 0), 0.95)
		blendJoint(j.LeftShoulder, armPose(RAD(42), RAD(-24), RAD(-6)), 0.9)
		blendJoint(j.LeftElbow, CFrame.Angles(RAD(45), 0, 0), 0.9)
	elseif c < 9.0 then
		-- Taste
		local taste = SIN(((c - 6.5) / 2.5) * PI)
		blendJoint(j.RightShoulder, armPose(RAD(82 * taste), RAD(32 * taste), RAD(10 * taste)), 0.95)
		blendJoint(j.RightElbow, CFrame.Angles(RAD(115 * taste), 0, 0), 0.95)
		blendJoint(j.Neck, CFrame.Angles(RAD(10 * taste), 0, 0), 0.8)
	else
		-- Wave people over
		if c < 9.5 then
			playOneShot(v, "wave", 0.2)
		end
	end
end

local function updateGuard(v, dt, now)
	v.timer = (v.timer + dt) % 14.0
	local gTime = v.timer
	local j = v.joints

	if v.interacting then
		if (now - v.saluteStart) < 2.6 then
			blendJoint(j.RightShoulder, armPose(RAD(95), RAD(12), RAD(32)), 0.95)
			blendJoint(j.RightElbow, CFrame.Angles(RAD(118), 0, 0), 0.95)
		end
		return
	end

	if gTime < 9.0 then
		-- Look left and right
		local lookYaw = SIN((gTime / 9.0) * TAU) * RAD(34)
		blendJoint(j.Neck, CFrame.Angles(0, lookYaw, 0), 0.85)
	elseif gTime < 12.5 then
		-- Yawn
		local yawn = SIN(((gTime - 9.0) / 3.5) * PI)
		blendJoint(j.Neck, CFrame.Angles(RAD(18 * yawn), 0, 0), 0.9)
		blendJoint(j.RightShoulder, armPose(RAD(75 * yawn), RAD(28 * yawn), 0), 0.9)
		blendJoint(j.RightElbow, CFrame.Angles(RAD(112 * yawn), 0, 0), 0.9)
	end
end

local function updateRunner(v, alphaBody)
	local g = v.group
	if not g or not v.centre or not v.radius then
		return
	end
	local a = (v.slot == 1) and g.runnerAngle1 or g.runnerAngle2
	v.pos = circlePoint(v.centre, v.radius, a, v.homeY)
	-- Tangent along circle in run direction
	local tx = COS(a) * g.runnerDir
	local tz = SIN(a) * g.runnerDir
	local targetYaw = ATAN2(-tx, -tz)
	v.yaw = lerpAngle(v.yaw, targetYaw, alphaBody)
	v.model:PivotTo(CFrame.new(v.pos) * CFrame.Angles(0, v.yaw, 0))
end

local function updateStroller(v, dt, alphaBody)
	if v.interacting or not v.centre or not v.radius then
		setBaseAnim(v, "idle", 0.25)
		return
	end

	if v.pauseTimer > 0 then
		v.pauseTimer -= dt
		setBaseAnim(v, "idle", 0.25)
		if v.strollWave then
			if not v.strollWaved then
				v.strollWaved = true
				playOneShot(v, "wave", 0.2)
			end
		else
			local lookYaw = SIN(v.pauseTimer * 2.1) * RAD(32)
			blendJoint(v.joints.Neck, CFrame.Angles(0, lookYaw, 0), 0.8)
		end
		return
	end

	setBaseAnim(v, "walk", 0.25)
	v.nextPauseTimer -= dt
	local angSpeed = 5.4 / MAX(v.radius, 1.5)
	local minA = MIN(v.fromRad, v.toRad)
	local maxA = MAX(v.fromRad, v.toRad)
	v.arcAngle += v.arcDir * angSpeed * dt

	if v.arcAngle >= maxA then
		v.arcAngle = maxA
		v.arcDir = -1
		v.pauseTimer = 2.6
		v.strollWave = true
		v.strollWaved = false
		v.nextPauseTimer = 6.0
	elseif v.arcAngle <= minA then
		v.arcAngle = minA
		v.arcDir = 1
		v.pauseTimer = 2.6
		v.strollWave = false
		v.nextPauseTimer = 6.0
	elseif v.nextPauseTimer <= 0 then
		v.pauseTimer = 2.4
		v.strollWave = (math.floor(v.arcAngle * 10) % 2 == 0)
		v.strollWaved = false
		v.nextPauseTimer = 6.5
	end

	v.pos = circlePoint(v.centre, v.radius, v.arcAngle, v.homeY)
	local tx = COS(v.arcAngle) * v.arcDir
	local tz = SIN(v.arcAngle) * v.arcDir
	local targetYaw = ATAN2(-tx, -tz)
	v.yaw = lerpAngle(v.yaw, targetYaw, alphaBody)
	v.model:PivotTo(CFrame.new(v.pos) * CFrame.Angles(0, v.yaw, 0))
end

local function updateLamplighter(v, dt, alphaBody)
	local stops = v.stops
	if v.interacting or #stops == 0 or not v.centre or not v.radius then
		setBaseAnim(v, "idle", 0.25)
		return
	end

	if v.lampTimer > 0 then
		v.lampTimer -= dt
		setBaseAnim(v, "idle", 0.2)
		local lift = SIN(CLAMP(1 - (v.lampTimer / 2.0), 0, 1) * PI)
		local hold = CLAMP(lift * 1.6, 0, 1)
		blendJoint(v.joints.RightShoulder, armPose(RAD(142 * hold), RAD(10 * hold), RAD(14 * hold)), 0.95)
		blendJoint(v.joints.RightElbow, CFrame.Angles(RAD(18 * hold), 0, 0), 0.95)
		blendJoint(v.joints.Neck, CFrame.Angles(RAD(20 * hold), 0, 0), 0.85)
		if v.lampTimer <= 0 and #stops > 1 then
			if v.stopIdx >= #stops then
				v.stopDir = -1
			elseif v.stopIdx <= 1 then
				v.stopDir = 1
			end
			v.stopIdx += v.stopDir
		end
		return
	end

	setBaseAnim(v, "walk", 0.25)
	local targetA = stops[v.stopIdx]
	local diff = wrapAngle(targetA - v.arcAngle)
	local angSpeed = 5.2 / MAX(v.radius, 1.5)
	local step = angSpeed * dt

	if ABS(diff) <= step then
		v.arcAngle = targetA
		v.lampTimer = 2.0
	else
		local dir = (diff >= 0) and 1 or -1
		v.arcAngle += dir * step
		local tx = COS(v.arcAngle) * dir
		local tz = SIN(v.arcAngle) * dir
		v.yaw = lerpAngle(v.yaw, ATAN2(-tx, -tz), alphaBody)
	end

	v.pos = circlePoint(v.centre, v.radius, v.arcAngle, v.homeY)
	v.model:PivotTo(CFrame.new(v.pos) * CFrame.Angles(0, v.yaw, 0))
end

local function updateGreeting(v, dt, now, playerPos, alphaBody)
	if not CAN_GREET[v.role] then
		return
	end
	local distSq = math.huge
	if playerPos then
		local dx = playerPos.X - v.pos.X
		local dy = playerPos.Y - v.pos.Y
		local dz = playerPos.Z - v.pos.Z
		distSq = dx * dx + dy * dy + dz * dz
	end

	if not v.interacting and distSq <= GREET_ENTER_SQ then
		v.interacting = true
		local group = v.group
		if (now - v.lastPlayerSpeech) >= PLAYER_COOLDOWN and now - (group.greetedAt or -10) > 3 then
			v.lastPlayerSpeech = now
			group.greetedAt = now -- one of them speaks, not all at once
			if v.role == "Guard" then
				v.saluteStart = now
			elseif v.role ~= "Storyteller" and v.role ~= "Listener" then
				playOneShot(v, "wave", 0.2)
			end
			sayLine(v, makeGreeting(v), now, playerPos, true)
		end
	elseif v.interacting and distSq > GREET_EXIT_SQ then
		v.interacting = false
	end

	if v.interacting and playerPos then
		local dx = playerPos.X - v.pos.X
		local dz = playerPos.Z - v.pos.Z
		local targetYaw = ATAN2(-dx, -dz)
		v.yaw = lerpAngle(v.yaw, targetYaw, alphaBody)
		v.headYaw = CLAMP(wrapAngle(targetYaw - v.yaw), -RAD(50), RAD(50))
		local horiz = MAX(SQRT(dx * dx + dz * dz), 0.1)
		v.headPitch = CLAMP(ATAN2(playerPos.Y - v.pos.Y, horiz), -RAD(20), RAD(22))
		v.headBlend = MIN(1, v.headBlend + dt * 5)
		v.model:PivotTo(CFrame.new(v.pos) * CFrame.Angles(0, v.yaw, 0))
		blendJoint(v.joints.Neck, CFrame.Angles(v.headPitch, v.headYaw, 0), v.headBlend)
	else
		if v.role ~= "Stroller" and v.role ~= "Lamplighter" then
			local diffYaw = ABS(wrapAngle(v.homeYaw - v.yaw))
			if diffYaw > 0.005 then
				v.yaw = lerpAngle(v.yaw, v.homeYaw, alphaBody)
				v.model:PivotTo(CFrame.new(v.pos) * CFrame.Angles(0, v.yaw, 0))
			end
		end
		if v.headBlend > 0.001 then
			v.headBlend = MAX(0, v.headBlend - dt * 4)
			blendJoint(v.joints.Neck, CFrame.Angles(v.headPitch, v.headYaw, 0), v.headBlend)
		end
	end
end

local function updateAmbientSpeech(now, playerPos)
	if not playerPos or (now - lastAmbientSpeech) < AMBIENT_COOLDOWN then
		return
	end
	for _, g in groupOrder do
		if g.family == "Romance" or not g.lines or #g.members == 0 then
			continue
		end
		if now < g.nextSpeakTime then
			continue
		end
		local entry = g.lines[g.lineIndex]
		local speaker = nil
		local text = nil
		if type(entry) == "string" then
			speaker = g.members[1]
			text = entry
		else
			text = entry.text
			for _, m in g.members do
				if (entry.slot and m.slot == entry.slot) or (entry.role and m.role == entry.role) then
					speaker = m
					break
				end
			end
			if not speaker then
				speaker = g.members[1]
			end
		end
		if speaker and not speaker.interacting and sayLine(speaker, text, now, playerPos, false) then
			g.lineIndex = (g.lineIndex % #g.lines) + 1
			-- Answer quickly within multi-member groups, wait longer between full exchanges
			local isGroup = (#g.members > 1)
			g.nextSpeakTime = now + (isGroup and 5.5 or 12.0)
			break
		end
	end
end

RunService.PreSimulation:Connect(function(dt)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local playerPos = getPlayerPos()
	local now = os.clock()
	local t = now
	local alphaBody = 1 - EXP(-6 * dt)

	updateGroups(t, dt, now, playerPos)

	for _, v in villagers do
		local dx = v.pos.X - camPos.X
		local dy = v.pos.Y - camPos.Y
		local dz = v.pos.Z - camPos.Z
		if (dx * dx + dy * dy + dz * dz) > CULL_DIST_SQ then
			continue
		end

		local role = v.role
		if role == "Dancer" then
			updateDancer(v, t, dt, alphaBody)
		elseif role == "Lute" or role == "Drum" or role == "Flute" then
			updateMusician(v, t)
		elseif role == "Wooer" or role == "Maiden" then
			updateRomance(v, t)
		elseif role == "Storyteller" or role == "Listener" then
			updateStory(v, t)
		elseif role == "Merchant" then
			updateMerchant(v, dt)
		elseif role == "Cook" then
			updateCook(v, dt)
		elseif role == "Guard" then
			updateGuard(v, dt, now)
		elseif role == "Runner" then
			updateRunner(v, alphaBody)
		elseif role == "Stroller" then
			updateStroller(v, dt, alphaBody)
		elseif role == "Lamplighter" then
			updateLamplighter(v, dt, alphaBody)
		end

		updateGreeting(v, dt, now, playerPos, alphaBody)
	end

	updateAmbientSpeech(now, playerPos)
end)
