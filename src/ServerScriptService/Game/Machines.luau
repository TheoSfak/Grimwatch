-- What people build from copper, iron and gold bars: horn, storm rod, weather rooster, feast table,
-- music box and the iron knight. The springboard works on the client (Contraptions.client.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Enemies = require(script.Parent.Enemies)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Structures = require(script.Parent.Structures)

local Machines = {}

local kinds = Structures.kinds
local setup, step, dawn = kinds.setup, kinds.step, kinds.dawn

-- A prompt that needs a rest after it was used
local function rest(piece, seconds)
	Structures.setIdle(piece.Prompt, true)
	piece.RestUntil = os.clock() + seconds
end
local function wake(piece, now)
	if piece.RestUntil and now >= piece.RestUntil then
		piece.RestUntil = nil
		Structures.setIdle(piece.Prompt, false)
	end
end

local function friendsNear(at, reach)
	local list = {}
	for _, player in State.alivePlayers() do
		if State.flatDistance(State.rootOf(player).Position, at) <= reach then
			table.insert(list, player)
		end
	end
	return list
end

-- War horn ----------------------------------------------------------------------------

function setup.WarHorn(piece)
	piece.Prompt = Structures.addPrompt(piece, "Blow", "War Horn", 0.3, function(player)
		local horn = Config.WarHorn
		rest(piece, horn.Rest)
		for _, friend in friendsNear(piece.At, horn.Reach) do
			Structures.swift(friend, horn.Seconds)
			friend:SetAttribute("Stamina", 100)
		end
		Enemies.scareNear(piece.At, horn.Reach, horn.Scare)
		State.fx("warHorn", piece.At + Vector3.new(0, 4, 0))
		State.notify(player.DisplayName .. " blows the war horn. Run!", "good")
	end)
end
step.WarHorn = wake

-- Storm rod ---------------------------------------------------------------------------

function step.StormRod(piece, now)
	if now < (piece.Next or 0) then
		return
	end
	local rod = Config.StormRod
	local targets = Enemies.threats(piece.At, rod.Reach, rod.Most)
	if #targets == 0 then
		piece.Next = now + 0.4
		return
	end
	piece.Next = now + rod.Every * (State.get("Raining") and 0.5 or 1)
	local from = piece.CFrame * Vector3.new(0, 11, 0)
	for _, target in targets do
		local at = target.PrimaryPart.Position
		State.fx("zap", from, at)
		Enemies.stun(target, rod.Hold)
		Enemies.damage(target, rod.Damage)
		from = at -- it jumps from one to the next
	end
end

-- Stone watcher -----------------------------------------------------------------------

function step.Watcher(piece)
	Enemies.scareNear(piece.At, Config.Watcher.Reach, 2)
end

-- Feast table -------------------------------------------------------------------------

function setup.FeastTable(piece)
	piece.Prompt = Structures.addPrompt(piece, "Raise a toast", "Feast Table", 0.6, function(player)
		local feast = Config.FeastTable
		State.set("Toasted", true)
		Structures.setIdle(piece.Prompt, true)
		for _, friend in friendsNear(piece.At, feast.Reach) do
			friend:SetAttribute("Hunger", math.min(friend:GetAttribute("Hunger") + feast.Hunger, Config.Player.MaxHunger))
			friend:SetAttribute("Cold", 0)
			friend:SetAttribute("Feasted", true)
			PlayerSystem.gesture(friend, "Eat", "Stew")
			State.fx("eat", State.rootOf(friend).Position)
		end
		State.fx("toast", piece.At + Vector3.new(0, 4, 0))
		State.notify(player.DisplayName .. " raises a toast. Everyone at the table is harder to hurt until dawn", "good")
	end)
	if State.get("Toasted") then
		Structures.setIdle(piece.Prompt, true)
	end
end

function dawn.FeastTable(piece)
	Structures.setIdle(piece.Prompt, false)
end

-- Music box ---------------------------------------------------------------------------

function setup.MusicBox(piece)
	piece.Prompt = Structures.addPrompt(piece, "Wind it up", "Golden Music Box", 0.8, function()
		local box = Config.MusicBox
		rest(piece, box.Rest)
		piece.PlaysUntil = os.clock() + box.Seconds
		piece.Model:SetAttribute("PlaysUntil", workspace:GetServerTimeNow() + box.Seconds)
		State.fx("click", piece.At + Vector3.new(0, 3, 0))
	end)
end

function step.MusicBox(piece, now)
	wake(piece, now)
	if now >= (piece.PlaysUntil or 0) then
		return
	end
	local box = Config.MusicBox
	Enemies.dance(piece.At, box.Reach)
	for _, friend in friendsNear(piece.At, box.Reach) do
		if friend:GetAttribute("Health") < Config.Player.MaxHealth then
			PlayerSystem.heal(friend, box.Heal * 0.2)
		end
	end
end

-- Iron knight -------------------------------------------------------------------------

function step.IronKnight(piece, now)
	if now < (piece.Next or 0) then
		return
	end
	local knight = Config.IronKnight
	local seen = Enemies.threats(piece.At, knight.Sight, knight.Most)
	if #seen == 0 then
		piece.Next = now + 0.4
		return
	end
	piece.Model:SetAttribute("Aim", seen[1].PrimaryPart.Position)
	if State.flatDistance(seen[1].PrimaryPart.Position, piece.At) > knight.Reach then
		piece.Next = now + 0.2
		return
	end
	piece.Next = now + knight.Every
	piece.Model:SetAttribute("Shots", (piece.Model:GetAttribute("Shots") or 0) + 1)
	State.fx("orcSwing", piece.At + Vector3.new(0, 5, 0))
	task.delay(0.45, function() -- when the hammer comes down
		if not piece.Model.Parent then
			return
		end
		State.fx("slam", seen[1].Parent and seen[1].PrimaryPart.Position or piece.At)
		for _, target in Enemies.threats(piece.At, knight.Reach + 2, knight.Most) do
			Enemies.damage(target, knight.Damage)
		end
	end)
end

return Machines
