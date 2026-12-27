-- Shared look and helpers for every screen: colours, buttons, hero cards, panels, toasts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local UI = {}
UI.Config = Config
UI.R = ReplicatedStorage:WaitForChild("Remotes")
UI.HeroModels = ReplicatedStorage:WaitForChild("HeroModels")
UI.me = Players.LocalPlayer
UI.profile = nil :: any
UI.hud = { active = false } :: any

local C = Color3.fromRGB
UI.C = C
UI.FONT = Enum.Font.FredokaOne
UI.NAVY = C(20, 24, 52)
UI.DEEP = C(11, 14, 34)
UI.PANEL = C(28, 34, 72)
UI.GOLD = C(255, 205, 60)
UI.GREEN = C(60, 200, 100)
UI.RED = C(225, 60, 75)
UI.BLUE = C(60, 140, 240)
UI.PURPLE = C(150, 80, 235)

------------------------------------------------------------------ basics
function UI.new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then o.Parent = parent end
	return o
end
local new = UI.new

function UI.round(o: Instance, r: number?)
	new("UICorner", { CornerRadius = UDim.new(0, r or 12) }, o)
end
function UI.circle(o: Instance)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, o)
end
function UI.stroke(o: Instance, color: Color3, t: number?, transp: number?): UIStroke
	return new("UIStroke", { Color = color, Thickness = t or 3, Transparency = transp or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
function UI.gradient(o: Instance, a: Color3, b: Color3, rot: number?): UIGradient
	return new("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rot or 90 }, o)
end
function UI.pad(o: Instance, n: number)
	new("UIPadding", { PaddingTop = UDim.new(0, n), PaddingBottom = UDim.new(0, n), PaddingLeft = UDim.new(0, n), PaddingRight = UDim.new(0, n) }, o)
end
function UI.list(o: Instance, gap: number, horizontal: boolean?, align: Enum.HorizontalAlignment?): UIListLayout
	return new("UIListLayout", {
		Padding = UDim.new(0, gap),
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		VerticalAlignment = horizontal and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, o)
end

function UI.text(parent: Instance, props: { [string]: any }): TextLabel
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		Font = UI.FONT,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		Size = UDim2.fromScale(1, 1),
	}, parent)
	for k, v in props do
		if k ~= "MaxText" then (t :: any)[k] = v end
	end
	if t.TextScaled then new("UITextSizeConstraint", { MaxTextSize = props.MaxText or 40 }, t) end
	new("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Transparency = 0.35 }, t)
	return t
end
-- plain wrapped text for descriptions
function UI.para(parent: Instance, s: string, size: number, color: Color3?, props: { [string]: any }?): TextLabel
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = s,
		TextSize = size,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = color or C(215, 222, 245),
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
		RichText = true,
	}, parent)
	for k, v in props or {} do
		(t :: any)[k] = v
	end
	return t
end

-- a chunky button with a shine and a pop when pressed
function UI.button(parent: Instance, label: string, color: Color3, props: { [string]: any }?): TextButton
	local b = new("TextButton", {
		BackgroundColor3 = color,
		Font = UI.FONT,
		Text = label,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		AutoButtonColor = true,
		Size = UDim2.fromOffset(160, 44),
	}, parent)
	UI.round(b, 12)
	UI.stroke(b, color:Lerp(Color3.new(0, 0, 0), 0.5), 3)
	UI.gradient(b, Color3.new(1, 1, 1), C(190, 190, 200), 90)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
	new("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, b)
	new("UITextSizeConstraint", { MaxTextSize = 30 }, b)
	local sc = new("UIScale", { Scale = 1 }, b)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.06), { Scale = 0.93 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	b.MouseLeave:Connect(function()
		sc.Scale = 1
	end)
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	return b
end

function UI.setEnabled(b: TextButton, on: boolean)
	b.Active = on
	b.AutoButtonColor = on
	b.BackgroundTransparency = on and 0 or 0.45
	b.TextTransparency = on and 0 or 0.35
end

function UI.pop(o: GuiObject, from: number?)
	local sc = o:FindFirstChild("PopScale") or new("UIScale", { Name = "PopScale" }, o)
	sc.Scale = from or 0.4
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

UI.gui = new("ScreenGui", {
	Name = "BrickHeroesUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
}, UI.me:WaitForChild("PlayerGui"))
-- full-screen overlays (summon cutscenes) sit above everything
UI.top = new("ScreenGui", { Name = "BrickHeroesTop", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, UI.me:WaitForChild("PlayerGui"))

------------------------------------------------------------------ 3D hero pictures
local function darken(m: Instance)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Color = C(12, 12, 22)
			p.Material = Enum.Material.SmoothPlastic
			if p:IsA("MeshPart") then p.TextureID = "" end
		elseif p:IsA("SpecialMesh") then
			p.TextureId = ""
		elseif p:IsA("Decal") or p:IsA("Light") or p:IsA("ParticleEmitter") or p:IsA("Shirt") or p:IsA("Pants") or p:IsA("ShirtGraphic") or p:IsA("SurfaceAppearance") then
			p:Destroy()
		end
	end
end

local spinning: { [ViewportFrame]: { model: Model, base: CFrame, speed: number } } = {}
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for vf, s in spinning do
		if not vf.Parent then
			spinning[vf] = nil
		elseif vf.Visible then
			s.model:PivotTo(s.base * CFrame.Angles(0, t * s.speed, 0))
		end
	end
end)

local function fill(vf: ViewportFrame, id: string, opts: { [string]: any })
	local tpl = UI.HeroModels:FindFirstChild(id)
	if not tpl then return false end
	local m = tpl:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Script") then d:Destroy() end
	end
	local ring = m:FindFirstChild("RarityRing")
	if ring and not opts.ring then ring:Destroy() end
	if opts.dark then darken(m) end
	local base = CFrame.Angles(0, math.pi + (opts.turn or 0.35), 0)
	m:PivotTo(base)
	m.Parent = vf
	local cf, size = m:GetBoundingBox()
	local h = math.max(size.Y, size.X * 0.9, 4)
	local cam = new("Camera", { FieldOfView = 30 }, vf)
	local zoom = opts.zoom or 1
	local dist = h / (2 * math.tan(math.rad(15))) * 1.08 / zoom
	local centre = cf.Position + Vector3.new(0, opts.headshot and size.Y * 0.28 or 0, 0)
	if opts.headshot then dist *= 0.45 end
	cam.CFrame = CFrame.lookAt(centre + Vector3.new(0, h * 0.06, -dist), centre)
	vf.CurrentCamera = cam
	if opts.spin then spinning[vf] = { model = m, base = base, speed = opts.spin } end
	return true
end

-- a 3D picture of a hero. Models stream in from the server; the picture fills in when it arrives.
function UI.heroView(parent: Instance, id: string, opts: { [string]: any }?): ViewportFrame
	local o = opts or {}
	local vf = new("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = C(170, 170, 185),
		LightColor = C(255, 248, 235),
		LightDirection = Vector3.new(-0.6, -1, -0.8),
	}, parent)
	if not fill(vf, id, o) then
		local hero = Config.HeroById[id]
		local wait = UI.text(vf, { Text = hero and Config.Classes[hero.class].icon or "?", Size = UDim2.fromScale(0.5, 0.5), Position = UDim2.fromScale(0.25, 0.25), TextTransparency = 0.3 })
		local conn
		conn = UI.HeroModels.ChildAdded:Connect(function(c)
			if c.Name == id then
				conn:Disconnect()
				if vf.Parent then
					wait:Destroy()
					fill(vf, id, o)
				end
			end
		end)
		vf.Destroying:Connect(function()
			conn:Disconnect()
		end)
	end
	return vf
end

function UI.stars(n: number?): string
	n = math.clamp(n or 1, 1, 5)
	return string.rep("★", n) .. string.rep("☆", 5 - n)
end

function UI.rarityOf(hero: any)
	return Config.Rarities[hero.rarity] or Config.Rarities[1]
end

-- a hero card: 3D picture, name, rarity colour, stars, badge
function UI.heroCard(parent: Instance, id: string, opts: { [string]: any }?): TextButton
	local o = opts or {}
	local hero = Config.HeroById[id]
	local rar = UI.rarityOf(hero)
	local card = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = UI.DEEP, Size = o.size or UDim2.fromOffset(110, 140), LayoutOrder = o.order or 0 }, parent)
	UI.round(card, 12)
	local st = UI.stroke(card, o.selected and C(120, 255, 140) or rar.color, o.selected and 4 or 3)
	local bg = new("Frame", { BackgroundColor3 = rar.color, Size = UDim2.fromScale(1, 1), BackgroundTransparency = o.locked and 0.8 or 0.35, ZIndex = 0 }, card)
	UI.round(bg, 12)
	new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), C(30, 30, 50)), Rotation = 90, Transparency = NumberSequence.new(0, 0.1) }, bg)
	local box = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0.74, 0), Position = UDim2.fromOffset(0, 2) }, card)
	UI.heroView(box, id, { dark = o.locked, headshot = o.headshot })
	local nameBar = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Size = UDim2.new(1, 0, 0.27, 0), Position = UDim2.fromScale(0, 0.73) }, card)
	UI.round(nameBar, 10)
	UI.text(nameBar, { Text = o.locked and "???" or hero.name, Size = UDim2.new(1, -6, 0.56, 0), Position = UDim2.new(0, 3, 0, 1), MaxText = 18 })
	UI.text(nameBar, {
		Text = o.locked and rar.name or (o.stars and UI.stars(o.stars) or rar.name),
		TextColor3 = o.stars and not o.locked and C(255, 215, 70) or rar.color,
		Size = UDim2.new(1, -6, 0.4, 0),
		Position = UDim2.new(0, 3, 0.56, 0),
		MaxText = 14,
	})
	if o.evo then
		local e = new("Frame", { BackgroundColor3 = C(255, 180, 20), Size = UDim2.fromOffset(26, 20), Position = UDim2.fromOffset(4, 4), ZIndex = 3 }, card)
		UI.round(e, 6)
		UI.text(e, { Text = "EVO", ZIndex = 3, MaxText = 12 })
	end
	if o.badge then
		local b = new("Frame", { BackgroundColor3 = o.badgeColor or C(30, 160, 70), Size = UDim2.fromOffset(o.badgeW or 30, 22), Position = UDim2.new(1, -(o.badgeW or 30) - 4, 0, 4), ZIndex = 3 }, card)
		UI.round(b, 8)
		UI.text(b, { Text = o.badge, ZIndex = 3, MaxText = 14 })
	end
	local cls = Config.Classes[hero.class]
	if cls and not o.noClass then
		UI.text(card, { Text = cls.icon, Size = UDim2.fromOffset(20, 20), Position = UDim2.new(0, 4, 0.73, -22), ZIndex = 3 })
	end
	card:SetAttribute("HeroId", id)
	card.MouseEnter:Connect(function()
		st.Thickness += 1
	end)
	card.MouseLeave:Connect(function()
		st.Thickness = o.selected and 4 or 3
	end)
	return card
