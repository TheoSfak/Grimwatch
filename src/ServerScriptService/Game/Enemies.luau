-- Wolves, Oathbroken raiders and the lost squire.

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Beacon = require(script.Parent.Beacon)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Rigs = require(script.Parent.Rigs)
local WorldBuilder = require(script.Parent.WorldBuilder)

local Enemies = {}

local folder = Instance.new("Folder")
folder.Name = "Enemies"
folder.Parent = workspace
Enemies.folder = folder

local active = {} -- model -> enemy
local squire = nil
local campCleared = {} -- landmark name -> night its guards were found dead
local rng = Random.new()

local sightParams = RaycastParams.new()
sightParams.FilterType = Enum.RaycastFilterType.Exclude
sightParams.RespectCanCollide = true

local function refreshSight()
	local ignore = { folder, Items.folder }
	for _, player in State.alivePlayers() do
		table.insert(ignore, player.Character)
	end
	sightParams.FilterDescendantsInstances = ignore
end

-- Walk straight when the way is clear, otherwise follow a path
local function steer(unit, goal)
	local root, humanoid = unit.Root, unit.Humanoid
	local flat = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z)
	if flat.Magnitude < 2 then
		return
	end
	local blocked = workspace:Spherecast(root.Position + Vector3.new(0, 0.6, 0), 1, flat, sightParams)
	if not blocked then
		unit.Path = nil
		humanoid:MoveTo(goal)
		return
	end
	local now = os.clock()
	if now >= (unit.NextPath or 0) and not unit.Computing then
		unit.NextPath = now + 1.5
		unit.Computing = true
		task.spawn(function()
			local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
			local ok = pcall(path.ComputeAsync, path, root.Position, goal)
			unit.Computing = false
			if ok and path.Status == Enum.PathStatus.Success then
				unit.Path = path:GetWaypoints()
				unit.Waypoint = 2
			else
				unit.Path = nil
			end
		end)
	end
	local point = unit.Path and unit.Path[unit.Waypoint]
	if point then
		if State.flatDistance(point.Position, root.Position) < 3.5 then
			unit.Waypoint += 1
			point = unit.Path[unit.Waypoint] or point
		end
		if point.Action == Enum.PathWaypointAction.Jump then
			humanoid.Jump = true
		end
		humanoid:MoveTo(point.Position)
	else
		humanoid:MoveTo(goal)
	end
end

local function healthBar(model, root)
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthBar"
	gui.Size = UDim2.fromScale(3.4, 0.4)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
	gui.MaxDistance = 70
	gui.Enabled = false
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(16, 14, 18)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(200, 52, 44)
	fill.BorderSizePixel = 0
	fill.Parent = back
	gui.Adornee = root
	gui.Parent = model
	return gui, fill
end

function Enemies.spawn(kind, position, toughness)
	local stats = Config.Enemies[kind]
	local model, humanoid = (kind == "Wolf" and Rigs.wolf or Rigs.oathbroken)(stats.Speed)
	local root = model.PrimaryPart
	model:SetAttribute("Kind", "Enemy")
	model:PivotTo(CFrame.new(position + Vector3.new(0, 4, 0)))
	local gui, fill = healthBar(model, root)
	model.Parent = folder
	root:SetNetworkOwner(nil)
	local enemy = {
		Kind = kind,
		Stats = stats,
		Model = model,
		Root = root,
		Humanoid = humanoid,
		Health = stats.Health * (toughness or 1),
		MaxHealth = stats.Health * (toughness or 1),
		Home = position,
		NextAttack = 0,
		NextWander = 0,
		Bar = gui,
		Fill = fill,
	}
	active[model] = enemy
	return enemy
end

function Enemies.count(kind)
	local total = 0
	for _, enemy in active do
		if enemy.Kind == kind then
			total += 1
		end
	end
	return total
end

local function remove(enemy)
	active[enemy.Model] = nil
	enemy.Model:Destroy()
end

