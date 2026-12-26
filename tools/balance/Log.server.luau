-- Test only: writes what happens in a run to ServerStorage.BalanceLog.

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
	line.Value = string.format("%4d %s", os.clock() - started, text)
	line.Parent = folder
end

local totals = {}
local function add(name, amount)
	totals[name] = (totals[name] or 0) + amount
end

-- Health only drops in known steps, so the size says what did it
local SOURCES = {
	{ "wolf", Config.Enemies.Wolf.Damage },
	{ "raider", Config.Enemies.Oathbroken.Damage },
	{ "king", Config.Enemies.King.Damage },
}
local function sourceOf(amount, before)
	for _, scale in { 1, 0.75 } do
		for _, source in SOURCES do
			if math.abs(amount - source[2] * scale) < 0.3 then
				return source[1]
			end
		end
	end
	if amount < 3 then
		return "hunger or gloom"
	end
	return before == amount and "last hit" or "raw meat"
end

local function watch(player)
	local health = player:GetAttribute("Health") or 100
	player:GetAttributeChangedSignal("Health"):Connect(function()
		local now = player:GetAttribute("Health")
		if now < health and player:GetAttribute("Status") == "Alive" then
			add(player.Name .. " " .. sourceOf(health - now, health), health - now)
		end
		health = now
	end)
	player:GetAttributeChangedSignal("Status"):Connect(function()
		write(player.Name .. " " .. player:GetAttribute("Status"))
	end)
	for _, name in { "HasSword", "SatchelCap" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			write(player.Name .. " " .. name .. " " .. tostring(player:GetAttribute(name)))
		end)
	end
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end

local task_ = {}
ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action").OnServerEvent:Connect(function(player, name, text)
	if name == "BotStatus" then
		local last = task_[player]
		if last then
			add(player.Name .. " t:" .. last.Text, os.clock() - last.At)
		end
		task_[player] = { Text = text, At = os.clock() }
	end
end)

local lowest = 100
local function snapshot(label)
	local line = { label }
	table.insert(line, string.format("night %d fuel %.0f (lowest %.0f) fed %d level %d squire %s stock L%d C%d I%d P%d",
		run:GetAttribute("Night"), run:GetAttribute("BeaconFuel"), lowest, run:GetAttribute("BeaconFed"), run:GetAttribute("BeaconLevel"),
		run:GetAttribute("Squire"), run:GetAttribute("Stock_Log"), run:GetAttribute("Stock_Coal"), run:GetAttribute("Stock_Iron"), run:GetAttribute("Stock_Pelt")))
	for _, player in Players:GetPlayers() do
		local held = {}
		for _, id in Config.ItemOrder do
			local amount = player:GetAttribute("Inv_" .. id) or 0
			if amount > 0 then
				table.insert(held, id .. amount)
			end
		end
		table.insert(line, string.format("  %s %s hp %.0f food %.0f bandage %d sword %s [%s]", player.Name, player:GetAttribute("Status"),
			player:GetAttribute("Health") or 0, player:GetAttribute("Hunger") or 0, player:GetAttribute("Kit_Bandage") or 0,
			tostring(player:GetAttribute("HasSword")), table.concat(held, " ")))
	end
	local sums = {}
	for name, amount in totals do
		table.insert(sums, string.format("%s %.0f", name, amount))
	end
	table.sort(sums)
	table.insert(line, "  since last: " .. table.concat(sums, ", "))
	table.clear(totals)
	lowest = run:GetAttribute("BeaconFuel")
	write(table.concat(line, "\n"))
end

run:GetAttributeChangedSignal("Phase"):Connect(function()
	snapshot("== " .. run:GetAttribute("Phase"))
end)
run:GetAttributeChangedSignal("BeaconFuel"):Connect(function()
	local fuel = run:GetAttribute("BeaconFuel")
	if fuel <= 0 and lowest > 0 then
		write("BEACON OUT")
	end
	lowest = math.min(lowest, fuel)
end)
for _, name in { "BeaconLevel", "Squire", "RaidWarning" } do
	run:GetAttributeChangedSignal(name):Connect(function()
		write(name .. " " .. tostring(run:GetAttribute(name)))
	end)
end

local enemies = workspace:WaitForChild("Enemies")
local raiders = 0
enemies.ChildAdded:Connect(function(model)
	if model.Name == "Oathbroken" then
		raiders += 1
		write("raider " .. raiders .. " appears")
	end
end)
enemies.ChildRemoved:Connect(function(model)
	if model.Name == "Oathbroken" then
		raiders -= 1
		write("raiders left " .. raiders)
	end
end)
