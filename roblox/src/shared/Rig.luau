-- Builds hero characters (real Roblox R15 bodies + extra gear) and enemy models.
-- Hero models can only be created on the server (CreateHumanoidModelFromDescription).
local Players = game:GetService("Players")
local Config = require(script.Parent.Config)

local Rig = {}

local C = Color3.fromRGB
local METAL = C(150, 155, 165)
local DARK = C(25, 25, 30)
local GOLD = C(255, 200, 40)
-- the visible size of a Roblox head (the Head part itself can be bigger than what you see)
local HEAD = Vector3.one * 1.2

-- make a part and weld it to a body part at an offset (offset is relative to that body part)
local function add(model: Model, to: BasePart, size: Vector3, offset: CFrame, color: Color3, opts: { [string]: any }?): Part
	local o = opts or {}
	local p = Instance.new("Part")
	p.Name = o.name or "Gear"
	p.Shape = o.shape or Enum.PartType.Block
	p.Size = size
	p.Color = color
	p.Material = o.material or Enum.Material.SmoothPlastic
	p.Transparency = o.transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = false
	p.CastShadow = o.shadow ~= false
	p.CFrame = to.CFrame * offset
	local w = Instance.new("Weld")
	w.Part0 = to
	w.Part1 = p
	w.C0 = offset
	w.Parent = p
	p.Parent = model
	return p
end

local function light(part: BasePart, color: Color3, range: number?, brightness: number?)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 8
	l.Brightness = brightness or 1.5
	l.Parent = part
end

local function hair(model: Model, head: BasePart, color: Color3, long: boolean)
	local s = HEAD
	add(model, head, Vector3.new(s.X * 1.06, s.Y * 0.32, s.Z * 1.06), CFrame.new(0, s.Y * 0.38, 0.02), color, { name = "Hair" })
	add(model, head, Vector3.new(s.X * 1.06, s.Y * (long and 1.25 or 0.7), s.Z * 0.3), CFrame.new(0, long and -s.Y * 0.05 or s.Y * 0.12, s.Z * 0.42), color, { name = "Hair" })
	-- fringe
	add(model, head, Vector3.new(s.X * 1.02, s.Y * 0.14, s.Z * 0.2), CFrame.new(0, s.Y * 0.3, -s.Z * 0.45), color, { name = "Hair" })
end

-- every gear piece, by name. f(model, body, look)
local GEAR: { [string]: (Model, { [string]: BasePart }, any) -> () } = {}

GEAR.cap = function(m, b, look)
	local h = b.Head
	local s = HEAD
	add(m, h, Vector3.new(s.X * 1.08, s.Y * 0.36, s.Z * 1.08), CFrame.new(0, s.Y * 0.42, 0), look.torso)
	add(m, h, Vector3.new(s.X * 0.95, 0.08, s.Z * 0.45), CFrame.new(0, s.Y * 0.26, -s.Z * 0.62), DARK)
	add(m, h, Vector3.new(0.28, 0.28, 0.06), CFrame.new(0, s.Y * 0.44, -s.Z * 0.55), look.accent)
end

GEAR.badge = function(m, b, look)
	local t = b.UpperTorso
	add(m, t, Vector3.new(0.32, 0.36, 0.06), CFrame.new(-t.Size.X * 0.25, t.Size.Y * 0.15, -t.Size.Z / 2 - 0.02), look.accent, { material = Enum.Material.Metal })
end

GEAR.belt = function(m, b, look)
	local t = b.LowerTorso
	add(m, t, Vector3.new(t.Size.X + 0.06, 0.24, t.Size.Z + 0.06), CFrame.new(0, t.Size.Y * 0.3, 0), DARK)
	add(m, t, Vector3.new(0.34, 0.28, 0.08), CFrame.new(0, t.Size.Y * 0.3, -t.Size.Z / 2 - 0.04), look.accent or GOLD, { material = Enum.Material.Metal })
end

GEAR.pistol = function(m, b, _look)
	local h = b.RightHand
	add(m, h, Vector3.new(0.22, 0.5, 0.3), CFrame.new(0, -0.2, 0), DARK)
	add(m, h, Vector3.new(0.22, 0.9, 0.22), CFrame.new(0, -0.55, -0.2), METAL, { material = Enum.Material.Metal })
