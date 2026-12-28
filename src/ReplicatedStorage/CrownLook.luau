-- What the five shards and the whole crown look like. Made by Antigravity.
local CrownLook = {}

CrownLook.Colors = {
	Child = Color3.fromRGB(255, 226, 150),
	Raid = Color3.fromRGB(235, 84, 70),
	Forge = Color3.fromRGB(255, 150, 60),
	Bell = Color3.fromRGB(90, 200, 170),
	Blood = Color3.fromRGB(190, 120, 255),
	King = Color3.fromRGB(120, 235, 245),
}

local SHARD_ORDER = { "Child", "Raid", "Forge", "Bell", "Blood" }
local IRON_DARK = Color3.fromRGB(34, 36, 42)
local IRON_FOOT = Color3.fromRGB(48, 50, 58)

local function makePart(parent, name, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Shape = shape or Enum.PartType.Block
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function makeWedge(parent, name, size, cframe, color, material)
	local wedge = Instance.new("WedgePart")
	wedge.Name = name
	wedge.Size = size
	wedge.CFrame = cframe
	wedge.Color = color
	wedge.Material = material
	wedge.Anchored = true
	wedge.CanCollide = false
	wedge.CanQuery = false
	wedge.CanTouch = false
	wedge.CastShadow = false
	wedge.Parent = parent
	return wedge
end

function CrownLook.shard(id, scale)
	local s = scale or 1
	if id == "King" then
		return CrownLook.crown(0.55 * s)
	end

	local color = CrownLook.Colors[id] or CrownLook.Colors.King
	local model = Instance.new("Model")
	model.Name = "Shard_" .. tostring(id)

	-- Invisible centered pivot so all shards sit at height 2 around origin
	local root = makePart(model, "Root", Vector3.new(0.4, 0.4, 0.4) * s, CFrame.identity, IRON_FOOT, Enum.Material.Metal)
	root.Transparency = 1
	model.PrimaryPart = root

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 8 * s
	light.Brightness = 1
	light.Shadows = false
	light.Parent = root

	if id == "Child" then
		-- Tall slender feather-like spire with a gentle side wing
		makePart(model, "Foot", Vector3.new(0.42, 0.45, 0.36) * s, CFrame.new(0, -0.77 * s, 0), IRON_FOOT, Enum.Material.Metal)
		makeWedge(model, "Core", Vector3.new(0.28, 1.45, 0.36) * s, CFrame.new(0, 0.08 * s, 0), color, Enum.Material.Neon)
		makeWedge(model, "Tip", Vector3.new(0.2, 0.55, 0.24) * s, CFrame.new(0.04 * s, 0.72 * s, 0) * CFrame.Angles(0, math.pi, 0), color, Enum.Material.Neon)
		makeWedge(model, "Wing", Vector3.new(0.18, 0.75, 0.3) * s, CFrame.new(-0.18 * s, 0.02 * s, 0) * CFrame.Angles(0, 0, math.rad(16)), color, Enum.Material.Neon)
	elseif id == "Raid" then
		-- Broad hooked axe-fang silhouette
		makePart(model, "Foot", Vector3.new(0.62, 0.42, 0.38) * s, CFrame.new(0, -0.78 * s, 0), IRON_FOOT, Enum.Material.Metal)
		makeWedge(model, "Blade", Vector3.new(0.32, 1.28, 0.72) * s, CFrame.new(0.05 * s, -0.02 * s, 0) * CFrame.Angles(0, math.rad(90), 0), color, Enum.Material.Neon)
		makeWedge(model, "Hook", Vector3.new(0.24, 0.72, 0.46) * s, CFrame.new(-0.12 * s, 0.64 * s, 0) * CFrame.Angles(0, -math.rad(90), math.rad(12)), color, Enum.Material.Neon)
		makePart(model, "Barb", Vector3.new(0.28, 0.42, 0.26) * s, CFrame.new(0.22 * s, -0.25 * s, 0) * CFrame.Angles(0, 0, -math.rad(28)), color, Enum.Material.Neon)
	elseif id == "Forge" then
		-- Chunky twin-pronged ember crystal
		makePart(model, "Foot", Vector3.new(0.66, 0.44, 0.44) * s, CFrame.new(0, -0.78 * s, 0), IRON_FOOT, Enum.Material.Metal)
		makePart(model, "Heart", Vector3.new(0.56, 0.78, 0.36) * s, CFrame.new(0, -0.22 * s, 0), color, Enum.Material.Neon)
		makeWedge(model, "LeftProng", Vector3.new(0.28, 0.9, 0.34) * s, CFrame.new(-0.17 * s, 0.54 * s, 0) * CFrame.Angles(0, 0, math.rad(8)), color, Enum.Material.Neon)
		makeWedge(model, "RightProng", Vector3.new(0.24, 0.62, 0.3) * s, CFrame.new(0.18 * s, 0.4 * s, 0) * CFrame.Angles(0, math.pi, -math.rad(10)), color, Enum.Material.Neon)
	elseif id == "Bell" then
		-- Symmetrical cathedral lancet with diamond collar
		makePart(model, "Foot", Vector3.new(0.48, 0.44, 0.4) * s, CFrame.new(0, -0.78 * s, 0), IRON_FOOT, Enum.Material.Metal)
		makePart(model, "Spire", Vector3.new(0.24, 1.45, 0.24) * s, CFrame.new(0, 0.1 * s, 0), color, Enum.Material.Neon)
		makePart(model, "Collar", Vector3.new(0.58, 0.34, 0.28) * s, CFrame.new(0, -0.15 * s, 0) * CFrame.Angles(0, 0, math.rad(45)), color, Enum.Material.Neon)
		makeWedge(model, "CrownTip", Vector3.new(0.22, 0.48, 0.22) * s, CFrame.new(0, 0.76 * s, 0), color, Enum.Material.Neon)
	else
		-- Curved crescent moon horn for Blood
		makePart(model, "Foot", Vector3.new(0.5, 0.44, 0.38) * s, CFrame.new(-0.08 * s, -0.78 * s, 0), IRON_FOOT, Enum.Material.Metal)
		makePart(model, "LowerArc", Vector3.new(0.32, 0.78, 0.28) * s, CFrame.new(-0.14 * s, -0.26 * s, 0) * CFrame.Angles(0, 0, math.rad(18)), color, Enum.Material.Neon)
		makeWedge(model, "UpperHorn", Vector3.new(0.26, 0.96, 0.3) * s, CFrame.new(0.02 * s, 0.52 * s, 0) * CFrame.Angles(0, math.rad(90), -math.rad(22)), color, Enum.Material.Neon)
		makePart(model, "InnerSliver", Vector3.new(0.18, 0.52, 0.22) * s, CFrame.new(0.1 * s, -0.04 * s, 0) * CFrame.Angles(0, 0, -math.rad(8)), color, Enum.Material.Neon)
	end

	return model
end

function CrownLook.places(scale)
	local s = scale or 1
	local out = {}
	local radius = 2.15 * s
	local y = 1.55 * s
	local tilt = math.rad(8)

	for i, id in ipairs(SHARD_ORDER) do
		local theta = (i - 1) * (math.pi * 2 / 5)
		local x = math.sin(theta) * radius
		local z = -math.cos(theta) * radius
		out[id] = CFrame.new(x, y, z) * CFrame.Angles(0, -theta, 0) * CFrame.Angles(-tilt, 0, 0)
	end

	return out
end

function CrownLook.ring(scale)
	local s = scale or 1
	local model = Instance.new("Model")
	model.Name = "CrownRing"

	local center = makePart(model, "Center", Vector3.new(0.5, 0.5, 0.5) * s, CFrame.identity, IRON_DARK, Enum.Material.Metal)
	center.Transparency = 1
	model.PrimaryPart = center

	-- Ten-segment broken iron band (gap at segment 8 for a shattered fracture)
	local segCount = 10
	local bandRadius = 2.35 * s
	local bandY = -0.35 * s
	for i = 1, segCount do
		if i ~= 8 then
			local angle = (i - 1) * (math.pi * 2 / segCount)
			local tiltZ = (i == 7 and math.rad(7)) or (i == 9 and -math.rad(6)) or 0
			local h = (i % 2 == 0 and 0.92 or 1.0) * s
			local cf = CFrame.new(math.sin(angle) * bandRadius, bandY, -math.cos(angle) * bandRadius)
				* CFrame.Angles(0, -angle, tiltZ)
			makePart(model, "Band_" .. i, Vector3.new(1.52 * s, h, 0.34 * s), cf, IRON_DARK, Enum.Material.Metal)
		end
	end

	-- Five iron cradles beneath each shard slot
	local slotRadius = 2.2 * s
	for i, id in ipairs(SHARD_ORDER) do
		local theta = (i - 1) * (math.pi * 2 / 5)
		local cf = CFrame.new(math.sin(theta) * slotRadius, 0.38 * s, -math.cos(theta) * slotRadius)
			* CFrame.Angles(0, -theta, 0)
		makePart(model, "Cradle_" .. id, Vector3.new(0.62 * s, 0.65 * s, 0.44 * s), cf, IRON_FOOT, Enum.Material.Metal)
	end

	return model
end

function CrownLook.crown(scale)
	local s = scale or 1
	local ring = CrownLook.ring(s)
	ring.Name = "HollowCrown"

	local places = CrownLook.places(s)
	for _, id in ipairs(SHARD_ORDER) do
		local shard = CrownLook.shard(id, s)
		shard:PivotTo(places[id])
		for _, child in ipairs(shard:GetChildren()) do
			child.Name = id .. "_" .. child.Name
			child.Parent = ring
		end
		shard:Destroy()
	end

	return ring
end

return CrownLook
