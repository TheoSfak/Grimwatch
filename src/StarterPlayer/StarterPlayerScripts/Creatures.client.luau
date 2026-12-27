-- How creatures walk, attack, flinch and fall. The server only says when, with attributes.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local FLINCH_TIME = 0.25
local FLASH_TIME = 0.18
local FALL_TIME = 0.45
local FADE_START = 0.7
local FADE_TIME = 0.5
local MAX_DIST = 180

local rigs = {}

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function smooth(t)
	return t * t * (3 - 2 * t)
end

local function easeIn(t)
	return t * t
end

local function easeOut(t)
	return 1 - (1 - t) ^ 2
end

local function easeInOut(t)
	return if t < 0.5 then 2 * t * t else 1 - (-2 * t + 2) ^ 2 * 0.5
end

local function clearFlash(rig)
	if rig.Highlight then
		rig.Highlight:Destroy()
		rig.Highlight = nil
	end
end

local function checkDescendant(rig, object)
	if object:IsA("Weld") and object.Name == "Joint" then
		if not rig.Joints[object] then
			local part = object.Part1 or object.Parent
			local name = part and part.Name or ""
			local swing = object:GetAttribute("Swing")
			local base = object.C0
			local rightArm = name == "Arm" and swing ~= nil and (if rig.Kind == "HollowKing" then swing > 0 else swing < 0)
			rig.Joints[object] = {
				Base = base,
				Swing = swing,
				Name = name,
				Front = base.Position.Z < 0,
				Side = if base.Position.X >= 0 then 1 else -1,
				RightArm = rightArm,
			}
		end
	elseif object:IsA("BasePart") or object:IsA("Decal") then
		rig.Fades[object] = true
	elseif object:IsA("Light") then
		rig.Lights[object] = true
		if rig.Dead then
			object.Enabled = false
		end
	elseif object:IsA("BillboardGui") and object.Name == "HealthBar" then
		rig.HealthBar = object
		if rig.Dead then
			object.Enabled = false
		end
	elseif object:IsA("Humanoid") then
		rig.Humanoid = object
	end
end

local function uncheckDescendant(rig, object)
	rig.Joints[object] = nil
	rig.Fades[object] = nil
	rig.Lights[object] = nil
	if rig.HealthBar == object then
		rig.HealthBar = nil
	end
	if rig.Humanoid == object then
		rig.Humanoid = nil
	end
end

local function markDead(rig)
	if rig.Dead then
		return
	end
	rig.Dead = true
	rig.DeadTime = 0
	rig.Attack = nil
	rig.Flinch = nil
	clearFlash(rig)
	for light in rig.Lights do
		light.Enabled = false
	end
	if rig.HealthBar then
		rig.HealthBar.Enabled = false
	end
end

local function addRig(model)
	if rigs[model] then
		return
	end
	local rig = {
		Kind = model.Name,
		Joints = {},
		Fades = {},
		Lights = {},
		Time = math.random() * 6,
		Breath = math.random() * 6,
		FallSide = if math.random(0, 1) == 0 then 1 else -1,
		AttackSide = 1,
		Dead = false,
		DeadTime = 0,
		Flash = 0,
	}
	for _, object in model:GetDescendants() do
		checkDescendant(rig, object)
	end

	rig.Added = model.DescendantAdded:Connect(function(object)
		checkDescendant(rig, object)
	end)
	rig.Removed = model.DescendantRemoving:Connect(function(object)
		uncheckDescendant(rig, object)
	end)
	rig.AttackConn = model:GetAttributeChangedSignal("Attack"):Connect(function()
		if rig.Dead or model:GetAttribute("Dead") then
			return
		end
		local windup = model:GetAttribute("Windup")
		if type(windup) ~= "number" or windup <= 0 then
			windup = 0.4
		end
		rig.AttackSide = -rig.AttackSide
		rig.Attack = {
			Elapsed = 0,
			Windup = windup,
			Recover = if rig.Kind == "HollowKing" then 0.45 elseif rig.Kind == "Orc" then 0.65 else 0.35,
			Side = rig.AttackSide,
		}
	end)
	rig.HurtConn = model:GetAttributeChangedSignal("Hurt"):Connect(function()
		if rig.Dead or model:GetAttribute("Dead") then
			return
		end
		rig.Flinch = {
			Elapsed = 0,
			Dir = model:GetAttribute("HurtFrom"),
		}
		local root = model.PrimaryPart
		local camera = workspace.CurrentCamera
		if root and camera and (root.Position - camera.CFrame.Position).Magnitude < MAX_DIST then
			if not rig.Highlight then
				local highlight = Instance.new("Highlight")
				highlight.OutlineTransparency = 1
				highlight.FillColor = Color3.fromRGB(255, 90, 70)
				highlight.Parent = model
				rig.Highlight = highlight
			end
			rig.Highlight.FillTransparency = 0.35
			rig.Flash = 0
		end
	end)
	rig.DeadConn = model:GetAttributeChangedSignal("Dead"):Connect(function()
		if model:GetAttribute("Dead") then
			markDead(rig)
		end
	end)
	if model:GetAttribute("Dead") then
		markDead(rig)
	end
	rigs[model] = rig
