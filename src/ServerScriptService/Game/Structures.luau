-- Everything players have placed in the world, and what each piece does.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Building = require(ReplicatedStorage:WaitForChild("Building"))
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Models = require(script.Parent.Models)
local Beacon = require(script.Parent.Beacon)
local Enemies = require(script.Parent.Enemies)
local King = require(script.Parent.King)
local PlayerSystem = require(script.Parent.PlayerSystem)
local Wilds = require(script.Parent.Wilds)
local Resources = require(script.Parent.Resources)

local Structures = {}

local folder = Instance.new("Folder")
folder.Name = "Built"
folder.Parent = workspace

local pieces = {} -- { Id, Model, CFrame, At, ... }
local swiftUntil = {}
local nextTravel = {}

local recipes = {}
for _, recipe in Config.Recipes do
	recipes[recipe.Id] = recipe
end

-- Helpers ---------------------------------------------------------------------------

local function addPrompt(piece, action, object, hold, callback)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = hold
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 10
	prompt.Triggered:Connect(function(player)
		if State.isAlive(player) and State.isRunning() then
			callback(player, prompt)
		end
	end)
	-- In the middle of the piece, where the player can see it
	local holder = Instance.new("Attachment")
	holder.Parent = piece.Model:FindFirstChildWhichIsA("BasePart")
	holder.WorldCFrame = piece.CFrame * CFrame.new(0, 3, 0)
	prompt.Parent = holder
	CollectionService:AddTag(prompt, "BuiltPrompt")
	return prompt
end

-- The clients also switch prompts on and off, so they must know when this one has to stay off
local function setIdle(prompt, idle)
	prompt.Enabled = not idle
	prompt:SetAttribute("Idle", idle)
end

-- Gives items, unless enough of them already lie there
local function yield(piece, item, amount)
	local lying = 0
	for _, other in Items.folder:GetChildren() do
		if other:GetAttribute("ItemId") == item and State.flatDistance(other.Position, piece.At) < 8 then
			lying += 1
		end
	end
	if lying < amount * 2 then
		local _, depth = Building.size(piece.Id)
		Items.drop(item, piece.CFrame * Vector3.new(0, 2, -depth / 2 - 1.5), amount)
	end
end

Structures.addPrompt = addPrompt
Structures.setIdle = setIdle
Structures.pieces = pieces

-- What each piece does: setup when placed, step five times a second, dawn once a night ------
-- Defences.luau and Home.luau add theirs to the same tables

local setup, step, dawn = {}, {}, {}
Structures.kinds = { setup = setup, step = step, dawn = dawn }

function setup.TorchStake(piece)
	Models.flame(piece.Model, "Head", piece.CFrame * CFrame.new(0, 5.3, 0), Config.TorchStake.Radius + 8, 2)
	Beacon.addLight(piece.Model, piece.At, Config.TorchStake.Radius)
	piece.Expires = os.clock() + Config.TorchStake.Seconds
end

function step.TorchStake(piece, now)
	if now > piece.Expires then
		piece.Model:Destroy()
	end
end

function setup.Brazier(piece)
	Models.flame(piece.Model, "Head", piece.CFrame * CFrame.new(0, 4.4, 0), Config.BrazierRadius + 10, 2.4)
	Beacon.addLight(piece.Model, piece.At, Config.BrazierRadius)
end

function setup.Gate(piece)
	-- Closed: seen from the gate, because the light can move it
	local leaves = {
		{ Part = piece.Model.Left, Closed = piece.CFrame:ToObjectSpace(piece.Model.Left.CFrame), Side = -1 },
		{ Part = piece.Model.Right, Closed = piece.CFrame:ToObjectSpace(piece.Model.Right.CFrame), Side = 1 },
	}
	local open = false
	addPrompt(piece, "Open", "Gate", 0, function(_, prompt)
		open = not open
		prompt.ActionText = open and "Close" or "Open"
		State.fx("place", piece.At)
		for _, leaf in leaves do
			local hinge = piece.CFrame * CFrame.new(3.9 * leaf.Side, 0, 0)
			local swung = hinge * CFrame.Angles(0, math.rad(open and 95 * leaf.Side or 0), 0)
			leaf.Part.CanCollide = not open
			TweenService:Create(leaf.Part, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
				CFrame = swung * hinge:ToObjectSpace(piece.CFrame * leaf.Closed),
			}):Play()
		end
	end)
