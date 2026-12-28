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

local BOAR_HIND_Z = 1.8
local BOAR_SCRAPE_FOR = 0.9
local BOAR_SCRAPE_IN = 0.12
local BOAR_SCRAPE_OUT = 0.15
local BOAR_SCRAPE_PITCH = math.rad(16)
local BOAR_SCRAPE_LEAN = 0.35
local BOAR_SCRAPE_HEAD_PITCH = math.rad(6)
local BOAR_SCRAPE_SHAKE_SPEED = 22
local BOAR_SCRAPE_SHAKE_AMP = 0.12
local BOAR_SCRAPE_BACK_SWING = 0.72
local BOAR_SCRAPE_FWD_PREP = 0.22

local BOAR_CHARGE_IN = 0.18
local BOAR_CHARGE_OUT = 0.22
local BOAR_GALLOP_RATE = 1.35
local BOAR_GALLOP_FRONT = 0.72
local BOAR_GALLOP_BACK = 0.68
local BOAR_GALLOP_BOB = 0.22
local BOAR_GALLOP_ROCK = 0.16
local BOAR_CHARGE_HEAD_PITCH = math.rad(14)
local BOAR_CHARGE_STRETCH = 0.16

local BOAR_DIZZY_IN = 0.22
local BOAR_DIZZY_OUT = 0.25
local BOAR_DIZZY_SWAY_RATE = 0.9
local BOAR_DIZZY_YAW = 0.16
local BOAR_DIZZY_ROLL = 0.14
local BOAR_DIZZY_CIRCLE_R = 0.18
local BOAR_DIZZY_CROUCH = 0.14
local BOAR_DIZZY_SPREAD = 0.32
local BOAR_DIZZY_NOSE_LOW = math.rad(18)
local BOAR_DIZZY_TWITCH = 0.09

local BOAR_ATK_IN = 0.06
local BOAR_ATK_OUT = 0.12
local BOAR_ATK_DRAW_BACK = 0.25
local BOAR_ATK_STEP_FWD = 1.25
local BOAR_ATK_WIND_PITCH = math.rad(24)
local BOAR_ATK_TOSS_PITCH = math.rad(28)
local BOAR_ATK_TOSS_SPLIT = 0.25

local BOAR_WALK_BOB = 0.04
local BOAR_WALK_PITCH = 0.025

local SPIDER_WALK_RATE = 1.45
local SPIDER_WALK_STRIDE = 0.36
local SPIDER_WALK_LIFT = 0.28
local SPIDER_WALK_BOB = 0.045
local SPIDER_BREATH_Y = 0.035
local SPIDER_BREATH_PITCH = 0.025
local SPIDER_TAP_RATE = 0.7
local SPIDER_TAP_WINDOW = 0.45
local SPIDER_TAP_LIFT = 0.14
local SPIDER_TAP_YAW = 0.05

local SPIDER_BACK_Z = 1.2
local SPIDER_SPIT_REAR = 0.55
local SPIDER_SPIT_SETTLE = 0.35
local SPIDER_SPIT_IN = 0.08
local SPIDER_SPIT_OUT = 0.12
local SPIDER_SPIT_PITCH = math.rad(28)
local SPIDER_SPIT_JERK_PITCH = math.rad(-8)
local SPIDER_SPIT_JERK_Z = -0.6
local SPIDER_SPIT_JERK_SPLIT = 0.25

local SPIDER_ATK_IN = 0.05
local SPIDER_ATK_OUT = 0.12
local SPIDER_ATK_DRAW_Z = 0.6
local SPIDER_ATK_LEAP_Z = -1.6
local SPIDER_ATK_CROUCH = -0.32
local SPIDER_ATK_ARC_Y = 0.35
local SPIDER_ATK_LEAP_SPLIT = 0.3

local SPIDER_CAUGHT_IN = 0.14
local SPIDER_CAUGHT_OUT = 0.18
local SPIDER_CAUGHT_CROUCH = -0.12
local SPIDER_CAUGHT_LIFT = 0.28
local SPIDER_CAUGHT_TUCK = 0.16
local SPIDER_CAUGHT_TREMBLE = 0.055

local function stepCounter(rig, model, attr, valKey, ageKey, dt)
	local val = model:GetAttribute(attr)
	if val == nil then
		val = 0
	end
	local prev = rig[valKey]
	if prev == nil then
		rig[valKey] = val
		return nil
	end
	if val ~= prev then
		rig[valKey] = val
		rig[ageKey] = 0
	elseif rig[ageKey] ~= nil then
		rig[ageKey] += dt
	end
	return rig[ageKey]
end

