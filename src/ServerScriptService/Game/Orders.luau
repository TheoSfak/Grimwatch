-- The orders during a run: what each one can do and what it costs (Config.Orders, numbers in Config.Order).
-- Which ones are open, and the choice, are kept by Profile.luau. The clothes: OrderLook.
-- The wolf of a Wolf-Friend lives here too. No enemy looks at it, and it walks through its friends.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Enemies = require(script.Parent.Enemies)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Rigs = require(script.Parent.Rigs)

local Orders = {}

local O = Config.Order
local W = O.Wolf
local rng = Random.new()
local wolves = {} -- player -> { Model, Root, Humanoid, NextBite, Side }
local warned = {} -- player -> true: has heard that the lantern gets weak in the Gloom

PhysicsService:RegisterCollisionGroup("Friends")
PhysicsService:RegisterCollisionGroup("Companions")
PhysicsService:CollisionGroupSetCollidable("Friends", "Companions", false)
PhysicsService:CollisionGroupSetCollidable("Companions", "Companions", false)

-- At the start of a run, and again when the choice comes late or an admin changes it
local function apply(player)
	local order = player:GetAttribute("Order")
	if not player:GetAttribute("SatchelCap") then
		return -- not in a run yet
	end
	PlayerSystem.sizeBag(player)
	if order == "Shieldbearer" and not player:GetAttribute("Own_Shield") then
		PlayerSystem.giveGear(player, "Shield")
	end
	State.updateSpeed(player)
end

-- The wolf ---------------------------------------------------------------

local function sendOff(player)
	if wolves[player] then
		wolves[player].Model:Destroy()
		wolves[player] = nil
	end
end

local function beside(root)
	return Items.floorAt((root.CFrame * CFrame.new(rng:NextInteger(0, 1) * 10 - 5, 0, 4)).Position) + Vector3.new(0, 3, 0)
end

local function call(player, root)
	local model, humanoid = Rigs.wolf(W.Speed, "Companion", 0.95, Color3.fromRGB(214, 220, 232))
	-- A red collar with a small light: nobody takes it for one of the others
	local collar = Instance.new("Part")
	collar.Name = "Collar"
	collar.Shape = Enum.PartType.Cylinder
	collar.Size = Vector3.new(0.3, 1.5, 1.5)
	collar.Color = Color3.fromRGB(196, 44, 40)
	collar.Material = Enum.Material.Fabric
	collar.CanCollide = false
	collar.CanQuery = false
	collar.CanTouch = false
	collar.Massless = true
	local weld = Instance.new("Weld")
	weld.Part0 = model.PrimaryPart
	weld.Part1 = collar
	weld.C0 = CFrame.new(W.Collar) * CFrame.Angles(math.rad(-35), math.rad(90), 0)
	weld.Parent = collar
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 190, 120)
	glow.Range = 9
	glow.Brightness = 0.7
	glow.Parent = collar
	collar.Parent = model
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = "Companions"
		end
	end
	model:SetAttribute("Windup", W.Windup)
	model:SetAttribute("Owner", player.UserId)
	model:PivotTo(CFrame.new(beside(root)))
	model.Parent = Enemies.folder
	model.PrimaryPart:SetNetworkOwner(nil)
	wolves[player] = { Model = model, Root = model.PrimaryPart, Humanoid = humanoid, NextBite = 0, Side = rng:NextInteger(0, 1) * 2 - 1 }
end

local function bite(player, wolf, prey)
	wolf.NextBite = os.clock() + W.Cooldown
	wolf.Model:SetAttribute("Attack", (wolf.Model:GetAttribute("Attack") or 0) + 1)
	task.delay(W.Windup, function()
		local body = prey.PrimaryPart
		if wolves[player] == wolf and body and (body.Position - wolf.Root.Position).Magnitude < W.Bite + 4 then
			Enemies.damage(prey, W.Damage[State.get("TableLevel")] or W.Damage[1])
		end
	end)
