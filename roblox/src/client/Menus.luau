-- The other lobby menus: Hero Pass, daily login, codes, leaderboards and trading.
local Players = game:GetService("Players")
local UI = require(script.Parent.UI)
local Config = UI.Config
local new, C = UI.new, UI.C

local Menus = {}

local function rewardText(r: { [string]: any }): string
	local parts = {}
	if r.gems then table.insert(parts, "💎" .. UI.fmt(r.gems)) end
	if r.dust then table.insert(parts, "✨" .. r.dust) end
	if r.shards then table.insert(parts, "💠" .. r.shards) end
	if r.tickets then table.insert(parts, "🎟️" .. r.tickets) end
	if r.web then table.insert(parts, "🕸️" .. r.web) end
	return table.concat(parts, "\n")
end

local function clear(f: Instance)
	for _, c in f:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
end

------------------------------------------------------------------ HERO PASS
do
	local frame, body = UI.panel("Pass", "🎫 HERO PASS", C(255, 80, 200), Vector2.new(1100, 560))
	local head = new("Frame", { BackgroundColor3 = UI.DEEP, BackgroundTransparency = 0.2, Size = UDim2.new(1, 0, 0, 120) }, body)
	UI.round(head, 14)
	local heroBox = new("Frame", { BackgroundColor3 = Config.Rarities[7].color, Size = UDim2.fromOffset(100, 110), Position = UDim2.fromOffset(6, 5) }, head)
	UI.round(heroBox, 12)
	UI.gradient(heroBox, C(255, 140, 230), C(40, 10, 50), 90)
	UI.heroView(heroBox, Config.PASS_HERO, { spin = 0.8 })
	local tierText = UI.text(head, { Text = "", Size = UDim2.new(0.5, 0, 0, 36), Position = UDim2.fromOffset(120, 8), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 30 })
	UI.text(head, {
		Text = ("Reach tier 50 for the EXCLUSIVE hero %s! Pass XP: +20 per wave, +100 per win."):format(Config.HeroById[Config.PASS_HERO].name),
		Size = UDim2.new(1, -330, 0, 22),
		Position = UDim2.fromOffset(120, 46),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C(255, 190, 240),
		MaxText = 16,
	})
	local barBg = new("Frame", { BackgroundColor3 = C(50, 20, 60), Size = UDim2.new(1, -330, 0, 26), Position = UDim2.fromOffset(120, 80) }, head)
	UI.round(barBg, 10)
	local barFill = new("Frame", { BackgroundColor3 = C(255, 80, 200), Size = UDim2.fromScale(0, 1) }, barBg)
	UI.round(barFill, 10)
	local barText = UI.text(barBg, { Text = "", Size = UDim2.new(1, 0, 1, -4), Position = UDim2.fromOffset(0, 2), MaxText = 16 })
	local claimAll = UI.button(head, "Claim all", UI.GREEN, { Size = UDim2.fromOffset(180, 54), Position = UDim2.new(1, -196, 0.5, -27) })

	local strip = new("ScrollingFrame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 132),
		Size = UDim2.new(1, 0, 1, -132),
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 10,
		BorderSizePixel = 0,
	}, body)
	UI.list(strip, 10, true)
	new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, strip)

	local function draw()
		local p = UI.profile
		if not p then return end
		local xp = p.pass.xp or 0
		local tier = math.min(Config.PASS_MAX, math.floor(xp / Config.PASS_XP))
		tierText.Text = ("Tier %d / %d"):format(tier, Config.PASS_MAX)
		local into = tier >= Config.PASS_MAX and Config.PASS_XP or xp % Config.PASS_XP
		barFill.Size = UDim2.fromScale(into / Config.PASS_XP, 1)
		barText.Text = tier >= Config.PASS_MAX and "PASS COMPLETE!" or ("%d / %d XP to tier %d"):format(into, Config.PASS_XP, tier + 1)
		clear(strip)
		local unclaimed = 0
		local firstOpen: GuiObject? = nil
		for i = 1, Config.PASS_MAX do
			local r = Config.passReward(i)
			local got = p.pass.cl[tostring(i)] == true
			local reached = i <= tier
			if reached and not got then unclaimed += 1 end
			local big = r.hero ~= nil or r.tickets ~= nil
			local col = r.hero and Config.Rarities[7].color or (r.tickets and Config.Rarities[5].color or (r.shards and C(120, 220, 255) or C(90, 110, 190)))
			local card = new("Frame", { BackgroundColor3 = UI.DEEP, Size = UDim2.new(0, big and 150 or 118, 1, -20), LayoutOrder = i }, strip)
			UI.round(card, 14)
			UI.stroke(card, reached and col or C(60, 66, 100), reached and 3 or 2)
			if reached then UI.gradient(card, col:Lerp(Color3.new(0, 0, 0), 0.35), C(14, 16, 36), 90) end
			UI.text(card, { Text = "TIER " .. i, Size = UDim2.new(1, -10, 0, 26), Position = UDim2.fromOffset(5, 6), TextColor3 = reached and Color3.new(1, 1, 1) or C(130, 140, 170), MaxText = 20 })
			if r.hero then
				local v = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0.5, 0), Position = UDim2.fromOffset(0, 32) }, card)
				UI.heroView(v, r.hero, { spin = 1 })
				UI.text(card, { Text = Config.HeroById[r.hero].name .. "\n+ 💎" .. r.gems, Size = UDim2.new(1, -10, 0, 50), Position = UDim2.new(0, 5, 0.5, 34), TextColor3 = col, MaxText = 18 })
			else
				UI.text(card, { Text = rewardText(r), Size = UDim2.new(1, -14, 0.5, 0), Position = UDim2.new(0, 7, 0, 40), MaxText = 28 })
			end
			local btn = UI.button(card, got and "✓ Claimed" or (reached and "Claim" or "🔒"), got and C(70, 80, 110) or (reached and UI.GREEN or C(60, 66, 100)), { Size = UDim2.new(1, -16, 0, 40), Position = UDim2.new(0, 8, 1, -48) })
			UI.setEnabled(btn, reached and not got)
			btn.MouseButton1Click:Connect(function()
				if not btn.Active then return end
				UI.reply(UI.R.ClaimPass:InvokeServer(i))
			end)
			if reached and not got and not firstOpen then firstOpen = card end
		end
		UI.setEnabled(claimAll, unclaimed > 0)
		claimAll.Text = unclaimed > 0 and ("Claim all (%d)"):format(unclaimed) or "All claimed"
		task.defer(function()
			local at = math.max(0, tier - 2) * 128
			strip.CanvasPosition = Vector2.new(at, 0)
		end)
	end
	claimAll.MouseButton1Click:Connect(function()
		local p = UI.profile
		if not (p and claimAll.Active) then return end
		local tier = math.min(Config.PASS_MAX, math.floor(p.pass.xp / Config.PASS_XP))
		local n = 0
		for i = 1, tier do
			if not p.pass.cl[tostring(i)] then
				local res = UI.R.ClaimPass:InvokeServer(i)
				if res and res.ok then n += 1 end
				if res and res.hero then UI.notify("🎉 " .. Config.HeroById[res.hero].name .. " joined your heroes!", UI.GREEN) end
			end
		end
		UI.notify(("Claimed %d tiers!"):format(n), UI.GREEN)
	end)
	UI.onOpen("Pass", draw)
	UI.onProfile(function()
		if frame.Visible then draw() end
	end)
