-- Trees, ore, coal seams and chests. Rebuilt at the start of every run.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Land = require(ReplicatedStorage:WaitForChild("Land"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Stashes = require(script.Parent.Stashes)
local WorldBuilder = require(script.Parent.WorldBuilder)
local Models = require(script.Parent.Models)

local Resources = {}

local folder = Instance.new("Folder")
folder.Name = "Resources"
folder.Parent = workspace
Resources.folder = folder

local rng = Random.new()
local felled = {} -- positions waiting to regrow

local function make(parent, name, size, cframe, color, material, solid)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = solid
	part.CanQuery = solid
	part.Parent = parent
	return part
end

local function nearLandmark(x, z, margin)
	for name, spot in WorldBuilder.Landmarks do
		local reach = name == "Keep" and 60 or name == "Graveyard" and 40 or margin
		if Vector2.new(x - spot.X, z - spot.Z).Magnitude < reach then
			return true
		end
	end
	for _, spot in WorldBuilder.Caves do
		if Vector2.new(x - spot.X, z - spot.Z).Magnitude < 28 then
			return true
		end
	end
	for _, spot in WorldBuilder.Houses do
		if Vector2.new(x - spot.X, z - spot.Z).Magnitude < 24 then
			return true
		end
	end
	return false
end

local function onPath(x, z)
	return (math.abs(x) < 9 or math.abs(z) < 9) and Vector2.new(x, z).Magnitude < 130
end

local DEAD = { Hearthwood = 0.06, Crags = 0.75, Fen = 0.45, Ruins = 0.25 } -- share of bare trees

local function spawnTree(ground)
	local model = Instance.new("Model")
	model.Name = "Tree"
	model:SetAttribute("Kind", "Tree")
	model:SetAttribute("Hits", Config.TreeHits)
	local scale = rng:NextNumber(0.85, 1.35)
	local base = CFrame.new(ground) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local dead = rng:NextNumber() < DEAD[Land.regionAt(ground.X, ground.Z)]
	-- Only the trunk blocks players and axes
	local trunk = Models.collider(
		model,
		"Trunk",
		Vector3.new(1.8 * scale, 12 * scale, 1.8 * scale),
		base * CFrame.new(0, 6 * scale - 0.5, 0)
	)
	model.PrimaryPart = trunk
	local stretch = Vector3.new(1, rng:NextNumber(0.9, 1.2), 1) * scale
	if dead then
		Models.place(model, "DeadTree", base * CFrame.new(0, -0.4, 0), stretch * 1.25)
	else
		-- Raised on a bare stem, so the branches do not hide the player
		local stem = make(
			model,
			"Stem",
			Vector3.new(6 * scale, 1.9 * scale, 1.9 * scale),
			base * CFrame.new(0, 2.5 * scale, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Color3.fromRGB(70, 48, 36),
			Enum.Material.Wood,
			false
		)
		stem.Shape = Enum.PartType.Cylinder
		Models.place(model, "Spruce", base * CFrame.new(0, 3.2 * scale, 0), stretch)
	end
	return model
end

local function spawnRock(kind, ground)
	local model = Instance.new("Model")
	model.Name = kind
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Hits", 3)
	local base = CFrame.new(ground) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
	local rock = Models.place(model, "Rock", base * CFrame.new(0, -0.4, 0), 1.05, true)
	model.PrimaryPart = rock
	local vein = Config.Items[kind].Color
	for i = 1, 4 do
		local angle = i * 1.6
		make(
			model,
			"Vein",
			Vector3.new(0.8, 1.5, 0.8),
			base * CFrame.new(math.cos(angle) * 1.7, 1.3 + i * 0.4, math.sin(angle) * 1.5) * CFrame.Angles(i, i, 0),
			vein,
			kind == "Coal" and Enum.Material.Slate or kind == "Gold" and Enum.Material.Foil or Enum.Material.Metal,
			false
		)
	end
	return model
end

-- region: only there (Land)
local function findSpot(minRadius, maxRadius, margin, region)
	for _ = 1, region and 160 or 60 do
		local angle = rng:NextNumber(0, math.pi * 2)
		-- sqrt keeps the density even across the ring
		local radius = math.sqrt(rng:NextNumber(minRadius ^ 2, maxRadius ^ 2))
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		if (not region or Land.regionAt(x, z) == region) and not nearLandmark(x, z, margin) and not onPath(x, z) and not Land.inBog(x, z, 2) then
			return Items.groundAt(x, z)
		end
	end
	return nil
end

-- The first time: the lid swings up around its back edge
local function openChest(stash, model)
	model:SetAttribute("Opened", true)
	stash.Prompt.HoldDuration = 0
	local lid = model.Lid
	local hinge = CFrame.new(0, -lid.Size.Y / 2, lid.Size.Z / 2)
	lid.CFrame *= hinge * CFrame.Angles(1.2, 0, 0) * hinge:Inverse()
	Stashes.add(stash, "Iron", rng:NextInteger(2, 4))
	Stashes.add(stash, "Coal", rng:NextInteger(1, 2))
	if rng:NextNumber() < 0.5 then
		Stashes.add(stash, "Bandage", 1)
	end
	State.fx("chest", stash.At)
end

local function spawnChest(spot)
	local model = Instance.new("Model")
	model.Name = "Chest"
	local base = CFrame.new(spot.Position)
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
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = "Chest"
	prompt.HoldDuration = 0.8
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	local stash
	stash = Stashes.new({ Title = "Chest", At = body.Position, Body = model, Prompt = prompt, Whole = true, HideEmpty = true, First = function()
		openChest(stash, model)
	end })
	prompt.Triggered:Connect(function(player)
		Stashes.open(player, stash)
	end)
	model.Parent = folder
end

-- Berry bushes. Picked bare, they are full again after a night
local bushes = {}
-- Where berries hang, seen from the middle of the bush: turn, height. All around, so there are some on every side
local BERRY_SPOTS = { { 0, 0.35 }, { 38, -0.2 }, { 75, 0.6 }, { 110, 0.05 }, { 150, 0.4 }, { 185, -0.25 }, { 220, 0.55 }, { 255, 0.1 }, { 290, 0.4 }, { 325, 0 } }

local function spawnBush(ground)
	local model = Instance.new("Model")
	model.Name = "Bush"
	local base = CFrame.new(ground) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
	local body
	if game:GetService("ReplicatedStorage").Models:FindFirstChild("Bush") then
		body = Models.place(model, "Bush", base * CFrame.new(0, -0.2, 0), rng:NextNumber(1.2, 1.5))
	else
		body = make(model, "Leaves", Vector3.new(3.6, 3.6, 3.6), base * CFrame.new(0, 1.3, 0), Color3.fromRGB(62, 98, 52), Enum.Material.Grass, false)
		body.Shape = Enum.PartType.Ball
	end
	model.PrimaryPart = body
	local berries = {}
	for i, spot in BERRY_SPOTS do
		local turn, up = math.rad(spot[1]), spot[2]
		local side = math.sqrt(1 - up * up)
		local half = body.Size / 2 * 0.88
		local at = body.CFrame * CFrame.new(math.cos(turn) * side * half.X, up * half.Y, math.sin(turn) * side * half.Z)
		local size = 0.6 + i % 3 * 0.08
		local berry = make(model, "Berry", Vector3.new(size, size, size), at, Color3.fromRGB(226, 32, 48), Enum.Material.SmoothPlastic, false)
		berry.Shape = Enum.PartType.Ball
		berry.CastShadow = false
		table.insert(berries, berry)
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick"
	prompt.ObjectText = "Berries"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	local bush = { Prompt = prompt, Berries = berries, Bare = false }
	prompt.Triggered:Connect(function(player)
		if bush.Bare or not State.isAlive(player) or not State.isRunning() then
			return
		end
		bush.Bare = true
		prompt.Enabled = false
		for _, berry in berries do
			berry.Transparency = 1
		end
		State.fx("search", body.Position)
		Items.drop("Berries", ground + Vector3.new(0, 2, 0), Config.BerriesPerBush)
	end)
	table.insert(bushes, bush)
	model.Parent = folder
end

local function ripen()
	for _, bush in bushes do
		if bush.Bare and rng:NextNumber() < 0.6 then
			bush.Bare = false
			bush.Prompt.Enabled = true
			for _, berry in bush.Berries do
				berry.Transparency = 0
			end
		end
	end
end

-- No wall, tower or crate of the keep within reach
local roomParams = OverlapParams.new()
roomParams.FilterType = Enum.RaycastFilterType.Include
local function clearOf(ground)
	roomParams.FilterDescendantsInstances = { workspace.World }
	return #workspace:GetPartBoundsInBox(CFrame.new(ground + Vector3.new(0, 4, 0)), Vector3.new(7, 6, 7), roomParams) == 0
end

function Resources.reset()
	folder:ClearAllChildren()
	table.clear(felled)
	table.clear(bushes)

	-- A few that can be seen from the fire, each on its own side
	local home = Config.HomeBushes
	local side = rng:NextNumber(0, math.pi * 2)
	for i = 1, home.Amount do
		for try = 1, 40 do
			local angle = side + i * math.pi * 2 / home.Amount + rng:NextNumber(-0.9, 0.9)
			local far = rng:NextNumber(home.From, home.To)
			local x, z = math.cos(angle) * far, math.sin(angle) * far
			local ground = Items.groundAt(x, z)
			if math.abs(x) > 10 and math.abs(z) > 10 and clearOf(ground) then
				spawnBush(ground)
				break
			end
		end
	end

	for i = 1, Config.Bushes do
		-- A third of them close to the keep, for the first hungry days
		local near = i <= Config.Bushes / 3
		local ground = findSpot(near and 64 or 130, near and 125 or 650, 24)
		if ground then
			spawnBush(ground)
		end
	end

	for _, ring in Config.Trees do
		for i = 1, ring[3] do
			local ground = findSpot(ring[1], ring[2], 26)
			if ground then
				spawnTree(ground).Parent = folder
			end
			if i % 60 == 0 then
				task.wait()
			end
		end
	end

	for _, batch in Config.Rocks do
		for _ = 1, batch[4] do
			local ground = findSpot(batch[2], batch[3], 24, batch[5])
			if ground then
				spawnRock(batch[1], ground).Parent = folder
			end
		end
	end

	-- Only to look at
	for name, amount in { Fern = 150, Mushrooms = 80 } do
		for i = 1, amount do
			local ground = findSpot(60, 655, 18, name == "Mushrooms" and i % 2 == 0 and "Fen" or nil)
			if ground then
				local turned = CFrame.new(ground) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
				Models.place(folder, name, turned, rng:NextNumber(0.8, 1.5)).CastShadow = false
			end
		end
	end

	for _, spot in workspace.World:GetDescendants() do
		if spot.Name == "ChestSpot" then
			spawnChest(spot)
		end
	end
end

-- Called when an axe hits a tree or rock. player: nobody when the light clears its way
function Resources.hit(model, damage, player)
	local hits = model:GetAttribute("Hits")
	if not hits or hits <= 0 then
		return
	end
	local kind = model:GetAttribute("Kind")
	local pick = kind ~= "Tree" and player and player:GetAttribute("Own_Pickaxe")
	hits -= damage * (pick and 2 or 1)
	model:SetAttribute("Hits", hits)
	local at = model.PrimaryPart.Position
	State.fx(kind == "Tree" and "chop" or "mine", at)
	if hits > 0 then
		return
	end

	local ground = Items.groundAt(at.X, at.Z)
	table.insert(felled, { Kind = kind, Ground = ground })
	if kind == "Tree" then
		model:SetAttribute("Felled", true)
		State.fx("fell", at)
		task.spawn(function()
			local pivot = CFrame.new(ground) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			local offset = pivot:ToObjectSpace(model:GetPivot())
			for step = 1, 14 do
				if not model.Parent then
					return
				end
				model:PivotTo(pivot * CFrame.Angles((step / 14) ^ 2 * 1.5, 0, 0) * offset)
				task.wait(0.04)
			end
			model:Destroy()
			if State.isRunning() then
				Items.drop("Log", ground, Config.LogsPerTree + State.mods.ExtraLogs)
			end
		end)
	else
		model:Destroy()
		Items.drop(kind, ground, Config.PerRock[kind] + (pick and 1 or 0))
	end
end

-- What moves outwards with the light needs room: trees and rocks in its way give up what they hold
local wayParams = OverlapParams.new()
wayParams.FilterType = Enum.RaycastFilterType.Include
function Resources.clear(cframe, size)
	wayParams.FilterDescendantsInstances = { folder }
	local found = {}
	for _, part in workspace:GetPartBoundsInBox(cframe * CFrame.new(0, 5, 0), Vector3.new(size.X, 12, size.Z), wayParams) do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and (model:GetAttribute("Hits") or 0) > 0 then
			found[model] = true
		end
	end
	for model in found do
		Resources.hit(model, math.huge)
	end
end

-- Nothing grows into a wall
local function taken(ground)
	local world = workspace:FindFirstChild("World")
	wayParams.FilterDescendantsInstances = { workspace:FindFirstChild("Built"), world and world:FindFirstChild("Keep") }
	return #workspace:GetPartBoundsInRadius(ground + Vector3.new(0, 3, 0), 4, wayParams) > 0
end

-- Every dawn part of what was cut grows back
function Resources.regrow()
	ripen()
	for i = #felled, 1, -1 do
		local entry = felled[i]
		if rng:NextNumber() < 0.4 and not taken(entry.Ground) then
			table.remove(felled, i)
			local model = entry.Kind == "Tree" and spawnTree(entry.Ground) or spawnRock(entry.Kind, entry.Ground)
			model.Parent = folder
		end
	end
end

return Resources
