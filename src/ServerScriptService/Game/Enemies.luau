-- Wolves, Oathbroken raiders and the keepers of the lost children.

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
local campCleared = {} -- landmark name -> night its guards were found dead
local rng = Random.new()

local sightParams = RaycastParams.new()
sightParams.FilterType = Enum.RaycastFilterType.Exclude
sightParams.RespectCanCollide = true

local function refreshSight()
	local ignore = { folder, Items.folder }
	for _, player in Players:GetPlayers() do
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

Enemies.steer = steer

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

local makers = {
	Wolf = Rigs.wolf,
	AlphaWolf = function(speed)
		return Rigs.wolf(speed, "AlphaWolf", 1.4)
	end,
	Bear = Rigs.bear,
	Oathbroken = Rigs.oathbroken,
}

function Enemies.spawn(kind, position, toughness)
	local stats = Config.Enemies[kind]
	local model, humanoid = makers[kind](stats.Speed)
	local root = model.PrimaryPart
	model:SetAttribute("Kind", "Enemy")
	model:PivotTo(CFrame.new(position + Vector3.new(0, 4, 0)))
	local gui, fill = healthBar(model, root)
	model.Parent = folder
	root:SetNetworkOwner(nil)
	model:SetAttribute("Windup", stats.Windup)
	-- Turns it to its target while it fights, also when it steps back
	local hold = Instance.new("Attachment")
	hold.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = hold
	turn.MaxTorque = math.huge
	turn.Responsiveness = 18
	turn.Enabled = false
	turn.Parent = root
	local enemy = {
		Kind = kind,
		Stats = stats,
		Model = model,
		Root = root,
		Humanoid = humanoid,
		Health = stats.Health * (toughness or 1),
		MaxHealth = stats.Health * (toughness or 1),
		Home = position,
		Turn = turn,
		NextAttack = 0,
		BusyUntil = 0,
		BackUntil = 0,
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
		if enemy.Kind == kind and not enemy.Keeper and not enemy.Camp and not enemy.Pack then
			total += 1
		end
	end
	return total
end

local function remove(enemy)
	active[enemy.Model] = nil
	enemy.Model:Destroy()
end

-- Falls over where it stands. The clients show it
local function die(enemy)
	local model = enemy.Model
	active[model] = nil
	model:SetAttribute("Kind", nil) -- nothing left to hit
	model:SetAttribute("Hunting", false)
	enemy.Bar.Enabled = false
	enemy.Root.Anchored = true
	enemy.Root.CanCollide = false
	model:SetAttribute("Dead", true)
	task.delay(1.2, model.Destroy, model)
end

-- Meat and pelts from each animal
local LOOT = { Wolf = { 1, 1 }, AlphaWolf = { 2, 2 }, Bear = { 4, 2 } }

-- force: how hard a shot throws it back
function Enemies.damage(model, amount, attacker, force)
	local enemy = active[model]
	if not enemy then
		return
	end
	enemy.Health -= amount
	enemy.Angry = attacker
	enemy.AngryUntil = os.clock() + 8
	enemy.Bar.Enabled = true
	enemy.Fill.Size = UDim2.fromScale(math.clamp(enemy.Health / enemy.MaxHealth, 0, 1), 1)
	State.fx(enemy.Kind == "Oathbroken" and "hitMetal" or "hit", enemy.Root.Position)
	-- Small knockback. A trap has no attacker
	local root = attacker and State.rootOf(attacker)
	if root then
		local push = enemy.Root.Position - root.Position
		push = Vector3.new(push.X, 0, push.Z)
		if push.Magnitude > 0.1 then
			enemy.Model:SetAttribute("HurtFrom", push.Unit)
			enemy.Root:ApplyImpulse((push.Unit * (force or 26) * (enemy.Kind == "Bear" and 0.45 or 1) + Vector3.new(0, 12, 0)) * enemy.Root.AssemblyMass)
		end
	end
	enemy.Model:SetAttribute("Hurt", (enemy.Model:GetAttribute("Hurt") or 0) + 1)
	if enemy.Health <= 0 then
		local at = enemy.Root.Position
		State.fx(enemy.Kind == "Oathbroken" and "raiderDown" or "wolfDown", at)
		local loot = LOOT[enemy.Kind]
		if loot then
			Items.drop("RawMeat", at, loot[1])
			Items.drop("Pelt", at, loot[2])
		else
			Items.drop("Iron", at, 2)
			Items.drop("Coal", at, 1)
			if enemy.Camp or rng:NextNumber() < 0.5 then
				Items.drop("Sigil", at, 1)
			end
			if rng:NextNumber() < 0.35 then
				Items.drop("Powder", at, 1)
			end
		end
		die(enemy)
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
	local stats = enemy.Stats
	enemy.NextAttack = now + stats.Cooldown
	enemy.BusyUntil = now + stats.Windup + 0.15
	enemy.Model:SetAttribute("Attack", (enemy.Model:GetAttribute("Attack") or 0) + 1)
	-- The blow lands after the wind-up, and only on someone who is still there
	task.delay(stats.Windup, function()
		local root = State.isAlive(target) and State.rootOf(target)
		if active[enemy.Model] ~= enemy or os.clock() < (enemy.HeldUntil or 0) or not root then
			return
		end
		if State.flatDistance(root.Position, enemy.Root.Position) <= stats.Range + 0.8 then
			PlayerSystem.damage(target, stats.Damage, root.Position, enemy.Root.Position)
		end
		if enemy.Kind == "Wolf" or enemy.Kind == "AlphaWolf" then
			enemy.BackUntil = os.clock() + 0.65 -- wolves jump back after a bite
		end
	end)
end

local function look(enemy, direction)
	enemy.Humanoid.AutoRotate = direction == nil
	enemy.Turn.Enabled = direction ~= nil
	if direction then
		enemy.Turn.CFrame = CFrame.lookAt(Vector3.zero, direction)
	end
end

-- Runs up to the target, then stops at arm's length and fights from there.
-- It never walks into them, and it steps back when they come too close
local function fight(enemy, target)
	local stats = enemy.Stats
	local at, goal = enemy.Root.Position, State.rootOf(target).Position
	local away = Vector3.new(at.X - goal.X, 0, at.Z - goal.Z)
	local distance = away.Magnitude
	if distance < 0.1 or distance > stats.Stand + 5 or workspace:Raycast(at, goal - at, sightParams) then
		look(enemy, nil)
		enemy.Humanoid.WalkSpeed = stats.Speed
		steer(enemy, goal)
		return
	end
	away = away.Unit
	look(enemy, -away)
	local now = os.clock()
	if now < enemy.BusyUntil then
		enemy.Humanoid:MoveTo(at)
		return
	end
	local stand = stats.Stand + (now < enemy.BackUntil and 3 or 0)
	if math.abs(distance - stand) > 0.5 then
		enemy.Humanoid.WalkSpeed = distance > stand and stats.Speed or stats.Speed * 0.75
		enemy.Humanoid:MoveTo(goal + away * stand)
	else
		enemy.Humanoid:MoveTo(at)
	end
	if distance <= stats.Range and now >= enemy.BackUntil then
		strike(enemy, target)
	end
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
		fight(enemy, target)
		return
	end
	look(enemy, nil)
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

local function nearbyWall(position)
	for _, wall in workspace.Built:GetChildren() do
		if wall:GetAttribute("Health") and State.flatDistance(wall:GetPivot().Position, position) < 7 then
			return wall
		end
	end
	return nil
end

local function stepRaider(enemy)
	local at = enemy.Root.Position
	-- They cannot smother the Beacon, so they come for the people, even into the light
	local target = nearestPlayer(at, math.huge, false)
	if target then
		fight(enemy, target)
	else
		look(enemy, nil)
		if State.flatDistance(at, Vector3.zero) > 14 then
			steer(enemy, Vector3.zero)
		end
	end
	-- Break walls that are in the way
	local wall = nearbyWall(at)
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

-- Guards and keepers hold their place and never march on the keep
local function stepGuard(enemy)
	local at = enemy.Root.Position
	local target = nearestPlayer(at, 42, false)
	if target and State.flatDistance(State.rootOf(target).Position, enemy.Home) >= 60 then
		target = nil
	end
	if enemy.Keeper then
		enemy.Model:SetAttribute("Hunting", target ~= nil)
	end
	if target then
		fight(enemy, target)
		return
	end
	look(enemy, nil)
	if State.flatDistance(at, enemy.Home) > 4 then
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

-- The keepers of a lost child wait in front of the cave
function Enemies.spawnKeepers(index, info, centre)
	local amount = info.Keepers + Config.KeepersPerFriend * math.max(#Players:GetPlayers() - 1, 0)
	for i = 1, amount do
		local angle = i / amount * math.pi * 2
		local at = Items.groundAt(centre.X + math.cos(angle) * 9, centre.Z + math.sin(angle) * 9)
		local enemy = Enemies.spawn(info.Keeper, at, 1 + Config.WolfHealthGrowth * State.get("Night"))
		enemy.Keeper = index
		Rigs.collar(enemy.Model, info.Keeper, info.Color)
	end
end

-- Something that lives in an old house. It stays close to it
function Enemies.spawnSquatter(kind, position, house)
	Enemies.spawn(kind, position, 1 + Config.WolfHealthGrowth * State.get("Night")).Camp = house
end

-- Wolves that come to a loud noise. They run straight to it
function Enemies.spawnPack(position, noise)
	local enemy = Enemies.spawn("Wolf", position, 1 + Config.WolfHealthGrowth * State.get("Night"))
	enemy.Pack = true
	enemy.Home = noise
	enemy.Humanoid.WalkSpeed = enemy.Stats.Speed
	local target = nearestPlayer(noise, 60, false)
	if target then
		enemy.Angry = target
		enemy.AngryUntil = os.clock() + 25
	end
end

function Enemies.keepersLeft(index)
	local total = 0
	for _, enemy in active do
		total += enemy.Keeper == index and 1 or 0
	end
	return total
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

-- Wounds everyone who touches the spikes. Returns how many
function Enemies.prick(position, spikes)
	local touched = {}
	for model, enemy in active do
		if State.flatDistance(enemy.Root.Position, position) < spikes.Reach then
			table.insert(touched, model)
		end
	end
	for _, model in touched do
		Enemies.damage(model, spikes.Damage)
	end
	return #touched
end

function Enemies.endRaid()
	for _, enemy in active do
		if enemy.Kind == "Oathbroken" and not enemy.Camp then
			State.fx("raiderDown", enemy.Root.Position)
			remove(enemy)
		end
	end
end

function Enemies.reset()
	folder:ClearAllChildren()
	table.clear(active)
	table.clear(campCleared)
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
		elseif enemy.Camp or enemy.Keeper then
			stepGuard(enemy)
		elseif enemy.Kind == "Wolf" then
			stepWolf(enemy)
		else
			stepRaider(enemy)
		end
	end
end

return Enemies
