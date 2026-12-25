-- Builds the ground, the keep and the landmarks. Run once in edit mode so the
-- map is visible and editable in Studio. The server only builds it if missing.

local WorldBuilder = {}

local STONE = Color3.fromRGB(98, 98, 106)
local STONE_DARK = Color3.fromRGB(70, 70, 78)
local WOOD = Color3.fromRGB(92, 64, 42)
local IRON = Color3.fromRGB(52, 52, 58)
local CLOTH = Color3.fromRGB(122, 34, 34)
local EMBER = Color3.fromRGB(255, 150, 60)

-- Keep hills away from these places: x, z, radius
WorldBuilder.Landmarks = {
	Keep = Vector3.new(0, 0, 0),
	Watchtower = Vector3.new(-92, 0, -62),
	Cart = Vector3.new(72, 0, 86),
	Shrine = Vector3.new(130, 0, -130),
	Graveyard = Vector3.new(-150, 0, 140),
	Fort = Vector3.new(30, 0, -285),
	Camp = Vector3.new(275, 0, 60),
}

local function block(parent, name, size, cframe, color, material, extra)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in extra or {} do
		part[key] = value
	end
	part.Parent = parent
	return part
end

local function group(parent, name)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

local function light(part, color, range, brightness)
	local source = Instance.new("PointLight")
	source.Color = color
	source.Range = range
	source.Brightness = brightness
	source.Shadows = false
	source.Parent = part
	return source
end

local function torch(parent, cframe)
	block(parent, "TorchPole", Vector3.new(0.5, 3, 0.5), cframe, WOOD, Enum.Material.Wood)
	local flame = block(
		parent,
		"TorchFlame",
		Vector3.new(0.8, 1, 0.8),
		cframe * CFrame.new(0, 1.9, 0),
		EMBER,
		Enum.Material.Neon,
		{ CanCollide = false }
	)
	light(flame, EMBER, 18, 1.2)
end

local function wall(parent, cframe, length, height)
	block(parent, "Wall", Vector3.new(length, height, 3), cframe * CFrame.new(0, height / 2, 0), STONE, Enum.Material.Slate)
	block(
		parent,
		"WallBase",
		Vector3.new(length + 0.6, 2, 4),
		cframe * CFrame.new(0, 1, 0),
		STONE_DARK,
		Enum.Material.Slate
	)
	if height >= 11 then
		for x = -length / 2 + 1.5, length / 2 - 1.5, 4 do
			block(
				parent,
				"Merlon",
				Vector3.new(2, 2, 3),
				cframe * CFrame.new(x, height + 1, 0),
				STONE,
				Enum.Material.Slate
			)
		end
	end
end

local function tower(parent, position, height, whole)
	local base = CFrame.new(position)
	block(parent, "Tower", Vector3.new(11, height, 11), base * CFrame.new(0, height / 2, 0), STONE, Enum.Material.Slate)
	block(parent, "TowerFoot", Vector3.new(13, 3, 13), base * CFrame.new(0, 1.5, 0), STONE_DARK, Enum.Material.Slate)
	if whole then
		block(
			parent,
			"TowerCap",
			Vector3.new(13, 2, 13),
			base * CFrame.new(0, height + 1, 0),
			STONE_DARK,
			Enum.Material.Slate
		)
		for _, x in { -5, 0, 5 } do
			for _, z in { -5, 5 } do
				block(
					parent,
					"Merlon",
					Vector3.new(2.4, 2.4, 2.4),
					base * CFrame.new(x, height + 3.2, z),
					STONE,
					Enum.Material.Slate
				)
			end
		end
		-- Banner facing the courtyard
		local toCentre = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
		block(
			parent,
			"Banner",
			Vector3.new(4, 10, 0.3),
			toCentre * CFrame.new(0, height - 7, -6.8),
			CLOTH,
			Enum.Material.Fabric,
			{ CanCollide = false }
		)
	else
		-- Collapsed top
		for i = 1, 6 do
			local angle = i * 1.1
			block(
				parent,
				"Rubble",
				Vector3.new(3 + i % 3, 2 + i % 2, 3),
				base * CFrame.new(math.cos(angle) * 9, 0.8, math.sin(angle) * 9) * CFrame.Angles(0.3 * i, angle, 0.2 * i),
				STONE,
				Enum.Material.Slate
			)
		end
		block(
			parent,
			"BrokenTop",
			Vector3.new(6, 5, 11),
			base * CFrame.new(-2.5, height + 2, 0),
			STONE,
			Enum.Material.Slate
		)
	end
end

local function chestSpot(parent, position)
	block(parent, "ChestSpot", Vector3.new(1, 1, 1), CFrame.new(position), STONE, Enum.Material.Slate, {
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	})
end