end

------------------------------------------------------------------ toasts
local toastHolder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(520, 220), ZIndex = 50 }, UI.gui)
UI.list(toastHolder, 6, false, Enum.HorizontalAlignment.Center)
function UI.notify(msg: string, color: Color3?)
	local t = new("Frame", { BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.08, Size = UDim2.fromOffset(500, 42), ZIndex = 50 }, toastHolder)
	UI.round(t, 14)
	UI.stroke(t, color or UI.GOLD, 2)
	UI.text(t, { Text = msg, Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), ZIndex = 51, MaxText = 22 })
	UI.pop(t, 0.6)
	task.delay(3, function()
		for _, d in t:GetDescendants() do
			if d:IsA("TextLabel") then TweenService:Create(d, TweenInfo.new(0.3), { TextTransparency = 1 }):Play() end
		end
		TweenService:Create(t, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		task.wait(0.32)
		t:Destroy()
	end)
	local kids = {}
	for _, c in toastHolder:GetChildren() do
		if c:IsA("Frame") then table.insert(kids, c) end
	end
	if #kids > 4 then kids[1]:Destroy() end
end
UI.R:WaitForChild("Notify").OnClientEvent:Connect(UI.notify)

-- show a server reply ({ ok, msg }) as a toast
function UI.reply(res: any, good: string?)
	if type(res) ~= "table" then return false end
	if res.msg then
		UI.notify(res.msg, res.ok and UI.GREEN or UI.RED)
	elseif res.ok and good then
		UI.notify(good, UI.GREEN)
	end
	return res.ok == true
end

------------------------------------------------------------------ panels
local panels: { [string]: { frame: Frame, onOpen: (() -> ())? } } = {}
local dim = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 4 }, UI.gui)
UI.openName = nil :: string?

