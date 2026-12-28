-- Armour that is worn: how each piece looks on a body, and as a picture. Five places, three kinds:
-- 1 leather, 2 iron, 3 sunguard. Every piece is built around the limb it covers, so it fits every avatar.
-- Armour.wear(character, id) puts one on. Armour.parts(id) is for the pictures in ItemLook.

local Armour = {}

Armour.Slots = { "Head", "Chest", "Legs", "Hands", "Feet" }

local M = Enum.Material
local C = Color3.fromRGB
local Ball, Block, Tube = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder
local UP = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder that stands
local FRONT = CFrame.Angles(0, math.pi / 2, 0) -- a flat disc that looks forward
local at = CFrame.new
local V = Vector3.new

local function tilt(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local KINDS = {
	{ Main = C(112, 76, 48), Mat = M.Leather, Trim = C(82, 52, 34), TrimMat = M.Leather, Stud = C(196, 150, 74), Under = C(94, 62, 40) },
	{ Main = C(150, 158, 172), Mat = M.Metal, Trim = C(98, 104, 116), TrimMat = M.Metal, Stud = C(196, 150, 74), Under = C(84, 88, 98) },
	{ Main = C(66, 82, 124), Mat = M.Metal, Trim = C(248, 194, 58), TrimMat = M.Metal, Stud = C(255, 170, 80), Under = C(44, 54, 84) },
}

-- Each draws its parts with put(limb, shape, size, offset, color, material). s(limb) is the size of a limb
local DRAW = {}

function DRAW.Head(kind, k, s, put)
	local h = s("Head")
	local u = h.X / 1.2
	local up = h.Y * 0.24
	local function on(shape, size, offset, color, material)
		put("Head", shape, size * u, at(0, up, 0) * (offset.Rotation + offset.Position * u), color, material)
	end
	if kind == 1 then
		on(Ball, V(1.46, 1.46, 1.46), at(0, 0.1, 0.04), k.Main, k.Mat)
		on(Tube, V(0.2, 1.54, 1.54), at(0, 0.02, 0.03) * UP, k.Trim, k.TrimMat)
		on(Block, V(0.1, 0.1, 1.44), at(0, 0.74, 0.04) * tilt(0, 0, 0), k.Trim, k.TrimMat)
		on(Ball, V(0.2, 0.2, 0.2), at(0, 0.02, -0.74), k.Stud, M.Metal)
		for _, side in { -1, 1 } do
			on(Block, V(0.12, 0.72, 0.5), at(0.7 * side, -0.34, 0.06) * tilt(0, 0, 5 * side), k.Main, k.Mat)
		end
		return
	end
	on(Ball, V(1.5, 1.5, 1.5), at(0, 0.12, 0.03), k.Main, k.Mat)
	on(Tube, V(0.2, 1.6, 1.6), at(0, 0.06, 0.02) * UP, kind == 2 and k.Stud or k.Trim, M.Metal)
	on(Block, V(0.18, 0.75, 0.14), at(0, -0.12, -0.72), kind == 2 and k.Stud or k.Trim, M.Metal)
	for _, side in { -1, 1 } do
		on(Block, V(0.12, 0.7, 0.62), at(0.72 * side, -0.35, -0.02), k.Main, k.Mat)
		if kind == 3 then
			on(Block, V(0.14, 0.16, 0.66), at(0.73 * side, -0.66, -0.02), k.Trim, M.Metal)
			for feather = 0, 2 do -- the wings of the sun
				on(Block, V(0.09, 0.9 - feather * 0.2, 0.24), at((0.82 + feather * 0.05) * side, 0.62 - feather * 0.16, 0.1 + feather * 0.26) * tilt(-24 - feather * 14, 0, -12 * side), k.Trim, M.Metal)
			end
		end
	end
	if kind == 2 then
		on(Block, V(0.14, 0.24, 1.3), at(0, 0.84, 0.05), C(168, 44, 42), M.Fabric)
	else
		on(Block, V(0.12, 0.34, 1.36), at(0, 0.86, 0.05), k.Trim, M.Metal)
		on(Block, V(0.28, 0.28, 0.12), at(0, 0.3, -0.76) * tilt(0, 0, 45), k.Stud, M.Neon)
	end
end

function DRAW.Chest(kind, k, s, put)
	local t, a = s("UpperTorso"), s("LeftUpperArm")
	local u = t.X / 2
	put("UpperTorso", Block, V(t.X * 1.1, t.Y * 0.98, t.Z * 1.18), at(0, 0, 0), k.Main, k.Mat)
	put("UpperTorso", Block, V(t.X * 0.62, 0.24 * u, t.Z * 1.24), at(0, t.Y * 0.47, 0), k.Trim, k.TrimMat)
	put("UpperTorso", Block, V(t.X * 1.13, 0.2 * u, t.Z * 1.22), at(0, -t.Y * 0.42, 0), k.Trim, k.TrimMat)
	local face = -t.Z * 0.6
	if kind == 1 then
		for i = -1, 1 do -- laces
			put("UpperTorso", Block, V(0.5 * u, 0.08 * u, 0.06 * u), at(0, i * t.Y * 0.2, face) * tilt(0, 0, i % 2 == 0 and 24 or -24), C(222, 206, 168), M.Fabric)
		end
		put("UpperTorso", Block, V(0.08 * u, t.Y * 0.74, 0.04 * u), at(0, 0, face), k.Trim, k.TrimMat)
	elseif kind == 2 then
		put("UpperTorso", Block, V(t.X * 0.8, t.Y * 0.46, 0.14 * u), at(0, t.Y * 0.14, face), k.Main, k.Mat)
		put("UpperTorso", Block, V(0.12 * u, t.Y * 0.8, 0.12 * u), at(0, 0, face - 0.08 * u), k.Trim, k.TrimMat)
		for _, side in { -1, 1 } do
			put("UpperTorso", Ball, V(0.18, 0.18, 0.18) * u, at(t.X * 0.36 * side, t.Y * 0.3, face - 0.06 * u), k.Stud, M.Metal)
		end
	else
		put("UpperTorso", Block, V(t.X * 0.84, t.Y * 0.5, 0.14 * u), at(0, t.Y * 0.12, face), k.Main, k.Mat)
		put("UpperTorso", Tube, V(0.12, 0.92, 0.92) * u, at(0, t.Y * 0.1, face - 0.08 * u) * FRONT, k.Trim, M.Metal)
		put("UpperTorso", Tube, V(0.14, 0.5, 0.5) * u, at(0, t.Y * 0.1, face - 0.11 * u) * FRONT, k.Stud, M.Neon)
		for ray = 0, 3 do
			put("UpperTorso", Block, V(1.24, 0.1, 0.08) * u, at(0, t.Y * 0.1, face - 0.06 * u) * tilt(0, 0, ray * 45), k.Trim, M.Metal)
		end
	end
	for _, side in { "Left", "Right" } do
		local way = side == "Left" and -1 or 1
		local limb = side .. "UpperArm"
		if kind == 1 then
			put(limb, Block, V(a.X * 1.16, a.Y * 0.42, a.Z * 1.16), at(0, a.Y * 0.32, 0), k.Main, k.Mat)
			put(limb, Block, V(a.X * 1.2, 0.1 * u, a.Z * 1.2), at(0, a.Y * 0.1, 0), k.Trim, k.TrimMat)
		else
			local wide = math.max(a.X, a.Z) * 1.42
			put(limb, Ball, V(wide, wide, wide), at(0.06 * u * way, a.Y * 0.26, 0), k.Main, k.Mat)
			put(limb, Block, V(a.X * 1.3, 0.14 * u, a.Z * 1.3), at(0.04 * u * way, a.Y * 0.02, 0) * tilt(0, 0, -8 * way), kind == 3 and k.Trim or k.Under, M.Metal)
			if kind == 3 then
				put(limb, Block, V(0.16 * u, 0.5 * u, a.Z * 0.9), at(0.42 * u * way, a.Y * 0.52, 0) * tilt(0, 0, -24 * way), k.Trim, M.Metal)
			end
		end
	end
end

function DRAW.Legs(kind, k, s, put)
	local t, leg, shin = s("LowerTorso"), s("LeftUpperLeg"), s("LeftLowerLeg")
	local u = t.X / 2
	put("LowerTorso", Block, V(t.X * 1.08, t.Y * 1.1, t.Z * 1.14), at(0, -t.Y * 0.05, 0), k.Main, k.Mat)
	put("LowerTorso", Block, V(t.X * 1.12, 0.2 * u, t.Z * 1.2), at(0, t.Y * 0.4, 0), k.Trim, k.TrimMat)
	put("LowerTorso", Block, V(0.34, 0.3, 0.1) * u, at(0, t.Y * 0.4, -t.Z * 0.62), k.Stud, kind == 3 and M.Neon or M.Metal)
	for _, side in { "Left", "Right" } do
		local way = side == "Left" and -1 or 1
		put(side .. "UpperLeg", Block, V(leg.X * 1.1, leg.Y * 0.98, leg.Z * 1.12), at(0.02 * u * way, 0, 0), kind == 1 and k.Under or k.Main, k.Mat)
		if kind == 1 then
			put(side .. "UpperLeg", Block, V(0.08 * u, leg.Y * 0.9, leg.Z * 1.16), at(leg.X * 0.54 * way, 0, 0), k.Trim, k.TrimMat)
			put(side .. "LowerLeg", Block, V(leg.X * 0.8, shin.Y * 0.3, 0.12 * u), at(0, shin.Y * 0.36, -shin.Z * 0.54), k.Trim, k.TrimMat)
		else
			put("LowerTorso", Block, V(0.14 * u, 0.9 * u, t.Z * 0.96), at(t.X * 0.55 * way, -t.Y * 0.6 - 0.2 * u, 0) * tilt(0, 0, 12 * way), k.Main, k.Mat) -- the plate over the hip
			put("LowerTorso", Block, V(0.16 * u, 0.12 * u, t.Z * 1), at(t.X * 0.55 * way + 0.09 * u * way, -t.Y * 0.6 - 0.62 * u, 0) * tilt(0, 0, 12 * way), k.Trim, M.Metal)
			put(side .. "LowerLeg", Ball, V(0.72, 0.72, 0.72) * u, at(0, shin.Y * 0.42, -shin.Z * 0.3), kind == 3 and k.Trim or k.Main, M.Metal)
			if kind == 3 then
				put(side .. "UpperLeg", Block, V(0.14 * u, leg.Y * 0.7, 0.08 * u), at(0, 0, -leg.Z * 0.58), k.Trim, M.Metal)
			end
		end
	end
end

function DRAW.Hands(kind, k, s, put)
	local h, a = s("LeftHand"), s("LeftLowerArm")
	local u = a.X
	for _, side in { "Left", "Right" } do
		local way = side == "Left" and -1 or 1
		put(side .. "Hand", Block, V(h.X * 1.04, h.Y * 0.8, h.Z * 1.04), at(0, -h.Y * 0.04, 0), k.Main, k.Mat)
		put(side .. "Hand", Block, V(h.X * 0.36, h.Y * 0.44, h.Z * 0.34), at(-h.X * 0.2 * way, h.Y * 0.06, -h.Z * 0.6) * tilt(-14, 0, 0), k.Main, k.Mat) -- the thumb
		put(side .. "LowerArm", Block, V(a.X * 1.05, a.Y * 0.56, a.Z * 1.05), at(0, -a.Y * 0.14, 0), kind == 1 and k.Under or k.Main, k.Mat)
		put(side .. "LowerArm", Block, V(a.X * 1.18, a.Y * 0.12, a.Z * 1.18), at(0, a.Y * 0.16, 0), k.Trim, k.TrimMat)
		if kind == 1 then
			put(side .. "LowerArm", Block, V(a.X * 1.1, 0.08 * u, a.Z * 1.1), at(0, -a.Y * 0.2, 0), k.Trim, k.TrimMat)
		else
			put(side .. "Hand", Block, V(0.1 * u, h.Y * 0.5, h.Z * 0.76), at(h.X * 0.54 * way, 0, 0), kind == 3 and k.Trim or k.Under, M.Metal)
			if kind == 3 then
				put(side .. "LowerArm", Block, V(0.08 * u, a.Y * 0.3, a.Z * 0.3), at(a.X * 0.55 * way, -a.Y * 0.14, 0) * tilt(45, 0, 0), k.Stud, M.Neon)
			end
		end
	end
end

function DRAW.Feet(kind, k, s, put)
	local f, shin = s("LeftFoot"), s("LeftLowerLeg")
	local u = shin.X
	for _, side in { "Left", "Right" } do
		put(side .. "Foot", Block, V(f.X * 1.14, f.Y * 1.1, f.Z * 1.24), at(0, 0.02 * u, -f.Z * 0.06), k.Main, k.Mat)
		put(side .. "Foot", Block, V(f.X * 1.2, 0.1 * u, f.Z * 1.32), at(0, -f.Y * 0.44, -f.Z * 0.06), kind == 1 and k.Trim or k.Under, k.TrimMat)
		put(side .. "LowerLeg", Block, V(shin.X * 1.13, shin.Y * 0.62, shin.Z * 1.13), at(0, -shin.Y * 0.22, 0), kind == 1 and k.Under or k.Main, k.Mat)
		put(side .. "LowerLeg", Block, V(shin.X * 1.22, 0.16 * u, shin.Z * 1.22), at(0, shin.Y * 0.1, 0), k.Trim, k.TrimMat)
		if kind == 1 then
			put(side .. "LowerLeg", Block, V(shin.X * 1.18, 0.1 * u, shin.Z * 1.18), at(0, -shin.Y * 0.24, 0), k.Trim, k.TrimMat)
		else
			put(side .. "LowerLeg", Block, V(0.14 * u, shin.Y * 0.56, 0.12 * u), at(0, -shin.Y * 0.2, -shin.Z * 0.58), kind == 3 and k.Trim or k.Under, M.Metal)
			put(side .. "Foot", Block, V(f.X * 1.18, f.Y * 0.7, 0.24 * u), at(0, 0, -f.Z * 0.6), kind == 3 and k.Trim or k.Under, M.Metal)
		end
	end
end

-- A fur collar and a cape down the back
function DRAW.Cloak(_, _, s, put)
	local t = s("UpperTorso")
	local u = t.X / 2
	local cloth, fur = C(112, 62, 52), C(190, 164, 134)
	put("UpperTorso", Block, V(t.X * 1.2, 0.36 * u, t.Z * 1.36), at(0, t.Y * 0.46, 0.04 * u), fur, M.Fabric)
	put("UpperTorso", Block, V(t.X * 1.06, 2.9 * u, 0.14 * u), at(0, t.Y * 0.44 - 1.42 * u, t.Z * 0.62 + 0.28 * u) * tilt(-8, 0, 0), cloth, M.Fabric)
	put("UpperTorso", Block, V(t.X * 1.1, 0.24 * u, 0.2 * u), at(0, t.Y * 0.44 - 2.78 * u, t.Z * 0.62 + 0.48 * u) * tilt(-8, 0, 0), fur, M.Fabric)
	put("UpperTorso", Ball, V(0.3, 0.3, 0.3) * u, at(0, t.Y * 0.4, -t.Z * 0.72), C(206, 160, 84), M.Metal)
end

-- Silk over the shoulders, with a spider of silver
function DRAW.Mantle(_, _, s, put)
	local t = s("UpperTorso")
	local la = s("LeftUpperArm")
	local ra = la
	local u = t.X / 2
	local pearl = C(226, 230, 238)
	local hem = C(164, 184, 212)
	local silver = C(204, 212, 224)

	-- Neck scarf and front drape
	put("UpperTorso", Block, V(t.X * 1.28, 0.32 * u, t.Z * 1.44), at(0, t.Y * 0.52, 0.02 * u), pearl, M.SmoothPlastic)
	put("UpperTorso", Block, V(t.X * 0.5, 0.44 * u, 0.14 * u), at(0, t.Y * 0.32, -t.Z * 0.66 - 0.14 * u) * tilt(10, 0, 0), pearl, M.SmoothPlastic)
	put("UpperTorso", Block, V(t.X * 0.5, 0.12 * u, 0.15 * u), at(0, t.Y * 0.08, -t.Z * 0.66 - 0.18 * u) * tilt(10, 0, 0), hem, M.SmoothPlastic)

	-- Shoulder flaps on arms
	put("LeftUpperArm", Block, V(la.X * 1.28, la.Y * 0.46, la.Z * 1.32), at(-la.X * 0.14, la.Y * 0.28, 0) * tilt(0, 0, -14), pearl, M.SmoothPlastic)
	put("LeftUpperArm", Block, V(la.X * 1.3, la.Y * 0.12, la.Z * 1.34), at(-la.X * 0.2, la.Y * 0.02, 0) * tilt(0, 0, -14), hem, M.SmoothPlastic)
	put("RightUpperArm", Block, V(ra.X * 1.28, ra.Y * 0.46, ra.Z * 1.32), at(ra.X * 0.14, ra.Y * 0.28, 0) * tilt(0, 0, 14), pearl, M.SmoothPlastic)
	put("RightUpperArm", Block, V(ra.X * 1.3, ra.Y * 0.12, ra.Z * 1.34), at(ra.X * 0.2, ra.Y * 0.02, 0) * tilt(0, 0, 14), hem, M.SmoothPlastic)

	-- Pointed short back ending at the belt
	put("UpperTorso", Block, V(t.X * 1.18, 1.12 * u, 0.14 * u), at(0, t.Y * 0.44 - 0.54 * u, t.Z * 0.68 + 0.26 * u) * tilt(-10, 0, 0), pearl, M.SmoothPlastic)
	put("UpperTorso", Block, V(t.X * 0.62, t.X * 0.62, 0.13 * u), at(0, t.Y * 0.44 - 0.92 * u, t.Z * 0.68 + 0.36 * u) * tilt(-10, 0, 45), pearl, M.SmoothPlastic)
	put("UpperTorso", Block, V(t.X * 0.66, t.X * 0.66, 0.11 * u), at(0, t.Y * 0.44 - 1.0 * u, t.Z * 0.68 + 0.35 * u) * tilt(-10, 0, 45), hem, M.SmoothPlastic)

	-- Silver spider brooch
	local broochZ = -t.Z * 0.66 - 0.22 * u
	local broochY = t.Y * 0.34
	put("UpperTorso", Ball, V(0.2 * u, 0.26 * u, 0.12 * u), at(0, broochY, broochZ) * tilt(10, 0, 0), silver, M.Metal)
	put("UpperTorso", Block, V(0.46 * u, 0.05 * u, 0.07 * u), at(0, broochY, broochZ) * tilt(10, 0, 36), silver, M.Metal)
	put("UpperTorso", Block, V(0.48 * u, 0.05 * u, 0.07 * u), at(0, broochY, broochZ) * tilt(10, 0, 0), silver, M.Metal)
	put("UpperTorso", Block, V(0.46 * u, 0.05 * u, 0.07 * u), at(0, broochY, broochZ) * tilt(10, 0, -36), silver, M.Metal)
end

-- "Chest2" -> "Chest", 2
local function split(id)
	local slot, kind = id:match("^(%a+)(%d)$")
	return slot or id, tonumber(kind)
end

local function draw(id, size, put)
	local slot, kind = split(id)
	DRAW[slot](kind, KINDS[kind], size, put)
end

function Armour.isPiece(id)
	local slot, kind = split(id)
	return DRAW[slot] ~= nil and (kind == nil or KINDS[kind] ~= nil) and (kind ~= nil or slot == "Cloak" or slot == "Mantle")
end

local function make(shape, size, color, material)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = material
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return part
end

-- Puts one piece on a character. Returns the model
function Armour.wear(character, id)
	local model = Instance.new("Model")
	model.Name = id
	draw(id, function(limb)
		local part = character:FindFirstChild(limb)
		return part and part.Size or Vector3.one
	end, function(limb, shape, size, offset, color, material)
		local body = character:FindFirstChild(limb)
		if not body then
			return
		end
		local part = make(shape, size, color, material)
		part.Name = limb
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Massless = true
		part.CastShadow = false
		part.CFrame = body.CFrame * offset
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0 = body, part, offset
		weld.Parent = part
		part.Parent = model
	end)
	model.Parent = character
	return model
end

-- A body to draw the pictures on
local BODY = {
	Head = { V(1.2, 1.2, 1.2), V(0, 2.2, 0) },
	UpperTorso = { V(1.9, 2.2, 1), V(0, 1.1, 0) },
	LowerTorso = { V(1.8, 0.5, 0.9), V(0, -0.1, 0) },
	LeftUpperArm = { V(0.85, 1.2, 0.9), V(-1.32, 1.5, 0) },
	LeftLowerArm = { V(0.8, 1.5, 0.8), V(-0.8, 0, 0) },
	LeftHand = { V(0.74, 0.95, 0.5), V(-0.8, -0.95, 0) },
	LeftUpperLeg = { V(0.72, 1.7, 0.8), V(-0.6, -1.15, 0) },
	LeftLowerLeg = { V(0.72, 1.7, 0.75), V(-0.6, -2.7, 0) },
	LeftFoot = { V(0.76, 0.5, 1.5), V(-0.6, -3.65, -0.34) },
}

function Armour.parts(id)
	local list = { make(Block, V(0.05, 0.05, 0.05), Color3.new(), M.SmoothPlastic) }
	list[1].Transparency = 1
	local middle = Vector3.zero
	draw(id, function(limb)
		return BODY[limb][1]
	end, function(limb, shape, size, offset, color, material)
		local way = 1
		if limb:sub(1, 5) == "Right" then
			limb, way = "Left" .. limb:sub(6), -1
		end
		local place = BODY[limb][2]
		local part = make(shape, size, color, material)
		part.CFrame = CFrame.Angles(0, math.pi, 0) * at(place.X * way, place.Y, place.Z) * offset
		table.insert(list, part)
		middle += part.Position
	end)
	list[1].CFrame = at(middle / (#list - 1)) -- the picture turns around it
	return list
end

return Armour
