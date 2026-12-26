-- How players hold, carry, swing and shoot, eat and bandage, run, flinch, and fall.
-- Every client shows this for every player, on top of Roblox's own walk and run.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))

local me = Players.LocalPlayer
local bodies = {} -- player -> what is needed to move their body

local JOINTS = {
	"RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist", "Waist", "Neck",
	"Root", "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle",
}

local function turn(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- Arm raised by x degrees, swept sideways by y, rolled around itself by r
local function arm(x, y, r)
	return turn(0, y or 0) * turn(x) * turn(0, r or 0)
end

-- Poses of the right arm. An arm that hangs down points the weapon forward
local IDLE = { RightShoulder = arm(-6, 0), RightElbow = turn(38), RightWrist = turn(0) }
local RUN = { RightShoulder = arm(-18, -6), RightElbow = turn(82), RightWrist = turn(-8) }

-- A gun is held in both hands. The barrel points where the hand points
local GUN_CARRY = {
	RightShoulder = arm(-8, 0), RightElbow = turn(78), RightWrist = turn(-52),
	LeftShoulder = arm(36, -34), LeftElbow = turn(66), LeftWrist = turn(0, 0, 0),
}
local GUN_AIM = {
	RightShoulder = arm(38, 4), RightElbow = turn(62), RightWrist = turn(-100),
	LeftShoulder = arm(78, -30), LeftElbow = turn(20), LeftWrist = turn(0, 0, 0), Waist = turn(0, -12), Neck = turn(0, 10),
}

-- Falling: time, pose. First a jolt, then to the knees, then down on the side
local FALL = {
	{ 0.28, {
		Root = CFrame.new(0, -0.1, 0.15) * turn(7), Waist = turn(12), Neck = turn(16),
		RightShoulder = arm(46, 34), RightElbow = turn(30), LeftShoulder = turn(46, 0, -34), LeftElbow = turn(30),
		RightHip = turn(10), LeftHip = turn(4), RightKnee = turn(-14), LeftKnee = turn(-10),
	} },
	{ 0.85, {
		Root = CFrame.new(0, -1.15, 0.1) * turn(-3), Waist = turn(-12), Neck = turn(-26),
		RightShoulder = arm(8, 8), RightElbow = turn(18), LeftShoulder = turn(8, 0, -8), LeftElbow = turn(18),
		RightHip = turn(6), LeftHip = turn(2), RightKnee = turn(-96), LeftKnee = turn(-92), RightAnkle = turn(-40), LeftAnkle = turn(-40),
	} },
	{ 1.35, {
		Root = CFrame.new(0, -1.18, 0.05) * turn(-6, 0, 4), Waist = turn(-20, 0, 6), Neck = turn(-38, 0, 8),
		RightShoulder = arm(14, 6), RightElbow = turn(24), LeftShoulder = turn(12, 0, -5), LeftElbow = turn(20),
		RightHip = turn(8), LeftHip = turn(6), RightKnee = turn(-98), LeftKnee = turn(-96), RightAnkle = turn(-40), LeftAnkle = turn(-40),
	} },
	{ 2, {
		Root = CFrame.new(-0.7, -1.5, 0) * turn(-8, 12, 84), Waist = turn(-14, 0, 6), Neck = turn(-20, 0, -14),
		RightShoulder = arm(58, 10), RightElbow = turn(40), LeftShoulder = turn(74, 0, 8), LeftElbow = turn(30),
		RightHip = turn(34), LeftHip = turn(18), RightKnee = turn(-58), LeftKnee = turn(-34), RightAnkle = turn(-20), LeftAnkle = turn(-24),
	} },
}
local GESTURE_TIME = 1.1
local PICK_TIME, CRAFT_TIME, BLOCK_TIME, CHEER_TIME = 0.42, 0.95, 0.5, 1.7

-- On one knee beside a fallen friend
local KNEEL = {
	Root = CFrame.new(0, -1.05, 0.1) * turn(-4), Waist = turn(-24), Neck = turn(-14),
	RightHip = turn(-2), RightKnee = turn(-98), RightAnkle = turn(-34), LeftHip = turn(82), LeftKnee = turn(-86), LeftAnkle = turn(4),
}
-- Down to something on the ground, with the left hand
local PICK = {
	Root = CFrame.new(0, -0.55, 0), Waist = turn(-46, 14), Neck = turn(12), LeftShoulder = arm(72, -8), LeftElbow = turn(8),
	RightHip = turn(38), LeftHip = turn(44), RightKnee = turn(-52), LeftKnee = turn(-58), RightAnkle = turn(12), LeftAnkle = turn(12),
}
local CHEER = { RightShoulder = arm(168, -8), RightElbow = turn(10), RightWrist = turn(0), LeftShoulder = turn(150, 0, -18), LeftElbow = turn(24), Waist = turn(10), Neck = turn(16) }

-- Each swing: time, pose. The blow lands at 0.17
local SWINGS = {
	{ -- down from over the shoulder
		{ 0.10, { RightShoulder = arm(150, -14), RightElbow = turn(55), RightWrist = turn(10), Waist = turn(8, -24), LeftShoulder = turn(35, 0, -20) } },
		{ 0.19, { RightShoulder = arm(52, 22), RightElbow = turn(8), RightWrist = turn(-72), Waist = turn(-16, 26), LeftShoulder = turn(-25, 0, -18) } },
		{ 0.27, { RightShoulder = arm(34, 26), RightElbow = turn(12), RightWrist = turn(-70), Waist = turn(-18, 28), LeftShoulder = turn(-25, 0, -18) } },
	},
	{ -- across, from right to left
		{ 0.10, { RightShoulder = arm(82, -78, -90), RightElbow = turn(35), RightWrist = turn(0), Waist = turn(0, -38), LeftShoulder = turn(30, 0, -25) } },
		{ 0.19, { RightShoulder = arm(74, 18, -90), RightElbow = turn(6), RightWrist = turn(-74), Waist = turn(-8, 28), LeftShoulder = turn(-20, 0, -25) } },
		{ 0.27, { RightShoulder = arm(68, 52, -90), RightElbow = turn(18), RightWrist = turn(-78), Waist = turn(-8, 38), LeftShoulder = turn(-20, 0, -25) } },
	},
}
local SWING_TIME = 0.46

local function swing(body)
	body.SwingAt = os.clock()
	body.Swing = body.Swing == 1 and 2 or 1
end

-- Turn to the enemy in front of you, so a swing does not miss by a little
local function faceEnemy()
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local enemies = workspace:FindFirstChild("Enemies")
	if not root or not enemies then
		return
	end
	local best, bestDistance = nil, 11
	for _, model in enemies:GetChildren() do
		local body = model:GetAttribute("Kind") == "Enemy" and model.PrimaryPart
		if body then
			local way = (body.Position - root.Position) * Vector3.new(1, 0, 1)
			if way.Magnitude > 0.5 and way.Magnitude < bestDistance and way.Unit:Dot(root.CFrame.LookVector) > -0.2 then
				best, bestDistance = way, way.Magnitude
			end
		end
	end
	if best then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + best)
	end
