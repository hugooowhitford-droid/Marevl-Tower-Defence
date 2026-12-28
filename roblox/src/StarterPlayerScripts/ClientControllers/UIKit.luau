--!strict
-- Shared look and helpers for every screen: colours, fonts, buttons, panels, hero cards with live
-- 3D models, toasts, and the player's profile as the server last sent it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Config"))
local HeroBuilder = require(ReplicatedStorage:WaitForChild("Assets"):WaitForChild("HeroBuilder"))
local Animator = require(ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Animator"))

local UI = {}
UI.Config = Config
UI.Remotes = ReplicatedStorage:WaitForChild("Remotes")
UI.me = Players.LocalPlayer
UI.pg = UI.me:WaitForChild("PlayerGui")
UI.profile = nil :: any
UI.view = nil :: any
UI.inMatch = false
UI.quality = 3

local C = Color3.fromRGB
UI.C = C
UI.FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
UI.BODY = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
UI.BOLD = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
UI.NAVY = C(20, 24, 52)
UI.DEEP = C(11, 14, 34)
UI.PANEL = C(28, 34, 72)
UI.GOLD = C(255, 205, 60)
UI.GREEN = C(60, 200, 100)
UI.RED = C(225, 60, 75)
UI.BLUE = C(60, 140, 240)
UI.PURPLE = C(150, 80, 235)
UI.TEAL = C(40, 200, 190)

function UI.gui(name: string): ScreenGui
	return UI.pg:WaitForChild(name) :: ScreenGui
end

----------------------------------------------------------------------------------------------------
-- basics
----------------------------------------------------------------------------------------------------
function UI.new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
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
function UI.grid(o: Instance, cell: Vector2, gap: number): UIGridLayout
	return new("UIGridLayout", { CellSize = UDim2.fromOffset(cell.X, cell.Y), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder }, o)
end

function UI.text(parent: Instance, props: { [string]: any }): TextLabel
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = UI.FONT,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		Size = UDim2.fromScale(1, 1),
	}, parent)
	for k, v in props do
		if k ~= "MaxText" and k ~= "NoStroke" then
			(t :: any)[k] = v
		end
	end
	if t.TextScaled then
		new("UITextSizeConstraint", { MaxTextSize = props.MaxText or 40 }, t)
	end
	if not props.NoStroke then
		new("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Transparency = 0.35 }, t)
	end
	return t
end

function UI.para(parent: Instance, s: string, size: number, color: Color3?, props: { [string]: any }?): TextLabel
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = UI.BODY,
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

UI.click = function() end -- set by the sound controller

function UI.button(parent: Instance, label: string, color: Color3, props: { [string]: any }?): TextButton
	local b = new("TextButton", {
		BackgroundColor3 = color,
		FontFace = UI.FONT,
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
	new("UITextSizeConstraint", { MaxTextSize = 28 }, b)
	local sc = new("UIScale", { Scale = 1 }, b)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.06), { Scale = 0.93 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	b.MouseEnter:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1.04 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1 }):Play()
	end)
	b.Activated:Connect(function()
		UI.click()
	end)
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	return b
end

function UI.setEnabled(b: GuiButton, on: boolean)
	b.Active = on
	b.AutoButtonColor = on
	b.BackgroundTransparency = on and 0 or 0.45
	if b:IsA("TextButton") then
		b.TextTransparency = on and 0 or 0.35
	end
end

