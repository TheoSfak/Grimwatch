-- Wolves, goblins, orcs, Oathbroken raiders and the keepers of the lost children.

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Land = require(ReplicatedStorage:WaitForChild("Land"))
local State = require(script.Parent.State)
local Records = require(script.Parent.Records)
local Profile = require(script.Parent.Profile)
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
local thievesAt = nil -- when goblins come for the stockpile

local sightParams = RaycastParams.new()
sightParams.FilterType = Enum.RaycastFilterType.Exclude
sightParams.RespectCanCollide = true

local function refreshSight()
	local ignore = { folder, Items.folder, workspace:FindFirstChild("Guests") }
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

local function healthBar(model, root, height)
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthBar"
	gui.Size = UDim2.fromScale(3.4, 0.4)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height or 3.6, 0)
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
	RedAlpha = function(speed)
		return Rigs.wolf(speed, "RedAlpha", 2, Color3.fromRGB(255, 70, 52))
	end,
	Bear = Rigs.bear,
	Boar = Rigs.boar,
	Spider = Rigs.spider,
	Rook = Rigs.rook,
	Gargoyle = Rigs.gargoyle,
	Goblin = Rigs.goblin,
	Orc = Rigs.orc,
	Oathbroken = Rigs.oathbroken,
	Wraith = Rigs.wraith,
	Sentinel = Rigs.sentinel,
	Swarmer = Rigs.swarmer,
	Bellwarden = Rigs.bellwarden,
}

-- toughness: for raiders. On top of it, everything gets stronger as the nights pass
-- body: a model that is ready, instead of a new one
function Enemies.spawn(kind, position, toughness, body)
	local stats = Config.Enemies[kind]
	local tier = State.tier()
	local health = stats.Health * (toughness or 1) * (1 + Config.Harder.Health * tier) * State.rules.Strong
	local model, humanoid = body, body and body:FindFirstChildOfClass("Humanoid")
	if body then
		humanoid.WalkSpeed = stats.Speed
	else
		model, humanoid = makers[kind](stats.Speed)
	end
	local root = model.PrimaryPart
	model:SetAttribute("Kind", "Enemy")
	local lift = stats.Aloft and stats.Aloft.High or 3
	if stats.Aloft then
		humanoid.HipHeight = lift
	end
	model:PivotTo(CFrame.new(position + Vector3.new(0, lift + 1, 0)))
	local gui, fill = healthBar(model, root, stats.Bar)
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
	turn.Responsiveness = stats.Turn or 18
	turn.Enabled = false
	turn.Parent = root
	local enemy = {
		Kind = kind,
		Stats = stats,
		Model = model,
		Root = root,
		Humanoid = humanoid,
		Tier = tier,
		Health = health,
		MaxHealth = health,
		Damage = stats.Damage * (1 + Config.Harder.Damage * tier) * State.rules.Strong,
		Speed = stats.Speed,
		Home = position,
		Turn = turn,
		NextAttack = 0,
		BusyUntil = 0,
		BackUntil = 0,
		NextWander = 0,
		Bar = gui,
		Fill = fill,
		High = stats.Aloft ~= nil, -- in the air, where no blade and no trap reaches it
	}
	active[model] = enemy
	return enemy
end

function Enemies.count(kind)
	local total = 0
	for _, enemy in active do
		if enemy.Kind == kind and not enemy.Keeper and not enemy.Camp and not enemy.Pack and not enemy.Raid and not enemy.Thief then
			total += 1
		end
	end
	return total
end

-- The ones that are already out there get stronger too
function Enemies.harden()
	local tier = State.tier()
	for _, enemy in active do
		local more = (1 + Config.Harder.Health * tier) / (1 + Config.Harder.Health * enemy.Tier)
		enemy.Tier = tier
		enemy.Health *= more
		enemy.MaxHealth *= more
		enemy.Damage = enemy.Stats.Damage * (1 + Config.Harder.Damage * tier) * State.rules.Strong * (enemy.Fury or 1)
	end
end

function Enemies.near(position, reach)
	for _, enemy in active do
		if State.flatDistance(enemy.Root.Position, position) < reach then
			return true
		end
	end
	return false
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
	model:SetAttribute("Burning", nil)
	enemy.Bar.Enabled = false
	enemy.Root.Anchored = true
	enemy.Root.CanCollide = false
	model:SetAttribute("Dead", true)
	task.delay(1.2, model.Destroy, model)
end

-- Meat and pelts from each animal
local LOOT = { Wolf = { 1, 1 }, AlphaWolf = { 2, 2 }, Bear = { 4, 2 }, Boar = { 3, 1 }, Rook = { 1, 0 }, RedAlpha = { 5, 5 } }
local POCKETS = { "Coal", "Iron", "Berries", "Copper", "Coal", "Powder" } -- what goblins carry around