function Enemies.damage(model, amount, attacker)
	local enemy = active[model]
	if not enemy then
		return
	end
	enemy.Health -= amount
	enemy.Angry = attacker
	enemy.AngryUntil = os.clock() + 8
	enemy.Bar.Enabled = true
	enemy.Fill.Size = UDim2.fromScale(math.clamp(enemy.Health / enemy.MaxHealth, 0, 1), 1)
	State.fx(enemy.Kind == "Wolf" and "hit" or "hitMetal", enemy.Root.Position)
	-- Small knockback. A trap has no attacker
	local root = attacker and State.rootOf(attacker)
	if root then
		local push = enemy.Root.Position - root.Position
		push = Vector3.new(push.X, 0, push.Z)
		if push.Magnitude > 0.1 then
			enemy.Root:ApplyImpulse((push.Unit * 26 + Vector3.new(0, 12, 0)) * enemy.Root.AssemblyMass)
		end
	end
	if enemy.Health <= 0 then
		local at = enemy.Root.Position
		State.fx(enemy.Kind == "Wolf" and "wolfDown" or "raiderDown", at)
		if enemy.Kind == "Wolf" then
			Items.drop("RawMeat", at, 1)
			Items.drop("Pelt", at, 1)
		else
			Items.drop("Iron", at, 2)
			Items.drop("Coal", at, 1)
			if enemy.Camp or rng:NextNumber() < 0.5 then
				Items.drop("Sigil", at, 1)
			end
		end
		remove(enemy)
	end
end

local function nearestPlayer(position, reach, avoidLight)
	local best, bestDistance = nil, reach
	for _, player in State.alivePlayers() do
		local at = State.rootOf(player).Position
		local distance = State.flatDistance(at, position)
		if distance < bestDistance and not (avoidLight and Beacon.isSafe(at)) then
			best, bestDistance = player, distance
		end
	end
	return best, bestDistance
end

local function strike(enemy, target)
	local now = os.clock()
	if now < enemy.NextAttack then
		return
	end
	enemy.NextAttack = now + enemy.Stats.Cooldown
	enemy.Model:SetAttribute("Attack", (enemy.Model:GetAttribute("Attack") or 0) + 1)
	local root = State.rootOf(target)
	PlayerSystem.damage(target, enemy.Stats.Damage, root and root.Position)
end

local function stepWolf(enemy)
	local at = enemy.Root.Position
	local night = State.isNight()
	local target
	if enemy.Angry and os.clock() < enemy.AngryUntil and State.isAlive(enemy.Angry) then
		target = enemy.Angry
		if Beacon.isSafe(State.rootOf(target).Position) then
			target = nil
		end
	end
	target = target or nearestPlayer(at, enemy.Stats.Sight * (night and 1.5 or 1), true)
	enemy.Model:SetAttribute("Hunting", target ~= nil) -- the clients growl on this
	if target then
		enemy.Humanoid.WalkSpeed = enemy.Stats.Speed
		local goal = State.rootOf(target).Position
		if State.flatDistance(goal, at) <= enemy.Stats.Range then
			strike(enemy, target)
		end
		steer(enemy, goal)
		return
	end
	-- Fire scares wolves away
	if Beacon.isSafe(at) then
		enemy.Humanoid.WalkSpeed = enemy.Stats.Speed
		-- The light has grown over their den, so they move further out
		if State.flatDistance(enemy.Home, Vector3.zero) < State.get("SafeRadius") + 8 then
			local out = Vector3.new(enemy.Home.X, 0, enemy.Home.Z)
			out = (out.Magnitude > 1 and out.Unit or Vector3.xAxis) * (State.get("SafeRadius") + 28)
			enemy.Home = Items.groundAt(out.X, out.Z)
		end
		steer(enemy, enemy.Home)
		return
	end
	if os.clock() > enemy.NextWander then
		enemy.NextWander = os.clock() + rng:NextNumber(4, 9)
		enemy.Humanoid.WalkSpeed = 6
		local angle = rng:NextNumber(0, math.pi * 2)
		local distance = rng:NextNumber(6, 22)
		enemy.Wander = enemy.Home + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
	end
	if enemy.Wander then
		steer(enemy, enemy.Wander)
	end
end

local function nearbyPalisade(position)
	for _, wall in workspace:GetChildren() do
		if wall.Name == "Palisade" and State.flatDistance(wall:GetPivot().Position, position) < 7 then
			return wall
		end
	end
	return nil
end

