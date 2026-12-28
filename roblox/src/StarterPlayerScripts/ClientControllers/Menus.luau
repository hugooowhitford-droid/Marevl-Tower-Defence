--!strict
-- The lobby screens on MainUI: currencies and save status, the side menu, Play (chapters, modes,
-- parties), Daily Rewards, Quests and Achievements, Codes, Settings and Profile.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Config"))
local UI = require(script.Parent:WaitForChild("UIKit"))
local Sound = require(script.Parent:WaitForChild("SoundController"))

local Menus = {}
local new, C = UI.new, UI.C
local gui = UI.gui("MainUI")
local me = Players.LocalPlayer

local ICON = { gems = "💎", dust = "✨", shards = "🔷", tickets = "🎟️", tokens = "🕸️" }
local NAMES = { gems = "Gems", dust = "Hero Dust", shards = "Evo Shards", tickets = "Mythic Tickets", tokens = "Web Tokens" }

function Menus.rewardText(r: { [string]: any }): string
	local out = {}
	for _, k in { "gems", "dust", "shards", "tickets", "tokens" } do
		if r[k] and r[k] > 0 then
			table.insert(out, ICON[k] .. " " .. UI.fmt(r[k]))
		end
	end
	return table.concat(out, "  ")
end

----------------------------------------------------------------------------------------------------
-- top bar: currencies and the save light
----------------------------------------------------------------------------------------------------
local topBar = new("Frame", { Name = "TopBar", BackgroundTransparency = 1, Size = UDim2.new(1, -24, 0, 44), Position = UDim2.fromOffset(12, 52) }, gui)
local cur = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0) }, topBar)
local curList = UI.list(cur, 8, true, Enum.HorizontalAlignment.Right)
local _ = curList
local curLabels: { [string]: TextLabel } = {}
for i, k in { "gems", "tokens", "dust", "shards", "tickets" } do
	local f = new("Frame", { BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.12, Size = UDim2.fromOffset(k == "gems" and 150 or 110, 40), LayoutOrder = i }, cur)
	UI.round(f, 12)
	UI.stroke(f, C(90, 110, 200), 2)
	UI.text(f, { Text = ICON[k], Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(6, 6) })
	curLabels[k] = UI.text(f, { Text = "0", Size = UDim2.new(1, -42, 1, -10), Position = UDim2.fromOffset(36, 5), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 20 })
	local tip = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, f)
	tip.MouseButton1Click:Connect(function()
		UI.notify(NAMES[k])
	end)
end

local saveChip = new("Frame", { BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.12, Size = UDim2.fromOffset(150, 40), Position = UDim2.fromOffset(0, 0) }, topBar)
UI.round(saveChip, 12)
local saveStroke = UI.stroke(saveChip, UI.GREEN, 2)
local saveDot = new("Frame", { BackgroundColor3 = UI.GREEN, Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(12, 14) }, saveChip)
UI.circle(saveDot)
local saveText = UI.text(saveChip, { Text = "Loading…", Size = UDim2.new(1, -36, 1, -14), Position = UDim2.fromOffset(30, 7), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 16 })

UI.onSave(function(st: any)
	if type(st) ~= "table" then
		return
	end
	local col, txt = UI.GREEN, "Saved"
	if st.state == "saving" then
		col, txt = UI.GOLD, "Saving…"
	elseif st.state == "unsaved" then
		col, txt = C(120, 170, 255), "Autosave soon"
	elseif st.state == "off" then
		col, txt = UI.RED, "Not saving!"
		UI.notify(st.msg or "Saving is off in this server.", UI.RED)
	elseif st.state == "loading" then
		col, txt = UI.GOLD, "Loading…"
	end
	saveDot.BackgroundColor3 = col
	saveStroke.Color = col
	saveText.Text = txt
end)

----------------------------------------------------------------------------------------------------
-- side menu
----------------------------------------------------------------------------------------------------
local side = new("Frame", { Name = "Side", BackgroundTransparency = 1, Size = UDim2.fromOffset(120, 520), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.55, 0) }, gui)
UI.list(side, 8)
local badges: { [string]: Frame } = {}
local function sideButton(order: number, icon: string, label: string, color: Color3, fn: () -> ())
	local b = UI.button(side, "", color, { Size = UDim2.fromOffset(112, 58), LayoutOrder = order })
	UI.text(b, { Text = icon, Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(0, 4), MaxText = 28 })
	UI.text(b, { Text = label, Size = UDim2.new(1, -36, 1, -6), Position = UDim2.fromOffset(36, 3), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 18 })
	b.Text = ""
	b.MouseButton1Click:Connect(fn)
	local dot = new("Frame", { BackgroundColor3 = UI.RED, Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -10, 0, -6), Visible = false, ZIndex = 3 }, b)
	UI.circle(dot)
	UI.stroke(dot, Color3.new(1, 1, 1), 2)
	badges[label] = dot
	return b
