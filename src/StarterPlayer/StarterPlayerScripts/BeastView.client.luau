-- Burning coal of the rook, the slam of the gargoyle, and creatures on fire

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local fxFolder = Instance.new("Folder")
fxFolder.Name = "BeastFx"
fxFolder.Parent = workspace

local PART_POOL_MAX = 200
local MAX_FIRES = 6
local FLAT_CYL = CFrame.Angles(0, 0, math.pi * 0.5)

local partPool = {}
local activeFx = {}
local activeFires = {}
local watchedEnemies = {}
local loopConn = nil
local shakeState = nil

local function acquirePart(shape, material, color, size, transparency)
	local p = table.remove(partPool)
	if not p then
		p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
	end
	p.Shape = shape
	p.Material = material
	p.Color = color
	p.Size = size
	p.Transparency = transparency or 0
	p.Parent = fxFolder
	return p
end

local function releasePart(p)
	for _, child in p:GetChildren() do
		child:Destroy()
	end
	p.Parent = nil
	if #partPool < PART_POOL_MAX then
		table.insert(partPool, p)
	else
		p:Destroy()
	end
end

local function releaseList(list)
	for _, p in list do
		releasePart(p)
	end
end

local function positionRing(parts, center, radius, yOffset, segLen, width, height, transparency, color)
	local count = #parts
	local step = (math.pi * 2) / count
	local base = CFrame.new(center.X, center.Y + yOffset, center.Z)
	local size = Vector3.new(width, height, segLen)
	for i = 1, count do
		local p = parts[i]
		p.Size = size
		p.Transparency = transparency
		if color then
			p.Color = color
		end
		p.CFrame = base * CFrame.Angles(0, step * (i - 1), 0) * CFrame.new(radius, 0, 0)
	end
end

local function createRing(center, radius, count, yOffset, segLen, width, height, color, transparency)
	local parts = table.create(count)
	local size = Vector3.new(width, height, segLen)
	for i = 1, count do
		parts[i] = acquirePart(Enum.PartType.Block, Enum.Material.Neon, color, size, transparency)
	end
	positionRing(parts, center, radius, yOffset, segLen, width, height, transparency)
	return parts
end

local function maybeStopLoop()
	if loopConn and #activeFx == 0 and not shakeState then
		loopConn:Disconnect()
		loopConn = nil
	end
end

local function onStep()
	local now = os.clock()
	for i = #activeFx, 1, -1 do
		local fx = activeFx[i]
		if not fx.update(now) then
			fx.cleanup()
			table.remove(activeFx, i)
		end
	end

	if shakeState then
		local hum = shakeState.hum
		local elapsed = now - shakeState.startTime
		local t = elapsed / shakeState.duration
		if t >= 1 or not hum.Parent then
			if hum.Parent then
				hum.CameraOffset = Vector3.zero
			end
			shakeState = nil
		else
			local falloff = (1 - t) * (1 - t)
			local phase = now * 46
			local ox = math.sin(phase) * shakeState.maxAmp * falloff
			local oy = math.cos(phase * 1.37) * shakeState.maxAmp * 0.8 * falloff
			hum.CameraOffset = Vector3.new(ox, oy, 0)
		end
	end

	maybeStopLoop()
end

local function ensureLoop()
	if not loopConn then
		loopConn = RunService.RenderStepped:Connect(onStep)
	end
end

local function addFx(fx)
	table.insert(activeFx, fx)
	ensureLoop()
end

local function removeFxEntry(fx)
	for i = #activeFx, 1, -1 do
		if activeFx[i] == fx then
			table.remove(activeFx, i)
			break
		end
	end
	fx.cleanup()
	maybeStopLoop()
end

local function triggerCameraShake(origin)
	local player = Players.LocalPlayer
	local char = player and player.Character
	local root = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or not hum.Parent or player:GetAttribute("Mount") then
		return
	end
	local dist = (root.Position - origin).Magnitude
	if dist > 24 then
		return
	end
	if shakeState and shakeState.hum ~= hum and shakeState.hum.Parent then
		shakeState.hum.CameraOffset = Vector3.zero
	end
	local amp = 0.45 * (1 - 0.65 * (dist / 24))
	shakeState = {
		hum = hum,
		startTime = os.clock(),
		duration = 0.25,
		maxAmp = amp,
	}
	ensureLoop()