end

local function flinch(player, body)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local from = player:GetAttribute("HurtFrom") or Vector3.zero
	body.HurtAt = os.clock()
	body.HurtWay = from.Magnitude > 0.1 and root.CFrame:VectorToObjectSpace(from) or Vector3.zAxis
	if player == me and player:GetAttribute("Status") == "Alive" then
		root:ApplyImpulse(from * root.AssemblyMass * (player:GetAttribute("HurtPush") or 20))
	end
	local flash = Instance.new("Highlight")
	flash.FillColor = Color3.fromRGB(255, 70, 50)
	flash.FillTransparency = 0.45
	flash.OutlineTransparency = 1
	flash.DepthMode = Enum.HighlightDepthMode.Occluded
	flash.Parent = character
	task.delay(0.12, flash.Destroy, flash)
end

local function add(player)
	local body = { Pose = {}, Run = 0, Weight = 0 }
	bodies[player] = body
	player:GetAttributeChangedSignal(player == me and "SwingNow" or "Swings"):Connect(function()
		if player == me then
			faceEnemy()
		end
		swing(body)
	end)
	player:GetAttributeChangedSignal("Hurts"):Connect(function()
		flinch(player, body)
	end)
	player:GetAttributeChangedSignal("Shots"):Connect(function()
		body.ShotAt = os.clock()
	end)
	player:GetAttributeChangedSignal("Gesture"):Connect(function()
		body.StartGesture = true
	end)
	for attribute, name in { Picks = "PickAt", Crafts = "CraftAt", Blocks = "BlockAt" } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			body[name] = os.clock()
		end)
	end
