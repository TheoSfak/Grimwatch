-- The inside of the house, for every level: plain parts and a few ready meshes. Made by Antigravity.

local HomeKits = {}

export type Spots = {
	Door: CFrame,
	Entry: CFrame,
	Fire: CFrame,
	Table: CFrame,
	Beds: { CFrame },
	Bench: CFrame?,
	Shelf: CFrame?,
	Vault: CFrame?,
	Size: Vector3,
}

-- Shared palette and materials
local COL_TIMBER = Color3.fromRGB(92, 64, 42)
local COL_DARK_TIMBER = Color3.fromRGB(62, 44, 32)
local COL_PLASTER = Color3.fromRGB(196, 178, 146)
local COL_STONE = Color3.fromRGB(120, 114, 106)
local COL_CLOTH_RED = Color3.fromRGB(140, 48, 44)
local COL_BRASS = Color3.fromRGB(196, 150, 74)
local COL_LINEN = Color3.fromRGB(222, 202, 156)

local COL_IRON = Color3.fromRGB(58, 60, 64)
local COL_PANE = Color3.fromRGB(255, 224, 130)
local COL_GREEN_GLASS = Color3.fromRGB(72, 138, 86)
local COL_WHITE_GLASS = Color3.fromRGB(232, 232, 226)
local COL_BREAD = Color3.fromRGB(178, 126, 72)

local MAT_PLANKS = Enum.Material.WoodPlanks
local MAT_WOOD = Enum.Material.Wood
local MAT_PLASTER = Enum.Material.Plaster
local MAT_COBBLE = Enum.Material.Cobblestone
local MAT_SLATE = Enum.Material.Slate
local MAT_FABRIC = Enum.Material.Fabric
local MAT_METAL = Enum.Material.Metal
local MAT_NEON = Enum.Material.Neon

local DIR_POS_Z = Vector3.new(0, 0, 1)
local DIR_NEG_Z = Vector3.new(0, 0, -1)
local DIR_POS_X = Vector3.new(1, 0, 0)
local DIR_NEG_X = Vector3.new(-1, 0, 0)

local function faceDir(pos: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(pos, pos + dir)
end

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	isSmall: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanTouch = false
	if isSmall then
		part.CanCollide = false
		part.CastShadow = false
	else
		part.CanCollide = true
		part.CastShadow = true
	end
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Creates an upright cylinder (round axis rotated to world Y)
local function makeFlatCylinder(
	parent: Instance,
	name: string,
	height: number,
	diameter: number,
	pos: Vector3,
	color: Color3,
	material: Enum.Material,
	isSmall: boolean?
): Part
	local cf = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi * 0.5)
	local part = makePart(parent, name, Vector3.new(height, diameter, diameter), cf, color, material, isSmall)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- Creates a disc facing along Z (for shields and banner emblems)
local function makeWallDisc(
	parent: Instance,
	name: string,
	thickness: number,
	diameter: number,
	pos: Vector3,
	color: Color3,
	material: Enum.Material,
	isSmall: boolean?
): Part
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.pi * 0.5, 0)
	local part = makePart(parent, name, Vector3.new(thickness, diameter, diameter), cf, color, material, isSmall)
	part.Shape = Enum.PartType.Cylinder
	return part
end

local function placeMesh(
	helpers,
	parent: Instance,
	name: string,
	bottom: CFrame,
	scale: number | Vector3
): BasePart
	local part = helpers.mesh(parent, name, bottom, scale, true)
	part.Anchored = true
	part.CanTouch = false
	part.CanCollide = true
	return part
end

-- Builds a side wall along Z with optional window openings
local function buildWindowedSideWall(
	parent: Instance,
	xWallCenter: number,
	D: number,
	H: number,
	wallT: number,
	wallColor: Color3,
	wallMat: Enum.Material,
	windows: { { z: number, w: number, sillY: number, h: number } }
)
	local curZ = -D * 0.5
	local zEnd = D * 0.5
	local paneOffset = if xWallCenter < 0 then 0.08 else -0.08

	for i = 1, #windows do
		local win = windows[i]
		local wStart = win.z - win.w * 0.5
		local wEnd = win.z + win.w * 0.5

		if wStart > curZ then
			local segLen = wStart - curZ
			makePart(
				parent,
				"SideWall",
				Vector3.new(wallT, H, segLen),
				CFrame.new(xWallCenter, H * 0.5, curZ + segLen * 0.5),
				wallColor,
				wallMat
			)
		end

		-- Sill wall below window and header wall above window
		makePart(
			parent,
			"WallSill",
			Vector3.new(wallT, win.sillY, win.w),
			CFrame.new(xWallCenter, win.sillY * 0.5, win.z),
			wallColor,
			wallMat
		)
		local topH = H - (win.sillY + win.h)
		makePart(
			parent,
			"WallHeader",
			Vector3.new(wallT, topH, win.w),
			CFrame.new(xWallCenter, win.sillY + win.h + topH * 0.5, win.z),
			wallColor,
			wallMat
		)

		-- Window pane and timber frame
		local winMidY = win.sillY + win.h * 0.5
		makePart(
			parent,
			"Pane",
			Vector3.new(0.2, win.h, win.w),
			CFrame.new(xWallCenter, winMidY, win.z),
			COL_PANE,
			MAT_NEON
		)
		local frameT = 0.25
		local frameW = wallT + 0.16
		makePart(
			parent,
			"WindowFrame",
			Vector3.new(frameW, frameT, win.w + frameT * 2),
			CFrame.new(xWallCenter, win.sillY, win.z),
			COL_DARK_TIMBER,
			MAT_WOOD
		)
		makePart(
			parent,
			"WindowFrame",
			Vector3.new(frameW, frameT, win.w + frameT * 2),
			CFrame.new(xWallCenter, win.sillY + win.h, win.z),
			COL_DARK_TIMBER,
			MAT_WOOD
		)
		makePart(
			parent,
			"WindowFrame",
			Vector3.new(frameW, win.h, frameT),
			CFrame.new(xWallCenter, winMidY, wStart),
			COL_DARK_TIMBER,
			MAT_WOOD
		)
		makePart(
			parent,
			"WindowFrame",
			Vector3.new(frameW, win.h, frameT),
			CFrame.new(xWallCenter, winMidY, wEnd),
			COL_DARK_TIMBER,
			MAT_WOOD
		)
		-- Thin cross bars inside frame
		makePart(
			parent,
			"WindowMullion",
			Vector3.new(0.14, win.h, 0.14),
			CFrame.new(xWallCenter + paneOffset, winMidY, win.z),
			COL_DARK_TIMBER,
			MAT_WOOD,
			true
		)
		makePart(
			parent,
			"WindowMullion",
			Vector3.new(0.14, 0.14, win.w),
			CFrame.new(xWallCenter + paneOffset, winMidY, win.z),
			COL_DARK_TIMBER,
			MAT_WOOD,
			true
		)

		curZ = wEnd
	end

	if zEnd > curZ then
		local tailLen = zEnd - curZ
		makePart(
			parent,
			"SideWall",
			Vector3.new(wallT, H, tailLen),
			CFrame.new(xWallCenter, H * 0.5, curZ + tailLen * 0.5),
			wallColor,
			wallMat
		)
	end