function UI.pop(o: GuiObject, from: number?)
	local sc = o:FindFirstChild("PopScale") or new("UIScale", { Name = "PopScale" }, o)
	sc.Scale = from or 0.4
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function UI.tween(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

function UI.hex(h: string?): Color3
	local ok, c = pcall(Color3.fromHex, h or "#ffffff")
	return ok and c or Color3.new(1, 1, 1)
end

function UI.stars(n: number?): string
	n = math.clamp(n or 1, 1, 5)
	return string.rep("★", n) .. string.rep("☆", 5 - n)
end

function UI.rarity(h: any): (string, Color3)
	local r = Config.rarity(h)
	return r.name, UI.hex(r.color)
end

function UI.fmt(n: number): string
	return Config.fmt(n)
end

----------------------------------------------------------------------------------------------------
-- 3D hero pictures (ViewportFrame + WorldModel so the rig's joints work)
----------------------------------------------------------------------------------------------------
local live: { [ViewportFrame]: any } = {}

function UI.heroView(parent: Instance, id: string, opts: { [string]: any }?): ViewportFrame
	local o = opts or {}
	local vf = new("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = C(150, 150, 165),
		LightColor = C(255, 248, 235),
		LightDirection = Vector3.new(-0.6, -1, -0.8),
		ZIndex = o.z or 2,
	}, parent)
	local wm = new("WorldModel", {}, vf)
	local h = Config.HeroById[id]
	local model = HeroBuilder.build(id, { quality = o.quality or (o.animate and 3 or 2), cls = h and h.cls })
	if o.evo then
		model:SetAttribute("Evo", true)
	end
	local height = model:GetAttribute("Height") or 6
	-- heroes face -Z and the camera sits on the -Z side, so turn = 0 looks straight at us
	model:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, o.turn or 0.45, 0))
	if o.dark then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Color = C(12, 12, 22)
				p.Material = Enum.Material.SmoothPlastic
			elseif p:IsA("Light") then
				p:Destroy()
			end
		end
	end
	model.Parent = wm
	local cam = new("Camera", { FieldOfView = o.fov or 30 }, vf)
	vf.CurrentCamera = cam
	local focusY = o.headshot and height * 0.8 or height * 0.52
	local dist = o.headshot and height * 1.0 or height * 2.15
	cam.CFrame = CFrame.lookAt(Vector3.new(0, focusY + height * 0.08, -dist), Vector3.new(0, focusY, 0))
	if o.animate then
		local anim = Animator.new(model, { cframe = model:GetPivot() })
		live[vf] = { anim = anim, spin = o.spin }
		vf.Destroying:Connect(function()
			live[vf] = nil
		end)
	end
	return vf
end

function UI.animateView(vf: ViewportFrame, action: string)
	local l = live[vf]
	if l then
		l.anim:play(action)
	end
end

RunService.RenderStepped:Connect(function(dt)
	for vf, l in live do
		if vf.Parent and vf.Visible then
			if l.spin then
				l.anim.yaw += dt * l.spin
				l.anim.yawTarget = l.anim.yaw
			end
			l.anim:update(dt)
		end
	end
end)

-- a hero card: 3D picture, name, rarity colour, stars and badges
function UI.heroCard(parent: Instance, id: string, opts: { [string]: any }?): TextButton
	local o = opts or {}
	local h = Config.HeroById[id]
	local rname, rcol = UI.rarity(h)
	local card = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = UI.DEEP, Size = o.size or UDim2.fromOffset(110, 140), LayoutOrder = o.order or 0 }, parent)
	UI.round(card, 12)
	local st = UI.stroke(card, o.selected and C(120, 255, 140) or rcol, o.selected and 4 or 3)
	local bg = new("Frame", { BackgroundColor3 = rcol, Size = UDim2.fromScale(1, 1), BackgroundTransparency = o.locked and 0.8 or 0.35, ZIndex = 1 }, card)
	UI.round(bg, 12)
	new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), C(30, 30, 50)), Rotation = 90 }, bg)
	local box = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0.74, 0), Position = UDim2.fromOffset(0, 2), ZIndex = 2 }, card)
	UI.heroView(box, id, { dark = o.locked, headshot = o.headshot, evo = o.evo })
	local bar = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Size = UDim2.new(1, 0, 0.27, 0), Position = UDim2.fromScale(0, 0.73), ZIndex = 3 }, card)
	UI.round(bar, 10)
	UI.text(bar, { Text = o.locked and "???" or h.name, Size = UDim2.new(1, -6, 0.56, 0), Position = UDim2.new(0, 3, 0, 1), MaxText = 18, ZIndex = 3 })
	UI.text(bar, {
		Text = o.cost and ("$" .. UI.fmt(o.cost)) or (o.locked and rname or (o.stars and UI.stars(o.stars) or rname)),
		TextColor3 = o.cost and C(140, 255, 150) or ((o.stars and not o.locked) and C(255, 215, 70) or rcol),
		Size = UDim2.new(1, -6, 0.4, 0),
		Position = UDim2.new(0, 3, 0.56, 0),
		MaxText = 14,
		ZIndex = 3,
	})
	if o.evo then
		local e = new("Frame", { BackgroundColor3 = C(255, 180, 20), Size = UDim2.fromOffset(30, 18), Position = UDim2.fromOffset(4, 4), ZIndex = 4 }, card)
		UI.round(e, 6)
		UI.text(e, { Text = "EVO", ZIndex = 4, MaxText = 12 })
	end
	if o.badge then
		local b = new("Frame", { BackgroundColor3 = o.badgeColor or C(30, 160, 70), Size = UDim2.fromOffset(o.badgeW or 30, 20), Position = UDim2.new(1, -(o.badgeW or 30) - 4, 0, 4), ZIndex = 4 }, card)
		UI.round(b, 8)
		UI.text(b, { Text = o.badge, ZIndex = 4, MaxText = 13 })
	end
	local cls = Config.CLS[h.cls]
	if cls and not o.noClass then
		UI.text(card, { Text = cls.icon, Size = UDim2.fromOffset(20, 20), Position = UDim2.new(0, 4, 0.73, -22), ZIndex = 4 })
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

