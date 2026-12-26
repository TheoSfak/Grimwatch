-- The Craft Table: its levels, everything made on it, and what stands in the keep because of it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Models = require(script.Parent.Models)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Enemies = require(script.Parent.Enemies)

local Crafting = {}

local GROUND = 1.8
local REACH = 24
local NUMERALS = { "I", "II", "III", "IV", "V" }
local TABLE_SPOT = CFrame.lookAt(Vector3.new(22, GROUND, 9), Vector3.new(0, GROUND, 0))

local recipes = {}
for _, recipe in Config.Recipes do
	recipes[recipe.Id] = recipe
end

-- Beds, plots and traps. Emptied at every new run.
local folder = Instance.new("Folder")
folder.Name = "Built"
folder.Parent = workspace

local cauldron -- hidden until the Cook Pot is built
local bench, core
local plots = {}
local traps = {}

-- A place in the courtyard: angle in degrees around the Beacon, facing it
local function spot(angle, radius)
	local at = Vector3.new(math.cos(math.rad(angle)) * radius, GROUND, math.sin(math.rad(angle)) * radius)
	return CFrame.lookAt(at, Vector3.new(0, GROUND, 0))
end

local BED_SPOTS = { BedStraw = 192, BedWood = 206, BedGood = 220, BedRoyal = 234 }
local BED_LOOKS = {
	BedStraw = { "StrawBed", 0.95 },
	BedWood = { "Bed", 0.75 },
	BedGood = { "Bed", 0.88 },
	BedRoyal = { "Bed", 1.05 },
}
local PLOT_SPOTS = { 38, 52, 66, 118 }

-- Nights that pass at dawn: one, plus one for every bed and every child at home
local function countNights()
	local nights = 1
	for _, id in Config.Beds do
		nights += State.get("Built_" .. id) or 0
	end
	for index in Config.Children do
		nights += State.isHome(index) and 1 or 0
	end
	State.set("NightsPerDawn", nights)
end

-- One candle on the table for every level
local function dressTable()
	for _, child in bench:GetChildren() do
		if child.Name == "Candle" then
			child:Destroy()
		end
	end
	local top = bench.Workbench.Size.Y
	for i = 1, State.get("TableLevel") do
		local at = TABLE_SPOT * CFrame.new(-2.9 + (i - 1) * 0.5, top + 0.02, 1.1)
		local wax = Instance.new("Part")
		wax.Name = "Candle"
		wax.Size = Vector3.new(0.2, 0.5, 0.2)
		wax.CFrame = at
		wax.Color = Color3.fromRGB(226, 214, 180)
		wax.Material = Enum.Material.SmoothPlastic
		wax.Anchored = true
		wax.CanCollide = false
		wax.CanQuery = false
		local wick = wax:Clone()
		wick.Size = Vector3.new(0.12, 0.2, 0.12)
		wick.CFrame = at * CFrame.new(0, 0.34, 0)
		wick.Color = Color3.fromRGB(255, 176, 84)
		wick.Material = Enum.Material.Neon
		wick.Parent = bench
		wax.Parent = bench
	end
end

local build = {}

for id, angle in BED_SPOTS do
	build[id] = function()
		local look = BED_LOOKS[id]
		Models.place(folder, look[1], spot(angle, 27), look[2], true).Name = id
		countNights()
	end
end

function build.FarmPlot(count)
	local plot = Models.place(folder, "FarmPlot", spot(PLOT_SPOTS[count], 27), Vector3.new(1.15, 0.65, 0.95), true)
	table.insert(plots, plot)
end

function build.CookPot()
	cauldron.Parent = workspace.World
end

function build.Map() end

local function pay(player, cost)
	for item, amount in cost do
		if State.get("Stock_" .. item) < amount then
			State.notify("The stockpile is short on " .. Config.Items[item].Name, "danger", player)
			return false
		end
	end
	for item, amount in cost do
		State.set("Stock_" .. item, State.get("Stock_" .. item) - amount)
	end
	return true
end