local function boarPose(rig, model, dt, move, feetY)
	local dizzy = model:GetAttribute("Dizzy") == true
	local charging = model:GetAttribute("Charging") == true and not dizzy
	local scrapeFor = model:GetAttribute("ScrapeFor") or BOAR_SCRAPE_FOR
	if scrapeFor <= 0 then
		scrapeFor = BOAR_SCRAPE_FOR
	end
	local scrapeAge = stepCounter(rig, model, "Scrape", "BoarScrapeVal", "BoarScrapeAge", dt)
	if scrapeAge == 0 then
		rig.BoarScrapeSide = (rig.BoarScrapeSide == 1) and -1 or 1
	end
	local scrapeActive = scrapeAge ~= nil and scrapeAge < scrapeFor and not dizzy and not charging

	local scrapeW = math.clamp((rig.BoarScrapeBlend or 0) + (scrapeActive and dt / BOAR_SCRAPE_IN or -dt / BOAR_SCRAPE_OUT), 0, 1)
	local chargeW = math.clamp((rig.BoarChargeBlend or 0) + (charging and dt / BOAR_CHARGE_IN or -dt / BOAR_CHARGE_OUT), 0, 1)
	local dizzyW = math.clamp((rig.BoarDizzyBlend or 0) + (dizzy and dt / BOAR_DIZZY_IN or -dt / BOAR_DIZZY_OUT), 0, 1)
	local atk = rig.Attack
	local atkActive = atk ~= nil and atk.Elapsed < atk.Windup + atk.Recover
	local atkW = math.clamp((rig.BoarAtkBlend or 0) + (atkActive and dt / BOAR_ATK_IN or -dt / BOAR_ATK_OUT), 0, 1)
	rig.BoarScrapeBlend = scrapeW
	rig.BoarChargeBlend = chargeW
	rig.BoarDizzyBlend = dizzyW
	rig.BoarAtkBlend = atkW

	local scrapeS = smooth(scrapeW)
	local chargeS = smooth(chargeW)
	local dizzyS = smooth(dizzyW)
	local atkS = smooth(atkW)

	-- Scrape around hind feet and hoof pawing
	local scrapeAll = CFrame.identity
	local scrapeUpper = CFrame.identity
	local scrapeFront = 0.25
	local scrapeBack = 0.22
	local scrapeSide = 0
	local scrapeLeg = 0
	if scrapeS > 0.001 then
		local t = scrapeAge or 0
		local u = math.clamp(t / scrapeFor, 0, 1)
		scrapeAll = CFrame.new(0, feetY, BOAR_HIND_Z) * CFrame.Angles(-BOAR_SCRAPE_PITCH * scrapeS, 0, 0) * CFrame.new(0, -feetY, -BOAR_HIND_Z) * CFrame.new(0, 0, BOAR_SCRAPE_LEAN * scrapeS)
		local shake = math.sin(t * BOAR_SCRAPE_SHAKE_SPEED) * BOAR_SCRAPE_SHAKE_AMP * scrapeS
		scrapeUpper = CFrame.Angles(-BOAR_SCRAPE_HEAD_PITCH * scrapeS, shake, shake * 0.6)
		local wave = 0.5 - 0.5 * math.cos(u * math.pi * 6)
		scrapeLeg = (-BOAR_SCRAPE_BACK_SWING * wave + BOAR_SCRAPE_FWD_PREP * math.sin(u * math.pi * 6)) * scrapeS
		scrapeSide = rig.BoarScrapeSide or 1
	end

	-- Fast bounding gallop while charging
	local gp = rig.Time * BOAR_GALLOP_RATE
	local gs = math.sin(gp)
	local chargeFront = gs * BOAR_GALLOP_FRONT
	local chargeBack = -gs * BOAR_GALLOP_BACK
	local chargeAllY = (BOAR_GALLOP_BOB * 0.5 + math.cos(gp) * BOAR_GALLOP_BOB) * chargeS
	local chargeAllPitch = gs * BOAR_GALLOP_ROCK * chargeS

	-- Dizzy circular sway and sporadic head twitch
	local dp = rig.Breath * BOAR_DIZZY_SWAY_RATE
	local twitch = (math.max(0, math.sin(dp * 2.9)) ^ 6) * math.sin(dp * 23) * BOAR_DIZZY_TWITCH
	local dizzyX = math.sin(dp) * BOAR_DIZZY_CIRCLE_R * dizzyS
	local dizzyZ = math.cos(dp) * BOAR_DIZZY_CIRCLE_R * 0.7 * dizzyS
	local dizzyY = -BOAR_DIZZY_CROUCH * dizzyS
	local dizzyYaw = math.sin(dp) * BOAR_DIZZY_YAW * dizzyS
	local dizzyRoll = math.cos(dp) * BOAR_DIZZY_ROLL * dizzyS

	-- Attack tusk toss with bounded forward step
	local atkZ, atkY, atkHeadPitch, atkHeadZ, atkHeadY, atkHeadYaw = 0, 0, 0, 0, 0, 0
	local atkFront, atkBack = 0, 0
	if atk ~= nil and atkS > 0.001 then
		local side = atk.Side or 0
		if atk.Elapsed < atk.Windup then
			local w = easeInOut(math.clamp(atk.Elapsed / math.max(atk.Windup, 0.001), 0, 1))
			atkZ = BOAR_ATK_DRAW_BACK * w
			atkHeadPitch = -BOAR_ATK_WIND_PITCH * w
			atkHeadZ = 0.35 * w
			atkHeadY = -0.12 * w
			atkHeadYaw = -0.14 * side * w
			atkFront = -0.2 * w
			atkBack = 0.15 * w
		else
			local u = math.clamp((atk.Elapsed - atk.Windup) / math.max(atk.Recover, 0.001), 0, 1)
			if u <= BOAR_ATK_TOSS_SPLIT then
				local s = easeOut(u / BOAR_ATK_TOSS_SPLIT)
				atkZ = lerp(BOAR_ATK_DRAW_BACK, -BOAR_ATK_STEP_FWD, s)
				atkY = math.sin(s * math.pi) * 0.12
				atkHeadPitch = lerp(-BOAR_ATK_WIND_PITCH, BOAR_ATK_TOSS_PITCH, s)
				atkHeadZ = lerp(0.35, -0.35, s)
				atkHeadY = lerp(-0.12, 0.25, s)
				atkHeadYaw = lerp(-0.14 * side, 0.12 * side, s)
				atkFront = lerp(-0.2, 0.55, s)
				atkBack = lerp(0.15, -0.35, s)
			else
				local s = easeInOut((u - BOAR_ATK_TOSS_SPLIT) / (1 - BOAR_ATK_TOSS_SPLIT))
				atkZ = lerp(-BOAR_ATK_STEP_FWD, 0, s)
				atkHeadPitch = lerp(BOAR_ATK_TOSS_PITCH, 0, s)
				atkHeadZ = lerp(-0.35, 0, s)
				atkHeadY = lerp(0.25, 0, s)
				atkHeadYaw = lerp(0.12 * side, 0, s)
				atkFront = lerp(0.55, 0, s)
				atkBack = lerp(-0.35, 0, s)
			end
		end
	end

	local totalS = scrapeS + chargeS + dizzyS + atkS
	local idleWeight = math.max(0, 1 - math.min(1, totalS))
	local walkBobY = math.sin(rig.Time * 2) * BOAR_WALK_BOB * move * idleWeight
	local walkBobPitch = math.cos(rig.Time * 2) * BOAR_WALK_PITCH * move * idleWeight

	local allOff = scrapeAll * CFrame.new(dizzyX, chargeAllY + dizzyY + atkY * atkS, dizzyZ + atkZ * atkS) * CFrame.Angles(chargeAllPitch, dizzyYaw, dizzyRoll)
	local upperOff = scrapeUpper * CFrame.new(0, walkBobY + atkHeadY * atkS, -BOAR_CHARGE_STRETCH * chargeS + atkHeadZ * atkS) * CFrame.Angles(walkBobPitch - BOAR_CHARGE_HEAD_PITCH * chargeS + (-BOAR_DIZZY_NOSE_LOW + twitch * 0.5) * dizzyS + atkHeadPitch * atkS, (twitch * dizzyS) + atkHeadYaw * atkS, twitch * 0.7 * dizzyS)

	local frontLeg, backLeg, blend = 0, 0, 0
	if totalS > 0.0001 then
		frontLeg = (scrapeFront * scrapeS + chargeFront * chargeS + BOAR_DIZZY_SPREAD * dizzyS + atkFront * atkS) / totalS
		backLeg = (scrapeBack * scrapeS + chargeBack * chargeS - BOAR_DIZZY_SPREAD * dizzyS + atkBack * atkS) / totalS
		blend = math.min(1, totalS)
	end

	return allOff, upperOff, frontLeg, backLeg, blend, scrapeSide, scrapeLeg
