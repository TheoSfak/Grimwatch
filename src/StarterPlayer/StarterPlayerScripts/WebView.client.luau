-- Spider web that flies and sticks, and the venom in the blood

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local fxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx")

local WEB_COLOR = Color3.fromRGB(242, 245, 250)
local VENOM_BUBBLE_COLOR = Color3.fromRGB(120, 210, 80)
local VENOM_EDGE_COLOR = Color3.fromRGB(70, 150, 40)

local fxFolder = Instance.new("Folder")
fxFolder.Name = "WebViewFx"
fxFolder.Parent = Workspace

local partPool = {}
local activeSteps = {}
local stepConn = nil

local function getPart()
	local p = table.remove(partPool)
	if not p then
		p = Instance.new("Part")
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = false
	p.Transparency = 0
	p.Shape = Enum.PartType.Block
	p.Material = Enum.Material.Fabric
	p.Color = WEB_COLOR
	p.Parent = fxFolder
	return p
end

local function releasePart(p)
	p.Parent = nil
	for _, child in p:GetChildren() do
		child:Destroy()
	end
	table.insert(partPool, p)
end

local function stopSteppingIfIdle()
	if #activeSteps == 0 and stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
end

local function addStep(fn)
	table.insert(activeSteps, fn)
	if not stepConn then
		stepConn = RunService.RenderStepped:Connect(function(dt)
			for i = #activeSteps, 1, -1 do
				if activeSteps[i](dt) then
					table.remove(activeSteps, i)
				end
			end
			stopSteppingIfIdle()
		end)
	end
end

local function makeWeld(part0, part1, offset)
	part1.Anchored = false
	part1.Massless = true
	part1.CFrame = part0.CFrame * offset
	part1.Parent = part0
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = part0
	weld.Part1 = part1
	weld.Parent = part1
end

local function safeLook(fromPos, toPos)
	local delta = toPos - fromPos
	if delta.Magnitude < 1e-4 then
		return CFrame.new(fromPos)
	end
	return CFrame.lookAt(fromPos, toPos)
end

