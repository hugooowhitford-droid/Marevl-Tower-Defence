# Brick Heroes TD (Roblox)

The Roblox version of Brick Heroes Tower Defence, with all 92 heroes from the web game.

## Play it in Roblox Studio
1. Download `BrickHeroesTD.rbxlx` from this folder.
2. Double-click it (or in Studio: **File > Open from File**).
3. Press **Play**. The map builds itself when the game starts, so the editor looks empty until you press Play.
4. Heroes and enemies are real Roblox avatars dressed in catalog items (shirts, pants, hair, hats, capes and
   animation packs). They load in the first few seconds; your starter heroes load first.

## Saving
Progress saves to Roblox DataStores:
- about 15 seconds after anything important (a summon, a trade, a battle, crafting, evolving...),
- every minute if something changed,
- when you leave, and when the server shuts down.

The badge in the top-right corner shows what is happening: ☁️ Saved, 💾 Saving..., or ⚠️ Saving is off.
Tap it to save right away.

While a server has your save open, it locks it. Another server can't load old data and overwrite newer
progress, and a trade is never half-saved. If a save can't be loaded, saving turns off for that session
so your real progress is never overwritten.

**To make saving work in Studio:**
1. Publish the game once (**File > Publish to Roblox**).
2. Open **Home > Game Settings > Security**.
3. Turn on **Enable Studio Access to API Services**.

Without these steps the badge says "Saving is off" and progress lasts until you stop playing.
The leaderboards use the same setting.

## The heroes
Every hero is a Marvel character with a Brickvale name. Some examples:
- Magma Man is the Human Torch, and Mrs. Tide is the Invisible Woman.
- Sir Stretch is Mister Fantastic, Stoneback is the Thing, and Baby Boom is Franklin Richards.
- The Cosmic Crew are the Guardians of the Galaxy: Star Protector is Star-Lord, Bloomroot is Groot,
  Vexa is Gamora, Shardrock is Drax, Bolt Whiskers is Rocket, and Nebulos is Thanos.
- Ham Slinger is Spider-Ham, and Vinestrider is Spider-Man.

They wear real Roblox catalog items. Things the catalog doesn't have are built from parts in
`src/shared/Props.luau`, for example the Infinity Gauntlet, Mjolnir, Wolverine's claws, the Human Torch's flames
and Doctor Strange's spell shields.

## The map
The ground, hills, ponds, river, cliffs and mountains are smooth Roblox terrain, built when the game starts.
There is also a waterfall, round trees and bushes, lantern street lamps, a domed summon temple, a castle at the
end of the battle road, and moving clouds.

## How it plays
**Lobby (Brickvale)**
- **Summon Wheel** (west temple): spin for heroes. Three banners:
  - ✨ Hero Wheel (gems): 1 or 10 spins, a Mythic+ within 60 spins, a ×10 always has a Rare or better.
  - 🕸️ Web-Verse event (Web Tokens): the 8 LIMITED Web Warriors. Web Warrior 2099 is guaranteed within 400 spins.
  - 🎟️ Mythic Ticket: a guaranteed Mythic.
- **🎒 Heroes / Hall of Heroes** (north): your bag. Search, filter by rarity and class, and sort. Tap a hero to see:
  - stats, passive, Ultimate and team bonus;
  - Hero Dust crafting (only for heroes you own);
  - the evolution challenge and Evolve button;
  - Add to Team / Remove from Team (6 heroes).
- **Battle Gate** (east): three pads, one each for **Story** (20 waves), **Nightmare** (25 waves, double rewards)
  and **Endless**. Friends on the same pad join the same battle.
- **Hero Pass tower**: 50 tiers. Tier 50 is the EXCLUSIVE hero Mirage King.
- **Daily chest**: a 7-day login loop.
- **Trading market**: send a request, both add heroes, both press Ready, then Confirm.
- **Codes kiosk**: try `RELEASE99`.
- **Leaderboards**: most wins and best Endless wave. Devs have their own board.

**Battle**
- Pick a hero from the bar at the bottom and tap the grass to place them.
- Tap your hero to open its upgrade panel:
  - **3 upgrade paths**. You can use 2 of them, and only one can go past tier 2.
  - After 2 upgrades, the hero's **Ultimate** unlocks. A ⚡ button floats over heroes whose Ultimate is ready.
  - You can also change targeting (First, Last, Strong, Close) or sell.
- Every hero's passive from the web game works.
- Team bonuses: 2 or more heroes from the same team deal extra damage; 3 or more unlock that team's perk.
- Enemies have special powers: hidden, flying, shields, armour, healers, splitters, brutes and the Hollow Monarch.
- ⏩ toggles 2× speed. ⏭ calls the next wave early.
- Rewards: gems (+500 for your first win each day), Pass XP, Web Tokens, Evo Shards, and progress on hero challenges.

## Editing the code
The scripts live in `src/` and are built into the place file with [Rojo](https://rojo.space):
`rojo build default.project.json -o BrickHeroesTD.rbxlx`

- `src/shared/HeroData.luau`: the 92 heroes (stats, passives, Ultimates, evolutions)
- `src/shared/HeroLooks.luau`: the Roblox catalog items each hero and enemy wears
- `src/shared/Config.luau`: rarities, summon odds, dust, evolutions, pass, codes, modes, upgrade paths, enemies, waves
- `src/shared/Rig.luau`: rarity rings, auras and animations on the models
- `src/shared/Props.luau`: hand-built hero extras (gauntlet, hammer, claws, flames, spell shields...)
- `src/server/Catalog.luau`: turns the catalog looks into avatar models
- `src/server/World.luau`: the lobby and battle map (terrain, water, trees, buildings, lighting)
- `src/server/Match.luau`: battle rules
- `src/server/Meta.luau`: summoning, team, crafting, evolving, pass, login, codes, leaderboards, trading
- `src/server/Data.luau`: saving (session locks, autosave, the save badge)
- `src/server/Main.server.luau`: start-up and remotes
- `src/client/UI.luau`: shared look (buttons, hero cards, panels)
- `src/client/Summon.luau`: the summon wheel and reveal
- `src/client/Bag.luau`: the hero bag and hero details
- `src/client/Menus.luau`: pass, daily, codes, leaderboards, trading
- `src/client/Battle.luau`: battle HUD, placing, upgrade panel, effects
