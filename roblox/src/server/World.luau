-- Builds the whole map in code: the sunset city lobby and the battle arena.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local World = {}

local C = Color3.fromRGB
World.ARENA = Vector3.new(0, 0, 900)

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function label(parent: Instance, text: string, color: Color3, size: number, offset: number): TextLabel
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(size, 0, size * 0.22, 0)
	bb.StudsOffset = Vector3.new(0, offset, 0)
	bb.LightInfluence = 0
	bb.MaxDistance = 250
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.new(0, 0, 0)
	t.Parent = bb
	bb.Parent = parent
	return t
end

local function ring(center: CFrame, radius: number, count: number, color: Color3, parent: Instance, thick: number?)
	for i = 0, count - 1 do
		local a = i / count * math.pi * 2
		local seg = 2 * math.pi * radius / count + 0.3
		part({
			Size = Vector3.new(thick or 1.2, thick or 1.2, seg),
			CFrame = center * CFrame.Angles(0, 0, a) * CFrame.new(0, radius, 0) * CFrame.Angles(0, math.rad(90), 0),
			Color = color,
			Material = Enum.Material.Neon,
			CanCollide = false,
			CastShadow = false,
		}, parent)
	end
end

local function lighting()
	Lighting.ClockTime = 17.7
	Lighting.Brightness = 2.4
	Lighting.GlobalShadows = true
	Lighting.OutdoorAmbient = C(150, 120, 140)
	Lighting.Ambient = C(70, 60, 85)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	for _, c in Lighting:GetChildren() do
		if c:IsA("PostEffect") or c:IsA("Atmosphere") or c:IsA("Sky") then c:Destroy() end
	end
	local atm = Instance.new("Atmosphere")
	atm.Density = 0.32
	atm.Offset = 0.2
	atm.Color = C(255, 190, 160)
	atm.Decay = C(120, 70, 120)
	atm.Glare = 0.6
	atm.Haze = 1.6
	atm.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.4
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.15
	cc.Contrast = 0.08
	cc.TintColor = C(255, 240, 235)
	cc.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.08
	rays.Parent = Lighting
end

local function tree(pos: Vector3, parent: Instance)
	local h = 7 + math.random() * 4
	part({ Size = Vector3.new(h, 1.4, 1.4), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(110, 75, 50), Material = Enum.Material.Wood }, parent)
	local green = C(60 + math.random(0, 40), 150 + math.random(0, 40), 70)
	part({ Size = Vector3.one * (7 + math.random() * 3), Position = pos + Vector3.new(0, h + 2.5, 0), Shape = Enum.PartType.Ball, Color = green, Material = Enum.Material.Grass }, parent)
	part({ Size = Vector3.one * 5, Position = pos + Vector3.new(2, h + 0.5, 1), Shape = Enum.PartType.Ball, Color = green:Lerp(Color3.new(0, 0, 0), 0.1), Material = Enum.Material.Grass }, parent)
end

local function lamp(pos: Vector3, parent: Instance)
	part({ Size = Vector3.new(0.6, 12, 0.6), Position = pos + Vector3.new(0, 6, 0), Color = C(40, 40, 50), Material = Enum.Material.Metal }, parent)
	local bulb = part({ Size = Vector3.new(1.6, 1.6, 1.6), Position = pos + Vector3.new(0, 12.6, 0), Shape = Enum.PartType.Ball, Color = C(255, 220, 150), Material = Enum.Material.Neon, CanCollide = false }, parent)
	local l = Instance.new("PointLight")
	l.Color = C(255, 200, 140)
	l.Range = 18
	l.Brightness = 1.6
	l.Shadows = false
	l.Parent = bulb
end

