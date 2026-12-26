-- The Beacon: fuel, levels, safe light, vows, cooking and torch stakes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Models = require(script.Parent.Models)

local Beacon = {}

local torches = {} -- { Part, Position, Expires }
local vowVotes = {}
local pendingVows = {}
local warnedLow = false
local model, flame, glow, fire

function Beacon.isLit()
	return State.get("BeaconFuel") > 0
end

-- Is this position inside protective light?
function Beacon.isSafe(position)
	if Beacon.isLit() and State.flatDistance(position, Vector3.zero) <= State.get("SafeRadius") then
		return true
	end
	for _, torch in torches do
		if State.flatDistance(position, torch.Position) <= Config.TorchStake.Radius then
			return true
		end
	end
	return false
end

local function updateLook()
	local ratio = State.get("BeaconFuel") / Config.Beacon.MaxFuel
	local lit = ratio > 0
	model.Coals.Material = lit and Enum.Material.CrackedLava or Enum.Material.Slate
	model.Coals.Color = lit and Color3.fromRGB(226, 92, 30) or Color3.fromRGB(40, 36, 36)
	fire.Enabled = lit
	-- Every level makes the fire visibly bigger
	local level = State.get("BeaconLevel")
	fire.Size = 5 + (7 + 2.5 * level) * ratio
	fire.Heat = 12 + level * 2
	glow.Enabled = lit
	-- Softer by day, so it does not flood the courtyard
	local strength = State.isNight() and 0.6 or 0.3
	glow.Range = 30 + (18 + 7 * level) * ratio
	glow.Brightness = (1.2 + 2.2 * ratio) * strength
end

local function setFuel(value)
	local before = State.get("BeaconFuel")
	local after = math.clamp(value, 0, Config.Beacon.MaxFuel)
	State.set("BeaconFuel", after)
	if before > 0 and after <= 0 then
		State.notify("The Beacon has gone out!", "danger")
		State.fx("beaconOut", flame.Position)
	elseif before <= 0 and after > 0 then
		State.notify("The Beacon burns again", "good")
	end
	if after < 25 and not warnedLow then
		warnedLow = true
		if after > 0 then
			State.notify("The Beacon is burning low", "danger")
		end
	elseif after > 40 then
		warnedLow = false
	end
	updateLook()
end

function Beacon.damage(amount)
	setFuel(State.get("BeaconFuel") - amount)
	State.fx("beaconHit", flame.Position)
end

local function offerNextVow()
	if State.get("VowOffer") ~= 0 or #pendingVows == 0 then
		return
	end
	table.clear(vowVotes)
	State.set("VowEndsAt", workspace:GetServerTimeNow() + Config.VowSeconds)
	State.set("VowOffer", table.remove(pendingVows, 1))
end

local function applyVow(offer, choice)
	local vow = Config.Vows[offer][choice]
	if vow.Id == "DeepRoots" then
		State.mods.Burn *= 0.75
	elseif vow.Id == "HeavyCleave" then
		State.mods.ExtraLogs += 1
	elseif vow.Id == "IronBlood" then
		State.mods.DamageTaken *= 0.75
	elseif vow.Id == "LongLight" then
		State.mods.LanternDrain *= 0.5
	end
	State.notify("Vow sworn: " .. vow.Name, "good")
end

local function resolveVow()
	local offer = State.get("VowOffer")
	local tally = { 0, 0 }
	for player, choice in vowVotes do
		if player.Parent then
			tally[choice] += 1
		end
	end
	local choice = tally[1] >= tally[2] and 1 or 2
	if tally[1] == tally[2] then
		choice = math.random(1, 2)
	end
	State.set("VowOffer", 0)
	applyVow(offer, choice)
end

function Beacon.vote(player, choice)
	if State.get("VowOffer") == 0 or (choice ~= 1 and choice ~= 2) or vowVotes[player] then
		return
	end
	vowVotes[player] = choice
end

