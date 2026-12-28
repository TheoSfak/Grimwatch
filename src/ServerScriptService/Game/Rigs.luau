-- Puts the creature meshes on their moving bodies. Legs and arms use Welds with
-- a "Swing" attribute, which the client animates.

local CollectionService = game:GetService("CollectionService")

local ItemLook = require(game:GetService("ReplicatedStorage"):WaitForChild("ItemLook"))
local Models = require(script.Parent.Models)

local Rigs = {}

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
local function join(model, part, pivot, hang, swing)
	local root = model.PrimaryPart
	part.Massless = true
	part.CanCollide = false
	part.CanTouch = false
	local weld = Instance.new("Weld")
	weld.Name = "Joint"
	weld.Part0 = root
	weld.Part1 = part
	weld.C0 = pivot
	weld.C1 = hang:Inverse()
	part.CFrame = root.CFrame * pivot * hang
	weld.Parent = part
	if swing then
		weld:SetAttribute("Swing", swing)
	end
	part.Parent = model
	return part
end

-- A plain glowing part, for eyes and the crown
local function glow(model, name, size, cframe, color, lightRange)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Neon
	part.CastShadow = false
	if lightRange then
		local source = Instance.new("PointLight")
		source.Color = color
		source.Range = lightRange
		source.Brightness = 1.6
		source.Parent = part
	end
	return join(model, part, cframe, CFrame.new())
end

-- Hangs every piece of a mesh model on the root. feet: height of its lowest
-- point under the root. swings: piece name to { New name, Swing, Joint height 0-1 }
local function dress(model, name, scale, feet, swings)
	local joints = {}
	for _, piece in Models.pieces(name, scale) do
		local part = piece.Part
		local centre = piece.Offset + Vector3.new(0, feet, 0)
		local info = swings[part.Name]
		if info then
			local top = Vector3.new(0, part.Size.Y * (info[3] - 0.5), 0)
			local pivot = CFrame.new(centre.Position + top)
			joints[part.Name] = pivot
			part.Name = info[1]
			join(model, part, pivot, pivot:ToObjectSpace(centre), info[2])
		else
			join(model, part, centre, CFrame.new())
		end
	end
	return joints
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

local PERSON = {
	["left leg"] = { "Leg", -1, 0.95 },
	["right leg"] = { "Leg", 1, 0.95 },
	["left arm"] = { "Arm", 1, 0.85 },
	["right arm"] = { "Arm", -1, 0.85 },
}

-- size: 1 for a common wolf. tint: colours its fur
function Rigs.wolf(speed, name, size, tint)
	size = size or 1
	local model = newRig(name or "Wolf", Vector3.new(2, 1.8, 3.6) * size, true)
	dress(model, "Wolf", 1.3 * size, -2.25 * size, {
		["front left leg"] = { "Leg", 1, 0.9 },
		["front right leg"] = { "Leg", -1, 0.9 },
		["back left leg"] = { "Leg", -1, 0.8 },
		["back right leg"] = { "Leg", 1, 0.8 },
	})
	for _, skin in tint and model:GetDescendants() or {} do
		if skin:IsA("SurfaceAppearance") then
			skin.Color = tint
		end
	end
	return model, addHumanoid(model, 1.35 * size, speed)
end

function Rigs.bear(speed)
	local model = newRig("Bear", Vector3.new(3.4, 3, 6), true)
	dress(model, "Bear", 1.15, -3.6, {
		["front left leg"] = { "Leg", 0.8, 0.9 },
		["front right leg"] = { "Leg", -0.8, 0.9 },
		["back left leg"] = { "Leg", -0.8, 0.9 },
		["back right leg"] = { "Leg", 0.8, 0.9 },
	})
	return model, addHumanoid(model, 2.1, speed)
end