local function stepRaider(enemy)
	local at = enemy.Root.Position
	-- With the fire out there is nothing left to smother, so they hunt people anywhere
	local target, distance = nearestPlayer(at, Beacon.isLit() and 26 or math.huge, false)
	if target then
		if distance <= enemy.Stats.Range then
			strike(enemy, target)
		end
		steer(enemy, State.rootOf(target).Position)
	elseif Beacon.isLit() and State.flatDistance(at, Vector3.zero) < 13 then
		-- Stop at the edge of the brazier and strike from there
		if State.flatDistance(at, Vector3.zero) > 9.5 then
			steer(enemy, Vector3.zero)
		else
			enemy.Humanoid:MoveTo(at)
		end
		if os.clock() >= enemy.NextAttack then
			enemy.NextAttack = os.clock() + 2
			enemy.Model:SetAttribute("Attack", (enemy.Model:GetAttribute("Attack") or 0) + 1)
			Beacon.damage(Config.Beacon.RaiderDamage)
		end
	else
		steer(enemy, Vector3.zero)
	end
	-- Break walls that are in the way
	local wall = nearbyPalisade(at)
	if wall and os.clock() >= enemy.NextAttack then
		enemy.NextAttack = os.clock() + enemy.Stats.Cooldown
		local health = wall:GetAttribute("Health") - 20
		wall:SetAttribute("Health", health)
		State.fx("chop", wall:GetPivot().Position)
		if health <= 0 then
			State.fx("wallBreak", wall:GetPivot().Position)
			wall:Destroy()
		end
	end
end

-- Guards hold their camp and never march on the keep
local function stepGuard(enemy)
	local at = enemy.Root.Position
	local target, distance = nearestPlayer(at, 42, false)
	if target and State.flatDistance(State.rootOf(target).Position, enemy.Home) < 60 then
		if distance <= enemy.Stats.Range then
			strike(enemy, target)
		end
		steer(enemy, State.rootOf(target).Position)
	elseif State.flatDistance(at, enemy.Home) > 4 then
		steer(enemy, enemy.Home)
	end
end

local function randomEdge(radius)
	local angle = rng:NextNumber(0, math.pi * 2)
	return Items.groundAt(math.cos(angle) * radius, math.sin(angle) * radius)
end

