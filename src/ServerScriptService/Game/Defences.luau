-- Things that fight for the keep: archer towers, ballistas and burning trenches.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Models = require(script.Parent.Models)
local Enemies = require(script.Parent.Enemies)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Structures = require(script.Parent.Structures)
local King = require(script.Parent.King)

local Defences = {}

local NUMERALS = { "I", "II", "III" }
local setup, step = Structures.kinds.setup, Structures.kinds.step
local riders = {} -- player -> { Piece, Equipped, Gun }

local function costText(cost)
	local list = {}
	for _, id in Config.StockItems do
		if cost[id] then
			table.insert(list, cost[id] .. " " .. Config.Items[id].Name)
		end
	end
	return table.concat(list, ", ")
end
Defences.costText = costText

-- The second prompt on a piece that has levels
local function offerUpgrade(piece, levels, name)
	local following = levels[piece.Level + 1]
	if not following then
		return
	end
	local prompt = Structures.addPrompt(piece, "Upgrade: " .. costText(following.Cost), name .. " " .. NUMERALS[piece.Level], 0.8, function(player)
		if piece.Busy and piece.Busy() then
			State.notify(piece.Busy(), "info", player)
		elseif State.pay(player, following.Cost) then
			Structures.remodel(piece, piece.Id, piece.CFrame, nil, piece.Level + 1)
			State.fx("forge", piece.At + Vector3.new(0, 5, 0))
			State.notify(player.DisplayName .. " upgraded: " .. name .. " " .. NUMERALS[piece.Level], "good")
			player:SetAttribute("Crafts", (player:GetAttribute("Crafts") or 0) + 1)
		end
	end)
	prompt.KeyboardKeyCode = Enum.KeyCode.T
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.UIOffset = Vector2.new(0, 76)
end

local function showShot(piece, at)
	piece.Model:SetAttribute("Aim", at) -- the clients turn it
	piece.Model:SetAttribute("Shots", (piece.Model:GetAttribute("Shots") or 0) + 1)
end

-- Archer tower ----------------------------------------------------------------------

function setup.ArcherTower(piece)
	piece.Level = piece.Level or 1
	piece.Next = 0
	offerUpgrade(piece, Config.ArcherTower, "Archer Tower")
end

function step.ArcherTower(piece, now)
	if now < piece.Next then
		return
	end
	local stats = Config.ArcherTower[piece.Level]
	local sight = stats.Range * (State.get("Built_RingLamps") > 0 and Config.LampSight or 1)
	local target = Enemies.threat(piece.At, sight)
	if not target then
		piece.Next = now + 0.4
		return
	end
	piece.Next = now + stats.Every
	showShot(piece, target.PrimaryPart.Position)
	for i = 1, stats.Eyes do
		task.delay(0.25 + (i - 1) * 0.3, function()
			local body = target.Parent and target.PrimaryPart
			if not body or not piece.Model.Parent then
				return
			end
			local from = piece.CFrame * Vector3.new(0, 12 + piece.Level * 1.5, 0)
			State.fx("bowshot", from)
			State.fx("bolt", from, body.Position)
			task.wait((body.Position - from).Magnitude / 260)
			Enemies.damage(target, stats.Damage)
		end)
	end
end

-- Ballista --------------------------------------------------------------------------

local function muzzle(piece, aim)
	local middle = piece.CFrame * Vector3.new(0, 3.6, 0)
	local way = aim - middle
	way = way.Magnitude > 1 and way.Unit or piece.CFrame.LookVector
	return middle + way * 3.5, way
end

-- A heavy bolt goes through several enemies
local function loose(piece, aim, damage, player)
	local from, way = muzzle(piece, aim)
	local stats = Config.Ballista[piece.Level]
	local gun = Config.Guns.Ballista
	showShot(piece, aim)
	State.fx("ballista", from)
	local reach = math.min((aim - from).Magnitude + 30, gun.Range)
	State.fx("lance", from, from + way * reach)
	for _, item in Enemies.onLine(from, way, reach, stats.Pierce) do
		task.delay(item.Along / 200, Enemies.damage, item.Model, damage, player, gun.Push)
	end
	Structures.shot(from, way, reach)
	if player then
		King.shot(from, way, reach, damage, player)
	end
end

-- Lets go of the ballista. The body stands where it stood
local function dismount(player)
	local ride = riders[player]
	riders[player] = nil
	if not ride then
		return
	end
	local piece = ride.Piece
	piece.Rider = nil
	if piece.Prompt and piece.Prompt.Parent then
		piece.Prompt.ActionText = "Man it"
	end
	if not player.Parent then
		return
	end
	player:SetAttribute("Mount", false)
	player:SetAttribute("Gun", ride.Gun)
	player:SetAttribute("Equipped", ride.Equipped)
	player:SetAttribute("ReloadEnds", 0)
	local root = State.rootOf(player)
	if root and player:GetAttribute("Status") == "Alive" then
		root.Anchored = false
		State.updateSpeed(player)
		PlayerSystem.updateHeld(player)
	end
end

-- Behind the ballista, looking along `way`. Without it: away from the fire
local function seat(piece, player, way)
	local root = State.rootOf(player)
	way = (way or piece.At) * Vector3.new(1, 0, 1)
	way = way.Magnitude > 0.1 and way.Unit or piece.CFrame.LookVector
	local spot = piece.At - way * 4.6
	local at = Vector3.new(spot.X, Items.groundAt(spot.X, spot.Z).Y + 3, spot.Z)
	player.Character:PivotTo(CFrame.lookAt(at, at + way))
	root.Anchored = true
