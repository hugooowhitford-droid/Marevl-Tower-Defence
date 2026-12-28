--!strict
-- Everything on screen during a battle: City HP, cash, wave and timer, skip and speed votes, the
-- hero hotbar, the upgrade panel for the selected hero, boss bar and intro, wave and Ultimate
-- banners, and the results screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Config"))
local Stats = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Stats"))
local UI = require(script.Parent:WaitForChild("UIKit"))
local Sound = require(script.Parent:WaitForChild("SoundController"))

local HUD = {}
local Match: any = nil
local new, C = UI.new, UI.C

local gui = UI.gui("HUD")
local upGui = UI.gui("UpgradeUI")

local last: any = { cash = 0, hp = 0, maxHp = 1, wave = 0, total = 0, timer = 0, speed = 1, skip = 0, need = 1 }
local S: any = nil
local selected: any = nil
local hotbar: { { frame: TextButton, id: string, cost: number, shade: Frame } } = {}
local resultsFrame: Frame? = nil

----------------------------------------------------------------------------------------------------
-- top bar
----------------------------------------------------------------------------------------------------
local top = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 120), Position = UDim2.fromOffset(0, 8) }, gui)
new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 40) }, top)

-- City HP
local hpBox = new("Frame", { BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.15, Size = UDim2.fromOffset(250, 48) }, top)
UI.round(hpBox, 14)
UI.stroke(hpBox, C(255, 90, 110), 2)
UI.text(hpBox, { Text = "♥", TextColor3 = C(255, 90, 110), Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(8, 6) })
local hpBack, hpFill = UI.bar(hpBox, 1, C(255, 80, 100), { Size = UDim2.new(1, -58, 0, 16), Position = UDim2.fromOffset(48, 24) })
local hpText = UI.text(hpBox, { Text = "City 150/150", Size = UDim2.new(1, -58, 0, 18), Position = UDim2.fromOffset(48, 4), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 16 })
local _ = hpBack

-- cash
local cashBox = new("Frame", { BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.15, Size = UDim2.fromOffset(190, 48), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0) }, top)
UI.round(cashBox, 14)
UI.stroke(cashBox, UI.GREEN, 2)
local cashText = UI.text(cashBox, { Text = "$600", TextColor3 = C(140, 255, 150), Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), MaxText = 30 })

-- wave and timer in the middle
local waveBox = new("Frame", { BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.15, Size = UDim2.fromOffset(300, 64), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -32) }, top)
UI.round(waveBox, 14)
UI.stroke(waveBox, UI.GOLD, 2)
local waveText = UI.text(waveBox, { Text = "WAVE 0", Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 4), MaxText = 28 })
local timerText = UI.text(waveBox, { Text = "", TextColor3 = C(200, 210, 255), Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 38), MaxText = 16 })

local btnRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 38) }, top)
UI.list(btnRow, 8, true, Enum.HorizontalAlignment.Center)
local skipBtn = UI.button(btnRow, "Skip", C(80, 110, 220), { Size = UDim2.fromOffset(110, 36), LayoutOrder = 1 })
local speedBtn = UI.button(btnRow, "1x", C(220, 140, 40), { Size = UDim2.fromOffset(70, 36), LayoutOrder = 2 })
local leaveBtn = UI.button(btnRow, "Leave", UI.RED, { Size = UDim2.fromOffset(90, 36), LayoutOrder = 3 })
skipBtn.MouseButton1Click:Connect(function()
	UI.call("skip")
end)
speedBtn.MouseButton1Click:Connect(function()
	UI.call("speed")
end)
local leaveArmed = 0
leaveBtn.MouseButton1Click:Connect(function()
	if os.clock() - leaveArmed < 3 then
		UI.call("leave")
	else
		leaveArmed = os.clock()
		UI.notify("Press Leave again to quit the battle (you keep wave rewards only on a win).", UI.RED)
	end
end)

-- boss bar
local bossBox = new("Frame", { BackgroundColor3 = C(30, 10, 20), BackgroundTransparency = 0.1, Size = UDim2.fromOffset(460, 44), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 132), Visible = false }, gui)
UI.round(bossBox, 12)
local bossStroke = UI.stroke(bossBox, C(255, 70, 90), 3)
local bossName = UI.text(bossBox, { Text = "", Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(10, 3), MaxText = 18 })
local _, bossFill = UI.bar(bossBox, 1, C(255, 60, 80), { Size = UDim2.new(1, -20, 0, 14), Position = UDim2.fromOffset(10, 24) })

