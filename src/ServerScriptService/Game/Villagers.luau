-- The people of the lobby village. Here they are only built and put in their places, with attributes
-- that say who they are. LobbyLife.client.luau brings them to life.

local Players = game:GetService("Players")

local Villagers = {}

local C = Color3.fromRGB
local M = Enum.Material
local Block, Tube, Ball = Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball
local UP = CFrame.Angles(0, 0, math.pi / 2)
local WOOD = C(112, 74, 44)
local BRASS = C(206, 160, 84)

local SKINS = { C(204, 150, 112), C(214, 164, 126), C(150, 98, 66), C(122, 78, 52), C(188, 134, 96) } -- the evening light makes them paler
local HAIRS = { C(110, 66, 36), C(206, 150, 70), C(44, 30, 26), C(156, 72, 40), C(78, 52, 38) }
local CLOTHS = { C(158, 58, 52), C(70, 110, 150), C(96, 118, 66), C(150, 84, 120), C(196, 140, 60), C(74, 120, 116), C(110, 90, 130) }
local TRIMS = { C(228, 214, 180), C(238, 200, 110), C(160, 60, 50), C(232, 222, 200) }

local function add(rig, limb, shape, size, offset, color, material, name)
	local part = Instance.new("Part")
	part.Name = name or "Cloth"
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = material or M.Fabric
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Massless = true
	part.CastShadow = false
	local body = rig[limb]
	part.CFrame = body.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = body, part
	weld.Parent = part
	part.Parent = rig
	return part
end

-- look: Cloth, Trim, Skin, Hair, Legs, Dress, Long, Bun, Beard, Hat ("cap", "straw", "helm")
local function dress(rig, look, scale)
	local colors = rig:FindFirstChildOfClass("BodyColors")
	if colors then
		colors:Destroy()
	end
	for _, limb in rig:GetChildren() do
		if limb:IsA("MeshPart") then
			local name = limb.Name
			if name == "Head" or name:find("Hand") then
				limb.Color = look.Skin
			elseif name:find("Foot") then
				limb.Color = C(70, 48, 34)
			else
				limb.Material = M.Fabric
				limb.Color = name:find("Leg") and look.Legs or look.Cloth
			end
			limb.CanCollide, limb.CanQuery, limb.CanTouch = false, false, false
		end
	end
	-- Roblox paints the hands like the sleeves, so they get a skin of their own
	for _, side in { "Left", "Right" } do
		local hand = rig[side .. "Hand"]
		hand.Transparency = 1
		add(rig, hand.Name, Block, hand.Size * 1.04, CFrame.new(), look.Skin, M.SmoothPlastic, "Skin")
	end
	local function put(limb, shape, size, offset, color, material, name)
		return add(rig, limb, shape, size * scale, offset.Rotation + offset.Position * scale, color, material, name)
	end
	if look.Dress then
		for i, wide in { 1.7, 2.15, 2.55 } do
			put("LowerTorso", Tube, Vector3.new(0.75, wide + 0.35, wide), CFrame.new(0, 0.55 - i * 0.62, 0) * UP, look.Cloth)
		end
		put("LowerTorso", Tube, Vector3.new(0.14, 2.96, 2.6), CFrame.new(0, -1.62, 0) * UP, look.Trim)
		put("LowerTorso", Block, Vector3.new(1.1, 1.6, 0.1), CFrame.new(0, -0.75, -1.16) * CFrame.Angles(-0.13, 0, 0), C(232, 222, 200))
	else
		put("LowerTorso", Block, Vector3.new(2.1, 0.9, 1.2), CFrame.new(0, -0.4, 0), look.Cloth)
	end
	put("LowerTorso", Block, Vector3.new(2.14, 0.24, 1.26), CFrame.new(0, 0.12, 0), C(84, 54, 34), M.Leather)
	put("UpperTorso", Block, Vector3.new(1.1, 0.22, 1.14), CFrame.new(0, rig.UpperTorso.Size.Y / scale / 2 - 0.05, 0), look.Trim)
	if look.Hair then
		put("Head", Ball, Vector3.new(1.36, 1.36, 1.36), CFrame.new(0, 0.22, 0.15), look.Hair, M.SmoothPlastic)
		if look.Long then
			put("Head", Block, Vector3.new(1.14, 1.3, 0.42), CFrame.new(0, -0.35, 0.52), look.Hair, M.SmoothPlastic)
		elseif look.Bun then
			put("Head", Ball, Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 0.62, 0.6), look.Hair, M.SmoothPlastic)
		end
	end
	if look.Beard then
		put("Head", Ball, Vector3.new(1, 1, 0.6), CFrame.new(0, -0.6, -0.36), look.Hair, M.SmoothPlastic)
	end
	if look.Hat == "straw" then
		put("Head", Tube, Vector3.new(0.12, 2.5, 2.5), CFrame.new(0, 0.52, 0) * UP, C(214, 178, 98))
		put("Head", Tube, Vector3.new(0.6, 1.35, 1.35), CFrame.new(0, 0.8, 0) * UP, C(214, 178, 98))
		put("Head", Tube, Vector3.new(0.16, 1.4, 1.4), CFrame.new(0, 0.62, 0) * UP, look.Trim)
	elseif look.Hat == "cap" then
		put("Head", Ball, Vector3.new(1.6, 1.6, 1.6) * Vector3.new(1, 0.98, 1), CFrame.new(0.05, 0.36, 0.14), look.Trim)
		put("Head", Block, Vector3.new(0.08, 0.8, 0.2), CFrame.new(0.72, 1, 0.2) * CFrame.Angles(0.4, 0, -0.4), C(236, 232, 220))
	elseif look.Hat == "helm" then
		put("Head", Ball, Vector3.new(1.46, 1.46, 1.46), CFrame.new(0, 0.3, 0.06), C(150, 156, 168), M.Metal)
		put("Head", Tube, Vector3.new(0.14, 1.9, 1.9), CFrame.new(0, 0.36, 0) * UP, C(120, 126, 138), M.Metal)
	end
	return put