end

-- Builds the sealed room shell: floor, ceiling, walls, door, windows, and beams
local function buildShell(
	parent: Instance,
	level: number,
	W: number,
	D: number,
	H: number,
	leftWindows: { { z: number, w: number, sillY: number, h: number } },
	rightWindows: { { z: number, w: number, sillY: number, h: number } }
)
	local wallT = 1.0
	local floorT = 1.5
	local outerW = W + wallT * 2
	local outerD = D + wallT * 2

	local floorColor = if level == 4 then COL_STONE else COL_TIMBER
	local floorMat = if level == 4 then MAT_COBBLE else MAT_PLANKS
	local wallColor = if level == 4 then COL_STONE else COL_PLASTER
	local wallMat = if level == 4 then MAT_COBBLE else MAT_PLASTER

	-- Floor top sits at y = 0; ceiling bottom sits at y = H
	makePart(parent, "Floor", Vector3.new(outerW, floorT, outerD), CFrame.new(0, -floorT * 0.5, 0), floorColor, floorMat)
	makePart(
		parent,
		"Ceiling",
		Vector3.new(outerW, floorT, outerD),
		CFrame.new(0, H + floorT * 0.5, 0),
		COL_DARK_TIMBER,
		MAT_PLANKS
	)

	-- Back wall (+Z)
	makePart(
		parent,
		"BackWall",
		Vector3.new(outerW, H, wallT),
		CFrame.new(0, H * 0.5, D * 0.5 + wallT * 0.5),
		wallColor,
		wallMat
	)

	-- Front wall (-Z) split around centered door opening
	local doorW = 4.6
	local doorH = 7.6
	local zFront = -D * 0.5 - wallT * 0.5
	local sideSpan = (outerW - doorW) * 0.5

	makePart(
		parent,
		"FrontWallLeft",
		Vector3.new(sideSpan, H, wallT),
		CFrame.new(-doorW * 0.5 - sideSpan * 0.5, H * 0.5, zFront),
		wallColor,
		wallMat
	)
	makePart(
		parent,
		"FrontWallRight",
		Vector3.new(sideSpan, H, wallT),
		CFrame.new(doorW * 0.5 + sideSpan * 0.5, H * 0.5, zFront),
		wallColor,
		wallMat
	)
	makePart(
		parent,
		"FrontWallHeader",
		Vector3.new(doorW, H - doorH, wallT),
		CFrame.new(0, doorH + (H - doorH) * 0.5, zFront),
		wallColor,
		wallMat
	)

	-- Door frame and closed DoorLeaf with planks and iron bands
	makePart(
		parent,
		"DoorJambLeft",
		Vector3.new(0.35, doorH, wallT + 0.16),
		CFrame.new(-doorW * 0.5 + 0.15, doorH * 0.5, zFront),
		COL_DARK_TIMBER,
		MAT_WOOD
	)
	makePart(
		parent,
		"DoorJambRight",
		Vector3.new(0.35, doorH, wallT + 0.16),
		CFrame.new(doorW * 0.5 - 0.15, doorH * 0.5, zFront),
		COL_DARK_TIMBER,
		MAT_WOOD
	)
	makePart(
		parent,
		"DoorLintel",
		Vector3.new(doorW + 0.4, 0.4, wallT + 0.2),
		CFrame.new(0, doorH + 0.15, zFront),
		COL_DARK_TIMBER,
		MAT_WOOD
	)

	makePart(
		parent,
		"DoorLeaf",
		Vector3.new(doorW, doorH, 0.4),
		CFrame.new(0, doorH * 0.5, zFront),
		COL_TIMBER,
		MAT_PLANKS
	)
	local innerFaceZ = zFront + 0.23
	for i = -1, 1 do
		makePart(
			parent,
			"DoorPlankSeam",
			Vector3.new(0.12, doorH - 0.3, 0.08),
			CFrame.new(i * 1.1, doorH * 0.5, innerFaceZ),
			COL_DARK_TIMBER,
			MAT_WOOD,
			true
		)
	end
	makePart(
		parent,
		"DoorIronBand",
		Vector3.new(doorW - 0.5, 0.28, 0.12),
		CFrame.new(0, 2.0, innerFaceZ + 0.02),
		COL_IRON,
		MAT_METAL,
		true
	)
	makePart(
		parent,
		"DoorIronBand",
		Vector3.new(doorW - 0.5, 0.28, 0.12),
		CFrame.new(0, 5.6, innerFaceZ + 0.02),
		COL_IRON,
		MAT_METAL,
		true
	)
	makePart(
		parent,
		"DoorHandle",
		Vector3.new(0.24, 0.5, 0.24),
		CFrame.new(1.5, 3.6, innerFaceZ + 0.1),
		COL_BRASS,
		MAT_METAL,
		true
	)

	-- Left and right walls
	buildWindowedSideWall(parent, -W * 0.5 - wallT * 0.5, D, H, wallT, wallColor, wallMat, leftWindows)
	buildWindowedSideWall(parent, W * 0.5 + wallT * 0.5, D, H, wallT, wallColor, wallMat, rightWindows)

	-- Timber corner posts for levels 1 to 3
	if level <= 3 then
		local corners = {
			Vector3.new(-W * 0.5 + 0.25, H * 0.5, -D * 0.5 + 0.25),
			Vector3.new(W * 0.5 - 0.25, H * 0.5, -D * 0.5 + 0.25),
			Vector3.new(-W * 0.5 + 0.25, H * 0.5, D * 0.5 - 0.25),
			Vector3.new(W * 0.5 - 0.25, H * 0.5, D * 0.5 - 0.25),
		}
		for i = 1, #corners do
			makePart(parent, "TimberPost", Vector3.new(0.6, H, 0.6), CFrame.new(corners[i]), COL_DARK_TIMBER, MAT_WOOD)
		end
	end

	-- Visible ceiling beams for levels 3 and 4
	if level >= 3 then
		local beamCount = 4
		for i = 1, beamCount do
			local z = -D * 0.5 + (D / (beamCount + 1)) * i
			makePart(
				parent,
				"CeilingBeam",
				Vector3.new(W, 0.85, 0.7),
				CFrame.new(0, H - 0.42, z),
				COL_DARK_TIMBER,
				MAT_WOOD
			)
		end
	end
