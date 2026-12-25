-- Health, hunger, lantern, downed and dead states, and what players hold.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Beacon = require(script.Parent.Beacon)

local PlayerSystem = {}

local P = Config.Player
local WOOD = Color3.fromRGB(92, 64, 42)
local STEEL = Color3.fromRGB(170, 176, 186)

local function attach(character, name, limbName, parts)
	local limb = character:FindFirstChild(limbName)
	if not limb then
		return nil
	end
	local grip = limb:FindFirstChild(limbName == "RightHand" and "RightGripAttachment" or "LeftGripAttachment")
	local origin = grip and grip.CFrame or CFrame.new(0, -limb.Size.Y / 2, 0)
	local model = Instance.new("Model")
	model.Name = name
	for _, info in parts do
		local part = Instance.new("Part")
		part.Name = info.Name
		part.Size = info.Size
		part.Color = info.Color
		part.Material = info.Material
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CFrame = limb.CFrame * origin * info.Offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = limb
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
	end
	model.Parent = character
	return model
end

local function updateHeld(player)
	local character = player.Character
	if not character then
		return
	end
	for _, name in { "HeldWeapon", "HeldLantern" } do
		local old = character:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local metal, wood = Enum.Material.Metal, Enum.Material.Wood
	if player:GetAttribute("Equipped") == "Sword" then
		attach(character, "HeldWeapon", "RightHand", {
			{ Name = "Grip", Size = Vector3.new(0.3, 1.1, 0.3), Offset = CFrame.new(), Color = WOOD, Material = wood },
			{ Name = "Guard", Size = Vector3.new(0.35, 0.25, 1.5), Offset = CFrame.new(0, 0.6, 0), Color = STEEL, Material = metal },
			{ Name = "Blade", Size = Vector3.new(0.16, 3.8, 0.55), Offset = CFrame.new(0, 2.6, 0), Color = STEEL, Material = metal },
		})
	else
		attach(character, "HeldWeapon", "RightHand", {
			{ Name = "Handle", Size = Vector3.new(0.3, 3.4, 0.3), Offset = CFrame.new(0, 0.9, 0), Color = WOOD, Material = wood },
			{ Name = "Head", Size = Vector3.new(0.3, 1.1, 1.4), Offset = CFrame.new(0, 2.2, -0.6), Color = STEEL, Material = metal },
		})
	end
	local on = player:GetAttribute("LanternOn")
	local lantern = attach(character, "HeldLantern", "LeftHand", {
		{ Name = "Cage", Size = Vector3.new(0.7, 0.9, 0.7), Offset = CFrame.new(0, 0, -0.5), Color = Color3.fromRGB(52, 52, 58), Material = metal },
		{
			Name = "Flame",
			Size = Vector3.new(0.8, 0.5, 0.8),
			Offset = CFrame.new(0, 0, -0.5),
			Color = on and Color3.fromRGB(255, 196, 110) or Color3.fromRGB(70, 60, 50),
			Material = on and Enum.Material.Neon or Enum.Material.Glass,
		},
	})
	local root = State.rootOf(player)
	local beam = root and root:FindFirstChild("LanternBeam")
	if root and not beam then
		beam = Instance.new("SpotLight")
		beam.Name = "LanternBeam"
		beam.Face = Enum.NormalId.Front
		beam.Angle = 95
		beam.Range = 46
		beam.Brightness = 3
		beam.Color = Color3.fromRGB(255, 208, 140)
		beam.Shadows = true
		beam.Parent = root
	end
	if beam then
		beam.Enabled = on == true
	end
	if on and lantern then
		local glow = Instance.new("PointLight")
		glow.Range = 14
		glow.Brightness = 1
		glow.Color = Color3.fromRGB(255, 196, 110)
		glow.Parent = lantern.Flame
	end
end

local function freeze(player, frozen)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = frozen and 0 or 16
		humanoid.JumpHeight = frozen and 0 or 7.2
		humanoid.PlatformStand = frozen
	end
end

