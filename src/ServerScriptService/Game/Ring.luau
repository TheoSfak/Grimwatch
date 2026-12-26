-- The old ring of the keep. When the light of the Beacon grows, its walls, towers and gates move out
-- to the new edge, and more walls rise between them. (What players built moves in Structures.luau.)
-- The server puts everything in its new place at once, and Base.client.luau lets it slide there.

local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Models = require(script.Parent.Models)
local Resources = require(script.Parent.Resources)
local Structures = require(script.Parent.Structures)

local Ring = {}

local HOME = 46 -- the ring as it was built
local FITS = 50 -- it reaches as far as this light, so it starts to move after that
local GROUND = 1.8
local FIRST, NEXT, GATE_ROOM = 16.5, 21, 20 -- along the ring: from a tower to the first wall, to the next one, free beside a gate
local LAMPS = 12

local keep
local homes = {} -- part -> where it stood first
local walls = {} -- { Part, Quarter, Side, Slot, Rel, Extra }
local radius = HOME

local function onRing(angle, out)
	local x, z = math.cos(angle) * out, math.sin(angle) * out
	return Vector3.new(x, Items.groundAt(x, z).Y - GROUND, z)
end

local function facing(angle, out)
	local at = onRing(angle, out)
	return CFrame.lookAt(at, Vector3.new(0, at.Y, 0))
end

local solid = OverlapParams.new()
solid.FilterType = Enum.RaycastFilterType.Include
solid.RespectCanCollide = true

-- Is something in the way that does not give way? size: of what comes
local function stuck(cframe, size)
	local list = { workspace:FindFirstChild("Houses"), workspace:FindFirstChild("Children"), workspace:FindFirstChild("Built") }
	for _, place in workspace.World:GetChildren() do
		if place ~= keep then
			table.insert(list, place)
		end
	end
	solid.FilterDescendantsInstances = list
	for _, part in workspace:GetPartBoundsInBox(cframe * CFrame.new(0, 4, 0), Vector3.new(size.X, 5, size.Z), solid) do
		local model = part:FindFirstAncestorOfClass("Model")
		while model and not model:GetAttribute("Piece") and model.Parent and model.Parent:IsA("Model") do
			model = model.Parent
		end
		local id = model and model:GetAttribute("Piece")
		if not (id and Structures.onRing(id)) then -- pieces on the edge move away themselves
			return true
		end
	end
	return false
end

-- Moves a part and tells the clients where it came from
local function put(part, cframe, number)
	local from = part.CFrame
	part.CFrame = cframe
	part:SetAttribute("Slide", from.Position - cframe.Position)
	part:SetAttribute("SlideNo", number)
end

local function place(number)
	-- Gates keep their width and stay on the paths
	local out = radius - HOME
	for part, home in homes do
		local x, z = home.X, home.Z
		if string.match(part.Name, "^Gate") or string.match(part.Name, "^Torch") then
			local way = math.abs(x) > math.abs(z) and Vector3.new(math.sign(x), 0, 0) or Vector3.new(0, 0, math.sign(z))
			local at = home.Position + way * out
			local lift = Items.groundAt(at.X, at.Z).Y - GROUND
			put(part, home + way * out + Vector3.new(0, lift, 0), number)
		end
	end
	-- Towers stand between the gates. One may step aside a little for an old house
	for _, corner in { 1, 3, 5, 7 } do
		local first = corner * math.pi / 4
		local parts = {}
		for part, home in homes do
			local isTower = string.match(part.Name, "Tower") or part.Name == "Banner"
			if isTower and math.abs(math.atan2(math.sin(math.atan2(home.Z, home.X) - first), math.cos(math.atan2(home.Z, home.X) - first))) < 0.5 then
				table.insert(parts, part)
			end
		end
		local angle, free = first, false
		for _, turn in { 0, 5, -5, 10, -10, 15, -15 } do
			angle = first + math.rad(turn)
			free = radius == HOME or not stuck(facing(angle, radius + 0.7), Vector3.new(14, 0, 14))
			if free then
				break
			end
		end
		local before = CFrame.lookAt(Vector3.new(math.cos(first), 0, math.sin(first)) * (HOME + 0.67), Vector3.zero)
		local after = free and facing(angle, radius + 0.67) or before + Vector3.new(0, -80, 0)
		for _, part in parts do
			put(part, after * before:ToObjectSpace(homes[part]), number)
		end
		if free and radius > HOME then
			Resources.clear(after, Vector3.new(15, 0, 15))
		end
	end
	-- Walls: as many as fit between a tower and a gate, with gaps between them
	local arc = radius * math.pi / 4
	for _, wall in walls do
		local along = FIRST + NEXT * (wall.Slot - 1)
		local angle = wall.Quarter * math.pi / 2 + math.pi / 4 + wall.Side * along / radius
		local at = facing(angle, radius)
		local fits = wall.Slot == 1 or along < arc - GATE_ROOM
		if fits and radius > HOME then
			fits = not stuck(at, Vector3.new(13, 0, 4))
		end
		if fits then
			local from = wall.Part.Position.Y < -40 and facing(angle, radius * 0.8) * wall.Rel or wall.Part.CFrame
			wall.Part.CFrame = from
			put(wall.Part, at * wall.Rel, number)
			if radius > HOME then
				Resources.clear(at, Vector3.new(16, 0, 5))
			end
		else
			wall.Part.CFrame = at * wall.Rel + Vector3.new(0, -80, 0)
			wall.Part:SetAttribute("SlideNo", nil)
		end
	end
