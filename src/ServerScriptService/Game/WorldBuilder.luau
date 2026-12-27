-- Builds the ground, the keep and the landmarks. Run once in edit mode so the
-- map is visible and editable in Studio. The server only builds it if missing.

local Land = require(game:GetService("ReplicatedStorage"):WaitForChild("Land"))
local Models = require(script.Parent.Models)

local WorldBuilder = {}

-- Terrain smooths its top edge, so the walkable ground is this much above zero
local GROUND = 1.8

local STONE = Color3.fromRGB(98, 98, 106)
local STONE_DARK = Color3.fromRGB(70, 70, 78)
local WOOD = Color3.fromRGB(92, 64, 42)
local IRON = Color3.fromRGB(52, 52, 58)
local CLOTH = Color3.fromRGB(122, 34, 34)

-- Keep hills, trees and houses away from these places (Land)
WorldBuilder.Landmarks = { Keep = Vector3.zero }
for name, mark in Land.Landmarks do
	WorldBuilder.Landmarks[name] = mark.At
end
for region, at in Land.Stones do
	WorldBuilder.Landmarks["Stone" .. region] = at
end

-- Where the children are locked up in this run. Children.luau fills it
WorldBuilder.Caves = {}
-- Where the old houses stand in this run. Houses.luau fills it
WorldBuilder.Houses = {}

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

local function torch(parent, cframe)
	block(parent, "TorchPole", Vector3.new(0.4, 3, 0.4), cframe, WOOD, Enum.Material.Wood)
	block(parent, "TorchCage", Vector3.new(0.9, 0.5, 0.9), cframe * CFrame.new(0, 1.5, 0), IRON, Enum.Material.Metal, { CanCollide = false })
	Models.flame(parent, "TorchFlame", cframe * CFrame.new(0, 1.9, 0), 18, 1.2)
end

-- Tall walls and broken low ones are different models
local function wall(parent, cframe, length, height)
	local name = height >= 9 and "Wall" or "LowWall"
	local size = Models.size(name)
	local depth = name == "Wall" and 1.3 or 1
	Models.place(parent, name, cframe * CFrame.new(0, -0.4, 0), Vector3.new(length / size.X, (height + 1.5) / size.Y, depth), true)
end

