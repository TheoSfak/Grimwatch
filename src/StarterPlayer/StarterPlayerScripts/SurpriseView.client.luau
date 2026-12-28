local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local ANIM_IDLE = "rbxassetid://507766388"
local ANIM_WALK = "rbxassetid://507777826"
local ANIM_RUN = "rbxassetid://507767714"
local ANIM_SIT = "rbxassetid://2506281703"
local ANIM_WAVE = "rbxassetid://507770239"
local ANIM_TOOLSLASH = "rbxassetid://522635514"
local ANIM_TOOLNONE = "rbxassetid://507768375"

local EYE_RED = Color3.fromRGB(255, 50, 30)
local GHOST_BLUE = Color3.fromRGB(170, 215, 235)
local ECHO_LIGHT_BLUE = Color3.fromRGB(170, 215, 255)
local BEAM_BLUE = Color3.fromRGB(185, 225, 255)
local WARM_GOLD = Color3.fromRGB(255, 208, 110)

local rng = Random.new()

local strangers = {}
local echoes = {}
local transients = {}
local falseDawn = nil

local preSimConn = nil
local preRenderConn = nil

local function makeFxPart(className, size, color, material, transparency)
	local p = Instance.new(className)
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

-- Newer bodies have AnimationConstraints where older ones have Motor6Ds. Both have a Transform
local function isJoint(object)
	return object:IsA("Motor6D") or object:IsA("AnimationConstraint")
end

local function clamp01(x)
	if x < 0 then
		return 0
	elseif x > 1 then
		return 1
	end
	return x
end

local function smoothstep(t)
	t = clamp01(t)
	return t * t * (3 - 2 * t)
end

local function ensureAnimator(rig)
	local controller = rig:FindFirstChildOfClass("Humanoid") or rig:FindFirstChildOfClass("AnimationController")
	if not controller then
		return nil
	end
	local animator = controller:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = controller
	end
	return animator
end

local function getTrack(state, key, animId, looped, priority)
	local existing = state.tracks[key]
	if existing then
		return existing
	end
	local animator = ensureAnimator(state.model)
	if not animator then
		return nil
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = animId
	local track = animator:LoadAnimation(anim)
	anim:Destroy()
	track.Looped = looped
	if priority then
		track.Priority = priority
	end
	state.tracks[key] = track
	return track
end

local function stopOtherTracks(state, keepA, keepB)
	for key, track in pairs(state.tracks) do
		if key ~= keepA and key ~= keepB and track.IsPlaying then
			track:Stop(0.15)
		end
	end
end

local function anyTrackPlaying(state)
	for _, track in pairs(state.tracks) do
		if track.IsPlaying then
			return true
		end
	end
	return false
end

local function applyOffset(motor, offset, hasAnim)
	if not motor then
		return
	end
	if hasAnim then
		motor.Transform = motor.Transform * offset
	else
		motor.Transform = offset
	end
end

local function getHorizontalSpeed(state, dt)
	local root = state.root
	if not root then
		return 0
	end
	local vel = root.AssemblyLinearVelocity
	local physSpeed = root.Anchored and 0 or Vector3.new(vel.X, 0, vel.Z).Magnitude
	local pos = root.Position
	local movedSpeed = 0
	if state.lastPos and dt > 0 then
		local dx = pos.X - state.lastPos.X
		local dz = pos.Z - state.lastPos.Z
		local dist = math.sqrt(dx * dx + dz * dz)
		if dist < 40 then
			movedSpeed = dist / dt
		end
	end
	state.lastPos = pos
	if physSpeed > movedSpeed then
		return physSpeed
	end
	return movedSpeed
end

local function getNearestPlayerRoot(origin, maxDist)
	local bestRoot = nil
	local bestDist = maxDist
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local d = (hrp.Position - origin).Magnitude
			if d <= bestDist then
				bestDist = d
				bestRoot = hrp
			end
		end
	end
	return bestRoot
end

local updateLoopState

-- Shared PreSimulation & PreRender orchestration

