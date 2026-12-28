-- Everything that can be placed: how it looks, how much room it needs and where it may stand.
-- Shared, so the preview on the client and the check on the server give the same answer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local Building = {}

Building.Reach = 20 -- studs from the player
Building.Lights = { TorchStake = Config.TorchStake.Radius, Brazier = Config.BrazierRadius }

local BEACON_GAP = 12
local SNAP = 4 -- a wall jumps to the end of the next wall within this distance
local WOOD = Color3.fromRGB(92, 64, 42)
local STONE = Color3.fromRGB(104, 102, 108)
local EMBER = Color3.fromRGB(255, 150, 60)

-- Looks -----------------------------------------------------------------------------

-- One mesh from ReplicatedStorage.Models. size: its final size. offset: from the bottom centre
local function mesh(model, name, size, offset, solid)
	local part = ReplicatedStorage:WaitForChild("Models"):WaitForChild(name):Clone()
	part.Size = size
	part.CFrame = (offset or CFrame.identity) * CFrame.new(0, size.Y / 2, 0)
	part.Anchored = true
	part.CanCollide = solid
	part.CanQuery = solid
	part.CanTouch = false
	part.Parent = model
	return part
end

local function block(model, name, size, cframe, color, material, solid)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = solid
	part.CanQuery = solid
	part.CanTouch = false
	part.Parent = model
	return part
end

local function single(name, x, y, z, solid, sink)
	return function(model)
		mesh(model, name, Vector3.new(x, y, z), CFrame.new(0, -(sink or 0), 0), solid)
	end
end

-- Enemies climb rough shapes and jump, so an invisible smooth and higher block does the blocking
local WALL_HEIGHT = 13

local WALL_WIDTH = 10.4

-- width: the light pushes walls outwards, and then they get a little wider or narrower
local function wall(name, x, y, z, sink)
	return function(model, width)
		mesh(model, name, Vector3.new(x * width / WALL_WIDTH, y, z), CFrame.new(0, -sink, 0), false)
		local size = Vector3.new(width, WALL_HEIGHT, math.min(z, 2.4))
		block(model, "Block", size, CFrame.new(0, WALL_HEIGHT / 2, 0), WOOD, Enum.Material.Wood, true).Transparency = 1
	end
end

local function gate(model)
	for _, side in { -1, 1 } do
		block(model, "Post", Vector3.new(1.3, 10.4, 1.5), CFrame.new(4.55 * side, 4.8, 0), WOOD, Enum.Material.Wood, true)
		local leaf = mesh(model, "GateDoor", Vector3.new(3.9, 8, 0.7), CFrame.new(1.95 * side, 0, 0), true)
		leaf.Name = side < 0 and "Left" or "Right"
		-- Mirrored, so both rings are in the middle
		if side > 0 then
			leaf.CFrame *= CFrame.Angles(0, math.pi, 0)
		end
	end
	local above = Vector3.new(10.4, WALL_HEIGHT - 9, 1.6)
	block(model, "Block", above, CFrame.new(0, 9 + above.Y / 2, 0), WOOD, Enum.Material.Wood, true).Transparency = 1
	block(model, "Beam", Vector3.new(10.9, 1.1, 1.7), CFrame.new(0, 8.7, 0), WOOD, Enum.Material.Wood, true)
end

local function torchStake(model)
	block(model, "Pole", Vector3.new(0.5, 5, 0.5), CFrame.new(0, 2.5, 0), WOOD, Enum.Material.Wood, false)
end

-- A flat stone with three glowing arrows
local function swiftStone(model)
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	for _, ring in { { 5.4, 0.24, STONE }, { 4.6, 0.36, STONE:Lerp(Color3.new(), 0.25) } } do
		block(model, "Slab", Vector3.new(ring[2], ring[1], ring[1]), CFrame.new(0, ring[2] / 2, 0) * flat, ring[3], Enum.Material.Slate, false).Shape =
			Enum.PartType.Cylinder
	end
	for row = -1, 1 do
		for _, side in { -1, 1 } do
			local at = CFrame.new(0.52 * side, 0.4, row * 1.1) * CFrame.Angles(0, math.rad(-38) * side, 0)
			block(model, "Arrow", Vector3.new(1.4, 0.1, 0.32), at, EMBER, Enum.Material.Neon, false)
		end
	end
end

local IRON = Color3.fromRGB(104, 108, 118)
local BRASS = Color3.fromRGB(196, 150, 74)
local STRAW = Color3.fromRGB(206, 172, 96)
local M = Enum.Material

local function tube(model, name, length, width, cframe, color, material, solid)
	local part = block(model, name, Vector3.new(length, width, width), cframe * CFrame.Angles(0, 0, math.pi / 2), color, material, solid)
	part.Shape = Enum.PartType.Cylinder
	return part
end

local function alarmBell(model)
	block(model, "Post", Vector3.new(0.5, 6, 0.5), CFrame.new(-0.9, 3, 0), WOOD, M.Wood, true)
	block(model, "Arm", Vector3.new(2.4, 0.4, 0.4), CFrame.new(0, 5.7, 0), WOOD, M.Wood, false)
	block(model, "Brace", Vector3.new(1.3, 0.3, 0.3), CFrame.new(-0.45, 5.1, 0) * CFrame.Angles(0, 0, math.rad(45)), WOOD, M.Wood, false)
	mesh(model, "Bell", Vector3.new(1.3, 1.7, 1.3), CFrame.new(0.65, 3.8, 0), false)
end

-- Stuffed clothes on a stick. Not solid, so that enemies see the way to it
local function strawMan(model)
	block(model, "Stick", Vector3.new(0.35, 5.6, 0.35), CFrame.new(0, 2.8, 0), WOOD, M.Wood, false)
	block(model, "Arms", Vector3.new(4.2, 0.35, 0.35), CFrame.new(0, 3.9, 0), WOOD, M.Wood, false)
	block(model, "Body", Vector3.new(1.7, 2.1, 1.1), CFrame.new(0, 3.2, 0), Color3.fromRGB(116, 74, 52), M.Fabric, false)
	block(model, "Belt", Vector3.new(1.8, 0.3, 1.2), CFrame.new(0, 2.6, 0), Color3.fromRGB(62, 40, 28), M.Leather, false)
	for _, side in { -1, 1 } do
		tube(model, "Sleeve", 0.95, 0.85, CFrame.new(1.3 * side, 3.9, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(116, 74, 52), M.Fabric, false)
		block(model, "Hand", Vector3.new(0.6, 0.55, 0.55), CFrame.new(2 * side, 3.88, 0) * CFrame.Angles(0.4, 0.3, 0.2), STRAW, M.Grass, false)
	end
	block(model, "Skirt", Vector3.new(1.4, 0.7, 0.9), CFrame.new(0, 1.9, 0) * CFrame.Angles(0, 0.2, 0), STRAW, M.Grass, false)
	block(model, "Head", Vector3.new(1.25, 1.25, 1.25), CFrame.new(0, 5, 0), Color3.fromRGB(214, 190, 140), M.Fabric, false).Shape = Enum.PartType.Ball
	for _, side in { -1, 1 } do
		block(model, "Eye", Vector3.new(0.2, 0.2, 0.1), CFrame.new(0.25 * side, 5.1, -0.6) * CFrame.Angles(0, 0, math.rad(45)), Color3.fromRGB(30, 24, 24), M.SmoothPlastic, false)
	end
	tube(model, "Brim", 0.14, 2.1, CFrame.new(0, 5.45, 0), STRAW, M.Fabric, false)
	tube(model, "Hat", 0.6, 1.1, CFrame.new(0, 5.75, 0), STRAW, M.Fabric, false)
end

local function smokePot(model)
	local clay = Color3.fromRGB(150, 92, 66)
	block(model, "Pot", Vector3.new(1.7, 1.7, 1.7), CFrame.new(0, 0.8, 0), clay, M.Slate, false).Shape = Enum.PartType.Ball
	tube(model, "Neck", 0.4, 0.95, CFrame.new(0, 1.65, 0), clay, M.Slate, false)
	tube(model, "Rim", 0.16, 1.2, CFrame.new(0, 1.9, 0), clay:Lerp(Color3.new(), 0.2), M.Slate, false)
	tube(model, "Ash", 0.06, 0.8, CFrame.new(0, 1.96, 0), Color3.fromRGB(226, 226, 226), M.Neon, false)
	tube(model, "Rope", 0.18, 1.3, CFrame.new(0, 1.3, 0), Color3.fromRGB(206, 184, 140), M.Fabric, false)
end

local function powderKeg(model)
	mesh(model, "Barrel", Vector3.new(2.5, 3, 2.3), nil, true)
	tube(model, "Mark", 0.5, 2.62, CFrame.new(0, 1.5, 0), Color3.fromRGB(176, 52, 40), M.SmoothPlastic, false)
	block(model, "Cord", Vector3.new(0.14, 0.9, 0.14), CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, 0.25), Color3.fromRGB(226, 214, 180), M.Fabric, false)