local function tower(parent, position, height, whole)
	local toCentre = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
	if whole then
		Models.place(parent, "Tower", toCentre * CFrame.new(0, -0.4, 0), Vector3.new(1.2, (height + 1) / Models.size("Tower").Y, 1.2), true)
		block(
			parent,
			"Banner",
			Vector3.new(3.6, 9, 0.2),
			toCentre * CFrame.new(0, height - 11, -7.6),
			CLOTH,
			Enum.Material.Fabric,
			{ CanCollide = false }
		)
	else
		-- The broken side looks at the courtyard
		Models.place(parent, "RuinedTower", toCentre * CFrame.new(0, -0.4, 0), Vector3.new(1.15, height / Models.size("RuinedTower").Y, 1.15), true)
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
	-- Muted forest colours
	terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(100, 122, 62))
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(92, 76, 58))
	terrain:SetMaterialColor(Enum.Material.Cobblestone, Color3.fromRGB(112, 108, 104))
	terrain:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(104, 100, 104))
	terrain:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(74, 82, 62))
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(148, 134, 74))
	terrain:FillBlock(CFrame.new(0, -8, 0), Vector3.new(1440, 16, 1440), Enum.Material.Grass)

	-- Low hills, away from landmarks. Higher in the crags, almost none in the fen
	local placed = 0
	for _ = 1, 1400 do
		if placed >= 210 then
			break
		end
		local x, z = rng:NextNumber(-650, 650), rng:NextNumber(-650, 650)
		local far = Vector2.new(x, z).Magnitude
		local clear = far > 100 and far < Land.WALL - 60 and not Land.inBog(x, z, 45)
		for _, spot in WorldBuilder.Landmarks do
			if Vector2.new(x - spot.X, z - spot.Z).Magnitude < 62 then
				clear = false
			end
		end
		if clear then
			local region = Land.regionAt(x, z)
			local radius = rng:NextNumber(50, 90)
			local height = region == "Crags" and rng:NextNumber(5, 12) or region == "Fen" and rng:NextNumber(2, 3.5) or rng:NextNumber(3, 7)
			terrain:FillBall(Vector3.new(x, height - radius, z), radius, Enum.Material.Grass)
			placed += 1
		end
	end

	-- The ground of the regions. Neighbouring squares with the same ground are one stroke
	local STEP = 8
	for x = -Land.WALL - 4, Land.WALL + 4, STEP do
		local from, kind = nil, nil
		for z = -Land.WALL - 4, Land.WALL + 4 + STEP, STEP do
			local soil = z <= Land.WALL + 4 and Land.Regions[Land.regionAt(x, z)].Soil or nil
			if soil ~= kind then
				if kind and kind ~= Enum.Material.Grass then
					local region = Region3.new(Vector3.new(x - STEP / 2, -16, from - STEP / 2), Vector3.new(x + STEP / 2, 32, z - STEP / 2)):ExpandToGrid(4)
					terrain:ReplaceMaterial(region, 4, Enum.Material.Grass, kind)
				end
				from, kind = z, soil
			end
		end
		if x % 64 < STEP then
			task.wait()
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

	-- Bare earth where grass would grow through floors and tents
	for name, radius in { Shrine = 27, Camp = 13, Graveyard = 8, Court = 30, Chapel = 20, Quarry = 24 } do
		local spot = WorldBuilder.Landmarks[name]
		terrain:FillCylinder(CFrame.new(spot.X, -2, spot.Z), 4, radius, Enum.Material.Ground)
	end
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
			block(keep, "GatePost", Vector3.new(2.6, 9, 2.6), gate * CFrame.new(0, 4.5, 0), STONE, Enum.Material.Cobblestone)
			block(keep, "GateCap", Vector3.new(3.4, 0.8, 3.4), gate * CFrame.new(0, 8.8, 0), STONE_DARK, Enum.Material.Slate)
			torch(keep, gate * CFrame.new(0, 10.5, 0))
		end
	end

	-- The Beacon. The mesh is only for show, plain cylinders do the blocking.
	local beacon = group(root, "Beacon")
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	Models.place(beacon, "Brazier", CFrame.new(), 1.25)
	Models.collider(beacon, "Step", Vector3.new(1.4, 14, 14), CFrame.new(0, 0.7, 0) * upright, Enum.PartType.Cylinder)
	local bowl = Models.collider(beacon, "Bowl", Vector3.new(9, 8, 8), CFrame.new(0, 5, 0) * upright, Enum.PartType.Cylinder)
	-- Nobody can stand in the fire
	Models.collider(beacon, "BowlTop", Vector3.new(24, 8, 8), CFrame.new(0, 21.5, 0) * upright, Enum.PartType.Cylinder).CanQuery = false
	beacon.PrimaryPart = bowl
	block(beacon, "Coals", Vector3.new(0.6, 7.6, 7.6), CFrame.new(0, 9.3, 0) * upright, Color3.fromRGB(226, 92, 30), Enum.Material.CrackedLava, {
		Shape = Enum.PartType.Cylinder,
		CanCollide = false,
		CastShadow = false,
	})
	local flame = Models.collider(beacon, "Flame", Vector3.new(3.4, 3.4, 3.4), CFrame.new(0, 9.8, 0))
	flame.CanCollide = false
	flame.CanQuery = false
	local glow = Instance.new("PointLight")
	glow.Name = "Glow"
	glow.Color = Color3.fromRGB(255, 166, 84)
	glow.Range = 60
	glow.Brightness = 3
	glow.Shadows = true
	glow.Parent = flame
	local fire = Instance.new("Fire")
	fire.Name = "Fire"
	fire.Size = 14
	fire.Heat = 16
	fire.Color = Color3.fromRGB(255, 140, 50)
	fire.SecondaryColor = Color3.fromRGB(180, 40, 20)
	fire.Parent = flame

	-- Cauldron
	local cauldron = group(root, "Cauldron")
	Models.place(cauldron, "Cauldron", CFrame.new(-13, 0, -4), 0.95)
	Models.collider(cauldron, "CookCore", Vector3.new(4, 4.4, 4.4), CFrame.new(-13, 2, -4) * upright, Enum.PartType.Cylinder)
	Models.flame(cauldron, "Embers", CFrame.new(-13, 0.9, -4), 12, 0.8)

	-- Forge
	local forge = group(root, "Forge")
	local at = CFrame.new(19, 0, -10) * CFrame.Angles(0, -math.pi / 4, 0)
	Models.place(forge, "Forge", at * CFrame.new(0, 0, -4.5) * CFrame.Angles(0, math.pi, 0), 1, true)
	Models.flame(forge, "Mouth", at * CFrame.new(0, 3.6, 0.2), 16, 1.5)
	block(forge, "AnvilFoot", Vector3.new(1.5, 1.9, 1.9), at * CFrame.new(0, 0.75, 4) * upright, WOOD, Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })
	block(forge, "AnvilWaist", Vector3.new(1.1, 0.7, 0.8), at * CFrame.new(0, 1.8, 4), IRON, Enum.Material.Metal)
	block(forge, "ForgeCore", Vector3.new(2.4, 0.7, 1.2), at * CFrame.new(0, 2.45, 4), IRON, Enum.Material.Metal)
	block(forge, "AnvilHorn", Vector3.new(0.9, 0.7, 1.5), at * CFrame.new(1.95, 2.45, 4) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(math.pi, 0, 0), IRON, Enum.Material.Metal, { Shape = Enum.PartType.Wedge })

	-- Shared stockpile
	local stock = group(root, "Stockpile")
	local crate = CFrame.new(9, 0, -20) * CFrame.Angles(0, 0.3, 0)
	Models.place(stock, "Stockpile", crate, 1.35)
	Models.collider(stock, "StockCore", Vector3.new(5.6, 5, 5), crate * CFrame.new(0, 2.5, 0))

	-- Keep Bell
	local bell = group(root, "Bell")
	local frame = CFrame.new(-19, 0, 14) * CFrame.Angles(0, math.pi / 4, 0)
	for _, x in { -3, 3 } do
		block(bell, "Post", Vector3.new(0.9, 10, 0.9), frame * CFrame.new(x, 5, 0), WOOD, Enum.Material.Wood)
		block(bell, "Foot", Vector3.new(1, 0.8, 4), frame * CFrame.new(x, 0.4, 0), WOOD, Enum.Material.Wood)
		block(bell, "Brace", Vector3.new(0.5, 3, 0.5), frame * CFrame.new(x * 0.72, 8.9, 0) * CFrame.Angles(0, 0, x > 0 and 0.8 or -0.8), WOOD, Enum.Material.Wood)
	end
	block(bell, "Beam", Vector3.new(8, 0.9, 1.2), frame * CFrame.new(0, 10, 0), WOOD, Enum.Material.Wood)
	Models.place(bell, "Bell", frame * CFrame.new(0, 5.3, 0), 0.97, true).Name = "BellCore"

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