end

Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(player)
	bodies[player] = nil
end)
for _, player in Players:GetPlayers() do
	add(player)
end

-- Turn towards the shot
me:GetAttributeChangedSignal("AimAt"):Connect(function()
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local aim = me:GetAttribute("AimAt")
	local way = root and aim and (aim - root.Position) * Vector3.new(1, 0, 1)
	if way and way.Magnitude > 2 and not root.Anchored then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + way)
	end
end)

-- The food or bandage in the hand while it is used
local function startGesture(player, body)
	local word = player:GetAttribute("Gesture")
	local character = player.Character
	local hand = character and character:FindFirstChild("LeftHand")
	if not word or not hand then
		return
	end
	body.GestureAt = os.clock()
	body.Gesture = string.match(word, "^%a+")
	if body.GestureItem then
		body.GestureItem:Destroy()
	end
	local item = ItemLook.make(player:GetAttribute("GestureItem") or "Bread")
	local parts = item:GetChildren()
	table.insert(parts, item)
	local held = Instance.new("Model")
	held.Name = "GestureItem"
	for _, part in parts do
		if part:IsA("BasePart") then
			local place = CFrame.new(0, -0.35, -0.35) * CFrame.new(part.Position * 0.55) * part.CFrame.Rotation
			part.Size *= 0.55
			part.Anchored = false
			part.Massless = true
			part.CFrame = hand.CFrame * place
			part.Parent = held
			local weld = Instance.new("Weld")
			weld.Part0 = hand
			weld.Part1 = part
			weld.C0 = place
			weld.Parent = part
		end
	end
	held.Parent = character
	body.GestureItem = held
	-- The lantern goes to the belt while the hand is busy
	local lantern = character:FindFirstChild("HeldLantern")
	local function showLantern(shown)
		for _, part in lantern and lantern:GetDescendants() or {} do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = shown and 0 or 1
			end
		end
	end
	showLantern(false)
	task.delay(GESTURE_TIME * 0.85, function()
		held:Destroy()
		if body.GestureItem == held then
			showLantern(true)
		end
	end)
end

-- The joints of the character they have now
local function jointsOf(body, character)
	if body.Character ~= character then
		body.Character = character
		body.Joints = {}
	end
	for _, name in JOINTS do
		local joint = body.Joints[name]
		if not joint or not joint:IsDescendantOf(character) then
			joint = character:FindFirstChild(name, true)
			body.Joints[name] = joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) and joint or nil
		end
	end
	return body.Joints
end

local function smooth(x)
	return x * x * (3 - 2 * x)
end

-- The pose at this moment of the swing, and how much of it to show
local function swingPose(body, rest)
	local time = body.SwingAt and os.clock() - body.SwingAt or math.huge
	if time >= SWING_TIME then
		return nil, 0
	end
	local keys = SWINGS[body.Swing]
	local before, start = rest, 0
	for i, key in keys do
		if time < key[1] then
			local part = (time - start) / (key[1] - start)
			part = i == 2 and part * part or smooth(part) -- the strike speeds up
			local pose = {}
			for name, target in key[2] do
				pose[name] = (before[name] or CFrame.identity):Lerp(target, part)
			end
			return pose, i == 1 and smooth(part) or 1
		end
		before, start = key[2], key[1]
	end
	return before, 1 - smooth((time - start) / (SWING_TIME - start))
end

-- The lantern hangs straight down from the hand, whatever the arm does
local function hangLantern(character, root, dt, body)
	local lantern = character:FindFirstChild("HeldLantern")
	local hand = character:FindFirstChild("LeftHand")
	local grip = hand and hand:FindFirstChild("LeftGripAttachment")
	local cage = lantern and lantern:FindFirstChild("Cage")
	if not cage or not grip then
		return
	end
	local speed = root.AssemblyLinearVelocity.Magnitude
	body.Sway = (body.Sway or 0) + dt * (2 + speed * 0.5)
	local sway = turn(math.sin(body.Sway) * math.min(2 + speed, 14), 0, math.sin(body.Sway * 0.5) * 4)
	local hang = CFrame.new(grip.Position) * (hand.CFrame.Rotation:Inverse() * root.CFrame.Rotation) * sway * CFrame.new(0, 0.15 - cage.Size.Y / 2, 0)
	for _, part in lantern:GetChildren() do
		local weld = part:FindFirstChildOfClass("Weld")
		if weld then
			weld.C0 = part == cage and hang or hang * CFrame.new(0, -0.15, 0)
		end
	end
