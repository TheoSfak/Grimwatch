-- The admin commands that change a run. The first one that does takes the run off the boards of
-- the lobby, so nobody gets there with gifts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Beacon = require(script.Parent.Beacon)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Enemies = require(script.Parent.Enemies)
local King = require(script.Parent.King)
local Crafting = require(script.Parent.Crafting)
local Wilds = require(script.Parent.Wilds)
local Records = require(script.Parent.Records)
local Catacombs = require(script.Parent.Catacombs)
local Home = require(script.Parent.Home)
local Specials = require(script.Parent.Specials)
local FalseDawn = require(script.Parent.FalseDawn)
local Stranger = require(script.Parent.Stranger)
local Echo = require(script.Parent.Echo)
local Raids = require(script.Parent.Raids)
local Crown = require(script.Parent.Crown)
local OldForge = require(script.Parent.OldForge)
local Hall = require(script.Parent.Hall)

local AdminRun = {}

local MOST_CREATURES = 60 -- more would make the server slow
local SPAWN_MOST = 10
local DROP_MOST = 20
local STOCK_MOST = 9999

local hooks -- from Main: skipPhase, raid

function AdminRun.setup(given)
	hooks = given
end

function AdminRun.spoil()
	if Records.spoil() then
		State.notify("An admin changed this run. It does not count for the boards", "info")
	end
end

function AdminRun.newRun()
	Records.fresh()
	for _, player in Players:GetPlayers() do
		for _, name in { "Flying", "God", "AdminSpeed", "Filming", "Spectating" } do
			player:SetAttribute(name, nil)
		end
	end
end

AdminRun.updateSpeed = State.updateSpeed

function AdminRun.busy(player)
	if not State.isAlive(player) then
		return player.DisplayName .. " does not stand"
	elseif player:GetAttribute("Mount") then
		return player.DisplayName .. " mans the ballista"
	elseif player:GetAttribute("Inside") or player:GetAttribute("Passing") then
		return player.DisplayName .. " is in the house"
	end
	return nil
end

-- After a jump: the land there is loaded, and the game knows who is in the catacombs
function AdminRun.placed(player)
	local at = State.rootOf(player).Position
	player:SetAttribute("Below", State.isBelow(at))
	State.load(player, at)
end

local things = {} -- what can be given, by its name in small letters
for id in Config.Items do
	things[string.lower(id)] = { Id = id, Item = true }
end
for _, recipe in Config.Recipes do
	if not Config.Items[recipe.Id] and recipe.Kind ~= "Build" and recipe.Id ~= "LifeCandle" then
		things[string.lower(recipe.Id)] = { Id = recipe.Id, Gear = recipe.Kind == "Gear" }
	end
end

for _, relic in Config.Relics do
	things[string.lower(relic.Id)] = { Id = relic.Id, Gear = true }
end

local function give(player, thing, amount)
	if thing.Gear then
		if not player:GetAttribute("Own_" .. thing.Id) or Config.Guns[thing.Id] then
			PlayerSystem.giveGear(player, thing.Id)
		end
	elseif thing.Item then
		local left = amount - Items.give(player, thing.Id, amount)
		if left > 0 then -- the bag is full
			Items.drop(thing.Id, State.rootOf(player).Position, math.min(left, DROP_MOST))
		end
	else
		local kit = "Kit_" .. thing.Id
		player:SetAttribute(kit, (player:GetAttribute(kit) or 0) + amount)
	end
end

-- Stuck -----------------------------------------------------------------------------------

local bodyParams = OverlapParams.new()
bodyParams.FilterType = Enum.RaycastFilterType.Exclude
bodyParams.RespectCanCollide = true
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.RespectCanCollide = true

-- The nearest ground with room for a body and a way out of it
local function freeSpot(from)
	local others = { Items.folder }
	for _, player in Players:GetPlayers() do
		table.insert(others, player.Character)
	end
	bodyParams.FilterDescendantsInstances = others
	wallParams.FilterDescendantsInstances = others
	for _, reach in { 7, 11, 16, 22, 30 } do
		for i = 1, 12 do
			local angle = i / 12 * math.pi * 2
			local spot = Items.groundAt(from.X + math.cos(angle) * reach, from.Z + math.sin(angle) * reach)
			local chest = spot + Vector3.new(0, 3.4, 0)
			if #workspace:GetPartBoundsInBox(CFrame.new(chest), Vector3.new(4, 5, 4), bodyParams) == 0 then
				local ways = 0
				for turn = 1, 8 do
					local way = Vector3.new(math.cos(turn / 4 * math.pi), 0, math.sin(turn / 4 * math.pi)) * 8
					ways += workspace:Raycast(chest, way, wallParams) and 0 or 1
				end
				if ways >= 5 then
					return spot
				end
			end
		end
	end
	return Items.groundAt(0, 14) -- by the fire
