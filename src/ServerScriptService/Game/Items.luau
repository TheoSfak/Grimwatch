-- Satchel contents (player attributes) and items lying on the ground.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Models = require(script.Parent.Models)

local Items = {}

local folder = Instance.new("Folder")
folder.Name = "GroundItems"
folder.Parent = workspace
Items.folder = folder

local PICKUP_REACH = 7 -- picking up one item also takes the same kind nearby

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }

function Items.groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -240, 0), groundParams)
	return Vector3.new(x, hit and hit.Position.Y or 0, z)
end

-- The surface under a point: a built floor if there is one, otherwise the ground
local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Include
floorParams.RespectCanCollide = true

local function floorUnder(x, y, z)
	floorParams.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("World"), workspace:FindFirstChild("Built"), workspace:FindFirstChild("Children") }
	local hit = workspace:Raycast(Vector3.new(x, y + 1, z), Vector3.new(0, -60, 0), floorParams)
	return hit and hit.Position or Items.groundAt(x, z)
end

function Items.floorAt(position)
	return floorUnder(position.X, position.Y, position.Z)
end

function Items.count(player, id)
	return player:GetAttribute("Inv_" .. id) or 0
end

function Items.used(player)
	local total = 0
	for _, id in Config.ItemOrder do
		total += Items.count(player, id)
	end
	return total
end

local function setCount(player, id, amount)
	player:SetAttribute("Inv_" .. id, amount)
	player:SetAttribute("SatchelUsed", Items.used(player))
end

-- Returns how many fitted
function Items.give(player, id, amount)
	local space = (player:GetAttribute("SatchelCap") or 0) - Items.used(player)
	local fitted = math.clamp(amount, 0, math.max(space, 0))
	if fitted > 0 then
		setCount(player, id, Items.count(player, id) + fitted)
	end
	return fitted
end

-- Returns how many were taken
function Items.take(player, id, amount)
	local taken = math.min(amount, Items.count(player, id))
	if taken > 0 then
		setCount(player, id, Items.count(player, id) - taken)
	end
	return taken
end

function Items.clear(player)
	for _, id in Config.ItemOrder do
		player:SetAttribute("Inv_" .. id, 0)
	end
	player:SetAttribute("SatchelUsed", 0)
end

-- Item id to model scale. The pelt has no model and stays a flat piece of fur.
local scales = { Log = 1.45, Coal = 1, Iron = 1, RawMeat = Vector3.new(2, 3.4, 1.7), CookedMeat = Vector3.new(2, 3.4, 1.7) }

-- Things without a model: { shape, size, material }
local plain = {
	Turnip = { Enum.PartType.Ball, Vector3.new(1.1, 1.1, 1.1), Enum.Material.SmoothPlastic },
	Sigil = { Enum.PartType.Cylinder, Vector3.new(0.25, 1.2, 1.2), Enum.Material.Neon },
	Stew = { Enum.PartType.Cylinder, Vector3.new(0.7, 1.4, 1.4), Enum.Material.Wood },
}

local function shapeFor(id, bottom)
	local look = plain[id]
	if look then
		local part = Instance.new("Part")
		part.Name = id
		part.Shape = look[1]
		part.Size = look[2]
		part.Material = look[3]
		part.Color = Config.Items[id].Color
		part.Anchored = true
		part.CanCollide = false
		local round = look[1] == Enum.PartType.Ball
		part.CFrame = bottom * CFrame.new(0, (round and look[2].Y or look[2].X) / 2, 0) * CFrame.Angles(0, 0, round and 0 or math.pi / 2)
		if id == "Turnip" then
			local leaf = Instance.new("Part")
			leaf.Size = Vector3.new(0.5, 0.8, 0.12)
			leaf.Color = Color3.fromRGB(88, 140, 66)
			leaf.Anchored = true
			leaf.CanCollide = false
			leaf.CanQuery = false
			leaf.CFrame = part.CFrame * CFrame.new(0, 0.8, 0)
			leaf.Parent = part
		end
		return part
	end
	if scales[id] then
		local part = Models.place(nil, id, bottom, scales[id])
		part.CanQuery = true
		return part
	end
	local part = Instance.new("Part")
	part.Name = id
	part.Size = Vector3.new(2.2, 0.3, 1.7)
	part.Color = Config.Items[id].Color
	part.Material = Enum.Material.Carpet
	part.Anchored = true
	part.CanCollide = false
	part.CFrame = bottom * CFrame.new(0, 0.15, 0)
	return part
end

local function pickUp(player, part)
	if not State.isAlive(player) or not part.Parent then
		return
	end
	local id = part:GetAttribute("ItemId")
	local origin = part.Position
	local got = 0
	for _, other in folder:GetChildren() do
		if other:GetAttribute("ItemId") == id and (other.Position - origin).Magnitude <= PICKUP_REACH then
			if Items.give(player, id, 1) == 0 then
				break
			end
			other:Destroy()
			got += 1
		end
	end
	if got == 0 then
		State.notify("Your satchel is full", "danger", player)
	else
		State.fx("pickup", origin)
	end
end

function Items.drop(id, position, amount)
	local info = Config.Items[id]
	for i = 1, amount or 1 do
		local angle = math.random() * math.pi * 2
		local spread = i == 1 and 0.5 or math.random() * 2.5 + 1
		local ground = floorUnder(position.X + math.cos(angle) * spread, position.Y, position.Z + math.sin(angle) * spread)

		local part = shapeFor(id, CFrame.new(ground) * CFrame.Angles(0, angle, 0))
		part:SetAttribute("ItemId", id)

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Pick up"
		prompt.ObjectText = info.Name
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Triggered:Connect(function(player)
			pickUp(player, part)
		end)
		prompt.Parent = part
		part.Parent = folder
	end
end

function Items.reset()
	folder:ClearAllChildren()
end

return Items