end

-- Lamps on the edge of the light ------------------------------------------------------

local lamps = {}

local function lampAt(i, out)
	local angle = (i - 0.5) / LAMPS * math.pi * 2
	local at = Items.groundAt(math.cos(angle) * out, math.sin(angle) * out)
	return CFrame.lookAt(at, Vector3.new(0, at.Y, 0))
end

local function placeLamps(number)
	for i, lamp in lamps do
		local from = lamp:GetPivot().Position
		local at = lampAt(i, State.get("SafeRadius") - 2)
		lamp:PivotTo(at)
		lamp:SetAttribute("Slide", from - at.Position)
		lamp:SetAttribute("SlideNo", number)
	end
end

function Ring.light()
	if #lamps > 0 then
		return
	end
	local wood = Color3.fromRGB(92, 64, 42)
	for i = 1, LAMPS do
		local lamp = Instance.new("Model")
		lamp.Name = "Lamp"
		local function post(size, cframe)
			local part = Instance.new("Part")
			part.Size, part.CFrame = size, cframe
			part.Color, part.Material = wood, Enum.Material.Wood
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.Parent = lamp
		end
		post(Vector3.new(0.4, 7, 0.4), CFrame.new(0, 3.5, 0))
		post(Vector3.new(0.3, 0.3, 1.8), CFrame.new(0, 6.7, -0.7))
		local size = Models.size("Lantern")
		Models.place(lamp, "Lantern", CFrame.new(0, 6.5 - size.Y, -1.4), 1).CastShadow = false
		local glow = Models.collider(lamp, "Glow", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 6.5 - size.Y / 2, -1.4))
		glow.CanCollide, glow.CanQuery = false, false
		glow.Transparency, glow.Color, glow.Material = 0, Color3.fromRGB(255, 196, 110), Enum.Material.Neon
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(255, 190, 110), 22, 1.4, false
		light.Parent = glow
		lamp.WorldPivot = CFrame.identity
		lamp:PivotTo(lampAt(i, State.get("SafeRadius") - 2))
		lamp.Parent = keep
		table.insert(lamps, lamp)
	end
end

-- Growing -----------------------------------------------------------------------------

-- number: counts how often the ring has moved
function Ring.grow(new, number)
	local before = radius
	radius = HOME * math.max(new / FITS, 1)
	if radius > before then
		place(number)
	end
	placeLamps(number)
end

function Ring.setup()
	keep = workspace.World.Keep
	local originals = {}
	for _, part in keep:GetChildren() do
		if part:IsA("BasePart") then
			homes[part] = part.CFrame
			if part.Name == "Wall" or part.Name == "LowWall" then
				table.insert(originals, part)
			end
		end
	end
	for _, part in originals do
		local home = homes[part]
		homes[part] = nil
		local angle = math.atan2(home.Z, home.X)
		local quarter = math.floor(angle / (math.pi / 2))
		local side = angle - quarter * math.pi / 2 > math.pi / 4 and 1 or -1
		local rel = CFrame.lookAt(home.Position * Vector3.new(1, 0, 1), Vector3.zero):ToObjectSpace(home)
		table.insert(walls, { Part = part, Quarter = quarter, Side = side, Slot = 1, Rel = rel, Home = home })
	end
	-- The walls that only rise when the ring is wide enough wait under the ground
	local first = #walls
	for slot = 2, 3 do
		for i = 1, first do
			local like, spot = walls[(i * 3 + slot) % first + 1], walls[i]
			local part = like.Part:Clone()
			part.CFrame = like.Home + Vector3.new(0, -80, 0)
			part.Parent = keep
			table.insert(walls, { Part = part, Quarter = spot.Quarter, Side = spot.Side, Slot = slot, Rel = like.Rel })
		end
	end
end

function Ring.reset()
	radius = HOME
	for part, home in homes do
		part.CFrame = home
		part:SetAttribute("SlideNo", nil)
	end
	for _, wall in walls do
		wall.Part.CFrame = wall.Home or wall.Part.CFrame.Rotation + Vector3.new(0, -80, 0)
		wall.Part:SetAttribute("SlideNo", nil)
	end
	for _, lamp in lamps do
		lamp:Destroy()
	end
	table.clear(lamps)
end

return Ring
