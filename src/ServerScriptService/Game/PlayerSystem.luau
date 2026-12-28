-- Health, hunger, cold, stamina and lantern, falling and being brought back, and what players hold.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Land = require(ReplicatedStorage:WaitForChild("Land"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Beacon = require(script.Parent.Beacon)
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))
local Models = require(script.Parent.Models)
local Stashes = require(script.Parent.Stashes)
local Armour = require(ReplicatedStorage:WaitForChild("Armour"))
local OrderLook = require(ReplicatedStorage:WaitForChild("OrderLook"))
local Profile = require(script.Parent.Profile)

local PlayerSystem = {}

local P = Config.Player

-- parts: { Name, Model, Scale, Offset } for meshes, or { Name, Size, Color, Material, Offset }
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
		local part
		if info.Model then
			part = Models.place(nil, info.Model, CFrame.new(), info.Scale)
			part.Anchored = false
		else
			part = Instance.new("Part")
			part.Size = info.Size
			part.Color = info.Color
			part.Material = info.Material
			part.Shape = info.Shape or Enum.PartType.Block
		end
		part.Name = info.Name
		part:SetAttribute("Place", info.Place) -- from the middle of the lantern, for Moves.client.luau
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CFrame = limb.CFrame * origin * info.Offset
		local weld = Instance.new("Weld")
		weld.Part0 = limb
		weld.Part1 = part
		weld.C0 = origin * info.Offset
		weld.Parent = part
		part.Parent = model
	end
	model.Parent = character
	return model
end

local TURNED = CFrame.Angles(0, math.pi / 2, 0) -- the edge points forward
local GRIPS = {
	Axe = CFrame.new(0, 0.9, 0) * TURNED:Inverse(),
	Sword = CFrame.new(0, 1.8, 0) * TURNED * CFrame.Angles(math.pi, 0, 0),
	Gun = CFrame.Angles(math.pi / 2, 0, 0), -- the barrel points where the hand points
}

local function holdWeapon(player, character)
	if player:GetAttribute("Mount") then
		return -- both hands are on the ballista
	end
	local slot = player:GetAttribute("Equipped")
	local id = slot == "Gun" and player:GetAttribute("Gun") or Config.meleeId(player)
	local limb = character:FindFirstChild("RightHand")
	if not limb then
		return
	end
	local grip = limb:FindFirstChild("RightGripAttachment")
	local origin = (grip and grip.CFrame or CFrame.new(0, -limb.Size.Y / 2, 0)) * GRIPS[slot]
	local model = Instance.new("Model")
	model.Name = "HeldWeapon"
	model:SetAttribute("Id", id)
	local look = ItemLook.make(id)
	local base = look.CFrame
	local list = look:GetChildren()
	table.insert(list, look)
	for _, part in list do
		if part:IsA("BasePart") then
			local weld = Instance.new("Weld")
			weld.Part0 = limb
			weld.Part1 = part
			-- Guns are drawn around the trigger, blades around their middle
			weld.C0 = origin * (slot == "Gun" and part.CFrame or base:ToObjectSpace(part.CFrame))
			part.CFrame = limb.CFrame * weld.C0
			part.Anchored = false
			part.Massless = true
			part.CastShadow = true
			weld.Parent = part
			part.Parent = model
		end
	end
	model.Parent = character
end

-- The round shield: on the left arm, or on the back while both hands hold a gun
local function wearShield(player, character)
	local gun = player:GetAttribute("Equipped") == "Gun"
	local kind = player:GetAttribute("Own_Buckler") and "Buckler" or player:GetAttribute("Own_GiltShield") and "GiltShield" or "Shield"
	local limb = character:FindFirstChild(gun and "UpperTorso" or "LeftLowerArm")
	if not limb or not player:GetAttribute("Own_" .. kind) then
		return
	end
	local offset = gun and CFrame.new(0, 0, 0.75) * CFrame.Angles(0, -math.pi / 2, 0) or CFrame.new(-0.62, -0.1, 0) * CFrame.Angles(0, math.pi, 0)
	local model = Instance.new("Model")
	model.Name = "HeldShield"
	local look = ItemLook.make(kind)
	local base = look.CFrame
	local list = look:GetChildren()
	table.insert(list, look)
	for _, part in list do
		if part:IsA("BasePart") then
			local weld = Instance.new("Weld")
			weld.Part0 = limb
			weld.Part1 = part
			weld.C0 = offset * base:ToObjectSpace(part.CFrame)
			part.CFrame = limb.CFrame * weld.C0
			part.Anchored = false
			part.Massless = true
			weld.Parent = part
			part.Parent = model
		end
	end
	model.Parent = character
end

-- Which clothes of the avatar would poke through a piece of armour
local T = Enum.AccessoryType
local COVERS = {
	Head = { [T.Hat] = true, [T.Hair] = true },
	Chest = { [T.Jacket] = true, [T.Sweater] = true, [T.Shirt] = true, [T.TShirt] = true },
	Legs = { [T.Pants] = true, [T.Shorts] = true, [T.DressSkirt] = true },
	Feet = { [T.LeftShoe] = true, [T.RightShoe] = true },
}

