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
local Building = require(ReplicatedStorage:WaitForChild("Building"))
local rng = Random.new()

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

local walk = { Next = 0, Checked = 0, DetourUntil = 0 }
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
sight.RespectCanCollide = true

local function goTo(goal, stop)
	local root, humanoid = body()
	if flat(goal, root.Position) <= stop then
		return true
	end
	local now = os.clock()
	if now - walk.Checked > 0.6 then
		if walk.At and walk.Busy and flat(walk.At, root.Position) < 2 then
			-- Stuck: jump, and follow a path for a while even if the way looks clear
			humanoid.Jump = true
			walk.Stuck = (walk.Stuck or 0) + 1
			walk.PathUntil = now + 5
			walk.Next = 0
			if walk.Stuck % 3 == 0 then
				walk.Detour = root.Position + Vector3.new(rng:NextNumber(-12, 12), 0, rng:NextNumber(-12, 12))
				walk.DetourUntil = now + 0.7
			end
		else
			walk.Stuck = 0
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
	if now > (walk.PathUntil or 0) and not workspace:Spherecast(root.Position + Vector3.yAxis * 0.2, 1.5, way.Unit * reach, sight) then
		walk.Path = nil
		humanoid:MoveTo(goal)
		return false
	end
	if (not walk.Path or flat(walk.Goal, goal) > 6 or now > walk.Next) and not walk.Computing then
		walk.Computing = true
		task.spawn(function()
			local path = PathfindingService:CreatePath({ AgentRadius = 2.5, AgentCanJump = true })
			-- The goal itself is often inside a tree or a table, so aim for the ground in front of it
			local front = goal - way.Unit * math.max(stop - 0.5, 0)
			local ok = pcall(path.ComputeAsync, path, root.Position, Vector3.new(front.X, root.Position.Y, front.Z))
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

local function owns(id)
	return me:GetAttribute("Own_" .. id) == true
end

local function weaponInHand()
	local id = me:GetAttribute("Equipped")
	return Config.Weapons[owns(id .. "2") and id .. "2" or id]
end

local nextSwing = 0
local function swing(at)
	if os.clock() < nextSwing then
		return
	end
	local weapon = weaponInHand()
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
	local reach = run:GetAttribute("Phase") == "Night" and run:GetAttribute("SafeRadius") - 5 or run:GetAttribute("WorldRadius") - 6
	for _, object in folder:GetChildren() do
		if (skip[object] or 0) < os.clock() and test(object) then
			local at = object:IsA("Model") and object.PrimaryPart and object.PrimaryPart.Position or object:IsA("BasePart") and object.Position
			if at and flat(at, Vector3.zero) < reach then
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

local function meat()
	return inv("RawMeat") + inv("CookedMeat") + inv("Stew")
end

local function stock(id)
	return run:GetAttribute("Stock_" .. id) or 0
end

-- The next wish ---------------------------------------------------------------------

-- "Fire" is a fire level, "Table" a table level, anything else a recipe
local WISHES = {
	{ "Fire", 2 }, { "Table", 2 }, { "Sword" }, { "BedStraw" }, { "Satchel2" }, { "BedWood" }, { "Table", 3 }, { "BedGood" },
	{ "Fire", 3 }, { "Axe2" }, { "Satchel3" }, { "Armor" }, { "FarmPlot", 2 }, { "CookPot" }, { "Fire", 4 }, { "Table", 4 },
	{ "BedRoyal" }, { "Sword2" }, { "Mine", 1 }, { "Fire", 5 }, { "Table", 5 }, { "Armor2" }, { "Mine", 2 }, { "Fire", 6 },
}
local recipes = {}
for _, recipe in Config.Recipes do
	recipes[recipe.Id] = recipe
end

local function done(wish)
	local id, amount = wish[1], wish[2] or 1
	if id == "Fire" then
		return run:GetAttribute("BeaconLevel") >= amount
	elseif id == "Table" then
		return run:GetAttribute("TableLevel") >= amount
	elseif recipes[id].Kind == "Gear" then
		return owns(id)
	end
	return (run:GetAttribute("Built_" .. id) or 0) >= amount
end

local function nextWish()
	for _, wish in WISHES do
		if not done(wish) then
			return wish[1], wish[1] == "Table" and Config.TableUpgrades[wish[2]] or recipes[wish[1]] and recipes[wish[1]].Cost or {}
		end
	end
	return "Fire", {}
end

-- What is still missing, with and without what is in the satchels
local function missing(cost, withCarried)
	local list, any = {}, false
	for item, amount in cost do
		local have = stock(item)
		if withCarried then
			for _, player in Players:GetPlayers() do
				have += player:GetAttribute("Inv_" .. item) or 0
			end
		end
		if have < amount then
			list[item], any = amount - have, true
		end
	end
	return list, any
end

local function wants(id)
	if id == "Log" then
		return inv("Log") < attr("SatchelCap") - 1
	elseif id == "RawMeat" then
		return meat() < 3
	elseif id == "Turnip" then
		return inv("Turnip") < 2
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

-- Fighting --------------------------------------------------------------------------

local function threat()
	local root = body()
	local best, bestDistance = nil, 26
	for _, model in enemies:GetChildren() do
		if model:GetAttribute("Kind") == "Enemy" and model.PrimaryPart then
			local distance = flat(model.PrimaryPart.Position, root.Position)
			local raider = model.Name == "Oathbroken"
			if (raider or model:GetAttribute("Hunting")) and distance < bestDistance then
				best, bestDistance = model, distance
			end
		end
	end
	return best
end

-- An average player sees about half of the blows coming and steps back
local dodgeUntil, lastBlow = 0, {}
local function fight(model)
	status("fight " .. model.Name)
	equip("Sword")
	local root, humanoid = body()
	local at = model.PrimaryPart.Position
	local distance = flat(at, root.Position)
	local blow = model:GetAttribute("Attack") or 0
	if blow ~= (lastBlow[model] or 0) then
		lastBlow[model] = blow
		if rng:NextNumber() < 0.5 then
			dodgeUntil = os.clock() + 0.55
		end
	end
	if os.clock() < dodgeUntil and distance < 11 then
		local away = Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z)
		humanoid:MoveTo(root.Position + (away.Magnitude > 0.1 and away.Unit or Vector3.xAxis) * 12)
	elseif goTo(at, weaponInHand().Range * 0.75) or distance < weaponInHand().Range then
		swing(at)
	end