local function stepPreSim(dt)
	local now = os.clock()

	for _, s in pairs(strangers) do
		local pose = s.pose
		local hasAnim = anyTrackPlaying(s)
		local motors = s.motors

		if pose == "Walk" or pose == "Stand" then
			local speed = getHorizontalSpeed(s, dt)
			if speed > 1 then
				local walk = getTrack(s, "walk", ANIM_WALK, true, Enum.AnimationPriority.Movement)
				stopOtherTracks(s, "walk", "toolnone")
				if walk then
					if not walk.IsPlaying then
						walk:Play(0.15)
					end
					walk:AdjustSpeed(math.clamp(speed / 12, 0.45, 1.8))
				end
			else
				local idle = getTrack(s, "idle", ANIM_IDLE, true, Enum.AnimationPriority.Idle)
				stopOtherTracks(s, "idle", "toolnone")
				if idle and not idle.IsPlaying then
					idle:Play(0.15)
				end
			end
			local tool = getTrack(s, "toolnone", ANIM_TOOLNONE, true, Enum.AnimationPriority.Action)
			if tool and not tool.IsPlaying then
				tool:Play(0.15)
			end
			applyOffset(motors.Waist, CFrame.Angles(-math.rad(22), 0, 0), hasAnim)
			applyOffset(motors.Neck, CFrame.Angles(math.rad(14), 0, 0), hasAnim)
			applyOffset(motors.RightShoulder, CFrame.Angles(math.rad(22), 0, 0), hasAnim) -- the staff stays upright
		elseif pose == "Sit" then
			local sit = getTrack(s, "sit", ANIM_SIT, true, Enum.AnimationPriority.Action)
			stopOtherTracks(s, "sit")
			if sit and not sit.IsPlaying then
				sit:Play(0.2)
			end
			local breath = math.sin(now * 1.6)
			applyOffset(motors.Waist, CFrame.Angles(-math.rad(10) - breath * 0.025, 0, 0), hasAnim)
			if motors.RightShoulder then
				motors.RightShoulder.Transform = CFrame.Angles(math.rad(55) + breath * 0.02, 0, -math.rad(12))
			end
			if motors.LeftShoulder then
				motors.LeftShoulder.Transform = CFrame.Angles(math.rad(55) + breath * 0.02, 0, math.rad(12))
			end
			if motors.RightElbow then
				motors.RightElbow.Transform = CFrame.Angles(math.rad(25), 0, 0)
			end
			if motors.LeftElbow then
				motors.LeftElbow.Transform = CFrame.Angles(math.rad(25), 0, 0)
			end
		elseif pose == "Trade" then
			local idle = getTrack(s, "idle", ANIM_IDLE, true, Enum.AnimationPriority.Idle)
			stopOtherTracks(s, "idle", "wave")
			if idle and not idle.IsPlaying then
				idle:Play(0.2)
			end
			if now >= s.nextWaveTime then
				s.nextWaveTime = now + rng:NextNumber(6, 10)
				local wave = getTrack(s, "wave", ANIM_WAVE, false, Enum.AnimationPriority.Action)
				if wave then
					wave:Play(0.1)
				end
			end
		end

		if now < s.headJerkUntil then
			local t = clamp01((now - s.headJerkStart) / 0.5)
			local env = math.sin(t * math.pi)
			applyOffset(motors.Neck, CFrame.Angles(math.rad(8) * env, s.headJerkDir * math.rad(22) * env, 0), true)
		end

		if now < s.shadeUntil then
			local t = clamp01((now - s.shadeStart) / 1.0)
			local env
			if t < 0.2 then
				env = smoothstep(t / 0.2)
			elseif t > 0.72 then
				env = 1 - smoothstep((t - 0.72) / 0.28)
			else
				env = 1
			end
			if motors.LeftShoulder then
				motors.LeftShoulder.Transform = CFrame.Angles(math.rad(80) * env, 0, math.rad(16) * env)
			end
			if motors.LeftElbow then
				motors.LeftElbow.Transform = CFrame.Angles(math.rad(55) * env, 0, 0)
			end
		end

		if now < s.coughUntil then
			local t = clamp01((now - s.coughStart) / 0.8)
			local shake = math.abs(math.sin(t * math.pi * 2)) * (1 - 0.25 * t)
			local jitter = math.sin(t * math.pi * 4) * math.rad(3) * (1 - t)
			applyOffset(motors.Waist, CFrame.Angles(-math.rad(18) * shake, 0, jitter), true)
			applyOffset(motors.Neck, CFrame.Angles(-math.rad(10) * shake, 0, 0), true)
		end
	end

	for _, e in pairs(echoes) do
		local motors = e.motors
		if e.folderType == "Guests" then
			local pose = e.pose
			if pose == "Kneel" then
				stopOtherTracks(e)
				local legDrop = e.legDrop or 1.05
				local breath = math.sin(now * 1.5)
				local headPitch = -math.rad(35) * (1 - e.calm)

				local desiredYaw = 0
				if e.root then
					local target = getNearestPlayerRoot(e.root.Position, 24)
					if target then
						local localDir = e.root.CFrame:VectorToObjectSpace(target.Position - e.root.Position)
						desiredYaw = math.clamp(math.atan2(-localDir.X, -localDir.Z), -math.rad(55), math.rad(55))
					end
				end
				e.headYaw = e.headYaw + (desiredYaw - e.headYaw) * (1 - math.exp(-dt * 2.2))

				if motors.Root then
					motors.Root.Transform = CFrame.new(0, -legDrop, 0) * CFrame.Angles(-math.rad(6), 0, 0)
				end
				if motors.LeftHip then
					motors.LeftHip.Transform = CFrame.Angles(-math.rad(10), 0, 0)
				end
				if motors.LeftKnee then
					motors.LeftKnee.Transform = CFrame.Angles(-math.rad(85), 0, 0)
				end
				if motors.RightHip then
					motors.RightHip.Transform = CFrame.Angles(math.rad(78), 0, 0)
				end
				if motors.RightKnee then
					motors.RightKnee.Transform = CFrame.Angles(-math.rad(85), 0, 0)
				end
				if motors.RightAnkle then
					motors.RightAnkle.Transform = CFrame.Angles(math.rad(7), 0, 0)
				end
				if motors.Waist then
					motors.Waist.Transform = CFrame.Angles(-math.rad(18) - breath * 0.02, 0, 0)
				end
				if motors.Neck then
					motors.Neck.Transform = CFrame.Angles(headPitch, e.headYaw, 0)
				end
				if motors.RightShoulder then
					motors.RightShoulder.Transform = CFrame.Angles(math.rad(42), 0, math.rad(14))
				end
				if motors.RightElbow then
					motors.RightElbow.Transform = CFrame.Angles(math.rad(10), 0, 0)
				end
				if motors.LeftShoulder then
					motors.LeftShoulder.Transform = CFrame.Angles(math.rad(12), 0, -math.rad(8))
				end
			elseif pose == "Rest" then
				stopOtherTracks(e)
				local elapsed = now - e.restStart
				local legDrop = e.legDrop or 1.05
				if elapsed < 0.8 then
					local u = smoothstep(elapsed / 0.8)
					local inv = 1 - u
					if motors.Root then
						motors.Root.Transform = CFrame.new(0, -legDrop * inv, 0) * CFrame.Angles(-math.rad(6) * inv, 0, 0)
					end
					if motors.LeftHip then
						motors.LeftHip.Transform = CFrame.Angles(-math.rad(10) * inv, 0, 0)
					end
					if motors.LeftKnee then
						motors.LeftKnee.Transform = CFrame.Angles(-math.rad(85) * inv, 0, 0)
					end
					if motors.RightHip then
						motors.RightHip.Transform = CFrame.Angles(math.rad(78) * inv, 0, 0)
					end
					if motors.RightKnee then
						motors.RightKnee.Transform = CFrame.Angles(-math.rad(85) * inv, 0, 0)
					end
					if motors.RightAnkle then
						motors.RightAnkle.Transform = CFrame.Angles(math.rad(7) * inv, 0, 0)
					end
					if motors.Waist then
						motors.Waist.Transform = CFrame.Angles(-math.rad(18) * inv, 0, 0)
					end
					if motors.Neck then
						motors.Neck.Transform = CFrame.Angles(e.restStartPitch * inv, e.headYaw * inv, 0)
					end
					if motors.RightShoulder then
						motors.RightShoulder.Transform = CFrame.Angles(math.rad(42) * inv, 0, math.rad(14) * inv)
					end
					if motors.RightElbow then
						motors.RightElbow.Transform = CFrame.Angles(math.rad(10) * inv, 0, 0)
					end
					if motors.LeftShoulder then
						motors.LeftShoulder.Transform = CFrame.Angles(math.rad(12) * inv, 0, -math.rad(8) * inv)
					end
				else
					local bowAlpha = smoothstep(math.min((elapsed - 0.8) / 0.5, 1))
					if motors.Root then
						motors.Root.Transform = CFrame.identity
					end
					if motors.LeftHip then
						motors.LeftHip.Transform = CFrame.identity
					end
					if motors.LeftKnee then
						motors.LeftKnee.Transform = CFrame.identity
					end
					if motors.RightHip then
						motors.RightHip.Transform = CFrame.identity
					end
					if motors.RightKnee then
						motors.RightKnee.Transform = CFrame.identity
					end
					if motors.RightAnkle then
						motors.RightAnkle.Transform = CFrame.identity
					end
					if motors.Waist then
						motors.Waist.Transform = CFrame.Angles(-math.rad(48) * bowAlpha, 0, 0)
					end
					if motors.Neck then
						motors.Neck.Transform = CFrame.Angles(-math.rad(20) * bowAlpha, 0, 0)
					end
					if motors.RightShoulder then
						motors.RightShoulder.Transform = CFrame.Angles(-math.rad(10) * bowAlpha, 0, 0)
					end
					if motors.RightElbow then
						motors.RightElbow.Transform = CFrame.identity
					end
					if motors.LeftShoulder then
						motors.LeftShoulder.Transform = CFrame.Angles(-math.rad(10) * bowAlpha, 0, 0)
					end
				end
			end
		else
			if e.dead then
				stopOtherTracks(e)
			else
				local speed = getHorizontalSpeed(e, dt)
				if speed > 13 then
					local run = getTrack(e, "run", ANIM_RUN, true, Enum.AnimationPriority.Movement)
					stopOtherTracks(e, "run", "toolslash")
					if run then
						if not run.IsPlaying then
							run:Play(0.15)
						end
						run:AdjustSpeed(math.clamp(speed / 16, 0.75, 1.5))
					end
				elseif speed > 1 then
					local walk = getTrack(e, "walk", ANIM_WALK, true, Enum.AnimationPriority.Movement)
					stopOtherTracks(e, "walk", "toolslash")
					if walk then
						if not walk.IsPlaying then
							walk:Play(0.15)
						end
						walk:AdjustSpeed(math.clamp(speed / 12, 0.5, 1.4))
					end
				else
					local idle = getTrack(e, "idle", ANIM_IDLE, true, Enum.AnimationPriority.Idle)
					stopOtherTracks(e, "idle", "toolslash")
					if idle and not idle.IsPlaying then
						idle:Play(0.15)
					end
				end
			end
		end
	end
