-- The old forge, the King's Gate and his hall, the throne of the lobby and the wagon home. Made by Antigravity.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Models = require(script.Parent.Models)
local CrownLook = require(ReplicatedStorage:WaitForChild("CrownLook"))

local CrownKits = {}

local SHARD_SLOTS = { "Child", "Raid", "Forge", "Bell", "Blood" }

local function makePart(parent, name, size, cframe, color, material, solid, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Shape = shape or Enum.PartType.Block
	part.Anchored = true
	part.CanCollide = solid
	part.CanQuery = solid
	part.CanTouch = false
	part.Parent = parent
	return part
end

local function makeWedge(parent, name, size, cframe, color, material, solid)
	local wedge = Instance.new("WedgePart")
	wedge.Name = name
	wedge.Size = size
	wedge.CFrame = cframe
	wedge.Color = color
	wedge.Material = material
	wedge.Anchored = true
	wedge.CanCollide = solid
	wedge.CanQuery = solid
	wedge.CanTouch = false
	wedge.Parent = parent
	return wedge
end

local function makePrompt(parent, name, cframe)
	local part = makePart(parent, name, Vector3.new(2, 2, 2), cframe, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false)
	part.Transparency = 1
	part.CastShadow = false
	return part
end

local function configureMesh(mesh, solid)
	mesh.Anchored = true
	mesh.CanCollide = solid
	mesh.CanQuery = solid
	mesh.CanTouch = false
	return mesh
end

local function lerpColor(a, b, t)
	return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end

function CrownKits.forge(parent, cframe)
	local model = Instance.new("Model")
	model.Name = "OldForge"
	model.Parent = parent

	local stoneDark = Color3.fromRGB(48, 50, 56)
	local stoneMid = Color3.fromRGB(68, 70, 76)
	local ironColor = Color3.fromRGB(40, 42, 48)
	local coalColor = Color3.fromRGB(22, 22, 26)

	-- Walkable round stone floor (radius 13, height 0.4)
	makePart(model, "Floor", Vector3.new(0.4, 26, 26), cframe * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), stoneMid, Enum.Material.Slate, true, Enum.PartType.Cylinder)

	-- Great cold furnace at the back (+Z), facing -Z
	configureMesh(Models.place(model, "Forge", cframe * CFrame.new(0, 0.4, 7.6), 1.9, true), true)
	makePart(model, "ChimneyBase", Vector3.new(4.6, 12, 4.2), cframe * CFrame.new(0, 14, 8.8), stoneDark, Enum.Material.Slate, true)
	local chimneyTop = makePart(model, "ChimneyTop", Vector3.new(3.6, 2.2, 3.4), cframe * CFrame.new(0, 20.5, 8.8), stoneDark, Enum.Material.Slate, true)
	makePart(model, "MouthLeft", Vector3.new(1.5, 4.4, 2.4), cframe * CFrame.new(-2.8, 2.6, 4.6), stoneDark, Enum.Material.Slate, true)
	makePart(model, "MouthRight", Vector3.new(1.5, 4.4, 2.4), cframe * CFrame.new(2.8, 2.6, 4.6), stoneDark, Enum.Material.Slate, true)
	makePart(model, "MouthArch", Vector3.new(7.2, 1.4, 2.6), cframe * CFrame.new(0, 5.2, 4.6), stoneDark, Enum.Material.Slate, true)

	local mouth = makePart(model, "Mouth", Vector3.new(3.8, 3.6, 1.6), cframe * CFrame.new(0, 2.4, 4.8), Color3.fromRGB(28, 24, 24), Enum.Material.Slate, false)
	mouth.CastShadow = false

	local mouthLight = Instance.new("PointLight")
	mouthLight.Color = Color3.fromRGB(155, 22, 10)
	mouthLight.Range = 10
	mouthLight.Brightness = 0.5
	mouthLight.Shadows = false
	mouthLight.Enabled = false
	mouthLight.Parent = mouth

	local mouthFire = Instance.new("Fire")
	mouthFire.Color = Color3.fromRGB(255, 110, 25)
	mouthFire.SecondaryColor = Color3.fromRGB(255, 230, 140)
	mouthFire.Size = 2
	mouthFire.Heat = 2
	mouthFire.Enabled = false
	mouthFire.Parent = mouth

	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 180, 60), Color3.fromRGB(255, 90, 20))
	sparks.Size = NumberSequence.new(0.22, 0.04)
	sparks.Lifetime = NumberRange.new(0.6, 1.3)
	sparks.Speed = NumberRange.new(4, 9)
	sparks.SpreadAngle = Vector2.new(38, 38)
	sparks.Acceleration = Vector3.new(0, 6, 0)
	sparks.Rate = 0
	sparks.Enabled = false
	sparks.Parent = mouth

	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Smoke"
	smoke.Color = ColorSequence.new(Color3.fromRGB(65, 65, 72), Color3.fromRGB(30, 30, 35))
	smoke.Size = NumberSequence.new(1.5, 4.5)
	smoke.Transparency = NumberSequence.new(0.45, 1)
	smoke.Lifetime = NumberRange.new(2.2, 3.8)
	smoke.Speed = NumberRange.new(3, 6)
	smoke.SpreadAngle = Vector2.new(16, 16)
	smoke.Rate = 0
	smoke.Enabled = false
	smoke.Parent = chimneyTop

	-- Two dead braziers flanking the furnace
	local brazierOffsets = { Vector3.new(-7.6, 0.4, 3.2), Vector3.new(7.6, 0.4, 3.2) }
	local brazierFlames = {}
	for i, pos in ipairs(brazierOffsets) do
		configureMesh(Models.place(model, "Brazier", cframe * CFrame.new(pos), 0.9, true), true)
		local flamePart = Models.flame(model, "BrazierFlame_" .. i, cframe * CFrame.new(pos + Vector3.new(0, 7.2, 0)), 18, 1.2)
		flamePart.CanCollide = false
		flamePart.CanQuery = false
		flamePart.CanTouch = false
		local fire = flamePart:FindFirstChild("Fire")
		local light = flamePart:FindFirstChild("PointLight")
		if fire then
			fire.Enabled = false
			fire.Size = 2
		end
		if light then
			light.Shadows = false
			light.Enabled = false
		end
		table.insert(brazierFlames, { Fire = fire, Light = light })
	end

	-- Broken half-round rubble wall with wide entry gaps (max height <= 5)
	local wallAngles = { -115, -95, -55, 55, 95, 115 }
	local wallHeights = { 3.6, 2.4, 4.6, 4.4, 2.6, 3.8 }
	for i, deg in ipairs(wallAngles) do
		local rad = math.rad(deg)
		local h = wallHeights[i]
		local wallCF = cframe * CFrame.new(math.sin(rad) * 12.2, 0.4 + h * 0.5, math.cos(rad) * 12.2) * CFrame.Angles(0, rad, 0)
		makePart(model, "RubbleWall_" .. i, Vector3.new(3.4, h, 1.8), wallCF, stoneDark, Enum.Material.Slate, true)
	end
	local rockSpots = {
		{ Vector3.new(-10.5, 0.4, -5.8), 1.4 },
		{ Vector3.new(10.8, 0.4, -5.2), 1.3 },
		{ Vector3.new(-6.4, 0.4, 10.6), 1.5 },
		{ Vector3.new(6.8, 0.4, 10.4), 1.2 },
	}
	for i, info in ipairs(rockSpots) do
		configureMesh(Models.place(model, "Rock", cframe * CFrame.new(info[1]), info[2], false), false)
	end

	-- Anvil, tongs, and coal heaps
	makePart(model, "AnvilBase", Vector3.new(1.8, 0.9, 1.4), cframe * CFrame.new(-4.5, 0.85, -0.5), ironColor, Enum.Material.Metal, false)
	makePart(model, "AnvilWaist", Vector3.new(1.0, 0.8, 0.9), cframe * CFrame.new(-4.5, 1.7, -0.5), ironColor, Enum.Material.Metal, false)
	makePart(model, "AnvilTop", Vector3.new(2.2, 0.6, 1.1), cframe * CFrame.new(-4.5, 2.4, -0.5), ironColor, Enum.Material.Metal, false)
	makeWedge(model, "AnvilHorn", Vector3.new(0.7, 0.5, 1.0), cframe * CFrame.new(-6.1, 2.4, -0.5) * CFrame.Angles(0, math.rad(90), 0), ironColor, Enum.Material.Metal, false)
	makePart(model, "TongsA", Vector3.new(0.14, 0.12, 2.1), cframe * CFrame.new(-4.2, 2.75, -0.4) * CFrame.Angles(0, math.rad(22), 0), ironColor, Enum.Material.Metal, false)
	makePart(model, "TongsB", Vector3.new(0.14, 0.12, 2.1), cframe * CFrame.new(-4.35, 2.76, -0.4) * CFrame.Angles(0, -math.rad(14), 0), ironColor, Enum.Material.Metal, false)
	makeWedge(model, "CoalHeapA", Vector3.new(2.6, 1.2, 2.4), cframe * CFrame.new(4.8, 1.0, 0.2) * CFrame.Angles(0, math.rad(35), 0), coalColor, Enum.Material.Rock, false)
	makeWedge(model, "CoalHeapB", Vector3.new(2.1, 0.9, 2.0), cframe * CFrame.new(5.6, 0.85, -1.2) * CFrame.Angles(0, -math.rad(40), 0), coalColor, Enum.Material.Rock, false)

	local prompt = makePrompt(model, "Prompt", cframe * CFrame.new(0, 3.9, 1.8))

	local deepRed = Color3.fromRGB(155, 22, 10)
	local midOrange = Color3.fromRGB(255, 120, 28)
	local whiteGold = Color3.fromRGB(255, 238, 175)
	local coldMouth = Color3.fromRGB(28, 24, 24)

	local function setHeat(heat)
		local h = math.clamp(heat or 0, 0, 1)
		local hot = h > 0.01

		if not hot then
			mouth.Material = Enum.Material.Slate
			mouth.Color = coldMouth
			mouthLight.Enabled = false
			mouthFire.Enabled = false
			sparks.Enabled = false
			sparks.Rate = 0
			smoke.Enabled = false
			smoke.Rate = 0
		else
			local glowColor = (h < 0.5) and lerpColor(deepRed, midOrange, h * 2) or lerpColor(midOrange, whiteGold, (h - 0.5) * 2)
			mouth.Material = Enum.Material.Neon
			mouth.Color = glowColor
			mouthLight.Enabled = true
			mouthLight.Color = glowColor
			mouthLight.Range = 10 + h * 24
			mouthLight.Brightness = 0.5 + h * 0.8

			mouthFire.Enabled = true
			mouthFire.Size = 2 + h * 9
			mouthFire.Heat = 2 + h * 14

			sparks.Enabled = true
			sparks.Rate = 4 + h * 44
			sparks.Speed = NumberRange.new(4 + h * 9, 8 + h * 15)

			smoke.Enabled = h > 0.05
			smoke.Rate = h * 18
		end

		local thresholds = { 0.33, 0.66 }
		for idx, pair in ipairs(brazierFlames) do
			local thresh = thresholds[idx]
			local lit = h >= thresh
			if pair.Fire then
				pair.Fire.Enabled = lit
				if lit then
					local sub = math.clamp((h - thresh) / (1 - thresh), 0, 1)
					pair.Fire.Size = 3 + sub * 4
				end
			end
			if pair.Light then
				pair.Light.Enabled = lit
				if lit then
					local sub = math.clamp((h - thresh) / (1 - thresh), 0, 1)
					pair.Light.Brightness = 0.5 + sub * 0.4
				end
			end
		end
	end

	setHeat(0)

	return {
		Model = model,
		Mouth = mouth,
		Prompt = prompt,
		SetHeat = setHeat,
	}
