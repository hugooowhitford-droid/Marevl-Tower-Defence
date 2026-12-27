-- Everything on screen during a battle: wave/cash/city bar, the hero bar, placing heroes,
-- the upgrade panel with 3 paths and the Ultimate, attack effects and the results screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local UI = require(script.Parent.UI)
local Config = UI.Config
local new, C = UI.new, UI.C
local R = UI.R
local camera = workspace.CurrentCamera

local Battle = {}

------------------------------------------------------------------ top bar
local hudF = new("Frame", { BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.08, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(560, 78), Visible = false }, UI.gui)
UI.round(hudF, 16)
UI.stroke(hudF, UI.GOLD, 3)
UI.gradient(hudF, C(40, 50, 100), C(16, 20, 46), 90)
local modeText = UI.text(hudF, { Size = UDim2.new(0.3, 0, 0, 22), Position = UDim2.fromOffset(12, 6), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(180, 200, 255), MaxText = 18 })
local waveText = UI.text(hudF, { Size = UDim2.new(0.4, 0, 0, 28), Position = UDim2.new(0.3, 0, 0, 4), MaxText = 26 })
local cashText = UI.text(hudF, { Size = UDim2.new(0.3, -12, 0, 28), Position = UDim2.new(0.7, 0, 0, 4), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C(120, 255, 140), MaxText = 26 })
local hpBack = new("Frame", { BackgroundColor3 = C(60, 20, 30), Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 40) }, hudF)
UI.round(hpBack, 8)
local hpFill = new("Frame", { BackgroundColor3 = C(80, 220, 110), Size = UDim2.fromScale(1, 1) }, hpBack)
UI.round(hpFill, 8)
UI.gradient(hpFill, Color3.new(1, 1, 1), C(170, 170, 170), 90)
local hpText = UI.text(hpBack, { Size = UDim2.new(1, 0, 1, -2), ZIndex = 3, MaxText = 16 })

local bossF = new("Frame", { BackgroundColor3 = C(40, 10, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92), Size = UDim2.fromOffset(460, 30), Visible = false }, UI.gui)
UI.round(bossF, 10)
UI.stroke(bossF, C(220, 60, 255), 3)
local bossFill = new("Frame", { BackgroundColor3 = C(200, 50, 255), Size = UDim2.fromScale(1, 1) }, bossF)
UI.round(bossFill, 10)
local bossText = UI.text(bossF, { Size = UDim2.new(1, 0, 1, -4), Position = UDim2.fromOffset(0, 2), ZIndex = 3, MaxText = 18 })

-- speed / skip
local ctl = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(120, 110), Visible = false }, UI.gui)
UI.list(ctl, 6)
local speedBtn = UI.button(ctl, "⏩ 1x", C(60, 90, 170), { Size = UDim2.new(1, 0, 0, 48) })
local skipBtn = UI.button(ctl, "⏭ Next wave", C(200, 120, 40), { Size = UDim2.new(1, 0, 0, 48) })
speedBtn.MouseButton1Click:Connect(function()
	local s = R.Speed:InvokeServer()
	speedBtn.Text = ("⏩ %dx"):format(s or 1)
end)
skipBtn.MouseButton1Click:Connect(function()
	R.Skip:InvokeServer()
end)

------------------------------------------------------------------ hero bar
local bar = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(700, 140), Visible = false }, UI.gui)
UI.list(bar, 8, true, Enum.HorizontalAlignment.Center)
local cancelBtn = UI.button(UI.gui, "✖ Cancel", UI.RED, { Visible = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -160), Size = UDim2.fromOffset(150, 42) })

local placing: string? = nil
local ghost: Model? = nil
local ghostRing: Part? = nil
local barCards: { [string]: { card: TextButton, price: Frame } } = {}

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
	if ghost then ghost:Destroy() end
	if ghostRing then ghostRing:Destroy() end
	ghost, ghostRing = nil, nil
	cancelBtn.Visible = false
end
cancelBtn.MouseButton1Click:Connect(stopPlacing)