end

local function mount(piece, player)
	if (player:GetAttribute("Carrying") or 0) > 0 then
		State.notify("Bring the child home first", "info", player)
		return
	end
	riders[player] = { Piece = piece, Equipped = player:GetAttribute("Equipped"), Gun = player:GetAttribute("Gun") }
	piece.Rider = player
	piece.Prompt.ActionText = "Crank it (loads faster)"
	player:SetAttribute("LanternOn", false)
	player:SetAttribute("Sprinting", false)
	player:SetAttribute("Mount", true)
	player:SetAttribute("Gun", "Ballista")
	player:SetAttribute("Equipped", "Gun")
	seat(piece, player)
	PlayerSystem.updateHeld(player)
	State.fx("creak", piece.At)
	State.notify("Aim and shoot. Jump to step away", "info", player)
end

function setup.Ballista(piece)
	piece.Level = piece.Level or 1
	piece.Next = 0
	piece.Loaded = 0
	piece.Busy = function()
		return piece.Rider and "Someone stands at it" or nil
	end
	piece.Prompt = Structures.addPrompt(piece, "Man it", "Ballista", 0.25, function(player)
		if piece.Rider == player then
			dismount(player)
		elseif piece.Rider then
			-- A friend cranks: less time until the next bolt
			local now = os.clock()
			if piece.Loaded > now and now >= (piece.Cranked or 0) then
				piece.Cranked = now + 0.3
				piece.Loaded -= Config.BallistaCrank
				piece.Rider:SetAttribute("ReloadEnds", piece.Rider:GetAttribute("ReloadEnds") - Config.BallistaCrank)
				State.fx("click", piece.CFrame * Vector3.new(0, 3, 3))
			end
		elseif not riders[player] then
			mount(piece, player)
		end
	end)
	piece.Prompt.Name = "BallistaPrompt"
	offerUpgrade(piece, Config.Ballista, "Ballista")
end

function step.Ballista(piece, now)
	if piece.Rider or now < piece.Next then
		return
	end
	local target = Enemies.threat(piece.At, Config.BallistaSight)
	if not target then
		piece.Next = now + 0.4
		return
	end
	local stats = Config.Ballista[piece.Level]
	piece.Next = now + stats.Every
	loose(piece, target.PrimaryPart.Position, stats.Auto)
end

-- The one who stands at it shoots (Guns.shoot has checked the aim)
function Defences.fire(player, aim)
	local ride = riders[player]
	local piece = ride and ride.Piece
	local now = os.clock()
	if not piece or not piece.Model.Parent or now < piece.Loaded - 0.08 then
		return
	end
	local stats = Config.Ballista[piece.Level]
	piece.Loaded = now + stats.Reload
	player:SetAttribute("ReloadFor", stats.Reload)
	player:SetAttribute("ReloadEnds", workspace:GetServerTimeNow() + stats.Reload)
	seat(piece, player, aim - piece.At)
	loose(piece, aim, stats.Damage, player)
end

-- Ember trench ----------------------------------------------------------------------

local function ignite(piece)
	if piece.Burning then
		return
	end
	piece.Burning = os.clock() + Config.EmberTrench.Seconds
	piece.NextBurn = 0
	piece.Flames = {}
	Structures.setIdle(piece.Prompt, true)
	for i = -1, 1 do
		local flame = Models.flame(piece.Model, "Fire", piece.CFrame * CFrame.new(i * 2.6, 0.6, 0), 14, i == 0 and 1.8 or 0)
		flame.Fire.Size = 6
		table.insert(piece.Flames, flame)
	end
	State.fx("feed", piece.At + Vector3.new(0, 1, 0))
	-- The fire runs on to the next trench
	task.delay(0.35, function()
		for _, other in Structures.pieces do
			if other.Id == "EmberTrench" and other.Model.Parent and State.flatDistance(other.At, piece.At) < Config.EmberTrench.Chain then
				ignite(other)
			end
		end
	end)
end

function setup.EmberTrench(piece)
	piece.Busy = function()
		return piece.Burning and "It is burning" or nil
	end
	piece.Prompt = Structures.addPrompt(piece, "Light it (1 coal)", "Ember Trench", 0.3, function(player)
		if piece.Burning then
			return
		end
		if Items.take(player, "Coal", 1) == 0 and not State.pay(player, { Coal = 1 }) then
			return
		end
		ignite(piece)
	end)
end

function step.EmberTrench(piece, now)
	if not piece.Burning then
		return
	elseif now >= piece.Burning then
		piece.Burning = nil
		for _, flame in piece.Flames do
			flame:Destroy()
		end
		Structures.setIdle(piece.Prompt, false)
		return
	end
	Enemies.scareNear(piece.At, Config.EmberTrench.Scare, 1.5)
	if now >= piece.NextBurn then
		piece.NextBurn = now + Config.EmberTrench.Every
		Enemies.prick(piece.At, Config.EmberTrench)
	end
end

-- Run -------------------------------------------------------------------------------

function Defences.step()
	for player, ride in riders do
		local root = State.rootOf(player)
		if not State.isAlive(player) or not ride.Piece.Model.Parent then
			dismount(player)
		elseif State.flatDistance(root.Position, ride.Piece.At) > 9 then
			seat(ride.Piece, player) -- the light has moved it
		end
	end
end

function Defences.forget(player)
	dismount(player)
end

function Defences.reset()
	for player in riders do
		dismount(player)
	end
end

return Defences