end

-- Stone fireplace against the +Z wall
local function buildFireplace(parent: Instance, helpers, zWall: number, H: number, width: number, depth: number)
	local frontZ = zWall - depth
	local hearthD = depth + 1.2
	local cheekW = width * 0.22
	local openW = width - cheekW * 2
	local openH = 3.8

	-- Raised stone hearth
	makePart(
		parent,
		"Hearth",
		Vector3.new(width + 1.0, 0.35, hearthD),
		CFrame.new(0, 0.175, zWall - hearthD * 0.5),
		COL_STONE,
		MAT_SLATE
	)
	-- Firebox back and side cheeks
	makePart(
		parent,
		"FireboxBack",
		Vector3.new(width, openH, 0.7),
		CFrame.new(0, openH * 0.5, zWall - 0.35),
		COL_STONE,
		MAT_COBBLE
	)
	makePart(
		parent,
		"FireCheekLeft",
		Vector3.new(cheekW, openH, depth),
		CFrame.new(-width * 0.5 + cheekW * 0.5, openH * 0.5, zWall - depth * 0.5),
		COL_STONE,
		MAT_COBBLE
	)
	makePart(
		parent,
		"FireCheekRight",
		Vector3.new(cheekW, openH, depth),
		CFrame.new(width * 0.5 - cheekW * 0.5, openH * 0.5, zWall - depth * 0.5),
		COL_STONE,
		MAT_COBBLE
	)
	-- Mantle shelf and chimney breast up to ceiling
	makePart(
		parent,
		"Mantle",
		Vector3.new(width + 0.8, 0.45, depth + 0.4),
		CFrame.new(0, openH + 0.225, zWall - depth * 0.5 - 0.1),
		COL_DARK_TIMBER,
		MAT_WOOD
	)
	local breastW = openW + cheekW * 1.1
	local breastH = H - (openH + 0.45)
	makePart(
		parent,
		"ChimneyBreast",
		Vector3.new(breastW, breastH, depth * 0.8),
		CFrame.new(0, openH + 0.45 + breastH * 0.5, zWall - depth * 0.4),
		COL_STONE,
		MAT_COBBLE
	)

	-- Firewood logs and ember flame
	local fireZ = frontZ + depth * 0.52
	makePart(
		parent,
		"FireLog",
		Vector3.new(openW * 0.65, 0.45, 0.45),
		CFrame.new(0, 0.55, fireZ) * CFrame.Angles(0, 0.15, 0),
		COL_DARK_TIMBER,
		MAT_WOOD,
		true
	)
	makePart(
		parent,
		"FireLog",
		Vector3.new(openW * 0.6, 0.42, 0.42),
		CFrame.new(0.15, 0.82, fireZ + 0.1) * CFrame.Angles(0, -0.25, 0.12),
		COL_DARK_TIMBER,
		MAT_WOOD,
		true
	)
	helpers.flame(parent, "HearthFlame", CFrame.new(0, 1.25, fireZ), 20, 1.6)
end

local function buildRug(parent: Instance, name: string, center: Vector3, width: number, depth: number, mainCol: Color3, trimCol: Color3)
	makePart(parent, name, Vector3.new(width, 0.05, depth), CFrame.new(center.X, 0.025, center.Z), mainCol, MAT_FABRIC, true)
	makePart(
		parent,
		name .. "Border",
		Vector3.new(width - 0.5, 0.06, 0.35),
		CFrame.new(center.X, 0.03, center.Z - depth * 0.5 + 0.35),
		trimCol,
		MAT_FABRIC,
		true
	)
	makePart(
		parent,
		name .. "Border",
		Vector3.new(width - 0.5, 0.06, 0.35),
		CFrame.new(center.X, 0.03, center.Z + depth * 0.5 - 0.35),
		trimCol,
		MAT_FABRIC,
		true
	)
end

local function buildStool(parent: Instance, pos: Vector3)
	local seatH = 1.65
	makeFlatCylinder(parent, "StoolSeat", 0.25, 1.6, Vector3.new(pos.X, seatH, pos.Z), COL_TIMBER, MAT_WOOD)
	local legH = seatH - 0.12
	local off = 0.42
	local offsets = {
		Vector3.new(-off, legH * 0.5, -off),
		Vector3.new(off, legH * 0.5, -off),
		Vector3.new(-off, legH * 0.5, off),
		Vector3.new(off, legH * 0.5, off),
	}
	for i = 1, 4 do
		makePart(parent, "StoolLeg", Vector3.new(0.2, legH, 0.2), CFrame.new(pos + offsets[i]), COL_DARK_TIMBER, MAT_WOOD)
	end
end