end

local function stepPreRender(dt)
	local now = os.clock()

	for _, e in pairs(echoes) do
		if e.folderType == "Guests" and e.pose == "Rest" then
			local elapsed = now - e.restStart
			local u = clamp01((elapsed - 1.6) / 1.4)
			if u > 0 and e.root then
				local baseY = e.root.Position.Y
				local minY = baseY - 3.0
				local maxY = baseY + 2.6
				local cutoffY = minY + (maxY - minY) * u
				if e.restSparks then
					e.restSparks.Enabled = u < 1
					e.restSparks.Parent.Position = Vector3.new(0, cutoffY - baseY, 0)
				end
				for part in pairs(e.parts) do
					local partAlpha = clamp01((cutoffY - part.Position.Y) / 0.9)
					local targetAlpha = 0.35 + 0.65 * partAlpha
					if part.LocalTransparencyModifier ~= targetAlpha then
						part.LocalTransparencyModifier = targetAlpha
					end
					if part.Name == "Head" then
						for decal, origTrans in pairs(e.headDecals) do
							decal.Transparency = origTrans + (1 - origTrans) * partAlpha
						end
					end
				end
				if e.light then
					e.light.Brightness = 1.2 * (1 - u)
				end
				if e.smoke then
					e.smoke.Enabled = false
				end
			else
				for part in pairs(e.parts) do
					if part.LocalTransparencyModifier ~= 0.35 then
						part.LocalTransparencyModifier = 0.35
					end
				end
			end
		elseif e.dead then
			local u = clamp01((now - e.deadStart) / 1.0)
			local targetAlpha = 0.35 + 0.65 * u
			for part in pairs(e.parts) do
				if part.LocalTransparencyModifier ~= targetAlpha then
					part.LocalTransparencyModifier = targetAlpha
				end
			end
			for decal, origTrans in pairs(e.headDecals) do
				decal.Transparency = origTrans + (1 - origTrans) * u
			end
			if e.light then
				e.light.Brightness = 1.2 * (1 - u)
			end
		else
			local targetAlpha = 0.35
			if now < e.hurtUntil then
				targetAlpha = 0.78 + 0.08 * math.sin(now * 90)
			end
			for part in pairs(e.parts) do
				if part.LocalTransparencyModifier ~= targetAlpha then
					part.LocalTransparencyModifier = targetAlpha
				end
			end
		end
	end

	for i = #transients, 1, -1 do
		local item = transients[i]
		if not item.update(now, dt) then
			table.remove(transients, i)
		end
	end

	if falseDawn then
		if not falseDawn.update(now, dt) then
			falseDawn = nil
		end
	end

	updateLoopState()
end

updateLoopState = function()
	local needPreSim = next(strangers) ~= nil or next(echoes) ~= nil
	if needPreSim and not preSimConn then
		preSimConn = RunService.PreSimulation:Connect(stepPreSim)
	elseif not needPreSim and preSimConn then
		preSimConn:Disconnect()
		preSimConn = nil
	end

	local needPreRender = next(echoes) ~= nil or #transients > 0 or falseDawn ~= nil
	if needPreRender and not preRenderConn then
		preRenderConn = RunService.PreRender:Connect(stepPreRender)
	elseif not needPreRender and preRenderConn then
		preRenderConn:Disconnect()
		preRenderConn = nil
	end
end

-- Stranger setup & FX

local function updateStrangerBillboard(s)
	local show = (s.pose == "Stand") and s.asks and (s.head ~= nil)
	if show and not s.billboard then
		local gui = Instance.new("BillboardGui")
		gui.AlwaysOnTop = true
		gui.Size = UDim2.fromOffset(30, 30)
		gui.MaxDistance = 260
		gui.StudsOffset = Vector3.new(0, 2.3, 0)
		gui.Adornee = s.head

		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(22, 20, 26)
		bg.BackgroundTransparency = 0.15
		bg.BorderSizePixel = 0
		bg.Parent = gui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = bg

		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = "?"
		label.TextColor3 = Color3.fromRGB(235, 190, 75)
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Parent = bg

		gui.Parent = s.head
		s.billboard = gui
	elseif s.billboard then
		s.billboard.Adornee = s.head
		s.billboard.Enabled = show
	end
end

