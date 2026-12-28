--!strict
-- Client-side visual effects: projectiles, beams, lightning, explosions, shockwaves, magic circles,
-- meteors, freezes and floating numbers. Everything cleans itself up. The quality setting (1-3)
-- scales particle counts.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local VFX = {}
VFX.quality = 3
VFX.folder = nil :: Instance?

local M = Enum.Material
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	square = "rbxasset://textures/particles/SquareParticle.png",
}
VFX.TEX = TEX

local function hex(h: any, fallback: Color3?): Color3
	if typeof(h) == "Color3" then
		return h
	end
	if type(h) == "string" then
		local ok, c = pcall(Color3.fromHex, h)
		if ok then
			return c
		end
	end
	return fallback or Color3.new(1, 1, 1)
end
VFX.hex = hex

local function parent(): Instance
	return VFX.folder or workspace
end

local function part(cf: CFrame, size: Vector3, color: Color3, shape: Enum.PartType?, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat or M.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	if shape then
		p.Shape = shape
	end
	p.Parent = parent()
	return p
end

local function tween(i: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(i, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
VFX.tween = tween

local function burstParticles(at: Vector3, color: Color3, n: number, speed: number?, size: number?, tex: string?, life: number?)
	if VFX.quality < 2 then
		n = math.floor(n / 3)
	end
	if n <= 0 then
		return
	end
	local a = part(CF(at), V3(0.2, 0.2, 0.2), color)
	a.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = tex or TEX.spark
	e.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	e.LightEmission = 1
	e.Speed = NumberRange.new((speed or 14) * 0.5, speed or 14)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Lifetime = NumberRange.new((life or 0.6) * 0.6, life or 0.6)
	e.Size = NumberSequence.new(size or 0.7, 0)
	e.Drag = 4
	e.Rate = 0
	e.Parent = a
	e:Emit(n)
	Debris:AddItem(a, (life or 0.6) + 0.2)
end
VFX.burst = burstParticles

----------------------------------------------------------------------------------------------------
-- rings, explosions, pillars
----------------------------------------------------------------------------------------------------
-- a flat expanding ring on the ground
function VFX.ring(at: Vector3, radius: number, color: any, dur: number?, width: number?)
	local c = hex(color)
	local d = dur or 0.4
	local r = part(CF(at + V3(0, 0.3, 0)) * ANG(0, 0, math.pi / 2), V3(0.2, 1, 1), c, Enum.PartType.Cylinder)
	r.Transparency = 0.15
	tween(r, d, { Size = V3(0.2, radius * 2, radius * 2), Transparency = 1 })
	if (width or 1) > 0 then
		local inner = part(r.CFrame, V3(0.25, 0.6, 0.6), Color3.new(1, 1, 1), Enum.PartType.Cylinder)
		inner.Transparency = 0.5
		tween(inner, d * 0.7, { Size = V3(0.25, radius * 1.6, radius * 1.6), Transparency = 1 })
		Debris:AddItem(inner, d)
	end
	Debris:AddItem(r, d + 0.05)
end

function VFX.explosion(at: Vector3, radius: number, color: any, big: boolean?)
	local c = hex(color, Color3.fromRGB(255, 160, 60))
	local s = part(CF(at), V3(1, 1, 1), c, Enum.PartType.Ball)
	s.Transparency = 0.1
	tween(s, 0.35, { Size = V3(radius * 2, radius * 2, radius * 2), Transparency = 1 })
	Debris:AddItem(s, 0.4)
	local core = part(CF(at), V3(0.5, 0.5, 0.5), Color3.new(1, 1, 0.9), Enum.PartType.Ball)
	tween(core, 0.2, { Size = V3(radius, radius, radius), Transparency = 1 })
	Debris:AddItem(core, 0.25)
	VFX.ring(at - V3(0, at.Y - math.floor(at.Y), 0), radius * 1.1, c, 0.45)
	burstParticles(at, c, big and 40 or 14, big and 30 or 18, big and 1.2 or 0.8)
	if big and VFX.quality >= 2 then
		local sm = part(CF(at), V3(0.2, 0.2, 0.2), c)
		sm.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Texture = TEX.smoke
		e.Color = ColorSequence.new(Color3.fromRGB(90, 80, 75))
		e.Size = NumberSequence.new(radius * 0.6, radius * 1.4)
		e.Transparency = NumberSequence.new(0.3, 1)
		e.Lifetime = NumberRange.new(0.8, 1.4)
		e.Speed = NumberRange.new(3, 8)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rate = 0
		e.Parent = sm
		e:Emit(10)
		Debris:AddItem(sm, 1.6)
	end
	local l = Instance.new("PointLight")
	l.Color = c
	l.Range = radius * 4
	l.Brightness = 4
	l.Parent = core
end

-- a column of light (Ultimates, upgrades, summons)
function VFX.pillar(at: Vector3, color: any, height: number?, dur: number?)
	local c = hex(color)
	local h = height or 30
	local d = dur or 0.8
	local p = part(CF(at + V3(0, h / 2, 0)) * ANG(0, 0, math.pi / 2), V3(h, 2.5, 2.5), c, Enum.PartType.Cylinder)
	p.Transparency = 0.2
	tween(p, d, { Size = V3(h, 0.1, 0.1), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(p, d + 0.05)
	burstParticles(at + V3(0, 1, 0), c, 24, 16, 0.8)
end

-- a spinning rune circle on the ground
function VFX.magicCircle(at: Vector3, radius: number, color: any, dur: number?)
	local c = hex(color)
	local d = dur or 1.4
	local model = Instance.new("Model")
	model.Name = "MagicCircle"
	local center = CF(at + V3(0, 0.35, 0))
	local parts: { BasePart } = {}
	local function add(p: BasePart)
		p.Parent = model
		table.insert(parts, p)
	end
	for _, rr in { radius, radius * 0.72 } do
		local n = VFX.quality >= 2 and 28 or 16
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2
			local seg = part(center * ANG(0, a, 0) * CF(0, 0, -rr), V3(rr * 2 * math.pi / n + 0.1, 0.08, 0.22), c)
			add(seg)
		end
	end
	-- a star inside
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local p1 = (center * ANG(0, a, 0) * CF(0, 0, -radius * 0.72)).Position
		local p2 = (center * ANG(0, a + math.pi * 2 / 3, 0) * CF(0, 0, -radius * 0.72)).Position
		add(part(CFrame.lookAt((p1 + p2) / 2, p2), V3(0.18, 0.08, (p2 - p1).Magnitude), c))
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		add(part(center * ANG(0, a, 0) * CF(0, 0, -radius * 0.86) * ANG(0, math.pi / 4, 0), V3(0.7, 0.1, 0.7), Color3.new(1, 1, 1)))
	end
	model.Parent = parent()
	local start = os.clock()
	local base: { CFrame } = {}
	for i, p in parts do
		base[i] = center:ToObjectSpace(p.CFrame)
	end
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t > d or not model.Parent then
			conn:Disconnect()
			model:Destroy()
			return
		end
		local grow = math.min(1, t / 0.25)
		local fade = math.clamp((t - (d - 0.4)) / 0.4, 0, 1)
		local rot = center * ANG(0, t * 1.6, 0)
		for i, p in parts do
			local rel = base[i]
			p.CFrame = rot * CF(rel.Position * grow) * (rel - rel.Position)
			p.Transparency = fade
		end
	end)
end

----------------------------------------------------------------------------------------------------
-- projectiles and beams
----------------------------------------------------------------------------------------------------
-- follow a moving target: getTo() is called every frame
function VFX.projectile(from: Vector3, getTo: () -> Vector3, dur: number, color: any, style: string?)
	if typeof(from) ~= "Vector3" or typeof(getTo()) ~= "Vector3" then
		return
	end
	local c = hex(color)
	local st = style or "orb"
	local size = st == "bomb" and 1.1 or (st == "orb" and 0.9 or 0.45)
	local p = part(CF(from), V3(size, size, st == "bolt" and 1.6 or size), c, (st == "bolt") and Enum.PartType.Block or Enum.PartType.Ball)
	if st == "bomb" then
		p.Material = M.SmoothPlastic
		p.Color = Color3.fromRGB(40, 40, 50)
		local fuse = part(CF(from), V3(0.35, 0.35, 0.35), c, Enum.PartType.Ball)
		fuse.Parent = p
	end
	local a0 = Instance.new("Attachment")
	a0.Position = V3(0, 0.25, 0)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = V3(0, -0.25, 0)
	a1.Parent = p
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Color = ColorSequence.new(c, Color3.new(1, 1, 1))
	tr.Transparency = NumberSequence.new(0.2, 1)
	tr.Lifetime = 0.18
	tr.LightEmission = 1
	tr.FaceCamera = true
	tr.WidthScale = NumberSequence.new(1, 0)
	tr.Parent = p
	local start = os.clock()
	local arc = (st == "bomb" or st == "orb") and math.min(8, (getTo() - from).Magnitude * 0.25) or 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min(1, (os.clock() - start) / math.max(dur, 0.03))
		local to = getTo()
		if typeof(to) ~= "Vector3" or not p.Parent then
			conn:Disconnect()
			p:Destroy()
			return
		end
		local pos = from:Lerp(to, t) + V3(0, math.sin(t * math.pi) * arc, 0)
		p.CFrame = CFrame.lookAt(pos, to + V3(1e-3, 0, 0))
		if t >= 1 then
			conn:Disconnect()
			p.Transparency = 1
			Debris:AddItem(p, 0.2)
		end
	end)
end

function VFX.beam(from: Vector3, to: Vector3, color: any, width: number?, dur: number?)
	local c = hex(color)
	local w = width or 0.5
	local d = dur or 0.18
	local len = (to - from).Magnitude
	local cf = CFrame.lookAt((from + to) / 2, to)
	local outer = part(cf, V3(w, w, len), c)
	outer.Transparency = 0.25
	local inner = part(cf, V3(w * 0.4, w * 0.4, len), Color3.new(1, 1, 1))
	tween(outer, d, { Size = V3(0.05, 0.05, len), Transparency = 1 })
	tween(inner, d, { Size = V3(0.02, 0.02, len), Transparency = 1 })
	Debris:AddItem(outer, d + 0.05)
	Debris:AddItem(inner, d + 0.05)
	burstParticles(to, c, 6, 10, 0.5)
end

-- jagged lightning between two points
function VFX.bolt(from: Vector3, to: Vector3, color: any, dur: number?, thick: number?)
	local c = hex(color, Color3.fromRGB(255, 230, 80))
	local d = dur or 0.18
	local n = 6
	local prev = from
	local rng = Random.new()
	local dir = to - from
	local side = dir:Cross(V3(0, 1, 0))
	if side.Magnitude < 0.01 then
		side = V3(1, 0, 0)
	end
	side = side.Unit
	for i = 1, n do
		local t = i / n
		local nxt = (i == n) and to or from + dir * t + side * rng:NextNumber(-1, 1) * dir.Magnitude * 0.08 + V3(0, rng:NextNumber(-0.6, 0.6), 0)
		local seg = part(CFrame.lookAt((prev + nxt) / 2, nxt), V3((thick or 0.3), (thick or 0.3), (nxt - prev).Magnitude), c)
		tween(seg, d, { Transparency = 1 })
		Debris:AddItem(seg, d + 0.05)
		prev = nxt
	end
	burstParticles(to, c, 5, 8, 0.5)
end

-- a lightning strike from the sky
function VFX.skyStrike(at: Vector3, color: any)
	VFX.bolt(at + V3(math.random(-6, 6), 45, math.random(-6, 6)), at, color, 0.35, 0.7)
	VFX.explosion(at, 3, color)
end

-- an orbital laser that drills straight down
function VFX.orbital(at: Vector3, color: any)
	local c = hex(color)
	local top = at + V3(0, 80, 0)
	local outer = part(CFrame.lookAt((top + at) / 2, at), V3(5, 5, 80), c)
	outer.Transparency = 0.3
	tween(outer, 0.6, { Size = V3(0.2, 0.2, 80), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(outer, 0.65)
	VFX.explosion(at, 6, c, true)
	VFX.ring(at, 12, c, 0.6)
end

function VFX.meteor(at: Vector3, radius: number, color: any, onLand: (() -> ())?)
	local c = hex(color, Color3.fromRGB(255, 140, 40))
	VFX.magicCircle(at, radius * 0.6, c, 0.7)
	local start = at + V3(-25, 60, -15)
	local rock = part(CF(start), V3(4, 4, 4), Color3.fromRGB(70, 40, 30), Enum.PartType.Ball, M.Slate)
	local glow = part(CF(start), V3(5, 5, 5), c, Enum.PartType.Ball)
	glow.Transparency = 0.4
	if VFX.quality >= 2 then
		local e = Instance.new("ParticleEmitter")
		e.Texture = TEX.fire
		e.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), c)
		e.Size = NumberSequence.new(4, 1)
		e.Lifetime = NumberRange.new(0.3, 0.5)
		e.Rate = 80
		e.LightEmission = 1
		e.Speed = NumberRange.new(2, 4)
		e.Parent = glow
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min(1, (os.clock() - t0) / 0.6)
		local pos = start:Lerp(at, t * t)
		rock.CFrame = CF(pos)
		glow.CFrame = CF(pos)
		if t >= 1 then
			conn:Disconnect()
			rock:Destroy()
			glow:Destroy()
			VFX.explosion(at, radius, c, true)
			VFX.ring(at, radius * 1.4, c, 0.6)
			if onLand then
				onLand()
			end
		end
	end)
end

-- ice crystals around something for a while
function VFX.freeze(at: Vector3, size: number, dur: number): Model
	local m = Instance.new("Model")
	m.Name = "Ice"
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local h = size * (0.8 + (i % 2) * 0.5)
		local p = part(CF(at + V3(math.cos(a) * size * 0.35, h / 2, math.sin(a) * size * 0.35)) * ANG(math.cos(a) * 0.3, a, math.sin(a) * 0.3), V3(size * 0.45, h, size * 0.45), Color3.fromRGB(180, 230, 255), nil, M.Glass)
		p.Transparency = 0.35
		p.Parent = m
	end
	m.Parent = parent()
	burstParticles(at + V3(0, size / 2, 0), Color3.fromRGB(200, 240, 255), 10, 8, 0.6)
	task.delay(dur, function()
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				tween(p, 0.25, { Transparency = 1, Size = p.Size * 0.6 })
			end
		end
		Debris:AddItem(m, 0.3)
	end)
	return m
end

-- burning ground that lasts a few seconds
function VFX.zone(at: Vector3, radius: number, color: any, dur: number)
	local c = hex(color)
	local disc = part(CF(at + V3(0, 0.25, 0)) * ANG(0, 0, math.pi / 2), V3(0.15, radius * 2, radius * 2), c, Enum.PartType.Cylinder)
	disc.Transparency = 0.55
	if VFX.quality >= 2 then
		local e = Instance.new("ParticleEmitter")
		e.Texture = TEX.fire
		e.Color = ColorSequence.new(Color3.fromRGB(255, 210, 90), c)
		e.Size = NumberSequence.new(1.6, 0.2)
		e.Lifetime = NumberRange.new(0.5, 0.9)
		e.Rate = 30
		e.Speed = NumberRange.new(2, 5)
		e.LightEmission = 1
		e.Shape = Enum.ParticleEmitterShape.Cylinder
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.EmissionDirection = Enum.NormalId.Right
		e.Parent = disc
	end
	task.delay(dur - 0.4, function()
		tween(disc, 0.4, { Transparency = 1 })
	end)
	Debris:AddItem(disc, dur)
end

-- shockwave + dust for a ground slam
function VFX.quake(at: Vector3, radius: number)
	VFX.ring(at, radius, Color3.fromRGB(255, 240, 210), 0.5)
	VFX.ring(at, radius * 0.6, Color3.fromRGB(200, 160, 110), 0.4)
	burstParticles(at + V3(0, 0.5, 0), Color3.fromRGB(190, 160, 120), 30, 22, 1.4, TEX.smoke, 0.8)
	local n = VFX.quality >= 2 and 10 or 5
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		local p = at + V3(math.cos(a), 0, math.sin(a)) * radius * 0.5
		local r = part(CF(p) * ANG(math.random(), math.random() * 6, math.random()), V3(1.2, 1.2, 1.2), Color3.fromRGB(140, 120, 100), nil, M.Slate)
		tween(r, 0.25, { CFrame = r.CFrame + V3(0, 2.5, 0) })
		task.delay(0.25, function()
			tween(r, 0.3, { CFrame = r.CFrame - V3(0, 3.5, 0), Transparency = 1 })
		end)
		Debris:AddItem(r, 0.6)
	end
end

-- thick vines wrapping an enemy
function VFX.roots(at: Vector3)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2
		local base = at + V3(math.cos(a) * 1.4, 0, math.sin(a) * 1.4)
		local v = part(CFrame.lookAt(base, at + V3(0, 3, 0)) * CF(0, 0, -1.5), V3(0.45, 0.45, 0.1), Color3.fromRGB(80, 160, 70), nil, M.Grass)
		tween(v, 0.25, { Size = V3(0.45, 0.45, 3) })
		task.delay(1.2, function()
			tween(v, 0.3, { Transparency = 1 })
		end)
		Debris:AddItem(v, 1.6)
	end
end

-- turned to dust (Nebulos)
function VFX.dust(at: Vector3, color: any)
	burstParticles(at + V3(0, 2, 0), hex(color, Color3.fromRGB(140, 110, 90)), 26, 6, 0.6, TEX.smoke, 1.4)
end

----------------------------------------------------------------------------------------------------
-- floating text and damage numbers
----------------------------------------------------------------------------------------------------
local pool: { BillboardGui } = {}

function VFX.text(at: Vector3, s: string, color: any, scale: number?, crit: boolean?)
	local bb = table.remove(pool)
	if not bb then
		bb = Instance.new("BillboardGui")
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.Size = UDim2.fromOffset(160, 40)
		local tl = Instance.new("TextLabel")
		tl.Name = "T"
		tl.BackgroundTransparency = 1
		tl.Size = UDim2.fromScale(1, 1)
		tl.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
		tl.TextScaled = true
		tl.TextStrokeTransparency = 0
		tl.Parent = bb
	end
	local holder = part(CF(at), V3(0.1, 0.1, 0.1), Color3.new())
	holder.Transparency = 1
	bb.Adornee = holder
	bb.Parent = holder
	local sc = scale or 1
	bb.Size = UDim2.fromOffset(120 * sc, 32 * sc)
	local tl = bb:FindFirstChild("T") :: TextLabel
	tl.Text = s
	tl.TextColor3 = hex(color)
	tl.TextTransparency = 0
	tl.TextStrokeTransparency = 0
	tl.Rotation = crit and math.random(-8, 8) or 0
	bb.StudsOffsetWorldSpace = V3(math.random() - 0.5, 0, math.random() - 0.5)
	local up = crit and 4 or 3
	tween(holder, 0.9, { CFrame = CF(at + V3(0, up, 0)) }, Enum.EasingStyle.Quart)
	if crit then
		bb.Size = UDim2.fromOffset(170 * sc, 46 * sc)
		tween(bb, 0.15, { Size = UDim2.fromOffset(120 * sc, 32 * sc) }, Enum.EasingStyle.Back)
	end
	task.delay(0.55, function()
		tween(tl, 0.35, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
	task.delay(0.95, function()
		bb.Parent = nil
		bb.Adornee = nil
		holder:Destroy()
		if #pool < 60 then
			table.insert(pool, bb)
		end
	end)
end

function VFX.coins(at: Vector3, n: number)
	for _ = 1, math.min(n, VFX.quality >= 2 and 6 or 2) do
		local c = part(CF(at + V3(0, 1, 0)) * ANG(0, 0, math.pi / 2), V3(0.15, 0.7, 0.7), Color3.fromRGB(255, 205, 60), Enum.PartType.Cylinder, M.Metal)
		local dir = V3(math.random() - 0.5, 0, math.random() - 0.5).Unit * math.random(2, 4)
		tween(c, 0.35, { CFrame = c.CFrame + V3(0, 3, 0) + dir * 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.35, function()
			tween(c, 0.3, { CFrame = c.CFrame - V3(0, 3, 0) + dir * 0.5, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		Debris:AddItem(c, 0.7)
	end
end

return VFX