end
setup.IronGate = setup.Gate

function step.Trap(piece)
	if Enemies.spring(piece.At, Config.Trap) then
		piece.Model:Destroy()
	end
end

function setup.Spikes(piece)
	piece.Uses = Config.Spikes.Uses
	piece.Next = 0
end

function step.Spikes(piece, now)
	if now < piece.Next then
		return
	end
	local hurt = Enemies.prick(piece.At, Config.Spikes)
	if hurt == 0 then
		return
	end
	piece.Next = now + Config.Spikes.Every
	piece.Uses -= hurt
	piece.Model:SetAttribute("Worn", true)
	if piece.Uses <= 0 then
		State.fx("wallBreak", piece.At)
		piece.Model:Destroy()
	end
end

-- Rings once when something comes, and again only after it was quiet for a while
function step.AlarmBell(piece, now)
	if not Enemies.near(piece.At, Config.AlarmBell.Reach) then
		return
	end
	if now >= (piece.QuietAt or 0) then
		State.fx("alarm", piece.CFrame * Vector3.new(0, 4.5, 0))
		State.notify("An alarm bell rings!", "danger")
		piece.Model:SetAttribute("Rings", (piece.Model:GetAttribute("Rings") or 0) + 1)
	end
	piece.QuietAt = now + Config.AlarmBell.Rest
end

function setup.SmokePot(piece)
	State.cloud(piece.At, Config.SmokePot.Radius, Config.SmokePot.Seconds)
	State.fx("smokePot", piece.At + Vector3.new(0, 2, 0))
	piece.Expires = os.clock() + Config.SmokePot.Seconds
end

function step.SmokePot(piece, now)
	if now > piece.Expires then
		piece.Model:Destroy()
	end
end

local function lightKeg(piece, seconds)
	piece.Blast = math.min(piece.Blast or math.huge, os.clock() + seconds)
	if not piece.Lit then
		piece.Lit = true
		setIdle(piece.Prompt, true)
		Models.flame(piece.Model, "Fuse", piece.CFrame * CFrame.new(0, 3.6, 0), 12, 2)
		State.fx("fuse", piece.At)
	end
end

function setup.PowderKeg(piece)
	piece.Prompt = addPrompt(piece, "Light the fuse", "Powder Keg", 0.5, function()
		lightKeg(piece, Config.PowderKeg.Fuse)
	end)
end

function step.PowderKeg(piece, now)
	if now < (piece.Blast or math.huge) then
		return
	end
	local keg = Config.PowderKeg
	piece.Model:Destroy()
	State.fx("blast", piece.At + Vector3.new(0, 2, 0))
	Enemies.blast(piece.At, keg)
	King.blast(piece.At, keg.Radius + 4)
	for _, player in State.alivePlayers() do
		local at = State.rootOf(player).Position
		if State.flatDistance(at, piece.At) < keg.HarmRadius then
			PlayerSystem.damage(player, keg.Harm, at, piece.At, 50)
		end
	end
	for _, other in pieces do
		if other.Id == "PowderKeg" and other.Model.Parent and State.flatDistance(other.At, piece.At) < keg.Radius then
			lightKeg(other, 0.3)
		end
	end
	Wilds.noise(piece.At, keg.Noise)
end

-- Did a shot hit a keg before it was stopped?
function Structures.shot(from, way, distance)
	for _, piece in pieces do
		if piece.Id == "PowderKeg" and piece.Model.Parent then
			local offset = piece.At + Vector3.new(0, 1.8, 0) - from
			local along = offset:Dot(way)
			if along > 0 and along < distance + 3 and (offset - way * along).Magnitude < 2.4 then
				lightKeg(piece, 0)
			end
		end
	end