local function applyStrangerEyes(s, val)
	s.eyes = val
	local now = os.clock()
	if val == "red" then
		s.eyeFlashToken = s.eyeFlashToken + 1
		local token = s.eyeFlashToken
		s.eyeRedUntil = now + 0.45
		for eye in pairs(s.eyeParts) do
			eye.Color = EYE_RED
			eye.Transparency = 0
		end
		s.headJerkStart = now
		s.headJerkUntil = now + 0.5
		s.headJerkDir = 1
		if s.root then
			local target = getNearestPlayerRoot(s.root.Position, 64)
			if not target and workspace.CurrentCamera then
				local camOffset = s.root.CFrame:VectorToObjectSpace(workspace.CurrentCamera.CFrame.Position - s.root.Position)
				s.headJerkDir = camOffset.X >= 0 and 1 or -1
			elseif target then
				local localOffset = s.root.CFrame:VectorToObjectSpace(target.Position - s.root.Position)
				s.headJerkDir = localOffset.X >= 0 and 1 or -1
			end
		end
		task.delay(0.45, function()
			if s.cleaned or s.eyeFlashToken ~= token then
				return
			end
			for eye in pairs(s.eyeParts) do
				eye.Transparency = 1
			end
		end)
	elseif val == "kind" then
		s.eyeFlashToken = s.eyeFlashToken + 1
		s.eyeRedUntil = 0
		for eye in pairs(s.eyeParts) do
			eye.Transparency = 1
		end
		s.shadeStart = now
		s.shadeUntil = now + 1.0
	else
		s.eyeFlashToken = s.eyeFlashToken + 1
		s.eyeRedUntil = 0
		for eye in pairs(s.eyeParts) do
			eye.Transparency = 1
		end
	end
end

local function setupStranger(model)
	if strangers[model] then
		return
	end
	local s = {
		model = model,
		cleaned = false,
		conns = {},
		tracks = {},
		motors = {},
		eyeParts = {},
		root = nil,
		head = nil,
		billboard = nil,
		pose = model:GetAttribute("Pose") or "Stand",
		asks = model:GetAttribute("Asks") == true,
		eyes = nil,
		eyeFlashToken = 0,
		eyeRedUntil = 0,
		headJerkStart = 0,
		headJerkUntil = 0,
		headJerkDir = 1,
		shadeStart = 0,
		shadeUntil = 0,
		coughStart = 0,
		coughUntil = 0,
		nextWaveTime = os.clock() + rng:NextNumber(6, 10),
		lastPos = nil,
	}
	strangers[model] = s

	local function registerDescendant(d)
		if isJoint(d) then
			s.motors[d.Name] = d
		elseif d:IsA("BasePart") then
			if d.Name == "HumanoidRootPart" then
				s.root = d
			elseif d.Name == "Head" then
				s.head = d
				updateStrangerBillboard(s)
			elseif d.Name == "Eye" then
				s.eyeParts[d] = true
				if os.clock() < s.eyeRedUntil then
					d.Color = EYE_RED
					d.Transparency = 0
				else
					d.Transparency = 1
				end
			end
		elseif d:IsA("Humanoid") or d:IsA("AnimationController") then
			ensureAnimator(model)
		end
	end

	local function unregisterDescendant(d)
		if isJoint(d) then
			if s.motors[d.Name] == d then
				s.motors[d.Name] = nil
			end
		elseif d == s.root then
			s.root = nil
		elseif d == s.head then
			s.head = nil
			updateStrangerBillboard(s)
		elseif s.eyeParts[d] then
			s.eyeParts[d] = nil
		end
	end

	for _, d in ipairs(model:GetDescendants()) do
		registerDescendant(d)
	end

	table.insert(s.conns, model.DescendantAdded:Connect(registerDescendant))
	table.insert(s.conns, model.DescendantRemoving:Connect(unregisterDescendant))
	table.insert(s.conns, model:GetAttributeChangedSignal("Pose"):Connect(function()
		s.pose = model:GetAttribute("Pose") or "Stand"
		if s.pose == "Trade" then
			s.nextWaveTime = os.clock() + rng:NextNumber(6, 10)
		end
		updateStrangerBillboard(s)
	end))
	table.insert(s.conns, model:GetAttributeChangedSignal("Asks"):Connect(function()
		s.asks = model:GetAttribute("Asks") == true
		updateStrangerBillboard(s)
	end))
	table.insert(s.conns, model:GetAttributeChangedSignal("Eyes"):Connect(function()
		applyStrangerEyes(s, model:GetAttribute("Eyes"))
	end))

	local function cleanup()
		if s.cleaned then
			return
		end
		s.cleaned = true
		strangers[model] = nil
		for _, c in ipairs(s.conns) do
			c:Disconnect()
		end
		if s.billboard then
			s.billboard:Destroy()
			s.billboard = nil
		end
		updateLoopState()
	end

	table.insert(s.conns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			cleanup()
		end
	end))
	table.insert(s.conns, model.Destroying:Connect(cleanup))

	updateStrangerBillboard(s)
	local initialEyes = model:GetAttribute("Eyes")
	if initialEyes ~= nil then
		applyStrangerEyes(s, initialEyes)
	end
	updateLoopState()
end

local function fxStrangerCough(position)
	local now = os.clock()
	for _, s in pairs(strangers) do
		local pos = s.root and s.root.Position or s.model:GetPivot().Position
		if (pos - position).Magnitude <= 6 then
			s.coughStart = now
			s.coughUntil = now + 0.8
		end
	end
end

local function fxStrangerClink(position)
	local att = Instance.new("Attachment")
	att.WorldPosition = position
	att.Parent = workspace.Terrain

	local sparks = Instance.new("ParticleEmitter")
	sparks.Enabled = false
	sparks.Lifetime = NumberRange.new(0.2, 0.3)
	sparks.Size = NumberSequence.new(0.12, 0)
	sparks.Speed = NumberRange.new(1.5, 3)
	sparks.SpreadAngle = Vector2.new(60, 60)
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 215, 130), Color3.fromRGB(255, 160, 70))
	sparks.LightEmission = 0.8
	sparks.Parent = att

	sparks:Emit(3)
	task.delay(0.4, function()
		att:Destroy()
	end)
end