end

local function banner(model)
	local red = Color3.fromRGB(158, 34, 40)
	block(model, "Pole", Vector3.new(0.4, 9.4, 0.4), CFrame.new(0, 4.7, 0), WOOD, M.Wood, true)
	block(model, "Bar", Vector3.new(4, 0.3, 0.3), CFrame.new(0, 8.6, 0), WOOD, M.Wood, false)
	block(model, "Tip", Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, 9.7, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), BRASS, M.Metal, false)
	block(model, "Cloth", Vector3.new(3.4, 4.2, 0.12), CFrame.new(0, 6.4, -0.25), red, M.Fabric, false)
	for _, side in { -1, 1 } do
		block(model, "Tail", Vector3.new(1.2, 1.2, 0.12), CFrame.new(0.85 * side, 4.35, -0.25) * CFrame.Angles(0, 0, math.rad(45)), red, M.Fabric, false)
		block(model, "Hem", Vector3.new(0.16, 4.2, 0.16), CFrame.new(1.65 * side, 6.4, -0.25), BRASS, M.Fabric, false)
	end
	tube(model, "Sun", 0.18, 1.7, CFrame.new(0, 6.7, -0.32) * CFrame.Angles(math.pi / 2, 0, 0), BRASS, M.Metal, false)
	tube(model, "Core", 0.22, 0.9, CFrame.new(0, 6.7, -0.34) * CFrame.Angles(math.pi / 2, 0, 0), EMBER, M.Neon, false)
	-- The bowl in which the sigil burns
	tube(model, "Foot", 0.8, 0.5, CFrame.new(0, 0.4, -1.2), IRON, M.Metal, false)
	tube(model, "Bowl", 0.45, 1.6, CFrame.new(0, 1, -1.2), IRON, M.Metal, true)
	tube(model, "Stand", 0.4, 2, CFrame.new(0, 0.2, 0), STONE, M.Slate, true)
end

-- Stone with battlements, the last step of a wall
local MASONRY = Color3.fromRGB(122, 118, 114)
local function rampart(model, width)
	local share = width / WALL_WIDTH
	block(model, "Block", Vector3.new(width, WALL_HEIGHT, 2.4), CFrame.new(0, WALL_HEIGHT / 2, 0), MASONRY, M.Cobblestone, true).Transparency = 1
	block(model, "Body", Vector3.new(width, 10, 2.6), CFrame.new(0, 4.6, 0), MASONRY, M.Cobblestone, false)
	block(model, "Foot", Vector3.new(width, 1.6, 3.4), CFrame.new(0, 0.4, 0), STONE, M.Slate, false)
	block(model, "Ledge", Vector3.new(width, 0.5, 3.2), CFrame.new(0, 9.7, 0), STONE, M.Slate, false)
	for i = -1, 1 do
		block(model, "Merlon", Vector3.new(1.9 * share, 1.9, 1), CFrame.new(i * 3.45 * share, 10.9, -1), MASONRY, M.Cobblestone, false)
	end
	for _, side in { -1, 1 } do
		block(model, "Buttress", Vector3.new(1.2, 7.6, 0.9), CFrame.new(side * 3.2 * share, 3.6, -1.6) * CFrame.Angles(math.rad(5), 0, 0), STONE, M.Cobblestone, false)
	end
	block(model, "Band", Vector3.new(width, 0.35, 2.8), CFrame.new(0, 7.2, 0), IRON, M.Metal, false)
end

local function ironGate(model)
	for _, side in { -1, 1 } do
		block(model, "Post", Vector3.new(1.3, 11.4, 2.4), CFrame.new(4.55 * side, 5.3, 0), MASONRY, M.Cobblestone, true)
		block(model, "Cap", Vector3.new(1.7, 0.6, 2.8), CFrame.new(4.55 * side, 11.2, 0), STONE, M.Slate, false)
		local leaf = block(model, side < 0 and "Left" or "Right", Vector3.new(3.9, 8.3, 0.6), CFrame.new(1.95 * side, 4.15, 0), Color3.fromRGB(74, 74, 82), M.DiamondPlate, true)
		leaf.CastShadow = true
	end
	local above = Vector3.new(WALL_WIDTH, WALL_HEIGHT - 9, 1.6)
	block(model, "Block", above, CFrame.new(0, 9 + above.Y / 2, 0), WOOD, M.Wood, true).Transparency = 1
	block(model, "Beam", Vector3.new(10.4, 1.3, 2.2), CFrame.new(0, 9.1, 0), MASONRY, M.Cobblestone, true)
	for i = -1, 1 do
		block(model, "Merlon", Vector3.new(1.7, 1.3, 1), CFrame.new(i * 2.7, 10.4, -0.5), MASONRY, M.Cobblestone, false)
	end
end

-- A part of a piece that turns on its own (Base.client.luau). It turns around `at`
local function top(model, at)
	local turning = Instance.new("Model")
	turning.Name = "Top"
	turning.WorldPivot = at
	turning.Parent = model
	return turning
end

-- A hooded archer with a bow, standing on `at` and looking to -Z
local function archer(model, at)
	local body = top(model, at)
	local cloth, skin = Color3.fromRGB(62, 92, 62), Color3.fromRGB(222, 184, 146)
	for _, side in { -1, 1 } do
		block(body, "Leg", Vector3.new(0.55, 1.5, 0.6), at * CFrame.new(0.35 * side, 0.75, 0), Color3.fromRGB(74, 56, 42), M.Fabric, false)
	end
	block(body, "Coat", Vector3.new(1.5, 1.7, 0.9), at * CFrame.new(0, 2.3, 0), cloth, M.Fabric, false)
	block(body, "Belt", Vector3.new(1.56, 0.25, 0.96), at * CFrame.new(0, 1.7, 0), Color3.fromRGB(60, 40, 28), M.Leather, false)
	block(body, "Head", Vector3.new(0.95, 0.95, 0.95), at * CFrame.new(0, 3.6, 0), skin, M.SmoothPlastic, false).Shape = Enum.PartType.Ball
	block(body, "Hood", Vector3.new(1.15, 1.1, 0.9), at * CFrame.new(0, 3.72, 0.18), cloth:Lerp(Color3.new(), 0.25), M.Fabric, false)
	for _, side in { -1, 1 } do
		block(body, "Eye", Vector3.new(0.1, 0.14, 0.06), at * CFrame.new(0.18 * side, 3.62, -0.47), Color3.fromRGB(26, 22, 22), M.SmoothPlastic, false)
	end
	-- The left arm holds the bow, the right one the string
	block(body, "Arm", Vector3.new(0.4, 0.4, 1.5), at * CFrame.new(-0.8, 2.7, -0.8), cloth, M.Fabric, false)
	block(body, "Arm", Vector3.new(0.4, 0.4, 1), at * CFrame.new(0.75, 2.7, -0.3) * CFrame.Angles(0, 0.5, 0), cloth, M.Fabric, false)
	for _, side in { -1, 1 } do
		block(body, "Bow", Vector3.new(0.14, 1.35, 0.2), at * CFrame.new(-0.75, 2.7 + side * 0.62, -1.55 + 0.17) * CFrame.Angles(math.rad(16) * side, 0, 0), WOOD, M.Wood, false)
	end
	block(body, "Arrow", Vector3.new(0.07, 0.07, 1.8), at * CFrame.new(-0.62, 2.7, -0.95), Color3.fromRGB(206, 184, 140), M.Wood, false)
	block(body, "Quiver", Vector3.new(0.45, 1.3, 0.35), at * CFrame.new(0.3, 2.5, 0.6) * CFrame.Angles(0, 0, 0.3), Color3.fromRGB(96, 62, 40), M.Leather, false)
