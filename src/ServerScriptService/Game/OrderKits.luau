-- The place in the lobby where the banners of the orders hang. Made by Antigravity.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local OrderKits = {}

local function makePart(model, worldCF, props)
	local part = Instance.new(props.Wedge and "WedgePart" or "Part")
	if not props.Wedge then
		part.Shape = props.Shape or Enum.PartType.Block
	end
	part.Name = props.Name or "Part"
	part.Size = props.Size
	part.Color = props.Color
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Transparency = props.Transparency or 0
	part.Anchored = true
	part.CanTouch = false
	part.CanCollide = props.CanCollide == true
	part.CanQuery = props.CanQuery ~= false
	part.CastShadow = props.CastShadow == true
	part.CFrame = worldCF
	part.Parent = model
	return part
end

local function buildStoneHalfRound(model, baseCF)
	local radius = 11
	local height = 0.3
	local sectors = 6
	local halfAngle = math.pi / (sectors * 2)
	local legX = radius * math.sin(halfAngle)
	local legZ = radius * math.cos(halfAngle)
	local stone = Color3.fromRGB(78, 76, 74)

	-- 12 non-overlapping wedge halves form a walkable half-round floor
	for i = 1, sectors do
		local theta = -math.pi / 2 + (i - 0.5) * (2 * halfAngle)
		local sectorCF = baseCF * CFrame.Angles(0, theta, 0)

		makePart(model, sectorCF * CFrame.new(-legX / 2, height / 2, legZ / 2) * CFrame.Angles(0, 0, math.pi / 2), {
			Name = "StoneFloor",
			Wedge = true,
			Size = Vector3.new(height, legX, legZ),
			Color = stone,
			Material = Enum.Material.Slate,
			CanCollide = true,
		})
		makePart(model, sectorCF * CFrame.new(legX / 2, height / 2, legZ / 2) * CFrame.Angles(0, 0, -math.pi / 2), {
			Name = "StoneFloor",
			Wedge = true,
			Size = Vector3.new(height, legX, legZ),
			Color = stone,
			Material = Enum.Material.Slate,
			CanCollide = true,
		})
	end
end