end

local DRESSES = {} -- what somebody holds, by role

function DRESSES.Lute(put)
	put("UpperTorso", Tube, Vector3.new(0.45, 1.5, 1.5), CFrame.new(0.35, -0.75, -0.95) * CFrame.Angles(0, math.pi / 2, 0), C(196, 128, 62), M.Wood, "Instrument")
	put("UpperTorso", Tube, Vector3.new(0.48, 0.45, 0.45), CFrame.new(0.3, -0.72, -0.96) * CFrame.Angles(0, math.pi / 2, 0), C(60, 38, 26), M.Wood, "Instrument")
	put("UpperTorso", Block, Vector3.new(1.9, 0.22, 0.2), CFrame.new(-0.95, -0.25, -0.98) * CFrame.Angles(0, 0, -0.38), WOOD, M.Wood, "Instrument")
end

function DRESSES.Drum(put)
	put("LowerTorso", Tube, Vector3.new(1.1, 1.5, 1.5), CFrame.new(0, 0.2, -1.35) * CFrame.Angles(0.25, 0, 0) * UP, C(170, 60, 52), M.Wood, "Instrument")
	put("LowerTorso", Tube, Vector3.new(0.12, 1.56, 1.56), CFrame.new(0, 0.74, -1.2) * CFrame.Angles(0.25, 0, 0) * UP, C(236, 224, 196), M.Fabric, "Instrument")
end

function DRESSES.Flute(put)
	put("Head", Tube, Vector3.new(1.9, 0.18, 0.18), CFrame.new(0.55, -0.34, -0.74), BRASS, M.Metal, "Instrument")
end

function DRESSES.Wooer(put)
	local stem = put("RightHand", Block, Vector3.new(0.08, 0.08, 1), CFrame.new(0, -0.15, -0.5), C(82, 130, 62), M.Grass, "Stem")
	stem.Parent = put("RightHand", Ball, Vector3.new(0.42, 0.42, 0.42), CFrame.new(0, -0.15, -1), C(246, 120, 150), M.SmoothPlastic, "Flower")
end

function DRESSES.Maiden(put)
	put("Head", Ball, Vector3.new(0.46, 0.46, 0.46), CFrame.new(0.58, 0.42, -0.32), C(246, 120, 150), M.SmoothPlastic, "HairFlower").Transparency = 1