-- The armour and the cloak. Built again only when something new is worn
local function wearArmour(player, character)
	local ids = {}
	for _, slot in Armour.Slots do
		local kind = Config.armourKind(player, slot)
		if kind > 0 then
			table.insert(ids, slot .. kind)
		end
		for _, own in character:GetChildren() do
			local handle = COVERS[slot] and own:IsA("Accessory") and COVERS[slot][own.AccessoryType] and own:FindFirstChild("Handle")
			if handle then
				handle.Transparency = kind > 0 and 1 or 0
			end
		end
	end
	if player:GetAttribute("Own_Cloak") then
		table.insert(ids, "Cloak")
	end
	if player:GetAttribute("Own_Mantle") then
		table.insert(ids, "Mantle")
	end
	local look = table.concat(ids, " ")
	local worn = character:FindFirstChild("WornArmour")
	if worn and worn:GetAttribute("Look") == look then
		return
	elseif worn then
		worn:Destroy()
	end
	worn = Instance.new("Model")
	worn.Name = "WornArmour"
	worn:SetAttribute("Look", look)
	for _, id in ids do
		Armour.wear(character, id).Parent = worn
	end
	worn.Parent = character
end

-- The crown sits on the hair, or around the helm
local function wearCrown(player, character)
	local head = character:FindFirstChild("Head")
	local crown = player:GetAttribute("Own_SunCrown")
	local helm = Config.armourKind(player, "Head") > 0
	local lift = head and head.Size.Y * 0.52 or 0 -- the crown sits on the hair
	for _, own in character:GetChildren() do
		if own:IsA("Accessory") and (own.AccessoryType == Enum.AccessoryType.Hat or own.AccessoryType == Enum.AccessoryType.Hair) then
			local handle = own:FindFirstChild("Handle")
			if handle then
				local hide = own.AccessoryType == Enum.AccessoryType.Hat and crown or helm
				handle.Transparency = hide and 1 or 0
				if head and not hide then
					local top = head.CFrame:PointToObjectSpace(handle.Position).Y + handle.Size.Y / 2
					lift = math.clamp(top - 0.4, lift, head.Size.Y * 0.52 + 0.9)
				end
			end
		end
	end
	if not head or not crown then
		return
	end
	if helm then
		lift = head.Size.Y * 0.42
	end
	local model = Instance.new("Model")
	model.Name = "HeldHat"
	local look = ItemLook.make("SunCrown")
	local scale = head.Size.X / 1.2 * (helm and 1.16 or 1.1)
	local list = look:GetChildren()
	table.insert(list, look)
	local base = look.CFrame
	for _, part in list do
		if part:IsA("BasePart") then
			local offset = base:ToObjectSpace(part.CFrame)
			part.Size *= scale
			local weld = Instance.new("Weld")
			weld.Part0 = head
			weld.Part1 = part
			weld.C0 = CFrame.new(0, lift, 0) * (offset.Rotation + offset.Position * scale)
			part.CFrame = head.CFrame * weld.C0
			part.Anchored = false
			part.Massless = true
			weld.Parent = part
			part.Parent = model
		end
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 214, 120)
	glow.Range = Config.SunCrown.Radius + 6
	glow.Brightness = 1.6
	glow.Parent = look
	model.Parent = character
end

-- What somebody has done for good hangs around the foot of the lantern (Config.Deeds)
local CHARMS = {
	FirstNight = { { Size = Vector3.new(0.28, 0.28, 0.28), Place = CFrame.new(-0.3, -0.82, 0.3), Shape = Enum.PartType.Ball, Material = Enum.Material.Neon } },
	BrightFire = {
		{ Size = Vector3.new(0.22, 0.22, 0.14), Place = CFrame.new(0.3, -0.88, 0.3) * CFrame.Angles(0, 0, math.rad(45)), Material = Enum.Material.Neon },
		{ Size = Vector3.new(0.12, 0.24, 0.12), Place = CFrame.new(0.3, -0.74, 0.3), Material = Enum.Material.Neon },
	},
	NotAlone = {
		{ Size = Vector3.new(0.05, 0.7, 0.16), Place = CFrame.new(-0.5, -0.35, 0.1) * CFrame.Angles(math.rad(-12), 0, 0), Material = Enum.Material.Fabric },
		{ Size = Vector3.new(0.05, 0.55, 0.16), Place = CFrame.new(-0.5, -0.3, -0.04) * CFrame.Angles(math.rad(14), 0, 0), Material = Enum.Material.Fabric },
	},
	TheWallHeld = {
		{ Size = Vector3.new(0.09, 0.46, 0.46), Place = CFrame.new(0, -0.05, 0.5) * CFrame.Angles(0, math.rad(90), 0), Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal },
		{ Size = Vector3.new(0.16, 0.16, 0.16), Place = CFrame.new(0, -0.05, 0.55), Shape = Enum.PartType.Ball, Material = Enum.Material.Metal },
	},
}
local CAGE = CFrame.new(0, 0, -0.5) -- the lantern in the hand

local function addCharms(player, parts)
	local done = string.split(player:GetAttribute("Deeds") or "", ",")
	for _, deed in Config.Deeds do
		for _, piece in table.find(done, deed.Id) and CHARMS[deed.Id] or {} do
			local part = table.clone(piece)
			part.Name = "Charm"
			part.Offset = CAGE * piece.Place
			part.Color = deed.Color
			table.insert(parts, part)
		end
	end
	return parts
end

-- For the echo of a player (Echo.luau). wearer: answers GetAttribute like a player
function PlayerSystem.dress(wearer, character)
	wearArmour(wearer, character)
	holdWeapon(wearer, character)
	wearShield(wearer, character)
	wearCrown(wearer, character)
end

