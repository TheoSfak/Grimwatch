-- The Hollow King. He cannot be killed. Walls do not stop him, only light does.
-- On his own night (Config.Special) he walks into the light, and can be hurt while he is stunned.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Beacon = require(script.Parent.Beacon)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Rigs = require(script.Parent.Rigs)
local Enemies = require(script.Parent.Enemies)

local King = {}

local stats = Config.Enemies.King
local FLOAT = 4.2 -- root height above the ground
local rng = Random.new()

local king = nil
local spawnAt = nil
local watching = false
local enraged = false
local restUntil = 0 -- beaten on his night, he does not walk before this one
local duel, callGuard = nil, nil -- the settings of his own night, and what calls his guard
local health, fullHealth = 0, 0
local guardCalled, beaten = false, false

local function setHunted(target)
	for _, player in Players:GetPlayers() do
		local hunted = player == target
		if (player:GetAttribute("Hunted") or false) ~= hunted then
			player:SetAttribute("Hunted", hunted)
		end
	end
end

-- Who has just stopped him with light or a shot (FalseDawn.luau)
function King.onStagger() end

-- at: where, or somewhere beyond the light
local function create(at)
	local model, root = Rigs.king()
	local angle = rng:NextNumber(0, math.pi * 2)
	local radius = State.get("SafeRadius") + 45
	local ground = at or Items.groundAt(math.cos(angle) * radius, math.sin(angle) * radius)
	local facing = duel and duel.At and duel.At * Vector3.new(0, FLOAT, -10) or Vector3.new(0, FLOAT, 0)
	model:PivotTo(CFrame.lookAt(ground + Vector3.new(0, FLOAT, 0), facing))

	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local position = Instance.new("AlignPosition")
	position.Mode = Enum.PositionAlignmentMode.OneAttachment
	position.Attachment0 = attachment
	position.MaxForce = math.huge
	position.Responsiveness = 25
	position.MaxVelocity = stats.Speed
	position.Position = root.Position
	position.Parent = root
	local orientation = Instance.new("AlignOrientation")
	orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orientation.Attachment0 = attachment
	orientation.RigidityEnabled = false
	orientation.MaxTorque = math.huge
	orientation.Responsiveness = 12
	orientation.CFrame = root.CFrame.Rotation
	orientation.Parent = root

	model:SetAttribute("Windup", stats.Windup)
	if duel then -- among the enemies every weapon finds him
		model:SetAttribute("Kind", "Enemy")
		model:SetAttribute("Boss", true)
		model:SetAttribute("Life", 1)
		model:SetAttribute("BossName", "The Hollow King")
		model:SetAttribute("BossLine", "Raise your lantern at him")
	end
	model.Parent = duel and Enemies.folder or workspace
	root:SetNetworkOwner(nil)
	king = {
		Model = model,
		Root = root,
		Position = position,
		Orientation = orientation,
		NextAttack = 0,
		StaggerUntil = 0,
		RetreatUntil = 0,
		ImmuneUntil = 0,
		Orbit = angle,
	}
	State.fx("kingArrive", root.Position)
	if duel or at then
		return
	end
	State.notify(watching and "Something is watching from beyond the light..." or "The Hollow King walks", "danger")
end

function King.nightBegins(watchOnly, bellRung)
	if King.inHall() then
		return
	end
	duel = nil
	if State.get("Night") < restUntil then
		return
	end
	watching = watchOnly
	enraged = bellRung
	spawnAt = os.clock() + 8
end

-- Beaten on his own night, he stays away for a while
function King.rests()
	return State.get("Night") < restUntil
end

-- He stands there at once. harm: his blow, grace: seconds before the first one
function King.appear(position, harm, grace)
	if King.inHall() then
		return
	end
	King.leave()
	duel, watching, enraged = nil, false, false
	create(position)
	king.Harm = harm
	king.NextAttack = os.clock() + grace
	king.ImmuneUntil = os.clock() + grace / 2
end

