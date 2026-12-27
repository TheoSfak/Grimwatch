-- Satchel contents (player attributes) and items lying on the ground.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))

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
	floorParams.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("World"), workspace:FindFirstChild("Built"), workspace:FindFirstChild("Children"), workspace:FindFirstChild("Houses"), workspace:FindFirstChild("Indoors"), workspace:FindFirstChild("Catacombs") }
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

State.takeFromBag = Items.take

function Items.clear(player)
	for _, id in Config.ItemOrder do
		player:SetAttribute("Inv_" .. id, 0)
	end
	player:SetAttribute("SatchelUsed", 0)
end

-- How high an item floats, so that the grass does not hide it. Loot.client.luau lets it turn and bob
local FLOAT = 2.1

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
		State.notify("Your bag is full", "danger", player)
	else
		State.fx("pickup", origin)
		player:SetAttribute("Picks", (player:GetAttribute("Picks") or 0) + 1) -- the clients show the reach
	end
end

function Items.drop(id, position, amount)
	local info = Config.Items[id]
	for i = 1, amount or 1 do
		local angle = math.random() * math.pi * 2
		local spread = (i == 1 and 0.8 or 1.4) + math.random() * 1.8 -- never two in one spot
		local ground = floorUnder(position.X + math.cos(angle) * spread, position.Y, position.Z + math.sin(angle) * spread)

		local part = ItemLook.make(id)
		part:PivotTo(CFrame.new(ground + Vector3.new(0, FLOAT, 0)) * CFrame.Angles(0, angle, 0))
		part:SetAttribute("ItemId", id)
		part:SetAttribute("When", workspace:GetServerTimeNow())
		part:SetAttribute("From", position) -- it flies out of the place where it was dropped

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Pick up"
		prompt.ObjectText = info.Name
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Triggered:Connect(function(player)
			pickUp(player, part)
		end)
		prompt.Parent = part
		part.CanQuery = true
		part.Parent = folder
	end
end

function Items.reset()
	folder:ClearAllChildren()
end

return Items
