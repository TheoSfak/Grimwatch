-- Trees, ore, coal seams and chests. Rebuilt at the start of every run.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local WorldBuilder = require(script.Parent.WorldBuilder)

local Resources = {}

local folder = Instance.new("Folder")
folder.Name = "Resources"
folder.Parent = workspace
Resources.folder = folder

local TREE_COUNT = 430
local TRUNK = Color3.fromRGB(78, 56, 40)
local LEAVES = { Color3.fromRGB(44, 74, 50), Color3.fromRGB(54, 86, 54), Color3.fromRGB(38, 64, 52) }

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
	local height = 13 * scale
	local trunk = make(
		model,
		"Trunk",
		Vector3.new(1.7 * scale, height, 1.7 * scale),
		base * CFrame.new(0, height / 2 - 0.5, 0),
		TRUNK,
		Enum.Material.Wood,
		true
	)
	model.PrimaryPart = trunk
	if dead then
		for i = 1, 3 do
			local branch = CFrame.new(0, height * (0.45 + i * 0.14), 0) * CFrame.Angles(0, i * 2.2, 0.9)
			make(model, "Branch", Vector3.new(0.6, 5 * scale, 0.6), base * branch * CFrame.new(0, 2.2, 0), TRUNK, Enum.Material.Wood, false)
		end
	else
		local color = LEAVES[rng:NextInteger(1, #LEAVES)]
		for i, width in { 10, 7.6, 4.8 } do
			make(
				model,
				"Leaves",
				Vector3.new(width * scale, 3.4 * scale, width * scale),
				base * CFrame.new(0, height * 0.42 + i * 3.1 * scale, 0) * CFrame.Angles(0, i * 0.5, 0),
				color:Lerp(Color3.new(0, 0, 0), 0.08 * (3 - i)),
				Enum.Material.Grass,
				false
			)
		end
	end
	return model
end

local function spawnRock(kind, ground)
	local model = Instance.new("Model")
	model.Name = kind
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Hits", 3)
	local base = CFrame.new(ground) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
	local rock = make(model, "Rock", Vector3.new(5, 4, 4.4), base * CFrame.new(0, 1.2, 0) * CFrame.Angles(0.3, 0, 0.25), Color3.fromRGB(86, 86, 92), Enum.Material.Slate, true)
	model.PrimaryPart = rock
	local vein = Config.Items[kind].Color
	for i = 1, 4 do
		local angle = i * 1.6
		make(
			model,
			"Vein",
			Vector3.new(1.3, 1.3, 1.3),
			base * CFrame.new(math.cos(angle) * 2.1, 1.4 + i * 0.4, math.sin(angle) * 1.9) * CFrame.Angles(i, i, 0),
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
	model.Lid.CFrame *= CFrame.new(0, 0.8, 1.1) * CFrame.Angles(1.1, 0, 0)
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
	local wood, iron = Color3.fromRGB(110, 74, 44), Color3.fromRGB(180, 140, 60)
	local body = make(model, "Body", Vector3.new(4, 2, 2.6), base * CFrame.new(0, 1, 0), wood, Enum.Material.WoodPlanks, true)
	make(model, "Lid", Vector3.new(4.2, 0.9, 2.8), base * CFrame.new(0, 2.4, 0), wood, Enum.Material.WoodPlanks, false)
	make(model, "Lock", Vector3.new(0.7, 0.9, 0.3), base * CFrame.new(0, 1.8, -1.4), iron, Enum.Material.Metal, false)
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