end

function setup.Banner(piece)
	piece.Prompt = addPrompt(piece, "Burn 1 sigil", "Oath Banner", 0.8, function(player)
		if Items.take(player, "Sigil", 1) == 0 then
			if State.get("Stock_Sigil") <= 0 then
				State.notify("You need an Oath Sigil", "info", player)
				return
			end
			State.set("Stock_Sigil", State.get("Stock_Sigil") - 1)
		end
		State.set("CourageEnds", workspace:GetServerTimeNow() + Config.Banner.Seconds)
		setIdle(piece.Prompt, true)
		piece.Fire = Models.flame(piece.Model, "Fire", piece.CFrame * CFrame.new(0, 1.4, -1.2), 18, 2)
		State.fx("banner", piece.CFrame * Vector3.new(0, 6, 0))
		State.notify("The sigil burns. For 90 seconds you hit harder and blows hurt less", "good")
	end)
end

function step.Banner(piece)
	if piece.Fire and not State.brave() then
		piece.Fire:Destroy()
		piece.Fire = nil
		setIdle(piece.Prompt, false)
		State.notify("The sigil has burned out", "info")
	end
end

function dawn.FarmPlot(piece)
	yield(piece, "Turnip", Config.TurnipsPerPlot)
end

function dawn.Snare(piece)
	yield(piece, "RawMeat", Config.MeatPerSnare)
end

function dawn.Mine(piece)
	for item, amount in Config.MineYield do
		yield(piece, item, amount)
	end
end

-- One shared store. What is in it stays when the larder is moved
function setup.Larder(piece)
	local store, take
	local function label()
		local total = 0
		for _, id in Config.EatOrder do
			total += State.get("Larder_" .. id)
		end
		store.ObjectText = "Larder: " .. total .. " food"
		setIdle(take, total == 0)
	end
	store = addPrompt(piece, "Store food", "Larder", 0.2, function(player)
		local total = 0
		for _, id in Config.EatOrder do
			local amount = Items.take(player, id, math.huge)
			State.set("Larder_" .. id, State.get("Larder_" .. id) + amount)
			total += amount
		end
		label()
		State.notify(total > 0 and "Stored " .. total .. " food" or "You carry no food", total > 0 and "good" or "info", player)
		State.fx("pickup", piece.At)
	end)
	take = addPrompt(piece, "Take food", "Larder", 0, function(player)
		for _, id in Config.EatOrder do
			if State.get("Larder_" .. id) > 0 then
				if Items.give(player, id, 1) > 0 then
					State.set("Larder_" .. id, State.get("Larder_" .. id) - 1)
					label()
					State.fx("pickup", piece.At)
				else
					State.notify("Your satchel is full", "info", player)
				end
				return
			end
		end
	end)
	take.KeyboardKeyCode = Enum.KeyCode.T
	take.GamepadKeyCode = Enum.KeyCode.ButtonY
	take.UIOffset = Vector2.new(0, 76)
	label()
end

function setup.Kiln(piece)
	local prompt
	prompt = addPrompt(piece, "Burn logs to coal", "Charcoal Kiln", 0.4, function(player)
		if piece.ReadyAt then
			return
		end
		local coal = math.floor(Items.count(player, "Log") / Config.Kiln.Logs)
		if coal == 0 then
			State.notify("Bring at least " .. Config.Kiln.Logs .. " logs", "info", player)
			return
		end
		Items.take(player, "Log", coal * Config.Kiln.Logs)
		setIdle(prompt, true)
		State.fx("feed", piece.At)
		piece.Coal = coal
		piece.ReadyAt = os.clock() + Config.Kiln.Seconds
		piece.Prompt = prompt
		piece.Fire = Models.flame(piece.Model, "Fire", piece.CFrame * CFrame.new(0, 1.2, -1.6), 14, 1.6)
	end)
end

