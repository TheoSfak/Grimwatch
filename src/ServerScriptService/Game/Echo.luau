-- The echo: yourself, as you were when you last fell in an earlier run. It kneels in the forest near the
-- place where you fell, on about the same day. A lantern held at it brings it to rest, and it gives back
-- one thing you lost. Struck, or left alone until night, it wakes and fights. Numbers: Config.Echo.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Enemies = require(script.Parent.Enemies)
local Houses = require(script.Parent.Houses)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Profile = require(script.Parent.Profile)
local Stranger = require(script.Parent.Stranger)

local Echo = {}

local E = Config.Echo
local rng = Random.new()
local folder = Stranger.folder

local gear = {} -- id -> { Name, Level }
for _, recipe in Config.Recipes do
	if recipe.Kind == "Gear" then
		gear[recipe.Id] = { Name = recipe.Name, Level = recipe.Level }
	end
end
for _, relic in Config.Relics do
	gear[relic.Id] = { Name = relic.Name, Level = 4 }
end

local runTag = "" -- so that a fall in this run is not taken for one in an earlier run
local count, nextAt, building = 0, 0, false
local met = {} -- userId -> true: their echo has been here in this run
local echo = nil -- { Model, Root, Owner, Name, Last, Calm, Told }

local function clear()
	if echo then
		echo.Model:Destroy()
		echo = nil
	end
end

function Echo.reset()
	clear()
	runTag = HttpService:GenerateGUID(false)
	count, nextAt, building = 0, 0, false
	table.clear(met)
end

-- What a player is remembered by --------------------------------------------------------

function Echo.remember(player)
	local root = State.rootOf(player)
	if not root then
		return
	end
	local owned = {}
	for id in gear do
		if player:GetAttribute("Own_" .. id) then
			table.insert(owned, id)
		end
	end
	if player:GetAttribute("HasSword") and not table.find(owned, "Sword") then
		table.insert(owned, "Sword")
	end
	local at = root.Position
	Profile.setLast(player, {
		Run = runTag,
		Night = State.get("Night"),
		Angle = math.atan2(at.Z, at.X),
		Share = math.clamp(State.flatDistance(at, Vector3.zero) / State.get("WorldRadius"), 0, 1),
		Gear = owned,
	})
end
PlayerSystem.onFall = Echo.remember

-- From the store, so nothing in it can be trusted to have the right shape
local function lastOf(player)
	local last = Profile.last(player)
	if type(last) ~= "table" or last.Run == runTag then
		return nil
	end
	local owned = {}
	for _, id in type(last.Gear) == "table" and last.Gear or {} do
		if gear[id] then
			table.insert(owned, id)
		end
	end
	return {
		Night = tonumber(last.Night) or 0,
		Angle = tonumber(last.Angle) or 0,
		Share = tonumber(last.Share) or 0.5,
		Gear = owned,
	}
end

-- Body -----------------------------------------------------------------------------------

-- Dressed by the same hands as the players: it answers like one of them
local function wearer(last)
	local own = { Status = "Alive", HasSword = table.find(last.Gear, "Sword") ~= nil }
	own.Equipped = own.HasSword and "Sword" or "Axe"
	for _, id in last.Gear do
		own["Own_" .. id] = true
	end
	return {
		GetAttribute = function(_, name)
			return own[name]
		end,
	}
end

local PALE = Color3.fromRGB(150, 186, 204)

local function body(player, last)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(humanoid:GetAppliedDescription(), Enum.HumanoidRigType.R15)
	end)
	if not ok then
		warn("[Grimwatch] No echo: " .. tostring(rig))
		return nil
	end
	rig.Name = "Echo"
	for _, object in rig:GetDescendants() do
		-- Without cloth and pictures it is one pale colour (SurpriseView), only the face stays
		if object:IsA("LuaSourceContainer") or object:IsA("Clothing") or object:IsA("ShirtGraphic") or object:IsA("SurfaceAppearance") then
			object:Destroy()
		elseif object:IsA("MeshPart") and object.Name == "Handle" then
			object.TextureID = ""
			object.Color = PALE
		elseif object:IsA("SpecialMesh") and object.Parent.Name == "Handle" then
			object.TextureId = ""
			object.Parent.Color = PALE
		end
	end
	local own = rig:FindFirstChildOfClass("Humanoid")
	own.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	own.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	own.BreakJointsOnDeath = false
	rig.PrimaryPart = rig.HumanoidRootPart
	PlayerSystem.dress(wearer(last), rig)
	return rig