end

function DRESSES.Cook(put)
	put("RightHand", Tube, Vector3.new(2.2, 0.14, 0.14), CFrame.new(0, -0.8, -0.2) * UP, WOOD, M.Wood, "Spoon")
	put("Head", Ball, Vector3.new(1.5, 1.5, 1.5), CFrame.new(0, 0.62, 0.05), C(240, 236, 226))
end

function DRESSES.Guard(put)
	put("LeftHand", Tube, Vector3.new(7.4, 0.2, 0.2), CFrame.new(0, 1.2, -0.3) * UP, WOOD, M.Wood, "Spear")
	put("LeftHand", Block, Vector3.new(0.5, 0.5, 0.12), CFrame.new(0, 5, -0.3) * CFrame.Angles(0, 0, math.pi / 4), C(180, 186, 198), M.Metal, "Spear")
	put("UpperTorso", Block, Vector3.new(1.3, 1.5, 0.12), CFrame.new(0, -0.1, -0.6), C(232, 176, 70))
	put("UpperTorso", Ball, Vector3.new(0.66, 0.66, 0.2), CFrame.new(0, 0, -0.66), C(200, 60, 44))
end

function DRESSES.Lamplighter(put)
	put("RightHand", Tube, Vector3.new(4.6, 0.14, 0.14), CFrame.new(0, 0, -1.6) * CFrame.Angles(0, math.pi / 2, 0), BRASS, M.Metal, "Pole")
	put("RightHand", Ball, Vector3.new(0.34, 0.34, 0.34), CFrame.new(0, 0, -3.9), C(255, 196, 110), M.Neon, "Pole")
end

function DRESSES.Storyteller(put)
	put("LeftHand", Tube, Vector3.new(4.8, 0.2, 0.2), CFrame.new(0, 0.8, 0) * UP, WOOD, M.Wood, "Staff")
end

-- list: { Role, Group, Slot, At = CFrame on the ground, Scale, Look, Extra = attributes }
function Villagers.build(parent, list)
	local folder = Instance.new("Folder")
	folder.Name = "Villagers"
	folder.Parent = parent
	for index, person in list do
		local size = person.Scale or 1
		local look = person.Look or {}
		local female = look.Dress
		look.Cloth = look.Cloth or CLOTHS[index % #CLOTHS + 1]
		look.Trim = look.Trim or TRIMS[index % #TRIMS + 1]
		look.Skin = look.Skin or SKINS[index % #SKINS + 1]
		look.Hair = look.Hair or HAIRS[index * 2 % #HAIRS + 1]
		look.Legs = look.Legs or (female and look.Skin or C(80, 62, 48))
		local shape = Instance.new("HumanoidDescription")
		shape.HeightScale = (female and 0.95 or 1.02) * size
		shape.WidthScale = (female and 0.8 or 0.9) * size
		shape.DepthScale = 0.9 * size
		shape.HeadScale = size < 0.9 and size * 1.2 or size
		local ok, rig = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, shape, Enum.HumanoidRigType.R15)
		if not ok then
			warn("[Grimwatch] A villager stayed at home: " .. tostring(rig))
			continue
		end
		rig.Name = person.Role
		local root = rig.HumanoidRootPart
		root.Anchored = true
		root.CanCollide, root.CanQuery, root.CanTouch = false, false, false
		local humanoid = rig.Humanoid
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.EvaluateStateMachine = false
		local put = dress(rig, look, size)
		if DRESSES[person.Role] then
			DRESSES[person.Role](put)
		end
		local home = person.At * CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2 + (person.Up or 0), 0)
		rig:PivotTo(home)
		rig:SetAttribute("Role", person.Role)
		rig:SetAttribute("Group", person.Group)
		rig:SetAttribute("Slot", person.Slot or 1)
		rig:SetAttribute("Home", home)
		for name, value in person.Extra or {} do
			rig:SetAttribute(name, value)
		end
		rig.Parent = folder
		if index % 4 == 0 then
			task.wait()
		end
	end
	return folder
end

return Villagers
