-- Where things are: the regions, the old places and the bogs. Shared, so that the map on the
-- screen, the ground and everything that grows or hunts agree.

local Land = {}

Land.WALL = 684 -- the grey wall stands here

-- The three outer regions share the land around Hearthwood. Angle: their middle, in degrees (0 = east, 90 = south)
Land.HEART = 235 -- so far reaches Hearthwood. Label: where its name stands on the map
Land.Regions = {
	Hearthwood = { Name = "Hearthwood", Color = Color3.fromRGB(112, 136, 74), Soil = Enum.Material.Grass },
	Crags = { Name = "The Ashen Crags", Color = Color3.fromRGB(126, 122, 126), Angle = -90, Label = Vector2.new(300, -350), Soil = Enum.Material.Basalt, Info = "Iron and coal. Orcs roam here, rooks circle above" },
	Fen = { Name = "The Sunken Fen", Color = Color3.fromRGB(84, 116, 100), Angle = 30, Label = Vector2.new(440, 40), Soil = Enum.Material.Mud, Info = "Copper. Goblins and bears. Mud slows you" },
	Ruins = { Name = "The Gilded Ruins", Color = Color3.fromRGB(190, 160, 84), Angle = 150, Label = Vector2.new(-470, 270), Soil = Enum.Material.LeafyGrass, Info = "Gold. Spiders, gargoyles and the Oathbroken guard it" },
}

-- Chests: how many wait there. Guards: Oathbroken hold it
-- The King's Hall floats high above this point, away from the catacombs
Land.HallAt = Vector3.new(520, 0, 520)

Land.Landmarks = {
	Watchtower = { Name = "Watchtower", At = Vector3.new(-92, 0, -62) },
	Cart = { Name = "Broken Cart", At = Vector3.new(72, 0, 86) },
	Shrine = { Name = "Old Shrine", At = Vector3.new(-190, 0, 200) },
	Graveyard = { Name = "Graveyard", At = Vector3.new(-320, 0, -90) },
	Fort = { Name = "Fallen Fort", At = Vector3.new(50, 0, -440), Guards = true },
	Camp = { Name = "Raider Camp", At = Vector3.new(405, 0, 190), Guards = true },
	Quarry = { Name = "Old Quarry", At = Vector3.new(-270, 0, -510) },
	OldForge = { Name = "Old Forge", At = Vector3.new(150, 0, -325) },
	Gate = { Name = "The King's Gate", At = Vector3.new(-405, 0, -215) },
	Chapel = { Name = "Sunken Chapel", At = Vector3.new(390, 0, 420) },
	Court = { Name = "Golden Court", At = Vector3.new(-430, 0, 390), Guards = true },
}

-- Old stones, one in every outer region. Lit, they bring people back to the fire once a night
Land.Stones = {
	Crags = Vector3.new(-120, 0, -410),
	Fen = Vector3.new(215, 0, 365),
	Ruins = Vector3.new(-405, 0, 140),
}

local function turnBetween(a, b)
	return math.abs((a - b + 180) % 360 - 180)
end

-- The borders wind a little, so that they do not look drawn with a ruler
function Land.regionAt(x, z)
	local bend = math.noise(x / 85, z / 85, 3.7)
	if math.sqrt(x * x + z * z) + bend * 60 < Land.HEART then
		return "Hearthwood"
	end
	local angle = math.deg(math.atan2(z, x)) + math.noise(x / 110, z / 110, 9.1) * 22
	local best, nearest = "Crags", math.huge
	for id, region in Land.Regions do
		local away = region.Angle and turnBetween(angle, region.Angle) or math.huge
		if away < nearest then
			best, nearest = id, away
		end
	end
	return best
end

-- Pools of mud in the fen: always the same ones. { x, z, radius }
Land.Bogs = {}
do
	local rng = Random.new(77)
	for _ = 1, 600 do
		if #Land.Bogs >= 26 then
			break
		end
		local x, z = rng:NextNumber(-150, 640), rng:NextNumber(60, 660)
		local radius = rng:NextNumber(11, 21)
		local clear = Land.regionAt(x, z) == "Fen" and x * x + z * z < (Land.WALL - 40) ^ 2
		for _, mark in Land.Landmarks do
			clear = clear and (Vector3.new(x, 0, z) - mark.At).Magnitude > radius + 34
		end
		for _, at in Land.Stones do
			clear = clear and (Vector3.new(x, 0, z) - at).Magnitude > radius + 20
		end
		for _, bog in Land.Bogs do
			clear = clear and (Vector2.new(x, z) - Vector2.new(bog[1], bog[2])).Magnitude > radius + bog[3] + 14
		end
		if clear then
			table.insert(Land.Bogs, { x, z, radius })
		end
	end
end

function Land.inBog(x, z, margin)
	for _, bog in Land.Bogs do
		local reach = bog[3] + (margin or 0)
		if (x - bog[1]) ^ 2 + (z - bog[2]) ^ 2 < reach * reach then
			return true
		end
	end
	return false
end

return Land
