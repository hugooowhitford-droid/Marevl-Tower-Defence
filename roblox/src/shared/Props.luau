-- Hand-built extras for heroes whose signature item is not in the Roblox catalog:
-- the Infinity Gauntlet, Thor's hammer, Wolverine's claws, the Human Torch's flames, and so on.
-- Everything is made from parts and welded to the avatar, so it moves with the hero.
local Props = {}

local C = Color3.fromRGB
local GOLD = C(232, 185, 60)

local function stick(model: Model, partName: string, offset: CFrame, props: { [string]: any }): BasePart?
	local base = model:FindFirstChild(partName)
	if not (base and base:IsA("BasePart")) then return nil end
	local p = Instance.new("Part")
	p.Name = "Prop"
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.CFrame = base.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = base
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end

local function sizeOf(model: Model, name: string): Vector3
	local p = model:FindFirstChild(name)
	return (p and p:IsA("BasePart")) and p.Size or Vector3.new(1, 1, 1)
end

local function light(parent: Instance?, color: Color3, range: number, brightness: number?)
	if not parent then return end
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness or 1.5
	l.Parent = parent
end

-- glowing wisps around a body part (magic hands, sparks, embers)
local function wisps(model: Model, partName: string, c1: Color3, c2: Color3, rate: number?, size: number?, up: number?)
	local p = model:FindFirstChild(partName)
	if not p then return end
	local e = Instance.new("ParticleEmitter")
	e.Name = "Wisps"
	e.Color = ColorSequence.new(c1, c2)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 0.35), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.4, 0.9)
	e.Speed = NumberRange.new(0.5, 1.5)
	e.Acceleration = Vector3.new(0, up or 2, 0)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = rate or 14
	e.Parent = p
end

local function fire(model: Model, partName: string, size: number, heat: number?)
	local p = model:FindFirstChild(partName)
	if not p then return end
	local f = Instance.new("Fire")
	f.Size = size
	f.Heat = heat or 8
	f.Color = C(255, 140, 30)
	f.SecondaryColor = C(255, 40, 0)
	f.Parent = p
end

-- a glowing ring of small segments (Doctor Strange's spell shields)
local function ring(model: Model, partName: string, offset: CFrame, radius: number, n: number, color: Color3)
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		local seg = 2 * math.pi * radius / n * 1.05
		stick(model, partName, offset * CFrame.Angles(0, 0, a) * CFrame.new(radius, 0, 0), {
			Size = Vector3.new(0.07, seg, 0.07),
			Material = Enum.Material.Neon,
			Color = color,
			Transparency = 0.1,
		})
	end
end

local function claws(model: Model, hand: string)
	local s = sizeOf(model, hand)
	for _, z in { -0.32, 0, 0.32 } do
		stick(model, hand, CFrame.new(0, -s.Y / 2 - 0.5, z * s.Z), {
			Size = Vector3.new(0.06, 1.1, 0.06),
			Material = Enum.Material.Metal,
			Color = C(215, 220, 228),
			Reflectance = 0.35,
		})
	end
end

local BUILD: { [string]: (Model) -> () } = {}

-- Thanos: a big golden Infinity Gauntlet with all six stones, easy to see from far away
BUILD.nebulos = function(m)
	local s = sizeOf(m, "LeftHand")
	-- a chunky golden glove over the fist, and a cuff up the forearm
	local gy = math.max(s.Y * 2.4, 0.9)
	local g = stick(m, "LeftHand", CFrame.new(0, -gy / 2 + s.Y / 2, 0), {
		Size = Vector3.new(s.X * 1.4, gy, s.Z * 1.4),
		Material = Enum.Material.Metal,
		Color = GOLD,
		Reflectance = 0.25,
	})
	local arm = sizeOf(m, "LeftLowerArm")
	stick(m, "LeftLowerArm", CFrame.new(0, -arm.Y * 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(arm.Y * 0.7, arm.X * 1.25, arm.X * 1.25),
		Material = Enum.Material.Metal,
		Color = GOLD,
		Reflectance = 0.25,
	})
	local stones = { C(40, 120, 255), C(255, 220, 40), C(230, 30, 40), C(160, 60, 255), C(40, 220, 90) }
	local back = -s.X * 0.72
	for i, col in stones do
		stick(m, "LeftHand", CFrame.new(back, -gy + s.Y / 2 + 0.12, (i - 3) * s.Z * 0.28), {
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * s.Z * 0.3,
			Material = Enum.Material.Neon,
			Color = col,
		})
	end
	-- the Soul Stone sits in the middle of the back of the hand
	local soul = stick(m, "LeftHand", CFrame.new(back - 0.02, -gy / 2 + s.Y / 2, 0), {
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * s.Z * 0.5,
		Material = Enum.Material.Neon,
		Color = C(255, 140, 30),
	})
	light(soul or g, C(255, 190, 90), 9, 2)
end

-- Thor: Mjolnir in his right hand, crackling with lightning
BUILD.thunder_lord = function(m)
	stick(m, "RightHand", CFrame.new(0, -0.55, 0) * CFrame.Angles(0, 0, math.rad(90)), {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.3, 0.24, 0.24),
		Material = Enum.Material.Fabric,
		Color = C(92, 58, 36),
	})
	local head = stick(m, "RightHand", CFrame.new(0, -1.35, 0), {
		Size = Vector3.new(0.75, 0.7, 1.25),
		Material = Enum.Material.Metal,
		Color = C(150, 155, 165),
		Reflectance = 0.2,
	})
	if head then
		local e = Instance.new("ParticleEmitter")
		e.Name = "Lightning"
		e.Color = ColorSequence.new(C(190, 230, 255), C(90, 160, 255))
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(0.1, 0.25)
		e.Speed = NumberRange.new(4, 8)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rate = 12
		e.Parent = head
		light(head, C(140, 200, 255), 7, 1.2)
	end