end

local function archerTower(model, _, level)
	local high = 9 + level * 1.5
	local stone = level >= 3
	local legs, legColor = stone and M.Cobblestone or M.Wood, stone and MASONRY or WOOD
	block(model, "Core", Vector3.new(4.6, high, 4.6), CFrame.new(0, high / 2, 0), legColor, legs, true).Transparency = stone and 0 or 1
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			block(model, "Leg", Vector3.new(0.7, high + (level >= 2 and 5.4 or 1.8), 0.7), CFrame.new(2.4 * x, (high + (level >= 2 and 5.4 or 1.8)) / 2, 2.4 * z), WOOD, M.Wood, false)
		end
	end
	if not stone then
		for _, side in { 0, 1, 2, 3 } do
			local face = CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, high / 2, -2.45)
			local slant = math.atan2(high - 1, 4.8)
			block(model, "Brace", Vector3.new(math.sqrt((high - 1) ^ 2 + 23), 0.35, 0.3), face * CFrame.Angles(0, 0, side % 2 == 0 and slant or -slant), WOOD, M.Wood, false)
		end
		-- A ladder up the back
		for i = 1, math.floor(high / 1.4) do
			block(model, "Rung", Vector3.new(1.6, 0.2, 0.2), CFrame.new(0, i * 1.4 - 0.6, 2.75), WOOD, M.Wood, false)
		end
	end
	block(model, "Floor", Vector3.new(6.2, 0.5, 6.2), CFrame.new(0, high, 0), WOOD, M.WoodPlanks, true)
	for side = 0, 3 do
		local rail = CFrame.Angles(0, side * math.pi / 2, 0)
		block(model, "Rail", Vector3.new(6.2, stone and 1.5 or 0.35, 0.35), rail * CFrame.new(0, high + (stone and 1 or 1.7), -2.9), stone and MASONRY or WOOD, stone and M.Cobblestone or M.Wood, false)
	end
	if level >= 2 then
		local peak = high + 5.4
		for side = 0, 3 do
			local slope = CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, peak + 0.9, -1.8) * CFrame.Angles(math.rad(-28), 0, 0)
			block(model, "Roof", Vector3.new(level >= 3 and 7 or 6.8, 0.3, 4), slope, level >= 3 and Color3.fromRGB(74, 82, 98) or STRAW, level >= 3 and M.Slate or M.Fabric, false)
		end
	end
	local stand = CFrame.new(0, high + 0.25, 0)
	if level >= 3 then
		archer(model, stand * CFrame.new(-1.3, 0, 0))
		archer(model, stand * CFrame.new(1.3, 0, 0))
		block(model, "Pennant", Vector3.new(0.1, 1.4, 2.2), CFrame.new(0, high + 8.6, 1.1), Color3.fromRGB(158, 34, 40), M.Fabric, false)
		block(model, "Pole", Vector3.new(0.2, 3.4, 0.2), CFrame.new(0, high + 7.6, 0), WOOD, M.Wood, false)
	else
		archer(model, stand)
	end
end

local function ballista(model, _, level)
	tube(model, "Base", 0.7, 5, CFrame.new(0, 0.35, 0), level >= 2 and MASONRY or WOOD, level >= 2 and M.Cobblestone or M.WoodPlanks, true)
	tube(model, "Hub", 1.9, 1.5, CFrame.new(0, 1.6, 0), WOOD, M.Wood, true)
	for i = 0, 3 do
		block(model, "Strut", Vector3.new(0.4, 2.4, 0.4), CFrame.Angles(0, math.pi / 4 + i * math.pi / 2, 0) * CFrame.new(0, 1.4, -1.2) * CFrame.Angles(math.rad(38), 0, 0), WOOD, M.Wood, false)
	end
	local at = CFrame.new(0, 3, 0)
	local body = top(model, at)
	local metal = level >= 3 and BRASS or IRON
	block(body, "Rail", Vector3.new(0.9, 0.6, 6.4), at * CFrame.new(0, 0.2, 0.3), WOOD, M.Wood, false)
	block(body, "Plate", Vector3.new(1.1, 0.3, 2), at * CFrame.new(0, 0.5, -1.9), metal, M.Metal, false)
	for _, side in { -1, 1 } do
		block(body, "Box", Vector3.new(0.9, 1.9, 0.9), at * CFrame.new(0.95 * side, 0.6, -2), metal, M.Metal, false)
		block(body, "Limb", Vector3.new(3, 0.35, 0.4), at * CFrame.new(2.5 * side, 0.6, -1.6) * CFrame.Angles(0, math.rad(-24) * side, 0), WOOD, M.Wood, false)
		block(body, "Tip", Vector3.new(0.4, 0.6, 0.5), at * CFrame.new(3.8 * side, 0.6, -1.05), metal, M.Metal, false)
		local from, to = Vector3.new(3.8 * side, 0.6, -1), Vector3.new(0, 0.6, 1.5)
		block(body, "String", Vector3.new(0.09, 0.09, (to - from).Magnitude), at * CFrame.lookAt((from + to) / 2, to), Color3.fromRGB(226, 214, 180), M.Fabric, false)
		tube(body, "Handle", 0.3, 1.5, at * CFrame.new(0.75 * side, 0.2, 2.7) * CFrame.Angles(0, 0, math.pi / 2), metal, M.Metal, false)
	end
	block(body, "Bolt", Vector3.new(0.26, 0.26, 5), at * CFrame.new(0, 0.65, -0.9), Color3.fromRGB(150, 110, 70), M.Wood, false)
	block(body, "BoltHead", Vector3.new(0.5, 0.5, 0.7), at * CFrame.new(0, 0.65, -3.5) * CFrame.Angles(0, 0, math.pi / 4), level >= 3 and EMBER or IRON, level >= 3 and M.Neon or M.Metal, false)
end

local function emberTrench(model)
	block(model, "Pit", Vector3.new(8, 0.5, 2.6), CFrame.new(0, 0.12, 0), Color3.fromRGB(44, 38, 36), M.Slate, false)
	for _, side in { -1, 1 } do
		block(model, "Edge", Vector3.new(8.4, 0.6, 0.4), CFrame.new(0, 0.25, 1.4 * side), STONE, M.Cobblestone, false)
		block(model, "End", Vector3.new(0.4, 0.6, 2.8), CFrame.new(4.1 * side, 0.25, 0), STONE, M.Cobblestone, false)
	end
	for i = -3, 3 do
		block(model, "Coal", Vector3.new(0.8, 0.5, 0.8), CFrame.new(i * 1.1, 0.4, (i % 2 - 0.5) * 0.9) * CFrame.Angles(i, i * 2, 0), Color3.fromRGB(52, 48, 50), M.Slate, false)
		block(model, "Bar", Vector3.new(0.14, 0.14, 2.8), CFrame.new(i * 1.1 + 0.4, 0.72, 0), IRON, M.Metal, false)
	end