-- More hands bring more wood, so a bigger team has a hungrier fire
local function teamBurn()
	local settings = Config.Beacon
	return math.min(1 + settings.TeamBurn * math.max(#Players:GetPlayers() - 1, 0), settings.TeamBurnMax)
end

local function updateLevel()
	local fed = State.get("BeaconFed")
	local level = State.get("BeaconLevel")
	local levels = Config.Beacon.Levels
	while levels[level + 1] and fed >= levels[level + 1].Fed do
		level += 1
		State.set("BeaconLevel", level)
		State.set("SafeRadius", levels[level].SafeRadius)
		State.set("WorldRadius", levels[level].WorldRadius)
		State.notify("The Beacon grows. Its light reaches further!", "good")
		State.fx("levelUp", flame.Position)
		if Config.Vows[level - 1] then
			table.insert(pendingVows, level - 1)
		end
	end
	State.set("BeaconNextFed", levels[level + 1] and levels[level + 1].Fed or 0)
end

local function feed(player)
	if not State.isAlive(player) or not State.isRunning() then
		return
	end
	local total = 0
	for id, value in Config.Fuel do
		total += Items.take(player, id, math.huge) * value
	end
	-- Meat roasts over the same fire
	local raw = (Beacon.isLit() or total > 0) and Items.take(player, "RawMeat", math.huge) or 0
	if raw > 0 then
		Items.give(player, "CookedMeat", raw)
		State.notify("Roasted " .. raw .. " meat", "good", player)
		State.fx("cook", flame.Position)
	end
	if total == 0 then
		if raw == 0 then
			State.notify("Bring logs or coal to feed the Beacon", "info", player)
		end
		return
	end
	State.set("BeaconFed", State.get("BeaconFed") + total / teamBurn())
	setFuel(State.get("BeaconFuel") + total)
	State.fx("feed", flame.Position)
	updateLevel()
end

local function cook(player)
	if not State.isAlive(player) or not State.isRunning() then
		return
	end
	local pots = Items.count(player, "Turnip")
	pots = math.min(pots, Items.count(player, "RawMeat") + Items.count(player, "CookedMeat"))
	if pots == 0 then
		State.notify("Stew needs one meat and one turnip", "info", player)
		return
	end
	Items.take(player, "Turnip", pots)
	local raw = Items.take(player, "RawMeat", pots)
	Items.take(player, "CookedMeat", pots - raw)
	Items.give(player, "Stew", pots)
	State.notify("Cooked " .. pots .. " stew", "good", player)
	State.fx("cook", workspace.World.Cauldron.CookCore.Position)
end

function Beacon.addTorch(position)
	local pole = Instance.new("Part")
	pole.Name = "TorchStake"
	pole.Size = Vector3.new(0.5, 5, 0.5)
	pole.Color = Color3.fromRGB(92, 64, 42)
	pole.Material = Enum.Material.Wood
	pole.Anchored = true
	pole.CanCollide = false
	pole.CFrame = CFrame.new(position + Vector3.new(0, 2.5, 0))
	Models.flame(pole, "Head", pole.CFrame * CFrame.new(0, 2.8, 0), Config.TorchStake.Radius + 8, 2)
	pole.Parent = workspace
	table.insert(torches, { Part = pole, Position = position, Expires = os.clock() + Config.TorchStake.Seconds })
end

local function prompt(part, action, object, hold, callback)
	local instance = Instance.new("ProximityPrompt")
	instance.ActionText = action
	instance.ObjectText = object
	instance.HoldDuration = hold
	instance.MaxActivationDistance = 13
	instance.RequiresLineOfSight = false
	instance.Triggered:Connect(callback)
	instance.Parent = part
	return instance
end

function Beacon.setup()
	model = workspace.World.Beacon
	flame = model.Flame
	glow = flame.Glow
	fire = flame.Fire
	prompt(model.Bowl, "Feed / roast meat", "Beacon", 0.3, feed)
	prompt(workspace.World.Cauldron.CookCore, "Cook stew", "Cook Pot", 0.8, cook)
end

function Beacon.reset()
	for _, torch in torches do
		torch.Part:Destroy()
	end
	table.clear(torches)
	table.clear(vowVotes)
	table.clear(pendingVows)
	warnedLow = false
	updateLook()
end

function Beacon.step(dt)
	local rate = Config.Beacon.DrainDay
	if State.isNight() then
		rate = Config.Beacon.DrainNight * (1 + Config.Beacon.NightGrowth * State.get("Night"))
	end
	rate *= State.mods.Burn * teamBurn()
	if State.get("Squire") == "Safe" then
		rate *= 0.9 -- he tends the fire
	end
	if Beacon.isLit() then
		setFuel(State.get("BeaconFuel") - rate * dt)
	end

	for i = #torches, 1, -1 do
		if os.clock() > torches[i].Expires then
			torches[i].Part:Destroy()
			table.remove(torches, i)
		end
	end

	if State.get("VowOffer") ~= 0 then
		local votes = 0
		for player in vowVotes do
			if player.Parent then
				votes += 1
			end
		end
		if workspace:GetServerTimeNow() >= State.get("VowEndsAt") or votes >= #Players:GetPlayers() then
			resolveVow()
		end
	else
		offerNextVow()
	end
end

return Beacon
