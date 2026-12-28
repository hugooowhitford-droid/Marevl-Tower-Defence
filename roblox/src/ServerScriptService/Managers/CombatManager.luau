--!strict
-- Damage, kills, hero attacks and Ultimates (ported from the web game's hurt, kill, fire, attack0,
-- doUlt and ultTwist). Everything is decided here on the server; clients only get events to draw.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Config)

local Combat = {}

local PX = Config.PX
local function px(n: number): number
	return n * PX
end

local function elColor(t: any): string
	return Config.ELS[t.u.h.el].pal[1]
end

----------------------------------------------------------------------------------------------------
-- damage
----------------------------------------------------------------------------------------------------
local function dmgMod(m: any, t: any, f: any): number
	local P = t.u.p
	local k, v = P.k, P.v
	local x = 1
	if k == "boss" and (f.boss or f.mini) then
		x *= 1 + v.p / 100
	elseif k == "aoereach" then
		x *= 1 + (v.p or 0) / 300
	elseif k == "first" and not f.hitBy[t.uid] then
		x *= 1 + v.p / 100
	elseif k == "hunter" and f.hidden then
		x *= 1 + v.p / 100
	elseif k == "laststand" and m.hp < m.maxHp / 2 then
		x *= 1 + v.p / 100
	elseif k == "team" then
		x *= 1 + v.p / 100 * math.min(4, t.near or 0)
	elseif k == "growth" then
		x *= 1 + math.min(v.max, v.p * math.floor((t.kills or 0) / 10)) / 100
	end
	if t.u.perk == "might" then
		x *= 1.15
	end
	return x
end

function Combat.hurt(m: any, f: any, dmg: number, t: any?)
	if f.dead then
		return
	end
	if f.shieldT > 0 then
		if m.rng:NextNumber() < 0.15 then
			m:emit({ k = "txt", p = f.pos, s = "BLOCKED", c = "#9bd0ff" })
		end
		return
	end
	if f.shieldHits > 0 and t then
		f.shieldHits -= 1
		m:emit({ k = "shield", id = f.id, n = f.shieldHits })
		return
	end
	local el = t and t.u.h.el or nil
	local crit = false
	if t then
		dmg *= dmgMod(m, t, f)
		if t.pa[1] >= 4 and m.rng:NextNumber() < 0.2 then
			dmg *= 3
			crit = true
		end
		f.hitBy[t.uid] = true
		crit = crit or t._crit == true
	end
	local real = el == "dark" and dmg or math.max(dmg - f.armor, dmg * 0.3)
	f.hp -= real
	m:hit(f, real, crit)
	if t then
		t.dealt += real
		m:trackHero(t, "d", real)
	end
	local e2 = (t and t.u.perk == "elem") and 2 or 1
	if el == "fire" then
		f.burn = math.max(f.burn, dmg * 0.2 * e2)
		f.burnT = 2
		f.burnBy = t
	elseif el == "ice" then
		f.slowF = math.min(f.slowF, f.boss and 0.85 or (e2 > 1 and 0.55 or 0.72))
		f.slowT = math.max(f.slowT, 1)
	elseif el == "nature" then
		f.poison = math.max(f.poison, dmg * 0.13 * e2)
		f.poisonT = 3
		f.poisonBy = t
	end
	if t and f.hp > 0 then
		local P = t.u.p
		local k, v = P.k, P.v
		if k == "shred" and f.armor > 0 then
			f.armor = math.max(0, f.armor - v.a)
		elseif k == "stun" and m.rng:NextNumber() * 100 < v.c * e2 then
			f.stunT = math.max(f.stunT, f.boss and 0.2 or 0.6)
		elseif k == "freeze" and m.rng:NextNumber() * 100 < v.c * e2 then
			f.stunT = math.max(f.stunT, f.boss and 0.3 or 1)
			m:emit({ k = "frz", id = f.id, dur = f.stunT })
		elseif k == "venom" then
			f.poison = math.max(f.poison, dmg * v.p / 100)
			f.poisonT = 4
			f.poisonBy = t
		elseif k == "execute" and not f.boss and not f.mini and f.hp / f.maxHp < v.p / 100 then
			f.hp = 0
			m:emit({ k = "txt", p = f.pos, s = "EXECUTE", c = "#ff4d5e" })
		end
	end
	if f.hp <= 0 then
		Combat.kill(m, f, t)
	end