end

local COPPER = Color3.fromRGB(202, 112, 66)
local GOLD = Color3.fromRGB(240, 186, 62)
local RED = Color3.fromRGB(158, 34, 40)

-- A long horn that lies in a wooden fork
local function warHorn(model)
	for _, x in { -1.3, 1.1 } do
		block(model, "Leg", Vector3.new(0.4, 3.6, 0.4), CFrame.new(x, 1.7, 0) * CFrame.Angles(0, 0, x * 0.06), WOOD, M.Wood, true)
		block(model, "Fork", Vector3.new(0.4, 0.4, 1.5), CFrame.new(x, 3.4, 0), WOOD, M.Wood, false)
	end
	block(model, "Foot", Vector3.new(3.8, 0.4, 1.6), CFrame.new(0, 0.2, 0), WOOD, M.Wood, true)
	local along = CFrame.new(0, 3.9, 0) * CFrame.Angles(0, 0, 0.16)
	for i, wide in { 0.34, 0.46, 0.62, 0.86, 1.2, 1.7 } do
		local ring = block(model, "Horn", Vector3.new(0.95, wide, wide), along * CFrame.new(-2.9 + i * 0.9, (i - 3) ^ 2 * 0.045, 0) * CFrame.Angles(0, 0, (i - 3) * 0.1), COPPER, M.Metal, false)
		ring.Shape = Enum.PartType.Cylinder
	end
	local mouth = block(model, "Lip", Vector3.new(0.2, 2.1, 2.1), along * CFrame.new(2.95, 0.42, 0) * CFrame.Angles(0, 0, 0.3), BRASS, M.Metal, false)
	mouth.Shape = Enum.PartType.Cylinder
	block(model, "Cloth", Vector3.new(1.3, 1.6, 0.1), CFrame.new(0, 2.7, -0.4), RED, M.Fabric, false)
end

local function stormRod(model)
	tube(model, "Stand", 0.6, 2.4, CFrame.new(0, 0.3, 0), STONE, M.Slate, true)
	for i = 0, 2 do
		block(model, "Strut", Vector3.new(0.3, 3.4, 0.3), CFrame.Angles(0, i * math.pi * 2 / 3, 0) * CFrame.new(0, 1.7, -0.9) * CFrame.Angles(math.rad(24), 0, 0), WOOD, M.Wood, false)
	end
	tube(model, "Mast", 9.6, 0.42, CFrame.new(0, 5.2, 0), COPPER, M.Metal, true)
	for i = 0, 4 do
		tube(model, "Coil", 0.2, 1.3 - i * 0.12, CFrame.new(0, 5.4 + i * 0.62, 0), i % 2 == 0 and COPPER or BRASS, M.Metal, false)
	end
	for i = 0, 2 do
		block(model, "Fork", Vector3.new(0.18, 1.7, 0.18), CFrame.Angles(0, i * math.pi * 2 / 3, 0) * CFrame.new(0, 10.3, -0.55) * CFrame.Angles(math.rad(-24), 0, 0), COPPER, M.Metal, false)
	end
	local orb = block(model, "Orb", Vector3.new(0.95, 0.95, 0.95), CFrame.new(0, 10.9, 0), Color3.fromRGB(140, 220, 255), M.Neon, false)
	orb.Shape = Enum.PartType.Ball
	local glow = Instance.new("PointLight")
	glow.Color = orb.Color
	glow.Range = 12
	glow.Parent = orb
end

local function springboard(model)
	block(model, "Base", Vector3.new(4.2, 0.4, 4.6), CFrame.new(0, 0.2, 0), WOOD, M.WoodPlanks, true)
	for _, x in { -1.3, 1.3 } do
		for i = 0, 2 do
			tube(model, "Spring", 0.14, 0.95, CFrame.new(x, 0.5 + i * 0.24, 0.9) * CFrame.Angles(0.14, 0, 0), IRON, M.Metal, false)
		end
	end
	block(model, "Hinge", Vector3.new(4, 0.4, 0.4), CFrame.new(0, 0.55, -1.9), IRON, M.Metal, false)
	local board = top(model, CFrame.new(0, 0.6, -1.9))
	board.Name = "Plate"
	block(board, "Board", Vector3.new(3.8, 0.3, 4.2), CFrame.new(0, 0.95, 0.2) * CFrame.Angles(math.rad(-10), 0, 0), WOOD, M.WoodPlanks, true)
	block(board, "Edge", Vector3.new(3.9, 0.36, 0.3), CFrame.new(0, 1.32, 2.2) * CFrame.Angles(math.rad(-10), 0, 0), IRON, M.Metal, false)
	for _, side in { -1, 1 } do
		block(board, "Arrow", Vector3.new(1.5, 0.08, 0.4), CFrame.new(0.5 * side, 1.13, 0.1) * CFrame.Angles(math.rad(-10), math.rad(40) * -side, 0), EMBER, M.Neon, false)
	end
end

local function rooster(model)
	tube(model, "Stand", 0.6, 2.2, CFrame.new(0, 0.3, 0), STONE, M.Slate, true)
	tube(model, "Pole", 7.6, 0.34, CFrame.new(0, 4, 0), IRON, M.Metal, true)
	block(model, "Cross", Vector3.new(3, 0.18, 0.18), CFrame.new(0, 6.2, 0), IRON, M.Metal, false)
	block(model, "Cross", Vector3.new(0.18, 0.18, 3), CFrame.new(0, 6.2, 0), IRON, M.Metal, false)
	for i = 0, 3 do
		block(model, "Tip", Vector3.new(0.36, 0.36, 0.36), CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 6.2, -1.6) * CFrame.Angles(0.8, 0, 0.8), BRASS, M.Metal, false)
	end
	local at = CFrame.new(0, 7.9, 0)
	local bird = top(model, at) -- looks to -Z
	block(bird, "Arrow", Vector3.new(0.2, 0.24, 4.6), at * CFrame.new(0, -0.1, 0), BRASS, M.Metal, false)
	block(bird, "Head", Vector3.new(0.22, 0.8, 0.8), at * CFrame.new(0, -0.1, -2.5) * CFrame.Angles(math.pi / 4, 0, 0), GOLD, M.Metal, false)
	block(bird, "Body", Vector3.new(0.5, 1.3, 1.8), at * CFrame.new(0, 0.9, 0) * CFrame.Angles(0.2, 0, 0), COPPER, M.Metal, false)
	block(bird, "Neck", Vector3.new(0.44, 1.5, 0.8), at * CFrame.new(0, 1.8, -0.75) * CFrame.Angles(0.25, 0, 0), COPPER, M.Metal, false)
	block(bird, "Beak", Vector3.new(0.2, 0.26, 0.55), at * CFrame.new(0, 2.25, -1.35), GOLD, M.Metal, false)
	block(bird, "Comb", Vector3.new(0.16, 0.6, 0.9), at * CFrame.new(0, 2.75, -0.8), RED, M.SmoothPlastic, false)
	for i = 0, 3 do
		block(bird, "Tail", Vector3.new(0.14, 1.9, 0.44), at * CFrame.new(0, 1.7 - i * 0.24, 1.1 + i * 0.16) * CFrame.Angles(0.35 + i * 0.32, 0, 0), i % 2 == 0 and COPPER or GOLD, M.Metal, false)
	end
end

