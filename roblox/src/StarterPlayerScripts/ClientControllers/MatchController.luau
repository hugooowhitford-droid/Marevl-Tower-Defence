--!strict
-- The battle on the client: builds the chapter map, runs the camera, draws heroes and enemies,
-- turns server events into animation and effects, and handles placing and selecting heroes.
-- Nothing here decides an outcome: every action is a request the server checks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Config = require(Modules:WaitForChild("Config"))
local MapPath = require(Modules:WaitForChild("MapPath"))
local Stats = require(Modules:WaitForChild("Stats"))
local HeroBuilder = require(Assets:WaitForChild("HeroBuilder"))
local CreatureBuilder = require(Assets:WaitForChild("CreatureBuilder"))
local Animator = require(Assets:WaitForChild("Animator"))
local MapBuilder = require(Assets:WaitForChild("MapBuilder"))
local VFX = require(ReplicatedStorage:WaitForChild("Effects"):WaitForChild("VFX"))
local UI = require(script.Parent:WaitForChild("UIKit"))
local Sound = require(script.Parent:WaitForChild("SoundController"))

local Match = {}
Match.active = false
Match.hud = nil :: any -- MatchHUD, set by Main
Match.onState = nil :: ((boolean) -> ())?

local me = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local V3, CF = Vector3.new, CFrame.new

type Unit = { uid: number, anchor: Model, model: Model?, anim: any, hero: any, owner: number, pos: Vector3, ice: Model?, ring: BasePart? }
type Enemy = {
	id: number,
	kind: string,
	model: Model,
	anim: any,
	maxHp: number,
	hp: number,
	spd: number,
	sd: number,
	st: number,
	vd: number,
	fly: boolean,
	hidden: boolean,
	boss: boolean,
	flags: number,
	bar: BillboardGui?,
	fill: Frame?,
	ice: Model?,
	key: string,
	height: number,
	pos: Vector3,
	dying: boolean,
}

local S: any = nil -- the current battle's state

----------------------------------------------------------------------------------------------------
-- small helpers
----------------------------------------------------------------------------------------------------
local function quality(): number
	return UI.quality or 3
end

local function heroQuality(): number
	local q = quality()
	return q >= 3 and 3 or (q == 2 and 2 or 1)
end

local function shake(amount: number)
	if UI.profile and UI.profile.settings and UI.profile.settings.shake == false then
		return
	end
	S.shake = math.max(S.shake, amount)
end

----------------------------------------------------------------------------------------------------
-- camera
----------------------------------------------------------------------------------------------------
local function cameraStep(dt: number)
	local c = S.cam
	-- keyboard pan and turn
	local move = V3()
	if not UserInputService:GetFocusedTextBox() then
		if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then
			move += V3(0, 0, -1)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
			move += V3(0, 0, 1)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
			move += V3(-1, 0, 0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
			move += V3(1, 0, 0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Q) then
			c.yaw += dt * 1.6
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.E) then
			c.yaw -= dt * 1.6
		end
	end
	if move.Magnitude > 0 then
		local r = CFrame.Angles(0, c.yaw, 0)
		c.focus += r:VectorToWorldSpace(move.Unit) * dt * (40 + c.dist * 0.5)
	end
	local o = S.origin
	local hw, hd = Config.COLS * Config.CELL / 2 + 10, Config.ROWS * Config.CELL / 2 + 10
	c.focus = V3(math.clamp(c.focus.X, o.X - hw, o.X + hw), o.Y, math.clamp(c.focus.Z, o.Z - hd, o.Z + hd))
	c.dist += (c.zoom - c.dist) * math.min(1, dt * 8)
	local focus = c.focus
	local dist, pitch = c.dist, c.pitch
	-- cinematic override (boss intros, Ultimates)
	if S.cine and os.clock() < S.cine.untilT then
		local k = math.min(1, (os.clock() - S.cine.start) / 0.5)
		focus = focus:Lerp(S.cine.focus, k)
		dist = dist + (S.cine.dist - dist) * k
		pitch = pitch + (math.rad(32) - pitch) * k
	elseif S.cine then
		S.cine = nil
	end
	local rot = CFrame.Angles(0, c.yaw, 0) * CFrame.Angles(-pitch, 0, 0)
	local pos = focus + rot:VectorToWorldSpace(V3(0, 0, dist))
	local cf = CFrame.lookAt(pos, focus)
	if S.shake > 0.01 then
		cf *= CFrame.new((math.random() - 0.5) * S.shake, (math.random() - 0.5) * S.shake, 0)
		S.shake *= math.exp(-dt * 9)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = cf
	camera.FieldOfView = 55
end

local function cinematic(focus: Vector3, dist: number, dur: number)
	S.cine = { focus = focus, dist = dist, start = os.clock(), untilT = os.clock() + dur }
end

----------------------------------------------------------------------------------------------------
-- heroes
----------------------------------------------------------------------------------------------------
local function unitFacingDefault(pos: Vector3): Vector3
	-- face the closest bit of road
	local best, bd = pos + V3(0, 0, -1), math.huge
	for d = 0, S.path.len, 4 do
		local p = S.path:at(d)
		local dist = (p - pos).Magnitude
		if dist < bd then
			best, bd = p, dist
		end
	end
	return best
end

