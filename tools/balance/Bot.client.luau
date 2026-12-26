-- Test only: plays Grimwatch like an average person, to measure the balance.
-- It uses the same remotes and prompts as a player. Never part of the real place.

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local run = ReplicatedStorage:WaitForChild("RunState")
local action = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action")
local me = Players.LocalPlayer
local world = workspace:WaitForChild("World")
local resources = workspace:WaitForChild("Resources")
local enemies = workspace:WaitForChild("Enemies")
local loot = workspace:WaitForChild("GroundItems")
local rng = Random.new()
local role = (tonumber(me.Name:match("^Player(%d+)$")) or 1) % 3 -- 1 fuel, 2 food and iron, 0 explorer

local TICK = 0.1
local doing = ""
local function status(text)
	if doing ~= text then
		doing = text
		me:SetAttribute("Bot", text)
		action:FireServer("BotStatus", text) -- ignored by the game, read by the test log
	end
end

local function attr(name)
	return me:GetAttribute(name) or 0
end
local function inv(id)
	return attr("Inv_" .. id)
end
local function body()
	local character = me.Character
	return character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
end
local function flat(a, b)
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end
local function left()
	return run:GetAttribute("PhaseEndsAt") - workspace:GetServerTimeNow()
end

-- Walking ---------------------------------------------------------------------

local walk = { Next = 0, Checked = 0 }
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
sight.RespectCanCollide = true

local function goTo(goal, stop)
	local root, humanoid = body()
	if flat(goal, root.Position) <= stop then
		return true
	end
	local now = os.clock()
	if now - walk.Checked > 1.2 then
		if walk.At and walk.Busy and flat(walk.At, root.Position) < 1.5 then
			humanoid.Jump = true
			walk.Path = nil
			walk.Detour = root.Position + Vector3.new(rng:NextNumber(-9, 9), 0, rng:NextNumber(-9, 9))
			walk.DetourUntil = now + 0.8
		end
		walk.At, walk.Checked = root.Position, now
	end
	walk.Busy = true
	if walk.Detour and now < walk.DetourUntil then
		humanoid:MoveTo(walk.Detour)
		return false
	end
	local ignore = { enemies, loot }
	for _, other in Players:GetPlayers() do
		table.insert(ignore, other.Character)
	end
	sight.FilterDescendantsInstances = ignore
	local way = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z)
	local reach = math.max(way.Magnitude - stop - 1, 0.1)
	if not workspace:Spherecast(root.Position + Vector3.yAxis * 0.5, 1.2, way.Unit * reach, sight) then
		walk.Path = nil
		humanoid:MoveTo(goal)
		return false
	end
	if (not walk.Path or flat(walk.Goal, goal) > 6 or now > walk.Next) and not walk.Computing then
		walk.Computing = true
		task.spawn(function()
			local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentCanJump = true })
			local ok = pcall(path.ComputeAsync, path, root.Position, goal)
			walk.Path = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or nil
			walk.Point, walk.Goal, walk.Next, walk.Computing = 2, goal, os.clock() + 4, false
		end)
	end
	local point = walk.Path and walk.Path[walk.Point]
	while point and flat(point.Position, root.Position) < 3 do
		walk.Point += 1
		point = walk.Path[walk.Point]
	end
	if point and point.Action == Enum.PathWaypointAction.Jump then
		humanoid.Jump = true
	end
	humanoid:MoveTo(point and point.Position or goal)
	return false
end

local function stand()
	local root, humanoid = body()
	walk.Busy = false
	humanoid:MoveTo(root.Position)
end

local function face(at)
	local root = body()
	local look = Vector3.new(at.X, root.Position.Y, at.Z)
	if (look - root.Position).Magnitude > 0.2 then
		root.CFrame = CFrame.lookAt(root.Position, look) * CFrame.Angles(0, rng:NextNumber(-0.25, 0.25), 0)
	end
end

local nextSwing = 0
local function swing(at)
	if os.clock() < nextSwing then
		return
	end
	local weapon = Config.Weapons[me:GetAttribute("Equipped")]
	nextSwing = os.clock() + weapon.Cooldown + rng:NextNumber(0.02, 0.25)
	face(at)
	action:FireServer("Swing")
end

local function equip(weapon)
	if me:GetAttribute("Equipped") ~= weapon and (weapon == "Axe" or me:GetAttribute("HasSword")) then
		action:FireServer("Equip", weapon)
		task.wait(0.15)
	end
end

local function part(prompt)
	return prompt.Parent.Position
end