end

local function makeSparkEmitter(parent, rate, speedMin, speedMax, lifeMin, lifeMax)
	local em = Instance.new("ParticleEmitter")
	em.Color = ColorSequence.new(Color3.fromRGB(255, 200, 75), Color3.fromRGB(255, 75, 12))
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	em.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	em.Lifetime = NumberRange.new(lifeMin, lifeMax)
	em.Rate = rate
	em.Speed = NumberRange.new(speedMin, speedMax)
	em.SpreadAngle = Vector2.new(45, 45)
	em.LightEmission = 1
	em.Parent = parent
	return em
end

local function playEmberDrop(startPos, groundPos)
	local startTime = os.clock()
	local coal = acquirePart(Enum.PartType.Ball, Enum.Material.Neon, Color3.fromRGB(255, 115, 20), Vector3.new(1.3, 1.3, 1.3), 0)
	local crustOffsets = {
		CFrame.new(0.38, 0.24, 0.22) * CFrame.Angles(0.4, 0.7, 0.2),
		CFrame.new(-0.36, -0.18, 0.3) * CFrame.Angles(-0.5, 0.3, 0.8),
		CFrame.new(0.1, -0.34, -0.38) * CFrame.Angles(0.9, -0.4, 0.3),
	}
	local crustSizes = {
		Vector3.new(0.65, 0.48, 0.72),
		Vector3.new(0.55, 0.62, 0.5),
		Vector3.new(0.7, 0.45, 0.56),
	}
	local crusts = table.create(3)
	for i = 1, 3 do
		crusts[i] = acquirePart(Enum.PartType.Block, Enum.Material.Slate, Color3.fromRGB(34, 28, 30), crustSizes[i], 0)
	end
	local emitter = makeSparkEmitter(coal, 30, 2, 5, 0.22, 0.38)
	local ringParts = createRing(groundPos, 4.5, 16, 0.45, 1.55, 0.28, 0.9, Color3.fromRGB(255, 72, 18), 0.2)
	local coalHidden = false

	addFx({
		update = function(now)
			local elapsed = now - startTime
			if elapsed >= 1.2 then
				return false
			end
			if elapsed < 0.8 then
				local t = elapsed / 0.8
				local pos = startPos:Lerp(groundPos, t * t)
				local cf = CFrame.new(pos) * CFrame.Angles(elapsed * 5, elapsed * 3.5, 0)
				coal.CFrame = cf
				for i = 1, 3 do
					crusts[i].CFrame = cf * crustOffsets[i]
				end
				local pulse = 0.5 + 0.5 * math.sin(elapsed * 16)
				positionRing(ringParts, groundPos, 4.5, 0.45, 1.55, 0.24 + 0.1 * pulse, 0.9, 0.12 + 0.38 * pulse)
			elseif not coalHidden then
				coalHidden = true
				emitter.Enabled = false
				coal.Transparency = 1
				releaseList(crusts)
				table.clear(crusts)
				releaseList(ringParts)
				table.clear(ringParts)
			end
			return true
		end,
		cleanup = function()
			releasePart(coal)
			releaseList(crusts)
			releaseList(ringParts)
		end,
	})
end