local function dropLoot(enemy, at)
	for id, amount in enemy.Spoils or {} do
		Items.drop(id, at, amount)
	end
	if enemy.Kind == "Echo" then
		return
	end
	local animal = LOOT[enemy.Kind]
	if animal then
		Items.drop("RawMeat", at, animal[1])
		Items.drop("Pelt", at, animal[2])
		if enemy.Kind == "RedAlpha" then
			Items.drop("Sigil", at, 3)
			Items.drop("GoldBar", at, 1)
		elseif enemy.Kind == "Rook" then
			Items.drop("AshQuill", at, 2)
		end
	elseif enemy.Kind == "Gargoyle" then
		Items.drop("StoneShard", at, 2)
		Items.drop("Gold", at, 1)
	elseif enemy.Kind == "Goblin" then
		if rng:NextNumber() < 0.08 then
			Items.drop("Gold", at, 1)
		elseif rng:NextNumber() < 0.6 then
			Items.drop(POCKETS[rng:NextInteger(1, #POCKETS)], at, 1)
		end
	elseif enemy.Kind == "Spider" then
		Items.drop("Silk", at, rng:NextInteger(2, 3))
	elseif enemy.Kind == "Wraith" then
		Items.drop("Coal", at, rng:NextInteger(1, 2))
		if rng:NextNumber() < 0.25 then
			Items.drop("Powder", at, 1)
		end
	elseif enemy.Kind == "Sentinel" then
		Items.drop("Iron", at, 1)
		if rng:NextNumber() < 0.15 then
			Items.drop("Sigil", at, 1)
		end
	elseif enemy.Kind == "Swarmer" then
		if rng:NextNumber() < 0.25 then
			Items.drop("Gold", at, 1)
		else
			Items.drop("Pelt", at, 1)
		end
	elseif enemy.Kind == "Bellwarden" then
		return -- his chest holds it all (Catacombs.luau)
	elseif enemy.Kind == "Orc" then
		Items.drop("Iron", at, 2)
		Items.drop("Copper", at, 2)
		Items.drop("Pelt", at, 1)
		if rng:NextNumber() < 0.4 then
			Items.drop("Powder", at, 1)
		end
		if rng:NextNumber() < 0.3 then
			Items.drop("Sigil", at, 1)
		end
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
end

-- What a thief took from the stockpile falls out of its hands
local function dropStolen(enemy)
	local loot = enemy.Loot
	if loot then
		enemy.Loot = nil
		enemy.Model:SetAttribute("Loot", nil)
		Rigs.empty(enemy.Model)
		Items.drop(loot.Id, enemy.Root.Position, loot.Amount)
		State.notify("The goblin dropped the " .. Config.Items[loot.Id].Name, "good")
	end
end

local function scare(enemy, seconds)
	enemy.ScaredUntil = os.clock() + seconds
	enemy.Model:SetAttribute("Scared", true)
end

-- Goblins are brave together. When too few are left, they run
local function loseCourage(fallen)
	local mates = {}
	for _, enemy in active do
		if enemy ~= fallen and enemy.Kind == "Goblin" and not enemy.Thief and State.flatDistance(enemy.Root.Position, fallen.Root.Position) < Config.Goblins.Courage then
			table.insert(mates, enemy)
		end
	end
	if #mates <= 2 then
		for _, mate in mates do
			scare(mate, Config.Goblins.ScaredSeconds)
		end
	end
end

local HURT = { Gargoyle = "mine", Oathbroken = "hitMetal", Sentinel = "hitMetal", Bellwarden = "hitMetal" }
local DOWN = { Rook = "rookDown", Gargoyle = "stoneDown", Boar = "boarDown", Spider = "spiderDown", Oathbroken = "raiderDown", Goblin = "goblinDown", Orc = "orcDown", Sentinel = "raiderDown", Wraith = "wraithDown", Echo = "wraithDown", Swarmer = "goblinDown", Bellwarden = "orcDown" }
local WEIGHT = { Rook = 0.6, Gargoyle = 0.12, Bear = 0.45, Boar = 0.5, RedAlpha = 0.12, Orc = 0.2, Goblin = 1.35, Sentinel = 0.25, Swarmer = 1.4, Bellwarden = 0 } -- how far a blow throws them

local function fly(enemy, height, seconds)
	enemy.Goal = height
	TweenService:Create(enemy.Humanoid, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { HipHeight = height }):Play()
	task.delay(seconds / 2, function()
		if enemy.Goal == height then
			enemy.High = height > 5
		end
	end)
end

-- A rook on the ground gets its breath back. That is when an axe reaches it
local function sitDown(enemy, after)
	local info = enemy.Stats.Aloft
	enemy.Dive = { SitTill = os.clock() + info.Sit + (after or 0) }
	enemy.Model:SetAttribute("Diving", false)
	enemy.Model:SetAttribute("Grounded", true)
	enemy.Humanoid.WalkSpeed = enemy.Speed
	enemy.Humanoid:MoveTo(enemy.Root.Position)
	fly(enemy, info.Low, 0.35)
end

-- Something that is not on the list was struck: the King, on his night (King.luau)
function Enemies.onOther() end

-- force: how hard a shot throws it back
function Enemies.damage(model, amount, attacker, force)
	local enemy = active[model]
	if not enemy then
		Enemies.onOther(model, amount, attacker)
		return
	end
	if attacker and LOOT[enemy.Kind] then
		amount *= State.mods.Beast
	end
	if attacker and State.brave() then
		amount *= Config.Banner.Damage
	end
	if enemy.Stats.Guard and force and attacker then
		-- The slab stops shots, but not from behind
		local shooter = State.rootOf(attacker)
		local way = shooter and (shooter.Position - enemy.Root.Position) * Vector3.new(1, 0, 1)
		if way and way.Magnitude > 0.1 and way.Unit:Dot(enemy.Root.CFrame.LookVector) > 0.25 then
			amount *= enemy.Stats.Guard
			if not attacker:GetAttribute("KnowsSlab") then
				attacker:SetAttribute("KnowsSlab", true)
				State.notify("Its slab stops shots from the front. Get behind it or strike it", "info", attacker)
			end
		end
	end
	if attacker and enemy.Stats.Wings and model:GetAttribute("Guarding") then
		local foe = State.rootOf(attacker)
		local way = foe and (foe.Position - enemy.Root.Position) * Vector3.new(1, 0, 1)
		if way and way.Magnitude > 0.1 and way.Unit:Dot(enemy.Root.CFrame.LookVector) > 0.25 then
			amount *= enemy.Stats.Wings
			State.fx("stoneChip", enemy.Root.Position + way.Unit * 2.4)
			if not attacker:GetAttribute("KnowsWings") then
				attacker:SetAttribute("KnowsWings", true)
				State.notify("Its wings stop blows from the front. Strike from behind, or right after it slams the ground", "info", attacker)
			end
		end
	end
	if attacker and not force and attacker:GetAttribute("Own_Charm") and (enemy.Weak or os.clock() < (enemy.HeldUntil or 0)) then
		amount *= Config.Charm.Damage
	end
	amount *= enemy.Weak or 1
	enemy.Health -= amount
	if enemy.Boss or enemy.Named then
		enemy.Model:SetAttribute("Life", math.max(enemy.Health / enemy.MaxHealth, 0))
	end
	if attacker then
		enemy.Angry = attacker
		enemy.AngryUntil = os.clock() + 8
	end
	enemy.Bar.Enabled = not enemy.Boss and not enemy.Named -- he has a bar of his own at the top of the screen
	enemy.Fill.Size = UDim2.fromScale(math.clamp(enemy.Health / enemy.MaxHealth, 0, 1), 1)
	State.fx(HURT[enemy.Kind] or "hit", enemy.Root.Position)
	-- Small knockback. A trap has no attacker
	local root = attacker and State.rootOf(attacker)
	if root then
		local push = enemy.Root.Position - root.Position
		push = Vector3.new(push.X, 0, push.Z)
		if push.Magnitude > 0.1 then
			enemy.Model:SetAttribute("HurtFrom", push.Unit)
			if WEIGHT[enemy.Kind] ~= 0 then
				enemy.Root:ApplyImpulse((push.Unit * (force or 26) * (WEIGHT[enemy.Kind] or 1) + Vector3.new(0, 12, 0)) * enemy.Root.AssemblyMass)
			end
		end
	end
	enemy.Model:SetAttribute("Hurt", (enemy.Model:GetAttribute("Hurt") or 0) + 1)
	if attacker then
		enemy.LastFoe = attacker
	end
	if enemy.Health <= 0 then
		local at = enemy.Root.Position
		if enemy.LastFoe and enemy.LastFoe.Parent then
			Records.kill(enemy.LastFoe) -- also when a trap or a tower finished it
			if string.find(enemy.Kind, "Wolf") or enemy.Kind == "RedAlpha" then
				Profile.count(enemy.LastFoe, "Wolves")
			end
			if enemy.LastFoe:GetAttribute("Own_Charm") then
				enemy.LastFoe:SetAttribute("Stamina", math.min((enemy.LastFoe:GetAttribute("Stamina") or 0) + Config.Charm.Stamina, 100))
			end
			if enemy.Warms then
				enemy.LastFoe:SetAttribute("Cold", math.max((enemy.LastFoe:GetAttribute("Cold") or 0) - enemy.Warms, 0))
			end
		end
		State.fx(DOWN[enemy.Kind] or "wolfDown", at)
		dropStolen(enemy)
		dropLoot(enemy, at)
		if enemy.Kind == "Goblin" then
			loseCourage(enemy)
		end
		die(enemy)
	elseif enemy.High and force and not (enemy.Dive and enemy.Dive.SitTill) and amount >= enemy.MaxHealth * enemy.Stats.Aloft.Fell then
		State.fx("rookFall", enemy.Root.Position)
		sitDown(enemy)
	elseif enemy.Stats.Blink and force and attacker and os.clock() >= (enemy.NextBlink or 0) then
		-- It dissolves, and a moment later it stands behind whoever shot
		enemy.NextBlink = os.clock() + enemy.Stats.Blink
		enemy.HeldUntil = os.clock() + 0.55
		State.fx("wraithBlink", enemy.Root.Position)
		task.delay(0.35, function()
			local shooter = active[enemy.Model] == enemy and State.isAlive(attacker) and State.rootOf(attacker)
			if shooter then
				local to = shooter.CFrame * CFrame.new(0, 0, 6)
				-- Not through a wall
				local blocked = workspace:Raycast(shooter.Position, to.Position - shooter.Position, sightParams)
				if not blocked then
					enemy.Model:PivotTo(CFrame.lookAt(to.Position, shooter.Position * Vector3.new(1, 0, 1) + Vector3.new(0, to.Position.Y, 0)))
					State.fx("wraithBlink", to.Position)
				end
			end
		end)
	elseif enemy.Stats.Rage and not enemy.Raging and enemy.Health < enemy.MaxHealth * enemy.Stats.Rage then
		-- It stops, beats its chest and comes on faster
		enemy.Raging = true
		enemy.Speed = enemy.Stats.Speed * enemy.Stats.RageSpeed
		enemy.HeldUntil = math.max(enemy.HeldUntil or 0, os.clock() + 1.1)
		enemy.Model:SetAttribute("Rage", true)
		State.fx("orcRage", enemy.Root.Position)
	end
end

local function nearestPlayer(position, reach, avoidLight)
	local best, bestDistance = nil, reach
	for _, player in State.alivePlayers() do
		local at = State.rootOf(player).Position
		local distance = State.flatDistance(at, position)
		if distance < bestDistance and not (avoidLight and Beacon.isSafe(at)) and not State.isHidden(at) then
			best, bestDistance = player, distance
		end
	end
	return best, bestDistance
end

-- A straw man nearby fools them
local function decoyNear(position, avoidLight)
	local best, bestDistance = nil, Config.StrawMan.Reach
	for _, piece in workspace.Built:GetChildren() do
		if piece:GetAttribute("Piece") == "StrawMan" then
			local at = piece:GetPivot().Position
			local distance = State.flatDistance(at, position)
			if distance < bestDistance and not (avoidLight and Beacon.isSafe(at)) then
				best, bestDistance = piece, distance
			end
		end
	end
	return best
end

-- A target is a player or a straw man
local function spotOf(target)
	if target:IsA("Player") then
		local root = State.isAlive(target) and State.rootOf(target)
		return root and root.Position
	end
	return target.Parent and target:GetPivot().Position + Vector3.new(0, 3, 0)
end

function Enemies.hitWall(wall, damage)
	local at = wall:GetPivot().Position
	if wall:GetAttribute("Health") <= 0 then
		return
	end
	local health = wall:GetAttribute("Health") - damage
	wall:SetAttribute("Health", health)
	State.fx("chop", at + Vector3.new(0, 3, 0))
	if health <= 0 then
		State.fx("wallBreak", at)
		if wall:GetAttribute("Piece") ~= "Home" then -- the house only loses its door (Home.luau)
			wall:Destroy()
		end
	end
end

-- What the card at the end of a run says
local function causeOf(enemy)
	return enemy.Cause or Config.Endings[enemy.Kind] and enemy.Kind or "Catacombs"
end

-- An orc's blow hits everyone in front of it
local function sweep(enemy)
	local stats, root = enemy.Stats, enemy.Root
	State.fx("slam", root.CFrame * Vector3.new(0, -root.Size.Y / 2 - 1.5, -stats.Stand))
	for _, player in State.alivePlayers() do
		local way = (State.rootOf(player).Position - root.Position) * Vector3.new(1, 0, 1)
		if way.Magnitude <= stats.Range + 1.2 and (way.Magnitude < 2 or way.Unit:Dot(root.CFrame.LookVector) > 0.25) then
			PlayerSystem.damage(player, enemy.Damage, State.rootOf(player).Position, root.Position, stats.Push, causeOf(enemy))
		end
	end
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
		if active[enemy.Model] ~= enemy or os.clock() < (enemy.HeldUntil or 0) then
			return
		end
		if stats.Sweep then
			sweep(enemy)
		end
		local spot = spotOf(target)
		if spot and State.flatDistance(spot, enemy.Root.Position) <= stats.Range + 0.8 then
			if target:IsA("Model") then
				Enemies.hitWall(target, stats.Wall or enemy.Damage)
			elseif not stats.Sweep then
				PlayerSystem.damage(target, enemy.Damage, spot, enemy.Root.Position, nil, causeOf(enemy))
				if stats.Douse and target:GetAttribute("LanternOn") then
					target:SetAttribute("LanternOn", false)
					PlayerSystem.updateHeld(target)
					State.notify("The swarmer put out your lantern!", "danger", target)
				end
				if stats.Venom then
					PlayerSystem.poison(target)
				end
			end
		end
		if stats.Hop then
			enemy.BackUntil = os.clock() + stats.Hop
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

-- Charges ----------------------------------------------------------------------------------
-- A boar scrapes the ground, then runs in a straight line. Whoever steps aside makes it miss, and a tree or
-- a wall stuns it

local function startRush(enemy, target)
	local info = enemy.Stats.Charge
	local now = os.clock()
	enemy.NextRush = now + info.Rest
	enemy.Rush = { Target = target, GoAt = now + info.Scrape, Hit = {} }
	enemy.Model:SetAttribute("ScrapeFor", info.Scrape)
	enemy.Model:SetAttribute("Scrape", (enemy.Model:GetAttribute("Scrape") or 0) + 1)
	State.fx("boarScrape", enemy.Root.Position)
end

local function endRush(enemy, dizzy)
	enemy.Rush = nil
	look(enemy, nil)
	enemy.Model:SetAttribute("Charging", false)
	enemy.Humanoid.WalkSpeed = enemy.Speed
	enemy.Humanoid:MoveTo(enemy.Root.Position)
	if dizzy then
		local info = enemy.Stats.Charge
		enemy.HeldUntil = os.clock() + info.Dizzy
		enemy.Model:SetAttribute("Dizzy", true)
		State.fx("boarCrash", enemy.Root.Position)
		task.delay(info.Dizzy, function()
			enemy.Model:SetAttribute("Dizzy", false)
		end)
	end
end

local function stepRush(enemy)
	local rush, info, at = enemy.Rush, enemy.Stats.Charge, enemy.Root.Position
	local now = os.clock()
	if now < rush.GoAt then
		enemy.Humanoid:MoveTo(at)
		local spot = spotOf(rush.Target)
		if spot and (now < rush.GoAt - 0.25 or not rush.Way) then -- after that it no longer turns
			local way = (spot - at) * Vector3.new(1, 0, 1)
			if way.Magnitude > 1 then
				rush.Way = way.Unit
				look(enemy, rush.Way)
			end
		end
		return
	elseif not rush.Way then
		endRush(enemy)
		return
	end
	if not rush.EndsAt then
		rush.EndsAt, rush.From = now + info.Seconds, at
		enemy.Model:SetAttribute("Charging", true)
		State.fx("boarCharge", at)
	end
	-- Everyone it ran over since the last step
	local passed = at - rush.From
	rush.From = at
	for _, player in State.alivePlayers() do
		local spot = State.rootOf(player).Position
		local back = math.clamp((at - spot):Dot(rush.Way), 0, passed.Magnitude)
		if not rush.Hit[player] and math.abs(spot.Y - at.Y) < 5 and State.flatDistance(spot, at - rush.Way * back) < info.Reach then
			rush.Hit[player] = true
			PlayerSystem.damage(player, enemy.Damage * info.Damage / enemy.Stats.Damage, spot, spot - rush.Way * 4, info.Push, causeOf(enemy))
		end
	end
	local hit = workspace:Spherecast(at + Vector3.new(0, 0.8, 0), 1, rush.Way * 5, sightParams)
	if hit and math.abs(hit.Normal.Y) < 0.6 then
		local wall = hit.Instance:FindFirstAncestorWhichIsA("Model")
		if wall and wall.Parent == workspace.Built and wall:GetAttribute("Health") then
			Enemies.hitWall(wall, enemy.Stats.Wall)
		end
		endRush(enemy, true)
	elseif now > rush.EndsAt or not enemy.Raid and Beacon.isSafe(at) then
		endRush(enemy)
	else
		enemy.Humanoid.WalkSpeed = info.Speed
		enemy.Humanoid:MoveTo(at + rush.Way * 24)
	end
end

-- A spider rears up and spits web to where its target stands at that moment
local function spit(enemy, target)
	local info = enemy.Stats.Spit
	local now = os.clock()
	enemy.NextSpit = now + info.Rest
	enemy.BusyUntil = now + info.Windup + 0.3
	enemy.Model:SetAttribute("Spit", (enemy.Model:GetAttribute("Spit") or 0) + 1)
	State.fx("spiderSpit", enemy.Root.Position)
	task.delay(info.Windup, function()
		local spot = spotOf(target)
		if active[enemy.Model] ~= enemy or os.clock() < math.max(enemy.HeldUntil or 0, enemy.ScaredUntil or 0) or not spot then
			return
		end
		local from = enemy.Root.CFrame * Vector3.new(0, 1, -2.6)
		local to = Items.floorAt(spot)
		State.fx("webSpit", from, to)
		task.delay((to - from).Magnitude / info.Speed, function()
			for _, player in State.alivePlayers() do
				local at = State.rootOf(player).Position
				if State.flatDistance(at, to) < info.Reach and math.abs(at.Y - to.Y) < 7 then
					PlayerSystem.web(player)
				end
			end
		end)
	end)
end

-- Rooks -------------------------------------------------------------------------------------
-- They hang in the air, drop burning coal and then dive

local fires = {} -- burning ground: { At, Till, Damage }
local nextBurn = 0
local warnedAt = setmetatable({}, { __mode = "k" }) -- player -> when they were told

local function dropEmber(enemy, target)
	local info = enemy.Stats.Aloft
	local now = os.clock()
	enemy.NextDrop = now + info.Rest
	enemy.Drops = (enemy.Drops or 0) + 1
	enemy.BusyUntil = now + info.Windup + 0.2
	enemy.Model:SetAttribute("Ember", (enemy.Model:GetAttribute("Ember") or 0) + 1)
	State.fx("rookCaw", enemy.Root.Position)
	task.delay(info.Windup, function()
		local spot = spotOf(target)
		if active[enemy.Model] ~= enemy or enemy.Dive or os.clock() < math.max(enemy.HeldUntil or 0, enemy.ScaredUntil or 0) or not spot then
			return
		end
		local to = Items.floorAt(spot)
		State.fx("emberDrop", enemy.Root.Position - Vector3.new(0, 1.6, 0), to)
		task.delay(info.Fall, function()
			State.fx("emberFire", to)
			if #fires == 0 then
				nextBurn = 0
			end
			table.insert(fires, { At = to, Till = os.clock() + Config.Embers.Seconds, Damage = Config.Embers.Damage * enemy.Damage / enemy.Stats.Damage })
		end)
	end)
end

local function burnGround()
	local now = os.clock()
	for i = #fires, 1, -1 do
		if now >= fires[i].Till then
			table.remove(fires, i)
		end
	end
	if #fires == 0 or now < nextBurn then
		return
	end
	nextBurn = now + 0.5
	for _, player in State.alivePlayers() do
		local at = State.rootOf(player).Position
		for _, fire in fires do
			if State.flatDistance(at, fire.At) < Config.Embers.Radius and math.abs(at.Y - fire.At.Y) < 6 then
				if not player:GetAttribute("God") then
					State.fx("burnt", at)
					if now > (warnedAt[player] or 0) then
						warnedAt[player] = now + 5
						State.notify("The ground burns! Step out of the fire", "danger", player)
					end
				end
				PlayerSystem.damage(player, fire.Damage * 0.5, nil, nil, nil, "Rook")
				break
			end
		end
	end
end

local function startDive(enemy, target)
	enemy.Dive = { Target = target, GoAt = os.clock() + 0.55 }
	enemy.Model:SetAttribute("Diving", true)
	State.fx("rookCry", enemy.Root.Position)
end

local function stepDive(enemy)
	local dive, info, at = enemy.Dive, enemy.Stats.Aloft, enemy.Root.Position
	local now = os.clock()
	if dive.SitTill then
		enemy.Humanoid:MoveTo(at)
		if now >= dive.SitTill then
			enemy.Dive = nil
			enemy.Drops = 0
			enemy.NextDrop = now + 2
			enemy.Model:SetAttribute("Grounded", false)
			fly(enemy, info.High, 0.9)
		end
		return
	end
	if now < dive.GoAt then
		dive.Spot = spotOf(dive.Target) or dive.Spot
		enemy.Humanoid:MoveTo(at)
		Enemies.face(enemy, dive.Spot or at)
		return
	elseif not dive.Spot then
		sitDown(enemy)
		return
	end
	if not dive.EndsAt then
		dive.EndsAt = now + 1.8
		enemy.Humanoid.WalkSpeed = info.Dive
		fly(enemy, info.Low, 0.5)
	end
	local way = (dive.Spot - at) * Vector3.new(1, 0, 1)
	if way.Magnitude > enemy.Stats.Stand + 0.6 and now < dive.EndsAt then
		enemy.Humanoid:MoveTo(dive.Spot - way.Unit * enemy.Stats.Stand)
		return
	end
	-- It pecks at whoever still stands there
	enemy.Model:SetAttribute("Attack", (enemy.Model:GetAttribute("Attack") or 0) + 1)
	sitDown(enemy, enemy.Stats.Windup)
	task.delay(enemy.Stats.Windup, function()
		if active[enemy.Model] ~= enemy or os.clock() < (enemy.HeldUntil or 0) then
			return
		end
		local from = enemy.Root.Position
		for _, player in State.alivePlayers() do
			local spot = State.rootOf(player).Position
			if State.flatDistance(spot, from) < enemy.Stats.Range and math.abs(spot.Y - from.Y) < 6 then
				PlayerSystem.damage(player, enemy.Damage, spot, from, 30, causeOf(enemy))
			end
		end
	end)
end

local function hover(enemy, target)
	local stats, at, goal = enemy.Stats, enemy.Root.Position, spotOf(target)
	local info = stats.Aloft
	local away = (at - goal) * Vector3.new(1, 0, 1)
	local distance = away.Magnitude
	local now = os.clock()
	enemy.NextDrop = enemy.NextDrop or now + 1.2
	if distance > 0.1 and distance < info.To then
		look(enemy, -away.Unit)
	else
		look(enemy, nil)
	end
	if now < enemy.BusyUntil then
		enemy.Humanoid:MoveTo(at)
		return
	end
	if distance < info.To and now >= enemy.NextDrop and not workspace:Raycast(at, goal - at, sightParams) then
		if (enemy.Drops or 0) >= info.Drops and target:IsA("Player") then
			startDive(enemy, target)
		else
			dropEmber(enemy, target)
		end
		return
	end
	enemy.Humanoid.WalkSpeed = enemy.Speed
	if distance > stats.Stand + 14 or distance < 0.1 then
		steer(enemy, goal)
	else -- round and round
		enemy.Circle = enemy.Circle or (rng:NextNumber() < 0.5 and 1 or -1)
		enemy.Humanoid:MoveTo(goal + CFrame.Angles(0, enemy.Circle * 0.6, 0) * away.Unit * (stats.Stand + 8))
	end
end

-- Gargoyles -----------------------------------------------------------------------------------
-- Their wings stop blows from the front. When they slam the ground the wings are down for a moment

local function endSlam(enemy)
	enemy.Slam = nil
	enemy.Weak = nil
	enemy.Model:SetAttribute("Open", false)
end

local function startSlam(enemy)
	local info, at = enemy.Stats.Slam, enemy.Root.Position
	local now = os.clock()
	local slam = { Till = now + info.Windup + info.Open }
	enemy.Slam = slam
	enemy.NextSlam = slam.Till + info.Rest
	enemy.Model:SetAttribute("Guarding", false)
	enemy.Model:SetAttribute("SlamFor", info.Windup)
	enemy.Model:SetAttribute("Slam", (enemy.Model:GetAttribute("Slam") or 0) + 1)
	enemy.Humanoid:MoveTo(at)
	State.fx("stoneWarn", Items.floorAt(at))
	task.delay(info.Windup, function()
		if active[enemy.Model] ~= enemy or enemy.Slam ~= slam then
			return -- it fell, or something holds it
		end
		at = enemy.Root.Position
		slam.Down = true -- from now on a stun does not end it
		State.fx("stoneSlam", Items.floorAt(at))
		enemy.Weak = info.Weak
		enemy.Model:SetAttribute("Open", true)
		for _, player in State.alivePlayers() do
			local spot = State.rootOf(player).Position
			local jumps = spot.Y - Items.floorAt(spot).Y > info.Over
			if not jumps and State.flatDistance(spot, at) < info.Radius and math.abs(spot.Y - at.Y) < 7 then
				PlayerSystem.damage(player, enemy.Damage * info.Damage / enemy.Stats.Damage, spot, at, info.Push, causeOf(enemy))
			end
		end
	end)
end

-- Runs up to the target, then stops at arm's length and fights from there.
-- It never walks into them, and it steps back when they come too close
local function fight(enemy, target)
	local stats = enemy.Stats
	if stats.Aloft then
		hover(enemy, target)
		return
	end
	local at, goal = enemy.Root.Position, spotOf(target)
	local away = Vector3.new(at.X - goal.X, 0, at.Z - goal.Z)
	local distance = away.Magnitude
	local far = distance > stats.Stand + 5
	local now = os.clock()
	if far and now < enemy.BusyUntil then
		look(enemy, -away.Unit)
		enemy.Humanoid:MoveTo(at)
		return
	end
	local blocked = distance < 0.1 or workspace:Raycast(at, goal - at, sightParams) ~= nil
	local trick = not blocked and now >= enemy.BusyUntil and target:IsA("Player") and (not enemy.CrawlUntil and stats.Charge or stats.Spit)
	if trick and distance > trick.From and distance < trick.To and now >= (enemy.NextRush or 0) and now >= (enemy.NextSpit or 0) then
		if stats.Charge then
			startRush(enemy, target)
		else
			spit(enemy, target)
		end
		return
	end
	if stats.Slam and not blocked and distance < stats.Slam.From and target:IsA("Player") then
		enemy.NextSlam = enemy.NextSlam or now + 2.2
		if now >= enemy.BusyUntil and now >= enemy.NextSlam then
			startSlam(enemy)
			return
		end
	end
	if far or blocked then
		look(enemy, nil)
		enemy.Humanoid.WalkSpeed = enemy.Speed
		steer(enemy, goal)
		return
	end
	away = away.Unit
	look(enemy, -away)
	if now < enemy.BusyUntil then
		enemy.Humanoid:MoveTo(at)
		return
	end
	local stand = stats.Stand + (now < enemy.BackUntil and 3 or 0)
	if math.abs(distance - stand) > 0.5 then
		enemy.Humanoid.WalkSpeed = distance > stand and enemy.Speed or enemy.Speed * 0.75
		enemy.Humanoid:MoveTo(goal + away * stand)
	else
		enemy.Humanoid:MoveTo(at)
	end
	if distance <= stats.Range and now >= enemy.BackUntil then
		strike(enemy, target)
	end
end

-- Away from whoever is closest
local function runAway(enemy)
	local at = enemy.Root.Position
	local player = nearestPlayer(at, 60, false)
	local away = player and at - State.rootOf(player).Position or enemy.Home - at
	away = Vector3.new(away.X, 0, away.Z)
	look(enemy, nil)
	enemy.Humanoid.WalkSpeed = enemy.Stats.Flee or enemy.Speed
	if away.Magnitude > 1 then
		enemy.Humanoid:MoveTo(at + away.Unit * 16)
	end
end

local function isScared(enemy)
	if not enemy.ScaredUntil then
		return false
	elseif os.clock() < enemy.ScaredUntil then
		return true
	end
	enemy.ScaredUntil = nil
	enemy.Model:SetAttribute("Scared", nil)
	return false
end

-- Wolves, goblins and orcs in the wild
local function stepBeast(enemy)
	if isScared(enemy) then
		runAway(enemy)
		return
	end
	local at = enemy.Root.Position
	local night = State.isNight()
	local target = decoyNear(at, true)
	if not target and enemy.Angry and os.clock() < enemy.AngryUntil and State.isAlive(enemy.Angry) then
		target = enemy.Angry
		local spot = State.rootOf(target).Position
		if Beacon.isSafe(spot) or State.isHidden(spot) then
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
	-- Fire scares them away
	if Beacon.isSafe(at) then
		enemy.Humanoid.WalkSpeed = enemy.Speed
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
		enemy.Humanoid.WalkSpeed = 5
		local angle = rng:NextNumber(0, math.pi * 2)
		local distance = rng:NextNumber(6, 22)
		enemy.Wander = enemy.Home + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
	end
	if enemy.Wander then
		steer(enemy, enemy.Wander)
	end
end

-- Everything with health gets in the way of raiders. The house is wide, so they reach it from further away
local function nearbyWall(position)
	for _, wall in workspace.Built:GetChildren() do
		local health = wall:GetAttribute("Health")
		if health and health > 0 then
			local reach = wall:GetAttribute("Piece") == "Home" and 12.5 or 7
			if State.flatDistance(wall:GetPivot().Position, position) < reach then
				return wall
			end
		end
	end
	return nil
end

-- The house, while people hide in it and its door still holds
function Enemies.refuge()
	local house = workspace.Built:FindFirstChild("Home")
	if house and house:GetAttribute("Health") > 0 then
		for _, player in State.alivePlayers() do
			if State.isInside(State.rootOf(player).Position) then
				return house
			end
		end
	end
	return nil
end

local function stepRaider(enemy)
	if enemy.Fled and isScared(enemy) then
		runAway(enemy)
		return
	end
	local at = enemy.Root.Position
	-- They cannot smother the Beacon, so they come for the people, even into the light
	local target = decoyNear(at, false) or nearestPlayer(at, math.huge, false)
	if target then
		fight(enemy, target)
	else
		look(enemy, nil)
		local house = Enemies.refuge()
		local goal = house and house:GetPivot().Position or Vector3.zero
		enemy.Humanoid.WalkSpeed = enemy.Speed
		if State.flatDistance(at, goal) > (house and 9.5 or 14) then
			steer(enemy, goal)
		end
	end
	-- Break walls that are in the way
	local wall = nearbyWall(at)
	if wall and os.clock() >= enemy.NextAttack then
		local stats = enemy.Stats
		enemy.NextAttack = os.clock() + stats.Cooldown
		enemy.Model:SetAttribute("Attack", (enemy.Model:GetAttribute("Attack") or 0) + 1)
		task.delay(stats.Windup, function()
			if active[enemy.Model] == enemy and wall.Parent and os.clock() >= (enemy.HeldUntil or 0) then
				Enemies.hitWall(wall, stats.Wall or 20)
			end
		end)
	end
end

-- Sneaks to the stockpile, takes what it can carry and runs for the dark
local function stepThief(enemy)
	local at = enemy.Root.Position
	look(enemy, nil)
	if enemy.Loot and State.isHidden(at) then
		dropStolen(enemy) -- it sees nothing in the smoke
		enemy.LeaveAt = 0
	end
	if enemy.Loot or os.clock() > enemy.LeaveAt then
		local edge = math.min(State.get("WorldRadius"), State.get("SafeRadius") + 220)
		if State.flatDistance(at, Vector3.zero) > edge - 8 then
			if enemy.Loot then
				State.notify("A goblin got away with " .. enemy.Loot.Amount .. " " .. Config.Items[enemy.Loot.Id].Name, "danger")
			end
			remove(enemy)
			return
		end
		local out = Vector3.new(at.X, 0, at.Z)
		out = (out.Magnitude > 1 and out.Unit or Vector3.xAxis) * (edge + 4)
		enemy.Humanoid.WalkSpeed = enemy.Stats.Flee
		steer(enemy, Items.groundAt(out.X, out.Z))
		return
	end
	local goal = workspace.World.Stockpile.StockCore.Position
	if State.flatDistance(at, goal) > 7 then
		enemy.Humanoid.WalkSpeed = enemy.Speed
		steer(enemy, goal)
		return
	end
	local found = {}
	for _, id in Config.StockItems do
		if State.get("Stock_" .. id) > 0 then
			table.insert(found, id)
		end
	end
	if #found == 0 then
		enemy.LeaveAt = 0
		return
	end
	-- Gold before anything else
	local id = State.get("Stock_GoldBar") > 0 and "GoldBar" or State.get("Stock_Gold") > 0 and "Gold" or found[rng:NextInteger(1, #found)]
	local amount = math.min(id:find("Bar") and 1 or Config.Thieves.Take, State.get("Stock_" .. id))
	State.set("Stock_" .. id, State.get("Stock_" .. id) - amount)
	enemy.Loot = { Id = id, Amount = amount }
	enemy.Model:SetAttribute("Loot", id)
	Rigs.carry(enemy.Model, id)
	State.fx("goblinLaugh", at)
	State.notify("A goblin took " .. amount .. " " .. Config.Items[id].Name .. " from the stockpile. Catch it!", "danger")
end

-- Guards and keepers hold their place and never march on the keep
local function stepGuard(enemy)
	local at = enemy.Root.Position
	if isScared(enemy) then
		runAway(enemy)
		return
	end
	local target = nearestPlayer(at, 42, false)
	if target and State.flatDistance(State.rootOf(target).Position, enemy.Home) >= 60 then
		target = nil
	end
	if enemy.Keeper or enemy.Kind ~= "Oathbroken" then -- also the beasts that live in the old houses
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

-- The catacombs. Down there everybody can be found, however dark it is
function Enemies.nearestBelow(position, reach)
	local best, bestDistance = nil, reach or math.huge
	for _, player in State.alivePlayers() do
		local at = State.rootOf(player).Position
		local distance = State.flatDistance(at, position)
		if State.isBelow(at) and distance < bestDistance then
			best, bestDistance = player, distance
		end
	end
	return best
end

local function stepCrypt(enemy)
	local at = enemy.Root.Position
	local target = Enemies.nearestBelow(at, enemy.Awake and 90 or 34)
	enemy.Awake = enemy.Awake or target ~= nil or enemy.Angry ~= nil
	enemy.Model:SetAttribute("Hunting", target ~= nil)
	if target then
		fight(enemy, target)
	else
		look(enemy, nil)
		enemy.Humanoid:MoveTo(at)
	end
end

function Enemies.stands(model)
	return active[model] ~= nil
end

-- Gone, without a fall and without loot
function Enemies.vanish(model)
	if active[model] then
		remove(active[model])
	end
end

function Enemies.face(enemy, spot)
	local way = (spot - enemy.Root.Position) * Vector3.new(1, 0, 1)
	look(enemy, way.Magnitude > 0.1 and way.Unit or nil)
end

-- The Bell-Bronze Buckler rings, and whoever struck it is stunned
function PlayerSystem.onBlock(from, seconds)
	for model, enemy in active do
		if not enemy.Boss and (enemy.Root.Position - from).Magnitude < 1.5 then
			Enemies.stun(model, seconds)
		end
	end
end

local function randomEdge(radius)
	local angle = rng:NextNumber(0, math.pi * 2)
	return Items.groundAt(math.cos(angle) * radius, math.sin(angle) * radius)
end

local function fillWolves()
	local wanted = Config.WolfCount[State.get("BeaconLevel")] or 4
	wanted += Config.WolvesPerFriend * math.max(#State.playing() - 1, 0)
	for _ = 1, wanted - Enemies.count("Wolf") do
		-- Keep them away from players when they appear
		for _ = 1, 12 do
			local spot = randomEdge(rng:NextNumber(math.max(85, State.get("SafeRadius") + 22), State.get("WorldRadius") - 12))
			if not nearestPlayer(spot, 60, false) then
				Enemies.spawn("Wolf", spot)
				break
			end
		end
	end
end

-- A place in the wild with nobody around, or nil. Most of a kind keep to their own region
local function wildSpot(inner, kind)
	local outer = State.get("WorldRadius") - 14
	inner = math.max(inner, State.get("SafeRadius") + 26)
	if inner >= outer then
		return nil
	end
	local haunt = rng:NextNumber() < Config.HauntShare and Config.Haunts[kind] or nil
	for try = 1, 30 do
		local spot = randomEdge(math.sqrt(rng:NextNumber(inner ^ 2, outer ^ 2)))
		if (not haunt or try > 18 or Land.regionAt(spot.X, spot.Z) == haunt) and not nearestPlayer(spot, 65, false) then
			return spot
		end
	end
	return nil
end

function Enemies.fillWilds()
	fillWolves()
	local night, level = State.get("Night"), State.get("BeaconLevel")
	local goblins, orcs = Config.Goblins, Config.Orcs
	if night >= goblins.From then
		-- A new pack only comes when an old one is gone
		for _ = 1, goblins.Packs[level] - math.ceil(Enemies.count("Goblin") / goblins.Pack) do
			local spot = wildSpot(90, "Goblin")
			for i = 1, spot and goblins.Pack or 0 do
				local at = Items.groundAt(spot.X + math.cos(i * 2.1) * 4, spot.Z + math.sin(i * 2.1) * 4)
				Enemies.spawn("Goblin", at).Home = spot
			end
		end
	end
	for kind, wild in { Orc = orcs, Bear = Config.Bears, Boar = Config.Boars, Spider = Config.Spiders, Rook = Config.Rooks, Gargoyle = Config.Gargoyles } do
		if night >= wild.From then
			for _ = 1, wild.Count[level] - Enemies.count(kind) do
				local spot = wildSpot(wild.Inner, kind)
				if spot then
					Enemies.spawn(kind, spot)
				end
			end
		end
	end
end

-- After dark, on some nights
function Enemies.sendThieves()
	local thieves = Config.Thieves
	local stock = 0
	for _, id in Config.StockItems do
		stock += State.get("Stock_" .. id)
	end
	if State.get("HomeLevel") >= 4 and State.get("HomeStands") then
		return -- the stockpile is locked up in the vault of the manor
	end
	if State.get("Night") < thieves.From or stock < thieves.Stock or rng:NextNumber() > thieves.Chance then
		return
	end
	thievesAt = os.clock() + rng:NextNumber(10, 28)
end

function Enemies.spawnThieves()
	local thieves = Config.Thieves
	local amount = math.min(thieves.Amount + #State.alivePlayers() // 2, thieves.Most)
	local angle = rng:NextNumber(0, math.pi * 2)
	local radius = math.min(State.get("SafeRadius") + 34, State.get("WorldRadius") - 16)
	for i = 1, amount do
		local at = angle + i * 5 / radius
		local thief = Enemies.spawn("Goblin", Items.groundAt(math.cos(at) * radius, math.sin(at) * radius))
		thief.Thief = true
		thief.LeaveAt = os.clock() + thieves.GiveUp
	end
	State.notify("Goblins sneak towards the stockpile!", "danger")
	State.fx("goblinLaugh", Vector3.new(math.cos(angle) * radius, 4, math.sin(angle) * radius))
end

-- number: 1 for the first raid. Later ones bring goblins, war boars, spiders and orcs. fury: how much harder they strike
function Enemies.spawnRaid(amount, toughness, number, fury)
	if amount > Config.RaidMost then
		toughness *= amount / Config.RaidMost
		amount = Config.RaidMost
	end
	local orcs = math.min(number // Config.RaidOrcs + (number >= 2 and 1 or 0), amount // 3)
	amount -= orcs -- an orc takes the place of two
	local gate = State.get("RaidGate") -- the weather rooster points there
	State.set("RaidGate", rng:NextInteger(0, 3))
	local sides = amount >= Config.RaidTwoGates and 2 or 1
	for i = 1, amount do
		local kind = "Oathbroken"
		if i <= orcs then
			kind = "Orc"
		elseif number >= Config.RaidBoars.From and i % Config.RaidBoars.Every == 3 then
			kind = "Boar"
		elseif number >= Config.RaidSpiders.From and i % Config.RaidSpiders.Every == Config.RaidSpiders.Every - 1 then
			kind = "Spider"
		elseif number >= 2 and i % Config.RaidGoblins == 0 then
			kind = "Goblin"
		end
		local side = i % sides -- a big raid comes from two opposite gates
		local row = math.ceil(i / sides)
		local spread = (row - (math.ceil(amount / sides) + 1) / 2) * 7
		local at = CFrame.Angles(0, (gate + side * 2) * math.pi / 2, 0) * Vector3.new(spread, 0, math.max(112, State.get("SafeRadius") + 12))
		local raider = Enemies.spawn(kind, Items.groundAt(at.X, at.Z), toughness)
		raider.Raid = true
		raider.Damage *= fury or 1
		raider.Fury = fury
	end
end

-- Special nights: it goes for the people like a raider, also into the light. named: with a bar at the top
-- of the screen. Returns nil when there are enough of them
function Enemies.spawnHunter(kind, position, toughness, named, body)
	local count = 0
	for _, enemy in active do
		count += enemy.Raid and 1 or 0
	end
	if count >= Config.Special.Most and not named then
		return nil
	end
	local enemy = Enemies.spawn(kind, position, toughness, body)
	enemy.Raid = true
	if named then
		enemy.Named = true
		enemy.Bar.Enabled = false
		enemy.Model:SetAttribute("Life", 1)
		enemy.Model:SetAttribute("Boss", true)
	end
	return enemy
end

-- The whole pack gets faster
function Enemies.hurry(share)
	for _, enemy in active do
		if enemy.Raid and not enemy.Named then
			enemy.Speed = enemy.Stats.Speed * share
		end
	end
end

-- Their leader has fallen, so they run
function Enemies.rout()
	for _, enemy in active do
		if enemy.Raid then
			enemy.Fled = true
			scare(enemy, 60)
		end
	end
end

-- The far camps are held by Oathbroken. Dead guards are replaced after some nights
function Enemies.fillGuards()
	local night = State.get("Night")
	for name, mark in Land.Landmarks do
		if not mark.Guards then
			continue
		end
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
			local amount = Config.GuardsPerCamp + math.max(#State.playing() - 1, 0)
			for i = 1, amount do
				local angle = i / amount * math.pi * 2 + 0.6
				local at = Items.groundAt(centre.X + math.cos(angle) * 9, centre.Z + 6 + math.sin(angle) * 9)
				Enemies.spawn("Oathbroken", at).Camp = name
			end
		end
	end
end

-- The keepers of a lost child wait in front of the cave
function Enemies.spawnKeepers(index, info, centre)
	local amount = info.Keepers + Config.KeepersPerFriend * math.max(#State.playing() - 1, 0)
	for i = 1, amount do
		local angle = i / amount * math.pi * 2
		local at = Items.groundAt(centre.X + math.cos(angle) * 9, centre.Z + math.sin(angle) * 9)
		local enemy = Enemies.spawn(info.Keeper, at)
		enemy.Keeper = index
		Rigs.collar(enemy.Model, info.Keeper, info.Color)
	end
end

-- Something that lives in an old house. It stays close to it
function Enemies.spawnSquatter(kind, position, house)
	Enemies.spawn(kind, position).Camp = house
end

-- How many live at this place
function Enemies.campers(name)
	local total = 0
	for _, enemy in active do
		total += enemy.Camp == name and 1 or 0
	end
	return total
end

-- Wolves that come to a loud noise. They run straight to it
function Enemies.spawnPack(position, noise)
	local enemy = Enemies.spawn("Wolf", position)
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

-- The nearest one that means harm right now: raiders, thieves and whatever hunts someone
function Enemies.threat(position, reach)
	local best, bestDistance = nil, reach
	for model, enemy in active do
		if enemy.Raid or enemy.Thief or model:GetAttribute("Hunting") then
			local distance = State.flatDistance(enemy.Root.Position, position)
			if distance < bestDistance then
				best, bestDistance = model, distance
			end
		end
	end
	return best
end

-- For the wolf of a Wolf-Friend: the nearest that hunts, or that its friend has struck
function Enemies.prey(position, reach, owner)
	local best, bestDistance = nil, reach
	for model, enemy in active do
		local fights = enemy.Raid or enemy.Thief or model:GetAttribute("Hunting") or (enemy.Angry == owner and os.clock() < (enemy.AngryUntil or 0))
		if fights and not enemy.High and math.abs(enemy.Root.Position.Y - position.Y) < 14 then
			local distance = State.flatDistance(enemy.Root.Position, position)
			if distance < bestDistance then
				best, bestDistance = model, distance
			end
		end
	end
	return best
end

-- The same, but several of them, the nearest first
function Enemies.threats(position, reach, most)
	local list = {}
	for model, enemy in active do
		if enemy.Raid or enemy.Thief or model:GetAttribute("Hunting") then
			local distance = State.flatDistance(enemy.Root.Position, position)
			if distance < reach then
				table.insert(list, { Model = model, Distance = distance })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.Distance < b.Distance
	end)
	local models = {}
	for i = 1, math.min(#list, most) do
		models[i] = list[i].Model
	end
	return models
end

function Enemies.stun(model, seconds)
	local enemy = active[model]
	if enemy then
		enemy.HeldUntil = math.max(enemy.HeldUntil or 0, os.clock() + seconds)
	end
end

-- Goblins cannot resist music. They let go of what they carry and hop on the spot
function Enemies.dance(position, reach)
	for model, enemy in active do
		if enemy.Kind == "Goblin" and State.flatDistance(enemy.Root.Position, position) < reach then
			dropStolen(enemy)
			enemy.HeldUntil = os.clock() + 0.6
			enemy.LeaveAt = enemy.LeaveAt and os.clock() + 5
			model:SetAttribute("DanceUntil", workspace:GetServerTimeNow() + 0.6)
		end
	end
end

-- Everyone on a line, the nearest first, not more than `most`. Returns them and how far the last one is
function Enemies.onLine(from, way, reach, most)
	local list = {}
	for model, enemy in active do
		local body = enemy.Root
		local offset = body.Position - from
		local along = offset:Dot(way)
		local width = math.max(body.Size.X, body.Size.Y, 2.4) * 0.5 + 1.4
		if along > 0 and along < reach and (offset - way * along).Magnitude < width then
			table.insert(list, { Model = model, Along = along })
		end
	end
	table.sort(list, function(a, b)
		return a.Along < b.Along
	end)
	for i = #list, most + 1, -1 do
		list[i] = nil
	end
	return list
end

-- Fire on the ground: beasts and goblins run from it, raiders do not
function Enemies.scareNear(position, reach, seconds)
	for _, enemy in active do
		if not enemy.Raid and not enemy.Thief or enemy.Kind == "Goblin" and not enemy.Loot then
			if State.flatDistance(enemy.Root.Position, position) < reach then
				scare(enemy, seconds)
			end
		end
	end
end

-- A trap closes on the first enemy that steps in it
function Enemies.spring(position, trap)
	for model, enemy in active do
		if not enemy.High and State.flatDistance(enemy.Root.Position, position) < trap.Reach then
			enemy.HeldUntil = os.clock() + trap.HoldSeconds
			State.fx("hitMetal", position)
			Enemies.damage(model, trap.Damage)
			return true
		end
	end
	return false
end

-- Whatever stands in a web can only crawl. Returns how many
function Enemies.snag(position, web)
	local held = 0
	for _, enemy in active do
		if not enemy.Boss and not enemy.Named and not enemy.High and enemy.Kind ~= "Spider" and State.flatDistance(enemy.Root.Position, position) < web.Reach then
			held += 1
			enemy.CrawlUntil, enemy.CrawlShare = os.clock() + 0.5, web.Share
			if enemy.Rush then
				endRush(enemy)
			end
			if not enemy.Model:GetAttribute("Caught") then
				enemy.Model:SetAttribute("Caught", true)
				State.fx("webHit", enemy.Root.Position)
			end
		end
	end
	return held
end

-- After its step, because that sets how fast it walks
local function crawl(enemy)
	if os.clock() < enemy.CrawlUntil then
		enemy.Humanoid.WalkSpeed = math.min(enemy.Humanoid.WalkSpeed, enemy.Stats.Speed * enemy.CrawlShare)
	else
		enemy.CrawlUntil = nil
		enemy.Humanoid.WalkSpeed = enemy.Speed
		enemy.Model:SetAttribute("Caught", false)
	end
end

-- Wounds everyone who touches the spikes. Returns how many
function Enemies.prick(position, spikes)
	local touched = {}
	for model, enemy in active do
		if not enemy.High and State.flatDistance(enemy.Root.Position, position) < spikes.Reach then
			table.insert(touched, model)
		end
	end
	for _, model in touched do
		Enemies.damage(model, spikes.Damage)
	end
	return #touched
end

-- A powder keg goes off
function Enemies.blast(position, keg)
	local caught = {}
	for model, enemy in active do
		if State.flatDistance(enemy.Root.Position, position) < keg.Radius then
			table.insert(caught, { Model = model, Enemy = enemy })
		end
	end
	for _, item in caught do
		local root = item.Enemy.Root
		local push = (root.Position - position) * Vector3.new(1, 0, 1)
		push = push.Magnitude > 0.1 and push.Unit or Vector3.xAxis
		item.Model:SetAttribute("HurtFrom", push)
		root:ApplyImpulse((push * keg.Push * (WEIGHT[item.Enemy.Kind] or 1) + Vector3.new(0, 26, 0)) * root.AssemblyMass)
		Enemies.damage(item.Model, keg.Damage)
	end
	return #caught
end

function Enemies.endRaid()
	for _, enemy in active do
		if enemy.Raid then
			State.fx("raiderDown", enemy.Root.Position)
			remove(enemy)
		end
	end
end

function Enemies.total()
	local count = 0
	for _ in active do
		count += 1
	end
	return count
end

-- Everything that hunts falls, without loot. Returns how many
function Enemies.clear()
	local count = 0
	for _, enemy in active do
		die(enemy)
		count += 1
	end
	return count
end

function Enemies.reset()
	folder:ClearAllChildren()
	table.clear(active)
	table.clear(campCleared)
	thievesAt = nil
	State.set("RaidGate", rng:NextInteger(0, 3))
	Enemies.fillWilds()
	Enemies.fillGuards()
end

-- Far from everybody a beast stands still. Those on the way to a noise go on
local function awake(enemy, people)
	local at = enemy.Root.Position
	for _, spot in people do
		if State.flatDistance(spot, at) < Config.Asleep then
			enemy.Dozing = nil
			return true
		end
	end
	if not enemy.Dozing then
		enemy.Dozing = true
		enemy.Humanoid:MoveTo(at)
		enemy.Model:SetAttribute("Hunting", false)
	end
	return false
end

-- Fire bolts
function Enemies.burn(model, attacker)
	local enemy = active[model]
	if enemy then
		local now = os.clock()
		enemy.NextFlame = enemy.BurnUntil and enemy.NextFlame or now + 0.5
		enemy.BurnUntil = now + Config.FireBolt.Seconds
		enemy.LastFoe = attacker or enemy.LastFoe
		model:SetAttribute("Burning", true)
	end
end

local function stepFlames(enemy)
	local now = os.clock()
	if now >= enemy.BurnUntil then
		enemy.BurnUntil = nil
		enemy.Model:SetAttribute("Burning", false)
	elseif now >= enemy.NextFlame then
		enemy.NextFlame = now + 0.5
		Enemies.damage(enemy.Model, Config.FireBolt.Burn * 0.5)
	end
end

function Enemies.step()
	refreshSight()
	burnGround()
	local people = {}
	for _, player in Players:GetPlayers() do
		local root = State.rootOf(player)
		if root then
			table.insert(people, root.Position)
		end
	end
	if thievesAt and os.clock() >= thievesAt then
		thievesAt = nil
		if State.isNight() then
			Enemies.spawnThieves()
		end
	end
	for model, enemy in active do
		if enemy.BurnUntil and enemy.Root.Parent then
			stepFlames(enemy)
			if not active[model] then
				continue
			end
		end
		local held = os.clock() < (enemy.HeldUntil or 0)
		if enemy.Slam and (held and not enemy.Slam.Down or os.clock() >= enemy.Slam.Till) then
			endSlam(enemy)
		end
		if enemy.Stats.Wings then
			model:SetAttribute("Guarding", model:GetAttribute("Hunting") == true and not enemy.Slam and not held)
		end
		if not enemy.Root.Parent or enemy.Root.Position.Y < -40 then
			active[model] = nil
			model:Destroy()
		elseif held then
			if enemy.Rush then
				endRush(enemy)
			elseif enemy.Dive and not enemy.Dive.SitTill then
				sitDown(enemy)
			end
			enemy.Humanoid:MoveTo(enemy.Root.Position)
		elseif enemy.Boss then
			continue -- Catacombs.luau moves him
		elseif enemy.Rush then
			if isScared(enemy) then
				endRush(enemy)
			else
				stepRush(enemy)
			end
		elseif enemy.Dive then
			stepDive(enemy)
		elseif enemy.Slam then
			enemy.Humanoid:MoveTo(enemy.Root.Position)
		elseif enemy.Crypt then
			stepCrypt(enemy)
		elseif not enemy.Raid and not enemy.Thief and not awake(enemy, people) then
			if enemy.CrawlUntil then
				crawl(enemy)
			end
			continue
		elseif enemy.Camp or enemy.Keeper then
			stepGuard(enemy)
		elseif enemy.Thief then
			stepThief(enemy)
		elseif enemy.Raid then
			stepRaider(enemy)
		else
			stepBeast(enemy)
		end
		if enemy.CrawlUntil and active[model] then
			crawl(enemy)
		end
	end
end

return Enemies