local function atTable(player)
	return State.flatDistance(State.rootOf(player).Position, core.Position) <= REACH
end

function Crafting.upgrade(player)
	local level = State.get("TableLevel") + 1
	local cost = Config.TableUpgrades[level]
	if not cost or not atTable(player) or not pay(player, cost) then
		return
	end
	State.set("TableLevel", level)
	dressTable()
	State.notify("The Craft Table is now level " .. NUMERALS[level], "good")
	State.fx("forge", core.Position)
end

function Crafting.craft(player, id)
	local recipe = type(id) == "string" and recipes[id]
	if not recipe or not atTable(player) then
		return
	end
	if State.get("TableLevel") < recipe.Level then
		State.notify("The Craft Table must be level " .. NUMERALS[recipe.Level], "info", player)
		return
	end
	if recipe.Kind == "Gear" then
		if player:GetAttribute("Own_" .. id) or (recipe.After and not player:GetAttribute("Own_" .. recipe.After)) then
			return
		end
	elseif recipe.Kind == "Build" and State.get("Built_" .. id) >= recipe.Max then
		return
	elseif id == "LifeCandle" then
		local fallen = false
		for _, friend in Players:GetPlayers() do
			fallen = fallen or friend:GetAttribute("Status") == "Dead"
		end
		if not fallen then
			State.notify("Nobody has fallen", "info", player)
			return
		end
	end
	if not pay(player, recipe.Cost) then
		return
	end

	if recipe.Kind == "Build" then
		local count = State.get("Built_" .. id) + 1
		State.set("Built_" .. id, count)
		build[id](count)
		State.notify(player.DisplayName .. " built: " .. recipe.Name, "good")
	elseif recipe.Kind == "Gear" then
		PlayerSystem.giveGear(player, id)
		State.notify("Made: " .. recipe.Name, "good", player)
	elseif id == "LifeCandle" then
		State.notify("The Life Candle calls the fallen back", "good")
		PlayerSystem.returnFallen()
	else
		player:SetAttribute("Kit_" .. id, (player:GetAttribute("Kit_" .. id) or 0) + 1)
		State.notify("Made: " .. recipe.Name, "good", player)
	end
	State.fx("forge", core.Position)
end

function Crafting.addTrap(cframe)
	local part = Models.place(folder, "Trap", cframe, 1)
	table.insert(traps, part)
end

function Crafting.step()
	for i = #traps, 1, -1 do
		local at = traps[i].Position
		if Enemies.spring(at, Config.Trap) then
			traps[i]:Destroy()
			table.remove(traps, i)
		end
	end
	countNights()
end

-- Every dawn the plots give turnips, but they do not pile up
function Crafting.harvest()
	for _, plot in plots do
		local lying = 0
		for _, item in Items.folder:GetChildren() do
			if item:GetAttribute("ItemId") == "Turnip" and State.flatDistance(item.Position, plot.Position) < 6 then
				lying += 1
			end
		end
		if lying < Config.TurnipsPerPlot * 2 then
			Items.drop("Turnip", plot.Position + Vector3.new(0, 2, 0), Config.TurnipsPerPlot)
		end
	end
end

function Crafting.setup()
	cauldron = workspace.World.Cauldron
	bench = Instance.new("Model")
	bench.Name = "CraftTable"
	local top = Models.place(bench, "Workbench", TABLE_SPOT, Vector3.new(1.1, 0.72, 1.05))
	core = Models.collider(bench, "TableCore", top.Size * Vector3.new(0.95, 0.9, 0.9), top.CFrame)
	bench.PrimaryPart = core
	-- The menu opens when this fires on the client
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CraftPrompt"
	prompt.ActionText = "Craft"
	prompt.ObjectText = "Craft Table"
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 11
	prompt.Parent = core
	bench.Parent = workspace.World
end

function Crafting.reset()
	folder:ClearAllChildren()
	table.clear(plots)
	table.clear(traps)
	cauldron.Parent = nil
	dressTable()
	countNights()
end

return Crafting
