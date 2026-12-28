--!strict
-- Game rules shared by the server and the clients. Hero and chapter data come from the web game.
local RS = script.Parent.Parent
local Heroes = require(RS.CharacterData.Heroes)
local Rules = require(RS.CharacterData.Rules)
local Chapters = require(RS.EnemyData.Chapters)
local Enemies = require(RS.EnemyData.Enemies)

local Config = {}

Config.VERSION = "3.0"

-- the web game's grid: 25 x 16 tiles of 40px. In Roblox a tile is 7 studs.
Config.COLS = 25
Config.ROWS = 16
Config.CELL = 7
Config.PX = 7 / 40 -- studs per web pixel

Config.START_CASH = 600
Config.BASE_HP = 150
Config.TEAM_SIZE = 6
Config.MAX_UNITS = 24 -- per player, keeps big parties smooth
Config.MAX_PARTY = 4
Config.START_GEMS = 600
Config.SELL_REFUND = 0.6
Config.ULT_LEVEL = 2 -- upgrade tiers needed to unlock the Ultimate
Config.ULT_CD = 40
Config.ULT_CD_EVO = 30

-- summoning
Config.SUMMON_COST = 100
Config.SUMMON10_COST = 900
Config.PITY = 60 -- Mythic or better guaranteed within this many hero summons
Config.EVENT_COST = 50
Config.EVENT10_COST = 450
Config.EVENT_PITY = 400 -- the web game's event pity: a top hero within 400 summons
Config.EVENT_START = 100
-- the Web-Verse heroes are LIMITED; on their banner each rolls as this rarity
Config.EVENT_BASE = {
	punk_spinner = 2,
	ghost_weaver = 3,
	night_web = 3,
	ham_slinger = 3,
	web_walker = 4,
	midtown_shadow = 4,
	kiko_sp_4rk = 4,
	web_warrior_2099 = 5,
} :: { [string]: number }
Config.EVENT_WEIGHTS = { [2] = 57.8, [3] = 30, [4] = 12, [5] = 0.2 } :: { [number]: number }
Config.STARTERS = { "city_patrol", "sunspear_guard" }

-- rarities (index = web rarity + 1)
export type Rarity = { name: string, color: string, mult: number, weight: number }
Config.RAR = Rules.RAR :: { Rarity }
Config.CAP = Rules.CAP :: { number } -- how many copies of one hero a player can place
Config.ELS = Rules.ELS
Config.CLS = Rules.CLS
Config.ULTS = Rules.ULTS
Config.TWIST = Rules.TWIST
Config.PATH_NAMES = Rules.PATH_NAMES
Config.PATH_COST = Rules.PATH_COST
Config.PATH_DESC = Rules.PATH_DESC
Config.EVO_PERKS = Rules.EVO_PERKS
Config.EVO_T = Rules.EVO_T
Config.EVO_COST = Rules.EVO_COST
Config.DUST_GAIN = Rules.DUST_GAIN
Config.DUST_COST = Rules.DUST_COST
Config.ACHIEVEMENTS = Rules.ACHIEVEMENTS
Config.CLASS_ORDER = { "ranged", "sniper", "splash", "chain", "melee", "slow", "farm", "support" }
Config.FLYHIT = { ranged = true, sniper = true, chain = true } -- only these can hit flyers
Config.TARGET_MODES = { "First", "Last", "Strongest", "Closest" }

Config.Heroes = Heroes
Config.HeroById = {} :: { [string]: any }
for _, h in Heroes do
	Config.HeroById[h.id] = h
end
Config.Chapters = Chapters
Config.ChapterById = {} :: { [string]: any }
for i, c in Chapters do
	c.index = i
	Config.ChapterById[c.id] = c
end
Config.Enemies = Enemies

function Config.rarity(h: any): Rarity
	return Config.RAR[h.r + 1]
end

function Config.isEvent(h: any): boolean
	return Config.EVENT_BASE[h.id] ~= nil
end

function Config.inNormalPool(h: any): boolean
	return h.r <= 5 and not Config.isEvent(h)
end

function Config.craftCost(h: any): number
	return math.floor(Config.DUST_COST[h.r + 1] * 0.5)
end

function Config.evoCost(h: any): { sh: number, gems: number }
	return Config.EVO_COST[h.r + 1]
end

function Config.canEvolve(h: any): boolean
	return Config.evoCost(h).sh > 0 and h.evo ~= nil
end

-- the web game's tower and challenge modes become Endless and Nightmare here
function Config.questText(q: { k: string, n: string, v: number }): string
	if q.k == "cw" then
		return ("Win %d Nightmare battles with this hero on your team"):format(q.v)
	elseif q.k == "tf" then
		return ("Reach wave %d in Endless with this hero on your team"):format(q.v * 3)
	end
	return q.n
end

-- battle modes
Config.MODES = {
	story = { name = "Story", hp = 1, gems = 1, desc = "Beat every wave and the chapter boss." },
	nightmare = { name = "Nightmare", hp = 2.2, gems = 2.5, desc = "Much tougher enemies. Unlocks after beating the chapter." },
	endless = { name = "Endless", hp = 1, gems = 0.6, desc = "Waves never stop. A boss every 10 waves." },
} :: { [string]: { name: string, hp: number, gems: number, desc: string } }
Config.MODE_ORDER = { "story", "nightmare", "endless" }

-- rewards
function Config.winGems(ch: any, mode: string, first: boolean): number
	local base = 120 + ch.index * 40
	local g = base * Config.MODES[mode].gems
	if first then
		g += 300 + ch.index * 50
	end
	return math.floor(g)
end

-- daily login (7-day loop, from the web game)
Config.LOGIN = {
	{ gems = 200 },
	{ dust = 50 },
	{ gems = 400 },
	{ shards = 2 },
	{ gems = 600 },
	{ shards = 3, dust = 100 },
	{ gems = 500, tickets = 1 },
}

-- daily quests: three are picked each day
Config.QUESTS = {
	{ k = "kills", n = 150, text = "Defeat 150 enemies", r = { gems = 120 } },
	{ k = "kills", n = 400, text = "Defeat 400 enemies", r = { gems = 220 } },
	{ k = "waves", n = 15, text = "Survive 15 waves", r = { gems = 150 } },
	{ k = "wins", n = 1, text = "Win a battle", r = { gems = 150, dust = 20 } },
	{ k = "ults", n = 6, text = "Use 6 Ultimates", r = { gems = 150 } },
	{ k = "upgrades", n = 20, text = "Buy 20 upgrades", r = { gems = 120 } },
	{ k = "summons", n = 10, text = "Summon 10 heroes", r = { shards = 1 } },
	{ k = "bosses", n = 1, text = "Defeat a boss", r = { gems = 200 } },
	{ k = "party", n = 1, text = "Win a battle with a friend", r = { gems = 250 } },
}

-- codes typed in the Codes menu (a code works once per player)
Config.CODES = {
	BRICKHEROES = { gems = 1000, msg = "+1,000 gems. Welcome, Commander!" },
	GLOOMBUSTER = { dust = 150, shards = 2, msg = "+150 Hero Dust and 2 Evo Shards!" },
	RELEASE99 = { gems = 10000, tickets = 1, msg = "RELEASE99: +10,000 gems and 1 Mythic Ticket!" },
} :: { [string]: { [string]: any } }

-- formatting
function Config.fmt(n: number): string
	n = math.floor(n + 0.5)
	if n >= 1e6 then
		return ("%.1fM"):format(n / 1e6)
	elseif n >= 1e4 then
		return ("%.1fK"):format(n / 1e3)
	end
	local s = tostring(n)
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

return Config
