--!strict
-- Procedural animation for heroes and enemies built by HeroBuilder and CreatureBuilder.
--
-- Every frame the Animator works out a pose (a rotation per joint) from:
--   1. a stance that depends on the hero's fighting style (guard, brawl, shoot, cast, heavy),
--   2. breathing and weight shift so nobody stands perfectly still,
--   3. an action on top: an attack, an Ultimate, landing after being placed, victory, defeat, stunned.
-- Actions have a wind-up, an impact and a recovery, and blend smoothly back into the stance.
-- Enemies get walk, run, hop, slither and fly cycles.

local Animator = {}
Animator.__index = Animator

local rad, sin, cos, clamp = math.rad, math.sin, math.cos, math.clamp
local CFA = CFrame.Angles

local JOINTS = {
	"Pelvis", "Chest", "Head",
	"UpperArmR", "ForearmR", "HandR", "UpperArmL", "ForearmL", "HandL",
	"ThighR", "ShinR", "FootR", "ThighL", "ShinL", "FootL",
	"Tail", "WingR", "WingL", "Jaw",
}

export type Pose = { [string]: Vector3 } -- x, y, z rotations in degrees
type Action = { name: string, t: number, dur: number, data: { [string]: any }? }

-- smooth curves
local function ease(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function bell(x: number, a: number, b: number): number
	-- rises from 0 at a to 1 at (a+b)/2 and back to 0 at b
	if x <= a or x >= b then
		return 0
	end
	return sin((x - a) / (b - a) * math.pi)
end

----------------------------------------------------------------------------------------------------
-- stances (degrees)
----------------------------------------------------------------------------------------------------
local STANCE: { [string]: Pose } = {
	guard = {
		UpperArmL = Vector3.new(45, 0, -12), ForearmL = Vector3.new(55, 0, 0),
		UpperArmR = Vector3.new(15, 0, 10), ForearmR = Vector3.new(35, 0, 0),
		ThighR = Vector3.new(12, 0, 4), ShinR = Vector3.new(-14, 0, 0), ThighL = Vector3.new(-6, 0, -6), ShinL = Vector3.new(-6, 0, 0),
		Chest = Vector3.new(4, -10, 0),
	},
	brawl = {
		UpperArmR = Vector3.new(50, 0, 18), ForearmR = Vector3.new(95, 0, 0),
		UpperArmL = Vector3.new(60, 0, -14), ForearmL = Vector3.new(100, 0, 0),
		ThighR = Vector3.new(14, 0, 8), ShinR = Vector3.new(-20, 0, 0), ThighL = Vector3.new(-10, 0, -8), ShinL = Vector3.new(-10, 0, 0),
		Chest = Vector3.new(8, 12, 0), Head = Vector3.new(-6, -10, 0),
	},
	shoot = {
		UpperArmR = Vector3.new(80, 0, 4), ForearmR = Vector3.new(10, 0, 0),
		UpperArmL = Vector3.new(62, 0, -24), ForearmL = Vector3.new(40, 30, 0),
		ThighR = Vector3.new(8, 0, 6), ShinR = Vector3.new(-8, 0, 0), ThighL = Vector3.new(-6, 0, -4), ShinL = Vector3.new(-4, 0, 0),
		Chest = Vector3.new(0, 14, 0), Head = Vector3.new(0, -12, 0),
	},
	cast = {
		UpperArmR = Vector3.new(30, 0, 22), ForearmR = Vector3.new(40, 0, 0),
		UpperArmL = Vector3.new(30, 0, -22), ForearmL = Vector3.new(40, 0, 0),
		ThighR = Vector3.new(4, 0, 5), ThighL = Vector3.new(-4, 0, -5),
		Chest = Vector3.new(-2, 0, 0),
	},
	heavy = {
		UpperArmR = Vector3.new(35, 0, 14), ForearmR = Vector3.new(60, 0, 0),
		UpperArmL = Vector3.new(45, 0, -18), ForearmL = Vector3.new(70, 0, 0),
		ThighR = Vector3.new(14, 0, 8), ShinR = Vector3.new(-16, 0, 0), ThighL = Vector3.new(-8, 0, -8), ShinL = Vector3.new(-8, 0, 0),
		Chest = Vector3.new(6, 8, 0),
	},
	building = {},
	creature = {
		UpperArmR = Vector3.new(20, 0, 14), ForearmR = Vector3.new(30, 0, 0),
		UpperArmL = Vector3.new(20, 0, -14), ForearmL = Vector3.new(30, 0, 0),
		Chest = Vector3.new(10, 0, 0), Head = Vector3.new(-10, 0, 0),
	},
}

----------------------------------------------------------------------------------------------------
-- construction
----------------------------------------------------------------------------------------------------
function Animator.new(model: Model, opts: { [string]: any }?)
	local o = opts or {}
	local self = setmetatable({}, Animator)
	self.model = model
	self.root = model.PrimaryPart :: BasePart
	self.motors = {} :: { [string]: Motor6D }
	for _, n in JOINTS do
		local bone = model:FindFirstChild(n)
		if bone then
			local m = bone:FindFirstChildOfClass("Motor6D")
			if m then
				self.motors[n] = m
			end
		end
	end
	self.style = o.style or model:GetAttribute("Style") or "cast"
	self.gait = o.gait -- for enemies: walk | run | hop | fly | slither | stomp
	self.height = model:GetAttribute("Height") or 6
	self.t = math.random() * 10
	self.base = o.cframe or self.root.CFrame
	self.yaw = Animator.yawOf(self.base)
	self.yawTarget = self.yaw
	self.action = nil :: Action?
	self.loop = nil :: string? -- victory | defeat | stun
	self.speed = 0 -- for walk cycles, studs per second
	self.phase = math.random() * 6
	self.lift = 0
	self.flash = 0
	self.scale = o.scale or 1
	return self
end

function Animator.yawOf(cf: CFrame): number
	local l = cf.LookVector
	return math.atan2(-l.X, -l.Z)
end

function Animator:setBase(cf: CFrame)
	self.base = cf
end

function Animator:face(pos: Vector3, instant: boolean?)
	local p = self.base.Position
	local d = Vector3.new(pos.X - p.X, 0, pos.Z - p.Z)
	if d.Magnitude < 0.05 then
		return
	end
	self.yawTarget = math.atan2(-d.X, -d.Z)
	if instant then
		self.yaw = self.yawTarget
	end
end

-- name: attack | ult | place | hit | upgrade | cast
function Animator:play(name: string, data: { [string]: any }?)
	local dur = 0.5
	if name == "attack" then
		dur = (self.style == "heavy") and 0.62 or (self.style == "brawl") and 0.38 or (self.style == "shoot") and 0.28 or 0.5
		if data and data.rate then
			dur = math.min(dur, data.rate * 0.9)
		end
	elseif name == "ult" then
		dur = 1.7
	elseif name == "place" then
		dur = 0.7
	elseif name == "hit" then
		dur = 0.25
	elseif name == "upgrade" then
		dur = 0.8
	end
	self.action = { name = name, t = 0, dur = dur, data = data }
	self.alt = not self.alt
end

function Animator:setLoop(name: string?)
	self.loop = name
end

----------------------------------------------------------------------------------------------------
-- pose maths
----------------------------------------------------------------------------------------------------
local function add(p: Pose, k: string, v: Vector3, w: number?)
	local cur = p[k] or Vector3.zero
	p[k] = cur + v * (w or 1)
end

function Animator:stancePose(): Pose
	local s = STANCE[self.style] or STANCE.cast
	local p: Pose = {}
	for k, v in s do
		p[k] = v
	end
	return p
end

local function attackPose(self, p: Pose, a: Action)
	local x = a.t / a.dur
	local style = self.style
	local side = self.alt and "R" or "L"
	local wind, hit = bell(x, 0, 0.45), bell(x, 0.3, 0.8)
	if style == "brawl" then
		-- pull back, then a fast straight punch with the hips turning into it
		local sgn = side == "R" and 1 or -1
		add(p, "UpperArm" .. side, Vector3.new(-25, 0, 0), wind)
		add(p, "Forearm" .. side, Vector3.new(30, 0, 0), wind)
		add(p, "UpperArm" .. side, Vector3.new(45, 0, -sgn * 10), hit)
		add(p, "Forearm" .. side, Vector3.new(-85, 0, 0), hit)
		add(p, "Chest", Vector3.new(4, sgn * 28, 0), hit - wind * 0.5)
		add(p, "Pelvis", Vector3.new(0, sgn * 10, 0), hit)
	elseif style == "shoot" then
		-- recoil kicks the arm up, the body rocks back and settles
		local kick = bell(x, 0, 0.55)
		add(p, "UpperArmR", Vector3.new(14, 0, 0), kick)
		add(p, "ForearmR", Vector3.new(18, 0, 0), kick)
		add(p, "Chest", Vector3.new(-6, 0, 0), kick)
		add(p, "Head", Vector3.new(-4, 0, 0), kick)
	elseif style == "cast" then
		-- draw energy in, then push both hands out
		add(p, "UpperArmR", Vector3.new(-10, 0, 25), wind)
		add(p, "UpperArmL", Vector3.new(-10, 0, -25), wind)
		add(p, "UpperArmR", Vector3.new(55, 0, -12), hit)
		add(p, "UpperArmL", Vector3.new(55, 0, 12), hit)
		add(p, "ForearmR", Vector3.new(-30, 0, 0), hit)
		add(p, "ForearmL", Vector3.new(-30, 0, 0), hit)
		add(p, "Chest", Vector3.new(8, 0, 0), hit - wind * 0.5)
	elseif style == "heavy" then
		-- big overhead swing: raise high, slam down, follow through
		local up = bell(x, 0, 0.55)
		local down = bell(x, 0.4, 0.95)
		add(p, "UpperArmR", Vector3.new(120, 0, 0), up)
		add(p, "UpperArmL", Vector3.new(100, 0, 0), up)
		add(p, "Chest", Vector3.new(-14, 0, 0), up)
		add(p, "UpperArmR", Vector3.new(40, 0, -10), down)
		add(p, "UpperArmL", Vector3.new(30, 0, 10), down)
		add(p, "Chest", Vector3.new(22, 0, 0), down)
		add(p, "ThighR", Vector3.new(20, 0, 0), down)
		add(p, "ShinR", Vector3.new(-25, 0, 0), down)
		add(p, "Pelvis", Vector3.new(0, 0, 0), down)
	elseif style == "guard" then
		-- shield bash: step in and shove the shield forward
		add(p, "UpperArmL", Vector3.new(25, 0, 10), hit)
		add(p, "ForearmL", Vector3.new(-30, 0, 0), hit)
		add(p, "Chest", Vector3.new(8, -14, 0), hit)
		add(p, "ThighL", Vector3.new(18, 0, 0), hit)
		add(p, "ShinL", Vector3.new(-18, 0, 0), hit)
	elseif style == "creature" then
		add(p, "UpperArmR", Vector3.new(70, 0, 0), hit)
		add(p, "UpperArmL", Vector3.new(70, 0, 0), hit)
		add(p, "Chest", Vector3.new(15, 0, 0), hit)
		add(p, "Jaw", Vector3.new(25, 0, 0), hit)
	elseif style == "building" then
		self.lift = bell(x, 0, 1) * 0.3
	end
end

local function ultPose(self, p: Pose, a: Action): number
	local x = a.t / a.dur
	-- wind-up: crouch and gather (0 - 0.4), release: burst outwards (0.35 - 0.75), recover after
	local gather = bell(x, 0, 0.5)
	local burst = bell(x, 0.32, 0.95)
	add(p, "ThighR", Vector3.new(35, 0, 10), gather)
	add(p, "ThighL", Vector3.new(35, 0, -10), gather)
	add(p, "ShinR", Vector3.new(-60, 0, 0), gather)
	add(p, "ShinL", Vector3.new(-60, 0, 0), gather)
	add(p, "Chest", Vector3.new(25, 0, 0), gather)
	add(p, "UpperArmR", Vector3.new(20, 0, -30), gather)
	add(p, "UpperArmL", Vector3.new(20, 0, 30), gather)
	add(p, "ForearmR", Vector3.new(80, 0, 0), gather)
	add(p, "ForearmL", Vector3.new(80, 0, 0), gather)
	add(p, "Chest", Vector3.new(-30, 0, 0), burst)
	add(p, "Head", Vector3.new(-20, 0, 0), burst)
	add(p, "UpperArmR", Vector3.new(60, 0, 80), burst)
	add(p, "UpperArmL", Vector3.new(60, 0, -80), burst)
	add(p, "ForearmR", Vector3.new(-30, 0, 0), burst)
	add(p, "ForearmL", Vector3.new(-30, 0, 0), burst)
	return -gather * 0.45 * self.scale + burst * 0.35 * self.scale
end

local function walkPose(self, p: Pose, phase: number, amount: number)
	local g = self.gait or "walk"
	local sw = sin(phase)
	local lift = 0
	if g == "fly" then
		add(p, "WingR", Vector3.new(0, 0, 8 + sw * 38), 1)
		add(p, "WingL", Vector3.new(0, 0, -8 - sw * 38), 1)
		add(p, "Chest", Vector3.new(10, 0, sw * 4), 1)
		add(p, "Tail", Vector3.new(sw * 15, 0, 0), 1)
		add(p, "ThighR", Vector3.new(-30, 0, 0), 1)
		add(p, "ThighL", Vector3.new(-30, 0, 0), 1)
		return 0.35 * sin(phase * 0.5)
	elseif g == "hop" then
		local h = math.abs(sin(phase * 0.5))
		add(p, "ThighR", Vector3.new(-30 * h, 0, 0), amount)
		add(p, "ThighL", Vector3.new(-30 * h, 0, 0), amount)
		add(p, "ShinR", Vector3.new(40 * (1 - h), 0, 0), amount)
		add(p, "ShinL", Vector3.new(40 * (1 - h), 0, 0), amount)
		add(p, "UpperArmR", Vector3.new(0, 0, 30 * h), amount)
		add(p, "UpperArmL", Vector3.new(0, 0, -30 * h), amount)
		return h * 0.9 * amount * self.scale
	elseif g == "slither" then
		add(p, "Chest", Vector3.new(0, sw * 18, 0), amount)
		add(p, "Pelvis", Vector3.new(0, -sw * 12, 0), amount)
		add(p, "Tail", Vector3.new(0, sw * 35, 0), amount)
		add(p, "Head", Vector3.new(0, -sw * 10, 0), amount)
		return 0
	end
	local stride = (g == "run") and 48 or (g == "stomp") and 26 or 34
	add(p, "ThighR", Vector3.new(sw * stride, 0, 0), amount)
	add(p, "ThighL", Vector3.new(-sw * stride, 0, 0), amount)
	add(p, "ShinR", Vector3.new(-math.max(0, -cos(phase)) * stride * 1.3, 0, 0), amount)
	add(p, "ShinL", Vector3.new(-math.max(0, cos(phase)) * stride * 1.3, 0, 0), amount)
	add(p, "FootR", Vector3.new(math.max(0, sw) * 12, 0, 0), amount)
	add(p, "FootL", Vector3.new(math.max(0, -sw) * 12, 0, 0), amount)
	add(p, "UpperArmR", Vector3.new(-sw * stride * 0.8, 0, 0), amount)
	add(p, "UpperArmL", Vector3.new(sw * stride * 0.8, 0, 0), amount)
	add(p, "ForearmR", Vector3.new(20 + math.max(0, -sw) * 20, 0, 0), amount)
	add(p, "ForearmL", Vector3.new(20 + math.max(0, sw) * 20, 0, 0), amount)
	add(p, "Chest", Vector3.new((g == "run") and 14 or 4, sw * 8, 0), amount)
	add(p, "Pelvis", Vector3.new(0, -sw * 6, (g == "stomp") and sw * 6 or 0), amount)
	add(p, "Tail", Vector3.new(0, sw * 20, 0), amount)
	lift = math.abs(cos(phase)) * ((g == "stomp") and 0.25 or 0.14) * amount * self.scale
	return lift
end

----------------------------------------------------------------------------------------------------
-- update
----------------------------------------------------------------------------------------------------
local FROZEN = Vector3.zero

function Animator:update(dt: number)
	self.t += dt
	local t = self.t
	local p: Pose = self:stancePose()
	local lift = 0
	-- breathing and a slow weight shift
	add(p, "Chest", Vector3.new(sin(t * 2.1) * 2.2, sin(t * 0.6) * 2, 0))
	add(p, "Head", Vector3.new(sin(t * 2.1 + 0.6) * -1.5, sin(t * 0.45) * 5, 0))
	add(p, "UpperArmR", Vector3.new(0, 0, sin(t * 2.1) * 2))
	add(p, "UpperArmL", Vector3.new(0, 0, -sin(t * 2.1) * 2))
	add(p, "Pelvis", Vector3.new(0, 0, sin(t * 0.6) * 1.5))
	lift += sin(t * 2.1) * 0.025 * self.scale
	-- walking enemies
	if self.speed > 0.05 or self.gait == "fly" then
		self.phase += dt * clamp(self.speed, 2, 30) * ((self.gait == "run") and 1.1 or 0.9) / math.max(self.scale, 0.5)
		lift += walkPose(self, p, self.phase, clamp(self.speed / 4, 0.3, 1))
	end
	-- loops
	if self.loop == "victory" then
		local j = math.abs(sin(t * 4))
		add(p, "UpperArmR", Vector3.new(160, 0, 20), 1)
		add(p, "ForearmR", Vector3.new(20 * j, 0, 0), 1)
		add(p, "UpperArmL", Vector3.new(30, 0, -40), 1)
		add(p, "Chest", Vector3.new(-10, 0, 0), 1)
		lift += j * 0.6 * self.scale
	elseif self.loop == "defeat" then
		add(p, "ThighR", Vector3.new(80, 0, 0), 1)
		add(p, "ShinR", Vector3.new(-100, 0, 0), 1)
		add(p, "ThighL", Vector3.new(20, 0, 0), 1)
		add(p, "ShinL", Vector3.new(-110, 0, 0), 1)
		add(p, "Chest", Vector3.new(30, 0, 0), 1)
		add(p, "Head", Vector3.new(25, 0, 0), 1)
		lift -= 0.9 * self.scale
	end
	-- the current action
	local a = self.action
	if a then
		a.t += dt
		if a.name == "attack" then
			attackPose(self, p, a)
		elseif a.name == "ult" then
			lift += ultPose(self, p, a)
		elseif a.name == "place" then
			local x = a.t / a.dur
			local fall = 1 - ease(x / 0.35)
			lift += fall * 6 * self.scale
			local land = bell(x, 0.3, 0.75)
			add(p, "ThighR", Vector3.new(30, 0, 8), land)
			add(p, "ThighL", Vector3.new(30, 0, -8), land)
			add(p, "ShinR", Vector3.new(-55, 0, 0), land)
			add(p, "ShinL", Vector3.new(-55, 0, 0), land)
			add(p, "UpperArmR", Vector3.new(0, 0, 50), land)
			add(p, "UpperArmL", Vector3.new(0, 0, -50), land)
			lift -= land * 0.4 * self.scale
		elseif a.name == "upgrade" then
			local x = a.t / a.dur
			local pump = bell(x, 0, 1)
			add(p, "UpperArmR", Vector3.new(150, 0, 15), pump)
			add(p, "ForearmR", Vector3.new(-20, 0, 0), pump)
			add(p, "Chest", Vector3.new(-12, 0, 0), pump)
			lift += pump * 0.5 * self.scale
		elseif a.name == "hit" then
			local k = bell(a.t / a.dur, 0, 1)
			add(p, "Chest", Vector3.new(-14, 0, 6), k)
			add(p, "Head", Vector3.new(-10, 0, 0), k)
			self.flash = k
		end
		if a.t >= a.dur then
			self.action = nil
		end
	end
	-- stunned or frozen: hold still and shiver
	local shake = 0
	if self.loop == "stun" then
		shake = sin(t * 60) * 1.5
	end
	-- turn towards the target smoothly
	local dy = (self.yawTarget - self.yaw + math.pi) % (2 * math.pi) - math.pi
	self.yaw += dy * math.min(1, dt * 10)
	-- write the pose
	for name, m in self.motors do
		local r = p[name] or FROZEN
		if name == "Pelvis" then
			m.Transform = CFrame.new(0, lift, 0) * CFA(rad(r.X), rad(r.Y + shake), rad(r.Z))
		else
			m.Transform = CFA(rad(r.X), rad(r.Y), rad(r.Z))
		end
	end
	self.root.CFrame = CFrame.new(self.base.Position) * CFA(0, self.yaw, 0)
end

-- quick pose solve for places where motors do not drive parts (tests and previews)
function Animator.solve(model: Model)
	local rel: { [BasePart]: { BasePart | CFrame } } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") and d.Part0 and d.Part1 then
			rel[d.Part1] = { d.Part0, (d.Part0 :: BasePart).CFrame:ToObjectSpace((d.Part1 :: BasePart).CFrame) }
		end
	end
	local function solveBone(b: BasePart)
		for _, c in model:GetChildren() do
			if c:IsA("BasePart") then
				local m = c:FindFirstChildOfClass("Motor6D")
				if m and m.Part0 == b then
					c.CFrame = b.CFrame * m.C0 * m.Transform * m.C1:Inverse()
					solveBone(c)
				end
			end
		end
	end
	solveBone(model.PrimaryPart :: BasePart)
	for part, r in rel do
		part.CFrame = (r[1] :: BasePart).CFrame * (r[2] :: CFrame)
	end
end

return Animator