local function fxHoodOff(position)
	local start = os.clock()
	local anchor = makeFxPart("Part", Vector3.new(0.2, 0.2, 0.2), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
	anchor.Position = position
	anchor.Parent = workspace

	local dust = Instance.new("ParticleEmitter")
	dust.Enabled = false
	dust.Lifetime = NumberRange.new(0.5, 0.9)
	dust.Size = NumberSequence.new(0.6, 2.2)
	dust.Transparency = NumberSequence.new(0.3, 1)
	dust.Speed = NumberRange.new(4, 9)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Drag = 4
	dust.Color = ColorSequence.new(Color3.fromRGB(130, 120, 110))
	dust.Parent = anchor
	dust:Emit(18)

	local flash = Instance.new("PointLight")
	flash.Color = EYE_RED
	flash.Range = 16
	flash.Brightness = 3.2
	flash.Shadows = false
	flash.Parent = anchor

	local brown = Color3.fromRGB(88, 64, 46)
	local greyGreen = Color3.fromRGB(76, 88, 72)
	local pieces = {}
	for i = 1, 7 do
		local ang = (i / 7) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local p = makeFxPart("Part", Vector3.new(0.85, 0.08, 0.6), (i % 2 == 0) and brown or greyGreen, Enum.Material.Fabric, 0)
		p.Position = position
		p.Parent = workspace
		pieces[i] = {
			part = p,
			dir = Vector3.new(math.cos(ang), 0, math.sin(ang)),
			speed = rng:NextNumber(5, 9),
			upVel = rng:NextNumber(7, 11),
			spin = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8)),
		}
	end

	table.insert(transients, {
		update = function(now)
			local elapsed = now - start
			if elapsed >= 1.1 then
				for _, info in ipairs(pieces) do
					info.part:Destroy()
				end
				anchor:Destroy()
				return false
			end
			local u = elapsed / 1.1
			if elapsed < 0.4 then
				flash.Brightness = 3.2 * (1 - elapsed / 0.4)
			elseif flash.Enabled then
				flash.Enabled = false
			end
			for _, info in ipairs(pieces) do
				local swirl = elapsed * 3.5
				local cs, sn = math.cos(swirl), math.sin(swirl)
				local dx = info.dir.X * cs - info.dir.Z * sn
				local dz = info.dir.X * sn + info.dir.Z * cs
				local r = info.speed * elapsed
				local y = info.upVel * elapsed - 7.5 * elapsed * elapsed
				local pos = position + Vector3.new(dx * r, y, dz * r)
				info.part.CFrame = CFrame.new(pos) * CFrame.Angles(info.spin.X * elapsed, info.spin.Y * elapsed, info.spin.Z * elapsed)
				info.part.Transparency = u * u
			end
			return true
		end,
	})
	updateLoopState()
end

-- Echo setup & FX

local function updateEchoCalmVisuals(e)
	local calm = e.calm
	for part, info in pairs(e.parts) do
		part.Color = info.ghostColor:Lerp(WARM_GOLD, calm * 0.85)
	end
	if e.light then
		e.light.Color = ECHO_LIGHT_BLUE:Lerp(WARM_GOLD, calm)
	end
	if e.smoke then
		e.smoke.Color = ColorSequence.new(GHOST_BLUE:Lerp(WARM_GOLD, calm))
	end
	if e.beam then
		e.beam.Color = BEAM_BLUE:Lerp(WARM_GOLD, calm)
	end
end

local function updateEchoBeam(e)
	local wantBeam = (e.folderType == "Guests") and (e.pose ~= "Rest") and (e.root ~= nil)
	if wantBeam and not e.beam then
		local beam = makeFxPart("Part", Vector3.new(130, 1.2, 1.2), BEAM_BLUE:Lerp(WARM_GOLD, e.calm), Enum.Material.Neon, 0.72)
		beam.Shape = Enum.PartType.Cylinder
		beam.CFrame = CFrame.new(e.root.Position + Vector3.new(0, 71, 0)) * CFrame.Angles(0, 0, math.rad(90))
		beam.Parent = e.model
		e.beam = beam
	elseif not wantBeam and e.beam then
		e.beam:Destroy()
		e.beam = nil
	elseif e.beam and e.root then
		e.beam.CFrame = CFrame.new(e.root.Position + Vector3.new(0, 71, 0)) * CFrame.Angles(0, 0, math.rad(90))
	end
end

local function triggerEchoRest(e)
	if e.restStarted then
		return
	end
	e.restStarted = true
	e.restStart = os.clock()
	e.restStartPitch = -math.rad(35) * (1 - e.calm)
	if e.beam then
		e.beam:Destroy()
		e.beam = nil
	end
	if e.root then
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(0, -2.8, 0)
		att.Parent = e.root

		local sparks = Instance.new("ParticleEmitter")
		sparks.Enabled = false
		sparks.Rate = 36
		sparks.Lifetime = NumberRange.new(0.6, 1.2)
		sparks.Speed = NumberRange.new(1.5, 4)
		sparks.Acceleration = Vector3.new(0, 6, 0)
		sparks.SpreadAngle = Vector2.new(60, 60)
		sparks.Size = NumberSequence.new(0.22, 0)
		sparks.Color = ColorSequence.new(WARM_GOLD)
		sparks.LightEmission = 0.9
		sparks.Parent = att
		e.restSparks = sparks
	end
end

local function triggerEchoDead(e)
	if e.dead then
		return
	end
	e.dead = true
	e.deadStart = os.clock()
	if e.smoke then
		e.smoke.Enabled = false
	end
	if e.root then
		local att = Instance.new("Attachment")
		att.Parent = e.root
		local burst = Instance.new("ParticleEmitter")
		burst.Enabled = false
		burst.Lifetime = NumberRange.new(0.7, 1.2)
		burst.Size = NumberSequence.new(0.9, 2.5)
		burst.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		burst.Speed = NumberRange.new(2.5, 6.5)
		burst.SpreadAngle = Vector2.new(180, 180)
		burst.Drag = 3
		burst.Color = ColorSequence.new(GHOST_BLUE)
		burst.Parent = att
		burst:Emit(28)
		e.deadBurstAtt = att
	end
end

