-- What the orders look like: the one piece on the back and shoulders, and the crest for the screen.
-- Made by Antigravity.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local OrderLook = {}

local colors = {}
for _, info in require(ReplicatedStorage:WaitForChild("Config")).Orders do
	colors[info.Id] = info.Color
end

local function getOrderColor(id)
	return id and colors[id]
end

local function makeWearPart(model, upperTorso, scale, spec)
	local part = Instance.new(spec.Wedge and "WedgePart" or "Part")
	if not spec.Wedge then
		part.Shape = spec.Shape or Enum.PartType.Block
	end
	part.Name = spec.Name or "Part"
	part.Size = spec.Size * scale
	part.Color = spec.Color
	part.Material = spec.Material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Anchored = false
	part.CastShadow = false

	local c0 = CFrame.new(spec.Offset * scale) * (spec.Angles or CFrame.new())
	part.CFrame = upperTorso.CFrame * c0
	part.Parent = model

	local weld = Instance.new("Weld")
	weld.Part0 = upperTorso
	weld.Part1 = part
	weld.C0 = c0
	weld.C1 = CFrame.new()
	weld.Parent = part

	return part
end

local function buildWearSpecs(id, color)
	if id == "Woodsman" then
		local birch = Color3.fromRGB(232, 226, 212)
		local rope = Color3.fromRGB(164, 130, 82)
		local logAngle = CFrame.Angles(0, 0, math.rad(22))
		return {
			-- Birch logs bundled clear of back armour (Z >= 0.85)
			{ Name = "LogTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.1, 0.36, 0.36), Offset = Vector3.new(-0.04, 0.24, 1.06), Angles = logAngle, Color = birch, Material = Enum.Material.Wood },
			{ Name = "LogLow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.0, 0.36, 0.36), Offset = Vector3.new(0.08, -0.10, 1.08), Angles = logAngle, Color = birch, Material = Enum.Material.Wood },
			{ Name = "LogOuter", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.95, 0.36, 0.36), Offset = Vector3.new(-0.08, 0.04, 1.32), Angles = logAngle, Color = birch, Material = Enum.Material.Wood },
			{ Name = "RopeLeft", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 0.72, 0.72), Offset = Vector3.new(-0.48, -0.06, 1.15), Angles = logAngle, Color = rope, Material = Enum.Material.Fabric },
			{ Name = "RopeRight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 0.72, 0.72), Offset = Vector3.new(0.46, 0.30, 1.15), Angles = logAngle, Color = rope, Material = Enum.Material.Fabric },
			-- Green shoulder cloth
			{ Name = "ShoulderCloth", Size = Vector3.new(0.86, 0.20, 1.18), Offset = Vector3.new(0.86, 0.90, 0.14), Angles = CFrame.Angles(0, 0, math.rad(-10)), Color = color, Material = Enum.Material.Fabric },
			{ Name = "ClothTail", Wedge = true, Size = Vector3.new(0.76, 0.85, 0.18), Offset = Vector3.new(0.90, 0.44, 0.96), Angles = CFrame.Angles(math.rad(8), math.rad(180), 0), Color = color, Material = Enum.Material.Fabric },
		}
	elseif id == "Healer" then
		local leather = Color3.fromRGB(118, 86, 56)
		local leafGreen = Color3.fromRGB(88, 168, 82)
		return {
			-- Cream hood-collar around neck
			{ Name = "HoodBack", Size = Vector3.new(1.48, 0.46, 0.42), Offset = Vector3.new(0, 0.74, 1.10), Angles = CFrame.Angles(math.rad(-12), 0, 0), Color = color, Material = Enum.Material.Fabric },
			{ Name = "CollarLeft", Size = Vector3.new(0.36, 0.24, 1.16), Offset = Vector3.new(-0.76, 0.90, 0.24), Angles = CFrame.Angles(math.rad(6), 0, math.rad(8)), Color = color, Material = Enum.Material.Fabric },
			{ Name = "CollarRight", Size = Vector3.new(0.36, 0.24, 1.16), Offset = Vector3.new(0.76, 0.90, 0.24), Angles = CFrame.Angles(math.rad(6), 0, math.rad(-8)), Color = color, Material = Enum.Material.Fabric },
			{ Name = "CowlRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.30, 0.34, 0.34), Offset = Vector3.new(0, 0.96, 0.98), Color = color, Material = Enum.Material.Fabric },
			-- Round herb pouch with green leaf (no red cross)
			{ Name = "Strap", Size = Vector3.new(0.18, 1.38, 0.08), Offset = Vector3.new(-0.18, 0.22, 0.92), Angles = CFrame.Angles(0, 0, math.rad(-26)), Color = leather, Material = Enum.Material.Fabric },
			{ Name = "Pouch", Shape = Enum.PartType.Ball, Size = Vector3.new(1.06, 1.06, 0.56), Offset = Vector3.new(0.05, -0.18, 1.16), Color = leather },
			{ Name = "PouchNeck", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.24, 0.42, 0.42), Offset = Vector3.new(0.05, 0.32, 1.14), Angles = CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = Enum.Material.Fabric },
			{ Name = "LeafA", Wedge = true, Size = Vector3.new(0.08, 0.44, 0.24), Offset = Vector3.new(0.05, -0.12, 1.46), Angles = CFrame.Angles(0, math.rad(90), math.rad(-25)), Color = leafGreen },
			{ Name = "LeafB", Wedge = true, Size = Vector3.new(0.08, 0.44, 0.24), Offset = Vector3.new(0.05, -0.26, 1.46), Angles = CFrame.Angles(0, math.rad(-90), math.rad(155)), Color = leafGreen },
		}
	elseif id == "WolfFriend" then
		local darkFur = Color3.fromRGB(115, 115, 128)
		local lightFur = Color3.fromRGB(205, 205, 214)
		local noseColor = Color3.fromRGB(36, 36, 42)
		return {
			-- Grey wolf pelt across shoulders and back
			{ Name = "Mantle", Size = Vector3.new(2.08, 0.84, 0.24), Offset = Vector3.new(0, 0.54, 1.00), Angles = CFrame.Angles(math.rad(-8), 0, 0), Color = color, Material = Enum.Material.Fabric },
			{ Name = "LeftDrape", Size = Vector3.new(0.64, 0.24, 1.24), Offset = Vector3.new(-0.96, 0.90, 0.22), Angles = CFrame.Angles(0, 0, math.rad(12)), Color = color, Material = Enum.Material.Fabric },
			{ Name = "RightDrape", Size = Vector3.new(0.64, 0.24, 1.24), Offset = Vector3.new(0.96, 0.90, 0.22), Angles = CFrame.Angles(0, 0, math.rad(-12)), Color = color, Material = Enum.Material.Fabric },
			-- Wolf head over right shoulder
			{ Name = "Skull", Shape = Enum.PartType.Ball, Size = Vector3.new(0.62, 0.56, 0.68), Offset = Vector3.new(1.02, 1.14, 0.14), Color = color, Material = Enum.Material.Fabric },
			{ Name = "Snout", Wedge = true, Size = Vector3.new(0.32, 0.26, 0.52), Offset = Vector3.new(1.02, 1.06, -0.32), Angles = CFrame.Angles(math.rad(6), 0, 0), Color = darkFur, Material = Enum.Material.Fabric },
			{ Name = "Nose", Shape = Enum.PartType.Ball, Size = Vector3.new(0.14, 0.12, 0.14), Offset = Vector3.new(1.02, 1.04, -0.56), Color = noseColor },
			{ Name = "EarLeft", Wedge = true, Size = Vector3.new(0.16, 0.34, 0.22), Offset = Vector3.new(0.84, 1.46, 0.16), Angles = CFrame.Angles(0, 0, math.rad(10)), Color = darkFur, Material = Enum.Material.Fabric },
			{ Name = "EarRight", Wedge = true, Size = Vector3.new(0.16, 0.34, 0.22), Offset = Vector3.new(1.20, 1.46, 0.16), Angles = CFrame.Angles(0, 0, math.rad(-10)), Color = darkFur, Material = Enum.Material.Fabric },
			-- Wolf tail down the back
			{ Name = "TailBase", Shape = Enum.PartType.Ball, Size = Vector3.new(0.38, 0.96, 0.38), Offset = Vector3.new(-0.14, -0.32, 1.16), Angles = CFrame.Angles(math.rad(10), 0, math.rad(-14)), Color = darkFur, Material = Enum.Material.Fabric },
			{ Name = "TailTip", Shape = Enum.PartType.Ball, Size = Vector3.new(0.32, 0.54, 0.32), Offset = Vector3.new(-0.28, -0.82, 1.24), Angles = CFrame.Angles(math.rad(12), 0, math.rad(-18)), Color = lightFur, Material = Enum.Material.Fabric },
		}
	elseif id == "Shieldbearer" then
		local pale = Color3.fromRGB(232, 236, 244)
		local darkBlue = Color3.fromRGB(48, 72, 118)
		local steel = Color3.fromRGB(165, 174, 186)
		local capeTilt = CFrame.Angles(math.rad(-10), 0, 0)
		return {
			-- Blue half cape flared away from back armour
			{ Name = "Cape", Size = Vector3.new(1.64, 1.84, 0.14), Offset = Vector3.new(0, -0.06, 1.14), Angles = capeTilt, Color = color, Material = Enum.Material.Fabric },
			{ Name = "CapeCollar", Size = Vector3.new(1.56, 0.22, 0.18), Offset = Vector3.new(0, 0.86, 0.98), Angles = capeTilt, Color = darkBlue, Material = Enum.Material.Fabric },
			-- Pale tower sign on cape
			{ Name = "TowerBody", Size = Vector3.new(0.48, 0.82, 0.06), Offset = Vector3.new(0, -0.08, 1.24), Angles = capeTilt, Color = pale },
			{ Name = "TowerRim", Size = Vector3.new(0.64, 0.16, 0.06), Offset = Vector3.new(0, 0.36, 1.16), Angles = capeTilt, Color = pale },
			{ Name = "MerlonL", Size = Vector3.new(0.14, 0.14, 0.06), Offset = Vector3.new(-0.24, 0.50, 1.14), Angles = capeTilt, Color = pale },
			{ Name = "MerlonM", Size = Vector3.new(0.14, 0.14, 0.06), Offset = Vector3.new(0, 0.50, 1.14), Angles = capeTilt, Color = pale },
			{ Name = "MerlonR", Size = Vector3.new(0.14, 0.14, 0.06), Offset = Vector3.new(0.24, 0.50, 1.14), Angles = capeTilt, Color = pale },
			{ Name = "TowerGate", Size = Vector3.new(0.18, 0.28, 0.07), Offset = Vector3.new(0, -0.34, 1.29), Angles = capeTilt, Color = darkBlue },
			-- One steel shoulder plate
			{ Name = "Pauldron", Shape = Enum.PartType.Ball, Size = Vector3.new(0.86, 0.54, 1.14), Offset = Vector3.new(1.06, 0.88, 0.04), Angles = CFrame.Angles(0, 0, math.rad(-14)), Color = steel, Material = Enum.Material.Metal },
			{ Name = "PauldronRim", Size = Vector3.new(0.88, 0.16, 1.06), Offset = Vector3.new(1.14, 0.64, 0.04), Angles = CFrame.Angles(0, 0, math.rad(-18)), Color = steel, Material = Enum.Material.Metal },
		}
	elseif id == "Lamplighter" then
		local wood = Color3.fromRGB(92, 64, 42)
		local iron = Color3.fromRGB(58, 60, 68)
		local leather = Color3.fromRGB(112, 78, 52)
		return {
			-- Long pole across the back up over left shoulder (-X)
			{ Name = "Pole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.15, 0.14, 0.14), Offset = Vector3.new(-0.08, 0.28, 1.04), Angles = CFrame.Angles(0, 0, math.rad(-54)), Color = wood, Material = Enum.Material.Wood },
			{ Name = "Strap", Size = Vector3.new(0.16, 1.32, 0.08), Offset = Vector3.new(0, 0.16, 0.92), Angles = CFrame.Angles(0, 0, math.rad(36)), Color = leather, Material = Enum.Material.Fabric },
			{ Name = "Hook", Size = Vector3.new(0.12, 0.12, 0.54), Offset = Vector3.new(-0.98, 1.54, 0.82), Color = iron, Material = Enum.Material.Metal },
			-- Small burning lamp over left shoulder
			{ Name = "LampCap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 0.42, 0.42), Offset = Vector3.new(-0.98, 1.38, 0.58), Angles = CFrame.Angles(0, 0, math.rad(90)), Color = iron, Material = Enum.Material.Metal },
			{ Name = "LampBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 0.38, 0.38), Offset = Vector3.new(-0.98, 0.96, 0.58), Angles = CFrame.Angles(0, 0, math.rad(90)), Color = iron, Material = Enum.Material.Metal },
			{ Name = "CageL", Size = Vector3.new(0.06, 0.38, 0.06), Offset = Vector3.new(-1.14, 1.17, 0.58), Color = iron, Material = Enum.Material.Metal },
			{ Name = "CageR", Size = Vector3.new(0.06, 0.38, 0.06), Offset = Vector3.new(-0.82, 1.17, 0.58), Color = iron, Material = Enum.Material.Metal },
			{ Name = "Ember", Shape = Enum.PartType.Ball, Size = Vector3.new(0.28, 0.32, 0.28), Offset = Vector3.new(-0.98, 1.17, 0.58), Color = color, Material = Enum.Material.Neon, Light = true },
		}
	elseif id == "Outrider" then
		local leather = Color3.fromRGB(98, 68, 48)
		local trim = Color3.fromRGB(130, 94, 62)
		local pale = Color3.fromRGB(238, 232, 220)
		local capeAngles = CFrame.Angles(math.rad(-14), math.rad(10), math.rad(-18))
		local quiverAngles = CFrame.Angles(0, 0, math.rad(52))
		return {
			-- Short rust-red torn cape blown to one side
			{ Name = "CapeMain", Size = Vector3.new(1.36, 1.12, 0.12), Offset = Vector3.new(-0.20, 0.28, 1.06), Angles = capeAngles, Color = color, Material = Enum.Material.Fabric },
			{ Name = "CapeTatterA", Wedge = true, Size = Vector3.new(0.54, 0.44, 0.12), Offset = Vector3.new(-0.66, -0.34, 1.24), Angles = CFrame.Angles(math.rad(-14), math.rad(10), math.rad(-198)), Color = color, Material = Enum.Material.Fabric },
			{ Name = "CapeTatterB", Wedge = true, Size = Vector3.new(0.52, 0.36, 0.12), Offset = Vector3.new(-0.08, -0.26, 1.20), Angles = CFrame.Angles(math.rad(-14), math.rad(10), math.rad(-198)), Color = color, Material = Enum.Material.Fabric },
			{ Name = "CapeStrap", Size = Vector3.new(1.44, 0.18, 0.14), Offset = Vector3.new(0, 0.86, 0.96), Color = trim, Material = Enum.Material.Fabric },
			-- Quiver with three pale feathers
			{ Name = "Quiver", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.32, 0.34, 0.34), Offset = Vector3.new(0.06, 0.12, 1.18), Angles = quiverAngles, Color = leather },
			{ Name = "QuiverMouth", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 0.38, 0.38), Offset = Vector3.new(0.46, 0.62, 1.18), Angles = quiverAngles, Color = trim },
			{ Name = "Feather1", Wedge = true, Size = Vector3.new(0.08, 0.46, 0.16), Offset = Vector3.new(0.54, 0.92, 1.16), Angles = CFrame.Angles(0, math.rad(90), math.rad(-26)), Color = pale },
			{ Name = "Feather2", Wedge = true, Size = Vector3.new(0.08, 0.48, 0.16), Offset = Vector3.new(0.68, 0.82, 1.18), Angles = CFrame.Angles(0, math.rad(90), math.rad(-38)), Color = pale },
			{ Name = "Feather3", Wedge = true, Size = Vector3.new(0.08, 0.44, 0.16), Offset = Vector3.new(0.76, 0.68, 1.20), Angles = CFrame.Angles(0, math.rad(90), math.rad(-50)), Color = pale },
		}
	end
	return nil
end

function OrderLook.wear(character, id)
	if not character then
		return nil
	end
	local existing = character:FindFirstChild("OrderWear")
	if existing then
		existing:Destroy()
	end

	local color = getOrderColor(id)
	if not color then
		return nil
	end
	local upperTorso = character:FindFirstChild("UpperTorso")
	if not upperTorso or not upperTorso:IsA("BasePart") then
		return nil
	end

	local specs = buildWearSpecs(id, color)
	if not specs then
		return nil
	end

	local scale = upperTorso.Size.X / 2
	local model = Instance.new("Model")
	model.Name = "OrderWear"

	for _, spec in ipairs(specs) do
		local part = makeWearPart(model, upperTorso, scale, spec)
		if spec.Light then
			local light = Instance.new("PointLight")
			light.Range = 9
			light.Brightness = 0.8
			light.Shadows = false
			light.Color = color
			light.Parent = part
		end
	end

	model.Parent = character
	return model
end

local function addUIFrame(parent, props)
	local frame = Instance.new("Frame")
	frame.Name = props.Name or "Piece"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = props.Position or UDim2.fromScale(0.5, 0.5)
	frame.Size = props.Size
	frame.Rotation = props.Rotation or 0
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = props.Color
	frame.BackgroundTransparency = props.Transparency or 0
	frame.ZIndex = props.ZIndex or 1

	if props.Corner then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(props.Corner, 0)
		corner.Parent = frame
	end
	if props.Stroke then
		local stroke = Instance.new("UIStroke")
		stroke.Color = props.Stroke.Color
		stroke.Thickness = props.Stroke.Thickness
		stroke.Transparency = props.Stroke.Transparency or 0
		stroke.Parent = frame
	end
	if props.Gradient then
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new(props.Gradient.Top, props.Gradient.Bottom)
		grad.Rotation = props.Gradient.Rotation or 90
		grad.Parent = frame
	end

	frame.Parent = parent
	return frame
end

function OrderLook.crest(parent, id, size)
	local px = size or 48
	local root = Instance.new("Frame")
	root.Name = "Crest"
	root.Size = UDim2.fromOffset(px, px)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Parent = parent

	local darkBg = Color3.fromRGB(20, 22, 26)
	local strokePx = math.max(1, math.floor(px / 24 + 0.5))
	local color = getOrderColor(id)

	if not color then
		-- Plain empty ring for no order
		addUIFrame(root, {
			Name = "EmptyRing",
			Size = UDim2.fromScale(0.84, 0.84),
			Color = darkBg,
			Transparency = 0.4,
			Corner = 1,
			Stroke = { Color = Color3.fromRGB(168, 158, 138), Thickness = strokePx },
		})
		for _, long in { UDim2.fromScale(0.36, 0.08), UDim2.fromScale(0.08, 0.36) } do -- a plus: there is something to choose
			addUIFrame(root, { Name = "Plus", Size = long, Color = Color3.fromRGB(232, 220, 196), Corner = 0.5, ZIndex = 2 })
		end
		return root
	end

	local light = color:Lerp(Color3.new(1, 1, 1), 0.35)
	local mid = color
	local darkShade = color:Lerp(darkBg, 0.72)

	-- Medallion dark backdrop with order-coloured ring
	addUIFrame(root, {
		Name = "Backdrop",
		Size = UDim2.fromScale(0.92, 0.92),
		Color = darkBg,
		Corner = 1,
		Stroke = { Color = mid, Thickness = strokePx },
		Gradient = { Top = darkShade, Bottom = darkBg, Rotation = 90 },
		ZIndex = 1,
	})

	if id == "Woodsman" then
		-- Axe silhouette
		addUIFrame(root, {
			Name = "Haft",
			Position = UDim2.fromScale(0.48, 0.54),
			Size = UDim2.fromScale(0.12, 0.64),
			Rotation = 38,
			Color = mid,
			Corner = 0.4,
			Gradient = { Top = light, Bottom = mid },
			ZIndex = 2,
		})
		addUIFrame(root, {
			Name = "Blade",
			Position = UDim2.fromScale(0.62, 0.37),
			Size = UDim2.fromScale(0.32, 0.28),
			Rotation = 38,
			Color = light,
			Corner = 0.35,
			Gradient = { Top = light, Bottom = mid, Rotation = 0 },
			ZIndex = 3,
		})
		addUIFrame(root, {
			Name = "Poll",
			Position = UDim2.fromScale(0.47, 0.30),
			Size = UDim2.fromScale(0.16, 0.14),
			Rotation = 38,
			Color = mid,
			Corner = 0.2,
			ZIndex = 2,
		})
		addUIFrame(root, {
			Name = "Edge",
			Position = UDim2.fromScale(0.71, 0.41),
			Size = UDim2.fromScale(0.08, 0.26),
			Rotation = 38,
			Color = Color3.new(1, 1, 1),
			Transparency = 0.35,
			Corner = 0.5,
			ZIndex = 4,
		})
	elseif id == "Healer" then
		-- Leaf silhouette
		addUIFrame(root, {
			Name = "LeafBody",
			Position = UDim2.fromScale(0.52, 0.48),
			Size = UDim2.fromScale(0.36, 0.54),
			Rotation = 32,
			Color = light,
			Corner = 0.5,
			Gradient = { Top = light, Bottom = mid },
			ZIndex = 2,
		})
		addUIFrame(root, {
			Name = "LeafTip",
			Position = UDim2.fromScale(0.62, 0.32),
			Size = UDim2.fromScale(0.20, 0.20),
			Rotation = 77,
			Color = light,
			Corner = 0.2,
			ZIndex = 2,
		})
		addUIFrame(root, {
			Name = "LeafVein",
			Position = UDim2.fromScale(0.50, 0.51),
			Size = UDim2.fromScale(0.06, 0.42),
			Rotation = 32,
			Color = darkBg,
			Corner = 0.5,
			ZIndex = 3,
		})
		addUIFrame(root, {
			Name = "Stem",
			Position = UDim2.fromScale(0.37, 0.71),
			Size = UDim2.fromScale(0.07, 0.18),
			Rotation = 32,
			Color = mid,
			Corner = 0.4,
			ZIndex = 2,
		})
	elseif id == "WolfFriend" then
		-- Wolf head silhouette
		addUIFrame(root, {
			Name = "EarL",
			Position = UDim2.fromScale(0.34, 0.32),
			Size = UDim2.fromScale(0.15, 0.28),
			Rotation = -18,
			Color = mid,
			Corner = 0.25,
			ZIndex = 2,
		})
		addUIFrame(root, {
			Name = "EarR",
			Position = UDim2.fromScale(0.66, 0.32),
			Size = UDim2.fromScale(0.15, 0.28),
			Rotation = 18,
			Color = mid,
			Corner = 0.25,
			ZIndex = 2,
		})
		addUIFrame(root, {
			Name = "Head",
			Position = UDim2.fromScale(0.50, 0.49),
			Size = UDim2.fromScale(0.46, 0.34),
			Color = light,
			Corner = 0.35,
			Gradient = { Top = light, Bottom = mid },
			ZIndex = 3,
		})
		addUIFrame(root, {
			Name = "Snout",
			Position = UDim2.fromScale(0.50, 0.64),
			Size = UDim2.fromScale(0.24, 0.24),
			Rotation = 45,
			Color = light,
			Corner = 0.2,
			ZIndex = 3,
		})
		addUIFrame(root, {
			Name = "EyeL",
			Position = UDim2.fromScale(0.40, 0.48),
			Size = UDim2.fromScale(0.10, 0.06),
			Rotation = 18,
			Color = darkBg,
			Corner = 0.5,
			ZIndex = 4,
		})
		addUIFrame(root, {
			Name = "EyeR",
			Position = UDim2.fromScale(0.60, 0.48),
			Size = UDim2.fromScale(0.10, 0.06),
			Rotation = -18,
			Color = darkBg,
			Corner = 0.5,
			ZIndex = 4,
		})
	elseif id == "Shieldbearer" then
		-- Heater shield silhouette
		addUIFrame(root, {
			Name = "ShieldTop",
			Position = UDim2.fromScale(0.50, 0.42),
			Size = UDim2.fromScale(0.48, 0.34),
			Color = light,
			Corner = 0.16,
			Gradient = { Top = light, Bottom = mid },
			ZIndex = 2,
		})
		addUIFrame(root, {
			Name = "ShieldPoint",
			Position = UDim2.fromScale(0.50, 0.57),
			Size = UDim2.fromScale(0.34, 0.34),
			Rotation = 45,
			Color = mid,
			Corner = 0.16,
			ZIndex = 2,
		})
		addUIFrame(root, {
			Name = "ShieldInlay",
			Position = UDim2.fromScale(0.50, 0.48),
			Size = UDim2.fromScale(0.28, 0.28),
			Color = darkBg,
			Corner = 0.22,
			ZIndex = 3,
		})
		addUIFrame(root, {
			Name = "TowerBar",
			Position = UDim2.fromScale(0.50, 0.50),
			Size = UDim2.fromScale(0.10, 0.42),
			Color = light,
			Corner = 0.2,
			ZIndex = 4,
		})
	elseif id == "Lamplighter" then
		-- Lantern silhouette
		addUIFrame(root, {
			Name = "Handle",
			Position = UDim2.fromScale(0.50, 0.23),
			Size = UDim2.fromScale(0.20, 0.14),
			Color = darkBg,
			Transparency = 1,
			Corner = 1,
			Stroke = { Color = mid, Thickness = strokePx },
			ZIndex = 2,
		})
		addUIFrame(root, {
			Name = "Cap",
			Position = UDim2.fromScale(0.50, 0.33),
			Size = UDim2.fromScale(0.36, 0.10),
			Color = mid,
			Corner = 0.4,
			ZIndex = 3,
		})
		addUIFrame(root, {
			Name = "Glass",
			Position = UDim2.fromScale(0.50, 0.53),
			Size = UDim2.fromScale(0.28, 0.34),
			Color = light,
			Corner = 0.25,
			Gradient = { Top = Color3.new(1, 1, 1), Bottom = mid },
			ZIndex = 2,
		})
		addUIFrame(root, {
			Name = "Flame",
			Position = UDim2.fromScale(0.50, 0.54),
			Size = UDim2.fromScale(0.13, 0.20),
			Color = Color3.new(1, 1, 1),
			Corner = 1,
			ZIndex = 3,
		})
		addUIFrame(root, {
			Name = "Base",
			Position = UDim2.fromScale(0.50, 0.74),
			Size = UDim2.fromScale(0.38, 0.10),
			Color = mid,
			Corner = 0.4,
			ZIndex = 3,
		})
	elseif id == "Outrider" then
		-- Feather silhouette
		addUIFrame(root, {
			Name = "Plume",
			Position = UDim2.fromScale(0.52, 0.47),
			Size = UDim2.fromScale(0.24, 0.58),
			Rotation = 35,
			Color = light,
			Corner = 0.5,
			Gradient = { Top = light, Bottom = mid },
			ZIndex = 2,
		})
		addUIFrame(root, {
			Name = "Quill",
			Position = UDim2.fromScale(0.49, 0.52),
			Size = UDim2.fromScale(0.06, 0.68),
			Rotation = 35,
			Color = Color3.fromRGB(244, 236, 224),
			Corner = 0.5,
			ZIndex = 3,
		})
		addUIFrame(root, {
			Name = "NotchA",
			Position = UDim2.fromScale(0.58, 0.34),
			Size = UDim2.fromScale(0.14, 0.05),
			Rotation = 14,
			Color = darkBg,
			ZIndex = 4,
		})
		addUIFrame(root, {
			Name = "NotchB",
			Position = UDim2.fromScale(0.44, 0.56),
			Size = UDim2.fromScale(0.14, 0.05),
			Rotation = 52,
			Color = darkBg,
			ZIndex = 4,
		})
	end

	return root
end

return OrderLook
