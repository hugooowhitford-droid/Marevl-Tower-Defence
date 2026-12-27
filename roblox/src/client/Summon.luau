-- The summon wheel: pick a banner, spin the wheel, then a big reveal of every hero you got.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UI = require(script.Parent.UI)
local Config = UI.Config
local new, C = UI.new, UI.C

local Summon = {}

local BANNERS = {
	{
		key = "std",
		name = "✨ Hero Wheel",
		color = C(150, 80, 235),
		segs = { 1, 2, 3, 1, 5, 2, 1, 4, 3, 1, 2, 6 },
	},
	{
		key = "web",
		name = "🕸️ Web-Verse",
		color = C(230, 57, 90),
		segs = { 2, 3, 2, 4, 3, 2, 5, 3, 2, 4, 3, 2 },
	},
	{
		key = "ticket",
		name = "🎟️ Mythic Ticket",
		color = C(255, 59, 107),
		segs = { 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5 },
	},
}

local frame, body = UI.panel("Summon", "✨ SUMMON", C(150, 80, 235), Vector2.new(1000, 620))
local current = 1
local busy = false

------------------------------------------------------------------ left: banners and odds
local left = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 250, 1, 0) }, body)
UI.list(left, 8)
local bannerBtns = {}
for i, b in BANNERS do
	local btn = UI.button(left, b.name, C(50, 58, 100), { Size = UDim2.new(1, 0, 0, 50), LayoutOrder = i })
	bannerBtns[i] = btn
end
local odds = new("Frame", { BackgroundColor3 = UI.DEEP, BackgroundTransparency = 0.2, Size = UDim2.new(1, 0, 1, -182), LayoutOrder = 10 }, left)
UI.round(odds, 14)
UI.stroke(odds, C(80, 90, 150), 2)
UI.pad(odds, 10)
local oddsList = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, odds)
UI.list(oddsList, 4)

------------------------------------------------------------------ right: wheel, featured, buttons
local right = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(262, 0), Size = UDim2.new(1, -262, 1, 0) }, body)
local stage = new("Frame", { BackgroundColor3 = UI.DEEP, BackgroundTransparency = 0.3, Size = UDim2.new(1, 0, 1, -74) }, right)
UI.round(stage, 16)
local stageGrad = UI.gradient(stage, C(70, 40, 130), C(10, 10, 30), 90)

local wheelHolder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 8), Size = UDim2.new(0.56, 0, 0.9, 0) }, stage)
new("UIAspectRatioConstraint", { AspectRatio = 1 }, wheelHolder)

local side = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.6, 0, 0, 10), Size = UDim2.new(0.4, -12, 1, -20) }, stage)
UI.list(side, 8)
local bannerTitle = UI.text(side, { Text = "", Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 1, MaxText = 32 })
local bannerDesc = UI.para(side, "", 15, nil, { LayoutOrder = 2 })
local featured = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 200), LayoutOrder = 3 }, side)
new("UIGridLayout", { CellSize = UDim2.fromOffset(76, 96), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, featured)
local pityText = UI.text(side, { Text = "", Size = UDim2.new(1, 0, 0, 24), TextColor3 = C(255, 150, 200), LayoutOrder = 4, MaxText = 20 })
local walletText = UI.text(side, { Text = "", Size = UDim2.new(1, 0, 0, 26), TextColor3 = C(200, 230, 255), LayoutOrder = 5, MaxText = 22 })

local btnRow = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -64), Size = UDim2.new(1, 0, 0, 60) }, right)
UI.list(btnRow, 14, true, Enum.HorizontalAlignment.Center)
local one = UI.button(btnRow, "", UI.BLUE, { Size = UDim2.fromOffset(230, 56), LayoutOrder = 1 })
local ten = UI.button(btnRow, "", C(240, 150, 30), { Size = UDim2.fromOffset(250, 56), LayoutOrder = 2 })

------------------------------------------------------------------ the wheel
local wheel: Frame? = nil
local wheelSegs: { number } = {}
local bulbs: { Frame } = {}

local function slice(parent: Instance, angle: number, width: number, color: Color3, inner: Color3, z: number)
	local f = new("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(width, 1),
		Rotation = angle,
		ZIndex = z,
	}, parent)
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, color), ColorSequenceKeypoint.new(0.5, inner), ColorSequenceKeypoint.new(1, inner) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.499, 0), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 1) }),
	}, f)
	return f
end