end

local function spiderPose(rig, model, root, dt, move, feetY)
	local spitTotal = SPIDER_SPIT_REAR + SPIDER_SPIT_SETTLE
	local spitAge = stepCounter(rig, model, "Spit", "SpiderSpitVal", "SpiderSpitAge", dt)
	local spitActive = spitAge ~= nil and spitAge < spitTotal
	local spitW = math.clamp((rig.SpiderSpitBlend or 0) + (spitActive and dt / SPIDER_SPIT_IN or -dt / SPIDER_SPIT_OUT), 0, 1)

	local atk = rig.Attack
	local atkActive = atk ~= nil and atk.Elapsed < atk.Windup + atk.Recover
	local atkW = math.clamp((rig.SpiderAtkBlend or 0) + (atkActive and dt / SPIDER_ATK_IN or -dt / SPIDER_ATK_OUT), 0, 1)

	local caught = model:GetAttribute("Caught") == true
	local caughtW = math.clamp((rig.SpiderCaughtBlend or 0) + (caught and dt / SPIDER_CAUGHT_IN or -dt / SPIDER_CAUGHT_OUT), 0, 1)

	rig.SpiderSpitBlend = spitW
	rig.SpiderAtkBlend = atkW
	rig.SpiderCaughtBlend = caughtW

	local spitS = smooth(spitW)
	local atkS = smooth(atkW)
	local caughtS = smooth(caughtW)

	-- Rear up around back legs then snap forward to spit
	local spitPitch, spitZ = 0, 0
	local spitFrontFwd, spitFrontLift, spitMidFwd, spitMidLift = 0, 0, 0, 0
	if spitS > 0.001 then
		local t = spitAge or 0
		if t < SPIDER_SPIT_REAR then
			local u = easeInOut(math.clamp(t / SPIDER_SPIT_REAR, 0, 1))
			spitPitch = SPIDER_SPIT_PITCH * u
			spitFrontFwd = 0.35 * u
			spitFrontLift = 0.72 * u
			spitMidFwd = -0.05 * u
			spitMidLift = 0.52 * u
		elseif t < spitTotal then
			local v = math.clamp((t - SPIDER_SPIT_REAR) / SPIDER_SPIT_SETTLE, 0, 1)
			if v <= SPIDER_SPIT_JERK_SPLIT then
				local s = easeOut(v / SPIDER_SPIT_JERK_SPLIT)
				spitPitch = lerp(SPIDER_SPIT_PITCH, SPIDER_SPIT_JERK_PITCH, s)
				spitZ = lerp(0, SPIDER_SPIT_JERK_Z, s)
				spitFrontFwd = lerp(0.35, 0.55, s)
				spitFrontLift = lerp(0.72, 0.12, s)
				spitMidFwd = lerp(-0.05, 0.12, s)
				spitMidLift = lerp(0.52, 0.08, s)
			else
				local s = easeInOut((v - SPIDER_SPIT_JERK_SPLIT) / (1 - SPIDER_SPIT_JERK_SPLIT))
				spitPitch = lerp(SPIDER_SPIT_JERK_PITCH, 0, s)
				spitZ = lerp(SPIDER_SPIT_JERK_Z, 0, s)
				spitFrontFwd = lerp(0.55, 0, s)
				spitFrontLift = lerp(0.12, 0, s)
				spitMidFwd = lerp(0.12, 0, s)
				spitMidLift = lerp(0.08, 0, s)
			end
		end
	end
	rig.SpiderSpitS = spitS
	rig.SpiderSpitFrontFwd = spitFrontFwd * spitS
	rig.SpiderSpitFrontLift = spitFrontLift * spitS
	rig.SpiderSpitMidFwd = spitMidFwd * spitS
	rig.SpiderSpitMidLift = spitMidLift * spitS

	-- Crouch draw-back wind-up then 1.6 stud leap and stab
	local atkZ, atkY, atkPitch = 0, 0, 0
	local atkFrontFwd, atkFrontLift, atkOtherFwd, atkOtherLift = 0, 0, 0, 0
	if atk ~= nil and atkS > 0.001 then
		if atk.Elapsed < atk.Windup then
			local w = easeInOut(math.clamp(atk.Elapsed / math.max(atk.Windup, 0.001), 0, 1))
			atkZ = SPIDER_ATK_DRAW_Z * w
			atkY = SPIDER_ATK_CROUCH * w
			atkPitch = 0.16 * w
			atkFrontFwd = 0.25 * w
			atkFrontLift = 0.85 * w
			atkOtherFwd = -0.15 * w
			atkOtherLift = 0.18 * w
		else
			local u = math.clamp((atk.Elapsed - atk.Windup) / math.max(atk.Recover, 0.001), 0, 1)
			if u <= SPIDER_ATK_LEAP_SPLIT then
				local s = easeOut(u / SPIDER_ATK_LEAP_SPLIT)
				atkZ = lerp(SPIDER_ATK_DRAW_Z, SPIDER_ATK_LEAP_Z, s)
				atkY = lerp(SPIDER_ATK_CROUCH, 0, s) + math.sin(s * math.pi) * SPIDER_ATK_ARC_Y
				atkPitch = lerp(0.16, -0.16, s)
				atkFrontFwd = lerp(0.25, 0.65, s)
				atkFrontLift = lerp(0.85, -0.45, s)
				atkOtherFwd = lerp(-0.15, -0.35, s)
				atkOtherLift = lerp(0.18, 0, s)
			else
				local s = easeInOut((u - SPIDER_ATK_LEAP_SPLIT) / (1 - SPIDER_ATK_LEAP_SPLIT))
				atkZ = lerp(SPIDER_ATK_LEAP_Z, 0, s)
				atkPitch = lerp(-0.16, 0, s)
				atkFrontFwd = lerp(0.65, 0, s)
				atkFrontLift = lerp(-0.45, 0, s)
				atkOtherFwd = lerp(-0.35, 0, s)
			end
		end
	end
	rig.SpiderAtkS = atkS
	rig.SpiderAtkFrontFwd = atkFrontFwd * atkS
	rig.SpiderAtkFrontLift = atkFrontLift * atkS
	rig.SpiderAtkOtherFwd = atkOtherFwd * atkS
	rig.SpiderAtkOtherLift = atkOtherLift * atkS
	rig.SpiderCaughtS = caughtS

	local walkY = math.abs(math.sin(rig.Time * SPIDER_WALK_RATE)) * SPIDER_WALK_BOB * move * (1 - caughtS)
	local caughtX = math.sin(rig.Breath * 21) * 0.04 * caughtS
	local caughtRoll = math.cos(rig.Breath * 25) * 0.05 * caughtS

	local spitPivot = CFrame.new(0, feetY, SPIDER_BACK_Z) * CFrame.Angles(spitPitch * spitS, 0, 0) * CFrame.new(0, -feetY, -SPIDER_BACK_Z) * CFrame.new(0, 0, spitZ * spitS)
	local allOff = spitPivot * CFrame.new(caughtX, walkY + atkY * atkS + SPIDER_CAUGHT_CROUCH * caughtS, atkZ * atkS) * CFrame.Angles(atkPitch * atkS, 0, caughtRoll)

	local breathWeight = math.max(0, 1 - math.min(1, spitS + atkS))
	local upperOff = CFrame.new(0, math.sin(rig.Breath) * SPIDER_BREATH_Y * breathWeight, 0) * CFrame.Angles(math.cos(rig.Breath) * SPIDER_BREATH_PITCH * breathWeight, 0, 0)
	return allOff, upperOff