end

local function removeRig(model)
	local rig = rigs[model]
	if rig then
		rig.Added:Disconnect()
		rig.Removed:Disconnect()
		rig.AttackConn:Disconnect()
		rig.HurtConn:Disconnect()
		rig.DeadConn:Disconnect()
		clearFlash(rig)
		rigs[model] = nil
	end
end

-- Computes root-space flinch offset pushing and tipping away from HurtFrom
local function getFlinchOffset(rig, root)
	local flinch = rig.Flinch
	if not flinch then
		return CFrame.identity
	end
	local u = math.clamp(flinch.Elapsed / FLINCH_TIME, 0, 1)
	local k = math.sin((1 - (1 - u) ^ 2) * math.pi)
	local dir = flinch.Dir
	local localDir = if typeof(dir) == "Vector3" and dir.Magnitude > 0.001
		then root.CFrame:VectorToObjectSpace(dir)
		else Vector3.new(0, 0, 1)
	local flat = Vector3.new(localDir.X, 0, localDir.Z)
	local push = if flat.Magnitude > 0.001 then flat.Unit else Vector3.new(0, 0, 1)
	return CFrame.new(push * (0.5 * k)) * CFrame.fromAxisAngle(Vector3.new(push.Z, 0, -push.X), math.rad(12) * k)
end

-- Wolf crouch-then-lunge bounded under 2.2 * size studs
local function wolfAttackPose(attack, size)
	local t = attack.Elapsed
	local w = attack.Windup
	local windSplit = 0.65 * w
	local z, y, pitch, frontLeg, backLeg, blend
	if t <= windSplit then
		local e = smooth(t / windSplit)
		z, y, pitch = 0.6 * size * e, -0.35 * size * e, -0.18 * e
		frontLeg, backLeg, blend = -0.25 * e, 0.25 * e, e
	elseif t <= w then
		local u = (t - windSplit) / (w - windSplit)
		local e = easeOut(u)
		z = lerp(0.6 * size, -1.7 * size, e)
		y = lerp(-0.35 * size, 0, e) + math.sin(u * math.pi) * 0.45 * size
		pitch = lerp(-0.18, -0.12, e) + math.sin(u * math.pi) * 0.3
		frontLeg, backLeg, blend = lerp(-0.25, 0.85, e), lerp(0.25, -0.55, e), 1
	else
		local e = smooth(math.clamp((t - w) / attack.Recover, 0, 1))
		z, y, pitch = lerp(-1.7 * size, 0, e), 0, lerp(-0.12, 0, e)
		frontLeg, backLeg, blend = lerp(0.85, 0, e), lerp(-0.55, 0, e), 1 - e
	end
	return CFrame.new(0, 0, z), CFrame.new(0, y, 0) * CFrame.Angles(pitch, 0, 0), frontLeg, backLeg, blend
end