end

-- Its name hangs over its head, so that friends know whose it is
local function nameplate(rig, name)
	local gui = Instance.new("BillboardGui")
	gui.Name = "EchoName"
	gui.Size = UDim2.fromScale(6, 0.9)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
	gui.MaxDistance = 60
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = name
	label.TextScaled = true
	label.Font = Enum.Font.Merriweather
	label.TextColor3 = Color3.fromRGB(196, 230, 255)
	label.TextStrokeTransparency = 0.4
	label.Parent = gui
	gui.Adornee = rig.PrimaryPart
	gui.Parent = rig
end

-- Place ----------------------------------------------------------------------------------

local roomParams = OverlapParams.new()
roomParams.FilterType = Enum.RaycastFilterType.Exclude
roomParams.RespectCanCollide = true

local function spotFor(last)
	local from = State.get("SafeRadius") + E.Away[1]
	local to = math.max(math.min(State.get("WorldRadius") - 28, from + E.Away[2]), from + 4)
	local wanted = math.clamp(last.Share * State.get("WorldRadius"), from, to)
	roomParams.FilterDescendantsInstances = { workspace.Terrain, Items.folder, Enemies.folder }
	for try = 1, 60 do
		local loose = try / 60
		local angle = last.Angle + rng:NextNumber(-1, 1) * loose * math.pi
		local radius = math.clamp(wanted + rng:NextNumber(-60, 60) * loose, from, to)
		local spot = Items.groundAt(math.cos(angle) * radius, math.sin(angle) * radius)
		if Houses.clearOf(spot.X, spot.Z) and #workspace:GetPartBoundsInRadius(spot + Vector3.new(0, 5, 0), 4.5, roomParams) == 0 then
			return spot
		end
	end
	return nil
end

local function appear(player, last)
	building = true
	local tag = runTag
	local rig = body(player, last)
	local same = tag == runTag -- or a new run began in the meantime
	if same then
		building = false
	end
	local spot = rig and same and not echo and State.get("Phase") == "Day" and spotFor(last)
	if not spot then
		if rig then
			rig:Destroy()
		end
		return false
	end
	met[player.UserId] = true
	count += 1
	nextAt = State.get("Night") + E.Rest
	local root = rig.PrimaryPart
	root.Anchored = true
	local at = spot + Vector3.new(0, rig:FindFirstChildOfClass("Humanoid").HipHeight + root.Size.Y / 2, 0)
	rig:PivotTo(CFrame.lookAt(at, Vector3.new(0, at.Y, 0)))
	rig:SetAttribute("Pose", "Kneel")
	rig:SetAttribute("Calm", 0)
	nameplate(rig, player.DisplayName)
	rig.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	rig.Parent = folder
	echo = { Model = rig, Root = root, Owner = player, Name = player.DisplayName, Last = last, Calm = 0, Told = {}, Seen = os.clock() }
	State.notify("An echo of " .. player.DisplayName .. " kneels in the forest. Look for the pale light", "info")
	State.fx("echoCall", spot)
	return true
end

