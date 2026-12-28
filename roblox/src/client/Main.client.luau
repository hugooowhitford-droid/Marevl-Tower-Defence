-- Brick Heroes TD: the player's screen. Starts every menu and keeps the currency bar up to date.
local ProximityPromptService = game:GetService("ProximityPromptService")
local StarterGui = game:GetService("StarterGui")

local UI = require(script.Parent.UI)
local Summon = require(script.Parent.Summon)
local Bag = require(script.Parent.Bag)
local Menus = require(script.Parent.Menus)
local Battle = require(script.Parent.Battle)
local new, C = UI.new, UI.C

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

------------------------------------------------------------------ currency bar (top left)
local wallet = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(640, 44) }, UI.gui)
UI.list(wallet, 8, true)
local pills = {}
local function pill(key: string, icon: string, color: Color3, order: number)
	local f = new("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.05, Size = UDim2.fromOffset(order == 1 and 130 or 100, 40), LayoutOrder = order }, wallet)
	UI.round(f, 20)
	UI.stroke(f, color, 3)
	UI.gradient(f, C(44, 54, 110), C(18, 22, 50), 90)
	local t = UI.text(f, { Text = icon .. " …", Size = UDim2.new(1, -16, 1, -10), Position = UDim2.fromOffset(8, 5), MaxText = 22 })
	pills[key] = t
	return f
end
local gemsP = pill("gems", "💎", C(90, 200, 255), 1)
local webP = pill("web", "🕸️", C(230, 57, 90), 2)
local ticketP = pill("tickets", "🎟️", C(255, 59, 107), 3)
local dustP = pill("dust", "✨", C(200, 150, 255), 4)
local shardP = pill("shards", "💠", C(120, 220, 255), 5)
gemsP.MouseButton1Click:Connect(function()
	Summon.open("std")
end)
webP.MouseButton1Click:Connect(function()
	Summon.open("web")
end)
ticketP.MouseButton1Click:Connect(function()
	Summon.open("ticket")
end)
dustP.MouseButton1Click:Connect(function()
	Bag.open()
end)
shardP.MouseButton1Click:Connect(function()
	Bag.open()
end)
local devTag = new("Frame", { BackgroundColor3 = C(255, 80, 200), Size = UDim2.fromOffset(70, 30), LayoutOrder = 6, Visible = false }, wallet)
UI.round(devTag, 10)
UI.text(devTag, { Text = "🛠️ DEV", Size = UDim2.new(1, -8, 1, -6), Position = UDim2.fromOffset(4, 3), MaxText = 16 })

------------------------------------------------------------------ save badge (top right)
local saveBtn = new("TextButton", { Text = "", AutoButtonColor = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(190, 40), BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.05 }, UI.gui)
UI.round(saveBtn, 20)
local saveStroke = UI.stroke(saveBtn, C(120, 220, 160), 3)
UI.gradient(saveBtn, C(44, 54, 110), C(18, 22, 50), 90)
local saveText = UI.text(saveBtn, { Text = "⏳ Loading save...", Size = UDim2.new(1, -16, 1, -12), Position = UDim2.fromOffset(8, 6), MaxText = 18 })
local saveState: { state: string, msg: string?, at: number? } = { state = "loading" }
local function ago(t: number?): string
	if not t or t <= 0 then return "" end
	local d = math.max(0, os.time() - t)
	if d < 10 then return " · now" end
	if d < 60 then return (" · %ds ago"):format(d) end
	return (" · %dm ago"):format(math.floor(d / 60))
end
local function showSave()
	local st = saveState.state
	local text, col
	if st == "saved" then
		text, col = "☁️ Saved" .. ago(saveState.at), C(120, 220, 160)
	elseif st == "saving" then
		text, col = "💾 Saving...", C(120, 200, 255)
	elseif st == "unsaved" then
		text, col = "📝 Saving soon...", C(255, 214, 90)
	elseif st == "error" then
		text, col = "⚠️ Save failed, retrying", C(255, 150, 60)
	elseif st == "off" then
		text, col = "⚠️ Saving is off", UI.RED
	else
		text, col = "⏳ Loading save...", C(200, 205, 230)
	end
	saveText.Text = text
	saveStroke.Color = col
end
local warnedOff = false
local function setSave(st: any)
	if type(st) ~= "table" then return end
	saveState = st
	showSave()
	if st.state == "off" and not warnedOff then
		warnedOff = true
		UI.notify("⚠️ " .. tostring(st.msg or "Saving is off for this session."), UI.RED)
	end
end
UI.R:WaitForChild("Save").OnClientEvent:Connect(setSave)
saveBtn.MouseButton1Click:Connect(function()
	if saveState.state == "off" then
		UI.notify("⚠️ " .. tostring(saveState.msg or "Saving is off for this session."), UI.RED)
		return
	end
	local ok, msg = UI.R.SaveNow:InvokeServer()
	UI.notify(tostring(msg or (ok and "💾 Saving..." or "Couldn't save")), ok and C(120, 220, 160) or UI.RED)
end)
task.spawn(function()
	while true do
		task.wait(10)
		showSave()
	end
end)

------------------------------------------------------------------ menu buttons (left side)
local side = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 10), Size = UDim2.fromOffset(92, 530) }, UI.gui)
UI.list(side, 8)
local dots: { [string]: Frame } = {}
local function menuBtn(icon: string, label: string, color: Color3, order: number, fn: () -> ())
	local b = new("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = color, Size = UDim2.fromOffset(88, 66), LayoutOrder = order }, side)
	UI.round(b, 16)
	UI.stroke(b, color:Lerp(Color3.new(0, 0, 0), 0.5), 3)
	UI.gradient(b, Color3.new(1, 1, 1), C(170, 170, 180), 90)
	UI.text(b, { Text = icon, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 4), MaxText = 30 })
	UI.text(b, { Text = label, Size = UDim2.new(1, -6, 0, 18), Position = UDim2.new(0, 3, 1, -22), MaxText = 15 })
	local dot = new("Frame", { BackgroundColor3 = C(255, 50, 60), Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -12, 0, -4), Visible = false, ZIndex = 3 }, b)
	UI.circle(dot)
	UI.stroke(dot, Color3.new(1, 1, 1), 2)
	dots[label] = dot
	b.MouseButton1Click:Connect(fn)
	return b
