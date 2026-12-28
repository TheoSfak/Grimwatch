-- The catacombs under the graveyard. They float far above the land in the same server, so friends
-- can stay at the keep. Five rooms: every fight room must be cleared before its gate opens, the
-- Bellwarden waits in the last one, and when he falls the roof comes down.
-- The clients draw the warnings and the screens (CatacombView.client.luau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Stashes = require(script.Parent.Stashes)
local Models = require(script.Parent.Models)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Enemies = require(script.Parent.Enemies)
local Raids = require(script.Parent.Raids)
local WorldBuilder = require(script.Parent.WorldBuilder)
local CatacombKits = require(script.Parent.CatacombKits)

local Catacombs = {}

local C = Config.Catacombs
local ORIGIN = CFrame.new(WorldBuilder.Landmarks.Graveyard.X, State.CRYPT + 100, WorldBuilder.Landmarks.Graveyard.Z)
local AROUND = 300 -- the King's Hall floats at the same height, further away (Hall.luau)
local FADE = 0.45 -- the screens are dark after this many seconds (Base.client.luau)
local ORDER = { "Bones", "Fork", "Choir" }
local NAMES = { Stairs = "The Stairs", Bones = "Hall of Bones", Fork = "The Drowned Fork", Choir = "The Silent Choir", Sanctum = "The Sanctum" }

local folder = Instance.new("Folder")
folder.Name = "Catacombs"
folder.Parent = workspace

local rng = Random.new()
local door -- the prompt at the graveyard
local visit -- everything about the rooms that stand right now
local paid = false -- the seal is broken once in a run
local opensAt = 0 -- night
local forced = false -- an admin opened them, so the level of the fire does not matter

local function fx(name, data)
	State.remotes.CryptFx:FireAllClients(name, data)
end

local function world(cframe)
	return ORIGIN * cframe
end

-- People ------------------------------------------------------------------------------

local function isBelow(player)
	local root = State.rootOf(player)
	return root ~= nil and State.isBelow(root.Position) and State.flatDistance(root.Position, ORIGIN.Position) < AROUND
end

local function below(alive)
	local list = {}
	for _, player in Players:GetPlayers() do
		if isBelow(player) and (not alive or State.isAlive(player)) then
			table.insert(list, player)
		end
	end
	return list
end

local function say(text, kind)
	for _, player in below(false) do
		State.notify(text, kind, player)
	end
end

-- In front of the crypt
local function surface()
	local at = WorldBuilder.Landmarks.Graveyard + Vector3.new(rng:NextNumber(-3, 3), 0, -12)
	return Items.groundAt(at.X, at.Z)
end

local function pass(player, cframe, title)
	if player:GetAttribute("Passing") then
		return
	end
	player:SetAttribute("PassTo", title)
	player:SetAttribute("Passing", true)
	State.load(player, cframe.Position)
	State.fx("creak", State.rootOf(player).Position)
	task.delay(FADE, function()
		if player.Parent and State.isAlive(player) then
			player.Character:PivotTo(cframe * CFrame.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-1, 1)))
			player:SetAttribute("Below", State.isBelow(cframe.Position))
		end
		task.wait(0.3)
		player:SetAttribute("Passing", false)
	end)
end

-- Gates -------------------------------------------------------------------------------

local function makeGate(spot, name)
	local gate = Instance.new("Model")
	gate.Name = name
	for i = -2, 2 do
		local bar = Instance.new("Part")
		bar.Name = "Bar"
		bar.Size = Vector3.new(0.7, 13, 0.7)
		bar.CFrame = world(spot) * CFrame.new(i * 2.4, 0, 0)
		bar.Color = Color3.fromRGB(58, 58, 64)
		bar.Material = Enum.Material.Metal
		bar.Anchored = true
		bar.CanTouch = false
		bar.Parent = gate
	end
	for _, y in { -3.5, 3.5 } do
		local rail = Instance.new("Part")
		rail.Name = "Rail"
		rail.Size = Vector3.new(12, 0.8, 0.8)
		rail.CFrame = world(spot) * CFrame.new(0, y, 0)
		rail.Color = Color3.fromRGB(58, 58, 64)
		rail.Material = Enum.Material.Metal
		rail.Anchored = true
		rail.CanTouch = false
		rail.Parent = gate
	end
	-- Nobody slips between the bars, and no arrow flies through
	local stop = Models.collider(gate, "Stop", Vector3.new(12, 13, 1), world(spot))
	stop.CanTouch = false
	gate.Parent = visit.Model
	return gate
