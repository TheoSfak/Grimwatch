-- Trees, ore, coal seams and chests. Rebuilt at the start of every run.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local WorldBuilder = require(script.Parent.WorldBuilder)
local Models = require(script.Parent.Models)

local Resources = {}

local folder = Instance.new("Folder")
folder.Name = "Resources"
folder.Parent = workspace
Resources.folder = folder

local TREE_COUNT = 430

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
		local reach = name == "Keep" and 60 or margin
		if Vector2.new(x - spot.X, z - spot.Z).Magnitude < reach then
			return true
		end
	end
	for _, spot in WorldBuilder.Caves do
		if Vector2.new(x - spot.X, z - spot.Z).Magnitude < 28 then
			return true
		end
	end
	return false
end

local function onPath(x, z)
	return (math.abs(x) < 9 or math.abs(z) < 9) and Vector2.new(x, z).Magnitude < 130
end

local function spawnTree(ground)
	local model = Instance.new("Model")
	model.Name = "Tree"
	model:SetAttribute("Kind", "Tree")
	model:SetAttribute("Hits", Config.TreeHits)
	local scale = rng:NextNumber(0.85, 1.35)
	local base = CFrame.new(ground) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local distance = Vector2.new(ground.X, ground.Z).Magnitude
	local dead = distance > 220 and rng:NextNumber() < 0.45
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
			kind == "Iron" and Enum.Material.Metal or Enum.Material.Slate,
			false
		)
	end
	return model
end

local function findSpot(minRadius, maxRadius, margin)
	for _ = 1, 60 do
		local angle = rng:NextNumber(0, math.pi * 2)
		-- sqrt keeps the density even across the ring
		local radius = math.sqrt(rng:NextNumber(minRadius ^ 2, maxRadius ^ 2))
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		if not nearLandmark(x, z, margin) and not onPath(x, z) then
			return Items.groundAt(x, z)
		end
	end
	return nil
end

local function openChest(player, model)
	if not State.isAlive(player) or not State.isRunning() or model:GetAttribute("Opened") then
		return
	end
	model:SetAttribute("Opened", true)
	model.Prompt.Value.Enabled = false
	-- Swing the lid up around its back edge
	local lid = model.Lid
	local hinge = CFrame.new(0, -lid.Size.Y / 2, lid.Size.Z / 2)
	lid.CFrame *= hinge * CFrame.Angles(1.2, 0, 0) * hinge:Inverse()
	local at = model.PrimaryPart.Position + Vector3.new(0, -0.5, 0)
	local front = at + model.PrimaryPart.CFrame.LookVector * 3
	Items.drop("Iron", front, rng:NextInteger(2, 4))
	Items.drop("Coal", front, rng:NextInteger(1, 2))
	if rng:NextNumber() < 0.5 then
		player:SetAttribute("Kit_Bandage", (player:GetAttribute("Kit_Bandage") or 0) + 1)
		State.notify("You found a bandage", "good", player)
	end
	State.fx("chest", at)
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
	prompt.Triggered:Connect(function(player)
		openChest(player, model)
	end)
	prompt.Parent = body
	local link = Instance.new("ObjectValue")
	link.Name = "Prompt"
	link.Value = prompt
	link.Parent = model
	model.Parent = folder
end

function Resources.reset()
	folder:ClearAllChildren()
	table.clear(felled)

	for i = 1, TREE_COUNT do
		local ground = findSpot(62, 345, 26)
		if ground then
			spawnTree(ground).Parent = folder
		end
		if i % 60 == 0 then
			task.wait()
		end
	end

	-- { kind, inner radius, outer radius, amount }: something useful in every ring
	for _, batch in
		{
			{ "Iron", 65, 130, 7 },
			{ "Coal", 65, 130, 7 },
			{ "Iron", 145, 225, 10 },
			{ "Coal", 145, 225, 9 },
			{ "Iron", 235, 320, 12 },
			{ "Coal", 235, 320, 10 },
		}
	do
		for _ = 1, batch[4] do
			local ground = findSpot(batch[2], batch[3], 24)
			if ground then
				spawnRock(batch[1], ground).Parent = folder
			end
		end
	end

	for _, spot in workspace.World:GetDescendants() do
		if spot.Name == "ChestSpot" then
			spawnChest(spot)
		end
	end
end

-- Called when an axe hits a tree or rock
function Resources.hit(model, damage)
	local hits = model:GetAttribute("Hits")
	if not hits or hits <= 0 then
		return
	end
	hits -= damage
	model:SetAttribute("Hits", hits)
	local kind = model:GetAttribute("Kind")
	local at = model.PrimaryPart.Position
	State.fx(kind == "Tree" and "chop" or "mine", at)
	if hits > 0 then
		return
	end

	local ground = Items.groundAt(at.X, at.Z)
	table.insert(felled, { Kind = kind, Ground = ground })
	if kind == "Tree" then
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
		Items.drop(kind, ground, kind == "Iron" and 2 or 1)
	end
end

-- Every dawn part of what was cut grows back
function Resources.regrow()
	for i = #felled, 1, -1 do
		local entry = felled[i]
		if rng:NextNumber() < 0.4 then
			table.remove(felled, i)
			local model = entry.Kind == "Tree" and spawnTree(entry.Ground) or spawnRock(entry.Kind, entry.Ground)
			model.Parent = folder
		end
	end
end

return Resources
