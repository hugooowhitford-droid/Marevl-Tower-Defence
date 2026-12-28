--!strict
-- How every hero looks in 3D. HeroBuilder turns these into models.
-- These are original designs that follow each hero's own colours, bio and powers from the web game.
--
-- body:    hero | bulky | lean | small | baby | robot | mech | creature
-- outfit:  suit | armor | tactical | jacket | robe | bare | labcoat | overalls | trench | hoodie
-- head:    face (default) | domino | hood | cowl | helmet | visor | goggles | crystal | bark | android | animal
-- hair:    {colour, style}: short | spiky | swept | long | ponytail | bun | mohawk | bald | curly | braid | flame | messy
-- weapon:  shield | towershield | crescentshield | hexshield | fists | gauntlet | rocketfist | hammer | bow | batons
--          | eyebeam | orb | claws | daggers | cards | grapple | spear | blaster | plasmarifle | bomb | rifle
--          | twinblasters | glaive | wrench | staff | kingstaff | guitar | swords | vine | slingshot | none
-- extra:   list of add-ons: cape | wings | mechwings | firewings | ears | tail | shades | headphones | cap | fedora
--          | policecap | badge | scarf | hood | quiver | bandolier | jetpack | backpack | flowers | moss | cracks
--          | crown | shardcrown | halo | runes | cyberarm | cybereye | horns | beard | goatee | stubble | glowlines
--          | coatTails | kneepads | pauldrons | collar | sash | earrings | antenna | visorband
-- emblem:  sun | bolt | flame | flake | leaf | moon | hex | chevron | star4 | eye | gear | wave | crest | none
-- c:       colours: skin shirt sleeve accent pants boot glove belt coat cape helm eye energy trim

export type Look = { [string]: any }

local L: { [string]: Look } = {}

local function faction(base: Look, add: Look?): Look
	local t: Look = {}
	for k, v in base do
		t[k] = v
	end
	if add then
		for k, v in add do
			t[k] = v
		end
	end
	return t
end

