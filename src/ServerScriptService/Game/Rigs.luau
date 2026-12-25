-- Original block models for every creature. Legs and arms use Welds with a
-- "Swing" attribute, which the client animates.

local CollectionService = game:GetService("CollectionService")

local Rigs = {}

local METAL, CLOTH, PLASTIC, NEON =
	Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.SmoothPlastic, Enum.Material.Neon

local function newRig(name, rootSize, collide)
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = rootSize
	root.Transparency = 1
	root.CanCollide = collide
	root.Parent = model
	model.PrimaryPart = root
	CollectionService:AddTag(model, "Rig")
	return model, root
end

-- pivot: where the part is joined. hang: part centre relative to that point.
local function add(model, name, size, pivot, color, material, options)
	options = options or {}
	local root = model.PrimaryPart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Massless = true
	part.CanCollide = false
	part.CanTouch = false
	local weld = Instance.new("Weld")
	weld.Name = "Joint"
	weld.Part0 = root
	weld.Part1 = part
	weld.C0 = pivot
	weld.C1 = (options.Hang or CFrame.new()):Inverse()
	part.CFrame = root.CFrame * pivot * (options.Hang or CFrame.new())
	weld.Parent = part
	if options.Swing then
		weld:SetAttribute("Swing", options.Swing)
	end
	if options.Light then
		local source = Instance.new("PointLight")
		source.Color = color
		source.Range = options.Light
		source.Brightness = 1.6
		source.Parent = part
	end
	part.Parent = model
	return part
end

local function addHumanoid(model, hipHeight, speed)
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.HipHeight = hipHeight
	humanoid.WalkSpeed = speed
	humanoid.Parent = model
	return humanoid
end

function Rigs.wolf(speed)
	local model = newRig("Wolf", Vector3.new(2, 1.8, 3.6), true)
	local fur, dark = Color3.fromRGB(88, 84, 86), Color3.fromRGB(56, 54, 58)
	add(model, "Body", Vector3.new(1.9, 1.7, 3.6), CFrame.new(0, 0.2, 0), fur, PLASTIC)
	add(model, "Mane", Vector3.new(2.2, 2, 1.4), CFrame.new(0, 0.4, -1.3), dark, PLASTIC)
	add(model, "Skull", Vector3.new(1.4, 1.3, 1.4), CFrame.new(0, 1.1, -2.5), fur, PLASTIC)
	add(model, "Snout", Vector3.new(0.7, 0.6, 1), CFrame.new(0, 0.85, -3.5), dark, PLASTIC)
	for _, x in { -0.45, 0.45 } do
		add(model, "Ear", Vector3.new(0.4, 0.7, 0.3), CFrame.new(x, 2, -2.3), dark, PLASTIC)
		add(model, "Eye", Vector3.new(0.22, 0.18, 0.1), CFrame.new(x * 0.8, 1.3, -3.22), Color3.fromRGB(255, 210, 90), NEON)
	end
	add(model, "Tail", Vector3.new(0.5, 0.5, 1.8), CFrame.new(0, 0.7, 2.4) * CFrame.Angles(0.5, 0, 0), dark, PLASTIC)
	for index, spot in { { -0.7, -1.2 }, { 0.7, -1.2 }, { -0.7, 1.3 }, { 0.7, 1.3 } } do
		local swing = (index == 1 or index == 4) and 1 or -1
		add(model, "Leg", Vector3.new(0.55, 1.9, 0.6), CFrame.new(spot[1], -0.4, spot[2]), dark, PLASTIC, {
			Hang = CFrame.new(0, -0.9, 0),
			Swing = swing,
		})
	end
	return model, addHumanoid(model, 1.35, speed)
end

local function person(name, colors, speed, scale)
	local s = scale or 1
	local model = newRig(name, Vector3.new(2, 2, 1) * s, true)
	add(model, "Chest", Vector3.new(2.1, 2.1, 1.2) * s, CFrame.new(0, 0, 0), colors.Chest, colors.ChestMaterial or METAL)
	add(model, "Tabard", Vector3.new(1.3, 2.7, 1.3) * s, CFrame.new(0, -0.5 * s, 0), colors.Cloth, CLOTH)
	add(model, "Skull", Vector3.new(1.3, 1.4, 1.3) * s, CFrame.new(0, 1.75 * s, 0), colors.Head, colors.HeadMaterial or METAL)
	for _, side in { -1, 1 } do
		add(model, "Leg", Vector3.new(0.85, 2, 0.9) * s, CFrame.new(0.52 * side * s, -1 * s, 0), colors.Limbs, colors.ChestMaterial or METAL, {
			Hang = CFrame.new(0, -1 * s, 0),
			Swing = side,
		})
		add(model, "Arm", Vector3.new(0.75, 2.1, 0.8) * s, CFrame.new(1.45 * side * s, 0.9 * s, 0), colors.Limbs, colors.ChestMaterial or METAL, {
			Hang = CFrame.new(0, -0.95 * s, 0),
			Swing = -side,
		})
	end
	return model, addHumanoid(model, 2 * s, speed)
end

