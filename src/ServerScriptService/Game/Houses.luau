-- Old houses that stand somewhere else in every run: what is in them, who lives there,
-- and the traps the last owners left behind. Every trap gives itself away to careful eyes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Land = require(ReplicatedStorage:WaitForChild("Land"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Stashes = require(script.Parent.Stashes)
local Models = require(script.Parent.Models)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Enemies = require(script.Parent.Enemies)
local Wilds = require(script.Parent.Wilds)
local HouseKits = require(script.Parent.HouseKits)
local WorldBuilder = require(script.Parent.WorldBuilder)

local Houses = {}

local folder = Instance.new("Folder")
folder.Name = "Houses"
folder.Parent = workspace

local rng = Random.new()
local houses = {} -- { Name, Kind, Ring, Tier, Base, Info, Model, Stuff, Searched }
local cart

local function make(parent, name, size, cframe, color, material, solid)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = solid == true
	part.CanQuery = solid == true
	part.CanTouch = false
	part.Parent = parent
	return part
end

local function addPrompt(part, action, object, hold, reach, callback)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = hold
	prompt.MaxActivationDistance = reach
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		if State.isAlive(player) and State.isRunning() then
			callback(player, prompt)
		end
	end)
	prompt.Parent = part
	return prompt
end

-- Loot ------------------------------------------------------------------------------

-- Item, how often. Better houses use the later lists
local COMMON = {
	{ Bread = 4, Log = 3, Berries = 2, Coal = 2, Iron = 2, Pelt = 2, Turnip = 2 },
	{ Bread = 3, Iron = 4, Coal = 3, Pelt = 2, Bandage = 2, Powder = 1, Turnip = 1, Copper = 2 },
	{ Bread = 2, Iron = 5, Coal = 3, Powder = 3, Bandage = 2, CookedMeat = 1, Copper = 3, Gold = 1 },
	{ Iron = 6, Coal = 3, Powder = 4, Bandage = 2, Medkit = 1, Sigil = 1, Stew = 1, Copper = 2, Gold = 2 },
	{ Iron = 6, Powder = 4, Medkit = 2, Sigil = 2, Stew = 1, Gold = 3 },
}
-- What is always in a chest
local CHEST = {
	{ Iron = 3, Bandage = 1 },
	{ Iron = 4, Bandage = 1, Powder = 1 },
	{ Iron = 5, Powder = 2, Bandage = 1 },
	{ Iron = 6, Powder = 3, Medkit = 1, Sigil = 1 },
	{ Iron = 8, Powder = 4, Medkit = 1, Sigil = 2 },
}
-- A gun somebody left in the chest: which, how often
local GUN = { nil, { "Crossbow", 0.2 }, { "Handgonne", 0.2 }, { "Blunderbuss", 0.25 }, { "Musket", 0.25 } }
local ROLLS = { Crate = 2, Barrel = 2, Cupboard = 3, Chest = 2 }

local function pick(weights)
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local roll = rng:NextNumber() * total
	for id, weight in weights do
		roll -= weight
		if roll <= 0 then
			return id
		end
	end
	return next(weights)
end

-- Somebody can still use it
local function wanted(id)
	for _, player in Players:GetPlayers() do
		if not player:GetAttribute("Own_" .. id) then
			return true
		end
	end
	return false
end

-- What lies in it
local function fill(stash, kind, tier)
	for _ = 1, rng:NextInteger(ROLLS[kind] - 1, ROLLS[kind]) do
		Stashes.add(stash, pick(COMMON[tier]), 1)
	end
	if kind ~= "Chest" then
		if tier > 1 and rng:NextNumber() < 0.15 then
			Stashes.add(stash, "Bolt", 4)
		end
		return
	end
	for id, amount in CHEST[tier] do
		Stashes.add(stash, id, amount)
	end
	local gun = GUN[tier]
	if gun and rng:NextNumber() < gun[2] and wanted(gun[1]) then
		Stashes.add(stash, gun[1], 1)
	end
	local found = Config.Armour.Found[tier]
	if rng:NextNumber() < found[1] then
		local id = Config.Armour.Slots[rng:NextInteger(1, #Config.Armour.Slots)] .. found[2]
		if wanted(id) then
			Stashes.add(stash, id, 1)
		end
	end
end

-- Containers ------------------------------------------------------------------------

local WOOD = Color3.fromRGB(104, 72, 46)
local SHAPES = {
	Crate = { Mesh = "Crate", Size = Vector3.new(2.8, 2.5, 2.8) },
	Barrel = { Mesh = "Barrel", Size = Vector3.new(2.5, 3.2, 2.5) },
	Cupboard = { Mesh = "Cupboard", Size = Vector3.new(3.6, 5.8, 1.8) },
}

local function buildContainer(kind, base)
	local model = Instance.new("Model")
	model.Name = kind
	if kind == "Chest" then
		local body
		for _, piece in Models.pieces("Chest", 1.05) do
			local part = piece.Part
			local isLid = part.Name == "lid"
			part.Name = isLid and "Lid" or "Body"
			part.CFrame = base * piece.Offset
			part.Anchored = true
			part.CanCollide = not isLid
			part.CanQuery = not isLid
			part.Parent = model
			body = isLid and body or part
		end
		model.PrimaryPart = body
	else
		local shape = SHAPES[kind]
		local template = ReplicatedStorage.Models:FindFirstChild(shape.Mesh)
		local part
		if template then
			part = Models.place(model, shape.Mesh, base, shape.Size / template.Size, true)
		else
			part = make(model, kind, shape.Size, base * CFrame.new(0, shape.Size.Y / 2, 0), WOOD, Enum.Material.WoodPlanks, true)
		end
		part.Name = "Body"
		model.PrimaryPart = part
	end
	return model
end

local function openLid(model)
	local lid = model:FindFirstChild("Lid")
	if lid then
		local hinge = CFrame.new(0, -lid.Size.Y / 2, lid.Size.Z / 2)
		TweenService:Create(lid, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			CFrame = lid.CFrame * hinge * CFrame.Angles(1.3, 0, 0) * hinge:Inverse(),
		}):Play()
	else
		model.PrimaryPart.Color = model.PrimaryPart.Color:Lerp(Color3.new(0, 0, 0), 0.35)
	end
end

-- A rigged chest blows spores into the room
local function dust(at)
	local info = Config.Traps.Dust
	State.fx("dust", at)
	State.notify("Poison dust! Get out of here!", "danger")
	for _ = 1, info.Seconds do
		for _, player in State.alivePlayers() do
			if (State.rootOf(player).Position - at).Magnitude < info.Reach then
				PlayerSystem.damage(player, info.Damage, nil, nil, nil, "Trap")
			end
		end
		task.wait(1)
	end
end

local function addContainer(house, parent, kind, base, tier, rigged)
	local model = buildContainer(kind, base)
	local body = model.PrimaryPart
	local label = kind == "Chest" and (rigged and "Chest (it smells odd)" or "Chest") or kind
	local disarm
	local open, stash
	open = addPrompt(body, kind == "Chest" and "Open" or "Search", label, kind == "Chest" and 0.9 or 0.5, 8, function(player)
		Stashes.open(player, stash)
	end)
	stash = Stashes.new({ Title = kind, At = body.Position, Body = model, Prompt = open, Whole = true, HideEmpty = true, First = function()
		if disarm then
			disarm:Destroy()
		end
		open.ActionText, open.ObjectText, open.HoldDuration = "Open", kind, 0
		model:SetAttribute("Searched", true)
		house.Searched = house.Searched or State.get("Night")
		openLid(model)
		State.fx(kind == "Chest" and "chest" or "search", body.Position)
		fill(stash, kind, tier)
		if rigged then
			rigged = false
			task.spawn(dust, body.Position)
		end
	end })
	if rigged then
		-- The sign: a thin green breath from under the lid
		local leak = Instance.new("ParticleEmitter")
		leak.Name = "Leak"
		leak.Color = ColorSequence.new(Color3.fromRGB(120, 210, 90))
		leak.Size = NumberSequence.new(0.25, 0.7)
		leak.Transparency = NumberSequence.new(0.5, 1)
		leak.Lifetime = NumberRange.new(1, 1.8)
		leak.Speed = NumberRange.new(0.6, 1.2)
		leak.Rate = 5
		leak.Parent = body
		disarm = addPrompt(body, "Disarm", "Rigged chest", 1.6, 7, function(player, prompt)
			prompt:Destroy()
			disarm = nil
			rigged = false
			open.ObjectText = "Chest"
			leak:Destroy()
			State.fx("click", body.Position)
			State.notify("The chest is safe now", "good", player)
		end)
		disarm.KeyboardKeyCode = Enum.KeyCode.T
		disarm.GamepadKeyCode = Enum.KeyCode.ButtonY
		disarm.UIOffset = Vector2.new(0, 80)
	end
	model:SetAttribute("Loot", kind)
	model.Parent = parent
	return model
end

-- Traps -----------------------------------------------------------------------------

local function sensor(parent, size, cframe, callback)
	local part = make(parent, "Sensor", size, cframe, WOOD, Enum.Material.Wood)
	part.Transparency = 1
	part.CanTouch = true
	part.Touched:Connect(function(other)
		local character = other:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if player and State.isAlive(player) then
			callback(player)
		end
	end)
	return part
end

-- One trap: a model, a sensor, and a chance to take it apart
local function trapModel(parent, kind, at, reward)
	local model = Instance.new("Model")
	model.Name = "HouseTrap"
	model:SetAttribute("Trap", kind)
	local trap = { Model = model, Live = true }
	local spot = make(model, "Spot", Vector3.new(0.4, 0.4, 0.4), at * CFrame.new(0, 0.6, 0), WOOD, Enum.Material.Wood)
	spot.Transparency = 1
	model.PrimaryPart = spot
	trap.Spot = spot
	trap.Prompt = addPrompt(spot, "Disarm", Config.Traps[kind].Name, 1.4, 8, function(player)
		if not trap.Live then
			return
		end
		trap.Live = false
		State.fx("click", spot.Position)
		State.notify("You took the trap apart", "good", player)
		if reward == "Bolt" then
			player:SetAttribute("Kit_Bolt", (player:GetAttribute("Kit_Bolt") or 0) + 3)
		elseif reward then
			Items.drop(reward, spot.Position + Vector3.new(0, 1, 0), 1)
		end
		model:Destroy()
	end)
	trap.Prompt.KeyboardKeyCode = Enum.KeyCode.T
	trap.Prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	model.Parent = parent
	return trap, model
end

local traps = {}

local function spring(trap)
	if not trap.Live then
		return false
	end
	trap.Live = false
	trap.Prompt:Destroy()
	return true
end

-- A line across the door. Jump over it, or cut it
function traps.Wire(house, parent)
	local info = Config.Traps.Wire
	local at = house.Base * house.Info.Doorway
	local width = house.Info.DoorWidth
	local trap, model = trapModel(parent, "Wire", at, "Bolt")
	local wire = make(model, "Wire", Vector3.new(width, 0.07, 0.07), at * CFrame.new(0, 0.95, 0), Color3.fromRGB(226, 226, 236), Enum.Material.Metal)
	wire.Reflectance = 0.3
	local glint = Instance.new("ParticleEmitter")
	glint.Name = "Glint"
	glint.Color = ColorSequence.new(Color3.fromRGB(255, 250, 220))
	glint.LightEmission = 1
	glint.Size = NumberSequence.new(0.22, 0)
	glint.Lifetime = NumberRange.new(0.4, 0.6)
	glint.Speed = NumberRange.new(0)
	glint.Rate = 3
	glint.Parent = wire
	sensor(model, Vector3.new(width, 0.4, 0.5), at * CFrame.new(0, 0.95, 0), function(player)
		if spring(trap) then
			wire:Destroy()
			local root = State.rootOf(player)
			local from = (at * CFrame.new(width, 5, 9)).Position
			State.fx("bowshot", from, Vector3.zAxis)
			State.fx("bolt", from, root.Position)
			task.wait(0.12)
			PlayerSystem.damage(player, info.Damage, root.Position, from, nil, "Trap")
			State.notify("A tripwire! Look down before you go in", "danger", player)
		end
	end)
end

-- Iron teeth under some straw
function traps.Jaws(house, parent)
	local info = Config.Traps.Jaws
	local at = house.Base * house.Info.Trap
	local trap, model = trapModel(parent, "Jaws", at, "Iron")
	Models.place(model, "Trap", at * CFrame.new(0, -0.32, 0), 0.95)
	for i = 1, 9 do
		local angle = i * 0.7
		make(
			model,
			"Straw",
			Vector3.new(0.16, 0.06, rng:NextNumber(1.6, 2.8)),
			at * CFrame.new(math.cos(angle) * 0.8, 0.12 + i * 0.03, math.sin(angle) * 0.8) * CFrame.Angles(rng:NextNumber(-0.12, 0.12), rng:NextNumber(0, 6), 0),
			Color3.fromRGB(196, 164, 92),
			Enum.Material.Fabric
		)
	end
	sensor(model, Vector3.new(2.6, 1, 2.6), at * CFrame.new(0, 0.5, 0), function(player)
		if spring(trap) then
			local root = State.rootOf(player)
			State.fx("hitMetal", at.Position)
			PlayerSystem.hold(player, info.Hold)
			PlayerSystem.damage(player, info.Damage, root.Position, at.Position, nil, "Trap")
			State.notify("Iron jaws under the straw!", "danger", player)
			task.wait(info.Hold)
			model:Destroy()
		end
	end)
end

-- Dark, sagging boards
function traps.Floor(house, parent)
	local info = Config.Traps.Floor
	local at = house.Base * house.Info.Trap
	local trap, model = trapModel(parent, "Floor", at)
	local boards = {}
	for i = -2, 2 do
		local board = make(
			model,
			"Board",
			Vector3.new(0.86, 0.12, 4.6),
			at * CFrame.new(i * 0.94, 0.06 - (2 - math.abs(i)) * 0.03, rng:NextNumber(-0.2, 0.2)) * CFrame.Angles(0, rng:NextNumber(-0.04, 0.04), rng:NextNumber(-0.05, 0.05)),
			Color3.fromRGB(48, 38, 30),
			Enum.Material.WoodPlanks
		)
		table.insert(boards, board)
	end
	sensor(model, Vector3.new(3.8, 1, 3.8), at * CFrame.new(0, 0.5, 0), function(player)
		if spring(trap) then
			local root = State.rootOf(player)
			State.fx("wallBreak", at.Position)
			Wilds.noise(at.Position, Config.Noise.Trap)
			PlayerSystem.hold(player, info.Hold)
			PlayerSystem.damage(player, info.Damage, root.Position, root.Position + root.CFrame.LookVector, nil, "Trap")
			State.notify("The floor was rotten!", "danger", player)
			for _, board in boards do
				TweenService:Create(board, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					CFrame = board.CFrame * CFrame.new(0, -0.6, 0) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.6, 0.6)),
				}):Play()
			end
		end
	end)