end

local function hunt(name)
	local prey = nearest(enemies, function(model)
		return model.Name == name and model:GetAttribute("Kind") == "Enemy"
	end)
	if not prey then
		return false
	end
	status("hunt " .. name)
	goTo(prey.PrimaryPart.Position, 6)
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

-- The lost children -------------------------------------------------------------------

local READY = {
	function() return me:GetAttribute("HasSword") end,
	function() return owns("Armor") end,
	function() return owns("Armor") and owns("Sword2") end,
	function() return owns("Armor") and owns("Sword2") end,
}

local function rescue()
	for index, info in Config.Children do
		local state = run:GetAttribute("Child" .. index)
		local x, z = run:GetAttribute("Child" .. index .. "X"), run:GetAttribute("Child" .. index .. "Z")
		if x and (state == "Lost" or state == "Key" or state == "Free") and READY[index]() then
			local at = Vector3.new(x, 0, z)
			local far = flat(at, body().Position) + flat(at, Vector3.zero)
			local fresh = attr("Health") > 75 and attr("Hunger") > 40
			if left() > far / 13 + (state == "Lost" and 30 or 8) and (fresh or state ~= "Lost") or walk.Child == index and left() > flat(at, Vector3.zero) / 12 + 10 then
				walk.Child = index
				status("rescue " .. info.Name)
				local kid = workspace.Children
				local name = state == "Free" and "CarryPrompt" or "LockPrompt"
				local best, bestDistance = nil, 40
				for _, prompt in kid:GetDescendants() do
					if prompt.Name == name and prompt.Enabled then
						local distance = flat(part(prompt), at)
						if distance < bestDistance then
							best, bestDistance = prompt, distance
						end
					end
				end
				if state ~= "Lost" and best then
					use(best, name == "CarryPrompt" and 5 or 8)
				else
					goTo(at - at.Unit * 24, 4) -- the keepers stand in front of the cave
				end
				return true
			end
		end
	end
	walk.Child = nil
	return false
end

-- At home -------------------------------------------------------------------------

local function place(id)
	local root = body()
	for ring = 20, 44, 4 do
		for step = 0, 23 do
			local angle = step * math.pi / 12
			local at = Vector3.new(math.cos(angle) * ring, 0, math.sin(angle) * ring)
			local cframe, allowed = Building.find(id, at, 0)
			if allowed then
				status("place " .. id)
				if goTo(cframe.Position, 12) then
					stand()
					task.wait(rng:NextNumber(1, 2)) -- aiming
					action:FireServer("Place", { Id = id, Position = cframe.Position, Turn = 0 })
					task.wait(0.4)
				end
				return true
			end
		end
	end
	return root == nil
end

local function goToTable()
	local core = world:FindFirstChild("CraftTable") and world.CraftTable.PrimaryPart
	return core and goTo(core.Position, 9)
end

