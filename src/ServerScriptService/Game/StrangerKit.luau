-- StrangerKit
local Players = game:GetService("Players")

local StrangerKit = {}

local SKIN = Color3.fromRGB(188, 140, 108)
local BROWN = Color3.fromRGB(62, 46, 36)
local GREY_GREEN = Color3.fromRGB(58, 62, 52)
local LEATHER = Color3.fromRGB(44, 32, 24)
local PATCH_RUST = Color3.fromRGB(104, 66, 46)
local ROPE = Color3.fromRGB(134, 112, 78)
local BEARD_GREY = Color3.fromRGB(164, 164, 160)
local WOOD = Color3.fromRGB(76, 52, 34)
local IRON = Color3.fromRGB(52, 54, 58)
local TIN = Color3.fromRGB(146, 150, 152)
local LANTERN_GLOW = Color3.fromRGB(255, 196, 110)
local EYE_GLOW = Color3.fromRGB(255, 224, 148)

local CLOTH = Enum.Material.SmoothPlastic -- the weave of Fabric looks like camouflage on parts this small

local function weldPart(model, limb, name, size, offset, color, material, shape, castShadow)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Color = color
	p.Material = material
	p.Anchored = false
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = castShadow == true
	p.CFrame = limb.CFrame * offset
	p.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = limb
	weld.Part1 = p
	weld.Parent = p

	return p
end