function Rigs.boar(speed)
	local model = newRig("Boar", Vector3.new(2.6, 2.2, 4.6), true)
	dress(model, "Boar", 1.3, -2.2, {
		["front left leg"] = { "Leg", 1, 0.9 },
		["front right leg"] = { "Leg", -1, 0.9 },
		["back left leg"] = { "Leg", -1, 0.9 },
		["back right leg"] = { "Leg", 1, 0.9 },
	})
	return model, addHumanoid(model, 1.1, speed)
end

-- Two legs in each piece. They turn where they join the body
function Rigs.spider(speed)
	local scale, feet = 1.25, -1.8
	local model = newRig("Spider", Vector3.new(2.8, 1.8, 4), true)
	for _, piece in Models.pieces("Spider", scale) do
		local part = piece.Part
		local centre = piece.Offset + Vector3.new(0, feet, 0)
		if part.Name == "body" then
			join(model, part, centre, CFrame.new())
		else
			local side = part.Name:find("left") and -1 or 1
			local front = part.Name:find("front") and -1 or 1
			part.Name = "Leg"
			local pivot = CFrame.new(0.55 * scale * side, 1.25 * scale + feet, 0.35 * scale * front)
			join(model, part, pivot, pivot:ToObjectSpace(centre), side * front)
		end
	end
	return model, addHumanoid(model, 0.9, speed)
end

-- A body with two wings. They turn where they join it
local function winged(model, name, scale, feet)
	for _, piece in Models.pieces(name, scale) do
		local part = piece.Part
		local centre = piece.Offset + Vector3.new(0, feet, 0)
		if part.Name == "body" then
			join(model, part, centre, CFrame.new())
		else
			local side = centre.X >= 0 and 1 or -1
			part.Name = "Wing"
			local pivot = CFrame.new(centre.Position - Vector3.new(side * part.Size.X * 0.42, 0, 0))
			join(model, part, pivot, pivot:ToObjectSpace(centre), side)
		end
	end
end

-- Enemies.luau lifts it into the air
function Rigs.rook(speed)
	local model = newRig("Rook", Vector3.new(2.4, 2, 3.2), true)
	winged(model, "Rook", 1.2, -1.9)
	return model, addHumanoid(model, 0.9, speed)
end

function Rigs.gargoyle(speed)
	local model = newRig("Gargoyle", Vector3.new(3, 3, 2.8), true)
	winged(model, "Gargoyle", 1.25, -2.8)
	return model, addHumanoid(model, 1.3, speed)
end

-- Collar of a keeper, in the colour of the child it guards. Height, distance and width of the neck
local NECKS = { Wolf = { 0.2, -1.15, 1.9 }, AlphaWolf = { 0.3, -1.62, 2.65 }, Bear = { 0.7, -1.9, 4.1 } }

function Rigs.collar(model, kind, color)
	local neck = NECKS[kind]
	local collar = glow(model, "Collar", Vector3.new(0.4, neck[3], neck[3]), CFrame.new(0, neck[1], neck[2]) * CFrame.Angles(0, math.pi / 2, 0), color, 10)
	collar.Shape = Enum.PartType.Cylinder
end

function Rigs.oathbroken(speed)
	local model = newRig("Oathbroken", Vector3.new(2, 2, 1), true)
	local joints = dress(model, "Raider", 0.97, -3, PERSON)
	glow(model, "Visor", Vector3.new(0.56, 0.08, 0.1), CFrame.new(0, 2.28, -0.62), Color3.fromRGB(255, 120, 40), 9)
	-- The sword moves with the right arm because it shares its joint
	local sword = Models.place(nil, "Sword", CFrame.new(), 1)
	sword.Anchored = false
	sword.Name = "Blade"
	join(model, sword, joints["right arm"], CFrame.new(0.1, -2.2, -1.6) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), -1)
	return model, addHumanoid(model, 2, speed)
end

-- offset: where the weapon is from the shoulder
local function arm(model, joints, name, scale, offset)
	local weapon = Models.place(nil, name, CFrame.new(), scale)
	weapon.Anchored = false
	weapon.Name = "Blade"
	join(model, weapon, joints["right arm"], offset, -1)
