-- How every item, gun and piece of ammo looks: on the ground, in the hand and in the bag.
-- A mesh from ReplicatedStorage.Models when there is one, otherwise a few simple blocks.
-- ItemLook.make(id) gives one anchored part, maybe with smaller parts inside it.
-- Guns point to -Z and have their origin at the trigger. Axes and swords stand upright.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armour = require(script.Parent:WaitForChild("Armour"))

local ItemLook = {}

local WOOD = Color3.fromRGB(96, 62, 38)
local DARK_WOOD = Color3.fromRGB(62, 40, 28)
local IRON = Color3.fromRGB(104, 108, 118)
local DARK_IRON = Color3.fromRGB(56, 58, 66)
local BRASS = Color3.fromRGB(196, 150, 74)
local LINEN = Color3.fromRGB(228, 216, 186)
local LEAF = Color3.fromRGB(92, 146, 70)

local M = Enum.Material
local Ball, Block, Tube = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder

local function part(shape, size, cframe, color, material)
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or M.SmoothPlastic
	return p
end

-- A cylinder along Z, or upright
local function barrel(length, width, cframe, color, material)
	return part(Tube, Vector3.new(length, width, width), cframe * CFrame.Angles(0, math.pi / 2, 0), color, material)
end
local function post(height, width, cframe, color, material)
	return part(Tube, Vector3.new(height, width, width), cframe * CFrame.Angles(0, 0, math.pi / 2), color, material)
end