end

Menus.sideButton = sideButton
Menus.badges = badges

----------------------------------------------------------------------------------------------------
-- Play: chapters, modes and parties
----------------------------------------------------------------------------------------------------
local playFrame, playBody = UI.panel(gui, "Play", "⚔️  Battle", C(230, 70, 80), Vector2.new(1080, 660))
local _pf = playFrame
local chapterList = new("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.new(0.56, -8, 1, 0), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, BorderSizePixel = 0 }, playBody)
UI.list(chapterList, 8)
new("UIPadding", { PaddingRight = UDim.new(0, 8) }, chapterList)
local right = new("Frame", { BackgroundColor3 = UI.DEEP, BackgroundTransparency = 0.3, Size = UDim2.new(0.44, 0, 1, 0), Position = UDim2.fromScale(0.56, 0) }, playBody)
UI.round(right, 14)
UI.pad(right, 12)

local selChapter = Config.Chapters[1].id
local selMode = "story"
local parties: { any } = {}
local myParty: number? = nil

local THEME_COL = {
	grass = C(90, 170, 80),
	snow = C(150, 200, 240),
	sand = C(220, 170, 90),
	city = C(110, 90, 200),
	void = C(130, 60, 190),
	sky = C(120, 190, 255),
	reef = C(40, 160, 190),
	factory = C(200, 130, 60),
	dream = C(240, 140, 220),
}

local function unlocked(chId: string, mode: string): (boolean, string?)
	local p = UI.profile
	if not p then
		return false, "Loading…"
	end
	local ch = Config.ChapterById[chId]
	if ch.index > 1 then
		local prev = Config.Chapters[ch.index - 1]
		if not (p.cleared[prev.id] and p.cleared[prev.id].story) then
			return false, "Beat " .. prev.name .. " first"
		end
	end
	if mode ~= "story" and not (p.cleared[chId] and p.cleared[chId].story) then
		return false, "Beat it on Story first"
	end
	return true
end

local drawRight: () -> ()

local function drawChapters()
	for _, c in chapterList:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local p = UI.profile
	for i, ch in Config.Chapters do
		local ok = unlocked(ch.id, "story")
		local col = THEME_COL[ch.theme] or UI.BLUE
		local b = new("TextButton", { Text = "", AutoButtonColor = ok, BackgroundColor3 = ok and col or C(50, 50, 70), Size = UDim2.new(1, 0, 0, 78), LayoutOrder = i }, chapterList)
		UI.round(b, 14)
		local st = UI.stroke(b, ch.id == selChapter and Color3.new(1, 1, 1) or col:Lerp(Color3.new(0, 0, 0), 0.5), ch.id == selChapter and 4 or 2)
		local _ = st
		UI.gradient(b, Color3.new(1, 1, 1), C(110, 110, 130), 0)
		UI.text(b, { Text = ("%d"):format(i), Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(10, 14), MaxText = 40 })
		UI.text(b, { Text = ok and ch.name or ("🔒 " .. ch.name), Size = UDim2.new(1, -170, 0, 30), Position = UDim2.fromOffset(66, 8), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 24 })
		local cl = p and p.cleared[ch.id] or {}
		local info = ("%d waves · Boss: %s"):format(ch.waves, ch.boss.name)
		UI.text(b, { Text = info, Size = UDim2.new(1, -170, 0, 20), Position = UDim2.fromOffset(66, 42), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 15, TextColor3 = C(235, 235, 255) })
		local marks = (cl.story and "⭐" or "☆") .. (cl.nightmare and "🔥" or "")
		if p and p.best[ch.id] then
			marks ..= "  ∞" .. p.best[ch.id]
		end
		UI.text(b, { Text = marks, Size = UDim2.fromOffset(100, 30), Position = UDim2.new(1, -110, 0, 24), MaxText = 22 })
		b.MouseButton1Click:Connect(function()
			if not ok then
				UI.notify("Beat the chapter before it first!", UI.RED)
				return
			end
			selChapter = ch.id
			drawChapters()
			drawRight()
			if myParty then
				UI.call("party_options", selChapter, selMode, true)
			end
		end)
	end
end

function drawRight()
	for _, c in right:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	UI.list(right, 8)
	local ch = Config.ChapterById[selChapter]
	UI.text(right, { Text = ch.name, Size = UDim2.new(1, 0, 0, 34), MaxText = 28, LayoutOrder = 1 })
	-- the story intro is a list of lines
	local intro = ch.intro
	if type(intro) == "table" then
		intro = table.concat(intro, "\n\n")
	end
	UI.para(right, tostring(intro or ""), 14, C(205, 212, 240), { LayoutOrder = 2 })
	-- modes
	local modes = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 3 }, right)
	UI.list(modes, 6, true)
	for i, m in Config.MODE_ORDER do
		local ok = unlocked(selChapter, m)
		local b = UI.button(modes, Config.MODES[m].name, m == selMode and (m == "nightmare" and C(170, 40, 60) or (m == "endless" and C(90, 60, 200) or UI.GREEN)) or C(50, 58, 100), { Size = UDim2.fromOffset(118, 40), LayoutOrder = i })
		if not ok then
			b.Text = "🔒 " .. Config.MODES[m].name
		end
		b.MouseButton1Click:Connect(function()
			local can, why = unlocked(selChapter, m)
			if not can then
				UI.notify(why or "Locked", UI.RED)
				return
			end
			selMode = m
			drawRight()
			if myParty then
				UI.call("party_options", selChapter, selMode, true)
			end
		end)
	end
	UI.para(right, Config.MODES[selMode].desc, 14, C(255, 220, 150), { LayoutOrder = 4 })
	-- my party, or start / create buttons
	local mine = nil
	for _, pt in parties do
		if pt.id == myParty then
			mine = pt
		end
	end
	if mine then
		local box = new("Frame", { BackgroundColor3 = C(30, 40, 90), Size = UDim2.new(1, 0, 0, 150), LayoutOrder = 5 }, right)
		UI.round(box, 12)
		UI.pad(box, 8)
		UI.list(box, 4)
		UI.text(box, { Text = ("Party (%d/%d)"):format(#mine.members, Config.MAX_PARTY), Size = UDim2.new(1, 0, 0, 24), MaxText = 20, LayoutOrder = 0 })
		for i, m in mine.members do
			UI.text(box, { Text = (m.id == mine.host and "👑 " or "• ") .. m.name, Size = UDim2.new(1, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 18, LayoutOrder = i })
		end
		local rowF = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50), LayoutOrder = 6 }, right)
		UI.list(rowF, 8, true)
		if mine.host == me.UserId then
			local go = UI.button(rowF, "START!", UI.GREEN, { Size = UDim2.fromOffset(180, 48), LayoutOrder = 1 })
			go.MouseButton1Click:Connect(function()
				local ok = UI.call("party_start")
				if ok then
					UI.closeAll()
				end
			end)
		else
			UI.text(rowF, { Text = "Waiting for the host…", Size = UDim2.fromOffset(180, 48), MaxText = 18, LayoutOrder = 1 })
		end
		local leave = UI.button(rowF, "Leave", UI.RED, { Size = UDim2.fromOffset(110, 48), LayoutOrder = 2 })
		leave.MouseButton1Click:Connect(function()
			UI.call("party_leave")
		end)
	else
		local rowF = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 54), LayoutOrder = 5 }, right)
		UI.list(rowF, 8, true)
		local solo = UI.button(rowF, "Play Solo", UI.GREEN, { Size = UDim2.fromOffset(170, 50), LayoutOrder = 1 })
		solo.MouseButton1Click:Connect(function()
			local ok = UI.call("party_create", selChapter, selMode, false)
			if ok then
				local ok2 = UI.call("party_start")
				if ok2 then
					UI.closeAll()
				end
			end
		end)
		local host = UI.button(rowF, "Host Party", UI.BLUE, { Size = UDim2.fromOffset(170, 50), LayoutOrder = 2 })
		host.MouseButton1Click:Connect(function()
			UI.call("party_create", selChapter, selMode, true)
		end)
		-- open parties to join
		UI.text(right, { Text = "Open parties", Size = UDim2.new(1, 0, 0, 24), MaxText = 20, LayoutOrder = 6, TextXAlignment = Enum.TextXAlignment.Left })
		local list = new("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 150), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 5, BorderSizePixel = 0, LayoutOrder = 7 }, right)
		UI.list(list, 6)
		local any = false
		for i, pt in parties do
			if pt.open and #pt.members < Config.MAX_PARTY then
				any = true
				local c = Config.ChapterById[pt.chapter]
				local b = UI.button(list, ("%s · %s · %s (%d/%d)"):format(pt.hostName, c and c.name or "?", Config.MODES[pt.mode] and Config.MODES[pt.mode].name or "", #pt.members, Config.MAX_PARTY), C(50, 70, 140), { Size = UDim2.new(1, -8, 0, 40), LayoutOrder = i })
				b.MouseButton1Click:Connect(function()
					UI.call("party_join", pt.id)
				end)
			end
		end
		if not any then
			UI.para(list, "No open parties right now. Host one and your friends can join from here!", 14, C(170, 180, 220))
		end
	end
end

UI.onOpen("Play", function()
	drawChapters()
	drawRight()
	local ok, l = UI.call("parties")
	if ok and type(l) == "table" then
		parties = l
		drawRight()
	end
end)

UI.Remotes:WaitForChild("Lobby").OnClientEvent:Connect(function(l: any, mine: number?)
	parties = type(l) == "table" and l or {}
	myParty = mine
	if UI.isOpen("Play") then
		drawRight()
	end
end)

----------------------------------------------------------------------------------------------------
-- Daily rewards
----------------------------------------------------------------------------------------------------
local _df, dailyBody = UI.panel(gui, "Daily", "🎁  Daily Rewards", UI.GOLD, Vector2.new(900, 420))
local function drawDaily()
	for _, c in dailyBody:GetChildren() do
		c:Destroy()
	end
	local v = UI.view
	if not v then
		return
	end
	local rowF = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 200) }, dailyBody)
	UI.list(rowF, 10, true, Enum.HorizontalAlignment.Center)
	for i, r in Config.LOGIN do
		local done = (not v.loginReady and i <= v.loginDay) or (v.loginReady and i < v.loginDay)
		local today = v.loginReady and i == v.loginDay
		local card = new("Frame", { BackgroundColor3 = today and C(255, 200, 70) or (done and C(50, 120, 70) or C(40, 46, 90)), Size = UDim2.fromOffset(108, 170), LayoutOrder = i }, rowF)
		UI.round(card, 14)
		UI.stroke(card, today and Color3.new(1, 1, 1) or C(80, 90, 150), today and 4 or 2)
		UI.text(card, { Text = "Day " .. i, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 6), MaxText = 20 })
		UI.text(card, { Text = i == 7 and "🎟️" or (r.shards and "🔷" or (r.dust and "✨" or "💎")), Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 36), MaxText = 50 })
		UI.text(card, { Text = Menus.rewardText(r), Size = UDim2.new(1, -8, 0, 44), Position = UDim2.fromOffset(4, 100), MaxText = 16, TextWrapped = true })
		if done then
			UI.text(card, { Text = "✔", TextColor3 = C(150, 255, 160), Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -32, 0, 2), MaxText = 26 })
		end
		if today then
			UI.pop(card, 0.8)
		end
	end
	local claim = UI.button(dailyBody, v.loginReady and "Claim!" or "Come back tomorrow", v.loginReady and UI.GREEN or C(70, 70, 100), { Size = UDim2.fromOffset(260, 56), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 230) })
	UI.setEnabled(claim, v.loginReady)
	claim.MouseButton1Click:Connect(function()
		local ok, msg = UI.call("login")
		if ok then
			UI.notify(msg or "Claimed!", UI.GREEN)
			Sound.play("rare")
		end
	end)