end

GEAR.rifle = function(m, b, look)
	local h = b.RightHand
	add(m, h, Vector3.new(0.26, 2.4, 0.34), CFrame.new(0, -0.9, -0.1), DARK, { material = Enum.Material.Metal })
	add(m, h, Vector3.new(0.18, 0.6, 0.18), CFrame.new(0, -0.6, -0.36), METAL, { material = Enum.Material.Metal })
	if look.glow then
		local s = add(m, h, Vector3.new(0.12, 0.12, 0.12), CFrame.new(0, -0.4, -0.48), look.glow, { material = Enum.Material.Neon })
		light(s, look.glow, 4, 1)
	end
end

GEAR.helmetCrest = function(m, b, look)
	local h = b.Head
	local s = HEAD
	add(m, h, Vector3.new(s.X * 1.1, s.Y * 0.5, s.Z * 1.1), CFrame.new(0, s.Y * 0.32, 0), look.accent, { material = Enum.Material.Metal })
	add(m, h, Vector3.new(0.22, s.Y * 0.55, s.Z * 1.2), CFrame.new(0, s.Y * 0.75, 0.05), look.accent2)
	add(m, h, Vector3.new(0.14, s.Y * 0.5, 0.1), CFrame.new(0, s.Y * 0.05, -s.Z * 0.55), look.accent, { material = Enum.Material.Metal })
end

GEAR.shoulders = function(m, b, look)
	for _, n in { "LeftUpperArm", "RightUpperArm" } do
		local a = b[n]
		add(m, a, Vector3.new(a.Size.X * 1.25, 0.38, a.Size.Z * 1.25), CFrame.new(0, a.Size.Y * 0.42, 0), look.accent, { material = Enum.Material.Metal })
	end
end

GEAR.spear = function(m, b, look)
	local h = b.RightHand
	-- cylinders run along X, so turn it 90 degrees to stand up
	add(m, h, Vector3.new(6.5, 0.18, 0.18), CFrame.new(0, 1.6, -0.1) * CFrame.Angles(0, 0, math.rad(90)), C(110, 75, 45), { shape = Enum.PartType.Cylinder })
	add(m, h, Vector3.new(0.4, 0.9, 0.12), CFrame.new(0, 5.2, -0.1), look.accent, { material = Enum.Material.Metal })
end

GEAR.mohawk = function(m, b, look)
	local h = b.Head
	add(m, h, Vector3.new(0.28, HEAD.Y * 0.7, HEAD.Z * 1.1), CFrame.new(0, HEAD.Y * 0.62, 0), look.accent, { material = Enum.Material.Neon })
end

GEAR.jacket = function(m, b, look)
	local t = b.UpperTorso
	for _, sx in { -1, 1 } do
		add(m, t, Vector3.new(t.Size.X * 0.32, t.Size.Y * 1.02, 0.08), CFrame.new(sx * t.Size.X * 0.36, 0, -t.Size.Z / 2 - 0.03), look.arms)
		for i = 0, 2 do
			add(m, t, Vector3.new(0.12, 0.22, 0.12), CFrame.new(sx * (t.Size.X * 0.32 + i * 0.12), t.Size.Y * 0.52, 0), METAL, { material = Enum.Material.Metal })
		end
	end
end

GEAR.guitar = function(m, b, look)
	local t = b.UpperTorso
	local off = CFrame.new(0.15, -t.Size.Y * 0.35, -t.Size.Z / 2 - 0.25) * CFrame.Angles(0, 0, math.rad(-35))
	add(m, t, Vector3.new(1.3, 1.1, 0.3), off, look.accent)
	add(m, t, Vector3.new(0.5, 0.5, 0.32), off * CFrame.new(0, 0, 0), look.accent2)
	add(m, t, Vector3.new(0.2, 1.9, 0.18), off * CFrame.new(0, 1.4, 0), C(70, 45, 30))
	add(m, t, Vector3.new(0.34, 0.4, 0.2), off * CFrame.new(0, 2.45, 0), DARK)
end