local function building(pos: Vector3, w: number, d: number, h: number, parent: Instance)
	local cols = { C(70, 80, 120), C(110, 70, 90), C(60, 90, 100), C(130, 110, 90), C(80, 70, 110) }
	local col = cols[math.random(1, #cols)]
	part({ Size = Vector3.new(w, h, d), Position = pos + Vector3.new(0, h / 2, 0), Color = col, Material = Enum.Material.Concrete }, parent)
	part({ Size = Vector3.new(w + 1, 1, d + 1), Position = pos + Vector3.new(0, h + 0.5, 0), Color = col:Lerp(Color3.new(0, 0, 0), 0.3), Material = Enum.Material.Concrete }, parent)
	-- lit window strips on all four sides
	local wc = ({ C(255, 210, 120), C(150, 220, 255), C(255, 150, 200) })[math.random(1, 3)]
	for y = 6, h - 4, 7 do
		for _, side in { 1, -1 } do
			part({ Size = Vector3.new(w * 0.8, 2.2, 0.3), Position = pos + Vector3.new(0, y, side * (d / 2 + 0.1)), Color = wc, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false }, parent)
			part({ Size = Vector3.new(0.3, 2.2, d * 0.8), Position = pos + Vector3.new(side * (w / 2 + 0.1), y, 0), Color = wc, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false }, parent)
		end
	end
end

local function skyline(center: Vector3, r0: number, r1: number, count: number, parent: Instance)
	for i = 1, count do
		local a = i / count * math.pi * 2 + math.random() * 0.1
		local r = r0 + math.random() * (r1 - r0)
		building(center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), 18 + math.random(0, 14), 18 + math.random(0, 14), 30 + math.random(0, 70), parent)
	end
end

-------------------------------------------------------------------- LOBBY
local function buildLobby(root: Folder, heroTemplates: Folder)
	local f = Instance.new("Folder")
	f.Name = "Lobby"
	f.Parent = root
	part({ Name = "Ground", Size = Vector3.new(520, 2, 520), Position = Vector3.new(0, -1, 0), Color = C(90, 160, 80), Material = Enum.Material.Grass }, f)
	part({ Name = "Plaza", Size = Vector3.new(1, 130, 130), CFrame = CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(200, 190, 175), Material = Enum.Material.Cobblestone }, f)
	part({ Size = Vector3.new(1.1, 40, 40), CFrame = CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(170, 160, 150), Material = Enum.Material.Slate }, f)
	-- roads out of the plaza
	for i = 0, 3 do
		local a = i * math.pi / 2
		part({ Size = Vector3.new(14, 0.2, 140), CFrame = CFrame.new(0, 0.12, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -130), Color = C(60, 60, 66), Material = Enum.Material.Asphalt }, f)
	end
	-- fountain
	part({ Size = Vector3.new(3, 22, 22), CFrame = CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(220, 215, 205), Material = Enum.Material.Marble }, f)
	part({ Size = Vector3.new(0.5, 19, 19), CFrame = CFrame.new(0, 2.9, 0) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(80, 180, 255), Material = Enum.Material.Glass, Transparency = 0.25, CanCollide = false }, f)
	part({ Size = Vector3.new(2.5, 9, 2.5), Position = Vector3.new(0, 7, 0), Color = C(220, 215, 205), Material = Enum.Material.Marble }, f)
	local jet = part({ Size = Vector3.new(1.4, 6, 1.4), Position = Vector3.new(0, 13, 0), Color = C(150, 220, 255), Material = Enum.Material.Neon, Transparency = 0.4, CanCollide = false }, f)
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(C(180, 230, 255))
	pe.Speed = NumberRange.new(8, 12)
	pe.SpreadAngle = Vector2.new(25, 25)
	pe.Acceleration = Vector3.new(0, -25, 0)
	pe.Lifetime = NumberRange.new(1, 1.4)
	pe.Rate = 60
	pe.Size = NumberSequence.new(0.5, 0.1)
	pe.Transparency = NumberSequence.new(0.2, 1)
	pe.Parent = jet

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = Vector3.new(10, 0.4, 10)
	spawn.Position = Vector3.new(0, 0.3, 30)
	spawn.Color = C(255, 210, 60)
	spawn.Material = Enum.Material.Neon
	spawn.Transparency = 0.5
	spawn.Duration = 0
	spawn.Parent = f
	World.lobbySpawn = CFrame.new(0, 4, 30)

	-- SUMMON TEMPLE (west)
	local sx = Vector3.new(-80, 0, 0)
	part({ Size = Vector3.new(44, 2, 36), Position = sx + Vector3.new(0, 1, 0), Color = C(235, 225, 245), Material = Enum.Material.Marble }, f)
	for _, p in { Vector3.new(-18, 0, -14), Vector3.new(18, 0, -14), Vector3.new(-18, 0, 14), Vector3.new(18, 0, 14) } do
		part({ Size = Vector3.new(3, 22, 3), Position = sx + p + Vector3.new(0, 13, 0), Color = C(245, 240, 255), Material = Enum.Material.Marble }, f)
	end
	part({ Size = Vector3.new(46, 2, 38), Position = sx + Vector3.new(0, 25, 0), Color = C(130, 80, 200), Material = Enum.Material.Marble }, f)
	part({ Size = Vector3.new(30, 2, 24), Position = sx + Vector3.new(0, 27, 0), Color = C(255, 200, 60), Material = Enum.Material.Metal }, f)
	local portalCF = CFrame.new(sx + Vector3.new(0, 12, 0)) * CFrame.Angles(0, math.rad(90), 0)
	ring(portalCF, 8, 28, C(200, 120, 255), f, 1.3)
	local core = part({ Size = Vector3.new(0.4, 15, 15), CFrame = portalCF * CFrame.Angles(0, math.rad(90), 0), Shape = Enum.PartType.Cylinder, Color = C(150, 80, 255), Material = Enum.Material.ForceField, CanCollide = false }, f)
	local pl = Instance.new("PointLight")
	pl.Color = C(200, 120, 255)
	pl.Range = 30
	pl.Brightness = 2
	pl.Parent = core
	local crystal = part({ Name = "SummonCrystal", Size = Vector3.new(3, 5, 3), CFrame = CFrame.new(sx + Vector3.new(14, 5, 0)) * CFrame.Angles(0, math.rad(45), 0), Color = C(120, 220, 255), Material = Enum.Material.Neon }, f)
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "Summon"
	pp.ActionText = "Summon Heroes"
	pp.ObjectText = "Hero Portal"
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.Parent = crystal
	label(core, "✨ SUMMON HEROES", C(255, 220, 255), 26, 12)

	-- PLAY PORTAL (east)
	local px = Vector3.new(80, 0, 0)
	part({ Size = Vector3.new(30, 1, 30), Position = px + Vector3.new(0, 0.5, 0), Color = C(60, 60, 70), Material = Enum.Material.DiamondPlate }, f)
	local pad = part({ Name = "PlayPad", Size = Vector3.new(18, 0.4, 18), Position = px + Vector3.new(0, 1.2, 0), Color = C(60, 255, 120), Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false }, f)
	for _, z in { -12, 12 } do
		part({ Size = Vector3.new(3, 24, 3), Position = px + Vector3.new(0, 12, z), Color = C(50, 50, 60), Material = Enum.Material.Metal }, f)
	end
	part({ Size = Vector3.new(4, 3, 28), Position = px + Vector3.new(0, 25, 0), Color = C(50, 50, 60), Material = Enum.Material.Metal }, f)
	part({ Size = Vector3.new(4.2, 1, 26), Position = px + Vector3.new(0, 23.2, 0), Color = C(60, 255, 120), Material = Enum.Material.Neon, CanCollide = false }, f)
	World.playPad = pad
	World.playLabel = label(pad, "⚔️ PLAY: step on the pad!", C(140, 255, 170), 34, 14)
	local pe2 = Instance.new("ParticleEmitter")
	pe2.Color = ColorSequence.new(C(120, 255, 160))
	pe2.LightEmission = 1
	pe2.Speed = NumberRange.new(3, 6)
	pe2.Lifetime = NumberRange.new(1.5, 2.5)
	pe2.Rate = 25
	pe2.Size = NumberSequence.new(0.4, 0)
	pe2.EmissionDirection = Enum.NormalId.Top
	pe2.Parent = pad

	-- HALL OF HEROES (north): every hero on a pedestal
	local hx = Vector3.new(0, 0, -95)
	part({ Size = Vector3.new(90, 1.4, 40), Position = hx + Vector3.new(0, 0.7, 0), Color = C(60, 55, 80), Material = Enum.Material.Slate }, f)
	label(part({ Size = Vector3.new(1, 1, 1), Position = hx + Vector3.new(0, 16, -12), Transparency = 1, CanCollide = false }, f), "🦸 HALL OF HEROES", C(255, 220, 120), 34, 0)
	local n = #Config.Heroes
	for i, h in Config.Heroes do
		local x = (i - (n + 1) / 2) * 8.4
		local rc = Config.Rarities[h.rarity].color
		local ped = part({ Size = Vector3.new(2, 6, 6), CFrame = CFrame.new(hx + Vector3.new(x, 2.4, -4)) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(40, 40, 50), Material = Enum.Material.Marble }, f)
		part({ Size = Vector3.new(0.3, 6.4, 6.4), CFrame = ped.CFrame * CFrame.new(1.05, 0, 0), Shape = Enum.PartType.Cylinder, Color = rc, Material = Enum.Material.Neon, CanCollide = false }, f)
		local tpl = heroTemplates:FindFirstChild(h.id)
		if tpl then
			local m = tpl:Clone()
			local hum = m:FindFirstChildOfClass("Humanoid")
			local hip = hum and hum.HipHeight or 2
			m:PivotTo(CFrame.new(hx + Vector3.new(x, 3.4 + hip + m.PrimaryPart.Size.Y / 2, -4)) * CFrame.Angles(0, math.pi, 0))
			m.Parent = f
			local t = label(m.PrimaryPart, h.name, rc, 7, 4.5 * (h.look.scale or 1))
			t.Parent.MaxDistance = 70
		end
	end
	local podium = part({ Name = "TeamPodium", Size = Vector3.new(6, 3, 4), Position = hx + Vector3.new(0, 2.9, 14), Color = C(255, 200, 60), Material = Enum.Material.Metal }, f)
	local tp = Instance.new("ProximityPrompt")
	tp.Name = "Team"
	tp.ActionText = "Manage Team"
	tp.ObjectText = "Hero Roster"
	tp.HoldDuration = 0
	tp.MaxActivationDistance = 12
	tp.RequiresLineOfSight = false
	tp.Parent = podium

	-- city all around
	skyline(Vector3.zero, 175, 235, 34, f)
	for i = 1, 22 do
		local a = i / 22 * math.pi * 2
		tree(Vector3.new(math.cos(a) * (72 + math.random(0, 10)), 0, math.sin(a) * (72 + math.random(0, 10))), f)
	end
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2 + 0.26
		lamp(Vector3.new(math.cos(a) * 62, 0, math.sin(a) * 62), f)
	end
	-- invisible walls so nobody walks off the map
	for _, w in { { Vector3.new(0, 30, 262), Vector3.new(524, 60, 4) }, { Vector3.new(0, 30, -262), Vector3.new(524, 60, 4) }, { Vector3.new(262, 30, 0), Vector3.new(4, 60, 524) }, { Vector3.new(-262, 30, 0), Vector3.new(4, 60, 524) } } do
		part({ Size = w[2], Position = w[1], Transparency = 1 }, f)
	end
end

-------------------------------------------------------------------- ARENA
local PATH = {
	Vector3.new(-95, 0, -70),
	Vector3.new(65, 0, -70),
	Vector3.new(65, 0, -25),
	Vector3.new(-60, 0, -25),
	Vector3.new(-60, 0, 22),
	Vector3.new(65, 0, 22),
	Vector3.new(65, 0, 66),
	Vector3.new(-82, 0, 66),
}

local function buildArena(root: Folder)
	local A = World.ARENA
	local f = Instance.new("Folder")
	f.Name = "Arena"
	f.Parent = root
	local ground = part({ Name = "ArenaGround", Size = Vector3.new(220, 2, 200), Position = A + Vector3.new(0, -1, 0), Color = C(110, 165, 90), Material = Enum.Material.Grass }, f)
	World.arenaGround = ground
	local pathFolder = Instance.new("Folder")
	pathFolder.Name = "PathPoints"
	pathFolder.Parent = ReplicatedStorage
	World.path = {}
	World.pathLen = 0
	World.cum = { 0 }
	for i, p in PATH do
		local wp = A + p + Vector3.new(0, 0.1, 0)
		World.path[i] = wp
		local v = Instance.new("Vector3Value")
		v.Name = tostring(i)
		v.Value = wp
		v.Parent = pathFolder
		if i > 1 then
			local a, b = World.path[i - 1], wp
			local len = (b - a).Magnitude
			World.pathLen += len
			World.cum[i] = World.pathLen
			part({ Name = "Path", Size = Vector3.new(10, 0.3, len + 10), CFrame = CFrame.lookAt((a + b) / 2, b), Color = C(205, 180, 130), Material = Enum.Material.Sand }, f)
			-- curbs
			for _, side in { -1, 1 } do
				part({ Size = Vector3.new(0.6, 0.6, len + 10.6), CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.new(side * 5.3, 0.15, 0), Color = C(140, 130, 120), Material = Enum.Material.Concrete }, f)
			end
		end
	end
	-- enemy portal at the start
	local s = World.path[1]
	local pcf = CFrame.new(s + Vector3.new(-4, 7, 0)) * CFrame.Angles(0, math.rad(90), 0)
	ring(pcf, 6.5, 22, C(170, 40, 255), f, 1.1)
	local core = part({ Size = Vector3.new(0.4, 12, 12), CFrame = pcf * CFrame.Angles(0, math.rad(90), 0), Shape = Enum.PartType.Cylinder, Color = C(60, 0, 90), Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false }, f)
	local l = Instance.new("PointLight")
	l.Color = C(190, 60, 255)
	l.Range = 26
	l.Brightness = 2
	l.Parent = core
	-- the city base at the end
	local e = World.path[#World.path]
	local baseF = Instance.new("Model")
	baseF.Name = "Base"
	baseF.Parent = f
	part({ Size = Vector3.new(16, 2, 16), Position = e + Vector3.new(-8, 1, 0), Color = C(90, 90, 100), Material = Enum.Material.Concrete }, baseF)
	local tower = part({ Size = Vector3.new(10, 22, 10), Position = e + Vector3.new(-8, 13, 0), Color = C(70, 110, 200), Material = Enum.Material.SmoothPlastic }, baseF)
	part({ Size = Vector3.new(12, 2, 12), Position = e + Vector3.new(-8, 25, 0), Color = C(255, 200, 60), Material = Enum.Material.Metal }, baseF)
	local beacon = part({ Size = Vector3.new(3, 3, 3), Position = e + Vector3.new(-8, 28, 0), Shape = Enum.PartType.Ball, Color = C(120, 220, 255), Material = Enum.Material.Neon }, baseF)
	local bl = Instance.new("PointLight")
	bl.Color = C(120, 220, 255)
	bl.Range = 30
	bl.Parent = beacon
	World.baseLabel = label(tower, "🏙️ CITY 100/100", C(255, 255, 255), 30, 16)
	-- heroes and enemies live here
	for _, n in { "Heroes", "Enemies", "Fx" } do
		local x = Instance.new("Folder")
		x.Name = n
		x.Parent = f
	end
	World.arenaFolder = f
	World.arenaSpawn = CFrame.new(A + Vector3.new(0, 4, 86))
	-- trees and buildings outside the field
	skyline(A, 140, 190, 26, f)
	for i = 1, 30 do
		local x = math.random(-105, 105)
		local z = ({ -92, 92 })[math.random(1, 2)]
		if math.abs(z - 66) > 8 and math.abs(x) > 12 then tree(A + Vector3.new(x, 0, z + math.random(-3, 3)), f) end
	end
	for _, w in { { Vector3.new(0, 30, 101), Vector3.new(224, 60, 4) }, { Vector3.new(0, 30, -101), Vector3.new(224, 60, 4) }, { Vector3.new(111, 30, 0), Vector3.new(4, 60, 204) }, { Vector3.new(-111, 30, 0), Vector3.new(4, 60, 204) } } do
		part({ Size = w[2], Position = A + w[1], Transparency = 1 }, f)
	end
end

-- position along the path at a distance from the start
function World.posAt(dist: number): (Vector3, Vector3)
	local P, cum = World.path, World.cum
	for i = 2, #P do
		if dist <= cum[i] then
			local a, b = P[i - 1], P[i]
			local t = (dist - cum[i - 1]) / (cum[i] - cum[i - 1])
			return a:Lerp(b, t), (b - a).Unit
		end
	end
	local n = #P
	return P[n], (P[n] - P[n - 1]).Unit
end

local function distToSegment(p: Vector3, a: Vector3, b: Vector3): number
	local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local ap = Vector3.new(p.X - a.X, 0, p.Z - a.Z)
	local t = math.clamp(ap:Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
	return (ap - ab * t).Magnitude
end

-- can a hero stand here? (not on the road, inside the field)
function World.validSpot(pos: Vector3): (boolean, string?)
	local rel = pos - World.ARENA
	if math.abs(rel.X) > 104 or math.abs(rel.Z) > 94 or math.abs(rel.Y) > 3 then return false, "Place heroes inside the battlefield" end
	for i = 2, #World.path do
		if distToSegment(pos, World.path[i - 1], World.path[i]) < 7 then return false, "Can't place on the road" end
	end
	return true, nil
end

function World.build(heroTemplates: Folder)
	math.randomseed(7)
	lighting()
	local root = Instance.new("Folder")
	root.Name = "Map"
	root.Parent = workspace
	buildLobby(root, heroTemplates)
	buildArena(root)
	math.randomseed(os.time())
end

return World