end

function Combat.kill(m: any, f: any, t: any?)
	if f.dead then
		return
	end
	f.dead = true
	m.foeById[f.id] = nil
	local rw = f.rw
	m:track("kills", 1)
	if f.boss then
		m:track("bosses", 1)
	end
	if t then
		t.kills += 1
		m:trackHero(t, "k", 1)
		local P = t.u.p
		if P.k == "bounty" then
			rw += P.v.b
		end
		if t.u.perk == "bounty" then
			rw += 5
		end
		if P.k == "boom" then
			local dm = f.maxHp * P.v.p / 100
			m:emit({ k = "boom", p = f.pos, r = px(60), c = "#ff9f1c" })
			for _, o in m.foes do
				if not o.dead and o ~= f and (o.pos - f.pos).Magnitude < px(60) then
					Combat.hurt(m, o, dm, nil)
				end
			end
		end
	end
	-- farm Bounty path: +$2 a tier for every kill anywhere
	local bo = 0
	for _, o in m.units do
		if o.u.h.cls == "farm" then
			bo += o.pa[2] * 2
		end
	end
	rw += bo
	for plr in m.cash do
		m.cash[plr] += rw
	end
	m:emit({ k = "die", id = f.id, rw = rw, u = t and t.uid or nil })
	if f.split == 1 then
		for i = 0, 1 do
			m.Wave.spawn(m, { type = "speedy", hpM = f.hpM }, math.max(0, f.d - px(8) + i * px(16)))
		end
	end
end

----------------------------------------------------------------------------------------------------
-- targeting
----------------------------------------------------------------------------------------------------
function Combat.targets(m: any, t: any, st: any): { any }
	local out = {}
	local r = st.range + px(8)
	local flyOk = Config.FLYHIT[t.u.h.cls]
	for _, f in m.foes do
		if not f.dead and (not f.hidden or st.det) and (not f.fly or flyOk) then
			local d = f.pos - t.pos
			if d.X * d.X + d.Z * d.Z <= r * r then
				table.insert(out, f)
			end
		end
	end
	return out
end

function Combat.choose(t: any, l: { any }): any?
	if #l == 0 then
		return nil
	end
	local mode = t.mode
	local best = l[1]
	for i = 2, #l do
		local f = l[i]
		if mode == "Strongest" then
			if f.hp > best.hp then
				best = f
			end
		elseif mode == "Last" then
			if f.d < best.d then
				best = f
			end
		elseif mode == "Closest" then
			if (f.pos - t.pos).Magnitude < (best.pos - t.pos).Magnitude then
				best = f
			end
		elseif f.d > best.d then
			best = f
		end
	end
	return best
end

local function zapExtra(m: any, t: any, f: any, dmg: number, st: any)
	if t.u.h.el ~= "lightning" then
		return
	end
	for _, o in m.foes do
		if not o.dead and o ~= f and (not o.hidden or st.det) and (o.pos - f.pos).Magnitude < px(90) then
			m:emit({ k = "bolt", a = f.id, b = o.id, c = "#ffe14d" })
			Combat.hurt(m, o, dmg * 0.4, t)
			return
		end
	end
end

local function pierceHit(m: any, t: any, f: any, dmg: number)
	if t.u.p.k ~= "pierce" then
		return
	end
	local best = nil
	for _, o in m.foes do
		if not o.dead and o ~= f and o.d < f.d and f.d - o.d < px(55) and (not best or o.d > best.d) then
			best = o
		end
	end
	if best then
		Combat.hurt(m, best, dmg * t.u.p.v.p / 100, t)
	end