GEAR.hood = function(m, b, look)
	local h = b.Head
	local s = HEAD
	add(m, h, Vector3.new(s.X * 1.16, s.Y * 0.3, s.Z * 1.16), CFrame.new(0, s.Y * 0.48, 0.03), look.torso)
	for _, sx in { -1, 1 } do
		add(m, h, Vector3.new(0.12, s.Y * 1.05, s.Z * 1.1), CFrame.new(sx * s.X * 0.56, 0, 0.06), look.torso)
	end
	add(m, h, Vector3.new(s.X * 1.16, s.Y * 1.05, 0.14), CFrame.new(0, 0, s.Z * 0.56), look.torso)
end

GEAR.goggles = function(m, b, look)
	local h = b.Head
	local g = add(m, h, Vector3.new(HEAD.X * 0.92, 0.26, 0.1), CFrame.new(0, HEAD.Y * 0.08, -HEAD.Z / 2 - 0.03), look.glow, { material = Enum.Material.Neon })
	light(g, look.glow, 5, 1)
end

GEAR.flameHair = function(m, b, look)
	local h = b.Head
	local s = HEAD
	for i = -2, 2 do
		add(m, h, Vector3.new(0.3, s.Y * (0.5 + (2 - math.abs(i)) * 0.15), 0.3), CFrame.new(i * s.X * 0.2, s.Y * 0.62, 0.1) * CFrame.Angles(math.rad(-20), 0, math.rad(i * 10)), look.accent, { material = Enum.Material.Neon })
	end
	local f = Instance.new("Fire")
	f.Color = look.glow
	f.SecondaryColor = look.accent
	f.Size = 2
	f.Heat = 4
	f.Parent = h
end

GEAR.wings = function(m, b, look)
	local t = b.UpperTorso
	for _, sx in { -1, 1 } do
		add(m, t, Vector3.new(3.2, 1.6, 0.1), CFrame.new(sx * 1.8, 0.5, t.Size.Z / 2 + 0.3) * CFrame.Angles(0, sx * math.rad(-20), sx * math.rad(20)), look.glow, { material = Enum.Material.Neon, transparency = 0.25, shadow = false })
		add(m, t, Vector3.new(2.2, 0.8, 0.08), CFrame.new(sx * 1.5, -0.4, t.Size.Z / 2 + 0.28) * CFrame.Angles(0, sx * math.rad(-20), sx * math.rad(-10)), look.accent, { material = Enum.Material.Neon, transparency = 0.3, shadow = false })
	end
end

GEAR.fireOrb = function(m, b, look)
	local o = add(m, b.RightHand, Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, -0.7, 0), look.glow, { material = Enum.Material.Neon, shape = Enum.PartType.Ball })
	light(o, look.glow, 10, 2)
	local f = Instance.new("Fire")
	f.Color = look.glow
	f.SecondaryColor = look.accent
	f.Size = 2
	f.Parent = o
end

GEAR.longHair = function(m, b, look)
	hair(m, b.Head, look.accent, true)
end
GEAR.redHair = function(m, b, _look)
	hair(m, b.Head, C(150, 40, 30), true)
end
GEAR.blondeHair = function(m, b, _look)
	hair(m, b.Head, C(225, 185, 90), true)
	local h = b.Head
	add(m, h, Vector3.new(HEAD.X * 0.7, 0.22, 0.1), CFrame.new(0, -HEAD.Y * 0.38, -HEAD.Z / 2 - 0.02), C(205, 160, 80))
end
GEAR.darkHair = function(m, b, _look)
	hair(m, b.Head, C(45, 32, 25), false)
end

GEAR.batons = function(m, b, look)
	for _, n in { "LeftHand", "RightHand" } do
		local h = b[n]
		add(m, h, Vector3.new(0.16, 1.4, 0.16), CFrame.new(0, -0.5, 0), DARK)
		local tip = add(m, h, Vector3.new(0.2, 0.3, 0.2), CFrame.new(0, -1.2, 0), C(120, 200, 255), { material = Enum.Material.Neon })
		light(tip, C(120, 200, 255), 4, 1)
	end
	local t = b.UpperTorso
	add(m, t, Vector3.new(0.7, 0.5, 0.06), CFrame.new(0, -t.Size.Y * 0.1, -t.Size.Z / 2 - 0.02), look.accent, { material = Enum.Material.Neon })
end