end

local function spiderLeg(rig, info, index, move)
	local spitS = rig.SpiderSpitS or 0
	local atkS = rig.SpiderAtkS or 0
	local caughtS = rig.SpiderCaughtS or 0
	local actionWeight = math.min(1, spitS + atkS + caughtS)
	local locoWeight = math.max(0, 1 - actionWeight)

	-- Alternating tetrapod gait: L1 R2 L3 R4 against R1 L2 R3 L4
	local group = (index + (info.Side > 0 and 1 or 0)) % 2
	local phase = rig.Time * SPIDER_WALK_RATE + group * math.pi
	local walkFwd = -math.cos(phase) * SPIDER_WALK_STRIDE * move
	local walkLift = math.max(0, math.sin(phase)) * SPIDER_WALK_LIFT * move

	-- Single-leg nervous taps when standing
	local tapFwd, tapLift = 0, 0
	local idleWeight = math.clamp(1 - move * 3, 0, 1) * locoWeight
	if idleWeight > 0.001 then
		local legId = (index - 1) * 2 + (info.Side > 0 and 1 or 0)
		local slotTick = rig.Breath * SPIDER_TAP_RATE
		local slot = math.floor(slotTick)
		local frac = slotTick - slot
		if legId == (slot * 5 + 3) % 8 and frac < SPIDER_TAP_WINDOW then
			local u = frac / SPIDER_TAP_WINDOW
			local tap = (math.sin(u * math.pi) ^ 2) * (0.5 - 0.5 * math.cos(u * math.pi * 4))
			tapLift = tap * SPIDER_TAP_LIFT
			tapFwd = math.sin(u * math.pi * 2) * SPIDER_TAP_YAW
		end
	end

	local fwd = (walkFwd * locoWeight) + (tapFwd * idleWeight)
	local lift = (walkLift * locoWeight) + (tapLift * idleWeight)

	if index == 1 then
		fwd += rig.SpiderSpitFrontFwd or 0
		lift += rig.SpiderSpitFrontLift or 0
		fwd += rig.SpiderAtkFrontFwd or 0
		lift += rig.SpiderAtkFrontLift or 0
	elseif index == 2 then
		fwd += rig.SpiderSpitMidFwd or 0
		lift += rig.SpiderSpitMidLift or 0
		fwd += rig.SpiderAtkOtherFwd or 0
		lift += rig.SpiderAtkOtherLift or 0
	else
		fwd += rig.SpiderAtkOtherFwd or 0
		lift += rig.SpiderAtkOtherLift or 0
	end

	if caughtS > 0.001 then
		local tuckSign = (index <= 2) and -1 or 1
		local tuckFactor = (index == 1 or index == 4) and 1 or 0.5
		local tremble = math.sin(rig.Breath * 23 + index * 1.7 + info.Side * 2.1) * SPIDER_CAUGHT_TREMBLE
		fwd += (tuckSign * tuckFactor * SPIDER_CAUGHT_TUCK + tremble) * caughtS
		lift += (SPIDER_CAUGHT_LIFT + tremble * 0.8) * caughtS
	end

	return CFrame.Angles(0, info.Side * fwd, info.Side * lift)
end

