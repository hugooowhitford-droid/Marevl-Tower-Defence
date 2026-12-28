--!strict
-- Builds a chapter's battlefield on the client: smooth terrain, the stone road the Gloom walks,
-- the spawn rift, the city gate, themed scenery, lighting and ambient particles.
-- Only the player's own client builds it, so big maps cost the server nothing.
local Lighting = game:GetService("Lighting")
local Config = require(script.Parent.Parent.Modules.Config)
local Color = require(script.Parent.Parent.Modules.Color)

local MapBuilder = {}

local M = Enum.Material
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local C3 = Color3.fromRGB
local CELL = Config.CELL
local W, D = Config.COLS * CELL, Config.ROWS * CELL -- 175 x 112 studs

type Theme = { [string]: any }

local THEMES: { [string]: Theme } = {
	grass = {
		ground = M.Grass, ground2 = M.LeafyGrass, rock = M.Rock, road = M.Cobblestone, roadC = C3(150, 140, 125), kerb = C3(120, 112, 100),
		grassC = C3(96, 160, 74), leafC = C3(80, 140, 60), clock = 14.2, atmo = { 0.28, C3(199, 220, 255), C3(140, 170, 210), 0.6 },
		amb = C3(120, 125, 135), outdoor = C3(140, 140, 150), cc = { 0.04, 0.1, C3(255, 250, 240) }, sky = "day",
		props = { "tree", "tree", "bush", "rock", "flowers", "tree" }, far = "hills", particle = "fireflies", water = C3(80, 160, 210),
	},
	snow = {
		ground = M.Snow, ground2 = M.Glacier, rock = M.Rock, road = M.Slate, roadC = C3(120, 130, 145), kerb = C3(90, 100, 115),
		clock = 15.5, atmo = { 0.38, C3(220, 235, 255), C3(170, 195, 230), 1.2 }, amb = C3(140, 150, 170), outdoor = C3(160, 170, 190),
		cc = { 0.02, 0.05, C3(235, 245, 255) }, sky = "day", props = { "pine", "pine", "icecrystal", "rock", "snowman", "pine" },
		far = "mountains", particle = "snow", water = C3(150, 200, 230),
	},
	sand = {
		ground = M.Sand, ground2 = M.Sandstone, rock = M.Sandstone, road = M.Sandstone, roadC = C3(196, 160, 110), kerb = C3(160, 120, 80),
		clock = 16.6, atmo = { 0.32, C3(255, 214, 160), C3(230, 170, 110), 1.8 }, amb = C3(150, 120, 100), outdoor = C3(170, 140, 110),
		cc = { 0.05, 0.12, C3(255, 235, 210) }, sky = "dusk", props = { "cactus", "cactus", "rock", "bones", "palm", "rock" },
		far = "dunes", particle = "dust", water = C3(70, 170, 190),
	},
	city = {
		ground = M.Concrete, ground2 = M.Pavement, rock = M.Slate, road = M.Asphalt, roadC = C3(55, 58, 66), kerb = C3(150, 150, 160),
		clock = 20.3, atmo = { 0.42, C3(120, 110, 200), C3(90, 60, 160), 0.5 }, amb = C3(90, 80, 120), outdoor = C3(90, 85, 120),
		cc = { 0, 0.2, C3(230, 220, 255) }, sky = "night", props = { "lamp", "crate", "hydrant", "bin", "sign", "crate" },
		far = "city", particle = "rain", water = C3(40, 60, 100),
	},
	void = {
		ground = M.Basalt, ground2 = M.CrackedLava, rock = M.Slate, road = M.Slate, roadC = C3(70, 60, 90), kerb = C3(110, 80, 160),
		clock = 0.5, atmo = { 0.45, C3(60, 30, 90), C3(120, 60, 180), 0.8 }, amb = C3(80, 60, 110), outdoor = C3(70, 55, 100),
		cc = { -0.02, 0.25, C3(235, 215, 255) }, sky = "void", props = { "voidcrystal", "voidcrystal", "rock", "ruin", "voidcrystal" },
		far = "spires", particle = "motes", water = C3(110, 40, 160),
	},
	sky = {
		ground = M.Grass, ground2 = M.LeafyGrass, rock = M.Limestone, road = M.Marble, roadC = C3(235, 230, 220), kerb = C3(210, 190, 140),
		grassC = C3(120, 190, 100), clock = 10.5, atmo = { 0.2, C3(230, 240, 255), C3(200, 220, 255), 2 }, amb = C3(150, 160, 175),
		outdoor = C3(170, 175, 190), cc = { 0.05, 0.08, C3(250, 250, 255) }, sky = "day", props = { "pillar", "tree", "windmill", "pillar", "bush" },
		far = "clouds", particle = "feathers", island = true,
	},
	reef = {
		ground = M.Sand, ground2 = M.Salt, rock = M.Rock, road = M.Pavement, roadC = C3(130, 170, 170), kerb = C3(90, 140, 150),
		clock = 13, atmo = { 0.5, C3(40, 150, 190), C3(20, 120, 170), 0.3 }, amb = C3(70, 120, 150), outdoor = C3(80, 140, 170),
		cc = { 0, 0.15, C3(200, 240, 255) }, sky = "deep", props = { "coral", "kelp", "coral", "shell", "rock", "kelp" },
		far = "reefwall", particle = "bubbles",
	},
	factory = {
		ground = M.DiamondPlate, ground2 = M.CorrodedMetal, rock = M.Metal, road = M.Metal, roadC = C3(90, 92, 98), kerb = C3(230, 180, 40),
		clock = 18.4, atmo = { 0.4, C3(200, 160, 120), C3(160, 110, 70), 0.6 }, amb = C3(120, 100, 80), outdoor = C3(130, 110, 90),
		cc = { 0, 0.12, C3(255, 235, 215) }, sky = "smog", props = { "gear", "pipe", "crate", "barrel", "gear" },
		far = "chimneys", particle = "sparks",
	},
	dream = {
		ground = M.Grass, ground2 = M.Glass, rock = M.Pebble, road = M.SmoothPlastic, roadC = C3(255, 215, 240), kerb = C3(190, 160, 255),
		grassC = C3(230, 150, 220), leafC = C3(160, 220, 255), clock = 21.5, atmo = { 0.35, C3(255, 190, 240), C3(170, 140, 255), 1 },
		amb = C3(150, 120, 170), outdoor = C3(160, 130, 190), cc = { 0.05, 0.25, C3(255, 235, 255) }, sky = "dream",
		props = { "candytree", "mushroom", "star", "candytree", "cloudpuff" }, far = "candyhills", particle = "sparkles",
	},
}
MapBuilder.THEMES = THEMES

----------------------------------------------------------------------------------------------------
-- small helpers
----------------------------------------------------------------------------------------------------
type Ctx = { model: Model, origin: Vector3, rng: Random, th: Theme, q: number, parts: number }