end

local LEVEL = CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0) -- a hanging arm holds it forward

function Rigs.goblin(speed)
	local model = newRig("Goblin", Vector3.new(1.6, 1.6, 1), true)
	local joints = dress(model, "Goblin", 0.95, -1.9, PERSON)
	arm(model, joints, "Sword", 0.55, CFrame.new(0.3, -1.25, -0.9) * LEVEL)
	return model, addHumanoid(model, 1.1, speed)
end

function Rigs.orc(speed)
	local model = newRig("Orc", Vector3.new(3.4, 3, 2.4), true)
	local joints = dress(model, "Orc", 1.15, -3.6, PERSON)
	arm(model, joints, "Broadaxe", 1.25, CFrame.new(0.75, -3.7, -1.5) * CFrame.Angles(math.pi, 0, 0) * LEVEL)
	return model, addHumanoid(model, 2.1, speed)
end

-- The catacombs -------------------------------------------------------------------------

function Rigs.wraith(speed)
	local model = newRig("Wraith", Vector3.new(1.8, 2.4, 1.2), true)
	dress(model, "Wraith", 1.12, -3.1, PERSON) -- it floats a little
	for _, x in { -0.24, 0.24 } do
		glow(model, "Eye", Vector3.new(0.16, 0.1, 0.1), CFrame.new(x, 1.75, -0.82), Color3.fromRGB(255, 150, 60), x > 0 and 9 or nil)
	end
	return model, addHumanoid(model, 2.2, speed)
end

function Rigs.sentinel(speed)
	local model = newRig("Sentinel", Vector3.new(2.6, 2.4, 1.6), true)
	local joints = dress(model, "Sentinel", 1.05, -3.4, PERSON)
	arm(model, joints, "Sword", 1.15, CFrame.new(0.2, -2.5, -1.7) * LEVEL)
	-- A slab of stone with a bronze rim, held in front
	for i, size in { Vector3.new(2.4, 3.5, 0.35), Vector3.new(2.7, 3.8, 0.2) } do
		local slab = Instance.new("Part")
		slab.Name = "Slab"
		slab.Size = size
		slab.Color = i == 1 and Color3.fromRGB(122, 126, 128) or Color3.fromRGB(150, 116, 62)
		slab.Material = i == 1 and Enum.Material.Slate or Enum.Material.Metal
		join(model, slab, CFrame.new(-0.9, -0.7, -1.75 + i * 0.1), CFrame.new())
	end
	return model, addHumanoid(model, 2.2, speed)
end

function Rigs.swarmer(speed)
	local model = newRig("Swarmer", Vector3.new(1.6, 1.6, 1.6), true)
	for _, piece in Models.pieces("Swarmer", 1.45) do
		local part = piece.Part
		local centre = piece.Offset + Vector3.new(0, -1.6, 0)
		if part.Name == "body" then
			join(model, part, centre, CFrame.new())
		else
			local side = part.Name == "left wing" and -1 or 1
			part.Name = "Wing"
			local pivot = CFrame.new(centre.Position - Vector3.new(side * part.Size.X / 2, 0, 0))
			join(model, part, pivot, pivot:ToObjectSpace(centre), side)
		end
	end
	return model, addHumanoid(model, 2.6, speed)
end