local at = CFrame.new
local function tilt(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- Items that are only a mesh: template, scale
local MESH = {
	Log = { "Log", 1.35 },
	Coal = { "Coal", 0.95 },
	Iron = { "Iron", 0.95 },
	Pelt = { "Pelt", 1.35 },
	Turnip = { "Turnip", 1 },
	RawMeat = { "RawMeat", Vector3.new(2, 3.4, 1.7) },
	CookedMeat = { "CookedMeat", Vector3.new(2, 3.4, 1.7) },
	Berries = { "Berries", 1 },
	Stew = { "StewBowl", 1 },
	Bandage = { "Bandage", 1 },
	Medkit = { "Medkit", 1 },
	Powder = { "Powder", 1 },
	Axe = { "Axe", 1.15 },
	Axe2 = { "Axe", 1.4 },
	Axe3 = { "Broadaxe", 1 },
	Axe4 = { "SunAxe", 1 },
	Sword = { "Sword", 1.15 },
	Sword2 = { "Sword", 1.4 },
	Sword3 = { "Greatsword", 1.25 },
	Lantern = { "Lantern", 1 },
	-- Only for the pictures at the Craft Table
	CookPot = { "Cauldron", 1 },
	Table = { "Workbench", 1 },
}

-- Items made of blocks, or what to show while a mesh is missing. The first part is the main one
local BLOCKS = {}

function BLOCKS.Pelt()
	return { part(Tube, Vector3.new(1.9, 1.1, 1.1), at(), Color3.fromRGB(150, 118, 92), M.Fabric) }
end

-- Spider silk and what is made of it
local SILK_WHITE = Color3.fromRGB(240, 244, 252)
local SILK_SHADOW = Color3.fromRGB(174, 192, 218)
local SILK_SILVER = Color3.fromRGB(208, 218, 232)
local WAX_RED = Color3.fromRGB(168, 42, 42)

function BLOCKS.Silk()
	return {
		barrel(1.5, 0.5, at() * tilt(0, 14, 0), SILK_WHITE, M.SmoothPlastic),
		part(Ball, Vector3.new(0.76, 0.64, 0.94), at(0.08, 0.04, -0.44) * tilt(10, -18, 8), SILK_WHITE, M.SmoothPlastic),
		part(Ball, Vector3.new(0.76, 0.64, 0.94), at(-0.08, 0.04, 0.44) * tilt(-10, -18, -8), SILK_WHITE, M.SmoothPlastic),
		barrel(1.38, 0.4, at(-0.14, -0.08, 0) * tilt(-6, -16, 0), SILK_SHADOW, M.SmoothPlastic),
		part(Ball, Vector3.new(0.56, 0.44, 0.82), at(0.14, -0.1, 0.36) * tilt(0, 16, 0), SILK_SHADOW, M.SmoothPlastic),
		part(Ball, Vector3.new(0.56, 0.44, 0.82), at(-0.14, -0.1, -0.36) * tilt(0, 16, 0), SILK_SHADOW, M.SmoothPlastic),
		barrel(0.22, 0.58, at(), Color3.fromRGB(145, 165, 196), M.SmoothPlastic),
		part(Ball, Vector3.new(0.22, 0.18, 0.22), at(0, 0.27, 0), LINEN, M.SmoothPlastic),
	}
end

function BLOCKS.SilkDressing()
	return {
		part(Block, Vector3.new(1.45, 0.34, 1.2), at(), SILK_WHITE, M.SmoothPlastic),
		part(Block, Vector3.new(1.36, 0.16, 0.92), at(0, 0.22, -0.12) * tilt(3, 0, 0), Color3.fromRGB(248, 250, 255), M.SmoothPlastic),
		barrel(1.36, 0.18, at(0, 0.22, 0.34) * tilt(0, 90, 0), SILK_SHADOW, M.SmoothPlastic),
		part(Block, Vector3.new(0.24, 0.54, 1.24), at(-0.2, 0.04, 0), LINEN, M.SmoothPlastic),
		part(Block, Vector3.new(0.54, 0.06, 0.82), at(0.32, 0.32, -0.04) * tilt(4, 28, -8), LEAF, M.SmoothPlastic),
		part(Block, Vector3.new(0.34, 0.05, 0.4), at(0.48, 0.34, -0.42) * tilt(6, 28, -8), LEAF, M.SmoothPlastic),
		barrel(0.3, 0.07, at(0.14, 0.3, 0.38) * tilt(0, 28, 0), Color3.fromRGB(76, 118, 52), M.Wood),
		post(0.1, 0.38, at(-0.2, 0.33, 0.08), WAX_RED, M.SmoothPlastic),
		post(0.13, 0.23, at(-0.2, 0.33, 0.08), Color3.fromRGB(138, 30, 30), M.SmoothPlastic),
	}
end

function BLOCKS.SilkString()
	return {
		part(Block, Vector3.new(0.56, 0.2, 1.35), at(), WOOD, M.Wood),
		part(Block, Vector3.new(0.96, 0.24, 0.24), at(0, 0, -0.62), WOOD, M.Wood),
		part(Block, Vector3.new(0.96, 0.24, 0.24), at(0, 0, 0.62), WOOD, M.Wood),
		part(Block, Vector3.new(0.72, 0.36, 0.72), at(), SILK_SILVER, M.SmoothPlastic),
		barrel(0.55, 0.09, at(0.54, 0.06, -0.14) * tilt(0, 72, 0), SILK_WHITE, M.SmoothPlastic),
		barrel(0.55, 0.09, at(0.54, 0.06, 0.14) * tilt(0, -72, 0), SILK_WHITE, M.SmoothPlastic),
		barrel(0.26, 0.09, at(0.78, 0.06, 0), SILK_WHITE, M.SmoothPlastic),
		barrel(0.55, 0.09, at(-0.54, 0.06, -0.14) * tilt(0, -72, 0), SILK_WHITE, M.SmoothPlastic),
		barrel(0.55, 0.09, at(-0.54, 0.06, 0.14) * tilt(0, 72, 0), SILK_WHITE, M.SmoothPlastic),
		barrel(0.26, 0.09, at(-0.78, 0.06, 0), SILK_WHITE, M.SmoothPlastic),
	}
end

function BLOCKS.WebSnare()
	return {
		barrel(1.56, 0.13, at() * tilt(0, 45, 0), SILK_WHITE, M.SmoothPlastic),
		barrel(1.56, 0.13, at() * tilt(0, -45, 0), SILK_WHITE, M.SmoothPlastic),
		post(0.78, 0.14, at(0.6, 0.06, 0.6) * tilt(16, 0, -16), WOOD, M.Wood),
		post(0.78, 0.14, at(-0.6, 0.06, 0.6) * tilt(16, 0, 16), WOOD, M.Wood),
		post(0.78, 0.14, at(0.6, 0.06, -0.6) * tilt(-16, 0, -16), WOOD, M.Wood),
		post(0.78, 0.14, at(-0.6, 0.06, -0.6) * tilt(-16, 0, 16), WOOD, M.Wood),
		barrel(1.16, 0.12, at(0, 0.04, 0.58) * tilt(0, 90, 0), SILK_WHITE, M.SmoothPlastic),
		barrel(1.16, 0.12, at(0, 0.04, -0.58) * tilt(0, 90, 0), SILK_WHITE, M.SmoothPlastic),
		barrel(1.16, 0.12, at(0.58, 0.04, 0), SILK_WHITE, M.SmoothPlastic),
		barrel(1.16, 0.12, at(-0.58, 0.04, 0), SILK_WHITE, M.SmoothPlastic),
	}
end

function BLOCKS.Turnip()
	return {
		part(Ball, Vector3.new(1.2, 1.2, 1.2), at(), Color3.fromRGB(196, 150, 190)),
		part(Block, Vector3.new(0.5, 0.8, 0.12), at(0, 0.85, 0), LEAF),
	}
end

function BLOCKS.Bread()
	return {
		part(Ball, Vector3.new(1.25, 1.25, 1.25), at(), Color3.fromRGB(190, 134, 70)),
		part(Ball, Vector3.new(1.15, 1.15, 1.15), at(0.45, -0.02, 0), Color3.fromRGB(190, 134, 70)),
		part(Block, Vector3.new(0.1, 0.1, 0.8), at(0, 0.6, 0), Color3.fromRGB(232, 196, 136)),
		part(Block, Vector3.new(0.1, 0.1, 0.8), at(0.45, 0.55, 0), Color3.fromRGB(232, 196, 136)),
	}
end

function BLOCKS.Berries()
	local red = Color3.fromRGB(206, 44, 62)
	return {
		part(Ball, Vector3.new(0.62, 0.62, 0.62), at(), red),
		part(Ball, Vector3.new(0.58, 0.58, 0.58), at(0.45, -0.05, 0.1), red),
		part(Ball, Vector3.new(0.58, 0.58, 0.58), at(0.18, 0.02, -0.45), Color3.fromRGB(178, 34, 58)),
		part(Ball, Vector3.new(0.54, 0.54, 0.54), at(0.22, 0.4, -0.1), red),
		part(Block, Vector3.new(0.9, 0.08, 0.4), at(0.15, 0.72, 0) * tilt(10, 30, 14), LEAF),
		part(Block, Vector3.new(0.7, 0.08, 0.36), at(0.2, 0.7, 0.1) * tilt(-12, -50, 10), LEAF),
	}
end

function BLOCKS.Stew()
	return {
		post(0.65, 1.6, at(), WOOD, M.Wood),
		post(0.1, 1.36, at(0, 0.3, 0), Color3.fromRGB(196, 116, 48)),
		part(Block, Vector3.new(0.3, 0.2, 0.3), at(0.25, 0.4, 0.2) * tilt(20, 30, 0), Color3.fromRGB(226, 130, 52)),
		part(Block, Vector3.new(0.34, 0.2, 0.3), at(-0.3, 0.4, -0.1) * tilt(0, 60, 14), Color3.fromRGB(136, 76, 46)),
		part(Block, Vector3.new(0.26, 0.16, 0.26), at(0.05, 0.4, -0.35) * tilt(0, 10, 14), LEAF),
	}
end

function BLOCKS.Bandage()
	return {
		barrel(1.05, 1.05, at(), LINEN, M.Fabric),
		barrel(1.07, 0.4, at(), Color3.fromRGB(196, 180, 146), M.Fabric),
		barrel(0.24, 1.1, at(), LEAF, M.Fabric),
		part(Block, Vector3.new(0.7, 0.08, 1), at(0.5, -0.5, 0) * tilt(0, 0, -6), LINEN, M.Fabric),
	}
end

function BLOCKS.Medkit()
	return {
		part(Block, Vector3.new(1.8, 1.1, 1.1), at(), Color3.fromRGB(120, 74, 44), M.Leather),
		part(Block, Vector3.new(1.9, 0.3, 1.2), at(0, 0.5, 0), Color3.fromRGB(92, 56, 36), M.Leather),
		part(Tube, Vector3.new(0.1, 0.8, 0.8), at(0, 0, -0.56) * tilt(0, 90, 0), LINEN, M.Fabric),
		part(Block, Vector3.new(0.18, 0.5, 0.1), at(0, 0, -0.63) * tilt(0, 0, 24), LEAF),
		part(Block, Vector3.new(0.18, 0.42, 0.1), at(0.12, 0.02, -0.64) * tilt(0, 0, -34), LEAF),
		barrel(0.9, 0.42, at(-0.45, 0.78, 0), LINEN, M.Fabric),
		post(0.5, 0.34, at(0.45, 0.85, 0), Color3.fromRGB(104, 190, 140), M.Glass),
		post(0.14, 0.2, at(0.45, 1.15, 0), WOOD, M.Wood),
	}
end

function BLOCKS.Powder()
	return {
		barrel(1.1, 0.8, at(), DARK_WOOD, M.Wood),
		barrel(0.6, 0.55, at(0, 0.1, -0.75) * tilt(14, 0, 0), DARK_WOOD, M.Wood),
		barrel(0.3, 0.34, at(0, 0.22, -1.12) * tilt(14, 0, 0), BRASS, M.Metal),
		barrel(0.12, 0.88, at(0, 0, 0.4), BRASS, M.Metal),
		barrel(0.12, 0.88, at(0, 0, -0.3), BRASS, M.Metal),
	}
end

function BLOCKS.Sigil()
	return {
		part(Tube, Vector3.new(0.24, 1.3, 1.3), at() * tilt(0, 90, 0), Color3.fromRGB(176, 32, 40), M.SmoothPlastic),
		part(Tube, Vector3.new(0.16, 1.5, 1.5), at() * tilt(0, 90, 0), BRASS, M.Metal),
		part(Block, Vector3.new(0.7, 0.18, 0.34), at(0, -0.16, 0), BRASS, M.Neon),
		part(Block, Vector3.new(0.16, 0.42, 0.34), at(-0.27, 0.1, 0), BRASS, M.Neon),
		part(Block, Vector3.new(0.16, 0.5, 0.34), at(0, 0.12, 0), BRASS, M.Neon),
		part(Block, Vector3.new(0.16, 0.42, 0.34), at(0.27, 0.1, 0), BRASS, M.Neon),
	}
end

function BLOCKS.Bolt()
	local list = { barrel(1.9, 0.14, at(), WOOD, M.Wood) }
	for i = -1, 1 do
		if i ~= 0 then
			table.insert(list, barrel(1.9, 0.14, at(0.2 * i, 0.04, 0), WOOD, M.Wood))
		end
		table.insert(list, part(Block, Vector3.new(0.16, 0.16, 0.4), at(0.2 * i, 0.02, -1.05) * tilt(0, 0, 45), IRON, M.Metal))
		table.insert(list, part(Block, Vector3.new(0.04, 0.34, 0.44), at(0.2 * i, 0.02, 0.78), Color3.fromRGB(176, 56, 48), M.Fabric))
	end
	table.insert(list, barrel(0.2, 0.62, at(), LINEN, M.Fabric))
	return list
end

function BLOCKS.Shot()
	return {
		part(Ball, Vector3.new(1, 1, 1), at(), Color3.fromRGB(120, 78, 48), M.Leather),
		post(0.24, 0.86, at(0, 0.42, 0), Color3.fromRGB(92, 58, 38), M.Leather),
		part(Ball, Vector3.new(0.36, 0.36, 0.36), at(0.16, 0.62, 0.1), IRON, M.Metal),
		part(Ball, Vector3.new(0.36, 0.36, 0.36), at(-0.18, 0.6, 0.12), IRON, M.Metal),
		part(Ball, Vector3.new(0.36, 0.36, 0.36), at(0, 0.64, -0.18), IRON, M.Metal),
	}
end

function BLOCKS.Crossbow()
	return {
		part(Block, Vector3.new(0.34, 0.4, 2.9), at(0, 0.18, -0.55), WOOD, M.Wood),
		part(Block, Vector3.new(0.3, 0.62, 0.9), at(0, -0.06, 1.05) * tilt(-14, 0, 0), WOOD, M.Wood),
		part(Block, Vector3.new(0.12, 0.08, 2.4), at(0, 0.41, -0.6), DARK_WOOD, M.Wood),
		part(Block, Vector3.new(1.35, 0.2, 0.24), at(0.64, 0.3, -1.72) * tilt(0, -16, 0), IRON, M.Metal),
		part(Block, Vector3.new(1.35, 0.2, 0.24), at(-0.64, 0.3, -1.72) * tilt(0, 16, 0), IRON, M.Metal),
		part(Block, Vector3.new(1.42, 0.05, 0.05), at(0.62, 0.42, -0.98) * tilt(0, 40, 0), LINEN),
		part(Block, Vector3.new(1.42, 0.05, 0.05), at(-0.62, 0.42, -0.98) * tilt(0, -40, 0), LINEN),
		barrel(1.5, 0.1, at(0, 0.5, -1), LINEN, M.Wood),
		part(Block, Vector3.new(0.14, 0.14, 0.3), at(0, 0.5, -1.85) * tilt(0, 0, 45), IRON, M.Metal),
		part(Block, Vector3.new(0.5, 0.08, 0.4), at(0, 0.14, -2.1), DARK_IRON, M.Metal),
		part(Block, Vector3.new(0.08, 0.4, 0.1), at(0, -0.18, 0.2) * tilt(20, 0, 0), IRON, M.Metal),
	}
end

function BLOCKS.Handgonne()
	return {
		barrel(2, 0.3, at(0, 0.05, 0.7), WOOD, M.Wood),
		barrel(1.7, 0.52, at(0, 0.12, -1), DARK_IRON, M.Metal),
		barrel(0.2, 0.66, at(0, 0.12, -1.75), IRON, M.Metal),
		barrel(0.16, 0.64, at(0, 0.12, -1), IRON, M.Metal),
		barrel(0.2, 0.64, at(0, 0.12, -0.3), BRASS, M.Metal),
		barrel(0.06, 0.34, at(0, 0.12, -1.86), Color3.fromRGB(14, 12, 14)),
		part(Block, Vector3.new(0.12, 0.3, 0.12), at(0.1, 0.46, -0.35) * tilt(0, 0, -20), LINEN, M.Fabric),
	}
end

function BLOCKS.Blunderbuss()
	return {
		part(Block, Vector3.new(0.36, 0.4, 1.9), at(0, 0.02, -0.55), WOOD, M.Wood),
		part(Block, Vector3.new(0.34, 0.66, 1.2), at(0, -0.16, 0.95) * tilt(-14, 0, 0), WOOD, M.Wood),
		part(Block, Vector3.new(0.38, 0.7, 0.12), at(0, -0.3, 1.56) * tilt(-14, 0, 0), BRASS, M.Metal),
		barrel(1.7, 0.4, at(0, 0.3, -0.95), BRASS, M.Metal),
		barrel(0.4, 0.56, at(0, 0.3, -1.9), BRASS, M.Metal),
		barrel(0.28, 0.76, at(0, 0.3, -2.14), BRASS, M.Metal),
		barrel(0.14, 0.92, at(0, 0.3, -2.3), Color3.fromRGB(222, 178, 96), M.Metal),
		barrel(0.04, 0.68, at(0, 0.3, -2.37), Color3.fromRGB(14, 12, 14)),
		part(Block, Vector3.new(0.14, 0.4, 0.3), at(0.22, 0.4, 0.1) * tilt(-24, 0, 0), IRON, M.Metal),
		part(Block, Vector3.new(0.08, 0.3, 0.1), at(0, -0.26, 0.1) * tilt(18, 0, 0), IRON, M.Metal),
	}
end

function BLOCKS.Musket()
	return {
		part(Block, Vector3.new(0.3, 0.36, 3.6), at(0, 0.02, -1.4), DARK_WOOD, M.Wood),
		part(Block, Vector3.new(0.3, 0.66, 1.3), at(0, -0.18, 1) * tilt(-13, 0, 0), DARK_WOOD, M.Wood),
		part(Block, Vector3.new(0.34, 0.72, 0.12), at(0, -0.33, 1.66) * tilt(-13, 0, 0), BRASS, M.Metal),
		barrel(4.2, 0.24, at(0, 0.28, -1.9), IRON, M.Metal),
		barrel(0.14, 0.44, at(0, 0.2, -1.2), BRASS, M.Metal),
		barrel(0.14, 0.44, at(0, 0.2, -2.3), BRASS, M.Metal),
		barrel(0.14, 0.44, at(0, 0.2, -3.1), BRASS, M.Metal),
		part(Block, Vector3.new(0.06, 0.12, 0.1), at(0, 0.44, -3.85), BRASS, M.Metal),
		part(Block, Vector3.new(0.14, 0.4, 0.28), at(0.2, 0.4, 0.1) * tilt(-24, 0, 0), IRON, M.Metal),
		part(Block, Vector3.new(0.08, 0.3, 0.1), at(0, -0.26, 0.1) * tilt(18, 0, 0), IRON, M.Metal),
	}
end

-- Only for buttons
function BLOCKS.Bag()
	local leather, flap = Color3.fromRGB(150, 98, 56), Color3.fromRGB(112, 70, 40)
	return {
		part(Block, Vector3.new(1.7, 1.3, 0.8), at(), leather, M.Leather),
		part(Block, Vector3.new(1.8, 0.7, 0.9), at(0, 0.4, 0.04), flap, M.Leather),
		part(Block, Vector3.new(0.34, 0.4, 0.1), at(0, 0.02, 0.5), BRASS, M.Metal),
		part(Block, Vector3.new(0.14, 0.7, 0.14), at(-0.6, 0.95, 0) * tilt(0, 0, -28), flap, M.Leather),
		part(Block, Vector3.new(0.14, 0.7, 0.14), at(0.6, 0.95, 0) * tilt(0, 0, 28), flap, M.Leather),
		part(Block, Vector3.new(0.95, 0.14, 0.14), at(0, 1.24, 0), flap, M.Leather),
	}
end

-- A bag with a bedroll on top. The grand one has pockets too
local function satchel(grand)
	return function()
		local list = BLOCKS.Bag()
		table.insert(list, part(Tube, Vector3.new(grand and 2.2 or 1.7, 0.62, 0.62), at(0, 1.05, -0.05), grand and Color3.fromRGB(158, 44, 44) or LINEN, M.Fabric))
		for _, side in { -1, 1 } do
			table.insert(list, part(Tube, Vector3.new(0.14, 0.7, 0.7), at(0.5 * side, 1.05, -0.05), DARK_WOOD, M.Leather))
			if grand then
				table.insert(list, part(Block, Vector3.new(0.5, 0.8, 0.7), at(1.05 * side, -0.2, 0), Color3.fromRGB(112, 70, 40), M.Leather))
				table.insert(list, part(Block, Vector3.new(0.2, 0.2, 0.1), at(1.05 * side, 0, 0.38), BRASS, M.Metal))
			end
		end
		return list
	end
end
BLOCKS.Satchel2 = satchel(false)
BLOCKS.Satchel3 = satchel(true)

function BLOCKS.Cloak()
	local cloth, fur = Color3.fromRGB(112, 62, 52), Color3.fromRGB(190, 164, 134)
	return {
		part(Block, Vector3.new(1.5, 1.9, 0.5), at(0, -0.1, 0), cloth, M.Fabric),
		part(Block, Vector3.new(0.9, 1.9, 0.44), at(-0.62, -0.25, 0) * tilt(0, 0, -12), cloth, M.Fabric),
		part(Block, Vector3.new(0.9, 1.9, 0.44), at(0.62, -0.25, 0) * tilt(0, 0, 12), cloth, M.Fabric),
		barrel(0.7, 0.62, at(-0.55, 0.9, 0), fur, M.Fabric),
		barrel(0.7, 0.62, at(0.55, 0.9, 0), fur, M.Fabric),
		barrel(0.76, 0.66, at(0, 0.82, 0.06), fur, M.Fabric),
		part(Ball, Vector3.new(0.34, 0.34, 0.34), at(0, 0.62, 0.36), BRASS, M.Metal),
	}
end

-- Armour is drawn where it is worn (Armour.luau)
function BLOCKS.Mantle()
	return Armour.parts("Mantle")
end
for _, slot in Armour.Slots do
	for kind = 1, 3 do
		BLOCKS[slot .. kind] = function()
			return Armour.parts(slot .. kind)
		end
	end
end

-- The lantern in a golden ring
function BLOCKS.Lantern2()
	local lantern = ReplicatedStorage.Models.Lantern:Clone()
	lantern.Size *= 1.5
	lantern.CFrame = at()
	return {
		lantern,
		part(Ball, Vector3.new(0.7, 0.7, 0.7), at(0, -0.15, 0), Color3.fromRGB(255, 190, 90), M.Neon),
		post(0.16, 1.5, at(0, -lantern.Size.Y / 2, 0), BRASS, M.Metal),
	}
end

function BLOCKS.LifeCandle()
	return {
		post(1.5, 0.7, at(0, -0.1, 0), Color3.fromRGB(240, 230, 204)),
		post(0.2, 1.5, at(0, -0.9, 0), BRASS, M.Metal),
		post(0.24, 0.9, at(0, 0.62, 0), Color3.fromRGB(226, 212, 180)),
		part(Ball, Vector3.new(0.5, 0.5, 0.5), at(0, 1.05, 0), Color3.fromRGB(120, 214, 255), M.Neon),
		part(Block, Vector3.new(0.3, 0.3, 0.3), at(0, 1.35, 0) * tilt(45, 0, 45), Color3.fromRGB(200, 240, 255), M.Neon),
	}
end

-- A disc that faces +X
function BLOCKS.Shield()
	local list = {
		part(Tube, Vector3.new(0.2, 2.3, 2.3), at(), Color3.fromRGB(128, 42, 40), M.Wood),
		part(Tube, Vector3.new(0.16, 2.5, 2.5), at(-0.04, 0, 0), IRON, M.Metal),
		part(Block, Vector3.new(0.08, 2.2, 0.3), at(0.1, 0, 0), LINEN, M.Wood),
		part(Block, Vector3.new(0.08, 0.3, 2.2), at(0.1, 0, 0), LINEN, M.Wood),
		part(Ball, Vector3.new(0.66, 0.66, 0.66), at(0.08, 0, 0), BRASS, M.Metal),
	}
	for i = 0, 3 do
		local angle = math.rad(45 + i * 90)
		table.insert(list, part(Ball, Vector3.new(0.2, 0.2, 0.2), at(0.12, math.sin(angle) * 0.98, math.cos(angle) * 0.98), BRASS, M.Metal))
	end
	return list
end

-- A small shield of bell bronze with a clapper mark in the middle. A disc that faces +X
function BLOCKS.Buckler()
	local bronze = Color3.fromRGB(176, 130, 62)
	local patina = Color3.fromRGB(94, 142, 122)
	local list = {
		part(Tube, Vector3.new(0.24, 2, 2), at(), bronze, M.Metal),
		part(Tube, Vector3.new(0.18, 2.2, 2.2), at(-0.05, 0, 0), patina, M.CorrodedMetal),
		part(Tube, Vector3.new(0.1, 1.3, 1.3), at(0.12, 0, 0), patina, M.CorrodedMetal),
		part(Ball, Vector3.new(0.8, 0.8, 0.8), at(0.12, 0, 0), bronze, M.Metal),
	}
	for i = 0, 7 do
		local angle = i * math.pi / 4
		table.insert(list, part(Ball, Vector3.new(0.18, 0.18, 0.18), at(0.12, math.sin(angle) * 0.84, math.cos(angle) * 0.84), Color3.fromRGB(230, 190, 110), M.Metal))
	end
	return list
end

function BLOCKS.AshQuill()
	local ash = Color3.fromRGB(46, 42, 46)
	local ashDark = Color3.fromRGB(30, 28, 32)
	local ember = Color3.fromRGB(255, 118, 22)
	local emberHot = Color3.fromRGB(255, 182, 60)
	local list = {
		part(Block, Vector3.new(0.68, 0.08, 1.35), at(), ash, M.Slate),
		part(Block, Vector3.new(0.46, 0.08, 0.55), at(0, 0, -0.75) * tilt(0, 12, 0), ashDark, M.Slate),
		part(Block, Vector3.new(0.32, 0.09, 0.42), at(-0.26, 0, 0.35) * tilt(0, -18, 0), ashDark, M.Slate),
		part(Block, Vector3.new(0.34, 0.09, 0.48), at(0.28, 0, -0.18) * tilt(0, 16, 0), ash, M.Slate),
		part(Ball, Vector3.new(0.44, 0.1, 0.48), at(0.03, 0, -0.92), ashDark, M.Slate),
		barrel(1.85, 0.12, at(0, 0.02, 0.08), ember, M.Neon),
		barrel(0.48, 0.08, at(0, 0.02, 0.92), emberHot, M.Neon),
		part(Ball, Vector3.new(0.14, 0.14, 0.14), at(0, 0.02, -0.82), emberHot, M.Neon),
	}
	return list
end

function BLOCKS.StoneShard()
	local stone = Color3.fromRGB(118, 120, 124)
	local stoneDark = Color3.fromRGB(84, 86, 92)
	local worked = Color3.fromRGB(154, 156, 158)
	local gold = Color3.fromRGB(240, 188, 52)
	local list = {
		part(Block, Vector3.new(1.15, 0.42, 1.35), at(), stone, M.Slate),
		part(Block, Vector3.new(0.28, 0.24, 1.55), at(0.62, -0.04, 0.04), worked, M.SmoothPlastic),
		part(Block, Vector3.new(0.18, 0.14, 1.52), at(0.72, -0.07, 0.04) * tilt(0, 0, -18), worked, M.SmoothPlastic),
		part(Block, Vector3.new(0.68, 0.48, 0.72), at(-0.36, 0.05, -0.34) * tilt(8, 22, -6), stoneDark, M.Slate),
		part(Block, Vector3.new(0.58, 0.36, 0.68), at(-0.32, -0.02, 0.42) * tilt(-6, -28, 10), stone, M.Slate),
		part(Block, Vector3.new(0.45, 0.32, 0.48), at(0.12, 0.08, -0.62) * tilt(10, 35, 0), stoneDark, M.Slate),
		part(Block, Vector3.new(0.95, 0.46, 0.14), at(-0.04, 0.01, 0.06) * tilt(0, 32, 0), gold, M.Metal),
		part(Block, Vector3.new(0.52, 0.48, 0.11), at(-0.28, 0.02, -0.26) * tilt(0, -24, 0), gold, M.Metal),
		part(Ball, Vector3.new(0.22, 0.46, 0.22), at(0.32, 0.01, 0.26), gold, M.Metal),
	}
	return list
end

function BLOCKS.FireBolt()
	local shaft = Color3.fromRGB(108, 72, 42)
	local wrap = Color3.fromRGB(220, 145, 55)
	local glow = Color3.fromRGB(255, 110, 18)
	local fletch = Color3.fromRGB(180, 62, 38)
	local list = {
		barrel(1.55, 0.14, at(), shaft, M.SmoothPlastic),
		barrel(1.55, 0.14, at(-0.24, 0.16, 0.05), shaft, M.SmoothPlastic),
		barrel(1.55, 0.14, at(0.24, 0.16, -0.05), shaft, M.SmoothPlastic),
		part(Block, Vector3.new(0.68, 0.36, 0.2), at(0, 0.1, 0.12), IRON, M.Metal),
		part(Block, Vector3.new(0.64, 0.34, 0.14), at(0, 0.1, 0.42), IRON, M.Metal),
		part(Ball, Vector3.new(0.24, 0.2, 0.38), at(0, 0, -0.82), glow, M.Neon),
		part(Ball, Vector3.new(0.24, 0.2, 0.38), at(-0.24, 0.16, -0.77), glow, M.Neon),
		part(Ball, Vector3.new(0.24, 0.2, 0.38), at(0.24, 0.16, -0.87), glow, M.Neon),
		barrel(0.22, 0.22, at(0, 0, -0.58), wrap, M.SmoothPlastic),
		barrel(0.22, 0.22, at(-0.24, 0.16, -0.53), wrap, M.SmoothPlastic),
		barrel(0.22, 0.22, at(0.24, 0.16, -0.63), wrap, M.SmoothPlastic),
		part(Block, Vector3.new(0.05, 0.28, 0.32), at(0, 0.04, 0.68), fletch, M.SmoothPlastic),
		part(Block, Vector3.new(0.26, 0.05, 0.32), at(-0.28, 0.2, 0.72) * tilt(0, 0, -25), fletch, M.SmoothPlastic),
		part(Block, Vector3.new(0.26, 0.05, 0.32), at(0.28, 0.2, 0.64) * tilt(0, 0, 25), fletch, M.SmoothPlastic),
	}
	return list
end

-- A round shield that faces +X
function BLOCKS.GiltShield()
	local goldFace = Color3.fromRGB(224, 174, 52)
	local stoneRim = Color3.fromRGB(116, 118, 122)
	local wingDark = Color3.fromRGB(54, 48, 56)
	local bossGold = Color3.fromRGB(250, 206, 78)
	local hornStone = Color3.fromRGB(82, 84, 90)
	local list = {
		part(Tube, Vector3.new(0.2, 2.3, 2.3), at(), goldFace, M.Metal),
		part(Tube, Vector3.new(0.16, 2.5, 2.5), at(-0.04, 0, 0), stoneRim, M.Slate),
		part(Block, Vector3.new(0.08, 0.14, 0.72), at(0.12, 0.24, -0.58) * tilt(22, 0, 0), wingDark, M.Metal),
		part(Block, Vector3.new(0.07, 0.12, 0.56), at(0.12, 0.04, -0.54) * tilt(12, 0, 0), wingDark, M.Metal),
		part(Block, Vector3.new(0.08, 0.34, 0.14), at(0.12, 0.3, -0.84) * tilt(-18, 0, 0), wingDark, M.Metal),
		part(Block, Vector3.new(0.08, 0.14, 0.72), at(0.12, 0.24, 0.58) * tilt(-22, 0, 0), wingDark, M.Metal),
		part(Block, Vector3.new(0.07, 0.12, 0.56), at(0.12, 0.04, 0.54) * tilt(-12, 0, 0), wingDark, M.Metal),
		part(Block, Vector3.new(0.08, 0.34, 0.14), at(0.12, 0.3, 0.84) * tilt(18, 0, 0), wingDark, M.Metal),
		part(Ball, Vector3.new(0.58, 0.66, 0.66), at(0.1, 0, 0), BRASS, M.Metal),
		part(Block, Vector3.new(0.18, 0.36, 0.16), at(0.2, 0.32, -0.22) * tilt(-28, 0, -12), hornStone, M.Slate),
		part(Block, Vector3.new(0.14, 0.28, 0.12), at(0.23, 0.56, -0.26) * tilt(16, 0, -8), hornStone, M.SmoothPlastic),
		part(Block, Vector3.new(0.18, 0.36, 0.16), at(0.2, 0.32, 0.22) * tilt(28, 0, -12), hornStone, M.Slate),
		part(Block, Vector3.new(0.14, 0.28, 0.12), at(0.23, 0.56, 0.26) * tilt(-16, 0, -8), hornStone, M.SmoothPlastic),
		part(Ball, Vector3.new(0.24, 0.24, 0.24), at(0.32, 0, 0), bossGold, M.Metal),
	}
	return list
end

-- A small gargoyle on a block
function BLOCKS.Watcher()
	local stone, dark = Color3.fromRGB(150, 146, 130), Color3.fromRGB(104, 102, 108)
	local list = {
		part(Block, Vector3.new(1.5, 0.45, 1.5), at(0, -0.8, 0), dark, M.Slate),
		part(Block, Vector3.new(1.65, 0.14, 1.65), at(0, -0.52, 0), Color3.fromRGB(196, 152, 62), M.Metal),
		part(Block, Vector3.new(0.7, 0.9, 0.6), at(0, 0, 0.05), stone, M.Slate),
		part(Ball, Vector3.new(0.62, 0.62, 0.62), at(0, 0.62, -0.12), stone, M.Slate),
	}
	for _, x in { -1, 1 } do
		table.insert(list, part(Block, Vector3.new(0.12, 0.9, 0.7), at(x * 0.62, 0.3, 0.25) * tilt(0, x * 30, -x * 28), stone, M.Slate))
		table.insert(list, part(Block, Vector3.new(0.1, 0.32, 0.1), at(x * 0.2, 0.98, -0.12) * tilt(0, 0, -x * 18), dark, M.Slate))
		table.insert(list, part(Ball, Vector3.new(0.12, 0.12, 0.12), at(x * 0.14, 0.68, -0.4), Color3.fromRGB(255, 150, 60), M.Neon))
	end
	return list
end

function BLOCKS.Charm()
	local bone = Color3.fromRGB(206, 196, 168)
	return {
		part(Ball, Vector3.new(0.9, 0.9, 0.9), at(0, -0.3, 0), Color3.fromRGB(110, 224, 210), M.Neon),
		part(Tube, Vector3.new(0.24, 1.3, 1.3), at(0, -0.3, 0) * tilt(0, 90, 0), bone, M.Slate),
		part(Block, Vector3.new(0.12, 1.1, 0.12), at(-0.4, 0.75, 0) * tilt(0, 0, 24), Color3.fromRGB(96, 70, 48), M.Fabric),
		part(Block, Vector3.new(0.12, 1.1, 0.12), at(0.4, 0.75, 0) * tilt(0, 0, -24), Color3.fromRGB(96, 70, 48), M.Fabric),
	}
end

function BLOCKS.Dawnglass()
	local list = {
		-- Bright solar core at origin
		part(Ball, Vector3.new(0.56, 0.56, 0.56), at(), Color3.fromRGB(255, 240, 175), M.Neon),
		-- Three jagged golden-violet splinters
		part(Block, Vector3.new(0.28, 1.18, 0.24), at(0, 0.26, 0) * tilt(6, 12, -4), Color3.fromRGB(255, 198, 76), M.Neon),
		part(Block, Vector3.new(0.24, 0.92, 0.22), at(-0.26, 0.08, 0.05) * tilt(-8, -15, 28), Color3.fromRGB(205, 112, 232), M.Neon),
		part(Block, Vector3.new(0.24, 0.86, 0.22), at(0.26, -0.02, -0.05) * tilt(10, 18, -32), Color3.fromRGB(242, 146, 130), M.Neon),
		-- Small brass claw
		post(0.18, 0.44, at(0, -0.34, 0), BRASS, M.Metal),
		part(Block, Vector3.new(0.1, 0.42, 0.1), at(0.22, -0.18, -0.16) * tilt(22, 0, -24), BRASS, M.Metal),
		part(Block, Vector3.new(0.1, 0.42, 0.1), at(-0.22, -0.18, -0.16) * tilt(22, 0, 24), BRASS, M.Metal),
		part(Block, Vector3.new(0.1, 0.42, 0.1), at(0, -0.18, 0.24) * tilt(-24, 0, 0), BRASS, M.Metal),
		-- Short brass chain
		part(Tube, Vector3.new(0.08, 0.22, 0.22), at(0, -0.5, 0) * tilt(0, 0, 90), BRASS, M.Metal),
		part(Tube, Vector3.new(0.08, 0.22, 0.22), at(0.04, -0.66, 0) * tilt(0, 90, 90), BRASS, M.Metal),
		part(Tube, Vector3.new(0.08, 0.22, 0.22), at(-0.02, -0.82, 0) * tilt(0, 0, 90), BRASS, M.Metal),
	}
	return list
end

function BLOCKS.WardenLantern()
	local bronze = Color3.fromRGB(150, 116, 62)
	return {
		part(Block, Vector3.new(0.9, 1.1, 0.9), at(), Color3.fromRGB(255, 190, 96), M.Neon),
		part(Block, Vector3.new(1.2, 0.2, 1.2), at(0, -0.65, 0), bronze, M.Metal),
		part(Block, Vector3.new(1.2, 0.2, 1.2), at(0, 0.65, 0), bronze, M.Metal),
		part(Ball, Vector3.new(1, 0.8, 1), at(0, 0.85, 0), Color3.fromRGB(94, 142, 122), M.CorrodedMetal),
		post(1.2, 0.14, at(0.5, 0, 0.5), bronze, M.Metal),
		post(1.2, 0.14, at(-0.5, 0, 0.5), bronze, M.Metal),
		post(1.2, 0.14, at(0.5, 0, -0.5), bronze, M.Metal),
		post(1.2, 0.14, at(-0.5, 0, -0.5), bronze, M.Metal),
	}
end

function BLOCKS.Candle()
	return {
		post(1.3, 0.62, at(), Color3.fromRGB(246, 222, 160), M.SmoothPlastic),
		post(0.25, 0.1, at(0, 0.75, 0), Color3.fromRGB(60, 48, 40), M.Wood),
		part(Ball, Vector3.new(0.3, 0.44, 0.3), at(0, 1, 0), Color3.fromRGB(255, 176, 70), M.Neon),
		post(0.18, 1.1, at(0, -0.68, 0), BRASS, M.Metal),
	}
end

function BLOCKS.Hammer()
	return {
		post(2, 0.26, at(0, -0.3, 0), WOOD, M.Wood),
		part(Block, Vector3.new(1.3, 0.56, 0.56), at(0, 0.75, 0), IRON, M.Metal),
		part(Block, Vector3.new(0.2, 0.68, 0.68), at(0.62, 0.75, 0), DARK_IRON, M.Metal),
	}
end

function BLOCKS.Map()
	return {
		part(Block, Vector3.new(1.8, 1.4, 0.08), at(), Color3.fromRGB(222, 202, 156)),
		post(1.6, 0.24, at(-0.95, 0, 0), WOOD, M.Wood),
		post(1.6, 0.24, at(0.95, 0, 0), WOOD, M.Wood),
		part(Block, Vector3.new(0.9, 0.12, 0.1), at(-0.15, -0.1, 0.04) * tilt(0, 0, 32), Color3.fromRGB(150, 98, 56)),
		part(Block, Vector3.new(0.3, 0.3, 0.1), at(0.4, 0.3, 0.05) * tilt(0, 0, 45), Color3.fromRGB(196, 52, 44)),
	}
end

-- A heavy bolt, for the button while someone stands at the ballista
function BLOCKS.Ballista()
	return {
		post(3, 0.24, at(), WOOD, M.Wood),
		part(Block, Vector3.new(0.6, 0.6, 0.3), at(0, 1.6, 0) * tilt(0, 0, 45), IRON, M.Metal),
		part(Block, Vector3.new(0.9, 0.5, 0.1), at(0, -1.2, 0), Color3.fromRGB(176, 52, 40)),
	}
end

function BLOCKS.RingLamps()
	local list = {
		post(3.2, 0.26, at(-0.5, 0, 0), WOOD, M.Wood),
		part(Block, Vector3.new(1.4, 0.2, 0.2), at(0.1, 1.5, 0), WOOD, M.Wood),
		part(Block, Vector3.new(0.62, 0.8, 0.62), at(0.65, 0.8, 0), Color3.fromRGB(255, 196, 110), M.Neon),
		part(Block, Vector3.new(0.8, 0.16, 0.8), at(0.65, 1.26, 0), DARK_IRON, M.Metal),
		part(Block, Vector3.new(0.8, 0.16, 0.8), at(0.65, 0.34, 0), DARK_IRON, M.Metal),
	}
	return list
end

-- Ore: rough stone with metal in it
local function ore(vein, material)
	return function()
		local stone = Color3.fromRGB(112, 106, 106)
		local list = {
			part(Block, Vector3.new(1.2, 0.9, 1), at(0, 0, 0) * tilt(12, 24, 8), stone, M.Slate),
			part(Block, Vector3.new(0.8, 0.7, 0.8), at(0.55, -0.1, 0.25) * tilt(30, 60, 20), stone, M.Slate),
		}
		for i, spot in { Vector3.new(-0.3, 0.35, 0.2), Vector3.new(0.25, 0.42, -0.2), Vector3.new(0.7, 0.2, 0.3), Vector3.new(-0.1, 0.1, 0.55), Vector3.new(0.45, -0.05, -0.45), Vector3.new(-0.55, 0, -0.2) } do
			table.insert(list, part(Block, Vector3.new(0.42, 0.42, 0.42), CFrame.new(spot) * tilt(i * 37, i * 51, i * 23), vein, material))
		end
		return list
	end
end
BLOCKS.Copper = ore(Color3.fromRGB(222, 118, 62), M.Metal)
BLOCKS.Gold = ore(Color3.fromRGB(255, 200, 58), M.Foil)

-- A cast bar: wide below, narrower on top
local function ingot(color, edge)
	return function()
		return {
			part(Block, Vector3.new(1.9, 0.34, 0.95), at(), color, M.Metal),
			part(Block, Vector3.new(1.7, 0.28, 0.76), at(0, 0.3, 0), color, M.Metal),
			part(Block, Vector3.new(1.1, 0.06, 0.4), at(0, 0.45, 0), edge, M.Metal),
		}
	end
end
BLOCKS.IronBar = ingot(Color3.fromRGB(158, 168, 186), Color3.fromRGB(208, 216, 230))
BLOCKS.CopperBar = ingot(Color3.fromRGB(214, 116, 66), Color3.fromRGB(248, 170, 118))
BLOCKS.GoldBar = ingot(Color3.fromRGB(244, 186, 48), Color3.fromRGB(255, 228, 130))

function BLOCKS.Pickaxe()
	local copper = Color3.fromRGB(222, 122, 70)
	return {
		post(2.4, 0.24, at(0, -0.3, 0), WOOD, M.Wood),
		part(Block, Vector3.new(0.5, 0.44, 0.44), at(0, 0.85, 0), DARK_IRON, M.Metal),
		part(Block, Vector3.new(1.1, 0.3, 0.3), at(0.62, 0.78, 0) * tilt(0, 0, -14), copper, M.Metal),
		part(Block, Vector3.new(1.1, 0.3, 0.3), at(-0.62, 0.78, 0) * tilt(0, 0, 14), copper, M.Metal),
		part(Block, Vector3.new(0.6, 0.2, 0.22), at(1.3, 0.54, 0) * tilt(0, 0, -30), copper, M.Metal),
		part(Block, Vector3.new(0.6, 0.2, 0.22), at(-1.3, 0.54, 0) * tilt(0, 0, 30), copper, M.Metal),
	}
end

function BLOCKS.Hammer2()
	return {
		post(2.3, 0.28, at(0, -0.4, 0), DARK_WOOD, M.Wood),
		part(Block, Vector3.new(1.5, 0.7, 0.7), at(0, 0.8, 0), Color3.fromRGB(158, 168, 186), M.Metal),
		part(Block, Vector3.new(0.2, 0.84, 0.84), at(0.72, 0.8, 0), Color3.fromRGB(222, 122, 70), M.Metal),
		part(Block, Vector3.new(0.2, 0.84, 0.84), at(-0.72, 0.8, 0), Color3.fromRGB(222, 122, 70), M.Metal),
		part(Block, Vector3.new(0.3, 0.3, 0.76), at(0, 0.8, 0) * tilt(0, 0, 45), Color3.fromRGB(255, 170, 80), M.Neon),
		post(0.2, 0.4, at(0, -1.5, 0), BRASS, M.Metal),
	}
end

-- A ring of gold with rays. The middle is empty
function BLOCKS.SunCrown()
	local gold = Color3.fromRGB(248, 194, 58)
	local list = {
		part(Block, Vector3.new(0.1, 0.1, 0.1), at(), gold, M.Metal), -- the first part is what the head holds, so it is straight and in the middle
		part(Block, Vector3.new(0.3, 0.3, 0.12), at(0, 0.12, -0.72) * tilt(0, 0, 45), Color3.fromRGB(255, 150, 60), M.Neon),
	}
	for i = 0, 9 do
		local turn = CFrame.Angles(0, i * math.pi / 5, 0)
		table.insert(list, part(Block, Vector3.new(0.5, 0.36, 0.12), turn * at(0, 0, -0.68), gold, M.Metal))
		table.insert(list, part(Block, Vector3.new(0.16, i % 2 == 0 and 0.8 or 0.46, 0.1), turn * at(0, i % 2 == 0 and 0.5 or 0.34, -0.7) * tilt(-8, 0, 0), i % 2 == 0 and gold or Color3.fromRGB(255, 224, 130), i % 2 == 0 and M.Metal or M.Neon))
	end
	return list
end

function BLOCKS.GreatBellows()
	local leather = Color3.fromRGB(140, 84, 52)
	return {
		part(Block, Vector3.new(1.8, 0.2, 2.4), at(0, -0.5, 0), WOOD, M.WoodPlanks),
		part(Block, Vector3.new(1.5, 0.7, 2.1), at(0, -0.05, 0.05) * tilt(-8, 0, 0), leather, M.Leather),
		part(Block, Vector3.new(1.8, 0.2, 2.4), at(0, 0.48, 0.05) * tilt(-14, 0, 0), WOOD, M.WoodPlanks),
		barrel(0.9, 0.3, at(0, -0.4, -1.5), BRASS, M.Metal),
		part(Block, Vector3.new(0.24, 0.24, 1), at(0, 0.8, 1.5) * tilt(-14, 0, 0), DARK_WOOD, M.Wood),
		part(Tube, Vector3.new(0.2, 1.1, 1.1), at(1.1, 0, 0), BRASS, M.Metal),
	}
end

-- Better axes while their own mesh is missing: the first axe, bigger, with a new edge
local function axeWith(scale, color, material)
	return function()
		local axe = ReplicatedStorage.Models.Axe:Clone()
		axe.Size *= scale
		axe.CFrame = at()
		local h, w = axe.Size.Y, axe.Size.X
		return {
			axe,
			part(Block, Vector3.new(w * 0.2, h * 0.36, 0.16), at(w * 0.42, h * 0.27, 0), color, material),
			part(Block, Vector3.new(w * 0.2, h * 0.36, 0.16), at(-w * 0.42, h * 0.27, 0), color, material),
		}
	end
end
BLOCKS.Axe3 = axeWith(1.55, DARK_IRON, M.Metal)
BLOCKS.Axe4 = axeWith(1.7, Color3.fromRGB(255, 150, 50), M.Neon)

function ItemLook.make(id)
	local info = MESH[id]
	local template = info and ReplicatedStorage:WaitForChild("Models"):FindFirstChild(info[1])
	local list
	if template and template:IsA("BasePart") then
		local mesh = template:Clone()
		mesh.Size *= info[2]
		mesh.CFrame = CFrame.identity
		list = { mesh }
	elseif BLOCKS[id] then
		list = BLOCKS[id]()
	else
		list = { part(Block, Vector3.new(1.2, 1.2, 1.2), at(), Color3.fromRGB(200, 60, 200)) }
	end
	local main = list[1]
	main.Name = id
	for i, piece in list do
		piece.Anchored = true
		piece.CanCollide = false
		piece.CanQuery = false
		piece.CanTouch = false
		piece.CastShadow = false
		if i > 1 then
			piece.Parent = main
		end
	end
	return main
end

-- A picture for a button. id: an item, or a model of something else, facing -Z
function ItemLook.picture(parent, id)
	local vp = Instance.new("ViewportFrame")
	vp.Size = UDim2.fromScale(0.86, 0.86)
	vp.Position = UDim2.fromScale(0.5, 0.5)
	vp.AnchorPoint = Vector2.new(0.5, 0.5)
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(190, 180, 170)
	vp.LightColor = Color3.fromRGB(255, 240, 215)
	vp.LightDirection = Vector3.new(-1, -1.6, -1)

	local world = Instance.new("WorldModel")
	world.Parent = vp

	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vp
	vp.CurrentCamera = cam

	local model
	if typeof(id) == "Instance" then
		model = id
		for _, piece in model:GetDescendants() do
			if piece:IsA("BasePart") and piece.Transparency == 1 then
				piece:Destroy()
			end
		end
		model.Parent = world
		model:PivotTo(CFrame.Angles(math.rad(16), 0, 0) * CFrame.Angles(0, math.rad(148), 0))
	else
		local ok, piece = pcall(ItemLook.make, id)
		if ok then
			model = Instance.new("Model")
			piece.Parent = model
			model.Parent = world
			model.WorldPivot = piece.CFrame
			model:PivotTo(CFrame.Angles(math.rad(14), math.rad((id == "Shield" or id == "Buckler" or id == "GiltShield") and -62 or -36), math.rad(6)))
		end
	end
	if model then
		local bbCf, bbSize = model:GetBoundingBox()
		model:PivotTo(model:GetPivot() - bbCf.Position)

		local halfSpan = math.max(bbSize.X, bbSize.Y, 0.2) * 0.5
		local dist = (halfSpan / math.tan(math.rad(15))) * 1.24 + bbSize.Z * 0.5
		cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.18, 1).Unit * dist, Vector3.zero)
	end

	vp.Parent = parent
	return vp
end

return ItemLook