end

function CrownKits.gate(parent, cframe)
	local model = Instance.new("Model")
	model.Name = "KingsGate"
	model.Parent = parent

	local blackStone = Color3.fromRGB(28, 30, 36)
	local trimStone = Color3.fromRGB(44, 46, 54)
	local doorIron = Color3.fromRGB(22, 24, 30)
	local cyanGlow = CrownLook.Colors.King

	-- Three low entrance steps
	makePart(model, "Step1", Vector3.new(18, 0.5, 5.5), cframe * CFrame.new(0, 0.25, -4.8), trimStone, Enum.Material.Slate, true)
	makePart(model, "Step2", Vector3.new(16.6, 0.5, 4.0), cframe * CFrame.new(0, 0.75, -4.0), trimStone, Enum.Material.Slate, true)
	makePart(model, "Step3", Vector3.new(15.2, 0.5, 2.6), cframe * CFrame.new(0, 1.25, -3.3), trimStone, Enum.Material.Slate, true)

	-- Cliff-like wall (34 wide, 27 high, 6 deep) around the 14x20 door opening
	makePart(model, "WallLeft", Vector3.new(10, 27, 6), cframe * CFrame.new(-12, 13.5, 0), blackStone, Enum.Material.Slate, true)
	makePart(model, "WallRight", Vector3.new(10, 27, 6), cframe * CFrame.new(12, 13.5, 0), blackStone, Enum.Material.Slate, true)
	makePart(model, "WallLintel", Vector3.new(14, 5.5, 6), cframe * CFrame.new(0, 24.25, 0), blackStone, Enum.Material.Slate, true)

	-- Buttresses
	makePart(model, "ButtressL", Vector3.new(3.2, 21, 3.0), cframe * CFrame.new(-15.4, 10.5, -3.8), trimStone, Enum.Material.Slate, true)
	makePart(model, "ButtressR", Vector3.new(3.2, 21, 3.0), cframe * CFrame.new(15.4, 10.5, -3.8), trimStone, Enum.Material.Slate, true)
	makeWedge(model, "ButtressCapL", Vector3.new(3.2, 4, 3.0), cframe * CFrame.new(-15.4, 23, -3.8), trimStone, Enum.Material.Slate, true)
	makeWedge(model, "ButtressCapR", Vector3.new(3.2, 4, 3.0), cframe * CFrame.new(15.4, 23, -3.8), trimStone, Enum.Material.Slate, true)

	-- Two hooded statues with swords made of blocks
	for _, side in ipairs({ -1, 1 }) do
		local sx = side * 10.5
		local tag = side < 0 and "L" or "R"
		makePart(model, "Plinth_" .. tag, Vector3.new(3.8, 2.2, 3.8), cframe * CFrame.new(sx, 1.1, -4.4), trimStone, Enum.Material.Slate, true)
		makePart(model, "Robe_" .. tag, Vector3.new(2.6, 5.6, 2.2), cframe * CFrame.new(sx, 5.0, -4.4), blackStone, Enum.Material.Slate, false)
		makePart(model, "Shoulders_" .. tag, Vector3.new(3.2, 1.4, 2.0), cframe * CFrame.new(sx, 8.2, -4.4), blackStone, Enum.Material.Slate, false)
		makePart(model, "Hood_" .. tag, Vector3.new(1.7, 1.8, 1.8), cframe * CFrame.new(sx, 9.7, -4.45), blackStone, Enum.Material.Slate, false)
		makePart(model, "SwordBlade_" .. tag, Vector3.new(0.28, 6.2, 0.5), cframe * CFrame.new(sx, 5.3, -5.65), doorIron, Enum.Material.Metal, false)
		makePart(model, "SwordGuard_" .. tag, Vector3.new(1.5, 0.28, 0.4), cframe * CFrame.new(sx, 8.1, -5.65), doorIron, Enum.Material.Metal, false)
	end

	-- Five sockets in an arch above the door
	local socketCFrames = {}
	for i = 1, 5 do
		local t = (i - 3) / 2
		local x = t * 5.2
		local y = 24.4 - (t * t) * 1.4
		local pos = Vector3.new(x, y, -3.15)
		makePart(model, "Socket_" .. i, Vector3.new(1.2, 1.2, 0.6), cframe * CFrame.new(pos), trimStone, Enum.Material.Metal, false)
		socketCFrames[i] = cframe * CFrame.new(x, y + 0.1, -3.55)
	end

	local shardFolder = Instance.new("Folder")
	shardFolder.Name = "SocketShards"
	shardFolder.Parent = model

	-- Cold cyan glow behind the double door
	local glowBack = makePart(model, "CyanGlow", Vector3.new(14, 20, 0.4), cframe * CFrame.new(0, 11.5, 2.8), Color3.fromRGB(26, 96, 116), Enum.Material.Neon, false)
	glowBack.CastShadow = false
	glowBack.Transparency = 1

	local glowLight = Instance.new("PointLight")
	glowLight.Color = cyanGlow
	glowLight.Range = 30
	glowLight.Brightness = 2
	glowLight.Shadows = false
	glowLight.Enabled = false
	glowLight.Parent = glowBack

	-- Double door wings (14 wide, 20 high)
	local leftWing = Instance.new("Model")
	leftWing.Name = "LeftWing"
	leftWing.Parent = model
	local leftHingeCF = cframe * CFrame.new(-7, 11.5, -0.5)
	local leftHinge = makePart(leftWing, "Hinge", Vector3.new(0.4, 0.4, 0.4), leftHingeCF, doorIron, Enum.Material.Metal, false)
	leftHinge.Transparency = 1
	leftWing.PrimaryPart = leftHinge
	makePart(leftWing, "Slab", Vector3.new(6.95, 20, 0.9), leftHingeCF * CFrame.new(3.48, 0, 0), doorIron, Enum.Material.Metal, true)
	makePart(leftWing, "BarTop", Vector3.new(6.8, 0.6, 1.1), leftHingeCF * CFrame.new(3.48, 5.5, 0), trimStone, Enum.Material.Metal, false)
	makePart(leftWing, "BarLow", Vector3.new(6.8, 0.6, 1.1), leftHingeCF * CFrame.new(3.48, -5.5, 0), trimStone, Enum.Material.Metal, false)

	local rightWing = Instance.new("Model")
	rightWing.Name = "RightWing"
	rightWing.Parent = model
	local rightHingeCF = cframe * CFrame.new(7, 11.5, -0.5)
	local rightHinge = makePart(rightWing, "Hinge", Vector3.new(0.4, 0.4, 0.4), rightHingeCF, doorIron, Enum.Material.Metal, false)
	rightHinge.Transparency = 1
	rightWing.PrimaryPart = rightHinge
	makePart(rightWing, "Slab", Vector3.new(6.95, 20, 0.9), rightHingeCF * CFrame.new(-3.48, 0, 0), doorIron, Enum.Material.Metal, true)
	makePart(rightWing, "BarTop", Vector3.new(6.8, 0.6, 1.1), rightHingeCF * CFrame.new(-3.48, 5.5, 0), trimStone, Enum.Material.Metal, false)
	makePart(rightWing, "BarLow", Vector3.new(6.8, 0.6, 1.1), rightHingeCF * CFrame.new(-3.48, -5.5, 0), trimStone, Enum.Material.Metal, false)

	local openAlpha = Instance.new("NumberValue")
	openAlpha.Value = 0
	openAlpha.Parent = model

	local function applyDoorAngle(alpha)
		local angle = math.rad(82) * alpha
		leftWing:PivotTo(leftHingeCF * CFrame.Angles(0, -angle, 0))
		rightWing:PivotTo(rightHingeCF * CFrame.Angles(0, angle, 0))
	end

	openAlpha.Changed:Connect(applyDoorAngle)

	local activeTween = nil
	local function setOpen(open)
		if activeTween then
			activeTween:Cancel()
			activeTween = nil
		end
		if open then
			glowBack.Transparency = 0.1
			glowLight.Enabled = true
			activeTween = TweenService:Create(openAlpha, TweenInfo.new(2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Value = 1 })
			activeTween:Play()
		else
			openAlpha.Value = 0
			applyDoorAngle(0)
			glowBack.Transparency = 1
			glowLight.Enabled = false
		end
	end

	local function setShards(ids)
		shardFolder:ClearAllChildren()
		if not ids then
			return
		end
		local used = {}
		for _, id in ipairs(ids) do
			local slotIndex = nil
			for idx, name in ipairs(SHARD_SLOTS) do
				if name == id and not used[idx] then
					slotIndex = idx
					break
				end
			end
			if not slotIndex then
				for idx = 1, 5 do
					if not used[idx] then
						slotIndex = idx
						break
					end
				end
			end
			if slotIndex then
				used[slotIndex] = true
				local shard = CrownLook.shard(id, 0.68)
				shard:PivotTo(socketCFrames[slotIndex])
				shard.Parent = shardFolder
			end
		end
	end

	local prompt = makePrompt(model, "Prompt", cframe * CFrame.new(0, 4, -7))

	return {
		Model = model,
		Prompt = prompt,
		SetShards = setShards,
		SetOpen = setOpen,
	}