local function buildTerrain(rng)
	local terrain = workspace.Terrain
	terrain:Clear()
	terrain:FillBlock(CFrame.new(0, -8, 0), Vector3.new(896, 16, 896), Enum.Material.Grass)

	-- Low hills, away from landmarks
	local placed = 0
	for _ = 1, 400 do
		if placed >= 70 then
			break
		end
		local x, z = rng:NextNumber(-380, 380), rng:NextNumber(-380, 380)
		local clear = Vector2.new(x, z).Magnitude > 100
		for _, spot in WorldBuilder.Landmarks do
			if Vector2.new(x - spot.X, z - spot.Z).Magnitude < 62 then
				clear = false
			end
		end
		if clear then
			local radius = rng:NextNumber(50, 90)
			local height = rng:NextNumber(3, 7)
			terrain:FillBall(Vector3.new(x, height - radius, z), radius, Enum.Material.Grass)
			placed += 1
		end
	end

	-- Paths from the gates, and the courtyard floor
	for _, angle in { 0, math.pi / 2, math.pi, -math.pi / 2 } do
		terrain:FillBlock(
			CFrame.Angles(0, angle, 0) * CFrame.new(0, -2, 70),
			Vector3.new(10, 4, 110),
			Enum.Material.Ground
		)
	end
	terrain:FillCylinder(CFrame.new(0, -2, 0), 4, 40, Enum.Material.Cobblestone)
end