local function updateHeld(player)
	local character = player.Character
	if not character then
		return
	end
	for _, name in { "HeldWeapon", "HeldLantern", "HeldShield", "HeldHat" } do
		local old = character:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	wearArmour(player, character)
	OrderLook.wear(character, player:GetAttribute("Order") or "")
	if player:GetAttribute("Status") == "Downed" then
		return -- it lies on the ground. The clients show it
	end
	if player:GetAttribute("Sleeping") then
		return
	end
	holdWeapon(player, character)
	wearShield(player, character)
	wearCrown(player, character)
	local on = player:GetAttribute("LanternOn")
	local glass = player:GetAttribute("Own_Dawnglass") -- a splinter of the false sun burns in it
	local lantern = attach(character, "HeldLantern", "LeftHand", addCharms(player, {
		{ Name = "Cage", Model = "Lantern", Scale = 1, Offset = CAGE },
		{
			Name = "Flame",
			Size = Vector3.new(0.6, 0.55, 0.6),
			Offset = CAGE * CFrame.new(0, -0.15, 0),
			Place = CFrame.new(0, -0.15, 0),
			Color = on and (glass and Color3.fromRGB(255, 176, 236) or Color3.fromRGB(255, 196, 110)) or Color3.fromRGB(70, 60, 50),
			Material = on and Enum.Material.Neon or Enum.Material.Glass,
		},
	}))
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
		beam.Range = glass and 60 or 46
		beam.Color = glass and Color3.fromRGB(255, 206, 186) or Color3.fromRGB(255, 208, 140)
	end
	if on and lantern then
		local glow = Instance.new("PointLight")
		glow.Range = glass and 18 or 14
		glow.Brightness = 1
		glow.Color = glass and Color3.fromRGB(255, 170, 214) or Color3.fromRGB(255, 196, 110)
		glow.Parent = lantern.Flame
	end
end

-- All that somebody carried lies there in one bag
local function dropAll(player, position)
	local inside = {}
	for _, id in Config.ItemOrder do
		local amount = Items.take(player, id, math.huge)
		if amount > 0 then
			inside[id] = amount
		end
	end
	if next(inside) then
		Stashes.dropBag(player, position, inside)
	end
end

local lastSeen = {} -- the character is already gone when a player leaves

-- A body can come before the ground does on a slow device, and then it falls through the world.
-- So it stands still on the ground until the land around it is there
local settling = {}
local function settle(player, spot)
	local character, root = player.Character, State.rootOf(player)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or settling[player] == character then
		return
	end
	settling[player] = character
	root.Anchored = true
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(CFrame.new(spot + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2 + 0.3, 0)) * character:GetPivot().Rotation)
	lastSeen[player] = root.Position
	task.spawn(function()
		if workspace.StreamingEnabled then
			pcall(player.RequestStreamAroundAsync, player, spot, 5)
		end
		task.wait(0.4)
		if settling[player] ~= character then
			return
		end
		settling[player] = nil
		if root.Parent and State.isAlive(player) and not player:GetAttribute("Frozen") and not player:GetAttribute("Mount") and not player:GetAttribute("Sleeping") then
			root.Anchored = false
		end
	end)
end
local fellInRun = {} -- UserId of everyone who lies somewhere, so that rejoining does not heal them

-- Is there something solid above this place?
local roofParams = RaycastParams.new()
roofParams.FilterType = Enum.RaycastFilterType.Include
roofParams.RespectCanCollide = true
function PlayerSystem.underRoof(position)
	roofParams.FilterDescendantsInstances = { workspace:FindFirstChild("Houses"), workspace:FindFirstChild("Children"), workspace:FindFirstChild("World"), workspace:FindFirstChild("Indoors") }
	return workspace:Raycast(position, Vector3.new(0, 34, 0), roofParams) ~= nil
end

-- Falling and being brought back ------------------------------------------------------
-- Nobody gets up on their own for free. A friend comes to the body with a bandage or a medkit,
-- or the one who fell pays (Rise).

local spirits = Instance.new("Folder")
spirits.Name = "Spirits"
spirits.Parent = workspace

local function removeSpirit(player)
	local spirit = spirits:FindFirstChild(tostring(player.UserId))
	if spirit then
		spirit:Destroy()
	end
end

-- The spirit of someone who fell. They steer it themselves, and it warms friends nearby
local function makeSpirit(player, position)
	removeSpirit(player)
	local spirit = Instance.new("Part")
	spirit.Name = tostring(player.UserId)
	spirit.Shape = Enum.PartType.Ball
	spirit.Size = Vector3.new(1.1, 1.1, 1.1)
	spirit.Color = Color3.fromRGB(150, 214, 255)
	spirit.Material = Enum.Material.Neon
	spirit.Transparency = 1 -- the clients show it when it rises
	spirit.CanCollide = false
	spirit.CanQuery = false
	spirit.CanTouch = false
	spirit.CFrame = CFrame.new(position + Vector3.new(0, 1, 0))
	local middle = Instance.new("Attachment")
	middle.Parent = spirit
	local drive = Instance.new("LinearVelocity")
	drive.Name = "Drive"
	drive.Attachment0 = middle
	drive.MaxForce = math.huge
	drive.VectorVelocity = Vector3.zero
	drive.Parent = spirit
	spirit.Parent = spirits
	spirit:SetNetworkOwner(player)
end

local function getUp(player, health)
	fellInRun[player.UserId] = nil
	removeSpirit(player)
	local root = State.rootOf(player)
	local prompt = root and root:FindFirstChild("RevivePrompt")
	if prompt then
		prompt:Destroy()
	end
	if root then
		root.Anchored = false
	end
	player:SetAttribute("Status", "Alive")
	player:SetAttribute("Health", health)
	player:SetAttribute("Hunger", math.max(player:GetAttribute("Hunger"), 20))
	player:SetAttribute("Cold", math.min(player:GetAttribute("Cold") or 0, 30))
	State.updateSpeed(player)
	updateHeld(player)
	State.fx("revive", root and root.Position)