local function startPlacing(id: string)
	stopPlacing()
	local tpl = UI.HeroModels:FindFirstChild(id)
	if not tpl then return UI.notify("That hero is still loading…") end
	placing = id
	cancelBtn.Visible = true
	local g = tpl:Clone()
	for _, p in g:GetDescendants() do
		if p:IsA("BasePart") then
			p.Transparency = math.max(p.Transparency, 0.45)
			p.CanQuery = false
			p.CanCollide = false
		elseif p:IsA("Light") or p:IsA("ParticleEmitter") then
			p:Destroy()
		end
	end
	g.Parent = workspace
	ghost = g
	local st = Config.statsAt(Config.HeroById[id], { 0, 0, 0 }, 1)
	ghostRing = makeRing(st.range, C(80, 255, 120))
	UI.notify("Tap the grass to place " .. Config.HeroById[id].name)
end

local function drawBar()
	for _, c in bar:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	barCards = {}
	local p = UI.profile
	if not p then return end
	for i, id in p.team do
		local hero = Config.HeroById[id]
		local card = UI.heroCard(bar, id, { size = UDim2.fromOffset(104, 130), order = i, stars = p.owned[id], evo = p.evo[id] })
		local price = new("Frame", { BackgroundColor3 = C(20, 130, 50), Size = UDim2.new(1, -10, 0, 24), Position = UDim2.new(0, 5, 0, -16), ZIndex = 4 }, card)
		UI.round(price, 8)
		UI.stroke(price, Color3.new(0, 0, 0), 2, 0.4)
		UI.text(price, { Text = "$" .. Config.placeCost(hero), ZIndex = 5, MaxText = 18 })
		card.MouseButton1Click:Connect(function()
			if placing == id then
				stopPlacing()
			else
				startPlacing(id)
			end
		end)
		barCards[id] = { card = card, price = price }
	end
end

-- path points for the "can I place here" preview
local pathPts = {}
task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("PathPoints")
	for i = 1, 50 do
		local v = folder:WaitForChild(tostring(i), i == 1 and 30 or 1)
		if not v then break end
		pathPts[i] = (v :: Vector3Value).Value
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

local function groundHit(origin: Vector3, dir: Vector3): RaycastResult?
	local map = workspace:FindFirstChild("Map")
	local arena = map and map:FindFirstChild("Arena")
	local ground = arena and arena:FindFirstChild("ArenaGround")
	if not ground then return nil end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { ground }
	return workspace:Raycast(origin, dir, params)
end

RunService.RenderStepped:Connect(function()
	if not (placing and ghost and ghostRing) then return end
	local m = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(m.X, m.Y)
	local hit = groundHit(ray.Origin, ray.Direction * 600)
	if not hit then return end
	local pos = hit.Position
	local lift = ghost:GetAttribute("Lift") or 3
	ghost:PivotTo(CFrame.new(pos.X, pos.Y + lift, pos.Z) * CFrame.Angles(0, math.pi, 0))
	ghostRing.CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ghostRing.Color = nearRoad(pos) and C(255, 70, 70) or C(80, 255, 120)
end)

