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

local function wall(name, x, y, z, sink)
	return function(model)
		mesh(model, name, Vector3.new(x, y, z), CFrame.new(0, -sink, 0), false)
		local size = Vector3.new(10.4, WALL_HEIGHT, math.min(z, 2.4))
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

-- Width runs left to right, Depth front to back. Wall: joins other walls end to end
local PIECES = {
	TorchStake = { Width = 1, Depth = 1, Make = torchStake },
	Snare = { Width = 3.2, Depth = 3.2, Make = single("Snare", 3.3, 2.4, 3.3, false) },
	Palisade = { Width = 10.4, Depth = 2.2, Wall = true, Make = wall("Palisade", 10.44, 8.36, 2.4, 0.4) },
	Gate = { Width = 10.4, Depth = 1.6, Wall = true, Make = gate },
	StrongWall = { Width = 10.4, Depth = 3, Wall = true, Make = wall("StrongWall", 10.8, 9.4, 3.2, 0.3) },
	Spikes = { Width = 8, Depth = 3, Make = single("Spikes", 8, 3.6, 3.2, true, 0.1) },
	Trap = { Width = 3.6, Depth = 3.6, Make = single("Trap", 3.8, 0.79, 3.8, false) },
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

-- A new model standing on its bottom centre, facing -Z
function Building.make(id)
	local model = Instance.new("Model")
	model.Name = id
	model:SetAttribute("Piece", id)
	PIECES[id].Make(model)
	model.WorldPivot = CFrame.identity
	return model
end

function Building.isPiece(id)
	return PIECES[id] ~= nil
end

function Building.size(id)
	return PIECES[id].Width, PIECES[id].Depth
end

-- Room ------------------------------------------------------------------------------

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }

local function onGround(position)
	local hit = workspace:Raycast(Vector3.new(position.X, 120, position.Z), Vector3.new(0, -240, 0), groundParams)
	return Vector3.new(position.X, hit and hit.Position.Y or 0, position.Z)
end

local function flat(vector)
	return Vector2.new(vector.X, vector.Z)
end

-- Do two rectangles on the ground overlap? Walls count shorter, so that their ends may touch
local function overlaps(a, pieceA, b, pieceB)
	local function halves(piece)
		return (piece.Width - (piece.Wall and 3 or 0.2)) / 2, (piece.Depth - 0.2) / 2
	end
	local widthA, depthA = halves(pieceA)
	local widthB, depthB = halves(pieceB)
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
				local joint = at.Position + at.RightVector * (side * otherPiece.Width / 2)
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

local function blocked(cframe, piece)
	local obstacles = {}
	for _, name in { "World", "Resources", "Children" } do
		table.insert(obstacles, workspace:FindFirstChild(name))
	end
	roomParams.FilterDescendantsInstances = obstacles
	-- Only the middle of a wall needs room, so it can close a gap between stones
	local width = piece.Width * (piece.Wall and 0.45 or 0.9)
	local size = Vector3.new(width, 4.5, piece.Depth * 0.9)
	return #workspace:GetPartBoundsInBox(cframe * CFrame.new(0, 3.2, 0), size, roomParams) > 0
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
		return cframe, false, "Too close to the Beacon"
	elseif fromBeacon > (ReplicatedStorage.RunState:GetAttribute("WorldRadius") or 0) then
		return cframe, false, "Too far out in the dark"
	end
	if built then
		for _, other in built:GetChildren() do
			local otherPiece = PIECES[other:GetAttribute("Piece")]
			if otherPiece and overlaps(cframe, piece, other:GetPivot(), otherPiece) then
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
