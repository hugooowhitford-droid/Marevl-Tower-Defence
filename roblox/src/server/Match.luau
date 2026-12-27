-- The battle: waves of enemies walk the road, players place and upgrade heroes.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Rig = require(ReplicatedStorage.Shared.Rig)
local World = require(script.Parent.World)
local Data = require(script.Parent.Data)

local Match = {}
local R: Folder -- remotes, set in init

type Enemy = { id: number, kind: string, hp: number, maxHp: number, speed: number, dist: number, armor: number, reward: number, model: Model, fill: Frame?, slowUntil: number, slowMul: number, dead: boolean }
type Placed = { uid: number, owner: Player, hero: any, level: number, spent: number, pos: Vector3, model: Model, cd: number, stars: number }

local S = {
	state = "idle", -- idle | countdown | playing | ended
	countdown = 0,
	players = {} :: { [Player]: { cash: number, placed: number } },
	wave = 0,
	baseHp = Config.BASE_HP,
	queue = {} :: { string },
	spawnTimer = 0,
	breakTimer = 0,
	enemies = {} :: { Enemy },
	heroes = {} :: { Placed },
	nextId = 0,
}

local function notify(plr: Player, msg: string)
	(R.Notify :: RemoteEvent):FireClient(plr, msg)
end
local function notifyAll(msg: string)
	for plr in S.players do
		notify(plr, msg)
	end
end

local function fx(kind: string, a: Vector3, b: Vector3, color: Color3, radius: number?)
	(R.Fx :: RemoteEvent):FireAllClients(kind, a, b, color, radius)
end