----------------------------------------------------------------------------------------------------
-- banners
----------------------------------------------------------------------------------------------------
local bannerHolder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 120), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32) }, gui)

function HUD.banner(text: string, color: Color3?, sub: string?)
	for _, c in bannerHolder:GetChildren() do
		c:Destroy()
	end
	local strip = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.new(1, 0, 0, sub and 110 or 80), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, bannerHolder)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.2), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) }) }, strip)
	local t = UI.text(strip, { Text = text, TextColor3 = color or UI.GOLD, Size = UDim2.new(1, 0, 0, 64), Position = UDim2.fromOffset(0, 8), MaxText = 56 })
	if sub then
		UI.text(strip, { Text = sub, TextColor3 = C(230, 230, 255), Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 74), MaxText = 24 })
	end
	UI.pop(strip, 1.6)
	task.delay(2.2, function()
		if strip.Parent then
			UI.tween(strip, 0.35, { BackgroundTransparency = 1 })
			for _, d in strip:GetDescendants() do
				if d:IsA("TextLabel") then
					UI.tween(d, 0.35, { TextTransparency = 1 })
				elseif d:IsA("UIStroke") then
					UI.tween(d, 0.35, { Transparency = 1 })
				end
			end
			task.wait(0.4)
			strip:Destroy()
		end
	end)
	local _ = t
end

function HUD.waveBanner(w: number, boss: string?)
	if boss then
		HUD.banner("WAVE " .. w, C(255, 90, 90), "BOSS: " .. boss)
	else
		HUD.banner("WAVE " .. w, UI.GOLD, (last.total > 0 and w == last.total) and "FINAL WAVE!" or nil)
	end
end

function HUD.bossIntro(name: string, color: string?)
	bossBox.Visible = true
	bossName.Text = name
	bossStroke.Color = UI.hex(color)
	bossFill.Size = UDim2.fromScale(1, 1)
	-- a letterboxed title card
	local card = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	local topBar = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0) }, card)
	local botBar = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1) }, card)
	UI.tween(topBar, 0.4, { Size = UDim2.new(1, 0, 0.12, 0) })
	UI.tween(botBar, 0.4, { Size = UDim2.new(1, 0, 0.12, 0) })
	local title = UI.text(card, { Text = name, TextColor3 = UI.hex(color), Size = UDim2.new(0.8, 0, 0, 70), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.78), MaxText = 64, TextTransparency = 1 })
	local sub = UI.text(card, { Text = "BOSS APPROACHING", Size = UDim2.new(0.6, 0, 0, 30), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86), MaxText = 26, TextTransparency = 1 })
	UI.tween(title, 0.5, { TextTransparency = 0 })
	UI.tween(sub, 0.5, { TextTransparency = 0 })
	task.delay(2.4, function()
		UI.tween(topBar, 0.4, { Size = UDim2.new(1, 0, 0, 0) })
		UI.tween(botBar, 0.4, { Size = UDim2.new(1, 0, 0, 0) })
		UI.tween(title, 0.3, { TextTransparency = 1 })
		UI.tween(sub, 0.3, { TextTransparency = 1 })
		task.wait(0.45)
		card:Destroy()
	end)
end

function HUD.bossHp(frac: number)
	bossFill.Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1)
	if frac <= 0 then
		task.delay(1.5, function()
			bossBox.Visible = false
		end)
	end
end

local ultHolder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(380, 300), Position = UDim2.new(0, 12, 0, 150) }, gui)
UI.list(ultHolder, 6)
function HUD.ultBanner(hero: any, ultName: string, col: Color3, mine: boolean)
	local f = new("Frame", { BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.1, Size = UDim2.fromOffset(360, 58) }, ultHolder)
	UI.round(f, 12)
	UI.stroke(f, col, 3)
	UI.gradient(f, col:Lerp(UI.NAVY, 0.4), UI.NAVY, 0)
	local pic = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(58, 58) }, f)
	UI.heroView(pic, hero.id, { headshot = true })
	UI.text(f, { Text = hero.name .. (mine and "" or " (ally)"), Size = UDim2.new(1, -70, 0, 22), Position = UDim2.fromOffset(64, 4), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 20 })
	UI.text(f, { Text = ultName or "ULTIMATE", TextColor3 = col:Lerp(Color3.new(1, 1, 1), 0.4), Size = UDim2.new(1, -70, 0, 24), Position = UDim2.fromOffset(64, 28), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 22 })
	f.Position = UDim2.fromOffset(-380, 0)
	UI.pop(f, 0.6)
	task.delay(2.6, function()
		UI.tween(f, 0.3, { BackgroundTransparency = 1 })
		task.wait(0.3)
		f:Destroy()
	end)