----------------------------------------------------------------------------------------------------
-- Freedom Squad and the first heroes
----------------------------------------------------------------------------------------------------
L.captain_freedom = {
	body = "hero", outfit = "armor", head = "helmet", hair = { "#3a2a1a", "short" }, weapon = "towershield", emblem = "chevron",
	extra = { "cape", "pauldrons", "collar", "stubble" },
	c = { skin = "#f1c9a5", shirt = "#1f3a7a", sleeve = "#24438a", accent = "#e9c46a", pants = "#16244a", boot = "#e9c46a",
		glove = "#16244a", belt = "#e9c46a", cape = "#e9c46a", helm = "#1f3a7a", eye = "#e0fbfc", trim = "#f4d98b" },
}
L.tyrant = {
	body = "bulky", scale = 1.35, outfit = "bare", head = "face", hair = { "#141018", "messy" }, weapon = "fists", emblem = "none",
	extra = { "pauldrons", "angry" },
	c = { skin = "#5f7a3a", shirt = "#2b2d42", accent = "#9d4edd", pants = "#1c1b2b", boot = "#2b2d42", glove = "#2b2d42",
		belt = "#9d4edd", eye = "#c8ff5a" },
}
L.thunder_lord = {
	body = "bulky", scale = 1.08, outfit = "armor", head = "face", hair = { "#f1f1f1", "long" }, weapon = "hammer", emblem = "bolt",
	extra = { "cape", "beard", "pauldrons", "runes" },
	c = { skin = "#f2c9a0", shirt = "#c9d0da", sleeve = "#eef1f6", accent = "#e9c46a", pants = "#d9dce3", boot = "#7a5c2e",
		glove = "#7a5c2e", belt = "#7a5c2e", cape = "#1d3557", eye = "#7fd1ff", energy = "#9fdcff" },
}
L.iron_guardian = {
	body = "bulky", scale = 1.08, outfit = "armor", head = "helmet", hair = { "#2b2d42", "short" }, weapon = "blaster", emblem = "hex",
	extra = { "mechwings", "pauldrons", "glowlines" },
	c = { skin = "#f1c9a5", shirt = "#4a4e69", sleeve = "#555a78", accent = "#2ec4b6", pants = "#3a3e55", boot = "#2b2d42",
		glove = "#3a3e55", belt = "#2b2d42", helm = "#4a4e69", eye = "#2ec4b6", energy = "#2ef2d0" },
}
L.night_snipe = {
	body = "lean", outfit = "tactical", head = "hood", hair = { "#141714", "short" }, weapon = "rifle", emblem = "none",
	extra = { "cape", "scarf", "kneepads" },
	c = { skin = "#e0ac69", shirt = "#1b1f1b", accent = "#2dc653", pants = "#141714", boot = "#0f120f", glove = "#141714",
		belt = "#2a2f2a", cape = "#2b1d3f", coat = "#2b1d3f", eye = "#b46cff" },
}
L.midnight_spy = {
	body = "lean", outfit = "suit", head = "cowl", hair = { "#0d0d12", "ponytail" }, weapon = "daggers", emblem = "moon",
	extra = { "glowlines" },
	c = { skin = "#f1c9a5", shirt = "#15151c", accent = "#5a5a7a", pants = "#15151c", boot = "#0d0d12", glove = "#0d0d12",
		belt = "#3a3a4a", helm = "#15151c", eye = "#9fa8ff" },
}
L.monstor = {
	body = "bulky", scale = 1.28, outfit = "labcoat", head = "face", hair = { "#2b2118", "messy" }, weapon = "fists", emblem = "none",
	extra = { "shades" },
	c = { skin = "#3b5ba5", shirt = "#eef1f6", coat = "#eef1f6", accent = "#9aa3b5", pants = "#3a3f4b", boot = "#2b2d42",
		glove = "#3b5ba5", belt = "#2b2d42", eye = "#ffe14d" },
}
L.red_eye = {
	body = "hero", outfit = "suit", head = "face", hair = { "#1b1b1b", "swept" }, weapon = "eyebeam", emblem = "eye",
	extra = { "cape", "cybereye", "collar" },
	c = { skin = "#f1c9a5", shirt = "#15151c", accent = "#c1121f", pants = "#15151c", boot = "#2b2d42", glove = "#2b2d42",
		belt = "#c1121f", cape = "#4a0d12", eye = "#ff3b3b", energy = "#ff3b3b" },
}
L.thunder_controller = {
	body = "lean", outfit = "suit", head = "face", hair = { "#e8e8f0", "long" }, weapon = "orb", emblem = "bolt",
	extra = { "cape", "earrings" },
	c = { skin = "#8d5524", shirt = "#4b5563", accent = "#ffd23f", pants = "#374151", boot = "#1f2937", glove = "#1f2937",
		belt = "#ffd23f", cape = "#1e293b", eye = "#ffffff", energy = "#ffe14d" },
}
L.slayer = {
	body = "lean", outfit = "suit", head = "helmet", hair = { "#141414", "short" }, weapon = "swords", emblem = "crest",
	extra = { "scarf", "glowlines" },
	c = { skin = "#f1c9a5", shirt = "#2b2d42", accent = "#c1121f", pants = "#1c1d2b", boot = "#c1121f", glove = "#1c1d2b",
		belt = "#c1121f", helm = "#2b2d42", eye = "#ff4d5e", energy = "#ff4d5e" },
}
L.phoenix_spirit = {
	body = "lean", outfit = "suit", head = "face", hair = { "#b5341d", "long" }, weapon = "spear", emblem = "flame",
	extra = { "firewings" },
	c = { skin = "#f6d1b0", shirt = "#f1f3f5", accent = "#c9a227", pants = "#e5e7eb", boot = "#c9a227", glove = "#c9a227",
		belt = "#c9a227", eye = "#ffb703", energy = "#ff8a1f" },
}
L.deck_of_cards = {
	body = "hero", outfit = "trench", head = "face", hair = { "#1b1b1b", "messy" }, weapon = "cards", emblem = "none",
	extra = { "coatTails", "stubble" },
	c = { skin = "#e0ac69", shirt = "#1e1b2e", accent = "#b16cff", pants = "#1a1726", boot = "#120f1c", glove = "#120f1c",
		belt = "#3a1f5c", coat = "#3a1f5c", eye = "#d7a6ff", energy = "#c77dff" },
}
L.sir_stretch = {
	body = "lean", scale = 1.05, outfit = "labcoat", head = "face", hair = { "#5a3a22", "swept" }, weapon = "fists", emblem = "gear",
	extra = { "goggles" },
	c = { skin = "#f1c9a5", shirt = "#1f6f50", coat = "#eef1f6", accent = "#c9d1dc", pants = "#2a3b33", boot = "#2b2d42",
		glove = "#1f6f50", belt = "#2b2d42", eye = "#6fb5ff" },
	stretch = true,
}
L.mrs_tide = {
	body = "lean", outfit = "suit", head = "face", hair = { "#7fd3ff", "long" }, weapon = "orb", emblem = "wave",
	extra = { "earrings" },
	c = { skin = "#f6d1b0", shirt = "#3aa7e0", accent = "#c9f2ff", pants = "#2f8fc9", boot = "#2f8fc9", glove = "#c9f2ff",
		belt = "#c9f2ff", eye = "#e0fbfc", energy = "#7fdcff" },
}
L.magma_man = {
	body = "hero", outfit = "bare", head = "face", hair = { "#ff8a1f", "flame" }, weapon = "orb", emblem = "none",
	extra = { "cracks", "glowlines" },
	c = { skin = "#3b1a10", shirt = "#4a1a0e", accent = "#ffb703", pants = "#3a1408", boot = "#2b0a00", glove = "#3b1a10",
		belt = "#ffb703", eye = "#ffd166", energy = "#ff7b00", trim = "#ff8a1f" },
}
L.stoneback = {
	body = "bulky", scale = 1.32, outfit = "bare", head = "face", hair = { "#7a3518", "bald" }, weapon = "fists", emblem = "none",
	extra = { "rocky" },
	c = { skin = "#a4532a", shirt = "#a4532a", accent = "#d9844a", pants = "#3d3428", boot = "#3d3428", glove = "#a4532a",
		belt = "#3d3428", eye = "#6fd8ff" },
}
L.r_o_b_i_n = {
	body = "robot", scale = 0.85, outfit = "armor", head = "android", weapon = "eyebeam", emblem = "gear",
	extra = { "antenna", "jetpack" },
	c = { skin = "#eef1f6", shirt = "#eef1f6", accent = "#4cc9f0", pants = "#dfe4ec", boot = "#adb5bd", glove = "#adb5bd",
		belt = "#4cc9f0", eye = "#4cc9f0", energy = "#4cc9f0" },
}
L.doctor_mystic = {
	body = "hero", outfit = "robe", head = "face", hair = { "#2b2118", "bald" }, weapon = "orb", emblem = "leaf",
	extra = { "cape", "collar", "runes", "goatee" },
	c = { skin = "#c68642", shirt = "#1e4d36", sleeve = "#1e4d36", accent = "#d4af37", pants = "#183c2b", boot = "#2b2118",
		glove = "#d4af37", belt = "#d4af37", cape = "#14402c", eye = "#9dffb0", energy = "#39ff8a" },
}
L.baby_boom = {
	body = "baby", outfit = "suit", head = "face", hair = { "#7a4a22", "curly" }, weapon = "fists", emblem = "star4",
	extra = { "cape" },
	c = { skin = "#f6d1b0", shirt = "#1f6f50", accent = "#c9d1dc", pants = "#1f6f50", boot = "#c9d1dc", glove = "#c9d1dc",
		belt = "#c9d1dc", cape = "#c9d1dc", eye = "#5a9bd4", energy = "#ffe066" },
}
L.eclipse = {
	body = "hero", outfit = "armor", head = "helmet", hair = { "#1a1a1a", "short" }, weapon = "crescentshield", emblem = "moon",
	extra = { "cape", "pauldrons" },
	c = { skin = "#d9a57a", shirt = "#1c1f2b", accent = "#c9d1dc", pants = "#14161f", boot = "#c9d1dc", glove = "#c9d1dc",
		belt = "#c9d1dc", cape = "#e9c46a", helm = "#e6e9ef", eye = "#ffe9a8", energy = "#fff3c4" },
}
L.black_fang = {
	body = "lean", outfit = "suit", head = "cowl", hair = { "#1b1d24", "short" }, weapon = "claws", emblem = "flake",
	extra = { "ears", "tail", "spots" },
	c = { skin = "#8d5524", shirt = "#e9edf2", accent = "#7fd1ff", pants = "#dfe5ec", boot = "#7fd1ff", glove = "#2a2d36",
		belt = "#7fd1ff", helm = "#e9edf2", eye = "#7fd1ff", energy = "#bfe9ff", trim = "#2a2d36" },
}
L.wraithwheel = {
	body = "hero", outfit = "jacket", head = "visor", hair = { "#1a1a1a", "short" }, weapon = "orb", emblem = "none",
	extra = { "collar", "glowlines", "kneepads" },
	c = { skin = "#e9e1c9", shirt = "#1b1b22", accent = "#2ef2d0", pants = "#1b1b22", boot = "#2b2d36", glove = "#1b1b22",
		belt = "#2b2d36", coat = "#14141a", helm = "#e8edf2", eye = "#2ef2d0", energy = "#5ff7e3" },
}
L.vinestrider = {
	body = "lean", outfit = "suit", head = "face", hair = { "#c47a2c", "messy" }, weapon = "vine", emblem = "leaf",
	extra = { "scarf", "kneepads" },
	c = { skin = "#d9a57a", shirt = "#2f6b2f", accent = "#8bd450", pants = "#5a3d22", boot = "#5a3d22", glove = "#3d2a17",
		belt = "#8bd450", coat = "#8bd450", eye = "#3b7a3b", energy = "#8bd450" },
}
L.supreme_wizard = {
	body = "hero", outfit = "robe", head = "face", hair = { "#3b2a1e", "swept" }, weapon = "staff", emblem = "sun",
	extra = { "collar", "runes", "beard", "sash" },
	c = { skin = "#e8b98f", shirt = "#1f5f6b", sleeve = "#1f5f6b", accent = "#ff9f1c", pants = "#16454e", boot = "#5a3d22",
		glove = "#5a3d22", belt = "#ff9f1c", cape = "#16454e", eye = "#ffbf5a", energy = "#ff9f1c" },
}

