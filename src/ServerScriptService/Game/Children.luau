-- The four lost children. Each is locked in a cave that is somewhere else in every run.
-- The Beacon opens the land, the keepers drop the key, and someone carries the child home.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Land = require(ReplicatedStorage:WaitForChild("Land"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Beacon = require(script.Parent.Beacon)
local Enemies = require(script.Parent.Enemies)
local Models = require(script.Parent.Models)
local Rigs = require(script.Parent.Rigs)
local WorldBuilder = require(script.Parent.WorldBuilder)

local Children = {}

local folder = Instance.new("Folder")
folder.Name = "Children"
folder.Parent = workspace

local CAVE_SCALE = 1.5
local CAVE_SINK = 2.6 -- the cave's own floor is a little above its foot
local CAVE_FLOOR = 0.75 -- height of that floor above the ground
local FEET = 2.1 -- from a child's middle to the ground

-- Where each child stays at the keep, close to their work
local POSTS = { Vector3.new(-15, 0, 9), Vector3.new(11, 0, 6), Vector3.new(16, 0, 18), Vector3.new(7, 0, -15) }

local kids = {}
local rng = Random.new()

local function set(index, status)
	State.set("Child" .. index, status)
end

local function setPosition(index, position)
	State.set("Child" .. index .. "X", math.round(position.X))
	State.set("Child" .. index .. "Z", math.round(position.Z))
end

-- Caves -----------------------------------------------------------------------------

-- Difference between the highest and lowest ground under a cave
local function roughness(x, z)
	local low, high = math.huge, -math.huge
	for i = 0, 8 do
		local reach = i == 0 and 0 or 14
		local y = Items.groundAt(x + math.cos(i * math.pi / 4) * reach, z + math.sin(i * math.pi / 4) * reach).Y
		low, high = math.min(low, y), math.max(high, y)
	end
	return high - low
end

local function pickSpot(info)
	local best, bestRough = nil, math.huge
	for _ = 1, 120 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(info.Radius[1], info.Radius[2])
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		local clear = true
		for _, spot in WorldBuilder.Landmarks do
			clear = clear and Vector2.new(x - spot.X, z - spot.Z).Magnitude > 55
		end
		clear = clear and not Land.inBog(x, z, 22)
		for _, spot in WorldBuilder.Caves do
			clear = clear and Vector2.new(x - spot.X, z - spot.Z).Magnitude > 100
		end
		if clear then
			local rough = roughness(x, z)
			if rough < bestRough then
				best, bestRough = Items.groundAt(x, z), rough
			end
			if rough < 0.4 then
				break
			end
		end
	end
	return best or Items.groundAt(info.Radius[1], 0)
end

-- No grass on a cave floor. Moved caves give the grass back
local function clearGround(position, from, to)
	local reach = Vector3.new(18, 12, 18)
	local region = Region3.new(position - reach, position + reach):ExpandToGrid(4)
	workspace.Terrain:ReplaceMaterial(region, 4, from, to)
end

local function buildCave(kid)
	local model = Instance.new("Model")
	model.Name = "Cave"
	local base = kid.Base
	clearGround(base.Position, Enum.Material.Grass, Enum.Material.Slate)
	Models.place(model, "Cave", base * CFrame.new(0, -CAVE_SINK, 0), CAVE_SCALE)
	-- The rock is only for the eyes. These blocks stop people, with a gap at the mouth
	for angle = 45, 315, 30 do
		local turn = CFrame.Angles(0, -math.rad(angle), 0)
		Models.collider(model, "Wall", Vector3.new(7.6, 18, 4), base * turn * CFrame.new(0, 7, -12.4))
	end
	Models.collider(model, "Roof", Vector3.new(24, 3, 22), base * CFrame.new(0, 17.5, 0))
	Models.collider(model, "Floor", Vector3.new(20, 2, 24), base * CFrame.new(0, CAVE_FLOOR - 1, -1))
	Models.flame(model, "Lamp", base * CFrame.new(5.6, 6, -3), 24, 0.8)

	local cage = Instance.new("Model")
	cage.Name = "Cage"
	for _, piece in Models.pieces("Cage", 1.05) do
		local part = piece.Part
		part.CFrame = base * CFrame.new(0, CAVE_FLOOR, 2) * piece.Offset
		part.Anchored = true
		part.CanCollide = part.Name == "cage frame"
		part.CanQuery = part.CanCollide
		part.Parent = cage
	end
	-- A ribbon in the child's colour, the same as the keepers' collars
	local ribbon = Instance.new("Part")
	ribbon.Name = "Ribbon"
	ribbon.Size = Vector3.new(5.9, 0.7, 0.15)
	ribbon.CFrame = base * CFrame.new(0, CAVE_FLOOR + 5.4, -1.1)
	ribbon.Color = kid.Info.Color
	ribbon.Material = Enum.Material.Fabric
	ribbon.Anchored = true
	ribbon.CanCollide = false
	ribbon.Parent = cage
	cage.Parent = model
	kid.Cage = cage
	model.Parent = folder
end

-- The child -------------------------------------------------------------------------

-- home: a child at the keep walks around, so only then it gets a Humanoid
local function makeRig(kid, home)
	if kid.Model then
		kid.Model:Destroy()
	end
	kid.Model, kid.Humanoid = Rigs.child(kid.Info.Name, home and 7 or nil)
	kid.Root = kid.Model.PrimaryPart
end

local function leave(player)
	if player.Parent then
		player:SetAttribute("Carrying", 0)
		State.updateSpeed(player)
	end
end

local function putDown(kid, position)
	local ground = position.Y < -30 and Items.groundAt(position.X, position.Z) or Items.floorAt(position)
	kid.Carrier = nil
	if kid.Weld then
		kid.Weld:Destroy()
		kid.Weld = nil
	end
	kid.Root.Anchored = true
	kid.Model:PivotTo(CFrame.new(ground + Vector3.new(0, FEET, 0)))
	kid.At = ground
	kid.Prompt.Enabled = true
	setPosition(kid.Index, ground)
	set(kid.Index, "Free")
end

local function pickUp(kid, player)
	if State.get("Child" .. kid.Index) ~= "Free" or not State.isAlive(player) or not State.isRunning() then
		return
	end
	if (player:GetAttribute("Carrying") or 0) > 0 then
		State.notify("You can carry one child at a time", "info", player)
		return
	end
	local root = State.rootOf(player)
	kid.Prompt.Enabled = false
	kid.Carrier = player
	kid.At = root.Position
	kid.Root.Anchored = false
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = kid.Root
	weld.C0 = CFrame.new(0, 0.7, 1.25) -- on the back
	weld.Parent = kid.Root
	kid.Weld = weld
	player:SetAttribute("Carrying", kid.Index)
	State.updateSpeed(player)
	set(kid.Index, "Carried")
	State.fx("pickup", root.Position)
	State.notify(player.DisplayName .. " carries " .. kid.Info.Name, "good")
end

local function unlock(kid, player)
	local status = State.get("Child" .. kid.Index)
	if not State.isAlive(player) or not State.isRunning() then
		return
	end
	if status == "Lost" then
		State.notify("Locked. Defeat the keepers with the collars to get the key", "danger", player)
		return
	elseif status ~= "Key" then
		return
	end
	kid.Lock:Destroy()
	-- The cage falls apart and leaves the child free
	State.fx("wallBreak", kid.Cage["cage frame"].Position)
	kid.Cage:Destroy()
	putDown(kid, kid.Root.Position)
	State.notify(kid.Info.Name .. " is free! Carry " .. kid.Info.Name .. " home", "good")
end

local function bringHome(kid)
	local player = kid.Carrier
	local at = kid.At
	kid.Carrier = nil
	kid.Weld = nil
	leave(player)
	makeRig(kid, true)
	local ground = Items.floorAt(at)
	kid.Model:PivotTo(CFrame.new(ground + Vector3.new(3, FEET + 1, 0)))
	kid.Model.Parent = Enemies.folder
	kid.Root:SetNetworkOwner(nil)
	kid.NextWander = 0
	set(kid.Index, "Safe")
	State.fx("levelUp", ground + Vector3.new(0, 3, 0))
end

local function reveal(kid)
	local index, info = kid.Index, kid.Info
	Enemies.spawnKeepers(index, info, kid.Base * Vector3.new(0, 0, -24))
	kid.Lock.Enabled = true
	setPosition(index, kid.Base.Position)
	set(index, "Lost")
	-- After the message about the fire, not together with it
	task.delay(5, function()
		if State.isRunning() and State.get("Child" .. index) == "Lost" then
			State.notify("A lost child is crying in the dark: " .. info.Name .. ". Follow the face at the edge of the screen", "info")
		end
	end)
end

local function stepCarried(kid)
	local player = kid.Carrier
	local root = player.Parent and State.isAlive(player) and State.rootOf(player)
	if not root or not kid.Root:IsDescendantOf(workspace) then
		if not kid.Root:IsDescendantOf(workspace) then
			local old = kid.At
			Children.makeCaged(kid)
			kid.At = old
		end
		leave(player)
		putDown(kid, kid.At)
		State.notify(kid.Info.Name .. " was left behind and needs help", "danger")
		return
	end
	kid.At = root.Position
	setPosition(kid.Index, kid.At)
	if State.flatDistance(kid.At, Vector3.zero) < State.get("SafeRadius") - 8 then
		bringHome(kid)
	end
end

local function stepHome(kid)
	if kid.Root.Position.Y < -30 then
		kid.Model:PivotTo(CFrame.new(Items.groundAt(POSTS[kid.Index].X, POSTS[kid.Index].Z) + Vector3.new(0, 4, 0)))
	end
	if os.clock() > kid.NextWander then
		kid.NextWander = os.clock() + rng:NextNumber(8, 20)
		local angle = rng:NextNumber(0, math.pi * 2)
		kid.Goal = POSTS[kid.Index] + Vector3.new(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(0, 4)
	end
	-- Hurry when still far from the post
	kid.Humanoid.WalkSpeed = State.flatDistance(kid.Root.Position, kid.Goal) > 14 and 13.5 or 6
	Enemies.steer(kid, kid.Goal)
end

-- A child that stands still: in the cage, or left on the way
function Children.makeCaged(kid)
	makeRig(kid, false)
	kid.Root.Anchored = true
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CarryPrompt"
	prompt.ActionText = "Carry home"
	prompt.ObjectText = kid.Info.Name
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Triggered:Connect(function(player)
		pickUp(kid, player)
	end)
	prompt.Parent = kid.Root
	kid.Prompt = prompt
	kid.Model.Parent = folder
end

-- Runs before the trees grow, so that they leave room for the caves
function Children.reset()
	for _, player in game:GetService("Players"):GetPlayers() do
		player:SetAttribute("Carrying", 0)
	end
	folder:ClearAllChildren()
	table.clear(kids)
	for _, spot in WorldBuilder.Caves do
		clearGround(spot, Enum.Material.Slate, Enum.Material.Grass)
	end
	table.clear(WorldBuilder.Caves)
	for index, info in Config.Children do
		local ground = pickSpot(info)
		table.insert(WorldBuilder.Caves, ground)
		-- The mouth looks towards the keep
		local kid = { Index = index, Info = info, Base = CFrame.lookAt(ground, Vector3.new(0, ground.Y, 0)) }
		kids[index] = kid
		buildCave(kid)
		Children.makeCaged(kid)
		kid.Model:PivotTo(kid.Base * CFrame.new(0, CAVE_FLOOR + FEET + 0.3, 2))
		local lock = Instance.new("ProximityPrompt")
		lock.Name = "LockPrompt"
		lock.ActionText = "Unlock"
		lock.ObjectText = info.Name .. "'s cage"
		lock.HoldDuration = 1.5
		lock.MaxActivationDistance = 12
		lock.RequiresLineOfSight = false
		lock.Enabled = false
		lock.Triggered:Connect(function(player)
			unlock(kid, player)
		end)
		lock.Parent = kid.Cage["cage frame"]
		kid.Lock = lock
		State.set("Child" .. index .. "X", nil)
		State.set("Child" .. index .. "Z", nil)
		set(index, "Hidden")
	end
end

function Children.step()
	for index, kid in kids do
		local status = State.get("Child" .. index)
		if status == "Hidden" then
			if State.get("BeaconLevel") >= kid.Info.Level then
				reveal(kid)
			end
		elseif status == "Lost" then
			if Enemies.keepersLeft(index) == 0 then
				set(index, "Key")
				State.fx("chest", kid.Base * Vector3.new(0, 3, -18))
				State.notify("The last keeper drops the key to " .. kid.Info.Name .. "'s cage", "good")
			end
		elseif status == "Carried" then
			stepCarried(kid)
		elseif status == "Safe" then
			stepHome(kid)
		end
	end
end

-- What the children at the keep bring in every morning
function Children.dawn()
	if State.isHome(2) then
		if State.get("BeaconNextFed") > 0 then
			Beacon.addFuel(5 * Config.Fuel.Log)
		else
			State.set("Stock_Log", State.get("Stock_Log") + 5) -- the fire is as big as it gets
		end
	end
	if State.isHome(3) then
		Items.drop("Turnip", kids[3].Root.Position, 2)
	end
	if State.isHome(4) then
		State.set("Stock_Iron", State.get("Stock_Iron") + 2)
		State.set("Stock_Coal", State.get("Stock_Coal") + 2)
	end
end

function Children.hornCall()
	State.fx("horn", kids[1].Root.Position)
end

return Children
