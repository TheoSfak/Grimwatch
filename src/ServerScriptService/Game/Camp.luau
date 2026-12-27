-- Everything players do with their hands: swinging, crafting, depositing, placing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Resources = require(script.Parent.Resources)
local Beacon = require(script.Parent.Beacon)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Enemies = require(script.Parent.Enemies)
local Crafting = require(script.Parent.Crafting)
local Structures = require(script.Parent.Structures)
local Defences = require(script.Parent.Defences)
local Home = require(script.Parent.Home)
local Guns = require(script.Parent.Guns)
local Wilds = require(script.Parent.Wilds)
local Smithy = require(script.Parent.Smithy)

local Camp = {}

local nextSwing = {}

local actions = {}
for name, callback in PlayerSystem.actions do
	actions[name] = callback
end

local hitParams = OverlapParams.new()
hitParams.FilterType = Enum.RaycastFilterType.Include
hitParams.FilterDescendantsInstances = { Resources.folder, Enemies.folder }

local function land(player, weapon)
	local root = State.isAlive(player) and State.rootOf(player)
	if not root then
		return
	end
	local centre = root.Position + root.CFrame.LookVector * (weapon.Range * 0.45)
	local enemies = {}
	local work, workDistance = nil, math.huge
	local seen = {}
	for _, part in workspace:GetPartBoundsInRadius(centre, weapon.Range * 0.65, hitParams) do
		local model = part:FindFirstAncestorOfClass("Model")
		local kind = model and model:GetAttribute("Kind")
		local standing = kind == "Enemy" or (kind and (model:GetAttribute("Hits") or 0) > 0) -- skip falling trees
		if standing and model.PrimaryPart and not seen[model] then
			seen[model] = true
			local distance = State.flatDistance(model.PrimaryPart.Position, root.Position)
			if kind == "Enemy" then
				table.insert(enemies, { Model = model, Distance = distance })
			elseif weapon.Tree > 0 and distance < workDistance then
				work, workDistance = model, distance
			end
		end
	end
	if #enemies > 0 then -- enemies first
		table.sort(enemies, function(a, b)
			return a.Distance < b.Distance
		end)
		for i = 1, math.min(#enemies, weapon.Cleave or 1) do
			Enemies.damage(enemies[i].Model, weapon.Enemy, player)
		end
	elseif work then
		Wilds.noise(root.Position, work:GetAttribute("Kind") == "Tree" and Config.Noise.Chop or Config.Noise.Mine, 70)
		Resources.hit(work, weapon.Tree, player)
	end
end

actions.Shoot = Guns.shoot

function actions.Swing(player)
	local now = os.clock()
	local weapon = PlayerSystem.weapon(player)
	if not weapon or now < (nextSwing[player] or 0) then
		return
	end
	nextSwing[player] = now + weapon.Cooldown - 0.05 -- small allowance for lag
	player:SetAttribute("Swings", (player:GetAttribute("Swings") or 0) + 1) -- the others see it
	State.fx("swing", State.rootOf(player).Position)
	task.delay(Config.SwingImpact, land, player, weapon)
end

actions.Craft = Crafting.craft
actions.UpgradeTable = Crafting.upgrade
actions.Melt = Smithy.melt
-- A player was thrown by a springboard: the others hear it
function actions.Sprung(player, model)
	local root = State.rootOf(player)
	if root and typeof(model) == "Instance" and model.Parent == workspace.Built and model:GetAttribute("Piece") == "Springboard" and State.flatDistance(root.Position, model:GetPivot().Position) < 14 then
		State.fx("spring", model:GetPivot().Position)
	end
end

actions.Place = Structures.place
actions.TakeDown = Structures.takeDown
actions.Improve = Structures.improve
actions.Leave = function(player) -- the ballista, or the bed
	Defences.forget(player)
	Home.forget(player)
end

function actions.Vow(player, choice)
	Beacon.vote(player, choice)
end

local function deposit(player)
	if not State.isAlive(player) or not State.isRunning() then
		return
	end
	local total = 0
	for _, id in Config.StockItems do
		local amount = Items.take(player, id, math.huge)
		if amount > 0 then
			State.set("Stock_" .. id, State.get("Stock_" .. id) + amount)
			total += amount
		end
	end
	if total > 0 then
		State.notify("Stored " .. total .. " items", "good", player)
		State.fx("pickup", workspace.World.Stockpile.StockCore.Position)
	else
		State.notify("Nothing to store", "info", player)
	end
end

function Camp.setup()
	local store = Instance.new("ProximityPrompt")
	store.ActionText = "Store materials"
	store.ObjectText = "Stockpile"
	store.HoldDuration = 0.3
	store.RequiresLineOfSight = false
	store.MaxActivationDistance = 11
	store.Triggered:Connect(deposit)
	store.Parent = workspace.World.Stockpile.StockCore

	Crafting.setup()
	Smithy.setup()

	State.remotes.Action.OnServerEvent:Connect(function(player, name, argument)
		if name == "Ping" then
			PlayerSystem.ping(player)
			return
		end
		local callback = type(name) == "string" and actions[name]
		if callback and State.isRunning() and (State.isAlive(player) or name == "Vow") then
			callback(player, argument)
		end
	end)
end

function Camp.forget(player)
	nextSwing[player] = nil
	Guns.forget(player)
	Structures.forget(player)
	Defences.forget(player)
	Home.forget(player)
	Smithy.forget(player)
end

function Camp.reset()
	Crafting.reset()
	Smithy.reset()
end

return Camp
