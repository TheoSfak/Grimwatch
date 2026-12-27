-- Builds the lobby: a camp at dusk on the road to Grimwatch. A great fire in the middle, five wagons
-- on one side with their backs to the fire, a village on the other, and the keep on its hill far away.
-- Only lobby servers have it. It takes the place of the world that a run is played in.

local Lighting = game:GetService("Lighting")

local Models = require(script.Parent.Models)
local Boards = require(script.Parent.Boards)
local Villagers = require(script.Parent.Villagers)

local LobbyBuilder = {}

local GROUND = 1.8 -- terrain smooths its top edge, so this is where people walk
local WAGONS = 5 -- five seats each
local APART = 24 -- degrees between two wagons
local FIRST = -APART * (WAGONS - 1) / 2
local RING = 42 -- from the fire to the middle of a wagon
local FLOOR = 2.7 -- height of a wagon's floor

local WOOD = Color3.fromRGB(112, 92, 74)
local WOOD_DARK = Color3.fromRGB(70, 58, 50)
local IRON = Color3.fromRGB(52, 52, 58)
local ROPE = Color3.fromRGB(120, 104, 84)
local CANVAS = Color3.fromRGB(222, 206, 172)
local GLOW = Color3.fromRGB(255, 196, 110)
local SMOOTH = Enum.Material.SmoothPlastic
local CLOTHS = {
	Color3.fromRGB(150, 44, 40),
	Color3.fromRGB(46, 82, 138),
	Color3.fromRGB(196, 146, 48),
	Color3.fromRGB(58, 110, 66),
	Color3.fromRGB(112, 62, 126),
}

local function block(parent, name, size, cframe, color, material, extra)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.Wood
	part.Anchored = true
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in extra or {} do
		part[key] = value
	end
	part.Parent = parent
	return part
end

local AIR = { CanCollide = false, CanQuery = false }

-- A beam from one point to another
local function beam(parent, name, from, to, thickness, color, material, extra)
	local cframe = CFrame.lookAt((from + to) / 2, to)
	return block(parent, name, Vector3.new(thickness, thickness, (to - from).Magnitude), cframe, color, material, extra or AIR)
end

local function light(part, range, brightness, color)
	local source = Instance.new("PointLight")
	source.Color = color or GLOW
	source.Range = range
	source.Brightness = brightness
	source.Shadows = false
	source.Parent = part
end

local function lantern(parent, cframe, range)
	block(parent, "LanternCap", Vector3.new(0.9, 0.2, 0.9), cframe * CFrame.new(0, 0.6, 0), IRON, Enum.Material.Metal, AIR)
	block(parent, "LanternFoot", Vector3.new(0.8, 0.15, 0.8), cframe * CFrame.new(0, -0.55, 0), IRON, Enum.Material.Metal, AIR)
	local glass = block(parent, "LanternGlass", Vector3.new(0.6, 1, 0.6), cframe, GLOW, Enum.Material.Neon, AIR)
	glass.CastShadow = false
	if range then
		light(glass, range, 1.1)
	end
	return glass
end

-- Where something stands: angle from north, distance from the fire, looking at the fire
local function spot(degrees, distance)
	local angle = math.rad(degrees)
	local at = Vector3.new(math.sin(angle) * distance, GROUND, -math.cos(angle) * distance)
	return CFrame.lookAt(at, Vector3.new(0, GROUND, 0))
end

