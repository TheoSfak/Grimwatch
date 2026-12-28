-- Shared run state, remotes and small helpers. Everything else builds on this.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Land = require(ReplicatedStorage:WaitForChild("Land"))

local State = {}

local run = Instance.new("Folder")
run.Name = "RunState"
State.run = run

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
State.remotes = {}
for name, class in
	{
		Action = "RemoteEvent",
		Notify = "RemoteEvent",
		RunEnded = "RemoteEvent",
		Stash = "RemoteEvent", -- opens the window of a chest
		CryptFx = "RemoteEvent", -- what the Bellwarden does (CatacombView.client.luau)
		Crown = "RemoteEvent", -- a shard or the crown is won (CrownView.client.luau)
		Fx = "UnreliableRemoteEvent",
	}
do
	local remote = Instance.new(class)
	remote.Name = name
	remote.Parent = remotes
	State.remotes[name] = remote
end

-- Bonuses picked with Beacon Vows
State.mods = {}

-- What a crown that was won before makes harder (Crown.luau). It changes only between two runs
State.rules = { Night = 0, Strong = 1 }

function State.resetRun()
	State.mods = { Feed = 1, ExtraLogs = 0, DamageTaken = 1, LanternDrain = 1, Beast = 1, Stagger = 1, Cold = 1 }
	local first = Config.Beacon.Levels[1]
	local defaults = {
		Phase = "Waiting",
		Night = 0,
		PhaseEndsAt = 0,
		PhaseFor = 0, -- how long this day or night is
		Special = "", -- Blood, King or Long, from the morning before that night until its dawn
		FalseDawn = "", -- Glow while the sky lies, then Dark until the true dawn
		BeaconLevel = 1,
		BeaconFed = 0,
		BeaconNextFed = Config.Beacon.Levels[2].Fed,
		SafeRadius = first.SafeRadius,
		WorldRadius = first.WorldRadius,
		BellOpen = false,
		BellVotes = 0,
		BellNeeded = 1,
		RaidWarning = false,
		Raining = false,
		RainComing = false,
		LastFell = 0,
		LostEndsAt = 0, -- when the run ends because nobody stands. -1: someone is paying
		VowOffer = 0,
		VowEndsAt = 0,
		CourageEnds = 0, -- until then a sigil burns at the Oath Banner
		TableLevel = 1,
		NightsPerDawn = 1,
		HomeLevel = 0, -- how far the house has been built. It stays when the house is moved
		HomeStands = false,
		HomeBandages = 0,
		RaidGate = 0, -- the side from which the next raid comes
		SmeltOre = "", -- what melts in the smithy, until when, and how many wait behind it
		SmeltEnds = 0,
		SmeltFor = 1,
		SmeltWaiting = 0,
		Strikes = 0,
		AgainAt = 0, -- when the next run starts, 0 while nobody has pressed "Play again"
		AgainCount = 0,
		Toasted = false, -- the feast table has been used today
	}
	for index in Config.Children do
		defaults["Child" .. index] = "Hidden"
	end
	defaults.CryptState = "Locked" -- Locked, Ready, Open, Boss, Collapse, Closed
	defaults.CryptOpens = 0 -- night
	defaults.CryptRoom = ""
	defaults.CryptLeft = 0
	defaults.CryptEndsAt = 0
	defaults.CrownAim = "" -- which shard this run looks for (Config.Crown.List)
	defaults.CrownText = "" -- what to do next, and where: CrownX, CrownZ
	defaults.CrownBeat = 0
	defaults.CrownWon = false
	defaults.ForgeState = "" -- or Burning
	defaults.ForgeHeat = 0
	defaults.ForgeHeld = false
	defaults.HallState = "" -- Closing, Fight, Won
	defaults.HallClosesAt = 0
	for region in Land.Stones do
		defaults["Stone" .. region] = false
	end
	for _, recipe in Config.Recipes do
		if recipe.Max then
			defaults["Built_" .. recipe.Id] = 0
		end
	end
	for name, value in defaults do
		run:SetAttribute(name, value)
	end
	for _, id in Config.StockItems do
		run:SetAttribute("Stock_" .. id, 0)
	end
end

function State.get(name)
	return run:GetAttribute(name)
end

function State.set(name, value)
	run:SetAttribute(name, value)
end

-- Is this child safe at the keep?
function State.isHome(index)
	return run:GetAttribute("Child" .. index) == "Safe"
end

function State.isNight()
	return run:GetAttribute("Phase") == "Night"
end

function State.isRunning()
	local phase = run:GetAttribute("Phase")
	return phase == "Day" or phase == "Night"