local function buildWheel(segs: { number })
	if wheel then wheel:Destroy() end
	bulbs = {}
	wheelSegs = segs
	local n = #segs
	local w = new("Frame", { Name = "Wheel", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, wheelHolder)
	-- back plate
	local plate = new("Frame", { BackgroundColor3 = C(30, 20, 50), Size = UDim2.fromScale(1.04, 1.04), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 1 }, w)
	UI.circle(plate)
	-- coloured wedges built from thin slices so the edges stay straight
	local per = 360 / n
	local steps = 10
	local sw = math.sin(math.rad(per / steps / 2)) * 1.18
	for i, r in segs do
		local col = Config.Rarities[r].color
		local shade = (i % 2 == 0) and 0.12 or 0
		local outer = col:Lerp(Color3.new(1, 1, 1), 0.15 - shade)
		local inner = col:Lerp(Color3.new(0, 0, 0), 0.45 + shade)
		for s = 0, steps - 1 do
			local a = (i - 1) * per - per / 2 + (s + 0.5) * per / steps
			slice(w, a, sw, outer, inner, 2)
		end
		-- label along the wedge
		local holder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.24, 1), Rotation = (i - 1) * per, ZIndex = 4 }, w)
		UI.text(holder, { Text = Config.Rarities[r].name:upper(), Size = UDim2.fromScale(1, 0.09), Position = UDim2.fromScale(0, 0.1), ZIndex = 4, MaxText = 20 })
	end
	-- spokes between wedges
	for i = 1, n do
		local sp = slice(w, (i - 1) * per - per / 2, 0.012, C(255, 240, 200), C(255, 220, 150), 3)
		sp.Size = UDim2.fromScale(0.012, 0.98)
	end
	-- golden rim with light bulbs
	local rim = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1.02, 1.02), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5 }, w)
	UI.circle(rim)
	new("UIStroke", { Color = UI.GOLD, Thickness = 9 }, rim)
	for i = 1, n * 2 do
		local a = math.rad((i - 1) * per / 2)
		local b = new("Frame", {
			BackgroundColor3 = C(255, 250, 220),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + math.sin(a) * 0.51, 0.5 - math.cos(a) * 0.51),
			Size = UDim2.fromScale(0.028, 0.028),
			ZIndex = 6,
		}, w)
		UI.circle(b)
		table.insert(bulbs, b)
	end
	-- hub
	local hub = new("Frame", { BackgroundColor3 = UI.GOLD, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.24, 0.24), ZIndex = 7 }, w)
	UI.circle(hub)
	UI.gradient(hub, C(255, 240, 170), C(200, 130, 20), 45)
	new("UIStroke", { Color = C(120, 70, 10), Thickness = 4 }, hub)
	UI.text(hub, { Text = "★", Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.13), ZIndex = 8, TextColor3 = C(255, 255, 255) })
	wheel = w
end

-- pointer at the top (not part of the spinning wheel)
local pointer = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -16), Size = UDim2.fromScale(0.09, 0.12), ZIndex = 10 }, wheelHolder)
local tip = new("Frame", { BackgroundColor3 = C(255, 60, 90), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.7, 0.7), Rotation = 45, ZIndex = 10 }, pointer)
UI.round(tip, 4)
new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3 }, tip)
local cap = new("Frame", { BackgroundColor3 = C(255, 60, 90), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(1, 0.35), ZIndex = 11 }, pointer)
UI.round(cap, 6)
new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3 }, cap)

-- bulbs chase around the rim
task.spawn(function()
	local k = 0
	while true do
		k += 1
		local fast = busy
		for i, b in bulbs do
			local on = (i + k) % 3 == 0
			b.BackgroundColor3 = on and C(255, 255, 210) or C(150, 110, 40)
		end
		task.wait(fast and 0.06 or 0.25)
	end
end)

