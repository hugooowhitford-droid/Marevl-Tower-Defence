-- Brick Heroes TD: everything the player sees and taps.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local R = ReplicatedStorage:WaitForChild("Remotes")
local HeroModels = ReplicatedStorage:WaitForChild("HeroModels")
local me = Players.LocalPlayer
local camera = workspace.CurrentCamera

local profile = nil
local hudState = { active = false }

local FONT = Enum.Font.FredokaOne
local C = Color3.fromRGB
local NAVY = C(22, 28, 58)
local GOLD = C(255, 205, 60)

------------------------------------------------------------------ ui helpers
local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then o.Parent = parent end
	return o
end
local function round(o: Instance, r: number?)
	new("UICorner", { CornerRadius = UDim.new(0, r or 12) }, o)
end
local function stroke(o: Instance, color: Color3, t: number?)
	new("UIStroke", { Color = color, Thickness = t or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function text(parent: Instance, props: { [string]: any }): TextLabel
	local t = new("TextLabel", {
		BackgroundTransparency = 1, Font = FONT, TextColor3 = Color3.new(1, 1, 1), TextScaled = true,
		Size = UDim2.fromScale(1, 1),
	}, parent)
	for k, v in props do
		(t :: any)[k] = v
	end
	new("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Transparency = 0.3 }, t)
	return t
end
local function button(parent: Instance, label: string, color: Color3, props: { [string]: any }?): TextButton
	local b = new("TextButton", {
		BackgroundColor3 = color, Font = FONT, Text = label, TextColor3 = Color3.new(1, 1, 1), TextScaled = true,
		AutoButtonColor = true, Size = UDim2.fromOffset(160, 44),
	}, parent)
	round(b, 12)
	stroke(b, color:Lerp(Color3.new(0, 0, 0), 0.45), 3)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
	new("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, b)
	for k, v in (props or {}) do
		(b :: any)[k] = v
	end
	return b
end

local gui = new("ScreenGui", { Name = "BrickHeroesUI", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, me:WaitForChild("PlayerGui"))

-- a small 3D picture of a hero
local function heroView(parent: Instance, id: string, dark: boolean?): ViewportFrame
	local vf = new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = C(200, 200, 210), LightColor = C(255, 245, 235), LightDirection = Vector3.new(-1, -1, 1) }, parent)
	local tpl = HeroModels:FindFirstChild(id)
	if not tpl then return vf end
	local m = tpl:Clone()
	m:PivotTo(CFrame.new())
	if dark then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Color = C(15, 15, 25)
				p.Material = Enum.Material.SmoothPlastic
			elseif p:IsA("Decal") or p:IsA("Light") or p:IsA("Fire") or p:IsA("Sparkles") then
				p:Destroy()
			end
		end
	end
	m.Parent = vf
	local hero = Config.HeroById[id]
	local s = hero and hero.look.scale or 1
	local cam = new("Camera", { FieldOfView = 40 }, vf)
	cam.CFrame = CFrame.lookAt(Vector3.new(2.4, 0.8, -9) * s, Vector3.new(0, -0.3, 0) * s)
	vf.CurrentCamera = cam
	return vf
end

local function heroCard(parent: Instance, id: string, opts: { [string]: any }?): TextButton
	local o = opts or {}
	local hero = Config.HeroById[id]
	local rar = Config.Rarities[hero.rarity]
	local card = new("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = rar.color:Lerp(NAVY, 0.72), Size = o.size or UDim2.fromOffset(104, 132) }, parent)
	round(card, 12)
	stroke(card, o.selected and C(120, 255, 140) or rar.color, o.selected and 4 or 3)
	local box = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0.72, 0) }, card)
	heroView(box, id, o.locked)
	text(card, { Text = o.locked and "???" or hero.name, Size = UDim2.new(1, -6, 0.15, 0), Position = UDim2.new(0, 3, 0.7, 0) })
	text(card, { Text = rar.name .. (o.stars and o.stars > 1 and ("  " .. string.rep("★", math.min(o.stars, 5) - 1)) or ""), TextColor3 = rar.color, Size = UDim2.new(1, -6, 0.12, 0), Position = UDim2.new(0, 3, 0.86, 0) })
	if o.badge then
		local b = new("Frame", { BackgroundColor3 = C(30, 160, 70), Size = UDim2.fromOffset(28, 22), Position = UDim2.new(1, -30, 0, 4) }, card)
		round(b, 8)
		text(b, { Text = o.badge })
	end
	return card
end

------------------------------------------------------------------ toasts
local toast = new("Frame", { BackgroundColor3 = NAVY, BackgroundTransparency = 0.15, Size = UDim2.fromOffset(460, 44), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), Visible = false }, gui)
round(toast, 14)
stroke(toast, GOLD, 2)
local toastText = text(toast, { Size = UDim2.new(1, -16, 1, -10), Position = UDim2.fromOffset(8, 5) })
local toastId = 0
local function notify(msg: string)
	toastId += 1
	local my = toastId
	toastText.Text = msg
	toast.Visible = true
	task.delay(2.8, function()
		if toastId == my then toast.Visible = false end
	end)
