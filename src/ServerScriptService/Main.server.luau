-- In a lobby server this only starts the lobby. In a server that a wagon was sent to, it runs the
-- game: waits for the riders, then day, night, dawn, again and again until nobody stands.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

Players.CharacterAutoLoads = false

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local modules = script.Parent:WaitForChild("Game")
local Rise = require(modules.Rise)
local Records = require(modules.Records)
local Admin = require(modules.Admin)
local Profile = require(modules.Profile)

if require(ReplicatedStorage:WaitForChild("Mode")).decide() == "Lobby" then
	Rise.start(nil)
	Admin.start(nil)
	Profile.start()
	require(modules.Lobby).run()
	return
end

local WorldBuilder = require(modules.WorldBuilder)
WorldBuilder.ensure()

local State = require(modules.State)
local Items = require(modules.Items)
local Stashes = require(modules.Stashes)
local Resources = require(modules.Resources)
local Beacon = require(modules.Beacon)
local PlayerSystem = require(modules.PlayerSystem)
local Enemies = require(modules.Enemies)
local King = require(modules.King)
local Camp = require(modules.Camp)
local Crafting = require(modules.Crafting)
local Children = require(modules.Children)
local Houses = require(modules.Houses)
local Wilds = require(modules.Wilds)
local Specials = require(modules.Specials)
local Structures = require(modules.Structures)
local Travel = require(modules.Travel)
local Ring = require(modules.Ring)
local Home = require(modules.Home)
local Oathstones = require(modules.Oathstones)
local Catacombs = require(modules.Catacombs)
local AdminRun = require(modules.AdminRun)
local Guide = require(modules.Guide)
local Measure = require(modules.Measure)
local FalseDawn = require(modules.FalseDawn)
local Stranger = require(modules.Stranger)
local Echo = require(modules.Echo)
local Raids = require(modules.Raids)
local Crown = require(modules.Crown)
local Orders = require(modules.Orders)

-- Only what is near is sent to a player. A creature, a tree or a house then comes whole, never in pieces
for _, name in { "Enemies", "Resources", "Houses", "Children", "Built", "Guests" } do
	workspace:WaitForChild(name).ChildAdded:Connect(function(object)
		if object:IsA("Model") then
			object.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		end
	end)
end

local STEP = 0.2
local ready = {}
local bellVotes = {}
local bellRung = false

-- One broken creature must not stop the whole game, so each system runs guarded.
local failures = {}
local function guard(name, callback, ...)
	local ok, message = xpcall(callback, debug.traceback, ...)
	if not ok then
		failures[name] = (failures[name] or 0) + 1
		if failures[name] <= 3 then
			warn("[Grimwatch] " .. name .. " failed: " .. tostring(message))
		end
	end
end

-- Players ----------------------------------------------------------------

-- Their nights count from here. Who joins at night arrives with the dawn, and that night is not theirs
local function joinRecords(player)
	local night = State.get("Night")
	if State.isNight() then
		night += Specials.cap(night + 1, State.get("NightsPerDawn") + (bellRung and 1 or 0))
	end
	Records.begin(player, night)
end

local function onReady(player)
	if ready[player] or not player.Parent then
		return
	end
	ready[player] = true
	PlayerSystem.prepare(player)
	joinRecords(player)
	task.spawn(Guide.greet, player)
	-- Joining at night means arriving with the dawn
	if State.get("Phase") == "Day" then
		PlayerSystem.spawn(player)
	end
end

local function onPlayer(player)
	player:SetAttribute("Status", "Dead")
	player:GetAttributeChangedSignal("Deeds"):Connect(function() -- a new charm on the lantern
		guard("Players", PlayerSystem.updateHeld, player)
	end)
	if player.Presence == Enum.PlayerPresence.Connected then
		task.spawn(onReady, player)
	else
		player:GetPropertyChangedSignal("Presence"):Connect(function()
			if player.Presence == Enum.PlayerPresence.Connected then
				onReady(player)
			end
		end)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end
Records.start()
Profile.start()
Players.PlayerRemoving:Connect(function(player)
	guard("Players", PlayerSystem.leave, player)
	ready[player] = nil
	bellVotes[player] = nil
	Camp.forget(player)
	Travel.forget(player)
end)

-- Back to the lobby, from the screen at the end of a run
local going = {}
Travel.setup(function(player)
	going[player] = nil
	State.notify("The road back is blocked. Try again", "danger", player)
end)
local function rideHome(player)
	if going[player] then
		return
	end
	going[player] = true
	if not Travel.toLobby(player) then
		going[player] = nil
		State.notify("The road back is blocked. Try again", "danger", player)
	end
