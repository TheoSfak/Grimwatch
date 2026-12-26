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

-- What each piece does: setup when placed, step five times a second, dawn once a night ------

local setup, step, dawn = {}, {}, {}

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
	local leaves = {
		{ Part = piece.Model.Left, Closed = piece.Model.Left.CFrame, Side = -1 },
		{ Part = piece.Model.Right, Closed = piece.Model.Right.CFrame, Side = 1 },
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
				CFrame = swung * hinge:ToObjectSpace(leaf.Closed),
			}):Play()
		end
	end)
end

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

function step.SwiftStone(piece, now)
	for _, player in State.alivePlayers() do
		if State.flatDistance(State.rootOf(player).Position, piece.At) < 3.4 then
			if not swiftUntil[player] then
				State.fx("swing", piece.At)
				player:SetAttribute("Swift", true)
				State.updateSpeed(player)
			end
			swiftUntil[player] = now + Config.Swift.Seconds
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
		if piece.Id == id and piece.Model.Parent then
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

	local model = Building.make(id)
	model:PivotTo(cframe)
	model:SetAttribute("Health", Config.WallHealth[id])
	local piece = { Id = id, Model = model, CFrame = cframe, At = cframe.Position }
	model.Parent = folder
	table.insert(pieces, piece)
	if setup[id] then
		setup[id](piece)
	end
	player:SetAttribute("Kit_" .. id, kits - 1)
	State.fx("place", cframe.Position)
end

function Structures.takeDown(player, model)
	if not player:GetAttribute("Own_Hammer") then
		return
	end
	for _, piece in pieces do
		if piece.Model == model and model.Parent then
			if State.flatDistance(piece.At, State.rootOf(player).Position) > 14 then
				return
			end
			local full = Config.WallHealth[piece.Id]
			if piece.Expires or piece.ReadyAt or piece.Lit or piece.Fire or model:GetAttribute("Worn") or (full and model:GetAttribute("Health") < full) then
				State.notify(piece.ReadyAt and "The kiln is burning" or piece.Lit and "It is about to blow up!" or piece.Fire and "The sigil is still burning" or "Too worn to move", "info", player)
				return
			end
			model:Destroy()
			player:SetAttribute("Kit_" .. piece.Id, (player:GetAttribute("Kit_" .. piece.Id) or 0) + 1)
			State.fx("chop", piece.At)
			return
		end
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
