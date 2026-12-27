-- The bag: every hero you own (and the ones still to find), your team of 6, team bonuses,
-- and a detail page for each hero with stats, passive, Ultimate, evolution and Hero Dust.
local UI = require(script.Parent.UI)
local Config = UI.Config
local new, C = UI.new, UI.C

local Bag = {}

local frame, body = UI.panel("Bag", "🎒 YOUR HEROES", C(70, 130, 240), Vector2.new(1100, 660))

------------------------------------------------------------------ layout
local leftCol = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.6, -6, 1, 0) }, body)
local rightCol = new("Frame", { BackgroundColor3 = UI.DEEP, BackgroundTransparency = 0.15, Position = UDim2.new(0.6, 6, 0, 0), Size = UDim2.new(0.4, -6, 1, 0) }, body)
UI.round(rightCol, 16)
UI.stroke(rightCol, C(80, 100, 170), 2)

-- team row
local teamBox = new("Frame", { BackgroundColor3 = UI.DEEP, BackgroundTransparency = 0.15, Size = UDim2.new(1, 0, 0, 150) }, leftCol)
UI.round(teamBox, 14)
UI.stroke(teamBox, C(120, 255, 150), 2)
UI.text(teamBox, { Text = "⚔️ BATTLE TEAM", Size = UDim2.new(0.5, 0, 0, 22), Position = UDim2.fromOffset(10, 4), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(150, 255, 170), MaxText = 20 })
local teamHint = UI.text(teamBox, { Text = "Tap a hero, then 'Add to Team'", Size = UDim2.new(0.5, -14, 0, 18), Position = UDim2.new(0.5, 0, 0, 6), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C(170, 180, 210), MaxText = 15 })
local teamSlots = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 96), Position = UDim2.fromOffset(8, 28) }, teamBox)
UI.list(teamSlots, 6, true)
local synergy = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 22), Position = UDim2.new(0, 8, 1, -24) }, teamBox)
UI.list(synergy, 6, true)

-- filters
local filters = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 158), Size = UDim2.new(1, 0, 0, 78) }, leftCol)
local search = new("TextBox", {
	PlaceholderText = "🔍 Search heroes…",
	Text = "",
	ClearTextOnFocus = false,
	Font = UI.FONT,
	TextSize = 18,
	TextColor3 = Color3.new(1, 1, 1),
	PlaceholderColor3 = C(150, 160, 190),
	BackgroundColor3 = UI.DEEP,
	Size = UDim2.new(0.38, 0, 0, 34),
	TextXAlignment = Enum.TextXAlignment.Left,
}, filters)
UI.round(search, 10)
UI.stroke(search, C(80, 100, 170), 2)
new("UIPadding", { PaddingLeft = UDim.new(0, 10) }, search)
local classBtn = UI.button(filters, "All classes", C(60, 70, 120), { Size = UDim2.new(0.2, 0, 0, 34), Position = UDim2.new(0.39, 0, 0, 0) })
local sortBtn = UI.button(filters, "Sort: Rarity", C(60, 70, 120), { Size = UDim2.new(0.2, 0, 0, 34), Position = UDim2.new(0.6, 0, 0, 0) })
local ownedBtn = UI.button(filters, "Owned", C(60, 70, 120), { Size = UDim2.new(0.19, 0, 0, 34), Position = UDim2.new(0.81, 0, 0, 0) })
local chips = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 32) }, filters)
UI.list(chips, 5, true)

local grid = new("ScrollingFrame", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, 240),
	Size = UDim2.new(1, 0, 1, -270),
	ScrollBarThickness = 8,
	ScrollBarImageColor3 = C(120, 140, 220),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	BorderSizePixel = 0,
}, leftCol)
new("UIGridLayout", { CellSize = UDim2.fromOffset(104, 134), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }, grid)
local countText = UI.text(leftCol, { Text = "", Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -24), TextColor3 = C(190, 200, 230), MaxText = 18 })

------------------------------------------------------------------ state
local rarityFilter = 0 -- 0 = all
local classFilter = 0
local sortMode = 1
local ownedOnly = false
local selected: string? = nil
local SORTS = { "Rarity", "Stars", "Name", "Class" }