-- A stone tall enough to be seen from far away. Oathstones.luau wakes it
local function buildOathstones(root)
	local stones = group(root, "Oathstones")
	for region, at in Land.Stones do
		local model = group(stones, region)
		local base = CFrame.lookAt(at, Vector3.zero)
		block(model, "Dais", Vector3.new(1.2, 17, 17), base * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2), STONE_DARK, Enum.Material.Slate, { Shape = Enum.PartType.Cylinder })
		local stone = block(model, "Stone", Vector3.new(5, 19, 2.6), base * CFrame.new(0, 9, 0) * CFrame.Angles(0.03, 0, 0.05), STONE, Enum.Material.Slate)
		block(model, "StoneCap", Vector3.new(3.4, 3, 2.2), stone.CFrame * CFrame.new(0, 10.6, 0) * CFrame.Angles(0, 0, 0.35), STONE, Enum.Material.Slate)
		for i = 1, 4 do
			block(model, "Rune", Vector3.new(i % 2 == 0 and 1.8 or 0.5, i % 2 == 0 and 0.45 or 1.7, 0.2), stone.CFrame * CFrame.new((i % 3 - 1) * 0.7, 6 - i * 2.8, -1.36) * CFrame.Angles(0, 0, i * 0.5), Color3.fromRGB(70, 74, 82), Enum.Material.Slate, { CanCollide = false, CastShadow = false })
		end
		for i = 0, 4 do
			local angle = i * math.pi * 2 / 5 + 0.6
			block(model, "Small", Vector3.new(1.8, 4 + i % 3, 1.4), base * CFrame.new(math.cos(angle) * 7.6, 1.6, math.sin(angle) * 7.6) * CFrame.Angles(0.1, -angle, 0.08), STONE_DARK, Enum.Material.Slate)
		end
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(110, 224, 236)
		light.Range = 30
		light.Brightness = 1.6
		light.Enabled = false
		light.Parent = stone
		model.PrimaryPart = stone
	end