local function buildGround(rng)
	local terrain = workspace.Terrain
	terrain:Clear()
	terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(88, 108, 58))
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(104, 82, 60))
	terrain:SetMaterialColor(Enum.Material.Cobblestone, Color3.fromRGB(118, 110, 102))
	terrain:FillBlock(CFrame.new(0, -8, -30), Vector3.new(420, 16, 420), Enum.Material.Grass)
	-- Trodden earth around the fire and behind every wagon, and the road each of them takes
	terrain:FillCylinder(CFrame.new(0, -4, 0), 8, 37, Enum.Material.Ground)
	terrain:FillCylinder(CFrame.new(0, -4, 0), 8, 13, Enum.Material.Cobblestone)
	for number = 1, WAGONS do
		local road = spot(FIRST + (number - 1) * APART, 62)
		terrain:FillBlock(road * CFrame.new(0, -GROUND - 4, 0), Vector3.new(11, 8, 72), Enum.Material.Ground)
	end
	terrain:FillBlock(CFrame.new(0, -4, 42), Vector3.new(16, 8, 30), Enum.Material.Ground)
	terrain:FillCylinder(CFrame.new(0, -4, 50), 8, 15, Enum.Material.Ground)
	terrain:FillCylinder(spot(118, 45) * CFrame.new(0, -GROUND - 4, 0), 8, 12, Enum.Material.Ground)
	terrain:FillCylinder(spot(-122, 41) * CFrame.new(0, -GROUND - 4, 0), 8, 13, Enum.Material.Ground)
	-- The boards, the dance floor and where the children run
	for _, yard in { { 78, 42, 13 }, { 96, 42, 13 }, { -82, 43, 17 }, { -112, 44, 13 }, { 134, 40, 13 }, { 150, 42, 11 } } do
		local at = spot(yard[1], yard[2]).Position
		terrain:FillCylinder(CFrame.new(at.X, -4, at.Z), 8, yard[3], Enum.Material.Ground)
	end
	-- Hills close the view on every side
	for step = 0, 23 do
		local angle = step * 15 + rng:NextNumber(-4, 4)
		local radius = rng:NextNumber(30, 46)
		local at = spot(angle, 140 + rng:NextNumber(0, 22)).Position
		terrain:FillBall(Vector3.new(at.X, 12 - radius + rng:NextNumber(0, 12), at.Z), radius, Enum.Material.Grass)
	end
	task.wait()
end

-- The keep that the wagons go to, with its beacon burning
local function buildKeep(parent)
	local terrain = workspace.Terrain
	local top = Vector3.new(0, 40, -196)
	terrain:FillBall(top - Vector3.new(0, 72, 0), 72, Enum.Material.Grass)
	terrain:FillBall(top - Vector3.new(26, 46, -4), 46, Enum.Material.Rock)
	local base = CFrame.new(top)
	for _, corner in { Vector3.new(-26, -4, 10), Vector3.new(26, -4, 10), Vector3.new(-20, -4, -18), Vector3.new(20, -4, -18) } do
		Models.place(parent, "Tower", base * CFrame.new(corner), Vector3.new(1.1, 2.1, 1.1))
	end
	for x = -13, 13, 13 do
		Models.place(parent, "Wall", base * CFrame.new(x, -4, 11), Vector3.new(1, 1.5, 1))
	end
	Models.place(parent, "Tower", base * CFrame.new(0, -3, -6), Vector3.new(1.4, 3.2, 1.4))
	local beacon = Models.flame(parent, "FarBeacon", base * CFrame.new(0, 44, -6), 60, 4)
	beacon.Size = Vector3.new(5, 5, 5)
	beacon.Fire.Size = 26
	beacon.Fire.Heat = 18
end

local function buildFire(parent)
	Models.place(parent, "Brazier", CFrame.new(0, GROUND - 0.2, 0), 1.15)
	Models.collider(parent, "BrazierBody", Vector3.new(8, 11, 11), CFrame.new(0, GROUND + 4, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	local flame = Models.flame(parent, "GreatFire", CFrame.new(0, GROUND + 7.6, 0), 58, 1.7)
	flame.PointLight.Color = Color3.fromRGB(255, 184, 116)
	flame.Size = Vector3.new(3, 3, 3)
	flame.Fire.Size = 13
	flame.Fire.Heat = 14
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(230, 80, 30))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.22, 0)
	sparks.Lifetime = NumberRange.new(2.5, 5)
	sparks.Rate = 22
	sparks.Speed = NumberRange.new(5, 10)
	sparks.SpreadAngle = Vector2.new(22, 22)
	sparks.Acceleration = Vector3.new(0.6, 1.5, 0)
	sparks.Drag = 0.6
	sparks.Parent = flame
	-- Logs to sit on
	for _, angle in { -45, 45, 135, 225 } do
		local at = spot(angle, 18)
		local log = block(parent, "LogSeat", Vector3.new(7, 1.7, 1.7), at * CFrame.new(0, 0.8, 0), WOOD_DARK, Enum.Material.Wood)
		log.Shape = Enum.PartType.Cylinder
		for _, x in { -1.8, 1.8 } do
			local seat = Instance.new("Seat")
			seat.Name = "LogSpot"
			seat.Size = Vector3.new(2.2, 0.4, 1.6)
			seat.CFrame = at * CFrame.new(x, 1.7, 0)
			seat.Transparency = 1
			seat.Anchored = true
			seat.CanCollide = false
			seat.Parent = parent
		end
	end