-- Things to do in the keep. True while there is one
local function chores()
	local wish, cost = nextWish()
	local short = missing(cost, false)
	local fuel = inv("Log") + inv("Coal")
	-- Feeding burns everything in the satchel, so what the table needs is stored first
	if short.Log and inv("Log") > 0 or short.Coal and inv("Coal") > 0 then
		status("store")
		use(stationPrompt("Stockpile", "StockCore"), 7)
		return true
	end
	if fuel > 0 or inv("RawMeat") > 0 then
		status(fuel > 0 and "feed" or "roast")
		use(stationPrompt("Beacon", "Bowl"), 9)
		return true
	end
	if inv("Iron") + inv("Pelt") + inv("Sigil") > 0 then
		status("store")
		use(stationPrompt("Stockpile", "StockCore"), 7)
		return true
	end
	for id, recipe in recipes do
		if recipe.Kind == "Place" and attr("Kit_" .. id) > 0 and place(id) then
			return true
		end
	end
	if wish ~= "Fire" and next(short) == nil then
		status("craft")
		if goToTable() then
			stand()
			task.wait(rng:NextNumber(1, 2.5)) -- reading the menu
			action:FireServer(wish == "Table" and "UpgradeTable" or "Craft", wish)
			task.wait(0.4)
		end
		return true
	end
	-- A pelt that is not needed becomes a bandage
	if attr("Kit_Bandage") < 3 and stock("Pelt") > (cost.Pelt or 0) then
		status("craft")
		if goToTable() then
			action:FireServer("Craft", "Bandage")
			task.wait(0.5)
		end
		return true
	end
	if inv("Turnip") > 0 and inv("CookedMeat") > 0 and (run:GetAttribute("Built_CookPot") or 0) > 0 and world:FindFirstChild("Cauldron") then
		status("cook")
		use(stationPrompt("Cauldron", "CookCore"), 7)
		return true
	end
	return false
end

-- Order of the day --------------------------------------------------------------------

-- Wood and coal for the fire, whatever is closer for what it gives
local function fuel()
	local coal, tree = resource("Coal"), resource("Tree")
	local root = body()
	if coal and tree and target ~= tree and flat(coal.PrimaryPart.Position, root.Position) < flat(tree.PrimaryPart.Position, root.Position) + 25 then
		return harvest("Coal")
	end
	return harvest("Tree")
end

local function gather()
	if pickUp(26) then
		return true
	end
	local night = run:GetAttribute("Phase") == "Night"
	if not night and attr("Hunger") < 70 and meat() == 0 and hunt("Wolf") then
		return true
	end
	local _, cost = nextWish()
	local short = missing(cost, true)
	if short.Sigil and not night and run:GetAttribute("WorldRadius") >= 300 and attr("Health") > 70 and left() > 60 and hunt("Oathbroken") then
		return true
	end
	if short.Iron and (not night and left() > 40 and chest() or harvest("Iron")) then
		return true
	end
	if short.Pelt and not night and attr("Health") > 55 and hunt("Wolf") then
		return true
	end
	if short.Coal and harvest("Coal") then
		return true
	end
	if short.Log and harvest("Tree") then
		return true
	end
	return fuel()
end

local lastNeed = 0
local function think()
	local root = body()
	local phase = run:GetAttribute("Phase")
	local fromHome = flat(root.Position, Vector3.zero)
	local light = run:GetAttribute("SafeRadius")
	local safe = fromHome < light

	if (run:GetAttribute("VowOffer") or 0) ~= 0 then
		action:FireServer("Vow", run:GetAttribute("VowOffer") == 1 and 2 or 1)
	end
	if os.clock() > lastNeed then
		lastNeed = os.clock() + 1.5
		if attr("Health") < 45 and attr("Kit_Bandage") > 0 then
			action:FireServer("Bandage")
		end
		if attr("Hunger") < 55 and meat() - inv("RawMeat") > 0 or attr("Hunger") < 12 and inv("RawMeat") > 0 and attr("Health") > 25 then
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

	local enemy = threat()
	if enemy then
		if enemy.Name ~= "Oathbroken" and attr("Health") < 35 and attr("Kit_Bandage") == 0 and not safe then
			status("flee")
			goTo(Vector3.zero, 20)
			return
		end
		if enemy.Name == "Oathbroken" or not safe then
			fight(enemy)
			return
		end
	end

	if attr("Carrying") > 0 then
		status("carry a child")
		goTo(Vector3.zero, 16)
		return
	end
	if fromHome < 48 and chores() then
		return
	end
	local dusk = phase == "Day" and left() < fromHome / 13 + 10
	if phase == "Day" and not dusk and attr("Health") > 40 and rescue() then
		return
	end

	local _, cost = nextWish()
	local _, waiting = missing(cost, false)
	local _, lacking = missing(cost, true)
	local complete = waiting and not lacking -- everything for the next wish is in the satchels
	if dusk or attr("Health") < 40 or space() <= 0 or complete or phase == "Night" and not safe then
		status(dusk and "home for the night" or attr("Health") < 40 and "home to heal" or "carry home")
		if goTo(Vector3.zero, 17) then
			stand()
			-- Nothing left to do before dark: ring the bell
			if dusk and run:GetAttribute("BellOpen") and attr("Health") > 60 then
				status("bell")
				use(world.Bell.BellCore:FindFirstChildOfClass("ProximityPrompt"), 7)
			end
		end
		return
	end
	if phase == "Night" and light < 66 then
		status("wait for dawn")
		if goTo(Vector3.zero, 17) then
			stand()
		end
		return
	end
	if not gather() then
		status("nothing to gather")
		if goTo(Vector3.zero, 17) then
			stand()
		end
	end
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