----------------------------------------------------------------------------------------------------
-- toasts
----------------------------------------------------------------------------------------------------
local toastGui = new("ScreenGui", { Name = "Toasts", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, UI.pg)
local toastHolder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 110), Size = UDim2.fromOffset(520, 220) }, toastGui)
UI.list(toastHolder, 6, false, Enum.HorizontalAlignment.Center)
function UI.notify(msg: string, color: Color3?)
	local t = new("Frame", { BackgroundColor3 = UI.NAVY, BackgroundTransparency = 0.08, Size = UDim2.fromOffset(500, 42) }, toastHolder)
	UI.round(t, 14)
	UI.stroke(t, color or UI.GOLD, 2)
	UI.text(t, { Text = msg, Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), MaxText = 22 })
	UI.pop(t, 0.6)
	task.delay(3, function()
		for _, d in t:GetDescendants() do
			if d:IsA("TextLabel") then
				UI.tween(d, 0.3, { TextTransparency = 1 })
			end
		end
		UI.tween(t, 0.3, { BackgroundTransparency = 1 })
		task.wait(0.32)
		t:Destroy()
	end)
	local kids = {}
	for _, c in toastHolder:GetChildren() do
		if c:IsA("Frame") then
			table.insert(kids, c)
		end
	end
	if #kids > 4 then
		kids[1]:Destroy()
	end
end
UI.Remotes:WaitForChild("Notify").OnClientEvent:Connect(function(msg: string, kind: string?)
	UI.notify(msg, kind == "bad" and UI.RED or (kind == "good" and UI.GREEN or nil))
end)

-- ask the server; failures become a red toast. Returns ok, data.
local Request = UI.Remotes:WaitForChild("Request") :: RemoteFunction
function UI.call(action: string, ...: any): (boolean, any)
	local ok, a, b = pcall(Request.InvokeServer, Request, action, ...)
	if not ok then
		UI.notify("Connection problem, try again.", UI.RED)
		return false, nil
	end
	if not a and type(b) == "string" then
		UI.notify(b, UI.RED)
	end
	return a == true, b
end

----------------------------------------------------------------------------------------------------
-- panels (one open at a time, on its own ScreenGui)
----------------------------------------------------------------------------------------------------
local panels: { [string]: { frame: Frame, gui: ScreenGui, onOpen: (() -> ())?, onClose: (() -> ())? } } = {}
UI.openName = nil :: string?

function UI.closeAll()
	for _, p in panels do
		if p.frame.Visible and p.onClose then
			task.spawn(p.onClose)
		end
		p.frame.Visible = false
		local dim = p.gui:FindFirstChild("Dim") :: GuiObject?
		if dim then
			dim.Visible = false
		end
		if p.gui.Name ~= "MainUI" then
			p.gui.Enabled = false
		end
	end
	UI.openName = nil
end