end

local function healerItem(helper)
	for _, id in Config.HealOrder do
		if Items.count(helper, id) > 0 then
			return id
		end
	end
	return nil
end

local function revive(player, helper)
	if player:GetAttribute("Status") ~= "Downed" or not State.isAlive(helper) or not State.isRunning() then
		return
	end
	local id = healerItem(helper)
	if not id then
		State.notify("You need a bandage or a medkit to bring " .. player.DisplayName .. " back", "danger", helper)
		return
	end
	Items.take(helper, id, 1)
	helper:SetAttribute("Kneeling", false)
	getUp(player, Config.Heal[id].Revive)
	Profile.count(helper, "Care")
	State.notify(helper.DisplayName .. " brought " .. player.DisplayName .. " back", "good")
end

local webUntil, venomUntil = {}, {} -- spider web and venom: player -> until when
local shielded = {} -- player -> until when nothing hurts them

function PlayerSystem.canRise(player)
	return player:GetAttribute("Status") == "Downed" and State.isRunning() and State.rootOf(player) ~= nil
end

-- Paid for (Rise). They stand up where they fell, or at the keep if that place is in the Gloom now
function PlayerSystem.rise(player)
	if not PlayerSystem.canRise(player) then
		return false
	end
	local root = State.rootOf(player)
	if not State.isBelow(root.Position) and State.flatDistance(root.Position, Vector3.zero) > State.get("WorldRadius") - 10 then
		player.Character:PivotTo(CFrame.new(Items.groundAt(0, 14) + Vector3.new(0, 3, 0)))
	end
	shielded[player] = os.clock() + Config.Rise.Shield
	getUp(player, Config.Rise.Health)
	player:SetAttribute("Hunger", math.max(player:GetAttribute("Hunger"), Config.Rise.Hunger))
	player:SetAttribute("Cold", 0)
	State.notify(player.DisplayName .. " rose again", "good")
	return true
end

-- The body stays where it fell until someone comes
local function layDown(player)
	local root = State.rootOf(player)
	if not root then
		return
	end
	local floor = Items.floorAt(root.Position)
	root.Anchored = true
	root.CFrame = CFrame.new(floor + Vector3.new(0, 2.9, 0)) * root.CFrame.Rotation
	State.updateSpeed(player)
	updateHeld(player)
	makeSpirit(player, floor + Vector3.new(0, 2, 0))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RevivePrompt"
	prompt.ActionText = "Bring back"
	prompt.ObjectText = player.DisplayName .. " (bandage or medkit)"
	prompt.HoldDuration = Config.ReviveSeconds
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.PromptButtonHoldBegan:Connect(function(helper)
		if helper ~= player and not healerItem(helper) then
			State.notify("You need a bandage or a medkit", "danger", helper)
		elseif helper ~= player then
			helper:SetAttribute("Kneeling", true) -- the clients show it
		end
	end)
	prompt.PromptButtonHoldEnded:Connect(function(helper)
		helper:SetAttribute("Kneeling", false)
	end)
	prompt.Triggered:Connect(function(helper)
		if helper ~= player then
			revive(player, helper)
		end
	end)
	prompt.Parent = root
end

-- Echo.luau remembers how somebody fell
function PlayerSystem.onFall() end

local function down(player)
	if not player:GetAttribute("DownedAt") or player:GetAttribute("Status") == "Alive" then
		PlayerSystem.onFall(player)
	end
	fellInRun[player.UserId] = true
	player:SetAttribute("Filming", nil) -- first, so that an admin sees the scene of the fall
	player:SetAttribute("Spectating", nil)
	player:SetAttribute("Health", 0)
	player:SetAttribute("DownedAt", workspace:GetServerTimeNow())
	player:SetAttribute("Status", "Downed")
	player:SetAttribute("LanternOn", false)
	player:SetAttribute("Hunted", false)
	player:SetAttribute("Sprinting", false)
	player:SetAttribute("Held", false)
	player:SetAttribute("Webbed", false)
	player:SetAttribute("Venom", false)
	State.set("LastFell", workspace:GetServerTimeNow())
	local root = State.rootOf(player)
	State.fx("fallen", root and root.Position)
	if root then
		dropAll(player, root.Position)
	else
		Items.clear(player)
	end
	layDown(player)
	for _, other in Players:GetPlayers() do
		if other ~= player then -- the one who fell sees the scene instead
			State.notify(player.DisplayName .. " has fallen! Bring a bandage or a medkit", "danger", other)
		end
	end
end

-- Under stones, armour and shield do not help
function PlayerSystem.fall(player)
	if State.isAlive(player) and State.isRunning() and not player:GetAttribute("God") then
		player:SetAttribute("FellTo", "Catacombs")
		down(player)
	end
end

-- Someone who lies in a place that is about to go lies somewhere else then. Whoever still stands just goes there
function PlayerSystem.carryBody(player, at)
	local root = State.rootOf(player)
	if not root then
		return
	end
	local prompt = root:FindFirstChild("RevivePrompt")
	if prompt then
		prompt:Destroy()
	end
	player.Character:PivotTo(CFrame.new(at) * CFrame.Angles(0, math.random() * 6, 0))
	lastSeen[player] = at
	if player:GetAttribute("Status") == "Downed" then
		layDown(player)
	end
end

-- The Life Candle: everyone who lies somewhere stands up
function PlayerSystem.raiseAll()
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Status") == "Downed" then
			getUp(player, 60)
		end
	end
end