end
R.Notify.OnClientEvent:Connect(notify)

------------------------------------------------------------------ top bar
local top = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(470, 48), Position = UDim2.fromOffset(12, 8) }, gui)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center }, top)
local gemPill = new("Frame", { BackgroundColor3 = NAVY, Size = UDim2.fromOffset(140, 42) }, top)
round(gemPill, 21)
stroke(gemPill, C(90, 200, 255), 3)
local gemText = text(gemPill, { Text = "💎 …", Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4) })
local heroesBtn = button(top, "🦸 Heroes", C(70, 120, 230), { Size = UDim2.fromOffset(140, 42) })
local summonBtn = button(top, "✨ Summon", C(160, 80, 230), { Size = UDim2.fromOffset(140, 42) })

------------------------------------------------------------------ panels
local function panel(title: string): (Frame, Frame)
	local f = new("Frame", { BackgroundColor3 = NAVY, BackgroundTransparency = 0.05, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromScale(0.86, 0.8), Visible = false, ZIndex = 5 }, gui)
	new("UISizeConstraint", { MaxSize = Vector2.new(820, 560) }, f)
	round(f, 18)
	stroke(f, GOLD, 4)
	text(f, { Text = title, TextColor3 = GOLD, Size = UDim2.new(1, -120, 0, 40), Position = UDim2.fromOffset(16, 10), TextXAlignment = Enum.TextXAlignment.Left })
	local close = button(f, "✖", C(220, 60, 70), { Size = UDim2.fromOffset(44, 40), Position = UDim2.new(1, -56, 0, 10) })
	close.MouseButton1Click:Connect(function()
		f.Visible = false
	end)
	local body = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 60), Size = UDim2.new(1, -28, 1, -72) }, f)
	return f, body
end

local panels = {}
local function openOnly(p: Frame)
	for _, x in panels do
		if x ~= p then x.Visible = false end
	end
	p.Visible = true
end