----------------------------------------------------------------------------------------------------
-- Faction troops (Common and Rare). Elite versions wear a cape.
----------------------------------------------------------------------------------------------------
local SUNSPEAR: Look = {
	body = "hero", scale = 0.92, outfit = "armor", head = "face", hair = { "#1a1a1a", "braid" }, emblem = "sun",
	extra = { "pauldrons", "sash" },
	c = { skin = "#8d5524", shirt = "#4b2a7a", accent = "#e9c46a", pants = "#2d1b4e", boot = "#e9c46a", glove = "#2d1b4e",
		belt = "#e9c46a", cape = "#e9c46a", eye = "#3a2a1a", energy = "#ffd166" },
}
local TALON: Look = {
	body = "hero", scale = 0.92, outfit = "tactical", head = "helmet", hair = { "#1a1a1a", "short" }, emblem = "crest",
	extra = { "kneepads", "visorband" },
	c = { skin = "#e0ac69", shirt = "#1e1416", accent = "#c1121f", pants = "#151012", boot = "#151012", glove = "#151012",
		belt = "#2b1a1d", cape = "#5a0d14", helm = "#241a1c", eye = "#ff4d5e", energy = "#ff4d5e" },
}
local BUREAU: Look = {
	body = "hero", scale = 0.92, outfit = "jacket", head = "face", hair = { "#3b2a1e", "swept" }, emblem = "none",
	extra = { "shades", "tie" },
	c = { skin = "#f1c9a5", shirt = "#f1f1f1", accent = "#1b1b22", pants = "#1b1b22", boot = "#111111", glove = "#111111",
		belt = "#111111", coat = "#1b1b22", cape = "#1b1b22", eye = "#3a2a1a", energy = "#4cc9f0" },
}
local VOID: Look = {
	body = "hero", scale = 0.92, outfit = "armor", head = "alien", emblem = "hex",
	extra = { "glowlines", "pauldrons" },
	c = { skin = "#6f7d8c", shirt = "#5c6370", accent = "#b16cff", pants = "#3a3f4b", boot = "#2b2f38", glove = "#2b2f38",
		belt = "#2b2f38", cape = "#3c1a5c", helm = "#5c6370", eye = "#d9a6ff", energy = "#b16cff" },
}
local PATROL: Look = {
	body = "hero", scale = 0.92, outfit = "suit", head = "face", hair = { "#5a3d22", "short" }, emblem = "star4",
	extra = { "policecap", "badge" },
	c = { skin = "#c68642", shirt = "#1d3557", accent = "#e9c46a", pants = "#14243d", boot = "#111111", glove = "#111111",
		belt = "#111111", cape = "#1d3557", eye = "#3a2a1a", energy = "#9fdcff" },
}
local troops: { [string]: { Look | string } } = {
	sunspear_guard = { SUNSPEAR, "spear" }, sunspear_archer = { SUNSPEAR, "bow" }, sunspear_slinger = { SUNSPEAR, "spear" },
	sunspear_warden = { SUNSPEAR, "hammer" },
	black_talon_agent = { TALON, "blaster" }, talon_grenadier = { TALON, "bomb" }, talon_gunner = { TALON, "rifle" },
	talon_enforcer = { TALON, "gauntlet" },
	bureau_agent = { BUREAU, "blaster" }, bureau_demolitions = { BUREAU, "bomb" }, bureau_field_agent = { BUREAU, "blaster" },
	bureau_bruiser = { BUREAU, "batons" },
	void_trooper = { VOID, "orb" }, void_binder = { VOID, "orb" }, void_scout = { VOID, "plasmarifle" }, void_brute = { VOID, "gauntlet" },
	city_patrol = { PATROL, "shield" }, patrol_breacher = { PATROL, "bomb" }, patrol_deputy = { PATROL, "blaster" },
	patrol_heavy = { PATROL, "batons" },
}
for id, v in troops do
	local base = v[1] :: Look
	local w = v[2] :: string
	local extra = table.clone(base.extra)
	if w == "bow" then
		table.insert(extra, "quiver")
	elseif w == "bomb" then
		table.insert(extra, "bandolier")
	end
	if id == "bureau_field_agent" then
		table.insert(extra, "headphones")
	end
	L[id] = faction(base, { weapon = w, extra = extra })
	local elite = table.clone(extra)
	table.insert(elite, "cape")
	table.insert(elite, "collar")
	L["elite_" .. id] = faction(base, { weapon = w, extra = elite, scale = (base.scale or 1) + 0.04, elite = true })
