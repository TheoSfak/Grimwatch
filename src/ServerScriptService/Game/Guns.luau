-- Crossbow and powder guns. The client says where it aims, everything else is decided here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Beacon = require(script.Parent.Beacon)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Enemies = require(script.Parent.Enemies)
local King = require(script.Parent.King)
local Structures = require(script.Parent.Structures)
local Defences = require(script.Parent.Defences)
local Wilds = require(script.Parent.Wilds)
local Echo = require(script.Parent.Echo)

local Guns = {}

local loadedAt = {} -- player -> { gun id -> time }
local rng = Random.new()

local solid = RaycastParams.new()
solid.FilterType = Enum.RaycastFilterType.Exclude
solid.RespectCanCollide = true

-- The enemy closest to the line, before anything solid. It forgives a small miss
local function firstOnLine(from, way, range)
	local ignore = { Items.folder, Enemies.folder }
	for _, player in game:GetService("Players"):GetPlayers() do
		table.insert(ignore, player.Character)
	end
	solid.FilterDescendantsInstances = ignore
	local wall = workspace:Raycast(from, way * range, solid)
	local reach = wall and wall.Distance or range
	local best, bestAlong = nil, reach + 1.5
	for _, model in Enemies.folder:GetChildren() do
		local body = model:GetAttribute("Kind") == "Enemy" and model.PrimaryPart
		if body then
			local offset = body.Position - from
			local along = offset:Dot(way)
			local width = math.max(body.Size.X, body.Size.Y, 2.4) * 0.5 + 1.1
			if along > 0 and along < bestAlong and (offset - way * along).Magnitude < width then
				best, bestAlong = model, along
			end
		end
	end
	return best, best and bestAlong or reach
end

function Guns.shoot(player, aim)
	local id = player:GetAttribute("Gun")
	local gun = Config.Guns[id]
	local root = State.rootOf(player)
	if not gun or player:GetAttribute("Equipped") ~= "Gun" or (player:GetAttribute("Carrying") or 0) > 0 then
		return
	end
	if typeof(aim) ~= "Vector3" or aim ~= aim or (aim - root.Position).Magnitude > 2000 then
		return
	end
	if gun.Mounted then
		Defences.fire(player, aim)
		return
	end
	local times = loadedAt[player] or {}
	loadedAt[player] = times
	local now = os.clock()
	if now < (times[id] or 0) - 0.08 then
		return
	end
	local ammo = "Kit_" .. gun.Ammo
	local burning = gun.Ammo == "Bolt" and (player:GetAttribute("Kit_FireBolt") or 0) > 0 -- these fly first
	if burning then
		ammo = "Kit_FireBolt"
	end
	local left = player:GetAttribute(ammo) or 0
	if left <= 0 then
		times[id] = now + 0.6
		State.notify("No " .. Config.AmmoNames[gun.Ammo] .. ". Make some at the Craft Table", "info", player)
		State.fx("click", root.Position)
		return
	end

	local from = root.Position + Vector3.new(0, 1.3, 0)
	local way = aim - from
	if way.Magnitude < 1 then
		way = root.CFrame.LookVector
	end
	way = way.Unit

	local string = id == "Crossbow" and player:GetAttribute("Own_SilkString") and Config.SilkString
	local function reload(share)
		share *= string and string.Reload or 1
		times[id] = now + gun.Reload * share
		player:SetAttribute("ReloadFor", gun.Reload * share)
		player:SetAttribute("ReloadEnds", workspace:GetServerTimeNow() + gun.Reload * share)
	end

	-- Wet powder does not always burn
	if gun.Powder and State.get("Raining") and not Beacon.isSafe(root.Position) and not PlayerSystem.underRoof(root.Position) then
		if rng:NextNumber() < Config.Rain.Misfire then
			reload(0.5)
			State.fx("click", root.Position)
			State.notify("The powder is wet! Shoot from under a roof", "danger", player)
			return
		end
	end

	player:SetAttribute(ammo, left - 1)
	reload(1)
	player:SetAttribute("Shots", (player:GetAttribute("Shots") or 0) + 1) -- the others see it
	local muzzle = from + way * 2.6
	State.fx(gun.Powder and "gunshot" or "bowshot", muzzle, way)

	local hits = {}
	for _ = 1, gun.Pellets or 1 do
		local spread = math.rad(gun.Spread or 0)
		local line = CFrame.lookAt(Vector3.zero, way)
			* CFrame.Angles(rng:NextNumber(-spread, spread), rng:NextNumber(-spread, spread), 0)
		local model, distance = firstOnLine(from, line.LookVector, gun.Range)
		State.fx(gun.Powder and "tracer" or burning and "fireBolt" or "bolt", muzzle, from + line.LookVector * distance)
		Structures.shot(from, line.LookVector, distance)
		Echo.shot(from, line.LookVector, distance)
		if model then
			hits[model] = (hits[model] or 0) + gun.Damage * (string and string.Damage or 1)
		end
	end
	for model, damage in hits do
		if burning then
			Enemies.burn(model, player)
		end
		Enemies.damage(model, damage, player, gun.Push)
	end
	if gun.Stagger then
		King.shot(from, way, gun.Range, nil, player)
	end
	Wilds.noise(root.Position, gun.Noise)
end

function Guns.forget(player)
	loadedAt[player] = nil
end

return Guns
