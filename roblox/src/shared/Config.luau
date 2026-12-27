--!strict
-- Brick Heroes TD: game rules and data. Heroes come from HeroData (all 92 from the web game);
-- what they wear comes from HeroLooks (Roblox catalog items).
local HeroData = require(script.Parent.HeroData)

local Config = {}

Config.START_GEMS = 500
Config.TEAM_SIZE = 6
Config.MAX_PLACED = 15
Config.START_CASH = 600
Config.BASE_HP = 150
Config.PITY = 60 -- normal banner: a Mythic or better within this many summons

-- summoning (same prices as the web game)
Config.SUMMON_COST = 100
Config.SUMMON10_COST = 900
Config.WEB_COST = 50 -- Web-Verse banner, paid in Web Tokens
Config.WEB10_COST = 450
Config.WEB_PITY = 400
Config.WEB_START = 100

local C = Color3.fromRGB

Config.Rarities = {
	{ name = "Common", color = C(183, 192, 208), weight = 49.8, cost = 200, mult = 1 },
	{ name = "Rare", color = C(63, 169, 255), weight = 30, cost = 300, mult = 1.35 },
	{ name = "Epic", color = C(182, 92, 255), weight = 14, cost = 450, mult = 1.85 },
	{ name = "Legendary", color = C(255, 176, 32), weight = 5, cost = 650, mult = 2.6 },
	{ name = "Mythic", color = C(255, 59, 107), weight = 1, cost = 900, mult = 3.7 },
	{ name = "ULTRA", color = C(46, 242, 208), weight = 0.2, cost = 1300, mult = 5.2 },
	{ name = "EXCLUSIVE", color = C(255, 79, 216), weight = 0, cost = 1600, mult = 7 },
	{ name = "LIMITED", color = C(180, 255, 58), weight = 0, cost = 1200, mult = 3 },
}
Config.EXCLUSIVE = 7
Config.LIMITED = 8

-- the Web-Verse event heroes are LIMITED; this is the rarity they roll as on the event banner
Config.LIMITED_BASE = {
	punk_spinner = 2,
	ghost_weaver = 3,
	night_web = 3,
	ham_slinger = 3,
	web_walker = 4,
	midtown_shadow = 4,
	kiko_sp_4rk = 4,
	web_warrior_2099 = 5,
} :: { [string]: number }
Config.WEB_WEIGHTS = { [2] = 57.8, [3] = 30, [4] = 12, [5] = 0.2 }

-- Hero Dust: duplicates give dust, dust adds stars to heroes you already own
Config.DUST_GAIN = { 5, 10, 25, 60, 150, 300, 500, 60 }
Config.DUST_COST = { 60, 120, 300, 800, 2000, 4000, 6000, 800 }
function Config.craftCost(r: number): number
	return math.floor(Config.DUST_COST[r] * 0.5)
end

-- evolution: finish the hero's challenge, then pay Evo Shards and gems
Config.EVO_SHARDS = { 0, 0, 3, 5, 8, 12, 15, 5 }
Config.EVO_GEMS = { 0, 0, 500, 1000, 2000, 3000, 4000, 1000 }
Config.EVO_QUESTS = {
	{ k = "k", text = "Defeat %s enemies with this hero", need = { 0, 0, 250, 500, 800, 1200, 1600, 500 } },
	{ k = "d", text = "Deal %s damage with this hero", need = { 0, 0, 25000, 80000, 200000, 300000, 400000, 80000 } },
	{ k = "u", text = "Use this hero's Ultimate %s times", need = { 0, 0, 10, 25, 50, 75, 100, 25 } },
	{ k = "w", text = "Win %s battles with this hero on your team", need = { 0, 0, 3, 6, 10, 15, 20, 6 } },
}
Config.EVO_PERKS = {
	{ k = "ultcd", name = "Quick Charge", desc = "Ultimate recharges 35% faster" },
	{ k = "aoe", name = "Wider Reach", desc = "+30% splash, +2 chains, +20% melee and pulse range" },
	{ k = "elem", name = "Elemental Overload", desc = "Stun and freeze chances are doubled" },
	{ k = "range", name = "Long Arm", desc = "+25% range" },
	{ k = "crit3", name = "Triple Threat", desc = "Every 3rd attack is a 2× critical hit" },
	{ k = "ult2", name = "Encore", desc = "Ultimate fires twice" },
	{ k = "bounty", name = "Prize Hunter", desc = "Kills give +$5" },
	{ k = "might", name = "Unshakable", desc = "+15% damage" },
	{ k = "speed", name = "Hyperdrive", desc = "+40% attack speed" },
	{ k = "passive2", name = "Mastery", desc = "Passive is doubled instead of ×1.5" },
}
local function hash(s: string): number
	local n = 0
	for i = 1, #s do
		n = (n * 31 + string.byte(s, i)) % 100003
	end
	return n