local function setupEcho(model, folderType)
	if echoes[model] then
		return
	end
	local e = {
		model = model,
		folderType = folderType,
		cleaned = false,
		conns = {},
		tracks = {},
		motors = {},
		parts = {},
		headDecals = {},
		root = nil,
		smokeAtt = nil,
		smoke = nil,
		light = nil,
		beam = nil,
		restSparks = nil,
		deadBurstAtt = nil,
		pose = model:GetAttribute("Pose") or "Kneel",
		calm = clamp01(model:GetAttribute("Calm") or 0),
		headYaw = 0,
		legDrop = nil,
		restStarted = false,
		restStart = 0,
		restStartPitch = 0,
		lastAttack = model:GetAttribute("Attack") or 0,
		lastHurt = model:GetAttribute("Hurt") or 0,
		hurtUntil = 0,
		dead = false,
		deadStart = 0,
		lastPos = nil,
	}
	echoes[model] = e

	local function registerDescendant(d)
		if isJoint(d) then
			e.motors[d.Name] = d
		elseif d:IsA("BasePart") then
			if d.Name == "HumanoidRootPart" then
				e.root = d
				if not e.smokeAtt then
					local att = Instance.new("Attachment")
					att.Position = Vector3.new(0, -2.8, 0)
					att.Parent = d
					e.smokeAtt = att

					local smoke = Instance.new("ParticleEmitter")
					smoke.Rate = 6
					smoke.Lifetime = NumberRange.new(1.5, 2.5)
					smoke.Speed = NumberRange.new(0.4, 1.0)
					smoke.SpreadAngle = Vector2.new(35, 35)
					smoke.Size = NumberSequence.new(0.8, 1.8)
					smoke.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.25, 0.72),
						NumberSequenceKeypoint.new(1, 1),
					})
					smoke.Color = ColorSequence.new(GHOST_BLUE:Lerp(WARM_GOLD, e.calm))
					smoke.Parent = att
					e.smoke = smoke
				end
				if not e.light then
					local light = Instance.new("PointLight")
					light.Color = ECHO_LIGHT_BLUE:Lerp(WARM_GOLD, e.calm)
					light.Range = 12
					light.Brightness = 1.2
					light.Shadows = false
					light.Parent = d
					e.light = light
				end
				updateEchoBeam(e)
				if e.pose == "Rest" and not e.restStarted then
					triggerEchoRest(e)
				end
			else
				local ghostColor = d.Color:Lerp(GHOST_BLUE, 0.65)
				e.parts[d] = {
					origColor = d.Color,
					ghostColor = ghostColor,
				}
				d.Color = ghostColor:Lerp(WARM_GOLD, e.calm * 0.85)
				d.Material = Enum.Material.SmoothPlastic
				d.CastShadow = false
				d.LocalTransparencyModifier = 0.35
				if d.Name == "LeftLowerLeg" then
					e.legDrop = d.Size.Y
				end
			end
		elseif d:IsA("Decal") then
			if d.Parent and d.Parent.Name == "Head" then
				e.headDecals[d] = d.Transparency
			end
		elseif d:IsA("Humanoid") or d:IsA("AnimationController") then
			ensureAnimator(model)
		end
	end

	local function unregisterDescendant(d)
		if isJoint(d) then
			if e.motors[d.Name] == d then
				e.motors[d.Name] = nil
			end
		elseif d == e.root then
			e.root = nil
		elseif e.parts[d] then
			e.parts[d] = nil
		elseif e.headDecals[d] then
			e.headDecals[d] = nil
		end
	end

	for _, d in ipairs(model:GetDescendants()) do
		registerDescendant(d)
	end

	table.insert(e.conns, model.DescendantAdded:Connect(registerDescendant))
	table.insert(e.conns, model.DescendantRemoving:Connect(unregisterDescendant))

	if folderType == "Guests" then
		table.insert(e.conns, model:GetAttributeChangedSignal("Pose"):Connect(function()
			e.pose = model:GetAttribute("Pose") or "Kneel"
			if e.pose == "Rest" then
				triggerEchoRest(e)
			else
				updateEchoBeam(e)
			end
		end))
		table.insert(e.conns, model:GetAttributeChangedSignal("Calm"):Connect(function()
			e.calm = clamp01(model:GetAttribute("Calm") or 0)
			updateEchoCalmVisuals(e)
		end))
	else
		table.insert(e.conns, model:GetAttributeChangedSignal("Attack"):Connect(function()
			local val = model:GetAttribute("Attack") or 0
			if val > e.lastAttack then
				e.lastAttack = val
				local slash = getTrack(e, "toolslash", ANIM_TOOLSLASH, false, Enum.AnimationPriority.Action)
				if slash then
					local windup = model:GetAttribute("Windup") or 0.45
					local len = slash.Length > 0 and slash.Length or 0.75
					local speed = math.clamp((len * 0.6) / math.max(windup, 0.1), 0.35, 3.0)
					slash:Play(0.08, 1, speed)
				end
			else
				e.lastAttack = val
			end
		end))
		table.insert(e.conns, model:GetAttributeChangedSignal("Hurt"):Connect(function()
			local val = model:GetAttribute("Hurt") or 0
			if val > e.lastHurt then
				e.hurtUntil = os.clock() + 0.15
			end
			e.lastHurt = val
		end))
		table.insert(e.conns, model:GetAttributeChangedSignal("Dead"):Connect(function()
			if model:GetAttribute("Dead") == true then
				triggerEchoDead(e)
			end
		end))
	end

	local function cleanup()
		if e.cleaned then
			return
		end
		e.cleaned = true
		echoes[model] = nil
		for _, c in ipairs(e.conns) do
			c:Disconnect()
		end
		if e.beam then
			e.beam:Destroy()
		end
		if e.smokeAtt then
			e.smokeAtt:Destroy()
		end
		if e.light then
			e.light:Destroy()
		end
		if e.restSparks and e.restSparks.Parent then
			e.restSparks.Parent:Destroy()
		end
		if e.deadBurstAtt then
			e.deadBurstAtt:Destroy()
		end
		updateLoopState()
	end

	table.insert(e.conns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			cleanup()
		end
	end))
	table.insert(e.conns, model.Destroying:Connect(cleanup))

	if folderType == "Guests" and e.pose == "Rest" then
		triggerEchoRest(e)
	elseif folderType == "Enemies" and model:GetAttribute("Dead") == true then
		triggerEchoDead(e)
	end
	updateLoopState()
end

local function fxEchoWake(position)
	local start = os.clock()
	local segCount = 16
	local segs = {}
	for i = 1, segCount do
		local p = makeFxPart("Part", Vector3.new(1, 0.16, 0.25), BEAM_BLUE, Enum.Material.Neon, 0.15)
		p.Parent = workspace
		segs[i] = p
	end

	local flashPart = makeFxPart("Part", Vector3.new(0.2, 0.2, 0.2), BEAM_BLUE, Enum.Material.SmoothPlastic, 1)
	flashPart.Position = position + Vector3.new(0, 1.5, 0)
	flashPart.Parent = workspace

	local light = Instance.new("PointLight")
	light.Color = BEAM_BLUE
	light.Range = 18
	light.Brightness = 3.5
	light.Shadows = false
	light.Parent = flashPart

	table.insert(transients, {
		update = function(now)
			local elapsed = now - start
			if elapsed >= 0.6 then
				for _, p in ipairs(segs) do
					p:Destroy()
				end
				flashPart:Destroy()
				return false
			end
			local u = elapsed / 0.6
			local radius = 0.5 + 11.5 * (1 - (1 - u) * (1 - u))
			local segLen = (2 * math.pi * radius) / segCount * 1.08
			local trans = 0.15 + 0.85 * u
			for i = 1, segCount do
				local ang = (i / segCount) * math.pi * 2
				local p = segs[i]
				p.Size = Vector3.new(segLen, 0.16, 0.25)
				p.Transparency = trans
				local pos = position + Vector3.new(math.cos(ang) * radius, 0.12, math.sin(ang) * radius)
				p.CFrame = CFrame.new(pos) * CFrame.Angles(0, -ang + math.pi * 0.5, 0)
			end
			if elapsed < 0.35 then
				light.Brightness = 3.5 * (1 - elapsed / 0.35)
			else
				light.Brightness = 0
			end
			return true
		end,
	})
	updateLoopState()
end

-- False dawn

