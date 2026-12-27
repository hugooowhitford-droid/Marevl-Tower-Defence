-- The battle: waves of enemies walk the road, players place heroes, buy upgrade paths and
-- fire Ultimates. Ported from the web game: passives, enemy powers, team bonuses, modes.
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
local onFinish: (Player) -> () = function(_plr: Player) end

type Enemy = {
	id: number,
	kind: string,
	hp: number,
	maxHp: number,
	speed: number,
	dist: number,
	armor: number,
	reward: number,
	model: Model,
	fill: Frame?,
	lift: number,
	slowUntil: number,
	slowMul: number,
	stunUntil: number,
	backUntil: number,
	shield: number,
	hidden: boolean,
	fly: boolean,
	big: boolean,
	boss: boolean,
	hitBy: { [number]: boolean },
	healT: number,
	summonT: number,
	dead: boolean,
	lastHit: any,
}
type Placed = {
	uid: number,
	owner: Player,
	hero: any,
	pa: { number },
	spent: number,
	pos: Vector3,
	model: Model,
	cd: number,
	stars: number,
	evo: boolean,
	perk: string?,
	ultCd: number,
	attacks: number,
	ramp: number,
	waves: number,
	overUntil: number,
	illuT: number,
	barrage: number,
	barrageT: number,
	targeting: string,
}
type PlayerState = { cash: number, placed: number, team: { string }, counts: { [string]: number }, kills: number, dmg: number }

local S = {
	state = "idle", -- idle | countdown | playing | ended
	mode = "normal",
	modeName = "",
	totalWaves = 20,
	hpMul = 1,
	countdown = 0,
	players = {} :: { [Player]: PlayerState },
	wave = 0,
	baseHp = Config.BASE_HP,
	maxHp = Config.BASE_HP,
	queue = {} :: { { any } },
	spawnTimer = 0,
	breakTimer = 0,
	enemies = {} :: { Enemy },
	heroes = {} :: { Placed },
	walls = {} :: { { dist: number, hp: number, part: BasePart } },
	clones = {} :: { { dist: number, dmg: number, hits: number, part: BasePart, owner: Placed } },
	nextId = 0,
	paidWave = 0,
	speed = 1,
	clock = 0,
}

local function notify(plr: Player, msg: string)
	(R.Notify :: RemoteEvent):FireClient(plr, msg)
end
local function notifyAll(msg: string)
	for plr in S.players do
		notify(plr, msg)
	end
end

local function fx(kind: string, a: Vector3, b: Vector3, color: Color3, radius: number?, text: string?)
	for plr in S.players do
		(R.Fx :: RemoteEvent):FireClient(plr, kind, a, b, color, radius, text)
	end
end

local function now(): number
	return S.clock
end

------------------------------------------------------------------ enemies
local function enemyPos(e: Enemy): Vector3
	return (e.model.PrimaryPart :: BasePart).Position
end

local function spawnEnemy(kind: string, atDist: number?, hpMul: number?)
	local e = Config.Enemies[kind]
	local inMatch = 0
	for _ in S.players do
		inMatch += 1
	end
	local scale = Config.waveHpScale(S.wave) * S.hpMul * (1 + 0.35 * math.max(0, inMatch - 1)) * (hpMul or 1)
	local folder = ServerStorage:FindFirstChild("EnemyTemplates")
	local tpl = folder and folder:FindFirstChild(kind)
	if not tpl then return end -- still loading
	local model = tpl:Clone()
	S.nextId += 1
	local lift = model:GetAttribute("Lift") or 3
	if e.fly then lift += 3 end
	local pos, dir = World.posAt(atDist or 0)
	model:PivotTo(CFrame.lookAt(pos + Vector3.new(0, lift, 0), pos + Vector3.new(0, lift, 0) + dir))
	if e.hidden then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
				p.Transparency = math.max(p.Transparency, 0.65)
			elseif p:IsA("Decal") then
				p.Transparency = 0.65
			end
		end
	end
	model.Parent = World.arenaFolder.Enemies
	Rig.play(model, "WalkAnim", math.clamp(e.speed / 8, 0.6, 1.8))
	local head = model:FindFirstChild("Head")
	local hp = head and head:FindFirstChild("HP")
	local fill = hp and hp:FindFirstChild("Frame") and hp.Frame:FindFirstChild("Fill")
	local endless = S.totalWaves == 0
	table.insert(S.enemies, {
		id = S.nextId,
		kind = kind,
		hp = e.hp * scale,
		maxHp = e.hp * scale,
		speed = e.speed * Config.ENEMY_SPEED * (endless and 1 + math.min(0.5, S.wave * 0.01) or 1),
		dist = atDist or 0,
		armor = (e.armor or 0) * (1 + S.wave / 10),
		reward = e.reward,
		model = model,
		fill = fill,
		lift = lift,
		slowUntil = 0,
		slowMul = 1,
		stunUntil = 0,
		backUntil = 0,
		shield = e.shieldHits or 0,
		hidden = e.hidden == true,
		fly = e.fly == true,
		big = e.big == true,
		boss = e.boss == true,
		hitBy = {},
		healT = 2,
		summonT = 6,
		dead = false,
		lastHit = nil,
	})
	if kind == "boss" then
		notifyAll("👑 THE HOLLOW MONARCH is coming!")
	elseif kind == "brute" then
		notifyAll("💀 A GLOOM BRUTE is coming!")
	end
end

local function track(h: Placed?, key: string, n: number)
	if not h then return end
	local prof = Data.get(h.owner)
	if not prof then return end
	local id = h.hero.id
	prof.us[id] = prof.us[id] or {}
	prof.us[id][key] = (prof.us[id][key] or 0) + n
end