function Rigs.bellwarden(speed)
	local model = newRig("Bellwarden", Vector3.new(5, 5, 3.4), true)
	local joints = dress(model, "Bellwarden", 1, -6.5, PERSON)
	-- A bell on a chain, dragged along by the right hand
	local shoulder = joints["right arm"]
	for i = 0, 3 do
		local ring = Instance.new("Part")
		ring.Name = "Blade"
		ring.Size = Vector3.new(0.35, 0.9, 0.35)
		ring.Color = Color3.fromRGB(70, 68, 72)
		ring.Material = Enum.Material.Metal
		join(model, ring, shoulder, CFrame.new(1.2, -6.2, -0.6 - i * 0.8) * CFrame.Angles(math.pi / 2, i * 1.5, 0), -1)
	end
	local bell = Models.place(nil, "Bell", CFrame.new(), 0.95)
	bell.Anchored = false
	bell.Name = "Blade"
	join(model, bell, shoulder, CFrame.new(1.2, -6.2, -5) * CFrame.Angles(math.pi / 2, 0, 0), -1)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 176, 90)
	light.Range = 26
	light.Brightness = 1.2
	light.Parent = model.PrimaryPart
	return model, addHumanoid(model, 4, speed)
end

-- Something held high over the head, for everyone to see
function Rigs.carry(model, id)
	local item = ItemLook.make(id)
	local list = item:GetChildren()
	table.insert(list, item)
	local base = item.CFrame
	for _, part in list do
		if part:IsA("BasePart") then
			local offset = base:ToObjectSpace(part.CFrame)
			part.Name = "Loot"
			part.Anchored = false
			join(model, part, CFrame.new(0, 3, 0), offset)
		end
	end
	local shine = Instance.new("PointLight")
	shine.Color = Color3.fromRGB(255, 214, 120)
	shine.Range = 12
	shine.Brightness = 2
	shine.Parent = item
end

function Rigs.empty(model)
	for _, part in model:GetChildren() do
		if part.Name == "Loot" then
			part:Destroy()
		end
	end
end

-- Lost children. Without a speed they get no Humanoid and can be carried
local CHILD_SCALE = { Wren = 0.95, Tobin = 0.92, Elsie = 1.22, Corin = 0.88 }

function Rigs.child(name, speed)
	local model, root = newRig(name, Vector3.new(1.4, 1.4, 0.8), speed ~= nil)
	root.Massless = speed == nil
	root.CanTouch = false
	dress(model, name, CHILD_SCALE[name], -2.1, PERSON)
	for _, part in model:GetChildren() do
		part.CanQuery = false
	end
	return model, speed and addHumanoid(model, 1.4, speed)
end

-- The Hollow King floats, so he has no Humanoid. King.luau moves him.
function Rigs.king()
	local model, root = newRig("HollowKing", Vector3.new(3, 5, 2), false)
	local cyan = Color3.fromRGB(120, 235, 245)
	local joints = dress(model, "King", 1.15, -3.2, {
		["left arm"] = { "Arm", -0.4, 0.88 },
		["right arm"] = { "Arm", 0.4, 0.88 },
		cape = { "Cape", 0.2, 0.95 },
	})
	local helm = model:FindFirstChild("helmet")
	local top = root.CFrame:PointToObjectSpace(helm.Position)
	-- His visor glows in the texture. This only gives off the light.
	glow(model, "Eye", Vector3.new(0.2, 0.2, 0.2), CFrame.new(top + Vector3.new(0, 0, -helm.Size.Z / 2 - 0.6)), cyan, 22).Transparency = 1
	-- Broken crown hovering over the helm
	for i = 0, 5 do
		local angle = i * math.pi / 3
		local at = top + Vector3.new(math.cos(angle) * 0.95, helm.Size.Y / 2 + 0.25 + (i % 2) * 0.15, math.sin(angle) * 0.95)
		glow(model, "Crown", Vector3.new(0.24, 0.8 + (i % 3) * 0.4, 0.16), CFrame.new(at) * CFrame.Angles(0, -angle, 0.18), cyan)
	end
	local sword = Models.place(nil, "Greatsword", CFrame.new(), 1.9)
	sword.Anchored = false
	sword.Name = "Greatsword"
	join(model, sword, joints["right arm"], CFrame.new(0.1, -5.2, -2.8) * CFrame.Angles(1.14, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), 0.4)
	return model, root
end

return Rigs
