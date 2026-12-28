-- The old forge in the crags. It takes coal and iron, and once it burns somebody has to stand by it
-- until it is white hot, while everything around comes to the smoke. One time in a run.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Land = require(ReplicatedStorage:WaitForChild("Land"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Enemies = require(script.Parent.Enemies)

local OldForge = {}

local F = Config.Crown.Forge
local AT = Land.Landmarks.OldForge.At
local ORDER = { "Coal", "Iron" }
local FROM = 46 -- so far away they come out of the dark

local kit, prompt
local fed = {}
local heat, nextWave, leftAt, burning, done = 0, 1, 0, false, false

function OldForge.onDone() end -- (where): white hot

-- What it still wants: { Coal = 4, Iron = 0 }
function OldForge.missing()
	local missing = {}
	for _, id in ORDER do
		missing[id] = math.max(F.Cost[id] - (fed[id] or 0), 0)
	end
	return missing
end

function OldForge.isBurning()
	return burning
end

local function label()
	local missing = OldForge.missing()
	prompt.Enabled = not burning and not done
	prompt:SetAttribute("Idle", burning or done) -- the clients switch prompts too
	if State.get("BeaconLevel") < F.FireLevel then
		prompt.ActionText = "Cold. Your fire must be level " .. F.FireLevel
	else
		prompt.ActionText = "Feed it: " .. missing.Coal .. " coal, " .. missing.Iron .. " iron"
	end
end

local function light(player)
	burning, heat, nextWave, leftAt = true, 0.01, 1, os.clock()
	State.set("ForgeState", "Burning")
	State.set("ForgeHeat", heat)
	State.set("ForgeHeld", true)
	State.fx("levelUp", AT + Vector3.new(0, 6, 0))
	State.notify(player.DisplayName .. " lit the old forge. Stay close to it until it is white hot!", "danger")
	label()
end

local function feed(player)
	if not State.isAlive(player) or not State.isRunning() or burning or done then
		return
	elseif State.get("BeaconLevel") < F.FireLevel then
		State.notify("The old forge stays cold until your fire is level " .. F.FireLevel, "info", player)
		return
	end
	local missing, given = OldForge.missing(), 0
	for _, id in ORDER do
		local taken = missing[id] > 0 and Items.take(player, id, missing[id]) or 0
		fed[id] = (fed[id] or 0) + taken
		given += taken
	end
	missing = OldForge.missing()
	if given == 0 then
		State.notify("Bring " .. missing.Coal .. " coal and " .. missing.Iron .. " iron in your bag", "info", player)
	elseif missing.Coal + missing.Iron == 0 then
		light(player)
	else
		State.fx("feed", AT + Vector3.new(0, 4, 0))
		State.notify("The old forge still wants " .. missing.Coal .. " coal and " .. missing.Iron .. " iron", "info")
	end
	label()
end

-- From one side, a different one each time
local function sendWave(wave)
	local friends = math.max(#State.playing() - 1, 0)
	local turn = math.random() * math.pi * 2
	local count = 0
	for _, kind in { "Orc", "Boar", "Goblin" } do
		local amount = wave[kind]
		for _ = 1, amount and math.floor(amount[1] + amount[2] * friends) or 0 do
			local angle = turn + math.ceil(count / 2) * (count % 2 == 0 and 1 or -1) * 0.16
			Enemies.spawnHunter(kind, Items.groundAt(AT.X + math.cos(angle) * FROM, AT.Z + math.sin(angle) * FROM))
			count += 1
		end
	end
	State.fx(wave.Orc and "orcRage" or "goblinLaugh", AT + Vector3.new(math.cos(turn), 0.1, math.sin(turn)) * FROM)
end

local function goOut()
	burning, heat = false, 0
	for _, id in ORDER do
		fed[id] = F.Cost[id] // 2
	end
	kit.SetHeat(0)
	State.set("ForgeState", "")
	State.set("ForgeHeat", 0)
	State.fx("sunCracks", AT)
	State.notify("The old forge went cold. Half of the coal and iron is left in it", "danger")
	label()
end

function OldForge.step(dt)
	if not burning then
		return
	end
	local held = false
	for _, player in State.alivePlayers() do
		local at = State.rootOf(player).Position
		held = held or (at.Y < State.INDOORS and State.flatDistance(at, AT) < F.Reach)
	end
	if held then
		leftAt = os.clock()
		heat += dt / F.Seconds
	else
		heat = math.max(heat - dt * F.Cooling / F.Seconds, 0)
	end
	if held ~= State.get("ForgeHeld") then
		State.set("ForgeHeld", held)
	end
	local wave = F.Waves[nextWave]
	if wave and heat >= wave.At then
		nextWave += 1
		sendWave(wave)
	end
	if heat >= 1 then
		burning, done = false, true
		kit.SetHeat(1)
		State.set("ForgeState", "")
		State.set("ForgeHeat", 1)
		State.fx("milestone", AT + Vector3.new(0, 5, 0))
		label()
		OldForge.onDone(kit.Mouth.Position)
	elseif os.clock() - leftAt > F.Cold then
		goOut()
	else
		State.set("ForgeHeat", math.floor(heat * 200) / 200)
		kit.SetHeat(heat)
	end
end

-- In front of the mouth, for admins
function OldForge.front()
	local at = kit.Prompt.CFrame * CFrame.new(0, 0, -9)
	return Items.groundAt(at.X, at.Z) + Vector3.new(0, 3.6, 0)
end

-- For admins: only the fire is missing
function OldForge.fill()
	if burning or done then
		return false
	end
	fed = { Coal = F.Cost.Coal - 1, Iron = F.Cost.Iron }
	label()
	return true
end

function OldForge.reset()
	fed = {}
	heat, nextWave, burning, done = 0, 1, false, false
	kit.SetHeat(0)
	State.set("ForgeState", "")
	State.set("ForgeHeat", 0)
	State.set("ForgeHeld", false)
	State.set("ForgeX", AT.X)
	State.set("ForgeZ", AT.Z)
	label()
end

function OldForge.setup()
	-- The mouth of the furnace looks to the keep
	local ground = Items.groundAt(AT.X, AT.Z)
	kit = require(script.Parent.CrownKits).forge(workspace.World, CFrame.lookAt(ground, Vector3.new(0, ground.Y, 0)))
	kit.Model.Name = "OldForge"
	prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Old Forge"
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.Parent = kit.Prompt
	CollectionService:AddTag(prompt, "BuiltPrompt")
	prompt.Triggered:Connect(feed)
	State.run:GetAttributeChangedSignal("BeaconLevel"):Connect(label)
	OldForge.reset()
end

return OldForge