function Rigs.oathbroken(speed)
	local ember = Color3.fromRGB(255, 120, 40)
	local model, humanoid = person("Oathbroken", {
		Chest = Color3.fromRGB(74, 62, 58),
		Cloth = Color3.fromRGB(120, 40, 24),
		Head = Color3.fromRGB(64, 56, 54),
		Limbs = Color3.fromRGB(52, 44, 42),
	}, speed)
	add(model, "Visor", Vector3.new(1, 0.22, 0.1), CFrame.new(0, 1.8, -0.68), ember, NEON, { Light = 9 })
	for _, x in { -1.3, 1.3 } do
		add(model, "Shoulder", Vector3.new(1.2, 0.7, 1.4), CFrame.new(x, 1.1, 0), Color3.fromRGB(90, 74, 66), METAL)
	end
	-- Sword moves with the right arm because it shares its pivot
	add(model, "Blade", Vector3.new(0.2, 0.5, 3.6), CFrame.new(1.45, 0.9, 0), Color3.fromRGB(150, 140, 136), METAL, {
		Hang = CFrame.new(0, -1.9, -1.8),
		Swing = -1,
	})
	return model, humanoid
end

function Rigs.squire(speed)
	local model, humanoid = person("Squire", {
		Chest = Color3.fromRGB(150, 128, 92),
		ChestMaterial = CLOTH,
		Cloth = Color3.fromRGB(46, 84, 128),
		Head = Color3.fromRGB(224, 180, 146),
		HeadMaterial = PLASTIC,
		Limbs = Color3.fromRGB(120, 98, 70),
	}, speed, 0.78)
	add(model, "Hair", Vector3.new(1.12, 0.5, 1.12), CFrame.new(0, 1.9, 0.05), Color3.fromRGB(96, 58, 30), PLASTIC)
	for _, x in { -0.25, 0.25 } do
		add(model, "Eye", Vector3.new(0.14, 0.2, 0.06), CFrame.new(x, 1.4, -0.52), Color3.fromRGB(30, 26, 26), PLASTIC)
	end
	add(model, "Horn", Vector3.new(0.4, 0.4, 1), CFrame.new(0.75, -0.3, -0.3) * CFrame.Angles(0.5, 0, 0), Color3.fromRGB(210, 196, 160), PLASTIC)
	return model, humanoid
end

-- The Hollow King floats, so he has no Humanoid. King.luau moves him.
function Rigs.king()
	local model, root = newRig("HollowKing", Vector3.new(3, 5, 2), false)
	local cyan = Color3.fromRGB(120, 235, 245)
	local iron, rag = Color3.fromRGB(34, 38, 46), Color3.fromRGB(22, 24, 32)
	add(model, "Chest", Vector3.new(3.2, 3.2, 1.7), CFrame.new(0, 1.6, 0), iron, METAL)
	add(model, "Heart", Vector3.new(0.7, 1.5, 0.2), CFrame.new(0, 1.7, -0.9), cyan, NEON, { Light = 22 })
	for i = -1, 1 do
		add(model, "Rag", Vector3.new(1.1, 5.4 - math.abs(i), 0.5), CFrame.new(i * 1.05, 0.2, 0), rag, CLOTH, {
			Hang = CFrame.new(0, -2.4, 0),
			Swing = 0.35 * (i == 0 and -1 or 1),
		})
	end
	add(model, "Cape", Vector3.new(3.6, 7.4, 0.3), CFrame.new(0, 3, 1) * CFrame.Angles(-0.16, 0, 0), rag, CLOTH, {
		Hang = CFrame.new(0, -3.7, 0),
		Swing = 0.2,
	})
	add(model, "Helm", Vector3.new(1.6, 2, 1.7), CFrame.new(0, 4.4, 0), iron, METAL)
	for _, x in { -0.36, 0.36 } do
		add(model, "Eye", Vector3.new(0.32, 0.2, 0.1), CFrame.new(x, 4.5, -0.9), cyan, NEON)
	end
	-- Broken crown hovering over the helm
	for i = 0, 5 do
		local angle = i * math.pi / 3
		add(
			model,
			"Crown",
			Vector3.new(0.4, 1.5 + (i % 3) * 0.6, 0.3),
			CFrame.new(math.cos(angle) * 1.15, 6.4 + (i % 2) * 0.25, math.sin(angle) * 1.15) * CFrame.Angles(0, -angle, 0.18),
			cyan,
			NEON
		)
	end
	for _, side in { -1, 1 } do
		add(model, "Pauldron", Vector3.new(1.7, 1.2, 2), CFrame.new(side * 2.2, 3, 0), iron, METAL)
		add(model, "Arm", Vector3.new(0.8, 4.2, 0.8), CFrame.new(side * 2.2, 2.6, 0), rag, CLOTH, {
			Hang = CFrame.new(0, -2, 0),
			Swing = side * 0.4,
		})
	end
	add(model, "Greatsword", Vector3.new(0.3, 0.9, 7.5), CFrame.new(2.2, 2.6, 0), Color3.fromRGB(92, 96, 104), METAL, {
		Hang = CFrame.new(0, -4.4, 1.6) * CFrame.Angles(0.35, 0, 0),
		Swing = 0.4,
	})
	return model, root
end

return Rigs