-- Leaving the game drops the satchel, so the team does not lose it
function PlayerSystem.leave(player)
	local position = lastSeen[player]
	lastSeen[player] = nil
	settling[player] = nil
	shielded[player] = nil
	webUntil[player], venomUntil[player] = nil, nil
	removeSpirit(player)
	if position and State.isRunning() then
		dropAll(player, position)
	end
end

-- Stuck in a trap for a moment
function PlayerSystem.hold(player, seconds)
	player:SetAttribute("Held", true)
	State.updateSpeed(player)
	task.delay(seconds, function()
		if player.Parent then
			player:SetAttribute("Held", false)
			State.updateSpeed(player)
		end
	end)
end

-- from: where the attacker stands. push: how hard it throws them back, 20 when left out
-- cause: a key of Config.Endings, for the card at the end
function PlayerSystem.damage(player, amount, position, from, push, cause)
	if not State.isAlive(player) or not State.isRunning() or os.clock() < (shielded[player] or 0) or player:GetAttribute("God") then
		return
	end
	if from and position and math.abs(from.Y - position.Y) > 60 then
		return -- the rooms of the house are far above the ground
	end
	if position then -- a blow. Armour does not help against hunger or the Gloom
		local guard, set = Config.armourOf(player)
		amount *= 1 - guard
		if set >= 2 then
			push = (push or 20) * Config.Armour.Firm
		end
		if player:GetAttribute("Feasted") then
			amount *= Config.FeastTable.Guard
		end
		if player:GetAttribute("Own_Mantle") then
			amount *= Config.Mantle
		end
		if State.brave() then
			amount *= Config.Banner.Guard
		end
		if player:GetAttribute("Order") == "Lamplighter" then
			amount *= Config.Order.Hurt
		end
		local root = State.rootOf(player)
		local buckler = player:GetAttribute("Own_Buckler")
		if from and (buckler or player:GetAttribute("Own_Shield")) and player:GetAttribute("Equipped") ~= "Gun" then
			local way = (from - root.Position) * Vector3.new(1, 0, 1)
			if way.Magnitude > 0.1 and way.Unit:Dot(root.CFrame.LookVector) > 0.2 then
				amount *= buckler and Config.Buckler.Guard or player:GetAttribute("Own_GiltShield") and Config.GiltShield or Config.Shield
				if (buckler or player:GetAttribute("Order") == "Shieldbearer") and PlayerSystem.onBlock then
					PlayerSystem.onBlock(from, player:GetAttribute("Order") == "Shieldbearer" and Config.Order.Stun or Config.Buckler.Stun) -- Enemies.luau: it stuns who struck
				end
				player:SetAttribute("Blocks", (player:GetAttribute("Blocks") or 0) + 1)
				State.fx("hitMetal", root.Position + root.CFrame.LookVector * 1.5)
			end
		end
	end
	local health = player:GetAttribute("Health") - amount * State.mods.DamageTaken
	player:SetAttribute("Health", math.max(health, 0))
	if position then
		local away = from and Vector3.new(position.X - from.X, 0, position.Z - from.Z) or Vector3.zero
		player:SetAttribute("HurtFrom", away.Magnitude > 0.1 and away.Unit or Vector3.zero)
		player:SetAttribute("HurtPush", push or 20)
		player:SetAttribute("Hurts", (player:GetAttribute("Hurts") or 0) + 1) -- the clients show the flinch
		State.fx("hurt", position)
	end
	if health <= 0 then
		player:SetAttribute("FellTo", Config.Endings[cause] and cause or "Other")
		down(player)
	end
end

-- Spiders. The clients show the web on the legs and the green edge of the screen
function PlayerSystem.web(player)
	local root = State.rootOf(player)
	if not State.isAlive(player) or player:GetAttribute("God") then
		return
	end
	if player:GetAttribute("Own_Mantle") then
		State.fx("webCut", root.Position)
		return
	end
	local till = os.clock() + Config.Web.Seconds
	webUntil[player] = till
	player:SetAttribute("Webbed", true)
	State.updateSpeed(player)
	State.fx("webHit", root.Position)
	State.notify("Web sticks to your legs. You are slow!", "danger", player)
	task.delay(Config.Web.Seconds, function()
		if webUntil[player] == till and player.Parent then
			PlayerSystem.cleanWeb(player)
		end
	end)
end

function PlayerSystem.cleanWeb(player)
	webUntil[player] = nil
	if player:GetAttribute("Webbed") then
		player:SetAttribute("Webbed", false)
		State.updateSpeed(player)
	end
end

function PlayerSystem.poison(player)
	if not State.isAlive(player) or player:GetAttribute("God") or player:GetAttribute("Own_Mantle") or os.clock() < (shielded[player] or 0) then
		return
	end
	if not player:GetAttribute("Venom") then
		player:SetAttribute("Venom", true)
		State.notify("Spider venom! You lose health. A bandage stops it", "danger", player)
	end
	venomUntil[player] = os.clock() + Config.Venom.Seconds
	State.fx("venom", State.rootOf(player).Position)
end

local function endVenom(player)
	venomUntil[player] = nil
	player:SetAttribute("Venom", false)
end

function PlayerSystem.heal(player, amount)
	player:SetAttribute("Health", math.clamp(player:GetAttribute("Health") + amount, 1, P.MaxHealth))
end