local function playEmberFire(pos)
	while #activeFires >= MAX_FIRES do
		local oldest = table.remove(activeFires, 1)
		removeFxEntry(oldest)
	end

	local startTime = os.clock()
	local disc = acquirePart(
		Enum.PartType.Cylinder,
		Enum.Material.Slate,
		Color3.fromRGB(28, 22, 20),
		Vector3.new(0.06, 8.8, 8.8),
		0.12
	)
	disc.CFrame = CFrame.new(pos.X, pos.Y + 0.05, pos.Z) * FLAT_CYL

	local ringParts = createRing(pos, 4.5, 16, 0.35, 1.55, 0.24, 0.7, Color3.fromRGB(215, 60, 15), 0.62)

	local flames = table.create(9)
	local flameMeta = table.create(9)
	for i = 1, 9 do
		local r = if i == 1 then 0 else 1.2 + ((i % 3) * 1.05)
		local ang = i * 2.39996
		local w = 0.55 + (i % 3) * 0.16
		local h = 1.15 + (i % 4) * 0.22
		local col = if i % 2 == 0 then Color3.fromRGB(255, 145, 30) else Color3.fromRGB(255, 95, 18)
		local flame = acquirePart(Enum.PartType.Wedge, Enum.Material.Neon, col, Vector3.new(w, h, w), 0.15)
		flames[i] = flame
		flameMeta[i] = {
			x = pos.X + math.cos(ang) * r,
			z = pos.Z + math.sin(ang) * r,
			yaw = ang,
			w = w,
			h = h,
			speed = 11 + (i % 4) * 2.5,
			phase = i * 1.3,
		}
	end

	local lightHost = acquirePart(Enum.PartType.Block, Enum.Material.SmoothPlastic, Color3.new(), Vector3.new(0.2, 0.2, 0.2), 1)
	lightHost.CFrame = CFrame.new(pos.X, pos.Y + 1.2, pos.Z)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 128, 32)
	light.Range = 14
	light.Brightness = 1.6
	light.Shadows = false
	light.Parent = lightHost

	local fx
	fx = {
		update = function(now)
			local elapsed = now - startTime
			if elapsed >= 4.5 then
				return false
			end
			local fade = if elapsed > 3.9 then math.clamp((4.5 - elapsed) / 0.6, 0, 1) else 1
			disc.Transparency = 1 - 0.88 * fade
			light.Brightness = 1.6 * fade
			positionRing(ringParts, pos, 4.5, 0.35, 1.55, 0.24, 0.7, 1 - 0.38 * fade)
			for i = 1, 9 do
				local m = flameMeta[i]
				local flick = 0.72 + 0.28 * math.sin(elapsed * m.speed + m.phase)
				local curH = math.max(0.05, m.h * flick * fade)
				local curW = math.max(0.05, m.w * (0.4 + 0.6 * fade))
				local fPart = flames[i]
				fPart.Size = Vector3.new(curW, curH, curW)
				fPart.Transparency = 1 - 0.85 * fade
				fPart.CFrame = CFrame.new(m.x, pos.Y + 0.06 + curH * 0.5, m.z) * CFrame.Angles(0, m.yaw, 0)
			end
			return true
		end,
		cleanup = function()
			for i = 1, #activeFires do
				if activeFires[i] == fx then
					table.remove(activeFires, i)
					break
				end
			end
			releasePart(disc)
			releaseList(ringParts)
			releaseList(flames)
			releasePart(lightHost)
		end,
	}

	table.insert(activeFires, fx)
	addFx(fx)
end

local function playStoneWarn(pos)
	local startTime = os.clock()
	local colorA = Color3.fromRGB(255, 222, 138)
	local colorB = Color3.fromRGB(255, 246, 200)
	local ringParts = createRing(pos, 2, 24, 0.45, 0.43, 0.26, 0.9, colorA, 0.78)

	addFx({
		update = function(now)
			local elapsed = now - startTime
			if elapsed >= 1.0 then
				return false
			end
			local t = elapsed
			local radius = 2 + 9 * t
			local segLen = (2 * math.pi * radius / 24) * 0.82
			local trans = 0.78 - 0.73 * t
			positionRing(ringParts, pos, radius, 0.45, segLen, 0.26, 0.9, trans, colorA:Lerp(colorB, t))
			return true
		end,
		cleanup = function()
			releaseList(ringParts)
		end,
	})
end