function UI.closeAll()
	for _, p in panels do
		p.frame.Visible = false
	end
	dim.Visible = false
	UI.openName = nil
end
dim.MouseButton1Click:Connect(UI.closeAll)

-- a big framed window with a title bar and a close button; returns the frame and its body
function UI.panel(name: string, title: string, color: Color3, size: Vector2?): (Frame, Frame)
	local max = size or Vector2.new(980, 620)
	local f = new("Frame", {
		Name = name,
		BackgroundColor3 = UI.NAVY,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.94, 0.86),
		Visible = false,
		ZIndex = 5,
	}, UI.gui)
	new("UISizeConstraint", { MaxSize = max }, f)
	UI.round(f, 20)
	UI.stroke(f, color, 4)
	UI.gradient(f, C(34, 42, 92), C(14, 17, 40), 90)
	local bar = new("Frame", { BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, 54), ZIndex = 5 }, f)
	UI.round(bar, 20)
	UI.gradient(bar, Color3.new(1, 1, 1), C(150, 150, 160), 90)
	new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -20), ZIndex = 5 }, bar)
	UI.text(bar, { Text = title, Size = UDim2.new(1, -140, 0, 38), Position = UDim2.fromOffset(20, 8), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, MaxText = 32 })
	local close = UI.button(bar, "✖", UI.RED, { Size = UDim2.fromOffset(46, 42), Position = UDim2.new(1, -56, 0, 6), ZIndex = 7 })
	close.MouseButton1Click:Connect(UI.closeAll)
	local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 64), Size = UDim2.new(1, -28, 1, -76), ZIndex = 5 }, f)
	panels[name] = { frame = f }
	return f, body
