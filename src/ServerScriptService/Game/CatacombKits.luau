-- Builds the five medieval catacomb rooms, connecting corridors, props, and game spots.
local CatacombKits = {}

export type Pick = {
	Bones: number?,
	Fork: number?,
	Choir: number?,
}

export type Helpers = {
	mesh: (parent: Instance, name: string, bottom: CFrame, scale: number | Vector3, solid: boolean) -> BasePart,
	flame: (parent: Instance, name: string, cframe: CFrame, range: number, brightness: number) -> (),
}

export type Spots = {
	Entry: CFrame,
	Exit: CFrame,
	Fights: {
		Bones: { CFrame },
		Fork: { CFrame },
		Choir: { CFrame },
	},
	Gates: {
		Bones: CFrame,
		Fork: CFrame,
		Choir: CFrame,
	},
	Door: CFrame,
	Chest: CFrame,
	Boss: CFrame,
	Braziers: { CFrame },
	Middle: Vector3,
	Rubble: { CFrame },
}

local WALL_THICK = 3
local SLAB_THICK = 2
local CORRIDOR_WIDTH = 12
local CORRIDOR_HEIGHT = 13

local COL_STONE = Color3.fromRGB(92, 92, 100)
local COL_DARK = Color3.fromRGB(62, 62, 70)
local COL_PALE = Color3.fromRGB(190, 182, 160)
local COL_RED = Color3.fromRGB(110, 40, 40)
local COL_BRASS = Color3.fromRGB(176, 130, 62)
local COL_TEAL = Color3.fromRGB(60, 150, 150)

local function clampVersion(value: number?): number
	if type(value) ~= "number" then
		return 1
	end
	local rounded = math.floor(value + 0.5)
	if rounded < 1 then
		return 1
	elseif rounded > 3 then
		return 3
	end
	return rounded
end