------------------------------------------------------------------ hero upgrade panel
local info = new("Frame", { BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.04, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.55, 0), Size = UDim2.fromOffset(330, 470), Visible = false }, UI.gui)
UI.round(info, 16)
local infoStroke = UI.stroke(info, UI.GOLD, 3)
UI.gradient(info, C(36, 44, 96), C(14, 18, 44), 90)
local infoView = new("Frame", { BackgroundColor3 = UI.DEEP, Size = UDim2.fromOffset(84, 92), Position = UDim2.fromOffset(10, 10) }, info)
UI.round(infoView, 12)
local infoName = UI.text(info, { Size = UDim2.new(1, -110, 0, 28), Position = UDim2.fromOffset(102, 10), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 24 })
local infoSub = UI.text(info, { Size = UDim2.new(1, -110, 0, 18), Position = UDim2.fromOffset(102, 38), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(180, 195, 230), MaxText = 15 })
local infoStats = UI.para(info, "", 14, C(220, 228, 250), { Position = UDim2.fromOffset(102, 58), Size = UDim2.new(1, -110, 0, 0) })
local pathRows = {}
for i = 1, 3 do
	local row = new("Frame", { BackgroundColor3 = UI.DEEP, BackgroundTransparency = 0.2, Size = UDim2.new(1, -20, 0, 76), Position = UDim2.fromOffset(10, 108 + (i - 1) * 82) }, info)
	UI.round(row, 10)
	local name = UI.text(row, { Size = UDim2.new(1, -120, 0, 20), Position = UDim2.fromOffset(8, 4), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 16 })
	local pips = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(110, 14), Position = UDim2.new(1, -116, 0, 8) }, row)
	UI.list(pips, 4, true)
	local pipList = {}
	for k = 1, 5 do
		local pip = new("Frame", { BackgroundColor3 = C(50, 56, 90), Size = UDim2.fromOffset(18, 12), LayoutOrder = k }, pips)
		UI.round(pip, 4)
		pipList[k] = pip
	end
	local desc = UI.para(row, "", 12, C(190, 200, 230), { Position = UDim2.fromOffset(8, 26), Size = UDim2.new(1, -120, 0, 0) })
	local buy = UI.button(row, "", UI.GREEN, { Size = UDim2.fromOffset(104, 40), Position = UDim2.new(1, -110, 1, -46) })
	pathRows[i] = { name = name, pips = pipList, desc = desc, buy = buy }
end
local ultBtn = UI.button(info, "⚡ ULTIMATE", C(255, 80, 200), { Size = UDim2.new(1, -20, 0, 46), Position = UDim2.new(0, 10, 1, -110) })
local targetBtn = UI.button(info, "🎯 First", C(70, 90, 160), { Size = UDim2.new(0.34, -10, 0, 42), Position = UDim2.new(0, 10, 1, -54) })
local sellBtn = UI.button(info, "Sell", C(220, 120, 40), { Size = UDim2.new(0.38, -10, 0, 42), Position = UDim2.new(0.34, 5, 1, -54) })
local closeInfo = UI.button(info, "✖", C(90, 90, 120), { Size = UDim2.new(0.28, -15, 0, 42), Position = UDim2.new(0.72, 5, 1, -54) })

local selectedUid: number? = nil
local selectedModel: Model? = nil
local selectedRing: Part? = nil


local function hideInfo()
	info.Visible = false
	selectedUid, selectedModel = nil, nil
	if selectedRing then selectedRing:Destroy() end
	selectedRing = nil
end
closeInfo.MouseButton1Click:Connect(hideInfo)

local function drawInfo(d: any)

	local hero = Config.HeroById[d.id]
	local rar = UI.rarityOf(hero)
	infoStroke.Color = rar.color
	infoName.Text = (d.evo and "⚡ " or "") .. hero.name
	infoName.TextColor3 = rar.color
	local cls = Config.Classes[hero.class]
	infoSub.Text = ("%s %s · Level %d%s"):format(cls.icon, cls.label, d.level, d.perk and (" · " .. d.perk) or "")
	local lines = {}
	if hero.class ~= "farm" and hero.class ~= "support" then
		table.insert(lines, ("⚔️ %s dmg · ⏱️ %.2fs"):format(UI.fmt(d.dmg), d.rate))
	end
	table.insert(lines, ("🎯 Range %d%s"):format(math.floor(d.range), d.detect and " · 👁️ Sees hidden" or ""))
	if d.income then table.insert(lines, ("💰 $%d a wave"):format(d.income)) end
	if d.buff then table.insert(lines, ("✚ +%d%% to nearby heroes"):format(math.floor(d.buff * 100))) end
	infoStats.Text = table.concat(lines, "\n")
	for i, row in pathRows do
		local pd = d.paths[i]
		row.name.Text = Config.PATH_ICONS[i] .. " " .. pd.name
		local max = d.evo and 5 or 4
		for k, pip in row.pips do
			pip.Visible = k <= max
			pip.BackgroundColor3 = k <= pd.tier and C(90, 230, 120) or C(50, 56, 90)
		end
		if pd.max then
			row.desc.Text = "Path complete!"
			row.buy.Text = "MAX"
			UI.setEnabled(row.buy, false)
		elseif pd.lock then
			row.desc.Text = pd.lock
			row.buy.Text = "🔒"
			UI.setEnabled(row.buy, false)
		else
			row.desc.Text = ("Tier %d: %s"):format(pd.tier + 1, pd.desc)
			row.buy.Text = "$" .. UI.fmt(pd.cost)
			UI.setEnabled(row.buy, (UI.hud.cash or 0) >= pd.cost)
		end
	end
	if not d.ultUnlocked then
		ultBtn.Text = ("🔒 %s (upgrade %d×)"):format(d.ultName, Config.ULT_LEVEL)
		UI.setEnabled(ultBtn, false)
	elseif d.ultCd > 0 then
		ultBtn.Text = ("⚡ %s · %ds"):format(d.ultName, d.ultCd)
		UI.setEnabled(ultBtn, false)
	else
		ultBtn.Text = ("⚡ %s!"):format(string.upper(d.ultName))
		UI.setEnabled(ultBtn, true)
	end
	targetBtn.Text = "🎯 " .. d.targeting
	targetBtn.Visible = hero.class ~= "farm" and hero.class ~= "support" and hero.class ~= "melee" and hero.class ~= "slow"
	sellBtn.Text = ("Sell $%s"):format(UI.fmt(d.sell))