local function buildTable(parent: Instance, centerX: number, centerZ: number, width: number, depth: number): number
	local height = 2.7
	local topT = 0.26
	makePart(
		parent,
		"TableTop",
		Vector3.new(width, topT, depth),
		CFrame.new(centerX, height - topT * 0.5, centerZ),
		COL_TIMBER,
		MAT_PLANKS
	)
	local legH = height - topT
	local lx = width * 0.5 - 0.35
	local lz = depth * 0.5 - 0.35
	local corners = {
		Vector3.new(centerX - lx, legH * 0.5, centerZ - lz),
		Vector3.new(centerX + lx, legH * 0.5, centerZ - lz),
		Vector3.new(centerX - lx, legH * 0.5, centerZ + lz),
		Vector3.new(centerX + lx, legH * 0.5, centerZ + lz),
	}
	for i = 1, 4 do
		makePart(parent, "TableLeg", Vector3.new(0.32, legH, 0.32), CFrame.new(corners[i]), COL_DARK_TIMBER, MAT_WOOD)
	end
	return height
end

local function addCandle(parent: Instance, helpers, pos: Vector3, addFlame: boolean)
	makeFlatCylinder(parent, "CandleHolder", 0.14, 0.5, Vector3.new(pos.X, pos.Y + 0.07, pos.Z), COL_BRASS, MAT_METAL, true)
	makeFlatCylinder(parent, "CandleWax", 0.55, 0.22, Vector3.new(pos.X, pos.Y + 0.41, pos.Z), COL_LINEN, MAT_SLATE, true)
	if addFlame then
		helpers.flame(parent, "CandleFlame", CFrame.new(pos.X, pos.Y + 0.78, pos.Z), 11, 1.0)
	end
end

local function addBreadAndMugs(parent: Instance, topY: number, mugPositions: { Vector3 }, breadPos: Vector3)
	makePart(
		parent,
		"BreadLoaf",
		Vector3.new(0.95, 0.38, 0.55),
		CFrame.new(breadPos.X, topY + 0.19, breadPos.Z) * CFrame.Angles(0, 0.25, 0),
		COL_BREAD,
		MAT_PLASTER,
		true
	)
	for i = 1, #mugPositions do
		local p = mugPositions[i]
		makeFlatCylinder(parent, "Mug", 0.5, 0.4, Vector3.new(p.X, topY + 0.25, p.Z), COL_TIMBER, MAT_WOOD, true)
	end
end

local function buildHangingLantern(parent: Instance, helpers, x: number, z: number, ceilingY: number, dropY: number)
	local rodLen = ceilingY - dropY
	makePart(
		parent,
		"LanternChain",
		Vector3.new(0.14, rodLen, 0.14),
		CFrame.new(x, dropY + rodLen * 0.5, z),
		COL_IRON,
		MAT_METAL,
		true
	)
	makeFlatCylinder(parent, "LanternCap", 0.25, 1.2, Vector3.new(x, dropY, z), COL_BRASS, MAT_METAL, true)
	makePart(
		parent,
		"LanternCage",
		Vector3.new(0.85, 0.9, 0.85),
		CFrame.new(x, dropY - 0.58, z),
		COL_IRON,
		MAT_METAL,
		true
	)
	makeFlatCylinder(parent, "LanternBase", 0.18, 1.0, Vector3.new(x, dropY - 1.12, z), COL_BRASS, MAT_METAL, true)
	helpers.flame(parent, "LanternFlame", CFrame.new(x, dropY - 0.58, z), 18, 1.3)
end

-- Wall shelves along +Z wall with ceramic pots
local function buildShelvesWithPots(parent: Instance, centerX: number, zWall: number)
	local shelfW = 4.0
	local shelfD = 1.1
	local shelfZ = zWall - shelfD * 0.5
	local heights = { 4.4, 6.2 }

	for s = 1, #heights do
		local y = heights[s]
		makePart(parent, "ShelfBoard", Vector3.new(shelfW, 0.2, shelfD), CFrame.new(centerX, y, shelfZ), COL_TIMBER, MAT_WOOD)
		makePart(
			parent,
			"ShelfBracket",
			Vector3.new(0.2, 0.55, shelfD - 0.15),
			CFrame.new(centerX - 1.4, y - 0.35, shelfZ + 0.05),
			COL_DARK_TIMBER,
			MAT_WOOD
		)
		makePart(
			parent,
			"ShelfBracket",
			Vector3.new(0.2, 0.55, shelfD - 0.15),
			CFrame.new(centerX + 1.4, y - 0.35, shelfZ + 0.05),
			COL_DARK_TIMBER,
			MAT_WOOD
		)
		makeFlatCylinder(parent, "Pot", 0.75, 0.65, Vector3.new(centerX - 1.0, y + 0.47, shelfZ), COL_CLOTH_RED, MAT_SLATE, true)
		makeFlatCylinder(parent, "Pot", 0.9, 0.55, Vector3.new(centerX + 0.85, y + 0.55, shelfZ), COL_LINEN, MAT_SLATE, true)
	end
end

-- Privacy screen placed along X between two beds
local function buildPrivacyScreen(parent: Instance, xCenter: number, zPos: number)
	local screenW = 5.4
	local screenH = 5.6
	makePart(
		parent,
		"ScreenPost",
		Vector3.new(0.24, screenH, 0.24),
		CFrame.new(xCenter - screenW * 0.5, screenH * 0.5, zPos),
		COL_DARK_TIMBER,
		MAT_WOOD
	)
	makePart(
		parent,
		"ScreenPost",
		Vector3.new(0.24, screenH, 0.24),
		CFrame.new(xCenter + screenW * 0.5, screenH * 0.5, zPos),
		COL_DARK_TIMBER,
		MAT_WOOD
	)
	makePart(
		parent,
		"ScreenRail",
		Vector3.new(screenW, 0.22, 0.22),
		CFrame.new(xCenter, screenH - 0.2, zPos),
		COL_DARK_TIMBER,
		MAT_WOOD
	)
	makePart(
		parent,
		"ScreenCurtain",
		Vector3.new(screenW - 0.3, screenH - 0.8, 0.12),
		CFrame.new(xCenter, screenH * 0.5 + 0.1, zPos),
		COL_LINEN,
		MAT_FABRIC
	)
end

