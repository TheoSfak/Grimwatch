-- The Hollow King. He cannot be killed. Walls do not stop him, only light does.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Beacon = require(script.Parent.Beacon)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Rigs = require(script.Parent.Rigs)

local King = {}

local stats = Config.Enemies.King
local FLOAT = 4.2 -- root height above the ground
local rng = Random.new()

local king = nil
local spawnAt = nil
local watching = false
local enraged = false

local function setHunted(target)
	for _, player in Players:GetPlayers() do
		local hunted = player == target
		if (player:GetAttribute("Hunted") or false) ~= hunted then
			player:SetAttribute("Hunted", hunted)
		end
	end
end

local function create()
	local model, root = Rigs.king()
	local angle = rng:NextNumber(0, math.pi * 2)
	local radius = State.get("SafeRadius") + 45
	local ground = Items.groundAt(math.cos(angle) * radius, math.sin(angle) * radius)
	model:PivotTo(CFrame.lookAt(ground + Vector3.new(0, FLOAT, 0), Vector3.new(0, FLOAT, 0)))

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
	model.Parent = workspace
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
	State.notify(watching and "Something is watching from beyond the light..." or "The Hollow King walks", "danger")
end

function King.nightBegins(watchOnly, bellRung)
	watching = watchOnly
	enraged = bellRung
	spawnAt = os.clock() + 8
end

function King.isHere()
	return king ~= nil or spawnAt ~= nil
end

function King.leave()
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
	local ground = Items.groundAt(ahead.X, ahead.Z)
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
			if offset.Magnitude < stats.StaggerRange and offset.Magnitude > 0.1 and look.Magnitude > 0.1 then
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
	king.StaggerUntil = now + stats.StaggerSeconds
	king.RetreatUntil = king.StaggerUntil + 4
	king.ImmuneUntil = king.RetreatUntil + 3
	king.FleeFrom = Vector3.new(from.X, 0, from.Z)
	setHunted(nil)
	State.fx("stagger", king.Root.Position)
end

-- The big guns stop him too, for a moment. Nothing kills him
function King.shot(from, way, range)
	if not king or os.clock() < king.ImmuneUntil then
		return
	end
	local offset = king.Root.Position - from
	local along = offset:Dot(way)
	if along > 0 and along < range and (offset - way * along).Magnitude < 4.5 then
		stagger(from)
		State.notify("The shot staggers him!", "good")
	end
end

-- A powder keg next to him does the same
function King.blast(at, radius)
	if king and os.clock() >= king.ImmuneUntil and State.flatDistance(king.Root.Position, at) < radius then
		stagger(at)
		State.notify("The blast staggers him!", "good")
	end
end

function King.step()
	if spawnAt and os.clock() >= spawnAt then
		spawnAt = nil
		create()
	end
	if not king then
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
					PlayerSystem.damage(target, stats.Damage * (1 + Config.Harder.Damage * State.tier()), root.Position, striker.Root.Position, nil, "King")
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
