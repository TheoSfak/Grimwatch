-- What a ride looks for: one shard of the broken crown, or, with all five, the crown itself. The host
-- picks it on the wagon (Lobby.luau), and Travel.luau brings it here. This module knows how far the run
-- has come, writes the one line that says what to do next, and hands out shards. They stay with a player
-- for good (Profile.luau). Numbers and names: Config.Crown. What it looks like: CrownView.client.luau.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local CrownLook = require(ReplicatedStorage:WaitForChild("CrownLook"))
local Land = require(ReplicatedStorage:WaitForChild("Land"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Enemies = require(script.Parent.Enemies)
local Profile = require(script.Parent.Profile)
local Raids = require(script.Parent.Raids)
local Records = require(script.Parent.Records)
local Specials = require(script.Parent.Specials)
local OldForge = require(script.Parent.OldForge)
local Hall = require(script.Parent.Hall)

local Crown = {}

local C = Config.Crown
local SHRINE = Land.Landmarks.Shrine.At
local GRAVES = Land.Landmarks.Graveyard.At
local FORGE = Land.Landmarks.OldForge.At
local GATE = Land.Landmarks.Gate.At

local infos = {} -- id -> its line in Config.Crown.List
for _, info in C.List do
	infos[info.Id] = info
end

local aim = "" -- "" = nothing but nights
local number = 1 -- which crown: 1 for whoever has never won one
local began = false -- the first run on this server has started
local won = false -- what they came for is done
local got = {} -- player -> the shard they won in this run
local captain = nil -- { Model, Shard }
local offered = {} -- on the altar: { Pelt = 2 }
local moonCalled = false
local newRule = nil -- what this crown adds, as a line of text
local altar -- its prompt
local wagon = nil

function Crown.onRide(_player) end -- Main brings them to the lobby

-- Setting off ------------------------------------------------------------------------------

function Crown.isAim(id)
	return id == "" or infos[id] ~= nil
end

local function firstMissing(player)
	local own = Profile.shards(player)
	if not own then
		return nil
	end
	for _, info in C.List do
		if info.Id ~= "King" and not own[info.Id] then
			return info.Id
		end
	end
	return "King"
end

-- The ride itself for the first run, and what comes next for the runs after that
local function pickAim(riders)
	if not began then
		began = true
		for _, player in riders do
			local ticket = player:GetJoinData().TeleportData
			if type(ticket) == "table" and type(ticket.Aim) == "string" and Crown.isAim(ticket.Aim) then
				aim, number = ticket.Aim, math.clamp(tonumber(ticket.Crown) or 1, 1, 99)
				return
			end
		end
		if RunService:IsStudio() then
			aim, number = workspace:GetAttribute("CrownAim") or "", workspace:GetAttribute("CrownNumber") or 1
		end
		return
	elseif aim == "" then
		return
	end
	-- The first of them who still needs something leads
	for _, player in riders do
		local own = Profile.shards(player)
		if won and own then
			aim, number = firstMissing(player), Profile.crowns(player) + 1
			return
		end
	end
end

local function setRules()
	local night, every, strong = 0, nil, 1
	newRule = nil
	for _, rule in C.Rules do
		if aim ~= "" and number >= rule.From then
			night += rule.Night or 0
			every = rule.RaidEvery or every
			strong *= rule.Strong or 1
			newRule = rule.From == number and rule.Info or newRule
		end
	end
	State.rules.Night, State.rules.Strong = night, strong
	Raids.set(every, aim == "Raid" and C.Raid.Night or nil)
end

-- riders: everyone who starts this run. Before the land is filled, because the rules change its creatures
function Crown.choose(riders)
	pickAim(riders)
	setRules()
end

-- The line ------------------------------------------------------------------------------------

local function line(text, at)
	if State.get("CrownText") ~= text then
		State.set("CrownText", text)
	end
	State.set("CrownX", at and math.round(at.X) or nil)
	State.set("CrownZ", at and math.round(at.Z) or nil)
end

local function needsFire(level)
	if State.get("BeaconLevel") >= level then
		return false
	end
	line("Grow the fire to level " .. level, Vector3.zero)
	return true
end

local function sigils()
	local count = State.get("Stock_Sigil")
	for _, player in Players:GetPlayers() do
		count += Items.count(player, "Sigil")
	end
	return count
end

-- What the altar still wants
local function left(id)
	return math.max(C.Altar.Cost[id] - (offered[id] or 0), 0)
end

local steps = {}

function steps.Child()
	local status = State.get("Child1")
	local at = Vector3.new(State.get("Child1X") or 0, 0, State.get("Child1Z") or 0)
	if status == "Safe" then
		Crown.win(Vector3.new(0, 7, 12), 5) -- the words about the child come first
	elseif status == "Carried" then
		line("Bring Wren to the fire", Vector3.zero)
	elseif status == "Free" then
		line("Carry Wren home", at)
	elseif status == "Key" then
		line("Open Wren's cage", at)
	elseif not needsFire(Config.Children[1].Level) then
		line("Find Wren. The wolves at the cave have the key", at)
	end
end

function steps.Raid()
	if captain then
		line("Strike the captain down before dawn")
	else
		line("The captain comes in the night " .. State.get("Night") + Raids.left() .. ". Build walls and traps")
	end
end

function steps.Forge()
	if OldForge.isBurning() or needsFire(C.Forge.FireLevel) then
		return
	end
	local missing = OldForge.missing()
	if missing.Iron == 0 then
		line("Bring " .. missing.Coal .. " coal to the Old Forge", FORGE)
	elseif missing.Coal == 0 then
		line("Bring " .. missing.Iron .. " iron to the Old Forge", FORGE)
	else
		line("Bring " .. missing.Coal .. " coal and " .. missing.Iron .. " iron to the Old Forge", FORGE)
	end
end

function steps.Bell()
	local state = State.get("CryptState")
	if state == "Collapse" then
		return -- Crown.bellFell
	elseif state == "Locked" and needsFire(2) then
		return
	elseif state == "Locked" and sigils() < Config.Catacombs.Sigils then
		line("Take the sigils from the raiders at the Old Shrine", SHRINE)
	elseif state == "Locked" and not needsFire(Config.Catacombs.FireLevel) then
		line("Break the seal at the Graveyard", GRAVES)
	elseif state ~= "Locked" then
		line("Beat the Bellwarden in the catacombs", GRAVES)
	end
end

function steps.Blood()
	if moonCalled then
		line(State.isNight() and "Live until dawn" or "Tonight the moon turns red. Get ready")
	elseif not needsFire(C.Altar.FireLevel) then
		local pelts, meat = left("Pelt"), left("RawMeat")
		if meat + pelts == 1 then
			line(pelts == 1 and "One more pelt for the altar of the Old Shrine" or "One more raw meat for the altar of the Old Shrine", SHRINE)
		elseif meat == 0 then
			line("Lay " .. pelts .. " pelts on the altar of the Old Shrine", SHRINE)
		elseif pelts == 0 then
			line("Lay " .. meat .. " raw meat on the altar of the Old Shrine", SHRINE)
		else
			line("Lay " .. pelts .. " pelts and " .. meat .. " raw meat on the altar of the Old Shrine", SHRINE)
		end
	end
end

function steps.King()
	if Hall.wasOpened() then
		line(Hall.isOpen() and "Enter the King's Hall together" or "The King's Gate opens again at dawn", GATE)
	elseif not needsFire(C.Hall.FireLevel) then
		line("Lay the five shards on the King's Gate", GATE)
	end
end

-- Winning ---------------------------------------------------------------------------------------

-- Everyone who is in the run, also those who lie somewhere. Nobody is cheated of it by falling
local function present()
	local list = {}
	for _, player in State.playing() do
		if player:GetAttribute("Status") ~= "Dead" then
			table.insert(list, player)
		end
	end
	return list
end

local function counts()
	return not Records.spoiled() or RunService:IsStudio()
end

-- wait: seconds until the player sees it, when other words are on the screen
local function giveShard(player, id, at, wait)
	local new, count = Profile.addShard(player, id)
	if new then
		got[player] = id
	end
	task.delay(wait or 0, function()
		if player.Parent and State.isRunning() then
			State.remotes.Crown:FireClient(player, "Shard", { Id = id, At = at, New = new, Count = count })
		end
	end)
end

-- A way home for whoever has what they came for
local function sendWagon()
	if wagon or not State.isRunning() then
		return
	end
	local spot
	for _, try in { { -13, 31 }, { 13, 31 }, { -30, 6 }, { 30, 8 }, { -12, -30 }, { 0, 38 } } do
		local at = Items.groundAt(try[1], try[2])
		local free = at.Y < 4
		for _, piece in workspace.Built:GetChildren() do
			free = free and State.flatDistance(piece:GetPivot().Position, at) > 8
		end
		if free then
			spot = at
			break
		end
	end
	spot = spot or Items.groundAt(-13, 31)
	wagon = require(script.Parent.CrownKits).wagon(workspace.World, CFrame.lookAt(spot, Vector3.new(spot.X * 2, spot.Y, spot.Z * 2)))
	wagon.Model.Name = "HomeWagon"
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Ride home with your shard"
	prompt.ObjectText = "Wagon"
	prompt.HoldDuration = 1.5
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = wagon.Prompt
	CollectionService:AddTag(prompt, "BuiltPrompt")
	prompt.Triggered:Connect(function(player)
		if State.isAlive(player) then
			Crown.onRide(player)
		end
	end)
	State.fx("creak", spot)
	line("A wagon waits by the fire. Ride home, or stay and hold out", spot)
	State.set("CrownBeat", State.get("CrownBeat") + 1)
end

-- What they came for is theirs. at: where the shard appears
function Crown.win(at, wait)
	if won or aim == "" then
		return
	end
	won = true
	State.set("CrownWon", true)
	line("")
	State.fx("crownBreak", at)
	if not counts() then
		State.notify("An admin changed this run, so nobody gets the shard", "info")
		return
	end
	for _, player in present() do
		giveShard(player, aim, at, wait)
	end
	task.delay(9 + (wait or 0), function()
		if won and State.isRunning() then
			sendWagon()
		end
	end)
end

-- The King lies in his hall. at: over his throne
local function crownWon(people, at, front)
	won = true
	State.set("CrownWon", true)
	line("")
	State.fx("crownBreak", at)
	for _, player in people do
		State.remotes.Crown:FireClient(player, "Victory", { At = at, Front = front, Seconds = C.Hall.Seconds })
	end
	State.notify("The Hollow King has fallen. The crown is whole!", "good")
	if not counts() then
		return
	end
	local all = present()
	for _, player in people do -- also who fell in there
		if not table.find(all, player) then
			table.insert(all, player)
		end
	end
	for _, player in all do
		if firstMissing(player) == "King" then
			Profile.winCrown(player)
			got[player] = "King"
		else -- who came along to help takes home what they lack
			local id = firstMissing(player)
			if id and Profile.addShard(player, id) then
				got[player] = id
			end
		end
	end
end

function Crown.isOver()
	return (Hall.sinceWon() or 0) >= C.Hall.Seconds
end

-- What the card at the end shows
function Crown.card(player)
	local own = Profile.shards(player) or {}
	local list = {}
	for _, info in C.List do
		if own[info.Id] then
			table.insert(list, info.Id)
		end
	end
	if aim == "" and #list == 0 then
		return nil
	end
	local text = State.get("CrownText")
	return {
		Won = got[player] == "King",
		KingFell = Hall.sinceWon() ~= nil,
		Crowns = Profile.crowns(player),
		Shards = list,
		Got = got[player] ~= "King" and got[player] or nil,
		Aim = aim,
		Missing = not won and text ~= "" and text or nil,
	}
end

-- The captain of the raid ------------------------------------------------------------------------

local function dropCaptain()
	if captain then
		captain.Shard:Destroy()
		captain = nil
	end
end

function Crown.wantsCaptain()
	return aim == "Raid" and not won
end

function Crown.sendCaptain()
	if not Crown.wantsCaptain() then
		return
	end
	dropCaptain()
	local friends = math.max(#State.playing() - 1, 0)
	local health = C.Raid.Captain[1] + C.Raid.Captain[2] * friends
	local angle = math.random() * math.pi * 2
	local reach = math.max(112, State.get("SafeRadius") + 12)
	local enemy = Enemies.spawnHunter("Orc", Items.groundAt(math.cos(angle) * reach, math.sin(angle) * reach), health / Config.Enemies.Orc.Health)
	if not enemy then
		return
	end
	-- The shard hangs over his head
	local shard = CrownLook.shard("Raid", 0.9)
	shard:PivotTo(enemy.Root.CFrame * CFrame.new(0, 6.4, 0))
	for _, part in shard:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = enemy.Root, part
			weld.Parent = part
		end
	end
	shard.Parent = enemy.Model
	captain = { Model = enemy.Model, Root = enemy.Root, Shard = shard }
	State.notify("Their captain carries a shard. Strike him down before dawn!", "danger")
end

local function stepCaptain()
	if not captain then
		return
	elseif captain.Model:GetAttribute("Dead") then
		local at = captain.Root.Position
		dropCaptain()
		Crown.win(at)
	elseif not Enemies.stands(captain.Model) then -- gone with the dawn, or an admin's clear
		dropCaptain()
	end
end

-- The altar ------------------------------------------------------------------------------------------

local function labelAltar()
	altar.Enabled = not moonCalled
	altar:SetAttribute("Idle", moonCalled) -- the clients switch prompts too
	altar.ActionText = State.get("BeaconLevel") < C.Altar.FireLevel and "Asleep until the fire is level " .. C.Altar.FireLevel
		or left("Pelt") + left("RawMeat") <= 1 and "Call the Blood Moon"
		or "Call the Blood Moon: " .. left("Pelt") .. " pelts, " .. left("RawMeat") .. " raw meat"
end

local function callMoon(who)
	moonCalled = true
	local night = State.get("Night") + (State.isNight() and 2 or 1)
	while Specials.of(night) do
		night += 1
	end
	Specials.force("Blood", night, C.Blood)
	if not State.isNight() then
		Specials.announce()
	end
	State.fx("redHowl", SHRINE)
	State.notify(who .. (State.isNight() and " called the Blood Moon. It rises in the next night" or " called the Blood Moon. Tonight it rises. Mend your walls"), "danger")
	labelAltar()
end

local function offer(player)
	if not State.isAlive(player) or not State.isRunning() or moonCalled then
		return
	elseif State.get("BeaconLevel") < C.Altar.FireLevel then
		State.notify("The altar sleeps until your fire is level " .. C.Altar.FireLevel, "info", player)
		return
	end
	local given = 0
	for id in C.Altar.Cost do
		local taken = left(id) > 0 and Items.take(player, id, left(id)) or 0
		offered[id] = (offered[id] or 0) + taken
		given += taken
	end
	if left("Pelt") + left("RawMeat") == 0 then
		callMoon(player.DisplayName)
	elseif given > 0 then
		State.fx("place", SHRINE)
		State.notify("The altar still wants " .. left("Pelt") .. " pelts and " .. left("RawMeat") .. " raw meat", "info")
	else
		State.notify("Bring " .. left("Pelt") .. " pelts and " .. left("RawMeat") .. " raw meat in your bag", "info", player)
	end
	labelAltar()
end

-- After a night that somebody called
Specials.onForcedEnd = function(outlived)
	moonCalled, offered = false, {}
	labelAltar()
	if aim ~= "Blood" or won then
		return
	elseif outlived then
		Crown.win(Vector3.new(0, 9, 12), 4.5) -- the words of the dawn come first
	else
		State.notify("The moon saw nobody above the ground. Call it again", "danger")
	end
end

-- Raiders with sigils at the shrine, so that the seal of the catacombs can be paid -----------------------

local function sendGuards()
	if aim ~= "Bell" or won or State.get("CryptState") ~= "Locked" or sigils() >= Config.Catacombs.Sigils then
		return
	end
	for _, player in State.alivePlayers() do
		if State.flatDistance(State.rootOf(player).Position, SHRINE) < 80 then
			return -- not out of thin air
		end
	end
	for i = Enemies.campers("CrownShrine") + 1, C.Bell.Guards do
		Enemies.spawnSquatter("Oathbroken", Items.groundAt(SHRINE.X + i * 7 - 10, SHRINE.Z + 7), "CrownShrine")
	end
end

-- Run ---------------------------------------------------------------------------------------------------

local lastState = nil

function Crown.step(dt)
	if Hall.isBusy() or Hall.isOpen() or aim == "King" then
		Hall.step()
	end
	OldForge.step(dt)
	stepCaptain()
	local crypt = State.get("CryptState")
	if crypt == "Collapse" and lastState ~= "Collapse" and aim == "Bell" and not won then
		local root
		for _, player in State.playing() do
			root = root or player:GetAttribute("Below") and State.rootOf(player)
		end
		Crown.win(root and root.Position + Vector3.new(0, 4, 0) or GRAVES + Vector3.new(0, 8, 0))
	end
	lastState = crypt
	if aim ~= "" and not won then
		steps[aim]()
	end
end

function Crown.dawn()
	if captain then
		dropCaptain()
	end
	if aim == "Raid" and won then
		Raids.set(Raids.every())
	elseif aim == "Raid" and Raids.earlyIsOver() then
		Raids.set(Raids.every(), State.get("Night") + C.Raid.Again)
		State.notify("The captain got away with the shard. He comes again in " .. C.Raid.Again .. " nights", "danger")
	end
	sendGuards()
	State.set("CrownBeat", State.get("CrownBeat") + 1)
end

function Crown.nightSeconds(raid)
	return Config.NightSeconds + State.rules.Night + (raid and Crown.wantsCaptain() and C.Raid.Seconds or 0)
end

-- After everything else has been reset
function Crown.reset()
	won, moonCalled, lastState = false, false, nil
	table.clear(got)
	table.clear(offered)
	dropCaptain()
	if wagon then
		wagon.Model:Destroy()
		wagon = nil
	end
	State.set("CrownAim", aim)
	State.set("CrownWon", false)
	OldForge.reset()
	Hall.reset()
	labelAltar()
	line("")
	sendGuards()
	if aim ~= "" then
		local info = infos[aim]
		task.delay(2.5, function()
			if State.get("CrownAim") == info.Id and State.isRunning() then
				State.remotes.Crown:FireAllClients("Begin", { Id = info.Id, Name = info.Name, Task = info.Task, Rule = newRule })
			end
		end)
	end
end

-- Only one pelt is missing
function Crown.fillAltar()
	offered = { Pelt = C.Altar.Cost.Pelt - 1, RawMeat = C.Altar.Cost.RawMeat }
	labelAltar()
end

function Crown.altarFront()
	return Items.groundAt(SHRINE.X, SHRINE.Z - 1) + Vector3.new(0, 3.2, 0)
end

-- For admins and tests. Returns whether it is known
function Crown.setAim(id)
	for _, info in C.List do
		if string.lower(info.Id) == string.lower(id) then
			dropCaptain()
			aim, won = info.Id, false
			State.set("CrownAim", aim)
			State.set("CrownWon", false)
			setRules()
			sendGuards()
			return true
		end
	end
	return false
end

function Crown.setup()
	OldForge.onDone = function(at)
		if aim == "Forge" and not won then
			Crown.win(at)
		else
			State.notify("The old forge is white hot. Good steel lies in front of it", "good")
			for id, amount in C.Forge.Loot do
				Items.drop(id, at + (Vector3.zero - FORGE).Unit * 7, amount)
			end
		end
	end
	Hall.onWon = crownWon
	Hall.mayOpen = function(player)
		if aim ~= "King" then
			return false, "Only a ride for the Hollow Crown opens this gate. Pick it on the wagon"
		elseif firstMissing(player) ~= "King" and not RunService:IsStudio() then
			return false, "Only someone who holds all five shards can open this gate"
		end
		return true
	end
	altar = Instance.new("ProximityPrompt")
	altar.ObjectText = "Altar"
	altar.HoldDuration = 1
	altar.MaxActivationDistance = 11
	altar.RequiresLineOfSight = false
	altar.Parent = workspace.World.Shrine:WaitForChild("AltarTop")
	CollectionService:AddTag(altar, "BuiltPrompt")
	altar.Triggered:Connect(offer)
	State.run:GetAttributeChangedSignal("BeaconLevel"):Connect(labelAltar)
	OldForge.setup()
	Hall.setup()
	labelAltar()
	Players.PlayerRemoving:Connect(function(player)
		got[player] = nil
	end)
end

return Crown