end

function CrownKits.hall(parent, cframe)
	local model = Instance.new("Model")
	model.Name = "KingsHall"
	model.Parent = parent

	local stoneWall = Color3.fromRGB(22, 26, 38)
	local stoneFloor = Color3.fromRGB(28, 32, 46)
	local stoneTrim = Color3.fromRGB(38, 44, 60)
	local carpetColor = Color3.fromRGB(92, 24, 30)
	local cyanColor = CrownLook.Colors.King
	local windowColor = Color3.fromRGB(78, 155, 195)
	local ironColor = Color3.fromRGB(32, 34, 42)

	-- Sealed arena shell: inner room 84 (X) x 96 (Z) x 40 (Y), walls/floor/ceiling 4 thick
	makePart(model, "Floor", Vector3.new(92, 4, 104), cframe * CFrame.new(0, -2, 0), stoneFloor, Enum.Material.Slate, true)
	makePart(model, "Ceiling", Vector3.new(92, 4, 104), cframe * CFrame.new(0, 42, 0), stoneWall, Enum.Material.Slate, true)
	makePart(model, "WallLeft", Vector3.new(4, 40, 104), cframe * CFrame.new(-44, 20, 0), stoneWall, Enum.Material.Slate, true)
	makePart(model, "WallRight", Vector3.new(4, 40, 104), cframe * CFrame.new(44, 20, 0), stoneWall, Enum.Material.Slate, true)
	makePart(model, "WallFar", Vector3.new(84, 40, 4), cframe * CFrame.new(0, 20, -50), stoneWall, Enum.Material.Slate, true)
	makePart(model, "WallEntry", Vector3.new(84, 40, 4), cframe * CFrame.new(0, 20, 50), stoneWall, Enum.Material.Slate, true)

	-- Entry arch frame at +Z
	makePart(model, "EntryGateL", Vector3.new(2, 14, 1.5), cframe * CFrame.new(-6, 7, 47.4), stoneTrim, Enum.Material.Slate, false)
	makePart(model, "EntryGateR", Vector3.new(2, 14, 1.5), cframe * CFrame.new(6, 7, 47.4), stoneTrim, Enum.Material.Slate, false)
	makePart(model, "EntryGateTop", Vector3.new(14, 2, 1.5), cframe * CFrame.new(0, 14, 47.4), stoneTrim, Enum.Material.Slate, false)

	-- Long torn carpet down the center
	local carpetZ = { 34, 18, 2, -14, -24 }
	local carpetLen = { 14, 13, 14, 12, 8 }
	for i = 1, 5 do
		local xOff = (i % 2 == 0 and 0.35 or -0.25)
		local rot = (i == 3 and math.rad(2)) or (i == 4 and -math.rad(3)) or 0
		makePart(model, "Carpet_" .. i, Vector3.new(8.2, 0.08, carpetLen[i]), cframe * CFrame.new(xOff, 0.04, carpetZ[i]) * CFrame.Angles(0, rot, 0), carpetColor, Enum.Material.Fabric, false)
	end

	-- 10 columns in two rows at X = +-26
	local colZ = { -28, -12, 4, 20, 36 }
	for i, z in ipairs(colZ) do
		configureMesh(Models.place(model, "Column", cframe * CFrame.new(-26, 0, z), 3.1, true), true)
		configureMesh(Models.place(model, "Column", cframe * CFrame.new(26, 0, z), 3.1, true), true)
	end

	-- Four low steps at -Z leading to the Hollow King's throne
	for i = 1, 4 do
		local w = 26 - (i - 1) * 1.6
		local d = 18 - (i - 1) * 2.8
		local z = -39 + (i - 1) * 1.2
		makePart(model, "DaisStep_" .. i, Vector3.new(w, 0.6, d), cframe * CFrame.new(0, (i - 0.5) * 0.6, z), stoneTrim, Enum.Material.Slate, true)
	end

	-- Throne of the Hollow King (~13 high, jagged, cyan cracks, facing +Z)
	local throneCF = cframe * CFrame.new(0, 2.4, -41.5) * CFrame.Angles(0, math.pi, 0)
	makePart(model, "ThroneBase", Vector3.new(6.8, 2.4, 5.2), throneCF * CFrame.new(0, 1.2, 0), ironColor, Enum.Material.Slate, true)
	makePart(model, "ThroneArmL", Vector3.new(1.2, 2.8, 4.6), throneCF * CFrame.new(-3.0, 3.6, 0.1), ironColor, Enum.Material.Metal, true)
	makePart(model, "ThroneArmR", Vector3.new(1.2, 2.8, 4.6), throneCF * CFrame.new(3.0, 3.6, 0.1), ironColor, Enum.Material.Metal, true)
	makePart(model, "ThroneBack", Vector3.new(5.8, 8.6, 1.4), throneCF * CFrame.new(0, 6.7, 1.9), ironColor, Enum.Material.Metal, true)
	makeWedge(model, "ThroneSpikeC", Vector3.new(1.6, 3.8, 1.4), throneCF * CFrame.new(0, 12.6, 1.9) * CFrame.Angles(0, math.rad(90), 0), ironColor, Enum.Material.Metal, false)
	makeWedge(model, "ThroneSpikeL", Vector3.new(1.2, 3.2, 1.2), throneCF * CFrame.new(-2.2, 12.1, 1.9) * CFrame.Angles(0, math.rad(90), math.rad(10)), ironColor, Enum.Material.Metal, false)
	makeWedge(model, "ThroneSpikeR", Vector3.new(1.2, 3.2, 1.2), throneCF * CFrame.new(2.2, 12.1, 1.9) * CFrame.Angles(0, math.rad(90), -math.rad(10)), ironColor, Enum.Material.Metal, false)
	local crack1 = makePart(model, "ThroneCrackA", Vector3.new(0.22, 6.4, 0.2), throneCF * CFrame.new(-0.8, 6.6, 1.18) * CFrame.Angles(0, 0, math.rad(14)), cyanColor, Enum.Material.Neon, false)
	local crack2 = makePart(model, "ThroneCrackB", Vector3.new(0.2, 4.8, 0.2), throneCF * CFrame.new(1.1, 5.8, 1.18) * CFrame.Angles(0, 0, -math.rad(18)), cyanColor, Enum.Material.Neon, false)
	crack1.CastShadow = false
	crack2.CastShadow = false

	-- Tall narrow cold cyan-blue windows and torn banners along side walls
	local windowZ = { -20, 4, 28 }
	for i, z in ipairs(windowZ) do
		local winL = makePart(model, "WindowL_" .. i, Vector3.new(0.3, 20, 2.2), cframe * CFrame.new(-41.8, 22, z), windowColor, Enum.Material.Neon, false)
		local winR = makePart(model, "WindowR_" .. i, Vector3.new(0.3, 20, 2.2), cframe * CFrame.new(41.8, 22, z), windowColor, Enum.Material.Neon, false)
		winL.CastShadow = false
		winR.CastShadow = false
	end
	local bannerZ = { -8, 16 }
	for i, z in ipairs(bannerZ) do
		makePart(model, "BannerL_" .. i, Vector3.new(0.2, 11, 3.2), cframe * CFrame.new(-41.7, 22, z) * CFrame.Angles(math.rad(4), 0, 0), carpetColor, Enum.Material.Fabric, false)
		makePart(model, "BannerR_" .. i, Vector3.new(0.2, 11, 3.2), cframe * CFrame.new(41.7, 22, z) * CFrame.Angles(-math.rad(5), 0, 0), carpetColor, Enum.Material.Fabric, false)
	end

	-- Chains and broken chandelier overhead
	local chanCF = cframe * CFrame.new(0, 28, 2) * CFrame.Angles(math.rad(9), 0, math.rad(12))
	makePart(model, "ChandelierRingA", Vector3.new(9, 0.7, 1.0), chanCF * CFrame.new(0, 0, -4.5), ironColor, Enum.Material.Metal, false)
	makePart(model, "ChandelierRingB", Vector3.new(9, 0.7, 1.0), chanCF * CFrame.new(0, 0, 4.5), ironColor, Enum.Material.Metal, false)
	makePart(model, "ChandelierRingC", Vector3.new(1.0, 0.7, 9), chanCF * CFrame.new(-4.5, 0, 0), ironColor, Enum.Material.Metal, false)
	makePart(model, "ChainL", Vector3.new(0.35, 13, 0.35), cframe * CFrame.new(-4.2, 34.5, 2), ironColor, Enum.Material.Metal, false)
	makePart(model, "ChainR", Vector3.new(0.35, 11.5, 0.35), cframe * CFrame.new(4.2, 35.2, 2), ironColor, Enum.Material.Metal, false)

	-- Four fire bowls at (+-15, 0, +-22)
	local bowlCoords = {
		Vector3.new(-15, 0, -22),
		Vector3.new(15, 0, -22),
		Vector3.new(-15, 0, 22),
		Vector3.new(15, 0, 22),
	}
	local bowls = {}
	for i, localPos in ipairs(bowlCoords) do
		configureMesh(Models.place(model, "FireBasket", cframe * CFrame.new(localPos), 1.3, true), true)
		local flame = Models.flame(model, "BowlFlame_" .. i, cframe * CFrame.new(localPos + Vector3.new(0, 4.3, 0)), 34, 1.8)
		flame.CanCollide = false
		flame.CanQuery = false
		flame.CanTouch = false
		local light = flame:FindFirstChild("PointLight")
		if light then
			light.Shadows = false
		end
		table.insert(bowls, {
			Position = (cframe * CFrame.new(localPos)).Position,
			Flame = flame,
		})
	end

	-- Soft fill lights so enemies remain visible across the room on phones (total 8 PointLights <= 12)
	local fillPositions = {
		{ Vector3.new(0, 26, -34), cyanColor, 46, 1.1 },
		{ Vector3.new(0, 28, 0), Color3.fromRGB(140, 170, 210), 56, 1.2 },
		{ Vector3.new(-22, 26, 22), Color3.fromRGB(150, 175, 215), 44, 0.9 },
		{ Vector3.new(22, 26, 22), Color3.fromRGB(150, 175, 215), 44, 0.9 },
	}
	for i, info in ipairs(fillPositions) do
		local anchor = makePart(model, "FillLight_" .. i, Vector3.new(0.5, 0.5, 0.5), cframe * CFrame.new(info[1]), info[2], Enum.Material.SmoothPlastic, false)
		anchor.Transparency = 1
		anchor.CastShadow = false
		local light = Instance.new("PointLight")
		light.Color = info[2]
		light.Range = info[3]
		light.Brightness = info[4]
		light.Shadows = false
		light.Parent = anchor
	end

	local exitPart = makePrompt(model, "Exit", cframe * CFrame.new(0, 4, 46))

	return {
		Model = model,
		Entry = cframe * CFrame.new(0, 3.2, 42),
		Boss = cframe * CFrame.new(0, 0, -24) * CFrame.Angles(0, math.pi, 0),
		Middle = cframe,
		Throne = throneCF * CFrame.new(0, 5.4, -0.4),
		Bowls = bowls,
		Exit = exitPart,
		FloorY = cframe.Position.Y,
	}