local hurt: (Enemy, number, Placed?, boolean?) -> ()

local function kill(e: Enemy, by: Placed?)
	if e.dead then return end
	e.dead = true
	local p = enemyPos(e)
	local info = Config.Enemies[e.kind]
	fx("pop", p, p, info.color, 3 * info.size)
	e.model:Destroy()
	-- everyone in the match gets the kill money (shared income keeps teams friendly)
	for _, st in S.players do
		st.cash += e.reward
	end
	-- farm Bounty path: +$2 per tier for every kill anywhere
	for _, f in S.heroes do
		if f.hero.class == "farm" and f.pa[2] > 0 then
			local st = S.players[f.owner]
			if st then st.cash += 2 * f.pa[2] end
		end
	end
	if by then
		local st = S.players[by.owner]
		if st then st.kills += 1 end
		if by.perk == "bounty" and st then st.cash += 5 end
		track(by, "k", 1)
		local prof = Data.get(by.owner)
		if prof then prof.kills = (prof.kills or 0) + 1 end
		local pk = by.hero.passive and by.hero.passive.k
		local pv = by.hero.passive and by.hero.passive.v or {}
		local pm = by.evo and (by.perk == "passive2" and 2 or 1.5) or 1
		-- Eruption: defeated enemies explode
		if pk == "boom" then
			local blast = e.maxHp * (pv.p or 30) / 100 * pm
			fx("boom", p, p, Color3.fromRGB(255, 140, 40), 7)
			for _, o in S.enemies do
				if not o.dead and (enemyPos(o) - p).Magnitude <= 8 then hurt(o, blast, nil, true) end
			end
		end
		-- Mystic Army: the defeated enemy rises as a clone that walks back down the road
		if pk == "mystic" then
			local part = Instance.new("Part")
			part.Size = Vector3.new(2, 4, 1.2)
			part.Anchored = true
			part.CanCollide = false
			part.Material = Enum.Material.Neon
			part.Color = Color3.fromRGB(80, 255, 160)
			part.Transparency = 0.35
			part.CFrame = CFrame.new(p)
			part.Parent = World.arenaFolder.Fx
			table.insert(S.clones, { dist = e.dist, dmg = e.maxHp * 0.6 * pm, hits = 3, part = part, owner = by })
		end
	end
	-- Splitter: breaks into two Gloomlings
	if info.split then
		for i = 1, 2 do
			spawnEnemy("normal", math.max(0, e.dist - i * 1.5), 0.6)
		end
	end
end

hurt = function(e: Enemy, dmg: number, by: Placed?, noShield: boolean?)
	if e.dead then return end
	if e.shield > 0 and not noShield then
		e.shield -= 1
		local p = enemyPos(e)
		fx("shield", p, p, Color3.fromRGB(233, 196, 106), 3)
		return
	end
	local d = math.max(dmg * 0.25, dmg - e.armor)
	e.hp -= d
	if by then
		e.hitBy[by.uid] = true
		track(by, "d", d)
		local st = S.players[by.owner]
		if st then st.dmg += d end
	end
	if e.fill then e.fill.Size = UDim2.fromScale(math.clamp(e.hp / e.maxHp, 0, 1), 1) end
	if e.hp <= 0 then kill(e, by) end
end