-- Healer's apothecary shelf against the -Z wall (facing +Z)
local function buildHealerShelf(parent: Instance, helpers, centerX: number, zWall: number, addCandleFlame: boolean)
	local w = 4.0
	local d = 1.4
	local h = 6.2
	local cz = zWall + d * 0.5

	makePart(parent, "HealerSide", Vector3.new(0.25, h, d), CFrame.new(centerX - w * 0.5 + 0.12, h * 0.5, cz), COL_DARK_TIMBER, MAT_WOOD)
	makePart(parent, "HealerSide", Vector3.new(0.25, h, d), CFrame.new(centerX + w * 0.5 - 0.12, h * 0.5, cz), COL_DARK_TIMBER, MAT_WOOD)
	makePart(parent, "HealerBack", Vector3.new(w, h, 0.18), CFrame.new(centerX, h * 0.5, zWall + 0.09), COL_TIMBER, MAT_PLANKS)

	local shelfYs = { 1.8, 3.6, 5.4 }
	for s = 1, #shelfYs do
		makePart(parent, "HealerPlank", Vector3.new(w - 0.25, 0.22, d), CFrame.new(centerX, shelfYs[s], cz), COL_TIMBER, MAT_WOOD)
	end

	-- Small green and white medicine bottles
	local bottleOffsets = { -1.3, -0.75, -0.2, 0.4, 0.95, 1.4 }
	for i = 1, #bottleOffsets do
		local isGreen = (i % 2 == 1)
		local col = if isGreen then COL_GREEN_GLASS else COL_WHITE_GLASS
		local yBase = if i <= 3 then 1.91 else 3.71
		local bH = if isGreen then 0.65 else 0.52
		makeFlatCylinder(parent, "HealerBottle", bH, 0.34, Vector3.new(centerX + bottleOffsets[i], yBase + bH * 0.5, cz + 0.1), col, MAT_SLATE, true)
	end

	if addCandleFlame then
		addCandle(parent, helpers, Vector3.new(centerX + 1.1, 1.91, cz + 0.15), true)
	end
end

-- Crossed swords behind a round shield mounted on the +Z chimney breast
local function buildWallTrophy(parent: Instance, x: number, y: number, zSurface: number)
	local swordZ = zSurface - 0.12
	local shieldZ = zSurface - 0.32
	for _, angle in { math.rad(38), math.rad(-38) } do
		local cf = CFrame.new(x, y, swordZ) * CFrame.Angles(0, 0, angle)
		makePart(parent, "TrophyBlade", Vector3.new(0.24, 4.4, 0.08), cf, COL_IRON, MAT_METAL, true)
		makePart(parent, "TrophyGuard", Vector3.new(0.9, 0.16, 0.14), cf * CFrame.new(0, -1.25, 0), COL_BRASS, MAT_METAL, true)
	end
	makeWallDisc(parent, "TrophyShield", 0.22, 2.5, Vector3.new(x, y, shieldZ), COL_DARK_TIMBER, MAT_WOOD, true)
	makeWallDisc(parent, "TrophyShieldBoss", 0.26, 0.75, Vector3.new(x, y, shieldZ - 0.06), COL_BRASS, MAT_METAL, true)
end

local function buildPillar(parent: Instance, x: number, z: number, H: number)
	makePart(parent, "PillarBase", Vector3.new(1.8, 0.8, 1.8), CFrame.new(x, 0.4, z), COL_STONE, MAT_COBBLE)
	makeFlatCylinder(parent, "PillarShaft", H - 1.6, 1.35, Vector3.new(x, H * 0.5, z), COL_STONE, MAT_SLATE)
	makePart(parent, "PillarCap", Vector3.new(1.8, 0.8, 1.8), CFrame.new(x, H - 0.4, z), COL_STONE, MAT_COBBLE)
end

-- Red wall banner with yellow sun emblem
local function buildBanner(parent: Instance, x: number, y: number, zWallInner: number, faceDirZ: number)
	local zBanner = zWallInner + faceDirZ * 0.12
	local zSun = zBanner + faceDirZ * 0.06
	makePart(parent, "BannerRod", Vector3.new(2.8, 0.16, 0.16), CFrame.new(x, y + 2.35, zBanner), COL_BRASS, MAT_METAL, true)
	makePart(parent, "BannerCloth", Vector3.new(2.3, 4.5, 0.08), CFrame.new(x, y, zBanner), COL_CLOTH_RED, MAT_FABRIC, true)

	-- Yellow sun made of a center disc and two crossed squares
	makePart(parent, "SunRays", Vector3.new(1.05, 1.05, 0.06), CFrame.new(x, y + 0.3, zSun), COL_PANE, MAT_FABRIC, true)
	makePart(
		parent,
		"SunRays",
		Vector3.new(1.05, 1.05, 0.06),
		CFrame.new(x, y + 0.3, zSun) * CFrame.Angles(0, 0, math.rad(45)),
		COL_PANE,
		MAT_FABRIC,
		true
	)
	makeWallDisc(parent, "SunCore", 0.08, 0.82, Vector3.new(x, y + 0.3, zSun + faceDirZ * 0.02), COL_BRASS, MAT_METAL, true)
end

local function buildWheelChandelier(parent: Instance, helpers, x: number, y: number, z: number, ceilingY: number)
	local rodLen = ceilingY - y
	makePart(
		parent,
		"ChandelierChain",
		Vector3.new(0.2, rodLen, 0.2),
		CFrame.new(x, y + rodLen * 0.5, z),
		COL_IRON,
		MAT_METAL,
		true
	)
	makeFlatCylinder(parent, "ChandelierWheel", 0.32, 5.6, Vector3.new(x, y, z), COL_DARK_TIMBER, MAT_WOOD, true)
	makeFlatCylinder(parent, "ChandelierHub", 0.55, 1.0, Vector3.new(x, y, z), COL_BRASS, MAT_METAL, true)
	makePart(parent, "ChandelierSpoke", Vector3.new(5.4, 0.2, 0.24), CFrame.new(x, y, z), COL_IRON, MAT_METAL, true)
	makePart(parent, "ChandelierSpoke", Vector3.new(0.24, 0.2, 5.4), CFrame.new(x, y, z), COL_IRON, MAT_METAL, true)

	local ringR = 2.45
	local spots = {
		Vector3.new(x + ringR, y + 0.16, z),
		Vector3.new(x - ringR, y + 0.16, z),
		Vector3.new(x, y + 0.16, z + ringR),
		Vector3.new(x, y + 0.16, z - ringR),
	}
	for i = 1, 4 do
		-- Use 3 flames on the chandelier so total flames stay within 4
		addCandle(parent, helpers, spots[i], i <= 3)
	end