local function clearRevivePrompt(player)
	local root = State.rootOf(player)
	local prompt = root and root:FindFirstChild("RevivePrompt")
	if prompt then
		prompt:Destroy()
	end
end

local function dropAll(player, position)
	for _, id in Config.ItemOrder do
		local amount = Items.take(player, id, math.huge)
		if amount > 0 then
			Items.drop(id, position, amount)
		end
	end
end

function PlayerSystem.kill(player)
	if player:GetAttribute("Status") == "Dead" then
		return
	end
	local root = State.rootOf(player)
	if root then
		dropAll(player, root.Position)
	else
		Items.clear(player) -- fell out of the world, so the satchel is gone too
	end
	player:SetAttribute("Status", "Dead")
	player:SetAttribute("Health", 0)
	player:SetAttribute("LanternOn", false)
	player:SetAttribute("Hunted", false)
	if player.Character then
		player.Character:Destroy()
	end
	State.notify(player.DisplayName .. " has fallen", "danger")
end

local lastSeen = {} -- the character is already gone when a player leaves

-- Leaving the game drops the satchel, so the team does not lose it
function PlayerSystem.leave(player)
	local position = lastSeen[player]
	lastSeen[player] = nil
	if position and State.isRunning() then
		dropAll(player, position)
	end
end

local function revive(player, helper)
	if player:GetAttribute("Status") ~= "Downed" or not State.isAlive(helper) then
		return
	end
	clearRevivePrompt(player)
	player:SetAttribute("Status", "Alive")
	player:SetAttribute("Health", P.ReviveHealth)
	player:SetAttribute("Hunger", math.max(player:GetAttribute("Hunger"), 20))
	freeze(player, false)
	State.notify(helper.DisplayName .. " revived " .. player.DisplayName, "good")
end

local function down(player)
	player:SetAttribute("Status", "Downed")
	player:SetAttribute("DownedEndsAt", workspace:GetServerTimeNow() + P.DownedSeconds)
	player:SetAttribute("LanternOn", false)
	player:SetAttribute("Hunted", false)
	freeze(player, true)
	updateHeld(player)
	State.notify(player.DisplayName .. " is down!", "danger")
	local root = State.rootOf(player)
	if root then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "RevivePrompt"
		prompt.ActionText = "Revive"
		prompt.ObjectText = player.DisplayName
		prompt.HoldDuration = 3
		prompt.RequiresLineOfSight = false
		prompt.Triggered:Connect(function(helper)
			if helper ~= player then
				revive(player, helper)
			end
		end)
		prompt.Parent = root
	end
end

function PlayerSystem.damage(player, amount, position)
	if not State.isAlive(player) or not State.isRunning() then
		return
	end
	local health = player:GetAttribute("Health") - amount * State.mods.DamageTaken
	player:SetAttribute("Health", math.max(health, 0))
	if position then
		State.fx("hurt", position)
	end
	if health <= 0 then
		down(player)
	end
end

function PlayerSystem.heal(player, amount)
	player:SetAttribute("Health", math.clamp(player:GetAttribute("Health") + amount, 1, P.MaxHealth))
end

-- Fresh start for one player
function PlayerSystem.prepare(player)
	Items.clear(player)
	local defaults = {
		Health = P.MaxHealth,
		Hunger = P.MaxHunger,
		Lantern = P.LanternMax,
		LanternOn = false,
		DownedEndsAt = 0,
		Equipped = "Axe",
		HasSword = false,
		SatchelCap = Config.SatchelTiers[1],
		Kit_Bandage = 1,
		Kit_Palisade = 0,
		Kit_TorchStake = 0,
		Hunted = false,
		Status = "Dead",
	}
	for name, value in defaults do
		player:SetAttribute(name, value)
	end
end

local spawning = {}

