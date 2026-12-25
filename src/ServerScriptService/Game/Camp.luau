-- Everything players do with their hands: swinging, crafting, depositing, placing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Resources = require(script.Parent.Resources)
local Beacon = require(script.Parent.Beacon)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Enemies = require(script.Parent.Enemies)

local Camp = {}

local MAX_PALISADES = 40
local FORGE_REACH = 24
local nextSwing = {}
local recipes = {}
for _, recipe in Config.Recipes do
	recipes[recipe.Id] = recipe
end

local actions = {}
for name, callback in PlayerSystem.actions do
	actions[name] = callback
end

local hitParams = OverlapParams.new()
hitParams.FilterType = Enum.RaycastFilterType.Include
hitParams.FilterDescendantsInstances = { Resources.folder, Enemies.folder }

function actions.Swing(player)
	local now = os.clock()
	local weapon = Config.Weapons[player:GetAttribute("Equipped")]
	if not weapon or now < (nextSwing[player] or 0) then
		return
	end
	nextSwing[player] = now + weapon.Cooldown - 0.05 -- small allowance for lag

	local root = State.rootOf(player)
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

local function owned(player, id)
	local cap = player:GetAttribute("SatchelCap")
	return (id == "Sword" and player:GetAttribute("HasSword"))
		or (id == "Satchel2" and cap >= Config.SatchelTiers[2])
		or (id == "Satchel3" and (cap >= Config.SatchelTiers[3] or cap < Config.SatchelTiers[2]))
end

function actions.Craft(player, id)
	local recipe = type(id) == "string" and recipes[id]
	if not recipe or owned(player, id) then
		return
	end
	local forge = workspace.World.Forge.ForgeCore.Position
	if State.flatDistance(State.rootOf(player).Position, forge) > FORGE_REACH then
		return
	end
	for item, amount in recipe.Cost do
		if State.get("Stock_" .. item) < amount then
			State.notify("The stockpile is short on " .. Config.Items[item].Name, "danger", player)
			return
		end
	end
	for item, amount in recipe.Cost do
		State.set("Stock_" .. item, State.get("Stock_" .. item) - amount)
	end
	if id == "Sword" then
		player:SetAttribute("HasSword", true)
		actions.Equip(player, "Sword")
	elseif id == "Satchel2" then
		player:SetAttribute("SatchelCap", Config.SatchelTiers[2])
	elseif id == "Satchel3" then
		player:SetAttribute("SatchelCap", Config.SatchelTiers[3])
	else
		player:SetAttribute("Kit_" .. id, (player:GetAttribute("Kit_" .. id) or 0) + 1)
	end
	State.notify("Forged: " .. recipe.Name, "good", player)
	State.fx("forge", forge)
end

local function buildPalisade(cframe)
	local model = Instance.new("Model")
	model.Name = "Palisade"
	model:SetAttribute("Health", Config.PalisadeHealth)
	for i = 0, 5 do
		local stake = Instance.new("Part")
		stake.Name = "Stake"
		stake.Size = Vector3.new(1.7, 8 + (i % 2) * 0.8, 1.7)
		stake.Color = Color3.fromRGB(104, 74, 48)
		stake.Material = Enum.Material.Wood
		stake.Anchored = true
		stake.CFrame = cframe * CFrame.new(i * 1.75 - 4.4, 3.6, 0)
		stake.Parent = model
	end
	model.WorldPivot = cframe
	model.Parent = workspace
end

function actions.Place(player, id)
	if id ~= "Palisade" and id ~= "TorchStake" then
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

	-- The HUD opens the Forge panel when this fires on the client
	local forge = Instance.new("ProximityPrompt")
	forge.Name = "ForgePrompt"
	forge.ActionText = "Craft"
	forge.ObjectText = "Forge"
	forge.RequiresLineOfSight = false
	forge.MaxActivationDistance = 11
	forge.Parent = workspace.World.Forge.ForgeCore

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
end

return Camp
