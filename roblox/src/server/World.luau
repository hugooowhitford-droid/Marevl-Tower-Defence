-- Builds the whole map in code: the sunset city lobby and the battle arena.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Rig = require(ReplicatedStorage.Shared.Rig)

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
local hallSpots: { [string]: { top: Vector3, folder: Instance, color: Color3 } } = {}
World.pads = {} :: { [string]: { part: BasePart, label: TextLabel } }
World.boards = {} :: { [string]: Frame }

local function prompt(parent: Instance, name: string, action: string, object: string, dist: number?)
	local pp = Instance.new("ProximityPrompt")
	pp.Name = name
	pp.ActionText = action
	pp.ObjectText = object
	pp.HoldDuration = 0
	pp.MaxActivationDistance = dist or 14
	pp.RequiresLineOfSight = false
	pp.Parent = parent
	return pp
end

local function column(pos: Vector3, h: number, color: Color3, parent: Instance)
	part({ Size = Vector3.new(4, 1.2, 4), Position = pos + Vector3.new(0, 0.6, 0), Color = color:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.Marble }, parent)
	part({ Size = Vector3.new(h - 2.4, 2.6, 2.6), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = color, Material = Enum.Material.Marble }, parent)
	part({ Size = Vector3.new(4, 1.2, 4), Position = pos + Vector3.new(0, h - 0.6, 0), Color = color:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.Marble }, parent)
end