local function playStoneSlam(pos)
	local startTime = os.clock()
	local blocks = table.create(18)
	local blockMeta = table.create(18)
	local step = (math.pi * 2) / 18
	for i = 1, 18 do
		local shade = 0.9 + (i % 3) * 0.08
		local col = Color3.fromRGB(math.floor(148 * shade), math.floor(136 * shade), math.floor(104 * shade))
		local sz = Vector3.new(0.75 + (i % 3) * 0.14, 0.58 + (i % 2) * 0.16, 0.85)
		blocks[i] = acquirePart(Enum.PartType.Block, Enum.Material.Slate, col, sz, 0)
		blockMeta[i] = {
			ang = step * (i - 1) + ((i % 2) - 0.5) * 0.08,
			peakY = 2.4 + (i % 4) * 0.25,
			spinX = (i % 3 + 1) * 4,
			spinZ = ((i + 1) % 3 + 1) * 3.5,
		}
	end

	local dustRing = acquirePart(
		Enum.PartType.Cylinder,
		Enum.Material.SmoothPlastic,
		Color3.fromRGB(185, 174, 148),
		Vector3.new(0.08, 3, 3),
		0.38
	)
	dustRing.CFrame = CFrame.new(pos.X, pos.Y + 0.08, pos.Z) * FLAT_CYL

	local dustHost = acquirePart(Enum.PartType.Block, Enum.Material.SmoothPlastic, Color3.new(), Vector3.new(0.2, 0.2, 0.2), 1)
	dustHost.CFrame = CFrame.new(pos.X, pos.Y + 0.4, pos.Z)
	local dust = Instance.new("ParticleEmitter")
	dust.Enabled = false
	dust.Color = ColorSequence.new(Color3.fromRGB(192, 182, 156), Color3.fromRGB(145, 136, 118))
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2),
		NumberSequenceKeypoint.new(1, 3.2),
	})
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Lifetime = NumberRange.new(0.45, 0.72)
	dust.Speed = NumberRange.new(14, 28)
	dust.SpreadAngle = Vector2.new(80, 80)
	dust.Drag = 4
	dust.Parent = dustHost
	dust:Emit(24)

	triggerCameraShake(pos)

	addFx({
		update = function(now)
			local elapsed = now - startTime
			if elapsed >= 0.8 then
				return false
			end
			if elapsed < 0.42 then
				local dt = elapsed / 0.42
				local diam = 3 + 20 * dt
				dustRing.Size = Vector3.new(0.08, diam, diam)
				dustRing.Transparency = 0.38 + 0.62 * dt
			else
				dustRing.Transparency = 1
			end
			for i = 1, 18 do
				local m = blockMeta[i]
				local b = blocks[i]
				if elapsed < 0.35 then
					local u = elapsed / 0.35
					local r = 1.2 + 9.8 * u
					local y = 4 * m.peakY * u * (1 - u)
					b.Transparency = 0
					b.CFrame = CFrame.new(pos.X + math.cos(m.ang) * r, pos.Y + 0.3 + y, pos.Z + math.sin(m.ang) * r)
						* CFrame.Angles(elapsed * m.spinX, m.ang, elapsed * m.spinZ)
				elseif elapsed < 0.6 then
					local v = (elapsed - 0.35) / 0.25
					local r = 11 + 1.2 * v
					local y = -0.8 * v * v
					b.Transparency = v
					b.CFrame = CFrame.new(pos.X + math.cos(m.ang) * r, pos.Y + 0.3 + y, pos.Z + math.sin(m.ang) * r)
						* CFrame.Angles(elapsed * m.spinX, m.ang, elapsed * m.spinZ)
				else
					b.Transparency = 1
				end
			end
			return true
		end,
		cleanup = function()
			releaseList(blocks)
			releasePart(dustRing)
			releasePart(dustHost)
		end,
	})
end

local function playStoneChip(pos)
	local startTime = os.clock()
	local chips = table.create(5)
	local chipMeta = table.create(5)
	local step = (math.pi * 2) / 5
	for i = 1, 5 do
		local ang = step * (i - 1) + 0.35
		local speed = 9 + (i % 3) * 3
		chips[i] = acquirePart(Enum.PartType.Block, Enum.Material.Slate, Color3.fromRGB(154, 142, 110), Vector3.new(0.36, 0.24, 0.42), 0)
		chipMeta[i] = {
			vel = Vector3.new(math.cos(ang) * speed, 6 + (i % 2) * 3.5, math.sin(ang) * speed),
			spin = Vector3.new(8 + i, 6, 7 - i),
		}
	end

	local sparkHost = acquirePart(Enum.PartType.Block, Enum.Material.SmoothPlastic, Color3.new(), Vector3.new(0.2, 0.2, 0.2), 1)
	sparkHost.CFrame = CFrame.new(pos)
	local sparks = makeSparkEmitter(sparkHost, 0, 8, 16, 0.2, 0.35)
	sparks.Enabled = false
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks:Emit(10)

	addFx({
		update = function(now)
			local elapsed = now - startTime
			if elapsed >= 0.4 then
				return false
			end
			local t = elapsed / 0.4
			local grav = -36
			for i = 1, 5 do
				local m = chipMeta[i]
				local offset = m.vel * elapsed + Vector3.new(0, 0.5 * grav * elapsed * elapsed, 0)
				local c = chips[i]
				c.Transparency = math.max(0, (t - 0.5) * 2)
				c.CFrame = CFrame.new(pos + offset) * CFrame.Angles(m.spin.X * elapsed, m.spin.Y * elapsed, m.spin.Z * elapsed)
			end
			return true
		end,
		cleanup = function()
			releaseList(chips)
			releasePart(sparkHost)
		end,
	})