function step.Kiln(piece, now)
	if piece.ReadyAt and now >= piece.ReadyAt then
		piece.ReadyAt = nil
		piece.Fire:Destroy()
		setIdle(piece.Prompt, false)
		local _, depth = Building.size("Kiln")
		Items.drop("Coal", piece.CFrame * Vector3.new(0, 2, -depth / 2 - 1.5), piece.Coal)
	end
end

function Structures.swift(player, seconds)
	if not swiftUntil[player] then
		player:SetAttribute("Swift", true)
		State.updateSpeed(player)
	end
	swiftUntil[player] = math.max(swiftUntil[player] or 0, os.clock() + seconds)
end

function step.SwiftStone(piece)
	for _, player in State.alivePlayers() do
		local at = State.rootOf(player).Position
		if State.flatDistance(at, piece.At) < 3.4 and math.abs(at.Y - piece.At.Y) < 20 then
			if not swiftUntil[player] then
				State.fx("swing", piece.At)
			end
			Structures.swift(player, Config.Swift.Seconds)
		end
	end
end

-- Goes to the next stone in the order they were placed
function setup.Waystone(piece)
	addPrompt(piece, "Travel", "Waystone", 0.8, function(player)
		local first, target
		local passed = false
		for _, other in pieces do
			if other.Id == "Waystone" and other.Model.Parent then
				if other == piece then
					passed = true
				else
					first = first or other
					target = target or (passed and other)
				end
			end
		end
		target = target or first
		if not target then
			State.notify("Place a second Waystone to travel between them", "info", player)
			return
		elseif os.clock() < (nextTravel[player] or 0) then
			State.notify("The stone needs a moment", "info", player)
			return
		end
		nextTravel[player] = os.clock() + Config.WaystoneRest
		State.fx("feed", piece.At)
		local _, depth = Building.size("Waystone")
		player.Character:PivotTo(target.CFrame * CFrame.new(0, 3.5, -depth / 2 - 2))
		State.fx("feed", target.At)
	end)
end

-- Counting --------------------------------------------------------------------------

function Structures.count(id)
	local total = 0
	for _, piece in pieces do
		if piece.Id == id and piece.Model.Parent and not piece.Bonus then
			total += 1
		end
	end
	return total
end

-- Standing, plus the ones still in someone's hands
function Structures.made(id)
	local total = Structures.count(id)
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Status") ~= "Dead" then
			total += player:GetAttribute("Kit_" .. id) or 0
		end
	end
	return total
end

-- Placing and picking up ------------------------------------------------------------

local function newModel(id, cframe, width, level)
	local model = Building.make(id, width, level)
	model:PivotTo(cframe)
	local full = id == "Home" and Config.Home[level or 1].Health or Config.WallHealth[id]
	model:SetAttribute("Health", full)
	model:SetAttribute("Full", full)
	return model
end

-- bonus: grown between moved walls. It cost nothing and does not count
local function add(id, cframe, width, level, bonus)
	local piece = { Id = id, Model = newModel(id, cframe, width, level), CFrame = cframe, At = cframe.Position, Width = width, Level = level, Bonus = bonus }
	piece.Model.Parent = folder
	table.insert(pieces, piece)
	if setup[id] then
		setup[id](piece)
	end
	return piece
end

-- Turns a piece into another one, or into the next level of itself, on the same spot
local function remodel(piece, id, cframe, width, level)
	local old = piece.Model
	local share = old:GetAttribute("Health") and old:GetAttribute("Health") / old:GetAttribute("Full")
	piece.Id, piece.CFrame, piece.At, piece.Width, piece.Level = id, cframe, cframe.Position, width, level
	piece.Model = newModel(id, cframe, width, level)
	if share then
		piece.Model:SetAttribute("Health", piece.Model:GetAttribute("Full") * share)
	end
	piece.Model.Parent = folder
	old:Destroy()
	if setup[id] then
		setup[id](piece)
	end
end

Structures.remodel = remodel

local function pieceOf(player, model)
	for _, piece in pieces do
		if piece.Model == model and model.Parent then
			return State.flatDistance(piece.At, State.rootOf(player).Position) <= 14 and piece or nil
		end
	end
	return nil