end

function UI.onOpen(name: string, fn: () -> ())
	panels[name].onOpen = fn
end

function UI.open(name: string)
	if UI.hud.active and name ~= "Battle" and name ~= "Trade" then
		-- menus are lobby-only, apart from looking at your heroes
		if name ~= "Bag" then
			UI.notify("Finish the battle first!")
			return
		end
	end
	for n, p in panels do
		if n ~= name then p.frame.Visible = false end
	end
	local p = panels[name]
	if not p then return end
	p.frame.Visible = true
	dim.Visible = true
	UI.openName = name
	UI.pop(p.frame, 0.85)
	if p.onOpen then task.spawn(p.onOpen) end
end

function UI.isOpen(name: string): boolean
	return UI.openName == name and panels[name] ~= nil and panels[name].frame.Visible
end

-- tabs: a row of buttons, one selected at a time
function UI.tabs(parent: Instance, names: { string }, color: Color3, onPick: (number) -> (), props: { [string]: any }?): { TextButton }
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42) }, parent)
	for k, v in props or {} do
		(row :: any)[k] = v
	end
	UI.list(row, 8, true)
	local btns = {}
	local function sel(i: number)
		for j, b in btns do
			b.BackgroundColor3 = j == i and color or C(50, 58, 100)
		end
		onPick(i)
	end
	for i, n in names do
		local b = UI.button(row, n, C(50, 58, 100), { Size = UDim2.fromOffset(math.max(110, #n * 11), 38), LayoutOrder = i })
		b.MouseButton1Click:Connect(function()
			sel(i)
		end)
		btns[i] = b
	end
	btns[1].BackgroundColor3 = color
	return btns
end

------------------------------------------------------------------ profile updates
local listeners: { (any) -> () } = {}
function UI.onProfile(fn: (any) -> ())
	table.insert(listeners, fn)
	if UI.profile then task.spawn(fn, UI.profile) end
end
function UI.setProfile(p: any)
	if not p then return end
	UI.profile = p
	for _, fn in listeners do
		task.spawn(fn, p)
	end
end

function UI.heroTeamCounts(): { [string]: number }
	return UI.profile and Config.teamCounts(UI.profile.team) or {}
end

function UI.fmt(n: number): string
	return Config.fmt(n)
end

return UI
