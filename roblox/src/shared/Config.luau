--!strict
-- Brick Heroes TD: all game data (heroes, rarities, enemies, waves, prices)
local Config = {}

Config.SUMMON_COST = 50
Config.START_GEMS = 500
Config.TEAM_SIZE = 5
Config.MAX_PLACED = 12
Config.START_CASH = 600
Config.BASE_HP = 100
Config.WAVES = 20
Config.MAX_LEVEL = 4
Config.PITY = 60 -- guaranteed Mythic or better within this many summons

Config.Rarities = {
	{ name = "Common", color = Color3.fromRGB(183, 192, 208), weight = 49.8, cost = 200 },
	{ name = "Rare", color = Color3.fromRGB(63, 169, 255), weight = 30, cost = 300 },
	{ name = "Epic", color = Color3.fromRGB(182, 92, 255), weight = 14, cost = 450 },
	{ name = "Legendary", color = Color3.fromRGB(255, 176, 32), weight = 5, cost = 650 },
	{ name = "Mythic", color = Color3.fromRGB(255, 59, 107), weight = 1, cost = 900 },
	{ name = "ULTRA", color = Color3.fromRGB(46, 242, 208), weight = 0.2, cost = 1300 },
}

-- Classes: how a hero attacks
--  ranged: single target   sniper: long range, slow, big hit
--  splash: area damage      melee: hits everything close by
--  chain: jumps to extra enemies   caster: area damage + slow
Config.Classes = {
	ranged = { icon = "🔫", label = "Shooter" },
	sniper = { icon = "🎯", label = "Sniper" },
	splash = { icon = "💥", label = "Blaster" },
	melee = { icon = "👊", label = "Brawler" },
	chain = { icon = "⚡", label = "Chain" },
	caster = { icon = "🔮", label = "Caster" },
}

export type Look = {
	skin: Color3,
	torso: Color3,
	arms: Color3,
	legs: Color3,
	hands: Color3?,
	feet: Color3?,
	scale: number?,
	parts: { string },
	accent: Color3?,
	accent2: Color3?,
	glow: Color3?,
}

export type Hero = {
	id: string,
	name: string,
	title: string,
	rarity: number,
	class: string,
	dmg: number,
	range: number,
	rate: number,
	splash: number?,
	chain: number?,
	slow: number?,
	look: Look,
}

local C = Color3.fromRGB

