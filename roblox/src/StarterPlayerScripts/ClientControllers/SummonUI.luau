--!strict
-- Summoning (SummoningUI): the Hero banner (gems), the LIMITED Web-Verse event banner (Web Tokens)
-- and Mythic Tickets, with featured heroes, odds, pity counters and the reveal: a portal charges
-- in the colour of the best pull, flashes, then each hero steps out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Config"))
local UI = require(script.Parent:WaitForChild("UIKit"))
local Sound = require(script.Parent:WaitForChild("SoundController"))

local SummonUI = {}
local new, C = UI.new, UI.C
local gui = UI.gui("SummoningUI")

local _frame, body = UI.panel(gui, "Summon", "🌀  Summon", C(160, 80, 235), Vector2.new(1120, 680))

local BANNERS = {
	{ id = "hero", name = "Hero Summon", color = C(160, 80, 235), currency = "gems", icon = "💎" },
	{ id = "event", name = "Web-Verse (LIMITED)", color = C(230, 60, 110), currency = "tokens", icon = "🕸️" },
	{ id = "ticket", name = "Mythic Ticket", color = C(255, 170, 40), currency = "tickets", icon = "🎟️" },
}
local cur = 1
local busy = false

-- featured heroes for each banner: the rarest ones in its pool
local function featured(b: string): { string }
	local list = {}
	for _, h in Config.Heroes do
		if b == "event" and Config.isEvent(h) then
			table.insert(list, h)
		elseif b ~= "event" and Config.inNormalPool(h) and h.r >= (b == "ticket" and 4 or 5) then
			table.insert(list, h)
		end
	end
	table.sort(list, function(a, c)
		local ra = b == "event" and Config.EVENT_BASE[a.id] or a.r
		local rc = b == "event" and Config.EVENT_BASE[c.id] or c.r
		if ra ~= rc then
			return ra > rc
		end
		return a.name < c.name
	end)
	local out = {}
	for i = 1, math.min(3, #list) do
		out[i] = list[i].id
	end
	return out
end

local draw: () -> ()

local reveal: (results: { any }, banner: string) -> ()

local function doSummon(banner: string, count: number)
	if busy then
		return
	end
	busy = true
	Sound.play("summon")
	local ok, res = UI.call("summon", banner, count)
	if ok and type(res) == "table" then
		reveal(res, banner)
	else
		busy = false
	end
end

function draw()
	for _, c in body:GetChildren() do
		c:Destroy()
	end
	local p = UI.profile
	if not p then
		return
	end
	local names = {}
	for i, b in BANNERS do
		names[i] = b.name
	end
	local tabs = UI.tabs(body, names, BANNERS[cur].color, function(i)
		if i ~= cur then
			cur = i
			draw()
		end
	end)
	for i, t in tabs do
		t.BackgroundColor3 = i == cur and BANNERS[cur].color or C(50, 58, 100)
		t.Size = UDim2.fromOffset(220, 38)
	end
	local b = BANNERS[cur]
	local stage = new("Frame", { BackgroundColor3 = b.color:Lerp(UI.DEEP, 0.55), Size = UDim2.new(0.66, -8, 1, -52), Position = UDim2.fromOffset(0, 52) }, body)
	UI.round(stage, 16)
	UI.stroke(stage, b.color, 3)
	new("UIGradient", { Color = ColorSequence.new(b.color:Lerp(Color3.new(1, 1, 1), 0.15), UI.DEEP), Rotation = 90 }, stage)
	-- featured heroes, side by side
	local feat = featured(b.id)
	for i, id in feat do
		local slot = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.34, 0, 0.72, 0), Position = UDim2.new((i - 1) * 0.33, 0, 0.04, 0) }, stage)
		UI.heroView(slot, id, { animate = true, quality = 2, fov = 34, turn = (i - 2) * -0.35 })
		local h = Config.HeroById[id]
		local rr = b.id == "event" and Config.EVENT_BASE[id] or h.r
		local r = Config.RAR[rr + 1]
		UI.text(slot, { Text = h.name, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -6), MaxText = 20 })
		UI.text(slot, { Text = r.name, TextColor3 = UI.hex(r.color), Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, 18), MaxText = 15 })
	end
	UI.text(stage, { Text = b.id == "event" and "★ LIMITED HEROES ★" or (b.id == "ticket" and "A guaranteed Mythic hero!" or "FEATURED"), TextColor3 = UI.GOLD, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 6), MaxText = 26 })
	-- buttons
	local btns = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 60), Position = UDim2.new(0, 10, 1, -70) }, stage)
	UI.list(btns, 12, true, Enum.HorizontalAlignment.Center)
	local have = p[b.currency] or 0
	if b.id == "ticket" then
		local one = UI.button(btns, ("Use ticket (%d🎟️)"):format(have), b.color, { Size = UDim2.fromOffset(260, 56) })
		UI.setEnabled(one, have >= 1)
		one.MouseButton1Click:Connect(function()
			doSummon("ticket", 1)
		end)
	else
		local c1 = b.id == "event" and Config.EVENT_COST or Config.SUMMON_COST
		local c10 = b.id == "event" and Config.EVENT10_COST or Config.SUMMON10_COST
		local one = UI.button(btns, ("x1  %s%s"):format(b.icon, UI.fmt(c1)), b.color, { Size = UDim2.fromOffset(220, 56), LayoutOrder = 1 })
		local ten = UI.button(btns, ("x10  %s%s"):format(b.icon, UI.fmt(c10)), UI.GOLD:Lerp(b.color, 0.3), { Size = UDim2.fromOffset(220, 56), LayoutOrder = 2 })
		UI.setEnabled(one, have >= c1)
		UI.setEnabled(ten, have >= c10)
		one.MouseButton1Click:Connect(function()
			doSummon(b.id, 1)
		end)
		ten.MouseButton1Click:Connect(function()
			doSummon(b.id, 10)
		end)
	end
	-- odds and pity
	local side = new("Frame", { BackgroundColor3 = UI.DEEP, BackgroundTransparency = 0.2, Size = UDim2.new(0.34, 0, 1, -52), Position = UDim2.new(0.66, 0, 0, 52) }, body)
	UI.round(side, 14)
	UI.pad(side, 12)
	UI.list(side, 6)
	UI.text(side, { Text = "Odds", Size = UDim2.new(1, 0, 0, 28), MaxText = 24, LayoutOrder = 0 })
	local odds = {}
	if b.id == "hero" then
		for i = 1, 6 do
			table.insert(odds, { Config.RAR[i], Config.RAR[i].weight })
		end
	elseif b.id == "event" then
		for r = 2, 5 do
			table.insert(odds, { Config.RAR[r + 1], Config.EVENT_WEIGHTS[r] or 0 })
		end
	else
		table.insert(odds, { Config.RAR[5], 100 })
	end
	for i, o in odds do
		local row = new("Frame", { BackgroundColor3 = C(30, 36, 80), Size = UDim2.new(1, 0, 0, 30), LayoutOrder = i }, side)
		UI.round(row, 8)
		UI.text(row, { Text = o[1].name, TextColor3 = UI.hex(o[1].color), Size = UDim2.new(0.6, -8, 1, -6), Position = UDim2.fromOffset(8, 3), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 17 })
		UI.text(row, { Text = (o[2] < 1 and ("%.1f%%"):format(o[2]) or ("%g%%"):format(o[2])), Size = UDim2.new(0.4, -8, 1, -6), Position = UDim2.new(0.6, 0, 0, 3), TextXAlignment = Enum.TextXAlignment.Right, MaxText = 17 })
	end
	if b.id ~= "ticket" then
		local pity = b.id == "event" and p.eventPity or p.pity
		local cap = b.id == "event" and Config.EVENT_PITY or Config.PITY
		local box = new("Frame", { BackgroundColor3 = C(40, 30, 80), Size = UDim2.new(1, 0, 0, 74), LayoutOrder = 20 }, side)
		UI.round(box, 10)
		UI.text(box, { Text = ("Pity: %d / %d"):format(pity, cap), Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(8, 6), MaxText = 19, TextXAlignment = Enum.TextXAlignment.Left })
		UI.bar(box, pity / cap, UI.GOLD, { Size = UDim2.new(1, -16, 0, 10), Position = UDim2.fromOffset(8, 34) })
		UI.text(box, { Text = b.id == "event" and "A Mythic Web-Verse hero is guaranteed at 400." or "A Mythic or better is guaranteed at 60.", Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 50), MaxText = 13, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(200, 205, 240) })
	end
	UI.para(side, "Duplicates add a star (up to 5) and give Hero Dust. A x10 always has a Rare or better.", 13, C(190, 200, 235), { LayoutOrder = 30 })
	UI.text(side, { Text = ("You have %s %s"):format(b.icon, UI.fmt(have)), Size = UDim2.new(1, 0, 0, 26), MaxText = 20, LayoutOrder = 40, TextColor3 = UI.GOLD })