end

-- Strongbox corner behind an iron grille with crates and gold bars (level 4)
local function buildVault(parent: Instance, helpers, W: number, D: number)
	local xWall = W * 0.5
	local zWall = D * 0.5
	local xFence = 14.0
	local zFence = 8.0
	local grilleH = 7.2

	-- Top and bottom horizontal iron rails
	makePart(parent, "GrilleRail", Vector3.new(xWall - xFence, 0.25, 0.25), CFrame.new((xWall + xFence) * 0.5, 0.2, zFence), COL_IRON, MAT_METAL)
	makePart(parent, "GrilleRail", Vector3.new(xWall - xFence, 0.25, 0.25), CFrame.new((xWall + xFence) * 0.5, grilleH, zFence), COL_IRON, MAT_METAL)
	makePart(parent, "GrilleRail", Vector3.new(0.25, 0.25, zWall - zFence), CFrame.new(xFence, grilleH, (zWall + zFence) * 0.5), COL_IRON, MAT_METAL)
	makePart(parent, "GrilleRail", Vector3.new(0.25, 0.25, zWall - zFence - 2.6), CFrame.new(xFence, 0.2, zFence + (zWall - zFence - 2.6) * 0.5), COL_IRON, MAT_METAL)

	-- Vertical iron bars along Z fence and X fence (leaving an arched gate opening on X)
	for i = 0, 6 do
		makePart(parent, "GrilleBar", Vector3.new(0.18, grilleH, 0.18), CFrame.new(xFence + i * 1.1, grilleH * 0.5, zFence), COL_IRON, MAT_METAL)
	end
	for i = 1, 4 do
		makePart(parent, "GrilleBar", Vector3.new(0.18, grilleH, 0.18), CFrame.new(xFence, grilleH * 0.5, zFence + i * 1.1), COL_IRON, MAT_METAL)
	end

	-- Strongbox chest
	local sbX = 18.6
	local sbZ = 13.0
	makePart(parent, "StrongboxBody", Vector3.new(3.2, 2.0, 2.2), CFrame.new(sbX, 1.0, sbZ), COL_DARK_TIMBER, MAT_WOOD)
	makePart(parent, "StrongboxLid", Vector3.new(3.3, 0.5, 2.3), CFrame.new(sbX, 2.25, sbZ), COL_TIMBER, MAT_WOOD)
	makePart(parent, "StrongboxBand", Vector3.new(0.25, 2.55, 2.36), CFrame.new(sbX - 1.0, 1.28, sbZ), COL_BRASS, MAT_METAL)
	makePart(parent, "StrongboxBand", Vector3.new(0.25, 2.55, 2.36), CFrame.new(sbX + 1.0, 1.28, sbZ), COL_BRASS, MAT_METAL)
	makePart(parent, "StrongboxLock", Vector3.new(0.45, 0.55, 0.15), CFrame.new(sbX, 1.8, sbZ - 1.15), COL_BRASS, MAT_METAL, true)

	-- Crates and stacked gold bars resting on the first crate
	local crate1 = placeMesh(helpers, parent, "Crate", faceDir(Vector3.new(16.2, 0, 10.2), DIR_NEG_X), 1)
	placeMesh(helpers, parent, "Crate", faceDir(Vector3.new(19.2, 0, 9.8), DIR_NEG_Z), 0.9)

	local topY = crate1.Position.Y + crate1.Size.Y * 0.5
	local cx = crate1.Position.X
	local cz = crate1.Position.Z
	local barSize = Vector3.new(0.95, 0.34, 0.48)
	local barPositions = {
		Vector3.new(cx - 0.52, topY + 0.17, cz - 0.28),
		Vector3.new(cx + 0.52, topY + 0.17, cz - 0.28),
		Vector3.new(cx - 0.52, topY + 0.17, cz + 0.28),
		Vector3.new(cx + 0.52, topY + 0.17, cz + 0.28),
		Vector3.new(cx, topY + 0.51, cz - 0.22),
		Vector3.new(cx, topY + 0.51, cz + 0.26),
	}
	for i = 1, #barPositions do
		makePart(parent, "GoldBar", barSize, CFrame.new(barPositions[i]), COL_BRASS, MAT_METAL, true)
	end
end