end

function HUD.flashHp()
	hpBox.BackgroundColor3 = C(160, 30, 40)
	UI.tween(hpBox, 0.5, { BackgroundColor3 = UI.NAVY })
end

----------------------------------------------------------------------------------------------------
-- hotbar
----------------------------------------------------------------------------------------------------
local bar = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 132), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10) }, gui)
UI.list(bar, 8, true, Enum.HorizontalAlignment.Center)

local function buildHotbar(team: { string })
	for _, c in bar:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	hotbar = {}
	local p = UI.profile
	for i, id in team do
		local h = Config.HeroById[id]
		if not h then
			continue
		end
		local u = Stats.unit(h, p and p.owned[id] or 1, p and p.evo[id] == true)
		local card = UI.heroCard(bar, id, { size = UDim2.fromOffset(98, 124), order = i, cost = u.cost, evo = u.evo, badge = tostring(i), badgeW = 22, badgeColor = C(40, 50, 100) })
		local shade = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Size = UDim2.fromScale(1, 1), ZIndex = 6, Visible = false }, card)
		UI.round(shade, 12)
		card.MouseButton1Click:Connect(function()
			if last.cash < u.cost then
				UI.notify(("You need $%s for %s."):format(UI.fmt(u.cost), h.name), UI.RED)
				Sound.play("error")
				return
			end
			Match.startPlacing(id)
		end)
		table.insert(hotbar, { frame = card, id = id, cost = u.cost, shade = shade })
	end
	local hint = UI.text(bar, { Text = UserInputService.TouchEnabled and "Tap a hero, then a green tile" or "1-6 pick · click tile · Shift keeps placing · Q/E turn · WASD move · F Ultimate · X sell", Size = UDim2.fromOffset(180, 124), LayoutOrder = 99, MaxText = 13, TextWrapped = true, TextColor3 = C(200, 205, 230) })
	local _ = hint
end

----------------------------------------------------------------------------------------------------
-- the upgrade panel
----------------------------------------------------------------------------------------------------
local panel = new("Frame", { BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.05, Size = UDim2.fromOffset(330, 430), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.52, 0), Visible = false }, upGui)
UI.round(panel, 16)
local panelStroke = UI.stroke(panel, UI.GOLD, 3)
UI.gradient(panel, C(34, 42, 92), C(14, 17, 40), 90)
local pic = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(8, 6) }, panel)
local pName = UI.text(panel, { Text = "", Size = UDim2.new(1, -150, 0, 26), Position = UDim2.fromOffset(96, 10), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 22 })
local pSub = UI.text(panel, { Text = "", Size = UDim2.new(1, -110, 0, 18), Position = UDim2.fromOffset(96, 38), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 15, TextColor3 = C(200, 210, 255) })
local pStats = UI.text(panel, { Text = "", Size = UDim2.new(1, -110, 0, 30), Position = UDim2.fromOffset(96, 58), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 13, TextColor3 = C(170, 255, 190), TextWrapped = true })
local closeBtn = UI.button(panel, "X", UI.RED, { Size = UDim2.fromOffset(34, 32), Position = UDim2.new(1, -42, 0, 8) })
closeBtn.MouseButton1Click:Connect(function()
	Match.select(nil)
end)