local function buildKeep(root)
	local keep = group(root, "Keep")

	-- Ring of walls with a gate on each side
	local heights = { 13, 12, 6, 13, 9, 13, 4, 12, 13, 7, 12, 13 }
	local index = 0
	for quarter = 0, 3 do
		for step = -1, 1 do
			index += 1
			local angle = quarter * math.pi / 2 + math.pi / 4 + step * 0.36
			local at = CFrame.new(math.cos(angle) * 46, 0, math.sin(angle) * 46)
			local facing = CFrame.lookAt(at.Position, Vector3.zero)
			if step ~= 0 then
				wall(keep, facing, 15, heights[index])
			end
		end
	end
	tower(keep, Vector3.new(33, 0, 33), 24, true)
	tower(keep, Vector3.new(-33, 0, 33), 13, false)
	tower(keep, Vector3.new(-33, 0, -33), 26, true)
	tower(keep, Vector3.new(33, 0, -33), 15, false)

	for quarter = 0, 3 do
		for _, side in { -9, 9 } do
			local gate = CFrame.Angles(0, quarter * math.pi / 2, 0) * CFrame.new(side, 0, 45)
			block(keep, "GatePost", Vector3.new(3, 9, 3), gate * CFrame.new(0, 4.5, 0), STONE_DARK, Enum.Material.Slate)
			torch(keep, gate * CFrame.new(0, 10.5, 0))
		end
	end

	-- The Beacon
	local beacon = group(root, "Beacon")
	for i, size in { 16, 12, 8 } do
		block(
			beacon,
			"Step",
			Vector3.new(1, size, size),
			CFrame.new(0, i - 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
			i % 2 == 0 and STONE or STONE_DARK,
			Enum.Material.Slate,
			{ Shape = Enum.PartType.Cylinder }
		)
	end
	block(beacon, "Pillar", Vector3.new(3, 3, 3), CFrame.new(0, 4.5, 0), STONE_DARK, Enum.Material.Slate)
	local bowl = block(
		beacon,
		"Bowl",
		Vector3.new(1.6, 7, 7),
		CFrame.new(0, 6.6, 0) * CFrame.Angles(0, 0, math.pi / 2),
		IRON,
		Enum.Material.Metal,
		{ Shape = Enum.PartType.Cylinder }
	)
	beacon.PrimaryPart = bowl
	for i = 0, 7 do
		local angle = i * math.pi / 4
		block(
			beacon,
			"Spike",
			Vector3.new(0.5, 2.4, 0.5),
			CFrame.new(math.cos(angle) * 3.4, 8, math.sin(angle) * 3.4),
			IRON,
			Enum.Material.Metal,
			{ CanCollide = false }
		)
	end
	local flame = block(
		beacon,
		"Flame",
		Vector3.new(3.4, 3.4, 3.4),
		CFrame.new(0, 8.6, 0) * CFrame.Angles(0.6, 0.6, 0),
		EMBER,
		Enum.Material.Neon,
		{ CanCollide = false, CastShadow = false }
	)
	local glow = light(flame, Color3.fromRGB(255, 166, 84), 60, 3)
	glow.Name = "Glow"
	glow.Shadows = true
	local fire = Instance.new("Fire")
	fire.Name = "Fire"
	fire.Size = 14
	fire.Heat = 16
	fire.Color = Color3.fromRGB(255, 140, 50)
	fire.SecondaryColor = Color3.fromRGB(180, 40, 20)
	fire.Parent = flame

	-- Cauldron
	local cauldron = group(root, "Cauldron")
	block(cauldron, "CookCore", Vector3.new(3, 4, 4), CFrame.new(-13, 1.9, -4) * CFrame.Angles(0, 0, math.pi / 2), IRON, Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	block(cauldron, "Embers", Vector3.new(4, 0.5, 4), CFrame.new(-13, 0.25, -4), EMBER, Enum.Material.Neon)

	-- Forge
	local forge = group(root, "Forge")
	local at = CFrame.new(19, 0, -10) * CFrame.Angles(0, -math.pi / 4, 0)
	block(forge, "Furnace", Vector3.new(7, 7, 5), at * CFrame.new(0, 3.5, -5), STONE_DARK, Enum.Material.Brick)
	block(forge, "Chimney", Vector3.new(3, 8, 3), at * CFrame.new(0, 11, -5), STONE_DARK, Enum.Material.Brick)
	local mouth = block(forge, "Mouth", Vector3.new(3.4, 2.6, 0.4), at * CFrame.new(0, 2.6, -2.4), EMBER, Enum.Material.Neon)
	light(mouth, EMBER, 16, 1.5)
	block(forge, "AnvilFoot", Vector3.new(1.6, 1.6, 1.6), at * CFrame.new(0, 0.8, 2), WOOD, Enum.Material.Wood)
	block(forge, "ForgeCore", Vector3.new(3.6, 1.2, 1.6), at * CFrame.new(0, 2.2, 2), IRON, Enum.Material.Metal)
	for _, x in { -6, 6 } do
		block(forge, "Post", Vector3.new(0.8, 9, 0.8), at * CFrame.new(x, 4.5, 5), WOOD, Enum.Material.Wood)
	end
	block(forge, "Roof", Vector3.new(14, 0.6, 13), at * CFrame.new(0, 9.6, -0.5) * CFrame.Angles(0.12, 0, 0), WOOD, Enum.Material.WoodPlanks)

	-- Shared stockpile
	local stock = group(root, "Stockpile")
	local crate = CFrame.new(9, 0, -20) * CFrame.Angles(0, 0.3, 0)
	block(stock, "StockCore", Vector3.new(6, 3, 4), crate * CFrame.new(0, 1.5, 0), WOOD, Enum.Material.WoodPlanks)
	block(stock, "Lid", Vector3.new(6.4, 0.5, 4.4), crate * CFrame.new(0, 3.2, 0), IRON, Enum.Material.Metal)
	block(stock, "Barrel", Vector3.new(3.4, 2.6, 2.6), crate * CFrame.new(5, 1.7, 0.5) * CFrame.Angles(0, 0, math.pi / 2), WOOD, Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })

	-- Keep Bell
	local bell = group(root, "Bell")
	local frame = CFrame.new(-19, 0, 14) * CFrame.Angles(0, math.pi / 4, 0)
	for _, x in { -3, 3 } do
		block(bell, "Post", Vector3.new(0.9, 10, 0.9), frame * CFrame.new(x, 5, 0), WOOD, Enum.Material.Wood)
	end
	block(bell, "Beam", Vector3.new(8, 0.9, 1.2), frame * CFrame.new(0, 10, 0), WOOD, Enum.Material.Wood)
	block(bell, "BellCore", Vector3.new(3, 3.2, 3), frame * CFrame.new(0, 7.4, 0), Color3.fromRGB(150, 112, 48), Enum.Material.Metal)
	block(bell, "BellRim", Vector3.new(3.8, 0.7, 3.8), frame * CFrame.new(0, 5.7, 0), Color3.fromRGB(150, 112, 48), Enum.Material.Metal)

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "KeepSpawn"
	spawnPad.Size = Vector3.new(14, 1, 8)
	spawnPad.CFrame = CFrame.new(0, 0.2, 22) * CFrame.Angles(0, 0, 0)
	spawnPad.Anchored = true
	spawnPad.CanCollide = false
	spawnPad.Transparency = 1
	spawnPad.Neutral = true
	spawnPad.Duration = 0
	spawnPad.Parent = root
	for _, decal in spawnPad:GetChildren() do
		decal:Destroy()
	end
end

local function buildLandmarks(root, rng)
	local marks = WorldBuilder.Landmarks

	local watch = group(root, "Watchtower")
	tower(watch, marks.Watchtower, 20, false)
	torch(watch, CFrame.new(marks.Watchtower + Vector3.new(8, 1.5, 8)))
	chestSpot(watch, marks.Watchtower + Vector3.new(11, 0, 0))

	local cart = group(root, "BrokenCart")
	local cartAt = CFrame.new(marks.Cart) * CFrame.Angles(0, 0.7, 0.16)
	block(cart, "Bed", Vector3.new(6, 0.8, 10), cartAt * CFrame.new(0, 2.2, 0), WOOD, Enum.Material.WoodPlanks)
	for _, x in { -3, 3 } do
		block(cart, "Side", Vector3.new(0.4, 2, 10), cartAt * CFrame.new(x, 3.4, 0), WOOD, Enum.Material.WoodPlanks)
	end
	for _, z in { -3.4, 3.4 } do
		block(cart, "Wheel", Vector3.new(0.6, 4, 4), cartAt * CFrame.new(3.8, 1.8, z), IRON, Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })
	end
	chestSpot(cart, marks.Cart + Vector3.new(-7, 0, 3))

	local shrine = group(root, "Shrine")
	block(shrine, "Floor", Vector3.new(34, 1, 34), CFrame.new(marks.Shrine + Vector3.new(0, 0.2, 0)), STONE_DARK, Enum.Material.Cobblestone)
	for i = 0, 7 do
		local angle = i * math.pi / 4
		local height = i % 3 == 0 and 6 or 15
		block(shrine, "Column", Vector3.new(height, 2.6, 2.6), CFrame.new(marks.Shrine + Vector3.new(math.cos(angle) * 14, height / 2, math.sin(angle) * 14)) * CFrame.Angles(0, 0, math.pi / 2), STONE, Enum.Material.Marble, { Shape = Enum.PartType.Cylinder })
	end
	block(shrine, "Altar", Vector3.new(7, 3, 3), CFrame.new(marks.Shrine + Vector3.new(0, 2, -9)), STONE, Enum.Material.Marble)
	block(shrine, "SquireSpot", Vector3.new(1, 1, 1), CFrame.new(marks.Shrine + Vector3.new(0, 1, -5)), STONE, Enum.Material.Slate, { Transparency = 1, CanCollide = false, CanQuery = false })
	torch(shrine, CFrame.new(marks.Shrine + Vector3.new(5, 2.2, -9)))
	torch(shrine, CFrame.new(marks.Shrine + Vector3.new(-5, 2.2, -9)))
	chestSpot(shrine, marks.Shrine + Vector3.new(9, 0.7, 6))

	local graves = group(root, "Graveyard")
	for row = 0, 3 do
		for column = 0, 4 do
			block(
				graves,
				"Grave",
				Vector3.new(2.4, rng:NextNumber(2.5, 4), 0.7),
				CFrame.new(marks.Graveyard + Vector3.new(column * 7 - 14, 1.4, row * 8 - 12)) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15)),
				STONE,
				Enum.Material.Slate
			)
		end
	end
	chestSpot(graves, marks.Graveyard + Vector3.new(0, 0, 20))

	local fort = group(root, "FallenFort")
	tower(fort, marks.Fort + Vector3.new(-20, 0, 0), 22, false)
	tower(fort, marks.Fort + Vector3.new(20, 0, 0), 16, false)
	wall(fort, CFrame.new(marks.Fort + Vector3.new(0, 0, -14)), 30, 12)
	chestSpot(fort, marks.Fort + Vector3.new(0, 0, -6))
	chestSpot(fort, marks.Fort + Vector3.new(8, 0, -6))

	local camp = group(root, "RaiderCamp")
	for i = 0, 3 do
		local angle = i * math.pi / 2
		local tent = CFrame.new(marks.Camp) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, 14)
		for _, side in { -1, 1 } do
			block(camp, "Tent", Vector3.new(0.4, 9, 10), tent * CFrame.new(side * 2.6, 3.6, 0) * CFrame.Angles(0, 0, side * 0.62), CLOTH, Enum.Material.Fabric)
		end
	end
	torch(camp, CFrame.new(marks.Camp + Vector3.new(0, 1.5, 0)))
	chestSpot(camp, marks.Camp + Vector3.new(4, 0, 0))
end

function WorldBuilder.build()
	local old = workspace:FindFirstChild("World")
	if old then
		old:Destroy()
	end
	for _, name in { "Baseplate", "SpawnLocation" } do
		local leftover = workspace:FindFirstChild(name)
		if leftover then
			leftover:Destroy()
		end
	end
	local rng = Random.new(1348)
	buildTerrain(rng)
	local root = Instance.new("Folder")
	root.Name = "World"
	buildKeep(root)
	buildLandmarks(root, rng)
	root.Parent = workspace
	return root
end

function WorldBuilder.ensure()
	return workspace:FindFirstChild("World") or WorldBuilder.build()
end

return WorldBuilder