end

-- Lights on ropes around the fire
local function buildLights(parent)
	local tops = {}
	-- No pole at 180 degrees: that is where people walk in, and it would hide the fire
	for index = -4, 4 do
		local at = spot(index * 40, 29)
		local top = at.Position + Vector3.new(0, 12, 0)
		block(parent, "LightPole", Vector3.new(0.5, 12.6, 0.5), at * CFrame.new(0, 6, 0), WOOD_DARK)
		lantern(parent, CFrame.new(top - Vector3.new(0, 2, 0)) * at.Rotation * CFrame.new(0, 0, -0.9), index % 2 == 0 and 20 or nil)
		tops[index] = top
	end
	for index = -4, 3 do
		local from, to = tops[index], tops[index + 1]
		local last = from
		for step = 1, 8 do
			local along = step / 8
			local point = from:Lerp(to, along) - Vector3.new(0, 2.2 * 4 * along * (1 - along), 0)
			beam(parent, "Rope", last, point, 0.1, ROPE, SMOOTH)
			if step < 8 then
				local bulb = block(parent, "Bulb", Vector3.new(0.45, 0.55, 0.45), CFrame.new(point - Vector3.new(0, 0.35, 0)), GLOW, Enum.Material.Neon, AIR)
				bulb.Shape = Enum.PartType.Ball
				bulb.CastShadow = false
			end
			last = point
		end
	end
end