-- The rook and the gargoyle
-- In a function of their own: a script holds at most 200 local names
local rookPose, rookWing, gargoylePose, gargoyleWing = (function()
	local ROOK_FLY_HZ = 2.2
	local ROOK_FLY_MOVE_HZ = 1.4
	local ROOK_FLY_LIFT_MID = 0.18
	local ROOK_FLY_LIFT_AMP = 0.58
	local ROOK_FLY_SWEEP_AMP = 0.16
	local ROOK_FLY_TILT_AMP = 0.22
	local ROOK_FLY_BOB_Y = 0.35
	local ROOK_MOVE_PITCH = math.rad(14)
	local ROOK_SWAY_ROLL = math.rad(4)
	local ROOK_SWAY_YAW = math.rad(3)
	local ROOK_SWAY_X = 0.12
	local ROOK_BREATH_Y = 0.06
	local ROOK_BREATH_PITCH = math.rad(2)
	local ROOK_MOVE_BLEND = 0.18
	local ROOK_EMBER_WINDUP = 0.7
	local ROOK_EMBER_SETTLE = 0.35
	local ROOK_EMBER_PITCH = math.rad(30)
	local ROOK_EMBER_PECK_PITCH = math.rad(22)
	local ROOK_EMBER_WING_HIGH = 0.9
	local ROOK_EMBER_WING_DOWN = -0.75
	local ROOK_EMBER_TREMOR = 0.035
	local ROOK_EMBER_BLEND = 0.14
	local ROOK_DIVE_PITCH = math.rad(38)
	local ROOK_DIVE_SWEEP = -1.08
	local ROOK_DIVE_LIFT = 0.12
	local ROOK_DIVE_TILT = -0.28
	local ROOK_DIVE_SHAKE = 0.03
	local ROOK_DIVE_BLEND = 0.18
	local ROOK_GROUND_DROP = -0.3
	local ROOK_GROUND_HEAD_PITCH = math.rad(16)
	local ROOK_GROUND_LIFT = -0.58
	local ROOK_GROUND_SWEEP = -0.38
	local ROOK_GROUND_HEAVE_RATE = 2.7
	local ROOK_GROUND_HEAVE_Y = 0.13
	local ROOK_GROUND_HEAVE_PITCH = math.rad(4)
	local ROOK_GROUND_FLAP_PERIOD = 3.6
	local ROOK_GROUND_FLAP_DUR = 0.55
	local ROOK_GROUND_FLAP_AMP = 0.28
	local ROOK_GROUND_BLEND = 0.25
	local ROOK_ATK_BACK_Z = 0.55
	local ROOK_ATK_BACK_Y = 0.2
	local ROOK_ATK_BACK_PITCH = math.rad(14)
	local ROOK_ATK_PECK_Z = -1.4
	local ROOK_ATK_PECK_Y = -0.35
	local ROOK_ATK_PECK_PITCH = math.rad(30)
	local ROOK_ATK_PECK_PEAK = 0.26
	local ROOK_ATK_FLARE_LIFT = 0.55
	local ROOK_ATK_FLARE_SWEEP = 0.35
	local ROOK_ATK_BLEND = 0.12

	local GARG_WALK_FREQ = 0.85
	local GARG_WALK_HOP_FRAC = 0.55
	local GARG_WALK_THUD_FRAC = 0.23
	local GARG_WALK_LIFT = 0.45
	local GARG_WALK_THUD_Y = -0.18
	local GARG_WALK_PITCH = math.rad(7)
	local GARG_WALK_ROLL = math.rad(3.5)
	local GARG_WALK_PIVOT_Z = 0.9
	local GARG_MOVE_BLEND = 0.18
	local GARG_BREATH_RATE = 0.75
	local GARG_BREATH_Y = 0.04
	local GARG_BREATH_PITCH = math.rad(1.5)
	local GARG_GUARD_SWEEP = 1.9
	local GARG_GUARD_LIFT = 0.08
	local GARG_GUARD_TILT = 1.15
	local GARG_GUARD_Y = -0.15
	local GARG_GUARD_PITCH = math.rad(10)
	local GARG_GUARD_BLEND = 0.22
	local GARG_BACK_FEET_Z = 1.4
	local GARG_SLAM_PITCH = math.rad(38)
	local GARG_SLAM_HOLD = 0.2
	local GARG_SLAM_CRASH = 0.12
	local GARG_SLAM_SETTLE = 0.3
	local GARG_SLAM_LOW_Y = -0.3
	local GARG_SLAM_NOSE_PITCH = math.rad(8)
	local GARG_SLAM_WING_LIFT = 0.95
	local GARG_SLAM_WING_SWEEP = -0.12
	local GARG_SLAM_TREMOR = 0.03
	local GARG_SLAM_BLEND = 0.14
	local GARG_OPEN_Y = -0.35
	local GARG_OPEN_PITCH = math.rad(12)
	local GARG_OPEN_ROLL = math.rad(5)
	local GARG_OPEN_LIFT = -0.52
	local GARG_OPEN_SWEEP = -0.15
	local GARG_OPEN_TILT = -0.25
	local GARG_OPEN_BREATH_Y = 0.1
	local GARG_OPEN_BREATH_PITCH = math.rad(4)
	local GARG_OPEN_BLEND = 0.22
	local GARG_ATK_BACK_Z = 0.65
	local GARG_ATK_BACK_Y = -0.3
	local GARG_ATK_BACK_PITCH = math.rad(18)
	local GARG_ATK_THRUST_Z = -1.5
	local GARG_ATK_THRUST_Y = 0.18
	local GARG_ATK_THRUST_PITCH = math.rad(22)
	local GARG_ATK_PEAK = 0.22
	local GARG_ATK_WING_LIFT = 0.35
	local GARG_ATK_WING_SWEEP = -0.45
	local GARG_ATK_BLEND = 0.12

	local function rookPose(rig, model, dt, move)
		local clock = (rig.RookClock or 0) + dt
		rig.RookClock = clock

		local prevMove = rig.RookMove or 0
		local curMove = prevMove + math.clamp(move - prevMove, -dt / ROOK_MOVE_BLEND, dt / ROOK_MOVE_BLEND)
		rig.RookMove = curMove

		local diveTarget = model:GetAttribute("Diving") and 1 or 0
		rig.RookDive = math.clamp((rig.RookDive or 0) + (diveTarget > 0.5 and 1 or -1) * (dt / ROOK_DIVE_BLEND), 0, 1)
		local dive = smooth(rig.RookDive)

		local groundTarget = model:GetAttribute("Grounded") and 1 or 0
		rig.RookGround = math.clamp((rig.RookGround or 0) + (groundTarget > 0.5 and 1 or -1) * (dt / ROOK_GROUND_BLEND), 0, 1)
		local ground = smooth(rig.RookGround)

		local emberAge = stepCounter(rig, model, "Ember", "RookEmberVal", "RookEmberAge", dt)
		local emberActive = emberAge ~= nil and emberAge < ROOK_EMBER_WINDUP + ROOK_EMBER_SETTLE
		rig.RookEmber = math.clamp((rig.RookEmber or 0) + (emberActive and 1 or -1) * (dt / ROOK_EMBER_BLEND), 0, 1)
		local ember = smooth(rig.RookEmber)

		local atk = rig.Attack
		rig.RookAtk = math.clamp((rig.RookAtk or 0) + (atk ~= nil and 1 or -1) * (dt / ROOK_ATK_BLEND), 0, 1)
		local atkW = smooth(rig.RookAtk)

		-- Flying wing beat and lazy sway
		local flapPhase = (rig.RookFlapPhase or 0) + dt * 2 * math.pi * (ROOK_FLY_HZ + ROOK_FLY_MOVE_HZ * curMove)
		rig.RookFlapPhase = flapPhase
		local flapSin = math.sin(flapPhase)
		local flapCos = math.cos(flapPhase)

		local flyLift = ROOK_FLY_LIFT_MID + ROOK_FLY_LIFT_AMP * flapSin
		local flySweep = -ROOK_FLY_SWEEP_AMP * flapCos
		local flyTilt = ROOK_FLY_TILT_AMP * flapCos
		local flyY = -ROOK_FLY_BOB_Y * math.sin(flapPhase - 0.35)
		local flyPitch = -ROOK_MOVE_PITCH * curMove
		local flyRoll = ROOK_SWAY_ROLL * math.sin(rig.Breath * 0.45)
		local flyYaw = ROOK_SWAY_YAW * math.sin(rig.Breath * 0.32)
		local flyX = ROOK_SWAY_X * math.sin(rig.Breath * 0.45)

		-- Grounded exhaustion, fast heave, and occasional weak flap
		local pant = math.sin(rig.Breath * ROOK_GROUND_HEAVE_RATE)
		local flapMod = clock % ROOK_GROUND_FLAP_PERIOD
		local weakFlap = 0
		if flapMod < ROOK_GROUND_FLAP_DUR then
			weakFlap = math.sin(math.pi * (flapMod / ROOK_GROUND_FLAP_DUR)) ^ 2
		end
		local grdLift = ROOK_GROUND_LIFT + 0.05 * pant + ROOK_GROUND_FLAP_AMP * weakFlap
		local grdSweep = ROOK_GROUND_SWEEP + 0.1 * weakFlap
		local grdTilt = -0.15 + 0.12 * weakFlap

		-- Diving tuck and tremor
		local diveShakeA = math.sin(clock * 38) * ROOK_DIVE_SHAKE
		local diveShakeB = math.cos(clock * 43) * ROOK_DIVE_SHAKE
		local divePitch = -ROOK_DIVE_PITCH + diveShakeA * 0.5
		local diveLift = ROOK_DIVE_LIFT + diveShakeA

		-- Ember rear-up and downward coal drop
		local embX, embY, embZ, embPitch, embLift, embSweep, embTilt = 0, 0, 0, 0, 0, 0, 0
		if emberAge ~= nil and emberAge < ROOK_EMBER_WINDUP + ROOK_EMBER_SETTLE then
			if emberAge < ROOK_EMBER_WINDUP then
				local u = easeOut(math.clamp(emberAge / ROOK_EMBER_WINDUP, 0, 1))
				local trem = math.clamp((emberAge - 0.15) / (ROOK_EMBER_WINDUP - 0.15), 0, 1)
				local shake = math.sin(clock * 46) * ROOK_EMBER_TREMOR * trem
				embPitch = ROOK_EMBER_PITCH * u + shake
				embY = 0.4 * u
				embZ = 0.25 * u
				embLift = ROOK_EMBER_WING_HIGH * u + shake * 1.5
				embSweep = -0.1 * u
				embTilt = 0.2 * u
			else
				local u = math.clamp((emberAge - ROOK_EMBER_WINDUP) / ROOK_EMBER_SETTLE, 0, 1)
				local s = easeOut(math.clamp(u / 0.25, 0, 1))
				local d = 1 - easeInOut(math.clamp((u - 0.25) / 0.75, 0, 1))
				embPitch = lerp(ROOK_EMBER_PITCH, -ROOK_EMBER_PECK_PITCH, s) * d
				embY = lerp(0.4, -0.45, s) * d
				embZ = lerp(0.25, -0.65, s) * d
				embLift = lerp(ROOK_EMBER_WING_HIGH, ROOK_EMBER_WING_DOWN, s) * d
				embSweep = lerp(-0.1, 0.25, s) * d
				embTilt = lerp(0.2, -0.25, s) * d
			end
		end

		-- Ground peck attack
		if atk ~= nil then
			local windup = math.max(atk.Windup, 0.001)
			local recover = math.max(atk.Recover, 0.001)
			if atk.Elapsed < windup then
				local t = easeInOut(math.clamp(atk.Elapsed / windup, 0, 1))
				rig.RookAtkZ = ROOK_ATK_BACK_Z * t
				rig.RookAtkY = ROOK_ATK_BACK_Y * t
				rig.RookAtkPitch = ROOK_ATK_BACK_PITCH * t
				rig.RookAtkLift = 0.2 * t
				rig.RookAtkSweep = -0.25 * t
			else
				local r = math.clamp((atk.Elapsed - windup) / recover, 0, 1)
				local s = easeOut(math.clamp(r / ROOK_ATK_PECK_PEAK, 0, 1))
				local d = 1 - easeInOut(math.clamp((r - ROOK_ATK_PECK_PEAK) / (1 - ROOK_ATK_PECK_PEAK), 0, 1))
				rig.RookAtkZ = lerp(ROOK_ATK_BACK_Z, ROOK_ATK_PECK_Z, s) * d
				rig.RookAtkY = lerp(ROOK_ATK_BACK_Y, ROOK_ATK_PECK_Y, s) * d
				rig.RookAtkPitch = lerp(ROOK_ATK_BACK_PITCH, -ROOK_ATK_PECK_PITCH, s) * d
				rig.RookAtkLift = lerp(0.2, ROOK_ATK_FLARE_LIFT, s) * d
				rig.RookAtkSweep = lerp(-0.25, ROOK_ATK_FLARE_SWEEP, s) * d
			end
		end

		local posX = lerp(lerp(flyX, 0, ground), 0, dive)
		posX = lerp(posX, embX, ember)
		local posY = lerp(lerp(flyY, ROOK_GROUND_DROP, ground), 0, dive)
		posY = lerp(posY, embY, ember) + (rig.RookAtkY or 0) * atkW
		local posZ = lerp(0, embZ, ember) + (rig.RookAtkZ or 0) * atkW

		local pitch = lerp(lerp(flyPitch, 0, ground), divePitch, dive)
		pitch = lerp(pitch, embPitch, ember) + (rig.RookAtkPitch or 0) * atkW
		local yaw = lerp(lerp(flyYaw, 0, ground), 0, dive)
		yaw = lerp(yaw, 0, ember)
		local roll = lerp(lerp(flyRoll, 0, ground), diveShakeB, dive)
		roll = lerp(roll, 0, ember)

		local breath = math.sin(rig.Breath)
		local upperY = lerp(ROOK_BREATH_Y * breath, ROOK_GROUND_HEAVE_Y * pant, ground) * (1 - dive) * (1 - ember)
		local upperPitch = lerp(ROOK_BREATH_PITCH * breath, -ROOK_GROUND_HEAD_PITCH + ROOK_GROUND_HEAVE_PITCH * pant, ground) * (1 - dive) * (1 - ember)

		local wingLift = lerp(lerp(flyLift, grdLift, ground), diveLift, dive)
		wingLift = lerp(wingLift, embLift, ember)
		rig.RookWingLift = lerp(wingLift, rig.RookAtkLift or wingLift, atkW)

		local wingSweep = lerp(lerp(flySweep, grdSweep, ground), ROOK_DIVE_SWEEP, dive)
		wingSweep = lerp(wingSweep, embSweep, ember)
		rig.RookWingSweep = lerp(wingSweep, rig.RookAtkSweep or wingSweep, atkW)

		local wingTilt = lerp(lerp(flyTilt, grdTilt, ground), ROOK_DIVE_TILT, dive)
		rig.RookWingTilt = lerp(wingTilt, embTilt, ember)
		rig.RookWingAsym = diveShakeB * 0.6 * dive

		local allOff = CFrame.new(posX, posY, posZ) * CFrame.Angles(pitch, yaw, roll)
		local upperOff = CFrame.new(0, upperY, 0) * CFrame.Angles(upperPitch, 0, 0)
		return allOff, upperOff
	end

	local function rookWing(rig, info)
		local lift = (rig.RookWingLift or 0) + info.Side * (rig.RookWingAsym or 0)
		local sweep = rig.RookWingSweep or 0
		local tilt = rig.RookWingTilt or 0
		return CFrame.Angles(0, info.Side * sweep, 0) * CFrame.Angles(0, 0, info.Side * lift) * CFrame.Angles(tilt, 0, 0)
	end

	local function gargoylePose(rig, model, dt, move, feetY)
		local clock = (rig.GargClock or 0) + dt
		rig.GargClock = clock

		local prevMove = rig.GargMove or 0
		local curMove = prevMove + math.clamp(move - prevMove, -dt / GARG_MOVE_BLEND, dt / GARG_MOVE_BLEND)
		rig.GargMove = curMove

		local openTarget = model:GetAttribute("Open") and 1 or 0
		rig.GargOpen = math.clamp((rig.GargOpen or 0) + (openTarget > 0.5 and 1 or -1) * (dt / GARG_OPEN_BLEND), 0, 1)
		local openW = smooth(rig.GargOpen)

		local guardTarget = model:GetAttribute("Guarding") and 1 or 0
		rig.GargGuard = math.clamp((rig.GargGuard or 0) + (guardTarget > 0.5 and 1 or -1) * (dt / GARG_GUARD_BLEND), 0, 1)
		local guardW = smooth(rig.GargGuard)

		local slamAge = stepCounter(rig, model, "Slam", "GargSlamVal", "GargSlamAge", dt)
		if slamAge ~= nil and (slamAge < (rig.GargSlamPrevAge or 1) or rig.GargSlamFor == nil) then
			rig.GargSlamFor = math.max(model:GetAttribute("SlamFor") or 1, 0.25)
		end
		rig.GargSlamPrevAge = slamAge
		local slamFor = rig.GargSlamFor or 1
		local slamTotal = slamFor + GARG_SLAM_CRASH + GARG_SLAM_SETTLE
		local slamActive = slamAge ~= nil and slamAge < slamTotal
		rig.GargSlam = math.clamp((rig.GargSlam or 0) + (slamActive and 1 or -1) * (dt / GARG_SLAM_BLEND), 0, 1)
		local slamW = smooth(rig.GargSlam)

		local atk = rig.Attack
		rig.GargAtk = math.clamp((rig.GargAtk or 0) + (atk ~= nil and 1 or -1) * (dt / GARG_ATK_BLEND), 0, 1)
		local atkW = smooth(rig.GargAtk)

		-- Rigid-leg stone hop walk pivoting between front and back feet
		local walkPhase = rig.Time * GARG_WALK_FREQ
		local walkU = (walkPhase / (2 * math.pi)) % 1
		local hopY = 0
		if walkU < GARG_WALK_HOP_FRAC then
			local a = walkU / GARG_WALK_HOP_FRAC
			hopY = GARG_WALK_LIFT * math.sin(math.pi * a) * (0.7 + 0.3 * a)
		elseif walkU < GARG_WALK_HOP_FRAC + GARG_WALK_THUD_FRAC then
			local b = (walkU - GARG_WALK_HOP_FRAC) / GARG_WALK_THUD_FRAC
			hopY = GARG_WALK_THUD_Y * math.sin(math.pi * b) * (1 - b)
		end
		local walkSuppress = (1 - slamW) * (1 - openW)
		local walkMove = curMove * walkSuppress
		local walkPitch = GARG_WALK_PITCH * math.cos(walkPhase) * walkMove
		local walkRoll = GARG_WALK_ROLL * math.sin(walkPhase * 0.5) * walkMove
		local walkPivotZ = walkPitch >= 0 and GARG_WALK_PIVOT_Z or -GARG_WALK_PIVOT_Z
		local walkOff = CFrame.new(0, hopY * walkMove, 0) * CFrame.new(0, feetY, walkPivotZ) * CFrame.Angles(walkPitch, 0, walkRoll) * CFrame.new(0, -feetY, -walkPivotZ)

		-- Slam sequence round the back edge of the feet
		local slamPitch, slamRoll, slamLowY, slamNose = 0, 0, 0, 0
		local slamLift, slamSweep, slamTilt = 0, 0, 0
		if slamAge ~= nil and slamAge < slamTotal then
			local holdDur = math.min(GARG_SLAM_HOLD, slamFor * 0.4)
			local rearDur = math.max(slamFor - holdDur, 0.05)
			if slamAge < rearDur then
				local t = easeInOut(math.clamp(slamAge / rearDur, 0, 1))
				slamPitch = GARG_SLAM_PITCH * t
				slamLift = GARG_SLAM_WING_LIFT * t
				slamSweep = GARG_SLAM_WING_SWEEP * t
				slamTilt = 0.25 * t
			elseif slamAge < slamFor then
				local h = smooth(math.clamp((slamAge - rearDur) / holdDur, 0, 1))
				local trem = math.sin(clock * 44) * GARG_SLAM_TREMOR * h
				slamPitch = GARG_SLAM_PITCH + trem
				slamRoll = math.cos(clock * 39) * GARG_SLAM_TREMOR * h
				slamLift = GARG_SLAM_WING_LIFT + trem * 1.8
				slamSweep = GARG_SLAM_WING_SWEEP
				slamTilt = 0.25
			elseif slamAge < slamFor + GARG_SLAM_CRASH then
				local c = easeIn(math.clamp((slamAge - slamFor) / GARG_SLAM_CRASH, 0, 1))
				slamPitch = GARG_SLAM_PITCH * (1 - c)
				slamNose = -GARG_SLAM_NOSE_PITCH * c
				slamLowY = GARG_SLAM_LOW_Y * c
				slamLift = lerp(GARG_SLAM_WING_LIFT, -0.2, c)
				slamSweep = lerp(GARG_SLAM_WING_SWEEP, 0.2, c)
				slamTilt = lerp(0.25, -0.15, c)
			else
				local s = 1 - easeOut(math.clamp((slamAge - slamFor - GARG_SLAM_CRASH) / GARG_SLAM_SETTLE, 0, 1))
				slamNose = -GARG_SLAM_NOSE_PITCH * s
				slamLowY = GARG_SLAM_LOW_Y * s
				slamLift = -0.2 * s
				slamSweep = 0.2 * s
				slamTilt = -0.15 * s
			end
		end
		local slamOff = CFrame.new(0, slamLowY * slamW, 0) * CFrame.new(0, feetY, GARG_BACK_FEET_Z) * CFrame.Angles(slamPitch * slamW, 0, slamRoll * slamW) * CFrame.new(0, -feetY, -GARG_BACK_FEET_Z) * CFrame.Angles(slamNose * slamW, 0, 0)

		-- Horn butt attack
		if atk ~= nil then
			local windup = math.max(atk.Windup, 0.001)
			local recover = math.max(atk.Recover, 0.001)
			if atk.Elapsed < windup then
				local t = easeInOut(math.clamp(atk.Elapsed / windup, 0, 1))
				rig.GargAtkZ = GARG_ATK_BACK_Z * t
				rig.GargAtkY = GARG_ATK_BACK_Y * t
				rig.GargAtkPitch = -GARG_ATK_BACK_PITCH * t
				rig.GargAtkLift = 0.15 * t
				rig.GargAtkSweep = -0.2 * t
			else
				local r = math.clamp((atk.Elapsed - windup) / recover, 0, 1)
				local s = easeOut(math.clamp(r / GARG_ATK_PEAK, 0, 1))
				local d = 1 - easeInOut(math.clamp((r - GARG_ATK_PEAK) / (1 - GARG_ATK_PEAK), 0, 1))
				rig.GargAtkZ = lerp(GARG_ATK_BACK_Z, GARG_ATK_THRUST_Z, s) * d
				rig.GargAtkY = lerp(GARG_ATK_BACK_Y, GARG_ATK_THRUST_Y, s) * d
				rig.GargAtkPitch = lerp(-GARG_ATK_BACK_PITCH, GARG_ATK_THRUST_PITCH, s) * d
				rig.GargAtkLift = lerp(0.15, GARG_ATK_WING_LIFT, s) * d
				rig.GargAtkSweep = lerp(-0.2, GARG_ATK_WING_SWEEP, s) * d
			end
		end

		local guardMask = guardW * (1 - slamW) * (1 - openW)
		local breath = math.sin(rig.Breath * GARG_BREATH_RATE)

		local stanceY = lerp(GARG_GUARD_Y * guardMask, GARG_OPEN_Y, openW)
		local stancePitch = lerp(-GARG_GUARD_PITCH * guardMask, -GARG_OPEN_PITCH, openW)
		local stanceRoll = GARG_OPEN_ROLL * openW
		local stanceOff = CFrame.new(0, stanceY + (rig.GargAtkY or 0) * atkW, (rig.GargAtkZ or 0) * atkW) * CFrame.Angles(stancePitch + (rig.GargAtkPitch or 0) * atkW, 0, stanceRoll)

		local upperY = lerp(GARG_BREATH_Y, GARG_OPEN_BREATH_Y, openW) * breath * (1 - slamW)
		local upperPitch = lerp(GARG_BREATH_PITCH, GARG_OPEN_BREATH_PITCH, openW) * breath * (1 - slamW)

		local wingLift = lerp(lerp(0.02 * breath, GARG_GUARD_LIFT, guardMask), GARG_OPEN_LIFT + 0.08 * breath, openW)
		wingLift = lerp(wingLift, slamLift, slamW)
		rig.GargWingLift = lerp(wingLift, wingLift + (rig.GargAtkLift or 0), atkW)

		local wingSweep = lerp(lerp(0, GARG_GUARD_SWEEP, guardMask), GARG_OPEN_SWEEP, openW)
		wingSweep = lerp(wingSweep, slamSweep, slamW)
		rig.GargWingSweep = lerp(wingSweep, wingSweep * (1 - 0.35 * atkW) + (rig.GargAtkSweep or 0), atkW)

		local wingTilt = lerp(lerp(0, GARG_GUARD_TILT, guardMask), GARG_OPEN_TILT, openW)
		rig.GargWingTilt = lerp(wingTilt, slamTilt, slamW)

		local allOff = walkOff * slamOff * stanceOff
		local upperOff = CFrame.new(0, upperY, 0) * CFrame.Angles(upperPitch, 0, 0)
		return allOff, upperOff
	end

	local function gargoyleWing(rig, info)
		local lift = rig.GargWingLift or 0
		local sweep = rig.GargWingSweep or 0
		local tilt = rig.GargWingTilt or 0
		return CFrame.Angles(0, info.Side * sweep, 0) * CFrame.Angles(0, 0, info.Side * lift) * CFrame.Angles(tilt, 0, 0)
	end

	return rookPose, rookWing, gargoylePose, gargoyleWing
end)()

