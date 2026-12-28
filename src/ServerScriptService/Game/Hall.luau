-- The King's Gate and the hall behind it. Whoever holds all five shards opens it, everyone may go in, and
-- then the door shuts: he falls and the run is won, or all inside fall and lie in front of the gate.
-- The hall floats high above the land like the catacombs, so the players count as Below there.
-- How he moves and kneels: King.luau. What the players see at the end: CrownView.client.luau.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Land = require(ReplicatedStorage:WaitForChild("Land"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Stashes = require(script.Parent.Stashes)
local Beacon = require(script.Parent.Beacon)
local Enemies = require(script.Parent.Enemies)
local King = require(script.Parent.King)
local PlayerSystem = require(script.Parent.PlayerSystem)

local Hall = {}

local H = Config.Crown.Hall
local AT = Land.Landmarks.Gate.At
local ORIGIN = CFrame.new(Land.HallAt.X, State.CRYPT + 150, Land.HallAt.Z) -- far from the catacombs
local AROUND = 120 -- studs around its middle that belong to it
local FADE = 0.45 -- the screens are dark after this many seconds (Base.client.luau)

local rng = Random.new()
local gate, prompt -- outside
local hall = nil -- the room, once somebody has opened the gate
local foes = {}
local opened = false -- the shards lie on the gate
local opensAt = 0 -- night
local nextDrop, nextRing = 0, 0
local wonAt = nil
local run = 0 -- so that nobody who walked through the door in the last run is moved in this one

function Hall.onWon() end -- (people inside, at: before the throne, front: away from it): he has fallen
function Hall.mayOpen(_player) -- returns whether, and why not
	return false
end

local function fx(name, data)
	State.remotes.CryptFx:FireAllClients(name, data)
end

function Hall.holds(position)
	return State.isBelow(position) and State.flatDistance(position, ORIGIN.Position) < AROUND
end

local function inside(alive)
	local list = {}
	for _, player in Players:GetPlayers() do
		local root = State.rootOf(player)
		if root and Hall.holds(root.Position) and (not alive or State.isAlive(player)) then
			table.insert(list, player)
		end
	end
	return list
end

-- Nothing else happens to the King while this is true
function Hall.isBusy()
	return State.get("HallState") ~= ""
end

local function outside()
	local front = gate.Prompt.CFrame * CFrame.new(rng:NextNumber(-4, 4), 0, -7)
	return Items.groundAt(front.X, front.Z)
end

local function pass(player, cframe, title)
	player:SetAttribute("PassTo", title)
	player:SetAttribute("Passing", true)
	State.load(player, cframe.Position)
	State.fx("creak", State.rootOf(player).Position)
	local started = run
	task.delay(FADE, function()
		if started == run and player.Parent and State.isAlive(player) and State.get("HallState") == "Closing" then
			player.Character:PivotTo(cframe)
			player:SetAttribute("Below", State.isBelow(cframe.Position))
		end
		task.wait(0.3)
		player:SetAttribute("Passing", false)
	end)
end

local function label()
	local action
	local state = State.get("HallState")
	if state == "Fight" or state == "Won" then
		action = "The gate is shut. He fights inside"
	elseif opened and State.get("Night") < opensAt then
		action = "Shut until the next dawn"
	elseif opened then
		action = "Enter the hall"
	elseif State.get("BeaconLevel") < H.FireLevel then
		action = "Sealed until the fire is level " .. H.FireLevel
	else
		action = "Lay down the five shards"
	end
	prompt.ActionText = action
end

function Hall.isOpen()
	return opened and State.get("Night") >= opensAt
end

function Hall.wasOpened()
	return opened
end

-- The room ---------------------------------------------------------------------------------

local function build()
	hall = require(script.Parent.CrownKits).hall(workspace.Catacombs, ORIGIN)
	hall.Model.Name = "KingsHall"
	hall.Model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	for _, bowl in hall.Bowls do
		Beacon.addLight(hall.Model, bowl.Position, H.Hearth) -- a lantern fills up here
	end
	local out = Instance.new("ProximityPrompt")
	out.Name = "Out"
	out.ActionText = "Go back"
	out.ObjectText = "The gate"
	out.MaxActivationDistance = 11
	out.RequiresLineOfSight = false
	out.Parent = hall.Exit
	CollectionService:AddTag(out, "BuiltPrompt")
	out.Triggered:Connect(function(player)
		if State.isAlive(player) and State.get("HallState") == "Closing" and not player:GetAttribute("Passing") then
			pass(player, CFrame.new(outside() + Vector3.new(0, 3.2, 0)), "Back to the gate")
		end
	end)
end

local function clearFoes()
	for _, enemy in foes do
		Enemies.vanish(enemy.Model)
	end
	table.clear(foes)
end

-- At half of his health
local function callGuard()
	local friends = math.max(#inside(true) - 1, 0)
	local side = 1
	for kind, amount in H.Guard do
		for i = 1, math.floor(amount[1] + amount[2] * friends) do
			local at = ORIGIN * Vector3.new(side * 34, 0, -26 + i * 9)
			local enemy = Enemies.spawn(kind, Vector3.new(at.X, hall.FloorY, at.Z))
			enemy.Crypt, enemy.Awake = true, true
			table.insert(foes, enemy)
			side = -side
		end
	end
end

local function begin()
	State.set("HallState", "Fight")
	State.set("HallClosesAt", 0)
	hall.Exit.Out.Enabled = false
	hall.Exit.Out:SetAttribute("Idle", true) -- the clients switch prompts too
	gate.SetOpen(false)
	label()
	local settings = table.clone(H.King)
	settings.Floor = hall.FloorY
	settings.At = hall.Boss
	settings.Holds = Hall.holds
	settings.Late = H.Late
	settings.Cause = "Hall"
	settings.Beaten = function()
		wonAt = os.clock()
		clearFoes()
		State.set("HallState", "Won")
		label()
		local front = ((hall.Entry.Position - hall.Throne.Position) * Vector3.new(1, 0, 1)).Unit
		Hall.onWon(inside(false), hall.Throne.Position + front * 8 + Vector3.new(0, 2, 0), front)
	end
	King.duel(settings, callGuard, #inside(true))
	nextDrop, nextRing = os.clock() + 9, os.clock() + 14
	State.fx("bossWake", hall.Boss.Position)
	fx("Quake", { Strength = 0.35, Seconds = 1.2 })
	for _, player in Players:GetPlayers() do
		State.notify("The door falls shut. The Hollow King rises from his throne", "danger", player)
	end
end

-- What lies on the floor in there comes out with the fallen
local function empty()
	local found = {}
	for _, part in Items.folder:GetChildren() do
		if part:IsA("BasePart") and Hall.holds(part.Position) then
			local id = part:GetAttribute("ItemId")
			found[id] = (found[id] or 0) + 1
			part:Destroy()
		end
	end
	local at = outside() + Vector3.new(0, 3, 0)
	for id, amount in found do
		Items.drop(id, at, amount)
	end
	Stashes.moveBags(Hall.holds, at)
	for _, player in inside(false) do
		PlayerSystem.carryBody(player, outside() + Vector3.new(0, 3, 0))
		player:SetAttribute("Below", false)
	end
end

local function lose()
	King.leave(true)
	clearFoes()
	empty()
	State.set("HallState", "")
	opensAt = State.get("Night") + H.Rest
	gate.SetOpen(false)
	State.notify("The hall throws out the fallen. They lie at the King's Gate. It opens again at dawn", "danger")
	label()
end

-- What he does besides his sword --------------------------------------------------------------

local function floorOf(position)
	return Vector3.new(position.X, hall.FloorY, position.Z)
end

local function harm(amount)
	return amount * (1 + Config.Harder.Damage * State.tier()) * State.rules.Strong
end

-- Stones out of the ceiling, onto everyone
local function drop()
	local spots = {}
	for _, player in inside(true) do
		table.insert(spots, floorOf(State.rootOf(player).Position))
		local angle = rng:NextNumber(0, math.pi * 2)
		table.insert(spots, floorOf(State.rootOf(player).Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 13))
	end
	for _, at in spots do
		fx("Drop", { At = at, Radius = H.Drop.Radius, Warn = H.Drop.Warn, Rock = true })
	end
	task.delay(H.Drop.Warn, function()
		if State.get("HallState") ~= "Fight" then
			return
		end
		for _, at in spots do
			State.fx("slam", at)
			for _, player in inside(true) do
				local root = State.rootOf(player)
				if State.flatDistance(root.Position, at) < H.Drop.Radius then
					PlayerSystem.damage(player, harm(H.Drop.Damage), root.Position, at + Vector3.new(0.1, 0, 0), 24, "Hall")
				end
			end
		end
	end)
end

-- He strikes the floor, and a ring runs outwards. Jump over it
local function ring()
	local at = floorOf(King.where())
	King.hold(H.Ring.Warn + 0.4)
	State.fx("bossToll", at + Vector3.new(0, 6, 0))
	fx("Ring", { At = at, Warn = H.Ring.Warn, Speed = H.Ring.Speed, Reach = H.Ring.Reach })
	task.delay(H.Ring.Warn, function()
		if State.get("HallState") ~= "Fight" then
			return
		end
		State.fx("slam", at)
		local started, before, hit = os.clock(), 0, {}
		while State.get("HallState") == "Fight" and before < H.Ring.Reach do
			task.wait()
			local radius = 3 + (os.clock() - started) * H.Ring.Speed
			for _, player in inside(true) do
				local root = State.rootOf(player)
				local away = State.flatDistance(root.Position, at)
				if not hit[player] and away > before - 1 and away <= radius + 1 and root.Position.Y - at.Y < H.Ring.Clear then
					hit[player] = true
					PlayerSystem.damage(player, harm(H.Ring.Damage), root.Position, at, 26, "Hall")
				end
			end
			before = radius
		end
	end)
end

local function stepFight()
	if #inside(true) == 0 then
		lose()
		return
	end
	local now, life = os.clock(), King.life()
	if King.isWeak() or not King.where() then
		nextDrop, nextRing = math.max(nextDrop, now + 1.5), math.max(nextRing, now + 2.5)
	elseif life < 0.6 and now >= nextRing then
		nextRing = now + (life < 1 / 3 and 7 or 10)
		nextDrop = math.max(nextDrop, now + 3)
		ring()
	elseif now >= nextDrop then
		nextDrop = now + H.Drop.Every[life < 0.5 and 2 or 1]
		drop()
	end
end

-- Outside --------------------------------------------------------------------------------------

local function use(player)
	if not State.isAlive(player) or not State.isRunning() or player:GetAttribute("Passing") then
		return
	elseif not opened then
		if State.get("BeaconLevel") < H.FireLevel then
			State.notify("The gate stays sealed until your fire is level " .. H.FireLevel, "info", player)
			return
		end
		local may, why = Hall.mayOpen(player)
		if not may then
			State.notify(why, "info", player)
			return
		end
		opened = true
		gate.SetShards({ "Child", "Raid", "Forge", "Bell", "Blood" })
		gate.SetOpen(true)
		State.fx("wallBreak", gate.Prompt.Position)
		State.fx("milestone", gate.Prompt.Position)
		State.notify(player.DisplayName .. " laid the five shards on the King's Gate. It opens", "good")
		label()
		return
	end
	local state = State.get("HallState")
	if state == "Fight" or state == "Won" then
		State.notify("The gate is shut. Someone fights the King inside", "info", player)
		return
	elseif State.get("Night") < opensAt then
		State.notify("The gate opens again at dawn", "info", player)
		return
	elseif (player:GetAttribute("Carrying") or 0) > 0 then
		State.notify("Bring the child to the fire first", "info", player)
		return
	end
	if not hall then
		build()
	end
	if state == "" then
		State.set("HallState", "Closing")
		State.set("HallClosesAt", workspace:GetServerTimeNow() + H.DoorSeconds)
		hall.Exit.Out.Enabled = true
		hall.Exit.Out:SetAttribute("Idle", false)
		gate.SetOpen(true)
		State.notify(player.DisplayName .. " enters the King's Hall. The door shuts in " .. H.DoorSeconds .. " seconds", "danger")
	end
	pass(player, hall.Entry * CFrame.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-2, 2)), "The King's Hall")
end

function Hall.step()
	label()
	local state = State.get("HallState")
	if state == "Closing" then
		local left = State.get("HallClosesAt") - workspace:GetServerTimeNow()
		for _, player in Players:GetPlayers() do
			if player:GetAttribute("Passing") and left > -3 then
				return -- somebody is in the door
			end
		end
		local all = true
		for _, player in State.alivePlayers() do
			all = all and Hall.holds(State.rootOf(player).Position) and not player:GetAttribute("Passing")
		end
		if left <= 0 or all and left < H.DoorSeconds - 3 then
			if #inside(true) > 0 then
				begin()
			else -- they went out again
				State.set("HallState", "")
				State.set("HallClosesAt", 0)
			end
		end
	elseif state == "Fight" then
		stepFight()
	end
end

-- Seconds since he fell, or nil
function Hall.sinceWon()
	return wonAt and os.clock() - wonAt
end

-- For admins: open, and everyone who presses can go in
function Hall.open()
	opened, opensAt = true, 0
	gate.SetShards({ "Child", "Raid", "Forge", "Bell", "Blood" })
	gate.SetOpen(true)
	label()
end

function Hall.front()
	return outside() + Vector3.new(0, 3.2, 0)
end

-- Someone is stuck in there
function Hall.toDoor(player)
	PlayerSystem.carryBody(player, hall.Entry.Position)
end

function Hall.reset()
	run += 1
	King.leave(true)
	clearFoes()
	if hall then
		hall.Model:Destroy()
		hall = nil
	end
	opened, opensAt, wonAt = false, 0, nil
	State.set("HallState", "")
	State.set("HallClosesAt", 0)
	gate.SetShards({})
	gate.SetOpen(false)
	label()
end

function Hall.setup()
	local ground = Items.groundAt(AT.X, AT.Z)
	gate = require(script.Parent.CrownKits).gate(workspace.World, CFrame.lookAt(ground, Vector3.new(0, ground.Y, 0)))
	gate.Model.Name = "KingsGate"
	prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "The King's Gate"
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = gate.Prompt
	CollectionService:AddTag(prompt, "BuiltPrompt")
	prompt.Triggered:Connect(use)
	Hall.reset()
end

return Hall