local function addUnit(anchor: Model)
	local uid = anchor:GetAttribute("Uid") :: number?
	local heroId = anchor:GetAttribute("Hero") :: string?
	if not uid or not heroId or not S then
		return
	end
	local h = Config.HeroById[heroId]
	local a = anchor:WaitForChild("Anchor", 5) :: BasePart?
	if not a or not h then
		return
	end
	local pos = V3(a.Position.X, S.origin.Y, a.Position.Z)
	local model = HeroBuilder.build(heroId, { quality = heroQuality(), cls = h.cls })
	if anchor:GetAttribute("Evo") then
		model:SetAttribute("Evo", true)
	end
	local base = CF(pos)
	model:PivotTo(base)
	model.Name = "Hero"
	model.Parent = anchor
	local anim = Animator.new(model, { cframe = base })
	anim:face(unitFacingDefault(pos), true)
	anim:play("place")
	local u: Unit = { uid = uid, anchor = anchor, model = model, anim = anim, hero = h, owner = anchor:GetAttribute("Owner") :: number, pos = pos }
	S.units[uid] = u
	-- dust ring and a thump when it lands
	task.delay(0.25, function()
		if S and S.units[uid] then
			VFX.ring(pos, 5, Color3.fromRGB(230, 220, 200), 0.35)
			VFX.burst(pos + V3(0, 0.5, 0), Color3.fromRGB(220, 210, 190), 10, 8, 0.8, VFX.TEX.smoke, 0.5)
			Sound.play("place", pos)
		end
	end)
	-- a name tag on teammates' heroes
	if u.owner ~= me.UserId then
		local bb = UI.new("BillboardGui", { Size = UDim2.fromOffset(120, 22), StudsOffsetWorldSpace = V3(0, (model:GetAttribute("Height") or 6) + 1.2, 0), AlwaysOnTop = false, MaxDistance = 90, LightInfluence = 0 }, model)
		bb.Adornee = model.PrimaryPart
		UI.text(bb, { Text = tostring(anchor:GetAttribute("OwnerName") or ""), TextColor3 = Color3.fromRGB(180, 220, 255), MaxText = 16 })
	end
	anchor:GetAttributeChangedSignal("Level"):Connect(function()
		if S and S.units[uid] then
			anim:play("upgrade")
			VFX.pillar(pos, Color3.fromRGB(255, 220, 80), 14, 0.6)
			Sound.play("upgrade", pos)
		end
	end)
	if Match.hud then
		Match.hud.unitAdded(u)
	end
end

local function removeUnit(anchor: Model)
	if not S then
		return
	end
	for uid, u in S.units do
		if u.anchor == anchor then
			S.units[uid] = nil
			if S.selected == uid then
				Match.select(nil)
			end
			VFX.burst(u.pos + V3(0, 2, 0), Color3.fromRGB(255, 220, 120), 18, 10, 0.8)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- enemies
----------------------------------------------------------------------------------------------------
local function enemyKey(ev: any): string
	return (ev.t == "boss" and ("boss:" .. tostring(ev.n)) or ev.t) .. "|" .. tostring(ev.c) .. "|" .. tostring(ev.sz)
end

local function makeBar(model: Model, height: number, boss: boolean): (BillboardGui, Frame)
	local bb = UI.new("BillboardGui", { Size = UDim2.fromOffset(boss and 0 or 46, 7), StudsOffsetWorldSpace = V3(0, height + 0.8, 0), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 160, Enabled = false }, model)
	bb.Adornee = model.PrimaryPart
	local back = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(20, 10, 15), Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, bb)
	UI.round(back, 3)
	local fill = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(255, 70, 80), Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, back)
	UI.round(fill, 3)
	return bb, fill
end

local function spawnEnemy(ev: any)
	local key = enemyKey(ev)
	local pool = S.pool[key]
	local model: Model? = pool and table.remove(pool) or nil
	if not model then
		local q = quality()
		if ev.t == "boss" then
			model = CreatureBuilder.build("boss", { boss = ev.n, color = ev.c, quality = q })
		else
			model = CreatureBuilder.build(ev.t, { color = ev.c, size = ev.sz, quality = q >= 3 and 3 or 2 })
		end
	end
	local m = model :: Model
	if ev.t == "boss" then
		m:SetAttribute("BossName", ev.n)
	end
	local height = m:GetAttribute("Height") or 4
	local d = ev.d or 0
	local pos, dir = S.path:at(d)
	local fly = ev.fly == true
	local base = CFrame.lookAt(pos + V3(0, fly and 4 or 0.35, 0), pos + V3(0, fly and 4 or 0.35, 0) + dir)
	m:PivotTo(base)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Root" and p.Name ~= "Hitbox" and not p:GetAttribute("Bone") then
			if p.Transparency < 1 or p:GetAttribute("BaseT") ~= nil then
				local baseT = p:GetAttribute("BaseT")
				if baseT == nil then
					p:SetAttribute("BaseT", p.Transparency)
					baseT = p.Transparency
				end
				p.Transparency = ev.hid and math.max(baseT :: number, 0.6) or baseT :: number
			end
		end
	end
	m.Parent = S.enemyFolder
	local anim = Animator.new(m, { cframe = base, gait = m:GetAttribute("Gait"), scale = (ev.sz or 1) * (ev.t == "boss" and 1.6 or 1.15) })
	local bar, fill = m:FindFirstChild("HpBar") :: BillboardGui?, nil
	if bar then
		fill = bar:FindFirstChild("Frame") and (bar:FindFirstChild("Frame") :: Frame):FindFirstChild("Frame") :: Frame
	else
		bar, fill = makeBar(m, height, ev.t == "boss")
		bar.Name = "HpBar"
	end
	;(bar :: BillboardGui).Enabled = false
	;(fill :: Frame).Size = UDim2.fromScale(1, 1)
	local e: Enemy = {
		id = ev.id,
		kind = ev.t,
		model = m,
		anim = anim,
		maxHp = ev.hp,
		hp = ev.hp,
		spd = ev.spd,
		sd = d,
		st = os.clock(),
		vd = d,
		fly = fly,
		hidden = ev.hid == true,
		boss = ev.t == "boss",
		flags = 0,
		bar = bar,
		fill = fill,
		key = key,
		height = height,
		pos = pos,
		dying = false,
	}
	S.enemies[ev.id] = e
	-- rising out of the rift
	if d < 1 then
		VFX.burst(pos + V3(0, 2, 0), Color3.fromRGB(190, 90, 255), 8, 8, 0.7)
	end