end

-- A few steps only, so it helps nobody on the way and the run still counts
function AdminRun.unstuck(player)
	local root = State.rootOf(player)
	if not State.isRunning() or not root or player:GetAttribute("Status") == "Dead" then
		return false, player.DisplayName .. " is not in the world"
	elseif player:GetAttribute("Passing") then
		return false, player.DisplayName .. " is on the way through a door"
	elseif player:GetAttribute("Mount") then
		return false, player.DisplayName .. " mans the ballista"
	end
	if State.isInside(root.Position) then
		Home.putOut(player)
	elseif not State.isBelow(root.Position) then
		PlayerSystem.carryBody(player, freeSpot(root.Position) + Vector3.new(0, 3.2, 0))
	elseif Hall.holds(root.Position) then
		Hall.toDoor(player)
	elseif not Catacombs.toStairs(player) then
		return false, "The catacombs are gone"
	end
	root.Anchored = player:GetAttribute("Frozen") == true
	root.AssemblyLinearVelocity = Vector3.zero
	return true
end

-- Ready-made moments, for testing and filming -----------------------------------------------

local IRON = { "Shield", "Head2", "Chest2", "Legs2", "Hands2", "Feet2", "Satchel2" }
local SCENES = {
	raid = { Fire = 4, Table = 3, Stock = 60, Gun = "Crossbow", Gear = { "Sword", "Axe2", "Hammer", table.unpack(IRON) } },
	crypt = { Fire = 3, Table = 3, Stock = 0, Gun = "Crossbow", Gear = { "Sword2", table.unpack(IRON) }, Crypt = "enter" },
	boss = { Fire = 3, Table = 3, Stock = 0, Gun = "Crossbow", Gear = { "Sword2", table.unpack(IRON) }, Crypt = "boss" },
	late = {
		Fire = 6, Table = 5, Stock = 300, Gun = "Musket",
		Gear = { "Sword3", "Axe4", "Hammer2", "Lantern2", "Satchel3", "Shield", "Head3", "Chest3", "Legs3", "Hands3", "Feet3" },
	},
}
-- The special nights: the same gear, the night before
for name, night in { blood = 49, king = 99, long = 149 } do
	SCENES[name] = table.clone(SCENES.late)
	SCENES[name].Night = night
end
-- The surprises. All of them by day; the false dawn comes at the end of the night that follows
for _, name in { "falsedawn", "stranger", "traitor", "echo" } do
	SCENES[name] = { Fire = 3, Table = 2, Stock = 30, Gun = "Crossbow", Gear = { "Sword", "Axe2", "Satchel2" }, ByDay = true }
end
-- The crown. All of them by day
SCENES.captain = table.clone(SCENES.raid)
SCENES.captain.ByDay = true
SCENES.forge = table.clone(SCENES.raid)
SCENES.forge.ByDay = true
SCENES.altar = table.clone(SCENES.raid)
SCENES.altar.ByDay = true
SCENES.hall = table.clone(SCENES.late)
SCENES.hall.ByDay = true
local SCENE_BAG = { Bandage = 3, Medkit = 1, CookedMeat = 4 }

local function setNight(number)
	local before = State.tier()
	State.set("Night", number)
	if State.tier() > before then
		Enemies.harden()
	end
	if not State.isNight() then
		Specials.announce()
	end
end

-- For everyone in the list who stands. Returns how many
local function each(list, change)
	local count = 0
	for _, player in list do
		if State.isAlive(player) then
			change(player)
			count += 1
		end
	end
	return count > 0, count == 0 and "Nobody stands" or nil
end