-- Fresh start for one player
function PlayerSystem.prepare(player)
	Items.clear(player)
	local defaults = {
		Health = P.MaxHealth,
		Hunger = P.StartHunger,
		Hungry = 0,
		FellTo = "",
		FedLogs = 0,
		Cold = 0,
		Stamina = 100,
		Sprinting = false,
		Held = false,
		Mount = false,
		Inside = false,
		Sleeping = false,
		Passing = false,
		Kneeling = false,
		Noise = 0,
		Lantern = P.LanternStart,
		LanternOn = false,
		DownedAt = 0,
		Equipped = "Axe",
		HasSword = false,
		SatchelCap = Config.SatchelTiers[1],
		Gun = "",
		ReloadEnds = 0,
		Kit_Bolt = 0,
		Kit_FireBolt = 0,
		Kit_Shot = 0,
		Carrying = 0,
		Hunted = false,
		Webbed = false, -- spider web on the legs
		Venom = false,
		Feasted = false, -- at the feast table, until dawn
		Status = "Dead",
	}
	for _, recipe in Config.Recipes do
		if recipe.Kind == "Gear" then
			defaults["Own_" .. recipe.Id] = false
		elseif recipe.Kind == "Place" then
			defaults["Kit_" .. recipe.Id] = 0
		end
	end
	for _, relic in Config.Relics do
		defaults["Own_" .. relic.Id] = false
	end
	for name, value in defaults do
		player:SetAttribute(name, value)
	end
	PlayerSystem.onPrepare(player)
	Items.give(player, "Bandage", 1)
end

-- Orders.luau: what an order brings along
function PlayerSystem.onPrepare() end

-- By the best satchel. An Outrider carries less
function PlayerSystem.sizeBag(player)
	local tier = player:GetAttribute("Own_Satchel3") and 3 or player:GetAttribute("Own_Satchel2") and 2 or 1
	player:SetAttribute("SatchelCap", Config.SatchelTiers[tier] - (player:GetAttribute("Order") == "Outrider" and Config.Order.Bag or 0))
end

local before = { Buckler = "GiltShield", WardenLantern = "Lantern2" } -- what a better piece replaces
for _, recipe in Config.Recipes do
	before[recipe.Id] = before[recipe.Id] or recipe.After
end

function PlayerSystem.giveGear(player, id)
	local owned = id
	while owned do -- whoever finds a better one needs no worse one
		player:SetAttribute("Own_" .. owned, true)
		if owned == "Sword" then
			player:SetAttribute("HasSword", true)
		end
		owned = before[owned]
	end
	if id == "Sword" then
		player:SetAttribute("HasSword", true)
		player:SetAttribute("Equipped", "Sword")
	elseif Config.Guns[id] then
		local ammo = "Kit_" .. Config.Guns[id].Ammo
		player:SetAttribute(ammo, (player:GetAttribute(ammo) or 0) + 5)
		player:SetAttribute("Gun", id)
		player:SetAttribute("Equipped", "Gun")
	elseif id == "Satchel2" or id == "Satchel3" then
		PlayerSystem.sizeBag(player)
	end
	updateHeld(player)
end

-- The better axes and swords replace the first ones. Nothing while a gun is in hand
function PlayerSystem.weapon(player)
	return player:GetAttribute("Equipped") ~= "Gun" and Config.Weapons[Config.meleeId(player)] or nil
end

local spawning = {}

-- at: where to put them, otherwise at the keep
function PlayerSystem.spawn(player, at)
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
	character.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- friends stay on the map however far they are
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Died:Connect(function()
		-- Only falling out of the world or a reset can do this. The body comes back to where they stood
		if player.Character ~= character or not State.isRunning() then
			return
		end
		local at = lastSeen[player] or Vector3.new(0, 4, 12)
		fellInRun[player.UserId] = true
		player:SetAttribute("Status", "Dead")
		PlayerSystem.spawn(player, at.Y > State.INDOORS and at - Vector3.new(0, 2, 0) or Items.groundAt(at.X, at.Z))
	end)
	State.updateSpeed(player)
	player:SetAttribute("Health", math.max(player:GetAttribute("Health"), 60))
	player:SetAttribute("Status", "Alive")
	player:SetAttribute("Inside", at ~= nil and State.isInside(at))
	player:SetAttribute("Below", at ~= nil and State.isBelow(at))
	if at then
		character:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	end
	if fellInRun[player.UserId] then
		down(player)
	else
		if not at then
			local here = character:GetPivot().Position
			settle(player, Items.groundAt(here.X, here.Z))
		end
		updateHeld(player)
	end
end

-- People who joined at night come in with the dawn. The fallen do not
function PlayerSystem.spawnWaiting(ready)
	for player in ready do
		if player:GetAttribute("Status") == "Dead" and not player:GetAttribute("AtCard") then
			task.spawn(PlayerSystem.spawn, player)
		end
	end
end

function PlayerSystem.newRun()
	table.clear(fellInRun)
	table.clear(lastSeen)
	spirits:ClearAllChildren()
end

local actions = {}

function actions.Equip(player, weapon)
	local owned = weapon == "Axe"
		or (weapon == "Sword" and player:GetAttribute("HasSword"))
		or (weapon == "Gun" and player:GetAttribute("Gun") ~= "")
	if owned and player:GetAttribute("Equipped") ~= weapon and not player:GetAttribute("Mount") then
		player:SetAttribute("Equipped", weapon)
		updateHeld(player)
	end
end

function actions.PickGun(player, id)
	if type(id) == "string" and Config.Guns[id] and not player:GetAttribute("Mount") and player:GetAttribute("Own_" .. id) then
		player:SetAttribute("Gun", id)
		player:SetAttribute("Equipped", "Gun")
		updateHeld(player)
	end
end

function actions.Sprint(player, on)
	on = on == true and player:GetAttribute("Stamina") > Config.Sprint.Again
	if player:GetAttribute("Sprinting") ~= on then
		player:SetAttribute("Sprinting", on)
		State.updateSpeed(player)
	end
end