local function feastTable(model)
	block(model, "Table", Vector3.new(9, 0.4, 3.4), CFrame.new(0, 2.9, 0), WOOD, M.WoodPlanks, true)
	block(model, "Runner", Vector3.new(9.1, 0.08, 1.2), CFrame.new(0, 3.14, 0), RED, M.Fabric, false)
	for _, x in { -3.6, 3.6 } do
		block(model, "Leg", Vector3.new(0.5, 2.8, 2.6), CFrame.new(x, 1.4, 0), WOOD, M.Wood, true)
		block(model, "Trim", Vector3.new(0.6, 0.3, 2.8), CFrame.new(x, 2.5, 0), GOLD, M.Metal, false)
	end
	for _, z in { -2.8, 2.8 } do
		block(model, "Bench", Vector3.new(8, 0.35, 1.1), CFrame.new(0, 1.6, z), WOOD, M.WoodPlanks, true)
		for _, x in { -3, 3 } do
			block(model, "BenchLeg", Vector3.new(0.4, 1.5, 0.9), CFrame.new(x, 0.75, z), WOOD, M.Wood, false)
		end
	end
	for i = -2, 2 do -- a golden cup for each of the five
		local at = CFrame.new(i * 1.75, 3.2, i % 2 == 0 and 1.1 or -1.1)
		tube(model, "Cup", 0.5, 0.5, at * CFrame.new(0, 0.5, 0), GOLD, M.Metal, false)
		tube(model, "Stem", 0.4, 0.14, at * CFrame.new(0, 0.15, 0), GOLD, M.Metal, false)
	end
	tube(model, "Plate", 0.12, 2, CFrame.new(0, 3.24, 0), GOLD, M.Metal, false)
	block(model, "Roast", Vector3.new(1.3, 0.9, 0.9), CFrame.new(0, 3.7, 0), Color3.fromRGB(166, 92, 46), M.SmoothPlastic, false).Shape = Enum.PartType.Ball
	for _, x in { -2.4, 2.4 } do
		tube(model, "Candle", 0.9, 0.22, CFrame.new(x, 3.6, 0), Color3.fromRGB(236, 226, 200), M.SmoothPlastic, false)
		block(model, "Wick", Vector3.new(0.18, 0.34, 0.18), CFrame.new(x, 4.2, 0), EMBER, M.Neon, false)
	end
end

local function musicBox(model)
	block(model, "Foot", Vector3.new(3.4, 0.5, 2.8), CFrame.new(0, 0.25, 0), WOOD, M.Wood, true)
	block(model, "Box", Vector3.new(3, 2, 2.4), CFrame.new(0, 1.5, 0), Color3.fromRGB(110, 44, 48), M.Wood, true)
	for _, y in { 0.65, 2.4 } do
		block(model, "Rim", Vector3.new(3.14, 0.2, 2.54), CFrame.new(0, y, 0), GOLD, M.Metal, false)
	end
	for _, x in { -1, 0, 1 } do
		tube(model, "Pipe", 1.5 + (x == 0 and 0.7 or 0), 0.4, CFrame.new(x * 0.8, 3.2 + (x == 0 and 0.35 or 0), 0.7), GOLD, M.Metal, false)
	end
	local sun = tube(model, "Sun", 0.12, 1.1, CFrame.new(0, 1.5, -1.24) * CFrame.Angles(math.pi / 2, 0, 0), GOLD, M.Metal, false)
	sun.Name = "Sun"
	local wheel = top(model, CFrame.new(1.65, 1.5, 0))
	wheel.Name = "Crank"
	block(wheel, "Axle", Vector3.new(0.6, 0.2, 0.2), CFrame.new(1.7, 1.5, 0), IRON, M.Metal, false)
	block(wheel, "Arm", Vector3.new(0.16, 1.1, 0.2), CFrame.new(1.95, 1.9, 0), GOLD, M.Metal, false)
	block(wheel, "Knob", Vector3.new(0.6, 0.26, 0.26), CFrame.new(2.2, 2.4, 0), WOOD, M.Wood, false)
	local dancer = top(model, CFrame.new(0, 2.5, -0.4))
	dancer.Name = "Dancer"
	block(dancer, "Skirt", Vector3.new(0.9, 0.7, 0.9), CFrame.new(0, 2.9, -0.4), Color3.fromRGB(240, 226, 190), M.Fabric, false).Shape = Enum.PartType.Ball
	tube(dancer, "Waist", 0.6, 0.34, CFrame.new(0, 3.4, -0.4), GOLD, M.Metal, false)
	block(dancer, "Arms", Vector3.new(1, 0.12, 0.12), CFrame.new(0, 3.6, -0.4) * CFrame.Angles(0, 0, 0.4), GOLD, M.Metal, false)
	block(dancer, "Head", Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 3.9, -0.4), GOLD, M.Metal, false).Shape = Enum.PartType.Ball
end

-- A clockwork knight. The whole of it turns, and its arm with the hammer swings (Contraptions.client.luau)
local function ironKnight(model)
	tube(model, "Stand", 0.8, 5, CFrame.new(0, 0.4, 0), STONE, M.Cobblestone, true)
	tube(model, "Ring", 0.2, 5.2, CFrame.new(0, 0.8, 0), GOLD, M.Metal, false)
	local steel = Color3.fromRGB(150, 158, 172)
	local at = CFrame.new(0, 0.9, 0)
	local body = top(model, at)
	block(model, "Core", Vector3.new(2.6, 7, 2), CFrame.new(0, 4.2, 0), steel, M.Metal, true).Transparency = 1
	for _, side in { -1, 1 } do
		block(body, "Foot", Vector3.new(1, 0.5, 1.6), at * CFrame.new(0.75 * side, 0.25, -0.2), IRON, M.Metal, false)
		block(body, "Leg", Vector3.new(0.9, 2.2, 1), at * CFrame.new(0.75 * side, 1.5, 0), steel, M.Metal, false)
		block(body, "Knee", Vector3.new(1.05, 0.5, 1.2), at * CFrame.new(0.75 * side, 1.7, -0.08), GOLD, M.Metal, false)
		block(body, "Shoulder", Vector3.new(1.5, 1.5, 1.5), at * CFrame.new(1.7 * side, 5, 0), steel, M.Metal, false).Shape = Enum.PartType.Ball
	end
	block(body, "Skirt", Vector3.new(2.7, 1, 1.7), at * CFrame.new(0, 2.8, 0), RED, M.Fabric, false)
	block(body, "Chest", Vector3.new(2.7, 2.4, 1.8), at * CFrame.new(0, 4.4, 0), steel, M.Metal, false)
	block(body, "Belt", Vector3.new(2.8, 0.35, 1.9), at * CFrame.new(0, 3.3, 0), GOLD, M.Metal, false)
	tube(body, "Heart", 0.16, 1.2, at * CFrame.new(0, 4.5, -0.94) * CFrame.Angles(math.pi / 2, 0, 0), GOLD, M.Metal, false)
	tube(body, "Glow", 0.2, 0.7, at * CFrame.new(0, 4.5, -0.96) * CFrame.Angles(math.pi / 2, 0, 0), EMBER, M.Neon, false)
	tube(body, "Helm", 1.5, 1.5, at * CFrame.new(0, 6.4, 0), steel, M.Metal, false)
	tube(body, "HelmTop", 0.3, 1.1, at * CFrame.new(0, 7.2, 0), steel, M.Metal, false)
	block(body, "Slit", Vector3.new(1, 0.2, 0.3), at * CFrame.new(0, 6.6, -0.64), EMBER, M.Neon, false)
	block(body, "Plume", Vector3.new(0.3, 0.9, 1.5), at * CFrame.new(0, 7.7, 0.2), RED, M.Fabric, false)
	block(body, "LeftArm", Vector3.new(0.8, 2.6, 0.9), at * CFrame.new(-1.9, 3.7, 0), steel, M.Metal, false)
	tube(body, "Shield", 0.3, 2.8, at * CFrame.new(-2, 3.4, -0.8) * CFrame.Angles(math.pi / 2, 0, 0), RED, M.Metal, false)
	tube(body, "Boss", 0.34, 1, at * CFrame.new(-2, 3.4, -0.84) * CFrame.Angles(math.pi / 2, 0, 0), GOLD, M.Metal, false)
	block(body, "Key", Vector3.new(0.3, 1.1, 0.3), at * CFrame.new(0, 4.6, 1.3), GOLD, M.Metal, false)
	block(body, "Key", Vector3.new(1.5, 0.5, 0.2), at * CFrame.new(0, 4.6, 1.6), GOLD, M.Metal, false)
	-- The arm hangs from the shoulder
	local arm = Instance.new("Model")
	arm.Name = "Arm"
	arm.WorldPivot = at * CFrame.new(1.9, 4.9, 0)
	arm.Parent = body
	block(arm, "Upper", Vector3.new(0.8, 2.6, 0.9), at * CFrame.new(1.9, 3.7, 0), steel, M.Metal, false)
	block(arm, "Fist", Vector3.new(0.9, 0.7, 1), at * CFrame.new(1.9, 2.3, 0), IRON, M.Metal, false)
	block(arm, "Shaft", Vector3.new(0.3, 0.3, 4.6), at * CFrame.new(1.9, 2.3, -1.6), WOOD, M.Wood, false)
	block(arm, "Hammer", Vector3.new(1.3, 2.2, 1.3), at * CFrame.new(1.9, 2.3, -3.9), IRON, M.Metal, false)
	block(arm, "Band", Vector3.new(1.4, 0.3, 1.4), at * CFrame.new(1.9, 3, -3.9), GOLD, M.Metal, false)
	block(arm, "Band", Vector3.new(1.4, 0.3, 1.4), at * CFrame.new(1.9, 1.6, -3.9), GOLD, M.Metal, false)
