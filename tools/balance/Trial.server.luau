-- Test only: the bot fights every kind of enemy again and again with the gear of that part of the run.
-- One line per fight in ServerStorage.Trial: health lost and seconds. Needs a long day (DaySeconds=100000).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local run = ReplicatedStorage:WaitForChild("RunState")
local modules = script.Parent
local Enemies = require(modules.Enemies)
local Items = require(modules.Items)
local State = require(modules.State)

local results = Instance.new("Folder")
results.Name = "Trial"
results.Parent = ServerStorage

local PLACE = Vector3.new(0, 0, 112)
local REPEATS = 4
-- { name, enemy (or a list of them), amount, toughness, sword, kind of armour (1 leather, 2 iron, 3 sunguard), vow }
local FIGHTS = {
	{ "wolf, axe", "Wolf", 1, 1 },
	{ "3 wolves, sword", "Wolf", 3, 1, "Sword" },
	{ "orc, sword, leather", "Orc", 1, 1, "Sword", 1 },
	{ "raid 1, sword", "Oathbroken", 3, 1, "Sword" },
	{ "raid 1, sword, leather", "Oathbroken", 3, 1, "Sword", 1 },
	{ "raid 3, sword, leather, vow", "Oathbroken", 5, 1.2, "Sword", 1, true },
	{ "raid 3, blade, iron, vow", "Oathbroken", 5, 1.2, "Sword2", 2, true },
	{ "raid 6, blade, iron, vow", "Oathbroken", 7, 1.95, "Sword2", 2, true },
	{ "raid 6, blade, sunguard, vow", "Oathbroken", 7, 1.95, "Sword2", 3, true },
	-- A lone player's raid 4 and 6, with one orc less in the second line of each
	{ "raid 4, 2 orcs, sword, leather, vow", { "Orc", "Orc", "Oathbroken", "Goblin" }, 4, 1.3, "Sword", 1, true },
	{ "raid 4, 1 orc, sword, leather, vow", { "Orc", "Oathbroken", "Oathbroken", "Goblin", "Oathbroken" }, 5, 1.3, "Sword", 1, true },
	{ "raid 6, 2 orcs, blade, iron, vow", { "Orc", "Orc", "Oathbroken", "Goblin", "Oathbroken" }, 5, 1.5, "Sword2", 2, true },
	{ "raid 6, 1 orc, blade, iron, vow", { "Orc", "Oathbroken", "Oathbroken", "Goblin", "Oathbroken", "Oathbroken" }, 6, 1.5, "Sword2", 2, true },
	{ "2 bears, blade, iron, vow", "Bear", 2, 1, "Sword2", 2, true },
}

local function fight(player, info)
	local name, kind, amount, tough, sword, armour, vow = table.unpack(info, 1, 7)
	Enemies.folder:ClearAllChildren()
	task.wait(1)
	State.mods.DamageTaken = vow and 0.75 or 1
	for _, id in { "Sword", "Sword2" } do
		player:SetAttribute("Own_" .. id, sword == id or sword == "Sword2")
	end
	player:SetAttribute("HasSword", sword ~= nil)
	for _, slot in Config.Armour.Slots do
		for tier = 1, 3 do
			player:SetAttribute("Own_" .. slot .. tier, armour ~= nil and tier <= armour)
		end
	end
	player:SetAttribute("Inv_Bandage", 0)
	player:SetAttribute("Stamina", 100)
	player:SetAttribute("Hunger", 100)
	player:SetAttribute("Health", 100)
	player.Character:PivotTo(CFrame.new(Items.groundAt(PLACE.X, PLACE.Z) + Vector3.new(0, 4, 0)))
	local fighters = {}
	for i = 1, amount do
		local spread = (i - (amount + 1) / 2) * 7
		local enemy = Enemies.spawn(type(kind) == "table" and kind[i] or kind, Items.groundAt(PLACE.X + spread, PLACE.Z + 22), tough)
		-- Everyone comes for the player, like keepers and raiders do
		enemy.Angry, enemy.AngryUntil = player, math.huge
		enemy.Model:SetAttribute("Hunting", true) -- the bot looks at this
		fighters[enemy.Model] = true
	end
	local lost, health = 0, 100
	local watch = player:GetAttributeChangedSignal("Health"):Connect(function()
		local now = player:GetAttribute("Health")
		if now < health - 1 then
			lost += health - now
			player:SetAttribute("Health", 100)
			now = 100
		end
		health = now
	end)
	local started = os.clock()
	local left
	repeat
		task.wait(0.2)
		left = 0
		for model in fighters do
			left += model.Parent and model:GetAttribute("Kind") == "Enemy" and 1 or 0
		end
	until left == 0 or os.clock() - started > 60
	watch:Disconnect()
	local line = Instance.new("StringValue")
	line.Name = name
	line.Value = string.format("%s: lost %.0f in %.0f s%s", name, lost, os.clock() - started, left > 0 and ", not finished" or "")
	line.Parent = results
end

task.wait(8)
local player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
repeat
	task.wait(0.5)
until State.isAlive(player) and State.isRunning()
run:SetAttribute("WorldRadius", 200)
for _ = 1, REPEATS do
	for _, info in FIGHTS do
		fight(player, info)
	end
end
results:SetAttribute("Done", true)