end
UI.onOpen("Daily", drawDaily)

----------------------------------------------------------------------------------------------------
-- Quests and achievements
----------------------------------------------------------------------------------------------------
local _qf, questBody = UI.panel(gui, "Quests", "📜  Quests", C(80, 200, 130), Vector2.new(900, 600))
local questTab = 1
local function drawQuests()
	for _, c in questBody:GetChildren() do
		c:Destroy()
	end
	local v = UI.view
	if not v then
		return
	end
	UI.tabs(questBody, { "Daily Quests", "Achievements" }, C(80, 200, 130), function(i)
		if i ~= questTab then
			questTab = i
			drawQuests()
		end
	end)
	local list = new("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -52), Position = UDim2.fromOffset(0, 52), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 6, BorderSizePixel = 0 }, questBody)
	UI.list(list, 8)
	new("UIPadding", { PaddingRight = UDim.new(0, 8) }, list)
	if questTab == 1 then
		for i, q in v.quests or {} do
			local f = new("Frame", { BackgroundColor3 = C(34, 42, 92), Size = UDim2.new(1, 0, 0, 76), LayoutOrder = i }, list)
			UI.round(f, 12)
			UI.text(f, { Text = q.text, Size = UDim2.new(0.6, 0, 0, 26), Position = UDim2.fromOffset(14, 8), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 22 })
			UI.text(f, { Text = q.r, Size = UDim2.new(0.6, 0, 0, 20), Position = UDim2.fromOffset(14, 34), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 16, TextColor3 = C(255, 220, 130) })
			UI.bar(f, q.p / q.n, UI.GREEN, { Size = UDim2.new(0.6, 0, 0, 10), Position = UDim2.fromOffset(14, 58) })
			local done = q.p >= q.n
			local b = UI.button(f, q.done and "Done ✔" or (done and "Claim" or ("%d/%d"):format(math.min(q.p, q.n), q.n)), (done and not q.done) and UI.GREEN or C(60, 66, 110), { Size = UDim2.fromOffset(150, 48), Position = UDim2.new(1, -164, 0, 14) })
			UI.setEnabled(b, done and not q.done)
			b.MouseButton1Click:Connect(function()
				local ok, msg = UI.call("quest", i)
				if ok then
					UI.notify(msg, UI.GREEN)
					Sound.play("coin")
				end
			end)
		end
		UI.para(list, "New quests every day (UTC midnight).", 14, C(170, 180, 220), { LayoutOrder = 99 })
	else
		local p = UI.profile
		for i, a in Config.ACHIEVEMENTS do
			local got = p.ach[a.k] or 0
			local need = a.tiers[got + 1]
			local have = p.stats[a.k] or 0
			local f = new("Frame", { BackgroundColor3 = C(34, 42, 92), Size = UDim2.new(1, 0, 0, 70), LayoutOrder = i }, list)
			UI.round(f, 12)
			UI.text(f, { Text = a.i, Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(10, 13), MaxText = 36 })
			UI.text(f, { Text = ("%s  %s"):format(a.n, string.rep("★", got) .. string.rep("☆", #a.tiers - got)), Size = UDim2.new(0.6, 0, 0, 24), Position = UDim2.fromOffset(62, 8), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 20 })
			if need then
				UI.bar(f, have / need, UI.GOLD, { Size = UDim2.new(0.55, 0, 0, 10), Position = UDim2.fromOffset(62, 44) })
			end
			local ready = need ~= nil and have >= need
			local b = UI.button(f, need and (ready and "Claim" or (UI.fmt(have) .. "/" .. UI.fmt(need))) or "Complete!", ready and UI.GREEN or C(60, 66, 110), { Size = UDim2.fromOffset(160, 46), Position = UDim2.new(1, -174, 0, 12) })
			UI.setEnabled(b, ready)
			b.MouseButton1Click:Connect(function()
				local ok, msg = UI.call("ach", i)
				if ok then
					UI.notify(msg, UI.GREEN)
					Sound.play("rare")
				end
			end)
		end
	end
end
UI.onOpen("Quests", drawQuests)

----------------------------------------------------------------------------------------------------
-- Codes
----------------------------------------------------------------------------------------------------
local _cf, codeBody = UI.panel(gui, "Codes", "🔑  Codes", C(90, 160, 255), Vector2.new(560, 300))
UI.para(codeBody, "Got a code? Type it here.", 16)
local box = new("TextBox", { Text = "", PlaceholderText = "ENTER CODE", ClearTextOnFocus = false, FontFace = UI.FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), PlaceholderColor3 = C(150, 160, 200), BackgroundColor3 = UI.DEEP, Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 36) }, codeBody)
UI.round(box, 12)
UI.stroke(box, C(90, 160, 255), 2)
UI.pad(box, 10)
local redeem = UI.button(codeBody, "Redeem", UI.GREEN, { Size = UDim2.fromOffset(200, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 110) })
redeem.MouseButton1Click:Connect(function()
	local ok, msg = UI.call("redeem", box.Text)
	if ok then
		UI.notify(msg, UI.GREEN)
		Sound.play("rare")
		box.Text = ""
	end
end)

----------------------------------------------------------------------------------------------------
-- Settings
----------------------------------------------------------------------------------------------------
local _sf, setBody = UI.panel(gui, "Settings", "⚙️  Settings", C(130, 140, 170), Vector2.new(620, 560))
Menus.applySettings = function(_s: any) end
local function drawSettings()
	for _, c in setBody:GetChildren() do
		c:Destroy()
	end
	local p = UI.profile
	if not p then
		return
	end
	local s = table.clone(p.settings)
	UI.list(setBody, 10)
	local function send()
		Menus.applySettings(s)
		UI.call("settings", s)
	end
	local function rowFrame(order: number, label: string): Frame
		local f = new("Frame", { BackgroundColor3 = C(34, 42, 92), Size = UDim2.new(1, 0, 0, 56), LayoutOrder = order }, setBody)
		UI.round(f, 12)
		UI.text(f, { Text = label, Size = UDim2.new(0.45, 0, 1, -16), Position = UDim2.fromOffset(14, 8), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 20 })
		return f
	end
	-- graphics
	local q = rowFrame(1, "Graphics")
	local qRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.55, -10, 1, -12), Position = UDim2.new(0.45, 0, 0, 6) }, q)
	UI.list(qRow, 6, true)
	for i, n in { "Low", "Medium", "High" } do
		local b = UI.button(qRow, n, s.quality == i and UI.GREEN or C(60, 66, 110), { Size = UDim2.fromOffset(98, 42), LayoutOrder = i })
		b.MouseButton1Click:Connect(function()
			s.quality = i
			send()
			task.delay(0.2, drawSettings)
		end)
	end
	-- volumes
	for order, k in { "music", "sfx" } do
		local f = rowFrame(order + 1, k == "music" and "Music" or "Sound effects")
		local val = UI.text(f, { Text = math.floor(s[k] * 100) .. "%", Size = UDim2.fromOffset(80, 40), Position = UDim2.new(0.45, 60, 0, 8), MaxText = 20 })
		local minus = UI.button(f, "-", C(60, 66, 110), { Size = UDim2.fromOffset(50, 42), Position = UDim2.new(0.45, 0, 0, 7) })
		local plus = UI.button(f, "+", C(60, 66, 110), { Size = UDim2.fromOffset(50, 42), Position = UDim2.new(0.45, 150, 0, 7) })
		local function set(v: number)
			s[k] = math.clamp(math.floor(v * 10 + 0.5) / 10, 0, 1)
			val.Text = math.floor(s[k] * 100) .. "%"
			send()
		end
		minus.MouseButton1Click:Connect(function()
			set(s[k] - 0.1)
		end)
		plus.MouseButton1Click:Connect(function()
			set(s[k] + 0.1)
		end)
	end
	for order, k in { "numbers", "shake" } do
		local f = rowFrame(order + 3, k == "numbers" and "Damage numbers" or "Screen shake")
		local b = UI.button(f, s[k] and "On" or "Off", s[k] and UI.GREEN or C(110, 60, 70), { Size = UDim2.fromOffset(120, 42), Position = UDim2.new(0.45, 0, 0, 7) })
		b.MouseButton1Click:Connect(function()
			s[k] = not s[k]
			b.Text = s[k] and "On" or "Off"
			b.BackgroundColor3 = s[k] and UI.GREEN or C(110, 60, 70)
			send()
		end)
	end
	local save = rowFrame(6, "Your progress")
	local sb = UI.button(save, "Save now", UI.BLUE, { Size = UDim2.fromOffset(160, 42), Position = UDim2.new(0.45, 0, 0, 7) })
	sb.MouseButton1Click:Connect(function()
		local ok, msg = UI.call("save")
		if ok then
			UI.notify("Saved!", UI.GREEN)
		elseif msg then
			UI.notify(msg, UI.RED)
		end
	end)
