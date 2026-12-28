Use no tools and run no commands. Everything you need is in this message.

# Task ag-32: review the rules of the rook and the gargoyle

A co-op survival game on Roblox (Luau). Enemies.step runs every 0.2 to 0.25 s on the server. This is the change that adds two creatures and fire bolts. `active` maps model -> enemy while it lives. `HeldUntil`: a trap or a stun holds it. `ScaredUntil`: it runs away. `fight(enemy, target)` is called each step while there is a target (stepBeast, stepGuard, stepRaider). Clients read the attributes and show the movements.

Rook: hangs 10 studs up, drops coal (burning ground), after 3 coals it dives, pecks, and sits on the ground for 2.6 s; a strong shot brings it down. Gargoyle: wings stop 70% of blows from the front; slam with radius 11 after 1 s, a jump avoids it, then it is weak and open for 2.4 s.

Find real mistakes only: states that never end, nil errors, unfair damage, things that keep going after death, attributes that stay wrong. For each: the line, what goes wrong and when, and the smallest fix. At most 8, the worst first. If something is only a matter of taste, leave it out.

```diff
diff --git a/src/ServerScriptService/Game/Enemies.luau b/src/ServerScriptService/Game/Enemies.luau
index fd27ac9..96dd619 100644
--- a/src/ServerScriptService/Game/Enemies.luau
+++ b/src/ServerScriptService/Game/Enemies.luau
@@ -2,8 +2,9 @@
 
 local PathfindingService = game:GetService("PathfindingService")
 local Players = game:GetService("Players")
 local ReplicatedStorage = game:GetService("ReplicatedStorage")
+local TweenService = game:GetService("TweenService")
 
 local Config = require(ReplicatedStorage:WaitForChild("Config"))
 local Land = require(ReplicatedStorage:WaitForChild("Land"))
 local State = require(script.Parent.State)
@@ -117,8 +118,10 @@ local makers = {
 	end,
 	Bear = Rigs.bear,
 	Boar = Rigs.boar,
 	Spider = Rigs.spider,
+	Rook = Rigs.rook,
+	Gargoyle = Rigs.gargoyle,
 	Goblin = Rigs.goblin,
 	Orc = Rigs.orc,
 	Oathbroken = Rigs.oathbroken,
 	Wraith = Rigs.wraith,
@@ -134,9 +137,13 @@ function Enemies.spawn(kind, position, toughness)
 	local health = stats.Health * (toughness or 1) * (1 + Config.Harder.Health * tier)
 	local model, humanoid = makers[kind](stats.Speed)
 	local root = model.PrimaryPart
 	model:SetAttribute("Kind", "Enemy")
-	model:PivotTo(CFrame.new(position + Vector3.new(0, 4, 0)))
+	local lift = stats.Aloft and stats.Aloft.High or 3
+	if stats.Aloft then
+		humanoid.HipHeight = lift
+	end
+	model:PivotTo(CFrame.new(position + Vector3.new(0, lift + 1, 0)))
 	local gui, fill = healthBar(model, root, stats.Bar)
 	model.Parent = folder
 	root:SetNetworkOwner(nil)
 	model:SetAttribute("Windup", stats.Windup)
@@ -146,9 +153,9 @@ function Enemies.spawn(kind, position, toughness)
 	local turn = Instance.new("AlignOrientation")
 	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
 	turn.Attachment0 = hold
 	turn.MaxTorque = math.huge
-	turn.Responsiveness = 18
+	turn.Responsiveness = stats.Turn or 18
 	turn.Enabled = false
 	turn.Parent = root
 	local enemy = {
 		Kind = kind,
@@ -168,8 +175,9 @@ function Enemies.spawn(kind, position, toughness)
 		BackUntil = 0,
 		NextWander = 0,
 		Bar = gui,
 		Fill = fill,
+		High = stats.Aloft ~= nil, -- in the air, where no blade and no trap reaches it
 	}
 	active[model] = enemy
 	return enemy
 end
@@ -223,9 +231,9 @@ local function die(enemy)
 	task.delay(1.2, model.Destroy, model)
 end
 
 -- Meat and pelts from each animal
-local LOOT = { Wolf = { 1, 1 }, AlphaWolf = { 2, 2 }, Bear = { 4, 2 }, Boar = { 3, 1 }, RedAlpha = { 5, 5 } }
+local LOOT = { Wolf = { 1, 1 }, AlphaWolf = { 2, 2 }, Bear = { 4, 2 }, Boar = { 3, 1 }, Rook = { 1, 0 }, RedAlpha = { 5, 5 } }
 local POCKETS = { "Coal", "Iron", "Berries", "Copper", "Coal", "Powder" } -- what goblins carry around
 
 local function dropLoot(enemy, at)
 	local animal = LOOT[enemy.Kind]
@@ -234,9 +242,14 @@ local function dropLoot(enemy, at)
 		Items.drop("Pelt", at, animal[2])
 		if enemy.Kind == "RedAlpha" then
 			Items.drop("Sigil", at, 3)
 			Items.drop("GoldBar", at, 1)
+		elseif enemy.Kind == "Rook" then
+			Items.drop("AshQuill", at, 2)
 		end
+	elseif enemy.Kind == "Gargoyle" then
+		Items.drop("StoneShard", at, 2)
+		Items.drop("Gold", at, 1)
 	elseif enemy.Kind == "Goblin" then
 		if rng:NextNumber() < 0.08 then
 			Items.drop("Gold", at, 1)
 		elseif rng:NextNumber() < 0.6 then
@@ -315,11 +328,27 @@ local function loseCourage(fallen)
 		end
 	end
 end
 
-local HURT = { Oathbroken = "hitMetal", Sentinel = "hitMetal", Bellwarden = "hitMetal" }
-local DOWN = { Boar = "boarDown", Spider = "spiderDown", Oathbroken = "raiderDown", Goblin = "goblinDown", Orc = "orcDown", Sentinel = "raiderDown", Wraith = "wraithDown", Swarmer = "goblinDown", Bellwarden = "orcDown" }
-local WEIGHT = { Bear = 0.45, Boar = 0.5, RedAlpha = 0.12, Orc = 0.2, Goblin = 1.35, Sentinel = 0.25, Swarmer = 1.4, Bellwarden = 0 } -- how far a blow throws them
+local HURT = { Gargoyle = "mine", Oathbroken = "hitMetal", Sentinel = "hitMetal", Bellwarden = "hitMetal" }
+local DOWN = { Rook = "rookDown", Gargoyle = "stoneDown", Boar = "boarDown", Spider = "spiderDown", Oathbroken = "raiderDown", Goblin = "goblinDown", Orc = "orcDown", Sentinel = "raiderDown", Wraith = "wraithDown", Swarmer = "goblinDown", Bellwarden = "orcDown" }
+local WEIGHT = { Rook = 0.6, Gargoyle = 0.12, Bear = 0.45, Boar = 0.5, RedAlpha = 0.12, Orc = 0.2, Goblin = 1.35, Sentinel = 0.25, Swarmer = 1.4, Bellwarden = 0 } -- how far a blow throws them
+
+local function fly(enemy, height, seconds)
+	enemy.High = height > 5
+	TweenService:Create(enemy.Humanoid, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { HipHeight = height }):Play()
+end
+
+-- A rook on the ground gets its breath back. That is when an axe reaches it
+local function sitDown(enemy, after)
+	local info = enemy.Stats.Aloft
+	enemy.Dive = { SitTill = os.clock() + info.Sit + (after or 0) }
+	enemy.Model:SetAttribute("Diving", false)
+	enemy.Model:SetAttribute("Grounded", true)
+	enemy.Humanoid.WalkSpeed = enemy.Speed
+	enemy.Humanoid:MoveTo(enemy.Root.Position)
+	fly(enemy, info.Low, 0.35)
+end
 
 -- Something that is not on the list was struck: the King, on his night (King.luau)
 function Enemies.onOther() end
 
@@ -347,18 +376,32 @@ function Enemies.damage(model, amount, attacker, force)
 				State.notify("Its slab stops shots from the front. Get behind it or strike it", "info", attacker)
 			end
 		end
 	end
+	if attacker and enemy.Stats.Wings and model:GetAttribute("Guarding") then
+		local foe = State.rootOf(attacker)
+		local way = foe and (foe.Position - enemy.Root.Position) * Vector3.new(1, 0, 1)
+		if way and way.Magnitude > 0.1 and way.Unit:Dot(enemy.Root.CFrame.LookVector) > 0.25 then
+			amount *= enemy.Stats.Wings
+			State.fx("stoneChip", enemy.Root.Position + way.Unit * 2.4)
+			if not attacker:GetAttribute("KnowsWings") then
+				attacker:SetAttribute("KnowsWings", true)
+				State.notify("Its wings stop blows from the front. Strike from behind, or right after it slams the ground", "info", attacker)
+			end
+		end
+	end
 	if attacker and not force and attacker:GetAttribute("Own_Charm") and (enemy.Weak or os.clock() < (enemy.HeldUntil or 0)) then
 		amount *= Config.Charm.Damage
 	end
 	amount *= enemy.Weak or 1
 	enemy.Health -= amount
 	if enemy.Boss or enemy.Named then
 		enemy.Model:SetAttribute("Life", math.max(enemy.Health / enemy.MaxHealth, 0))
 	end
-	enemy.Angry = attacker
-	enemy.AngryUntil = os.clock() + 8
+	if attacker then
+		enemy.Angry = attacker
+		enemy.AngryUntil = os.clock() + 8
+	end
 	enemy.Bar.Enabled = not enemy.Boss and not enemy.Named -- he has a bar of his own at the top of the screen
 	enemy.Fill.Size = UDim2.fromScale(math.clamp(enemy.Health / enemy.MaxHealth, 0, 1), 1)
 	State.fx(HURT[enemy.Kind] or "hit", enemy.Root.Position)
 	-- Small knockback. A trap has no attacker
@@ -394,8 +437,11 @@ function Enemies.damage(model, amount, attacker, force)
 		if enemy.Kind == "Goblin" then
 			loseCourage(enemy)
 		end
 		die(enemy)
+	elseif enemy.High and force and amount >= enemy.MaxHealth * enemy.Stats.Aloft.Fell then
+		State.fx("rookFall", enemy.Root.Position)
+		sitDown(enemy)
 	elseif enemy.Stats.Blink and force and attacker and os.clock() >= (enemy.NextBlink or 0) then
 		-- It dissolves, and a moment later it stands behind whoever shot
 		enemy.NextBlink = os.clock() + enemy.Stats.Blink
 		enemy.HeldUntil = os.clock() + 0.55
@@ -644,12 +690,202 @@ local function spit(enemy, target)
 		end)
 	end)
 end
 
+-- Rooks -------------------------------------------------------------------------------------
+-- They hang in the air, drop burning coal and then dive
+
+local fires = {} -- burning ground: { At, Till, Damage }
+local nextBurn = 0
+local warnedAt = setmetatable({}, { __mode = "k" }) -- player -> when they were told
+
+local function dropEmber(enemy, target)
+	local info = enemy.Stats.Aloft
+	local now = os.clock()
+	enemy.NextDrop = now + info.Rest
+	enemy.Drops = (enemy.Drops or 0) + 1
+	enemy.BusyUntil = now + info.Windup + 0.2
+	enemy.Model:SetAttribute("Ember", (enemy.Model:GetAttribute("Ember") or 0) + 1)
+	State.fx("rookCaw", enemy.Root.Position)
+	task.delay(info.Windup, function()
+		local spot = spotOf(target)
+		if active[enemy.Model] ~= enemy or enemy.Dive or os.clock() < (enemy.HeldUntil or 0) or not spot then
+			return
+		end
+		local to = Items.floorAt(spot)
+		State.fx("emberDrop", enemy.Root.Position - Vector3.new(0, 1.6, 0), to)
+		task.delay(info.Fall, function()
+			State.fx("emberFire", to)
+			table.insert(fires, { At = to, Till = os.clock() + Config.Embers.Seconds, Damage = Config.Embers.Damage * enemy.Damage / enemy.Stats.Damage })
+			nextBurn = 0
+		end)
+	end)
+end
+
+local function burnGround()
+	local now = os.clock()
+	for i = #fires, 1, -1 do
+		if now >= fires[i].Till then
+			table.remove(fires, i)
+		end
+	end
+	if #fires == 0 or now < nextBurn then
+		return
+	end
+	nextBurn = now + 0.5
+	for _, player in State.alivePlayers() do
+		local at = State.rootOf(player).Position
+		for _, fire in fires do
+			if State.flatDistance(at, fire.At) < Config.Embers.Radius and math.abs(at.Y - fire.At.Y) < 6 then
+				if not player:GetAttribute("God") then
+					State.fx("burnt", at)
+					if now > (warnedAt[player] or 0) then
+						warnedAt[player] = now + 5
+						State.notify("The ground burns! Step out of the fire", "danger", player)
+					end
+				end
+				PlayerSystem.damage(player, fire.Damage * 0.5, nil, nil, nil, "Rook")
+				break
+			end
+		end
+	end
+end
+
+local function startDive(enemy, target)
+	enemy.Dive = { Target = target, GoAt = os.clock() + 0.55 }
+	enemy.Model:SetAttribute("Diving", true)
+	State.fx("rookCry", enemy.Root.Position)
+end
+
+local function stepDive(enemy)
+	local dive, info, at = enemy.Dive, enemy.Stats.Aloft, enemy.Root.Position
+	local now = os.clock()
+	if dive.SitTill then
+		enemy.Humanoid:MoveTo(at)
+		if now >= dive.SitTill then
+			enemy.Dive = nil
+			enemy.Drops = 0
+			enemy.NextDrop = now + 2
+			enemy.Model:SetAttribute("Grounded", false)
+			fly(enemy, info.High, 0.9)
+		end
+		return
+	end
+	if now < dive.GoAt then
+		dive.Spot = spotOf(dive.Target) or dive.Spot
+		enemy.Humanoid:MoveTo(at)
+		Enemies.face(enemy, dive.Spot or at)
+		return
+	elseif not dive.Spot then
+		sitDown(enemy)
+		return
+	end
+	if not dive.EndsAt then
+		dive.EndsAt = now + 1.8
+		enemy.Humanoid.WalkSpeed = info.Dive
+		fly(enemy, info.Low, 0.5)
+	end
+	local way = (dive.Spot - at) * Vector3.new(1, 0, 1)
+	if way.Magnitude > enemy.Stats.Stand + 0.6 and now < dive.EndsAt then
+		enemy.Humanoid:MoveTo(dive.Spot - way.Unit * enemy.Stats.Stand)
+		return
+	end
+	-- It pecks at whoever still stands there
+	enemy.Model:SetAttribute("Attack", (enemy.Model:GetAttribute("Attack") or 0) + 1)
+	sitDown(enemy, enemy.Stats.Windup)
+	task.delay(enemy.Stats.Windup, function()
+		if active[enemy.Model] ~= enemy then
+			return
+		end
+		local from = enemy.Root.Position
+		for _, player in State.alivePlayers() do
+			local spot = State.rootOf(player).Position
+			if State.flatDistance(spot, from) < enemy.Stats.Range and math.abs(spot.Y - from.Y) < 6 then
+				PlayerSystem.damage(player, enemy.Damage, spot, from, 30, causeOf(enemy))
+			end
+		end
+	end)
+end
+
+local function hover(enemy, target)
+	local stats, at, goal = enemy.Stats, enemy.Root.Position, spotOf(target)
+	local info = stats.Aloft
+	local away = (at - goal) * Vector3.new(1, 0, 1)
+	local distance = away.Magnitude
+	local now = os.clock()
+	enemy.NextDrop = enemy.NextDrop or now + 1.2
+	if distance > 0.1 and distance < info.To then
+		look(enemy, -away.Unit)
+	else
+		look(enemy, nil)
+	end
+	if now < enemy.BusyUntil then
+		enemy.Humanoid:MoveTo(at)
+		return
+	end
+	if distance < info.To and now >= enemy.NextDrop and not workspace:Raycast(at, goal - at, sightParams) then
+		if (enemy.Drops or 0) >= info.Drops and target:IsA("Player") then
+			startDive(enemy, target)
+		else
+			dropEmber(enemy, target)
+		end
+		return
+	end
+	enemy.Humanoid.WalkSpeed = enemy.Speed
+	if distance > stats.Stand + 14 or distance < 0.1 then
+		steer(enemy, goal)
+	else -- round and round
+		enemy.Circle = enemy.Circle or (rng:NextNumber() < 0.5 and 1 or -1)
+		enemy.Humanoid:MoveTo(goal + CFrame.Angles(0, enemy.Circle * 0.6, 0) * away.Unit * (stats.Stand + 8))
+	end
+end
+
+-- Gargoyles -----------------------------------------------------------------------------------
+-- Their wings stop blows from the front. When they slam the ground the wings are down for a moment
+
+local function endSlam(enemy)
+	enemy.Slam = nil
+	enemy.Weak = nil
+	enemy.Model:SetAttribute("Open", false)
+end
+
+local function startSlam(enemy)
+	local info, at = enemy.Stats.Slam, enemy.Root.Position
+	local now = os.clock()
+	local slam = { Till = now + info.Windup + info.Open }
+	enemy.Slam = slam
+	enemy.NextSlam = slam.Till + info.Rest
+	enemy.Model:SetAttribute("Guarding", false)
+	enemy.Model:SetAttribute("SlamFor", info.Windup)
+	enemy.Model:SetAttribute("Slam", (enemy.Model:GetAttribute("Slam") or 0) + 1)
+	enemy.Humanoid:MoveTo(at)
+	State.fx("stoneWarn", Items.floorAt(at))
+	task.delay(info.Windup, function()
+		if active[enemy.Model] ~= enemy or enemy.Slam ~= slam then
+			return -- it fell, or something holds it
+		end
+		at = enemy.Root.Position
+		State.fx("stoneSlam", Items.floorAt(at))
+		enemy.Weak = info.Weak
+		enemy.Model:SetAttribute("Open", true)
+		for _, player in State.alivePlayers() do
+			local spot = State.rootOf(player).Position
+			local jumps = spot.Y - Items.floorAt(spot).Y > info.Over
+			if not jumps and State.flatDistance(spot, at) < info.Radius and math.abs(spot.Y - at.Y) < 7 then
+				PlayerSystem.damage(player, enemy.Damage * info.Damage / enemy.Stats.Damage, spot, at, info.Push, causeOf(enemy))
+			end
+		end
+	end)
+end
+
 -- Runs up to the target, then stops at arm's length and fights from there.
 -- It never walks into them, and it steps back when they come too close
 local function fight(enemy, target)
 	local stats = enemy.Stats
+	if stats.Aloft then
+		hover(enemy, target)
+		return
+	end
 	local at, goal = enemy.Root.Position, spotOf(target)
 	local away = Vector3.new(at.X - goal.X, 0, at.Z - goal.Z)
 	local distance = away.Magnitude
 	local far = distance > stats.Stand + 5
@@ -668,8 +904,15 @@ local function fight(enemy, target)
 			spit(enemy, target)
 		end
 		return
 	end
+	if stats.Slam and not blocked and distance < stats.Slam.From and target:IsA("Player") then
+		enemy.NextSlam = enemy.NextSlam or now + 2.2
+		if now >= enemy.BusyUntil and now >= enemy.NextSlam then
+			startSlam(enemy)
+			return
+		end
+	end
 	if far or blocked then
 		look(enemy, nil)
 		enemy.Humanoid.WalkSpeed = enemy.Speed
 		steer(enemy, goal)
@@ -999,9 +1242,9 @@ function Enemies.fillWilds()
 				Enemies.spawn("Goblin", at).Home = spot
 			end
 		end
 	end
-	for kind, wild in { Orc = orcs, Bear = Config.Bears, Boar = Config.Boars, Spider = Config.Spiders } do
+	for kind, wild in { Orc = orcs, Bear = Config.Bears, Boar = Config.Boars, Spider = Config.Spiders, Rook = Config.Rooks, Gargoyle = Config.Gargoyles } do
 		if night >= wild.From then
 			for _ = 1, wild.Count[level] - Enemies.count(kind) do
 				local spot = wildSpot(wild.Inner, kind)
 				if spot then
@@ -1270,9 +1513,9 @@ end
 
 -- A trap closes on the first enemy that steps in it
 function Enemies.spring(position, trap)
 	for model, enemy in active do
-		if State.flatDistance(enemy.Root.Position, position) < trap.Reach then
+		if not enemy.High and State.flatDistance(enemy.Root.Position, position) < trap.Reach then
 			enemy.HeldUntil = os.clock() + trap.HoldSeconds
 			State.fx("hitMetal", position)
 			Enemies.damage(model, trap.Damage)
 			return true
@@ -1284,9 +1527,9 @@ end
 -- Whatever stands in a web can only crawl. Returns how many
 function Enemies.snag(position, web)
 	local held = 0
 	for _, enemy in active do
-		if not enemy.Boss and not enemy.Named and enemy.Kind ~= "Spider" and State.flatDistance(enemy.Root.Position, position) < web.Reach then
+		if not enemy.Boss and not enemy.Named and not enemy.High and enemy.Kind ~= "Spider" and State.flatDistance(enemy.Root.Position, position) < web.Reach then
 			held += 1
 			enemy.CrawlUntil, enemy.CrawlShare = os.clock() + 0.5, web.Share
 			if enemy.Rush then
 				endRush(enemy)
@@ -1314,9 +1557,9 @@ end
 -- Wounds everyone who touches the spikes. Returns how many
 function Enemies.prick(position, spikes)
 	local touched = {}
 	for model, enemy in active do
-		if State.flatDistance(enemy.Root.Position, position) < spikes.Reach then
+		if not enemy.High and State.flatDistance(enemy.Root.Position, position) < spikes.Reach then
 			table.insert(touched, model)
 		end
 	end
 	for _, model in touched do
@@ -1397,10 +1640,34 @@ local function awake(enemy, people)
 	end
 	return false
 end
 
+-- Fire bolts
+function Enemies.burn(model, attacker)
+	local enemy = active[model]
+	if enemy then
+		local now = os.clock()
+		enemy.NextFlame = enemy.BurnUntil and enemy.NextFlame or now + 0.5
+		enemy.BurnUntil = now + Config.FireBolt.Seconds
+		enemy.LastFoe = attacker or enemy.LastFoe
+		model:SetAttribute("Burning", true)
+	end
+end
+
+local function stepFlames(enemy)
+	local now = os.clock()
+	if now >= enemy.BurnUntil then
+		enemy.BurnUntil = nil
+		enemy.Model:SetAttribute("Burning", false)
+	elseif now >= enemy.NextFlame then
+		enemy.NextFlame = now + 0.5
+		Enemies.damage(enemy.Model, Config.FireBolt.Burn * 0.5)
+	end
+end
+
 function Enemies.step()
 	refreshSight()
+	burnGround()
 	local people = {}
 	for _, player in Players:GetPlayers() do
 		local root = State.rootOf(player)
 		if root then
@@ -1413,12 +1680,25 @@ function Enemies.step()
 			Enemies.spawnThieves()
 		end
 	end
 	for model, enemy in active do
+		if enemy.BurnUntil and enemy.Root.Parent then
+			stepFlames(enemy)
+			if not active[model] then
+				continue
+			end
+		end
+		local held = os.clock() < (enemy.HeldUntil or 0)
+		if enemy.Slam and (held or os.clock() >= enemy.Slam.Till) then
+			endSlam(enemy)
+		end
+		if enemy.Stats.Wings then
+			model:SetAttribute("Guarding", model:GetAttribute("Hunting") == true and not enemy.Slam and not held)
+		end
 		if not enemy.Root.Parent or enemy.Root.Position.Y < -40 then
 			active[model] = nil
 			model:Destroy()
-		elseif os.clock() < (enemy.HeldUntil or 0) then
+		elseif held then
 			if enemy.Rush then
 				endRush(enemy)
 			end
 			enemy.Humanoid:MoveTo(enemy.Root.Position)
@@ -1429,8 +1709,12 @@ function Enemies.step()
 				endRush(enemy)
 			else
 				stepRush(enemy)
 			end
+		elseif enemy.Dive then
+			stepDive(enemy)
+		elseif enemy.Slam then
+			enemy.Humanoid:MoveTo(enemy.Root.Position)
 		elseif enemy.Crypt then
 			stepCrypt(enemy)
 		elseif not enemy.Raid and not enemy.Thief and not awake(enemy, people) then
 			if enemy.CrawlUntil then
diff --git a/src/ServerScriptService/Game/Guns.luau b/src/ServerScriptService/Game/Guns.luau
index 18ae165..4a02bbe 100644
--- a/src/ServerScriptService/Game/Guns.luau
+++ b/src/ServerScriptService/Game/Guns.luau
@@ -66,8 +66,12 @@ function Guns.shoot(player, aim)
 	if now < (times[id] or 0) - 0.08 then
 		return
 	end
 	local ammo = "Kit_" .. gun.Ammo
+	local burning = gun.Ammo == "Bolt" and (player:GetAttribute("Kit_FireBolt") or 0) > 0 -- these fly first
+	if burning then
+		ammo = "Kit_FireBolt"
+	end
 	local left = player:GetAttribute(ammo) or 0
 	if left <= 0 then
 		times[id] = now + 0.6
 		State.notify("No " .. Config.AmmoNames[gun.Ammo] .. ". Make some at the Craft Table", "info", player)
@@ -111,15 +115,18 @@ function Guns.shoot(player, aim)
 		local spread = math.rad(gun.Spread or 0)
 		local line = CFrame.lookAt(Vector3.zero, way)
 			* CFrame.Angles(rng:NextNumber(-spread, spread), rng:NextNumber(-spread, spread), 0)
 		local model, distance = firstOnLine(from, line.LookVector, gun.Range)
-		State.fx(gun.Powder and "tracer" or "bolt", muzzle, from + line.LookVector * distance)
+		State.fx(gun.Powder and "tracer" or burning and "fireBolt" or "bolt", muzzle, from + line.LookVector * distance)
 		Structures.shot(from, line.LookVector, distance)
 		if model then
 			hits[model] = (hits[model] or 0) + gun.Damage * (string and string.Damage or 1)
 		end
 	end
 	for model, damage in hits do
+		if burning then
+			Enemies.burn(model, player)
+		end
 		Enemies.damage(model, damage, player, gun.Push)
 	end
 	if gun.Stagger then
 		King.shot(from, way, gun.Range)
```

Config:
409:Config.Embers = { Radius = 4.5, Seconds = 4.5, Damage = 7 } -- ground that a rook set on fire, health per second
410:Config.FireBolt = { Burn = 9, Seconds = 4 } -- health per second
601:	Rook = { Health = 80, Speed = 17, Damage = 18, Range = 6.4, Stand = 4.6, Windup = 0.35, Cooldown = 1.6, Sight = 54, Bar = 3.6, Aloft = { High = 10, Low = 0.9, To = 34, Rest = 2.9, Windup = 0.7, Fall = 0.8, Drops = 3, Dive = 32, Sit = 2.6, Fell = 0.3 } },
603:	Gargoyle = { Health = 190, Speed = 12.5, Damage = 26, Range = 6.8, Stand = 5.2, Windup = 0.6, Cooldown = 2.1, Sight = 40, Wall = 55, Bar = 4.4, Turn = 5, Wings = 0.3, Slam = { From = 9, Rest = 3.6, Windup = 1, Radius = 11, Over = 4.2, Damage = 30, Push = 44, Open = 2.4, Weak = 1.5 } },