-- a big framed window with a title bar and a close button; returns the frame and its body
function UI.panel(gui: ScreenGui, name: string, title: string, color: Color3, size: Vector2?): (Frame, Frame)
	local max = size or Vector2.new(1000, 640)
	local dim = gui:FindFirstChild("Dim")
	if not dim then
		dim = new("TextButton", { Name = "Dim", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 4 }, gui)
		;(dim :: TextButton).MouseButton1Click:Connect(UI.closeAll)
	end
	local f = new("Frame", {
		Name = name,
		BackgroundColor3 = UI.NAVY,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.94, 0.86),
		Visible = false,
		ZIndex = 5,
	}, gui)
	new("UISizeConstraint", { MaxSize = max }, f)
	UI.round(f, 20)
	UI.stroke(f, color, 4)
	UI.gradient(f, C(34, 42, 92), C(14, 17, 40), 90)
	local bar = new("Frame", { BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, 54), ZIndex = 5 }, f)
	UI.round(bar, 20)
	UI.gradient(bar, Color3.new(1, 1, 1), C(150, 150, 160), 90)
	new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -20), ZIndex = 5 }, bar)
	UI.text(bar, { Text = title, Size = UDim2.new(1, -140, 0, 38), Position = UDim2.fromOffset(20, 8), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, MaxText = 32 })
	local close = UI.button(bar, "X", UI.RED, { Size = UDim2.fromOffset(46, 42), Position = UDim2.new(1, -56, 0, 6), ZIndex = 7 })
	close.MouseButton1Click:Connect(UI.closeAll)
	local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 64), Size = UDim2.new(1, -28, 1, -76), ZIndex = 5 }, f)
	panels[name] = { frame = f, gui = gui }
	return f, body
end

function UI.onOpen(name: string, fn: () -> ())
	panels[name].onOpen = fn
end
function UI.onClose(name: string, fn: () -> ())
	panels[name].onClose = fn
end

function UI.open(name: string)
	local p = panels[name]
	if not p then
		return
	end
	UI.closeAll()
	p.gui.Enabled = true
	p.frame.Visible = true
	local dim = p.gui:FindFirstChild("Dim") :: GuiObject?
	if dim then
		dim.Visible = true
	end
	UI.openName = name
	UI.pop(p.frame, 0.85)
	if p.onOpen then
		task.spawn(p.onOpen)
	end
end

function UI.isOpen(name: string): boolean
	return UI.openName == name and panels[name] ~= nil and panels[name].frame.Visible
end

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
		local b = UI.button(row, n, C(50, 58, 100), { Size = UDim2.fromOffset(math.max(110, #n * 12), 38), LayoutOrder = i })
		b.MouseButton1Click:Connect(function()
			sel(i)
		end)
		btns[i] = b
	end
	btns[1].BackgroundColor3 = color
	return btns
end

-- a thin progress bar
function UI.bar(parent: Instance, frac: number, color: Color3, props: { [string]: any }?): (Frame, Frame)
	local back = new("Frame", { BackgroundColor3 = C(10, 12, 28), Size = UDim2.new(1, 0, 0, 12) }, parent)
	UI.round(back, 6)
	local fill = new("Frame", { BackgroundColor3 = color, Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1) }, back)
	UI.round(fill, 6)
	for k, v in props or {} do
		(back :: any)[k] = v
	end
	return back, fill
end

----------------------------------------------------------------------------------------------------
-- the profile the server sent last
----------------------------------------------------------------------------------------------------
local listeners: { (any) -> () } = {}
local saveListeners: { (any) -> () } = {}
function UI.onProfile(fn: (any) -> ())
	table.insert(listeners, fn)
	if UI.profile then
		task.spawn(fn, UI.profile)
	end
end
function UI.onSave(fn: (any) -> ())
	table.insert(saveListeners, fn)
end
function UI.applyView(v: any)
	if type(v) ~= "table" then
		return
	end
	if v.saveOnly then
		for _, fn in saveListeners do
			task.spawn(fn, v.saveOnly)
		end
		return
	end
	UI.view = v
	UI.profile = v.p
	UI.quality = v.p.settings and v.p.settings.quality or UI.quality
	for _, fn in listeners do
		task.spawn(fn, v.p)
	end
	for _, fn in saveListeners do
		task.spawn(fn, v.save)
	end
end
UI.Remotes:WaitForChild("Profile").OnClientEvent:Connect(UI.applyView)

return UI
