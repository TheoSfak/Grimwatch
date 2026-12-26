--!strict
export type ContainerInfo = { Kind: string, CFrame: CFrame }
export type Info = {
	Doorway: CFrame,
	DoorWidth: number,
	Containers: { ContainerInfo },
	Hidden: CFrame?,
	Trap: CFrame,
	Lights: { CFrame },
	Den: CFrame,
}

local HouseKits = {}
HouseKits.Kinds = { "Cottage", "Stable", "Smithy", "Tollhouse", "Chapel", "Barn" }
HouseKits.Footprint = {
	Cottage = Vector2.new(20, 17),
	Stable = Vector2.new(25, 16),
	Smithy = Vector2.new(22, 18),
	Tollhouse = Vector2.new(17, 17),
	Chapel = Vector2.new(18, 22),
	Barn = Vector2.new(22, 20),
}

local COL = {
	timber = Color3.fromRGB(92, 64, 42),
	dark = Color3.fromRGB(62, 44, 32),
	plaster = Color3.fromRGB(196, 178, 146),
	plasterAlt = Color3.fromRGB(182, 164, 132),
	thatch = Color3.fromRGB(168, 136, 76),
	slate = Color3.fromRGB(74, 82, 98),
	stone = Color3.fromRGB(120, 114, 106),
	stoneAlt = Color3.fromRGB(108, 102, 94),
	moss = Color3.fromRGB(92, 120, 60),
	cloth = Color3.fromRGB(140, 48, 44),
}

local MAT = {
	planks = Enum.Material.WoodPlanks,
	wood = Enum.Material.Wood,
	stone = Enum.Material.Cobblestone,
	slate = Enum.Material.Slate,
	plaster = Enum.Material.Plaster,
	fabric = Enum.Material.Fabric,
	grass = Enum.Material.Grass,
}