end

------------------------------------------------------------------ DAILY LOGIN
do
	local frame, body = UI.panel("Daily", "🎁 DAILY REWARDS", C(255, 170, 40), Vector2.new(900, 420))
	UI.text(body, { Text = "Come back every day! Miss a day and you start again at Day 1.", Size = UDim2.new(1, 0, 0, 24), TextColor3 = C(255, 220, 160), MaxText = 18 })
	local row = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -110) }, body)
	UI.list(row, 8, true, Enum.HorizontalAlignment.Center)
	local claim = UI.button(body, "Claim", UI.GREEN, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(260, 58) })
	local function draw()
		local p = UI.profile
		if not p then return end
		clear(row)
		local day, ready = p.loginDay or 1, p.loginReady
		for i, r in Config.LOGIN do
			local done = i < day or (i == day and not ready)
			local today = i == day and ready
			local card = new("Frame", { BackgroundColor3 = today and C(255, 170, 40) or UI.DEEP, Size = UDim2.new(1 / 7, -8, 1, 0), LayoutOrder = i }, row)
			UI.round(card, 14)
			UI.stroke(card, today and Color3.new(1, 1, 1) or (done and UI.GREEN or C(70, 80, 120)), today and 4 or 2)
			if today then UI.gradient(card, C(255, 220, 120), C(200, 100, 20), 90) end
			UI.text(card, { Text = "DAY " .. i, Size = UDim2.new(1, -8, 0, 28), Position = UDim2.fromOffset(4, 8), MaxText = 22 })
			UI.text(card, { Text = rewardText(r), Size = UDim2.new(1, -10, 0.5, 0), Position = UDim2.new(0, 5, 0.25, 0), MaxText = 26 })
			if done then UI.text(card, { Text = "✓", TextColor3 = UI.GREEN, Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 1, -46) }) end
			if r.tickets then
				local b = new("Frame", { BackgroundColor3 = Config.Rarities[5].color, Size = UDim2.new(1, -10, 0, 20), Position = UDim2.new(0, 5, 1, -26) }, card)
				UI.round(b, 6)
				UI.text(b, { Text = "BIG PRIZE", MaxText = 14 })
			end
		end
		UI.setEnabled(claim, ready == true)
		claim.Text = ready and ("Claim Day %d"):format(day) or "Come back tomorrow!"
	end
	claim.MouseButton1Click:Connect(function()
		if not claim.Active then return end
		UI.reply(UI.R.ClaimLogin:InvokeServer())
	end)
	UI.onOpen("Daily", draw)
	UI.onProfile(function()
		if frame.Visible then draw() end
	end)