-- look.parts are the extra pieces built onto the Roblox body (see Rig.luau)
Config.Heroes = {
	{
		id = "patrol", name = "City Patrol", title = "the Street Cop", rarity = 1, class = "ranged",
		dmg = 6, range = 22, rate = 0.8,
		look = { skin = C(234, 184, 146), torso = C(33, 64, 140), arms = C(33, 64, 140), legs = C(28, 32, 52),
			hands = C(28, 28, 32), feet = C(20, 20, 24), accent = C(255, 210, 60),
			parts = { "cap", "badge", "belt", "pistol" } },
	},
	{
		id = "sunspear", name = "Sunspear Guard", title = "the Desert Sentry", rarity = 1, class = "melee",
		dmg = 9, range = 11, rate = 1.1,
		look = { skin = C(198, 134, 66), torso = C(230, 190, 90), arms = C(198, 134, 66), legs = C(120, 60, 30),
			feet = C(90, 50, 25), accent = C(255, 215, 0), accent2 = C(190, 40, 40),
			parts = { "helmetCrest", "shoulders", "belt", "spear" } },
	},
	{
		id = "punk", name = "Punk Spinner", title = "the Riff Rebel", rarity = 2, class = "splash",
		dmg = 8, range = 18, rate = 1.3, splash = 7,
		look = { skin = C(241, 194, 125), torso = C(25, 25, 30), arms = C(200, 30, 60), legs = C(40, 50, 90),
			feet = C(20, 20, 20), accent = C(255, 60, 120), accent2 = C(240, 240, 240),
			parts = { "mohawk", "jacket", "guitar" } },
	},
	{
		id = "nightsnipe", name = "Night Snipe", title = "the Rooftop Eye", rarity = 2, class = "sniper",
		dmg = 30, range = 48, rate = 2.6,
		look = { skin = C(141, 85, 36), torso = C(30, 34, 44), arms = C(30, 34, 44), legs = C(24, 26, 34),
			hands = C(15, 15, 18), feet = C(15, 15, 18), accent = C(70, 255, 120), glow = C(70, 255, 120),
			parts = { "hood", "goggles", "rifle" } },
	},
	{
		id = "phoenix", name = "Phoenix Spirit", title = "the Living Flame", rarity = 3, class = "splash",
		dmg = 14, range = 20, rate = 1.2, splash = 9,
		look = { skin = C(255, 205, 160), torso = C(220, 60, 20), arms = C(255, 140, 20), legs = C(160, 30, 15),
			feet = C(255, 200, 50), accent = C(255, 200, 50), glow = C(255, 120, 20),
			parts = { "flameHair", "wings", "fireOrb" } },
	},
	{
		id = "widow", name = "Widow Blade", title = "the Silent Striker", rarity = 3, class = "melee",
		dmg = 16, range = 12, rate = 0.7,
		look = { skin = C(245, 205, 170), torso = C(20, 20, 24), arms = C(20, 20, 24), legs = C(20, 20, 24),
			feet = C(15, 15, 15), accent = C(200, 20, 30),
			parts = { "longHair", "belt", "batons" } },
	},
	{
		id = "thunder", name = "Thunder Lord", title = "Storm of the Sky Realm", rarity = 4, class = "chain",
		dmg = 22, range = 22, rate = 1.1, chain = 3,
		look = { skin = C(240, 200, 160), torso = C(70, 80, 96), arms = C(240, 200, 160), legs = C(30, 30, 40),
			feet = C(60, 45, 35), accent = C(200, 30, 40), accent2 = C(190, 195, 205), glow = C(120, 200, 255),
			parts = { "blondeHair", "cape", "chestPlate", "hammer" } },
	},
	{
		id = "ironarm", name = "Iron Arm", title = "the Metal Soldier", rarity = 4, class = "ranged",
		dmg = 13, range = 26, rate = 0.35,
		look = { skin = C(220, 180, 140), torso = C(40, 40, 46), arms = C(40, 40, 46), legs = C(30, 30, 36),
			hands = C(40, 40, 46), feet = C(20, 20, 20), accent = C(200, 205, 215), accent2 = C(200, 30, 40),
			parts = { "darkHair", "metalArm", "rifle" } },
	},
	{
		id = "hex", name = "Scarlet Hex", title = "the Chaos Witch", rarity = 5, class = "caster",
		dmg = 28, range = 24, rate = 1.2, splash = 10, slow = 0.5,
		look = { skin = C(245, 210, 180), torso = C(150, 10, 40), arms = C(150, 10, 40), legs = C(110, 8, 30),
			feet = C(80, 5, 20), accent = C(255, 40, 80), glow = C(255, 40, 80),
			parts = { "redHair", "tiara", "cape", "hexHands" } },
	},
	{
		id = "nebulos", name = "Nebulos", title = "the Star Eater", rarity = 6, class = "splash",
		dmg = 70, range = 28, rate = 1.6, splash = 12,
		look = { skin = C(130, 80, 170), torso = C(40, 50, 110), arms = C(40, 50, 110), legs = C(40, 50, 110),
			feet = C(230, 180, 40), accent = C(230, 180, 40), glow = C(200, 120, 255), scale = 1.35,
			parts = { "chinRidges", "goldArmor", "gauntlet" } },
	},
} :: { Hero }

Config.HeroById = {} :: { [string]: Hero }
for _, h in Config.Heroes do
	Config.HeroById[h.id] = h
end

Config.STARTERS = { "patrol", "sunspear" }

-- Enemies (hp is multiplied by the wave scaling)
Config.Enemies = {
	grunt = { hp = 22, speed = 7, reward = 12, size = 1, color = C(120, 120, 130), eye = C(255, 60, 60) },
	runner = { hp = 14, speed = 13, reward = 10, size = 0.8, color = C(90, 200, 90), eye = C(255, 255, 80) },
	tank = { hp = 90, speed = 4.5, reward = 30, size = 1.4, color = C(80, 70, 60), eye = C(255, 120, 0), armor = 3 },
	boss = { hp = 900, speed = 3.5, reward = 300, size = 2.4, color = C(70, 20, 90), eye = C(255, 0, 200), armor = 5 },
}

function Config.waveHpScale(wave: number): number
	return 1.17 ^ (wave - 1)
end

-- what spawns in each wave: list of {kind, count}
function Config.waveList(wave: number): { { string } }
	local list = {}
	local function add(kind: string, n: number)
		for _ = 1, n do
			table.insert(list, { kind })
		end
	end
	add("grunt", 4 + wave)
	if wave >= 3 then add("runner", math.floor(wave * 0.8)) end
	if wave >= 5 then add("tank", math.floor((wave - 3) / 2)) end
	if wave % 10 == 0 then add("boss", wave // 10) end
	return list
end

function Config.upgradeCost(hero: Hero, level: number): number
	return math.floor(Config.Rarities[hero.rarity].cost * 0.65 * (level + 1))
end

function Config.statsAt(hero: Hero, level: number)
	return {
		dmg = hero.dmg * (1.45 ^ level),
		range = hero.range * (1 + 0.08 * level),
		rate = hero.rate * (0.92 ^ level),
		splash = hero.splash,
		chain = hero.chain and (hero.chain + (level >= 3 and 1 or 0)) or nil,
		slow = hero.slow,
	}
end

return Config