local function destroyFalseDawnVisuals(fd)
	if fd.sunCore then
		fd.sunCore:Destroy()
	end
	if fd.sunHalo1 then
		fd.sunHalo1:Destroy()
	end
	if fd.sunHalo2 then
		fd.sunHalo2:Destroy()
	end
	for _, b in ipairs(fd.birds) do
		b.leftWing:Destroy()
		b.rightWing:Destroy()
	end
	if fd.ashPart then
		fd.ashPart:Destroy()
	end
end

local function spawnBirdAsh(pos)
	local att = Instance.new("Attachment")
	att.WorldPosition = pos
	att.Parent = workspace.Terrain

	local ash = Instance.new("ParticleEmitter")
	ash.Enabled = false
	ash.Lifetime = NumberRange.new(0.8, 1.3)
	ash.Speed = NumberRange.new(0.8, 2.2)
	ash.Acceleration = Vector3.new(0, -4, 0)
	ash.SpreadAngle = Vector2.new(120, 120)
	ash.Size = NumberSequence.new(0.22, 0)
	ash.Color = ColorSequence.new(Color3.fromRGB(32, 30, 34))
	ash.Transparency = NumberSequence.new(0.2, 1)
	ash.Parent = att
	ash:Emit(8)

	task.delay(1.5, function()
		att:Destroy()
	end)
end

local function spawnEmberWisp(pos)
	local att = Instance.new("Attachment")
	att.WorldPosition = pos
	att.Parent = workspace.Terrain

	local wisp = Instance.new("ParticleEmitter")
	wisp.Enabled = false
	wisp.Lifetime = NumberRange.new(1.5, 2.5)
	wisp.Speed = NumberRange.new(4, 10)
	wisp.Acceleration = Vector3.new(0, 6, 0)
	wisp.SpreadAngle = Vector2.new(30, 30)
	wisp.Size = NumberSequence.new(12, 32)
	wisp.Color = ColorSequence.new(Color3.fromRGB(55, 50, 52))
	wisp.Transparency = NumberSequence.new(0.4, 1)
	wisp.Parent = att
	wisp:Emit(10)

	task.delay(2.8, function()
		att:Destroy()
	end)
end

local function startFalseDawnGlow()
	if falseDawn then
		destroyFalseDawnVisuals(falseDawn)
		falseDawn = nil
	end

	local start = os.clock()
	local sunCore = makeFxPart("Part", Vector3.new(60, 60, 60), WARM_GOLD, Enum.Material.Neon, 0.05)
	sunCore.Shape = Enum.PartType.Ball
	sunCore.Parent = workspace

	local sunHalo1 = makeFxPart("Part", Vector3.new(86, 86, 86), Color3.fromRGB(255, 195, 90), Enum.Material.Neon, 0.72)
	sunHalo1.Shape = Enum.PartType.Ball
	sunHalo1.Parent = workspace

	local sunHalo2 = makeFxPart("Part", Vector3.new(120, 120, 120), Color3.fromRGB(255, 175, 80), Enum.Material.Neon, 0.88)
	sunHalo2.Shape = Enum.PartType.Ball
	sunHalo2.Parent = workspace

	local birds = {}
	local birdColor = Color3.fromRGB(16, 16, 20)
	for i = 1, 9 do
		local lw = makeFxPart("WedgePart", Vector3.new(1.1, 0.08, 0.55), birdColor, Enum.Material.SmoothPlastic, 0)
		local rw = makeFxPart("WedgePart", Vector3.new(1.1, 0.08, 0.55), birdColor, Enum.Material.SmoothPlastic, 0)
		lw.Parent = workspace
		rw.Parent = workspace
		birds[i] = {
			leftWing = lw,
			rightWing = rw,
			radius = rng:NextNumber(60, 90),
			theta0 = (i / 9) * math.pi * 2 + rng:NextNumber(-0.25, 0.25),
			angSpeed = rng:NextNumber(0.35, 0.55),
			startY = rng:NextNumber(12, 20),
			topY = rng:NextNumber(38, 56),
			phase = rng:NextNumber(0, math.pi * 2),
		}
	end

	local fd
	fd = {
		mode = "Glow",
		start = start,
		sunCore = sunCore,
		sunHalo1 = sunHalo1,
		sunHalo2 = sunHalo2,
		sunWay = Vector3.new(0.99, 0.1, 0),
		birds = birds,
		birdsCleared = false,
		ashPart = nil,
		update = function(now)
			local cam = workspace.CurrentCamera
			local camPos = cam and cam.CFrame.Position or Vector3.new(0, 10, 0)
			local elapsed = now - fd.start

			if fd.mode == "Glow" then
				local fadeIn = clamp01(elapsed / 0.6)
				-- Over the sun of the sky, so that there is only one, and it rises with it
				local way = Lighting:GetSunDirection()
				if way.Y > 0 then
					fd.sunWay = way
				end
				local sunPos = camPos + fd.sunWay * 420
				sunCore.Position = sunPos
				sunHalo1.Position = sunPos
				sunHalo2.Position = sunPos
				sunCore.Transparency = 1 - 0.95 * fadeIn
				sunHalo1.Transparency = 1 - 0.28 * fadeIn
				sunHalo2.Transparency = 1 - 0.12 * fadeIn

				if not fd.birdsCleared then
					if elapsed >= 6 then
						fd.birdsCleared = true
						for _, b in ipairs(fd.birds) do
							spawnBirdAsh(b.leftWing.Position)
							b.leftWing:Destroy()
							b.rightWing:Destroy()
						end
						table.clear(fd.birds)
					else
						local flightTime = math.min(elapsed, 5)
						local climbU = smoothstep(math.min(flightTime / 2.6, 1))
						local flapping = elapsed < 5
						for _, b in ipairs(fd.birds) do
							local theta = b.theta0 + b.angSpeed * flightTime
							local bx = camPos.X + math.cos(theta) * b.radius
							local bz = camPos.Z + math.sin(theta) * b.radius
							local by = camPos.Y + b.startY + (b.topY - b.startY) * climbU
							local pos = Vector3.new(bx, by, bz)
							local tangent = Vector3.new(-math.sin(theta), 0, math.cos(theta))
							local cf = CFrame.lookAt(pos, pos + tangent)
							local flap = flapping and (math.sin(elapsed * 14 + b.phase) * 0.65) or 0
							b.leftWing.CFrame = cf * CFrame.Angles(0, 0, flap) * CFrame.new(-0.55, 0, 0)
							b.rightWing.CFrame = cf * CFrame.Angles(0, 0, -flap) * CFrame.new(0.55, 0, 0)
						end
					end
				end
				return true
			else
				local darkElapsed = now - fd.darkStart
				local sunPos = camPos + fd.sunWay * 420
				if fd.sunCore then
					if darkElapsed < 0.5 then
						local u = darkElapsed / 0.5
						local sz = 60 - 55 * u
						fd.sunCore.Size = Vector3.new(sz, sz, sz)
						fd.sunCore.Color = WARM_GOLD:Lerp(Color3.fromRGB(220, 45, 25), u)
						fd.sunCore.Position = sunPos
						if fd.sunHalo1 then
							local h1 = 86 * (1 - 0.8 * u)
							fd.sunHalo1.Size = Vector3.new(h1, h1, h1)
							fd.sunHalo1.Transparency = 0.72 + 0.28 * u
							fd.sunHalo1.Position = sunPos
						end
						if fd.sunHalo2 then
							local h2 = 120 * (1 - 0.8 * u)
							fd.sunHalo2.Size = Vector3.new(h2, h2, h2)
							fd.sunHalo2.Transparency = 0.88 + 0.12 * u
							fd.sunHalo2.Position = sunPos
						end
					elseif darkElapsed < 0.75 then
						local u = (darkElapsed - 0.5) / 0.25
						local flare = math.sin(u * math.pi)
						local sz = 5 + 12 * flare
						fd.sunCore.Size = Vector3.new(sz, sz, sz)
						fd.sunCore.Color = Color3.fromRGB(255, 80, 35)
						fd.sunCore.Transparency = 0.1 + 0.35 * u
						fd.sunCore.Position = sunPos
						if fd.sunHalo1 then
							fd.sunHalo1:Destroy()
							fd.sunHalo1 = nil
						end
						if fd.sunHalo2 then
							fd.sunHalo2:Destroy()
							fd.sunHalo2 = nil
						end
					elseif darkElapsed < 1.0 then
						local u = (darkElapsed - 0.75) / 0.25
						local sz = math.max(5 * (1 - u), 0.2)
						fd.sunCore.Size = Vector3.new(sz, sz, sz)
						fd.sunCore.Transparency = 0.45 + 0.55 * u
						fd.sunCore.Position = sunPos
					else
						spawnEmberWisp(sunPos)
						fd.sunCore:Destroy()
						fd.sunCore = nil
					end
				end

				if fd.ashPart then
					fd.ashPart.Position = camPos + Vector3.new(0, 16, 0)
					if darkElapsed >= 6 and fd.ashEmitter.Enabled then
						fd.ashEmitter.Enabled = false
					end
				end

				if darkElapsed >= 12 then
					destroyFalseDawnVisuals(fd)
					return false
				end
				return true
			end
		end,
	}

	falseDawn = fd
	updateLoopState()