local function buildWagon(parent, number)
	local model = Instance.new("Model")
	model.Name = "Wagon" .. number
	local cloth = CLOTHS[number]
	-- The back is towards the fire, so the front (-Z) looks away from it
	local base = spot(FIRST + (number - 1) * APART, RING) * CFrame.Angles(0, math.pi, 0)

	local body = Instance.new("Model")
	body.Name = "Body"
	body.Parent = model
	local function part(name, size, offset, color, material, extra)
		return block(body, name, size, base * offset, color, material, extra)
	end
	part("Floor", Vector3.new(6.4, 0.4, 12), CFrame.new(0, FLOOR, 0), WOOD, Enum.Material.WoodPlanks)
	part("Axle", Vector3.new(7.6, 0.4, 0.4), CFrame.new(0, 2, -3.8), IRON, Enum.Material.Metal, AIR)
	part("Axle", Vector3.new(7.6, 0.4, 0.4), CFrame.new(0, 2, 3.8), IRON, Enum.Material.Metal, AIR)
	for _, side in { -1, 1 } do
		part("Side", Vector3.new(0.3, 1.5, 12), CFrame.new(side * 3.15, FLOOR + 0.95, 0) * CFrame.Angles(0, 0, side * -0.1), WOOD, Enum.Material.WoodPlanks)
		part("Rail", Vector3.new(0.45, 0.3, 12.2), CFrame.new(side * 3.25, FLOOR + 1.8, 0), WOOD_DARK)
		part("Trim", Vector3.new(0.1, 0.5, 11.6), CFrame.new(side * 3.36, FLOOR + 1.1, 0) * CFrame.Angles(0, 0, side * -0.1), cloth, SMOOTH, AIR)
		part("Bench", Vector3.new(1.5, 0.3, 8.6), CFrame.new(side * 2.2, FLOOR + 1.2, 0.8), WOOD_DARK, Enum.Material.WoodPlanks)
		part("Shaft", Vector3.new(0.3, 0.3, 11), CFrame.new(side * 1.7, 3, -11), WOOD_DARK, nil, AIR)
	end
	part("Front", Vector3.new(6.4, 1.5, 0.3), CFrame.new(0, FLOOR + 0.95, -5.9), WOOD, Enum.Material.WoodPlanks)
	part("Box", Vector3.new(4.6, 0.4, 1.8), CFrame.new(0, FLOOR + 1.9, -5.2), WOOD_DARK, Enum.Material.WoodPlanks)
	-- Steps at the open back
	part("Step", Vector3.new(3.4, 0.3, 1.1), CFrame.new(0, 1.7, 6.5), WOOD_DARK, Enum.Material.WoodPlanks)
	part("Step", Vector3.new(3.4, 0.3, 1.1), CFrame.new(0, 0.7, 7.3), WOOD_DARK, Enum.Material.WoodPlanks)

	-- Hoops, with the canvas pulled over the front half
	for _, z in { -4, -1.4, 1.2, 3.8, 5.4 } do
		local last
		for step = 0, 6 do
			local angle = math.pi * step / 6
			local point = (base * CFrame.new(math.cos(angle) * 3.25, FLOOR + 1.9 + math.sin(angle) * 5, z)).Position
			if last then
				beam(body, "Hoop", last, point, 0.22, WOOD_DARK)
			end
			last = point
		end
	end
	for step = 0, 5 do
		local a, b = math.pi * step / 6, math.pi * (step + 1) / 6
		local from = Vector3.new(math.cos(a) * 3.4, FLOOR + 1.9 + math.sin(a) * 5.15, 0)
		local to = Vector3.new(math.cos(b) * 3.4, FLOOR + 1.9 + math.sin(b) * 5.15, 0)
		local along = to - from
		local turn = CFrame.Angles(0, 0, math.atan2(along.Y, along.X))
		part("Canvas", Vector3.new(along.Magnitude + 0.12, 0.12, 5.4), CFrame.new((from + to) / 2 + Vector3.new(0, 0, -1.4)) * turn, CANVAS, SMOOTH, AIR)
		part("CanvasHem", Vector3.new(along.Magnitude + 0.16, 0.2, 0.7), CFrame.new((from + to) / 2 + Vector3.new(0, 0, 1.2)) * turn, cloth, SMOOTH, AIR)
	end
	lantern(body, base * CFrame.new(0, FLOOR + 5.4, 4.4), 15)

	for _, offset in { Vector3.new(-3.75, 0, -3.8), Vector3.new(3.75, 0, -3.8), Vector3.new(-3.75, 0, 3.8), Vector3.new(3.75, 0, 3.8) } do
		local wheel = Models.place(body, "WagonWheel", base * CFrame.new(offset) * CFrame.Angles(0, math.rad(90), 0), 1)
		wheel.Name = "Wheel"
	end
	Models.collider(body, "Bounds", Vector3.new(8.4, 2.4, 12), base * CFrame.new(0, 1.2, 0))

	local horse = Models.place(model, "Horse", base * CFrame.new(0, 0, -12.4), 1)
	horse.Name = "Horse"
	Models.collider(model, "HorseBody", Vector3.new(3, 6, 8), base * CFrame.new(0, 3, -12.4))

	-- The host drives. The others sit on the benches and look at each other
	local seats = {
		CFrame.new(0, FLOOR + 2.3, -5.2),
		CFrame.new(-2.1, FLOOR + 1.55, 3) * CFrame.Angles(0, math.rad(-90), 0),
		CFrame.new(2.1, FLOOR + 1.55, 3) * CFrame.Angles(0, math.rad(90), 0),
		CFrame.new(-2.1, FLOOR + 1.55, -0.6) * CFrame.Angles(0, math.rad(-90), 0),
		CFrame.new(2.1, FLOOR + 1.55, -0.6) * CFrame.Angles(0, math.rad(90), 0),
	}
	for index, offset in seats do
		local seat = Instance.new("Seat")
		seat.Name = "Seat" .. index
		seat.Size = Vector3.new(1.6, 0.3, 1.6)
		seat.CFrame = base * offset
		seat.Transparency = 1
		seat.Anchored = true
		seat.CanCollide = false
		seat.CanTouch = false -- only the server seats people
		seat.Parent = model
	end

	-- Walk into the ring to climb on
	local ring = block(model, "Ring", Vector3.new(0.12, 8.4, 8.4), base * CFrame.new(0, 0.32, 12) * CFrame.Angles(0, 0, math.rad(90)), GLOW, Enum.Material.Neon, AIR)
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.55
	ring.CastShadow = false
	local motes = Instance.new("ParticleEmitter")
	motes.Name = "Motes"
	motes.LightEmission = 1
	motes.Size = NumberSequence.new(0.18, 0)
	motes.Lifetime = NumberRange.new(1.6, 2.6)
	motes.Rate = 9
	motes.Speed = NumberRange.new(1.5, 2.5)
	motes.EmissionDirection = Enum.NormalId.Right
	motes.Parent = ring
	Models.collider(model, "Board", Vector3.new(7, 9, 7), base * CFrame.new(0, 4, 12)).CanCollide = false
	Models.collider(model, "SignPoint", Vector3.one, base * CFrame.new(0, 13.2, 3)).CanCollide = false
	model.Board.CanQuery = false
	model.SignPoint.CanQuery = false
	model.PrimaryPart = model.SignPoint
	model.Parent = parent
	return model