local function part(ctx: Ctx, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material?, shape: Enum.PartType?, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or M.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.CastShadow = size.Magnitude > 3
	p.Parent = parent or ctx.model
	ctx.parts += 1
	return p
end

local function ell(ctx: Ctx, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material?): Part
	local p = part(ctx, cf, size, color, mat)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function cyl(ctx: Ctx, a: Vector3, b: Vector3, d: number, color: Color3, mat: Enum.Material?): Part
	local cf = CFrame.lookAt((a + b) / 2, b + V3(1e-4, 0, 1e-4)) * ANG(0, math.pi / 2, 0)
	return part(ctx, cf, V3((b - a).Magnitude, d, d), color, mat, Enum.PartType.Cylinder)
end

local function ball(ctx: Ctx, pos: Vector3, d: number, c: Color3, mat: Enum.Material?): Part
	return part(ctx, CF(pos), V3(d, d, d), c, mat, Enum.PartType.Ball)
end

local function neon(p: BasePart, c: Color3): BasePart
	p.Material = M.Neon
	p.Color = c
	p.CastShadow = false
	return p
end

local function light(p: BasePart, c: Color3, range: number, bright: number?)
	local l = Instance.new("PointLight")
	l.Color = c
	l.Range = range
	l.Brightness = bright or 1.5
	l.Shadows = false
	l.Parent = p
end

local function jitter(ctx: Ctx, c: Color3, amt: number): Color3
	return Color.shade(c, (ctx.rng:NextNumber() - 0.5) * amt)
end

local function emitter(parent: Instance, o: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	for k, v in o do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	square = "rbxasset://textures/particles/SquareParticle.png",
}
MapBuilder.TEX = TEX

----------------------------------------------------------------------------------------------------
-- scenery pieces (each sits on the ground at pos)
----------------------------------------------------------------------------------------------------
local PROPS: { [string]: (ctx: Ctx, pos: Vector3, s: number) -> () } = {}

PROPS.tree = function(ctx, pos, s)
	local trunk = C3(110, 78, 50)
	cyl(ctx, pos, pos + V3(0, 5 * s, 0), 1.1 * s, trunk, M.Wood)
	cyl(ctx, pos + V3(0, 3 * s, 0), pos + V3(1.4 * s, 5 * s, 0), 0.5 * s, trunk, M.Wood)
	local leaf = ctx.th.leafC or C3(80, 140, 60)
	for i = 1, 4 do
		local o = V3(ctx.rng:NextNumber(-1.4, 1.4), ctx.rng:NextNumber(0, 1.8), ctx.rng:NextNumber(-1.4, 1.4)) * s
		local r = ctx.rng:NextNumber(2.6, 3.6) * s
		ell(ctx, CF(pos + V3(0, 6.2 * s, 0) + o), V3(r, r * 0.85, r), jitter(ctx, leaf, 0.2), M.LeafyGrass)
		if i == 1 and ctx.q >= 2 and ctx.th.particle == "fireflies" and ctx.rng:NextNumber() < 0.3 then
			local f = ball(ctx, pos + V3(0, 9 * s, 0), 0.3, C3(255, 240, 150))
			neon(f, C3(255, 240, 150))
		end
	end
end

PROPS.pine = function(ctx, pos, s)
	cyl(ctx, pos, pos + V3(0, 3 * s, 0), 0.9 * s, C3(95, 70, 50), M.Wood)
	for i = 0, 3 do
		local r = (4.2 - i * 0.9) * s
		local y = (2.2 + i * 2) * s
		-- tiers of flattened, drooping needles
		local c = jitter(ctx, C3(50, 95, 70), 0.1)
		ell(ctx, CF(pos + V3(0, y, 0)), V3(r * 2, r * 1.1, r * 2), c, M.Grass)
		-- snow on the branches
		if ctx.th.ground == M.Snow then
			ell(ctx, CF(pos + V3(0, y + 0.45 * s, 0)), V3(r * 1.6, 0.6 * s, r * 1.6), C3(245, 250, 255), M.Snow)
		end
	end
end

PROPS.bush = function(ctx, pos, s)
	for _ = 1, 3 do
		local o = V3(ctx.rng:NextNumber(-1, 1), 0, ctx.rng:NextNumber(-1, 1)) * s
		local r = ctx.rng:NextNumber(1.6, 2.4) * s
		ell(ctx, CF(pos + o + V3(0, r * 0.35, 0)), V3(r, r * 0.8, r), jitter(ctx, ctx.th.leafC or C3(80, 140, 60), 0.25), M.LeafyGrass)
	end
	if ctx.rng:NextNumber() < 0.5 then
		for _ = 1, 3 do
			ball(ctx, pos + V3(ctx.rng:NextNumber(-1.2, 1.2), 1.4, ctx.rng:NextNumber(-1.2, 1.2)) * s, 0.4 * s, C3(255, 90, 110))
		end
	end
end

PROPS.rock = function(ctx, pos, s)
	local c = jitter(ctx, C3(130, 125, 120), 0.15)
	if ctx.th.rock == M.Sandstone then
		c = jitter(ctx, C3(190, 150, 105), 0.15)
	elseif ctx.th.rock == M.Slate then
		c = jitter(ctx, C3(70, 65, 85), 0.15)
	end
	for i = 1, 3 do
		local r = ctx.rng:NextNumber(1.2, 2.6) * s / i ^ 0.3
		part(ctx, CF(pos + V3(ctx.rng:NextNumber(-1.2, 1.2) * s, r * 0.3, ctx.rng:NextNumber(-1.2, 1.2) * s)) * ANG(ctx.rng:NextNumber(0, 1), ctx.rng:NextNumber(0, 6), ctx.rng:NextNumber(0, 1)), V3(r, r * 0.8, r * 1.1), c, ctx.th.rock)
	end
end

PROPS.flowers = function(ctx, pos, s)
	local cols = { C3(255, 120, 150), C3(255, 220, 90), C3(190, 140, 255), C3(255, 255, 255) }
	for _ = 1, 7 do
		local p = pos + V3(ctx.rng:NextNumber(-2, 2), 0, ctx.rng:NextNumber(-2, 2)) * s
		cyl(ctx, p, p + V3(0, 0.8 * s, 0), 0.12 * s, C3(70, 140, 60))
		ball(ctx, p + V3(0, 0.9 * s, 0), 0.45 * s, cols[ctx.rng:NextInteger(1, #cols)])
	end
end

PROPS.icecrystal = function(ctx, pos, s)
	for i = 1, 4 do
		local h = ctx.rng:NextNumber(2.5, 6) * s
		local p = part(ctx, CF(pos + V3(ctx.rng:NextNumber(-1.2, 1.2) * s, h / 2 - 0.3, ctx.rng:NextNumber(-1.2, 1.2) * s)) * ANG(ctx.rng:NextNumber(-0.3, 0.3), ctx.rng:NextNumber(0, 6), ctx.rng:NextNumber(-0.3, 0.3)), V3(1.1, h, 1.1) * V3(s, 1, s), C3(170, 225, 255), M.Glass)
		p.Transparency = 0.25
		p.Reflectance = 0.2
		if i == 1 and ctx.q >= 2 then
			light(p, C3(150, 210, 255), 10, 1)
		end
	end
end

PROPS.snowman = function(ctx, pos, s)
	ball(ctx, pos + V3(0, 1.3 * s, 0), 2.8 * s, C3(245, 250, 255), M.Snow)
	ball(ctx, pos + V3(0, 3.2 * s, 0), 2.0 * s, C3(245, 250, 255), M.Snow)
	ball(ctx, pos + V3(0, 4.6 * s, 0), 1.4 * s, C3(245, 250, 255), M.Snow)
	cyl(ctx, pos + V3(0, 4.7 * s, -0.6 * s), pos + V3(0, 4.6 * s, -1.4 * s), 0.25 * s, C3(255, 140, 40))
	part(ctx, CF(pos + V3(0, 5.6 * s, 0)), V3(1.1, 0.9, 1.1) * s, C3(30, 30, 35), M.Fabric)
	part(ctx, CF(pos + V3(0, 5.15 * s, 0)), V3(1.6, 0.1, 1.6) * s, C3(30, 30, 35), M.Fabric)
end

PROPS.cactus = function(ctx, pos, s)
	local g = jitter(ctx, C3(80, 140, 70), 0.15)
	local h = ctx.rng:NextNumber(4, 6.5) * s
	cyl(ctx, pos, pos + V3(0, h, 0), 1.3 * s, g, M.Grass)
	ball(ctx, pos + V3(0, h, 0), 1.3 * s, g, M.Grass)
	for _, side in { -1, 1 } do
		if ctx.rng:NextNumber() < 0.8 then
			local y = ctx.rng:NextNumber(1.8, 3.2) * s
			local a = pos + V3(side * 0.5 * s, y, 0)
			local b = a + V3(side * 1.3 * s, 0, 0)
			cyl(ctx, a, b, 0.75 * s, g, M.Grass)
			cyl(ctx, b, b + V3(0, 1.6 * s, 0), 0.75 * s, g, M.Grass)
			ball(ctx, b + V3(0, 1.6 * s, 0), 0.75 * s, g, M.Grass)
		end
	end
	if ctx.rng:NextNumber() < 0.4 then
		ball(ctx, pos + V3(0, h + 0.6 * s, 0), 0.6 * s, C3(255, 120, 160))
	end
end

PROPS.palm = function(ctx, pos, s)
	local top = pos + V3(1.2 * s, 7 * s, 0)
	for i = 0, 5 do
		local a = pos:Lerp(top, i / 6) + V3(math.sin(i / 6 * math.pi) * 0.4 * s, 0, 0)
		local b = pos:Lerp(top, (i + 1) / 6) + V3(math.sin((i + 1) / 6 * math.pi) * 0.4 * s, 0, 0)
		cyl(ctx, a, b, (0.85 - i * 0.05) * s, C3(150, 115, 75), M.Wood)
	end
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local tip = top + V3(math.cos(a) * 3.4 * s, -1.2 * s, math.sin(a) * 3.4 * s)
		local leaf = part(ctx, CFrame.lookAt((top + tip) / 2, tip), V3(1.2 * s, 0.15 * s, (tip - top).Magnitude), C3(70, 150, 70), M.Grass)
		leaf.CastShadow = true
	end
	for i = 0, 2 do
		ball(ctx, top + V3(math.cos(i * 2) * 0.5, -0.5, math.sin(i * 2) * 0.5) * s, 0.7 * s, C3(110, 80, 40))
	end
end

PROPS.bones = function(ctx, pos, s)
	local bone = C3(235, 225, 200)
	ell(ctx, CF(pos + V3(0, 0.9 * s, 0)), V3(2.2, 1.8, 2.6) * s, bone)
	for _, side in { -1, 1 } do
		ball(ctx, pos + V3(side * 0.45 * s, 1.1 * s, -1.0 * s), 0.5 * s, C3(40, 30, 25))
	end
	for i = 0, 3 do
		local x = (i - 1.5) * 0.9 * s
		local a = pos + V3(x, 0.2, 2.2 * s)
		cyl(ctx, a, a + V3(0, 2.2 * s, 0.8 * s), 0.35 * s, bone)
	end
end

PROPS.lamp = function(ctx, pos, s)
	cyl(ctx, pos, pos + V3(0, 8 * s, 0), 0.4 * s, C3(40, 42, 50), M.Metal)
	cyl(ctx, pos + V3(0, 8 * s, 0), pos + V3(1.6 * s, 8.3 * s, 0), 0.3 * s, C3(40, 42, 50), M.Metal)
	local bulb = part(ctx, CF(pos + V3(1.8 * s, 7.9 * s, 0)), V3(1.0, 0.4, 0.8) * s, C3(255, 230, 170))
	neon(bulb, C3(255, 230, 170))
	light(bulb, C3(255, 220, 160), 22, 1.8)
end

PROPS.crate = function(ctx, pos, s)
	local c = jitter(ctx, C3(170, 120, 70), 0.15)
	local n = ctx.rng:NextInteger(1, 3)
	for i = 1, n do
		local sz = ctx.rng:NextNumber(1.8, 2.6) * s
		local p = pos + V3(ctx.rng:NextNumber(-1, 1) * s, sz / 2 + (i == 3 and 2.2 * s or 0), ctx.rng:NextNumber(-1, 1) * s)
		part(ctx, CF(p) * ANG(0, ctx.rng:NextNumber(0, 1), 0), V3(sz, sz, sz), c, M.WoodPlanks)
	end
end

PROPS.hydrant = function(ctx, pos, s)
	cyl(ctx, pos, pos + V3(0, 1.8 * s, 0), 0.9 * s, C3(220, 40, 40), M.Metal)
	ball(ctx, pos + V3(0, 1.8 * s, 0), 0.95 * s, C3(220, 40, 40), M.Metal)
	cyl(ctx, pos + V3(-0.7, 1.2, 0) * s, pos + V3(0.7, 1.2, 0) * s, 0.45 * s, C3(230, 200, 60), M.Metal)
	PROPS.bin(ctx, pos + V3(2.4 * s, 0, 0.6 * s), s * 0.9)
end

PROPS.bin = function(ctx, pos, s)
	cyl(ctx, pos, pos + V3(0, 2.4 * s, 0), 1.6 * s, C3(60, 110, 80), M.Metal)
	cyl(ctx, pos + V3(0, 2.4 * s, 0), pos + V3(0, 2.6 * s, 0), 1.75 * s, C3(50, 90, 65), M.Metal)
end

PROPS.sign = function(ctx, pos, s)
	cyl(ctx, pos, pos + V3(0, 6 * s, 0), 0.35 * s, C3(60, 60, 70), M.Metal)
	local cols = { C3(255, 60, 150), C3(60, 220, 255), C3(255, 210, 60), C3(130, 255, 120) }
	local c = cols[ctx.rng:NextInteger(1, #cols)]
	local b = part(ctx, CF(pos + V3(0, 6.5 * s, 0)), V3(4.2, 2.2, 0.4) * s, C3(25, 25, 35), M.Metal)
	local face = part(ctx, b.CFrame * CF(0, 0, -0.25 * s), V3(3.6, 1.6, 0.1) * s, c)
	neon(face, c)
	light(face, c, 14, 1.2)
end

PROPS.voidcrystal = function(ctx, pos, s)
	local c = (ctx.rng:NextNumber() < 0.5) and C3(170, 90, 255) or C3(255, 80, 200)
	for i = 1, 3 do
		local h = ctx.rng:NextNumber(3, 7) * s
		local p = part(ctx, CF(pos + V3(ctx.rng:NextNumber(-1, 1) * s, h / 2 - 0.4, ctx.rng:NextNumber(-1, 1) * s)) * ANG(ctx.rng:NextNumber(-0.4, 0.4), ctx.rng:NextNumber(0, 6), ctx.rng:NextNumber(-0.4, 0.4)), V3(1.2 * s, h, 1.2 * s), c, M.Glass)
		p.Transparency = 0.15
		if i == 1 then
			local core = part(ctx, p.CFrame, V3(0.5 * s, h * 0.8, 0.5 * s), c)
			neon(core, c)
			if ctx.q >= 2 then
				light(core, c, 14, 1.5)
			end
		end
	end
end

PROPS.ruin = function(ctx, pos, s)
	local st = C3(80, 75, 95)
	for i = 0, 2 do
		local h = ctx.rng:NextNumber(2, 6) * s
		part(ctx, CF(pos + V3((i - 1) * 2.2 * s, h / 2, 0)) * ANG(0, 0, ctx.rng:NextNumber(-0.15, 0.15)), V3(1.6 * s, h, 1.6 * s), st, M.Slate)
	end
	part(ctx, CF(pos + V3(0, 0.3, 1.5 * s)) * ANG(0, 0.3, 0.1), V3(5 * s, 0.6, 1.4 * s), st, M.Slate)
end

PROPS.pillar = function(ctx, pos, s)
	local white = C3(240, 236, 228)
	part(ctx, CF(pos + V3(0, 0.4, 0)), V3(3, 0.8, 3) * V3(s, 1, s), white, M.Marble)
	local h = ctx.rng:NextNumber(5, 8) * s
	part(ctx, CF(pos + V3(0, 0.8 + h / 2, 0)) * ANG(0, 0, math.pi / 2), V3(h, 2 * s, 2 * s), white, M.Marble, Enum.PartType.Cylinder)
	if ctx.rng:NextNumber() < 0.6 then
		part(ctx, CF(pos + V3(0, 1.1 + h, 0)), V3(2.8, 0.6, 2.8) * V3(s, 1, s), C3(220, 190, 120), M.Marble)
	end
	for _ = 1, 2 do
		ell(ctx, CF(pos + V3(ctx.rng:NextNumber(-1, 1), ctx.rng:NextNumber(1, h), -1) * V3(s, 1, s)), V3(1.2, 0.8, 0.8) * s, C3(90, 160, 80), M.LeafyGrass)
	end
end

PROPS.windmill = function(ctx, pos, s)
	cyl(ctx, pos, pos + V3(0, 7 * s, 0), 2.4 * s, C3(235, 225, 210), M.Plaster)
	local roof = ell(ctx, CF(pos + V3(0, 7.4 * s, 0)), V3(3, 2, 3) * s, C3(200, 80, 60), M.Slate)
	roof.CastShadow = true
	local hub = pos + V3(0, 6.5 * s, -1.5 * s)
	ball(ctx, hub, 0.7 * s, C3(90, 70, 50), M.Wood)
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.4
		local tip = hub + V3(math.cos(a) * 4 * s, math.sin(a) * 4 * s, 0)
		part(ctx, CFrame.lookAt((hub + tip) / 2, tip) * ANG(0, 0, 0), V3(1.1 * s, 0.1, (tip - hub).Magnitude), C3(245, 240, 230), M.Fabric)
	end
end

PROPS.coral = function(ctx, pos, s)
	local cols = { C3(255, 110, 130), C3(255, 170, 80), C3(190, 110, 255), C3(80, 220, 200) }
	local c = cols[ctx.rng:NextInteger(1, #cols)]
	for _ = 1, 5 do
		local a = pos + V3(ctx.rng:NextNumber(-1, 1) * s, 0, ctx.rng:NextNumber(-1, 1) * s)
		local b = a + V3(ctx.rng:NextNumber(-1.2, 1.2), ctx.rng:NextNumber(2, 4), ctx.rng:NextNumber(-1.2, 1.2)) * s
		cyl(ctx, a, b, 0.5 * s, c)
		ball(ctx, b, 0.8 * s, Color.shade(c, 0.15))
	end
end

PROPS.kelp = function(ctx, pos, s)
	for k = 1, 3 do
		local base = pos + V3(ctx.rng:NextNumber(-1, 1) * s, 0, ctx.rng:NextNumber(-1, 1) * s)
		local h = ctx.rng:NextNumber(6, 10) * s
		for i = 0, 4 do
			local a = base + V3(math.sin(i + k) * 0.5 * s, h * i / 5, 0)
			local b = base + V3(math.sin(i + 1 + k) * 0.5 * s, h * (i + 1) / 5, 0)
			cyl(ctx, a, b, 0.45 * s, Color.shade(C3(60, 150, 80), i * 0.04))
			part(ctx, CFrame.lookAt(b, b + V3(1, 0.6, 0)), V3(0.1, 0.6 * s, 1.6 * s), C3(80, 170, 90))
		end
	end
end

PROPS.shell = function(ctx, pos, s)
	ell(ctx, CF(pos + V3(0, 0.5 * s, 0)) * ANG(0, ctx.rng:NextNumber(0, 6), 0), V3(2.4, 1.2, 2.0) * s, C3(255, 220, 200))
	for i = -2, 2 do
		part(ctx, CF(pos + V3(i * 0.4 * s, 0.9 * s, 0)), V3(0.12, 0.3, 1.8) * s, C3(240, 170, 150))
	end
	ball(ctx, pos + V3(1.6 * s, 0.5 * s, 0.4 * s), 0.8 * s, C3(255, 250, 240), M.Glass).Reflectance = 0.3
end

PROPS.gear = function(ctx, pos, s)
	local c = (ctx.rng:NextNumber() < 0.5) and C3(190, 150, 70) or C3(150, 150, 160)
	local r = ctx.rng:NextNumber(2.2, 3.2) * s
	local center = pos + V3(0, r + 0.2, 0)
	local cf = CF(center) * ANG(0, ctx.rng:NextNumber(0, 6), 0)
	part(ctx, cf * ANG(0, math.pi / 2, 0), V3(0.8 * s, r * 2, r * 2), c, M.Metal, Enum.PartType.Cylinder)
	for i = 0, 9 do
		part(ctx, cf * ANG(0, 0, i * math.pi / 5) * CF(0, r + 0.25 * s, 0), V3(0.7 * s, 0.8 * s, 0.7 * s), c, M.Metal)
	end
	part(ctx, cf * ANG(0, math.pi / 2, 0), V3(0.9 * s, r * 0.7, r * 0.7), C3(60, 60, 65), M.Metal, Enum.PartType.Cylinder)
end

PROPS.pipe = function(ctx, pos, s)
	local c = C3(120, 125, 135)
	local a = pos + V3(-2.5 * s, 0.8, 0)
	local b = pos + V3(2.5 * s, 0.8, 0)
	cyl(ctx, a, b, 1.3 * s, c, M.Metal)
	cyl(ctx, b, b + V3(0, 6 * s, 0), 1.3 * s, c, M.Metal)
	ball(ctx, b, 1.3 * s, c, M.Metal)
	for _, p in { a, b + V3(0, 3 * s, 0) } do
		cyl(ctx, p - V3(0.2, 0, 0), p + V3(0.2, 0, 0), 1.6 * s, C3(200, 160, 40), M.Metal)
	end
	if ctx.q >= 2 then
		local top = part(ctx, CF(b + V3(0, 6 * s, 0)), V3(0.5, 0.5, 0.5), c)
		top.Transparency = 1
		emitter(top, { Texture = TEX.smoke, Rate = 3, Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(3, 5), Size = NumberSequence.new(1.5, 5), Transparency = NumberSequence.new(0.5, 1), Color = ColorSequence.new(C3(200, 200, 200)) })
	end
end

PROPS.barrel = function(ctx, pos, s)
	for i = 0, 1 do
		local p = pos + V3(i * 2 * s, 0, ctx.rng:NextNumber(-0.5, 0.5))
		cyl(ctx, p, p + V3(0, 2.6 * s, 0), 1.8 * s, (i == 0) and C3(200, 70, 40) or C3(60, 100, 160), M.Metal)
		local top = cyl(ctx, p + V3(0, 2.55 * s, 0), p + V3(0, 2.65 * s, 0), 1.5 * s, C3(255, 200, 40))
		if i == 0 then
			neon(top, C3(140, 255, 80))
		end
	end
end

PROPS.candytree = function(ctx, pos, s)
	local stick = C3(255, 250, 250)
	cyl(ctx, pos, pos + V3(0, 6 * s, 0), 0.6 * s, stick)
	for i = 0, 5 do
		local p = pos + V3(0, i * s, 0)
		cyl(ctx, p + V3(0, 0.3 * s, 0), p + V3(0, 0.55 * s, 0), 0.65 * s, C3(255, 80, 120))
	end
	local cols = { C3(255, 170, 220), C3(170, 220, 255), C3(255, 240, 160), C3(200, 170, 255) }
	local c = cols[ctx.rng:NextInteger(1, #cols)]
	ball(ctx, pos + V3(0, 7.4 * s, 0), 4.2 * s, c)
	for _ = 1, 5 do
		ball(ctx, pos + V3(ctx.rng:NextNumber(-1.8, 1.8), 7.4 + ctx.rng:NextNumber(-1.6, 1.6), ctx.rng:NextNumber(-1.8, 1.8)) * V3(s, 1, s), 0.6 * s, cols[ctx.rng:NextInteger(1, #cols)])
	end
end

PROPS.mushroom = function(ctx, pos, s)
	for i = 1, ctx.rng:NextInteger(1, 3) do
		local h = ctx.rng:NextNumber(1.5, 3.5) * s / i ^ 0.5
		local p = pos + V3((i - 1) * 1.4 * s, 0, (i - 1) * 0.6 * s)
		cyl(ctx, p, p + V3(0, h, 0), 0.7 * s, C3(250, 245, 235))
		local cap = ell(ctx, CF(p + V3(0, h, 0)), V3(3, 1.4, 3) * s / i ^ 0.4, (i % 2 == 1) and C3(255, 90, 140) or C3(120, 200, 255))
		if ctx.q >= 2 and i == 1 then
			cap.Material = M.Neon
			cap.Color = Color.mix(cap.Color, C3(255, 255, 255), 0.2)
			light(cap, cap.Color, 12, 1)
		end
		for _ = 1, 3 do
			ball(ctx, p + V3(ctx.rng:NextNumber(-0.8, 0.8), h + 0.55, ctx.rng:NextNumber(-0.8, 0.8)) * V3(s, 1, s), 0.4 * s, C3(255, 255, 255))
		end
	end
end

PROPS.star = function(ctx, pos, s)
	local c = C3(255, 230, 120)
	local center = pos + V3(0, 3.5 * s, 0)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local tip = center + V3(math.sin(a) * 2 * s, math.cos(a) * 2 * s, 0)
		local arm = part(ctx, CFrame.lookAt(center:Lerp(tip, 0.5), tip) , V3(0.8 * s, 0.6 * s, 2 * s), c)
		neon(arm, c)
	end
	cyl(ctx, pos, center, 0.25 * s, C3(200, 180, 255))
	light(part(ctx, CF(center), V3(0.2, 0.2, 0.2), c), c, 12, 1)
end

PROPS.cloudpuff = function(ctx, pos, s)
	for _ = 1, 4 do
		ball(ctx, pos + V3(ctx.rng:NextNumber(-2, 2), ctx.rng:NextNumber(1, 2.5), ctx.rng:NextNumber(-2, 2)) * s, ctx.rng:NextNumber(2, 3.2) * s, C3(255, 245, 255))
	end
end

----------------------------------------------------------------------------------------------------
-- the road
----------------------------------------------------------------------------------------------------
local function road(ctx: Ctx, path: any)
	local th = ctx.th
	local pts = path.points
	local h = 0.6
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local dir = (b - a).Unit
		local len = (b - a).Magnitude + CELL
		local cf = CFrame.lookAt((a + b) / 2 + V3(0, h / 2 - 0.25, 0), b + V3(0, h / 2 - 0.25, 0))
		part(ctx, cf, V3(CELL, h, len), th.roadC, th.road)
		-- raised kerbs on both sides
		for _, side in { -1, 1 } do
			part(ctx, cf * CF(side * (CELL / 2 + 0.25), 0.15, 0), V3(0.7, h + 0.3, len - 0.2), th.kerb, th.rock == M.Metal and M.Metal or M.Concrete)
		end
		-- worn centre stripe / stones for texture
		if ctx.q >= 2 then
			local n = math.floor(len / 5)
			for k = 1, n do
				local o = (k / (n + 1) - 0.5) * len
				local side = ctx.rng:NextNumber(-2, 2)
				local p = part(ctx, cf * CF(side, h / 2 + 0.02, o) * ANG(0, ctx.rng:NextNumber(0, 3), 0), V3(ctx.rng:NextNumber(0.8, 1.6), 0.08, ctx.rng:NextNumber(0.8, 1.6)), Color.shade(th.roadC, ctx.rng:NextNumber(-0.12, 0.05)), th.road)
				p.CastShadow = false
			end
			if th.road == M.Asphalt then
				for k = 0, math.floor(len / 6) do
					local dash = part(ctx, cf * CF(0, h / 2 + 0.03, (k * 6 + 2) - len / 2), V3(0.35, 0.05, 2.5), C3(240, 220, 120))
					dash.CastShadow = false
				end
			end
		end
		local _ = dir
	end
	-- corner caps so turns look solid
	for i = 2, #pts - 1 do
		part(ctx, CF(pts[i] + V3(0, h / 2 - 0.24, 0)), V3(CELL, h, CELL), th.roadC, th.road)
	end
end

----------------------------------------------------------------------------------------------------
-- the spawn rift and the city gate
----------------------------------------------------------------------------------------------------
local function rift(ctx: Ctx, at: Vector3, dir: Vector3)
	local cf = CFrame.lookAt(at - dir * 3 + V3(0, 6, 0), at - dir * 3 + V3(0, 6, 0) + dir)
	local dark = C3(30, 10, 50)
	local glow = C3(190, 90, 255)
	-- jagged rock frame
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2
		local p = cf * CF(math.cos(a) * 6.2, math.sin(a) * 6.2, 0)
		part(ctx, p * ANG(0, 0, a) * ANG(ctx.rng:NextNumber(-0.3, 0.3), 0, 0), V3(2.4, 3.2, 2.6), jitter(ctx, C3(55, 45, 70), 0.2), M.Slate)
	end
	local disc = part(ctx, cf * ANG(0, math.pi / 2, 0), V3(0.4, 11, 11), dark, M.Neon, Enum.PartType.Cylinder)
	disc.Name = "RiftCore"
	disc.Transparency = 0.1
	local ring = part(ctx, cf * CF(0, 0, -0.3) * ANG(0, math.pi / 2, 0), V3(0.3, 12, 12), glow, M.Neon, Enum.PartType.Cylinder)
	ring.Transparency = 0.45
	ring.Name = "RiftRing"
	light(disc, glow, 30, 3)
	if ctx.q >= 2 then
		emitter(disc, {
			Texture = TEX.spark, Rate = 40, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(2, 6),
			SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(1.2, 0), LightEmission = 1,
			Color = ColorSequence.new(glow, C3(255, 120, 220)),
		})
		emitter(disc, {
			Texture = TEX.smoke, Rate = 8, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(1, 3),
			Size = NumberSequence.new(3, 8), Transparency = NumberSequence.new(0.5, 1), Color = ColorSequence.new(C3(60, 20, 90)),
		})
	end
	-- cracked ground leading out of the rift
	for i = 1, 6 do
		local p = at + dir * (i * 2.2) + V3(ctx.rng:NextNumber(-2.5, 2.5), 0.38, 0)
		neon(part(ctx, CF(p) * ANG(0, ctx.rng:NextNumber(0, 3), 0), V3(0.25, 0.06, ctx.rng:NextNumber(1.5, 3)), glow), glow).Transparency = 0.3
	end
end

local function gate(ctx: Ctx, at: Vector3, dir: Vector3)
	local stone = C3(205, 198, 182)
	local dark = Color.shade(stone, -0.25)
	local roof = C3(60, 90, 170)
	local base = CFrame.lookAt(at + dir * 2, at + dir * 3)
	-- wall across the road with an arch, two round towers
	for _, side in { -1, 1 } do
		local wcf = base * CF(side * 13, 5, 0)
		part(ctx, wcf, V3(16, 10, 3.5), stone, M.Brick)
		for k = -3, 3 do
			part(ctx, wcf * CF(k * 2.2, 5.6, 0), V3(1.3, 1.4, 3.6), stone, M.Brick)
		end
		local tc = base * CF(side * 22, 0, 0)
		part(ctx, tc * CF(0, 7.5, 0) * ANG(0, 0, math.pi / 2), V3(15, 8, 8), stone, M.Brick, Enum.PartType.Cylinder)
		local cone = ell(ctx, tc * CF(0, 16.5, 0), V3(9.5, 7, 9.5), roof, M.Slate)
		cone.CastShadow = true
		local flagPole = cyl(ctx, (tc * CF(0, 19, 0)).Position, (tc * CF(0, 24, 0)).Position, 0.25, C3(80, 70, 60))
		local flag = part(ctx, tc * CF(1.3, 23, 0), V3(2.4, 1.5, 0.1), C3(255, 200, 40), M.Fabric)
		flag.Name = "Flag"
		local _ = flagPole
		for k = 0, 3 do
			local wnd = part(ctx, tc * ANG(0, k * math.pi / 2 + math.pi / 4, 0) * CF(0, 10, -4), V3(0.9, 1.6, 0.2), C3(255, 220, 140))
			neon(wnd, C3(255, 210, 130))
		end
	end
	-- arch over the road
	for i = 0, 8 do
		local a = i / 8 * math.pi
		part(ctx, base * CF(math.cos(a) * 5, 9 + math.sin(a) * 4, 0) * ANG(0, 0, a), V3(1.6, 1.8, 3.8), dark, M.Brick)
	end
	part(ctx, base * CF(0, 14.5, 0), V3(12, 2, 4), stone, M.Brick)
	for _, side in { -1, 1 } do
		part(ctx, base * CF(side * 5.4, 4.5, 0), V3(1.8, 9, 3.8), dark, M.Brick)
		local torch = part(ctx, base * CF(side * 5.4, 8, -2.1), V3(0.5, 0.8, 0.5), C3(255, 170, 60))
		neon(torch, C3(255, 170, 60))
		light(torch, C3(255, 170, 80), 16, 2)
		if ctx.q >= 2 then
			emitter(torch, { Texture = TEX.fire, Rate = 12, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(1, 2), Size = NumberSequence.new(0.9, 0.1), LightEmission = 1, Color = ColorSequence.new(C3(255, 200, 80), C3(255, 80, 20)) })
		end
	end
	-- the crystal the Gloom are trying to reach
	local crystal = part(ctx, base * CF(0, 5, -9) * ANG(0, 0, math.pi / 4), V3(3, 3, 3), C3(120, 220, 255), M.Glass)
	crystal.Name = "CityHeart"
	crystal.Transparency = 0.15
	local core = part(ctx, crystal.CFrame, V3(1.6, 1.6, 1.6), C3(150, 240, 255))
	neon(core, C3(150, 240, 255))
	light(core, C3(150, 230, 255), 24, 3)
	part(ctx, base * CF(0, 1.5, -9), V3(5, 3, 5), stone, M.Marble)
	-- houses of the city behind the wall
	for i = 0, 7 do
		local x = (i - 3.5) * 7 + ctx.rng:NextNumber(-1, 1)
		local z = -(16 + ctx.rng:NextNumber(0, 10) + math.abs(i - 3.5) * 1.5)
		local hcf = base * CF(x, 0, z) * ANG(0, ctx.rng:NextNumber(-0.2, 0.2), 0)
		local hh = ctx.rng:NextNumber(5, 9)
		part(ctx, hcf * CF(0, hh / 2, 0), V3(5.5, hh, 5.5), jitter(ctx, C3(235, 220, 190), 0.12), M.Plaster)
		local r = part(ctx, hcf * CF(0, hh + 1.2, 0) * ANG(0, 0, 0), V3(6.2, 2.4, 6.2), jitter(ctx, C3(190, 80, 60), 0.15), M.Slate)
		local rm = Instance.new("SpecialMesh")
		rm.MeshType = Enum.MeshType.Wedge
		rm.Parent = r
		r.Size = V3(6.2, 2.6, 3.1)
		r.CFrame = hcf * CF(0, hh + 1.3, 1.55)
		local r2 = part(ctx, hcf * CF(0, hh + 1.3, -1.55) * ANG(0, math.pi, 0), V3(6.2, 2.6, 3.1), r.Color, M.Slate)
		local rm2 = Instance.new("SpecialMesh")
		rm2.MeshType = Enum.MeshType.Wedge
		rm2.Parent = r2
		local wnd = part(ctx, hcf * CF(0, hh * 0.55, -2.8), V3(1.2, 1.4, 0.1), C3(255, 220, 150))
		neon(wnd, C3(255, 215, 140))
	end
end

----------------------------------------------------------------------------------------------------
-- far scenery around the battlefield
----------------------------------------------------------------------------------------------------
local function far(ctx: Ctx, terrain: Terrain)
	local th = ctx.th
	local o = ctx.origin
	local kind = th.far
	local n = ctx.q >= 2 and 26 or 14
	for i = 1, n do
		-- points on a ring outside the playable rectangle
		local a = (i / n) * math.pi * 2 + ctx.rng:NextNumber(-0.1, 0.1)
		local rx, rz = W / 2 + ctx.rng:NextNumber(30, 70), D / 2 + ctx.rng:NextNumber(26, 60)
		local p = o + V3(math.cos(a) * rx, 0, math.sin(a) * rz)
		-- the camera looks from the +Z side: keep that side low so nothing hides the battle
		local camSide = math.sin(a) > 0.25
		if camSide and kind ~= "hills" and kind ~= "candyhills" and kind ~= "dunes" and kind ~= "clouds" then
			p = o + V3(math.cos(a) * rx, 0, math.sin(a) * rz * 1.6)
			if kind == "city" or kind == "chimneys" then
				continue
			end
		end
		if kind == "hills" or kind == "candyhills" or kind == "dunes" then
			local r = ctx.rng:NextNumber(18, 34)
			terrain:FillBall(p - V3(0, r * 0.55, 0), r, th.ground)
			if kind ~= "dunes" and ctx.rng:NextNumber() < 0.7 then
				local prop = kind == "candyhills" and "candytree" or "tree"
				PROPS[prop](ctx, p + V3(0, r * 0.4, 0), ctx.rng:NextNumber(1.2, 1.8))
			end
		elseif kind == "mountains" or kind == "spires" or kind == "reefwall" then
			local h = ctx.rng:NextNumber(25, 55)
			local mat = kind == "mountains" and M.Rock or (kind == "spires" and M.Basalt or M.Rock)
			terrain:FillBlock(CF(p + V3(0, h / 2 - 2, 0)) * ANG(0, ctx.rng:NextNumber(0, 3), 0), V3(ctx.rng:NextNumber(14, 26), h, ctx.rng:NextNumber(14, 26)), mat)
			terrain:FillBall(p + V3(0, h - 4, 0), ctx.rng:NextNumber(8, 13), kind == "mountains" and M.Snow or mat)
			if kind == "spires" and ctx.q >= 2 then
				PROPS.voidcrystal(ctx, p + V3(0, h + 2, 0), 2)
			elseif kind == "reefwall" then
				PROPS.coral(ctx, p + V3(0, h - 2, 0), 2)
			end
		elseif kind == "city" then
			local h = ctx.rng:NextNumber(25, 70)
			local w = ctx.rng:NextNumber(12, 20)
			local b = part(ctx, CF(p + V3(0, h / 2, 0)), V3(w, h, w), jitter(ctx, C3(45, 45, 70), 0.2), M.Concrete)
			b.CastShadow = false
			if ctx.q >= 2 then
				for k = 1, 5 do
					local c = ({ C3(255, 220, 150), C3(120, 220, 255), C3(255, 90, 200) })[ctx.rng:NextInteger(1, 3)]
					local fy = ctx.rng:NextNumber(4, h - 4)
					local face = (o - p) * V3(1, 0, 1)
					local wnd = part(ctx, CFrame.lookAt(p + V3(0, fy, 0) + face.Unit * (w / 2 + 0.06), p + V3(0, fy, 0) + face.Unit * w) * CF(ctx.rng:NextNumber(-w / 3, w / 3), 0, 0), V3(ctx.rng:NextNumber(2, 6), ctx.rng:NextNumber(1, 2), 0.1), c)
					neon(wnd, c)
					local _ = k
				end
			end
		elseif kind == "chimneys" then
			local h = ctx.rng:NextNumber(20, 45)
			part(ctx, CF(p + V3(0, h / 2, 0)), V3(14, h * 0.5, 14), jitter(ctx, C3(110, 80, 65), 0.15), M.Brick)
			local top = cyl(ctx, p + V3(3, h * 0.25, 0), p + V3(3, h, 0), 3.4, C3(90, 70, 60), M.Brick)
			if ctx.q >= 2 then
				local s = part(ctx, CF(p + V3(3, h + 1, 0)), V3(1, 1, 1), C3(0, 0, 0))
				s.Transparency = 1
				emitter(s, { Texture = TEX.smoke, Rate = 4, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(4, 7), Size = NumberSequence.new(4, 14), Transparency = NumberSequence.new(0.4, 1), Color = ColorSequence.new(C3(120, 110, 105)), Acceleration = V3(2, 1, 0) })
			end
			local _ = top
		elseif kind == "clouds" then
			for _ = 1, 3 do
				local c = ball(ctx, p + V3(ctx.rng:NextNumber(-8, 8), ctx.rng:NextNumber(-30, -14), ctx.rng:NextNumber(-8, 8)), ctx.rng:NextNumber(14, 26), C3(250, 252, 255))
				c.Transparency = 0.1
				c.CastShadow = false
			end
		end
	end
end

----------------------------------------------------------------------------------------------------
-- lighting and weather
----------------------------------------------------------------------------------------------------
local function applyLighting(th: Theme, model: Model): () -> ()
	local saved = {
		ClockTime = Lighting.ClockTime,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		Brightness = Lighting.Brightness,
	}
	local made: { Instance } = {}
	local hidden: { Instance } = {}
	for _, c in Lighting:GetChildren() do
		if c:IsA("Atmosphere") or c:IsA("ColorCorrectionEffect") or c:IsA("Sky") then
			c.Parent = nil
			table.insert(hidden, c)
		end
	end
	Lighting.ClockTime = th.clock
	Lighting.Ambient = th.amb
	Lighting.OutdoorAmbient = th.outdoor
	Lighting.Brightness = (th.sky == "night" or th.sky == "void" or th.sky == "dream") and 1.2 or 2.6
	local atm = Instance.new("Atmosphere")
	atm.Density = th.atmo[1]
	atm.Color = th.atmo[2]
	atm.Decay = th.atmo[3]
	atm.Haze = th.atmo[4]
	atm.Glare = (th.sky == "day" or th.sky == "dusk") and 0.3 or 0
	atm.Offset = 0.1
	atm.Parent = Lighting
	table.insert(made, atm)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Brightness = th.cc[1]
	cc.Contrast = 0.08
	cc.Saturation = th.cc[2]
	cc.TintColor = th.cc[3]
	cc.Parent = Lighting
	table.insert(made, cc)
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Intensity = 0.6
		bloom.Size = 30
		bloom.Threshold = 1.6
		bloom.Parent = Lighting
		table.insert(made, bloom)
	end
	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if not rays and (th.sky == "day" or th.sky == "dusk") then
		rays = Instance.new("SunRaysEffect")
		rays.Intensity = 0.06
		rays.Spread = 0.6
		rays.Parent = Lighting
		table.insert(made, rays)
	end
	local _ = model
	return function()
		for _, i in made do
			i:Destroy()
		end
		for _, c in hidden do
			c.Parent = Lighting
		end
		for k, v in saved do
			(Lighting :: any)[k] = v
		end
	end
end

local function weather(ctx: Ctx)
	if ctx.q < 2 then
		return
	end
	local kind = ctx.th.particle
	local box = part(ctx, CF(ctx.origin + V3(0, 40, 0)), V3(W + 40, 1, D + 40), C3(0, 0, 0))
	box.Transparency = 1
	box.Name = "Weather"
	local o: { [string]: any }
	if kind == "snow" then
		o = { Texture = TEX.spark, Rate = 120, Lifetime = NumberRange.new(8, 10), Speed = NumberRange.new(4, 6), EmissionDirection = Enum.NormalId.Bottom, Size = NumberSequence.new(0.35), Color = ColorSequence.new(C3(255, 255, 255)), Acceleration = V3(1.5, 0, 0.5), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60) }
	elseif kind == "rain" then
		o = { Texture = TEX.square, Rate = 160, Lifetime = NumberRange.new(1.2, 1.4), Speed = NumberRange.new(30, 36), EmissionDirection = Enum.NormalId.Bottom, Size = NumberSequence.new(0.12), Transparency = NumberSequence.new(0.5), Color = ColorSequence.new(C3(170, 190, 255)), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(4) }
	elseif kind == "dust" then
		box.CFrame = CF(ctx.origin + V3(0, 3, 0))
		o = { Texture = TEX.smoke, Rate = 10, Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(4, 8), EmissionDirection = Enum.NormalId.Right, Size = NumberSequence.new(4, 9), Transparency = NumberSequence.new(0.75, 1), Color = ColorSequence.new(C3(230, 190, 140)) }
	elseif kind == "motes" or kind == "sparkles" or kind == "fireflies" then
		box.CFrame = CF(ctx.origin + V3(0, 4, 0))
		local c = kind == "motes" and C3(200, 120, 255) or (kind == "fireflies" and C3(255, 240, 140) or C3(255, 200, 255))
		o = { Texture = TEX.spark, Rate = kind == "fireflies" and 14 or 30, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.5, 2), EmissionDirection = Enum.NormalId.Top, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 0) }), LightEmission = 1, Color = ColorSequence.new(c), SpreadAngle = Vector2.new(60, 60) }
	elseif kind == "bubbles" then
		box.CFrame = CF(ctx.origin + V3(0, 0.5, 0))
		o = { Texture = TEX.spark, Rate = 30, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(3, 6), EmissionDirection = Enum.NormalId.Top, Size = NumberSequence.new(0.5, 0.9), Transparency = NumberSequence.new(0.3, 0.8), Color = ColorSequence.new(C3(210, 245, 255)) }
	elseif kind == "sparks" then
		box.CFrame = CF(ctx.origin + V3(0, 2, 0))
		o = { Texture = TEX.spark, Rate = 8, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(6, 12), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(40, 40), Acceleration = V3(0, -30, 0), Size = NumberSequence.new(0.4, 0), LightEmission = 1, Color = ColorSequence.new(C3(255, 200, 90)) }
	elseif kind == "feathers" then
		o = { Texture = TEX.spark, Rate = 10, Lifetime = NumberRange.new(10, 12), Speed = NumberRange.new(2, 3), EmissionDirection = Enum.NormalId.Bottom, Size = NumberSequence.new(0.6), Color = ColorSequence.new(C3(255, 255, 255)), Acceleration = V3(2, 0, 0), RotSpeed = NumberRange.new(-90, 90) }
	else
		return
	end
	emitter(box, o)
end

----------------------------------------------------------------------------------------------------
-- build
----------------------------------------------------------------------------------------------------
export type Built = { model: Model, restore: () -> (), origin: Vector3, parts: number }

function MapBuilder.build(ch: any, path: any, quality: number?, parent: Instance?): Built
	local th = THEMES[ch.theme] or THEMES.grass
	local origin = path.origin
	local model = Instance.new("Model")
	model.Name = "Map_" .. ch.id
	local seed = 0
	for i = 1, #ch.id do
		seed = (seed * 31 + string.byte(ch.id, i)) % 2147483647
	end
	local ctx: Ctx = { model = model, origin = origin, rng = Random.new(seed), th = th, q = quality or 3, parts = 0 }
	local terrain = workspace.Terrain
	if th.grassC then
		terrain:SetMaterialColor(th.ground, th.grassC)
	end
	-- ground
	if th.island then
		terrain:FillBlock(CF(origin - V3(0, 4, 0)), V3(W + 40, 8, D + 36), th.ground)
		for i = 1, 4 do
			local s = 1 - i * 0.18
			terrain:FillBlock(CF(origin - V3(0, 8 + i * 6, 0)), V3((W + 30) * s, 8, (D + 26) * s), th.rock)
		end
		terrain:FillBall(origin - V3(0, 40, 0), 30, th.rock)
	else
		terrain:FillBlock(CF(origin - V3(0, 6, 0)), V3(W + 200, 12, D + 170), th.ground)
		-- patches of a second ground material, flush with the surface
		for _ = 1, 26 do
			local r = ctx.rng:NextNumber(6, 12)
			local p = origin + V3(ctx.rng:NextNumber(-W / 2 - 60, W / 2 + 60), -r * 0.95, ctx.rng:NextNumber(-D / 2 - 50, D / 2 + 50))
			terrain:FillBall(p, r, th.ground2)
		end
		terrain:FillBlock(CF(origin + V3(0, 10, 0)), V3(W + 200, 20, D + 170), M.Air)
	end
	-- water feature on themes that have one, off to the side
	if th.water and not th.island then
		local wp = origin + V3(-W / 2 - 26, -3, D / 2 + 18)
		terrain:FillBlock(CF(wp), V3(40, 6, 30), M.Water)
		terrain:SetMaterialColor(M.Water, th.water)
	end
	road(ctx, path)
	local pts = path.points
	rift(ctx, pts[1], (pts[2] - pts[1]).Unit)
	gate(ctx, pts[#pts], (pts[#pts] - pts[#pts - 1]).Unit)
	-- scenery on blocked tiles
	local MapPath = require(script.Parent.Parent.Modules.MapPath)
	for k in path.blocked do
		local cx, cy = string.match(k, "(-?%d+),(-?%d+)")
		local pos = MapPath.cellCenter(origin, tonumber(cx) :: number, tonumber(cy) :: number)
		local name = th.props[ctx.rng:NextInteger(1, #th.props)]
		PROPS[name](ctx, pos, ctx.rng:NextNumber(0.85, 1.1))
	end
	-- the edge rows (0, 14, 15) and the band outside the grid
	local count = ctx.q >= 3 and 70 or (ctx.q == 2 and 45 or 22)
	for _ = 1, count do
		local pos
		local tries = 0
		repeat
			tries += 1
			local edge = ctx.rng:NextInteger(1, 4)
			if edge == 1 then
				pos = origin + V3(ctx.rng:NextNumber(-W / 2, W / 2), 0, ctx.rng:NextNumber(-D / 2 - 26, -D / 2 + CELL * 0.6))
			elseif edge == 2 then
				pos = origin + V3(ctx.rng:NextNumber(-W / 2, W / 2), 0, ctx.rng:NextNumber(D / 2 - CELL * 1.8, D / 2 + 26))
			elseif edge == 3 then
				pos = origin + V3(ctx.rng:NextNumber(-W / 2 - 30, -W / 2 - 4), 0, ctx.rng:NextNumber(-D / 2, D / 2))
			else
				pos = origin + V3(ctx.rng:NextNumber(W / 2 + 4, W / 2 + 30), 0, ctx.rng:NextNumber(-D / 2, D / 2))
			end
			local cx, cy = MapPath.cellAt(origin, pos)
			local clear = not path.cells[MapPath.key(cx, cy)] and not path.cells[MapPath.key(cx + 1, cy)] and not path.cells[MapPath.key(cx - 1, cy)]
			-- keep clear of the rift and the gate
			clear = clear and (pos - pts[1]).Magnitude > 16 and (pos - pts[#pts]).Magnitude > 30
		until clear or tries > 8
		if th.island and (math.abs(pos.X - origin.X) > W / 2 + 14 or math.abs(pos.Z - origin.Z) > D / 2 + 14) then
			continue
		end
		local name = th.props[ctx.rng:NextInteger(1, #th.props)]
		PROPS[name](ctx, pos, ctx.rng:NextNumber(0.9, 1.4))
	end
	-- ground details across the battlefield: tufts, pebbles, little flowers
	if ctx.q >= 2 then
		local tuft = th.grassC and Color.shade(th.grassC, -0.15) or Color.shade(th.roadC, -0.2)
		for _ = 1, (ctx.q >= 3 and 140 or 70) do
			local pos = origin + V3(ctx.rng:NextNumber(-W / 2, W / 2), 0, ctx.rng:NextNumber(-D / 2, D / 2))
			local cx, cy = MapPath.cellAt(origin, pos)
			if path.cells[MapPath.key(cx, cy)] then
				continue
			end
			local r = ctx.rng:NextNumber()
			if r < 0.55 and th.grassC then
				for k = 1, 3 do
					local b = pos + V3(ctx.rng:NextNumber(-0.4, 0.4), 0, ctx.rng:NextNumber(-0.4, 0.4))
					local blade = part(ctx, CF(b + V3(0, 0.35, 0)) * ANG(ctx.rng:NextNumber(-0.4, 0.4), k, ctx.rng:NextNumber(-0.4, 0.4)), V3(0.12, 0.8, 0.3), tuft, M.Grass)
					blade.CastShadow = false
				end
			elseif r < 0.8 then
				local pb = part(ctx, CF(pos + V3(0, 0.1, 0)) * ANG(0, ctx.rng:NextNumber(0, 3), 0), V3(ctx.rng:NextNumber(0.5, 1.1), 0.35, ctx.rng:NextNumber(0.5, 1.1)), jitter(ctx, C3(140, 135, 128), 0.2), M.Slate)
				pb.CastShadow = false
			elseif th.grassC then
				local fc = ({ C3(255, 120, 150), C3(255, 225, 90), C3(255, 255, 255), C3(180, 140, 255) })[ctx.rng:NextInteger(1, 4)]
				for _ = 1, 3 do
					local fp = pos + V3(ctx.rng:NextNumber(-0.7, 0.7), 0.45, ctx.rng:NextNumber(-0.7, 0.7))
					local fl = part(ctx, CF(fp), V3(0.35, 0.35, 0.35), fc, M.SmoothPlastic, Enum.PartType.Ball)
					fl.CastShadow = false
				end
			end
		end
	end
	far(ctx, terrain)
	weather(ctx)
	model.Parent = parent or workspace
	local restore = applyLighting(th, model)
	return { model = model, restore = restore, origin = origin, parts = ctx.parts }
end

function MapBuilder.clear(b: Built)
	local o = b.origin
	workspace.Terrain:FillBlock(CF(o + V3(0, 20, 0)), V3(W + 240, 140, D + 220), M.Air)
	b.model:Destroy()
	b.restore()
end

MapBuilder.PROPS = PROPS

return MapBuilder