-- Bear rear around hind feet then slam down with one swiping front leg
local function bearAttackPose(attack, feetY, hindZ)
	local t = attack.Elapsed
	local w = attack.Windup
	local windSplit = 0.72 * w
	local rear, z, raise, splay, swipe, blend
	if t <= windSplit then
		local e = easeInOut(t / windSplit)
		rear, z, raise, splay, swipe, blend = math.rad(35) * e, 0, 0.65 * e, 0.25 * e, 0, e
	elseif t <= w then
		local e = easeIn((t - windSplit) / (w - windSplit))
		rear = lerp(math.rad(35), -math.rad(5), e)
		z, raise, splay, swipe, blend = -0.8 * e, lerp(0.65, -0.2, e), lerp(0.25, 0, e), 1.25 * e, 1
	else
		local e = smooth(math.clamp((t - w) / attack.Recover, 0, 1))
		rear = lerp(-math.rad(5), 0, e)
		z, raise, splay, swipe, blend = lerp(-0.8, 0, e), lerp(-0.2, 0, e), 0, lerp(1.25, 0, e), 1 - e
	end
	local body = CFrame.new(0, 0, z) * CFrame.new(0, feetY, hindZ) * CFrame.Angles(rear, 0, 0) * CFrame.new(0, -feetY, -hindZ)
	return body, rear, raise, splay, swipe, blend
end

-- Raider and King overhead wind-up then forward cleave
local function slashAttackPose(attack, isKing)
	local t = attack.Elapsed
	local w = attack.Windup
	local windSplit = 0.7 * w
	local peakArm = if isKing then 2.7 else 2.5
	local endArm = if isKing then -0.25 else -0.1
	local leanBack = if isKing then 0.22 else 0.18
	local leanFwd = if isKing then -0.35 else -0.30
	local twistBack = if isKing then -0.42 else -0.35
	local twistFwd = if isKing then 0.35 else 0.30
	local stepZ = if isKing then -0.9 else -0.5
	local arm, armZ, lean, twist, z, blend
	if t <= windSplit then
		local e = easeInOut(t / windSplit)
		arm, armZ, lean, twist, z = peakArm * e, 0.25 * e, leanBack * e, twistBack * e, 0
		blend = smooth(math.min(t / (0.25 * w), 1))
	elseif t <= w then
		local e = easeIn((t - windSplit) / (w - windSplit))
		arm, armZ = lerp(peakArm, endArm, e), lerp(0.25, -0.18, e)
		lean, twist, z, blend = lerp(leanBack, leanFwd, e), lerp(twistBack, twistFwd, e), stepZ * e, 1
	else
		local e = smooth(math.clamp((t - w) / attack.Recover, 0, 1))
		arm, armZ = lerp(endArm, 0, e), lerp(-0.18, 0, e)
		lean, twist, z, blend = lerp(leanFwd, 0, e), lerp(twistFwd, 0, e), lerp(stepZ, 0, e), 1 - e
	end
	return CFrame.new(0, 0, z), CFrame.Angles(lean, twist, 0), arm, armZ, blend
end

-- A goblin ducks, then darts in with the blade held out
local function stabAttackPose(attack)
	local t, w = attack.Elapsed, attack.Windup
	local windSplit = 0.6 * w
	if t <= windSplit then
		local e = easeOut(t / windSplit)
		return CFrame.new(0, 0, 0.35 * e), CFrame.new(0, -0.25 * e, 0) * CFrame.Angles(-0.2 * e, -0.5 * e, 0), -0.9 * e, 0.2 * e, e
	elseif t <= w then
		local e = easeIn((t - windSplit) / (w - windSplit))
		return CFrame.new(0, math.sin(e * math.pi) * 0.35, lerp(0.35, -1.5, e)), CFrame.new(0, lerp(-0.25, 0, e), 0) * CFrame.Angles(lerp(-0.2, -0.35, e), lerp(-0.5, 0.5, e), 0), lerp(-0.9, 1.6, e), 0.2 * (1 - e), 1
	end
	local e = smooth(math.clamp((t - w) / attack.Recover, 0, 1))
	return CFrame.new(0, 0, lerp(-1.5, 0, e)), CFrame.Angles(lerp(-0.35, 0, e), lerp(0.5, 0, e), 0), lerp(1.6, 0, e), 0, 1 - e
end

