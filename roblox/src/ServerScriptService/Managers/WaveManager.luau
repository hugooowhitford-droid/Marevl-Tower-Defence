--!strict
-- Waves, enemies walking the road and boss abilities (ported from the web game's makeWave,
-- startWave, spawnFoe, bossAbility and the enemy part of gUpdate). Enemies are plain data on the
-- server; clients draw them from the snapshots the match sends.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Config)

local Wave = {}

local PX = Config.PX

export type Foe = { [string]: any }

-- the list of enemies for wave w
function Wave.make(m: any, w: number): { { type: string, gap: number, hpM: number, boss: any? } }
	local diff = m.diff
	if m.mode == "endless" then
		diff = (2 + w * 0.12) * m.modeHp
	end
	local hpM = (1 + 0.16 * w + 0.011 * w * w) * diff * m.partyHp
	local q = {}
	local function add(t: string, n: number, gap: number)
		for _ = 1, n do
			table.insert(q, { type = t, gap = gap, hpM = hpM })
		end
	end
	local ci = m.chapter.index - 1
	local story = m.mode ~= "endless"
	add("normal", 4 + math.floor(w * 1.3), 0.85)
	if w >= 2 then
		add("speedy", 2 + w, 0.42)
	end
	if w >= 3 then
		add("slow", math.floor(w / 3), 1.5)
	end
	if (ci >= 1 or not story) and w >= 3 then
		add("hidden", math.floor((w - 1) / 2), 0.8)
	end
	if w >= 5 then
		add("armored", math.floor(w / 2.5), 1.05)
	end
	if w >= 6 then
		add("splitter", math.floor(w / 3), 1)
	end
	if w >= 4 and (ci >= 1 or w >= 6 or not story) then
		add("flyer", math.floor(w / 3), 0.9)
	end
	if w >= 5 then
		add("guard", math.floor(w / 4), 1.2)
	end
	if w >= 7 then
		add("mender", math.floor(w / 5), 1.4)
	end
	for i = #q, 2, -1 do
		if m.rng:NextNumber() < 0.4 then
			local j = m.rng:NextInteger(1, i)
			q[i], q[j] = q[j], q[i]
		end
	end
	if story and w == math.ceil(m.total / 2) then
		table.insert(q, { type = "brute", gap = 2, hpM = hpM })
	end
	if story and w == m.total then
		table.insert(q, { type = "boss", gap = 3, hpM = m.modeHp * m.partyHp, boss = m.chapter.boss })
	end
	if not story then
		if w % 5 == 0 and w % 10 ~= 0 then
			table.insert(q, { type = "brute", gap = 2, hpM = hpM })
		end
		if w % 10 == 0 then
			local ch = Config.Chapters[((w // 10 - 1) % #Config.Chapters) + 1]
			table.insert(q, { type = "boss", gap = 3, hpM = (0.6 + w * 0.06) * m.partyHp, boss = ch.boss })
		end
	end
	return q
end

function Wave.start(m: any)
	if m.wave > 0 then
		local bonus = math.floor(60 + 18 * m.wave)
		for plr in m.cash do
			local farm = 0
			for _, t in m.units do
				if t.owner == plr and t.u.h.cls == "farm" then
					local inc = m.Units.stats(m, t).income
					local P = t.u.p
					if P.k == "jackpot" and m.rng:NextNumber() * 100 < P.v.c then
						inc *= 2
						m:emit({ k = "txt", p = t.pos, s = "JACKPOT!", c = "#ffd23f" })
					end
					t.waves += 1
					farm += inc
					m:emit({ k = "txt", p = t.pos, s = "+$" .. math.floor(inc), c = "#7dff8a" }, plr)
				end
				if t.owner == plr and t.u.h.cls == "farm" and t.pa[3] > 0 then
					farm += math.min(150 * t.pa[3], m.cash[plr] * 0.02 * t.pa[3])
				end
			end
			m.cash[plr] += math.floor(bonus + farm)
		end
		for _, t in m.units do
			if t.u.p.k == "heal" then
				m.hp = math.min(m.maxHp, m.hp + t.u.p.v.h)
				m:emit({ k = "txt", p = t.pos, s = "+" .. t.u.p.v.h .. " HP", c = "#ff8fa3" })
			end
		end
		m:track("waves", 1)
	end
	m.wave += 1
	m.queue = Wave.make(m, m.wave)
	m.spawnT = 0.3
	m.timer = math.max(14, 22 - m.wave * 0.3)
	local boss = nil
	for _, q in m.queue do
		if q.type == "boss" then
			boss = q.boss
		end
	end
	m:emit({ k = "wave", w = m.wave, boss = boss and boss.name or nil })
	m.skipVotes = {}
end

local function baseOf(e: any): Foe
	if e.type == "boss" then
		local bb = e.boss
		return {
			name = bb.name,
			hp = bb.hp * e.hpM,
			spd = bb.spd,
			rw = 400,
			dmg = 999,
			color = bb.color,
			sz = 2.6,
			armor = bb.armor or 0,
			boss = true,
			ab = table.clone(bb.abilities or {}),
			cd = bb.cd or 8,
		}
	end
	local b = table.clone(Config.Enemies[e.type])
	b.hp *= e.hpM
	return b
end

function Wave.spawn(m: any, e: any, d: number?): Foe
	local b = baseOf(e)
	m.nextId += 1
	local f: Foe = b
	f.id = m.nextId
	f.type = e.type
	f.maxHp = b.hp
	f.d = d or 0
	f.spd = b.spd * PX * (m.mods.fast and 1.4 or 1)
	f.hitBy = {}
	f.stunT, f.slowF, f.slowT = 0, 1, 0
	f.burn, f.burnT, f.poison, f.poisonT = 0, 0, 0, 0
	f.abT = b.cd or 0
	f.abI = 0
	f.shieldT, f.dashT = 0, 0
	f.hpM = e.hpM
	f.armor = f.armor or 0
	f.fly = b.fly == 1
	f.hidden = b.hidden == 1
	f.mini = b.mini == 1
	f.shieldHits = b.shieldHits or 0
	f.pos = m.path:at(f.d)
	table.insert(m.foes, f)
	m.foeById[f.id] = f
	m:emit({
		k = "spawn",
		id = f.id,
		t = f.type,
		n = f.name,
		c = f.color,
		sz = b.sz or 1,
		hp = math.floor(f.maxHp),
		spd = f.spd,
		d = f.d,
		fly = f.fly or nil,
		hid = f.hidden or nil,
		sh = f.shieldHits > 0 and f.shieldHits or nil,
	})
	if f.boss then
		m:emit({ k = "boss", id = f.id, n = f.name, c = f.color, hp = math.floor(f.maxHp) })
	end
	return f
end

function Wave.ability(m: any, f: Foe, a: string)
	if a == "summon" then
		for i = 0, 3 do
			Wave.spawn(m, { type = i % 2 == 1 and "speedy" or "normal", hpM = math.max(1, f.hpM * (1 + m.wave * 0.15)) * m.diff }, math.max(0, f.d - (10 + i * 14) * PX))
		end
	elseif a == "freeze" then
		local r = 170 * PX
		for _, t in m.units do
			if (t.pos - f.pos).Magnitude < r and t.u.perk ~= "unfreeze" then
				t.stunT = 2.6
				m:emit({ k = "stun", u = t.uid, dur = 2.6 })
			end
		end
	elseif a == "shield" then
		f.shieldT = 2.6
	elseif a == "dash" then
		f.dashT = 1.6
	elseif a == "heal" then
		local v = f.maxHp * 0.06
		f.hp = math.min(f.maxHp, f.hp + v)
	end
	m:emit({ k = "ab", id = f.id, a = a })
end

-- move enemies, tick their effects; returns false if the match ended
function Wave.step(m: any, dt: number): boolean
	-- spawning
	if #m.queue > 0 then
		m.spawnT -= dt
		if m.spawnT <= 0 then
			local e = table.remove(m.queue, 1)
			Wave.spawn(m, e, 0)
			m.spawnT = #m.queue > 0 and m.queue[1].gap or 0
		end
	elseif m.wave < m.total then
		if m.wave > 0 and #m.foes == 0 then
			m.timer = math.min(m.timer, 3)
		end
		m.timer -= dt
		if m.timer <= 0 then
			Wave.start(m)
		end
	elseif #m.foes == 0 then
		m:finish(true)
		return false
	end
	for _, f in m.foes do
		if f.dead then
			continue
		end
		if f.heal == 1 then
			f.healT = (f.healT or 2.5) - dt
			if f.healT <= 0 then
				f.healT = 2.5
				local r = 75 * PX
				for _, o in m.foes do
					if not o.dead and o ~= f and (o.pos - f.pos).Magnitude < r then
						o.hp = math.min(o.maxHp, o.hp + o.maxHp * 0.08)
					end
				end
				m:emit({ k = "heal", id = f.id })
			end
		end
		if f.boss and not f.p2 and f.hp < f.maxHp * 0.5 then
			f.p2 = true
			f.spd *= 1.3
			f.armor += 2
			f.cd *= 0.7
			table.insert(f.ab, "summon")
			table.insert(f.ab, "shield")
			m:emit({ k = "enrage", id = f.id, n = f.name })
		end
		if f.burnT > 0 then
			f.burnT -= dt
			f.hp -= f.burn * dt
			if f.hp <= 0 then
				m.Combat.kill(m, f, f.burnBy)
				continue
			end
		end
		if f.poisonT > 0 then
			f.poisonT -= dt
			f.hp -= f.poison * dt
			if f.hp <= 0 then
				m.Combat.kill(m, f, f.poisonBy)
				continue
			end
		end
		if f.slowT > 0 then
			f.slowT -= dt
			if f.slowT <= 0 then
				f.slowF = 1
			end
		end
		if f.stunT > 0 then
			f.stunT -= dt
			if not f.boss then
				continue
			end
		end
		if f.boss then
			f.abT -= dt
			if f.abT <= 0 and #f.ab > 0 then
				f.abI += 1
				Wave.ability(m, f, f.ab[(f.abI - 1) % #f.ab + 1])
				f.abT = f.cd
			end
			if f.shieldT > 0 then
				f.shieldT -= dt
			end
			if f.dashT > 0 then
				f.dashT -= dt
			end
		end
		local sp = f.spd * f.slowF * (f.dashT > 0 and 3 or 1) * (f.stunT > 0 and 0.3 or 1)
		f.d += sp * dt
		if f.d >= m.path.len then
			f.dead = true
			m.foeById[f.id] = nil
			m.hp -= f.dmg
			m:emit({ k = "leak", id = f.id, dmg = math.min(f.dmg, m.hp + f.dmg) })
			if m.hp <= 0 then
				m.hp = 0
				m:finish(false)
				return false
			end
			continue
		end
		f.pos = m.path:at(f.d)
	end
	local alive = {}
	for _, f in m.foes do
		if not f.dead then
			table.insert(alive, f)
		end
	end
	m.foes = alive
	return true
end

return Wave