end
UI.onOpen("Settings", drawSettings)

----------------------------------------------------------------------------------------------------
-- Profile
----------------------------------------------------------------------------------------------------
local _prf, profBody = UI.panel(gui, "Profile", "👤  Profile", C(255, 150, 80), Vector2.new(700, 560))
local function drawProfile()
	for _, c in profBody:GetChildren() do
		c:Destroy()
	end
	local p = UI.profile
	if not p then
		return
	end
	local head = new("ImageLabel", { BackgroundColor3 = UI.DEEP, Size = UDim2.fromOffset(100, 100) }, profBody)
	UI.circle(head)
	task.spawn(function()
		local ok, img = pcall(Players.GetUserThumbnailAsync, Players, me.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		if ok then
			head.Image = img
		end
	end)
	UI.text(profBody, { Text = me.DisplayName, Size = UDim2.new(1, -120, 0, 40), Position = UDim2.fromOffset(120, 10), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 34 })
	local owned = 0
	for _ in p.owned do
		owned += 1
	end
	local evo = 0
	for _ in p.evo do
		evo += 1
	end
	UI.text(profBody, { Text = ("@%s · %d/%d heroes · %d evolved"):format(me.Name, owned, #Config.Heroes, evo), Size = UDim2.new(1, -120, 0, 24), Position = UDim2.fromOffset(120, 54), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 18, TextColor3 = C(200, 210, 255) })
	local grid = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -120), Position = UDim2.fromOffset(0, 120) }, profBody)
	UI.grid(grid, Vector2.new(205, 70), 10)
	local st = p.stats
	local cleared = 0
	for _, c in p.cleared do
		if c.story then
			cleared += 1
		end
	end
	for i, kv in {
		{ "Battles", st.games },
		{ "Wins", st.wins },
		{ "Waves survived", st.waves },
		{ "Enemies defeated", st.kills },
		{ "Bosses beaten", st.bosses },
		{ "Ultimates used", st.ults },
		{ "Upgrades bought", st.upgrades },
		{ "Heroes summoned", st.summons },
		{ "Chapters cleared", cleared .. "/" .. #Config.Chapters },
	} do
		local f = new("Frame", { BackgroundColor3 = C(34, 42, 92), LayoutOrder = i }, grid)
		UI.round(f, 12)
		UI.text(f, { Text = kv[1], Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 6), MaxText = 16, TextColor3 = C(190, 200, 240) })
		UI.text(f, { Text = type(kv[2]) == "number" and UI.fmt(kv[2]) or tostring(kv[2]), Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 28), MaxText = 30, TextColor3 = UI.GOLD })
	end