end

-- The old places near the wall, one in every region
local function buildFarPlaces(root, rng)
	local marks = WorldBuilder.Landmarks

	-- Quarry: cut blocks, a crane and a cart that never left
	local quarry = group(root, "Quarry")
	for i = 0, 8 do
		local angle = i * 0.62 + 0.5
		local tall = rng:NextNumber(5, 13)
		block(quarry, "Cut", Vector3.new(rng:NextNumber(9, 14), tall, 8), CFrame.new(marks.Quarry) * CFrame.Angles(0, angle, 0) * CFrame.new(0, tall / 2 - 1, 25), i % 2 == 0 and STONE or STONE_DARK, Enum.Material.Basalt)
	end
	block(quarry, "Mast", Vector3.new(1.4, 20, 1.4), CFrame.new(marks.Quarry + Vector3.new(-9, 9, -6)), WOOD, Enum.Material.Wood)
	block(quarry, "Arm", Vector3.new(17, 1.1, 1.1), CFrame.new(marks.Quarry + Vector3.new(-3, 18, -6)) * CFrame.Angles(0, 0, 0.16), WOOD, Enum.Material.Wood)
	block(quarry, "Rope", Vector3.new(0.25, 11, 0.25), CFrame.new(marks.Quarry + Vector3.new(4.6, 13.6, -6)), Color3.fromRGB(150, 128, 92), Enum.Material.Fabric, { CanCollide = false })
	block(quarry, "Load", Vector3.new(4, 3.4, 4), CFrame.new(marks.Quarry + Vector3.new(4.6, 6.6, -6)) * CFrame.Angles(0, 0.4, 0), STONE, Enum.Material.Basalt)
	Models.place(quarry, "Cart", CFrame.new(marks.Quarry + Vector3.new(8, -0.2, 8)) * CFrame.Angles(0, 2, 0), 1.1, true)
	torch(quarry, CFrame.new(marks.Quarry + Vector3.new(-2, 1.5, 6)))
	chestSpot(quarry, marks.Quarry + Vector3.new(0, 0, -12))
	chestSpot(quarry, marks.Quarry + Vector3.new(-12, 0, 4))

	-- Chapel: three walls without a roof, half sunk into the mud
	local chapel = group(root, "Chapel")
	for i, side in { { -13, 0, 12, 90 }, { 13, 0, 7, 90 }, { 0, -15, 12, 0 } } do
		wall(chapel, CFrame.new(marks.Chapel + Vector3.new(side[1], -1, side[2])) * CFrame.Angles(0, math.rad(side[4]), 0.03 * i), 26, side[3])
	end
	block(chapel, "Floor", Vector3.new(24, 1, 28), CFrame.new(marks.Chapel + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0.015, 0, 0.02), STONE_DARK, Enum.Material.Cobblestone)
	for i = 0, 3 do
		block(chapel, "Bench", Vector3.new(8, 1.4, 1.6), CFrame.new(marks.Chapel + Vector3.new(i % 2 == 0 and -6 or 6, 1.2, i < 2 and 2 or 8)) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0), WOOD, Enum.Material.Wood)
	end
	Models.place(chapel, "Bell", CFrame.new(marks.Chapel + Vector3.new(8, 0.8, -8)) * CFrame.Angles(0.5, 0.4, 0.9), 1.2, true)
	torch(chapel, CFrame.new(marks.Chapel + Vector3.new(-8, 2, -11)))
	torch(chapel, CFrame.new(marks.Chapel + Vector3.new(4, 2, -11)))
	chestSpot(chapel, marks.Chapel + Vector3.new(-2, 0.4, -10))
	chestSpot(chapel, marks.Chapel + Vector3.new(-9, 0.4, 10))

	-- Court: a ring of high columns around a golden sun in the floor
	local court = group(root, "GoldenCourt")
	local gold = Color3.fromRGB(196, 156, 70)
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	block(court, "Floor", Vector3.new(1, 46, 46), CFrame.new(marks.Court + Vector3.new(0, 0.2, 0)) * flat, Color3.fromRGB(150, 140, 120), Enum.Material.Limestone, { Shape = Enum.PartType.Cylinder })
	block(court, "Sun", Vector3.new(1.1, 15, 15), CFrame.new(marks.Court + Vector3.new(0, 0.24, 0)) * flat, gold, Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	for i = 0, 11 do
		local angle = i * math.pi / 6
		if i % 2 == 0 then
			block(court, "Ray", Vector3.new(7, 1.08, 1.2), CFrame.new(marks.Court + Vector3.new(0, 0.24, 0)) * CFrame.Angles(0, -angle, 0) * CFrame.new(12, 0, 0), gold, Enum.Material.Metal)
		end
		local spot = CFrame.new(marks.Court + Vector3.new(math.cos(angle) * 20, 0.6, math.sin(angle) * 20)) * CFrame.Angles(0, -angle, 0)
		if i == 4 or i == 9 then
			Models.place(court, "Column", spot * CFrame.new(1, 1.6, 0) * CFrame.Angles(0, 0.4, -math.pi / 2), 1.2, true)
		else
			Models.place(court, "Column", spot, i % 3 == 0 and 1.9 or 1.6, true)
		end
	end
	torch(court, CFrame.new(marks.Court + Vector3.new(9, 2, 9)))
	torch(court, CFrame.new(marks.Court + Vector3.new(-9, 2, -9)))
	chestSpot(court, marks.Court + Vector3.new(0, 0.6, -13))
	chestSpot(court, marks.Court + Vector3.new(12, 0.6, 0))
end

-- What gives every region its look: rocks in the crags, pools in the fen, fallen columns in the ruins
local function buildScenery(root, rng)
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = root
	for _, bog in Land.Bogs do
		block(scenery, "Bog", Vector3.new(0.3, bog[3] * 2, bog[3] * 2), CFrame.new(bog[1], 0.12, bog[2]) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(46, 62, 50), Enum.Material.Glass, {
			Shape = Enum.PartType.Cylinder,
			Transparency = 0.12,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		})
	end
	local counts = { Crags = 46, Ruins = 40 }
	for _ = 1, 3000 do
		if counts.Crags + counts.Ruins <= 0 then
			break
		end
		local angle, far = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber(240 ^ 2, 655 ^ 2))
		local x, z = math.cos(angle) * far, math.sin(angle) * far
		local region = Land.regionAt(x, z)
		local clear = (counts[region] or 0) > 0
		for _, spot in WorldBuilder.Landmarks do
			clear = clear and Vector2.new(x - spot.X, z - spot.Z).Magnitude > 46
		end
		if clear then
			counts[region] -= 1
			local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -240, 0))
			-- build() lifts everything by GROUND at the end
			local base = CFrame.new(x, (hit and hit.Position.Y or GROUND) - GROUND, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			if region == "Crags" then
				local size = rng:NextNumber(1.8, 3.6)
				Models.place(scenery, "Rock", base * CFrame.new(0, -1.2, 0), Vector3.new(size, size * rng:NextNumber(0.9, 2), size), true)
			elseif rng:NextNumber() < 0.45 then
				Models.place(scenery, "Column", base * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, -math.pi / 2), rng:NextNumber(1, 1.4), true)
			elseif rng:NextNumber() < 0.6 then
				Models.place(scenery, "Column", base * CFrame.new(0, -0.6, 0) * CFrame.Angles(0.06, 0, 0.05), rng:NextNumber(0.6, 1.5), true)
			else
				wall(scenery, base, rng:NextNumber(10, 15), rng:NextNumber(4, 6))
			end
		end
	end