local function spinTo(rank: number, skip: { value: boolean }): ()
	local w = wheel
	if not w then return end
	local choices = {}
	for i, r in wheelSegs do
		if r == rank then table.insert(choices, i) end
	end
	if #choices == 0 then
		-- closest lower rarity on this wheel
		local best = 1
		for i, r in wheelSegs do
			if r <= rank and r >= wheelSegs[best] then best = i end
		end
		choices = { best }
	end
	local i = choices[math.random(1, #choices)]
	local per = 360 / #wheelSegs
	local start = w.Rotation % 360
	local target = -((i - 1) * per) + (math.random() - 0.5) * per * 0.6
	local delta = (target - start) % 360
	local goal = start + 360 * 5 + delta
	w.Rotation = start
	local tw = TweenService:Create(w, TweenInfo.new(3.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Rotation = goal })
	tw:Play()
	-- tick the pointer as wedges pass
	local last = 0
	local conn = RunService.RenderStepped:Connect(function()
		local seg = math.floor((w.Rotation + per / 2) / per)
		if seg ~= last then
			last = seg
			tip.Rotation = 45 - 14
			TweenService:Create(tip, TweenInfo.new(0.08), { Rotation = 45 }):Play()
		end
	end)
	local t0 = os.clock()
	while tw.PlaybackState == Enum.PlaybackState.Playing do
		if skip.value then
			tw:Cancel()
			w.Rotation = goal
			break
		end
		task.wait()
		if os.clock() - t0 > 5 then break end
	end
	conn:Disconnect()
	-- flash the winning wedge colour
	UI.pop(wheelHolder, 0.92)
end

------------------------------------------------------------------ the reveal (full screen)
local overlay = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.15, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 20 }, UI.top)
local rays = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(1400, 1400), ZIndex = 20 }, overlay)
local rayParts = {}
for i = 1, 12 do
	local r = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 70, 1, 0), Rotation = i * 15, ZIndex = 20 }, rays)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) }) }, r)
	table.insert(rayParts, r)
end
local revealHolder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 21 }, overlay)
local revealBtns = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(600, 60), ZIndex = 30 }, overlay)
UI.list(revealBtns, 14, true, Enum.HorizontalAlignment.Center)
local again = UI.button(revealBtns, "Summon again", C(240, 150, 30), { Size = UDim2.fromOffset(230, 54), ZIndex = 30 })
local done = UI.button(revealBtns, "Continue", UI.GREEN, { Size = UDim2.fromOffset(200, 54), ZIndex = 30 })
local skipBtn = UI.button(UI.top, "⏩ Skip", C(70, 80, 120), { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -20), Size = UDim2.fromOffset(120, 46), Visible = false, ZIndex = 40 })

task.spawn(function()
	while true do
		local dt = RunService.RenderStepped:Wait()
		if overlay.Visible then rays.Rotation += dt * 12 end
	end
end)

local function clearReveal()
	for _, c in revealHolder:GetChildren() do
		c:Destroy()
	end
end