local chipBtns = {}
do
	local function chip(i: number, label: string, col: Color3)
		local b = UI.button(chips, label, col, { Size = UDim2.fromOffset(i == 0 and 46 or 70, 30), LayoutOrder = i })
		b.BackgroundTransparency = 0.5
		chipBtns[i] = b
		b.MouseButton1Click:Connect(function()
			rarityFilter = i
			Bag.redraw()
		end)
	end
	chip(0, "All", C(90, 100, 140))
	for r = 1, 8 do
		chip(r, Config.Rarities[r].name:sub(1, 1) .. Config.Rarities[r].name:sub(2):lower():sub(1, 5), Config.Rarities[r].color)
	end
end

local function rankOf(h: any): number
	-- LIMITED and EXCLUSIVE sort with the top rarities
	if h.rarity == Config.LIMITED then return 5.5 end
	if h.rarity == Config.EXCLUSIVE then return 7 end
	return h.rarity
end

------------------------------------------------------------------ cards (cached so redraws are quick)
local cache: { [string]: { card: TextButton, sig: string } } = {}

local function cardFor(h: any, order: number): TextButton
	local p = UI.profile
	local owned = p.owned[h.id]
	local inTeam = table.find(p.team, h.id) ~= nil
	local sig = ("%s|%s|%s|%s"):format(tostring(owned), tostring(inTeam), tostring(p.evo[h.id]), tostring(selected == h.id))
	local c = cache[h.id]
	if c and c.sig == sig then
		c.card.LayoutOrder = order
		c.card.Visible = true
		return c.card
	end
	if c then c.card:Destroy() end
	local card = UI.heroCard(grid, h.id, {
		size = UDim2.fromOffset(104, 134),
		order = order,
		locked = not owned,
		stars = owned,
		evo = p.evo[h.id],
		selected = selected == h.id,
		badge = inTeam and "⚔️" or nil,
	})
	card.MouseButton1Click:Connect(function()
		Bag.select(h.id)
	end)
	cache[h.id] = { card = card, sig = sig }
	return card
end