end
function Config.evoQuest(id: string)
	return Config.EVO_QUESTS[hash(id) % #Config.EVO_QUESTS + 1]
end
function Config.evoPerk(id: string)
	return Config.EVO_PERKS[(hash(id) * 3 + 1) % #Config.EVO_PERKS + 1]
end
function Config.canEvolve(r: number): boolean
	return (Config.EVO_SHARDS[r] or 0) > 0
end

-- Hero Pass: Pass XP from every battle (+20 a wave, +100 a win), 50 tiers
Config.PASS_XP = 250
Config.PASS_MAX = 50
Config.PASS_HERO = "mirage_king"
function Config.passReward(i: number): { [string]: any }
	if i == 50 then return { gems = 1000, hero = Config.PASS_HERO } end
	if i == 15 or i == 30 or i == 45 then return { gems = 500, tickets = 1 } end
	if i % 5 == 0 then return { gems = 300, shards = 2 } end
	if i % 3 == 0 then return { dust = 40 + i * 2 } end
	return { gems = 100 + i * 10 }
end

-- daily login (7-day loop)
Config.LOGIN = {
	{ gems = 200 },
	{ dust = 50 },
	{ gems = 400 },
	{ shards = 2 },
	{ gems = 600 },
	{ shards = 3, dust = 100 },
	{ gems = 500, tickets = 1 },
}

-- codes typed in the Codes menu
Config.CODES = {
	release99 = { gems = 10000, tickets = 1, msg = "RELEASE99: +10,000 💎 and 1 🎟️ Mythic Ticket!" },
} :: { [string]: { [string]: any } }
Config.DEV_CODE = "3212"

-- battle modes (one pad each in the lobby)
Config.Modes = {
	normal = { name = "Story", waves = 20, hp = 1, gems = 1, color = C(60, 255, 120), desc = "20 waves. Beat the Hollow Monarch!" },
	hard = { name = "Nightmare", waves = 25, hp = 1.8, gems = 2.2, color = C(255, 70, 90), desc = "25 tough waves for double rewards." },
	endless = { name = "Endless", waves = 0, hp = 1, gems = 0.8, color = C(90, 170, 255), desc = "Waves never stop. How far can you go?" },
} :: { [string]: { [string]: any } }
Config.MODE_ORDER = { "normal", "hard", "endless" }

-- how each class fights
Config.Classes = {
	ranged = { icon = "🎯", label = "Shooter", desc = "Fast single-target attacks." },
	sniper = { icon = "🔭", label = "Sniper", desc = "Huge range and damage. Sees hidden enemies." },
	splash = { icon = "💥", label = "Blaster", desc = "Explosions hit a whole group." },
	chain = { icon = "🔮", label = "Caster", desc = "Energy that chains between enemies." },
	melee = { icon = "👊", label = "Brawler", desc = "Smashes every enemy around them. Can't reach flyers." },
	slow = { icon = "🛡️", label = "Defender", desc = "Pulses that slow everything in range." },
	farm = { icon = "💰", label = "Farm", desc = "Earns cash at the end of every wave." },
	support = { icon = "✚", label = "Support", desc = "Boosts damage and range of nearby heroes." },
} :: { [string]: { icon: string, label: string, desc: string } }
Config.CLASS_ORDER = { "ranged", "sniper", "splash", "chain", "melee", "slow", "farm", "support" }

Config.Ults = {
	ranged = { name = "Bullet Storm", desc = "Fires 14 rapid shots." },
	sniper = { name = "Final Shot", desc = "One huge shot at the strongest enemy in range for 10× damage." },
	splash = { name = "Meteor Strike", desc = "Drops a meteor for 6× damage in a huge area." },
	chain = { name = "Tempest", desc = "Strikes every enemy in range for 3× damage." },
	melee = { name = "Earthshatter", desc = "5× damage to everything nearby, and stuns them." },
	slow = { name = "Time Lock", desc = "Freezes every enemy in range for 3s." },
	farm = { name = "Cash Out", desc = "Instantly earns 1.5× this hero's wave income." },
	support = { name = "Overdrive", desc = "Nearby heroes attack 60% faster for 8s." },
} :: { [string]: { name: string, desc: string } }
Config.ULT_CD = 40
Config.ULT_CD_EVO = 30
Config.ULT_LEVEL = 2 -- total upgrade tiers needed to unlock the Ultimate

-- upgrade paths (like the web game): use 2 of the 3, only one past tier 2
Config.PATH_COST = { 0.5, 0.8, 1.3, 2.1, 3.4 }
Config.PATH_NAMES = {
	ranged = { "Heavy Rounds", "Rapid Fire", "Eagle Sight" },
	sniper = { "Piercing Shot", "Quick Scope", "Long Barrel" },
	splash = { "Bigger Blast", "Fast Fuse", "Wide Burst" },
	chain = { "Overcharge", "Quick Spark", "Long Arc" },
	melee = { "Heavy Hitter", "Flurry", "Long Reach" },
	slow = { "Hard Hit", "Quick Hands", "Deep Chill" },
	farm = { "Big Business", "Bounty", "Savings" },
	support = { "Inspire", "Quick Call", "Wide Aura" },
} :: { [string]: { string } }
Config.PATH_ICONS = { "⚔️", "⚡", "🎯" }

-- teams: 2+ members on your team give each of them bonus damage, 3+ unlock the perk
Config.TEAM_DMG = { 0, 0.05, 0.1, 0.15, 0.2, 0.2 }
Config.Teams = {
	["The City Forces"] = { icon = "🛡️", perk = "+15 City HP", k = "hp" },
	["Freedom Squad"] = { icon = "🦅", perk = "+15% damage to bosses", k = "boss" },
	["The X Squad"] = { icon = "🌀", perk = "+12% range and see hidden enemies", k = "xsq" },
	["The Wonder Seven"] = { icon = "⭐", perk = "+15% damage to brutes and bosses", k = "big" },
	["The Eclipse Order"] = { icon = "🌗", perk = "Attack 10% faster", k = "fast" },
	["The Cosmic Crew"] = { icon = "🚀", perk = "+15% damage to flying enemies", k = "fly" },
	["The Stormbolts"] = { icon = "⚡", perk = "+12% extra damage", k = "dmg" },
	["The Hexhaven Pair"] = { icon = "🔮", perk = "Both on the team: +15% damage, +8% range", k = "pair" },
	["The Web Warriors"] = { icon = "🕸️", perk = "See hidden enemies", k = "webs" },
} :: { [string]: { icon: string, perk: string, k: string } }

export type Hero = {
	id: string,
	name: string,
	title: string,
	rarity: number,
	class: string,
	element: string,
	team: string,
	dmg: number,
	range: number,
	rate: number,
	cost: number,
	splash: number?,
	chain: number?,
	slow: number?,
	income: number?,
	buff: number?,
	passive: any,
	ult: any,
	evo: any,
	bio: string?,
	look: { [string]: any },
}

Config.Heroes = HeroData :: { Hero }
Config.HeroById = {} :: { [string]: Hero }
for _, h in Config.Heroes do
	Config.HeroById[h.id] = h
end

Config.STARTERS = { "city_patrol", "sunspear_guard" }

-- which pool a hero is summoned from
function Config.isLimited(h: Hero): boolean
	return Config.LIMITED_BASE[h.id] ~= nil
end
function Config.inNormalPool(h: Hero): boolean
	return h.rarity <= 6 and not Config.isLimited(h)
end
function Config.tradeable(h: Hero): boolean
	return h.rarity ~= Config.EXCLUSIVE
end

-- team bonuses for a list of hero ids
function Config.teamCounts(ids: { string }): { [string]: number }
	local n = {}
	for _, id in ids do
		local h = Config.HeroById[id]
		if h then n[h.team] = (n[h.team] or 0) + 1 end
	end
	return n
end

-- Enemies, from the web game (speed in studs per second; hp is scaled by the wave)
Config.Enemies = {
	normal = { name = "Gloomling", hp = 20, speed = 6.3, reward = 6, dmg = 5, color = C(123, 201, 80), size = 1 },
	speedy = { name = "Zipper", hp = 13, speed = 12.3, reward = 5, dmg = 3, color = C(249, 199, 79), size = 0.8 },
	slow = { name = "Lumber", hp = 95, speed = 3.6, reward = 14, dmg = 15, color = C(156, 102, 68), size = 1.35 },
	armored = { name = "Plated", hp = 55, speed = 5.1, reward = 12, dmg = 10, color = C(141, 153, 174), size = 1.15, armor = 4 },
	hidden = { name = "Sneak", hp = 28, speed = 7.8, reward = 10, dmg = 6, color = C(200, 182, 255), size = 0.95, hidden = true },
	splitter = { name = "Splitter", hp = 45, speed = 5.7, reward = 9, dmg = 8, color = C(255, 112, 166), size = 1.1, split = true },
	flyer = { name = "Glider", hp = 24, speed = 8.7, reward = 9, dmg = 6, color = C(144, 224, 239), size = 0.95, fly = true },
	guard = { name = "Shieldbearer", hp = 60, speed = 4.8, reward = 13, dmg = 10, color = C(233, 196, 106), size = 1.2, shieldHits = 4 },
	mender = { name = "Mender", hp = 45, speed = 5.4, reward = 14, dmg = 6, color = C(128, 237, 153), size = 1.05, heal = true },
	brute = { name = "GLOOM BRUTE", hp = 520, speed = 3.3, reward = 70, dmg = 40, color = C(90, 24, 154), size = 1.9, armor = 3, big = true },
	boss = { name = "THE HOLLOW MONARCH", hp = 2600, speed = 2.6, reward = 400, dmg = 100, color = C(123, 44, 191), size = 2.6, armor = 5, big = true, boss = true },
} :: { [string]: { [string]: any } }

Config.ENEMY_SPEED = 2 -- the Roblox road is longer than the web one, so everyone walks faster
Config.WAVE_OVERTIME = 25 -- seconds after a wave has fully spawned before the next one comes anyway

-- how tough a wave's enemies are (same curve as the web game)
function Config.waveHpScale(wave: number): number
	return 1 + 0.16 * wave + 0.011 * wave * wave
end

-- what spawns in a wave: list of { kind, gap in seconds }. total = 0 means endless.
function Config.waveList(wave: number, total: number): { { any } }
	local list = {}
	local function add(kind: string, n: number, gap: number)
		for _ = 1, n do
			table.insert(list, { kind, gap })
		end
	end
	local w = wave
	add("normal", 4 + math.floor(w * 1.3), 0.85)
	if w >= 2 then add("speedy", 2 + w, 0.42) end
	if w >= 3 then add("slow", math.floor(w / 3), 1.5) end
	if w >= 3 then add("hidden", math.floor((w - 1) / 2), 0.8) end
	if w >= 5 then add("armored", math.floor(w / 2.5), 1.05) end
	if w >= 6 then add("splitter", math.floor(w / 3), 1) end
	if w >= 6 then add("flyer", math.floor(w / 3), 0.9) end
	if w >= 5 then add("guard", math.floor(w / 4), 1.2) end
	if w >= 7 then add("mender", math.floor(w / 5), 1.4) end
	for i = #list, 2, -1 do
		if math.random() < 0.4 then
			local j = math.random(1, i)
			list[i], list[j] = list[j], list[i]
		end
	end
	if total > 0 then
		if w == math.ceil(total / 2) then table.insert(list, { "brute", 2 }) end
		if w == total then table.insert(list, { "boss", 3 }) end
	else
		if w % 5 == 0 then table.insert(list, { "brute", 2 }) end
		if w % 10 == 0 then table.insert(list, { "boss", 3 }) end
	end
	return list
end

function Config.placeCost(hero: Hero): number
	return hero.cost or Config.Rarities[hero.rarity].cost
end

local function r25(x: number): number
	return math.floor(x / 25 + 0.5) * 25
end

-- the 3 upgrade paths: pa = { a, b, c } tiers bought on each path
function Config.pathInfo(hero: Hero, pa: { number }, i: number, evolved: boolean?): { cost: number?, max: boolean?, lock: string? }
	local max = evolved and 5 or 4
	if pa[i] >= max then return { max = true } end
	local used = 0
	for _, x in pa do
		if x > 0 then used += 1 end
	end
	if pa[i] == 0 and used >= 2 then return { lock = "Only 2 of the 3 paths" } end
	if pa[i] + 1 > 2 then
		for j, x in pa do
			if j ~= i and x > 2 then return { lock = "Only one path past tier 2" } end
		end
	end
	return { cost = r25(Config.placeCost(hero) * Config.PATH_COST[pa[i] + 1]) }
end

function Config.pathDesc(hero: Hero, i: number, n: number): string
	local farm, sup = hero.class == "farm", hero.class == "support"
	if i == 1 then
		if farm then return "+70% income." end
		if sup then return "Boost to nearby heroes is 6% stronger." end
		return "+42% damage" .. (n == 4 and ", and a 20% chance to hit for triple damage." or ".")
	elseif i == 2 then
		if farm then return "+$2 for every enemy defeated, anywhere on the map." end
		if sup then return "Ultimate recharges 10% faster." end
		return "+22% attack speed" .. (n == 4 and ", plus an extra 25% burst of speed." or ".")
	end
	if farm then return "+25% income, and +2% interest on your cash after each wave (up to $150)." end
	if sup then return "+10% aura range." end
	local s = "+10% range"
	if hero.splash and hero.splash > 0 then s ..= ", bigger splash" end
	if hero.chain and hero.chain > 0 and (n == 1 or n == 3) then s ..= ", chains to 1 more enemy" end
	if hero.slow and hero.slow > 0 then s ..= ", stronger slow" end
	if n == 2 then s ..= ", and can see hidden enemies" end
	if n == 4 then s ..= ", +15% more range, and the Ultimate recharges 30% faster" end
	return s .. "."
end

-- a hero's stats from its upgrade paths (same maths as the web game)
function Config.statsAt(hero: Hero, pa: { number }?, stars: number?)
	local p = pa or { 0, 0, 0 }
	local a, b, c = p[1], p[2], p[3]
	local sm = 1 + 0.08 * ((stars or 1) - 1)
	local mD = (1.42 ^ a) * (1.05 ^ (b + c))
	local mR = (0.82 ^ b) * (0.97 ^ (a + c)) * (b >= 4 and 0.8 or 1)
	local mG = 1 + 0.1 * c + 0.02 * (a + b) + (c >= 4 and 0.15 or 0)
	local mS = 1 + 0.12 * c + 0.03 * (a + b)
	local ch = (c >= 1 and 1 or 0) + (c >= 3 and 1 or 0)
	local sl = 0.07 * c + 0.02 * (a + b)
	local mI = (1 + 0.7 * a) * (1 + 0.25 * c)
	local bB = 0.06 * a + 0.015 * (b + c)
	local pk = hero.passive and hero.passive.k
	return {
		dmg = hero.dmg * mD * sm,
		range = hero.range * mG,
		rate = hero.rate * mR * (hero.element == "tech" and 0.87 or 1),
		splash = if hero.splash and hero.splash > 0 then hero.splash * mS else nil,
		chain = if hero.chain and hero.chain > 0 then hero.chain + ch else nil,
		slow = if hero.slow and hero.slow > 0 then math.max(0.2, hero.slow - sl) else nil,
		income = if hero.income and hero.income > 0 then hero.income * mI * sm else nil,
		buff = if hero.buff and hero.buff > 0 then hero.buff + bB else nil,
		detect = hero.class == "sniper" or hero.element == "light" or c >= 2 or pk == "hunter",
		triple = a >= 4 and hero.class ~= "farm" and hero.class ~= "support", -- 20% chance of triple damage
		bounty = if hero.class == "farm" then 2 * b else 0,
		interest = hero.class == "farm" and c > 0,
		ultFast = (c >= 4 and 0.3 or 0) + (hero.class == "support" and 0.1 * b or 0),
		level = a + b + c,
	}
end

function Config.fmt(n: number): string
	if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
	if n >= 1e4 then return string.format("%.1fK", n / 1e3) end
	return tostring(math.floor(n))
end

return Config