-------------------------------- HEROES / TEAM
local teamPanel, teamBody = panel("🦸 YOUR HEROES")
table.insert(panels, teamPanel)
local teamRow = new("Frame", { BackgroundColor3 = C(10, 14, 32), Size = UDim2.new(1, 0, 0, 150) }, teamBody)
round(teamRow, 12)
text(teamRow, { Text = "TEAM (tap a hero below to add or remove)", Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 4), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(180, 200, 255) })
local teamSlots = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 1, -28), Position = UDim2.fromOffset(8, 24) }, teamRow)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, teamSlots)
local grid = new("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -160), Position = UDim2.fromOffset(0, 160), ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, teamBody)
new("UIGridLayout", { CellSize = UDim2.fromOffset(104, 132), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)

local function drawTeam()
	if not profile then return end
	for _, c in teamSlots:GetChildren() do
		if not c:IsA("UIListLayout") then c:Destroy() end
	end
	for _, c in grid:GetChildren() do
		if not c:IsA("UIGridLayout") then c:Destroy() end
	end
	for i = 1, Config.TEAM_SIZE do
		local id = profile.team[i]
		if id then
			heroCard(teamSlots, id, { size = UDim2.fromOffset(92, 118), stars = profile.owned[id], selected = true })
		else
			local e = new("Frame", { BackgroundColor3 = C(40, 46, 80), Size = UDim2.fromOffset(92, 118) }, teamSlots)
			round(e, 12)
			text(e, { Text = "+", TextColor3 = C(120, 130, 170) })
		end
	end
	local list = table.clone(Config.Heroes)
	table.sort(list, function(a, b)
		local oa, ob = profile.owned[a.id] and 1 or 0, profile.owned[b.id] and 1 or 0
		if oa ~= ob then return oa > ob end
		return a.rarity > b.rarity
	end)
	for i, h in list do
		local owned = profile.owned[h.id]
		local inTeam = table.find(profile.team, h.id) ~= nil
		local card = heroCard(grid, h.id, { locked = not owned, stars = owned, selected = inTeam, badge = inTeam and "✓" or nil })
		card.LayoutOrder = i
		card.MouseButton1Click:Connect(function()
			if not owned then
				notify("🔒 Summon to unlock " .. Config.Rarities[h.rarity].name .. " heroes!")
				return
			end
			if hudState.active then
				notify("You can change your team in the lobby")
				return
			end
			local team = table.clone(profile.team)
			local at = table.find(team, h.id)
			if at then
				if #team == 1 then return notify("You need at least one hero") end
				table.remove(team, at)
			else
				if #team >= Config.TEAM_SIZE then return notify("Team is full: remove a hero first") end
				table.insert(team, h.id)
			end
			R.SetTeam:InvokeServer(team)
		end)
	end
end

-------------------------------- SUMMON
local sumPanel, sumBody = panel("✨ SUMMON HEROES")
table.insert(panels, sumPanel)
local odds = new("Frame", { BackgroundColor3 = C(10, 14, 32), Size = UDim2.new(0.3, -8, 1, 0) }, sumBody)
round(odds, 12)
new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center }, odds)
new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, odds)
text(odds, { Text = "ODDS", Size = UDim2.new(1, 0, 0, 26), TextColor3 = GOLD })
do
	local total = 0
	for _, r in Config.Rarities do
		total += r.weight
	end
	for _, r in Config.Rarities do
		text(odds, { Text = ("%s  %s%%"):format(r.name, tostring(math.floor(r.weight / total * 1000 + 0.5) / 10)), TextColor3 = r.color, Size = UDim2.new(1, 0, 0, 24) })
	end
	text(odds, { Text = ("Guaranteed Mythic+ within %d summons"):format(Config.PITY), Size = UDim2.new(1, 0, 0, 34), TextColor3 = C(200, 210, 240), TextWrapped = true })
end
local pityText = text(odds, { Text = "", Size = UDim2.new(1, 0, 0, 22), TextColor3 = C(255, 150, 190) })
local revealArea = new("Frame", { BackgroundColor3 = C(10, 14, 32), Size = UDim2.new(0.7, 0, 1, -70), Position = UDim2.new(0.3, 0, 0, 0), ClipsDescendants = true }, sumBody)
round(revealArea, 12)
local revealGrid = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 1, -16), Position = UDim2.fromOffset(8, 8) }, revealArea)
new("UIGridLayout", { CellSize = UDim2.fromOffset(96, 124), CellPadding = UDim2.fromOffset(8, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center }, revealGrid)
local hint = text(revealArea, { Text = "Summon to get new heroes!\nRepeat heroes earn stars (+10% damage each).", TextColor3 = C(160, 170, 210), Size = UDim2.new(1, -40, 0, 60), Position = UDim2.new(0, 20, 0.5, -30) })
local flash = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, revealArea)
local btnRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.7, 0, 0, 60), Position = UDim2.new(0.3, 0, 1, -60) }, sumBody)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12) }, btnRow)
local s1 = button(btnRow, ("Summon x1  💎%d"):format(Config.SUMMON_COST), C(60, 150, 240), { Size = UDim2.fromOffset(200, 50) })
local s10 = button(btnRow, ("Summon x10  💎%d"):format(Config.SUMMON_COST * 10), C(230, 150, 30), { Size = UDim2.fromOffset(220, 50) })
local busy = false
local function doSummon(n: number)
	if busy then return end
	busy = true
	local res = R.Summon:InvokeServer(n)
	if not res.ok then
		notify(res.msg or "Can't summon")
		busy = false
		return
	end
	hint.Visible = false
	for _, c in revealGrid:GetChildren() do
		if not c:IsA("UIGridLayout") then c:Destroy() end
	end
	local best = 1
	for _, r in res.results do
		best = math.max(best, Config.HeroById[r.id].rarity)
	end
	flash.BackgroundColor3 = Config.Rarities[best].color
	flash.BackgroundTransparency = 0
	TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	for i, r in res.results do
		task.delay((i - 1) * 0.12, function()
			local card = heroCard(revealGrid, r.id, { size = UDim2.fromOffset(96, 124), stars = r.stars, badge = r.dupe and "★" or "NEW" })
			local sc = new("UIScale", { Scale = 0.2 }, card)
			TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end)
	end
	if best >= 5 then notify("🌟 " .. Config.Rarities[best].name .. " HERO! 🌟") end
	task.delay(0.4, function()
		busy = false
	end)