end

----------------------------------------------------------------------------------------------------
-- the reveal
----------------------------------------------------------------------------------------------------
local function rarityOfResult(r: any, banner: string): number
	local h = Config.HeroById[r.id]
	if banner == "event" and Config.EVENT_BASE[r.id] then
		return Config.EVENT_BASE[r.id]
	end
	return h.r
end

local function rays(parent: Instance, color: Color3, n: number): Frame
	local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), ZIndex = 2 }, parent)
	for i = 0, n - 1 do
		local r = new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 900), Rotation = i * 360 / n, ZIndex = 2 }, holder)
		new("UIGradient", { Transparency = NumberSequence.new(1, 0.4), Rotation = 90 }, r)
	end
	return holder
end

function reveal(results: { any }, banner: string)
	UI.closeAll()
	gui.Enabled = true
	local best = 0
	for _, r in results do
		best = math.max(best, rarityOfResult(r, banner))
	end
	local bestCol = UI.hex(Config.RAR[best + 1].color)
	local o = new("Frame", { BackgroundColor3 = C(6, 6, 16), Size = UDim2.fromScale(1, 1), ZIndex = 30, Active = true }, gui)
	local inner = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30 }, o)
	-- charging portal: spinning rings and an orb
	local ringHolder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(320, 320), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), ZIndex = 31 }, inner)
	local rings = {}
	for i = 1, 3 do
		local s = 320 - i * 70
		local ring = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(s, s), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 31 }, ringHolder)
		UI.circle(ring)
		local st = UI.stroke(ring, C(180, 120, 255), 6 - i)
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 0) }) }, st)
		rings[i] = { ring = ring, stroke = st }
	end
	local orb = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), ZIndex = 32 }, inner)
	UI.circle(orb)
	local glow = UI.stroke(orb, C(180, 120, 255), 12, 0.3)
	local t0 = os.clock()
	local skip = false
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		for i, r in rings do
			r.ring.Rotation = t * (90 + i * 60) * (i % 2 == 0 and -1 or 1)
		end
		-- the colour climbs through the rarities up to the best pull
		local k = math.clamp(t / 1.8, 0, 1)
		local col = C(180, 120, 255):Lerp(bestCol, k)
		for _, r in rings do
			r.stroke.Color = col
		end
		glow.Color = col
		local s = 60 + math.sin(t * 12) * 6 + k * 60
		orb.Size = UDim2.fromOffset(s, s)
	end)
	local skipBtn = UI.button(o, "Skip", C(60, 66, 110), { Size = UDim2.fromOffset(110, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 70), ZIndex = 40 })
	skipBtn.MouseButton1Click:Connect(function()
		skip = true
	end)
	local function wait(d: number)
		local e = os.clock() + d
		while os.clock() < e and not skip do
			task.wait()
		end
	end
	wait(best >= 4 and 2.4 or 1.6)
	conn:Disconnect()
	-- flash
	local flash = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), ZIndex = 45 }, o)
	UI.tween(flash, 0.6, { BackgroundTransparency = 1 })
	task.delay(0.65, function()
		flash:Destroy()
	end)
	inner:Destroy()
	Sound.play(best >= 4 and "rare" or "reveal")
	local stage = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 31 }, o)
	if best >= 3 then
		local r = rays(stage, bestCol, 14)
		task.spawn(function()
			while r.Parent do
				r.Rotation += 0.3
				task.wait()
			end
		end)
	end
	local okBtn: TextButton? = nil
	local function finish()
		busy = false
		o:Destroy()
		gui.Enabled = false
		UI.open("Summon")
	end
	if #results == 1 then
		local r = results[1]
		local h = Config.HeroById[r.id]
		local rr = rarityOfResult(r, banner)
		local rar = Config.RAR[rr + 1]
		local box = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(460, 460), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), ZIndex = 33 }, stage)
		local vf = UI.heroView(box, r.id, { animate = true, quality = 3, z = 34, fov = 32, turn = 0.2 })
		task.delay(0.2, function()
			UI.animateView(vf, "ult")
		end)
		UI.pop(box, 0.3)
		UI.text(stage, { Text = h.name, Size = UDim2.new(0.8, 0, 0, 56), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.74, 0), MaxText = 52, ZIndex = 35 })
		UI.text(stage, { Text = rar.name .. (r.new and "  ·  NEW!" or ""), TextColor3 = UI.hex(rar.color), Size = UDim2.new(0.8, 0, 0, 32), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.74, 58), MaxText = 30, ZIndex = 35 })
		UI.text(stage, { Text = r.text or "", TextColor3 = C(230, 230, 255), Size = UDim2.new(0.8, 0, 0, 24), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.74, 94), MaxText = 20, ZIndex = 35 })
	else
		local grid = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(5 * 132, 2 * 170), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), ZIndex = 33 }, stage)
		UI.grid(grid, Vector2.new(120, 158), 12)
		-- show the rarest last so the big moment lands at the end
		local order = {}
		for i, r in results do
			order[i] = r
		end
		for i, r in order do
			local rr = rarityOfResult(r, banner)
			local card = UI.heroCard(grid, r.id, { order = i, badge = r.new and "NEW" or nil, badgeW = 40, badgeColor = UI.RED })
			card.ZIndex = 34
			card.Visible = false
			if not skip then
				task.wait(rr >= 4 and 0.5 or 0.16)
			end
			card.Visible = true
			UI.pop(card, rr >= 3 and 0.2 or 0.6)
			Sound.play(rr >= 4 and "rare" or "coin")
		end
	end
	local ok = UI.button(o, "OK", UI.GREEN, { Size = UDim2.fromOffset(200, 54), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), ZIndex = 40 })
	okBtn = ok
	ok.MouseButton1Click:Connect(finish)
	skipBtn.Visible = false
	local _ = okBtn
end

UI.onOpen("Summon", draw)
UI.onProfile(function()
	if UI.isOpen("Summon") and not busy then
		draw()
	end
end)

function SummonUI.open(banner: string?)
	if banner then
		for i, b in BANNERS do
			if b.id == banner then
				cur = i
			end
		end
	end
	UI.open("Summon")
end

return SummonUI