-- His own night, or his hall (Hall.luau). Settings for the hall: At = where he stands, Floor = its height,
-- Holds(position) = is somebody in it, Late = how much faster below a third, Harm, Cause, Beaten(where)
function King.duel(settings, guards, people)
	if King.inHall() and not settings.Floor then
		return
	end
	King.leave(true)
	local friends = math.max((people or #State.playing()) - 1, 0)
	duel, callGuard = settings, guards
	watching, enraged, guardCalled, beaten = false, false, false, false
	fullHealth = (settings.Health[1] + settings.Health[2] * friends) * (1 + Config.Harder.Health * State.tier()) * State.rules.Strong
	health = fullHealth
	spawnAt = os.clock() + (settings.Floor and 2 or 4)
end

function King.inHall()
	return duel ~= nil and duel.Floor ~= nil and not beaten
end

-- For Hall.luau: where he stands (nil before he is there), his health from 0 to 1, whether he kneels
function King.where()
	return king and king.Root.Position
end

function King.life()
	return health / math.max(fullHealth, 1)
end

function King.isWeak()
	return king ~= nil and os.clock() < king.StaggerUntil
end

-- He stands still and does not strike
function King.hold(seconds)
	if not king then
		return
	end
	king.HoldUntil = os.clock() + seconds
	king.NextAttack = math.max(king.NextAttack, king.HoldUntil + 0.4)
	king.Model:SetAttribute("Attack", (king.Model:GetAttribute("Attack") or 0) + 1)
end

function King.isBeaten()
	return beaten
end

function King.newRun()
	King.leave(true)
	duel, restUntil, beaten = nil, 0, false
end

function King.isHere()
	return king ~= nil or spawnAt ~= nil
end

-- At dawn. all: also out of his hall, where no dawn sends him away
function King.leave(all)
	if King.inHall() then
		if not all then
			return
		end
		duel = nil
	end
	spawnAt = nil
	setHunted(nil)
	if king then
		State.fx("kingLeave", king.Root.Position)
		king.Model:Destroy()
		king = nil
	end
end

local function glide(goal, speed, lookTarget)
	local root = king.Root
	local flat = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z)
	-- Aim a short way ahead so he follows the shape of the ground
	local ahead = root.Position + (flat.Magnitude > 6 and flat.Unit * 6 or flat)
	local ground = duel and duel.Floor and Vector3.new(ahead.X, duel.Floor, ahead.Z) or Items.groundAt(ahead.X, ahead.Z)
	king.Position.MaxVelocity = speed
	king.Position.Position = ground + Vector3.new(0, FLOAT, 0)
	local look = (lookTarget or goal) - root.Position
	look = Vector3.new(look.X, 0, look.Z)
	if look.Magnitude > 0.5 then
		king.Orientation.CFrame = CFrame.lookAt(Vector3.zero, look)
	end
end

-- Light stops him: when the straight way crosses the Beacon's light, he walks around it
local function aroundLight(goal)
	local at = king.Root.Position
	local edge = State.get("SafeRadius") + 3
	local from, to = Vector3.new(at.X, 0, at.Z), Vector3.new(goal.X, 0, goal.Z)
	local way = to - from
	if way.Magnitude < 0.1 then
		return goal
	end
	local along = math.clamp(-from:Dot(way) / way:Dot(way), 0, 1)
	if (from + way * along).Magnitude >= edge - 2 then
		return goal
	end
	local angle = math.atan2(at.Z, at.X)
	local turn = (math.atan2(goal.Z, goal.X) - angle + math.pi) % (2 * math.pi) - math.pi
	angle += math.clamp(turn, -0.25, 0.25)
	return Vector3.new(math.cos(angle) * edge, 0, math.sin(angle) * edge)
end

local function lanternHits()
	local now = os.clock()
	if now < king.ImmuneUntil then
		return nil
	end
	for _, player in State.alivePlayers() do
		if player:GetAttribute("LanternOn") then
			local root = State.rootOf(player)
			local offset = king.Root.Position - root.Position
			offset = Vector3.new(offset.X, 0, offset.Z)
			local look = root.CFrame.LookVector
			look = Vector3.new(look.X, 0, look.Z)
			local reach = stats.StaggerRange * (player:GetAttribute("Own_Dawnglass") and Config.Dawnglass.Reach or 1)
			if offset.Magnitude < reach and offset.Magnitude > 0.1 and look.Magnitude > 0.1 then
				if look.Unit:Dot(offset.Unit) > 0.72 then
					return player
				end
			end
		end
	end
	return nil
end

local function stagger(from)
	local now = os.clock()
	if duel then -- he kneels where he is
		king.StaggerUntil = now + duel.Weak
		king.RetreatUntil = 0
		king.ImmuneUntil = king.StaggerUntil + duel.Immune
		king.Model:SetAttribute("Weak", true)
		king.Model:SetAttribute("BossLine", "He kneels. Strike now!")
		setHunted(nil)
		State.fx("stagger", king.Root.Position)
		return
	end
	king.StaggerUntil = now + stats.StaggerSeconds * State.mods.Stagger
	king.RetreatUntil = king.StaggerUntil + 4
	king.ImmuneUntil = king.RetreatUntil + 3
	king.FleeFrom = Vector3.new(from.X, 0, from.Z)
	setHunted(nil)
	State.fx("stagger", king.Root.Position)
end

-- The big guns stop him too, for a moment. Nothing kills him
-- damage: from a weapon that does not find him by itself
function King.shot(from, way, range, damage, attacker)
	if not king or os.clock() < king.ImmuneUntil and not (duel and damage) then
		return
	end
	local offset = king.Root.Position - from
	local along = offset:Dot(way)
	if along > 0 and along < range and (offset - way * along).Magnitude < 4.5 then
		if duel and damage then
			King.hurt(damage, attacker)
		end
		if not king or os.clock() < king.ImmuneUntil then
			return
		end
		stagger(from)
		State.notify("The shot staggers him!", "good")
		King.onStagger(attacker)
	end
end

-- A powder keg next to him does the same
function King.blast(at, radius)
	if king and os.clock() >= king.ImmuneUntil and State.flatDistance(king.Root.Position, at) < radius then
		stagger(at)
		State.notify("The blast staggers him!", "good")
	end
end

-- A blade, a shot or a bolt has hit him. Standing, he hardly feels it
function King.hurt(amount, attacker)
	if not king or not duel or beaten then
		return
	end
	if attacker and State.brave() then
		amount *= Config.Banner.Damage
	end
	local weak = os.clock() < king.StaggerUntil
	health -= amount * (weak and 1 or duel.Chip)
	king.Model:SetAttribute("Life", math.max(health / fullHealth, 0))
	State.fx("hitMetal", king.Root.Position)
	if not weak and attacker and not attacker:GetAttribute("KnowsKing") then
		attacker:SetAttribute("KnowsKing", true)
		State.notify("His armour holds. Raise your lantern at him first", "info", attacker)
	end
	if health <= 0 then
		beaten = true
		if duel.Beaten then
			local settings = duel
			King.leave(true)
			settings.Beaten()
			return
		end
		restUntil = State.get("Night") + 1 + duel.Rest
		local at = king.Root.Position
		State.fx("crownBreak", at)
		local people = #State.playing()
		for id, count in { Sigil = 3 + people, GoldBar = 2, Medkit = math.ceil(people / 2) } do
			Items.drop(id, at + Vector3.new(math.random(-3, 3), 0, math.random(-3, 3)), count)
		end
		King.leave()
	elseif health <= fullHealth / 2 and not guardCalled then
		guardCalled = true
		State.notify("The King calls his guard!", "danger")
		callGuard(duel.Half)
	end
end

Enemies.onOther = function(model, amount, attacker)
	if king and king.Model == model then
		King.hurt(amount, attacker)
	end
end

-- On his night he walks up to whoever is nearest, light or not
local function stepDuel()
	local now = os.clock()
	local at = king.Root.Position
	if now < king.StaggerUntil then
		glide(at, 1)
		return
	end
	if king.Model:GetAttribute("Weak") then
		king.Model:SetAttribute("Weak", nil)
		king.Model:SetAttribute("BossLine", "Raise your lantern at him")
	end
	if now < (king.HoldUntil or 0) then
		glide(at, 1)
		return
	end
	local holder = lanternHits()
	if holder then
		stagger(at)
		holder:SetAttribute("Lantern", math.max(holder:GetAttribute("Lantern") - Config.Player.LanternStaggerCost, 0))
		State.notify("He kneels. Strike now!", "good")
		return
	end
	local target, best = nil, math.huge
	for _, player in State.alivePlayers() do
		local spot = State.rootOf(player).Position
		local distance = State.flatDistance(spot, at)
		local there
		if duel.Holds then
			there = duel.Holds(spot)
		else
			there = not State.isHidden(spot)
		end
		if distance < best and there then
			target, best = player, distance
		end
	end
	setHunted(target)
	if not target and duel.Floor then
		glide(at, 1)
		return
	end
	local house = not target and Enemies.refuge()
	local goal = target and State.rootOf(target).Position or house and house:GetPivot().Position
	if not goal then
		king.Orbit += 0.02
		glide(Vector3.new(math.cos(king.Orbit) * 24, 0, math.sin(king.Orbit) * 24), 11, Vector3.zero)
		return
	end
	local away = Vector3.new(at.X - goal.X, 0, at.Z - goal.Z)
	local stand = house and 10 or stats.Stand
	glide(away.Magnitude > 0.1 and goal + away.Unit * stand or goal, (duel.Speed or stats.Speed) * (duel.Late and health < fullHealth / 3 and duel.Late or 1), goal)
	if away.Magnitude > stand + 2 or now < king.NextAttack then
		return
	end
	king.NextAttack = now + stats.Cooldown
	king.Model:SetAttribute("Attack", (king.Model:GetAttribute("Attack") or 0) + 1)
	local striker = king
	task.delay(stats.Windup, function()
		if king ~= striker or os.clock() < striker.StaggerUntil or os.clock() < (striker.HoldUntil or 0) then
			return
		end
		if house then
			if house.Parent then
				Enemies.hitWall(house, stats.Damage)
			end
			return
		end
		local root = State.isAlive(target) and State.rootOf(target)
		if root and State.flatDistance(root.Position, striker.Root.Position) <= stats.Range + 1.5 then
			PlayerSystem.damage(target, (duel and duel.Harm or stats.Damage) * (1 + Config.Harder.Damage * State.tier()) * State.rules.Strong, root.Position, striker.Root.Position, nil, duel and duel.Cause or "KingsNight")
		end
	end)
end

function King.step()
	if spawnAt and os.clock() >= spawnAt then
		spawnAt = nil
		create(duel and duel.At and duel.At.Position)
	end
	if not king then
		return
	elseif duel then
		stepDuel()
		return
	end
	local now = os.clock()
	local at = king.Root.Position
	local speed = stats.Speed + (enraged and 2 or 0)

	if now < king.StaggerUntil then
		glide(at, 1)
		return
	end
	if now < king.RetreatUntil then
		local away = Vector3.new(at.X, 0, at.Z) - king.FleeFrom
		away = away.Magnitude > 0.1 and away.Unit or Vector3.xAxis
		glide(aroundLight(at + away * 20), speed + 6)
		king.Orbit = math.atan2(at.Z, at.X)
		return
	end

	local holder = lanternHits()
	if holder then
		stagger(State.rootOf(holder).Position)
		holder:SetAttribute("Lantern", math.max(holder:GetAttribute("Lantern") - Config.Player.LanternStaggerCost, 0))
		State.notify("The light staggers him. Run!", "good", holder)
		King.onStagger(holder)
		return
	end

	local target, best = nil, math.huge
	if not watching then
		for _, player in State.alivePlayers() do
			local spot = State.rootOf(player).Position
			local distance = State.flatDistance(spot, at)
			if distance < best and not Beacon.isSafe(spot) and not State.isHidden(spot) then
				target, best = player, distance
			end
		end
	end
	setHunted(target)

	if target then
		local goal = State.rootOf(target).Position
		-- He stops at sword's length
		local away = Vector3.new(at.X - goal.X, 0, at.Z - goal.Z)
		glide(aroundLight(away.Magnitude > 0.1 and goal + away.Unit * stats.Stand or goal), speed, goal)
		king.Orbit = math.atan2(at.Z, at.X) -- so he starts circling from where he stands
		if best <= stats.Range and now >= king.NextAttack then
			king.NextAttack = now + stats.Cooldown
			king.Model:SetAttribute("Attack", (king.Model:GetAttribute("Attack") or 0) + 1)
			local striker = king
			task.delay(stats.Windup, function()
				local root = State.isAlive(target) and State.rootOf(target)
				if king ~= striker or os.clock() < striker.StaggerUntil or not root then
					return
				end
				if State.flatDistance(root.Position, striker.Root.Position) <= stats.Range + 1.5 then
					PlayerSystem.damage(target, (striker.Harm or stats.Damage) * (1 + Config.Harder.Damage * State.tier()) * State.rules.Strong, root.Position, striker.Root.Position, nil, "King")
				end
			end)
		end
	else
		-- Circle the edge of the light, staring in
		king.Orbit += 0.012
		local radius = State.get("SafeRadius") + 12
		glide(Vector3.new(math.cos(king.Orbit) * radius, 0, math.sin(king.Orbit) * radius), 11, Vector3.zero)
	end
end

return King