end

local function showInfo(uid: number, model: Model)
	local d = R.Info:InvokeServer(uid)
	if not d then return hideInfo() end
	local fresh = selectedUid ~= uid
	selectedUid, selectedModel = uid, model
	if fresh then
		for _, c in infoView:GetChildren() do
			if c:IsA("ViewportFrame") then c:Destroy() end
		end
		UI.heroView(infoView, d.id, { headshot = true })
	end
	drawInfo(d)
	info.Visible = true
	if selectedRing then selectedRing:Destroy() end
	local pos = model:GetPivot().Position
	selectedRing = makeRing(d.range, UI.rarityOf(Config.HeroById[d.id]).color)
	local g = groundHit(pos + Vector3.new(0, 5, 0), Vector3.new(0, -60, 0))
	local gy = g and g.Position.Y or pos.Y - 3
	selectedRing.CFrame = CFrame.new(pos.X, gy + 0.15, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
end

local function refreshInfo()
	if selectedUid and selectedModel then showInfo(selectedUid, selectedModel) end
end

for i, row in pathRows do
	row.buy.MouseButton1Click:Connect(function()
		if not (selectedUid and row.buy.Active) then return end
		local ok, msg = R.Upgrade:InvokeServer(selectedUid, i)
		if not ok then UI.notify(msg or "Can't upgrade", UI.RED) end
		refreshInfo()
	end)
end
ultBtn.MouseButton1Click:Connect(function()
	if not (selectedUid and ultBtn.Active) then return end
	local ok, msg = R.Ult:InvokeServer(selectedUid)
	if not ok and msg then UI.notify(msg, UI.RED) end
	refreshInfo()
end)
targetBtn.MouseButton1Click:Connect(function()
	if not selectedUid then return end
	R.Target:InvokeServer(selectedUid)
	refreshInfo()
end)
sellBtn.MouseButton1Click:Connect(function()
	if not selectedUid then return end
	R.Sell:InvokeServer(selectedUid)
	hideInfo()
end)

-- keep the cooldown and prices fresh while it's open
task.spawn(function()
	while true do
		task.wait(1)
		if info.Visible and selectedUid then refreshInfo() end
	end
end)

------------------------------------------------------------------ ⚡ markers over heroes whose Ultimate is ready
local ultMarks: { [Model]: BillboardGui } = {}
task.spawn(function()
	while true do
		task.wait(0.5)
		local map = workspace:FindFirstChild("Map")
		local arena = map and map:FindFirstChild("Arena")
		local heroes = arena and arena:FindFirstChild("Heroes")
		if heroes then
			for _, m in heroes:GetChildren() do
				if m:IsA("Model") and m:GetAttribute("Owner") == UI.me.UserId then
					local ready = m:GetAttribute("UltReady") == true
					local bb = ultMarks[m]
					if ready and not bb then
						local head = m:FindFirstChild("Head")
						if head then
							bb = new("BillboardGui", { Size = UDim2.fromOffset(46, 46), StudsOffset = Vector3.new(0, 3.2, 0), AlwaysOnTop = true, Adornee = head }, UI.gui)
							local f = new("TextButton", { Text = "⚡", Font = UI.FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = C(255, 80, 200), Size = UDim2.fromScale(1, 1) }, bb)
							UI.circle(f)
							UI.stroke(f, Color3.new(1, 1, 1), 3)
							f.MouseButton1Click:Connect(function()
								local uid = m:GetAttribute("Uid")
								if uid then
									local ok, msg = R.Ult:InvokeServer(uid)
									if not ok and msg then UI.notify(msg, UI.RED) end
								end
							end)
							ultMarks[m] = bb
						end
					elseif not ready and bb then
						bb:Destroy()
						ultMarks[m] = nil
					end
				end
			end
		end
		for m, bb in ultMarks do
			if not m.Parent then
				bb:Destroy()
				ultMarks[m] = nil
			end
		end
	end
end)

------------------------------------------------------------------ taps in the world
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
	if not UI.hud.active then return end
	local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
	if placing then
		local hit = groundHit(ray.Origin, ray.Direction * 600)
		if not hit then return UI.notify("Tap the grass in the battlefield") end
		local ok, msg = R.Place:InvokeServer(placing, hit.Position)
		if not ok then
			UI.notify("❌ " .. tostring(msg), UI.RED)
		else
			stopPlacing()
		end
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { UI.me.Character :: Instance }
	local res = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	local m = res and res.Instance:FindFirstAncestorOfClass("Model")
	while m and m:GetAttribute("Uid") == nil do
		m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
	end
	if m and m:GetAttribute("Owner") == UI.me.UserId then
		showInfo(m:GetAttribute("Uid"), m)
	elseif m then
		UI.notify("That's another player's hero")
	end
end)