end

local function buildInn(parent)
	local inn = spot(118, 62)
	Models.place(parent, "Inn", inn * CFrame.new(0, -0.3, 0), 1.1)
	Models.collider(parent, "InnBody", Vector3.new(33, 30, 18), inn * CFrame.new(0, 15, 0))
	for _, x in { -8.5, 8.5 } do
		local post = inn * CFrame.new(x, 0, -14)
		block(parent, "LampPost", Vector3.new(0.5, 7, 0.5), post * CFrame.new(0, 3.5, 0), WOOD_DARK)
		lantern(parent, post * CFrame.new(0, 7.4, 0), 24)
	end
	Models.place(parent, "Barrel", inn * CFrame.new(-13, 0, -13), 1, true)
	Models.place(parent, "Barrel", inn * CFrame.new(-10.4, 0, -12), 0.85, true)
	Models.place(parent, "Crate", inn * CFrame.new(14, 0, -13) * CFrame.Angles(0, 0.4, 0), 1, true)
	local smoke = Models.collider(parent, "InnSmoke", Vector3.one, inn * CFrame.new(14, 35, 0))
	smoke.CanCollide = false
	local puff = Instance.new("Smoke")
	puff.Color = Color3.fromRGB(120, 116, 122)
	puff.Opacity = 0.12
	puff.Size = 3
	puff.RiseVelocity = 5
	puff.Parent = smoke
end

local function buildMarket(parent)
	for index, angle in { -113, -131 } do
		local at = spot(angle, 50)
		Models.place(parent, "Stall", at, 1.15)
		Models.collider(parent, "StallBody", Vector3.new(10, 5, 5), at * CFrame.new(0, 2.5, 0))
		lantern(parent, at * CFrame.new(index == 1 and -6 or 6, 5, -1), 16)
		block(parent, "LampPost", Vector3.new(0.4, 5, 0.4), at * CFrame.new(index == 1 and -6 or 6, 2.2, -1), WOOD_DARK)
	end
	for _, info in {
		{ "Tent", -147, 58, 1.35 },
		{ "Tent", -161, 66, 1.2 },
		{ "Hay", -120, 60, 1.2 },
		{ "Crate", -141, 48, 1 },
		{ "Barrel", -138, 47, 1 },
		{ "Hay", 137, 60, 1.2 },
		{ "Tent", 152, 62, 1.35 },
		{ "Barrel", 143, 54, 1 },
	} do
		Models.place(parent, info[1], spot(info[2], info[3]), info[4], true)
	end
end

local function boardText(gui, text, size, y, height, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.05, y)
	label.Size = UDim2.fromScale(0.9, height)
	label.Font = font or Enum.Font.GothamMedium
	label.Text = text
	label.TextColor3 = Color3.fromRGB(58, 40, 28)
	label.TextSize = size
	label.TextWrapped = true
	label.Parent = gui
end