end

local function clearBurningFx(entry)
	for _, inst in entry.fx do
		inst:Destroy()
	end
	table.clear(entry.fx)
	entry.host = nil
end

local function syncBurning(model, entry)
	local burning = model:GetAttribute("Burning") == true
	local root = model.PrimaryPart
	if not burning or not root then
		clearBurningFx(entry)
		return
	end
	if entry.host == root then
		return
	end
	clearBurningFx(entry)
	entry.host = root

	local flameA = Instance.new("ParticleEmitter")
	flameA.Color = ColorSequence.new(Color3.fromRGB(255, 200, 70), Color3.fromRGB(255, 95, 15))
	flameA.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	flameA.Lifetime = NumberRange.new(0.25, 0.45)
	flameA.Rate = 18
	flameA.Speed = NumberRange.new(2, 4)
	flameA.SpreadAngle = Vector2.new(25, 25)
	flameA.LightEmission = 1
	flameA.Parent = root

	local flameB = Instance.new("ParticleEmitter")
	flameB.Color = ColorSequence.new(Color3.fromRGB(255, 115, 22), Color3.fromRGB(160, 42, 12))
	flameB.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(1, 0.18),
	})
	flameB.Lifetime = NumberRange.new(0.35, 0.55)
	flameB.Rate = 12
	flameB.Speed = NumberRange.new(3, 5)
	flameB.SpreadAngle = Vector2.new(35, 35)
	flameB.LightEmission = 0.8
	flameB.Parent = root

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 130, 35)
	light.Range = 8
	light.Brightness = 1
	light.Shadows = false
	light.Parent = root

	table.insert(entry.fx, flameA)
	table.insert(entry.fx, flameB)
	table.insert(entry.fx, light)
end

local function unwatchEnemy(model)
	local entry = watchedEnemies[model]
	if not entry then
		return
	end
	watchedEnemies[model] = nil
	for _, conn in entry.conns do
		conn:Disconnect()
	end
	clearBurningFx(entry)
end

local function watchEnemy(model)
	if not model:IsA("Model") or watchedEnemies[model] then
		return
	end
	local entry = {
		conns = {},
		fx = {},
		host = nil,
	}
	watchedEnemies[model] = entry
	table.insert(entry.conns, model:GetAttributeChangedSignal("Burning"):Connect(function()
		syncBurning(model, entry)
	end))
	table.insert(entry.conns, model:GetPropertyChangedSignal("PrimaryPart"):Connect(function()
		syncBurning(model, entry)
	end))
	syncBurning(model, entry)
end

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local fxRemote = remotes:WaitForChild("Fx")
fxRemote.OnClientEvent:Connect(function(name, position, extra)
	if typeof(position) ~= "Vector3" then
		return
	end
	if name == "emberDrop" then
		if typeof(extra) == "Vector3" then
			playEmberDrop(position, extra)
		end
	elseif name == "emberFire" then
		playEmberFire(position)
	elseif name == "stoneWarn" then
		playStoneWarn(position)
	elseif name == "stoneSlam" then
		playStoneSlam(position)
	elseif name == "stoneChip" then
		playStoneChip(position)
	end
end)

task.spawn(function()
	local enemies = workspace:WaitForChild("Enemies")
	enemies.ChildAdded:Connect(watchEnemy)
	enemies.ChildRemoved:Connect(unwatchEnemy)
	for _, child in enemies:GetChildren() do
		watchEnemy(child)
	end
end)