function actions.Lantern(player)
	local on = player:GetAttribute("LanternOn")
	if not on and player:GetAttribute("Lantern") < 5 then
		State.notify("The lantern is spent. Recharge it at the fire", "info", player)
		return
	end
	player:SetAttribute("LanternOn", not on)
	updateHeld(player)
end

-- The clients show the hand going to the mouth, or the bandage
local function gesture(player, kind, id)
	player:SetAttribute("GestureItem", id)
	player:SetAttribute("Gesture", kind .. ((tonumber(string.match(player:GetAttribute("Gesture") or "", "%d+")) or 0) + 1))
end

-- id: from the bag. Without it the best food is eaten
function actions.Eat(player, id)
	if id == nil then
		for _, food in Config.EatOrder do
			if Items.count(player, food) > 0 then
				id = food
				break
			end
		end
		if not id then
			State.notify("You have no food. Pick berries, search houses or hunt wolves", "info", player)
			return
		end
	end
	local food = type(id) == "string" and Config.Food[id]
	if not food or Items.count(player, id) == 0 then
		return
	end
	local hunger, health = player:GetAttribute("Hunger"), player:GetAttribute("Health")
	if hunger >= P.MaxHunger - 1 and (health >= P.MaxHealth or food.Health <= 0) and (player:GetAttribute("Cold") or 0) < 10 then
		State.notify("You are full", "info", player)
		return
	end
	Items.take(player, id, 1)
	player:SetAttribute("Hunger", math.min(hunger + food.Hunger, P.MaxHunger))
	PlayerSystem.heal(player, food.Health)
	if food.Warmth then
		player:SetAttribute("Cold", math.max((player:GetAttribute("Cold") or 0) - food.Warmth, 0))
	end
	gesture(player, "Eat", id)
	State.fx("eat", State.rootOf(player).Position)
	State.notify(Config.Items[id].Name .. ": +" .. food.Hunger .. " food" .. (food.Health ~= 0 and string.format(", %+d health", food.Health) or ""), food.Health < 0 and "danger" or "good", player)
end

-- id: from the bag. Without it a bandage is used, or else a medkit
function actions.Heal(player, id)
	id = id == nil and healerItem(player) or id
	if id == nil then
		State.notify("You have no bandage. Make one from a pelt", "info", player)
		return
	end
	local heal = type(id) == "string" and Config.Heal[id]
	if not heal or Items.count(player, id) == 0 then
		return
	end
	if player:GetAttribute("Health") >= P.MaxHealth and not player:GetAttribute("Venom") then
		State.notify("You are not hurt", "info", player)
		return
	end
	Items.take(player, id, 1)
	endVenom(player)
	PlayerSystem.heal(player, heal.Health * (player:GetAttribute("Order") == "Healer" and Config.Order.Heal or 1))
	Profile.count(player, "Care")
	gesture(player, "Heal", id)
	State.fx("bandage", State.rootOf(player).Position)
end

-- A sun-tallow candle, set on the ground
function actions.Light(player, id)
	if id == "Candle" and State.isRunning() and Items.take(player, "Candle", 1) > 0 then
		local root = State.rootOf(player)
		local at = Items.floorAt(root.Position + root.CFrame.LookVector * 2.5)
		Beacon.lightCandle(at)
		State.fx("feed", at)
		State.notify("Nothing touches you in its light. It burns " .. Config.Candle.Seconds .. " seconds", "good", player)
	end
end

function actions.Drop(player, id)
	if type(id) == "string" and Config.Items[id] and Items.take(player, id, 1) > 0 then
		local root = State.rootOf(player)
		Items.drop(id, root.Position + root.CFrame.LookVector * 4, 1)
	end
end

-- A spirit points at something for its friends
local nextPing = {}
function PlayerSystem.ping(player)
	local spirit = spirits:FindFirstChild(tostring(player.UserId))
	if spirit and player:GetAttribute("Status") == "Downed" and os.clock() >= (nextPing[player] or 0) then
		nextPing[player] = os.clock() + 4
		State.fx("ping", Items.floorAt(spirit.Position))
	end
end

-- Cold and stamina ---------------------------------------------------------------------

local function nearSpirit(position)
	for _, spirit in spirits:GetChildren() do
		if (spirit.Position - position).Magnitude < Config.Spirit.Warmth then
			return true
		end
	end
	return false
end

local function stepCold(player, root, dt)
	local cold = player:GetAttribute("Cold") or 0
	local settings = Config.Cold
	local long = State.isNight() and State.get("Special") == "Long" -- the light alone does not warm then
	local change
	if State.isBelow(root.Position) then
		change = -1 -- no wind and no rain down there
	elseif Beacon.isSafe(root.Position, long and Config.Special.Kinds.Long.Warm) then
		change = -settings.Warm
	else
		local roof = PlayerSystem.underRoof(root.Position)
		change = long and Config.Special.Kinds.Long.Cold or State.isNight() and settings.Night or 0
		if State.get("Raining") and not roof then
			change += settings.Rain
		end
		if change > 0 then
			change *= State.mods.Cold
			change *= player:GetAttribute("LanternOn") and settings.Lantern or 1
			change *= player:GetAttribute("Own_Cloak") and settings.Cloak or 1
			change *= select(2, Config.armourOf(player)) >= 1 and Config.Armour.Warm or 1
			if nearSpirit(root.Position) then
				change = -1
			elseif roof then
				change *= 0.5
			end
		else
			change = -settings.Day
		end
	end
	local after = math.clamp(cold + change * dt, 0, 100)
	if after ~= cold then
		player:SetAttribute("Cold", after)
		if (cold >= settings.Slow) ~= (after >= settings.Slow) then
			State.updateSpeed(player)
			if after >= settings.Slow then
				State.notify("You are freezing. Get to a fire or light your lantern", "danger", player)
			end
		end
	end
	if after >= 100 then
		PlayerSystem.damage(player, settings.Damage * dt, nil, nil, nil, "Cold")
	end