end
menuBtn("✨", "Summon", C(150, 80, 235), 1, function()
	Summon.open()
end)
menuBtn("🎒", "Heroes", C(60, 130, 240), 2, function()
	Bag.open()
end)
menuBtn("🎫", "Pass", C(230, 70, 190), 3, function()
	Menus.open("Pass")
end)
menuBtn("🎁", "Daily", C(240, 160, 30), 4, function()
	Menus.open("Daily")
end)
menuBtn("🤝", "Trade", C(230, 180, 40), 5, function()
	Menus.open("Trade")
end)
menuBtn("🏆", "Ranks", C(200, 150, 40), 6, function()
	Menus.open("Ranks")
end)
menuBtn("🔑", "Codes", C(40, 180, 150), 7, function()
	Menus.open("Codes")
end)

Battle.onActive(function(active)
	side.Visible = not active
	saveBtn.Visible = not active -- the battle's speed buttons sit there; battles save when they end
end)

------------------------------------------------------------------ world prompts
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local n = prompt.Name
	if n == "Summon" then
		Summon.open(prompt.ObjectText == "LIMITED Event" and "web" or "std")
	elseif n == "Bag" or n == "Team" then
		Bag.open()
	elseif n == "Pass" or n == "Daily" or n == "Codes" or n == "Trade" then
		Menus.open(n)
	end
end)

------------------------------------------------------------------ profile
UI.onProfile(function(p)
	if p.save then setSave(p.save) end
	pills.gems.Text = "💎 " .. UI.fmt(p.gems or 0)
	pills.web.Text = "🕸️ " .. UI.fmt(p.web or 0)
	pills.tickets.Text = "🎟️ " .. tostring(p.tickets or 0)
	pills.dust.Text = "✨ " .. UI.fmt(p.dust or 0)
	pills.shards.Text = "💠 " .. tostring(p.shards or 0)
	devTag.Visible = p.dev == true
	dots.Daily.Visible = p.loginReady == true
	local tier = math.min(UI.Config.PASS_MAX, math.floor((p.pass and p.pass.xp or 0) / UI.Config.PASS_XP))
	local open = false
	for i = 1, tier do
		if not p.pass.cl[tostring(i)] then
			open = true
			break
		end
	end
	dots.Pass.Visible = open
end)
UI.R.Profile.OnClientEvent:Connect(UI.setProfile)

task.spawn(function()
	local p = nil
	for _ = 1, 20 do
		p = UI.R.GetProfile:InvokeServer()
		if p then break end
		task.wait(0.5)
	end
	if not p then return end
	UI.setProfile(p)
	task.wait(1.5)
	UI.notify("🦸 Welcome to Brick Heroes! Spin the wheel, build a team, then step on a battle pad.", UI.GOLD)
	if p.loginReady then
		task.wait(1)
		Menus.open("Daily")
	end
end)