end

-- Wolverine: three adamantium claws out of each fist
BUILD.slayer = function(m)
	claws(m, "RightHand")
	claws(m, "LeftHand")
end

-- Human Torch: flame on!
BUILD.magma_man = function(m)
	fire(m, "UpperTorso", 5, 9)
	fire(m, "Head", 4, 10)
	fire(m, "LeftHand", 2)
	fire(m, "RightHand", 2)
	fire(m, "LeftFoot", 1.5)
	fire(m, "RightFoot", 1.5)
	light(m:FindFirstChild("UpperTorso"), C(255, 140, 40), 14, 2.5)
end

-- Ghost Rider: a burning skull
BUILD.wraithwheel = function(m)
	fire(m, "Head", 4, 12)
	light(m:FindFirstChild("Head"), C(255, 120, 30), 9, 1.6)
end

-- Phoenix: fire bird embers
BUILD.phoenix_spirit = function(m)
	wisps(m, "UpperTorso", C(255, 210, 80), C(255, 70, 20), 20, 0.45, 4)
	light(m:FindFirstChild("UpperTorso"), C(255, 130, 40), 10, 1.6)
end

-- Doctor Strange: two orange spell shields
BUILD.supreme_wizard = function(m)
	local orange = C(255, 150, 30)
	for _, hand in { "RightHand", "LeftHand" } do
		local off = CFrame.new(0, -0.2, -0.55)
		ring(m, hand, off, 0.75, 14, orange)
		ring(m, hand, off, 0.45, 10, orange)
		wisps(m, hand, C(255, 200, 90), orange, 10, 0.25, 0)
	end
	light(m:FindFirstChild("RightHand"), orange, 8, 1.5)
end

-- Doctor Doom: green magic in both hands
BUILD.doctor_mystic = function(m)
	wisps(m, "RightHand", C(150, 255, 120), C(30, 180, 60), 16, 0.35, 1)
	wisps(m, "LeftHand", C(150, 255, 120), C(30, 180, 60), 16, 0.35, 1)
	light(m:FindFirstChild("RightHand"), C(80, 255, 110), 8, 1.4)
end

-- Scarlet Witch: red chaos magic
BUILD.scarlet_hex = function(m)
	wisps(m, "RightHand", C(255, 80, 110), C(170, 0, 40), 18, 0.4, 1)
	wisps(m, "LeftHand", C(255, 80, 110), C(170, 0, 40), 18, 0.4, 1)
	light(m:FindFirstChild("UpperTorso"), C(255, 50, 80), 9, 1.4)
end

-- Loki: green illusions
BUILD.mirage_king = function(m)
	wisps(m, "RightHand", C(160, 255, 150), C(20, 120, 40), 12, 0.3, 1)
	wisps(m, "UpperTorso", C(255, 230, 120), C(40, 160, 70), 6, 0.3, 2)
end

-- Storm: lightning in her hands
BUILD.thunder_controller = function(m)
	wisps(m, "RightHand", C(230, 245, 255), C(120, 180, 255), 18, 0.25, 0)
	wisps(m, "LeftHand", C(230, 245, 255), C(120, 180, 255), 18, 0.25, 0)
	light(m:FindFirstChild("UpperTorso"), C(170, 210, 255), 8, 1.2)
