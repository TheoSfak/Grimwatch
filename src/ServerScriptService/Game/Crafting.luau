-- The Craft Table: its levels, everything made on it, and what stands in the keep because of it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Models = require(script.Parent.Models)
local Items = require(script.Parent.Items)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Structures = require(script.Parent.Structures)
local Defences = require(script.Parent.Defences)
local Home = require(script.Parent.Home)
local Ring = require(script.Parent.Ring)
local Smithy = require(script.Parent.Smithy)
require(script.Parent.Machines) -- adds its pieces to Structures

local Crafting = {}

local GROUND = 1.8
local REACH = 24
local NUMERALS = { "I", "II", "III", "IV", "V" }
local TABLE_SPOT = CFrame.lookAt(Vector3.new(22, GROUND, 9), Vector3.new(0, GROUND, 0))

local recipes = {}
for _, recipe in Config.Recipes do
	recipes[recipe.Id] = recipe
end

local cauldron -- hidden until the Cook Pot is built
local bench, core

-- Nights that pass at dawn: one, plus one for every bed and every child at home
local function countNights()
	local nights = 1
	for _, id in Config.Beds do
		nights += Structures.count(id)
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
		local at = TABLE_SPOT * CFrame.new(-2.9 + (i - 1) * 0.5, top - 0.55, 1.1)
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

function build.CookPot()
	cauldron.Parent = workspace.World
end

function build.Map() end

function build.GreatBellows()
	Smithy.dress()
end

function build.RingLamps()
	Ring.light()
end

local function atTable(player)
	return State.flatDistance(State.rootOf(player).Position, core.Position) <= REACH
end

function Crafting.upgrade(player)
	local level = State.get("TableLevel") + 1
	local cost = Config.TableUpgrades[level]
	if not cost or not atTable(player) or not State.pay(player, cost) then
		return
	end
	State.set("TableLevel", level)
	dressTable()
	State.notify("The Craft Table is now level " .. NUMERALS[level], "good")
	State.fx("forge", core.Position)
end

function Crafting.setLevel(level)
	level = math.clamp(level, 1, #NUMERALS)
	State.set("TableLevel", level)
	dressTable()
	return level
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
		if Config.orderBars(player, id) then
			State.notify(Config.orderBars(player, id), "info", player)
			return
		end
		if player:GetAttribute("Own_" .. id) or (recipe.After and not player:GetAttribute("Own_" .. recipe.After)) then
			return
		end
	elseif recipe.Kind == "Build" and State.get("Built_" .. id) >= recipe.Max then
		return
	elseif recipe.Kind == "Place" and Structures.made(id) >= recipe.Max then
		State.notify("The keep has enough of these", "info", player)
		return
	elseif id == "LifeCandle" then
		local fallen = false
		for _, friend in Players:GetPlayers() do
			fallen = fallen or friend:GetAttribute("Status") == "Downed"
		end
		if not fallen then
			State.notify("Nobody has fallen", "info", player)
			return
		end
	end
	if not State.pay(player, recipe.Cost) then
		return
	end

	if recipe.Kind == "Build" then
		local count = State.get("Built_" .. id) + 1
		State.set("Built_" .. id, count)
		build[id]()
		State.notify(player.DisplayName .. " built: " .. recipe.Name, "good")
	elseif recipe.Kind == "Gear" then
		PlayerSystem.giveGear(player, id)
		State.notify("Made: " .. recipe.Name, "good", player)
	elseif id == "LifeCandle" then
		State.notify("The Life Candle calls the fallen back", "good")
		PlayerSystem.raiseAll()
	elseif Config.Items[id] then
		if Items.give(player, id, 1) == 0 then
			Items.drop(id, State.rootOf(player).Position, 1) -- the bag is full
		end
		State.notify("Made: " .. recipe.Name, "good", player)
	else
		player:SetAttribute("Kit_" .. id, (player:GetAttribute("Kit_" .. id) or 0) + (recipe.Gives or 1))
		State.notify("Made: " .. recipe.Name, "good", player)
	end
	State.fx("forge", core.Position)
	player:SetAttribute("Crafts", (player:GetAttribute("Crafts") or 0) + 1) -- the clients show the hammering
end

-- How many of each piece the team has, for the menu
local function countPieces()
	for _, recipe in Config.Recipes do
		if recipe.Kind == "Place" then
			State.set("Built_" .. recipe.Id, Structures.made(recipe.Id))
		end
	end
	countNights()
end

function Crafting.step()
	Structures.step()
	Defences.step()
	Home.step()
	Smithy.step()
	countPieces()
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
	Defences.reset()
	Home.reset()
	Ring.reset()
	Structures.reset()
	cauldron.Parent = nil
	dressTable()
	countNights()
end

return Crafting