-- Projectile splat on landing
local function spawnSplat(pos)
	local splatParts = {}
	local fadeInfo = TweenInfo.new(2.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for i = 1, 7 do
		local strand = getPart()
		local len = 5.4 + (i % 2) * 0.6
		strand.Size = Vector3.new(0.14, 0.04, len)
		local yaw = (i - 1) * (math.pi / 7) + (math.random() - 0.5) * 0.12
		strand.CFrame = CFrame.new(pos.X, pos.Y + 0.03, pos.Z) * CFrame.Angles(0, yaw, 0)
		TweenService:Create(strand, fadeInfo, { Transparency = 1 }):Play()
		table.insert(splatParts, strand)
	end

	local emitterHost = getPart()
	emitterHost.Size = Vector3.new(0.2, 0.2, 0.2)
	emitterHost.Transparency = 1
	emitterHost.CFrame = CFrame.new(pos.X, pos.Y + 0.1, pos.Z)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Color = ColorSequence.new(WEB_COLOR)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = NumberRange.new(0.35, 0.65)
	emitter.Speed = NumberRange.new(4, 9)
	emitter.SpreadAngle = Vector2.new(75, 75)
	emitter.Acceleration = Vector3.new(0, -18, 0)
	emitter.Parent = emitterHost
	emitter:Emit(12)

	task.delay(2.4, function()
		for _, p in splatParts do
			releasePart(p)
		end
		releasePart(emitterHost)
	end)
end

-- Arcing web spit projectile
local function playWebSpit(fromPos, toPos)
	local dist = (toPos - fromPos).Magnitude
	local duration = math.max(dist / 55, 0.05)

	local ball = getPart()
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(1.1, 1.1, 1.1)

	local trails = {}
	local trailOffsets = {}
	for i = 1, 5 do
		local strand = getPart()
		strand.Size = Vector3.new(0.08, 0.08, 1.4 + (i % 2) * 0.4)
		local angle = (i - 1) * (math.pi * 2 / 5)
		local offset = CFrame.new(math.cos(angle) * 0.28, math.sin(angle) * 0.28, 0.95)
			* CFrame.Angles(math.sin(angle) * 0.12, math.cos(angle) * 0.12, 0)
		table.insert(trails, strand)
		table.insert(trailOffsets, offset)
	end

	local elapsed = 0
	local function arcPos(alpha)
		return fromPos:Lerp(toPos, alpha) + Vector3.new(0, 10 * alpha * (1 - alpha), 0)
	end

	addStep(function(dt)
		elapsed += dt
		local alpha = math.clamp(elapsed / duration, 0, 1)
		local pos = arcPos(alpha)
		local nextPos = arcPos(math.min(alpha + 0.02, 1))
		local cf = safeLook(pos, nextPos) * CFrame.Angles(0, 0, elapsed * 4.5)

		ball.CFrame = cf
		for i, strand in trails do
			strand.CFrame = cf * trailOffsets[i]
		end

		if alpha >= 1 then
			releasePart(ball)
			for _, strand in trails do
				releasePart(strand)
			end
			spawnSplat(toPos)
			return true
		end
		return false
	end)
end

-- Short cut burst
local function playWebCut(pos)
	local pieces = {}
	for i = 1, 8 do
		local strand = getPart()
		strand.Size = Vector3.new(0.07, 0.07, 0.75 + (i % 3) * 0.2)
		local yaw = (i - 1) * (math.pi / 4) + (math.random() - 0.5) * 0.3
		local speed = 5 + math.random() * 4
		local vel = Vector3.new(math.cos(yaw) * speed, 4 + math.random() * 3.5, math.sin(yaw) * speed)
		local rotSpeed = Vector3.new((math.random() - 0.5) * 10, (math.random() - 0.5) * 10, (math.random() - 0.5) * 10)
		table.insert(pieces, {
			part = strand,
			pos = pos,
			vel = vel,
			rot = Vector3.new(math.random() * 3, yaw, math.random() * 3),
			rotSpeed = rotSpeed,
		})
	end

	local elapsed = 0
	local duration = 0.5
	addStep(function(dt)
		elapsed += dt
		local alpha = math.clamp(elapsed / duration, 0, 1)
		for _, item in pieces do
			item.vel += Vector3.new(0, -32 * dt, 0)
			item.pos += item.vel * dt
			item.rot += item.rotSpeed * dt
			item.part.CFrame = CFrame.new(item.pos) * CFrame.Angles(item.rot.X, item.rot.Y, item.rot.Z)
			item.part.Transparency = alpha
		end
		if alpha >= 1 then
			for _, item in pieces do
				releasePart(item.part)
			end
			return true
		end
		return false
	end)
end

fxRemote.OnClientEvent:Connect(function(name, position, extra)
	if name == "webSpit" and typeof(position) == "Vector3" and typeof(extra) == "Vector3" then
		playWebSpit(position, extra)
	elseif name == "webCut" and typeof(position) == "Vector3" then
		playWebCut(position)
	end
end)

-- Own-player screen venom vignette
local venomGui = Instance.new("ScreenGui")
venomGui.Name = "VenomEdge"
venomGui.ResetOnSpawn = false
venomGui.IgnoreGuiInset = true
venomGui.DisplayOrder = 0
venomGui.Enabled = false
venomGui.Parent = localPlayer:WaitForChild("PlayerGui")

local edgeFrames = {}
local edgeTweens = {}
local venomVisible = false

local edgeSpecs = {
	{ pos = UDim2.fromScale(0, 0), size = UDim2.fromScale(1, 0.12), rot = 90 },
	{ pos = UDim2.fromScale(0, 0.88), size = UDim2.fromScale(1, 0.12), rot = -90 },
	{ pos = UDim2.fromScale(0, 0), size = UDim2.fromScale(0.12, 1), rot = 0 },
	{ pos = UDim2.fromScale(0.88, 0), size = UDim2.fromScale(0.12, 1), rot = 180 },
}

for _, spec in edgeSpecs do
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = VENOM_EDGE_COLOR
	frame.BackgroundTransparency = 1
	frame.Position = spec.pos
	frame.Size = spec.size
	frame.Active = false
	frame.Selectable = false
	frame.Parent = venomGui

	local grad = Instance.new("UIGradient")
	grad.Rotation = spec.rot
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	grad.Parent = frame
	table.insert(edgeFrames, frame)
end

local function clearEdgeTweens()
	for _, tw in edgeTweens do
		tw:Cancel()
	end
	table.clear(edgeTweens)
end

local function setVenomOverlay(on)
	if on == venomVisible then
		return
	end
	venomVisible = on
	clearEdgeTweens()

	if on then
		venomGui.Enabled = true
		local inInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local pulseInfo = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		local finishedCount = 0
		for _, frame in edgeFrames do
			local tw = TweenService:Create(frame, inInfo, { BackgroundTransparency = 0.55 })
			table.insert(edgeTweens, tw)
			tw.Completed:Connect(function(state)
				if state ~= Enum.PlaybackState.Completed or not venomVisible then
					return
				end
				finishedCount += 1
				if finishedCount == #edgeFrames then
					clearEdgeTweens()
					for _, f in edgeFrames do
						local ptw = TweenService:Create(f, pulseInfo, { BackgroundTransparency = 0.75 })
						table.insert(edgeTweens, ptw)
						ptw:Play()
					end
				end
			end)
			tw:Play()
		end
	else
		local outInfo = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local finishedCount = 0
		for _, frame in edgeFrames do
			local tw = TweenService:Create(frame, outInfo, { BackgroundTransparency = 1 })
			table.insert(edgeTweens, tw)
			tw.Completed:Connect(function(state)
				if state ~= Enum.PlaybackState.Completed or venomVisible then
					return
				end
				finishedCount += 1
				if finishedCount == #edgeFrames then
					venomGui.Enabled = false
				end
			end)
			tw:Play()
		end
	end
end

-- Player character Webbed strands and Venom bubbles
local WEBBED_SPECS = {
	{ limb = "LeftLowerLeg", size = Vector3.new(1.15, 0.09, 1.15), y = 0.15, tilt = Vector3.new(10, 0, -14) },
	{ limb = "LeftLowerLeg", size = Vector3.new(1.12, 0.09, 1.12), y = -0.22, tilt = Vector3.new(-12, 20, 10) },
	{ limb = "RightLowerLeg", size = Vector3.new(1.15, 0.09, 1.15), y = 0.18, tilt = Vector3.new(-10, 0, 14) },
	{ limb = "RightLowerLeg", size = Vector3.new(1.12, 0.09, 1.12), y = -0.2, tilt = Vector3.new(12, -20, -10) },
	{ limb = "LeftFoot", size = Vector3.new(1.15, 0.09, 1.18), y = 0.05, tilt = Vector3.new(8, 12, -8) },
	{ limb = "RightFoot", size = Vector3.new(1.15, 0.09, 1.18), y = 0.05, tilt = Vector3.new(-8, -12, 8) },
}

local function watchPlayer(player)
	local webParts = {}
	local venomEmitter = nil
	local charConn = nil

	local function clearWeb()
		for _, p in webParts do
			p:Destroy()
		end
		table.clear(webParts)
	end

	local function clearVenom()
		if venomEmitter then
			venomEmitter:Destroy()
			venomEmitter = nil
		end
	end

	local function syncCharacter()
		local char = player.Character
		clearWeb()
		clearVenom()

		if not char then
			if player == localPlayer then
				setVenomOverlay(player:GetAttribute("Venom") == true)
			end
			return
		end

		if player:GetAttribute("Webbed") == true then
			for _, spec in WEBBED_SPECS do
				local limb = char:FindFirstChild(spec.limb)
				if limb and limb:IsA("BasePart") then
					local strand = Instance.new("Part")
					strand.Name = "WebStrand"
					strand.Material = Enum.Material.Fabric
					strand.Color = WEB_COLOR
					strand.CanCollide = false
					strand.CanTouch = false
					strand.CanQuery = false
					strand.CastShadow = false
					strand.Size = Vector3.new(limb.Size.X * spec.size.X, spec.size.Y, limb.Size.Z * spec.size.Z)
					local offset = CFrame.new(0, limb.Size.Y * spec.y, 0)
						* CFrame.Angles(math.rad(spec.tilt.X), math.rad(spec.tilt.Y), math.rad(spec.tilt.Z))
					makeWeld(limb, strand, offset)
					table.insert(webParts, strand)
				end
			end
		end

		local hasVenom = player:GetAttribute("Venom") == true
		if player == localPlayer then
			setVenomOverlay(hasVenom)
		end

		if hasVenom then
			local torso = char:FindFirstChild("UpperTorso")
			if torso and torso:IsA("BasePart") then
				local emitter = Instance.new("ParticleEmitter")
				emitter.Name = "VenomBubbles"
				emitter.Rate = 7
				emitter.Color = ColorSequence.new(VENOM_BUBBLE_COLOR)
				emitter.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.14),
					NumberSequenceKeypoint.new(0.7, 0.2),
					NumberSequenceKeypoint.new(1, 0),
				})
				emitter.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.25),
					NumberSequenceKeypoint.new(1, 1),
				})
				emitter.Lifetime = NumberRange.new(0.7, 1.2)
				emitter.Speed = NumberRange.new(0.8, 1.8)
				emitter.SpreadAngle = Vector2.new(35, 35)
				emitter.Parent = torso
				venomEmitter = emitter
			end
		end
	end

	local function bindCharacter(char)
		if charConn then
			charConn:Disconnect()
			charConn = nil
		end
		syncCharacter()
		charConn = char.ChildAdded:Connect(function(child)
			if child.Name == "UpperTorso" or child.Name == "LeftLowerLeg" or child.Name == "RightLowerLeg" or child.Name == "LeftFoot" or child.Name == "RightFoot" then
				syncCharacter()
			end
		end)
	end

	local conns = {
		player:GetAttributeChangedSignal("Webbed"):Connect(syncCharacter),
		player:GetAttributeChangedSignal("Venom"):Connect(syncCharacter),
		player.CharacterAdded:Connect(bindCharacter),
		player.CharacterRemoving:Connect(function()
			if charConn then
				charConn:Disconnect()
				charConn = nil
			end
			clearWeb()
			clearVenom()
		end),
	}

	if player.Character then
		bindCharacter(player.Character)
	elseif player == localPlayer then
		setVenomOverlay(player:GetAttribute("Venom") == true)
	end

	player.AncestryChanged:Connect(function()
		if not player:IsDescendantOf(game) then
			if charConn then
				charConn:Disconnect()
			end
			for _, c in conns do
				c:Disconnect()
			end
			clearWeb()
			clearVenom()
		end
	end)