-- Holds a prompt when it is close. True once it was used
local function use(prompt, stop)
	if not goTo(part(prompt), stop or 6) then
		return false
	end
	stand()
	local camera = workspace.CurrentCamera
	camera.CFrame = CFrame.lookAt(camera.CFrame.Position, part(prompt))
	task.wait(rng:NextNumber(0.25, 0.5))
	if prompt.Parent and prompt.Enabled then
		prompt:InputHoldBegin()
		task.wait(prompt.HoldDuration + 0.15)
		prompt:InputHoldEnd()
		task.wait(0.15)
	end
	return true
end

local function stationPrompt(place, name)
	return world[place][name]:FindFirstChildOfClass("ProximityPrompt")
end

-- Choosing ----------------------------------------------------------------------

local skip = {} -- targets that did not work out
local function nearest(folder, test, limit)
	local root = body()
	local best, bestScore = nil, math.huge
	for _, object in folder:GetChildren() do
		if (skip[object] or 0) < os.clock() and test(object) then
			local at = object:IsA("Model") and object.PrimaryPart and object.PrimaryPart.Position or object:IsA("BasePart") and object.Position
			if at and flat(at, Vector3.zero) < run:GetAttribute("WorldRadius") - 6 then
				local score = flat(at, root.Position) + flat(at, Vector3.zero) * 0.35
				for _, other in Players:GetPlayers() do
					local theirs = other ~= me and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
					if theirs and flat(theirs.Position, at) < 9 then
						score += 45 -- somebody is already on it
					end
				end
				if score < bestScore and flat(at, root.Position) < (limit or 400) then
					best, bestScore = object, score
				end
			end
		end
	end
	return best
end

local function resource(kind)
	return nearest(resources, function(model)
		return model:GetAttribute("Kind") == kind and (model:GetAttribute("Hits") or 0) > 0
	end)
end

local target, targetSince = nil, 0
local function keep(new)
	if new ~= target then
		target, targetSince = new, os.clock()
	elseif os.clock() - targetSince > 25 and target then
		skip[target] = os.clock() + 60
		target = nil
	end
	return target
end

local function harvest(kind)
	local model = target
	if not (model and model.Parent and model:GetAttribute("Kind") == kind and (model:GetAttribute("Hits") or 0) > 0) then
		model = resource(kind)
	end
	model = keep(model)
	if not model then
		return false
	end
	status("harvest " .. kind)
	equip("Axe")
	local at = model.PrimaryPart.Position
	if goTo(at, kind == "Tree" and 4 or 5.5) then
		stand()
		swing(at)
	end
	return true
end

local function space()
	return attr("SatchelCap") - attr("SatchelUsed")
end

local function wants(id)
	if id == "Log" then
		return inv("Log") < math.max(5, attr("SatchelCap") * 0.6)
	elseif id == "RawMeat" then
		return inv("RawMeat") + inv("CookedMeat") < 3
	end
	return true
end

local function pickUp(limit)
	if space() <= 0 then
		return false
	end
	local item = nearest(loot, function(object)
		return wants(object:GetAttribute("ItemId"))
	end, limit)
	local prompt = item and item:FindFirstChildOfClass("ProximityPrompt")
	if not prompt then
		return false
	end
	status("pick up")
	if use(prompt, 6) and item.Parent then
		skip[item] = os.clock() + 8
	end
	return true
end

local function threat()
	local root = body()
	local best, bestDistance, kind = nil, 24, nil
	for _, model in enemies:GetChildren() do
		if model.Name ~= "Squire" and model.PrimaryPart then
			local distance = flat(model.PrimaryPart.Position, root.Position)
			local raider = model.Name == "Oathbroken"
			local relevant = raider and (distance < 24 or flat(model.PrimaryPart.Position, Vector3.zero) < 45) or model:GetAttribute("Hunting")
			if raider then
				distance *= 0.5
			end
			if relevant and distance < bestDistance then
				best, bestDistance, kind = model, distance, model.Name
			end
		end
	end
	return best, kind
end

local function fight(model, kind)
	status("fight " .. kind)
	equip("Sword")
	local root, humanoid = body()
	local at = model.PrimaryPart.Position
	local distance = flat(at, root.Position)
	local weapon = Config.Weapons[me:GetAttribute("Equipped")]
	-- A hurt player steps back between swings
	if attr("Health") < 50 and distance < 9 and os.clock() < nextSwing then
		local away = Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z)
		if flat(root.Position, Vector3.zero) > 30 then
			away = -Vector3.new(root.Position.X, 0, root.Position.Z)
		end
		humanoid:MoveTo(root.Position + (away.Magnitude > 0.1 and away.Unit or Vector3.xAxis) * 12)
	elseif goTo(at, weapon.Range * 0.7) then
		swing(at)
	elseif distance < weapon.Range then
		swing(at)
	end