end

function CrownKits.throne(parent, cframe)
	local model = Instance.new("Model")
	model.Name = "EmptyThrone"
	model.Parent = parent

	local stoneColor = Color3.fromRGB(72, 74, 82)
	local oakColor = Color3.fromRGB(86, 58, 38)
	local ironColor = Color3.fromRGB(40, 42, 48)
	local clothColor = Color3.fromRGB(115, 36, 40)

	-- Round stone dais (radius 7, 2 walkable steps)
	makePart(model, "DaisStep1", Vector3.new(0.6, 14, 14), cframe * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)), stoneColor, Enum.Material.Slate, true, Enum.PartType.Cylinder)
	makePart(model, "DaisStep2", Vector3.new(0.6, 10.8, 10.8), cframe * CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0, math.rad(90)), stoneColor, Enum.Material.Slate, true, Enum.PartType.Cylinder)
	makePart(model, "DaisChipL", Vector3.new(1.4, 0.5, 1.1), cframe * CFrame.new(-4.8, 0.85, -4.4) * CFrame.Angles(0, math.rad(35), 0), stoneColor, Enum.Material.Slate, false)
	makePart(model, "DaisChipR", Vector3.new(1.2, 0.4, 1.0), cframe * CFrame.new(5.1, 0.8, -3.8) * CFrame.Angles(0, -math.rad(25), 0), stoneColor, Enum.Material.Slate, false)

	-- Weathered oak and iron throne (9 high on top of dais, facing -Z)
	local baseY = 1.2
	local tz = 1.0
	makePart(model, "Seat", Vector3.new(3.8, 0.6, 3.2), cframe * CFrame.new(0, baseY + 1.5, tz), oakColor, Enum.Material.Wood, true)
	makePart(model, "LegFL", Vector3.new(0.6, 1.6, 0.6), cframe * CFrame.new(-1.5, baseY + 0.8, tz - 1.2), ironColor, Enum.Material.Metal, false)
	makePart(model, "LegFR", Vector3.new(0.6, 1.6, 0.6), cframe * CFrame.new(1.5, baseY + 0.8, tz - 1.2), ironColor, Enum.Material.Metal, false)
	makePart(model, "LegBL", Vector3.new(0.6, 1.6, 0.6), cframe * CFrame.new(-1.5, baseY + 0.8, tz + 1.2), ironColor, Enum.Material.Metal, false)
	makePart(model, "LegBR", Vector3.new(0.6, 1.6, 0.6), cframe * CFrame.new(1.5, baseY + 0.8, tz + 1.2), ironColor, Enum.Material.Metal, false)
	makePart(model, "ArmL", Vector3.new(0.5, 1.3, 3.0), cframe * CFrame.new(-1.85, baseY + 2.35, tz), oakColor, Enum.Material.Wood, false)
	makePart(model, "ArmR", Vector3.new(0.5, 1.3, 3.0), cframe * CFrame.new(1.85, baseY + 2.35, tz), oakColor, Enum.Material.Wood, false)
	makePart(model, "BackOak", Vector3.new(3.4, 6.2, 0.55), cframe * CFrame.new(0, baseY + 4.9, tz + 1.35), oakColor, Enum.Material.Wood, true)
	makePart(model, "BackIronL", Vector3.new(0.45, 7.2, 0.7), cframe * CFrame.new(-1.8, baseY + 5.4, tz + 1.35), ironColor, Enum.Material.Metal, false)
	makePart(model, "BackIronR", Vector3.new(0.45, 6.3, 0.7), cframe * CFrame.new(1.8, baseY + 4.95, tz + 1.35), ironColor, Enum.Material.Metal, false)
	makeWedge(model, "BrokenCrest", Vector3.new(0.6, 1.4, 2.2), cframe * CFrame.new(-0.5, baseY + 8.3, tz + 1.35) * CFrame.Angles(0, math.rad(90), 0), ironColor, Enum.Material.Metal, false)

	-- Faded red cloth drape
	makePart(model, "ClothSeat", Vector3.new(2.4, 0.14, 2.8), cframe * CFrame.new(0, baseY + 1.85, tz - 0.1), clothColor, Enum.Material.Fabric, false)
	makePart(model, "ClothDrop", Vector3.new(2.1, 1.3, 0.14), cframe * CFrame.new(0, baseY + 1.2, tz - 1.55) * CFrame.Angles(math.rad(6), 0, 0), clothColor, Enum.Material.Fabric, false)
	makePart(model, "ClothBack", Vector3.new(2.2, 4.4, 0.14), cframe * CFrame.new(0, baseY + 4.2, tz + 1.02), clothColor, Enum.Material.Fabric, false)

	-- The crown floats above the throne (ThroneView.client.luau builds it)
	local crownHolder = makePart(model, "CrownHolder", Vector3.new(0.4, 0.4, 0.4), cframe * CFrame.new(0, baseY + 10.6, tz + 0.4), stoneColor, Enum.Material.Slate, false)
	crownHolder.Transparency = 1
	crownHolder.CastShadow = false
	local crownAttachment = Instance.new("Attachment")
	crownAttachment.Name = "Crown"
	crownAttachment.Parent = crownHolder
	local glow = makePart(model, "Glow", Vector3.new(0.4, 0.4, 0.4), cframe * CFrame.new(0, baseY + 6.5, tz - 5.5), stoneColor, Enum.Material.Slate, false)
	glow.Transparency = 1
	glow.CastShadow = false
	local shine = Instance.new("PointLight")
	shine.Color = Color3.fromRGB(255, 214, 160)
	shine.Range = 16
	shine.Brightness = 1.3
	shine.Shadows = false
	shine.Parent = glow

	-- Two iron candle stands with small flames
	for _, side in ipairs({ -1, 1 }) do
		local cx = side * 3.5
		local tag = side < 0 and "L" or "R"
		makePart(model, "StandBase_" .. tag, Vector3.new(1.1, 0.3, 1.1), cframe * CFrame.new(cx, baseY + 0.15, 0), ironColor, Enum.Material.Metal, false)
		makePart(model, "StandStem_" .. tag, Vector3.new(0.24, 3.2, 0.24), cframe * CFrame.new(cx, baseY + 1.9, 0), ironColor, Enum.Material.Metal, false)
		makePart(model, "StandCup_" .. tag, Vector3.new(0.7, 0.28, 0.7), cframe * CFrame.new(cx, baseY + 3.6, 0), ironColor, Enum.Material.Metal, false)
		local flame = Models.flame(model, "CandleFlame_" .. tag, cframe * CFrame.new(cx, baseY + 3.9, 0), 14, 1.0)
		flame.CanCollide = false
		flame.CanQuery = false
		flame.CanTouch = false
		local fire = flame:FindFirstChild("Fire")
		local light = flame:FindFirstChild("PointLight")
		if fire then
			fire.Size = 2
			fire.Heat = 3
		end
		if light then
			light.Shadows = false
		end
	end

	return {
		Model = model,
		Crown = crownAttachment,
	}
