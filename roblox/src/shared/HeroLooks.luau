--!strict
-- What every hero (and enemy) wears, using real items from the Roblox catalog.
--
-- Each slot can be:
--   a catalog ID number            shirt = 607785314
--   a list of IDs                  hat = { 123456, 7891011 }
--   search words (text)            hat = "spider mask"
--     -> the game searches the Roblox catalog for those words and uses the top result,
--        and prints what it found in the Output window so you can lock it in as an ID.
-- Every item below was picked by hand from the catalog and is written as its ID.
-- Accessories can go in any accessory slot; the slot only decides the order they load in.
--
-- Every hero is a Marvel character with a Brickvale name, for example Magma Man is the Human Torch,
-- Mrs. Tide is the Invisible Woman, Shardrock is Drax and Ham Slinger is Spider-Ham.
-- Props the catalog does not have (flames, the Infinity Gauntlet, Thor's hammer...) are built
-- from parts in shared/Props.luau.
--
-- To use an item you like: open it on roblox.com, copy the number from the web address
-- (roblox.com/catalog/<THIS NUMBER>/item-name) and put it in the slot.
--
-- Slots:
--   body      body bundle (shape of the body, e.g. a robot or a muscly body)
--   head      head or dynamic head          face   face decal
--   shirt     classic shirt                 pants  classic pants        tshirt  t-shirt
--   hair  hat  mask (face accessory)  neck  shoulder  front  back  waist
--   idle      animation bundle (how the hero stands and moves), e.g. ANIM.ninja
--   colors    body colours: { head = "#ffdbac", torso = "#..", arms = "#..", legs = "#.." }
export type Slot = number | string | { number | string }
export type Look = { [string]: any }

local L: { [string]: Look } = {}

local ANIM = { superhero = 81, ninja = 75, levitation = 79, stylish = 83, robot = 82, zombie = 80, knight = 68, cartoony = 56, toy = 43, elder = 48, mage = 63, werewolf = 32 }

-- squads that share one outfit (the Elite versions add a royal cape and gold shoulder armour)
local SUNSPEAR = {
	shirt = 13938215631, -- Violet Guard Top
	pants = 96959637039378, -- Thor (Asgardian)
	hat = { 14751927221 }, -- Asgardian Norse Helmet
	back = { 6259648598 }, -- Sky Spear
	idle = ANIM.knight,
}
local TALON = {
	shirt = 1158397891, -- Hydra Armor [S]
	pants = 8427186422, -- Captain Hydra Pants [Marvelous Playground]
	mask = { 13582668018 }, -- gas mask
	idle = ANIM.zombie,
}
local BUREAU = {
	shirt = 104269151949175, -- Shirt | Shield Agent
	pants = 6193777059, -- Black Suit Pants
	mask = { 92236179085687 }, -- Sunglasses
	idle = ANIM.stylish,
}
local VOID = {
	hat = { 140417995429426 }, -- Alien Guard Mask
	idle = ANIM.robot,
}
local PATROL = {
	shirt = 2089817367, -- Police Uniform
	pants = 18407374462, -- police -
	hat = { 15752686682 }, -- Police Hat
	back = { 81092562922337 }, -- SWAT Riot Shield
	idle = ANIM.toy,
}
local ELITE = {
	shoulder = { 18658411258 }, -- Left Gold Shoulder Bracelet
	back = { 7609895265 }, -- Elite Royal Cape
}
local MUSCLE = 149139946992979 -- muscly body bundle for the big guys
local function family(base: Look, extra: Look?): Look
	local t = table.clone(base)
	for k, v in extra or {} do t[k] = v end
	return t
end
local function elite(base: Look): Look
	return family(base, { back = ELITE.back, shoulder = ELITE.shoulder })
end

L.captain_freedom = {
	shirt = 4933066254, -- Captain America
	pants = 116818697302712, -- Captain America
	hat = { 130254013660224 }, -- Captain America
	back = { 137656339925785 }, -- Captain America shield
	idle = ANIM.superhero,
}
L.tyrant = {
	body = 109050419938471, -- Hulk
	idle = ANIM.superhero,
}
L.thunder_lord = {
	shirt = 6241053650, -- Thor (Shirt)
	pants = 9163894509, -- Thor (Love and Thunder)(-)
	hat = { 138837958291972 }, -- Long Layered Bangs (Blonde)
	back = { 4820288389 }, -- Red Cape
	idle = ANIM.superhero,
}
L.iron_guardian = {
	shirt = 114359206452143, -- Iron Man
	pants = 75907709538854, -- Iron Man (-)
	hat = { 129559643792707 }, -- Iron Man MK42 Helmet
	idle = ANIM.robot,
}
L.night_snipe = {
	shirt = 3535624585, -- Hawkeye (Avengers 2012)(+)
	pants = 3535628684, -- Hawkeye (Avengers 2012)(-)
	mask = { 14763640712 }, -- Short Messy Blonde Hair
	back = { 70773998434292 }, -- Black Archer Quiver
	idle = ANIM.ninja,
}
L.midnight_spy = {
	shirt = 6851795465, -- Black Widow II The Avengers [+]
	pants = 115766429231012, -- Black Widow
	mask = { 15279540651 }, -- Red Hair
	idle = ANIM.stylish,
}
L.monstor = {
	body = 223216648264193, -- Ultra Chad Muscle 10 Pack Body
	shirt = 135878481919373, -- Beast X-Men (Comic Realistic)
	pants = 13320492247, -- Torn Pants
	hat = { 74806720044480 }, -- Blue Digi Fur
	idle = ANIM.superhero,
}
L.red_eye = {
	shirt = 124465544286744, -- Cyclops (Doomsday)
	pants = 136464446881392, -- Cyclops (Doomsday)
	mask = { 131084572003849 }, -- Cyclops 97 Ruby Quartz Visor (2/2)
	idle = ANIM.superhero,
}
L.thunder_controller = {
	shirt = 98730133413368, -- [+] Storm (X-Men 97) Marvel - 2024 - Ororo Monroe
	pants = 98806773156041, -- [-] Storm (X-Men 97) Marvel - 2024 - Ororo Monroe
	back = { 129261109820873, 112451141353072 }, -- Black Cape + White Long Fluffy Vampire Hair Extension/ Addon
	idle = ANIM.levitation,
}
L.slayer = {
	shirt = 15292000763, -- Wolverine | +
	pants = 15292006497, -- Wolverine | -
	hat = { 18658670108 }, -- 💛 Wolverine
	idle = ANIM.superhero,
}
L.phoenix_spirit = {
	shirt = 11698365248, -- 🔥 [MARVEL] Jean Dark Phoenix Form Suit
	pants = 11585015215, -- 🔥 [MARVEL] Jean Dark Phoenix Form Suit
	mask = { 81229449730165 }, -- long moe bangs with hair vents in red
	back = { 124226986948796 }, -- Phoenix Wings
	idle = ANIM.levitation,
}
L.deck_of_cards = {
	shirt = 17052597758, -- Gambit {X-Men} [+]
	pants = 17052909102, -- Gambit {X-Men} [-]
	hat = { 17867937431 }, -- Brown Long Hair Tuft Bangs
	idle = ANIM.stylish,
}
L.sir_stretch = {
	shirt = 110295659078400, -- Fantastic Four
	pants = 14337667055, -- Fantastic Four
	mask = { 15477920750 }, -- Messy Fluffy Soft (Short) Brown Cheap Hair
	idle = ANIM.elder,
}
L.mrs_tide = { -- Invisible Woman (Sue Storm)
	shirt = 108256185241753, -- Invisible Woman The Fantastic Four: The First Steps
	pants = 113325667803014, -- Mr. Fantastic The Fantastic Four (same suit)
	hair = { 7456574981 }, -- Curly Bangs in Blonde
	idle = ANIM.stylish,
	colors = { head = "#f1c9a5", torso = "#eef1f6", arms = "#eef1f6", legs = "#2f6fd1" },
}
L.magma_man = { -- Human Torch (Johnny Storm), flamed on
	shirt = 131139295414137, -- human torch fire
	pants = 18915251194, -- The Human Torch (-)
	hat = { 128216364440597 }, -- [Emissive] Flames Overhead
	back = { 131873641508713 }, -- [GLOWING] Fire Aura
	idle = ANIM.levitation,
	colors = { head = "#ff8c1a", torso = "#ff6a00", arms = "#ff6a00", legs = "#d9480f" },
}
L.stoneback = { -- The Thing (Ben Grimm)
	body = 5541248502213, -- The Thing (rocky body bundle)
	idle = ANIM.superhero,
	colors = { head = "#c8743a", torso = "#c8743a", arms = "#c8743a", legs = "#c8743a" },
}
L.r_o_b_i_n = {
	body = 216701205029895, -- Robot
	idle = ANIM.robot,
}
L.doctor_mystic = {
	shirt = 103318846333666, -- Doctor Doom
	pants = 85969158681252, -- Doctor Doom
	hat = { 110331205579209 }, -- Doctor Doom Green Hood Mask Avengers Doomsday
	back = { 16501738692 }, -- Green Cape
	idle = ANIM.levitation,
}
L.baby_boom = { -- Franklin Richards, the Fantastic Four's baby
	body = 378582449317824, -- Baby
	shirt = 94007527181376, -- Fantastic Four
	pants = 14337667055, -- Fantastic Four
	hair = { 8275232137 }, -- Cute Full Bangs (Brown)
	idle = ANIM.cartoony,
	colors = { head = "#ffdcc2", torso = "#ffdcc2", arms = "#ffdcc2", legs = "#ffdcc2" },
}
L.eclipse = {
	shirt = 14903180942, -- Moon Knight {+}
	pants = 14903182927, -- Moon Knight {-}
	hat = { 14502749828 }, -- Moon Knight Hood (MCU)
	back = { 12785998017 }, -- White Cape
	idle = ANIM.ninja,
}
L.black_fang = {
	shirt = 6416060938, -- Black Panther
	pants = 6416066609, -- Black Panther
	hat = { 124189290511638 }, -- Black Panther's Mask (Kinetic)
	idle = ANIM.ninja,
}
L.wraithwheel = {
	shirt = 7291618705, -- Ghost Rider (+)
	pants = 7291621473, -- Ghost Rider (-)
	hat = { 106615279920823 }, -- GLOWING Ghost Rider Flame Skull Head
	idle = ANIM.zombie,
}
L.vinestrider = { -- Spider-Man (MCU, Iron Spider when evolved)
	shirt = 4906107916, -- Spider-Man (Homecoming) [S]
	pants = 4906109516, -- Spider-Man (Homecoming) [P]
	hat = { 99690077623370 }, -- Spiderman's Spider Mask
	idle = ANIM.ninja,
}
L.supreme_wizard = {
	shirt = 4825812881, -- Doctor Strange [+]
	pants = 4825881877, -- Doctor Strange [-]
	mask = { 6134532324 }, -- NewSide Bangs in Black
	back = { 18963654032 }, -- red cape
	idle = ANIM.levitation,
}
L.star_protector = {
	shirt = 522902419, -- Star Lord - Peter Quill
	pants = 522916117, -- Star Lord - Peter Quill P
	hat = { 82604016222557 }, -- Star Lord Mask (Rivals)
	idle = ANIM.stylish,
}
L.shardrock = { -- Drax the Destroyer
	body = 149139946992979, -- SUPER MUSCLE BODY
	shirt = 793868896, -- Drax the Destroyer (red tattoos)
	pants = 1457389023, -- Drax Pants [GOTG Vol.2]
	idle = ANIM.werewolf,
	colors = { head = "#7f8a86", torso = "#7f8a86", arms = "#7f8a86", legs = "#2b2f38" },
}
L.bloomroot = {
	body = 192044090580127, -- Groot
	idle = ANIM.elder,
}
L.vexa = {
	shirt = 127946155776110, -- Gamora (Vol 2)
	pants = 83397283644744, -- Gamora (Vol 2)
	hat = { 17573166569 }, -- Black Long Hair Tuft Bangs
	idle = ANIM.ninja,
}
L.bolt_whiskers = {
	body = 45116309853026, -- Raccoon
	shirt = 3145993110, -- Rocket Raccoon Infinity War +
	back = { 17243139989 }, -- Jetpack
	idle = ANIM.cartoony,
}
L.nebulos = {
	body = 186564472700740, -- Tall 6 Pack Muscle Chad Body
	shirt = 5648314277, -- Thanos
	pants = 4787822256, -- Thanos [ - ]
	hat = { 71563852656878 }, -- Comic Thanos Head
	idle = ANIM.superhero,
}
L.daily_trumpet = {
	shirt = 585751907, -- News Reporter [+]
	pants = 7134000153, -- brown pants
	hat = { 10589554 }, -- Newsboy Cap
	front = { 121724087704404 }, -- Camera Brown Silver Shoulder Strap [SS R6]
	idle = ANIM.toy,
}
L.mystic_sanctum = {
	pants = 9638809291, -- Monk
	hat = { 15491030848 }, -- Wizard Hat
	idle = ANIM.levitation,
}
L.quantum_tower = {
	shirt = 9645334605, -- Lab Coat [+]
	pants = 12340243073, -- BLACK PANTS
	mask = { 4197739997, 15474908416 }, -- Reading Glasses + Brown Messy Hair
	idle = ANIM.elder,
}
L.iron_industries = {
	shirt = 119509038995177, -- TONY STARK
	pants = 15652833211, -- Tony Stark
	mask = { 92236179085687, 15477920750 }, -- Sunglasses + Messy Fluffy Soft (Short) Brown Cheap Hair
	idle = ANIM.stylish,
}
L.mirage_king = {
	shirt = 139570917449125, -- Loki
	pants = 15360664094, -- Loki
	hat = { 119133493850226 }, -- Loki's Helmet
	back = { 16501738692 }, -- Green Cape
	idle = ANIM.stylish,
}
L.red_warden = {
	shirt = 7080114810, -- Red Guardian [+]
	pants = 7080116675, -- Red Guardian [-]
	hat = { 99413720725279 }, -- 🔴 Red Guardian Helmet
	idle = ANIM.superhero,
}
L.iron_arm = {
	shirt = 7852763515, -- Winter Soldier +
	pants = 7852764769, -- Winter Soldier -
	hat = { 17867937431 }, -- Brown Long Hair Tuft Bangs
	mask = { 131715655704289 }, -- Black Face Mask
	idle = ANIM.ninja,
}
L.widow_blade = {
	shirt = 117871528270417, -- Yelena (Thunderbolts*)
	pants = 15319704950, -- Tactical Pants
	hat = { 11149782333 }, -- Gyaru Side Ponytail Extension in Blonde
	idle = ANIM.ninja,
}
L.patriot_agent = {
	shirt = 7539339314, -- U.S. Agent [+]
	pants = 7539342616, -- U.S. Agent [-]
	back = { 13032600342 }, -- Shield
	idle = ANIM.superhero,
}
L.phase_ghost = {
	shirt = 2204760096, -- Ghost (Ant Man & Wasp)(+)
	pants = 78536789051592, -- grey bodysuit
	hat = { 89610961636288 }, -- Ghost's ANT Mask
	idle = ANIM.ninja,
}
L.sentinel = {
	shirt = 115071925999833, -- Sentry
	pants = 110192873957821, -- Sentry 🟡🔵
	mask = { 14763640712 }, -- Short Messy Blonde Hair
	back = { 5764080466 }, -- Blue Cape
	idle = ANIM.levitation,
}
L.scarlet_hex = {
	shirt = 13920468772, -- Scarlet Witch
	pants = 13920449607, -- Scarlet Witch
	hat = { 80633036199788, 89394127825697 }, -- 💔 Scarlet Witch's Wanda Crown + Long Layered Bangs (Brown)
	idle = ANIM.levitation,
}
L.synthon = {
	shirt = 9850069341, -- Vision Avengers Vision Marvel Outfit
	pants = 9849577064, -- Avengers Vision Marvel Vision Outfit
	back = { 5764081865 }, -- Yellow Cape
	idle = ANIM.levitation,
}
L.punk_spinner = {
	shirt = 13812490006, -- Spider-Punk +
	pants = 13724222154, -- Spider-Punk -
	hat = { 96335601233885 }, -- Spider-Punk Mask
	back = { 8675557847 }, -- Electric Rockstar Guitar in Black and White
	idle = ANIM.stylish,
}
L.ghost_weaver = {
	shirt = 1698120111, -- Spider-Gwen
	pants = 13989141299, -- Spider Gwen [-]
	hat = { 17509864071 }, -- Spider Gwen
	idle = ANIM.ninja,
}
L.night_web = {
	shirt = 109176491660680, -- Spider Noir [+]
	pants = 70473375068044, -- Spider Noir [-]
	hat = { 82699656425291 }, -- Spider-Noir Mask (Cage)
	idle = ANIM.stylish,
}
L.web_walker = {
	shirt = 3156145543, -- Spiderman Suit
	pants = 94955826020238, -- Spiderman Into Spider-Verse Suit [-]
	hat = { 116116270568244 }, -- Spiderman Mask
	idle = ANIM.ninja,
}
L.midtown_shadow = {
	shirt = 135617645953270, -- Miles Morales ATSV Spider Hero Top Shirt [ + ]
	pants = 75158183497016, -- Miles Morales ATSV Spider Hero Pants [ - ]
	hat = { 85073792000144 }, -- Miles Morales
	idle = ANIM.ninja,
}
L.ham_slinger = {
	body = 186970791705701, -- Pig Bundle
	shirt = 14841795789, -- Spider-Ham (Peter Porker) (Alternate Logo #2) {+}
	pants = 94955826020238, -- Spiderman Into Spider-Verse Suit [-]
	idle = ANIM.cartoony,
}
L.kiko_sp_4rk = {
	shirt = 77455526554131, -- Marvel Rivals Peni Parker SP//dr Mech Suit UGC +
	pants = 4900131757, -- Pilot Suit Pants
	back = { 14796907392 }, -- Spider Legs Black
	idle = ANIM.robot,
}
L.web_warrior_2099 = {
	shirt = 12617164966, -- Spider-Man 2099 [+]
	pants = 13893454799, -- Spider-Man 2099 [ - ]
	hat = { 88913129389949 }, -- Spiderman 2099 Mask
	idle = ANIM.ninja,
}
L.sunspear_guard = family(SUNSPEAR, {})
L.black_talon_agent = family(TALON, {})
L.bureau_agent = family(BUREAU, {})
L.void_trooper = family(VOID, {})
L.city_patrol = family(PATROL, {})
L.sunspear_archer = family(SUNSPEAR, {})
L.sunspear_slinger = family(SUNSPEAR, {})
L.sunspear_warden = family(SUNSPEAR, {})
L.talon_grenadier = family(TALON, {})
L.talon_gunner = family(TALON, {})
L.talon_enforcer = family(TALON, { body = MUSCLE })
L.bureau_demolitions = family(BUREAU, {})
L.bureau_field_agent = family(BUREAU, {})
L.bureau_bruiser = family(BUREAU, { body = MUSCLE })
L.void_binder = family(VOID, {})
L.void_scout = family(VOID, {})
L.void_brute = family(VOID, { body = MUSCLE })
L.patrol_breacher = family(PATROL, {})
L.patrol_deputy = family(PATROL, {})
L.patrol_heavy = family(PATROL, {})
L.elite_sunspear_guard = elite(L.sunspear_guard)
L.elite_black_talon_agent = elite(L.black_talon_agent)
L.elite_bureau_agent = elite(L.bureau_agent)
L.elite_void_trooper = elite(L.void_trooper)
L.elite_city_patrol = elite(L.city_patrol)
L.elite_sunspear_archer = elite(L.sunspear_archer)
L.elite_sunspear_slinger = elite(L.sunspear_slinger)
L.elite_sunspear_warden = elite(L.sunspear_warden)
L.elite_talon_grenadier = elite(L.talon_grenadier)
L.elite_talon_gunner = elite(L.talon_gunner)
L.elite_talon_enforcer = elite(L.talon_enforcer)
L.elite_bureau_demolitions = elite(L.bureau_demolitions)
L.elite_bureau_field_agent = elite(L.bureau_field_agent)
L.elite_bureau_bruiser = elite(L.bureau_bruiser)
L.elite_void_binder = elite(L.void_binder)
L.elite_void_scout = elite(L.void_scout)
L.elite_void_brute = elite(L.void_brute)
L.elite_patrol_breacher = elite(L.patrol_breacher)
L.elite_patrol_deputy = elite(L.patrol_deputy)
L.elite_patrol_heavy = elite(L.patrol_heavy)
L.bureau_outpost = family(BUREAU, {})

---------------------------------------------------------------- enemies
local Enemies: { [string]: Look } = {
	normal = {
		shirt = 7954180961, -- Green Goblin Sam Raimi
		pants = 70611603710142, -- green black monster pants
		hat = { 12859182816 }, -- Goblin
		idle = ANIM.zombie,
	},
	speedy = {
		shirt = 125117381871381, -- Reverse Speedster [+]
		pants = 6029252570, -- Yellow
		hat = { 17611589900 }, -- Yellow Hooded Ninja Mask
		idle = ANIM.ninja,
	},
	slow = {
		shirt = 140045607474311, -- lumberjack++
		pants = 14377389662, -- Brown pants (-)
		hat = { 11106892023 }, -- Wise Old Oak Tree
		idle = ANIM.elder,
	},
	armored = {
		shirt = 1215761499, -- Knight Armor
		pants = 11468627803, -- Knight armor
		hat = { 115414507300321 }, -- Knight Helmet
		idle = ANIM.knight,
	},
	hidden = {
		shirt = 9600006941, -- Ninja of Shadows +
		pants = 9600008221, -- Ninja of Shadows -
		hat = { 15362311998 }, -- Shadow Hood
		idle = ANIM.ninja,
	},
	splitter = {
		body = 262765643749341, -- Green Slime Dripping Blocky Body
		idle = ANIM.cartoony,
	},
	flyer = {
		shirt = 9350023937, -- Blue Bird Head [Shirt]
		pants = 5018975196, -- BLUE
		hat = { 88542041966202 }, -- Scary Raven Meme Bird Mask
		back = { 95421563395022 }, -- [Back] Blue Phoenix Wings Aura
		idle = ANIM.levitation,
	},
	guard = {
		shirt = 6182722882, -- Gold knight
		pants = 6182745759, -- Gold knight
		hat = { 95314911584544 }, -- Gold Knight Helmet
		back = { 103184987787613 }, -- Greek Gold Lion Shield
		idle = ANIM.knight,
	},
	mender = {
		shirt = 103177217324342, -- Plague Doctor
		pants = 131708728836147, -- Plague Doctor
		mask = { 115646445465100 }, -- Plague Doctor Mask
		idle = ANIM.mage,
	},
	brute = {
		body = 141391916752577, -- Scary Dark Muscle Monster
		hat = { 88193625980089 }, -- Demon horns
		idle = ANIM.werewolf,
	},
	boss = {
		body = 238410242762258, -- Demon
		shirt = 117069640928169, -- Purple Fire King 🔥👑
		hat = { 75744536452580 }, -- DARK CROWN
		back = { 132829450088674 }, -- Demon Wings
		idle = ANIM.knight,
	},
}

return { Heroes = L, Enemies = Enemies, Anim = ANIM }