end

-- The house from outside. Every level stands on the same ground, so an upgrade always fits
local HOUSE_WIDTH, HOUSE_DEPTH = 14, 12
local HOUSES = {
	{ High = 7.5, Rise = 5, Wall = Color3.fromRGB(112, 80, 52), WallM = M.WoodPlanks, Roof = Color3.fromRGB(168, 136, 76), RoofM = M.Fabric },
	{ High = 8.5, Rise = 6, Wall = Color3.fromRGB(196, 178, 146), WallM = M.Plaster, Roof = Color3.fromRGB(150, 118, 66), RoofM = M.Fabric },
	{ High = 13.5, Rise = 6.5, Wall = Color3.fromRGB(196, 178, 146), WallM = M.Plaster, Roof = Color3.fromRGB(74, 82, 98), RoofM = M.Slate },
	{ High = 15, Rise = 7.5, Wall = Color3.fromRGB(128, 122, 116), WallM = M.Cobblestone, Roof = Color3.fromRGB(110, 48, 44), RoofM = M.Slate },
}

local function pane(model, cframe)
	block(model, "Pane", Vector3.new(1.9, 2.1, 0.16), cframe, Color3.fromRGB(255, 206, 112), M.Neon, false)
	block(model, "Frame", Vector3.new(2.4, 0.25, 0.3), cframe * CFrame.new(0, 1.15, 0), WOOD, M.Wood, false)
	block(model, "Frame", Vector3.new(2.6, 0.3, 0.6), cframe * CFrame.new(0, -1.2, 0), WOOD, M.Wood, false)
	block(model, "Frame", Vector3.new(0.16, 2.2, 0.24), cframe, WOOD, M.Wood, false)
end

local function home(model, _, level)
	local look = HOUSES[level]
	local dark = Color3.fromRGB(62, 44, 32)
	local wide, deep, high = HOUSE_WIDTH - 2, HOUSE_DEPTH - 2, look.High
	local front = -deep / 2
	block(model, "Foot", Vector3.new(wide + 0.8, 1.6, deep + 0.8), CFrame.new(0, 0.2, 0), STONE, M.Cobblestone, true)
	block(model, "Walls", Vector3.new(wide, high - 0.6, deep), CFrame.new(0, high / 2 + 0.3, 0), look.Wall, look.WallM, true)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			block(model, "Corner", Vector3.new(0.7, high, 0.7), CFrame.new(x * wide / 2, high / 2, z * deep / 2), level == 4 and STONE or dark, level == 4 and M.Slate or M.Wood, false)
		end
	end
	-- The upper floor
	if level >= 3 then
		block(model, "Stone", Vector3.new(wide + 0.3, 6.6, deep + 0.3), CFrame.new(0, 3.6, 0), MASONRY, M.Cobblestone, true)
		block(model, "Beam", Vector3.new(wide + 0.9, 0.6, deep + 0.9), CFrame.new(0, 7.1, 0), dark, M.Wood, false)
		for _, x in { -3.4, 3.4 } do
			pane(model, CFrame.new(x, 10.3, front - 0.05))
			pane(model, CFrame.new(x, 10.3, -front + 0.05))
		end
	elseif level == 2 then
		block(model, "Beam", Vector3.new(wide + 0.3, 0.45, deep + 0.3), CFrame.new(0, 6.6, 0), dark, M.Wood, false)
	end
	-- Roof with its two gables
	local over, thick = 1.2, 0.5
	local angle = math.atan2(look.Rise, wide / 2)
	local slope = math.sqrt(look.Rise ^ 2 + (wide / 2) ^ 2) + over
	for _, side in { -1, 1 } do
		local tilt = CFrame.new(0, high + look.Rise, 0) * CFrame.Angles(0, 0, -side * angle)
		block(model, "Roof", Vector3.new(slope, thick, deep + 2), tilt * CFrame.new(side * slope / 2, thick / 2, 0), look.Roof, look.RoofM, true)
		for _, z in { -1, 1 } do
			local gable = Instance.new("WedgePart")
			gable.Name = "Gable"
			gable.Size = Vector3.new(0.6, look.Rise, wide / 2)
			gable.CFrame = CFrame.new(side * wide / 4, high + look.Rise / 2, z * (deep / 2 - 0.3)) * CFrame.Angles(0, -side * math.pi / 2, 0)
			gable.Color, gable.Material = look.Wall, look.WallM
			gable.Anchored, gable.CanCollide, gable.CanQuery, gable.CanTouch = true, false, false, false
			gable.Parent = model
		end
	end
	block(model, "Ridge", Vector3.new(0.7, 0.6, deep + 2.2), CFrame.new(0, high + look.Rise + 0.45, 0), dark, M.Wood, false)
	-- Door, step and lamp
	block(model, "Door", Vector3.new(3.2, 6, 0.4), CFrame.new(0, 3.9, front - 0.15), Color3.fromRGB(104, 66, 40), M.WoodPlanks, false)
	block(model, "DoorBeam", Vector3.new(4.4, 0.6, 0.8), CFrame.new(0, 7.1, front - 0.2), dark, M.Wood, false)
	for _, side in { -1, 1 } do
		block(model, "DoorPost", Vector3.new(0.5, 6.4, 0.7), CFrame.new(1.85 * side, 4, front - 0.2), dark, M.Wood, false)
	end
	for _, y in { 2.4, 5.4 } do
		block(model, "Band", Vector3.new(3, 0.3, 0.5), CFrame.new(0, y, front - 0.17), IRON, M.Metal, false)
	end
	block(model, "Knob", Vector3.new(0.35, 0.35, 0.35), CFrame.new(1.1, 3.8, front - 0.45), BRASS, M.Metal, false).Shape = Enum.PartType.Ball
	block(model, "Step", Vector3.new(4.6, 0.7, 1.4), CFrame.new(0, 0.35, front - 1.1), STONE, M.Slate, true)
	local lamp = block(model, "Lamp", Vector3.new(0.6, 0.8, 0.6), CFrame.new(2.7, 6, front - 0.7), Color3.fromRGB(255, 196, 110), M.Neon, false)
	local shine = Instance.new("PointLight")
	shine.Color, shine.Range, shine.Brightness = Color3.fromRGB(255, 190, 110), 16, 1.2
	shine.Parent = lamp
	for _, x in { -4, 4 } do
		pane(model, CFrame.new(x, 4.4, front - (level >= 3 and 0.2 or 0.05)))
	end
	pane(model, CFrame.new(wide / 2 + (level >= 3 and 0.2 or 0.05), 4.4, 0) * CFrame.Angles(0, math.pi / 2, 0))
	-- A chimney that smokes
	local tall = high + look.Rise + 1.5
	block(model, "Chimney", Vector3.new(2, tall, 2), CFrame.new(-wide / 2 - 0.2, tall / 2, 1.5), MASONRY, M.Cobblestone, false)
	local mouth = block(model, "ChimneyTop", Vector3.new(2.4, 0.5, 2.4), CFrame.new(-wide / 2 - 0.2, tall, 1.5), STONE, M.Slate, false)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(190, 186, 182))
	smoke.Size = NumberSequence.new(1, 4)
	smoke.Transparency = NumberSequence.new(0.6, 1)
	smoke.Lifetime = NumberRange.new(3, 5)
	smoke.Speed = NumberRange.new(2, 3.5)
	smoke.Rate = 5
	smoke.Parent = mouth
	if level >= 2 then
		for _, x in { -4, 4 } do -- flower boxes
			block(model, "Box", Vector3.new(2.4, 0.6, 0.7), CFrame.new(x, 2.8, front - 0.6), WOOD, M.Wood, false)
			for i = -1, 1 do
				block(model, "Flower", Vector3.new(0.5, 0.5, 0.5), CFrame.new(x + i * 0.7, 3.3, front - 0.6), i == 0 and Color3.fromRGB(226, 190, 80) or Color3.fromRGB(196, 74, 78), M.Grass, false).Shape = Enum.PartType.Ball
			end
		end
	end
	if level == 4 then
		-- A round corner tower and two banners
		tube(model, "Tower", 21, 4.4, CFrame.new(wide / 2 - 0.4, 10.5, -front - 0.4), MASONRY, M.Cobblestone, true)
		tube(model, "TowerRing", 0.8, 5.2, CFrame.new(wide / 2 - 0.4, 20.6, -front - 0.4), STONE, M.Slate, false)
		for i = 0, 5 do
			block(model, "Merlon", Vector3.new(1.3, 1.5, 0.7), CFrame.new(wide / 2 - 0.4, 21.6, -front - 0.4) * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.new(0, 0, -2.2), MASONRY, M.Cobblestone, false)
		end
		for _, side in { -1, 1 } do
			block(model, "Cloth", Vector3.new(1.5, 5, 0.12), CFrame.new(1.3 * side * 0 + side * 5.4, 10.6, front - 0.5), Color3.fromRGB(158, 34, 40), M.Fabric, false)
		end
		block(model, "Pennant", Vector3.new(0.1, 1.6, 2.6), CFrame.new(wide / 2 - 0.4, 25.4, -front + 0.9), Color3.fromRGB(158, 34, 40), M.Fabric, false)
		block(model, "Pole", Vector3.new(0.25, 6, 0.25), CFrame.new(wide / 2 - 0.4, 23.6, -front - 0.4), WOOD, M.Wood, false)
	end