end

-- The body falls over, from any pose, and gets up again the same way it blends into walking
local function fallPose(player, body, joints, dt)
	local fallen = player:GetAttribute("Status") == "Downed"
	local time = workspace:GetServerTimeNow() - (player:GetAttribute("DownedAt") or 0)
	body.Fall = body.Fall or 0
	body.Fall += ((fallen and 1 or 0) - body.Fall) * (1 - math.exp(-dt * (fallen and 18 or 5)))
	if body.Fall < 0.01 then
		return false
	end
	if fallen then
		local before, start = {}, 0
		local now = FALL[#FALL][2]
		for i, key in FALL do
			if time < key[1] then
				local part = math.clamp((time - start) / (key[1] - start), 0, 1)
				part = i == 4 and part * part * part or smooth(part) -- the last bit is a drop
				now = {}
				for name, target in key[2] do
					now[name] = (before[name] or CFrame.identity):Lerp(target, part)
				end
				break
			end
			before, start = key[2], key[1]
		end
		body.FallNow = now
		-- Slow breathing: still alive
		if time > 2 then
			body.FallNow = table.clone(now)
			body.FallNow.Waist = now.Waist * turn(math.sin(time * 1.6) * 2.5)
		end
	end
	for name, target in body.FallNow or {} do
		local joint = joints[name]
		if joint then
			joint.Transform = joint.Transform:Lerp(target, body.Fall)
		end
	end
	return fallen
end

-- Eating and bandaging, with the left hand
local function gesturePose(body, joints)
	local time = body.GestureAt and os.clock() - body.GestureAt or math.huge
	if time >= GESTURE_TIME then
		return
	end
	local amount = math.min(smooth(math.clamp(time / 0.2, 0, 1)), smooth(math.clamp((GESTURE_TIME - time) / 0.25, 0, 1)))
	local beat = math.sin(time * 18) * 7
	local moves
	if body.Gesture == "Eat" then
		moves = { LeftShoulder = arm(62 + beat * 0.5, -26), LeftElbow = turn(112 + beat), LeftWrist = turn(10), Neck = turn(-10 - beat * 0.4) }
	else
		moves = {
			LeftShoulder = arm(52, -40 + beat), LeftElbow = turn(78 + beat), Neck = turn(-22, 8),
			RightShoulder = arm(48, 16), RightElbow = turn(70), RightWrist = turn(-20),
		}
	end
	for name, target in moves do
		if joints[name] then
			joints[name].Transform = joints[name].Transform:Lerp(target, amount)
		end
	end
end

local function blendTo(joints, moves, amount)
	for name, target in moves do
		if joints[name] then
			joints[name].Transform = joints[name].Transform:Lerp(target, amount)
		end
	end
end

-- 0 to 1 and back, over a short move. rise and fall: seconds
local function envelope(startedAt, length, rise, fall)
	local time = startedAt and os.clock() - startedAt or math.huge
	if time >= length then
		return 0, time
	end
	return math.min(smooth(math.clamp(time / rise, 0, 1)), smooth(math.clamp((length - time) / fall, 0, 1))), time
end

-- Shivering, kneeling, picking up, hammering at the Craft Table, holding up the shield, cheering
local function extraPoses(player, body, joints, dt)
	local still = 1 - body.Run
	local now = os.clock()
	local cold = (player:GetAttribute("Cold") or 0) >= Config.Cold.Slow
	body.Shiver = (body.Shiver or 0) + ((cold and 1 or 0) - (body.Shiver or 0)) * (1 - math.exp(-dt * 4))
	if body.Shiver > 0.02 then
		local tremble = math.sin(now * 44) * 2 + math.sin(now * 31) * 1.5
		blendTo(joints, {
			Waist = turn(-16 + tremble * 0.4, tremble * 0.5), Neck = turn(-10, tremble),
			LeftShoulder = arm(46 + tremble, -44), LeftElbow = turn(104),
			RightElbow = turn(74 + tremble),
		}, body.Shiver * (0.3 + 0.7 * still))
	end

	local kneel = player:GetAttribute("Kneeling") and 1 or 0
	body.Kneel = (body.Kneel or 0) + (kneel - (body.Kneel or 0)) * (1 - math.exp(-dt * 11))
	if body.Kneel > 0.02 then
		local wrap = math.sin(now * 7)
		blendTo(joints, KNEEL, body.Kneel)
		blendTo(joints, {
			LeftShoulder = arm(58 + wrap * 10, -18 + wrap * 12), LeftElbow = turn(44),
			RightShoulder = arm(54 - wrap * 10, 18 + wrap * 12), RightElbow = turn(48), RightWrist = turn(-60),
		}, body.Kneel)
	end

	local pick = envelope(body.PickAt, PICK_TIME, 0.13, 0.24)
	if pick > 0 then
		-- While running only the back bends
		for name, target in PICK do
			local legs = string.find(name, "Hip") or string.find(name, "Knee") or string.find(name, "Ankle") or name == "Root"
			if joints[name] then
				joints[name].Transform = joints[name].Transform:Lerp(target, pick * (legs and still or 0.45 + 0.55 * still))
			end
		end
	end

	local craft, time = envelope(body.CraftAt, CRAFT_TIME, 0.12, 0.2)
	if craft > 0 then
		local beat = math.abs(math.cos(time * 10.5)) -- three blows
		blendTo(joints, {
			RightShoulder = arm(48 + beat * 62, 6), RightElbow = turn(34 + beat * 44), RightWrist = turn(-24),
			LeftShoulder = arm(48, -10), LeftElbow = turn(34), Waist = turn(-14 + beat * 10, 8 - beat * 10), Neck = turn(-14),
		}, craft)
	end

	local block = envelope(body.BlockAt, BLOCK_TIME, 0.06, 0.3)
	if block > 0 then
		blendTo(joints, { LeftShoulder = arm(84, 26), LeftElbow = turn(82), Waist = turn(-8, 18), Neck = turn(-8, -14), RightShoulder = arm(-24, 0) }, block)
	end

	local cheer
	cheer, time = envelope(body.CheerAt, CHEER_TIME, 0.2, 0.35)
	if cheer > 0 then
		blendTo(joints, CHEER, cheer)
		if joints.RightShoulder then
			joints.RightShoulder.Transform *= turn(math.sin(time * 13) * 14 * cheer)
		end
	end
end

local function pose(player, body, dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 160 then
		return
	end
	local joints = jointsOf(body, character)
	hangLantern(character, root, dt, body)
	if body.StartGesture then
		body.StartGesture = false
		startGesture(player, body)
	end
	if fallPose(player, body, joints, dt) then
		return
	end

	local state = humanoid:GetState()
	local free = player:GetAttribute("Status") == "Alive"
		and state ~= Enum.HumanoidStateType.Climbing
		and state ~= Enum.HumanoidStateType.Swimming
		and (character:FindFirstChild("HeldWeapon") ~= nil or player:GetAttribute("Mount") == true)
	local blend = 1 - math.exp(-dt * 10)
	body.Weight += ((free and 1 or 0) - body.Weight) * blend
	if body.Weight < 0.01 then
		return
	end
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
	body.Run += (math.clamp(speed / 12, 0, 1) - body.Run) * blend

	-- The whole body leans into a run and into turns
	local ahead = root.CFrame:VectorToObjectSpace(velocity)
	local turning = root.AssemblyAngularVelocity.Y
	local fast = math.clamp((speed - 13.5) / 6, 0, 1)
	body.LeanX = (body.LeanX or 0) + (math.clamp(-ahead.Z / 16, -1, 1.4) * (3 + 7 * fast) - (body.LeanX or 0)) * blend
	body.LeanZ = (body.LeanZ or 0) + (math.clamp(turning * 1.6 * body.Run - ahead.X * 0.3, -9, 9) - (body.LeanZ or 0)) * blend * 0.7
	if joints.Root then
		joints.Root.Transform *= turn(-body.LeanX, 0, body.LeanZ)
	end

	-- The weapon arm keeps still and only follows the steps a little
	local bob = math.sin(os.clock() * 13) * 5 * body.Run
	local rest = {
		RightShoulder = IDLE.RightShoulder:Lerp(RUN.RightShoulder, body.Run) * turn(bob),
		RightElbow = IDLE.RightElbow:Lerp(RUN.RightElbow, body.Run) * turn(-bob * 0.6),
		RightWrist = IDLE.RightWrist:Lerp(RUN.RightWrist, body.Run),
	}
	-- With a gun in hand: carried low, raised for a moment around a shot
	local weapon = character:FindFirstChild("HeldWeapon")
	local held = weapon and weapon:GetAttribute("Id")
	local gun = Config.Guns[held]
	if gun then
		local since = body.ShotAt and os.clock() - body.ShotAt or 99
		local aiming = since < 1.1
		body.Aim = (body.Aim or 0) + ((aiming and 1 or 0) - (body.Aim or 0)) * (1 - math.exp(-dt * (aiming and 30 or 7)))
		local kick = since < 0.05 and since / 0.05 or math.exp(-(since - 0.05) * 7)
		kick *= gun.Powder and 1 or 0.35
		for name, target in GUN_AIM do
			local carry = GUN_CARRY[name] or (joints[name] and joints[name].Transform) or CFrame.identity
			rest[name] = carry:Lerp(target, body.Aim)
		end
		rest.RightShoulder *= turn(bob * 0.4 + kick * 16)
		rest.LeftShoulder *= turn(bob * 0.4 + kick * 14)
		rest.Waist *= turn(kick * 13)
	end
	for name, target in rest do
		local joint = joints[name]
		if joint then
			joint.Transform = joint.Transform:Lerp(target, body.Weight)
		end
	end
	-- The lantern arm: held out when it burns, calmer than a bare arm when it does not
	local lit = player:GetAttribute("LanternOn") == true
	body.Lit = (body.Lit or 0) + ((lit and 1 or 0) - (body.Lit or 0)) * blend
	local hold = body.Weight * (0.55 * body.Run + (1 - 0.55 * body.Run) * body.Lit)
	if joints.LeftShoulder and joints.LeftElbow and not gun then
		joints.LeftShoulder.Transform = joints.LeftShoulder.Transform:Lerp(turn(8 + 44 * body.Lit, 0, -6), hold)
		joints.LeftElbow.Transform = joints.LeftElbow.Transform:Lerp(turn(28 + 16 * body.Lit), hold)
	end

	local moves, amount = swingPose(body, rest)
	if moves then
		for name, target in moves do
			local joint = joints[name]
			if joint then
				joint.Transform = joint.Transform:Lerp(target, amount * body.Weight)
			end
		end
	end

	-- Both hands on the ballista
	if player:GetAttribute("Mount") then
		for _, side in { "Left", "Right" } do
			local shoulder, elbow = joints[side .. "Shoulder"], joints[side .. "Elbow"]
			if shoulder and elbow then
				shoulder.Transform = turn(62, 0, side == "Left" and -8 or 8)
				elbow.Transform = turn(22)
			end
		end
	end

	gesturePose(body, joints)
	extraPoses(player, body, joints, dt)

	-- Hit: the upper body is thrown away from the blow and comes back
	local since = body.HurtAt and os.clock() - body.HurtAt or 1
	if since < 0.4 and joints.Waist then
		local strength = since < 0.07 and since / 0.07 or 1 - smooth((since - 0.07) / 0.33)
		local axis = Vector3.yAxis:Cross(body.HurtWay)
		if axis.Magnitude > 0.1 then
			local tilt = CFrame.fromAxisAngle(axis.Unit, math.rad(26) * strength)
			joints.Waist.Transform = tilt * joints.Waist.Transform
			if joints.Neck then
				joints.Neck.Transform = CFrame.fromAxisAngle(axis.Unit, math.rad(-14) * strength) * joints.Neck.Transform
			end
			if joints.LeftShoulder then
				joints.LeftShoulder.Transform = joints.LeftShoulder.Transform:Lerp(turn(40, 0, -45), strength * 0.7)
			end
		end
	end
end

-- Everybody near the fire cheers when it grows, and when 50 more nights are behind them
ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx").OnClientEvent:Connect(function(name)
	if name ~= "levelUp" and name ~= "milestone" then
		return
	end
	for player, body in bodies do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position * Vector3.new(1, 0, 1)).Magnitude < 45 then
			body.CheerAt = os.clock() + math.random() * 0.25
		end
	end
end)

-- After Roblox has set its own animation for this frame, before the body moves
RunService.PreSimulation:Connect(function(dt)
	for player, body in bodies do
		pose(player, body, dt)
	end
end)