end

-- A bell on a worn rope. It creaks before it comes down
function traps.Bell(house, parent)
	local info = Config.Traps.Bell
	local at = house.Base * house.Info.Trap
	local trap, model = trapModel(parent, "Bell", at)
	local brass = Color3.fromRGB(150, 116, 62)
	local up = at * CFrame.new(0, 9.4, 0)
	local dome = make(model, "Dome", Vector3.new(2.6, 2.6, 2.6), up * CFrame.new(0, 0.7, 0), brass, Enum.Material.Metal)
	dome.Shape = Enum.PartType.Ball
	local skirt = make(model, "Skirt", Vector3.new(1.4, 2.7, 2.7), up * CFrame.Angles(0, 0, math.pi / 2), brass, Enum.Material.Metal)
	skirt.Shape = Enum.PartType.Cylinder
	local rim = make(model, "Rim", Vector3.new(0.4, 3.4, 3.4), up * CFrame.new(0, -0.8, 0) * CFrame.Angles(0, 0, math.pi / 2), brass, Enum.Material.Metal)
	rim.Shape = Enum.PartType.Cylinder
	local rope = make(model, "Rope", Vector3.new(0.14, 3, 0.14), up * CFrame.new(0, 3.2, 0), Color3.fromRGB(168, 146, 104), Enum.Material.Fabric)
	-- The sign on the floor: a ring of dust where it swings
	local ring = make(model, "Ring", Vector3.new(0.05, 3.6, 3.6), at * CFrame.new(0, 0.03, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(156, 148, 134), Enum.Material.Sand)
	ring.Shape = Enum.PartType.Cylinder
	sensor(model, Vector3.new(3, 1, 3), at * CFrame.new(0, 0.5, 0), function(player)
		if not spring(trap) then
			return
		end
		State.fx("creak", up.Position)
		State.notify("Something creaks above you...", "danger", player)
		task.wait(info.Delay)
		if not model.Parent then
			return
		end
		rope:Destroy()
		for _, part in { dome, skirt, rim } do
			TweenService:Create(part, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = CFrame.new(0, -8.3, 0) * part.CFrame,
			}):Play()
		end
		task.wait(0.28)
		State.fx("bellFall", at.Position)
		Wilds.noise(at.Position, 60)
		for _, other in State.alivePlayers() do
			local root = State.rootOf(other)
			if State.flatDistance(root.Position, at.Position) < 3.6 and math.abs(root.Position.Y - at.Position.Y) < 7 then
				PlayerSystem.damage(other, info.Damage, root.Position, at.Position, nil, "Trap")
			end
		end
	end)
