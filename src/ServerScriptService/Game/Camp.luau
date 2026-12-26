-- Everything players do with their hands: swinging, crafting, depositing, placing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Models = require(script.Parent.Models)
local Resources = require(script.Parent.Resources)
local Beacon = require(script.Parent.Beacon)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Enemies = require(script.Parent.Enemies)
local Crafting = require(script.Parent.Crafting)

local Camp = {}

local MAX_PALISADES = 40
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
	local bestModel, bestKind, bestScore = nil, nil, math.huge
	local seen = {}
	for _, part in workspace:GetPartBoundsInRadius(centre, weapon.Range * 0.65, hitParams) do
		local model = part:FindFirstAncestorOfClass("Model")
		local kind = model and model:GetAttribute("Kind")
		local standing = kind == "Enemy" or (kind and (model:GetAttribute("Hits") or 0) > 0) -- skip falling trees
		if standing and model.PrimaryPart and not seen[model] then
			seen[model] = true
			local at = model.PrimaryPart.Position
			local score = State.flatDistance(at, root.Position)
			if kind == "Enemy" then
				score -= 100 -- enemies first
			elseif weapon.Tree == 0 then
				score = math.huge
			end
			if score < bestScore then
				bestModel, bestKind, bestScore = model, kind, score
			end
		end
	end
	if not bestModel then
		return
	end
	if bestKind == "Enemy" then
		Enemies.damage(bestModel, weapon.Enemy, player)
	else
		Resources.hit(bestModel, weapon.Tree)
	end
end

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

local function buildPalisade(cframe)
	local model = Instance.new("Model")
	model.Name = "Palisade"
	model:SetAttribute("Health", Config.PalisadeHealth)
	Models.place(model, "Palisade", cframe * CFrame.new(0, -0.4, 0), Vector3.new(2.06, 2.2, 1.2), true)
	model.WorldPivot = cframe
	model.Parent = workspace
end

function actions.Place(player, id)
	if id ~= "Palisade" and id ~= "TorchStake" and id ~= "Trap" then
		return
	end
	local count = player:GetAttribute("Kit_" .. id) or 0
	if count <= 0 then
		return
	end
	local root = State.rootOf(player)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if not (look.Magnitude > 0.01) then
		return -- facing straight up or down has no "in front"
	end
	look = look.Unit
	local spot = root.Position + look * 6
	if State.flatDistance(spot, Vector3.zero) < 12 then
		State.notify("Too close to the Beacon", "info", player)
		return
	end
	local ground = Items.groundAt(spot.X, spot.Z)
	if id == "Palisade" then
		local existing = 0
		for _, child in workspace:GetChildren() do
			if child.Name == "Palisade" then
				existing += 1
			end
		end
		if existing >= MAX_PALISADES then
			State.notify("The keep has enough walls", "info", player)
			return
		end
		buildPalisade(CFrame.lookAt(ground, ground + look))
	elseif id == "Trap" then
		Crafting.addTrap(CFrame.lookAt(ground, ground + look))
	else
		Beacon.addTorch(ground)
	end
	player:SetAttribute("Kit_" .. id, count - 1)
	State.fx("place", ground)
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

	State.remotes.Action.OnServerEvent:Connect(function(player, name, argument)
		local callback = type(name) == "string" and actions[name]
		if callback and State.isRunning() and (State.isAlive(player) or name == "Vow") then
			callback(player, argument)
		end
	end)
end

function Camp.forget(player)
	nextSwing[player] = nil
end

function Camp.reset()
	for _, child in workspace:GetChildren() do
		if child.Name == "Palisade" then
			child:Destroy()
		end
	end
	Crafting.reset()
end

return Camp