end

-- The hammer: mends what is damaged, otherwise makes a better wall out of it
function Structures.improve(player, model)
	local piece = player:GetAttribute("Own_Hammer") and pieceOf(player, model)
	if not piece then
		return
	end
	local health, full = model:GetAttribute("Health"), model:GetAttribute("Full")
	if health and health < full and Config.Repair[piece.Id] and player:GetAttribute("Own_Hammer2") then
		-- The Master Hammer: everything around, for nothing
		for _, other in pieces do
			local whole = other.Model:GetAttribute("Full")
			if other.Model.Parent and whole and Config.Repair[other.Id] and other.Model:GetAttribute("Health") < whole and State.flatDistance(other.At, piece.At) < Config.MasterMend then
				other.Model:SetAttribute("Health", whole)
				State.fx("place", other.At + Vector3.new(0, 3, 0))
			end
		end
		player:SetAttribute("Crafts", (player:GetAttribute("Crafts") or 0) + 1)
		return
	elseif health and health < full and Config.Repair[piece.Id] then
		if State.pay(player, Config.Repair[piece.Id]) then
			model:SetAttribute("Health", full)
			State.fx("place", piece.At + Vector3.new(0, 3, 0))
			player:SetAttribute("Crafts", (player:GetAttribute("Crafts") or 0) + 1)
		end
		return
	end
	local better = Config.Improve[piece.Id]
	if not better then
		return
	elseif State.get("TableLevel") < recipes[better.To].Level then
		State.notify("The Craft Table must be level " .. recipes[better.To].Level .. " for a " .. recipes[better.To].Name, "info", player)
		return
	elseif State.pay(player, better.Cost) then
		remodel(piece, better.To, piece.CFrame, piece.Width)
		State.fx("forge", piece.At + Vector3.new(0, 4, 0))
		player:SetAttribute("Crafts", (player:GetAttribute("Crafts") or 0) + 1)
	end
end

local function isNumber(value)
	return type(value) == "number" and value == value and math.abs(value) < 1e5
end

function Structures.place(player, order)
	if type(order) ~= "table" then
		return
	end
	local id, position, turn = order.Id, order.Position, order.Turn
	if type(id) ~= "string" or not Building.isPiece(id) or typeof(position) ~= "Vector3" or not isNumber(turn) then
		return
	end
	if not (isNumber(position.X) and isNumber(position.Y) and isNumber(position.Z)) then
		return
	end
	local kits = player:GetAttribute("Kit_" .. id) or 0
	if kits <= 0 then
		return
	end
	if Structures.count(id) >= recipes[id].Max then
		State.notify("The keep has enough of these", "info", player)
		return
	end
	local cframe, allowed, reason = Building.find(id, position, turn)
	local root = State.rootOf(player)
	if allowed and State.flatDistance(cframe.Position, root.Position) > Building.Reach + 4 then
		allowed, reason = false, "Too far away"
	elseif allowed and math.abs(cframe.Position.Y - root.Position.Y) > 30 then
		allowed, reason = false, "You cannot build here"
	end
	if not allowed then
		State.notify(reason, "info", player)
		return
	end

	add(id, cframe, nil, id == "Home" and math.max(State.get("HomeLevel"), 1) or nil)
	player:SetAttribute("Kit_" .. id, kits - 1)
	State.fx("place", cframe.Position)
end

function Structures.takeDown(player, model)
	if not player:GetAttribute("Own_Hammer") then
		return
	end
	local piece = pieceOf(player, model)
	if not piece then
		return
	end
	local full = model:GetAttribute("Full")
	local busy = piece.Busy and piece.Busy() -- Defences.luau and Home.luau know when someone uses it
	if busy or (piece.Level or 1) > 1 and piece.Id ~= "Home" then
		State.notify(busy or "It is too big to move now", "info", player)
		return
	elseif piece.Expires or piece.ReadyAt or piece.Lit or piece.Fire or model:GetAttribute("Worn") or (full and model:GetAttribute("Health") < full) then
		State.notify(piece.ReadyAt and "The kiln is burning" or piece.Lit and "It is about to blow up!" or piece.Fire and "The sigil is still burning" or "Too worn to move", "info", player)
		return
	end
	model:Destroy()
	State.fx("chop", piece.At)
	if piece.Bonus then
		return -- it cost nothing
	end
	player:SetAttribute("Kit_" .. piece.Id, (player:GetAttribute("Kit_" .. piece.Id) or 0) + 1)
