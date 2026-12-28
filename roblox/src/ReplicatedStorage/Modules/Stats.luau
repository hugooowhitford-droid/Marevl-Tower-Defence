--!strict
-- Hero stats, upgrade paths and Ultimate cooldowns, ported from the web game's tStats0 / pathInfo.
-- The maths runs in web pixels like the original; the result is converted to studs at the end.
local Config = require(script.Parent.Config)

local Stats = {}

export type Unit = {
	h: any, -- the hero record (Heroes.luau)
	stars: number,
	evo: boolean,
	perk: string?,
	p: { k: string, v: { [string]: number } }, -- the passive, boosted when evolved
	dmg: number,
	range: number,
	rate: number,
	cost: number,
	income: number,
	buff: number,
}

-- the hero as a player owns it: evolution boosts stats and the passive (×1.5, or ×2 with Mastery)
function Stats.unit(h: any, stars: number?, evo: boolean?): Unit
	local ev = evo == true
	local perk = ev and h.evo and h.evo.perk or nil
	local pm = (perk == "passive2") and 2 or 1.5
	local v = {}
	for k, x in h.passive.v do
		v[k] = (ev and k ~= "n" and k ~= "a") and math.floor(x * pm * 10 + 0.5) / 10 or x
	end
	local function r25(x: number): number
		return math.floor(x / 25 + 0.5) * 25
	end
	return {
		h = h,
		stars = math.clamp(stars or 1, 1, 5),
		evo = ev,
		perk = perk,
		p = { k = h.passive.k, v = v },
		dmg = h.dmg * (ev and 1.6 or 1),
		range = math.floor(h.range * (ev and 1.1 or 1) + 0.5),
		rate = h.rate * (ev and 0.85 or 1),
		cost = r25(h.cost * (ev and 1.15 or 1)),
		income = math.floor(h.income * (ev and 1.5 or 1) + 0.5),
		buff = h.buff * (ev and 1.4 or 1),
	}
end

export type State = {
	pa: { number }, -- tiers bought on the three paths
	buff: number?, -- best support aura on this hero
	aspd: number?, -- extra attack speed (hymn)
	ramp: number?, -- 0..1 for the ramp passive
	waves: number?, -- waves survived (harvest)
	over: boolean?, -- support Ultimate overdrive
	det: boolean?, -- can see hidden thanks to a support
}

export type Computed = {
	dmg: number,
	range: number, -- studs
	rangePx: number,
	rate: number,
	splash: number, -- studs
	splashPx: number,
	chain: number,
	slow: number,
	income: number,
	buff: number,
	det: boolean,
}

function Stats.compute(u: Unit, t: State): Computed
	local h = u.h
	local P = u.p
	local v = P.v
	local sm = 1 + 0.08 * (u.stars - 1)
	local bf = t.buff or 0
	local eag = P.k == "eagle" and 1 + v.p / 100 or 1
	local ramp = P.k == "ramp" and 1 + v.p / 100 * (t.ramp or 0) or 1
	local asp = 1 + (t.aspd or 0)
	local reach = P.k == "aoereach" and 1 + (v.p or 0) / 400 or 1
	local harv = P.k == "harvest" and 1 + math.min(v.max, v.p * (t.waves or 0)) / 100 or 1
	local a, b, c = t.pa[1], t.pa[2], t.pa[3]
	local mD = 1.42 ^ a * 1.05 ^ (b + c)
	local mR = 0.82 ^ b * 0.97 ^ (a + c) * (b >= 4 and 0.8 or 1)
	local mG = 1 + 0.1 * c + 0.02 * (a + b) + (c >= 4 and 0.15 or 0)
	local mS = 1 + 0.12 * c + 0.03 * (a + b)
	local ch = (c >= 1 and 1 or 0) + (c >= 3 and 1 or 0)
	local sl = 0.07 * c + 0.02 * (a + b)
	local mI = (1 + 0.7 * a) * (1 + 0.25 * c)
	local bB = 0.06 * a + 0.015 * (b + c)
	local s = {
		dmg = u.dmg * mD * sm * (1 + bf),
		rangePx = u.range * mG * (1 + bf * 0.5) * eag * reach,
		rate = u.rate * mR * (h.el == "tech" and 0.87 or 1) / ramp / asp / (t.over and 1.6 or 1),
		splashPx = h.splash * mS,
		chain = h.chain + ch,
		slow = math.max(0.2, h.slow - sl),
		income = u.income * mI * sm * harv,
		buff = u.buff + bB,
		det = (Config.CLS[h.cls].detect ~= nil) or h.el == "light" or c >= 2 or t.det == true or P.k == "hunter",
		range = 0,
		splash = 0,
	}
	-- evolution perks
	if u.perk == "range" then
		s.rangePx *= 1.25
	elseif u.perk == "speed" then
		s.rate /= 1.4
	elseif u.perk == "aoe" then
		s.splashPx *= 1.3
		s.chain += 2
		if h.cls == "melee" or h.cls == "slow" then
			s.rangePx *= 1.2
		end
	end
	s.range = s.rangePx * Config.PX
	s.splash = s.splashPx * Config.PX
	return s
end

-- what buying the next tier of a path costs, or why it can't be bought
function Stats.pathInfo(u: Unit, pa: { number }, i: number): { cost: number?, max: boolean?, lock: string? }
	local max = u.evo and 5 or 4
	if pa[i] >= max then
		return { max = true }
	end
	local used = 0
	for _, x in pa do
		if x > 0 then
			used += 1
		end
	end
	if pa[i] == 0 and used >= 2 then
		return { lock = "You can only use 2 of the 3 paths on one hero." }
	end
	if pa[i] + 1 > 2 then
		for j, x in pa do
			if j ~= i and x > 2 then
				return { lock = "Only one path can go past tier 2." }
			end
		end
	end
	local thrift = u.p.k == "thrifty" and 1 - u.p.v.p / 100 or 1
	local cost = math.floor(u.cost * Config.PATH_COST[pa[i] + 1] * thrift / 25 + 0.5) * 25
	return { cost = cost }
end

function Stats.level(pa: { number }): number
	return pa[1] + pa[2] + pa[3]
end

function Stats.ultCooldown(u: Unit, pa: { number }): number
	local cd = u.evo and Config.ULT_CD_EVO or Config.ULT_CD
	if u.perk == "ultcd" then
		cd *= 0.65
	end
	local cls = u.h.cls
	if pa[3] >= 4 and cls ~= "farm" and cls ~= "support" then
		cd *= 0.7
	end
	if cls == "support" then
		cd *= 1 - 0.1 * pa[2]
	end
	return cd
end

function Stats.pathDesc(u: Unit, i: number, tier: number): string
	local d = Config.PATH_DESC[u.h.cls]
	return d and d[i] and d[i][tier] or ""
end

-- the passive, with the evolved numbers written into its description
function Stats.passiveText(u: Unit): string
	local desc = u.h.passive.desc
	if not u.evo then
		return desc
	end
	local base = u.h.passive.v
	for k, x in u.p.v do
		local old = base[k]
		if old and old ~= x then
			desc = desc:gsub(tostring(old), tostring(x), 1)
		end
	end
	return desc
end

return Stats