end

local function buildLandmarks(root, rng)
	local marks = WorldBuilder.Landmarks

	local watch = group(root, "Watchtower")
	tower(watch, marks.Watchtower, 20, false)
	torch(watch, CFrame.new(marks.Watchtower + Vector3.new(11, 1.5, 9)))
	chestSpot(watch, marks.Watchtower + Vector3.new(14, 0, 0))

	local cart = group(root, "BrokenCart")
	Models.place(cart, "Cart", CFrame.new(marks.Cart) * CFrame.Angles(0, 0.7, 0), 1.2, true)
	chestSpot(cart, marks.Cart + Vector3.new(-8, 0, 3))

	local shrine = group(root, "Shrine")
	block(shrine, "Floor", Vector3.new(34, 1, 34), CFrame.new(marks.Shrine + Vector3.new(0, 0.2, 0)), STONE_DARK, Enum.Material.Cobblestone)
	for i = 0, 7 do
		local angle = i * math.pi / 4
		local spot = CFrame.new(marks.Shrine + Vector3.new(math.cos(angle) * 14, 0.6, math.sin(angle) * 14)) * CFrame.Angles(0, -angle, 0)
		if i % 3 == 0 then
			-- Fallen: lies outwards from its place
			Models.place(shrine, "Column", spot * CFrame.new(1, 1.6, 0) * CFrame.Angles(0, 0.4, -math.pi / 2), 1.1, true)
		else
			Models.place(shrine, "Column", spot, 1.45, true)
		end
	end
	block(shrine, "Altar", Vector3.new(6, 2.4, 2.4), CFrame.new(marks.Shrine + Vector3.new(0, 1.9, -9)), STONE, Enum.Material.Cobblestone)
	block(shrine, "AltarTop", Vector3.new(7.4, 0.7, 3.4), CFrame.new(marks.Shrine + Vector3.new(0, 3.3, -9)), STONE_DARK, Enum.Material.Slate)
	torch(shrine, CFrame.new(marks.Shrine + Vector3.new(5, 2.2, -9)))
	torch(shrine, CFrame.new(marks.Shrine + Vector3.new(-5, 2.2, -9)))
	chestSpot(shrine, marks.Shrine + Vector3.new(9, 0.7, 6))

	local graves = group(root, "Graveyard")
	for row = 0, 3 do
		for column = 0, 4 do
			Models.place(
				graves,
				"Grave",
				CFrame.new(marks.Graveyard + Vector3.new(column * 7 - 14, -0.2, row * 8 - 12))
					* CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(-0.2, 0.2), rng:NextNumber(-0.15, 0.15)),
				rng:NextNumber(1.4, 1.9),
				true
			)
		end
	end
	chestSpot(graves, marks.Graveyard + Vector3.new(0, 0, 20))
	-- The way down into the catacombs (Catacombs.luau). Its mouth looks at the graves
	local crypt = CFrame.new(marks.Graveyard + Vector3.new(0, 0, -25)) * CFrame.Angles(0, math.pi, 0)
	Models.place(graves, "Crypt", crypt * CFrame.new(0, -0.5, 0), 1.05, true)
	local mouth = Models.collider(graves, "CryptDoor", Vector3.new(5, 7, 1), crypt * CFrame.new(0, 3.5, -6))
	mouth.CanCollide = false
	mouth.CanQuery = false
	for _, x in { -9.5, 9.5 } do
		torch(graves, crypt * CFrame.new(x, 1.5, -6))
	end

	local fort = group(root, "FallenFort")
	tower(fort, marks.Fort + Vector3.new(-20, 0, 0), 22, false)
	tower(fort, marks.Fort + Vector3.new(20, 0, 0), 16, false)
	wall(fort, CFrame.new(marks.Fort + Vector3.new(-7.5, 0, -14)), 15, 12)
	wall(fort, CFrame.new(marks.Fort + Vector3.new(7.5, 0, -14)), 15, 6)
	chestSpot(fort, marks.Fort + Vector3.new(0, 0, -6))
	chestSpot(fort, marks.Fort + Vector3.new(8, 0, -6))

	buildFarPlaces(root, rng)

	local camp = group(root, "RaiderCamp")
	for i = 0, 3 do
		local angle = i * math.pi / 2
		local tent = CFrame.new(marks.Camp) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, 14)
		Models.place(camp, "Tent", tent, 1.3, true)
	end
	torch(camp, CFrame.new(marks.Camp + Vector3.new(0, 1.5, 0)))
	chestSpot(camp, marks.Camp + Vector3.new(4, 0, 0))