------------------------------------------------------------------ enemies
local function spawnEnemy(kind: string)
	local e = Config.Enemies[kind]
	local scale = Config.waveHpScale(S.wave) * (1 + 0.35 * (math.max(0, #Players:GetPlayers() - 1)))
	local model = Rig.buildEnemy(kind)
	S.nextId += 1
	local pos, dir = World.posAt(0)
	model:PivotTo(CFrame.lookAt(pos + Vector3.new(0, 2.8 * e.size, 0), pos + Vector3.new(0, 2.8 * e.size, 0) + dir))
	model.Parent = World.arenaFolder.Enemies
	local head = model:FindFirstChild("Head")
	local hp = head and head:FindFirstChild("HP")
	local fill = hp and hp:FindFirstChild("Frame") and hp.Frame:FindFirstChild("Fill")
	table.insert(S.enemies, {
		id = S.nextId, kind = kind, hp = e.hp * scale, maxHp = e.hp * scale, speed = e.speed, dist = 0,
		armor = (e.armor or 0) * (1 + S.wave / 10), reward = e.reward, model = model, fill = fill,
		slowUntil = 0, slowMul = 1, dead = false,
	})
	if kind == "boss" then notifyAll("👑 A BOSS is coming!") end
end

local function enemyPos(e: Enemy): Vector3
	return (e.model.PrimaryPart :: BasePart).Position
end

local function kill(e: Enemy, by: Player?)
	if e.dead then return end
	e.dead = true
	local p = enemyPos(e)
	fx("pop", p, p, Config.Enemies[e.kind].eye, 3 * Config.Enemies[e.kind].size)
	e.model:Destroy()
	-- everyone in the match gets the kill money (shared income keeps teams friendly)
	for _, st in S.players do
		st.cash += e.reward
	end
	if by then
		local prof = Data.get(by)
		if prof then prof.kills = (prof.kills or 0) + 1 end
	end
end

local function hurt(e: Enemy, dmg: number, by: Player?)
	if e.dead then return end
	local d = math.max(dmg * 0.25, dmg - e.armor)
	e.hp -= d
	if e.fill then e.fill.Size = UDim2.fromScale(math.clamp(e.hp / e.maxHp, 0, 1), 1) end
	if e.hp <= 0 then kill(e, by) end
end

------------------------------------------------------------------ heroes
local function target(pos: Vector3, range: number): Enemy?
	local best, bestDist = nil, -1
	for _, e in S.enemies do
		if not e.dead then
			local p = enemyPos(e)
			local dx, dz = p.X - pos.X, p.Z - pos.Z
			if dx * dx + dz * dz <= range * range and e.dist > bestDist then
				best, bestDist = e, e.dist
			end
		end
	end
	return best
end

local function around(p: Vector3, r: number): { Enemy }
	local out = {}
	for _, e in S.enemies do
		if not e.dead then
			local q = enemyPos(e)
			local dx, dz = q.X - p.X, q.Z - p.Z
			if dx * dx + dz * dz <= r * r then table.insert(out, e) end
		end
	end
	return out
end

local function heroAttack(h: Placed)
	local st = Config.statsAt(h.hero, h.level)
	local dmg = st.dmg * (1 + 0.1 * (h.stars - 1))
	local cls = h.hero.class
	local color = h.hero.look.glow or h.hero.look.accent or Color3.new(1, 1, 1)
	local from = h.pos + Vector3.new(0, 3, 0)
	if cls == "melee" then
		local hits = around(h.pos, st.range)
		if #hits == 0 then return false end
		for _, e in hits do hurt(e, dmg, h.owner) end
		fx("slam", h.pos, h.pos, color, st.range)
	else
		local t = target(h.pos, st.range)
		if not t then return false end
		local tp = enemyPos(t)
		h.model:PivotTo(CFrame.lookAt(h.model:GetPivot().Position, Vector3.new(tp.X, h.model:GetPivot().Position.Y, tp.Z)))
		if cls == "chain" then
			local hit = { t }
			local last = t
			fx("bolt", from, tp, color)
			for _ = 1, (st.chain or 2) do
				local nxt: Enemy? = nil
				local nd = 16 * 16
				for _, e in S.enemies do
					if not e.dead and not table.find(hit, e) then
						local d = enemyPos(e) - enemyPos(last)
						local dd = d.X * d.X + d.Z * d.Z
						if dd < nd then nxt, nd = e, dd end
					end
				end
				if not nxt then break end
				fx("bolt", enemyPos(last), enemyPos(nxt), color)
				table.insert(hit, nxt)
				last = nxt
			end
			for i, e in hit do hurt(e, dmg * (0.85 ^ (i - 1)), h.owner) end
		elseif cls == "splash" or cls == "caster" then
			fx(cls == "caster" and "magic" or "shot", from, tp, color, st.splash)
			for _, e in around(tp, st.splash or 6) do
				hurt(e, dmg, h.owner)
				if st.slow then
					e.slowMul = st.slow
					e.slowUntil = os.clock() + 1.5
				end
			end
		else
			fx(cls == "sniper" and "snipe" or "shot", from, tp, color)
			hurt(t, dmg, h.owner)
		end
	end
	Rig.attack(h.model)
	return true
end

------------------------------------------------------------------ hud + state
local function hud()
	for plr, st in S.players do
		(R.Hud :: RemoteEvent):FireClient(plr, {
			active = true, state = S.state, wave = S.wave, waves = Config.WAVES, baseHp = math.max(0, math.ceil(S.baseHp)),
			maxHp = Config.BASE_HP, cash = st.cash, placed = st.placed, max = Config.MAX_PLACED, enemies = #S.enemies,
			breakTime = S.breakTimer > 0 and math.ceil(S.breakTimer) or 0,
		})
	end
	World.baseLabel.Text = ("🏙️ CITY %d/%d"):format(math.max(0, math.ceil(S.baseHp)), Config.BASE_HP)
end

local function clearArena()
	for _, e in S.enemies do
		if e.model then e.model:Destroy() end
	end
	for _, h in S.heroes do
		h.model:Destroy()
	end
	S.enemies, S.heroes, S.queue = {}, {}, {}
end

local function finish(win: boolean)
	if S.state ~= "playing" then return end
	S.state = "ended"
	local cleared = win and Config.WAVES or math.max(0, S.wave - 1)
	local gems = cleared * 10 + (win and 250 or 0)
	for plr in S.players do
		local prof = Data.get(plr)
		if prof then
			prof.gems += gems
			prof.bestWave = math.max(prof.bestWave or 0, cleared)
			if win then prof.wins = (prof.wins or 0) + 1 end
			Data.mark(plr);
			(R.Profile :: RemoteEvent):FireClient(plr, prof)
		end
		(R.Result :: RemoteEvent):FireClient(plr, { win = win, wave = cleared, gems = gems })
	end
	task.delay(6, function()
		clearArena()
		for plr in S.players do
			(R.Hud :: RemoteEvent):FireClient(plr, { active = false })
			local ch = plr.Character
			if ch then ch:PivotTo(World.lobbySpawn) end
		end
		S.players = {}
		S.state = "idle"
	end)
end

local function startWave()
	S.wave += 1
	S.queue = {}
	for _, item in Config.waveList(S.wave) do
		table.insert(S.queue, item[1])
	end
	-- shuffle a little so kinds mix
	for i = #S.queue, 2, -1 do
		local j = math.random(1, i)
		S.queue[i], S.queue[j] = S.queue[j], S.queue[i]
	end
	S.spawnTimer = 0
	notifyAll(("🌊 Wave %d"):format(S.wave))
end

function Match.start(list: { Player })
	S.state = "playing"
	S.wave = 0
	S.baseHp = Config.BASE_HP
	S.players = {}
	clearArena()
	for _, plr in list do
		S.players[plr] = { cash = Config.START_CASH, placed = 0 }
		local ch = plr.Character
		if ch then ch:PivotTo(World.arenaSpawn * CFrame.new(math.random(-8, 8), 0, 0)) end
	end
	S.breakTimer = 8
	notifyAll("⚔️ Place your heroes! Pick one from the bar at the bottom, then tap the grass.")
end

function Match.inMatch(plr: Player): boolean
	return S.players[plr] ~= nil
end

function Match.removePlayer(plr: Player)
	if not S.players[plr] then return end
	S.players[plr] = nil
	for i = #S.heroes, 1, -1 do
		if S.heroes[i].owner == plr then
			S.heroes[i].model:Destroy()
			table.remove(S.heroes, i)
		end
	end
	if next(S.players) == nil and S.state == "playing" then
		S.state = "ended"
		clearArena()
		S.state = "idle"
	end
end

function Match.step(dt: number)
	if S.state ~= "playing" then return end
	-- between waves
	if S.breakTimer > 0 then
		S.breakTimer -= dt
		if S.breakTimer <= 0 then startWave() end
	end
	-- spawn
	if #S.queue > 0 then
		S.spawnTimer -= dt
		if S.spawnTimer <= 0 then
			local kind = table.remove(S.queue, 1) :: string
			spawnEnemy(kind)
			S.spawnTimer = kind == "runner" and 0.45 or kind == "boss" and 2 or 0.85
		end
	end
	-- move enemies
	local now = os.clock()
	for i = #S.enemies, 1, -1 do
		local e = S.enemies[i]
		if e.dead then
			table.remove(S.enemies, i)
		else
			local mul = now < e.slowUntil and e.slowMul or 1
			e.dist += e.speed * mul * dt
			if e.dist >= World.pathLen then
				S.baseHp -= e.kind == "boss" and 40 or e.kind == "tank" and 6 or 2
				e.dead = true
				e.model:Destroy()
				table.remove(S.enemies, i)
				fx("hit", World.path[#World.path], World.path[#World.path], Color3.new(1, 0.2, 0.2), 8)
			else
				local pos, dir = World.posAt(e.dist)
				local sz = Config.Enemies[e.kind].size
				local bob = math.abs(math.sin(e.dist * 0.9)) * 0.4 * sz
				local p = pos + Vector3.new(0, 2.8 * sz + bob, 0);
				(e.model.PrimaryPart :: BasePart).CFrame = CFrame.lookAt(p, p + dir)
			end
		end
	end
	if S.baseHp <= 0 then
		finish(false)
		return
	end
	-- heroes
	for _, h in S.heroes do
		h.cd -= dt
		if h.cd <= 0 then
			if heroAttack(h) then
				h.cd = Config.statsAt(h.hero, h.level).rate
			else
				h.cd = 0.15
			end
		end
	end
	-- wave cleared?
	if S.wave > 0 and S.breakTimer <= 0 and #S.queue == 0 and #S.enemies == 0 then
		if S.wave >= Config.WAVES then
			finish(true)
			return
		end
		local bonus = 90 + S.wave * 15
		for _, st in S.players do
			st.cash += bonus
		end
		notifyAll(("✅ Wave %d cleared! +$%d"):format(S.wave, bonus))
		S.breakTimer = 5
	end
end

------------------------------------------------------------------ player actions
function Match.place(plr: Player, heroId: string, pos: Vector3)
	local st = S.players[plr]
	if not st or S.state ~= "playing" then return false, "You're not in a battle" end
	local prof = Data.get(plr)
	local hero = Config.HeroById[heroId]
	if not (prof and hero and prof.owned[heroId] and table.find(prof.team, heroId)) then return false, "That hero isn't on your team" end
	if typeof(pos) ~= "Vector3" then return false, "Bad spot" end
	local ok, why = World.validSpot(pos)
	if not ok then return false, why end
	for _, h in S.heroes do
		local d = h.pos - pos
		if Vector3.new(d.X, 0, d.Z).Magnitude < 4 then return false, "Too close to another hero" end
	end
	if st.placed >= Config.MAX_PLACED then return false, ("Max %d heroes"):format(Config.MAX_PLACED) end
	local cost = Config.Rarities[hero.rarity].cost
	if st.cash < cost then return false, ("Need $%d"):format(cost) end
	st.cash -= cost
	st.placed += 1
	local tpl = ServerStorage.HeroTemplates:FindFirstChild(heroId)
	local model = tpl:Clone()
	local hum = model:FindFirstChildOfClass("Humanoid")
	local ground = World.ARENA.Y
	local y = ground + (hum and hum.HipHeight or 2) + model.PrimaryPart.Size.Y / 2
	local p = Vector3.new(pos.X, y, pos.Z)
	-- face the nearest bit of road
	local look = World.path[1]
	local bestD = math.huge
	for d = 0, World.pathLen, 4 do
		local q = World.posAt(d)
		local m = (q - p).Magnitude
		if m < bestD then bestD, look = m, q end
	end
	model:PivotTo(CFrame.lookAt(p, Vector3.new(look.X, y, look.Z)))
	S.nextId += 1
	model:SetAttribute("Uid", S.nextId)
	model:SetAttribute("Owner", plr.UserId)
	model:SetAttribute("HeroId", heroId)
	model:SetAttribute("Level", 0)
	model.Parent = World.arenaFolder.Heroes
	table.insert(S.heroes, { uid = S.nextId, owner = plr, hero = hero, level = 0, spent = cost, pos = p, model = model, cd = 0.3, stars = math.min(prof.owned[heroId] or 1, 5) })
	fx("place", p, p, Config.Rarities[hero.rarity].color, 5)
	return true, nil
end

local function find(plr: Player, uid: number): (Placed?, number?)
	for i, h in S.heroes do
		if h.uid == uid and h.owner == plr then return h, i end
	end
	return nil, nil
end

function Match.upgrade(plr: Player, uid: number)
	local st = S.players[plr]
	local h = find(plr, uid)
	if not (st and h) then return false, "Not your hero" end
	if h.level >= Config.MAX_LEVEL then return false, "Max level!" end
	local cost = Config.upgradeCost(h.hero, h.level)
	if st.cash < cost then return false, ("Need $%d"):format(cost) end
	st.cash -= cost
	h.spent += cost
	h.level += 1
	h.model:SetAttribute("Level", h.level)
	fx("place", h.pos, h.pos, Color3.fromRGB(255, 220, 80), 6)
	return true, nil
end

function Match.sell(plr: Player, uid: number)
	local st = S.players[plr]
	local h, i = find(plr, uid)
	if not (st and h and i) then return false, "Not your hero" end
	st.cash += math.floor(h.spent * 0.5)
	st.placed -= 1
	h.model:Destroy()
	table.remove(S.heroes, i)
	return true, nil
end

function Match.info(plr: Player, uid: number)
	local h = find(plr, uid)
	if not h then return nil end
	local st = Config.statsAt(h.hero, h.level)
	return {
		uid = uid, id = h.hero.id, level = h.level, max = Config.MAX_LEVEL,
		dmg = math.floor(st.dmg * (1 + 0.1 * (h.stars - 1)) * 10) / 10, range = st.range, rate = st.rate,
		upCost = h.level < Config.MAX_LEVEL and Config.upgradeCost(h.hero, h.level) or nil,
		sell = math.floor(h.spent * 0.5),
	}
end

------------------------------------------------------------------ lobby pad
local function padPlayers(): { Player }
	local list = {}
	local pad = World.playPad
	for _, plr in Players:GetPlayers() do
		local ch = plr.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local rel = pad.CFrame:PointToObjectSpace(root.Position)
			if math.abs(rel.X) < pad.Size.X / 2 + 1 and math.abs(rel.Z) < pad.Size.Z / 2 + 1 and rel.Y > -2 and rel.Y < 8 then
				table.insert(list, plr)
			end
		end
	end
	return list
end

local function padLoop()
	while true do
		task.wait(0.5)
		local on = padPlayers()
		if S.state == "idle" or S.state == "countdown" then
			if #on == 0 then
				S.state = "idle"
				World.playLabel.Text = "⚔️ PLAY: step on the pad!"
			else
				if S.state == "idle" then
					S.state = "countdown"
					S.countdown = 8
				end
				S.countdown -= 0.5
				World.playLabel.Text = ("⚔️ Starting in %d… (%d player%s)"):format(math.ceil(S.countdown), #on, #on == 1 and "" or "s")
				if S.countdown <= 0 then Match.start(on) end
			end
		elseif S.state == "playing" then
			World.playLabel.Text = ("⚔️ Battle in progress: wave %d"):format(S.wave)
		else
			World.playLabel.Text = "⚔️ Battle ending…"
		end
	end
end

function Match.init(remotes: Folder)
	R = remotes
	RunService.Heartbeat:Connect(Match.step)
	task.spawn(padLoop)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if S.state == "playing" or S.state == "ended" then hud() end
		end
	end)
end

return Match