local function banner(cf: CFrame, w: number, h: number, color: Color3, text: string, parent: Instance)
	local b = part({ Size = Vector3.new(w, h, 0.3), CFrame = cf, Color = color, Material = Enum.Material.Fabric, CanCollide = false }, parent)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(w * 40, h * 40)
	sg.LightInfluence = 0.2
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(0.9, 0.8)
	t.Position = UDim2.fromScale(0.05, 0.1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.2
	t.Parent = sg
	sg.Parent = b
	-- the back reads the same
	local sg2 = sg:Clone()
	sg2.Face = Enum.NormalId.Back
	sg2.Parent = b
	return b
end

local function flowers(pos: Vector3, parent: Instance)
	part({ Size = Vector3.new(10, 1.2, 4), Position = pos + Vector3.new(0, 0.6, 0), Color = C(120, 85, 60), Material = Enum.Material.Wood }, parent)
	part({ Size = Vector3.new(9.4, 0.4, 3.4), Position = pos + Vector3.new(0, 1.3, 0), Color = C(70, 50, 35), Material = Enum.Material.Ground }, parent)
	local cols = { C(255, 90, 120), C(255, 210, 60), C(180, 110, 255), C(255, 255, 255), C(255, 140, 60) }
	for i = 1, 9 do
		part({ Size = Vector3.one * 0.9, Position = pos + Vector3.new(-4 + i, 1.8, math.random(-10, 10) / 10), Shape = Enum.PartType.Ball, Color = cols[math.random(1, #cols)], Material = Enum.Material.SmoothPlastic, CanCollide = false }, parent)
	end
end

local function bench(cf: CFrame, parent: Instance)
	part({ Size = Vector3.new(6, 0.4, 2), CFrame = cf * CFrame.new(0, 1.6, 0), Color = C(150, 100, 60), Material = Enum.Material.Wood }, parent)
	part({ Size = Vector3.new(6, 1.6, 0.3), CFrame = cf * CFrame.new(0, 2.6, 0.9), Color = C(150, 100, 60), Material = Enum.Material.Wood }, parent)
	for _, x in { -2.6, 2.6 } do
		part({ Size = Vector3.new(0.4, 1.6, 2), CFrame = cf * CFrame.new(x, 0.8, 0), Color = C(40, 40, 45), Material = Enum.Material.Metal }, parent)
	end
end

local function board(cf: CFrame, title: string, color: Color3, parent: Instance): Frame
	part({ Size = Vector3.new(1, 18, 1), CFrame = cf * CFrame.new(-8, -1, 0.6), Color = C(40, 40, 50), Material = Enum.Material.Metal }, parent)
	part({ Size = Vector3.new(1, 18, 1), CFrame = cf * CFrame.new(8, -1, 0.6), Color = C(40, 40, 50), Material = Enum.Material.Metal }, parent)
	local b = part({ Size = Vector3.new(18, 20, 0.6), CFrame = cf * CFrame.new(0, 10, 0), Color = C(20, 24, 48), Material = Enum.Material.SmoothPlastic }, parent)
	part({ Size = Vector3.new(18.6, 0.6, 0.8), CFrame = cf * CFrame.new(0, 20.2, 0), Color = color, Material = Enum.Material.Neon, CanCollide = false }, parent)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(540, 600)
	sg.LightInfluence = 0
	sg.Parent = b
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -20, 0, 70)
	t.Position = UDim2.fromOffset(10, 8)
	t.BackgroundTransparency = 1
	t.Text = title
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.3
	t.Parent = sg
	local list = Instance.new("Frame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.Size = UDim2.new(1, -30, 1, -100)
	list.Position = UDim2.fromOffset(15, 88)
	list.Parent = sg
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 4)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = list
	return list
end

-- fill a leaderboard with { name, value } rows
function World.setBoard(which: string, rows: { { name: string, value: number } }, suffix: string)
	local list = World.boards[which]
	if not list then return end
	for _, c in list:GetChildren() do
		if c:IsA("TextLabel") then c:Destroy() end
	end
	local medals = { "🥇", "🥈", "🥉" }
	for i = 1, math.min(10, #rows) do
		local r = rows[i]
		local t = Instance.new("TextLabel")
		t.LayoutOrder = i
		t.Size = UDim2.new(1, 0, 0, 46)
		t.BackgroundColor3 = i % 2 == 0 and C(34, 40, 76) or C(28, 32, 62)
		t.BorderSizePixel = 0
		t.Text = ("  %s %s   %s %s"):format(medals[i] or ("#" .. i), r.name, tostring(r.value), suffix)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextScaled = true
		t.Font = Enum.Font.FredokaOne
		t.TextColor3 = i <= 3 and C(255, 214, 90) or C(230, 235, 255)
		t.Parent = list
	end
	if #rows == 0 then
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, 0, 0, 46)
		t.BackgroundTransparency = 1
		t.Text = "No scores yet. Be the first!"
		t.TextScaled = true
		t.Font = Enum.Font.FredokaOne
		t.TextColor3 = C(200, 205, 230)
		t.Parent = list
	end
end

local RAR_WHEEL = { 1, 2, 3, 4, 5, 6, 2, 1, 3, 2, 4, 1 }

local function buildLobby(root: Folder)
	local f = Instance.new("Folder")
	f.Name = "Lobby"
	f.Parent = root
	part({ Name = "Ground", Size = Vector3.new(520, 2, 520), Position = Vector3.new(0, -1, 0), Color = C(96, 168, 82), Material = Enum.Material.Grass }, f)
	part({ Name = "Plaza", Size = Vector3.new(1, 140, 140), CFrame = CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(205, 195, 178), Material = Enum.Material.Cobblestone }, f)
	part({ Size = Vector3.new(1.1, 46, 46), CFrame = CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(175, 165, 155), Material = Enum.Material.Slate }, f)
	-- golden star inlay
	for i = 0, 4 do
		part({ Size = Vector3.new(2, 0.2, 18), CFrame = CFrame.new(0, 0.22, 0) * CFrame.Angles(0, i * math.pi * 2 / 5, 0) * CFrame.new(0, 0, -9), Color = C(255, 205, 70), Material = Enum.Material.Metal, CanCollide = false }, f)
	end
	-- roads out of the plaza
	for i = 0, 3 do
		local a = i * math.pi / 2
		part({ Size = Vector3.new(16, 0.2, 150), CFrame = CFrame.new(0, 0.12, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -140), Color = C(62, 62, 70), Material = Enum.Material.Asphalt }, f)
		for _, side in { -1, 1 } do
			part({ Size = Vector3.new(4, 0.5, 150), CFrame = CFrame.new(0, 0.25, 0) * CFrame.Angles(0, a, 0) * CFrame.new(side * 10, 0, -140), Color = C(190, 185, 175), Material = Enum.Material.Concrete }, f)
		end
		for z = 80, 200, 20 do
			part({ Size = Vector3.new(0.6, 0.05, 6), CFrame = CFrame.new(0, 0.24, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -z), Color = C(255, 230, 120), Material = Enum.Material.SmoothPlastic, CanCollide = false }, f)
		end
	end
	-- fountain with a golden hero statue
	part({ Size = Vector3.new(3, 26, 26), CFrame = CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(225, 220, 210), Material = Enum.Material.Marble }, f)
	part({ Size = Vector3.new(0.5, 23, 23), CFrame = CFrame.new(0, 2.9, 0) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(80, 180, 255), Material = Enum.Material.Glass, Transparency = 0.25, CanCollide = false }, f)
	part({ Size = Vector3.new(4, 7, 4), Position = Vector3.new(0, 5.5, 0), Color = C(225, 220, 210), Material = Enum.Material.Marble }, f)
	local gold = C(255, 200, 60)
	part({ Size = Vector3.new(2.2, 3, 1.4), Position = Vector3.new(0, 11.4, 0), Color = gold, Material = Enum.Material.Foil }, f)
	part({ Size = Vector3.new(1.6, 1.6, 1.6), Position = Vector3.new(0, 13.8, 0), Color = gold, Material = Enum.Material.Foil }, f)
	for _, x in { -0.55, 0.55 } do
		part({ Size = Vector3.new(0.9, 3, 1), Position = Vector3.new(x, 8.6, 0), Color = gold, Material = Enum.Material.Foil }, f)
	end
	part({ Size = Vector3.new(0.8, 3.2, 0.8), CFrame = CFrame.new(1.6, 13, 0) * CFrame.Angles(0, 0, math.rad(-25)), Color = gold, Material = Enum.Material.Foil }, f)
	part({ Size = Vector3.new(0.8, 2.6, 0.8), Position = Vector3.new(-1.5, 11.2, 0), Color = gold, Material = Enum.Material.Foil }, f)
	part({ Size = Vector3.new(3.4, 3.8, 0.2), Position = Vector3.new(0, 11.6, 0.9), Color = C(200, 30, 50), Material = Enum.Material.Fabric, CanCollide = false }, f)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local jet = part({ Size = Vector3.new(0.6, 0.6, 0.6), Position = Vector3.new(math.cos(a) * 9, 3.2, math.sin(a) * 9), Color = C(150, 220, 255), Material = Enum.Material.Neon, Transparency = 0.5, CanCollide = false }, f)
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(C(190, 235, 255))
		pe.Speed = NumberRange.new(9, 12)
		pe.SpreadAngle = Vector2.new(6, 6)
		pe.Acceleration = Vector3.new(-math.cos(a) * 6, -28, -math.sin(a) * 6)
		pe.Lifetime = NumberRange.new(0.8, 1)
		pe.Rate = 30
		pe.Size = NumberSequence.new(0.35, 0.1)
		pe.Transparency = NumberSequence.new(0.2, 1)
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Parent = jet
	end
	label(part({ Size = Vector3.one, Position = Vector3.new(0, 17, 0), Transparency = 1, CanCollide = false }, f), "BRICKVALE", C(255, 230, 150), 22, 0)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = Vector3.new(10, 0.4, 10)
	spawn.Position = Vector3.new(0, 0.3, 42)
	spawn.Color = C(255, 210, 60)
	spawn.Material = Enum.Material.Neon
	spawn.Transparency = 0.5
	spawn.Duration = 0
	spawn.Parent = f
	World.lobbySpawn = CFrame.new(0, 4, 42)

	-- SUMMON TEMPLE (west) with a giant wheel
	local sx = Vector3.new(-100, 0, 0)
	part({ Size = Vector3.new(52, 2, 44), Position = sx + Vector3.new(0, 1, 0), Color = C(235, 225, 245), Material = Enum.Material.Marble }, f)
	part({ Size = Vector3.new(12, 1, 16), Position = sx + Vector3.new(28, 0.5, 0), Color = C(225, 215, 240), Material = Enum.Material.Marble }, f)
	for _, p in { Vector3.new(-22, 0, -18), Vector3.new(22, 0, -18), Vector3.new(-22, 0, 18), Vector3.new(22, 0, 18), Vector3.new(0, 0, -18), Vector3.new(0, 0, 18) } do
		column(sx + p + Vector3.new(0, 2, 0), 28, C(245, 240, 255), f)
	end
	part({ Size = Vector3.new(56, 2.4, 46), Position = sx + Vector3.new(0, 31, 0), Color = C(130, 80, 200), Material = Enum.Material.Marble }, f)
	part({ Size = Vector3.new(40, 6, 32), Position = sx + Vector3.new(0, 35, 0), Color = C(110, 65, 180), Material = Enum.Material.Marble }, f)
	part({ Size = Vector3.new(26, 2, 20), Position = sx + Vector3.new(0, 39, 0), Color = gold, Material = Enum.Material.Metal }, f)
	-- the wheel: coloured slices around a golden hub (the client spins it)
	local wheel = Instance.new("Model")
	wheel.Name = "SummonWheel"
	wheel.Parent = f
	local wc = sx + Vector3.new(-6, 16, 0)
	local hub = part({ Name = "Hub", Size = Vector3.new(1.6, 4, 4), CFrame = CFrame.new(wc) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, 0), Shape = Enum.PartType.Cylinder, Color = gold, Material = Enum.Material.Metal }, wheel)
	hub.CFrame = CFrame.lookAt(wc, wc + Vector3.new(1, 0, 0)) * CFrame.Angles(0, math.rad(90), 0)
	wheel.PrimaryPart = hub
	local n = #RAR_WHEEL
	for i, r in RAR_WHEEL do
		local a = (i - 1) / n * math.pi * 2
		local seg = part({
			Size = Vector3.new(0.8, 10, 2 * math.pi * 7 / n + 0.6),
			CFrame = CFrame.lookAt(wc, wc + Vector3.new(1, 0, 0)) * CFrame.Angles(0, 0, a) * CFrame.new(0, 6.5, 0) * CFrame.Angles(0, math.rad(90), 0),
			Color = Config.Rarities[r].color,
			Material = Enum.Material.Neon,
			Anchored = false,
			CanCollide = false,
			Transparency = 0.1,
		}, wheel)
		local w = Instance.new("WeldConstraint")
		w.Part0 = hub
		w.Part1 = seg
		w.Parent = seg
	end
	ring(CFrame.lookAt(wc, wc + Vector3.new(1, 0, 0)), 11.8, 30, gold, f, 1.2)
	-- pointer at the top
	part({ Size = Vector3.new(1.4, 3, 1.4), CFrame = CFrame.new(wc + Vector3.new(0.6, 13.6, 0)) * CFrame.Angles(math.rad(180), 0, 0), Color = C(255, 60, 90), Material = Enum.Material.Neon }, f)
	part({ Size = Vector3.new(2, 24, 2), Position = sx + Vector3.new(-7.5, 12, 0), Color = C(90, 60, 140), Material = Enum.Material.Marble }, f)
	local pl = Instance.new("PointLight")
	pl.Color = C(200, 120, 255)
	pl.Range = 32
	pl.Brightness = 2
	pl.Parent = hub
	local crystal = part({ Name = "SummonCrystal", Size = Vector3.new(3, 5, 3), CFrame = CFrame.new(sx + Vector3.new(14, 5, 0)) * CFrame.Angles(0, math.rad(45), 0), Color = C(120, 220, 255), Material = Enum.Material.Neon }, f)
	part({ Size = Vector3.new(5, 2, 5), Position = sx + Vector3.new(14, 2.4, 0), Color = C(90, 60, 140), Material = Enum.Material.Marble }, f)
	prompt(crystal, "Summon", "Summon Heroes", "Hero Wheel", 16)
	label(part({ Size = Vector3.one, Position = sx + Vector3.new(4, 30, 0), Transparency = 1, CanCollide = false }, f), "✨ SUMMON WHEEL", C(255, 220, 255), 30, 0)
	-- Web-Verse event booth beside the temple
	local wx = sx + Vector3.new(14, 0, -30)
	part({ Size = Vector3.new(14, 1, 10), Position = wx + Vector3.new(0, 0.5, 0), Color = C(30, 20, 60), Material = Enum.Material.SmoothPlastic }, f)
	local web = part({ Size = Vector3.new(10, 10, 0.4), Position = wx + Vector3.new(0, 6, -3), Color = C(230, 57, 70), Material = Enum.Material.Neon, Transparency = 0.3 }, f)
	for i = 0, 7 do
		part({ Size = Vector3.new(0.2, 0.2, 10), CFrame = CFrame.new(wx + Vector3.new(0, 6, -2.7)) * CFrame.Angles(0, math.rad(90), i * math.pi / 8), Color = C(255, 255, 255), Material = Enum.Material.Neon, CanCollide = false }, f)
	end
	prompt(web, "Summon", "Web-Verse Banner", "LIMITED Event", 16)
	label(web, "🕸️ WEB-VERSE EVENT", C(255, 120, 170), 20, 8)

	-- BATTLE GATE (east): one pad per mode
	local px = Vector3.new(100, 0, 0)
	part({ Size = Vector3.new(40, 1, 96), Position = px + Vector3.new(0, 0.5, 0), Color = C(165, 170, 185), Material = Enum.Material.Concrete }, f)
	for i, mode in Config.MODE_ORDER do
		local m = Config.Modes[mode]
		local z = (i - 2) * 30
		local c = px + Vector3.new(0, 0, z)
		local pad = part({ Name = "Pad_" .. mode, Size = Vector3.new(18, 0.4, 18), Position = c + Vector3.new(0, 1.2, 0), Color = m.color, Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false }, f)
		for _, dz in { -11, 11 } do
			part({ Size = Vector3.new(3, 26, 3), Position = c + Vector3.new(0, 13, dz), Color = C(95, 100, 130), Material = Enum.Material.SmoothPlastic }, f)
			part({ Size = Vector3.new(3.4, 1, 3.4), Position = c + Vector3.new(0, 26.4, dz), Color = m.color, Material = Enum.Material.Neon }, f)
		end
		part({ Size = Vector3.new(4, 3, 26), Position = c + Vector3.new(0, 27, 0), Color = C(95, 100, 130), Material = Enum.Material.SmoothPlastic }, f)
		part({ Size = Vector3.new(4.2, 1, 24), Position = c + Vector3.new(0, 25.2, 0), Color = m.color, Material = Enum.Material.Neon, CanCollide = false }, f)
		banner(CFrame.new(c + Vector3.new(-2.3, 20, 0)) * CFrame.Angles(0, math.rad(-90), 0), 18, 4, m.color:Lerp(Color3.new(0, 0, 0), 0.45), m.name:upper(), f)
		local lbl = label(pad, ("⚔️ %s: step on the pad!"):format(m.name), m.color:Lerp(Color3.new(1, 1, 1), 0.4), 30, 12)
		label(pad, m.desc, C(235, 235, 245), 24, 8.5)
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(m.color)
		pe.LightEmission = 1
		pe.Speed = NumberRange.new(3, 6)
		pe.Lifetime = NumberRange.new(1.5, 2.5)
		pe.Rate = 25
		pe.Size = NumberSequence.new(0.4, 0)
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Parent = pad
		World.pads[mode] = { part = pad, label = lbl }
	end
	if World.pads.normal then World.playPad = World.pads.normal.part end

	-- HALL OF HEROES (north): the best heroes on pedestals
	local hx = Vector3.new(0, 0, -105)
	part({ Size = Vector3.new(100, 1.6, 46), Position = hx + Vector3.new(0, 0.8, 0), Color = C(60, 55, 80), Material = Enum.Material.Slate }, f)
	part({ Size = Vector3.new(100, 30, 3), Position = hx + Vector3.new(0, 16, -22), Color = C(70, 62, 95), Material = Enum.Material.Marble }, f)
	part({ Size = Vector3.new(104, 3, 50), Position = hx + Vector3.new(0, 32, -1), Color = C(90, 80, 120), Material = Enum.Material.Marble }, f)
	for x = -46, 46, 15.33 do
		column(hx + Vector3.new(x, 1.6, 20), 30, C(235, 230, 245), f)
	end
	banner(CFrame.new(hx + Vector3.new(0, 24, -20.2)), 40, 7, C(150, 30, 60), "🦸 HALL OF HEROES", f)
	local stars = {}
	for _, h in Config.Heroes do
		if h.rarity >= 5 then table.insert(stars, h) end
	end
	table.sort(stars, function(a, b)
		return a.rarity > b.rarity
	end)
	local count = math.min(#stars, 10)
	for i = 1, count do
		local h = stars[i]
		local x = (i - (count + 1) / 2) * 9
		local rc = Config.Rarities[h.rarity].color
		local ped = part({ Size = Vector3.new(2, 6, 6), CFrame = CFrame.new(hx + Vector3.new(x, 2.6, -6)) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(40, 40, 50), Material = Enum.Material.Marble }, f)
		part({ Size = Vector3.new(0.3, 6.4, 6.4), CFrame = ped.CFrame * CFrame.new(1.05, 0, 0), Shape = Enum.PartType.Cylinder, Color = rc, Material = Enum.Material.Neon, CanCollide = false }, f)
		hallSpots[h.id] = { top = hx + Vector3.new(x, 3.6, -6), folder = f, color = rc }
	end
	local podium = part({ Name = "TeamPodium", Size = Vector3.new(8, 3, 5), Position = hx + Vector3.new(0, 3.1, 14), Color = gold, Material = Enum.Material.Metal }, f)
	prompt(podium, "Bag", "Open Bag", "Your Heroes & Team", 14)
	label(podium, "🎒 YOUR HEROES", C(255, 230, 150), 16, 5)

	-- HERO PASS TOWER and DAILY CHEST (south-west)
	local tx = Vector3.new(-62, 0, 88)
	part({ Size = Vector3.new(16, 1, 16), Position = tx + Vector3.new(0, 0.5, 0), Color = C(200, 190, 175), Material = Enum.Material.Cobblestone }, f)
	part({ Size = Vector3.new(36, 10, 10), CFrame = CFrame.new(tx + Vector3.new(0, 18, 0)) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = C(130, 30, 50), Material = Enum.Material.Brick }, f)
	part({ Size = Vector3.new(4, 12, 12), CFrame = CFrame.new(tx + Vector3.new(0, 37, 0)) * CFrame.Angles(0, 0, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = gold, Material = Enum.Material.Metal }, f)
	local passCore = part({ Size = Vector3.new(4, 4, 4), Position = tx + Vector3.new(0, 41, 0), Shape = Enum.PartType.Ball, Color = C(255, 80, 216), Material = Enum.Material.Neon }, f)
	local pl2 = Instance.new("PointLight")
	pl2.Color = C(255, 80, 216)
	pl2.Range = 30
	pl2.Parent = passCore
	local passDoor = part({ Size = Vector3.new(5, 8, 1), Position = tx + Vector3.new(0, 4.5, 5.2), Color = C(60, 30, 20), Material = Enum.Material.Wood }, f)
	prompt(passDoor, "Pass", "Hero Pass", "50 Tiers of Rewards", 14)
	label(passCore, "🎫 HERO PASS", C(255, 160, 230), 22, 6)
	local chest = part({ Size = Vector3.new(4, 3, 3), Position = tx + Vector3.new(10, 2.5, 6), Color = C(150, 90, 40), Material = Enum.Material.Wood }, f)
	part({ Size = Vector3.new(4.2, 0.6, 3.2), Position = tx + Vector3.new(10, 3.4, 6), Color = gold, Material = Enum.Material.Metal }, f)
	prompt(chest, "Daily", "Daily Reward", "Login Chest", 12)
	label(chest, "🎁 DAILY", C(255, 230, 150), 10, 3.5)

	-- TRADING MARKET (south-east): stalls with awnings and the trade booth
	local mx = Vector3.new(62, 0, 88)
	part({ Size = Vector3.new(44, 0.6, 34), Position = mx + Vector3.new(0, 0.3, 0), Color = C(180, 150, 120), Material = Enum.Material.WoodPlanks }, f)
	local awnings = { C(230, 70, 70), C(70, 150, 230), C(250, 200, 60), C(90, 200, 120) }
	for i = 0, 3 do
		local sp = mx + Vector3.new(-15 + i * 10, 0, -10)
		part({ Size = Vector3.new(8, 3, 4), Position = sp + Vector3.new(0, 2, 0), Color = C(140, 95, 60), Material = Enum.Material.Wood }, f)
		for _, dx in { -3.6, 3.6 } do
			part({ Size = Vector3.new(0.5, 8, 0.5), Position = sp + Vector3.new(dx, 4, 1.8), Color = C(120, 80, 50), Material = Enum.Material.Wood }, f)
		end
		part({ Size = Vector3.new(8.6, 0.4, 5), CFrame = CFrame.new(sp + Vector3.new(0, 8.2, 0.8)) * CFrame.Angles(math.rad(-12), 0, 0), Color = awnings[i + 1], Material = Enum.Material.Fabric }, f)
	end
	local booth = part({ Name = "TradeBooth", Size = Vector3.new(10, 4, 4), Position = mx + Vector3.new(0, 2.3, 8), Color = C(255, 200, 60), Material = Enum.Material.Metal }, f)
	prompt(booth, "Trade", "Trade Heroes", "Trading Booth", 16)
	label(booth, "🤝 TRADING", C(255, 240, 160), 18, 6)

	-- CODES KIOSK near spawn
	local kiosk = part({ Name = "CodesKiosk", Size = Vector3.new(3, 6, 2), Position = Vector3.new(26, 3, 52), Color = C(40, 50, 90), Material = Enum.Material.SmoothPlastic }, f)
	part({ Size = Vector3.new(2.4, 2, 0.2), Position = Vector3.new(26, 4.6, 50.9), Color = C(90, 255, 200), Material = Enum.Material.Neon, CanCollide = false }, f)
	prompt(kiosk, "Codes", "Enter a Code", "Codes", 12)
	label(kiosk, "🔑 CODES", C(150, 255, 220), 10, 4.5)

	-- LEADERBOARDS
	World.boards.wins = board(CFrame.lookAt(Vector3.new(-50, 0, -56), Vector3.new(0, 0, 0)) * CFrame.Angles(0, math.pi, 0), "🏆 MOST WINS", C(255, 214, 90), f)
	World.boards.endless = board(CFrame.lookAt(Vector3.new(50, 0, -56), Vector3.new(0, 0, 0)) * CFrame.Angles(0, math.pi, 0), "♾️ ENDLESS BEST", C(120, 200, 255), f)
	World.boards.devs = board(CFrame.lookAt(Vector3.new(0, 0, 118), Vector3.new(0, 0, 0)) * CFrame.Angles(0, math.pi, 0), "🛠️ DEV TEAM", C(255, 120, 220), f)

	-- park: trees, flower beds, benches, lamps
	for i = 1, 26 do
		local a = i / 26 * math.pi * 2
		local r = 78 + math.random(0, 10)
		local p = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local clear = math.abs(p.X) < 14 or math.abs(p.Z) < 14
		if not clear then tree(p, f) end
	end
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + math.pi / 8
		local p = Vector3.new(math.cos(a) * 50, 0, math.sin(a) * 50)
		flowers(p, f)
		bench(CFrame.lookAt(Vector3.new(math.cos(a) * 44, 0, math.sin(a) * 44), Vector3.zero) * CFrame.Angles(0, math.pi, 0), f)
	end
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2 + 0.2
		lamp(Vector3.new(math.cos(a) * 66, 0, math.sin(a) * 66), f)
	end
	skyline(Vector3.zero, 185, 240, 40, f)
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
	for _ = 1, 40 do
		local x = math.random(-104, 104)
		local z = math.random(-94, 94)
		if math.abs(x) > 94 or math.abs(z) > 86 then
			if math.random() < 0.5 then
				part({ Size = Vector3.new(math.random(2, 4), math.random(2, 3), math.random(2, 4)), CFrame = CFrame.new(A + Vector3.new(x, 1, z)) * CFrame.Angles(0, math.random() * 6, math.random() * 0.4), Color = C(120, 120, 128), Material = Enum.Material.Slate }, f)
			else
				part({ Size = Vector3.one * math.random(3, 5), Position = A + Vector3.new(x, 1.2, z), Shape = Enum.PartType.Ball, Color = C(70, 140 + math.random(0, 40), 70), Material = Enum.Material.Grass }, f)
			end
		end
	end
	for i = 2, #World.path do
		local a, b = World.path[i - 1], World.path[i]
		local mid = (a + b) / 2
		local side = (b - a).Unit:Cross(Vector3.yAxis)
		lamp(mid + side * 8.5 - Vector3.new(0, 0.1, 0), f)
	end
	-- grass patches, flower beds and rocks on the field (kept off the road)
	local function roadDist(q: Vector3): number
		local best = math.huge
		for i = 2, #World.path do
			local a, b = World.path[i - 1], World.path[i]
			local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			local aq = Vector3.new(q.X - a.X, 0, q.Z - a.Z)
			local t = math.clamp(aq:Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
			best = math.min(best, (aq - ab * t).Magnitude)
		end
		return best
	end
	local greens = { C(98, 158, 80), C(120, 176, 92), C(104, 150, 74), C(130, 180, 100) }
	for _ = 1, 70 do
		local q = A + Vector3.new(math.random(-100, 100), 0, math.random(-90, 90))
		local size = math.random(8, 18)
		if roadDist(q) > size / 2 + 6 then
			part({ Size = Vector3.new(0.12, size, size * (0.7 + math.random() * 0.6)), CFrame = CFrame.new(q + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, math.random() * 6, math.rad(90)), Shape = Enum.PartType.Cylinder, Color = greens[math.random(1, #greens)], Material = Enum.Material.Grass, CanCollide = false, CanQuery = false }, f)
		end
	end
	local petals = { C(255, 90, 120), C(255, 210, 60), C(180, 110, 255), C(255, 255, 255), C(255, 140, 60), C(90, 170, 255) }
	for _ = 1, 45 do
		local q = A + Vector3.new(math.random(-98, 98), 0, math.random(-88, 88))
		if roadDist(q) > 9 then
			local col = petals[math.random(1, #petals)]
			for _ = 1, math.random(3, 6) do
				local o = q + Vector3.new(math.random(-15, 15) / 10, 0, math.random(-15, 15) / 10)
				part({ Size = Vector3.new(0.2, 0.9, 0.2), Position = o + Vector3.new(0, 0.45, 0), Color = C(60, 130, 50), Material = Enum.Material.Grass, CanCollide = false, CanQuery = false }, f)
				part({ Size = Vector3.one * 0.6, Position = o + Vector3.new(0, 1, 0), Shape = Enum.PartType.Ball, Color = col, Material = Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false }, f)
			end
		end
	end
	for _ = 1, 14 do
		local q = A + Vector3.new(math.random(-98, 98), 0, math.random(-88, 88))
		if roadDist(q) > 10 then
			part({ Size = Vector3.new(math.random(2, 4), math.random(1, 2), math.random(2, 4)), CFrame = CFrame.new(q + Vector3.new(0, 0.5, 0)) * CFrame.Angles(math.random() * 0.3, math.random() * 6, math.random() * 0.3), Color = C(130, 130, 138), Material = Enum.Material.Slate, CanCollide = false, CanQuery = false }, f)
		end
	end
	-- wooden fence around the field
	for _, side in { { Vector3.new(0, 0, -98), Vector3.new(1, 0, 0), 216 }, { Vector3.new(0, 0, 98), Vector3.new(1, 0, 0), 216 }, { Vector3.new(-108, 0, 0), Vector3.new(0, 0, 1), 196 }, { Vector3.new(108, 0, 0), Vector3.new(0, 0, 1), 196 } } do
		local c, dir, len = side[1], side[2], side[3]
		for _, h in { 1.2, 2.6 } do
			part({ Size = Vector3.new(0.5, 0.5, len), CFrame = CFrame.lookAt(A + c + Vector3.new(0, h, 0), A + c + Vector3.new(0, h, 0) + dir), Color = C(170, 120, 70), Material = Enum.Material.Wood, CanCollide = false }, f)
		end
		for k = -len / 2, len / 2, 8 do
			part({ Size = Vector3.new(0.7, 3.4, 0.7), Position = A + c + dir * k + Vector3.new(0, 1.7, 0), Color = C(140, 95, 55), Material = Enum.Material.Wood, CanCollide = false }, f)
		end
	end
	for _ = 1, 30 do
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

-- put a hero's model on its Hall of Heroes pedestal (if it has one)
function World.showHero(h: any, template: Model)
	local spot = hallSpots[h.id]
	if not spot then return end
	local m = template:Clone()
	local lift = m:GetAttribute("Lift") or 3
	m:PivotTo(CFrame.new(spot.top + Vector3.new(0, lift, 0)) * CFrame.Angles(0, math.pi, 0))
	m.Parent = spot.folder
	local root = m.PrimaryPart
	if root then
		local t = label(root, h.name, spot.color, 7, lift + 2.5)
		t.Parent.MaxDistance = 70
	end
	Rig.play(m, "IdleAnim")
end

function World.build()
	math.randomseed(7)
	lighting()
	local root = Instance.new("Folder")
	root.Name = "Map"
	root.Parent = workspace
	buildLobby(root)
	buildArena(root)
	math.randomseed(os.time())
end

return World
