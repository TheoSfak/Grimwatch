-- The house: from outside a piece like the others, inside a room of its own high above the land.
-- Nothing out there finds the people inside, but raiders break its door down.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Building = require(ReplicatedStorage:WaitForChild("Building"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Stashes = require(script.Parent.Stashes)
local Models = require(script.Parent.Models)
local Beacon = require(script.Parent.Beacon)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Structures = require(script.Parent.Structures)
local Defences = require(script.Parent.Defences)
local HomeKits = require(script.Parent.HomeKits)

local Home = {}
Home.restless = false -- a raid comes this night

-- Right above the Beacon, so that everything that asks "how far from the fire?" stays right
local ROOM = CFrame.new(0, 700, 0)
local FADE = 0.45 -- the screens are dark after this many seconds
local NUMERALS = { "I", "II", "III", "IV" }

local setup, step = Structures.kinds.setup, Structures.kinds.step

local folder = Instance.new("Folder")
folder.Name = "Indoors"
folder.Parent = workspace

local house -- the piece outside
local room -- { Level, Model, Spots, Shelf }
local sleepers = {} -- player -> { Bed }
local beds = {} -- { CFrame, Prompt, Player }

local function everyoneInside()
	local list = {}
	for _, player in game:GetService("Players"):GetPlayers() do
		local root = State.rootOf(player)
		if root and State.isInside(root.Position) then
			table.insert(list, player)
		end
	end
	return list
end

-- Going in and out --------------------------------------------------------------------

local function put(player, cframe, inside)
	local character = player.Character
	if character then
		character:PivotTo(cframe * CFrame.new(math.random() * 2 - 1, 0, math.random() - 0.5))
		player:SetAttribute("Inside", inside)
	end
end

local function outside()
	if house and house.Model.Parent then
		local _, depth = Building.size("Home")
		local at = house.CFrame * CFrame.new(0, 3.2, -depth / 2 - 2.6)
		return at
	end
	return CFrame.new(Items.groundAt(0, 14) + Vector3.new(0, 3.2, 0))
end

-- The screen goes dark, the body moves, the screen comes back (Base.client.luau)
local function pass(player, inside)
	if player:GetAttribute("Passing") then
		return
	end
	player:SetAttribute("PassTo", nil)
	player:SetAttribute("Passing", true)
	State.load(player, (inside and ROOM or outside()).Position)
	State.fx("creak", State.rootOf(player).Position)
	task.delay(FADE, function()
		if player.Parent and State.isAlive(player) and (not inside or room) then
			local root = State.rootOf(player)
			root.Anchored = false
			put(player, inside and ROOM * room.Spots.Entry or outside(), inside)
		end
		task.wait(0.3)
		player:SetAttribute("Passing", false)
	end)
end

-- Sleeping ----------------------------------------------------------------------------

local function wake(player)
	local sleep = sleepers[player]
	sleepers[player] = nil
	if not sleep then
		return
	end
	sleep.Bed.Player = nil
	if sleep.Bed.Prompt.Parent then
		sleep.Bed.Prompt.ActionText = "Sleep"
	end
	if not player.Parent then
		return
	end
	player:SetAttribute("Sleeping", false)
	local root = State.rootOf(player)
	if root and State.isAlive(player) and root.Position.Y > State.INDOORS then
		root.Anchored = false
		player.Character:PivotTo(ROOM * CFrame.new(sleep.Bed.CFrame.X, 3.2, sleep.Bed.CFrame.Z) * sleep.Bed.CFrame.Rotation * CFrame.new(0, 0, -5))
	end
	PlayerSystem.updateHeld(player)
end

local function lieDown(player, bed)
	if bed.Player == player then
		wake(player)
		return
	elseif bed.Player then
		State.notify("This bed is taken", "info", player)
		return
	elseif sleepers[player] then
		return
	end
	bed.Player = player
	bed.Prompt.ActionText = "Get up"
	sleepers[player] = { Bed = bed }
	local root = State.rootOf(player)
	root.Anchored = true
	-- On the back, with the head on the pillow
	local flat = CFrame.new(bed.CFrame.X, bed.Top + 0.95, bed.CFrame.Z) * bed.CFrame.Rotation
	player.Character:PivotTo(ROOM * flat * CFrame.Angles(math.pi / 2, 0, 0))
	player:SetAttribute("LanternOn", false)
	player:SetAttribute("Sleeping", true)
	PlayerSystem.updateHeld(player)
	if State.isNight() then
		State.notify(Home.restless and "You cannot fall asleep. Something moves out there" or "When everyone sleeps, the night passes", "info", player)
	end
end

-- Has everyone slept long enough, with nobody lying hurt outside? Asked again and again during the night
local asleepSince = nil
function Home.allAsleep()
	local players = State.alivePlayers()
	local all = #players > 0
	for _, player in players do
		all = all and sleepers[player] ~= nil
	end
	for _, player in game:GetService("Players"):GetPlayers() do
		all = all and player:GetAttribute("Status") ~= "Downed"
	end
	asleepSince = all and (asleepSince or os.clock()) or nil
	if not all or os.clock() - asleepSince < Config.Sleep.Seconds then
		return false
	end
	asleepSince = nil
	for _, player in players do
		player:SetAttribute("Hunger", math.max(player:GetAttribute("Hunger") - Config.Sleep.Hunger, 5))
	end
	State.notify("Everyone slept. The night is over", "good")
	return true
end

-- The room ----------------------------------------------------------------------------

local function prompt(spot, action, object, hold, callback)
	local holder = Instance.new("Attachment")
	holder.Parent = room.Model.Floor
	holder.WorldCFrame = ROOM * spot
	local instance = Instance.new("ProximityPrompt")
	instance.ActionText = action
	instance.ObjectText = object
	instance.HoldDuration = hold
	instance.MaxActivationDistance = 8
	instance.RequiresLineOfSight = false
	instance.Triggered:Connect(function(player)
		if State.isAlive(player) and State.isRunning() then
			callback(player, instance)
		end
	end)
	instance.Parent = holder
	game:GetService("CollectionService"):AddTag(instance, "BuiltPrompt")
	return instance
end

-- One warm dish from the bag for everyone in the room
local function shareMeal(player)
	for _, id in { "Stew", "CookedMeat", "Bread" } do
		if Items.take(player, id, 1) > 0 then
			local meal = Config.HomeMeal[id]
			local guests = everyoneInside()
			for _, guest in guests do
				if State.isAlive(guest) then
					guest:SetAttribute("Hunger", math.min(guest:GetAttribute("Hunger") + meal.Hunger, Config.Player.MaxHunger))
					PlayerSystem.heal(guest, meal.Health)
					State.notify(#guests > 1 and player.DisplayName .. " shares " .. Config.Items[id].Name .. " with everyone" or "You eat at the table", "good", guest)
				end
			end
			State.fx("eat", (ROOM * room.Spots.Table).Position)
			return
		end
	end
	State.notify("Bring stew, cooked meat or bread. It feeds everyone inside", "info", player)
end

-- A calmer light than outside, and small flames on candles
local function flame(parent, name, cframe, range, brightness)
	local part = Models.flame(parent, name, cframe, range * 1.15, brightness * (room.Level >= 4 and 0.85 or 0.5))
	part.PointLight.Color = Color3.fromRGB(255, 196, 132)
	if name ~= "HearthFlame" then
		part.Size = Vector3.new(0.28, 0.4, 0.28)
		part.Fire:Destroy()
	end
	return part
end

local function buildRoom(level)
	if room and room.Level == level then
		return
	end
	local inside = everyoneInside()
	for player in sleepers do
		wake(player)
	end
	if room then
		room.Model:Destroy()
	end
	table.clear(beds)
	room = { Level = level }
	local model, spots = HomeKits.build(level, { mesh = Models.place, flame = flame })
	model.WorldPivot = CFrame.identity
	room.Model, room.Spots = model, spots
	model:PivotTo(ROOM)
	model.Parent = folder
	-- Outside the walls it is the sky, so nothing may shine through
	prompt(spots.Door * CFrame.new(0, 0, -0.5), "Go out", Config.Home[level].Name, 0, function(player)
		pass(player, false)
	end)
	prompt(spots.Fire, "Roast meat", "Hearth", 0.3, function(player)
		if Beacon.roast(player, (ROOM * spots.Fire).Position) == 0 then
			State.notify("Bring raw meat to roast it", "info", player)
		end
	end)
	prompt(spots.Table, "Share a meal", "Table", 0.4, shareMeal)
	for _, spot in spots.Beds do
		local bed = { CFrame = spot, Top = 1.9 }
		bed.Prompt = prompt(CFrame.new(spot.X, 2.6, spot.Z), "Sleep", "Bed", 0.4, function(player)
			lieDown(player, bed)
		end)
		table.insert(beds, bed)
	end
	if spots.Bench then
		prompt(spots.Bench, "Craft", "Craft Table", 0, function() end).Name = "CraftPrompt" -- the menu opens on the client
	end
	if spots.Shelf then
		-- A box in front of the boards, so that a click finds the shelf
		local touch = Instance.new("Part")
		touch.Name = "ShelfTouch"
		touch.Size = Vector3.new(4, 5, 2)
		touch.CFrame = ROOM * spots.Shelf
		touch.Transparency = 1
		touch.Anchored, touch.CanCollide, touch.CanTouch = true, false, false
		touch.Parent = model
		local shelf = Stashes.new({ Title = "Healer's shelf", At = touch.Position, Body = touch, Shared = { { "Bandage", "HomeBandages" } }, Takes = { "Bandage" } })
		prompt(spots.Shelf, "Open", "Healer's shelf", 0, function(player)
			Stashes.open(player, shelf)
		end)
	end
	for _, player in inside do
		if State.isAlive(player) then
			put(player, ROOM * spots.Entry, true)
		end
	end
end

-- The house outside -------------------------------------------------------------------

local function label(piece)
	local health, full = piece.Model:GetAttribute("Health"), piece.Model:GetAttribute("Full")
	local broken = health <= 0
	local info = Config.Home[piece.Level]
	piece.Enter.ObjectText = info.Name .. " " .. NUMERALS[piece.Level]
	piece.Enter.ActionText = broken and "The door is broken" or "Go in"
	local following = Config.Home[piece.Level + 1]
	if health < full * 0.98 then
		piece.Work.ActionText = "Repair: " .. Defences.costText(Config.HomeRepair)
		piece.Work.ObjectText = math.ceil(health / full * 100) .. "% whole"
		Structures.setIdle(piece.Work, false)
	elseif following then
		piece.Work.ActionText = "Upgrade: " .. Defences.costText(following.Cost)
		piece.Work.ObjectText = following.Name .. ": " .. following.Gives
		Structures.setIdle(piece.Work, false)
	else
		Structures.setIdle(piece.Work, true)
	end
	piece.Shown = health
end

function setup.Home(piece)
	house = piece
	piece.Broken = false
	State.set("HomeLevel", math.max(State.get("HomeLevel"), piece.Level))
	State.set("HomeStands", true)
	buildRoom(piece.Level)
	piece.Busy = function()
		return #everyoneInside() > 0 and "Someone is inside" or nil
	end
	piece.Enter = Structures.addPrompt(piece, "Go in", "", 0, function(player)
		if piece.Model:GetAttribute("Health") <= 0 then
			State.notify("The door is broken. Repair it first", "danger", player)
		elseif (player:GetAttribute("Carrying") or 0) > 0 then
			State.notify("Bring the child to the fire first", "info", player)
		else
			pass(player, true)
		end
	end)
	piece.Work = Structures.addPrompt(piece, "", "", 0.8, function(player)
		local health, full = piece.Model:GetAttribute("Health"), piece.Model:GetAttribute("Full")
		if health < full * 0.98 then
			if State.pay(player, Config.HomeRepair) then
				piece.Model:SetAttribute("Health", full)
				piece.Broken = false
				State.fx("place", piece.At + Vector3.new(0, 4, 0))
				label(piece)
			end
			return
		end
		local following = Config.Home[piece.Level + 1]
		if following and State.pay(player, following.Cost) then
			State.set("HomeLevel", piece.Level + 1)
			Structures.remodel(piece, "Home", piece.CFrame, nil, piece.Level + 1)
			State.fx("forge", piece.At + Vector3.new(0, 6, 0))
			State.notify("The house is now a " .. following.Name .. ": " .. following.Gives, "good")
			player:SetAttribute("Crafts", (player:GetAttribute("Crafts") or 0) + 1)
		end
	end)
	piece.Work.KeyboardKeyCode = Enum.KeyCode.T
	piece.Work.GamepadKeyCode = Enum.KeyCode.ButtonY
	piece.Work.UIOffset = Vector2.new(0, 76)
	-- Both hang at the door
	local _, depth = Building.size("Home")
	for _, instance in { piece.Enter, piece.Work } do
		instance.Parent.WorldCFrame = piece.CFrame * CFrame.new(0, 4, -depth / 2 + 0.4)
	end
	label(piece)
end

function step.Home(piece)
	local health = piece.Model:GetAttribute("Health")
	if health ~= piece.Shown then
		label(piece)
	end
	if health <= 0 and not piece.Broken then
		piece.Broken = true
		State.notify("The door of the house is broken down!", "danger")
		for _, player in everyoneInside() do
			wake(player)
			if State.isAlive(player) then
				pass(player, false)
			end
		end
	end
end

-- Run ---------------------------------------------------------------------------------

function Home.step()
	local stands = house ~= nil and house.Model.Parent ~= nil
	if State.get("HomeStands") ~= stands then
		State.set("HomeStands", stands)
	end
	for player, sleep in sleepers do
		local root = State.rootOf(player)
		if not State.isAlive(player) or root.Position.Y < State.INDOORS then
			wake(player)
		elseif player:GetAttribute("Health") < Config.Player.MaxHealth then
			PlayerSystem.heal(player, Config.Sleep.Heal * 0.2)
		end
	end
	-- Whoever is inside without a house, or fell out of the room, comes back to the land
	for _, player in everyoneInside() do
		if not stands and State.isAlive(player) then
			pass(player, false)
		end
	end
end

-- An admin helps someone who is stuck in the room
function Home.putOut(player)
	wake(player)
	State.rootOf(player).Anchored = false
	put(player, outside(), false)
end

function Home.dawn()
	for player in sleepers do
		wake(player)
	end
	if State.get("HomeLevel") >= 3 and State.get("HomeStands") then
		State.set("HomeBandages", math.min(State.get("HomeBandages") + Config.HomeBandages.Dawn, Config.HomeBandages.Most))
	end
end

function Home.forget(player)
	wake(player)
end

function Home.reset()
	for player in sleepers do
		wake(player)
	end
	house = nil
	if room then
		room.Model:Destroy()
		room = nil
	end
	table.clear(beds)
end

return Home