end
State.remotes.Action.OnServerEvent:Connect(function(player, name)
	if name == "ToLobby" and (State.get("Phase") == "Ended" or player:GetAttribute("AtCard")) then
		rideHome(player)
	end
end)
Crown.onRide = rideHome -- the wagon that comes when a shard is won
local again = {} -- player -> true: pressed "Play again", and the next run has not started yet

-- "Play again" on that screen. After the friends have started it means: let me in
State.remotes.Action.OnServerEvent:Connect(function(player, name)
	if name ~= "Again" or going[player] or again[player] or not player:GetAttribute("AtCard") or not ready[player] then
		return
	end
	Measure.event(player, "PlayAgain")
	if not State.isRunning() then
		again[player] = true -- the card stays until the start and counts down
	else
		player:SetAttribute("AtCard", nil)
		PlayerSystem.prepare(player)
		joinRecords(player)
		if State.get("Phase") == "Day" then
			PlayerSystem.spawn(player)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	going[player] = nil
	again[player] = nil
end)

-- Deeds ------------------------------------------------------------------

-- For everyone who is in this run and not only waiting for the dawn. Not when an admin has helped
local function honour(id)
	if Records.spoiled() then
		return
	end
	for _, player in Players:GetPlayers() do
		if ready[player] and not player:GetAttribute("AtCard") and player:GetAttribute("Status") ~= "Dead" and Profile.earn(player, id) then
			for _, deed in Config.Deeds do
				if deed.Id == id then
					State.notify(deed.Name .. "! On your lantern: " .. deed.Charm, "good", player)
				end
			end
		end
	end
end

-- For the orders: everyone who is there gets one more
local function credit(kind)
	for _, player in Players:GetPlayers() do
		if ready[player] and not player:GetAttribute("AtCard") and player:GetAttribute("Status") ~= "Dead" then
			Profile.count(player, kind)
		end
	end
end

State.run:GetAttributeChangedSignal("BeaconLevel"):Connect(function()
	if State.isRunning() and State.get("BeaconLevel") >= 3 then
		honour("BrightFire")
	end
end)
for index in Config.Children do
	State.run:GetAttributeChangedSignal("Child" .. index):Connect(function()
		if State.isRunning() and State.isHome(index) then
			honour("NotAlone")
			credit("Children")
		end
	end)
end

-- Bell -------------------------------------------------------------------

local bellPrompt = Instance.new("ProximityPrompt")
bellPrompt.ActionText = "Ring: night falls now, 1 more night"
bellPrompt.ObjectText = "Keep Bell"
bellPrompt.HoldDuration = 1
bellPrompt.RequiresLineOfSight = false
bellPrompt.MaxActivationDistance = 13
bellPrompt.Enabled = false
bellPrompt.Parent = workspace.World.Bell.BellCore

local function setBell(open)
	bellPrompt.Enabled = open
	State.set("BellOpen", open)
	if not open then
		table.clear(bellVotes)
		State.set("BellVotes", 0)
	end
end

