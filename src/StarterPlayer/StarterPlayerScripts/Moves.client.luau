-- How players hold, carry and swing their weapon, and how they flinch when hit.
-- Every client shows this for every player, on top of Roblox's own walk and run.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local me = Players.LocalPlayer
local bodies = {} -- player -> what is needed to move their body

local JOINTS = { "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "Waist", "Neck" }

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
		root:ApplyImpulse(from * root.AssemblyMass * 20)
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
end

Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(player)
	bodies[player] = nil
end)
for _, player in Players:GetPlayers() do
	add(player)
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

local function pose(player, body, dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 160 then
		return
	end
	local joints = jointsOf(body, character)
	hangLantern(character, root, dt, body)

	local state = humanoid:GetState()
	local free = player:GetAttribute("Status") == "Alive"
		and state ~= Enum.HumanoidStateType.Climbing
		and state ~= Enum.HumanoidStateType.Swimming
		and character:FindFirstChild("HeldWeapon") ~= nil
	local blend = 1 - math.exp(-dt * 10)
	body.Weight += ((free and 1 or 0) - body.Weight) * blend
	if body.Weight < 0.01 then
		return
	end
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
	body.Run += (math.clamp(speed / 12, 0, 1) - body.Run) * blend

	-- The weapon arm keeps still and only follows the steps a little
	local bob = math.sin(os.clock() * 13) * 5 * body.Run
	local rest = {
		RightShoulder = IDLE.RightShoulder:Lerp(RUN.RightShoulder, body.Run) * turn(bob),
		RightElbow = IDLE.RightElbow:Lerp(RUN.RightElbow, body.Run) * turn(-bob * 0.6),
		RightWrist = IDLE.RightWrist:Lerp(RUN.RightWrist, body.Run),
	}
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
	if joints.LeftShoulder and joints.LeftElbow then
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

-- After Roblox has set its own animation for this frame, before the body moves
RunService.PreSimulation:Connect(function(dt)
	for player, body in bodies do
		pose(player, body, dt)
	end
end)