end

-- Building --------------------------------------------------------------------------

local TRAP_CHANCE = { 0.5, 0.75, 0.85, 1, 1 }
local INSIDE = { "Jaws", "Floor", "Bell" }

local function candle(parent, at)
	make(parent, "Candle", Vector3.new(0.24, 0.6, 0.24), at * CFrame.new(0, 0.3, 0), Color3.fromRGB(226, 214, 180), Enum.Material.SmoothPlastic)
	local wick = make(parent, "Wick", Vector3.new(0.14, 0.26, 0.14), at * CFrame.new(0, 0.72, 0), Color3.fromRGB(255, 176, 84), Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 170, 90)
	light.Range = 17
	light.Brightness = 0.9
	light.Parent = wick
end

-- Everything that can be used up. Built again when the house fills
local function furnish(house)
	if house.Stuff then
		house.Stuff:Destroy()
	end
	house.Searched = nil
	local stuff = Instance.new("Model")
	stuff.Name = "Stuff"
	house.Stuff = stuff
	stuff.Parent = house.Model
	local trapped = rng:NextNumber() < TRAP_CHANCE[house.Ring]
	local rigged = trapped and rng:NextNumber() < 0.3
	for _, info in house.Info.Containers do
		addContainer(house, stuff, info.Kind, house.Base * info.CFrame, house.Tier, rigged and info.Kind == "Chest")
	end
	if house.Info.Hidden then
		local chest = addContainer(house, stuff, "Chest", house.Base * house.Info.Hidden, math.min(house.Tier + 1, #CHEST), false)
		if house.Model:FindFirstChild("FalseWall", true) then
			-- Nobody opens it through the loose wall
			house.HiddenPrompt = chest.PrimaryPart:FindFirstChildOfClass("ProximityPrompt")
			house.HiddenPrompt.Enabled = false
		end
	end
	if trapped and not rigged then
		if rng:NextNumber() < 0.35 then
			traps.Wire(house, stuff)
		else
			traps[INSIDE[rng:NextInteger(1, #INSIDE)]](house, stuff)
		end
		if house.Ring >= 4 then
			traps.Wire(house, stuff)
		end
	end
	if house.Ring >= 2 and rng:NextNumber() < Config.Squatters then
		local roll = rng:NextNumber()
		if house.Ring >= 3 and roll < 0.35 then
			Enemies.spawnSquatter("Oathbroken", (house.Base * house.Info.Den).Position, house.Name)
		elseif roll < 0.48 then
			Enemies.spawnSquatter("Spider", (house.Base * house.Info.Den).Position, house.Name)
		elseif house.Ring >= 3 and roll < 0.65 then
			local out = house.Base * CFrame.new(0, 0, -house.Size.Y / 2 - 16)
			Enemies.spawnSquatter("Bear", Items.groundAt(out.X, out.Z), house.Name)
		elseif roll > 0.8 then
			for i = 0, 1 do
				Enemies.spawnSquatter("Goblin", (house.Base * house.Info.Den).Position + Vector3.new(i * 2, 0, 0), house.Name)
			end
		else
			Enemies.spawnSquatter("Wolf", (house.Base * house.Info.Den).Position, house.Name)
		end
	end
end

local function heights(x, z, reach)
	local low, high = math.huge, -math.huge
	for i = 0, 8 do
		local out = i == 0 and 0 or reach
		local y = Items.groundAt(x + math.cos(i * math.pi / 4) * out, z + math.sin(i * math.pi / 4) * out).Y
		low, high = math.min(low, y), math.max(high, y)
	end
	return low, high
end

local function clearOf(x, z)
	local distance = Vector2.new(x, z).Magnitude
	if distance < 145 and (math.abs(x) < 26 or math.abs(z) < 26) then
		return false -- the paths to the keep
	end
	for name, spot in WorldBuilder.Landmarks do
		if name ~= "Keep" and Vector2.new(x - spot.X, z - spot.Z).Magnitude < 48 then
			return false
		end
	end
	if Land.inBog(x, z, 18) then
		return false
	end
	for _, spot in WorldBuilder.Caves do
		if Vector2.new(x - spot.X, z - spot.Z).Magnitude < 52 then
			return false
		end
	end
	for _, spot in WorldBuilder.Houses do
		if Vector2.new(x - spot.X, z - spot.Z).Magnitude < 50 then
			return false
		end
	end
	return true
end

local function findSite(from, to)
	local best, bestRough, floor = nil, math.huge, 0
	for _ = 1, 70 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(from, to)
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		if clearOf(x, z) then
			local low, high = heights(x, z, 13)
			if high - low < bestRough then
				best, bestRough, floor = Vector3.new(x, 0, z), high - low, high
			end
			if bestRough < 0.6 then
				break
			end
		end
	end
	return best and bestRough < 3.5 and Vector3.new(best.X, floor + 0.7, best.Z) or nil
end

Houses.clearOf = clearOf -- also for others who look for a free place

-- Bare earth under and around a house, so that no grass grows through the floor
local patches = {}
local function soil(position, from, to)
	local reach = Vector3.new(15, 10, 15)
	workspace.Terrain:ReplaceMaterial(Region3.new(position - reach, position + reach):ExpandToGrid(4), 4, from, to)
end

local function buildHouse(kind, ring, tier, site)
	local model, info = HouseKits.build(kind, rng)
	local toKeep = CFrame.lookAt(site, Vector3.new(0, site.Y, 0))
	local base = toKeep * CFrame.Angles(0, rng:NextNumber(-0.7, 0.7), 0)
	model:PivotTo(base)
	model.Name = kind
	local house = {
		Name = "House" .. #houses + 1,
		Kind = kind,
		Ring = ring,
		Tier = tier,
		Base = base,
		Info = info,
		Model = model,
		Size = HouseKits.Footprint[kind],
	}
	table.insert(houses, house)
	table.insert(WorldBuilder.Houses, site)
	table.insert(patches, site)
	soil(site, Enum.Material.Grass, Enum.Material.Ground)
	for _, light in info.Lights do
		if rng:NextNumber() < 0.7 then
			candle(model, base * light)
		end
	end
	if kind == "Stable" or kind == "Barn" then
		for i = 1, 3 do
			local spot = info.Den * CFrame.new((i - 2) * 3.4, 0, i == 2 and 2.6 or 1) * CFrame.Angles(0, i * 2, 0)
			Models.place(model, "Hay", base * spot, 0.75 + i * 0.12).CastShadow = false
		end
	end
	local wall = model:FindFirstChild("FalseWall", true)
	if wall then
		local hand = Instance.new("Attachment") -- the middle of the wall is far above the head
		hand.Position = Vector3.new(0, 3 - wall.Size.Y / 2, 0)
		hand.Parent = wall
		addPrompt(hand, "Push", "Loose wall", 1, 7, function(player)
			State.fx("wallBreak", wall.Position)
			State.notify("A hidden room!", "good", player)
			wall:Destroy()
			if house.HiddenPrompt then
				house.HiddenPrompt.Enabled = true
			end
		end)
	end
	model.Parent = folder
	furnish(house)
end

-- After the caves, before the trees
function Houses.reset()
	for _, spot in patches do
		soil(spot, Enum.Material.Ground, Enum.Material.Grass)
	end
	table.clear(patches)
	table.clear(houses)
	table.clear(WorldBuilder.Houses)
	folder:ClearAllChildren()
	cart = nil
	local bag = {}
	for ring, info in Config.Houses do
		for _ = 1, info[3] do
			if #bag == 0 then
				bag = table.clone(HouseKits.Kinds)
				rng:Shuffle(bag)
			end
			local site = findSite(info[1], info[2])
			if site then
				buildHouse(table.remove(bag), ring, info[4], site)
				task.wait()
			end
		end
	end
end

local function anyoneNear(position, reach)
	for _, player in State.alivePlayers() do
		if State.flatDistance(State.rootOf(player).Position, position) < reach then
			return true
		end
	end
	return false
end

-- Every fourth morning a merchant's cart breaks down somewhere. By dusk it is gone
local function breakCart()
	-- Never further than people can walk there and back in a day
	local from, to = 95, math.min(State.get("WorldRadius") - 25, 400)
	local site = findSite(from, math.max(to, from + 5))
	if not site then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Salvage"
	local ground = Items.groundAt(site.X, site.Z)
	local base = CFrame.lookAt(ground, Vector3.new(0, ground.Y, 0))
	Models.place(model, "Cart", base * CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, 0.16), 1, true)
	local tier = math.clamp(math.ceil(State.get("BeaconLevel") * 0.67), 1, 4)
	addContainer({}, model, "Crate", base * CFrame.new(-7, 0, -1) * CFrame.Angles(0, 0.5, 0), tier)
	addContainer({}, model, "Barrel", base * CFrame.new(6.5, 0, 2), tier)
	addContainer({}, model, "Chest", base * CFrame.new(0, 0, -7.5), tier)
	local shine = make(model, "Shine", Vector3.new(150, 1.6, 1.6), CFrame.new(ground + Vector3.new(0, 75, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(255, 176, 74), Enum.Material.Neon)
	shine.Shape = Enum.PartType.Cylinder
	shine.Transparency = 0.7
	shine.CastShadow = false
	model.Parent = folder
	cart = model
	for i = -1, 1, 2 do
		Enemies.spawnSquatter("Wolf", (base * CFrame.new(i * 14, 0, -10)).Position, "Cart")
	end
	State.notify("A merchant's cart broke down in the forest. Find the golden light before dusk!", "good")
	State.fx("horn", ground)
end

function Houses.dawn()
	local night = State.get("Night")
	for _, house in houses do
		if house.Searched and night >= house.Searched + Config.HouseRefill and not anyoneNear(house.Base.Position, 70) then
			furnish(house)
		end
	end
	if cart then
		cart:Destroy()
		cart = nil
	end
	-- Beds let many nights pass at once, so count mornings and not nights
	Houses.Mornings = (Houses.Mornings or 0) + 1
	if Houses.Mornings % 4 == 0 then
		breakCart()
	end
end

function Houses.nightfall()
	if cart and not anyoneNear(cart:GetPivot().Position, 40) then
		cart:Destroy()
		cart = nil
	end
end

return Houses