end

----------------------------------------------------------------------------------------------------
-- Farms are buildings, not people
----------------------------------------------------------------------------------------------------
L.daily_trumpet = { body = "building", building = "newsstand", c = { shirt = "#e63946", accent = "#f1faee", trim = "#1d3557" } }
L.bureau_outpost = { body = "building", building = "outpost", c = { shirt = "#2b2d42", accent = "#4cc9f0", trim = "#8d99ae" } }
L.mystic_sanctum = { body = "building", building = "shrine", c = { shirt = "#1e4d36", accent = "#39ff8a", trim = "#d4af37" } }
L.quantum_tower = { body = "building", building = "tower", c = { shirt = "#3a3f58", accent = "#ffe14d", trim = "#4cc9f0" } }
L.iron_industries = { body = "building", building = "factory", c = { shirt = "#6b2d2d", accent = "#ff9f1c", trim = "#adb5bd" } }

----------------------------------------------------------------------------------------------------
-- The Cosmic Crew
----------------------------------------------------------------------------------------------------
L.star_protector = {
	body = "hero", outfit = "jacket", head = "face", hair = { "#d9a441", "swept" }, weapon = "twinblasters", emblem = "star4",
	extra = { "collar", "coatTails", "jetboots" },
	c = { skin = "#f1c9a5", shirt = "#1b4965", coat = "#e8eef2", accent = "#f2b134", pants = "#1b2f45", boot = "#e8eef2",
		glove = "#1b2f45", belt = "#f2b134", eye = "#2a6fdb", energy = "#ffd166" },
}
L.shardrock = {
	body = "bulky", scale = 1.28, outfit = "bare", head = "crystal", hair = { "#bde0fe", "bald" }, weapon = "fists", emblem = "none",
	extra = { "shards" },
	c = { skin = "#9fd3f5", shirt = "#9fd3f5", accent = "#e0f4ff", pants = "#3e5c76", boot = "#3e5c76", glove = "#9fd3f5",
		belt = "#e0f4ff", eye = "#ffffff", energy = "#bde0fe" },
}
L.bloomroot = {
	body = "lean", scale = 1.35, outfit = "bare", head = "bark", hair = { "#4f7a2c", "bald" }, weapon = "none", emblem = "none",
	extra = { "flowers", "moss", "leafcrown", "mushrooms" },
	c = { skin = "#6e5236", shirt = "#6e5236", accent = "#ff8fab", pants = "#5a4129", boot = "#4f3822", glove = "#6e5236",
		belt = "#4f7a2c", eye = "#c8ff8a", energy = "#7dff8a" },
}
L.vexa = {
	body = "lean", outfit = "armor", head = "face", hair = { "#e9e2f5", "braid" }, weapon = "glaive", emblem = "moon",
	extra = { "pauldrons", "glowlines", "earrings" },
	c = { skin = "#d9c2e6", shirt = "#2a1b3d", accent = "#c77dff", pants = "#1c1229", boot = "#2a1b3d", glove = "#2a1b3d",
		belt = "#c77dff", eye = "#c77dff", energy = "#c77dff" },
}
L.bolt_whiskers = {
	body = "creature", scale = 0.72, outfit = "overalls", head = "animal", hair = { "#8a5a3c", "bald" }, weapon = "wrench", emblem = "gear",
	extra = { "ears", "tail", "goggles", "backpack" },
	c = { skin = "#8a5a3c", shirt = "#f1e3c8", accent = "#ffd166", pants = "#2a9d8f", boot = "#3d2a17", glove = "#3d2a17",
		belt = "#ffd166", eye = "#1b1b22", energy = "#ffd166" },
}
L.nebulos = {
	body = "bulky", scale = 1.32, outfit = "armor", head = "face", hair = { "#1b1b22", "bald" }, weapon = "gauntlet", emblem = "star4",
	extra = { "shardcrown", "glowlines", "pauldrons", "angry" },
	c = { skin = "#4a5068", shirt = "#1b1d3a", sleeve = "#24275a", accent = "#9d7bff", pants = "#15162e", boot = "#24275a",
		glove = "#0d0e1c", belt = "#9d7bff", eye = "#c9b6ff", energy = "#9d7bff" },
}