------------------------------------------------------------------ HUD updates
local hudListeners: { (boolean) -> () } = {}
function Battle.onActive(fn: (boolean) -> ())
	table.insert(hudListeners, fn)
end

R.Hud.OnClientEvent:Connect(function(h)
	local was = UI.hud.active
	UI.hud = h
	hudF.Visible = h.active
	bar.Visible = h.active
	ctl.Visible = h.active
	if was ~= h.active then
		for _, fn in hudListeners do
			task.spawn(fn, h.active)
		end
	end
	if not h.active then
		stopPlacing()
		hideInfo()
		bossF.Visible = false
		speedBtn.Text = "⏩ 1x"
		return
	end
	if not was then
		UI.closeAll()
		drawBar()
	end
	modeText.Text = "⚔️ " .. (h.mode or "")
	local total = h.waves > 0 and ("/" .. h.waves) or ""
	if h.breakTime > 0 then
		waveText.Text = h.wave == 0 and ("Get ready… %d"):format(h.breakTime) or ("Wave %d%s · next in %d"):format(h.wave, total, h.breakTime)
	else
		waveText.Text = ("🌊 Wave %d%s"):format(h.wave, total)
	end
	skipBtn.Visible = h.breakTime > 1
	speedBtn.Text = ("⏩ %dx"):format(h.speed or 1)
	cashText.Text = ("$%s · 🦸 %d/%d"):format(UI.fmt(h.cash), h.placed, h.max)
	local f = math.clamp(h.baseHp / h.maxHp, 0, 1)
	hpFill.Size = UDim2.fromScale(f, 1)
	hpFill.BackgroundColor3 = f > 0.5 and C(80, 220, 110) or f > 0.25 and C(255, 190, 60) or C(255, 70, 70)
	hpText.Text = ("🏙️ City %d/%d"):format(h.baseHp, h.maxHp)
	if h.boss then
		bossF.Visible = true
		bossFill.Size = UDim2.fromScale(math.clamp(h.boss.hp, 0, 1), 1)
		bossText.Text = "👑 " .. h.boss.name
	else
		bossF.Visible = false
	end
	-- grey out heroes you can't afford
	for id, bc in barCards do
		local cost = Config.placeCost(Config.HeroById[id])
		bc.price.BackgroundColor3 = h.cash >= cost and C(20, 130, 50) or C(130, 40, 40)
	end
end)