function Bag.redraw()
	local p = UI.profile
	if not p then return end
	for i, b in chipBtns do
		b.BackgroundTransparency = i == rarityFilter and 0 or 0.55
	end
	classBtn.Text = classFilter == 0 and "All classes" or (Config.Classes[Config.CLASS_ORDER[classFilter]].icon .. " " .. Config.Classes[Config.CLASS_ORDER[classFilter]].label)
	sortBtn.Text = "Sort: " .. SORTS[sortMode]
	ownedBtn.Text = ownedOnly and "✓ Owned" or "Owned"
	ownedBtn.BackgroundColor3 = ownedOnly and UI.GREEN or C(60, 70, 120)
	local q = string.lower(search.Text)
	local list = {}
	local ownedCount = 0
	for _, h in Config.Heroes do
		if p.owned[h.id] then ownedCount += 1 end
		local ok = true
		if rarityFilter > 0 and h.rarity ~= rarityFilter then ok = false end
		if classFilter > 0 and h.class ~= Config.CLASS_ORDER[classFilter] then ok = false end
		if ownedOnly and not p.owned[h.id] then ok = false end
		if q ~= "" and not string.find(string.lower(h.name), q, 1, true) then ok = false end
		if ok then table.insert(list, h) end
	end
	table.sort(list, function(a, b)
		local oa, ob = p.owned[a.id] and 1 or 0, p.owned[b.id] and 1 or 0
		if oa ~= ob then return oa > ob end
		if sortMode == 2 and (p.owned[a.id] or 0) ~= (p.owned[b.id] or 0) then return (p.owned[a.id] or 0) > (p.owned[b.id] or 0) end
		if sortMode == 3 then return a.name < b.name end
		if sortMode == 4 and a.class ~= b.class then return (table.find(Config.CLASS_ORDER, a.class) or 0) < (table.find(Config.CLASS_ORDER, b.class) or 0) end
		if rankOf(a) ~= rankOf(b) then return rankOf(a) > rankOf(b) end
		return a.name < b.name
	end)
	local shown = {}
	for i, h in list do
		cardFor(h, i)
		shown[h.id] = true
	end
	for id, c in cache do
		if not shown[id] then c.card.Visible = false end
	end
	countText.Text = ("Collection: %d / %d heroes   ·   ✨ %s Dust   💠 %d Shards"):format(ownedCount, #Config.Heroes, UI.fmt(p.dust or 0), p.shards or 0)
	-- team slots
	for _, c in teamSlots:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	for i = 1, Config.TEAM_SIZE do
		local id = p.team[i]
		if id then
			local card = UI.heroCard(teamSlots, id, { size = UDim2.fromOffset(78, 96), order = i, stars = p.owned[id], evo = p.evo[id], noClass = true })
			card.MouseButton1Click:Connect(function()
				Bag.select(id)
			end)
		else
			local e = new("Frame", { BackgroundColor3 = C(36, 42, 80), Size = UDim2.fromOffset(78, 96), LayoutOrder = i }, teamSlots)
			UI.round(e, 12)
			UI.stroke(e, C(70, 80, 130), 2)
			UI.text(e, { Text = "+", TextColor3 = C(110, 120, 170), Size = UDim2.fromScale(0.5, 0.5), Position = UDim2.fromScale(0.25, 0.25) })
		end
	end
	teamHint.Text = ("%d/%d heroes · tap one, then 'Add to Team'"):format(#p.team, Config.TEAM_SIZE)
	-- team bonuses
	for _, c in synergy:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	local counts = Config.teamCounts(p.team)
	for team, n in counts do
		local t = Config.Teams[team]
		if t and n >= 2 then
			local on = n >= 3 or (t.k == "pair" and n >= 2)
			local pill = new("Frame", { BackgroundColor3 = on and C(40, 140, 80) or C(60, 70, 110), Size = UDim2.fromOffset(on and 240 or 130, 22) }, synergy)
			UI.round(pill, 11)
			UI.text(pill, {
				Text = ("%s %d · +%d%% dmg%s"):format(t.icon, n, math.floor((Config.TEAM_DMG[math.min(n, #Config.TEAM_DMG)] or 0) * 100), on and (" · " .. t.perk) or ""),
				Size = UDim2.new(1, -10, 1, -4),
				Position = UDim2.fromOffset(5, 2),
				MaxText = 13,
			})
		end
	end
	if selected then Bag.detail(selected) end
end

------------------------------------------------------------------ hero detail
local detail = new("ScrollingFrame", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, -8, 1, -8),
	Position = UDim2.fromOffset(4, 4),
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	BorderSizePixel = 0,
}, rightCol)

local function section(parent: Instance, title: string, color: Color3, order: number): Frame
	local f = new("Frame", { BackgroundColor3 = color, BackgroundTransparency = 0.82, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
	UI.round(f, 10)
	UI.stroke(f, color, 1.5, 0.3)
	UI.pad(f, 8)
	UI.list(f, 4)
	UI.text(f, { Text = title, TextColor3 = color, Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 0, MaxText = 18 })
	return f
end

local function statRow(parent: Instance, icon: string, label: string, value: string, order: number)
	local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.5, -4, 0, 22), LayoutOrder = order }, parent)
	UI.text(f, { Text = icon .. " " .. label, Size = UDim2.new(0.6, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(180, 190, 220), MaxText = 15 })
	UI.text(f, { Text = value, Size = UDim2.new(0.4, 0, 1, 0), Position = UDim2.fromScale(0.6, 0), TextXAlignment = Enum.TextXAlignment.Right, MaxText = 16 })
end

function Bag.detail(id: string)
	local p = UI.profile
	local h = Config.HeroById[id]
	if not (p and h) then return end
	for _, c in detail:GetChildren() do
		if c:IsA("GuiObject") or c:IsA("UIListLayout") or c:IsA("UIPadding") then c:Destroy() end
	end
	UI.list(detail, 8)
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 10) }, detail)
	local rar = UI.rarityOf(h)
	local owned = p.owned[id]
	local evolved = p.evo[id] == true
	-- 3D view
	local view = new("Frame", { BackgroundColor3 = rar.color, Size = UDim2.new(1, 0, 0, 240), LayoutOrder = 1 }, detail)
	UI.round(view, 14)
	new("UIGradient", { Color = ColorSequence.new(rar.color:Lerp(Color3.new(1, 1, 1), 0.2), C(14, 16, 36)), Rotation = 90 }, view)
	UI.heroView(view, id, { spin = 0.6, dark = not owned, zoom = 1.1 })
	if evolved then
		local e = new("Frame", { BackgroundColor3 = C(255, 180, 20), Size = UDim2.fromOffset(100, 26), Position = UDim2.fromOffset(8, 8) }, view)
		UI.round(e, 8)
		UI.text(e, { Text = "⚡ EVOLVED", Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), MaxText = 16 })
	end
	local rn = Config.isLimited(h) and ("LIMITED (" .. Config.Rarities[Config.LIMITED_BASE[id] or 2].name .. ")") or rar.name
	local tag = new("Frame", { BackgroundColor3 = rar.color, Size = UDim2.fromOffset(150, 26), Position = UDim2.new(1, -158, 0, 8) }, view)
	UI.round(tag, 8)
	UI.text(tag, { Text = rn, Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), MaxText = 16 })
	-- name
	UI.text(detail, { Text = evolved and h.evo and h.evo.name or h.name, TextColor3 = rar.color, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 2, MaxText = 30 })
	local cls = Config.Classes[h.class]
	UI.text(detail, { Text = ("%s  ·  %s %s  ·  %s"):format(h.title or "", cls.icon, cls.label, h.team or ""), TextColor3 = C(200, 210, 240), Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 3, MaxText = 15 })
	if owned then
		UI.text(detail, { Text = UI.stars(owned) .. ("   (+%d%% damage)"):format((owned - 1) * 8), TextColor3 = C(255, 215, 70), Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 4, MaxText = 20 })
	else
		UI.text(detail, { Text = "🔒 Not found yet: summon to unlock!", TextColor3 = C(255, 150, 150), Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 4, MaxText = 20 })
	end
	-- buttons
	if owned then
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 5 }, detail)
		UI.list(row, 8, true, Enum.HorizontalAlignment.Center)
		local inTeam = table.find(p.team, id) ~= nil
		local teamBtn = UI.button(row, inTeam and "Remove from Team" or "Add to Team", inTeam and C(200, 90, 60) or UI.GREEN, { Size = UDim2.new(0.5, -4, 1, 0) })
		teamBtn.MouseButton1Click:Connect(function()
			local team = table.clone(p.team)
			local at = table.find(team, id)
			if at then
				if #team <= 1 then return UI.notify("Your team needs at least one hero") end
				table.remove(team, at)
			else
				if #team >= Config.TEAM_SIZE then return UI.notify("Team is full: remove a hero first") end
				table.insert(team, id)
			end
			local ok, msg = UI.R.SetTeam:InvokeServer(team)
			if not ok and msg then UI.notify(msg, UI.RED) end
		end)
		local craftable = not Config.isLimited(h) and h.rarity ~= Config.EXCLUSIVE and owned < 5
		local cost = Config.craftCost(h.rarity)
		local craft = UI.button(row, owned >= 5 and "MAX ★" or ("+1★  ✨%s"):format(UI.fmt(cost)), C(160, 90, 230), { Size = UDim2.new(0.5, -4, 1, 0) })
		UI.setEnabled(craft, craftable and (p.dust or 0) >= cost)
		if not craftable and owned < 5 then craft.Text = "Can't craft" end
		craft.MouseButton1Click:Connect(function()
			if not craft.Active then
				if craftable then UI.notify(("You need ✨%d Hero Dust. Duplicates give dust!"):format(cost)) end
				return
			end
			UI.reply(UI.R.Craft:InvokeServer(id))
		end)
	end
	-- stats
	local st = Config.statsAt(h, { 0, 0, 0 }, owned or 1)
	local stats = section(detail, "📊 STATS", C(120, 180, 255), 6)
	local sg = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, stats)
	new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 22), CellPadding = UDim2.fromOffset(8, 2), SortOrder = Enum.SortOrder.LayoutOrder }, sg)
	if h.class ~= "farm" and h.class ~= "support" then
		statRow(sg, "⚔️", "Damage", UI.fmt(st.dmg), 1)
		statRow(sg, "⏱️", "Attack", ("%.2fs"):format(st.rate), 3)
	end
	statRow(sg, "🎯", "Range", tostring(math.floor(st.range)), 2)
	statRow(sg, "💵", "Place cost", "$" .. Config.placeCost(h), 4)
	if st.splash then statRow(sg, "💥", "Splash", ("%.1f"):format(st.splash), 5) end
	if st.chain then statRow(sg, "🔗", "Chains", tostring(st.chain), 6) end
	if st.slow then statRow(sg, "🧊", "Slow", ("%d%%"):format(math.floor((1 - st.slow) * 100)), 7) end
	if st.income then statRow(sg, "💰", "Income", "$" .. math.floor(st.income), 8) end
	if st.buff then statRow(sg, "✚", "Boost", ("+%d%%"):format(math.floor(st.buff * 100)), 9) end
	if st.detect then statRow(sg, "👁️", "Sees hidden", "Yes", 10) end
	UI.para(stats, cls.desc, 14, C(190, 200, 225), { LayoutOrder = 2 })
	-- passive
	if h.passive then
		local ps = section(detail, "✦ PASSIVE: " .. string.upper(h.passive.name or ""), C(255, 200, 90), 7)
		UI.para(ps, (h.passive.desc or "") .. (evolved and "  <b>(×1.5 while evolved)</b>" or ""), 15, nil, { LayoutOrder = 1 })
	end
	-- ultimate
	local u = Config.Ults[h.class]
	local us = section(detail, "⚡ ULTIMATE: " .. string.upper(h.ult and h.ult.name or u.name), C(255, 110, 200), 8)
	UI.para(us, u.desc .. (" Unlocks after %d upgrades in battle. Recharge: %ds."):format(Config.ULT_LEVEL, evolved and Config.ULT_CD_EVO or Config.ULT_CD), 15, nil, { LayoutOrder = 1 })
	-- team
	local t = Config.Teams[h.team]
	if t then
		local n = Config.teamCounts(p.team)[h.team] or 0
		local ts = section(detail, ("%s TEAM: %s"):format(t.icon, string.upper(h.team)), C(120, 255, 170), 9)
		UI.para(ts, ("2+ on your team: bonus damage. 3+: <b>%s</b>.\nYou have %d on your team now."):format(t.perk, n), 15, nil, { LayoutOrder = 1 })
	end
	-- evolution
	local es = section(detail, "🔥 EVOLUTION", C(255, 150, 60), 10)
	if not Config.canEvolve(h.rarity) then
		UI.para(es, "Common and Rare heroes can't evolve.", 15, nil, { LayoutOrder = 1 })
	elseif evolved then
		local perk = Config.evoPerk(id)
		UI.para(es, ("<b>%s</b>\n\"%s\"\nPassive ×1.5, Ultimate every %ds, paths up to tier 5.\nEvo perk: <b>%s</b>: %s"):format(h.evo and h.evo.name or h.name, h.evo and h.evo.quote or "", Config.ULT_CD_EVO, perk.name, perk.desc), 15, nil, { LayoutOrder = 1 })
	else
		local q = Config.evoQuest(id)
		local need = q.need[h.rarity] or 0
		local have = (p.us and p.us[id] and p.us[id][q.k]) or 0
		local perk = Config.evoPerk(id)
		UI.para(es, ("Evolves into <b>%s</b>. %s\nEvo perk: <b>%s</b>: %s"):format(h.evo and h.evo.name or h.name, h.evo and h.evo.desc or "", perk.name, perk.desc), 14, nil, { LayoutOrder = 1 })
		UI.para(es, "Challenge: " .. q.text:format(UI.fmt(need)), 15, C(255, 220, 160), { LayoutOrder = 2 })
		local barBg = new("Frame", { BackgroundColor3 = C(40, 30, 30), Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 3 }, es)
		UI.round(barBg, 8)
		local fill = new("Frame", { BackgroundColor3 = C(255, 150, 60), Size = UDim2.fromScale(math.clamp(have / math.max(need, 1), 0, 1), 1) }, barBg)
		UI.round(fill, 8)
		UI.text(barBg, { Text = ("%s / %s"):format(UI.fmt(math.min(have, need)), UI.fmt(need)), Size = UDim2.new(1, 0, 1, -2), MaxText = 14 })
		if owned then
			local sh, gems = Config.EVO_SHARDS[h.rarity], Config.EVO_GEMS[h.rarity]
			local evo = UI.button(es, ("EVOLVE  💠%d  💎%s"):format(sh, UI.fmt(gems)), C(255, 130, 40), { Size = UDim2.new(1, 0, 0, 42), LayoutOrder = 4 })
			UI.setEnabled(evo, have >= need and (p.shards or 0) >= sh and p.gems >= gems)
			evo.MouseButton1Click:Connect(function()
				if not evo.Active then
					if have < need then
						UI.notify("Finish the challenge first: use this hero in battles!")
					else
						UI.notify(("You need 💠%d Evo Shards and 💎%d"):format(sh, gems))
					end
					return
				end
				local res = UI.R.Evolve:InvokeServer(id)
				if UI.reply(res) then Bag.evolveCutscene(id) end
			end)
		end
	end
	-- bio
	if h.bio then
		local bs = section(detail, "📖 STORY", C(180, 180, 220), 11)
		UI.para(bs, h.bio, 14, nil, { LayoutOrder = 1 })
	end