----------------------------------------------------------------------------------------------------
-- The Exclusive and the Mythic newcomers
----------------------------------------------------------------------------------------------------
L.mirage_king = {
	body = "hero", outfit = "robe", head = "face", hair = { "#141018", "long" }, weapon = "kingstaff", emblem = "eye",
	extra = { "cape", "crown", "collar", "goatee", "mirrors" },
	c = { skin = "#e2b48c", shirt = "#1c2a4a", sleeve = "#1c2a4a", accent = "#cfd8e6", pants = "#141e36", boot = "#cfd8e6",
		glove = "#cfd8e6", belt = "#cfd8e6", cape = "#0f1830", eye = "#7fd8ff", energy = "#9fe8ff", trim = "#9fe8ff" },
}
L.red_warden = {
	body = "bulky", scale = 1.18, outfit = "armor", head = "visor", hair = { "#3a2a1a", "short" }, weapon = "gauntlet", emblem = "flame",
	extra = { "pauldrons", "collar" },
	c = { skin = "#e8b98f", shirt = "#9b2226", accent = "#d4a373", pants = "#5a1414", boot = "#3d2b1f", glove = "#d4a373",
		belt = "#d4a373", helm = "#9b2226", eye = "#ffb703", energy = "#ff7b00" },
}
L.iron_arm = {
	body = "lean", outfit = "tactical", head = "face", hair = { "#2b2118", "messy" }, weapon = "blaster", emblem = "none",
	extra = { "cyberarm", "scarf", "stubble" },
	c = { skin = "#f1c9a5", shirt = "#2b3442", accent = "#9fdcff", pants = "#1f2630", boot = "#141a22", glove = "#141a22",
		belt = "#3d4a5c", coat = "#3d4a5c", eye = "#5a7a9a", energy = "#9fdcff" },
}
L.widow_blade = {
	body = "lean", outfit = "tactical", head = "face", hair = { "#e8e4ee", "bun" }, weapon = "rifle", emblem = "none",
	extra = { "goggles", "kneepads" },
	c = { skin = "#f6d1b0", shirt = "#3a1f3d", accent = "#e0b0ff", pants = "#24142a", boot = "#1a0f1f", glove = "#1a0f1f",
		belt = "#5c2f63", eye = "#7a5a9a", energy = "#e0b0ff" },
}
L.patriot_agent = {
	body = "hero", outfit = "armor", head = "visor", hair = { "#3a2a1a", "short" }, weapon = "hexshield", emblem = "chevron",
	extra = { "pauldrons", "kneepads" },
	c = { skin = "#c68642", shirt = "#1d4f4a", accent = "#d4a373", pants = "#14302d", boot = "#3d2b1f", glove = "#3d2b1f",
		belt = "#d4a373", helm = "#1d4f4a", eye = "#7dffea", energy = "#7dffea" },
}
L.phase_ghost = {
	body = "lean", outfit = "hoodie", head = "hood", hair = { "#cfd6de", "short" }, weapon = "claws", emblem = "none",
	extra = { "glowlines", "phasing" },
	c = { skin = "#cfd6de", shirt = "#e6ebf0", coat = "#e6ebf0", accent = "#5ff7e3", pants = "#9aa6b2", boot = "#6b7785", glove = "#6b7785",
		belt = "#6b7785", eye = "#5ff7e3", energy = "#5ff7e3" },
}
L.sentinel = {
	body = "hero", outfit = "suit", head = "face", hair = { "#f2d16b", "swept" }, weapon = "orb", emblem = "sun",
	extra = { "cape", "halo", "collar" },
	c = { skin = "#f6d1b0", shirt = "#f4f1ea", accent = "#f2b134", pants = "#e9e3d5", boot = "#f2b134", glove = "#f2b134",
		belt = "#f2b134", cape = "#f2b134", eye = "#ffe9a8", energy = "#ffe066" },
}
L.scarlet_hex = {
	body = "lean", outfit = "trench", head = "face", hair = { "#2b1b1b", "swept" }, weapon = "orb", emblem = "hex",
	extra = { "runes", "coatTails", "earrings" },
	c = { skin = "#f1c9a5", shirt = "#2a1a1f", coat = "#e2583e", accent = "#ffc857", pants = "#1f1418", boot = "#1f1418",
		glove = "#2a1a1f", belt = "#ffc857", eye = "#ff9e7a", energy = "#ff6b4a" },
}
L.synthon = {
	body = "hero", outfit = "suit", head = "android", hair = { "#dfe7ef", "bald" }, weapon = "eyebeam", emblem = "hex",
	extra = { "glowlines", "collar", "seams" },
	c = { skin = "#e3e9f0", shirt = "#e3e9f0", accent = "#2ec4b6", pants = "#c9d3dd", boot = "#9aa7b4", glove = "#c9d3dd",
		belt = "#2ec4b6", eye = "#2ef2d0", energy = "#2ef2d0" },
}

