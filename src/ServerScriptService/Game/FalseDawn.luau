-- The false dawn: the bell rings, the sky turns gold and birds rise, but it is still night. After a few
-- seconds the sun goes out, and the Hollow King stands between the fire and whoever ran out.
-- The clock on the screen never lies. Numbers: Config.FalseDawn. Sky: Effects, birds and sun: SurpriseView.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Beacon = require(script.Parent.Beacon)
local King = require(script.Parent.King)
local PlayerSystem = require(script.Parent.PlayerSystem)

local FalseDawn = {}

local F = Config.FalseDawn
local rng = Random.new()

local nextAt = 0 -- the night from which on it can come
local due, now = false, "" -- now: "", "Glow" or "Dark"
local rewarded = {} -- by UserId, so that coming back does not pay twice

local function show(what)
	now = what
	State.set("FalseDawn", what)
end

function FalseDawn.reset()
	due = false
	nextAt = rng:NextInteger(F.First[1], F.First[2])
	table.clear(rewarded)
	show("")
end

-- At nightfall. number: this night. quiet: nothing else happens in it
function FalseDawn.plan(number, quiet)
	due = quiet and number >= nextAt and not King.rests()
	if due then
		table.clear(rewarded)
	end
end

function FalseDawn.force()
	nextAt = 0
end

-- Beyond arm's reach, on the way back to the fire if there is room, otherwise behind them
local function placeForHim()
	local edge, last = State.get("SafeRadius"), State.get("WorldRadius") - 6
	local far, farthest = nil, 0
	for _, player in State.alivePlayers() do
		local spot = State.rootOf(player).Position
		local distance = State.flatDistance(spot, Vector3.zero)
		if distance > farthest and not Beacon.isSafe(spot) and not State.isHidden(spot) then
			far, farthest = Vector3.new(spot.X, 0, spot.Z), distance
		end
	end
	if not far then
		local angle = rng:NextNumber(0, math.pi * 2)
		return Items.groundAt(math.cos(angle) * (edge + 8), math.sin(angle) * (edge + 8))
	end
	local out = far.Unit
	local spot = out * (farthest - F.Near)
	if farthest - F.Near < edge + 5 then
		spot = out * (farthest + F.Near)
		if farthest + F.Near > last then
			spot = (far + Vector3.new(-out.Z, 0, out.X) * F.Near).Unit * math.min(farthest, last)
		end
	end
	return Items.groundAt(spot.X, spot.Z)
end

-- Every step of the night. left: seconds until the true dawn
function FalseDawn.step(left)
	if due and left <= F.Starts then
		due = false
		nextAt = State.get("Night") + 1 + rng:NextInteger(F.Again[1], F.Again[2])
		King.leave() -- as he does at every dawn
		State.fx("falseDawn", Vector3.zero)
		show("Glow")
	elseif now == "Glow" and left <= F.Starts - F.Glow then
		show("Dark")
		State.fx("sunDies", Vector3.zero)
		State.notify("The dawn lied! He is here", "danger")
		King.appear(placeForHim(), F.Damage, F.Grace)
	end
end

function FalseDawn.ends()
	due = false
	if now ~= "" then
		show("")
	end
end

-- Whoever stops him while the sun is out keeps a splinter of it. Hiding earns nothing
King.onStagger = function(player)
	if now ~= "Dark" or not player or rewarded[player.UserId] then
		return
	end
	rewarded[player.UserId] = true
	if player:GetAttribute("Own_Dawnglass") then
		local root = State.rootOf(player)
		if root then
			Items.drop("Sigil", root.Position, F.Sigils)
		end
		return
	end
	PlayerSystem.giveGear(player, "Dawnglass")
	State.fx("levelBar", State.rootOf(player) and State.rootOf(player).Position)
	State.notify("A splinter of the false sun! Your lantern stops him from further away", "good", player)
end

return FalseDawn