end

-- a short golden flash when a hero evolves
function Bag.evolveCutscene(id: string)
	local h = Config.HeroById[id]
	local f = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.1, Size = UDim2.fromScale(1, 1), ZIndex = 60 }, UI.top)
	local glow = new("Frame", { BackgroundColor3 = C(255, 200, 60), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(420, 420), BackgroundTransparency = 0.5, ZIndex = 60 }, f)
	UI.circle(glow)
	local v = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(380, 440), ZIndex = 61 }, f)
	UI.heroView(v, id, { spin = 2.2 }).ZIndex = 61
	UI.text(f, { Text = "⚡ EVOLVED! ⚡", TextColor3 = C(255, 210, 60), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.08, 0), Size = UDim2.fromOffset(600, 60), ZIndex = 62, MaxText = 56 })
	UI.text(f, { Text = h.evo and h.evo.name or h.name, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.78, 0), Size = UDim2.fromOffset(700, 46), ZIndex = 62, MaxText = 40 })
	UI.text(f, { Text = h.evo and ('"' .. h.evo.quote .. '"') or "", TextColor3 = C(255, 230, 170), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.85, 0), Size = UDim2.fromOffset(700, 30), ZIndex = 62, MaxText = 26 })
	UI.pop(v, 0.2)
	task.delay(3.5, function()
		f:Destroy()
	end)
end

function Bag.select(id: string)
	local prev = selected
	selected = id
	-- refresh the old and new selected cards
	for _, k in { prev, id } do
		if k and cache[k] then cache[k].sig = "" end
	end
	Bag.redraw()
end

------------------------------------------------------------------ wiring
search:GetPropertyChangedSignal("Text"):Connect(function()
	Bag.redraw()
end)
classBtn.MouseButton1Click:Connect(function()
	classFilter = (classFilter + 1) % (#Config.CLASS_ORDER + 1)
	Bag.redraw()
end)
sortBtn.MouseButton1Click:Connect(function()
	sortMode = sortMode % #SORTS + 1
	Bag.redraw()
end)
ownedBtn.MouseButton1Click:Connect(function()
	ownedOnly = not ownedOnly
	Bag.redraw()
end)

UI.onOpen("Bag", function()
	local p = UI.profile
	if not p then return end
	if not selected then selected = p.team[1] end
	Bag.redraw()
end)
UI.onProfile(function()
	if frame.Visible then Bag.redraw() end
end)

function Bag.open(id: string?)
	if id then selected = id end
	UI.open("Bag")
end

return Bag