function AdminRun.addCommands(add)
	local function command(tab, name, args, info, callback)
		add({ Name = name, Args = args, Info = info, Tab = tab, RunOnly = true, Cheat = true, Do = function(...)
			if not State.isRunning() then
				return false, "The run has not begun"
			end
			return callback(...)
		end })
	end

	command("People", "give", { "player", "item", "amount" }, "Items, gear and things to build", function(_, list, name, amount)
		local thing = things[string.lower(name)]
		if not thing then
			return false, "There is no " .. name
		end
		local ok, why = each(list, function(player)
			give(player, thing, amount)
		end)
		return ok, why or "Given: " .. (thing.Gear and 1 or amount) .. " " .. thing.Id
	end)
	command("People", "heal", { "player" }, "Health, food and warmth", function(_, list)
		return each(list, function(player)
			player:SetAttribute("Health", Config.Player.MaxHealth)
			player:SetAttribute("Hunger", Config.Player.MaxHunger)
			player:SetAttribute("Cold", 0)
			State.updateSpeed(player)
		end)
	end)
	command("People", "order", { "player", "order" }, "For this run only, also one that is still closed", function(_, list, id)
		local chosen = string.lower(id) == "none" and "" or nil
		for _, info in Config.Orders do
			chosen = string.lower(info.Id) == string.lower(id) and info.Id or chosen
		end
		if not chosen then
			return false, "There is no order " .. id
		end
		return each(list, function(player)
			player:SetAttribute("Order", chosen)
		end)
	end)
	command("People", "revive", { "player" }, "Get up again", function(_, list)
		local count = 0
		for _, player in list do
			count += PlayerSystem.rise(player) and 1 or 0
		end
		return count > 0, count == 0 and "Nobody of them has fallen" or nil
	end)

	command("Me", "god", {}, "Nothing hurts you", function(player)
		local on = not player:GetAttribute("God")
		player:SetAttribute("God", on or nil)
		return true, on and "Nothing hurts you now" or "You can be hurt again"
	end)

	command("World", "spawn", { "creature", "amount" }, "In front of you", function(player, name, amount)
		local kind
		for _, known in { "Wolf", "AlphaWolf", "Boar", "Spider", "Rook", "Gargoyle", "Bear", "Goblin", "Orc", "Oathbroken" } do
			if string.lower(known) == string.lower(name) then
				kind = known
			end
		end
		local root = State.rootOf(player)
		if not kind or not root then
			return false, kind and "You are not in the world" or "There is no " .. name
		end
		amount = math.min(amount, SPAWN_MOST, MOST_CREATURES - Enemies.total())
		if amount <= 0 then
			return false, "There are enough creatures. Use clear first"
		end
		local middle = root.Position + root.CFrame.LookVector * 24
		for i = 1, amount do
			local angle = i * 2.4
			local reach = 2.5 * math.sqrt(i)
			local enemy = Enemies.spawn(kind, Items.groundAt(middle.X + math.cos(angle) * reach, middle.Z + math.sin(angle) * reach))
			enemy.Raid = kind == "Oathbroken" or nil
		end
		return true, amount .. " " .. kind
	end)
	command("World", "clear", {}, "All creatures fall", function()
		return true, Enemies.clear() .. " fell"
	end)
	command("World", "king", {}, "Call the King, or send him off", function()
		if King.isHere() then
			King.leave()
			return true, "He is gone"
		elseif not State.isNight() then
			return false, "He walks only at night"
		end
		King.nightBegins(false, false)
		return true, "He comes in 8 seconds"
	end)
	command("World", "raid", {}, "Raiders attack now", function()
		if Enemies.total() >= MOST_CREATURES then
			return false, "There are enough creatures. Use clear first"
		end
		State.notify("The Oathbroken attack the keep!", "danger")
		hooks.raid(math.max(State.get("Night") // Raids.every(), 1))
		return true
	end)
	command("World", "time", { "phase" }, "day or night, now", function(_, phase)
		phase = string.lower(phase)
		if phase ~= "day" and phase ~= "night" then
			return false, "day or night"
		end
		if State.isNight() == (phase == "night") then
			return false, "It is " .. phase .. " already"
		end
		hooks.skipPhase()
		return true
	end)
	command("World", "night", { "night" }, "Set the number of nights", function(_, number)
		setNight(number)
		return true, "Nights: " .. number
	end)
	command("World", "fire", { "level" }, "Grow the fire, 2 to 6", function(_, level)
		if level <= State.get("BeaconLevel") then
			return false, "The fire has level " .. State.get("BeaconLevel") .. ". It never shrinks"
		end
		Beacon.raise(level)
		return true, "Fire level " .. State.get("BeaconLevel")
	end)
	command("World", "table", { "level" }, "Level of the Craft Table, 1 to 5", function(_, level)
		level = Crafting.setLevel(level)
		return true, "Craft Table level " .. level
	end)
	command("World", "stock", { "stock", "amount" }, "Fill the stockpile", function(_, name, amount)
		local found = false
		for _, id in Config.StockItems do
			if string.lower(name) == "all" or string.lower(name) == string.lower(id) then
				found = true
				State.set("Stock_" .. id, math.min(State.get("Stock_" .. id) + amount, STOCK_MOST))
			end
		end
		return found, not found and "The stockpile holds no " .. name or nil
	end)
	command("World", "crypt", { "crypt" }, "Open, enter, boss, reset", function(player, step)
		step = string.lower(step)
		if step ~= "open" and step ~= "enter" and step ~= "boss" and step ~= "reset" then
			return false, "open, enter, boss or reset"
		end
		local why = (step == "enter" or step == "boss") and AdminRun.busy(player)
		if why then
			return false, why
		end
		return Catacombs.admin(step, player)
	end)
	command("World", "test", { "scene" }, "A ready-made moment", function(player, name)
		name = string.lower(name)
		local scene = SCENES[name]
		if not scene then
			return false, "raid, crypt, boss, late, blood, king, long, falsedawn, stranger, traitor, echo, captain, forge, altar or hall"
		elseif (scene.Night or scene.ByDay) and State.isNight() then
			return false, "Wait for the morning"
		end
		local why = AdminRun.busy(player)
		if why then
			return false, why
		end
		if scene.Crypt then -- first, because it can say no
			local ok, text = Catacombs.admin(scene.Crypt, player)
			if not ok then
				return false, text
			end
		end
		if not scene.Crypt then -- it happens at the keep
			PlayerSystem.carryBody(player, Items.groundAt(0, 14) + Vector3.new(0, 3.2, 0))
			AdminRun.placed(player)
		end
		if State.get("BeaconLevel") < scene.Fire then
			Beacon.raise(scene.Fire)
		end
		Crafting.setLevel(math.max(State.get("TableLevel"), scene.Table))
		for _, id in Config.StockItems do
			State.set("Stock_" .. id, math.min(math.max(State.get("Stock_" .. id), scene.Stock), STOCK_MOST))
		end
		for _, friend in State.alivePlayers() do
			PlayerSystem.giveGear(friend, scene.Gun)
			friend:SetAttribute("HasSword", true)
			friend:SetAttribute("Equipped", "Sword")
			for _, id in scene.Gear do
				PlayerSystem.giveGear(friend, id)
			end
			for id, amount in SCENE_BAG do
				Items.give(friend, id, amount)
			end
			friend:SetAttribute("Health", Config.Player.MaxHealth)
			friend:SetAttribute("Hunger", Config.Player.MaxHunger)
			friend:SetAttribute("Cold", 0)
			State.updateSpeed(friend)
		end
		if name == "captain" then
			Crown.setAim("Raid")
			setNight(Config.Crown.Raid.Night - 1)
			hooks.skipPhase()
			return true, "Night falls. The captain comes 25 seconds later"
		elseif name == "forge" then
			Crown.setAim("Forge")
			OldForge.fill()
			Items.take(player, "CookedMeat", 4) -- the bag may be full
			Items.give(player, "Coal", 1)
			PlayerSystem.carryBody(player, OldForge.front())
			AdminRun.placed(player)
			return true, "One coal and it burns"
		elseif name == "altar" then
			Crown.setAim("Blood")
			Crown.fillAltar()
			Items.take(player, "CookedMeat", 4) -- the bag may be full
			Items.give(player, "Pelt", 1)
			PlayerSystem.carryBody(player, Crown.altarFront())
			AdminRun.placed(player)
			return true, "Lay it all on the altar"
		elseif name == "hall" then
			Crown.setAim("King")
			Hall.open()
			PlayerSystem.carryBody(player, Hall.front())
			AdminRun.placed(player)
			return true, "The gate is open"
		end
		if name == "raid" then
			-- The night before the next raid
			local raid = State.get("Night") // Raids.every() + 1
			setNight(raid * Raids.every() - 1)
			if State.isNight() then
				State.notify("The Oathbroken attack the keep!", "danger")
				hooks.raid(raid)
				return true, "Raid " .. raid .. " is here"
			end
			hooks.skipPhase()
			return true, "Night falls. Raid " .. raid .. " comes 25 seconds later"
		elseif name == "late" then
			setNight(math.max(State.get("Night"), Config.Harder.Every))
			if not State.isNight() then
				hooks.skipPhase()
			end
			return true, "Night " .. State.get("Night") + 1 .. ", with the best gear"
		end
		if name == "falsedawn" then
			if Raids.left() <= 2 then
				setNight(State.get("Night") + 3) -- not on the night of a raid
			end
			FalseDawn.force()
			hooks.skipPhase()
			return true, "Night falls. The dawn lies 40 seconds later"
		elseif name == "stranger" or name == "traitor" then
			local came = Stranger.force(name == "traitor" and "false" or "honest")
			return came, came and "He is on his way" or "He is here already"
		elseif name == "echo" then
			local came = Echo.force(player)
			return came, came and "It kneels in the forest" or "It is here already"
		end
		if scene.Night then
			setNight(scene.Night)
			hooks.skipPhase()
			return true, "Night " .. scene.Night + 1 .. " falls"
		end
		return true, name == "boss" and "Walk through the door and he wakes" or "Down you go"
	end)
	command("World", "aim", { "shard" }, "Child, Raid, Forge, Bell, Blood, King", function(_, id)
		if Crown.setAim(id) then
			return true, "This run looks for: " .. id
		end
		return false, "Child, Raid, Forge, Bell, Blood or King"
	end)
	command("World", "rain", {}, "Begin or stop", function()
		return true, Wilds.toggleRain() and "It rains" or "It stops"
	end)
end

return AdminRun