end
s1.MouseButton1Click:Connect(function() doSummon(1) end)
s10.MouseButton1Click:Connect(function() doSummon(10) end)

heroesBtn.MouseButton1Click:Connect(function()
	drawTeam()
	openOnly(teamPanel)
end)
summonBtn.MouseButton1Click:Connect(function()
	openOnly(sumPanel)
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "Summon" then
		openOnly(sumPanel)
	elseif prompt.Name == "Team" then
		drawTeam()
		openOnly(teamPanel)
	end
end)

------------------------------------------------------------------ profile
local function onProfile(p)
	profile = p
	gemText.Text = "💎 " .. tostring(p.gems)
	pityText.Text = ("Mythic pity: %d/%d"):format(p.pity or 0, Config.PITY)
	if teamPanel.Visible then drawTeam() end
end
R.Profile.OnClientEvent:Connect(onProfile)
task.spawn(function()
	local p = R.GetProfile:InvokeServer()
	if p then onProfile(p) end
end)

------------------------------------------------------------------ battle HUD
local hudF = new("Frame", { BackgroundColor3 = NAVY, BackgroundTransparency = 0.1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(420, 64), Visible = false }, gui)
round(hudF, 14)
stroke(hudF, GOLD, 3)
local waveText = text(hudF, { Size = UDim2.new(0.5, -10, 0, 28), Position = UDim2.fromOffset(10, 4), TextXAlignment = Enum.TextXAlignment.Left })
local cashText = text(hudF, { Size = UDim2.new(0.5, -10, 0, 28), Position = UDim2.new(0.5, 0, 0, 4), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C(120, 255, 140) })
local hpBack = new("Frame", { BackgroundColor3 = C(60, 20, 30), Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 38) }, hudF)
round(hpBack, 8)
local hpFill = new("Frame", { BackgroundColor3 = C(80, 220, 110), Size = UDim2.fromScale(1, 1) }, hpBack)
round(hpFill, 8)
local hpText = text(hpBack, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })

local bar = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(560, 128), Visible = false }, gui)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8) }, bar)
local cancelBtn = button(gui, "✖ Cancel", C(220, 60, 70), { Visible = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -146), Size = UDim2.fromOffset(150, 40) })

local placing: string? = nil
local ghost: Model? = nil
local ring: Part? = nil
local selectedUid: number? = nil

local function clearGhost()
	if ghost then ghost:Destroy() end
	if ring then ring:Destroy() end
	ghost, ring = nil, nil
end

local function makeRing(radius: number, color: Color3): Part
	local r = Instance.new("Part")
	r.Shape = Enum.PartType.Cylinder
	r.Size = Vector3.new(0.2, radius * 2, radius * 2)
	r.Anchored = true
	r.CanCollide = false
	r.CanQuery = false
	r.CanTouch = false
	r.Material = Enum.Material.Neon
	r.Color = color
	r.Transparency = 0.75
	r.CastShadow = false
	r.Parent = workspace
	return r
