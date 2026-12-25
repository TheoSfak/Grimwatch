-- Hands out copies of the mesh templates in ReplicatedStorage.Models (there so
-- that clients can load the textures early).
-- Every template faces -Z and has its origin at the bottom centre. Both swords
-- point down.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = {}

local EMBER = Color3.fromRGB(255, 150, 60)

local function template(name)
	return ReplicatedStorage:WaitForChild("Models"):WaitForChild(name)
end

function Models.size(name)
	return template(name).Size
end

-- A single-piece model. bottom: where its foot stands. scale: number or Vector3.
function Models.place(parent, name, bottom, scale, solid)
	local part = template(name):Clone()
	part.Size *= scale or 1
	part.CFrame = bottom * CFrame.new(0, part.Size.Y / 2, 0)
	part.Anchored = true
	part.CanCollide = solid == true
	part.CanQuery = solid == true
	part.CanTouch = false
	part.Parent = parent
	return part
end

-- A model made of moving pieces: list of { Part, Offset from the bottom centre }
function Models.pieces(name, scale)
	local list = {}
	for _, source in template(name):GetChildren() do
		local part = source:Clone()
		part.Size *= scale
		part.Anchored = false
		part.CanCollide = false
		part.CanTouch = false
		table.insert(list, { Part = part, Offset = source.CFrame.Rotation + source.CFrame.Position * scale })
	end
	return list
end

-- Invisible block used for collisions and prompts behind a detailed mesh
function Models.collider(parent, name, size, cframe, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cframe
	part.Transparency = 1
	part.Anchored = true
	part.CastShadow = false
	part.Parent = parent
	return part
end

-- A small burning ember with flames and light
function Models.flame(parent, name, cframe, range, brightness)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(0.7, 0.7, 0.7)
	part.CFrame = cframe
	part.Color = EMBER
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CastShadow = false
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 6
	fire.Color = Color3.fromRGB(255, 140, 50)
	fire.SecondaryColor = Color3.fromRGB(180, 40, 20)
	fire.Parent = part
	local source = Instance.new("PointLight")
	source.Color = EMBER
	source.Range = range
	source.Brightness = brightness
	source.Shadows = false
	source.Parent = part
	part.Parent = parent
	return part
end

return Models