end

------------------------------------------------------------------ CODES
do
	local _, body = UI.panel("Codes", "🔑 CODES", C(60, 220, 180), Vector2.new(560, 300))
	UI.text(body, { Text = "Type a code and press Redeem", Size = UDim2.new(1, 0, 0, 26), TextColor3 = C(180, 255, 230), MaxText = 20 })
	local box = new("TextBox", {
		PlaceholderText = "ENTER CODE",
		Text = "",
		ClearTextOnFocus = false,
		Font = UI.FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		PlaceholderColor3 = C(120, 140, 160),
		BackgroundColor3 = UI.DEEP,
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 0, 60),
	}, body)
	UI.round(box, 12)
	UI.stroke(box, C(60, 220, 180), 3)
	UI.pad(box, 10)
	local go = UI.button(body, "Redeem", UI.GREEN, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 116), Size = UDim2.fromOffset(240, 54) })
	local function redeem()
		local code = box.Text
		if code == "" then return end
		if UI.reply(UI.R.Redeem:InvokeServer(code)) then box.Text = "" end
	end
	go.MouseButton1Click:Connect(redeem)
	box.FocusLost:Connect(function(enter)
		if enter then redeem() end
	end)
end

------------------------------------------------------------------ LEADERBOARDS
do
	local frame, body = UI.panel("Ranks", "🏆 LEADERBOARDS", C(255, 200, 60), Vector2.new(640, 600))
	local which = 1
	local KEYS = { "wins", "endless", "devs" }
	local SUFFIX = { "wins", "waves", "wins" }
	local list = new("ScrollingFrame", {
		BackgroundColor3 = UI.DEEP,
		BackgroundTransparency = 0.2,
		Position = UDim2.fromOffset(0, 50),
		Size = UDim2.new(1, 0, 1, -90),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 6,
		BorderSizePixel = 0,
	}, body)
	UI.round(list, 12)
	UI.list(list, 4)
	UI.pad(list, 8)
	local mine = UI.text(body, { Text = "", Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 1, -32), TextColor3 = C(200, 220, 255), MaxText = 20 })
	local data = nil
	local function draw()
		clear(list)
		local rows = data and data[KEYS[which]] or {}
		if which == 3 then
			UI.text(list, { Text = "🛠️ The people who make Brick Heroes. Devs don't count on the main boards.", Size = UDim2.new(1, 0, 0, 22), TextColor3 = C(255, 160, 230), MaxText = 15, LayoutOrder = 0 })
		end
		local medals = { "🥇", "🥈", "🥉" }
		for i, r in rows do
			local me = r.uid == UI.me.UserId
			local f = new("Frame", { BackgroundColor3 = me and C(50, 120, 70) or (i % 2 == 0 and C(34, 40, 80) or C(26, 30, 64)), Size = UDim2.new(1, 0, 0, 40), LayoutOrder = i }, list)
			UI.round(f, 8)
			UI.text(f, { Text = medals[i] or ("#" .. i), Size = UDim2.new(0, 50, 1, -8), Position = UDim2.fromOffset(6, 4), MaxText = 22 })
			UI.text(f, { Text = r.name, Size = UDim2.new(1, -200, 1, -10), Position = UDim2.fromOffset(62, 5), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = i <= 3 and UI.GOLD or Color3.new(1, 1, 1), MaxText = 20 })
			UI.text(f, { Text = ("%s %s"):format(UI.fmt(r.value), SUFFIX[which]), Size = UDim2.new(0, 130, 1, -10), Position = UDim2.new(1, -140, 0, 5), TextXAlignment = Enum.TextXAlignment.Right, MaxText = 20 })
		end
		if #rows == 0 then UI.text(list, { Text = "No scores yet. Win a battle to get on the board!", Size = UDim2.new(1, 0, 0, 30), TextColor3 = C(180, 190, 220), MaxText = 18, LayoutOrder = 1 }) end
		local p = UI.profile
		if p then mine.Text = ("You: %d wins · Endless best wave %d%s"):format(p.wins or 0, p.endless or 0, p.dev and " · 🛠️ DEV" or "") end
	end
	UI.tabs(body, { "🏆 Most Wins", "♾️ Endless", "🛠️ Devs" }, C(255, 170, 40), function(i)
		which = i
		draw()
	end)
	UI.onOpen("Ranks", function()
		data = UI.R.Leaderboard:InvokeServer()
		if frame.Visible then draw() end
	end)