local function buildBannerCrest(model, clothCF, id, color)
	local light = color:Lerp(Color3.new(1, 1, 1), 0.38)
	local dark = Color3.fromRGB(24, 26, 30)
	local frontZ = -0.08
	local layerZ = -0.105

	local function crestPiece(name, x, y, z, size, angles, partColor, opts)
		opts = opts or {}
		local cf = clothCF * CFrame.new(x, y, z) * (angles or CFrame.new())
		return makePart(model, cf, {
			Name = name,
			Wedge = opts.Wedge,
			Shape = opts.Shape,
			Size = size,
			Color = partColor,
			Material = opts.Material or Enum.Material.SmoothPlastic,
		})
	end

	if id == "Woodsman" then
		-- Axe crest (4 parts)
		local tilt = CFrame.Angles(0, 0, math.rad(-35))
		crestPiece("CrestHaft", 0.04, -0.08, frontZ, Vector3.new(0.16, 1.55, 0.04), tilt, light)
		crestPiece("CrestBlade", -0.26, 0.34, layerZ, Vector3.new(0.62, 0.56, 0.04), tilt, light)
		crestPiece("CrestPoll", 0.10, 0.48, frontZ, Vector3.new(0.28, 0.24, 0.04), tilt, dark)
		crestPiece("CrestEdge", -0.44, 0.32, layerZ - 0.01, Vector3.new(0.14, 0.52, 0.04), tilt, Color3.new(1, 1, 1))
	elseif id == "Healer" then
		-- Leaf crest (4 parts)
		local tilt = CFrame.Angles(0, 0, math.rad(-30))
		crestPiece("CrestLeaf", -0.02, 0.04, frontZ, Vector3.new(0.05, 0.88, 1.28), CFrame.Angles(0, math.pi / 2, math.rad(-30)), light, { Shape = Enum.PartType.Cylinder })
		crestPiece("CrestTip", -0.24, 0.44, frontZ, Vector3.new(0.05, 0.46, 0.46), tilt, light)
		crestPiece("CrestVein", 0.00, 0.00, layerZ, Vector3.new(0.10, 0.96, 0.04), tilt, dark)
		crestPiece("CrestStem", 0.26, -0.52, frontZ, Vector3.new(0.12, 0.40, 0.04), tilt, dark)
	elseif id == "WolfFriend" then
		-- Wolf head crest (6 parts)
		crestPiece("CrestEarL", -0.42, 0.52, frontZ, Vector3.new(0.28, 0.56, 0.04), CFrame.Angles(0, 0, math.rad(16)), light)
		crestPiece("CrestEarR", 0.42, 0.52, frontZ, Vector3.new(0.28, 0.56, 0.04), CFrame.Angles(0, 0, math.rad(-16)), light)
		crestPiece("CrestHead", 0, 0.06, frontZ, Vector3.new(1.04, 0.72, 0.04), nil, light)
		crestPiece("CrestSnout", 0, -0.34, layerZ, Vector3.new(0.56, 0.56, 0.04), CFrame.Angles(0, 0, math.rad(45)), light)
		crestPiece("CrestEyeL", -0.22, 0.08, layerZ - 0.01, Vector3.new(0.20, 0.12, 0.04), CFrame.Angles(0, 0, math.rad(-16)), dark)
		crestPiece("CrestEyeR", 0.22, 0.08, layerZ - 0.01, Vector3.new(0.20, 0.12, 0.04), CFrame.Angles(0, 0, math.rad(16)), dark)
	elseif id == "Shieldbearer" then
		-- Shield crest (4 parts)
		crestPiece("CrestShieldTop", 0, 0.22, frontZ, Vector3.new(1.08, 0.78, 0.04), nil, light)
		crestPiece("CrestShieldPoint", 0, -0.16, frontZ, Vector3.new(0.76, 0.76, 0.04), CFrame.Angles(0, 0, math.rad(45)), light)
		crestPiece("CrestShieldInlay", 0, 0.06, layerZ, Vector3.new(0.64, 0.64, 0.04), nil, dark)
		crestPiece("CrestShieldBar", 0, 0.02, layerZ - 0.01, Vector3.new(0.22, 0.96, 0.04), nil, light)
	elseif id == "Lamplighter" then
		-- Lantern crest (5 parts)
		crestPiece("CrestCap", 0, 0.52, frontZ, Vector3.new(0.84, 0.20, 0.04), nil, dark)
		crestPiece("CrestBase", 0, -0.52, frontZ, Vector3.new(0.88, 0.20, 0.04), nil, dark)
		crestPiece("CrestBarL", -0.32, 0, layerZ, Vector3.new(0.14, 0.96, 0.04), nil, dark)
		crestPiece("CrestBarR", 0.32, 0, layerZ, Vector3.new(0.14, 0.96, 0.04), nil, dark)
		crestPiece("CrestGlow", 0, 0, frontZ, Vector3.new(0.54, 0.84, 0.04), nil, light, { Material = Enum.Material.Neon })
	elseif id == "Outrider" then
		-- Feather crest (4 parts)
		local tilt = CFrame.Angles(0, 0, math.rad(-34))
		crestPiece("CrestPlume", 0.02, 0.06, frontZ, Vector3.new(0.52, 1.38, 0.04), tilt, light)
		crestPiece("CrestQuill", -0.02, -0.04, layerZ, Vector3.new(0.12, 1.62, 0.04), tilt, Color3.fromRGB(244, 236, 224))
		crestPiece("CrestNotchA", 0.16, 0.36, layerZ - 0.01, Vector3.new(0.28, 0.10, 0.04), CFrame.Angles(0, 0, math.rad(-12)), dark)
		crestPiece("CrestNotchB", -0.14, -0.16, layerZ - 0.01, Vector3.new(0.28, 0.10, 0.04), CFrame.Angles(0, 0, math.rad(-52)), dark)
	end
end

local function buildCampLamp(model, baseCF, offset)
	local iron = Color3.fromRGB(58, 60, 68)
	local warm = Color3.fromRGB(255, 195, 110)
	local cf = baseCF * CFrame.new(offset)

	makePart(model, cf * CFrame.new(0, 1.30, 0) * CFrame.Angles(0, 0, math.pi / 2), {
		Name = "LampPost",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.6, 0.24, 0.24),
		Color = iron,
		Material = Enum.Material.Metal,
	})
	makePart(model, cf * CFrame.new(0, 2.66, 0), {
		Name = "LampBase",
		Size = Vector3.new(0.52, 0.14, 0.52),
		Color = iron,
		Material = Enum.Material.Metal,
	})
	makePart(model, cf * CFrame.new(0, 3.16, 0), {
		Name = "LampCap",
		Size = Vector3.new(0.58, 0.14, 0.58),
		Color = iron,
		Material = Enum.Material.Metal,
	})

	local ember = makePart(model, cf * CFrame.new(0, 2.91, 0), {
		Name = "LampEmber",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.36, 0.36, 0.36),
		Color = warm,
		Material = Enum.Material.Neon,
	})
	local light = Instance.new("PointLight")
	light.Range = 14
	light.Brightness = 0.9
	light.Color = warm
	light.Shadows = false
	light.Parent = ember