end

local function moveGate(gate, open)
	local at = gate:GetPivot()
	State.fx("wallBreak", at.Position)
	for i = 1, 12 do
		if not gate.Parent then
			return
		end
		gate:PivotTo(at + Vector3.new(0, (open and 1 or -1) * i * 1.1, 0))
		task.wait(0.05)
	end
end

local function openGate(name)
	local gate = visit.Gates[name]
	if gate then
		visit.Gates[name] = nil
		task.spawn(function()
			moveGate(gate, true)
			gate:Destroy()
		end)
	end
end

-- Enemies -----------------------------------------------------------------------------

local function foe(kind, spot)
	local at = world(spot).Position
	local enemy = Enemies.spawn(kind, at - Vector3.new(0, 3, 0))
	enemy.Crypt = true
	enemy.Room = visit.Room
	table.insert(visit.Foes, enemy)
	return enemy
end

local function foesLeft()
	for i = #visit.Foes, 1, -1 do
		if not Enemies.stands(visit.Foes[i].Model) then
			table.remove(visit.Foes, i)
		end
	end
	return #visit.Foes
end

local function fillRoom(name)
	visit.Room = name
	local people = math.max(#below(true), 1)
	local kinds = {}
	for kind, amount in C.Rooms[name] do
		for _ = 1, math.floor(amount[1] + amount[2] * (people - 1)) do
			table.insert(kinds, kind)
		end
	end
	local spots = table.clone(visit.Spots.Fights[name])
	rng:Shuffle(spots)
	for i = 1, math.min(#kinds, #spots) do
		foe(kinds[i], spots[i])
	end
	State.set("CryptRoom", NAMES[name])
end

-- The Bellwarden ----------------------------------------------------------------------

local function floorOf(position)
	return Vector3.new(position.X, ORIGIN.Position.Y, position.Z)
end

local function wound(player, amount, from, push)
	PlayerSystem.damage(player, amount, State.rootOf(player).Position, from, push, "Catacombs")
end

local function announce(boss, windup)
	boss.Model:SetAttribute("Windup", windup)
	boss.Model:SetAttribute("Attack", (boss.Model:GetAttribute("Attack") or 0) + 1)
end

local attacks = {}

-- He strikes the floor and a ring runs outwards. Jump over it
function attacks.Ring(boss)
	local ring = C.Boss.Ring
	local at = floorOf(boss.Root.Position)
	announce(boss, ring.Warn)
	State.fx("bossToll", at + Vector3.new(0, 6, 0))
	fx("Ring", { At = at, Warn = ring.Warn, Speed = ring.Speed, Reach = ring.Reach })
	local mine = visit
	task.delay(ring.Warn, function()
		if mine ~= visit or not Enemies.stands(boss.Model) then
			return
		end
		State.fx("slam", at)
		fx("Quake", { Strength = 0.3, Seconds = 0.5 })
		local started, hit = os.clock(), {}
		local before = 0
		while mine == visit and before < ring.Reach do
			task.wait()
			local radius = 3 + (os.clock() - started) * ring.Speed
			for _, player in below(true) do
				local root = State.rootOf(player)
				local away = State.flatDistance(root.Position, at)
				-- Standing, the middle of the body is about 3 above the floor
				if not hit[player] and away > before - 1 and away <= radius + 1 and root.Position.Y - at.Y < C.Boss.Ring.Clear then
					hit[player] = true
					wound(player, ring.Damage * boss.Damage / boss.Stats.Damage, at, 26)
				end
			end
			before = radius
		end
	end)
	return ring.Warn + 0.5
end

-- Half a turn with the chained bell
function attacks.Arc(boss)
	local arc = C.Boss.Arc
	announce(boss, arc.Warn)
	local look = boss.Root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local at = floorOf(boss.Root.Position)
	local from = CFrame.lookAt(at, at + look)
	fx("Arc", { CFrame = from, Radius = arc.Radius, Angle = 180, Warn = arc.Warn })
	State.fx("bossSwing", at + Vector3.new(0, 6, 0))
	local mine = visit
	task.delay(arc.Warn, function()
		if mine ~= visit or not Enemies.stands(boss.Model) then
			return
		end
		State.fx("slam", from * Vector3.new(0, 0, -arc.Radius * 0.6))
		for _, player in below(true) do
			local spot = from:PointToObjectSpace(State.rootOf(player).Position)
			if spot.Z < 1.5 and Vector2.new(spot.X, spot.Z).Magnitude < arc.Radius then
				wound(player, arc.Damage * boss.Damage / boss.Stats.Damage, at, 44)
			end
		end
	end)
	return arc.Warn + 0.4
end

local function strikeSpot(at, radius, damage)
	for _, player in below(true) do
		if State.flatDistance(State.rootOf(player).Position, at) < radius then
			wound(player, damage, at + Vector3.new(0.1, 0, 0), 24)
		end
	end
end

-- Bells fall on everyone
function attacks.Drop(boss)
	local drop = C.Boss.Drop
	announce(boss, drop.Warn)
	State.fx("bossToll", floorOf(boss.Root.Position) + Vector3.new(0, 6, 0))
	local spots = {}
	for _, player in below(true) do
		table.insert(spots, floorOf(State.rootOf(player).Position))
	end
	for _ = 1, boss.Late and 3 or 1 do
		local angle, far = rng:NextNumber(0, math.pi * 2), rng:NextNumber(5, 25)
		table.insert(spots, world(CFrame.new(visit.Spots.Middle)).Position + Vector3.new(math.cos(angle) * far, 0, math.sin(angle) * far))
	end
	for _, at in spots do
		fx("Drop", { At = at, Radius = drop.Radius, Warn = drop.Warn })
	end
	local mine = visit
	task.delay(drop.Warn, function()
		if mine == visit then
			for _, at in spots do
				State.fx("bellFall", at + Vector3.new(0, 2, 0))
				strikeSpot(at, drop.Radius, drop.Damage * boss.Damage / boss.Stats.Damage)
			end
		end
	end)
	return 0.9
end

local function setBrazier(brazier, lit, open)
	brazier.Lit = lit
	brazier.Prompt.Enabled = open
	brazier.Prompt:SetAttribute("Idle", not open)
	brazier.Flame.Transparency = lit and 0 or 1
	brazier.Flame.Fire.Enabled = lit
	brazier.Flame.PointLight.Enabled = lit
end

local function setWard(boss, holds)
	boss.Weak = not holds and C.Boss.WeakDamage or nil
	boss.Model:SetAttribute("Ward", holds)
end

-- Two of the four braziers break the ward for a while. Then they go out
local function light(brazier)
	local boss = visit and visit.Boss
	if brazier.Lit or not boss or boss.Weak then
		return
	end
	setBrazier(brazier, true, false)
	State.fx("feed", brazier.At + Vector3.new(0, 4, 0))
	local lit = 0
	for _, other in visit.Braziers do
		lit += other.Lit and 1 or 0
	end
	if lit < C.Boss.BraziersNeeded then
		return
	end
	setWard(boss, false)
	Enemies.stun(boss.Model, 2.2)
	State.fx("stagger", boss.Root.Position)
	say("His ward is broken. Strike now!", "good")
	local mine = visit
	task.delay(C.Boss.WeakSeconds, function()
		if mine ~= visit or not Enemies.stands(boss.Model) then
			return
		end
		setWard(boss, true)
		for _, other in visit.Braziers do
			setBrazier(other, false, false)
		end
		say("The braziers go out. His ward returns", "danger")
		task.wait(C.Boss.BrazierRest)
		if mine == visit and Enemies.stands(boss.Model) then
			for _, other in visit.Braziers do
				setBrazier(other, false, true)
			end
		end
	end)
end

local function placeBraziers()
	visit.Braziers = {}
	for _, spot in visit.Spots.Braziers do
		local base = world(spot)
		local basket = Models.place(visit.Model, "FireBasket", base, 1.15, true)
		local ember = Models.flame(visit.Model, "BrazierFlame", base * CFrame.new(0, 5.4, 0), 34, 2)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Light"
		prompt.ObjectText = "Brazier"
		prompt.HoldDuration = 0.9
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.Parent = basket
		CollectionService:AddTag(prompt, "BuiltPrompt")
		local brazier = { Prompt = prompt, Flame = ember, At = base.Position }
		prompt.Triggered:Connect(function(player)
			if State.isAlive(player) and State.isRunning() then
				light(brazier)
			end
		end)
		table.insert(visit.Braziers, brazier)
		setBrazier(brazier, false, false)
	end
end

local collapse

local function wakeBoss()
	local people = math.max(#below(true), 1)
	local health = C.Boss.Health[1] + C.Boss.Health[2] * (people - 1)
	visit.Room = "Sanctum"
	local spot = world(visit.Spots.Boss).Position
	local boss = Enemies.spawn("Bellwarden", spot, health / Config.Enemies.Bellwarden.Health)
	boss.Crypt, boss.Boss = true, true
	boss.Model:SetAttribute("BossName", "The Bellwarden")
	boss.Model:SetAttribute("Life", 1)
	boss.Model:SetAttribute("Stage", 1)
	setWard(boss, true)
	boss.Model:SetAttribute("Boss", true)
	boss.NextMove = os.clock() + 3
	visit.Boss = boss
	State.set("CryptState", "Boss")
	State.set("CryptRoom", NAMES.Sanctum)
	State.fx("bossWake", boss.Root.Position)
	fx("Quake", { Strength = 0.35, Seconds = 1.4 })
	say("The Bellwarden wakes. Jump over his ring, and light the braziers!", "danger")
	for _, brazier in visit.Braziers do
		setBrazier(brazier, false, true)
	end
end

-- Whoever is still in the corridors comes in before the door falls
local function closeDoor()
	visit.Closing = os.clock() + C.DoorSeconds
	say("The door closes in " .. C.DoorSeconds .. " seconds", "danger")
end

local function startBoss()
	visit.Closing = nil
	visit.Door = makeGate(visit.Spots.Door, "Door")
	State.fx("wallBreak", world(visit.Spots.Door).Position)
	local inside = world(visit.Spots.Door * CFrame.new(0, -3.5, -9))
	for _, player in below(true) do
		local z = ORIGIN:PointToObjectSpace(State.rootOf(player).Position).Z
		if z > visit.Spots.Door.Z - 3 then
			player.Character:PivotTo(inside * CFrame.new(rng:NextNumber(-4, 4), 0, 0))
		end
	end
	wakeBoss()
end

local function stepBoss()
	local boss = visit.Boss
	if not Enemies.stands(boss.Model) then
		visit.Boss = nil
		collapse()
		return
	end
	local now = os.clock()
	if now < (boss.HeldUntil or 0) then
		return
	end
	if not boss.Late and boss.Health < boss.MaxHealth / 2 then
		boss.Late = true
		boss.Speed *= 1.25
		boss.Model:SetAttribute("Stage", 2)
		State.fx("bossWake", boss.Root.Position)
		say("He tears at his chains. Two sentinels step out of the walls!", "danger")
		for _, x in { -24, 24 } do
			foe("Sentinel", CFrame.new(x, 3, visit.Spots.Middle.Z))
		end
	end
	local target = Enemies.nearestBelow(boss.Root.Position, AROUND)
	if not target or now < (boss.ActUntil or 0) then
		boss.Humanoid:MoveTo(boss.Root.Position)
		return
	end
	local at = State.rootOf(target).Position
	local distance = State.flatDistance(at, boss.Root.Position)
	if now >= boss.NextMove then
		local name
		if distance < C.Boss.Arc.Radius - 3 and rng:NextNumber() < 0.55 then
			name = "Arc"
		else
			name = rng:NextNumber() < 0.5 and "Ring" or "Drop"
		end
		if name == boss.LastMove and name ~= "Arc" then
			name = name == "Ring" and "Drop" or "Ring"
		end
		boss.LastMove = name
		Enemies.face(boss, at)
		local busy = attacks[name](boss)
		boss.ActUntil = now + busy
		boss.NextMove = now + busy + (boss.Late and C.Boss.Rest[2] or C.Boss.Rest[1])
		boss.Humanoid:MoveTo(boss.Root.Position)
	elseif distance > boss.Stats.Stand then
		Enemies.face(boss, at)
		boss.Humanoid.WalkSpeed = boss.Speed
		boss.Humanoid:MoveTo(at)
	else
		Enemies.face(boss, at)
		boss.Humanoid:MoveTo(boss.Root.Position)
	end
end

-- What he leaves ----------------------------------------------------------------------

local function treasure()
	local loot = C.Loot
	local base = world(CFrame.new(visit.Spots.Middle))
	local model = Instance.new("Model")
	model.Name = "Reliquary"
	local body
	for _, piece in Models.pieces("Chest", 1.5) do
		local part = piece.Part
		part.CFrame = base * piece.Offset
		part.Anchored = true
		part.CanCollide = true
		part.CanQuery = true
		part.Parent = model
		body = part.Name == "lid" and body or part
	end
	model.PrimaryPart = body
	local shine = Instance.new("PointLight")
	shine.Color = Color3.fromRGB(255, 214, 120)
	shine.Range = 24
	shine.Brightness = 2
	shine.Parent = body
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = "The Warden's Reliquary"
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 12
	prompt.Parent = body
	local stash = Stashes.new({ Title = "The Warden's Reliquary", At = body.Position, Body = model, Prompt = prompt, Whole = true, HideEmpty = true })
	for id, range in loot.Certain do
		Stashes.add(stash, id, rng:NextInteger(range[1], range[2]))
	end
	-- A relic only for someone who does not have it
	for id, chance in loot.Chance do
		local missing = false
		for _, player in below(false) do
			missing = missing or not player:GetAttribute("Own_" .. id)
		end
		if missing and rng:NextNumber() < chance then
			Stashes.add(stash, id, 1)
		end
	end
	prompt.Triggered:Connect(function(player)
		Stashes.open(player, stash)
	end)
	model.Parent = visit.Model
end

local function sideChest()
	local base = world(visit.Spots.Chest)
	local model = Instance.new("Model")
	model.Name = "OldCoffer"
	local body
	for _, piece in Models.pieces("Chest", 1.05) do
		local part = piece.Part
		part.CFrame = base * piece.Offset
		part.Anchored = true
		part.CanCollide = true
		part.CanQuery = true
		part.Parent = model
		body = part.Name == "lid" and body or part
	end
	model.PrimaryPart = body
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = "Old Coffer"
	prompt.HoldDuration = 0.8
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	local stash = Stashes.new({ Title = "Old Coffer", At = body.Position, Body = model, Prompt = prompt, Whole = true, HideEmpty = true })
	for id, range in C.Loot.Coffer do
		Stashes.add(stash, id, rng:NextInteger(range[1], range[2]))
	end
	prompt.Triggered:Connect(function(player)
		Stashes.open(player, stash)
	end)
	model.Parent = visit.Model
end

-- Coming back up ----------------------------------------------------------------------

-- What lies on the floor down there ends up at the entrance, so that no bag is ever lost
local function holds(position)
	return State.isBelow(position) and State.flatDistance(position, ORIGIN.Position) < AROUND
end

local function saveThings()
	local found = {}
	for _, part in Items.folder:GetChildren() do
		if part:IsA("BasePart") and holds(part.Position) then
			local id = part:GetAttribute("ItemId")
			found[id] = (found[id] or 0) + 1
			part:Destroy()
		end
	end
	local at = surface() + Vector3.new(0, 3, 0)
	for id, amount in found do
		Items.drop(id, at, amount)
	end
	Stashes.moveBags(holds, at)
end

local function clearVisit()
	if not visit then
		return
	end
	for _, enemy in visit.Foes do
		Enemies.vanish(enemy.Model)
	end
	if visit.Boss then
		Enemies.vanish(visit.Boss.Model)
	end
	visit.Model:Destroy()
	visit = nil
	State.set("CryptRoom", "")
	State.set("CryptLeft", 0)
	State.set("CryptEndsAt", 0)
end

-- Those who lie down there are found at the entrance
local function carryOut()
	for _, player in below(false) do
		PlayerSystem.carryBody(player, surface() + Vector3.new(0, 3, 0))
		player:SetAttribute("Below", false)
	end
	saveThings()
end

local function shut(night)
	opensAt = night
	State.set("CryptOpens", night)
	State.set("CryptState", "Closed")
end

-- The roof ----------------------------------------------------------------------------

function collapse()
	treasure()
	State.set("CryptState", "Collapse")
	State.set("CryptEndsAt", workspace:GetServerTimeNow() + C.CollapseSeconds)
	visit.EndsAt = os.clock() + C.CollapseSeconds
	visit.NextStone = os.clock() + 4
	for _, enemy in visit.Foes do
		Enemies.vanish(enemy.Model)
	end
	table.clear(visit.Foes)
	for _, brazier in visit.Braziers do
		setBrazier(brazier, true, false)
	end
	if visit.Door then
		local gate = visit.Door
		visit.Door = nil
		task.spawn(function()
			moveGate(gate, true)
			gate:Destroy()
		end)
	end
	State.fx("bossFall", world(CFrame.new(visit.Spots.Middle)).Position)
	fx("Quake", { Strength = 0.4, Seconds = 2 })
	State.notify("The Bellwarden has fallen!", "good")
	say("Take what he guarded and run. The roof is coming down!", "danger")
end

local function stepCollapse()
	local now = os.clock()
	if now >= visit.EndsAt then
		for _, player in below(true) do
			PlayerSystem.fall(player)
		end
		carryOut()
		clearVisit()
		shut(State.get("Night") + C.Rest)
		return
	end
	if #below(false) == 0 then
		carryOut()
		clearVisit()
		shut(State.get("Night") + C.Rest)
		State.notify("The catacombs fall silent. They open again in " .. C.Rest .. " nights", "info")
		return
	end
	if now >= visit.NextStone then
		visit.NextStone = now + 1.5
		local stone = C.Stone
		for _, player in below(true) do
			-- In front of whoever runs, seen before it lands
			local root = State.rootOf(player)
			local ahead = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * stone.Warn * rng:NextNumber(0.3, 1.1)
			local at = floorOf(root.Position + ahead + Vector3.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-4, 4)))
			fx("Drop", { At = at, Radius = stone.Radius, Warn = stone.Warn, Rock = true })
			local mine = visit
			task.delay(stone.Warn, function()
				if mine == visit then
					State.fx("slam", at)
					strikeSpot(at, stone.Radius, stone.Damage)
				end
			end)
		end
	end
end

-- The visit ---------------------------------------------------------------------------

-- The rooms use their own names for every mesh ("ColumnWest1"), so look for the mesh in the name
local MESHES = { "FireBasket", "Column", "Crate", "Barrel", "Rock", "Mushrooms", "Grave", "Bell" }
local function mesh(parent, name, bottom, scale, solid)
	for _, id in MESHES do
		if name:find(id) then
			local part = Models.place(parent, id, bottom, scale, solid)
			part.Name = name
			return part
		end
	end
	error("No mesh for " .. name)
end

-- Paler than the torches above, so that the stone stays grey
local function flame(parent, name, cframe, range, brightness)
	local part = Models.flame(parent, name, cframe, range, brightness)
	part.PointLight.Color = Color3.fromRGB(255, 214, 170)
	return part
end

local function build()
	local model, spots = CatacombKits.build({ Bones = rng:NextInteger(1, 3), Fork = rng:NextInteger(1, 3), Choir = rng:NextInteger(1, 3) }, { mesh = mesh, flame = flame })
	model.WorldPivot = CFrame.identity
	model:PivotTo(ORIGIN)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	visit = { Model = model, Spots = spots, Foes = {}, Gates = {}, Step = 1 }
	model.Parent = folder
	for _, name in ORDER do
		visit.Gates[name] = makeGate(spots.Gates[name], "Gate" .. name)
	end
	placeBraziers()
	sideChest()
	local holder = Instance.new("Attachment")
	holder.Parent = model.Stairs.Floor
	holder.WorldCFrame = world(spots.Exit)
	local out = Instance.new("ProximityPrompt")
	out.ActionText = "Climb out"
	out.ObjectText = "Stairs"
	out.MaxActivationDistance = 11
	out.RequiresLineOfSight = false
	out.Parent = holder
	CollectionService:AddTag(out, "BuiltPrompt")
	out.Triggered:Connect(function(player)
		if State.isAlive(player) and State.isRunning() then
			pass(player, CFrame.new(surface() + Vector3.new(0, 3.2, 0)), "Back to the graveyard")
		end
	end)
	fillRoom(ORDER[1])
	State.set("CryptRoom", NAMES.Stairs)
	State.set("CryptState", "Open")
end

-- Someone has walked further than this. z along the way, as in CatacombKits
local function reached(z)
	for _, player in below(true) do
		if ORIGIN:PointToObjectSpace(State.rootOf(player).Position).Z < z then
			return true
		end
	end
	return false
end

local function stepRooms()
	local left = foesLeft()
	State.set("CryptLeft", left)
	local name = ORDER[visit.Step]
	if visit.Closing then
		if os.clock() >= visit.Closing then
			startBoss()
		end
	elseif not name then
		if reached(visit.Spots.Door.Z - 6) then
			closeDoor()
		end
	else
		if State.get("CryptRoom") == NAMES.Stairs and reached(-24) then
			State.set("CryptRoom", NAMES[name])
		end
		if left == 0 then
			openGate(name)
			State.fx("milestone", world(visit.Spots.Gates[name]).Position)
			visit.Step += 1
			local following = ORDER[visit.Step]
			if following then
				say("The gate rises", "good")
				fillRoom(following)
			else
				say("The gate rises. Something heavy breathes behind it", "danger")
				State.set("CryptRoom", NAMES.Choir)
			end
		end
	end
end

-- The door at the graveyard -------------------------------------------------------------

local function sigils(player)
	return Items.count(player, "Sigil") + State.get("Stock_Sigil")
end

local function raidIn()
	return Raids.left()
end

local function label()
	if not door then
		return
	end
	local state = State.get("CryptState")
	local action, object
	if State.get("BeaconLevel") < C.FireLevel and not forced then
		action, object = "Sealed until the fire is level " .. C.FireLevel, "Catacombs"
	elseif not paid then
		action, object = "Break the seal: " .. C.Sigils .. " Oath Sigils", "Catacombs"
	elseif state == "Closed" then
		action, object = "Fallen in. Opens at night " .. opensAt, "Catacombs"
	elseif state == "Boss" or state == "Collapse" then
		action, object = "The way down is blocked", "Catacombs"
	else
		local nights = raidIn()
		action, object = "Go down", "Catacombs. Raid in " .. nights .. (nights == 1 and " night" or " nights")
	end
	door.ActionText, door.ObjectText = action, object
end

local function enter(player)
	if not State.isAlive(player) or not State.isRunning() or player:GetAttribute("Passing") then
		return
	end
	local state = State.get("CryptState")
	if State.get("BeaconLevel") < C.FireLevel and not forced then
		State.notify("The seal holds until the fire is level " .. C.FireLevel, "info", player)
		return
	elseif (player:GetAttribute("Carrying") or 0) > 0 then
		State.notify("Bring the child to the fire first", "info", player)
		return
	elseif not paid then
		if sigils(player) < C.Sigils then
			State.notify("The seal wants " .. C.Sigils .. " Oath Sigils. The Oathbroken carry them", "info", player)
			return
		end
		local taken = Items.take(player, "Sigil", C.Sigils)
		State.set("Stock_Sigil", State.get("Stock_Sigil") - (C.Sigils - taken))
		paid = true
		State.set("CryptState", "Ready")
		State.notify(player.DisplayName .. " broke the seal of the catacombs", "good")
		State.fx("wallBreak", door.Parent.Position)
		label()
		return
	elseif state == "Closed" or state == "Boss" or state == "Collapse" then
		State.notify(state == "Closed" and "The stairs are buried until night " .. opensAt or "The way down is blocked. Someone fights down there", "info", player)
		return
	end
	if not visit then
		build()
		State.notify(player.DisplayName .. " goes down into the catacombs", "info")
	end
	pass(player, world(visit.Spots.Entry), "The Catacombs")
end

-- For admins ----------------------------------------------------------------------------

-- step: open, enter, boss or reset. Returns whether it worked, and a text
function Catacombs.admin(step, player)
	local state = State.get("CryptState")
	if step == "reset" then
		if visit then
			carryOut()
			clearVisit()
		end
		paid, opensAt, forced = true, 0, true
		State.set("CryptOpens", 0)
		State.set("CryptState", "Ready")
		label()
		return true, "The catacombs are new again, and open"
	end
	if state == "Boss" or state == "Collapse" then
		return false, "Someone fights down there. Use crypt reset first"
	elseif (step == "enter" or step == "boss") and (player:GetAttribute("Carrying") or 0) > 0 then
		return false, "Bring the child to the fire first"
	end
	paid, opensAt, forced = true, 0, true
	State.set("CryptOpens", 0)
	if not visit then
		State.set("CryptState", "Ready")
	end
	label()
	if step == "open" then
		return true, "The catacombs are open"
	end
	if not visit then
		build()
	end
	if step == "enter" then
		pass(player, world(visit.Spots.Entry), "The Catacombs")
		return true, "Down you go"
	end
	-- Straight to the last door. A few steps further it closes, and he wakes
	for _, enemy in visit.Foes do
		Enemies.vanish(enemy.Model)
	end
	table.clear(visit.Foes)
	for _, name in ORDER do
		openGate(name)
	end
	visit.Step = #ORDER + 1
	State.set("CryptRoom", NAMES.Choir)
	pass(player, world(visit.Spots.Door * CFrame.new(0, -3.5, 7)), "The Sanctum")
	return true, "Walk through the door and he wakes"
end

-- Someone is stuck down there: back to the stairs
function Catacombs.toStairs(player)
	if visit then
		PlayerSystem.carryBody(player, world(visit.Spots.Entry).Position)
	end
	return visit ~= nil
end

-- Run ---------------------------------------------------------------------------------

function Catacombs.setup()
	local crypt = workspace.World.Graveyard:WaitForChild("CryptDoor")
	door = Instance.new("ProximityPrompt")
	door.HoldDuration = 0.6
	door.MaxActivationDistance = 13
	door.RequiresLineOfSight = false
	door.Parent = crypt
	CollectionService:AddTag(door, "BuiltPrompt")
	door.Triggered:Connect(enter)
	label()
end

function Catacombs.reset()
	clearVisit()
	paid, opensAt, forced = false, 0, false
	State.set("CryptState", "Locked")
	State.set("CryptOpens", 0)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Below", false)
	end
	label()
end

function Catacombs.step()
	label()
	if State.get("CryptState") == "Closed" and State.get("Night") >= opensAt then
		State.set("CryptState", "Ready")
		State.notify("The catacombs stand open again", "info")
	end
	if not visit then
		return
	end
	-- Nobody stands down there any more, and nobody is on the stairs right now
	local people = below(false)
	local coming = false
	for _, player in Players:GetPlayers() do
		coming = coming or player:GetAttribute("Passing") == true
	end
	if visit.EndsAt then
		stepCollapse()
	elseif #below(true) == 0 and not coming then
		visit.EmptySince = visit.EmptySince or os.clock()
		if #people > 0 and os.clock() - visit.EmptySince > 5 then
			-- All who went down have fallen. Friends find them at the entrance
			carryOut()
			clearVisit()
			State.set("CryptState", "Ready")
			State.notify("The catacombs throw out the fallen. They lie at the graveyard", "danger")
		elseif #people == 0 and os.clock() - visit.EmptySince > C.Forget then
			clearVisit()
			State.set("CryptState", "Ready")
		end
	elseif visit.Boss then
		visit.EmptySince = nil
		State.set("CryptLeft", foesLeft())
		stepBoss()
	else
		visit.EmptySince = nil
		stepRooms()
	end
end

return Catacombs