end

local function triggerFalseDawnDark()
	if not falseDawn then
		falseDawn = {
			mode = "Dark",
			darkStart = os.clock(),
			sunCore = nil,
			sunHalo1 = nil,
			sunHalo2 = nil,
			birds = {},
			birdsCleared = true,
			ashPart = nil,
			ashEmitter = nil,
			update = nil,
		}
		local fd = falseDawn
		fd.update = function(now)
			local cam = workspace.CurrentCamera
			local camPos = cam and cam.CFrame.Position or Vector3.new(0, 10, 0)
			local darkElapsed = now - fd.darkStart
			if fd.ashPart then
				fd.ashPart.Position = camPos + Vector3.new(0, 16, 0)
				if darkElapsed >= 6 and fd.ashEmitter.Enabled then
					fd.ashEmitter.Enabled = false
				end
			end
			if darkElapsed >= 12 then
				destroyFalseDawnVisuals(fd)
				return false
			end
			return true
		end
	else
		for _, b in ipairs(falseDawn.birds) do
			b.leftWing:Destroy()
			b.rightWing:Destroy()
		end
		table.clear(falseDawn.birds)
		falseDawn.birdsCleared = true
		falseDawn.mode = "Dark"
		falseDawn.darkStart = os.clock()
	end

	local ashPart = makeFxPart("Part", Vector3.new(48, 4, 48), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, 1)
	ashPart.Parent = workspace

	local ash = Instance.new("ParticleEmitter")
	ash.Rate = 14
	ash.Lifetime = NumberRange.new(4, 6)
	ash.Speed = NumberRange.new(0.5, 1.5)
	ash.Acceleration = Vector3.new(0.4, -2.5, 0.2)
	ash.Size = NumberSequence.new(0.18, 0.12)
	ash.Color = ColorSequence.new(Color3.fromRGB(35, 32, 34))
	ash.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.2),
		NumberSequenceKeypoint.new(0.85, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	ash.RotSpeed = NumberRange.new(-90, 90)
	ash.Drag = 1.5
	ash.Parent = ashPart

	falseDawn.ashPart = ashPart
	falseDawn.ashEmitter = ash
	updateLoopState()
end

local function clearFalseDawn()
	if falseDawn then
		destroyFalseDawnVisuals(falseDawn)
		falseDawn = nil
		updateLoopState()
	end
end

-- Folder & remote wiring

local function onFolderChildAdded(child, folderType)
	if not child:IsA("Model") then
		return
	end
	if child.Name == "Stranger" and folderType == "Guests" then
		setupStranger(child)
	elseif child.Name == "Echo" then
		setupEcho(child, folderType)
	end
end

local guests = workspace:WaitForChild("Guests")
for _, child in ipairs(guests:GetChildren()) do
	onFolderChildAdded(child, "Guests")
end
guests.ChildAdded:Connect(function(child)
	onFolderChildAdded(child, "Guests")
end)

local function hookEnemiesFolder(folder)
	for _, child in ipairs(folder:GetChildren()) do
		onFolderChildAdded(child, "Enemies")
	end
	folder.ChildAdded:Connect(function(child)
		onFolderChildAdded(child, "Enemies")
	end)
end

local enemies = workspace:FindFirstChild("Enemies")
if enemies then
	hookEnemiesFolder(enemies)
else
	local conn
	conn = workspace.ChildAdded:Connect(function(child)
		if child.Name == "Enemies" then
			conn:Disconnect()
			hookEnemiesFolder(child)
		end
	end)
end

task.spawn(function()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local initial = runState:GetAttribute("FalseDawn")
	if initial == "Glow" then
		startFalseDawnGlow()
	end
	runState:GetAttributeChangedSignal("FalseDawn"):Connect(function()
		local state = runState:GetAttribute("FalseDawn")
		if state == "Glow" then
			startFalseDawnGlow()
		elseif state == "Dark" then
			triggerFalseDawnDark()
		else
			clearFalseDawn()
		end
	end)
end)

task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local fxRemote = remotes:WaitForChild("Fx")
	fxRemote.OnClientEvent:Connect(function(name, position)
		if typeof(position) ~= "Vector3" then
			return
		end
		if name == "strangerCough" then
			fxStrangerCough(position)
		elseif name == "strangerClink" then
			fxStrangerClink(position)
		elseif name == "hoodOff" then
			fxHoodOff(position)
		elseif name == "echoWake" then
			fxEchoWake(position)
		end
	end)
end)