end

local function stepStamina(player, root, dt)
	local stamina = player:GetAttribute("Stamina") or 100
	local velocity = root.AssemblyLinearVelocity
	local sprinting = player:GetAttribute("Sprinting") and Vector2.new(velocity.X, velocity.Z).Magnitude > 4
	local after = math.clamp(stamina + (sprinting and -Config.Sprint.Drain * (Config.Armour.Run[Config.armourKind(player, "Feet")] or 1) * (player:GetAttribute("Order") == "Outrider" and Config.Order.Breath or 1) or Config.Sprint.Gain) * dt, 0, 100)
	if after ~= stamina then
		player:SetAttribute("Stamina", after)
	end
	if after <= 0 and player:GetAttribute("Sprinting") then
		player:SetAttribute("Sprinting", false)
		State.updateSpeed(player)
	end
	return sprinting
end

-- Twice, long before it hurts. Eating makes both possible again
local HUNGRY = {
	{ "You are getting hungry. Pick berries while it is day", "You are getting hungry. Eat something", "info" },
	{ "You are very hungry! Find food, or you lose health soon", "You are very hungry! Eat now", "danger" },
}
local function hungerSigns(player, hunger)
	local signs = P.HungerSigns
	local stage = hunger <= signs[2] and 2 or hunger <= signs[1] and 1 or 0
	local before = player:GetAttribute("Hungry") or 0
	if stage == before then
		return
	end
	player:SetAttribute("Hungry", stage) -- the clients play the sound
	if stage > before then
		local fed = false
		for _, id in Config.EatOrder do
			fed = fed or Items.count(player, id) > 0
		end
		State.notify(HUNGRY[stage][fed and 2 or 1], HUNGRY[stage][3], player)
	end
end

PlayerSystem.actions = actions
Stashes.giveGear = PlayerSystem.giveGear
PlayerSystem.updateHeld = updateHeld
PlayerSystem.gesture = gesture

function PlayerSystem.step(dt)
	for _, player in Players:GetPlayers() do
		local root = State.rootOf(player)
		if root and root.Position.Y > -20 then
			lastSeen[player] = root.Position
		elseif root and State.isAlive(player) then -- through the ground: nobody's fault, so back up without harm
			local spot = lastSeen[player] or Vector3.new(0, 4, 12)
			settle(player, Items.groundAt(spot.X, spot.Z))
		end
		if root and State.isBelow(root.Position) ~= (player:GetAttribute("Below") == true) and not player:GetAttribute("Passing") then
			player:SetAttribute("Below", State.isBelow(root.Position))
		end
		if player:GetAttribute("Status") == "Alive" and root then
			local sprinting = stepStamina(player, root, dt)
			local hunger = math.max(player:GetAttribute("Hunger") - P.HungerDrain * (sprinting and 1.6 or 1) * dt, 0)
			player:SetAttribute("Hunger", hunger)
			hungerSigns(player, hunger)
			if hunger <= 0 then
				PlayerSystem.damage(player, P.StarveDamage * dt, nil, nil, nil, "Hunger")
			elseif hunger > P.RegenHunger and player:GetAttribute("Health") < P.MaxHealth then
				PlayerSystem.heal(player, P.RegenPerSecond * dt)
			end
			if player:GetAttribute("Health") < P.MaxHealth and player:GetAttribute("Health") > 0 and select(2, Config.armourOf(player)) >= 3 then
				PlayerSystem.heal(player, Config.Armour.Mend * dt)
			end
			stepCold(player, root, dt)
			if player:GetAttribute("Venom") then
				if os.clock() >= (venomUntil[player] or 0) then
					endVenom(player)
				else
					PlayerSystem.damage(player, Config.Venom.Damage * dt, nil, nil, nil, "Spider")
				end
			end

			local mired = root.Position.Y < 12 and Land.inBog(root.Position.X, root.Position.Z)
			if mired ~= (player:GetAttribute("Mired") == true) then
				player:SetAttribute("Mired", mired)
				State.updateSpeed(player)
				if mired and not player:GetAttribute("KnowsMud") then
					player:SetAttribute("KnowsMud", true)
					State.notify("The mud slows you down", "info", player)
				end
			end

			local candle = Beacon.byCandle(root.Position)
			if candle ~= (player:GetAttribute("ByCandle") == true) then
				player:SetAttribute("ByCandle", candle)
			end
			local gloom = not candle and not State.isBelow(root.Position) and State.flatDistance(root.Position, Vector3.zero) > State.get("WorldRadius")
			if gloom ~= (player:GetAttribute("InGloom") == true) then
				player:SetAttribute("InGloom", gloom)
			end
			if gloom and not (player:GetAttribute("Order") == "Lamplighter" and player:GetAttribute("LanternOn")) then
				PlayerSystem.damage(player, Config.Beacon.GloomDamage * dt, nil, nil, nil, "Fog")
			end

			local charge = player:GetAttribute("Lantern")
			if player:GetAttribute("LanternOn") then
				local share = player:GetAttribute("Own_WardenLantern") and 1 / 3 or player:GetAttribute("Own_Lantern2") and 0.5 or 1
				if player:GetAttribute("Own_Dawnglass") then
					share *= Config.Dawnglass.Drain
				end
				charge -= P.LanternDrain * State.mods.LanternDrain * share * dt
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