function Enemies.fillWolves()
	local wanted = Config.WolfCount[State.get("BeaconLevel")] or 4
	wanted += Config.WolvesPerFriend * math.max(#Players:GetPlayers() - 1, 0)
	for _ = 1, wanted - Enemies.count("Wolf") do
		-- Keep them away from players when they appear
		for _ = 1, 12 do
			local spot = randomEdge(rng:NextNumber(math.max(85, State.get("SafeRadius") + 22), State.get("WorldRadius") - 12))
			if not nearestPlayer(spot, 60, false) then
				Enemies.spawn("Wolf", spot, 1 + Config.WolfHealthGrowth * State.get("Night"))
				break
			end
		end
	end
end

function Enemies.spawnRaid(amount, toughness)
	local gate = rng:NextInteger(0, 3)
	local sides = amount >= Config.RaidTwoGates and 2 or 1
	for i = 1, amount do
		local side = i % sides -- a big raid comes from two opposite gates
		local row = math.ceil(i / sides)
		local spread = (row - (math.ceil(amount / sides) + 1) / 2) * 7
		local at = CFrame.Angles(0, (gate + side * 2) * math.pi / 2, 0) * Vector3.new(spread, 0, math.max(112, State.get("SafeRadius") + 12))
		Enemies.spawn("Oathbroken", Items.groundAt(at.X, at.Z), toughness)
	end
end

-- The two far camps are held by Oathbroken. Dead guards are replaced after some nights
function Enemies.fillGuards()
	local night = State.get("Night")
	for _, name in { "Fort", "Camp" } do
		local centre = WorldBuilder.Landmarks[name]
		local alive = 0
		for _, enemy in active do
			alive += enemy.Camp == name and 1 or 0
		end
		if alive > 0 then
			campCleared[name] = nil
		elseif not campCleared[name] and night > 0 then
			campCleared[name] = night
		elseif night == 0 or (night >= campCleared[name] + Config.GuardsReturn and not nearestPlayer(centre, 90, false)) then
			campCleared[name] = nil
			local amount = Config.GuardsPerCamp + math.max(#Players:GetPlayers() - 1, 0)
			for i = 1, amount do
				local angle = i / amount * math.pi * 2 + 0.6
				local at = Items.groundAt(centre.X + math.cos(angle) * 9, centre.Z + 6 + math.sin(angle) * 9)
				Enemies.spawn("Oathbroken", at, 1 + Config.WolfHealthGrowth * night).Camp = name
			end
		end
	end
end

-- A trap closes on the first enemy that steps in it
function Enemies.spring(position, trap)
	for model, enemy in active do
		if State.flatDistance(enemy.Root.Position, position) < trap.Reach then
			enemy.HeldUntil = os.clock() + trap.HoldSeconds
			State.fx("hitMetal", position)
			Enemies.damage(model, trap.Damage)
			return true
		end
	end
	return false
end

function Enemies.endRaid()
	for _, enemy in active do
		if enemy.Kind == "Oathbroken" and not enemy.Camp then
			State.fx("raiderDown", enemy.Root.Position)
			remove(enemy)
		end
	end
end

-- The squire ------------------------------------------------------------

local function spawnSquire()
	local spot = workspace.World.Shrine.SquireSpot.Position
	local model, humanoid = Rigs.squire(17)
	local root = model.PrimaryPart
	model:PivotTo(CFrame.new(spot + Vector3.new(0, 3, 0)))
	model.Parent = folder
	root:SetNetworkOwner(nil)
	squire = { Model = model, Root = root, Humanoid = humanoid }

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Free"
	prompt.ObjectText = "Lost squire"
	prompt.HoldDuration = 2.5
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		if State.get("Squire") == "Lost" and State.isAlive(player) then
			State.set("Squire", "Following")
			squire.Leader = player
			prompt:Destroy()
			State.notify("The squire follows " .. player.DisplayName .. ". Bring him home!", "good")
		end
	end)
	prompt.Parent = root

	local shrine = WorldBuilder.Landmarks.Shrine
	for _, offset in { Vector3.new(12, 0, 14), Vector3.new(-12, 0, 14) } do
		Enemies.spawn("Wolf", Items.groundAt(shrine.X + offset.X, shrine.Z + offset.Z))
	end
end

local function stepSquire()
	local status = State.get("Squire")
	if not squire or status == "Lost" then
		return
	end
	local at = squire.Root.Position
	if status == "Following" then
		if Beacon.isLit() and State.flatDistance(at, Vector3.zero) < State.get("SafeRadius") - 8 then
			State.set("Squire", "Safe")
			State.notify("The squire is safe. He will tend the fire and watch for raids", "good")
			return
		end
		local leader = squire.Leader
		if not (leader and leader.Parent and State.isAlive(leader)) then
			-- Only someone close by can take over. A far one would pull him home for free
			leader = nearestPlayer(at, 60, false)
			if squire.Leader and not leader then
				State.notify("The squire has lost his guide. He waits where he is", "danger")
				squire.Humanoid:MoveTo(at)
			elseif leader and leader ~= squire.Leader then
				State.notify("The squire follows " .. leader.DisplayName, "good")
			end
			squire.Leader = leader
		end
		if leader then
			local goal = State.rootOf(leader).Position
			local distance = State.flatDistance(goal, at)
			if distance > 90 or at.Y < -40 then
				local spot = Items.groundAt(goal.X + 5, goal.Z + 5) + Vector3.new(0, 3, 0)
				squire.Model:PivotTo(CFrame.new(spot))
				squire.Humanoid:MoveTo(spot)
			elseif distance > 7 then
				steer(squire, goal)
			end
		end
	else
		steer(squire, Vector3.new(11, 0, 6))
	end
end

function Enemies.hornCall()
	if squire then
		State.fx("horn", squire.Root.Position)
	end
end

function Enemies.reset()
	folder:ClearAllChildren()
	table.clear(active)
	table.clear(campCleared)
	squire = nil
	spawnSquire()
	Enemies.fillWolves()
	Enemies.fillGuards()
end

function Enemies.step()
	refreshSight()
	for model, enemy in active do
		if not enemy.Root.Parent or enemy.Root.Position.Y < -40 then
			active[model] = nil
			model:Destroy()
		elseif os.clock() < (enemy.HeldUntil or 0) then
			enemy.Humanoid:MoveTo(enemy.Root.Position)
		elseif enemy.Kind == "Wolf" then
			stepWolf(enemy)
		elseif enemy.Camp then
			stepGuard(enemy)
		else
			stepRaider(enemy)
		end
	end
	stepSquire()
end

return Enemies