end
UI.onOpen("Profile", drawProfile)

----------------------------------------------------------------------------------------------------
-- keep things fresh when the profile changes
----------------------------------------------------------------------------------------------------
UI.onProfile(function(p: any)
	for k, l in curLabels do
		l.Text = UI.fmt(p[k] or 0)
	end
	local v = UI.view
	if not badges["Daily"] then
		return
	end
	badges["Daily"].Visible = v and v.loginReady == true or false
	local questReady = false
	for _, q in (v and v.quests or {}) do
		if q.p >= q.n and not q.done then
			questReady = true
		end
	end
	for _, a in Config.ACHIEVEMENTS do
		local need = a.tiers[(p.ach[a.k] or 0) + 1]
		if need and (p.stats[a.k] or 0) >= need then
			questReady = true
		end
	end
	badges["Quests"].Visible = questReady
	if UI.isOpen("Daily") then
		drawDaily()
	elseif UI.isOpen("Quests") then
		drawQuests()
	elseif UI.isOpen("Profile") then
		drawProfile()
	elseif UI.isOpen("Play") then
		drawChapters()
		drawRight()
	end
end)

function Menus.setLobbyVisible(on: boolean)
	topBar.Visible = on
	side.Visible = on
	if not on then
		UI.closeAll()
	end
end

function Menus.init()
	sideButton(1, "⚔️", "Play", C(230, 70, 80), function()
		UI.open("Play")
	end)
	sideButton(2, "🦸", "Heroes", C(70, 120, 230), function()
		UI.open("Heroes")
	end)
	sideButton(3, "🌀", "Summon", C(160, 80, 235), function()
		UI.open("Summon")
	end)
	sideButton(4, "🎁", "Daily", C(230, 170, 40), function()
		UI.open("Daily")
	end)
	sideButton(5, "📜", "Quests", C(60, 180, 110), function()
		UI.open("Quests")
	end)
	sideButton(6, "🔑", "Codes", C(70, 140, 230), function()
		UI.open("Codes")
	end)
	sideButton(7, "👤", "Profile", C(230, 130, 60), function()
		UI.open("Profile")
	end)
	sideButton(8, "⚙️", "Settings", C(110, 120, 150), function()
		UI.open("Settings")
	end)
end

return Menus