end

local function atkMult(m: any, t: any): number
	local P = t.u.p
	local x = 1
	t.atkCount += 1
	if P.k == "crit" and m.rng:NextNumber() * 100 < P.v.c then
		x = 2.5
	end
	if P.k == "nth" and t.atkCount % P.v.n == 0 then
		x = P.v.m
	end
	if P.k == "ramp" then
		t.ramp = math.min(1, t.ramp + 0.07)
	end
	if t.u.perk == "crit3" and t.atkCount % 3 == 0 and x < 2 then
		x = 2
	end
	return x
end

-- delayed actions (projectile hits, meteor impacts)
function Combat.later(m: any, delay: number, fn: () -> ())
	table.insert(m.pend, { t = delay, fn = fn })
end

----------------------------------------------------------------------------------------------------
-- attacks
----------------------------------------------------------------------------------------------------
local function attack(m: any, t: any, st: any, tg: any?, list: { any }): boolean
	local h = t.u.h
	local c = h.cls
	local col = elColor(t)
	if c == "melee" then
		for _, f in list do
			Combat.hurt(m, f, st.dmg, t)
		end
		m:emit({ k = "atk", u = t.uid, e = list[1] and list[1].id or nil, s = "melee", r = st.range, c = col })
		return true
	elseif c == "slow" then
		for _, f in list do
			Combat.hurt(m, f, st.dmg, t)
			f.slowF = math.min(f.slowF, f.boss and math.max(0.6, st.slow) or st.slow)
			f.slowT = 1.3
		end
		m:emit({ k = "atk", u = t.uid, e = list[1] and list[1].id or nil, s = "pulse", r = st.range, c = "#bde0fe" })
		return true
	end
	assert(tg, "target")
	if c == "sniper" then
		m:emit({ k = "atk", u = t.uid, e = tg.id, s = "beam", c = col })
		Combat.hurt(m, tg, st.dmg, t)
		zapExtra(m, t, tg, st.dmg, st)
		pierceHit(m, t, tg, st.dmg)
		return true
	elseif c == "chain" then
		local cur = tg
		local hit = { [tg] = true }
		local ids = {}
		for i = 0, st.chain - 1 do
			if not cur then
				break
			end
			table.insert(ids, cur.id)
			Combat.hurt(m, cur, st.dmg * 0.85 ^ i, t)
			local nx, nd = nil, math.huge
			for _, f in m.foes do
				if not f.dead and not hit[f] and (not f.hidden or st.det) then
					local d = (f.pos - cur.pos).Magnitude
					if d < px(105) and d < nd then
						nx, nd = f, d
					end
				end
			end
			if nx then
				hit[nx] = true
			end
			cur = nx
		end
		m:emit({ k = "atk", u = t.uid, e = tg.id, s = "chain", ids = ids, c = col })
		return true
	elseif c == "splash" then
		local flight = (tg.pos - t.pos).Magnitude / px(340)
		local dmg, rad = st.dmg, st.splash
		local det = st.det
		m:emit({ k = "atk", u = t.uid, e = tg.id, s = "lob", ft = flight, r = rad, c = col })
		Combat.later(m, flight, function()
			local at = tg.pos
			for _, f in m.foes do
				if not f.dead and not f.fly and (not f.hidden or det) and (f.pos - at).Magnitude <= rad then
					Combat.hurt(m, f, dmg, t)
				end
			end
		end)
		return true
	end
	-- ranged: a fast projectile
	local flight = (tg.pos - t.pos).Magnitude / px(620)
	local dmg = st.dmg
	m:emit({ k = "atk", u = t.uid, e = tg.id, s = "shot", ft = flight, c = col })
	Combat.later(m, flight, function()
		if not tg.dead then
			Combat.hurt(m, tg, dmg, t)
			zapExtra(m, t, tg, dmg, st)
			pierceHit(m, t, tg, dmg)
		end
	end)
	return true