end

local function hunt()
	local wolf = nearest(enemies, function(model)
		return model.Name == "Wolf"
	end)
	if not wolf then
		return false
	end
	status("hunt")
	goTo(wolf.PrimaryPart.Position, 6)
	return true
end

local function chest()
	local model = nearest(resources, function(object)
		return object.Name == "Chest" and not object:GetAttribute("Opened")
	end)
	local link = model and model:FindFirstChild("Prompt")
	if not link or not link.Value then
		return false
	end
	status("chest")
	use(link.Value, 6)
	return true
end

local function rescue()
	local squire = enemies:FindFirstChild("Squire")
	local prompt = squire and squire:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not prompt or run:GetAttribute("WorldRadius") < 195 then
		return false
	end
	status("rescue")
	use(prompt, 6)
	return true
end

-- At home -------------------------------------------------------------------------

local function stock(id)
	return run:GetAttribute("Stock_" .. id) or 0
end

local function craftable()
	for _, recipe in Config.Recipes do
		local id = recipe.Id
		local want = (id == "Sword" and not me:GetAttribute("HasSword"))
			or (id == "Satchel2" and attr("SatchelCap") < Config.SatchelTiers[2])
			or (id == "Satchel3" and attr("SatchelCap") == Config.SatchelTiers[2])
			or (id == "Bandage" and attr("Kit_Bandage") < 2 and attr("SatchelCap") >= Config.SatchelTiers[2])
		if want then
			local enough = true
			for item, amount in recipe.Cost do
				enough = enough and stock(item) >= amount
			end
			if enough then
				return id
			end
		end
	end
	return nil
end

local function someoneNeedsLogs()
	if stock("Log") >= 4 then
		return false
	end
	for _, player in Players:GetPlayers() do
		if not player:GetAttribute("HasSword") and stock("Iron") + (player:GetAttribute("Inv_Iron") or 0) >= 3 then
			return true
		end
	end
	return false
end

-- Things to do in the keep. True while there is one
local function chores()
	local fuel = run:GetAttribute("BeaconFuel")
	local carried = inv("Log") + inv("Coal")
	local night = run:GetAttribute("Phase") == "Night"
	if inv("RawMeat") > 0 then
		status("cook")
		use(stationPrompt("Cauldron", "CookCore"), 7)
		return true
	end
	-- The first logs go into a sword, unless the fire is dying
	if inv("Log") >= 4 and fuel > 35 and someoneNeedsLogs() then
		status("store")
		use(stationPrompt("Stockpile", "StockCore"), 7)
		return true
	end
	-- By night the logs are saved until the fire needs them
	if carried > 0 and fuel < (night and 62 or 78) then
		status("feed")
		use(stationPrompt("Beacon", "Bowl"), 9)
		return true
	end
	if inv("Iron") + inv("Pelt") > 0 then
		if carried > 0 and not night then
			status("feed")
			use(stationPrompt("Beacon", "Bowl"), 9)
			return true
		elseif not (night and carried > 0) then
			status("store")
			use(stationPrompt("Stockpile", "StockCore"), 7)
			return true
		end
	end
	local id = craftable()
	if id then
		status("craft")
		if goTo(world.Forge.ForgeCore.Position, 12) then
			stand()
			task.wait(rng:NextNumber(0.8, 1.6)) -- reading the panel
			action:FireServer("Craft", id)
			task.wait(0.3)
		end
		return true
	end
	if carried > 0 and not night and left() > 40 then
		status("feed")
		use(stationPrompt("Beacon", "Bowl"), 9)
		return true
	end
	return false
end

-- Order of the day --------------------------------------------------------------------