end

-- The end of the land: a high grey wall all around it, with battlements and towers. Above it stands
-- an unseen one, so that nobody gets over it by flying or climbing
local BORDER = { Radius = Land.WALL, Sides = 60, Height = 46, Thick = 8, Deep = 8, Unseen = 260 }

local function buildBorder(root)
	local border = group(root, "Border")
	local grey, light, dark = Color3.fromRGB(172, 172, 178), Color3.fromRGB(196, 196, 202), Color3.fromRGB(146, 146, 154)
	local cobble, brick = Enum.Material.Cobblestone, Enum.Material.Slate
	local flat = { CastShadow = false }
	local width = 2 * BORDER.Radius * math.tan(math.pi / BORDER.Sides) + 1
	local tall = BORDER.Height + BORDER.Deep
	local middle = (BORDER.Height - BORDER.Deep) / 2
	local side = group(border, "Side")
	for i = 1, BORDER.Sides do
		local turn = CFrame.Angles(0, i / BORDER.Sides * math.pi * 2, 0)
		local face = turn * CFrame.new(0, 0, BORDER.Radius)
		block(side, "Wall", Vector3.new(width, tall, BORDER.Thick), face * CFrame.new(0, middle, 0), grey, cobble, flat)
		block(side, "Foot", Vector3.new(width, 5 + BORDER.Deep, BORDER.Thick + 3), face * CFrame.new(0, (5 - BORDER.Deep) / 2, 0), dark, cobble, flat)
		block(side, "Ledge", Vector3.new(width, 2, BORDER.Thick + 3), face * CFrame.new(0, BORDER.Height, 0), light, brick, flat)
		for k = -2, 2 do
			block(side, "Merlon", Vector3.new(8, 6, 3), face * CFrame.new(k * 14, BORDER.Height + 4, -4), grey, cobble, flat)
		end
		block(side, "Unseen", Vector3.new(width, BORDER.Unseen, BORDER.Thick), face * CFrame.new(0, BORDER.Height + BORDER.Unseen / 2, 0), grey, brick, {
			Transparency = 1,
			CanQuery = false,
			CastShadow = false,
		})

		local corner = turn * CFrame.Angles(0, math.pi / BORDER.Sides, 0) * CFrame.new(0, 0, BORDER.Radius / math.cos(math.pi / BORDER.Sides))
		block(side, "Tower", Vector3.new(14, tall + 10, 14), corner * CFrame.new(0, middle + 5, 0), dark, cobble, flat)
		block(side, "TowerTop", Vector3.new(17, 4, 17), corner * CFrame.new(0, BORDER.Height + 12, 0), light, brick, flat)
		-- Glows through the dark, without a light of its own: there are sixty of them
		block(side, "Ember", Vector3.new(6, 5, 6), corner * CFrame.new(0, BORDER.Height + 16, 0) * CFrame.Angles(0, math.pi / 4, 0), Color3.fromRGB(214, 82, 22), Enum.Material.Neon, flat)
	end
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
	buildOathstones(root)
	buildScenery(root, rng)
	buildBorder(root)
	for _, part in root:GetDescendants() do
		if part:IsA("BasePart") then
			part.CFrame += Vector3.new(0, GROUND, 0)
		end
	end
	-- What people must find from anywhere is never streamed out
	for _, name in { "Keep", "Beacon", "Cauldron", "Forge", "Stockpile", "Bell" } do
		root[name].ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end
	root.Parent = workspace
	return root
end

function WorldBuilder.ensure()
	local root = workspace:FindFirstChild("World") or WorldBuilder.build()
	if not root:FindFirstChild("Border") then
		buildBorder(root)
	end
	return root
end

return WorldBuilder