-- After the nights have been counted. At most one at a time
function Echo.dawn()
	local night = State.get("Night")
	if echo or building or count >= E.Most or night < nextAt then
		return
	end
	local list = {}
	for _, player in State.alivePlayers() do
		local last = not met[player.UserId] and lastOf(player)
		if last and night >= math.clamp(last.Night, E.Days[1], E.Days[2]) then
			table.insert(list, { player, last })
		end
	end
	if #list > 0 then
		local pick = list[rng:NextInteger(1, #list)]
		task.spawn(appear, pick[1], pick[2])
	end
end

-- The stranger does not come on the same day
function Echo.isHere()
	return echo ~= nil or building
end

-- For admins: as they are now
function Echo.force(player)
	if echo or building or State.get("Phase") ~= "Day" then
		return false
	end
	local owned = {}
	for id in gear do
		if player:GetAttribute("Own_" .. id) then
			table.insert(owned, id)
		end
	end
	local at = State.rootOf(player).Position
	return appear(player, { Night = 3, Angle = math.atan2(at.Z, at.X), Share = 0, Gear = owned })
end

-- Its end --------------------------------------------------------------------------------

-- The best thing it wore that its owner has not got, but nothing far beyond the craft table
local function giveBack(player)
	local best, bestLevel = nil, 0
	for _, id in echo.Last.Gear do
		local level = gear[id].Level
		if level <= State.get("TableLevel") + 1 and level > bestLevel and not Config.orderBars(player, id) and not player:GetAttribute("Own_" .. id) and not (id == "Sword" and player:GetAttribute("HasSword")) then
			best, bestLevel = id, level
		end
	end
	if best then
		PlayerSystem.giveGear(player, best)
		State.notify("It gives back what you lost: " .. gear[best].Name, "good", player)
	else
		for id, amount in E.Gift do
			Items.drop(id, echo.Root.Position, amount)
		end
		State.notify("It leaves something for you on the ground", "good", player)
	end
end

local function rest(helper)
	local owner = echo.Owner
	giveBack(owner.Parent and State.isAlive(owner) and owner or helper)
	State.notify("The echo of " .. echo.Name .. " has found peace", "good")
	State.fx("echoRest", echo.Root.Position)
	local model = echo.Model
	model:SetAttribute("Pose", "Rest")
	echo = nil
	task.delay(3.4, model.Destroy, model)
end

local function wake()
	local old = echo
	echo = nil
	local ground = Items.floorAt(old.Root.Position)
	State.fx("echoWake", ground)
	local model = old.Model
	model:SetAttribute("Pose", nil)
	model:SetAttribute("Calm", nil)
	model.Parent = nil
	old.Root.Anchored = false
	local enemy = Enemies.spawnHunter("Echo", ground, 1 + E.PerFriend * math.max(#State.playing() - 1, 0), nil, model)
	if not enemy then
		model:Destroy()
		return
	end
	enemy.HeldUntil = os.clock() + 1.4
	enemy.Spoils = E.Scraps
end

-- A blow that lands around `centre`
function Echo.struck(centre, reach)
	if echo and (echo.Root.Position - centre).Magnitude < reach + 1.5 then
		State.notify("You struck it! It rises", "danger")
		wake()
	end
end

function Echo.shot(from, way, distance)
	if not echo then
		return
	end
	local offset = echo.Root.Position - from
	local along = offset:Dot(way)
	if along > 0 and along < distance + 2 and (offset - way * along).Magnitude < 2.4 then
		State.notify("You struck it! It rises", "danger")
		wake()
	end
end

-- Every step of day and night. left: seconds until it ends
function Echo.step(phase, left)
	if not echo then
		return
	end
	local now = os.clock()
	local passed = math.min(now - echo.Seen, 1)
	echo.Seen = now
	if phase == "Night" then
		State.notify("The echo of " .. echo.Name .. " wakes and comes to the fire!", "danger")
		wake()
		return
	elseif left <= Config.DuskSeconds and not echo.Warned then
		echo.Warned = true
		State.notify("The echo of " .. echo.Name .. " stirs. At nightfall it wakes", "danger")
	end
	local at = echo.Root.Position
	local light = nil
	for _, player in State.alivePlayers() do
		local root = State.rootOf(player)
		local way = (at - root.Position) * Vector3.new(1, 0, 1)
		if way.Magnitude < E.Near and not echo.Told[player] then
			echo.Told[player] = true
			State.notify(player == echo.Owner and "It has your face. Do not strike. Hold your lantern at it" or "It has the face of " .. echo.Name .. ". Do not strike. Hold your lantern at it", "info", player)
		end
		if player:GetAttribute("LanternOn") and way.Magnitude < E.LightReach and way.Magnitude > 0.1 and root.CFrame.LookVector:Dot(way.Unit) > 0.6 then
			light = player
		end
	end
	local calm = math.clamp(echo.Calm + (light and passed / E.Seconds or -passed * 0.1), 0, 1)
	if calm ~= echo.Calm then
		echo.Calm = calm
		echo.Model:SetAttribute("Calm", calm)
	end
	if calm >= 1 then
		rest(light)
	end
end

return Echo