local function dayWork()
	local fuel = run:GetAttribute("BeaconFuel")
	local wood = inv("Log") * Config.Fuel.Log + inv("Coal") * Config.Fuel.Coal
	local meat = inv("RawMeat") + inv("CookedMeat")
	if pickUp(26) then
		return
	end
	if run:GetAttribute("Squire") == "Following" then
		-- The guide goes home
		local squire = enemies:FindFirstChild("Squire")
		local root = body()
		if squire and squire.PrimaryPart and flat(squire.PrimaryPart.Position, root.Position) < 16 then
			status("lead squire home")
			goTo(Vector3.new(0, 0, 18), 6)
			return
		end
	end
	if attr("Hunger") < 70 and meat == 0 and hunt() then
		return
	end
	if fuel + wood < (role == 1 and 100 or 75) and harvest("Tree") then
		return
	end
	if run:GetAttribute("Squire") == "Lost" and (role == 0 or #Players:GetPlayers() == 1) and attr("Health") > 70 and left() > 70 and rescue() then
		return
	end
	local needIron = not me:GetAttribute("HasSword") or attr("SatchelCap") < Config.SatchelTiers[3]
	if needIron and stock("Iron") + inv("Iron") < 9 then
		if left() > 50 and chest() then
			return
		end
		if harvest("Iron") then
			return
		end
	end
	if attr("SatchelCap") < Config.SatchelTiers[3] and stock("Pelt") + inv("Pelt") < 7 and attr("Health") > 60 and hunt() then
		return
	end
	if role == 2 and harvest("Coal") then
		return
	end
	harvest("Tree")
end

local lastNeed = 0
local function think()
	local root = body()
	local phase = run:GetAttribute("Phase")
	local fromHome = flat(root.Position, Vector3.zero)
	local safe = fromHome < run:GetAttribute("SafeRadius") and run:GetAttribute("BeaconFuel") > 0

	if (run:GetAttribute("VowOffer") or 0) ~= 0 then
		action:FireServer("Vow", 1)
	end
	if os.clock() > lastNeed then
		lastNeed = os.clock() + 1.5
		if attr("Health") < 45 and attr("Kit_Bandage") > 0 then
			action:FireServer("Bandage")
		end
		if attr("Hunger") < 55 and inv("CookedMeat") > 0 or attr("Hunger") < 12 and inv("RawMeat") > 0 and attr("Health") > 25 then
			action:FireServer("Eat")
		end
	end

	-- The King
	local king = workspace:FindFirstChild("HollowKing")
	local kingAt = king and king.PrimaryPart and king.PrimaryPart.Position
	if me:GetAttribute("Hunted") and kingAt then
		if flat(kingAt, root.Position) < 26 and attr("Lantern") > 25 then
			status("lantern")
			stand()
			face(kingAt)
			if not me:GetAttribute("LanternOn") then
				action:FireServer("Lantern")
			end
			task.wait(0.35)
		end
		status("run from the King")
		goTo(Vector3.zero, 16)
		return
	elseif me:GetAttribute("LanternOn") then
		action:FireServer("Lantern")
		task.wait(0.2)
	end

	-- A fallen friend
	for _, other in Players:GetPlayers() do
		local theirs = other ~= me and other:GetAttribute("Status") == "Downed" and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		local prompt = theirs and theirs:FindFirstChild("RevivePrompt")
		if prompt and flat(theirs.Position, root.Position) < 200 then
			status("revive")
			use(prompt, 5)
			return
		end
	end

	local enemy, kind = threat()
	if enemy then
		if kind == "Wolf" and attr("Health") < 35 and not safe then
			status("flee")
			goTo(Vector3.zero, 20)
			return
		end
		if not (kind == "Wolf" and safe) then
			fight(enemy, kind)
			return
		end
	end

	local goHome = phase == "Night" and run:GetAttribute("BeaconFuel") > 0
		or phase == "Day" and left() < fromHome / 14 + 9
		or attr("Health") < 40
	local full = space() <= 0 or inv("Log") >= math.max(5, attr("SatchelCap") * 0.6)
	if fromHome < 40 and chores() then
		return
	end
	if goHome or full then
		-- Out of wood in the dark: the first night is safe enough, later it is a gamble
		local fuel = run:GetAttribute("BeaconFuel")
		if phase == "Night" and fuel < 14 and left() > 12 and inv("Log") + inv("Coal") == 0 then
			if not pickUp(80) then
				harvest("Tree")
			end
			status("night wood")
			return
		end
		if phase == "Night" and pickUp(30) then
			return
		end
		status(goHome and "home" or "carry home")
		if goTo(Vector3.new(0, 0, 0), 17) then
			stand()
		end
		return
	end
	dayWork()
end

task.wait(3)
while true do
	task.wait(TICK)
	local root, humanoid = body()
	local phase = run:GetAttribute("Phase")
	if root and humanoid and me:GetAttribute("Status") == "Alive" and (phase == "Day" or phase == "Night") then
		local ok, message = xpcall(think, debug.traceback)
		if not ok then
			warn("[Bot] " .. message)
			task.wait(1)
		end
	else
		status("waiting")
	end
end
