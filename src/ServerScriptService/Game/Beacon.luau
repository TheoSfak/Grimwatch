-- The Beacon: levels, safe light, vows, cooking and torch stakes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Models = require(script.Parent.Models)
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))

local Beacon = {}

local lights = {} -- { Model, Position, Radius }
local vowVotes = {}
local pendingVows = {}
local model, flame, glow, fire

-- Is this position inside protective light?
function Beacon.isSafe(position)
	if State.flatDistance(position, Vector3.zero) <= State.get("SafeRadius") then
		return true
	end
	for _, light in lights do
		if light.Model.Parent and State.flatDistance(position, light.Position) <= light.Radius and math.abs(light.Position.Y - position.Y) < 200 then
			return true
		end
	end
	-- Whoever wears the Sun Crown carries light
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Own_SunCrown") and State.isAlive(player) and State.flatDistance(position, State.rootOf(player).Position) <= Config.SunCrown.Radius then
			return true
		end
	end
	return false
end

local function updateLook()
	-- Every level makes the fire visibly bigger
	local level = State.get("BeaconLevel")
	fire.Size = 7 + 3.6 * level
	fire.Heat = 12 + level * 2
	glow.Range = math.min(36 + 6 * level, 60)
	-- Softer by day, so it does not flood the courtyard
	glow.Brightness = (2.2 + 0.2 * level) * (State.isNight() and 0.6 or 0.3)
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
		State.mods.Feed *= 1.4
	elseif vow.Id == "HeavyCleave" then
		State.mods.ExtraLogs += 1
	elseif vow.Id == "IronBlood" then
		State.mods.DamageTaken *= 0.75
	elseif vow.Id == "LongLight" then
		State.mods.LanternDrain *= 0.25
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

-- More hands bring more wood, so a bigger team has to feed more
local function teamNeed()
	local settings = Config.Beacon
	return math.min(1 + settings.TeamNeed * math.max(#Players:GetPlayers() - 1, 0), settings.TeamNeedMax)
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

function Beacon.addFuel(amount)
	State.set("BeaconFed", State.get("BeaconFed") + amount * State.mods.Feed / teamNeed())
	State.fx("feed", flame.Position)
	updateLevel()
	updateLook()
end

-- At once to this level (admins)
function Beacon.raise(level)
	State.set("BeaconFed", math.max(State.get("BeaconFed"), Config.Beacon.Levels[level].Fed))
	updateLevel()
	updateLook()
end

-- Over any fire
function Beacon.roast(player, at)
	local raw = Items.take(player, "RawMeat", math.huge)
	if raw > 0 then
		Items.give(player, "CookedMeat", raw)
		State.notify("Roasted " .. raw .. " meat", "good", player)
		State.fx("cook", at)
	end
	return raw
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
	local raw = Beacon.roast(player, flame.Position)
	if total == 0 then
		if raw == 0 then
			State.notify("Bring logs or coal to feed the Beacon", "info", player)
		end
		return
	end
	Beacon.addFuel(total)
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

-- Sun-tallow candles: the only light that also holds back the Gloom
local candles = {}
function Beacon.lightCandle(position)
	local model = Instance.new("Model")
	model.Name = "Candle"
	local wax = ItemLook.make("Candle")
	wax:PivotTo(CFrame.new(position + Vector3.new(0, 0.8, 0)))
	wax.Parent = model
	local ember = Models.flame(model, "CandleFlame", CFrame.new(position + Vector3.new(0, 1.9, 0)), Config.Candle.Radius + 8, 2.2)
	ember.Size = Vector3.new(0.35, 0.5, 0.35)
	model.Parent = workspace
	Beacon.addLight(model, position, Config.Candle.Radius)
	table.insert(candles, { Model = model, At = position })
	task.delay(Config.Candle.Seconds, function()
		for i, candle in candles do
			if candle.Model == model then
				table.remove(candles, i)
				break
			end
		end
		model:Destroy()
	end)
end

function Beacon.byCandle(position)
	for _, candle in candles do
		if (candle.At - position).Magnitude < Config.Candle.Radius then
			return true
		end
	end
	return false
end

-- A placed light that keeps the King away for as long as its model stands
function Beacon.addLight(model, position, radius)
	table.insert(lights, { Model = model, Position = position, Radius = radius })
end

function Beacon.moveLight(model, position)
	for _, light in lights do
		if light.Model == model then
			light.Position = position
		end
	end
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
	for _, candle in candles do
		candle.Model:Destroy()
	end
	table.clear(candles)
	table.clear(lights)
	table.clear(vowVotes)
	table.clear(pendingVows)
	updateLook()
end

function Beacon.step()
	updateLook()
	for i = #lights, 1, -1 do
		if not lights[i].Model.Parent then
			table.remove(lights, i)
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
