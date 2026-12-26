-- Test only: writes what happens in a run to ServerStorage.BalanceLog.
-- Falls do not end the run here (make-test-place switches that off): the player gets up again,
-- the fall is written down, and the pace of the whole run can still be measured.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local run = ReplicatedStorage:WaitForChild("RunState")
local folder = Instance.new("Folder")
folder.Name = "BalanceLog"
folder.Parent = ServerStorage

local started = os.clock()
local count = 0
local function write(text)
	count += 1
	local line = Instance.new("StringValue")
	line.Name = string.format("%05d", count)
	line.Value = string.format("%5.1f n%-3d %s", (os.clock() - started) / 60, run:GetAttribute("Night"), text)
	line.Parent = folder
end

local totals = {}
local function add(name, amount)
	totals[name] = (totals[name] or 0) + amount
end

-- Health only drops in known steps, so the size says what did it
local SOURCES = { "Wolf", "AlphaWolf", "Bear", "Oathbroken", "King" }
local function sourceOf(player, amount)
	local armour = player:GetAttribute("Own_Armor2") and Config.Armor.Armor2 or player:GetAttribute("Own_Armor") and Config.Armor.Armor or 1
	for _, vow in { 0.75, 1 } do
		for _, name in SOURCES do
			if math.abs(amount - Config.Enemies[name].Damage * armour * vow) < 0.04 then
				return name
			end
		end
	end
	return amount < 3 and "hunger or gloom" or "other"
end

local lastHit = {}
local function getUp(player)
	task.wait(3)
	if player:GetAttribute("Status") ~= "Downed" then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local prompt = character and character:FindFirstChild("RevivePrompt", true)
	if prompt then
		prompt:Destroy()
	end
	player:SetAttribute("Status", "Alive")
	player:SetAttribute("Health", 60)
	player:SetAttribute("Hunger", math.max(player:GetAttribute("Hunger"), 40))
	if humanoid then
		humanoid.PlatformStand = false
		humanoid.WalkSpeed = Config.WalkSpeed
		humanoid.JumpHeight = 7.2
	end
end

local function watch(player)
	local health = player:GetAttribute("Health") or 100
	player:GetAttributeChangedSignal("Health"):Connect(function()
		local now = player:GetAttribute("Health")
		if now < health then
			lastHit[player] = sourceOf(player, health - now)
			add(player.Name .. " hurt by " .. lastHit[player], health - now)
		end
		health = now
	end)
	player:GetAttributeChangedSignal("Status"):Connect(function()
		local status = player:GetAttribute("Status")
		if status == "Downed" then
			write(string.format("FALL %s by %s in the %s, %d studs from the fire", player.Name, tostring(lastHit[player]),
				run:GetAttribute("Phase"), player.Character.PrimaryPart.Position.Magnitude))
			-- With friends around, they get the chance to help first
			if #Players:GetPlayers() == 1 then
				getUp(player)
			end
		else
			write(player.Name .. " " .. status)
		end
	end)
	for _, recipe in Config.Recipes do
		if recipe.Kind == "Gear" then
			player:GetAttributeChangedSignal("Own_" .. recipe.Id):Connect(function()
				if player:GetAttribute("Own_" .. recipe.Id) then
					write("GET " .. player.Name .. " " .. recipe.Id)
				end
			end)
		end
	end
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end

local doing = {}
ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action").OnServerEvent:Connect(function(player, name, text)
	if name == "BotStatus" then
		local last = doing[player]
		if last then
			add("t:" .. last.Text, os.clock() - last.At)
		end
		doing[player] = { Text = text, At = os.clock() }
	end
end)

local function list(ids, prefix, source)
	local parts = {}
	for _, id in ids do
		local amount = source:GetAttribute(prefix .. id) or 0
		if amount > 0 then
			table.insert(parts, id .. amount)
		end
	end
	return table.concat(parts, " ")
end

local function snapshot(label)
	local lines = { string.format("%s fire %d (%d) table %d nights/dawn %d stock [%s]", label, run:GetAttribute("BeaconLevel"),
		run:GetAttribute("BeaconFed"), run:GetAttribute("TableLevel"), run:GetAttribute("NightsPerDawn") or 1, list(Config.StockItems, "Stock_", run)) }
	for _, player in Players:GetPlayers() do
		table.insert(lines, string.format("  %s %s hp %.0f food %.0f bandage %d [%s]", player.Name, player:GetAttribute("Status"),
			player:GetAttribute("Health") or 0, player:GetAttribute("Hunger") or 0, player:GetAttribute("Kit_Bandage") or 0,
			list(Config.ItemOrder, "Inv_", player)))
	end
	local sums = {}
	for name, amount in totals do
		table.insert(sums, string.format("%s %.0f", name, amount))
	end
	table.sort(sums)
	table.insert(lines, "  since last: " .. table.concat(sums, ", "))
	table.clear(totals)
	write(table.concat(lines, "\n"))
end

run:GetAttributeChangedSignal("Phase"):Connect(function()
	snapshot("== " .. run:GetAttribute("Phase"))
end)
local watched = { "BeaconLevel", "TableLevel" }
for index in Config.Children do
	table.insert(watched, "Child" .. index)
end
for _, name in watched do
	run:GetAttributeChangedSignal(name):Connect(function()
		write("GET " .. name .. " " .. tostring(run:GetAttribute(name)))
	end)
end
for _, recipe in Config.Recipes do
	if recipe.Max then
		local before = 0
		run:GetAttributeChangedSignal("Built_" .. recipe.Id):Connect(function()
			local now = run:GetAttribute("Built_" .. recipe.Id)
			if now > before then
				write("GET " .. recipe.Id .. " " .. now)
			end
			before = now
		end)
	end
end

-- Things cut down, and creatures: how many died, how many raiders came
workspace:WaitForChild("Resources").ChildRemoved:Connect(function(model)
	if (model:GetAttribute("Hits") or 1) <= 0 then
		add("cut " .. model:GetAttribute("Kind"), 1)
	end
end)
local enemies = workspace:WaitForChild("Enemies")
local raiders = 0
enemies.ChildAdded:Connect(function(model)
	if model.Name == "Oathbroken" and run:GetAttribute("Phase") == "Night" then
		raiders += 1
		task.delay(1, function()
			if raiders > 0 then
				write("RAID of " .. raiders)
				raiders = 0
			end
		end)
	end
end)
enemies.ChildRemoved:Connect(function(model)
	if model:GetAttribute("Dead") then
		add("killed " .. model.Name, 1)
	elseif model.Name == "Oathbroken" and model.PrimaryPart then
		local at = model.PrimaryPart.Position
		write(string.format("a raider was still alive at %d, %d, %d", at.X, at.Y, at.Z))
	end
end)
