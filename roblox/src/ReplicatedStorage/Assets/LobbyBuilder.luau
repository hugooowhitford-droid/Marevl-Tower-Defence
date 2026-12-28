--!strict
-- The hub, built once by the server: Hero Plaza, a paved square around a fountain with a stone
-- statue of a hero, the Summon Portal, the Hero Hall, the Battle Gate, a daily-reward chest and a
-- quest board. Walking up to each one shows a prompt that opens its menu.
local Lighting = game:GetService("Lighting")
local Assets = script.Parent
local MapBuilder = require(Assets.MapBuilder)
local HeroBuilder = require(Assets.HeroBuilder)
local Color = require(Assets.Parent.Modules.Color)

local LobbyBuilder = {}

local M = Enum.Material
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local C3 = Color3.fromRGB
local rad = math.rad

type Ctx = { model: Model, origin: Vector3, rng: Random, th: any, q: number, parts: number }

local function part(ctx: Ctx, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material?, shape: Enum.PartType?, collide: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = collide ~= false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or M.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Parent = ctx.model
	ctx.parts += 1
	return p
end

local function neon(p: BasePart, c: Color3): BasePart
	p.Material = M.Neon
	p.Color = c
	p.CastShadow = false
	p.CanCollide = false
	return p
end

local function light(p: Instance, c: Color3, range: number, bright: number?)
	local l = Instance.new("PointLight")
	l.Color = c
	l.Range = range
	l.Brightness = bright or 1.5
	l.Shadows = false
	l.Parent = p
end

local function cylY(ctx: Ctx, at: Vector3, h: number, d: number, c: Color3, mat: Enum.Material?): Part
	return part(ctx, CF(at + V3(0, h / 2, 0)) * ANG(0, 0, rad(90)), V3(h, d, d), c, mat, Enum.PartType.Cylinder)
end

local function emitter(parent: Instance, o: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	for k, v in o do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- a prompt the client turns into "open this menu"
local function prompt(p: BasePart, action: string, opens: string, key: Enum.KeyCode)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = ""
	pp.MaxActivationDistance = 14
	pp.HoldDuration = 0
	pp.KeyboardKeyCode = key
	pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Default
	pp:SetAttribute("Opens", opens)
	pp.Parent = p
end

-- a big floating sign
local function sign(ctx: Ctx, at: CFrame, text: string, color: Color3, w: number?)
	local width = w or 22
	local board = part(ctx, at, V3(width, 4.2, 0.6), C3(30, 34, 70), M.SmoothPlastic)
	local edge = part(ctx, at * CF(0, 0, 0.05), V3(width + 0.8, 5, 0.4), color, M.Neon, nil, false)
	edge.CastShadow = false
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.LightInfluence = 0
		g.PixelsPerStud = 40
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Text = text
		t.TextScaled = true
		t.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
		t.TextColor3 = Color3.new(1, 1, 1)
		local s = Instance.new("UIStroke")
		s.Color = color
		s.Thickness = 4
		s.Parent = t
		t.Parent = g
		g.Parent = board
	end
end

----------------------------------------------------------------------------------------------------
-- pieces
----------------------------------------------------------------------------------------------------
local STONE = C3(214, 206, 192)
local STONE_D = C3(160, 152, 140)
local GOLD = C3(255, 200, 70)

local function plaza(ctx: Ctx, o: Vector3)
	local t = workspace.Terrain
	-- rings of paving around the fountain
	t:FillCylinder(CF(o - V3(0, 0.9, 0)), 2, 46, M.Pavement)
	t:SetMaterialColor(M.Pavement, C3(196, 190, 180))
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		local p = part(ctx, CF(o + V3(math.cos(a) * 30, 0.06, math.sin(a) * 30)) * ANG(0, -a, 0), V3(1.4, 0.12, 6.5), C3(170, 120, 80), M.Brick, nil, false)
		p.CastShadow = false
	end
	-- a gold inlay star
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local p = part(ctx, CF(o + V3(0, 0.07, 0)) * ANG(0, a, 0) * CF(0, 0, -20), V3(2.2, 0.1, 14), GOLD, M.Metal, nil, false)
		p.CastShadow = false
	end
	-- fountain
	local basin = cylY(ctx, o, 2.2, 26, STONE, M.Marble)
	basin.CanCollide = true
	local water = cylY(ctx, o + V3(0, 1.7, 0), 0.6, 23.8, C3(70, 170, 230), M.Glass)
	water.Transparency = 0.25
	water.CanCollide = false
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		part(ctx, CF(o + V3(0, 2.45, 0)) * ANG(0, a, 0) * CF(0, 0, -12.6), V3(3.5, 0.6, 1.6), STONE_D, M.Marble)
	end
	local pedestal = cylY(ctx, o, 7, 7, STONE, M.Marble)
	cylY(ctx, o + V3(0, 7, 0), 1, 8.4, STONE_D, M.Marble)
	if ctx.q >= 2 then
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local spout = part(ctx, CF(o + V3(math.cos(a) * 4, 5.8, math.sin(a) * 4)), V3(0.5, 0.5, 0.5), STONE_D, M.Marble, Enum.PartType.Ball)
			local a0 = Instance.new("Attachment")
			a0.Parent = spout
			emitter(a0, {
				Texture = MapBuilder.TEX.spark,
				Color = ColorSequence.new(C3(200, 235, 255)),
				Size = NumberSequence.new(0.5, 0.2),
				Transparency = NumberSequence.new(0.2, 1),
				Lifetime = NumberRange.new(0.8, 1),
				Rate = 30,
				Speed = NumberRange.new(7, 8),
				SpreadAngle = Vector2.new(6, 6),
				Acceleration = V3(0, -18, 0),
				EmissionDirection = Enum.NormalId.Top,
				LightEmission = 0.4,
			})
			a0.WorldCFrame = CF(spout.Position) * ANG(0, -a, 0) * ANG(rad(-55), 0, 0)
		end
	end
	local _ = pedestal
	-- the statue: a hero carved in stone
	local ok, statue = pcall(HeroBuilder.build, "captain_freedom", { quality = 2 })
	if ok and statue then
		for _, d in statue:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				if d.Transparency < 1 then
					d.Material = M.Marble
					d.Color = Color.mix(d.Color, STONE, 0.82)
				end
			elseif d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Trail") then
				d:Destroy()
			end
		end
		pcall(function()
			statue:ScaleTo(2.6)
		end)
		statue:PivotTo(CF(o + V3(0, 7.5, 0)) * ANG(0, math.pi, 0))
		statue.Name = "Statue"
		statue.Parent = ctx.model
	end
end

local function summonPortal(ctx: Ctx, at: Vector3, face: number)
	local base = CF(at) * ANG(0, face, 0)
	-- steps
	for i = 0, 2 do
		part(ctx, base * CF(0, 0.5 + i * 0.9, 2 - i * 2), V3(26 - i * 4, 1, 12 - i * 2), i % 2 == 0 and STONE or STONE_D, M.Marble)
	end
	local top = base * CF(0, 2.7, 0)
	-- the ring: segments around a circle, gold outside and neon inside
	local R = 9
	local n = ctx.q >= 2 and 32 or 20
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		local cf = top * CF(0, R + 1, 0) * ANG(0, 0, a) * CF(0, R, 0)
		part(ctx, cf, V3(R * 2 * math.pi / n + 0.2, 1.6, 2.2), GOLD, M.Metal)
		neon(part(ctx, cf * CF(0, -0.9, 0), V3(R * 2 * math.pi / n + 0.2, 0.4, 1.4), C3(190, 120, 255)), C3(190, 120, 255))
	end
	-- the swirl inside
	local disc = part(ctx, top * CF(0, R + 1, 0) * ANG(0, rad(90), 0), V3(0.4, R * 2 - 1, R * 2 - 1), C3(140, 70, 230), M.ForceField, Enum.PartType.Cylinder, false)
	disc.CastShadow = false
	local core = neon(part(ctx, top * CF(0, R + 1, 0) * ANG(0, rad(90), 0), V3(0.2, 6, 6), C3(255, 220, 255), nil, Enum.PartType.Cylinder, false), C3(255, 220, 255))
	core.Transparency = 0.2
	light(core, C3(190, 120, 255), 40, 3)
	emitter(disc, {
		Texture = MapBuilder.TEX.spark,
		Color = ColorSequence.new(C3(255, 200, 255), C3(140, 90, 255)),
		Size = NumberSequence.new(0.8, 0),
		Lifetime = NumberRange.new(1, 2),
		Rate = ctx.q >= 2 and 40 or 12,
		Speed = NumberRange.new(1, 3),
		RotSpeed = NumberRange.new(-90, 90),
		LightEmission = 1,
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	})
	-- pillars with crystals either side
	for _, sx in { -1, 1 } do
		local p = top * CF(sx * (R + 4.5), 0, 0)
		cylY(ctx, p.Position, 13, 2.6, STONE, M.Marble)
		part(ctx, p * CF(0, 13.5, 0), V3(3.4, 1, 3.4), GOLD, M.Metal)
		local crystal = neon(part(ctx, p * CF(0, 16, 0) * ANG(0, rad(45), rad(45)), V3(2.2, 2.2, 2.2), C3(255, 180, 255)), C3(255, 180, 255))
		light(crystal, C3(255, 160, 255), 18, 2)
	end
	sign(ctx, top * CF(0, R * 2 + 5.5, 0), "SUMMON", C3(200, 120, 255), 20)
	local pad = part(ctx, base * CF(0, 3.2, -1), V3(10, 0.2, 6), C3(255, 255, 255), M.Neon, nil, false)
	pad.Transparency = 1
	prompt(pad, "Summon Heroes", "Summon", Enum.KeyCode.E)
end

local function heroHall(ctx: Ctx, at: Vector3, face: number)
	local base = CF(at) * ANG(0, face, 0)
	local W, Dp = 30, 18
	part(ctx, base * CF(0, 0.6, 0), V3(W + 4, 1.2, Dp + 4), STONE_D, M.Marble)
	-- back wall and side walls
	part(ctx, base * CF(0, 8, -Dp / 2), V3(W, 14, 1.4), C3(64, 86, 170), M.SmoothPlastic)
	for _, sx in { -1, 1 } do
		part(ctx, base * CF(sx * W / 2, 8, 0), V3(1.4, 14, Dp), C3(64, 86, 170), M.SmoothPlastic)
	end
	-- front columns
	for i = 0, 5 do
		local x = -W / 2 + 2 + i * (W - 4) / 5
		local c = base * CF(x, 1.2, Dp / 2 - 1)
		cylY(ctx, c.Position, 13, 2, STONE, M.Marble)
		part(ctx, c * CF(0, 0.3, 0), V3(2.6, 0.6, 2.6), STONE_D, M.Marble)
		part(ctx, c * CF(0, 13, 0), V3(2.6, 0.8, 2.6), STONE_D, M.Marble)
	end
	-- roof: a lintel and a triangular pediment made of wedges
	part(ctx, base * CF(0, 15.4, 0), V3(W + 3, 1.6, Dp + 3), STONE, M.Marble)
	for _, sx in { -1, 1 } do
		local w = Instance.new("WedgePart")
		w.Anchored = true
		w.Size = V3(Dp + 3, 5, (W + 3) / 2)
		w.CFrame = base * CF(sx * (W + 3) / 4, 18.7, 0) * ANG(0, sx * rad(90), 0)
		w.Color = C3(190, 70, 70)
		w.Material = M.Slate
		w.Parent = ctx.model
	end
	part(ctx, base * CF(0, 16.4, Dp / 2 + 1.4), V3(W + 3, 0.6, 0.6), GOLD, M.Metal)
	-- three plinths with glowing hero silhouettes
	for i, id in { "thunder_lord", "magma_man", "mrs_tide" } do
		local px = (i - 2) * 9
		local plinth = base * CF(px, 1.2, -Dp / 2 + 4)
		cylY(ctx, plinth.Position, 2.2, 5, STONE, M.Marble)
		local glow = neon(part(ctx, plinth * CF(0, 2.3, 0) * ANG(0, 0, rad(90)), V3(0.2, 5.4, 5.4), C3(255, 210, 90), nil, Enum.PartType.Cylinder, false), C3(255, 210, 90))
		light(glow, C3(255, 210, 120), 12, 1.2)
		local ok, hero = pcall(HeroBuilder.build, id, { quality = 2 })
		if ok and hero then
			for _, d in hero:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			pcall(function()
				hero:ScaleTo(1.25)
			end)
			hero:PivotTo(plinth * CF(0, 2.4, 0) * ANG(0, math.pi, 0))
			hero.Parent = ctx.model
		end
	end
	sign(ctx, base * CF(0, 22.5, Dp / 2 + 1), "HERO HALL", C3(90, 160, 255), 22)
	local pad = part(ctx, base * CF(0, 2, Dp / 2 + 3), V3(12, 0.2, 6), C3(255, 255, 255), M.Neon, nil, false)
	pad.Transparency = 1
	prompt(pad, "Your Heroes", "Heroes", Enum.KeyCode.E)
end

local function battleGate(ctx: Ctx, at: Vector3, face: number)
	local base = CF(at) * ANG(0, face, 0)
	-- two towers
	for _, sx in { -1, 1 } do
		local tw = base * CF(sx * 14, 0, 0)
		cylY(ctx, tw.Position, 24, 9, C3(150, 140, 128), M.Cobblestone)
		cylY(ctx, tw.Position + V3(0, 24, 0), 1.4, 10.4, C3(120, 112, 100), M.Cobblestone)
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			part(ctx, CF(tw.Position + V3(math.cos(a) * 4.6, 26.2, math.sin(a) * 4.6)) * ANG(0, -a, 0), V3(1.4, 2, 2), C3(130, 120, 108), M.Cobblestone)
		end
		-- banners
		local bn = part(ctx, tw * CF(0, 16, 4.6), V3(3.4, 8, 0.2), C3(200, 50, 60), M.Fabric, nil, false)
		part(ctx, bn.CFrame * CF(0, 0, 0.12), V3(1.4, 1.4, 0.1), GOLD, M.Metal, nil, false)
		-- torch
		local torch = part(ctx, tw * CF(sx * -4.8, 9, 3), V3(0.6, 2, 0.6), C3(90, 60, 40), M.Wood, nil, false)
		local flame = neon(part(ctx, torch.CFrame * CF(0, 1.4, 0), V3(0.9, 1.2, 0.9), C3(255, 150, 50), nil, Enum.PartType.Ball, false), C3(255, 150, 50))
		light(flame, C3(255, 160, 80), 16, 2)
		if ctx.q >= 2 then
			emitter(flame, {
				Texture = MapBuilder.TEX.fire,
				Color = ColorSequence.new(C3(255, 220, 120), C3(255, 90, 30)),
				Size = NumberSequence.new(1.2, 0.2),
				Lifetime = NumberRange.new(0.4, 0.7),
				Rate = 20,
				Speed = NumberRange.new(2, 3),
				LightEmission = 1,
				EmissionDirection = Enum.NormalId.Top,
			})
		end
	end
	-- the arch
	part(ctx, base * CF(0, 20, 0), V3(22, 6, 7), C3(150, 140, 128), M.Cobblestone)
	part(ctx, base * CF(0, 23.4, 0), V3(24, 1, 8), C3(120, 112, 100), M.Cobblestone)
	-- the rift inside: dark swirling disc with lightning-purple edges
	local rift = part(ctx, base * CF(0, 8.8, 0) * ANG(0, rad(90), 0), V3(0.4, 17, 19), C3(40, 10, 70), M.Neon, Enum.PartType.Cylinder, false)
	rift.CastShadow = false
	local glow = part(ctx, base * CF(0, 8.8, 0.3) * ANG(0, rad(90), 0), V3(0.3, 18.5, 20.5), C3(170, 60, 255), M.ForceField, Enum.PartType.Cylinder, false)
	glow.CastShadow = false
	light(rift, C3(170, 80, 255), 36, 2.5)
	emitter(rift, {
		Texture = MapBuilder.TEX.smoke,
		Color = ColorSequence.new(C3(160, 70, 255), C3(40, 10, 70)),
		Size = NumberSequence.new(3, 6),
		Transparency = NumberSequence.new(0.4, 1),
		Lifetime = NumberRange.new(1.5, 2.5),
		Rate = ctx.q >= 2 and 14 or 5,
		Speed = NumberRange.new(0.5, 1.5),
		RotSpeed = NumberRange.new(-40, 40),
		LightEmission = 0.6,
	})
	sign(ctx, base * CF(0, 29, 0), "BATTLE", C3(255, 90, 90), 18)
	local pad = part(ctx, base * CF(0, 1, 5), V3(16, 0.2, 7), C3(255, 255, 255), M.Neon, nil, false)
	pad.Transparency = 1
	prompt(pad, "Play", "Play", Enum.KeyCode.E)
	-- road leading out of the plaza to the gate
	workspace.Terrain:FillBlock(base * CF(0, -0.9, 22), V3(14, 2, 40), M.Cobblestone)
end

local function chest(ctx: Ctx, at: Vector3, face: number)
	local base = CF(at) * ANG(0, face, 0)
	part(ctx, base * CF(0, 1, 0), V3(5, 2, 3.2), C3(130, 80, 40), M.Wood)
	part(ctx, base * CF(0, 2.5, 0), V3(5.2, 1.2, 3.4), C3(150, 95, 50), M.Wood)
	for _, sx in { -2.2, 0, 2.2 } do
		part(ctx, base * CF(sx, 1.7, 0), V3(0.35, 3.3, 3.5), GOLD, M.Metal)
	end
	local lock = neon(part(ctx, base * CF(0, 1.9, 1.75), V3(0.8, 0.9, 0.3), C3(255, 230, 120)), C3(255, 230, 120))
	light(lock, C3(255, 220, 120), 10, 1.5)
	emitter(lock, {
		Texture = MapBuilder.TEX.spark,
		Color = ColorSequence.new(C3(255, 230, 120)),
		Size = NumberSequence.new(0.5, 0),
		Lifetime = NumberRange.new(0.8, 1.4),
		Rate = 6,
		Speed = NumberRange.new(1, 2),
		LightEmission = 1,
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top,
	})
	sign(ctx, base * CF(0, 6.5, 0), "DAILY", C3(255, 200, 60), 9)
	prompt(lock, "Daily Reward", "Daily", Enum.KeyCode.E)
end

local function questBoard(ctx: Ctx, at: Vector3, face: number)
	local base = CF(at) * ANG(0, face, 0)
	for _, sx in { -3.4, 3.4 } do
		part(ctx, base * CF(sx, 3.5, 0), V3(0.8, 7, 0.8), C3(110, 75, 45), M.Wood)
	end
	local board = part(ctx, base * CF(0, 4.6, 0), V3(7.6, 4.4, 0.5), C3(150, 105, 65), M.WoodPlanks)
	part(ctx, base * CF(0, 7.3, 0), V3(8.6, 0.6, 1.4), C3(170, 60, 50), M.Slate)
	local cols = { C3(255, 250, 220), C3(255, 230, 190), C3(230, 245, 255) }
	for i = 0, 3 do
		local note = part(ctx, base * CF(-2.4 + i * 1.6, 4.6 + (i % 2) * 0.6 - 0.3, 0.3) * ANG(0, 0, rad((i - 1.5) * 6)), V3(1.3, 1.6, 0.05), cols[i % 3 + 1], M.SmoothPlastic, nil, false)
		note.CastShadow = false
	end
	sign(ctx, base * CF(0, 10, 0), "QUESTS", C3(80, 220, 140), 10)
	prompt(board, "Quests", "Quests", Enum.KeyCode.E)
end

local function bench(ctx: Ctx, at: Vector3, face: number)
	local base = CF(at) * ANG(0, face, 0)
	part(ctx, base * CF(0, 1.4, 0), V3(5, 0.3, 1.6), C3(140, 95, 55), M.WoodPlanks)
	part(ctx, base * CF(0, 2.4, -0.7), V3(5, 1.4, 0.25), C3(140, 95, 55), M.WoodPlanks)
	for _, sx in { -2, 2 } do
		part(ctx, base * CF(sx, 0.7, 0), V3(0.3, 1.4, 1.4), C3(50, 50, 60), M.Metal)
	end
end

----------------------------------------------------------------------------------------------------
-- build
----------------------------------------------------------------------------------------------------
function LobbyBuilder.build(parent: Instance): Vector3
	local o = V3(0, 0, 0)
	local model = Instance.new("Model")
	model.Name = "HeroPlaza"
	local ctx: Ctx = { model = model, origin = o, rng = Random.new(77), th = table.clone(MapBuilder.THEMES.grass), q = 3, parts = 0 }
	local t = workspace.Terrain
	t:SetMaterialColor(M.Grass, C3(96, 160, 74))
	t:FillBlock(CF(o - V3(0, 6, 0)), V3(360, 12, 360), M.Grass)
	-- soft hills all round, and a river behind the hall
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		local r = ctx.rng:NextNumber(150, 175)
		t:FillBall(o + V3(math.cos(a) * r, -10, math.sin(a) * r), ctx.rng:NextNumber(26, 40), M.Grass)
		if i % 3 == 0 then
			t:FillBall(o + V3(math.cos(a) * (r + 30), 0, math.sin(a) * (r + 30)), ctx.rng:NextNumber(30, 46), M.Rock)
		end
	end
	for i = 0, 30 do
		local p = o + V3(ctx.rng:NextNumber(-170, 170), -ctx.rng:NextNumber(8, 11), ctx.rng:NextNumber(-170, 170))
		if (p - o).Magnitude > 60 then
			t:FillBall(p, ctx.rng:NextNumber(6, 12), M.LeafyGrass)
		end
	end
	t:FillBlock(CF(o + V3(0, 10, 0)), V3(140, 20, 140), M.Air)
	t:FillBlock(CF(o + V3(95, -2.5, 0)), V3(16, 5, 300), M.Water)
	t:SetMaterialColor(M.Water, C3(80, 160, 210))
	plaza(ctx, o)
	battleGate(ctx, o + V3(0, 0, -64), 0)
	summonPortal(ctx, o + V3(-48, 0, -34), rad(55))
	heroHall(ctx, o + V3(50, 0, -32), rad(-57))
	chest(ctx, o + V3(-22, 0, 18), rad(129))
	questBoard(ctx, o + V3(22, 0, 18), rad(-129))
	-- benches and lamps around the square
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + rad(22.5)
		local p = o + V3(math.cos(a) * 40, 0, math.sin(a) * 40)
		MapBuilder.PROPS.lamp(ctx :: any, p, 1.3)
		if i ~= 1 and i ~= 2 then
			bench(ctx, o + V3(math.cos(a + 0.2) * 37, 0, math.sin(a + 0.2) * 37), -a - math.pi / 2 + math.pi)
		end
	end
	-- trees, bushes and flower beds outside the plaza
	for _ = 1, 70 do
		local a = ctx.rng:NextNumber(0, math.pi * 2)
		local r = ctx.rng:NextNumber(58, 130)
		local p = o + V3(math.cos(a) * r, 0, math.sin(a) * r)
		-- keep the gate road and the river clear
		if math.abs(p.X) < 12 and p.Z < -30 then
			continue
		end
		if math.abs(p.X - 95) < 14 then
			continue
		end
		local k = ctx.rng:NextNumber()
		local name = k < 0.55 and "tree" or (k < 0.8 and "bush" or (k < 0.92 and "flowers" or "rock"))
		MapBuilder.PROPS[name](ctx :: any, p, ctx.rng:NextNumber(1, 1.6))
	end
	-- collisions on: these are real objects people walk into
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Size.Magnitude < 1.2 then
			d.CanCollide = false
		end
	end
	-- spawn on the south side, facing the fountain
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = V3(10, 0.4, 10)
	spawn.CFrame = CF(o + V3(0, 0.2, 52))
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = model
	-- daylight sky for the hub
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmo = Instance.new("Atmosphere")
		atmo.Density = 0.3
		atmo.Color = C3(199, 220, 255)
		atmo.Decay = C3(140, 170, 210)
		atmo.Glare = 0.4
		atmo.Haze = 1
		atmo.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local b = Instance.new("BloomEffect")
		b.Intensity = 0.6
		b.Size = 28
		b.Threshold = 1.6
		b.Parent = Lighting
	end
	model.Parent = parent
	return spawn.Position + V3(0, 3, 0)
end

return LobbyBuilder