end

local function lead(player, wolf, root)
	local at = wolf.Root.Position
	local away = root.Position - at
	if away.Magnitude > W.Lost or math.abs(away.Y) > 16 then
		if player:GetAttribute("Inside") or player:GetAttribute("Passing") then
			wolf.Humanoid:MoveTo(at) -- it waits outside the house
			return
		end
		wolf.Model:PivotTo(CFrame.new(beside(root)))
		return
	end
	-- Behind a wall that it finds no way around
	if away.Magnitude < 18 or not wolf.Was or (at - wolf.Was).Magnitude > 3 then
		wolf.Was, wolf.WasAt = at, os.clock()
	elseif os.clock() - wolf.WasAt > 2.5 then
		wolf.Was = nil
		wolf.Model:PivotTo(CFrame.new(beside(root)))
		return
	end
	-- Not far from its friend, and only what hunts already: it wakes nobody up
	local prey = Enemies.prey(root.Position, W.Reach, player)
	if prey then
		local gap = (prey.PrimaryPart.Position - at) * Vector3.new(1, 0, 1)
		wolf.Humanoid.WalkSpeed = W.Speed
		local stop = W.Bite - 1.5
		if gap.Magnitude > stop then
			Enemies.steer(wolf, at + gap.Unit * (gap.Magnitude - stop + 2))
		else
			wolf.Humanoid:MoveTo(at + gap * 0.05) -- it turns to it
		end
		if gap.Magnitude < W.Bite then
			wolf.Was = nil -- it stands because it fights
		end
		if gap.Magnitude < W.Bite and os.clock() >= wolf.NextBite then
			bite(player, wolf, prey)
		end
		return
	end
	local goal = (root.CFrame * CFrame.new(5 * wolf.Side, 0, 4)).Position
	local gap = State.flatDistance(goal, at)
	if gap > 5 then
		wolf.Humanoid.WalkSpeed = gap > 16 and W.Speed or 15
		Enemies.steer(wolf, goal)
	elseif gap < 2.5 then
		wolf.Humanoid:MoveTo(at)
	end
end

-- Run --------------------------------------------------------------------

function Orders.step()
	for _, player in Players:GetPlayers() do
		local root = State.rootOf(player)
		local order = player:GetAttribute("Order")
		local here = root and State.isRunning() and not player:GetAttribute("AtCard") and player:GetAttribute("Status") ~= "Dead"
		if order == "WolfFriend" and here then
			local wolf = wolves[player]
			if wolf and wolf.Model.Parent and wolf.Root.Parent then
				lead(player, wolf, root)
			elseif not player:GetAttribute("Inside") and not player:GetAttribute("Passing") then
				sendOff(player) -- what may be left of the last one
				call(player, root)
			end
		else
			sendOff(player)
		end
		local weak = order == "Lamplighter" and here and player:GetAttribute("InGloom") == true and player:GetAttribute("LanternOn") == true and player:GetAttribute("Lantern") < O.LampWarn
		if weak and not warned[player] then
			State.notify("Your lantern is almost spent. Get out of the Gloom!", "danger", player)
		end
		warned[player] = weak or nil
	end
end

local function inGroup(character)
	local function put(part)
		if part:IsA("BasePart") then
			part.CollisionGroup = "Friends"
		end
	end
	for _, part in character:GetDescendants() do
		put(part)
	end
	character.DescendantAdded:Connect(put)
end

function Orders.setup()
	PlayerSystem.onPrepare = apply
	local function watch(player)
		player:GetAttributeChangedSignal("Order"):Connect(function()
			apply(player)
			PlayerSystem.updateHeld(player)
		end)
		player:GetAttributeChangedSignal("AtCard"):Connect(function()
			sendOff(player) -- the run is over for them
		end)
		player.CharacterAdded:Connect(inGroup)
		if player.Character then
			inGroup(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		sendOff(player)
		warned[player] = nil
	end)
end

return Orders