-- An orc lifts the axe with both hands, holds it there for a moment, and brings it all down
local function cleaveAttackPose(attack)
	local t, w = attack.Elapsed, attack.Windup
	local lifted, falls = 0.5 * w, 0.84 * w
	if t <= falls then
		local e = easeInOut(math.min(t / lifted, 1))
		local strain = t > lifted and math.sin(t * 46) * 0.025 or 0
		return CFrame.new(0, 0, 0.5 * e), CFrame.new(0, 0.15 * e, 0) * CFrame.Angles(0.3 * e + strain, 0, strain), 2.9 * e, 0, e
	elseif t <= w then
		local e = easeIn((t - falls) / (w - falls))
		return CFrame.new(0, 0, lerp(0.5, -1.1, e)), CFrame.new(0, lerp(0.15, -0.5, e), 0) * CFrame.Angles(lerp(0.3, -0.6, e), 0, 0), lerp(2.9, 0.5, e), 0, 1
	end
	-- The axe is stuck for a blink
	local e = smooth(math.clamp((t - w - 0.18) / (attack.Recover - 0.18), 0, 1))
	return CFrame.new(0, 0, lerp(-1.1, 0, e)), CFrame.new(0, lerp(-0.5, 0, e), 0) * CFrame.Angles(lerp(-0.6, 0, e), 0, 0), lerp(0.5, 0, e), 0, 1 - e
end

local RAGE_TIME = 1.1

-- What the arms of goblins and orcs do besides walking and striking. Returns angles for one arm, and how much
local function moodPose(rig, model, side)
	if rig.Kind == "Goblin" then
		if (model:GetAttribute("DanceUntil") or 0) > workspace:GetServerTimeNow() then
			return 2.3 + math.sin(os.clock() * 9 + side * 1.6) * 0.6, side * 0.5, 1 -- it has to dance
		elseif model:GetAttribute("Loot") then
			return 2.85 + math.sin(rig.Time * 2) * 0.06, -side * 0.22, 1 -- the loot over its head
		elseif model:GetAttribute("Scared") then
			return 2.6 + math.sin(rig.Time * 2.4 + side) * 0.45, side * 0.35, 1 -- arms in the air
		end
	elseif rig.RageAt and rig.RageAt < RAGE_TIME then
		local blend = smooth(math.clamp(rig.RageAt / 0.15, 0, 1)) * (1 - smooth(math.clamp((rig.RageAt - 0.85) / 0.25, 0, 1)))
		local beat = math.sin(rig.RageAt * 22 + (side > 0 and math.pi or 0))
		return 1.25 + beat * 0.45, -side * (0.75 + beat * 0.2), blend -- fists on the chest
	end
	return 0, 0, 0
end