end

-- The light grows ---------------------------------------------------------------------
-- What stands near its edge moves out with it. Walls that were joined stay joined: they are drawn
-- apart from the Beacon by the same factor, and where one becomes too wide, another one rises.

local EDGE = {
	Palisade = true, Gate = true, StrongWall = true, Rampart = true, IronGate = true, Spikes = true, Trap = true,
	AlarmBell = true, StrawMan = true, TorchStake = true, Brazier = true, PowderKeg = true, ArcherTower = true,
	Ballista = true, EmberTrench = true, StormRod = true, IronKnight = true, Springboard = true,
}
local WIDEST = 13
local BESIDE = { Gate = "Palisade", IronGate = "Rampart" } -- what fills up next to a gate
local GATE = 10.4

function Structures.onRing(id)
	return EDGE[id] == true
end

local function flatLength(vector)
	return Vector2.new(vector.X, vector.Z).Magnitude
end

local function ends(piece)
	local half = piece.CFrame.RightVector * ((piece.Width or GATE) / 2)
	return piece.At + half, piece.At - half
end

local function joined(a, b)
	for _, mine in { ends(a) } do
		for _, theirs in { ends(b) } do
			if flatLength(mine - theirs) < 2 then
				return true
			end
		end
	end
	return false
end

-- Which pieces go with the light
local function pickEdge(old)
	local moving = {}
	for _, piece in pieces do
		local out = flatLength(piece.At)
		if piece.Model.Parent and EDGE[piece.Id] and out >= math.max(old * 0.72, old - 18) and out <= math.min(old * 1.25, old + 14) then
			moving[piece] = true
		end
	end
	-- A row of walls stays whole
	local more
	repeat
		more = false
		for _, piece in pieces do
			if not moving[piece] and piece.Model.Parent and Building.isWall(piece.Id) and flatLength(piece.At) >= old * 0.55 then
				for other in moving do
					if Building.isWall(other.Id) and joined(piece, other) then
						moving[piece] = true
						more = true
						break
					end
				end
			end
		end
	until not more
	return moving
end

local function grounded(cframe)
	return cframe.Rotation + Items.groundAt(cframe.X, cframe.Z)
end

local function mend(piece)
	local full = piece.Model:GetAttribute("Full")
	if full then
		piece.Model:SetAttribute("Health", math.min(piece.Model:GetAttribute("Health") + full * Config.RingMend, full))
	end
end