end

local function recycle(e: Enemy)
	S.enemies[e.id] = nil
	if e.ice then
		e.ice:Destroy()
	end
	e.model.Parent = nil
	local pool = S.pool[e.key]
	if not pool then
		pool = {}
		S.pool[e.key] = pool
	end
	if #pool < 12 then
		table.insert(pool, e.model)
	else
		e.model:Destroy()
	end
end

local function killEnemy(e: Enemy, reward: number?)
	if e.dying then
		return
	end
	e.dying = true
	local at = e.pos + V3(0, e.height * 0.5, 0)
	VFX.burst(at, Color3.fromRGB(200, 120, 255), e.boss and 60 or 12, e.boss and 30 or 14, e.boss and 1.6 or 0.8)
	if reward then
		VFX.coins(e.pos, e.boss and 6 or 2)
	end
	Sound.play(e.boss and "bigboom" or "die", at)
	if e.boss then
		VFX.explosion(at, 12, Color3.fromRGB(255, 200, 80), true)
		shake(2.2)
		cinematic(e.pos, 45, 2.2)
		if Match.hud then
			Match.hud.bossHp(0)
			Match.hud.banner(tostring(e.model:GetAttribute("BossName") or "BOSS") .. " DEFEATED!", Color3.fromRGB(255, 210, 80))
		end
		Sound.musicTrack("music_battle")
	end
	-- shrink and sink
	local m = e.model
	local base = m:GetPivot()
	local t0 = os.clock()
	local dur = e.boss and 1.4 or 0.35
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.min(1, (os.clock() - t0) / dur)
		m:PivotTo(base * CF(0, -k * e.height * 0.6, 0) * CFrame.Angles(k * 0.6, 0, 0))
		if k >= 1 then
			conn:Disconnect()
			if S then
				recycle(e)
			else
				m:Destroy()
			end
		end
	end)
end

local FLAG_STUN, FLAG_SLOW, FLAG_SHIELD = 1, 2, 4

local function applySnapshot(t: number, b: buffer)
	local n = buffer.len(b) // 8
	local now = os.clock()
	for i = 0, n - 1 do
		local o = i * 8
		local id = buffer.readu32(b, o)
		local e = S.enemies[id]
		if e and not e.dying then
			e.sd = buffer.readu16(b, o + 4) / 10
			e.st = now
			local hp = buffer.readu8(b, o + 6) / 255
			if hp < 0.999 and e.bar and not e.boss then
				e.bar.Enabled = true
			end
			if e.fill and math.abs(hp - e.hp / e.maxHp) > 0.001 then
				e.fill.Size = UDim2.fromScale(hp, 1)
			end
			e.hp = hp * e.maxHp
			e.flags = buffer.readu8(b, o + 7)
			e.hidden = bit32.band(e.flags, 8) ~= 0
		end
	end
	local _ = t
end

local function enemiesStep(dt: number)
	local now = os.clock()
	for _, e in S.enemies do
		if e.dying then
			continue
		end
		local stunned = bit32.band(e.flags, FLAG_STUN) ~= 0
		local speed = e.spd * (bit32.band(e.flags, FLAG_SLOW) ~= 0 and 0.65 or 1) * ((stunned and not e.boss) and 0 or 1) * S.speed
		local predicted = e.sd + speed * math.min(now - e.st, 0.3)
		e.vd += (predicted - e.vd) * math.min(1, dt * 10)
		local pos, dir = S.path:at(e.vd)
		e.pos = pos
		local y = e.fly and 4 or 0.35
		local p = pos + V3(0, y, 0)
		e.anim:setBase(CFrame.lookAt(p, p + dir))
		e.anim.yawTarget = math.atan2(-dir.X, -dir.Z)
		e.anim.speed = stunned and 0 or speed
		e.anim:setLoop(stunned and "stun" or nil)
		e.anim:update(dt * (stunned and 0.2 or 1))
		-- shield bubble glow while the boss shield is up
		if e.boss then
			local sh = bit32.band(e.flags, FLAG_SHIELD) ~= 0
			local bubble = e.model:FindFirstChild("Bubble") :: BasePart?
			if sh and not bubble then
				local b = Instance.new("Part")
				b.Name = "Bubble"
				b.Shape = Enum.PartType.Ball
				b.Size = V3(e.height * 1.4, e.height * 1.4, e.height * 1.4)
				b.Material = Enum.Material.ForceField
				b.Color = Color3.fromRGB(255, 220, 120)
				b.Anchored = true
				b.CanCollide = false
				b.CanQuery = false
				b.Parent = e.model
				bubble = b
			elseif not sh and bubble then
				bubble:Destroy()
				bubble = nil
			end
			if bubble then
				bubble.CFrame = CF(p + V3(0, e.height * 0.5, 0))
			end
			if Match.hud then
				Match.hud.bossHp(e.hp / e.maxHp)
			end
		end
	end