end

-- Black Panther: purple kinetic energy
BUILD.black_fang = function(m)
	wisps(m, "RightHand", C(200, 140, 255), C(110, 40, 220), 10, 0.25, 0)
	wisps(m, "LeftHand", C(200, 140, 255), C(110, 40, 220), 10, 0.25, 0)
end

-- Iron Man: arc reactor and repulsors
BUILD.iron_guardian = function(m)
	local t = sizeOf(m, "UpperTorso")
	local core = stick(m, "UpperTorso", CFrame.new(0, t.Y * 0.12, -t.Z / 2 - 0.02) * CFrame.Angles(0, math.rad(90), 0), {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.08, 0.5, 0.5),
		Material = Enum.Material.Neon,
		Color = C(140, 240, 255),
	})
	light(core, C(120, 230, 255), 7, 1.5)
	for _, hand in { "RightHand", "LeftHand" } do
		stick(m, hand, CFrame.new(0, -0.05, 0), {
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 0.3,
			Material = Enum.Material.Neon,
			Color = C(170, 245, 255),
			Transparency = 0.2,
		})
	end
end

-- Vision: the Mind Stone on his forehead
BUILD.synthon = function(m)
	local h = sizeOf(m, "Head")
	local gem = stick(m, "Head", CFrame.new(0, h.Y * 0.28, -h.Z / 2 + 0.02), {
		Size = Vector3.new(0.3, 0.22, 0.1),
		Material = Enum.Material.Neon,
		Color = C(255, 220, 40),
	})
	light(gem, C(255, 220, 60), 6, 1.2)
end

-- Gambit: a charged playing card
BUILD.deck_of_cards = function(m)
	local card = stick(m, "RightHand", CFrame.new(0, -0.45, -0.1) * CFrame.Angles(math.rad(-20), 0, 0), {
		Size = Vector3.new(0.04, 0.55, 0.38),
		Material = Enum.Material.Neon,
		Color = C(255, 70, 200),
	})
	light(card, C(255, 60, 200), 6, 1.4)
end

-- Sentry: a golden glow
BUILD.sentinel = function(m)
	wisps(m, "UpperTorso", C(255, 240, 160), C(255, 190, 40), 10, 0.4, 3)
	light(m:FindFirstChild("UpperTorso"), C(255, 220, 110), 12, 1.6)
end

-- Invisible Woman: a shimmering force field around her hands
BUILD.mrs_tide = function(m)
	wisps(m, "RightHand", C(200, 235, 255), C(80, 150, 255), 10, 0.3, 0)
	wisps(m, "LeftHand", C(200, 235, 255), C(80, 150, 255), 10, 0.3, 0)
end

-- Groot: little leaves drifting off him
BUILD.bloomroot = function(m)
	wisps(m, "Head", C(150, 230, 90), C(60, 150, 40), 4, 0.3, -1)
end

function Props.add(model: Model, hero: any)
	local f = BUILD[hero.id]
	if f then
		local ok, err = pcall(f, model)
		if not ok then warn("[Props]", hero.id, err) end
	end
end

-- extra changes when a hero evolves
local EVOLVE: { [string]: (Model) -> () } = {}

-- Mrs. Invisible: half see-through
EVOLVE.mrs_tide = function(m)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Name ~= "RarityRing" then
			p.Transparency = math.max(p.Transparency, 0.5)
		elseif p:IsA("Decal") then
			p.Transparency = 0.5
		end
	end
end

-- Iron Spider: four golden spider legs out of the back
EVOLVE.vinestrider = function(m)
	local t = sizeOf(m, "UpperTorso")
	for _, side in { -1, 1 } do
		for _, tilt in { 25, 60 } do
			stick(m, "UpperTorso", CFrame.new(side * 0.3, t.Y * 0.1, t.Z / 2 + 0.1) * CFrame.Angles(math.rad(-30), 0, math.rad(side * tilt)) * CFrame.new(0, 1.1, 0), {
				Size = Vector3.new(0.12, 2.2, 0.12),
				Material = Enum.Material.Metal,
				Color = GOLD,
				Reflectance = 0.3,
			})
		end
	end
end

function Props.evolve(model: Model, hero: any)
	local f = EVOLVE[hero.id]
	if f then
		local ok, err = pcall(f, model)
		if not ok then warn("[Props]", hero.id, err) end
	end
end

return Props