local ROOK_SEAT = 1.9 -- its middle over the ground when it sits
local ROOK_DROP_TIME = 0.45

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
	local isWolf = rig.Kind == "Wolf" or rig.Kind == "AlphaWolf" or rig.Kind == "RedAlpha" or rig.Kind == "Companion" -- the wolf of a Wolf-Friend
	local isBear = rig.Kind == "Bear"
	local isBoar, isSpider = rig.Kind == "Boar", rig.Kind == "Spider"
	local isRook, isGargoyle = rig.Kind == "Rook", rig.Kind == "Gargoyle"
	local isQuad = isWolf or isBear or isBoar
	local isGoblin, isOrc = rig.Kind == "Goblin", rig.Kind == "Orc"
	local feetY = if rig.Humanoid then -(rig.Humanoid.HipHeight + root.Size.Y * 0.5) else -3.2

	if rig.Dead then
		rig.DeadTime += dt
		local fall = easeIn(math.clamp(rig.DeadTime / FALL_TIME, 0, 1))
		local xOff = rig.FallSide * root.Size.X * 0.35
		local drop = 0
		if isRook then -- out of the air, down to the ground
			rig.DropBy = rig.DropBy or math.max(-feetY - ROOK_SEAT, 0)
			drop = rig.DropBy * easeIn(math.clamp(rig.DeadTime / ROOK_DROP_TIME, 0, 1))
			feetY = -ROOK_SEAT
		end
		local allOff = CFrame.new(xOff, feetY - drop, 0) * CFrame.Angles(0, 0, -rig.FallSide * math.pi * 0.5 * fall) * CFrame.new(-xOff, -feetY, 0)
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
	local scrapeSide, scrapeLeg = 0, 0
	local bearRear, bearRaise, bearSplay, bearSwipe = 0, 0, 0, 0
	local armX, armZ = 0, 0
	local swipeSide = rig.Attack and rig.Attack.Side
	if isBoar then
		local aOff, uOff
		aOff, uOff, frontLeg, backLeg, attackBlend, scrapeSide, scrapeLeg = boarPose(rig, model, dt, move, feetY)
		allOff *= aOff
		upperOff *= uOff
	elseif isSpider then
		local aOff
		aOff, upperOff = spiderPose(rig, model, root, dt, move, feetY)
		allOff *= aOff
	elseif isRook then
		local aOff
		aOff, upperOff = rookPose(rig, model, dt, move)
		allOff *= aOff
	elseif isGargoyle then
		local aOff
		aOff, upperOff = gargoylePose(rig, model, dt, move, feetY)
		allOff *= aOff
	elseif rig.Attack then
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
		if isSpider and info.Name == "Leg" then
			localRot = spiderLeg(rig, info, if info.Front then 1 else 4, move) -- each piece is a pair of legs
		elseif (isWolf or isBoar) and info.Name == "Leg" and swing then
			local target = if info.Front then frontLeg else backLeg
			if info.Front and info.Side == scrapeSide then
				target = scrapeLeg
			end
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
		elseif isRook and info.Name == "Wing" then
			localRot = rookWing(rig, info)
		elseif isGargoyle and info.Name == "Wing" then
			localRot = gargoyleWing(rig, info)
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
