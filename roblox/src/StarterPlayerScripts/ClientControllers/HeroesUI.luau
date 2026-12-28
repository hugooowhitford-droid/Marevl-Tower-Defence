--!strict
-- The Heroes screen (InventoryUI): the collection of all heroes with filters and pages, a detail
-- view with a live 3D model, stats, passive, Ultimate and evolution, plus team loadout, Hero Dust
-- star-ups and evolving.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Config"))
local Stats = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Stats"))
local UI = require(script.Parent:WaitForChild("UIKit"))
local Sound = require(script.Parent:WaitForChild("SoundController"))

local HeroesUI = {}
local new, C = UI.new, UI.C
local gui = UI.gui("InventoryUI")

local _frame, body = UI.panel(gui, "Heroes", "🦸  Heroes", C(70, 120, 230), Vector2.new(1160, 700))

local PER_PAGE = 15
local state = { tab = 1, filter = "all", rarity = -1, page = 1, sel = nil :: string? }

-- left side: tabs, filters, grid, pager
local left = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.56, -8, 1, 0) }, body)
local rightPane = new("Frame", { BackgroundColor3 = UI.DEEP, BackgroundTransparency = 0.25, Size = UDim2.new(0.44, 0, 1, 0), Position = UDim2.fromScale(0.56, 0) }, body)
UI.round(rightPane, 14)

local teamRow = new("Frame", { BackgroundColor3 = C(30, 36, 80), Size = UDim2.new(1, 0, 0, 132), Position = UDim2.fromOffset(0, 0) }, left)
UI.round(teamRow, 12)
local filterRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 140) }, left)
UI.list(filterRow, 6, true)
local grid = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -236), Position = UDim2.fromOffset(0, 186) }, left)
UI.grid(grid, Vector2.new(116, 140), 8)
local pager = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42), Position = UDim2.new(0, 0, 1, -42) }, left)

local draw: () -> ()
local drawDetail: () -> ()

local function owned(id: string): number?
	local p = UI.profile
	return p and p.owned[id] or nil
end

local function sortedList(): { any }
	local p = UI.profile
	local out = {}
	for _, h in Config.Heroes do
		local have = p and p.owned[h.id]
		if state.filter == "owned" and not have then
			continue
		end
		if state.filter == "missing" and have then
			continue
		end
		if state.rarity >= 0 and h.r ~= state.rarity then
			continue
		end
		table.insert(out, h)
	end
	table.sort(out, function(a, b)
		local oa, ob = owned(a.id) ~= nil, owned(b.id) ~= nil
		if oa ~= ob then
			return oa
		end
		if a.r ~= b.r then
			return a.r > b.r
		end
		return a.name < b.name
	end)
	return out
end

local function inTeam(id: string): number?
	local p = UI.profile
	return p and table.find(p.team, id) or nil
end

local function setTeam(team: { string })
	local ok = UI.call("team", team)
	if ok then
		Sound.play("place")
	end
end

local function drawTeam()
	for _, c in teamRow:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local p = UI.profile
	if not p then
		return
	end
	UI.text(teamRow, { Text = "TEAM", Size = UDim2.fromOffset(60, 20), Position = UDim2.fromOffset(10, 4), MaxText = 16, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UI.GOLD })
	local slots = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 104), Position = UDim2.fromOffset(8, 24) }, teamRow)
	UI.list(slots, 6, true)
	for i = 1, Config.TEAM_SIZE do
		local id = p.team[i]
		if id then
			local card = UI.heroCard(slots, id, { size = UDim2.fromOffset(82, 102), order = i, stars = p.owned[id], evo = p.evo[id], headshot = true, noClass = true })
			card.MouseButton1Click:Connect(function()
				state.sel = id
				drawDetail()
			end)
		else
			local empty = new("Frame", { BackgroundColor3 = C(20, 24, 52), Size = UDim2.fromOffset(82, 102), LayoutOrder = i }, slots)
			UI.round(empty, 12)
			UI.stroke(empty, C(70, 80, 140), 2, 0.3)
			UI.text(empty, { Text = "+", TextColor3 = C(90, 100, 160), MaxText = 40 })
		end
	end