-- What to do here, next to where people arrive
local function buildBoard(parent)
	local at = CFrame.lookAt(Vector3.new(-13, GROUND, 30), Vector3.new(-4, GROUND, 50))
	for _, x in { -4.4, 4.4 } do
		block(parent, "BoardPost", Vector3.new(0.6, 8.6, 0.6), at * CFrame.new(x, 4.2, 0), WOOD_DARK)
	end
	block(parent, "BoardBack", Vector3.new(9.4, 5.4, 0.4), at * CFrame.new(0, 5.4, 0), WOOD, Enum.Material.WoodPlanks)
	block(parent, "BoardRoof", Vector3.new(10.6, 0.4, 2), at * CFrame.new(0, 8.5, 0), WOOD_DARK, Enum.Material.WoodPlanks)
	local paper = block(parent, "BoardPaper", Vector3.new(8.6, 4.7, 0.1), at * CFrame.new(0, 5.4, -0.26), CANVAS, Enum.Material.SmoothPlastic, AIR)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0.6
	gui.Parent = paper
	boardText(gui, "The road to Grimwatch", 46, 0.04, 0.2, Enum.Font.Fondamento)
	boardText(gui, "1.  Walk into the ring behind a wagon", 25, 0.28, 0.14)
	boardText(gui, "2.  The first one on picks how many ride: 1 to 5", 25, 0.44, 0.14)
	boardText(gui, "3.  It leaves when it is full, or when the time is up", 25, 0.6, 0.14)
	boardText(gui, "Nobody else can enter your keep", 22, 0.79, 0.14, Enum.Font.GothamBold)
	lantern(parent, at * CFrame.new(5.6, 6.4, -0.6), 14)
end

local function buildForest(parent, rng)
	local placed = 0
	for try = 1, 260 do
		if placed >= 100 then
			break
		end
		local angle = rng:NextNumber(-180, 180)
		local distance = rng:NextNumber(82, 132)
		-- Leave a gap where the keep can be seen
		if not (math.abs(angle) < 16) then
			local at = spot(angle, distance)
			local hit = workspace:Raycast(at.Position + Vector3.new(0, 80, 0), Vector3.new(0, -120, 0))
			local bottom = CFrame.new(at.X, (hit and hit.Position.Y or GROUND) - 0.5, at.Z)
			Models.place(parent, rng:NextNumber() < 0.93 and "Spruce" or "DeadTree", bottom * CFrame.Angles(0, rng:NextNumber(0, 6), 0), rng:NextNumber(1.1, 1.9))
			placed += 1
		end
		if try % 60 == 0 then
			task.wait()
		end
	end
	for _ = 1, 46 do
		local at = spot(rng:NextNumber(-180, 180), rng:NextNumber(66, 84))
		local name = ({ "Fern", "Bush", "Fern", "Rock", "Mushrooms" })[rng:NextInteger(1, 5)]
		Models.place(parent, name, at * CFrame.new(0, -0.2, 0) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), rng:NextNumber(0.8, 1.3))
	end
end