end

for _, p in Players:GetPlayers() do
	watchPlayer(p)
end
Players.PlayerAdded:Connect(watchPlayer)

-- Caught attribute on workspace.Enemies models
local function watchEnemy(model)
	if not model:IsA("Model") then
		return
	end
	local caughtParts = {}

	local function clearCaught()
		for _, p in caughtParts do
			p:Destroy()
		end
		table.clear(caughtParts)
	end

	local function syncCaught()
		clearCaught()
		local primary = model.PrimaryPart
		if model:GetAttribute("Caught") ~= true or not primary then
			return
		end
		local s = primary.Size
		for i = 1, 5 do
			local strand = Instance.new("Part")
			strand.Name = "CaughtStrand"
			strand.Material = Enum.Material.Fabric
			strand.Color = WEB_COLOR
			strand.CanCollide = false
			strand.CanTouch = false
			strand.CanQuery = false
			strand.CastShadow = false
			strand.Size = Vector3.new(s.X * 1.15, 0.1, s.Z * 1.15)
			local yOff = ((i - 3) / 5) * s.Y * 0.75
			local offset = CFrame.new(0, yOff, 0)
				* CFrame.Angles(math.rad((i - 3) * 14), math.rad(i * 36), math.rad((i % 2 == 0 and 12 or -12)))
			makeWeld(primary, strand, offset)
			table.insert(caughtParts, strand)
		end
	end

	local conns = {
		model:GetAttributeChangedSignal("Caught"):Connect(syncCaught),
		model:GetPropertyChangedSignal("PrimaryPart"):Connect(syncCaught),
	}
	syncCaught()

	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(game) then
			for _, c in conns do
				c:Disconnect()
			end
			clearCaught()
		end
	end)
end

local function bindEnemiesFolder(folder)
	for _, child in folder:GetChildren() do
		watchEnemy(child)
	end
	folder.ChildAdded:Connect(watchEnemy)
end

local enemiesFolder = Workspace:FindFirstChild("Enemies")
if enemiesFolder then
	bindEnemiesFolder(enemiesFolder)
else
	task.spawn(function()
		bindEnemiesFolder(Workspace:WaitForChild("Enemies"))
	end)
end