end

local function drawFilters()
	for _, c in filterRow:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for i, f in { { "all", "All" }, { "owned", "Owned" }, { "missing", "Missing" } } do
		local b = UI.button(filterRow, f[2], state.filter == f[1] and UI.BLUE or C(50, 58, 100), { Size = UDim2.fromOffset(96, 36), LayoutOrder = i })
		b.MouseButton1Click:Connect(function()
			state.filter = f[1]
			state.page = 1
			draw()
		end)
	end
	local rname = state.rarity >= 0 and Config.RAR[state.rarity + 1].name or "Any rarity"
	local rb = UI.button(filterRow, rname, state.rarity >= 0 and UI.hex(Config.RAR[state.rarity + 1].color) or C(50, 58, 100), { Size = UDim2.fromOffset(150, 36), LayoutOrder = 5 })
	rb.MouseButton1Click:Connect(function()
		state.rarity += 1
		if state.rarity >= #Config.RAR then
			state.rarity = -1
		end
		state.page = 1
		draw()
	end)
	local p = UI.profile
	local n = 0
	for _ in (p and p.owned or {}) do
		n += 1
	end
	UI.text(filterRow, { Text = ("%d/%d"):format(n, #Config.Heroes), Size = UDim2.fromOffset(80, 36), LayoutOrder = 6, MaxText = 18, TextColor3 = C(200, 210, 255) })
end

local function drawGrid()
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for _, c in pager:GetChildren() do
		c:Destroy()
	end
	local p = UI.profile
	local list = sortedList()
	local pages = math.max(1, math.ceil(#list / PER_PAGE))
	state.page = math.clamp(state.page, 1, pages)
	for i = (state.page - 1) * PER_PAGE + 1, math.min(#list, state.page * PER_PAGE) do
		local h = list[i]
		local have = p and p.owned[h.id]
		local seen = p and p.seen[h.id]
		local t = inTeam(h.id)
		local card = UI.heroCard(grid, h.id, {
			order = i,
			stars = have,
			locked = not have and not seen,
			evo = p and p.evo[h.id],
			selected = state.sel == h.id,
			badge = t and "T" .. t or nil,
			badgeW = 30,
		})
		if not have then
			local shade = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, card)
			UI.round(shade, 12)
		end
		card.MouseButton1Click:Connect(function()
			state.sel = h.id
			drawGrid()
			drawDetail()
		end)
	end
	UI.list(pager, 10, true, Enum.HorizontalAlignment.Center)
	local prev = UI.button(pager, "◀", C(60, 70, 130), { Size = UDim2.fromOffset(60, 38), LayoutOrder = 1 })
	UI.text(pager, { Text = ("Page %d / %d"):format(state.page, pages), Size = UDim2.fromOffset(140, 38), LayoutOrder = 2, MaxText = 18 })
	local nxt = UI.button(pager, "▶", C(60, 70, 130), { Size = UDim2.fromOffset(60, 38), LayoutOrder = 3 })
	prev.MouseButton1Click:Connect(function()
		state.page = state.page > 1 and state.page - 1 or pages
		drawGrid()
	end)
	nxt.MouseButton1Click:Connect(function()
		state.page = state.page < pages and state.page + 1 or 1
		drawGrid()
	end)
end

----------------------------------------------------------------------------------------------------
-- detail view
----------------------------------------------------------------------------------------------------
local function section(parent: Instance, order: number, title: string, color: Color3, text: string)
	local f = new("Frame", { BackgroundColor3 = C(30, 36, 80), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
	UI.round(f, 10)
	UI.pad(f, 8)
	UI.list(f, 2)
	UI.text(f, { Text = title, TextColor3 = color, Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 17, LayoutOrder = 1 })
	UI.para(f, text, 13, C(210, 218, 245), { LayoutOrder = 2 })
	return f
end

function drawDetail()
	for _, c in rightPane:GetChildren() do
		if c:IsA("GuiObject") or c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	local id = state.sel
	local p = UI.profile
	if not id or not p then
		UI.para(rightPane, "Pick a hero to see their moves, stats and evolution.", 18, C(190, 200, 240), { Position = UDim2.fromOffset(20, 20), Size = UDim2.new(1, -40, 0, 0) })
		return
	end
	local h = Config.HeroById[id]
	local have = p.owned[id]
	local seen = p.seen[id] or have
	local evo = p.evo[id] == true
	local rname, rcol = UI.rarity(h)
	-- the stage: a live, spinning model on a glowing disc
	local stage = new("Frame", { BackgroundColor3 = rcol:Lerp(UI.DEEP, 0.7), Size = UDim2.new(1, -16, 0, 250), Position = UDim2.fromOffset(8, 8) }, rightPane)
	UI.round(stage, 12)
	new("UIGradient", { Color = ColorSequence.new(rcol:Lerp(Color3.new(1, 1, 1), 0.2), UI.DEEP), Rotation = 90 }, stage)
	local vf = UI.heroView(stage, id, { animate = seen ~= nil, spin = seen and 0.5 or nil, dark = not seen, evo = evo, quality = 3, fov = 34, turn = 0.3 })
	local poseBtn = UI.button(stage, "Pose!", C(80, 90, 160), { Size = UDim2.fromOffset(70, 30), Position = UDim2.new(1, -78, 1, -38) })
	local poses = { "attack", "ult", "upgrade" }
	local pi = 0
	poseBtn.MouseButton1Click:Connect(function()
		pi = pi % #poses + 1
		UI.animateView(vf, poses[pi])
	end)
	poseBtn.Visible = seen ~= nil
	-- info scroll
	local info = new("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 1, -330), Position = UDim2.fromOffset(8, 264), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 5, BorderSizePixel = 0 }, rightPane)
	UI.list(info, 6)
	new("UIPadding", { PaddingRight = UDim.new(0, 6) }, info)
	local name = (evo and h.evo and h.evo.name) or h.name
	UI.text(info, { Text = seen and name or "???", Size = UDim2.new(1, 0, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 26, LayoutOrder = 1 })
	local cls = Config.CLS[h.cls]
	local el = Config.ELS[h.el]
	UI.text(info, {
		Text = ("%s · %s %s · %s"):format(rname, cls and cls.icon or "", cls and cls.name or h.cls, el and el.name or h.el) .. (have and ("  " .. UI.stars(have)) or ""),
		TextColor3 = rcol:Lerp(Color3.new(1, 1, 1), 0.3),
		Size = UDim2.new(1, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxText = 16,
		LayoutOrder = 2,
	})
	if not seen then
		UI.para(info, Config.isEvent(h) and "LIMITED: only on the Web-Verse event banner." or "Summon this hero to unlock them.", 15, C(255, 210, 140), { LayoutOrder = 3 })
		return
	end
	UI.para(info, h.title .. ". " .. (h.bio or ""), 13, C(190, 200, 235), { LayoutOrder = 3 })
	local u = Stats.unit(h, have or 1, evo)
	local st = Stats.compute(u, { pa = { 0, 0, 0 } })
	local line
	if h.cls == "farm" then
		line = ("Cost $%s · Income $%d per wave"):format(UI.fmt(u.cost), math.floor(st.income))
	elseif h.cls == "support" then
		line = ("Cost $%s · Boosts allies +%d%% · Range %d"):format(UI.fmt(u.cost), math.floor(st.buff * 100), math.floor(st.range))
	else
		line = ("Cost $%s · DMG %s · every %.2fs · Range %d"):format(UI.fmt(u.cost), UI.fmt(st.dmg), st.rate, math.floor(st.range))
	end
	section(info, 4, "Stats", C(140, 255, 160), line .. (cls and ("\n" .. cls.desc) or ""))
	section(info, 5, "Passive: " .. h.passive.name, C(120, 200, 255), Stats.passiveText(u))
	section(info, 6, "Ultimate: " .. h.ult.name, C(220, 140, 255), h.ult.desc .. ("\nUnlocks at upgrade level %d."):format(Config.ULT_LEVEL))
	if h.evo and Config.canEvolve(h) then
		local perk = Config.EVO_PERKS[h.evo.perk]
		local done, cur, need = false, 0, h.evo.quest.v
		local us = p.us[id] or {}
		cur = us[h.evo.quest.k] or 0
		done = cur >= need
		local cost = Config.evoCost(h)
		local txt = (perk and (perk.name .. ": " .. perk.desc .. "\n") or "")
			.. "Challenge: "
			.. Config.questText(h.evo.quest)
			.. ("  (%s/%s)"):format(UI.fmt(math.min(cur, need)), UI.fmt(need))
			.. ("\nCost: %d Evo Shards + %s gems"):format(cost.sh, UI.fmt(cost.gems))
		section(info, 7, evo and ("EVOLVED: " .. h.evo.name) or ("Evolution: " .. h.evo.name), UI.GOLD, evo and ("Evolved! " .. (perk and perk.desc or "")) or txt)
		local _ = done
	end
	-- buttons
	local btns = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 52), Position = UDim2.new(0, 8, 1, -60) }, rightPane)
	UI.list(btns, 6, true, Enum.HorizontalAlignment.Center)
	if not have then
		UI.text(btns, { Text = "Not owned yet", Size = UDim2.fromOffset(240, 48), MaxText = 20, TextColor3 = C(255, 180, 120) })
		return
	end
	local t = inTeam(id)
	local tb = UI.button(btns, t and "Remove" or "Add to Team", t and C(170, 70, 80) or UI.GREEN, { Size = UDim2.fromOffset(140, 48), LayoutOrder = 1 })
	tb.MouseButton1Click:Connect(function()
		local team = table.clone(p.team)
		local at = table.find(team, id)
		if at then
			if #team <= 1 then
				UI.notify("Your team needs at least one hero.", UI.RED)
				return
			end
			table.remove(team, at)
		else
			if #team >= Config.TEAM_SIZE then
				UI.notify("Your team is full (6). Remove someone first.", UI.RED)
				return
			end
			table.insert(team, id)
		end
		setTeam(team)
	end)
	if have < 5 then
		local cost = Config.craftCost(h)
		local sb = UI.button(btns, ("★ Up (%s✨)"):format(UI.fmt(cost)), C(200, 150, 40), { Size = UDim2.fromOffset(140, 48), LayoutOrder = 2 })
		UI.setEnabled(sb, p.dust >= cost)
		sb.MouseButton1Click:Connect(function()
			local ok, msg = UI.call("craft", id)
			if ok then
				UI.notify(msg, UI.GREEN)
				Sound.play("upgrade")
				UI.animateView(vf, "upgrade")
			end
		end)
	end
	if h.evo and Config.canEvolve(h) and not evo then
		local eb = UI.button(btns, "Evolve", C(230, 120, 30), { Size = UDim2.fromOffset(110, 48), LayoutOrder = 3 })
		eb.MouseButton1Click:Connect(function()
			local ok, msg = UI.call("evolve", id)
			if ok then
				UI.notify(msg, UI.GOLD)
				Sound.play("rare")
				task.delay(0.3, function()
					if state.sel == id then
						UI.animateView(vf, "ult")
					end
				end)
			end
		end)
	end
end

function draw()
	drawTeam()
	drawFilters()
	drawGrid()
	drawDetail()
end

UI.onOpen("Heroes", function()
	if not state.sel and UI.profile then
		state.sel = UI.profile.team[1]
	end
	draw()
end)

UI.onProfile(function()
	if UI.isOpen("Heroes") then
		draw()
	end
end)

function HeroesUI.show(id: string)
	state.sel = id
	UI.open("Heroes")
end

return HeroesUI