function Structures.grow(old, new, number)
	local by = new / old
	local moving = pickEdge(old)
	local function drawn(model) -- the clients let it slide out from where it was
		model:SetAttribute("SlideBy", 1 / by)
		model:SetAttribute("SlideNo", number)
	end
	local function spread(piece, sections)
		-- The piece itself takes the first free section, and new ones rise in the others
		local mine
		for _, section in sections do
			section.Free = not Building.stuck(section.Id, section.At, section.Width)
			if section.Free and section.Id == piece.Id and not mine then
				mine = section
			end
		end
		mine = mine or sections[1]
		for _, section in sections do
			if section == mine or section.Free then
				Resources.clear(section.At, Vector3.new(section.Width + 1, 0, 5))
				if section == mine and BESIDE[piece.Id] then
					piece.CFrame, piece.At = section.At, section.At.Position
					piece.Model:PivotTo(section.At)
					drawn(piece.Model)
				elseif section == mine then
					remodel(piece, piece.Id, section.At, section.Width)
					drawn(piece.Model)
				else
					drawn(add(section.Id, section.At, section.Width, nil, true).Model)
				end
			end
		end
		mend(piece)
	end

	local others = {}
	local rows = {}
	for piece in moving do
		table.insert(Building.isWall(piece.Id) and rows or others, piece)
	end
	for _, piece in rows do
		local length = (piece.Width or GATE) * by
		local centre = piece.CFrame.Rotation + Vector3.new(piece.At.X * by, piece.At.Y, piece.At.Z * by)
		local sections = {}
		if BESIDE[piece.Id] then
			table.insert(sections, { Id = piece.Id, At = grounded(centre), Width = GATE })
			local rest = (length - GATE) / 2
			local amount = rest > 0.6 and math.ceil(rest / WIDEST) or 0
			for i = 1, amount do
				local width = math.max(rest / amount, 5.2) -- a narrow one hides behind its neighbour
				for _, side in { -1, 1 } do
					local at = side * (GATE / 2 + (i - 0.5) * width)
					table.insert(sections, { Id = BESIDE[piece.Id], At = grounded(centre * CFrame.new(at, 0, 0)), Width = width })
				end
			end
		else
			local amount = math.ceil(length / WIDEST)
			for i = 1, amount do
				local at = (i - (amount + 1) / 2) * length / amount
				table.insert(sections, { Id = piece.Id, At = grounded(centre * CFrame.new(at, 0, 0)), Width = length / amount })
			end
		end
		spread(piece, sections)
	end

	-- Everything else keeps its shape. It steps aside when something stands in its new place
	for _, piece in others do
		local first
		local spot
		for _, turn in { 0, 3, -3, 6, -6, 10, -10 } do
			local at = CFrame.Angles(0, math.rad(turn), 0) * (piece.CFrame.Rotation + Vector3.new(piece.At.X * by, 0, piece.At.Z * by))
			at = grounded(at)
			first = first or at
			local free = not Building.stuck(piece.Id, at)
			for _, other in pieces do
				if not free then
					break
				elseif other ~= piece and other.Model.Parent and not (moving[other] and not other.Moved and not Building.isWall(other.Id)) then
					free = not Building.touches(piece.Id, at, other.Model)
				end
			end
			if free then
				spot = at
				break
			end
		end
		spot = spot or first
		local from = piece.At
		piece.CFrame, piece.At, piece.Moved = spot, spot.Position, true
		piece.Model:PivotTo(spot)
		piece.Model:SetAttribute("Slide", from - spot.Position)
		piece.Model:SetAttribute("SlideNo", number)
		Beacon.moveLight(piece.Model, piece.At)
		Resources.clear(spot, Vector3.new(6, 0, 6))
		mend(piece)
	end
	for _, piece in others do
		piece.Moved = nil
	end
	if next(moving) then
		State.notify("Your walls move out to the edge of the light", "good")
	end
end

-- Run -------------------------------------------------------------------------------

function Structures.step()
	local now = os.clock()
	for i = #pieces, 1, -1 do
		local piece = pieces[i]
		if piece.Model.Parent and step[piece.Id] then
			step[piece.Id](piece, now)
		end
		if not piece.Model.Parent then
			table.remove(pieces, i)
		end
	end
	for player, ends in swiftUntil do
		if now > ends then
			swiftUntil[player] = nil
			player:SetAttribute("Swift", false)
			State.updateSpeed(player)
		end
	end
	State.set("Sundial", Structures.count("Sundial") > 0)
end

function Structures.dawn()
	for _, piece in pieces do
		if piece.Model.Parent and dawn[piece.Id] then
			dawn[piece.Id](piece)
		end
	end
end

function Structures.forget(player)
	swiftUntil[player] = nil
	nextTravel[player] = nil
end

function Structures.reset()
	folder:ClearAllChildren()
	table.clear(pieces)
	for player in swiftUntil do
		player:SetAttribute("Swift", false)
	end
	table.clear(swiftUntil)
	table.clear(nextTravel)
	for _, id in Config.EatOrder do
		State.set("Larder_" .. id, 0)
	end
	State.set("Sundial", false)
end

return Structures