local function makeClothPart(model, name, size, cframe, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CFrame = cframe
	p.Parent = model
	return p
end

function StrangerKit.build()
	local desc = Instance.new("HumanoidDescription")
	desc.HeightScale = 0.95
	desc.WidthScale = 0.85
	desc.DepthScale = 0.9
	desc.HeadScale = 1

	local ok, model = pcall(
		Players.CreateHumanoidModelFromDescriptionAsync,
		Players,
		desc,
		Enum.HumanoidRigType.R15
	)
	if not ok or not model then
		return nil
	end

	for _, item in model:GetDescendants() do
		if item:IsA("BodyColors") then
			item:Destroy()
		end
	end

	-- Paint limbs and clear collision except root
	local limbPaint = {
		Head = { SKIN, Enum.Material.SmoothPlastic },
		LeftHand = { SKIN, Enum.Material.SmoothPlastic },
		RightHand = { SKIN, Enum.Material.SmoothPlastic },
		UpperTorso = { BROWN, CLOTH },
		LowerTorso = { GREY_GREEN, CLOTH },
		LeftUpperArm = { BROWN, CLOTH },
		RightUpperArm = { BROWN, CLOTH },
		LeftLowerArm = { GREY_GREEN, CLOTH },
		RightLowerArm = { GREY_GREEN, CLOTH },
		LeftUpperLeg = { GREY_GREEN, CLOTH },
		RightUpperLeg = { GREY_GREEN, CLOTH },
		LeftLowerLeg = { BROWN, CLOTH },
		RightLowerLeg = { BROWN, CLOTH },
		LeftFoot = { LEATHER, Enum.Material.Leather },
		RightFoot = { LEATHER, Enum.Material.Leather },
	}

	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = false
			item.CanCollide = item.Name == "HumanoidRootPart"
			local paint = limbPaint[item.Name]
			if paint then
				item.Color = paint[1]
				item.Material = paint[2]
			end
		end
	end

	local head = model:FindFirstChild("Head")
	local upperTorso = model:FindFirstChild("UpperTorso")
	local lowerTorso = model:FindFirstChild("LowerTorso")
	local leftHand = model:FindFirstChild("LeftHand")
	local rightHand = model:FindFirstChild("RightHand")
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")

	if not (head and upperTorso and lowerTorso and leftHand and rightHand and root and humanoid) then
		model:Destroy()
		return nil
	end

	-- Cover hands with skin blocks
	weldPart(model, leftHand, "LeftHandSkin", leftHand.Size * 1.04, CFrame.new(), SKIN, Enum.Material.SmoothPlastic)
	weldPart(model, rightHand, "RightHandSkin", rightHand.Size * 1.04, CFrame.new(), SKIN, Enum.Material.SmoothPlastic)

	local us = upperTorso.Size
	local ls = lowerTorso.Size
	local hs = head.Size

	-- Long patched cloak and rope belt
	weldPart(model, upperTorso, "CloakUpper", Vector3.new(us.X + 0.22, us.Y + 0.14, us.Z + 0.24), CFrame.new(0, 0, 0.05), BROWN, CLOTH, nil, true)
	weldPart(model, lowerTorso, "CloakSkirtBack", Vector3.new(ls.X + 0.56, 2.25, 0.18), CFrame.new(0, -1.04, ls.Z * 0.5 + 0.18) * CFrame.Angles(math.rad(-9), 0, 0), BROWN, CLOTH, nil, true)
	weldPart(model, lowerTorso, "CloakSkirtLeft", Vector3.new(0.18, 2.15, ls.Z + 0.5), CFrame.new(-(ls.X * 0.5 + 0.22), -0.98, 0.04) * CFrame.Angles(0, 0, math.rad(-10)), BROWN, CLOTH, nil, true)
	weldPart(model, lowerTorso, "CloakSkirtRight", Vector3.new(0.18, 2.15, ls.Z + 0.5), CFrame.new(ls.X * 0.5 + 0.22, -0.98, 0.04) * CFrame.Angles(0, 0, math.rad(10)), BROWN, CLOTH, nil, true)
	weldPart(model, lowerTorso, "CloakPatch1", Vector3.new(0.42, 0.46, 0.06), CFrame.new(0.24, -1.35, ls.Z * 0.5 + 0.34) * CFrame.Angles(math.rad(-9), 0, math.rad(6)), GREY_GREEN, CLOTH)
	weldPart(model, lowerTorso, "CloakPatch2", Vector3.new(0.06, 0.4, 0.38), CFrame.new(-(ls.X * 0.5 + 0.38), -1.25, 0.12) * CFrame.Angles(math.rad(-5), 0, math.rad(-10)), PATCH_RUST, CLOTH)
	weldPart(model, lowerTorso, "RopeBelt", Vector3.new(ls.X + 0.3, 0.16, ls.Z + 0.3), CFrame.new(0, ls.Y * 0.26, 0), ROPE, CLOTH)

	-- Deep hood and shoulder cape
	weldPart(model, head, "HoodTop", Vector3.new(hs.X + 0.34, 0.18, hs.Z + 0.48), CFrame.new(0, hs.Y * 0.5 + 0.09, -0.06), GREY_GREEN, CLOTH, nil, true)
	weldPart(model, head, "HoodBack", Vector3.new(hs.X + 0.34, hs.Y + 0.24, 0.2), CFrame.new(0, 0.02, hs.Z * 0.5 + 0.1), GREY_GREEN, CLOTH, nil, true)
	weldPart(model, head, "HoodLeft", Vector3.new(0.18, hs.Y + 0.18, hs.Z + 0.42), CFrame.new(-(hs.X * 0.5 + 0.08), 0.02, -0.03), GREY_GREEN, CLOTH, nil, true)
	weldPart(model, head, "HoodRight", Vector3.new(0.18, hs.Y + 0.18, hs.Z + 0.42), CFrame.new(hs.X * 0.5 + 0.08, 0.02, -0.03), GREY_GREEN, CLOTH, nil, true)
	weldPart(model, head, "HoodBrim", Vector3.new(hs.X + 0.32, 0.16, 0.36), CFrame.new(0, hs.Y * 0.44, -(hs.Z * 0.5 + 0.16)) * CFrame.Angles(math.rad(-16), 0, 0), GREY_GREEN, CLOTH, nil, true)
	weldPart(model, upperTorso, "ShoulderCape", Vector3.new(us.X + 0.72, 0.42, us.Z + 0.44), CFrame.new(0, us.Y * 0.36, 0.12) * CFrame.Angles(math.rad(8), 0, 0), GREY_GREEN, CLOTH, nil, true)

	-- Long grey beard and bushy brows
	weldPart(model, head, "BeardUpper", Vector3.new(0.56, 0.44, 0.22), CFrame.new(0, -hs.Y * 0.36, -(hs.Z * 0.5 + 0.06)) * CFrame.Angles(math.rad(10), 0, 0), BEARD_GREY, CLOTH)
	weldPart(model, head, "BeardTip", Vector3.new(0.34, 0.54, 0.16), CFrame.new(0, -hs.Y * 0.72, -(hs.Z * 0.5 + 0.1)) * CFrame.Angles(math.rad(6), 0, 0), BEARD_GREY, CLOTH)
	weldPart(model, head, "BrowLeft", Vector3.new(0.28, 0.1, 0.12), CFrame.new(-0.2, hs.Y * 0.32, -(hs.Z * 0.5 + 0.04)) * CFrame.Angles(0, 0, math.rad(-10)), BEARD_GREY, CLOTH)
	weldPart(model, head, "BrowRight", Vector3.new(0.28, 0.1, 0.12), CFrame.new(0.2, hs.Y * 0.32, -(hs.Z * 0.5 + 0.04)) * CFrame.Angles(0, 0, math.rad(10)), BEARD_GREY, CLOTH)

	-- Pack with rolled blanket and tin cup
	weldPart(model, upperTorso, "Pack", Vector3.new(1.04, 1.12, 0.54), CFrame.new(0, 0.04, us.Z * 0.5 + 0.38), BROWN, CLOTH, nil, true)
	weldPart(model, upperTorso, "Blanket", Vector3.new(1.18, 0.36, 0.36), CFrame.new(0, 0.7, us.Z * 0.5 + 0.38), GREY_GREEN, CLOTH, Enum.PartType.Cylinder)
	weldPart(model, upperTorso, "TinCup", Vector3.new(0.28, 0.24, 0.24), CFrame.new(-0.44, -0.32, us.Z * 0.5 + 0.52) * CFrame.Angles(0, 0, math.rad(90)), TIN, Enum.Material.Metal, Enum.PartType.Cylinder)

	-- Crooked wooden staff (~5.4 studs)
	-- He holds his arm out in front (toolnone), so what is up in the world is -Z of the hand
	weldPart(model, rightHand, "Staff", Vector3.new(4.9, 0.16, 0.16), CFrame.new(0, -0.1, 1.05) * CFrame.Angles(0, math.rad(90), 0), WOOD, Enum.Material.Wood, Enum.PartType.Cylinder, true)
	weldPart(model, rightHand, "Staff", Vector3.new(0.9, 0.15, 0.15), CFrame.new(0.1, -0.1, -1.36) * CFrame.Angles(0, math.rad(72), 0), WOOD, Enum.Material.Wood, Enum.PartType.Cylinder)
	weldPart(model, rightHand, "Staff", Vector3.new(0.5, 0.14, 0.14), CFrame.new(0.06, -0.1, -1.82) * CFrame.Angles(0, math.rad(140), 0), WOOD, Enum.Material.Wood, Enum.PartType.Cylinder)

	-- Belt lantern on the left
	weldPart(model, lowerTorso, "BeltLantern", Vector3.new(0.32, 0.16, 0.32), CFrame.new(-(ls.X * 0.5 + 0.28), 0.1, 0.08), IRON, Enum.Material.Metal)
	local lanternGlass = weldPart(model, lowerTorso, "BeltLantern", Vector3.new(0.24, 0.32, 0.24), CFrame.new(-(ls.X * 0.5 + 0.28), -0.12, 0.08), LANTERN_GLOW, Enum.Material.Neon)

	local light = Instance.new("PointLight")
	light.Color = LANTERN_GLOW
	light.Range = 12
	light.Brightness = 1.1
	light.Shadows = false
	light.Parent = lanternGlass

	-- Hidden eyes under brim
	weldPart(model, head, "Eye", Vector3.new(0.13, 0.13, 0.13), CFrame.new(-0.1, hs.Y * 0.21, -(hs.Z * 0.5 + 0.02)), EYE_GLOW, Enum.Material.Neon, Enum.PartType.Ball).Transparency = 1
	weldPart(model, head, "Eye", Vector3.new(0.13, 0.13, 0.13), CFrame.new(0.1, hs.Y * 0.21, -(hs.Z * 0.5 + 0.02)), EYE_GLOW, Enum.Material.Neon, Enum.PartType.Ball).Transparency = 1

	model.Name = "Stranger"
	model.PrimaryPart = root
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = 9
	humanoid.BreakJointsOnDeath = false

	return model
end

function StrangerKit.cloth(cframe)
	local model = Instance.new("Model")
	model.Name = "TraderCloth"

	-- Woven cloth (PrimaryPart) with woven pattern stripes
	local cloth = makeClothPart(model, "Cloth", Vector3.new(9, 0.08, 4), cframe * CFrame.new(0, 0.04, 0), Color3.fromRGB(138, 114, 86), Enum.Material.Fabric)
	makeClothPart(model, "StripeCenter", Vector3.new(8.6, 0.02, 0.45), cframe * CFrame.new(0, 0.085, 0), Color3.fromRGB(118, 52, 42), Enum.Material.Fabric)
	makeClothPart(model, "StripeFront", Vector3.new(8.6, 0.02, 0.35), cframe * CFrame.new(0, 0.085, -1.45), Color3.fromRGB(154, 122, 62), Enum.Material.Fabric)
	makeClothPart(model, "StripeBack", Vector3.new(8.6, 0.02, 0.35), cframe * CFrame.new(0, 0.085, 1.45), Color3.fromRGB(154, 122, 62), Enum.Material.Fabric)

	-- Two corner stones
	makeClothPart(model, "Stone1", Vector3.new(0.55, 0.32, 0.48), cframe * CFrame.new(-4.1, 0.2, -1.65) * CFrame.Angles(0, math.rad(18), 0), Color3.fromRGB(108, 106, 102), Enum.Material.Slate)
	makeClothPart(model, "Stone2", Vector3.new(0.5, 0.28, 0.52), cframe * CFrame.new(4.05, 0.18, 1.6) * CFrame.Angles(0, math.rad(-25), 0), Color3.fromRGB(98, 96, 94), Enum.Material.Slate)

	-- Small open sack
	makeClothPart(model, "Sack", Vector3.new(0.95, 0.72, 0.85), cframe * CFrame.new(-4, 0.44, 1.1) * CFrame.Angles(0, math.rad(12), 0), Color3.fromRGB(124, 98, 68), Enum.Material.Fabric)
	makeClothPart(model, "SackMouth", Vector3.new(0.68, 0.12, 0.62), cframe * CFrame.new(-4, 0.82, 1.1) * CFrame.Angles(0, math.rad(12), 0), Color3.fromRGB(48, 36, 26), Enum.Material.Fabric)

	-- Tin lamp
	makeClothPart(model, "TinLampBody", Vector3.new(0.45, 0.42, 0.42), cframe * CFrame.new(3.95, 0.305, -0.95) * CFrame.Angles(0, 0, math.rad(90)), TIN, Enum.Material.Metal, Enum.PartType.Cylinder)
	local lampGlow = makeClothPart(model, "TinLampGlow", Vector3.new(0.24, 0.26, 0.26), cframe * CFrame.new(3.95, 0.64, -0.95) * CFrame.Angles(0, 0, math.rad(90)), LANTERN_GLOW, Enum.Material.Neon, Enum.PartType.Cylinder)

	local light = Instance.new("PointLight")
	light.Color = LANTERN_GLOW
	light.Range = 10
	light.Brightness = 0.8
	light.Shadows = false
	light.Parent = lampGlow

	-- Three low boxes in a row with spot attachments 1.4 above tops
	local boxPositions = { -2.7, 0, 2.7 }
	for i, x in boxPositions do
		makeClothPart(model, "Box" .. i, Vector3.new(1.3, 0.52, 1.1), cframe * CFrame.new(x, 0.34, -0.15), Color3.fromRGB(96, 68, 44), Enum.Material.Wood)
		local spot = Instance.new("Attachment")
		spot.Name = "Spot" .. i
		spot.Position = Vector3.new(x, 1.96, -0.15)
		spot.Parent = cloth
	end

	model.PrimaryPart = cloth
	return model
end

return StrangerKit