-- Returns a Model (not parented) and a table of spots, all relative to the middle of the floor, whose top is at y = 0.
-- The door is in the middle of the front wall, which is at -Z. Everything faces into the room.
function HomeKits.build(level: number, helpers): (Model, Spots)
	local lvl = math.clamp(math.floor(level or 1), 1, 4)
	local model = Instance.new("Model")
	model.Name = "HomeLevel" .. tostring(lvl)

	local specs = {
		{ W = 24, D = 18, H = 13 },
		{ W = 30, D = 22, H = 14 },
		{ W = 36, D = 26, H = 16 },
		{ W = 42, D = 30, H = 18 },
	}
	local spec = specs[lvl]
	local W, D, H = spec.W, spec.D, spec.H

	local doorSpot = faceDir(Vector3.new(0, 4, -D * 0.5), DIR_POS_Z)
	local entrySpot = faceDir(Vector3.new(0, 3, -D * 0.5 + 5), DIR_POS_Z)
	local beds: { CFrame } = {}
	local fireSpot: CFrame
	local tableSpot: CFrame
	local benchSpot: CFrame? = nil
	local shelfSpot: CFrame? = nil
	local vaultSpot: CFrame? = nil

	if lvl == 1 then
		buildShell(model, lvl, W, D, H, { { z = -1.0, w = 4.0, sillY = 4.5, h = 3.5 } }, {})
		buildFireplace(model, helpers, D * 0.5, H, 5.0, 2.4)
		fireSpot = faceDir(Vector3.new(0, 3, 4.5), DIR_POS_Z)

		buildRug(model, "WovenRug", Vector3.new(0, 0, 4.2), 6.0, 4.0, COL_CLOTH_RED, COL_LINEN)

		placeMesh(helpers, model, "Bed", faceDir(Vector3.new(-8.5, 0, 5.6), DIR_NEG_Z), 1)
		table.insert(beds, faceDir(Vector3.new(-8.5, 3, 5.6), DIR_NEG_Z))

		local tableTopY = buildTable(model, 7.5, 2.5, 4.5, 3.2)
		tableSpot = faceDir(Vector3.new(7.5, tableTopY, 2.5), DIR_NEG_X)
		buildStool(model, Vector3.new(7.5, 0, -0.3))
		buildStool(model, Vector3.new(7.5, 0, 5.3))
		addCandle(model, helpers, Vector3.new(8.2, tableTopY, 2.5), true)
		addBreadAndMugs(model, tableTopY, { Vector3.new(6.8, 0, 1.8), Vector3.new(7.2, 0, 3.2) }, Vector3.new(6.4, 0, 2.6))

		placeMesh(helpers, model, "Barrel", faceDir(Vector3.new(10.0, 0, -7.0), DIR_NEG_Z), 1)
	elseif lvl == 2 then
		buildShell(
			model,
			lvl,
			W,
			D,
			H,
			{ { z = -3.5, w = 4.2, sillY = 4.5, h = 3.8 } },
			{ { z = -3.5, w = 4.2, sillY = 4.5, h = 3.8 } }
		)
		buildFireplace(model, helpers, D * 0.5, H, 7.0, 2.8)
		fireSpot = faceDir(Vector3.new(0, 3, 6.0), DIR_POS_Z)

		buildRug(model, "HearthRug", Vector3.new(0, 0, 5.7), 6.0, 3.8, COL_CLOTH_RED, COL_LINEN)
		buildRug(model, "TableRug", Vector3.new(6.2, 0, 2.8), 5.4, 4.4, COL_LINEN, COL_CLOTH_RED)

		placeMesh(helpers, model, "Bed", faceDir(Vector3.new(-11.6, 0, 7.0), DIR_POS_X), 1)
		table.insert(beds, faceDir(Vector3.new(-11.6, 3, 7.0), DIR_POS_X))
		placeMesh(helpers, model, "Bed", faceDir(Vector3.new(-11.6, 0, 1.5), DIR_POS_X), 1)
		table.insert(beds, faceDir(Vector3.new(-11.6, 3, 1.5), DIR_POS_X))

		local benchMesh = placeMesh(helpers, model, "Workbench", faceDir(Vector3.new(13.4, 0, 4.5), DIR_NEG_X), 1)
		benchSpot = faceDir(Vector3.new(13.4, 3, 4.5), DIR_NEG_X)
		local benchTopY = benchMesh.Position.Y + benchMesh.Size.Y * 0.5
		makeFlatCylinder(model, "BenchMug", 0.5, 0.4, Vector3.new(benchMesh.Position.X, benchTopY + 0.25, benchMesh.Position.Z - 1.2), COL_TIMBER, MAT_WOOD, true)

		placeMesh(helpers, model, "Cupboard", faceDir(Vector3.new(7.0, 0, 10.0), DIR_NEG_Z), 1)
		buildShelvesWithPots(model, 12.2, D * 0.5)

		local tableTopY = buildTable(model, 6.2, 2.8, 5.0, 3.4)
		tableSpot = faceDir(Vector3.new(6.2, tableTopY, 2.8), DIR_NEG_X)
		buildStool(model, Vector3.new(6.2, 0, 0.1))
		buildStool(model, Vector3.new(6.2, 0, 5.5))
		addCandle(model, helpers, Vector3.new(6.8, tableTopY, 2.8), true)
		addBreadAndMugs(model, tableTopY, { Vector3.new(5.5, 0, 2.2), Vector3.new(5.8, 0, 3.4) }, Vector3.new(5.2, 0, 2.8))

		buildHangingLantern(model, helpers, 0, 1.0, H, 10.2)
		placeMesh(helpers, model, "Barrel", faceDir(Vector3.new(-13.0, 0, -9.0), DIR_POS_Z), 1)
		placeMesh(helpers, model, "Crate", faceDir(Vector3.new(13.0, 0, -9.0), DIR_NEG_Z), 1)
	elseif lvl == 3 then
		buildShell(
			model,
			lvl,
			W,
			D,
			H,
			{ { z = -7.5, w = 4.4, sillY = 4.5, h = 4.0 } },
			{ { z = -5.0, w = 4.4, sillY = 4.5, h = 4.0 } }
		)
		buildFireplace(model, helpers, D * 0.5, H, 8.0, 3.2)
		fireSpot = faceDir(Vector3.new(0, 3, 7.5), DIR_POS_Z)
		buildWallTrophy(model, 0, 8.8, D * 0.5 - 2.56)

		buildRug(model, "HearthRug", Vector3.new(0, 0, 7.6), 8.0, 3.8, COL_CLOTH_RED, COL_BRASS)
		buildRug(model, "TableRug", Vector3.new(6.5, 0, 2.0), 7.5, 7.0, COL_LINEN, COL_CLOTH_RED)

		local bedZs = { 9.0, 3.0, -3.0 }
		for i = 1, 3 do
			placeMesh(helpers, model, "Bed", faceDir(Vector3.new(-14.6, 0, bedZs[i]), DIR_POS_X), 1)
			table.insert(beds, faceDir(Vector3.new(-14.6, 3, bedZs[i]), DIR_POS_X))
		end
		buildPrivacyScreen(model, -14.8, 6.0)
		buildPrivacyScreen(model, -14.8, 0.0)

		buildHealerShelf(model, helpers, -15.5, -D * 0.5, true)
		shelfSpot = faceDir(Vector3.new(-15.5, 3, -D * 0.5 + 1.0), DIR_POS_Z)

		placeMesh(helpers, model, "Workbench", faceDir(Vector3.new(16.4, 0, 3.5), DIR_NEG_X), 1)
		benchSpot = faceDir(Vector3.new(16.4, 3, 3.5), DIR_NEG_X)
		placeMesh(helpers, model, "Cupboard", faceDir(Vector3.new(10.5, 0, 12.0), DIR_NEG_Z), 1)

		local tableTopY = buildTable(model, 6.5, 2.0, 6.5, 3.6)
		tableSpot = faceDir(Vector3.new(6.5, tableTopY, 2.0), DIR_NEG_X)
		buildStool(model, Vector3.new(4.8, 0, -0.8))
		buildStool(model, Vector3.new(8.2, 0, -0.8))
		buildStool(model, Vector3.new(4.8, 0, 4.8))
		buildStool(model, Vector3.new(8.2, 0, 4.8))
		addCandle(model, helpers, Vector3.new(6.5, tableTopY, 2.0), true)
		addBreadAndMugs(
			model,
			tableTopY,
			{ Vector3.new(4.8, 0, 1.2), Vector3.new(8.0, 0, 1.2), Vector3.new(4.8, 0, 2.8), Vector3.new(8.0, 0, 2.8) },
			Vector3.new(5.6, 0, 2.0)
		)

		buildHangingLantern(model, helpers, 0, 1.0, H, 11.6)
		placeMesh(helpers, model, "Barrel", faceDir(Vector3.new(16.0, 0, -10.5), DIR_NEG_Z), 1)
		placeMesh(helpers, model, "Crate", faceDir(Vector3.new(13.0, 0, -11.2), DIR_NEG_Z), 1)
	else
		buildShell(
			model,
			lvl,
			W,
			D,
			H,
			{ { z = -7.5, w = 4.6, sillY = 5.0, h = 4.4 } },
			{ { z = -7.5, w = 4.6, sillY = 5.0, h = 4.4 } }
		)
		buildFireplace(model, helpers, D * 0.5, H, 9.0, 3.4)
		fireSpot = faceDir(Vector3.new(0, 3, 9.5), DIR_POS_Z)

		-- Long red carpet down the hall
		buildRug(model, "LongCarpet", Vector3.new(0, 0, 3.4), 5.6, 14.4, COL_CLOTH_RED, COL_BRASS)

		-- Four symmetric stone pillars
		buildPillar(model, -8.2, -7.0, H)
		buildPillar(model, 8.2, -7.0, H)
		buildPillar(model, -8.2, 7.5, H)
		buildPillar(model, 8.2, 7.5, H)

		-- 5 beds along the left wall
		local bedZs = { -10.5, -5.25, 0.0, 5.25, 10.5 }
		for i = 1, 5 do
			placeMesh(helpers, model, "Bed", faceDir(Vector3.new(-17.6, 0, bedZs[i]), DIR_POS_X), 1)
			table.insert(beds, faceDir(Vector3.new(-17.6, 3, bedZs[i]), DIR_POS_X))
		end

		-- Long feast table with 6 stools and plates
		local tableTopY = buildTable(model, 0, 1.5, 4.4, 10.0)
		tableSpot = faceDir(Vector3.new(0, tableTopY, 1.5), DIR_NEG_Z)
		local stoolZs = { -1.5, 1.5, 4.5 }
		for i = 1, 3 do
			local sz = stoolZs[i]
			buildStool(model, Vector3.new(-3.2, 0, sz))
			buildStool(model, Vector3.new(3.2, 0, sz))
			makeFlatCylinder(model, "Plate", 0.1, 1.1, Vector3.new(-1.35, tableTopY + 0.05, sz), COL_LINEN, MAT_SLATE, true)
			makeFlatCylinder(model, "Plate", 0.1, 1.1, Vector3.new(1.35, tableTopY + 0.05, sz), COL_LINEN, MAT_SLATE, true)
			makeFlatCylinder(model, "Mug", 0.48, 0.38, Vector3.new(-0.9, tableTopY + 0.24, sz + 0.55), COL_BRASS, MAT_METAL, true)
			makeFlatCylinder(model, "Mug", 0.48, 0.38, Vector3.new(0.9, tableTopY + 0.24, sz - 0.55), COL_BRASS, MAT_METAL, true)
		end
		addBreadAndMugs(model, tableTopY, {}, Vector3.new(0, 0, 0.2))
		addBreadAndMugs(model, tableTopY, {}, Vector3.new(0, 0, 3.2))

		-- Wheel chandelier over the feast table
		buildWheelChandelier(model, helpers, 0, 13.5, 1.5, H)

		-- Red banners with yellow sun on front and back walls
		buildBanner(model, -7.2, 10.0, D * 0.5, -1)
		buildBanner(model, 7.2, 10.0, D * 0.5, -1)
		buildBanner(model, -7.2, 10.0, -D * 0.5, 1)
		buildBanner(model, 7.2, 10.0, -D * 0.5, 1)

		-- Strongbox corner behind iron grille
		buildVault(model, helpers, W, D)
		vaultSpot = faceDir(Vector3.new(17.5, 3, 11.5), DIR_NEG_X)

		-- Workbench, cupboard, and healer's shelf
		placeMesh(helpers, model, "Workbench", faceDir(Vector3.new(19.4, 0, 1.0), DIR_NEG_X), 1)
		benchSpot = faceDir(Vector3.new(19.4, 3, 1.0), DIR_NEG_X)
		placeMesh(helpers, model, "Cupboard", faceDir(Vector3.new(19.9, 0, -5.8), DIR_NEG_X), 1)

		buildHealerShelf(model, helpers, 15.5, -D * 0.5, false)
		shelfSpot = faceDir(Vector3.new(15.5, 3, -D * 0.5 + 1.0), DIR_POS_Z)
		placeMesh(helpers, model, "Barrel", faceDir(Vector3.new(11.5, 0, -13.4), DIR_POS_Z), 1)
	end

	local spots: Spots = {
		Door = doorSpot,
		Entry = entrySpot,
		Fire = fireSpot,
		Table = tableSpot,
		Beds = beds,
		Bench = benchSpot,
		Shelf = shelfSpot,
		Vault = vaultSpot,
		Size = Vector3.new(W, H, D),
	}

	return model, spots
end

return HomeKits