end

-- A web between six stakes, low over the ground
local function webSnare(model)
	local stakeColor = Color3.fromRGB(118, 86, 58)
	local webColor = Color3.fromRGB(242, 245, 250)
	local stakeRadius = 3.35
	local centerY = 0.22
	local edgeY = 0.74
	local step = math.pi / 3
	local centerPos = Vector3.new(0, centerY, 0)

	local function strand(name, p1, p2)
		local len = (p2 - p1).Magnitude
		local mid = (p1 + p2) * 0.5
		block(model, name, Vector3.new(0.11, 0.11, len), CFrame.lookAt(mid, p2), webColor, Enum.Material.SmoothPlastic, false)
	end

	-- Stakes and spokes
	for i = 1, 6 do
		local angle = (i - 1) * step
		local sx = math.cos(angle) * stakeRadius
		local sz = math.sin(angle) * stakeRadius
		local stakeCF = CFrame.new(sx, 0.5, sz) * CFrame.Angles(0, -angle, 0)
		block(model, "Stake" .. i, Vector3.new(0.24, 1, 0.24), stakeCF, stakeColor, Enum.Material.Wood, false)
		strand("Spoke" .. i, centerPos, Vector3.new(sx, edgeY, sz))
	end

	-- Two concentric web rings
	for rIndex, frac in { 0.42, 0.78 } do
		local r = stakeRadius * frac
		local y = centerY + (edgeY - centerY) * frac
		for i = 1, 6 do
			local a1 = (i - 1) * step
			local a2 = i * step
			local p1 = Vector3.new(math.cos(a1) * r, y, math.sin(a1) * r)
			local p2 = Vector3.new(math.cos(a2) * r, y, math.sin(a2) * r)
			strand("Ring" .. rIndex .. "_" .. i, p1, p2)
		end
	end
end

-- A small gargoyle of stone on a block
local function watcher(model)
	block(model, "Base", Vector3.new(3.2, 1, 3.2), CFrame.new(0, 0.5, 0), STONE, Enum.Material.Slate, true)
	block(model, "Rim", Vector3.new(3.5, 0.3, 3.5), CFrame.new(0, 1.1, 0), Color3.fromRGB(196, 152, 62), Enum.Material.Metal, false)
	for _, source in ReplicatedStorage:WaitForChild("Models"):WaitForChild("Gargoyle"):GetChildren() do
		local part = source:Clone()
		part.Size *= 0.75
		part.CFrame = CFrame.new(0, 1.25, 0) * (source.CFrame.Rotation + source.CFrame.Position * 0.75)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Parent = model
	end
	for _, x in { -1.45, 1.45 } do
		block(model, "Flame", Vector3.new(0.35, 0.5, 0.35), CFrame.new(x, 1.45, -1.45), EMBER, Enum.Material.Neon, false)
	end
end