GEAR.cape = function(m, b, look)
	local t = b.UpperTorso
	add(m, t, Vector3.new(t.Size.X * 1.05, 4.2, 0.1), CFrame.new(0, -1.5, t.Size.Z / 2 + 0.12) * CFrame.Angles(math.rad(6), 0, 0), look.accent, { material = Enum.Material.Fabric })
	add(m, t, Vector3.new(t.Size.X * 1.1, 0.25, 0.4), CFrame.new(0, t.Size.Y * 0.45, t.Size.Z / 2 + 0.05), look.accent, { material = Enum.Material.Fabric })
end

GEAR.chestPlate = function(m, b, look)
	local t = b.UpperTorso
	add(m, t, Vector3.new(t.Size.X * 0.9, t.Size.Y * 0.75, 0.1), CFrame.new(0, t.Size.Y * 0.08, -t.Size.Z / 2 - 0.04), look.accent2, { material = Enum.Material.Metal })
	for i = 0, 5 do
		local x = ((i % 3) - 1) * t.Size.X * 0.25
		local y = t.Size.Y * (0.22 - (i // 3) * 0.3)
		add(m, t, Vector3.new(0.08, 0.3, 0.3), CFrame.new(x, y, -t.Size.Z / 2 - 0.1) * CFrame.Angles(0, math.rad(90), 0), DARK, { shape = Enum.PartType.Cylinder })
	end
end

GEAR.hammer = function(m, b, look)
	local h = b.RightHand
	add(m, h, Vector3.new(0.24, 1.6, 0.24), CFrame.new(0, -0.6, 0), C(110, 75, 45))
	local hd = add(m, h, Vector3.new(1.3, 0.8, 0.8), CFrame.new(0, -1.5, 0), METAL, { material = Enum.Material.Metal })
	light(hd, look.glow, 8, 1.5)
	local sp = Instance.new("Sparkles")
	sp.SparkleColor = look.glow
	sp.Parent = hd
end

GEAR.metalArm = function(_m, b, look)
	for _, n in { "LeftUpperArm", "LeftLowerArm", "LeftHand" } do
		b[n].Color = look.accent
		b[n].Material = Enum.Material.Metal
	end
	local a = b.LeftUpperArm
	add(_m, a, Vector3.new(0.4, 0.4, 0.06), CFrame.new(-a.Size.X / 2 - 0.02, a.Size.Y * 0.25, 0) * CFrame.Angles(0, math.rad(90), 0), look.accent2, { material = Enum.Material.Neon })
end

GEAR.tiara = function(m, b, look)
	local h = b.Head
	local s = HEAD
	for _, sx in { -1, 1 } do
		add(m, h, Vector3.new(0.14, s.Y * 0.55, 0.08), CFrame.new(sx * s.X * 0.22, s.Y * 0.4, -s.Z / 2 - 0.05) * CFrame.Angles(0, 0, sx * math.rad(-25)), look.accent, { material = Enum.Material.Metal })
	end
	add(m, h, Vector3.new(s.X * 0.6, 0.12, 0.08), CFrame.new(0, s.Y * 0.2, -s.Z / 2 - 0.05), look.accent, { material = Enum.Material.Metal })
end

GEAR.hexHands = function(m, b, look)
	for _, n in { "LeftHand", "RightHand" } do
		local o = add(m, b[n], Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, -0.5, 0), look.glow, { material = Enum.Material.ForceField, shape = Enum.PartType.Ball, shadow = false })
		light(o, look.glow, 9, 2)
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = look.glow
		sp.Parent = o
	end
end

GEAR.chinRidges = function(m, b, _look)
	local h = b.Head
	local s = HEAD
	for i = -1, 1 do
		add(m, h, Vector3.new(0.07, s.Y * 0.3, 0.06), CFrame.new(i * 0.16, -s.Y * 0.28, -s.Z / 2 - 0.02), C(80, 45, 110))
	end
end

GEAR.goldArmor = function(m, b, look)
	local t = b.UpperTorso
	add(m, t, Vector3.new(t.Size.X * 1.04, t.Size.Y * 0.7, t.Size.Z * 1.08), CFrame.new(0, t.Size.Y * 0.12, 0), look.accent, { material = Enum.Material.Metal })
	add(m, t, Vector3.new(0.3, t.Size.Y * 0.62, 0.06), CFrame.new(0, t.Size.Y * 0.12, -t.Size.Z * 0.56), C(90, 40, 140))
	for _, n in { "LeftUpperArm", "RightUpperArm" } do
		local a = b[n]
		add(m, a, Vector3.new(a.Size.X * 1.35, 0.5, a.Size.Z * 1.35), CFrame.new(0, a.Size.Y * 0.4, 0), look.accent, { material = Enum.Material.Metal })
	end
	local h = b.Head
	add(m, h, Vector3.new(HEAD.X * 1.08, HEAD.Y * 0.32, HEAD.Z * 1.08), CFrame.new(0, HEAD.Y * 0.42, 0), look.accent, { material = Enum.Material.Metal })
	GEAR.belt(m, b, look)
end

GEAR.gauntlet = function(m, b, look)
	local h = b.LeftHand
	local g = add(m, h, Vector3.new(h.Size.X * 1.35, h.Size.Y * 2.2, h.Size.Z * 1.35), CFrame.new(0, 0, 0), look.accent, { material = Enum.Material.Metal })
	add(m, b.LeftLowerArm, b.LeftLowerArm.Size * Vector3.new(1.2, 0.6, 1.2), CFrame.new(0, -b.LeftLowerArm.Size.Y * 0.2, 0), look.accent, { material = Enum.Material.Metal })
	local gems = { C(255, 60, 60), C(60, 140, 255), C(255, 230, 60), C(60, 220, 90), C(255, 140, 30), C(170, 80, 255) }
	for i, c in gems do
		local x = (i - 3.5) * h.Size.X * 0.22
		local gem = add(m, g, Vector3.new(0.16, 0.16, 0.16), CFrame.new(x, -g.Size.Y * 0.35, -g.Size.Z / 2 - 0.04), c, { material = Enum.Material.Neon, shape = Enum.PartType.Ball })
		if i == 3 then light(gem, look.glow, 8, 1.5) end
	end
end

-- arm poses by class: rotate the shoulder joint
local function pose(model: Model, hero)
	local function rot(motorName: string, partName: string, angle: CFrame)
		local part = model:FindFirstChild(partName)
		local motor = part and part:FindFirstChild(motorName)
		if motor and motor:IsA("Motor6D") then
			motor:SetAttribute("BaseC0", motor.C0)
			motor.C0 = motor.C0 * angle
		end
	end
	local cls = hero.class
	if cls == "ranged" or cls == "sniper" or (cls == "splash" and hero.id ~= "punk") then
		rot("RightShoulder", "RightUpperArm", CFrame.Angles(math.rad(85), 0, 0))
	end
	if cls == "caster" then
		rot("RightShoulder", "RightUpperArm", CFrame.Angles(math.rad(80), 0, math.rad(-10)))
		rot("LeftShoulder", "LeftUpperArm", CFrame.Angles(math.rad(80), 0, math.rad(10)))
	end
	if cls == "melee" or cls == "chain" then
		rot("RightShoulder", "RightUpperArm", CFrame.Angles(math.rad(25), 0, math.rad(20)))
		rot("LeftShoulder", "LeftUpperArm", CFrame.Angles(math.rad(25), 0, math.rad(-20)))
	end
	if hero.id == "nebulos" then
		rot("LeftShoulder", "LeftUpperArm", CFrame.Angles(math.rad(150), 0, 0))
	end
	if hero.id == "ironarm" or hero.id == "nightsnipe" then
		rot("LeftShoulder", "LeftUpperArm", CFrame.Angles(math.rad(70), 0, math.rad(-30)))
	end
end

-- swing the main arm once (attack animation)
function Rig.attack(model: Model)
	local part = model:FindFirstChild("RightUpperArm")
	local motor = part and part:FindFirstChild("RightShoulder")
	if not (motor and motor:IsA("Motor6D")) then return end
	local cur = motor.C0
	motor.C0 = cur * CFrame.Angles(math.rad(-25), 0, 0)
	task.delay(0.12, function()
		if motor.Parent then motor.C0 = cur end
	end)
end

function Rig.buildHero(hero): Model
	local look = hero.look
	local d = Instance.new("HumanoidDescription")
	d.HeadColor = look.skin
	d.TorsoColor = look.torso
	d.LeftArmColor = look.arms
	d.RightArmColor = look.arms
	d.LeftLegColor = look.legs
	d.RightLegColor = look.legs
	local s = look.scale or 1
	HEAD = Vector3.one * 1.2 * s
	d.HeightScale = s
	d.WidthScale = s
	d.DepthScale = s
	d.HeadScale = s
	local model = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
	model.Name = hero.id
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
	end
	local animate = model:FindFirstChild("Animate")
	if animate then animate:Destroy() end
	local body: { [string]: BasePart } = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then body[p.Name] = p end
	end
	-- shirt bottom and pants top
	if body.LowerTorso then body.LowerTorso.Color = look.legs end
	if look.hands then
		body.LeftHand.Color = look.hands
		body.RightHand.Color = look.hands
	end
	if look.feet then
		body.LeftFoot.Color = look.feet
		body.RightFoot.Color = look.feet
	end
	for _, name in look.parts do
		local f = GEAR[name]
		if f then
			local ok, err = pcall(f, model, body, look)
			if not ok then warn("gear", name, err) end
		end
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanTouch = false
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	model.PrimaryPart = root
	pose(model, hero)
	return model
end

-- enemies are simple brick robots (no Humanoid, so lots of them stay fast)
function Rig.buildEnemy(kind: string): Model
	local e = Config.Enemies[kind]
	local s = e.size
	local m = Instance.new("Model")
	m.Name = "Enemy"
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(2, 2, 1) * s
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.Parent = m
	m.PrimaryPart = root
	local function piece(name: string, size: Vector3, off: CFrame, color: Color3, mat: Enum.Material?)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size * s
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanTouch = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local o = CFrame.new(off.Position * s) * off.Rotation
		p.CFrame = root.CFrame * o
		local w = Instance.new("Weld")
		w.Part0 = root
		w.Part1 = p
		w.C0 = o
		w.Parent = p
		p.Parent = m
		return p
	end
	local col = e.color
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.4)
	piece("Torso", Vector3.new(2, 2, 1), CFrame.new(0, 0, 0), col)
	local head = piece("Head", Vector3.new(1.3, 1.2, 1.2), CFrame.new(0, 1.65, 0), dark)
	piece("Eye", Vector3.new(0.9, 0.25, 0.1), CFrame.new(0, 1.75, -0.62), e.eye, Enum.Material.Neon)
	piece("LArm", Vector3.new(0.8, 1.8, 0.8), CFrame.new(-1.45, 0, 0), dark)
	piece("RArm", Vector3.new(0.8, 1.8, 0.8), CFrame.new(1.45, 0, 0), dark)
	piece("LLeg", Vector3.new(0.9, 1.8, 0.9), CFrame.new(-0.5, -1.9, 0), dark)
	piece("RLeg", Vector3.new(0.9, 1.8, 0.9), CFrame.new(0.5, -1.9, 0), dark)
	if e.armor then
		piece("Plate", Vector3.new(2.2, 1.2, 1.2), CFrame.new(0, 0.3, 0), C(120, 120, 130), Enum.Material.DiamondPlate)
	end
	if kind == "boss" then
		for _, sx in { -1, 1 } do
			piece("Horn", Vector3.new(0.3, 1, 0.3), CFrame.new(sx * 0.5, 2.6, 0) * CFrame.Angles(0, 0, sx * math.rad(-20)), C(240, 240, 240))
		end
		local l = Instance.new("PointLight")
		l.Color = e.eye
		l.Range = 14
		l.Parent = head
	end
	-- health bar
	local bb = Instance.new("BillboardGui")
	bb.Name = "HP"
	bb.Size = UDim2.new(3 * s, 0, 0.35, 0)
	bb.StudsOffset = Vector3.new(0, 2.6 * s, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 140
	bb.Adornee = head
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.new(0, 0, 0)
	bg.BorderSizePixel = 0
	bg.Parent = bb
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = kind == "boss" and C(220, 60, 255) or C(80, 230, 90)
	fill.BorderSizePixel = 0
	fill.Parent = bg
	bb.Parent = head
	return m
end

return Rig