end

function Combat.fire(m: any, t: any): boolean
	local st = m.Units.stats(m, t)
	local list = Combat.targets(m, t, st)
	if #list == 0 then
		return false
	end
	local am = atkMult(m, t)
	st.dmg *= am
	t._crit = am > 1
	local c = t.u.h.cls
	local P = t.u.p
	if c ~= "melee" and c ~= "slow" and P.k == "multi" and #list > 1 and m.rng:NextNumber() * 100 < P.v.c then
		local tg = Combat.choose(t, list) :: any
		local others = {}
		for _, f in list do
			if f ~= tg then
				table.insert(others, f)
			end
		end
		attack(m, t, st, tg, list)
		attack(m, t, st, others[m.rng:NextInteger(1, #others)], list)
		return true
	end
	if c == "melee" or c == "slow" then
		if P.k == "aoedouble" and m.rng:NextNumber() * 100 < (P.v.c or 0) then
			Combat.later(m, 0.15, function()
				local st2 = m.Units.stats(m, t)
				local l2 = Combat.targets(m, t, st2)
				if #l2 > 0 then
					attack(m, t, st2, nil, l2)
				end
			end)
		end
		return attack(m, t, st, nil, list)
	end
	return attack(m, t, st, Combat.choose(t, list), list)
end

----------------------------------------------------------------------------------------------------
-- Ultimates
----------------------------------------------------------------------------------------------------
local function twist(m: any, t: any, list: { any }, st: any)
	local h = t.u.h
	local el = h.el
	local pw = h.ult.pow or 1
	local R = st.range > 0 and st.range or px(150)
	if el == "fire" then
		local at = (list[1] or t).pos
		table.insert(m.zones, { pos = at, r = px(70), t = 4, dps = math.max(st.dmg, 8) * 0.6 * pw, src = t })
		m:emit({ k = "zone", p = at, r = px(70), dur = 4, c = "#ff5a36" })
	elseif el == "ice" then
		for _, f in list do
			f.stunT = math.max(f.stunT, f.boss and 0.6 or 1.6)
			m:emit({ k = "frz", id = f.id, dur = f.stunT })
		end
	elseif el == "lightning" then
		local all = {}
		for _, f in m.foes do
			if not f.dead then
				table.insert(all, f)
			end
		end
		for _ = 1, math.min(5, #all) do
			local f = all[m.rng:NextInteger(1, #all)]
			m:emit({ k = "sky", id = f.id, c = "#ffe14d" })
			Combat.hurt(m, f, math.max(st.dmg, 10) * pw, t)
		end
	elseif el == "dark" then
		for _, f in list do
			f.d = math.max(0, f.d - (f.boss and px(15) or px(60) * pw))
			f.pos = m.path:at(f.d)
		end
		m:emit({ k = "ring", p = t.pos, r = R, c = "#9d4edd" })
	elseif el == "nature" then
		for _, f in list do
			f.stunT = math.max(f.stunT, f.boss and 0.4 or 1.2)
			f.poison = math.max(f.poison, math.max(st.dmg, 8) * 0.3 * pw)
			f.poisonT = 5
			f.poisonBy = t
		end
		m:emit({ k = "roots", ids = (function()
			local ids = {}
			for _, f in list do
				table.insert(ids, f.id)
			end
			return ids
		end)() })
	elseif el == "light" then
		m.hp = math.min(m.maxHp, m.hp + 5)
		for _, f in m.foes do
			if (f.pos - t.pos).Magnitude < R * 1.3 then
				f.hidden = false
				f.shieldHits = 0
				m:emit({ k = "reveal", id = f.id })
			end
		end
		m:emit({ k = "ring", p = t.pos, r = R * 1.3, c = "#fff3b0" })
	elseif el == "tech" then
		local tg = nil
		for _, f in m.foes do
			if not f.dead and (not tg or f.hp > tg.hp) then
				tg = f
			end
		end
		if tg then
			m:emit({ k = "orbital", id = tg.id, c = "#00b4d8" })
			Combat.hurt(m, tg, math.max(st.dmg, 10) * 3 * pw, t)
		end
	end
end

local function doUlt(m: any, t: any)
	local h = t.u.h
	local st = m.Units.stats(m, t)
	local c = h.cls
	local list = Combat.targets(m, t, st)
	t._crit = true
	if h.id == "nebulos" then
		-- half of all normal enemies turn to dust; bosses take 20% and are stunned
		local norm = {}
		for _, f in m.foes do
			if not f.dead and not f.boss and not f.mini then
				table.insert(norm, f)
			end
		end
		for i = #norm, 2, -1 do
			local j = m.rng:NextInteger(1, i)
			norm[i], norm[j] = norm[j], norm[i]
		end
		for i = 1, math.ceil(#norm / 2) do
			m:emit({ k = "dust", id = norm[i].id })
			Combat.hurt(m, norm[i], norm[i].hp + norm[i].maxHp * 9, t)
		end
		for _, f in m.foes do
			if not f.dead and (f.boss or f.mini) then
				Combat.hurt(m, f, f.maxHp * 0.2, t)
				f.stunT = math.max(f.stunT, 1)
			end
		end
		return
	end
	if c == "ranged" then
		t.barrage = 14
		t.barT = 0
	elseif c == "sniper" and #list > 0 then
		local tg = list[1]
		for _, f in list do
			if f.hp > tg.hp then
				tg = f
			end
		end
		m:emit({ k = "atk", u = t.uid, e = tg.id, s = "bigbeam", c = "#ffffff" })
		Combat.hurt(m, tg, st.dmg * 10, t)
	elseif c == "splash" and #list > 0 then
		local best, bc = list[1], 0
		for _, f in list do
			local n = 0
			for _, o in list do
				if (o.pos - f.pos).Magnitude < px(120) then
					n += 1
				end
			end
			if n > bc then
				best, bc = f, n
			end
		end
		local at = best.pos
		m:emit({ k = "meteor", p = at, r = px(120), c = elColor(t) })
		Combat.later(m, 0.6, function()
			t._crit = true
			for _, f in m.foes do
				if not f.dead and (f.pos - at).Magnitude < px(120) then
					Combat.hurt(m, f, st.dmg * 6, t)
				end
			end
		end)
	elseif c == "chain" then
		local ids = {}
		for _, f in list do
			table.insert(ids, f.id)
			Combat.hurt(m, f, st.dmg * 3, t)
		end
		m:emit({ k = "storm", u = t.uid, ids = ids, c = elColor(t) })
	elseif c == "melee" then
		for _, f in list do
			Combat.hurt(m, f, st.dmg * 5, t)
			f.stunT = math.max(f.stunT, f.boss and 0.5 or 1.5)
		end
		m:emit({ k = "quake", p = t.pos, r = st.range * 1.7 })
	elseif c == "slow" then
		for _, f in list do
			f.stunT = math.max(f.stunT, f.boss and 1 or 3)
			m:emit({ k = "frz", id = f.id, dur = f.stunT })
		end
		m:emit({ k = "ring", p = t.pos, r = st.range, c = "#bde0fe" })
	elseif c == "farm" then
		local v = math.floor(st.income * 1.5)
		m.cash[t.owner] = (m.cash[t.owner] or 0) + v
		m:emit({ k = "txt", p = t.pos, s = "+$" .. v, c = "#7dff8a" })
	elseif c == "support" then
		for _, o in m.units do
			if (o.pos - t.pos).Magnitude <= st.range then
				o.overT = 8
			end
		end
		m:emit({ k = "ring", p = t.pos, r = st.range, c = "#7dff8a" })
	end
	twist(m, t, list, st)
end

-- the player pressed the Ultimate button
function Combat.ult(m: any, t: any): (boolean, string?)
	if Config.ULT_LEVEL > t.level then
		return false, "Buy 2 upgrade tiers to unlock the Ultimate."
	end
	if t.ultCd > 0 then
		return false, "The Ultimate is still charging."
	end
	if t.stunT > 0 then
		return false, "This hero is frozen!"
	end
	local h = t.u.h
	local c = h.cls
	if h.id ~= "nebulos" and c ~= "farm" and c ~= "support" then
		if #Combat.targets(m, t, m.Units.stats(m, t)) == 0 then
			return false, "No enemies in range!"
		end
	end
	t.ultCd = m.Units.ultCooldown(t)
	t.model:SetAttribute("UltReadyAt", workspace:GetServerTimeNow() + t.ultCd / m.speed)
	m:track("ults", 1)
	m:trackHero(t, "u", 1)
	m:emit({ k = "ult", u = t.uid, n = h.ult.name, cls = c, el = h.el, c = elColor(t) })
	-- a short wind-up so the animation lands with the hit
	Combat.later(m, 0.6, function()
		if t.removed then
			return
		end
		doUlt(m, t)
		if t.u.perk == "ult2" then
			Combat.later(m, 0.7, function()
				if not t.removed then
					m:emit({ k = "txt", p = t.pos, s = "ENCORE!", c = "#ffd23f" })
					doUlt(m, t)
				end
			end)
		end
	end)
	return true
end

----------------------------------------------------------------------------------------------------
-- per-step updates for heroes, projectiles and burning ground
----------------------------------------------------------------------------------------------------
function Combat.step(m: any, dt: number)
	for _, p in m.pend do
		p.t -= dt
		if p.t <= 0 then
			p.done = true
			p.fn()
		end
	end
	local keep = {}
	for _, p in m.pend do
		if not p.done then
			table.insert(keep, p)
		end
	end
	m.pend = keep
	local zones = {}
	for _, z in m.zones do
		z.t -= dt
		for _, f in m.foes do
			if not f.dead and not f.fly and (f.pos - z.pos).Magnitude < z.r then
				f.hp -= z.dps * dt
				if f.hp <= 0 then
					Combat.kill(m, f, z.src)
				end
			end
		end
		if z.t > 0 then
			table.insert(zones, z)
		end
	end
	m.zones = zones
	for _, t in m.units do
		if t.ultCd > 0 then
			t.ultCd -= dt
		end
		if t.overT > 0 then
			t.overT -= dt
		end
		if t.barrage > 0 then
			t.barT -= dt
			if t.barT <= 0 then
				t.barT = 0.07
				t.barrage -= 1
				local st = m.Units.stats(m, t)
				local l = Combat.targets(m, t, st)
				if #l > 0 then
					local tg = l[m.rng:NextInteger(1, #l)]
					local flight = (tg.pos - t.pos).Magnitude / px(720)
					m:emit({ k = "atk", u = t.uid, e = tg.id, s = "shot", ft = flight, c = elColor(t) })
					local dmg = st.dmg * 1.2
					Combat.later(m, flight, function()
						Combat.hurt(m, tg, dmg, t)
					end)
				end
			end
		end
	end
	for _, t in m.units do
		if t.stunT > 0 then
			t.stunT -= dt
			continue
		end
		local cls = t.u.h.cls
		if cls == "farm" or cls == "support" then
			continue
		end
		t.cd -= dt
		if t.cd <= 0 then
			if Combat.fire(m, t) then
				t.cd = m.Units.stats(m, t).rate
			else
				t.cd = 0.08
				if t.ramp > 0 then
					t.ramp = math.max(0, t.ramp - 0.04)
				end
			end
		end
	end
end

return Combat