local paths: { { btn: TextButton, name: TextLabel, pips: TextLabel, desc: TextLabel, cost: TextLabel } } = {}
for i = 1, 3 do
	local b = new("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = C(40, 50, 100), Size = UDim2.new(1, -16, 0, 70), Position = UDim2.fromOffset(8, 96 + (i - 1) * 76) }, panel)
	UI.round(b, 12)
	UI.stroke(b, C(90, 110, 200), 2)
	local name = UI.text(b, { Text = "", Size = UDim2.new(0.62, 0, 0, 20), Position = UDim2.fromOffset(10, 4), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 17 })
	local pips = UI.text(b, { Text = "", Size = UDim2.new(0.36, -10, 0, 20), Position = UDim2.new(0.64, 0, 0, 4), TextXAlignment = Enum.TextXAlignment.Right, MaxText = 16, TextColor3 = UI.GOLD })
	local desc = UI.para(b, "", 13, C(205, 212, 240), { Size = UDim2.new(0.7, -10, 0, 40), Position = UDim2.fromOffset(10, 26), AutomaticSize = Enum.AutomaticSize.None })
	local cost = UI.text(b, { Text = "", Size = UDim2.new(0.3, -10, 0, 30), Position = UDim2.new(0.7, 0, 0, 30), TextXAlignment = Enum.TextXAlignment.Right, MaxText = 22, TextColor3 = C(140, 255, 150) })
	b.MouseButton1Click:Connect(function()
		if selected then
			UI.click()
			UI.call("upgrade", selected.uid, i)
		end
	end)
	paths[i] = { btn = b, name = name, pips = pips, desc = desc, cost = cost }
end

local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 330) }, panel)
UI.list(row, 6, true)
local targetBtn = UI.button(row, "First", C(70, 90, 170), { Size = UDim2.fromOffset(150, 38), LayoutOrder = 1 })
local sellBtn = UI.button(row, "Sell", UI.RED, { Size = UDim2.fromOffset(150, 38), LayoutOrder = 2 })
local ultBtn = UI.button(panel, "ULTIMATE", UI.PURPLE, { Size = UDim2.new(1, -16, 0, 46), Position = UDim2.fromOffset(8, 376) })
targetBtn.MouseButton1Click:Connect(function()
	if selected then
		local cur = selected.anchor:GetAttribute("Mode") or "First"
		local i = table.find(Config.TARGET_MODES, cur) or 1
		UI.call("target", selected.uid, Config.TARGET_MODES[i % #Config.TARGET_MODES + 1])
	end
end)
local sellArmed = 0
sellBtn.MouseButton1Click:Connect(function()
	if selected then
		if os.clock() - sellArmed < 2.5 then
			UI.call("sell", selected.uid)
			sellArmed = 0
		else
			sellArmed = os.clock()
			sellBtn.Text = "Sure?"
		end
	end
end)
ultBtn.MouseButton1Click:Connect(function()
	if selected then
		UI.call("ult", selected.uid)
	end
end)

local function paParse(s: any): { number }
	local a, b, c = string.match(tostring(s or "0,0,0"), "(%d+),(%d+),(%d+)")
	return { tonumber(a) or 0, tonumber(b) or 0, tonumber(c) or 0 }
end

local function refreshPanel()
	local u = selected
	if not u or not u.anchor.Parent then
		return
	end
	local a = u.anchor
	local h = u.hero
	local stars = a:GetAttribute("Stars") or 1
	local evo = a:GetAttribute("Evo") == true
	local unit = Stats.unit(h, stars, evo)
	local pa = paParse(a:GetAttribute("Pa"))
	local st = Stats.compute(unit, { pa = pa })
	local rname, rcol = UI.rarity(h)
	panelStroke.Color = rcol
	pName.Text = (evo and h.evo and h.evo.name) or h.name
	pSub.Text = ("%s · %s · Lv %d"):format(rname, UI.stars(stars), Stats.level(pa))
	local cls = h.cls
	local line
	if cls == "farm" then
		line = ("Income $%d per wave"):format(math.floor(st.income))
	elseif cls == "support" then
		line = ("Boosts allies +%d%% · Range %d"):format(math.floor(st.buff * 100), math.floor(st.range))
	else
		line = ("DMG %s · %.2fs · Range %d"):format(UI.fmt(st.dmg), st.rate, math.floor(st.range))
	end
	pStats.Text = line
	local names = Config.PATH_NAMES[cls] or { "Path 1", "Path 2", "Path 3" }
	for i = 1, 3 do
		local pth = paths[i]
		local info = Stats.pathInfo(unit, pa, i)
		local max = evo and 5 or 4
		pth.name.Text = names[i]
		pth.pips.Text = string.rep("■", pa[i]) .. string.rep("□", max - pa[i])
		if info.max then
			pth.desc.Text = "Maxed out!"
			pth.cost.Text = "MAX"
			pth.btn.BackgroundColor3 = C(40, 90, 60)
		elseif info.lock then
			pth.desc.Text = info.lock
			pth.cost.Text = "🔒"
			pth.btn.BackgroundColor3 = C(50, 45, 65)
		else
			pth.desc.Text = Stats.pathDesc(unit, i, pa[i] + 1)
			pth.cost.Text = "$" .. UI.fmt(info.cost :: number)
			local afford = last.cash >= (info.cost :: number)
			pth.cost.TextColor3 = afford and C(140, 255, 150) or C(255, 120, 120)
			pth.btn.BackgroundColor3 = afford and C(40, 60, 120) or C(45, 45, 70)
		end
	end
	targetBtn.Text = "Target: " .. tostring(a:GetAttribute("Mode") or "First")
	if os.clock() - sellArmed > 2.5 then
		sellBtn.Text = "Sell $" .. UI.fmt(math.floor((a:GetAttribute("Spent") or 0) * Config.SELL_REFUND))
	end
	-- the Ultimate
	local lv = Stats.level(pa)
	if lv < Config.ULT_LEVEL then
		ultBtn.Text = ("Ultimate: upgrade %d more"):format(Config.ULT_LEVEL - lv)
		UI.setEnabled(ultBtn, false)
	else
		local ready = (a:GetAttribute("UltReadyAt") or 0) - workspace:GetServerTimeNow()
		if ready > 0 then
			ultBtn.Text = ("%s (%ds)"):format(h.ult.name, math.ceil(ready))
			UI.setEnabled(ultBtn, false)
		else
			ultBtn.Text = h.ult.name .. " [F]"
			UI.setEnabled(ultBtn, true)
		end
	end
end

function HUD.showUnit(u: any)
	selected = u
	panel.Visible = u ~= nil
	upGui.Enabled = u ~= nil
	for _, c in pic:GetChildren() do
		c:Destroy()
	end
	if u then
		UI.heroView(pic, u.hero.id, { headshot = true, evo = u.anchor:GetAttribute("Evo") })
		sellArmed = 0
		refreshPanel()
		UI.pop(panel, 0.9)
	end
end

function HUD.unitAdded(_u: any) end

----------------------------------------------------------------------------------------------------
-- updates
----------------------------------------------------------------------------------------------------
function HUD.update(h: any)
	local cashChanged = h.cash ~= last.cash
	last = h
	cashText.Text = "$" .. UI.fmt(h.cash)
	if cashChanged then
		UI.pop(cashBox, 0.92)
	end
	hpText.Text = ("City %d/%d"):format(h.hp, h.maxHp)
	hpFill.Size = UDim2.fromScale(math.clamp(h.hp / math.max(1, h.maxHp), 0, 1), 1)
	waveText.Text = h.total > 0 and ("WAVE %d / %d"):format(h.wave, h.total) or ("WAVE %d"):format(h.wave)
	if h.timer > 0 then
		timerText.Text = ("Next wave in %ds"):format(h.timer)
		skipBtn.Visible = true
		skipBtn.Text = h.need > 1 and ("Skip %d/%d"):format(h.skip, h.need) or "Skip"
	else
		timerText.Text = h.wave == 0 and "Get ready!" or "Wave in progress"
		skipBtn.Visible = false
	end
	speedBtn.Text = (h.speed or 1) .. "x"
	for _, s in hotbar do
		s.shade.Visible = h.cash < s.cost
	end
end

RunService.Heartbeat:Connect(function()
	if selected and panel.Visible then
		refreshPanel()
	end
end)

----------------------------------------------------------------------------------------------------
-- results
----------------------------------------------------------------------------------------------------
function HUD.results(res: any)
	if resultsFrame then
		resultsFrame:Destroy()
	end
	Match.select(nil)
	local win = res.win == true
	local f = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, gui)
	resultsFrame = f
	local card = new("Frame", { BackgroundColor3 = UI.NAVY, Size = UDim2.fromOffset(520, 420), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 21 }, f)
	UI.round(card, 22)
	UI.stroke(card, win and UI.GOLD or UI.RED, 5)
	UI.gradient(card, win and C(60, 60, 120) or C(70, 30, 50), C(14, 17, 40), 90)
	UI.text(card, { Text = win and "VICTORY!" or "DEFEAT", TextColor3 = win and UI.GOLD or C(255, 100, 110), Size = UDim2.new(1, 0, 0, 70), Position = UDim2.fromOffset(0, 16), MaxText = 64, ZIndex = 22 })
	local sub = win and ("%s cleared!"):format(res.chapter or "Chapter") or ("You reached wave %d"):format(res.wave or 0)
	UI.text(card, { Text = sub, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 88), MaxText = 24, ZIndex = 22, TextColor3 = C(220, 225, 255) })
	local list = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -60, 0, 200), Position = UDim2.fromOffset(30, 130), ZIndex = 22 }, card)
	UI.list(list, 6, false, Enum.HorizontalAlignment.Center)
	local lines = {}
	local r = res.r or {}
	if (r.gems or 0) > 0 then
		table.insert(lines, { "💎 Gems", "+" .. UI.fmt(r.gems), C(120, 220, 255) })
	end
	if (r.tokens or 0) > 0 then
		table.insert(lines, { "🕸 Web Tokens", "+" .. UI.fmt(r.tokens), C(255, 120, 160) })
	end
	if (r.dust or 0) > 0 then
		table.insert(lines, { "✨ Hero Dust", "+" .. UI.fmt(r.dust), C(255, 220, 120) })
	end
	if (r.shards or 0) > 0 then
		table.insert(lines, { "🔷 Evo Shards", "+" .. UI.fmt(r.shards), C(140, 200, 255) })
	end
	if res.first then
		table.insert(lines, { "First clear bonus!", "", UI.GOLD })
	end
	if res.kills then
		table.insert(lines, { "Enemies defeated", UI.fmt(res.kills), C(220, 225, 255) })
	end
	for i, l in lines do
		local rowF = new("Frame", { BackgroundColor3 = C(30, 36, 80), Size = UDim2.new(1, 0, 0, 30), LayoutOrder = i, ZIndex = 22 }, list)
		UI.round(rowF, 8)
		UI.text(rowF, { Text = l[1], Size = UDim2.new(0.6, -10, 1, -6), Position = UDim2.fromOffset(10, 3), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 18, ZIndex = 23 })
		UI.text(rowF, { Text = l[2], TextColor3 = l[3], Size = UDim2.new(0.4, -10, 1, -6), Position = UDim2.new(0.6, 0, 0, 3), TextXAlignment = Enum.TextXAlignment.Right, MaxText = 18, ZIndex = 23 })
		rowF.Visible = false
		task.delay(0.3 + i * 0.18, function()
			rowF.Visible = true
			UI.pop(rowF, 0.6)
			Sound.play("coin")
		end)
	end
	local back = UI.button(card, "Back to Plaza", UI.GREEN, { Size = UDim2.fromOffset(220, 50), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), ZIndex = 23 })
	back.MouseButton1Click:Connect(function()
		UI.call("leave")
	end)
	UI.pop(card, 0.5)
