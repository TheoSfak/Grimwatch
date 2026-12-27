-- Old stones far out, one in every outer region. Whoever feeds one coal and iron wakes it for the
-- rest of the run, and from then on it brings each person back to the fire once a night.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Land = require(ReplicatedStorage:WaitForChild("Land"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Enemies = require(script.Parent.Enemies)

local Oathstones = {}

local FADE = 0.45 -- the screen is dark by then (Base.client.luau)
local stones = {}

local function costText()
	local words = {}
	for _, id in { "Coal", "Iron" } do
		table.insert(words, Config.Oathstone.Cost[id] .. " " .. Config.Items[id].Name)
	end
	return table.concat(words, ", ")
end

local function show(stone, lit)
	stone.Lit = lit
	State.set("Stone" .. stone.Region, lit)
	stone.Prompt.ActionText = lit and "Return to the fire (once a night)" or "Wake: " .. costText()
	for _, part in stone.Model:GetDescendants() do
		if part.Name == "Rune" then
			part.Color = lit and Color3.fromRGB(110, 224, 236) or Color3.fromRGB(70, 74, 82)
			part.Material = lit and Enum.Material.Neon or Enum.Material.Slate
		elseif part:IsA("PointLight") then
			part.Enabled = lit
		end
	end
end

-- Dark screen, then they stand by the fire
local function carryHome(player)
	player:SetAttribute("PassTo", "Back to the fire")
	player:SetAttribute("Passing", true)
	State.load(player, Vector3.new(0, 5, 17))
	player:SetAttribute("StoneNight", State.get("Night"))
	State.fx("bell", State.rootOf(player).Position)
	task.delay(FADE, function()
		if player.Parent and State.isAlive(player) and State.isRunning() then
			player.Character:PivotTo(CFrame.new(Items.groundAt(math.random(-4, 4), 17) + Vector3.new(0, 3.2, 0)))
		end
		task.wait(0.3)
		player:SetAttribute("Passing", false)
	end)
end

local function use(stone, player)
	if not State.isAlive(player) or not State.isRunning() or player:GetAttribute("Passing") then
		return
	elseif not stone.Lit then
		for id, amount in Config.Oathstone.Cost do
			if Items.count(player, id) < amount then
				State.notify("Bring " .. costText() .. " in your bag to wake the stone", "info", player)
				return
			end
		end
		for id, amount in Config.Oathstone.Cost do
			Items.take(player, id, amount)
		end
		show(stone, true)
		State.fx("milestone", stone.At + Vector3.new(0, 6, 0))
		State.notify(player.DisplayName .. " woke the oathstone in " .. Land.Regions[stone.Region].Name .. ". It leads back to the fire", "good")
	elseif (player:GetAttribute("Carrying") or 0) > 0 then
		State.notify("The stone does not take the child. Carry it home", "info", player)
	elseif player:GetAttribute("StoneNight") == State.get("Night") then
		State.notify("The stones have carried you today. Try after the next dawn", "info", player)
	elseif Enemies.threat(stone.At, Config.Oathstone.Danger) then
		State.notify("Not while something hunts you!", "danger", player)
	else
		carryHome(player)
	end
end

function Oathstones.setup()
	for region in Land.Stones do
		local model = workspace.World:WaitForChild("Oathstones"):WaitForChild(region)
		local stone = { Region = region, Model = model, At = model:GetPivot().Position }
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = "Oathstone"
		prompt.HoldDuration = 0.8
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		local hand = Instance.new("Attachment") -- the middle of the stone is far above the head
		hand.Parent = model.PrimaryPart
		hand.WorldPosition = Vector3.new(stone.At.X, 5, stone.At.Z)
		prompt.Parent = hand
		CollectionService:AddTag(prompt, "BuiltPrompt")
		stone.Prompt = prompt
		prompt.Triggered:Connect(function(player)
			use(stone, player)
		end)
		table.insert(stones, stone)
		show(stone, false)
	end
end

function Oathstones.reset()
	for _, stone in stones do
		show(stone, false)
	end
	for _, player in game:GetService("Players"):GetPlayers() do
		player:SetAttribute("StoneNight", nil)
	end
end

return Oathstones