------------------------------------------------------------------ results
local res = new("Frame", { BackgroundColor3 = UI.NAVY, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(480, 330), Visible = false, ZIndex = 30 }, UI.gui)
UI.round(res, 20)
local resStroke = UI.stroke(res, UI.GOLD, 4)
UI.gradient(res, C(40, 50, 110), C(14, 16, 40), 90)
local resTitle = UI.text(res, { Size = UDim2.new(1, -20, 0, 70), Position = UDim2.fromOffset(10, 12), ZIndex = 31, MaxText = 60 })
local resBody = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -40, 1, -100), Position = UDim2.fromOffset(20, 90), ZIndex = 31 }, res)
UI.list(resBody, 4, false, Enum.HorizontalAlignment.Center)
R.Result.OnClientEvent:Connect(function(r)
	resTitle.Text = r.win and "🏆 VICTORY!" or "💀 DEFEAT"
	resTitle.TextColor3 = r.win and UI.GOLD or C(255, 90, 90)
	resStroke.Color = r.win and UI.GOLD or C(255, 90, 90)
	for _, c in resBody:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	local function line(s: string, col: Color3?)
		UI.text(resBody, { Text = s, TextColor3 = col or Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 26), ZIndex = 31, MaxText = 22 })
	end
	line(("%s · Waves cleared: %d · Defeated: %d"):format(r.mode or "", r.wave, r.kills or 0), C(200, 215, 255))
	if r.gems then line(("+💎 %d gems"):format(r.gems), C(120, 220, 255)) end
	if r.firstWin then line("🌟 First win of the day: +💎500 included!", UI.GOLD) end
	if r.xp then line(("+🎫 %d Pass XP   +🕸️ %d Web Tokens"):format(r.xp, r.web or 0), C(255, 160, 230)) end
	if r.shards and r.shards > 0 then line(("+💠 %d Evo Shards"):format(r.shards), C(140, 230, 255)) end
	res.Visible = true
	UI.pop(res, 0.3)
	task.delay(7, function()
		res.Visible = false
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
	if len < 0.05 then return end
	local p = fxPart({ Size = Vector3.new(w, w, len), CFrame = CFrame.lookAt((a + b) / 2, b), Color = color })
	fade(p, t)
end

local function burst(at: Vector3, color: Color3, r: number, t: number, transp: number?)
	local p = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, Position = at, Color = color, Transparency = transp or 0.2 })
	fade(p, t, Vector3.one * r * 2)
end

local function disc(at: Vector3, color: Color3, r: number, t: number)
	local p = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1, 1), CFrame = CFrame.new(at.X, at.Y, at.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 0.25 })
	fade(p, t, Vector3.new(0.3, r * 2, r * 2))
end

local function floatText(at: Vector3, s: string, color: Color3)
	local a = fxPart({ Size = Vector3.one * 0.2, Position = at + Vector3.new(0, 4, 0), Transparency = 1 })
	local bb = new("BillboardGui", { Size = UDim2.fromOffset(160, 40), AlwaysOnTop = true, Adornee = a }, a)
	local t = UI.text(bb, { Text = s, TextColor3 = color, MaxText = 30 })
	TweenService:Create(a, TweenInfo.new(1), { Position = a.Position + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	task.delay(1.05, function()
		a:Destroy()
	end)
end

local bannerT = 0
local function ultBanner(s: string, color: Color3)
	bannerT += 1
	local my = bannerT
	local f = new("Frame", { BackgroundColor3 = color, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 0.25, ZIndex = 25 }, UI.gui)
	UI.gradient(f, Color3.new(1, 1, 1), C(120, 120, 120), 90)
	UI.text(f, { Text = s, Size = UDim2.new(1, -40, 1, -14), Position = UDim2.fromOffset(20, 7), ZIndex = 26, MaxText = 50 })
	f.Position = UDim2.fromScale(-0.5, 0.32)
	TweenService:Create(f, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.32) }):Play()
	task.delay(1.2, function()
		TweenService:Create(f, TweenInfo.new(0.25), { Position = UDim2.fromScale(1.5, 0.32) }):Play()
		task.wait(0.3)
		f:Destroy()
		if my == bannerT then bannerT = 0 end
	end)