end

----------------------------------------------------------------------------------------------------
-- start and stop
----------------------------------------------------------------------------------------------------
function HUD.start(state: any, info: any)
	S = state
	gui.Enabled = true
	bossBox.Visible = false
	if resultsFrame then
		resultsFrame:Destroy()
		resultsFrame = nil
	end
	last = { cash = Config.START_CASH, hp = Config.BASE_HP, maxHp = Config.BASE_HP, wave = 0, total = info.total or 0, timer = 0, speed = 1, skip = 0, need = #(info.players or { 1 }) }
	buildHotbar(info.team or {})
	HUD.update(last)
	local ch = Config.ChapterById[info.chapter]
	HUD.banner(ch and ch.name or "", UI.GOLD, (Config.MODES[info.mode] and Config.MODES[info.mode].name or "") .. (#(info.players or {}) > 1 and (" · " .. #info.players .. " players") or ""))
end

function HUD.stop()
	S = nil
	gui.Enabled = false
	upGui.Enabled = false
	panel.Visible = false
	selected = nil
	if resultsFrame then
		resultsFrame:Destroy()
		resultsFrame = nil
	end
end

function HUD.init(matchController: any)
	Match = matchController
	Match.hud = HUD
	gui.Enabled = false
	upGui.Enabled = false
end

local _ = S
return HUD