end

function CrownKits.wagon(parent, cframe)
	local model = Instance.new("Model")
	model.Name = "ReturnWagon"
	model.Parent = parent

	local woodColor = Color3.fromRGB(84, 58, 36)
	local woolColor = Color3.fromRGB(122, 48, 44)
	local sackColor = Color3.fromRGB(142, 122, 92)
	local warmLight = Color3.fromRGB(255, 195, 115)

	configureMesh(Models.place(model, "Cart", cframe, 1.3, false), false)

	-- Lantern on a pole with warm light
	makePart(model, "Pole", Vector3.new(0.24, 5.2, 0.24), cframe * CFrame.new(-1.85, 2.6, -1.6), woodColor, Enum.Material.Wood, false)
	makePart(model, "PoleArm", Vector3.new(1.1, 0.2, 0.2), cframe * CFrame.new(-1.4, 5.1, -1.6), woodColor, Enum.Material.Wood, false)
	configureMesh(Models.place(model, "Lantern", cframe * CFrame.new(-0.95, 4.15, -1.6), 1.0, false), false)

	local bulb = makePart(model, "LanternGlow", Vector3.new(0.35, 0.45, 0.35), cframe * CFrame.new(-0.95, 4.55, -1.6), warmLight, Enum.Material.Neon, false)
	bulb.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = warmLight
	light.Range = 18
	light.Brightness = 1.4
	light.Shadows = false
	light.Parent = bulb

	-- Folded blanket and two sacks in the cart bed
	makePart(model, "Blanket", Vector3.new(1.9, 0.45, 2.2), cframe * CFrame.new(-0.4, 1.55, 0.4) * CFrame.Angles(0, math.rad(10), 0), woolColor, Enum.Material.Fabric, false)
	makePart(model, "SackA", Vector3.new(1.2, 0.95, 1.5), cframe * CFrame.new(0.7, 1.75, 0.7) * CFrame.Angles(0, -math.rad(18), math.rad(8)), sackColor, Enum.Material.Fabric, false)
	makePart(model, "SackB", Vector3.new(1.1, 0.85, 1.4), cframe * CFrame.new(0.55, 1.7, -0.5) * CFrame.Angles(math.rad(10), math.rad(25), 0), sackColor, Enum.Material.Fabric, false)

	local prompt = makePrompt(model, "Prompt", cframe * CFrame.new(0, 3, 0))

	return {
		Model = model,
		Prompt = prompt,
	}
end

return CrownKits