local function updateRig(rig, model, root, dt)
	local isKing = rig.Kind == "HollowKing"
	local isWolf = rig.Kind == "Wolf" or rig.Kind == "AlphaWolf" or rig.Kind == "RedAlpha"
	local isBear = rig.Kind == "Bear"
	local isQuad = isWolf or isBear
	local isGoblin, isOrc = rig.Kind == "Goblin", rig.Kind == "Orc"
	local feetY = if rig.Humanoid then -(rig.Humanoid.HipHeight + root.Size.Y * 0.5) else -3.2

	if rig.Dead then
		rig.DeadTime += dt
		local fall = easeIn(math.clamp(rig.DeadTime / FALL_TIME, 0, 1))
		local xOff = rig.FallSide * root.Size.X * 0.35
		local allOff = CFrame.new(xOff, feetY, 0) * CFrame.Angles(0, 0, -rig.FallSide * math.pi * 0.5 * fall) * CFrame.new(-xOff, -feetY, 0)
		for joint, info in rig.Joints do
			if joint.Part1 then
				local limp = CFrame.identity
				if info.Name == "Leg" and info.Swing then
					limp = CFrame.Angles(info.Swing * 0.25 * fall, 0, info.Side * 0.15 * fall)
				elseif info.Name == "Arm" then
					limp = CFrame.Angles(0.15 * fall, 0, info.Side * 0.25 * fall)
				end
				joint.C0 = allOff * info.Base * limp
			end
		end
		local fade = math.clamp((rig.DeadTime - FADE_START) / FADE_TIME, 0, 1)
		if fade > 0 then
			for part in rig.Fades do
				part.LocalTransparencyModifier = fade
			end
		end
		return
	end

	local vel = root.AssemblyLinearVelocity
	local speed = Vector2.new(vel.X, vel.Z).Magnitude
	rig.Time += dt * (if isKing then 2.4 elseif isGoblin then math.clamp(speed * 1.15, 0, 19) elseif isOrc then math.clamp(speed * 0.55, 0, 8) else math.clamp(speed * 0.75, 0, 13))
	rig.Breath += dt * 2.2

	if rig.Attack then
		rig.Attack.Elapsed += dt
		if rig.Attack.Elapsed >= rig.Attack.Windup + rig.Attack.Recover then
			rig.Attack = nil
		end
	end
	if rig.Flinch then
		rig.Flinch.Elapsed += dt
		if rig.Flinch.Elapsed >= FLINCH_TIME then
			rig.Flinch = nil
		end
	end

	if model:GetAttribute("Rage") then
		rig.RageAt = (rig.RageAt or 0) + dt
	end

	local move = math.clamp(speed / (if isOrc then 8 else 12), 0, 1)
	local amount = if isKing then 0.35 elseif isGoblin then move * 0.95 elseif isOrc then move * 0.55 else move * 0.75
	local size = root.Size.Z / 3.6
	local breath = math.sin(rig.Breath) * 0.05 * (if isWolf then size else 1) * (1 - move)

	local allOff = getFlinchOffset(rig, root)
	local upperOff = CFrame.identity
	if isQuad then
		local bob = math.sin(rig.Time * 2) * 0.14 * (if isWolf then size else 1) * move
		upperOff = CFrame.new(0, bob + breath, 0) * CFrame.Angles(math.cos(rig.Time) * 0.06 * move, 0, 0)
	elseif isKing then
		allOff = allOff * CFrame.new(0, math.sin(rig.Breath) * 0.18, 0)
	elseif isGoblin then
		-- Bent over and hopping from foot to foot. With loot or in fear it runs upright
		local upright = model:GetAttribute("Loot") or model:GetAttribute("Scared")
		rig.Hunch = lerp(rig.Hunch or 0.3, if upright then 0.05 else 0.3, math.min(dt * 8, 1))
		upperOff = CFrame.new(0, math.abs(math.sin(rig.Time)) * 0.24 * move + breath - rig.Hunch * 0.3, 0)
			* CFrame.Angles(-rig.Hunch - 0.12 * move, math.sin(rig.Time) * 0.16 * move, math.sin(rig.Time) * 0.09 * move)
		if (model:GetAttribute("DanceUntil") or 0) > workspace:GetServerTimeNow() then
			local beat = os.clock() * 9
			upperOff = CFrame.new(0, math.abs(math.sin(beat)) * 0.7, 0) * CFrame.Angles(0, math.sin(beat / 4) * 2.6, math.sin(beat) * 0.22)
		end
	elseif isOrc then
		-- Heavy steps: the weight rolls from one leg to the other
		local rage = if rig.RageAt and rig.RageAt < RAGE_TIME then math.sin(rig.RageAt / RAGE_TIME * math.pi) else 0
		upperOff = CFrame.new(math.sin(rig.Time) * 0.18 * move, math.abs(math.cos(rig.Time)) * 0.2 * move + breath * 1.6, 0)
			* CFrame.Angles(-0.12 * move + 0.28 * rage, math.sin(rig.Time) * 0.12 * move, math.sin(rig.Time) * 0.07 * move)
	elseif rig.Kind == "Wraith" or rig.Kind == "Swarmer" then
		upperOff = CFrame.new(0, math.sin(rig.Breath * (if rig.Kind == "Swarmer" then 2.4 else 1)) * 0.35, 0) * CFrame.Angles(-0.18 * move, 0, math.sin(rig.Breath * 0.7) * 0.06)
	else
		local bob = math.abs(math.sin(rig.Time)) * 0.12 * move
		upperOff = CFrame.new(0, bob + breath, 0) * CFrame.Angles(-0.1 * move, 0, 0)
	end

	local attackBlend = 0
	local frontLeg, backLeg = 0, 0
	local bearRear, bearRaise, bearSplay, bearSwipe = 0, 0, 0, 0
	local armX, armZ = 0, 0
	local swipeSide = rig.Attack and rig.Attack.Side
	if rig.Attack then
		if isWolf then
			local aOff, uOff
			aOff, uOff, frontLeg, backLeg, attackBlend = wolfAttackPose(rig.Attack, size)
			allOff *= aOff
			upperOff *= uOff
		elseif isBear then
			local aOff
			aOff, bearRear, bearRaise, bearSplay, bearSwipe, attackBlend = bearAttackPose(rig.Attack, feetY, root.Size.Z * 0.32)
			allOff *= aOff
		else
			local aOff, uOff
			if isGoblin then
				aOff, uOff, armX, armZ, attackBlend = stabAttackPose(rig.Attack)
			elseif isOrc then
				aOff, uOff, armX, armZ, attackBlend = cleaveAttackPose(rig.Attack)
			else
				aOff, uOff, armX, armZ, attackBlend = slashAttackPose(rig.Attack, isKing)
			end
			allOff *= aOff
			upperOff *= uOff
		end
	end

	for joint, info in rig.Joints do
		if not joint.Part1 then
			continue
		end
		local swing = info.Swing
		local walk = if swing then math.sin(rig.Time) * swing * amount else 0
		local localRot = CFrame.identity
		if isWolf and info.Name == "Leg" and swing then
			local target = if info.Front then frontLeg else backLeg
			localRot = CFrame.Angles(lerp(walk, target, attackBlend), 0, 0)
		elseif isBear and info.Name == "Leg" and swing then
			if info.Front then
				local rx = lerp(walk, bearRaise + (if info.Side == swipeSide then bearSwipe else 0), attackBlend)
				local rz = -info.Side * (bearSplay - (if info.Side == swipeSide then bearSwipe * 0.2 else 0)) * attackBlend
				localRot = CFrame.Angles(rx, 0, rz)
			else
				localRot = CFrame.Angles(lerp(walk, -bearRear * 0.7, attackBlend), 0, 0)
			end
		elseif (info.RightArm or info.Name == "Blade" or info.Name == "Greatsword") and swing then
			local rest = if rig.Kind == "Oathbroken" then walk * 0.25 else walk
			local mood, moodZ, moodBlend = moodPose(rig, model, 1)
			if moodBlend > 0 then
				localRot = CFrame.Angles(lerp(rest, mood, moodBlend), 0, moodZ * moodBlend)
			else
				localRot = CFrame.Angles(lerp(rest, armX, attackBlend), 0, armZ * attackBlend)
			end
		elseif (isGoblin or isOrc) and info.Name == "Arm" then
			local mood, moodZ, moodBlend = moodPose(rig, model, -1)
			if moodBlend > 0 then
				localRot = CFrame.Angles(lerp(walk, mood, moodBlend), 0, moodZ * moodBlend)
			elseif isOrc then
				localRot = CFrame.Angles(lerp(walk, armX, attackBlend), 0, 0.3 * attackBlend)
			else
				localRot = CFrame.Angles(lerp(walk, -0.7, attackBlend), 0, -0.3 * attackBlend)
			end
		elseif info.Name == "head" and (isGoblin or isOrc) then
			-- Looks around while it stands, and up from under its bent back
			localRot = CFrame.Angles(if isGoblin then rig.Hunch * 0.8 else 0.1 * move, math.sin(rig.Breath * 0.45) * 0.45 * (1 - move) * (1 - attackBlend), 0)
		elseif isKing and info.Name == "Arm" and swing then
			localRot = CFrame.Angles(lerp(walk, -armX * 0.15, attackBlend), 0, -0.2 * attackBlend)
		elseif isKing and info.Name == "Cape" and swing then
			localRot = CFrame.Angles(walk - 0.35 * attackBlend, 0, 0)
		elseif info.Name == "Wing" then
			-- Beats all the time, faster when it darts in
			localRot = CFrame.Angles(0, 0, swing * (0.15 + math.sin(rig.Breath * (if rig.Attack then 13 else 8)) * 0.65))
		elseif swing then
			localRot = CFrame.Angles(walk, 0, 0)
		end
		local body = if info.Name == "Leg" then allOff else allOff * upperOff
		joint.C0 = body * info.Base * localRot
	end
end

CollectionService:GetInstanceAddedSignal("Rig"):Connect(addRig)
CollectionService:GetInstanceRemovedSignal("Rig"):Connect(removeRig)
for _, model in CollectionService:GetTagged("Rig") do
	addRig(model)
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local camPos = camera.CFrame.Position
	for model, rig in rigs do
		if rig.Highlight then
			rig.Flash += dt
			if rig.Flash >= FLASH_TIME then
				clearFlash(rig)
			else
				rig.Highlight.FillTransparency = lerp(0.35, 1, rig.Flash / FLASH_TIME)
			end
		end
		local root = model.PrimaryPart
		if root and (root.Position - camPos).Magnitude < MAX_DIST then
			updateRig(rig, model, root, dt)
		end
	end
end)