-- Width runs left to right, Depth front to back. Wall: joins other walls end to end
local PIECES = {
	Home = { Width = HOUSE_WIDTH, Depth = HOUSE_DEPTH + 1.6, Make = home },
	ArcherTower = { Width = 6.2, Depth = 6.2, Make = archerTower },
	Ballista = { Width = 5.4, Depth = 5.4, Make = ballista },
	EmberTrench = { Width = 8.4, Depth = 3.2, Make = emberTrench },
	Rampart = { Width = 10.4, Depth = 3.2, Wall = true, Make = rampart },
	IronGate = { Width = 10.4, Depth = 2.4, Wall = true, Make = ironGate },
	WarHorn = { Width = 4.4, Depth = 2.2, Make = warHorn },
	StormRod = { Width = 2.6, Depth = 2.6, Make = stormRod },
	Watcher = { Width = 3.6, Depth = 3.6, Make = watcher },
	Springboard = { Width = 4.4, Depth = 4.8, Make = springboard },
	Rooster = { Width = 2.6, Depth = 2.6, Make = rooster },
	FeastTable = { Width = 9.4, Depth = 7, Make = feastTable },
	MusicBox = { Width = 3.8, Depth = 3.2, Make = musicBox },
	IronKnight = { Width = 5.4, Depth = 5.4, Make = ironKnight },
	TorchStake = { Width = 1, Depth = 1, Make = torchStake },
	Snare = { Width = 3.2, Depth = 3.2, Make = single("Snare", 3.3, 2.4, 3.3, false) },
	Palisade = { Width = 10.4, Depth = 2.2, Wall = true, Make = wall("Palisade", 10.44, 8.36, 2.4, 0.4) },
	Gate = { Width = 10.4, Depth = 1.6, Wall = true, Make = gate },
	StrongWall = { Width = 10.4, Depth = 3, Wall = true, Make = wall("StrongWall", 10.8, 9.4, 3.2, 0.3) },
	Spikes = { Width = 8, Depth = 3, Make = single("Spikes", 8, 3.6, 3.2, true, 0.1) },
	Trap = { Width = 3.6, Depth = 3.6, Make = single("Trap", 3.8, 0.79, 3.8, false) },
	WebSnare = { Width = 7, Depth = 7, Make = webSnare },
	FarmPlot = { Width = 6.6, Depth = 5.4, Make = single("FarmPlot", 6.82, 1.56, 5.64, true) },
	BedStraw = { Width = 4, Depth = 6, Make = single("StrawBed", 3.98, 2.43, 5.95, true) },
	BedWood = { Width = 3.6, Depth = 5.6, Make = single("Bed", 3.42, 4.2, 5.42, true) },
	BedGood = { Width = 4.2, Depth = 6.4, Make = single("Bed", 4.01, 4.93, 6.36, true) },
	BedRoyal = { Width = 5, Depth = 7.6, Make = single("Bed", 4.78, 5.88, 7.59, true) },
	Larder = { Width = 4.6, Depth = 2.2, Make = single("Larder", 4.5, 6, 2, true) },
	Sundial = { Width = 3, Depth = 3, Make = single("Sundial", 2.95, 3.8, 2.94, true) },
	Brazier = { Width = 3, Depth = 3, Make = single("FireBasket", 2.9, 5.2, 2.9, true) },
	Kiln = { Width = 7.2, Depth = 6.4, Make = single("Kiln", 7.4, 4.9, 6.5, true) },
	SwiftStone = { Width = 5.2, Depth = 5.2, Make = swiftStone },
	Waystone = { Width = 6, Depth = 6, Make = single("Waystone", 6.8, 8.5, 6.8, true, 0.1) },
	AlarmBell = { Width = 2.6, Depth = 1.4, Make = alarmBell },
	StrawMan = { Width = 3.4, Depth = 1.6, Make = strawMan },
	SmokePot = { Width = 1.8, Depth = 1.8, Make = smokePot },
	PowderKeg = { Width = 2.6, Depth = 2.6, Make = powderKeg },
	Banner = { Width = 3.6, Depth = 3.6, Make = banner },
	Mine = { Width = 7, Depth = 7, Make = single("Mine", 7, 8.5, 6.9, true) },
}

-- A new model standing on its bottom centre, facing -Z. width: only for walls. level: for what can be upgraded
function Building.make(id, width, level)
	local model = Instance.new("Model")
	model.Name = id
	model:SetAttribute("Piece", id)
	model:SetAttribute("Width", width)
	model:SetAttribute("Level", level)
	PIECES[id].Make(model, width or PIECES[id].Width, level or 1)
	model.WorldPivot = CFrame.identity
	return model
end

function Building.isPiece(id)
	return PIECES[id] ~= nil
end

function Building.isWall(id)
	return PIECES[id].Wall == true
end

function Building.size(id)
	return PIECES[id].Width, PIECES[id].Depth
end

-- Walls that the light has moved are not all equally wide
local function widthOf(model, piece)
	return model:GetAttribute("Width") or piece.Width
end

-- Room ------------------------------------------------------------------------------

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }

local function onGround(position)
	local hit = workspace:Raycast(Vector3.new(position.X, 120, position.Z), Vector3.new(0, -240, 0), groundParams)
	return Vector3.new(position.X, hit and hit.Position.Y or 0, position.Z)
end

function Building.groundY(position)
	return onGround(position).Y
end

local function flat(vector)
	return Vector2.new(vector.X, vector.Z)
end

-- Do two rectangles on the ground overlap? Walls count shorter, so that their ends may touch
local function overlaps(a, pieceA, b, pieceB, wideB)
	local function halves(piece, wide)
		return ((wide or piece.Width) - (piece.Wall and 3 or 0.2)) / 2, (piece.Depth - 0.2) / 2
	end
	local widthA, depthA = halves(pieceA)
	local widthB, depthB = halves(pieceB, wideB)
	local rightA, backA = flat(a.RightVector), flat(a.ZVector)
	local rightB, backB = flat(b.RightVector), flat(b.ZVector)
	local between = flat(b.Position - a.Position)
	for _, axis in { rightA, backA, rightB, backB } do
		local reach = widthA * math.abs(axis:Dot(rightA))
			+ depthA * math.abs(axis:Dot(backA))
			+ widthB * math.abs(axis:Dot(rightB))
			+ depthB * math.abs(axis:Dot(backB))
		if math.abs(between:Dot(axis)) >= reach then
			return false
		end
	end
	return true
end

local function snapToWalls(built, piece, position, facing)
	local best, nearest = position, SNAP
	for _, other in built:GetChildren() do
		local otherPiece = PIECES[other:GetAttribute("Piece")]
		if otherPiece and otherPiece.Wall then
			local at = other:GetPivot()
			for _, side in { -1, 1 } do
				local joint = at.Position + at.RightVector * (side * widthOf(other, otherPiece) / 2)
				for _, mine in { -1, 1 } do
					local centre = joint + facing.RightVector * (mine * piece.Width / 2)
					local distance = (flat(centre) - flat(position)).Magnitude
					if distance < nearest then
						best, nearest = centre, distance
					end
				end
			end
		end
	end
	return best
end

local roomParams = OverlapParams.new()
roomParams.FilterType = Enum.RaycastFilterType.Include
roomParams.RespectCanCollide = true

local function blocked(cframe, piece, wide, obstacles)
	if not obstacles then
		obstacles = {}
		for _, name in { "World", "Resources", "Children", "Houses" } do
			table.insert(obstacles, workspace:FindFirstChild(name))
		end
	end
	roomParams.FilterDescendantsInstances = obstacles
	-- Only the middle of a wall needs room, so it can close a gap between stones
	local width = (wide or piece.Width) * (piece.Wall and 0.45 or 0.9)
	local size = Vector3.new(width, 4.5, piece.Depth * 0.9)
	return #workspace:GetPartBoundsInBox(cframe * CFrame.new(0, 3.2, 0), size, roomParams) > 0
end

-- For pieces that the light moves. Trees do not count: they fall. Walls may run through the ruins of
-- the keep, because those move on with the next level and would leave a gap
function Building.stuck(id, cframe, width)
	local obstacles = { workspace:FindFirstChild("Children"), workspace:FindFirstChild("Houses") }
	for _, place in workspace.World:GetChildren() do
		if place.Name ~= "Keep" or not PIECES[id].Wall then
			table.insert(obstacles, place)
		end
	end
	return blocked(cframe, PIECES[id], width, obstacles)
end

-- Does it touch this other piece?
function Building.touches(id, cframe, other)
	local otherPiece = PIECES[other:GetAttribute("Piece")]
	return overlaps(cframe, PIECES[id], other:GetPivot(), otherPiece, widthOf(other, otherPiece))
end

-- Where a piece would stand, if that is allowed, and why not
function Building.find(id, position, turn)
	local piece = PIECES[id]
	local facing = CFrame.Angles(0, turn, 0)
	local built = workspace:FindFirstChild("Built")
	if piece.Wall and built then
		position = snapToWalls(built, piece, position, facing)
	end
	local ground = onGround(position)
	local cframe = CFrame.new(ground) * facing

	local fromBeacon = flat(ground).Magnitude
	if fromBeacon < BEACON_GAP then
		return cframe, false, "Too close to the fire"
	elseif fromBeacon > (ReplicatedStorage.RunState:GetAttribute("WorldRadius") or 0) then
		return cframe, false, "Too far out in the dark"
	end
	if built then
		for _, other in built:GetChildren() do
			local otherPiece = PIECES[other:GetAttribute("Piece")]
			if otherPiece and overlaps(cframe, piece, other:GetPivot(), otherPiece, widthOf(other, otherPiece)) then
				return cframe, false, "Something stands here"
			end
		end
	end
	if blocked(cframe, piece) then
		return cframe, false, "Something is in the way"
	end
	return cframe, true
end

return Building