end

local function stopPlacing()
	placing = nil
	clearGhost()
	cancelBtn.Visible = false
end
cancelBtn.MouseButton1Click:Connect(stopPlacing)

local function startPlacing(id: string)
	stopPlacing()
	placing = id
	cancelBtn.Visible = true
	local g = HeroModels[id]:Clone()
	for _, p in g:GetDescendants() do
		if p:IsA("BasePart") then
			p.Transparency = math.max(p.Transparency, 0.45)
			p.CanQuery = false
			p.CanCollide = false
		elseif p:IsA("Light") or p:IsA("Fire") or p:IsA("Sparkles") then
			p:Destroy()
		end
	end
	g.Parent = workspace
	ghost = g
	ring = makeRing(Config.HeroById[id].range, C(80, 255, 120))
	notify("Tap the grass to place " .. Config.HeroById[id].name)
end

local function drawBar()
	for _, c in bar:GetChildren() do
		if not c:IsA("UIListLayout") then c:Destroy() end
	end
	if not profile then return end
	for _, id in profile.team do
		local hero = Config.HeroById[id]
		local cost = Config.Rarities[hero.rarity].cost
		local card = heroCard(bar, id, { size = UDim2.fromOffset(100, 124), stars = profile.owned[id] })
		local price = new("Frame", { BackgroundColor3 = C(20, 120, 50), Size = UDim2.new(1, -10, 0, 22), Position = UDim2.new(0, 5, 0, -14) }, card)
		round(price, 8)
		text(price, { Text = "$" .. cost })
		card.MouseButton1Click:Connect(function()
			if placing == id then stopPlacing() else startPlacing(id) end
		end)
	end
end

-- path points for the client-side "can I place here" preview
local pathPts = {}
task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("PathPoints")
	for i = 1, 50 do
		local v = folder:FindFirstChild(tostring(i))
		if not v then break end
		pathPts[i] = v.Value
	end
end)
local function nearRoad(p: Vector3): boolean
	for i = 2, #pathPts do
		local a, b = pathPts[i - 1], pathPts[i]
		local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local ap = Vector3.new(p.X - a.X, 0, p.Z - a.Z)
		local t = math.clamp(ap:Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
		if (ap - ab * t).Magnitude < 7 then return true end
	end
	return false
end

local function groundHit(ray: Ray): RaycastResult?
	local arena = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Arena")
	local ground = arena and arena:FindFirstChild("ArenaGround")
	if not ground then return nil end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { ground }
	return workspace:Raycast(ray.Origin, ray.Direction * 600, params)
end

RunService.RenderStepped:Connect(function()
	if not (placing and ghost and ring) then return end
	local m = UserInputService:GetMouseLocation()
	local hit = groundHit(camera:ViewportPointToRay(m.X, m.Y))
	if not hit then return end
	local pos = hit.Position
	local hum = ghost:FindFirstChildOfClass("Humanoid")
	local y = pos.Y + (hum and hum.HipHeight or 2) + (ghost.PrimaryPart :: BasePart).Size.Y / 2
	ghost:PivotTo(CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, math.pi, 0))
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = nearRoad(pos) and C(255, 70, 70) or C(80, 255, 120)
end)