----------------------------------------------------------------------------------------------------
-- The Web-Verse event crew (LIMITED)
----------------------------------------------------------------------------------------------------
L.punk_spinner = {
	body = "lean", outfit = "jacket", head = "face", hair = { "#ff4d9d", "mohawk" }, weapon = "guitar", emblem = "bolt",
	extra = { "studs", "earrings" },
	c = { skin = "#e0ac69", shirt = "#1b1b22", coat = "#2b2b33", accent = "#ff4d9d", pants = "#2a3d7a", boot = "#111111",
		glove = "#111111", belt = "#c0c4cc", eye = "#4a2a1a", energy = "#ffe14d" },
}
L.ghost_weaver = {
	body = "lean", outfit = "hoodie", head = "hood", hair = { "#f2e9ff", "long" }, weapon = "none", emblem = "none",
	extra = { "ribbons", "glowlines" },
	c = { skin = "#f6d1b0", shirt = "#f4f1fb", coat = "#f4f1fb", accent = "#b9a2ff", pants = "#e3dcf5", boot = "#b9a2ff",
		glove = "#b9a2ff", belt = "#b9a2ff", eye = "#b9a2ff", energy = "#d8c9ff" },
}
L.night_web = {
	body = "hero", outfit = "trench", head = "goggles", hair = { "#141414", "short" }, weapon = "blaster", emblem = "none",
	extra = { "fedora", "coatTails", "scarf" },
	c = { skin = "#d9c9b6", shirt = "#2b2b2b", coat = "#3a3a3a", accent = "#bfbfbf", pants = "#202020", boot = "#141414",
		glove = "#141414", belt = "#5a5a5a", eye = "#e6e6e6", energy = "#f2f2f2" },
}
L.web_walker = {
	body = "lean", outfit = "suit", head = "visor", hair = { "#1b1b22", "short" }, weapon = "grapple", emblem = "hex",
	extra = { "glowlines", "kneepads" },
	c = { skin = "#c68642", shirt = "#1f6f78", accent = "#c0f0f5", pants = "#174f56", boot = "#c0f0f5", glove = "#c0f0f5",
		belt = "#c0f0f5", helm = "#1f6f78", eye = "#7dffea", energy = "#7dffea" },
}
L.midtown_shadow = {
	body = "lean", outfit = "hoodie", head = "face", hair = { "#141414", "short" }, weapon = "fists", emblem = "bolt",
	extra = { "glowlines", "sneakers" },
	c = { skin = "#8d5524", shirt = "#141414", coat = "#141414", accent = "#ffe14d", pants = "#1f1f1f", boot = "#ffe14d",
		glove = "#141414", belt = "#ffe14d", eye = "#3a2a1a", energy = "#ffe14d" },
}
L.ham_slinger = {
	body = "creature", scale = 0.74, outfit = "overalls", head = "animal", hair = { "#f4a6b8", "bald" }, weapon = "slingshot", emblem = "leaf",
	extra = { "ears", "snout", "bandana", "tail" },
	c = { skin = "#f4a6b8", shirt = "#fff3e0", accent = "#e63946", pants = "#3a7d44", boot = "#5a3d22", glove = "#f4a6b8",
		belt = "#ffd166", eye = "#1b1b22", energy = "#8bd450" },
}
L.kiko_sp_4rk = {
	body = "mech", scale = 1.12, outfit = "armor", head = "face", hair = { "#2b1b1b", "bun" }, weapon = "none", emblem = "gear",
	extra = { "pilot" },
	c = { skin = "#f1c9a5", shirt = "#ffd166", accent = "#2ec4b6", pants = "#e0a91c", boot = "#3a3f58", glove = "#3a3f58",
		belt = "#3a3f58", helm = "#ffd166", eye = "#2ef2d0", energy = "#2ef2d0" },
}
L.web_warrior_2099 = {
	body = "hero", outfit = "suit", head = "visor", hair = { "#1b1b22", "short" }, weapon = "claws", emblem = "hex",
	extra = { "glowlines", "cape", "pauldrons" },
	c = { skin = "#c68642", shirt = "#141a3a", accent = "#2ef2ff", pants = "#0f1430", boot = "#2ef2ff", glove = "#0f1430",
		belt = "#2ef2ff", cape = "#7a1f3d", helm = "#141a3a", eye = "#2ef2ff", energy = "#2ef2ff" },
}

return L