local function countBell()
	local votes = 0
	for player in bellVotes do
		if State.isAlive(player) then
			votes += 1
		end
	end
	local needed = math.floor(#State.alivePlayers() / 2) + 1
	State.set("BellVotes", votes)
	State.set("BellNeeded", needed)
	return votes >= needed
end

-- Also runs every step, because the number needed drops when someone falls or leaves
local function checkBell()
	if not bellRung and countBell() then
		bellRung = true
		setBell(false)
		State.notify("The bell tolls. Night comes early, and he is angry", "danger")
	end
	return bellRung
end

bellPrompt.Triggered:Connect(function(player)
	if not State.get("BellOpen") or bellVotes[player] or not State.isAlive(player) then
		return
	end
	bellVotes[player] = true
	State.fx("bell", bellPrompt.Parent.Position)
	if not checkBell() then
		State.notify(player.DisplayName .. " wants to ring in the night", "info")
	end
end)

-- Phases -----------------------------------------------------------------

local function everyoneLost()
	return #State.alivePlayers() == 0
end

Rise.start({
	canRise = PlayerSystem.canRise,
	raise = PlayerSystem.rise,
	notify = State.notify,
	action = State.remotes.Action,
	setSale = function(forSale)
		State.set("RiseForSale", forSale)
	end,
})

-- When nobody is left standing, everyone sees the last one fall before the run ends. Whoever can
-- rise again gets some time to choose
local lostSince = nil
local function runIsOver()
	if not everyoneLost() then
		if lostSince then
			lostSince = nil
			State.set("LostEndsAt", 0)
		end
		return false
	end
	if not lostSince then
		lostSince = os.clock()
		for _, player in Players:GetPlayers() do
			Rise.fell(player)
		end
	end
	local over, paying = Rise.deadline(lostSince)
	local left = over - os.clock()
	-- -1: the clock stands still while someone pays
	local shown = paying and -1 or math.ceil((workspace:GetServerTimeNow() + left) * 2) / 2
	if paying or State.get("LostEndsAt") <= 0 or math.abs(shown - State.get("LostEndsAt")) > 0.6 then
		State.set("LostEndsAt", shown)
	end
	return left <= 0
end

local skip = false -- an admin wants the next phase now

-- Runs one phase. Returns false when the run is over.
local function runPhase(name, seconds, onStep)
	local endsAt = workspace:GetServerTimeNow() + seconds
	State.set("PhaseFor", seconds)
	State.set("PhaseEndsAt", endsAt)
	State.set("Phase", name)
	skip = false
	local last = os.clock()
	while true do
		task.wait(STEP)
		local now = os.clock()
		local dt = math.min(now - last, 1)
		last = now
		guard("Beacon", Beacon.step)
		guard("Players", PlayerSystem.step, dt)
		guard("Enemies", Enemies.step)
		guard("King", King.step)
		guard("Catacombs", Catacombs.step)
		guard("Crown", Crown.step, dt)
		guard("Wilds", Wilds.step, dt)
		guard("Crafting", Crafting.step)
		guard("Children", Children.step)
		guard("Orders", Orders.step)
		guard("Guide", Guide.step)
		if Crown.isOver() or runIsOver() then -- the King has fallen, or everyone else has
			return false
		end
		if lostSince then -- the night does not pass while nobody stands
			endsAt += dt
			State.set("PhaseEndsAt", endsAt)
		end
		local left = endsAt - workspace:GetServerTimeNow()
		guard("Stranger", Stranger.step, name, left)
		guard("Echo", Echo.step, name, left)
		if not lostSince and (left <= 0 or skip or (onStep and onStep(left))) then
			return true
		end
	end
end

-- Beds, rescued children and the bell make more than one night pass, so a raid comes when any
-- of the nights that pass is a raid night. Returns 1 for the first raid, 2 for the second... or nil
local function raidIn(number, nights)
	return not Specials.of(number) and Raids.due(number, nights) or nil
end

local function day()
	bellRung = false
	local dusk, told = false, false
	Specials.announce()
	local next = State.get("Night") + 1
	-- One night more, in case the bell is rung
	guard("Stranger", Stranger.plan, next, not Echo.isHere() and not Specials.of(next) and not raidIn(next, Specials.cap(next, State.get("NightsPerDawn") + 1)))
	return runPhase("Day", Config.DaySeconds, function(left)
		local special = Config.Special.Kinds[State.get("Special")]
		if special and not told and left <= Config.DaySeconds - 5 then
			told = true
			State.notify(special.Morning, "danger")
		end
		if left <= Config.BellWindow and not special and not bellRung and not State.get("BellOpen") then
			setBell(true)
		end
		if left <= Config.DuskSeconds and not dusk and not bellRung then
			dusk = true
			State.fx("duskHorn", Vector3.zero)
			State.notify(special and special.Dusk or "The sun is setting. Go back to the fire", special and "danger" or "info")
		end
		if State.get("BellOpen") then
			checkBell()
		end
		return bellRung
	end)
end

-- raid: 1 for the first, 2 for the second...
local function startRaid(raid)
	local earlier = raid - 1
	local amount = #State.alivePlayers() * Config.RaidPerPlayer * (1 + Config.RaidGrowth * earlier)
	Enemies.spawnRaid(math.ceil(amount - 0.01), 1 + Config.RaidHealthGrowth * earlier, raid, 1 + Config.RaidDamageGrowth * earlier)
end

AdminRun.setup({
	raid = startRaid,
	skipPhase = function()
		skip = true
	end,
})
Admin.start(AdminRun)

local passing = 1 -- nights that this night counts for
local raidHeld = false -- this night had a raid, and somebody still stands

local function night()
	setBell(false)
	local number = State.get("Night") + 1
	passing = Specials.cap(number, State.get("NightsPerDawn") + (bellRung and 1 or 0))
	local special = Specials.of(number)
	if not special then
		State.notify("Night " .. number .. " falls", "danger")
	end
	State.fx("nightfall", Vector3.zero)
	if special then
		guard("Specials", Specials.begins, special)
	else
		guard("King", King.nightBegins, number == 1 and not bellRung, bellRung)
	end
	guard("Enemies", Enemies.fillWilds)
	guard("Houses", Houses.nightfall)

	local raidNumber = raidIn(number, passing)
	local raid = raidNumber ~= nil
	local seconds = special and Specials.seconds(number) or Crown.nightSeconds(raid)
	guard("FalseDawn", FalseDawn.plan, number, not raid and not special and not Stranger.isHere())
	local raidAt = seconds - 25
	if not raid and not special then
		guard("Enemies", Enemies.sendThieves)
	end
	Home.restless = raid or special ~= nil -- nobody can sleep through a raid
	local warned, raided = false, false
	local survived = runPhase("Night", seconds, function(left)
		if special then
			local ok, over = pcall(Specials.step, left)
			if not ok then
				warn("[Grimwatch] Specials: " .. tostring(over))
			end
			return ok and over
		end
		guard("FalseDawn", FalseDawn.step, left)
		if raid and not warned and left <= raidAt + Config.RaidWarning then
			warned = true
			if State.isHome(1) then
				State.set("RaidWarning", true)
				State.notify(Config.Children[1].Name .. " sounds the horn. Raiders are coming!", "danger")
				guard("Children", Children.hornCall)
			end
		end
		if not raid and Home.allAsleep() then
			return true -- everyone sleeps, so the night is over
		end
		if raid and not raided and left <= raidAt then
			raided = true
			State.set("RaidWarning", false)
			State.notify("Raiders! The Oathbroken attack the keep!", "danger")
			guard("Crown", Crown.sendCaptain) -- first, there is always room for him
			guard("Enemies", startRaid, raidNumber)
		end
		return false
	end)
	State.set("RaidWarning", false)
	guard("FalseDawn", FalseDawn.ends)
	if special then
		guard("Specials", Specials.ends, survived)
	end
	guard("King", King.leave)
	raidHeld = raided and survived
	return survived
end

-- Every 50 nights: what hunts gets stronger, and the keep gets a reward by the fire
local function milestone(tier)
	Enemies.harden()
	State.notify(tier * Config.Harder.Every .. " nights! What hunts you is stronger now. A reward lies by the fire", "good")
	State.fx("milestone", Vector3.new(0, 6, 0))
	local x = -7
	for id, amount in Config.Harder.Reward do
		Items.drop(id, Vector3.new(x, 6, 14), amount)
		x += 7
	end
end

local function dawn()
	guard("Enemies", Enemies.endRaid)
	local before = State.tier()
	State.set("Night", State.get("Night") + passing)
	State.notify(passing > 1 and "Dawn. " .. passing .. " nights have passed" or "Dawn. The keep still stands", "good")
	if State.tier() > before then
		guard("Harder", milestone, State.tier())
	end
	State.fx("dawn", Vector3.zero)
	guard("Resources", Resources.regrow)
	guard("Enemies", Enemies.fillWilds)
	guard("Enemies", Enemies.fillGuards)
	guard("Structures", Structures.dawn)
	guard("Children", Children.dawn)
	guard("Home", Home.dawn)
	guard("Houses", Houses.dawn)
	guard("Stranger", Stranger.dawn)
	guard("Echo", Echo.dawn)
	guard("Crown", Crown.dawn)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Feasted", false)
	end
	State.set("Toasted", false)
	guard("Records", Records.nights, State.get("Night"))
	guard("Guide", Guide.dawn)
	guard("Deeds", honour, "FirstNight")
	guard("Orders", credit, "Nights")
	if raidHeld then
		raidHeld = false
		guard("Deeds", honour, "TheWallHeld")
		guard("Orders", credit, "Raids")
	end
end

local function startRun()
	State.resetRun()
	local riders = {}
	for player in ready do
		if again[player] or not player:GetAttribute("AtCard") then
			table.insert(riders, player)
		end
	end
	Crown.choose(riders)
	AdminRun.newRun()
	lostSince = nil
	PlayerSystem.newRun()
	Guide.newRun()
	Rise.newRun()
	Catacombs.reset()
	Items.reset()
	Stashes.reset()
	Camp.reset()
	Beacon.reset()
	King.newRun()
	Specials.reset()
	FalseDawn.reset()
	Stranger.reset()
	Echo.reset()
	Children.reset() -- first the caves, then the trees around them
	Enemies.reset() -- before the houses, because some of them are lived in
	Houses.reset()
	Resources.reset()
	Wilds.reset()
	Oathstones.reset()
	Crown.reset()
	-- Spawning waits, and players can join or leave meanwhile, so look again until all are in
	local started = {}
	local found
	repeat
		found = nil
		for player in ready do
			if again[player] then -- pressed while the new world was being built
				again[player] = nil
				player:SetAttribute("AtCard", nil)
			end
			if not started[player] and not player:GetAttribute("AtCard") then
				found = player
				break
			end
		end
		if found then
			started[found] = true
			guard("Players", PlayerSystem.prepare, found)
			Records.begin(found, 0)
			guard("Players", PlayerSystem.spawn, found)
		end
	until not found
end

local function finish()
	setBell(false)
	guard("Records", Records.saveAll)
	State.set("Phase", "Ended")
	State.set("VowOffer", 0)
	State.set("AgainAt", 0)
	State.set("AgainCount", 0)
	table.clear(again)
	for player in ready do
		if not player:GetAttribute("AtCard") then -- else they were not in this run and keep their own card
			player:SetAttribute("AtCard", true)
			State.remotes.RunEnded:FireClient(player, Guide.card(player))
		end
	end
	-- Alone the next run starts with the press. With friends the first press starts a short clock,
	-- and whoever has not pressed by then stays at the card and can come in later
	local againAt = 0
	while next(ready) do
		local pressed, waiting = 0, 0
		for player in ready do
			if again[player] or not player:GetAttribute("AtCard") then -- or came in just now
				pressed += 1
			elseif not going[player] then
				waiting += 1
			end
		end
		if pressed > 0 and againAt == 0 then
			againAt = workspace:GetServerTimeNow() + Config.AgainSeconds
			State.set("AgainAt", waiting > 0 and againAt or 0)
		elseif pressed == 0 and againAt > 0 then -- the one who pressed has left
			againAt = 0
			State.set("AgainAt", 0)
		end
		State.set("AgainCount", pressed)
		if pressed > 0 and (waiting == 0 or workspace:GetServerTimeNow() >= againAt) then
			break
		end
		task.wait(0.1)
	end
	State.set("AgainAt", 0)
	if not next(ready) then
		State.set("Phase", "Waiting")
		return
	end
	-- Nobody lies in the new run who is not in it
	for player in ready do
		if again[player] then
			again[player] = nil
			player:SetAttribute("AtCard", nil)
		elseif player:GetAttribute("AtCard") then
			player:SetAttribute("Status", "Dead")
			player:SetAttribute("Goal", "")
			Records.leave(player)
			if player.Character then
				player.Character:Destroy()
			end
		end
	end
end

Orders.setup()
Beacon.setup()
Camp.setup()
Ring.setup()
Oathstones.setup()
Catacombs.setup()
Crown.setup()

-- When the light grows, everything on its edge moves out with it
local reach = State.get("SafeRadius")
State.run:GetAttributeChangedSignal("SafeRadius"):Connect(function()
	local old, new = reach, State.get("SafeRadius")
	reach = new
	if new <= old or not State.isRunning() then
		return
	end
	local number = (State.get("RingMoved") or 0) + 1
	guard("Ring", Ring.grow, new, number)
	guard("Structures", Structures.grow, old, new, number)
	State.set("RingMoved", number)
	State.fx("ringMove", Vector3.new(0, 6, 0))
end)

local function readyCount()
	local count = 0
	for _ in ready do
		count += 1
	end
	return count
end

-- The riders of one wagon do not all arrive in the same second, so the first run waits for them
local function waitForRiders()
	local patience = os.clock() + Config.Lobby.ArriveSeconds
	while os.clock() < patience do
		local first = next(ready)
		local ticket = first and first:GetJoinData().TeleportData
		local riders = type(ticket) == "table" and tonumber(ticket.Riders) or 1
		if readyCount() >= riders then
			return
		end
		task.wait(0.25)
	end
end

local firstRun = true
while true do
	while not next(ready) do
		task.wait(0.5)
	end
	if firstRun then
		firstRun = false
		waitForRiders()
	end
	startRun()
	while day() and night() do
		dawn()
		PlayerSystem.spawnWaiting(ready)
	end
	finish()
end