local function cfLook(pos: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(pos, pos + dir)
end

local function makePart(
	parent: Model,
	className: string,
	size: Vector3,
	cf: CFrame,
	mat: Enum.Material,
	col: Color3,
	collide: boolean?,
	shadow: boolean?,
	name: string?
): BasePart
	local p = Instance.new(className) :: BasePart
	p.Size = size
	p.CFrame = cf
	p.Material = mat
	p.Color = col
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	p.CanCollide = if collide == nil then true else collide
	p.CastShadow = if shadow == nil then true else shadow
	if name then
		p.Name = name
	end
	p.Parent = parent
	return p
end

local function block(m: Model, sz: Vector3, cf: CFrame, mat: Enum.Material, col: Color3, colli: boolean?, shad: boolean?, name: string?): BasePart
	return makePart(m, "Part", sz, cf, mat, col, colli, shad, name)
end

local function wedge(m: Model, sz: Vector3, pos: Vector3, lookDir: Vector3, mat: Enum.Material, col: Color3, colli: boolean?, shad: boolean?, name: string?): BasePart
	return makePart(m, "WedgePart", sz, cfLook(pos, lookDir), mat, col, colli, shad, name)
end

local function buildBase(m: Model, wallW: number, wallD: number, floorMat: Enum.Material, floorCol: Color3): CFrame
	local fw, fd = wallW + 1.2, wallD + 1.2
	block(m, Vector3.new(fw, 1, fd), CFrame.new(0, -0.5, 0), floorMat, floorCol)
	block(m, Vector3.new(wallW + 1.4, 6, wallD + 1.4), CFrame.new(0, -4, 0), MAT.stone, COL.stone)
	wedge(m, Vector3.new(7, 2.4, 6), Vector3.new(0, -1.2, -fd * 0.5 - 3), Vector3.new(0, 0, -1), MAT.stone, COL.stone)
	return CFrame.new(0, 0, -wallD * 0.5)
end

local function buildFrontDoorWall(m: Model, W: number, D: number, wallH: number, t: number, doorW: number, doorH: number, mat: Enum.Material, col: Color3)
	local sideW = (W - doorW) * 0.5
	local zf = -D * 0.5 + t * 0.5
	block(m, Vector3.new(sideW, wallH, t), CFrame.new(-(doorW + sideW) * 0.5, wallH * 0.5, zf), mat, col)
	block(m, Vector3.new(sideW, wallH, t), CFrame.new((doorW + sideW) * 0.5, wallH * 0.5, zf), mat, col)
	block(m, Vector3.new(doorW, wallH - doorH, t), CFrame.new(0, doorH + (wallH - doorH) * 0.5, zf), mat, col)
end

local function buildShell(m: Model, W: number, D: number, wallH: number, t: number, doorW: number, doorH: number, mat: Enum.Material, col: Color3)
	buildFrontDoorWall(m, W, D, wallH, t, doorW, doorH, mat, col)
	block(m, Vector3.new(W, wallH, t), CFrame.new(0, wallH * 0.5, D * 0.5 - t * 0.5), mat, col)
	block(m, Vector3.new(t, wallH, D - t * 2), CFrame.new(-W * 0.5 + t * 0.5, wallH * 0.5, 0), mat, col)
	block(m, Vector3.new(t, wallH, D - t * 2), CFrame.new(W * 0.5 - t * 0.5, wallH * 0.5, 0), mat, col)
end

local function addGableRoof(
	m: Model,
	rng: Random,
	W: number,
	D: number,
	wallH: number,
	peakH: number,
	t: number,
	roofMat: Enum.Material,
	roofCol: Color3,
	gableMat: Enum.Material,
	gableCol: Color3,
	alongX: boolean?
)
	local over, rt = 1.5, 0.6
	local span = if alongX then D else W
	local length = if alongX then W else D
	local halfS = span * 0.5
	local alpha = math.atan2(peakH, halfS)
	local slopeLen = math.sqrt(halfS * halfS + peakH * peakH) + over / math.cos(alpha)
	local lenLong = length + over * 2
	local holeSide = if rng:NextInteger(1, 2) == 1 then 1 else -1

	local function slopeCF(side: number, dSlope: number, dNorm: number, dLong: number): CFrame
		if alongX then
			return CFrame.new(0, wallH + peakH, 0)
				* CFrame.Angles(side * alpha, 0, 0)
				* CFrame.new(dLong, dNorm, side * dSlope)
		end
		return CFrame.new(0, wallH + peakH, 0)
			* CFrame.Angles(0, 0, -side * alpha)
			* CFrame.new(side * dSlope, dNorm, dLong)
	end

	local function slabSize(spanL: number, longL: number): Vector3
		return if alongX then Vector3.new(longL, rt, spanL) else Vector3.new(spanL, rt, longL)
	end

	for _, side in { -1, 1 } do
		if side ~= holeSide then
			block(m, slabSize(slopeLen, lenLong), slopeCF(side, slopeLen * 0.5, rt * 0.5, 0), roofMat, roofCol, true, true, "Roof")
			for _ = 1, rng:NextInteger(2, 3) do
				local mSpan = rng:NextNumber(2.0, 3.4)
				local mLong = rng:NextNumber(2.2, 3.8)
				local mcf = slopeCF(side, rng:NextNumber(slopeLen * 0.22, slopeLen * 0.78), rt + 0.06, rng:NextNumber(-length * 0.32, length * 0.32))
				block(m, if alongX then Vector3.new(mLong, 0.14, mSpan) else Vector3.new(mSpan, 0.14, mLong), mcf, MAT.grass, COL.moss, false, false)
			end
		else
			local hz = rng:NextNumber(-length * 0.16, length * 0.16)
			local hw = 3.4
			local zMin, zMax = -lenLong * 0.5, lenLong * 0.5
			local z1, z2 = hz - hw * 0.5, hz + hw * 0.5
			block(m, slabSize(slopeLen, z1 - zMin), slopeCF(side, slopeLen * 0.5, rt * 0.5, (zMin + z1) * 0.5), roofMat, roofCol, true, true, "Roof")
			block(m, slabSize(slopeLen, zMax - z2), slopeCF(side, slopeLen * 0.5, rt * 0.5, (z2 + zMax) * 0.5), roofMat, roofCol, true, true, "Roof")
			local lowLen = slopeLen * 0.45
			block(m, slabSize(lowLen, hw), slopeCF(side, slopeLen - lowLen * 0.5, rt * 0.5, hz), roofMat, roofCol, true, true, "Roof")
		end
	end

	local ridgeSz = if alongX then Vector3.new(lenLong + 0.3, 0.65, 0.65) else Vector3.new(0.65, 0.65, lenLong + 0.3)
	block(m, ridgeSz, CFrame.new(0, wallH + peakH + rt * 0.45, 0), MAT.wood, COL.dark)

	for _, sEnd in { -1, 1 } do
		local endPos = sEnd * (length * 0.5 - t * 0.5)
		for _, sHalf in { -1, 1 } do
			if alongX then
				wedge(m, Vector3.new(t, peakH, halfS), Vector3.new(endPos, wallH + peakH * 0.5, sHalf * halfS * 0.5), Vector3.new(0, 0, sHalf), gableMat, gableCol)
			else
				wedge(m, Vector3.new(t, peakH, halfS), Vector3.new(sHalf * halfS * 0.5, wallH + peakH * 0.5, endPos), Vector3.new(sHalf, 0, 0), gableMat, gableCol)
			end
		end
	end
end

local function addWeathering(m: Model, rng: Random, W: number, D: number, wallH: number, sideLeanX: number)
	local count = rng:NextInteger(2, 4)
	for i = 1, 4 do
		if i <= count and rng:NextNumber() < 0.72 then
			local side = if i % 2 == 0 then 1 else -1
			local z = rng:NextNumber(-D * 0.35, D * 0.35)
			local y = rng:NextNumber(3.5, wallH - 2)
			local tilt = math.rad(rng:NextNumber(-18, 18))
			block(m, Vector3.new(0.22, 0.85, 3.6), CFrame.new(side * (W * 0.5 + 0.12), y, z) * CFrame.Angles(tilt, 0, 0), MAT.planks, COL.timber, false, false)
		end
	end
	local leanTilt = math.rad(rng:NextNumber(5, 10)) * (if sideLeanX > 0 then 1 else -1)
	local beamZ = rng:NextNumber(-D * 0.25, D * 0.25)
	block(m, Vector3.new(0.65, wallH * 0.9, 0.65), CFrame.new(sideLeanX, wallH * 0.42, beamZ) * CFrame.Angles(0, 0, leanTilt), MAT.wood, COL.dark)
end

local function jitter(rng: Random): CFrame
	return CFrame.Angles(
		math.rad(rng:NextNumber(-3, 3)),
		math.rad(rng:NextNumber(-2, 2)),
		math.rad(rng:NextNumber(-3, 3))
	)
end

local function buildCottage(m: Model, rng: Random): Info
	local W, D, H, t = 18.6, 15.6, 12, 0.9
	local doorCF = buildBase(m, W, D, MAT.planks, COL.timber)
	buildShell(m, W, D, H, t, 7.6, 10, MAT.plaster, COL.plaster)
	addGableRoof(m, rng, W, D, H, 6.5, t, MAT.fabric, COL.thatch, MAT.plaster, COL.plaster)

	-- Timber framing
	for _, sx in { -1, 1 } do
		block(m, Vector3.new(0.45, H, 0.45), CFrame.new(sx * (W * 0.5 - 0.1), H * 0.5, -D * 0.5 + 0.1), MAT.wood, COL.dark, false, false)
		block(m, Vector3.new(0.45, H, 0.45), CFrame.new(sx * (W * 0.5 - 0.1), H * 0.5, D * 0.5 - 0.1), MAT.wood, COL.dark, false, false)
		block(m, Vector3.new(0.24, 0.45, D), CFrame.new(sx * (W * 0.5 + 0.05), H - 0.3, 0), MAT.wood, COL.dark, false, false)
		block(m, Vector3.new(0.24, H, 0.45), CFrame.new(sx * (W * 0.5 + 0.05), H * 0.5, 0), MAT.wood, COL.dark, false, false)
	end
	block(m, Vector3.new(W, 0.45, 0.24), CFrame.new(0, 10.2, -D * 0.5 - 0.05), MAT.wood, COL.dark, false, false)
	block(m, Vector3.new(W, 0.45, 0.24), CFrame.new(0, 6.5, D * 0.5 + 0.05), MAT.wood, COL.dark, false, false)

	-- Chimney & hearth
	block(m, Vector3.new(2.4, 24.5, 3.0), CFrame.new(-W * 0.5 - 0.7, 8.2, 0.5) * CFrame.Angles(0, 0, math.rad(1.5)), MAT.stone, COL.stone)
	block(m, Vector3.new(2.2, 3.0, 3.6), CFrame.new(-7.6, 1.5, 0.5), MAT.stone, COL.stone)

	-- Table, bed, shelf
	block(m, Vector3.new(4.0, 0.35, 2.8), CFrame.new(2.5, 2.62, 1.2), MAT.planks, COL.timber)
	block(m, Vector3.new(3.4, 2.45, 2.2), CFrame.new(2.5, 1.22, 1.2), MAT.wood, COL.dark)
	block(m, Vector3.new(3.6, 1.4, 5.4), CFrame.new(6.6, 0.7, -0.5), MAT.wood, COL.dark)
	block(m, Vector3.new(3.3, 0.6, 4.4), CFrame.new(6.6, 1.7, 0.0), MAT.fabric, COL.cloth)
	block(m, Vector3.new(1.0, 0.3, 3.6), CFrame.new(-8.2, 4.2, -3.5), MAT.planks, COL.timber)

	-- Hidden alcove in back-right corner
	block(m, Vector3.new(4.4, H, 0.7), CFrame.new(6.6, H * 0.5, 3.5), MAT.plaster, COL.plaster)
	block(m, Vector3.new(0.7, H, 3.8), CFrame.new(4.4, H * 0.5, 5.4), MAT.plaster, COL.plasterAlt, true, true, "FalseWall")

	addWeathering(m, rng, W, D, H, W * 0.5 + 1.2)

	return {
		Doorway = doorCF,
		DoorWidth = 7.6,
		Containers = {
			{ Kind = "Chest", CFrame = cfLook(Vector3.new(-6.8, 0, 5.3), Vector3.new(1, 0, 0)) },
			{ Kind = "Cupboard", CFrame = cfLook(Vector3.new(0, 0, 5.5), Vector3.new(0, 0, -1)) },
			{ Kind = "Barrel", CFrame = cfLook(Vector3.new(-6.8, 0, -5.0), Vector3.new(1, 0, 0)) },
			{ Kind = "Crate", CFrame = cfLook(Vector3.new(6.8, 0, -5.4), Vector3.new(-1, 0, 0)) },
		},
		Hidden = cfLook(Vector3.new(6.8, 0, 5.5), Vector3.new(-1, 0, 0)),
		Trap = CFrame.new(-2.5, 0, -0.5),
		Lights = { CFrame.new(2.5, 2.8, 1.2), CFrame.new(-7.6, 3.0, 0.5) },
		Den = CFrame.new(-2.5, 0, -4.2),
	}
end

local function buildStable(m: Model, rng: Random): Info
	local W, D, H, t = 23.6, 14.6, 12, 0.85
	local doorCF = buildBase(m, W, D, MAT.planks, COL.dark)
	block(m, Vector3.new(W, H, t), CFrame.new(0, H * 0.5, D * 0.5 - t * 0.5), MAT.planks, COL.timber)
	block(m, Vector3.new(t, H, D - t), CFrame.new(-W * 0.5 + t * 0.5, H * 0.5, t * 0.5), MAT.planks, COL.timber)
	block(m, Vector3.new(t, H, D - t), CFrame.new(W * 0.5 - t * 0.5, H * 0.5, t * 0.5), MAT.planks, COL.timber)
	block(m, Vector3.new(W, 1.4, 0.9), CFrame.new(0, H - 0.7, -D * 0.5 + 0.45), MAT.wood, COL.dark)

	for _, px in { -11.3, -4.2, 4.2, 11.3 } do
		block(m, Vector3.new(0.85, H, 0.85), CFrame.new(px, H * 0.5, -D * 0.5 + 0.45) * jitter(rng), MAT.wood, COL.dark)
	end
	for _, sx in { -7.75, 7.75 } do
		block(m, Vector3.new(6.4, 0.5, 0.35), CFrame.new(sx, 3.2, -D * 0.5 + 0.45) * jitter(rng), MAT.planks, COL.timber)
	end

	-- 3 stalls divided by 3.5-high fences + troughs
	for _, dx in { -4.0, 4.0 } do
		block(m, Vector3.new(0.45, 3.5, 0.45), CFrame.new(dx, 1.75, 1.5) * jitter(rng), MAT.wood, COL.dark)
		block(m, Vector3.new(0.35, 0.45, 5.2), CFrame.new(dx, 1.4, 4.1) * jitter(rng), MAT.planks, COL.timber)
		block(m, Vector3.new(0.35, 0.45, 5.2), CFrame.new(dx, 3.1, 4.1) * jitter(rng), MAT.planks, COL.timber)
	end
	for _, tx in { -7.6, 0 } do
		block(m, Vector3.new(3.8, 1.3, 1.1), CFrame.new(tx, 0.65, 6.2), MAT.planks, COL.dark)
	end
	block(m, Vector3.new(1.5, 0.35, 2.4), CFrame.new(-10.5, 2.22, -0.5), MAT.planks, COL.timber)
	block(m, Vector3.new(1.2, 2.05, 2.0), CFrame.new(-10.5, 1.02, -0.5), MAT.wood, COL.dark)

	addGableRoof(m, rng, W, D, H, 5.5, t, MAT.planks, COL.timber, MAT.planks, COL.timber, true)
	addWeathering(m, rng, W, D, H, -W * 0.5 - 1.2)

	return {
		Doorway = doorCF,
		DoorWidth = 8.4,
		Containers = {
			{ Kind = "Chest", CFrame = cfLook(Vector3.new(9.2, 0, 4.8), Vector3.new(-1, 0, 0)) },
			{ Kind = "Barrel", CFrame = cfLook(Vector3.new(-9.2, 0, 3.6), Vector3.new(1, 0, 0)) },
			{ Kind = "Crate", CFrame = cfLook(Vector3.new(-8.5, 0, -4.5), Vector3.new(0, 0, 1)) },
			{ Kind = "Crate", CFrame = cfLook(Vector3.new(8.5, 0, -4.5), Vector3.new(0, 0, 1)) },
		},
		Hidden = nil,
		Trap = CFrame.new(4.2, 0, -1.2),
		Lights = { CFrame.new(-10.5, 2.4, -0.5) },
		Den = CFrame.new(0, 0, 2.2),
	}
end

local function buildSmithy(m: Model, rng: Random): Info
	local W, D, H, t = 20.6, 16.6, 12, 0.95
	local doorCF = buildBase(m, W, D, MAT.stone, COL.stone)

	-- Stone back half, open post front half
	block(m, Vector3.new(W, H, t), CFrame.new(0, H * 0.5, D * 0.5 - t * 0.5), MAT.stone, COL.stone)
	for _, sx in { -1, 1 } do
		block(m, Vector3.new(t, H, D * 0.5), CFrame.new(sx * (W * 0.5 - t * 0.5), H * 0.5, D * 0.25 - t * 0.5), MAT.stone, COL.stone)
		block(m, Vector3.new(0.7, 3.5, D * 0.5), CFrame.new(sx * (W * 0.5 - 0.45), 1.75, -D * 0.25), MAT.stone, COL.stone)
		block(m, Vector3.new(0.85, H, 0.85), CFrame.new(sx * (W * 0.5 - 0.45), H * 0.5, -D * 0.5 + 0.45) * jitter(rng), MAT.wood, COL.dark)
		block(m, Vector3.new(0.85, H, 0.85), CFrame.new(sx * (W * 0.5 - 0.45), H * 0.5, -D * 0.25) * jitter(rng), MAT.wood, COL.dark)
	end
	block(m, Vector3.new(W, 1.5, 0.9), CFrame.new(0, H - 0.75, -D * 0.5 + 0.45), MAT.wood, COL.dark)
	for _, px in { -4.4, 4.4 } do
		block(m, Vector3.new(0.8, H, 0.8), CFrame.new(px, H * 0.5, -D * 0.5 + 0.45) * jitter(rng), MAT.wood, COL.dark)
	end

	-- Big stone chimney, cold hearth, anvil, workbench
	block(m, Vector3.new(4.4, 2.8, 3.2), CFrame.new(-5.2, 1.4, 6.0), MAT.stone, COL.stone)
	block(m, Vector3.new(3.2, 0.3, 2.0), CFrame.new(-5.2, 2.85, 6.0), MAT.slate, COL.slate)
	block(m, Vector3.new(3.2, 15.5, 2.4), CFrame.new(-5.2, 13.5, 6.9) * CFrame.Angles(math.rad(-1.5), 0, 0), MAT.stone, COL.stone)
	block(m, Vector3.new(1.5, 1.5, 1.4), CFrame.new(0.5, 0.75, 1.5), MAT.wood, COL.dark)
	block(m, Vector3.new(2.2, 0.85, 1.1), CFrame.new(0.5, 1.92, 1.5), MAT.slate, COL.slate)
	block(m, Vector3.new(2.2, 2.6, 2.8), CFrame.new(-8.2, 1.3, 1.2), MAT.planks, COL.timber)

	addGableRoof(m, rng, W, D, H, 6.0, t, MAT.slate, COL.slate, MAT.planks, COL.timber)
	addWeathering(m, rng, W, D, H, W * 0.5 + 1.2)

	return {
		Doorway = doorCF,
		DoorWidth = 8.4,
		Containers = {
			{ Kind = "Chest", CFrame = cfLook(Vector3.new(7.6, 0, 5.8), Vector3.new(-1, 0, 0)) },
			{ Kind = "Barrel", CFrame = cfLook(Vector3.new(7.8, 0, -1.5), Vector3.new(-1, 0, 0)) },
			{ Kind = "Crate", CFrame = cfLook(Vector3.new(-7.4, 0, -5.2), Vector3.new(1, 0, 0)) },
			{ Kind = "Crate", CFrame = cfLook(Vector3.new(7.4, 0, -5.5), Vector3.new(-1, 0, 0)) },
		},
		Hidden = nil,
		Trap = CFrame.new(3.8, 0, 2.5),
		Lights = { CFrame.new(-8.2, 2.6, 1.2), CFrame.new(-3.6, 2.8, 5.6) },
		Den = CFrame.new(-2.5, 0, -2.5),
	}
end

local function buildTollhouse(m: Model, rng: Random): Info
	local W, D, H, t = 15.6, 15.6, 12.5, 1.0
	local doorCF = buildBase(m, W, D, MAT.stone, COL.stone)
	buildShell(m, W, D, H, t, 7.6, 10, MAT.stone, COL.stone)

	-- Flat roof with hole
	local rw, rd = W + 1.2, D + 1.2
	local hx, hz = rng:NextNumber(-2.5, 2.5), rng:NextNumber(-2.0, 2.0)
	local x1, x2 = hx - 1.6, hx + 1.6
	local z1, z2 = hz - 1.6, hz + 1.6
	block(m, Vector3.new(x1 + rw * 0.5, 0.7, rd), CFrame.new((-rw * 0.5 + x1) * 0.5, H + 0.35, 0), MAT.slate, COL.slate, true, true, "Roof")
	block(m, Vector3.new(rw * 0.5 - x2, 0.7, rd), CFrame.new((rw * 0.5 + x2) * 0.5, H + 0.35, 0), MAT.slate, COL.slate, true, true, "Roof")
	block(m, Vector3.new(x2 - x1, 0.7, z1 + rd * 0.5), CFrame.new(hx, H + 0.35, (-rd * 0.5 + z1) * 0.5), MAT.slate, COL.slate, true, true, "Roof")
	block(m, Vector3.new(x2 - x1, 0.7, rd * 0.5 - z2), CFrame.new(hx, H + 0.35, (rd * 0.5 + z2) * 0.5), MAT.slate, COL.slate, true, true, "Roof")
	for _ = 1, 2 do
		block(m, Vector3.new(2.8, 0.14, 2.6), CFrame.new(rng:NextNumber(-4, 4), H + 0.76, rng:NextNumber(-4, 4)), MAT.grass, COL.moss, false, false)
	end

	-- Battlements & corner turret
	local py = H + 0.7
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			block(m, Vector3.new(2.4, 2.8, 2.4), CFrame.new(sx * (rw * 0.5 - 1.2), py + 1.4, sz * (rd * 0.5 - 1.2)), MAT.stone, COL.stone)
		end
	end
	for _, mpos in { Vector3.new(-2.2, py + 1.2, -rd * 0.5 + 0.7), Vector3.new(2.2, py + 1.2, -rd * 0.5 + 0.7), Vector3.new(-2.2, py + 1.2, rd * 0.5 - 0.7), Vector3.new(2.2, py + 1.2, rd * 0.5 - 0.7), Vector3.new(rw * 0.5 - 0.7, py + 1.2, 0), Vector3.new(-rw * 0.5 + 0.7, py + 1.2, 0) } do
		if rng:NextNumber() > 0.18 then
			block(m, Vector3.new(2.0, 2.4, 1.4), CFrame.new(mpos) * jitter(rng), MAT.stone, COL.stone)
		end
	end
	block(m, Vector3.new(5.5, 4.5, 5.5), CFrame.new(-4.8, py + 2.25, 4.8), MAT.stone, COL.stone)
	block(m, Vector3.new(6.2, 0.6, 6.2), CFrame.new(-4.8, py + 4.8, 4.8), MAT.slate, COL.slate)

	-- Desk & Hidden alcove
	block(m, Vector3.new(4.0, 0.35, 2.0), CFrame.new(-3.6, 2.62, -1.2), MAT.planks, COL.timber)
	block(m, Vector3.new(3.4, 2.45, 1.6), CFrame.new(-3.6, 1.22, -1.2), MAT.wood, COL.dark)
	block(m, Vector3.new(4.2, H, 0.7), CFrame.new(-5.2, H * 0.5, 3.2), MAT.stone, COL.stone)
	block(m, Vector3.new(0.7, H, 4.1), CFrame.new(-3.2, H * 0.5, 5.25), MAT.stone, COL.stoneAlt, true, true, "FalseWall")

	addWeathering(m, rng, W, D, H, W * 0.5 + 1.2)

	return {
		Doorway = doorCF,
		DoorWidth = 7.6,
		Containers = {
			{ Kind = "Chest", CFrame = cfLook(Vector3.new(5.3, 0, 5.3), Vector3.new(-1, 0, 0)) },
			{ Kind = "Cupboard", CFrame = cfLook(Vector3.new(5.5, 0, 0.2), Vector3.new(-1, 0, 0)) },
			{ Kind = "Barrel", CFrame = cfLook(Vector3.new(5.3, 0, -5.0), Vector3.new(-1, 0, 0)) },
			{ Kind = "Crate", CFrame = cfLook(Vector3.new(-5.3, 0, -5.0), Vector3.new(1, 0, 0)) },
		},
		Hidden = cfLook(Vector3.new(-5.3, 0, 5.3), Vector3.new(1, 0, 0)),
		Trap = CFrame.new(1.5, 0, 1.8),
		Lights = { CFrame.new(-3.6, 2.8, -1.2) },
		Den = CFrame.new(0.2, 0, -3.6),
	}
end

local function buildChapel(m: Model, rng: Random): Info
	local W, D, H, t = 16.6, 20.6, 13, 0.95
	local doorCF = buildBase(m, W, D, MAT.stone, COL.stone)
	buildFrontDoorWall(m, W, D, H, t, 7.8, 10.5, MAT.stone, COL.stone)
	block(m, Vector3.new(W, H, t), CFrame.new(0, H * 0.5, D * 0.5 - t * 0.5), MAT.stone, COL.stone)

	-- Side walls with 2 broken window openings each
	for _, sx in { -1, 1 } do
		local x = sx * (W * 0.5 - t * 0.5)
		block(m, Vector3.new(t, 4.5, D - t * 2), CFrame.new(x, 2.25, 0), MAT.stone, COL.stone)
		block(m, Vector3.new(t, 3.0, D - t * 2), CFrame.new(x, 11.5, 0), MAT.stone, COL.stone)
		block(m, Vector3.new(t, 5.5, 3.2), CFrame.new(x, 7.25, -7.8), MAT.stone, COL.stone)
		block(m, Vector3.new(t, 5.5, 4.0), CFrame.new(x, 7.25, 0), MAT.stone, COL.stone)
		block(m, Vector3.new(t, 5.5, 3.2), CFrame.new(x, 7.25, 7.8), MAT.stone, COL.stone)
		block(m, Vector3.new(0.25, 5.4, 0.45), CFrame.new(x, 7.2, -4.1) * CFrame.Angles(math.rad(14 * sx), 0, 0), MAT.wood, COL.dark, false, false)
	end

	addGableRoof(m, rng, W, D, H, 10.0, t, MAT.slate, COL.slate, MAT.stone, COL.stone)

	-- Open-frame pointed belfry
	local by, bz = H + 9.5, -6.5
	block(m, Vector3.new(3.6, 1.0, 3.6), CFrame.new(0, by, bz), MAT.wood, COL.dark)
	for _, px in { -1.4, 1.4 } do
		for _, pz in { -1.4, 1.4 } do
			block(m, Vector3.new(0.55, 4.6, 0.55), CFrame.new(px, by + 2.8, bz + pz) * jitter(rng), MAT.wood, COL.dark)
		end
	end
	wedge(m, Vector3.new(3.6, 4.4, 1.9), Vector3.new(-0.95, by + 7.2, bz), Vector3.new(-1, 0, 0), MAT.slate, COL.slate)
	wedge(m, Vector3.new(3.6, 4.4, 1.9), Vector3.new(0.95, by + 7.2, bz), Vector3.new(1, 0, 0), MAT.slate, COL.slate)

	-- Altar, pews, FalseWall
	block(m, Vector3.new(4.4, 2.7, 2.0), CFrame.new(0, 1.35, 4.8), MAT.stone, COL.stone)
	block(m, Vector3.new(4.8, 0.5, 2.4), CFrame.new(0, 2.95, 4.8), MAT.fabric, COL.cloth)
	for _, px in { -4.8, 4.8 } do
		block(m, Vector3.new(3.6, 1.8, 1.6), CFrame.new(px, 0.9, -2.5) * jitter(rng), MAT.planks, COL.timber)
	end
	block(m, Vector3.new(4.2, H, 0.7), CFrame.new(-5.7, H * 0.5, 6.0), MAT.stone, COL.stone)
	block(m, Vector3.new(0.7, H, 3.8), CFrame.new(-3.6, H * 0.5, 7.9), MAT.stone, COL.stoneAlt, true, true, "FalseWall")

	addWeathering(m, rng, W, D, H, -W * 0.5 - 1.2)

	return {
		Doorway = doorCF,
		DoorWidth = 7.8,
		Containers = {
			{ Kind = "Chest", CFrame = cfLook(Vector3.new(0, 0, 7.9), Vector3.new(0, 0, -1)) },
			{ Kind = "Cupboard", CFrame = cfLook(Vector3.new(5.8, 0, 7.8), Vector3.new(-1, 0, 0)) },
			{ Kind = "Barrel", CFrame = cfLook(Vector3.new(-5.8, 0, -7.2), Vector3.new(1, 0, 0)) },
			{ Kind = "Crate", CFrame = cfLook(Vector3.new(5.8, 0, -7.2), Vector3.new(-1, 0, 0)) },
		},
		Hidden = cfLook(Vector3.new(-5.7, 0, 7.9), Vector3.new(1, 0, 0)),
		Trap = CFrame.new(0, 0, 0.5),
		Lights = { CFrame.new(-1.1, 3.2, 4.8), CFrame.new(1.1, 3.2, 4.8) },
		Den = CFrame.new(-4.8, 0, 1.8),
	}
end

local function buildBarn(m: Model, rng: Random): Info
	local W, D, H, t = 20.6, 18.6, 12, 0.9
	local doorCF = buildBase(m, W, D, MAT.planks, COL.timber)
	buildShell(m, W, D, H, t, 9.0, 10.5, MAT.planks, COL.timber)

	-- Crooked open barn doors on outside
	for _, sx in { -1, 1 } do
		block(m, Vector3.new(0.45, 10.0, 4.0), CFrame.new(sx * 5.2, 5.0, -D * 0.5 - 1.5) * CFrame.Angles(0, math.rad(sx * 22), math.rad(sx * 2)), MAT.planks, COL.dark)
	end

	-- Loft at Y=8 and ramp to it
	block(m, Vector3.new(W - t * 2, 0.8, 7.0), CFrame.new(0, 7.6, 5.3), MAT.planks, COL.timber)
	block(m, Vector3.new(0.7, 7.2, 0.7), CFrame.new(-4.8, 3.6, 2.2) * jitter(rng), MAT.wood, COL.dark)
	block(m, Vector3.new(0.7, 7.2, 0.7), CFrame.new(2.5, 3.6, 2.2) * jitter(rng), MAT.wood, COL.dark)
	wedge(m, Vector3.new(4.0, 8.0, 8.0), Vector3.new(-7.0, 4.0, -2.2), Vector3.new(0, 0, -1), MAT.planks, COL.dark)
	block(m, Vector3.new(2.2, 2.4, 2.4), CFrame.new(8.2, 1.2, -1.2), MAT.planks, COL.timber)

	-- Gambrel 4-slab roof (one slope split for hole)
	local halfW, xMid, h1, h2, rt, over = W * 0.5, 6.2, 5.5, 3.5, 0.6, 1.5
	local lenZ = D + over * 2
	local a1 = math.atan2(h1, halfW - xMid)
	local l1 = math.sqrt((halfW - xMid) ^ 2 + h1 ^ 2) + over / math.cos(a1)
	local a2 = math.atan2(h2, xMid)
	local l2 = math.sqrt(xMid ^ 2 + h2 ^ 2)
	local holeSide = if rng:NextInteger(1, 2) == 1 then 1 else -1

	for _, s in { -1, 1 } do
		local lowCF = CFrame.new(s * xMid, H + h1, 0) * CFrame.Angles(0, 0, -s * a1) * CFrame.new(s * l1 * 0.5, rt * 0.5, 0)
		local upCF = CFrame.new(0, H + h1 + h2, 0) * CFrame.Angles(0, 0, -s * a2)
		block(m, Vector3.new(l1, rt, lenZ), lowCF, MAT.planks, COL.dark, true, true, "Roof")
		if s ~= holeSide then
			block(m, Vector3.new(l2, rt, lenZ), upCF * CFrame.new(s * l2 * 0.5, rt * 0.5, 0), MAT.planks, COL.dark, true, true, "Roof")
			for _ = 1, 2 do
				block(m, Vector3.new(2.6, 0.14, 3.2), upCF * CFrame.new(s * rng:NextNumber(1.8, l2 - 1.5), rt + 0.06, rng:NextNumber(-5, 5)), MAT.grass, COL.moss, false, false)
			end
		else
			local hz = rng:NextNumber(-2.5, 2.5)
			local zMin, zMax = -lenZ * 0.5, lenZ * 0.5
			local z1, z2 = hz - 1.7, hz + 1.7
			block(m, Vector3.new(l2, rt, z1 - zMin), upCF * CFrame.new(s * l2 * 0.5, rt * 0.5, (zMin + z1) * 0.5), MAT.planks, COL.dark, true, true, "Roof")
			block(m, Vector3.new(l2, rt, zMax - z2), upCF * CFrame.new(s * l2 * 0.5, rt * 0.5, (z2 + zMax) * 0.5), MAT.planks, COL.dark, true, true, "Roof")
			block(m, Vector3.new(l2 * 0.45, rt, 3.4), upCF * CFrame.new(s * (l2 - l2 * 0.225), rt * 0.5, hz), MAT.planks, COL.dark, true, true, "Roof")
		end
	end
	block(m, Vector3.new(0.65, 0.65, lenZ + 0.3), CFrame.new(0, H + h1 + h2 + rt * 0.45, 0), MAT.wood, COL.dark)

	-- Gambrel gable ends
	for _, gz in { -(D * 0.5 - t * 0.5), D * 0.5 - t * 0.5 } do
		block(m, Vector3.new(xMid * 2, h1, t), CFrame.new(0, H + h1 * 0.5, gz), MAT.planks, COL.timber)
		for _, s in { -1, 1 } do
			wedge(m, Vector3.new(t, h1, halfW - xMid), Vector3.new(s * (xMid + halfW) * 0.5, H + h1 * 0.5, gz), Vector3.new(s, 0, 0), MAT.planks, COL.timber)
			wedge(m, Vector3.new(t, h2, xMid), Vector3.new(s * xMid * 0.5, H + h1 + h2 * 0.5, gz), Vector3.new(s, 0, 0), MAT.planks, COL.timber)
		end
	end

	addWeathering(m, rng, W, D, H, W * 0.5 + 1.2)

	return {
		Doorway = doorCF,
		DoorWidth = 9.0,
		Containers = {
			{ Kind = "Chest", CFrame = cfLook(Vector3.new(3.2, 8, 6.2), Vector3.new(0, 0, -1)) },
			{ Kind = "Barrel", CFrame = cfLook(Vector3.new(7.6, 0, -6.4), Vector3.new(-1, 0, 0)) },
			{ Kind = "Crate", CFrame = cfLook(Vector3.new(7.6, 0, 6.2), Vector3.new(-1, 0, 0)) },
			{ Kind = "Crate", CFrame = cfLook(Vector3.new(-1.0, 0, 6.2), Vector3.new(0, 0, -1)) },
		},
		Hidden = nil,
		Trap = CFrame.new(-2.5, 0, -3.5),
		Lights = { CFrame.new(8.2, 2.4, -1.2) },
		Den = CFrame.new(2.5, 0, -3.2),
	}
end

local BUILDERS: { [string]: (Model, Random) -> Info } = {
	Cottage = buildCottage,
	Stable = buildStable,
	Smithy = buildSmithy,
	Tollhouse = buildTollhouse,
	Chapel = buildChapel,
	Barn = buildBarn,
}

function HouseKits.build(kind: string, rng: Random): (Model, Info)
	local fn = BUILDERS[kind]
	assert(fn ~= nil, "Unknown HouseKit kind: " .. tostring(kind))
	local model = Instance.new("Model")
	model.Name = kind
	model.WorldPivot = CFrame.new()
	local info = fn(model, rng)
	return model, info
end

return HouseKits