end

----------------------------------------------------------------------------------------------------
-- events from the server
----------------------------------------------------------------------------------------------------
local function unitAt(uid: number?): Unit?
	return uid and S.units[uid] or nil
end

local function muzzle(u: Unit): Vector3
	local m = u.model
	if m then
		local a = m:FindFirstChild("Muzzle", true)
		if a and a:IsA("Attachment") then
			return a.WorldPosition
		elseif a and a:IsA("BasePart") then
			return a.Position
		end
		local h = m:GetAttribute("Height") or 6
		return u.pos + V3(0, h * 0.6, 0)
	end
	return u.pos + V3(0, 4, 0)
end

local function enemyChest(id: number?): Vector3?
	-- projectiles keep asking for a moment after the battle closes
	if not S then
		return nil
	end
	local e = id and S.enemies[id]
	if e then
		return e.pos + V3(0, (e.fly and 4 or 0.35) + e.height * 0.5, 0)
	end
	return nil
end

local HANDLERS: { [string]: (ev: any) -> () } = {}

HANDLERS.spawn = spawnEnemy

HANDLERS.die = function(ev)
	local e = S.enemies[ev.id]
	if e then
		killEnemy(e, ev.rw)
	end
end

HANDLERS.leak = function(ev)
	local e = S.enemies[ev.id]
	local gate = S.path.points[#S.path.points]
	VFX.explosion(gate + V3(0, 4, 0), 6, Color3.fromRGB(255, 60, 60))
	VFX.text(gate + V3(0, 9, 0), "-" .. tostring(ev.dmg) .. " HP", "#ff4d5e", 1.3, true)
	Sound.play("leak", gate)
	shake(1.2)
	if e then
		recycle(e)
	end
	if Match.hud then
		Match.hud.flashHp()
	end
end

local function faceAndAttack(u: Unit, targetId: number?)
	local at = enemyChest(targetId)
	if at then
		u.anim:face(at)
	end
	u.anim:play("attack", { rate = 0.5 })
end

HANDLERS.atk = function(ev)
	local u = unitAt(ev.u)
	if not u then
		return
	end
	faceAndAttack(u, ev.e)
	local col = VFX.hex(ev.c)
	local s = ev.s
	local from = muzzle(u)
	local id = ev.e
	if s == "shot" then
		local last = enemyChest(id) or from
		task.delay(0.08, function()
			VFX.projectile(muzzle(u), function()
				last = enemyChest(id) or last
				return last
			end, math.max(0.05, (ev.ft or 0.2) - 0.08), col, "bolt")
		end)
		Sound.play("shot", from)
	elseif s == "lob" then
		local last = enemyChest(id) or from
		VFX.projectile(from, function()
			last = enemyChest(id) or last
			return last
		end, ev.ft or 0.4, col, u.hero.cls == "splash" and "bomb" or "orb")
		task.delay(ev.ft or 0.4, function()
			if S then
				VFX.explosion(last, ev.r or 4, col)
				Sound.play("boom", last)
			end
		end)
	elseif s == "beam" or s == "bigbeam" then
		local to = enemyChest(id)
		if to then
			VFX.beam(from, to, col, s == "bigbeam" and 2.2 or 0.45, s == "bigbeam" and 0.5 or 0.18)
			if s == "bigbeam" then
				VFX.explosion(to, 5, Color3.new(1, 1, 1), true)
				shake(1.5)
			end
		end
		Sound.play("beam", from)
	elseif s == "chain" then
		local prev = from
		for _, eid in ev.ids or {} do
			local to = enemyChest(eid)
			if to then
				VFX.bolt(prev, to, col)
				prev = to
			end
		end
		Sound.play("zap", from)
	elseif s == "melee" then
		task.delay(0.12, function()
			if S then
				VFX.ring(u.pos, ev.r or 8, col, 0.25)
			end
		end)
		Sound.play("slam", u.pos)
	elseif s == "pulse" then
		VFX.ring(u.pos, ev.r or 10, Color3.fromRGB(190, 225, 255), 0.45)
		Sound.play("freeze", u.pos)
	end
end

HANDLERS.ult = function(ev)
	local u = unitAt(ev.u)
	if not u then
		return
	end
	u.anim:play("ult")
	local col = VFX.hex(ev.c)
	VFX.magicCircle(u.pos, 7, col, 1.6)
	VFX.pillar(u.pos, col, 40, 1.1)
	Sound.play("ult", u.pos)
	if u.owner == me.UserId then
		cinematic(u.pos + V3(0, 3, 0), 30, 1.0)
	end
	if Match.hud then
		Match.hud.ultBanner(u.hero, ev.n, col, u.owner == me.UserId)
	end
end

HANDLERS.meteor = function(ev)
	VFX.meteor(ev.p, ev.r, ev.c, function()
		if S then
			shake(2)
			Sound.play("bigboom", ev.p)
		end
	end)
end

HANDLERS.storm = function(ev)
	local u = unitAt(ev.u)
	local from = u and (u.pos + V3(0, 14, 0)) or nil
	for _, eid in ev.ids or {} do
		local to = enemyChest(eid)
		if to and from then
			VFX.bolt(from, to, ev.c, 0.35, 0.5)
		end
	end
	shake(1)
	Sound.play("zap")
end

HANDLERS.quake = function(ev)
	VFX.quake(ev.p, ev.r)
	shake(2)
	Sound.play("bigboom", ev.p)
end

HANDLERS.ring = function(ev)
	VFX.ring(ev.p, ev.r, ev.c, 0.6)
end

HANDLERS.zone = function(ev)
	VFX.zone(ev.p, ev.r, ev.c, ev.dur)
end

HANDLERS.sky = function(ev)
	local at = enemyChest(ev.id)
	if at then
		VFX.skyStrike(at, ev.c)
	end
end

HANDLERS.orbital = function(ev)
	local at = enemyChest(ev.id)
	if at then
		VFX.orbital(at, ev.c)
		shake(1.5)
		Sound.play("bigboom", at)
	end
end

HANDLERS.roots = function(ev)
	for _, id in ev.ids or {} do
		local e = S.enemies[id]
		if e then
			VFX.roots(e.pos)
		end
	end
end

HANDLERS.reveal = function(ev)
	local e = S.enemies[ev.id]
	if e then
		for _, p in e.model:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("BaseT") ~= nil then
				p.Transparency = p:GetAttribute("BaseT") :: number
			end
		end
	end
end

HANDLERS.dust = function(ev)
	local e = S.enemies[ev.id]
	if e then
		VFX.dust(e.pos, Color3.fromRGB(150, 110, 90))
	end
end

HANDLERS.frz = function(ev)
	local e = S.enemies[ev.id]
	if e and not e.dying then
		if e.ice then
			e.ice:Destroy()
		end
		e.ice = VFX.freeze(e.pos + V3(0, e.fly and 4 or 0, 0), e.height * 0.9, ev.dur or 1)
		Sound.play("freeze", e.pos)
	end
end

HANDLERS.stun = function(ev)
	local u = unitAt(ev.u)
	if u then
		VFX.freeze(u.pos, (u.model and u.model:GetAttribute("Height") or 6) * 0.9, ev.dur or 2)
		u.anim:setLoop("stun")
		task.delay(ev.dur or 2, function()
			if u.anim then
				u.anim:setLoop(nil)
			end
		end)
	end
end

HANDLERS.boom = function(ev)
	VFX.explosion(ev.p + V3(0, 1, 0), ev.r, ev.c)
	Sound.play("boom", ev.p)
end

HANDLERS.bolt = function(ev)
	local a, b = enemyChest(ev.a), enemyChest(ev.b)
	if a and b then
		VFX.bolt(a, b, ev.c)
	end
end

HANDLERS.shield = function(ev)
	local at = enemyChest(ev.id)
	if at then
		VFX.text(at + V3(0, 2, 0), ev.n > 0 and ("SHIELD " .. ev.n) or "SHIELD BROKEN!", "#ffd166", 0.9)
		VFX.burst(at, Color3.fromRGB(255, 210, 100), 6, 8, 0.6)
	end
end

HANDLERS.heal = function(ev)
	local e = S.enemies[ev.id]
	if e then
		VFX.ring(e.pos, 13, Color3.fromRGB(128, 237, 153), 0.5)
	end
end

HANDLERS.txt = function(ev)
	VFX.text(ev.p + V3(0, 6, 0), ev.s, ev.c, 1)
end

HANDLERS.ab = function(ev)
	local e = S.enemies[ev.id]
	if not e then
		return
	end
	local names = { summon = "SUMMON!", freeze = "FREEZE!", shield = "SHIELD!", dash = "DASH!", heal = "HEAL!" }
	local cols = { summon = "#ff70a6", freeze = "#bde0fe", shield = "#ffd166", dash = "#4cc9f0", heal = "#7dff8a" }
	VFX.text(e.pos + V3(0, e.height + 2, 0), names[ev.a] or ev.a, cols[ev.a] or "#ffffff", 1.4, true)
	e.anim:play("attack")
	if ev.a == "freeze" then
		VFX.ring(e.pos, 30, Color3.fromRGB(190, 225, 255), 0.7)
		Sound.play("freeze", e.pos)
	elseif ev.a == "summon" then
		VFX.magicCircle(e.pos, 6, Color3.fromRGB(255, 112, 166), 1)
	elseif ev.a == "heal" then
		VFX.pillar(e.pos, Color3.fromRGB(125, 255, 138), 20, 0.8)
	end
end

HANDLERS.boss = function(ev)
	local e = S.enemies[ev.id]
	Sound.play("boss")
	Sound.musicTrack("music_boss")
	if e then
		cinematic(e.pos + V3(0, 4, 0), 38, 2.6)
		e.anim:play("ult")
	end
	if Match.hud then
		Match.hud.bossIntro(ev.n, ev.c)
	end
end

HANDLERS.enrage = function(ev)
	local e = S.enemies[ev.id]
	if e then
		VFX.explosion(e.pos + V3(0, e.height * 0.5, 0), 8, Color3.fromRGB(255, 50, 50))
		e.anim:play("ult")
		shake(1.5)
	end
	if Match.hud then
		Match.hud.banner(ev.n .. " IS ENRAGED!", Color3.fromRGB(255, 70, 70))
	end
end

HANDLERS.wave = function(ev)
	Sound.play("wave")
	if Match.hud then
		Match.hud.waveBanner(ev.w, ev.boss)
	end
end

HANDLERS.place = function(_ev) end

HANDLERS.up = function(ev)
	local u = unitAt(ev.u)
	if u and ev.ult and u.owner == me.UserId then
		VFX.text(u.pos + V3(0, 8, 0), "ULTIMATE UNLOCKED!", "#ffd23f", 1.3, true)
	end
end

HANDLERS.sell = function(ev)
	local u = unitAt(ev.u)
	if u then
		VFX.text(u.pos + V3(0, 6, 0), "+$" .. tostring(ev.v), "#7dff8a", 1)
		VFX.coins(u.pos, 4)
		Sound.play("sell", u.pos)
	end
end

local function handleBatch(data: any)
	if not S then
		return
	end
	for _, list in { data.ev or {}, data.pv or {} } do
		for _, ev in list do
			local h = HANDLERS[ev.k]
			if h then
				local ok, err = pcall(h, ev)
				if not ok then
					warn("[BrickHeroesTD] event", ev.k, err)
				end
			end
		end
	end
	-- damage numbers
	local showNums = not (UI.profile and UI.profile.settings and UI.profile.settings.numbers == false)
	for _, d in data.dn or {} do
		local e = S.enemies[d[1]]
		if e and showNums and d[2] >= 1 then
			VFX.text(e.pos + V3(0, e.height + 0.8 + (e.fly and 4 or 0), 0), UI.fmt(d[2]), d[3] and "#ffd23f" or "#ffffff", d[3] and 1.1 or 0.8, d[3])
		end
	end
	if data.hud and Match.hud then
		S.speed = data.hud.speed or 1
		Match.hud.update(data.hud)
	end
end

----------------------------------------------------------------------------------------------------
-- placing and selecting
----------------------------------------------------------------------------------------------------
local function mouseRay(pos: Vector2): (Vector3?, Instance?)
	local ray = camera:ViewportPointToRay(pos.X, pos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain, S.map.model, S.unitFolder, S.gridFolder }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	if hit then
		return hit.Position, hit.Instance
	end
	-- fall back to the ground plane
	local t = (S.origin.Y - ray.Origin.Y) / ray.Direction.Y
	if t > 0 then
		return ray.Origin + ray.Direction * t, nil
	end
	return nil, nil
end

local function cellUnderMouse(pos: Vector2): (number?, number?)
	local hitPos = mouseRay(pos)
	if not hitPos then
		return nil, nil
	end
	return MapPath.cellAt(S.origin, hitPos)
end

local function occupied(cx: number, cy: number): boolean
	for _, u in S.units do
		local a = u.anchor
		if a:GetAttribute("Cx") == cx and a:GetAttribute("Cy") == cy then
			return true
		end
	end
	return false
end

local function buildGrid()
	local f = Instance.new("Folder")
	f.Name = "PlacementGrid"
	for cx = 0, Config.COLS - 1 do
		for cy = 1, 13 do
			if S.path:canPlace(cx, cy) then
				local p = Instance.new("Part")
				p.Anchored = true
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = true
				p.CastShadow = false
				p.Material = Enum.Material.Neon
				p.Color = Color3.fromRGB(120, 255, 160)
				p.Transparency = 1
				p.Size = V3(Config.CELL - 0.5, 0.1, Config.CELL - 0.5)
				p.CFrame = CF(MapPath.cellCenter(S.origin, cx, cy) + V3(0, 0.12, 0))
				p:SetAttribute("Cx", cx)
				p:SetAttribute("Cy", cy)
				p.Parent = f
			end
		end
	end
	f.Parent = workspace
	S.gridFolder = f
end

local function showGrid(on: boolean)
	for _, p in S.gridFolder:GetChildren() do
		local bp = p :: BasePart
		bp.Transparency = on and (occupied(bp:GetAttribute("Cx") :: number, bp:GetAttribute("Cy") :: number) and 1 or 0.86) or 1
	end
end

local function rangeDisc(color: Color3): BasePart
	local d = Instance.new("Part")
	d.Shape = Enum.PartType.Cylinder
	d.Anchored = true
	d.CanCollide = false
	d.CanQuery = false
	d.CastShadow = false
	d.Material = Enum.Material.ForceField
	d.Color = color
	d.Transparency = 0.2
	d.Size = V3(0.2, 1, 1)
	d.Parent = workspace
	return d
end

function Match.startPlacing(heroId: string)
	if not S then
		return
	end
	Match.cancelPlacing()
	Match.select(nil)
	local h = Config.HeroById[heroId]
	local p = UI.profile
	local u = Stats.unit(h, p and p.owned[heroId] or 1, p and p.evo[heroId] == true)
	local st = Stats.compute(u, { pa = { 0, 0, 0 } })
	local ghost = HeroBuilder.build(heroId, { quality = 1, cls = h.cls })
	for _, d in ghost:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			d.Transparency = 0.45
			d.CanQuery = false
		end
	end
	ghost.Parent = workspace
	local disc = rangeDisc(Color3.fromRGB(120, 200, 255))
	disc.Size = V3(0.2, st.range * 2, st.range * 2)
	local tile = Instance.new("Part")
	tile.Anchored = true
	tile.CanCollide = false
	tile.CanQuery = false
	tile.Material = Enum.Material.Neon
	tile.Size = V3(Config.CELL - 0.3, 0.15, Config.CELL - 0.3)
	tile.Transparency = 0.4
	tile.Parent = workspace
	S.placing = { id = heroId, ghost = ghost, disc = disc, tile = tile, cost = u.cost }
	showGrid(true)
end

function Match.cancelPlacing()
	if S and S.placing then
		S.placing.ghost:Destroy()
		S.placing.disc:Destroy()
		S.placing.tile:Destroy()
		S.placing = nil
		showGrid(false)
	end
end

local function placingStep()
	local pl = S.placing
	if not pl then
		return
	end
	local mp = UserInputService:GetMouseLocation()
	local cx, cy = cellUnderMouse(mp)
	if not cx then
		return
	end
	local ok = S.path:canPlace(cx, cy :: number) and not occupied(cx, cy :: number)
	local c = MapPath.cellCenter(S.origin, cx, cy :: number)
	pl.ghost:PivotTo(CF(c) * CFrame.Angles(0, math.pi, 0))
	pl.disc.CFrame = CF(c + V3(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	pl.tile.CFrame = CF(c + V3(0, 0.2, 0))
	pl.tile.Color = ok and Color3.fromRGB(90, 255, 120) or Color3.fromRGB(255, 70, 70)
	pl.disc.Color = ok and Color3.fromRGB(120, 200, 255) or Color3.fromRGB(255, 90, 90)
	pl.cx, pl.cy, pl.ok = cx, cy, ok
end

local function tryPlace(screen: Vector2)
	local pl = S.placing
	if not pl then
		return
	end
	local cx, cy = cellUnderMouse(screen)
	if not cx then
		return
	end
	local id = pl.id
	local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
	task.spawn(function()
		local ok = UI.call("place", id, cx, cy)
		if not ok then
			Sound.play("error")
		end
	end)
	if not shift then
		Match.cancelPlacing()
	end
end

function Match.select(uid: number?)
	if not S then
		return
	end
	if S.selDisc then
		S.selDisc:Destroy()
		S.selDisc = nil
	end
	S.selected = uid
	local u = uid and S.units[uid]
	if u then
		local r = (u.anchor:GetAttribute("Range") :: number?) or 10
		local d = rangeDisc(Color3.fromRGB(255, 230, 120))
		d.Size = V3(0.2, r * 2, r * 2)
		d.CFrame = CF(u.pos + V3(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		S.selDisc = d
		u.anchor:GetAttributeChangedSignal("Range"):Connect(function()
			if S and S.selected == uid and S.selDisc then
				local r2 = (u.anchor:GetAttribute("Range") :: number?) or r
				S.selDisc.Size = V3(0.2, r2 * 2, r2 * 2)
			end
		end)
	end
	if Match.hud then
		Match.hud.showUnit(u and u or nil)
	end
end

local function clickAt(screen: Vector2)
	if not S then
		return
	end
	if S.placing then
		tryPlace(screen)
		return
	end
	local _, inst = mouseRay(screen)
	local found: number? = nil
	if inst then
		local m = inst:FindFirstAncestorOfClass("Model")
		while m and m.Parent ~= S.unitFolder do
			m = m:FindFirstAncestorOfClass("Model")
		end
		if m then
			found = m:GetAttribute("Uid") :: number?
		end
	end
	if not found then
		-- pick the hero standing on the clicked tile
		local cx, cy = cellUnderMouse(screen)
		for uid, u in S.units do
			if u.anchor:GetAttribute("Cx") == cx and u.anchor:GetAttribute("Cy") == cy then
				found = uid
			end
		end
	end
	if found and S.units[found] and S.units[found].owner ~= me.UserId then
		UI.notify("That hero belongs to " .. tostring(S.units[found].anchor:GetAttribute("OwnerName")) .. ".")
		found = nil
	end
	Match.select(found)
end

----------------------------------------------------------------------------------------------------
-- input
----------------------------------------------------------------------------------------------------
local touches: { [InputObject]: Vector2 } = {}
local pressAt: Vector2? = nil
local rmb = false

local function bindInput()
	local conns = S.conns
	table.insert(conns, UserInputService.InputBegan:Connect(function(input, gp)
		if gp or not S then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 then
			pressAt = Vector2.new(input.Position.X, input.Position.Y)
		elseif t == Enum.UserInputType.MouseButton2 then
			rmb = true
		elseif t == Enum.UserInputType.Touch then
			touches[input] = Vector2.new(input.Position.X, input.Position.Y)
			pressAt = touches[input]
		elseif t == Enum.UserInputType.Keyboard then
			local k = input.KeyCode
			if k == Enum.KeyCode.Escape then
				Match.cancelPlacing()
				Match.select(nil)
			elseif k.Value >= Enum.KeyCode.One.Value and k.Value <= Enum.KeyCode.Six.Value then
				local i = k.Value - Enum.KeyCode.One.Value + 1
				local id = S.team[i]
				if id then
					Match.startPlacing(id)
				end
			elseif k == Enum.KeyCode.F and S.selected then
				UI.call("ult", S.selected)
			elseif k == Enum.KeyCode.X and S.selected then
				UI.call("sell", S.selected)
			end
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input, gp)
		if not S then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton2 then
			rmb = false
		elseif (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) and pressAt then
			local p = Vector2.new(input.Position.X, input.Position.Y)
			local moved = (p - pressAt).Magnitude
			touches[input] = nil
			if moved < 12 and not gp then
				clickAt(p)
			end
			pressAt = nil
		end
		if t == Enum.UserInputType.Touch then
			touches[input] = nil
		end
	end))
	table.insert(conns, UserInputService.InputChanged:Connect(function(input, gp)
		if not S then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseWheel and not gp then
			S.cam.zoom = math.clamp(S.cam.zoom - input.Position.Z * 10, 30, 170)
		elseif t == Enum.UserInputType.MouseMovement and rmb then
			S.cam.yaw -= input.Delta.X * 0.006
			S.cam.pitch = math.clamp(S.cam.pitch + input.Delta.Y * 0.004, math.rad(30), math.rad(80))
		elseif t == Enum.UserInputType.Touch and touches[input] then
			local n = 0
			for _ in touches do
				n += 1
			end
			if n == 1 and not S.placing then
				local d = input.Delta
				local r = CFrame.Angles(0, S.cam.yaw, 0)
				S.cam.focus -= r:VectorToWorldSpace(V3(d.X, 0, d.Y)) * (S.cam.dist / 600)
			end
		end
	end))
	table.insert(conns, UserInputService.TouchPinch:Connect(function(_pos, scale, _vel, state, gp)
		if gp or not S then
			return
		end
		if state == Enum.UserInputState.Change then
			S.cam.zoom = math.clamp(S.cam.zoom / math.max(scale, 0.5) ^ 0.05, 30, 170)
		end
	end))
end

----------------------------------------------------------------------------------------------------
-- start and stop
----------------------------------------------------------------------------------------------------
local controls: any = nil
local function setControls(on: boolean)
	pcall(function()
		if not controls then
			local pm = require(me:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: any)
			controls = pm:GetControls()
		end
		if on then
			controls:Enable()
		else
			controls:Disable()
		end
	end)
end

function Match.start(info: any)
	if S then
		Match.stop()
	end
	local ch = Config.ChapterById[info.chapter]
	local origin = info.origin :: Vector3
	local path = MapPath.new(ch, origin)
	VFX.quality = quality()
	local effects = Instance.new("Folder")
	effects.Name = "BattleEffects"
	effects.Parent = workspace:FindFirstChild("Effects") or workspace
	VFX.folder = effects
	local enemyFolder = Instance.new("Folder")
	enemyFolder.Name = "Match" .. info.id
	enemyFolder.Parent = workspace:FindFirstChild("ActiveEnemies") or workspace
	local map = MapBuilder.build(ch, path, quality(), workspace:FindFirstChild("Maps") or workspace)
	local first = path.points[1]
	S = {
		id = info.id,
		chapter = ch,
		mode = info.mode,
		origin = origin,
		path = path,
		map = map,
		team = info.team or {},
		units = {},
		enemies = {},
		pool = {},
		unitFolder = info.folder,
		enemyFolder = enemyFolder,
		effects = effects,
		speed = 1,
		shake = 0,
		conns = {},
		cam = { focus = origin + V3(0, 0, 6), yaw = 0, pitch = math.rad(56), dist = 125, zoom = 100 },
		cine = nil,
	}
	Match.active = true
	UI.inMatch = true
	buildGrid()
	setControls(false)
	-- heroes already on the field (joining late) and any new ones
	if info.folder then
		for _, a in info.folder:GetChildren() do
			task.spawn(addUnit, a)
		end
		table.insert(S.conns, info.folder.ChildAdded:Connect(function(a)
			task.spawn(addUnit, a)
		end))
		table.insert(S.conns, info.folder.ChildRemoved:Connect(removeUnit))
	end
	bindInput()
	table.insert(S.conns, RunService.RenderStepped:Connect(function(dt)
		if not S then
			return
		end
		cameraStep(dt)
		placingStep()
		enemiesStep(dt)
		for _, u in S.units do
			u.anim:update(dt)
		end
	end))
	-- a short fly-in from the rift to the field
	cinematic(first + V3(0, 6, 0), 50, 2.2)
	Sound.musicTrack("music_battle")
	if Match.hud then
		Match.hud.start(S, info)
	end
	if Match.onState then
		task.spawn(Match.onState, true)
	end
end

function Match.stop()
	if not S then
		return
	end
	Match.cancelPlacing()
	Match.select(nil)
	for _, c in S.conns do
		c:Disconnect()
	end
	for _, e in S.enemies do
		e.model:Destroy()
	end
	for _, pool in S.pool do
		for _, m in pool do
			m:Destroy()
		end
	end
	S.enemyFolder:Destroy()
	S.effects:Destroy()
	S.gridFolder:Destroy()
	MapBuilder.clear(S.map)
	S = nil
	Match.active = false
	UI.inMatch = false
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	setControls(true)
	Sound.musicTrack("music_lobby")
	if Match.hud then
		Match.hud.stop()
	end
	if Match.onState then
		task.spawn(Match.onState, false)
	end
	local _ = Lighting
end

function Match.state(): any
	return S
end

function Match.ending(res: any)
	if not S then
		return
	end
	Match.cancelPlacing()
	for _, u in S.units do
		u.anim:setLoop(res.win and "victory" or "defeat")
	end
	Sound.play(res.win and "victory" or "defeat")
	if res.win then
		local gate = S.path.points[#S.path.points]
		for i = 1, 6 do
			task.delay(i * 0.25, function()
				if S then
					VFX.explosion(gate + V3(math.random(-12, 12), 18 + math.random() * 8, math.random(-12, 12)), 4, Color3.fromHSV(math.random(), 0.7, 1))
				end
			end)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- remotes
----------------------------------------------------------------------------------------------------
Remotes:WaitForChild("Match").OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "start" then
		Match.start(data)
	elseif kind == "batch" then
		handleBatch(data)
	elseif kind == "end" then
		Match.ending(data)
		if Match.hud then
			Match.hud.results(data)
		end
	elseif kind == "leave" then
		Match.stop()
	end
end)

Remotes:WaitForChild("Tick").OnClientEvent:Connect(function(id: number, t: number, b: buffer)
	if S and S.id == id and typeof(b) == "buffer" then
		applySnapshot(t, b)
	end
end)

return Match