function PlayerSystem.spawn(player)
	if spawning[player] or not player.Parent then
		return
	end
	spawning[player] = true
	local loaded = pcall(player.LoadCharacterAsync, player) -- fails if the player leaves meanwhile
	local character = loaded and player.Character
	local humanoid = character and character:WaitForChild("Humanoid", 10)
	spawning[player] = nil
	if not humanoid or not player.Parent then
		return
	end
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Died:Connect(function()
		-- Only falling out of the world or a reset can do this
		if player.Character == character then
			PlayerSystem.kill(player)
		end
	end)
	player:SetAttribute("Health", math.max(player:GetAttribute("Health"), 60))
	player:SetAttribute("Hunger", math.max(player:GetAttribute("Hunger"), 50))
	player:SetAttribute("Status", "Alive")
	updateHeld(player)
end

function PlayerSystem.returnFallen()
	for _, player in Players:GetPlayers() do
		local status = player:GetAttribute("Status")
		if status == "Dead" then
			task.spawn(PlayerSystem.spawn, player)
		end
	end
end

local actions = {}

function actions.Equip(player, weapon)
	if weapon == "Axe" or (weapon == "Sword" and player:GetAttribute("HasSword")) then
		if player:GetAttribute("Equipped") ~= weapon then
			player:SetAttribute("Equipped", weapon)
			updateHeld(player)
		end
	end
end

function actions.Lantern(player)
	local on = player:GetAttribute("LanternOn")
	if not on and player:GetAttribute("Lantern") < 5 then
		State.notify("The lantern is spent. Recharge it at the Beacon", "info", player)
		return
	end
	player:SetAttribute("LanternOn", not on)
	updateHeld(player)
end

function actions.Eat(player)
	for _, id in { "CookedMeat", "RawMeat" } do
		if Items.count(player, id) > 0 then
			if player:GetAttribute("Hunger") > 97 then
				State.notify("You are not hungry", "info", player)
				return
			end
			Items.take(player, id, 1)
			local food = Config.Food[id]
			player:SetAttribute("Hunger", math.min(player:GetAttribute("Hunger") + food.Hunger, P.MaxHunger))
			PlayerSystem.heal(player, food.Health)
			State.fx("eat", State.rootOf(player).Position)
			return
		end
	end
	State.notify("You have no food. Hunt wolves and cook the meat", "info", player)
end

function actions.Bandage(player)
	local count = player:GetAttribute("Kit_Bandage") or 0
	if count > 0 and player:GetAttribute("Health") < P.MaxHealth then
		player:SetAttribute("Kit_Bandage", count - 1)
		PlayerSystem.heal(player, Config.BandageHeal)
	end
end

PlayerSystem.actions = actions
PlayerSystem.updateHeld = updateHeld

function PlayerSystem.step(dt)
	local now = workspace:GetServerTimeNow()
	for _, player in Players:GetPlayers() do
		local status = player:GetAttribute("Status")
		local root = State.rootOf(player)
		if root then
			lastSeen[player] = root.Position
		end
		if status == "Downed" and now >= player:GetAttribute("DownedEndsAt") then
			PlayerSystem.kill(player)
		elseif status == "Alive" and root then
			local hunger = math.max(player:GetAttribute("Hunger") - P.HungerDrain * dt, 0)
			player:SetAttribute("Hunger", hunger)
			if hunger <= 0 then
				PlayerSystem.damage(player, P.StarveDamage * dt)
			elseif hunger > P.RegenHunger and player:GetAttribute("Health") < P.MaxHealth then
				PlayerSystem.heal(player, P.RegenPerSecond * dt)
			end

			if State.flatDistance(root.Position, Vector3.zero) > State.get("WorldRadius") then
				PlayerSystem.damage(player, Config.Beacon.GloomDamage * dt)
			end

			local charge = player:GetAttribute("Lantern")
			if player:GetAttribute("LanternOn") then
				charge -= P.LanternDrain * State.mods.LanternDrain * dt
				if charge <= 0 then
					player:SetAttribute("LanternOn", false)
					updateHeld(player)
				end
			elseif Beacon.isSafe(root.Position) then
				charge += P.LanternRecharge * dt
			end
			player:SetAttribute("Lantern", math.clamp(charge, 0, P.LanternMax))
		end
	end
end

return PlayerSystem