local function makeModel(parent: Instance?, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	if parent then
		model.Parent = parent
	end
	return model
end

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	solid: boolean,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if solid then
		part.CanCollide = true
	else
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
	end
	part.Parent = parent
	return part
end

local function placeMesh(
	helpers: Helpers,
	parent: Instance,
	name: string,
	bottom: CFrame,
	scale: number | Vector3,
	solid: boolean
): BasePart
	local part = helpers.mesh(parent, name, bottom, scale, solid)
	if part then
		part.Anchored = true
		part.CanTouch = false
		if not solid then
			part.CanCollide = false
			part.CanQuery = false
			part.CastShadow = false
		end
	end
	return part
end

-- Creates a wall along Z with a centered 12x13 corridor opening.
local function buildOpenZWall(
	parent: Instance,
	namePrefix: string,
	sizeX: number,
	height: number,
	wallCenterZ: number
)
	local sideWidth = sizeX * 0.5 + WALL_THICK - CORRIDOR_WIDTH * 0.5
	local sideOffsetX = CORRIDOR_WIDTH * 0.5 + sideWidth * 0.5
	makePart(
		parent,
		namePrefix .. "West",
		Vector3.new(sideWidth, height, WALL_THICK),
		CFrame.new(-sideOffsetX, height * 0.5, wallCenterZ),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
	makePart(
		parent,
		namePrefix .. "East",
		Vector3.new(sideWidth, height, WALL_THICK),
		CFrame.new(sideOffsetX, height * 0.5, wallCenterZ),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
	local lintelHeight = height - CORRIDOR_HEIGHT
	makePart(
		parent,
		namePrefix .. "Lintel",
		Vector3.new(CORRIDOR_WIDTH, lintelHeight, WALL_THICK),
		CFrame.new(0, CORRIDOR_HEIGHT + lintelHeight * 0.5, wallCenterZ),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
end

-- Builds the basic room box; returns the floor and ceiling bounds.
local function buildRoomShell(
	parent: Instance,
	name: string,
	sizeX: number,
	sizeZ: number,
	centerZ: number,
	height: number,
	openNorth: boolean,
	openSouth: boolean,
	skipWestWall: boolean?
): Model
	local room = makeModel(parent, name)
	local outerX = sizeX + WALL_THICK * 2
	local outerZ = sizeZ + WALL_THICK * 2

	-- Floor top sits at y = 0; ceiling bottom sits at y = height.
	makePart(
		room,
		"Floor",
		Vector3.new(outerX, SLAB_THICK, outerZ),
		CFrame.new(0, -SLAB_THICK * 0.5, centerZ),
		COL_DARK,
		Enum.Material.Slate,
		true
	)
	makePart(
		room,
		"Ceiling",
		Vector3.new(outerX, SLAB_THICK, outerZ),
		CFrame.new(0, height + SLAB_THICK * 0.5, centerZ),
		COL_DARK,
		Enum.Material.Basalt,
		true
	)

	-- Side walls span the inside Z length so corner joints stay sealed.
	local wallOffsetX = sizeX * 0.5 + WALL_THICK * 0.5
	if not skipWestWall then
		makePart(
			room,
			"WestWall",
			Vector3.new(WALL_THICK, height, sizeZ),
			CFrame.new(-wallOffsetX, height * 0.5, centerZ),
			COL_STONE,
			Enum.Material.Cobblestone,
			true
		)
	end
	makePart(
		room,
		"EastWall",
		Vector3.new(WALL_THICK, height, sizeZ),
		CFrame.new(wallOffsetX, height * 0.5, centerZ),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)

	local northWallZ = centerZ - sizeZ * 0.5 - WALL_THICK * 0.5
	if openNorth then
		buildOpenZWall(room, "NorthWall", sizeX, height, northWallZ)
	else
		makePart(
			room,
			"NorthWall",
			Vector3.new(outerX, height, WALL_THICK),
			CFrame.new(0, height * 0.5, northWallZ),
			COL_STONE,
			Enum.Material.Cobblestone,
			true
		)
	end

	local southWallZ = centerZ + sizeZ * 0.5 + WALL_THICK * 0.5
	if openSouth then
		buildOpenZWall(room, "SouthWall", sizeX, height, southWallZ)
	else
		makePart(
			room,
			"SouthWall",
			Vector3.new(outerX, height, WALL_THICK),
			CFrame.new(0, height * 0.5, southWallZ),
			COL_STONE,
			Enum.Material.Cobblestone,
			true
		)
	end

	return room
end

local function buildCorridors(parent: Instance)
	local corridors = makeModel(parent, "Corridors")
	local spans = {
		{ startZ = -16, endZ = -24 },
		{ startZ = -72, endZ = -80 },
		{ startZ = -132, endZ = -140 },
		{ startZ = -204, endZ = -212 },
	}
	local outerWidth = CORRIDOR_WIDTH + WALL_THICK * 2
	local wallX = CORRIDOR_WIDTH * 0.5 + WALL_THICK * 0.5

	for idx, span in ipairs(spans) do
		local length = math.abs(span.startZ - span.endZ)
		local midZ = (span.startZ + span.endZ) * 0.5
		local tag = "Corridor" .. tostring(idx)

		makePart(
			corridors,
			tag .. "Floor",
			Vector3.new(outerWidth, SLAB_THICK, length),
			CFrame.new(0, -SLAB_THICK * 0.5, midZ),
			COL_DARK,
			Enum.Material.Slate,
			true
		)
		makePart(
			corridors,
			tag .. "Ceiling",
			Vector3.new(outerWidth, SLAB_THICK, length),
			CFrame.new(0, CORRIDOR_HEIGHT + SLAB_THICK * 0.5, midZ),
			COL_DARK,
			Enum.Material.Basalt,
			true
		)
		makePart(
			corridors,
			tag .. "WestWall",
			Vector3.new(WALL_THICK, CORRIDOR_HEIGHT, length),
			CFrame.new(-wallX, CORRIDOR_HEIGHT * 0.5, midZ),
			COL_STONE,
			Enum.Material.Cobblestone,
			true
		)
		makePart(
			corridors,
			tag .. "EastWall",
			Vector3.new(WALL_THICK, CORRIDOR_HEIGHT, length),
			CFrame.new(wallX, CORRIDOR_HEIGHT * 0.5, midZ),
			COL_STONE,
			Enum.Material.Cobblestone,
			true
		)
	end
end

local function buildStairsRoom(parent: Instance, helpers: Helpers)
	local room = buildRoomShell(parent, "Stairs", 26, 26, 0, 16, true, false, false)

	-- Stepped stone stair rising along +Z into a sealed dark arch.
	for step = 1, 6 do
		local stepHeight = step * 0.9
		local stepZ = 8.4 + step * 0.72
		makePart(
			room,
			"StairStep" .. tostring(step),
			Vector3.new(7.4, stepHeight, 0.8),
			CFrame.new(0, stepHeight * 0.5, stepZ),
			COL_STONE,
			Enum.Material.Cobblestone,
			true
		)
	end
	makePart(
		room,
		"StairRailWest",
		Vector3.new(1.1, 3.2, 5.2),
		CFrame.new(-4.2, 1.6, 10.4),
		COL_DARK,
		Enum.Material.Basalt,
		true
	)
	makePart(
		room,
		"StairRailEast",
		Vector3.new(1.1, 3.2, 5.2),
		CFrame.new(4.2, 1.6, 10.4),
		COL_DARK,
		Enum.Material.Basalt,
		true
	)

	-- Solid dark arch frame at the top of the stairs.
	makePart(
		room,
		"ArchVoid",
		Vector3.new(7.2, 8.2, 0.5),
		CFrame.new(0, 8.3, 12.75),
		COL_DARK,
		Enum.Material.Basalt,
		true
	)
	makePart(
		room,
		"ArchPillarWest",
		Vector3.new(1.4, 8.8, 1.2),
		CFrame.new(-4.3, 7.6, 12.4),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
	makePart(
		room,
		"ArchPillarEast",
		Vector3.new(1.4, 8.8, 1.2),
		CFrame.new(4.3, 7.6, 12.4),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
	makePart(
		room,
		"ArchLintel",
		Vector3.new(10, 1.8, 1.3),
		CFrame.new(0, 12.6, 12.4),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)

	-- Flanking fire baskets and old crates.
	placeMesh(helpers, room, "FireBasketWest", CFrame.new(-8.5, 0, 7.5), 1, true)
	placeMesh(helpers, room, "FireBasketEast", CFrame.new(8.5, 0, 7.5), 1, true)
	helpers.flame(room, "StairsFlameWest", CFrame.new(-8.5, 4.7, 7.5), 24, 1.5)
	helpers.flame(room, "StairsFlameEast", CFrame.new(8.5, 4.7, 7.5), 24, 1.5)

	placeMesh(helpers, room, "CrateNorthWest", CFrame.new(-10.5, 0, -9.5), 1, true)
	placeMesh(helpers, room, "CrateMidWest", CFrame.new(-10.5, 0, -5.5), 0.85, true)
	placeMesh(helpers, room, "BarrelNorthEast", CFrame.new(10.5, 0, -9.5), 1, true)
	placeMesh(helpers, room, "CrateSouthEast", CFrame.new(10.2, 0, 10.2), 0.9, true)
end

local function addBoneNiche(parent: Instance, tag: string, wallX: number, centerZ: number, inwardDir: number)
	local backX = wallX + inwardDir * 0.25
	makePart(
		parent,
		tag .. "Back",
		Vector3.new(0.5, 6.8, 7.4),
		CFrame.new(backX, 6.0, centerZ),
		COL_DARK,
		Enum.Material.Basalt,
		false
	)
	makePart(
		parent,
		tag .. "Shelf",
		Vector3.new(1.1, 0.4, 7.6),
		CFrame.new(wallX + inwardDir * 0.55, 5.2, centerZ),
		COL_STONE,
		Enum.Material.Slate,
		false
	)

	-- Stacked pale round stones and clean pale bone sticks.
	local itemX = wallX + inwardDir * 0.65
	makePart(
		parent,
		tag .. "RoundStoneA",
		Vector3.new(0.95, 0.95, 0.95),
		CFrame.new(itemX, 3.05, centerZ - 2.1),
		COL_PALE,
		Enum.Material.Slate,
		false,
		Enum.PartType.Ball
	)
	makePart(
		parent,
		tag .. "RoundStoneB",
		Vector3.new(0.9, 0.9, 0.9),
		CFrame.new(itemX, 5.85, centerZ + 2.0),
		COL_PALE,
		Enum.Material.Slate,
		false,
		Enum.PartType.Ball
	)
	makePart(
		parent,
		tag .. "BoneStickA",
		Vector3.new(0.28, 0.28, 2.4),
		CFrame.new(itemX, 2.75, centerZ + 1.1) * CFrame.Angles(0, math.rad(14), 0),
		COL_PALE,
		Enum.Material.Slate,
		false
	)
	makePart(
		parent,
		tag .. "BoneStickB",
		Vector3.new(0.28, 0.28, 2.2),
		CFrame.new(itemX, 5.55, centerZ - 1.2) * CFrame.Angles(0, math.rad(-12), 0),
		COL_PALE,
		Enum.Material.Slate,
		false
	)
end

local function buildBonesRoom(parent: Instance, version: number, helpers: Helpers): { CFrame }
	local room = buildRoomShell(parent, "Bones", 46, 42, -48, 18, true, true, false)

	-- Wall niches and stone pilasters along both side walls.
	local nicheZs = { -36, -48, -60 }
	for idx, nz in ipairs(nicheZs) do
		addBoneNiche(room, "NicheWest" .. tostring(idx), -23, nz, 1)
		addBoneNiche(room, "NicheEast" .. tostring(idx), 23, nz, -1)
	end
	local pilasterZs = { -30, -42, -54, -66 }
	for idx, pz in ipairs(pilasterZs) do
		makePart(
			room,
			"PilasterWest" .. tostring(idx),
			Vector3.new(1.0, 18, 1.4),
			CFrame.new(-22.5, 9, pz),
			COL_STONE,
			Enum.Material.Cobblestone,
			true
		)
		makePart(
			room,
			"PilasterEast" .. tostring(idx),
			Vector3.new(1.0, 18, 1.4),
			CFrame.new(22.5, 9, pz),
			COL_STONE,
			Enum.Material.Cobblestone,
			true
		)
	end

	-- Two wall sconce embers for the hall.
	makePart(
		room,
		"SconceWest",
		Vector3.new(1.0, 1.2, 1.0),
		CFrame.new(-22.2, 7.6, -48),
		COL_BRASS,
		Enum.Material.Metal,
		false
	)
	makePart(
		room,
		"SconceEast",
		Vector3.new(1.0, 1.2, 1.0),
		CFrame.new(22.2, 7.6, -48),
		COL_BRASS,
		Enum.Material.Metal,
		false
	)
	helpers.flame(room, "BonesFlameWest", CFrame.new(-21.6, 8.6, -48), 26, 1.4)
	helpers.flame(room, "BonesFlameEast", CFrame.new(21.6, 8.6, -48), 26, 1.4)

	local fightSpots: { CFrame }
	local lookSouth = Vector3.new(0, 0, 1)

	if version == 1 then
		-- Four stone coffins in two neat rows.
		local coffinPositions = {
			{ x = -10, z = -40 },
			{ x = 10, z = -40 },
			{ x = -10, z = -56 },
			{ x = 10, z = -56 },
		}
		for idx, pos in ipairs(coffinPositions) do
			makePart(
				room,
				"CoffinBase" .. tostring(idx),
				Vector3.new(4.0, 1.9, 8.0),
				CFrame.new(pos.x, 0.95, pos.z),
				COL_DARK,
				Enum.Material.Basalt,
				true
			)
			makePart(
				room,
				"CoffinLid" .. tostring(idx),
				Vector3.new(3.4, 0.55, 7.4),
				CFrame.new(pos.x, 2.175, pos.z),
				COL_STONE,
				Enum.Material.Slate,
				true
			)
		end

		local rawSpots = {
			Vector3.new(0, 3, -41),
			Vector3.new(0, 3, -48),
			Vector3.new(0, 3, -56),
			Vector3.new(0, 3, -63),
			Vector3.new(-17, 3, -48),
			Vector3.new(17, 3, -48),
			Vector3.new(-17, 3, -63),
			Vector3.new(17, 3, -63),
		}
		fightSpots = {}
		for i, p in ipairs(rawSpots) do
			fightSpots[i] = CFrame.lookAt(p, p + lookSouth)
		end
	elseif version == 2 then
		-- Six tall stone columns in two rows.
		local pillarZs = { -37, -48, -59 }
		local colScale = Vector3.new(1, 18 / 10.1, 1)
		for idx, pz in ipairs(pillarZs) do
			placeMesh(helpers, room, "ColumnWest" .. tostring(idx), CFrame.new(-10, 0, pz), colScale, true)
			placeMesh(helpers, room, "ColumnEast" .. tostring(idx), CFrame.new(10, 0, pz), colScale, true)
		end

		local rawSpots = {
			Vector3.new(0, 3, -41),
			Vector3.new(0, 3, -48),
			Vector3.new(0, 3, -55),
			Vector3.new(0, 3, -63),
			Vector3.new(-17, 3, -42),
			Vector3.new(17, 3, -42),
			Vector3.new(-17, 3, -54),
			Vector3.new(17, 3, -54),
		}
		fightSpots = {}
		for i, p in ipairs(rawSpots) do
			fightSpots[i] = CFrame.lookAt(p, p + lookSouth)
		end
	else
		-- Round stone altar in the center rotated 90 degrees on Z so Cylinder is upright.
		local upright = CFrame.Angles(0, 0, math.rad(90))
		makePart(
			room,
			"AltarStep",
			Vector3.new(0.8, 8.0, 8.0),
			CFrame.new(0, 0.4, -48) * upright,
			COL_DARK,
			Enum.Material.Basalt,
			true,
			Enum.PartType.Cylinder
		)
		makePart(
			room,
			"AltarCore",
			Vector3.new(2.4, 5.6, 5.6),
			CFrame.new(0, 2.0, -48) * upright,
			COL_STONE,
			Enum.Material.Cobblestone,
			true,
			Enum.PartType.Cylinder
		)
		makePart(
			room,
			"AltarTop",
			Vector3.new(0.5, 6.4, 6.4),
			CFrame.new(0, 3.45, -48) * upright,
			COL_PALE,
			Enum.Material.Slate,
			true,
			Enum.PartType.Cylinder
		)

		-- Candles arranged cleanly around the altar top.
		for c = 1, 5 do
			local angle = (c - 1) * (math.pi * 2 / 5)
			local cx = math.cos(angle) * 2.1
			local cz = -48 + math.sin(angle) * 2.1
			local h = 0.65 + (c % 2) * 0.25
			makePart(
				room,
				"Candle" .. tostring(c),
				Vector3.new(h, 0.34, 0.34),
				CFrame.new(cx, 3.7 + h * 0.5, cz) * upright,
				COL_PALE,
				Enum.Material.Slate,
				false,
				Enum.PartType.Cylinder
			)
			makePart(
				room,
				"CandleGlow" .. tostring(c),
				Vector3.new(0.18, 0.26, 0.18),
				CFrame.new(cx, 3.7 + h + 0.13, cz),
				COL_BRASS,
				Enum.Material.Neon,
				false
			)
		end

		local rawSpots = {
			Vector3.new(-11, 3, -41),
			Vector3.new(11, 3, -41),
			Vector3.new(-11, 3, -55),
			Vector3.new(11, 3, -55),
			Vector3.new(-16, 3, -48),
			Vector3.new(16, 3, -48),
			Vector3.new(-9, 3, -63),
			Vector3.new(9, 3, -63),
		}
		fightSpots = {}
		for i, p in ipairs(rawSpots) do
			fightSpots[i] = CFrame.lookAt(p, p + lookSouth)
		end
	end

	return fightSpots
end

local function buildForkRoom(parent: Instance, version: number, helpers: Helpers): { CFrame }
	-- Skip default west wall so we can cut the 14-deep alcove on -X.
	local room = buildRoomShell(parent, "Fork", 50, 46, -106, 18, true, true, true)

	-- West wall segments around the alcove opening (z in [-113, -99], height 12).
	makePart(
		room,
		"WestWallNorth",
		Vector3.new(WALL_THICK, 18, 16),
		CFrame.new(-26.5, 9, -121),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
	makePart(
		room,
		"WestWallSouth",
		Vector3.new(WALL_THICK, 18, 16),
		CFrame.new(-26.5, 9, -91),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
	makePart(
		room,
		"WestWallLintel",
		Vector3.new(WALL_THICK, 6, 14),
		CFrame.new(-26.5, 15, -106),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)

	-- Sealed 14-deep alcove shell (inside x from -25 to -39).
	makePart(
		room,
		"AlcoveFloor",
		Vector3.new(14, SLAB_THICK, 20),
		CFrame.new(-35, -SLAB_THICK * 0.5, -106),
		COL_DARK,
		Enum.Material.Slate,
		true
	)
	makePart(
		room,
		"AlcoveCeiling",
		Vector3.new(14, SLAB_THICK, 20),
		CFrame.new(-35, 12 + SLAB_THICK * 0.5, -106),
		COL_DARK,
		Enum.Material.Basalt,
		true
	)
	makePart(
		room,
		"AlcoveBackWall",
		Vector3.new(WALL_THICK, 12, 20),
		CFrame.new(-40.5, 6, -106),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
	makePart(
		room,
		"AlcoveNorthWall",
		Vector3.new(11, 12, WALL_THICK),
		CFrame.new(-33.5, 6, -114.5),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
	makePart(
		room,
		"AlcoveSouthWall",
		Vector3.new(11, 12, WALL_THICK),
		CFrame.new(-33.5, 6, -97.5),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)

	-- Shallow dark teal water and dry path per version.
	if version == 1 then
		-- Dry 10-wide way in the middle and an 8-wide dry branch to the alcove.
		makePart(
			room,
			"WaterEast",
			Vector3.new(20, 0.15, 46),
			CFrame.new(15, 0.075, -106),
			COL_TEAL,
			Enum.Material.Glass,
			false
		).Transparency = 0.42
		makePart(
			room,
			"WaterWestSouth",
			Vector3.new(20, 0.15, 19),
			CFrame.new(-15, 0.075, -92.5),
			COL_TEAL,
			Enum.Material.Glass,
			false
		).Transparency = 0.42
		makePart(
			room,
			"WaterWestNorth",
			Vector3.new(20, 0.15, 19),
			CFrame.new(-15, 0.075, -119.5),
			COL_TEAL,
			Enum.Material.Glass,
			false
		).Transparency = 0.42
	elseif version == 2 then
		-- Dry way running along +X with dry +Z and -Z landings.
		makePart(
			room,
			"WaterPool",
			Vector3.new(35, 0.15, 30),
			CFrame.new(-7.5, 0.075, -106),
			COL_TEAL,
			Enum.Material.Glass,
			false
		).Transparency = 0.42
		makePart(
			room,
			"WalkCurb",
			Vector3.new(0.8, 0.22, 30),
			CFrame.new(10.4, 0.11, -106),
			COL_STONE,
			Enum.Material.Cobblestone,
			false
		)
	else
		-- Shallow water across the room with flat stepping plates above it.
		makePart(
			room,
			"WaterFlood",
			Vector3.new(48, 0.15, 38),
			CFrame.new(0, 0.075, -106),
			COL_TEAL,
			Enum.Material.Glass,
			false
		).Transparency = 0.42
		local plates = {
			Vector3.new(0, 0.1, -86),
			Vector3.new(-3, 0.1, -93),
			Vector3.new(-7, 0.1, -100),
			Vector3.new(-9, 0.1, -106),
			Vector3.new(-19, 0.1, -106),
			Vector3.new(-3, 0.1, -112),
			Vector3.new(3, 0.1, -118),
			Vector3.new(0, 0.1, -125),
		}
		for idx, pos in ipairs(plates) do
			makePart(
				room,
				"SteppingPlate" .. tostring(idx),
				Vector3.new(9.0, 0.2, 6.2),
				CFrame.new(pos),
				COL_STONE,
				Enum.Material.Slate,
				false
			)
		end
	end

	-- Rocks, mushrooms, and two fire baskets.
	placeMesh(helpers, room, "RockNorthWest", CFrame.new(-21, 0, -125), 0.9, true)
	placeMesh(helpers, room, "RockSouthWest", CFrame.new(-21, 0, -87), 0.85, true)
	placeMesh(helpers, room, "RockNorthEast", CFrame.new(21, 0, -125), 0.9, true)
	placeMesh(helpers, room, "MushroomsA", CFrame.new(-23.5, 0, -118), 1.2, false)
	placeMesh(helpers, room, "MushroomsB", CFrame.new(23.5, 0, -96), 1.1, false)
	placeMesh(helpers, room, "MushroomsC", CFrame.new(-23.5, 0, -95), 1.0, false)

	placeMesh(helpers, room, "FireBasketAlcove", CFrame.new(-22, 0, -96), 1, true)
	placeMesh(helpers, room, "FireBasketEast", CFrame.new(22, 0, -115), 1, true)
	helpers.flame(room, "ForkFlameAlcove", CFrame.new(-22, 4.7, -96), 24, 1.4)
	helpers.flame(room, "ForkFlameEast", CFrame.new(22, 4.7, -115), 24, 1.4)

	local lookSouth = Vector3.new(0, 0, 1)
	local rawSpots = {
		Vector3.new(-14, 3, -98),
		Vector3.new(14, 3, -98),
		Vector3.new(-6, 3, -104),
		Vector3.new(6, 3, -104),
		Vector3.new(-14, 3, -112),
		Vector3.new(14, 3, -112),
		Vector3.new(-7, 3, -122),
		Vector3.new(7, 3, -122),
	}
	local fightSpots = {}
	for i, p in ipairs(rawSpots) do
		fightSpots[i] = CFrame.lookAt(p, p + lookSouth)
	end
	return fightSpots
end

local function buildChoirRoom(parent: Instance, version: number, helpers: Helpers): { CFrame }
	local room = buildRoomShell(parent, "Choir", 40, 58, -172, 20, true, true, false)

	-- Red worn carpet running down the middle.
	local carpetSegments = {
		{ z = -151, len = 13, w = 7.4 },
		{ z = -166, len = 14, w = 7.0 },
		{ z = -181, len = 13, w = 7.2 },
		{ z = -194, len = 11, w = 6.8 },
	}
	for idx, seg in ipairs(carpetSegments) do
		makePart(
			room,
			"Carpet" .. tostring(idx),
			Vector3.new(seg.w, 0.06, seg.len),
			CFrame.new(0, 0.03, seg.z),
			COL_RED,
			Enum.Material.Fabric,
			false
		)
	end

	-- Big cracked round window shape high on the west wall (dim teal Neon shards).
	makePart(
		room,
		"WindowFrame",
		Vector3.new(0.4, 9.2, 9.2),
		CFrame.new(-19.8, 13.5, -172),
		COL_DARK,
		Enum.Material.Basalt,
		false,
		Enum.PartType.Cylinder
	)
	local shardAngles = { 12, 68, 128, 195, 255, 315 }
	for idx, deg in ipairs(shardAngles) do
		local rad = math.rad(deg)
		local shard = makePart(
			room,
			"WindowShard" .. tostring(idx),
			Vector3.new(0.18, 3.2, 2.1),
			CFrame.new(-19.55, 13.5 + math.sin(rad) * 2.1, -172 + math.cos(rad) * 2.1)
				* CFrame.Angles(rad, 0, 0),
			COL_TEAL,
			Enum.Material.Neon,
			false
		)
		shard.Transparency = 0.35
	end

	placeMesh(helpers, room, "FireBasketSouthWest", CFrame.new(-17, 0, -147), 1, true)
	placeMesh(helpers, room, "FireBasketNorthEast", CFrame.new(17, 0, -197), 1, true)
	helpers.flame(room, "ChoirFlameSouthWest", CFrame.new(-17, 4.7, -147), 26, 1.4)
	helpers.flame(room, "ChoirFlameNorthEast", CFrame.new(17, 4.7, -197), 26, 1.4)

	local lookSouth = Vector3.new(0, 0, 1)
	local fightSpots = {}

	if version == 1 then
		-- Rows of broken stone benches on both sides.
		local benchZs = { -155, -166, -178, -189 }
		for idx, bz in ipairs(benchZs) do
			if idx % 2 == 0 then
				makePart(
					room,
					"BenchWestA" .. tostring(idx),
					Vector3.new(3.4, 1.7, 2.4),
					CFrame.new(-16.2, 0.85, bz) * CFrame.Angles(0, math.rad(8), 0),
					COL_STONE,
					Enum.Material.Cobblestone,
					true
				)
				makePart(
					room,
					"BenchWestB" .. tostring(idx),
					Vector3.new(3.0, 1.5, 2.4),
					CFrame.new(-12.5, 0.75, bz + 0.5) * CFrame.Angles(0, math.rad(-10), 0),
					COL_STONE,
					Enum.Material.Cobblestone,
					true
				)
				makePart(
					room,
					"BenchEast" .. tostring(idx),
					Vector3.new(7.0, 1.8, 2.4),
					CFrame.new(14.5, 0.9, bz),
					COL_STONE,
					Enum.Material.Cobblestone,
					true
				)
			else
				makePart(
					room,
					"BenchWest" .. tostring(idx),
					Vector3.new(7.0, 1.8, 2.4),
					CFrame.new(-14.5, 0.9, bz),
					COL_STONE,
					Enum.Material.Cobblestone,
					true
				)
				makePart(
					room,
					"BenchEastA" .. tostring(idx),
					Vector3.new(3.2, 1.6, 2.4),
					CFrame.new(12.6, 0.8, bz - 0.4) * CFrame.Angles(0, math.rad(12), 0),
					COL_STONE,
					Enum.Material.Cobblestone,
					true
				)
				makePart(
					room,
					"BenchEastB" .. tostring(idx),
					Vector3.new(3.4, 1.8, 2.4),
					CFrame.new(16.4, 0.9, bz),
					COL_STONE,
					Enum.Material.Cobblestone,
					true
				)
			end
		end

		local rawSpots = {
			Vector3.new(-4, 3, -158),
			Vector3.new(4, 3, -158),
			Vector3.new(-4, 3, -169),
			Vector3.new(4, 3, -169),
			Vector3.new(-4, 3, -181),
			Vector3.new(4, 3, -181),
			Vector3.new(-4, 3, -193),
			Vector3.new(4, 3, -193),
		}
		for i, p in ipairs(rawSpots) do
			fightSpots[i] = CFrame.lookAt(p, p + lookSouth)
		end
	elseif version == 2 then
		-- Tucked side benches plus three fallen columns to weave around.
		local tuckedZs = { -160, -184 }
		for idx, bz in ipairs(tuckedZs) do
			makePart(
				room,
				"SideBenchWest" .. tostring(idx),
				Vector3.new(4.0, 1.7, 6.0),
				CFrame.new(-17.0, 0.85, bz),
				COL_STONE,
				Enum.Material.Cobblestone,
				true
			)
			makePart(
				room,
				"SideBenchEast" .. tostring(idx),
				Vector3.new(4.0, 1.7, 6.0),
				CFrame.new(17.0, 0.85, bz),
				COL_STONE,
				Enum.Material.Cobblestone,
				true
			)
		end

		placeMesh(
			helpers,
			room,
			"FallenColumn1",
			CFrame.new(-0.5, 2, -156) * CFrame.Angles(0, 0, math.rad(90)),
			1,
			true
		)
		placeMesh(
			helpers,
			room,
			"FallenColumn2",
			CFrame.new(0.5, 2, -172) * CFrame.Angles(0, 0, -math.rad(90)),
			1,
			true
		)
		placeMesh(
			helpers,
			room,
			"FallenColumn3",
			CFrame.new(-0.5, 2, -187) * CFrame.Angles(0, 0, math.rad(90)),
			1,
			true
		)

		local rawSpots = {
			Vector3.new(6, 3, -157),
			Vector3.new(9, 3, -163),
			Vector3.new(-6, 3, -166),
			Vector3.new(-6, 3, -173),
			Vector3.new(6, 3, -180),
			Vector3.new(7, 3, -188),
			Vector3.new(-7, 3, -195),
			Vector3.new(7, 3, -195),
		}
		for i, p in ipairs(rawSpots) do
			fightSpots[i] = CFrame.lookAt(p, p + lookSouth)
		end
	else
		-- Broken benches on both sides plus hanging bells high under the ceiling.
		local benchZs = { -156, -172, -188 }
		for idx, bz in ipairs(benchZs) do
			makePart(
				room,
				"BenchWest" .. tostring(idx),
				Vector3.new(7.0, 1.8, 2.4),
				CFrame.new(-14.5, 0.9, bz),
				COL_STONE,
				Enum.Material.Cobblestone,
				true
			)
			makePart(
				room,
				"BenchEast" .. tostring(idx),
				Vector3.new(7.0, 1.8, 2.4),
				CFrame.new(14.5, 0.9, bz),
				COL_STONE,
				Enum.Material.Cobblestone,
				true
			)
		end

		local bells = {
			Vector3.new(0, 12.2, -158),
			Vector3.new(-7, 12.8, -172),
			Vector3.new(7, 12.8, -172),
			Vector3.new(0, 12.2, -186),
		}
		for idx, bp in ipairs(bells) do
			placeMesh(helpers, room, "HangingBell" .. tostring(idx), CFrame.new(bp), 1.15, false)
			local rodHeight = 20 - (bp.Y + 4.8)
			makePart(
				room,
				"BellChain" .. tostring(idx),
				Vector3.new(0.28, rodHeight, 0.28),
				CFrame.new(bp.X, bp.Y + 4.8 + rodHeight * 0.5, bp.Z),
				COL_DARK,
				Enum.Material.Metal,
				false
			)
		end

		local rawSpots = {
			Vector3.new(-4, 3, -158),
			Vector3.new(4, 3, -158),
			Vector3.new(-4, 3, -169),
			Vector3.new(4, 3, -169),
			Vector3.new(-4, 3, -181),
			Vector3.new(4, 3, -181),
			Vector3.new(-4, 3, -193),
			Vector3.new(4, 3, -193),
		}
		for i, p in ipairs(rawSpots) do
			fightSpots[i] = CFrame.lookAt(p, p + lookSouth)
		end
	end

	return fightSpots
end

local function buildSanctumRoom(parent: Instance, helpers: Helpers): { CFrame }
	local centerZ = -253
	local center = Vector3.new(0, 0, centerZ)
	local room = buildRoomShell(parent, "Sanctum", 76, 76, centerZ, 28, false, true, false)

	-- Eight columns in a radius-31 circle, offset by 22.5 degrees to frame entrance and bell frame.
	local colScale = Vector3.new(1.15, 28 / 10.1, 1.15)
	for i = 1, 8 do
		local angle = (i - 0.5) * (math.pi * 2 / 8)
		local pos = Vector3.new(math.cos(angle) * 31, 0, centerZ + math.sin(angle) * 31)
		local bottom = CFrame.lookAt(pos, center)
		placeMesh(helpers, room, "SanctumColumn" .. tostring(i), bottom, colScale, true)
	end

	-- Diagonal corner walls give the square room an octagonal look.
	local cornerOffsets = {
		{ x = -31, z = centerZ - 31, yaw = math.rad(45) },
		{ x = 31, z = centerZ - 31, yaw = math.rad(-45) },
		{ x = -31, z = centerZ + 31, yaw = math.rad(-45) },
		{ x = 31, z = centerZ + 31, yaw = math.rad(45) },
	}
	for idx, c in ipairs(cornerOffsets) do
		makePart(
			room,
			"CornerWall" .. tostring(idx),
			Vector3.new(20, 28, 3),
			CFrame.new(c.x, 14, c.z) * CFrame.Angles(0, c.yaw, 0),
			COL_STONE,
			Enum.Material.Cobblestone,
			true
		)
	end

	-- Thin inlaid brass floor ring (radius 23, inside the open 28-stud arena).
	local ringSegments = 24
	local ringRadius = 23
	local segLen = (2 * math.pi * ringRadius) / ringSegments + 0.15
	for i = 1, ringSegments do
		local angle = (i - 1) * (2 * math.pi / ringSegments)
		local rx = math.cos(angle) * ringRadius
		local rz = centerZ + math.sin(angle) * ringRadius
		makePart(
			room,
			"BrassRing" .. tostring(i),
			Vector3.new(1.3, 0.05, segLen),
			CFrame.lookAt(Vector3.new(rx, 0.025, rz), Vector3.new(0, 0.025, centerZ)),
			COL_BRASS,
			Enum.Material.Metal,
			false
		)
	end

	-- Empty bell frame at the -Z end, outside the radius-28 circle.
	local bellZ = -286
	makePart(
		room,
		"BellFramePlinth",
		Vector3.new(16, 1.2, 5),
		CFrame.new(0, 0.6, bellZ),
		COL_DARK,
		Enum.Material.Basalt,
		true
	)
	makePart(
		room,
		"BellFrameWest",
		Vector3.new(2.5, 16, 3),
		CFrame.new(-6, 9.2, bellZ),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
	makePart(
		room,
		"BellFrameEast",
		Vector3.new(2.5, 16, 3),
		CFrame.new(6, 9.2, bellZ),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
	makePart(
		room,
		"BellFrameBeam",
		Vector3.new(16, 2.5, 3.5),
		CFrame.new(0, 18.45, bellZ),
		COL_STONE,
		Enum.Material.Cobblestone,
		true
	)
	makePart(
		room,
		"BellFrameHook",
		Vector3.new(0.8, 1.2, 0.8),
		CFrame.new(0, 16.6, bellZ),
		COL_BRASS,
		Enum.Material.Metal,
		false
	)

	-- Four brazier floor pads at x = +-21, z = -253 +- 21, plus corner fire baskets.
	local brazierSpots = {
		CFrame.new(-21, 0, centerZ - 21),
		CFrame.new(21, 0, centerZ - 21),
		CFrame.new(-21, 0, centerZ + 21),
		CFrame.new(21, 0, centerZ + 21),
	}
	for idx, cf in ipairs(brazierSpots) do
		makePart(
			room,
			"BrazierPad" .. tostring(idx),
			Vector3.new(3.8, 0.14, 3.8),
			cf * CFrame.new(0, 0.07, 0),
			COL_DARK,
			Enum.Material.Basalt,
			false
		)
		makePart(
			room,
			"BrazierTrim" .. tostring(idx),
			Vector3.new(4.2, 0.06, 4.2),
			cf * CFrame.new(0, 0.03, 0),
			COL_BRASS,
			Enum.Material.Metal,
			false
		)
	end

	local cornerFirePositions = {
		Vector3.new(-26, 0, centerZ - 26),
		Vector3.new(26, 0, centerZ - 26),
		Vector3.new(-26, 0, centerZ + 26),
		Vector3.new(26, 0, centerZ + 26),
	}
	for idx, pos in ipairs(cornerFirePositions) do
		placeMesh(helpers, room, "SanctumFireBasket" .. tostring(idx), CFrame.new(pos), 1, true)
		helpers.flame(room, "SanctumFlame" .. tostring(idx), CFrame.new(pos + Vector3.new(0, 4.7, 0)), 32, 1.5)
	end

	return brazierSpots
end

function CatacombKits.build(pick: Pick, helpers: Helpers): (Model, Spots)
	local bonesVer = clampVersion(pick and pick.Bones)
	local forkVer = clampVersion(pick and pick.Fork)
	local choirVer = clampVersion(pick and pick.Choir)

	local root = makeModel(nil, "Catacombs")

	buildStairsRoom(root, helpers)
	local bonesFights = buildBonesRoom(root, bonesVer, helpers)
	local forkFights = buildForkRoom(root, forkVer, helpers)
	local choirFights = buildChoirRoom(root, choirVer, helpers)
	local brazierSpots = buildSanctumRoom(root, helpers)
	buildCorridors(root)

	local spots: Spots = {
		Entry = CFrame.lookAt(Vector3.new(0, 3, 6), Vector3.new(0, 3, 5)),
		Exit = CFrame.new(0, 4, 10),
		Fights = {
			Bones = bonesFights,
			Fork = forkFights,
			Choir = choirFights,
		},
		Gates = {
			Bones = CFrame.new(0, 6.5, -70.5),
			Fork = CFrame.new(0, 6.5, -130.5),
			Choir = CFrame.new(0, 6.5, -202.5),
		},
		Door = CFrame.new(0, 6.5, -213.5),
		Chest = CFrame.lookAt(Vector3.new(-35, 0, -106), Vector3.new(-34, 0, -106)),
		Boss = CFrame.lookAt(Vector3.new(0, 0, -268), Vector3.new(0, 0, -267)),
		Braziers = brazierSpots,
		Middle = Vector3.new(0, 0, -253),
		Rubble = {
			CFrame.new(-9, 0, -226),
			CFrame.new(9, 0, -238),
			CFrame.new(7, 0, -192),
			CFrame.new(-7, 0, -172),
			CFrame.new(7, 0, -155),
			CFrame.new(-11, 0, -120),
			CFrame.new(11, 0, -96),
			CFrame.new(-6, 0, -64),
			CFrame.new(6, 0, -34),
			CFrame.new(-7, 0, -8),
		},
	}

	return root, spots
end

return CatacombKits