end

function OrderKits.camp(parent, cframe)
	local baseCF = cframe or CFrame.new()
	local model = Instance.new("Model")
	model.Name = "OrderCamp"

	buildStoneHalfRound(model, baseCF)

	local orders = Config.Orders
	local standards = {}
	local count = #orders
	local arcRadius = 8.6
	local maxAngle = math.rad(62)
	local firePoint = (baseCF * CFrame.new(0, 0, -14)).Position
	local woodColor = Color3.fromRGB(92, 66, 44)

	for i, entry in ipairs(orders) do
		local t = count > 1 and ((i - 1) / (count - 1) * 2 - 1) or 0
		local angle = t * maxAngle
		local localPos = Vector3.new(math.sin(angle) * arcRadius, 0.3, math.cos(angle) * arcRadius)
		local worldPos = (baseCF * CFrame.new(localPos)).Position
		local facingCF = CFrame.lookAt(worldPos, Vector3.new(firePoint.X, worldPos.Y, firePoint.Z))

		-- Tall wooden pole (height 9, collideable)
		local pole = makePart(model, facingCF * CFrame.new(0, 4.5, 0) * CFrame.Angles(0, 0, math.pi / 2), {
			Name = entry.Id .. "Pole",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(9, 0.42, 0.42),
			Color = woodColor,
			Material = Enum.Material.Wood,
			CanCollide = true,
		})

		-- Crossbar
		makePart(model, facingCF * CFrame.new(0, 8.45, -0.28), {
			Name = entry.Id .. "Crossbar",
			Size = Vector3.new(3.1, 0.22, 0.22),
			Color = woodColor,
			Material = Enum.Material.Wood,
		})

		-- Hanging cloth (2.6 x 4.6, casts shadow)
		local clothCF = facingCF * CFrame.new(0, 6.15, -0.28)
		local cloth = makePart(model, clothCF, {
			Name = entry.Id .. "Cloth",
			Size = Vector3.new(2.6, 4.6, 0.12),
			Color = entry.Color,
			Material = Enum.Material.Fabric,
			CastShadow = true,
		})

		buildBannerCrest(model, clothCF * CFrame.new(0, 0.2, 0), entry.Id, entry.Color)

		standards[entry.Id] = {
			Cloth = cloth,
			Pole = pole,
		}
	end

	-- Waist-high stump with open book in front of the middle
	local stumpPos = Vector3.new(0, 0.3, 4.2)
	makePart(model, baseCF * CFrame.new(stumpPos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), {
		Name = "Stump",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(3.0, 2.2, 2.2),
		Color = woodColor,
		Material = Enum.Material.Wood,
		CanCollide = true,
	})

	local bookCF = baseCF * CFrame.new(0, 3.38, 4.2) * CFrame.Angles(math.rad(-22), 0, 0)
	local pageColor = Color3.fromRGB(234, 224, 198)
	makePart(model, bookCF, {
		Name = "BookCover",
		Size = Vector3.new(1.56, 0.08, 1.08),
		Color = Color3.fromRGB(78, 48, 34),
		Material = Enum.Material.Fabric,
	})
	makePart(model, bookCF * CFrame.new(-0.36, 0.08, 0) * CFrame.Angles(0, 0, math.rad(-8)), {
		Name = "BookPageLeft",
		Size = Vector3.new(0.70, 0.08, 0.98),
		Color = pageColor,
	})
	makePart(model, bookCF * CFrame.new(0.36, 0.08, 0) * CFrame.Angles(0, 0, math.rad(8)), {
		Name = "BookPageRight",
		Size = Vector3.new(0.70, 0.08, 0.98),
		Color = pageColor,
	})
	makePart(model, bookCF * CFrame.new(0, 0.06, 0), {
		Name = "BookSpine",
		Size = Vector3.new(0.08, 0.08, 1.02),
		Color = Color3.fromRGB(185, 174, 148),
	})

	-- Small warm lamp at both ends
	buildCampLamp(model, baseCF, Vector3.new(-9.5, 0.3, 1.4))
	buildCampLamp(model, baseCF, Vector3.new(9.5, 0.3, 1.4))

	-- Invisible prompt anchor 3 studs above ground at the stump
	local prompt = makePart(model, baseCF * CFrame.new(0, 3, 4.2), {
		Name = "Prompt",
		Size = Vector3.new(1, 1, 1),
		Color = Color3.new(1, 1, 1),
		Transparency = 1,
		CanQuery = false,
	})

	model.Parent = parent

	return {
		Model = model,
		Prompt = prompt,
		Standards = standards,
	}
end

return OrderKits