------------------------------------------------------------------ hero stats
local function teamBonus(h: Placed): (number, { [string]: boolean })
	local st = S.players[h.owner]
	local perks = {}
	if not st then return 0, perks end
	local n = st.counts[h.hero.team] or 0
	local dmg = Config.TEAM_DMG[math.min(n, #Config.TEAM_DMG)] or 0
	local t = Config.Teams[h.hero.team]
	if t and (n >= 3 or (t.k == "pair" and n >= 2)) then perks[t.k] = true end
	return dmg, perks
end

local function nearby(h: Placed, r: number): { Placed }
	local out = {}
	for _, o in S.heroes do
		if o ~= h then
			local d = o.pos - h.pos
			if Vector3.new(d.X, 0, d.Z).Magnitude <= r then table.insert(out, o) end
		end
	end
	return out
end

local function heroStats(h: Placed)
	local st = Config.statsAt(h.hero, h.pa, h.stars)
	local teamDmg, perks = teamBonus(h)
	local dmgMul = 1 + teamDmg
	local rangeMul = 1
	local speedMul = 1
	if h.perk == "range" then rangeMul *= 1.25 end
	if h.perk == "speed" then speedMul *= 1.4 end
	if h.perk == "might" then dmgMul *= 1.15 end
	if h.perk == "aoe" then
		if st.splash then st.splash *= 1.3 end
		if st.chain then st.chain += 2 end
		if h.hero.class == "melee" or h.hero.class == "slow" then rangeMul *= 1.2 end
	end
	if perks.xsq then
		rangeMul *= 1.12
		st.detect = true
	end
	if perks.webs then st.detect = true end
	if perks.fast then speedMul *= 1.1 end
	if perks.dmg then dmgMul *= 1.12 end
	if perks.pair then
		dmgMul *= 1.15
		rangeMul *= 1.08
	end
	-- support heroes, Phoenix Bond and Always Watching
	local t = now()
	for _, s in S.heroes do
		if s ~= h then
			local sst = Config.statsAt(s.hero, s.pa, s.stars)
			local d = s.pos - h.pos
			local dist = Vector3.new(d.X, 0, d.Z).Magnitude
			if dist <= sst.range * (s.pa[3] > 0 and s.hero.class == "support" and 1 + 0.1 * s.pa[3] or 1) then
				if s.hero.class == "support" and sst.buff then
					dmgMul *= 1 + sst.buff
					rangeMul *= 1 + sst.buff * 0.5
				end
				local spk = s.hero.passive and s.hero.passive.k
				if spk == "hymn" then speedMul *= 1 + (s.hero.passive.v.p or 20) / 100 end
				if spk == "sight" then st.detect = true end
			end
		end
	end
	if h.overUntil > t then speedMul *= 1.6 end
	local pk = h.hero.passive and h.hero.passive.k
	if pk == "ramp" then speedMul *= 1 + (h.hero.passive.v.p or 50) / 100 * h.ramp end
	if pk == "laststand" and S.baseHp < S.maxHp / 2 then dmgMul *= 1 + (h.hero.passive.v.p or 100) / 100 end
	if h.pa[2] >= 4 then speedMul *= 1.25 end
	st.dmg *= dmgMul
	st.range *= rangeMul
	st.rate /= speedMul
	st.perks = perks
	return st
end

------------------------------------------------------------------ attacking
local function canHit(h: Placed, e: Enemy, st: any): boolean
	if e.dead then return false end
	if e.hidden and not st.detect then return false end
	if e.fly and h.hero.class == "melee" then return false end
	return true
end

local function inRange(h: Placed, st: any, r: number?): { Enemy }
	local out = {}
	local rr = r or st.range
	for _, e in S.enemies do
		if canHit(h, e, st) then
			local q = enemyPos(e)
			local dx, dz = q.X - h.pos.X, q.Z - h.pos.Z
			if dx * dx + dz * dz <= rr * rr then table.insert(out, e) end
		end
	end
	return out
end

local function pickTarget(h: Placed, list: { Enemy }): Enemy?
	local best: Enemy? = nil
	for _, e in list do
		if not best then
			best = e
		elseif h.targeting == "Last" then
			if e.dist < best.dist then best = e end
		elseif h.targeting == "Strong" then
			if e.hp > best.hp then best = e end
		elseif h.targeting == "Close" then
			if (enemyPos(e) - h.pos).Magnitude < (enemyPos(best) - h.pos).Magnitude then best = e end
		else
			if e.dist > best.dist then best = e end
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

-- one hit with passives: crits, stuns, freezes, executes, bonus damage
local function strike(h: Placed, e: Enemy, dmg: number, st: any)
	if e.dead then return end
	local P = h.hero.passive or {}
	local pk, v = P.k, P.v or {}
	local pm = h.evo and (h.perk == "passive2" and 2 or 1.5) or 1
	local d = dmg
	local p = enemyPos(e)
	if pk == "boss" and e.big then d *= 1 + (v.p or 100) / 100 * pm end
	if pk == "first" and not e.hitBy[h.uid] then d *= 1 + (v.p or 100) / 100 * pm end
	if pk == "hunter" and e.hidden then d *= 1 + (v.p or 50) / 100 * pm end
	if st.perks.boss and e.big then d *= 1.15 end
	if st.perks.big and e.big then d *= 1.15 end
	if st.perks.fly and e.fly then d *= 1.15 end
	if pk == "crit" and math.random() * 100 < (v.c or 15) * pm then
		d *= 2.5
		fx("text", p, p, Color3.fromRGB(255, 220, 60), 1, "CRIT!")
	end
	if st.triple and math.random() < 0.2 then d *= 3 end
	if h.perk == "crit3" and h.attacks % 3 == 0 then d *= 2 end
	if pk == "execute" and not e.big and (e.hp - d) / e.maxHp < (v.p or 15) / 100 * pm then
		d = e.hp + e.maxHp
		fx("text", p, p, Color3.fromRGB(255, 80, 80), 1, "FINISHED!")
	end
	local elem = h.perk == "elem" and 2 or 1
	if pk == "stun" and math.random() * 100 < (v.c or 15) * pm * elem then
		e.stunUntil = math.max(e.stunUntil, now() + (e.boss and 0.3 or 0.6))
		fx("text", p, p, Color3.fromRGB(255, 255, 255), 1, "STUN")
	end
	if pk == "freeze" and math.random() * 100 < (v.c or 15) * pm * elem then
		e.stunUntil = math.max(e.stunUntil, now() + (e.boss and 0.5 or 1))
		fx("freeze", p, p, Color3.fromRGB(170, 230, 255), 3)
	end
	hurt(e, d, h)
end

local function slowEnemy(e: Enemy, mul: number, secs: number)
	if e.boss then mul = math.max(mul, 0.7) end
	e.slowMul = math.min(e.slowMul, mul)
	e.slowUntil = math.max(e.slowUntil, now() + secs)
end

local function heroColor(h: Placed): Color3
	return Rig.hex(h.hero.look.orbC or h.hero.look.accent, Color3.new(1, 1, 1))
end

local function heroAttack(h: Placed): boolean
	local st = heroStats(h)
	local cls = h.hero.class
	local color = heroColor(h)
	local from = h.pos + Vector3.new(0, 3, 0)
	local pk = h.hero.passive and h.hero.passive.k
	if cls == "farm" then return false end
	-- Hall of Mirrors: every 9s enemies in range walk backwards
	if pk == "illusion" then
		h.illuT -= st.rate
		if h.illuT <= 0 then
			h.illuT = 9
			local list = inRange(h, st)
			for _, e in list do
				if not e.boss then e.backUntil = now() + (h.evo and 3.5 or 2.5) end
			end
			if #list > 0 then fx("magic", h.pos, h.pos, Color3.fromRGB(80, 180, 255), st.range) end
		end
	end
	if cls == "support" then return false end
	local list = inRange(h, st)
	if #list == 0 then
		h.ramp = math.max(0, h.ramp - 0.15)
		return false
	end
	h.attacks += 1
	h.ramp = math.min(1, h.ramp + 0.08)
	if cls == "slow" then
		for _, e in list do
			strike(h, e, st.dmg, st)
			slowEnemy(e, st.slow or 0.6, 1.2)
		end
		fx("magic", h.pos, h.pos, color, st.range)
	elseif cls == "melee" then
		for _, e in list do
			strike(h, e, st.dmg, st)
		end
		fx("slam", h.pos, h.pos, color, st.range)
	else
		local t = pickTarget(h, list) :: Enemy
		local tp = enemyPos(t)
		local mp = h.model:GetPivot().Position
		h.model:PivotTo(CFrame.lookAt(mp, Vector3.new(tp.X, mp.Y, tp.Z)))
		local targets = { t }
		-- Twin Cannons: a second target
		if pk == "multi" and #list > 1 and math.random() * 100 < (h.hero.passive.v.c or 30) * (h.evo and 1.5 or 1) then
			for _, e in list do
				if e ~= t then
					table.insert(targets, e)
					break
				end
			end
		end
		for _, tg in targets do
			local p = enemyPos(tg)
			if cls == "chain" then
				local hit = { tg }
				local last = tg
				fx("bolt", from, p, color)
				for _ = 1, (st.chain or 2) do
					local nxt: Enemy? = nil
					local nd = 16 * 16
					for _, e in S.enemies do
						if canHit(h, e, st) and not table.find(hit, e) then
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
				for i, e in hit do
					strike(h, e, st.dmg * (0.85 ^ (i - 1)), st)
				end
			elseif cls == "splash" then
				fx("shot", from, p, color, st.splash)
				for _, e in around(p, st.splash or 6) do
					if canHit(h, e, st) then
						strike(h, e, st.dmg, st)
						if st.slow then slowEnemy(e, st.slow, 1.5) end
					end
				end
			else
				fx(cls == "sniper" and "snipe" or "shot", from, p, color)
				strike(h, tg, st.dmg, st)
				-- Endless Beam: also hits the enemy right behind
				if pk == "pierce" then
					local behind: Enemy? = nil
					for _, e in list do
						if e ~= tg and e.dist < tg.dist and (not behind or e.dist > behind.dist) then behind = e end
					end
					if behind then
						fx("shot", p, enemyPos(behind), color)
						strike(h, behind, st.dmg * (h.hero.passive.v.p or 60) / 100, st)
					end
				end
			end
		end
	end
	Rig.attack(h.model)
	return true
end

------------------------------------------------------------------ ultimates
local function ultCooldown(h: Placed): number
	local st = Config.statsAt(h.hero, h.pa, h.stars)
	local cd = h.evo and Config.ULT_CD_EVO or Config.ULT_CD
	if h.perk == "ultcd" then cd *= 0.65 end
	cd *= 1 - math.min(0.6, st.ultFast)
	return cd
end

local function doUlt(h: Placed)
	local st = heroStats(h)
	local cls = h.hero.class
	local list = inRange(h, st)
	local name = h.hero.name
	local gold = Color3.fromRGB(255, 214, 10)
	fx("ult", h.pos, h.pos, heroColor(h), st.range, (h.hero.ult and h.hero.ult.name or Config.Ults[cls].name):upper() .. "!")
	if name == "Nebulos" then
		-- SNAP: half of all normal enemies turn to dust, big ones take 20% and get stunned
		local norm = {}
		for _, e in S.enemies do
			if not e.dead and not e.big then table.insert(norm, e) end
		end
		for i = #norm, 2, -1 do
			local j = math.random(1, i)
			norm[i], norm[j] = norm[j], norm[i]
		end
		for i = 1, math.ceil(#norm / 2) do
			hurt(norm[i], norm[i].hp + norm[i].maxHp * 9, h, true)
		end
		for _, e in S.enemies do
			if not e.dead and e.big then
				hurt(e, e.maxHp * 0.2, h, true)
				e.stunUntil = math.max(e.stunUntil, now() + 1)
			end
		end
		fx("ult", h.pos, h.pos, gold, 200, "SNAP!")
		return
	end
	if name == "Bloomroot" then
		-- root walls on the road nearest to Bloomroot
		local bestD, bestDist = math.huge, 0
		for d = 0, World.pathLen, 3 do
			local q = World.posAt(d)
			local m = (q - h.pos).Magnitude
			if m < bestD then bestD, bestDist = m, d end
		end
		for i = 1, (h.evo and 3 or 2) do
			local d = math.clamp(bestDist - (i - 1) * 8, 4, World.pathLen - 4)
			local pos, dir = World.posAt(d)
			local part = Instance.new("Part")
			part.Size = Vector3.new(10, 6, 2.5)
			part.Anchored = true
			part.CanCollide = false
			part.Material = Enum.Material.Wood
			part.Color = Color3.fromRGB(90, 140, 60)
			part.CFrame = CFrame.lookAt(pos + Vector3.new(0, 3, 0), pos + Vector3.new(0, 3, 0) + dir)
			part.Parent = World.arenaFolder.Fx
			table.insert(S.walls, { dist = d, hp = (350 + 90 * S.wave) * (h.evo and 1.5 or 1), part = part })
		end
		return
	end
	if #list == 0 and cls ~= "farm" and cls ~= "support" then return end
	if cls == "ranged" then
		h.barrage = 14
		h.barrageT = 0
	elseif cls == "sniper" then
		local tg = list[1]
		for _, e in list do
			if e.hp > tg.hp then tg = e end
		end
		fx("beam", h.pos + Vector3.new(0, 3, 0), enemyPos(tg), Color3.new(1, 1, 1), 1.5)
		hurt(tg, st.dmg * 10, h)
	elseif cls == "splash" then
		local best, bc = list[1], 0
		for _, e in list do
			local n = #around(enemyPos(e), 18)
			if n > bc then best, bc = e, n end
		end
		local p = enemyPos(best)
		fx("meteor", p, p, Color3.fromRGB(255, 159, 28), 18)
		task.delay(0.6, function()
			for _, e in around(p, 18) do
				hurt(e, st.dmg * 6, h)
			end
		end)
	elseif cls == "chain" then
		for _, e in list do
			fx("bolt", h.pos + Vector3.new(0, 10, 0), enemyPos(e), heroColor(h))
			hurt(e, st.dmg * 3, h)
		end
	elseif cls == "melee" then
		for _, e in list do
			hurt(e, st.dmg * 5, h)
			e.stunUntil = math.max(e.stunUntil, now() + (e.boss and 0.5 or 1.5))
		end
	elseif cls == "slow" then
		for _, e in list do
			e.stunUntil = math.max(e.stunUntil, now() + (e.boss and 1 or 3))
			fx("freeze", enemyPos(e), enemyPos(e), Color3.fromRGB(190, 225, 255), 3)
		end
	elseif cls == "farm" then
		local v = math.floor((st.income or 0) * 1.5)
		local ps = S.players[h.owner]
		if ps then ps.cash += v end
		fx("text", h.pos, h.pos, Color3.fromRGB(125, 255, 138), 1, "+$" .. v)
	elseif cls == "support" then
		h.overUntil = now() + 8
		for _, o in nearby(h, st.range) do
			o.overUntil = now() + 8
		end
	end
end

function Match.ult(plr: Player, uid: any)
	if type(uid) ~= "number" then return false, nil end
	for _, h in S.heroes do
		if h.uid == uid and h.owner == plr then
			if h.pa[1] + h.pa[2] + h.pa[3] < Config.ULT_LEVEL then return false, "Upgrade twice to unlock the Ultimate" end
			if h.ultCd > 0 then return false, ("Ready in %ds"):format(math.ceil(h.ultCd)) end
			h.ultCd = ultCooldown(h)
			h.model:SetAttribute("UltReady", false)
			track(h, "u", 1)
			doUlt(h)
			if h.perk == "ult2" then task.delay(1, function()
				if table.find(S.heroes, h) then doUlt(h) end
			end) end
			return true, nil
		end
	end
	return false, "Not your hero"
end

------------------------------------------------------------------ hud + state
local function hud()
	local boss = nil
	for _, e in S.enemies do
		if e.boss and not e.dead then boss = { name = Config.Enemies[e.kind].name, hp = e.hp / e.maxHp } end
	end
	for plr, st in S.players do
		(R.Hud :: RemoteEvent):FireClient(plr, {
			active = true,
			state = S.state,
			mode = S.modeName,
			wave = S.wave,
			waves = S.totalWaves,
			baseHp = math.max(0, math.ceil(S.baseHp)),
			maxHp = S.maxHp,
			cash = math.floor(st.cash),
			placed = st.placed,
			max = Config.MAX_PLACED,
			enemies = #S.enemies,
			breakTime = S.breakTimer > 0 and math.ceil(S.breakTimer) or 0,
			speed = S.speed,
			boss = boss,
			kills = st.kills,
		})
	end
	World.baseLabel.Text = ("🏙️ CITY %d/%d"):format(math.max(0, math.ceil(S.baseHp)), S.maxHp)
end

local function clearArena()
	for _, e in S.enemies do
		if e.model then e.model:Destroy() end
	end
	for _, h in S.heroes do
		h.model:Destroy()
	end
	for _, w in S.walls do
		w.part:Destroy()
	end
	for _, c in S.clones do
		c.part:Destroy()
	end
	S.enemies, S.heroes, S.queue, S.walls, S.clones = {}, {}, {}, {}, {}
end

local function today(): string
	return os.date("!%Y-%m-%d") :: string
end

local function finish(win: boolean)
	if S.state ~= "playing" then return end
	S.state = "ended"
	local mode = Config.Modes[S.mode]
	local cleared = win and S.wave or math.max(0, S.wave - 1)
	for plr, st in S.players do
		local prof = Data.get(plr)
		local res = { win = win, wave = cleared, mode = S.modeName, kills = st.kills }
		if prof then
			local gems = math.floor((cleared * 10 + (win and 250 or 0)) * mode.gems)
			if win and prof.fwDay ~= today() then
				prof.fwDay = today()
				gems += 500
				res.firstWin = true
			end
			local xp = 20 * cleared + (win and 100 or 0)
			local web = 4 * cleared + (win and 40 or 0)
			local shards = win and (S.mode == "hard" and 2 or 1) or (cleared >= 10 and 1 or 0)
			prof.gems += gems
			prof.pass.xp += xp
			prof.web += web
			prof.shards += shards
			prof.bestWave = math.max(prof.bestWave or 0, cleared)
			if S.mode == "endless" then prof.endless = math.max(prof.endless or 0, cleared) end
			if win then
				prof.wins = (prof.wins or 0) + 1
				for _, id in st.team do
					prof.us[id] = prof.us[id] or {}
					prof.us[id].w = (prof.us[id].w or 0) + 1
				end
			end
			res.gems, res.xp, res.web, res.shards = gems, xp, web, shards
			Data.mark(plr)
			onFinish(plr)
		end
		(R.Result :: RemoteEvent):FireClient(plr, res)
	end
	task.delay(7, function()
		clearArena()
		for plr in S.players do
			(R.Hud :: RemoteEvent):FireClient(plr, { active = false })
			local ch = plr.Character
			if ch then ch:PivotTo(World.lobbySpawn) end
		end
		S.players = {}
		S.state = "idle"
		S.speed = 1
	end)
end

local waveCleared: () -> ()
local function startWave()
	if S.wave > 0 then waveCleared() end
	S.wave += 1
	S.queue = Config.waveList(S.wave, S.totalWaves)
	S.spawnTimer = 0
	local total = S.totalWaves > 0 and ("/" .. S.totalWaves) or ""
	notifyAll(("🌊 Wave %d%s"):format(S.wave, total))
end

function Match.start(list: { Player }, mode: string)
	local m = Config.Modes[mode] or Config.Modes.normal
	S.state = "playing"
	S.mode = Config.Modes[mode] and mode or "normal"
	S.modeName = m.name
	S.totalWaves = m.waves
	S.hpMul = m.hp
	S.wave = 0
	S.paidWave = 0
	S.speed = 1
	S.players = {}
	clearArena()
	local bonusHp = 0
	for _, plr in list do
		local prof = Data.get(plr)
		local team = prof and table.clone(prof.team) or {}
		local counts = Config.teamCounts(team)
		if (counts["The City Forces"] or 0) >= 3 then bonusHp += 15 end
		S.players[plr] = { cash = Config.START_CASH, placed = 0, team = team, counts = counts, kills = 0, dmg = 0 }
		local ch = plr.Character
		if ch then ch:PivotTo(World.arenaSpawn * CFrame.new(math.random(-8, 8), 0, 0)) end
	end
	S.maxHp = Config.BASE_HP + bonusHp
	S.baseHp = S.maxHp
	S.breakTimer = 10
	notifyAll(("⚔️ %s! Pick a hero from the bar at the bottom, then tap the grass."):format(m.name))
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
		clearArena()
		S.state = "idle"
	end
end

-- pay the end-of-wave money once per wave (when it's cleared, or when the next wave rolls in)
function waveCleared()
	if S.paidWave == S.wave then return end
	S.paidWave = S.wave
	local bonus = 60 + 18 * S.wave
	for _, st in S.players do
		st.cash += bonus
	end
	for _, h in S.heroes do
		h.waves += 1
		local pk = h.hero.passive and h.hero.passive.k
		local pv = h.hero.passive and h.hero.passive.v or {}
		if h.hero.class == "farm" then
			local st = S.players[h.owner]
			local inc = Config.statsAt(h.hero, h.pa, h.stars).income or 0
			if pk == "harvest" then inc *= 1 + math.min(pv.max or 100, (pv.p or 8) * h.waves) / 100 end
			if pk == "jackpot" and math.random() * 100 < (pv.c or 50) then
				inc *= 2
				fx("text", h.pos, h.pos, Color3.fromRGB(255, 210, 63), 1, "JACKPOT!")
			end
			inc = math.floor(inc)
			if st and inc > 0 then
				st.cash += inc
				fx("text", h.pos, h.pos, Color3.fromRGB(125, 255, 138), 1, "+$" .. inc)
			end
			-- Savings path: interest on your cash
			if st and h.pa[3] > 0 then st.cash += math.min(150, math.floor(st.cash * 0.02)) end
		end
	end
	notifyAll(("✅ Wave %d done! +$%d"):format(S.wave, bonus))
end

function Match.step(realDt: number)
	if S.state ~= "playing" then return end
	local dt = realDt * S.speed
	S.clock += dt
	local t = now()
	-- between waves
	if S.breakTimer > 0 then
		S.breakTimer -= dt
		if S.breakTimer <= 0 then startWave() end
	end
	-- spawn
	if #S.queue > 0 then
		S.spawnTimer -= dt
		if S.spawnTimer <= 0 then
			local item = table.remove(S.queue, 1) :: { any }
			spawnEnemy(item[1])
			S.spawnTimer = item[2] or 0.85
		end
	end
	-- move enemies
	for i = #S.enemies, 1, -1 do
		local e = S.enemies[i]
		if e.dead then
			table.remove(S.enemies, i)
		else
			if t >= e.slowUntil then e.slowMul = 1 end
			local info = Config.Enemies[e.kind]
			-- Menders heal everyone around them
			if info.heal then
				e.healT -= dt
				if e.healT <= 0 then
					e.healT = 2
					local p = enemyPos(e)
					for _, o in around(p, 10) do
						if o ~= e then
							o.hp = math.min(o.maxHp, o.hp + o.maxHp * 0.06)
							if o.fill then o.fill.Size = UDim2.fromScale(math.clamp(o.hp / o.maxHp, 0, 1), 1) end
						end
					end
					fx("heal", p, p, Color3.fromRGB(128, 237, 153), 10)
				end
			end
			-- the boss calls for help
			if e.boss then
				e.summonT -= dt
				if e.summonT <= 0 then
					e.summonT = 8
					for k = 1, 3 do
						spawnEnemy("normal", math.max(0, e.dist - 3 * k), 0.8)
					end
					fx("magic", enemyPos(e), enemyPos(e), Color3.fromRGB(150, 60, 220), 10)
				end
			end
			local move = 0
			if t >= e.stunUntil then
				move = e.speed * e.slowMul * dt
				if t < e.backUntil then move = -move * 0.8 end
			end
			-- root walls block the road (flyers go over)
			if move > 0 and not e.fly then
				for wi = #S.walls, 1, -1 do
					local w = S.walls[wi]
					if e.dist <= w.dist and e.dist + move >= w.dist - 1.5 then
						move = math.max(0, w.dist - 1.5 - e.dist)
						w.hp -= (info.dmg or 5) * 4 * dt
						if w.hp <= 0 then
							w.part:Destroy()
							table.remove(S.walls, wi)
						end
						break
					end
				end
			end
			e.dist = math.max(0, e.dist + move)
			if e.dist >= World.pathLen then
				S.baseHp -= info.dmg or 5
				e.dead = true
				e.model:Destroy()
				table.remove(S.enemies, i)
				fx("hit", World.path[#World.path], World.path[#World.path], Color3.new(1, 0.2, 0.2), 8)
			else
				local pos, dir = World.posAt(e.dist)
				local p = pos + Vector3.new(0, e.lift, 0);
				(e.model.PrimaryPart :: BasePart).CFrame = CFrame.lookAt(p, p + (t < e.backUntil and -dir or dir))
			end
		end
	end
	if S.baseHp <= 0 then
		finish(false)
		return
	end
	-- Mystic clones walk back down the road and hit what they touch
	for i = #S.clones, 1, -1 do
		local c = S.clones[i]
		c.dist -= 8 * dt
		local pos = World.posAt(math.max(0, c.dist))
		c.part.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0))
		for _, e in S.enemies do
			if not e.dead and not e.fly and math.abs(e.dist - c.dist) < 2 then
				hurt(e, c.dmg, c.owner, true)
				c.hits -= 1
				if c.hits <= 0 then break end
			end
		end
		if c.hits <= 0 or c.dist <= 0 then
			c.part:Destroy()
			table.remove(S.clones, i)
		end
	end
	-- heroes
	for _, h in S.heroes do
		if h.ultCd > 0 then
			h.ultCd -= dt
			if h.ultCd <= 0 and h.pa[1] + h.pa[2] + h.pa[3] >= Config.ULT_LEVEL then h.model:SetAttribute("UltReady", true) end
		end
		-- Bullet Storm
		if h.barrage > 0 then
			h.barrageT -= dt
			if h.barrageT <= 0 then
				h.barrageT = 0.08
				h.barrage -= 1
				local st = heroStats(h)
				local list = inRange(h, st)
				local tg = pickTarget(h, list)
				if tg then
					fx("shot", h.pos + Vector3.new(0, 3, 0), enemyPos(tg), heroColor(h))
					strike(h, tg, st.dmg, st)
				end
			end
		end
		h.cd -= dt
		if h.cd <= 0 then
			if heroAttack(h) then
				h.cd = heroStats(h).rate
			else
				h.cd = 0.15
			end
		end
	end
	-- wave cleared?
	-- end of a wave: everything spawned. The next wave comes 5s after the road is clear,
	-- or after WAVE_OVERTIME seconds even if a few enemies are still walking.
	if S.wave > 0 and #S.queue == 0 then
		local last = S.totalWaves > 0 and S.wave >= S.totalWaves
		if #S.enemies == 0 then
			if last then
				finish(true)
				return
			end
			if S.breakTimer <= 0 or S.breakTimer > 5 then
				waveCleared()
				S.breakTimer = 5
			end
		elseif S.breakTimer <= 0 and not last then
			S.breakTimer = Config.WAVE_OVERTIME
		end
	end
end

------------------------------------------------------------------ player actions
function Match.place(plr: Player, heroId: string, pos: Vector3)
	local st = S.players[plr]
	if not st or S.state ~= "playing" then return false, "You're not in a battle" end
	local prof = Data.get(plr)
	local hero = Config.HeroById[heroId]
	if not (prof and hero and prof.owned[heroId] and table.find(st.team, heroId)) then return false, "That hero isn't on your team" end
	local ok, why = World.validSpot(pos)
	if not ok then return false, why end
	for _, h in S.heroes do
		local d = h.pos - pos
		if Vector3.new(d.X, 0, d.Z).Magnitude < 4 then return false, "Too close to another hero" end
	end
	if st.placed >= Config.MAX_PLACED then return false, ("Max %d heroes"):format(Config.MAX_PLACED) end
	local cost = Config.placeCost(hero)
	if st.cash < cost then return false, ("Need $%d"):format(cost) end
	local folder = ServerStorage:FindFirstChild("HeroTemplates")
	local tpl = folder and folder:FindFirstChild(heroId)
	if not tpl then return false, "That hero is still loading, try again in a moment" end
	st.cash -= cost
	st.placed += 1
	local model = tpl:Clone()
	local y = World.ARENA.Y + (model:GetAttribute("Lift") or 3)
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
	local evolved = prof.evo[heroId] == true
	model:SetAttribute("Uid", S.nextId)
	model:SetAttribute("Owner", plr.UserId)
	model:SetAttribute("HeroId", heroId)
	model:SetAttribute("Level", 0)
	model:SetAttribute("Evolved", evolved)
	model:SetAttribute("UltReady", false)
	model.Parent = World.arenaFolder.Heroes
	Rig.play(model, "IdleAnim")
	if evolved then Rig.evolveGlow(model, hero) end
	table.insert(S.heroes, {
		uid = S.nextId,
		owner = plr,
		hero = hero,
		pa = { 0, 0, 0 },
		spent = cost,
		pos = p,
		model = model,
		cd = 0.3,
		stars = math.min(prof.owned[heroId] or 1, 5),
		evo = evolved,
		perk = evolved and Config.evoPerk(heroId).k or nil,
		ultCd = 0,
		attacks = 0,
		ramp = 0,
		waves = 0,
		overUntil = 0,
		illuT = 3,
		barrage = 0,
		barrageT = 0,
		targeting = "First",
	})
	fx("place", p, p, Config.Rarities[hero.rarity].color, 5)
	return true, nil
end

local function find(plr: Player, uid: number): (Placed?, number?)
	for i, h in S.heroes do
		if h.uid == uid and h.owner == plr then return h, i end
	end
	return nil, nil
end

function Match.upgrade(plr: Player, uid: any, path: any)
	if type(uid) ~= "number" or type(path) ~= "number" or path < 1 or path > 3 then return false, "Bad request" end
	path = math.floor(path)
	local st = S.players[plr]
	local h = find(plr, uid)
	if not (st and h) then return false, "Not your hero" end
	local info = Config.pathInfo(h.hero, h.pa, path, h.evo)
	if info.max then return false, "That path is maxed" end
	if info.lock then return false, info.lock end
	local cost = info.cost :: number
	if st.cash < cost then return false, ("Need $%d"):format(cost) end
	st.cash -= cost
	h.spent += cost
	h.pa[path] += 1
	local lvl = h.pa[1] + h.pa[2] + h.pa[3]
	h.model:SetAttribute("Level", lvl)
	if lvl >= Config.ULT_LEVEL and h.ultCd <= 0 then h.model:SetAttribute("UltReady", true) end
	fx("place", h.pos, h.pos, Color3.fromRGB(255, 220, 80), 6)
	if lvl == Config.ULT_LEVEL then fx("text", h.pos, h.pos, Color3.fromRGB(255, 220, 80), 1, "ULTIMATE UNLOCKED!") end
	return true, nil
end

function Match.sell(plr: Player, uid: any)
	if type(uid) ~= "number" then return false, nil end
	local st = S.players[plr]
	local h, i = find(plr, uid)
	if not (st and h and i) then return false, "Not your hero" end
	st.cash += math.floor(h.spent * 0.5)
	st.placed -= 1
	h.model:Destroy()
	table.remove(S.heroes, i)
	return true, nil
end

local TARGETS = { "First", "Last", "Strong", "Close" }
function Match.target(plr: Player, uid: any)
	if type(uid) ~= "number" then return false, nil end
	local h = find(plr, uid)
	if not h then return false, nil end
	local i = table.find(TARGETS, h.targeting) or 1
	h.targeting = TARGETS[i % #TARGETS + 1]
	return true, h.targeting
end

function Match.setSpeed(plr: Player)
	if not S.players[plr] or S.state ~= "playing" then return 1 end
	S.speed = S.speed == 1 and 2 or 1
	notifyAll(("⏩ %s set the speed to %dx"):format(plr.Name, S.speed))
	return S.speed
end

function Match.skip(plr: Player)
	if not S.players[plr] or S.state ~= "playing" then return false end
	if S.breakTimer > 0.5 then
		S.breakTimer = 0.01
		return true
	end
	return false
end

function Match.info(plr: Player, uid: any)
	if type(uid) ~= "number" then return nil end
	local h = find(plr, uid)
	if not h then return nil end
	local st = heroStats(h)
	local paths = {}
	for i = 1, 3 do
		local pi = Config.pathInfo(h.hero, h.pa, i, h.evo)
		paths[i] = {
			name = Config.PATH_NAMES[h.hero.class][i],
			tier = h.pa[i],
			cost = pi.cost,
			max = pi.max,
			lock = pi.lock,
			desc = Config.pathDesc(h.hero, i, h.pa[i] + 1),
		}
	end
	local lvl = h.pa[1] + h.pa[2] + h.pa[3]
	return {
		uid = uid,
		id = h.hero.id,
		evo = h.evo,
		perk = h.perk and Config.evoPerk(h.hero.id).name or nil,
		class = h.hero.class,
		dmg = math.floor(st.dmg * 10) / 10,
		range = math.floor(st.range * 10) / 10,
		rate = math.floor(st.rate * 100) / 100,
		income = st.income and math.floor(st.income) or nil,
		buff = st.buff,
		detect = st.detect,
		paths = paths,
		level = lvl,
		ultUnlocked = lvl >= Config.ULT_LEVEL,
		ultCd = math.max(0, math.ceil(h.ultCd)),
		ultName = h.hero.ult and h.hero.ult.name or Config.Ults[h.hero.class].name,
		targeting = h.targeting,
		sell = math.floor(h.spent * 0.5),
	}
end

------------------------------------------------------------------ lobby pads (one per mode)
local function onPad(pad: BasePart): { Player }
	local list = {}
	for _, plr in Players:GetPlayers() do
		local ch = plr.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local rel = pad.CFrame:PointToObjectSpace(root.Position)
			if math.abs(rel.X) < pad.Size.X / 2 + 1 and math.abs(rel.Z) < pad.Size.Z / 2 + 1 and rel.Y > -2 and rel.Y < 8 then table.insert(list, plr) end
		end
	end
	return list
end

local function padLoop()
	local counting: string? = nil
	while true do
		task.wait(0.5)
		if S.state == "idle" or S.state == "countdown" then
			local found: string? = nil
			local on = {}
			for _, mode in Config.MODE_ORDER do
				local pad = World.pads[mode]
				local list = pad and onPad(pad.part) or {}
				if #list > 0 and (found == nil or mode == counting) then
					found, on = mode, list
				end
			end
			for _, mode in Config.MODE_ORDER do
				local pad = World.pads[mode]
				if pad and mode ~= found then pad.label.Text = ("⚔️ %s: step on the pad!"):format(Config.Modes[mode].name) end
			end
			if not found then
				S.state = "idle"
				counting = nil
			else
				if counting ~= found then
					counting = found
					S.state = "countdown"
					S.countdown = 8
				end
				S.countdown -= 0.5
				local pad = World.pads[found :: string]
				pad.label.Text = ("⚔️ Starting in %d… (%d player%s)"):format(math.ceil(S.countdown), #on, #on == 1 and "" or "s")
				if S.countdown <= 0 then
					counting = nil
					Match.start(on, found :: string)
				end
			end
		else
			for _, mode in Config.MODE_ORDER do
				local pad = World.pads[mode]
				if pad then
					pad.label.Text = S.state == "playing" and ("⚔️ Battle in progress: %s wave %d"):format(S.modeName, S.wave) or "⚔️ Battle ending…"
				end
			end
		end
	end
end

Match._S = S -- for tests

function Match.init(remotes: Folder, finished: (Player) -> ())
	R = remotes
	onFinish = finished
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