------------------------------------------------------------------ hero info panel
local info = new("Frame", { BackgroundColor3 = NAVY, BackgroundTransparency = 0.05, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(240, 250), Visible = false }, gui)
round(info, 14)
stroke(info, GOLD, 3)
local infoName = text(info, { Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 8) })
local infoStats = text(info, { Size = UDim2.new(1, -20, 0, 84), Position = UDim2.fromOffset(10, 42), TextScaled = false, TextSize = 18, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
local upBtn = button(info, "Upgrade", C(60, 170, 80), { Size = UDim2.new(1, -20, 0, 42), Position = UDim2.fromOffset(10, 132) })
local sellBtn = button(info, "Sell", C(220, 120, 40), { Size = UDim2.new(0.5, -15, 0, 38), Position = UDim2.fromOffset(10, 184) })
local closeInfo = button(info, "Close", C(90, 90, 110), { Size = UDim2.new(0.5, -15, 0, 38), Position = UDim2.new(0.5, 5, 0, 184) })
local infoRing: Part? = nil

local function hideInfo()
	info.Visible = false
	selectedUid = nil
	if infoRing then infoRing:Destroy() end
	infoRing = nil
end
closeInfo.MouseButton1Click:Connect(hideInfo)

local function showInfo(uid: number, model: Model)
	local d = R.Info:InvokeServer(uid)
	if not d then return hideInfo() end
	selectedUid = uid
	local hero = Config.HeroById[d.id]
	infoName.Text = hero.name
	infoName.TextColor3 = Config.Rarities[hero.rarity].color
	local cls = Config.Classes[hero.class]
	infoStats.Text = ("%s %s\nLevel %d/%d\nDamage %s · Range %d\nAttacks every %.2fs"):format(cls.icon, cls.label, d.level, d.max, tostring(d.dmg), math.floor(d.range), d.rate)
	upBtn.Text = d.upCost and ("⬆ Upgrade  $%d"):format(d.upCost) or "MAX LEVEL"
	upBtn.Active = d.upCost ~= nil
	sellBtn.Text = ("Sell +$%d"):format(d.sell)
	info.Visible = true
	if infoRing then infoRing:Destroy() end
	local pos = model:GetPivot().Position
	infoRing = makeRing(d.range, Config.Rarities[hero.rarity].color)
	local ground = groundHit(Ray.new(pos, Vector3.new(0, -50, 0)))
	local gy = ground and ground.Position.Y or pos.Y - 3
	infoRing.CFrame = CFrame.new(pos.X, gy + 0.15, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
end

local selectedModel: Model? = nil
upBtn.MouseButton1Click:Connect(function()
	if not selectedUid then return end
	local ok, msg = R.Upgrade:InvokeServer(selectedUid)
	if not ok then notify(msg or "Can't upgrade") end
	if selectedModel then showInfo(selectedUid, selectedModel) end
end)
sellBtn.MouseButton1Click:Connect(function()
	if not selectedUid then return end
	R.Sell:InvokeServer(selectedUid)
	hideInfo()
end)

------------------------------------------------------------------ taps / clicks in the world
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
	local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
	if placing then
		local hit = groundHit(ray)
		if not hit then return notify("Tap the grass in the battlefield") end
		local ok, msg = R.Place:InvokeServer(placing, hit.Position)
		if not ok then
			notify("❌ " .. tostring(msg))
		else
			stopPlacing()
		end
		return
	end
	if not hudState.active then return end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { me.Character :: Instance }
	local res = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	local m = res and res.Instance:FindFirstAncestorOfClass("Model")
	while m and m:GetAttribute("Uid") == nil do
		m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
	end
	if m and m:GetAttribute("Owner") == me.UserId then
		selectedModel = m
		showInfo(m:GetAttribute("Uid"), m)
	elseif m then
		notify("That's another player's hero")
	end
end)

------------------------------------------------------------------ hud updates
R.Hud.OnClientEvent:Connect(function(h)
	local was = hudState.active
	hudState = h
	hudF.Visible = h.active
	bar.Visible = h.active
	heroesBtn.Visible = not h.active
	summonBtn.Visible = not h.active
	if not h.active then
		stopPlacing()
		hideInfo()
		return
	end
	if not was then
		for _, p in panels do
			p.Visible = false
		end
		drawBar()
	end
	waveText.Text = h.breakTime > 0 and (h.wave == 0 and ("Get ready… %d"):format(h.breakTime) or ("Wave %d/%d · next in %d"):format(h.wave, h.waves, h.breakTime)) or ("🌊 Wave %d/%d"):format(h.wave, h.waves)
	cashText.Text = ("$%d  ·  🦸 %d/%d"):format(h.cash, h.placed, h.max)
	hpFill.Size = UDim2.fromScale(math.clamp(h.baseHp / h.maxHp, 0, 1), 1)
	hpFill.BackgroundColor3 = h.baseHp / h.maxHp > 0.5 and C(80, 220, 110) or h.baseHp / h.maxHp > 0.25 and C(255, 190, 60) or C(255, 70, 70)
	hpText.Text = ("🏙️ City %d/%d"):format(h.baseHp, h.maxHp)
end)

------------------------------------------------------------------ results
local res = new("Frame", { BackgroundColor3 = NAVY, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(420, 220), Visible = false, ZIndex = 10 }, gui)
round(res, 18)
stroke(res, GOLD, 4)
local resTitle = text(res, { Size = UDim2.new(1, -20, 0, 70), Position = UDim2.fromOffset(10, 14), ZIndex = 11 })
local resBody = text(res, { Size = UDim2.new(1, -20, 0, 80), Position = UDim2.fromOffset(10, 100), ZIndex = 11, TextColor3 = C(200, 220, 255) })
R.Result.OnClientEvent:Connect(function(r)
	resTitle.Text = r.win and "🏆 VICTORY!" or "💀 DEFEAT"
	resTitle.TextColor3 = r.win and GOLD or C(255, 90, 90)
	resBody.Text = ("Waves cleared: %d\n+💎 %d gems"):format(r.wave, r.gems)
	res.Visible = true
	local sc = new("UIScale", { Scale = 0.3 }, res)
	TweenService:Create(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(6, function()
		res.Visible = false
		sc:Destroy()
	end)
end)

------------------------------------------------------------------ attack effects
local fxFolder = Instance.new("Folder")
fxFolder.Name = "ClientFx"
fxFolder.Parent = workspace

local function fxPart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = fxFolder
	return p
end

local function fade(p: BasePart, t: number, grow: Vector3?)
	local goal: { [string]: any } = { Transparency = 1 }
	if grow then goal.Size = grow end
	TweenService:Create(p, TweenInfo.new(t), goal):Play()
	task.delay(t + 0.05, function()
		p:Destroy()
	end)
end

local function beam(a: Vector3, b: Vector3, color: Color3, w: number, t: number)
	local len = (b - a).Magnitude
	local p = fxPart({ Size = Vector3.new(w, w, len), CFrame = CFrame.lookAt((a + b) / 2, b), Color = color })
	fade(p, t)
end

local function burst(at: Vector3, color: Color3, r: number, t: number)
	local p = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, Position = at, Color = color, Transparency = 0.2 })
	fade(p, t, Vector3.one * r * 2)
end

R.Fx.OnClientEvent:Connect(function(kind, a, b, color, radius)
	if kind == "shot" then
		beam(a, b, color, 0.25, 0.12)
		if radius then burst(b, color, radius, 0.3) end
	elseif kind == "snipe" then
		beam(a, b, color, 0.4, 0.35)
		burst(b, color, 2.5, 0.25)
	elseif kind == "magic" then
		beam(a, b, color, 0.5, 0.2)
		burst(b, color, radius or 6, 0.45)
	elseif kind == "bolt" then
		-- jagged lightning
		local pts = { a }
		for i = 1, 4 do
			table.insert(pts, a:Lerp(b, i / 5) + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2.4)
		end
		table.insert(pts, b)
		for i = 2, #pts do
			beam(pts[i - 1], pts[i], color, 0.3, 0.18)
		end
	elseif kind == "slam" then
		local p = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2, 2), CFrame = CFrame.new(a.X, a.Y - 2.6, a.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 0.3 })
		fade(p, 0.3, Vector3.new(0.3, (radius or 8) * 2, (radius or 8) * 2))
	elseif kind == "pop" then
		burst(a, color, radius or 3, 0.3)
	elseif kind == "place" then
		local p = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1, 1), CFrame = CFrame.new(a.X, a.Y - 2.8, a.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 0.2 })
		fade(p, 0.5, Vector3.new(0.3, (radius or 5) * 2, (radius or 5) * 2))
	elseif kind == "hit" then
		burst(a + Vector3.new(0, 4, 0), color, radius or 8, 0.4)
	end
end)
