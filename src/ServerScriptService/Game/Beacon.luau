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
local grewAt = -1000 -- os.clock() of the last new level
local feeding = {} -- player -> true while they hold the button
local model, flame, glow, fire

-- Is this position inside protective light?
-- reach: how far the big fire counts, if not as far as its light
function Beacon.isSafe(position, reach)
	if State.flatDistance(position, Vector3.zero) <= math.min(State.get("SafeRadius"), reach or math.huge) then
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

-- The fireplace itself grows with the fire: the whole brazier gets bigger, and every level
-- adds something of its own. Level 1 is a plain bowl, level 6 a great altar of fire.
local SIZE = { 0.8, 0.9, 1, 1.12, 1.24, 1.38 } -- of the brazier that stands in the saved place
local STONE = Color3.fromRGB(98, 98, 106)
local STONE_DARK = Color3.fromRGB(70, 70, 78)
local IRON = Color3.fromRGB(52, 52, 58)
local GOLD = Color3.fromRGB(214, 168, 72)
local RUNE = Color3.fromRGB(255, 140, 50)
local base = {} -- part -> { Size, CFrame } of level 3, as built by WorldBuilder
local middle = Vector3.zero -- on the ground under the fire: what everything grows from
local shown -- the level that the fireplace looks like

local function piece(folder, name, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = folder
	return part
end

-- count places in a circle, facing the middle. The first is turned by "from"
local function around(count, radius, from, make)
	for i = 1, count do
		make(CFrame.new(middle) * CFrame.Angles(0, from + i / count * math.pi * 2, 0) * CFrame.new(0, 0, radius), i)
	end
end

local function decorate(level, s)
	local old = model:FindFirstChild("Look")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Look"
	if level >= 2 then -- a ring of hearth stones
		around(14, 7.4 * s, 0, function(at, i)
			local high = i % 2 == 0 and 1.3 or 1
			piece(folder, "HearthStone", Vector3.new(2.2, high, 1.4) * s, at * CFrame.new(0, high * s / 2, 0), STONE, Enum.Material.Cobblestone)
		end)
	end
	-- The four corners lie between the gates, so the paths stay free
	if level >= 3 and level < 6 then -- iron torches, taller from level 5
		local high = level >= 5 and 8 or 5
		around(4, 8.8 * s, math.pi / 4, function(at)
			piece(folder, "Post", Vector3.new(0.6, high, 0.6), at * CFrame.new(0, high / 2, 0), IRON, Enum.Material.Metal)
			piece(folder, "Cup", Vector3.new(1.5, 0.6, 1.5), at * CFrame.new(0, high, 0), IRON, Enum.Material.Metal)
			Models.flame(folder, "PostFlame", at * CFrame.new(0, high + 0.6, 0), 14, 0.8)
		end)
	end
	if level >= 4 then -- iron claws that hold the bowl
		around(6, 4.9 * s, 0, function(at)
			piece(folder, "Claw", Vector3.new(0.45, 6, 0.45) * s, at * CFrame.new(0, 7.6 * s, 0) * CFrame.Angles(math.rad(14), 0, 0), IRON, Enum.Material.Metal)
		end)
	end
	if level >= 5 then -- a golden crown around the rim
		around(12, 4.7 * s, math.pi / 12, function(at, i)
			local high = i % 2 == 0 and 2.2 or 1.3
			piece(folder, "Spike", Vector3.new(0.45, high, 0.45) * s, at * CFrame.new(0, (9.4 + high / 2) * s, 0), GOLD, Enum.Material.Metal)
		end)
	end
	if level >= 6 then -- four standing stones with burning runes
		around(4, 8.8 * s, math.pi / 4, function(at)
			piece(folder, "Plinth", Vector3.new(3, 1.2, 3), at * CFrame.new(0, 0.6, 0), STONE_DARK, Enum.Material.Slate)
			piece(folder, "Obelisk", Vector3.new(1.8, 13, 1.8), at * CFrame.new(0, 7.7, 0), STONE_DARK, Enum.Material.Slate).CanCollide = true
			piece(folder, "Rune", Vector3.new(0.4, 8, 0.15), at * CFrame.new(0, 7.5, -0.95), RUNE, Enum.Material.Neon)
			piece(folder, "Cap", Vector3.new(2.6, 0.7, 2.6), at * CFrame.new(0, 14.5, 0), GOLD, Enum.Material.Metal)
			Models.flame(folder, "ObeliskFlame", at * CFrame.new(0, 15.3, 0), 24, 1.2)
		end)
	end
	folder.Parent = model
end

local function shape(level)
	if shown == level then
		return
	end
	shown = level
	local s = SIZE[level] or SIZE[#SIZE]
	for part, was in base do
		part.Size = was.Size * s
		part.CFrame = was.CFrame.Rotation + middle + (was.CFrame.Position - middle) * s
	end
	decorate(level, s)
end

local function updateLook()
	-- Every level makes the fire visibly bigger
	local level = State.get("BeaconLevel")
	shape(level)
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
	-- Never in the first day, and never at night: there is enough to look at then
	local left = State.get("PhaseEndsAt") - workspace:GetServerTimeNow()
	local early = left > Config.DaySeconds - 6 -- the word "Dawn" is still on the screen
	if State.get("Phase") ~= "Day" or State.get("Night") < 1 or early or left < Config.VowSeconds or os.clock() - grewAt < Config.VowCalm then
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
	return math.min(1 + settings.TeamNeed * math.max(#State.playing() - 1, 0), settings.TeamNeedMax)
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
		grewAt = os.clock()
		State.notify("The fire grows. Its light reaches further!", "good")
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
	-- Meat roasts over the same fire. That is a press of its own, so that no wood goes with it
	if Beacon.roast(player, flame.Position) > 0 then
		return
	end
	-- One log for a press, more while the button is held. It stops before the coal and at a new level
	local id
	for _, fuel in Config.FuelOrder do
		id = id or Items.count(player, fuel) > 0 and fuel or nil
	end
	if not id then
		State.notify("Bring logs or coal to feed the fire", "info", player)
		return
	end
	local level = State.get("BeaconLevel")
	feeding[player] = true
	local pause = 0.4 -- a short press gives one, however slow the finger
	repeat
		Items.take(player, id, 1)
		player:SetAttribute("FedLogs", (player:GetAttribute("FedLogs") or 0) + 1)
		Beacon.addFuel(Config.Fuel[id])
		task.wait(pause)
		pause = Config.FeedSeconds
	until not feeding[player] or Items.count(player, id) == 0 or State.get("BeaconLevel") > level
		or not State.isAlive(player) or not State.isRunning() or State.flatDistance(State.rootOf(player).Position, flame.Position) > 18
	feeding[player] = nil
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

-- Sun-tallow candles: a safe light that can be set down anywhere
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
	middle = Vector3.yAxis * (model.Step.Position.Y - model.Step.Size.X / 2) -- the step lies on its side
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			-- A ball or a cylinder keeps its form, because all sides grow by the same
			base[part] = { Size = part.Size, CFrame = part.CFrame }
		end
	end
	local fireplace = prompt(model.Bowl, "Feed (hold) / roast meat", "Fire", 0, function(player)
		if not feeding[player] then
			feed(player)
		end
	end)
	fireplace.TriggerEnded:Connect(function(player)
		feeding[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		feeding[player] = nil
	end)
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
		if workspace:GetServerTimeNow() >= State.get("VowEndsAt") or votes >= #State.playing() then
			resolveVow()
		end
	else
		offerNextVow()
	end
end

return Beacon