end

R.Fx.OnClientEvent:Connect(function(kind, a, b, color, radius, text)
	if kind == "shot" then
		beam(a, b, color, 0.25, 0.12)
		if radius then burst(b, color, radius, 0.3, 0.45) end
	elseif kind == "snipe" then
		beam(a, b, color, 0.4, 0.35)
		burst(b, color, 2.5, 0.25)
	elseif kind == "beam" then
		beam(a, b, color, radius or 1.5, 0.6)
		beam(a, b, Color3.new(1, 1, 1), (radius or 1.5) * 0.4, 0.6)
		burst(b, color, 5, 0.5)
	elseif kind == "magic" then
		disc(a - Vector3.new(0, 2.6, 0), color, radius or 6, 0.45)
	elseif kind == "bolt" then
		local pts = { a }
		for i = 1, 4 do
			table.insert(pts, a:Lerp(b, i / 5) + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2.4)
		end
		table.insert(pts, b)
		for i = 2, #pts do
			beam(pts[i - 1], pts[i], color, 0.3, 0.18)
		end
	elseif kind == "slam" then
		disc(a - Vector3.new(0, 2.6, 0), color, radius or 8, 0.3)
	elseif kind == "pop" then
		burst(a, color, radius or 3, 0.3)
	elseif kind == "boom" then
		burst(a, color, radius or 7, 0.45)
		burst(a, C(255, 240, 160), (radius or 7) * 0.5, 0.3)
	elseif kind == "shield" then
		burst(a, color, radius or 3, 0.2, 0.5)
		floatText(a, "BLOCKED", color)
	elseif kind == "freeze" then
		burst(a, color, radius or 3, 0.6, 0.4)
	elseif kind == "heal" then
		disc(a - Vector3.new(0, 2, 0), color, radius or 10, 0.5)
		floatText(a, "+HP", color)
	elseif kind == "place" then
		disc(a - Vector3.new(0, 2.8, 0), color, radius or 5, 0.5)
	elseif kind == "hit" then
		burst(a + Vector3.new(0, 4, 0), color, radius or 8, 0.4)
	elseif kind == "text" then
		floatText(a, text or "", color)
	elseif kind == "meteor" then
		local m = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 6, Position = a + Vector3.new(-20, 60, 0), Color = color })
		local fire = new("Fire", { Size = 14, Heat = 20, Color = color }, m)
		TweenService:Create(m, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = a }):Play()
		task.delay(0.6, function()
			fire:Destroy()
			m:Destroy()
			burst(a, color, radius or 18, 0.6)
			disc(a - Vector3.new(0, 2.5, 0), C(255, 220, 140), radius or 18, 0.7)
		end)
	elseif kind == "ult" then
		disc(a - Vector3.new(0, 2.6, 0), color, math.min(radius or 20, 60), 0.7)
		burst(a, Color3.new(1, 1, 1), 4, 0.4)
		if text then ultBanner("⚡ " .. text, color) end
	end
end)

------------------------------------------------------------------ battle camera: a higher view while in the arena
Battle.onActive(function(active)
	local ch = UI.me.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then hum.CameraOffset = active and Vector3.new(0, 6, 0) or Vector3.zero end
	UI.me.CameraMaxZoomDistance = active and 120 or 60
	if active then
		task.wait(0.3)
		UI.me.CameraMinZoomDistance = 40
		task.wait(0.2)
		UI.me.CameraMinZoomDistance = 0.5
	end
end)

UI.onProfile(function()
	if UI.hud.active and #bar:GetChildren() <= 1 then drawBar() end
end)

return Battle