-- one hero shown big, spinning, with its rarity
local function bigReveal(r: any, skip: { value: boolean })
	clearReveal()
	local hero = Config.HeroById[r.id]
	local rar = UI.rarityOf(hero)
	for _, p in rayParts do
		p.BackgroundColor3 = rar.color
	end
	rays.Visible = true
	local holder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(420, 520), ZIndex = 22 }, revealHolder)
	local view = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -120), ZIndex = 22 }, holder)
	local vf = UI.heroView(view, r.id, { spin = 0.9, zoom = 1.05 })
	vf.ZIndex = 22
	local banner = new("Frame", { BackgroundColor3 = rar.color, Size = UDim2.new(1, 0, 0, 46), Position = UDim2.new(0, 0, 1, -116), ZIndex = 23 }, holder)
	UI.round(banner, 12)
	UI.gradient(banner, Color3.new(1, 1, 1), C(140, 140, 150), 90)
	local rarName = Config.isLimited(hero) and ("LIMITED · " .. Config.Rarities[Config.LIMITED_BASE[hero.id] or 2].name) or rar.name
	UI.text(banner, { Text = rarName:upper(), Size = UDim2.new(1, -12, 1, -8), Position = UDim2.fromOffset(6, 4), ZIndex = 24, MaxText = 34 })
	UI.text(holder, { Text = hero.name, Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 1, -66), ZIndex = 23, MaxText = 40 })
	UI.text(holder, { Text = r.new and "✨ NEW HERO! ✨" or r.text, TextColor3 = r.new and C(120, 255, 150) or C(255, 220, 90), Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -22), ZIndex = 23, MaxText = 24 })
	UI.pop(holder, 0.2)
	local flash = new("Frame", { BackgroundColor3 = rar.color, BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), ZIndex = 35 }, revealHolder)
	TweenService:Create(flash, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
	local t0 = os.clock()
	while os.clock() - t0 < 2.2 and not skip.value do
		task.wait()
	end
end

local function gridReveal(results: { any })
	clearReveal()
	rays.Visible = false
	local grid = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(690, 360), ZIndex = 22 }, revealHolder)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(126, 172), CellPadding = UDim2.fromOffset(10, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, r in results do
		task.delay((i - 1) * 0.09, function()
			local hero = Config.HeroById[r.id]
			local card = UI.heroCard(grid, r.id, { size = UDim2.fromOffset(126, 172), order = i, badge = r.new and "NEW" or nil, badgeW = 42 })
			for _, d in card:GetDescendants() do
				if d:IsA("GuiObject") then d.ZIndex += 22 end
			end
			card.ZIndex = 22
			if not r.new then
				UI.text(card, { Text = r.text, TextColor3 = C(255, 220, 90), Size = UDim2.new(1, -8, 0, 16), Position = UDim2.new(0, 4, 0, -18), ZIndex = 26, MaxText = 13 })
			end
			if hero.rarity >= 5 then
				local glow = new("Frame", { BackgroundColor3 = UI.rarityOf(hero).color, BackgroundTransparency = 0.6, Size = UDim2.new(1, 16, 1, 16), Position = UDim2.fromOffset(-8, -8), ZIndex = 21 }, card)
				UI.round(glow, 16)
			end
			UI.pop(card, 0.1)
		end)
	end
	task.wait(#results * 0.09 + 0.4)
end

------------------------------------------------------------------ doing a summon
local function refresh()
	local b = BANNERS[current]
	local p = UI.profile
	for i, btn in bannerBtns do
		btn.BackgroundColor3 = i == current and BANNERS[i].color or C(50, 58, 100)
	end
	stageGrad.Color = ColorSequence.new(b.color:Lerp(Color3.new(0, 0, 0), 0.45), C(10, 10, 30))
	buildWheel(b.segs)
	-- odds
	for _, c in oddsList:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	UI.text(oddsList, { Text = "ODDS", Size = UDim2.new(1, 0, 0, 28), TextColor3 = UI.GOLD, LayoutOrder = 0 })
	local function row(i: number, name: string, pct: number, col: Color3, extra: string?)
		local f = new("Frame", { BackgroundColor3 = col, BackgroundTransparency = 0.75, Size = UDim2.new(1, 0, 0, extra and 40 or 26), LayoutOrder = i }, oddsList)
		UI.round(f, 8)
		UI.text(f, { Text = name, TextColor3 = col, Size = UDim2.new(0.62, 0, 0, 22), Position = UDim2.fromOffset(8, 2), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 18 })
		UI.text(f, { Text = (pct >= 1 and "%d%%" or "%.1f%%"):format(pct), Size = UDim2.new(0.34, -8, 0, 22), Position = UDim2.new(0.66, 0, 0, 2), TextXAlignment = Enum.TextXAlignment.Right, MaxText = 18 })
		if extra then UI.text(f, { Text = extra, TextColor3 = C(220, 225, 240), Size = UDim2.new(1, -12, 0, 14), Position = UDim2.fromOffset(8, 24), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 12 }) end
	end
	for _, c in featured:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	local feat = {}
	if b.key == "std" then
		local total = 0
		for r = 1, 6 do
			total += Config.Rarities[r].weight
		end
		for r = 1, 6 do
			row(r, Config.Rarities[r].name, Config.Rarities[r].weight / total * 100, Config.Rarities[r].color)
		end
		bannerTitle.Text = "✨ HERO WHEEL"
		bannerTitle.TextColor3 = C(220, 180, 255)
		bannerDesc.Text = "Every hero in the city can appear. Duplicates add a ★ (up to 5★) and give ✨ Hero Dust. A ×10 always has a Rare or better.\n<b>Featured ULTRA heroes:</b>"
		for _, h in Config.Heroes do
			if h.rarity == 6 then table.insert(feat, h.id) end
		end
		pityText.Text = p and ("Mythic+ guaranteed in %d summons"):format(math.max(1, Config.PITY - (p.pity or 0))) or ""
		one.Text = ("Spin ×1  💎%d"):format(Config.SUMMON_COST)
		ten.Text = ("Spin ×10  💎%d"):format(Config.SUMMON10_COST)
		ten.Visible = true
	elseif b.key == "web" then
		local total = 0
		for _, w in Config.WEB_WEIGHTS do
			total += w
		end
		for r = 2, 5 do
			local names = {}
			for id, base in Config.LIMITED_BASE do
				if base == r then table.insert(names, Config.HeroById[id].name) end
			end
			table.sort(names)
			row(r, Config.Rarities[r].name, Config.WEB_WEIGHTS[r] / total * 100, Config.Rarities[r].color, table.concat(names, ", "))
		end
		bannerTitle.Text = "🕸️ WEB-VERSE EVENT"
		bannerTitle.TextColor3 = C(255, 130, 160)
		bannerDesc.Text = "8 LIMITED Web Warriors from across the multiverse! Spend 🕸️ Web Tokens: you earn 4 every wave and 40 every win."
		for _, h in Config.Heroes do
			if Config.isLimited(h) then table.insert(feat, h.id) end
		end
		table.sort(feat, function(a, c)
			return (Config.LIMITED_BASE[a] or 0) > (Config.LIMITED_BASE[c] or 0)
		end)
		pityText.Text = p and ("Web Warrior 2099 guaranteed in %d spins"):format(math.max(1, Config.WEB_PITY - (p.webPity or 0))) or ""
		one.Text = ("Spin ×1  🕸️%d"):format(Config.WEB_COST)
		ten.Text = ("Spin ×10  🕸️%d"):format(Config.WEB10_COST)
		ten.Visible = true
	else
		row(5, "Mythic", 100, Config.Rarities[5].color)
		bannerTitle.Text = "🎟️ MYTHIC TICKET"
		bannerTitle.TextColor3 = C(255, 120, 160)
		bannerDesc.Text = "A guaranteed Mythic hero! Get tickets from the Hero Pass, the 7-day login and codes."
		for _, h in Config.Heroes do
			if h.rarity == 5 and Config.inNormalPool(h) and #feat < 6 then table.insert(feat, h.id) end
		end
		pityText.Text = ""
		one.Text = ("Use Ticket  (%d left)"):format(p and p.tickets or 0)
		ten.Visible = false
	end
	for i, id in feat do
		local card = UI.heroCard(featured, id, { size = UDim2.fromOffset(76, 96), order = i, noClass = true, headshot = false })
		card.MouseButton1Click:Connect(function()
			local hero = Config.HeroById[id]
			UI.notify(("%s: %s"):format(hero.name, hero.title))
		end)
	end
	if p then walletText.Text = ("💎 %s    🕸️ %s    🎟️ %d"):format(UI.fmt(p.gems), UI.fmt(p.web or 0), p.tickets or 0) end
end

local function doSummon(count: number)
	if busy then return end
	local b = BANNERS[current]
	busy = true
	local res = UI.R.Summon:InvokeServer(b.key, count)
	if type(res) ~= "table" or not res.ok then
		UI.reply(res)
		busy = false
		return
	end
	local skip = { value = false }
	skipBtn.Visible = true
	local sconn = skipBtn.MouseButton1Click:Connect(function()
		skip.value = true
	end)
	spinTo(res.rank or 1, skip)
	overlay.Visible = true
	revealBtns.Visible = false
	-- big reveal for the best hero when it's Legendary or better (or a single pull)
	local bestR = nil
	for _, r in res.results do
		if r.id == res.best then bestR = r end
	end
	if #res.results == 1 then
		bigReveal(res.results[1], skip)
	else
		if bestR and (res.rank or 1) >= 4 then bigReveal(bestR, skip) end
		skip.value = false
		gridReveal(res.results)
	end
	sconn:Disconnect()
	skipBtn.Visible = false
	revealBtns.Visible = true
	again.Text = count == 10 and "Spin ×10 again" or "Spin again"
	again:SetAttribute("Count", count)
	busy = false
end

done.MouseButton1Click:Connect(function()
	overlay.Visible = false
	clearReveal()
	refresh()
end)
again.MouseButton1Click:Connect(function()
	overlay.Visible = false
	clearReveal()
	refresh()
	doSummon(again:GetAttribute("Count") or 1)
end)
one.MouseButton1Click:Connect(function()
	doSummon(1)
end)
ten.MouseButton1Click:Connect(function()
	doSummon(10)
end)
for i, btn in bannerBtns do
	btn.MouseButton1Click:Connect(function()
		if busy then return end
		current = i
		refresh()
	end)
end

UI.onProfile(function()
	if frame.Visible and not busy then
		local p = UI.profile
		walletText.Text = ("💎 %s    🕸️ %s    🎟️ %d"):format(UI.fmt(p.gems), UI.fmt(p.web or 0), p.tickets or 0)
		if BANNERS[current].key == "std" then
			pityText.Text = ("Mythic+ guaranteed in %d summons"):format(math.max(1, Config.PITY - (p.pity or 0)))
		elseif BANNERS[current].key == "web" then
			pityText.Text = ("Web Warrior 2099 guaranteed in %d spins"):format(math.max(1, Config.WEB_PITY - (p.webPity or 0)))
		else
			one.Text = ("Use Ticket  (%d left)"):format(p.tickets or 0)
		end
	end
end)

function Summon.open(banner: string?)
	for i, b in BANNERS do
		if b.key == banner then current = i end
	end
	UI.open("Summon")
	refresh()
end

return Summon
