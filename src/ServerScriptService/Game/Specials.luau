-- The special nights: the Blood Moon on night 50, the King's Night on 100, the Long Night on 150,
-- then the three again. Numbers and words: Config.Special. What they look like: SpecialView.client.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Enemies = require(script.Parent.Enemies)
local King = require(script.Parent.King)
local Wilds = require(script.Parent.Wilds)
local Models = require(script.Parent.Models)

local Specials = {}

local EVERY = Config.Special.Every
local rng = Random.new()

local kind, info = nil, nil -- the special night that runs now
local nextWave = 1
local alpha = nil -- the model of the Red Alpha
local won = nil -- how much of the night was left when its leader fell

local trophies = Instance.new("Folder")
trophies.Name = "Trophies"
trophies.Parent = workspace

local forced = nil -- { Kind, Night, Info }: called at the altar (Crown.luau)

-- Which one night `number` is, or nil
function Specials.of(number)
	if forced and forced.Night == number then
		return forced.Kind
	end
	if number <= 0 or number % EVERY ~= 0 then
		return nil
	end
	local order = Config.Special.Order
	return order[(number // EVERY - 1) % #order + 1]
end

-- Beds, children and the bell make several nights pass at once, but never past a special one.
-- number: the night that falls now
function Specials.cap(number, passing)
	if Specials.of(number) then
		return 1
	end
	if forced and forced.Night > number then
		passing = math.min(passing, forced.Night - number)
	end
	return math.clamp(EVERY - 1 - (number - 1) % EVERY, 1, passing)
end

-- That night becomes a special one. changes: numbers that take the place of those in Config.Special
function Specials.force(which, number, changes)
	local all = table.clone(Config.Special.Kinds[which])
	for name, value in changes do
		all[name] = value
	end
	forced = { Kind = which, Night = number, Info = all }
end

function Specials.onForcedEnd(_outlived) end -- somebody stood above the ground at dawn

-- How long night `number` is, when it is a special one
function Specials.seconds(number)
	return forced and forced.Night == number and forced.Info.Seconds or Config.Special.Kinds[Specials.of(number)].Seconds
end

-- Tells the players which night comes next
function Specials.announce()
	State.set("Special", Specials.of(State.get("Night") + 1) or "")
end

-- Places -----------------------------------------------------------------------------

-- Far out on two or four sides, like a raid
local function outside(count, friends)
	local places = {}
	local sides = friends >= 2 and 4 or 2
	local turn = rng:NextNumber(0, math.pi * 2)
	local radius = math.min(math.max(105, State.get("SafeRadius") + 12), State.get("WorldRadius") - 14)
	for i = 1, count do
		local row = math.ceil(i / sides) - 1
		local angle = turn + (i % sides) * math.pi * 2 / sides + (row % 2 == 0 and 1 or -1) * math.ceil(row / 2) * 8 / radius
		table.insert(places, Items.groundAt(math.cos(angle) * radius, math.sin(angle) * radius))
	end
	return places
end

local function isFree(spot)
	for _, player in State.alivePlayers() do
		if State.flatDistance(State.rootOf(player).Position, spot) < 13 then
			return false
		end
	end
	for _, piece in workspace.Built:GetChildren() do
		if State.flatDistance(piece:GetPivot().Position, spot) < (piece:GetAttribute("Piece") == "Home" and 15 or 5) then
			return false
		end
	end
	return true
end

-- Out of the ground, just beyond the warmth of the fire
local function graves(count)
	local places = {}
	for _ = 1, count do
		local spot
		for _ = 1, 14 do
			local angle, radius = rng:NextNumber(0, math.pi * 2), rng:NextNumber(info.Graves[1], info.Graves[2])
			local found = Items.groundAt(math.cos(angle) * radius, math.sin(angle) * radius)
			if isFree(found) then
				spot = found
				break
			end
		end
		table.insert(places, spot or outside(1, 0)[1])
	end
	return places
end

-- Waves ------------------------------------------------------------------------------

local function sendWave(wave)
	local friends = math.max(#State.playing() - 1, 0)
	local list = {}
	for _, id in Config.Special.Sequence do
		local amount = wave[id]
		for _ = 1, amount and math.floor(amount[1] + amount[2] * friends) or 0 do
			table.insert(list, id)
		end
	end
	local places = info.Graves and graves(#list) or outside(#list, friends)
	for i, id in list do
		local leader = id == "RedAlpha"
		local enemy = Enemies.spawnHunter(id, places[i], leader and (1 + info.PerFriend * friends) * (info.Alpha or 1) or info.Tough, leader)
		if enemy and leader then
			alpha = enemy.Model
			enemy.Damage *= info.AlphaHarm or 1
			Enemies.hurry(info.Hurry)
			State.fx("redHowl", places[i])
			State.notify("The Red Alpha howls. The pack runs faster while it lives", "danger")
		elseif enemy and info.Graves then
			enemy.Cause = "Dead"
			enemy.Warms = info.Warmth
			enemy.Damage *= info.Harm
			enemy.HeldUntil = os.clock() + 1.1 -- it has to climb out first
			State.fx("graveRise", places[i])
		end
	end
end

-- Trophies ---------------------------------------------------------------------------

local function stone(size, cframe)
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.Material = Enum.Material.Slate
	part.Color = Color3.fromRGB(96, 92, 96)
	return part
end

local show = {}

-- The wolf in red stone, beside the fire
function show.Blood(folder)
	local foot = CFrame.lookAt(Items.groundAt(-14, 1), Items.groundAt(-14, 1) + Vector3.new(-3, 0, 1))
	stone(Vector3.new(3, 1.6, 4.6), foot * CFrame.new(0, 0.8, 0)).Parent = folder
	for _, piece in Models.pieces("Wolf", 0.95) do
		piece.Part.CFrame = foot * CFrame.new(0, 1.6, 0) * piece.Offset
		piece.Part.Anchored = true
		local skin = piece.Part:FindFirstChildOfClass("SurfaceAppearance")
		if skin then
			skin.Color = Color3.fromRGB(255, 70, 52)
		end
		piece.Part.Parent = folder
	end
end

-- His broken crown over the fire
function show.King(folder)
	local middle = CFrame.new(0, 30, 0)
	for i = 0, 5 do
		local angle = i * math.pi / 3
		local shard = Instance.new("Part")
		shard.Size = Vector3.new(0.8, 2.6 + (i % 3) * 1.2, 0.5)
		shard.CFrame = middle * CFrame.new(math.cos(angle) * 3, (i % 2) * 0.4, math.sin(angle) * 3) * CFrame.Angles(0, -angle, 0.18)
		shard.Color = Color3.fromRGB(120, 235, 245)
		shard.Material = Enum.Material.Neon
		shard.Anchored = true
		shard.CastShadow = false
		shard.Parent = folder
	end
end

-- Blue flames that no wind puts out
function show.Long(folder)
	for _, spot in { { -14, -9 }, { 1, -17 } } do
		local foot = CFrame.new(Items.groundAt(spot[1], spot[2]))
		local basket = Models.place(folder, "FireBasket", foot, 0.9)
		local flame = Models.flame(folder, "FrostFlame", foot * CFrame.new(0, basket.Size.Y + 0.2, 0), 16, 1.1)
		flame.Color = Color3.fromRGB(130, 200, 255)
		flame.Fire.Color = Color3.fromRGB(110, 190, 255)
		flame.Fire.SecondaryColor = Color3.fromRGB(40, 80, 220)
		flame.PointLight.Color = Color3.fromRGB(130, 190, 255)
	end
end

local function reward(which)
	State.mods[Config.Special.Kinds[which].Mod[1]] = Config.Special.Kinds[which].Mod[2]
	if trophies:FindFirstChild(which) then
		return
	end
	local folder = Instance.new("Model")
	folder.Name = which
	show[which](folder)
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
		end
	end
	folder.Parent = trophies
end

-- The night --------------------------------------------------------------------------

function Specials.begins(which)
	kind, info = which, forced and forced.Night == State.get("Night") + 1 and forced.Info or Config.Special.Kinds[which]
	nextWave, alpha, won = 1, nil, nil
	State.set("Special", which)
	State.fx(info.Sound, Vector3.zero)
	if kind == "King" then
		King.duel(info, sendWave)
	end
	Wilds.dry(info.Seconds + 40) -- rain would hide the sky
end

-- Every step. left: seconds until dawn. Returns true when the night is over early
function Specials.step(left)
	local passed = info.Seconds - left
	if won then
		return won - left >= Config.Special.Calm
	end
	local wave = info.Waves[nextWave]
	if wave and passed >= wave.At then
		nextWave += 1
		sendWave(wave)
	end
	if kind == "Blood" and alpha and not Enemies.stands(alpha) then
		won = left
		Enemies.rout()
		State.fx("alphaFalls", Vector3.new(0, 4, 0))
		State.notify("The Red Alpha falls and the pack runs! You hit beasts harder from now on", "good")
		reward(kind)
	elseif kind == "King" and King.isBeaten() then
		won = left
		Enemies.rout()
		State.notify("The Hollow King is beaten! He stays away for " .. info.Rest .. " nights", "good")
		reward(kind)
	end
	return false
end

-- At dawn, or when nobody stands any more
function Specials.ends(survived)
	local outlived = false -- it does not count for those who sat it out in the catacombs
	for _, player in survived and State.alivePlayers() or {} do
		outlived = outlived or not State.isBelow(State.rootOf(player).Position)
	end
	if outlived and kind == "Long" then
		State.notify("You outlived the Long Night. The cold bites less from now on", "good")
		reward(kind)
	end
	local called = forced and info == forced.Info
	kind, info, alpha, won = nil, nil, nil, nil
	State.set("Special", "")
	if called then
		forced = nil
		if survived then
			Specials.onForcedEnd(outlived)
		end
	end
end

function Specials.reset()
	forced = nil
	kind, info, alpha, won = nil, nil, nil, nil
	trophies:ClearAllChildren()
	State.set("Special", "")
end

return Specials