end

-- Paid from the own bag first and then from the shared stockpile, or not at all. Never from a
-- friend's bag. stockOnly: what the smithy melts lies in the stockpile
function State.pay(player, cost, stockOnly)
	for item, amount in cost do
		local own = stockOnly and 0 or player:GetAttribute("Inv_" .. item) or 0
		if State.get("Stock_" .. item) + own < amount then
			State.notify((stockOnly and "The stockpile is short on " or "You need more: ") .. Config.Items[item].Name, "danger", player)
			return false
		end
	end
	for item, amount in cost do
		if not stockOnly then
			amount -= State.takeFromBag(player, item, amount)
		end
		if amount > 0 then
			State.set("Stock_" .. item, State.get("Stock_" .. item) - amount)
		end
	end
	return true
end

-- Everyone who plays this run. Whoever still looks at the card of the last one does not count
function State.playing()
	local list = {}
	for _, player in Players:GetPlayers() do
		if not player:GetAttribute("AtCard") then
			table.insert(list, player)
		end
	end
	return list
end

function State.notify(text, kind, player)
	if player then
		State.remotes.Notify:FireClient(player, text, kind or "info")
	else
		State.remotes.Notify:FireAllClients(text, kind or "info")
	end
end

-- extra: a direction or an end point, for shots
function State.fx(name, position, extra)
	State.remotes.Fx:FireAllClients(name, position, extra)
end

function State.rootOf(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

function State.isAlive(player)
	return player:GetAttribute("Status") == "Alive" and State.rootOf(player) ~= nil
end

-- Sends the land around a far place before someone is moved there, so that they do not fall through it
function State.load(player, position)
	if workspace.StreamingEnabled then
		task.spawn(pcall, player.RequestStreamAroundAsync, player, position, 5)
	end
end

-- The one place that decides how fast someone walks
function State.updateSpeed(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local speed = (player:GetAttribute("Carrying") or 0) > 0 and Config.CarrySpeed or Config.WalkSpeed
	if player:GetAttribute("Sprinting") and (player:GetAttribute("Carrying") or 0) == 0 then
		speed = Config.Sprint.Speed
	end
	if player:GetAttribute("Swift") then
		speed *= Config.Swift.Boost
	end
	if (player:GetAttribute("Cold") or 0) >= Config.Cold.Slow then
		speed *= Config.Cold.SlowBy
	end
	if player:GetAttribute("Mired") then
		speed *= Config.Bog
	end
	if player:GetAttribute("Webbed") then
		speed *= Config.Web.Slow
	end
	if player:GetAttribute("Order") == "Shieldbearer" then
		speed *= Config.Order.Walk
	elseif player:GetAttribute("Order") == "Outrider" and player:GetAttribute("Sprinting") and (player:GetAttribute("Carrying") or 0) == 0 then
		speed *= Config.Order.Run
	end
	speed *= player:GetAttribute("AdminSpeed") or 1
	local stuck = player:GetAttribute("Status") == "Downed" or player:GetAttribute("Held")
	humanoid.WalkSpeed = stuck and 0 or speed
	humanoid.JumpHeight = stuck and 0 or 7.2
end

function State.alivePlayers()
	local list = {}
	for _, player in Players:GetPlayers() do
		if State.isAlive(player) then
			table.insert(list, player)
		end
	end
	return list
end

-- How often everything that hunts has got stronger
function State.tier()
	return run:GetAttribute("Night") // Config.Harder.Every
end

function State.brave()
	return workspace:GetServerTimeNow() < run:GetAttribute("CourageEnds")
end

-- Smoke: nothing finds a player who stands in it
local clouds = {}
function State.cloud(position, radius, seconds)
	table.insert(clouds, { At = position, Radius = radius, Until = os.clock() + seconds })
end

State.INDOORS = 400 -- the rooms of the house float higher than this above the land

State.CRYPT = 850 -- and the catacombs higher still
function State.isBelow(position)
	return position.Y > State.CRYPT
end
function State.isInside(position) -- in the house
	return position.Y > State.INDOORS and position.Y < State.CRYPT
end

function State.isHidden(position)
	if position.Y > State.INDOORS then
		return true
	end
	for i = #clouds, 1, -1 do
		local cloud = clouds[i]
		if os.clock() > cloud.Until then
			table.remove(clouds, i)
		elseif State.flatDistance(cloud.At, position) < cloud.Radius then
			return true
		end
	end
	return false
end

function State.flatDistance(a, b)
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

State.resetRun()
run.Parent = ReplicatedStorage
remotes.Parent = ReplicatedStorage

return State