end

------------------------------------------------------------------ TRADING
do
	local frame, body = UI.panel("Trade", "🤝 TRADING", C(255, 200, 60), Vector2.new(1100, 640))
	local state: any = nil

	-- view 1: pick a player
	local pick = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, body)
	UI.text(pick, { Text = "Pick a player to send a trade request. They'll get a pop-up to accept.", Size = UDim2.new(1, 0, 0, 26), TextColor3 = C(255, 230, 160), MaxText = 18 })
	local plist = new("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 6, BorderSizePixel = 0 }, pick)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(250, 70), CellPadding = UDim2.fromOffset(10, 10) }, plist)

	local function drawPlayers()
		clear(plist)
		local any = false
		for _, plr in Players:GetPlayers() do
			if plr ~= UI.me then
				any = true
				local f = new("Frame", { BackgroundColor3 = UI.DEEP }, plist)
				UI.round(f, 12)
				UI.stroke(f, C(255, 200, 60), 2)
				local img = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(7, 7) }, f)
				UI.circle(img)
				task.spawn(function()
					local ok, url = pcall(function()
						return Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
					end)
					if ok then img.Image = url end
				end)
				UI.text(f, { Text = plr.DisplayName, Size = UDim2.new(1, -170, 0, 30), Position = UDim2.fromOffset(70, 20), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 20 })
				local b = UI.button(f, "Request", UI.GREEN, { Size = UDim2.fromOffset(96, 44), Position = UDim2.new(1, -104, 0, 13) })
				b.MouseButton1Click:Connect(function()
					UI.reply(UI.R.TradeRequest:InvokeServer(plr))
				end)
			end
		end
		if not any then UI.text(plist, { Text = "Nobody else is here yet. Invite a friend!", TextColor3 = C(180, 190, 220), MaxText = 18 }) end
	end

	-- view 2: the trade itself
	local deal = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, body)
	local function side(x: number, title: string, color: Color3): (Frame, TextLabel, Frame)
		local f = new("Frame", { BackgroundColor3 = UI.DEEP, BackgroundTransparency = 0.15, Position = UDim2.new(x, x > 0 and 6 or 0, 0, 0), Size = UDim2.new(0.5, -6, 0, 200) }, deal)
		UI.round(f, 14)
		local s = UI.stroke(f, color, 3)
		local t = UI.text(f, { Text = title, Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 6), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color, MaxText = 20 })
		local slots = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 1, -46) }, f)
		new("UIGridLayout", { CellSize = UDim2.fromOffset(80, 100), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, slots)
		f:SetAttribute("x", 0)
		s.Name = "Edge"
		return f, t, slots
	end
	local mineF, mineT, mineSlots = side(0, "YOUR OFFER", C(120, 220, 255))
	local theirF, theirT, theirSlots = side(0.5, "THEIR OFFER", C(255, 170, 120))
	local status = UI.text(deal, { Text = "", Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 206), TextColor3 = C(255, 230, 160), MaxText = 20 })
	UI.text(deal, { Text = "Tap your heroes to add or remove them (max 6). Stars and evolutions go with the hero.", Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 236), TextColor3 = C(180, 190, 220), MaxText = 15 })
	local inv = new("ScrollingFrame", { BackgroundColor3 = UI.DEEP, BackgroundTransparency = 0.3, Position = UDim2.fromOffset(0, 260), Size = UDim2.new(1, 0, 1, -330), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 6, BorderSizePixel = 0 }, deal)
	UI.round(inv, 12)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(86, 110), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, inv)
	UI.pad(inv, 6)
	local btns = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -62), Size = UDim2.new(1, 0, 0, 58) }, deal)
	UI.list(btns, 14, true, Enum.HorizontalAlignment.Center)
	local readyBtn = UI.button(btns, "Ready", UI.GREEN, { Size = UDim2.fromOffset(260, 54), LayoutOrder = 1 })
	local cancelBtn = UI.button(btns, "Cancel trade", UI.RED, { Size = UDim2.fromOffset(200, 54), LayoutOrder = 2 })

	local function offerIds(): { string }
		local out = {}
		for _, e in state and state.mine or {} do
			table.insert(out, e.id)
		end
		return out
	end

	local function drawDeal()
		local p = UI.profile
		if not (state and p) then return end
		mineT.Text = ("YOUR OFFER%s"):format(state.stage == "confirm" and (state.myConfirm and "  ✅ CONFIRMED" or "") or (state.myReady and "  ✅ READY" or ""))
		theirT.Text = ("%s'S OFFER%s"):format(string.upper(state.with), state.stage == "confirm" and (state.theirConfirm and "  ✅ CONFIRMED" or "") or (state.theirReady and "  ✅ READY" or ""))
		mineF.Edge.Color = (state.myReady or state.myConfirm) and UI.GREEN or C(120, 220, 255)
		theirF.Edge.Color = (state.theirReady or state.theirConfirm) and UI.GREEN or C(255, 170, 120)
		for _, pair in { { mineSlots, state.mine }, { theirSlots, state.theirs } } do
			clear(pair[1])
			for i, e in pair[2] do
				local card = UI.heroCard(pair[1], e.id, { size = UDim2.fromOffset(80, 100), order = i, stars = e.stars, evo = e.evo, noClass = true })
				if pair[1] == mineSlots and state.stage == "offer" then
					card.MouseButton1Click:Connect(function()
						local ids = offerIds()
						table.remove(ids, i)
						UI.R.TradeOffer:InvokeServer(ids)
					end)
				end
			end
		end
		if state.stage == "confirm" then
			status.Text = "⚠️ Check both offers carefully, then press CONFIRM. Trades can't be undone!"
			readyBtn.Text = state.myConfirm and "Waiting for them…" or "CONFIRM TRADE"
			readyBtn.BackgroundColor3 = C(255, 150, 40)
		else
			status.Text = (state.myReady and state.theirReady) and "Both ready!" or "Add heroes, then both press Ready."
			readyBtn.Text = state.myReady and "Not ready" or "Ready"
			readyBtn.BackgroundColor3 = state.myReady and C(150, 150, 60) or UI.GREEN
		end
		-- my tradeable heroes
		clear(inv)
		local list = {}
		for id in p.owned do
			local h = Config.HeroById[id]
			if h and Config.tradeable(h) then table.insert(list, h) end
		end
		table.sort(list, function(a, b)
			if a.rarity ~= b.rarity then return a.rarity > b.rarity end
			return a.name < b.name
		end)
		local offered = offerIds()
		for i, h in list do
			local on = table.find(offered, h.id) ~= nil
			local card = UI.heroCard(inv, h.id, { size = UDim2.fromOffset(86, 110), order = i, stars = p.owned[h.id], evo = p.evo[h.id], selected = on, badge = on and "✓" or nil, noClass = true })
			card.MouseButton1Click:Connect(function()
				if state.stage ~= "offer" then return UI.notify("Press Cancel to change the offer") end
				local ids = offerIds()
				local at = table.find(ids, h.id)
				if at then
					table.remove(ids, at)
				else
					if #ids >= 6 then return UI.notify("Max 6 heroes per trade") end
					table.insert(ids, h.id)
				end
				UI.R.TradeOffer:InvokeServer(ids)
			end)
		end
	end

	readyBtn.MouseButton1Click:Connect(function()
		if not state then return end
		if state.stage == "confirm" then
			UI.R.TradeReady:InvokeServer(not state.myConfirm)
		else
			UI.R.TradeReady:InvokeServer(not state.myReady)
		end
	end)
	cancelBtn.MouseButton1Click:Connect(function()
		UI.R.TradeCancel:InvokeServer()
	end)

	local function showView()
		pick.Visible = state == nil
		deal.Visible = state ~= nil
		if state then
			drawDeal()
		else
			drawPlayers()
		end
	end
	UI.onOpen("Trade", showView)
	UI.onProfile(function()
		if frame.Visible and state then drawDeal() end
	end)
	Players.PlayerAdded:Connect(function()
		if frame.Visible and not state then drawPlayers() end
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(function()
			if frame.Visible and not state then drawPlayers() end
		end)
	end)

	-- incoming request pop-up
	local popup = new("Frame", { BackgroundColor3 = UI.NAVY, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 120), Size = UDim2.fromOffset(330, 130), Visible = false, ZIndex = 45 }, UI.top)
	UI.round(popup, 16)
	UI.stroke(popup, UI.GOLD, 3)
	local popText = UI.text(popup, { Text = "", Size = UDim2.new(1, -20, 0, 50), Position = UDim2.fromOffset(10, 8), ZIndex = 46, MaxText = 22 })
	local yes = UI.button(popup, "Accept", UI.GREEN, { Size = UDim2.new(0.5, -15, 0, 48), Position = UDim2.new(0, 10, 1, -58), ZIndex = 46 })
	local no = UI.button(popup, "Decline", UI.RED, { Size = UDim2.new(0.5, -15, 0, 48), Position = UDim2.new(0.5, 5, 1, -58), ZIndex = 46 })
	local fromPlr: Player? = nil
	local reqId = 0
	yes.MouseButton1Click:Connect(function()
		popup.Visible = false
		if fromPlr then UI.reply(UI.R.TradeAnswer:InvokeServer(fromPlr, true)) end
	end)
	no.MouseButton1Click:Connect(function()
		popup.Visible = false
		if fromPlr then UI.R.TradeAnswer:InvokeServer(fromPlr, false) end
	end)

	UI.R.Trade.OnClientEvent:Connect(function(kind, payload)
		if kind == "request" then
			fromPlr = payload.from
			popText.Text = ("🤝 %s wants to trade!"):format(payload.name)
			popup.Visible = true
			UI.pop(popup, 0.5)
			reqId += 1
			local my = reqId
			task.delay(30, function()
				if reqId == my then popup.Visible = false end
			end)
		elseif kind == "state" then
			local first = state == nil
			state = payload
			if first or not frame.Visible then UI.open("Trade") end
			showView()
		elseif kind == "closed" then
			state = nil
			UI.notify(tostring(payload))
			if frame.Visible then showView() end
		end
	end)
end

function Menus.open(name: string)
	UI.open(name)
end

return Menus