-- Boards for the best players, a dance floor with a stage, and a pot of stew
local DANCE = -82
local function buildVillage(parent)
	Boards.build(parent, {
		Nights = spot(68, 45),
		Gold = spot(87, 46),
		Kills = spot(106, 44),
	})

	local floor = spot(DANCE, 40)
	local boards = block(parent, "DanceFloor", Vector3.new(1, 19, 19), floor * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), WOOD, Enum.Material.WoodPlanks)
	boards.Shape = Enum.PartType.Cylinder
	local rim = block(parent, "DanceRim", Vector3.new(0.9, 20, 20), floor * CFrame.new(0, -0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), WOOD_DARK, Enum.Material.Wood)
	rim.Shape = Enum.PartType.Cylinder
	local stage = spot(DANCE, 53)
	block(parent, "Stage", Vector3.new(15, 1.2, 6), stage * CFrame.new(0, 0.6, 0), WOOD, Enum.Material.WoodPlanks)
	block(parent, "StageStep", Vector3.new(5, 0.6, 1.4), stage * CFrame.new(0, 0.3, -3.6), WOOD_DARK, Enum.Material.WoodPlanks)
	block(parent, "StageCloth", Vector3.new(14, 7, 0.2), stage * CFrame.new(0, 4.6, 2.8), CLOTHS[1], Enum.Material.Fabric)
	-- Little flags over the dancers
	local tops = {}
	for index, offset in { Vector3.new(-9.6, 0, 3), Vector3.new(-9.6, 0, -9), Vector3.new(9.6, 0, -9), Vector3.new(9.6, 0, 3) } do
		local at = floor * CFrame.new(offset * Vector3.new(1, 1, -1))
		block(parent, "FlagPole", Vector3.new(0.4, 11, 0.4), at * CFrame.new(0, 5.4, 0), WOOD_DARK)
		lantern(parent, at * CFrame.new(0, 9.8, -0.7), index % 2 == 0 and 20 or nil)
		tops[index] = (at * CFrame.new(0, 10.8, 0)).Position
	end
	for index, from in tops do
		local to = tops[index % 4 + 1]
		local last = from
		for step = 1, 7 do
			local along = step / 7
			local point = from:Lerp(to, along) - Vector3.new(0, 6 * along * (1 - along), 0)
			beam(parent, "Rope", last, point, 0.08, ROPE, SMOOTH)
			if step < 7 then
				local flag = block(parent, "Flag", Vector3.new(0.9, 1.1, 0.08), CFrame.lookAt(point - Vector3.new(0, 0.6, 0), point - Vector3.new(0, 0.6, 0) + (to - from).Unit:Cross(Vector3.yAxis)), CLOTHS[(step + index) % #CLOTHS + 1], Enum.Material.Fabric, AIR)
				flag.CastShadow = false
			end
			last = point
		end
	end

	-- Stumps for the storyteller and the children
	for index, at in { spot(106, 25), spot(97, 19), spot(106, 19), spot(115, 19) } do
		local tall, wide = index == 1 and 1.95 or 1.35, index == 1 and 2.4 or 1.8
		block(parent, "Stump", Vector3.new(tall, wide, wide), at * CFrame.new(0, tall / 2, index == 1 and 0.2 or 0) * CFrame.Angles(0, 0, math.rad(90)), WOOD_DARK, Enum.Material.Wood).Shape = Enum.PartType.Cylinder
	end

	Models.place(parent, "Cauldron", spot(128, 43), 1)
	Models.flame(parent, "StewFire", spot(128, 43) * CFrame.new(0, 0.6, 0), 14, 1)
end

-- Who lives here. Angles and distances like everything else in the camp
local function peopleOf()
	local list = {}
	local around = Vector3.new(0, GROUND, 0)
	local function add(role, at, more)
		more = more or {}
		more.Role, more.At = role, at
		table.insert(list, more)
	end
	local floor = spot(DANCE, 40)
	local centre = floor.Position
	for pair = 1, 3 do
		local middle = floor * CFrame.Angles(0, pair * math.pi * 2 / 3, 0) * CFrame.new(0, 0.55, -5.4)
		for slot = 1, 2 do
			local at = middle * CFrame.new(slot == 1 and -1.9 or 1.9, 0, 0)
			add("Dancer", CFrame.lookAt(at.Position, middle.Position), { Group = pair, Slot = slot, Look = { Dress = slot == 2, Long = pair == 2, Bun = pair ~= 2, Hat = slot == 1 and pair ~= 2 and "cap" or nil }, Extra = { Centre = centre } })
		end
	end
	for slot, role in { "Lute", "Drum", "Flute" } do
		add(role, spot(DANCE, 53) * CFrame.new((slot - 2) * 4, 1.2, 0), { Group = 1, Slot = slot, Look = { Hat = slot ~= 2 and "cap" or nil, Beard = slot == 2, Dress = slot == 3, Long = slot == 3 } })
	end
	for group, at in { spot(141, 34), spot(-105, 43) } do
		add("Wooer", at * CFrame.new(-1.8, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), { Group = group, Slot = 1, Look = { Hat = group == 1 and "cap" or nil } })
		add("Maiden", at * CFrame.new(1.8, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), { Group = group, Slot = 2, Look = { Dress = true, Long = group == 1, Bun = group == 2 } })
	end
	add("Storyteller", spot(106, 25) * CFrame.Angles(0, 0, 0), { Group = 1, Slot = 1, Look = { Beard = true, Hair = Color3.fromRGB(206, 204, 200), Cloth = Color3.fromRGB(96, 84, 124) } })
	for slot = 1, 3 do
		local at = spot(88 + slot * 9, 19)
		add("Listener", CFrame.lookAt(at.Position, spot(106, 25).Position), { Group = 1, Slot = slot + 1, Scale = 0.7, Look = { Dress = false, Long = slot == 2, Bun = slot == 3 } })
	end
	add("Merchant", spot(-113, 54), { Look = { Beard = true, Hat = "cap" } })
	add("Merchant", spot(-131, 54), { Group = 2, Look = { Dress = true, Bun = true } })
	local pot = spot(128, 47.5)
	add("Cook", pot, { Look = { Cloth = Color3.fromRGB(232, 226, 212), Hair = Color3.fromRGB(110, 66, 36) } })
	for side = -1, 1, 2 do
		local at = Vector3.new(side * 8.5, GROUND, 38)
		add("Guard", CFrame.lookAt(at, Vector3.new(0, GROUND, 52)), { Group = side, Look = { Hat = "helm", Cloth = Color3.fromRGB(70, 82, 110), Beard = side == 1 } })
	end
	local yard = spot(150, 42).Position
	for slot = 1, 2 do
		local at = yard + Vector3.new(0, 0, -6)
		add("Runner", CFrame.new(at), { Group = 1, Slot = slot, Scale = 0.68, Look = { Long = slot == 2 }, Extra = { Centre = yard, Radius = 6 } })
	end
	for index, walk in { { 33, 44, 130 }, { 34, -150, -100 } } do
		add("Stroller", spot(walk[2], walk[1]), { Group = index, Slot = index, Look = { Dress = index == 1, Bun = index == 1, Hat = index == 2 and "straw" or nil, Beard = index == 2 }, Extra = { Centre = around, Radius = walk[1], From = walk[2], To = walk[3] } })
	end
	add("Lamplighter", spot(-80, 26), { Look = { Hat = "straw" }, Extra = { Centre = around, Radius = 26, Stops = "-80,-40,0,40,80" } })
	return list
end

-- Nobody walks out of the camp
local function buildEdge(parent)
	for step = 0, 23 do
		Models.collider(parent, "Edge", Vector3.new(23, 60, 2), spot(step * 15, 80) * CFrame.new(0, 28, 0)).CanQuery = false
	end
end

local function setLight()
	Lighting.ClockTime = 17.85
	Lighting.Ambient = Color3.fromRGB(116, 104, 130)
	Lighting.OutdoorAmbient = Color3.fromRGB(144, 126, 154)
	Lighting.Brightness = 2.2
	Lighting.ExposureCompensation = 0.55
	Lighting.ColorShift_Top = Color3.fromRGB(60, 24, 30)
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		air.Color = Color3.fromRGB(150, 116, 124)
		air.Decay = Color3.fromRGB(196, 118, 84)
		air.Density = 0.3
		air.Haze = 1.6
		air.Glare = 0.4
	end
	local tones = Lighting:FindFirstChildOfClass("ColorGradingEffect")
	if tones then
		tones.TonemapperPreset = Enum.TonemapperPreset.Default
	end
end

-- Returns the wagon models by number
function LobbyBuilder.build()
	local world = workspace:FindFirstChild("World")
	if world then
		world:Destroy()
	end
	local rng = Random.new(7) -- the same camp every time
	setLight()
	buildGround(rng)

	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = lobby
	buildKeep(scenery)
	buildFire(scenery)
	buildLights(scenery)
	buildInn(scenery)
	buildMarket(scenery)
	buildBoard(scenery)
	buildVillage(scenery)
	buildEdge(scenery)
	for index = -2, 2 do
		local spawnPoint = Instance.new("SpawnLocation")
		spawnPoint.Name = "Arrive"
		spawnPoint.Size = Vector3.new(4, 0.2, 4)
		spawnPoint.CFrame = CFrame.new(index * 5, GROUND + 0.1, 48)
		spawnPoint.Transparency = 1
		spawnPoint.Anchored = true
		spawnPoint.CanCollide = false
		spawnPoint.Neutral = true
		spawnPoint.Duration = 0
		spawnPoint.Parent = scenery
	end
	local wagons = Instance.new("Folder")
	wagons.Name = "Wagons"
	wagons.Parent = lobby
	local models = {}
	for number = 1, WAGONS do
		models[number] = buildWagon(wagons, number)
	end
	lobby.Parent = workspace
	task.wait()
	buildForest(scenery, rng)
	task.spawn(Villagers.build, lobby, peopleOf())
	return models
end

return LobbyBuilder
